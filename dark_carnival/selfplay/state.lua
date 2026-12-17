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
	talked = {}, visits = {}, train_blocked = {}, plate_try = 0, plate_spot = nil, plate_since = 0, airlock = nil,
	old_npcs = {}, old_airlocks = {}, old_npc_pts = {}, old_al_pts = {}, old_plate_pts = {},
	bad_airlocks = {}, entry_airlocks = {}, bad_airlock_npcs = {}, cur_airlock_seen = {npcs = {}, als = {}},
	-- read from the hud
	objectives = {}, in_airlock = false, encounter = "",
}

local function now()
	return GameRules.GetGameTime()
end

local function in_mode()
	local tc = os.clock()
	if run._in_mode_t and tc < run._in_mode_t then return run._in_mode_v end
	local v = Engine.IsInGame() and Engine.GetLevelNameShort() == "camp"
	run._in_mode_v = v
	run._in_mode_t = tc + 0.25
	return v
end

local function push_shared_log(line)
	local buf = shared.recent_logs
	if not buf then buf = {}; shared.recent_logs = buf end
	local t_now = os.clock()
	buf[#buf + 1] = {t = t_now, s = line}
	-- Keep full last 60 seconds of detailed activity (up to 400 lines) for TG bug reports
	while #buf > 400 or (#buf > 0 and (t_now - (buf[1].t or 0)) > 62) do
		table.remove(buf, 1)
	end
end
shared.push_log = push_shared_log

local function log(...)
	local gt = (GameRules and GameRules.GetGameTime) and GameRules.GetGameTime() or 0
	local parts = {string.format("%.1f", gt)}
	for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
	local msg = table.concat(parts, " ")
	push_shared_log("[SP] " .. msg)
	if not ui.debug:Get() then return end
	print("[SelfPlay] " .. msg)
end

local function think_log(cat, sig, msg, min_dt)
	local gt = (GameRules and GameRules.GetGameTime) and GameRules.GetGameTime() or 0
	local tc = os.clock()
	local mem = run._tlog
	if not mem then mem = {}; run._tlog = mem end
	local prev = mem[cat]
	local dt = prev and (tc - prev.t) or 999
	local same = prev and (prev.sig == sig)
	local lim = same and (min_dt or 3.5) or 0.25
	if dt < lim then return false end
	mem[cat] = {t = tc, sig = sig}
	local line = string.format("[DC-Think][%s %.1fs] %s", tostring(cat), gt, tostring(msg))
	push_shared_log(line)
	if (ui.trace and ui.trace:Get()) or (ui.debug and ui.debug:Get()) then
		Log.Write(line)
	end
	return true
end
shared.think_log = think_log

local TASK_WHY = {
	fight = "атакую/кастую в бою",
	approach = "сближаюсь с целью",
	kite = "кайчу от толпы",
	evade = "отбегаю от ближних угроз",
	retreat = "отступаю (мало HP / перегрузка)",
	breakout = "выхожу из окружения",
	cornered = "зажат — отбиваюсь на месте",
	reposition = "перестраиваюсь на лучшую позицию",
	spotlight = "бегу в безопасный круг прожектора босса",
	spotlight_in = "держусь внутри прожектора босса",
	dodge = "уклоняюсь от наземной угрозы",
	dc_dodge = "доджер",
	regroup = "возвращаюсь к группе",
	dodge_manual = "пауза — ручной клик игрока",
	plate_go = "иду на плиту готовности",
	plate = "стою на плите готовности, жду пати",
	backstage = "ворота открыты — иду за кулисы",
	to_exit = "продвигаюсь к выходу с этажа",
	shop = "закупаюсь в лавке",
	chest = "открываю сундук",
	pickup = "иду за лутом/орбом",
	talk = "разговор с NPC",
	optional = "выполняю доп. задание",
	sideshow = "мини-игра",
	barrier = "жду открытия барьера",
	explore = "разведываю проход вперёд",
	hunt = "ищу оставшихся мобов",
	dead = "мёртв — выбираю точку реса",
	idle = "ожидание",
}

-- Flush before the respawn instead of assigning the last hits to the next life.
function scope.flush_hurt()
	local hurt=run.hurt
	if not hurt then return end
	run.hurt=nil
	local rows={}
	for k,v in pairs(hurt) do rows[#rows+1]={k,v} end
	table.sort(rows,function(a,b) return a[2]>b[2] or (a[2]==b[2] and a[1]<b[1]) end)
	local parts={}
	for i=1,math.min(4,#rows) do parts[i]=string.format("%s %.0f",rows[i][1],rows[i][2]) end
	log("hurt",table.concat(parts,", "))
end

local function set_task(task, detail)
	if task=="dead" then
		scope.flush_hurt()
		run.recent_dispatch=nil
	end
	if task ~= run.task or detail ~= run.detail then
		local t_now = now()
		local is_combat_flip = (task == "fight" or task == "approach" or task == "evade" or task == "kite" or task == "to_exit" or task == "retreat")
			and (run.task == "fight" or run.task == "approach" or run.task == "evade" or run.task == "kite" or run.task == "to_exit" or run.task == "retreat")
		if not is_combat_flip or (t_now - (run.last_cflip_log or 0)) >= 0.85 then
			log("task", task, detail or "")
			if is_combat_flip then run.last_cflip_log = t_now end
			local why = TASK_WHY[task] or tostring(task)
			local det = (detail and tostring(detail) ~= "") and (" (" .. tostring(detail) .. ")") or ""
			local enc = (run.encounter and run.encounter ~= "") and (" | этап=" .. run.encounter) or (run.in_airlock and " | бэкстейдж" or "")
			local hero = Heroes and Heroes.GetLocal and Heroes.GetLocal() or nil
			local pos_s = ""
			if hero and Entity.IsEntity(hero) then
				local p = Entity.GetAbsOrigin(hero)
				if p then pos_s = string.format(" | я=(%.0f,%.0f)", p.x, p.y) end
			end
			think_log("TASK", tostring(task) .. ":" .. tostring(detail or ""),
				string.format("Задача -> %s%s: %s%s%s", tostring(task), det, why, enc, pos_s), 2.5)
		end
	end
	run.task, run.detail = task, detail
	shared.cur_task, shared.cur_detail = task, detail
	shared.cur_objectives = run.objectives
end

-- Shared by the bot, manual combo, Sniper helper and backup box opener.
-- Never send a compensating STOP: it would cancel the player's new order.
function shared.player_driving(hero,t)
	if not hero then return false end
	if Input.IsKeyDown(Enum.ButtonCode.KEY_MOUSE2) then return true end
	local hand=run.hand
	if not hand then return false end
	t=t or now()
	if hand.hero~=hero or t<hand.at or t-hand.at>2.6 then
		run.hand=nil
		return false
	end
	if t<hand.until_t then return true end
	if hand.move and t-hand.at<2.5 and NPC.IsRunning(hero) then return true end
	run.hand=nil
	return false
end

function shared.box_orders_allowed()
	return not ui.enable:Get() or (run.on and ui.sideshows:Get())
end

scope.run = run
scope.routines.session = run
scope.in_mode = in_mode
scope.set_task = set_task
scope.now = now
scope.TAG = TAG
scope.log = log
scope.think_log = think_log
scope.ORDER = ORDER
scope.ISSUER = ISSUER
scope.SHOPKEEPER = SHOPKEEPER
scope.PLATE = PLATE
scope.NPC_PREFIX = NPC_PREFIX
end
