return function(scope)
local fight, spot, STATS, hero_key = scope.fight, scope.spot, scope.STATS, scope.hero_key
local run, ui, backstage_open, phase_left = scope.run, scope.ui, scope.backstage_open, scope.phase_left
local HERO_PLAN = scope.HERO_PLAN

--#region Fight
local function allowed_item(name, spec, panic)
	spec = spec or fight.ITEMS[name]
	if not spec or spec.dodge or name=="item_satanic" then return false end
	if panic then return spec.panic_save == true end
	return not spec.dodge_only and not spec.panic_save
end



-- Mini-dodger for Puppet King (Cogliacci) moving safe circle (spotlight) + spotlight hooks,
-- plus difficulty scaling, real EHP tank checks, hazard fields & enemy reachability filtering.
for key, value in pairs({
	boss = nil, boss_next = 0, radius = 230,
	lights = {}, tracks = {}, particles = {}, hooks = {},
	active = false, aim = nil, best = nil, logged_far = 0, last_phase = 0,
	DIFF_TABLE = {
		[1] = {diff = 1, engage = 1.00, buffer = 1.00, danger = 1.00, tank_ehp = 1800},
		[2] = {diff = 2, engage = 1.00, buffer = 1.00, danger = 1.00, tank_ehp = 1800},
		[3] = {diff = 3, engage = 0.78, buffer = 1.25, danger = 1.35, tank_ehp = 2800},
		[4] = {diff = 4, engage = 0.62, buffer = 1.45, danger = 1.65, tank_ehp = 4200},
		[5] = {diff = 5, engage = 0.52, buffer = 1.60, danger = 1.90, tank_ehp = 6200},
	},
	TRUE_TANKS = {
		axe = true, shredder = true, largo = true, mars = true,
		legion_commander = true, dawnbreaker = true,
		kunkka = true, spirit_breaker = true, dark_seer = true,
	},
}) do spot[key] = value end

function spot.diff_cfg()
	local d = tonumber(STATS and STATS.read_difficulty and STATS.read_difficulty()) or 1
	if d < 1 then d = 1 elseif d > 5 then d = 5 end
	return spot.DIFF_TABLE[d] or spot.DIFF_TABLE[1]
end

function spot.hero_ehp(hero)
	local max_hp = Entity.GetMaxHealth(hero) or 0
	local armor = (NPC.GetPhysicalArmorValue and NPC.GetPhysicalArmorValue(hero, false)) or 0
	local mult = armor >= 0 and (1 + 0.06 * armor) or (1 / (1 - 0.06 * armor))
	return max_hp * mult
end

function spot.is_melee_brawler(hero)
	if not hero or NPC.IsRanged(hero) then return false end
	local hk = hero_key(hero):lower()
	for k in pairs(spot.TRUE_TANKS) do
		if hk == k or hk:find(k, 1, true) then return true end
	end
	return false
end

function spot.is_true_tank(hero, dcfg)
	if not spot.is_melee_brawler(hero) then return false end
	dcfg = dcfg or spot.diff_cfg()
	local lvl = (NPC.GetCurrentLevel and NPC.GetCurrentLevel(hero)) or 1
	-- Scale EHP threshold smoothly with level so melee tanks can actually frontline in Act 1 on D4-D5
	local lvl_scale = math.min(1.0, 0.24 + lvl * 0.045)
	return spot.hero_ehp(hero) >= dcfg.tank_ehp * lvl_scale
end

-- How much the hero can stand in at once (in enemy weight: creep 1, boss 3, hero 4). Grows with
-- level, shrinks as health drops and scales dynamically with current Dark Carnival difficulty.
-- Team movement is separate from the per-hero spell registry (hb.DISPATCH).
spot.frontline = {axe=true, legion_commander=true, mars=true, shredder=true}
function spot.arena(hero, t)
	if run.arena_check and t < run.arena_check then return run.arena end
	run.arena_check = t + 0.12
	local team = Entity.GetTeamNum(hero)
	for _, mate in ipairs(fight.heroes()) do
		if Entity.IsAlive(mate) and Entity.GetTeamNum(mate) == team and not NPC.IsIllusion(mate)
			and (NPC.GetUnitName(mate) or ""):find("legion_commander", 1, true)
			and (NPC.HasModifier(mate, "modifier_legion_commander_gladiators_unite")
				or NPC.HasModifier(mate, "modifier_dark_carnival_gladiators_unite")) then
			if not run.arena or run.arena.owner ~= mate then
				local ab = NPC.GetAbility(mate, "legion_commander_gladiators_unite")
				local r = ab and Ability.GetLevelSpecialValueFor(ab, "radius") or 0
				run.arena = {owner=mate, center=Entity.GetAbsOrigin(mate), radius=r > 150 and r or 700}
			end
			return run.arena
		end
	end
	run.arena = nil
end

