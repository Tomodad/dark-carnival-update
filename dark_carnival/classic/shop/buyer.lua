return function(scope)
local use, B, PAGES, ITEM_BY_TITLE = scope.use, scope.B, scope.PAGES, scope.ITEM_BY_TITLE
local upper, ITEM_IDS, shop, shop_open = scope.upper, scope.ITEM_IDS, scope.shop, scope.shop_open
local hero_profile, ITEM_DATA, read_grid, ui = scope.hero_profile, scope.ITEM_DATA, scope.read_grid, scope.ui
local modern, grid_open, find, sockets = scope.modern, scope.grid_open, scope.find, scope.sockets
local gold, hero_key, socket_advice, each_child = scope.gold, scope.hero_key, scope.socket_advice, scope.each_child
local text_of, HERO_PLAN = scope.text_of, scope.HERO_PLAN

--#region Self-play buying
-- one purchase per step; one that doesn't move the gold gets one retry another way, then is skipped
local net = use("assets.dc_net")

local buyer = {next = 0, gold = nil, key = nil, misses = 0, way = 1, done = false, visit = nil, skip = {}}

local function selfplay_on()
	-- another module's widget, there by the time this runs: found by its menu path once, not on every update
	local w = B.selfplay_switch
	if not w then
		w = PAGES.find(PAGES.autoplay, "Self-Play", "Enable")
		B.selfplay_switch = w
	end
	return w ~= nil and w:Get()
end

-- the augment riding on a part row, as the shop event wants it: id and level, or -1 for none
local function row_affix(part, way)
	local aug = part.augments and part.augments[1]
	if not aug or way > 1 then return -1, 0 end
	local name = aug.title and ITEM_BY_TITLE[upper(aug.title)]
	local id = name and ITEM_IDS[name]
	if not id then return -1, 0 end
	local lvl = (aug.rarity and aug.rarity > 0) and math.floor(aug.rarity) or 1
	return id, lvl
end

-- a bought scroll's augment is whichever index wasn't there before
local function affix_set()
	local set = {}
	for _, ab in ipairs(Abilities.GetAll()) do
		local name = Ability.GetName(ab) or ""
		if name:find("^item_dark_carnival_affix_") then set[Entity.GetIndex(ab)] = true end
	end
	return set
end

