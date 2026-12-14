return function(scope)
local hb, origin, has, B_UNIT = scope.hb, scope.origin, scope.has, scope.B_UNIT
local fight, precious_ok, MAGIC_IMMUNE, B_POINT = scope.fight, scope.precious_ok, scope.MAGIC_IMMUNE, scope.B_POINT
local dist = scope.dist

function hb.cm(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 1) Chilling Cane souvenir toggle (+spell dmg, +mana cost)
	local cane = hb.find_ab(hero, {"dark_carnival_chilling_cane"}, allow_fn)
	if cane and (Ability.GetLevel(cane) or 0) > 0 and not Ability.IsHidden(cane) and (t - hb.last_cane_t) >= 0.8 then
		local is_on = Ability.GetToggleState(cane)
		if not is_on and ctx.mana >= 0.30 then
			Ability.Toggle(cane, false, ctx.push == true, true, ctx.tag)
			hb.last_cane_t = t
		elseif is_on and ctx.mana < 0.14 then
			Ability.Toggle(cane, false, ctx.push == true, true, ctx.tag)
			hb.last_cane_t = t
		end
	end

	-- 2) Brilliance Aura (Dark Carnival: FRIENDLY UNIT_TARGET active mana restore!)
	local aura = hb.find_ab(hero, {"crystal_maiden_brilliance_aura_dc"}, allow_fn)
	if aura and hb.ready_ok(hero, aura, ctx) and has(hb.ab_beh(aura), B_UNIT) then
		local rng = hb.ab_range(hero, aura, 800)
		if ctx.mana < (ctx.formation and 0.50 or 0.72) then
			return hb.cast_tgt(aura, hero, ctx)
		end
		local ally = hb.best_ally(hero, rng, "mana", units)
		if ally then
			local mxm = NPC.GetMaxMana(ally) or 0
			if mxm > 0 and (NPC.GetMana(ally) or 0) / mxm < (ctx.formation and 0.50 or 0.55) then
				return hb.cast_tgt(aura, ally, ctx)
			end
		end
	end

	-- 3) Frostbite (piercing enemy shard; Miniature Igloo allows targeting hurt/frontline ALLIES + self for heal & counter-freeze!)
	local fb = hb.find_ab(hero, {"crystal_maiden_frostbite_dc", "crystal_maiden_frostbite"}, allow_fn)
	if fb and hb.ready_ok(hero, fb, ctx) then
		local rng = hb.ab_range(hero, fb, 600)
		local igloo = hb.has_mod(hero, "modifier_item_dark_carnival_relic_miniature_igloo")
		if igloo then
			if ctx.hp < 0.52 then
				return hb.cast_tgt(fb, hero, ctx)
			end
			local ally = hb.best_ally(hero, rng, "hurt", units)
			if ally then
				local ahp = Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))
				if ahp < 0.58 then
					return hb.cast_tgt(fb, ally, ctx)
				end
			end
		end
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		if u and (u.big or u.hero or ctx.mana >= 0.25) then
			return hb.cast_tgt(fb, u.npc, ctx)
		end
	end

	-- 4) Crystal Nova (global + Glacial Guard ally barrier with Frosty Locket!)
	local nova = hb.find_ab(hero, {"crystal_maiden_crystal_nova_dc", "crystal_maiden_crystal_nova"}, allow_fn)
	if nova and hb.ready_ok(hero, nova, ctx) then
		local locket = hb.has_mod(hero, "modifier_item_dark_carnival_relic_frosty_locket")
		local rng = locket and 2200 or hb.ab_range(hero, nova, 700)
		if locket then
			local ally = hb.best_ally(hero, rng, "hurt", units)
			if ally then
				local ahp = Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))
				local ax, ay = origin(ally)
				if ahp < 0.65 and hb.enemies_in(units, ax, ay, 450) >= 1 then
					return hb.cast_pos(nova, ax, ay, ctx)
				end
			end
		end
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 425, rng, 0.3, ctx.focus)
		if x and ((ctx.formation and (hits >= 7 or (ctx.focus and fight.elite(ctx.focus)))) or (not ctx.formation and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.35))) then
			return hb.cast_pos(nova, x, y, ctx)
		end
	end

	-- 5) Freezing Field: supports BOTH standard NO_TARGET and Arctic Coat POINT-targeted (steered at 60Hz!)
	--    STRICT boss/pack targeting:
	--      * NEVER waste Freezing Field on 1 lone creep (even if a boss is elsewhere on the map!).
	--      * When a boss or enemy hero is present in units, ALWAYS require the Freezing Field AoE to actually HIT the boss/hero!
	local ff = hb.find_ab(hero, {"crystal_maiden_freezing_field_dc", "crystal_maiden_freezing_field"}, allow_fn)
	if ff and hb.ready_ok(hero, ff, ctx) and precious_ok(ctx) then
		local beh = hb.ab_beh(ff)
		local has_arctic = hb.has_mod(hero, "modifier_item_dark_carnival_relic_arctic_coat")
		local safe = ctx.hp >= (has_arctic and 0.42 or 0.50) or NPC.HasState(hero, MAGIC_IMMUNE)
			or hb.has_mod(hero, "modifier_item_glimmer_cape_fade") or hb.has_mod(hero, "modifier_item_crimson_guard_extra")
		local standing_haz = ctx.danger_fn and (ctx.danger_fn(hx, hy) or 0) > 0.25
		if safe and not ctx.dodge_pending and (not ctx.kiting or (ctx.formation and NPC.HasScepter(hero))) and not standing_haz then
			local boss_u, boss_sc = nil, -1
			for i = 1, #units do
				local u = units[i]
				if u and u.visible ~= false and not u.decoy and not u.attack_only and (u.big or u.hero) then
					local sc_b = (u.hero and 1e9 or 0) + (u.hp or 0) + (u.weight or 1) * 10000
					if sc_b > boss_sc then boss_sc, boss_u = sc_b, u end
				end
			end
			if has(beh, B_POINT) or has_arctic then
				local rng = hb.ab_range(hero, ff, 1000)
				local ff_r = 650
				if boss_u then
					local db = dist(hx, hy, boss_u.x, boss_u.y)
					if db <= rng + ff_r - 120 then
						local x, y = fight.best_circle(hx, hy, units, ff_r, rng, 0.2, boss_u)
						if not x or dist(x, y, boss_u.x, boss_u.y) > ff_r - 90 then
							-- Aim directly onto the boss (clamped within cast range) instead of wasting ult on creeps!
							if db <= rng then
								x, y = boss_u.x, boss_u.y
							else
								local k = (rng - 15) / math.max(1, db)
								x, y = hx + (boss_u.x - hx) * k, hy + (boss_u.y - hy) * k
							end
						end
						if x and dist(x, y, boss_u.x, boss_u.y) <= ff_r - 80 then
							hb.arctic_ff_t = t
							return hb.cast_pos(ff, x, y, ctx)
						end
					end
				else
					local x, y, _, hits = fight.best_circle(hx, hy, units, ff_r, rng, 0.2, ctx.focus)
					if x and hits >= (ctx.formation and 13 or 4) then
						hb.arctic_ff_t = t
						return hb.cast_pos(ff, x, y, ctx)
					end
				end
			else
				local ff_r = 660
				if boss_u then
					-- Boss present: ONLY channel NO_TARGET Freezing Field once the boss is actually INSIDE the blizzard!
					if dist(hx, hy, boss_u.x, boss_u.y) <= ff_r then
						return hb.cast_nt(ff, ctx)
					end
				else
					local n_ff = hb.enemies_in(units, hx, hy, ff_r)
					if n_ff >= (ctx.formation and 13 or 4) then
						return hb.cast_nt(ff, ctx)
					end
				end
			end
		end
	end
	return false
end

-- =============================================================================
-- DARK SEER: Vacuum -> Vector Wall of Replica -> Surge -> Ion Shell (+ Kaleidoscope ground!)
-- =============================================================================
end
