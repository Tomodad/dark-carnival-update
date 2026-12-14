return function(scope)
local account_id, gc, ui, now = scope.account_id, scope.gc, scope.ui, scope.now
local send_gc, EVENT_ID, MSG, ACH = scope.send_gc, scope.EVENT_ID, scope.MSG, scope.ACH
local routines = scope.routines

-- Reward IDs for Act 1/2, from Wintreist/dark-carnaval modules/autoplay.lua @ 47f7f0f.
local event = {world = {11, 12}, rewards = {
	[1] = {
		gyrocopter = {1, 7, 9},
		crystal_maiden = {2, 1, 1},
		shredder = {1, 10, 1},
		legion_commander = {5, 5, 11},
		lina = {2, 2, 4},
		axe = {8, 7, 7},
		sniper = {8, 8, 7},
		mirana = {9, 5, 6},
		kunkka = {7, 5, 5},
		dark_seer = {3, 3, 8},
		hoodwink = {1, 6, 2},
		troll_warlord = {4, 5, 7},
		venomancer = {11, 11, 10},
		snapfire = {6, 9, 1},
		void_spirit = {8, 3, 3},
		muerta = {11, 11, 11},
		ursa = {5, 9, 6},
		mars = {5, 7, 5},
		windrunner = {8, 7, 9},
		keeper_of_the_light = {9, 9, 9},
		spirit_breaker = {10, 7, 10},
		techies = {1, 1, 11},
		marci = {8, 7, 7},
		kez = {7, 7, 5},
		dazzle = {9, 6, 6},
		oracle = {3, 3, 3},
		arc_warden = {6, 9, 6},
		invoker = {2, 2, 4},
		largo = {9, 3, 9},
		bex = {9, 11, 6},
		dawnbreaker = {1, 7, 9},
	},
	[2] = {
		gyrocopter = {3, 9, 10},
		crystal_maiden = {1, 5, 6},
		shredder = {7, 8, 3},
		legion_commander = {4, 4, 3},
		lina = {6, 7, 9},
		axe = {10, 10, 3},
		sniper = {4, 4, 9},
		mirana = {8, 8, 3},
		kunkka = {7, 10, 11},
		dark_seer = {2, 2, 11},
		hoodwink = {1, 5, 8},
		troll_warlord = {3, 6, 7},
		venomancer = {1, 1, 6},
		snapfire = {1, 1, 9},
		void_spirit = {11, 6, 11},
		muerta = {10, 10, 8},
		ursa = {1, 1, 3},
		mars = {3, 3, 4},
		windrunner = {9, 1, 3},
		keeper_of_the_light = {9, 9, 11},
		spirit_breaker = {3, 3, 3},
		techies = {7, 7, 9},
		marci = {3, 9, 1},
		kez = {4, 3, 6},
		dazzle = {2, 2, 10},
		oracle = {2, 2, 11},
		arc_warden = {11, 11, 6},
		invoker = {6, 6, 11},
		largo = {9, 6, 1},
		bex = {8, 11, 10},
		dawnbreaker = {9, 9, 10},
	},
}}

-- One reader per response. Progress, achievements and hero order consume the same snapshot.
function event.request(kind, restart)
	local account = account_id()
	if not account then return false end
	local points = kind == "points"
	local world = event.world[gc.season]
	if not points and (not world or not ui.farm:Get() or not ui.auto_pick:Get()) then return false end
	local t = now()
	local req = gc[kind]
	if req and req.account == account and (points or req.world == world) then
		if not restart and (req.done or req.count >= 3 or t < req.due) then return false end
		if restart and not req.done and t < req.due then return false end
	end
	if restart or not req or req.account ~= account or (not points and req.world ~= world) then
		req = {account = account, world = world, count = 0}
		gc[kind] = req
	end
	req.count, req.due = req.count + 1, t + 3
	if points then
		if req.count == 1 then gc.asked_at = t end
		return send_gc("CMsgDOTAGetEventPoints", {event_id = EVENT_ID, account_id = account}, MSG.points)
	end
	return send_gc("CMsgClientToGCOverworldGetUserData", {overworld_id = world}, 8944)
end

function event.poll()
	for _, kind in ipairs({"points", "inventory"}) do
		local req = gc[kind]
		if req and not req.done and (req.count >= 3 or now() >= req.due) then
			if req.count >= 3 then req.exhausted = true else event.request(kind) end
		end
	end
end

function event.belongs(r)
	local account = account_id()
	return account and type(r) == "table" and (r.account_id == nil or tonumber(r.account_id) == account)
end

function event.accept_inventory(r)
	local req = gc.inventory
	if not req or req.done or not ui.farm:Get() or not event.belongs(r) or gc.inventory ~= req then return end
	local user = r.user_data
	if not event.belongs(user) or req.world ~= event.world[gc.season] then return end
	local world = tonumber(r.overworld_id or user.overworld_id)
	if world and world ~= req.world then return end
	local rows = user.token_inventory and user.token_inventory.token_counts
	if type(rows) ~= "table" then return end
	local counts = {}
	for _, row in ipairs(rows) do
		local id, count = tonumber(row.token_id), tonumber(row.token_count)
		if id and count and count >= 0 then counts[id] = count end
	end
	gc.tokens, req.done = counts, true
end

function event.rank(list, diff)
	local rewards = event.rewards[gc.season]
	if not (ui.farm:Get() and ui.auto_pick:Get() and rewards and gc.tokens) then return list end
	local scored = {}
	for i, hero in ipairs(list) do
		local ids = rewards[hero]
		local total = ids and 0 or math.huge
		for _, id in ipairs(ids or {}) do total = total + (gc.tokens[id] or 0) end
		scored[i] = {hero=hero, total=total, index=i, done=diff and ACH.has_diff5(hero) and 1 or 0}
	end
	table.sort(scored, function(a,b)
		if a.done ~= b.done then return a.done < b.done end
		if a.total ~= b.total then return a.total < b.total end
		return a.index < b.index
	end)
	local result = {}
	for i, row in ipairs(scored) do result[i] = row.hero end
	return result
end

function event.waiting()
	return ui.auto_pick:Get() and ui.farm:Get() and gc.inventory and not gc.inventory.done and now() < gc.asked_at + 2.5
end

local function ask_event_points()
	return event.request("points", true)
end
routines.ask_points = event.request
ui.farm:SetCallback(function()
	gc.inventory, gc.tokens = nil, nil
	if ui.farm:Get() and ui.auto_pick:Get() then
		if gc.known then event.request("inventory") else ask_event_points() end
	end
end)

scope.event = event
scope.ask_event_points = ask_event_points
end
