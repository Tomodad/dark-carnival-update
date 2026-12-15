return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local attack_damage = scope.attack_damage

function hb.lina(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Flame Cloak (Scepter spell amp + flying + magic resist)
	local fc = hb.find_ab(hero, {"lina_flame_cloak"}, allow_fn)
	if fc and hb.ready_ok(hero, fc, ctx) and (ctx.big or #units >= 3 or ctx.hp < 0.65) then
		return hb.cast_nt(fc, ctx)
	end

	-- 2) Light Strike Array (Brightest Core launches fireballs toward nearest enemies!)
	local lsa = hb.find_ab(hero, {"lina_light_strike_array"}, allow_fn)
	if lsa and hb.ready_ok(hero, lsa, ctx) then
		local rng = hb.ab_range(hero, lsa, 625)
		local x, y, sc, hits = fight.best_circle(hx, hy, units,hb.radius(lsa,250),rng,0.6,ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.kiting or ctx.trapped) then
			return hb.cast_pos(lsa, x, y, ctx)
		end
	end

	-- 3) Dragon Slave (Dancing Dragon spawns Light Strike Arrays along its full line!)
	local ds = hb.find_ab(hero, {"lina_dragon_slave_dc", "lina_dragon_slave"}, allow_fn)
	if ds and hb.ready_ok(hero, ds, ctx) then
		local rng = hb.ab_range(hero, ds, 1075)
		if hb.has_mod(hero, "modifier_item_dark_carnival_relic_dancing_dragon") then rng = math.max(rng, 1450) end
		local x, y, sc, hits = fight.best_line(hx, hy, units, 260, rng, 1200, 0.35, ctx.focus)
		if x and (hits >= 2 or sc >= 1.8 or ctx.mana >= 0.30) then
			return hb.cast_pos(ds, x, y, ctx)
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

hb.DISPATCH.lina = hb.lina
end
