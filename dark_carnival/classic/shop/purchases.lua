return function(scope)
local Config = scope.Config
local modern, ui, routines, B = scope.modern, scope.ui, scope.routines, scope.B
local shop, ITEM_IDS, net, buyer = scope.shop, scope.ITEM_IDS, scope.net, scope.buyer
local affix_set, row_affix, selfplay_on, use = scope.affix_set, scope.row_affix, scope.selfplay_on, scope.use
local gold, read_shop, socket_step, cached = scope.gold, scope.read_shop, scope.socket_step, scope.cached
local TOOL_GOLD, build, recover_dialog, update_sockets = scope.TOOL_GOLD, scope.build, scope.recover_dialog, scope.update_sockets
local shop_open, publish_npc_pick, grid_open, draw_sockets = scope.shop_open, scope.publish_npc_pick, scope.grid_open, scope.draw_sockets
local draw_shop, draw_npc, draw_guide = scope.draw_shop, scope.draw_npc, scope.draw_guide

local function send_purchase(pick, way, forced_part)
	if modern and ui.protect:Get() and (forced_part or pick.item) then
		local ready = routines.protect_part(pick, forced_part, B, shop.view, shop.counts)
		if ready == false then return false, nil, "wait_lock" end
		if ready == nil then return false end
	end
	-- No clicks through Engine.RunScript(js, panel) any more: inside the JS, $.GetContextPanel() is the
	-- root of the panel's layout, not the panel (the doc's own example, panorama.md:83-98, looks the button
	-- up from there by id), so "the first button inside" was the shop's first button, Reroll. In the first
	-- test every craft "cost" 71..688 gold, the climbing reroll price, and some scrolls too. The net events
	-- and the lookups from the HUD root (buy_*_by_root_js) stay.
	if pick.kind == "craft" then
		-- "CRAFTABLE FROM INVENTORY": the recipe bought over the net (the packet and the name fallbacks are
		-- from the v2.4 script by another author, taken from the client's own messages), the HUD-root
		-- lookup, then the older recipe packet
		local rid, rec_name
		if pick.item and not pick.unknown_craft then
			local short = pick.item:gsub("^item_", "")
			rec_name = "item_recipe_" .. short
			rid = ITEM_IDS[rec_name]
			if not rid then
				local alt = short:find("^dc_") and ("item_recipe_" .. short:gsub("^dc_", "")) or ("item_recipe_dc_" .. short)
				if ITEM_IDS[alt] then rec_name, rid = alt, ITEM_IDS[alt] end
			end
		end
		-- the recipe button itself first, the one the reader saw (what a player's click does); the lookup from
		-- the HUD root next, the recipe over the net last
		if way == 1 and pick.panel and B.click_tagged(pick.panel) then
			Log.Write(string.format("[Build] Крафт из инвентаря (кнопка%s): %s (%dg, way=1)",
				B.click_confirmed and "" or ", нажатие не подтверждено", tostring(pick.item or "?"):gsub("^item_", ""),
				math.floor(pick.cost or 0)))
			return true, nil
		end
		-- (a free combine is the button's: buying the recipe over the net could pay for one it doesn't need)
		if way == 1 and rid and (pick.cost or 0) > 0 then
			net.send("dark_carnival_buy_item", {{"item_id", rid}, {"affix_id", -1}, {"affix_level", 0},
				{"shop_item_index", -1}, {"shop_component_index", -1}})
			Log.Write(string.format("[Build] Крафт рецепта (net): %s (%dg, way=1)",
				rec_name:gsub("^item_recipe_", ""), math.floor(pick.cost or 0)))
			return true, nil
		end
		if way <= 2 and B.buy_craft_by_root_js(pick.index or 0, pick.unknown_craft and "" or pick.item, pick.cost or 0) then
			Log.Write(string.format("[Build] Крафт из инвентаря: %s (%dg, way=2)",
				tostring(pick.item or "?"):gsub("^item_", ""), math.floor(pick.cost or 0)))
			return true, nil
		end
		if rid then
			net.send("dark_carnival_buy_item", {{"item_id", rid}, {"affix_id", 0}, {"affix_level", 0},
				{"shop_item_index", -1}, {"shop_component_index", pick.index or 0}})
			Log.Write(string.format("[Build] Крафт из инвентаря (recipe net): %s (%dg, way=3)",
				rec_name:gsub("^item_recipe_", ""), math.floor(pick.cost or 0)))
			return true, nil
		end
		return false, nil
	elseif pick.kind == "life" then
		net.send("dark_carnival_purchase_life", {})
		return true, nil
	elseif pick.kind == "scroll" and pick.index ~= nil then
		-- the scroll lands as a loose augment; socket_step puts it in the best long-term item
		buyer.socket = {before = affix_set(), sent_at = os.clock(), until_t = os.clock() + 8, aug = pick.aug}
		net.send("dark_carnival_purchase_enchantment_scroll", {{"purchase_index", pick.index}})
		return true, nil
	elseif pick.kind == "offer" and pick.index ~= nil then
		net.send("dark_carnival_purchase_limited_time_offer", {{"purchase_index", pick.index}})
		return true, nil
	elseif pick.parts and pick.slot ~= nil then
		local part = forced_part or B.next_unowned_part(pick)
		-- A card with nothing left to buy and TOTAL 0 (its parts all ours): bought whole - the item itself over the
		-- net with no part index (as a recipe from the inventory is), then a click on the card's own item
		-- picture, then on the card. [unclear: which of them the shop takes is not seen in game yet]
		if not part and (pick.cost or 0) == 0 then
			local whole = {index = -1, item = pick.item}
			local iid = pick.item and ITEM_IDS[pick.item]
			if way == 1 and iid then
				net.send("dark_carnival_buy_item", {{"item_id", iid}, {"affix_id", -1}, {"affix_level", 0},
					{"shop_item_index", pick.slot}, {"shop_component_index", -1}})
				Log.Write(string.format("[Build] Карточка за 0 целиком (net): %s", tostring(pick.item):gsub("^item_", "")))
				return true, whole, 1
			end
			local target = (way <= 2 and pick.top_image) or pick.panel
			if B.click_tagged(target) then
				Log.Write(string.format("[Build] Карточка за 0 целиком (клик по %s%s): %s", target == pick.panel and "карточке" or "предмету",
					B.click_confirmed and "" or ", не подтверждено", tostring(pick.item):gsub("^item_", "")))
				return true, whole, 1
			end
			return false, nil, nil
		end
		local id = part and part.item and ITEM_IDS[part.item]
		if part and part.index ~= nil then
			-- Rotate through the delivery methods starting from the cached working one (`B.preferred_buy_way`):
			-- 1 = net event + affix_id, 3 = net event without affix_id, 4 = DotaHud root JS by slot+vis_index.
			-- (2, the row button clicked through RunScript on the row panel, clicked the shop's first button
			-- instead, see above: gone.)
			local pref = B.preferred_buy_way or 1
			local seq = {1, 3, 4}
			local start = pref == 3 and 2 or (pref == 4 and 3 or 1)
			local mode = seq[((start - 1 + (way - 1)) % 3) + 1]
			-- If ITEM_IDS lacks this component name (e.g. brand-new patch item), straight to the root lookup
			if not id then mode = 4 end
			if mode == 4 and B.buy_row_by_root_js(pick.slot, part.index, part.vis_index or part.index) then
				return true, part, mode
			end
			if id then
				local affix, level = row_affix(part, mode == 3 and 2 or 1)
				net.send("dark_carnival_buy_item", {{"item_id", id}, {"affix_id", affix}, {"affix_level", level},
					{"shop_item_index", pick.slot}, {"shop_component_index", part.index}})
				return true, part, mode ~= 4 and mode or 1
			end
		end
	end
	return false, nil, nil
end

local function pick_key(pick)
	return (pick.item or (pick.aug and pick.aug.ability) or pick.kind or "?") .. ":" .. tostring(pick.slot or pick.index or 0)
end

-- What the buyer has refused in this visit (didn't go through, doesn't fit, no socket for a scroll), for
-- plan_shop. Only while self-play is buying in this very visit: by hand the plan is advice and shows all.
function B.plan_refused(option)
	if not (selfplay_on() and scope.dialog and buyer.visit == scope.dialog.opened) then return false end
	if option.kind == "scroll" and B.sockets_full_sig and B.sockets_full_sig == B.inv_signature() then return true end
	if option.kind == "life" and buyer.life_check then return true end
	return buyer.skip[pick_key(option)] == true
end

local function finish_shopping(reason)
	if modern then routines.unlock_parts(true) end
	buyer.done = true
	buyer.active = nil
	B.shop_done_at = os.clock()
	local sh = use("assets.dc_shared")
	local eid = (scope.dialog and scope.dialog.entindex) or (sh and sh.shop_entindex) or -1
	Config.WriteString("dc_shared", "shop_done", tostring(eid))
	local extra = reason and (" (" .. reason .. ")") or ""
	Log.Write("[Build] Лавка завершена, золото: " .. tostring(gold()) .. extra)
end

local function force_read_shop(t)
	shop.next = t + 1.0
	local profile_started = shop.profile_start()
	read_shop()
	shop.profile_finish("read", profile_started)
end

local function log_shop_plan(money)
	if buyer.plan_logged then return end
	buyer.plan_logged = true
	local v = shop.view
	local src = (v and v.data and (v.data.games or 0) >= 12)
		and string.format("stats:%dg", math.floor(v.data.games)) or "offline_plan"
	local items = {}
	for i, p in ipairs(shop.picked or {}) do
		local nm = p.item or (p.aug and p.aug.ability) or p.kind or "?"
		items[#items + 1] = string.format("%d)%s[%s,c=%d,net=%+d]", i, nm:gsub("^item_", ""), tostring(p.tag or ""), math.floor(p.cost or 0), math.floor(p.net or 0))
	end
	local save_txt = ""
	if shop.save_target then
		local st_tag = shop.save_target.kind == "craft" and "рецепт " or ""
		save_txt = string.format(" | копим на %s%s (%d/%d)", st_tag, (shop.save_target.item or "?"):gsub("^item_", ""), math.floor(money), math.floor(shop.save_target.cost or 0))
	end
	local craft_txt = ""
	local crs = shop.specials and shop.specials.crafts or {}
	if #crs > 0 then
		local cn = {}
		for _, cr in ipairs(crs) do
			cn[#cn + 1] = string.format("%s(%dg)", (cr.item or "recipe"):gsub("^item_", ""), math.floor(cr.cost or 0))
		end
		craft_txt = " | craft: " .. table.concat(cn, ",")
	end
	-- the hearts as read (a misread of them kept every heart unbought for a whole match)
	local lf = shop.specials and shop.specials.life
	craft_txt = craft_txt .. (lf and string.format(" | жизни %d/%d за %d", math.floor(lf.filled or 0), math.floor(lf.total or 0),
		math.floor(lf.price or 0)) or " | жизни: макс или не видно")
	local cap_n = B.owned_cap_count(shop.state)
	local off_n = #(shop.offers or {})
	local gnote = money == 0 and ("/" .. tostring(B.last_gold_src or "?")) or ""
	local ph = B.build_phase(shop.state, shop.view)
	local ph_ru = ph == "affixes" and "примочки" or (ph == "upgrade" and "апгрейд" or "сбор")
	Log.Write(string.format("[Build] План (%s, gold=%d%s, offers=%d, items=%d/%d [%s], lam=%.2f): %s%s%s",
		src, math.floor(money), gnote, math.floor(off_n), math.floor(cap_n), math.floor(B.max_items_cap()), ph_ru, shop.lambda or 0.95,
		#items > 0 and table.concat(items, " ") or "копить", save_txt, craft_txt))
	-- (and what each card on offer came to: why one wasn't bought was nowhere to be seen - Dragon Lance for
	-- Hydra's Breath in the eighth test)
	local cards = {}
	for _, o in ipairs(shop.offers or {}) do
		local ok, w = pcall(o.worth, shop.state)
		cards[#cards + 1] = string.format("%s(%dg, %s, x%.2f%s)", (o.item or "?"):gsub("^item_", ""), math.floor(o.cost or 0),
			ok and type(w) == "number" and string.format("%+d", math.floor(w)) or "?", o.mult or 0, o.tag and (", " .. tostring(o.tag)) or "")
	end
	if #cards > 0 then Log.Write("[Build] Карточки: " .. table.concat(cards, " ")) end
end

local function auto_buy()
	local t = os.clock()
	B.check_swap(t)
	-- a bought augment gets its socket before the next purchase
	if buyer.socket then
		local sh_s = use("assets.dc_shared")
		if sh_s then sh_s.shop_active_at = t end
		socket_step()
		return
	end
	if buyer.done or t < buyer.next then return end

	local money = gold()

	-- Evaluate pending shop reroll click
	if buyer.reroll_wait then
		local rw = buyer.reroll_wait
		force_read_shop(t)
		local cur_sig_shop = B.shop_signature()
		if cur_sig_shop ~= rw.sig or money < rw.gold then
			local spent = math.max(0, rw.gold - money)
			if rw.cost == 0 and spent == 0 then
				buyer.free_rerolls = (buyer.free_rerolls or 0) + 1
				Log.Write(string.format("[Build] Бесплатный реролл лавки #%d (осталось %d)", buyer.free_rerolls, math.floor(money)))
			else
				-- counted by the gold taken: when a slow first click and the fallback click both landed, that was two
				local times = (rw.cost or 0) > 0 and math.max(1, math.floor(spent / rw.cost + 0.5)) or 1
				buyer.rerolls = (buyer.rerolls or 0) + times
				Log.Write(string.format("[Build] Реролл лавки #%d за %d (осталось %d)", buyer.rerolls, math.floor(spent), math.floor(money)))
			end
			buyer.reroll_wait = nil
			buyer.skip = {}
			buyer.pin_tries = {}
			buyer.misses = 0
			buyer.plan_logged = false
			buyer.next = t + 0.35
			return
		elseif t < rw.until_t then
			buyer.next = t + 0.30
			return
		elseif rw.way == 1 then
			rw.way = 2
			rw.until_t = t + 1.15
			B.trigger_reroll(2)
			buyer.next = t + 0.65
			return
		else
			buyer.reroll_wait = nil
			buyer.reroll_blocked = true
			Log.Write("[Build] Реролл лавки не обновил товары — завершаем визит")
		end
	end

	-- Evaluate outcome of previous purchase packet
	-- A free combine takes no gold, so the gold can't tell whether it went through: what we carry does (the
	-- built item shows, or the parts go). Up to 2 s for it, then it counts as a miss like any other.
	-- the same for a shop card bought for 0 (TOTAL 0: its parts all ours)
	local act_free = buyer.gold ~= nil and buyer.active
	if act_free and act_free.free and money >= buyer.gold then
		if B.count_owned(act_free.item) > (act_free.before_count or 0) then
			Log.Write(string.format("[Build] Собрано за 0: %s", tostring(act_free.item)))
			buyer.active, buyer.gold, buyer.misses, buyer.way = nil, nil, 0, 1
			B.sockets_full_sig = nil
			force_read_shop(t)
			buyer.next = t + 0.35
			return
		end
		if t - (act_free.sent_at or t) < 2.0 then
			buyer.next = t + 0.25
			return
		end
	end
	local ce_free = buyer.gold ~= nil and buyer.craft_expect
	if ce_free and (ce_free.price or 0) <= 0 and money >= buyer.gold then
		local built = (not ce_free.unknown and ce_free.item and B.count_owned(ce_free.item) > (ce_free.before or 0))
			or B.inv_signature() ~= ce_free.sig
		if built then
			Log.Write(string.format("[Build] Собрано из инвентаря бесплатно: %s", tostring(ce_free.item or "?")))
			buyer.craft_expect, buyer.gold, buyer.misses, buyer.way = nil, nil, 0, 1
			force_read_shop(t)
			buyer.next = t + 0.35
			return
		end
		ce_free.paid_at = ce_free.paid_at or t
		if t - ce_free.paid_at < 2.0 then
			buyer.next = t + 0.25
			return
		end
	end
	if buyer.gold ~= nil then
		if money < buyer.gold then
			local spent = buyer.gold - money
			local bought_life = buyer.key == "life:0"
			local ce = buyer.craft_expect
			buyer.craft_expect = nil
			if ce then
				local got_item = (not ce.unknown) and ce.item and (B.count_owned(ce.item) > (ce.before or 0))
				local sig_changed = B.inv_signature() ~= ce.sig
				local price_ok = (ce.price or 0) <= 0 or math.abs(spent - ce.price) <= math.max(80, ce.price * 0.25)
				-- The gold can go down a moment before the built item shows in the inventory: wait up to 2 s
				-- before calling it a failure. Every craft in the first test was called one, at prices well
				-- under the recipe's, and the next shop offered the same craft again.
				if not ce.unknown and not got_item and t - (ce.paid_at or t) < 2.0 then
					ce.paid_at = ce.paid_at or t
					buyer.craft_expect = ce
					buyer.next = t + 0.25
					return
				end
				if (not ce.unknown and not got_item) or (ce.unknown and (not sig_changed or not price_ok)) then
					Log.Write(string.format("[Build] СТОП craft: списано %dg (ожидалось %dg), но %s не появился в инвентаре — отключаем craft в этой лавке!",
						math.floor(spent), math.floor(ce.price or 0), tostring(ce.item or "?")))
					Log.Write("[Build]   инвентарь до: " .. (ce.inv or "?") .. " | после: " .. B.inv_names())
					buyer.skip[ce.key or buyer.key or "?"] = true
					buyer.craft_disabled = true
					buyer.misses, buyer.way, buyer.gold = 0, 1, nil
					force_read_shop(t)
					buyer.next = t + 0.50
					return
				end
			end
			if buyer.last_mode then B.preferred_buy_way = buyer.last_mode end
			Log.Write(string.format("[Build] Куплено %s за %d (осталось %d%s)",
				buyer.last_part_name or buyer.key or "?", math.floor(spent), math.floor(money),
				buyer.active and buyer.active.partial and ", часть" or ""))
			buyer.misses, buyer.way = 0, 1
			buyer.gold = nil
			if bought_life then
				buyer.skip["life:0"] = nil
				buyer.plan_logged = false
				buyer.life_check = {filled = buyer.life_was or 0, at = os.clock()}
			end
			if buyer.active then
				buyer.active.wait_ui_until = t + 1.8
				buyer.active.last_spent_at = t
				buyer.active.sig_after = B.inv_signature()
				if buyer.active.partial then
					-- Single step of a partial craft succeeded: clear active so we re-evaluate, buy another affordable
					-- component if possible, and pin the card if we're out of gold!
					-- The row just paid for can take a moment to turn "owned" in the UI. The guard for that
					-- (wait_ui_until) went away together with `active`, and the next pass, 0.3 s later, could buy
					-- the same component again; it is kept here for B.pick_partial_craft.
					if buyer.active.last_part_idx ~= nil then
						buyer.partial_wait = {key = buyer.key, idx = buyer.active.last_part_idx, until_t = t + 1.8}
					end
					buyer.active = nil
				end
			end
			-- Immediately refresh Panorama state instead of waiting for the 1s timer;
			-- give LifeItem a tiny extra beat to flip AtMaxLives / update next life's price
			force_read_shop(t)
			buyer.next = t + (bought_life and 0.55 or 0.30)
			return
		else
			buyer.misses = buyer.misses + 1
			buyer.way = buyer.way + 1
			buyer.gold = nil
			buyer.craft_expect = nil
			local max_way = buyer.active and 4 or (buyer.last_kind == "craft" and 3 or 2)
			if buyer.way > max_way then
				local pinfo = buyer.last_part_name and string.format(" (id=%s, free=%d)", tostring(ITEM_IDS[buyer.last_part_name]), B.free_total_slots()) or ""
				Log.Write("[Build] Не удалось купить " .. tostring(buyer.last_part_name or buyer.key) .. pinfo .. ", пропуск")
				if buyer.active and buyer.active.partial and buyer.active.last_part_idx ~= nil then
					buyer.skip[(buyer.key or "?") .. ":p" .. tostring(buyer.active.last_part_idx)] = true
				else
					buyer.skip[buyer.key or "?"] = true
				end
				-- Don't let an already-maxed life rejection burn the item retry budget
				if buyer.key == "life:0" then buyer.misses = math.max(0, buyer.misses - 2) end
				buyer.way = 1
				buyer.active = nil
				-- every way failed: the last one tried must not become the preferred one on the next purchase
				buyer.last_mode = nil
			elseif buyer.active then
				-- Retry the exact same component using the next delivery method (net+affix / row JS / net no-affix / root JS)
				buyer.active.last_part_idx = nil
				buyer.active.wait_ui_until = 0
			end
		end
	end

	buyer.next = t + 0.70
	if buyer.misses >= 11 then
		finish_shopping("слишком много отказов")
		return
	end

	-- Atomic completion of a started multi-part card (never leave orphaned Staff/Helm behind!)
	if buyer.active then
		local act = buyer.active
		force_read_shop(t)
		-- Done if owned count of finished item increased
		if B.count_owned(act.item) > act.before_count then
			Log.Write("[Build] Собрано полностью: " .. tostring(act.item))
			buyer.active = nil
			B.sockets_full_sig = nil
			buyer.next = t + 0.35
			return
		end
		local offer = B.find_offer(act.slot, act.item)
		if not offer then
			Log.Write("[Build] Карточка завершена/закрыта: " .. tostring(act.item))
			buyer.active = nil
			buyer.next = t + 0.35
			return
		end
		-- Wait briefly for UI to flip the just-bought row to OwnedItem so we never double-buy it
		if act.last_part_idx ~= nil and t < (act.wait_ui_until or 0) then
			for _, pt in ipairs(offer.parts or {}) do
				if pt.index == act.last_part_idx and not pt.owned then
					buyer.next = t + 0.25
					return
				end
			end
			act.last_part_idx = nil
		end
		local next_part = B.next_unowned_part(offer, act.last_part_idx, act.partial and money or nil)
		if not next_part then
			local still_missing = act.partial and B.next_unowned_part(offer, nil, nil) or nil
			if still_missing then
				-- Finished buying all affordable components of a partial craft (e.g. bought Ogre Axe for Sange):
				-- remember & pin the card immediately so it stays for the next backstage shop!
				buyer.crafted_items = buyer.crafted_items or {}
				buyer.crafted_items[act.item] = true
				if ui.auto_pin and ui.auto_pin:Get() and not offer.pinned and offer.slot ~= nil then
					if B.send_lock_item(offer.slot, offer.item, true) then
						offer.pinned = true
						buyer.pin_tries = buyer.pin_tries or {}
						buyer.pin_tries[string.format("slot:%d:%s:1", math.floor(offer.slot), offer.item)] = 1
						shop.next = 0
						buyer.pin_next = t + 0.45
						Log.Write(string.format("[Build] Куплена часть %s — закрепили карточку для докрафта (осталось %d)",
							(act.item or "?"):gsub("^item_", ""), math.floor(money)))
					end
				end
			elseif not act.partial then
				Log.Write("[Build] Все части куплены: " .. tostring(act.item))
			end
			buyer.active = nil
			buyer.next = t + 0.50
			return
		end
		if next_part.price and next_part.price > money then
			Log.Write(string.format("[Build] Не хватило золота дособрать %s (%s стоит %d, есть %d) — закрепляем",
				tostring(act.item), tostring(next_part.item), math.floor(next_part.price), math.floor(money)))
			buyer.crafted_items = buyer.crafted_items or {}
			buyer.crafted_items[act.item] = true
			if ui.auto_pin and ui.auto_pin:Get() and not offer.pinned and offer.slot ~= nil then
				if B.send_lock_item(offer.slot, offer.item, true) then
					offer.pinned = true
					buyer.pin_tries = buyer.pin_tries or {}
					buyer.pin_tries[string.format("slot:%d:%s:1", math.floor(offer.slot), offer.item)] = 1
					shop.next = 0
					buyer.pin_next = t + 0.45
				end
			end
			buyer.skip[pick_key(offer)] = true
			buyer.active = nil
			return
		end
		if t - act.started > 18 then
			Log.Write("[Build] Таймаут сборки карточки " .. tostring(act.item))
			buyer.skip[pick_key(offer)] = true
			buyer.active = nil
			return
		end
		buyer.key = pick_key(offer)
		buyer.last_part_name = next_part.item or ("part#" .. tostring(next_part.index))
		local ok_s, sent, mode = send_purchase(offer, buyer.way, next_part)
		if mode == "wait_lock" then return end
		if ok_s and sent then
			act.last_part_idx = sent.index
			buyer.last_mode = mode
			buyer.gold = money
		else
			buyer.skip[buyer.key] = true
			buyer.active = nil
		end
		return
	end

	-- Fresh visit / next item from plan: wait up to 2 short beats if Panorama hasn't populated gold or shop cards yet
	if not buyer.plan_logged then
		local tries = buyer.zero_gold_tries or 0
		if tries < 2 and (money == 0 or #(shop.offers or {}) == 0) then
			cached["Currency"], cached["ShopFrame"], cached["BasicItemsContainer"] = nil, nil, nil
			force_read_shop(t)
			money = gold()
			if money == 0 or #(shop.offers or {}) == 0 then
				buyer.zero_gold_tries = tries + 1
				buyer.next = t + 0.55
				return
			end
		end
	end
	force_read_shop(t)
	money = shop.money or gold()
	log_shop_plan(money)

	local cur_sig = B.inv_signature()
	local final_s = B.is_final_shop()
	local sh_act = use("assets.dc_shared")
	local life = shop.specials and shop.specials.life
	-- A heart paid for has to show up: one more filled heart within 1.2 s. If none does, the hearts are
	-- at their most or can't be read; either way no more of them in this visit.
	local lc = buyer.life_check
	if lc and os.clock() - lc.at >= 1.2 then
		buyer.life_check = nil
		if life and (life.filled or 0) <= lc.filled then
			buyer.skip["life:0"] = true
			Log.Write(string.format("[Build] Сердце куплено, но не прибавилось (%d/%d) — больше не покупаем в этой лавке",
				life.filled or 0, life.total or 0))
		end
	end
	local life_key = life and pick_key(life) or "life:0"
	-- (no heart while the last one paid for hasn't shown yet)
	local want_max_life = ui.max_lives:Get() and life and life.price and life.price > 0 and not buyer.skip[life_key]
		and not buyer.life_check
	local pick
	-- Buy missing life immediately when affordable (never freezes the shop when unaffordable!)
	if want_max_life and money >= life.price then
		pick = life
	end
	if not pick then
		for _, p in ipairs(shop.picked or {}) do
			local k = pick_key(p)
			if not buyer.skip[k] and not (p.kind == "life" and buyer.life_check) then
				if p.kind == "craft" and (p.cost or 0) <= money then
					if buyer.craft_disabled then
						buyer.skip[k] = true
					else
						-- Ready "CRAFTABLE FROM INVENTORY" recipe combines owned components and FREES slots (works even at 9/9!)
						pick = p
						break
					end
				elseif p.kind == "scroll" and B.sockets_full_sig and B.sockets_full_sig == cur_sig then
					buyer.skip[k] = true
					Log.Write("[Build] Пропуск свитка (нет пустых сокетов)")
				elseif p.parts and p.slot ~= nil then
					local need_gold = math.max(p.cost or 0, p.parts_sum or 0)
					local buyable, why_no = B.all_parts_buyable(p)
					local fits, free_tot = B.slots_can_fit(p)
					local owned_all = math.max(B.card_part_counts(p), B.effective_owned_parts(p, shop.counts))
					local has_pair = B.owned_pair_upgrade(p.item, shop.counts or {}, shop.view) ~= nil
					if not B.cap_allows(p.item, owned_all, shop.state, p.is_core, p.cost, has_pair, p.pinned) then
						buyer.skip[k] = true
						Log.Write(string.format("[Build] Пропуск %s: лимит предметов (%d/%d, только апгрейды)",
							tostring(p.item):gsub("^item_", ""), math.floor(B.owned_cap_count(shop.state)), math.floor(B.max_items_cap())))
					elseif not buyable and (p.cost or 0) == 0 and why_no == "все части уже есть" then
						-- every part already ours and TOTAL 0: the card is bought whole (send_purchase)
						pick = p
						break
					elseif not buyable then
						buyer.skip[k] = true
						Log.Write("[Build] Пропуск " .. tostring(p.item) .. ": " .. tostring(why_no))
					elseif money < need_gold then
						buyer.skip[k] = true
					elseif not fits then
						buyer.skip[k] = true
						Log.Write(string.format("[Build] Пропуск %s: мало слотов (свободно %d)", tostring(p.item), math.floor(free_tot or 0)))
					else
						pick = p
						break
					end
				elseif (p.cost or 0) <= money then
					local is_equip_lto = p.kind == "offer" and p.item
						and p.item ~= "item_aghanims_shard"
						and not p.item:find("^item_dark_carnival_relic_")
						and not TOOL_GOLD[p.item]
					local lto_pair = is_equip_lto and B.owned_pair_upgrade(p.item, shop.counts or {}, shop.view) ~= nil
					if is_equip_lto and not B.cap_allows(p.item, 0, shop.state, p.is_core, p.cost, lto_pair, false) then
						buyer.skip[k] = true
						Log.Write(string.format("[Build] Пропуск LTO %s: лимит предметов (%d/%d, только апгрейды)",
							tostring(p.item):gsub("^item_", ""), math.floor(B.owned_cap_count(shop.state)), math.floor(B.max_items_cap())))
					elseif is_equip_lto and B.free_total_slots() < 1 then
						buyer.skip[k] = true
						Log.Write("[Build] Пропуск LTO " .. tostring(p.item) .. ": нет свободных слотов (9/9)")
					else
						pick = p
						break
					end
				end
			end
		end
	end

	-- Fallback: if plan_shop skipped a card we explicitly pinned or already started crafting (e.g. tight 5/6 slot_tax),
	-- buy it directly once we have the gold instead of rerolling around our own pinned item!
	if not pick then
		local best_pin, best_pm
		for _, o in ipairs(shop.offers or {}) do
			local k = pick_key(o)
			if o.item and o.parts and o.slot ~= nil and not buyer.skip[k] and not B.NEVER_BUY[o.item] and B.count_owned(o.item) == 0 then
				local owned_all, owned_real = B.card_part_counts(o)
				local eff_owned = math.max(owned_all, B.effective_owned_parts(o, shop.counts))
				local started = owned_real > 0 or (buyer.crafted_items and buyer.crafted_items[o.item] == true)
				local curse_bad = (o.aug_fit == "curse") and not o.is_core
				if (o.pinned or started) and not curse_bad and (o.mult or 0) >= 0.80 then
					local need_gold = math.max(o.cost or 0, o.parts_sum or 0)
					local has_pair = B.owned_pair_upgrade(o.item, shop.counts or {}, shop.view) ~= nil
					if need_gold > 0 and money >= need_gold
						and B.cap_allows(o.item, eff_owned, shop.state, o.is_core, o.cost, has_pair, o.pinned)
						and B.all_parts_buyable(o) and B.slots_can_fit(o) then
						local pm = (started and 2.0 or 0) + (o.is_core and 1.0 or 0) + (o.mult or 0)
						if not best_pin or pm > best_pm then best_pin, best_pm = o, pm end
					end
				end
			end
		end
		if best_pin then
			pick = best_pin
			Log.Write(string.format("[Build] Покупаем закреплённый/начатый %s за %dg (items=%d/%d)",
				(pick.item or "?"):gsub("^item_", ""), math.floor(pick.cost or 0),
				math.floor(B.owned_cap_count(shop.state)), math.floor(B.max_items_cap())))
		end
	end

	-- Save for an unaffordable life ONLY when truly on our last life (0-1 hearts), NOT in the final pre-boss shop,
	-- and within <=1000g (>=75% already in hand) — never hoard gold when we already have 2+ lives or before Cogliacci!
	local last_life = life and (life.filled or 0) <= 1
	local saving_last_life = (not final_s) and last_life and life.price and money < life.price
		and money >= life.price * 0.75 and (life.price - money) <= 1000
	if pick and saving_last_life and pick.kind ~= "life" and pick.kind ~= "craft" then
		if B.manage_pins(money) then
			if sh_act then sh_act.shop_active_at = t end
			buyer.next = t + 0.45
			return
		end
		finish_shopping(string.format("копим %d/%d на последнюю жизнь", math.floor(money), math.floor(life.price)))
		return
	end

	if not pick then
		-- 6/6, rich, nothing to buy: one weak item sold for a strong card on offer (B.try_swap_weak_slot)
		if not saving_last_life and B.try_swap_weak_slot(money, final_s, t) then
			buyer.next = t + 0.65
			return
		end
		-- Try step-by-step partial crafting of an unaffordable core/build card BEFORE rerolling or leaving!
		if not saving_last_life then
			local p_offer, p_part = B.pick_partial_craft(money)
			if p_offer and p_part then
				local pk = pick_key(p_offer)
				if pk ~= buyer.key then buyer.way = 1 end
				buyer.key = pk
				buyer.active = {
					item = p_offer.item,
					slot = p_offer.slot,
					started = t,
					before_count = B.count_owned(p_offer.item),
					last_part_idx = nil,
					wait_ui_until = 0,
					partial = true,
				}
				buyer.last_part_name = p_part.item or ("part#" .. tostring(p_part.index))
				Log.Write(string.format("[Build] Пошаговый крафт %s: берём %s (%d/%d)",
					(p_offer.item or "?"):gsub("^item_", ""),
					(buyer.last_part_name):gsub("^item_", ""),
					math.floor(p_part.price or 0), math.floor(money)))
				local ok_s, sent, mode = send_purchase(p_offer, buyer.way, p_part)
				if mode == "wait_lock" then buyer.active = nil; return end
				if ok_s and sent then
					if sh_act then sh_act.shop_active_at = t end
					buyer.active.last_part_idx = sent.index
					buyer.crafted_items = buyer.crafted_items or {}
					buyer.crafted_items[p_offer.item] = true
					B.crafted_items = buyer.crafted_items
					buyer.last_mode = mode
					buyer.gold = money
					return
				else
					buyer.skip[pk .. ":p" .. tostring(p_part.index)] = true
					buyer.active = nil
				end
			end
		end

		-- Manage Pin/Lock toggles BEFORE rerolling or exiting so partially crafted / save_target cards survive!
		if B.manage_pins(money) then
			if sh_act then sh_act.shop_active_at = t end
			buyer.next = t + 0.45
			return
		end

		local do_reroll, rcost = B.can_reroll(money, life, want_max_life)
		if do_reroll then
			local sig_before = B.shop_signature()
			if B.trigger_reroll(1) then
				if sh_act then sh_act.shop_active_at = t end
				buyer.reroll_wait = {
					sig = sig_before,
					gold = money,
					cost = rcost,
					way = 1,
					until_t = t + 1.15,
				}
				buyer.next = t + 0.70
				return
			else
				buyer.reroll_blocked = true
			end
		end
		local why = shop.save_target
			and string.format("копим на %s (%d%s)", (shop.save_target.item or "?"):gsub("^item_", ""),
				math.floor(shop.save_target.cost or 0), shop.save_target.pinned and ", закреплён" or "")
			or (final_s and "финальный закуп завершён" or "нет выгодных покупок")
		finish_shopping(why)
		return
	end

	if sh_act then sh_act.shop_active_at = t end

	local key = pick_key(pick)
	if key ~= buyer.key then buyer.way = 1 end
	buyer.key = key
	if pick.parts and pick.slot ~= nil then
		buyer.active = {
			item = pick.item,
			slot = pick.slot,
			started = t,
			before_count = B.count_owned(pick.item),
			last_part_idx = nil,
			wait_ui_until = 0,
			-- (a card for 0 takes no gold: the item showing up is its confirmation)
			free = (pick.cost or 0) == 0,
			sent_at = t,
		}
		local first_part = B.next_unowned_part(pick)
		buyer.last_part_name = first_part and (first_part.item or ("part#" .. tostring(first_part.index))) or pick.item
		local ok_s, sent, mode = send_purchase(pick, buyer.way, first_part)
		if mode == "wait_lock" then buyer.active = nil; return end
		if ok_s and sent then
			buyer.active.last_part_idx = sent.index
			buyer.last_mode = mode
			buyer.gold = money
		else
			Log.Write("[Build] Невозможно купить " .. key)
			buyer.skip[key] = true
			buyer.active = nil
		end
	else
		buyer.last_kind = pick.kind
		buyer.last_mode = nil -- not a card part: its confirmation says nothing about the way card parts are sent
		buyer.last_part_name = (pick.kind == "life" and (pick.tag or "life")) or pick.item or (pick.aug and pick.aug.ability) or pick.kind
		buyer.life_was = pick.kind == "life" and (pick.filled or 0) or nil
		if pick.kind == "craft" then
			buyer.craft_expect = {
				key = key,
				item = pick.item,
				unknown = pick.unknown_craft == true,
				before = pick.item and B.count_owned(pick.item) or 0,
				sig = B.inv_signature(),
				price = pick.cost or pick.price or 0,
				inv = B.inv_names(),
			}
		else
			buyer.craft_expect = nil
		end
		local ok_s, _, mode = send_purchase(pick, buyer.way)
		if mode == "wait_lock" then return end
		if ok_s then
			buyer.gold = money
		else
			Log.Write("[Build] Невозможно купить " .. key)
			buyer.skip[key] = true
			buyer.craft_expect = nil
		end
	end
end

local function in_mode()
	return Engine.IsInGame() and use("assets.dc_shared").level() == "camp"
end

-- also called from OnDraw, since OnUpdate stops while paused
local function refresh_shop()
	local now = os.clock()
	if shop.visit ~= (scope.dialog and scope.dialog.opened) then
		shop.visit, shop.next = scope.dialog and scope.dialog.opened, 0
	end
	if now < shop.next then return end
	shop.next = now + 1.0
	local profile_started = shop.profile_start()
	read_shop()
	shop.profile_finish("read", profile_started)
end

-- Moves the buyer's deadlines that are in flight on by `dt` seconds: for a pause of the game (OnUpdate
-- doesn't run then) and for the time the buying waits on a socket prompt.
---@param dt number
function B.shift_buyer(dt)
	if dt <= 0 then return end
	if buyer.active and buyer.active.started then buyer.active.started = buyer.active.started + dt end
	if buyer.reroll_wait then buyer.reroll_wait.until_t = buyer.reroll_wait.until_t + dt end
	if buyer.partial_wait then buyer.partial_wait.until_t = buyer.partial_wait.until_t + dt end
end

-- One part of the shop's work, timed: one that runs past 30 ms is written to the log (once in 5 s each). The
-- shop dropped the game to 1 FPS in the eighteenth test (2026-12-09) with nothing in the log to say which part.
-- Every JS run of the shop's goes through here: counted for the frame watch (B.frame_watch), and timed.
function B.js_run(js, panel)
	local t0 = os.clock()
	local ok, err = pcall(Engine.RunScript, js, panel)
	B.js_n = (B.js_n or 0) + 1
	B.js_ms = (B.js_ms or 0) + (os.clock() - t0) * 1000
	return ok, err
end

-- Frames with the shop open, against the time this module spent in them. The shop ran at 1, 7 and 3 FPS in
-- tests while no handler of ours went over its limits (the last, 2026-12-09: nothing over 30 ms a step, no
-- "busy"), so the log said nothing of whose time it was. A second of under 15 frames with a dialog open is
-- written once in 5 s: the frames, the longest, the module's own time in that second and its JS runs.
function B.frame_watch()
	local c = os.clock()
	local fw = B.fw
	if not fw then
		fw = {from = c, n = 0, max = 0, last = c, ours0 = B.ours_ms or 0, js0 = B.js_n or 0, jsms0 = B.js_ms or 0}
		B.fw = fw
	end
	local gap = c - fw.last
	fw.last, fw.n = c, fw.n + 1
	if gap > fw.max then fw.max = gap end
	if c - fw.from < 1 then return end
	local span = c - fw.from
	if fw.n / span < 15 and scope.dialog and c >= (B.fw_log_at or 0) and span < 5 then
		B.fw_log_at = c + 5
		Log.Write(string.format("[Build] лавка: %d кадров за %.1f с (самый долгий %.0f мс), наш модуль %.0f мс, JS %d раз (%.0f мс)",
			fw.n, span, fw.max * 1000, (B.ours_ms or 0) - fw.ours0, (B.js_n or 0) - fw.js0, (B.js_ms or 0) - fw.jsms0))
	end
	B.fw = {from = c, n = 0, max = 0, last = c, ours0 = B.ours_ms or 0, js0 = B.js_n or 0, jsms0 = B.js_ms or 0}
end

function B.timed(name, fn, ...)
	local t0 = os.clock()
	local a, b = fn(...)
	local dt = os.clock() - t0
	B.ours_ms = (B.ours_ms or 0) + dt * 1000
	if dt > 0.03 then
		B.slow_at = B.slow_at or {}
		if t0 >= (B.slow_at[name] or 0) then
			B.slow_at[name] = t0 + 5
			Log.Write(string.format("[Build] медленно: %s %.0f мс", name, dt * 1000))
		end
	end
	return a, b
end

function build.OnUpdate()
	if modern and not ui.planner:Get() then return end
	if not ui.enable:Get() or not in_mode() then return end
	-- The buyer's deadlines are wall-clock time, but OnUpdate stops while the game is paused: an 18 s pause
	-- in the middle of a card ended with the card skipped and its bought parts orphaned. The time this
	-- callback didn't run is added to the deadlines that are in flight.
	local frame_dt = 0
	do
		local clock = os.clock()
		local gap = clock - (B.last_update or clock)
		B.last_update = clock
		if gap > 1.0 then
			B.shift_buyer(gap)
			if buyer.socket then
				buyer.socket.until_t = buyer.socket.until_t + gap
				if buyer.socket.sent_at then buyer.socket.sent_at = buyer.socket.sent_at + gap end
			end
			if B.pending_loose_move and B.pending_loose_move.sent_at then
				B.pending_loose_move.sent_at = B.pending_loose_move.sent_at + gap
			end
		else
			frame_dt = gap
		end
	end
	shop.profile_enabled = ui.profile:Get()
	B.timed("recover_dialog", recover_dialog)
	B.timed("update_sockets", update_sockets)
	if not (scope.dialog and shop_open()) then B.timed("publish_npc_pick", publish_npc_pick) end
	-- the socket prompt may replace the shop view, so this runs whether or not the shop reads open
	B.timed("tick_close_grid", B.tick_close_grid)
	B.timed("tick_replace_popup", B.tick_replace_popup)
	if buyer.socket then B.timed("socket_step", socket_step) end
	-- asked once: each shop_open() re-reads the dialog and the shop panels, and a dialog dropped between
	-- two of them used to leave `buying` true with no dialog to read below
	local open, bot = B.timed("shop_open", shop_open), selfplay_on()
	local buying = open and bot
	if open then B.timed("read_shop", refresh_shop) end
	if buying and scope.dialog then
		if buyer.visit ~= scope.dialog.opened then
			buyer.visit, buyer.done, buyer.gold, buyer.key, buyer.misses, buyer.way, buyer.skip = scope.dialog.opened, false, nil, nil, 0, 1, {}
			buyer.life_check, buyer.life_was = nil, nil
			buyer.active, buyer.last_part_name, buyer.plan_logged, buyer.zero_gold_tries = nil, nil, false, 0
			buyer.craft_expect, buyer.craft_disabled = nil, false
			buyer.rerolls, buyer.free_rerolls, buyer.reroll_wait, buyer.reroll_blocked = 0, 0, nil, false
			buyer.pin_tries, buyer.pin_next, buyer.last_mode = {}, 0, nil
			buyer.swaps, buyer.next_swap_t = 0, 0
			buyer.next = os.clock() + 0.65
			Config.WriteString("dc_shared", "shop_done", "")
		end
		-- One thing at a time on the socket prompt. In the first test the buyer's scroll job (socket_step,
		-- a move by net message) and the loose-augment handler (a click on a socket) both worked the same
		-- prompt in the same frame, and the buyer went on clicking the shop under a prompt that had opened
		-- on its own: the shop and the prompt stood stuck together.
		local grid = grid_open()
		if buyer.socket then
			-- the bought scroll's augment: the job has it (auto_buy waits on it); new augments are only noted
			B.timed("auto_buy", auto_buy)
			B.timed("socket_loose", B.try_auto_socket_loose, true)
		elseif grid and os.clock() - (B.grid_hold_since or os.clock()) < 6 then
			-- a prompt with nothing of the buyer's in flight: the loose-augment handler takes it, the buying
			-- waits (its deadlines with it). Six seconds at most, in case the prompt won't close.
			B.grid_hold_since = B.grid_hold_since or os.clock()
			B.shift_buyer(frame_dt)
			B.timed("socket_loose", B.try_auto_socket_loose, false)
		else
			if not grid then B.grid_hold_since = nil end
			B.timed("auto_buy", auto_buy)
			B.timed("socket_loose", B.try_auto_socket_loose, not grid)
		end
	elseif bot and not buyer.socket then
		B.timed("socket_loose", B.try_auto_socket_loose, false)
		B.timed("swap_backpack", B.try_swap_backpack)
	end
end

function build.OnDraw()
	if modern and not ui.planner:Get() then return end
	if not ui.enable:Get() or not in_mode() then return end
	B.frame_watch()
	B.timed("draw_sockets", draw_sockets)
	-- OnUpdate stops while the game is paused, so the draw side recovers the dialog too
	B.timed("recover_dialog", recover_dialog)
	if not scope.dialog then return end
	if B.timed("shop_open", shop_open) then
		B.timed("read_shop", refresh_shop)
		B.timed("draw_shop", draw_shop)
	else
		B.timed("draw_npc", draw_npc)
	end
end

function build.OnGameEnd()
	scope.dialog, shop.offers, shop.picked, shop.save_target, shop.state, shop.view = nil, {}, nil, nil, nil, nil
	buyer.active, buyer.socket, buyer.done, buyer.gold, buyer.plan_logged = nil, nil, false, nil, false
	buyer.rerolls, buyer.free_rerolls, buyer.reroll_wait, buyer.reroll_blocked = 0, 0, nil, false
	B.swap_tried, B.swap_disabled, B.swap_fails, B.pending_swap, B.sockets_full_sig = {}, false, 0, nil, nil
	B.deferred_loose, B.last_inv_sig, B.inv_sig_changed_at = {}, nil, nil
	B.shop_done_at = nil
	scope.npc_view = {at = 0, cards = {}}
	B.seen_affixes, B.loose_queue, B.loose_grid_since, B.loose_next = nil, nil, nil, 0
	B.loose_click_sig, B.loose_open_tries, B.loose_open_next, B.close_grid_plan, B.match_seen_at = nil, {}, 0, nil, nil
	B.slotted_affixes, B.bad_affixes, B.shop_new_affixes, B.pending_loose_move, B.last_filled_total, B.socket_changed_at, B.no_grid_sock_try = {}, {}, {}, nil, nil, nil, nil
	B.locked_slots = {}
	buyer.crafted_items = {}
	B.crafted_items = {}
	B._gm = nil
	B.affix_fails, B.last_dialog, B.last_update, buyer.partial_wait, B.grid_hold_since = {}, nil, nil, nil, nil
	use("assets.dc_shared").round_num = nil
	Config.WriteString("dc_shared", "shop_done", "")
end

if modern then
	ui.planner:SetCallback(function()
		routines.unlock_parts(true)
		build.OnGameEnd()
		routines.reset_shop()
	end)
end
if modern then routines.draw_guide = draw_guide end
return build
end
