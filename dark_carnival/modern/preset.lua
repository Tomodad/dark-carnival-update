return function(scope)
local Config = scope.Config
local use, preset_switch = scope.use, scope.preset_switch

local M = {}
local PAGES = use("assets.dc_menu")

-- Hide legacy Umbrella CFG test widgets on hot-reload
for _, wn in ipairs({"Auto Apply CFG", "Apply Umbrella CFG", "Test Auto Queue", "CFG Status"}) do
	local ow = PAGES.find(PAGES.autoplay, "Umbrella CFG", wn)
	if ow and ow.Visible then pcall(ow.Visible, ow, false) end
end

-- Global preset is opt-in. Applying it can change developer mode and match acceptance.
local GLOBAL_SETTINGS = {
	{label = "Developer Mode",       val = true, path = {"SettingsHidden", "", "", "", "Main", "Developer Mode"}},
	{label = "Match Accept",         val = true, path = {"Miscellaneous", "Other", "Match Accept", "Main", "Auto Accept", "Enable"}},
	{label = "Match Accept Delay=0", val = 0,    path = {"Miscellaneous", "Other", "Match Accept", "Main", "Auto Accept", "Delay"}},
}

local UMB_BOOLS = {
	{"General", "Enable Dark Carnival", true},
	{"Minigames Helpers", "Cannonball Auto Fire", true},
	{"Minigames Helpers", "Collect Unicycle Race Rewards", true},
	{"Minigames Helpers", "Mystery Boxes Auto Open", true},
	{"Minigames Helpers", "Rolling Globe Helper", true},
	{"Minigames Helpers", "Unicycle Race Helper", true},
	{"Path Tokens", "Enabled", true},
}


local function find_path(p)
	if not (Menu and Menu.Find and type(p) == "table") then return nil end
	local ok, w = pcall(Menu.Find, p[1], p[2], p[3], p[4], p[5], p[6])
	return ok and w or nil
end

local function find_umb(group, widget)
	if not (Menu and Menu.Find) then return nil end
	local ok, w = pcall(Menu.Find, "Miscellaneous", "Other", "Dark Carnival", "Main", group, widget)
	if ok and w then return w end
	local ok2, w2 = pcall(Menu.Find, "Miscellaneous", "Other", "Dark Carnival", "", group, widget)
	if ok2 and w2 then return w2 end
	return nil
end

local done_base = (Config and Config.ReadInt and Config.ReadInt("dc_first_run", "applied_v2", 0) == 1) or false
local done = done_base
local tries, next_t = 0, 0

local function apply_once()
	if done then return end
	if not done_base then
		local main_w = find_umb("General", "Enable Dark Carnival")
		if not main_w then return end
		local touched = 0
		for _, entry in ipairs(GLOBAL_SETTINGS) do
			local w = find_path(entry.path)
			if w and w.Get and w.Set then
				local ok_g, cur = pcall(w.Get, w)
				if ok_g and cur ~= entry.val then
					pcall(w.Set, w, entry.val)
					touched = touched + 1
				end
			end
		end
		for _, row in ipairs(UMB_BOOLS) do
			local w = find_umb(row[1], row[2])
			if w and w.Get and w.Set then
				local ok_g, cur = pcall(w.Get, w)
				if ok_g and cur ~= row[3] then
					pcall(w.Set, w, row[3])
					touched = touched + 1
				end
			end
		end
		done_base = true
		if Config and Config.WriteInt then
			pcall(Config.WriteInt, "dc_first_run", "applied_v2", 1)
		end
		if Log and Log.Write then
			Log.Write(string.format("[DarkCarnival] First-run Umbrella defaults applied (%d updated).", touched))
		end
	end
	done = done_base
end


local function tick()
	if not preset_switch:Get() then return end
	if done or tries >= 15 then return end
	local t = os.clock()
	if t < next_t then return end
	next_t = t + 1.0
	tries = tries + 1
	apply_once()
end

function M.OnFrame() tick() end
function M.OnUpdateEx() tick() end

return M
end
