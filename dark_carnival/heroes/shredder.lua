return function(scope)
local hb, origin, has, B_NO_TARGET = scope.hb, scope.origin, scope.has, scope.B_NO_TARGET
local fight, attack_damage, dist = scope.fight, scope.attack_damage, scope.dist

--#region Heroes: Specialists (Timbersaw, Muerta, Hoodwink, Snapfire, Techies)

-- =============================================================================
-- TIMBERSAW (SHREDDER): Active Reactive Armor (Scepter) -> Whirling Death ->
--                       Dual/Twisted Chakrams -> Safe Timber Chain via Trees.GetAll()
-- =============================================================================
function hb.find_chain_tree(hx, hy, units, rng, escape_mode)
	if not Trees or not Trees.GetAll then return nil, nil end
	local ok_t, all_t = pcall(Trees.GetAll)
	if not (ok_t and type(all_t) == "table") then return nil, nil end
	local best_x, best_y, best_sc = nil, nil, -999
	for i = 1, #all_t do
		local tr = all_t[i]
		local alive = not Tree or not Tree.IsActive or (pcall(Tree.IsActive, tr) and Tree.IsActive(tr))
		if alive and Entity.IsAlive(tr) then
			local tp = Entity.GetAbsOrigin(tr)
			local dx, dy = tp.x - hx, tp.y - hy
			local d = math.sqrt(dx * dx + dy * dy)
			if d >= 280 and d <= rng then
				local land_n = hb.enemies_in(units, tp.x, tp.y, 260)
				if escape_mode then
					if land_n == 0 then
						local sc = d * 0.01
						if sc > best_sc then best_sc, best_x, best_y = sc, tp.x, tp.y end
					end
				elseif land_n <= 2 then
					local nx, ny = dx / d, dy / d
					local hits, wsum = 0, 0
					for j = 1, #units do
						local u = units[j]
						local rx, ry = u.x - hx, u.y - hy
						local along = rx * nx + ry * ny
						if along >= 60 and along <= d - 40 then
							local side = math.abs(rx * ny - ry * nx)
							if side <= 220 then hits, wsum = hits + 1, wsum + (u.weight or 1) end
						end
					end
					if hits >= 2 or wsum >= 2.8 then
						local sc = wsum - land_n * 1.5 - d * 0.001
						if sc > best_sc then best_sc, best_x, best_y = sc, tp.x, tp.y end
					end
				end
			end
		end
	end
	return best_x, best_y
end

function hb.timber(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Active Reactive Armor (Aghanim's Scepter shield)
	local ra = hb.find_ab(hero, {"shredder_reactive_armor_dc", "shredder_reactive_armor"}, allow_fn)
	if ra and hb.ready_ok(hero, ra, ctx) and has(hb.ab_beh(ra), B_NO_TARGET) then
		if hb.enemies_in(units, hx, hy, 520) >= 1 then
			return hb.cast_nt(ra, ctx)
		end
	end

	-- 2) Whirling Death (instant pure/magic nuke around self)
	local wd = hb.find_ab(hero, {"shredder_whirling_death_dc", "shredder_whirling_death"}, allow_fn)
	if wd and hb.ready_ok(hero, wd, ctx) then
		if fight.contact_targets(wd, units, hx, hy, 300) >= 1 then
			return hb.cast_nt(wd, ctx)
		end
	end

	-- 3) Chakram / Chakram 2 / Twisted Chakram (Warped Saw souvenir!)
	local ch_list = {"shredder_chakram", "shredder_chakram_2", "shredder_twisted_chakram"}
	local atk_d = attack_damage(hero)
	for i = 1, #ch_list do
		local ch = hb.find_ab(hero, {ch_list[i]}, allow_fn)
		if ch and hb.ready_ok(hero, ch, ctx) and ctx.mana >= 0.18 then
			local rng = hb.ab_range(hero, ch, 1200)
			local eff_rng = math.min(rng, ctx.kiting and 680 or 880)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 240, eff_rng, 0.4, ctx.focus)
			if x and hits >= 1 then
				local ch_hp, ch_boss = 0, false
				for j = 1, #units do
					local u = units[j]
					if u.visible ~= false and not u.decoy then
						local ux, uy = u.x + u.vx * 0.4, u.y + u.vy * 0.4
						local lim = 240 + (u.hull or 24) * 0.5
						local dx, dy = ux - x, uy - y
						if dx * dx + dy * dy <= lim * lim then
							if u.big or u.hero then ch_boss = true end
							ch_hp = ch_hp + (u.big and 99999 or (u.hp or 0))
						end
					end
				end
				local ok_ch = false
				if ctx.kiting then
					ok_ch = hits >= 3 or ch_boss or sc >= 2.8
				else
					ok_ch = ch_boss or (hits >= 2 and ch_hp > atk_d * 1.8)
				end
				if ok_ch then
					return hb.cast_pos(ch, x, y, ctx)
				end
			end
		end
	end

	-- 4) Safe Timber Chain (escape at low HP, safe path nuke through enemies, Whirlwind Rig eager, or Lifeline Chain ally!)
	local tc = hb.find_ab(hero, {"shredder_timber_chain_dc", "shredder_timber_chain"}, allow_fn)
	if tc and hb.ready_ok(hero, tc, ctx) then
		local rng = hb.ab_range(hero, tc, 1050)
		local escape = ctx.hp < 0.42 and hb.enemies_in(units, hx, hy, 350) >= 2
		local ww_rig = hb.has_mod(hero, "modifier_item_dark_carnival_relic_whirlwind_rig")
		if escape then
			local tx, ty = hb.find_chain_tree(hx, hy, units, rng, true)
			if tx then return hb.cast_pos(tc, tx, ty, ctx) end
		elseif ctx.hp >= (ww_rig and 0.44 or 0.50) then
			local tx, ty = hb.find_chain_tree(hx, hy, units, rng, false)
			if tx then return hb.cast_pos(tc, tx, ty, ctx) end
		end
		-- Lifeline Chain souvenir: can chain to an ally hero (grants barrier & pulls toward them!)
		if hb.has_mod(hero, "modifier_item_dark_carnival_relic_lifeline_chain") then
			local ally = hb.best_ally(hero, rng, escape and "hurt" or "frontline", units)
			if ally then
				local ax, ay = origin(ally)
				local d_a = dist(hx, hy, ax, ay)
				local ahp = Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))
				if d_a >= 250 and (escape or ahp < 0.58) then
					return hb.cast_pos(tc, ax, ay, ctx)
				end
			end
		end
	end
	return false
end

-- =============================================================================
-- MUERTA: Pierce the Veil (+ Veilwalker's Shroud!) -> Spectral Blast (cone peel!) ->
--         The Calling -> Dead Shot (vector/unit/point)
-- =============================================================================
end
