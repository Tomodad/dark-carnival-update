return function()
-- Dark Carnival for Umbrella, modular release.
-- v3.5.0 source https://github.com/vovchikscripts/dark-carnival-update/commit/081f875b30ce0208d22ec4f3acd2188a9fd857a0
-- 3.6.0: event rewards, build planning and arena tactics informed by Wintreist/dark-carnaval @ 47f7f0f.
-- One controller per activity. The modern controller owns the session and can use individual 2.1 routines.
-- The compatibility setting takes effect on script reload so no handlers are swapped mid-match.
local function extension(api, name)
	if not api then return nil end
	local ok, value = pcall(function() return api[name] end)
	if ok then return value end
end

-- Optional integrations may be absent from an Umbrella build.
local integrations = {
	callbacks = function() return CallbacksManager end,
	animation = function() return ZHelpers end,
	sleeps = function() return DODGER_SLEEPS end,
	json = function() return JSON end,
}
local function integration(name)
	local ok, value = pcall(integrations[name])
	if ok then return value end
end

-- Some Umbrella builds expose these extra methods. Keep the documented fallbacks.
local optional = {
	modelName = extension(Entity, "GetModelName"),
	specialValue = extension(Ability, "GetSpecialValueFor") or Ability.GetLevelSpecialValueFor,
	isDouble = extension(NPC, "IsTempestDouble"),
	aoeRadius = extension(Ability, "GetAOERadius"),
	commandRestricted = extension(NPC, "IsCommandRestricted"),
}
function optional.panelEnabled(panel)
	local check = extension(panel, "IsEnabled")
	if type(check) == "function" then return check(panel) end
end

local function learned(hero, name)
	local ab = NPC.GetAbility(hero, name)
	return ab ~= nil and (Ability.GetLevel(ab) or 0) > 0
end

local settings = Menu.Create("Miscellaneous", "Other", "Dark Carnival", "Dark Carnival", "Version")
local compatibility = settings:Find("Classic 2.1") or settings:Switch("Classic 2.1", false)
local modern = not compatibility:Get()
local preset_switch = settings:Find("Apply Umbrella preset") or settings:Switch("Apply Umbrella preset", false)
local DC_VERSION = "3.7.1"
local UPDATE_REPO = "int3re/dark-carnival-update"
local UPDATE_CONFIG = "dc_int3re"
local releases = settings:Find("Use int3re releases") or settings:Switch("Use int3re releases", true)

-- A downloaded bundle includes this same bootstrap. Only delegate to a strictly newer build.
local function vnum(version)
	if type(version) ~= "string" or #version > 11 then return 0 end
	local a, b, c = version:match("^(%d+)%.(%d+)%.(%d+)$")
	if not a or #a > 3 or #b > 3 or #c > 3 then return 0 end
	return tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c)
end
local function release_name(version)
	if vnum(version) <= vnum(DC_VERSION) then return nil end
	return "dc_int3re_" .. version:gsub("%.", "_")
end
local routines = {}
-- Modes 0..2 are the same in both menus. 3 keeps the adaptive 3.6 defaults.
function routines.exit_buffer(mode, danger, corridor)
	if mode == 3 then return danger and 10 or (corridor and 8 or 5) end
	if mode == 2 then return 18 end
	if mode == 1 then return danger and 9 or 5 end
	return danger and 15 or (corridor and 12 or 8)
end

function routines.hunt_range(mode, left, reach, danger)
	if mode == 2 then
		return left > 26 and math.max(3000, reach) or (left > 14 and math.max(2000, reach) or (left > 6 and 1050 or 550))
	end
	if mode == 1 then return left > 12 and 6500 or (left > 6 and 2000 or 650) end
	return (left > 18 and not danger) and 5800
		or (left > 11 and math.max(2600, reach) or (left > 6 and 1150 or 520))
end
local function stats_enabled()
	return Engine.GetLevelNameShort() == "camp"
		and ((routines.play_switch and routines.play_switch:Get()) or (routines.build_switch and routines.build_switch:Get()))
end

-- Six-part menu paths point to top-level widgets. The extra two arguments are for gear entries.
local function find_widget(tab, section, category, page, group, name)
	local ok, widget = pcall(Menu.Find, tab, section, category, page, group, name)
	if ok then return widget end
end

return {
	extension = extension,
	integration = integration,
	optional = optional,
	learned = learned,
	settings = settings,
	compatibility = compatibility,
	modern = modern,
	preset_switch = preset_switch,
	DC_VERSION = DC_VERSION,
	UPDATE_REPO = UPDATE_REPO,
	UPDATE_CONFIG = UPDATE_CONFIG,
	releases = releases,
	vnum = vnum,
	release_name = release_name,
	routines = routines,
	stats_enabled = stats_enabled,
	find_widget = find_widget,
}
end
