return function(scope)
local find, bounds, each_child, image_src = scope.find, scope.bounds, scope.each_child, scope.image_src
local read_augment, B, augment_worth, inventory_state = scope.read_augment, scope.B, scope.augment_worth, scope.inventory_state
local hero_profile, measure, fill, frame_rect = scope.hero_profile, scope.measure, scope.fill, scope.frame_rect
local font, S, BAD, stats_view = scope.font, scope.S, scope.BAD, scope.stats_view
local STATS, glow, GOLD, GOOD = scope.STATS, scope.glow, scope.GOLD, scope.GOOD
local shop, draw_card, draw_special, modern = scope.shop, scope.draw_card, scope.draw_special, scope.modern
local ui, routines, draw_guide = scope.ui, scope.routines, scope.draw_guide

--#region Sockets
-- the socket grid only fills while it is open
local GEAR_RARITY = {Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Mythical = 4, Legendary = 5, Ancient = 6, Divine = 7, Immortal = 8, Eldritch = -3}
local sockets = {next = 0, view = nil}

-- a closed grid only fades and keeps its cells, classes and bounds; ShowGrid + IsVisible are both checked
local function grid_open()
	local grid = find("InventoryAugmentGrid")
	if not grid then return false end
	local ok_val, val = pcall(grid.IsValid, grid)
	if not (ok_val and val) then return false end
	local ok_v, vis = pcall(grid.IsVisible, grid)
	local ok_s, shown = pcall(grid.HasClass, grid, "ShowGrid")
	return ok_v and vis and ok_s and shown
end

