return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_UNIT, B_POINT = scope.dist, scope.has, scope.B_UNIT, scope.B_POINT
local B_VECTOR, fighting_range = scope.B_VECTOR, scope.fighting_range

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

	-- 2) The Calling (silence + slow AoE!)
	local call = hb.find_ab(hero, {"muerta_the_calling"}, allow_fn)
	if call and hb.ready_ok(hero, call, ctx) then
		local rng = hb.ab_range(hero, call, 700)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.35, ctx.focus)
		if x and (hits>=2 or sc>=2.2) and hb.future_hits(units,x,y,450,0.75)>=math.min(2,hits) then
			return hb.cast_pos(call, x, y, ctx)
		end
	end

	-- 3) Spectral Blast (Dark Carnival custom POINT cone: knockback + ethereal peel!)
	local sb = hb.find_ab(hero, {"muerta_spectral_blast"}, allow_fn)
	if sb and hb.ready_ok(hero, sb, ctx) then
		local rng = hb.ab_range(hero, sb, 650)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 300, rng, 1200, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.5 or hb.enemies_in(units, hx, hy, 360) >= 1) then
			return hb.cast_pos(sb, x, y, ctx)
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

hb.DISPATCH.muerta = hb.muerta
end
