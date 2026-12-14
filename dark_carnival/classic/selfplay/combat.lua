return function(scope)
local fight, shared, ui, log = scope.fight, scope.shared, scope.ui, scope.log
local now, wants, TAG, set_task = scope.now, scope.wants, scope.TAG, scope.set_task
local clear_line, move_to, walk_to, run = scope.clear_line, scope.move_to, scope.walk_to, scope.run
local exit_spot, ext, hero_restricted, learn_wall_cell = scope.exit_spot, scope.ext, scope.hero_restricted, scope.learn_wall_cell
local integration, phase_left, order, ORDER = scope.integration, scope.phase_left, scope.order, scope.ORDER
local plates, stalled, HERO_PLAN, hero_key = scope.plates, scope.stalled, scope.HERO_PLAN, scope.hero_key
local hero_and_player, ISSUER = scope.hero_and_player, scope.ISSUER

--#region Fight
local function allowed_item(name, spec)
	spec = spec or fight.ITEMS[name]
	return spec ~= nil and not spec.dodge
end

local fight_step, sustain

-- How much the hero can stand in at once (in enemy weight: creep 1, boss 3, hero 4). Grows with
-- level, shrinks as health drops: ~3 creeps for a fresh level 1 hero, 15+ for a geared one.
local function engage_limit(hero, hp)
	local level = NPC.GetCurrentLevel(hero)
	local limit = 2.5 + level * 0.5 + Entity.GetMaxHealth(hero) / 800
	return limit * (0.4 + 0.6 * hp)
end

local function crowd_weight(hero, units, radius)
	local pos = Entity.GetAbsOrigin(hero)
	local total = 0
	for _, u in ipairs(units) do
		if fight.dist(pos.x, pos.y, u.x, u.y) < radius then total = total + u.weight end
	end
	return total
end

--#region Combat movement
-- One loop for every fight. Spells and items first, right-clicks on the hero's own attack clock,
-- and between shots a step to the best spot nearby. No separate retreat or kite mode; low health
-- only widens the berth (the mode has no fountain).

