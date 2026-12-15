return function(scope)
local Config = scope.Config
local use, find_widget, DC_VERSION = scope.use, scope.find_widget, scope.DC_VERSION

local tg = {}

local protobuf = use("protobuf")
local JSON = use("assets.JSON")
local net = use("assets.dc_net")
local PAGES = use("assets.dc_menu")
local STATS = use("assets.dc_stats")
local shared = use("assets.dc_shared")
local ACH = use("assets.dc_ach")

local CFG = "dc_tg"
local TG_BOT_URL = "https://t.me/CarnivalScriptbot"
local PRIMARY_VPS_URL = "http://2.26.150.224"
local FALLBACK_CF_URL = "https://dc-party-tg-bot.shukuchhi02.workers.dev"


local DUMP_DIR = Engine.GetCheatDirectory():gsub("[\\/]$", "") .. "\\assets\\data\\"

local function utf8_lo(s)
	if ACH and ACH.utf8_lower then return ACH.utf8_lower(s) end
	return type(s) == "string" and s:lower() or ""
end

local TEXT = {
	en = {
		tg_grp = "Telegram & Party",
		key = "TG Key", key_tip = "Get your personal key in @CarnivalScriptbot via /key and paste it here.\nVerifies automatically or via the button below.",
		open_bot = "Open @CarnivalScriptbot",
		open_bot_tip = "Opens @CarnivalScriptbot in your browser so you can get your /key and link Telegram.",
		srv_url = "Custom HTTPS server", srv_url_tip = "A custom HTTPS URL replaces both original servers. Clear it to use @CarnivalScriptbot.",
		apply = "Verify Key",
		logs = "Send match reports to server", logs_tip = "Sends results, Steam ID, party, achievements and death summaries for Telegram. Off blocks match reports and retries. Party search and manual bug reports are separate.",
		test = "Send Test Log",
		bug_key = "Bug Report",
		bug_key_tip = "Press in-game to send a bug report (hero, pos, stage, task + last 60s logs) to TG.\nReply to the bot's message in Telegram to add your comment!",
		bug_btn = "Send Bug Report Now",
		bug_note = "Note (optional)",
		bug_note_tip = "Optional note attached to your next bug report (or just reply to the bot message in TG).",
		party_on = "Auto Party", party_on_tip = "Finds players via TG hub, invites/accepts incrementally (2->3->4), re-queues if someone leaves after a match.",
		diff = "Difficulty",
		diff_list = {"1 · Clown", "2 · Joker", "3 · Jester", "4 · Harlequin", "5 · Puppet King", "6 · Insanity"},
		party_size = "Party Size",
		party_size_tip = "Target party size before turning Umbrella Auto Queue ON (default 4). Players still group up incrementally as soon as 2+ search.",
		size_list = {"4/4 · Full", "3/3 · Trio", "2/2 · Duo"},
		manage_aq = "Manage Auto Queue",
		manage_aq_tip = "Turns Umbrella Auto Queue OFF while party is below target size, and ON when full and leader.",
		unlinked = "TG: not linked",
		checking = "TG: verifying...",
		linked = "TG: %s",
		err_fmt = "TG error: %s",
		party_off = "Party: off",
		party_fmt = "Party: %d/%d · %s",
		ptags = {
			search = "Searching", more = "Filling", idle = "Idle", invite = "Inviting",
			accept = "Joining", wait = "In party", leave = "Leaving", ready = "Ready",
			tg_stop = "Stopped in TG", mm_banned = "MM Cooldown", kick = "Kicking in-game",
		},
		queue_fmt = "%s (%d in queue · D%d)",
		more_fmt = "%s (+%d)",
	},
	ru = {
		tg_grp = "Telegram и пати",
		key = "ТГ-ключ", key_tip = "Возьмите личный ключ в @CarnivalScriptbot командой /key и вставьте сюда.\nПроверяется автоматически или кнопкой ниже.",
		open_bot = "Открыть @CarnivalScriptbot",
		open_bot_tip = "Открывает @CarnivalScriptbot в браузере, чтобы получить ключ командой /key и привязать Telegram.",
		srv_url = "Свой HTTPS-сервер", srv_url_tip = "Свой адрес заменяет оба сервера проекта. Для @CarnivalScriptbot оставьте поле пустым.",
		apply = "Проверить ключ",
		logs = "Отправлять итоги на сервер", logs_tip = "Для отчётов в Telegram передаёт итог матча, Steam ID, команду, достижения и причины смертей. Выключите для запрета отправки и повторов. Поиск пати и ручной баг-репорт работают отдельно.",
		test = "Отправить тест в ТГ",
		bug_key = "Баг-репорт",
		bug_key_tip = "Нажмите в игре чтобы отправить баг-репорт (герой, координаты, этап, задача + логи за последнюю минуту) в ТГ.\nОтветьте на сообщение бота в Telegram чтобы добавить комментарий!",
		bug_btn = "Отправить баг-репорт",
		bug_note = "Комментарий (опц.)",
		bug_note_tip = "Необязательный комментарий (или просто ответьте на сообщение бота в Telegram).",
		party_on = "Авто-поиск пати", party_on_tip = "Собирает пати через сервер (сразу объединяет от 2+ чел. до нужного размера), кидает/принимает инвайты, добирает при ливе после игры.",
		diff = "Сложность",
		diff_list = {"1 · Клоун", "2 · Джокер", "3 · Шут", "4 · Арлекин", "5 · Король кукол", "6 · Безумие"},
		party_size = "Размер пати",
		party_size_tip = "Сколько человек ждать перед включением Auto Queue (по умолчанию 4). Игроки объединяются в пати сразу при 2+ в поиске.",
		size_list = {"4/4 · Фулл", "3/3 · Трио", "2/2 · Дуо"},
		manage_aq = "Управлять Auto Queue",
		manage_aq_tip = "Выключает Auto Queue в Umbrella пока пати неполная, и включает когда пати собрана и вы лидер.",
		unlinked = "ТГ: не привязан",
		checking = "ТГ: проверка...",
		linked = "ТГ: подключён (%s)",
		err_fmt = "ТГ: ошибка (%s)",
		party_off = "Пати: выкл",
		party_fmt = "Пати: %d/%d · %s",
		ptags = {
			search = "Поиск", more = "Добор", idle = "Ожидание", invite = "Инвайты",
			accept = "Вход в пати", wait = "В пати", leave = "Выход из пати", ready = "Готово",
			tg_stop = "Стоп из ТГ", mm_banned = "Бан поиска", kick = "Кик из пати",
		},
		queue_fmt = "%s (в очереди: %d · D%d)",
		more_fmt = "%s (+%d)",
	},
}

