return function(scope)
local Config = scope.Config
local use, compatibility, preset_switch, modern = scope.use, scope.compatibility, scope.preset_switch, scope.modern
local releases, UPDATE_CONFIG, release_name, vnum = scope.releases, scope.UPDATE_CONFIG, scope.release_name, scope.vnum
local settings, DC_VERSION = scope.settings, scope.DC_VERSION

do
	local ru = use("assets.dc_menu").language == "ru"
	compatibility:ForceLocalization(ru and "Классический режим 2.1" or "Classic mode 2.1")
	compatibility:ToolTip(ru and "Перезагрузите скрипты после смены режима." or "Reload scripts after switching profiles.")
	preset_switch:ForceLocalization(ru and "Применить настройки Umbrella" or "Apply Umbrella preset")
	preset_switch:ToolTip(ru and "Один раз включить режим разработчика, автопринятие матчей без задержки и помощников мини-игр." or "Enable developer mode, instant match acceptance and minigame helpers once.")
	preset_switch:Visible(modern)
	releases:Visible(modern)
	releases:ForceLocalization(ru and "Использовать версии int3re" or "Use int3re releases")
	releases:ToolTip(ru
		and "Загружать установленную версию из int3re/dark-carnival-update. Выключите и перезагрузите скрипты для возврата к встроенной версии."
		or "Load the installed build from int3re/dark-carnival-update. Disable and reload scripts to return to the bundled version.")
	if modern and releases:Get() then
		local version = Config.ReadString(UPDATE_CONFIG, "installed", "")
		local prior = Config.ReadString(UPDATE_CONFIG, "previous", "")
		if release_name(version) then
			for _, candidate in ipairs({version, prior}) do
				local name = release_name(candidate)
				if name and (candidate == version or vnum(candidate) < vnum(version)) then
					-- Point the bootstrap at the fallback before loading it to avoid retrying a broken release.
					if candidate ~= version then
						Config.WriteString(UPDATE_CONFIG, "installed", candidate)
						Config.WriteString(UPDATE_CONFIG, "previous", "")
					end
					local ok, api = pcall(require, "assets.data." .. name)
					if ok and type(api) == "table" and type(api.OnUpdate) == "function" then return api end
					Config.WriteString(UPDATE_CONFIG, "failed", version)
					Log.Write("[DarkCarnival] Cannot load " .. name .. ", rolling back")
				end
				if prior == version then break end
			end
			Config.WriteString(UPDATE_CONFIG, "installed", "")
			Config.WriteString(UPDATE_CONFIG, "previous", "")
		end
	end
	settings:Label((ru and "Активная версия " or "Active version ") .. (modern and DC_VERSION or "2.1"))
end
end
