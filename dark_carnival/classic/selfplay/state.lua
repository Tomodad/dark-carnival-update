return function(scope)
local shared, ui = scope.shared, scope.ui

--#region State
local TAG = "dc_selfplay"
local ORDER = Enum.UnitOrder
local ISSUER = Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
local NPC_PREFIX = "npc_dota_dark_carnival_funhouse_event_npc_"
local SHOPKEEPER = NPC_PREFIX .. "funhouse_shopkeeper"
local PLATE = "modifier_dark_carnival_pressure_plate_standing"

local run = {
	on = false,
	task = "off", detail = nil,
	next_think = 0, next_order = 0, last_move = nil,
	-- server events
	arrow = nil, hints = {}, dialog = nil,
	-- airlock bookkeeping, reset when a stage starts
	talked = {}, visits = {}, npc_tried = {}, train_blocked = {}, plate_try = 0, plate_spot = nil, plate_since = 0, airlock = nil,
	old_npcs = {}, old_airlocks = {}, old_npc_pts = {}, old_al_pts = {},
	bad_airlocks = {}, entry_airlocks = {}, bad_airlock_npcs = {}, cur_airlock_seen = {npcs = {}, als = {}},
	-- read from the hud
	objectives = {}, in_airlock = false, encounter = "",
}

-- the shared clock (dc_shared): game time that doesn't start over with a new match
local now = shared.now

local function in_mode()
	return Engine.IsInGame() and shared.level() == "camp"
end

local function log(...)
	if not ui.debug:Get() then return end
	local parts = {"[SelfPlay]", string.format("%.1f", GameRules.GetGameTime())}
	for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
	-- Log.Write lands in the cheat's debug.log, where a test match can be read afterwards
	Log.Write(table.concat(parts, " "))
end

local function set_task(task, detail)
	if task ~= run.task or detail ~= run.detail then
		local t_now = now()
		local is_combat_flip = (task == "fight" or task == "approach" or task == "evade" or task == "kite" or task == "hold")
			and (run.task == "fight" or run.task == "approach" or run.task == "evade" or run.task == "kite" or run.task == "hold")
		if not is_combat_flip or (t_now - (run.last_cflip_log or 0)) >= 0.85 then
			log("task", task, detail or "")
			if is_combat_flip then run.last_cflip_log = t_now end
		end
	end
	run.task, run.detail = task, detail
end

scope.ORDER = ORDER
scope.log = log
scope.run = run
scope.in_mode = in_mode
scope.TAG = TAG
scope.now = now
scope.set_task = set_task
scope.ISSUER = ISSUER
scope.SHOPKEEPER = SHOPKEEPER
scope.PLATE = PLATE
scope.NPC_PREFIX = NPC_PREFIX
end
