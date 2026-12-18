return function(scope)
local Config = scope.Config
local use, preset_switch = scope.use, scope.preset_switch
local releases, UPDATE_CONFIG, release_name, vnum = scope.releases, scope.UPDATE_CONFIG, scope.release_name, scope.vnum
local settings = scope.settings

do
	-- An older bootstrap may have created this widget before starting the installed release.
	local previous_switch = settings:Find("Classic 2.1")
	if previous_switch then previous_switch:Visible(false) end
	local ru = use("assets.dc_menu").language == "ru"
	preset_switch:ForceLocalization(ru and "Доп. настройки Umbrella" or "Extra Umbrella settings")
	preset_switch:ToolTip(ru and "Один раз включить режим разработчика, автопринятие матчей без задержки и помощников мини-игр." or "Enable developer mode, instant match acceptance and minigame helpers once.")
	preset_switch:Visible(true)
	releases:Visible(true)
	releases:ForceLocalization(ru and "Использовать версии int3re" or "Use int3re releases")
	releases:ToolTip(ru
		and "Загружать установленную версию из int3re/dark-carnival-update. Выключите и перезагрузите скрипты для возврата к встроенной версии."
		or "Load the installed build from int3re/dark-carnival-update. Disable and reload scripts to return to the bundled version.")
	if releases:Get() and not scope.DC_DEV_BUILD then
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
	settings:ForceLocalization((ru and "Система  ·  " or "System  ·  ") .. scope.VERSION_LABEL)
end
end
