return function(scope)
local now, run, TAG, log = scope.now, scope.run, scope.TAG, scope.log
local think_log, ORDER, shared, ISSUER = scope.think_log, scope.ORDER, scope.shared, scope.ISSUER

--#region Orders
local function hero_and_player()
	return Heroes.GetLocal(), Players.GetLocal()
end

-- Dark Carnival interact order (user-provided capture snippet).
-- Player.PrepareUnitOrders(player, 43, outpostEntity, Vector(0,0,0), nil,
--     Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY, hero, false, true, true, t)
-- The target must be the INTERACTABLE entity itself (outpost / chest), never a watch tower.
-- Returns true when the order was issued; callers fall back to ATTACK_TARGET on failure.
local function order_interact(target)
	local hero, player = hero_and_player()
	if not hero or not player or not target or shared.player_driving(hero) then return false end
	local t = now()
	local cb = false
	run.last_move, run.recent_dispatch = nil, nil
	-- Order 43 is specific to the event. Older hosts can reject it, so let callers use their fallback.
	local ok, accepted = pcall(Player.PrepareUnitOrders, player, 43, target, Entity.GetAbsOrigin(target), nil,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY, hero, false, false, cb, true, TAG)
	if not ok or accepted == false then return false end


	run.interact_last = {t = t}
	local ok_nm, nm = pcall(NPC.GetUnitName, target)
	log("order", 43, (ok_nm and nm) or "")
	local tpos = Entity.GetAbsOrigin(target)
	think_log("MOVE", "interact:" .. tostring(Entity.GetIndex(target)),
		string.format("Взаимодействие (order 43) с %s в (%.0f,%.0f) | задача=%s",
			tostring((ok_nm and nm) or "?"), tpos and tpos.x or 0, tpos and tpos.y or 0, tostring(run.task)), 2.0)
	return true
end


-- A nested callback can kill the target between selection and dispatch.
-- Scripted interactions also use ATTACK_TARGET on non-combat objects.
local function attackable(target)
	return target and Entity.IsEntity(target) and Entity.IsAlive(target)
		and not Entity.IsDormant(target) and (Entity.GetHealth(target) or 0)>0
		and not scope.fight.transforming(target)
end

-- Only coalesce already accepted commands, after the safety filter. The timestamp
-- is the actual dispatch, never the latest skipped attempt.
local function pursuit(task)
	return task=="approach" or task=="hunt" or task=="pull" or task=="boss"
end

local function can_keep(prev,hero,t,kind,target,from,pos)
	if not prev or prev.hero~=hero or prev.kind~=kind or prev.room~=run.encounter
		or t<prev.at or t-prev.at>=0.24 or run.in_airlock or run.backstage_since
		or shared.dc_dodger_pending or shared.dc_spotlight_active or t<(shared.dodge_until or 0)
		or t<(run.manual_until or 0) or run.task=="dc_dodge" or run.task=="dodge_manual" then return false end
	if kind==ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET then
		return target and prev.target==target and t-prev.at<0.08 and prev.id==Entity.GetIndex(target)
	end
	-- A distant chase point and a nearer path node can alternate on consecutive
	-- updates. Let the accepted segment run briefly, never past a close waypoint.
	if kind~=ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION or not from or not pos or not prev.pos
		or not pursuit(prev.task) or not pursuit(run.task)
		or (t-prev.at>=0.09 and not NPC.IsRunning(hero)) then return false end
	local ax,ay=prev.pos.x-from.x,prev.pos.y-from.y
	local bx,by=pos.x-from.x,pos.y-from.y
	local aa,bb=ax*ax+ay*ay,bx*bx+by*by
	if aa<180^2 or bb<180^2 or math.abs(prev.pos.z-pos.z)>96 then return false end
	local dot=ax*bx+ay*by
	-- A new lateral correction at similar distance must take effect immediately.
	if dot<=0 or (aa<4*bb and bb<4*aa) then return false end
	local cross=ax*by-ay*bx
	local limit=(prev.task=="hunt" and run.task=="pull" or prev.task=="pull" and run.task=="hunt") and 0.25 or 0.10
	return cross*cross<=limit*aa*bb
end

