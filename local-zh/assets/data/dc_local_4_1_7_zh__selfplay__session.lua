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

local function clear_freeze()
	ext.freeze_gt,ext.freeze_gt_t,ext.freeze_pos,ext.freeze_pos_t=nil,nil,nil,nil
	ext.freeze_banner_t,ext.freeze_banner_next,ext.freeze_last=nil,nil,nil
end

function ext.cancel_leave()
	ext.leave_countdown_at,ext.leave_reason,ext.hopeless_at=nil,nil,nil
	ext.sess_safe,ext.sess_safe_reason,ext.sess_want_leave=false,nil,false
	ext.leave_dash_until,ext.confirm_until,ext.sess_leave_since=0,nil,nil
end

function ext.reset()
	-- An intentional disconnect may still need a menu confirmation.
	if not ext.sess_want_leave then ext.cancel_leave() end
	ext.leave_reason,ext.leave_prev,ext.leave_mode=nil,nil,nil
	clear_freeze()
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
	if not in_mode() or Engine.GetLevelNameShort()~="camp" then return end
	if ext.SAFE_CHAT_EVENTS[kind] then
		if not ui.enable:Get() or not run.on then return end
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
		ext.sess_safe,ext.sess_safe_reason=false,nil
		if ext.leave_reason=="chat" then ext.leave_countdown_at,ext.leave_reason=nil,nil end
		ext.confirm_until,ext.sess_want_leave=nil,false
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
	local ok,sent = pcall(Engine.RunScript, js, play)
	return ok and sent~=false
end

-- Confirm only a leave-specific button after our own SafeLeave request.
-- A generic OK in PopupManager could belong to an unrelated dialog.
function ext.confirm_safe_leave_popup()
	if not (Panorama and Engine and Engine.RunScript) then return end
	local ok_p, dash = pcall(Panorama.GetPanelByName, "DotaDashboard", false)
	if not (ok_p and dash) then return end
	local js = "(function(){var r=$.GetContextPanel();if(!r||!r.FindChildTraverse)return;var pm=r.FindChildTraverse('PopupManager');if(!pm)return;var b=pm.FindChildTraverse('LeaveButton');if(b&&b.IsValid&&b.IsValid()&&b.visible&&b.enabled!==false&&b.actuallayoutwidth>2&&b.actuallayoutheight>2){$.DispatchEvent('Activated',b,'mouse');}})();"
	pcall(Engine.RunScript, js, dash)
end

-- A partial roster cannot prove that the local player is alone. Keep the
-- previous headcount, reset a disconnect timer if observation is interrupted.
local function team_status(hero,t)
	local lp=Players.GetLocal()
	if not (lp and hero and Player and Player.GetPlayerData and Players.GetAll) then return end
	local team=Entity.GetTeamNum(hero)
	local ok,players=pcall(Players.GetAll)
	if not ok or not team or type(players)~="table" then return end
	local seen,dc=ext.leave_seen_allies,ext.leave_dc_since
	local wait=ui.leave_dc_wait and ui.leave_dc_wait:Get() or 240
	local total,left,abandoned,present=0,0,0,{}
	for _,p in ipairs(players) do
		if p~=lp then
			local valid,tm=pcall(Entity.GetTeamNum,p)
			if not valid or tm==nil then return end
			if tm==team then
				local good,pd=pcall(Player.GetPlayerData,p)
				if not good or type(pd)~="table" or pd.valid==false then return end
				if not pd.fakeClient then
					local got,id=pcall(Player.GetPlayerID,p)
					local key=got and type(id)=="number" and id>=0 and id or Entity.GetIndex(p)
					if not key or present[key] then return end
					local state=tonumber(pd.connectionState)
					if state~=2 and state~=3 and state~=4 and state~=6 then return end
					present[key],seen[key]=true,true
					total=total+1
					if state==4 or state==6 then
						left,abandoned=left+1,abandoned+1
						dc[key]=nil
					elseif state==3 then
						dc[key]=dc[key] or t
						if t-dc[key]>=wait then left=left+1 end
					else dc[key]=nil end
				end
			end
		end
	end
	for key in pairs(seen) do if not present[key] then return end end
	return total,left,abandoned
