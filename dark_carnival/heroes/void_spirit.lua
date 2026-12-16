return function(scope)
local hb, origin, fight = scope.hb, scope.origin, scope.fight

-- =============================================================================
-- VOID SPIRIT: Resonant Pulse (+ Reverberating Gloves!) -> Vector Aether Remnant ->
--              Dissimilate (dodge/nuke!) -> Safe Astral Step (+ Dimensional Blade / Aether Echoes)
-- =============================================================================
function hb.void_spirit(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Resonant Pulse (physical shield + AoE nuke; Reverberating Gloves adds huge AS!)
	local rp = hb.find_ab(hero, {"void_spirit_resonant_pulse_dc", "void_spirit_resonant_pulse"}, allow_fn)
	if rp and hb.ready_ok(hero, rp, ctx) then
		if hb.future_hits(units,hx,hy,hb.radius(rp,500),Ability.GetCastPoint(rp,false) or 0)>=1 then
			return hb.cast_nt(rp, ctx)
		end
	end

	-- 2) Aether Remnant (VECTOR TARGETING: place at edge of cluster facing into pack!)
	local ar = hb.find_ab(hero, {"void_spirit_aether_remnant_dc", "void_spirit_aether_remnant"}, allow_fn)
	if ar and hb.ready_ok(hero, ar, ctx) then
		local rng = hb.ab_range(hero, ar, 850)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 260, rng, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.30) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local nx, ny = dx / dl, dy / dl
			return hb.cast_vec(ar, x - nx * 120, y - ny * 120, x + nx * 350, y + ny * 350, ctx)
		end
	end

	-- 3) Dissimilate (phase invuln dodge at low HP OR AoE slam on >= 3 enemies!)
	local dis = hb.find_ab(hero, {"void_spirit_dissimilate"}, allow_fn)
	if dis and hb.ready_ok(hero, dis, ctx) then
		local n_d = hb.enemies_in(units, hx, hy, 450)
		-- Damage is applied on exit. Use the center portal for offensive
		-- planning and keep the emergency escape independent of the forecast.
		local phase=scope.special(dis,{"phase_duration"})
		if phase<=0 then phase=1.1 end
		if phase<=1.1 and fight.has_relic(hero,"rift_aid_kit") then
			-- The souvenir adds 1.5 s. A live upgraded value already includes it.
			phase=phase+1.5
		end
		local radius=scope.special(dis,{"damage_radius"})
		local delay=(Ability.GetCastPoint(dis,false) or 0.3)+phase
		local count,elite=hb.contact(ctx,radius>0 and radius or 275,delay)
		if (ctx.hp < 0.48 and n_d >= 1) or count>=3 or elite then
			return hb.cast_nt(dis, ctx)
		end
	end

	-- 4) Astral Step (dash through enemy line when safe; Dimensional Blade grants 3 huge 700u cleave attacks,
	--    Aether Echoes spawns Remnants at start+end -> fire eagerly on bosses/packs!)
	local as = hb.find_ab(hero, {"void_spirit_astral_step"}, allow_fn)
	if as and not ctx.kiting and not ctx.dodge_pending and hb.ready_ok(hero, as, ctx) and ctx.hp >= 0.44 then
		local cap=scope.special(as,{"max_travel_distance"})
		local rng=hb.ab_range(hero,as,cap>0 and cap or 900)
		if cap>0 then rng=math.min(rng,cap) end
		if ctx.hp<0.65 and Ability.GetCurrentCharges then
			local ok, charges = pcall(Ability.GetCurrentCharges, as)
			if ok and charges==1 then return false end
		end
		local eager_step = hb.has_mod(hero, "modifier_item_dark_carnival_relic_dimensional_blade")
			or hb.has_mod(hero, "modifier_item_dark_carnival_relic_aether_echoes")
		local x, y, sc, hits = fight.best_line(hx, hy, units, 200, rng, 0, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or (eager_step and (hits >= 1 and (ctx.big or sc >= 1.5)))) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local step_d = math.min(rng - 40, math.max(300, dl + 140))
			local lx, ly = hx + dx / dl * step_d, hy + dy / dl * step_d
			if hb.enemies_in(units, lx, ly, 260) <= 3 and fight.safe_dash(ctx, lx, ly) then
				return hb.cast_pos(as, lx, ly, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.void_spirit = hb.void_spirit
end
