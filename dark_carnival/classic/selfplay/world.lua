return function(scope)
local Config = scope.Config
local plates, now, run, backstage_open = scope.plates, scope.now, scope.run, scope.backstage_open
local PLATE, log, NPC_PREFIX, SHOPKEEPER = scope.PLATE, scope.log, scope.NPC_PREFIX, scope.SHOPKEEPER
local optional, stalled, shared, set_task = scope.optional, scope.stalled, scope.shared, scope.set_task
local ext, TAG, order, ORDER = scope.ext, scope.TAG, scope.order, scope.ORDER
local hero_key, ui, fight = scope.hero_key, scope.ui, scope.fight

--#region World
local function nearest_npc(hero, match, radius)
	local pos = Entity.GetAbsOrigin(hero)
	local best, pick = radius or math.huge, nil
	for _, npc in ipairs(NPCs.GetAll()) do
		if Entity.IsAlive(npc) and not Entity.IsDormant(npc) then
			local name = NPC.GetUnitName(npc)
			if name and match(name, npc) then
				local d = (Entity.GetAbsOrigin(npc) - pos):Length2D()
				if d < best then best, pick = d, npc end
			end
		end
	end
	return pick, best
end

-- The airlock whose plates open the way on. The nearest one on arrival can be the previous
-- room's, so it's found by the event NPC beside it (shopkeeper, Crumpy, the door prize).
-- Only a pick made inside the room is kept.
-- Shared helpers for airlock / bonus / start pressure-plate buttons (2x2 squares or 4-pad arcs).
-- Prevents getting stuck near the old entrance airlock while teammates stand on the real buttons.
-- (plates table is declared above read_hud so enter/leave hooks can call plates.retire_airlock)

