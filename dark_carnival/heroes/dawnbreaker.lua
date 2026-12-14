return function(scope)
local hb, origin, has, B_NO_TARGET = scope.hb, scope.origin, scope.has, scope.B_NO_TARGET
local precious_ok, fight, B_POINT, B_UNIT = scope.precious_ok, scope.fight, scope.B_POINT, scope.B_UNIT
local dist = scope.dist

-- Solar Guardian is anchored to a friendly hero. Score the actual area, not the
-- size of the wave elsewhere in the room. The first pulses precede the landing.
function fight.solar_guardian(hero,ab,ctx,rescue)
	if not ab or (ctx.hp or 1)<=0.35 or ctx.dodge_only or ctx.dodge_pending or ctx.skip_solar or ctx.breakout or ctx.exit_rush
		or NPC.IsChannellingAbility(hero) or not hb.ready_ok(hero,ab,ctx) then return false end
	local hx,hy=origin(hero)
	local radius=scope.special(ab,{"radius"})
	if radius<=0 then radius=500 end
	local offset=scope.special(ab,{"max_offset_distance"})
	offset=math.min(offset>0 and offset or 350,radius*0.65)
	local best,rank
	local function consider(ally)
		if not ally or ally==hero or not Entity.IsAlive(ally) or Entity.IsDormant(ally) or NPC.IsIllusion(ally)
			or Entity.GetTeamNum(ally)~=Entity.GetTeamNum(hero)
			or NPC.HasState(ally,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then return end
		local ax,ay=origin(ally)
		local hp=Entity.GetHealth(ally)/math.max(1,Entity.GetMaxHealth(ally))
		local d=dist(hx,hy,ax,ay)
		local burst=rescue and rescue.burst or 0
		local urgent=hp<=0.40 or (hp<=0.60 and burst>=0.22)
		if d>3200 or (not urgent and (rescue or ctx.kiting or (ctx.hp or 1)<0.48)) then return end
		local units=ctx.units or {}
		if d>800 and urgent then units=fight.enemies(hero,Entity.GetAbsOrigin(ally),radius+300) end
		local pressure,n,sx,sy=0,0,0,0
		for _,u in ipairs(units) do
			if u.visible~=false and not u.decoy and not u.prio_destroy and not u.attack_only and (u.hp or 1)>0 then
				local range=dist(ax,ay,u.x,u.y)
				if range<=radius+150 then pressure=pressure+1 end
				if range<=radius+offset and (u.hits_to_kill or 2)>1 then
					n,sx,sy=n+1,sx+u.x,sy+u.y
				end
			end
		end
		local save=urgent and (pressure>0 or burst>=0.22)
		if not save and (rescue or ctx.kiting or n<6 or (ctx.hp or 1)<0.48) then return end
		local function score(x,y)
			if ctx.danger_fn and (ctx.danger_fn(x,y) or 0)>0.25 then return end
			local hits,lasting=0,0
			for _,u in ipairs(units) do
				if u.visible~=false and not u.decoy and not u.prio_destroy and not u.attack_only and (u.hp or 1)>0
					and (u.hits_to_kill or 2)>1 and dist(x,y,u.x,u.y)<=radius then
					hits=hits+1
					if dist(x,y,u.x+(u.vx or 0)*0.85,u.y+(u.vy or 0)*0.85)<=radius then lasting=lasting+1 end
				end
			end
			if not save and (hits<6 or lasting<5) then return end
			local value=(save and 1000+(1-hp+burst)*150 or 0)+lasting*3+hits-dist(ax,ay,x,y)/100
			if not rank or value>rank then
				rank,best=value,{x=x,y=y,hits=hits,stay=lasting,hp=hp,save=save}
			end
		end
		score(ax,ay)
		if n>=6 and not save then
			local dx,dy=sx/n-ax,sy/n-ay
			local k=math.min(1,offset/math.max(1,math.sqrt(dx*dx+dy*dy)))
			score(ax+dx*k,ay+dy*k)
		end
	end
	if rescue then consider(rescue.npc) else
		for _,ally in ipairs(fight.heroes()) do consider(ally) end
	end
	if not best then return false end
	local sent,cp,inst=hb.cast_pos(ab,best.x,best.y,ctx)
	if sent and Log and Log.Write then
		Log.Write(string.format("[DC-DB] Solar Guardian %s hp=%.0f%% targets=%d forecast=%d",
			best.save and "save" or "wave",best.hp*100,best.hits,best.stay))
	end
	return sent,cp,inst
end

function hb.dawnbreaker(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	local sg=hb.find_ab(hero,{"dawnbreaker_solar_guardian","dawnbreaker_solar_guardian_dc"},allow_fn)
	if sg then
		local sent,cp,inst=fight.solar_guardian(hero,sg,ctx)
		if sent then return true,cp,inst end
	end
	-- 1) Active Luminosity (Solar Battery souvenir: huge AS + powered-up crit heals!)
	local lum = hb.find_ab(hero, {"dawnbreaker_luminosity_dc"}, allow_fn)
	if lum and hb.ready_ok(hero, lum, ctx) and has(hb.ab_beh(lum), B_NO_TARGET) then
		if hb.future_hits(units, hx, hy, 550, 0.3) >= 1 then
			return hb.cast_nt(lum, ctx)
		end
	end

	-- 3) Starbreaker (dawnbreaker_fire_wreath): 3-swing AoE stun/crit cone
	local sb = hb.find_ab(hero, {"dawnbreaker_fire_wreath"}, allow_fn)
	if sb and hb.ready_ok(hero, sb, ctx) and ctx.hp >= 0.35 then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 320, 380, 0, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.big) then
			return hb.cast_pos(sb, x, y, ctx)
		end
	end

	-- 4) Celestial Hammer (Gleaming Hammer radiates Solar Guardian aura for 10s while grounded — NEVER converge early!)
	local ch = hb.find_ab(hero, {"dawnbreaker_celestial_hammer"}, allow_fn)
	if ch and hb.ready_ok(hero, ch, ctx) then
		local gleam = hb.has_mod(hero, "modifier_item_dark_carnival_relic_gleaming_hammer")
		local rng = hb.ab_range(hero, ch, 1100)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, rng, 1500, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or (gleam and hits >= 1)) then
			return hb.cast_pos(ch, x, y, ctx)
		end
	end
	return false
