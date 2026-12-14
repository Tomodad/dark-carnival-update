return function(scope)
local fight, ready, origin, dist = scope.fight, scope.ready, scope.origin, scope.dist
local mark, has, B_NO_TARGET, cast_route_ok = scope.mark, scope.has, scope.B_NO_TARGET, scope.cast_route_ok
local cast_point, cast_vector, SILENCED, B_AUTOCAST = scope.cast_point, scope.cast_vector, scope.SILENCED, scope.B_AUTOCAST
local MAGIC_IMMUNE, log, rd = scope.MAGIC_IMMUNE, scope.log, scope.rd

--#region Hero Brains Core
-- Shared helpers, generic AutoCast enforcer, 60 Hz channel-cancel safety guard, controllable
-- summon/clone micro dispatcher, and hero brain registry (all 32 Dark Carnival Act 2 heroes
-- live in modular files 11..16 with zero extra top-level locals).
local hb = {
	DISPATCH = {},
	vac_x = nil, vac_y = nil, vac_t = -99,
	acorn_x = nil, acorn_y = nil, acorn_t = -99,
	ward_x = nil, ward_y = nil, ward_t = -99,
	shrap_x = nil, shrap_y = nil, shrap_t = -99,
	mine_x = nil, mine_y = nil, mine_t = -99,
	stance_t = -99,
	last_ac_t = -99,
	last_cane_t = -99,
	chan_stop_t = -99,
	arctic_ff_t = -99,
	arctic_steer_t = -99,
	clone_micro_t = -99,
	clone_atk_t = -99,
	clone_target = {},
	clone_busy_until = {},
	aw_rune_spawn_t = -99,
	aw_mf_cast_t = -99,
	aw_main_sw_t = -99,
	aw_fields = {},
	summon_micro_t = -99,
	summon_target = {},
	troll_hatchet_t = -99,
}

function hb.reset()
	hb.ship=nil
	hb.tide_hit,hb.tide_charged=nil,nil
	hb.vac_x, hb.vac_y, hb.vac_t = nil, nil, -99
	hb.acorn_x, hb.acorn_y, hb.acorn_t = nil, nil, -99
	hb.ward_x, hb.ward_y, hb.ward_t = nil, nil, -99
	hb.shrap_x, hb.shrap_y, hb.shrap_t = nil, nil, -99
	hb.mine_x, hb.mine_y, hb.mine_t = nil, nil, -99
	hb.stance_t = -99
	hb.last_ac_t = -99
	hb.last_cane_t = -99
	hb.chan_stop_t = -99
	hb.arctic_ff_t = -99
	hb.arctic_steer_t = -99
	hb.clone_micro_t = -99
	hb.clone_atk_t = -99
	hb.clone_target = {}
	hb.clone_busy_until = {}
	hb.aw_rune_spawn_t = -99
	hb.aw_mf_cast_t = -99
	hb.aw_main_sw_t = -99
	hb.aw_fields = {}
	fight.aw_rune_spawn_t = nil
	fight.aw_field = nil
	fight.lc_arena = nil
	hb.summon_micro_t = -99
	hb.summon_target = {}
	hb.troll_hatchet_t = -99
	hb.medic_windup_t = -99
end

function hb.valid_ab(ab)
	if not ab then return false end
	if Entity.IsAbility then
		local ok, is_a = pcall(Entity.IsAbility, ab)
		if not (ok and is_a) then return false end
	end
	return true
end

function hb.find_ab(hero, names, allow_fn)
	for i = 1, #names do
		local ab = NPC.GetAbility(hero, names[i])
		if hb.valid_ab(ab) then
			if allow_fn and allow_fn(ab) == false then return nil end
			return ab
		end
	end
	return nil
end

function hb.ready_ok(hero, ab, ctx)
	if not ab or not ready(hero, ab) or fight.hold_damage(ab,ctx) then return false end
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	if ctx and ctx.max_cast_point and cp > ctx.max_cast_point then return false end
	return true, cp
end

function hb.ab_beh(ab)
	return Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab) or 0
end

function hb.ab_range(hero, ab, fallback)
	local base = Ability.GetCastRange(ab) or 0
	if base <= 0 then base = fallback or 0 end
	return base > 0 and (base + (NPC.GetCastRangeBonus(hero) or 0)) or 0
end

function hb.has_mod(hero, mod_name)
	return NPC.HasModifier(hero, mod_name)
end

