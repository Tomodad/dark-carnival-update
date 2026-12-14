-- Umbrella entry point. Keep the dark_carnival directory next to this file.
local function import(name)
	local path = name:gsub("/", ".")
	return require("dark_carnival." .. path)
end

return import("main")(import)