local language_setting = find_widget("SettingsHidden", "", "", "", "Main", "Language")
local language_name = language_setting and language_setting:List()[language_setting:Get() + 1]
local language_code = language_name and language_name:match("%a+")
local S = TEXT[language_code] or TEXT.en

-- Hide legacy widgets when hot-reloading without restart
for grp_id, wnames in pairs({
	["Telegram & Key"] = {"Server URL", "TG Key", "Apply Key", "TG Status", "TG Match Logs", "Test TG Log"},
	["Party Finder"] = {"Auto Party Finder", "Target Difficulty", "Manage Auto Queue", "Party Status", "Dump Party Menu"},
}) do
	for _, wn in ipairs(wnames) do
		local ow = PAGES.find(PAGES.pick, grp_id, wn)
		if ow and ow.Visible then pcall(ow.Visible, ow, false) end
	end
end

local grp = PAGES.group(PAGES.pick, "Telegram & Party")
grp:ForceLocalization(S.tg_grp)

local ui = {}
ui.network = grp:Find("Telegram Network") or grp:Switch("Telegram Network", false)
ui.network:ForceLocalization(PAGES.is_ru and "Разрешить связь с Telegram" or "Enable Telegram connection")
ui.network:ToolTip(PAGES.is_ru and "Передаёт ключ, Steam ID и имя на выбранный сервер. Журнал и подбор группы включаются отдельно." or "Sends key, Steam ID and name to the selected server. Enable match logs and party search separately.")
local saved_key = Config.ReadString(CFG, "tg_key", "")