function hb.enemies_in(units, px, py, r)
	local n, score = 0, 0
	local r2 = r * r
	for i = 1, #units do
		local u = units[i]
		local dx, dy = u.x - px, u.y - py
		if dx * dx + dy * dy <= r2 then
			n = n + 1
			score = score + (u.weight or 1)
		end
	end
	return n, score
end

function hb.best_ally(hero, rng, mode, units)
	local hx, hy = origin(hero)
	local team = Entity.GetTeamNum(hero)
	local all_h = fight.heroes()
	local best, best_v = nil, -99999
	for i = 1, #all_h do
		local a = all_h[i]
		if a ~= hero and Entity.IsAlive(a) and not Entity.IsDormant(a) and not NPC.IsIllusion(a)
			and Entity.GetTeamNum(a) == team and not NPC.HasState(a, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then
			local ax, ay = origin(a)
			local d = dist(hx, hy, ax, ay)
			if rng <= 0 or d <= rng then
				local ahp = Entity.GetHealth(a) / math.max(1, Entity.GetMaxHealth(a))
				if mode == "hurt" then
					local pressure = units and hb.enemies_in(units, ax, ay, 420) or 0
					local sc = (1.0 - ahp)*100 - d*0.003 + math.min(pressure,3)*2
					if ahp <= 0.30 then sc = sc+15 end
					if sc > best_v then best_v, best = sc, a end
				elseif mode == "mana" then
					local mxm = NPC.GetMaxMana(a) or 0
					if mxm > 0 then
						local amp = (NPC.GetMana(a) or 0) / mxm
						local sc = (1.0 - amp) * 100 - d * 0.01
						if sc > best_v then best_v, best = sc, a end
					end
				elseif mode == "frontline" then
					local near_n = units and hb.enemies_in(units, ax, ay, 420) or 0
					local sc = near_n * 10 + (1.0 - ahp) * 5 - d * 0.005
					if sc > best_v then best_v, best = sc, a end
				end
			end
		end
	end
	return best
end

function hb.hero_forward(hero)
	local ok_r, rot = pcall(Entity.GetRotation, hero)
	if not (ok_r and rot and rot.GetForward) then return nil, nil end
	local ok_f, fwd = pcall(rot.GetForward, rot)
	if not (ok_f and fwd) then return nil, nil end
	local fl = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)
	if fl < 0.001 then return nil, nil end
	return fwd.x / fl, fwd.y / fl
end

function hb.cast_nt(ab, ctx)
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	local flags = hb.ab_beh(ab)
	if Ability.CastNoTarget(ab, false, ctx.push == true, true, ctx.tag) == false then return false end
	mark(ab)
	ctx.cast_name = Ability.GetName(ab)
	return true, cp, (cp <= 0.03 and has(flags, B_NO_TARGET) and not has(flags, 128))
end

function hb.cast_tgt(ab, tgt, ctx)
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	if not cast_route_ok(ctx.tag, ab, Entity.GetAbsOrigin(tgt)) then return false end
	if Ability.CastTarget(ab, tgt, false, ctx.push == true, true, ctx.tag) == false then return false end
	mark(ab)
	ctx.cast_name = Ability.GetName(ab)
	return true, cp, false
end

function hb.cast_pos(ab, x, y, ctx)
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	if not cast_point(ab, x, y, ctx) then return false end
	ctx.cast_name = Ability.GetName(ab)
	return true, cp, false
end

function hb.cast_vec(ab, sx, sy, ex, ey, ctx)
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	if cast_vector(ab, sx, sy, ex, ey, ctx) then
		ctx.cast_name = Ability.GetName(ab)
		return true, cp, false
	end
	return false
end

-- Vector-targeted UNIT spell (e.g. Marci Rebound / marci_companion_run):
-- sends VECTOR_TARGET_POSITION to landing point (ex, ey), then CAST_TARGET on anchor unit `tgt`.
function hb.cast_vec_tgt(ab, tgt, ex, ey, ctx)
	local player = ctx.player or Players.GetLocal()
	if not (player and tgt) or not cast_route_ok(ctx.tag, ab, Entity.GetAbsOrigin(tgt)) then return false end
	local cp = Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true) or 0
	local hz = Entity.GetAbsOrigin(ctx.hero).z
	local ep = Vector(ex, ey, hz)
	local push = ctx.push == true
	local v_ord = (Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION) or 30
	Player.PrepareUnitOrders(player, v_ord, nil, ep, ab,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, ctx.hero, false, false, push, true, ctx.tag)
	Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, tgt, Vector(0, 0, 0), ab,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, ctx.hero, false, false, push, true, ctx.tag)
	mark(ab)
	ctx.cast_name = Ability.GetName(ab)
	return true, cp, false