local RING = {}
for i = 0, 11 do RING[#RING + 1] = math.rad(i * 30) end

local function hp_frac(npc)
	return Entity.GetHealth(npc) / math.max(1, Entity.GetMaxHealth(npc))
end

-- Mobs whose spell outreaches their attack and hits far harder: the reach to keep out of.
local CASTER_REACH = {
	npc_dota_dark_carnival_stun_frog = 650, -- Tendrils of the Deep: 600 line, 333% damage, root
}

-- casters with no attack of their own, counted as ranged so they get killed first
local SHOOTERS = {
	npc_dota_dark_carnival_bubble_frog = true,
}

-- reach and threat per enemy; threat follows attack damage, ~30 damage is 1
local function size_up(units)
	for _, u in ipairs(units) do
		local dmg = (NPC.GetMinDamage(u.npc) or 0) + (NPC.GetBonusDamage(u.npc) or 0)
		local w = math.max(u.hero and 4 or u.big and 3 or 1, dmg / 30)
		local name = u.name or NPC.GetUnitName(u.npc) -- fight.enemies has read it already
		local ranged = NPC.IsRanged(u.npc) or SHOOTERS[name] == true
		-- a ranged mob can't be outrun, only kept at a distance; its reach counts a bit less
		if ranged then w = w * 0.6 end
		u.reach = (NPC.GetAttackRange(u.npc) or 100) + (u.hull or 24) + (ranged and 0 or 60)
		local cast = CASTER_REACH[name]
		if cast then
			u.reach = math.max(u.reach, cast)
			w = math.max(w, 3)
		end
		local static = fight.STATIC_STRIKERS[name]
		if static then u.reach = static end
		u.threat, u.ranged, u.caster, u.static = w, ranged, cast ~= nil, static ~= nil
	end
end

-- Mini-dodger for Puppet King (Cogliacci) moving safe circle (spotlight) + spotlight hooks,
-- plus enemy reachability / stuck-target filtering (stops chasing unreachable grandstand units).
local spot = {
	boss = nil, boss_next = 0, radius = 230,
	lights = {}, tracks = {}, particles = {}, hooks = {},
	active = false, aim = nil, best = nil, logged_far = 0, last_phase = 0,
}

function spot.reset()
	spot.boss, spot.boss_next, spot.radius = nil, 0, 230
	spot.lights, spot.tracks, spot.particles, spot.hooks = {}, {}, {}, {}
	spot.active, spot.aim, spot.best, spot.logged_far, spot.last_phase = false, nil, nil, 0, 0
	spot.center_acc, spot.thinkers_logged, spot.fx_seen = nil, nil, nil
	if shared then shared.arena_center = nil end
end

function spot.is_boss_unit(name)
	return name == "npc_dota_boss_cogliacci" or name == "npc_dota_practice_cogliacci"
end

-- The spotlight never moved the hero in any logged fight (eighth test, 2026-12-09: 5700 damage from the
-- darkness, the hero standing in the fog): its lights were looked for as particles moved by position
-- updates, and as thinkers with a modifier name that was a guess. A light that is attached to its thinker
-- moves with it, and its updates come through OnParticleUpdateEntity: the particle's owner is kept now and
-- the light is where the owner is. Which effects and thinker modifiers the boss really uses is logged once
-- per fight (debug), to check.
function spot.on_particle_create(data)
	if not data or not data.fullName then return end
	local fn = data.fullName
	local owner = data.entity
	if not (owner and Entity.IsEntity(owner)) then owner = nil end
	if fn:find("cogliacci", 1, true) and ui.debug:Get() then
		spot.fx_seen = spot.fx_seen or {}
		if not spot.fx_seen[fn] then
			spot.fx_seen[fn] = true
			log("boss fx", fn, "attach", tostring(data.attachType), "owner",
				owner and (Entity.GetClassName(owner) .. "/" .. (Entity.IsNPC(owner) and NPC.GetUnitName(owner) or "")) or "-")
		end
	end
	if fn:find("cogliacci_spotlight_lightshaft", 1, true) then
		spot.particles[data.index] = {kind = "light", created = now(), seen = now(), owner = owner}
	elseif fn:find("cogliacci_spotlight_hook", 1, true) then
		spot.particles[data.index] = {kind = "hook", created = now()}
	end
end

function spot.on_particle_update(data)
	local p = data and spot.particles[data.index]
	if not p or not data.position then return end
	local cp, pos = data.controlPoint, data.position
	if p.kind == "light" then
		if cp == 0 then
			p.pos = Vector(pos.x, pos.y, pos.z)
			p.seen = now()
		elseif cp == 1 and pos.x and pos.x >= 90 and pos.x <= 650 then
			p.radius = pos.x
		end
	elseif p.kind == "hook" then
		if cp == 0 then
			p.from = Vector(pos.x, pos.y, pos.z)
		elseif cp == 1 then
			p.aim = Vector(pos.x, pos.y, pos.z)
		elseif cp == 2 then
			p.speed, p.range, p.radius = pos.x, pos.y, pos.z
		end
		if not p.added and p.from and p.aim and p.speed and p.speed > 0 then
			local dx, dy = p.aim.x - p.from.x, p.aim.y - p.from.y
			local d = math.sqrt(dx * dx + dy * dy)
			local reach = math.min(d, (p.range and p.range > 0) and p.range or d)
			if d > 1 and reach > 1 then
				p.added = true
				local ux, uy = dx / d, dy / d
				local t0 = p.created or now()
				spot.hooks[data.index] = {
					fx = p.from.x, fy = p.from.y,
					ux = ux, uy = uy, reach = reach,
					half = math.max(90, p.radius or 145),
					speed = p.speed, t0 = t0,
					ends = t0 + reach / p.speed + 0.35,
				}
			end
		end
	end
end

function spot.on_particle_update_ent(data)
	local p = data and spot.particles[data.index]
	if not (p and p.kind == "light") then return end
	local e = data.entity
	if e and Entity.IsEntity(e) then p.owner = e end
	p.seen = now()
end

-- where a light is: its own position update, or the thinker it is attached to
function spot.light_pos(p)
	local o = p.owner
	if o and Entities.Contains(o) and not Entity.IsDormant(o) then
		local at = Entity.GetAbsOrigin(o)
		if at and (at.x ~= 0 or at.y ~= 0) then return at end
	end
	return p.pos
end

function spot.on_particle_destroy(data)
	if not data or data.index == nil then return end
	spot.particles[data.index] = nil
	spot.hooks[data.index] = nil
end

function spot.is_spotlight_thinker(npc)
	if NPC.HasModifier(npc, "modifier_dark_carnival_cogliacci_spotlight_thinker") then return true end
	for _, m in ipairs(NPC.GetModifiers(npc) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if mn:find("spotlight_thinker", 1, true) or mn:find("safe_zone_thinker", 1, true) or mn:find("safe_circle_thinker", 1, true)
			or (mn:find("spotlight", 1, true) and not mn:find("hook", 1, true) and not mn:find("dark", 1, true)) then
			return true
		end
	end
	return false
end

function spot.hook_dist(h, x, y, t)
	local rx, ry = x - h.fx, y - h.fy
	local along = rx * h.ux + ry * h.uy
	local head = (t - h.t0) * h.speed
	if along < head - 180 or along > h.reach + 80 then return math.huge, 0 end
	local side = rx * -h.uy + ry * h.ux
	return math.abs(side), side
end

function spot.in_hook(pos, t, pad)
	local margin = pad or 32
	for _, h in pairs(spot.hooks) do
		if t <= h.ends then
			local ad, side = spot.hook_dist(h, pos.x, pos.y, t)
			if ad <= h.half + margin then return h, side end
		end
	end
	return nil, 0
end

function spot.update_track(key, pos, t)
	local tr = spot.tracks[key]
	if tr and t > tr.t and t - tr.t < 0.8 then
		local dt = t - tr.t
		local vx, vy = (pos.x - tr.x) / dt, (pos.y - tr.y) / dt
		local spd = math.sqrt(vx * vx + vy * vy)
		if spd <= 900 then
			tr.vx = tr.vx * 0.45 + vx * 0.55
			tr.vy = tr.vy * 0.45 + vy * 0.55
		else
			tr.vx, tr.vy = 0, 0
		end
		tr.x, tr.y, tr.z, tr.t = pos.x, pos.y, pos.z, t
	else
		tr = {x = pos.x, y = pos.y, z = pos.z, vx = 0, vy = 0, t = t}
		spot.tracks[key] = tr
	end
	return tr.vx, tr.vy
end

function spot.scan(hero, t)
	for k, h in pairs(spot.hooks) do
		if t > h.ends then spot.hooks[k] = nil end
	end
	for k, p in pairs(spot.particles) do
		local held = p.kind == "light" and p.owner and Entities.Contains(p.owner)
		if p.kind == "light" and not held and t - (p.seen or p.created or t) > 2.0 then
			spot.particles[k] = nil
		elseif p.kind == "hook" and t - (p.created or t) > 4.0 then
			spot.particles[k] = nil
		end
	end

	if not (ui.spotlight and ui.spotlight:Get()) then
		spot.lights, spot.active, spot.best, spot.aim = {}, false, nil, nil
		return
	end

	-- Keep lightweight boss handle to read exact spotlight radius
	local boss = spot.boss
	if not (boss and Entity.IsEntity(boss) and Entity.IsAlive(boss)) then
		spot.boss = nil
		if t >= spot.boss_next then
			spot.boss_next = t + 0.8
			for _, npc in ipairs(NPCs.GetAll()) do
				if Entity.IsAlive(npc) and spot.is_boss_unit(NPC.GetUnitName(npc)) then
					spot.boss = npc
					local ab = NPC.GetAbility(npc, "dark_carnival_cogliacci_spotlight")
					local rv = ab and Ability.GetLevelSpecialValueFor(ab, "radius") or 0
					if rv and rv >= 100 and rv <= 700 then spot.radius = rv end
					break
				end
			end
		end
	end

	-- The middle of his arena, as the mean of where he has been (sampled twice a second): the danger map
	-- prefers ways out toward it. In the eighth test the hero stepped out of the saws toward the edge of
	-- the arena and ran out of room there [unclear: whether he spends his time around the middle].
	if spot.boss then
		local bp = Entity.GetAbsOrigin(spot.boss)
		local c = spot.center_acc or {x = 0, y = 0, n = 0, next = 0}
		if t >= c.next then c.next, c.x, c.y, c.n = t + 0.5, c.x + bp.x, c.y + bp.y, c.n + 1 end
		spot.center_acc = c
		shared.arena_center = c.n >= 10 and {x = c.x / c.n, y = c.y / c.n} or nil
		if ui.debug:Get() and not spot.thinkers_logged and c.n >= 20 then
			spot.thinkers_logged = true
			local names = {}
			for _, npc in ipairs(NPCs.GetAll()) do
				if NPC.GetUnitName(npc) == "npc_dota_thinker" and not Entity.IsDormant(npc)
					and (Entity.GetAbsOrigin(npc) - bp):Length2D() < 3500 then
					for _, m in ipairs(NPC.GetModifiers(npc) or {}) do
						local mn = Modifier.GetName(m) or "?"
						names[mn] = (names[mn] or 0) + 1
					end
				end
			end
			local list = {}
			for mn, n in pairs(names) do list[#list + 1] = mn .. " x" .. n end
			log("boss thinkers", #list > 0 and table.concat(list, ", ") or "none")
		end
	elseif spot.center_acc then
		spot.center_acc, shared.arena_center = nil, nil
	end
	local lights, live_keys = {}, {}
	local want_scan = spot.boss ~= nil or wants("DefeatBoss") or next(spot.particles) ~= nil or spot.active
	if want_scan then
		local hpos_sp = Entity.GetAbsOrigin(hero)
		for _, npc in ipairs(NPCs.GetAll()) do
			if not Entity.IsDormant(npc) and NPC.GetUnitName(npc) == "npc_dota_thinker" and spot.is_spotlight_thinker(npc) then
				local p = Entity.GetAbsOrigin(npc)
				if p and (p - hpos_sp):Length2D() < 4500 then
					local key = "e:" .. tostring(Entity.GetIndex(npc))
					local vx, vy = spot.update_track(key, p, t)
					live_keys[key] = true
					lights[#lights + 1] = {x = p.x, y = p.y, z = p.z, vx = vx, vy = vy, r = spot.radius}
				end
			end
		end
	end
	-- Particle fallback catches far spotlights even before/if the thinker is dormant across a huge arena
	if #lights == 0 then
		for idx, p in pairs(spot.particles) do
			local lp = p.kind == "light" and spot.light_pos(p) or nil
			if lp then
				local key = "p:" .. tostring(idx)
				local vx, vy = spot.update_track(key, lp, t)
				live_keys[key] = true
				lights[#lights + 1] = {x = lp.x, y = lp.y, z = lp.z, vx = vx, vy = vy, r = p.radius or spot.radius}
			end
		end
	end
	for k in pairs(spot.tracks) do
		if not live_keys[k] then spot.tracks[k] = nil end
	end

	spot.lights = lights
	if #lights == 0 then
		spot.active, spot.best, spot.aim = false, nil, nil
		return
	end
	if not spot.active then spot.last_phase = t end
	spot.active = true

	local pos = Entity.GetAbsOrigin(hero)
	local best, best_score
	for _, l in ipairs(lights) do
		local d = fight.dist(pos.x, pos.y, l.x, l.y)
		local sc = d
		if spot.in_hook(l, t, 10) then sc = sc + 160 end
		if not best or sc < best_score then best, best_score = l, sc end
	end
	spot.best = best
end

function spot.safe_point_in(l, pref_x, pref_y, z, t)
	local max_r = math.max(25, l.r - 40)
	local dx, dy = pref_x - l.x, pref_y - l.y
	local dl = math.sqrt(dx * dx + dy * dy)
	if dl > max_r and dl > 1 then
		pref_x, pref_y = l.x + dx / dl * max_r, l.y + dy / dl * max_r
	end
	local cand = Vector(pref_x, pref_y, z)
	if GridNav.IsTraversable(cand) and not spot.in_hook(cand, t, 28) then return cand end
	-- Pick the best walkable point inside the circle clear of any active spotlight hook
	local best_p, best_s
	local rings = {0, max_r * 0.48, max_r * 0.85}
	for _, rr in ipairs(rings) do
		local cnt = rr == 0 and 1 or 8
		for i = 0, cnt - 1 do
			local a = i * (math.pi * 2 / cnt)
			local px, py = l.x + math.cos(a) * rr, l.y + math.sin(a) * rr
			local v = Vector(px, py, z)
			if GridNav.IsTraversable(v) then
				local h = spot.in_hook(v, t, 26)
				local sc = (h and 2000 or 0) + fight.dist(px, py, pref_x, pref_y)
				if not best_p or sc < best_s then best_p, best_s = v, sc end
			end
		end
	end
	return best_p or Vector(l.x, l.y, z)
end

function spot.outside_penalty(x, y)
	if not (spot.active and #spot.lights > 0) then return 0 end
	local best_over = math.huge
	for _, l in ipairs(spot.lights) do
		local safe_r = math.max(35, l.r - 42)
		local over = fight.dist(x, y, l.x, l.y) - safe_r
		if over <= 0 then return 0 end
		if over < best_over then best_over = over end
	end
	return 65 + best_over / 20
end

function spot.point_inside(x, y, pad)
	if not (spot.active and #spot.lights > 0) then return true end
	local p = pad or 42
	for _, l in ipairs(spot.lights) do
		if fight.dist(x, y, l.x, l.y) <= math.max(35, l.r - p) then return true end
	end
	return false
end

function spot.step(hero, t, cast_fn)
	if not (spot.active and spot.best and ui.spotlight and ui.spotlight:Get()) then return false end
	local l = spot.best
	if not l then return false end
	local pos = Entity.GetAbsOrigin(hero)
	local d = fight.dist(pos.x, pos.y, l.x, l.y)
	local inner = math.max(55, l.r - 50)
	local ms = math.max(260, NPC.GetMoveSpeed(hero) or 350)

	if d > inner then
		-- Intercept the moving safe circle using velocity lead
		local lead = math.min(0.85, (d / ms) * 0.55)
		local lx, ly = l.x + l.vx * lead, l.y + l.vy * lead
		local aim = Vector(lx, ly, pos.z)
		if not GridNav.IsTraversable(aim) or spot.in_hook(aim, t, 24) then
			aim = spot.safe_point_in(l, lx, ly, pos.z, t)
		end
		spot.aim = aim
		if d > l.r + 220 and t - spot.logged_far > 8 then
			spot.logged_far = t
			Log.Write(string.format("[Self-Play] Прожектор далеко (%.0fu) — ведём героя в безопасный круг", d))
		end
		-- Pop Phase Boots for extra run speed when catching a far spotlight
		if ui.items:Get() and d > l.r + 220 then
			local pb = NPC.GetItem(hero, "item_phase_boots", true)
			if pb and Ability.IsCastable(pb, NPC.GetMana(hero)) then
				Ability.CastNoTarget(pb, false, false, true, TAG)
			end
		end
		set_task("spotlight")
		if d > 120 and clear_line(pos, aim) then
			move_to(aim, false)
		else
			walk_to(aim, false)
		end
		if cast_fn and ui.fight:Get() and t >= (run.next_dodge_cast or 0) then
			run.next_dodge_cast = t + 0.25
			cast_fn(hero)
		end
		return true
	end

	-- Inside the safe circle: dodge active hook if Umbrella didn't take over, or keep pace as it moves
	local in_h = spot.in_hook(pos, t, 26)
	local fx, fy = l.x + l.vx * 0.55, l.y + l.vy * 0.55
	local d_fut = fight.dist(pos.x, pos.y, fx, fy)
	if in_h or d > l.r * 0.58 or d_fut > math.max(45, l.r - 48) then
		local aim = spot.safe_point_in(l, l.x + l.vx * 0.42, l.y + l.vy * 0.42, pos.z, t)
		spot.aim = aim
		set_task("spotlight_in")
		if (aim - pos):Length2D() > 28 then
			move_to(aim, false)
		end
		if cast_fn and ui.fight:Get() and t >= (run.next_dodge_cast or 0) then
			run.next_dodge_cast = t + 0.25
			cast_fn(hero)
		end
		return true
	end

	spot.aim = nil
	-- Comfortably centered inside the circle: let combat_step attack/cast without leaving the circle
	return false
end

function spot.draw(hero)
	if not (spot.active and #spot.lights > 0 and hero and Entity.IsAlive(hero)) then return end
	local col = Color(90, 225, 255, 220)
	local steps = 36
	for _, l in ipairs(spot.lights) do
		local pts = {}
		local z = l.z or Entity.GetAbsOrigin(hero).z or 128
		for i = 0, steps do
			local a = i * (math.pi * 2 / steps)
			local s, vis = Render.WorldToScreen(Vector(l.x + math.cos(a) * l.r, l.y + math.sin(a) * l.r, z))
			if vis and s then
				pts[#pts + 1] = s
			elseif #pts > 1 then
				Render.PolyLine(pts, col, 2.5)
				pts = {}
			end
		end
		if #pts > 1 then Render.PolyLine(pts, col, 2.5) end
	end
	if spot.aim then
		local p = Entity.GetAbsOrigin(hero)
		if (spot.aim - p):Length2D() > 60 then
			local sa, va = Render.WorldToScreen(p)
			local sb, vb = Render.WorldToScreen(spot.aim)
			if va and vb and sa and sb then Render.Line(sa, sb, Color(90, 225, 255, 165), 2) end
		end
	end
end

function spot.is_bad_target(npc, t)
	local bt = run.bad_targets
	return bt ~= nil and bt[npc] ~= nil and t < bt[npc]
end

function spot.mark_bad_target(npc, t, dur)
	run.bad_targets = run.bad_targets or {}
	run.bad_targets[npc] = t + (dur or 8)
end

-- Rejects decorative / grandstand enemies behind arena fences (e.g. Puppet King crowd puppets).
-- Boss units (`u.big`) get wider Z and ring margins so raised-stage / edge-hugging bosses never freeze our AI.
function spot.is_reachable(pos, u)
	local uz = u.z or pos.z
	local max_dz = u.big and 290 or 155
	if math.abs(uz - pos.z) > max_dz then return false end
	if GridNav.IsTraversable(Vector(u.x, u.y, pos.z)) then return true end
	local rr = u.big and math.min(420, (u.hull or 24) + 210) or math.min(220, (u.hull or 24) + 115)
	local steps = u.big and 12 or 8
	for k = 0, steps - 1 do
		local a = k * (math.pi * 2 / steps)
		if GridNav.IsTraversable(Vector(u.x + math.cos(a) * rr, u.y + math.sin(a) * rr, pos.z)) then
			return true
		end
	end
	if u.big and rr > 180 then
		local r2 = rr * 0.55
		for k = 0, 7 do
			local a = k * math.pi / 4
			if GridNav.IsTraversable(Vector(u.x + math.cos(a) * r2, u.y + math.sin(a) * r2, pos.z)) then
				return true
			end
		end
	end
	return false
end

function spot.filter_reachable(pos, units, t)
	local good = {}
	for _, u in ipairs(units) do
		if not spot.is_bad_target(u.npc, t) and spot.is_reachable(pos, u) then
			good[#good + 1] = u
		end
	end
	if #good > 0 then return good, true end
	-- Second pass: ignore temporary bad_targets, still prefer navigable ground
	for _, u in ipairs(units) do
		if spot.is_reachable(pos, u) then good[#good + 1] = u end
	end
	return #good > 0 and good or units, #good > 0
end

-- Any boss of a stage (from the v2.4.2/2.4.3 script by another author): the Puppet King, an automaton, a
-- "boss_" unit, the game's own boss flag, or - on a stage that asks to defeat a boss - an enemy with 18000
-- max health or more. spot.is_boss_unit stays the Puppet King's alone (the spotlight reads his abilities).
function spot.is_any_boss(name, npc)
	local ln = (name or ""):lower()
	if ln ~= "" then
		if ln:find("dagger", 1, true) or ln:find("bounce_ball", 1, true) or ln:find("thinker", 1, true)
			or ln:find("crate", 1, true) or ln:find("vase", 1, true) or ln:find("chest", 1, true)
			or ln:find("crowd", 1, true) or ln:find("minion", 1, true) then
			return false
		end
		if ln:find("cogliacci", 1, true) or ln:find("_automaton$") or ln:find("^npc_dota_boss_")
			or ln:find("dark_carnival_boss", 1, true) then
			return true
		end
	end
	return npc ~= nil and not NPC.IsHero(npc) and NPC.IsBoss(npc) == true
end

-- The nearest boss anywhere on the map, on the hero's level (520 of height), invulnerable or behind a curtain
-- too: (npc, position, whether it can't be hit now). Its place is kept as run.last_boss_pos for the arena's
-- middle. Asked at most twice a second. A boss stage used to leave a solo hero standing "reposition" at the
-- door until the boss came into reach (from the v2.4.2/2.4.3 script by another author).
function spot.find_any_boss(hero, pos)
	local t = now()
	local c = run.any_boss_cache
	if c and t < c.until_t then return c.npc, c.pos, c.inv end
	local my_team = Entity.GetTeamNum(hero)
	local big_ok = wants("DefeatBoss") or run.had_boss_obj
	local best, best_pos, best_inv, best_d = nil, nil, false, math.huge
	for _, npc in ipairs(NPCs.GetAll()) do
		if npc ~= hero and Entity.IsAlive(npc) and not Entity.IsDormant(npc) and not NPC.IsHero(npc)
			and Entity.GetTeamNum(npc) ~= my_team then
			local un = NPC.GetUnitName(npc) or ""
			local is_b = spot.is_any_boss(un, npc)
			if not is_b and big_ok and (Entity.GetMaxHealth(npc) or 0) >= 18000 and un ~= "npc_dota_thinker"
				and not un:find("rescue_prison", 1, true) then
				is_b = true
			end
			if is_b then
				local o = Entity.GetAbsOrigin(npc)
				local d = (o - pos):Length2D()
				if math.abs(o.z - pos.z) <= 520 and d <= 16000 and d < best_d then
					best, best_pos, best_d = npc, o, d
					best_inv = NPC.HasState(npc, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) or not NPC.IsVisible(npc)
				end
			end
		end
	end
	if best_pos then run.last_boss_pos, run.last_boss_seen = Vector(best_pos.x, best_pos.y, best_pos.z), t end
	run.any_boss_cache = {until_t = t + 0.5, npc = best, pos = best_pos, inv = best_inv}
	return best, best_pos, best_inv
end

-- The middle of a boss's arena, for a hero with no boss in reach: where the boss was seen in the last 18 s,
-- the teammates gone deeper than 320 from the stage's start, a direction hint away from the entrance, or
-- halfway from the entrance to the exit (boss rooms have them opposite). The teammates' middle within 3200
-- was the only answer until now: alone, the hero stood at the door (the sources and their order from the
-- v2.4.2/2.4.3 script by another author).
function spot.arena_center(hero, pos)
	local start_p = run.stage_start_pos
	if run.last_boss_pos and now() - (run.last_boss_seen or -99) < 18 and (run.last_boss_pos - pos):Length2D() < 5500 then
		local v = spot.snap_walkable(run.last_boss_pos, 320)
		if v then return v end
	end
	local sx, sy, n = 0, 0, 0
	for _, u in ipairs(NPCs.GetAll()) do
		if u ~= hero and Entity.IsAlive(u) and NPC.IsHero(u) and not NPC.IsIllusion(u) and Entity.IsSameTeam(hero, u) then
			local p = Entity.GetAbsOrigin(u)
			local deep = not start_p or (p - start_p):Length2D() > 320
			if deep and (p - pos):Length2D() < 4800 and GridNav.IsTraversable(p) then
				sx, sy, n = sx + p.x, sy + p.y, n + 1
			end
		end
	end
	if n > 0 then
		local v = Vector(sx / n, sy / n, pos.z)
		if GridNav.IsTraversable(v) then return v end
		local snapped = spot.snap_walkable(v, 256)
		if snapped then return snapped end
	end
	for _, h in pairs(run.hints or {}) do
		local hp = h.pos
		if hp and (math.abs(hp.x) > 1 or math.abs(hp.y) > 1) and (not start_p or (hp - start_p):Length2D() > 280)
			and (hp - pos):Length2D() < 5500 then
			local v = spot.snap_walkable(hp, 320)
			if v then return v end
		end
	end
	if run.boss_center_pt and (run.boss_center_pt - pos):Length2D() < 5000 then return run.boss_center_pt end
	local ex = exit_spot(hero)
	if start_p and ex then
		local span = (ex - start_p):Length2D()
		if span >= 550 and span <= 6500 then
			local v = spot.snap_walkable(Vector((start_p.x + ex.x) * 0.5, (start_p.y + ex.y) * 0.5, pos.z), 384)
			if v then
				run.boss_center_pt = v
				return v
			end
		end
	end
	if run.safe and (run.safe - pos):Length2D() < 3200 and GridNav.IsTraversable(run.safe) then
		return run.safe
	end
	return nil
end

local function spot_cost(x, y, units, margin, focus, range, want)
	-- telegraphed spells the Dodger is tracking: never pick a spot inside one
	local c = (shared.danger_at and shared.danger_at(x, y) * 6 or 0) + spot.outside_penalty(x, y)
	for _, u in ipairs(units) do
		local d = fight.dist(x, y, u.x, u.y)
		local depth = u.reach + margin - d
		-- (one that cannot move: out of its reach is better when there is the choice, but its strike is
		-- telegraphed and dodged, it does not close in)
		local w = u.static and math.min(u.threat, 1) or u.threat
		if depth > 0 then c = c + w * depth / 100 end
		-- a mild push away from crowds in general, so the hero drifts toward open ground
		if d < 900 then c = c + w * 0.08 * (900 - d) / 900 end
	end
	if focus then
		local gap = fight.dist(x, y, focus.x, focus.y) - range
		if gap > 0 then c = c + want * gap / 150 end
	end
	return c
end

-- Ground known to be open: every cell a mob or the hero has stood on. The nav grid doesn't see
-- arena walls, so ground nobody has walked yet may be one.
local CELL = 128
local function cell_key(x, y) return math.floor(x / CELL) * 65536 + math.floor(y / CELL) end
local function known_ground(x, y)
	local g = run.ground
	return g ~= nil and g[cell_key(x, y)] == true
end
local function mark_ground(hero)
	local g = run.ground
	if not g then g = {} run.ground = g end
	local p = Entity.GetAbsOrigin(hero)
	g[cell_key(p.x, p.y)] = true
	for _, u in ipairs(fight.enemies(hero, p, 2000)) do g[cell_key(u.x, u.y)] = true end
end

-- Walls learned by walking into them (fences and props the nav grid doesn't have), within 70.
local function learned_wall(x, y)
	local walls = run.walls
	if not walls then return false end
	local t = now()
	for _, w in ipairs(walls) do
		local dx, dy = w.x - x, w.y - y
		if dx * dx + dy * dy < 4900 and t < w.until_t then return true end
	end
	return false
end

local function blocked(x, y, z)
	return not GridNav.IsTraversable(Vector(x, y, z)) or learned_wall(x, y)
end

-- how bad it is to keep going one way: enemies further down that line and walls in it
local function lane_cost(hx, hy, z, angle, units, pushing)
	local dx, dy = math.cos(angle), math.sin(angle)
	local c = 0
	-- first wall down the lane: close ahead is a dead end, far off only a bit worse
	for d = 64, 900, 64 do
		if blocked(hx + dx * d, hy + dy * d, z) then
			c = c + (d < 300 and 8 or d < 550 and 4 or 2)
			break
		end
	end
	for i, d in ipairs({250, 500}) do
		if not known_ground(hx + dx * d, hy + dy * d) then
			c = c + (pushing and (i == 1 and 0.25 or 0.15) or (i == 1 and 2 or 1))
		end
	end
	local ax, ay = hx + dx * 500, hy + dy * 500
	local bx, by = hx + dx * 900, hy + dy * 900
	for _, u in ipairs(units) do
		if fight.dist(ax, ay, u.x, u.y) < 350 then c = c + u.threat end
		if fight.dist(bx, by, u.x, u.y) < 400 then c = c + u.threat * 0.5 end
	end
	return c
end

-- how cornered a spot is: walls around it at two distances
local OPEN_DIRS = {}
for i = 0, 7 do OPEN_DIRS[#OPEN_DIRS + 1] = {math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)} end
local function closed_cost(x, y, z, pushing)
	local c = 0
	local u_near = pushing and 0.05 or 0.3
	local u_far = pushing and 0.02 or 0.1
	for _, d in ipairs(OPEN_DIRS) do
		local ax, ay, bx, by = x + d[1] * 350, y + d[2] * 350, x + d[1] * 700, y + d[2] * 700
		if blocked(ax, ay, z) then c = c + 0.6
		elseif not known_ground(ax, ay) then c = c + u_near
		elseif blocked(bx, by, z) then c = c + 0.25
		elseif not known_ground(bx, by) then c = c + u_far end
	end
	return c
end

-- spots a move ran into without getting anywhere: ledges and thin walls the grid check misses
local function near_wall(x, y, fx, fy)
	local walls = run.walls
	if not walls then return false end
	local t = now()
	local sx, sy = x - fx, y - fy
	local len2 = math.max(1, sx * sx + sy * sy)
	for _, w in ipairs(walls) do
		if t < w.until_t then
			-- distance from the wall point to the segment we'd walk (72u avoids sealing tight corridors)
			local k = math.max(0, math.min(1, ((w.x - fx) * sx + (w.y - fy) * sy) / len2))
			if fight.dist(fx + sx * k, fy + sy * k, w.x, w.y) < 72 then return true end
		end
	end
	return false
end

-- every 40 units along the way: a blocked strip can be a single 64 cell wide
local function walkable(x, y, z, fx, fy)
	local d = fight.dist(fx, fy, x, y)
	local steps = math.max(1, math.ceil(d / 40))
	for i = 1, steps do
		local k = i / steps
		if not GridNav.IsTraversable(Vector(fx + (x - fx) * k, fy + (y - fy) * k, z)) then return false end
	end
	return not near_wall(x, y, fx, fy)
end

-- buffs that turn each attack into area damage (Flak Cannon): worth taking hits to keep swinging
local AOE_ATTACK_BUFFS = {"flak"}
local function attack_buff_up(hero)
	local t = now()
	if run.buff_check and t < run.buff_check.until_t then return run.buff_check.up end
	local up = false
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local name = Modifier.GetName(m) or ""
		for _, part in ipairs(AOE_ATTACK_BUFFS) do
			if name:find(part, 1, true) then up = true break end
		end
		if up then break end
	end
	run.buff_check = {up = up, until_t = t + 0.25}
	return up
end

-- seconds between attacks and the wind-up before the hit leaves; the engine gives 0 for a
-- moment after respawn, hence the fallbacks
local function attack_interval(hero)
	local v = NPC.GetSecondsPerAttack(hero, false)
	if v > 0.2 then return v end
	local aps = NPC.GetAttacksPerSecond(hero, false)
	if aps > 0 then return 1 / aps end
	return 1.6
end

local function attack_point(hero)
	local v = NPC.GetAttackAnimPoint(hero) -- number | nil by the doc
	if v and v > 0 and v < 1.5 then return v end
	return 0.35
end

local function face_time(hero, target)
	local v = NPC.GetTimeToFace(hero, target)
	if v >= 0 and v < 2 then return v end
	return 0.15
end

-- what to shoot in reach: heroes (FFA), then ranged, then same-lane enemies that die soonest
local function target_in_range(hero, units, hx, hy, range, z)
	local dmg = math.max(1, (NPC.GetMinDamage(hero) or 0) + (NPC.GetBonusDamage(hero) or 0))
	local ranged = NPC.IsRanged(hero)
	local origin = z and Vector(hx, hy, z) or nil
	local best, best_score
	for _, u in ipairs(units) do
		local d = fight.dist(hx, hy, u.x, u.y)
		if d <= range + (u.hull or 24) and u.visible ~= false then
			local los = (not origin) or d <= 185 or clear_line(origin, Vector(u.x, u.y, u.z or z))
			if ranged or los then
				local score = math.min(5, u.hp / dmg) + d / 300
				if u.ranged then score = score - 2 end
				if u.big and wants("DefeatBoss") then score = score - 1.6 end
				-- a boss or a nightmare hero in reach comes before the creeps around it, one-hit ones too
				-- (a creep scores 0.5 to 5 plus its distance here, an enemy hero still comes first)
				if u.prize then score = score - 7 end
				if u.hero then score = score - 8 end
				if not los then score = score + 1.8 end
				if run.focus == u.npc then score = score - 0.5 end
				if not best or score < best_score then best, best_score = u, score end
			end
		end
	end
	return best
end

-- directions a move just went nowhere in, avoided for two seconds
local function stuck_cost(hx, hy, x, y)
	local dirs = run.stuck_dirs
	if not dirs then return 0 end
	local a, t, c = math.atan(y - hy, x - hx), now(), 0
	for _, d in ipairs(dirs) do
		if t < d.until_t and math.abs(math.atan(math.sin(a - d.a), math.cos(a - d.a))) < math.rad(45) then c = c + 4 end
	end
	return c
end

-- Best spot to step to, scored on enemy reach, open lanes and distance to `goal`. Also returns
-- the costs of staying and going.
local function best_spot(hx, hy, z, units, margin, goal, pull)
	local pushing = goal ~= nil and (pull or 0) >= 0.8
	local unknown_pen = pushing and 0.08 or 0.6
	local function goal_cost(x, y)
		if not goal then return 0 end
		return pull * fight.dist(x, y, goal.x, goal.y) / 150
	end
	local lanes, lane_sum = {}, 0
	for i, a in ipairs(RING) do
		lanes[i] = lane_cost(hx, hy, z, a, units, pushing)
		lane_sum = lane_sum + lanes[i]
	end
	local LANE = 0.25
	local here = spot_cost(hx, hy, units, margin, nil, 0, 0) + LANE * lane_sum / #RING + goal_cost(hx, hy) + closed_cost(hx, hy, z, pushing)
	local best_x, best_y, best_c = hx, hy, here
	-- best place to go even when staying looks as good: evading can't stand still
	local move_x, move_y, move_c
	-- three rings: the far one finds the gap in a circle that is still closing
	for _, r in ipairs({170, 340, 520}) do
		for i, a in ipairs(RING) do
			local x, y = hx + math.cos(a) * r, hy + math.sin(a) * r
			if walkable(x, y, z, hx, hy) then
				local c = spot_cost(x, y, units, margin, nil, 0, 0) + r / 600 + LANE * lanes[i] + goal_cost(x, y) + stuck_cost(hx, hy, x, y)
					+ closed_cost(x, y, z, pushing) + (known_ground(x, y) and 0 or unknown_pen)
				if c < best_c then best_x, best_y, best_c = x, y, c end
				if not move_c or c < move_c then move_x, move_y, move_c = x, y, c end
			end
		end
	end
	-- the spot we're already heading to keeps a small edge, so the hero doesn't zigzag
	-- (skip hysteresis when strongly pushing a goal if the cached spot pulls backwards!)
	local spot = run.spot
	if spot and now() < spot.until_t and fight.dist(hx, hy, spot.x, spot.y) > 60 and walkable(spot.x, spot.y, z, hx, hy) then
		local pulls_back = goal and (pull or 0) >= 2.2
			and fight.dist(spot.x, spot.y, goal.x, goal.y) > fight.dist(hx, hy, goal.x, goal.y) + 40
		if not pulls_back then
			local a = math.atan(spot.y - hy, spot.x - hx)
			local c = spot_cost(spot.x, spot.y, units, margin, nil, 0, 0) + LANE * lane_cost(hx, hy, z, a, units, pushing) + goal_cost(spot.x, spot.y)
				+ stuck_cost(hx, hy, spot.x, spot.y) + closed_cost(spot.x, spot.y, z, pushing)
			if c <= best_c + 0.25 then best_x, best_y, best_c = spot.x, spot.y, c end
		end
	end
	return best_x, best_y, here, best_c, move_x, move_y
end

-- The boss of a boss's fight to go for, when it is what the hero should be at: in sight, hittable (not
-- invulnerable), no attack about to land where it stands (its own Decrepify, a drain's reach), the hero on 35%
-- and more and the melee about it less than it takes on. nil otherwise, or with no boss among `units`.
-- (Pugna Automaton, test of 2026-12-09: the boss's Decrepify and Life Drain pushed the hero off, and it shot the
-- cosmic horrors where it stood for 15 s, the drain long over - "it runs from the boss and fights the creeps".)
function ext.boss_focus(hero, units, hx, hy, hp)
	if hp < 0.35 then return nil end
	local enc = (run.encounter or ""):lower()
	if not (wants("DefeatBoss") or spot.boss ~= nil or enc:find("boss", 1, true) or enc:find("cogliacci", 1, true)
		or enc:find("automaton", 1, true)) then
		return nil
	end
	local boss
	for _, u in ipairs(units) do
		if u.prize and u.big and u.visible ~= false and not u.hero
			and not NPC.HasState(u.npc, Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) then
			if not boss or fight.dist(hx, hy, u.x, u.y) < fight.dist(hx, hy, boss.x, boss.y) then boss = u end
		end
	end
	if not boss then return nil end
	if shared.danger_soon and shared.danger_soon(boss.x, boss.y, 1.2, nil) >= 2 then return nil end
	local press = 0
	for _, u in ipairs(units) do
		if u ~= boss and not u.ranged and not u.static and fight.dist(hx, hy, u.x, u.y) < (u.reach or 150) + 95 then
			press = press + (u.threat or 1)
		end
	end
	if press > engage_limit(hero, hp) * 0.6 then return nil end
	return boss
end

-- `goal`/`pull`: somewhere to work toward while fighting (next waypoint along a corridor or exit).
-- `anchor`: a softer pull (the exit during a survive stage) that keeps the hunt & kiting leaning toward the door.
-- `goal_final`: final destination used for A* `walk_to` fallback when local rings can't pass a tight turn.
-- `exit_rush`: true once backstage gate is OPEN — bias strongly toward entering instead of kiting away forever.
local function combat_step(hero, units, goal, pull, anchor, goal_final, exit_rush)
	local t = now()
	local pos = Entity.GetAbsOrigin(hero)
	local hx, hy = pos.x, pos.y
	local hp = hp_frac(hero)
	local ranged = NPC.IsRanged(hero)
	local range = (NPC.GetAttackRange(hero) or 150) + (NPC.GetAttackRangeBonus(hero) or 0) + (NPC.GetHullRadius(hero) or 24)
	size_up(units)
	set_task(exit_rush and "backstage" or (goal and "to_exit" or "fight"))
	if not goal then run.goal_stuck = nil end

	-- a move that has had time to get somewhere and didn't: remember that way as temporarily shut
	-- (skip while yielding to external/internal dodger so dodge pauses never paint fake walls!)
	if t < (shared.dodge_until or 0) + 0.8 then run.mv = nil end
	local mv = run.mv
	if mv and t - mv.t > 0.65 then
		if fight.dist(hx, hy, mv.x, mv.y) < 45 and not hero_restricted(hero) and not fight.busy(hero) then
			local cx, cy = hx + math.cos(mv.a) * 90, hy + math.sin(mv.a) * 90
			local bodies = false
			for _, u in ipairs(units) do
				if fight.dist(cx, cy, u.x, u.y) < 160 then bodies = true break end
			end
			local dirs = {}
			for _, d in ipairs(run.stuck_dirs or {}) do
				if t < d.until_t then dirs[#dirs + 1] = d end
			end
			dirs[#dirs + 1] = {a = mv.a, until_t = t + (bodies and 2.5 or 6)}
			run.stuck_dirs = dirs
			local walls = {}
			for _, w in ipairs(run.walls or {}) do
				if t < w.until_t and #walls < 80 then walls[#walls + 1] = w end
			end
			local keep = t + (bodies and 10 or 45)
			walls[#walls + 1] = {x = cx, y = cy, until_t = keep}
			if not bodies then
				-- mark a single 64u cell with 35s TTL so tight corridors don't get sealed across
				learn_wall_cell(cx, cy, 35)
			end
			run.walls = walls
			run.spot = nil
			log("stuck going", string.format("%.0f%s", math.deg(mv.a), bodies and " (bodies)" or " (wall)"))
		end
		run.mv = nil
	end

	local target = target_in_range(hero, units, hx, hy, range, pos.z)
	-- A boss's fight: the boss, not the creep in reach (ext.boss_focus); the boss's nether wards still are
	-- (they drain the heroes)
	local boss_go = not exit_rush and ext.boss_focus(hero, units, hx, hy, hp) or nil
	if boss_go and target and target ~= boss_go and not (target.name or ""):find("ward", 1, true) then
		if t >= (run.boss_focus_log or 0) then
			run.boss_focus_log = t + 5
			log("boss fight: the boss, not", tostring(target.name or "?"):gsub("^npc_dota_", ""))
		end
		target = nil
	end
	local nearest = fight.nearest(hx, hy, units)
	local focus = target or boss_go or nearest
	run.focus = focus and focus.npc
	-- spells and items aim at the same target the right-click goes to
	if focus then run.last_move = run.last_move or {until_t = 0} run.last_move.attack_target = focus.npc end
	sustain(hero)
	-- Assess close pressure before casting so kiting casters fire quick spells on the run without stopping dead in melee
	local close_melee = 0
	for _, u in ipairs(units) do
		if not u.ranged and not u.static and fight.dist(hx, hy, u.x, u.y) < u.reach + 95 then close_melee = close_melee + u.threat end
	end
	local kiting_now = exit_rush or hp < 0.55 or close_melee > engage_limit(hero, hp) * 0.9 or t < (shared.kiting_until or 0)
	local cast_max_cp = exit_rush and 0.22 or ((kiting_now and close_melee >= 2.5 and hp < 0.50) and 0.28 or nil)
	if fight_step(hero, units, kiting_now, true, {kiting = kiting_now, max_cp = cast_max_cp}) then
		-- the hero stops to cast: the move before it must not be read as "walked into a wall" next think
		run.mv = nil
		return true
	end

	-- the swing, read from the hero's own attack animations (+ Umbrella's ZHelpers wind-up tracker when present)
	local spa, point = attack_interval(hero), attack_point(hero)
	local anim, swing = run.anim, run.swing
	local swinging = anim and t < anim.t + anim.point + 0.03
	local ZHelpers = integration("animation")
	if not swinging and type(ZHelpers) == "table" and type(ZHelpers.get_attack_phase_left_time) == "function" then
		local ok_zh, left = pcall(ZHelpers.get_attack_phase_left_time, hero)
		if ok_zh and type(left) == "number" and left > 0 and left < 1.5 then
			swinging = true
		end
	end
	local pending = swing and swing.in_range and (not anim or anim.t < swing.t) and t < swing.release
	if (swinging or pending) and hp > 0.2 then return true end
	local ready = not anim or t >= anim.t + spa - 0.05

	-- who is about to hit us: melee in reach plus a berth that grows as health drops
	local buffer
	if ranged then
		-- (60 + 220 until the seventeenth test: more time shooting, less backing off on good health)
		buffer = 40 + 170 * (1 - hp)
	elseif hp < 0.3 then
		buffer = 150
	end
	-- more than we can kill: stop trading hits and stay alive until the door opens. The bar is
	-- lower late in a stage, the flood only grows.
	local melee_near = 0
	for _, u in ipairs(units) do
		if not u.ranged and not u.static and fight.dist(hx, hy, u.x, u.y) < 900 then melee_near = melee_near + u.threat end
	end
	local left = phase_left()
	local limit = engage_limit(hero, hp)
	-- melee tanks (Axe, Largo, Timbersaw) stand in the pack once they have the health for it
	local tank = not ranged and Entity.GetMaxHealth(hero) >= 1400
	local runs = not tank or hp < 0.35
	-- a frail melee hero fights at the edge of a pack once hurt, not in the middle
	if not ranged and not tank and hp < 0.6 and melee_near > limit * 1.5 then buffer = math.max(buffer or 0, 90) end
	-- running is the last resort for melee: mobs keep up, a run only drags a growing train
	-- (a ranged hero on near-full health stands and shoots: Snapfire at 92% with three clowns ran from
	-- them for the last 30 s of a stage, first test 2026-12-08)
	local late_crowd = left ~= nil and left < 30 and melee_near > limit * 2 and (ranged and hp < 0.85 or hp < 0.7)
	-- A boss out of reach: the clock frees the way, so stay alive - but only once hurt, and back in once
	-- healed. Evading on full health, a melee Legion Commander at 90% stood idle from 616 s to the end of
	-- the boss stage: it backed off from everything and never closed in again (test 2026-12-08).
	if run.survive_boss then
		if hp < 0.45 then run.survive_low = true elseif hp > 0.7 then run.survive_low = false end
	end
	local surviving = run.survive_boss and run.survive_low == true
	local evade = (runs and (melee_near > limit * 4 or late_crowd)) or surviving
	if evade then buffer = math.max(buffer or 0, 200 + 150 * (1 - hp)) end
	-- Once the exit gate is OPEN (exit_rush), shrink kite buffer so we push through small crowds to safety
	if exit_rush and buffer then
		buffer = buffer * (hp > 0.45 and 0.52 or (hp > 0.25 and 0.72 or 0.90))
	end
	-- melee that can hit us this instant, whatever the buffer
	local adjacent = 0
	for _, u in ipairs(units) do
		if not u.ranged and not u.static and fight.dist(hx, hy, u.x, u.y) < u.reach + 30 then adjacent = adjacent + u.threat end
	end
	local threatened = 0
	if buffer then
		for _, u in ipairs(units) do
			local d = fight.dist(hx, hy, u.x, u.y)
			if u.static then
				-- (nothing: see fight.STATIC_STRIKERS)
			elseif not u.ranged and d < u.reach + buffer + (u.big and 80 or 0) then
				threatened = threatened + u.threat
			elseif ranged and (u.caster or u.threat >= 2) and d < u.reach then
				-- hard hitters with long reach; ranged only, melee can't outrange a caster
				threatened = threatened + u.threat * 0.5
			end
		end
	end
	local debugging = ui.debug:Get() -- the debug line is only put together when it will be printed
	run.dbg = debugging and string.format("n %d tgt %s near %.0f threat %.1f %s", #units, target and NPC.GetUnitName(target.npc):gsub("^npc_dota_", "") or "-",
		nearest and fight.dist(hx, hy, nearest.x, nearest.y) or 0, threatened, ready and "R" or "-") or nil

	local function move(x, y, label)
		set_task(label)
		run.swing = nil
		-- progress is measured per heading: a new direction starts a new check
		local a = math.atan(y - hy, x - hx)
		local mv = run.mv
		if not (mv and math.abs(math.atan(math.sin(a - mv.a), math.cos(a - mv.a))) < math.rad(40)) then
			run.mv = {x = hx, y = hy, t = t, a = a}
		end
		run.spot = {x = x, y = y, until_t = t + 0.6}
		local dest = Vector(x, y, pos.z)
		local last = run.last_move
		if not (last and last.pos and not last.attack and (last.pos - dest):Length2D() < 60 and NPC.IsRunning(hero)) then
			order(ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, dest)
			run.last_move = {pos = dest, attack = false, until_t = t + 1, attack_target = focus and focus.npc}
		end
		return true
	end

	-- how much in reach we put up with before stepping away (0.8 of the limit until the seventeenth test: the
	-- user asked for more damage, and the hero spent its attack time backing off)
	local allowance = engage_limit(hero, hp) * 1.0
	-- just revived: the mode brings us back where we fell, in the same crowd, so get out first
	if t - (run.revived or -99) < 3 then
		allowance = 0
	elseif evade then
		-- Evading a crowd on good health, the hero still fights at its edge (a little at a time): with
		-- nothing allowed in reach a melee hero only backed off and stood idle (test 2026-12-08)
		allowance = (hp >= 0.5 and not surviving) and allowance * 0.6 or 0
	end
	-- boxed in: bodies or walls on most sides, open some space while there still is some
	local blocked = 0
	for _, a in ipairs(RING) do
		local px, py = hx + math.cos(a) * 150, hy + math.sin(a) * 150
		local shut = not GridNav.IsTraversable(Vector(px, py, pos.z))
		if not shut then
			for _, u in ipairs(units) do
				if fight.dist(px, py, u.x, u.y) < 90 + (u.hull or 24) then shut = true break end
			end
		end
		if shut then blocked = blocked + 1 end
	end
	-- Cornered (walls or bodies on more than half of the sides, as by a closed exit): a run only takes
	-- the hits in the back, so the hero fights where it stands while it has the health for it.
	if evade and not surviving and blocked >= 7 and hp > 0.3 then
		evade = false
		allowance = engage_limit(hero, hp) * 1.0
		if debugging then run.dbg = (run.dbg or "") .. " CORNERED" end
	end
	if debugging then run.dbg = (run.dbg or "") .. string.format(" allow %.1f shut %d%s", allowance, blocked, evade and " EVADE" or "") end

	local function shoot()
		-- (called only with a target; the boss's fight can drop the one in reach, see ext.boss_focus)
		if not target then return false end
		set_task(goal and "to_exit" or "fight")
		order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, target.npc)
		run.swing = {target = target.npc, t = t, in_range = true, release = t + 0.12 + face_time(hero, target.npc) + point + 0.05}
		run.last_shot = t
		run.spot = nil
		run.mv = nil
		return true
	end

	-- a pack closing in around us: go through the widest gap while there still is one
	local angles, pack = {}, 0
	for _, u in ipairs(units) do
		if not u.ranged and not u.static and fight.dist(hx, hy, u.x, u.y) < 650 then
			angles[#angles + 1] = math.atan(u.y - hy, u.x - hx)
			pack = pack + u.threat
		end
	end
	if runs and pack > math.max(4, allowance * 2) and #angles >= 3 then
		table.sort(angles)
		local gap, mid = 0, 0
		for i, a in ipairs(angles) do
			local g = (angles[i % #angles + 1] - a) % (2 * math.pi)
			if g > gap then gap, mid = g, a + g / 2 end
		end
		-- less than about 200 degrees free: they're wrapping around
		if gap < math.rad(200) then
			local steer = goal or (anchor and (pull or 0) >= 0.45 and anchor) or nil
			local want = steer and math.atan(steer.y - hy, steer.x - hx)
			local dest_ref = goal_final or goal or anchor
			local d_now = dest_ref and fight.dist(hx, hy, dest_ref.x, dest_ref.y) or 0
			if exit_rush and want and dest_ref then
				-- Gate is OPEN: never break out 180 deg backwards away from the door!
				-- Pick the cleanest forward/flanking angle that still gets us closer to the open exit.
				local best, best_c
				local offs = hp > 0.30 and {0, -0.26, 0.26, -0.54, 0.54, -0.84, 0.84}
					or {0, -0.28, 0.28, -0.58, 0.58, -0.90, 0.90, -1.18, 1.18}
				for _, off in ipairs(offs) do
					local a = want + off
					local x, y = hx + math.cos(a) * 420, hy + math.sin(a) * 420
					local d_new = fight.dist(x, y, dest_ref.x, dest_ref.y)
					if walkable(x, y, pos.z, hx, hy) and (d_new < d_now - 30 or (hp <= 0.30 and d_new <= d_now + 60)) then
						local c = lane_cost(hx, hy, pos.z, a, units, true) + math.abs(off) * 1.9
							+ stuck_cost(hx, hy, x, y) + closed_cost(x, y, pos.z, true)
						if not best_c or c < best_c then best, best_c = {x = x, y = y}, c end
					end
				end
				if best then
					shared.kiting_until = t + 0.35
					if debugging then run.dbg = (run.dbg or "") .. " exit-break" end
					return move(best.x, best.y, "backstage")
				end
			else
				local want_w = goal and 1.15 or math.min(2.0, (pull or 0.4) * 0.95)
				local pre_gate_hold = (left ~= nil and left <= 14 and anchor ~= nil and d_now <= 950)
				local best, best_c
				for _, off in ipairs({0, -0.25, 0.25, -0.5, 0.5}) do
					if math.abs(off) < gap / 2 - 0.15 or off == 0 then
						local a = mid + off
						local x, y = hx + math.cos(a) * 450, hy + math.sin(a) * 450
						if walkable(x, y, pos.z, hx, hy) then
							local c = lane_cost(hx, hy, pos.z, a, units) + math.abs(off) + stuck_cost(hx, hy, x, y) + closed_cost(x, y, pos.z)
							if want then c = c + want_w * math.abs(math.atan(math.sin(a - want), math.cos(a - want))) end
							-- Last 14s before gate opens: discourage fleeing far away from the door
							if pre_gate_hold then
								local d_new = fight.dist(x, y, dest_ref.x, dest_ref.y)
								if d_new > 820 then c = c + (d_new - 820) / 140 end
							end
							if not best_c or c < best_c then best, best_c = {x = x, y = y}, c end
						end
					end
				end
				if best then
					shared.kiting_until = t + 0.4
					if debugging then run.dbg = (run.dbg or "") .. string.format(" gap %.0f", math.deg(gap)) end
					return move(best.x, best.y, "breakout")
				end
			end
		end
	end

	-- Out of a blow too quick to step out of once it starts (fight.MELEE_REACH) while it is ready: a ranged
	-- hero steps back to just past it, shot or no shot, and shoots from there
	if ranged and not exit_rush and t >= (shared.dodge_until or 0) then
		for _, u in ipairs(units) do
			local keep = fight.reach_keep(hero, u)
			local d = keep and fight.dist(hx, hy, u.x, u.y)
			if keep and d < keep - 10 then
				local away = math.atan(hy - u.y, hx - u.x)
				for _, off in ipairs({0, 0.5, -0.5, 1.0, -1.0}) do
					local x, y = u.x + math.cos(away + off) * (keep + 8), u.y + math.sin(away + off) * (keep + 8)
					if walkable(x, y, pos.z, hx, hy) and not (spot.active and not spot.point_inside(x, y, 44))
						and not (shared.danger_soon and shared.danger_soon(x, y, 1.6, nil) >= 2) then
						if debugging then run.dbg = (run.dbg or "") .. string.format(" reach %.0f", d) end
						return move(x, y, "kite")
					end
				end
			end
		end
	end

	-- A ranged hero keeps a boss at arm's length. The Puppet King has no attack, so nothing above ever sent
	-- the hero back: it stood where a dodge or the boss's own walk had left it, right against him, in the
	-- widest part of his whip and with no time to get out of a saw's way (twelfth test, 2026-12-09). Between
	-- shots it steps back to just inside its range, on its own side of the boss (or a little round), to a
	-- walkable point clear of attacks and, while the spotlight is on, inside the light.
	if ranged and not exit_rush and not ready and t >= (shared.dodge_until or 0) then
		local boss, bd
		for _, u in ipairs(units) do
			local d = fight.dist(hx, hy, u.x, u.y)
			if u.big and not u.static and (not bd or d < bd) then boss, bd = u, d end
		end
		local keep = boss and range + (boss.hull or 24) - 70
		if boss and bd < keep - 170 then
			local away = math.atan(hy - boss.y, hx - boss.x)
			for _, off in ipairs({0, 0.5, -0.5, 1.0, -1.0}) do
				local x, y = boss.x + math.cos(away + off) * (keep - 40), boss.y + math.sin(away + off) * (keep - 40)
				if walkable(x, y, pos.z, hx, hy) and not (spot.active and not spot.point_inside(x, y, 44))
					and not (shared.danger_soon and shared.danger_soon(x, y, 1.6, nil) >= 2) then
					if debugging then run.dbg = (run.dbg or "") .. string.format(" spacing %.0f", bd) end
					return move(x, y, "kite")
				end
			end
		end
	end

	-- shoot every time the attack is up, kite between shots (skip pausing to auto-attack during open-gate exit_rush)
	-- evading, a shot is taken only when nothing is close enough to land a hit during it
	if not exit_rush then
		if evade then
			-- (`threatened` counts a wider ring than `adjacent` here: with no allowance, nothing in reach)
			if ready and target and threatened <= allowance then return shoot() end
		elseif ready and target and blocked < 9 and (threatened <= allowance or adjacent <= 1.5
			or (hp > 0.3 and attack_buff_up(hero))) then return shoot() end
	end

	-- between shots, step away from more than we can take; boxed in, fight where we stand
	if threatened > allowance then
		-- the dodger lets small spray through while we back off from a pack
		shared.kiting_until = t + 0.4
	end
	if threatened > allowance or (ranged and blocked >= 7 and threatened > 0) then
		local eff_pull = goal and pull or (anchor and pull or 0.04)
		local x, y, here_c, best_c, mx, my = best_spot(hx, hy, pos.z, units, buffer, goal or anchor, eff_pull)
		if here_c - best_c > (evade and 0.2 or 0.4) then
			-- During exit_rush, refuse kite moves that pull us AWAY from the open door
			local retreat_from_exit = false
			if exit_rush and goal then
				local dest = goal_final or goal
				local d_now = fight.dist(hx, hy, dest.x, dest.y)
				local d_new = fight.dist(x, y, dest.x, dest.y)
				if d_new > d_now + 40 and (hp > 0.08 or d_now < 2200) then
					retreat_from_exit = true
				end
			end
			if not retreat_from_exit then
				return move(x, y, evade and "evade" or hp < 0.4 and "retreat" or "kite")
			end
		end
		-- pressed to a wall with the crowd on the other side: slide along it rather than wait there
		if evade and mx and not exit_rush then return move(mx, my, "evade") end
	end
	if not exit_rush and ready and target then return shoot() end

	-- on the way out / pushing through a corridor with obstacles
	if goal then
		local dest_goal = goal_final or goal
		-- Stalled means no headway toward the goal, not standing still: in the ninth test (2026-12-09) the
		-- hero shuffled to and fro on a ledge above a chasm for seven seconds (our flat grid's way went over
		-- the edge), each step of 85 starting the clock again, and the game's own route was tried with 14 s
		-- left on the stage. Now it is 120 closer within 1.8 s, or the clock runs.
		local gs = run.goal_stuck
		local gd = (dest_goal - pos):Length2D()
		-- (not while the game's own route is being walked: it may lead away first, round the chasm)
		local engine = run.walk_direct and t < (run.walk_direct.until_t or 0)
		if not gs or gd < (gs.best or math.huge) - 120 or engine or t < (shared.dodge_until or 0) + 0.5 then
			run.goal_stuck = {x = hx, y = hy, t = t, tries = gs and gs.best and gd < gs.best - 120 and 0 or (gs and gs.tries or 0), best = gd}
			gs = run.goal_stuck
		elseif t - gs.t > 1.8 and not NPC.IsStunned(hero) and gd > 260 then
			gs.x, gs.y, gs.t, gs.tries = hx, hy, t, (gs.tries or 0) + 1
			run.path, run.last_move, run.spot = nil, nil, nil
			-- body-blocked in a narrow lane: clear the closest visible enemy right in front of us
			local blocker, bd
			for _, u in ipairs(units) do
				local ud = fight.dist(hx, hy, u.x, u.y)
				if ud < 260 and u.visible ~= false and clear_line(pos, Vector(u.x, u.y, pos.z)) and (not bd or ud < bd) then
					blocker, bd = u, ud
				end
			end
			if blocker and ready then
				set_task("to_exit")
				order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, blocker.npc)
				run.swing = {target = blocker.npc, t = t, in_range = true, release = t + 0.12 + face_time(hero, blocker.npc) + point + 0.05}
				return true
			end
			if gs.tries % 2 == 1 then
				-- A stall on the way (the first, third...): the game's own route to the goal itself, for a while. Our grid is flat
				-- (GridNav.IsTraversable knows no heights), so a raised platform's fence reads as open ground and
				-- the stairs mean nothing to it; the engine's pathing knows both. In the first test the hero
				-- pushed into the fence above the stairs until the player took over (2026-12-08).
				run.walk_direct = {goal = dest_goal, until_t = t + 3.5 + gs.tries, chk_x = hx, chk_y = hy, chk_t = t}
				run.path, run.walk_detour = nil, nil
				log("to exit: stalled, engine route", string.format("%.0f,%.0f", dest_goal.x, dest_goal.y))
				set_task("to_exit")
				move_to(dest_goal, false)
				return true
			end
			if gs.tries >= 2 and gs.tries % 2 == 0 then
				local base_a = math.atan(goal.y - hy, goal.x - hx)
				local sign = (gs.tries % 2 == 0) and 1 or -1
				for _, off in ipairs({sign * 1.2, -sign * 1.2, sign * 1.8}) do
					local sx, sy = hx + math.cos(base_a + off) * 260, hy + math.sin(base_a + off) * 260
					if walkable(sx, sy, pos.z, hx, hy) then
						log("corridor unstuck sidestep", gs.tries)
						return move(sx, sy, "to_exit")
					end
				end
			end
			set_task("to_exit")
			walk_to(dest_goal, true)
			return true
		end
		local x, y, here_c, best_c, mx, my = best_spot(hx, hy, pos.z, units, buffer or 0, goal, pull)
		if here_c - best_c > 0.15 then return move(x, y, "to_exit") end
		-- Never freeze in a tight corridor when local rings are hedged by walls/mobs: follow A* instead
		if not evade and (hp > 0.25 or (pull or 0) >= 1.5) and (dest_goal - pos):Length2D() > 140 then
			set_task("to_exit")
			walk_to(dest_goal, target == nil and #units > 0 and (pull or 0) < 1.8)
			return true
		end
		if evade and mx then return move(mx, my, "evade") end
		return true
	end

	-- close in to just inside range: skip unreachable grandstand/behind-fence units when arena targets exist,
	-- prefer enemies in our own lane (clear_line), prioritize the boss during DefeatBoss
	local is_boss_stage = wants("DefeatBoss") or spot.boss ~= nil
	local chase_pool = spot.filter_reachable(pos, units, t)
	local best_u, best_score
	for _, u in ipairs(chase_pool) do
		local ud = fight.dist(hx, hy, u.x, u.y)
		local same_lane = ud <= 160 or clear_line(pos, Vector(u.x, u.y, pos.z))
		local sc = ud + (same_lane and 0 or 900)
		if is_boss_stage and u.big and same_lane then sc = sc - 350 end
		if u.prize and same_lane then sc = sc - 500 end -- worth a longer walk than the nearest creep
		if u.ranged and ud < 1000 and same_lane then sc = sc - 250 end
		if anchor and not u.ranged then
			sc = sc + 0.8 * math.max(0, fight.dist(anchor.x, anchor.y, u.x, u.y) - 900)
		end
		-- one standing in an attack about to land waits: the walk there would be held back anyway
		if shared.danger_soon and shared.danger_soon(u.x, u.y, 1.2, Entity.GetIndex(u.npc)) >= 2 then sc = sc + 1200 end
		if not best_u or sc < best_score then best_u, best_score = u, sc end
	end
	nearest = boss_go or best_u or nearest
	-- Don't freeze AFK on bosses at 25-44% HP when nothing is actively threatening us right beside us
	local min_chase_hp = (threatened == 0 and (ranged or is_boss_stage)) and (ranged and 0.22 or 0.28) or 0.42
	-- evading, the hero still walks up to one that has strayed from the pack (see the allowance above)
	local chase_ok = not evade
	if evade and allowance > 0 and threatened <= allowance and nearest then
		local around = 0
		for _, u in ipairs(units) do
			if not u.ranged and not u.static and fight.dist(nearest.x, nearest.y, u.x, u.y) < 500 then around = around + u.threat end
		end
		chase_ok = around <= allowance
		if chase_ok and debugging then run.dbg = (run.dbg or "") .. " straggler" end
	end
	-- While the Puppet King's saws fly, no walk to the boss: in the seventeenth test (2026-12-09) every saw that
	-- hit came after an attack order on him out of reach, which walked the hero toward him - where the saws
	-- come from - between the dodger's steps. Hits on what is in reach go on (above).
	if not target and nearest and nearest.big and now() < (shared.saws_until or 0) then
		set_task("hold")
		if debugging then run.dbg = (run.dbg or "") .. " saws" end
		return true
	end
	-- Too hurt to go after anything and nothing on top of us: a potion or a life within 2600 first, clear of
	-- attacks and, with the spotlight on, inside it (from the v2.4.2/2.4.3 script by another author: the hero
	-- idled at 3-14% with the boss 2000 off; ours looked for drops within 900-1900, and only out of a fight)
	if not target and nearest and threatened == 0 and hp < min_chase_hp and not evade then
		local drop, dkind = plates.pickup_target(hero, pos, 2600, {no_crates = true})
		local k = drop and dkind == "drop" and plates.drop_kind(drop)
		if drop and (k == "hp" or k == "life") then
			local o = Entity.GetAbsOrigin(drop)
			if not (spot.active and not spot.point_inside(o.x, o.y, 44)) then
				set_task("pickup")
				walk_to(o)
				return true
			end
		end
	end
	if not target and nearest and hp >= min_chase_hp and chase_ok then
		-- Never walk outside an active Puppet King spotlight safe circle — instead hug the nearest safe edge toward the boss!
		if spot.active and not spot.point_inside(nearest.x, nearest.y, 44) then
			if spot.best then
				local edge = spot.safe_point_in(spot.best, nearest.x, nearest.y, pos.z, t)
				if edge and (edge - pos):Length2D() > 52 then
					return move(edge.x, edge.y, "spotlight_in")
				end
			end
			set_task("spotlight_in")
			return true
		end
		local d = fight.dist(hx, hy, nearest.x, nearest.y)
		local stop = math.max(0, range + (nearest.hull or 24) - 85)
		-- (not into the reach of a blow that is ready: see fight.reach_keep)
		local keep = ranged and fight.reach_keep(hero, nearest)
		if keep then stop = math.max(stop, keep) end
		local nvec = Vector(nearest.x, nearest.y, nearest.z or pos.z)
		if d > stop + 30 then
			local f = (d - stop) / d
			local tx, ty = hx + (nearest.x - hx) * f, hy + (nearest.y - hy) * f
			local dest = Vector(tx, ty, nearest.z or pos.z)
			if spot.active and not spot.point_inside(tx, ty, 44) then
				if spot.best then
					local edge = spot.safe_point_in(spot.best, nearest.x, nearest.y, pos.z, t)
					if edge and (edge - pos):Length2D() > 52 then
						return move(edge.x, edge.y, "spotlight_in")
					end
				end
				set_task("spotlight_in")
				return true
			end
			if stalled(pos, nvec, 3.0) then
				if #units > 1 then
					spot.mark_bad_target(nearest.npc, t, 8)
					return true
				end
				-- Single enemy across a narrow slanted bridge: let engine pathfinder route directly
				run.walk_direct = {goal = nvec, until_t = t + 4.0}
				run.progress = nil
				set_task("approach")
				move_to(nvec, true)
				return true
			end
			if not clear_line(pos, dest) then
				-- Enemy is around a corner / across a bridge: route around via A* instead of running into the edge
				set_task("approach")
				walk_to(nvec, false)
				return true
			end
			return move(tx, ty, "approach")
		elseif d <= range + (nearest.hull or 24) + 55 and nearest.visible ~= false and ready then
			-- Close on a narrow bridge where strict clear_line missed: attack directly instead of freezing
			set_task("fight")
			order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, nearest.npc)
			run.swing = {target = nearest.npc, t = t, in_range = true, release = t + 0.12 + face_time(hero, nearest.npc) + point + 0.05}
			return true
		end
	end
	return true
end
--#endregion

local IMMEDIATE, NO_TARGET = 2048, 4
local function has_flag(flags, bit) return math.floor(flags / bit) % 2 == 1 end

function fight_step(hero, units, on_the_move, no_attack, opts)
	local hx, hy = fight.origin(hero)
	local plan_entry = HERO_PLAN[hero_key(hero)]
	local is_caster = not (plan_entry and plan_entry.attacker)
	opts = opts or {}
	-- focus: heroes first (FFA), then whatever is closest
	local focus
	for _, u in ipairs(units) do
		if u.hero and (not focus or fight.dist(hx, hy, u.x, u.y) < fight.dist(hx, hy, focus.x, focus.y)) then focus = u end
	end
	if not focus and run.last_move and run.last_move.attack_target then
		for _, u in ipairs(units) do
			if u.npc == run.last_move.attack_target then focus = u end
		end
	end
	focus = focus or fight.nearest(hx, hy, units)
	local ctx = fight.context(hero, units, focus, TAG, ext.enabled())
	ctx.caster = is_caster
	ctx.kiting = opts.kiting == true or on_the_move == true
	ctx.max_cast_point = opts.max_cp
	-- Largo: the song and its notes, and his basic spells held for their whole cast point; while he is in the
	-- song the rest of the spells wait (fight.largo_step, from the v2.4.2 script by another author)
	local largo_state, largo_cp
	if hero_key(hero):lower():find("largo", 1, true) then
		largo_state, largo_cp = fight.largo_step(hero, ctx)
		if largo_state == "basic" then
			run.next_order = now() + math.max(0.28, (largo_cp or 0.25) + 0.14)
			run.last_move = nil
			return true
		elseif largo_state == "song" then
			run.next_order = now() + 0.06
			return true
		end
	end
	if ui.items:Get() then
		for _, item in ipairs(fight.items_in_order(hero, allowed_item)) do
			local spec, iname = fight.item_spec(item)
			local role = spec and spec.role
			local early = role == "heal" or role == "blink" or role == "toggle" or role == "buff" or role == "self" or role == "disable"
			-- On the move: allow all instant heals, defensive/speed buffs, self-casts, and zero-cast-point auras
			local move_ok = role == "heal" or role == "buff" or role == "self"
				or iname == "item_shivas_guard" or iname == "item_phase_boots" or iname == "item_blade_mail"
				or iname == "item_crimson_guard" or iname == "item_pipe"
			if role and early and (not on_the_move or move_ok) and fight.use_item(item, ctx) then
				log("item", iname)
				if on_the_move and move_ok then
					-- Zero-cast-point item: keep moving without halting for 0.1s!
					break
				end
				run.next_order = now() + 0.08
				return true
			end
		end
	end
	if not on_the_move and fight.timber_chain(ctx) then
		log("cast timber chain", "units", #units)
		run.next_order = now() + 0.35
		run.last_move = nil
		return true
	end
	run.cast_skip = run.cast_skip or {}
	for _, ab in ipairs(largo_state == "songmode" and {} or fight.hero_spells(hero)) do
		local ab_name = Ability.GetName(ab)
		if now() >= (run.cast_skip[ab_name] or 0) and fight.cast_spell(ab, ctx) then
			local cp = Ability.GetCastPoint(ab, true) or 0
			ext.pt_on_cast(hero, cp)
			-- live behaviour first (v2.4.2 script by another author), static data as the fallback
			local flags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab, true) or 0
			local instant_nt = cp <= 0.03 and has_flag(flags, NO_TARGET)
			log("cast", ab_name, "units", #units, opts.kiting and "(kite)" or "")
			if instant_nt and (on_the_move or opts.kiting) then
				-- Instant no-target spell (Whirling Death, Phase/buffs, etc.): don't pause our kite movement!
				return false
			end
			run.next_order = now() + (on_the_move and math.max(0.05, cp + 0.06) or (cp + 0.12))
			run.last_move = nil
			-- held until it goes off (think, run.cast_pending): the next order a cast point later cancelled
			-- it while the hero was still turning or walking into range - Noxious Plague "cast" ten times
			-- in a row and never went off (seventeenth test, 2026-12-09)
			if not instant_nt then
				run.cast_pending = {ab = ab, name = ab_name, until_t = now() + math.min(1.5, cp + 0.8)}
			end
			return true
		end
	end
	if ui.items:Get() then
		for _, item in ipairs(fight.items_in_order(hero, allowed_item)) do
			local spec, iname = fight.item_spec(item)
			local role = spec and spec.role
			local is_instant_aoe = role == "heal" or role == "buff" or role == "self"
				or iname == "item_shivas_guard" or iname == "item_blade_mail"
				or iname == "item_crimson_guard" or iname == "item_pipe" or iname == "item_guardian_greaves"
				or iname == "item_veil_of_discord" or iname == "item_crellas_crozier"
			if role and (not on_the_move or is_instant_aoe) and fight.use_item(item, ctx) then
				log("item", iname)
				if on_the_move and is_instant_aoe then return false end
				run.next_order = now() + 0.08
				return true
			end
		end
	end
	if focus and not on_the_move and not no_attack then
		-- an attack order restarts the swing, so it only goes out for a new target or a hero gone idle
		local last = run.last_move
		local idle = not NPC.IsAttacking(hero) and not NPC.IsRunning(hero)
		if not (last and last.attack_target == focus.npc and (now() < last.until_t or not idle)) then
			order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, focus.npc)
			run.last_move = {attack_target = focus.npc, pos = Entity.GetAbsOrigin(focus.npc), until_t = now() + 3}
		end
		return true
	end
	return false
end

-- A big hit (danger 3: a saw, the Puppet King's charge or box, a bouncing ball...) about to land on the hero
-- with no clear point within a step: Wand of the Brine's bubble (3 s invulnerable, a friendly target: the
-- mode's npc_items_custom.txt), else Eul's Scepter or Wind Waker on ourselves (a 2.5 s cyclone, items.json).
-- Asked for in the eighth test (2026-12-09), where the saws and the charge did 7000 to a hero carrying the
-- Wand. Not again within 2.5 s.
ext.SAVE_ITEMS = {"item_wand_of_the_brine", "item_wind_waker", "item_cyclone"}
function ext.emergency_save(hero, t)
	if not shared.danger_eta or t < (ext.saved_at or -99) + 2.5 or hero_restricted(hero) then return false end
	local pos = Entity.GetAbsOrigin(hero)
	local eta = shared.danger_eta(pos.x, pos.y, 0.6, 3)
	if not eta or eta > 0.35 then return false end
	-- a step still does it: a clear point closer than the hero can walk before it lands
	local ex, ey = shared.danger_exit(pos.x, pos.y, pos.z, 0.6)
	local speed = NPC.GetMoveSpeed(hero) or 300
	if ex and ey and math.sqrt((ex - pos.x) ^ 2 + (ey - pos.y) ^ 2) <= speed * eta then return false end
	local mana = NPC.GetMana(hero)
	for _, name in ipairs(ext.SAVE_ITEMS) do
		local it = NPC.GetItem(hero, name, true)
		if it and Ability.IsCastable(it, mana) then
			fight.mark(it)
			Ability.CastTarget(it, hero, false, false, true, TAG)
			ext.saved_at = t
			log("danger: saved by", name, string.format("%.2f s before %s", eta,
				tostring(shared.danger_name and shared.danger_name(pos.x, pos.y, 0.6) or "?")))
			return true
		end
	end
	return false
end

-- After a cast that replaced the dodger's walk: the rest of the walk, queued behind the cast.
function ext.resume_dodge(hero)
	local to = ext.target_pos
	if not to or (to - Entity.GetAbsOrigin(hero)):Length2D() < 60 then return end
	local _, player = hero_and_player()
	if not player then return end
	Player.PrepareUnitOrders(player, ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, to, nil, ISSUER, hero, true, false, true, true, TAG)
end

local function dodge_cast(hero)
	if not Entity.IsAlive(hero) or fight.busy(hero) then return end
	local pos = Entity.GetAbsOrigin(hero)
	local units = fight.enemies(hero, pos, 1200)
	if #units == 0 then return end
	local hx, hy = pos.x, pos.y
	local plan_entry = HERO_PLAN[hero_key(hero)]
	local is_caster = not (plan_entry and plan_entry.attacker)
	local ctx = fight.context(hero, units, fight.nearest(hx, hy, units), TAG, ext.enabled())
	ctx.caster = is_caster
	ctx.kiting = true
	ctx.dodge_only = true

	-- 0) Largo goes on playing his instant songs while dodging (into the song only to heal; v2.4.2 script by
	--    another author), and casts his quick basic spells (cast point 0.2) when the danger map sees nothing
	--    landing where he stands within a second and he is not low (ctx.dodge_safe; see fight.largo_step)
	if hero_key(hero):lower():find("largo", 1, true) then
		ctx.dodge_safe = shared.danger_soon ~= nil and shared.danger_soon(hx, hy, 1.0, nil) == 0 and ctx.hp > 0.3
		local st = fight.largo_step(hero, ctx)
		if st == "song" or st == "basic" then
			if st == "basic" then log("largo: basic spell while dodging") end
			ext.resume_dodge(hero)
			return
		end
	end

	-- 1) Always allow instant no-turn defensive, heal, buff, self, and AoE items while dodging
	if ui.items:Get() then
		for _, item in ipairs(fight.items_in_order(hero, allowed_item)) do
			local spec, iname = fight.item_spec(item)
			local role = spec and spec.role
			local dodge_ok = role == "heal" or role == "buff" or role == "self"
				or iname == "item_shivas_guard" or iname == "item_veil_of_discord" or iname == "item_crellas_crozier"
			if dodge_ok and fight.use_item(item, ctx) then
				log("item", iname, "while dodging")
				if not has_flag(Ability.GetBehavior(item, true) or 0, IMMEDIATE) then ext.resume_dodge(hero) end
				return
			end
		end
	end

	-- 2) Spells that don't stop the walk. A cast order takes the place of the dodger's move: the hero
	-- stands for the cast point and then stays put, while what it was walking out of is still coming
	-- (fifth test, 2026-12-09: Snakekiss, cast point 0.2, went off 0.1 s into dodger moves, "the
	-- projectile is still flying and he stops getting out of the way"). So: what the game runs without
	-- dropping the current order (IMMEDIATE), instant no-target ones, and a save when about to die; a
	-- self-cast that isn't immediate waits for the dodge to end (it is never long). Whatever does
	-- replace the walk is followed by the walk again (ext.resume_dodge).
	for _, ab in ipairs(fight.hero_spells(hero)) do
		-- live behaviour first (v2.4.2 script by another author), static data as the fallback
		local flags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab, true) or 0
		local info = fight.spell_info(ab)
		local cp = Ability.GetCastPoint(ab, true) or 0
		local immediate = has_flag(flags, IMMEDIATE)
		local no_turn = has_flag(flags, NO_TARGET) and (immediate or cp <= 0.05)
		local self_quick = info and ((info.kind == "save" and cp <= 0.22) or (info.kind == "self" and immediate))
		if info and ((no_turn and (info.kind == "around" or info.kind == "buff" or info.kind == "toggle")) or self_quick) then
			if fight.cast_spell(ab, ctx) then
				log("cast", Ability.GetName(ab), "while dodging")
				if not immediate then ext.resume_dodge(hero) end
				return
			end
		end
	end
end

-- sustain between fights, so the next pack starts on full health
function sustain(hero)
	-- Largo between fights: a hurt team gets the healing song, else out of the song (v2.4.2 script by another author)
	if hero_key(hero):lower():find("largo", 1, true) and fight.largo_idle(hero, TAG, ext.enabled()) then
		run.next_order = now() + 0.08
		return true
	end
	if not ui.items:Get() then return false end
	local ctx = fight.context(hero, {}, nil, TAG, ext.enabled())
	for _, item in ipairs(fight.items_in_order(hero, allowed_item)) do
		local spec, iname = fight.item_spec(item)
		if spec and spec.role == "heal" and fight.use_item(item, ctx) then
			log("sustain", iname)
			run.next_order = now() + 0.15
			return true
		end
	end
	return false
end
--#endregion

scope.hp_frac = hp_frac
scope.combat_step = combat_step
scope.fight_step = fight_step
scope.spot = spot
scope.crowd_weight = crowd_weight
scope.engage_limit = engage_limit
scope.sustain = sustain
scope.RING = RING
scope.closed_cost = closed_cost
scope.has_flag = has_flag
scope.NO_TARGET = NO_TARGET
scope.dodge_cast = dodge_cast
scope.mark_ground = mark_ground
end
