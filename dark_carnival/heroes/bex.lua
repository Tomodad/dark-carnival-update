return function(scope)
local origin, precious_ok, fight, dist = scope.origin, scope.precious_ok, scope.fight, scope.dist
local has, B_UNIT, B_POINT, B_NO_TARGET = scope.has, scope.B_UNIT, scope.B_POINT, scope.B_NO_TARGET
local ready, mark, Config, cast_route_ok = scope.ready, scope.mark, scope.Config, scope.cast_route_ok
local log, disabled, SILENCED, HEXED = scope.log, scope.disabled, scope.SILENCED, scope.HEXED
local lead = scope.lead

--#region Bex & Bogg (Dark Carnival Act II hero brain)
-- Exact ability names: bex_cosmic_horrors, bex_eldritch_grasp, bex_shriek, bex_shriek_stop,
-- bex_tendril (Scepter), bex_howling_mass (Ult), bex_engorge (Ult sub-ability).
-- Combo flow: Eldritch Grasp (on self/ally with most enemies in grab radius 425..575) ->
-- Tendril (dynamic PT/UT/NT) -> Cosmic Horrors (275u cluster) -> Howling Mass (ult in 650u) ->
-- Shriek (NO_TARGET in Howling Mass, POINT outside) -> Engorge (in Howling Mass, skips solo <=20% HP).
-- Plus auto-cancel Shriek via bex_shriek_stop when no enemies remain in range, HP <= 26%, or in hazard!
local bex_mem = { last_seen = 0, engorge_spit_at = 0, shriek_t = 0, shriek_dx = 0, shriek_dy = 0, shriek_mass = false }

local function bex_is_boss(u)
	if not u then return false end
	if u.hero then return true end
	if NPC.IsBoss and NPC.IsBoss(u.npc) then return true end
	local un = u.name
	if un and (un:find("_automaton$") or un:find("cogliacci", 1, true) or un:find("_boss_", 1, true)) then
		return true
	end
	return false
end

local function bex_get_ab(hero, base)
	return NPC.GetAbility(hero, base) or NPC.GetAbility(hero, base .. "_dc")
end

local function bex_in_mass(hero)
	local eng = bex_get_ab(hero, "bex_engorge")
	if eng and (Ability.GetLevel(eng) or 0) > 0 and not Ability.IsHidden(eng) then
		return true
	end
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if mn:find("howling", 1, true) then return true end
	end
	return false
end

local function bex_is_mad(npc)
	return NPC.HasModifier(npc, "modifier_bex_madness_mad")
		or NPC.HasModifier(npc, "modifier_bex_mad")
		or NPC.HasModifier(npc, "modifier_bex_mouth_of_madness_mad")
end

local function bex_allowed(ab, base, allow_fn)
	local nm = ab and Ability.GetName(ab) or base
	if allow_fn then
		if allow_fn(nm) == false or allow_fn(base) == false then return false end
		return true
	end
	local ok1, v1 = pcall(Config.ReadInt, "dc_combo", "spell:" .. nm, 1)
	if ok1 and v1 == 0 then return false end
	if nm ~= base then
		local ok2, v2 = pcall(Config.ReadInt, "dc_combo", "spell:" .. base, 1)
		if ok2 and v2 == 0 then return false end
	end
	return true
end