ui.key = grp:Find("TG Key") or grp:Input("TG Key", saved_key, "\u{f084}")
ui.key:ForceLocalization(S.key)
ui.key:ToolTip(S.key_tip)
if saved_key ~= "" and (ui.key:Get() or "") == "" then ui.key:Set(saved_key) end

-- Hide legacy top-level Verify Key button on hot-reload (now inside TG Key gear since paste auto-verifies)
do
	local old_ap = grp:Find("Verify Key Now")
	if old_ap and old_ap.Visible then pcall(old_ap.Visible, old_ap, false) end
end
local key_gear = ui.key:Gear("Key Settings")
local saved_srv_url = Config.ReadString(CFG, "server_url", "")
ui.server_url = key_gear:Find("Custom Server URL") or key_gear:Input("Custom Server URL", saved_srv_url, "\u{f233}")
if ui.server_url.Visible then pcall(ui.server_url.Visible, ui.server_url, true) end
ui.server_url:ForceLocalization(S.srv_url)
ui.server_url:ToolTip(S.srv_url_tip)
if saved_srv_url ~= "" and (ui.server_url:Get() or "") == "" then ui.server_url:Set(saved_srv_url) end
ui.original_vps = key_gear:Find("Original VPS HTTP") or key_gear:Switch("Original VPS HTTP", false)
ui.original_vps:ForceLocalization(PAGES.is_ru and "Основной сервер оригинала (HTTP без шифрования)" or "Original primary server (unencrypted HTTP)")
ui.original_vps:ToolTip(PAGES.is_ru
		and "Отправляет ключ и данные по HTTP, при сбое использует HTTPS. Выключите для работы только через HTTPS. Свой адрес имеет приоритет."
		or "Sends the key and data over HTTP with HTTPS fallback. Leave off for HTTPS only. A custom URL takes priority.")
ui.apply = key_gear:Find("Verify Key") or key_gear:Button("Verify Key", function() end)
ui.apply:Icon("\u{f00c}")
ui.apply:ForceLocalization(S.apply)

local function open_tg_bot()
	local opened = false
	if Engine and Engine.RunScript then
		local root = nil
		if Panorama and Panorama.GetPanelByName then
			for _, rn in ipairs({"DotaDashboard", "DotaHud", "Dashboard"}) do
				local ok_p, p = pcall(Panorama.GetPanelByName, rn, false)
				if ok_p and p then root = p break end
			end
		end
		local js = "try { $.DispatchEvent('ExternalBrowserGoToURL', '" .. TG_BOT_URL .. "'); } catch (e) {}"
		local ok_js, r_js
		if root then
			ok_js, r_js = pcall(Engine.RunScript, js, root)
		else
			ok_js, r_js = pcall(Engine.RunScript, js)
		end
		if ok_js and r_js ~= false then opened = true end
	end
	if not opened and os and os.execute then
		pcall(os.execute, 'start "" "' .. TG_BOT_URL .. '"')
	end
	Log.Write("[DC-TG] Переход в Telegram-бота: " .. TG_BOT_URL)
end

ui.open_bot = grp:Find("Open TG Bot") or grp:Button("Open TG Bot", function() end)
ui.open_bot:Icon("\u{f1d8}")
ui.open_bot:ForceLocalization(S.open_bot)
ui.open_bot:ToolTip(S.open_bot_tip)
ui.open_bot:SetCallback(function() open_tg_bot() end)

ui.status = grp:Find("TG Party Status") or grp:Label("TG Party Status")
pcall(function() ui.status:ForceLocalization(S.unlinked) end)

