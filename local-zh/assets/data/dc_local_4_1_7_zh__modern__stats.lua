return function(scope)
local use, stats_enabled = scope.use, scope.stats_enabled

-- Act 2 pick and win rates per hero, item, augment, souvenir and NPC option, per difficulty.
-- the last download is cached next to the scripts, so it works offline
local JSON = use("assets.JSON")

local REPO = "madonchik123/dc-build-brain"
local BRANCH = "dc-brain-data"

local MIRRORS = {

	"https://raw.githubusercontent.com/" .. REPO .. "/" .. BRANCH .. "/game/%s",
	"https://fastly.jsdelivr.net/gh/" .. REPO .. "@" .. BRANCH .. "/game/%s",
	"https://cdn.jsdelivr.net/gh/" .. REPO .. "@" .. BRANCH .. "/game/%s",
}
local ROOT_MIRRORS = {

	"https://raw.githubusercontent.com/" .. REPO .. "/" .. BRANCH .. "/%s",
	"https://fastly.jsdelivr.net/gh/" .. REPO .. "@" .. BRANCH .. "/%s",
	"https://cdn.jsdelivr.net/gh/" .. REPO .. "@" .. BRANCH .. "/%s",
}
-- below this many games at the player's difficulty, the all-difficulty numbers are shown instead
local MIN_GAMES = 12
local DIFFICULTY = {"Clown", "Joker", "Jester", "Harlequin", "Puppet King", "Insanity"}
local DIFFICULTY_RU = {"Клоун", "Джокер", "Шут", "Арлекин", "Король кукол", "Безумие"}

local M = {
	index = nil, ---@type table?
	heroes = {}, ---@type table<string, table|false>
	files = {}, ---@type table<string, table> per file: busy, ok_at, failed_at (os.clock)
	views = {}, ---@type table<string, table>
	difficulty = nil, ---@type string?
	-- spell icon names on the local hero's ability bar (no _dc), filled by the Build Stats module
	bar = {}, ---@type table<string, boolean>
	status = "idle",
	-- a shop card's numbers show once this many players bought it, or were offered it
	MIN_BUYS = 5,
	MIN_OFFERS = 10,
}

-- io.open can't make folders, so the cache goes into one Umbrella always ships; an Umbrella
-- update may clear it, which only costs a download
local CACHE_DIR = Engine.GetCheatDirectory():gsub("[\\/]$", "") .. "\\assets\\data\\"

local function cache_path(file)
	return CACHE_DIR .. "dc_stats_" .. file:gsub("[/\\]", "_")
end