-- The caster knows the actual point of the cast. An ally's current position is only a fallback.
function spot.legion_focus(arena,units,pos,range)
	local best,cost
	local inside={}
	for _,u in ipairs(units) do
		if u.npc and u.visible~=false and not (u.decoy or u.attack_only or u.prio_destroy)
			and Entity.IsEntity(u.npc) and Entity.IsAlive(u.npc) and (u.hp or 1)>0
			and not NPC.HasState(u.npc,Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
			and fight.dist(arena.x,arena.y,u.x,u.y)<=arena.r-8 then
			inside[#inside+1]=u
			local distance=fight.dist(pos.x,pos.y,u.x,u.y)
			local walk=math.max(0,distance-(range or 160)-(u.hull or 24))
			local hits=math.min(10,u.hits_to_kill or math.max(1,(u.hp or 1)/160))
			local score=walk*1.35+distance*0.18+hits*68
			if walk<1 then score=score-260 end
			if arena.victim==u.npc then score=score-132 end
			if hits<=1.15 then score=score-178 end
			if not best or score<cost then best,cost=u,score end
		end
	end
	arena.victim,arena.targets=best and best.npc,inside
	return best
end

function spot.finale(u)
	return u and (u.name=="npc_dota_boss_cogliacci" or u.name=="npc_dota_practice_cogliacci")
end

-- The first form stops taking damage at 1 HP. While it transforms its
-- last position is not a navigation target. Live enemies still take priority.
function spot.transition_wait(hero,t,boss)
	local w=run.final_transition
	if not w and boss and Entity.IsEntity(boss) and run.encounter=="combat_15_cogliacci"
		and spot.finale({name=NPC.GetUnitName(boss)})
		and (Entity.GetHealth(boss)==1 or (NPC.HasState(boss,Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
			and NPC.HasModifier(boss,"modifier_dark_carnival_cogliacci_borrowed_time_fx"))) then
		w={room=run.encounter,at=t,npc=boss,pos=Entity.GetAbsOrigin(boss)}
		run.final_transition=w
	end
	if not w then return false end
	if w.room~=run.encounter or t<w.at or t-w.at>36 or run.in_airlock or run.backstage_open then
		run.final_transition=nil
		return false
	end
	if Entity.IsEntity(w.npc) and Entity.IsAlive(w.npc) and not Entity.IsDormant(w.npc)
		and Entity.GetHealth(w.npc)>1 and not NPC.HasState(w.npc,Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) then
		run.final_transition=nil
		return false
	end
	return w.pos~=nil and (Entity.GetAbsOrigin(hero)-w.pos):Length2D()<1400
end

function spot.formation_focus(hero, units, pos, hp, t, rush)
	run.guard_zone, run.frontline, run.priority, run.ranged_focus = nil, false, nil, nil
	local own = fight.lc_arena
	if own and (t >= own.until_t or own.owner ~= hero or (own.started and t<own.started) or (own.verify_at and t >= own.verify_at and (not own.ability or not Entity.IsAbility(own.ability) or (Ability.GetCooldown(own.ability) or 0) <= 0)
		and not NPC.HasModifier(hero, "modifier_legion_commander_gladiators_unite"))) then
		fight.lc_arena, own = nil, nil
	end
	if rush or hp < (own and 0.30 or 0.40) or fight.brawl or spot.active or run.in_airlock or backstage_open()
		or (run.encounter or ""):find("^bonus_") then return end
	local left = phase_left()
	if left and left > 0 and left < (own and 3 or 8) then return end
	if own and (pos - own.center):Length2D() <= own.radius + 620 then
		run.priority = spot.legion_focus(own,units,pos,(NPC.GetAttackRange(hero) or 150)+(NPC.GetAttackRangeBonus(hero) or 0)+(NPC.GetHullRadius(hero) or 24))
		local chase
		if not run.priority then
			for _,u in ipairs(units) do
				if spot.finale(u) and u.visible~=false and not u.decoy and u.npc and Entity.IsAlive(u.npc)
					and (u.hp or 0)>1 and not NPC.HasState(u.npc,Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) then
					chase=u
					break
				end
			end
		end
		if chase then
			-- No kills left in this arena. Re-evaluate next tick if a victim returns.
			run.priority,run.frontline=chase,true
		else
			run.guard_zone,run.frontline=own,true
		end
		return
	end
	if not ui.formation:Get() then return end
	local key = hero_key(hero):gsub("_dc$", "")
	run.frontline = spot.frontline[key] == true
	run.ranged_focus = not run.frontline and NPC.IsRanged(hero)
	if not run.frontline then return end
	local arena = spot.arena(hero, t)
	if arena and (pos - arena.center):Length2D() <= arena.radius + 320 then run.guard_zone = arena end
	local best, distance
	for _, u in ipairs(units) do
		local d = fight.dist(pos.x, pos.y, u.x, u.y)
		if d < 1450 and fight.elite(u) and (not distance or d < distance)
			and (not run.guard_zone or fight.dist(arena.center.x, arena.center.y, u.x, u.y) <= arena.radius + 60) then
			best, distance = u, d
		end
	end
	run.priority = best
end

local function engage_limit(hero, hp)
	local level = NPC.GetCurrentLevel(hero)
	local limit = 2.5 + level * 0.5 + Entity.GetMaxHealth(hero) / 800
	if fight.brawl then
		limit = limit * 1.95
	else
		limit = limit * spot.diff_cfg().engage
	end
	-- Ranged heroes (especially squishy casters) must kite earlier instead of face-tanking melee packs!
	-- Melee tanks/brawlers get a higher frontline budget so they tank & cleave instead of running at 80% HP.
	if NPC.IsRanged(hero) then
		local pe = HERO_PLAN[hero_key(hero)]
		local is_caster = not (pe and pe.attacker)
		limit = limit * (is_caster and 0.64 or 0.76)
	elseif spot.is_melee_brawler(hero) then
		limit = limit * (run.frontline and 1.65 or 1.25)
	end
	limit = limit * 0.84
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

scope.engage_limit = engage_limit
scope.allowed_item = allowed_item
scope.crowd_weight = crowd_weight
end