ui.log_matches = grp:Find("TG Match Logs") or grp:Switch("TG Match Logs", false, "\u{f1d8}")
ui.log_matches:ForceLocalization(S.logs)
ui.log_matches:ToolTip(S.logs_tip)
ui.share_version = grp:Find("TG Share Match Version") or grp:Switch("TG Share Match Version", false)
ui.share_version:ForceLocalization(PAGES.is_ru and "Указывать версию в итогах" or "Include version in reports")
ui.share_version:ToolTip(PAGES.is_ru and "По умолчанию версия скрипта не передаётся вместе с итогами. Сервер может хранить уже полученные матчи и сам подсчитывать статистику." or "Off by default. The server may retain earlier matches and calculate its own statistics.")

local log_gear = ui.log_matches:Gear("Log Settings")
ui.test_log = log_gear:Find("Test TG Log") or log_gear:Button("Test TG Log", function() end)
ui.test_log:Icon("\u{f0c3}")
ui.test_log:ForceLocalization(S.test)

do
	local old = log_gear:Find("Dump Match PostGame")
	if old and old.Visible then pcall(old.Visible, old, false) end
end

ui.bug_key = grp:Find("Bug Report Key") or grp:Bind("Bug Report Key", Enum.ButtonCode.KEY_F8, "\u{f188}")
ui.bug_key:ForceLocalization(S.bug_key)
ui.bug_key:ToolTip(S.bug_key_tip)

local bug_gear = ui.bug_key:Gear("Bug Report Settings")
ui.bug_note = bug_gear:Find("Bug Report Note") or bug_gear:Input("Bug Report Note", "", "\u{f044}")
ui.bug_note:ForceLocalization(S.bug_note)
ui.bug_note:ToolTip(S.bug_note_tip)
ui.bug_btn = bug_gear:Find("Send Bug Report") or bug_gear:Button("Send Bug Report", function() end)
ui.bug_btn:Icon("\u{f1d8}")
ui.bug_btn:ForceLocalization(S.bug_btn)

ui.party_on = grp:Find("Auto Party Finder") or grp:Switch("Auto Party Finder", false, "\u{f0c0}")
ui.party_on:ForceLocalization(S.party_on)
ui.party_on:ToolTip(S.party_on_tip)

local party_gear = ui.party_on:Gear("Party Settings")
-- Hide legacy difficulty/size combos inside gear on hot-reload since they now live right below Auto Party Finder
do
	for _, wn in ipairs({"Target Difficulty", "Target Party Size"}) do
		local ow = party_gear:Find(wn)
		if ow and ow.Visible then pcall(ow.Visible, ow, false) end
	end
end

ui.manage_aq = party_gear:Find("Manage Auto Queue") or party_gear:Switch("Manage Auto Queue", true, "\u{f0e7}")
ui.manage_aq:ForceLocalization(S.manage_aq)
ui.manage_aq:ToolTip(S.manage_aq_tip)
ui.remove_locked = party_gear:Find("Replace Locked Members") or party_gear:Switch("Replace Locked Members", false)
ui.remove_locked:ForceLocalization(language_code=="ru" and "Заменять игроков без доступа" or "Replace players missing difficulty")
ui.remove_locked:ToolTip(language_code=="ru" and "Лидер исключает участника без доступа к выбранной сложности и ищет замену. Если выключено, поиск приостанавливается." or "As leader, remove players missing this difficulty and find replacements. Otherwise pause the queue.")

do
	local old = party_gear:Find("Dump Party Menu")
	if old and old.Visible then pcall(old.Visible, old, false) end
end

ui.diff = grp:Find("Party Target Difficulty") or grp:Combo("Party Target Difficulty", S.diff_list, 4)
ui.diff:Icon("\u{f005}")
ui.diff:ForceLocalization(S.diff)
if ui.diff and ui.diff.Visible then pcall(ui.diff.Visible, ui.diff, true) end

ui.party_size = grp:Find("Party Target Size") or grp:Combo("Party Target Size", S.size_list, 0)
ui.party_size:Icon("\u{f0c0}")
ui.party_size:ForceLocalization(S.party_size)
ui.party_size:ToolTip(S.party_size_tip)
if ui.party_size and ui.party_size.Visible then pcall(ui.party_size.Visible, ui.party_size, true) end

