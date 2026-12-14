return function(scope)
local hb, origin, fight, precious_ok = scope.hb, scope.origin, scope.fight, scope.precious_ok
local attack_damage, fighting_range, has, TEAM_FRIENDLY_BIT = scope.attack_damage, scope.fighting_range, scope.has, scope.TEAM_FRIENDLY_BIT
local dist, B_POINT = scope.dist, scope.B_POINT

function hb.lina(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Flame Cloak (Scepter spell amp + flying + magic resist)
	local fc = hb.find_ab(hero, {"lina_flame_cloak"}, allow_fn)
	if fc and hb.ready_ok(hero, fc, ctx) and (ctx.big or #units >= 3 or ctx.hp < 0.65) then
		return hb.cast_nt(fc, ctx)
	end

	-- 2) Dragon Slave (Dancing Dragon spawns Light Strike Arrays along its full line!)
	local ds = hb.find_ab(hero, {"lina_dragon_slave_dc", "lina_dragon_slave"}, allow_fn)
	if ds and hb.ready_ok(hero, ds, ctx) then
		local rng = hb.ab_range(hero, ds, 1075)
		if hb.has_mod(hero, "modifier_item_dark_carnival_relic_dancing_dragon") then rng = math.max(rng, 1450) end
		local x, y, sc, hits = fight.best_line(hx, hy, units, 260, rng, 1200, 0.35, ctx.focus)
		if x and (hits >= 2 or sc >= 1.8 or ctx.mana >= 0.30) then
			return hb.cast_pos(ds, x, y, ctx)
		end
	end

	-- 3) Light Strike Array (Brightest Core launches fireballs toward nearest enemies!)
	local lsa = hb.find_ab(hero, {"lina_light_strike_array"}, allow_fn)
	if lsa and hb.ready_ok(hero, lsa, ctx) then
		local rng = hb.ab_range(hero, lsa, 625)
		local x, y, sc, hits = fight.best_circle(hx, hy, units,hb.radius(lsa,250),rng,0.6,ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.35) then
			return hb.cast_pos(lsa, x, y, ctx)
		end
	end

	-- 4) Laguna Blade (boss/heavy target; Splintered Bolt hits extra targets in cone -> eager on packs too!)
	local lag = hb.find_ab(hero, {"lina_laguna_blade"}, allow_fn)
	if lag and hb.ready_ok(hero, lag, ctx) and (precious_ok(ctx) or hb.has_mod(hero, "modifier_item_dark_carnival_relic_splintered_bolt")) then
		local rng = hb.ab_range(hero, lag, 600)
		local has_splint = hb.has_mod(hero, "modifier_item_dark_carnival_relic_splintered_bolt")
		local u = fight.best_unit(hx, hy, units, rng, has_splint and 350 or 0, ctx.focus, true)
		if u and (u.big or u.hero or (has_splint and hb.enemies_in(units,u.x,u.y,350)>=3)
			or (u.hp or 0) >= attack_damage(hero) * 3.0) then
			return hb.cast_tgt(lag, u.npc, ctx)
		end
	end
	return false
end

-- =============================================================================
-- WINDRANGER: Windrun (+ Bladed Fletchettes!) -> Shackleshot (+ Sunbreeze Twine!) ->
--             Gale Force (VECTOR peel!) -> Focus Fire (+ Scattering Prism Whirlwind!) -> Powershot
-- =============================================================================
-- Score the actual cone behind each possible anchor at projectile arrival.
local function shackle_target(hero,ab,ctx,hx,hy)
	local reach=hb.ab_range(hero,ab,800)
	local speed=scope.special(ab,{"arrow_speed"})
	local angle=scope.special(ab,{"shackle_angle"})
	local behind=scope.special(ab,{"shackle_distance"})
	local edge=math.cos(math.rad(angle>0 and angle or 23))
	if behind<=0 then behind=575 end
	local cp=Ability.GetCastPoint(ab,false) or 0
	local best,rank=nil,-math.huge
	for _,u in ipairs(ctx.units) do
		local d=dist(hx,hy,u.x,u.y)
		if not u.immune and d<=reach then
			local t=math.min(1.2,cp+d/(speed>0 and speed or 1650))
			local x,y=u.x+u.vx*t,u.y+u.vy*t
			local dx,dy=x-hx,y-hy
			local len=math.max(1,dist(hx,hy,x,y))
			local score=(u.weight or 1)+(ctx.focus==u and 0.3 or 0)
			for _,v in ipairs(ctx.units) do
				if v~=u and not v.immune then
					local vx,vy=v.x+v.vx*t-x,v.y+v.vy*t-y
					local gap=vx*vx+vy*vy
					if gap>1 and gap<=behind*behind and dx*vx+dy*vy>=edge*len*math.sqrt(gap) then
						score=score+(v.weight or 1)+0.5
					end
				end
			end
			if score>rank then best,rank=u,score end
		end
	end
	return best