local function order(kind, target, pos, ability, skip_clip)
	local hero, player = hero_and_player()
	if not hero or not player or shared.player_driving(hero) then return false end
	if kind==ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET and not skip_clip and not attackable(target) then
		run.recent_dispatch=nil
		if run.swing and run.swing.target==target then run.swing=nil end
		if run.last_move and run.last_move.attack_target==target then run.last_move=nil end
		return false,nil,false,"invalid_target"
	end
	if (kind==ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET or kind==ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE)
		and scope.fight.largo_active(hero) then
		run.swing,run.anim,run.last_shot=nil,nil,nil
		if kind==ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET then return false,nil,false,"song" end
		kind=ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION
	end
	local t = now()
	local cb = true
	local walk = kind == ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE
	local chase = kind == ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET and target
	local from = Entity.GetAbsOrigin(hero)
	-- skip_clip: "interact right-click" (outpost capture / unicycle & globe mount / chest channel) MUST stay
	-- an ATTACK_TARGET order — the route filter would otherwise rewrite it into a harmless MOVE_TO_POSITION!
	-- Native v4 Destination Safety Gate: prevents SelfPlay from walking straight back into an active hazard
	-- or flying projectile. A blocked landing is retried once the path clears.
	local redirected = false
	local requested,original=pos,target
	if shared.dc_dodger_native_active and not skip_clip and run.encounter ~= "bonus_tight_rope"
		and (walk or chase) then
		local dd = run._dodger
		if dd and dd.filter_order then
			local diff_v = (run._dctx and run._dctx.diff) or 3
			local active=run.redirect_move
			if active and (active.hero~=hero or active.task~=run.task or active.target~=target
				or active.room~=run.encounter or t<active.at or t-active.at>=0.33
				or shared.dc_dodger_pending or t<(shared.dodge_until or 0)) then active=nil end
			local act, new_pos = dd.filter_order(hero, kind, target, pos, diff_v, run._dctx,active)
			if act=="reuse" and active then
				run.next_order=t+0.045
				return true,active.pos,true
			elseif act == "block" then
				run.recent_dispatch=nil
				if NPC.IsRunning(hero) and t >= (run.hazard_hold or 0) then
					run.hazard_hold = t + 0.15
					Player.PrepareUnitOrders(player, ORDER.DOTA_UNIT_ORDER_HOLD_POSITION, nil, Vector(0,0,0), nil, ISSUER, hero, false, false, cb, true, TAG)
				end
				run.last_move, run.redirect_move, shared.goal = nil, nil, nil
				run.next_order = t + 0.06
				return false,nil,false,"blocked"
			elseif act == "redirect" and new_pos then
				-- Keep the accepted detour if the new safe segment contains it.
				-- A blocked hero gets a retry; a changed hazard can turn immediately.
				local prev=run.redirect_move
				if prev and prev.hero==hero and t>=prev.at and t-prev.at<0.24
					and (t-prev.at<0.15 or NPC.IsRunning(hero)) then
					local ax,ay=prev.pos.x-from.x,prev.pos.y-from.y
					local bx,by=new_pos.x-from.x,new_pos.y-from.y
					local along=ax*bx+ay*by
					local len2=bx*bx+by*by
					if along>0 and along<=len2+4*math.sqrt(len2)
						and ax*ax+ay*ay>52^2 and (ax*by-ay*bx)^2<=10^2*len2 then
						run.next_order=t+0.045
						return true,prev.pos,true
					end
				end
				kind, target, pos = ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, new_pos
				redirected = true
			end
		end
	end
	-- The body can disappear between the charge marker and the next entity update.
	-- Keep the accepted sidestep long enough to begin moving. A new dodger
	-- decision, safety redirect, defensive cast or manual order still wins.
	local escape=run._dodger and run._dodger.last_escape_step
	if escape and escape.label=="cog_unicycle" and escape.hero==hero and t>=escape.at and t-escape.at<0.18
		and shared.dc_dodger_native_active and not run.in_airlock and not run.backstage_since
		and run.encounter and run.encounter:find("cogliacci",1,true)
		and (pursuit(run.task) or run.task=="fight") and not skip_clip and not redirected and not ability
		and (walk or chase) and from and (from.x-escape.x)^2+(from.y-escape.y)^2>48^2 then
		run.next_order=math.max(run.next_order or 0,math.min(escape.at+0.18,t+0.04))
		return false,nil,false,"escape"
	end
	local prev=run.recent_dispatch
	if not skip_clip and not redirected and not ability and can_keep(prev,hero,t,kind,target,from,pos) then
		return true,prev.pos,false,"kept"
	end
	run.recent_dispatch=nil
	if kind == ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE then
		if pos then
			local d_go = (pos - from):Length2D()
			local cell_sig = string.format("mv:%s:%d:%d", tostring(run.task), math.floor(pos.x / 240), math.floor(pos.y / 240))
			think_log("MOVE", cell_sig,
				string.format("Иду в (%.0f,%.0f) d=%.0f | причина=%s%s",
					pos.x, pos.y, d_go, tostring(run.task),
					(run.detail and run.detail ~= "") and ("/" .. tostring(run.detail)) or ""), 3.2)
		end
	elseif kind == ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET and target then
		local ok_tn, tnm = pcall(NPC.GetUnitName, target)
		local tpos = Entity.GetAbsOrigin(target)
		local td = tpos and (tpos - from):Length2D() or 0
		think_log("FIGHT", "atk:" .. tostring(Entity.GetIndex(target)),
			string.format("Атакую %s (hp=%d, d=%.0f) | задача=%s",
				tostring((ok_tn and tnm and tnm:gsub("^npc_dota_", "")) or "?"),
				math.floor(Entity.GetHealth(target) or 0), td, tostring(run.task)), 3.0)
	end
	local accepted=Player.PrepareUnitOrders(player, kind, target, pos or Vector(0, 0, 0), ability, ISSUER, hero, false, false, cb, true, TAG)
	if accepted==false then
		run.last_move=nil
		run.next_order=t+0.05
		return false
	end
	if not skip_clip and not redirected and not ability and run.task~="dc_dodge" and run.task~="dodge_manual"
		and not shared.dc_dodger_pending and not shared.dc_spotlight_active and t>=(shared.dodge_until or 0)
		and (chase or (kind==ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION and pursuit(run.task))) then
		run.recent_dispatch={hero=hero,at=t,kind=kind,room=run.encounter,task=run.task,pos=pos,
			target=target,id=target and Entity.IsEntity(target) and Entity.GetIndex(target) or nil}
	end
	if kind == ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET and target and not skip_clip then
		scope.routines.summonFocus = {npc=target, time=t}
	end
	run.redirect_move=redirected and {at=t,pos=pos,hero=hero,start=from,task=run.task,
		room=run.encounter,target=original,requested=requested} or nil
	if not walk or redirected then run.last_move=nil end
	-- `target` can be a non-NPC entity (Ringmaster mystery box, thinker, physical drop):
	-- NPC.GetUnitName validates the class and throws — never let the debug log kill the order!
	local ok_nm, nm = pcall(function()
		if not target then return "" end
		if Entity.GetClassName and NPC.GetUnitName == nil then return Entity.GetClassName(target) or "" end
		local ok1, n1 = pcall(NPC.GetUnitName, target)
		if ok1 and type(n1) == "string" and n1 ~= "" then return n1 end
		local ok2, n2 = pcall(function() return Entity.GetClassName and Entity.GetClassName(target) or "entity" end)
		return (ok2 and n2) or "entity"
	end)
	local ok_ab, ab_n = pcall(function() return ability and Ability.GetName(ability) or "" end)
	local details=ok_ab and ab_n or ""
	if chase and not redirected and target and Entity.IsEntity(target) then
		details=string.format("idx=%s hp=%d",tostring(Entity.GetIndex(target)),math.floor(Entity.GetHealth(target) or 0))
	end
	log("order", kind, (ok_nm and nm) or "", pos and string.format("%.0f,%.0f", pos.x, pos.y) or "", details)
	local is_mv = kind == ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION or kind == ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE
	run.next_order = now() + (is_mv and 0.06 or 0.03)
	run.last_order_t = now()
	return true, pos, redirected