-- Auto-cancel Bex's Shriek channel if targets left range/cone, HP is critical, or standing inside a boss hazard
function fight.bex_check_shriek_stop(hero, units, tag, push, danger_fn)
	if not hero or not Entity.IsAlive(hero) then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("bex", 1, true) then return false end
	if not NPC.IsChannellingAbility(hero) then return false end
	local stop = bex_get_ab(hero, "bex_shriek_stop")
	if not stop or Ability.IsHidden(stop) or not ready(hero, stop) then return false end
	local hx, hy = origin(hero)
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	local in_hazard = danger_fn and (danger_fn(hx, hy) or 0) > 0
	if hp <= 0.26 or in_hazard then
		Ability.CastNoTarget(stop, false, push == true, true, tag or "dc_bex")
		mark(stop)
		log("bex: shriek_stop (danger/low hp=" .. string.format("%.0f%%", hp * 100) .. ")")
		return true
	end
	local dt = GameRules.GetGameTime() - (bex_mem.shriek_t or 0)
	if dt >= 0 and dt < 0.35 then return false end
	local mass_now = bex_in_mass(hero) or bex_mem.shriek_mass
	local cnt = 0
	if units then
		if mass_now then
			for i = 1, #units do
				local u = units[i]
				if not u.immune and dist(hx, hy, u.x, u.y) <= 570 then cnt = cnt + 1 end
			end
		else
			local fdx, fdy = 0, 0
			local ok_r, rot = pcall(Entity.GetRotation, hero)
			if ok_r and rot and rot.GetForward then
				local ok_f, fwd = pcall(rot.GetForward, rot)
				if ok_f and fwd then
					local fl = math.sqrt((fwd.x or 0) * (fwd.x or 0) + (fwd.y or 0) * (fwd.y or 0))
					if fl > 0.01 then fdx, fdy = fwd.x / fl, fwd.y / fl end
				end
			end
			if fdx == 0 and fdy == 0 then
				fdx, fdy = bex_mem.shriek_dx or 0, bex_mem.shriek_dy or 0
			end
			local has_dir = (fdx ~= 0 or fdy ~= 0)
			for i = 1, #units do
				local u = units[i]
				if not u.immune then
					local rx, ry = u.x - hx, u.y - hy
					local d = math.sqrt(rx * rx + ry * ry)
					if d <= 880 then
						if not has_dir or d <= 220 then
							cnt = cnt + 1
						else
							local along = rx * fdx + ry * fdy
							local side = math.abs(rx * fdy - ry * fdx)
							if along >= -40 and along <= 880 and side <= 260 + (u.hull or 24) * 0.5 then
								cnt = cnt + 1
							end
						end
					end
				end
			end
		end
	end
	if cnt == 0 then
		Ability.CastNoTarget(stop, false, push == true, true, tag or "dc_bex")
		mark(stop)
		log("bex: shriek_stop (cnt=0 hp=" .. string.format("%.0f%%", hp * 100) .. ")")
		return true
	end
	return false
end

