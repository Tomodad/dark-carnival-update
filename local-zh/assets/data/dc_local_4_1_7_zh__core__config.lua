return function()
-- Some builds lack the persistent Config service. Keep the menu usable for
-- the session, but do not trigger a restart that would forget the update.
if Config and Config.ReadInt and Config.ReadString and Config.WriteInt and Config.WriteString then
	return Config, true
end
local data = {}
local function read(section, key, fallback)
	local value = data[section .. "/" .. key]
	if value == nil then return fallback end
	return value
end
local function write(section, key, value)
	data[section .. "/" .. key] = value
end
Log.Write("[DarkCarnival] Config unavailable. Session settings only. Automatic installation paused.")
return {ReadInt = read, ReadString = read, WriteInt = write, WriteString = write}, false
end
