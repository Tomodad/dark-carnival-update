return function(scope)
local use, UPDATE_REPO = scope.use, scope.UPDATE_REPO
local updater = {}
local UPD = use("assets.dc_updater")
local PAGES = use("assets.dc_menu")

local TEXT = {
	en = {group="Updates", auto="Auto-update", auto_tip="Check int3re/dark-carnival-update on startup and hourly. In-match installation requires the backstage switch. With int3re releases disabled, only save the file.", check="Check Now", status="Status"},
	ru = {group="Обновления", auto="Автообновление", auto_tip="Проверять int3re/dark-carnival-update при запуске и раз в час. Для установки в матче включите обновление за кулисами. При отключённых версиях int3re только сохранять файл.", check="Проверить", status="Статус"},
}

local S = PAGES.is_ru and TEXT.ru or TEXT.en
local upd_group = PAGES.group("Dark Carnival", "Updates")
upd_group:ForceLocalization(S.group)
local ui = {}
-- Keep the old per-profile preference as the backing value for 3.8.0 rollback.
local old = PAGES.group(PAGES.shop, "Updates")
local id = "Auto-Update int3re"
local saved = old:Find(id) or old:Switch(id, true)
old:Visible(false)
ui.auto = upd_group:Find(id) or upd_group:Switch(id, saved:Get(), "\u{f021}")
ui.auto:SetCallback(function()
	if saved:Get() ~= ui.auto:Get() then saved:Set(ui.auto:Get()) end
end)
ui.auto:ForceLocalization(S.auto)
ui.auto:ToolTip(S.auto_tip .. "\nGitHub  ·  " .. UPDATE_REPO)
ui.backstage = upd_group:Find("Update backstage") or upd_group:Switch("Update backstage", false)
ui.backstage:ForceLocalization(PAGES.is_ru and "Обновлять за кулисами" or "Update backstage")
ui.backstage:ToolTip(PAGES.is_ru
	and "При включённом автообновлении и версиях int3re проверять каждый перерыв. После магазина при запасе от 20 с перезапускает все Lua-скрипты."
	or "With auto-update and int3re releases enabled, check each break. After shopping with at least 20s left, reloads all Lua scripts.")
ui.status = upd_group:Find("Status") or upd_group:Label("Status")
pcall(function() ui.status:ForceLocalization(S.status) end)
ui.button = upd_group:Find("Check") or upd_group:Button("Check", function() end)
ui.button:SetCallback(function() UPD.act(UPD.action()) end)
ui.button:Icon("\u{e064}")
ui.button:ForceLocalization(S.check)
if scope.DC_DEV_BUILD then
	ui.auto:Set(false)
	saved:Set(false)
	ui.backstage:Set(false)
	pcall(function() ui.auto:Disabled(true) end)
	pcall(function() ui.backstage:Disabled(true) end)
end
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
