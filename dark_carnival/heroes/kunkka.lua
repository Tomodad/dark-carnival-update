return function(scope)
local fight, special, hb, origin = scope.fight, scope.special, scope.hb, scope.origin
local precious_ok = scope.precious_ok

function fight.cleave_score(hero, units, target, hx, hy)
	local tide = NPC.GetAbility(hero, "kunkka_tidebringer") or NPC.GetAbility(hero, "kunkka_tidebringer_dc")
	if not tide or (Ability.GetCooldown(tide) or 0) > 0 then return 0 end
	local dx, dy = target.x - hx, target.y - hy
	local length = math.max(1, math.sqrt(dx*dx + dy*dy))
	local reach = special(tide, {"cleave_distance"})
	if reach <= 0 then reach = 650 end
	local count = 0
	for _, unit in ipairs(units) do
		if unit ~= target and not unit.decoy and unit.visible ~= false then
			local x, y = unit.x - target.x, unit.y - target.y
			local along = (dx*x + dy*y) / length
			if along > 0 and along <= reach and math.abs(dx*y - dy*x) / length < 145 + 220*along/reach then
				count = count + 1
			end
		end
	end
	return math.min(count, 7)
end

function hb.kunkka(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Torrent Storm (Scepter AoE on big pack/boss)
	local ts = hb.find_ab(hero, {"kunkka_torrent_storm"}, allow_fn)
	if ts and hb.ready_ok(hero, ts, ctx) and precious_ok(ctx) then
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 750, 1100, 0.5, ctx.focus)
		if x and (hits >= 4 or sc >= 3.8) then
			return hb.cast_pos(ts, x, y, ctx)
		end
	end

	-- 2) Ghostship (line through cluster for AoE stun + Rum buff; Captain's Wheel spawns Torrents!)
	local ship = hb.find_ab(hero, {"kunkka_ghostship"}, allow_fn)
	if ship and hb.ready_ok(hero, ship, ctx) and precious_ok(ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 425, 1300, 650, 0.5, ctx.focus)
		if x and (hits >= 3 or sc >= 3.0) then
			return hb.cast_pos(ship, x, y, ctx)
		end
	end

	-- 3) Torrent (with Tiny Boat souvenir automatically sends a mini-Ghostship too!)
	local tor = hb.find_ab(hero, {"kunkka_torrent"}, allow_fn)
	if tor and hb.ready_ok(hero, tor, ctx) then
		local rng = hb.ab_range(hero, tor, 1300)
		local x, y, sc, hits = fight.best_circle(hx, hy, units,hb.radius(tor,240),rng,1.1,ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.35) then
			return hb.cast_pos(tor, x, y, ctx)
		end
	end

	-- 4) Tidal Wave (Shard knockback wave)
	local tw = hb.find_ab(hero, {"kunkka_tidal_wave"}, allow_fn)
	if tw and hb.ready_ok(hero, tw, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 550, 1100, 700, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.4) then
			return hb.cast_pos(tw, x, y, ctx)
		end
	end

	-- 5) X Marks the Spot (DC: NO_TARGET bonus MS + armor buff! With Sea Legs spawns Torrents every 300u walked!)
	local xm = hb.find_ab(hero, {"kunkka_x_marks_the_spot_dc"}, allow_fn)
	if xm and hb.ready_ok(hero, xm, ctx) then
		local sea = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sea_legs")
		if hb.enemies_in(units, hx, hy, 750) >= (sea and 1 or 2) or ctx.big or ctx.hp < 0.68 then
			return hb.cast_nt(xm, ctx)
		end
	end
	return false
end

hb.DISPATCH.axe              = hb.axe
hb.DISPATCH.legion_commander = hb.legion
hb.DISPATCH.mars             = hb.mars
hb.DISPATCH.dawnbreaker      = hb.dawnbreaker
hb.DISPATCH.spirit_breaker   = hb.spirit_breaker
hb.DISPATCH.kunkka           = hb.kunkka
--#endregion
end
