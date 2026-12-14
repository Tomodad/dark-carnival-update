return function(scope)
local hb, origin, fight, precious_ok = scope.hb, scope.origin, scope.fight, scope.precious_ok
local dist, MUTED, ready, mark = scope.dist, scope.MUTED, scope.ready, scope.mark
local has, B_POINT, B_UNIT = scope.has, scope.B_POINT, scope.B_UNIT

--#region Heroes: Ranged (Venomancer, Gyrocopter, Sniper, Lina, Windranger, Mirana)

-- =============================================================================
-- VENOMANCER: Snakekiss (FRIENDLY heal/MS/AS) -> Gale -> Noxious Plague -> Plague Ward (+ Nesting Urn)
-- =============================================================================
function hb.venomancer(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 1) Snakekiss: Dark Carnival custom FRIENDLY heal + HoT + MS/AS (or Serpent Locket DPS burst!)
	local kiss = hb.find_ab(hero, {"venomancer_snakekiss"}, allow_fn)
	if kiss and hb.ready_ok(hero, kiss, ctx) then
		local rng = hb.ab_range(hero, kiss, 600)
		local has_locket = hb.has_mod(hero, "modifier_item_dark_carnival_relic_serpent_locket")
		local dispel=scope.special(kiss,{"strong_dispel"})>0
		local target=hb.aid_target(hero,ctx,rng,0.80,dispel)
		if target then return hb.cast_tgt(kiss,target,ctx) end
		if not ctx.formation and (has_locket or ctx.big) then
			local ally=hb.best_ally(hero,rng,"frontline",units)
			local attacker=ally or hero
			local x,y=origin(attacker)
			if hb.enemies_in(units,x,y,NPC.GetAttackRange(attacker)+100)>0 then
				return hb.cast_tgt(kiss,attacker,ctx)
			end
		end
	end

	-- 2) Venomous Gale: debuff FIRST before nukes
	local gale = hb.find_ab(hero, {"venomancer_venomous_gale"}, allow_fn)
	if gale and hb.ready_ok(hero, gale, ctx) then
		local rng = hb.ab_range(hero, gale, 850)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 250, rng, 1200, 0.1, ctx.focus)
		if x and (hits >= (ctx.formation and 5 or 2) or (not ctx.formation and (sc >= 2.2 or ctx.big)) or (ctx.focus and fight.elite(ctx.focus))) then
			return hb.cast_pos(gale, x, y, ctx)
		end
	end

	-- 3) Noxious Plague: ultimate on boss or dense pack
	local ult = hb.find_ab(hero, {"venomancer_noxious_plague"}, allow_fn)
	if ult and hb.ready_ok(hero, ult, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, ult, 850)
		local u = fight.best_unit(hx, hy, units, rng, 450, ctx.focus, true)
		if u and ((ctx.formation and fight.elite(u) and hb.enemies_in(units, u.x, u.y, 450) >= 7) or (not ctx.formation and (u.big or u.hero or hb.enemies_in(units, u.x, u.y, 450) >= 3))) then
			return hb.cast_tgt(ult, u.npc, ctx)
		end
	end

	-- 4) Plague Ward: spam on cooldown; with Nesting Urn souvenir, stack near previous ward to absorb!
	local ward = hb.find_ab(hero, {"venomancer_plague_ward"}, allow_fn)
	if ward and hb.ready_ok(hero, ward, ctx) and ctx.mana >= 0.15 then
		local rng = hb.ab_range(hero, ward, 850)
		local urn = hb.has_mod(hero, "modifier_item_dark_carnival_relic_nesting_urn")
		local wx, wy
		if urn and hb.ward_x and (t-hb.ward_t)<25 and dist(hx,hy,hb.ward_x,hb.ward_y)<=rng
			and hb.future_hits(units,hb.ward_x,hb.ward_y,650,0.3)>0 then
			wx, wy = hb.ward_x, hb.ward_y
		else
			local u = ctx.focus or fight.nearest(hx, hy, units)
			if u then
				local dx, dy = u.x - hx, u.y - hy
				local d = math.max(1, math.sqrt(dx * dx + dy * dy))
				local place_d = math.min(rng - 40, math.max(220, d * 0.65))
				wx, wy = hx + dx / d * place_d, hy + dy / d * place_d
			end
		end
		if wx then
			return hb.place("ward",ward, wx, wy, ctx)
		end
	end
	return false
