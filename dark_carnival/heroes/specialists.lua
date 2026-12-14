return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local B_VECTOR, has, dist, B_POINT = scope.B_VECTOR, scope.has, scope.dist, scope.B_POINT
local B_UNIT, fighting_range, B_NO_TARGET = scope.B_UNIT, scope.fighting_range, scope.B_NO_TARGET

function hb.muerta(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Pierce the Veil (physical immunity + massive magic attacks!)
	local ult = hb.find_ab(hero, {"muerta_pierce_the_veil"}, allow_fn)
	if ult and hb.ready_ok(hero, ult, ctx) and (precious_ok(ctx) or ctx.hp < 0.42) then
		local n,score = hb.enemies_in(units,hx,hy,fighting_range(ctx)-130)
		if (not ctx.kiting and (n>=2 or score>=2.8)) or (ctx.hp<0.42 and n>0) then
			return hb.cast_nt(ult, ctx)
		end
	end

	-- 2) Spectral Blast (Dark Carnival custom POINT cone: knockback + ethereal peel!)
	local sb = hb.find_ab(hero, {"muerta_spectral_blast"}, allow_fn)
	if sb and hb.ready_ok(hero, sb, ctx) then
		local rng = hb.ab_range(hero, sb, 650)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 300, rng, 1200, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.5 or hb.enemies_in(units, hx, hy, 360) >= 1) then
			return hb.cast_pos(sb, x, y, ctx)
		end
	end

	-- 3) The Calling (silence + slow AoE!)
	local call = hb.find_ab(hero, {"muerta_the_calling"}, allow_fn)
	if call and hb.ready_ok(hero, call, ctx) then
		local rng = hb.ab_range(hero, call, 700)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.35, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.big) then
			return hb.cast_pos(call, x, y, ctx)
		end
	end

	-- 4) Dead Shot (handles vector ricochet, point, or unit)
	local ds = hb.find_ab(hero, {"muerta_dead_shot"}, allow_fn)
	if ds and hb.ready_ok(hero, ds, ctx) then
		local beh = hb.ab_beh(ds)
		local rng = hb.ab_range(hero, ds, 1000)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u then
			if type(B_VECTOR) == "number" and B_VECTOR > 0 and has(beh, B_VECTOR) then
				local bx, by = u.x + (u.x - hx), u.y + (u.y - hy)
				local best_score = -math.huge
				for _, o in ipairs(units) do
					if o.npc ~= u.npc and not o.immune and not o.attack_only and not o.decoy and o.visible ~= false then
						local x, y = o.x + (o.vx or 0)*0.35, o.y + (o.vy or 0)*0.35
						local d = dist(u.x, u.y, x, y)
						local score = (o.weight or 1) - d / 650
						if d > 1 and d <= 650 and score > best_score then best_score, bx, by = score, x, y end
					end
				end
				return hb.cast_vec(ds, u.x, u.y, bx, by, ctx)
			elseif has(beh, B_POINT) then
				return hb.cast_pos(ds, u.x, u.y, ctx)
			elseif has(beh, B_UNIT) then
				return hb.cast_tgt(ds, u.npc, ctx)
			end
		end
	end
	return false
end