---@param force boolean? read it even though we can't tell it's open (right after a scroll buy, it is)
local function read_grid(force)
	local grid = find("InventoryAugmentGrid")
	if not grid or not (force or grid_open()) then return nil end
	local rows = grid:FindChildTraverse("InventoryGrid")
	if not rows or rows:GetChildCount() == 0 then return nil end
	local cells, slot = {}, 0
	for r = 0, rows:GetChildCount() - 1 do
		local row = rows:GetChild(r)
		for c = 0, row and row:GetChildCount() - 1 or -1 do
			local cell = row:GetChild(c)
			if cell then
				local entry = {slot = slot, rect = bounds(cell), sockets = {}, panel = cell, row = r, col = c}
				local holder = cell:FindChildTraverse("CellSockets")
				for s = 0, holder and holder:GetChildCount() - 1 or -1 do
					local gear = holder:GetChild(s)
					if gear and gear:IsVisible() then
						local sock = {index = s, rect = bounds(gear), empty = gear:HasClass("EmptySocket"), panel = gear}
						each_child(gear, function(p)
							if p:GetID() == "AugmentGear" then
								for name, level in pairs(GEAR_RARITY) do
									if p:HasClass(name) then sock.rarity = level end
								end
							elseif p:GetID() == "AugmentAbilityImage" and not sock.ability then
								local src = image_src(p)
								sock.ability = src and src:match("spellicons/([%w_]+)%.png")
							end
						end)
						entry.sockets[#entry.sockets + 1] = sock
					end
				end
				cells[#cells + 1] = entry
				slot = slot + 1
			end
		end
	end
	local title = grid:FindChildTraverse("TitleAugmentDetails")
	---@type {ability?: string, lines: string[], rarity?: number, icon?: string}?
	local placing = title and title:IsVisible() and read_augment(title) or nil
	return {cells = cells, placing = placing, rect = bounds(grid)}
end
B.read_grid = read_grid

-- empty socket on the best long-term equipped item, else swap out a weaker augment, else park in the backpack
local function socket_advice(view, prof)
	local hero = Heroes.GetLocal()
	local v = B.stats_view()
	local new = view.placing and augment_worth(view.placing, nil, prof, v, inventory_state(prof, v)) or nil
	local place, place_keep, park, park_keep, swap
	for _, cell in ipairs(view.cells) do
		local item = hero and NPC.GetItemByIndex(hero, cell.slot)
		local name = item and Ability.GetName(item)
		local keep = name and B.keep_score(name, prof, v, view.placing) or 0
		local equipped = cell.slot <= 5
		cell.inactive = false
		for _, sock in ipairs(cell.sockets) do
			if sock.empty then
				if equipped and (not place or keep > place_keep) then place, place_keep = {cell = cell, sock = sock}, keep end
				if not equipped and (not park or keep > park_keep) then park, park_keep = {cell = cell, sock = sock}, keep end
			else
				if not equipped then cell.inactive = true end
				if equipped and new then
					sock.worth = augment_worth({ability = sock.ability or "", rarity = sock.rarity or 1, lines = {}}, name, prof, v)
					if sock.worth < new and (not swap or sock.worth < swap.sock.worth) then swap = {cell = cell, sock = sock} end
				end
			end
		end
	end
	if not new then return nil end
	if place then return {kind = "place", target = place} end
	if swap then return {kind = "swap", target = swap} end
	if park then return {kind = "park", target = park} end
	return {kind = "keep"}
end

local function update_sockets()
	local now = os.clock()
	if now < sockets.next then return end
	sockets.next = now + 0.25
	local view = read_grid()
	if view then view.advice = socket_advice(view, hero_profile(B.stats_view())) end
	sockets.view = view
end

local function pill(x, y, text, color, bg)
	local s = measure(12, text)
	local w, h = s.x + 14, s.y + 6
	fill(x - w / 2, y, w, h, Color(bg.r, bg.g, bg.b, 245), h / 2)
	frame_rect(x - w / 2, y, w, h, color, h / 2, 1.5)
	Render.Text(font, 12, text, Vec2(x - s.x / 2, y + 3), color)
end

local function draw_sockets()
	if not grid_open() then sockets.view = nil; return end
	local view = sockets.view
	if not view then return end
	local c = {accent = Menu.Style("primary"), bg = Menu.Style("additional_background")}
	-- augments in backpack items do nothing until the item is equipped
	for _, cell in ipairs(view.cells) do
		local r = cell.rect
		if cell.inactive and r then pill(r.x + r.w / 2, r.y + r.h - 22, S.sock_inactive, BAD, c.bg) end
	end
	local stats = view.placing and stats_view()
	local usual
	if stats then
		-- a filtered and sorted list per answer, asked on every frame while the grid is open: kept until the
		-- augment being placed or the stats change
		local ability = view.placing.ability or ""
		local memo = B.usual_memo
		if not (memo and memo.stats == stats and memo.ability == ability) then
			memo = {stats = stats, ability = ability, usual = STATS.augments_for(stats, ability)[1]}
			B.usual_memo = memo
		end
		usual = memo.usual
	end
	local host = usual and usual.hosts and usual.hosts[1]
	local hero = host and Heroes.GetLocal()
	for _, cell in ipairs(hero and view.cells or {}) do
		local item = hero and cell.slot <= 5 and NPC.GetItemByIndex(hero, cell.slot)
		local r = cell.rect
		if r and item and Ability.GetName(item) == host then
			glow(r.x, r.y, r.w, r.h, GOLD, 8)
			Render.Rect(Vec2(r.x - 3, r.y - 3), Vec2(r.x + r.w + 3, r.y + r.h + 3), GOLD, 8, Enum.DrawFlags.RoundCornersAll, 2)
			for _, sock in ipairs(cell.sockets) do
				local sr = sock.empty and sock.rect
				if sr then
					Render.Circle(Vec2(sr.x + sr.w / 2, sr.y + sr.h / 2), sr.w / 2 + 3, GOOD, 2.5)
					break
				end
			end
			pill(r.x + r.w / 2, r.y - 26, S.usually_on .. " · W " .. STATS.pct(usual.wr), GOLD, c.bg)
			return
		end
	end
	local advice = view.advice
	if not advice then return end
	if advice.kind == "keep" then
		local r = view.rect
		if r then pill(r.x + r.w / 2, r.y + r.h + 8, S.sock_keep, GOLD, c.bg) end
		return
	end
	local sock = advice.target.sock
	local r = sock.rect
	if not r then return end
	local color = advice.kind == "place" and GOOD or advice.kind == "swap" and GOLD or c.accent
	local cx, cy = r.x + r.w / 2, r.y + r.h / 2
	Render.Shadow(Vec2(r.x, r.y), Vec2(r.x + r.w, r.y + r.h), Color(color.r, color.g, color.b, 220), 18, r.w / 2,
		Enum.DrawFlags.ShadowCutOutShapeBackground)
	Render.Circle(Vec2(cx, cy), r.w / 2 + 3, color, 2.5)
	local label = advice.kind == "place" and S.sock_place or advice.kind == "swap" and S.sock_swap or S.sock_park
	pill(cx, r.y - 26, label, color, c.bg)
end
--#endregion

local function draw_shop()
	if not B.shop_panel_visible() then return end
	local profile_started = shop.profile_start()
	local c = {accent = Menu.Style("primary"), bg = Menu.Style("additional_background"), shadow = Menu.Style("shadow")}
	local v = stats_view()
	for _, offer in ipairs(shop.offers) do draw_card(offer, c, v) end
	for _, e in ipairs(shop.specials.scrolls or {}) do draw_special(e, c, v) end
	for _, e in ipairs(shop.specials.offers or {}) do draw_special(e, c, v) end
	local frame = find("ShopFrame", true)
	local fr = frame and bounds(frame)
	if fr then
		if modern and ui.custom_guide:Get() then routines.custom_guide(fr, c, v)
		elseif ui.guide_panel:Get() then draw_guide(fr, c, v) end
	end
	shop.profile_finish("draw", profile_started)
end
--#endregion

scope.read_grid = read_grid
scope.grid_open = grid_open
scope.sockets = sockets
scope.socket_advice = socket_advice
scope.update_sockets = update_sockets
scope.draw_sockets = draw_sockets
scope.draw_shop = draw_shop
end