ui.party_status = grp:Find("Party Live Status") or grp:Label("Party Live Status")
pcall(function() ui.party_status:ForceLocalization(S.party_off) end)

local function j_encode(tbl)
	if not (JSON and JSON.encode) then return nil end
	local ok, res = pcall(JSON.encode, JSON, tbl)
	if ok and type(res) == "string" then return res end
	local ok2, res2 = pcall(JSON.encode, tbl)
	return ok2 and type(res2) == "string" and res2 or nil
end

local function j_decode(str)
	if not (JSON and JSON.decode and type(str) == "string" and str ~= "") then return nil end
	local ok, res = pcall(JSON.decode, JSON, str)
	if ok and type(res) == "table" then return res end
	local ok2, res2 = pcall(JSON.decode, str)
	return ok2 and type(res2) == "table" and res2 or nil
end

local function trim(s)
	return type(s) == "string" and s:match("^%s*(.-)%s*$") or ""
end

local function get_custom_url()
	local u = trim((ui.server_url and ui.server_url:Get()) or "")
	if u == "" then u = trim(Config.ReadString(CFG, "server_url", "")) end
	u = u:gsub("/+$", "")
	if u ~= "" and not u:match("^https://[%w%.%-]+[:%d]*/?[%w_/%-]*$") then return nil end
	return u
end

local function get_server_list()
	local custom = get_custom_url()
	if not custom then return {} end
	if custom ~= "" then return {custom} end
	if ui.original_vps:Get() then return {PRIMARY_VPS_URL, FALLBACK_CF_URL} end
	return {FALLBACK_CF_URL}


end

local function get_base_url()
	local list = get_server_list()
	return list[1] or ""
end

local key_pattern = "DC%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x"
local function normalize_tg_key(raw)
	local s=trim(raw or ""):gsub("[a-z]",string.upper)
	-- Telegram copies may include non-breaking hyphens, invisible spaces and Markdown.
	local clean=s:gsub("\226\128[\144-\148]","-"):gsub("\226\136\146","-")
	clean=clean:gsub("\226\128\139",""):gsub("\239\187\191",""):gsub("\194\160"," "):gsub("%s*%-%s*","-")
	local key=clean:match(key_pattern.."%f[^%x]")
	if key then return key end
	if get_custom_url()~="" then return s end
	return ""
end

local function get_tg_key()
	if not ui.network:Get() then return "" end
	-- Saved values are restored into the widget at startup. Never reuse a cleared key.
	return normalize_tg_key(ui.key:Get())
end

local function save_creds()
	local k = normalize_tg_key(ui.key:Get() or "")
	Config.WriteString(CFG, "tg_key", k)
	if ui.server_url and ui.server_url.Get then
		Config.WriteString(CFG, "server_url", trim(ui.server_url:Get() or ""):gsub("/+$", ""))
	end
end

local function get_steam_info()
	local sid, aid, name = "", "", ""
	if GC and GC.GetSteamID then
		local ok, raw = pcall(GC.GetSteamID)
		if ok and raw then
			sid = tostring(raw)
			local n = math.tointeger(tonumber(raw or ""))
			if n and n > 76561197960265728 then
				aid = tostring(n - 76561197960265728)
			end
		end
	end
	if Steam and Steam.GetPersonaName then
		local ok, nm = pcall(Steam.GetPersonaName)
		if ok and type(nm) == "string" then name = nm end
	end
	return sid, aid, name
end

local srv_state = {}

local party_server = {}
scope.reset_party_server = function()
	party_server, srv_state = {}, {}
end
scope.language_code, scope.TEXT = language_code, TEXT

-- Toggling consent invalidates retries even after a rapid off/on.
local report_revision = 0
function scope.refresh_reports()
	report_revision = report_revision + 1
	local allow = ui.network:Get() and ui.log_matches:Get()
	ui.share_version:Visible(allow)
	ui.test_log:Visible(allow)
	local match = scope.match
	if match and not allow then
		match.pending_post = nil
		if match.was_post_game then match.logged = true end
	end
end
ui.log_matches:SetCallback(scope.refresh_reports)
ui.share_version:SetCallback(scope.refresh_reports)
scope.refresh_reports()