end

function hb.windrunner(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Windrun (100% physical evasion + MS; Bladed Fletchettes turns it into a global team aura!)
	local wr = hb.find_ab(hero, {"windrunner_windrun_dc", "windrunner_windrun"}, allow_fn)
	if wr and hb.ready_ok(hero, wr, ctx) then
		local global_a = hb.has_mod(hero, "modifier_item_dark_carnival_relic_bladed_fletchettes")
		if ctx.hp < 0.72 or ctx.kiting or hb.enemies_in(units, hx, hy, 400) >= 1 or (global_a and #units >= 2) then
			return hb.cast_nt(wr, ctx)
		end
	end

	-- 2) Gale Force (Shard VECTOR TARGETING: push swarming enemies AWAY from hero/allies!)
	local gf = hb.find_ab(hero, {"windrunner_gale_force_dc", "windrunner_gale_force"}, allow_fn)
	if gf and hb.ready_ok(hero, gf, ctx) then
		local rng = hb.ab_range(hero, gf, 1200)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.2, ctx.focus)
		if x and (hits >= 3 or (hb.enemies_in(units, hx, hy, 420) >= 2)) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			return hb.cast_vec(gf, x, y, x + (dx / dl) * 500, y + (dy / dl) * 500, ctx)
		end
	end

	-- 3) Shackleshot (Dark Carnival hits all enemies behind target! Sunbreeze Twine grants dmg amp per hit!)
	local sh = hb.find_ab(hero, {"windrunner_shackleshot_dc", "windrunner_shackleshot"}, allow_fn)
	if sh and hb.ready_ok(hero, sh, ctx) then
		local u = shackle_target(hero,sh,ctx,hx,hy)
		if u then return hb.cast_tgt(sh, u.npc, ctx) end
	end

	-- 4) Focus Fire (+ Scattering Prism souvenir: SELF-CAST Whirlwind AoE; cancel if 0 enemies left in range!)
	local ff_cancel = hb.find_ab(hero, {"windrunner_focusfire_cancel_dc", "windrunner_focusfire_cancel"}, allow_fn)
	if ff_cancel and hb.ready_ok(hero, ff_cancel, ctx) and not Ability.IsHidden(ff_cancel) then
		if hb.enemies_in(units, hx, hy, fighting_range(ctx) + 250) == 0 then
			return hb.cast_nt(ff_cancel, ctx)
		end
	end
	local ff = hb.find_ab(hero, {"windrunner_focusfire_dc", "windrunner_focusfire"}, allow_fn)
	if ff and hb.ready_ok(hero, ff, ctx) and precious_ok(ctx) then
		local tteam = Ability.GetTargetTeam(ff) or 0
		local can_whirl = has(tteam, TEAM_FRIENDLY_BIT) or hb.has_mod(hero, "modifier_item_dark_carnival_relic_scattering_prism")
		if can_whirl and #units >= 3 and not (ctx.focus and ctx.focus.big and not ctx.focus.immune) then
			if hb.enemies_in(units, hx, hy, fighting_range(ctx) + 150) >= 2 then
				return hb.cast_tgt(ff, hero, ctx)
			end
		end
		local rng = hb.ab_range(hero, ff, 600)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
		if u and (u.big or u.hero or (u.hp or 0) >= attack_damage(hero) * 3.0) then
			return hb.cast_tgt(ff, u.npc, ctx)
		end
	end

	-- 5) Powershot (channeled line; Behemoth's Sinew permanently adds +8 dmg when killing Elite/Captain/Boss within 3s!)
	local ps = hb.find_ab(hero, {"windrunner_powershot_dc", "windrunner_powershot"}, allow_fn)
	if ps and hb.ready_ok(hero, ps, ctx) and ctx.hp >= 0.48 and hb.can_channel(ctx,320) then
		local sinew = hb.has_mod(hero, "modifier_item_dark_carnival_relic_behemoths_sinew")
		if sinew then
			local best_b, best_hp = nil, math.huge
			for i = 1, #units do
				local u = units[i]
				if (u.big or u.hero) and dist(hx, hy, u.x, u.y) <= 2100 and (u.hp or 0) < best_hp then
					local mhp = math.max(1, Entity.GetMaxHealth(u.npc))
					if (u.hp or mhp) / mhp <= 0.55 then
						best_hp, best_b = u.hp or mhp, u
					end
				end
			end
			if best_b then
				return hb.cast_pos(ps, best_b.x, best_b.y, ctx)
			end
		end
		local x, y, sc, hits = fight.best_line(hx, hy, units, 160, 2200, 3000, 0.5, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or (sinew and sc >= 1.5)) then
			return hb.cast_pos(ps, x, y, ctx)
		end
	end
	return false
end

-- =============================================================================
-- MIRANA: Celestial Quiver autocast -> Solar Flare -> Starstorm (+ Starcaller!) ->
--         Sacred Arrow -> Safe Leap (+ Moonstrider Saddle!)
-- =============================================================================
function hb.mirana(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Solar Flare (Dark Carnival team AS + dmg ultimate; Sunburst Quiver amps heavily!)
	local flare = hb.find_ab(hero, {"mirana_solar_flare"}, allow_fn)
	if flare and hb.ready_ok(hero, flare, ctx) and (precious_ok(ctx) or hb.has_mod(hero, "modifier_item_dark_carnival_relic_sunburst_quiver")) then
		local sunb = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sunburst_quiver")
		if hb.enemies_in(units, hx, hy, 1050) >= (sunb and 2 or 3) or ctx.big then
			return hb.cast_nt(flare, ctx)
		end
	end

	-- 2) Starstorm: handles BOTH standard NO_TARGET and Starcaller's Sight (POINT channeled)!
	local star = hb.find_ab(hero, {"mirana_starfall_dc", "mirana_starfall"}, allow_fn)
	if star and hb.ready_ok(hero, star, ctx) then
		local beh = hb.ab_beh(star)
		if has(beh, B_POINT) then
			if ctx.hp>=0.48 and hb.can_channel(ctx,300) then
				local rng = hb.ab_range(hero, star, 900)
				local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.3, ctx.focus)
				if x and (hits >= 2 or sc >= 2.4) then
					return hb.cast_pos(star, x, y, ctx)
				end
			end
		else
			local n_s, sc_s = hb.future_hits(units,hx,hy,hb.radius(star,620),Ability.GetCastPoint(star,false) or 0)
			if n_s >= 2 or sc_s >= 2.4 or (n_s >= 1 and ctx.mana >= 0.35) then
				return hb.cast_nt(star, ctx)
			end
		end
	end

	-- 3) Sacred Arrow
	local arr = hb.find_ab(hero, {"mirana_arrow"}, allow_fn)
	if arr and hb.ready_ok(hero, arr, ctx) then
		local x,y = fight.best_line(hx,hy,units,140,1500,950,0.25,ctx.focus)
		if x then
			local _,first = hb.line_hits(ctx,x,y,70,0.25,950)
			if first and not first.immune and (fight.elite(first) or
				(ctx.mana>=0.35 and not ctx.big and first.hp>attack_damage(hero))) then
				return hb.cast_pos(arr,x,y,ctx)
			end
		end
	end

	-- 4) Safe Leap (escape if swarmed at low HP, or Moonstrider Saddle invuln + team buff!)
	local leap = hb.find_ab(hero, {"mirana_leap"}, allow_fn)
	if leap and hb.ready_ok(hero, leap, ctx) then
		local fx, fy = hb.hero_forward(hero)
		if fx then
			local length=scope.special(leap,{"leap_distance"})
			if length<=0 then length=550 end
			local lx,ly=hx+fx*length,hy+fy*length
			local land_n = hb.future_hits(units,lx,ly,300,0.35)
			local close_n = hb.enemies_in(units, hx, hy, 320)
			local moon = hb.has_mod(hero, "modifier_item_dark_carnival_relic_moonstrider_saddle")
			if land_n == 0 and fight.safe_dash(ctx, lx, ly, true) and ((close_n >= 2 and ctx.hp < 0.55) or (moon and ctx.big and close_n >= 1)) then
				return hb.cast_nt(leap, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.venomancer = hb.venomancer
hb.DISPATCH.gyrocopter = hb.gyro
hb.DISPATCH.sniper     = hb.sniper
hb.DISPATCH.lina       = hb.lina
hb.DISPATCH.windrunner = hb.windrunner
hb.DISPATCH.mirana     = hb.mirana
--#endregion
end