end

-- =============================================================================
-- GYROCOPTER: Flak (+ Satanic sync) -> Homing Missile (+ Aviator's Radio!) ->
--             Rocket Barrage (+ Rocket Rig turret on bosses!) ->
--             VECTOR-STEERED Call Down (+ Wingman's Badge / Napalm Array!)
-- =============================================================================
-- Compute optimal directional vector end-point (ex, ey) for Gyrocopter Call Down starting at (sx, sy):
-- leads moving bosses along their velocity vector, or aligns the strike line through the densest
-- secondary cluster of enemies so EVERY rocket strike lands on targets!
function hb.gyro_calldown_dir(hx, hy, sx, sy, units, focus)
	-- 1) Pick best line direction across 12 compass rays + direct target-to-target rays from (sx, sy)
	local best_dx, best_dy, best_sc = nil, nil, -1
	local function eval_dir(ux, uy)
		local sc = 0
		for i = 1, #units do
			local u = units[i]
			-- Predict enemy position 1.4s ahead (average Call Down strike delay)
			local px = u.x + (u.vx or 0) * 1.4
			local py = u.y + (u.vy or 0) * 1.4
			local rx, ry = px - sx, py - sy
			local along = rx * ux + ry * uy
			if along >= -180 and along <= 1050 then
				local side = math.abs(rx * uy - ry * ux)
				if side <= 340 then
					local w = (u.weight or 1) * (u.big and 2.2 or 1.0)
					if focus and u.npc == focus.npc then w = w * 1.4 end
					-- Slight preference for hits in the 120..850u follow-up strike band
					if along >= 100 and along <= 850 then w = w * 1.2 end
					sc = sc + w
				end
			end
		end
		if sc > best_sc then
			best_sc, best_dx, best_dy = sc, ux, uy
		end
	end
	-- Candidate A: focus/boss velocity direction (tracks moving bosses cleanly!)
	if focus then
		local vx, vy = focus.vx or 0, focus.vy or 0
		local sp = math.sqrt(vx * vx + vy * vy)
		if sp >= 40 then
			eval_dir(vx / sp, vy / sp)
		end
	end
	-- Candidate B: ray from (sx, sy) toward each other enemy within 1050u
	for i = 1, #units do
		local u = units[i]
		local rx, ry = u.x - sx, u.y - sy
		local rl = math.sqrt(rx * rx + ry * ry)
		if rl >= 90 and rl <= 1150 then
			eval_dir(rx / rl, ry / rl)
		end
	end
	-- Candidate C: 8 compass directions around (sx, sy)
	for k = 0, 7 do
		local ang = k * 0.785398
		eval_dir(math.cos(ang), math.sin(ang))
	end
	if not best_dx then
		local dx, dy = sx - hx, sy - hy
		local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
		best_dx, best_dy = dx / dl, dy / dl
	end
	return sx + best_dx * 650, sy + best_dy * 650
end

function hb.gyro(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local has_radio = hb.has_mod(hero, "modifier_item_dark_carnival_relic_aviators_radio")
	local has_wing = hb.has_mod(hero, "modifier_item_dark_carnival_relic_wingmans_badge")
	local has_napalm = hb.has_mod(hero, "modifier_item_dark_carnival_relic_napalm_array")
	local has_rig = hb.has_mod(hero, "modifier_item_dark_carnival_relic_rocket_rig")

	-- 1) Flak Cannon (+ sync Satanic if hurt while pack/boss is in attack range!)
	local flak = hb.find_ab(hero, {"gyrocopter_flak_cannon"}, allow_fn)
	if flak and hb.ready_ok(hero, flak, ctx) then
		local n_flak = hb.enemies_in(units, hx, hy, 1100)
		if (n_flak >= 2 or ctx.big) and hb.enemies_in(units,hx,hy,(NPC.GetAttackRange(hero) or 365)+(NPC.GetAttackRangeBonus(hero) or 0)+120) > 0 then
			if ctx.hp < 0.72 and not NPC.HasState(hero, MUTED) then
				local sat = NPC.GetItem(hero, "item_satanic", true)
				if sat and ready(hero, sat) then
					Ability.CastNoTarget(sat, false, ctx.push == true, true, ctx.tag)
					mark(sat)
				end
			end
			return hb.cast_nt(flak, ctx)
		end
	end

	-- 2) Homing Missile (DC: applies dmg amp; Aviator's Radio triggers a FREE Call Down at impact!)
	local mis = hb.find_ab(hero, {"gyrocopter_homing_missile_dc", "gyrocopter_homing_missile"}, allow_fn)
	if mis and hb.ready_ok(hero, mis, ctx) then
		local rng = hb.ab_range(hero, mis, 1050)
		local u = fight.best_unit(hx, hy, units, rng, has_radio and 400 or 0, ctx.focus, true)
		if u and (u.big or u.hero or has_radio or ctx.mana >= 0.25) then
			return hb.cast_tgt(mis, u.npc, ctx)
		end
	end

	-- 3) Rocket Barrage: handles standard NO_TARGET AND Rocket Rig souvenir (ally buff or ground turret — works on solo bosses too!)
	local rb = hb.find_ab(hero, {"gyrocopter_rocket_barrage_dc", "gyrocopter_rocket_barrage"}, allow_fn)
	if rb and hb.ready_ok(hero, rb, ctx) then
		local beh = hb.ab_beh(rb)
		if has(beh, B_POINT) or has(beh, B_UNIT) or has_rig then
			local rng = hb.ab_range(hero, rb, 800)
			if has(beh, B_UNIT) then
				local ally = hb.best_ally(hero, rng, "frontline", units)
				if ally then
					local ax, ay = origin(ally)
					local an, asc = hb.enemies_in(units, ax, ay, 440)
					if an >= 2 or asc >= 2.2 then
						return hb.cast_tgt(rb, ally, ctx)
					end
				end
			end
			if has(beh, B_POINT) then
				local x, y, sc, hits = fight.best_circle(hx, hy, units, 420, rng, 0.1, ctx.focus)
				if x and (hits >= 2 or sc >= 2.0 or ctx.big) then
					return hb.cast_pos(rb, x, y, ctx)
				end
			end
		else
			if hb.future_hits(units,hx,hy,hb.radius(rb,400),0.3)>=1 then
				return hb.cast_nt(rb, ctx)
			end
		end
	end

	-- 4) Call Down: ALWAYS vector-steered along moving boss velocity / densest secondary enemy line!
	--    (In Dota 2 7.35+ & Dark Carnival Call Down is vector-targeted; sending VECTOR_TARGET_POSITION + CAST_POSITION
	--    steers the strike line even if high behavior bits shift, and cleanly falls back to CAST_POSITION otherwise.)
	--    Wingman's Badge summons 2 Wingmen per strike & Napalm Array leaves burning DoT -> fire eagerly on bosses!
	local cd = hb.find_ab(hero, {"gyrocopter_call_down_dc", "gyrocopter_call_down"}, allow_fn)
	if cd and hb.ready_ok(hero, cd, ctx) and (precious_ok(ctx) or has_wing or has_napalm) then
		local rng = hb.ab_range(hero, cd, 1000)
		local sx, sy, sc, hits = fight.best_circle(hx, hy, units, 460, rng, 1.0, ctx.focus)
		local ok_cd = sx and (hits >= 3 or sc >= 3.0 or ((has_wing or has_napalm) and (hits >= 2 or sc >= 2.2)))
		if ok_cd then
			local ex, ey = hb.gyro_calldown_dir(hx, hy, sx, sy, units, ctx.focus)
			return hb.cast_vec(cd, sx, sy, ex, ey, ctx)
		end
	end
	return false
end

-- =============================================================================
-- SNIPER: Concussive Grenade peel -> Active Headshot (Sawed-Off Barrel!) ->
--         Shrapnel (no double-stack!) -> Safe Take Aim (+ Drum Mag) -> Assassinate (+ Training Scope)
-- =============================================================================
end
