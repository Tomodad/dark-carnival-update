return function(scope)
local use, find_widget, UPDATE_REPO = scope.use, scope.find_widget, scope.UPDATE_REPO

-- Optional upstream check and download. The active profile stays intact.


local updater = {}
local UPD = use("assets.dc_updater")
local PAGES = use("assets.dc_menu")

local TEXT = {
	en = {group="Updates", auto="Auto-update", auto_tip="Check int3re/dark-carnival-update on startup and hourly. Apply outside matches only. With int3re releases disabled, only save the file.", check="Check Now", status="Status"},
	ru = {group="Обновления", auto="Автообновление", auto_tip="Проверять int3re/dark-carnival-update при запуске и раз в час. Применять обновление только вне матча. При отключённых версиях int3re только сохранять файл.", check="Проверить", status="Статус"},
}

local language_setting = find_widget("SettingsHidden", "", "", "", "Main", "Language")
local language_name = language_setting and language_setting:List()[language_setting:Get() + 1]
local language_code = language_name and language_name:match("%a+")
local S = TEXT[language_code] or TEXT.en

local function group(name, title)
	local g = PAGES.group(PAGES.shop, name)
	g:ForceLocalization(title)
	return g
end

local upd_group = group("Updates", S.group)
upd_group:Label(UPDATE_REPO)
local ui = {}
ui.auto = upd_group:Find("Auto-Update int3re") or upd_group:Switch("Auto-Update int3re", true, "\u{f033}")
ui.auto:ForceLocalization(S.auto)
ui.auto:ToolTip(S.auto_tip)
ui.status = upd_group:Find("Status") or upd_group:Label(S.status)
pcall(function() ui.status:ForceLocalization(S.status) end)
ui.button = upd_group:Find("Check") or upd_group:Button("Check", function() end)
ui.button:SetCallback(function() UPD.act(UPD.action()) end)
ui.button:Icon("\u{e064}")
ui.button:ForceLocalization(S.check)
UPD.ui = ui
UPD.render()

function updater.OnUpdate()
	UPD.tick()
end

-- OnUpdate stops on the main menu / while paused, but the updater must also work there:
function updater.OnUpdateEx()
	UPD.tick()
end

return updater
end
