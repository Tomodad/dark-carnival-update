return function(scope)
local Config = scope.Config
local DC_VERSION, UPDATE_REPO, find_widget, DC_DEV_BUILD = scope.DC_VERSION, scope.UPDATE_REPO, scope.find_widget, scope.DC_DEV_BUILD
local vnum, UPDATE_CONFIG, release_name, releases = scope.vnum, scope.UPDATE_CONFIG, scope.release_name, scope.releases

-- The version pointer and executable code come only from the owner's GitHub repository.
local U = {}
local VERSION = DC_VERSION
local BASE = "https://raw.githubusercontent.com/" .. UPDATE_REPO .. "/"
local LATEST = BASE .. "main/latest.txt"
local TAG = BASE .. "dark-carnival-v"
local FILE = "/dark_carnival/dark_carnival.lua"
local CHECK_ON_START_DELAY = 6
local CHECK_EVERY = 3600
local NET_TIMEOUT = 12
local release = scope.import("core/release")()
local ulog = function(fmt, ...) if Log and Log.Write then Log.Write("[DarkCarnival updater] " .. string.format(fmt, ...)) end end

local ru = false
do
	local ls = find_widget("SettingsHidden", "", "", "", "Main", "Language")
	local nm = ls and ls:List() and ls:List()[ls:Get() + 1]
	ru = nm ~= nil and nm:match("%a+") == "ru"
end

local LT = ru and {
	idle = "ожидание проверки",
	checking = "проверяю...",
	latest = "у тебя последняя версия · %s",
	available = "доступна версия %s",
	loading = "скачиваю %s...",
	done = "версия %s сохранена в assets/data/dark_carnival.lua.pending",
	err_net = "GitHub не ответил. Проверь сеть / включи VPN, либо положи файл в скрипты вручную",
	err_file = "файл пришёл битым, попробуй позже",
	err_write = "не могу записать файл скрипта",
	err_rollback = "Откат после ошибки запуска. Повторить вручную",
	dev = "DevBuild %s (автообновление выкл)",
	check = "Проверить", install = "Скачать",
	github_ok = "версия %s скачана отдельно",
} or {
	idle = "ready to check",
	checking = "checking...",
	latest = "you have the latest version · %s",
	available = "version %s is available",
	loading = "downloading %s...",
	done = "saved %s to assets/data/dark_carnival.lua.pending",
	err_net = "GitHub did not answer. Check the network / use a VPN, or drop the file in scripts manually",
	err_file = "file came broken, try later",
	err_write = "cannot write the script file",
	err_rollback = "Rolled back after startup failure. Retry manually",
	dev = "DevBuild %s (auto-update off)",
	check = "Check", install = "Download",
	github_ok = "downloaded version %s separately",
}

-- Ignore late callbacks, including callbacks arriving after a timeout or a retry.
local function fetch(url, done)
	local function finish(body)
		if U.pending ~= finish then return end
		U.pending, U.deadline = nil, nil
		done(body)
	end
	U.pending, U.deadline = finish, os.time() + NET_TIMEOUT + 3
	local ok, sent = pcall(HTTP.Request, "GET", url, {timeout = NET_TIMEOUT}, function(res)
		local body = tonumber(res and res.code) == 200 and type(res.response) == "string" and res.response or nil
		finish(body)
	end, "dc_int3re_" .. U.state)
	if not ok or sent == false then finish(nil) end
end

local function file_path()
	return Engine.GetCheatDirectory():gsub("[\\/]$", "") .. "\\assets\\data\\dark_carnival.lua.pending"
end


local function save(path, body)
	local ok, f = pcall(io.open, path, "wb")
	if not ok or not f then return false end
	local written, result = pcall(f.write, f, body)
	local closed, value = pcall(f.close, f)
	return written and result ~= nil and result ~= false and closed and value ~= nil and value ~= false
end

local function read_all(path)
	local ok, f = pcall(io.open, path, "rb")
	if not ok or not f then return nil end
	local read, data = pcall(f.read, f, "a")
	local closed, result = pcall(f.close, f)
	if read and closed and result and type(data) == "string" then return data end
	return nil, true
end

