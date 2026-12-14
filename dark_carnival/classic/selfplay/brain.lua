return function(scope)
local Config = scope.Config
local run, wants, log, plates = scope.run, scope.wants, scope.log, scope.plates
local ui, now, set_task, walk_to = scope.ui, scope.now, scope.set_task, scope.walk_to
local talk_to, SHOPKEEPER, NPC_PREFIX, stand_on_plate = scope.talk_to, scope.SHOPKEEPER, scope.NPC_PREFIX, scope.stand_on_plate
local boss_out_of_reach, sideshow_step, fight, sready = scope.boss_out_of_reach, scope.sideshow_step, scope.fight, scope.sready
local backstage_open, spot, exit_spot, hint_spot = scope.backstage_open, scope.spot, scope.exit_spot, scope.hint_spot
local phase_left, shared, path_length, hp_frac = scope.phase_left, scope.shared, scope.path_length, scope.hp_frac
local waypoint, ext, TAG, clear_line = scope.waypoint, scope.ext, scope.TAG, scope.clear_line
local nearest_npc, find_airlock, sustain, fight_step = scope.nearest_npc, scope.find_airlock, scope.sustain, scope.fight_step
local stalled, order, ORDER, combat_step = scope.stalled, scope.order, scope.ORDER, scope.combat_step
local hold_spot, engage_limit, routines, optional_safe = scope.hold_spot, scope.engage_limit, scope.routines, scope.optional_safe
local optional_step, move_to, RING, closed_cost = scope.optional_step, scope.move_to, scope.RING, scope.closed_cost
local side, has_flag, NO_TARGET, hero_restricted = scope.side, scope.has_flag, scope.NO_TARGET, scope.hero_restricted
local ISSUER, hero_and_player, level_up, handle_dialog = scope.ISSUER, scope.hero_and_player, scope.level_up, scope.handle_dialog
local hero_key, dodge_cast, PAGES, selfplay = scope.hero_key, scope.dodge_cast, scope.PAGES, scope.selfplay
local in_mode, modern, read_hud, survey_optional = scope.in_mode, scope.modern, scope.read_hud, scope.survey_optional
local crowd_weight, mark_ground, S, language_code = scope.crowd_weight, scope.mark_ground, scope.S, scope.language_code
local font = scope.font

--#region Brain
-- name fragments of the event NPCs (a constant: it used to be built anew for every unit on every scan)
local EVENT_NPC_WORDS = {"event_npc", "scrappy", "crumpy", "souvenir", "scroll_dealer", "life_broker",
	"augment_smith", "augment_tuner", "egg_keeper", "ditto", "doozy", "tubby", "tonko",
	"zappy", "bashy", "splashy", "rubick", "ogre_magi"}

