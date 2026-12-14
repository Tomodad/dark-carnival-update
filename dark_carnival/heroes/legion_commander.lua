return function(scope)
local hb, origin, fight, ready = scope.hb, scope.origin, scope.fight, scope.ready
local has, B_POINT, B_UNIT, special = scope.has, scope.B_POINT, scope.B_UNIT, scope.special
local B_NO_TARGET, dist, precious_ok = scope.B_NO_TARGET, scope.dist, scope.precious_ok

local function eligible(u)
	return u.visible ~= false and not u.decoy and not u.attack_only and not u.prio_destroy
		and u.npc and Entity.IsAlive(u.npc) and (u.hp or 1) > 0
end

-- A high weight, captain, ancient or lone hero does not make an encounter boss.
local function stage_boss(u)
	local name = u.name or NPC.GetUnitName(u.npc) or ""
	return NPC.IsBoss(u.npc) or scope.is_dc_boss_name(name)
		or name:find("dark_carnival_boss", 1, true) or name:find("puppet_king", 1, true)
end

local function control(unit)
	local m = Enum.ModifierState
	local function state(flag) return flag and NPC.HasState(unit, flag) end
	if NPC.IsStunned(unit) or state(m.MODIFIER_STATE_HEXED) or state(m.MODIFIER_STATE_FEARED)
		or state(m.MODIFIER_STATE_TAUNTED) then return 4 end
	if state(m.MODIFIER_STATE_SILENCED) or state(m.MODIFIER_STATE_ROOTED) then return 3 end
	if state(m.MODIFIER_STATE_DISARMED) then return 2 end
	return 0
end