local function read_file(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local text = f:read("a")
	f:close()
	return text
end

local function write_file(path, text)
	local f = io.open(path, "wb")
	if not f then return end
	f:write(text)
	f:close()
end

-- a download can stop halfway, and then JSON.decode throws
local function decode(text)
	if not text or text == "" then return nil end
	local ok, data = pcall(JSON.decode, JSON, text)
	return ok and type(data) == "table" and data or nil
end

-- The compact hero export contains a separate object per difficulty. Index the
-- outer rows once and keep the regular JSON decoder for each requested object.
-- Noncompact, incomplete or unfamiliar layouts use the full decoder.
local function compact_hero(text)
	local start,head=text:find(',"by_difficulty":{',1,true)
	if not start or text:sub(-2)~="}}" then return end
	local rows,encoded={},{}
	local pos=head+1
	while pos<#text-1 do
		local first,_,key,body=text:find('^"([%w_]+)":()',pos)
		if first~=pos or (key~="all" and not key:match("^%d+$")) or encoded[key] then return end
		local a,b=text:find("^%b{}",body)
		if a~=body then return end
		encoded[key]=text:sub(a,b)
		if b==#text-2 then pos=b+1; break end
		if text:sub(b+1,b+1)~="," then return end
		pos=b+2
	end
	if pos~=#text-1 or not encoded.all then return end
	local hero=decode(text:sub(1,start-1).."}")
	if not hero or type(hero.hero)~="string" then return end
	rows.all=decode(encoded.all)
	if not rows.all then return end
	encoded.all=nil
	hero.by_difficulty=setmetatable(rows,{__index=function(tbl,k)
		local part=encoded[k]
		if not part then return nil end
		encoded[k]=nil
		local row=decode(part)
		if row then tbl[k]=row end
		return row
	end})
	return hero
end

function M.decode_stats(file,text)
	if type(text)=="string" and file:sub(1,7)=="heroes/" and setmetatable then
		local hero=compact_hero(text)
		if hero then return hero end
	end
	return decode(text)
end

---@param file string path under game/
---@param done fun(data: table?, unchanged?:boolean)
local function fetch(file, done, cached, valid)
	local i = 0
	local function try()
		i = i + 1
		if i > #MIRRORS then return done(nil) end
		local timeout_s = (i == 1) and 6 or 15
		local sent = HTTP.Request("GET", string.format(MIRRORS[i], file), {timeout = timeout_s}, function(res)
			local body = tonumber(res and res.code) == 200 and res.response or nil
			if not valid() then return end
			if cached and body and body==read_file(cache_path(file)) then return done(nil,true) end
			local data = M.decode_stats(file,body)
			if not data then return try() end
			write_file(cache_path(file), body)
			done(data)
		end, "dc_stats")
		if sent == false then try() end
	end
	try()
end

local REFRESH = 6 * 3600 -- rebuilt twice daily; version.txt catches updates within 30 min
local VERSION_POLL = 1800 -- lightweight 21-byte version.txt check every 30 min
local RETRY = 60 -- after every mirror failed
local GIVE_UP = 60 -- a request that never answers, e.g. over a map change, counts as failed

local ver_state = {local_ver = nil, checked_at = 0, busy = nil, loaded = false}

local function fetch_text(mirrors, file, done)
	local i = 0
	local function try()
		i = i + 1
		if i > #mirrors then return done(nil) end
		local timeout_s = (i == 1) and 6 or 10
		local sent = HTTP.Request("GET", string.format(mirrors[i], file), {timeout = timeout_s}, function(res)
			local body = tonumber(res and res.code) == 200 and res.response or nil
			local clean = type(body) == "string" and body:match("^%s*(.-)%s*$") or nil
			if not clean or clean == "" or #clean > 64 then return try() end
			done(clean)
		end, "dc_stats_ver")
		if sent == false then try() end
	end
	try()
end

local function invalidate_all_cache()
	for _, st in pairs(M.files) do
		st.ok_at = nil
		st.failed_at = nil
	end
	M.views = {}
end

---Polls the tiny 21-byte version.txt from dc-brain-data and triggers a seamless background refresh
---whenever GitHub Actions publishes a fresh replay batch (twice daily).
function M.check_version(force)
	if not force and not stats_enabled() then return end
	local now = os.clock()
	if not ver_state.loaded then
		ver_state.loaded = true
		local raw = read_file(cache_path("version.txt"))
		ver_state.local_ver = type(raw) == "string" and raw:match("^%s*(.-)%s*$") or nil
		M.version = ver_state.local_ver
	end
	if ver_state.busy then
		if now - ver_state.busy < GIVE_UP then return end
		ver_state.busy = nil
	end
	if (not force) and ver_state.checked_at > 0 and (now - ver_state.checked_at) < VERSION_POLL then return end
	ver_state.busy = now
	fetch_text(ROOT_MIRRORS, "version.txt", function(remote)
		ver_state.busy = nil
		ver_state.checked_at = os.clock()
		if not remote then return end
		local prev = ver_state.local_ver
		if prev ~= remote then
			ver_state.local_ver = remote
			M.version = remote
			write_file(cache_path("version.txt"), remote)
			if prev ~= nil then
				invalidate_all_cache()
				if Log and Log.Write then
					Log.Write(string.format("[DC-Stats] Обновление базы dc-build-brain: %s -> %s", tostring(prev), tostring(remote)))
				end
				M.load_index()
				for npc in pairs(M.heroes) do M.load_hero(npc) end
			elseif Log and Log.Write then
				Log.Write("[DC-Stats] Актуальная база dc-build-brain: " .. tostring(remote))
			end
		end
	end)
end

---Immediately invalidates in-memory freshness timers and re-downloads index + current hero stats.
function M.force_refresh()
	invalidate_all_cache()
	ver_state.checked_at = 0
	M.status = "updating"
	M.check_version(true)
	M.load_index(true)
	for npc in pairs(M.heroes) do M.load_hero(npc, true) end
	local hero = Heroes and Heroes.GetLocal and Heroes.GetLocal() or nil
	if hero then M.load_hero(NPC.GetUnitName(hero), true) end
	if Log and Log.Write then
		Log.Write("[DC-Stats] Запущено принудительное обновление базы dc-build-brain...")
	end
end

-- Cached copy first, then a fresh one: at the first use, after REFRESH, or right after version.txt changes.
-- Cheap enough to call every frame.
local function load(file, store, current)
	local now = os.clock()
	local st = M.files[file]
	if not st then
		st = {}
		M.files[file] = st
		local cached = M.decode_stats(file,read_file(cache_path(file)))
		if cached then store(cached); current=cached end
		st.cached = cached ~= nil
	end
	if st.busy then
		if now - st.busy < GIVE_UP then return end
		st.busy, st.failed_at = nil, now
	end
	if st.ok_at and now - st.ok_at < REFRESH then return end
	if st.failed_at and now - st.failed_at < RETRY then return end
	st.busy = now
	fetch(file, function(data,unchanged)
		if M.files[file] ~= st then return end
		st.busy = nil
		if data or unchanged then
			if data then store(data) end
			st.ok_at = os.clock()
		else
			st.failed_at = os.clock()
		end
		M.status = (data or unchanged) and "ok" or (st.cached and "cached" or "offline")
	end,current~=nil and current~=false,function() return M.files[file]==st and st.busy==now end)
end

function M.load_index(force)
	if not force and not stats_enabled() then return end
	M.check_version(false)
	load("index.json", function(data)
		M.index = data
		M.views = {}
	end,M.index)
end

local hero_files = {}

---@param npc string npc_dota_hero_*
function M.load_hero(npc, force)
	if not force and not stats_enabled() then return end
	M.check_version(false)
	local file = hero_files[npc]
	if not file then
		if type(npc) ~= "string" or not npc:find("^npc_dota_hero_[%w_]+$") then return end
		file = "heroes/" .. npc:gsub("^npc_dota_hero_", "") .. ".json"
		hero_files[npc] = file
	end
	-- Keep at most 2 recent hero JSON tables in Lua memory (LRU) so GC pauses stay ~1ms instead of 7ms+
	-- without thrashing if pick-screen preloader and local hero briefly differ.
	M._hero_lru = M._hero_lru or {}
	M._hero_lru[npc] = os.clock()
	local h_cnt = 0
	for _ in pairs(M.heroes) do h_cnt = h_cnt + 1 end
	if h_cnt > 2 or (h_cnt == 2 and M.heroes[npc] == nil) then
		local oldest_k, oldest_t = nil, math.huge
		for other in pairs(M.heroes) do
			if other ~= npc then
				local ot = M._hero_lru[other] or 0
				if ot < oldest_t then oldest_k, oldest_t = other, ot end
			end
		end
		if oldest_k then
			M.heroes[oldest_k] = nil
			M._hero_lru[oldest_k] = nil
			local ofile = hero_files[oldest_k]
			if ofile then
				M.files[ofile] = nil
			end
			M.views = {}
		end
	end
	if M.heroes[npc] == nil then M.heroes[npc] = false end
	load(file, function(data)
		if M.heroes[npc] == nil then return end
		M.heroes[npc] = data
		M._hero_lru[npc] = os.clock()
		M.views = {}
	end,M.heroes[npc])
end

local diff_lower = scope.utf8_lower

local function read_hud_difficulty(quick)
	if not (Panorama and Panorama.GetPanelByName) then return nil end
	local function pcall1(fn, ...) local ok, r = pcall(fn, ...); if ok then return r end end
	-- Never walk Panorama while the shop overlay is open (adds hundreds of panels to CustomUIRoot).
	local croot = pcall1(Panorama.GetPanelByName, "CustomUIRoot", false)
	if croot and pcall1(croot.HasClass, croot, "ShopIsOpen") then return nil end
	local found = nil
	local function check_txt(t)
		if type(t) ~= "string" or t == "" or #t > 48 then return nil end
		local lt = diff_lower(t)
		if lt:find("клоун", 1, true) or lt == "clown" or lt:find("clown", 1, true) then return 1 end
		if lt:find("джокер", 1, true) or lt == "joker" or lt:find("joker", 1, true) then return 2 end
		if lt:find("шут", 1, true) or lt == "jester" or lt:find("jester", 1, true) then return 3 end
		if lt:find("арлекин", 1, true) or lt:find("harlequin", 1, true) then return 4 end
		if lt:find("король кукол", 1, true) or lt:find("король марионет", 1, true) or lt:find("puppet king", 1, true) then return 5 end
		if lt:find("безум", 1, true) or lt:find("insanity", 1, true) or lt:find("madness", 1, true) then return 6 end
		return nil
	end
	local skip_ids = {
		shopframe = true, basicitemscontainer = true, enchantmentscrollscontainer = true,
		limitedtimeofferscontainer = true, inventoryaugmentgrid = true, eventnpcdialog = true,
		scoreboard = true, minimap_container = true, abilities = true, inventory_items = true,
		shop = true, hudchat = true, combat_events = true,
	}
	local seen = {}
	local visited = 0
	local function walk(p, depth, in_ctx)
		if not p or found or depth > 6 or visited >= 220 or seen[p] then return end
		seen[p] = true
		if not pcall1(p.IsValid, p) then return end
		if pcall1(p.IsVisible, p) == false then return end
		visited = visited + 1
		local pid = (pcall1(p.GetID, p) or ""):lower()
		if pid ~= "" and skip_ids[pid] then return end
		local ctx = in_ctx or pid:find("diff", 1, true) or pid:find("ascension", 1, true) or pcall1(p.HasClass,p,"AscensionLabel")
		if ctx and pcall1(p.GetPanelType, p) == "Label" then
			local txt = pcall1(p.GetText, p)
			local d = check_txt(txt)
			if d then found = d return end
		end
		local n = pcall1(p.GetChildCount, p) or 0
		for i = 0, n - 1 do
			local ch = pcall1(p.GetChild, p, i)
			if ch then walk(ch, depth + 1, ctx) end
			if found or visited >= 220 then return end
		end
	end
	-- Only inspect Dark Carnival's own panels (never walk all 3000+ panels of DotaHud!)
	local dhud = pcall1(Panorama.GetPanelByName, "DotaHud", false)
    -- Prefer the actual difficulty badge. Walking the first 220 children
    -- misses it after reload and unrelated enemy labels can contain "Clown".
    -- The live HUD has one ID. The level and label containers are CSS
    -- classes, and the localized labels are siblings of the badge.
    local function inspect(root)
        if not root or found then return end
        local badge=pcall1(root.FindChildTraverse,root,"AscensionLevelBadge")
        if badge and pcall1(badge.IsVisible,badge)~=false then
            local parent=pcall1(badge.GetParent,badge)
            if parent and pcall1(parent.HasClass,parent,"AscensionLevelContainer") then
                walk(parent,0,true)
            end
        end
        if not found then
            local old=pcall1(root.FindChildTraverse,root,"AscensionLevelContainer")
                or pcall1(root.FindChildTraverse,root,"AscensionLabelContainer")
            if old then walk(old,0,true) end
        end
    end
    inspect(dhud)
    if croot~=dhud then inspect(croot) end
    if found or quick then return found end
    local roots = {}
	if dhud then
		local dc_hud = pcall1(dhud.FindChildTraverse, dhud, "DarkCarnivalGameHUD")
		if dc_hud then roots[#roots + 1] = dc_hud end
		local dc_sel = pcall1(dhud.FindChildTraverse, dhud, "DarkCarnivalHeroSelect")
		if dc_sel then roots[#roots + 1] = dc_sel end
	end
	if croot then roots[#roots + 1] = croot end
	for _, r in ipairs(roots) do
		walk(r, 0, false)
		if found then break end
	end
	return found
end

-- Reads current match difficulty (1=Clown .. 6=Insanity):
-- Lobby JSON is checked first (O(1), 0 DOM cost); HUD badge cross-check runs at most 3 times with backoff
-- and never while the shop is open, preventing periodic full-HUD freezes.
local function clear_difficulty()
    M.difficulty,M._diff_from_hud=nil,nil
    M._hud_diff_next,M._hud_diff_tries,M._lobby_diff_next=0,0,0
end

-- Cache a badge we actually saw, scoped to this match only. The lobby can
-- return zero after a Lua reload. It must not downgrade an ongoing run.
local function sync_match(t,force)
    if not GameRules.GetMatchID or (not force and t<(M._diff_check or 0)) then return end
    M._diff_check=t+1
    local ok,mid=pcall(GameRules.GetMatchID)
    if not ok or not tonumber(mid) or tonumber(mid)<=0 then return end
    local id=tostring(mid)
    if id==M._diff_match then return end
    if M._diff_match then clear_difficulty() end
    M._diff_match=id
    local pref=scope.Config
    if not pref then return end
    if not M._diff_from_hud and pref.ReadString then
        local loaded,receipt=pcall(pref.ReadString,"dc_session","last_badge","")
        local key,value
        if loaded and type(receipt)=="string" then key,value=receipt:match("^(.-)/([1-6])$") end
        if key==id and value then M.difficulty,M._diff_from_hud=value,true end
    elseif M._diff_from_hud and M.difficulty and pref.WriteString then
        pcall(pref.WriteString,"dc_session","last_badge",id.."/"..M.difficulty)
    end
end

function M.read_difficulty(force_hud)
    local t_now=os.clock()
    sync_match(t_now,force_hud)
    if M.difficulty and M._diff_from_hud and not force_hud then return M.difficulty end
	if (not M.difficulty or M.difficulty=="1") and not M._diff_from_hud and (force_hud or t_now >= (M._lobby_diff_next or 0)) then
		M._lobby_diff_next = t_now + 2.0
		local ok, raw = pcall(GameRules.GetLobbyObjectJson)
		local level = ok and type(raw) == "string" and tonumber(raw:match('"custom_difficulty"%s*:%s*(%d+)'))
		if level and level<=6 then
			local d = (level == 0) and 1 or level
			M.difficulty = tostring(d)
		end
	end
	local tries = M._hud_diff_tries or 0
	if force_hud or t_now >= (M._hud_diff_next or 0) then
		M._hud_diff_tries = tries + 1
		M._hud_diff_next = t_now + (tries == 0 and 1.5 or (tries == 1 and 3.0 or 6.0))
		local hud_d = read_hud_difficulty(tries>=3 and not force_hud)
		if hud_d then
			M.difficulty = tostring(hud_d)
			M._diff_from_hud = true
            local pref=scope.Config
            if M._diff_match and pref and pref.WriteString then
                pcall(pref.WriteString,"dc_session","last_badge",M._diff_match.."/"..M.difficulty)
            end
            return M.difficulty
		end
	end
	return M.difficulty
end

---@param key string? difficulty key from the data, "all" or a number as text
---@param ru boolean?
function M.difficulty_name(key, ru)
	if not key or key == "all" then return ru and "Все" or "All" end
	local n = tonumber(key) or 0
	local names = ru and DIFFICULTY_RU or DIFFICULTY
	return (names[math.min(n, 6)] or "?") .. (n > 6 and (" +" .. (n - 6)) or "")
end

-- by-name lookups for one hero and difficulty, built once per data load
local function make_view(d, key)
	local v = {data = d, key = key, shop = {}, items = {}, augments = {}, by_ability = {}, souvenirs = {}, dialogs = {}, path = {},
		smart_core = {}, smart_list = {}, scrolls = {}, lto = {}}
	for _, s in ipairs(d.shop or {}) do v.shop[s.item] = s end
	for _, s in ipairs(d.scrolls or {}) do v.scrolls[s.augment] = s end
	for _, s in ipairs(d.lto or {}) do v.lto[s.item] = s end
	for _, s in ipairs(d.items or {}) do v.items[s.item] = s end
	-- under 30% of winners isn't core
	for _, s in ipairs(d.build_path or {}) do
		if (s.share or 0) >= 0.3 then v.path[s.item] = s end
	end
	-- Usability-first WR x PickRate ranking from full endgame items:
	-- Empirical Bayes shrinkage (K=80) + lower confidence bound (0.55*SE) prevents tiny-sample outliers
	-- (e.g. 1 game Wind Lace 100% WR) or niche win-more items (12% pick Trident) from outranking proven core items.
	local games = d.games or 0
	local base_wr = d.wr or 0.5
	if games >= 20 and type(d.items) == "table" then
		local min_n = games < 200 and math.max(15, math.floor(games * 0.08)) or math.max(25, math.floor(games * 0.06))
		local prior_k = 80.0
		local ranked = {}
		local function eval_items(min_rate, min_safe_d, allow_zero_post)
			for _, it in ipairs(d.items) do
				local n = it.n or 0
				local wr = it.wr
				local rate = it.rate or 0
				local skip_dodge_item = (it.item == "item_cyclone" or it.item == "item_wind_waker")
				if it.item and not skip_dodge_item and wr and n >= min_n and rate >= min_rate then
					local already = false
					for _, ex in ipairs(ranked) do
						if ex.item == it.item then already = true; break end
					end
					if not already then
						local post_wr = (wr * n + base_wr * prior_k) / (n + prior_k)
						local post_delta = post_wr - base_wr
						local se = math.sqrt(math.max(1e-6, wr * (1.0 - wr)) / n)
						local safe_delta = post_delta - 0.55 * se
						if safe_delta >= min_safe_d or (allow_zero_post and post_delta >= 0.0 and rate >= 0.14) then
							local r_cap = math.min(rate, 0.70)
							local eff_d = math.max(0, safe_delta)
							local score = r_cap * 0.36 + eff_d * (0.14 + 0.86 * (r_cap ^ 0.72))
							ranked[#ranked + 1] = {
								item = it.item, score = score, delta = post_delta,
								safe_delta = safe_delta, rate = rate, wr = wr, n = n,
							}
						end
					end
				end
			end
		end
		eval_items(0.08, 0.010, false)
		-- Fallback for very high base-WR / sparse heroes where <4 items clear +1% LCB above hero average
		if #ranked < 4 then
			eval_items(0.14, -0.015, true)
		end
		table.sort(ranked, function(a, b) return a.score > b.score end)
		for rank = 1, math.min(12, #ranked) do
			local e = ranked[rank]
			e.rank = rank
			e.proven_core = (rank <= 7 and (e.rate or 0) >= 0.14)
			v.smart_core[e.item] = e
			v.smart_list[rank] = e
		end
	end
	for _, s in ipairs(d.souvenirs or {}) do v.souvenirs[s.souvenir] = s end
	for npc, options in pairs(d.dialogs or {}) do
		local t = {}
		for _, o in ipairs(options) do t[o.option] = o end
		v.dialogs[npc] = t
	end
	for _, a in ipairs(d.augments or {}) do
		v.augments[a.augment] = a
		v.by_ability[#v.by_ability + 1] = a
	end
	return v
end

---Stats for a hero at the current difficulty, falling back to all difficulties when that sample is thin.
---@param npc string
---@return table?
function M.view(npc)
	M.load_hero(npc)
	local hero = M.heroes[npc]
	if not hero then return nil end
	local diff = M.read_difficulty()
	local cache_key = npc .. ":" .. (diff or "all")
	local v = M.views[cache_key]
	if v then return v end
	local by = hero.by_difficulty or {}
	local key = diff and by[diff] and (by[diff].games or 0) >= MIN_GAMES and diff or "all"
	if not by[key] then return nil end
	v = make_view(by[key], key)
	M.views[cache_key] = v
	return v
end

---Augments for one ability, best win rate first. Augment names start with the ability name.
---@param v table
---@param ability string
function M.augments_for(v, ability)
	if not (v and ability) then return {} end
	local cache = v._aug_for_c
	if not cache then cache = {}; v._aug_for_c = cache end
	local hit = cache[ability]
	if hit then return hit end
	local base = ability:gsub("_dc$", "")
	local list = {}
	for _, a in ipairs(v.by_ability) do
		if a.augment:sub(1, #ability + 1) == ability .. "_" or a.augment:sub(1, #base + 1) == base .. "_" then list[#list + 1] = a end
	end
	table.sort(list, function(a, b) return a.wr > b.wr end)
	cache[ability] = list
	return list
end

-- words of a stat line or a data name, lower case, without plural s: "MOVEMENT SLOW: 10%" -> movement, slow
local function words(text, into)
	for w in text:lower():gmatch("%a+") do
		into[(w:gsub("s$", ""))] = true
	end
	return into
end

---Which augment a scroll card sells. The card shows the ability and the stat lines; the data
---names augments by ability plus the stats they change (crystal_maiden_freezing_field_radius_slows),
---so the best word overlap wins.
---@param v table
---@param ability string? the card's socket id: an ability name, or a souvenir's item name
---@param lines string[]
---@return string? name as the data has it
function M.match_augment(v, ability, lines)
	if not (v and ability) then return nil end
	local cache = v._match_aug_c
	if not cache or (v._match_aug_n or 0) > 256 then
		cache = {}
		v._match_aug_c, v._match_aug_n = cache, 0
	end
	local ckey = ability .. "\0" .. (lines and #lines > 0 and table.concat(lines, "\1") or "")
	local cached = cache[ckey]
	if cached ~= nil then return cached or nil end
	local base = ability:gsub("^item_dark_carnival_", ""):gsub("_dc$", "")
	local prefix = base .. "_"
	local plen = #prefix
	local want = {}
	for _, line in ipairs(lines or {}) do words(line:match("^[^:]+") or line, want) end
	local best, best_score
	local function consider(name)
		if name:sub(1, plen) ~= prefix then return end
		local score, seen_w = 0, nil
		for w in name:sub(plen + 1):lower():gmatch("%a+") do
			local stem = w:gsub("s$", "")
			if want[stem] and (not seen_w or not seen_w[stem]) then
				seen_w = seen_w or {}
				seen_w[stem] = true
				score = score + 1
			end
		end
		if not best or score > best_score then best, best_score = name, score end
	end
	for name in pairs(v.scrolls) do consider(name) end
	for name in pairs(v.augments) do consider(name) end
	cache[ckey] = best or false
	v._match_aug_n = (v._match_aug_n or 0) + 1
	return best
end

-- The dialog data names NPCs by their entity class (Tubby, OgreMagi, ...); the HUD event uses
-- the unit name. Crumpy's unit is the souvenir dealer.
---@param unit string npc_dota_dark_carnival_funhouse_event_npc_*
function M.npc_kind(unit)
	local short = unit:gsub("^npc_dota_dark_carnival_funhouse_event_npc_", "")
	if short:find("crumpy", 1, true) then return "SouvenirDealer", short end
	return (short:gsub("_(%a)", string.upper):gsub("^%a", string.upper)), short
end

---Tier list rows for the current difficulty (or all).
function M.tiers()
	local index = M.index
	if not index then return nil end
	local diff = M.read_difficulty()
	local key = diff and index.tiers[diff] and #index.tiers[diff] > 0 and diff or "all"
	return index.tiers[key], key, index.difficulties[key]
end

--#region Badges
-- small stacked tags over the game's panels: a coloured letter, then the number
local font = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, 700)
M.font = font
M.GOOD = Color(120, 225, 120, 255)
M.BAD = Color(235, 105, 100, 255)
M.GOLD = Color(242, 193, 78, 255)
M.PLAIN = Color(225, 225, 230, 255)

---@param rate number?
function M.pct(rate)
	return rate and string.format("%.1f%%", rate * 100) or "–"
end

-- green above the reference win rate, red below, plain when it's about the same
---@param wr number?
---@param base number?
function M.tone(wr, base)
	if not wr or not base then return M.PLAIN end
	if wr > base + 0.02 then return M.GOOD end
	if wr < base - 0.02 then return M.BAD end
	return M.PLAIN
end

---@param x number
---@param y number
---@param rows {[1]: string, [2]: string, [3]: Color}[] letter, text, letter colour
---@param size number? text size, 12 by default
---@param right boolean? x is the right edge
---@return number height
function M.badges(x, y, rows, size, right)
	size = size or 12
	local row_h = size + 6
	for i, row in ipairs(rows) do
		local value = Render.TextSize(font, size, row[2])
		local w = row_h + value.x + 8
		local bx = right and (x - w) or x
		local by = y + (i - 1) * (row_h + 2)
		Render.FilledRect(Vec2(bx, by), Vec2(bx + w, by + row_h), Color(12, 10, 16, 215), 4, Enum.DrawFlags.RoundCornersAll)
		Render.FilledRect(Vec2(bx, by), Vec2(bx + row_h, by + row_h), Color(row[3].r, row[3].g, row[3].b, 60), 4, Enum.DrawFlags.RoundCornersLeft)
		local letter = Render.TextSize(font, size, row[1])
		Render.Text(font, size, row[1], Vec2(bx + (row_h - letter.x) / 2, by + (row_h - letter.y) / 2), row[3])
		Render.Text(font, size, row[2], Vec2(bx + row_h + 4, by + (row_h - value.y) / 2), row[3] == M.PLAIN and M.PLAIN or Color(235, 235, 240, 255))
	end
	return #rows * (row_h + 2)
end
--#endregion

function M.reset()
    clear_difficulty()
    M._diff_match,M._diff_check=nil,nil
	M._hero_lru = {}
	M.views = {}
	-- Release old hero stats tables between matches so multi-game sessions never bloat Lua GC
	M.heroes = {}
	for f in pairs(M.files) do
		if f ~= "index.json" then M.files[f] = nil end
	end
	if collectgarbage then pcall(collectgarbage, "step", 200) end
end

return M
end
