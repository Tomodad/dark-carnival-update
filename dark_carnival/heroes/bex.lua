return function(scope)
local Config = scope.Config
local fight, ready, origin, mark = scope.fight, scope.ready, scope.origin, scope.mark
local log, dist, SILENCED, HEXED = scope.log, scope.dist, scope.SILENCED, scope.HEXED
local cast_route_ok, has, B_POINT, B_NO_TARGET = scope.cast_route_ok, scope.has, scope.B_POINT, scope.B_NO_TARGET
local B_UNIT, precious_ok, disabled, sent = scope.B_UNIT, scope.precious_ok, scope.disabled, scope.sent
local chakram_spot, inv_reset_mem, shell_mem, MUTED = scope.chakram_spot, scope.inv_reset_mem, scope.shell_mem, scope.MUTED
local item_is_active, gate, cast_friendly_item, cast_point = scope.item_is_active, scope.gate, scope.cast_friendly_item, scope.cast_point
local fighting_range, circle_score, worth, special = scope.fighting_range, scope.circle_score, scope.worth, scope.special
local attack_damage, ROLE_RANK, clone_spell, B_TOGGLE = scope.attack_damage, scope.ROLE_RANK, scope.clone_spell, scope.B_TOGGLE
local B_HIDDEN, CHAKRAMS, __hero_channel_like, motion = scope.B_HIDDEN, scope.CHAKRAMS, scope.__hero_channel_like, scope.motion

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
				if not cast_route_ok(ctx.tag, tendril, Vector(u.x, u.y, u.z or hz)) then return false end
				Ability.CastPosition(tendril, Vector(u.x, u.y, u.z or hz), false, push, true, ctx.tag)
			elseif has(b, B_UNIT) and not has(b, B_NO_TARGET) then
				if not cast_route_ok(ctx.tag, tendril, Entity.GetAbsOrigin(u.npc)) then return false end
				Ability.CastTarget(tendril, u.npc, false, push, true, ctx.tag)
			else
				Ability.CastNoTarget(tendril, false, push, true, ctx.tag)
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

fight.brain_resets[1] = function()
	for id in pairs(sent) do sent[id] = nil end
	for id in pairs(chakram_spot) do chakram_spot[id] = nil end
	inv_reset_mem(0)
	bex_mem.last_seen, bex_mem.engorge_spit_at, bex_mem.shriek_t, bex_mem.shriek_dx, bex_mem.shriek_dy, bex_mem.shriek_mass = 0, 0, 0, 0, 0, false
	shell_mem.self_at, shell_mem.ally, shell_mem.last_seen = -99, {}, 0
end
--#endregion

-- the ultimate (or any long cooldown) is down, so Refresher gets it back
local function refresh_worth(hero)
	for i = 0, 5 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and Ability.IsUltimate(ab) and Ability.GetLevel(ab) > 0 and Ability.GetCooldown(ab) > 10 then return true end
	end
	return false
end

