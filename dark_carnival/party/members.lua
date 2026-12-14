return function(scope)
local Config = scope.Config
local CFG, DUMP_DIR, get_steam_info, auth = scope.CFG, scope.DUMP_DIR, scope.get_steam_info, scope.auth
local ui, protobuf, j_decode, net = scope.ui, scope.protobuf, scope.j_decode, scope.net
local parse_lobby_outcome, match, j_encode = scope.parse_lobby_outcome, scope.match, scope.j_encode

--#region GC & Panorama Party Reader / Controller
local gc_party = {
	party_id = nil,
	leader_id = nil,
	state = nil,
	members = {},
	invites = {},
	msg_counts = {},
	last_party_json = nil,
	last_invite_json = nil,
	client_version = nil,
	pending_accept_pid = nil,
	last_logged_sig = nil,
	self_mm_ban_until = 0,
	queue_fail = nil,
}

local MIN_CLIENT_VERSION = 7026
local function get_client_version()
	if gc_party.client_version and gc_party.client_version >= MIN_CLIENT_VERSION then
		return gc_party.client_version
	end
	if Engine and Engine.GetBuildVersion then
		local ok, bv = pcall(Engine.GetBuildVersion)
		if ok and bv then
			local n = tonumber(tostring(bv):match("(%d+)"))
			if n and n >= MIN_CLIENT_VERSION and n <= 99999 then
				gc_party.client_version = n
				return n
			end
		end
	end
	local saved_cv = tonumber(Config.ReadInt(CFG, "client_version", 0)) or 0
	if saved_cv >= MIN_CLIENT_VERSION and saved_cv <= 99999 then
		gc_party.client_version = saved_cv
		return saved_cv
	end
	-- Try cached dc_queue_profile.json only if it is at least MIN_CLIENT_VERSION (never downgrade to stale 7011!)
	pcall(function()
		local f = io.open(DUMP_DIR .. "dc_queue_profile.json", "rb")
		if f then
			local txt = f:read("*a")
			f:close()
			local n = tonumber(txt and txt:match('"client_version"%s*:%s*(%d+)'))
			if n and n >= MIN_CLIENT_VERSION and n <= 99999 then
				gc_party.client_version = n
			end
		end
	end)
	if gc_party.client_version and gc_party.client_version >= MIN_CLIENT_VERSION then
		return gc_party.client_version
	end
	return MIN_CLIENT_VERSION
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
		gc_party.state = gc_party.normalize_party_state(tbl.state)
		if gc_party.state == "FINDING_MATCH" or gc_party.state == "IN_MATCH" or (prev_pid and gc_party.party_id and prev_pid ~= gc_party.party_id) then
			gc_party.queue_fail = nil
		end
		local my_sid, _, my_name = get_steam_info()
		local list = {}
		-- Dota 2 CSODOTAParty stores SteamID64 strings in `member_ids` (NOT inside `members[i]`)!
		if type(tbl.member_ids) == "table" and #tbl.member_ids > 0 then
			for _, raw_sid in ipairs(tbl.member_ids) do
				local sid = tostring(raw_sid or "")
				if sid ~= "" and sid ~= "0" then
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
					list[#list + 1] = {
						steam_id = s,
						name = tostring(m.name or ((s == my_sid and my_name ~= "") and my_name or s)),
						is_leader = (s == tostring(gc_party.leader_id or "")),
					}
				end
			end
		end
		if #list > 0 then
			local prev_n = #gc_party.members
			gc_party.members = list
			if #list >= 2 then
				gc_party.invites = {}
				gc_party.pending_accept_pid = nil
				auth.want_accept_from = nil
			end
			local sig = tostring(gc_party.party_id) .. ":" .. tostring(gc_party.leader_id) .. ":" .. tostring(#list) .. ":" .. tostring(gc_party.state)
			if sig ~= gc_party.last_logged_sig then
				gc_party.last_logged_sig = sig
				if #list ~= prev_n then
					gc_party.force_sync = true
				end
				Log.Write(string.format("[DC-Party] GC Party: id=%s leader=%s members=%d state=%s",
					tostring(gc_party.party_id), tostring(gc_party.leader_id), #list, tostring(gc_party.state or "")))
			end
		end
	end
end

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
				gc_party.invites[i] = entry
				updated = true
				break
			end
		end
		if not updated then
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
			if sid == "" or sid == tostring(auth.want_accept_from) then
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
			gc_party.queue_fail = nil
			gc_party.last_logged_sig = nil
			Log.Write("[DC-Party] GC Party удалена (SO remove 2003)")
		elseif tid == 2006 then
			local b64_list = (type(obj_data) == "table") and obj_data or (obj_data and {obj_data} or {})
			local removed_any = false
			for _, b64 in ipairs(b64_list) do
				local parsed = decode_proto_b64("CSODOTAPartyInvite", b64)
				local rpid = parsed and tostring(parsed.group_id or parsed.party_id or "") or ""
				if rpid ~= "" then
					for i = #gc_party.invites, 1, -1 do
						if gc_party.invites[i].party_id == rpid then
							table.remove(gc_party.invites, i)
							removed_any = true
						end
					end
				end
			end
			if not removed_any then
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
	local max_n = items and #items or 5
	local idx1 = math.max(1, math.min(d, max_n))
	local target_name = (items and items[idx1]) or tostring(idx1)
	local ok_g, cur = pcall(w.Get, w)
	if ok_g and type(cur) == "number" then
		-- Umbrella Combo (0-based index)
		local idx0 = idx1 - 1
		if cur ~= idx0 then
			pcall(w.Set, w, idx0)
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
		if changed or aq_state.last_diff ~= idx1 then
			aq_state.last_diff = idx1
			Log.Write(string.format("[DC-Party] Auto Queue Difficulties -> %s (D%d)", tostring(target_name), idx1))
		end
		return true
	end
	return false
end

local function apply_auto_queue(want_on, target_diff, reason)
	if not ui.manage_aq:Get() then return end
	if want_on then
		apply_auto_queue_difficulty(target_diff or ((ui.diff and ui.diff:Get() or 4) + 1))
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
		pcall(w.Set, w, want_on)
		aq_state.last_set = want_on
		local why = reason or (want_on and "пати собрана, вы лидер" or "добор пати")
		Log.Write(string.format("[DC-Party] Auto Queue -> %s (%s)", want_on and "ON" or "OFF", why))
	end
end

local act_cd = {invited = {}, kicked = {}, declined = {}, accept = 0, accept_pid = "", accept_tries = 0, leave = 0, last_leave_seq = 0, wrong_q = 0, dash_q_scan = 0}

local function run_dash_js(js, root_name)
	if not (Panorama and Panorama.GetPanelByName and Engine and Engine.RunScript) then return false end
	local ok_d, root = pcall(Panorama.GetPanelByName, root_name or "DotaDashboard", false)
	if ok_d and root then
		local ok_r = pcall(Engine.RunScript, js, root)
		return ok_r == true
	end
	return false
end

local function send_party_invite(target_sid, target_aid)
	local sid = tostring(target_sid or "")
	local my_sid = get_steam_info()
	if sid == "" or sid == my_sid then return false end
	-- Never send invites if we are already inside someone else's party as non-leader!
	if #gc_party.members >= 2 and gc_party.leader_id and gc_party.leader_id ~= "" and gc_party.leader_id ~= my_sid then
		return false
	end
	-- Skip if target is already inside our active GC party
	for _, m in ipairs(gc_party.members or {}) do
		if tostring(m.steam_id or "") == sid then return false end
	end
	local t = os.clock()
	if t < (act_cd.invited[sid] or 0) then return false end
	act_cd.invited[sid] = t + 12.0
	-- Primary: native Panorama DOTAInviteToParty (Dota C++ sends real client_version + ping_data!)
	local js = string.format("(function(){try{$.DispatchEvent('DOTAInviteToParty','%s');}catch(e){}})();", sid)
	local pan_ok = run_dash_js(js, "DotaDashboard")
	if pan_ok then
		Log.Write("[DC-Party] Отправлен Panorama инвайт (DOTAInviteToParty) игроку " .. sid)
		return true
	end
	-- Fallback: raw GC CMsgInviteToParty (4501) only if Panorama Dashboard unavailable
	local cver = get_client_version()
	if protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage then
		local payload = j_encode({steam_id = sid, client_version = cver})
		if payload then
			local ok, req = pcall(protobuf.encodeFromJSON, "CMsgInviteToParty", payload)
			if ok and req and req.binary then
				local ok_s = pcall(GC.SendMessage, req.binary, 4501, req.size)
				Log.Write(string.format("[DC-Party] Отправлен GC инвайт (4501) игроку %s (ver=%d, size=%s, ok=%s)",
					sid, cver, tostring(req.size), tostring(ok_s)))
			else
				Log.Write("[DC-Party] Ошибка encode CMsgInviteToParty: " .. tostring(req))
			end
		end
	end
	return true
end

local function accept_party_invite(party_id)
	if Engine and Engine.IsInGame and Engine.IsInGame() == true then return end
	local pid = tostring(party_id or "")
	-- Never re-accept if we are ALREADY inside this party!
	if pid ~= "" and gc_party.party_id == pid and #gc_party.members >= 2 then
		act_cd.accept_tries = 0
		return
	end
	local t = os.clock()
	if t < act_cd.accept then return end
	act_cd.accept = t + 4.0
	if act_cd.accept_pid ~= pid then
		act_cd.accept_pid = pid
		act_cd.accept_tries = 0
	end
	local try_n = act_cd.accept_tries
	act_cd.accept_tries = try_n + 1

	-- Primary: clean GC CMsgPartyInviteResponse (4503) with valid client_version (>= 7026), NO concurrent Panorama walk!
	local cver = get_client_version()
	if pid ~= "" and pid ~= "0" and protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage then
		local payload = j_encode({party_id = pid, accept = true, client_version = cver})
		if payload then
			local ok, req = pcall(protobuf.encodeFromJSON, "CMsgPartyInviteResponse", payload)
			if ok and req and req.binary then
				local ok_s = pcall(GC.SendMessage, req.binary, 4503, req.size)
				Log.Write(string.format("[DC-Party] Отправлен GC AcceptInvite (4503) party_id=%s (ver=%d, size=%s, ok=%s)",
					pid, cver, tostring(req.size), tostring(ok_s)))
				if ok_s then return end
			else
				Log.Write("[DC-Party] Ошибка encode CMsgPartyInviteResponse: " .. tostring(req))
			end
		end
	end

	-- Fallback ONLY if GC AcceptInvite could not be sent
	local js = string.format([[
(function(){
	try {
		var d = $.GetContextPanel();
		if (!d || !d.FindChildTraverse) return;
		var roots = [
			d.FindChildTraverse('PendingInvitesSection'),
			d.FindChildTraverse('PartyInvites')
		];
		var clicked = false;
		var walk = function(p, dep) {
			if (!p || clicked || dep > 7) return;
			if (p.visible === false || (p.BHasClass && p.BHasClass('Hidden'))) return;
			var id = (p.id || '').toLowerCase();
			var pt = p.paneltype || '';
			if ((pt === 'Button' || pt === 'TextButton') && (id.indexOf('accept') !== -1 || id.indexOf('confirm') !== -1 || id.indexOf('join') !== -1)) {
				$.DispatchEvent('Activated', p, 'mouse');
				clicked = true;
				return;
			}
			var n = p.GetChildCount ? p.GetChildCount() : 0;
			for (var i = 0; i < n; i++) walk(p.GetChild(i), dep + 1);
		};
		for (var r = 0; r < roots.length && !clicked; r++) {
			if (roots[r]) walk(roots[r], 0);
		}
	} catch (e) {}
})();
]])
	if run_dash_js(js, "DotaDashboard") then
		Log.Write("[DC-Party] Fallback принятие инвайта через Panorama party_id=" .. pid)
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
				local ok_s = pcall(GC.SendMessage, req.binary, 4503, req.size)
				Log.Write(string.format("[DC-Party] Отклонён GC инвайт (4503, в катке) party_id=%s (ok=%s)", pid, tostring(ok_s)))
				return ok_s == true
			end
		end
	end
	return false
end

function gc_party.kick_member(target_sid, reason)
	local sid = tostring(target_sid or "")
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
				local ok_s = pcall(GC.SendMessage, req.binary, 4504, req.size)
				sent = ok_s == true
				Log.Write(string.format("[DC-Party] Кик участника %s (GC 4504, ok=%s, причина=%s)",
					sid, tostring(ok_s), tostring(reason or "in_game")))
			end
		end
	end
	local js = string.format("(function(){try{$.DispatchEvent('DOTAKickFromParty','%s');}catch(e){}})();", sid)
	if run_dash_js(js, "DotaDashboard") then sent = true end
	gc_party.force_sync = true
	return sent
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
