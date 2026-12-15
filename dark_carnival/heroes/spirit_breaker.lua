return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_UNIT, B_POINT = scope.dist, scope.has, scope.B_UNIT, scope.B_POINT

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
	if chg and not ctx.kiting and not ctx.dodge_pending and hb.ready_ok(hero, chg, ctx) and ctx.hp >= 0.46
		and not hb.has_mod(hero, "modifier_spirit_breaker_charge_of_darkness") then
		local best_u, best_score = nil, -math.huge
		for i = 1, #units do
			local u = units[i]
			local d = dist(hx, hy, u.x, u.y)
			if d>420 and d<=1600 and not u.immune and (u.big or u.hero or #units>=3) then
				local lead=math.min(1.2,0.1+d/900)
				local x,y=u.x+(u.vx or 0)*lead,u.y+(u.vy or 0)*lead
				local n = hb.line_hits(ctx,x,y,135,0.1,900)
				local score = (u.weight or 1)+math.min(4,n)*0.7-d/1800
				if (u.big or u.hero or n>=2) and score>best_score and dist(hx,hy,x,y)<=1600
					and fight.safe_dash(ctx,u.x,u.y) and fight.safe_dash(ctx,x,y) then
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

hb.DISPATCH.spirit_breaker = hb.spirit_breaker
end