-- =============================================================================
-- HOODWINK: Hunter's Boomerang (debuff!) -> Acorn Shot -> Bushwhack (+ Bandit's Net!) ->
--           Scurry (+ Conifer Caltrops) / Decoy -> Safe Sharpshooter
-- =============================================================================
function hb.hoodwink(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 1) Hunter's Boomerang FIRST (+spell amp + slow debuff!)
	local boom = hb.find_ab(hero, {"hoodwink_hunters_boomerang"}, allow_fn)
	if boom and hb.ready_ok(hero, boom, ctx) then
		local rng = hb.ab_range(hero, boom, 900)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, rng, 1100, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.big) then
			return hb.cast_pos(boom, x, y, ctx)
		end
	end

	-- 2) Bushwhack immediately onto fresh Acorn tree (or Bandit's Net souvenir!)
	local bw = hb.find_ab(hero, {"hoodwink_bushwhack"}, allow_fn)
	if bw and hb.ready_ok(hero, bw, ctx) then
		local rng = hb.ab_range(hero, bw, 1000)
		local net_s = hb.has_mod(hero, "modifier_item_dark_carnival_relic_bandits_net")
		if hb.acorn_x and (t - hb.acorn_t) <= 3.5 and dist(hx, hy, hb.acorn_x, hb.acorn_y) <= rng then
			if hb.future_hits(units,hb.acorn_x,hb.acorn_y,hb.radius(bw,265),0.35)>=1 then
				return hb.cast_pos(bw, hb.acorn_x, hb.acorn_y, ctx)
			end
		end
		local radius = hb.radius(bw,265)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, radius, rng, 0.35, ctx.focus)
		if x and (hits >= 2 or sc >= 2.5) then
			if not net_s and Trees and Trees.InRadius then
				local ok, trees = pcall(Trees.InRadius, Vector(x,y,Entity.GetAbsOrigin(hero).z), radius, true)
				net_s = ok and type(trees) == "table" and next(trees) ~= nil
			end
			if net_s then return hb.cast_pos(bw, x, y, ctx) end
		end
	end

	-- 3) Acorn Shot (plants tree for Bushwhack combo!)
	local ac = hb.find_ab(hero, {"hoodwink_acorn_shot"}, allow_fn)
	if ac and hb.ready_ok(hero, ac, ctx) then
		local rng = hb.ab_range(hero, ac, 900)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 300, rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.30) then
			return hb.place("acorn",ac, x, y, ctx)
		end
	end

	-- 4) Scurry / Decoy
	local scur = hb.find_ab(hero, {"hoodwink_scurry"}, allow_fn)
	if scur and hb.ready_ok(hero, scur, ctx) and not hb.has_mod(hero, "modifier_hoodwink_scurry_active") then
		local calt = hb.has_mod(hero, "modifier_item_dark_carnival_relic_conifer_caltrops")
		if ctx.kiting or ctx.hp < 0.65 or hb.enemies_in(units, hx, hy, 400) >= 1 or calt then
			return hb.cast_nt(scur, ctx)
		end
	end
	local dec = hb.find_ab(hero, {"hoodwink_decoy"}, allow_fn)
	if dec and hb.ready_ok(hero, dec, ctx) then
		if ctx.kiting or hb.enemies_in(units, hx, hy, 450) >= 2 then
			return hb.cast_nt(dec, ctx)
		end
	end

	-- 5) Safe Sharpshooter (60 Hz check_channel_stop releases early on danger! Squirrel Scope amps boss/captain snipe!)
	local ss = hb.find_ab(hero, {"hoodwink_sharpshooter"}, allow_fn)
	local sscope = hb.has_mod(hero, "modifier_item_dark_carnival_relic_squirrel_scope")
	if ss and hb.ready_ok(hero, ss, ctx) and not ctx.kiting and ctx.hp >= 0.48 and (precious_ok(ctx) or sscope) then
		if hb.can_channel(ctx,440) then
			local u = fight.best_unit(hx, hy, units, 2400, 0, ctx.focus, true)
			if u and (u.big or u.hero or #units >= (sscope and 2 or 4)) then
				return hb.cast_pos(ss, u.x, u.y, ctx)
			end
		end
	end
	return false
end

-- =============================================================================
-- SNAPFIRE: Lil' Shredder (boss armor shred!) -> Scatterblast ->
--           Safe Firesnap Cookie (+ Sugarsnaps!) -> Safe Mortimer Kisses (+ Autocannon!)
-- =============================================================================
function hb.snapfire(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Lil' Shredder (shreds boss armor + huge Spread Shooter AoE!)
	local shred = hb.find_ab(hero, {"snapfire_lil_shredder"}, allow_fn)
	if shred and hb.ready_ok(hero, shred, ctx) then
		if not ctx.kiting and not ctx.snap_volley and (ctx.snap_shot or hb.enemies_in(units, hx, hy, fighting_range(ctx)-100) >= 1) then
			return hb.cast_nt(shred, ctx)
		end
	end

	-- 2) Scatterblast
	if ctx.snap_shot then return false end
	local blast = hb.find_ab(hero, {"snapfire_scatterblast"}, allow_fn)
	if blast and hb.ready_ok(hero, blast, ctx) then
		local rng = hb.ab_range(hero, blast, 800)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 280, rng, 1800, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.30) then
			return hb.cast_pos(blast, x, y, ctx)
		end
	end

	-- 3) Firesnap Cookie
	local cook = hb.find_ab(hero, {"snapfire_firesnap_cookie"}, allow_fn)
	if cook and hb.ready_ok(hero, cook, ctx) then
		local rng = hb.ab_range(hero, cook, 700)
		local sugar = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sugarsnaps")
		if sugar and ctx.hp < 0.58 then
			local fx, fy = hb.hero_forward(hero)
			if fx and hb.enemies_in(units, hx + fx * 420, hy + fy * 420, 280) <= 1
				and fight.safe_dash(ctx,hx+fx*420,hy+fy*420,true) then
				return hb.cast_tgt(cook, hero, ctx)
			end
		end
		local ally = hb.best_ally(hero, rng, sugar and "hurt" or "frontline", units)
		if ally then
			local ax, ay = origin(ally)
			local fx,fy=hb.hero_forward(ally)
			local jump=scope.special(cook,{"jump_horizontal_distance","jump_distance"})
			if jump<=0 then jump=420 end
			if fx then
				local x,y=ax+fx*jump,ay+fy*jump
				local n,score=hb.future_hits(units,x,y,300,0.5)
				local healthy=Entity.GetHealth(ally)>=Entity.GetMaxHealth(ally)*0.45
				if healthy and (n>=2 or score>=2.8) and (not ctx.danger_fn or (ctx.danger_fn(x,y) or 0)<=0.25) then
					return hb.cast_tgt(cook,ally,ctx)
				end
			end
		end
	end

	-- 4) Safe Mortimer Kisses (Autocannon souvenir fires rapid volleys -> eager on bosses too!)
	local ult = hb.find_ab(hero, {"snapfire_mortimer_kisses"}, allow_fn)
	local autocan = hb.has_mod(hero, "modifier_item_dark_carnival_relic_autocannon")
	if not ctx.snap_in_range and ult and hb.ready_ok(hero, ult, ctx) and not ctx.kiting and ctx.hp >= 0.48 and (precious_ok(ctx) or autocan) then
		if hb.can_channel(ctx,460) then
			local rng = hb.ab_range(hero, ult, 2400)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 320, rng, 0.8, ctx.focus)
			if x and dist(hx, hy, x, y) >= 560 and (hits >= 3 or sc >= (autocan and 2.4 or 3.2)) then
				return hb.cast_pos(ult, x, y, ctx)
			end
		end
	end
	return false
