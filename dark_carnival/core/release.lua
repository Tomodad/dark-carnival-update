return function()
local release = {}

-- A release is Lua for older clients. New clients extract named factories as
-- plain files, without evaluating the network response during installation.
function release.unpack(body, version, repo)
	if #body < 150000 or #body > 16777216 then return nil end
	local header = '-- @dc-part core/bootstrap\nlocal DC_VERSION = "' .. version ..
		'"\nlocal UPDATE_REPO = "' .. repo .. '"\nlocal factories = {}\n-- @dc-count '
	if body:sub(1, #header) ~= header then return nil end
	local count, cursor = body:match("^(%d%d?%d?)\n()", #header + 1)
	if not count or tonumber(count) > 400 then return nil end
	local files, names = {}, {}
	local ending = "\nend\n-- @dc-end\n"
	for _ = 1, tonumber(count) do
		local key, first = body:match('^factories%["([a-z0-9_/]+)"%] = function%(%)\n()', cursor)
		if not key or #key > 90 or names[key] or key:find("__", 1, true) or key:find("//", 1, true) or key:find("_/", 1, true)
			or not key:match("^[a-z]") or key:find("/[^a-z]") or key:sub(-1) == "/" then return nil end
		local last, stop = body:find(ending, first, true)
		if not last or body:sub(first, first + 6) ~= "return " then return nil end
		local code = body:sub(first, last)
		names[key] = code
		files[#files + 1] = {key = key, code = code}
		cursor = stop + 1
	end
	local settings = names["core/settings"]
	if not settings or not names.main or not names["core/catalog"] or not names["core/release"]
		or not names["modern/updater"] then return nil end
	if settings:match('local DC_VERSION = "([^"]+)"') ~= version
		or settings:match('local UPDATE_REPO = "([^"]+)"') ~= repo then return nil end
	if body:sub(cursor) ~= 'local function import(name)\n\treturn assert(factories[name], name)()\nend\nlocal suite = import("main")(import)\nreturn suite\n' then return nil end
	return files
end

-- Keep paths flat in the existing assets/data directory. The old version
-- remains selected until every file and the final entry point are verified.
function release.install(files, folder, name, stage)
	local prefix = name .. "__"
	for _, part in ipairs(files) do
		local path = folder .. prefix .. part.key:gsub("/", "__") .. ".lua"
		if not stage(path, part.code) then return false end
	end
	local entry = 'local function import(key)\n\treturn require("assets.data.' .. prefix ..
		'" .. key:gsub("/", "__"))\nend\nreturn import("main")(import)\n'
	return stage(folder .. name .. ".lua", entry)
end

return release
end
