return function(scope)
local use, UPDATE_REPO = scope.use, scope.UPDATE_REPO
local updater = {}
local UPD = use("assets.dc_updater")
local PAGES = use("assets.dc_menu")

local TEXT = {
	en = {group="Updates", auto="Auto-update", auto_tip="Check int3re/dark-carnival-update on startup and hourly. Apply outside matches only. With int3re releases disabled, only save the file.", check="Check Now", status="Status"},
	ru = {group="Обновления", auto="Автообновление", auto_tip="Проверять int3re/dark-carnival-update при запуске и раз в час. Применять обновление только вне матча. При отключённых версиях int3re только сохранять файл.", check="Проверить", status="Статус"},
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
ui.status = upd_group:Find("Status") or upd_group:Label("Status")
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
