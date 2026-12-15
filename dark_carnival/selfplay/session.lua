return function(scope)
local __hero_channel_like, run, shared, in_mode = scope.__hero_channel_like, scope.run, scope.shared, scope.in_mode
local ui, S, set_task, ACH = scope.ui, scope.S, scope.set_task, scope.ACH
local sready, optional = scope.sready, scope.optional

--#region Session and manual control
local ext = {
	ctrl_states = {},
	-- Auto-leave & safe-to-leave session state (attached here to stay well below Lua's 200-local limit)
	leave_seen_allies = {},
	leave_dc_since = {},
	leave_start_t = nil,
	leave_countdown_at = nil,
	leave_next_poll = 0,
	leave_dc_cooldown = 0,
	leave_dash_until = 0,
	leave_dash_started = 0,
	leave_dash_next = 0,
	leave_dash_gc_sent = false,
	leave_dash_safe_gc = false,
	sess_safe = false,
	sess_safe_reason = nil,
	sess_want_leave = false,
	sess_was_dc = false,
	sess_next_tick = 0,
	sess_next_leave = 0,
	sess_next_press = 0,
	sess_next_reconn = 0,
	sess_reconn_tries = 0,
	sess_leave_since = nil,
	sess_idle_since = nil,
	sess_status = nil,
}

do
	local ms = Enum.ModifierState
	if ms then
		for _, k in ipairs({
			"MODIFIER_STATE_HEXED", "MODIFIER_STATE_ROOTED",
			"MODIFIER_STATE_COMMAND_RESTRICTED", "MODIFIER_STATE_FEARED",
			"MODIFIER_STATE_TAUNTED", "MODIFIER_STATE_OUT_OF_GAME",
			"MODIFIER_STATE_INVULNERABLE",
		}) do
			local v = ms[k]
			if v ~= nil then ext.ctrl_states[#ext.ctrl_states + 1] = v end
		end
	end
end

local function hero_restricted(hero)
	if NPC.IsStunned(hero) or __hero_channel_like(hero) then return true end
	for _, st in ipairs(ext.ctrl_states) do
		if NPC.HasState(hero, st) then return true end
	end
	return false
end

function ext.reset()
	ext.leave_seen_allies = {}
	ext.leave_dc_since = {}
	ext.leave_start_t = nil
	ext.leave_countdown_at = nil
	ext.leave_next_poll = 0
	ext.leave_dc_cooldown = 0
	run.manual_until = nil
	run.bex_mobile_next = nil
	shared.shop_work = nil
	shared.dodge_until = 0
end

-- Safe-to-leave chat event handler (DOTA_UM_ChatEvent = 466 & optional OnChatEvent callback).
-- Matches both numeric enum values and protobuf3 JSON enum names.
ext.SAFE_CHAT_EVENTS = {
	[21] = true, CHAT_MESSAGE_SAFE_TO_LEAVE = true,
	[40] = true, CHAT_MESSAGE_SAFE_TO_LEAVE_ABANDONER = true,
	[48] = true, CHAT_MESSAGE_SAFE_TO_LEAVE_ABANDONER_EARLY = true,
	[82] = true, CHAT_MESSAGE_CAN_QUIT_WITHOUT_ABANDON = true,
}
ext.UNSAFE_CHAT_EVENTS = {
	[83] = true, CHAT_MESSAGE_RANKED_GAME_STILL_SCORED_LEAVERS_GET_LOSS = true,
}

function ext.on_chat_event(kind)
	if kind == nil then return end
	if not in_mode() then return end
	if ext.SAFE_CHAT_EVENTS[kind] then
		if not ext.sess_safe then
			Log.Write("[SelfPlay session] Матч Safe to Leave (chat event " .. tostring(kind) .. ")")
		end
		ext.sess_safe = true
		ext.sess_safe_reason = "chat:" .. tostring(kind)
	elseif ext.UNSAFE_CHAT_EVENTS[kind] then
		-- Note: event 83 is ranked-only ("still scored"); log and ignore only outside scored PvE wait
		if ext.sess_safe then
			Log.Write("[SelfPlay session] Получено chat event 83 (still scored); снимаем флаг safe до проверки DOTAPlay")
		end
		ext.sess_safe = false
	end
end

function ext.set_session_status(text)
	if ext.sess_status == text then return end
	ext.sess_status = text
	if ui.leave_status then
		pcall(function() ui.leave_status:ForceLocalization(S.session_lbl .. text) end)
	end
end

function ext.activate_play_btn(play, id)
	if not (play and Engine and Engine.RunScript) then return false end
	local js = "(function(){var b=$('#" .. id .. "');if(b&&b.IsValid&&b.IsValid()&&b.visible!==false&&b.enabled!==false){$.DispatchEvent('Activated',b,'mouse');return;}var c=$.GetContextPanel();if(c&&c.FindChildTraverse){var p=c.FindChildTraverse('" .. id .. "');if(p&&p.IsValid&&p.IsValid()&&p.visible!==false&&p.enabled!==false){$.DispatchEvent('Activated',p,'mouse');}}})();"
	local ok = pcall(Engine.RunScript, js, play)
	return ok == true
end

function ext.confirm_safe_leave_popup(allow_abandon_btn)
	if not (Panorama and Engine and Engine.RunScript) then return end
	local ok_p, dash = pcall(Panorama.GetPanelByName, "DotaDashboard", false)
	if not (ok_p and dash) then return end
	local btn_list = allow_abandon_btn
		and '["LeaveButton","OKButton","ConfirmButton","SubmitButton","AbandonButton"]'
		or '["LeaveButton","OKButton","ConfirmButton","SubmitButton"]'
	local js = "(function(){var r=$.GetContextPanel();if(!r||!r.FindChildTraverse)return;var pm=r.FindChildTraverse('PopupManager');if(!pm)return;var ids=" .. btn_list .. ";for(var i=0;i<ids.length;i++){var b=pm.FindChildTraverse(ids[i]);if(b&&b.IsValid&&b.IsValid()&&b.visible&&b.enabled!==false&&b.actuallayoutwidth>2&&b.actuallayoutheight>2){$.DispatchEvent('Activated',b,'mouse');return;}}})();"
	pcall(Engine.RunScript, js, dash)
end

-- Auto-leave when match is Safe to Leave OR when teammates abandon/disconnect (prevents standing AFK all night).
-- Modes: 0=Off, 1=Alone (all left), 2=2+ left, 3=Any (1+) left.
function ext.check_auto_leave(hero, t)
	if not ui.enable:Get() or not run.on then
		ext.leave_countdown_at = nil
		return false
	end
	if in_mode() then ext.sess_was_dc = true end

	-- 1) Official Safe-to-Leave chat event (fast 5s countdown, can be cancelled with Pause key)
	local safe_on = ui.safe_leave and ui.safe_leave:Get()
	if safe_on and ext.sess_safe then
		if not ext.leave_countdown_at then
			ext.leave_countdown_at = t + 5
			ext.leave_dash_safe_gc = false
			Log.Write("[SelfPlay session] Safe to Leave — выход через 5с (нажмите паузу для отмены).")
		end
	else
		-- 2) Teammate abandon / prolonged disconnect check
		local mode = ui.auto_leave and ui.auto_leave:Get() or 0
		if mode == 0 then
			if not ext.hopeless_at then
				ext.leave_countdown_at = nil
				return false
			end
		end
		if not ext.leave_start_t then ext.leave_start_t = t end
		if mode ~= 0 and t >= (ext.leave_next_poll or 0) then
			ext.leave_next_poll = t + 1.5
			local lp = Players.GetLocal()
			local my_team = hero and Entity.GetTeamNum(hero) or (lp and Entity.GetTeamNum(lp))
			if my_team and Players and Players.GetAll and Player and Player.GetPlayerData then
				local ok_all, plist = pcall(Players.GetAll)
				if ok_all and type(plist) == "table" then
					local seen = ext.leave_seen_allies
					local dc_since = ext.leave_dc_since
					local dc_wait = ui.leave_dc_wait and ui.leave_dc_wait:Get() or 240
					local total, left_cnt, abandoned_cnt = 0, 0, 0
					for _, p in ipairs(plist) do
						if p ~= lp then
							local ok_tm, pteam = pcall(Entity.GetTeamNum, p)
							if ok_tm and pteam == my_team then
								local ok_pd, pd = pcall(Player.GetPlayerData, p)
								if ok_pd and type(pd) == "table" and pd.valid ~= false and not pd.fakeClient then
									local ok_id, pid = pcall(Player.GetPlayerID, p)
									local key = (ok_id and pid ~= nil) and pid or Entity.GetIndex(p)
									-- DOTAConnectionState_t: 2=CONNECTED, 3=DISCONNECTED, 4=ABANDONED, 5=LOADING, 6=FAILED
									local cs = tonumber(pd.connectionState) or 0
									if cs == 2 or cs == 3 or cs == 4 or cs == 6 then
										seen[key] = true
									end
									if seen[key] then
										total = total + 1
										if cs == 4 or cs == 6 then
											left_cnt = left_cnt + 1
											abandoned_cnt = abandoned_cnt + 1
											dc_since[key] = nil
										elseif cs == 3 then
											if not dc_since[key] then dc_since[key] = t end
											if t - dc_since[key] >= dc_wait then
												left_cnt = left_cnt + 1
											end
										else
											dc_since[key] = nil
										end
									end
								end
							end
						end
					end
					-- Only arm after 45s in match and when we actually started with at least 1 human teammate
					local need = (mode == 1 and total) or (mode == 2 and 2) or 1
					local triggered = (t - ext.leave_start_t >= 45) and total >= 1 and left_cnt >= need
					if triggered then
						ext.leave_dash_safe_gc = (total >= 1 and abandoned_cnt >= total)
						if abandoned_cnt >= 1 and safe_on then
							-- Official teammate Abandon in Dark Carnival usually flips match Safe to Leave
							ext.sess_safe = true
							ext.sess_safe_reason = "ally_abandon"
						end
						if not ext.leave_countdown_at then
							ext.leave_countdown_at = t + 15
							Log.Write(string.format(
								"[SelfPlay] Авто-выход через 15с: вышли %d/%d союзников (abandon=%d). Нажмите паузу для отмены.",
								math.floor(left_cnt), math.floor(total), math.floor(abandoned_cnt)))
						end
					elseif ext.leave_countdown_at then
						Log.Write("[SelfPlay] Авто-выход отменён: союзник вернулся в игру.")
						ext.leave_countdown_at = nil
					end
				end
			end
		end
	end
	if ext.leave_countdown_at then
		local rem = math.ceil(ext.leave_countdown_at - t)
		if rem <= 0 then
			ext.leave_countdown_at = nil
			ext.hopeless_at = nil
			if t < (ext.leave_dc_cooldown or 0) then return true end
			ext.leave_dc_cooldown = t + 10
			local real_now = os.clock()
			ext.sess_want_leave = (ui.leave_abandon == nil or ui.leave_abandon:Get())
			ext.sess_leave_since = nil
			ext.sess_next_press = 0
			ext.sess_next_leave = real_now + 10
			ext.leave_dash_started = real_now
			ext.leave_dash_until = real_now + 35
			ext.leave_dash_gc_sent = false
			Log.Write(string.format("[SelfPlay session] Выполняем disconnect (safe=%s, reason=%s).",
				tostring(ext.sess_safe), tostring(ext.sess_safe_reason or "allies_left")))
			shared.tg_safe_leave = true
			if Engine and Engine.ExecuteCommand then
				pcall(Engine.ExecuteCommand, "disconnect")
			end
			return true
		end
		set_task("leaving", math.max(1, rem))
	end
	return false
