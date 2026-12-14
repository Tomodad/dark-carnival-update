return function(scope)
local ext, shared, ORDER, log = scope.ext, scope.shared, scope.ORDER, scope.log
local run, now, ISSUER, TAG = scope.run, scope.now, scope.ISSUER, scope.TAG
local ui, SHOPKEEPER = scope.ui, scope.SHOPKEEPER

--#region Orders
local function hero_and_player()
	return Heroes.GetLocal(), Players.GetLocal()
end

-- Would this order walk the hero into an attack the danger map sees about to land? Looked at along
-- the first 700 units of the way; for an attack on a unit, only up to where the hit is thrown from.
-- The hero already standing in one is ext.danger_step's business. Held back for more than 2.5 s
-- (a zone that stays put, a corridor with no other way), the orders go through for the next 3 s.
function ext.walks_into_danger(hero, kind, target, pos, t)
	if not (shared.danger_soon and hero) or t < (ext.danger_free_until or 0) then return false end
	local dest, skip
	if (kind == ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE) and pos then
		dest = pos
	elseif kind == ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET and target and Entity.IsNPC(target) then
		dest = Entity.GetAbsOrigin(target)
		skip = Entity.GetIndex(target)
	end
	if not dest then return false end
	local from = Entity.GetAbsOrigin(hero)
	local dx, dy = dest.x - from.x, dest.y - from.y
	local full = math.sqrt(dx * dx + dy * dy)
	local len = full
	if skip then
		len = full - (NPC.GetAttackRange(hero) or 150) - (NPC.GetAttackRangeBonus(hero) or 0)
			- (NPC.GetHullRadius(hero) or 24) - (NPC.GetHullRadius(target) or 24)
	end
	len = math.min(len, 700)
	local blocked = false
	-- (the Puppet King's saws by their own clock: a walk, and the stay after it, that meets a saw within 1.5 s
	-- is held back - one into a column whose saw is on its way came through the 1.2 s look below)
	if len >= 1 and shared.saw_walk_hit then
		local ux, uy = dx / full, dy / full
		local speed = math.max(200, (NPC.GetMoveSpeed(hero) or 300) * 0.95)
		local h = shared.saw_walk_hit(from.x, from.y, from.x + ux * len, from.y + uy * len, speed)
		if h and h <= 1.5 then
			local stay = shared.saw_walk_hit(from.x, from.y, from.x, from.y, speed)
			-- (unless standing is no better: then the step out is danger_step's; and not let through after 2.5 s
			-- held as the rest below - a wave of saws lasts longer than that)
			if not stay or stay > h then
				if t >= (ext.saw_hold_log or 0) then
					ext.saw_hold_log = t + 2
					log("danger: held back from a saw's way", string.format("hit in %.1f s", h))
				end
				ext.danger_held = t
				return true
			end
		end
	end
	if not blocked and len >= 1 and shared.danger_soon(from.x, from.y, 1.2, nil) < 2 then
		local ux, uy = dx / full, dy / full
		local d = math.min(len, 100)
		while true do
			if shared.danger_soon(from.x + ux * d, from.y + uy * d, 1.2, skip) >= 2 then
				blocked = true
				break
			end
			if d >= len then break end
			d = math.min(d + 100, len)
		end
	end
	if not blocked then
		ext.danger_held = nil
		return false
	end
	ext.danger_held = ext.danger_held or t
	if t - ext.danger_held > 2.5 then
		ext.danger_held, ext.danger_free_until = nil, t + 3
		return false
	end
	return true
end

-- Umbrella's dodger has just moved the hero, or parked it: for a second our orders don't walk it
-- anywhere. The dodger knows what it took the hero out of; we don't always. In the third test (2026-12-09)
-- Cogliacci's Wheel of Wonder killed the hero in 8 s: after every dodge our next attack order on the boss,
-- out of reach, walked the hero back toward the boss, where the saws come from (1700 a hit). An attack on
-- something already in reach is not a walk and goes through, and so does our own step out of an attack
-- about to land. Not in the sideshows (their hazards are ours to handle) and not backstage.
function ext.after_dodge_hold(hero, kind, target, pos, t)
	if t - (ext.dodger_move_at or -99) >= 1.0 or run.in_airlock then return false end
	if (run.encounter or ""):find("^bonus_") then return false end
	local hp = Entity.GetAbsOrigin(hero)
	local walks = false
	if (kind == ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE) and pos then
		walks = (pos - hp):Length2D() > 60
	elseif kind == ORDER.DOTA_UNIT_ORDER_MOVE_TO_TARGET and target then
		walks = (Entity.GetAbsOrigin(target) - hp):Length2D() > 150
	elseif kind == ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET and target then
		local reach = (NPC.GetAttackRange(hero) or 150) + (NPC.GetAttackRangeBonus(hero) or 0) + (NPC.GetHullRadius(hero) or 24)
			+ (Entity.IsNPC(target) and (NPC.GetHullRadius(target) or 24) or 24)
		walks = (Entity.GetAbsOrigin(target) - hp):Length2D() > reach - 10
	end
	if not walks then return false end
	if shared.danger_soon and shared.danger_soon(hp.x, hp.y, 1.6, nil) >= 2 then return false end
	if ext.hold_note ~= ext.dodger_move_at then
		ext.hold_note = ext.dodger_move_at
		log("dodger moved us: no walking for a second", kind)
	end
	return true
end

