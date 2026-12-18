local function import(key)
    local ok, value = pcall(require, "assets.data.dc_local_4_1_7_zh__" .. key:gsub("/", "__"))
    if not ok then error("module " .. key .. ": " .. tostring(value), 0) end
    return value
end
return import("main")(import)