end

-- Runs BOTH in-game AND on the main menu (called from OnUpdateEx!).
-- Uses DOTAPlay Panorama classes (Connecting / CanReconnect / CanSafeLeaveGame / CanAbandonGame):
--   - Presses SafeLeaveButton ONLY when CanSafeLeaveGame is set and CanAbandonGame is NOT set!
--   - If Safe Leave is not offered within 20s while CanReconnect is visible -> auto-reconnects to avoid penalty/LP.
--   - Also auto-reconnects on unexpected disconnects from Dark Carnival with exponential backoff (5->60s).
-- Red connection-problem banner / frozen-client watchdog:
-- Source 2 sometimes pops the red "WARNING: Connection Problem / Auto-disconnect" banner for ~3s,
-- then hides the timer while the client stays completely desynced (particles keep rendering, hero stops
-- moving or GameRules.GetGameTime() stops advancing). Runs in OnUpdateEx so it catches freezes even if
-- OnUpdate stalls! If detected for >= 10s, cleanly disconnects so Auto Reconnect jumps straight back in.
function ext.scan_red_disconnect_banner()
	if not (Panorama and Panorama.GetPanelByName) then return false end
	local ok_h, hud = pcall(Panorama.GetPanelByName, "DotaHud", false)
	if not (ok_h and hud) then return false end
	local function pcall1(fn, ...) local ok, r = pcall(fn, ...); return ok and r or nil end
	local seen, nodes = {}, 0
	local function walk(p, d)
		if not p or d > 9 or seen[p] or nodes > 260 then return false end
		seen[p] = true
		nodes = nodes + 1
		if not pcall1(p.IsValid, p) or pcall1(p.IsVisible, p) == false then return false end
		local pid = (pcall1(p.GetID, p) or ""):lower()
		if pid:find("connectionproblem", 1, true) or pid:find("disconnectwarning", 1, true)
			or pid:find("autodisconnect", 1, true) or pid:find("netdisconnect", 1, true) then
			local ok_b, b = pcall(p.GetBounds, p)
			if not ok_b or not b or ((b.w or 0) >= 10 and (b.h or 0) >= 10) then return true end
		end
		if pcall1(p.GetPanelType, p) == "Label" then
			local txt = pcall1(p.GetText, p)
			if type(txt) == "string" and #txt >= 8 and #txt <= 140 then
				local lo = (ACH and ACH.utf8_lower) and ACH.utf8_lower(txt) or txt:lower()
				if lo:find("auto-disconnect", 1, true) or lo:find("connection problem", 1, true)
					or lo:find("проблем", 1, true) and lo:find("соедин", 1, true)
					or lo:find("автоотключ", 1, true) or lo:find("отключ", 1, true) and lo:find("сек", 1, true) then
					local ok_b, b = pcall(p.GetBounds, p)
					if not ok_b or not b or ((b.w or 0) >= 10 and (b.h or 0) >= 10) then return true end
				end
			end
		end
		local n = pcall1(p.GetChildCount, p) or 0
		for i = 0, n - 1 do
			local ch = pcall1(p.GetChild, p, i)
			if ch and walk(ch, d + 1) then return true end
		end
		return false
	end
	return walk(hud, 0)