-- Only write staged data and versioned releases. The active Lua file stays intact.
local function stage(path, body)
	local old, unreadable = read_all(path)
	if unreadable then return false end
	if old == body then return true end
	if old then
		local backup = path .. ".backup"
		if not save(backup, old) or read_all(backup) ~= old then return false end
	end
	if save(path, body) and read_all(path) == body then return true end
	if old then
		if not save(path, old) or read_all(path) ~= old then
			Log.Write("[DarkCarnival] Restore the staged file from " .. path .. ".backup")
		end
	elseif os.remove then
		pcall(os.remove, path)
	end
	return false
end

U.state = "idle"
U.next_check = os.time() + CHECK_ON_START_DELAY

local function is_dev_build()
	return DC_DEV_BUILD
end

function U.auto_on()
	if is_dev_build() or not scope.persistent then return false end
	if U.ui and U.ui.auto and U.ui.auto.Get then
		local ok, v = pcall(U.ui.auto.Get, U.ui.auto)
		if ok and v ~= nil then return v and true or false end
	end
	return false
end

local shared=scope.use("assets.dc_shared")
local function backstage(check_only)
	if not (U.auto_on() and U.ui.backstage and U.ui.backstage:Get() and releases:Get()
		and shared.backstage_update_window) then return nil end
	local ok,room=pcall(shared.backstage_update_window,check_only)
	if ok then return room end
end

local function failed(reason)
	U.state, U.err = "error", reason
	U.next_check = os.time() + 600
	U.render()
end

function U.check(manual)
	if is_dev_build() then return end
	if U.pending or U.queued or U.reload_at then return end
	U.state, U.err, U.latest = "checking", nil, nil
	U.next_check = os.time() + CHECK_EVERY
	U.render()
	fetch(LATEST, function(body)
		local want = body and body:gsub("^\239\187\191", ""):match("^%s*(%d+%.%d+%.%d+)%s*$")
		if vnum(want) == 0 then failed(body and "err_file" or "err_net") return end
		U.latest = want
		if vnum(want) <= vnum(VERSION) then
			U.state = "latest"
		elseif Config.ReadString(UPDATE_CONFIG, "failed", "") == want then
			-- A broken release must never put the client into a reload loop.
			U.state, U.err = "error", "err_rollback"
		else
			U.state = "available"
			if not manual and U.auto_on() then U.install(false) return end
		end
		U.render()
	end)
end

function U.install(manual)
	local want = U.latest
	local name = release_name(want)
	if not name or is_dev_build() or U.pending or U.reload_at then return end
	if U.queued and not manual then return end
	U.queued=nil
	local activate = releases:Get() and scope.persistent
	local function defer()
		U.state, U.queued = "available", {version=want, manual=manual, activate=activate}
		U.render()
	end
	local room=Engine.IsInGame() and backstage(false)
	if not manual and Engine.IsInGame() and not room then defer() return end
	U.state, U.err = "loading", nil
	U.render()
	fetch(TAG .. want .. FILE, function(body)
		if not manual and not U.auto_on() or activate ~= (releases:Get() and scope.persistent) then
			U.state = "available"
			U.render()
			return
		end
		if not body then failed("err_net") return end
		if not manual and Engine.IsInGame() and (not room or backstage(false)~=room) then defer() return end
		local files = release.unpack(body, want, UPDATE_REPO)
		if not files then failed("err_file") return end
		local saved
		if activate then
			local folder = Engine.GetCheatDirectory():gsub("[\\/]$", "") .. "\\assets\\data\\"
			saved = release.install(files, folder, name, stage)
		else
			saved = stage(file_path(), body)
		end
		if not saved then failed("err_write") return end
		U.state, U.activated = "done", activate
		if activate then
			local last = Config.ReadString(UPDATE_CONFIG, "installed", "")
			Config.WriteString(UPDATE_CONFIG, "previous", last == VERSION and last or "")
			Config.WriteString(UPDATE_CONFIG, "installed", want)
			Config.WriteString(UPDATE_CONFIG, "failed", "")
			U.reload_at = os.time() + 1
		end
		ulog(LT.github_ok, want)
		U.render()
	end)
end