local function order(kind, target, pos, ability)
	local hero, player = hero_and_player()
	if not hero or not player then return end
	local t = now()
	if ext.after_dodge_hold(hero, kind, target, pos, t) then
		run.next_order = t + 0.1
		return
	end
	if ext.walks_into_danger(hero, kind, target, pos, t) then
		if ext.danger_held == t then log("danger: held back", kind) end
		-- whatever the hero was doing may be taking it in: stop it there
		if NPC.IsRunning(hero) and t >= (ext.danger_stop_at or 0) then
			ext.danger_stop_at = t + 0.5
			Player.PrepareUnitOrders(player, ORDER.DOTA_UNIT_ORDER_STOP, nil, Vector(0, 0, 0), nil, ISSUER, hero, false, false, true, true, TAG)
		end
		run.next_order = t + 0.15
		return
	end
	-- our orders go through OnPrepareUnitOrders, so that Umbrella's dodger sees them (and may stop them)
	local cb = true
	if cb and ext.block_orders[kind] then
		ext.sent_pending = true
		ext.sent_confirmed = false
		ext.sent_at = t
		ext.sent_kind = kind
	else
		ext.sent_pending = false
	end
	if kind == ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE then
		ext.last_cmd = pos and {kind = kind, pos = Vector(pos.x, pos.y, pos.z or 0), t = t} or nil
	elseif kind == ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET and target then
		ext.last_cmd = {kind = kind, target = target, t = t}
	else
		ext.last_cmd = nil
	end
	Player.PrepareUnitOrders(player, kind, target, pos or Vector(0, 0, 0), ability, ISSUER, hero, false, false, cb, true, TAG)
	run.next_order = now() + 0.15
	if ui.debug:Get() then
		-- a target isn't always a unit (a pickup, a box): NPC.GetUnitName would throw on those
		local who = target and (Entity.IsNPC(target) and NPC.GetUnitName(target) or Entity.GetClassName(target)) or ""
		log("order", kind, who, pos and string.format("%.0f,%.0f", pos.x, pos.y) or "", ability and Ability.GetName(ability) or "")
	end
end

-- only resent when the goal changes or the hero stopped, or it stutters
local function move_to(pos, attack_move)
	local hero = Heroes.GetLocal()
	if not hero then return end
	if (Entity.GetAbsOrigin(hero) - pos):Length2D() < 40 then return end
	local last = run.last_move
	local t = now()
	attack_move = attack_move == true
	if last and last.pos and last.attack == attack_move and (last.pos - pos):Length2D() < 60 and t < last.until_t and NPC.IsRunning(hero) then return end
	order(attack_move and ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE or ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, pos)
	run.last_move = {pos = pos, attack = attack_move, until_t = t + 1.5}
end

---@type fun(pos: Vector, goal: Vector): number


-- A goal that hasn't got closer in `patience` seconds (a shut gate, the far side of a fence)
-- counts as stalled; measures along the A* path when available so winding corridors don't false-fire.
---@param pos Vector
---@return boolean, Vector, number
local function stalled(pos, goal, patience)
	local p = run.progress
	local d = scope.path_length and scope.path_length(pos, goal) or (pos - goal):Length2D()
	local t = now()
	-- A new goal starts the clock over, and so does a goal nobody has asked about for 1.5 s: the record of
	-- an earlier walk to the same place said "stalled" at once, and a start pad was struck off as "behind
	-- a wall" 0.2 s after the hero set off for it.
	if not p or (p.goal - goal):Length2D() > 200 or t - (p.asked or t) > 1.5 then
		p = {goal = goal, best = d, best_pos = pos, since = t, move_x = pos.x, move_y = pos.y, moved_at = t}
		run.progress = p
	end
	p.asked = t
	if math.sqrt((pos.x - p.move_x) ^ 2 + (pos.y - p.move_y) ^ 2) > 100 then
		p.move_x, p.move_y, p.moved_at = pos.x, pos.y, t
	end
	if d < p.best - 100 then p.best, p.best_pos, p.since = d, pos, t end
	local still_walking = (t - p.moved_at) < 3.5 and (t - p.since) < (patience or 6) * 2.5
	return (not still_walking) and (t - p.since > (patience or 6)), p.best_pos, t - p.since
end

-- Right-clicking an event NPC is a move-to-target order; the server opens the dialog on arrival.
---@type fun(goal: Vector, attack_move: boolean?)


local function talk_to(npc)
	local last = run.last_move
	local t = now()
	if Entity.IsNPC(npc) and NPC.GetUnitName(npc) == SHOPKEEPER then run.shop_click_at = t end
	-- far off: walk our own path, the game's route runs into fences. If that stalls (the
	-- shopkeeper is behind a counter, 400 can't be reached) let the game's right-click take over.
	local hero = Heroes.GetLocal()
	if not hero then return end
	local pos, npos = Entity.GetAbsOrigin(hero), Entity.GetAbsOrigin(npc)
	if (npos - pos):Length2D() > 400 and t >= (run.talk_direct_until or 0) then
		if stalled(pos, npos, 3) then
			run.talk_direct_until, run.progress = t + 8, nil
			log("talk: own path stalled, letting the game walk there")
		else
			scope.walk_to(npos)
			return
		end
	end
	if last and last.npc == npc and t < last.until_t then return end
	order(ORDER.DOTA_UNIT_ORDER_MOVE_TO_TARGET, npc)
	run.last_move = {npc = npc, pos = Entity.GetAbsOrigin(npc), until_t = t + 2}
end
--#endregion

local plates = {}

scope.plates = plates
scope.hero_and_player = hero_and_player
scope.order = order
scope.stalled = stalled
scope.move_to = move_to
scope.talk_to = talk_to
end
