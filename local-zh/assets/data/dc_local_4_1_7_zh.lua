-- Local 4.1.7 zh. Preflight the entire set before initializing UI.
local base = "assets.data.dc_local_4_1_7_zh__"
local revision = "dc417m_3098e3f3f715"
local diagnostic = "dc417d_93fb1e02a9dc"
local active = revision
local function message(text)
    pcall(function() Log.Write("[DC-Patch] " .. text .. " rev=" .. active) end)
end
local function select_set(list)
    local set = {}
    for _,key in ipairs(list) do
        local name = "assets.data." .. active .. "__" .. key:gsub("/", "__")
        local ok, factory = pcall(require, name)
        if not ok or type(factory) ~= "function" then return nil,key end
        set[key] = factory
    end
    return set
end
local patch,missing = select_set({"modern/build_data", "selfplay/dialogs", "shop/buyer", "shop/menu", "shop/npc", "shop/panels", "shop/strategy"})
if not patch then
    message("fallback to previous: " .. missing)
    active = "dc417z_711a6f493470"
    patch,missing = select_set({"selfplay/dialogs", "shop/buyer", "shop/menu", "shop/npc", "shop/strategy"})
    if not patch then message("fallback to original: " .. missing) end
end
if patch and active == revision then
    active = diagnostic
    local pair,absent = select_set({"shop/buyer", "shop/strategy"})
    if pair then
        for k,v in pairs(pair) do patch[k] = v end
    else
        active = revision
        message("diagnostic fallback to milu: " .. absent)
    end
end
local final = "dc417f_b31ffdc71343"
if patch and active == diagnostic then
    active = final
    local upgrade,absent = select_set({"shop/buyer", "shop/plan", "shop/final"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = diagnostic
        message("shop-final fallback to diagnostics: " .. absent)
    end
end
local safe = "dc417s_1f24ac70395c"
if patch and active == final then
    active = safe
    local upgrade,absent = select_set({"shop/buyer", "shop/panels"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = final
        message("shop-safe fallback to finals: " .. absent)
    end
end
local budget = "dc417b_a53b7bf4e9a8"
if patch and active == safe then
    active = budget
    local upgrade,absent = select_set({"shop/buyer", "shop/strategy"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = safe
        message("shop-budget fallback to safe: " .. absent)
    end
end
local endgame = "dc417e_883e68abe42c"
if patch and active == budget then
    active = endgame
    local upgrade,absent = select_set({"shop/buyer", "shop/final", "modern/augments", "shop/plan", "shop/value", "shop/team"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = budget
        message("shop-end fallback to budget: " .. absent)
    end
end
local recovery = "dc417r_4bdd74fc6dc3"
if patch and active == endgame then
    active = recovery
    local upgrade,absent = select_set({"shop/adaptive", "selfplay/world", "selfplay/combat", "selfplay/brain"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = endgame
        message("supply fallback to shop-end: " .. absent)
    end
end
local guard = "dc417g_b05e1fd3f846"
if patch and active == recovery then
    active = guard
    local upgrade,absent = select_set({"core/dispatch", "shop/buyer", "shop/final", "shop/strategy", "shop/adaptive", "shop/team", "fight/aim", "fight/core", "fight/dodger", "fight/registry", "heroes/crystal_maiden", "heroes/dawnbreaker", "heroes/invoker", "heroes/largo", "heroes/legion_commander", "selfplay/hud", "modern/augments", "shop/plan", "shop/value", "modern/build_data"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = recovery
        message("guard fallback to supply: " .. absent)
    end
end
local relic = "dc417r_61b24c5f8118"
if patch and active == guard then
    active = relic
    local upgrade,absent = select_set({"shop/npc"})
    if upgrade then
        patch["shop/npc"] = upgrade["shop/npc"]
    else
        active = guard
        message("relic fallback to guard: " .. absent)
    end
end
local focus = "dc417f_6e33dbccc178"
if patch and active == relic then
    active = focus
    local upgrade,absent = select_set({"shop/adaptive", "shop/value", "shop/npc"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = relic
        message("focus fallback to relic: " .. absent)
    end
end
local sortrev = "dc417o_d7f478dacd4a"
if patch and active == focus then
    active = sortrev
    local upgrade,absent = select_set({"shop/menu", "shop/buyer", "shop/lineup"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = focus
        message("sort fallback to focus: " .. absent)
    end
end
local receipt = "dc417p_0c061ce45ff0"
if patch and active == sortrev then
    active = receipt
    local upgrade,absent = select_set({"shop/buyer", "shop/final"})
    if upgrade then
        for k,v in pairs(upgrade) do patch[k]=v end
    else
        active = sortrev
        message("receipt fallback to sort: " .. absent)
    end
end
local function import(key)
    if patch and patch[key] then return patch[key] end
    local ok, value = pcall(require, base .. key:gsub("/", "__"))
    if not ok then error("module " .. key .. ": " .. tostring(value), 0) end
    return value
end
local suite = import("main")(import)
if patch and type(suite) == "table" and type(suite.OnUpdate) == "function" then
    message(active == receipt and "4.1.7 zh receipt+sort+focus+relic+guard+supply+shop-end+shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == sortrev and "4.1.7 zh sort+focus+relic+guard+supply+shop-end+shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == focus and "4.1.7 zh focus+relic+guard+supply+shop-end+shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == relic and "4.1.7 zh relic+guard+supply+shop-end+shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == guard and "4.1.7 zh guard+supply+shop-end+shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == recovery and "4.1.7 zh supply+shop-end+shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == endgame and "4.1.7 zh shop-end+shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == budget and "4.1.7 zh shop-budget+shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == safe and "4.1.7 zh shop-safe+shop-final+refresh-diag+milu+shop+souvenir loaded" or active == final and "4.1.7 zh shop-final+refresh-diag+milu+shop+souvenir loaded" or active == diagnostic and "4.1.7 zh refresh-diag+milu+shop+souvenir loaded" or active == revision and "4.1.7 zh milu+shop+souvenir loaded" or "4.1.7 zh shop+souvenir loaded")
end
return suite