-- Dedicated Bex & Bogg combat step. Returns "cast", cast_point_delay OR false.
function fight.bex_step(hero, ctx, allow_fn)
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("bex", 1, true) then return false end
	if ctx.dodge_only or not ctx.units or #ctx.units == 0 then return false end
	if NPC.HasState(hero, SILENCED) or NPC.IsStunned(hero) or NPC.HasState(hero, HEXED) then return false end
	local t = GameRules.GetGameTime()
	if bex_mem.last_seen > t + 30 then
		bex_mem.engorge_spit_at, bex_mem.shriek_t, bex_mem.shriek_dx, bex_mem.shriek_dy, bex_mem.shriek_mass = 0, 0, 0, 0, false
	end
	bex_mem.last_seen = t

	local hx, hy = origin(hero)
	local hz = Entity.GetAbsOrigin(hero).z
	local units = ctx.units
	local bonus = NPC.GetCastRangeBonus(hero) or 0
	local push = ctx.push == true
	local mass = bex_in_mass(hero)

	local function count_in(px, py, rad, delay)
		local n, score = 0, 0
		for i = 1, #units do
			if dist(px,py,units[i].x+units[i].vx*(delay or 0),units[i].y+units[i].vy*(delay or 0)) <= rad then
				n = n + 1
				score = score + (units[i].weight or 1)
			end
		end
		return n, score
	end

	-- 1) Eldritch Grasp: anchor on self or ally surrounded by the most enemies (exact grab radius 425/475/525/575)
	local grasp = bex_get_ab(hero, "bex_eldritch_grasp")
	if grasp and bex_allowed(grasp, "bex_eldritch_grasp", allow_fn) and ready(hero, grasp) and fight.cast_window(grasp, ctx) then
		local glvl = math.max(1, math.min(4, Ability.GetLevel(grasp) or 1))
		local grab_r = ({425, 475, 525, 575})[glvl] or 575
		local cr = math.max(Ability.GetCastRange(grasp) or 700, 700) + bonus
		local delay=Ability.GetCastPoint(grasp,false) or 0
		local anchor, best_n, best_sc = hero, count_in(hx,hy,grab_r,delay)
		local team = Entity.GetTeamNum(hero)
		local ok_r, allies = pcall(Heroes.InRadius, Vector(hx, hy, hz), cr + 25, team, Enum.TeamType.TEAM_FRIEND, true, true)
		if ok_r and type(allies) == "table" then
			for i = 1, #allies do
				local a = allies[i]
				if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) then
					local ap = Entity.GetAbsOrigin(a)
					if dist(hx, hy, ap.x, ap.y) <= cr + 25 then
						local n,sc=count_in(ap.x,ap.y,grab_r,delay)
						if sc > best_sc then anchor, best_n, best_sc = a, n, sc end
					end
				end
			end
		end
		if best_n >= 2 or best_sc >= 2.5 or (best_n >= 1 and ctx.big) then
			if not cast_route_ok(ctx.tag, grasp, Entity.GetAbsOrigin(anchor)) then return false end
			Ability.CastTarget(grasp, anchor, false, push, true, ctx.tag)
			mark(grasp)
			return "cast", (Ability.GetCastPoint(grasp, true) or 0.2)
		end
	end

	-- 2) Tendril from Beyond (Aghanim's Scepter): dynamically handles POINT / UNIT / NO_TARGET
	local tendril = bex_get_ab(hero, "bex_tendril")
	if tendril and bex_allowed(tendril, "bex_tendril", allow_fn) and ready(hero, tendril) and fight.cast_window(tendril, ctx) then
		local tr = math.max(Ability.GetCastRange(tendril) or 900, 900) + bonus
		local u = fight.best_unit(hx, hy, units, tr, 0, ctx.focus, true)
		if u and dist(hx, hy, u.x, u.y) <= tr + 40 then
			local b = Ability.GetBehavior(tendril, false) or Ability.GetBehavior(tendril) or 0
			if has(b, B_POINT) and not has(b, B_NO_TARGET) then
				local x,y=lead(u,hx,hy,Ability.GetCastPoint(tendril,false) or 0.2)
				local pos=Vector(x,y,u.z or hz)
				if dist(hx,hy,x,y)>tr or not cast_route_ok(ctx.tag,tendril,pos) then return false end
				if Ability.CastPosition(tendril,pos,false,push,true,ctx.tag)==false then return false end
			elseif has(b, B_UNIT) and not has(b, B_NO_TARGET) then
				if not cast_route_ok(ctx.tag, tendril, Entity.GetAbsOrigin(u.npc)) then return false end
				if Ability.CastTarget(tendril,u.npc,false,push,true,ctx.tag)==false then return false end
			else
				if Ability.CastNoTarget(tendril,false,push,true,ctx.tag)==false then return false end
			end
			mark(tendril)
			return "cast", (Ability.GetCastPoint(tendril, true) or 0.2)
		end
	end

	-- 3) Cosmic Horrors (275u cluster root + horror spawns)
	local horrors = bex_get_ab(hero, "bex_cosmic_horrors")
	if horrors and bex_allowed(horrors, "bex_cosmic_horrors", allow_fn) and ready(hero, horrors) and fight.cast_window(horrors, ctx) then
		local hr = math.max(Ability.GetCastRange(horrors) or 800, 750) + bonus
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 275, hr, Ability.GetCastPoint(horrors, false) or 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or (hits >= 1 and (ctx.big or ctx.mana >= 0.35))) then
			if not cast_route_ok(ctx.tag, horrors, Vector(x, y, hz)) then return false end
			Ability.CastPosition(horrors, Vector(x, y, hz), false, push, true, ctx.tag)
			mark(horrors)
			return "cast", (Ability.GetCastPoint(horrors, true) or 0.2)
		end
	end

	-- 4) The Howling Mass (Ultimate transformation — fires on bosses, enemy heroes, or 3+ mobs within 650u)
	if not mass then
		local ult = bex_get_ab(hero, "bex_howling_mass")
		if ult and bex_allowed(ult, "bex_howling_mass", allow_fn) and ready(hero, ult) and fight.cast_window(ult, ctx) then
			local n_ult, sc_ult = count_in(hx, hy, 650)
			if (n_ult >= 3 or (n_ult >= 1 and (ctx.heroes or 0) >= 1) or (n_ult >= 1 and sc_ult >= 3.0)) and precious_ok(ctx) then
				Ability.CastNoTarget(ult, false, push, true, ctx.tag)
				mark(ult)
				return "cast", (Ability.GetCastPoint(ult, true) or 0.2) + 0.45
			end
		end
	end

	-- 5) Shriek of Shuggoth: NO_TARGET inside Howling Mass (540u AoE), directional 4s channel POINT outside (~800u beam)
	-- Never waste Shriek on 1-2 lonely normal creeps or dying trash; require a real pack, elite+pack, or actual boss/hero IN the Shriek area.
	local shriek = bex_get_ab(hero, "bex_shriek")
	if shriek and bex_allowed(shriek, "bex_shriek", allow_fn) and ready(hero, shriek) and fight.cast_window(shriek, ctx) then
		local b = Ability.GetBehavior(shriek, false) or Ability.GetBehavior(shriek) or 0
		if mass or (has(b, B_NO_TARGET) and not has(b, B_POINT)) then
			local cnt, solid, bosses, elites, max_elite_hp = 0, 0, 0, 0, 0
			for i = 1, #units do
				local u = units[i]
				if not u.immune and dist(hx, hy, u.x, u.y) <= 540 then
					local uhp = u.hp or 0
					local umax = math.max(1, Entity.GetMaxHealth(u.npc) or 1)
					local upct = uhp / umax
					local is_b = bex_is_boss(u)
					cnt = cnt + 1
					if is_b or uhp >= 220 or upct >= 0.35 then solid = solid + 1 end
					if is_b and (uhp >= 350 or upct >= 0.15) then
						bosses = bosses + 1
					elseif u.big and not is_b and (uhp >= 450 or upct >= 0.25) then
						elites = elites + 1
						if uhp > max_elite_hp then max_elite_hp = uhp end
					end
				end
			end
			local ok_mass = bosses >= 1
				or (cnt >= 3 and solid >= 2)
				or (elites >= 1 and (cnt >= 2 or max_elite_hp >= 1200))
			if ok_mass then
				bex_mem.shriek_t = t
				bex_mem.shriek_dx, bex_mem.shriek_dy = 0, 0
				bex_mem.shriek_mass = true
				Ability.CastNoTarget(shriek, false, push, true, ctx.tag)
				mark(shriek)
				return "cast", (Ability.GetCastPoint(shriek, true) or 0.2)
			end
		else
			-- Don't root ourselves in a 4s channel if HP is low or critically low while kiting
			local my_hp = ctx.hp or 1
			if my_hp > 0.28 and not ctx.dodge_pending and (my_hp > 0.36 or not ctx.kiting) then
				local sr = math.min(math.max(Ability.GetCastRange(shriek) or 800, 750) + bonus, 860)
				local eff_len = sr - 60
				local half_w = 140
				local lead = 0.35
				local max_r2 = (eff_len + 100) * (eff_len + 100)
				local pxs, pys, hws, u_solid, u_boss, u_elite, u_locked = {}, {}, {}, {}, {}, {}, {}
				local m, cx, cy = 0, 0, 0
				for i = 1, #units do
					local u = units[i]
					if not u.immune then
						local ux, uy = u.x - hx, u.y - hy
						if (ux * ux + uy * uy) <= max_r2 then
							local px = u.x + (u.vx or 0) * lead
							local py = u.y + (u.vy or 0) * lead
							local uhp = u.hp or 0
							local umax = math.max(1, Entity.GetMaxHealth(u.npc) or 1)
							local upct = uhp / umax
							local is_b = bex_is_boss(u)
							m = m + 1
							pxs[m], pys[m] = px, py
							hws[m] = half_w + (u.hull or 24) * 0.5
							u_solid[m] = is_b or uhp >= 220 or upct >= 0.35
							u_boss[m] = is_b and (uhp >= 350 or upct >= 0.15)
							u_elite[m] = (not is_b) and u.big and (uhp >= 450 or upct >= 0.25)
							u_locked[m] = disabled(u.npc) or bex_is_mad(u.npc)
							cx, cy = cx + px, cy + py
						end
					end
				end
				if m > 0 then
					-- Test each candidate enemy direction plus the pack centroid direction
					local cands = m
					if m >= 2 then
						cands = m + 1
						pxs[cands], pys[cands] = cx / m, cy / m
					end
					local best_sc, best_dx, best_dy = -1, 0, 0
					local best_hits, best_solid, best_bosses, best_elites = 0, 0, 0, 0
					local seen_bin = {}
					for i = 1, cands do
						local rdx, rdy = pxs[i] - hx, pys[i] - hy
						local d = math.sqrt(rdx * rdx + rdy * rdy)
						if d > 1 and d <= sr then
							local bin = math.floor(math.atan(rdy, rdx) * 18)
							if i == cands or not seen_bin[bin] then
								seen_bin[bin] = true
								local dx, dy = rdx / d, rdy / d
								local sc, hits, solid, bosses, elites = 0, 0, 0, 0, 0
								for j = 1, m do
									local rx, ry = pxs[j] - hx, pys[j] - hy
									local along = rx * dx + ry * dy
									if along >= 0 and along <= eff_len then
										local side = math.abs(rx * dy - ry * dx)
										local hw = hws[j]
										if side <= hw then
											hits = hits + 1
											local w = u_solid[j] and 2.0 or 0.4
											if u_solid[j] then solid = solid + 1 end
											if u_boss[j] then
												bosses = bosses + 1
												w = w + 5.0
											elseif u_elite[j] then
												elites = elites + 1
												w = w + 2.0
											end
											w = w + (1 - side / hw) * 0.45
											if along <= eff_len * 0.82 then w = w + 0.35 end
											if u_locked[j] then w = w + 0.6 end
											sc = sc + w
										end
									end
								end
								if sc > best_sc then
									best_sc, best_dx, best_dy = sc, dx, dy
									best_hits, best_solid, best_bosses, best_elites = hits, solid, bosses, elites
								end
							end
						end
					end
					local ok_beam = best_bosses >= 1
						or (best_hits >= 4 and best_solid >= 2)
						or (best_hits >= 3 and best_solid >= 3)
						or (best_elites >= 1 and best_hits >= 2 and best_solid >= 2)
					if ok_beam and best_sc > 0 then
						local aim_d = math.min(500, eff_len)
						bex_mem.shriek_t = t
						bex_mem.shriek_dx, bex_mem.shriek_dy = best_dx, best_dy
						bex_mem.shriek_mass = false
						if not cast_route_ok(ctx.tag, shriek, Vector(hx + best_dx * aim_d, hy + best_dy * aim_d, hz)) then return false end
						Ability.CastPosition(shriek, Vector(hx + best_dx * aim_d, hy + best_dy * aim_d, hz), false, push, true, ctx.tag)
						mark(shriek)
						return "cast", (Ability.GetCastPoint(shriek, true) or 0.2)
					end
				end
			end
		end
	end

	-- 6) Engorge (only inside Howling Mass, 360u radius; never swallow a solo low-HP <= 20% target since it turns invulnerable!)
	if mass then
		local eng = bex_get_ab(hero, "bex_engorge")
		if eng and bex_allowed(eng, "bex_engorge", allow_fn) and ready(hero, eng) and fight.cast_window(eng, ctx) then
			local near_e = {}
			for i = 1, #units do
				if dist(hx, hy, units[i].x, units[i].y) <= 360 then
					near_e[#near_e + 1] = units[i]
				end
			end
			local ok_eat = #near_e >= 2
			if #near_e == 1 then
				local u = near_e[1]
				local uhp_pct = (u.hp or 0) / math.max(1, Entity.GetMaxHealth(u.npc) or 1)
				ok_eat = (u.hero or u.big) and uhp_pct > 0.22
			end
			if ok_eat then
				Ability.CastNoTarget(eng, false, push, true, ctx.tag)
				mark(eng)
				return "cast", (Ability.GetCastPoint(eng, true) or 0.15)
			end
		end
	end

	return false
end

fight.bex_is_mad = bex_is_mad
--#endregion

function scope.reset_bex()
	bex_mem.last_seen, bex_mem.engorge_spit_at, bex_mem.shriek_t, bex_mem.shriek_dx, bex_mem.shriek_dy, bex_mem.shriek_mass = 0, 0, 0, 0, 0, false
end
end
