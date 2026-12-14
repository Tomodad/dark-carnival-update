return function(scope)
local Config = scope.Config
local B, find, bounds, SHOPKEEPER = scope.B, scope.find, scope.bounds, scope.SHOPKEEPER
local use, augment_worth, slot_change, ITEM_DATA = scope.use, scope.augment_worth, scope.slot_change, scope.ITEM_DATA
local apply_purchase, shard_worth, SOUVENIR_TIER, TIER_GOLD = scope.apply_purchase, scope.shard_worth, scope.SOUVENIR_TIER, scope.TIER_GOLD
local S, TOOL_GOLD, ui, hero_profile = scope.S, scope.TOOL_GOLD, scope.ui, scope.hero_profile
local gold, inventory_state, PAGES, read_offer = scope.gold, scope.inventory_state, scope.PAGES, scope.read_offer
local read_specials, measure, font, STATS = scope.read_specials, scope.measure, scope.font, scope.STATS
local upper, item_title, TEXT = scope.upper, scope.item_title, scope.TEXT

--#region Shop
local shop = {offers = {}, specials = {scrolls = {}, offers = {}}, counts = {}, next = 0, money = 0, lines = {}, profile_enabled = false,
	profile = {report_at = 0, read_total = 0, read_peak = 0, read_count = 0, draw_total = 0, draw_peak = 0, draw_count = 0}}

do
	local function profile_start()
		if not shop.profile_enabled then return nil end
		if shop.profile.report_at == 0 then shop.profile.report_at = os.clock() + 5 end
		return os.clock()
	end

	local function profile_finish(kind, started)
		if not started then return end
		local profile = shop.profile
		local elapsed = os.clock() - started
		local total_key, peak_key, count_key = kind .. "_total", kind .. "_peak", kind .. "_count"
		profile[total_key] = profile[total_key] + elapsed
		profile[peak_key] = math.max(profile[peak_key], elapsed)
		profile[count_key] = profile[count_key] + 1
		local now = os.clock()
		if now >= profile.report_at then
			local reads, draws = math.max(profile.read_count, 1), math.max(profile.draw_count, 1)
			print(string.format("[Build Helper Perf] read avg %.2f max %.2f ms (%d), draw avg %.2f max %.2f ms (%d)",
				profile.read_total / reads * 1000, profile.read_peak * 1000, profile.read_count,
				profile.draw_total / draws * 1000, profile.draw_peak * 1000, profile.draw_count))
			profile.report_at = now + 5
			profile.read_total, profile.read_peak, profile.read_count = 0, 0, 0
			profile.draw_total, profile.draw_peak, profile.draw_count = 0, 0, 0
		end
	end

	shop.profile_start, shop.profile_finish = profile_start, profile_finish
end

-- Live Panorama visibility guards so closed shop/souvenir overlays vanish immediately without lingering
function B.shop_panel_visible()
	local root = find("CustomUIRoot")
	if not root then return false end
	local ok_sh, shop_is_open = pcall(B._pclass, root, "ShopIsOpen")
	if not (ok_sh and shop_is_open) then return false end
	local frame = find("ShopFrame", true)
	if frame then
		local ok_v, fv = pcall(B._pvis, frame)
		if ok_v and not fv then return false end
	end
	return true
end

function B.npc_panel_visible(panel)
	panel = panel or find("EventNPCDialog", true)
	if type(panel) ~= "userdata" and type(panel) ~= "table" then return false end
	local ok_val, val = pcall(B._pvalid, panel)
	if not (ok_val and val) then return false end
	local ok_v, vis = pcall(B._pvis, panel)
	local ok_a, act = pcall(B._pclass, panel, "EventDialogActive")
	if not (ok_v and vis and ok_a and act) then return false end
	local pr = bounds(panel)
	if pr and (pr.w <= 4 or pr.h <= 4) then return false end
	return true
end

-- after a reload mid-visit the NPC event is gone; ShopIsOpen on the UI root, or EventDialogActive
-- plus the NPC's unit name as classes, still mark an open dialog
local function recover_dialog()
	local t_now = os.clock()
	local shop_vis = B.shop_panel_visible()
	-- Drop stale shop dialog promptly once Panorama confirms the shop is no longer open
	if scope.dialog and scope.dialog.npc == SHOPKEEPER then
		if not shop_vis and t_now - (scope.dialog.opened or 0) > 0.35 then
			scope.dialog = nil
			shop.offers, shop.specials, shop.picked = {}, {scrolls = {}, offers = {}}, {}
		end
		return
	end
	-- Also drop stale Event NPC / souvenir dialog immediately once EventDialogActive clears!
	local panel = find("EventNPCDialog", true)
	local npc_vis = B.npc_panel_visible(panel)
	if scope.dialog then
		if not npc_vis and t_now - (scope.dialog.opened or 0) > 0.35 then
			scope.dialog = nil
			Config.WriteString("dc_shared", "npc_pick", "")
		end
		return
	end
	if shop_vis then
		-- Avoid re-triggering a second auto_buy pass during the closing animation after finish_shopping()
		if B.shop_done_at and t_now - B.shop_done_at < 3.8 then return end
		local sh = use("assets.dc_shared")
		scope.dialog = {npc = SHOPKEEPER, entindex = sh and sh.shop_entindex or nil, opened = t_now}
		return
	end
	if not npc_vis or not panel then return end
	local ok_c, classes = pcall(panel.GetClassList, panel)
	for _, class in ipairs(ok_c and classes or {}) do
		if class:find("^npc_dota_dark_carnival_") then
			local last = B.last_dialog
			local same = last and last.npc == class and t_now - last.at < 30
			scope.dialog = {npc = class, entindex = same and last.entindex or nil, opened = t_now}
		end
	end
end

local function shop_open()
	recover_dialog()
	return scope.dialog ~= nil and scope.dialog.npc == SHOPKEEPER and B.shop_panel_visible()
end