function plates.ally_info(hero)
	-- asked 2-4 times within one think (plate, airlock, cluster): the answer is kept for that tick.
	-- Callers only read the lists.
	local tick = now()
	local memo = run.ally_cache
	if memo and memo.t == tick and memo.hero == hero then return memo.peers, memo.ready, memo.center, memo.n end
	local team = Entity.GetTeamNum(hero)
	local peers, ready = {}, {}
	-- Outside the backstage, a teammate on a plate by the entrance (where the stage began, or a retired
	-- airlock's plates) stands on the old airlock's plate, not on a start pad: not "ready", and the team's
	-- middle is looked for among the others first (from the v2.4.2 script by another author)
	local skip_entry = (not run.in_airlock) and (not backstage_open())
	local function at_old_start(p)
		if not skip_entry or not p then return false end
		if plates.is_old_point(p, 520) then return true end
		return run.stage_start_pos ~= nil and (p - run.stage_start_pos):Length2D() < 560
	end
	-- the heroes list: at most a handful of entries instead of every NPC on the map
	for _, u in ipairs(Heroes.GetAll()) do
		if u ~= hero and Entity.IsAlive(u) and Entity.GetTeamNum(u) == team and NPC.IsHero(u) and not NPC.IsIllusion(u) then
			local p = Entity.GetAbsOrigin(u)
			local old_start = at_old_start(p)
			local is_r = NPC.HasModifier(u, "modifier_dark_carnival_tight_rope_ready") or (NPC.HasModifier(u, PLATE) and not old_start)
			local e = {unit = u, pos = p, ready = is_r, old_start = old_start}
			peers[#peers + 1] = e
			if is_r then ready[#ready + 1] = e end
		end
	end
	-- Tightest cluster of >= 2 allies (within 780u of each other); those off the entrance first
	local cluster_center, cluster_n = nil, 0
	for pass = 1, 2 do
		for i = 1, #peers do
			if pass == 2 or not peers[i].old_start then
				local sx, sy, sz, cnt = peers[i].pos.x, peers[i].pos.y, peers[i].pos.z, 1
				for j = 1, #peers do
					if j ~= i and (pass == 2 or not peers[j].old_start) and (peers[j].pos - peers[i].pos):Length2D() <= 780 then
						sx, sy, sz, cnt = sx + peers[j].pos.x, sy + peers[j].pos.y, sz + peers[j].pos.z, cnt + 1
					end
				end
				if cnt >= 2 and cnt > cluster_n then
					cluster_n = cnt
					cluster_center = Vector(sx / cnt, sy / cnt, sz / cnt)
				end
			end
		end
		if cluster_center then break end
	end
	run.ally_cache = {t = tick, hero = hero, peers = peers, ready = ready, center = cluster_center, n = cluster_n}
	return peers, ready, cluster_center, cluster_n
end

-- Cached single-pass scan of static-ish scene entities (C_DynamicProp & Logic_Airlock) so repeated
-- queries inside the same 1.5s window don't hammer Entities.GetAll() and spike frame time.
-- (Was 0.7 s: a walk over every entity on the map more than once a second for things that don't move.
-- The cache is dropped on every stage, encounter and airlock change, and entries are checked with
-- Entities.Contains where they are used.)
function plates.get_scene_lists(force)
	local t = now()
	local ec = run.ent_cache
	if not force and ec and t < ec.until_t then
		return ec.props, ec.airlocks
	end
	local props, airlocks = {}, {}
	for _, e in ipairs(Entities.GetAll()) do
		local cls = Entity.GetClassName(e)
		if cls == "C_DynamicProp" then
			props[#props + 1] = e
		elseif cls == "CDOTA_DarkCarnival_Logic_Airlock" then
			airlocks[#airlocks + 1] = e
		end
	end
	run.ent_cache = {props = props, airlocks = airlocks, until_t = t + 1.5}
	return props, airlocks
end

-- Locate a tight 3..6 cluster of C_DynamicProp pads (like the 2x2 red star plates) on flat traversable ground.
function plates.find_cluster(hero, prefer_pos, max_dist, avoid_pos, avoid_r)
	local hpos = Entity.GetAbsOrigin(hero)
	local peers, ready, team_c = plates.ally_info(hero)
	local ref = (ready[1] and ready[1].pos) or prefer_pos or team_c or hpos
	local rad = max_dist or 3800
	local all_props = plates.get_scene_lists()
	local props = {}
	for _, e in ipairs(all_props) do
		if Entities.Contains(e) then
			local o = Entity.GetAbsOrigin(e)
			if (o - hpos):Length2D() <= rad or (o - ref):Length2D() <= 1400 then
				if GridNav.IsTraversable(o) then
					props[#props + 1] = o
				end
			end
		end
	end
	local n = #props
	if n < 3 then return {} end
	-- Connected components where edges are 85..340u on same elevation (|dz| < 40)
	local visited = {}
	local best_pts, best_score = nil, math.huge
	for i = 1, n do
		if not visited[i] then
			local comp = {i}
			visited[i] = true
			local head = 1
			while head <= #comp do
				local ci = comp[head]
				head = head + 1
				local cp = props[ci]
				for j = 1, n do
					if not visited[j] then
						local jp = props[j]
						if math.abs(jp.z - cp.z) < 40 then
							local d = (jp - cp):Length2D()
							if d >= 85 and d <= 340 then
								visited[j] = true
								comp[#comp + 1] = j
							end
						end
					end
				end
			end
			if #comp >= 3 and #comp <= 6 then
				local pts = {}
				local cx, cy, cz = 0, 0, 0
				for _, idx in ipairs(comp) do
					local p = props[idx]
					pts[#pts + 1] = p
					cx, cy, cz = cx + p.x, cy + p.y, cz + p.z
				end
				cx, cy, cz = cx / #pts, cy / #pts, cz / #pts
				local cvec = Vector(cx, cy, cz)
				-- Reject sprawled fence lines (max distance from centroid > 460u)
				local spread = 0
				for _, p in ipairs(pts) do
					local sd = (p - cvec):Length2D()
					if sd > spread then spread = sd end
				end
				if spread <= 460 then
					local skip = avoid_pos and avoid_r and (cvec - avoid_pos):Length2D() < avoid_r
					local has_ready = false
					for _, rp in ipairs(ready) do
						if (rp.pos - cvec):Length2D() <= 550 then has_ready = true break end
					end
					-- Reject plate clusters belonging to a retired/previous backstage behind a closed fence.
					-- Check reachability on the ACTUAL plate pads `pts` (never only on centroid `cvec`, which
					-- can sit on an impassable post/pillar), and use a heavy score penalty instead of hard-dropping
					-- when it might be the only visible cluster in the room.
					local any_path = true
					if not skip and not has_ready then
						-- a retired airlock's plates: also outside the backstage, wider there (520, v2.4.2 script by
						-- another author: the old entrance's plates were taken for the room's start pads)
						local old_r = run.in_airlock and 290 or ((not backstage_open()) and 520 or 0)
						if old_r > 0 and plates.is_old_point(cvec, old_r) then skip = true end
						if not skip and run.in_airlock and plates.path_ok then
							any_path = false
							for _, pt in ipairs(pts) do
								if plates.path_ok(hpos, pt) then any_path = true break end
							end
						end
					end
					if not skip then
						local sc = (cvec - ref):Length2D()
						if #pts == 4 then sc = sc - 950 end
						if has_ready then sc = sc - 4200 end
						if not any_path then sc = sc + 3800 end
						if run.in_airlock and not has_ready and plates.point_visible then
							local vis = plates.point_visible(cvec)
							if vis == false then sc = sc + 2600 end
						end
						if team_c and (team_c - cvec):Length2D() <= 680 then sc = sc - 1400 end
						if not run.in_airlock and run.safe and (cvec - run.safe):Length2D() < 700 then sc = sc + 1600 end
						if sc < best_score then best_score, best_pts = sc, pts end
					end
				end
			end
		end
	end
	if not best_pts then return {} end
	table.sort(best_pts, function(a, b)
		local oa, ob = false, false
		for _, pe in ipairs(peers) do
			if (pe.pos - a):Length2D() < 88 then oa = true end
			if (pe.pos - b):Length2D() < 88 then ob = true end
		end
		if oa ~= ob then return not oa end
		return (a - hpos):Length2D() < (b - hpos):Length2D()
	end)
	return best_pts
end

-- Record the entrance Logic_Airlock right when stepping into backstage so we never lock onto it as the exit.
-- Geometry-agnostic (works in straight, L-, U-, and Z-shaped backstage rooms without invalid half-plane cuts).
function plates.mark_entry_airlock(entry_pos)
	run.entry_airlocks = run.entry_airlocks or {}
	if not entry_pos then return end
	for _, e in ipairs(Entities.GetAll()) do
		if Entity.GetClassName(e) == "CDOTA_DarkCarnival_Logic_Airlock" then
			local o = Entity.GetAbsOrigin(e)
			if o and (o - entry_pos):Length2D() < 560 then
				run.entry_airlocks[Entity.GetIndex(e)] = o
			end
		end
	end
end

function plates.is_entry_airlock(e, o)
	if not run.in_airlock or not e then return false end
	o = o or Entity.GetAbsOrigin(e)
	if not o then return false end
	if run.entry_airlocks then
		local prev = run.entry_airlocks[Entity.GetIndex(e)]
		if prev and (o - prev):Length2D() < 280 then return true end
	end
	return run.airlock_entry ~= nil and (o - run.airlock_entry):Length2D() < 560
end

-- Optional Fog-of-War check (returns true/false when Umbrella exposes FogOfWar, nil otherwise).
-- NOTE: Do NOT index _G here — Umbrella's Lua sandbox leaves _G as nil!
function plates.point_visible(o)
	if not o then return nil end
	local fow = FogOfWar
	if fow and fow.IsPointVisible then
		local ok, res = pcall(fow.IsPointVisible, o)
		if ok and type(res) == "boolean" then return res end
	end
	return nil
end

-- Helper: append coordinate to a deduplicated list (entindex-independent previous-room memory).
local function push_old_pt(list, o, min_sep)
	if not o then return end
	local sep = min_sep or 110
	for _, p in ipairs(list) do
		if (o.x - p.x) ^ 2 + (o.y - p.y) ^ 2 < sep * sep and math.abs((o.z or 0) - (p.z or 0)) < 120 then
			return
		end
	end
	list[#list + 1] = {x = o.x, y = o.y, z = o.z or 0}
end

-- The rooms left behind this match (their airlocks, NPCs, chests) are kept in the shared config with the
-- match's id and start time, so that a reload of the scripts mid-match doesn't forget them: the game makes
-- the hero anew now and then and the cheat reloads the scripts with it (twice in the eighteenth test,
-- 2026-12-09). Forgotten, the previous room's plates were the nearest "free" ones, and the hero walked back
-- to the last level for them, 5400 away from this airlock's shop and NPCs.
local OLD_ROOMS_KEY = "old_rooms"

local function match_key()
	local ok_m, mid = pcall(GameRules.GetMatchID)
	local ok_s, start = pcall(GameRules.GetGameStartTime)
	if not (ok_m and mid) then return nil end
	return tostring(mid) .. ":" .. tostring(math.floor((ok_s and start or 0) + 0.5))
end

function plates.save_old()
	local key = match_key()
	if not key then return end
	local parts = {key}
	for _, list in ipairs({run.old_al_pts or {}, run.old_npc_pts or {}}) do
		local pts = {}
		for i = math.max(1, #list - 79), #list do
			local p = list[i]
			pts[#pts + 1] = string.format("%d,%d,%d", math.floor(p.x + 0.5), math.floor(p.y + 0.5), math.floor((p.z or 0) + 0.5))
		end
		parts[#parts + 1] = table.concat(pts, ";")
	end
	Config.WriteString("dc_shared", OLD_ROOMS_KEY, table.concat(parts, "|"))
end

function plates.load_old()
	if run.old_loaded then return end
	local key = match_key()
	if not key then return end
	run.old_loaded = true
	local raw = Config.ReadString("dc_shared", OLD_ROOMS_KEY, "") or ""
	local fields = {}
	for f in (raw .. "|"):gmatch("([^|]*)|") do fields[#fields + 1] = f end
	if fields[1] ~= key then return end
	run.old_al_pts, run.old_npc_pts = run.old_al_pts or {}, run.old_npc_pts or {}
	local n = 0
	for k, list in ipairs({run.old_al_pts, run.old_npc_pts}) do
		for x, y, z in (fields[k + 1] or ""):gmatch("(-?%d+),(-?%d+),(-?%d+)") do
			push_old_pt(list, {x = tonumber(x), y = tonumber(y), z = tonumber(z)}, 100)
			n = n + 1
		end
	end
	log("old rooms restored after a reload", n)
end

function plates.is_old_point(o, rad)
	if not o then return false end
	plates.load_old()
	local r2 = (rad or 210) ^ 2
	for _, list in ipairs({run.old_npc_pts, run.old_al_pts}) do
		if list then
			for _, p in ipairs(list) do
				local dx, dy = o.x - p.x, o.y - p.y
				if dx * dx + dy * dy <= r2 and math.abs((o.z or 0) - p.z) < 160 then
					return true
				end
			end
		end
	end
	return false
end

-- Unit-safe previous-airlock check (handles entindex reuse AND respawned NPCs/chests on old rugs).
function plates.is_old_npc(npc)
	if not npc then return false end
	local o = Entity.GetAbsOrigin(npc)
	if not o then return false end
	plates.load_old()
	if run.old_npcs then
		local old = run.old_npcs[Entity.GetIndex(npc)]
		if old and (o - old):Length2D() < 280 then return true end
	end
	if run.old_npc_pts then
		for _, p in ipairs(run.old_npc_pts) do
			local dx, dy = o.x - p.x, o.y - p.y
			if dx * dx + dy * dy <= 210 * 210 and math.abs((o.z or 0) - p.z) < 160 then
				return true
			end
		end
	end
	return false
end

function plates.is_bad_npc(npc)
	if not npc or not run.bad_airlock_npcs then return false end
	local t = now()
	local idx = Entity.GetIndex(npc)
	local rec = run.bad_airlock_npcs[idx]
	if rec and t < rec.until_t then return true end
	local o = Entity.GetAbsOrigin(npc)
	if o then
		for _, r in pairs(run.bad_airlock_npcs) do
			if t < r.until_t and r.pos then
				local dx, dy = o.x - r.pos.x, o.y - r.pos.y
				if dx * dx + dy * dy <= 165 * 165 then return true end
			end
		end
	end
	return false
end

function plates.ban_npc(npc, dur, reason)
	if not npc then return end
	run.bad_airlock_npcs = run.bad_airlock_npcs or {}
	local idx = Entity.GetIndex(npc)
	local o = Entity.GetAbsOrigin(npc)
	run.bad_airlock_npcs[idx] = {until_t = now() + (dur or 45), pos = o and {x = o.x, y = o.y, z = o.z or 0} or nil}
	log("airlock: banned unreachable target", NPC.GetUnitName(npc) or "?", idx, reason or "wall")
end

-- Continuously record visible non-dormant objects we actually saw in the current backstage
-- so even huge winding backstages are completely retired when we leave.
function plates.track_airlock_entities(hero)
	if not run.in_airlock or not hero then return end
	local t = now()
	if t < (run.next_al_track or 0) then return end
	run.next_al_track = t + 0.8
	if type(run.cur_airlock_seen) ~= "table" or type(run.cur_airlock_seen.npcs) ~= "table" or type(run.cur_airlock_seen.als) ~= "table" then
		run.cur_airlock_seen = {npcs = {}, als = {}}
	end
	local seen_n = run.cur_airlock_seen.npcs
	local seen_a = run.cur_airlock_seen.als
	local hpos = Entity.GetAbsOrigin(hero)
	for _, n in ipairs(NPCs.GetAll()) do
		if Entity.IsAlive(n) and not Entity.IsDormant(n) then
			local nm = NPC.GetUnitName(n) or ""
			if nm:find(NPC_PREFIX, 1, true) == 1 or nm == SHOPKEEPER or nm == "npc_dota_dark_carnival_shrine"
				or nm == "npc_dota_dark_carnival_elite_chest" or nm:find("door_prize", 1, true)
				or nm == "npc_dota_building_airlock_indicator" then
				local o = Entity.GetAbsOrigin(n)
				if o and (o - hpos):Length2D() < 1600 and plates.point_visible(o) ~= false then
					seen_n[Entity.GetIndex(n)] = o
				end
			end
		end
	end
	local _, airlocks = plates.get_scene_lists()
	for _, e in ipairs(airlocks) do
		if Entities.Contains(e) and not Entity.IsDormant(e) then
			local o = Entity.GetAbsOrigin(e)
			if o and (o - hpos):Length2D() < 1600 and plates.point_visible(o) ~= false then
				seen_a[Entity.GetIndex(e)] = o
			end
		end
	end
end

function plates.retire_airlock()
	-- (what a reload left in the config first: the save below writes the whole list)
	plates.load_old()
	run.old_npcs = run.old_npcs or {}
	run.old_airlocks = run.old_airlocks or {}
	run.old_npc_pts = run.old_npc_pts or {}
	run.old_al_pts = run.old_al_pts or {}
	if run.cur_airlock_seen then
		for idx, o in pairs(run.cur_airlock_seen.npcs or {}) do
			run.old_npcs[idx] = o
			push_old_pt(run.old_npc_pts, o, 110)
		end
		for idx, o in pairs(run.cur_airlock_seen.als or {}) do
			run.old_airlocks[idx] = o
			push_old_pt(run.old_al_pts, o, 140)
		end
	end
	if run.airlock and Entities.Contains(run.airlock) then
		local o = Entity.GetAbsOrigin(run.airlock)
		run.old_airlocks[Entity.GetIndex(run.airlock)] = o
		push_old_pt(run.old_al_pts, o, 140)
	end
	for idx, o in pairs(run.entry_airlocks or {}) do
		run.old_airlocks[idx] = o
		push_old_pt(run.old_al_pts, o, 140)
	end
	local hero = Heroes.GetLocal()
	local hpos = hero and Entity.GetAbsOrigin(hero) or nil
	local ref = run.airlock_entry or hpos
	local function near_room(o, r)
		if not o then return false end
		if ref and (o - ref):Length2D() < r then return true end
		if hpos and (o - hpos):Length2D() < r then return true end
		return false
	end
	if ref or hpos then
		for _, e in ipairs(Entities.GetAll()) do
			if Entity.GetClassName(e) == "CDOTA_DarkCarnival_Logic_Airlock" then
				local o = Entity.GetAbsOrigin(e)
				if near_room(o, 1100) then
					run.old_airlocks[Entity.GetIndex(e)] = o
					push_old_pt(run.old_al_pts, o, 140)
				end
			end
		end
		for _, n in ipairs(NPCs.GetAll()) do
			if Entity.IsAlive(n) then
				local nm = NPC.GetUnitName(n) or ""
				if nm:find(NPC_PREFIX, 1, true) == 1 or nm == SHOPKEEPER or nm == "npc_dota_dark_carnival_shrine"
					or nm == "npc_dota_dark_carnival_elite_chest" or nm:find("door_prize", 1, true)
					or nm == "npc_dota_building_airlock_indicator" then
					local o = Entity.GetAbsOrigin(n)
					-- Retire entities that belong to the room we just left (visible/close/reachable),
					-- without retiring fogged/dormant entities sitting inside an UNVISITED adjacent backstage.
					local vis = plates.point_visible(o)
					local is_lit = not Entity.IsDormant(n) and vis ~= false
					local in_cur = (is_lit and vis == true and near_room(o, 6500))
						or (is_lit and near_room(o, 2600) and (not plates.path_ok or plates.path_ok(hpos or ref, o)))
						or near_room(o, 650)
					if in_cur then
						run.old_npcs[Entity.GetIndex(n)] = o
						push_old_pt(run.old_npc_pts, o, 110)
					end
				end
			end
		end
	end
	plates.save_old()
end

local function find_airlock(hero)
	plates.load_old()
	local peers, ready, team_c = plates.ally_info(hero)
	local hpos = Entity.GetAbsOrigin(hero)
	local bad_map = run.bad_airlocks or {}
	local old_map = run.old_airlocks or {}
	local function is_old_al(e, o)
		local prev = old_map[Entity.GetIndex(e)]
		if prev ~= nil and (o - prev):Length2D() < 280 then return true end
		if run.old_al_pts then
			for _, p in ipairs(run.old_al_pts) do
				local dx, dy = o.x - p.x, o.y - p.y
				if dx * dx + dy * dy <= 310 * 310 and math.abs((o.z or 0) - p.z) < 160 then
					return true
				end
			end
		end
		return false
	end
	local function ready_near(o)
		for _, rp in ipairs(ready) do
			if (rp.pos - o):Length2D() <= 680 then return true end
		end
		return false
	end
	if run.in_airlock and run.airlock and Entities.Contains(run.airlock) then
		local cidx = Entity.GetIndex(run.airlock)
		local cached_o = Entity.GetAbsOrigin(run.airlock)
		local bad = bad_map[cidx] == true or is_old_al(run.airlock, cached_o)
			or (plates.is_entry_airlock(run.airlock, cached_o) and not ready_near(cached_o))
		for _, rp in ipairs(ready) do
			if (rp.pos - cached_o):Length2D() > 700 then bad = true break end
		end
		if not bad and not ready[1] and team_c and run.airlock_entry then
			local td = (team_c - run.airlock_entry):Length2D()
			local cd = (cached_o - run.airlock_entry):Length2D()
			if td > cd + 700 and (team_c - cached_o):Length2D() > 800 then bad = true end
		end
		if not bad then return run.airlock end
		run.airlock = nil
	end
	local anchor = Entity.GetAbsOrigin(hero)
	if ready[1] then
		anchor = ready[1].pos
	elseif run.in_airlock then
		local entry = run.airlock_entry
		-- Prefer the room's event NPC / shopkeeper (the exit plates always sit beside them), then grouped allies
		local npc = nearest_npc(hero, function(name, n)
			if not (name:find(NPC_PREFIX, 1, true) == 1 or name == SHOPKEEPER) then return false end
			if plates.is_old_npc(n) or plates.is_bad_npc(n) then return false end
			local no = Entity.GetAbsOrigin(n)
			if plates.point_visible(no) == false then return false end
			if plates.near_path_ok and not plates.near_path_ok(hpos, no, 150) then return false end
			return not entry or (no - entry):Length2D() > 380
		end, 4600) or nearest_npc(hero, function(name, n)
			if not (name:find(NPC_PREFIX, 1, true) == 1 or name == SHOPKEEPER) then return false end
			if plates.is_old_npc(n) or plates.is_bad_npc(n) then return false end
			local no = Entity.GetAbsOrigin(n)
			if plates.near_path_ok and not plates.near_path_ok(hpos, no, 150) then return false end
			return true
		end, 4600)
		if team_c and entry and (team_c - entry):Length2D() > 500 then
			anchor = team_c
		elseif npc then
			anchor = Entity.GetAbsOrigin(npc)
		elseif team_c then
			anchor = team_c
		elseif entry then
			local best_p, best_pd = nil, 450
			for _, pe in ipairs(peers) do
				local pd = (pe.pos - entry):Length2D()
				if pd > best_pd then best_p, best_pd = pe.pos, pd end
			end
			if best_p then anchor = best_p end
		end
	elseif run.arrow then
		anchor = run.arrow
	elseif team_c then
		anchor = team_c
	end
	local cands = {}
	local _, airlocks = plates.get_scene_lists()
	for _, e in ipairs(airlocks) do
		if Entities.Contains(e) then
			local o = Entity.GetAbsOrigin(e)
			local d = (o - anchor):Length2D()
			if d < 5800 then
				cands[#cands + 1] = {
					e = e, o = o, d = d,
					bad = bad_map[Entity.GetIndex(e)] == true,
					old = is_old_al(e, o),
					entry = plates.is_entry_airlock(e, o),
				}
			end
		end
	end
	local has_non_spawn = false
	if not run.in_airlock and run.safe and not ready[1] then
		for _, c in ipairs(cands) do
			if (c.o - run.safe):Length2D() > 850 and not c.old then has_non_spawn = true break end
		end
	end
	local best, pick = math.huge, nil
	for _, c in ipairs(cands) do
		local skip = false
		local sc = c.d
		if run.in_airlock then
			-- Inside backstage, NEVER return the closed entrance arch or a retired/banned arch
			-- unless an ally is already standing ready on it.
			-- NOTE: Logic_Airlock itself often sits INSIDE an unwalkable archway wall, so check a ring
			-- around it and only penalize (never hard-skip the room's only exit arch!).
			if (c.entry or c.old or c.bad) and not ready_near(c.o) then skip = true end
			if not skip and not ready_near(c.o) and plates.near_path_ok and not plates.near_path_ok(hpos, c.o, 220) then
				sc = sc + 3400
			end
		elseif not ready[1] then
			if c.old or c.bad then skip = true end
			if has_non_spawn and (c.o - run.safe):Length2D() < 750 then skip = true end
		end
		if run.in_airlock and not ready_near(c.o) and plates.point_visible(c.o) == false then
			sc = sc + 2600
		end
		if not skip and sc < best then
			best, pick = sc, c.e
		end
	end
	if run.in_airlock then run.airlock = pick end
	return pick
end

-- What a drop restores, read off its model: the health and mana potions are drunk as they are picked up
-- (ItemCastOnPickup; hp_restore 100 + 5%, mana_restore 50 + 5%: npc_items_custom.txt), so taken on full
-- health they are thrown away, and an ally who needed one goes without. The hero walked over every one of
-- them at 100% in the thirteenth test (2026-12-09). Which models the drops have is not in any file we have
-- [unclear]: Dota's potion bottles (bottle_rejuvenation, bottle_mango) and anything named health / mana; the
-- models seen are logged once each (debug). Entity.GetModelName is not in the doc: called only when there.
---@return string|nil kind "hp", "mana" or nil (anything else: gold, a tome...)
function plates.drop_kind(e)
	run.drop_kinds = run.drop_kinds or {}
	local known = run.drop_kinds[e]
	if known ~= nil then return known or nil end
	---@type string|false
	local kind = false
	local model = "?"
	-- The drop's own name first: CDOTA_DarkCarnival_Pickup has an m_sPickupName (the schema's field names
	-- in the game's client.dll; read with Entity.GetField, entity.md:450). The model was all there was to go
	-- on, and Entity.GetModelName isn't there in game: every drop read "?" in the fifteenth test (2026-12-09).
	local ok_f, pname = pcall(Entity.GetField, e, "m_sPickupName", false)
	if ok_f and type(pname) == "string" and pname ~= "" then model = pname end
	-- (m_sPickupName read nothing in game: every drop was "?" through the eighteenth test - that string in
	-- client.dll belongs to another mode's data. The model, as the plates' is read, says what it is: the
	-- mode's items have bottle_rejuvenation, bottle_mango, heart001, gold_bag, gold_coin001, attrib_tome_xp,
	-- npc_items_custom.txt)
	if model == "?" then
		local ok_m, mn = pcall(Entity.GetField, e, "m_ModelName")
		if ok_m and type(mn) == "string" and mn ~= "" then model = mn end
	end
	if model == "?" then
		-- (not rawget: the cheat's Lua has no rawget - "attempt to call a nil value (global 'rawget')" broke
		-- self-play whenever a drop lay about, fourteenth test, 2026-12-09)

		local get_model = optional.modelName
		if type(get_model) == "function" then
			local ok, mn = pcall(get_model, e)
			if ok and type(mn) == "string" then model = mn end
		end
	end
	local m = model:lower()
	if m:find("rejuvenation", 1, true) or m:find("health", 1, true) or m:find("salve", 1, true) or m:find("flask", 1, true) then
		kind = "hp"
	elseif m:find("mango", 1, true) or m:find("mana", 1, true) or m:find("clarity", 1, true) then
		kind = "mana"
	elseif m:find("heart", 1, true) or m:find("life", 1, true) then
		kind = "life"
	elseif m:find("gold", 1, true) or m:find("coin", 1, true) or m:find("xp_pickup", 1, true) then
		kind = "coin"
	elseif m:find("tome", 1, true) then
		kind = "tome"
	end
	run.drop_kinds[e] = kind
	run.drop_models = run.drop_models or {}
	if not run.drop_models[model] then
		run.drop_models[model] = true
		log("drop seen", model, kind or "-")
	end
	return kind or nil
end

-- Whether the hero needs what a potion gives: below 80% health (60% mana) and short of at least what it
-- restores, so none of it is wasted.
function plates.drop_needed(hero, kind)
	if kind == "hp" then
		local hp, max = Entity.GetHealth(hero), math.max(1, Entity.GetMaxHealth(hero))
		return hp / max < 0.8 and max - hp >= 100 + max * 0.05
	elseif kind == "mana" then
		local mp, max = NPC.GetMana(hero), math.max(1, NPC.GetMaxMana(hero))
		return mp / max < 0.6 and max - mp >= 50 + max * 0.05
	end
	return true
end

-- Drops from crates and kills; walking over one takes it. The entity list is scanned once a second.
local function nearest_pickup(hero, radius)
	local t = now()
	if t >= (run.next_pickup_scan or 0) then
		run.next_pickup_scan = t + 1
		local list, kinds, old = {}, {}, run.drop_kinds or {}
		for _, e in ipairs(Entities.GetAll()) do
			if Entity.GetClassName(e) == "CDOTA_DarkCarnival_Pickup" then
				list[#list + 1] = e
				kinds[e] = old[e] -- (only the drops still there: a handle can be given out again)
			end
		end
		run.pickups, run.drop_kinds = list, kinds
	end
	local pos = Entity.GetAbsOrigin(hero)
	local best, pick = math.huge, nil
	local far = run.pickup_far or {}
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	for _, e in ipairs(run.pickups or {}) do
		run.pickup_skip = run.pickup_skip or {}
		local kind = plates.drop_kind(e)
		if Entities.Contains(e) and not Entity.IsDormant(e) and not run.pickup_skip[e] and not ((far[e] or 0) > t)
			and plates.drop_needed(hero, kind) then
			local d = (Entity.GetAbsOrigin(e) - pos):Length2D()
			-- standing on it and it's still there: not ours to take
			if d < 50 then
				run.pickup_skip[e] = true
			elseif d <= radius then
				-- by kind, as if nearer by so much (from the v2.4.2/2.4.3 script by another author): a life first,
				-- then gold, a tome; on low health a potion before everything
				local bonus = (hp < 0.58 and ((kind == "hp" and -1400) or (kind == "life" and -900)))
					or (kind == "life" and -420) or (kind == "coin" and -260) or (kind == "tome" and -200)
					or (kind == "hp" and hp < 0.48 and -520) or 0
				if d + bonus < best then best, pick = d + bonus, e end
			end
		end
	end
	return pick
end

-- What to pick up or break next within `radius`: a drop first, then a crate or vase, each only when
-- the walk there isn't much longer than the straight line (not across a chasm). Once chosen it is kept
-- until it is taken, the walk to it stalls, or 6 s pass. On a map of bridges (first test, 2026-12-08)
-- the nearest crate by air, across a chasm, came in and out of the 900 radius every think: the order
-- to break it led the hero the long way round, out of range, the walk after an enemy brought it back,
-- and the hero stood still between the two.
---@return CEntity|nil entity
---@return string|nil kind "drop" or "crate"
---@param opts {no_crates: boolean}|nil no_crates: drops only, no crate or vase to break
function plates.pickup_target(hero, pos, radius, opts)
	local t = now()
	local no_crates = opts and opts.no_crates
	run.pickup_far = run.pickup_far or {}
	local far = run.pickup_far
	local cur = run.pickup_goal
	if cur and no_crates and cur.kind == "crate" then run.pickup_goal, cur = nil, nil end
	if cur then
		local e = cur.ent
		local there = Entities.Contains(e) and not Entity.IsDormant(e) and (cur.kind == "drop" or Entity.IsAlive(e))
		-- (a potion the hero no longer needs, healed on the way, is left)
		if there and cur.kind == "drop" and not plates.drop_needed(hero, plates.drop_kind(e)) then there = false end
		if not there or t >= cur.until_t then
			run.pickup_goal = nil
		else
			local o = Entity.GetAbsOrigin(e)
			if stalled(pos, o, 3.0) then
				far[e], run.pickup_goal = t + 12, nil
				log("pickup: no way to it", cur.kind)
			elseif (o - pos):Length2D() <= radius * 1.5 then
				return e, cur.kind
			end
		end
	end
	local function reachable(e)
		local o = Entity.GetAbsOrigin(e)
		-- under an attack about to land (a projectile's lane, a marker): not now, but not marked either
		if shared.danger_soon and shared.danger_soon(o.x, o.y, 1.5, nil) >= 2 then return false end
		local ok, len = plates.near_path_ok(pos, o, 120)
		if ok and len <= (o - pos):Length2D() * 1.6 + 200 then return true end
		far[e] = t + 12
		return false
	end
	local drop = nearest_pickup(hero, radius)
	if drop and reachable(drop) then
		run.pickup_goal = {ent = drop, kind = "drop", until_t = t + 6}
		return drop, "drop"
	end
	if no_crates then return nil, nil end
	local crate = nearest_npc(hero, function(name, npc)
		return (name == "npc_dota_crate" or name == "npc_dota_vase") and not ((far[npc] or 0) > t)
	end, radius)
	if crate and reachable(crate) then
		run.pickup_goal = {ent = crate, kind = "crate", until_t = t + 6}
		return crate, "crate"
	end
	return nil, nil
end

-- The elite chest (the OpenEliteChest task) opens like an outpost: a right-click starts a channel on it.
-- A move-to-target order alone walked up to it, and was sent again every 2 s, which would cut a channel
-- short. Now: no orders while channelling, and the clicks by turns - the chest spell if the hero has one,
-- a move-to-target, an attack order - 0.9-1.15 s apart. No channel 3.8 s after getting there (or 20 s in
-- all): left for 20 s (keyed by the entity: indexes are handed out again). When a channel ends, its loot is picked up first (run.chest_loot_until, 1.6 s).
-- From the v2.4.2 script by another author (its bonus chests and crates are not taken over).
-- True while busy with it.
---@param hero CHero
---@param chest CNPC
---@return boolean
function plates.open_elite_chest(hero, chest)
	local t = now()
	local idx = Entity.GetIndex(chest)
	run.chest_left = run.chest_left or {}
	if t < (run.chest_left[chest] or 0) then return false end
	local cpos, pos = Entity.GetAbsOrigin(chest), Entity.GetAbsOrigin(hero)
	local cd = (cpos - pos):Length2D()
	local cw = run.chest_watch
	if not cw or cw.idx ~= idx then
		cw = {idx = idx, started = t, tries = 0, wait_until = 0}
		run.chest_watch = cw
	end
	if NPC.IsChannellingAbility(hero) then
		cw.channeling = true
		set_task("chest")
		return true
	elseif cw.channeling then
		run.chest_watch = nil
		run.chest_left[chest] = t + 120
		run.chest_loot_until = t + 1.6
		run.next_pickup_scan, run.next_floor_scan = 0, 0
		log("chest: channel finished", idx)
		return false
	end
	if cd <= 220 then cw.arrived = cw.arrived or t end
	if (cw.arrived and t - cw.arrived > 3.8) or t - cw.started > 20 then
		run.chest_left[chest] = t + 20
		run.chest_watch = nil
		log("chest: no channel, left for now", idx)
		return false
	end
	if not plates.watch_approach(hero, chest, "elite_chest") then return false end
	set_task("chest")
	if cd > 360 then
		scope.walk_to(cpos)
		return true
	end
	-- an order in flight is left alone
	if t < cw.wait_until then return true end
	cw.tries = cw.tries + 1
	local spell = shared.hero_spell(hero, "ability_dark_carnival_open_chest") or shared.hero_spell(hero, "ability_dark_carnival_channel_chest")
	run.last_move = nil
	if spell and cw.tries % 2 == 1 and Ability.IsCastable(spell, NPC.GetMana(hero)) then
		Ability.CastTarget(spell, chest, false, ext.enabled(), true, TAG)
		cw.wait_until = t + 1.15
	elseif cw.tries % 3 == 2 then
		order(ORDER.DOTA_UNIT_ORDER_MOVE_TO_TARGET, chest)
		cw.wait_until = t + 0.9
	else
		order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, chest)
		cw.wait_until = t + 0.95
	end
	log("chest: click", cw.tries, string.format("d=%.0f", cd))
	return true
end

-- Items lying on the floor for us (an augment out of the elite chest or off a boss; second test,
-- 2026-12-08: the hero stood ready on the plate with its own drop a few steps away). These take a
-- pick-up order, a walk over them does nothing. Ours: the item's owner is our player
-- (Item.GetPlayerOwnerID); with no owner on it, anything but an augment made for another hero. One that
-- is still on the floor 4 s after we got to it (no room for it, not ours after all) is left for a minute.
---@param hero CHero
---@param radius number
---@return boolean busy an order went out or is on its way
function plates.floor_item_step(hero, radius)
	local t = now()
	if t >= (run.next_floor_scan or 0) then
		run.next_floor_scan = t + 0.5
		run.floor_items = PhysicalItems.GetAll() or {}
	end
	local pos = Entity.GetAbsOrigin(hero)
	local my_id, key = Hero.GetPlayerID(hero), hero_key(hero)
	run.floor_skip = run.floor_skip or {}
	run.floor_seen = run.floor_seen or {}
	local debugging = ui.debug:Get()
	local best, bd, best_name, best_score
	for _, pi in ipairs(run.floor_items or {}) do
		if PhysicalItems.Contains(pi) and not Entity.IsDormant(pi) and t >= (run.floor_skip[Entity.GetIndex(pi)] or 0) then
			local o = Entity.GetAbsOrigin(pi)
			local d = (o - pos):Length2D()
			local item = PhysicalItem.GetItem(pi)
			local name = item and Ability.GetName(item) or ""
			-- A tome is worth a detour: stats for good (item_dark_carnival_attribute_tome_pickup, used as it is
			-- picked up: the mode's npc_items_custom.txt). The user saw one left lying after a stage (sixth
			-- test, 2026-12-09; nothing of it in the log): the floor was only looked at within 1200 with nobody
			-- about, and not at all once the exit was open.
			local prize = name:find("tome", 1, true) ~= nil
			local reach = prize and math.max(radius, 2500) or radius
			-- what lies about and why it is or isn't taken, once per item (debug log)
			local idx = Entity.GetIndex(pi)
			if debugging and d <= 3000 and not run.floor_seen[idx] then
				run.floor_seen[idx] = true
				log("floor seen", name ~= "" and name or "?", "owner", item and Item.GetPlayerOwnerID(item) or "?", "me", my_id,
					string.format("%.0f away, dz %.0f", d, o.z - pos.z))
			end
			if d <= reach and math.abs(o.z - pos.z) <= 300 then
				local owner = item and Item.GetPlayerOwnerID(item) or -1
				local mine = name ~= "" and owner == my_id
				if name ~= "" and not mine and owner < 0 then
					mine = not name:find("affix", 1, true) or (key ~= nil and name:find(key, 1, true) ~= nil)
				end
				-- the sideshows' thrown junk is never a find
				if name:find("banana", 1, true) or name:find("bomb", 1, true) or name:find("mine", 1, true) then mine = false end
				local score = d - (prize and 5000 or 0)
				if mine and (not best_score or score < best_score) then best, bd, best_name, best_score = pi, d, name, score end
			end
		end
	end
	if not best then
		run.floor_goal = nil
		return false
	end
	local idx = Entity.GetIndex(best)
	local g = run.floor_goal
	if not g or g.idx ~= idx then
		-- (looked at all the airlock long now: not one behind a fence, in the stage room left behind - a walk
		-- there is no longer than the straight line by much)
		local o = Entity.GetAbsOrigin(best)
		local ok_p, plen = plates.near_path_ok(pos, o, 120)
		if bd > 350 and not (ok_p and plen <= bd * 1.8 + 300) then
			run.floor_skip[idx] = t + 15
			run.floor_goal = nil
			log("floor item: no way to it", best_name)
			return false
		end
		g = {idx = idx, since = t}
		run.floor_goal = g
		log("floor item", best_name, string.format("%.0f away", bd))
	end
	if bd < 160 then g.near = g.near or t end
	if (g.near and t - g.near > 4) or t - g.since > 12 then
		run.floor_skip[idx] = t + 60
		run.floor_goal = nil
		log("floor item: left alone", best_name)
		return false
	end
	set_task("pickup", "item")
	if bd > 350 then
		scope.walk_to(Entity.GetAbsOrigin(best))
	elseif t >= (g.next_click or 0) then
		g.next_click = t + 0.6
		order(ORDER.DOTA_UNIT_ORDER_PICKUP_ITEM, best)
	end
	return true
end

-- Seconds left on the stage clock, from the mode's own entity (nil until it turns up).
local function phase_left()
	local gm = run.gamemode
	if not (gm and Entities.Contains(gm)) then
		gm = nil
		if now() >= (run.next_gm_scan or 0) then
			run.next_gm_scan = now() + 5
			for _, e in ipairs(Entities.GetAll()) do
				if Entity.GetClassName(e) == "CDOTA_DarkCarnival_GameMode" then gm = e break end
			end
		end
		run.gamemode = gm
	end
	if gm then
		local rn = Entity.GetField(gm, "m_nCurrentRoundNumber")
		if type(rn) == "number" and rn > 0 then shared.round_num = rn end
	end
	local left = gm and Entity.GetField(gm, "m_nPhaseTimeLeft")
	-- -1 between stages
	if type(left) == "number" and left >= 0 then return left end
	-- fallback: the "ten seconds left" notice
	if run.ten_left then return math.max(0, 10 - (now() - run.ten_left)) end
	return nil
end

-- Stage 1 and 2 finale bosses leave when the 120 s clock runs out; only Cogliacci (rounds 14-15)
-- has to die. If the boss won't go down in time, just stay alive until the clock frees the way.
local function boss_out_of_reach(hero)
	local round = run.gamemode and Entity.GetField(run.gamemode, "m_nCurrentRoundNumber")
	local left = phase_left()
	-- rounds 11-13 have no boss, so 12 splits the finales from Cogliacci whichever way rounds count
	if type(round) ~= "number" or round >= 12 or not left then return false end
	local boss
	for _, u in ipairs(fight.enemies(hero, Entity.GetAbsOrigin(hero), 3000)) do
		if NPC.GetUnitName(u.npc):find("_automaton$") then boss = u break end
	end
	if not boss then return run.boss_hopeless == true end
	-- Never give up when the boss is already below 40% HP!
	local bmax = math.max(1, Entity.GetMaxHealth(boss.npc))
	if boss.hp / bmax < 0.40 then
		run.boss_hopeless = false
		return false
	end
	local t = now()
	local samples = run.boss_samples or {}
	run.boss_samples = samples
	if #samples == 0 or t - samples[#samples].t >= 1 then samples[#samples + 1] = {t = t, hp = boss.hp} end
	while #samples > 1 and t - samples[1].t > 36 do table.remove(samples, 1) end
	local first = samples[1]
	-- Give the fight enough time (26s) so invulnerable/jump phases don't falsely lock us into permanent evade!
	if t - first.t < 26 then return false end
	local rate = (first.hp - boss.hp) / (t - first.t)
	-- Count alive teammates fighting near the boss so we don't abandon group DPS prematurely
	local near_allies = 0
	for _, ally in ipairs(Heroes.InRadius(Vector(boss.x, boss.y, boss.z or 0), 1400, Entity.GetTeamNum(hero), Enum.TeamType.TEAM_FRIEND, true, true) or {}) do
		if ally ~= hero and Entity.IsAlive(ally) and not NPC.IsIllusion(ally) then
			near_allies = near_allies + 1
		end
	end
	local margin = near_allies >= 2 and 1.30 or 1.05
	local hopeless = (rate <= 0 and left < 75) or (rate > 0 and boss.hp / rate > left * margin)
	if hopeless ~= run.boss_hopeless then
		log("boss", hopeless and "out of reach, surviving the clock" or "within reach", string.format("hp %.0f, %.0f/s, %.0fs left", boss.hp, rate, left))
	end
	run.boss_hopeless = hopeless
	return hopeless
end

scope.nearest_npc = nearest_npc
scope.find_airlock = find_airlock
scope.phase_left = phase_left
scope.boss_out_of_reach = boss_out_of_reach
end