end

-- A redirected attack is a move. Never cache it as an attack, or wait
-- several seconds for a swing that the game will never begin.
local function attack_once(hero,target)
	if not attackable(target) or scope.fight.largo_active(hero) then return false end
	local last,t=run.last_move,now()
	if last and last.issued_attack and last.attack_target==target and t>=last.sent_t and t<last.until_t
		and (NPC.IsRunning(hero) or NPC.IsAttacking(hero) or t<last.sent_t+0.18) then return true end
	local sent,_,redirected=order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET,target)
	if sent and not redirected then
		run.last_move={issued_attack=true,attack_target=target,pos=Entity.GetAbsOrigin(target),sent_t=t,until_t=t+1.0}
	end
	return sent
end

-- only resent when the goal changes or the hero stopped, or it stutters
-- IsRunning может оставаться false до подтверждения первого приказа.
local approach_tasks={approach=true,hunt=true,pull=true,optional=true}
function scope.same_walk(last)
	local same_task=last.task==run.task or (approach_tasks[last.task] and approach_tasks[run.task])
	return not last.stamped or (same_task and last.stage==run.stage_start_at
		and last.room==run.encounter and last.revive==run.revived
		and last.sent_t>=(run.manual_until or -1) and last.sent_t>=(run.hazard_hold or -1)
		and last.sent_t>=(shared.dodge_until or -1))
