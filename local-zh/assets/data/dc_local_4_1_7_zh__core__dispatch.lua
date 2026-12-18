return function(scope)
local modules, tick = scope.modules, scope.routines

-- One handler per callback name, calling each module's in turn.
-- The answer goes back to Umbrella as the modules gave it: `false` from any module wins (it cancels the
-- order / mutes the message), otherwise `true` if a module said so (OnPrepareUnitOrders and OnGCMessage
-- are documented to return a boolean), otherwise nothing.
local suite = {}
local __names = {}
for _, m in ipairs(modules) do
	for key, value in pairs(m[2]) do
		if type(value) == "function" and key:sub(1, 2) == "On" then __names[key] = true end
	end
end
-- Cache lifetime is the actual update, even if a host has no frame counter,
-- repeats a frame after pausing, or starts a new match at the same tick.
local generation = 0
local function new_snapshot()
	generation = generation + 1
	tick.frame,tick.empty_slots,tick.side_check,tick.live_indices = generation,{},nil,{}
end
-- End of match can also be a manual exit or a server timeout. Do not
-- touch Panorama during teardown. Only the four periodic handlers pause.
local function dashboard_ready()
	local p = Panorama.GetPanelByName("DotaDashboard", false)
	return p and p:IsValid() and p:IsVisible()
end
-- A request can fail while still connected. Only OnGameEnd confirms teardown.
local ended = false
local function resume_target()
	local playing = Engine.IsInGame()
	if playing == false then
		if dashboard_ready() then return "dashboard" end
	elseif playing == true then
		local state = GameRules.GetGameState()
		local gs = Enum.GameState
		if state == nil then return end
		if not ended and state == (scope.STATE_POST_GAME or gs.DOTA_GAMERULES_STATE_POST_GAME) then
			return "retry"
		end
		if state == gs.DOTA_GAMERULES_STATE_HERO_SELECTION
			or state == gs.DOTA_GAMERULES_STATE_STRATEGY_TIME
			or state == gs.DOTA_GAMERULES_STATE_PRE_GAME
			or state == gs.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then return "match" end
	end
end
local function reset_wait(t)
	tick.leaving_at, tick.exit_poll_at = t, nil
	tick.dash_since, tick.exit_target = nil, nil
end
local function begin_exit(t)
	ended = true
	reset_wait(t)
	Log.Write("[DC-Guard] OnGameEnd: pause UI")
end
function tick.wait_for_dashboard(t)
	local start = tick.leaving_at
	if not start then return false end
	if t < start then reset_wait(t); return true end
	if t - start < 2.5 or t < (tick.exit_poll_at or 0) then return true end
	local gap = tick.exit_poll_at and t - tick.exit_poll_at > 0.6
	tick.exit_poll_at = t + 0.2
	local ok, target = pcall(resume_target)
	if not ok or not target then
		tick.dash_since, tick.exit_target = nil, nil
		return true
	end
	if gap or target ~= tick.exit_target then
		tick.exit_target, tick.dash_since = target, t
		return true
	end
	if t - tick.dash_since < 0.75 then return true end
	ended = false
	reset_wait(nil)
	Log.Write("[DC-Guard] resume UI: " .. target)
	return false
end
Log.Write("[DC-Guard] postgame v1 loaded")

local __err_at = {}
-- Time per handler: one call over 50 ms is written to the log (once in 5 s each), and so is a handler that
-- took more than a tenth of the time over 5 s in all (many cheap calls). Which module slows the game had
-- to be guessed until the eighteenth test (the shop at 1 FPS).
local __perf = {slow_at = {}, busy = {}, calls = {}, from = os.clock()}
for name in pairs(__names) do
	local handlers, count = {}, 0
	for _, m in ipairs(modules) do
		if type(m[2][name]) == "function" then
			count = count + 1
			handlers[count] = {m[1] .. "." .. name, m[2][name]}
		end
	end
	local ui_tick=name=="OnUpdate" or name=="OnUpdateEx" or name=="OnFrame" or name=="OnDraw"
	suite[name] = function(...)
		if name == "OnGameEnd" then begin_exit(os.clock()) end
		if ui_tick and tick.leaving_at and tick.wait_for_dashboard(os.clock()) then return end
		local result
		local nested = name == "OnUpdate" and tick.frame ~= nil
		if name == "OnUpdate" then
			new_snapshot()
		elseif name == "OnEntityCreate" or name == "OnEntityDestroy" or name == "OnNpcDying"
			or name == "OnGameEnd" then
			-- Entity handles and indices can be recycled inside an order callback.
			if tick.frame then new_snapshot() else tick.empty_slots,tick.side_check=nil,nil end
		end
		for i = 1, count do
			if ui_tick and tick.leaving_at then break end
			local pair = handlers[i]
			local t0 = os.clock()
			local ok, r = pcall(pair[2], ...)
			local key, dt = pair[1], os.clock() - t0
			__perf.busy[key] = (__perf.busy[key] or 0) + dt
			__perf.calls[key] = (__perf.calls[key] or 0) + 1
			if dt > 0.05 and t0 >= (__perf.slow_at[key] or 0) then
				__perf.slow_at[key] = t0 + 5
				Log.Write(string.format("[DarkCarnival] slow: %s took %.0f ms", key, dt * 1000))
			end
			if t0 - __perf.from >= 5 then
				local span = t0 - __perf.from
				for k, total in pairs(__perf.busy) do
					if total > span * 0.1 then
						Log.Write(string.format("[DarkCarnival] busy: %s %.0f ms over %.0f s (%d calls)", k, total * 1000, span,
							__perf.calls[k] or 0))
					end
				end
				__perf.busy, __perf.calls, __perf.from = {}, {}, t0
			end
			if not ok then
				-- the same error every frame would flood the log: one line per handler every 5 seconds
				local t = os.clock()
				if t >= (__err_at[pair[1]] or 0) then
					__err_at[pair[1]] = t + 5
					Log.Write("[DarkCarnival] Error in " .. pair[1] .. " [int3re " .. tostring(scope.DC_VERSION) .. "] " .. tostring(r))
				end
			elseif r == false then
				result = false
			elseif r == true and result == nil then
				result = true
			end
		end
		if name == "OnUpdate" then
			if nested then new_snapshot()
			else tick.frame, tick.empty_slots, tick.side_check, tick.live_indices = nil, nil, nil, nil end
		end
		return result
	end
end

return suite
end