-- Strong dispel takes priority over routine regeneration. Never chase an ally to cast.
function fight.legion_rescue(hero, ctx, allow_fn)
	local pta = hb.find_ab(hero, {"legion_commander_press_the_attack"}, allow_fn)
	if not pta or not ready(hero, pta) then return false end
	local hx, hy = origin(hero)
	local range = hb.ab_range(hero, pta, 700)
	local team = Entity.GetTeamNum(hero)
	local best, score, urgent
	local function consider(mate)
		if not Entity.IsAlive(mate) or Entity.IsDormant(mate) or Entity.GetTeamNum(mate) ~= team
			or NPC.IsIllusion(mate) or NPC.HasState(mate, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then return end
		local x, y = origin(mate)
		if dist(hx, hy, x, y) > range then return end
		local hp = Entity.GetHealth(mate) / math.max(1, Entity.GetMaxHealth(mate))
		local cc = control(mate)
		if cc == 0 and (hp > 0.65 or hb.has_mod(mate, "modifier_legion_commander_press_the_attack")) then return end
		local pressure = ctx.units and hb.enemies_in(ctx.units,x,y,420) or 0
		local rank = cc * 2 + (hp <= 0.25 and 3 or 0) + 1 - hp + math.min(pressure,3)*0.04
		if not best or rank > score then best, score, urgent = mate, rank, cc > 0 or hp <= 0.25 end
	end
	consider(hero)
	for _, mate in ipairs(fight.heroes()) do if mate ~= hero then consider(mate) end end
	if not best or (not urgent and ctx.max_cast_point and (Ability.GetCastPoint(pta, false) or 0) > ctx.max_cast_point) then return false end
	local beh = hb.ab_beh(pta)
	if has(beh, B_POINT) and not has(beh, B_UNIT) then
		local x, y = origin(best)
		return hb.cast_pos(pta, x, y, ctx)
	end
	return hb.cast_tgt(pta, best, ctx)
end

-- Count actual predicted centers, without the hull allowance used for damaging spells.
local function cluster(hero, units, radius, reach, delay)
	local hx, hy = origin(hero)
	local group = {}
	for _, u in ipairs(units) do
		if eligible(u) then
			group[#group+1] = {x=u.x+(u.vx or 0)*delay, y=u.y+(u.vy or 0)*delay,
				vx=0, vy=0, hull=0, source=u,
				weight=(u.name or ""):find("captain",1,true) and 2 or 1}
		end
	end
	if #group == 0 then return end
	local x,y,_,hits = fight.best_circle(hx,hy,group,radius,reach,0,nil,true)
	if not x or hits == 0 then return end
	local sx, sy, boss = 0, 0, false
	for _, p in ipairs(group) do
		if dist(x,y,p.x,p.y) <= radius then
			sx, sy = sx + p.x, sy + p.y
			if hits == 1 then boss = stage_boss(p.source) end
		end
	end
	-- Center the ring on the pack when that preserves every hit and our own margin.
	local mx, my = sx / hits, sy / hits
	local scale = math.min(1, reach / math.max(1, dist(hx,hy,mx,my)))
	mx, my = hx + (mx-hx)*scale, hy + (my-hy)*scale
	for _, p in ipairs(group) do
		if dist(x,y,p.x,p.y) <= radius and dist(mx,my,p.x,p.y) > radius then return x,y,hits,boss end
	end
	return mx,my,hits,boss
end

function hb.legion(hero, ctx, allow_fn)
	local units = ctx.units
	local saved, cp, instant = fight.legion_rescue(hero, ctx, allow_fn)
	if saved then return true, cp, instant end
	if not units or #units == 0 then return false end
	local t = GameRules.GetGameTime()
	local active = fight.lc_arena and t < fight.lc_arena.until_t
	local ult = hb.find_ab(hero, {"legion_commander_gladiators_unite"}, allow_fn)
	-- Establish the arena before using AoE, so kills can earn permanent damage.
	if #units >= 4 and ult and not active and not ctx.exit_rush and ready(hero, ult) then
		local delay = Ability.GetCastPoint(ult, false) or 0.3
		if not ctx.max_cast_point or delay <= ctx.max_cast_point then
			local r = special(ult, {"radius", "arena_radius"})
			if r < 280 or r > 900 then r = 625 end
			local reach = math.max(0, math.min(hb.ab_range(hero, ult, 500) - 8, r - 125))
			local x,y,count = cluster(hero, units, r - 42, reach, delay)
			if x and count >= 4 then
				local duration = special(ult, {"duration"})
				if duration < 3 or duration > 25 then duration = 12 end
				local ok, cast, inst = hb.cast_pos(ult, x, y, ctx)
				if ok then
					fight.lc_arena = {owner=hero, x=x, y=y, r=r, radius=r,
						center=Vector(x,y,Entity.GetAbsOrigin(hero).z), until_t=t+delay+duration,
						ability=ult, verify_at=t+delay+0.65}
					return true, cast, inst
				end
			end
		end
	end

	local oo = hb.find_ab(hero, {"legion_commander_overwhelming_odds_dc", "legion_commander_overwhelming_odds"}, allow_fn)
	if oo and ready(hero, oo) then
		local delay = Ability.GetCastPoint(oo, false) or 0
		if not ctx.max_cast_point or delay <= ctx.max_cast_point then
			local beh = hb.ab_beh(oo)
			local point = has(beh, B_POINT) and not has(beh, B_NO_TARGET)
			local rad = special(oo, {"radius", "aoe_radius"})
			if rad < 280 or rad > 1000 then rad = 550 end
			local x,y,count,boss = cluster(hero, units, rad, point and hb.ab_range(hero,oo,900) or 0, delay)
			if x and (count >= 2 or boss) then
				if point then return hb.cast_pos(oo, x, y, ctx) end
				return hb.cast_nt(oo, ctx)
			end
		end
	end

	local hx, hy = origin(hero)
	-- 4) Duel fallback (if ever present): cast on boss/hero/captain when healthy & brawling
	local duel = hb.find_ab(hero, {"legion_commander_duel"}, allow_fn)
	if duel and hb.ready_ok(hero, duel, ctx) and not ctx.kiting and ctx.hp >= 0.45 and precious_ok(ctx) then
		local rng_d = hb.ab_range(hero, duel, 200) + 120
		local tgt = ctx.focus
		if not (tgt and dist(hx, hy, tgt.x, tgt.y) <= rng_d and (tgt.big or tgt.hero or (tgt.weight or 1) >= 2)) then
			tgt = nil
			for i = 1, #units do
				local u = units[i]
				if (u.big or u.hero) and dist(hx, hy, u.x, u.y) <= rng_d then tgt = u break end
			end
		end
		if tgt then
			return hb.cast_tgt(duel, tgt.npc, ctx)
		end
	end

	return false
end

-- =============================================================================
-- MARS: Legion Standard Bulwark Formation -> Arena of Blood (+ Colosseum) ->
--       Spear of Mars (+ Boomstick) -> God's Rebuke (+ Total Rebuke blink safety)
-- =============================================================================
end