end

function ext.check_connection_freeze(rt)
	if not (ui.auto_reconnect and ui.auto_reconnect:Get()) then return false end
	if not (ui.enable and ui.enable:Get() and run.on and in_mode()) then return false end
	if rt < (ext.freeze_dc_cd or 0) then return false end
	-- Only check connection freeze during active GAME_IN_PROGRESS (never during loading screen, hero pick, or victory post-game!)
	local ok_st, gs_now = pcall(GameRules.GetGameState)
	local gs_prog = (Enum.GameState and Enum.GameState.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS) or 5
	if not ok_st or gs_now ~= gs_prog then
		ext.freeze_gt, ext.freeze_gt_t, ext.freeze_pos, ext.freeze_pos_t, ext.freeze_banner_t = nil, nil, nil, nil, nil
		return false
	end
	if GameRules and GameRules.IsPaused then
		local ok_p, paused = pcall(GameRules.IsPaused)
		if ok_p and paused then
			ext.freeze_gt, ext.freeze_gt_t, ext.freeze_pos, ext.freeze_pos_t = nil, nil, nil, nil
			return false
		end
	end

	-- 1) Check GameRules.GetGameTime() freeze (most reliable signal of client desync!)
	local ok_g, gt = pcall(GameRules.GetGameTime)
	local gt_frozen_s = 0
	if ok_g and type(gt) == "number" and gt > 10 then
		if not ext.freeze_gt or math.abs(gt - ext.freeze_gt) > 0.02 then
			ext.freeze_gt = gt
			ext.freeze_gt_t = rt
		else
			gt_frozen_s = rt - (ext.freeze_gt_t or rt)
		end
	end

	-- 2) Scan for the red "Connection Problem / Auto-disconnect" banner every 2s
	if rt >= (ext.freeze_banner_next or 0) then
		ext.freeze_banner_next = rt + 2.0
		if ext.scan_red_disconnect_banner() then
			if not ext.freeze_banner_t or (rt - ext.freeze_banner_t) > 15 then
				Log.Write("[SelfPlay session] Замечена красная плашка разрыва соединения — следим за движением героя (10с)...")
				if shared.think_log then
					shared.think_log("NET", "red_banner", "Обнаружена красная плашка реконнекта — проверяю зависание героя (10с)", 4.0)
				end
			end
			ext.freeze_banner_t = rt
		end
	end
	local banner_recent = ext.freeze_banner_t and (rt - ext.freeze_banner_t) <= 28.0

	-- 3) If red banner appeared recently, track whether our living hero is stuck/immobile for 10s
	local hero_stuck_s = 0
	local hero = Heroes and Heroes.GetLocal and Heroes.GetLocal() or nil
	if banner_recent and hero and Entity.IsEntity(hero) and Entity.IsAlive(hero)
		and not run.in_airlock and not run.dialog and not sready.has_ready_mod(hero)
		and not __hero_channel_like(hero) and not NPC.IsStunned(hero)
		and run.task ~= "plate" and run.task ~= "hold" and run.task ~= "backstage" then
		local hp = Entity.GetAbsOrigin(hero)
		if not ext.freeze_pos or (hp - ext.freeze_pos):Length2D() > 32 then
			ext.freeze_pos = hp
			ext.freeze_pos_t = rt
		else
			hero_stuck_s = rt - (ext.freeze_pos_t or rt)
		end
	else
		ext.freeze_pos, ext.freeze_pos_t = nil, nil
	end

	local why = nil
	if gt_frozen_s >= 10.0 then
		why = string.format("gametime_frozen_%.0fs", gt_frozen_s)
	elseif banner_recent and hero_stuck_s >= 10.0 then
		why = string.format("red_banner+hero_stuck_%.0fs", hero_stuck_s)
	end
	if why then
		ext.freeze_dc_cd = rt + 45.0
		ext.freeze_gt, ext.freeze_gt_t, ext.freeze_pos, ext.freeze_pos_t, ext.freeze_banner_t = nil, nil, nil, nil, nil
		ext.sess_was_dc = true
		ext.sess_want_leave = false
		ext.sess_safe = false
		ext.sess_next_reconn = 0
		Log.Write("[SelfPlay session] Обнаружено зависание соединения (" .. why .. ") — делаю disconnect для авто-реконнекта!")
		if shared.think_log then
			shared.think_log("NET", "freeze_dc", "Зависание клиента (" .. why .. ") -> disconnect + авто-реконнект!", 5.0)
		end
		if Engine and Engine.ExecuteCommand then
			pcall(Engine.ExecuteCommand, "disconnect")
		end
		ext.set_session_status(S.sess.reconnecting)
		return true
	end
	return false
