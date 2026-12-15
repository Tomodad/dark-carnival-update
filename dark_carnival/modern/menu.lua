return function(scope)
local find_widget = scope.find_widget

-- Dark Carnival script tabs inside Miscellaneous > Other > Dark Carnival
-- (right next to Auto-Search and Minigames Helpers).
-- Third-level tab titles cannot be relabeled dynamically, so they follow the menu language.
local language_setting = find_widget("SettingsHidden", "", "", "", "Main", "Language")
local language_name = language_setting and language_setting:List()[language_setting:Get() + 1]
local language = language_name and language_name:match("%a+")
local ru = language == "ru"

local M = {
	is_ru = ru,
	language = language,
	fight = ru and "Бой (вручную)" or "Combat",
	helpers = ru and "Помощники и ESP" or "Helpers & ESP",
	autoplay = ru and "Бот" or "Autoplay",
	pick = ru and "Лобби" or "Lobby",
	shop = ru and "Лавка" or "Shop",
}

-- Create the groups in reading order. Controllers still start in dependency order.
local groups = {}
---@param page string
---@param name string
---@return CMenuGroup
function M.group(page, name)
	local section = groups[page]
	if not section then section = {}; groups[page] = section end
	if not section[name] then section[name] = Menu.Create("Miscellaneous", "Other", "Dark Carnival", page, name) end
	return section[name]
end

function M.prepare()
	local quick = M.group("Dark Carnival", "Navigation")
	quick:ForceLocalization(ru and "Быстрый доступ" or "Quick access")
	M.group("Dark Carnival", "Updates")
	local function tab(page, id, icon, names)
		for _, name in ipairs(names) do M.group(page, name) end
		local target = M.group(page, names[1])
		local button = quick:Find(id) or quick:Button(id, function() end)
		button:Icon(icon)
		button:ForceLocalization(page)
		button:SetCallback(function() target:Open() end)
	end
	tab(M.autoplay, "Go to bot", "\u{f544}", {
		"Self-Play", "What It Does", "Compatibility", "Dodger v4", "Summons", "Auto-Leave", "Run History",
	})
	tab(M.pick, "Go to lobby", "\u{f007}", {"Hero Select", "Upgrades", "Achievements", "Telegram & Party"})
	tab(M.shop, "Go to shop", "\u{f290}", {"Build Helper", "Inventory", "Auto-Buy"})
	local swap = M.group(M.shop, "Inventory")
	for _, where in ipairs({quick, M.group(M.autoplay, "Self-Play")}) do
		local button = where:Find("Go to item swaps") or where:Button("Go to item swaps", function() end)
		button:Icon("\u{f362}")
		button:ForceLocalization(ru and "Свап предметов" or "Item swaps")
		button:SetCallback(function() swap:Open() end)
	end
	tab(M.fight, "Go to combat", "\u{f05b}", {"Combo", "Sniper"})
	tab(M.helpers, "Go to helpers", "\u{f06e}", {"Visuals"})
end

-- Keep saved values when a dependent field is folded away.
function M.reveal(toggle, ...)
	local children = {...}
	local function refresh()
		local on = toggle:Get()
		for _, child in ipairs(children) do child:Visible(on) end
	end
	toggle:SetCallback(refresh)
	refresh()
end

---@param page string
---@param group string
---@param widget string
function M.find(page, group, widget)
	return find_widget("Miscellaneous", "Other", "Dark Carnival", page, group, widget)
end

return M
end
