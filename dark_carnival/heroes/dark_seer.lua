return function(scope)
local hb, origin, precious_ok, dist = scope.hb, scope.origin, scope.precious_ok, scope.dist
local fight, special, has, B_POINT = scope.fight, scope.special, scope.has, scope.B_POINT
local B_UNIT = scope.B_UNIT

function hb.dark_seer(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 1) Wall of Replica right after Vacuum (or on dense pack/boss) using VECTOR TARGETING!
	local wall = hb.find_ab(hero, {"dark_seer_wall_of_replica_dc", "dark_seer_wall_of_replica"}, allow_fn)
	if wall and hb.ready_ok(hero, wall, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, wall, 1000)
		local wx, wy
		if hb.vac_x and (t - hb.vac_t) <= 1.8 and dist(hx, hy, hb.vac_x, hb.vac_y) <= rng
			and hb.future_hits(units,hb.vac_x,hb.vac_y,360,0.25)>0 then
			wx, wy = hb.vac_x, hb.vac_y
		else
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 320, rng, 0.3, ctx.focus)
			if x and (hits >= 4 or sc >= 3.5) then wx, wy = x, y end
		end
		if wx then
			local dx, dy = wx - hx, wy - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local nx, ny = dx / dl, dy / dl
			return hb.cast_vec(wall, wx, wy, wx - ny * 450, wy + nx * 450, ctx)
		end
	end

	-- 2) Vacuum: pull pack together and remember coordinates for Wall!
	local vac = hb.find_ab(hero, {"dark_seer_vacuum_dc", "dark_seer_vacuum"}, allow_fn)
	if vac and hb.ready_ok(hero, vac, ctx) then
		local rng = hb.ab_range(hero, vac, 550)
		local rad = special(vac, {"radius"})
		if rad <= 0 then rad = 450 end
		local x, y, sc, hits = fight.best_circle(hx, hy, units, rad, rng, 0.25, ctx.focus)
		if x and (hits >= 3 or sc >= 3.0) then
			return hb.place("vac",vac, x, y, ctx)
		end
	end

	-- 3) Surge on hurt/kiting ally or self (Damathryx' Belt heals as target moves -> cast off-CD!)
	local surge = hb.find_ab(hero, {"dark_seer_surge_dc", "dark_seer_surge"}, allow_fn)
	if surge and hb.ready_ok(hero, surge, ctx) then
		local rng = hb.ab_range(hero, surge, 600)
		if ctx.formation then
			local wounded = hb.best_ally(hero, rng, "hurt", units)
			if wounded and Entity.GetHealth(wounded) < Entity.GetMaxHealth(wounded) * 0.30 then
				return hb.cast_tgt(surge, wounded, ctx)
			end
		end
		local belt = hb.has_mod(hero, "modifier_item_dark_carnival_relic_damathryx_belt")
		if ctx.kiting or ctx.hp < (belt and 0.88 or 0.62) then
			return hb.cast_tgt(surge, hero, ctx)
		end
		local ally = hb.best_ally(hero, rng, "hurt", units)
		if ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) < (belt and 0.88 or 0.62) then
			return hb.cast_tgt(surge, ally, ctx)
		end
		if belt and #units >= 2 then
			local fl = hb.best_ally(hero, rng, "frontline", units)
			return hb.cast_tgt(surge, fl or hero, ctx)
		end
	end

	-- 4) Ion Shell: Ishkafel's Kaleidoscope souvenir allows ground placement (and disables enemy targeting) -> place cleanly!
	local shell = hb.find_ab(hero, {"dark_seer_ion_shell_dc", "dark_seer_ion_shell"}, allow_fn)
	if shell and hb.ready_ok(hero, shell, ctx) then
		local beh = hb.ab_beh(shell)
		local kaleid = hb.has_mod(hero, "modifier_item_dark_carnival_relic_ishkafels_kaleidoscope")
		if kaleid and has(beh, B_POINT) then
			local rng = hb.ab_range(hero, shell, 700)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 260, rng, 0.2, ctx.focus)
			if x and (hits >= 2 or sc >= 2.0) then
				return hb.cast_pos(shell, x, y, ctx)
			end
		end
		if ctx.formation and has(beh, B_UNIT) and not kaleid then
			local rng = hb.ab_range(hero, shell, 700)
			local ally, best
			for _, mate in ipairs(fight.heroes()) do
				if mate ~= hero and Entity.IsAlive(mate) and Entity.GetTeamNum(mate) == Entity.GetTeamNum(hero)
					and not NPC.IsRanged(mate) and not NPC.IsIllusion(mate)
					and not NPC.HasModifier(mate, "modifier_dark_seer_ion_shell") then
					local pos = Entity.GetAbsOrigin(mate)
					local n = hb.enemies_in(units, pos.x, pos.y, 370)
					if n > (best or 0) and dist(hx, hy, pos.x, pos.y) <= rng then ally, best = mate, n end
				end
			end
			if ally then return hb.cast_tgt(shell, ally, ctx) end
		end
		if fight.cast_spell(shell, ctx) then return true, 0.2, false end
		if has(beh, B_POINT) then
			local rng = hb.ab_range(hero, shell, 700)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 250, rng, 0.2, ctx.focus)
			if x and (hits >= 2 or sc >= 2.0) then
				return hb.cast_pos(shell, x, y, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.oracle              = hb.oracle
hb.DISPATCH.dazzle              = hb.dazzle
hb.DISPATCH.keeper_of_the_light = hb.kotl
hb.DISPATCH.crystal_maiden      = hb.cm
hb.DISPATCH.dark_seer           = hb.dark_seer
--#endregion
end