end

-- Generic AutoCast enforcer for attack-modifier heroes (Mirana Celestial Quiver, Slark Saltwater Shiv, Kunkka Tidebringer, etc.)
-- Skips alt-cast mobility/point spells (e.g. Lina Dragon Wings alt-cast dive, Hoodwink Acorn, Snapfire Cookie)!
hb.SKIP_AUTOCAST = {
	"kunkka_x_marks_the_spot", "kunkka_return",
	"dragon_slave", "acorn_shot", "firesnap_cookie", "culling_blade", "grapple", "spear",
	"timber_chain", "celestial_hammer", "rebound", "companion_run", "blast_off", "suicide",
}

function fight.ensure_autocasts(hero, ctx)
	if not hero or not Entity.IsAlive(hero) or NPC.HasState(hero, SILENCED) then return false end
	local t = GameRules.GetGameTime()
	if t < hb.last_ac_t then hb.last_ac_t = -99 end
	if t - hb.last_ac_t < 1.0 then return false end
	if (ctx and ctx.mana or 1) < 0.12 then return false end
	hb.last_ac_t = t
	if not Ability.GetAutoCastState or not Ability.ToggleMod then return false end
	for i = 0, 9 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and hb.valid_ab(ab) and (Ability.GetLevel(ab) or 0) > 0 and not Ability.IsHidden(ab) then
			local beh = hb.ab_beh(ab)
			if type(B_AUTOCAST) == "number" and B_AUTOCAST > 0 and has(beh, B_AUTOCAST) then
				local ok_n, an = pcall(Ability.GetName, ab)
				local anl = (ok_n and type(an) == "string") and an:lower() or ""
				local skip_ac = false
				for si = 1, #hb.SKIP_AUTOCAST do
					if anl:find(hb.SKIP_AUTOCAST[si], 1, true) then skip_ac = true; break end
				end
				if skip_ac then
					-- Ensure dangerous dive alt-cast (e.g. Lina Dragon Wings) stays OFF!
					local ok_s, st = pcall(Ability.GetAutoCastState, ab)
					if ok_s and st and anl:find("dragon_slave", 1, true) then
						pcall(Ability.ToggleMod, ab, false, ctx and ctx.push == true or false, true, (ctx and ctx.tag) or "dc_ac")
						return true
					end
				else
					local ok_s, st = pcall(Ability.GetAutoCastState, ab)
					if ok_s and not st then
						pcall(Ability.ToggleMod, ab, false, ctx and ctx.push == true or false, true, (ctx and ctx.tag) or "dc_ac")
						return true
					end
				end
			end
		end
	end
	return false
end