end

-- =============================================================================
-- TECHIES: Medic Spring Launch -> Damaging Minefield Sign -> Reactive Tazer
--          (+ Spare Coil ground Tesla Coil + early detonate!) -> Sticky Bomb ->
--          Proximity Mines (spaced!) -> Safe Blast Off!
-- =============================================================================
function hb.techies(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 0) Medic Spring souvenir: Blast Off! enters a windup to load allies and unlocks techies_suicide_launch_dc!
	--    Launch cleanly after 0.35s (or immediately at low HP) so Techies never sits frozen in windup!
	local slaunch = hb.find_ab(hero, {"techies_suicide_launch_dc", "techies_suicide_launch"}, allow_fn)
	if slaunch and not Ability.IsHidden(slaunch) and hb.ready_ok(hero, slaunch, ctx) then
		if (t - (hb.medic_windup_t or -99)) >= 0.35 or ctx.hp < 0.55 then
			return hb.cast_nt(slaunch, ctx)
		end
		return false
	end

	-- 0b) Reactive Tazer early detonate when surrounded & hurt (disarms + blasts attackers immediately!)
	local tz_stop = hb.find_ab(hero, {"techies_reactive_tazer_stop_dc", "techies_reactive_tazer_stop"}, allow_fn)
	if tz_stop and not Ability.IsHidden(tz_stop) and hb.ready_ok(hero, tz_stop, ctx) then
		if ctx.hp < 0.48 and hb.enemies_in(units, hx, hy, 380) >= 2 then
			return hb.cast_nt(tz_stop, ctx)
		end
	end

	-- 1) Reactive Tazer (DC: FRIENDLY UNIT_TARGET MS+disarm; Spare Coil ALSO targets ground as a 2x-duration Tesla Coil!)
	local tz = hb.find_ab(hero, {"techies_reactive_tazer_dc", "techies_reactive_tazer"}, allow_fn)
	if tz and hb.ready_ok(hero, tz, ctx) then
		local beh = hb.ab_beh(tz)
		local coil = hb.has_mod(hero, "modifier_item_dark_carnival_relic_spare_coil")
		local rng = hb.ab_range(hero, tz, 650)
		-- Emergency self/ally save takes priority if someone is hurt or swarmed
		if has(beh, B_UNIT) then
			local ally = hb.best_ally(hero, rng, "hurt", units)
			local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
			if ally and ahp < 0.62 then
				return hb.cast_tgt(tz, ally, ctx)
			elseif ctx.hp < 0.68 or hb.enemies_in(units, hx, hy, 380) >= 2 then
				return hb.cast_tgt(tz, hero, ctx)
			end
		end
		-- Spare Coil ground Tesla Coil: lasts 2x duration & shocks enemies around it!
		if (coil or has(beh, B_POINT)) and has(beh, B_POINT) then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 420, rng, 0.15, ctx.focus)
			if x and (hits >= 2 or sc >= 2.0 or ctx.big) then
				return hb.cast_pos(tz, x, y, ctx)
			end
		end
		if has(beh, B_UNIT) then
			local ally = hb.best_ally(hero, rng, "frontline", units)
			if ally then
				local ax, ay = origin(ally)
				if hb.enemies_in(units, ax, ay, 450) >= 2 then
					return hb.cast_tgt(tz, ally, ctx)
				end
			end
			if hb.enemies_in(units, hx, hy, 420) >= 1 then
				return hb.cast_tgt(tz, hero, ctx)
			end
		elseif has(beh, B_NO_TARGET) and (ctx.hp < 0.75 or hb.enemies_in(units, hx, hy, 400) >= 1) then
			return hb.cast_nt(tz, ctx)
		end
	end

	-- 2) Minefield Sign (Dark Carnival: REAL DAMAGING MINEFIELD AURA! Short 10u cast range -> plant under feet when pack/boss is near!)
	local msign = hb.find_ab(hero, {"techies_minefield_sign_dc"}, allow_fn)
	if msign and hb.ready_ok(hero, msign, ctx) then
		local n_ms, sc_ms = hb.enemies_in(units, hx, hy, 480)
		if n_ms >= 2 or sc_ms >= 2.2 or (ctx.big and n_ms >= 1) then
			return hb.cast_pos(msign, hx, hy, ctx)
		end
	end

	-- 3) Sticky Bomb (Cluster Charge spawns extra sticky bombs!)
	local sb = hb.find_ab(hero, {"techies_sticky_bomb"}, allow_fn)
	if sb and hb.ready_ok(hero, sb, ctx) then
		local rng = hb.ab_range(hero, sb, 1000)
		local x, y, sc, hits = fight.best_circle(hx, hy, units,hb.radius(sb,300),rng,0.35,ctx.focus)
		if x and (hits >= 1 or sc >= 1.5) then
			return hb.cast_pos(sb, x, y, ctx)
		end
	end

	-- 4) Proximity Mines (space mines >= 355u apart so they never fail placement; Bombastic Ordnance aware!)
	local lm = hb.find_ab(hero, {"techies_land_mines"}, allow_fn)
	if lm and hb.ready_ok(hero, lm, ctx) then
		local rng = hb.ab_range(hero, lm, 450)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 400, rng, 0.4, ctx.focus)
		if x and hits >= 1 then
			local too_close = hb.mine_x and (t - hb.mine_t) < 6.0 and dist(x, y, hb.mine_x, hb.mine_y) < 355
			if not too_close then
				return hb.place("mine",lm, x, y, ctx)
			end
		end
	end

	-- 5) Blast Off! (ONLY when healthy >= 0.56 and jumping onto a real pack/boss; tracks Medic Spring windup!)
	local bo = hb.find_ab(hero, {"techies_suicide_dc", "techies_suicide"}, allow_fn)
	if bo and hb.ready_ok(hero, bo, ctx) and not ctx.kiting and ctx.hp >= 0.56 then
		local rng = hb.ab_range(hero, bo, 1000)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 400, rng, 0.75, ctx.focus)
		if x and (hits >= 3 or sc >= 3.5) and fight.safe_dash(ctx, x, y) then
			local fired, cp, instant = hb.cast_pos(bo, x, y, ctx)
			if fired then hb.medic_windup_t = t end
			return fired, cp, instant
		end
	end
	return false
end

hb.DISPATCH.shredder = hb.timber
hb.DISPATCH.muerta   = hb.muerta
hb.DISPATCH.hoodwink = hb.hoodwink
hb.DISPATCH.snapfire = hb.snapfire
hb.DISPATCH.techies  = hb.techies
--#endregion

return fight
end
