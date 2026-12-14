return function(scope)
local Config = scope.Config
local run, now, SHOPKEEPER, set_task = scope.run, scope.now, scope.SHOPKEEPER, scope.set_task
local hud_panel, shared, net, move_to = scope.hud_panel, scope.shared, scope.net, scope.move_to
local NPC_PREFIX, log, wants = scope.NPC_PREFIX, scope.log, scope.wants

--#region Dialogs
-- dc_build writes "entindex:option" for the dialog it is showing advice on
local function published_pick(entindex)
	local text = Config.ReadString("dc_shared", "npc_pick", "")
	local idx, option = text:match("^(%-?%d+):(%-?%d+)$")
	if tonumber(idx) == entindex then return tonumber(option) end
	return nil
end

-- dc_build also writes "entindex:i,j,..." with the options that do something (not "Leave", not a
-- giveaway): the first of them this NPC hasn't been given yet
local function untried_option(entindex)
	local text = Config.ReadString("dc_shared", "npc_doing", "")
	local idx, list = text:match("^(%-?%d+):([%d,]+)$")
	if tonumber(idx) ~= entindex then return nil end
	local tried = run.npc_tried[entindex] or {}
	for option in list:gmatch("%d+") do
		local n = tonumber(option)
		if n and not tried[n] then return n end
	end
	return nil
end

-- True while a dialog holds us.
local function handle_dialog(hero)
	local d = run.dialog
	if not d then return false end
	local t = now()
	if d.npc == SHOPKEEPER then
		set_task("shop")
		-- If the shop HUD already closed (e.g. missed interact_event_npc_response or manual Esc), release immediately
		local ui_root = hud_panel("CustomUIRoot")
		local ok_so, shop_vis = false, true
		if ui_root then ok_so, shop_vis = pcall(ui_root.HasClass, ui_root, "ShopIsOpen") end
		if ok_so and not shop_vis and t - d.opened > 2.2 then
			shared.shop_entindex = nil
			run.dialog = nil
			run.shop_closed = t
			return false
		end
		-- buying is the Build Helper's job: close once it says it is done (accept "-1" fallback from recover_dialog).
		-- Allow up to 54s while Build Helper is actively buying/rerolling/socketing (late-game 10k+ pre-boss shopping!).
		local sd = Config.ReadString("dc_shared", "shop_done", "")
		local done = sd ~= "" and (sd == tostring(d.entindex) or sd == "-1")
		local shop_busy = shared.shop_active_at and (os.clock() - shared.shop_active_at < 9.0)
		local shop_limit = shop_busy and 54 or 26
		if (done and t - d.opened > 1.2) or t - d.opened > shop_limit then
			net.pick_option(0, d.entindex)
			run.shop_finishes = run.shop_finishes or {}
			run.shop_finishes[d.entindex] = (run.shop_finishes[d.entindex] or 0) + 1
			Config.WriteString("dc_shared", "shop_done", "")
			shared.shop_entindex = nil
			run.dialog = nil
			run.shop_closed = t
			-- Close lingering shop overlay via gentle step if the server ignores option 0
			local hpos = Entity.GetAbsOrigin(hero)
			move_to(hpos + Vector(140, 0, 0), false)
		end
		return true
	end
	set_task("talk", d.npc:gsub("^" .. NPC_PREFIX, ""))
	if d.picked then
		-- the NPCs that work on an item ask which one after the pick: stay while that is answered
		local works_on_item = d.npc:find("ditto", 1, true) or d.npc:find("augment_", 1, true) or d.npc:find("doozy", 1, true)
		if t - d.picked > (works_on_item and 3.5 or 1.5) then
			run.dialog = nil
			run.last_dialog_end = t
		end
		return true
	end
	local safe_only = d.npc:find("scrappy", 1, true) ~= nil or d.npc:find("life_broker", 1, true) ~= nil
	local pick = published_pick(d.entindex)
	-- Special signal -1 from Build Helper: option 0 looked destructive (e.g. Scrappy item card) and
	-- no safe Leave button was found — step away without picking so we never destroy gear/lives.
	if pick == -1 and t - d.opened > 0.7 then
		log("pick safe walk-away", d.npc)
		run.talked[d.entindex] = "walked"
		run.last_dialog_end = t
		local pos = Entity.GetAbsOrigin(hero)
		move_to(pos + Vector(260, 0, 0), false)
		run.dialog = nil
		return true
	end
	-- For Scrappy / Life Broker, prefer dismissing with option 0 only when Build Helper published it,
	-- or after waiting briefly on revisit (in Dark Carnival event_option_id 0 is LEAVE/EXIT).
	if not pick and safe_only and t - d.opened > (d.visit > 1 and 1.2 or 1.8) then
		pick = 0
	end
	-- No advice for this NPC (or the advice was taken before): an option that does something, one this
	-- NPC hasn't had from us yet, rather than walking away. The stage's "talk to" counts as soon as the
	-- dialog opens, so whether the stage still asks for it says nothing about the reward: in the first
	-- test the hero walked away from Zappy (the advice looked for an option Zappy didn't offer) while
	-- the teammates took his lightning. Option 0 is only the last resort: the event makes it "Leave".
	local tried = run.npc_tried[d.entindex]
	if not safe_only and (not pick or (tried and tried[pick])) and t - d.opened > 1.0 then
		pick = untried_option(d.entindex) or pick
	end
	if not pick and not safe_only and d.visit > 1 and t - d.opened > 1.8 then pick = 0 end
	if pick and pick >= 0 and t - d.opened > 0.6 then
		log("pick", pick, d.npc)
		net.pick_option(pick, d.entindex)
		-- (an NPC that works on an item asks which one in the socket window: dc_build answers it)
		shared.npc_pick_at = os.clock()
		d.picked = t
		run.npc_tried[d.entindex] = run.npc_tried[d.entindex] or {}
		run.npc_tried[d.entindex][pick] = true
		run.talked[d.entindex] = (safe_only and pick == 0) and "dismiss" or true
		run.last_dialog_end = t
	elseif t - d.opened > 3 then
		if not wants("TalkToEventNPC") and not wants("ClaimDoorPrize") then
			run.talked[d.entindex] = "walked"
		end
		run.last_dialog_end = t
		-- nothing worth taking: walk away, which dismisses the dialog
		local pos = Entity.GetAbsOrigin(hero)
		move_to(pos + Vector(250, 0, 0), false)
		run.dialog = nil
	end
	return true
end
--#endregion

scope.handle_dialog = handle_dialog
end
