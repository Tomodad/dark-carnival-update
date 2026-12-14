return function(scope)
local hb, origin, fight, ready = scope.hb, scope.origin, scope.fight, scope.ready
local has, B_POINT, B_UNIT, special = scope.has, scope.B_POINT, scope.B_UNIT, scope.special
local B_NO_TARGET, dist, precious_ok = scope.B_NO_TARGET, scope.dist, scope.precious_ok

function hb.legion(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	if not units or #units == 0 then return false end

	local has_pta = hb.has_mod(hero, "modifier_legion_commander_press_the_attack")
	local has_oo = hb.has_mod(hero, "modifier_legion_commander_overwhelming_odds")
	local t_now = GameRules.GetGameTime()
	local has_arena = hb.has_mod(hero, "modifier_legion_commander_gladiators_unite")
		or (fight.lc_arena ~= nil and t_now < (fight.lc_arena.until_t or 0))
	local is_rooted = (Enum and Enum.ModifierState and Enum.ModifierState.MODIFIER_STATE_ROOTED
		and NPC.HasState(hero, Enum.ModifierState.MODIFIER_STATE_ROOTED)) == true

	local n550, sc550 = hb.enemies_in(units, hx, hy, 550)
	local n950 = hb.enemies_in(units, hx, hy, 950)

	-- 1) Press the Attack (Strong Dispel + huge HP regen + AS + MS; Pyrebrand AoE burn / Bronze Legion Emblem!)
	--    Cast on self when rooted/trapped, approaching (MS+regen), or fighting without PTA buff; or save a dying ally.
	local pta = hb.find_ab(hero, {"legion_commander_press_the_attack"}, allow_fn)
	if pta and ready(hero, pta) then
		local pta_cp = Ability.GetCastPoint(pta, false) or Ability.GetCastPoint(pta, true) or 0
		local cp_ok = is_rooted or ctx.trapped or (not ctx.max_cast_point) or (pta_cp <= ctx.max_cast_point)
		if cp_ok then
			local beh_p = hb.ab_beh(pta)
			local rng = hb.ab_range(hero, pta, 700)
			local pyre = hb.has_mod(hero, "modifier_item_dark_carnival_relic_pyrebrand")
			local emblem = hb.has_mod(hero, "modifier_item_dark_carnival_relic_bronze_legion_emblem")
			local function cast_pta_on(tgt)
				if has(beh_p, B_POINT) and not has(beh_p, B_UNIT) then
					local tx, ty = origin(tgt)
					return hb.cast_pos(pta, tx, ty, ctx)
				end
				return hb.cast_tgt(pta, tgt, ctx)
			end
			local urgent = is_rooted or ctx.trapped or (ctx.hp < 0.65 and n950 >= 1)
			local ally = not urgent and hb.best_ally(hero, rng, "hurt", units)
			local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
			if ally and ahp < 0.56 and ctx.hp > ahp + 0.22 then
				local ok, cp, instant = cast_pta_on(ally)
				if ok then return ok, cp, instant end
			end
			if urgent or (n950 >= 1 and not has_pta and (ctx.hp < 0.88 or pyre or emblem or ctx.big or n550 >= 2 or has_arena or (ctx.mana or 0) >= 0.45)) then
				local ok, cp, instant = cast_pta_on(hero)
				if ok then return ok, cp, instant end
			end
		end
	end

	-- 2) Overwhelming Odds (Dark Carnival: NO_TARGET AoE around self; huge Shard barrier + AS + MS!)
	--    Cast aggressively on packs, bosses, when trapped, or for barrier/MS/AS upkeep (works on the move too!).
	local oo = hb.find_ab(hero, {"legion_commander_overwhelming_odds_dc", "legion_commander_overwhelming_odds"}, allow_fn)
	if oo and ready(hero, oo) then
		local oo_cp = Ability.GetCastPoint(oo, false) or Ability.GetCastPoint(oo, true) or 0
		if ctx.trapped or (not ctx.max_cast_point) or (oo_cp <= ctx.max_cast_point) then
			local beh_oo = hb.ab_beh(oo)
			local rad = special(oo, {"radius", "aoe_radius"})
			if rad < 280 or rad > 1000 then rad = 550 end
			local gauntlet = hb.has_mod(hero, "modifier_item_dark_carnival_relic_stonehall_gauntlet")
			if has(beh_oo, B_POINT) and not has(beh_oo, B_NO_TARGET) then
				local rng_oo = hb.ab_range(hero, oo, 900)
				local ox, oy, osc, ohits = fight.best_circle(hx, hy, units, rad, rng_oo, 0.2, ctx.focus)
				if ox and (ohits >= 2 or osc >= 2.2 or (ctx.big and ohits >= 1) or (ctx.hp < 0.78 and ohits >= 1)) then
					return hb.cast_pos(oo, ox, oy, ctx)
				end
			else
				local n_oo, sc_oo = hb.enemies_in(units, hx, hy, rad)
				local boss_in_oo = false
				for i = 1, #units do
					local u = units[i]
					if (u.big or u.hero) and dist(hx, hy, u.x, u.y) <= rad + (u.hull or 24) then
						boss_in_oo = true
						break
					end
				end
				if n_oo >= 2 or sc_oo >= 2.2 or boss_in_oo
					or (ctx.trapped and n_oo >= 1)
					or (n_oo >= 1 and (ctx.hp < 0.78 or not has_oo or gauntlet)) then
					return hb.cast_nt(oo, ctx)
				end
			end
		end
	end

	-- 3) Gladiators, Unite! (Dark Carnival ult: POINT | AOE arena; Commander's Warhorn summons Troopers!)
	--    ALWAYS clamp placement so Legion Commander herself stands inside the arena along with the boss/pack!
	local ult = hb.find_ab(hero, {"legion_commander_gladiators_unite"}, allow_fn)
	if ult and not has_arena and ready(hero, ult) then
		local ult_cp = Ability.GetCastPoint(ult, false) or Ability.GetCastPoint(ult, true) or 0
		if ctx.trapped or (not ctx.max_cast_point) or (ult_cp <= ctx.max_cast_point) then
			local r = special(ult, {"radius", "arena_radius"})
			if r < 280 or r > 900 then r = 625 end
			local duration = special(ult, {"duration"})
			if duration < 3 or duration > 25 then duration = 12 end
			local reach = math.min(math.max(0, hb.ab_range(hero, ult, 500) - 8), r * 0.55)
			local pack, boss, nearest = {}, nil, math.huge
			for _, u in ipairs(units) do
				if u.visible ~= false and not u.decoy and not u.attack_only and not u.prio_destroy then
					pack[#pack+1] = u
					local name = u.name or ""
					-- big also includes ancients and elite wave creeps.
					if name:find("^npc_dota_boss_") or name:find("_automaton$")
						or name == "npc_dota_practice_cogliacci" or name:find("dark_carnival_boss", 1, true)
						or name:find("puppet_king", 1, true) or name:find("showstopper", 1, true)
						or name:find("boss_aghanim", 1, true) or (fight.brawl and u.hero) then
						local d = dist(hx, hy, u.x, u.y)
						if d < nearest and d <= r * 0.90 + reach then boss, nearest = u, d end
					end
				end
			end
			local minimum = (ctx.trapped and ctx.hp < 0.35) and 3 or 5
			local x, y
			if ctx.formation and not boss then
				local captains = {}
				for _, member in ipairs(pack) do
					if fight.elite(member) then captains[#captains+1] = member end
				end
				if #captains >= 2 then
					local px, py, _, n = fight.best_circle(hx, hy, captains, r, reach, ult_cp, ctx.focus, true)
					if px and n >= 2 then x, y = px, py end
				end
			end
			if not x and #pack >= minimum then
				local ax, ay, _, hits = fight.best_circle(hx, hy, pack, r, reach, ult_cp, boss or ctx.focus, true)
				if ax and hits >= minimum and (not boss or dist(ax, ay, boss.x, boss.y) <= r * 0.95) then
					x, y = ax, ay
				end
			end
			if not x and boss then
				local k = math.min(0.5, reach / math.max(1, nearest))
				x, y = hx + (boss.x - hx) * k, hy + (boss.y - hy) * k
			end
			if x then
				local ok, cp, instant = hb.cast_pos(ult, x, y, ctx)
				if ok then
					fight.lc_arena = {x = x, y = y, r = r, until_t = t_now + duration}
					return true, cp, instant
				end
			end
		end
	end

	-- 4) Duel fallback (if ever present): cast on boss/hero/captain when healthy & brawling
	local duel = hb.find_ab(hero, {"legion_commander_duel"}, allow_fn)
	if duel and hb.ready_ok(hero, duel, ctx) and not ctx.kiting and ctx.hp >= 0.45 and precious_ok(ctx) then
		local rng_d = hb.ab_range(hero, duel, 200) + 120
		local tgt = ctx.focus
		if not (tgt and dist(hx, hy, tgt.x, tgt.y) <= rng_d and (tgt.big or tgt.hero or (tgt.weight or 1) >= 2)) then
			tgt = nil
			for i = 1, #units do
				local u = units[i]
				if (u.big or u.hero) and dist(hx, hy, u.x, u.y) <= rng_d then tgt = u break end
			end
		end
		if tgt then
			return hb.cast_tgt(duel, tgt.npc, ctx)
		end
	end

	return false
end

-- =============================================================================
-- MARS: Legion Standard Bulwark Formation -> Arena of Blood (+ Colosseum) ->
--       Spear of Mars (+ Boomstick) -> God's Rebuke (+ Total Rebuke blink safety)
-- =============================================================================
end