local function post_json(path, payload, cb, tag)
	local report, revision = path == "/api/match/log", report_revision
	if report and not ui.log_matches:Get() then return false end
	if not ui.network:Get() then return false end
	local servers = get_server_list()
	if #servers == 0 then
		if cb then cb(false, nil, "no_url") end
		return false
	end
	local body = j_encode(payload)
	if not body then
		if cb then cb(false, nil, "bad_json") end
		return false
	end


	local is_party = path == "/api/party/sync"
	local route = is_party and party_server or srv_state
	local now_t = os.clock()
	local start_idx = route.active_idx or 1
	if start_idx > #servers or (start_idx > 1 and now_t >= route.retry_primary_at) then
		start_idx = 1
	end

	local order = {}
	order[#order + 1] = start_idx
	for i = 1, #servers do
		if i ~= start_idx then order[#order + 1] = i end
	end

	-- A reply belongs to the selected configuration, including its fallback.
	local function current()
		return ui.network:Get() and route == (is_party and party_server or srv_state)
			and (not report or (revision == report_revision and ui.log_matches:Get()))
			and (not payload.key or payload.key == get_tg_key())
			and get_base_url() == servers[1]
			and (not is_party or now_t >= (route.last_success or 0))
	end
	local function attempt(pos)
		if not current() then return false end
		local sidx = order[pos]
		local base = servers[sidx]
		-- HTTP header values are strings, as in the Umbrella HTTP example.
		local versioned = (report and ui.share_version:Get()) or path == "/api/bugreport"
		local headers = {["Content-Type"]="application/json", ["User-Agent"]=versioned and ("DarkCarnival/" .. DC_VERSION) or "DarkCarnival"}
		local ok, sent = pcall(HTTP.Request, "POST", base .. path, {
			headers = headers,


			data = body,
			timeout = (pos == 1 and #order > 1) and 6 or 10,
		}, function(res)
			if not current() then return end
			local code = tonumber(res and res.code) or 0
			local data = j_decode(res and res.response)
			local good_http = code >= 200 and code < 300 and type(data) == "table"
			local definitive_client_err = code >= 400 and code < 500 and code ~= 408
			if good_http or definitive_client_err then
				if now_t >= (route.last_success or 0) then
					route.last_success = now_t
					if route.active_idx ~= sidx or route.last_logged ~= base or start_idx == 1 then
						route.retry_primary_at = sidx > 1 and os.clock() + 60.0 or 0
					end
					if route.last_logged ~= base then
						Log.Write((is_party and "[DC-Party] Активный сервер: " or "[DC-TG] Активный сервер: ") .. base)
					end
					route.active_idx, route.last_logged = sidx, base
				end
				if cb then cb(good_http and data ~= nil and data.ok == true, data, code, base) end
				return
			end
			-- Network error / timeout / 5xx -> fail over to next server in list
			if pos < #order then
				attempt(pos + 1)
			else
				if cb then cb(false, data, code) end
			end
		end, tag or "dc_tg")
		if (not ok or sent == false) and current() then
			if pos < #order then
				attempt(pos + 1)
			elseif cb then
				cb(false, nil, "send_fail")
			end
		end
	end

	attempt(1)
	return true
end

local function get_target_size()
	local idx = (ui.party_size and ui.party_size:Get()) or 0
	if idx == 1 then return 3 elseif idx == 2 then return 2 end
	return 4
end

local auth = {
	verified = false, label = S.unlinked, who = nil, party_txt = nil, last_key = "",
	shown_left = nil, shown_party = nil, remote_search = false, ui_override = false,
	want_accept_from = nil, want_accept_until = 0,
}

local function render_status()
	local left = auth.verified and string.format(S.linked, tostring(auth.who or "OK")) or auth.label
	if left ~= auth.shown_left then
		auth.shown_left = left
		pcall(function() ui.status:ForceLocalization(left) end)
	end
	local ptxt = auth.party_txt or (ui.party_on and ui.party_on:Get() and string.format(S.party_fmt, 1, get_target_size(), S.ptags.search) or S.party_off)
	if ptxt ~= auth.shown_party then
		auth.shown_party = ptxt
		pcall(function() ui.party_status:ForceLocalization(ptxt) end)
	end
	local connected = ui.network:Get()
	if connected ~= auth._vis_network then
		auth._vis_network = connected
		for _, field in ipairs({ui.key, ui.status, ui.log_matches, ui.bug_key, ui.party_on}) do
			field:Visible(connected)
		end
	end
	local show_open_bot = connected and get_custom_url() == ""
	if show_open_bot ~= auth._vis_open_bot then
		auth._vis_open_bot = show_open_bot
		if ui.open_bot and ui.open_bot.Visible then pcall(ui.open_bot.Visible, ui.open_bot, show_open_bot) end
	end
	local show_party = connected and (ui.party_on:Get() or auth.remote_search == true)
	if show_party ~= auth._vis_party then
		auth._vis_party = show_party
		ui.diff:Visible(show_party)
		ui.party_size:Visible(show_party)
		ui.remove_locked:Visible(show_party)
		if ui.party_status and ui.party_status.Visible then pcall(ui.party_status.Visible, ui.party_status, show_party) end
	end
end
render_status()

local function set_tg_status(txt)
	auth.label = txt
	render_status()
end

local function verify_key(silent)
	save_creds()
	local key = get_tg_key()
	auth.last_key = key
	if key == "" or get_base_url() == "" then
		auth.verified = false
		auth.who = nil
		local invalid = key=="" and ui.network:Get() and trim(ui.key:Get())~=""
		set_tg_status(invalid and (PAGES.is_ru and "ТГ: проверьте формат ключа из /key" or "TG: check /key format") or S.unlinked)
		return
	end
	local sid, aid, pname = get_steam_info()
	if not silent then set_tg_status(S.checking) end
	post_json("/api/auth/verify", {
		key = key,
		steam_id = sid,
		account_id = aid,
		persona_name = pname,
	}, function(ok, data, code, base)
		if ok and data then
			auth.verified = true
			local who = (data.tg_username and data.tg_username ~= "" and ("@" .. data.tg_username)) or data.tg_name or data.tg_id or "OK"
			auth.who = who
			render_status()
			Log.Write("[DC-TG] Ключ привязан: " .. tostring(who) .. " (Steam " .. tostring(sid) .. ")")
		else
			auth.verified = false
			auth.who = nil
			local err = (data and data.error) or tostring(code)
			local server=base==PRIMARY_VPS_URL and "VPS HTTP" or base==FALLBACK_CF_URL and "Cloudflare HTTPS" or "custom"
			if err=="invalid_key" then
				local hint=PAGES.is_ru and "ключ отклонён, проверьте /key" or "key rejected, check /key"
				if base==FALLBACK_CF_URL and not ui.original_vps:Get() then
					hint=hint..(PAGES.is_ru and " · выбор сервера в ⚙" or " · server in ⚙")
				end
				set_tg_status(server.." · "..hint)
			else
				set_tg_status(string.format(S.err_fmt,tostring(err)))
			end
			Log.Write("[DC-TG] Ошибка проверки ключа (" .. server .. "): " .. tostring(err))
		end
	end, "dc_tg_verify")
end

scope.shared = shared
scope.utf8_lo = utf8_lo
scope.j_decode = j_decode
scope.ui = ui
scope.get_tg_key = get_tg_key
scope.get_base_url = get_base_url
scope.get_steam_info = get_steam_info
scope.ACH = ACH
scope.post_json = post_json
scope.trim = trim
scope.CFG = CFG
scope.DUMP_DIR = DUMP_DIR
scope.auth = auth
scope.protobuf = protobuf
scope.net = net
scope.j_encode = j_encode
scope.set_tg_status = set_tg_status
scope.S = S
scope.verify_key = verify_key
scope.save_creds = save_creds
scope.render_status = render_status
scope.tg = tg
scope.STATS = STATS
scope.get_target_size = get_target_size
end
