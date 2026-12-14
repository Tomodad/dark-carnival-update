return function(scope)
local modern, use, routines, startModern = scope.modern, scope.use, scope.routines, scope.startModern
local cache = scope.cache

if modern then
	-- Share shop, objectives and manual helpers. Keep each navigation grid, threat
	-- function and clock-dependent cooldown on the controller that owns it.
	local common = use("assets.dc_shared")
	local private = {learn_wall=true, blocked_at=true, danger_at=true, dodge_until=true, kiting_until=true}
	local own = {}
	routines.live = setmetatable({}, {
		__index=function(_, k) if private[k] then return own[k] end return common[k] end,
		__newindex=function(_, k, v)
			if private[k] then own[k] = v else common[k] = v end
		end,
	})
	startModern(routines.live)
	cache["assets.dc_stats"] = routines.stats
	function routines.dodging()
		return GameRules.GetGameTime() < (routines.live.dodge_until or 0)
			or common.now() < (common.dodge_until or 0)
	end
else
	local common = use("assets.dc_shared")
	function routines.dodging() return common.now() < (common.dodge_until or 0) end
end
end
