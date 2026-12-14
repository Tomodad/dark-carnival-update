return function(import)
	local function initialize()
		local catalog = import("core/catalog")
		local settings = import("core/settings")()
		settings.Config, settings.persistent = import("core/config")()
		local modules = {}
		local function start(profile, name)
			local group = catalog.groups[name]
			if not group then return import(name)(profile) end
			local session = setmetatable({}, {__index = profile})
			local result
			for _, path in ipairs(group) do
				result = import(path)(session)
			end
			return result
		end

		local function profile_for(names)
			local profile = setmetatable({modules = modules, cache = {}, import = import}, {__index = settings})
			function profile.use(id)
				if profile.cache[id] ~= nil then return profile.cache[id] end
				local path = names[id]
				if not path then return require(id) end
				local service = start(profile, path)
				profile.cache[id] = service
				return service
			end
			return profile
		end

		local function add(profile, id, path)
			local controller = start(profile, path)
			modules[#modules + 1] = {id, controller}
			return controller
		end

		local classic = profile_for(catalog.classic)
		local installed = start(classic, "core/version")
		if installed then return installed end
		start(classic, "shop/locks")

		function classic.startModern(shared)
			local profile = profile_for(catalog.modern)
			profile.DC_DEV_BUILD = false
			profile.cache["assets.dc_shared"] = shared
			start(profile, "modern/channel")
			add(profile, "hazard_field", "fight/preview")
			add(profile, "selfplay", "selfplay")
			add(profile, "history", "selfplay/history")
			add(profile, "autoplay", "lobby")
			add(profile, "build", "shop")
			add(profile, "stats", "modern/stats_overlay")
			add(profile, "updater", "modern/update_menu")
			add(profile, "achievements", "achievements/dashboard")
			add(profile, "tg_party", "party")
			add(profile, "first_run", "modern/preset")
		end

		start(classic, "core/bridge")
		local modern = settings.modern
		local room = add(classic, modern and "room_events" or "selfplay", "classic/selfplay")
		if modern then
			-- Share room events while keeping one owner of input, camera and session.
			room.OnUpdate, room.OnUpdateEx, room.OnDraw = nil, nil, nil
			room.OnChatEvent, room.OnPreReload = nil, nil
		end
		add(classic, "danger", "classic/danger")
		if not modern then add(classic, "autoplay", "classic/lobby") end
		add(classic, "combo", "shared/combo")
		add(classic, "sniper", "shared/sniper")
		add(classic, modern and "shop_planner" or "build", "classic/shop")
		if not modern then add(classic, "stats", "classic/stats_overlay") end
		add(classic, "helper", "shared/helpers")
		local suite = start(classic, "core/dispatch")
		Log.Write("[DarkCarnival] " .. settings.DC_VERSION .. " loaded (" .. (modern and "modern" or "classic 2.1") .. ")")
		return suite
	end

	-- 3.7.0 already generated the versioned entry on disk. It calls this
	-- factory directly, without the 3.7.1 top-level launcher's path guard.
	local previous
	pcall(function()
		local path = package.path
		local clean = path:gsub("^;+", ""):gsub(";+$", ""):gsub(";;+", ";")
		if clean ~= path and clean ~= "" then
			package.path = clean
			previous = path
		end
	end)
	if not previous then return initialize() end
	local ok, suite = pcall(initialize)
	package.path = previous
	if not ok then error(suite, 0) end
	return suite
end