end

-- =============================================================================
-- SPIRIT BREAKER: Bulldoze (+ Imperator's Regalia) -> Planar Pocket ->
--                 Nether Strike (POINT AoE + Planeshifting!) -> Safe Charge
-- =============================================================================
function hb.spirit_breaker(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Bulldoze (status resist + MS; Imperator's Regalia drops bash clones behind him -> keep active!)
	local bull = hb.find_ab(hero, {"spirit_breaker_bulldoze"}, allow_fn)
	if bull and hb.ready_ok(hero, bull, ctx) then
		local imp = hb.has_mod(hero, "modifier_item_dark_carnival_relic_imperators_regalia")
		if hb.enemies_in(units, hx, hy, imp and 950 or 850) >= (imp and 1 or 2) or ctx.big or ctx.hp < 0.70 then
			return hb.cast_nt(bull, ctx)
		end
	end

	-- 2) Planar Pocket (Shard damage redirect shield on self)
	local pp = hb.find_ab(hero, {"spirit_breaker_planar_pocket"}, allow_fn)
	if pp and hb.ready_ok(hero, pp, ctx) then
		if hb.enemies_in(units, hx, hy, 700) >= 2 or ctx.big then
			return hb.cast_nt(pp, ctx)
		end
	end

	-- 3) Nether Strike (DC: POINT | AOE Greater Bash slam; Planeshifting Gauntlets grants 6s ethereal + 40 AS!)
	local ns = hb.find_ab(hero, {"spirit_breaker_nether_strike_dc", "spirit_breaker_nether_strike"}, allow_fn)
	local pshift = hb.has_mod(hero, "modifier_item_dark_carnival_relic_planeshifting_gauntlets")
	if ns and hb.ready_ok(hero, ns, ctx) and (precious_ok(ctx) or pshift) and ctx.hp >= (pshift and 0.25 or 0.36) then
		local beh = hb.ab_beh(ns)
		local rng = hb.ab_range(hero, ns, 750)
		if has(beh, B_POINT) then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, hb.radius(ns,400), rng, 0.4, ctx.focus)
			if x and (hits >= (pshift and 2 or 3) or sc >= (pshift and 2.2 or 2.8)) and fight.safe_dash(ctx,x,y) then
				return hb.cast_pos(ns, x, y, ctx)
			end
		elseif has(beh, B_UNIT) then
			local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
			if u and (u.big or u.hero or pshift) and fight.safe_dash(ctx,u.x,u.y) then
				return hb.cast_tgt(ns, u.npc, ctx)
			end
		end
	end

	-- 4) Charge of Darkness (charge through enemy line when healthy & not already charging!)
	local chg = hb.find_ab(hero, {"spirit_breaker_charge_of_darkness_dc", "spirit_breaker_charge_of_darkness"}, allow_fn)
	if chg and hb.ready_ok(hero, chg, ctx) and ctx.hp >= 0.46
		and not hb.has_mod(hero, "modifier_spirit_breaker_charge_of_darkness") then
		local best_u, best_score = nil, -math.huge
		for i = 1, #units do
			local u = units[i]
			local d = dist(hx, hy, u.x, u.y)
			if d>420 and d<=1600 and not u.immune and (u.big or u.hero or #units>=3) then
				local n = hb.line_hits(ctx,u.x,u.y,135,0.1,900)
				local score = (u.weight or 1)+math.min(4,n)*0.7-d/1800
				if (u.big or u.hero or n>=2) and score>best_score and fight.safe_dash(ctx,u.x,u.y) then
					best_score,best_u=score,u
				end
			end
		end
		if best_u then
			return hb.cast_tgt(chg, best_u.npc, ctx)
		end
	end
	return false
end

-- =============================================================================
-- KUNKKA: Tidebringer autocast -> Torrent (+ Tiny Boat!) -> Ghostship (+ Captain's Wheel!) ->
--         Torrent Storm / Tidal Wave -> X Marks (with Sea Legs souvenir!)
-- =============================================================================
end