end

-- Auto-leave when match is Safe to Leave OR when teammates abandon/disconnect (prevents standing AFK all night).
-- Modes: 0=Off, 1=Alone (all left), 2=2+ left, 3=Any (1+) left.
function ext.check_auto_leave(hero,t)
	if not ui.enable:Get() or not run.on or not Engine.IsInGame() or Engine.GetLevelNameShort()~="camp" then
		ext.leave_countdown_at,ext.leave_reason=nil,nil
		return false
	end
	if ext.leave_prev and t<ext.leave_prev then
		ext.cancel_leave()
		ext.leave_seen_allies,ext.leave_dc_since,ext.leave_start_t={}, {},nil
		ext.leave_next_poll,ext.leave_dc_cooldown=0,0
	end
	ext.leave_prev,ext.sess_was_dc=t,true
	local mode=ui.auto_leave and ui.auto_leave:Get() or 0
	local reason
	if ui.safe_leave and ui.safe_leave:Get() and ext.sess_safe then reason="chat"
	elseif ext.hopeless_at then reason="solo"
	elseif mode~=0 then reason="team" end
	if reason~=ext.leave_reason or (reason=="team" and ext.leave_mode~=mode) then
		ext.leave_reason,ext.leave_countdown_at=reason,nil
		ext.leave_mode,ext.leave_next_poll=mode,0
	end
	if not reason then return false end
	if reason=="chat" then
		if not ext.leave_countdown_at then
			ext.leave_countdown_at=t+5
			Log.Write("[SelfPlay session] Safe to Leave — выход через 5с (нажмите паузу для отмены).")
		end
	elseif reason=="solo" then
		ext.leave_countdown_at=ext.hopeless_at
	else
		ext.leave_start_t=ext.leave_start_t or t
		-- Always take a fresh snapshot at the deadline, even between polls.
		if t>=ext.leave_next_poll or (ext.leave_countdown_at and t>=ext.leave_countdown_at) then
			ext.leave_next_poll=t+1.5
			local total,left,abandoned=team_status(hero,t)
			if total==nil then
				ext.leave_dc_since,ext.leave_countdown_at={},nil
				return false
			end
			local need=(mode==1 and total) or (mode==2 and 2) or 1
			if t-ext.leave_start_t>=45 and total>=1 and left>=need then
				if not ext.leave_countdown_at then
					ext.leave_countdown_at=t+15
					Log.Write(string.format("[SelfPlay] Авто-выход через 15с, вышли %d/%d союзников (abandon=%d). Пауза отменяет выход.",left,total,abandoned))
				end
			elseif ext.leave_countdown_at then
				Log.Write("[SelfPlay] Авто-выход отменён, состав команды изменился.")
				ext.leave_countdown_at=nil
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
			ext.leave_dash_until = real_now + 35

			Log.Write(string.format("[SelfPlay session] Выполняем disconnect (safe=%s, reason=%s).",
				tostring(ext.sess_safe), tostring(ext.sess_safe_reason or "allies_left")))
			local ok,sent=pcall(Engine.ExecuteCommand,"disconnect")
			if not ok or sent==false then
				ext.sess_want_leave,ext.leave_dash_until=false,0
				return false
			end
			shared.tg_safe_leave=reason=="chat" or nil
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
	local function pcall1(fn, ...) local ok, r = pcall(fn, ...); if ok then return r end end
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
	if not (ui.auto_reconnect and ui.auto_reconnect:Get() and ui.enable and ui.enable:Get()
		and run.on and in_mode() and Engine.GetLevelNameShort()=="camp") then clear_freeze() return false end
	if ext.freeze_last and (rt<ext.freeze_last or rt-ext.freeze_last>3) then clear_freeze() end
	ext.freeze_last=rt
	if rt < (ext.freeze_dc_cd or 0) then return false end
	-- Only check connection freeze during active GAME_IN_PROGRESS (never during loading screen, hero pick, or victory post-game!)
	local ok_st, gs_now = pcall(GameRules.GetGameState)
	local gs_prog = (Enum.GameState and Enum.GameState.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS) or 5
	if not ok_st or gs_now ~= gs_prog then
		clear_freeze()
		return false
	end
	if GameRules and GameRules.IsPaused then
		local ok_p, paused = pcall(GameRules.IsPaused)
		if ok_p and paused then
			clear_freeze()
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
	else
		clear_freeze()
		return false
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
		else
			ext.freeze_banner_t=nil
		end
	end
	local banner_recent = ext.freeze_banner_t and (rt - ext.freeze_banner_t) <= 3.0

	-- 3) If red banner appeared recently, track whether our living hero is stuck/immobile for 10s
	local hero_stuck_s = 0
	local hero = Heroes and Heroes.GetLocal and Heroes.GetLocal() or nil
	if banner_recent and hero and Entity.IsEntity(hero) and Entity.IsAlive(hero)
		and not run.in_airlock and not run.dialog and not sready.has_ready_mod(hero)
		and not hero_restricted(hero) and not NPC.IsAttacking(hero)
		and not run.minigame and rt>=(ext.sess_next_leave or 0)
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
		clear_freeze()
		ext.sess_was_dc = true
		ext.cancel_leave()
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
		local level=Engine.GetLevelNameShort()
		if level=="camp" then
			ext.sess_was_dc=true
		elseif level and level~="" and GameRules.GetGameState()==Enum.GameState.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then
			-- A regular match can follow the event without an idle dashboard.
			ext.cancel_leave()
			clear_freeze()
			ext.sess_was_dc=false
			ext.set_session_status(S.sess.idle)
			return
		end
		ext.sess_reconn_tries, ext.sess_idle_since, ext.sess_leave_since = 0, nil, nil
		if ext.check_connection_freeze(rt) then return end
		-- Only OnUpdate owns the cancellable countdown. OnUpdateEx can
		-- arrive first or while a manual command has paused autoplay.
		ext.set_session_status((in_mode() and ext.sess_safe) and S.sess.in_safe or S.sess.in_match)
		return
	end

	-- Only automate DOTAPlay SafeLeave/Reconnect for our own Dark Carnival sessions (never touch regular ranked!)
	if ext.sess_want_leave and (rt>=ext.leave_dash_until or not ui.enable:Get()
		or (ui.leave_abandon and not ui.leave_abandon:Get())) then ext.cancel_leave() end
	local want_leave_flag = ext.sess_want_leave
	if not ext.sess_was_dc then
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
			if ext.activate_play_btn(play,"SafeLeaveButton") then ext.confirm_until=rt+3 end
		elseif ext.confirm_until and rt<=ext.confirm_until then
			ext.confirm_safe_leave_popup()
			ext.confirm_until=nil
		end
		ext.set_session_status(S.sess.leaving)
		return
	end
	ext.confirm_until=nil

	-- 3) CanReconnect visible while Safe Leave is NOT offered: wait up to 20s, then auto-reconnect to prevent LP/penalty!
	if can_reconnect then
		if want_leave_flag then
			ext.sess_leave_since = ext.sess_leave_since or rt
			local waited = rt - ext.sess_leave_since
			if waited < 20 then
				ext.set_session_status(string.format(S.sess.waiting_safe, math.max(1, math.ceil(20 - waited))))
				return
			end
			Log.Write("[SelfPlay session] Safe Leave не появился за 20с (can_abandon=" .. tostring(can_abandon) .. ") — возвращаемся в матч, чтобы избежать штрафа!")
			ext.cancel_leave()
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
		ext.cancel_leave()
		ext.sess_leave_since, ext.sess_reconn_tries, ext.sess_next_reconn, ext.sess_next_press = nil, 0, 0, 0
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
