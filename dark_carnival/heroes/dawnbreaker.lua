return function(scope)
local hb, origin, has, B_NO_TARGET = scope.hb, scope.origin, scope.has, scope.B_NO_TARGET
local precious_ok, fight, B_POINT, B_UNIT = scope.precious_ok, scope.fight, scope.B_POINT, scope.B_UNIT
local dist = scope.dist

function hb.dawnbreaker(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Active Luminosity (Solar Battery souvenir: huge AS + powered-up crit heals!)
	local lum = hb.find_ab(hero, {"dawnbreaker_luminosity_dc"}, allow_fn)
	if lum and hb.ready_ok(hero, lum, ctx) and has(hb.ab_beh(lum), B_NO_TARGET) then
		if hb.future_hits(units, hx, hy, 550, 0.3) >= 1 then
			return hb.cast_nt(lum, ctx)
		end
	end

	-- 2) Solar Guardian (debuff-immune in DC! Save hurt ally or slam big pack; Pulsar Explosion fires 8 Celestial Hammers!)
	local sg = hb.find_ab(hero, {"dawnbreaker_solar_guardian"}, allow_fn)
	local pulsar = hb.has_mod(hero, "modifier_item_dark_carnival_relic_pulsar_explosion")
	if sg and hb.ready_ok(hero, sg, ctx) and not ctx.kiting then
		local ally_hurt = hb.best_ally(hero, 0, "hurt", units)
		if ally_hurt then
			local ahp = Entity.GetHealth(ally_hurt) / math.max(1, Entity.GetMaxHealth(ally_hurt))
			if ahp < 0.45 then
				local ax, ay = origin(ally_hurt)
				if not ctx.danger_fn or (ctx.danger_fn(ax,ay) or 0) <= 0.25 then return hb.cast_pos(sg, ax, ay, ctx) end
			end
		end
		if precious_ok(ctx) or pulsar then
			local ally_fl = hb.best_ally(hero, 0, "frontline", units)
			if ally_fl then
				local ax, ay = origin(ally_fl)
				local an, asc = hb.enemies_in(units, ax, ay, 520)
				if an >= (pulsar and 2 or 3) or (pulsar and asc >= 2.5) then
					if not ctx.danger_fn or (ctx.danger_fn(ax,ay) or 0) <= 0.25 then return hb.cast_pos(sg, ax, ay, ctx) end
				end
			elseif pulsar and ctx.big and hb.enemies_in(units, hx, hy, 500) >= 1 then
				return hb.cast_pos(sg, hx, hy, ctx)
			end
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