end

function ext.tick_session()
	local rt = os.clock()
	if rt < (ext.sess_next_tick or 0) then return end
	ext.sess_next_tick = rt + 1.0

	local in_game = Engine and Engine.IsInGame and Engine.IsInGame()
	if in_game then
		if in_mode() then ext.sess_was_dc = true end
		ext.sess_reconn_tries, ext.sess_idle_since, ext.sess_leave_since = 0, nil, nil
		if ext.check_connection_freeze(rt) then return end
		if in_mode() and ext.sess_safe and ui.enable and ui.enable:Get() and run.on
			and ui.safe_leave and ui.safe_leave:Get() and not ext.leave_countdown_at
			and rt >= (ext.sess_next_leave or 0) then
			-- Backup trigger in case OnUpdate didn't run the disconnect while paused/transitioning
			ext.sess_next_leave = rt + 10
			ext.sess_want_leave = (ui.leave_abandon == nil or ui.leave_abandon:Get())
			ext.leave_dash_started = rt
			ext.leave_dash_until = rt + 35
			Log.Write("[SelfPlay session] Safe to Leave (backup): выполняем disconnect.")
			pcall(Engine.ExecuteCommand, "disconnect")
			ext.set_session_status(S.sess.leaving)
			return
		end
		ext.set_session_status((in_mode() and ext.sess_safe) and S.sess.in_safe or S.sess.in_match)
		return
	end

	-- Only automate DOTAPlay SafeLeave/Reconnect for our own Dark Carnival sessions (never touch regular ranked!)
	local want_leave_flag = (ext.sess_want_leave or (ext.sess_safe and ui.safe_leave and ui.safe_leave:Get()))
		and (ui.leave_abandon == nil or ui.leave_abandon:Get())
	if not ext.sess_was_dc and not want_leave_flag then
		ext.set_session_status(S.sess.idle)
		return
	end

	local ok_pl, play = pcall(function() return Panorama and Panorama.GetPanelByName("DOTAPlay", true) end)
	if not (ok_pl and play) then
		ext.set_session_status(S.sess.waiting_play)
		return
	end
	local function has_cls(cls)
		local ok, v = pcall(function() return play:IsValid() and play:HasClass(cls) end)
		return ok and v == true
	end
	if has_cls("Connecting") then
		ext.sess_idle_since = nil
		ext.set_session_status(S.sess.reconnecting)
		return
	end

	local can_reconnect = has_cls("CanReconnect")
	local can_abandon = has_cls("CanAbandonGame")
	local can_safe_leave = has_cls("CanSafeLeaveGame") and not can_abandon
	if can_reconnect or can_safe_leave then ext.sess_idle_since = nil end

	-- 1) Strictly safe leave via DOTAPlay's SafeLeaveButton (never presses Abandon!)
	if want_leave_flag and can_safe_leave then
		if rt >= (ext.sess_next_press or 0) then
			ext.sess_next_press = rt + 4.0
			Log.Write("[SelfPlay session] Нажимаем SafeLeaveButton (CanSafeLeaveGame, без штрафа).")
			ext.confirm_safe_leave_popup(false)
			ext.activate_play_btn(play, "SafeLeaveButton")
		else
			-- Confirm popup quickly on the next 1s tick if SafeLeaveButton opened a confirmation dialog
			ext.confirm_safe_leave_popup(false)
		end
		ext.set_session_status(S.sess.leaving)
		return
	end

	-- 2) Custom-game fallback ONLY when every single teammate already had official Abandon (connectionState==4/6)
	-- and DOTAPlay didn't flag CanAbandonGame (or after waiting 14s on post-disconnect menu)
	if want_leave_flag and ext.leave_dash_safe_gc and not can_abandon and rt >= (ext.sess_next_press or 0) then
		ext.sess_next_press = rt + 4.0
		ext.confirm_safe_leave_popup(false)
		ext.activate_play_btn(play, "SafeLeaveButton")
		ext.activate_play_btn(play, "LeaveGameButton")
		ext.set_session_status(S.sess.leaving)
		return
	end

	-- 3) CanReconnect visible while Safe Leave is NOT offered: wait up to 20s, then auto-reconnect to prevent LP/penalty!
	if can_reconnect then
		if want_leave_flag then
			ext.sess_leave_since = ext.sess_leave_since or rt
			local waited = rt - ext.sess_leave_since
			if waited < 20 then
				-- Also confirm any already-open non-abandon leave modal just in case
				ext.confirm_safe_leave_popup(false)
				ext.set_session_status(string.format(S.sess.waiting_safe, math.max(1, math.ceil(20 - waited))))
				return
			end
			Log.Write("[SelfPlay session] Safe Leave не появился за 20с (can_abandon=" .. tostring(can_abandon) .. ") — возвращаемся в матч, чтобы избежать штрафа!")
			ext.sess_want_leave, ext.sess_safe, ext.sess_leave_since = false, false, nil
			ext.leave_dash_until, ext.leave_dash_safe_gc = 0, false
		end
		if not (ui.auto_reconnect and ui.auto_reconnect:Get()) then
			ext.set_session_status(S.sess.dc_off)
			return
		end
		if rt >= (ext.sess_next_reconn or 0) then
			ext.sess_reconn_tries = (ext.sess_reconn_tries or 0) + 1
			local delay = math.min(60, 5 * (2 ^ math.min(ext.sess_reconn_tries - 1, 4)))
			ext.sess_next_reconn = rt + delay
			Log.Write(string.format("[SelfPlay session] Попытка реконнекта #%d (след. через %ds).",
				math.floor(ext.sess_reconn_tries), math.floor(delay)))
			ext.activate_play_btn(play, "ReconnectButton")
		end
		ext.set_session_status(string.format(S.sess.reconnect_try, math.floor(math.max(1, ext.sess_reconn_tries or 1))))
		return
	end

	-- 4) Back on clean main menu (left match cleanly or game ended): reset session after 5s idle
	ext.sess_idle_since = ext.sess_idle_since or rt
	if rt >= ext.sess_idle_since + 5 then
		ext.sess_safe, ext.sess_safe_reason, ext.sess_want_leave = false, nil, false
		ext.sess_leave_since, ext.sess_reconn_tries, ext.sess_next_reconn, ext.sess_next_press = nil, 0, 0, 0
		ext.leave_dash_until, ext.leave_dash_safe_gc, ext.leave_dash_gc_sent = 0, false, false
		ext.sess_was_dc = false
	end
	ext.set_session_status(S.sess.idle)