-- option: cost, worth(state) in gold, apply(state) after buying
local function card_option(offer, prof, v, init_state)
	local consumed, parts_sum, unowned_all_priced = {}, 0, true
	-- every part but the recipe ours: what a TOTAL of 0 has to mean before the card counts as free (a card
	-- whose prices weren't read also comes to 0)
	offer.all_owned = true
	for _, part in ipairs(offer.parts) do
		if not part.owned and not part.recipe then offer.all_owned = false end
		if part.owned then
			if part.item then consumed[#consumed + 1] = part.item end
		else
			if part.price and part.price > 0 then
				parts_sum = parts_sum + part.price
			else
				unowned_all_priced = false
			end
		end
	end
	-- the card's TOTAL is what the shop charges; guard against under-read TOTAL vs sum of missing rows
	local cost = parts_sum
	if offer.price and offer.price > 0 then
		cost = offer.price
		if unowned_all_priced and parts_sum > cost then cost = parts_sum end
	end
	offer.parts_sum = unowned_all_priced and parts_sum or cost

	local aug_pos, aug_neg, has_great_aug, best_fit = 0, 0, false, nil
	local fit_rank = {curse = 4, great = 3, good = 2, weak = 1, bad = 0}
	for _, aug in ipairs(offer.augments) do
		local aw, _, is_great = augment_worth(aug, offer.item, prof, v, init_state)
		aug.worth = aw
		if aw >= 0 then
			aug_pos = aug_pos + aw
			if is_great or aug.fit == "great" then has_great_aug = true end
		else
			aug_neg = aug_neg + aw
		end
		if aug.fit and (not best_fit or (fit_rank[aug.fit] or 0) > (fit_rank[best_fit] or 0)) then
			best_fit = aug.fit
		end
	end
	offer.cost, offer.aug_total, offer.aug_fit = cost, aug_pos + aug_neg, best_fit
	offer.worth = function(state)
		local gain, _, replaced, _, _, _, mult, tag, is_core, used_n = slot_change(offer.item, consumed, state, prof, v, cost, offer.pinned)
		offer.tag, offer.mult, offer.is_core = tag, mult, is_core
		offer.is_upgrade = (used_n or 0) > 0
		offer.is_boots_upgrade = offer.is_upgrade and (ITEM_DATA[offer.item] and ITEM_DATA[offer.item].boots == true or false)
		local min_m = offer.is_upgrade and 0.68 or (has_great_aug and 0.74 or 0.78)
		if mult < min_m then return gain + aug_neg * 1.65, replaced end
		-- Strongly reject cursed (Eldritch / Stage 3 negative) items unless the host is an essential core item
		if aug_neg < 0 and not is_core and mult < 1.15 then
			return gain + aug_pos * 0.45 + aug_neg * 1.95 - 450, replaced
		end
		-- Honor our own pinned / started-craft commitment (especially when filling the 6th slot at 5/6)
		-- so slot_tax never rejects a card we deliberately pinned and triggers endless rerolls!
		local commit_bonus = 0
		if gain > -5000 and (mult or 0) >= 0.82 then
			local _, owned_real_c = B.card_part_counts(offer)
			local is_started = (owned_real_c or 0) > 0 or (B.crafted_items and B.crafted_items[offer.item] == true)
			if is_started then commit_bonus = commit_bonus + 420 end
			if offer.pinned then
				commit_bonus = commit_bonus + 360
				if state and (state.free or 0) == 1 then commit_bonus = commit_bonus + 280 end
			end
		end
		-- Scale positive item-attached augments by how well the host item fits our build:
		-- full value (1.0-1.20x) on core/guided items, strong (0.82x) on solid items, blocked on junk (<0.74).
		local aug_scale
		if mult >= 1.05 then
			aug_scale = has_great_aug and 1.20 or 1.02
		elseif mult >= 0.85 then
			aug_scale = has_great_aug and 0.88 or 0.78
		elseif has_great_aug or offer.is_upgrade then
			aug_scale = 0.55
		else
			aug_scale = 0.15
		end
		return gain + commit_bonus + aug_pos * aug_scale + aug_neg * 1.45, replaced
	end
	offer.apply = function(state) apply_purchase(offer.item, consumed, state, prof, v, cost) end
	return offer
end

local function scroll_option(entry, prof, v, init_state)
	entry.cost = entry.price
	local is_curse = entry.aug and (entry.aug.rarity or 1) < 0
	local w, _, top_scroll = augment_worth(entry.aug, nil, prof, v, init_state)
	if is_curse then w = math.min(w or -1500, -1500); top_scroll = false end
	entry.aug.worth = w
	entry.top_scroll = top_scroll
	entry.is_curse = is_curse
	entry.tag = is_curse and "curse_scroll" or (top_scroll and "top_scroll" or "scroll")
	entry.worth = function(state)
		if is_curse then return -9999 end
		if state and #state.equipped == 0 then return 0 end
		local emp = state and (state.empty_sockets or 0) or 0
		local phase = B.build_phase(state, v)
		local rem_gold = (state and state.money) or 0
		local final_s = B.is_final_shop()
		-- Phase 3 ("affixes"): all 6 items are built AND nothing left to upgrade -> aggressively buy affixes/scrolls!
		if phase == "affixes" then
			local mult_s = emp >= 6 and 1.72 or (emp >= 2 and 1.58 or 1.42)
			return w * mult_s
		end
		-- Pre-Cogliacci final shop: spend leftover gold on affixes instead of taking unspent gold into the final boss!
		if final_s and emp > 0 then
			return w * (top_scroll and 1.48 or 1.26)
		end
		-- Phase 2 ("upgrade"): 6 items held with upgrades still pending -> save gold for item upgrades first!
		-- Only buy scrolls alongside upgrades when sitting on a huge gold surplus (>= 4800g) or it's an ultra-top scroll at >= 3200g.
		if phase == "upgrade" then
			if rem_gold >= 4800 then return w * 1.08 end
			if top_scroll and rem_gold >= 3200 then return w * 0.90 end
			return w * 0.50
		end
		-- Phase 1 ("build", < 6 items): prioritize filling 6 real slots before spending gold on scrolls
		if state and (state.real_items or 0) < 4 and not top_scroll then
			return w * 0.52
		end
		return w * (top_scroll and 0.85 or 0.62)
	end
	-- augments only work in equipped items; pick the highest keep-score item
	entry.apply = function(state)
		if state and (state.empty_sockets or 0) > 0 then
			state.empty_sockets = state.empty_sockets - 1
		end
		local best, best_k
		for _, e in ipairs(state.equipped) do
			local k = B.keep_score(e.name, prof, v, entry.aug)
			if not best or k > best_k then best, best_k = e, k end
		end
		entry.host = best and best.name
	end
	return entry
end

local function lto_option(entry, prof, v, is_bot)
	entry.cost = entry.price
	local item = entry.item
	if item == "item_aghanims_shard" then
		local worth, note, ability = shard_worth()
		-- 0 means "already owned": the plan's floor must not turn that into a second shard for 1400 gold
		if worth > 0 and B.plan_index(item) then worth = math.max(worth, 1750) end
		entry.note, entry.shard_ability, entry.tag = note, ability, "shard"
		entry.worth = function() return worth end
		entry.apply = function() end
	elseif item:find("^item_dark_carnival_relic_") then
		local relic = item:gsub("^item_dark_carnival_relic_", "")
		local tier = SOUVENIR_TIER[relic] or "C"
		local val = TIER_GOLD[tier] or 900
		if v and v.souvenirs and v.souvenirs[relic] and (v.souvenirs[relic].n or 0) >= 8 and v.souvenirs[relic].wr then
			local sv = v.souvenirs[relic]
			local delta = (sv.wr - (v.data.wr or 0.5)) * (sv.n / (sv.n + 25))
			val = val * B.clamp(1 + delta * 3.0, 0.55, 1.55)
		end
		entry.note, entry.tag = string.format(S.why_tier, tier), "relic_" .. tier
		entry.worth = function() return val end
		entry.apply = function() end
	elseif TOOL_GOLD[item] then
		-- Self-Play cannot apply socket tools automatically, so don't waste gold on them
		entry.tag = "tool"
		entry.worth = function() return is_bot and 0 or TOOL_GOLD[item] end
		entry.apply = function() end
	else
		local aug_pos, aug_neg, has_great_aug = 0, 0, false
		for _, aug in ipairs(entry.augments or {}) do
			local aw, _, is_great = augment_worth(aug, item, prof, v, nil)
			aug.worth = aw
			if aw >= 0 then
				aug_pos = aug_pos + aw
				if is_great or aug.fit == "great" then has_great_aug = true end
			else
				aug_neg = aug_neg + aw
			end
		end
		entry.worth = function(state)
			local gain, _, replaced, _, _, _, mult, tag, is_core = slot_change(item, {}, state, prof, v, entry.price)
			entry.tag, entry.mult, entry.is_core = "lto:" .. (tag or ""), mult, is_core
			if mult < 0.76 then return gain + aug_neg * 1.65, replaced end
			if aug_neg < 0 and not is_core and mult < 1.15 then
				return gain + aug_pos * 0.45 + aug_neg * 1.95 - 450, replaced
			end
			local aug_scale = mult >= 1.05 and (has_great_aug and 1.18 or 1.00) or (mult >= 0.85 and 0.74 or 0.35)
			return gain + aug_pos * aug_scale + aug_neg * 1.45, replaced
		end
		entry.apply = function(state) apply_purchase(item, {}, state, prof, v, entry.price) end
	end
	return entry
end

local function life_option(life)
	life.cost = life.price
	life.note = string.format(S.why_life, life.filled, life.total)
	life.tag = string.format("life %d/%d", life.filled or 0, life.total or 0)
	life.worth = function()
		if ui.max_lives:Get() then
			-- Unconditional #1 priority until AtMaxLives on every stage
			return math.max(50000, (life.price or 0) * 10)
		end
		if life.filled <= 1 then return 4000 end
		return life.filled == 2 and 1150 or 550
	end
	life.apply = function() end
	return life
end

-- Option builder for "CRAFTABLE FROM INVENTORY:" recipe buttons beneath the 3 shop cards
-- (e.g. Arcane Boots + Mekansm -> Guardian Greaves 1075g, Eul's + Mystic Staff -> Wind Waker 1400g).
-- Combining owned items frees 1-2 inventory/backpack slots immediately -> top priority!
function B.craft_option(entry, prof, v, init_state)
	entry.cost = entry.price
	entry.is_craft = true
	entry.is_upgrade = true
	local item = entry.item
	local consumed = entry.consumed or {}
	if entry.unknown_craft then
		entry.tag = "craft_recipe"
		entry.mult = 1.15
		entry.is_core = true
		entry.worth = function(state)
			local cap_n = B.owned_cap_count(state)
			local bonus = cap_n >= 6 and 2200 or 1400
			return (entry.price or 0) * 1.45 + bonus
		end
		entry.apply = function(state)
			if state and (state.cap_items or 0) > 1 then
				state.cap_items = state.cap_items - 1
			end
			if state and (state.bp_free or 0) < 3 then
				state.bp_free = state.bp_free + 1
			end
		end
		return entry
	end
	local is_banned = B.NEVER_BUY[item] == true or B.EARLY_JUNK[item] == true
	entry.worth = function(state)
		if is_banned then return -9999 end
		local gain, _, replaced, _, _, _, mult, tag, is_core, used_n = slot_change(item, consumed, state, prof, v, entry.price)
		entry.tag = "craft:" .. (tag or "upg")
		entry.mult = mult or 1.0
		local un = math.max(used_n or 0, #consumed)
		local cap_n = B.owned_cap_count(state)
		-- Huge bonus: we already own ALL components, buying just the recipe finishes a T3-T5 item AND frees slots!
		local slot_relief = (un >= 2 and (cap_n >= 6 and 2400 or 1650) or (cap_n >= 6 and 1100 or 750))
		entry.is_core = is_core or ((mult or 0) >= 0.80) or (un >= 2 and (mult or 0) >= 0.68)
		local floor_val = ((mult or 0) >= 0.72) and ((entry.price or 0) * 1.38 + slot_relief) or (gain + slot_relief)
		return math.max(gain + slot_relief, floor_val), replaced
	end
	entry.apply = function(state) apply_purchase(item, consumed, state, prof, v, entry.price) end
	return entry
end

-- Realistic gold valuation: save early for real items, relax when gold piles up on a full 6/6 inventory
-- so late-game slot upgrades actually happen instead of hoarding 9k+
local function plan_shop(options, money, state)
	local final_s = B.is_final_shop()
	local late_s = final_s or B.is_late_shop()
	local function eff_lambda(rem, st)
		if final_s then
			-- Final backstage shop before Cogliacci: gold left unspent is wasted!
			return rem >= 2200 and 0.44 or 0.56
		end
		local ph = B.build_phase(st, shop.view)
		if ph == "affixes" then
			-- All 6 items are fully upgraded: lower threshold so gold gets converted into affixes/scrolls & lives
			if rem >= 3000 then return 0.52 end
			return (st.empty_sockets or 0) > 0 and 0.68 or 0.78
		end
		if (st.free or 0) == 0 then
			if rem <= 3000 then return late_s and 0.78 or 0.88 end
			return math.max(0.46, 0.88 - (rem - 3000) / 10000)
		end
		if (st.free or 0) == 1 and rem >= 2600 then
			-- Filling the 6th slot (5/6): relax smoothly as gold grows so we buy the 6th item instead of hoarding/rerolling
			local base_l = late_s and 0.78 or 0.86
			return math.max(0.56, base_l - (rem - 2600) / 12500)
		end
		if (st.real_items or 0) <= 1 and rem >= 1500 then
			return 0.86
		elseif rem >= 3600 then
			return math.max(late_s and 0.60 or 0.68, 0.92 - (rem - 3600) / 14500)
		end
		return late_s and 0.84 or 0.92
	end

	state.money = money
	-- Note: worth() also writes the card's own marks (tag, mult, core, upgrade), and the pick loop below
	-- calls it again against the simulated inventory. A card left unpicked therefore carries the marks of
	-- the inventory *after* the plan (a Drum is "cheap" once Boots of Bearing are planned) next to the gain
	-- of the inventory before it. The pins and the reroll check read the marks, and for what they decide
	-- the after-the-plan reading is the useful one, so it is left as it is.
	for _, o in ipairs(options) do
		o.order, o.gain, o.replaced = nil, o.worth(state)
	end
	local lambda = eff_lambda(money, state)

	-- Priority #1 save_target: any ready "CRAFTABLE FROM INVENTORY" recipe we can't quite afford yet!
	-- In the final shop before Cogliacci (round >= 13), never hold back gold for a future shop that won't happen.
	local save_target, save_net
	if not final_s then
		local best_craft_save, best_craft_cost
		for _, o in ipairs(options) do
			if o.kind == "craft" and o.cost and o.cost > money and (o.gain or 0) > lambda * o.cost then
				-- Prefer cheapest ready recipe first so we free a backpack slot fastest!
				if not best_craft_save or o.cost < best_craft_cost then
					best_craft_save, best_craft_cost = o, o.cost
				end
			end
		end
		if best_craft_save then
			save_target, save_net = best_craft_save, 1e9
		end
	end

	-- Otherwise, if a core/upgrade card in this shop is unaffordable, save/pin/partial-craft it instead of blowing gold on junk!
	-- At the fixed 6-item cap, NEVER set save_target to a brand-new 7th separate item (it would block buying affixes & rerolls!).
	if not save_target and not final_s then
		local cur_cap_sv = B.owned_cap_count(state)
		local cap_sv = B.max_items_cap()
		for _, o in ipairs(options) do
			local high_prio = o.is_core or (o.is_upgrade and (o.mult or 0) >= 0.95) or ((o.mult or 0) >= 1.15 and o.parts)
			local allowed_sv = (cur_cap_sv < cap_sv) or o.is_upgrade or (not B.is_cap_item(o.item))
			if allowed_sv and high_prio and o.kind ~= "craft" and o.item and o.cost and o.cost > money and o.gain and o.gain > lambda * o.cost and o.aug_fit ~= "curse" then
				local min_frac = o.parts and 0.30 or 0.58
				if money >= o.cost * min_frac or (o.cost - money) <= 2000 or o.pinned then
					local sn = (o.gain - lambda * o.cost) + (o.pinned and 300 or 0) + (o.is_core and 250 or 0) + (o.is_upgrade and 350 or 0)
					if not save_target or sn > save_net then save_target, save_net = o, sn end
				end
			end
		end
	end
	shop.save_target = save_target

	local picked = {}
	for _ = 1, 10 do
		state.money = money
		local lam = eff_lambda(money, state)
		local best, best_net
		for _, o in ipairs(options) do
			-- what the buyer has already given up on in this visit is left out: its price would only be taken
			-- off the simulated gold, and the pick that fits without it would never be made
			-- (a craft may cost nothing: "craftable from inventory ... 0" combines what we carry. With every
			-- price of 0 left out, the free Bloodstone stood in the plan's log for a whole match and was
			-- never made - thirteenth test, 2026-12-09)
			-- (nor a shop card that costs nothing: TOTAL 0, every part of it already ours - the user saw one
			-- left standing, sixteenth test)
			if not o.order and o.cost and (o.cost > 0 or o.kind == "craft" or (o.parts ~= nil and o.all_owned)) and o.cost <= money
				and not (B.plan_refused and B.plan_refused(o)) then
				local blocked_by_save = false
				if save_target and o.kind ~= "life" and o.kind ~= "craft" then
					if save_target.kind == "craft" then
						-- Protect gold for pending inventory recipe combine (only allow cheap critical scrolls/shard if rich)
						local keep_need = save_target.cost * 0.85
						if (money - o.cost) < keep_need and not (o.item == "item_aghanims_shard" and money >= o.cost + save_target.cost * 0.5) then
							blocked_by_save = true
						end
					elseif not o.is_core
						and not o.is_boots_upgrade
						and not (o.is_upgrade and (o.mult or 0) >= 0.96)
						and not (o.item and B.is_part_of(o.item, save_target.item)) then
						if (money - o.cost) < save_target.cost * 0.62 then
							blocked_by_save = true
						end
					end
				end
				if not blocked_by_save then
					local gain, replaced = o.worth(state)
					-- Guard low late-game lambda: slot replacements still require strong items
					local quality_ok = (not replaced) or o.kind == "craft" or o.is_core or (o.mult or 0) >= 0.92
					local net = quality_ok and (gain - lam * o.cost) or -9999
					if net > 0 and (not best or net > best_net) then best, best_net = o, net end
					o.net, o.replaced_now = net, replaced
				end
			end
		end
		if not best then break end
		best.order, best.replaced_then = #picked + 1, best.replaced_now
		picked[#picked + 1] = best
		money = money - best.cost
		state.money = money
		best.apply(state)
	end
	return picked, money, lambda
end

local function read_shop()
	local container = find("BasicItemsContainer", true)
	if not container then return end
	local v = B.stats_view()
	local prof = hero_profile(v)
	shop.prof, shop.view = prof, v
	shop.money = gold()
	local state = inventory_state(prof, v)
	shop.state = state
	shop.counts = {}
	for name, n in pairs(state.counts) do shop.counts[name] = n end

	local autoplay = PAGES.find(PAGES.autoplay, "Self-Play", "Enable")
	local is_bot = autoplay ~= nil and autoplay:Get()

	local options = {}
	local offers = {}
	for i = 0, container:GetChildCount() - 1 do
		local card = container:GetChild(i)
		if card and card:IsVisible() then
			local offer = read_offer(card)
			offer.slot = i
			-- Sync with direct dark_carnival_lock_item toggle memory (never double-toggle a pinned card!)
			B.locked_slots = B.locked_slots or {}
			local tracked = B.locked_slots[i]
			if offer.item then
				if offer.pinned then
					B.locked_slots[i] = offer.item
				elseif tracked == offer.item then
					offer.pinned = true
				elseif tracked ~= nil and tracked ~= offer.item then
					B.locked_slots[i] = nil
				end
				offers[#offers + 1] = card_option(offer, prof, v, state)
				options[#options + 1] = offer
			elseif tracked ~= nil then
				B.locked_slots[i] = nil
			end
		end
	end
	local specials = read_specials(state.counts)
	for _, entry in ipairs(specials.crafts or {}) do options[#options + 1] = B.craft_option(entry, prof, v, state) end
	for _, entry in ipairs(specials.scrolls) do options[#options + 1] = scroll_option(entry, prof, v, state) end
	for _, entry in ipairs(specials.offers) do options[#options + 1] = lto_option(entry, prof, v, is_bot) end
	if specials.life and is_bot then options[#options + 1] = life_option(specials.life) end

	-- The plan buys in a simulation: every pick is applied to the state it is given. It used to be given
	-- the real one, so afterwards shop.state described the inventory *after* the whole plan. With six
	-- items counted that way the buyer's own limit check ("6/6, upgrades only") refused the very picks
	-- the plan had just made: nothing was bought, and the bot rerolled or left with the gold.
	-- apply_purchase replaces equipped/backpack and edits only `counts` in place, so a shallow copy
	-- with its own counts is enough.
	local sim = {}
	for key, val in pairs(state) do sim[key] = val end
	sim.counts = {}
	for name, n in pairs(state.counts) do sim.counts[name] = n end
	local picked, left, lam = plan_shop(options, shop.money, sim)
	shop.offers, shop.specials, shop.picked, shop.left, shop.lambda = offers, specials, picked, left, lam
end
--#endregion

--#region Drawing
local GOOD, BAD, GOLD = Color(110, 210, 110, 255), Color(230, 85, 80, 255), Color(255, 200, 90, 255)
local images = {}

local function image(path)
	local handle = images[path]
	if handle == nil then
		-- a missing file comes back as handle 0
		local h = Render.LoadImage(path)
		handle = h ~= 0 and h or false
		images[path] = handle
	end
	return handle or nil
end

local function item_icon(item)
	if not item then return nil end
	if item:find("^item_recipe_") then return image("panorama/images/items/recipe_png.vtex_c") end
	local relic = item:match("^item_dark_carnival_relic_(.+)$")
	if relic then
		-- hero souvenirs without a picture of their own get the generic relic icon
		return image("panorama/images/items/dark_carnival_game_mode/dark_carnival_relic_" .. relic .. "_png.vtex_c")
			or image("panorama/images/dota_plus/relic_icon_png.vtex_c")
	end
	local data = ITEM_DATA[item]
	local tex = data and data.tex or item:sub(6):gsub("^dc_", "")
	return image("panorama/images/items/" .. tex .. "_png.vtex_c")
end

local function draw_image(handle, x, y, w, h, alpha, gray)
	if not handle then return end
	-- the grayscale flag draws nothing for these textures, so "gray" only fades the icon
	Render.Image(handle, Vec2(x, y), Vec2(w, h), Color(255, 255, 255, alpha or (gray and 215) or 255), 4,
		Enum.DrawFlags.RoundCornersAll, Vec2(0, 0), Vec2(1, 1), 0)
end

local function fill(x, y, w, h, color, r)
	Render.FilledRect(Vec2(x, y), Vec2(x + w, y + h), color, r or 6, Enum.DrawFlags.RoundCornersAll)
end

-- soft glow from fading outlines
local function glow(x, y, w, h, color, radius)
	for i = 1, 3 do
		local d = i * 2
		Render.Rect(Vec2(x - d, y - d), Vec2(x + w + d, y + h + d), Color(color.r, color.g, color.b, 70 - i * 20), radius + d,
			Enum.DrawFlags.RoundCornersAll, 2)
	end
end

local function frame_rect(x, y, w, h, color, r, thick)
	Render.Rect(Vec2(x, y), Vec2(x + w, y + h), color, r or 6, Enum.DrawFlags.RoundCornersAll, thick or 1)
end

-- {"63.0%", "win", color, note = "13 runs"} -> "63.0% win · 13 runs"
local TAG_H = 20

local function tag_tail(tag)
	if tag[2] and tag.note then return tag[2] .. " · " .. tag.note end
	return tag[2] or tag.note
end

local function tag_width(tag)
	local w = 16 + measure(12, tag[1]).x
	local tail = tag_tail(tag)
	if tail then w = w + 5 + measure(11, tail).x end
	return w
end

-- past max_w tags wrap upwards, since rows sit on a card's bottom edge
local function tag_row(x, y, tags, bg, right, max_w)
	local lines, line, used = {}, {}, 0
	for _, tag in ipairs(tags) do
		local w = tag_width(tag)
		if #line > 0 and max_w and used + w > max_w then
			lines[#lines + 1], line, used = line, {}, 0
		end
		line[#line + 1] = tag
		used = used + w + 4
	end
	if #line > 0 then lines[#lines + 1] = line end
	for i, row in ipairs(lines) do
		local ly = y - (#lines - i) * (TAG_H + 4)
		local total = 0
		for _, tag in ipairs(row) do total = total + tag_width(tag) + 4 end
		local lx = right and (x - total + 4) or x
		for _, tag in ipairs(row) do
			local w = tag_width(tag)
			local color = tag[3] or GOLD
			fill(lx, ly, w, TAG_H, Color(bg.r, bg.g, bg.b, 235), 5)
			frame_rect(lx, ly, w, TAG_H, Color(color.r, color.g, color.b, 60), 5, 1)
			local vs = measure(12, tag[1])
			Render.Text(font, 12, tag[1], Vec2(lx + 8, ly + TAG_H / 2 - vs.y / 2), color)
			local tail = tag_tail(tag)
			if tail then
				local ts = measure(11, tail)
				Render.Text(font, 11, tail, Vec2(lx + 13 + vs.x, ly + TAG_H / 2 - ts.y / 2), Color(165, 165, 175, 255))
			end
			lx = lx + w + 4
		end
	end
end

-- a gold label sitting on the card's top edge, clear of the title
local function ribbon(r, label)
	local s = measure(12, label)
	local w, h = s.x + 20, s.y + 8
	local x, y = r.x + r.w / 2 - w / 2, r.y - h + 3
	fill(x, y, w, h, GOLD, h / 2)
	Render.Text(font, 12, label, Vec2(x + 10, y + 4), Color(30, 22, 10, 255))
end

-- replay numbers for the local hero
local function stats_view()
	local hero = Heroes.GetLocal()
	return hero and STATS.view(NPC.GetUnitName(hero)) or nil
end

-- green is good, red is bad, white is about average
local SCALE = {
	Color(95, 215, 105, 255), Color(170, 225, 120, 255), Color(235, 235, 240, 255), Color(240, 170, 90, 255), Color(235, 95, 90, 255),
}

-- win rate against the hero's own average, in points
local function wr_color(wr, base)
	local d = (wr - (base or 0.5)) * 100
	if d >= 5 then return SCALE[1] end
	if d >= 2 then return SCALE[2] end
	if d > -2 then return SCALE[3] end
	if d > -5 then return SCALE[4] end
	return SCALE[5]
end

-- how often players take it when it's offered
local function pick_color(rate)
	if rate >= 0.4 then return SCALE[1] end
	if rate >= 0.2 then return SCALE[2] end
	if rate >= 0.1 then return SCALE[3] end
	if rate >= 0.05 then return SCALE[4] end
	return SCALE[5]
end

local function offer_tags(v, row, tags)
	if row and row.wr and (row.bought or 0) >= 2 then
		tags[#tags + 1] = {STATS.pct(row.wr), S.win_word, wr_color(row.wr, v.data.wr), note = string.format(S.runs, row.bought)}
	end
	if row and row.take_rate and (row.offered or 0) >= 5 then
		tags[#tags + 1] = {STATS.pct(row.take_rate), S.picked_word, pick_color(row.take_rate)}
	end
	return tags
end

-- the core item a card counts toward: itself, or a core item it's a part of
---@return table? step build path entry
---@return boolean? part true when the card is only a part
local function core_of(v, item)
	if not item then return nil end
	local direct = B.path_step(v, item)
	if direct then return direct, false end
	local parent, pshare, pdepth = B.core_part_of(item, v, shop.counts)
	if parent and (pdepth or 99) <= 2 then
		local step = B.path_step(v, parent) or {item = parent, share = pshare or 0.35}
		return step, true
	end
	return nil
end

local function item_tags(v, item, row)
	local tags = {}
	if not (v and item) then return tags end
	offer_tags(v, row or v.shop[item], tags)
	return tags
end

local function special_row(v, e)
	if not v then return nil end
	if e.aug then
		local name = STATS.match_augment(v, e.aug.ability, e.aug.lines or {})
		return name and v.scrolls[name]
	end
	return v.lto[e.item] or v.shop[e.item]
end

local function draw_card(offer, c, v)
	local r = offer.rect
	if not (r and r.w > 0) then return end
	local visual = offer.visual
	if not visual or visual.view ~= v or visual.aug_fit ~= offer.aug_fit then
		local core, part = core_of(v, offer.item)
		local label = core and (part and S.core_part .. " " .. upper(item_title(core.item))
			or string.format(S.core_share, math.floor(core.share * 100 + 0.5)))
		local tags = item_tags(v, offer.item)
		if offer.aug_fit == "great" then
			tags[#tags + 1] = {"+", S.aug_great, Color(120, 225, 120, 255)}
		elseif offer.aug_fit == "good" then
			tags[#tags + 1] = {"+", S.aug_good, GOLD}
		elseif offer.aug_fit == "curse" then
			tags[#tags + 1] = {"!", S.aug_curse, Color(235, 105, 100, 255)}
		elseif offer.aug_fit == "weak" and (offer.augments and #offer.augments > 0) then
			tags[#tags + 1] = {"·", S.aug_weak, Color(165, 165, 178, 255)}
		end
		visual = {view = v, aug_fit = offer.aug_fit, core = core, part = part, label = label, tags = tags}
		offer.visual = visual
	end
	-- owned items get no frame
	local core, part = visual.core, visual.part
	if core and B.same_count(shop.counts, offer.item) == 0 then
		if part then
			frame_rect(r.x + 1, r.y + 1, r.w - 2, r.h - 2, Color(GOLD.r, GOLD.g, GOLD.b, 130), 8, 1.5)
			ribbon(r, visual.label)
		else
			glow(r.x, r.y, r.w, r.h, GOLD, 8)
			frame_rect(r.x + 1, r.y + 1, r.w - 2, r.h - 2, GOLD, 8, 2.5)
			ribbon(r, visual.label)
		end
	end
	local tags = visual.tags
	if #tags > 0 then tag_row(r.x + 12, r.y + r.h - 32, tags, c.bg, false, r.w - 24) end
	if offer.pinned and S.pinned_badge then
		local ps = measure(10, S.pinned_badge)
		local pw, ph = ps.x + 12, ps.y + 4
		local px, py = r.x + r.w - pw - 8, r.y + 8
		local pin_col = Color(115, 210, 255, 255)
		fill(px, py, pw, ph, Color(c.bg.r, c.bg.g, c.bg.b, 230), 4)
		frame_rect(px, py, pw, ph, pin_col, 4, 1)
		Render.Text(font, 10, S.pinned_badge, Vec2(px + 6, py + 2), pin_col)
	end
end

-- scroll and offer cards keep their price mid bottom edge, so numbers go in the corners
local function corner_cell(x, y, big, small, color, right)
	local bs = measure(12, big)
	local ss = measure(10, small)
	local w = math.max(bs.x, ss.x) + 12
	local cx = right and (x - w) or x
	fill(cx, y, w, 30, Color(14, 12, 18, 215), 5)
	Render.Text(font, 12, big, Vec2(cx + 6, y + 2), color)
	Render.Text(font, 10, small, Vec2(cx + 6, y + 16), Color(160, 160, 170, 255))
end

local function draw_special(e, c, v)
	local r = e.rect
	if not (r and r.w > 0) then return end
	local visual = e.visual
	if not visual or visual.view ~= v then
		visual = {view = v, row = special_row(v, e)}
		e.visual = visual
	end
	local row = visual.row
	if not row then return end
	local y = r.y + r.h - 36
	if row.wr and (row.bought or 0) >= 2 then
		corner_cell(r.x + 8, y, STATS.pct(row.wr), S.win_word .. " · " .. string.format(S.runs, row.bought), wr_color(row.wr, v.data.wr))
	end
	if row.take_rate and (row.offered or 0) >= 5 then
		corner_cell(r.x + r.w - 8, y, STATS.pct(row.take_rate), S.picked_word, pick_color(row.take_rate), true)
	end
end

--#region Build guide
local GUIDE_W, GUIDE_PAD = 300, 12

local function spell_icon(ability)
	return image("panorama/images/spellicons/" .. ability:gsub("_dc$", "") .. "_png.vtex_c")
end

-- section title: small caps, centred, a line on each side
local function guide_title(x, y, w, text, caption)
	local s = measure(12, text)
	local cs = caption and measure(11, " · " .. caption) or Vec2(0, 0)
	local total = s.x + cs.x
	local left = x + w / 2 - total / 2
	Render.Text(font, 12, text, Vec2(left, y), Color(205, 205, 215, 255))
	if caption then Render.Text(font, 11, " · " .. caption, Vec2(left + s.x, y + 1), Color(140, 140, 150, 255)) end
	local ly = y + s.y / 2
	Render.Line(Vec2(x, ly), Vec2(left - 8, ly), Color(255, 255, 255, 30), 1)
	Render.Line(Vec2(left + total + 8, ly), Vec2(x + w, ly), Color(255, 255, 255, 30), 1)
	return 22
end

-- item pictures in rows, a small number under each; owned ones fade with a green edge
local function guide_items(x, y, w, list, draw, clip_bottom)
	local iw, ih, gap, row_h = 44, 32, 5, 50
	local per = math.max(1, math.floor((w + gap) / (iw + gap)))
	for i, e in ipairs(list) do
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		local ix, iy = x + col * (iw + gap), y + row * row_h
		if draw and (not clip_bottom or iy < clip_bottom) then
			local owned = (shop.counts[e.item] or 0) > 0
			-- souvenir pictures are square
			local dx, dw = e.square and (iw - ih) / 2 or 0, e.square and ih or iw
			draw_image(item_icon(e.item), ix + dx, iy, dw, ih, owned and 110 or 255)
			if owned then frame_rect(ix, iy, iw, ih, GOOD, 4, 1.5) end
			if e.note then
				local ns = measure(11, e.note)
				Render.Text(font, 11, e.note, Vec2(ix + iw / 2 - ns.x / 2, iy + ih + 2), e.color or Color(175, 175, 185, 255))
			end
		end
	end
	return math.ceil(#list / per) * row_h
end

local function guide_lists(v)
	local d = v.data
	local core = {}
	for _, step in pairs(v.path) do core[#core + 1] = step end
	table.sort(core, function(a, b) return (a.round or 99) < (b.round or 99) end)
	local core_items = {}
	for i = 1, math.min(#core, 12) do
		core_items[i] = {item = core[i].item, note = string.format("%d%%", math.floor(core[i].share * 100 + 0.5)), color = GOLD}
	end
	-- situational: other items held at the end, best win rate first, seen at least twice
	local extra = {}
	for _, it in ipairs(d.items or {}) do
		if not v.path[it.item] and it.n >= 2 and not it.item:find("^item_dark_carnival_") then extra[#extra + 1] = it end
	end
	table.sort(extra, function(a, b) return (a.wr or 0) > (b.wr or 0) end)
	local situational = {}
	for i = 1, math.min(#extra, 6) do
		local it = extra[i]
		situational[i] = {item = it.item, note = STATS.pct(it.wr), color = STATS.tone(it.wr, d.wr)}
	end
	local souvenirs = {}
	for _, sv in ipairs(d.souvenirs or {}) do
		if #souvenirs < 6 and sv.n >= 2 then
			souvenirs[#souvenirs + 1] = {item = "item_dark_carnival_relic_" .. sv.souvenir, note = STATS.pct(sv.wr), color = STATS.tone(sv.wr, d.wr),
				square = true}
		end
	end
	local augments = {}
	for _, a in ipairs(d.augments or {}) do
		if #augments < 4 and a.ability and a.n >= 2 then augments[#augments + 1] = a end
	end
	return core_items, situational, souvenirs, augments
end

-- the winners' first 20 points on abilities that are on the bar
local function guide_skills(hero, v)
	local steps, seen, spent = {}, {}, 0
	for _, name in ipairs(v.data.skill_order or {}) do
		local base = name:gsub("_dc$", "")
		local ability = STATS.bar[base] and NPC.GetAbility(hero, name)
		if ability and #steps < 20 then
			steps[#steps + 1] = name
			if not seen[name] then
				seen[name] = true
				spent = spent + Ability.GetLevel(ability)
			end
		end
	end
	return steps, spent
end

local guide_cache = {at = 0}

local function draw_guide(fr, c, v)
	local hero = Heroes.GetLocal()
	if not (v and hero) then return end
	local screen = Render.ScreenSize()
	local x = fr.x + fr.w + 14
	local w = math.min(GUIDE_W, screen.x - x - 10)
	if w < 220 then return end
	local inner = w - GUIDE_PAD * 2
	local now = os.clock()
	local g = guide_cache
	if now >= g.at or g.v ~= v or g.x ~= x then
		g = {at = now + 0.5, v = v, x = x}
		g.core, g.situational, g.souvenirs, g.augments = guide_lists(v)
		g.steps, g.spent = guide_skills(hero, v)
		guide_cache = g
	end
	local core, situational, souvenirs, augments, steps, spent = g.core, g.situational, g.souvenirs, g.augments, g.steps, g.spent

	local function layout(draw, clip_bottom)
		local y = fr.y + GUIDE_PAD
		local ix = x + GUIDE_PAD
		if draw and y < clip_bottom then
			Render.Text(font, 15, S.guide, Vec2(ix, y), GOLD)
			local diff = v.key == "all" and S.all_diff or STATS.difficulty_name(v.key, S == TEXT.ru)
			local sub = string.format("%s · %s %s · " .. S.games_n, diff, STATS.pct(v.data.wr), S.win_word, v.data.games)
			Render.Text(font, 11, sub, Vec2(ix, y + 20), Color(165, 165, 175, 255))
		end
		y = y + 42
		if #core > 0 then
			if draw and y < clip_bottom then guide_title(ix, y, inner, S.core_items, S.of_winners) end
			y = y + 22
			y = y + guide_items(ix, y, inner, core, draw, clip_bottom) + 4
		end
		if #situational > 0 then
			if draw and y < clip_bottom then guide_title(ix, y, inner, S.situational, S.wr_caption) end
			y = y + 22
			y = y + guide_items(ix, y, inner, situational, draw, clip_bottom) + 4
		end
		if #augments > 0 then
			if draw and y < clip_bottom then guide_title(ix, y, inner, S.augments_title) end
			y = y + 22
			for _, a in ipairs(augments) do
				if draw and y < clip_bottom then
					draw_image(spell_icon(a.ability), ix, y, 26, 26)
					local host = a.hosts and a.hosts[1]
					local text_w = inner - 34 - (host and 40 or 0)
					local label = a.label or a.augment
					while #label > 1 and measure(12, label).x > text_w do label = label:sub(1, -2) end
					Render.Text(font, 12, label, Vec2(ix + 34, y + 1), Color(225, 225, 230, 255))
					Render.Text(font, 11, STATS.pct(a.wr) .. " " .. S.win_word, Vec2(ix + 34, y + 15), STATS.tone(a.wr, v.data.wr))
					if host then draw_image(item_icon(host), ix + inner - 36, y + 1, 36, 26) end
				end
				y = y + 32
			end
			y = y + 4
		end
		if #souvenirs > 0 then
			if draw and y < clip_bottom then guide_title(ix, y, inner, S.souvenirs_title, S.wr_caption) end
			y = y + 22
			y = y + guide_items(ix, y, inner, souvenirs, draw, clip_bottom) + 4
		end
		if #steps > 0 then
			if draw and y < clip_bottom then guide_title(ix, y, inner, S.skills_title) end
			y = y + 22
			local size, gap = 24, 3
			local per = math.min(10, math.floor((inner + gap) / (size + gap)))
			for i, name in ipairs(steps) do
				local col, row = (i - 1) % per, math.floor((i - 1) / per)
				local sx, sy = ix + col * (size + gap), y + row * (size + 16)
				if draw and sy < clip_bottom then
					local done = i <= spent
					draw_image(spell_icon(name), sx, sy, size, size, done and 90 or 255)
					if i == spent + 1 then frame_rect(sx - 1, sy - 1, size + 2, size + 2, GOLD, 4, 2) end
					local n = tostring(i)
					local ns = measure(10, n)
					Render.Text(font, 10, n, Vec2(sx + size / 2 - ns.x / 2, sy + size + 1), Color(150, 150, 160, 255))
				end
			end
			y = y + math.ceil(#steps / per) * (size + 16)
		end
		return y + GUIDE_PAD - fr.y
	end

	-- stop above the stash, which sits under the shop's right edge
	if not g.h then g.h = math.min(layout(false), fr.h - 70) end
	local h = g.h
	if h <= 0 then return end
	fill(x, fr.y, w, h, Color(18, 16, 24, 242), 10)
	frame_rect(x, fr.y, w, h, Color(255, 255, 255, 22), 10, 1)
	-- an error inside the layout must not leave the clip pushed: the modules drawn after this one in the
	-- same frame would be cut to the guide's rectangle
	Render.PushClip(Vec2(x, fr.y), Vec2(x + w, fr.y + h), true)
	local drawn, why = pcall(layout, true, fr.y + h)
	Render.PopClip()
	if not drawn then error(why, 0) end
end
--#endregion

scope.fill = fill
scope.frame_rect = frame_rect
scope.BAD = BAD
scope.stats_view = stats_view
scope.glow = glow
scope.GOLD = GOLD
scope.GOOD = GOOD
scope.shop = shop
scope.draw_card = draw_card
scope.draw_special = draw_special
scope.draw_guide = draw_guide
scope.shop_open = shop_open
scope.read_shop = read_shop
scope.recover_dialog = recover_dialog
end
