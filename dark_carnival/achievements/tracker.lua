return function(scope)
local use, routines = scope.use, scope.routines

-- Achievements tracker and persistent progress cache
-- (Souvenirs 186, Relics 22, Difficulty 5+ Cogliacci clears 31).
local JSON = use("assets.JSON")
local protobuf = use("protobuf")
local ITEM_IDS = use("assets.dc_item_ids")

local M = {
	souvenirs = {},
	pending_souvenirs = {},
	relics = {},
	pending_relics = {},
	diff5_heroes = {},
	pending_diff5 = {},
	gc_actions = {},
	gc_stats = {},
	account_id = nil,
	gc_ready = { event = false, stats = false },
	mode_souvenirs = false,
	mode_relics = false,
	mode_diff5 = false,
	mode_diff5_autobuy = true,
	first_boss_cleared = false,
	gc_meta = {},
	collection_recent = {},
}

-- Exact GC Event 54 action_id -> hero short name for Difficulty 5+ clears (verified from CMsgDOTAGetEventPointsResponse)
M.GC_HERO_ACTION_ID = {
	[14231] = "axe",
	[14232] = "crystal_maiden",
	[14233] = "dark_seer",
	[14234] = "gyrocopter",
	[14235] = "hoodwink",
	[14236] = "invoker",
	[14237] = "kez",
	[14238] = "kunkka",
	[14239] = "largo",
	[14240] = "legion_commander",
	[14241] = "lina",
	[14242] = "marci",
	[14243] = "mirana",
	[14244] = "muerta",
	[14245] = "shredder",
	[14246] = "snapfire",
	[14247] = "sniper",
	[14248] = "techies",
	[14249] = "troll_warlord",
	[14250] = "venomancer",
	[14251] = "void_spirit",
	[14252] = "arc_warden",
	[14253] = "bex",
	[14254] = "dawnbreaker",
	[14255] = "dazzle",
	[14256] = "keeper_of_the_light",
	[14257] = "mars",
	[14258] = "oracle",
	[14259] = "spirit_breaker",
	[14260] = "ursa",
	[14261] = "windrunner",
}

-- Exact GC CMsgClientToGCDarkCarnivalGetPlayerStatsResponse antique ID -> item name
M.GC_ANTIQUE_ID = {
	[940]   = "item_wand_of_the_brine",
	[12299] = "item_dc_paladin_sword",
	[12305] = "item_dc_spell_prism",
	[12307] = "item_dc_timeless_relic",
	[12311] = "item_dc_elven_tunic",
	[12322] = "item_watchers_gaze",
	[12326] = "item_treads_of_ermacor",
	[12328] = "item_dc_vambrace",
	[12330] = "item_slippers_of_the_abyss",
	[12335] = "item_necronomicon_4",
	[12340] = "item_dc_penta_edged_sword",
	[12342] = "item_dc_trickster_cloak",
	[12344] = "item_dc_havoc_hammer",
	[12348] = "item_dc_telescope",
	[12354] = "item_dc_ballista",
	[12356] = "item_dc_giants_ring",
	[12657] = "item_dc_minotaur_horn",
	[12709] = "item_dc_force_boots",
	[12724] = "item_dc_khanda",
	[12761] = "item_dc_princes_knife",
	[13244] = "item_dc_trident",
	[13404] = "item_dc_devils_will",
	[13450] = "item_dc_apex",
	[13452] = "item_dc_arcanists_armor",
	[13454] = "item_dc_vindicators_axe",
	[13456] = "item_dc_vermillion_robe",
}

M.GC_STAT_NAMES = {
	"games_played", "games_beaten", "second_form_defeats", "total_kills",
	"most_kills_in_run", "total_damage", "most_damage_in_run",
	"most_damage_in_beaten_run", "highest_ability_level", "total_healing", "total_gold",
}

-- Reverse ID -> item_name lookup + authoritative set of real souvenir keys built once from assets.dc_item_ids
local ID_TO_ITEM = {}
local VALID_SOUVENIRS = {}
if type(ITEM_IDS) == "table" then
	for iname, iid in pairs(ITEM_IDS) do
		local n = tonumber(iid)
		if n and type(iname) == "string" and not ID_TO_ITEM[n] then
			ID_TO_ITEM[n] = iname
		end
		if type(iname) == "string" and iname:find("^item_dark_carnival_relic_") then
			local sk = iname:gsub("^item_dark_carnival_relic_", "")
			if sk ~= "" then VALID_SOUVENIRS[sk] = true end
		end
	end
end
for iid, iname in pairs(M.GC_ANTIQUE_ID) do
	ID_TO_ITEM[iid] = iname
end
local HAS_VALID_SV_LIST = next(VALID_SOUVENIRS) ~= nil

-- Exact 0..30 hero index order observed in DOTATooltipDarkCarnivalAchievement & GC Event 54 (14000/14300/14400+idx)
M.DIFF5_HERO_ORDER = {
	"arc_warden", "axe", "bex", "crystal_maiden", "dark_seer", "dawnbreaker", "dazzle",
	"gyrocopter", "hoodwink", "invoker", "keeper_of_the_light", "kez", "kunkka", "largo",
	"legion_commander", "lina", "marci", "mars", "mirana", "muerta", "oracle",
	"snapfire", "sniper", "spirit_breaker", "techies", "shredder", "troll_warlord",
	"ursa", "venomancer", "void_spirit", "windrunner",
}

local CACHE_DIR = Engine.GetCheatDirectory():gsub("[\\/]$", "") .. "\\assets\\data\\"
local CACHE_FILE = CACHE_DIR .. "dc_ach_cache.json"

local CYR_UP_TO_LO = {
	["А"]="а",["Б"]="б",["В"]="в",["Г"]="г",["Д"]="д",["Е"]="е",["Ё"]="ё",["Ж"]="ж",["З"]="з",["И"]="и",["Й"]="й",
	["К"]="к",["Л"]="л",["М"]="м",["Н"]="н",["О"]="о",["П"]="п",["Р"]="р",["С"]="с",["Т"]="т",["У"]="у",["Ф"]="ф",
	["Х"]="х",["Ц"]="ц",["Ч"]="ч",["Ш"]="ш",["Щ"]="щ",["Ъ"]="ъ",["Ы"]="ы",["Ь"]="ь",["Э"]="э",["Ю"]="ю",["Я"]="я",
}
local function utf8_lower(s)
	if type(s) ~= "string" or s == "" then return "" end
	local out = s:lower()
	out = out:gsub("[\xD0\xD1][\x80-\xBF]", function(ch) return CYR_UP_TO_LO[ch] or ch end)
	return out