-- Use one item from the shared table (or an auto-inferred active mode item). True when an order went out.
---@param item CAbility
---@param ctx CarnivalFightCtx
---@return boolean
function fight.use_item(item, ctx)
	local hero = ctx.hero
	local spec, name = fight.item_spec(item)
	-- Do not silence spell-dependent heroes even if a mask was acquired manually.
	if name=="item_mask_of_madness" or name=="item_dc_mask_of_madness" then
		local unit=NPC.GetUnitName(hero) or ""
		if unit:find("venomancer",1,true) or unit:find("snapfire",1,true) then return false end
	end
	if not spec or NPC.HasState(hero, MUTED) or not Ability.IsCastable(item, NPC.GetMana(hero)) then return false end
	local active, beh = item_is_active(item)
	if not active then return false end
	local idx = Entity.GetIndex(item)
	local last = sent[idx]
	if last then
		local dt = GameRules.GetGameTime() - last
		if dt < 0 then sent[idx] = nil elseif dt < 0.5 then return false end
	end
	if spec.role == "heal" then
		if not gate(spec, ctx, nil, item) then return false end
		return cast_friendly_item(item, beh, ctx, spec.when == "sustain_hp" or spec.when == "team_hurt")
	end
	if #ctx.units == 0 then return false end
	local hx, hy = origin(hero)
	local target = ctx.focus or fight.best_unit(hx, hy, ctx.units, 99999, 0, nil, false)
	if not gate(spec, ctx, target, item) then return false end
	local role = spec.role
	local range = Ability.GetCastRange(item) + NPC.GetCastRangeBonus(hero)

	if role == "blink" then
		-- ESCAPE-ONLY (user: blinking face-first into the pack got the hero killed).
		-- Only while fleeing/kiting or on the brink of death; land on the far side of the enemy crowd,
		-- never toward it, and never on a contested landing zone. No forward-aggressive blinks, ever.
		local escape_mode = (ctx.kiting == true) or (ctx.trapped == true) or (ctx.hp or 1) <= 0.30
		if not escape_mode then return false end
		local sx, sy, sc = 0, 0, 0
		for _, u in ipairs(ctx.units) do
			local d2 = dist(hx, hy, u.x, u.y)
			if d2 < 950 then sx, sy, sc = sx + u.x, sy + u.y, sc + 1 end
		end
		if sc == 0 then return false end
		local cx, cy = sx / sc, sy / sc
		local away = math.atan(hy - cy, hx - cx)
		local blink_range = math.max(Ability.GetLevelSpecialValueFor(item, "blink_range", 1), 1200)
		local hop = math.min(blink_range, 1150)
		local x, y = hx + math.cos(away) * hop, hy + math.sin(away) * hop
		local contested = 0
		for _, u in ipairs(ctx.units) do
			if dist(x, y, u.x, u.y) < 550 then contested = contested + 1 end
		end
		if contested >= 2 then return false end
		return cast_point(item, x, y, ctx)
	elseif role == "toggle" then
		if Ability.GetToggleState(item) then return false end
		local iname = Ability.GetName(item) or ""
		if iname == "item_armlet" or iname == "item_berserkers_sabatons" then
			-- Yield toggling to any active external Armlet Abuse script
			if fight.ext_armlet_active and fight.ext_armlet_active(iname) then return false end
			if (ctx.hp or 1) < 0.22 then return false end
			if not target or dist(hx, hy, target.x, target.y) > math.max(fighting_range(ctx), 750) then return false end
		elseif iname == "item_revenants_brooch" then
			if (ctx.mana or 1) < 0.22 then return false end
		end
		Ability.Toggle(item, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif spec.when == "necronomicon" then
		-- The gate already checked nearby targets. A distant focus must not veto a local wave.
		return cast_friendly_item(item, beh, ctx, false)
	elseif role == "buff" or role == "self" then
		local max_d = (spec.when == "hurt" or ctx.hp < 0.65) and 1200 or math.max(fighting_range(ctx), 950)
		if not target or dist(hx, hy, target.x, target.y) > max_d then return false end
		return cast_friendly_item(item, beh, ctx, role == "self" and (spec.when == "hurt" or spec.when == "danger"))
	elseif role == "aoe" then
		local radius = spec.key and Ability.GetLevelSpecialValueFor(item, spec.key, 1) or 0
		if radius <= 0 then radius = 500 end
		local score, hits = circle_score(ctx.units, hx, hy, radius, 0)
		if not worth(score, hits, ctx) then return false end
		if has(beh, B_POINT) and not has(beh, B_NO_TARGET) then
			local x, y = fight.best_circle(hx, hy, ctx.units, math.max(radius, 180), math.max(range, 250), 0, ctx.focus)
			return x ~= nil and cast_point(item, x, y, ctx)
		end
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif role == "ground" then
		local radius = math.max((spec.key and Ability.GetLevelSpecialValueFor(item, spec.key, 1)) or special(item, {"radius", "area_of_effect", "impact_radius"}), 180)
		local x, y, score, hits = fight.best_circle(hx, hy, ctx.units, radius, math.max(range, 250), 0, ctx.focus)
		if not x or not worth(score, hits, ctx) then return false end
		return cast_point(item, x, y, ctx)
	elseif role == "midas" then
		local best_u, best_hp = nil, -1
		local lim = math.max(range, 550) + 120
		for _, c in ipairs(ctx.units) do
			if not c.big and not c.hero and not c.immune and dist(hx, hy, c.x, c.y) <= lim and (c.hp or 0) > best_hp then
				best_u, best_hp = c, c.hp or 0
			end
		end
		if not best_u then return false end
		if not cast_route_ok(ctx.tag, item, Entity.GetAbsOrigin(best_u.npc)) then return false end
		Ability.CastTarget(item, best_u.npc, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif role == "disable" or role == "nuke" or role == "pull" then
		-- Mode-reworked items like item_dc_minotaur_horn may be NO_TARGET self-buffs instead of unit disables
		if has(beh, B_NO_TARGET) and not has(beh, B_UNIT) then
			if not target or dist(hx, hy, target.x, target.y) > math.max(fighting_range(ctx), 950) then return false end
			Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
			mark(item)
			return true
		end
		---@type table?
		local u = target
		if role ~= "nuke" and not (u and (u.big or u.hero)) then
			-- lockdown items are for the dangerous ones; find one in reach
			u = nil
			for _, c in ipairs(ctx.units) do
				if c.big and (not u or c.weight > u.weight) then u = c end
			end
		end
		if not u or u.immune or dist(hx, hy, u.x, u.y) > range + 150 then return false end
		-- don't stack a lockdown on one that is already locked down or Mad (hitting their own team)
		if role == "disable" and (disabled(u.npc) or (u.hero and bex_is_mad(u.npc))) then return false end
		if role == "nuke" and not u.big and u.hp <= attack_damage(hero) * 1.2 then return false end
		if role == "pull" and dist(hx, hy, u.x, u.y) <= fighting_range(ctx) then return false end
		if not cast_route_ok(ctx.tag, item, Entity.GetAbsOrigin(u.npc)) then return false end
		Ability.CastTarget(item, u.npc, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	elseif role == "refresh" then
		if not ctx.big or not refresh_worth(hero) then return false end
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		mark(item)
		return true
	end
	return false
end

-- The equipped items the caller allows, in the order a fight should use them.
---@param hero CHero
---@param allowed fun(name: string, spec?: table): boolean
---@return CAbility[]
function fight.items_in_order(hero, allowed)
	local list = {}
	for slot = 0, 5 do
		local item = NPC.GetItemByIndex(hero, slot)
		if item then
			local spec, name = fight.item_spec(item)
			if spec and name and allowed(name, spec) then
				list[#list + 1] = {item = item, rank = ROLE_RANK[spec.role] or 5, slot = slot}
			end
		end
	end
	-- Also check neutral item slot (16) for activatable neutral relics/items (e.g. Loomkeeper's Chausses / Shukuchi)
	local neutral = NPC.GetItemByIndex(hero, 16)
	if neutral then
		local spec, name = fight.item_spec(neutral)
		if spec and name and allowed(name, spec) then
			list[#list + 1] = {item = neutral, rank = ROLE_RANK[spec.role] or 5, slot = 16}
		end
	end
	table.sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.slot < b.slot
	end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.item end
	return out
end

-- Spells the hero can actually press, in slot order (talents, stat bonus and the event toys are skipped).
---@param hero CHero
---@return CAbility[]
-- Universal combo press order for EVERY hero:
--   2 = summons/clones, 3 = defensive buffs/saves/shells, 4 = debuffs & setups (Vacuum/Maledict/Ancient Seal/Boomerang/Gale/Plague/Call),
--   5 = single-target nukes/lockdowns, 6 = AoE/ground bursts, 7-8 = heavy ultimates.
function fight.combo_order(hero)
	local idx = Entity.GetIndex(hero)
	local tc = os.clock()
	local c = fight._combo_order
	if c and c.idx == idx and tc < c.until_t then return c.out end
	local raw = fight.hero_spells(hero)
	local scored = {}
	for i, ab in ipairs(raw) do
		local summon = clone_spell(ab)
		local info = fight.spell_info(ab)
		local kind = info and info.kind or nil
		local ab_nm = (Ability.GetName(ab) or ""):lower()
		local is_debuff = ab_nm:find("maledict", 1, true)
			or ab_nm:find("ancient_seal", 1, true)
			or ab_nm:find("vacuum", 1, true)
			or ab_nm:find("hunters_boomerang", 1, true)
			or ab_nm:find("venomous_gale", 1, true)
			or ab_nm:find("noxious_plague", 1, true)
			or ab_nm:find("gladiators_unite", 1, true)
			or ab_nm:find("berserkers_call", 1, true)
			or ab_nm:find("lil_shredder", 1, true)
			or ab_nm:find("solar_flare", 1, true)
			or ab_nm:find("the_calling", 1, true)
			or ab_nm:find("spectral_blast", 1, true)
			or ab_nm:find("amplify_damage", 1, true)
			or ab_nm:find("decrepify", 1, true)
			or ab_nm:find("radiant_bind", 1, true)
			or ab_nm:find("cosmic_horrors", 1, true)
		local phase
		if summon then
			phase = 2 -- clones fight on their own from the first second; cast them first, even the R-slot one
		elseif kind == "save" or kind == "self" or kind == "buff" or kind == "shell" or kind == "toggle" or kind == "chakra" then
			phase = 3
		elseif is_debuff then
			phase = 4 -- debuffs & setups strictly BEFORE nukes and damage ultimates
		elseif kind == "unit" or kind == "edict" or kind == "flames" then
			phase = 5
		elseif kind == "around" or kind == "ground" or kind == "line" then
			phase = 6
		else
			phase = 5
		end
		-- Transformation/buff/setup ults stay early; pure damage ults fire after debuffs
		if Ability.IsUltimate(ab) and not summon and kind ~= "buff" and not is_debuff then phase = phase + 2 end
		scored[#scored + 1] = {ab = ab, phase = phase, i = i}
	end
	table.sort(scored, function(a, b)
		if a.phase ~= b.phase then return a.phase < b.phase end
		return a.i < b.i
	end)
	local flat = {}
	for _, e in ipairs(scored) do flat[#flat + 1] = e.ab end
	fight._combo_order = {idx = idx, until_t = tc + 0.5, out = flat}
	return flat
end

function fight.hero_spells(hero)
	local idx = Entity.GetIndex(hero)
	local tc = os.clock()
	local c = fight._hspells
	if c and c.idx == idx and tc < c.until_t then return c.out end
	local out = {}
	for i = 0, 23 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and (not Entity.IsAbility or (pcall(Entity.IsAbility, ab) and Entity.IsAbility(ab))) then
			local ok_n, name = pcall(Ability.GetName, ab)
			if ok_n and type(name) == "string" and not name:find("^special_bonus") and not name:find("^seasonal_") and not Ability.IsAttributes(ab) and not fight.skipped(name)
				and not (Ability.IsInnate(ab) and Ability.IsHidden(ab)) then
				-- Use dynamic runtime behavior (`from_static_data = false`) so souvenirs/affixes that turn a static
				-- passive (e.g. Axe's Counter Helix 3rd skill!) into an active pressable spell are detected & cast!
				local dflags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab) or 0
				local has_active = has(dflags, B_NO_TARGET) or has(dflags, B_POINT) or has(dflags, B_UNIT) or has(dflags, B_TOGGLE)
				local is_pass = Ability.IsPassive(ab, false) and not has_active
				if not is_pass and (not has(dflags, B_HIDDEN) or not Ability.IsHidden(ab)) then
					out[#out + 1] = ab
				end
			end
		end
	end
	fight._hspells = {idx = idx, until_t = tc + 0.2, out = out}
	return out
end


-- Only track our own launches. A subsequent manual launch takes ownership.
function fight.manual_chakram(ability)
	if next(chakram_spot) and ability then
		local ok, name = pcall(Ability.GetName, ability)
		if ok and name then chakram_spot[name] = nil end
	end
end

local function recall_reason(hero, saw, t)
	local chain = NPC.GetAbility(hero, "shredder_timber_chain_dc") or NPC.GetAbility(hero, "shredder_timber_chain")
	local reserve = chain and Ability.GetLevel(chain) > 0 and (Ability.GetManaCost(chain) or 0) or 0
	if NPC.GetMana(hero) <= math.max(NPC.GetMaxMana(hero)*0.15, reserve) then return "mana" end
	local hx, hy = origin(hero)
	local pos = saw.pos
	if dist(hx, hy, pos.x, pos.y) > 1100 then return "range" end
	if t < saw.land then return end
	local useful = false
	for _, u in ipairs(fight.enemies(hero, pos, saw.radius + 64)) do
		if u.visible ~= false and not u.decoy and not u.attack_only and not u.immune
			and dist(pos.x, pos.y, u.x, u.y) <= saw.radius + math.min(64, (u.hull or 24) * 0.5) then
			if u.big or u.hero then return end
			useful = true
		end
	end
	if not useful then return "empty" end
	if t - saw.land >= 6 then return "reposition" end
end

function fight.recall_chakram(hero, tag, push, moving)
	if not next(chakram_spot) then return false end
	local t = GameRules.GetGameTime()
	for _, pair in ipairs(CHAKRAMS) do
		local saw = chakram_spot[pair[1]]
		if saw and (saw.owner ~= hero or t < saw.at) then
			chakram_spot[pair[1]] = nil
		elseif saw then
			local back = NPC.GetAbility(hero, pair[2])
			if not back or Ability.IsHidden(back) then
				-- The return button can appear late. After a launch, wait for the swap.
				if (back and saw.visible) or t > saw.land + 3 then chakram_spot[pair[1]] = nil end
			else
				saw.visible = true
				-- Return is a sub-ability. Its displayed level need not match the ultimate.
				if t >= saw.retry and (not moving or (Ability.GetCastPoint(back, false) or 0) <= 0.03)
					and (not Ability.IsActivated or Ability.IsActivated(back))
					and Ability.IsCastable(back, NPC.GetMana(hero)) then
					local reason = recall_reason(hero, saw, t)
					if reason then
						-- An order can be cancelled by the next step. Keep tracking until the button hides.
						saw.retry = t + 0.45
						if Ability.CastNoTarget(back, false, push == true, true, tag) ~= false then
							mark(back)
							return true, pair[1], reason
						end
					end
				end
			end
		end
	end
	return false
end

---@param hero CHero
---@return boolean
function fight.busy(hero)
	if __hero_channel_like(hero) then return true end
	if NPC.HasModifier(hero, "modifier_spirit_breaker_charge_of_darkness") then return true end
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and (not Entity.IsAbility or (pcall(Entity.IsAbility, ab) and Entity.IsAbility(ab))) and Ability.IsInAbilityPhase(ab) then return true end
	end
	return false
end

fight.dist = dist
fight.origin = origin
fight.motion = motion
--#endregion
end