-- 60 Hz safety cancel / early release / steering for channeled spells (CM + Arctic Coat, Hoodwink, Snapfire, Mirana, Windranger, Oracle)
function fight.check_channel_stop(hero, tag, push, danger_fn)
	if not hero or not Entity.IsAlive(hero) then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	local is_cm_ff = hname:find("crystal_maiden", 1, true) and (NPC.HasModifier(hero, "modifier_crystal_maiden_freezing_field")
		or NPC.HasModifier(hero, "modifier_crystal_maiden_freezing_field_dc"))
	if not NPC.IsChannellingAbility(hero) and not is_cm_ff then return false end
	local t = GameRules.GetGameTime()
	if t < hb.chan_stop_t then hb.chan_stop_t = -99 end
	if t < hb.arctic_steer_t then hb.arctic_steer_t = -99 end
	if t - hb.chan_stop_t < 0.12 then return false end

	local pos = Entity.GetAbsOrigin(hero)
	local hx, hy = pos.x, pos.y
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	local in_hazard = danger_fn and (danger_fn(hx, hy) or 0) > 0
	local magic_imm = NPC.HasState(hero, MAGIC_IMMUNE)

	-- 1) Crystal Maiden: Freezing Field stop + Arctic Coat blizzard steering!
	if hname:find("crystal_maiden", 1, true) then
		local has_arctic = hb.has_mod(hero, "modifier_item_dark_carnival_relic_arctic_coat")
		local arctic = has_arctic or (t - (hb.arctic_ff_t or -99)) < 11.0
		local units = fight.enemies(hero, pos, arctic and 1500 or 950)
		local stop_ab = NPC.GetAbility(hero, "crystal_maiden_freezing_field_stop_dc")
			or NPC.GetAbility(hero, "crystal_maiden_freezing_field_stop")
		if stop_ab and hb.valid_ab(stop_ab) and not Ability.IsHidden(stop_ab) and ready(hero, stop_ab) then
			if in_hazard or (hp < 0.30 and not magic_imm) or (#units == 0) then
				Ability.CastNoTarget(stop_ab, false, push == true, true, tag or "dc_chan")
				mark(stop_ab)
				hb.chan_stop_t = t
				local why_cm = in_hazard and "опасность под ногами" or (#units == 0 and "нет врагов рядом" or "критически мало HP")
				log("chan_stop: CM freezing_field", why_cm)
				if rd and rd.shared and rd.shared.think_log then
					rd.shared.think_log("CHAN", "cm_ff", "60Hz Прервал Freezing Field | причина: " .. why_cm, 1.0)
				end
				return true
			end
		end
		-- Arctic Coat souvenir: right-clicking moves the Freezing Field cloud at 400 MS without breaking channel!
		if has_arctic and #units > 0 and (t - (hb.arctic_steer_t or -99)) >= 0.28 then
			local sx, sy = fight.best_circle(hx, hy, units, 620, 1450, 0.35)
			if sx then
				local player = Players.GetLocal()
				if player then
					Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil,
						Vector(sx, sy, pos.z), nil, Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
						hero, false, false, push == true, true, tag or "dc_chan")
					hb.arctic_steer_t = t
				end
			end
		end
		return false
	end

	-- 2) Hoodwink: Sharpshooter early release (fires charged arrow AND frees movement!)
	if hname:find("hoodwink", 1, true) then
		local rel = NPC.GetAbility(hero, "hoodwink_sharpshooter_release")
		if rel and hb.valid_ab(rel) and not Ability.IsHidden(rel) and ready(hero, rel) then
			local units = fight.enemies(hero, pos, 340)
			if in_hazard or hp < 0.34 or #units > 0 then
				Ability.CastNoTarget(rel, false, push == true, true, tag or "dc_chan")
				mark(rel)
				hb.chan_stop_t = t
				log("chan_stop: Hoodwink sharpshooter_release")
				if rd and rd.shared and rd.shared.think_log then
					rd.shared.think_log("CHAN", "hw_ss", "60Hz Досрочно выпустил Sharpshooter (опасность/ближний враг)", 1.0)
				end
				return true
			end
		end
		return false
	end

	-- 3) Snapfire / Mirana (Starcaller's Sight) / Windranger (Powershot) / Oracle (Fortune's End):
	--    stop channel on lethal ground hazard or melee swarm at low HP!
	if hname:find("snapfire", 1, true) or hname:find("mirana", 1, true)
		or hname:find("windrunner", 1, true) or hname:find("oracle", 1, true) then
		local units = fight.enemies(hero, pos, 290)
		if in_hazard or (hp < 0.30 and not magic_imm) or (#units > 0 and hp < 0.50) then
			local player = Players.GetLocal()
			if player then
				Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_STOP, nil, Vector(0, 0, 0), nil,
					Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, false, false, push == true, true, tag or "dc_chan")
				hb.chan_stop_t = t
				log("chan_stop:", hname)
				if rd and rd.shared and rd.shared.think_log then
					rd.shared.think_log("CHAN", "stop:" .. hname, "60Hz Отменил ченнел (" .. hname:gsub("^npc_dota_hero_", "") .. ") из-за угрозы/лоу-HP", 1.0)
				end
				return true
			end
		end
	end
	return false
end

--- Main dedicated hero combat brain entry point.
--- Returns: fired (boolean), cast_point (number), instant_nt (boolean)
function fight.hero_brain_step(hero, ctx, allow_fn)
	if not hero or not Entity.IsAlive(hero) or NPC.HasState(hero, SILENCED) or #ctx.units == 0 then
		return false, 0, false
	end
	fight.ensure_autocasts(hero, ctx)
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	local key = hname:gsub("^npc_dota_hero_", ""):gsub("_dc$", "")
	local fn = hb.DISPATCH[key]
	if not fn then return false, 0, false end
	local fired, cp, inst = fn(hero, ctx, allow_fn)
	if fired then
		return true, cp or 0.15, inst == true
	end
	return false, 0, false
end

fight.brain_resets[3] = hb.reset


--#endregion

scope.hb = hb
end
