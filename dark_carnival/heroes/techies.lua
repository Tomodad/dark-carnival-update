return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local has, B_UNIT, B_POINT, B_NO_TARGET = scope.has, scope.B_UNIT, scope.B_POINT, scope.B_NO_TARGET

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
		local x,y=hb.new_zone("mine",ctx,400,rng,0.4,355,1,math.huge)
		if x then return hb.place("mine",lm,x,y,ctx,6) end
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

hb.DISPATCH.techies = hb.techies
end