function B.inv_signature()
	local hero = Heroes.GetLocal()
	if not hero then return "" end
	local parts = {}
	for slot = 0, 8 do
		local it = NPC.GetItemByIndex(hero, slot)
		parts[#parts + 1] = it and (slot .. ":" .. Ability.GetName(it)) or ""
	end
	return table.concat(parts, "|")
end

-- every slot (inventory, backpack, stash) as "slot:name" for the log: what a craft really left behind
function B.inv_names()
	local hero = Heroes.GetLocal()
	if not hero then return "" end
	local parts = {}
	for slot = 0, 16 do
		local it = NPC.GetItemByIndex(hero, slot)
		if it then parts[#parts + 1] = slot .. ":" .. (Ability.GetName(it) or "?"):gsub("^item_", "") end
	end
	return table.concat(parts, " ")
end

function B.count_owned(item_name)
	local hero = Heroes.GetLocal()
	if not (hero and item_name) then return 0 end
	local n = 0
	for slot = 0, 8 do
		local it = NPC.GetItemByIndex(hero, slot)
		if it and Ability.GetName(it) == item_name then n = n + 1 end
	end
	return n
end

function B.part_panel_valid(part)
	if not (part and part.panel) then return false end
	local ok_v, val = pcall(part.panel.IsValid, part.panel)
	return ok_v and val == true
end

function B.all_parts_buyable(offer)
	if not (offer and offer.parts and #offer.parts > 0 and offer.slot ~= nil) then
		return false, "нет списка частей"
	end
	local missing = 0
	for _, part in ipairs(offer.parts) do
		if not part.owned then
			missing = missing + 1
			local has_id = part.item ~= nil and ITEM_IDS[part.item] ~= nil
			local has_panel = B.part_panel_valid(part)
			if not has_id and not has_panel then
				if not part.item then
					return false, "не распознана часть #" .. tostring(part.index)
				end
				return false, "нет ITEM_ID для " .. tostring(part.item)
			end
			if part.index == nil then
				return false, "нет индекса части " .. tostring(part.item or "?")
			end
		end
	end
	if missing == 0 then return false, "все части уже есть" end
	return true, nil
end

function B.slots_can_fit(offer)
	local hero = Heroes.GetLocal()
	if not hero then return false, 0 end
	local main_free, bp_free = 0, 0
	for slot = 0, 5 do if not NPC.GetItemByIndex(hero, slot) then main_free = main_free + 1 end end
	for slot = 6, 8 do if not NPC.GetItemByIndex(hero, slot) then bp_free = bp_free + 1 end end
	local total_free = main_free + bp_free
	local non_recipe_missing, owned_parts, has_recipe_missing = 0, 0, false
	for _, part in ipairs(offer.parts or {}) do
		if part.owned then
			owned_parts = owned_parts + 1
		elseif part.recipe then
			has_recipe_missing = true
		else
			non_recipe_missing = non_recipe_missing + 1
		end
	end
	if non_recipe_missing == 0 then return true, total_free end
	-- Single final piece of an owned upgrade combines directly into the existing slot
	if non_recipe_missing == 1 and owned_parts > 0 then return true, total_free end
	-- Without a separate recipe, buying the last component auto-combines all parts immediately (needs 1 fewer free slot!)
	local need_free = (not has_recipe_missing and non_recipe_missing >= 2) and (non_recipe_missing - 1) or non_recipe_missing
	return total_free >= need_free, total_free
end

function B.part_priority(part)
	local sc = part.price or 0
	for _, aug in ipairs(part.augments or {}) do
		if aug.fit == "great" then sc = sc + 5000
		elseif aug.fit == "good" then sc = sc + 1800
		elseif (aug.rarity or 1) < 0 then sc = sc - 2500 end
	end
	if part.price and part.old and part.price < part.old then sc = sc + 900 end
	return sc
end

-- Non-recipe parts first (great augment -> discounted -> most expensive); recipe strictly last & never while disabled
function B.next_unowned_part(offer, skip_idx, max_price)
	local best, best_sc
	local any_non_recipe = false
	for _, part in ipairs(offer.parts or {}) do
		if not part.owned and part.index ~= nil then
			local can_buy = (part.item and ITEM_IDS[part.item]) or B.part_panel_valid(part)
			if not part.recipe then
				any_non_recipe = true
				local p = part.price or 0
				if can_buy and part.index ~= skip_idx and not part.disabled and (not max_price or (p > 0 and p <= max_price)) then
					local sc = B.part_priority(part)
					if not best or sc > best_sc then best, best_sc = part, sc end
				end
			end
		end
	end
	if best then return best end
	-- Only allow buying the recipe once ALL non-recipe components are owned
	if any_non_recipe then return nil end
	for _, part in ipairs(offer.parts or {}) do
		if not part.owned and part.index ~= nil and part.index ~= skip_idx and not part.disabled then
			local can_buy = (part.item and ITEM_IDS[part.item]) or B.part_panel_valid(part)
			local p = part.price or 0
			if can_buy and (not max_price or (p > 0 and p <= max_price)) then
				return part
			end
		end
	end
	return nil
end

function B.find_offer(slot, item_name)
	for _, o in ipairs(shop.offers or {}) do
		if o.slot == slot and o.item == item_name then return o end
	end
	for _, o in ipairs(shop.offers or {}) do
		if o.item == item_name then return o end
	end
	return nil
end

-- Safe non-destructive swap if a strong completed item landed in backpack (6..8) while junk sits in main (0..5)
function B.try_swap_backpack()
	if B.swap_disabled then return end
	-- the 2 s throttle first: shop_open() below is a handful of Panorama calls, and this is asked every update
	local t = os.clock()
	if t < (B.swap_next or 0) then return end
	if not selfplay_on() or shop_open() then return end
	B.swap_next = t + 2.0
	local hero = Heroes.GetLocal()
	if not hero then return end
	local v = B.stats_view()
	local prof = hero_profile(v)

	-- Verify previous attempt once before trying anything else
	if B.pending_swap then
		local ps = B.pending_swap
		B.pending_swap = nil
		local cur = NPC.GetItemByIndex(hero, ps.dst)
		if cur and Entity.GetIndex(cur) == ps.idx then
			B.swap_fails = 0
			Log.Write(string.format("[Build] Переложил %s из рюкзака в слот %d вместо %s", ps.bp_name, ps.dst, ps.old_name))
		else
			B.swap_fails = (B.swap_fails or 0) + 1
			if B.swap_fails >= 3 then B.swap_disabled = true end
			return
		end
	end

	local boots_main = 0
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(hero, slot)
		local d = it and ITEM_DATA[Ability.GetName(it)]
		if d and d.boots then boots_main = boots_main + 1 end
	end

	-- Bonus value for already-socketed augments so augmented items (e.g. Mekansm w/ 2 gems) move out of backpack into 0..5!
	local sock_bonus = {}
	local gv = read_grid(true)
	if gv and gv.cells then
		for _, cell in ipairs(gv.cells) do
			local filled = 0
			for _, sk in ipairs(cell.sockets or {}) do
				if not sk.empty then
					filled = filled + ((sk.rarity or 1) >= 3 and 2 or 1)
				end
			end
			if filled > 0 then sock_bonus[cell.slot] = filled * 340 end
		end
	end

	local best_bp
	for slot = 6, 8 do
		local it = NPC.GetItemByIndex(hero, slot)
		if it then
			local name = Ability.GetName(it)
			local ok_r, is_rec = pcall(Item.IsRecipe, it)
			if not (ok_r and is_rec) and not B.is_raw_component(name) and not B.EARLY_JUNK[name] then
				local k = B.keep_score(name, prof, v, nil) + (sock_bonus[slot] or 0)
				if not best_bp or k > best_bp.keep then
					best_bp = {slot = slot, item = it, name = name, keep = k, boots = ITEM_DATA[name] and ITEM_DATA[name].boots == true}
				end
			end
		end
	end
	if not best_bp then return end

	local worst_main
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(hero, slot)
		if not it then
			worst_main = {slot = slot, name = "<empty>", keep = 0}
			break
		end
		local name = Ability.GetName(it)
		local is_b = ITEM_DATA[name] and ITEM_DATA[name].boots == true
		local k = B.keep_score(name, prof, v, nil) + (sock_bonus[slot] or 0)
		if best_bp.boots then
			if is_b and (not worst_main or k < worst_main.keep) then
				worst_main = {slot = slot, name = name, keep = k}
			end
		elseif not (is_b and boots_main <= 1) then
			if not worst_main or k < worst_main.keep then
				worst_main = {slot = slot, name = name, keep = k}
			end
		end
	end
	if not worst_main then return end
	if worst_main.name ~= "<empty>" and best_bp.keep < worst_main.keep + 350 then return end

	local item_idx = Entity.GetIndex(best_bp.item)
	local hero_idx = Entity.GetIndex(hero)
	local s_key = tostring(item_idx) .. ":" .. tostring(worst_main.slot)
	if B.swap_tried[s_key] then return end
	B.swap_tried[s_key] = true

	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not (hud and hud:IsValid()) then return end
	local js = string.format(
		"try{var ot=(typeof dotaunitorder_t!=='undefined'&&dotaunitorder_t.DOTA_UNIT_ORDER_MOVE_ITEM)||19;var oi=(typeof PlayerOrderIssuer_t!=='undefined'&&PlayerOrderIssuer_t.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY)||3;if(typeof Game!=='undefined'&&Game.PrepareUnitOrders){Game.PrepareUnitOrders({OrderType:ot,TargetIndex:%d,AbilityIndex:%d,UnitIndex:%d,OrderIssuer:oi,Queue:false,ShowEffects:false});}}catch(e){}",
		math.floor(worst_main.slot), math.floor(item_idx), math.floor(hero_idx)
	)
	local ok_js = B.js_run(js, hud)
	if ok_js then
		B.pending_swap = {dst = worst_main.slot, idx = item_idx, bp_name = best_bp.name, old_name = worst_main.name}
	end
end

B.REROLL_JS_1 = [[
try {
  var root = $.GetContextPanel();
  if (root && root.id !== 'RerollItem' && root.FindChildTraverse) {
    var found = root.FindChildTraverse('RerollItem');
    if (found) root = found;
  }
  if (root && root.IsValid && root.IsValid()) {
    var target = null;
    var walk = function(p, depth) {
      if (!p || depth > 5 || target) return;
      if (p.visible === false) return;
      var pt = p.paneltype || '';
      var pid = (p.id || '').toLowerCase();
      if (p !== root && (pt === 'Button' || pt === 'TextButton' || pid.indexOf('button') !== -1 || pid.indexOf('btn') !== -1)) {
        if (p.enabled !== false && (!p.BHasClass || !p.BHasClass('Disabled'))) {
          target = p;
          return;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), depth + 1);
    };
    walk(root, 0);
    $.DispatchEvent('Activated', target || root, 'mouse');
  }
} catch (e) {}
]]

B.REROLL_JS_2 = [[
try {
  var root = $.GetContextPanel();
  if (root && root.id !== 'RerollItem' && root.FindChildTraverse) {
    var found = root.FindChildTraverse('RerollItem');
    if (found) root = found;
  }
  if (root && root.IsValid && root.IsValid()) {
    $.DispatchEvent('Activated', root, 'mouse');
  }
} catch (e) {}
]]
-- (Way 1 clicks the button inside RerollItem, way 2 the RerollItem panel itself. Way 2 used to click the
-- panel and then its first button as well: two clicks, and where both land, two paid rerolls for one.)

function B.shop_signature()
	local parts = {}
	for _, o in ipairs(shop.offers or {}) do
		parts[#parts + 1] = tostring(o.item or "?") .. ":" .. tostring(o.cost or o.price or 0)
	end
	for _, e in ipairs((shop.specials and shop.specials.scrolls) or {}) do
		parts[#parts + 1] = "s:" .. tostring(e.aug and e.aug.ability or "?") .. ":" .. tostring(e.price or 0)
	end
	for _, e in ipairs((shop.specials and shop.specials.offers) or {}) do
		parts[#parts + 1] = "o:" .. tostring(e.item or "?") .. ":" .. tostring(e.price or 0)
	end
	parts[#parts + 1] = "r:" .. tostring(shop.specials and shop.specials.reroll or -1)
	return table.concat(parts, "|")
end

function B.free_total_slots()
	local hero = Heroes.GetLocal()
	if not hero then return 0 end
	local free = 0
	for slot = 0, 8 do
		if not NPC.GetItemByIndex(hero, slot) then free = free + 1 end
	end
	return free
end

function B.toggle_pin_by_slot_js(slot_idx, mode)
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not (hud and hud:IsValid()) then return false end
	local js = string.format([[
try {
  var hud = $.GetContextPanel();
  var c = hud && hud.FindChildTraverse ? hud.FindChildTraverse('BasicItemsContainer') : null;
  var card = c && c.GetChild ? c.GetChild(%d) : null;
  var mode = %d;
  if (card && card.visible !== false) {
    var cr = card.GetPositionWithinWindow ? card.GetPositionWithinWindow() : {x: 0, y: 0};
    var cw = card.actuallayoutwidth || 280;
    var found = null, btnFallback = null, geomFallback = null;
    var walk = function(p, d) {
      if (!p || d > 6 || p.visible === false) return;
      var pid = (p.id || '').toLowerCase();
      if (pid === 'itemcomponentcontainer') return;
      var pt = p.paneltype || '';
      var hasCls = p.BHasClass && (p.BHasClass('PinButton') || p.BHasClass('LockButton') || p.BHasClass('Pin')
        || p.BHasClass('PinToggle') || p.BHasClass('PinIcon') || p.BHasClass('FreezeButton'));
      if (pid.indexOf('pin') !== -1 || pid.indexOf('lock') !== -1 || pid.indexOf('freeze') !== -1 || pid.indexOf('keep') !== -1 || hasCls) {
        if (pt === 'Button' || pt === 'ToggleButton' || pt === 'TextButton') { found = p; return; }
        if (!found) found = p;
      }
      var w = p.actuallayoutwidth || 0, h = p.actuallayoutheight || 0;
      if (!btnFallback && (pt === 'Button' || pt === 'ToggleButton' || pt === 'TextButton') && w >= 14 && w <= 72 && h >= 14 && h <= 72) {
        btnFallback = p;
      }
      if (!geomFallback && pt !== 'Label' && pt !== 'DOTAItemImage' && w >= 18 && w <= 52 && h >= 18 && h <= 52 && Math.abs(w - h) <= 10) {
        var pp = p.GetPositionWithinWindow ? p.GetPositionWithinWindow() : {x: 0, y: 0};
        var relY = pp.y - cr.y;
        var relCx = Math.abs((pp.x + w * 0.5) - (cr.x + cw * 0.5));
        if (relY >= 14 && relY <= 130 && relCx <= cw * 0.30) {
          geomFallback = p;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
    };
    walk(card, 0);
    var tgt = found || btnFallback || geomFallback;
    if (tgt && mode === 2 && tgt.GetParent) {
      var par = tgt.GetParent();
      if (par && par !== card && (par.paneltype === 'Button' || par.paneltype === 'ToggleButton' || (par.actuallayoutwidth || 999) <= 90)) {
        tgt = par;
      }
    }
    if (tgt) {
      $.DispatchEvent('Activated', tgt, 'mouse');
    }
  }
} catch (e) {}
]], math.floor(slot_idx or 0), math.floor(mode or 1))
	local ok = B.js_run(js, hud)
	return ok == true
end

-- Auto-click helper for "CRAFTABLE FROM INVENTORY:" recipe buttons (Way 2: root search by itemname / price / index)
-- Writes the item each picture in the recipe section shows on the picture's panel as the attribute dc_item
-- (read by read_craftable_specials). Only the recipe section (#RecipeItemsContainer); without it, from
-- BasicItemsContainer up four levels (the whole shop: that walk, every 2 s, was part of the 1 FPS).
B.ITEM_TAG_JS = [[
(function () {
  try {
    var root = $.GetContextPanel();
    var shop = root.FindChildTraverse ? root.FindChildTraverse('RecipeItemsContainer') : null;
    if (!shop) {
      var basic = root.FindChildTraverse ? root.FindChildTraverse('BasicItemsContainer') : null;
      if (!basic) return;
      shop = basic;
      for (var k = 0; k < 4 && shop.GetParent && shop.GetParent(); k++) shop = shop.GetParent();
    }
    var walk = function (p, d) {
      if (!p || d > 30) return;
      if (p.paneltype === 'DOTAItemImage' && p.itemname) p.SetAttributeString('dc_item', String(p.itemname));
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
    };
    walk(shop, 0);
  } catch (e) {}
})();
]]

-- A click on the very panel the shop reader saw: it is tagged with an attribute (UIPanel:SetAttribute) and
-- found by it from the HUD root. The lookups by the section's header and the price missed the recipe button
-- in one shop of two (sixteenth test, 2026-12-09: two clicks and the recipe over the net, nothing built).
-- (the shop first - four levels above BasicItemsContainer, as ITEM_TAG_JS - and the whole HUD only when the
-- panel isn't in it: every click walked the whole HUD, 60 levels deep)
B.TAGGED_CLICK_JS = [[
(function () {
  try {
    var root = $.GetContextPanel();
    while (root.GetParent && root.GetParent()) root = root.GetParent();
    var want = '%s';
    var hit = null;
    var walk = function (p, d) {
      if (!p || hit || d > 60) return;
      if (p.GetAttributeString && p.GetAttributeString('dc_click', '') === want) { hit = p; return; }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
    };
    var shop = root.FindChildTraverse ? root.FindChildTraverse('BasicItemsContainer') : null;
    if (shop) {
      for (var k = 0; k < 4 && shop.GetParent && shop.GetParent(); k++) shop = shop.GetParent();
      walk(shop, 0);
    }
    if (!hit) walk(root, 0);
    if (hit) { $.DispatchEvent('Activated', hit, 'mouse'); root.SetAttributeString('dc_click_done', want); }
  } catch (e) {}
})();
]]

---@param panel UIPanel|nil
---@return boolean clicked the panel was found and clicked
function B.click_tagged(panel)
	if not panel then return false end
	local ok_v, valid = pcall(panel.IsValid, panel)
	if not (ok_v and valid) then return false end
	B.click_seq = (B.click_seq or 0) + 1
	local token = "c" .. tostring(B.click_seq)
	if not pcall(panel.SetAttribute, panel, "dc_click", token) then return false end
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not hud then return false end
	if not B.js_run(string.format(B.TAGGED_CLICK_JS, token), hud) then return false end
	-- (whether an attribute set from Lua is the one JS reads, and back, is [unclear]: not seen in game yet.
	-- The click counts as sent either way - a second click by another way right after it could pay twice -
	-- and the mark read back only goes to the log)
	local ok_m, mark = pcall(hud.GetAttribute, hud, "dc_click_done", "")
	B.click_confirmed = ok_m and mark == token
	return true
end

function B.buy_craft_by_root_js(craft_idx, item_name, price)
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not (hud and hud:IsValid()) then return false end
	local safe_name = tostring(item_name or ""):gsub("[^%w_]", "")
	-- (a free combine's button reads "0": a one-digit price used to count as none, and that button was
	-- never found - thirteenth test, 2026-12-09)
	-- wrapped in a function like the other snippets: a `return` at the top level of a script is a syntax
	-- error that try/catch cannot catch, so this whole way of buying never ran
	local js = string.format([[
(function(){ try {
  var hud = $.GetContextPanel();
  var basic = hud && hud.FindChildTraverse ? hud.FindChildTraverse('BasicItemsContainer') : null;
  if (!basic) return;
  var root = basic;
  for (var k = 0; k < 5; k++) {
    if (!root.GetParent || !root.GetParent()) break;
    root = root.GetParent();
    var rid = (root.id || '').toLowerCase();
    if (rid.indexOf('shop') !== -1 && rid.indexOf('container') === -1) break;
  }
  var skip = {'BasicItemsContainer':1,'EnchantmentScrollsContainer':1,'LimitedTimeOffersContainer':1,'LifeItem':1,'RerollItem':1};
  var badRe = /(life|reroll|refresh|tome|socket|scroll|enchant|lock|pin|tool|жизн|обнов|свиток|свитк|сокет|ячейк|реролл|книг|фолиант|примочк|закреп)/i;
  var box = null, foundHdr = false;
  var cids = [
    'CraftableItemsContainer','CraftableFromInventory','CraftableContainer','InventoryCraftContainer',
    'CraftableRecipesContainer','CraftableItems','RecipeUpgradesContainer','UpgradeItemsContainer',
    'InventoryUpgradesContainer','AvailableUpgradesContainer','AvailableRecipesContainer',
    'CombineItemsContainer','QuickCraftContainer','QuickUpgradeContainer','OwnedRecipesContainer',
    'ShopCraftableContainer','BottomCraftContainer','CraftableRow','CraftableRecipes','RecipeBar','CraftableBar'
  ];
  for (var ci = 0; ci < cids.length; ci++) {
    var cp = root.FindChildTraverse ? root.FindChildTraverse(cids[ci]) : null;
    if (cp && cp.visible !== false) { box = cp; break; }
  }
  if (!box) {
    var hdrRe = /(CRAFTABLE|FROM INVENTORY|READY TO CRAFT|CAN BE CRAFTED|AVAILABLE RECIPE|AVAILABLE UPGRADE|МОЖНО СОБРАТ|МОЖНО СКРАФТ|МОЖНО СОЗДАТ|МОЖНО УЛУЧШ|ИЗ ИНВЕНТАР|ИЗ ПРЕДМЕТОВ|ДОСТУПНЫЕ РЕЦЕПТ|ДОСТУПНЫЕ УЛУЧШ|ДОСТУПНО ДЛЯ СБОРК|ГОТОВО К СБОРК|СОБРАТЬ ИЗ|СБОРКА ИЗ|КРАФТ ИЗ|РЕЦЕПТЫ ИЗ)/i;
    var findHdr = function(p, d) {
      if (!p || box || d > 8 || p.visible === false || skip[p.id || '']) return;
      if (p.paneltype === 'Label' && p.text) {
        if (hdrRe.test(String(p.text))) {
          box = p.GetParent ? p.GetParent() : null;
          foundHdr = true;
          return;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) findHdr(p.GetChild(i), d + 1);
    };
    findHdr(root, 0);
  }
  if (!box) return;
  var scale = Math.max(1.0, (hud.actuallayoutwidth || 1920) / 1920);
  var maxW = Math.max(460, 420 * scale);
  var maxH = Math.max(150, 140 * scale);
  var wantName = '%s';
  var wantPrice = %d;
  var wantIdx = %d;
  var btns = [];
  var walk = function(p, d) {
    if (!p || d > 5 || p.visible === false) return;
    var pid = p.id || '';
    if (skip[pid] || badRe.test(pid)) return;
    var w = p.actuallayoutwidth || 0, h = p.actuallayoutheight || 0;
    var pp = p.GetPositionWithinWindow ? p.GetPositionWithinWindow() : {x:0,y:0};
    if (w >= 55 && w <= maxW && h >= 22 && h <= maxH) {
      var hasImg = false, bad = false, iname = '', pnum = -1;
      var scan = function(q, qd) {
        if (!q || bad || qd > 4 || q.visible === false) return;
        if (skip[q.id || ''] || badRe.test(q.id || '')) { bad = true; return; }
        if (q.paneltype === 'DOTAItemImage') { hasImg = true; if (q.itemname) iname = String(q.itemname); }
        else if (q.paneltype === 'Label' && q.text) {
          if (badRe.test(String(q.text))) { bad = true; return; }
          var dig = String(q.text).replace(/[^\d]/g, '');
          if ((dig.length >= 2 && dig.length <= 5) || dig === '0') pnum = parseInt(dig, 10);
        }
        var cn = q.GetChildCount ? q.GetChildCount() : 0;
        for (var j = 0; j < cn; j++) scan(q.GetChild(j), qd + 1);
      };
      scan(p, 0);
      if (!bad && hasImg && pnum >= 0) {
        btns.push({p: p, x: pp.x, name: iname, price: pnum});
        return;
      }
    }
    var n = p.GetChildCount ? p.GetChildCount() : 0;
    for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
  };
  walk(box, 0);
  if (btns.length === 0 && foundHdr && box !== root && box.GetParent) {
    var gp = box.GetParent();
    if (gp && gp !== root && !skip[gp.id || '']) {
      var rh = root.actuallayoutheight || 1080;
      if ((gp.actuallayoutheight || 0) <= rh * 0.55) walk(gp, 0);
    }
  }
  btns.sort(function(a, b) { return a.x - b.x; });
  var pick = null;
  for (var i = 0; i < btns.length; i++) {
    if (wantName && btns[i].name && btns[i].name === wantName) { pick = btns[i].p; break; }
  }
  if (!pick && wantPrice > 0) {
    for (var i = 0; i < btns.length; i++) {
      if (btns[i].price === wantPrice && (!wantName || !btns[i].name)) { pick = btns[i].p; break; }
    }
  }
  if (pick && wantIdx >= -1) $.DispatchEvent('Activated', pick, 'mouse');
} catch (e) {} })();
]], safe_name, math.floor(price or 0), math.floor(craft_idx or 0))
	local ok = B.js_run(js, hud)
	return ok == true
end

function B.buy_row_by_root_js(slot_idx, row_idx, vis_idx)
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not (hud and hud:IsValid()) then return false end
	local js = string.format(
		"try{var hud=$.GetContextPanel();var c=hud&&hud.FindChildTraverse?hud.FindChildTraverse('BasicItemsContainer'):null;if(c){var card=c.GetChild(%d);var rows=card&&card.FindChildTraverse?card.FindChildTraverse('ItemComponentContainer'):null;if(rows){var row=rows.GetChild(%d);if(!row||row.visible===false){var vi=0;var n=rows.GetChildCount();for(var i=0;i<n;i++){var r=rows.GetChild(i);if(r&&r.visible!==false){if(vi===%d){row=r;break;}vi++;}}}if(row&&row.visible!==false){var btn=null;var walk=function(p,d){if(!p||d>4||btn||p.visible===false)return;var pt=p.paneltype||'';if((pt==='Button'||pt==='TextButton')&&p.enabled!==false&&(!p.BHasClass||!p.BHasClass('Disabled'))){btn=p;return;}var m=p.GetChildCount?p.GetChildCount():0;for(var j=0;j<m;j++)walk(p.GetChild(j),d+1);};walk(row,0);$.DispatchEvent('Activated',btn||row,'mouse');}}}}catch(e){}",
		math.floor(slot_idx or 0), math.floor(row_idx or 0), math.floor(vis_idx or 0)
	)
	local ok = B.js_run(js, hud)
	return ok == true
end

-- Off: TOGGLE_PIN_JS takes $.GetContextPanel() for the pin, but that is the root of the panel's layout,
-- not the panel (see send_purchase), so the click went to whatever pin came first in the shop.

function B.toggle_pin_panel(_panel)
	return false
end

-- A click on a cell of the socket window (InventoryAugmentGrid > InventoryGrid > row > cell), or on one
-- of its sockets, found from the top of the panel tree by row and column: a lookup that doesn't depend
-- on the context RunScript gives the JS.
---@param row integer
---@param col integer
---@param socket integer|nil
---@return boolean
function B.click_grid_cell(row, col, socket)
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not hud then return false end
	local pick_socket = socket and string.format(
		"var socks = cell.FindChildTraverse('CellSockets'); var s = socks ? socks.GetChild(%d) : null; if (!s) return; target = s;",
		math.floor(socket)) or ""
	local js = string.format([[
(function () {
  try {
    var root = $.GetContextPanel();
    while (root.GetParent && root.GetParent()) root = root.GetParent();
    var grid = root.FindChildTraverse('InventoryAugmentGrid');
    var rows = grid ? grid.FindChildTraverse('InventoryGrid') : null;
    var line = rows ? rows.GetChild(%d) : null;
    var cell = line ? line.GetChild(%d) : null;
    if (!cell) return;
    var target = cell;
    %s
    var n = target.GetChildCount ? target.GetChildCount() : 0;
    for (var i = 0; i < n; i++) {
      var ch = target.GetChild(i);
      if (ch && ch.visible !== false && (ch.paneltype === 'Button' || ch.paneltype === 'TextButton')) { target = ch; break; }
    }
    $.DispatchEvent('Activated', target, 'mouse');
  } catch (e) {}
})();
]], math.floor(row), math.floor(col), pick_socket)
	return B.js_run(js, hud) == true
end

-- Count owned parts on a card, separating real bought components from the free default starting item_boots.
function B.card_part_counts(offer)
	local owned_all, owned_real, missing_n, non_rec_miss = 0, 0, 0, 0
	for _, pt in ipairs(offer.parts or {}) do
		if pt.owned then
			owned_all = owned_all + 1
			if pt.item ~= "item_boots" then
				owned_real = owned_real + 1
			end
		else
			missing_n = missing_n + 1
			if not pt.recipe then non_rec_miss = non_rec_miss + 1 end
		end
	end
	return owned_all, owned_real, missing_n, non_rec_miss
end

-- Auto-pin/unpin needed build cards (partially crafted, core targets, direct upgrade steps) and strong augments
-- Direct Valve server net-event for toggling shop card pin/lock (verified via dc_action_dumper):
-- CClientMsg_CustomGameEvent (280) "dark_carnival_lock_item" { item_index = <0-based slot> }
function B.send_lock_item(slot_idx, item_name, want_lock)
	if slot_idx == nil then return false end
	local idx = math.floor(slot_idx)
	if idx < 0 then return false end
	B.locked_slots = B.locked_slots or {}
	local ok = pcall(net.send, "dark_carnival_lock_item", {{"item_index", idx}})
	if not ok then return false end
	if want_lock then
		B.locked_slots[idx] = item_name or true
	else
		B.locked_slots[idx] = nil
	end
	return true
end

-- Score every shop card to choose up to 2 best unaffordable wanted cards (plus any actively started crafts!)
-- Works at ANY gold level (even 249g!) while respecting the max-items cap (default 7) and capping to top 2 pins.
function B.manage_pins(money)
	if not (ui.auto_pin and ui.auto_pin:Get()) then return false end
	local t = os.clock()
	if t < (buyer.pin_next or 0) then return false end
	buyer.pin_tries = buyer.pin_tries or {}
	buyer.crafted_items = buyer.crafted_items or {}
	local save_it = shop.save_target and shop.save_target.kind ~= "craft" and shop.save_target.item or nil
	local counts = shop.counts or {}
	local v = shop.view
	local st = shop.state

	-- Score every shop card to choose up to 2 best unaffordable wanted cards (plus any actively started crafts!)
	local want_map, cands = {}, {}
	for _, o in ipairs(shop.offers or {}) do
		if o.item and o.slot ~= nil then
			local owned_all, owned_real, missing_n = B.card_part_counts(o)
			local eff_owned = math.max(owned_all, B.effective_owned_parts(o, counts))
			local already_have = B.count_owned(o.item) > 0
			local is_banned = B.NEVER_BUY[o.item] == true
			local is_curse_noncore = (o.aug_fit == "curse") and not o.is_core
			local c_parent, _, c_depth, c_boot_p = B.core_part_of(o.item, v, counts)
			local c_pair = B.owned_pair_upgrade(o.item, counts, v)
			local is_guided_boot = o.is_boots_upgrade and (o.is_core or c_boot_p or (o.mult or 0) >= 1.0)
			local started_craft = owned_real > 0 or buyer.crafted_items[o.item] == true
			local cap_ok = B.cap_allows(o.item, eff_owned, st, o.is_core, o.cost, c_pair ~= nil, o.pinned)
			-- Preserve an already-pinned wanted card even once affordable (don't unpin it right before buying it!)
			if (not already_have) and (not is_banned) and (not is_curse_noncore)
				and (started_craft or cap_ok) and ((o.cost or 0) > money or o.pinned) then
				local gain_ok = started_craft or (o.gain == nil) or (o.gain > 0)
				local is_good_part = c_parent ~= nil and c_depth == 1 and (o.mult or 0) >= 0.90 and not B.is_raw_component(o.item)
				local is_good_upg = (o.is_upgrade and owned_real > 0 and (o.mult or 0) >= 0.85) or is_guided_boot
				local is_wanted = started_craft
					or (gain_ok and (
						(save_it ~= nil and o.item == save_it)
						or (o.is_core and (o.mult or 0) >= 0.88)
						or (c_pair ~= nil and (o.mult or 0) >= 0.85)
						or is_good_part
						or is_good_upg
						or (o.pinned and (o.mult or 0) >= 0.84)
					))
				if is_wanted then
					local pri = (started_craft and 5000 or 0)
						+ (o.is_core and 2200 or 0)
						+ (c_pair and 1800 or 0)
						+ (is_good_upg and 1400 or 0)
						+ (is_guided_boot and 1200 or 0)
						+ (is_good_part and 950 or 0)
						+ ((save_it and o.item == save_it) and 1100 or 0)
						+ ((o.mult or 0) * 500)
					cands[#cands + 1] = {o = o, pri = pri, force = started_craft}
				end
			end
		end
	end
	table.sort(cands, function(a, b) return a.pri > b.pri end)
	-- Hard cap at 2 pinned shop cards (leave at least 1 of 3 slots rotating every backstage so Aghanim's/Octarine/T3 boots can roll!).
	local max_pins = 2
	local kept_pins = 0
	for _, c in ipairs(cands) do
		if kept_pins < max_pins then
			want_map[c.o] = true
			kept_pins = kept_pins + 1
		end
	end
	local pinned_now = 0
	for _, o in ipairs(shop.offers or {}) do
		if o.pinned then pinned_now = pinned_now + 1 end
	end

	for _, o in ipairs(shop.offers or {}) do
		if o.item and o.slot ~= nil then
			local owned_all, owned_real, missing_n = B.card_part_counts(o)
			local eff_owned = math.max(owned_all, B.effective_owned_parts(o, counts))
			local already_have = B.count_owned(o.item) > 0
			local is_banned = B.NEVER_BUY[o.item] == true
			local is_curse_noncore = (o.aug_fit == "curse") and not o.is_core
			local started_craft = owned_real > 0 or buyer.crafted_items[o.item] == true
			local c_pair = B.owned_pair_upgrade(o.item, counts, v)
			local cap_ok = B.cap_allows(o.item, eff_owned, st, o.is_core, o.cost, c_pair ~= nil, o.pinned)
			local want_pin = want_map[o] == true
			local want_unpin = o.pinned and (already_have or is_banned or is_curse_noncore
				or (not cap_ok and not started_craft)
				or ((not want_pin) and pinned_now > max_pins)
				or ((not want_pin) and (o.mult or 0) < 0.82 and not started_craft))
			if modern and not already_have and not is_banned and not is_curse_noncore
				and (missing_n == 0 or started_craft) then want_unpin = false end
			local pk = string.format("slot:%d:%s:%s", math.floor(o.slot), o.item, want_pin and "1" or "0")
			if (want_pin and not o.pinned) or want_unpin then
				-- dark_carnival_lock_item is a SERVER TOGGLE: send strictly ONCE per (slot, item, state) so we never unpin ourselves!
				local tries = buyer.pin_tries[pk] or 0
				if tries < 1 then
					buyer.pin_tries[pk] = 1
					-- Clear opposite-state guard in case we later want to unpin this same card after buying it
					local opp = string.format("slot:%d:%s:%s", math.floor(o.slot), o.item, want_pin and "0" or "1")
					buyer.pin_tries[opp] = nil
					if B.send_lock_item(o.slot, o.item, want_pin) then
						o.pinned = want_pin
						shop.next = 0
						buyer.pin_next = t + 0.35
						Log.Write(string.format("[Build] %s %s (слот %d, dark_carnival_lock_item)",
							want_pin and "Закрепили" or "Открепили",
							(o.item or "?"):gsub("^item_", ""), math.floor(o.slot + 1)))
						return true
					end
				end
			end
		end
	end
	-- Pin AUGMENTS header if a strong (non-curse) scroll is offered and we have empty sockets & lack gold right now
	local sp = shop.specials
	if sp and sp.aug_pin_panel then
		local emp = st and (st.empty_sockets or 0) or 1
		local want_aug_pin, all_weak_or_curse = false, true
		for _, sc in ipairs(sp.scrolls or {}) do
			if not sc.is_curse and sc.price and sc.price > 0 then
				local strong = sc.top_scroll or (sc.aug and (sc.aug.worth or 0) >= sc.price * 1.05)
				if strong and emp > 0 and sc.price > money then
					want_aug_pin = true
					all_weak_or_curse = false
				elseif strong then
					all_weak_or_curse = false
				end
			end
		end
		local apk = "aug:" .. (want_aug_pin and "1" or "0")
		if (want_aug_pin and not sp.aug_pinned) or (sp.aug_pinned and all_weak_or_curse and not want_aug_pin) then
			local tries = buyer.pin_tries[apk] or 0
			-- once per wanted state: it is a toggle, and a second press (sent when the first one's class change
			-- wasn't seen yet) undid the first
			if tries < 1 then
				buyer.pin_tries[apk] = tries + 1
				if B.toggle_pin_panel(sp.aug_pin_panel) then
					shop.next = 0
					buyer.pin_next = t + 0.45
					Log.Write(string.format("[Build] %s слот примочек", want_aug_pin and "Закреплён" or "Откреплён"))
					return true
				end
			end
		end
	end
	return false
end

-- Recursive / step-by-step partial crafting:
-- Respects the max-items cap (default 7) and saves gold when a "CRAFTABLE FROM INVENTORY" recipe is ready!
function B.pick_partial_craft(money)
	local free_tot = B.free_total_slots()
	if free_tot <= 0 then return nil, nil end
	local cap = B.max_items_cap()
	local cur_cap = B.owned_cap_count(shop.state)
	-- Never nibble on small parts like Fluffy Hat (250g) if a ready "CRAFTABLE FROM INVENTORY" recipe is waiting for gold!
	-- (a craft that failed in this visit no longer blocks this: from the v2.4 script by another author)
	local crafts = shop.specials and shop.specials.crafts or {}
	if #crafts > 0 and not buyer.craft_disabled then
		for _, cr in ipairs(crafts) do
			if cr.cost and cr.cost > 0 and (cur_cap >= cap - 1 or money < cr.cost + 1200) then
				return nil, nil
			end
		end
	end
	local lam = shop.lambda or 0.90
	local st_item = shop.save_target and shop.save_target.kind ~= "craft" and shop.save_target.item or nil
	local st_cost = shop.save_target and shop.save_target.cost or 0
	local protect_save = st_item ~= nil and st_cost > 0 and money >= st_cost * 0.50
		and (shop.save_target.is_core == true or B.plan_index(st_item) ~= nil)
	local best_offer, best_part, best_score
	for _, o in ipairs(shop.offers or {}) do
		local k = (o.item or "?") .. ":" .. tostring(o.slot or 0)
		if o.parts and #o.parts >= 2 and o.slot ~= nil and not buyer.skip[k] and B.count_owned(o.item) == 0 then
			local owned_n, owned_real, _, non_rec_miss = B.card_part_counts(o)
			local is_curse_noncore = (o.aug_fit == "curse") and not o.is_core
			local is_save_card = st_item ~= nil and o.item == st_item
			-- Don't blow saved gold on an unrelated non-core partial craft (e.g. Specialist's Array when saving 1868/3340 for Soul Booster!)
			if protect_save and not is_save_card and owned_real == 0 and not o.is_core then
				-- skip
			else
			-- Fixed 6-item cap: at 6+ items ONLY partial-craft cards that DIRECTLY upgrade an item we ALREADY own!
			-- At < 6 items (including filling the 6th slot 5->6), allow crafting core/save cards normally.
			local allowed_by_cap = (cur_cap < cap)
				or (owned_real > 0)
				or (o.is_boots_upgrade and owned_n > 0)
			local worth_craft = allowed_by_cap and (not is_curse_noncore) and (
				(owned_real > 0 and (o.mult or 0) >= 0.82)
				or (cur_cap < cap and o.is_core)
				or (cur_cap < cap - 1 and (o.mult or 0) >= 1.15 and (o.gain or 0) > lam * (o.cost or 0) * 0.95)
				or (cur_cap < cap and is_save_card)
			)
			local need_all = math.max(o.cost or 0, o.parts_sum or 0)
			if worth_craft and non_rec_miss > 0 and need_all > money then
				-- Keep >= 2 free backpack craft buffer slots when starting a fresh card; >= 1 when finishing an upgrade
				local slot_ok = (non_rec_miss == 1 and owned_n > 0) or (free_tot >= 2)
				if slot_ok then
					-- the part bought a moment ago is left out until its row shows as owned (1.8 s at most)
					local wait = buyer.partial_wait
					local just_bought = (wait and wait.key == k and os.clock() < wait.until_t) and wait.idx or nil
					local pt = B.next_unowned_part(o, just_bought, money)
					if pt and not pt.recipe and (pt.price or 0) > 0 and (pt.price or 0) <= money then
						local pk = k .. ":p" .. tostring(pt.index)
						if not buyer.skip[pk] then
							local sc = (is_save_card and 2600 or 0)
								+ (o.is_core and 2000 or 0)
								+ (o.pinned and 1200 or 0)
								+ owned_real * 1100 + owned_n * 400
								+ (o.mult or 0) * 800
								+ B.part_priority(pt) * 0.15
								- (need_all - money) * 0.10
							if not best_score or sc > best_score then
								best_offer, best_part, best_score = o, pt, sc
							end
						end
					end
				end
			end
			end
		end
	end
	return best_offer, best_part
end

-- At 6/6 with a lot of gold and nothing to buy: one weak item sold to make room for a strong card on offer
-- (from the v2.4.2/2.4.3 script by another author; selling exists in the mode, the user says - 2026-12-09).
-- The card: 3800 gold and more, multiplier 1.05+, affordable now, all its parts buyable, not a second pair of
-- boots, not cursed, fitting once one slot is free. The item sold: not boots, not a part of that card, under
-- 2400 gold, at most one filled socket; a part of the wrong boots first, then an empty raw component or junk
-- (1500 and less), then (very rich) one with a socket or any cheap empty one. The card is pinned first, so a
-- reroll can't take it while the sale goes through. At most twice a visit, 3 s apart; whether the card was
-- then bought is logged.
function B.try_swap_weak_slot(money, final_s, t)
	if not (ui.sell_weak and ui.sell_weak:Get()) then return false end
	if (money or 0) < (final_s and 4500 or 6500) then return false end
	if (buyer.swaps or 0) >= 2 or t < (buyer.next_swap_t or 0) then return false end
	local st = shop.state
	if not st or B.owned_cap_count(st) < B.max_items_cap() then return false end
	-- (a ready recipe to build from the inventory frees a slot by itself)
	for _, cr in ipairs((shop.specials and shop.specials.crafts) or {}) do
		local ck = (cr.item or cr.kind or "?") .. ":" .. tostring(cr.slot or cr.index or 0)
		if not buyer.skip[ck] and cr.cost and cr.cost >= 0 and money >= cr.cost and not buyer.craft_disabled then return false end
	end
	local hero = Heroes.GetLocal()
	local player = Players.GetLocal()
	if not (hero and player and Entity.IsAlive(hero)) then return false end
	local best_card, best_cs = nil, -math.huge
	local free_now = B.free_total_slots()
	for _, o in ipairs(shop.offers or {}) do
		local k = (o.item or "?") .. ":" .. tostring(o.slot or 0)
		if o.item and o.parts and o.slot ~= nil and not buyer.skip[k] and not B.NEVER_BUY[o.item]
			and not B.EARLY_JUNK[o.item] and not B.REMOVED_742[o.item] and B.count_owned(o.item) == 0 then
			local od = ITEM_DATA[o.item]
			local dup_boot = od and od.boots == true and B.owned_boot_branch(shop.counts) ~= nil
			local need_g = math.max(o.cost or 0, o.parts_sum or 0)
			local full_c = B.item_cost(o.item, need_g)
			local curse_bad = o.aug_fit == "curse" and not o.is_core
			if not dup_boot and not curse_bad and full_c >= 3800 and need_g > 0 and money >= need_g
				and (o.mult or 0) >= 1.05 and B.all_parts_buyable(o) then
				local _, _, _, non_rec_miss = B.card_part_counts(o)
				if free_now + 1 >= math.max(1, non_rec_miss or 1) then
					local sc = full_c * (o.mult or 0) + (o.is_core and 1800 or 0)
					if sc > best_cs then best_card, best_cs = o, sc end
				end
			end
		end
	end
	if not best_card then return false end
	local new_c = B.item_cost(best_card.item, best_card.cost or 0)
	-- filled sockets per slot: a well-socketed item is never thrown away
	local filled_by_slot = {}
	local gview = B.read_grid and B.read_grid(true) or nil
	for _, cell in ipairs((gview and gview.cells) or {}) do
		if cell.slot ~= nil then
			local f = 0
			for _, sock in ipairs(cell.sockets or {}) do
				if not sock.empty then f = f + 1 end
			end
			filled_by_slot[cell.slot] = f
		end
	end
	local boot_br = B.owned_boot_branch(shop.counts)
	local victim, victim_nm, victim_c, victim_pri = nil, nil, 0, -math.huge
	for slot = 0, 8 do
		local it = NPC.GetItemByIndex(hero, slot)
		local nm = it and Ability.GetName(it)
		if nm and B.is_cap_item(nm, it) then
			local d = ITEM_DATA[nm]
			local ok_c, ic = pcall(Item.GetCost, it)
			local oc = B.item_cost(nm, (ok_c and tonumber(ic)) or 1500)
			local filled = filled_by_slot[slot] or 0
			if not (d and d.boots) and not B.is_part_of(nm, best_card.item, 1) and oc < 2400 and filled <= 1 then
				local raw_or_junk = B.is_raw_component(nm) or B.EARLY_JUNK[nm] == true
				local pri
				if B.is_wrong_boot_sibling(nm, boot_br) and new_c >= 3800 then
					pri = 5000 - filled * 800 - oc
				elseif raw_or_junk and oc <= 1500 and filled == 0 then
					pri = 4200 - oc
				elseif raw_or_junk and oc <= 1400 and filled == 1 and money >= 9000 and new_c >= oc + 3000 then
					pri = 3000 - oc
				elseif filled == 0 and oc <= 1950 and (best_card.mult or 0) >= 1.15 and new_c >= 4400
					and ((final_s and money >= 7500) or money >= 11000) then
					pri = 2200 - oc
				end
				if pri and pri > victim_pri then victim, victim_nm, victim_c, victim_pri = it, nm, oc, pri end
			end
		end
	end
	if not victim then return false end
	if ui.auto_pin and ui.auto_pin:Get() and not best_card.pinned and best_card.slot ~= nil then
		pcall(B.send_lock_item, best_card.slot, best_card.item, true)
		best_card.pinned = true
	end
	local ok_sell = pcall(Player.PrepareUnitOrders, player, Enum.UnitOrder.DOTA_UNIT_ORDER_SELL_ITEM, nil, Vector(0, 0, 0), victim,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, false, true, "dc_build")
	if not ok_sell then return false end
	buyer.swaps, buyer.next_swap_t = (buyer.swaps or 0) + 1, t + 3.0
	buyer.skip[(best_card.item or "?") .. ":" .. tostring(best_card.slot or 0)] = nil
	buyer.plan_logged = false
	buyer.swap_for = {item = best_card.item, at = t, sold = victim_nm}
	Log.Write(string.format("[Build] Замена слабого слота: продаём %s (%dg) ради %s (%dg, золото %d)",
		tostring(victim_nm):gsub("^item_", ""), math.floor(victim_c), best_card.item:gsub("^item_", ""), math.floor(new_c), math.floor(money)))
	return true
end

-- whether the card a sale made room for was then bought (said once, 20 s on at the latest)
function B.check_swap(t)
	local sw = buyer.swap_for
	if not sw then return end
	if B.count_owned(sw.item) > 0 then
		Log.Write(string.format("[Build] Замена слабого слота: %s куплен", sw.item:gsub("^item_", "")))
		buyer.swap_for = nil
	elseif t - sw.at > 20 then
		Log.Write(string.format("[Build] Замена слабого слота: %s продан, а %s так и не куплен", tostring(sw.sold):gsub("^item_", ""),
			sw.item:gsub("^item_", "")))
		buyer.swap_for = nil
	end
end

function B.can_reroll(money, life, want_max_life)
	if not (ui.auto_reroll and ui.auto_reroll:Get()) then return false, nil end
	if buyer.reroll_blocked then return false, nil end
	local final_s = B.is_final_shop()
	local counts = shop.counts or {}
	-- NEVER reroll past an affordable, buyable pinned card (prevents rolling around the 6th pinned item!)
	for _, o in ipairs(shop.offers or {}) do
		if o.pinned and o.item and o.parts and o.slot ~= nil and not B.NEVER_BUY[o.item] then
			local k = (o.item or "?") .. ":" .. tostring(o.slot or 0)
			if not buyer.skip[k] and B.count_owned(o.item) == 0 then
				local need_g = math.max(o.cost or 0, o.parts_sum or 0)
				local owned_all = math.max(B.card_part_counts(o), B.effective_owned_parts(o, counts))
				local has_pair = B.owned_pair_upgrade(o.item, counts, shop.view) ~= nil
				if need_g > 0 and money >= need_g and (o.mult or 0) >= 0.80
					and B.cap_allows(o.item, owned_all, shop.state, o.is_core, o.cost, has_pair, true)
					and B.all_parts_buyable(o) and B.slots_can_fit(o) then
					return false, nil
				end
			end
		end
	end
	-- Only block reroll for save_target when it is an unpinned card (and never in the final pre-boss shop)
	if not final_s and shop.save_target and shop.save_target.kind ~= "craft" and not shop.save_target.pinned then
		return false, nil
	end
	local sp = shop.specials
	if not (sp and sp.reroll_ready and sp.reroll ~= nil and sp.reroll_panel and sp.reroll_panel:IsValid()) then
		return false, nil
	end
	local cost = sp.reroll
	if cost < 0 or cost > money then return false, nil end
	-- Pinned cards stay through a reroll: with every card pinned only the augments change, with one left only
	-- that one (from the v2.4.2/2.4.3 script by another author; ours rolled a shop of pinned cards as "weak")
	local pinned_offers, unpinned_offers = 0, 0
	for _, o in ipairs(shop.offers or {}) do
		if o.item then
			if o.pinned then pinned_offers = pinned_offers + 1 else unpinned_offers = unpinned_offers + 1 end
		end
	end
	local aug_pinned = sp.aug_pinned == true
	local st0 = shop.state
	local open_sockets = st0 and (st0.empty_sockets or 0) > 0 and not (B.sockets_full_sig and B.sockets_full_sig == B.inv_signature())
	if cost == 0 then
		if (buyer.free_rerolls or 0) >= 6 then return false, nil end
		if unpinned_offers == 0 and (aug_pinned or not open_sockets) then return false, nil end
		return true, 0
	end
	if unpinned_offers == 0 then
		if not (open_sockets and not aug_pinned and money >= (final_s and 1800 or 3200)) then return false, nil end
	elseif pinned_offers >= 2 and unpinned_offers <= 1 then
		local hunting = B.build_phase(st0, shop.view) == "affixes" and open_sockets and not aug_pinned and money >= 2600
		local rich = (final_s and money >= 2600) or (money >= 5500 and money - cost >= 3200)
		if not hunting and not rich then return false, nil end
	end
	-- NEVER waste paid reroll gold while a ready "CRAFTABLE FROM INVENTORY" recipe is waiting to be combined!
	if not final_s then
		for _, cr in ipairs(sp.crafts or {}) do
			if cr.cost and cr.cost > 0 and money < cr.cost + 900 then
				return false, nil
			end
		end
		-- If we have a pinned save_target, don't spend paid reroll gold when close to affording it
		if shop.save_target and shop.save_target.cost and (shop.save_target.cost - money) <= 850 then
			return false, nil
		end
		-- Only protect gold for a LAST missing life (filled <= 1) when actually close to affording it!
		-- Never freeze rerolls when we already have 2+ lives.
		local last_life = life and (life.filled or 0) <= 1
		if last_life and life.price and money < life.price
			and money >= life.price * 0.72 and (life.price - money) <= 1100 then
			return false, nil
		end
	end
	-- Phase-aware paid reroll thresholds at the fixed 6-item cap:
	--   * final shop (round >= 13 before Cogliacci): roll freely up to 6x so leftover gold gets spent!
	--   * "affixes" (all 6 maxed + empty sockets): roll cheaply from 1600g to hunt good affixes/scrolls!
	--   * "upgrade" (6 items, upgrades left): roll from 2400g to hunt needed item upgrades/recipes.
	local st = shop.state
	local cap_n = B.owned_cap_count(st)
	local phase = B.build_phase(st, shop.view)
	local paid = buyer.rerolls or 0
	local has_open_sockets = st and (st.empty_sockets or 0) > 0 and not (B.sockets_full_sig and B.sockets_full_sig == B.inv_signature())
	if final_s then
		-- (more and dearer rerolls on 6000 and more: the gold left after the final shop is worth nothing)
		local max_f, max_fc = money >= 6000 and 12 or 6, money >= 6000 and 2000 or 1200
		if money >= 1200 and paid < max_f and cost <= math.min(max_fc, money * 0.24) and (money - cost) >= 700 then
			return true, cost
		end
		return false, nil
	end
	if phase == "affixes" and has_open_sockets then
		if money >= 1600 and paid < (money >= 9000 and 8 or 4) and cost <= math.min(money >= 9000 and 900 or 500, money * 0.16)
			and (money - cost) >= 900 then
			return true, cost
		end
		if money < 2400 then return false, nil end
	elseif cap_n >= B.max_items_cap() and money < 2400 then
		return false, nil
	end
	if st and (st.free or 0) <= 0 and (st.bp_free or 0) <= 0 and phase ~= "affixes" and money < 4200 then
		return false, nil
	end
	-- Detect completely weak / off-build / cursed shop (worth an affordable early reroll!)
	local all_weak = unpinned_offers >= 2
	for _, o in ipairs(shop.offers or {}) do
		if not o.pinned and (o.is_core or (o.mult or 0) >= 0.96) and o.aug_fit ~= "curse" then
			all_weak = false
			break
		end
	end
	if money >= 18000 then
		if paid < 12 and cost <= math.min(2400, money * 0.12) and (money - cost) >= 6500 then return true, cost end
	elseif money >= 11000 then
		if paid < 8 and cost <= math.min(1600, money * 0.14) and (money - cost) >= 4800 then return true, cost end
	elseif money >= 7000 then
		if paid < 6 and cost <= math.min(1200, money * 0.16) and (money - cost) >= 3400 then return true, cost end
	elseif money >= 4500 then
		if paid < 4 and cost <= math.min(800, money * 0.14) and (money - cost) >= 2600 then return true, cost end
	elseif money >= 2800 then
		if paid < 3 and cost <= math.min(500, money * 0.13) and (money - cost) >= 1700 then return true, cost end
	elseif money >= 1400 and unpinned_offers >= 2 and (all_weak or (st and (st.real_items or 0) <= 2)) then
		local max_p = all_weak and 2 or 1
		if paid < max_p and cost <= math.min(220, money * 0.12) and (money - cost) >= 1000 then return true, cost end
	end
	return false, nil
end

function B.trigger_reroll(way)
	local panel = shop.specials and shop.specials.reroll_panel
	if not (panel and panel:IsValid()) then
		panel = Panorama.GetPanelByName("DotaHud", false)
	end
	if not (panel and panel:IsValid()) then return false end
	local js = (way == 2) and B.REROLL_JS_2 or B.REROLL_JS_1
	local ok = B.js_run(js, panel)
	return ok == true
end

-- 2) Close the InventoryAugmentGrid prompt ("Choose a socket to apply this augment to") after placing an augment
B.CLOSE_GRID_JS = [[
try {
  var grid = $.GetContextPanel();
  if (grid && grid.IsValid && grid.IsValid()) {
    var closed = false;
    var ids = ['CloseButton', 'CancelButton', 'ExitButton', 'DismissButton', 'Close'];
    for (var i = 0; i < ids.length; i++) {
      var b = grid.FindChildTraverse ? grid.FindChildTraverse(ids[i]) : null;
      if (b && b.IsValid && b.IsValid() && b.visible !== false && b.enabled !== false) {
        $.DispatchEvent('Activated', b, 'mouse');
        closed = true;
        break;
      }
    }
    if (!closed) {
      var gp = grid.GetParent ? grid.GetParent() : null;
      var searchRoot = gp || grid;
      var gr = grid.GetPositionWithinWindow ? grid.GetPositionWithinWindow() : {x: 0, y: 0};
      var gw = grid.actuallayoutwidth || 0;
      var bestBtn = null, bestScore = -1e9;
      var walk = function(p, d) {
        if (!p || d > 4 || p.visible === false) return;
        var pid = (p.id || '').toLowerCase();
        var pt = p.paneltype || '';
        if (pid === 'inventorygrid') return;
        if ((pt === 'Button' || pt === 'TextButton') || pid.indexOf('close') !== -1 || pid.indexOf('cancel') !== -1) {
          var pw = p.actuallayoutwidth || 0, ph = p.actuallayoutheight || 0;
          if (pw >= 16 && pw <= 88 && ph >= 16 && ph <= 88 && p.enabled !== false) {
            var pos = p.GetPositionWithinWindow ? p.GetPositionWithinWindow() : {x: 0, y: 0};
            var isClose = (pid.indexOf('close') !== -1 || pid.indexOf('cancel') !== -1) ? 5000 : 0;
            var sc = isClose + (pos.x - gr.x) - (pos.y - gr.y) * 2;
            if (isClose > 0 || (gw > 200 && pos.x >= gr.x + gw * 0.72 && pos.y <= gr.y + 120)) {
              if (sc > bestScore) { bestScore = sc; bestBtn = p; }
            }
          }
        }
        var n = p.GetChildCount ? p.GetChildCount() : 0;
        for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
      };
      walk(grid, 0);
      if (!bestBtn && searchRoot !== grid) walk(searchRoot, 0);
      if (bestBtn) {
        $.DispatchEvent('Activated', bestBtn, 'mouse');
        closed = true;
      }
    }
    if (!closed) {
      try { $.DispatchEvent('Cancel', grid); } catch (e2) {}
      try { $.DispatchEvent('UIPopupButtonClicked', grid); } catch (e3) {}
    }
  }
} catch (e) {}
]]

B.HIDE_GRID_JS = [[
try {
  var grid = $.GetContextPanel();
  if (grid && grid.IsValid && grid.IsValid() && grid.BHasClass && grid.BHasClass('ShowGrid')) {
    grid.RemoveClass('ShowGrid');
  }
} catch (e) {}
]]

-- "Replace Augment?" (DarkCarnival_ReplaceAugment_Title, the mode's localization) comes up when a gear
-- that already holds an augment is clicked; "yes" destroys that augment. Whatever led there, the answer
-- is "no": the button whose label says so, found from the popup's title. Run only while the socket window
-- or the shop is open. [unclear: the popup's layout isn't in the game files we read; found by its text]
B.REPLACE_NO_JS = [[
(function () {
  try {
    var root = $.GetContextPanel();
    while (root.GetParent && root.GetParent()) root = root.GetParent();
    var title = $.Localize('#DarkCarnival_ReplaceAugment_Title');
    var label = null;
    var walk = function (p, d) {
      if (!p || label || d > 60 || p.visible === false) return;
      if (p.paneltype === 'Label' && p.text === title) { label = p; return; }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
    };
    walk(root, 0);
    if (!label) return;
    var no = [$.Localize('#DOTA_No'), 'Нет', 'НЕТ', 'No', 'NO', $.Localize('#DOTA_Cancel')];
    var box = label;
    for (var up = 0; up < 8 && box; up++) {
      var found = null;
      var seek = function (p, d) {
        if (!p || found || d > 8) return;
        if (p.paneltype === 'Button' || p.paneltype === 'TextButton') {
          var txt = p.text || '';
          var n2 = p.GetChildCount ? p.GetChildCount() : 0;
          for (var j = 0; j < n2 && !txt; j++) { var c = p.GetChild(j); if (c && c.text) txt = c.text; }
          for (var k = 0; k < no.length; k++) if (no[k] && txt.toLowerCase() === String(no[k]).toLowerCase()) { found = p; return; }
        }
        var n = p.GetChildCount ? p.GetChildCount() : 0;
        for (var i = 0; i < n; i++) seek(p.GetChild(i), d + 1);
      };
      seek(box, 0);
      if (found) { $.DispatchEvent('Activated', found, 'mouse'); root.SetAttributeString('dc_replace_no', String(Date.now())); return; }
      box = box.GetParent ? box.GetParent() : null;
    }
  } catch (e) {}
})();
]]

-- Only while the socket window is open (the popup comes from a click on a gear there), once a second. Run
-- while the shop was open too, twice a second, it walked the whole interface each time in the game's own
-- script engine, out of the Lua timing's sight: the frames grew longer and longer with the shop open (beat
-- lines 1 s apart, then 4 s; 7 FPS on the user's screen, eighteenth test, 2026-12-09).
function B.tick_replace_popup()
	local t = os.clock()
	if t < (B.replace_next or 0) then return end
	B.replace_next = t + 1.0
	if not grid_open() then return end
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not hud then return end
	B.js_run(B.REPLACE_NO_JS, hud)
	local ok, mark = pcall(hud.GetAttribute, hud, "dc_replace_no", "")
	if ok and type(mark) == "string" and mark ~= "" and mark ~= B.replace_seen then
		B.replace_seen = mark
		Log.Write("[Build] Окно «Заменить примочку?»: ответ «нет»")
	end
end

function B.schedule_close_grid(t, delay)
	B.close_grid_plan = {at = (t or os.clock()) + (delay or 0.35), tries = 0}
end

function B.close_socket_grid(force_hide)
	local grid = find("InventoryAugmentGrid")
	if not grid then return false end
	local ok_v, val = pcall(grid.IsValid, grid)
	if not (ok_v and val) then return false end
	if not grid_open() then return true end
	B.js_run(B.CLOSE_GRID_JS, grid)
	if force_hide then
		B.js_run(B.HIDE_GRID_JS, grid)
	end
	sockets.next = 0
	return true
end

function B.tick_close_grid()
	local plan = B.close_grid_plan
	if not plan then return end
	local t = os.clock()
	if not grid_open() then
		B.close_grid_plan = nil
		sockets.view = nil
		return
	end
	if t < plan.at then return end
	plan.tries = (plan.tries or 0) + 1
	B.close_socket_grid(plan.tries >= 3)
	if plan.tries >= 4 then
		B.close_grid_plan = nil
	else
		plan.at = t + 0.45
	end
end

-- a bought scroll waits on the socket prompt; dark_carnival_move_affix answers it (slot -1)
local function socket_step()
	local job = buyer.socket
	if not job then return end
	local t = os.clock()
	if t > job.until_t then
		local why = job.why or "it never showed up"
		Log.Write("[Build] Примочка не вставлена: " .. why)
		if why:find("no empty socket", 1, true) then
			B.sockets_full_sig = B.inv_signature()
		end
		if grid_open() then B.schedule_close_grid(t, 0.15) end
		buyer.socket = nil
		return
	end
	if t < (job.next or 0) then return end
	job.next = t + 0.3
	-- The augment the scroll gave us is one that wasn't there before. In co-op a teammate's scroll can land
	-- in the same window, so the one named after the ability on our scroll is taken first; without a
	-- name to go by, the lowest new index (the answer no longer depends on the order `pairs` happens to use).
	local new, new_name
	do
		local want = job.aug and job.aug.ability
		want = want and want:lower():gsub("^item_dark_carnival_", ""):gsub("_dc$", "") or nil
		local named, lowest, lowest_name
		for _, ab in ipairs(Abilities.GetAll()) do
			local name = (Ability.GetName(ab) or ""):lower()
			if name:find("^item_dark_carnival_affix_") then
				local idx = Entity.GetIndex(ab)
				if not job.before[idx] then
					if not lowest or idx < lowest then lowest, lowest_name = idx, name end
					if want and want ~= "" and not named and name:gsub("_dc_", "_"):find(want, 1, true) then named = idx; new_name = name end
				end
			end
		end
		if named then new = named else new, new_name = lowest, lowest_name end
	end
	if not new then
		-- No augment yet. If the gold hasn't gone down either a moment after the order, the purchase itself
		-- didn't go through: back to the buyer's usual "not bought" handling (the next way, then a skip)
		-- instead of sitting out the whole 8 s with the shop held open.
		if buyer.gold and t - (job.sent_at or t) > 1.5 and (gold() or 0) >= buyer.gold then
			if grid_open() then B.schedule_close_grid(t, 0.15) end
			buyer.socket = nil
		end
		return
	end
	local view = read_grid(true)
	if not view then job.why = "no socket grid" return end
	local hero = Heroes.GetLocal()
	local v = B.stats_view()
	local prof = hero_profile(v)
	local aug_hint = job.aug or view.placing
	-- The move names the socket by number, and the game's numbers are not the order the window shows the
	-- gears in: three augments bought one after another in the eighth test (2026-12-09) all went to "socket
	-- 0" of Veil of Discord, which the window showed empty with one of three taken, and each threw out the
	-- augment before it (the count stayed "2 of 3 free" throughout). Only an item with every socket empty is
	-- safe to name a socket in; otherwise the scroll's augment is left to the click on the empty gear itself
	-- (the loose-augment handler below), which the game places where the gear is.
	local best, best_keep
	local seen = {}
	for _, cell in ipairs(view.cells) do
		local item = hero and NPC.GetItemByIndex(hero, cell.slot)
		local free = 0
		for _, sock in ipairs(cell.sockets) do
			if sock.empty then free = free + 1 end
		end
		if item and cell.slot <= 5 and free > 0 and free == #cell.sockets then
			local keep = B.keep_score(Ability.GetName(item), prof, v, aug_hint)
			if not best or keep > best_keep then best, best_keep = {item = item, sock = cell.sockets[1]}, keep end
		end
		if item then seen[#seen + 1] = string.format("%d:%d/%d", math.floor(cell.slot or 0), math.floor(free), #cell.sockets) end
	end
	if not best then
		-- (the click on an empty gear does it, while the window is open)
		job.why = "no item with all its sockets empty (" .. table.concat(seen, " ") .. ")"
		buyer.socket = nil
		B.loose_next = 0
		return
	end
	B.sockets_full_sig = nil
	net.send("dark_carnival_move_affix", {{"affix", new}, {"dest_item", Entity.GetIndex(best.item)},
		{"dest_slot", -1}, {"dest_socket", best.sock.index}})
	Log.Write(string.format("[Build] Вставил примочку %d в %s (сокет %d | %s)",
		math.floor(new), Ability.GetName(best.item), math.floor(best.sock.index), table.concat(seen, " ")))
	if B.seen_affixes then B.seen_affixes[new] = true end
	B.slotted_affixes = B.slotted_affixes or {}
	if B.pending_loose_move == nil then
		-- Not "done" until the server says so: the move goes through the same on_affix_socket_changed check
		-- as the loose augments (B.try_auto_socket_loose). Marked slotted at once, as before, a move the
		-- server turned down left a paid augment out of its socket for the rest of the match.
		local filled = 0
		for _, cell in ipairs(view.cells) do
			for _, sock in ipairs(cell.sockets) do
				if not sock.empty then filled = filled + 1 end
			end
		end
		B.pending_loose_move = {
			affix = new, short = (new_name or ""):gsub("^item_dark_carnival_affix_", ""),
			filled_before = filled, sent_at = t, acked = false, guessed_sock = false,
		}
	else
		B.slotted_affixes[new] = true
	end
	-- Close the InventoryAugmentGrid prompt right after sending move_affix so it doesn't stay stuck open
	B.schedule_close_grid(t, 0.35)
	-- the prompt still shows this augment until it closes: the loose-augment handler mustn't place it again
	B.loose_next = math.max(B.loose_next or 0, t + 1.0)
	buyer.socket = nil
end

-- Auto-socket loose augments obtained outside the shop:
--   * starting augments from the Strange Exchange upgrade tree (starting_augment_1/2/3 -> goes into starting item_boots!)
--   * augments dropped from NPC dialogs, chests, floor pickups
-- Closes InventoryAugmentGrid cleanly once applied or if nothing valid can be placed.
function B.try_auto_socket_loose(sync_only)
	local t = os.clock()
	if t < (B.loose_next or 0) then return end
	local gopen = grid_open()
	local active_ui = gopen or shop_open() or B.pending_loose_move ~= nil or (B.loose_queue and #B.loose_queue > 0)
	-- Only scan Abilities.GetAll() rapidly while the socket grid/shop is open or loose augments are queued;
	-- during big combat waves (hundreds of creeps/abilities), check every 2.0s to prevent FPS spikes.
	B.loose_next = t + (active_ui and 0.30 or 2.0)
	local cur = affix_set()
	local tick_new = {}
	if not B.seen_affixes then
		-- Do NOT silently swallow starting augments that already exist on match start!
		-- Keep seen_affixes populated AND queue any unslotted starting affixes belonging to our hero.
		-- (Note: Entity.GetOwner is always nil on item_dark_carnival_affix_* entities in Dark Carnival.)
		B.seen_affixes = {}
		B.loose_queue = {}
		B.shop_new_affixes = {}
		local hk0 = hero_key():lower()
		local hp0 = hk0 ~= "" and ("item_dark_carnival_affix_" .. hk0 .. "_") or nil
		for _, ab in ipairs(Abilities.GetAll()) do
			local nm = (Ability.GetName(ab) or ""):lower()
			if nm:find("^item_dark_carnival_affix_") then
				local idx = Entity.GetIndex(ab)
				B.seen_affixes[idx] = true
				local is_hero_aff = (not hp0) or (nm:sub(1, #hp0) == hp0)
				local is_gen_aff = nm:find("^item_dark_carnival_affix_item_") ~= nil
					or nm:find("^item_dark_carnival_affix_support_") ~= nil
					or nm:find("^item_dark_carnival_affix_event_npc_") ~= nil
				if (is_hero_aff or is_gen_aff)
					and not nm:find("eldritch", 1, true)
					and not nm:find("glass_cannon", 1, true)
					and not nm:find("tiny_shrink", 1, true) then
					B.loose_queue[#B.loose_queue + 1] = idx
				end
			end
		end
	else
		B.loose_queue = B.loose_queue or {}
		B.shop_new_affixes = B.shop_new_affixes or {}
		for idx in pairs(cur) do
			if not B.seen_affixes[idx] then
				B.seen_affixes[idx] = true
				tick_new[#tick_new + 1] = idx
				if sync_only then
					B.shop_new_affixes[#B.shop_new_affixes + 1] = idx
				else
					B.loose_queue[#B.loose_queue + 1] = idx
				end
			end
		end
	end
	if sync_only then return end

	-- Prune affixes that no longer exist
	local kept = {}
	for _, idx in ipairs(B.loose_queue) do
		if cur[idx] then kept[#kept + 1] = idx end
	end
	B.loose_queue = kept

	local open = grid_open()
	local view = open and (sockets.view or read_grid()) or nil
	if open then
		if not view then return end
		if not view.advice and view.placing then
			view.advice = socket_advice(view, hero_profile(B.stats_view()))
		end
		B.loose_grid_since = B.loose_grid_since or t
		local age = t - B.loose_grid_since
		-- If the socket menu is open with NO augment being placed (leftover after insertion), close it!
		-- Unless an NPC option was just picked: Ditto (and the like) then asks which item to work on in
		-- this same window, and closing it threw the paid pick away (first test, 2026-12-08). The item with
		-- the most augments gets the click (Ditto copies a random one of them); what the window shows is
		-- logged once, since how it is answered hasn't been seen yet.
		if not view.placing then
			local picked_at = use("assets.dc_shared").npc_pick_at
			if picked_at and os.clock() - picked_at < 8 then
				if B.npc_item_pick ~= picked_at and age >= 0.6 then
					B.npc_item_pick = picked_at
					local hero = Heroes.GetLocal()
					local best, best_n
					for _, cell in ipairs(view.cells) do
						local n = 0
						for _, sock in ipairs(cell.sockets) do
							if not sock.empty then n = n + 1 end
						end
						if cell.slot <= 5 and cell.row and (not best_n or n > best_n) then best, best_n = cell, n end
					end
					local texts = {}
					each_child(find("InventoryAugmentGrid"), function(p)
						if not p:IsVisible() then return false end
						local tx = text_of(p)
						if tx and tx ~= "" and #texts < 6 then texts[#texts + 1] = tx:gsub("%s+", " ") end
					end)
					local item = best and hero and NPC.GetItemByIndex(hero, best.slot)
					Log.Write(string.format("[Build] Окно предметов после выбора у NPC: %s; клик по %s (%d примочек)",
						table.concat(texts, " / "), item and Ability.GetName(item) or "?", math.floor(best_n or 0)))
					if best then B.click_grid_cell(best.row, best.col, nil) end
				end
				return
			end
			if age >= 0.80 then
				B.loose_grid_since = nil
				B.schedule_close_grid(t, 0.05)
			end
			return
		end
		-- Never auto-socket cursed Eldritch augments into our equipped items; close the menu instead
		if view.placing.eldritch or (view.placing.rarity and view.placing.rarity < 0) then
			if age >= 1.2 then
				Log.Write("[Build] Пропускаем проклятую (Eldritch) примочку — закрываем окно сокетов")
				B.loose_grid_since = nil
				B.loose_next = t + 2.5
				B.schedule_close_grid(t, 0.05)
			end
			return
		end
		if age < 0.45 then return end
		local adv = view.advice
		if not (adv and adv.kind == "place" and adv.target and adv.target.cell and adv.target.sock) then
			-- No empty socket available (full inventory): remember signature and close the lingering window
			if age >= 2.2 then
				B.sockets_full_sig = B.inv_signature()
				B.loose_grid_since = nil
				B.loose_next = t + 2.0
				B.schedule_close_grid(t, 0.05)
			end
			return
		end
		local hero = Heroes.GetLocal()
		local item = hero and NPC.GetItemByIndex(hero, adv.target.cell.slot)
		if not item then return end
		local sock = adv.target.sock
		local psig = string.format("%s:%d:%d", tostring(view.placing.ability or ""), math.floor(adv.target.cell.slot or 0), math.floor(sock.index or 0))

		-- Method 1: click the empty socket gear in the window (found from the top of the panel tree by row,
		-- column and socket; clicked through RunScript on the gear itself, it hit another panel: see
		-- send_purchase). Lets Dota close the window natively.
		local tcell = adv.target.cell
		if B.loose_click_sig ~= psig and tcell.row and sock.index ~= nil then
			B.loose_click_sig = psig
			B.loose_next = t + 0.75
			B.click_grid_cell(tcell.row, tcell.col, sock.index)
			Log.Write(string.format("[Build] Клик по сокету %d предмета %s для примочки (%s)",
				math.floor(sock.index), Ability.GetName(item), tostring(view.placing.ability or "?")))
			B.schedule_close_grid(t, 0.45)
			return
		end

		-- Method 2: fallback via dark_carnival_move_affix net event
		local want_ab = view.placing.ability and view.placing.ability:lower() or nil
		local by_idx = {}
		for _, ab in ipairs(Abilities.GetAll()) do
			by_idx[Entity.GetIndex(ab)] = (Ability.GetName(ab) or ""):lower()
		end
		local pick_pos, aff_idx = nil, nil
		if want_ab and want_ab ~= "" then
			for i = #B.loose_queue, 1, -1 do
				if (by_idx[B.loose_queue[i]] or ""):find(want_ab, 1, true) then pick_pos = i break end
			end
		end
		pick_pos = pick_pos or (#B.loose_queue > 0 and #B.loose_queue or nil)
		if pick_pos then
			aff_idx = table.remove(B.loose_queue, pick_pos)
		elseif want_ab and want_ab ~= "" then
			-- Fallback for starting augment: find matching affix owned by our hero
			for _, ab in ipairs(Abilities.GetAll()) do
				local nm = (Ability.GetName(ab) or ""):lower()
				if nm:find("^item_dark_carnival_affix_") and nm:find(want_ab, 1, true) then
					local ok_ow, ow = pcall(Entity.GetOwner, ab)
					if (not ok_ow) or ow == nil or ow == hero then
						aff_idx = Entity.GetIndex(ab)
						break
					end
				end
			end
		end
		B.loose_click_sig = nil
		B.loose_grid_since = nil
		B.loose_next = t + 1.2
		if aff_idx then
			B.sockets_full_sig = nil
			net.send("dark_carnival_move_affix", {{"affix", aff_idx}, {"dest_item", Entity.GetIndex(item)},
				{"dest_socket", sock.index}, {"dest_slot", -1}})
			Log.Write(string.format("[Build] Авто-вставка свободной примочки %d (%s) в %s (сокет %d)",
				math.floor(aff_idx), tostring(view.placing.ability or "?"), Ability.GetName(item), math.floor(sock.index)))
		end
		B.schedule_close_grid(t, 0.35)
		return
	end

	-- Grid is currently CLOSED: send direct Valve net-event "dark_carnival_move_affix"
	-- {affix=<idx>, dest_item=<item_idx>, dest_slot=-1, dest_socket=<sock_idx>} (verified via dc_action_dumper).
	-- IMPORTANT (verified in dump): Entity.GetOwner(affix) is ALWAYS nil in Dark Carnival!
	-- We identify our own hero's augments via prefix "item_dark_carnival_affix_<hero_key>_" (coop enforces unique heroes),
	-- exclude teammates' hero prefixes, track confirmed slotted affixes + filled socket counts, and verify each move
	-- via the server's incoming "on_affix_socket_changed" (msg 148) acknowledgement.
	B.loose_grid_since = nil
	B.loose_click_sig = nil
	B.slotted_affixes = B.slotted_affixes or {}
	B.bad_affixes = B.bad_affixes or {}

	local hero = Heroes.GetLocal()
	if not (hero and Entity.IsAlive(hero)) then return end
	local hk = hero_key():lower()
	local hero_pref = hk ~= "" and ("item_dark_carnival_affix_" .. hk .. "_") or nil

	-- Read current socket state from InventoryAugmentGrid (works even when closed)
	local gview = read_grid(true)
	local best_sock, best_keep, filled_total, filled_hero_total = nil, -1e9, 0, 0
	local filled_by_ab = {}
	if gview and gview.cells then
		local v_s = B.stats_view()
		local prof_s = hero_profile(v_s)
		for _, cell in ipairs(gview.cells) do
			local it_c = NPC.GetItemByIndex(hero, cell.slot)
			for _, sk in ipairs(cell.sockets or {}) do
				if sk.empty then
					if it_c and cell.slot <= 5 then
						local ks = B.keep_score(Ability.GetName(it_c), prof_s, v_s, nil)
						if ks > best_keep then
							best_keep = ks
							best_sock = {item = it_c, slot = cell.slot, sock = sk}
						end
					end
				else
					filled_total = filled_total + 1
					if sk.ability and sk.ability ~= "" then
						local la = sk.ability:lower():gsub("_dc$", "")
						filled_by_ab[la] = (filled_by_ab[la] or 0) + 1
						if hk ~= "" and la:find("^" .. hk .. "_") then
							filled_hero_total = filled_hero_total + 1
						end
					end
				end
			end
		end
	end

	-- Finalize any in-flight direct dark_carnival_move_affix using on_affix_socket_changed + filled_total delta
	local pm = B.pending_loose_move
	if pm then
		local elapsed = t - (pm.sent_at or t)
		if pm.acked and elapsed >= 0.16 then
			B.pending_loose_move = nil
			B.slotted_affixes[pm.affix] = true
			if gview and filled_total > (pm.filled_before or 0) then
				Log.Write(string.format("[Build] Подтверждена авто-вставка примочки #%d (%s) — занятых сокетов: %d -> %d",
					math.floor(pm.affix), tostring(pm.short or "?"), math.floor(pm.filled_before or 0), math.floor(filled_total)))
				B.no_grid_sock_try = nil
			elseif not gview then
				Log.Write(string.format("[Build] Подтверждена авто-вставка примочки #%d (%s) (on_affix_socket_changed)",
					math.floor(pm.affix), tostring(pm.short or "?")))
				B.no_grid_sock_try = nil
			else
				-- Already-socketed gem simply relocated to our best item socket; mark slotted so we never touch it again
				B.loose_open_next = t + 0.30
			end
		elseif elapsed >= 0.80 then
			B.pending_loose_move = nil
			if pm.guessed_sock then
				B.no_grid_sock_try = B.no_grid_sock_try or {}
				local nxt = (B.no_grid_sock_try[pm.affix] or 0) + 1
				if nxt <= 1 then
					B.no_grid_sock_try[pm.affix] = nxt
				else
					B.bad_affixes[pm.affix] = t
					B.no_grid_sock_try[pm.affix] = nil
				end
			else
				B.bad_affixes[pm.affix] = t
				B.deferred_loose = B.deferred_loose or {}
				-- A move into a verified empty socket that the server doesn't confirm is, in co-op, most likely
				-- a teammate's augment (they can't be told apart by name). It used to be tried again after
				-- every inventory change and every 2 minutes for the whole match; after three refusals it is
				-- now left alone for good.
				B.affix_fails = B.affix_fails or {}
				local fails = (B.affix_fails[pm.affix] or 0) + 1
				B.affix_fails[pm.affix] = fails
				if fails >= 3 then
					B.slotted_affixes[pm.affix] = true
					B.deferred_loose[pm.affix] = nil
					Log.Write(string.format("[Build] Примочка #%d (%s): три отказа сервера — больше не трогаем",
						math.floor(pm.affix), tostring(pm.short or "?")))
				elseif cur[pm.affix] and not B.slotted_affixes[pm.affix] then
					B.deferred_loose[pm.affix] = true
				end
			end
		else
			return
		end
	end

	-- Prune dead entries from B.slotted_affixes / B.bad_affixes
	for idx in pairs(B.slotted_affixes) do if not cur[idx] then B.slotted_affixes[idx] = nil end end
	for idx, ts in pairs(B.bad_affixes) do if (not cur[idx]) or (t - ts) > 120.0 then B.bad_affixes[idx] = nil end end

	-- When filled_total grows right after new affixes appeared (e.g. bought an item carrying an augment in the shop),
	-- mark ONLY those newly spawned affixes (never older starting augments already waiting in B.loose_queue!)
	local fresh_batch = {}
	for _, sidx in ipairs(B.shop_new_affixes or {}) do
		if cur[sidx] then fresh_batch[#fresh_batch + 1] = sidx end
	end
	for _, nidx in ipairs(tick_new) do
		if cur[nidx] then fresh_batch[#fresh_batch + 1] = nidx end
	end
	B.shop_new_affixes = {}
	if gview and B.last_filled_total ~= nil and filled_total > B.last_filled_total then
		local gained = filled_total - B.last_filled_total
		if #fresh_batch > 0 and #fresh_batch <= gained then
			local fset = {}
			for _, fidx in ipairs(fresh_batch) do
				B.slotted_affixes[fidx] = true
				fset[fidx] = true
			end
			local nq = {}
			for _, qidx in ipairs(B.loose_queue or {}) do
				if not fset[qidx] then nq[#nq + 1] = qidx end
			end
			B.loose_queue = nq
		end
	end
	if gview then B.last_filled_total = filled_total end

	if shop_open() or scope.dialog ~= nil then return end
	local cur_sig = B.inv_signature()
	if cur_sig == "" then return end
	B.deferred_loose = B.deferred_loose or {}
	for didx in pairs(B.deferred_loose) do
		if not cur[didx] or B.slotted_affixes[didx] then B.deferred_loose[didx] = nil end
	end
	-- Whenever inventory changes (new item/upgrade bought -> new empty socket!), reset sockets_full & bad_affixes
	-- and re-queue any loose/NPC augments that were deferred earlier while sockets were full!
	if B.last_inv_sig == nil then
		B.inv_sig_changed_at = t
	elseif B.last_inv_sig ~= cur_sig then
		B.sockets_full_sig = nil
		B.bad_affixes = {}
		B.inv_sig_changed_at = t
		local qset = {}
		for _, qidx in ipairs(B.loose_queue or {}) do qset[qidx] = true end
		for didx in pairs(B.deferred_loose) do
			if cur[didx] and not B.slotted_affixes[didx] and not qset[didx] then
				B.loose_queue[#B.loose_queue + 1] = didx
				qset[didx] = true
			end
		end
	end
	B.last_inv_sig = cur_sig
	if B.sockets_full_sig and B.sockets_full_sig == cur_sig then return end
	if gview and not best_sock then
		-- All sockets are currently full: remember queued augments in B.deferred_loose so we auto-socket them
		-- immediately as soon as a new item with an empty socket enters the inventory!
		for _, qidx in ipairs(B.loose_queue or {}) do
			if cur[qidx] and not B.slotted_affixes[qidx] then B.deferred_loose[qidx] = true end
		end
		B.sockets_full_sig = cur_sig
		return
	end
	if t < (B.loose_open_next or 0) then return end

	-- Fallback item target when InventoryAugmentGrid hasn't initialized yet (very start of match)
	local guessed_sock = false
	if not best_sock then
		local v_s = B.stats_view()
		local prof_s = hero_profile(v_s)
		for sl = 0, 5 do
			local it_c = NPC.GetItemByIndex(hero, sl)
			if it_c then
				local ks = B.keep_score(Ability.GetName(it_c), prof_s, v_s, nil)
				if ks > best_keep then
					best_keep = ks
					best_sock = {item = it_c, slot = sl, sock = {index = 0}}
				end
			end
		end
		if not best_sock then return end
		guessed_sock = true
	end

	-- Collect teammate hero prefixes so we NEVER try to move a teammate's augment in 4-player co-op
	local ally_prefs = {}
	local ok_hl, all_heroes = pcall(Heroes.GetAll)
	if ok_hl and type(all_heroes) == "table" then
		for _, h in ipairs(all_heroes) do
			if h and h ~= hero then
				local un = (NPC.GetUnitName(h) or ""):gsub("^npc_dota_hero_", ""):lower()
				if un ~= "" and un ~= hk then
					ally_prefs[#ally_prefs + 1] = "item_dark_carnival_affix_" .. un .. "_"
				end
			end
		end
	end

	-- Collect exact slotted entity indices from CDOTA_DarkCarnival_GameMode -> m_hAffixManager if readable
	local mgr_slotted = {}
	if Entity.GetField and Entities and Entities.GetAll then
		pcall(function()
			-- the game mode entity B.current_round() keeps (looked for among all entities at most once in
			-- 4 s); this used to be a walk of its own over every entity on each pass
			B.current_round()
			for _, ent in ipairs({B._gm}) do
				if Entities.Contains(ent) then
					local mgr = Entity.GetField(ent, "m_hAffixManager")
					if type(mgr) == "userdata" then
						local n_it = tonumber(Entity.GetField(mgr, "m_vecItemState")) or 0
						for ii = 0, math.min(n_it - 1, 64) do
							local base = string.format("m_vecItemState.%04d.m_vecSocketState", ii)
							local n_sk = tonumber(Entity.GetField(mgr, base)) or 0
							for jj = 0, math.min(n_sk - 1, 6) do
								local ah = Entity.GetField(mgr, string.format("%s.%04d.m_hAffix", base, jj))
								if type(ah) == "userdata" then
									local ai = Entity.GetIndex(ah)
									if ai and ai > 0 then mgr_slotted[ai] = true end
								elseif type(ah) == "number" and ah > 0 and ah ~= 16777215 then
									mgr_slotted[ah & 0x3fff] = true
								end
							end
						end
					end
					break
				end
			end
		end)
	end

	local in_queue = {}
	for _, qidx in ipairs(B.loose_queue or {}) do in_queue[qidx] = true end

	-- Scan Abilities.GetAll(): Entity.GetOwner is nil in Dark Carnival, so match by hero prefix and non-ally generics
	-- (Include item_*/support_*/event_npc_*/relic_* starting & hot-reloaded augments whenever no generic socket is filled yet or mgr_slotted is readable.)
	local mgr_has_data = next(mgr_slotted) ~= nil
	local filled_generic = math.max(0, filled_total - filled_hero_total)
	local recent_inv_chg = B.inv_sig_changed_at ~= nil and (t - B.inv_sig_changed_at) < 45.0
	local has_deferred = next(B.deferred_loose or {}) ~= nil
	-- Also check once whenever inventory changed and we have a verified empty socket (covers NPC augments
	-- received earlier when sockets were full, or augments sitting in the backpack badge after hot-reload!).
	local allow_unqueued_gen = mgr_has_data
		or (gview and filled_generic == 0)
		or (gview and best_sock ~= nil and (recent_inv_chg or has_deferred))
		or (not gview and (next(B.slotted_affixes) == nil or has_deferred))
	local hero_affs, generic_affs = {}, {}
	for _, ab in ipairs(Abilities.GetAll()) do
		local nm = (Ability.GetName(ab) or ""):lower()
		-- (relic augments are left out: the server refused all five of them, three times each, in the first
		-- test; the v2.4 script by another author skips them too)
		if nm:find("^item_dark_carnival_affix_") and not nm:find("eldritch", 1, true)
			and not nm:find("glass_cannon", 1, true) and not nm:find("tiny_shrink", 1, true)
			and not nm:find("^item_dark_carnival_affix_relic_") then
			local idx = Entity.GetIndex(ab)
			if idx and not mgr_slotted[idx] then
				if hero_pref and nm:sub(1, #hero_pref) == hero_pref then
					hero_affs[#hero_affs + 1] = {idx = idx, name = nm, queued = in_queue[idx] == true}
				elseif (in_queue[idx] or (B.deferred_loose and B.deferred_loose[idx]) or allow_unqueued_gen)
					and (not B.slotted_affixes[idx]) and (not B.bad_affixes[idx]) then
					local is_ally = false
					for _, ap in ipairs(ally_prefs) do
						if nm:sub(1, #ap) == ap then is_ally = true break end
					end
					if not is_ally and type(HERO_PLAN) == "table" then
						for ohk in pairs(HERO_PLAN) do
							if ohk ~= hk and type(ohk) == "string" then
								local op = "item_dark_carnival_affix_" .. ohk:lower() .. "_"
								if nm:sub(1, #op) == op then is_ally = true break end
							end
						end
					end
					if not is_ally then
						generic_affs[#generic_affs + 1] = {idx = idx, name = nm, queued = in_queue[idx] == true or (B.deferred_loose and B.deferred_loose[idx] == true)}
					end
				end
			end
		end
	end
	if #generic_affs > 1 then
		table.sort(generic_affs, function(a, b)
			if a.queued ~= b.queued then return a.queued end
			return a.idx < b.idx
		end)
	end

	-- Pick a verified unslotted hero augment whenever total hero augments exceed hero sockets filled in grid
	local target_aff = nil
	local hero_excess = mgr_has_data or (not gview) or (#hero_affs > filled_hero_total)
	if #hero_affs > 0 and hero_excess then
		local ab_left = {}
		for k, cnt in pairs(filled_by_ab) do ab_left[k] = cnt end
		-- Pass 1: deduct already-confirmed slotted affixes first so same-ability loose augments stay unmatched!
		for _, af in ipairs(hero_affs) do
			if B.slotted_affixes[af.idx] then
				local norm = af.name:gsub("_dc_", "_")
				for ab_k, rem in pairs(ab_left) do
					if rem > 0 and norm:find(ab_k, 1, true) then
						ab_left[ab_k] = rem - 1
						break
					end
				end
			end
		end
		-- Pass 2: collect non-slotted candidates; prefer ones NOT covered by remaining filled_by_ab (and queued ones)
		local unmatched, fallback = {}, {}
		for _, af in ipairs(hero_affs) do
			if (not B.slotted_affixes[af.idx]) and (not B.bad_affixes[af.idx]) then
				local norm = af.name:gsub("_dc_", "_")
				local cov = nil
				if not mgr_has_data then
					for ab_k, rem in pairs(ab_left) do
						if rem > 0 and norm:find(ab_k, 1, true) then cov = ab_k break end
					end
				end
				if cov then
					ab_left[cov] = ab_left[cov] - 1
					fallback[#fallback + 1] = af
				else
					unmatched[#unmatched + 1] = af
				end
			end
		end
		table.sort(unmatched, function(a, b)
			if a.queued ~= b.queued then return a.queued end
			return a.idx < b.idx
		end)
		target_aff = unmatched[1]
		-- Hot-reload case: #hero_affs > filled_hero_total and same-ability gem matched wrong idx -> try remaining candidate
		if (not target_aff) and gview and (#hero_affs > filled_hero_total) then
			target_aff = fallback[1]
		end
	end
	if not target_aff and #generic_affs > 0 then
		target_aff = generic_affs[1]
	end

	if target_aff then
		local sock_idx = best_sock.sock.index
		if guessed_sock and B.no_grid_sock_try and B.no_grid_sock_try[target_aff.idx] then
			sock_idx = B.no_grid_sock_try[target_aff.idx]
		end
		local short_nm = target_aff.name:gsub("^item_dark_carnival_affix_", "")
		B.pending_loose_move = {
			affix = target_aff.idx,
			short = short_nm,
			filled_before = filled_total,
			sent_at = t,
			acked = false,
			guessed_sock = guessed_sock,
		}
		B.loose_open_next = t + 0.55
		B.loose_next = t + 0.25
		B.sockets_full_sig = nil
		-- Remove from loose_queue immediately
		local nq = {}
		for _, qidx in ipairs(B.loose_queue or {}) do
			if qidx ~= target_aff.idx then nq[#nq + 1] = qidx end
		end
		B.loose_queue = nq
		net.send("dark_carnival_move_affix", {
			{"affix", target_aff.idx},
			{"dest_item", Entity.GetIndex(best_sock.item)},
			{"dest_slot", -1},
			{"dest_socket", sock_idx},
		})
		Log.Write(string.format("[Build] Авто-вставка свободной примочки #%d (%s) -> %s (сокет %d%s)",
			math.floor(target_aff.idx), short_nm,
			Ability.GetName(best_sock.item):gsub("^item_", ""), math.floor(sock_idx),
			guessed_sock and ", без грида" or ""))
		return
	end
	B.loose_open_next = t + 1.5
end

scope.net = net
scope.buyer = buyer
scope.affix_set = affix_set
scope.row_affix = row_affix
scope.selfplay_on = selfplay_on
scope.socket_step = socket_step
end
