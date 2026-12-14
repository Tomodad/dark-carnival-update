return function(scope)
local run, now, shared, log = scope.run, scope.now, scope.shared, scope.log
local plates, hero_restricted, set_task, move_to = scope.plates, scope.hero_restricted, scope.set_task, scope.move_to
local fight, ext, nearest_npc, find_airlock = scope.fight, scope.ext, scope.nearest_npc, scope.find_airlock
local backstage_open, NPC_PREFIX, SHOPKEEPER, PLATE = scope.backstage_open, scope.NPC_PREFIX, scope.SHOPKEEPER, scope.PLATE
local wants, stalled = scope.wants, scope.stalled

local walk_to, path_length
--#region Pathing
-- Our own path search on the 64-unit nav grid. GridNav.BuildPath doesn't know the stage's fences
-- and props; this one also treats walls learned by bumping into them (run.wall_cells) as shut.
local GRID = 64
local function cell_of(v) return math.floor(v / GRID) end
local function grid_key(cx, cy) return (cx + 1024) * 4096 + (cy + 1024) end

local function wall_cell_blocked(cells, k, t)
	if not cells then return false end
	local exp = cells[k]
	return exp ~= nil and t < exp
end

-- remember a wall point the nav grid doesn't have (with TTL so narrow corridors never stay sealed)
local function learn_wall_cell(x, y, ttl)
	run.wall_cells = run.wall_cells or {}
	local t = now()
	local key = grid_key(cell_of(x), cell_of(y))
	local until_t = t + (ttl or 45)
	local cur = run.wall_cells[key]
	if cur and cur > t then
		-- a wall already known: only its expiry moves. The walls are the same, so the paths worked out
		-- over them stay (a new version threw all three away, and A* ran again on every think while the
		-- hero rubbed the same wall; from the v2.4 script by another author)
		run.wall_cells[key] = math.max(cur, until_t)
		return
	end
	run.wall_cells[key] = until_t
	run.wall_version = (run.wall_version or 0) + 1
end

-- the Dodger plans its escapes over the same wall map
shared.learn_wall = learn_wall_cell
shared.blocked_at = function(x, y)
	return wall_cell_blocked(run.wall_cells, grid_key(cell_of(x), cell_of(y)), now())
end

-- Flat-array binary heap on f-cost (zero per-node table allocations -> eliminates GC FPS spikes)
local function heap_push(hn, hf, node, f)
	local n = #hn + 1
	hn[n], hf[n] = node, f
	while n > 1 do
		local up = n // 2
		if hf[up] <= f then break end
		hn[n], hf[n] = hn[up], hf[up]
		n = up
	end
	hn[n], hf[n] = node, f
end
local function heap_pop(hn, hf)
	local size = #hn
	if size == 0 then return nil end
	local top = hn[1]
	local ln, lf = hn[size], hf[size]
	hn[size], hf[size] = nil, nil
	size = size - 1
	if size > 0 then
		local n = 1
		while true do
			local l = n * 2
			if l > size then break end
			local r = l + 1
			local m = (r <= size and hf[r] < hf[l]) and r or l
			if lf <= hf[m] then break end
			hn[n], hf[n] = hn[m], hf[m]
			n = m
		end
		hn[n], hf[n] = ln, lf
	end
	return top
end

local STEPS = {{1, 0, 1}, {-1, 0, 1}, {0, 1, 1}, {0, -1, 1}, {1, 1, 1.414}, {1, -1, 1.414}, {-1, 1, 1.414}, {-1, -1, 1.414}}

-- Snap a slightly unwalkable cell (e.g. airlock arch / exit marker embedded inside a curtain wall,
-- or hero pressed against a cliff/tree) to the nearest traversable cell within `max_r` rings.
---@param cx integer
---@param cy integer
---@return integer, integer
local function snap_walkable(cx, cy, ref_x, ref_y, max_r, is_free)
	if is_free(cx, cy) then return cx, cy end
	local bx, by, best_sc = nil, nil, math.huge
	for r = 1, max_r do
		for dx = -r, r do
			for dy = -r, r do
				if math.abs(dx) == r or math.abs(dy) == r then
					local nx, ny = cx + dx, cy + dy
					if is_free(nx, ny) then
						local sc = (dx * dx + dy * dy) * 100 + math.abs(nx - ref_x) + math.abs(ny - ref_y)
						if sc < best_sc then bx, by, best_sc = nx, ny, sc end
					end
				end
			end
		end
		if bx and by then return bx, by end
	end
	return cx, cy
end