end

-- Smooth native client-side camera hold (+dota_camera_center_on_hero / -dota_camera_center_on_hero)
-- without per-frame Engine.LookAt teleporting. Sends console commands strictly on state transitions
-- or when a cutscene / boss intro / external camera takeover detaches the camera from the hero.
ext.cam_held = false

function ext.update_camera(hero)
	local enabled = ui.enable and ui.enable:Get() and run.on and ui.lock_camera and ui.lock_camera:Get() and in_mode()
	local k_m3 = Enum and Enum.ButtonCode and Enum.ButtonCode.KEY_MOUSE3
	local holding_pan = k_m3 ~= nil and Input and Input.IsKeyDown and Input.IsKeyDown(k_m3)
	local target = enabled and not holding_pan and Engine and Engine.IsInGame() and (hero or Heroes.GetLocal()) or nil
	local hold = target ~= nil and target ~= false and Entity.IsEntity(target) and Entity.IsAlive(target)
	if hold and ext.cam_held then
		-- Cutscenes (e.g. final boss Cogliacci intro / phase-2 transform) take over Dota's client camera
		-- and drop +dota_camera_center_on_hero while the hero stays alive. Detect off-center camera drift
		-- or exit from cutscene command-restriction and run a clean 2-tick release -> re-press (- then +).
		local tc = os.clock()
		local off_center = false
		if Render and Render.WorldToScreen and Render.ScreenSize then
			local ok_p, hpos = pcall(Entity.GetAbsOrigin, target)
			local ok_s, scr = pcall(Render.ScreenSize)
			if ok_p and hpos and ok_s and scr and scr.x and scr.y and scr.x > 100 and scr.y > 100 then
				local ok_w, sp, vis = pcall(Render.WorldToScreen, hpos)
				if ok_w then
					if not vis or not sp
						or math.abs(sp.x - scr.x * 0.5) > scr.x * 0.18
						or math.abs(sp.y - scr.y * 0.5) > scr.y * 0.22 then
						off_center = true
					end
				end
			end
		end
		local locked_now = false
		if NPC and optional.commandRestricted then
			local ok_r, r = pcall(optional.commandRestricted, target)
			if ok_r and r then locked_now = true end
		end
		local cutscene_ended = false
		if locked_now then
			ext.cam_cutscene_since = ext.cam_cutscene_since or tc
		elseif ext.cam_cutscene_since then
			if tc - ext.cam_cutscene_since >= 1.8 then cutscene_ended = true end
			ext.cam_cutscene_since = nil
		end
		if off_center then
			ext.cam_drift_since = ext.cam_drift_since or tc
		else
			ext.cam_drift_since = nil
		end
		local need_reattach = cutscene_ended or (ext.cam_drift_since ~= nil and (tc - ext.cam_drift_since) >= 0.30)
		if need_reattach and tc >= (ext.cam_reassert_next or 0) then
			ext.cam_reassert_next = tc + 1.0
			ext.cam_drift_since = nil
			ext.cam_held = false
			if Engine and Engine.ExecuteCommand then
				pcall(Engine.ExecuteCommand, "-dota_camera_center_on_hero")
			end
		end
		return
	end
	if ext.cam_held == hold then return end
	ext.cam_held = hold
	ext.cam_drift_since = nil
	if not hold then ext.cam_cutscene_since = nil end
	if Engine and Engine.ExecuteCommand then
		pcall(Engine.ExecuteCommand, hold and "+dota_camera_center_on_hero" or "-dota_camera_center_on_hero")
	end
end

function ext.release_camera()
	ext.cam_drift_since = nil
	ext.cam_cutscene_since = nil
	ext.cam_reassert_next = 0
	if not ext.cam_held then return end
	ext.cam_held = false
	if Engine and Engine.ExecuteCommand then
		pcall(Engine.ExecuteCommand, "-dota_camera_center_on_hero")
	end
end
--#endregion
--#endregion

scope.ext = ext
scope.hero_restricted = hero_restricted
end
