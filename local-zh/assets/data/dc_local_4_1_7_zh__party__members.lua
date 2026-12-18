return function(scope)
local Config = scope.Config
local CFG, get_steam_info, auth = scope.CFG, scope.get_steam_info, scope.auth
local language_code, TEXT, utf8_lo = scope.language_code, scope.TEXT, scope.utf8_lo
local ui, protobuf, j_decode, net = scope.ui, scope.protobuf, scope.j_decode, scope.net
local parse_lobby_outcome, match, j_encode = scope.parse_lobby_outcome, scope.match, scope.j_encode

--#region GC & Panorama Party Reader / Controller
local gc_party = {
	party_id = nil,
	leader_id = nil,
	state = nil,
	members = {},
	invites = {},
	outgoing = {},
	unconfirmed = {},
	skipped = {},
	msg_counts = {},
	last_party_json = nil,
	last_invite_json = nil,
	client_version = nil,
	pending_accept_pid = nil,
	last_logged_sig = nil,
	self_mm_ban_until = 0,
	queue_fail = nil,
}

-- Lua denies local steam.inf access. Prefer the engine and observed GC version.
local MIN_CLIENT_VERSION = 7031

-- Only the public Dota manifest is requested. Never delay the party sync waiting for it.
local function probe_version(t)
	if not ui.network:Get() or not gc_party.is_auto_party_active() then return end
	if t < (gc_party.next_manifest or 0) or not (HTTP and HTTP.Request) then return end
	gc_party.next_manifest = t + 60
	local url = "https://raw.githubusercontent.com/SteamDatabase/GameTracking-Dota2/master/game/dota/steam.inf"
	pcall(HTTP.Request, "GET", url, {timeout = 4}, function(res)
		if not res or tonumber(res.code) ~= 200 or type(res.response) ~= "string" or #res.response > 4096 then return end
		local data = "\n" .. res.response .. "\n"
		local function field(name)
			return tonumber(data:match("\n" .. name .. "%s*=%s*(%d+)%s*\n"))
		end
		local n = field("ClientVersion")
		if field("appID") ~= 570 or not n or n < MIN_CLIENT_VERSION or n > 99999 or field("ServerVersion") ~= n then return end
		gc_party.next_manifest = os.clock() + 300
		if gc_party.manifest_version ~= n then
			gc_party.manifest_version = n
			Log.Write("[DC-Party] Резервная версия Dota из steam.inf: " .. n)
		end
	end, "dc_party_version")
end

local function get_client_version()
	local observed = gc_party.observed_version or 0
	if Engine and Engine.GetBuildVersion then
		local ok, bv = pcall(Engine.GetBuildVersion)
		local n = ok and tonumber(bv)
		if n and n >= MIN_CLIENT_VERSION and n <= 99999 and n % 1 == 0 then return math.max(n, observed) end
	end
	if observed >= MIN_CLIENT_VERSION then return observed end
	probe_version(os.clock())
	if gc_party.manifest_version then return gc_party.manifest_version end
	-- An old config is a last resort, never evidence of the current build.
	local saved = tonumber(Config.ReadInt(CFG, "client_version", 0)) or 0
	if saved >= MIN_CLIENT_VERSION and saved <= 99999 then return saved, true end
	return MIN_CLIENT_VERSION, true
end

local function send_versioned(req, mt)
	gc_party.sending_versioned = true
	local ok, result = pcall(GC.SendMessage, req.binary, mt, req.size)
	gc_party.sending_versioned = nil
	return ok and result ~= false
end

function gc_party.normalize_party_state(raw)
	if raw == nil or raw == "" or raw == 0 or raw == "0" then return "UI" end
	if raw == 1 or raw == "1" then return "FINDING_MATCH" end
	if raw == 2 or raw == "2" then return "IN_MATCH" end
	if raw == 3 or raw == "3" then return "DC" end
	return tostring(raw)
end

function gc_party.parse_account_client(tbl)
	if type(tbl) ~= "table" then return end
	local now_u = os.time()
	local best = 0
	for _, k in ipairs({"prevent_match_until_date", "matchmaking_ban_time", "matchmaking_disabled_until"}) do
		local v = tonumber(tbl[k]) or 0
		if v > best then best = v end
	end
	if best > now_u then
		if math.abs((gc_party.self_mm_ban_until or 0) - best) >= 5 then
			Log.Write(string.format("[DC-Party] Обнаружен бан/кулдаун поиска Dota на этом аккаунте (ещё %dс)", math.max(0, best - now_u)))
			gc_party.force_sync = true
		end
		gc_party.self_mm_ban_until = best
	elseif (gc_party.self_mm_ban_until or 0) > 0 and best <= now_u then
		gc_party.self_mm_ban_until = 0
	end
end

-- Dota's event ascensions are indexed from 0 (Clown). The party UI is D1..D6.
local function carnival_limit(m)
	if type(m) ~= "table" or m.mm_data_valid == false or m.mm_data_valid == 0
		or type(m.event_game_levels) ~= "table" then return end
	for _, ev in ipairs(m.event_game_levels) do
		if type(ev) == "table" and (tonumber(ev.event_id) == 54 or ev.event_id == "EVENT_ID_DARK_CARNIVAL") then
			local n = tonumber(ev.level)
			if n and n >= 0 and n % 1 == 0 then return math.min(6, n + 1) end
		end
	end
end

local access = {limits = {}, rejected = {}, next_refresh = 0}
-- Network responses may arrive after the current roster or search has changed.
local function invalidate_party_sync()
	gc_party.revision = (gc_party.revision or 0) + 1
	gc_party.force_sync = true
end
local function account_access(sid)
	if access.owner ~= sid then
		access.owner, access.report, access.badge_at = sid, nil, nil
		access.limits, access.rejected, access.queue, access.next_refresh = {}, {}, nil, 0
		auth.want_accept_from, gc_party.pending_accept_pid = nil, nil
	end
end
-- Only report an observed personal level. A menu selection or a queue failure
-- is not proof of access, and a party mate's progress belongs to their account.
local function observe_personal_level(sid, limit, source)
	if sid == "" or sid == "0" or not limit then return end
	local last = access.report
	if last and last.steam_id == sid and last.max_difficulty == limit and last.source == source then return end
	access.report = {steam_id = sid, event_id = 54, max_difficulty = limit, source = source}
	access.limits[sid] = limit
	gc_party.force_sync = true
	Log.Write(string.format("[DC-Party] Данные Dota (%s), открыто до D%d", source, limit))
end