local function airlock_step(hero)
	-- A stage that began while the HUD still says "airlock" (the final boss's stage: its class stays on for
	-- the intro, the objective list empty): the airlock is over. The hero stood on its plate for 12 s while the
	-- team went to the arena (eighteenth test, 2026-12-09, and the same in the test before it); the stage's
	-- own step takes the hero there. A plate the stage asks for still counts.
	if run.in_airlock and run.stage_began_in_airlock and not wants("StandOnPressurePlate") then
		if not run.airlock_over_logged then
			run.airlock_over_logged = true
			log("airlock: the stage has begun, leaving it")
		end
		return false
	end
	local function in_this_room(n)
		return n ~= nil and not Entity.IsDormant(n) and not plates.is_old_npc(n) and not plates.is_bad_npc(n)
	end
	local hpos_room = Entity.GetAbsOrigin(hero)
	-- Pick the best REACHABLE matching NPC inside this backstage room.
	-- Always runs wall-aware GridNav pathing (even for a single candidate) and penalizes fogged / heavily detoured
	-- targets so we never walk straight into a fence toward an adjacent or previous backstage.
	local function pick_room_npc(pred, max_r)
		local list = {}
		for _, n in ipairs(NPCs.GetAll()) do
			if n ~= hero and Entity.IsAlive(n) and in_this_room(n) then
				local nm = NPC.GetUnitName(n) or ""
				if pred(nm, n) then
					local o = Entity.GetAbsOrigin(n)
					local d = (o - hpos_room):Length2D()
					if d <= (max_r or 4600) then
						local vis = plates.point_visible(o)
						list[#list + 1] = {n = n, o = o, d = d, vis = vis}
					end
				end
			end
		end
		if #list == 0 then return nil, math.huge end
		local best_it, best_sc = nil, math.huge
		for _, it in ipairs(list) do
			-- Use near_path_ok (checks 150u walkable ring) so shopkeepers behind counters / NPCs on unwalkable rugs always match!
			local ok, plen = plates.near_path_ok(hpos_room, it.o, 150)
			if ok then
				local sc = plen
				-- Adjacent/previous backstage behind a closed fence sits in fog of war: strongly prefer lit targets
				if it.vis == false then sc = sc + 2800 end
				-- Huge detour ratio usually means looping through another sector/wall gap
				if it.d > 260 and plen > it.d * 2.8 + 750 then sc = sc + 2200 end
				if sc < best_sc then best_sc, best_it = sc, it end
			end
		end
		if best_it then return best_it.n, best_it.d end
		return nil, math.huge
	end
	-- Note: post-round heal is granted automatically as a buff; the backstage shrine is decorative only.
	if not ui.objectives:Get() then return false end
	-- The elite chest first, on entering the backstage, then what it dropped, and only then the door prize,
	-- the NPCs and the shop (from the v2.4.2 script by another author: it went to the shop first)
	if wants("OpenEliteChest") then
		local chest = pick_room_npc(function(name, n)
			return name == "npc_dota_dark_carnival_elite_chest" and now() >= ((run.chest_left or {})[n] or 0)
		end, 4200)
		if chest and plates.open_elite_chest(hero, chest) then return true end
	end
	-- What lies on the floor for us, at any time in the airlock: an augment out of a chest a teammate opened
	-- (the user, test of 2026-12-09: "Island Elixir" lay by the shop, a teammate said "an augment here", and
	-- the hero walked past to Doozy and the plate; the floor was looked at only in the 1.6 s after a channel
	-- of our own on a chest). floor_item_step takes only ours, gives up on one in 4 s and leaves it a minute.
	if plates.floor_item_step(hero, 1800) then return true end
	if now() < (run.chest_loot_until or 0) then
		local thing, kind = plates.pickup_target(hero, hpos_room, 1600)
		if thing and kind == "drop" then
			set_task("pickup")
			walk_to(Entity.GetAbsOrigin(thing))
			return true
		end
	end
	if wants("ClaimDoorPrize") then
		local npc = pick_room_npc(function(name)
			return name:find("door_prize", 1, true) ~= nil
		end, 4600)
		if npc and plates.watch_approach(hero, npc, "door_prize") then
			set_task("talk", "door prize"); talk_to(npc); return true
		end
	end
	local function is_event_npc(name)
		if not name or name == "" or name == SHOPKEEPER or name:find("door_prize", 1, true) then return false end
		if name:find(NPC_PREFIX, 1, true) == 1 then return true end
		if name:find("^npc_dota_dark_carnival_") then
			if name:find("shrine", 1, true) or name:find("chest", 1, true) or name:find("crate", 1, true)
				or name:find("vase", 1, true) or name:find("thinker", 1, true) or name:find("airlock", 1, true)
				or name:find("button", 1, true) or name:find("frog", 1, true) or name:find("broodmother", 1, true)
				or name:find("vip", 1, true) or name:find("prison", 1, true) or name:find("outpost", 1, true)
				or name:find("ringmaster_box", 1, true) or name:find("lamp", 1, true) or name:find("rope", 1, true)
				or name:find("tombstone", 1, true) then
				return false
			end
			for _, kw in ipairs(EVENT_NPC_WORDS) do
				if name:find(kw, 1, true) then return true end
			end
		end
		return false
	end
	local function approach_event_npc(npc)
		if not plates.watch_approach(hero, npc, NPC.GetUnitName(npc)) then return false end
		local idx = Entity.GetIndex(npc)
		local t = now()
		local w = run.talk_watch
		-- (right beside the NPC for 3 s with no dialog: it won't open one for us - one already used; the 11 s
		-- limit alone kept the hero standing at it, eighteenth test)
		local d_npc = (Entity.GetAbsOrigin(npc) - Entity.GetAbsOrigin(hero)):Length2D()
		local near = d_npc <= 260
		if w and w.idx == idx then
			if near then w.near_since = w.near_since or t else w.near_since = nil end
			-- the 11 s count only the time without getting closer: a long walk (2400 to Doozy, test of
			-- 2026-12-09, with a detour) ran out on the doorstep
			if d_npc < (w.best_d or math.huge) - 150 then w.best_d, w.since = d_npc, t end
		end
		if not w or w.idx ~= idx then
			run.talk_watch = {idx = idx, since = t, near_since = near and t or nil, best_d = d_npc}
		elseif t - w.since > 11 or (w.near_since and t - w.near_since > 3 and not run.dialog) then
			log("talk timeout", NPC.GetUnitName(npc), idx)
			run.talked[idx] = "timeout"
			run.talk_watch = nil
			return false
		end
		set_task("talk", NPC.GetUnitName(npc):gsub("^" .. NPC_PREFIX, ""):gsub("^npc_dota_dark_carnival_", ""))
		talk_to(npc)
		return true
	end
	if wants("TalkToEventNPC") then
		local npc = pick_room_npc(function(name, n)
			return is_event_npc(name) and not run.talked[Entity.GetIndex(n)]
		end, 4800)
		if not npc and now() - (run.last_dialog_end or -99) > 3.2 then
			-- Objective still incomplete after visiting all known NPCs: retry dismissed/walked/timed-out ones (up to 3x)
			run.talk_retries = run.talk_retries or {}
			local best, best_pri, best_d
			local hpos = Entity.GetAbsOrigin(hero)
			for _, n in ipairs(NPCs.GetAll()) do
				if n ~= hero and Entity.IsAlive(n) and in_this_room(n) then
					local name = NPC.GetUnitName(n)
					local idx = Entity.GetIndex(n)
					local tries = run.talk_retries[idx] or 0
					if is_event_npc(name) and tries < 3 then
						local o = Entity.GetAbsOrigin(n)
						local d = (o - hpos):Length2D()
						if d <= 4400 and plates.path_ok(hpos, o) then
							local st = run.talked[idx]
							local pri = (st == "walked" and 1) or (st == "dismiss" and 2) or (st == "timeout" and 3) or 4
							if not best or pri < best_pri or (pri == best_pri and d < best_d) then
								best, best_pri, best_d = n, pri, d
							end
						end
					end
				end
			end
			if best then
				local bidx = Entity.GetIndex(best)
				run.talk_retries[bidx] = (run.talk_retries[bidx] or 0) + 1
				run.talked[bidx] = nil
				log("talk retry", NPC.GetUnitName(best), run.talk_retries[bidx])
				npc = best
			end
		end
		if npc and approach_event_npc(npc) then return true end
	end
	if wants("GoShopping") and now() - (run.shop_closed or -99) > 4 then
		run.shop_finishes = run.shop_finishes or {}
		local npc = pick_room_npc(function(name, n)
			local idx = Entity.GetIndex(n)
			return name == SHOPKEEPER and (run.shop_finishes[idx] or 0) == 0 and run.talked[idx] ~= "timeout"
		end, 4800)
		if npc and plates.watch_approach(hero, npc, "shopkeeper") then
			local idx = Entity.GetIndex(npc)
			local t = now()
			local w = run.talk_watch
			if not w or w.idx ~= idx then
				run.talk_watch = {idx = idx, since = t}
			elseif t - w.since > 14 then
				log("shop talk timeout", idx)
				run.talked[idx] = "timeout"
				run.talk_watch = nil
				npc = nil
			end
			if npc then set_task("shop"); talk_to(npc); return true end
		end
	end
	-- Multi-NPC / silent-HUD airlocks: visit any unvisited event NPC (or shopkeeper if GoShopping wasn't listed)
	-- inside the current airlock room before parking on the pressure plate. Not once the HUD shows the talk
	-- done: after a reload of the scripts mid-airlock (the hero made anew) the visits were forgotten, and the
	-- hero stood at Splashy, already talked to, until the player walked it to the plate (eighteenth test).
	if run.in_airlock and (now() - (run.airlock_at or now())) < 65 then
		local extra = run.objectives.TalkToEventNPC ~= true and pick_room_npc(function(name, n)
			local idx = Entity.GetIndex(n)
			return is_event_npc(name) and not run.talked[idx] and (run.visits[idx] or 0) == 0
		end, 4200) or nil
		if extra and approach_event_npc(extra) then return true end
		if run.objectives.GoShopping == nil and now() - (run.shop_closed or -99) > 4 then
			run.shop_finishes = run.shop_finishes or {}
			local shop_npc = pick_room_npc(function(name, n)
				local idx = Entity.GetIndex(n)
				return name == SHOPKEEPER and not run.talked[idx] and (run.visits[idx] or 0) == 0 and (run.shop_finishes[idx] or 0) == 0
			end, 4200)
			if shop_npc and approach_event_npc(shop_npc) then
				set_task("shop")
				return true
			end
		end
	end
	run.talk_watch = nil
	run.approach_watch = nil
	-- our own drops on the floor (the chest's, a boss's) before the plate
	if ui.objectives:Get() and plates.floor_item_step(hero, 2200) then return true end
	if wants("StandOnPressurePlate") or run.in_airlock then
		if stand_on_plate(hero) then return true end
	end
	if run.in_airlock and plates.explore_corridor(hero) then return true end
	return false
end

local function stage_step(hero)
	local pos = Entity.GetAbsOrigin(hero)
	if not run.safe then run.safe = pos end
	run.survive_boss = ui.fight:Get() and wants("DefeatBoss") and boss_out_of_reach(hero)
	if ui.sideshows:Get() and run.encounter:find("^bonus_") and sideshow_step(hero) then return true end
	-- Explicit pressure-plate objective outside airlock (e.g. stage start/transition 2x2 buttons). Done or
	-- not, while the round hasn't begun (its 15 s count, before ui_notification 19, 20 s at most) the hero
	-- stays on its plate: once the plate showed done the hero went for a crate and the drops and came back,
	-- the plate undone each time, three times in the count (test of 2026-12-09, "it breaks crates and takes
	-- the potions before the round has even begun").
	local pre_round = run.objectives ~= nil and run.objectives.StandOnPressurePlate == true and run.round_started == false
		and not run.in_airlock and now() - (run.stage_start_at or -99) < 20
	if ui.objectives:Get() and (wants("StandOnPressurePlate") or pre_round) then
		local near_e = ui.fight:Get() and fight.enemies(hero, pos, 600) or {}
		if #near_e == 0 then
			if stand_on_plate(hero) then return true end
			if sready.step(hero, "plate", nil, {quad_ok = true}) then return true end
			-- the buttons still deeper in the fog: on into the room until they come into sight (from the v2.4.2
			-- script by another author)
			if plates.walk_into_fog(hero, pos) then return true end
		end
	end
	-- R'shan is coming / gate is ACTUALLY open (or boss is dead!): prioritize entering the exit immediately.
	-- Never fake `open = true` while a timed Survive/DefeatBoss clock is still running (GetBackstage can sit false early!).
	if wants("DefeatBoss") and not run.backstage_event and not run.arrow and (run.backstage_open or run.boss_killed) then
		run.backstage_open, run.boss_killed, run.backstage_since = false, false, nil
	end
	local open = backstage_open()
	-- Extra boss-stage safeguard: ONLY after DefeatBoss is no longer pending (DefeatBoss ~= false),
	-- at least 15s into the stage, with no live boss nearby, AND an ally on a ready plate >1200u away
	-- from the starting airlock (so lingering ready-plate modifiers right at stage transition NEVER false-trigger!).
	run.stage_start_at = run.stage_start_at or now()
	if not open and run.had_boss_obj and run.objectives.DefeatBoss ~= false
		and (now() - run.stage_start_at) >= 15 then
		local _, rpeers = plates.ally_info(hero)
		local far_ready = false
		for _, rp in ipairs(rpeers) do
			if not run.stage_start_pos or (rp.pos - run.stage_start_pos):Length2D() > 1200 then
				far_ready = true
				break
			end
		end
		if far_ready then
			local boss_alive = false
			for _, u in ipairs(fight.enemies(hero, pos, 4500)) do
				local un = NPC.GetUnitName(u.npc) or ""
				if un:find("_automaton$") or (spot.is_boss_unit and spot.is_boss_unit(un)) then
					boss_alive = true
					break
				end
			end
			if not boss_alive then
				run.boss_killed = true
				run.backstage_open = true
				open = true
				log("gate OPEN (ally on ready plate after boss)")
			end
		end
	end
	local want_exit = ui.objectives:Get() and open
		and (wants("GetBackstage") or run.backstage_open or run.boss_killed
			or run.objectives.Survive == true or run.objectives.DefeatBoss == true or run.arrow ~= nil)
	local exit_goal = want_exit and (run.arrow or exit_spot(hero, true) or hint_spot(hero)) or nil
	if want_exit and exit_goal then
		-- a find on the floor for us first (a tome: stats for good), with nobody close and no clock running
		-- short (once a stage is won the clock reads 0: nothing is counting down to the way out, game logs)
		local left_now = phase_left()
		if not (left_now and left_now > 0 and left_now <= 15) and #fight.enemies(hero, pos, 600) == 0
			and plates.floor_item_step(hero, 1600) then
			return true
		end
		local t_now = now()
		if not run.backstage_since then
			-- Gate JUST opened: drop any old retreat/kite heading immediately so we turn straight toward the door!
			run.backstage_since = t_now
			run.spot, run.path, run.mv, run.last_move, run.stuck_dirs = nil, nil, nil, nil, nil
			run.walk_detour, run.walk_direct = nil, nil
			shared.kiting_until = 0
			log("gate OPEN -> rushing exit", string.format("%.0f,%.0f (d=%.0f)", exit_goal.x, exit_goal.y, (exit_goal - pos):Length2D()))
		end
		local rush_s = t_now - run.backstage_since
		local dist_exit = (exit_goal - pos):Length2D()
		local eff_exit = path_length(pos, exit_goal)
		local hp = hp_frac(hero)
		local exit_wp = waypoint(pos, exit_goal)
		-- Pop Phase Boots / Bearings / Drums / Striders while rushing the open door to slip past mobs & reach exit faster
		if ui.items:Get() and dist_exit > 140 then
			local mana_now = NPC.GetMana(hero)
			for _, spd_name in ipairs({"item_phase_boots", "item_dc_boots_of_bearing", "item_boots_of_bearing", "item_ancient_janggo", "item_dc_mistwoods_striders", "item_spider_legs"}) do
				local sb = NPC.GetItem(hero, spd_name, true)
				if sb and not (Ability.IsPassive and Ability.IsPassive(sb)) and Ability.IsCastable(sb, mana_now) then
					Ability.CastNoTarget(sb, false, ext.enabled(), true, TAG)
					break
				end
			end
		end
		-- A step inward from the doorway (below), once begun, is walked to its end: 240 from the door the hero
		-- was no longer "at the door", was sent back to it, and from there inward again - back and forth every
		-- half second for 20 s (eighteenth test, 2026-12-09, a Survive stage: the door and an ally 1000 behind it)
		local inward = run.inward
		if inward and (t_now > inward.until_t or (inward.to - pos):Length2D() <= 150 or (inward.door - exit_goal):Length2D() > 300
			or #fight.enemies(hero, pos, 360) > 0) then
			inward, run.inward = nil, nil
		end
		if inward then
			set_task("backstage")
			walk_to(inward.to, false)
			return true
		end
		-- Only treat ourselves as "at the doorway" when we are ACTUALLY close along the walkable path
		-- (prevents false doorway triggers when standing <240u across a black chasm or fence from the arch!)
		local at_door = dist_exit <= 240 and (eff_exit <= 380 or clear_line(pos, exit_goal))
		if at_door then
			-- If we already crossed the open curtain before HUD toggles HasClass("Airlock"),
			-- step inward toward ready/grouped allies or a reachable room NPC (never stop at the decorative shrine).
			if #fight.enemies(hero, pos, 360) == 0 then
				local _, rpeers, team_c = plates.ally_info(hero)
				local inner_tgt = (rpeers[1] and rpeers[1].pos) or nil
				if not inner_tgt and team_c and (team_c - pos):Length2D() > 360
					and (not run.safe or (team_c - run.safe):Length2D() > (exit_goal - run.safe):Length2D() + 100)
					and plates.path_ok(pos, team_c) then
					inner_tgt = team_c
				end
				if not inner_tgt then
					local rn = nearest_npc(hero, function(name, n)
						if plates.is_old_npc(n) or plates.is_bad_npc(n) then return false end
						return name:find(NPC_PREFIX, 1, true) == 1 or name == SHOPKEEPER
							or name == "npc_dota_dark_carnival_elite_chest" or name:find("door_prize", 1, true) ~= nil
					end, 1600)
					if rn then
						local ro = Entity.GetAbsOrigin(rn)
						if (ro - pos):Length2D() > 180 and plates.point_visible(ro) ~= false and plates.path_ok(pos, ro) then
							inner_tgt = ro
						end
					end
				end
				if inner_tgt then
					-- (up to 8 s, and not after it once: a step inward that led nowhere isn't tried again from this door)
					local tried = run.inward_tried
					if not (tried and (tried - exit_goal):Length2D() < 300) then
						run.inward = {to = inner_tgt, door = exit_goal, until_t = t_now + 8}
						run.inward_tried = exit_goal
						log("backstage: stepping inward to", string.format("%.0f,%.0f", inner_tgt.x, inner_tgt.y))
						set_task("backstage")
						walk_to(inner_tgt, false)
						return true
					end
				end
			end
			local plate_done = run.objectives and (
				run.objectives.StandOnPressurePlate == true
				or (run.objectives.GetBackstage == true and run.objectives.StandOnPressurePlate == nil)
			)
			local al = find_airlock(hero)
			if not plate_done and al and (Entity.GetAbsOrigin(al) - exit_goal):Length2D() < 650 then
				if stand_on_plate(hero, exit_goal, 550) then return true end
			end
			-- Prevent plate_go <-> backstage oscillation: never chase a distant/completed plate (e.g. 884u back in arena)
			-- when already standing at the exit doorway! Only step onto active plates within 480u of exit_goal.
			if not plate_done and run.plate_spot and (run.plate_spot - exit_goal):Length2D() <= 480 and dist_exit <= 520 then
				if stand_on_plate(hero, exit_goal, 480) then return true end
			end
			if dist_exit > 110 then
				set_task("backstage")
				ext.exit_walk(hero, exit_goal)
				return true
			end
			if not plate_done and stand_on_plate(hero, exit_goal, 480) then return true end
			-- No local active plate near exit: stand still at doorway instead of ping-ponging
			set_task("backstage", "wait")
			ext.idle_spam(hero)
			return true
		end
		local units = ui.fight:Get() and fight.enemies(hero, pos, 950) or {}
		-- Check lane threat along the actual A* waypoint direction (NOT straight across a chasm!)
		local lane_threat = 0
		local wp_dist = (exit_wp - pos):Length2D()
		if wp_dist > 1 and #units > 0 then
			local dx, dy = (exit_wp.x - pos.x) / wp_dist, (exit_wp.y - pos.y) / wp_dist
			local check_len = math.min(wp_dist, 720)
			for _, u in ipairs(units) do
				local ux, uy = u.x - pos.x, u.y - pos.y
				local proj = ux * dx + uy * dy
				if proj > -40 and proj < check_len then
					local perp = math.abs(ux * (-dy) + uy * dx)
					if perp < 195 + (u.hull or 24) then
						lane_threat = lane_threat + (u.threat or u.weight or 1)
					end
				end
			end
		end
		local lane_clear = lane_threat <= 3.5
		-- Wide boss arenas can be 2500-4000u across: always commit to the open exit when boss is dead or lane is clear!
		local boss_done = run.boss_killed or run.objectives.DefeatBoss == true
		local direct_commit = (boss_done and (#units == 0 or lane_clear or rush_s > 2.5) and hp > 0.18)
			or (lane_clear and eff_exit <= 4200 and hp > 0.22)
			or (eff_exit <= 760 and hp > 0.20)
			or (eff_exit <= 1280 and hp > 0.36)
			or (rush_s > 5 and eff_exit <= 4200 and hp > 0.22)
		if direct_commit then
			sustain(hero)
			if ui.fight:Get() and #units > 0 then
				-- Instant/fast spells, shields (Crimson/Pipe), heals on the move
				if fight_step(hero, units, true, true, {kiting = true, max_cp = eff_exit > 480 and 0.22 or 0.05}) then
					set_task("backstage")
					return true
				end
				if stalled(pos, exit_goal, 1.8) and not NPC.IsStunned(hero) then
					local blk, bd
					for _, u in ipairs(units) do
						local ud = fight.dist(pos.x, pos.y, u.x, u.y)
						if ud < 230 and (not bd or ud < bd) then blk, bd = u, ud end
					end
					if blk then
						set_task("backstage")
						order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, blk.npc)
						return true
					end
				end
			end
			set_task("backstage")
			ext.exit_walk(hero, exit_goal)
			return true
		end
		if ui.fight:Get() and #units > 0 then
			local rush_pull = math.min(10.0, 5.2 + (eff_exit < 1400 and 2.2 or 0) + math.min(2.6, rush_s * 0.30))
			combat_step(hero, units, exit_wp, rush_pull, nil, exit_goal, true)
			set_task("backstage")
			return true
		end
		set_task("backstage")
		ext.exit_walk(hero, exit_goal)
		return true
	else
		run.backstage_since = nil
	end
	-- Adaptive exit positioning on Survive stages:
	-- On easy/safe rooms (healthy HP, manageable crowd), fight actively across the ENTIRE arena for 3★ Cogs & gold
	-- instead of camping AFK next to a closed door 35s early! Pull back early only when low HP, overwhelmed,
	-- near the end of the clock, or when the user chose "Safe (hold exit)".
	local hold, hold_exit, hold_left, hunt_reach, corridor_goal, anchor_pull
	local emode = ui.exit_mode and ui.exit_mode:Get() or 0 -- 0=Smart, 1=Aggressive, 2=Safe
	if emode == 3 then emode = 0 end
	if ui.objectives:Get() and wants("Survive") and not wants("DefeatBoss") then
		local left = phase_left()
		local exit = left and exit_spot(hero)
		if exit then
			hold_exit, hold_left = exit, left
			hold = hold_spot(exit)
			if run.hold_override and now() >= run.hold_override.until_t then run.hold_override = nil end
			local d = (hold - pos):Length2D()
			local plen = path_length(pos, hold)
			local corridor = plen > d * 1.45 and plen > 1400
			local eff_d = math.max(d, plen)
			local speed = math.max(200, NPC.GetMoveSpeed(hero))
			local travel = math.max(1.25 * plen, 1.55 * d) / speed
			-- The far the exit, the less the straight line and our flat grid are worth: in the fourth test
			-- (2026-12-09) the hero left for an exit 3800 away with 20 s on the clock, found the short way
			-- shut, and the clock ran out with 3800 still to go.
			if d > 3200 then travel = travel * 1.6 elseif d > 2000 then travel = travel * 1.3 end
			local hp_now = hp_frac(hero)
			local units = ui.fight:Get() and fight.enemies(hero, pos, 1050) or {}
			local cw = 0
			for _, u in ipairs(units) do cw = cw + (u.weight or 1) end
			local overwhelmed = cw > engage_limit(hero, hp_now) * 0.92
			local in_danger = hp_now < 0.46 or overwhelmed
			-- Buffer before gate opens: Safe=18s, Smart=8s (15s when hurt/overwhelmed, 12s in long corridors), Aggressive=5s
			local buf = routines.exit_buffer(emode, in_danger, corridor)
			local flood = left < travel + buf
			if not flood and ui.optional:Get() and optional_safe(hero) and optional_step(hero) then return true end
			local leash = left <= 6 and 210 or (flood and (in_danger and 380 or 540) or (emode == 2 and 1200 or 2600))
			-- Gentle kite bias toward exit early; tighten only during the final approach
			local pull_win = emode == 2 and 34 or (in_danger and 24 or 16)
			if left <= math.max(10, buf + 3) then
				anchor_pull = 1.25 + (1 - left / math.max(10, buf + 3)) * 1.15
			elseif left <= pull_win then
				anchor_pull = 0.38 + (pull_win - left) / math.max(6, pull_win) * 0.55
			else
				anchor_pull = (emode == 2 and 0.28) or (in_danger and 0.24) or 0.08
			end
			local hurt = not flood and hp_now < 0.42
			-- Never truncate room reach 36s early on easy rooms! Only shrink when clock approaches `travel + buf`.
			local shrink_t = emode == 2 and 30 or (in_danger and 18 or (emode == 1 and 8 or 11))
			local reach = math.max(leash, (left - shrink_t) * speed * 0.78)
			local fighting = (not flood or (left > 6 and d <= 850 and not in_danger)) and #units > 0 and eff_d <= reach
			hunt_reach = routines.hunt_range(emode, left, reach, in_danger)
			if fighting then run.progress = nil end
			if corridor and fighting and eff_d > leash then corridor_goal = hold end
			local stuck, closest, slow = false, nil, 0
			local far = eff_d > (flood and leash or reach)
			-- Close to the end of the clock 10 s is all the time there is: 2.5 s without getting nearer, with
			-- or without enemies about, and the hero holds where it got to and fights from there. It pushed
			-- into the closed door for the last 5 s of a stage (second test, 2026-12-09).
			if far and not hurt and not fighting then stuck, closest, slow = stalled(pos, hold, (flood and d <= 900) and 2.5 or 10) end
			-- (and its own stand-still clock for that last stretch: stalled() waits 3.5 s for a hero that
			-- doesn't move at all)
			if flood and not hurt and not fighting and d > 120 and d <= 900 then
				local hs = run.hold_stand
				if not hs or (hs.pos - pos):Length2D() > 70 then
					run.hold_stand = {pos = pos, t = now()}
				elseif now() - hs.t > 1.6 then
					stuck, closest = true, pos
				end
			else
				run.hold_stand = nil
			end
			-- The way to the door blocked (a house the walkable grid doesn't know of, the town map): the way a
			-- teammate went to it, or to a teammate standing at it - the game's own walk there goes round. Only
			-- with neither is the hero held where it got to: it held in a corner 600 off the door with the way
			-- round behind it, "and there was no getting backstage from there" (test of 2026-12-09).
			-- (once on that way, on it 4 s at a time: back on the straight walk the hero pushed into the wall again)
			local trail_on = run.hold_trail ~= nil and now() < (run.hold_trail.until_t or 0)
			if (stuck or trail_on) and hold_exit and not hurt and not fighting and (#units == 0 or (flood and d <= 900)) then
				local hm = run.hold_trail
				if not hm or (hm.goal - hold_exit):Length2D() > 300 or now() - (hm.seen or 0) > 3 then
					hm = {goal = hold_exit}
					run.hold_trail = hm
				end
				hm.seen = now()
				local tp = ext.trail_step(pos, hold_exit, hm)
				if tp and (tp - pos):Length2D() > 120 then
					hm.until_t = now() + 4
					if now() >= (hm.log_at or 0) then
						hm.log_at = now() + 4
						log("exit hold: no way straight, the teammates' way", string.format("%.0f,%.0f", tp.x, tp.y))
					end
					run.hold_override, run.progress = nil, nil
					set_task("to_exit", "trail")
					move_to(tp, false)
					return true
				end
			end
			if stuck and closest and (#units == 0 or (flood and d <= 900)) and not run.hold_override then
				run.hold_override = {pos = closest, until_t = now() + 12}
				run.progress = nil
				log("exit hold out of reach, waiting at", string.format("%.0f,%.0f", closest.x, closest.y))
				hold, d, eff_d = closest, (closest - pos):Length2D(), (closest - pos):Length2D()
				far = eff_d > (flood and leash or reach)
			end
			if far and not hurt and not fighting then
				local urgency = flood and math.min(3.5, math.max(1.5, (travel + buf - left) / 4.2)) or (corridor and 1.35 or 1.15)
				if flood then urgency = math.min(4.0, urgency + math.min(1.6, slow / 5.5)) end
				if ui.fight:Get() and #units > 0 then
					combat_step(hero, units, waypoint(pos, hold), urgency, hold, hold)
					set_task("to_exit")
					return true
				end
				-- Even when no enemies are inside 1050u, toss long-range spells/buffs if chasing mobs are in 1250u
				if ui.fight:Get() then
					local poke = fight.enemies(hero, pos, 1250)
					if #poke > 0 and fight_step(hero, poke, true, true, {kiting = true, max_cp = 0.25}) then
						set_task("to_exit")
						return true
					end
				end
				set_task("to_exit")
				walk_to(hold)
				return true
			end
		end
	elseif run.survive_boss then
		-- When surviving an unkillable Act 1/2 boss clock, also lean evasion toward the exit in the last 28s
		local left = phase_left()
		local exit = left and left <= 28 and exit_spot(hero)
		if exit then
			hold, hold_exit, hold_left = hold_spot(exit), exit, left
			anchor_pull = left <= 12 and 1.85 or 0.85
		end
	end
	-- optional objective first, unless something is already on top of us
	if not hold and ui.optional:Get() and wants("Survive") and optional_safe(hero) and optional_step(hero) then return true end
	-- On non-timed gauntlet/corridor stages (no Survive / DefeatBoss), keep advancing toward exit/hint while fighting
	local push_goal = corridor_goal
	if not push_goal and ui.objectives:Get() and not wants("Survive") and not wants("DefeatBoss") then
		push_goal = (open and run.arrow) or hint_spot(hero) or (not run.timed_stage and exit_spot(hero)) or nil
	end
	-- a boss stage also by its name (the final one starts with an empty objective list) or by a boss anywhere
	-- on the map, met or not (from the v2.4.2/2.4.3 script by another author)
	local enc_l = (run.encounter or ""):lower()
	local is_boss_enc = enc_l:find("boss", 1, true) ~= nil or enc_l:find("cogliacci", 1, true) ~= nil
		or enc_l:find("automaton", 1, true) ~= nil
	local live_boss_pos, live_boss_inv
	if not open and not run.boss_killed then
		local _
		_, live_boss_pos, live_boss_inv = spot.find_any_boss(hero, pos)
	end
	local is_boss_stage = (not open and not run.boss_killed)
		and (wants("DefeatBoss") or spot.boss ~= nil or live_boss_pos ~= nil or is_boss_enc)
	if ui.fight:Get() then
		-- Boss arenas (esp. Puppet King / Cogliacci) are wide circles; engage up to 2200u before dropping to far hunt
		local raw_units = fight.enemies(hero, pos, is_boss_stage and 2200 or 1400)
		local units, has_reach = spot.filter_reachable(pos, raw_units, now())
		if #units > 0 and (has_reach or not is_boss_stage) then
			run.combat_since = run.combat_since or now()
			run.combat_last = now()
			if push_goal and (push_goal - pos):Length2D() > 280 then
				local p_pull = corridor_goal and 1.15 or 1.45
				if combat_step(hero, units, waypoint(pos, push_goal), p_pull, nil, push_goal) then return true end
			else
				-- near the exit (or kiting a wave before the gate opens), gently lean toward `hold`
				if combat_step(hero, units, nil, anchor_pull, hold) then return true end
			end
		else
			run.combat_since = nil
		end
	end
	-- Quiet room button/plate pickup: if an ally already stands on a pressure plate (or >=2 allies
	-- are clustered by a 2x2 button group while no enemies or long survive timer remain), join them!
	-- Also in the boss stage while nothing is fighting there yet (its 4-button start), with the cluster
	-- looked for ahead even while the team still stands at the entrance, never the entrance's own pads
	-- (from the v2.4.2 script by another author)
	local quiet_room = #fight.enemies(hero, pos, 3200) == 0
	if (not is_boss_stage or open or quiet_room) and ui.objectives:Get() and (not wants("Survive") or (hold_left and hold_left <= 4)) then
		local _, rpeers, team_c = plates.ally_info(hero)
		if #rpeers > 0 then
			if stand_on_plate(hero) then return true end
			if sready.step(hero, "plate", rpeers[1].pos, {rect_ok = true, quad_ok = true}) then return true end
		elseif #fight.enemies(hero, pos, 2000) == 0 then
			local team_ahead = team_c ~= nil and (team_c - pos):Length2D() > 500
			local start_pads = is_boss_stage or wants("StandOnPressurePlate")
			if team_ahead or (start_pads and not open) then
				local cl_anchor = team_ahead and team_c or (hint_spot(hero) or run.arrow or pos)
				local cl = plates.find_cluster(hero, cl_anchor, 4200, (not open) and run.stage_start_pos or nil, 680)
				if #cl >= 3 and (start_pads or (cl[1] - team_c):Length2D() <= 750) then
					if stand_on_plate(hero) then return true end
					if sready.step(hero, "plate", cl[1], {rect_ok = true, quad_ok = true}) then return true end
				end
			end
			-- Wide 4-corner minigame button room without ready modifiers: 3 stationary allies at rectangle corners
			if not open and sready.step(hero, "plate", team_c, {strict = true, rect_ok = true}) then return true end
		end
	end
	if ui.objectives:Get() and open and (wants("GetBackstage") or (run.arrow and not wants("Survive") and not wants("DefeatBoss"))) then
		-- what is lying about for us first: the stage is won, and the way out stays open
		if plates.floor_item_step(hero, 1600) then return true end
		if run.arrow then
			if (run.arrow - pos):Length2D() > 250 then
				set_task("backstage")
				walk_to(run.arrow)
				return true
			end
			return stand_on_plate(hero)
		end
	end
	if ui.objectives:Get() and wants("OpenEliteChest") then
		local chest = nearest_npc(hero, function(name) return name == "npc_dota_dark_carnival_elite_chest" end)
		if chest then set_task("chest"); talk_to(chest); return true end
	end
	if not hold and ui.optional:Get() and wants("Survive") and optional_step(hero) then return true end
	if sustain(hero) then return true end
	if ui.fight:Get() then
		if not spot.active then
			if #fight.enemies(hero, pos, 700) == 0 and plates.floor_item_step(hero, 1200) then return true end
			-- No crate to break with the way out open or a fight a moment ago: with enemies at the edge of sight
			-- the hero went for the exit one think and back to a crate the next, 47 times in the seventeenth test
			-- (2026-12-09). Drops lying about are still taken. Not in a boss's stage either: at the final boss's
			-- start the hero spent 10 s on two crates by the entrance, one out of reach, while the team went in
			-- (test of 2026-12-09, "he doesn't go out to the boss fight by himself").
			local thing, kind = plates.pickup_target(hero, pos, 900,
				{no_crates = open or is_boss_stage or now() - (run.combat_last or -99) < 2.5})
			if thing then
				set_task("pickup")
				if kind == "drop" then
					walk_to(Entity.GetAbsOrigin(thing))
				elseif not (run.last_move and run.last_move.attack_target == thing) then
					order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, thing)
					run.last_move = {attack_target = thing, pos = Entity.GetAbsOrigin(thing), until_t = now() + 3}
				end
				return true
			end
		end
		-- nothing close: go after the enemy cheapest to reach and fight (skip unreachable grandstand units;
		-- on boss arenas prioritize the boss directly instead of penalizing its weight as a "pack").
		local t_now = now()
		local fresh_stage = (t_now - (run.stage_start_at or 0)) < 7.0
		local hunt_r = (fresh_stage and not is_boss_stage) and 2400 or 9000
		local raw_far = fight.enemies(hero, pos, hunt_r)
		local far, far_reach = spot.filter_reachable(pos, raw_far, t_now)
		local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
		local prev_rm = fresh_stage and run.prev_room_pos or nil
		local cur_exit = fresh_stage and exit_spot(hero) or nil
		local my_exit_d = cur_exit and fight.dist(pos.x, pos.y, cur_exit.x, cur_exit.y) or nil
		local my_prev_d = prev_rm and fight.dist(pos.x, pos.y, prev_rm.x, prev_rm.y) or nil
		local target, target_pack, best = nil, 0, math.huge
		if not spot.active and (far_reach or not is_boss_stage) then
			for _, u in ipairs(far) do
				-- On the first 7s after ui_notification 0, ignore straggler enemies lingering in the previous room behind us
				local du = fight.dist(pos.x, pos.y, u.x, u.y)
				local behind_prev = false
				if fresh_stage and du > 1050 then
					if cur_exit and my_exit_d and fight.dist(u.x, u.y, cur_exit.x, cur_exit.y) > my_exit_d + 950 then
						behind_prev = true
					elseif prev_rm and my_prev_d and fight.dist(u.x, u.y, prev_rm.x, prev_rm.y) + 600 < my_prev_d then
						behind_prev = true
					end
				end
				-- holding the exit: keep hunting widely early; tighten smoothly as the door is about to open
				if not behind_prev and (not hold or fight.dist(hold.x, hold.y, u.x, u.y) <= (hunt_reach or 1800)) then
					local pack = 0
					if not is_boss_stage then
						local ux, uy = u.x, u.y
						for _, o in ipairs(far) do
							local odx, ody = ux - o.x, uy - o.y
							if odx * odx + ody * ody < 490000 then pack = pack + o.weight end
						end
					end
					local score = du + 500 * pack - ((is_boss_stage and u.big) and 550 or 0)
					-- a boss or a nightmare hero is what the walk is for (its own weight counted as a pack of
					-- three before, so a lone creep further off won)
					if u.prize then score = score - 2000 end
					if score < best then target, target_pack, best = u, pack, score end
				end
			end
		end
		if target then
			local tvec = Vector(target.x, target.y, pos.z)
			if stalled(pos, tvec, 2.8) then
				spot.mark_bad_target(target.npc, t_now, 9)
				log("unreachable hunt target skipped", target.name or "?")
			else
				-- a plain walk: the fight loop picks the target and the spacing once they're in sight
				local label = (is_boss_stage and target.big) and "approach" or (target_pack > engage_limit(hero, hp) and "pull" or "hunt")
				-- (not to the boss while his saws fly: see combat_step)
				if target.big and t_now < (shared.saws_until or 0) then
					set_task("hold")
					return true
				end
				set_task(label)
				walk_to(tvec)
				return true
			end
		end
		-- Boss temporarily invulnerable / off-arena (curtain/jump phase), or not in reach yet: toward him, to
		-- just outside his reach while he can't be hit (420) or into the hero's own range; with no boss seen,
		-- to the arena's middle (from the v2.4.2/2.4.3 script by another author: the hero stood at the door)
		if is_boss_stage and not spot.active then
			-- (not into the Puppet King's saws: see combat_step)
			if live_boss_pos and now() >= (shared.saws_until or 0) then
				local stand_off = live_boss_inv and 420 or math.max(180, (NPC.GetAttackRange(hero) or 150) - 40)
				if (live_boss_pos - pos):Length2D() > stand_off + 70 then
					set_task("approach")
					walk_to(spot.snap_walkable(live_boss_pos, 320) or live_boss_pos)
					return true
				end
			end
			local mid = spot.arena_center(hero, pos)
			if mid and (mid - pos):Length2D() > 240 then
				set_task("approach")
				walk_to(mid)
				return true
			end
			set_task("reposition")
			return true
		end
		if spot.active then
			set_task("spotlight_in")
			return true
		end
		if hold then
			local min_roam_t = emode == 2 and 20 or (emode == 1 and 7 or 10)
			-- Don't stand AFK at the closed door when healthy and plenty of time remains:
			-- do optional objectives, grab pickups/crates, or go help teammates fighting in the arena!
			if hp >= 0.48 and hold_left and hold_left > min_roam_t then
				if hold_left > min_roam_t + 3 and ui.optional:Get() and optional_safe(hero) and optional_step(hero) then
					return true
				end
				if not spot.active then
					local thing, kind = plates.pickup_target(hero, pos, 1900,
						{no_crates = now() - (run.combat_last or -99) < 2.5})
					if thing and (Entity.GetAbsOrigin(thing) - hold):Length2D() <= (hunt_reach or 2200) then
						set_task("pickup")
						if kind == "drop" then
							walk_to(Entity.GetAbsOrigin(thing))
						elseif not (run.last_move and run.last_move.attack_target == thing) then
							order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, thing)
							run.last_move = {attack_target = thing, pos = Entity.GetAbsOrigin(thing), until_t = now() + 3}
						end
						return true
					end
					-- If no mobs came to the exit yet, roam toward the active teammate cluster (that's where waves spawn!)
					if emode ~= 2 and hold_left > min_roam_t + 3 then
						local peers, _, team_c = plates.ally_info(hero)
						local roam = team_c or (peers[1] and peers[1].pos)
						local mspd = math.max(220, NPC.GetMoveSpeed(hero) or 320)
						local max_back = (hold_left - (emode == 1 and 6 or 9)) * mspd * 0.62
						if roam and (roam - pos):Length2D() > 520 and (roam - hold):Length2D() <= max_back then
							set_task("hunt")
							walk_to(roam)
							return true
						end
					end
				end
			end
			local wait_pt = (hold_left and hold_left <= 6 and hold_exit) and hold_exit or hold
			local tol = (hold_left and hold_left <= 8) and 130 or 200
			set_task("hold")
			if (hp >= 0.45 or (hold_left and hold_left <= 12)) and (wait_pt - pos):Length2D() > tol then
				walk_to(wait_pt)
			elseif ext.idle_spam(hero) then
				-- (there and waiting: wards and turret procs, see ext.idle_spam)
				set_task("hold", "spam")
			end
			return true
		end
		-- Corridor / gauntlet / post-boss fallback: when no visible mobs remain, walk ahead to exit / spawn next wave
		-- (never toward a closed exit in the Big Top Brawl: the fight is in the arena; from the v2.4 script)
		local brawl = run.encounter == "bonus_player_battle"
		local nav_goal = (open and (run.arrow or exit_spot(hero, true))) or hint_spot(hero)
			or (not brawl and ui.objectives:Get() and (open or not wants("DefeatBoss")) and exit_spot(hero, open)) or nil
		if nav_goal and (nav_goal - pos):Length2D() > 260 then
			set_task("to_exit")
			walk_to(nav_goal, true)
			return true
		end
		-- Pre-round start button / plate fallback when room is quiet and a button or ready peer is visible
		if ui.sideshows:Get() and sready.step(hero, "start", nil, {strict = true}) then
			return true
		end
	end
	set_task("idle")
	return false
end

-- Dead with a life left, the mode lets us pick where to come back (dark_carnival_respawn).
-- Always prefers teleporting close to the stage EXIT (open door, exit hold, direction hint, or the
-- forward-most living ally), stepping back progressively if the server rejects a spot near a closed gate.
local REVIVE_RINGS = {0, 260, 560, 950, 1450, 2100, 2900, 3600}
local function revive_goal(hero)
	if run.arrow then return run.arrow, true end
	local exit = exit_spot(hero)
	if exit then
		if backstage_open() then return exit, true end
		return (run.hold and run.hold.pos) or hold_spot(exit) or exit, false
	end
	if run.hold and run.hold.pos then return run.hold.pos, false end
	local hint = hint_spot(hero)
	if hint then return hint, false end
	if spot.active and spot.best then return spot.best, false end
	return nil, false
end

local function revive_spot(hero, center, rings, goal, goal_w, units)
	units = units or fight.enemies(hero, center, 4500)
	local best, best_c
	local z = center.z or Entity.GetAbsOrigin(hero).z
	for _, r in ipairs(rings) do
		for _, a in ipairs(r == 0 and {0} or RING) do
			local x, y = center.x + math.cos(a) * r, center.y + math.sin(a) * r
			if GridNav.IsTraversable(Vector(x, y, z)) and not shared.blocked_at(x, y) then
				local c = closed_cost(x, y, z)
				if shared.danger_at then c = c + (shared.danger_at(x, y) or 0) * 5 end
				for _, u in ipairs(units) do
					local d = fight.dist(x, y, u.x, u.y)
					if d < 950 then c = c + (u.weight or 1) * (950 - d) / 340 end
				end
				if goal then c = c + fight.dist(x, y, goal.x, goal.y) / (goal_w or 120) end
				if not best_c or c < best_c then best, best_c = Vector(x, y, z), c end
			end
		end
	end
	return best, best_c
end

local function pick_revive(hero)
	local ab = shared.hero_spell(hero, "dark_carnival_respawn")
	if not ab or Ability.IsHidden(ab) or Ability.GetCooldown(ab) > 0 then return end
	local t = now()
	-- If "done" came from a teammate's revive event and we're STILL dead after 4.5s with ability ready, retry!
	if run.revive_cast == "done" then
		if t - (run.revive_done_at or run.revive_at or t) < 4.5 then return end
		run.revive_cast = nil
		run.revive_step = 0
		log("revive: still dead after 4.5s, retrying toward exit")
	end
	-- Give each candidate 1.75s for the server to accept before stepping back one tier
	if run.revive_cast and t - (run.revive_at or t) < 1.75 then return end

	local fell = Entity.GetAbsOrigin(hero)
	local goal, gate_open = revive_goal(hero)
	local step = (run.revive_step or 0) + 1
	if step > 6 then step = 1 end
	run.revive_step = step

	-- Build ordered cascade anchored as close to the EXIT as the server accepts
	local team = Entity.GetTeamNum(hero)
	local fwd_ally, fwd_score = nil, math.huge
	for _, u in ipairs(NPCs.GetAll()) do
		if u ~= hero and Entity.IsAlive(u) and Entity.GetTeamNum(u) == team and NPC.IsHero(u) and not NPC.IsIllusion(u) then
			local up = Entity.GetAbsOrigin(u)
			local sc = goal and (up - goal):Length2D() or -(up - fell):Length2D()
			if sc < fwd_score then fwd_ally, fwd_score = up, sc end
		end
	end

	local best, best_c, tag_name
	local function try_step(s)
		if s == 1 and goal then
			-- Tier 1: right in front of the exit gate (slightly inset toward hero if gate is still closed)
			local anchor = goal
			if not gate_open and (goal - fell):Length2D() > 350 then
				local d = (fell - goal):Length2D()
				anchor = Vector(goal.x + (fell.x - goal.x) / d * 240, goal.y + (fell.y - goal.y) / d * 240, goal.z)
			end
			local rings = gate_open and {0, 140, 280, 460, 680, 950} or {160, 340, 560, 820, 1150}
			local b, bc = revive_spot(hero, anchor, rings, goal, gate_open and 65 or 95)
			return b, bc, "exit"
		elseif s == 2 and goal and (goal - fell):Length2D() > 900 then
			-- Tier 2: inset 1100u ahead of the exit toward us (safe if exit arch itself is restricted)
			local d = (fell - goal):Length2D()
			local inset = math.min(1150, d * 0.35)
			local mid = Vector(goal.x + (fell.x - goal.x) / d * inset, goal.y + (fell.y - goal.y) / d * inset, goal.z)
			local b, bc = revive_spot(hero, mid, {0, 240, 520, 850, 1250}, goal, 95)
			return b, bc, "exit_near"
		elseif s == 3 and fwd_ally then
			-- Tier 3: beside the living teammate closest to the exit
			local b, bc = revive_spot(hero, fwd_ally, {180, 380, 650, 980}, goal or fwd_ally, 110)
			return b, bc, "ally_fwd"
		elseif s == 4 and goal and (goal - fell):Length2D() > 1200 then
			-- Tier 4: halfway from death spot to exit
			local half = Vector((fell.x + goal.x) * 0.5, (fell.y + goal.y) * 0.5, fell.z)
			local b, bc = revive_spot(hero, half, {0, 280, 600, 1000, 1450}, goal, 105)
			return b, bc, "half_exit"
		elseif s == 5 then
			-- Tier 5: wide rings from where we fell, heavily pulled toward the exit
			local b, bc = revive_spot(hero, fell, REVIVE_RINGS, goal, 100)
			return b, bc, "far_to_exit"
		else
			-- Tier 6: close fallback near body (always accepted when map forbids far revive)
			local b, bc = revive_spot(hero, fell, {0, 220, 460, 760}, goal, 140)
			return b, bc, "near"
		end
	end

	for off = 0, 5 do
		local s = ((step - 1 + off) % 6) + 1
		best, best_c, tag_name = try_step(s)
		if best then
			run.revive_step = s
			break
		end
	end
	if not best then return end
	order(ORDER.DOTA_UNIT_ORDER_CAST_POSITION, nil, best, ab)
	run.revive_cast, run.revive_at = tag_name, t
	local dex = goal and string.format(", %.0f from exit", (best - goal):Length2D()) or ""
	log("revive spot", string.format("[%s] %.0f,%.0f (%.0f from body%s, cost %.1f)",
		tag_name, best.x, best.y, (best - fell):Length2D(), dex, best_c))
end

-- The Lifestealer automaton is inside our hero (shared.infested_me_until, set by the danger map): he bursts
-- out for 450-750 within 450 of us, so the hero is taken away from the allies - to the point a step away
-- (450) that is farthest from the nearest of them - while any is within 560. The user asked for it.
function ext.infest_step(hero)
	local pos = Entity.GetAbsOrigin(hero)
	local me = Entity.GetIndex(hero)
	local allies = {}
	for _, h in ipairs(Heroes.GetAll()) do
		if Entity.GetIndex(h) ~= me and Entity.IsAlive(h) and Entity.IsSameTeam(h, hero) and not NPC.IsIllusion(h) then
			local hp = Entity.GetAbsOrigin(h)
			if (hp - pos):Length2D() < 1200 then allies[#allies + 1] = hp end
		end
	end
	local function nearest_ally(x, y)
		local m = math.huge
		for _, a in ipairs(allies) do m = math.min(m, fight.dist(x, y, a.x, a.y)) end
		return m
	end
	if #allies == 0 or nearest_ally(pos.x, pos.y) > 560 then return false end
	local best, best_d
	for k = 0, 15 do
		local a = k * math.pi / 8
		local x, y = pos.x + math.cos(a) * 450, pos.y + math.sin(a) * 450
		if GridNav.IsTraversable(Vector(x, y, pos.z)) then
			local d = nearest_ally(x, y)
			if not best_d or d > best_d then best, best_d = Vector(x, y, pos.z), d end
		end
	end
	if not best then return false end
	if run.task ~= "dodge_zone" or run.detail ~= "infest" then
		log("infest: away from the allies to", string.format("%.0f,%.0f", best.x, best.y))
	end
	set_task("dodge_zone", "infest")
	move_to(best, false)
	return true
end

-- Waiting at the exit with nothing to fight: summons and wards go down (Venomancer's Plague Wards and the
-- like - by name - toward the enemies in sight, or round the hero), and with something that turns casts
-- into turrets (the Deploy Turrets relic or a souvenir affix of it: 2 turrets every 3 casts,
-- npc_items_relics.txt) any spell that isn't the ultimate and needs no unit target. Mana is kept above
-- 35% of the pool. The user asked for it: "standing at the exit, Venomancer should spam his wards".
ext.SUMMON_WORDS = {"ward", "summon", "totem", "turret", "spawn", "familiar", "spiderling", "minion", "golem"}

function ext.idle_spam(hero)
	if not ui.fight:Get() or fight.busy(hero) then return false end
	local t = now()
	if t < (run.idle_spam_next or 0) then return false end
	local mana, max_mana = NPC.GetMana(hero), math.max(1, NPC.GetMaxMana(hero))
	if mana < max_mana * 0.35 then return false end
	local pos = Entity.GetAbsOrigin(hero)
	if shared.danger_soon and shared.danger_soon(pos.x, pos.y, 1.6, nil) >= 2 then return false end
	local procs = side.all_mods_str(hero):find("turret", 1, true) ~= nil
		or NPC.GetItem(hero, "item_dark_carnival_relic_deploy_turrets", true) ~= nil
	local enemies = fight.enemies(hero, pos, 1500)
	local aim = #enemies > 0 and fight.nearest(pos.x, pos.y, enemies) or nil
	for _, ab in ipairs(fight.hero_spells(hero)) do
		local name = Ability.GetName(ab) or ""
		local flags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab, true) or 0
		local point, no_target, unit = has_flag(flags, 16), has_flag(flags, NO_TARGET), has_flag(flags, 8)
		local summon = false
		for _, w in ipairs(ext.SUMMON_WORDS) do
			if name:find(w, 1, true) then summon = true break end
		end
		local wanted = (summon and (point or no_target))
			or (procs and not Ability.IsUltimate(ab) and (point or no_target) and not unit)
		if wanted and Ability.IsCastable(ab, mana) and (Ability.GetManaCost(ab) or 0) <= mana - max_mana * 0.35 then
			fight.mark(ab)
			if point then
				local range = math.max(150, math.min(Ability.GetCastRange(ab) or 600, 700))
				local tx, ty
				if aim then
					local dx, dy = aim.x - pos.x, aim.y - pos.y
					local d = math.max(1, math.sqrt(dx * dx + dy * dy))
					local r = math.min(range, d)
					tx, ty = pos.x + dx / d * r, pos.y + dy / d * r
				else
					run.idle_spam_angle = ((run.idle_spam_angle or 0) + 2.4) % (2 * math.pi)
					local r = math.min(range, 250)
					tx, ty = pos.x + math.cos(run.idle_spam_angle) * r, pos.y + math.sin(run.idle_spam_angle) * r
				end
				Ability.CastPosition(ab, Vector(tx, ty, pos.z), false, false, false, TAG)
			else
				Ability.CastNoTarget(ab, false, false, false, TAG)
			end
			log("idle cast", name, procs and "(turrets)" or "")
			run.idle_spam_next = t + 0.6
			run.next_order = t + (Ability.GetCastPoint(ab, true) or 0) + 0.15
			return true
		end
	end
	return false
end

-- Steps out of an attack the danger map sees about to land on the hero, when Umbrella's dodger lets
-- it through (the attack switched off in its list, or its script not running): this runs from think,
-- so only while the dodger isn't moving the hero. With nowhere clear within reach the fight goes on.
function ext.danger_step(hero)
	if not shared.danger_soon or run.in_airlock or hero_restricted(hero) then
		run.escape = nil
		return false
	end
	local pos = Entity.GetAbsOrigin(hero)
	-- The Puppet King's saws: a walk planned through them in time (shared.saw_plan), re-planned every think.
	-- With staying clear of them, only what isn't a saw can move the hero (the rest below).
	if shared.saw_plan then
		local speed = math.max(200, (NPC.GetMoveSpeed(hero) or 300) * 0.95)
		local prev = run.escape and run.escape.saw and run.escape or nil
		local lm = run.last_move
		local cur_to = NPC.IsRunning(hero) and lm and lm.pos or nil
		local plan = shared.saw_plan(pos.x, pos.y, pos.z, speed, prev, cur_to)
		if plan then
			local t = now()
			if plan.move then
				if not prev or math.abs(prev.x - plan.x) + math.abs(prev.y - plan.y) > 100 or t >= (run.saw_log_at or 0) then
					run.saw_log_at = t + 1
					log("danger: saws, walking to", string.format("%.0f,%.0f", plan.x, plan.y),
						plan.hit and string.format("(hit there in %.1f s)", plan.hit) or "(clear)",
						string.format("staying: hit in %.1f s", plan.stay_hit or -1))
				end
				run.escape = {x = plan.x, y = plan.y, until_t = t + 0.3, ahead = 0.3, saw = true}
				set_task("dodge_zone", "saws")
				move_to(Vector(plan.x, plan.y, pos.z), false)
				return true
			end
			if prev and NPC.IsRunning(hero) then
				-- (got there, or staying is as good now: stop on the spot rather than walk on into the next lane)
				order(ORDER.DOTA_UNIT_ORDER_STOP)
			end
			if shared.danger_soon(pos.x, pos.y, 1.6, nil, true) < 2 then
				run.escape = nil
				return false
			end
		end
	end
	if shared.danger_soon(pos.x, pos.y, 1.6, nil) < 2 then
		run.escape = nil
		return false
	end
	local t = now()
	local esc = run.escape
	-- (the way out may lie in a minor zone when nothing is clear: kept while nothing worse lands there)
	-- (a way out found clear only for the next moment, among saw lanes, is kept for as long as it was found
	-- clear: held to 2.6 s it was given up and searched for again every think)
	if not (esc and t < esc.until_t and shared.danger_soon(esc.x, esc.y, math.min(2.6, esc.ahead or 2.6), nil) < 2) then
		local x, y, ahead = shared.danger_exit(pos.x, pos.y, pos.z, 1.6)
		if not (x and y) then
			run.escape = nil
			if t >= (run.no_exit_log or 0) then
				run.no_exit_log = t + 3
				log("danger: no way out of", tostring(shared.danger_name and shared.danger_name(pos.x, pos.y, 1.6) or "?"))
			end
			return false
		end
		esc = {x = x, y = y, until_t = t + 1.5, ahead = ahead}
		run.escape = esc
		log("danger: stepping out to", string.format("%.0f,%.0f", x, y), "from",
			tostring(shared.danger_name and shared.danger_name(pos.x, pos.y, 1.6) or "?"))
	end
	-- (its own label: "evade" reads "outrunning the crowd", which is not what the hero is doing here)
	set_task("dodge_zone")
	move_to(Vector(esc.x, esc.y, pos.z), false)
	return true
end

-- The golem of the Chaotic Sacrifice souvenir (item_dark_carnival_relic_chaotic_sacrifice, npc_items_relics.txt:
-- "when a stage starts or when you die, summon a controllable golem which lasts 360 s"). The mode's one golem
-- unit is npc_dota_warlock_golem_dc (melee, range 225, 320 a second, acquires within 500); that the relic
-- makes this one is [unclear], so any unit of ours with "golem" in its name is taken. Left alone it stood where
-- it came (the user, eighteenth test, 2026-12-09). It can only walk and attack (no interactions): it hits what
-- the hero hits, else the enemy nearest to it near the hero, else follows the hero; out of an attack the
-- danger map sees about to land on it, it steps first. Its orders carry their own tag, which the yield to
-- other scripts' orders ignores, and are not sent on through the order callbacks.
ext.GOLEM_TAG = "dc_selfplay_golem"
ext.own_tags[ext.GOLEM_TAG] = true

local function golem_order(player, golem, kind, target, pos)
	Player.PrepareUnitOrders(player, kind, target, pos or Vector(0, 0, 0), nil, ISSUER, golem, false, false, false, false,
		ext.GOLEM_TAG)
end

function ext.golem_step(hero, t)
	if t < (ext.golem_next or 0) then return end
	ext.golem_next = t + 0.25
	local player = Players.GetLocal()
	if not player then return end
	if t >= (ext.golem_scan or 0) then
		ext.golem_scan = t + 1
		local pid = Player.GetPlayerID(player)
		local list = {}
		for _, u in ipairs(NPCs.GetAll() or {}) do
			if u ~= hero and Entity.IsAlive(u) and not NPC.IsHero(u) and not NPC.IsIllusion(u) then
				local name = NPC.GetUnitName(u) or ""
				if name:find("golem", 1, true) and NPC.IsControllableByPlayer(u, pid) then
					list[#list + 1] = u
					ext.golem_seen = ext.golem_seen or {}
					local idx = Entity.GetIndex(u)
					if not ext.golem_seen[idx] then
						ext.golem_seen[idx] = true
						log("golem: taking control of", name)
					end
				end
			end
		end
		ext.golems = list
	end
	local golems = ext.golems
	if not golems or #golems == 0 then return end
	local alive_hero = Entity.IsAlive(hero)
	local hpos = Entity.GetAbsOrigin(hero)
	local team = Entity.GetTeamNum(hero)
	ext.golem_last = ext.golem_last or {}
	for _, g in ipairs(golems) do
		if Entity.IsAlive(g) then
			local idx = Entity.GetIndex(g)
			local last = ext.golem_last[idx] or {}
			ext.golem_last[idx] = last
			local gpos = Entity.GetAbsOrigin(g)
			-- an attack about to land on it: out of it first
			local ex, ey
			if shared.danger_soon and shared.danger_soon(gpos.x, gpos.y, 1.0, nil) >= 2 then
				ex, ey = shared.danger_exit(gpos.x, gpos.y, gpos.z, 1.0)
			end
			if ex and ey then
				if not (last.kind == "dodge" and t - last.at < 0.5) then
					golem_order(player, g, ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, Vector(ex, ey, gpos.z))
					last.kind, last.target, last.at = "dodge", nil, t
				end
			else
				-- what the hero hits, while it is in reach of the golem's walk; else the nearest enemy to it
				-- within 900 of the hero (of itself while the hero is dead)
				local target = alive_hero and run.focus or nil
				if target and not (Entity.IsAlive(target) and not Entity.IsSameTeam(target, hero)
					and (Entity.GetAbsOrigin(target) - gpos):Length2D() <= 1400) then
					target = nil
				end
				if not target then
					local around = alive_hero and hpos or gpos
					local best, best_d
					for _, e in ipairs(NPCs.InRadius(around, 900, team, Enum.TeamType.TEAM_ENEMY, true, true) or {}) do
						if Entity.IsAlive(e) and NPC.IsVisible(e) and not NPC.IsWaitingToSpawn(e) then
							local d = (Entity.GetAbsOrigin(e) - gpos):Length2D()
							if not best_d or d < best_d then best, best_d = e, d end
						end
					end
					target = best
				end
				if target then
					if not (last.kind == "attack" and last.target == target and t - last.at < 1.5) then
						golem_order(player, g, ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, target, nil)
						last.kind, last.target, last.at = "attack", target, t
					end
				elseif alive_hero and (hpos - gpos):Length2D() > 350 then
					-- at the hero's side, a little behind where it goes
					if not (last.kind == "follow" and t - last.at < 1.0) then
						golem_order(player, g, ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, hpos)
						last.kind, last.target, last.at = "follow", nil, t
					end
				end
			end
		end
	end
end

-- While the hero is left to Umbrella's dodger: a hit the danger map sees landing within a second where the
-- hero stands, and also where the dodger is walking it (its facing, as far as it gets by then), is stepped
-- out of here. The dodger doesn't know every attack of the mode: against the Lich automaton (eighteenth
-- test, 2026-12-09) it held the hero still (HOLD_POSITION) under an icicle, 739, and walked it about under
-- his Chain Frost, two hits of 835 and death, our own step switched off all the while.
function ext.over_dodger(hero, t)
	if not shared.danger_eta or hero_restricted(hero) then return false end
	local p = Entity.GetAbsOrigin(hero)
	local eta = shared.danger_eta(p.x, p.y, 1.2, 2)
	if not eta or eta > 1.0 then return false end
	if NPC.IsRunning(hero) then
		local f = Entity.GetRotation(hero):GetForward()
		local run_to = (NPC.GetMoveSpeed(hero) or 300) * math.min(eta, 0.6)
		if not shared.danger_eta(p.x + f.x * run_to, p.y + f.y * run_to, 1.2, 2) then return false end
	end
	if not ext.danger_step(hero) then return false end
	if t >= (ext.over_log or 0) then
		ext.over_log = t + 2
		log("danger: over the dodger, hit in", string.format("%.2f s", eta), "from",
			tostring(shared.danger_name and shared.danger_name(p.x, p.y, 1.6) or "?"))
	end
	return true
end

-- Power Treads abuse. A spell's mana goes when its cast point ends; with the treads on Intelligence by
-- then, the same cost is a smaller share of a bigger pool, and the share is what stays when they go back.
-- item_power_treads is an IMMEDIATE no-target item (items.json, 2026-12-08): a press doesn't
-- break the cast, and each press moves the attribute one step, Strength -> Intelligence -> Agility.
-- PowerTreads.GetStats (powertreads.md:9) says where they are; if it won't take the item, the abuse is off.
function ext.pt_item(hero)
	if not (ui.pt_abuse and ui.pt_abuse:Get()) or ext.pt_broken then return nil, nil end
	local pt = NPC.GetItem(hero, "item_power_treads", true)
	if not pt then return nil, nil end
	local ok, cur = pcall(PowerTreads.GetStats, pt)
	if not ok or type(cur) ~= "number" then
		ext.pt_broken = true
		Log.Write("[SelfPlay] Абуз Power Treads выключен: не удалось прочитать атрибут (" .. tostring(cur) .. ")")
		return nil, nil
	end
	return pt, cur
end

-- the attribute to come back to: the hero's primary one (a universal hero keeps Strength)
function ext.pt_home(hero)
	local a = Hero.GetPrimaryAttribute(hero)
	local A = Enum.Attributes
	if a == A.DOTA_ATTRIBUTE_AGILITY or a == A.DOTA_ATTRIBUTE_INTELLECT then return a end
	return A.DOTA_ATTRIBUTE_STRENGTH
end

-- after a spell order: on to Intelligence while it winds up (a cast point under 0.15 s spends the mana
-- before the press lands, so not for those), back home once it has gone off
function ext.pt_on_cast(hero, cast_point)
	if cast_point < 0.15 then return end
	local pt, cur = ext.pt_item(hero)
	if not pt then return end
	local int = Enum.Attributes.DOTA_ATTRIBUTE_INTELLECT
	if ext.pt_home(hero) == int then return end
	local t = now()
	run.pt_cycle = {want = int, back_at = t + cast_point + 0.35}
	if cur ~= int then
		Ability.CastNoTarget(pt, false, ext.enabled(), true, TAG)
		run.pt_next = t + 0.18
	end
end

-- every think: one press at a time toward where the treads should be, re-reading them each time (a
-- second press sent before the first shows would overshoot)
function ext.pt_tick(hero)
	local c = run.pt_cycle
	if not c then return end
	local pt, cur = ext.pt_item(hero)
	if not pt or not Entity.IsAlive(hero) then
		run.pt_cycle = nil
		return
	end
	local t = now()
	local want = c.want
	if t >= c.back_at and not fight.busy(hero) then want = ext.pt_home(hero) end
	if cur == want then
		if want ~= c.want then run.pt_cycle = nil end -- home again
		return
	end
	if t < (run.pt_next or 0) or hero_restricted(hero) then return end
	run.pt_next = t + 0.18
	Ability.CastNoTarget(pt, false, ext.enabled(), true, TAG)
end

-- Snapfire's Mortimer Kisses goes on for seconds after the cast, and every move order while it lasts
-- moves where the blobs come down: the fight loop's kiting steps put them at the hero's own feet
-- (first test, 2026-12-08). While it lasts the only orders are moves onto the best spot among the
-- enemies at least 600 away (its min_range, npc_abilities.json). Known by the hero's modifier, found
-- by its name's part (modifier names aren't in the game data).
function ext.kisses_step(hero)
	local active = false
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		if (Modifier.GetName(m) or ""):find("mortimer_kisses", 1, true) then
			active = true
			break
		end
	end
	if not active then return false end
	local t = now()
	set_task("fight", "kisses")
	if t < (run.next_kiss_aim or 0) then return true end
	run.next_kiss_aim = t + 0.3
	local pos = Entity.GetAbsOrigin(hero)
	local far = {}
	for _, u in ipairs(fight.enemies(hero, pos, 3000)) do
		if fight.dist(pos.x, pos.y, u.x, u.y) >= 550 then far[#far + 1] = u end
	end
	if #far == 0 then return true end
	local x, y = fight.best_circle(pos.x, pos.y, far, 275, 3000, 1.2, nil)
	if not (x and y) then return true end
	local _, player = hero_and_player()
	if not player then return false end
	Player.PrepareUnitOrders(player, ORDER.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, Vector(x, y, pos.z), nil, ISSUER, hero,
		false, false, true, true, TAG)
	run.next_order = t + 0.15
	return true
end

local function think(hero)
	if not Entity.IsAlive(hero) then
		set_task("dead")
		run.was_dead = true
		if ui.fight:Get() or ui.objectives:Get() then pick_revive(hero) end
		return
	end
	if run.was_dead then
		run.was_dead, run.revived, run.revive_cast, run.revive_step, run.revive_done_at = false, now(), nil, 0, nil
	end
	if ui.level:Get() and level_up(hero) then return end
	if fight.busy(hero) then
		-- (a wind-up is dropped for a hit about to land where we stand: the step out cancels it)
		if ext.danger_step(hero) then log("danger: wind-up dropped") end
		return
	end
	-- A spell just ordered and not gone off yet (turning, walking into range): no new order in its way unless
	-- something is about to land on us. One that never goes off is left out for 4 s (fight_step).
	local pc = run.cast_pending
	if pc then
		local ok_cd, cd = pcall(Ability.GetCooldown, pc.ab)
		if not ok_cd or (cd or 0) > 0 then
			run.cast_pending = nil
		elseif now() >= pc.until_t then
			run.cast_skip = run.cast_skip or {}
			run.cast_skip[pc.name] = now() + 4
			log("cast did not go off", pc.name)
			run.cast_pending = nil
		else
			local p = Entity.GetAbsOrigin(hero)
			if not (shared.danger_soon and shared.danger_soon(p.x, p.y, 1.6, nil) >= 2) then return end
			run.cast_pending = nil
		end
	end
	if now() < (shared.infested_me_until or 0) and ext.infest_step(hero) then return end
	if ui.fight:Get() and ext.kisses_step(hero) then return end
	if ui.fight:Get() and fight.recall_chakram(hero, TAG, ext.enabled(), true) then
		log("recall chakram")
		return
	end
	if ext.danger_step(hero) then return end
	if handle_dialog(hero) then return end
	-- (a stage begun under the airlock's HUD is played as a stage: see airlock_step)
	if run.in_airlock and not (run.stage_began_in_airlock and not wants("StandOnPressurePlate")) then
		run.safe, run.hold = nil, nil
		-- Largo between stages: the song ended, the team healed (from the v2.4.2/2.4.3 script by another author)
		if hero_key(hero):lower():find("largo", 1, true) ~= nil and fight.largo_idle then
			fight.largo_idle(hero, TAG, ext.enabled())
		end
		if not airlock_step(hero) then set_task("idle") end
	else
		if run.in_airlock then airlock_step(hero) end
		-- Puppet King moving safe circle takes top priority over fighting outside the light
		if spot.step(hero, now(), dodge_cast) then return end
		stage_step(hero)
	end
end

local function combo_held()
	-- the combo module's widgets (made after this module): found by their menu path once, not on every think
	local bind, enabled = ext.combo_bind, ext.combo_enable
	if not (bind and enabled) then
		bind = PAGES.find(PAGES.fight, "Combo", "Combo Key")
		enabled = PAGES.find(PAGES.fight, "Combo", "Enable")
		ext.combo_bind, ext.combo_enable = bind, enabled
	end
	return bind ~= nil and enabled ~= nil and enabled:Get() and bind:IsDown()
end

-- Called both in-game AND on the main menu (unlike OnUpdate which only runs inside a match!)
function selfplay.OnUpdateEx()
	ext.tick_session()
end

function selfplay.beat(hero)
	if Entity.IsAlive(hero) and not combo_held() and hero_key(hero):lower():find("largo", 1, true) then
		fight.largo_beat_tick(hero, TAG, ext.enabled())
	end
end

function selfplay.OnUpdate()
	if not ui.enable:Get() then
		run.on, run.armed = false, false
		ext.leave_countdown_at = nil
		set_task("off")
		return
	end
	-- switching it on starts it; the key pauses and resumes
	if not run.armed then run.on, run.armed = true, true end
	if ui.key:IsPressed() then
		run.on = not run.on
		if not run.on and (ext.leave_countdown_at or ext.sess_safe) then
			ext.leave_countdown_at = nil
			ext.sess_safe = false
			ext.sess_want_leave = false
			Log.Write("[SelfPlay] Авто-выход отменён пользователем (пауза).")
		end
	end
	if not run.on or not in_mode() then
		set_task("off")
		return
	end
	return selfplay.room_tick()
end

function selfplay.room_tick()
	local hero = Heroes.GetLocal()
	if not hero then return end
	local t = now()
	-- Largo's notes on the beat go out on every frame, ahead of the 0.1 s think (fight.largo_beat_tick; from
	-- the v2.4.2 script by another author)
	selfplay.beat(hero)
	if t < run.next_think then return end
	run.next_think = t + 0.1
	if combo_held() then
		set_task("paused")
		return
	end
	if not modern and ext.check_auto_leave(hero, t) then return end
	read_hud()
	survey_optional(hero)
	if Entity.IsAlive(hero) then spot.scan(hero, t) else spot.active, spot.aim, spot.best = false, nil, nil end
	if ext.enabled() then ext.tick(hero, t) end
	-- the treads go back home even while the dodger holds the hero (a press doesn't move it)
	ext.pt_tick(hero)
	-- the souvenir's golem is played whatever the hero does, dead or alive (it comes when the hero dies)
	ext.golem_step(hero, t)
	-- where the teammates walk (a way to the open exit round what the grid doesn't show: ext.exit_walk)
	ext.track_allies(hero, t)
	if ui.debug:Get() and t >= (run.next_beat or 0) and Entity.IsAlive(hero) then
		run.next_beat = t + 1
		local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
		local near = fight.enemies(hero, Entity.GetAbsOrigin(hero), 650)
		local exit = exit_spot(hero)
		log("beat", string.format("hp %.0f%% (%d) crowd %.1f limit %.1f lvl %d left %s exit %s", hp * 100, math.floor(Entity.GetHealth(hero) or 0),
			crowd_weight(hero, near, 650), engage_limit(hero, hp), math.floor(NPC.GetCurrentLevel(hero) or 0), tostring(phase_left()),
			exit and string.format("%.0f at %.0f,%.0f me %.0f,%.0f", (exit - Entity.GetAbsOrigin(hero)):Length2D(), exit.x, exit.y,
				Entity.GetAbsOrigin(hero).x, Entity.GetAbsOrigin(hero).y)
				-- (where the hero is, exit or not: at the final boss's start it stood through 13 orders to walk on, and
				-- the log had no position to tell a closed way from a stuck hero; test of 2026-12-09)
				or string.format("- me %.0f,%.0f", Entity.GetAbsOrigin(hero).x, Entity.GetAbsOrigin(hero).y)))
		log("combat", string.format("think %.1fms swings %d xp %.0f ", run.think_ms or 0, run.attacks or 0, Hero.GetCurrentXP(hero)) .. (run.dbg or ""))
		run.think_ms, run.dbg, run.attacks = 0, nil, 0
		if run.hurt then
			local rows = {}
			for k, v in pairs(run.hurt) do rows[#rows + 1] = {k, v} end
			table.sort(rows, function(a, b) return a[2] > b[2] end)
			local parts = {}
			for i = 1, math.min(4, #rows) do parts[i] = string.format("%s %.0f", rows[i][1], rows[i][2]) end
			log("hurt", table.concat(parts, ", "))
			run.hurt = nil
		end
	end
	local seen = {}
	for kind, done in pairs(run.objectives) do seen[#seen + 1] = kind .. (done and "+" or "-") end
	table.sort(seen)
	local key = table.concat(seen, " ") .. (run.in_airlock and " [airlock]" or "")
	if key ~= run.last_objectives then
		run.last_objectives = key
		log("objectives", key)
	end
	-- A hit that a step can't clear any more: an invulnerability on ourselves (ext.emergency_save)
	if Entity.IsAlive(hero) and ext.emergency_save(hero, t) then
		run.next_order = t + 0.2
		return
	end
	-- A hit about to land where we stand doesn't wait out the pause after the last order (a spell's wind-up
	-- holds the next order back by its cast point): on the mock the hero cast Light Strike Array and stepped
	-- out of Morphling's Adaptive Strike 0.6 s later, too late to get clear.
	if t < run.next_order and Entity.IsAlive(hero) and shared.danger_soon then
		local p = Entity.GetAbsOrigin(hero)
		if shared.danger_soon(p.x, p.y, 1.6, nil) >= 2 then run.next_order = 0 end
	end
	if t < run.next_order then return end
	-- the Dodger is stepping out of something: our orders would walk it back in.
	-- Exception: if Puppet King's spotlight is far away and Umbrella is NOT moving us toward it,
	-- our mini-dodger steps in so the hero doesn't get stranded in the dark.
	if (shared.dodge_until or 0) > t + 2.5 then shared.dodge_until = t + 2.5 end
	-- Never pause for Umbrella Dodger while backstage between waves or inside a shop/NPC dialog
	if t < (shared.dodge_until or 0) and ext.reason ~= "manual" and ext.safe_no_dodge(t) then
		ext.clear_dodge()
	end
	if t < (shared.dodge_until or 0) then
		-- Anti-freeze guard inside dodge_ext: if Umbrella holds us stationary (>2.8s without moving >45u), break yield
		local broke_stuck = false
		if Entity.IsAlive(hero) and ext.reason ~= "manual" and not hero_restricted(hero) then
			local hpos = Entity.GetAbsOrigin(hero)
			if not ext.stuck_pos or (hpos - ext.stuck_pos):Length2D() > 45 then
				ext.stuck_pos = hpos
				ext.stuck_since = t
			elseif t - (ext.stuck_since or t) >= 4.0 then
				-- (4 s: the dodger's own sleeps run up to 2 s now; after the v2.4 script by another author)
				Log.Write("[SelfPlay] Сброс зависшей уступки доджеру Umbrella (герой стоял >4с).")
				ext.clear_dodge()
				ext.ignore_until = t + 2.0
				broke_stuck = true
			end
		else
			ext.stuck_pos = nil
		end
		if not broke_stuck then
			-- (the Puppet King's spotlight is not steered from here any more while the dodger holds the hero:
			-- the two pulled it two ways; the dodger has its own "Follow Spotlight". As in the v2.4 script.)
			-- Right on the doorstep of the OPEN exit gate: slip inside instead of dodging sideways forever
			local rush_door = false
			if Entity.IsAlive(hero) and not run.in_airlock and ext.reason ~= "manual"
				and ui.objectives:Get() and backstage_open() and run.backstage_since then
				local door = run.arrow or exit_spot(hero)
				if door then
					local hpos = Entity.GetAbsOrigin(hero)
					local d_door = (door - hpos):Length2D()
					local dang = shared.danger_at and (shared.danger_at(hpos.x, hpos.y) or 0) or 0
					if d_door <= 440 and hp_frac(hero) > 0.34 and dang <= 1.2 then
						rush_door = true
					end
				end
			end
			-- (a hit the dodger isn't taking the hero out of: our own step, see ext.over_dodger)
			if not rush_door and Entity.IsAlive(hero) and ext.reason ~= "manual" and ext.over_dodger(hero, t) then
				return
			end
			if not rush_door then
				local dtask = ext.enabled() and (ext.reason == "manual" and "dodge_manual" or "dodge_ext") or "dodge"
				if run.task ~= dtask then log("yield to dodger", dtask) end
				run.last_move = nil
				set_task(dtask)
				-- instant spells/items + quick caster spells when not standing inside danger
				if ui.fight:Get() and t >= (run.next_dodge_cast or 0) then
					run.next_dodge_cast = t + 0.22
					-- (calling the chakram back is instant and doesn't stop the dodger's walk)
					if not fight.recall_chakram(hero, TAG, ext.enabled(), true) then dodge_cast(hero) end
				end
				return
			end
		end
	else
		ext.stuck_pos = nil
	end
	local c0 = os.clock()
	if t >= (run.next_ground or 0) then
		run.next_ground = t + 0.3
		mark_ground(hero)
	end
	think(hero)
	-- Keep auto-leave countdown visible in the status bar while still ticking safely
	if ext.leave_countdown_at then
		set_task("leaving", math.max(1, math.ceil(ext.leave_countdown_at - t)))
	end
	-- Anti-freeze watchdog: if alive and unexpectedly idle/stationary for >6.5s outside valid waits
	-- (standing ready on a plate, shopping, mystery box, stunned, spotlight safe zone, holding exit),
	-- flush stuck caches and nudge toward the active room/teammate so Self-Play never silently stalls.
	if Entity.IsAlive(hero) and not hero_restricted(hero) and not run.dialog
		and not sready.has_ready_mod(hero)
		and not NPC.HasModifier(hero, "modifier_dark_carnival_mystery_box_in_box")
		and not NPC.IsChannellingAbility(hero)
		and not (run.task == "sideshow" and (run.detail == "mystery shuffle" or run.detail == "mystery opening"
			-- (more waits that are meant: three boxes opened, on the globe's platform before the start, in
			-- the air between cannon shots)
			or run.detail == "mystery: done" or run.detail == "mystery: before the start"
			or run.detail == "globe: in the arena" or run.detail == "cannonball: in flight"
			or run.detail == "unicycle: lap"))
		-- (nor standing in a capture ring, by the VIP or on a button with nothing to shoot)
		and not (run.task == "optional" and (run.detail == "capture" or run.detail == "defend" or run.detail == "button"
			or run.detail == "guard" or run.detail == "peel"
			-- (a capture whose channel may not read as one: a reset would break it)
			or (run.detail == "channel" and run.channel_wait ~= nil)))
		and run.task ~= "hold" and run.task ~= "spotlight_in" and run.task ~= "dodge_manual" then
		local hpos = Entity.GetAbsOrigin(hero)
		local moving = NPC.IsRunning(hero) or fight.busy(hero)
			or ((run.task == "fight" or run.task == "optional") and ((run.attacks or 0) > 0 or NPC.IsAttacking(hero)))
		local wd = run.wd
		if moving or not wd or (hpos - wd.pos):Length2D() > 55 then
			run.wd = {pos = hpos, since = t, nudged = 0}
		elseif t - wd.since > 6.5 and t - (wd.last_reset or 0) > 6.0 then
			wd.last_reset = t
			wd.nudged = (wd.nudged or 0) + 1
			ext.clear_dodge()
			run.last_move, run.path, run.mv, run.progress = nil, nil, nil, nil
			run.plate_spot, run.plate_arrived = nil, nil
			run.plate_direct_until = t + 4.5
			run.walk_direct = nil
			run.explore_pt, run.explore_next, run.explore_steps, run.plate_settled, run.plate_recheck, run.plate_ready_cnt = nil, nil, 0, nil, nil, 0
			sready.cur, sready.arrived = nil, nil
			run.next_order = 0
			if ui.debug:Get() or wd.nudged == 1 then
				Log.Write(string.format("[SelfPlay] Watchdog: сброс застревания (task=%s, airlock=%s, enc=%s)",
					tostring(run.task), tostring(run.in_airlock), tostring(run.encounter)))
			end
			-- If truly idle with no action taken, walk toward the nearest living teammate (>320u away)
			if run.task == "idle" or ((run.task == "plate" or run.task == "plate_go") and wd.nudged >= 2) then
				local _, rpeers, team_c = plates.ally_info(hero)
				local dest = (rpeers[1] and rpeers[1].pos) or team_c or run.arrow
				if dest and (dest - hpos):Length2D() > 260 then
					move_to(dest, false)
				end
			end
		end
	else
		run.wd = nil
	end
	local spent = (os.clock() - c0) * 1000
	if spent > (run.think_ms or 0) then run.think_ms = spent end
end

function selfplay.OnPrepareUnitOrders(data)
	ext.on_order("prep", data)
	return true
end

function selfplay.OnUnitOrderAdded(data)
	ext.on_order("added", data)
end

function selfplay.OnParticleCreate(data)
	if not (ui.enable:Get() and in_mode()) then return end
	-- (a beat effect on Largo measures the song's beat: v2.4.2 script by another author)
	fight.largo_on_particle(data)
	if ui.sideshows:Get() or ui.objectives:Get() then
		side.on_particle_create(data)
	end
	if run.on and ui.spotlight and ui.spotlight:Get() then
		spot.on_particle_create(data)
	end
end

function selfplay.OnParticleUpdate(data)
	if not (ui.enable:Get() and in_mode()) then return end
	if next(side.hazards) or next(side.rewards) or next(side.pads) or (side.cannon_fx and next(side.cannon_fx)) then
		side.on_particle_update(data)
	end
	if ui.spotlight and ui.spotlight:Get() and next(spot.particles) then
		spot.on_particle_update(data)
	end
end

selfplay.OnParticleUpdateFallback = selfplay.OnParticleUpdate

function selfplay.OnParticleUpdateEntity(data)
	if not (ui.enable:Get() and in_mode()) then return end
	if next(side.rewards) or next(side.hazards) then
		side.on_particle_update_ent(data)
	end
	if next(spot.particles) then spot.on_particle_update_ent(data) end
end

function selfplay.OnEntityDestroy(entity)
	if next(side.rewards) or next(side.hazards) then
		side.on_entity_destroy(entity)
	end
end

function selfplay.OnParticleDestroy(data)
	side.on_particle_destroy(data)
	spot.on_particle_destroy(data)
end

function selfplay.OnDraw()
	local hero = in_mode() and Heroes.GetLocal() or nil
	ext.update_camera(hero)
	if not ui.enable:Get() or not in_mode() then return end
	if run.on and ui.spotlight and ui.spotlight:Get() then
		spot.draw(hero)
	end
	if not ui.status:Get() then return end
	local state = S.state[run.task] or run.task
	if run.detail then state = string.format(state, run.detail) end
	local warn = run.on and ext.umb_warn(now())
	local title = language_code == "ru" and "Автоигра" or "Self-Play"
	local text = title .. ": " .. (run.on and state or S.state.off) .. (warn and S.umb_off_warn or "")
	local size = Render.TextSize(font, 15, text)
	local screen = Render.ScreenSize()
	local x, y = screen.x / 2 - size.x / 2, 92
	local bg = Menu.Style("additional_background")
	Render.FilledRect(Vec2(x - 12, y - 6), Vec2(x + size.x + 12, y + size.y + 6), Color(bg.r, bg.g, bg.b, 225), 8, Enum.DrawFlags.RoundCornersAll)
	local col = not run.on and Color(170, 170, 170, 255)
		or ((warn or run.task == "leaving") and Color(255, 190, 75, 255) or Menu.Style("primary"))
	Render.Text(font, 15, text, Vec2(x, y), col)
end

function selfplay.OnGameEnd()
	run.on, run.armed = false, false
	run.arrow, run.hints, run.dialog, run.talked, run.visits, run.talk_retries, run.talk_watch, run.airlock = nil, {}, nil, {}, {}, {}, nil, nil
	run.shop_finishes, run.shop_closed, run.talk_direct_until, run.walk_direct, run.npc_tried = {}, nil, nil, nil, {}
	run.airlock_at, run.last_dialog_end, run.backstage_since, run.plate_direct_until = nil, nil, nil, nil
	run.backstage_open, run.timed_stage, run.ten_left, run.stage_start_at, run.stage_start_pos = false, nil, nil, nil, nil
	run.airlock_entry, run.entry_airlocks, run.old_npcs, run.old_airlocks, run.bad_airlocks = nil, {}, {}, {}, {}
	run.old_npc_pts, run.old_al_pts, run.bad_airlock_npcs, run.cur_airlock_seen = {}, {}, {}, {npcs = {}, als = {}}
	-- (the rooms kept for a reload belong to this match: gone with it)
	run.old_loaded = nil
	run.last_boss_pos, run.last_boss_seen, run.boss_center_pt, run.any_boss_cache = nil, nil, nil, nil
	Config.WriteString("dc_shared", "old_rooms", "")
	run.nav_cache, run.nav_cache_n, run.path_ok_cache, run.ent_cache, run.walk_detour = nil, 0, nil, nil, nil
	run.had_boss_obj, run.had_survive_obj, run.boss_killed, run.backstage_event = false, false, false, false
	run.escort_vip, run.escort_since, run.escort_rocks, run.escort_watch, run.escort_roam = nil, nil, nil, nil, nil
	run.escort_waiting, run.cap_peel_until, run.obj_done, run.crystal_click_t = nil, nil, nil, nil
	run.plate_unmet_since, run.plate_lock_until, run.last_ping = nil, nil, nil
	run.plate_stale_zone, run.shop_click_at = nil, nil
	ext.dodger_move_at, ext.hold_note = nil, nil
	run.approach_watch, run.explore_pt, run.explore_next, run.last_al_pos, run.next_al_track = nil, nil, nil, nil, nil
	run.explore_steps, run.plate_settled, run.plate_recheck, run.plate_ready_cnt = 0, nil, nil, 0
	run.revive_cast, run.revive_step, run.revive_at, run.revive_done_at = nil, 0, nil, nil
	Config.WriteString("dc_shared", "shop_done", "")
	run.wall_cells, run.walls, run.path, run.progress, run.hold_override, run.goal_stuck, run.safe, run.hold = nil, nil, nil, nil, nil, nil, nil, nil
	run.exit_cache, run.exit_last, run.wall_reset_at, run.bad_targets, run.wd = nil, nil, nil, nil, nil
	run.plate_avoid, run.plate_entered_at, run.plate_overlap_since, run.plate_peer_t = nil, nil, nil, nil
	-- what the HUD said last: left as it was, a match that ended backstage made the next one start with a
	-- false "just left the airlock" and retire the arches and NPCs around the hero
	run.in_airlock, run.encounter, run.objectives, run.last_objectives, run.encounter_gt = false, "", {}, nil, nil
	-- per-match memory keyed by entity (indexes are handed out again) and the deadlines that go with it
	run.next_think, run.next_order = 0, 0
	run.train_blocked, run.train_fails, run.last_train, run.no_skill = {}, nil, nil, nil
	run.gamemode, run.next_gm_scan, run.pickups, run.pickup_skip, run.next_pickup_scan = nil, nil, nil, nil, nil
	run.pickup_goal, run.pickup_far, run.drop_kinds = nil, nil, nil
	run.cast_pending, run.cast_skip, run.combat_last = nil, nil, nil
	run.outposts_done, run.outpost_fails, run.outpost_try, run.outpost_seen_at = false, nil, nil, nil
	run.pt_cycle, run.pt_next, run.channel_wait = nil, 0, nil
	run.boss_samples, run.boss_hopeless, run.survive_boss, run.survive_low = nil, nil, nil, nil
	run.floor_items, run.floor_skip, run.floor_goal, run.next_floor_scan, run.floor_seen = nil, nil, nil, nil, nil
	run.anim, run.swing, run.mv, run.spot, run.last_move, run.dialog = nil, nil, nil, nil, nil, nil
	run.ally_cache, run.last_al_t = nil, nil
	ext.last_ds_all, ext.cb_dodger_next, ext.sess_reconn_tries = 0, 0, 0

	shared.shop_entindex = nil
	side.reset_fx()
	spot.reset()
	sready.reset("")
	ext.reset()
	ext.release_camera()
	fight.forget()
end

function selfplay.OnPreReload()
	ext.release_camera()
end
--#endregion

if modern then
	routines.pt_on_cast, routines.pt_tick = ext.pt_on_cast, ext.pt_tick
	routines.beat = selfplay.beat
	routines.draw_spot = spot.draw
	-- The main session owns camera, pause and exit handling.
	function routines.transition(selected)
		run.on, run.armed = selected, selected
		run.last_move, run.path, run.mv, run.wd = nil, nil, nil, nil
		run.next_think, run.next_order = 0, 0
		ext.clear_dodge()
		if not selected then read_hud() end
	end
	function routines.step()
		selfplay.room_tick()
		return run.task, run.detail
	end
end
return selfplay
end