end
function scope.approaching(hero, pos, t)
	local last = run.last_move
	return last and last.approach and last.pos and last.sent_t and t >= last.sent_t and t-last.sent_t < 0.24
		and not shared.dc_dodger_pending and not shared.dc_spotlight_active
		and scope.same_walk(last)
		and last.sent_t >= (shared.dodge_until or 0)
		and (last.pos-pos):Length2D() < (run.snap_physical and 90 or 64)
end

local function move_to(pos, attack_move, skip_clip)
	local hero = Heroes.GetLocal()
	if not hero or not pos then return end
	-- During an open backstage rush we may WANT to be ordered into the trigger zone even at <40u;
	-- don't silently eat the order (the exit sometimes lives under the arch lip).
	if (Entity.GetAbsOrigin(hero) - pos):Length2D() < 40 and not run.backstage_since then return end
	local last = run.last_move
	local t = now()
	attack_move = attack_move == true
	local approach = approach_tasks[run.task]
		and not attack_move and not skip_clip
	if approach and scope.approaching(hero, pos, t) then return end
	if run.backstage_since and run.task=="backstage" and not attack_move and last and last.pos
		and last.attack==false and last.sent_t and t>=last.sent_t and t-last.sent_t<0.30
		and (last.pos-pos):Length2D()<65 then return end
	if last and last.pos and last.attack == attack_move and (last.pos - pos):Length2D() < 60 and t < last.until_t
		and scope.same_walk(last) and not skip_clip then
		if NPC.IsRunning(hero) then return end
		if run.task=="to_exit" and last.sent_t and t>=last.sent_t and t-last.sent_t<0.16 then return end
		if run.task=="pickup" and last.sent_t and t>=last.sent_t and t-last.sent_t<0.32 then return end
		-- Never flood 15 move orders/sec while stunned or blocked against a counter/wall
		if NPC.IsStunned(hero) and t < (last.sent_t or 0) + 0.45 then return end
		if (run.in_airlock or not shared.dc_dodger_native_active) and t < (last.sent_t or 0) + 0.35 then return end
	end
	local sent, actual, redirected, reason = order(attack_move and ORDER.DOTA_UNIT_ORDER_ATTACK_MOVE or ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, pos, nil, skip_clip)
	if sent == false or reason=="kept" then return end
	pos = actual or pos
	run.last_move = {pos = pos, attack = attack_move, approach = approach and not redirected, sent_t = t, until_t = t + 1.5,
		stamped=true,task=run.task,stage=run.stage_start_at,room=run.encounter,revive=run.revived}
	shared.goal = {x = pos.x, y = pos.y, until_t = t + 2}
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
	if not p or (p.goal - goal):Length2D() > 200 then
		p = {goal = goal, best = d, best_pos = pos, since = t, move_x = pos.x, move_y = pos.y, moved_at = t}
		run.progress = p
	end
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
	-- far off: walk our own path, the game's route runs into fences. If that stalls (the
	-- shopkeeper is behind a counter, 400 can't be reached) let the game's right-click take over.
	local hero = Heroes.GetLocal()
	if not hero or not npc then return end
	local pos, npos = Entity.GetAbsOrigin(hero), Entity.GetAbsOrigin(npc)
	if (npos - pos):Length2D() > 400 and t >= (run.talk_direct_until or 0) then
		local walk_goal = run.snap_goal and run.snap_goal(pos, npos, 320) or npos
		if stalled(pos, walk_goal, run.in_airlock and 1.8 or 3.0) then
			run.talk_direct_until, run.progress = t + 4.0, nil
			log("talk: own path stalled, letting the game walk there")
		else
			scope.walk_to(walk_goal)
			return
		end
	end
	if last and last.npc == npc and (t < last.until_t and (NPC.IsRunning(hero) or t < (last.sent_t or 0) + 0.9)) then return end
	order(ORDER.DOTA_UNIT_ORDER_MOVE_TO_TARGET, npc)
	run.last_move = {npc = npc, pos = Entity.GetAbsOrigin(npc), sent_t = t, until_t = t + 2}
end
--#endregion

local plates = {}

scope.plates = plates
scope.order = order
scope.move_to = move_to
scope.stalled = stalled
scope.attack_once = attack_once
scope.order_interact = order_interact
scope.talk_to = talk_to
end