local function selected_difficulty()
	local d = (ui.diff:Get() or 4) + 1
	local sid = get_steam_info()
	account_access(sid)
	local cap = access.limits[sid]
	if ui.diff.ToolTip and access.shown ~= (cap or 0) then
		access.shown = cap or 0
		local ru = language_code == "ru"
		local tip = ru and "Доступ проверяется по данным Dota" or "Checking difficulty access with Dota"
		if cap then
			tip = string.format(ru and "Открыто до D%d. Закрытые уровни выбрать нельзя." or "Unlocked through D%d. Higher tiers are locked.", cap)
		end
		pcall(ui.diff.ToolTip, ui.diff, tip)
	end
	if cap and d > cap then
		if not access.setting then
			access.setting = true
			pcall(ui.diff.Set, ui.diff, cap - 1)
			access.setting = nil
			auth.want_accept_from, gc_party.pending_accept_pid = nil, nil
			gc_party.force_sync = true
			Log.Write(string.format("[DC-Party] D%d закрыта, доступно до D%d", d, cap))
		end
		return cap
	end
	return d
end

function gc_party.parse_queue_result(tbl)
	if type(tbl) ~= "table" then return end
	local res = tbl.result
	local res_s = tostring(res or "")
	local res_u = res_s:upper()
	local res_n = tonumber(res)
	-- Ignore OK / AlreadySearching / Invalid / FailedIgnore
	if res_n == 0 or res_n == 1 or res_n == 2 or res_n == 101
		or res_u == "" or res_u:find("OK", 1, true)
		or res_u:find("ALREADYSEARCHING", 1, true)
		or res_u:find("ALREADY_SEARCHING", 1, true)
		or res_u:find("INVALID", 1, true)
		or res_u:find("FAILEDIGNORE", 1, true) then
		return
	end
	local culprits = {}
	local seen = {}
	if type(tbl.responsible_party_members) == "table" then
		for _, raw_sid in ipairs(tbl.responsible_party_members) do
			local sid = tostring(raw_sid or "")
			if sid ~= "" and sid ~= "0" and not seen[sid] then
				seen[sid] = true
				culprits[#culprits + 1] = sid
			end
		end
	end
	local token = tostring(tbl.error_token or "")
	local dbg = tostring(tbl.debug_message or "")
	local meta = tonumber(tbl.result_metadata) or 0
	local tok_l = token:lower()
	if res_n == 130 or res_u:gsub("_", ""):find("DIFFICULTYNOTUNLOCKED", 1, true)
		or tok_l:find("mmmembermissingdifficultyunlock", 1, true) then
		-- Never send a difficulty refusal to the hub as a matchmaking ban.
		gc_party.queue_fail = nil
		if not gc_party.is_auto_party_active() then return end
		local d = (ui.diff:Get() or 4) + 1
		if access.queue and (access.queue.diff ~= d or access.queue.pid ~= gc_party.party_id
			or os.clock() - access.queue.at > 15) then return end
		local me = get_steam_info()
		if seen[me] and d > 1 then
			access.limits[me] = d - 1
			access.report = nil
		elseif me == gc_party.leader_id then
			for _, m in ipairs(gc_party.members) do
				if seen[m.steam_id] then access.rejected[m.steam_id] = d end
			end
		end
		access.dirty, gc_party.force_sync = true, true
		Log.Write("[DC-Party] Dota отклонила поиск, сложность D" .. d .. " не открыта")
		return
	end
	local is_in_game_err = res_u:find("IN_GAME", 1, true) ~= nil
		or res_u:find("INGAME", 1, true) ~= nil
		or res_u:find("ALREADY_IN_GAME", 1, true) ~= nil
		or res_u:find("IN_LOBBY", 1, true) ~= nil
		or res_u:find("LOBBY", 1, true) ~= nil
		or res_u:find("IN_MATCH", 1, true) ~= nil
		or tok_l:find("in_game", 1, true) ~= nil
		or tok_l:find("ingame", 1, true) ~= nil
		or tok_l:find("in_lobby", 1, true) ~= nil
		or tok_l:find("already_in", 1, true) ~= nil
		or tok_l:find("currently_in_game", 1, true) ~= nil
	local is_ban_like = (not is_in_game_err) and ((res_n == 104 or res_n == 102 or res_n == 106 or res_n == 112 or res_n == 113)
		or res_u:find("COOLDOWN", 1, true) ~= nil
		or res_u:find("BAN", 1, true) ~= nil
		or res_u:find("DISABLED", 1, true) ~= nil
		or res_u:find("LOWPRIORITY", 1, true) ~= nil
		or res_u:find("LOW_PRIORITY", 1, true) ~= nil
		or res_u:find("VAC", 1, true) ~= nil
		or tok_l:find("cooldown", 1, true) ~= nil
		or tok_l:find("ban", 1, true) ~= nil
		or tok_l:find("disabled", 1, true) ~= nil
		or tok_l:find("penalty", 1, true) ~= nil)
	if #culprits == 0 and not is_ban_like and not is_in_game_err then return end
	gc_party.queue_fail = {
		result = res_s,
		error_token = token,
		debug_message = dbg:sub(1, 160),
		culprits = culprits,
		metadata = meta,
		in_game_blocker = is_in_game_err,
		party_id = tostring(gc_party.party_id or ""),
		leader_id = tostring(gc_party.leader_id or ""),
		ts = os.clock(),
		wall_ts = os.time(),
	}
	if is_in_game_err and #culprits > 0 then
		gc_party.pending_in_game_culprits = culprits
	end
	gc_party.force_sync = true
	Log.Write(string.format("[DC-Party] GC StartFindingMatch отклонён: result=%s token=%s culprits=[%s] meta=%d in_game=%s",
		res_s, token, table.concat(culprits, ","), meta, tostring(is_in_game_err)))
end

local function parse_gc_party_json(tbl)
	if type(tbl) ~= "table" then return end
	if tbl.party_id or tbl.leader_id or type(tbl.member_ids) == "table" or type(tbl.members) == "table" then
		local prev_pid = gc_party.party_id
		if tbl.party_id then gc_party.party_id = tostring(tbl.party_id) end
		if tbl.leader_id then gc_party.leader_id = tostring(tbl.leader_id) end
		local previous_state=gc_party.state
		gc_party.state = gc_party.normalize_party_state(tbl.state)
		if previous_state~=gc_party.state then invalidate_party_sync() end
		if gc_party.state == "FINDING_MATCH" or gc_party.state == "IN_MATCH" or (prev_pid and gc_party.party_id and prev_pid ~= gc_party.party_id) then
			gc_party.queue_fail = nil
		end
		local my_sid, _, my_name = get_steam_info()
		account_access(my_sid)
		local list = {}
		-- Never use another member's previous snapshot when their new metadata is incomplete.
		local limits = {}
		-- Dota 2 CSODOTAParty stores SteamID64 strings in `member_ids` (NOT inside `members[i]`)!
		if type(tbl.member_ids) == "table" and #tbl.member_ids > 0 then
			local aligned = type(tbl.members) == "table" and #tbl.members == #tbl.member_ids
			for i, raw_sid in ipairs(tbl.member_ids) do
				local sid = tostring(raw_sid or "")
				if sid ~= "" and sid ~= "0" then
					local details = aligned and tbl.members[i]
					if type(details) == "table" and tostring(details.steam_id or details.member_id or sid) == sid then
						local limit = carnival_limit(details)
						if limit then limits[sid] = limit end
					end
					list[#list + 1] = {
						steam_id = sid,
						name = (sid == my_sid and my_name ~= "") and my_name or sid,
						is_leader = (sid == tostring(gc_party.leader_id or "")),
					}
				end
			end
		elseif type(tbl.members) == "table" then
			for _, m in ipairs(tbl.members) do
				local sid = type(m) == "table" and (m.steam_id or m.member_id) or nil
				if sid then
					local s = tostring(sid)
					local limit = carnival_limit(m)
					if limit then limits[s] = limit end
					list[#list + 1] = {
						steam_id = s,
						name = tostring(m.name or ((s == my_sid and my_name ~= "") and my_name or s)),
						is_leader = (s == tostring(gc_party.leader_id or "")),
					}
				end
			end
		end
		if #list > 0 then
			observe_personal_level(my_sid, limits[my_sid], "party_event")
			limits[my_sid] = access.limits[my_sid]
			local prev_n = #gc_party.members
			local ids = {tostring(gc_party.party_id), tostring(gc_party.leader_id)}
			for _, m in ipairs(list) do ids[#ids + 1] = m.steam_id end
			local roster = table.concat(ids, ":")
			if gc_party.roster ~= roster then
				gc_party.roster = roster
				invalidate_party_sync()
			end
			gc_party.members = list
			local present = {[my_sid] = true}
			for _, m in ipairs(list) do present[m.steam_id] = true end
			access.limits = limits
			for sid in pairs(access.rejected) do
				if not present[sid] or prev_pid ~= gc_party.party_id or (limits[sid] and limits[sid]>=access.rejected[sid]) then access.rejected[sid] = nil end
			end
			access.dirty = true
			if prev_n ~= #list then access.next_refresh = 0 end
			for _, m in ipairs(list) do
				gc_party.outgoing[m.steam_id],gc_party.unconfirmed[m.steam_id] = nil,nil
				if not access.rejected[m.steam_id] then gc_party.skipped[m.steam_id] = nil end
			end
			if gc_party.leader_id and gc_party.leader_id ~= my_sid then gc_party.outgoing,gc_party.unconfirmed = {},{} end
			if #list >= 2 then
				gc_party.invites = {}
				gc_party.pending_accept_pid = nil
				auth.want_accept_from = nil
			end
			local sig = tostring(gc_party.party_id) .. ":" .. tostring(gc_party.leader_id) .. ":" .. tostring(#list) .. ":" .. tostring(gc_party.state)
			if sig ~= gc_party.last_logged_sig then
				gc_party.last_logged_sig = sig
				Log.Write(string.format("[DC-Party] GC Party: id=%s leader=%s members=%d state=%s",
					tostring(gc_party.party_id), tostring(gc_party.leader_id), #list, tostring(gc_party.state or "")))
			end
		end
	end
end

local act_cd = {kicked = {}, declined = {}, accept = 0, accept_pid = "", accept_tries = 0, leave = 0, last_leave_seq = 0, wrong_q = 0, dash_q_scan = 0}

local function parse_gc_invite_json(tbl)
	if type(tbl) ~= "table" then return end
	-- Dota 2 CSODOTAPartyInvite uses `group_id` (NOT `party_id`)!
	local pid = tbl.group_id or tbl.party_id
	if pid and tostring(pid) ~= "" and tostring(pid) ~= "0" then
		local spid = tostring(pid)
		local sid = tostring(tbl.sender_id or "")
		local sname = tostring(tbl.sender_name or "")
		local entry = {
			party_id = spid,
			sender_id = sid,
			sender_name = sname,
			invite_gid = tostring(tbl.invite_gid or ""),
			ts = os.clock(),
		}
		local updated = false
		for i, inv in ipairs(gc_party.invites) do
			if inv.party_id == spid then
				if act_cd.accept_pid == spid and inv.invite_gid ~= entry.invite_gid then
					act_cd.accept_pid = ""
				end
				gc_party.invites[i] = entry
				updated = true
				break
			end
		end
		if not updated then
			if act_cd.accept_pid == spid then act_cd.accept_pid = "" end
			gc_party.invites[#gc_party.invites + 1] = entry
		end
		Log.Write(string.format("[DC-Party] Получен GC инвайт: party_id=%s от %s (%s)", spid, sname, sid))
		-- While already in a match, NEVER accept party invites (auto-decline when Auto Party Finder is enabled so we don't block menu players!)
		if Engine and Engine.IsInGame and Engine.IsInGame() == true then
			if (ui.party_on and ui.party_on:Get() == true) or auth.remote_search then
				gc_party.pending_decline_pid = spid
			end
			return
		end
		-- Ignore invites from players we recently avoided (e.g. their party queued All Pick / non-Event)
		if sid ~= "" and gc_party.is_peer_avoided and gc_party.is_peer_avoided(sid) then
			Log.Write(string.format("[DC-Party] Игнорируем инвайт от %s (%s) — в списке избегания (не-ивент поиск)", sname, sid))
			return
		end
		-- If we are actively waiting to accept an invite from this leader, trigger immediate accept on next OnUpdateEx tick
		if auth.want_accept_from and os.clock() <= (auth.want_accept_until or 0) then
			if sid == auth.want_accept_from and (not auth.want_accept_party or auth.want_accept_party == spid) then
				gc_party.pending_accept_pid = spid
			end
		end
	end
end

local function decode_proto_b64(proto, b64)
	if type(b64) ~= "string" or b64 == "" or not (protobuf and protobuf.decodeToJSONfromString) then return nil, nil end
	-- UC Zone API: protobuf.decodeToJSONfromString(name, base64data) expects BASE64 first!
	local ok, inner = pcall(protobuf.decodeToJSONfromString, proto, b64)
	if ok and type(inner) == "string" and inner ~= "" then
		local parsed = j_decode(inner)
		if type(parsed) == "table" and next(parsed) ~= nil then
			return parsed, inner
		end
	end
	-- Fallback: raw binary if runtime expects decoded bytes
	local raw_bin = (net and net.from_base64) and net.from_base64(b64) or nil
	if type(raw_bin) == "string" and #raw_bin > 0 then
		local ok2, inner2 = pcall(protobuf.decodeToJSONfromString, proto, raw_bin)
		if ok2 and type(inner2) == "string" and inner2 ~= "" then
			local parsed2 = j_decode(inner2)
			if type(parsed2) == "table" and next(parsed2) ~= nil then
				return parsed2, inner2
			end
		end
	end
	return nil, nil
end

local function decode_so_object(type_id, obj_data, is_remove)
	local tid = tonumber(type_id)
	if not tid then return end
	if is_remove then
		if tid == 2003 then
			gc_party.party_id, gc_party.leader_id, gc_party.state, gc_party.members = nil, nil, nil, {}
			gc_party.roster = nil
			invalidate_party_sync()
			gc_party.queue_fail = nil
			gc_party.last_logged_sig = nil
			Log.Write("[DC-Party] GC Party удалена (SO remove 2003)")
		elseif tid == 2006 then
			local b64_list = (type(obj_data) == "table") and obj_data or (obj_data and {obj_data} or {})
			local identified = false
			for _, b64 in ipairs(b64_list) do
				local parsed = decode_proto_b64("CSODOTAPartyInvite", b64)
				local rpid = parsed and tostring(parsed.group_id or parsed.party_id or "") or ""
				if rpid ~= "" and rpid ~= "0" then
					identified = true
					for i = #gc_party.invites, 1, -1 do
						if gc_party.invites[i].party_id == rpid then
							table.remove(gc_party.invites, i)
						end
					end
				end
			end
			if not identified then
				gc_party.invites = {}
			end
		end
		return
	end
	if tid ~= 2002 and tid ~= 2003 and tid ~= 2004 and tid ~= 2006 then return end
	local proto = (tid == 2002 and "CSODOTAGameAccountClient")
		or (tid == 2003 and "CSODOTAParty")
		or (tid == 2004 and "CSODOTALobby")
		or "CSODOTAPartyInvite"
	local b64_list = (type(obj_data) == "table") and obj_data or {obj_data}
	for _, b64 in ipairs(b64_list) do
		local parsed, inner = decode_proto_b64(proto, b64)
		if parsed then
			if tid == 2002 then
				gc_party.parse_account_client(parsed)
			elseif tid == 2003 then
				gc_party.last_party_json = inner
				parse_gc_party_json(parsed)
				if gc_party.is_auto_party_active and gc_party.is_auto_party_active() then
					local bad_q, bad_desc = gc_party.check_search_mode(parsed, true)
					if bad_q then
						gc_party.pending_wrong_action = {
							mode = bad_desc or "non-Event",
							leader = tostring(parsed.leader_id or gc_party.leader_id or ""),
							from_lobby = false,
						}
					end
				end
			elseif tid == 2004 then
				if gc_party.is_auto_party_active and gc_party.is_auto_party_active() then
					local bad_l, bad_ldesc = gc_party.check_lobby_mode(parsed)
					if bad_l then
						gc_party.pending_wrong_action = {
							mode = bad_ldesc or "non-Event lobby",
							leader = tostring(gc_party.leader_id or ""),
							from_lobby = true,
						}
					end
				end
				local lout, lmid = parse_lobby_outcome(parsed)
				if lmid and lmid ~= "" and lmid ~= "0" and match.match_id == 0 and match.active then
					local mid_n = tonumber(lmid)
					if mid_n and mid_n > 0 then match.match_id = mid_n end
				end
				local current_id = tostring(match.match_id or 0)
				if lout and (current_id == "0" or lmid == "" or lmid == current_id) then
					match.lobby_outcome = lout
					match.lobby_outcome_mid = lmid or ""
					if match.active then match.in_game_outcome = lout end
					if match.pending_post and not match.pending_post.snap.in_game_outcome then
						local pmid = tostring(match.pending_post.snap.match_id or "")
						if pmid == "" or pmid == "0" or lmid == "" or lmid == pmid then
							match.pending_post.snap.in_game_outcome = lout
						end
					end
				end
			else
				gc_party.last_invite_json = inner
				parse_gc_invite_json(parsed)
			end
		end
	end
end

scope.dash_cache = {}
local function cached_dash_child(dash, id, pcall1)
	local p = scope.dash_cache[id]
	if p and pcall1(p.IsValid, p) then return p end
	-- Negative-cache missing Dashboard IDs for 15s so absent panels never trigger repeated full-DOM FindChildTraverse walks!
	local miss_k = id .. "_miss"
	local tc = os.clock()
	if p == false and (scope.dash_cache[miss_k] or 0) > tc then return nil end
	p = pcall1(dash.FindChildTraverse, dash, id)
	if p then
		scope.dash_cache[id] = p
		scope.dash_cache[miss_k] = nil
	else
		scope.dash_cache[id] = false
		scope.dash_cache[miss_k] = tc + 15.0
	end
	return p
end

local function read_party_snapshot()
	local sid, _, pname = get_steam_info()
	if #gc_party.members >= 1 then
		return {
			party_id = gc_party.party_id or "",
			state = gc_party.state or "UI",
			from_gc = true,
			size = #gc_party.members,
			is_leader = (gc_party.leader_id == sid) or (#gc_party.members <= 1),
			members = gc_party.members,
			pending_invites = gc_party.invites,
		}
	end
	-- Fallback Panorama Dashboard party member scan (cached panel handles — zero repeated FindChildTraverse)
	local members = {}
	local invites = {}
	local is_leader = true
	if Panorama and Panorama.GetPanelByName then
		local function pcall1(fn, ...) local ok, r = pcall(fn, ...); return ok and r or nil end
		local dash = scope.dash_cache.dash
		if not (dash and pcall1(dash.IsValid, dash)) then
			dash = pcall1(Panorama.GetPanelByName, "DotaDashboard", false)
			scope.dash_cache = {dash = dash}
		end
		if dash and pcall1(dash.IsValid, dash) then
			local pm = cached_dash_child(dash, "PartyMembers", pcall1)
			if pm and pcall1(pm.IsValid, pm) and pcall1(pm.IsVisible, pm) == true then
				local cnt = 0
				local n = pcall1(pm.GetChildCount, pm) or 0
				for i = 0, n - 1 do
					local ch = pcall1(pm.GetChild, pm, i)
					if ch and pcall1(ch.IsValid, ch) and pcall1(ch.IsVisible, ch) == true then
						local cls = pcall1(ch.GetClassList, ch) or {}
						local empty = false
						for _, c in ipairs(cls) do
							local lc = c:lower()
							if lc:find("empty", 1, true) or lc:find("placeholder", 1, true) or lc:find("add", 1, true) or lc == "hidden" then
								empty = true
							end
						end
						if not empty then
							cnt = cnt + 1
							members[#members + 1] = {steam_id = cnt == 1 and sid or ("slot_" .. cnt), name = cnt == 1 and pname or ("Slot " .. cnt), is_leader = false}
						end
					end
				end
			end
			if #members > 1 then
				-- Conservative default without GC SO cache: never assume a joiner is party leader unless explicitly confirmed!
				is_leader = false
				local wt = cached_dash_child(dash, "WeekendTourneySetup", pcall1)
				if wt and pcall1(wt.IsValid, wt) then
					if pcall1(wt.HasClass, wt, "LocalPlayerIsPartyLeader") == true then
						is_leader = true
					elseif pcall1(wt.HasClass, wt, "InParty") == true then
						is_leader = false
					end
				end
			end
			local inv_sec = cached_dash_child(dash, "PendingInvitesSection", pcall1)
			if inv_sec and pcall1(inv_sec.IsValid, inv_sec) and not pcall1(inv_sec.HasClass, inv_sec, "Hidden") and pcall1(inv_sec.IsVisible, inv_sec) == true then
				local inv_lbl = cached_dash_child(dash, "PendingInvitesLabel", pcall1)
				local txt = (inv_lbl and pcall1(inv_lbl.IsValid, inv_lbl) and pcall1(inv_lbl.GetPanelType, inv_lbl) == "Label") and pcall1(inv_lbl.GetText, inv_lbl) or ""
				local inv_n = tonumber(tostring(txt):match("(%d+)")) or 1
				if inv_n > 0 then
					invites[1] = {party_id = "", count = inv_n}
				end
			end
		end
	end
	if #members == 0 then
		members[1] = {steam_id = sid, name = pname, is_leader = true}
	else
		members[1].is_leader = is_leader
	end
	for _, iv in ipairs(gc_party.invites or {}) do invites[#invites + 1] = iv end
	return {
		party_id = gc_party.party_id or "",
		state = "",
		from_gc = false,
		size = #members,
		is_leader = is_leader,
		members = members,
		pending_invites = invites,
	}
end

local aq_state = {widget = nil, diff_widget = nil, last_set = nil, last_diff = nil, warned_missing = false}
local function get_aq_widget()
	if not aq_state.widget then
		local ok, w = pcall(Menu.Find, "Miscellaneous", "Other", "Auto Queue", "Main", "General", "Enable")
		if ok and w then aq_state.widget = w end
	end
	return aq_state.widget
end

local function get_aq_diff_widget()
	if not aq_state.diff_widget then
		local ok, w = pcall(Menu.Find, "Miscellaneous", "Other", "Auto Queue", "Main", "General", "Difficulties")
		if ok and w then aq_state.diff_widget = w end
	end
	return aq_state.diff_widget
end

local function apply_auto_queue_difficulty(diff_1based)
	local d = math.max(1, math.min(6, math.floor(tonumber(diff_1based) or ((ui.diff and ui.diff:Get() or 4) + 1))))
	local w = get_aq_diff_widget()
	if not w then return false end
	local items = nil
	if w.List then
		local ok_l, lst = pcall(w.List, w)
		if ok_l and type(lst) == "table" and #lst > 0 then items = lst end
	end
	if items and #items < d then return false end
	local idx1 = d
	local target_name = (items and items[idx1]) or tostring(idx1)
	local ok_g, cur = pcall(w.Get, w)
	if ok_g and type(cur) == "number" then
		-- Umbrella Combo (0-based index)
		local idx0 = idx1 - 1
		if cur ~= idx0 then
			if not pcall(w.Set, w, idx0) then return false end
			local ok_read, selected = pcall(w.Get, w)
			if not ok_read or selected ~= idx0 then return false end
			scope.routines.notice("difficulty","Umbrella · сложность автопоиска "..idx1,"Umbrella · auto queue difficulty "..idx1)
			aq_state.last_diff = idx1
			Log.Write(string.format("[DC-Party] Auto Queue Difficulties -> %s (D%d)", tostring(target_name), idx1))
		end
		return true
	end
	if items then
		-- Umbrella MultiCombo (per-item boolean toggles)
		local changed = false
		for i, name in ipairs(items) do
			local want = (i == idx1)
			local ok_i, on = pcall(w.Get, w, name)
			if not ok_i or on ~= want then
				changed = true
				if w.Set then pcall(w.Set, w, name, want) end
			end
		end
		if changed and w.Update then
			local ok_chk, target_on = pcall(w.Get, w, target_name)
			if not ok_chk or target_on ~= true then
				pcall(w.Update, w, items, {target_name})
			end
		end
		for i, name in ipairs(items) do
			local ok, on = pcall(w.Get, w, name)
			if not ok or on ~= (i == idx1) then return false end
		end
		if changed then
			scope.routines.notice("difficulty","Umbrella · сложность автопоиска "..idx1,"Umbrella · auto queue difficulty "..idx1)
			Log.Write(string.format("[DC-Party] Auto Queue Difficulties -> %s (D%d)", tostring(target_name), idx1))
		end
		aq_state.last_diff=idx1
		return true
	end
	return false
end

local function apply_auto_queue(want_on, target_diff, reason)
	if not ui.manage_aq:Get() then return end
	if want_on and not apply_auto_queue_difficulty(target_diff or ((ui.diff and ui.diff:Get() or 4) + 1)) then
		want_on, reason = false, "не удалось выставить выбранную сложность"
		if not aq_state.warned_diff then Log.Write("[DC-Party] Auto Queue OFF, " .. reason) end
		aq_state.warned_diff = true
	else
		aq_state.warned_diff = nil
	end
	local w = get_aq_widget()
	if not w then
		if not aq_state.warned_missing then
			aq_state.warned_missing = true
			Log.Write("[DC-Party] Виджет Umbrella Auto Queue не найден (Miscellaneous -> Other -> Auto Queue -> Main -> General -> Enable)")
		end
		return
	end
	local ok_g, cur = pcall(w.Get, w)
	if ok_g and cur ~= want_on then
		local wrote=pcall(w.Set,w,want_on)
		local readback,value=pcall(w.Get,w)
		if not wrote or not readback or value~=want_on then
			Log.Write("[DC-Party] Не удалось переключить Auto Queue, проверьте настройки Umbrella")
			return
		end
		aq_state.last_set = want_on
		scope.routines.notice("queue",want_on and "Umbrella · автопоиск включён" or "Umbrella · автопоиск отключён",
			want_on and "Umbrella · auto queue enabled" or "Umbrella · auto queue disabled")
		local why = reason or (want_on and "пати собрана, вы лидер" or "добор пати")
		Log.Write(string.format("[DC-Party] Auto Queue -> %s (%s)", want_on and "ON" or "OFF", why))
	end
end

local function run_dash_js(js, root_name)
	if not (Panorama and Panorama.GetPanelByName and Engine and Engine.RunScript) then return false end
	local ok_d, root = pcall(Panorama.GetPanelByName, root_name or "DotaDashboard", false)
	if ok_d and root then
		local ok_r, result = pcall(Engine.RunScript, js, root)
		return ok_r and result ~= false
	end
	return false
end

-- Track only Auto Party invitations. Never cancel all invites or kick an existing member.
local function cancel_party_invite(sid)
	if not (protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage) then return false end
	local payload = j_encode({invited_steamids = {sid}})
	if not payload then return false end
	local ok, req = pcall(protobuf.encodeFromJSON, "CMsgDOTACancelGroupInvites", payload)
	if not (ok and req and req.binary and (tonumber(req.size) or 0) > 0) then return false end
	local called, result = pcall(GC.SendMessage, req.binary, 7589, req.size)
	return called and result ~= false
end

function gc_party.clear_expected()
	auth.want_accept_from,auth.want_accept_party,auth.want_accept_until=nil,nil,nil
	gc_party.pending_accept_pid=nil
end

local function reset_party_search()
	gc_party.clear_expected()
	gc_party.outgoing, gc_party.skipped, gc_party.unconfirmed = {}, {}, {}
	access.rejected, access.queue = {}, nil
end

local function update_search_settings(diff, size)
	if gc_party.search_diff and (gc_party.search_diff ~= diff or gc_party.search_size ~= size) then
		-- GC membership updates already removed anyone who joined.
		for sid in pairs(gc_party.outgoing) do cancel_party_invite(sid) end
		gc_party.outgoing, gc_party.skipped, gc_party.unconfirmed = {}, {}, {}
		access.rejected = {}
		auth.want_accept_from, gc_party.pending_accept_pid = nil, nil
		access.queue = nil
		invalidate_party_sync()
		if gc_party.is_auto_party_active() then apply_auto_queue(false, nil, "изменены параметры поиска") end
	end
	gc_party.search_diff, gc_party.search_size = diff, size
end

local function invite_via_gc(sid,deadline)
	local cver = get_client_version()
	if protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage then
		local payload = j_encode({steam_id = sid, client_version = cver})
		if payload then
			local ok, req = pcall(protobuf.encodeFromJSON, "CMsgInviteToParty", payload)
			if ok and req and req.binary then
				local ok_s = send_versioned(req, 4501)
				if ok_s then gc_party.outgoing[sid] = deadline end
				Log.Write(string.format("[DC-Party] Отправлен GC инвайт (4501) игроку %s (ver=%d, size=%s, ok=%s)",
					sid, cver, tostring(req.size), tostring(ok_s)))
				return ok_s
			else
				Log.Write("[DC-Party] Ошибка encode CMsgInviteToParty: " .. tostring(req))
			end
		end
	end
	return false
end

function gc_party.invitation_created(tbl)
	local sid=tostring(tbl.steam_id or "")
	if not gc_party.outgoing[sid] then return end
	gc_party.unconfirmed[sid]=nil
	if tbl.user_offline==true then
		gc_party.outgoing[sid]=nil
		gc_party.avoid_peers[sid]=os.clock()+30
		gc_party.force_sync=true
		Log.Write("[DC-Party] Игрок офлайн, ждем замену")
	end
end

local function tick_outgoing_invites(t, in_game)
	if not next(gc_party.outgoing) and not next(gc_party.skipped) then return end
	if in_game or not gc_party.is_auto_party_active() then
		reset_party_search()
		return
	end
	for sid, deadline in pairs(gc_party.outgoing) do
		local check=gc_party.unconfirmed[sid]
		if #gc_party.members>=scope.get_target_size() or (#gc_party.members>=2 and gc_party.leader_id~=get_steam_info())
			or gc_party.state=="FINDING_MATCH" or gc_party.state=="IN_MATCH" then
			gc_party.outgoing[sid],gc_party.unconfirmed[sid]=nil,nil
		elseif t >= deadline then
			gc_party.unconfirmed[sid]=nil
			gc_party.outgoing[sid] = nil
			gc_party.skipped[sid] = true
			gc_party.force_sync = true
			local sent = cancel_party_invite(sid)
			Log.Write("[DC-Party] Нет входа за 15 с, ищем замену. Отмена инвайта: " ..
				(sent and "запрошена" or "ошибка отправки"))
		elseif check and t>=check then
			-- Запуск JS сам по себе не подтверждает создание инвайта в Dota.
			gc_party.unconfirmed[sid]=nil
			if not gc_party.is_peer_avoided(sid) then
				Log.Write("[DC-Party] За 3 с нет подтверждения приглашения, одна повторная отправка через GC")
				invite_via_gc(sid,deadline)
			end
		end
	end
end

local function send_party_invite(target_sid, target_aid)
	local sid = tostring(target_sid or "")
	local my_sid = get_steam_info()
	if not sid:match("^%d+$") or sid == "0" or sid == my_sid or not gc_party.is_auto_party_active()
		or gc_party.outgoing[sid] or gc_party.is_peer_avoided(sid) or #gc_party.members>=scope.get_target_size()
		or gc_party.state=="FINDING_MATCH" or gc_party.state=="IN_MATCH" then return false end
	-- Never send invites if we are already inside someone else's party as non-leader!
	if #gc_party.members >= 2 and gc_party.leader_id and gc_party.leader_id ~= "" and gc_party.leader_id ~= my_sid then
		return false
	end
	-- Skip if target is already inside our active GC party
	for _, m in ipairs(gc_party.members or {}) do
		if tostring(m.steam_id or "") == sid then return false end
	end
	local deadline = os.clock() + 15.0
	-- Primary: native Panorama DOTAInviteToParty (Dota C++ sends real client_version + ping_data!)
	local js = string.format("(function(){try{$.DispatchEvent('DOTAInviteToParty','%s');}catch(e){}})();", sid)
	local pan_ok = run_dash_js(js, "DotaDashboard")
	if pan_ok then
		gc_party.outgoing[sid] = deadline
		gc_party.unconfirmed[sid] = os.clock()+3
		Log.Write("[DC-Party] Запрошен Panorama инвайт, ждём подтверждения GC для " .. sid)
		return true
	end
	-- Fallback: raw GC CMsgInviteToParty (4501) only if Panorama Dashboard unavailable
	return invite_via_gc(sid,deadline)
end

local function try_invite_popup()
	-- PendingInvitesSection is for outgoing invites. Only activate the incoming party popup.
	local js = [[
(function(){
	try {
		var d = $.GetContextPanel();
		var p = d.FindChildTraverse('InvitingParty');
		while (p && p.paneltype !== 'PopupPartyInvite') p = p.GetParent();
		if (!p || !p.visible || p.BHasClass('Hidden')) return;
		var counter = p.FindChildTraverse('InviteIOfNLabel');
		if (counter && counter.visible && /[2-9]|[0-9]{2,}/.test(counter.text || '')) return;
		var b = p.FindChildTraverse('AcceptButton');
		if (b && b.visible && b.enabled !== false && b.actuallayoutwidth > 2 && b.actuallayoutheight > 2)
			$.DispatchEvent('Activated', b, 'mouse');
	} catch (e) {}
})();
]]
	return run_dash_js(js, "PopupManager") or run_dash_js(js, "DotaDashboard")
end

local function accept_party_invite()
	local t = os.clock()
	local sid = auth.want_accept_from
	gc_party.pending_accept_pid = nil
	if not sid or t > (auth.want_accept_until or 0) or not gc_party.is_auto_party_active()
		or #gc_party.members >= 2 or gc_party.is_peer_avoided(sid)
		or gc_party.state=="IN_MATCH" or gc_party.state=="FINDING_MATCH" then return end

	-- Revalidate on every attempt: the SO may have been removed or the hub may have reassigned us.
	local pid
	for i = #gc_party.invites, 1, -1 do
		local inv = gc_party.invites[i]
		if inv.sender_id == sid and (not auth.want_accept_party or inv.party_id == auth.want_accept_party) then
			if pid and pid~=inv.party_id then return end
			pid = inv.party_id
		end
	end
	if not pid then return end
	if act_cd.accept_pid ~= pid then
		act_cd.accept_pid, act_cd.accept_tries, act_cd.accept = pid, 0, 0
	end
	gc_party.pending_accept_pid = pid
	if t < act_cd.accept then return end
	act_cd.accept_tries = act_cd.accept_tries + 1
	local attempt = act_cd.accept_tries
	act_cd.accept = t + (attempt <= 2 and 4.0 or 12.0)

	-- A successful send is not a join. Only the party SO confirms membership.
	-- Alternate with the native client while the same unambiguous invite remains pending.
	local use_popup = #gc_party.invites == 1
	local cver, uncertain = get_client_version()
	local prefer_popup = attempt % 2 == 0
	if attempt == 1 then
		gc_party.popup_first = uncertain and use_popup and Panorama ~= nil
		if gc_party.popup_first then act_cd.accept = t + 1.5 end
	end
	if gc_party.popup_first then prefer_popup = attempt % 2 == 1 end
	if prefer_popup and use_popup and try_invite_popup() then
		Log.Write("[DC-Party] Проверяем окно инвайта Panorama")
		return
	end
	if protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage then
		local payload = j_encode({party_id = pid, accept = true, client_version = cver})
		if payload then
			local ok, req = pcall(protobuf.encodeFromJSON, "CMsgPartyInviteResponse", payload)
			if ok and req and req.binary then
				if send_versioned(req, 4503) then
					Log.Write(string.format("[DC-Party] GC AcceptInvite (4503) ver=%d попытка=%d, ждём входа", cver, attempt))
					return
				end
			end
		end
	end
	Log.Write("[DC-Party] Не удалось отправить GC AcceptInvite (4503)")
	if use_popup then try_invite_popup() end
end

function gc_party.waiting_for_invite(t)
	return auth.want_accept_from and t<=(auth.want_accept_until or 0) and #gc_party.members<2
		and gc_party.state~="IN_MATCH" and gc_party.state~="FINDING_MATCH" and gc_party.is_auto_party_active()
		and not gc_party.is_peer_avoided(auth.want_accept_from)
end

function gc_party.invite_action(action,resp,t)
	if action=="accept_invite" then
		local sid=tostring(resp.from_steam_id or "")
		local pid=tostring(resp.from_party_id or "")
		if pid=="" or pid=="0" then pid=nil end
		if not sid:match("^%d+$") or sid=="0" or sid==get_steam_info() or gc_party.is_peer_avoided(sid)
			or #gc_party.members>=2 or not gc_party.is_auto_party_active() then
			gc_party.clear_expected()
			return
		end
		local fresh=auth.want_accept_from~=sid or auth.want_accept_party~=pid
		auth.want_accept_from,auth.want_accept_party=sid,pid
		auth.want_accept_until=t+12
		accept_party_invite()
		if fresh and not gc_party.pending_accept_pid then
			Log.Write("[DC-Party] Сервер подобрал лидера, ждём входящий инвайт Dota до 12 с")
		end
	elseif action~="wait_in_pool" or not gc_party.waiting_for_invite(t) then
		gc_party.clear_expected()
	end
end

function gc_party.decline_invite(party_id)
	local pid = tostring(party_id or "")
	if pid == "" or pid == "0" then return false end
	local t = os.clock()
	if t < (act_cd.declined[pid] or 0) then return false end
	act_cd.declined[pid] = t + 10.0
	if protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage then
		local payload = j_encode({party_id = pid, accept = false, client_version = get_client_version()})
		if payload then
			local ok, req = pcall(protobuf.encodeFromJSON, "CMsgPartyInviteResponse", payload)
			if ok and req and req.binary then
				local ok_s = send_versioned(req, 4503)
				Log.Write(string.format("[DC-Party] Отклонён GC инвайт (4503, в катке) party_id=%s (ok=%s)", pid, tostring(ok_s)))
				return ok_s == true
			end
		end
	end
	return false
end

function gc_party.kick_member(target_sid, reason)
	local sid = tostring(target_sid or "")
	if not sid:match("^%d+$") or sid=="0" then return false end
	local my_sid = get_steam_info()
	if sid == "" or sid == my_sid then return false end
	if gc_party.leader_id and gc_party.leader_id ~= "" and gc_party.leader_id ~= my_sid then return false end
	local t = os.clock()
	if t < (act_cd.kicked[sid] or 0) then return false end
	act_cd.kicked[sid] = t + 6.0
	local sent = false
	if protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage then
		local payload = j_encode({steam_id = sid})
		if payload then
			local ok, req = pcall(protobuf.encodeFromJSON, "CMsgKickFromParty", payload)
			if ok and req and req.binary then
				-- k_EMsgGCKickFromParty = 4504
				local ok_s, result = pcall(GC.SendMessage, req.binary, 4504, req.size)
				sent = ok_s and result ~= false
				Log.Write(string.format("[DC-Party] Кик участника %s (GC 4504, ok=%s, причина=%s)",
					sid, tostring(sent), tostring(reason or "in_game")))
			end
		end
	end
	if not sent then
		local js = string.format("(function(){try{$.DispatchEvent('DOTAKickFromParty','%s');}catch(e){}})();", sid)
		if run_dash_js(js, "DotaDashboard") then sent = true end
	end
	gc_party.force_sync = true
	return sent
end

local function request_party_levels(t)
	if t < access.next_refresh or not (protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage) then return end
	access.next_refresh = t + 60
	local ok, req = pcall(protobuf.encodeFromJSON, "CMsgClientToGCUpdatePartyEventGameLevel", "{}")
	if ok and req and req.binary and req.size then
		pcall(GC.SendMessage, req.binary, 9150, req.size)
	end
end

-- This tooltip shows the local account's highest unlocked tier, not the selected queue.
local function read_personal_badge()
	local root = Panorama.GetPanelByName("Tooltips", false)
	local badge = root and root:FindChildTraverse("CurrentAscension")
	if not badge or not badge:IsVisible() or badge:GetPanelType() ~= "DOTADarkCarnivalAscensionBadge" then return end
	local numeric
	for i = 0, badge:GetChildCount() - 1 do
		local ch = badge:GetChild(i)
		if ch and ch:HasClass("AscensionLabel") then
			local label = utf8_lo(ch:GetText()):gsub("<[^>]+>", ""):match("^%s*(.-)%s*$")
			for _, lang in pairs(TEXT) do
				for d, name in ipairs(lang.diff_list) do
					local title = utf8_lo(name:match("·%s*(.+)") or name)
					if label == title or (d == 6 and label:find(title, 1, true) == 1) then return d end
				end
			end
		elseif ch and ch:HasClass("AscensionValue") then
			numeric = tonumber(tostring(ch:GetText()):match("^%s*([1-6])%s*$"))
		end
	end
	return numeric
end

local function check_party_access(t)
	local changed = access.dirty
	access.dirty = nil
	if Engine and Engine.IsInGame and Engine.IsInGame() then return false end
	local active = gc_party.is_auto_party_active()
	if not active and not access.editing then
		if changed then selected_difficulty() end
		return false
	end
	access.editing = nil
	local me = get_steam_info()
	if me == "" then return false end
	account_access(me)
	if (not access.report or access.report.source == "personal_badge") and t >= (access.badge_at or 0) then
		access.badge_at = t + 2
		local ok, limit = pcall(read_personal_badge)
		if ok and limit then observe_personal_level(me, limit, "personal_badge") end
	end
	local d = selected_difficulty()
	request_party_levels(t)
	if not active or gc_party.leader_id ~= me or gc_party.state ~= "UI" or #gc_party.members < 2 then return false end
	local blocked = false
	for _, m in ipairs(gc_party.members) do
		local sid = m.steam_id
		local limit = access.limits[sid]
		if sid ~= me and ((limit and limit < d) or access.rejected[sid] == d) then
			if not blocked then apply_auto_queue(false, nil, "недоступная сложность") end
			blocked = true
			if not ui.remove_locked:Get() then
				local msg=language_code=="ru" and "Поиск остановлен. Участнику недоступна D" or "Queue paused. A member lacks D"
				if auth.party_txt~=msg..d then
					auth.party_txt=msg..d
					scope.render_status()
				end
			elseif gc_party.kick_member(sid, "difficulty_locked_D" .. d) then
				gc_party.skipped[sid] = true
				access.rejected[sid] = d
			end
		end
	end
	return blocked
end

local function leave_party()
	local t = os.clock()
	if t < act_cd.leave then return end
	act_cd.leave = t + 4.5
	local in_g = Engine and Engine.IsInGame and Engine.IsInGame() == true
	if protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage then
		local ok, req = pcall(protobuf.encodeFromJSON, "CMsgLeaveParty", "{}")
		if ok and req and req.binary then
			-- k_EMsgGCLeaveParty = 4505 (NOT 4504 which is k_EMsgGCKickFromParty!)
			-- Safe even while in_game: leaves only the party object without disconnecting from the active match!
			local ok_s = pcall(GC.SendMessage, req.binary, 4505, req.size)
			Log.Write(string.format("[DC-Party] Отправлен GC LeaveParty (4505, ok=%s%s)",
				tostring(ok_s), in_g and ", в катке — выход только из пати" or ""))
		end
	end
	if in_g then return end
	local js = [[
(function(){
	try {
		try { $.DispatchEvent('DOTALeaveParty'); } catch(e) {}
		var d = $.GetContextPanel();
		var btn = d && d.FindChildTraverse ? (d.FindChildTraverse('LeavePartyButton') || d.FindChildTraverse('PartyLeaveButton')) : null;
		if (btn && btn.visible !== false) $.DispatchEvent('Activated', btn, 'mouse');
	} catch (e) {}
})();
]]
	run_dash_js(js, "DotaDashboard")
end

scope.get_client_version = get_client_version
scope.access = access
scope.invalidate_party_sync = invalidate_party_sync
scope.selected_difficulty = selected_difficulty
scope.reset_party_search = reset_party_search
scope.update_search_settings = update_search_settings
scope.tick_outgoing_invites = tick_outgoing_invites
scope.check_party_access = check_party_access
scope.gc_party = gc_party
scope.aq_state = aq_state
scope.act_cd = act_cd
scope.apply_auto_queue = apply_auto_queue
scope.leave_party = leave_party
scope.cached_dash_child = cached_dash_child
scope.apply_auto_queue_difficulty = apply_auto_queue_difficulty
scope.MIN_CLIENT_VERSION = MIN_CLIENT_VERSION
scope.decode_so_object = decode_so_object
scope.accept_party_invite = accept_party_invite
scope.read_party_snapshot = read_party_snapshot
scope.get_aq_widget = get_aq_widget
scope.send_party_invite = send_party_invite
end
