return function(scope)
local now, STATS, run, fight = scope.now, scope.STATS, scope.run, scope.fight
local HERO_PLAN, order, ORDER = scope.HERO_PLAN, scope.order, scope.ORDER

--#region Leveling
local function hero_key(hero)
	return NPC.GetUnitName(hero):gsub("^npc_dota_hero_", "")
end

-- Follows live dc-build-brain winning skill_order first; falls back to HERO_PLAN.abilities when offline or exhausted.
local function next_skill(hero)
	local t = now()
	local h_lvl = NPC.GetCurrentLevel(hero)
	local npc_name = NPC.GetUnitName(hero)
	local hkey = hero_key(hero)

	-- 1) Live dc-build-brain skill_order (exact order used by winners at this difficulty)
	local view = STATS and STATS.view and STATS.view(npc_name) or nil
	local sorder = view and view.data and view.data.skill_order
	if type(sorder) == "table" and #sorder > 0 then
		local by_name = {}
		local spent = 0
		local counted = {}
		for i = 0, 23 do
			local ab = NPC.GetAbilityByIndex(hero, i)
			if ab and not Ability.IsHidden(ab) then
				local nm = Ability.GetName(ab)
				if nm and nm ~= "" and not nm:find("^seasonal_") then
					by_name[nm] = ab
					local base = nm:gsub("_dc$", "")
					if not by_name[base] then by_name[base] = ab end
				end
			end
		end
		local function resolve_ab(raw)
			if type(raw) ~= "string" then return nil end
			return by_name[raw] or by_name[raw:gsub("_dc$", "")] or by_name[raw .. "_dc"]
		end
		for _, raw in ipairs(sorder) do
			local ab = resolve_ab(raw)
			if ab and not counted[ab] then
				counted[ab] = true
				spent = spent + Ability.GetLevel(ab)
			end
		end
		local free = math.max(1, Hero.GetAbilityPoints(hero) or 1)
		local win_end = math.min(#sorder, spent + free)
		local function pick_from_range(limit)
			local want, chosen, chosen_ult = {}, nil, false
			for i = 1, limit do
				local ab = resolve_ab(sorder[i])
				if ab then
					want[ab] = (want[ab] or 0) + 1
					local cur_lvl = Ability.GetLevel(ab)
					if want[ab] > cur_lvl then
						local idx = Entity.GetIndex(ab)
						local blocked = run.train_blocked[idx]
						local nm = Ability.GetName(ab) or ""
						local is_dead_talent = nm:find("^special_bonus") ~= nil and nm:find("^special_bonus_attributes") == nil
						local skip_early = fight.train_skipped(nm) and h_lvl < 12
						if (not is_dead_talent) and Ability.CanBeUpgraded(ab) and not (blocked and t < blocked) and not skip_early then
							local is_ult = Ability.IsUltimate(ab)
							if not chosen or (is_ult and not chosen_ult) then
								chosen, chosen_ult = ab, is_ult
							end
						end
					end
				end
			end
			return chosen
		end
		local brain_pick = pick_from_range(win_end) or (win_end < #sorder and pick_from_range(#sorder) or nil)
		if brain_pick then
			return brain_pick, "brain"
		end
	end

	-- 2) Fallback: ultimate first, then HERO_PLAN spells in order, then damaging spells, talents last.
	local plan = HERO_PLAN[hkey]
	local order_of = {}
	if plan then
		for i, name in ipairs(plan.abilities) do order_of[name] = i end
	end
	local best, best_rank
	for i = 0, 23 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		local blocked = ab and run.train_blocked[Entity.GetIndex(ab)]
		if ab and Ability.CanBeUpgraded(ab) and not Ability.IsHidden(ab) and not (blocked and t < blocked) then
			local name = Ability.GetName(ab)
			-- (the mode's own copies are called dc_<hero>_<spell>: v2.4.2 script by another author)
			local short = name:gsub("^dc_", ""):gsub("^" .. hkey .. "_", ""):gsub("_dc$", "")
			local rank
			if name:find("^special_bonus_attributes") then
				rank = 700
			elseif name:find("^special_bonus") then
				-- Regular Dota hero talents are disabled server-side in Dark Carnival Act 2 (prevents lvl 24+ order 11 spam)
				rank = nil
			elseif name:find("^seasonal_") then
				rank = nil
			elseif fight.train_skipped(name) then
				-- never cast by us (Timber Chain, Largo songs, etc.): save the point for one we do
				rank = h_lvl >= 12 and 950 or nil
			elseif Ability.IsUltimate(ab) then
				rank = 0
			elseif order_of[short] then
				-- a point in every planned spell before maxing any: hordes need the AoE early
				local level = Ability.GetLevel(ab)
				rank = level == 0 and (10 + order_of[short]) or (20 + order_of[short] * 10 + level)
			else
				local info = fight.spell_info(ab)
				local damaging = info and (info.kind == "around" or info.kind == "ground" or info.kind == "line" or info.kind == "unit")
				-- one point everywhere first, then the damage spells
				rank = (Ability.GetLevel(ab) == 0 and 50 or 100) + (damaging and 0 or 50) + Ability.GetLevel(ab) * 5 + i
			end
			if rank and (not best_rank or rank < best_rank) then best, best_rank = ab, rank end
		end
	end
	return best, "plan"
end

-- The server can turn a point down (hero level gates, between stages); when the points don't
-- move, that spell waits 10 s and the next one gets a turn.
local function level_up(hero)
	local points = Hero.GetAbilityPoints(hero)
	local last = run.last_train
	if last and now() - last.t < 0.6 then return false end
	if last and points >= last.points then
		run.train_fails = run.train_fails or {}
		local fc = (run.train_fails[last.index] or 0) + 1
		run.train_fails[last.index] = fc
		local cd = fc == 1 and 10 or (fc == 2 and 45 or 120)
		run.train_blocked[last.index] = now() + cd
	elseif last and points < last.points and run.train_fails then
		run.train_fails[last.index] = nil
	end
	run.last_train = nil
	if points <= 0 then return false end
	-- Points left but nothing to put them in (level 24+, or every candidate is waiting out a refusal):
	-- the whole plan used to be worked out again on every think; now the "nothing" stands for 2 seconds.
	local none = run.no_skill
	if none and none.points == points and now() < none.until_t then return false end
	local ab, src_tag = next_skill(hero)
	if not ab then
		run.no_skill = {points = points, until_t = now() + 2}
		return false
	end
	run.no_skill = nil
	order(ORDER.DOTA_UNIT_ORDER_TRAIN_ABILITY, nil, nil, ab)
	run.last_train = {index = Entity.GetIndex(ab), points = points, t = now()}
	if Log and Log.Write then
		Log.Write(string.format("[SelfPlay] Прокачка: %s -> ур.%d (%s)",
			tostring(Ability.GetName(ab) or "?"), math.floor((Ability.GetLevel(ab) or 0) + 1),
			src_tag == "brain" and "dc-build-brain" or "HERO_PLAN"))
	end
	return true
end
--#endregion

scope.hero_key = hero_key
scope.level_up = level_up
end