end
M.utf8_lower = utf8_lower

-- Exact 26 Dark Carnival Antiques (Relics) recognized by Valve GC `collected_antique_ids` (9144).
-- Previously this table also included 25 non-antique DC items (Hydra's Breath, Specialist's Array, Ristul's, etc.)
-- which caused in-game mark_relic() to inflate the bot's relic counter far above actual GC progress!
M.RELIC_ITEMS = {}
for _, iname in pairs(M.GC_ANTIQUE_ID) do
	M.RELIC_ITEMS[iname] = true
end

-- Map texture stems seen in Dashboard/Shop icons -> item_dc_* name.
local TEX_TO_RELIC = {}
for item_name in pairs(M.RELIC_ITEMS) do
	local short = item_name:gsub("^item_", "")
	TEX_TO_RELIC[short] = item_name
	local no_dc = short:gsub("^dc_", "")
	if not TEX_TO_RELIC[no_dc] then TEX_TO_RELIC[no_dc] = item_name end
end

local function read_file(path)
	local f = io.open(path, "rb")
	if not f then return nil end
	local s = f:read("a")
	f:close()
	return s
end

local function write_file(path, text)
	local f = io.open(path, "wb")
	if not f then return false end
	f:write(text)
	f:close()
	return true
end

local function j_encode(tbl)
	if not (JSON and JSON.encode) then return nil end
	local ok, res = pcall(JSON.encode, JSON, tbl)
	if ok and type(res) == "string" then return res end
	local ok2, res2 = pcall(JSON.encode, tbl)
	return ok2 and type(res2) == "string" and res2 or nil
end

local function j_decode(str)
	if not (JSON and JSON.decode and type(str) == "string" and str ~= "") then return nil end
	local ok, res = pcall(JSON.decode, JSON, str)
	if ok and type(res) == "table" then return res end
	local ok2, res2 = pcall(JSON.decode, str)
	return ok2 and type(res2) == "table" and res2 or nil
end

function M.parse_lobby_outcome(raw_or_tbl)
	local tbl = type(raw_or_tbl) == "table" and raw_or_tbl or (type(raw_or_tbl) == "string" and j_decode(raw_or_tbl) or nil)
	local mo, mid = nil, ""
	if tbl then
		mo = tbl.match_outcome
		if tbl.match_id and tostring(tbl.match_id) ~= "0" then mid = tostring(tbl.match_id) end
	elseif type(raw_or_tbl) == "string" then
		mo = raw_or_tbl:match('"match_outcome"%s*:%s*"([^"]+)"') or tonumber(raw_or_tbl:match('"match_outcome"%s*:%s*(%d+)'))
		mid = raw_or_tbl:match('"match_id"%s*:%s*"?(%d+)"?') or ""
	end
	local out = nil
	mo = tonumber(mo) or mo
	if mo == 2 or (type(mo) == "string" and mo:find("RadVictory", 1, true)) then
		out = "win"
	elseif mo == 3 or (type(mo) == "string" and mo:find("DireVictory", 1, true)) then
		out = "loss"
	end
	return out, mid
end

-- Only a verified local win can bridge the delay before Event 54
-- catches up. A provisional clear is scoped to this account and season.
local function recent_win(stamp)
	local age=os.time()-(tonumber(stamp) or 0)
	return age>=0 and age<=1800
end

function M.save()
	local payload = j_encode({
		account_id = M.account_id,
		souvenirs = M.souvenirs,
		relics = M.relics,
		diff5_heroes = M.diff5_heroes,
		pending_diff5 = M.pending_diff5,
		gc_season = M.gc_season,
		gc_actions = M.gc_actions,
		collection_recent = M.collection_recent,
		updated_at = os.time(),
	})
	if payload then write_file(CACHE_FILE, payload) end
end

local function clean_souvenir_key(key)
	if not key or key == "" then return "" end
	local id = tonumber(tostring(key):match("^id_(%d+)$") or key)
	if id then key = ID_TO_ITEM[id] or ("id_" .. tostring(id)) end
	return tostring(key)
		:gsub("^modifier_item_dark_carnival_relic_", "")
		:gsub("^modifier_dark_carnival_relic_", "")
		:gsub("^item_dark_carnival_relic_", "")
		:gsub("^dark_carnival_relic_", "")
end

function M.load()
	if M._loaded then return end
	M._loaded = true
	local data = j_decode(read_file(CACHE_FILE))
	if not data then return end
	M.account_id = tonumber(data.account_id)
	if type(data.collection_recent)=="table" then
		local valid={}
		for _,name in ipairs(M.DIFF5_HERO_ORDER) do valid[name]=true end
		for i=1,math.min(31,#data.collection_recent) do
			local name=data.collection_recent[i]
			if valid[name] then
				M.collection_recent[#M.collection_recent+1]=name
				valid[name]=nil
			end
		end
	end
	local pruned = false
	if type(data.souvenirs) == "table" then
		local clean_s = {}
		for raw, v in pairs(data.souvenirs) do
			local k = clean_souvenir_key(raw)
			if v and (not HAS_VALID_SV_LIST or VALID_SOUVENIRS[k] or tostring(k):find("^id_%d+$")) then
				clean_s[k] = true
			elseif v then
				pruned = true
			end
		end
		M.souvenirs = clean_s
	end
	if type(data.relics) == "table" then
		local clean_r = {}
		for k, v in pairs(data.relics) do
			if v and M.RELIC_ITEMS[k] then
				clean_r[k] = true
			elseif v then
				pruned = true
			end
		end
		M.relics = clean_r
	end
	if type(data.diff5_heroes) == "table" then M.diff5_heroes = data.diff5_heroes end
	if type(data.gc_actions) == "table" then M.gc_actions = data.gc_actions end
	M.gc_season=tonumber(data.gc_season)
	if type(data.pending_diff5)=="table" then
		for _,name in ipairs(M.DIFF5_HERO_ORDER) do
			local stamp=data.pending_diff5[name]
			if stamp and recent_win(stamp) then
				M.pending_diff5[name],M.diff5_heroes[name]=stamp,true
			elseif stamp then M.diff5_heroes[name]=nil end
		end
	end
	if pruned then M.save() end
end

M.load()

local function tbl_count(t)
	local n = 0
	for _, v in pairs(t) do
		if v then n = n + 1 end
	end
	return n
end

function M.counts()
	for name,stamp in pairs(M.pending_diff5) do
		if not recent_win(stamp) then M.pending_diff5[name],M.diff5_heroes[name]=nil,nil end
	end
	return tbl_count(M.souvenirs), tbl_count(M.relics), tbl_count(M.diff5_heroes), tbl_count(M.pending_souvenirs)
end

function M.souvenir_mode() return M.mode_souvenirs == true end
function M.relic_mode() return M.mode_relics == true end
function M.diff5_mode() return M.mode_diff5 == true end

function M.has_souvenir(key)
	local k = clean_souvenir_key(key)
	if k == "" then return false end
	return M.souvenirs[k] == true or M.pending_souvenirs[k] == true
end

function M.mark_pending_souvenir(key)
	local k = clean_souvenir_key(key)
	if k == "" or M.souvenirs[k] or M.pending_souvenirs[k] then return false end
	-- Reject internal sub-modifiers (e.g. tailwind_stack, tailwind_counter, overload_empowered, goblins_greed_gold)
	if HAS_VALID_SV_LIST and not VALID_SOUVENIRS[k] then return false end
	if M.first_boss_cleared then
		M.souvenirs[k] = true
		M.save()
		Log.Write("[DC-Ach] Зачтён сувенир (после 1-го босса): " .. k)
	else
		M.pending_souvenirs[k] = true
		Log.Write("[DC-Ach] Подобран сувенир (ждёт 1-го босса): " .. k)
	end
	return true
end

function M.commit_pending_souvenirs()
	M.first_boss_cleared = true
	local added_sv, added_rl = 0, 0
	for k, v in pairs(M.pending_souvenirs) do
		if v and not M.souvenirs[k] then
			M.souvenirs[k] = true
			added_sv = added_sv + 1
		end
	end
	M.pending_souvenirs = {}
	for k, v in pairs(M.pending_relics) do
		if v and M.RELIC_ITEMS[k] and not M.relics[k] then
			M.relics[k] = true
			added_rl = added_rl + 1
		end
	end
	M.pending_relics = {}
	if added_sv > 0 or added_rl > 0 then
		M.save()
		Log.Write(string.format("[DC-Ach] После босса зачтено: сувениров +%d (всего %d), реликвий +%d (всего %d/22)",
			added_sv, tbl_count(M.souvenirs), added_rl, tbl_count(M.relics)))
	end
end

function M.reset_run()
	M.pending_souvenirs = {}
	M.pending_relics = {}
	M.first_boss_cleared = false
end

function M.is_relic(item_name)
	return item_name ~= nil and M.RELIC_ITEMS[item_name] == true
end

function M.has_relic(item_name)
	return item_name ~= nil and (M.relics[item_name] == true or M.pending_relics[item_name] == true)
end

function M.is_target_relic(item_name)
	return M.mode_relics == true and M.is_relic(item_name) and not M.has_relic(item_name)
end

function M.mark_relic(item_name)
	if not item_name or not M.is_relic(item_name) or M.relics[item_name] or M.pending_relics[item_name] then return false end
	if M.first_boss_cleared then
		M.relics[item_name] = true
		M.save()
		Log.Write("[DC-Ach] Зачтена реликвия (после 1-го босса): " .. item_name .. string.format(" (всего %d/22)", tbl_count(M.relics)))
	else
		M.pending_relics[item_name] = true
		Log.Write("[DC-Ach] Собрана реликвия (ждёт 1-го босса / GC): " .. item_name)
	end
	return true
end

function M.has_diff5(hero_short)
	if not hero_short then return false end
	local h = tostring(hero_short):gsub("^npc_dota_hero_", "")
	return M.diff5_heroes[h] == true and (not M.pending_diff5[h] or recent_win(M.pending_diff5[h]))
end

function M.mark_diff5(hero_short)
	if not hero_short then return false end
	local h = tostring(hero_short):gsub("^npc_dota_hero_", "")
	if h == "" or M.has_diff5(h) then return false end
	local valid=false
	for _,name in ipairs(M.DIFF5_HERO_ORDER) do if name==h then valid=true; break end end
	if not valid then return false end
	M.pending_diff5[h]=os.time()
	M.diff5_heroes[h] = true
	M.save()
	Log.Write("[DC-Ach] Зачтён герой для 5+ сложности: " .. h .. string.format(" (всего %d/31)", tbl_count(M.diff5_heroes)))
	return true
end

local function decimal_sub(a, b)
	a, b = tostring(a or ""), tostring(b or "")
	if not a:match("^%d+$") or not b:match("^%d+$") then return nil end
	local out, borrow, bi = {}, 0, #b
	for ai = #a, 1, -1 do
		local da = tonumber(a:sub(ai, ai))
		local db = 0
		if bi > 0 then db, bi = tonumber(b:sub(bi, bi)) or 0, bi - 1 end
		local d = da - borrow - db
		if d < 0 then d, borrow = d + 10, 1 else borrow = 0 end
		out[#out + 1] = tostring(d)
	end
	if borrow ~= 0 or bi > 0 then return nil end
	local res = table.concat(out):reverse():gsub("^0+", "")
	return res ~= "" and res or "0"
end

local function gc_account_id()
	if not (GC and GC.GetSteamID) then return nil end
	local ok, sid = pcall(GC.GetSteamID)
	if not ok or sid == nil then return nil end
	local s = tostring(sid)
	if not s:match("^%d+$") then return nil end
	if #s <= 10 then return tonumber(s) end
	local acc = decimal_sub(s, "76561197960265728")
	local n = acc and tonumber(acc) or nil
	return (n and n > 0) and n or nil
end

local function bind_account(acc)
	-- If user switched Steam accounts, immediately discard the previous account's cached achievements!
	if acc and M.account_id and M.account_id ~= acc then
		M.account_id = acc
		M.souvenirs, M.relics, M.diff5_heroes, M.gc_actions = {}, {}, {}, {}
		M.collection_recent = {}
		M.pending_diff5,M.gc_season={},nil
		M.gc_meta,M.gc_stats={},{}
		M.pending_souvenirs, M.pending_relics = {}, {}
		M.gc_ready.event, M.gc_ready.stats = false, false
		M.save()
		Log.Write(string.format("[DC-Ach] Смена аккаунта Steam (%d) — сброшен кэш достижений, ждём GC.", acc))
	elseif acc and not M.account_id then
		M.account_id = acc
	end
end

-- Panorama-free GC sync: requests Event 54 actions (7387 -> 7388, all 31 Diff 5+ hero clears)
-- AND Dark Carnival player stats (9143 -> 9144, all collected souvenir IDs & antique/relic IDs).
function M.request_gc_sync(force)
	if not (protobuf and GC and GC.SendMessage) then return false end
	local ok_any = false
	local acc = gc_account_id()
	bind_account(acc)
	if (force or not M.gc_ready.event) and routines.ask_points then
		ok_any = routines.ask_points("points", force)
	end
	if force or not M.gc_ready.stats then
		local req9143 = nil
		if acc and protobuf.encodeFromJSON then
			local p_acc = j_encode({ account_id = acc })
			if p_acc then
				local oka, ra = pcall(protobuf.encodeFromJSON, "CMsgClientToGCDarkCarnivalGetPlayerStats", p_acc)
				if oka and type(ra) == "table" and ra.binary ~= nil and (ra.size or 0) > 0 then req9143 = ra end
			end
		end
		if not req9143 and protobuf.encodeFromJSON then
			local ok1, r1 = pcall(protobuf.encodeFromJSON, "CMsgClientToGCDarkCarnivalGetPlayerStats", "{}")
			if ok1 and type(r1) == "table" and r1.binary ~= nil and r1.size ~= nil then req9143 = r1 end
		end
		if not req9143 and protobuf.encode then
			local ok2, r2 = pcall(protobuf.encode, "CMsgClientToGCDarkCarnivalGetPlayerStats", {})
			if ok2 and type(r2) == "table" and r2.binary ~= nil and r2.size ~= nil then req9143 = r2 end
		end
		if req9143 then
			local sent = pcall(GC.SendMessage, req9143.binary, 9143, req9143.size)
			if sent then ok_any = true end
		end
	end
	return ok_any
end

local function sets_equal(a, b)
	for k, v in pairs(a) do if v and not b[k] then return false end end
	for k, v in pairs(b) do if v and not a[k] then return false end end
	return true
end

function M.on_gc_event_points(response)
	if type(response) ~= "table" or tonumber(response.event_id) ~= 54 then return end
	-- CRITICAL: ignore Event 54 responses for OTHER players (teammates in lobby/match)!
	-- Otherwise another player's 0/31 response overwrites our own Diff 5+ hero progress with 0/31!
	local my_acc = gc_account_id() or M.account_id
	local resp_acc = tonumber(response.account_id)
	if my_acc and resp_acc and resp_acc ~= my_acc then return end
	bind_account(my_acc or resp_acc)
	local actions = type(response.completed_actions) == "table" and response.completed_actions or {}
	-- Ignore empty/partial responses when we already have valid cached actions for this account
	local season=tonumber(response.active_season_id)
	if season and season<=0 then season=nil end
	local new_season=season and M.gc_season and M.gc_season~=season
	local dirty=season and M.gc_season~=season or false
	if #actions == 0 and next(M.gc_actions) ~= nil and not new_season then return end
	if new_season then M.pending_diff5={} end
	if season then M.gc_season=season end
	M.gc_ready.event = true
	local meta = {}
	for k, v in pairs(response) do
		if type(v) ~= "table" then
			meta[tostring(k)] = v
		elseif k ~= "completed_actions" then
			meta[tostring(k) .. "_len"] = #v
		end
	end
	M.gc_meta = meta
	local fresh_d5, fresh_act = {}, {}
	for _, act in ipairs(actions) do
		local id = tonumber(act.action_id)
		local times = tonumber(act.times_completed or 1) or 1
		if id then
			fresh_act[tostring(id)] = times
			if times > 0 then
				local h = M.GC_HERO_ACTION_ID[id]
				if not h and id >= 14400 and id <= 14430 then
					h = M.DIFF5_HERO_ORDER[id - 14400 + 1]
				end
				if h then fresh_d5[h] = true end
			end
		end
	end
	-- A points-only reply after a level purchase may omit achievements.
	-- Keep positive GC records for this event, never tooltip guesses, and
	-- respect an explicit zero count, account change or new season.
	if not new_season then
		for k,v in pairs(M.gc_actions) do
			local id=tonumber(k)
			local h=id and (M.GC_HERO_ACTION_ID[id] or M.DIFF5_HERO_ORDER[id-14400+1])
			if h and (tonumber(v) or 0)>0 and fresh_act[k]==nil then
				fresh_d5[h],fresh_act[k]=true,v
			end
		end
	end
	for hero,stamp in pairs(M.pending_diff5) do
		if fresh_d5[hero] or not recent_win(stamp) then
			M.pending_diff5[hero]=nil
			dirty=true
		else fresh_d5[hero]=true end
	end
	local changed = dirty or not sets_equal(fresh_d5, M.diff5_heroes)
	if not changed then
		for k, v in pairs(fresh_act) do if M.gc_actions[k] ~= v then changed = true break end end
		for k in pairs(M.gc_actions) do if fresh_act[k] == nil then changed = true break end end
	end
	M.diff5_heroes = fresh_d5
	M.gc_actions = fresh_act
	if changed then
		M.save()
		local sv, rl, h5 = M.counts()
		Log.Write(string.format("[DC-Ach] GC Event 54 синк: 5+ герои %d/31 (сув %d/186, рел %d/22)", h5, sv, rl))
	end
end

function M.on_gc_player_stats(response)
	if type(response) ~= "table" then return end
	local my_acc = gc_account_id() or M.account_id
	local resp_acc = tonumber(response.account_id)
	if my_acc and resp_acc and resp_acc ~= my_acc then return end
	if my_acc and M.account_id and my_acc ~= M.account_id then return end
	M.account_id = my_acc or resp_acc
	local changed = false
	-- Authoritative GC souvenirs list (protobuf3 omits empty repeated fields -> default to {})
	local fresh_sv = {}
	local raw_sv = type(response.collected_souvenir_ids) == "table" and response.collected_souvenir_ids or {}
	for _, raw_id in ipairs(raw_sv) do
		local nid = tonumber(raw_id)
		if nid then
			local iname = ID_TO_ITEM[nid]
			local key = iname and clean_souvenir_key(iname) or ("id_" .. tostring(nid))
			if key ~= "" then fresh_sv[key] = true end
		end
	end
	-- Guard against empty transient response wiping a non-empty verified cache for the same account
	local raw_rl = type(response.collected_antique_ids) == "table" and response.collected_antique_ids or {}
	local gp = type(response.stat_values) == "table" and (tonumber(response.stat_values[1]) or 0) or nil
	if #raw_sv == 0 and #raw_rl == 0 and (gp == nil or gp > 0) and (next(M.souvenirs) ~= nil or next(M.relics) ~= nil) then
		return
	end
	-- A partial 9144 must not erase the other collection. Reconcile
	-- pending pickups as soon as the server confirms them.
	M.gc_ready.stats = true
	for k in pairs(fresh_sv) do M.pending_souvenirs[k] = nil end
	if next(fresh_sv) and not sets_equal(fresh_sv, M.souvenirs) then
		M.souvenirs = fresh_sv
		changed = true
	end
	-- Authoritative GC antiques/relics list: ONLY count real craftable Antiques in M.GC_ANTIQUE_ID!
	local fresh_rl = {}
	for _, raw_id in ipairs(raw_rl) do
		local nid = tonumber(raw_id)
		local iname = nid and M.GC_ANTIQUE_ID[nid] or nil
		if iname then
			fresh_rl[iname] = true
		end
	end
	for k in pairs(fresh_rl) do M.pending_relics[k] = nil end
	if next(fresh_rl) and not sets_equal(fresh_rl, M.relics) then
		M.relics = fresh_rl
		changed = true
	end
	-- Career stats vector
	if type(response.stat_values) == "table" then
		local st = {}
		for i, nm in ipairs(M.GC_STAT_NAMES) do
			st[nm] = tonumber(response.stat_values[i]) or 0
		end
		M.gc_stats = st
	end
	if changed then
		M.save()
		local sv, rl, h5 = M.counts()
		Log.Write(string.format("[DC-Ach] GC Stats (9144) синк без Панорамы: сувениры %d/186, реликвии %d/22, 5+ герои %d/31", sv, rl, h5))
	end
end

local function p_call(fn, ...)
	local ok, r = pcall(fn, ...)
	if ok then return r end
	return nil
end

local function panel_classes(p)
	local cls = p_call(p.GetClassList, p)
	if type(cls) ~= "table" then return {} end
	local map = {}
	for _, c in ipairs(cls) do map[c] = true end
	return map
end

local function icon_done_state(p)
	local cls = panel_classes(p)
	if cls.Completed or cls.Unlocked or cls.Collected or cls.Owned or cls.Achieved or cls.IsCompleted or cls.HasCleared then
		return true
	end
	if cls.Locked or cls.Grayscale or cls.Incomplete or cls.Unowned or cls.Missing or cls.Disabled or cls.NotEarned then
		return false
	end
	-- Check parent/sibling classes too (common in Valve/custom achievement icon wrappers)
	local par = p_call(p.GetParent, p)
	if par then
		local pcls = panel_classes(par)
		if pcls.Completed or pcls.Unlocked or pcls.Collected or pcls.Owned or pcls.Achieved then return true end
		if pcls.Locked or pcls.Grayscale or pcls.Incomplete or pcls.Unowned then return false end
	end
	return nil
end

-- Passive Panorama tooltip/dashboard scanner (reads colored vs grayscale icons when user opens achievements!).
function M.scan_dashboard(include_hidden)
	if not (Panorama and Panorama.GetPanelByName) then return 0 end
	local roots = {"DotaDashboard", "Tooltips", "PopupManager", "CustomUIRoot"}
	local parsed = 0
	local changed = false
	local seen_panels = {}

	local function walk(p, depth, in_ach_ctx)
		if not p or depth > 14 or seen_panels[p] then return end
		seen_panels[p] = true
		if not p_call(p.IsValid, p) then return end
		local vis = p_call(p.IsVisible, p)
		if vis == false and not include_hidden then return end

		local pid = p_call(p.GetID, p) or ""
		local pt = p_call(p.GetPanelType, p) or ""
		local cls = p_call(p.GetClassList, p) or {}
		local cls_str = type(cls) == "table" and table.concat(cls, " ") or ""
		local txt = (pt == "Label") and p_call(p.GetText, p) or nil
		local src = (pt == "Image") and p_call(p.GetImageSrc, p) or nil

		local l_id = pid:lower()
		local l_cls = cls_str:lower()
		local l_src = type(src) == "string" and src:lower() or ""
		local ach_match = in_ach_ctx
			or l_id:find("achiev", 1, true) or l_id:find("carnival", 1, true)
			or l_id:find("souvenir", 1, true) or l_id:find("relic", 1, true)
			or l_id:find("cogliacci", 1, true) or l_id:find("tooltip", 1, true)
			or l_cls:find("achiev", 1, true) or l_cls:find("carnival", 1, true)
			or l_cls:find("souvenir", 1, true) or l_cls:find("relic", 1, true)
			or l_src:find("dark_carnival", 1, true)

		if ach_match then
			-- Try parsing Souvenir / Relic / Hero icons when visible
			if vis ~= false and l_src ~= "" then
				local done = icon_done_state(p)
				if done == true then
					local sv = l_src:match("dark_carnival_relic_([%w_]+)")
					if sv and VALID_SOUVENIRS[sv] and not M.souvenirs[sv] then
						M.souvenirs[sv] = true
						changed = true
						parsed = parsed + 1
					end
					local hero_m = l_src:match("npc_dota_hero_([%w_]+)")
					if hero_m and in_ach_ctx and not M.diff5_heroes[hero_m] then
						M.diff5_heroes[hero_m] = true
						changed = true
						parsed = parsed + 1
					end
					local iname = TEX_TO_RELIC[l_src:match("/([%w_]+)%.png") or l_src:match("/([%w_]+)%.vtex")]
					if iname and not M.relics[iname] then
						M.relics[iname] = true
						changed = true
						parsed = parsed + 1
					end
				end
			end

		end

		local cnt = p_call(p.GetChildCount, p) or 0
		for i = 0, cnt - 1 do
			local ch = p_call(p.GetChild, p, i)
			if ch then walk(ch, depth + 1, ach_match) end
		end
	end

	for _, rname in ipairs(roots) do
		local root = p_call(Panorama.GetPanelByName, rname, false)
		if root then
			walk(root, 0, false)
		end
	end

	if changed then M.save() end
	return parsed
end

-- Auto-captures hovered (i) achievement tooltips in Main Menu while mouse is still over them.
-- Uses a hidden Panorama Label bridge so JS can pass DOTAHeroImage/DOTAItemImage/DOTAAbilityImage data cleanly to Lua.
local last_tip_times = {}
local seen_inactive_tips = {}
local scanned_inactive_panels = setmetatable({}, {__mode = "k"})
local last_fb_probe_t = 0
local tip_bridge_lbl = nil

local JS_READ_ACH_TOOLTIP = [[
(function(){
	try {
		var tip = $.GetContextPanel();
		var root = tip;
		while (root && root.GetParent && root.GetParent()) root = root.GetParent();
		var lbl = root && root.FindChildTraverse ? root.FindChildTraverse('__dc_ach_bridge') : null;
		if (lbl) lbl.text = '';
		var out = [];
		var check = ['Completed','Unlocked','Collected','Owned','Achieved','IsCompleted','HasCleared','HasCompleted','Earned','Done','Complete','Active','Obtained','Claimed','Cleared','Checked','Locked','Grayscale','Gray','GrayedOut','Incomplete','Unowned','Missing','Disabled','NotEarned','Unachieved','Hidden','Dimmed','Dim','TooltipVisible','Revealed','Found'];
		var readStyles = function(st) {
			if (!st) return '';
			var ks = [];
			try {
				for (var k in st) {
					var v = st[k];
					if (v !== null && v !== undefined && v !== '' && typeof v !== 'function') {
						ks.push(k + '=' + String(v).slice(0, 40));
					}
				}
			} catch (e) {}
			return ks.slice(0, 8).join(';');
		};
		var walk = function(p, d, inEntries) {
			if (!p || d > 10 || out.length > 1800) return;
			var pt = p.paneltype || '';
			var pid = p.id || '';
			var par = p.GetParent ? p.GetParent() : null;
			var isEntriesBox = (pid === 'AchievementTooltipHeroEntries' || pid === 'AchievementTooltipItemEntries' || pid === 'AchievementTooltipLabelEntries');
			var cls = [];
			for (var i = 0; i < check.length; i++) {
				var c = check[i];
				if ((p.BHasClass && p.BHasClass(c)) || (par && par.BHasClass && par.BHasClass(c))) cls.push(c);
			}
			var hn = p.heroname || '';
			var itn = p.itemname || '';
			var abn = p.abilityname || '';
			var txt = (pt === 'Label' && inEntries) ? (p.text || '').replace(/[\r\n|]+/g, ' ').slice(0, 80) : '';
			if (hn || itn || abn || pt === 'Image' || (inEntries && (pt === 'Label' || pt.indexOf('Souvenir') !== -1 || pt.indexOf('Relic') !== -1))) {
				var st = readStyles(p.style);
				var pst = par ? readStyles(par.style) : '';
				var ac = p.GetAttributeString ? p.GetAttributeString('src', '') : '';
				out.push(pt + '|' + hn + '|' + itn + '|' + abn + '|' + cls.join(',') + '|txt=' + txt + '|st=' + st + '|pst=' + pst + '|src=' + ac.slice(0, 80));
			}
			var n = p.GetChildCount ? p.GetChildCount() : 0;
			for (var k = 0; k < n; k++) walk(p.GetChild(k), d + 1, inEntries || isEntriesBox);
		};
		walk(tip, 0, false);
		if (lbl) lbl.text = out.join('\n');
	} catch (e) {}
})();
]]

local function parse_progress_nums(prog_txt)
	if type(prog_txt) ~= "string" then return nil, nil end
	local a, b = prog_txt:match("(%d+)%s*/%s*(%d+)")
	return tonumber(a), tonumber(b)
end

local function is_positive_cls(lcls)
	return (lcls:find("completed", 1, true) or lcls:find("unlocked", 1, true)
		or lcls:find("collected", 1, true) or lcls:find("owned", 1, true)
		or lcls:find("achieved", 1, true) or lcls:find("earned", 1, true)
		or lcls:find("obtained", 1, true) or lcls:find("claimed", 1, true)
		or lcls:find("cleared", 1, true) or lcls:find("checked", 1, true))
		and not (lcls:find("locked", 1, true) or lcls:find("grayscale", 1, true)
			or lcls:find("incomplete", 1, true) or lcls:find("unachieved", 1, true)
			or lcls:find("notearned", 1, true) or lcls:find("unowned", 1, true)
			or lcls:find("missing", 1, true))
end

local function quick_tip_header(root_p)
	local title_txt, prog_txt = "", ""
	local function walk_hdr(p, depth)
		if not p or depth > 4 or (title_txt ~= "" and prog_txt ~= "") then return end
		if not p_call(p.IsValid, p) then return end
		local pt = p_call(p.GetPanelType, p) or ""
		if pt == "Label" then
			local cls = p_call(p.GetClassList, p) or {}
			local cls_str = type(cls) == "table" and table.concat(cls, " ") or ""
			if title_txt == "" and cls_str:find("AchievementTooltipTitle", 1, true) then
				title_txt = p_call(p.GetText, p) or ""
			elseif prog_txt == "" and cls_str:find("AchievementTooltipProgress", 1, true) then
				prog_txt = p_call(p.GetText, p) or ""
			end
			return
		end
		local pid = p_call(p.GetID, p) or ""
		if pid == "AchievementTooltipHeroEntries" or pid == "AchievementTooltipItemEntries" or pid == "AchievementTooltipLabelEntries" then
			return
		end
		local cnt = p_call(p.GetChildCount, p) or 0
		for i = 0, cnt - 1 do
			local ch = p_call(p.GetChild, p, i)
			if ch then walk_hdr(ch, depth + 1) end
		end
	end
	walk_hdr(root_p, 0)
	return title_txt, prog_txt
end

function M.capture_live_tooltip(force_all)
	if not (Panorama and Panorama.GetPanelByName) then return false end
	local now = os.clock()
	local tip_root = p_call(Panorama.GetPanelByName, "Tooltips", false)
	if not tip_root or not p_call(tip_root.IsValid, tip_root) then return false end

	-- Collect Dark Carnival achievement tooltip panels under Tooltips
	local candidates = {}
	local bridge_found = nil
	local rc = p_call(tip_root.GetChildCount, tip_root) or 0
	for i = 0, rc - 1 do
		local ch = p_call(tip_root.GetChild, tip_root, i)
		if ch and p_call(ch.IsValid, ch) then
			local pt = p_call(ch.GetPanelType, ch) or ""
			local pid = p_call(ch.GetID, ch) or ""
			local vis = p_call(ch.IsVisible, ch) == true
			local cls = p_call(ch.GetClassList, ch) or {}
			local cls_str = type(cls) == "table" and table.concat(cls, " ") or ""
			if pid == "__dc_ach_bridge" then
				if not bridge_found then
					bridge_found = ch
				else
					-- Remove duplicate bridge labels left by older hot-reloads
					p_call(ch.DeleteAsync, ch, 0)
				end
			elseif pt:find("DarkCarnivalAchievement", 1, true) or pid:find("DarkCarnivalAchievement", 1, true) or cls_str:find("AchievementTooltip", 1, true) then
				local active = cls_str:find("TooltipVisible", 1, true) ~= nil
				candidates[#candidates + 1] = {panel = ch, active = active, vis = vis}
			end
		end
	end
	if #candidates == 0 and (force_all or (now - last_fb_probe_t) >= 10.0) then
		last_fb_probe_t = now
		local fb = p_call(tip_root.FindChildTraverse, tip_root, "DarkCarnivalAchievementTooltip")
		if fb and p_call(fb.IsValid, fb) then
			local cls = p_call(fb.GetClassList, fb) or {}
			local cls_str = type(cls) == "table" and table.concat(cls, " ") or ""
			candidates[1] = {panel = fb, active = cls_str:find("TooltipVisible", 1, true) ~= nil, vis = p_call(fb.IsVisible, fb) == true}
		end
	end
	if #candidates == 0 and not force_all then return false end

	-- Reuse single bridge label across hot-reloads
	if bridge_found and p_call(bridge_found.IsValid, bridge_found) then
		tip_bridge_lbl = bridge_found
	elseif not (tip_bridge_lbl and p_call(tip_bridge_lbl.IsValid, tip_bridge_lbl)) then
		local existing = p_call(tip_root.FindChildTraverse, tip_root, "__dc_ach_bridge")
		if existing and p_call(existing.IsValid, existing) then
			tip_bridge_lbl = existing
		else
			tip_bridge_lbl = p_call(Panorama.CreatePanel, "Label", "__dc_ach_bridge", tip_root, "", "visibility: collapse;")
		end
	end

	-- Prefer active (TooltipVisible) candidates; never re-walk already-scanned inactive panels on passive ticks
	local has_active = false
	for _, c in ipairs(candidates) do
		if c.active then has_active = true break end
	end

	local captured_any = false
	local changed = false
	for _, c in ipairs(candidates) do
		local ach_tip = c.panel
		local should_inspect = force_all or c.active or (not has_active and not scanned_inactive_panels[ach_tip])
		if should_inspect and not force_all then
			-- Cheap header-only pre-check (skips walking 186+ souvenir icons when tooltip was already captured recently)
			local qt, qp = quick_tip_header(ach_tip)
			if not c.active then
				scanned_inactive_panels[ach_tip] = true
				if qt == "" then should_inspect = false end
			end
			if should_inspect and qt ~= "" then
				local qsig = qt .. ":" .. qp
				if c.active and (now - (last_tip_times[qsig] or 0)) < 12.0 then
					should_inspect = false
				elseif not c.active and seen_inactive_tips[qsig] then
					should_inspect = false
				end
			end
		end
		if should_inspect then
			local visited = 0
			local title_txt, prog_txt = "", ""
			local entry_cnt = 0
			local lua_entries = {}
			local seen = {}
			local function walk_tip(p, depth, in_entries, parent_cls_str)
				if not p or depth > 12 or seen[p] or visited > 2600 then return end
				seen[p] = true
				if not p_call(p.IsValid, p) then return end
				if not force_all and depth > 0 and p_call(p.IsVisible, p) == false then return end
				local pid = p_call(p.GetID, p) or ""
				local pt = p_call(p.GetPanelType, p) or ""
				local cls = p_call(p.GetClassList, p) or {}
				local cls_str = type(cls) == "table" and table.concat(cls, " ") or ""
				local txt = (pt == "Label") and p_call(p.GetText, p) or nil
				local src = (pt == "Image") and p_call(p.GetImageSrc, p) or nil
				if cls_str:find("AchievementTooltipTitle", 1, true) and txt then title_txt = txt end
				if cls_str:find("AchievementTooltipProgress", 1, true) and txt then prog_txt = txt end
				local is_entries_box = (pid == "AchievementTooltipHeroEntries" or pid == "AchievementTooltipItemEntries" or pid == "AchievementTooltipLabelEntries")
				local is_leaf_entry = (pt == "Image" or pt == "DOTAItemImage" or pt == "DOTAHeroImage" or pt == "DOTAAbilityImage")
					or (in_entries and (pt == "Label" or pt:find("Souvenir", 1, true) or pt:find("Relic", 1, true)))
				if is_leaf_entry then
					entry_cnt = entry_cnt + 1
					lua_entries[#lua_entries + 1] = {
						pt = pt,
						cls = cls_str,
						pcls = parent_cls_str or "",
						txt = txt or "",
						src = src or "",
					}
				end
				visited = visited + 1
				local cnt = p_call(p.GetChildCount, p) or 0
				for i = 0, cnt - 1 do
					local ch = p_call(p.GetChild, p, i)
					if ch then walk_tip(ch, depth + 1, in_entries or is_entries_box, cls_str) end
				end
			end
			walk_tip(ach_tip, 0, false, "")

			if entry_cnt >= 3 or (force_all and title_txt ~= "") then
				local tip_key = tostring(title_txt ~= "" and title_txt or entry_cnt)
				local qsig = tip_key .. ":" .. tostring(prog_txt)
				local sig = qsig .. ":" .. tostring(entry_cnt)
				local allow = false
				if force_all then
					allow = true
				elseif c.active then
					allow = (now - (last_tip_times[sig] or 0)) >= 12.0
				elseif not seen_inactive_tips[sig] then
					seen_inactive_tips[sig] = true
					seen_inactive_tips[qsig] = true
					allow = true
				end
				if allow then
					last_tip_times[sig] = now
					last_tip_times[qsig] = now
					if tip_bridge_lbl and Engine and Engine.RunScript then
						p_call(tip_bridge_lbl.SetText, tip_bridge_lbl, "")
						pcall(Engine.RunScript, JS_READ_ACH_TOOLTIP, ach_tip)
					end
					local bridge_txt = (tip_bridge_lbl and p_call(tip_bridge_lbl.IsValid, tip_bridge_lbl)) and p_call(tip_bridge_lbl.GetText, tip_bridge_lbl) or ""
					local parsed = 0
					local prog_done, prog_total = parse_progress_nums(prog_txt)
					if type(bridge_txt) == "string" and bridge_txt ~= "" then
						local rows = {}
						for row in bridge_txt:gmatch("[^\r\n]+") do
							local pt, hn, itn, abn, cls_s = row:match("^([^|]*)|([^|]*)|([^|]*)|([^|]*)|([^|]*)")
							if pt then
								local idx = #rows + 1
								local le = lua_entries[idx]
								local combined_cls = (cls_s or "")
								if le and le.pt == pt then
									combined_cls = combined_cls .. " " .. (le.cls or "") .. " " .. (le.pcls or "")
								end
								rows[idx] = {
									pt = pt,
									hn = hn or "",
									itn = itn or "",
									abn = abn or "",
									lcls = combined_cls:lower(),
									src = (le and le.src) or (row:match("|src=([^|]*)") or ""),
								}
							end
						end
						-- Auto-detect completion class if progress X/Y has X > 0 and standard class names don't match
						local inferred_pos_cls, inferred_neg_cls = nil, nil
						if prog_done and prog_done > 0 and prog_total and prog_total > prog_done then
							local token_counts = {}
							local real_rows = 0
							for _, r in ipairs(rows) do
								if r.hn ~= "" or r.itn ~= "" or r.abn ~= "" then
									real_rows = real_rows + 1
									local seen_tok = {}
									for tok in r.lcls:gmatch("[%w_%-]+") do
										if not seen_tok[tok] then
											seen_tok[tok] = true
											token_counts[tok] = (token_counts[tok] or 0) + 1
										end
									end
								end
							end
							if real_rows == prog_total then
								for tok, cnt in pairs(token_counts) do
									if cnt == prog_done then inferred_pos_cls = tok; break end
									if cnt == (prog_total - prog_done) then inferred_neg_cls = tok end
								end
							end
						end
						local ltitle = utf8_lower(title_txt or "")
						local is_unlock_heroes_tip = ltitle:find("разблокир", 1, true) ~= nil or ltitle:find("unlock", 1, true) ~= nil
						local is_diff5_tip = (not is_unlock_heroes_tip) and (prog_total == 31
							or ltitle:find("король кукол", 1, true) ~= nil
							or ltitle:find("короля марионеток", 1, true) ~= nil
							or ltitle:find("puppet king", 1, true) ~= nil
							or ltitle:find("каждого героя", 1, true) ~= nil
							or ltitle:find("каждым героем", 1, true) ~= nil
							or ltitle:find("every hero", 1, true) ~= nil)
						local is_relic_tip = ltitle:find("реликв", 1, true) ~= nil or ltitle:find("relic", 1, true) ~= nil
						local is_souvenir_tip = (prog_total and prog_total >= 100)
							or ltitle:find("сувенир", 1, true) ~= nil
							or ltitle:find("souvenir", 1, true) ~= nil

						for _, r in ipairs(rows) do
							local is_done = is_positive_cls(r.lcls)
							if not is_done and inferred_pos_cls then
								is_done = r.lcls:find(inferred_pos_cls, 1, true) ~= nil
							elseif not is_done and inferred_neg_cls then
								is_done = r.lcls:find(inferred_neg_cls, 1, true) == nil
							end
							if is_done then
								if r.hn ~= "" and is_diff5_tip then
									local h = r.hn:gsub("^npc_dota_hero_", "")
									if not M.diff5_heroes[h] then M.diff5_heroes[h] = true; changed = true; parsed = parsed + 1 end
								end
								-- A single row can expose item, ability and texture aliases.
								-- Never create a new relic definition from a tooltip.
								local src = (r.src or ""):lower()
								local stem = src:match("/([%w_]+)%.png") or src:match("/([%w_]+)%.vtex")
								local relic = M.RELIC_ITEMS[r.itn] and r.itn or (is_relic_tip and TEX_TO_RELIC[stem])
								local sv = clean_souvenir_key(r.itn)
								if not VALID_SOUVENIRS[sv] then sv = clean_souvenir_key(r.abn) end
								if not VALID_SOUVENIRS[sv] then sv = clean_souvenir_key(stem) end
								if relic then
									M.pending_relics[relic] = nil
									if not M.relics[relic] then M.relics[relic] = true; changed = true; parsed = parsed + 1 end
								elseif VALID_SOUVENIRS[sv] and (is_souvenir_tip or src:find("dark_carnival_relic_", 1, true)) then
									M.pending_souvenirs[sv] = nil
									if not M.souvenirs[sv] then M.souvenirs[sv] = true; changed = true; parsed = parsed + 1 end
								end
							end
						end
					end
					captured_any = true
					Log.Write(string.format("[DC-Ach] Пойман тултип '%s' (%s, active=%s, элементов=%d, распознано=%d)",
						tostring(title_txt), tostring(prog_txt), tostring(c.active), entry_cnt, parsed))
				end
			end
		end
	end

	if changed then M.save() end
	return captured_any
end
return M
end