function U.action()
	local st = U.state
	if U.pending or st == "checking" or st == "loading" then return nil end
	if U.reload_at then
		if Engine.IsInGame() and releases:Get() and not U.restart_now then return "restart" end
		return nil
	end
	if st == "done" then return "check" end
	if U.latest and vnum(U.latest) > vnum(VERSION) and not is_dev_build() then return "install" end
	return "check"
end

function U.act(kind)
	if kind == "check" then U.check(true)
	elseif kind == "install" then U.install(true)
	elseif kind == "restart" and U.action()=="restart" then
		U.restart_now=true
		U.render()
	end

end

function U.tick()
	if is_dev_build() then return end
	local now = os.time()
	if U.pending and now >= U.deadline then U.pending(nil) end
	if Engine.IsInGame() and not U.restart_now then
		-- Both OnUpdate and OnUpdateEx call tick. Poll only once per second.
		if U.pending or U.room_poll==now then return end
		U.room_poll=now
		local room=backstage(not U.queued and not U.reload_at)
		if not room then return end
		if not U.queued and not U.reload_at then
			if room~=U.checked_room then
				U.checked_room=room
				U.check(false)
			end
			return
		end
		U.checked_room=room
	else
		U.room_poll,U.checked_room=nil,nil
	end
	if U.reload_at then
		if now < U.reload_at then return end
		U.reload_at,U.restart_now = nil,nil
		if releases:Get() then pcall(Engine.ReloadScriptSystem) end
		U.render()
		return
	end
	if U.queued then
		local job = U.queued
		U.queued = nil
		if job.version == U.latest and (job.manual or U.auto_on()) and job.activate == (releases:Get() and scope.persistent) then
			U.install(job.manual)
		else U.render() end
		return
	end
	if now >= U.next_check and not U.pending and U.auto_on() then U.check(false) end
end

function U.render()
	if not U.ui then return end
	local st, err = U.state, U.err
	local text, btn
	if st == "error" then
		text = LT[err or "err_net"]
		if U.action() == "install" then btn = LT.install else btn = LT.check end
		if U.latest then text = text .. ((ru and " · доступна " or " · available ") .. U.latest) end
	elseif st == "available" or st == "loading" or st == "done" then
		if is_dev_build() then
			text = string.format(LT.dev, scope.VERSION_LABEL) .. (U.latest and ((ru and " · GitHub " or " · GitHub ") .. U.latest) or "")
			btn = LT.check
		else
			text = string.format(LT[st], U.latest or "?")
			btn = st == "available" and LT.install or (st == "done" and LT.check or nil)
		end
	elseif st == "latest" then
		text, btn = string.format(LT.latest, scope.VERSION_LABEL), LT.check
	elseif st == "idle" and is_dev_build() then
		text, btn = string.format(LT.dev, scope.VERSION_LABEL), LT.check
	elseif st == "checking" then
		text, btn = LT.checking, nil
	else
		text, btn = LT[st] or LT.idle, LT.check
	end
	if U.queued then
		if U.ui.backstage:Get() and U.auto_on() and releases:Get() then
			text = ru and "Автоустановка за кулисами" or "Auto-install backstage"
		else
			text = ru and "Автоустановка после матча" or "Auto-install after match"
		end
		btn = ru and "Скачать сейчас" or "Download now"
	end
	if U.pending then btn=ru and "Загрузка…" or "Loading…" end
	if U.state == "done" and U.activated then text = (ru and "Установлена версия " or "Installed version ") .. U.latest end
	if U.reload_at then
		text = (ru and "Скачано " or "Downloaded ") .. (U.latest or "?")
		btn = U.action()=="restart" and (ru and "Перезапустить все Lua" or "Reload all Lua now")
			or (ru and "Перезапуск…" or "Reloading…")
	end
	if U.ui.status and text ~= U.ui.shown_text then
		U.ui.shown_text = text
		pcall(U.ui.status.ForceLocalization, U.ui.status, text)
	end
	if U.ui.button and btn and btn ~= U.ui.shown_btn then
		U.ui.shown_btn = btn
		pcall(U.ui.button.ForceLocalization, U.ui.button, btn)
	end
end

U.stage = stage
return U
end