-- Corner points of a walkable way from `from` to `goal`, total length, and `exhausted` flag
-- (`true` when `from`'s entire connected component was searched without reaching `goal`).
-- Uses a per-stage GridNav traversability cache (`run.nav_cache`) + flat binary heap to avoid FPS drops.
local function find_path(from, goal, ignore_learned, loose_diag, max_budget, max_pad)
	local z = from.z
	local t = now()
	local sx, sy, gx, gy = cell_of(from.x), cell_of(from.y), cell_of(goal.x), cell_of(goal.y)
	local pad = max_pad or 38
	local minx, maxx = math.min(sx, gx) - pad, math.max(sx, gx) + pad
	local miny, maxy = math.min(sy, gy) - pad, math.max(sy, gy) + pad
	local walls = (not ignore_learned) and run.wall_cells or nil
	local nav = run.nav_cache
	local nav_n = run.nav_cache_n or 0
	if not nav or nav_n > 14000 then
		nav, nav_n = {}, 0
		run.nav_cache = nav
	end
	local function raw_free(cx, cy)
		local k = grid_key(cx, cy)
		local v = nav[k]
		if v == nil then
			v = GridNav.IsTraversable(Vector(cx * GRID + 32, cy * GRID + 32, z))
			nav[k] = v
			nav_n = nav_n + 1
		end
		return v
	end
	local function free(cx, cy)
		if cx < minx or cx > maxx or cy < miny or cy > maxy then return false end
		local k = grid_key(cx, cy)
		if walls and wall_cell_blocked(walls, k, t) then return false end
		return raw_free(cx, cy)
	end
	-- Snap goal (up to 4 cells = 256u) & start (up to 2 cells = 128u) out of arches/cliffs/curtain walls
	sx, sy = snap_walkable(sx, sy, gx, gy, 2, free)
	local ogx, ogy = gx, gy
	gx, gy = snap_walkable(gx, gy, sx, sy, 4, free)
	local snapped_goal = (gx ~= ogx or gy ~= ogy)
	local start, target = grid_key(sx, sy), grid_key(gx, gy)
	if start == target then
		run.nav_cache_n = nav_n
		return {snapped_goal and Vector(gx * GRID + 32, gy * GRID + 32, z) or goal}, (goal - from):Length2D(), false
	end
	local g, came, closed = {[start] = 0}, {}, {}
	local cx_of, cy_of = {[start] = sx}, {[start] = sy}
	local hn, hf = {}, {}
	heap_push(hn, hf, start, 0)
	local found, budget = false, max_budget or 3200
	while budget > 0 do
		local k = heap_pop(hn, hf)
		if not k then break end
		if k == target then found = true break end
		if not closed[k] then
			closed[k] = true
			budget = budget - 1
			local x, y = cx_of[k], cy_of[k]
			local gk = g[k]
			for i = 1, 8 do
				local s = STEPS[i]
				local nx, ny = x + s[1], y + s[2]
				local nk = grid_key(nx, ny)
				if not closed[nk] then
					local diag_ok = s[3] == 1
						or (loose_diag and (free(x + s[1], y) or free(x, y + s[2])))
						or (free(x + s[1], y) and free(x, y + s[2]))
					if diag_ok and (nk == target or free(nx, ny)) then
						local cost = gk + s[3]
						local prev = g[nk]
						if not prev or cost < prev then
							g[nk], came[nk], cx_of[nk], cy_of[nk] = cost, k, nx, ny
							local hx, hy = math.abs(nx - gx), math.abs(ny - gy)
							heap_push(hn, hf, nk, cost + math.max(hx, hy) + 0.414 * math.min(hx, hy))
						end
					end
				end
			end
		end
	end
	run.nav_cache_n = nav_n
	if not found then return nil, nil, budget > 0 end
	-- Reconstruct in O(N) by pushing then reversing (avoids O(N^2) table.insert at index 1)
	local rev = {}
	local k = target
	while k do
		rev[#rev + 1] = k
		k = came[k]
	end
	local ncells = #rev
	local cells = {}
	for i = 1, ncells do cells[i] = rev[ncells - i + 1] end
	local points = {}
	for i = 2, ncells do
		local a, b, c = cells[i - 1], cells[i], cells[i + 1]
		local turn = not c or (cx_of[b] - cx_of[a] ~= cx_of[c] - cx_of[b]) or (cy_of[b] - cy_of[a] ~= cy_of[c] - cy_of[b])
		if turn then points[#points + 1] = Vector(cx_of[b] * GRID + 32, cy_of[b] * GRID + 32, z) end
	end
	local final_pt = (snapped_goal and not raw_free(ogx, ogy)) and Vector(gx * GRID + 32, gy * GRID + 32, z) or goal
	if #points == 0 then return {final_pt}, (final_pt - from):Length2D(), false end
	points[#points] = final_pt
	return points, (g[target] or 0) * GRID, false
end
--#endregion

-- a straight walk from a to b stays on open ground (GridNav and active walls learned this stage)
---@param a Vector
---@param b Vector
local function clear_line(a, b)
	local dx, dy, dz = b.x - a.x, b.y - a.y, (b.z or a.z) - a.z
	local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dy * dy) / 24))
	local cells = run.wall_cells
	local t = cells and now() or 0
	for i = 1, steps do
		local k = i / steps
		local x, y, z = a.x + dx * k, a.y + dy * k, a.z + dz * k
		if not GridNav.IsTraversable(Vector(x, y, z)) then return false end
		if cells and wall_cell_blocked(cells, grid_key(cell_of(x), cell_of(y)), t) then return false end
	end
	return true
end

local function ensure_path(pos, goal, force)
	local t = now()
	-- Up to three goals are kept side by side. One think often asks about two (the exit hold and the unit
	-- being chased; the VIP's rock and the spot ahead of it), and with a single slot each question threw
	-- the other's path away: two or three full A* searches on every think, and the 2.2 s "no way there"
	-- memory never got a chance. `run.path` stays the path asked for last; clearing it, as every stage
	-- and wall reset does, drops them all.
	local list = run.path and run.paths
	if not list then
		list = {}
		run.paths = list
	end
	local ver = run.wall_version or 0
	for i = 1, #list do
		local kept = list[i]
		if (kept.goal - goal):Length2D() < 55 then
			if not force and t < kept.until_t and kept.walls == ver then
				run.path = kept
				return kept
			end
			table.remove(list, i)
			break
		end
	end
	local c
	local points, plen, exhausted = find_path(pos, goal, false, false, 3200, 38)
	-- Narrow slanted wooden bridges over chasms may only connect diagonally on the 64u grid
	if not points then
		points, plen = find_path(pos, goal, false, true, 2400, 32)
	end
	-- Fast native C++ GridNav fallback before any expensive raw retry
	if not points then
		local path = GridNav.BuildPath(pos, goal, false)
		if path and #path > 0 then
			local last_pt = path[#path]
			if (last_pt - goal):Length2D() < 340 or (last_pt - pos):Length2D() > 180 then
				points = path
				local sum, prev = 0, pos
				for _, pt in ipairs(path) do sum = sum + (pt - prev):Length2D(); prev = pt end
				plen = sum
			end
		end
	end
	-- Self-heal: if learned walls sealed off the only corridor, retry on raw GridNav and clear them
	if not points and run.wall_cells and next(run.wall_cells) and t >= (run.wall_reset_at or 0) then
		local raw_pts, raw_len = find_path(pos, goal, true, true, 2800, 36)
		if raw_pts then
			run.wall_cells, run.walls = nil, nil
			run.wall_version = (run.wall_version or 0) + 1
			run.wall_reset_at = t + 6
			points, plen = raw_pts, raw_len
			log("cleared learned walls that blocked the corridor")
		elseif exhausted then
			run.wall_reset_at = t + 4
		end
	end
	-- Cache failed lookups longer (2.2s) so unreachable targets never re-run A* every frame
	local ttl = points and 1.25 or 2.2
	c = {goal = goal, until_t = t + ttl, built_at = t, points = points, idx = 1, len = plen, walls = run.wall_version or 0}
	list[#list + 1] = c
	if #list > 3 then table.remove(list, 1) end
	run.path = c
	return c
end

path_length = function(pos, goal)
	local c = ensure_path(pos, goal, false)
	local points = c and c.points
	if not points or #points == 0 then return (goal - pos):Length2D() end
	local idx = math.max(1, math.min(#points, c.idx or 1))
	local sum = (points[idx] - pos):Length2D()
	for i = idx + 1, #points do
		sum = sum + (points[i] - points[i - 1]):Length2D()
	end
	return sum
end

-- Cached reachability check on raw GridNav (3rd return = true if start component exhausted).
function plates.path_ok(from, to)
	if not from or not to then return false, math.huge, false end
	local d = (to - from):Length2D()
	if d <= 180 then return true, d, false end
	local t = now()
	local cache = run.path_ok_cache
	if not cache or (cache._n or 0) > 220 then
		cache = {_n = 0}
		run.path_ok_cache = cache
	end
	-- The start is rounded to 256: a walking hero crossed a 128 cell every 0.3-0.45 s, which threw every
	-- answer away long before its 2.8-3.5 s were up. A number as the key, not a formatted string per call.
	local key = ((math.floor(from.x / 256) + 512) * 1024 + (math.floor(from.y / 256) + 512)) * 1048576
		+ (math.floor(to.x / 128) + 512) * 1024 + (math.floor(to.y / 128) + 512)
	local hit = cache[key]
	if hit and t < hit.until_t then
		return hit.ok, hit.len, hit.ex
	end
	local pts, plen, ex = find_path(from, to, true, true, 1600, 22)
	local ok = pts ~= nil
	local len = ok and (plen or d) or math.huge
	cache[key] = {ok = ok, len = len, ex = ex == true, until_t = t + (ok and 3.5 or 2.8)}
	cache._n = (cache._n or 0) + 1
	return ok, len, ex == true
end

-- Same as path_ok, checking a small ring around `to` only when needed; aborts immediately
-- when `from`'s connected component was already exhausted (fixes massive backstage FPS drops!).
function plates.near_path_ok(from, to, rad)
	local ok, plen, ex = plates.path_ok(from, to)
	if ok or ex then return ok, plen end
	local r = rad or 150
	for k = 0, 3 do
		local ang = k * 1.5707963
		local cand = Vector(to.x + math.cos(ang) * r, to.y + math.sin(ang) * r, to.z or 0)
		if GridNav.IsTraversable(cand) then
			local ok2, plen2, ex2 = plates.path_ok(from, cand)
			if ok2 then return true, plen2 end
			if ex2 then return false, math.huge end
		end
	end
	return false, math.huge
end

-- Fast stall-ban while walking to any backstage target (NPC, shopkeeper, elite chest, door prize).
-- Dynamic closed fences between adjacent backstages are NOT always in static GridNav, so if we fail
-- to close >= 80u over 3.2s while still > 210u away, seal a learned wall toward the fence and ban that target.
function plates.watch_approach(hero, npc, label)
	if not hero or not npc then return false end
	local t = now()
	local idx = Entity.GetIndex(npc)
	local hpos = Entity.GetAbsOrigin(hero)
	local npos = Entity.GetAbsOrigin(npc)
	local d = (npos - hpos):Length2D()
	local aw = run.approach_watch
	if not aw or aw.idx ~= idx then
		run.approach_watch = {idx = idx, best_d = d, best_t = t, started = t}
		return true
	end
	if d < aw.best_d - 75 or d <= 215 then
		aw.best_d = math.min(aw.best_d, d)
		aw.best_t = t
		return true
	end
	if hero_restricted(hero) or run.dialog ~= nil then
		aw.best_t = t
		return true
	end
	if run.in_airlock and d > 215 and t - aw.best_t >= 3.2 then
		-- Stamp a small wall barrier 90u & 150u ahead toward the blocked target so pathing steers away from the fence
		local ux, uy = (npos.x - hpos.x) / math.max(d, 1), (npos.y - hpos.y) / math.max(d, 1)
		local px, py = -uy, ux
		for _, sd in ipairs({85, 145}) do
			learn_wall_cell(hpos.x + ux * sd, hpos.y + uy * sd, 40)
			learn_wall_cell(hpos.x + ux * sd + px * 58, hpos.y + uy * sd + py * 58, 35)
			learn_wall_cell(hpos.x + ux * sd - px * 58, hpos.y + uy * sd - py * 58, 35)
		end
		plates.ban_npc(npc, 45, string.format("fence_stall(%s d=%.0f)", tostring(label or "npc"), d))
		run.approach_watch = nil
		run.talk_watch = nil
		run.talk_direct_until = nil
		run.path, run.progress, run.last_move = nil, nil, nil
		return false
	end
	return true
end

-- Local GridNav BFS inside a freshly entered backstage when no reachable NPC/plates are visible yet
-- (replaces the old decorative-shrine fallback and keeps moving forward down curved corridors).
function plates.explore_corridor(hero)
	if not hero or not run.in_airlock then return false end
	local t = now()
	local pos = Entity.GetAbsOrigin(hero)
	-- Stand STILL in backstage while waiting for teammates once we already saw the room (plates/airlock/shop/allies)
	-- or after 2 brief exploration steps — prevents endless spinning/circling in place!
	local peers, ready = plates.ally_info(hero)
	if ready[1] or run.plate_settled or (run.airlock and Entities.Contains(run.airlock)) then
		run.explore_pt = nil
		set_task("wait", "backstage")
		return true
	end
	if (run.explore_steps or 0) >= 2 then
		local any_near_ally = false
		for _, pe in ipairs(peers) do
			if (pe.pos - pos):Length2D() <= 1600 then any_near_ally = true break end
		end
		if any_near_ally or (run.airlock_at and t - run.airlock_at >= 14) then
			run.explore_pt = nil
			set_task("wait", "backstage")
			return true
		end
	end
	local entry = run.airlock_entry
	local ep = run.explore_pt
	if ep and t < ep.until_t and (ep.pos - pos):Length2D() > 140 then
		if ep.last_d and (ep.pos - pos):Length2D() > ep.last_d - 40 and t - ep.last_t > 2.4 then
			-- Stuck walking toward exploration point: stamp wall and pick a fresh direction
			local dd = (ep.pos - pos):Length2D()
			local ux, uy = (ep.pos.x - pos.x) / math.max(dd, 1), (ep.pos.y - pos.y) / math.max(dd, 1)
			learn_wall_cell(pos.x + ux * 85, pos.y + uy * 85, 35)
			run.explore_pt = nil
		else
			local cur_d = (ep.pos - pos):Length2D()
			if not ep.last_d or cur_d < ep.last_d - 40 then ep.last_d, ep.last_t = cur_d, t end
			set_task("explore")
			walk_to(ep.pos, false)
			return true
		end
	end
	-- Only explore when we still haven't walked far from entrance OR haven't explored recently
	if run.explore_next and t < run.explore_next then
		set_task("wait", "backstage")
		return true
	end
	run.explore_next = t + 4.0
	run.explore_steps = (run.explore_steps or 0) + 1
	local sx, sy = cell_of(pos.x), cell_of(pos.y)
	local q = {{sx, sy, 0}}
	local vis_map = {[grid_key(sx, sy)] = true}
	local best_pt, best_sc = nil, -math.huge
	local cells = run.wall_cells
	local z = pos.z
	local head = 1
	local dirs = {{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}}
	while head <= #q and head <= 220 do
		local cur = q[head]
		head = head + 1
		local cx, cy, dist = cur[1], cur[2], cur[3]
		if dist >= 5 and dist <= 18 then
			local wx, wy = (cx + 0.5) * GRID, (cy + 0.5) * GRID
			local wv = Vector(wx, wy, z)
			local skip = plates.is_old_point(wv, 320)
			if not skip and run.bad_airlock_npcs then
				for _, r in pairs(run.bad_airlock_npcs) do
					if t < r.until_t and r.pos and (wx - r.pos.x) ^ 2 + (wy - r.pos.y) ^ 2 < 420 * 420 then
						skip = true; break
					end
				end
			end
			if not skip then
				local sc = dist * 42
				if entry then sc = sc + (wv - entry):Length2D() * 0.9 end
				local pv = plates.point_visible(wv)
				if pv == true then sc = sc + 350 elseif pv == false then sc = sc - 180 end
				if sc > best_sc then best_sc, best_pt = sc, wv end
			end
		end
		if dist < 18 then
			for _, dv in ipairs(dirs) do
				local nx, ny = cx + dv[1], cy + dv[2]
				local nk = grid_key(nx, ny)
				if not vis_map[nk] and not wall_cell_blocked(cells, nk, t) then
					local nv = Vector((nx + 0.5) * GRID, (ny + 0.5) * GRID, z)
					if GridNav.IsTraversable(nv) then
						vis_map[nk] = true
						q[#q + 1] = {nx, ny, dist + 1}
					end
				end
			end
		end
	end
	if best_pt and (best_pt - pos):Length2D() > 260 then
		-- Stop oscillating back and forth once we're already far inside and everything is visited
		if entry and (best_pt - entry):Length2D() < (pos - entry):Length2D() + 140 and (pos - entry):Length2D() > 850 then
			return false
		end
		run.explore_pt = {pos = best_pt, until_t = t + 5.5, last_d = (best_pt - pos):Length2D(), last_t = t}
		set_task("explore")
		walk_to(best_pt, false)
		log("airlock: exploring open corridor", string.format("%.0f,%.0f", best_pt.x, best_pt.y))
		return true
	end
	return false
end

-- The next corner on the walking path to `goal`. Tracks sequential index `c.idx` and checks
-- `clear_line` so winding corridors never jump across a thin partition to another lane.
---@param pos Vector
---@param goal Vector
---@return Vector
local function waypoint(pos, goal)
	local t = now()
	local c = ensure_path(pos, goal, false)
	local points = c.points
	if not points or #points == 0 then return goal end
	local idx = math.max(1, math.min(#points, c.idx or 1))
	while idx < #points do
		local dp = (points[idx] - pos):Length2D()
		if dp < 38 or (dp < 85 and clear_line(pos, points[idx + 1])) then
			idx = idx + 1
		else
			break
		end
	end
	-- Advance sequentially only to corners we can walk to without crossing a wall
	local look_end = math.min(#points, idx + 8)
	local pick_idx = nil
	for i = idx, look_end do
		if clear_line(pos, points[i]) then
			pick_idx = i
		elseif pick_idx then
			break
		end
	end
	-- Off the cached lane (knockback / external dodge around a corner): rebuild, but never hammer A*
	-- when the previous lookup already failed (`points` empty).
	if not pick_idx and t - (c.built_at or 0) >= 0.45 then
		c = ensure_path(pos, goal, true)
		points = c.points
		if not points or #points == 0 then return goal end
		idx = 1
		while idx < #points do
			local dp = (points[idx] - pos):Length2D()
			if dp < 38 or (dp < 85 and clear_line(pos, points[idx + 1])) then
				idx = idx + 1
			else
				break
			end
		end
		for i = idx, math.min(#points, idx + 6) do
			if clear_line(pos, points[i]) then pick_idx = i elseif pick_idx then break end
		end
	end
	if pick_idx then
		c.idx = pick_idx
		return points[pick_idx]
	end
	c.idx = idx
	return points[idx]
end

-- Pick the cleanest open lateral detour point when direct/A* movement stalls at a cliff, chasm, tree, or fence
-- (scores rays at ±35°..±145° by clear walkable reach, open floor area at tip, and progress toward goal).
local function pick_skirt_detour(pos, goal, prefer_side)
	local base_a = math.atan(goal.y - pos.y, goal.x - pos.x)
	local side = prefer_side or 1
	local offsets = {0.65, 1.05, 1.48, 1.92, 2.35}
	local best_pt, best_sc = nil, -math.huge
	local z = pos.z
	local cells = run.wall_cells
	local t = now()
	for _, sgn in ipairs({side, -side}) do
		for _, off in ipairs(offsets) do
			local a = base_a + sgn * off
			local ca, sa = math.cos(a), math.sin(a)
			local reach = 0
			for dist_r = 64, 480, 48 do
				local tx, ty = pos.x + ca * dist_r, pos.y + sa * dist_r
				if not GridNav.IsTraversable(Vector(tx, ty, z))
					or (cells and wall_cell_blocked(cells, grid_key(cell_of(tx), cell_of(ty)), t)) then
					break
				end
				reach = dist_r
			end
			if reach >= 160 then
				local fx, fy = pos.x + ca * reach, pos.y + sa * reach
				-- Measure open floor around the ray tip (favors wide lanes around statues over cliff ledges)
				local open_tip = 0
				for k = 0, 7 do
					local ka = k * 0.78539816
					if GridNav.IsTraversable(Vector(fx + math.cos(ka) * 112, fy + math.sin(ka) * 112, z)) then
						open_tip = open_tip + 1
					end
				end
				-- Bonus if from the tip we can advance toward goal (turning the corner past the chasm/statue!)
				local fwd = 0
				local gdx, gdy = goal.x - fx, goal.y - fy
				local gd = math.max(1, math.sqrt(gdx * gdx + gdy * gdy))
				local gcx, gcy = gdx / gd, gdy / gd
				for fd = 64, 320, 64 do
					if GridNav.IsTraversable(Vector(fx + gcx * fd, fy + gcy * fd, z)) then
						fwd = fd
					else
						break
					end
				end
				local sc = reach * 1.15 + open_tip * 68 + fwd * 1.35 + (sgn == side and 45 or 0) - off * 55
				if sc > best_sc then
					best_sc = sc
					best_pt = Vector(fx, fy, z)
				end
			end
		end
	end
	return best_pt
end

-- Follows the path; on stall without mobs/dodge, stamps a 3-cell wall arc and re-routes via A*,
-- GridNav.BuildPath, or a tangential skirt around chasms/cliffs/props (instead of blindly clicking into the cliff!).
walk_to = function(goal, attack_move)
	local hero = Heroes.GetLocal()
	if not hero then return end
	local pos = Entity.GetAbsOrigin(hero)
	local t = now()

	-- Active tangential detour around a cliff/chasm/statue: abort early if reached or stalled
	local dt = run.walk_detour
	if dt then
		if t >= dt.until_t or (dt.goal - goal):Length2D() > 340 or (dt.pt - pos):Length2D() < 115 then
			run.walk_detour = nil
			run.path = nil
		else
			if t - dt.chk_t > 1.25 then
				local dm = math.sqrt((pos.x - dt.chk_x) ^ 2 + (pos.y - dt.chk_y) ^ 2)
				if dm < 38 and not NPC.IsStunned(hero) then
					run.walk_detour = nil
					run.detour_side = -(dt.side or 1)
					run.path = nil
				else
					dt.chk_x, dt.chk_y, dt.chk_t = pos.x, pos.y, t
				end
			end
			if run.walk_detour then
				move_to(dt.pt, attack_move)
				return
			end
		end
	end

	-- Active native-engine direct walk (for narrow slanted wooden bridges): monitor progress so we never camp in a cliff!
	local wd = run.walk_direct
	if wd and t < wd.until_t and (wd.goal - goal):Length2D() < 260 then
		if t - (wd.chk_t or t) > 1.45 then
			local dm = math.sqrt((pos.x - (wd.chk_x or pos.x)) ^ 2 + (pos.y - (wd.chk_y or pos.y)) ^ 2)
			if dm < 38 and not NPC.IsStunned(hero) then
				run.walk_direct = nil
				local dside = -(run.detour_side or 1)
				run.detour_side = dside
				local sk = pick_skirt_detour(pos, goal, dside)
				if sk then
					run.walk_detour = {goal = goal, pt = sk, side = dside, until_t = t + 3.2, chk_x = pos.x, chk_y = pos.y, chk_t = t}
					move_to(sk, attack_move)
					return
				end
			else
				wd.chk_x, wd.chk_y, wd.chk_t = pos.x, pos.y, t
			end
		end
		if run.walk_direct then
			move_to(goal, attack_move)
			return
		end
	else
		run.walk_direct = nil
	end

	local w = run.walk
	-- The snapshot only counts while walk_to keeps being asked for this goal: a hero that stood shooting
	-- or casting for a second and is then sent on has not "failed to move". The same goes for a root, a
	-- hex or a taunt (a stun was already excused). A false stall paints wall cells for 30-40 s.
	-- The gap allowed is 1.2 s: the fight's own steps toward the exit come between walk_to calls every
	-- 0.3-0.6 s, and with 0.45 the snapshot started over each time, so a hero pushing into a fence above
	-- the stairs never counted as stalled and never got the detour or the engine's route (2026-12-08).
	local resumed = w and t - (w.seen or w.t) > 1.2
	if w then w.seen = t end
	if not w or resumed or (w.goal - goal):Length2D() > 160 or t - w.t > 3.2 then
		w = {goal = goal, x = pos.x, y = pos.y, t = t, seen = t, stalls = 0}
		run.walk = w
	elseif t - w.t > 1.05 then
		local moved = math.sqrt((pos.x - w.x) ^ 2 + (pos.y - w.y) ^ 2)
		local holding = t < (shared.dodge_until or 0) + 1
		if moved < 46 and not holding and not hero_restricted(hero) and (goal - pos):Length2D() > 140 then
			w.stalls = (w.stalls or 0) + 1
			local ahead = w.next or goal
			local dx, dy = ahead.x - pos.x, ahead.y - pos.y
			local len = math.max(1, math.sqrt(dx * dx + dy * dy))
			local ux, uy = dx / len, dy / len
			local x, y = pos.x + ux * 78, pos.y + uy * 78
			local mobs_ahead = #fight.enemies(hero, Vector(x, y, pos.z), 230)
			local open_n = 0
			for _, s in ipairs(STEPS) do
				if GridNav.IsTraversable(Vector(pos.x + s[1] * GRID, pos.y + s[2] * GRID, pos.z)) then
					open_n = open_n + 1
				end
			end
			local ally_near = false
			local team = Entity.GetTeamNum(hero)
			for _, u in ipairs(NPCs.GetAll()) do
				if u ~= hero and Entity.IsAlive(u) and Entity.GetTeamNum(u) == team and NPC.IsHero(u)
					and (Entity.GetAbsOrigin(u) - Vector(x, y, pos.z)):Length2D() < 135 then
					ally_near = true
					break
				end
			end
			if mobs_ahead > 0 then
				-- narrow bridge/corridor blocked by mobs: clear the way instead of nudging into them
				attack_move = true
			elseif open_n <= 2 or ally_near then
				-- truly narrow 1-tile bridge or ally bodyblock: brief engine route with stall watch
				run.walk_direct = {goal = goal, until_t = t + 2.4, chk_x = pos.x, chk_y = pos.y, chk_t = t}
				run.path = nil
				log("walk: narrow bridge, brief engine route")
				w.x, w.y, w.t = pos.x, pos.y, t
				move_to(goal, attack_move)
				return
			elseif w.stalls == 1 and open_n >= 4 then
				-- Stamp a small arc across the blocked tree/fence/cliff edge so A* routes cleanly around it
				local ba = math.atan(uy, ux)
				learn_wall_cell(pos.x + ux * 68, pos.y + uy * 68, 40)
				learn_wall_cell(pos.x + ux * 108, pos.y + uy * 108, 40)
				learn_wall_cell(pos.x + math.cos(ba + 0.65) * 76, pos.y + math.sin(ba + 0.65) * 76, 32)
				learn_wall_cell(pos.x + math.cos(ba - 0.65) * 76, pos.y + math.sin(ba - 0.65) * 76, 32)
				run.path = nil
				log("walk blocked at", string.format("%.0f,%.0f", x, y), "- marking arc & rerouting")
			else
				-- Repeated stall (e.g. chasm/statue like image-28): try native BuildPath bend, else skirt laterally!
				learn_wall_cell(x, y, 40)
				run.path = nil
				local dside = (w.stalls % 2 == 0) and (run.detour_side or 1) or -(run.detour_side or 1)
				run.detour_side = dside
				local detour_pt = nil
				local bp = GridNav.BuildPath(pos, goal, false)
				if bp and #bp >= 2 then
					local ga = math.atan(goal.y - pos.y, goal.x - pos.x)
					for _, bpt in ipairs(bp) do
						local bd = (bpt - pos):Length2D()
						if bd >= 160 and bd <= 560 then
							local da = math.abs(math.atan(math.sin(math.atan(bpt.y - pos.y, bpt.x - pos.x) - ga),
								math.cos(math.atan(bpt.y - pos.y, bpt.x - pos.x) - ga)))
							if da > 0.42 then detour_pt = bpt break end
						end
					end
				end
				detour_pt = detour_pt or pick_skirt_detour(pos, goal, dside)
				if detour_pt then
					run.walk_detour = {goal = goal, pt = detour_pt, side = dside, until_t = t + 3.2, chk_x = pos.x, chk_y = pos.y, chk_t = t}
					log("walk: cliff/wall skirt ->", string.format("%.0f,%.0f", detour_pt.x, detour_pt.y))
					w.x, w.y, w.t = pos.x, pos.y, t
					move_to(detour_pt, attack_move)
					return
				end
				run.walk_direct = {goal = goal, until_t = t + 2.2, chk_x = pos.x, chk_y = pos.y, chk_t = t}
				w.x, w.y, w.t = pos.x, pos.y, t
				move_to(goal, attack_move)
				return
			end
		elseif moved >= 70 then
			w.stalls = 0
		end
		w.x, w.y, w.t = pos.x, pos.y, t
	end
	local step = waypoint(pos, goal)
	w.next = step
	move_to(step, attack_move)
end

-- Where the teammates walked: a point every 0.4 s when a teammate has moved 60, kept 120 s (the newest
-- always; a stage's walk to its door is often a minute old when the door opens). The open exit's marker can stand behind a wall the walkable grid doesn't know of (a house on
-- the town map): the hero was sent straight at it, stood against the wall for 2 s while the team went
-- round (test of 2026-12-09). Their way is a way.
function ext.track_allies(hero, t)
	if t < (ext.trail_next or 0) then return end
	ext.trail_next = t + 0.4
	ext.trails = ext.trails or {}
	local team = Entity.GetTeamNum(hero)
	for _, a in ipairs(Heroes.GetAll() or {}) do
		if a ~= hero and Entity.IsAlive(a) and Entity.GetTeamNum(a) == team and not NPC.IsIllusion(a) and not Entity.IsDormant(a) then
			local idx = Entity.GetIndex(a)
			local tr = ext.trails[idx] or {}
			-- (the clock gone back: a new match)
			if tr[#tr] and t < tr[#tr].t - 1 then tr = {} end
			ext.trails[idx] = tr
			local o = Entity.GetAbsOrigin(a)
			local last = tr[#tr]
			if not last or math.abs(o.x - last.x) + math.abs(o.y - last.y) > 60 then
				tr[#tr + 1] = {x = o.x, y = o.y, z = o.z, t = t}
			else
				last.t = t
			end
			while #tr > 1 and (t - tr[1].t > 120 or #tr > 240) do table.remove(tr, 1) end
		end
	end
end

-- The next point of a teammate's way to `goal`, followed in its order and never back (`mem` keeps which trail
-- and how far along). A trail counts when it came within 500 of the goal; it is taken up at its point nearest
-- the hero (within 1500) among points no nearer the goal than the hero less 100 - the nearest point by air is
-- often the one across the very wall. Its next point is the target until the hero is within 200 of it (or of
-- a later one). Points a teammate stood on are ones the engine can walk to. With no trail, a teammate standing
-- within 500 of the goal: walked to, the engine takes the hero round.
---@param mem table
function ext.trail_step(pos, goal, mem)
	local function d2(p, q) return math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) end
	local function reach_of(tr)
		local reach_i, reach_d = nil, 500
		for i, p in ipairs(tr) do
			local dg = d2(p, goal)
			if dg <= reach_d then reach_i, reach_d = i, dg end
		end
		return reach_i
	end
	local tr = mem.tr_key and ext.trails and ext.trails[mem.tr_key] or nil
	local reach_i = tr and reach_of(tr) or nil
	if not (tr and reach_i and mem.tr_idx and mem.tr_idx <= reach_i) then
		tr, reach_i = nil, nil
		local my_dg = d2(pos, goal)
		-- (and not ahead of the hero toward the goal, more than 150: that way is the one that is blocked - the
		-- nearest point by air was beyond the very wall, in the mock of the twenty-sixth test)
		local gx, gy = goal.x - pos.x, goal.y - pos.y
		local gl = math.max(1, math.sqrt(gx * gx + gy * gy))
		gx, gy = gx / gl, gy / gl
		local best_score
		for key, cand in pairs(ext.trails or {}) do
			local ri = reach_of(cand)
			if ri then
				local near_i, near_d = nil, 1500
				for i = 1, ri do
					local p = cand[i]
					local dp = d2(p, pos)
					if dp <= near_d and d2(p, goal) >= my_dg - 100 and (p.x - pos.x) * gx + (p.y - pos.y) * gy <= 150 then
						near_i, near_d = i, dp
					end
				end
				if near_i then
					local score = near_d + (ri - near_i) * 5
					if not best_score or score < best_score then
						best_score, tr, reach_i = score, cand, ri
						mem.tr_key, mem.tr_idx = key, near_i
					end
				end
			end
		end
	end
	if tr and reach_i then
		local i0 = mem.tr_idx
		for j = i0 + 1, reach_i do
			if d2(tr[j], pos) < 200 then i0 = j end
		end
		while i0 < reach_i and d2(tr[i0], pos) < 200 do i0 = i0 + 1 end
		mem.tr_idx = i0
		return Vector(tr[i0].x, tr[i0].y, tr[i0].z)
	end
	local hero = Heroes.GetLocal()
	local team = hero and Entity.GetTeamNum(hero)
	for _, a in ipairs(Heroes.GetAll() or {}) do
		if a ~= hero and Entity.IsAlive(a) and Entity.GetTeamNum(a) == team and not NPC.IsIllusion(a) and not Entity.IsDormant(a) then
			local o = Entity.GetAbsOrigin(a)
			if (o - goal):Length2D() <= 500 and (o - pos):Length2D() > 280 then return o end
		end
	end
	return nil
end

-- The walk to the open exit: once the hero hasn't got 60 closer to it for 1.2 s, the way the teammates went
-- (ext.trail_step) for 4 s at a time; with no such way, walk_to's own ways round.
function ext.exit_walk(hero, goal)
	local t, pos = now(), Entity.GetAbsOrigin(hero)
	local d = (goal - pos):Length2D()
	local ew = run.exit_walk
	if not ew or (ew.goal - goal):Length2D() > 300 or t - (ew.seen or t) > 2 then
		ew = {goal = goal, best = d, at = t}
		run.exit_walk = ew
	elseif d < ew.best - 60 then
		ew.best, ew.at = d, t
	end
	ew.seen = t
	if d > 200 and (t - ew.at >= 1.2 or t < (ew.trail_until or 0)) then
		local p = ext.trail_step(pos, goal, ew)
		if p then
			if t >= (ew.trail_until or 0) then
				ew.trail_until = t + 4
				log("exit: no way straight, the teammates' way", string.format("%.0f,%.0f", p.x, p.y))
			end
			set_task("backstage", "trail")
			move_to(p, false)
			return
		end
	end
	walk_to(goal, false)
end

-- The way out of the stage: the arrow once it shows, then the exit marker that isn't the door we came
-- in through, and when `allow_fallback` is true (gate already open, e.g. boss killed!), also checks
-- ready teammates, direction hints, and Logic_Airlock arches so we never miss a boss stage exit!
local function exit_spot(hero, allow_fallback)
	if run.arrow then return run.arrow end
	-- the marker doesn't move; look it up again every few seconds at most
	local cached = run.exit_cache
	local spot = nil
	if cached and now() < cached.until_t then
		spot = cached.pos
	else
		local safe = run.safe
		local pick = nearest_npc(hero, function(name, npc)
			if name ~= "npc_dota_building_airlock_indicator" or plates.is_old_npc(npc) then return false end
			return not safe or (Entity.GetAbsOrigin(npc) - safe):Length2D() > 1500
		end)
		if not pick and safe then
			local farthest, far_d = nil, 450
			for _, npc in ipairs(NPCs.GetAll()) do
				if Entity.IsAlive(npc) and NPC.GetUnitName(npc) == "npc_dota_building_airlock_indicator" and not plates.is_old_npc(npc) then
					local d = (Entity.GetAbsOrigin(npc) - safe):Length2D()
					if d > far_d then farthest, far_d = npc, d end
				end
			end
			pick = farthest
		end
		spot = pick and Entity.GetAbsOrigin(pick)
		-- the marker drops out of sight at times (dark stages, fog): keep the last sighting
		if spot then run.exit_last = spot else spot = run.exit_last end
		run.exit_cache = {pos = spot, until_t = now() + 2.5}
	end
	if spot or not allow_fallback then return spot end
	-- Gate is open (e.g. boss killed) and indicator NPC is absent/fogged: follow ready ally or Logic_Airlock!
	local _, rpeers = plates.ally_info(hero)
	if rpeers[1] then return rpeers[1].pos end
	local al = find_airlock(hero)
	if al and Entities.Contains(al) then
		local ao = Entity.GetAbsOrigin(al)
		if ao and (not run.safe or (ao - run.safe):Length2D() > 500) then
			return ao
		end
	end
	return nil
end

-- Active server direction hint (used on gauntlet / corridor / objective stages when arrow isn't up).
local function hint_spot(hero)
	if not run.hints then return nil end
	local pos = Entity.GetAbsOrigin(hero)
	local best, best_d
	for _, h in pairs(run.hints) do
		local p = h.pos
		if h.entindex and h.entindex > 0 then
			local e = Entity.Get(h.entindex)
			if e and Entity.IsEntity(e) and Entity.IsAlive(e) then p = Entity.GetAbsOrigin(e) end
		end
		if p and (math.abs(p.x) > 1 or math.abs(p.y) > 1) then
			local d = (p - pos):Length2D()
			if d > 180 and (not best_d or d < best_d) then best, best_d = p, d end
		end
	end
	return best
end

-- Where to wait for the exit to open: a few steps out of the door's pocket on the SAME side of any
-- corridor wall, so the flood can't pin us against the wall or across a partition.
---@param exit Vector
---@return Vector
local function hold_spot(exit)
	local over = run.hold_override
	if over and now() < over.until_t then return over.pos end
	local cached = run.hold
	if cached and (cached.exit - exit):Length2D() < 50 then return cached.pos end
	local from = run.safe or exit
	local dx, dy = from.x - exit.x, from.y - exit.y
	local len = math.sqrt(dx * dx + dy * dy)
	local spot = exit
	if len > 1 then
		for _, d in ipairs({450, 300, 150}) do
			local p = Vector(exit.x + dx / len * d, exit.y + dy / len * d, exit.z)
			if GridNav.IsTraversable(p) and clear_line(exit, p) then spot = p break end
		end
	end
	run.hold = {exit = exit, pos = spot}
	return spot
end

-- The plates: four buttons in an arc 150-450 from the airlock, on the room side of it (props
-- behind it are the door). Plain props, so they're told apart by where they sit. The room side
-- is the way to the room's NPC, snapped to the map axis.
local function plate_spots(hero, airlock)
	local _, ready, team_c = plates.ally_info(hero)
	local c = airlock and Entity.GetAbsOrigin(airlock) or nil
	-- the clusters to leave out: the entrance arch in the backstage, outside it (before the exit opens) the
	-- plates by where the stage began (from the v2.4.2 script by another author)
	local avoid_p = run.in_airlock and run.airlock_entry or ((not backstage_open()) and run.stage_start_pos or nil)
	local avoid_r = run.in_airlock and 560 or 680
	-- If an ally is already standing on a plate far from this airlock, locate their real button cluster
	if ready[1] and (not c or (ready[1].pos - c):Length2D() > 550) then
		local cl = plates.find_cluster(hero, ready[1].pos, 4200, avoid_p, avoid_r)
		if #cl >= 2 then return cl end
	end
	if not c then
		return plates.find_cluster(hero, run.arrow or team_c, 4800, avoid_p, avoid_r)
	end
	local anchor = (ready[1] and ready[1].pos) or team_c or Entity.GetAbsOrigin(hero)
	local npc = nearest_npc(hero, function(name, n)
		return (name:find(NPC_PREFIX, 1, true) == 1 or name == SHOPKEEPER) and not plates.is_old_npc(n)
	end, 4200)
	if npc and not ready[1] and run.in_airlock then anchor = Entity.GetAbsOrigin(npc) end
	local rx, ry = anchor.x - c.x, anchor.y - c.y
	if math.abs(rx) >= math.abs(ry) then rx, ry = rx > 0 and 1 or -1, 0 else rx, ry = 0, ry > 0 and 1 or -1 end
	local front, both = {}, {}
	local entry = run.in_airlock and run.airlock_entry or nil
	local all_props = plates.get_scene_lists()
	for _, e in ipairs(all_props) do
		if Entities.Contains(e) then
			local o = Entity.GetAbsOrigin(e)
			local d_entry = entry and (o - entry):Length2D() or 9999
			if d_entry >= 260 then
				local dx, dy = o.x - c.x, o.y - c.y
				local d = math.sqrt(dx * dx + dy * dy)
				if d_entry >= 320 and d > 95 and d < 580 and dx * rx + dy * ry > 5 and GridNav.IsTraversable(o) then
					front[#front + 1] = o
				end
				if d > 85 and d < 760 and GridNav.IsTraversable(o) then both[#both + 1] = o end
			end
		end
	end
	if #front >= 2 then return front end
	-- Hero may be behind the arch (e.g. inside old corridor): keep paired/clustered props on either side
	local paired = {}
	for i, a in ipairs(both) do
		for j, b in ipairs(both) do
			if i ~= j and math.abs(a.z - b.z) < 40 then
				local pd = (a - b):Length2D()
				if pd >= 85 and pd <= 340 then paired[#paired + 1] = a break end
			end
		end
	end
	if #paired >= 2 then return paired end
	if #front > 0 then return front end
	-- Last resort: free-standing 2x2 / 4-pad cluster near allies or arrow (away from entrance arch / stage start)
	local cl = plates.find_cluster(hero, run.arrow or team_c or c, 4800, avoid_p, avoid_r)
	if #cl >= 2 then return cl end
	return both
end

local function stand_on_plate(hero, max_anchor, max_radius)
	local t = now()
	local pos = Entity.GetAbsOrigin(hero)
	local peers, ready, team_c = plates.ally_info(hero)
	local entry = run.in_airlock and run.airlock_entry or nil
	local my_idx = Entity.GetIndex(hero)
	local function in_bounds(pt)
		if not pt then return false end
		if max_anchor and max_radius then
			return (pt - max_anchor):Length2D() <= max_radius
		end
		return true
	end
	-- Reset calm backstage wait if a teammate steps onto a pressure plate
	if #ready ~= (run.plate_ready_cnt or 0) then
		run.plate_ready_cnt = #ready
		if #ready > 0 then
			run.plate_settled = nil
			run.plate_recheck = nil
		end
	end
	-- Discard cached plate_spot if it falls outside caller's max_radius (prevents exit <-> distant plate oscillation!)
	if run.plate_spot and not in_bounds(run.plate_spot) then
		run.plate_spot, run.plate_arrived = nil, nil
	end

	-- Track when teammates stop near a spot so we know who stepped onto a plate first
	run.plate_peer_t = run.plate_peer_t or {}
	local active_peer_ids = {}
	for _, pe in ipairs(peers) do
		local pid = Entity.GetIndex(pe.unit)
		active_peer_ids[pid] = true
		local rec = run.plate_peer_t[pid]
		if not rec or (pe.pos - rec.pos):Length2D() > 38 then
			run.plate_peer_t[pid] = {pos = pe.pos, since = t}
		end
	end
	for pid in pairs(run.plate_peer_t) do
		if not active_peer_ids[pid] then run.plate_peer_t[pid] = nil end
	end

	-- Prune expired temporary avoid list (plates we intentionally stepped off because a teammate shares them)
	if run.plate_avoid then
		local kept = {}
		for _, av in ipairs(run.plate_avoid) do
			if t < av.until_t then kept[#kept + 1] = av end
		end
		run.plate_avoid = kept
	end
	local function is_avoided(pt)
		for _, av in ipairs(run.plate_avoid or {}) do
			if (av.pos - pt):Length2D() < 86 then return true end
		end
		return false
	end
	-- Pressure pads sit ~110-180u apart in narrow corridors, each pad radius is ~55-65u.
	-- Keep occupation radius tight (82u) so a teammate on a NEIGHBORING pad never makes a free pad look busy!
	local function plate_occupied(pt, rad)
		local r = rad or 82
		for _, pe in ipairs(peers) do
			if (pe.pos - pt):Length2D() < r and math.abs(pe.pos.z - pt.z) <= 65 then
				return true, pe
			end
		end
		return false, nil
	end
	local function ally_heading_to(pt)
		local my_d = (pt - pos):Length2D()
		for _, pe in ipairs(peers) do
			if NPC.IsRunning(pe.unit) then
				local pd = (pt - pe.pos):Length2D()
				if pd < my_d - 110 and pd < 280 then
					local fwd = Entity.GetRotation(pe.unit):GetForward()
					local dx, dy = (pt.x - pe.pos.x) / math.max(pd, 1), (pt.y - pe.pos.y) / math.max(pd, 1)
					if dx * fwd.x + dy * fwd.y > 0.86 then return true end
				end
			end
		end
		return false
	end

	-- If already standing on a plate: FIRST verify it is NOT a stale plate from the PREVIOUS backstage room
	-- (e.g. Round 3-3 opens while we still stand physically on the old airlock button -> PLATE stays on,
	--  yet HUD shows StandOnPressurePlate == false and teammates ran ahead to the new 2x2 plates!).
	local has_plate_mod = NPC.HasModifier(hero, PLATE)
	-- (and outside the airlock in a stage that asks for no plate at all: the final boss's stage begins with an
	-- empty list, and the hero stood 12.5 s on the airlock's plate it still had the mark of, while the team
	-- waited at the arena's start buttons - test of 2026-12-09, "he still doesn't go out to the boss")
	-- (not in a sideshow: its start buttons put the same mark on, with nothing listed)
	local plate_listed = run.objectives ~= nil and run.objectives.StandOnPressurePlate ~= nil
	local unasked = not run.in_airlock and not plate_listed and not (run.encounter or ""):find("^bonus_")
	if has_plate_mod and (wants("StandOnPressurePlate") or unasked) then
		run.plate_unmet_since = run.plate_unmet_since or t
		local unmet_s = t - run.plate_unmet_since
		local far_ready_ally, far_allies = false, 0
		for _, pe in ipairs(peers) do
			local pd = (pe.pos - pos):Length2D()
			if pd > 420 and NPC.HasModifier(pe.unit, PLATE) then far_ready_ally = true end
			if pd > 500 then far_allies = far_allies + 1 end
		end
		-- (outside the backstage before the exit opens: 520 / 560 around a retired airlock and where the stage
		-- began, were 320 / 360; from the v2.4.2 script by another author)
		local entry_wide = not run.in_airlock and not backstage_open()
		local on_old_spot = plates.is_old_point(pos, entry_wide and 520 or 320)
			or ((not run.in_airlock) and run.stage_start_pos ~= nil and (pos - run.stage_start_pos):Length2D() < (entry_wide and 560 or 360))
			or (run.in_airlock and entry ~= nil and (pos - entry):Length2D() < 260)
		local stale_plate = false
		if not run.in_airlock then
			-- The v2.4 script called the plate stale as soon as the objective had stayed incomplete for
			-- 1.25 s, or a teammate stood ready 420 away, or two teammates were 500 away. But the objective
			-- stays incomplete until ALL four stand on plates: the hero stepped off the right plate again
			-- and again while it waited for the others (our smoke test caught it). What tells an old plate
			-- for certain is its mark: put on before this stage began (Modifier.GetCreationTime against the
			-- game time the encounter started at), or standing in the old cluster.
			local mark = NPC.GetModifier(hero, PLATE)
			local ok_made, made = pcall(Modifier.GetCreationTime, mark)
			local dated = ok_made and type(made) == "number" and run.encounter_gt ~= nil
			local before_stage = dated and made < run.encounter_gt - 1.5
			local in_zone = run.plate_stale_zone ~= nil and t < run.plate_stale_zone.until_t
				and (run.plate_stale_zone.pos - pos):Length2D() < 380
			if on_old_spot or in_zone or before_stage
				-- (no date to go by: the old signs, and only after 4 s)
				or (not dated and unmet_s >= 4.0 and (far_ready_ally or far_allies >= 2)) then
				stale_plate = true
			end
		else
			if unmet_s >= 2.2 and (far_ready_ally or on_old_spot) then
				stale_plate = true
			end
		end
		if stale_plate then
			run.plate_avoid = run.plate_avoid or {}
			if not is_avoided(pos) then
				run.plate_avoid[#run.plate_avoid + 1] = {pos = Vector(pos.x, pos.y, pos.z), until_t = t + 14.0}
			end
			-- Eight plates in sight at a stage's start: the four of the airlock we came out of and the four
			-- that start the stage. With only the one under us struck off, the nearest "free" plate is the
			-- old one next to it. The whole old cluster (380 around where we stood) is out for 30 s.
			-- (Third test, 2026-12-09: on the build before this the hero stood "ready" on the old plate for 9 s
			-- of the 15 the stage gives.)
			if not run.in_airlock and not (run.plate_stale_zone and t < run.plate_stale_zone.until_t
				and (run.plate_stale_zone.pos - pos):Length2D() < 380) then
				run.plate_stale_zone = {pos = Vector(pos.x, pos.y, pos.z), until_t = t + 30.0}
			end
			run.plate_spot, run.plate_arrived, run.plate_overlap_since, run.plate_entered_at = nil, nil, nil, nil
			run.plate_settled, run.plate_recheck, run.plate_unmet_since = nil, nil, nil
			run.plate_direct_until = nil
			if not run.stale_plate_log_at or t - run.stale_plate_log_at > 2.5 then
				run.stale_plate_log_at = t
				log("plate: ignoring stale PLATE (objective still incomplete)", string.format("old=%s far_r=%s far=%d", tostring(on_old_spot), tostring(far_ready_ally), far_allies))
			end
			has_plate_mod = false
		end
	else
		run.plate_unmet_since = nil
	end

	-- Verify NO other stationary ready hero is sharing THIS EXACT SAME plate!
	-- Tight 76u radius + require ally is NOT just running past us and also has PLATE modifier.
	if has_plate_mod then
		run.plate_entered_at = run.plate_entered_at or t
		local sharer, sharer_d = nil, 76
		for _, pe in ipairs(peers) do
			if not NPC.IsRunning(pe.unit) and NPC.HasModifier(pe.unit, PLATE) then
				local pd = (pe.pos - pos):Length2D()
				if pd < sharer_d and math.abs(pe.pos.z - pos.z) <= 65 then
					sharer, sharer_d = pe, pd
				end
			end
		end
		if sharer then
			run.plate_overlap_since = run.plate_overlap_since or t
			local overlap_age = t - run.plate_overlap_since
			local sid = Entity.GetIndex(sharer.unit)
			local s_since = (run.plate_peer_t[sid] and run.plate_peer_t[sid].since) or t
			local i_arrived_later = run.plate_entered_at > s_since + 0.45
			local tie_lose = math.abs(run.plate_entered_at - s_since) <= 0.45 and my_idx > sid
			-- Yield only after we actually overlap the same button; leave enough margin so bots never dance off solo pads
			local should_yield = (i_arrived_later and overlap_age >= 0.65)
				or (tie_lose and overlap_age >= 1.15)
				or (overlap_age >= 2.60)
			if should_yield then
				run.plate_avoid = run.plate_avoid or {}
				run.plate_avoid[#run.plate_avoid + 1] = {pos = Vector(pos.x, pos.y, pos.z), until_t = t + 7.5}
				run.plate_spot, run.plate_arrived, run.plate_overlap_since, run.plate_entered_at = nil, nil, nil, nil
				run.plate_direct_until = t + 3.5
				log("plate: yielding shared button to ally", string.format("d=%.0f overlap=%.1fs", sharer_d, overlap_age))
			else
				run.plate_since = t
				set_task("plate")
				return true
			end
		else
			run.plate_overlap_since = nil
			run.plate_since = t
			run.plate_direct_until = nil
			set_task("plate")
			return true
		end
	else
		run.plate_entered_at = nil
		run.plate_overlap_since = nil
	end

	-- Immediately retarget if a stationary/ready teammate actually occupies the exact button we are walking to
	-- (use short lock hysteresis so two moving bots never oscillate back and forth mid-walk!)
	if run.plate_spot then
		local occ, pe = plate_occupied(run.plate_spot, 74)
		local hard_taken = occ and pe and (NPC.HasModifier(pe.unit, PLATE) or not NPC.IsRunning(pe.unit))
		local soft_bad = is_avoided(run.plate_spot) and t >= (run.plate_lock_until or 0)
		if hard_taken or soft_bad then
			local cur_d = (run.plate_spot - pos):Length2D()
			if cur_d > 50 or not NPC.HasModifier(hero, PLATE) then
				run.plate_spot, run.plate_arrived, run.plate_lock_until = nil, nil, nil
			end
		end
	end
	-- Immediately retarget if a teammate already activated a plate far from our current target spot
	if run.plate_spot and ready[1] and (ready[1].pos - run.plate_spot):Length2D() > 580 then
		-- Make sure at least no ready ally is near our current spot (wide 4-corner buttons can be >580u apart)
		local any_near = false
		for _, rp in ipairs(ready) do
			if (rp.pos - run.plate_spot):Length2D() <= 950 then any_near = true break end
		end
		if not any_near then
			run.airlock, run.plate_spot, run.plate_arrived, run.plate_try = nil, nil, nil, 0
		end
	end
	-- Also drop stale entrance-side spot if >= 2 grouped allies are far away deeper in the room
	if run.plate_spot and team_c and (team_c - run.plate_spot):Length2D() > 750
		and ((not run.in_airlock and (run.plate_try or 0) >= 2)
			or (entry and (team_c - entry):Length2D() > (run.plate_spot - entry):Length2D() + 400)) then
		run.airlock, run.plate_spot, run.plate_arrived, run.plate_try = nil, nil, nil, 0
	end
	-- Inside backstage, never stay glued to a spot right beside the closed entrance curtain
	if entry and run.plate_spot and (run.plate_spot - entry):Length2D() < 460
		and not (ready[1] and (ready[1].pos - entry):Length2D() < 560) then
		if run.airlock and Entities.Contains(run.airlock) and plates.is_entry_airlock(run.airlock) then
			run.bad_airlocks = run.bad_airlocks or {}
			run.bad_airlocks[Entity.GetIndex(run.airlock)] = true
		end
		run.airlock, run.plate_spot, run.plate_arrived, run.path = nil, nil, nil, nil
	end
	local airlock = find_airlock(hero)
	if airlock and not in_bounds(Entity.GetAbsOrigin(airlock)) then airlock = nil end
	-- Outside the backstage before the exit opens (a 4-button start in the stage before the boss): never the
	-- airlock we came out of, by where the stage began (from the v2.4.2 script by another author)
	if airlock and not run.in_airlock and not backstage_open() and run.stage_start_pos
		and (Entity.GetAbsOrigin(airlock) - run.stage_start_pos):Length2D() < 1100 then
		airlock = nil
	end
	-- Calm idle while waiting in backstage after checking candidate plates (wake up immediately if any ally gets ready!)
	if run.plate_settled and run.in_airlock and not max_anchor then
		if #ready > 0 or t >= (run.plate_recheck or 0) then
			run.plate_settled, run.plate_recheck = nil, nil
		else
			set_task("wait", "backstage")
			return true
		end
	end
	-- Only count as "arrived" when standing right ON the pad center (< 48u), so we never stop outside
	-- the ~55u button hitbox and falsely blacklist a real button!
	if run.plate_spot and (run.plate_spot - pos):Length2D() < 48 then
		run.plate_arrived = run.plate_arrived or t
	end
	local done_here = run.plate_arrived and t - run.plate_arrived > 1.75
	if not run.plate_spot or done_here or t - run.plate_since > 11.5 then
		if done_here and run.plate_spot then
			run.plate_avoid = run.plate_avoid or {}
			run.plate_avoid[#run.plate_avoid + 1] = {pos = Vector(run.plate_spot.x, run.plate_spot.y, run.plate_spot.z), until_t = t + 11.0}
		end
		run.plate_arrived = nil
		run.plate_spot = nil
		run.plate_lock_until = nil
		local spots = {}
		-- After 3+ failed attempts around this airlock, retire it and search deeper ahead (respecting max_radius!)
		if (run.plate_try or 0) >= 3 and not max_anchor then
			local avoid = entry or (airlock and Entity.GetAbsOrigin(airlock)) or pos
			if airlock and Entities.Contains(airlock) and entry
				and (Entity.GetAbsOrigin(airlock) - entry):Length2D() < 700 then
				run.bad_airlocks = run.bad_airlocks or {}
				run.bad_airlocks[Entity.GetIndex(airlock)] = true
			end
			run.airlock = nil
			spots = plates.find_cluster(hero, (ready[1] and ready[1].pos) or team_c or run.arrow, 4800, avoid, 620)
			if #spots == 0 then
				spots = plates.find_cluster(hero, (ready[1] and ready[1].pos) or team_c or run.arrow, 4800)
			end
		end
		if #spots == 0 then
			spots = plate_spots(hero, airlock)
		end
		-- Enforce max_anchor/max_radius, same Z-plane, skip retired previous-room pads behind fences, and verify walkable path
		local bounded, fallback_bounded = {}, {}
		local stale_zone = (not run.in_airlock) and run.plate_stale_zone or nil
		if stale_zone and t >= stale_zone.until_t then
			stale_zone, run.plate_stale_zone = nil, nil
		end
		-- Outside the backstage before the exit opens: the entrance's plates (560 around a retired airlock and
		-- where the stage began) are out, and the room's pads may be up to 3800 off while nothing is fighting
		-- us or the task says to stand on them (was 1600; from the v2.4.2 script by another author)
		local entry_wide = not run.in_airlock and not backstage_open()
		local skip_entry_r = entry_wide and 560 or 220
		local max_out = (wants("StandOnPressurePlate") or #fight.enemies(hero, pos, 2000) == 0) and 3800 or 1600
		for _, sp in ipairs(spots) do
			local near_start = entry_wide and run.stage_start_pos ~= nil and (sp - run.stage_start_pos):Length2D() < 560
			if in_bounds(sp) and math.abs((sp.z or pos.z) - pos.z) <= 180 and not plates.is_old_point(sp, skip_entry_r)
				and not near_start and not (stale_zone and (sp - stale_zone.pos):Length2D() < 380) then
				local sd = (sp - pos):Length2D()
				local far_outside = (not run.in_airlock) and (not ready[1]) and sd > max_out
				if not far_outside then
					local pok, plen = true, sd
					if sd > 140 then
						pok, plen = plates.near_path_ok(pos, sp, 95)
					end
					if pok and plen <= sd * 2.8 + 750 then
						bounded[#bounded + 1] = sp
					elseif pok then
						fallback_bounded[#fallback_bounded + 1] = sp
					end
				end
			end
		end
		spots = #bounded > 0 and bounded or fallback_bounded
		-- After scanning every local plate (>= max(6, #spots + 2) tries) with no ready ally, take a brief 4.5s breather instead of spinning!
		if run.in_airlock and not max_anchor and #ready == 0 and #spots > 0 and (run.plate_try or 0) >= math.max(6, #spots + 2) then
			run.plate_settled = true
			run.plate_recheck = t + 4.5
			run.plate_try = 0
			run.plate_spot = nil
			set_task("wait", "backstage")
			return true
		end
		-- Filter out plates actually occupied by a teammate (tight 82u radius so adjacent pads stay selectable!)
		local free_spots, backup_free = {}, {}
		for _, sp in ipairs(spots) do
			if not plate_occupied(sp, 82) then
				if not is_avoided(sp) and not ally_heading_to(sp) then
					free_spots[#free_spots + 1] = sp
				elseif not is_avoided(sp) then
					backup_free[#backup_free + 1] = sp
				end
			end
		end
		if #free_spots == 0 then free_spots = backup_free end
		-- If every known spot was temporarily avoided/occupied, retry any physically unoccupied spot (ignore avoid list)
		if #free_spots == 0 then
			for _, sp in ipairs(spots) do
				if not plate_occupied(sp, 72) then
					free_spots[#free_spots + 1] = sp
				end
			end
		end
		-- Also append 4th-corner rectangle extrapolation if 3 allies are already ready on 3 corners!
		if #free_spots == 0 and #ready >= 3 then
			for i = 1, #ready do
				for j = i + 1, #ready do
					for k = j + 1, #ready do
						local pts = {ready[i].pos, ready[j].pos, ready[k].pos}
						for ci = 1, 3 do
							local c = pts[ci]
							local a = pts[ci % 3 + 1]
							local b = pts[(ci + 1) % 3 + 1]
							local ax, ay = a.x - c.x, a.y - c.y
							local bx, by = b.x - c.x, b.y - c.y
							local la, lb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by)
							if la >= 90 and la <= 1900 and lb >= 90 and lb <= 1900 then
								if math.abs((ax * bx + ay * by) / (la * lb)) <= 0.30 then
									local f = Vector(a.x + b.x - c.x, a.y + b.y - c.y, (a.z + b.z + c.z) / 3)
									if not plate_occupied(f, 80) and GridNav.IsTraversable(f) then
										free_spots[#free_spots + 1] = f
									end
								end
							end
						end
					end
				end
			end
		end
		-- Row extrapolation when 2+ allies sit in a line of buttons
		if #free_spots == 0 and #ready >= 2 then
			for i = 1, #ready do
				for j = i + 1, #ready do
					local dx, dy = ready[j].pos.x - ready[i].pos.x, ready[j].pos.y - ready[i].pos.y
					local sd = math.sqrt(dx * dx + dy * dy)
					if sd >= 95 and sd <= 520 then
						for _, cand in ipairs({
							Vector(ready[i].pos.x - dx, ready[i].pos.y - dy, ready[i].pos.z),
							Vector(ready[j].pos.x + dx, ready[j].pos.y + dy, ready[j].pos.z),
							Vector((ready[i].pos.x + ready[j].pos.x) * 0.5, (ready[i].pos.y + ready[j].pos.y) * 0.5, ready[i].pos.z),
						}) do
							if not plate_occupied(cand, 80) and GridNav.IsTraversable(cand) then
								free_spots[#free_spots + 1] = cand
							end
						end
					end
				end
			end
		end

		if #free_spots > 0 then
			-- Pick the closest truly un-avoided, unoccupied pad deterministically (never flip-flop via modulo over
			-- a live-changing distance sort, which previously caused A <-> B back-and-forth oscillation!).
			-- When multiple bots exist and no tries failed yet, break close ties by stable spatial order + hero index.
			-- At a stage's start the plates that count are the ones by the teammates already standing ready
			-- away from the old cluster: those go first, the distance from us only decides between them.
			local lead = {}
			if not run.in_airlock then
				for _, rp in ipairs(ready) do
					if not (run.plate_stale_zone and (rp.pos - run.plate_stale_zone.pos):Length2D() < 380) then
						lead[#lead + 1] = rp.pos
					end
				end
			end
			local function by_ready(sp)
				local best = 0
				for i, lp in ipairs(lead) do
					local d = (sp - lp):Length2D()
					if i == 1 or d < best then best = d end
				end
				return best
			end
			table.sort(free_spots, function(a, b)
				if #lead > 0 then
					local ra, rb = by_ready(a), by_ready(b)
					if math.abs(ra - rb) > 200 then return ra < rb end
				end
				local da, db = (a - pos):Length2D(), (b - pos):Length2D()
				if math.abs(da - db) > 90 then return da < db end
				if math.abs(a.x - b.x) > 25 then return a.x < b.x end
				return a.y < b.y
			end)
			if (run.plate_try or 0) == 0 and #free_spots >= 2 then
				local near_tie = ((free_spots[2] - pos):Length2D() - (free_spots[1] - pos):Length2D()) < 140
				run.plate_spot = near_tie and free_spots[(my_idx % math.min(#free_spots, 2)) + 1] or free_spots[1]
			else
				run.plate_spot = free_spots[1]
			end
			run.plate_lock_until = t + 2.2
		elseif ready[1] and in_bounds(ready[1].pos) then
			-- Ring search around ready ally, strictly skipping any angle occupied by an ally
			local rp = ready[1].pos
			local chosen
			for step_r = 1, 2 do
				local rad = step_r == 1 and 185 or 270
				for k = 0, 7 do
					local ang = math.rad(45 * ((run.plate_try + k) % 8))
					local cand = Vector(rp.x + math.cos(ang) * rad, rp.y + math.sin(ang) * rad, rp.z)
					if in_bounds(cand) and not plate_occupied(cand, 80) and not is_avoided(cand) and GridNav.IsTraversable(cand) then
						chosen = cand
						break
					end
				end
				if chosen then break end
			end
			if chosen then run.plate_spot = chosen end
		elseif team_c and in_bounds(team_c) and (team_c - pos):Length2D() > 300
			and not plates.is_old_point(team_c, skip_entry_r)
			and not (entry_wide and run.stage_start_pos ~= nil and (team_c - run.stage_start_pos):Length2D() < 560)
			and (not entry or (team_c - entry):Length2D() > (pos - entry):Length2D() + 120) then
			run.plate_spot = team_c
		elseif airlock and (run.plate_try or 0) < 4 then
			local c = Entity.GetAbsOrigin(airlock)
			for k = 0, 7 do
				local angle = math.rad(45 * ((run.plate_try + k) % 8) + 22.5 * math.floor(run.plate_try / 8))
				local cand = Vector(c.x + math.cos(angle) * 195, c.y + math.sin(angle) * 195, c.z)
				if in_bounds(cand) and not plate_occupied(cand, 118) and not is_avoided(cand) and GridNav.IsTraversable(cand) then
					run.plate_spot = cand
					break
				end
			end
		elseif airlock and run.in_airlock and not max_anchor then
			-- Already checked 4 angles around airlock without PLATE triggering: brief calm wait before rechecking
			run.plate_settled = true
			run.plate_recheck = t + 4.5
			run.plate_try = 0
			set_task("wait", "backstage")
			return true
		elseif run.in_airlock and not max_anchor then
			-- Exit airlock/plates haven't streamed in yet (e.g. long Z/U corridor):
			-- follow a deeper reachable ally or advance toward a reachable new room NPC (never walk to the decorative shrine).
			local dest = nil
			if entry then
				local best_pd = math.max(460, (pos - entry):Length2D() + 180)
				for _, pe in ipairs(peers) do
					local pd = (pe.pos - entry):Length2D()
					if pd > best_pd and not plates.is_old_point(pe.pos, 260) and plates.path_ok(pos, pe.pos) then
						dest, best_pd = pe.pos, pd
					end
				end
			end
			if not dest then
				local npc = nearest_npc(hero, function(name, n)
					if plates.is_old_npc(n) or plates.is_bad_npc(n) then return false end
					local is_room = name:find(NPC_PREFIX, 1, true) == 1 or name == SHOPKEEPER
						or name:find("door_prize", 1, true) or name == "npc_dota_dark_carnival_elite_chest"
					if not is_room then return false end
					local no = Entity.GetAbsOrigin(n)
					if entry and (no - entry):Length2D() <= 380 then return false end
					if plates.point_visible(no) == false then return false end
					return plates.path_ok(pos, no)
				end, 4800)
				if npc and (Entity.GetAbsOrigin(npc) - pos):Length2D() > 260 then
					dest = Entity.GetAbsOrigin(npc)
				end
			end
			if dest then
				run.plate_spot = dest
				log("plate: advancing into backstage", string.format("%.0f,%.0f", dest.x, dest.y))
			else
				return false
			end
		else
			return false
		end
		if not run.plate_spot then return false end
		run.plate_try = run.plate_try + 1
		run.plate_since = t
	end
	if not run.plate_spot then return false end
	local pd_spot = (run.plate_spot - pos):Length2D()
	if pd_spot <= 26 then
		-- Standing squarely on the exact center of the pad: do NOT spam move orders / jitter in place!
		set_task("plate", "wait")
		return true
	end
	set_task("plate_go")
	if pd_spot <= 135 then
		-- Final approach: walk straight onto the exact button center instead of stopping early at GridNav cell edge!
		move_to(run.plate_spot, false)
		return true
	end
	-- Fence-ban ONLY for far unreachable backstage plate targets (>320u, stalled >=4.8s after >=5.8s)
	-- so normal navigation around allies/corners near real buttons never false-triggers.
	if run.in_airlock and pd_spot > 320 and t - (run.plate_since or t) > 5.8 and stalled(pos, run.plate_spot, 4.8) then
		local ux, uy = (run.plate_spot.x - pos.x) / math.max(pd_spot, 1), (run.plate_spot.y - pos.y) / math.max(pd_spot, 1)
		learn_wall_cell(pos.x + ux * 85, pos.y + uy * 85, 35)
		learn_wall_cell(pos.x + ux * 145, pos.y + uy * 145, 35)
		run.plate_avoid = run.plate_avoid or {}
		run.plate_avoid[#run.plate_avoid + 1] = {pos = Vector(run.plate_spot.x, run.plate_spot.y, run.plate_spot.z), until_t = t + 16}
		if run.airlock and Entities.Contains(run.airlock) and (Entity.GetAbsOrigin(run.airlock) - run.plate_spot):Length2D() < 550 then
			run.bad_airlocks = run.bad_airlocks or {}
			run.bad_airlocks[Entity.GetIndex(run.airlock)] = true
			run.airlock = nil
		end
		log("plate: banned unreachable plate behind fence", string.format("d=%.0f", pd_spot))
		run.plate_spot, run.plate_arrived, run.plate_direct_until, run.path, run.progress = nil, nil, nil, nil, nil
		return false
	end
	-- If custom grid path stalls against an arch/rock/tree, hand off to engine pathing for 6 s
	if t < (run.plate_direct_until or 0) then
		move_to(run.plate_spot, false)
	elseif stalled(pos, run.plate_spot, 3.2) then
		run.plate_direct_until = t + 6
		run.progress = nil
		log("plate: own path stalled, letting engine walk around obstacle")
		move_to(run.plate_spot, false)
	else
		walk_to(run.plate_spot)
	end
	return true
end
--#endregion

scope.clear_line = clear_line
scope.walk_to = walk_to
scope.exit_spot = exit_spot
scope.learn_wall_cell = learn_wall_cell
scope.waypoint = waypoint
scope.stand_on_plate = stand_on_plate
scope.hint_spot = hint_spot
scope.path_length = path_length
scope.hold_spot = hold_spot
end
