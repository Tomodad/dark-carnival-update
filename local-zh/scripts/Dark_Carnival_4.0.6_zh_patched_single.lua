-- Dark Carnival local DevBuild 4.1.7; isolated entry with rollback.
local function log(message)
    if Log and Log.Write then Log.Write("[DarkCarnival bootstrap] " .. message) end
end
log("DevBuild 4.1.7 entry started")
local previous
pcall(function()
    local path = package.path
    local clean = path:gsub("^;+", ""):gsub(";+$", ""):gsub(";;+", ";")
    if clean ~= path and clean ~= "" then package.path = clean; previous = path end
end)
local function launch()
    for _, name in ipairs({"assets.data.dc_local_4_1_7_zh", "assets.data.dc_local_4_1_3_zh"}) do
        log("loading " .. name)
        -- A reload may reuse the Lua VM. Recreate this suite, not shared modules.
        pcall(function()
            local cache = package.loaded
            if cache and type(cache[name]) == "table" then cache[name] = nil end
        end)
        local ok, suite = pcall(require, name)
        if ok and type(suite) == "table" and type(suite.OnUpdate) == "function" then
            log("scripts -> " .. name .. " (local zh; updates disabled)")
            return suite
        end
        log(name .. " failed: " .. (ok and "invalid OnUpdate" or tostring(suite)))
    end
    return {}
end
local ok, suite = pcall(launch)
if previous then package.path = previous end
if not ok then log(tostring(suite)); return {} end
return suite
