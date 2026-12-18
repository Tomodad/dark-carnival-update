return function(scope)
local __pchan = {sig = nil, since = 0, cf = nil, ch = nil, cv = false}

local function __reset_pchan()
	__pchan.off_until = nil
	__pchan.sig, __pchan.since = nil, 0
	__pchan.cf, __pchan.ch, __pchan.cv = nil, nil, false
end

-- Callers that KNOW the capture is over (e.g. every outpost reports complete) can silence the modifier-based
-- pseudo-channel for a few seconds; otherwise a leftover channel modifier kept the hero "channelling" ~6.5s (idle).
local function __suppress_pchan(until_t)
	__pchan.off_until = until_t
	__pchan.cf, __pchan.ch, __pchan.cv = nil, nil, false
end

local function __hero_channel_like(hero)
	if not hero then return false end
	local f = scope.routines.frame
	if f and __pchan.cf == f and __pchan.ch == hero then return __pchan.cv end
	-- Native channels are always trustworthy.
	if NPC.IsChannellingAbility(hero) then
		__pchan.sig, __pchan.since = nil, 0
		__pchan.cf, __pchan.ch, __pchan.cv = f, hero, true
		return true
	end
	-- Strict pseudo-channel match for Dark Carnival channels (outpost / chest / box) —
	-- explicitly EXCLUDE post-capture buffs/cooldowns/auras (which used to freeze hero AFK for 5-10s after capture!).
	local PSEUDO_CAP = 6.5
	if __pchan.off_until and os.clock() < __pchan.off_until then
		__pchan.cf, __pchan.ch, __pchan.cv = f, hero, false
		return false
	end
	local names = {}
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local dur = Modifier.GetDuration(m) or 0
		-- Real channel modifiers have short bounded duration (0..10.5s), never permanent (-1) or long 15..60s buffs!
		-- Check duration FIRST to skip ~95% of permanent buffs/souvenirs/affixes without allocating strings.
		if dur >= 0 and dur <= 10.5 then
			local mn = (Modifier.GetName(m) or ""):lower()
			local is_post_or_buff = mn:find("complete", 1, true) or mn:find("captured", 1, true)
				or mn:find("buff", 1, true) or mn:find("bonus", 1, true) or mn:find("cooldown", 1, true)
				or mn:find("reward", 1, true) or mn:find("aura", 1, true) or mn:find("done", 1, true)
				or mn:find("finished", 1, true) or mn:find("speed", 1, true) or mn:find("damage", 1, true)
				or mn:find("armor", 1, true) or mn:find("regen", 1, true) or mn:find("heal", 1, true)
				or mn:find("affix", 1, true) or mn:find("watcher", 1, true) or mn:find("souvenir", 1, true)
			if not is_post_or_buff then
				if mn:find("channel_outpost", 1, true) or mn:find("channeling", 1, true)
					or mn:find("channelling", 1, true) or mn:find("capturing", 1, true)
					or mn:find("open_chest", 1, true) or mn:find("channel_chest", 1, true)
					or mn:find("teleport_then_delete", 1, true) then
					names[#names + 1] = mn
				end
			end
		end
	end
	local res
	if #names == 0 then
		__pchan.sig, __pchan.since = nil, 0
		res = false
	else
		table.sort(names)
		local sig = table.concat(names, "|")
		local t = os.clock()
		if __pchan.sig ~= sig then
			__pchan.sig, __pchan.since = sig, t
			res = true
		else
			res = (t - (__pchan.since or t)) <= PSEUDO_CAP
		end
	end
	__pchan.cf, __pchan.ch, __pchan.cv = f, hero, res
	return res
end
scope.__reset_pchan = __reset_pchan
scope.__suppress_pchan = __suppress_pchan
scope.__hero_channel_like = __hero_channel_like
end
