return function(scope)
local Config = scope.Config
local run, ext, now, plates = scope.run, scope.ext, scope.now, scope.plates
local fight, shared, log, SHOPKEEPER = scope.fight, scope.shared, scope.log, scope.SHOPKEEPER
local PLATE, hero_and_player, ORDER, ISSUER = scope.PLATE, scope.hero_and_player, scope.ORDER, scope.ISSUER
local TAG, ui, selfplay, in_mode = scope.TAG, scope.ui, scope.selfplay, scope.in_mode
local net, modern = scope.net, scope.modern

--#region Hud and events
local hud_cache = {}
local hud_misses = {}
local function hud_panel(id)
	local p = hud_cache[id]
	if p and p:IsValid() then return p end
	local t = os.clock()
	if not p and t < (hud_misses[id] or 0) then return nil end
	local root = Panorama.GetPanelByName("DotaHud", false)
	p = root and root:FindChildTraverse(id)
	hud_cache[id] = p
	hud_misses[id] = not p and t + 0.08 or nil
	return p
end

-- objective type -> done, straight from the stage list classes
local function read_hud()
	local was_airlock = run.in_airlock
	local game_hud = hud_panel("DarkCarnivalGameHUD")
	run.in_airlock = game_hud ~= nil and game_hud:HasClass("Airlock")
	if run.in_airlock and not was_airlock then
		local hero = Heroes.GetLocal()
		ext.clear_dodge()
		run.talked, run.visits, run.talk_retries, run.shop_finishes, run.npc_tried = {}, {}, {}, {}, {}
		run.talk_watch, run.airlock_at, run.backstage_since, run.plate_direct_until = nil, now(), nil, nil
		run.stage_began_in_airlock = nil
		-- (drops marked "not ours" or out of reach: entity handles are handed out again, and these were kept
		-- for the whole match; from the v2.4.2/2.4.3 script by another author)
		run.pickup_skip, run.pickup_far, run.pickup_goal = nil, nil, nil
		run.talk_direct_until, run.shop_closed, run.walk_direct = nil, nil, nil
		run.plate_try, run.plate_spot, run.plate_arrived = 0, nil, nil
		run.backstage_open, run.ten_left, run.timed_stage = false, nil, nil
		-- Drop stage exit markers, cached arch & temporary door walls so we never stick to the entrance curtain
		run.airlock, run.arrow, run.exit_cache, run.exit_last = nil, nil, nil, nil
		run.wall_cells, run.wall_version = nil, (run.wall_version or 0) + 1
		run.path, run.progress, run.spot, run.last_move = nil, nil, nil, nil
		run.bad_airlocks, run.entry_airlocks = {}, {}
		run.bad_airlock_npcs, run.cur_airlock_seen, run.approach_watch, run.explore_pt = {}, {npcs = {}, als = {}}, nil, nil
		run.explore_steps, run.plate_settled, run.plate_recheck, run.plate_ready_cnt = 0, nil, nil, 0
		run.airlock_entry = hero and Entity.GetAbsOrigin(hero) or nil
		run.last_al_pos = run.airlock_entry
		run.ent_cache = nil -- a new room: its props and arches are looked up afresh
		if run.airlock_entry and plates.mark_entry_airlock then
			plates.mark_entry_airlock(run.airlock_entry)
		end
		Config.WriteString("dc_shared", "shop_done", "")
	elseif run.in_airlock and was_airlock then
		local hero = Heroes.GetLocal()
		if hero then
			local hpos = Entity.GetAbsOrigin(hero)
			-- Detect direct jump between two backstages (>1400u teleport without Airlock class toggling off).
			-- Only between two samples in a row: after a pause (the bot's key, the combo key, the switch)
			-- the hero may simply have been walked that far by hand, and the room is still the same one.
			local al_t = now()
			local fresh_sample = run.last_al_t and al_t - run.last_al_t < 0.6
			run.last_al_t = al_t
			if fresh_sample and run.last_al_pos and (hpos - run.last_al_pos):Length2D() > 1400 then
				if plates.retire_airlock then plates.retire_airlock() end
				run.airlock_entry = hpos
				run.bad_airlocks, run.entry_airlocks, run.bad_airlock_npcs = {}, {}, {}
				run.cur_airlock_seen, run.approach_watch, run.explore_pt = {npcs = {}, als = {}}, nil, nil
		run.explore_steps, run.plate_settled, run.plate_recheck, run.plate_ready_cnt = 0, nil, nil, 0
				run.plate_spot, run.plate_arrived, run.path = nil, nil, nil
				run.nav_cache, run.nav_cache_n, run.path_ok_cache, run.ent_cache, run.walk_detour = nil, 0, nil, nil, nil
				if plates.mark_entry_airlock then plates.mark_entry_airlock(hpos) end
			end
			run.last_al_pos = hpos
			if plates.track_airlock_entities then plates.track_airlock_entities(hero) end
		end
	elseif was_airlock and not run.in_airlock then
		-- Leaving backstage for the next stage: retire its NPCs/arch and clear all stage-exit state
		if plates.retire_airlock then plates.retire_airlock() end
		local lh = Heroes.GetLocal()
		run.stage_start_at = now()
		run.stage_start_pos = lh and Entity.GetAbsOrigin(lh) or run.last_al_pos
		run.backstage_open, run.backstage_event, run.ten_left, run.backstage_since, run.timed_stage = false, false, nil, nil, nil
		run.had_boss_obj, run.had_survive_obj, run.boss_killed = false, false, false
		run.airlock, run.arrow, run.exit_cache, run.exit_last = nil, nil, nil, nil
		run.hold, run.hold_override, run.safe = nil, nil, nil
		run.plate_try, run.plate_spot, run.plate_arrived, run.plate_direct_until = 0, nil, nil, nil
		run.wall_cells, run.wall_version = nil, (run.wall_version or 0) + 1
		run.nav_cache, run.nav_cache_n, run.path_ok_cache, run.walk_detour, run.walk_direct = nil, 0, nil, nil, nil
		run.ent_cache = nil
		run.path, run.progress, run.spot, run.last_move = nil, nil, nil, nil
		run.airlock_entry, run.entry_airlocks, run.bad_airlocks = nil, {}, {}
		run.bad_airlock_npcs, run.cur_airlock_seen, run.approach_watch, run.explore_pt, run.last_al_pos = {}, {npcs = {}, als = {}}, nil, nil, nil
		run.explore_steps, run.plate_settled, run.plate_recheck, run.plate_ready_cnt = 0, nil, nil, 0
		run.plate_avoid, run.plate_entered_at, run.plate_overlap_since = nil, nil, nil
		run.escort_vip, run.escort_since, run.escort_rocks, run.escort_watch, run.escort_roam = nil, nil, nil, nil, nil
		run.escort_waiting, run.cap_peel_until, run.obj_done, run.crystal_click_t = nil, nil, nil, nil
		run.plate_unmet_since, run.plate_lock_until, run.last_ping = nil, nil, nil
		run.plate_stale_zone, run.shop_click_at = nil, nil
	end
	local prev_enc = run.encounter or ""
	run.encounter = ""
	for _, class in ipairs(game_hud and game_hud:GetClassList() or {}) do
		if class:find("^combat_") or class:find("^bonus_") then run.encounter = class end
	end
	if run.encounter ~= prev_enc then
		-- the game clock (modifier creation times are on it) when this encounter began
		run.encounter_gt = GameRules.GetGameTime()
		run.encounter_at, run.brawl_on = now(), false
		run.plate_avoid, run.plate_entered_at, run.plate_overlap_since = nil, nil, nil
		run.nav_cache, run.nav_cache_n, run.path_ok_cache, run.ent_cache = nil, 0, nil, nil
		if prev_enc:find("^bonus_") and not run.encounter:find("^bonus_") and run.side_reset then
			run.side_reset()
		end
	end
	-- on here rather than in the sideshow step, so it's also off again once the brawl is over; and only
	-- once the fight has started (its notice, or 25 s into the stage if the notice never came): before
	-- that the hero spent its spells on teammates who couldn't be hurt yet
	-- And off again once the way backstage is open: the stage's class stays on the HUD until the next stage,
	-- and the hero went on spending spells and items on its teammates all the way to the door (eighteenth
	-- test, 2026-12-09: six casts in seven seconds after the notice)
	fight.brawl = run.encounter == "bonus_player_battle"
		and (run.brawl_on == true or now() - (run.encounter_at or now()) > 25)
		and not run.backstage_open and not run.in_airlock
	shared.encounter = run.encounter -- for the danger map: it stays out of the sideshows
	local list = hud_panel("StageObjectiveList")
	local out = {}
	if list then
		for i = 0, list:GetChildCount() - 1 do
			local entry = list:GetChild(i)
			if entry and entry:IsVisible() then
				for _, class in ipairs(entry:GetClassList() or {}) do
					local kind = class:match("^DarkCarnival_StageObjective_(%w+)$")
					if kind then
						-- Multiple rows of the same kind (e.g. 2 event NPCs in one airlock):
						-- only Complete when ALL visible entries of that kind are complete.
						-- NOTE: explicit if/else (never Lua `and done or ...`, which turns `false` into `nil`!).
						local done = entry:HasClass("Complete")
						if out[kind] == nil then
							out[kind] = done
						else
							out[kind] = out[kind] and done
						end
					end
				end
			end
		end
	end
	run.objectives = out
	if out.Survive ~= nil or out.DefeatBoss ~= nil then run.timed_stage = true end
	if out.DefeatBoss == false then run.had_boss_obj = true end
	if out.Survive == false then run.had_survive_obj = true end
	if out.DefeatBoss == true then
		run.boss_killed = true
		run.backstage_open = true
	elseif run.had_boss_obj and out.DefeatBoss == nil and out.Survive == nil and out.GetBackstage == false then
		-- Boss objective row was replaced by GetBackstage after boss kill: gate is OPEN!
		run.boss_killed = true
		run.backstage_open = true
	elseif run.had_survive_obj and out.Survive == nil and out.DefeatBoss == nil and out.GetBackstage == false then
		run.backstage_open = true
	end
	-- Guard against a stale/false backstage_open carried into an active Survive or DefeatBoss round.
	-- NEVER clear it once ui_notification=2 / airlock arrow fired in THIS round or DefeatBoss turned true/nil.
	if out.Survive == false and out.DefeatBoss == nil and run.backstage_open and not run.backstage_event and not run.arrow then
		local gm = run.gamemode
		local tl = (gm and Entities.Contains(gm)) and Entity.GetField(gm, "m_nPhaseTimeLeft") or nil
		if type(tl) == "number" and tl > 3 then
			run.backstage_open = false
		end
	end
	if out.DefeatBoss == false and (run.backstage_open or run.boss_killed) and not run.backstage_event and not run.arrow then
		run.backstage_open, run.boss_killed, run.backstage_since = false, false, nil
	end
end

-- The way backstage is open: always on stages without a clock (once HUD objectives load),
-- on timed ones once the clock runs out (ui_notification=2 / Survive Complete), the boss drops
-- (DefeatBoss Complete / replaced by GetBackstage / run.boss_killed), or the server shows the airlock arrow.
-- Note: GetBackstage==false can be displayed from the very start of a timed round while the gate is SHUT!
local function backstage_open()
	if run.backstage_open or run.boss_killed or run.objectives.Survive == true or run.objectives.DefeatBoss == true then return true end
	if run.arrow and not (run.objectives.Survive == false) then return true end
	if run.timed_stage then return false end
	if next(run.objectives) == nil then return false end
	return true
end

-- outstanding objective of this type (present and not complete)
local function wants(kind)
	return run.objectives[kind] == false
end

local function on_event(name, data)
	local hero = Heroes.GetLocal()
	local lp = Players and Players.GetLocal and Players.GetLocal() or nil
	local my_pid = lp and Player and Player.GetPlayerID and Player.GetPlayerID(lp) or nil
	local pid_ok = my_pid == nil or (data.player_id == nil or data.player_id == my_pid)
	local mine = hero and pid_ok and (data.entindex_hero == nil or data.entindex_hero == Entity.GetIndex(hero))
	log("event", name, data.notification_type or data.event_npc_name or "")
	if name == "dark_carnival_show_airlock_arrow" then
		local ax, ay = tonumber(data.x) or 0, tonumber(data.y) or 0
		-- an arrow at (0, 0) is junk: it would open the exit in our books and send the hero to the map's
		-- middle (from the v2.4 script by another author)
		if math.abs(ax) + math.abs(ay) <= 64 then
			log("airlock arrow ignored: junk coordinates", string.format("%.0f,%.0f", ax, ay))
			return
		end
		run.arrow = Vector(ax, ay, tonumber(data.z) or 0)
		-- On boss stages (or once Survive isn't counting down), the airlock arrow only appears when the exit unlocks
		if run.had_boss_obj or run.objectives.DefeatBoss ~= nil or run.objectives.Survive ~= false then
			run.backstage_open = true
			run.backstage_event = true
			if run.had_boss_obj or run.objectives.DefeatBoss ~= nil then run.boss_killed = true end
		end
	elseif name == "dark_carnival_hide_airlock_arrow" then
		run.arrow = nil
	elseif name == "dark_carnival_ping" then
		-- The event is real (seen in the third test's log, 2026-12-09, when teammates waited for us on the
		-- start buttons), but it carries no place: its fields are ping (a kind, 6 in the one seen), player_id
		-- and stars (fourth test's log). The coordinates the v2.4 script by another author reads from it
		-- aren't there, so run.last_ping stays empty; kept in case another kind of ping has them.
		local px, py, pz = tonumber(data.x or data.pos_x), tonumber(data.y or data.pos_y), tonumber(data.z or data.pos_z) or 0
		if px and py and (px ~= 0 or py ~= 0) then
			run.last_ping = {pos = Vector(px, py, pz), at = now()}
		end
		if not run.ping_logged then
			run.ping_logged = true
			local parts = {}
			for k, v in pairs(data) do parts[#parts + 1] = tostring(k) .. "=" .. tostring(v) end
			table.sort(parts)
			log("ping fields", table.concat(parts, " "))
		end
	elseif name == "dark_carnival_show_direction_hint" then
		run.hints[data.hint_id or 0] = {pos = Vector(data.x or 0, data.y or 0, data.z or 0), entindex = data.entindex}
	elseif name == "dark_carnival_hide_direction_hint" then
		run.hints[data.hint_id or 0] = nil
	elseif name == "interact_event_npc" and mine then
		local idx = data.entindex_event_npc or -1
		local npc_name = data.event_npc_name or ""
		if npc_name == SHOPKEEPER then
			-- Teammates' shop events broadcast without entindex_hero/player_id:
			-- if ShopIsOpen isn't actually visible on OUR screen, ONLY accept when WE clicked the shopkeeper recently,
			-- haven't already finished shopping here, and aren't parked on a ready pressure plate!
			-- (From the v2.4 script by another author. Ours took any shop event within 560 of the shopkeeper:
			-- standing ready on a plate next to the shop, the hero "closed" each teammate's shop by stepping
			-- off the plate and walked back, every two seconds for as long as they shopped; third test, 2026-12-09.)
			local ui_root = hud_panel("CustomUIRoot")
			local ok_so, shop_vis = false, false
			if ui_root then ok_so, shop_vis = pcall(ui_root.HasClass, ui_root, "ShopIsOpen") end
			if not (ok_so and shop_vis) then
				local on_plate_now = hero and NPC.HasModifier(hero, PLATE)
				local already_done = run.shop_finishes and (run.shop_finishes[idx] or 0) > 0
				local recent_click = (now() - (run.shop_click_at or -99)) <= 3.8
				local near_shop = false
				if hero and recent_click and not on_plate_now and not already_done then
					local hpos = Entity.GetAbsOrigin(hero)
					for _, u in ipairs(NPCs.GetAll()) do
						if (idx > 0 and Entity.GetIndex(u) == idx) or NPC.GetUnitName(u) == SHOPKEEPER then
							if (Entity.GetAbsOrigin(u) - hpos):Length2D() <= 460 then near_shop = true break end
						end
					end
				end
				if not near_shop then return end
			end
			shared.shop_entindex = idx
			Config.WriteString("dc_shared", "shop_done", "")
		end
		run.talk_watch = nil
		run.dialog = {npc = npc_name, entindex = idx, opened = now(), visit = (run.visits[idx] or 0) + 1}
		run.visits[idx] = run.dialog.visit
		-- An NPC's dialog closes as the hero walks off. Doozy's opened 0.1 s after the walk to him timed out and
		-- the hero, on its way to the shop, closed it before a pick (test of 2026-12-09); the user had to open it
		-- again. A walk still going is stopped where the dialog opened (the dialog is answered from think).
		if npc_name ~= SHOPKEEPER and hero and NPC.IsRunning(hero) then
			local _, player = hero_and_player()
			if player then
				Player.PrepareUnitOrders(player, ORDER.DOTA_UNIT_ORDER_STOP, nil, Vector(0, 0, 0), nil, ISSUER, hero, false, false, true,
					true, TAG)
				run.last_move = nil
			end
		end
	elseif name == "interact_event_npc_response" and mine then
		if (data.dismiss or 0) == 1 or (data.event_npc_response or 0) == 0 then
			if run.dialog and run.dialog.npc == SHOPKEEPER then
				-- Never let a teammate's shop close event abort OUR open shop while ShopIsOpen is still visible!
				local ui_root = hud_panel("CustomUIRoot")
				local ok_so, shop_vis = false, false
				if ui_root then ok_so, shop_vis = pcall(ui_root.HasClass, ui_root, "ShopIsOpen") end
				if ok_so and shop_vis then return end
				shared.shop_entindex = nil
			end
			run.dialog = nil
			run.last_dialog_end = now()
		end
	elseif name == "dark_carnival_respawn_used" then
		-- the server took our revive spot; only mark done when it matches our hero (teammates' revives fire it too!)
		local explicit_other = hero and data.entindex_hero ~= nil and data.entindex_hero ~= Entity.GetIndex(hero)
		if not explicit_other and run.revive_cast then
			run.revive_cast = "done"
			run.revive_done_at = now()
		end
	elseif name == "ui_notification" and data.notification_type == 1 then
		run.ten_left = now()
	elseif name == "ui_notification" and data.notification_type == 19 then
		-- the round of a stage that begins on its plates has begun (its 15 s count over; game logs of
		-- 2026-12-09: the stage clock goes from the count to 120 with this notice)
		run.round_started = true
	elseif name == "ui_notification" and data.notification_type == 16 then
		-- an optional objective is done (its direction hints go away with it). Working on the outposts
		-- within the last half minute, that is the outposts: the teammates finished them.
		if now() - (run.outpost_seen_at or -99) < 30 then run.outposts_done = true end
	elseif name == "ui_notification" and data.notification_type == 5 then
		-- Big Top Brawl: the fight itself starts here, some 20 s into the stage (first test, 2026-12-08:
		-- until this notice the hero's hits on teammates did nothing, from it on its health went down)
		run.brawl_on = true
	elseif name == "ui_notification" and data.notification_type == 2 then
		run.backstage_open = true
		run.backstage_event = true
		if run.had_boss_obj or run.objectives.DefeatBoss ~= nil then run.boss_killed = true end
	elseif name == "ui_notification" and data.notification_type == 0 then
		-- Retire previous backstage arch/NPCs before forgetting them so we never backtrack
		local prev_exit = run.exit_last or run.exit_cache or run.last_al_pos or (hero and Entity.GetAbsOrigin(hero) or nil)
		if prev_exit then run.prev_room_pos = Vector(prev_exit.x, prev_exit.y, prev_exit.z or 0) end
		if plates.retire_airlock then plates.retire_airlock() end
		run.backstage_open, run.backstage_event, run.ten_left, run.exit_cache, run.walls, run.stuck_dirs, run.ground = false, false, nil, nil, nil, nil, nil
		run.inward, run.inward_tried = nil, nil
		run.had_boss_obj, run.had_survive_obj, run.boss_killed = false, false, false
		run.stage_start_at = now()
		run.stage_start_pos = hero and Entity.GetAbsOrigin(hero) or run.stage_start_pos
		run.round_started = false
		-- (the HUD still says "airlock": see airlock_step)
		run.stage_began_in_airlock, run.airlock_over_logged = run.in_airlock == true, nil
		-- the last stage's boss and arena (spot.arena_center)
		run.last_boss_pos, run.last_boss_seen, run.boss_center_pt, run.any_boss_cache = nil, nil, nil, nil
		run.mbox_picking, run.mbox_shuffled, run.round_ability_at = false, false, nil
		shared.mbox_pick_phase = nil
		run.exit_last = nil
		run.wall_cells, run.wall_version, run.path, run.progress, run.hold_override = nil, (run.wall_version or 0) + 1, nil, nil, nil
		run.nav_cache, run.nav_cache_n, run.path_ok_cache, run.walk_detour, run.ent_cache = nil, 0, nil, nil, nil
		run.safe, run.hold, run.goal_stuck, run.wall_reset_at = nil, nil, nil, nil
		-- a stage started: forget the airlock
		run.talked, run.visits, run.talk_retries, run.talk_watch, run.shop_finishes, run.npc_tried = {}, {}, {}, nil, {}, {}
		-- the outposts of the stage before (entity indexes are handed out again)
		run.outposts_done, run.outpost_fails, run.outpost_try, run.outpost_seen_at = false, nil, nil, nil
		run.plate_try, run.plate_spot, run.airlock, run.plate_arrived, run.airlock_at, run.last_dialog_end = 0, nil, nil, nil, nil, nil
		run.airlock_entry, run.entry_airlocks, run.bad_airlocks = nil, {}, {}
		run.backstage_since, run.plate_direct_until, run.talk_direct_until, run.shop_closed, run.walk_direct = nil, nil, nil, nil, nil
		Config.WriteString("dc_shared", "shop_done", "")
		run.hints = {}
		run.boss_samples, run.boss_hopeless, run.survive_boss, run.timed_stage, run.arrow = nil, nil, nil, nil, nil
		run.survive_low = nil
		run.rope_fresh = true
		run.escort_vip, run.escort_since, run.escort_rocks, run.escort_watch, run.escort_roam, run.next_channel_click = nil, nil, nil, nil, nil, nil
		run.escort_waiting, run.cap_peel_until, run.obj_done, run.crystal_click_t = nil, nil, nil, nil
		run.plate_unmet_since, run.plate_lock_until, run.last_ping = nil, nil, nil
		run.plate_stale_zone, run.shop_click_at = nil, nil
	elseif name == "ui_notification" and data.notification_type == 18 then
		-- Mystery Box shuffle/preview round started: lock out premature pick clicks until notification 7
		run.mbox_picking, run.mbox_shuffled = false, true
		shared.mbox_pick_phase = nil
		run.mbox_shuffle_at = now()
	elseif name == "ui_notification" and data.notification_type == 7 then
		-- Mystery Box picking timer started (45s) — safe to walk up and right-click/open best closed box
		run.mbox_picking, run.mbox_shuffled = true, true
		shared.mbox_pick_phase = now()
	elseif name == "event_round_ability_used" then
		-- our own use of the round's ability: a cannon shot, a globe dash, a mystery box opened (in the
		-- logs it follows each of our own and nobody else's)
		run.round_ability_at = now()
	elseif name == "ui_notification" and data.notification_type == 15 and hero then
		-- an optional objective started: log its units (some names are still guesses)
		run.survey_optional_at = now() + 2
	end
end

-- the objective's own units, once, a moment after it starts
local function survey_optional(hero)
	if not (run.survey_optional_at and now() >= run.survey_optional_at) then return end
	run.survey_optional_at = nil
	if not ui.debug:Get() then return end
	local team = Entity.GetTeamNum(hero)
	local seen = {}
	for _, npc in ipairs(NPCs.GetAll()) do
		local name = NPC.GetUnitName(npc) or ""
		local objective_like = name:find("vip") or name:find("prison") or name:find("outpost") or name:find("crystal")
			or name:find("button") or name:find("capture") or name:find("retrieval") or name:find("escort")
		if name:find("dark_carnival", 1, true) and not name:find("funhouse_event_npc", 1, true)
			and (Entity.GetTeamNum(npc) == team or Entity.GetTeamNum(npc) == 4 or objective_like) then
			local mods = NPC.GetModifiers(npc) -- not GetModifierByIndex(npc, 0): that index counts from 1
			local m = mods and mods[1]
			local key = name .. "/" .. (m and Modifier.GetName(m) or "")
			seen[key] = (seen[key] or 0) + 1
		end
	end
	local parts = {}
	for k, n in pairs(seen) do parts[#parts + 1] = n .. "x " .. k end
	table.sort(parts)
	log("optional units", table.concat(parts, ", "))
end

-- the hero's attack animations drive the fight loop's attack clock
function selfplay.OnUnitAnimation(data)
	if not data or not data.unit or not in_mode() then return end
	local hero = Heroes.GetLocal()
	if not hero or Entity.GetIndex(data.unit) ~= Entity.GetIndex(hero) then return end
	local seq = string.lower(data.sequenceName or "")
	if seq:find("attack", 1, true) then
		-- `castpoint` already carries the playback rate (measured in game, docs/GOTCHAS.md section 13:
		-- 0.35 / rate for a 0.35 attack point); dividing it once more opened the "swing is over" window
		-- 30-60 ms before the hit, and a move order in that gap cancelled the attack
		local rate = (data.playbackRate and data.playbackRate > 0) and data.playbackRate or 1
		run.anim = {t = now(), point = data.castpoint or (0.3 / rate)}
		run.attacks = (run.attacks or 0) + 1
	end
end

-- Debug ledger of what hurts us, by attacker and spell; printed with the beat and reset there.
function selfplay.OnEntityHurt(data)
	if not data or not data.target or not data.damage then return end
	local hero = Heroes.GetLocal()
	if not hero or Entity.GetIndex(data.target) ~= Entity.GetIndex(hero) then return end
	-- a drain on us: the danger map keeps the hero out of its reach while it holds (DRAIN_RADIUS there)
	if data.ability and data.source and (Ability.GetName(data.ability) or ""):find("life_drain", 1, true) then
		shared.drain_hit = {src = data.source, t = now()}
	end
	if not ui.debug:Get() then return end
	-- a blow from an enemy's spell: what the danger map had where the hero stood (shared.danger_explain)
	if data.ability and data.damage >= 60 and shared.danger_explain and now() >= (run.hit_log_at or 0) then
		run.hit_log_at = now() + 0.3
		local hp_pos = Entity.GetAbsOrigin(hero)
		local ok_x, why = pcall(shared.danger_explain, hp_pos.x, hp_pos.y)
		log("danger: hit by", Ability.GetName(data.ability) or "?", math.floor(data.damage), "task", tostring(run.task),
			ok_x and why or "?")
	end
	local src = data.source and Entity.IsNPC(data.source) and NPC.GetUnitName(data.source) or "?"
	src = src:gsub("^npc_dota_", ""):gsub("^dark_carnival_", "")
	local key = data.ability and (src .. "/" .. Ability.GetName(data.ability):gsub("^dark_carnival_", "")) or src
	run.hurt = run.hurt or {}
	run.hurt[key] = (run.hurt[key] or 0) + data.damage
end

function selfplay.OnPostReceivedNetMessage(msg)
	if not msg then return end
	if msg.message_id == 466 then
		local kind = net.parse_chat_event(msg)
		if modern then return end
		if kind ~= nil then ext.on_chat_event(kind) end
		return
	end
	if msg.message_id ~= 148 or not in_mode() then return end
	local name, data = net.parse(msg)
	if name then on_event(name, data or {}) end
end

function selfplay.OnChatEvent(data)
	if data and data.type ~= nil then ext.on_chat_event(data.type) end
end
--#endregion

scope.backstage_open = backstage_open
scope.wants = wants
scope.hud_panel = hud_panel
scope.read_hud = read_hud
scope.survey_optional = survey_optional
end
