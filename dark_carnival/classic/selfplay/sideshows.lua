return function(scope)
local Config = scope.Config
local run, now, ui, log = scope.run, scope.now, scope.ui, scope.log
local optional, fight, first_modifier, ext = scope.optional, scope.fight, scope.first_modifier, scope.ext
local TAG, set_task, move_to, shared = scope.TAG, scope.set_task, scope.move_to, scope.shared
local plates, nearest_npc, walk_to, talk_to = scope.plates, scope.nearest_npc, scope.walk_to, scope.talk_to
local backstage_open, order, ORDER, PLATE = scope.backstage_open, scope.order, scope.ORDER, scope.PLATE
local wants, spot, find_airlock, stand_on_plate = scope.wants, scope.spot, scope.find_airlock, scope.stand_on_plate
local stalled, hint_spot, exit_spot, selfplay = scope.stalled, scope.hint_spot, scope.exit_spot, scope.selfplay
local in_mode, phase_left = scope.in_mode, scope.phase_left

--#region Sideshows
-- Bonus rounds. Their props aren't in the mode's unit files, so with the debug log on every
-- sideshow logs what is on the field.
local side = {
	next_scan = 0,
	hazards = {},   -- [idx] = {pos=Vec, r=num, expires=t, name=str, entity=ent, ent_id=id}
	rewards = {},   -- [idx] = {pos=Vec, land_pos=Vec, val=num, expires=t, name=str, entity=ent, ent_id=id, is_globe_drop=bool, bad=bool}
	pads = {},      -- [idx] = {pos=Vec, expires=t, name=str}
	projs = {},     -- [handle] = {x,y,vx,vy,t,life}
	seen_fx = {},   -- one-shot debug log of unique bonus particle names
	pick_ents = {},
	prop_ents = {},
	globe = {enc = nil, center = nil, min_x = 0, max_x = 0, min_y = 0, max_y = 0, safe_r = 680, grid_ok = true, mounted_cal = false, prev_pos = nil, prev_t = 0, vel_x = 0, vel_y = 0, wind_x = 0, wind_y = 0, cmd_dx = 0, cmd_dy = 0, cmd_t = 0, logged = false, mount_flip = 0},
	cannon_ready_since = nil,
	rope_still_since = nil,
	rope_last_pos = nil,
	mbox_ready_since = nil,
}

function side.reset_fx()
	side.hazards, side.rewards, side.pads, side.projs, side.seen_fx = {}, {}, {}, {}, {}
	side.pick_ents, side.prop_ents, side.next_ent_scan = {}, {}, 0
	side.cannon_ready_since, side.rope_still_since, side.rope_last_pos, side.mbox_ready_since = nil, nil, nil, nil
	side.mbox_tries, side.mbox_bad, side.mbox_list, side.mbox_list_until = nil, nil, nil, nil
	side.next_scan, side.live_enc = 0, nil
	side.cannon_enc, side.cannon_anchor, side.cannon_seen, side.cannon_bad, side.cannon_at_key = nil, nil, nil, nil, nil
	side.cannon_known, side.cannon_live, side.cannon_land, side.cannon_dumped, side.cannon_scan_enc = nil, nil, nil, nil, nil
	side.mbox_pos, side.mbox_last_move, side.mbox_saw_move = nil, nil, nil
	side.mbox_cur, side.mbox_opened, side.mbox_seen_use = nil, nil, nil
	if side.reset_uni then side.reset_uni() end -- the unicycle's own state, declared further down
	side.globe = {enc = nil, center = nil, min_x = 0, max_x = 0, min_y = 0, max_y = 0, safe_r = 680, grid_ok = true, mounted_cal = false, prev_pos = nil, prev_t = 0, vel_x = 0, vel_y = 0, wind_x = 0, wind_y = 0, cmd_dx = 0, cmd_dy = 0, cmd_t = 0, logged = false, mount_flip = 0}
end
run.side_reset = side.reset_fx

local function side_resolve_ent(ent, id)
	if ent and Entity.IsEntity and Entity.IsEntity(ent) and Entities.Contains(ent) then
		return ent
	end
	if id and math.tointeger(id) == id and id >= 0 and id < 32768 and Entity.Get then
		local ok, e = pcall(Entity.Get, id)
		if ok and e and Entity.IsEntity(e) and Entities.Contains(e) and Entity.GetIndex(e) == id then
			return e
		end
	end
	return nil
end

local function side_ent_pos(entry)
	if not entry then return nil end
	local e = side_resolve_ent(entry.entity, entry.ent_id)
	if e and not Entity.IsDormant(e) then
		entry.entity = e
		local ok, o = pcall(Entity.GetAbsOrigin, e)
		if ok and o and (o.x ~= 0 or o.y ~= 0) and o:Length() < math.huge then
			return o
		end
	end
	if entry.land_pos then return entry.land_pos end
	return entry.pos
end

local function side_is_globe_drop_fx(nm)
	return nm:find("rolling_globe_drop", 1, true) ~= nil
		or nm:find("globe_drop", 1, true) ~= nil
		or nm:find("globe_prize", 1, true) ~= nil
		or nm:find("globe_reward", 1, true) ~= nil
		or nm:find("globe_pickup", 1, true) ~= nil
end

local function side_is_reward_fx(nm)
	if side_is_globe_drop_fx(nm) then return true end
	return nm:find("coin", 1, true) ~= nil or nm:find("tome", 1, true) ~= nil
		or nm:find("life_pickup", 1, true) ~= nil or nm:find("gold_pickup", 1, true) ~= nil
		or nm:find("gold_bag", 1, true) ~= nil or nm:find("bag_of_gold", 1, true) ~= nil
		or nm:find("xp_pickup", 1, true) ~= nil or nm:find("attribute_tome", 1, true) ~= nil
		or nm:find("jackpot", 1, true) ~= nil or nm:find("prize", 1, true) ~= nil
		or nm:find("reward", 1, true) ~= nil or nm:find("treasure", 1, true) ~= nil
		or nm:find("loot_drop", 1, true) ~= nil or nm:find("bonus_drop", 1, true) ~= nil
		or nm:find("star_pickup", 1, true) ~= nil or nm:find("candy", 1, true) ~= nil
		or (nm:find("pickup", 1, true) ~= nil and not nm:find("bomb", 1, true) and not nm:find("hazard", 1, true))
end

local function side_decode_globe_cp2(v)
	-- Matches Valve's rolling_globe_drop.vpcf CP2 encoding (same particle used in Mystery Box):
	-- (0, 0.7)=150 gold, (0, 1.5)=500 gold, (1, *)=XP/small prize, (2, 1)=+3 stats tome, (3, 1)=extra life
	if not v then return 50, nil, false end
	local x, y = v.x, v.y
	if math.abs(x - 3) < 0.08 then return 180, "life", false end
	if math.abs(x - 2) < 0.08 then return 135, "tome+3", false end
	if math.abs(x) < 0.08 and y >= 1.2 then return 120, "gold500", false end
	if math.abs(x) < 0.08 and y >= 0.3 then return 72, "gold150", false end
	if math.abs(x - 1) < 0.08 then return 60, "drop_xp", false end
	if x < -0.1 or x > 3.5 then return 0, "unknown_cp2", true end
	return 52, "globe_drop", false
end

function side.on_particle_create(data)
	if not (data and data.index) then return end
	local nm = ((data.fullName or data.name) or ""):lower()
	if nm == "" then return end
	local t = now()
	local enc = run.encounter or ""
	-- Cannonball: the effect a hit makes says what the target was (side.cannon_learn)
	if enc == "bonus_hero_cannonball" then
		local value = side.cannon_fx_value(nm)
		if value then
			side.cannon_fx = side.cannon_fx or {}
			side.cannon_fx[data.index] = {value = value, t = t}
			if data.entity then side.cannon_learn(data.entity, nil, value) end
		end
	end
	-- Track glowing start pads / pressure plates in airlocks and bonus pre-start
	if run.in_airlock or enc:find("^bonus_") then
		if nm:find("pressure_plate", 1, true) or nm:find("start_pad", 1, true) or nm:find("ready_pad", 1, true)
			or nm:find("press_button", 1, true) or (nm:find("dark_carnival", 1, true) and (nm:find("button", 1, true) or nm:find("plate", 1, true) or nm:find("pad", 1, true))) then
			side.pads[data.index] = {pos = data.position or nil, expires = t + 30, name = nm}
			return
		end
	end
	local is_gdrop = side_is_globe_drop_fx(nm)
	if enc == "bonus_player_battle" or enc == "bonus_mystery_box" then return end
	if not enc:find("^bonus_") and not (is_gdrop and not run.in_airlock) then return end
	if ui.debug:Get() and not side.seen_fx[nm] then
		side.seen_fx[nm] = true
		log("bonus fx", enc, nm)
	end
	local ent = side_resolve_ent(data.entity, data.entity_id) or side_resolve_ent(data.entityForModifiers, data.entity_for_modifiers_id)
	local eid = data.entity_id or data.entity_for_modifiers_id
	local init_pos = (data.position and (data.position.x ~= 0 or data.position.y ~= 0)) and Vector(data.position.x, data.position.y, data.position.z) or nil
	-- Track minigame reward particles (including Valve's rolling_globe_drop.vpcf!)
	if side_is_reward_fx(nm) and not nm:find("bomb", 1, true) and not nm:find("hazard", 1, true) and not nm:find("trap", 1, true) then
		local val = nm:find("life", 1, true) and 170
			or (nm:find("tome", 1, true) and 125
			or ((nm:find("gold_bag", 1, true) or nm:find("bag_of_gold", 1, true) or nm:find("jackpot", 1, true)) and 95
			or (is_gdrop and 65 or (nm:find("gold", 1, true) and 60 or 40))))
		side.rewards[data.index] = {
			pos = init_pos, land_pos = nil, val = val,
			-- (the derby's coins are this particle too, and lie there for all of its 45 s)
			expires = t + (is_gdrop and (enc == "bonus_unicycle_race" and 120 or 35) or 18),
			name = nm, entity = ent, ent_id = eid,
			is_globe_drop = is_gdrop, bad = false,
		}
		-- the first reward of an encounter: its round is live
		side.live_enc = enc
		return
	end
	-- Track bomb / meteor / ground-warning / AoE hazard particles in rolling globe / unicycle / bonus rooms
	-- (the Rolling Globe's bombs are marked with particles/enemies/calldown_marker.vpcf, CP1.x the radius:
	-- seen in the first test, 2026-12-08, and missed by every word below, so the ball rolled under them)
	if nm:find("bomb", 1, true) or nm:find("meteor", 1, true) or nm:find("warning", 1, true)
		or nm:find("calldown", 1, true)
		or nm:find("telegraph", 1, true) or nm:find("target_ground", 1, true) or nm:find("ground_marker", 1, true)
		or nm:find("marker_red", 1, true) or nm:find("danger", 1, true) or nm:find("explosion", 1, true)
		or nm:find("anvil", 1, true) or nm:find("aoe_indicator", 1, true) or nm:find("hazard", 1, true)
		or nm:find("ring_red", 1, true) or nm:find("fire_patch", 1, true) or nm:find("lava", 1, true)
		or nm:find("spike", 1, true) or nm:find("mine", 1, true) or nm:find("saw", 1, true)
		or nm:find("pie_splat", 1, true) or nm:find("banana", 1, true) or nm:find("whoopee", 1, true) then
		if not nm:find("wind", 1, true) and not nm:find("dust", 1, true) and not nm:find("confetti", 1, true)
			and not nm:find("green", 1, true) and not nm:find("arrow", 1, true) and not nm:find("drop", 1, true) then
			side.hazards[data.index] = {pos = init_pos, r = 190, expires = t + 3.2, name = nm, entity = ent, ent_id = eid}
		end
	end
end

function side.on_particle_update(data)
	if not (data and data.index and data.position) then return end
	local cp = data.controlPoint
	if cp ~= nil and cp ~= 0 and cp ~= 1 and cp ~= 2 then return end
	local p = data.position
	-- a cannonball hit's effect: where it is, is where the target was
	local cfx = side.cannon_fx and side.cannon_fx[data.index]
	if cfx then
		side.cannon_fx[data.index] = nil
		if (cp == nil or cp == 0) and (p.x ~= 0 or p.y ~= 0) then side.cannon_learn(nil, p, cfx.value) end
		return
	end
	local h = side.hazards[data.index]
	if h then
		if p.x == 0 and p.y == 0 and p.z == 0 then return end
		if cp == 1 and p.x > 60 and p.x < 520 and p.y == 0 and p.z == 0 then
			h.r = math.max(125, math.min(340, p.x))
		elseif cp == 0 or not h.pos then
			h.pos = Vector(p.x, p.y, p.z)
		end
		return
	end
	local rw = side.rewards[data.index]
	if rw then
		if cp == 2 and rw.is_globe_drop then
			local val, lbl, bad = side_decode_globe_cp2(p)
			rw.val, rw.bad = val, bad
			if lbl then rw.name = "globe_drop:" .. lbl end
			if ui.debug:Get() and bad then
				log("globe drop unknown cp2", string.format("x=%.2f y=%.2f z=%.2f", p.x, p.y, p.z))
			end
			return
		end
		if p.x == 0 and p.y == 0 and p.z == 0 then return end
		if cp == 0 then
			rw.pos = Vector(p.x, p.y, p.z)
			rw.expires = now() + (rw.is_globe_drop and 35 or 18)
		elseif cp == 1 and rw.is_globe_drop then
			-- In rolling_globe_drop.vpcf, CP1 can hold the world landing point (far from 0,0)
			if math.abs(p.x) > 120 or math.abs(p.y) > 120 then
				rw.land_pos = Vector(p.x, p.y, p.z)
			end
		elseif not rw.pos and cp ~= 2 then
			rw.pos = Vector(p.x, p.y, p.z)
		end
		return
	end
	if p.x == 0 and p.y == 0 and p.z == 0 then return end
	local pd = side.pads[data.index]
	if pd and (cp == 0 or not pd.pos) then pd.pos = Vector(p.x, p.y, p.z) end
end

function side.on_particle_update_ent(data)
	if not (data and data.index) then return end
	if data.controlPoint ~= nil and data.controlPoint ~= 0 then return end
	local entry = side.rewards[data.index] or side.hazards[data.index]
	if not entry then return end
	local e = side_resolve_ent(data.entity, data.entIdx or data.entity_id)
	if e then
		entry.entity = e
		entry.ent_id = Entity.GetIndex(e)
	elseif data.entIdx or data.entity_id then
		entry.ent_id = data.entIdx or data.entity_id
	end
end

function side.on_entity_destroy(ent)
	if not ent then return end
	for k, v in pairs(side.rewards) do
		if v.entity == ent then side.rewards[k] = nil end
	end
	for k, v in pairs(side.hazards) do
		if v.entity == ent then side.hazards[k] = nil end
	end
end

function side.on_particle_destroy(data)
	if not (data and data.index) then return end
	side.hazards[data.index] = nil
	side.rewards[data.index] = nil
	side.pads[data.index] = nil
end

function side.prune_fx(t)
	for k, v in pairs(side.hazards) do if t > v.expires then side.hazards[k] = nil end end
	for k, v in pairs(side.rewards) do if t > v.expires then side.rewards[k] = nil end end
	for k, v in pairs(side.pads) do if t > v.expires then side.pads[k] = nil end end
	for k, v in pairs(side.projs) do if t - v.t > v.life then side.projs[k] = nil end end
end

function side.all_mods_str(npc)
	local ok, ms = pcall(NPC.GetModifiers, npc)
	if not (ok and ms) then return "" end
	local out = {}
	for _, m in ipairs(ms) do
		local mn = Modifier.GetName(m)
		if mn and mn ~= "" then out[#out + 1] = mn:lower() end
	end
	return table.concat(out, " ")
end

function side.is_hazard_str(s)
	if not s or s == "" then return false end
	if s:find("rolling_globe_drop", 1, true) or s:find("globe_drop", 1, true)
		or s:find("coin", 1, true) or s:find("tome", 1, true) or s:find("life_pickup", 1, true)
		or s:find("gold_bag", 1, true) or s:find("bag_of_gold", 1, true) or s:find("xp_pickup", 1, true)
		or s:find("reward", 1, true) or s:find("prize", 1, true) or s:find("shield", 1, true)
		or s:find("boost", 1, true) or s:find("speed_pad", 1, true) or s:find("checkpoint", 1, true) then
		return false
	end
	return s:find("banana", 1, true) ~= nil or s:find("peel", 1, true) ~= nil
		or s:find("slip", 1, true) ~= nil or s:find("trip_", 1, true) ~= nil
		or s:find("bomb", 1, true) ~= nil
		or s:find("barrel", 1, true) ~= nil or s:find("cone", 1, true) ~= nil
		or s:find("spike", 1, true) ~= nil or s:find("mine", 1, true) ~= nil
		or s:find("trap", 1, true) ~= nil or s:find("hazard", 1, true) ~= nil
		or s:find("pie_splat", 1, true) ~= nil or s:find("pie_", 1, true) ~= nil
		or s:find("oil", 1, true) ~= nil or s:find("slime", 1, true) ~= nil
		or s:find("puddle", 1, true) ~= nil or s:find("saw", 1, true) ~= nil
		or s:find("wheel", 1, true) ~= nil or s:find("meteor", 1, true) ~= nil
		or s:find("anvil", 1, true) ~= nil or s:find("obstacle", 1, true) ~= nil
		or s:find("danger", 1, true) ~= nil or s:find("warning", 1, true) ~= nil
		or s:find("explod", 1, true) ~= nil or s:find("fire_", 1, true) ~= nil
		or s:find("lava", 1, true) ~= nil or s:find("poison", 1, true) ~= nil
		or s:find("laser", 1, true) ~= nil or s:find("stun", 1, true) ~= nil
		or s:find("boulder", 1, true) ~= nil or s:find("rock_", 1, true) ~= nil
		or s:find("dummy_block", 1, true) ~= nil or s:find("barricade", 1, true) ~= nil
		or s:find("bumper", 1, true) ~= nil or s:find("hay_bale", 1, true) ~= nil
		or s:find("mud", 1, true) ~= nil or s:find("red_ring", 1, true) ~= nil
		or s:find("whoopee", 1, true) ~= nil or s:find("skull", 1, true) ~= nil
		or s:find("curse", 1, true) ~= nil
end

function side.reward_value(s)
	if not s or s == "" then return 0 end
	if side.is_hazard_str(s) then return 0 end
	if s:find("life", 1, true) or s:find("aegis", 1, true) or s:find("heart", 1, true) then return 165 end
	if s:find("tome", 1, true) or s:find("attribute", 1, true) or s:find("book", 1, true) then return 125 end
	if s:find("jackpot", 1, true) or s:find("chest", 1, true) or s:find("big_coin", 1, true) or s:find("mega", 1, true) or s:find("treasure", 1, true) or s:find("cheese", 1, true) then return 105 end
	if s:find("gold_bag", 1, true) or s:find("bag_of_gold", 1, true) or s:find("big_gold", 1, true) then return 95 end
	if s:find("rolling_globe_drop", 1, true) or s:find("globe_drop", 1, true) then return 72 end
	if s:find("gold", 1, true) or s:find("star", 1, true) or s:find("gem", 1, true) or s:find("ticket", 1, true) or s:find("crown", 1, true) or s:find("trophy", 1, true) or s:find("cog", 1, true) then return 62 end
	if s:find("xp_pickup", 1, true) or s:find("_xp", 1, true) or s:find("xp_", 1, true) or s:find("wisdom", 1, true) or s:find("rune", 1, true) then return 55 end
	if s:find("boost", 1, true) or s:find("turbo", 1, true) or s:find("speed_pad", 1, true) or s:find("magnet", 1, true) or s:find("shield_pick", 1, true) then return 46 end
	if s:find("coin", 1, true) or s:find("ring", 1, true) or s:find("pickup", 1, true) or s:find("candy", 1, true) or s:find("prize", 1, true) or s:find("reward", 1, true) or s:find("loot", 1, true) or s:find("gift", 1, true) or s:find("present", 1, true) or s:find("bag", 1, true) or s:find("_drop", 1, true) or s:find("checkpoint", 1, true) then return 42 end
	return 0
end

local function side_add_reward(rewards, o, val, tag)
	if not o or val <= 0 then return end
	-- Deduplicate particle + entity for the same pickup within 65u, keeping highest value
	for _, r in ipairs(rewards) do
		local dx, dy = r.pos.x - o.x, r.pos.y - o.y
		if dx * dx + dy * dy <= 65 * 65 then
			if val > r.val then r.val, r.tag, r.pos = val, tag, o end
			return
		end
	end
	rewards[#rewards + 1] = {pos = o, val = val, tag = tag}
end

function side.scan_pickups_and_hazards(hero, pos, max_r)
	local t = now()
	side.prune_fx(t)
	local rewards, hazards = {}, {}
	local team = Entity.GetTeamNum(hero)
	local enc = (run.encounter or ""):lower()
	local is_globe_enc = enc:find("globe", 1, true) ~= nil or enc:find("ball", 1, true) ~= nil
	for _, npc in ipairs(NPCs.GetAll()) do
		if npc ~= hero and not NPC.IsHero(npc) and not Entity.IsDormant(npc) then
			local o = Entity.GetAbsOrigin(npc)
			if o and (o - pos):Length2D() <= max_r and math.abs((o.z or pos.z) - pos.z) <= 450 then
				local un = (NPC.GetUnitName(npc) or ""):lower()
				local ms = side.all_mods_str(npc)
				local mdl = ""
				if optional.modelName then
					local ok_m, m_res = pcall(optional.modelName, npc)
					if ok_m and type(m_res) == "string" then mdl = m_res:lower() end
				end
				local both = un .. " " .. ms .. " " .. mdl
				local skip_npc = un:find("shopkeeper", 1, true) or un:find("event_npc", 1, true)
					or un:find("ringmaster_box", 1, true) or un:find("press_button", 1, true)
					or un:find("airlock", 1, true) or un:find("crowd", 1, true) or un:find("audience", 1, true)
				local is_mount_unit = un:find("unicycle", 1, true) or un:find("cannon", 1, true)
					or un:find("balloon", 1, true)
					or ((un:find("globe", 1, true) or un:find("sphere", 1, true) or un:find("ball", 1, true))
						and not un:find("drop", 1, true) and not un:find("pickup", 1, true) and not un:find("bomb", 1, true))
				local rv = (not skip_npc and not is_mount_unit) and side.reward_value(both) or 0
				if rv > 0 then
					side_add_reward(rewards, o, rv, un ~= "" and un or "npc_rw")
				elseif side.is_hazard_str(both) and not is_mount_unit then
					local vx, vy = 0, 0
					if Entity.IsAlive(npc) then
						local _, _, mvx, mvy = fight.motion(npc)
						vx, vy = mvx or 0, mvy or 0
					end
					hazards[#hazards + 1] = {pos = o, vx = vx, vy = vy, r = both:find("bomb", 1, true) and 205 or 150, tag = un}
				elseif not is_globe_enc and Entity.IsAlive(npc) and Entity.GetTeamNum(npc) ~= team
					and un ~= "npc_dota_thinker" and not skip_npc and not is_mount_unit
					and not un:find("drop", 1, true) and not un:find("pickup", 1, true) then
					-- Only treat unknown enemy NPCs as hazards if they aren't harmless passive pickup dummies
					local st_inv = Enum.ModifierState and Enum.ModifierState.MODIFIER_STATE_INVULNERABLE
					local st_uns = Enum.ModifierState and Enum.ModifierState.MODIFIER_STATE_UNSELECTABLE
					local invuln = st_inv ~= nil and NPC.HasState(npc, st_inv)
					local unsel = st_uns ~= nil and NPC.HasState(npc, st_uns)
					if not (invuln and unsel) then
						local _, _, mvx, mvy = fight.motion(npc)
						hazards[#hazards + 1] = {pos = o, vx = mvx or 0, vy = mvy or 0, r = 150, tag = un}
					end
				end
			end
		end
	end
	-- Physical dropped coins / gold bags / tomes / lives / runes / dynamic props (cached 0.25s)
	if t >= (side.next_ent_scan or 0) then
		side.next_ent_scan = t + 0.25
		local plist, props, hprops, mcounts, hmcounts = {}, {}, {}, {}, {}
		for _, e in ipairs(Entities.GetAll()) do
			local cn = Entity.GetClassName(e) or ""
			local lcn = cn:lower()
			if cn == "CDOTA_DarkCarnival_Pickup" or cn == "C_DOTA_DarkCarnival_Pickup"
				or cn == "CDOTA_Item_Physical" or cn == "C_DOTA_Item_Physical"
				or cn == "CDOTA_Item_Rune" or cn == "C_DOTA_Item_Rune"
				or lcn:find("pickup", 1, true) or lcn:find("goldbag", 1, true)
				or lcn:find("globedrop", 1, true) or lcn:find("treasure", 1, true)
				or lcn:find("banana", 1, true) or lcn:find("hazard", 1, true) then
				plist[#plist + 1] = e
			elseif optional.modelName and (cn == "CDynamicProp" or cn == "C_DynamicProp" or cn == "CBaseModelEntity" or cn == "C_BaseModelEntity") and not Entity.IsDormant(e) then
				local ok_m, mn = pcall(optional.modelName, e)
				if ok_m and type(mn) == "string" and mn ~= "" then
					local lmn = mn:lower()
					local is_bg = lmn:find("tree", 1, true) or lmn:find("wall", 1, true)
						or lmn:find("banner", 1, true) or lmn:find("lamp", 1, true)
						or lmn:find("tent", 1, true) or lmn:find("fence", 1, true)
						or lmn:find("bridge", 1, true) or lmn:find("floor", 1, true)
						or lmn:find("gear", 1, true) or lmn:find("arrow", 1, true)
						or lmn:find("crowd", 1, true) or lmn:find("arch", 1, true)
					if not is_bg and (lmn:find("banana", 1, true) or lmn:find("peel", 1, true)
						or lmn:find("bomb", 1, true) or lmn:find("cone", 1, true)
						or lmn:find("whoopee", 1, true) or lmn:find("oil", 1, true)
						or lmn:find("puddle", 1, true) or lmn:find("spike", 1, true)
						or lmn:find("mine", 1, true) or lmn:find("hay_bale", 1, true)
						or lmn:find("pie_splat", 1, true) or lmn:find("barricade", 1, true)) then
						hmcounts[lmn] = (hmcounts[lmn] or 0) + 1
						hprops[#hprops + 1] = {e = e, m = lmn}
					elseif not is_bg and not lmn:find("wheel", 1, true) and side.reward_value(lmn) > 0 then
						mcounts[lmn] = (mcounts[lmn] or 0) + 1
						props[#props + 1] = {e = e, m = lmn}
					end
				end
			end
		end
		-- Reject repetitive background map decorations (>14 copies of same reward prop model, >60 for hazards)
		local filtered_props, filtered_hprops = {}, {}
		for _, pr in ipairs(props) do
			if (mcounts[pr.m] or 0) <= 14 then filtered_props[#filtered_props + 1] = pr end
		end
		for _, hp in ipairs(hprops) do
			if (hmcounts[hp.m] or 0) <= 60 then filtered_hprops[#filtered_hprops + 1] = hp end
		end
		side.pick_ents = plist
		side.prop_ents = filtered_props
		side.haz_props = filtered_hprops
	end
	for _, pe in ipairs(side.pick_ents or {}) do
		if Entities.Contains(pe) and not Entity.IsDormant(pe) then
			local o = Entity.GetAbsOrigin(pe)
			if o and (o - pos):Length2D() <= max_r and math.abs((o.z or pos.z) - pos.z) <= 420 then
				local val, tag = 58, "dc_pickup"
				local cn_l = (Entity.GetClassName(pe) or ""):lower()
				local ok_in, inm = pcall(function()
					-- PhysicalItem.GetItem (docs/raw/game-components/core/physicalitem.md:9); the list table
					-- PhysicalItems, asked here before, has no GetItem, so the item's name was never read
					if PhysicalItem and PhysicalItem.GetItem then
						local ok_it, it = pcall(PhysicalItem.GetItem, pe)
						if ok_it and it then return Ability.GetName(it) or "" end
					end
					if optional.modelName then return optional.modelName(pe) or "" end
					return ""
				end)
				local mdl_l = ""
				if optional.modelName then
					local ok_mm, mm = pcall(optional.modelName, pe)
					if ok_mm and type(mm) == "string" then mdl_l = mm:lower() end
				end
				local full_s = cn_l .. " " .. ((ok_in and type(inm) == "string") and inm:lower() or "") .. " " .. mdl_l
				-- CRITICAL: Never classify dropped bananas / peels / traps / bombs as rewards!
				if side.is_hazard_str(full_s) then
					local hr = full_s:find("bomb", 1, true) and 205 or 150
					hazards[#hazards + 1] = {pos = o, vx = 0, vy = 0, r = hr, tag = "haz_pick:" .. full_s:sub(1, 32)}
				else
					if ok_in and type(inm) == "string" and inm ~= "" then
						local rv = side.reward_value(inm:lower())
						if rv > val then val = rv end
						tag = inm:lower()
					end
					side_add_reward(rewards, o, val, tag)
				end
			end
		end
	end
	-- Direct PhysicalItems / Runes APIs (catches dropped bags/tomes/runes even if class name differs)
	if PhysicalItems and PhysicalItems.GetAll then
		local ok_pi, pilist = pcall(PhysicalItems.GetAll)
		if ok_pi and type(pilist) == "table" then
			for _, pi in ipairs(pilist) do
				if pi and not Entity.IsDormant(pi) then
					local o = Entity.GetAbsOrigin(pi)
					if o and (o - pos):Length2D() <= max_r and math.abs((o.z or pos.z) - pos.z) <= 420 then
						local rv, tag, is_hz = 65, "phys_item", false
						-- PhysicalItem.GetItem, not PhysicalItems.GetItem: the list table has no such function
						local ok_it, it = pcall(PhysicalItem.GetItem, pi)
						local nm = (ok_it and it and (Ability.GetName(it) or ""):lower()) or ""
						local mdl_l = ""
						if optional.modelName then
							local ok_mm, mm = pcall(optional.modelName, pi)
							if ok_mm and type(mm) == "string" then mdl_l = mm:lower() end
						end
						if side.is_hazard_str(nm .. " " .. mdl_l) then
							is_hz = true
						elseif nm ~= "" then
							tag = nm
							local v2 = side.reward_value(nm)
							if v2 > 0 then rv = v2 end
						end
						if is_hz then
							hazards[#hazards + 1] = {pos = o, vx = 0, vy = 0, r = 155, tag = nm ~= "" and nm or "phys_haz"}
						else
							side_add_reward(rewards, o, rv, tag)
						end
					end
				end
			end
		end
	end
	if Runes and Runes.GetAll then
		local ok_rn, rlist = pcall(Runes.GetAll)
		if ok_rn and type(rlist) == "table" then
			for _, rn in ipairs(rlist) do
				if rn and not Entity.IsDormant(rn) then
					local o = Entity.GetAbsOrigin(rn)
					if o and (o - pos):Length2D() <= max_r and math.abs((o.z or pos.z) - pos.z) <= 380 then
						side_add_reward(rewards, o, 68, "rune")
					end
				end
			end
		end
	end
	for _, pr in ipairs(side.prop_ents or {}) do
		if Entities.Contains(pr.e) and not Entity.IsDormant(pr.e) then
			local o = Entity.GetAbsOrigin(pr.e)
			if o and (o - pos):Length2D() <= max_r and math.abs((o.z or pos.z) - pos.z) <= 220 then
				side_add_reward(rewards, o, side.reward_value(pr.m), pr.m)
			end
		end
	end
	for _, hp in ipairs(side.haz_props or {}) do
		if Entities.Contains(hp.e) and not Entity.IsDormant(hp.e) then
			local o = Entity.GetAbsOrigin(hp.e)
			if o and (o - pos):Length2D() <= max_r and math.abs((o.z or pos.z) - pos.z) <= 240 then
				local hr = hp.m:find("bomb", 1, true) and 195 or ((hp.m:find("banana", 1, true) or hp.m:find("peel", 1, true)) and 145 or 130)
				hazards[#hazards + 1] = {pos = o, vx = 0, vy = 0, r = hr, tag = "prop_haz"}
			end
		end
	end
	-- Particle-tracked rewards (incl. rolling_globe_drop.vpcf with live entity position!) & bomb telegraphs
	-- Note: falling sky-drops can have high Z (>650u above planks) while their XY is already the landing spot!
	for _, rw in pairs(side.rewards) do
		if not rw.bad then
			local ro = side_ent_pos(rw)
			local max_dz = rw.is_globe_drop and 3200 or 700
			if ro and (ro - pos):Length2D() <= max_r and math.abs((ro.z or pos.z) - pos.z) <= max_dz then
				side_add_reward(rewards, ro, rw.val or 55, rw.name or "fx_rw")
			end
		end
	end
	for _, hz in pairs(side.hazards) do
		local ho = side_ent_pos(hz)
		if ho and (ho - pos):Length2D() <= max_r then
			hazards[#hazards + 1] = {pos = ho, vx = 0, vy = 0, r = hz.r or 185, tag = hz.name}
		end
	end
	-- Active linear projectiles predicted ahead
	for _, pr in pairs(side.projs) do
		local dt = t - pr.t
		local cx, cy = pr.x + pr.vx * dt, pr.y + pr.vy * dt
		if fight.dist(cx, cy, pos.x, pos.y) <= max_r then
			hazards[#hazards + 1] = {pos = Vector(cx, cy, pos.z), vx = pr.vx, vy = pr.vy, r = 135, tag = "proj"}
		end
	end
	return rewards, hazards
end

function side.find_ability_matching(hero, pats)
	for i = 0, 23 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and not Ability.IsHidden(ab) and Ability.IsActivated(ab) then
			local an = (Ability.GetName(ab) or ""):lower()
			for _, pat in ipairs(pats) do
				if an:find(pat, 1, true) then return ab, an end
			end
		end
	end
	return nil, nil
end

function side.ray_clear_dist(pos, ux, uy, max_d, step)
	step = step or 60
	local d = step
	while d <= max_d do
		local pt = Vector(pos.x + ux * d, pos.y + uy * d, pos.z)
		if not GridNav.IsTraversable(pt) then return d - step end
		d = d + step
	end
	return max_d
end

local function scan_field(hero)
	local t = now()
	if not ui.debug:Get() or t < side.next_scan then return end
	side.next_scan = t + 6
	local pos = Entity.GetAbsOrigin(hero)
	local seen = {}
	for _, npc in ipairs(NPCs.GetAll()) do
		if npc ~= hero and (Entity.GetAbsOrigin(npc) - pos):Length2D() < 2500 then
			local key = NPC.GetUnitName(npc) .. "/" .. first_modifier(npc)
			seen[key] = (seen[key] or 0) + 1
		end
	end
	local parts = {}
	for key, n in pairs(seen) do parts[#parts + 1] = n .. "x " .. key end
	table.sort(parts)
	log("field", run.encounter, table.concat(parts, ", "))
	local spells = {}
	for i = 0, 23 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		-- (hidden ones too, marked: the Mystery Box's opener is one of them)
		if ab and not (Ability.GetName(ab) or ""):find("^special_bonus") then
			spells[#spells + 1] = Ability.GetName(ab) .. (Ability.IsHidden(ab) and "(h)" or "")
		end
	end
	log("spells", table.concat(spells, ","))
end

-- What a cannonball target is worth, from its unit name (normal 4, golden 25, red -10, tome, life).
local function cannon_value(name)
	if name:find("bomb", 1, true) or name:find("red", 1, true) or name:find("skull", 1, true)
		or name:find("penalty", 1, true) or name:find("trap", 1, true) then return -10 end
	if name:find("life", 1, true) then return 60 end
	if name:find("tome", 1, true) then return 40 end
	if name:find("gold", 1, true) then return 25 end
	return 4
end

-- Flight time for a landing `d` away: launch 1125, gravity 1012.5, pitch 15-65 (the low arc when it reaches).
local function flight_time(d)
	local v, g = 1125, 1012.5
	local s = math.min(1, d * g / (v * v))
	local pitch = math.max(math.rad(15), math.min(math.rad(65), 0.5 * math.asin(s)))
	return 2 * v * math.sin(pitch) / g
end

local function cannonball(hero, spell)
	if not Ability.IsCastable(spell, NPC.GetMana(hero)) then return false end
	local pos = Entity.GetAbsOrigin(hero)
	-- every target on the field with where it is and how it moves (side.cannon_targets, further down)
	local targets = {}
	for _, c in ipairs(side.cannon_targets(hero, pos)) do
		local d = math.sqrt((c.x - pos.x) ^ 2 + (c.y - pos.y) ^ 2)
		-- lead it by the flight time, twice so the time matches the led spot
		local t = flight_time(d)
		local lx, ly = c.x + c.vx * t, c.y + c.vy * t
		t = flight_time(math.sqrt((lx - pos.x) ^ 2 + (ly - pos.y) ^ 2))
		targets[#targets + 1] = {x = c.x + c.vx * t, y = c.y + c.vy * t, value = c.value}
	end
	local best, bx, by = 0, nil, nil
	for _, c in ipairs(targets) do
		if c.value > 0 then
			local score = 0
			for _, o in ipairs(targets) do
				if (o.x - c.x) ^ 2 + (o.y - c.y) ^ 2 <= 230 * 230 then score = score + o.value end
			end
			if score > best then best, bx, by = score, c.x, c.y end
		end
	end
	if not bx then return false end
	Ability.CastPosition(spell, Vector(bx, by, pos.z), false, ext.enabled(), true, TAG)
	log("cannon", string.format("%.0f,%.0f", bx, by), "score", best)
	run.next_order = now() + 0.6
	return true
end

-- Unicycle Derby: get on a unicycle (right-click one), then ride the coin trail, which runs the
-- whole lap. The unicycle turns toward the click and bounces off walls, so only ever click a
-- little way ahead on the loop.
local uni = {loop = nil, idx = 1, last_pos = nil, last_t = 0, speed = 0, logged = false}
-- Dropped with the rest of the sideshow state (end of the round, end of the match): its rides are
-- remembered by entity index, and those are handed out again.
function side.reset_uni()
	for key in pairs(uni) do uni[key] = nil end
	uni.idx, uni.last_t, uni.speed, uni.logged = 1, 0, 0, false
end

local function field_things(match)
	local out = {}
	for _, npc in ipairs(NPCs.GetAll()) do
		if NPC.GetUnitName(npc) == "npc_dota_thinker" and match(first_modifier(npc)) then
			out[#out + 1] = Entity.GetAbsOrigin(npc)
		end
	end
	return out
end

-- Check polygon signed area (shoelace): in Dota 2 (+X right, +Y up), CW loop has negative area.
local function ensure_loop_cw(loop)
	if not loop or #loop < 4 then return loop end
	local n = #loop
	local area2 = 0
	for i = 1, n do
		local a = loop[i]
		local b = loop[i % n + 1]
		area2 = area2 + (a.x * b.y - b.x * a.y)
	end
	if area2 > 0 then
		for i = 1, math.floor(n / 2) do
			loop[i], loop[n - i + 1] = loop[n - i + 1], loop[i]
		end
	end
	return loop
end

-- Build a 24-point CLOCKWISE ring around (cx, cy) snapping each ray to the midpoint of the traversable track band
local function build_cw_ring(cx, cy, z, ref_r)
	local ring = {}
	local r_hint = math.max(420, math.min(2600, ref_r or 1100))
	local r_min_s = math.max(180, r_hint * 0.35)
	local r_max_s = math.min(3200, r_hint * 1.85)
	local n = 24
	for k = 0, n - 1 do
		-- Decreasing theta = clockwise in Dota 2 (+X east, +Y north): bottom -> left -> top -> right -> bottom
		local th = -k * (2 * math.pi / n)
		local ca, sa = math.cos(th), math.sin(th)
		local best_r, best_err = nil, math.huge
		local step = 80
		local run_s, run_e = nil, nil
		for r = r_min_s, r_max_s, step do
			local pt = Vector(cx + ca * r, cy + sa * r, z)
			if GridNav.IsTraversable(pt) then
				if not run_s then run_s = r end
				run_e = r
			else
				if run_s and run_e and (run_e - run_s) >= 120 then
					local mid = (run_s + run_e) * 0.5
					local err = math.abs(mid - r_hint)
					if err < best_err then best_err, best_r = err, mid end
				end
				run_s, run_e = nil, nil
			end
		end
		if run_s and run_e and (run_e - run_s) >= 80 then
			local mid = (run_s + run_e) * 0.5
			local err = math.abs(mid - r_hint)
			if err < best_err then best_err, best_r = err, mid end
		end
		local chosen_r = best_r or r_hint
		ring[#ring + 1] = Vector(cx + ca * chosen_r, cy + sa * chosen_r, z)
	end
	return ensure_loop_cw(ring)
end

-- coins chained nearest-first from the one beside us, forced CLOCKWISE (One Lap = 200g!)
local function build_loop(pos, forward)
	local coins = field_things(function(m)
		return m:find("coin", 1, true) ~= nil and not side.is_hazard_str(m)
	end)
	if #coins < 8 then return nil end
	local used, loop = {}, {}
	local cur, best = nil, math.huge
	for i, c in ipairs(coins) do
		local d = (c - pos):Length2D()
		if d < best then cur, best = i, d end
	end
	if not cur then return end
	used[cur], loop[1] = true, coins[cur]
	while true do
		local here = coins[cur]
		local pick, pick_score
		for i, c in ipairs(coins) do
			if not used[i] then
				local d = (c - here):Length2D()
				local score = d
				if #loop == 1 then
					local dx, dy = (c.x - here.x) / math.max(d, 1), (c.y - here.y) / math.max(d, 1)
					score = d * (1.6 - (dx * forward.x + dy * forward.y))
				end
				if d < 720 and d > 25 and (not pick_score or score < pick_score) then pick, pick_score = i, score end
			end
		end
		if not pick then break end
		used[pick], cur = true, pick
		loop[#loop + 1] = coins[pick]
	end
	if #loop < 8 then return nil end
	-- Only accept a real closed loop around the track (not a tiny 1-corner cluster of leftover coins)
	local minx, maxx, miny, maxy = math.huge, -math.huge, math.huge, -math.huge
	for _, p in ipairs(loop) do
		if p.x < minx then minx = p.x end
		if p.x > maxx then maxx = p.x end
		if p.y < miny then miny = p.y end
		if p.y > maxy then maxy = p.y end
	end
	local span = math.max(maxx - minx, maxy - miny)
	local close_d = (loop[#loop] - loop[1]):Length2D()
	if span < 900 or close_d > 1400 then return nil end
	return ensure_loop_cw(loop)
end

-- The Unicycle Derby as it is: the lap is not a ring. The mode's own map (dota_addons/dark_carnival,
-- maps/events/unicycle_track.vpk) has it as 21 path_corner entities, track0..track20, each naming the
-- next: north up the west side, east along the top, south down the east side, then a hairpin and an
-- S through the middle back to the start. The driver before this one took the middle of the heroes'
-- bounding box for the centre of a circle and steered round it: in the fifth test (2026-12-09) that
-- put the hero into the trees inside the first corner, 40 gold against the winner's 570.
-- The wheel, from npc_abilities_event_rounds.txt (unicycle_race_summon_unicycle): top speed 750,
-- acceleration 175, turn rate 90..130 degrees a second, 1 s stun on a crash, 1.5 s on a banana; the
-- boost (5 s cooldown) and the brake (1 s, -1000 a second for half a second) are the hero's two spells.
-- The track (dark_carnival_unicycle_race_track): 47 coins of 10 gold, 4 tomes, a life, 8 bananas of
-- radius 50, pickup radius 70, 200 gold a lap. How the turn rate depends on speed and what exactly the
-- boost does are not in the data: taken as 90 always and "top speed at once" [unclear].
side.derby = {
	TRACK = {
		{-1628, -529}, {-1628, 192}, {-1628, 896}, {-1628, 1472}, {-960, 1472}, {-64, 1600}, {640, 1472},
		{1152, 1024}, {1536, 448}, {1600, -256}, {1472, -896}, {1024, -960}, {704, -192}, {320, 576},
		{-256, 704}, {-640, 320}, {-448, -192}, {-192, -768}, {-576, -1280}, {-960, -1280}, {-1472, -1152},
	},
	-- where the four unicycles wait (the map's unicycle_start volumes)
	STARTS = {{-1408, -192}, {-1600, -448}, {-1792, -768}, {-1984, -1024}},
	-- cells of the map's grid (unicycle_track.gnv) that are fence, deck or trees
	WALLS = {{-1184, 352}, {-480, 1184}, {-480, 1888}, {1888, 32}, {96, -480}, {608, 672}, {-96, -1632}, {-1120, 992}},
	MAX_SPEED = 750, ACCEL = 175, TURN = math.rad(90), BRAKE = 1000, HULL = 85,
}
do
	local D = side.derby

	local function wrap(a)
		while a > math.pi do a = a - 2 * math.pi end
		while a < -math.pi do a = a + 2 * math.pi end
		return a
	end

	-- The world's grid, one answer per 64-cell kept for the race: a look ahead asks about the same
	-- cells a couple of thousand times.
	function D.blocked(x, y)
		local cx, cy = math.floor(x / 64), math.floor(y / 64)
		local key = cx * 65536 + cy
		local cells = uni.cells
		if not cells then
			cells = {}
			uni.cells = cells
		end
		local v = cells[key]
		if v == nil then
			v = not GridNav.IsTraversable(Vector(cx * 64 + 32, cy * 64 + 32, uni.z or 0))
			cells[key] = v
		end
		return v
	end

	-- The track tile can be laid down turned: in the ninth test (2026-12-09) it stood elsewhere on the map
	-- and matched none of the start slots as the map file has them, and the old driver ran the race. The
	-- map is tried in all eight ways a square tile can lie (four turns, each also mirrored); the cells of
	-- its 64 grid stay cells.
	D.TRANSFORMS = {
		function(x, y) return x, y end,
		function(x, y) return -y, x end,
		function(x, y) return -x, -y end,
		function(x, y) return y, -x end,
		function(x, y) return -x, y end,
		function(x, y) return -y, -x end,
		function(x, y) return x, -y end,
		function(x, y) return y, x end,
	}

	-- Does the map, laid down with its origin at (ox, oy) and turned by `tf`, agree with the world's grid?
	function D.fits(ox, oy, tf)
		for _, p in ipairs(D.TRACK) do
			local x, y = tf(p[1], p[2])
			if D.blocked(ox + x, oy + y) then return false, 0 end
		end
		local walls = 0
		for _, p in ipairs(D.WALLS) do
			local x, y = tf(p[1], p[2])
			if D.blocked(ox + x, oy + y) then walls = walls + 1 end
		end
		return walls >= #D.WALLS - 2, walls
	end

	-- Where the map lies in the world. The unicycles wait on its four start slots, and so do we once
	-- mounted; failing both (the script reloaded in mid-race), every origin on the tile grid around.
	function D.find(hero, pos)
		local tried = {}
		local function try(ox, oy, how, k)
			ox, oy = math.floor(ox / 64 + 0.5) * 64, math.floor(oy / 64 + 0.5) * 64
			local key = ox .. "," .. oy .. "," .. k
			if tried[key] then return nil end
			tried[key] = true
			local ok, walls = D.fits(ox, oy, D.TRANSFORMS[k])
			if ok then return {ox = ox, oy = oy, how = how, walls = walls, tf = D.TRANSFORMS[k], turn = k} end
			return nil
		end
		local rides = {}
		for _, npc in ipairs(NPCs.GetAll()) do
			if NPC.GetUnitName(npc) == "npc_dota_ringmaster_unicycle" and not Entity.IsDormant(npc) then
				rides[#rides + 1] = Entity.GetAbsOrigin(npc)
			end
		end
		for k, tf in ipairs(D.TRANSFORMS) do
			for _, o in ipairs(rides) do
				for _, sl in ipairs(D.STARTS) do
					local x, y = tf(sl[1], sl[2])
					local got = try(o.x - x, o.y - y, "unicycles", k)
					if got then return got end
				end
			end
			for _, sl in ipairs(D.STARTS) do
				local x, y = tf(sl[1], sl[2])
				local got = try(pos.x - x, pos.y - y, "own slot", k)
				if got then return got end
			end
		end
		for _, step in ipairs({2048, 1024, 512, 256}) do
			local x0, y0 = math.floor((pos.x - 2048) / step) * step, math.floor((pos.y - 2048) / step) * step
			for ox = x0, x0 + 4096 + step, step do
				for oy = y0, y0 + 4096 + step, step do
					for k in ipairs(D.TRANSFORMS) do
						local got = try(ox, oy, "grid " .. step, k)
						if got then return got end
					end
				end
			end
		end
		-- (what was there, for the log: where the unicycles stood)
		local where = {}
		for _, o in ipairs(rides) do where[#where + 1] = string.format("%.0f,%.0f", o.x, o.y) end
		D.missed = table.concat(where, " ")
		return nil
	end

	-- The lap as a closed line of points 80 apart: corners cut twice (Chaikin), then resampled.
	function D.build(ox, oy, tf)
		local pts = {}
		for i, p in ipairs(D.TRACK) do
			local x, y = tf(p[1], p[2])
			pts[i] = {ox + x, oy + y}
		end
		for _ = 1, 2 do
			local out, n = {}, #pts
			for i = 1, n do
				local a, b = pts[i], pts[i % n + 1]
				out[#out + 1] = {a[1] * 0.75 + b[1] * 0.25, a[2] * 0.75 + b[2] * 0.25}
				out[#out + 1] = {a[1] * 0.25 + b[1] * 0.75, a[2] * 0.25 + b[2] * 0.75}
			end
			pts = out
		end
		local px, py, n = {}, {}, #pts
		local carry = 0
		for i = 1, n do
			local a, b = pts[i], pts[i % n + 1]
			local dx, dy = b[1] - a[1], b[2] - a[2]
			local len = math.sqrt(dx * dx + dy * dy)
			local at = carry
			while at < len do
				px[#px + 1], py[#py + 1] = a[1] + dx * at / len, a[2] + dy * at / len
				at = at + 80
			end
			carry = at - len
		end
		local m = #px
		local tx, ty = {}, {}
		for i = 1, m do
			local j, k = i % m + 1, (i - 2) % m + 1
			local dx, dy = px[j] - px[k], py[j] - py[k]
			local len = math.max(1, math.sqrt(dx * dx + dy * dy))
			tx[i], ty[i] = dx / len, dy / len
		end
		return {px = px, py = py, tx = tx, ty = ty, n = m, step = 80, ox = ox, oy = oy}
	end

	function D.sight(x1, y1, x2, y2)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)
		local steps = math.max(1, math.ceil(len / 48))
		for k = 1, steps do
			if D.blocked(x1 + dx * k / steps, y1 + dy * k / steps) then return false end
		end
		return true
	end

	-- Nearest point of the lap. Near the last one when there is a last one (legs of the lap run side
	-- by side behind fences); anywhere, but in plain sight, when there is not or we were thrown far.
	function D.locate(lap, x, y, from)
		local n, px, py = lap.n, lap.px, lap.py
		local best, best_d
		if from then
			for k = -4, 26 do
				local i = (from + k - 1) % n + 1
				local d = (px[i] - x) ^ 2 + (py[i] - y) ^ 2
				if not best_d or d < best_d then best, best_d = i, d end
			end
			if best_d < 650 * 650 then return best, math.sqrt(best_d) end
		end
		best, best_d = nil, nil
		for i = 1, n do
			local d = (px[i] - x) ^ 2 + (py[i] - y) ^ 2
			if (not best_d or d < best_d) and (d < 200 * 200 or D.sight(x, y, px[i], py[i])) then best, best_d = i, d end
		end
		if not best then
			for i = 1, n do
				local d = (px[i] - x) ^ 2 + (py[i] - y) ^ 2
				if not best_d or d < best_d then best, best_d = i, d end
			end
		end
		return best, math.sqrt(best_d or 0)
	end

	-- a body of the unicycle's size at (x, y) heading (cx, sy) touches something solid
	function D.hits(x, y, cx, sy)
		local h = D.HULL
		return D.blocked(x + cx * h, y + sy * h) or D.blocked(x - sy * h, y + cx * h) or D.blocked(x + sy * h, y - cx * h)
			or D.blocked(x, y)
	end

	-- the lap `look` points ahead of `idx`, `side` to the left of it (less where a fence is in the way)
	function D.lane_point(lap, idx, look, side)
		local j = (idx + look - 1) % lap.n + 1
		local bx, by, nx, ny = lap.px[j], lap.py[j], -lap.ty[j], lap.tx[j]
		while side ~= 0 and D.blocked(bx + nx * side, by + ny * side) do
			side = math.abs(side) <= 50 and 0 or side * 0.5
		end
		return bx + nx * side, by + ny * side
	end

	-- One imagined ride of two seconds along a lane: turn toward the lane's point ahead as fast as the
	-- wheel turns, keep rolling. Scored by how far round the lap it gets, less what it runs into.
	function D.rollout(lap, x, y, th, v, ax, ay, from, opts)
		local dt, steps = 0.1, 20
		local n, px, py = lap.n, lap.px, lap.py
		local idx = from
		local crash, slips, gain, slip_cost = nil, 0, 0, 0
		local took = opts.took
		local vmax = opts.boost and D.MAX_SPEED * 1.15 or D.MAX_SPEED
		if opts.boost then v = math.max(v, D.MAX_SPEED) end
		for k = 1, steps do
			local turn = wrap(math.atan(ay - y, ax - x) - th)
			local lim = D.TURN * dt
			if turn > lim then turn = lim elseif turn < -lim then turn = -lim end
			th = th + turn
			if opts.brake and k <= 5 then
				v = math.max(120, v - D.BRAKE * dt)
			else
				v = math.min(vmax, v + D.ACCEL * dt)
			end
			local cx, sy = math.cos(th), math.sin(th)
			x, y = x + cx * v * dt, y + sy * v * dt
			if D.hits(x, y, cx, sy) then crash = k break end
			for _, hz in ipairs(opts.hazards) do
				if not hz.hit and (hz.x - x) ^ 2 + (hz.y - y) ^ 2 < hz.r * hz.r then
					hz.hit = true
					took[#took + 1] = hz
					slips = slips + 1
					-- one far off can still be steered round on the next look; one at the wheel cannot
					slip_cost = slip_cost + 2600 * (1 - 0.35 * k / steps)
				end
			end
			for _, rw in ipairs(opts.rewards) do
				if not rw.hit and (rw.x - x) ^ 2 + (rw.y - y) ^ 2 < 60 * 60 then
					rw.hit = true
					took[#took + 1] = rw
					gain = gain + rw.val
				end
			end
			-- the lap point abreast of us, never backwards
			for _ = 1, 4 do
				local j = idx % n + 1
				if (px[j] - x) ^ 2 + (py[j] - y) ^ 2 <= (px[idx] - x) ^ 2 + (py[idx] - y) ^ 2 then idx = j else break end
			end
			if k % 2 == 0 then ax, ay = D.lane_point(lap, idx, opts.look, opts.side) end
		end
		for i = #took, 1, -1 do
			took[i].hit = nil
			took[i] = nil
		end
		local ahead = (idx - from) % n
		if ahead > n / 2 then ahead = ahead - n end
		-- how the ride ends: pointed along the lap and near its middle is worth a little
		local along = math.cos(th) * lap.tx[idx] + math.sin(th) * lap.ty[idx]
		local off = math.sqrt((px[idx] - x) ^ 2 + (py[idx] - y) ^ 2)
		-- A stun costs the standstill and the speed after it (175 a second back up to 750): about a fifth
		-- of a lap, 2600 along it. A coin is a twentieth of a lap's 200 gold; counted a little under that.
		local score = ahead * lap.step + along * 120 - off * 0.25 + gain - slip_cost
		if crash then score = score - 2600 - 1400 * (1 - crash / steps) end
		return score, crash, slips
	end

	-- What to do this instant. hazards / rewards: lists of {x, y, r} / {x, y, val}.
	-- Returns the point to click, and "brake" or "boost" when one of the two is worth pressing.
	function D.decide(lap, x, y, th, v, hazards, rewards, can_brake, can_boost)
		local n, px, py, tx, ty = lap.n, lap.px, lap.py, lap.tx, lap.ty
		local idx = D.locate(lap, x, y, uni.idx)
		uni.idx = idx
		local opts = {hazards = hazards, rewards = rewards, took = {}}
		local bx, by, best_sc, best_crash, best_look, best_side, best_slips
		local function sweep(brake)
			opts.brake = brake
			for _, look in ipairs({4, 6, 9}) do
				local j = (idx + look - 1) % n + 1
				for _, sd in ipairs({0, -80, 80, -160, 160, -240, 240}) do
					local ax, ay = px[j] - ty[j] * sd, py[j] + tx[j] * sd
					if not D.blocked(ax, ay) and D.sight(x, y, ax, ay) then
						opts.look, opts.side = look, sd
						local sc, crash, slips = D.rollout(lap, x, y, th, v, ax, ay, idx, opts)
						-- the lane taken last time is worth staying in: hopping between two as good as
						-- each other is how to end up in neither, on the banana between them
						sc = sc - math.abs(sd) * 0.1
						if uni.lane and math.abs(sd - uni.lane) < 1 then sc = sc + 260 end
						if not best_sc or sc > best_sc then
							bx, by, best_sc, best_crash, best_look, best_side, best_slips = ax, ay, sc, crash, look, sd, slips
						end
					end
				end
			end
		end
		sweep(false)
		if not best_sc then
			-- nothing of the lap in sight (thrown into a corner): the freest way out, the lap's side first
			local j = (idx + 3 - 1) % n + 1
			local ex, ey, ec = px[j], py[j], -1
			for k = 0, 15 do
				local a = k * math.pi / 8
				local ux, uy = math.cos(a), math.sin(a)
				local clear = 0
				for d = 60, 420, 60 do
					if D.blocked(x + ux * d, y + uy * d) then break end
					clear = d
				end
				local toward = ((px[j] - x) * ux + (py[j] - y) * uy) / math.max(1, math.sqrt((px[j] - x) ^ 2 + (py[j] - y) ^ 2))
				local c = clear + toward * 150
				if c > ec then ex, ey, ec = x + ux * math.max(120, clear - 60), y + uy * math.max(120, clear - 60), c end
			end
			uni.lane = nil
			return ex, ey, nil
		end
		local press
		-- The brake is for walls only: every way on ends in one, and we are fast enough to have speed
		-- to spare (it takes off 500, the wheel gives back 175 a second). Not for bananas: slowing
		-- only puts the banana past the end of what we look at.
		if best_crash and can_brake and v > 560 then
			local fx, fy, f_sc, f_look, f_side = bx, by, best_sc, best_look, best_side
			best_sc = nil
			sweep(true)
			if best_sc and not best_crash then
				press = "brake"
			else
				bx, by, best_sc, best_crash, best_look, best_side = fx, fy, f_sc, true, f_look, f_side
			end
		end
		uni.lane = best_side
		if not press and can_boost and not best_crash and best_slips == 0 then
			opts.brake, opts.boost, opts.look, opts.side = false, true, best_look, best_side
			local _, crash, slips = D.rollout(lap, x, y, th, v, bx, by, idx, opts)
			if not crash and slips == 0 then press = "boost" end
		end
		return bx, by, press
	end

	-- What lies on the track near us, as the look ahead wants it. Pickups are the drop particle of the
	-- Rolling Globe (rolling_globe_drop.vpcf: seen in the fifth test), which the particle code already
	-- follows. Bananas made no particle of their own in that test and thinkers carry no modifier, so a
	-- thinker with a banana for a model is one, and so is a thinker without a pickup on it once the
	-- pickups are plainly being seen [unclear: not confirmed in game; the field is logged once a race].
	function D.field(hero, pos, t)
		local rewards, hazards = side.scan_pickups_and_hazards(hero, pos, 1900)
		local rw, hz = {}, {}
		for _, r in ipairs(rewards) do
			local v = r.val or 0
			rw[#rw + 1] = {x = r.pos.x, y = r.pos.y, val = v >= 160 and 2500 or (v >= 120 and 900 or 500)}
		end
		for _, h in ipairs(hazards) do
			hz[#hz + 1] = {x = h.pos.x, y = h.pos.y, r = math.max(150, math.min(220, h.r or 150))}
		end
		local bare, thinkers, models = {}, 0, nil
		for _, npc in ipairs(NPCs.GetAll()) do
			if NPC.GetUnitName(npc) == "npc_dota_thinker" and not Entity.IsDormant(npc) then
				local o = Entity.GetAbsOrigin(npc)
				if (o.x - pos.x) ^ 2 + (o.y - pos.y) ^ 2 < 1900 * 1900 then
					thinkers = thinkers + 1
					local model = side.sready and side.sready.prop_model(npc) or nil
					if model and not models then models = model end
					if model and (model:find("banana", 1, true) or model:find("peel", 1, true)) then
						hz[#hz + 1] = {x = o.x, y = o.y, r = 150}
					else
						local on_pickup = false
						for _, r in ipairs(rw) do
							if (r.x - o.x) ^ 2 + (r.y - o.y) ^ 2 < 75 * 75 then on_pickup = true break end
						end
						if not on_pickup then
							if model and side.reward_value(model) > 0 then
								rw[#rw + 1] = {x = o.x, y = o.y, val = 500}
							else
								bare[#bare + 1] = o
							end
						end
					end
				end
			end
		end
		-- (once: by the third lap the coins near us are gone, and the bananas left were let be again)
		if #rewards >= 6 then uni.sees_pickups = true end
		local as_bananas = uni.sees_pickups == true and #bare <= 20
		if as_bananas then
			for _, o in ipairs(bare) do hz[#hz + 1] = {x = o.x, y = o.y, r = 150} end
		end
		if ui.debug:Get() and not uni.field_logged and thinkers >= 8 then
			uni.field_logged = true
			log("unicycle field: thinkers", thinkers, "pickups seen", #rewards, "thinkers without one", #bare,
				as_bananas and "(taken for bananas)" or "(left alone)", "model", models or "?")
		end
		return hz, rw
	end

	-- One tick of the ride. false when the map is not the one we know: the caller steers by sight.
	function D.ride(hero, pos, t, boost, brake)
		uni.z = pos.z
		if uni.lap == nil then
			local got = D.find(hero, pos)
			if got then
				uni.lap = D.build(got.ox, got.oy, got.tf)
				uni.idx, uni.lane, uni.covered, uni.lap_no, uni.lap_t = nil, nil, 0, 0, t
				log("unicycle track at", string.format("%d,%d", got.ox, got.oy), "by", got.how, "turn", got.turn,
					"walls", got.walls, "points", uni.lap.n)
			else
				uni.lap = false
				log("unicycle: this is not the track we know, steering by sight; unicycles at", D.missed or "?",
					"hero at", string.format("%.0f,%.0f", pos.x, pos.y))
			end
		end
		local lap = uni.lap
		if not lap then return false end
		-- (a look ahead is sixty rides of twenty steps: eight times a second, not every frame)
		if t < (uni.think_at or 0) then
			set_task("sideshow", "unicycle: lap")
			return true
		end
		uni.think_at = t + 0.12
		-- Speed and heading as they are this instant. The heading is the rider's own facing as long as
		-- that agrees with the way we actually move (it is ahead of the last stretch by half a turn's
		-- worth, which the stretch cannot know); where the two disagree, the facing is not the wheel's
		-- [unclear: not checked in game] and the last stretch is all there is.
		local fwd = Entity.GetRotation(hero):GetForward()
		local th = math.atan(fwd.y, fwd.x)
		local v = 0
		local prev = uni.ride_prev
		if prev and t > prev.t and t - prev.t < 0.6 then
			local dx, dy = pos.x - prev.x, pos.y - prev.y
			v = math.sqrt(dx * dx + dy * dy) / (t - prev.t)
			if v > 150 and v < 1400 then
				local moved = math.atan(dy, dx)
				local apart = math.abs(wrap(moved - th))
				if apart > math.rad(35) then
					th = moved
					uni.facing_off = (uni.facing_off or 0) + 1
				end
			end
			if v > (uni.top_speed or 0) and v < 1400 then uni.top_speed = v end
		end
		if not prev or t - prev.t >= 0.12 then uni.ride_prev = {x = pos.x, y = pos.y, t = t} end
		v = math.min(v, D.MAX_SPEED * 1.4)
		local stunned = NPC.IsStunned(hero)
		if stunned and not uni.was_stunned then
			uni.stuns = (uni.stuns or 0) + 1
			log("unicycle: stunned at", string.format("%.0f,%.0f", pos.x - lap.ox, pos.y - lap.oy), "speed", string.format("%.0f", uni.speed or 0))
		end
		uni.was_stunned = stunned
		local hazards, rewards = D.field(hero, pos, t)
		local mana = NPC.GetMana(hero)
		local moving = v > 40 or (uni.speed or 0) > 40
		local from = uni.idx
		local ax, ay, press = D.decide(lap, pos.x, pos.y, th, v, hazards, rewards,
			brake ~= nil and Ability.IsCastable(brake, mana),
			-- not while still waiting for the start: its five seconds would be gone when the race begins
			boost ~= nil and moving and Ability.IsCastable(boost, mana))
		if from and uni.idx then
			local d = (uni.idx - from) % lap.n
			if d > lap.n / 2 then d = d - lap.n end
			uni.covered = (uni.covered or 0) + d
			if uni.covered >= ((uni.lap_no or 0) + 1) * lap.n then
				uni.lap_no = (uni.lap_no or 0) + 1
				log("unicycle lap", uni.lap_no, "in", string.format("%.1f", t - (uni.lap_t or t)), "s, stuns", uni.stuns or 0,
					"top speed", string.format("%.0f", uni.top_speed or 0), "facing off", uni.facing_off or 0)
				uni.lap_t = t
			end
		end
		-- (marked as ours: a cast comes back through the order callback without its identifier, and
		-- the script would take it for somebody else's order and stand aside)
		if press == "brake" and brake then
			fight.mark(brake)
			Ability.CastNoTarget(brake, false, ext.enabled(), true, TAG)
		elseif press == "boost" and boost then
			fight.mark(boost)
			Ability.CastNoTarget(boost, false, ext.enabled(), true, TAG)
		end
		set_task("sideshow", "unicycle: lap")
		move_to(Vector(ax, ay, pos.z), false)
		return true
	end
end

-- Unicycle Derby: mount a free unicycle, then ride the lap (side.derby above). What follows the call
-- to it is the driver from before, which knows nothing of the track and steers by what it sees; it is
-- left for a track that is not the one we know.
local function unicycle(hero)
	local t = now()
	local pos = Entity.GetAbsOrigin(hero)
	local boost = shared.hero_spell(hero, "unicycle_race_speed_boost")
		or side.find_ability_matching(hero, {"speed_boost", "boost", "nitro", "turbo", "accel", "sprint"})
	local brake = shared.hero_spell(hero, "unicycle_race_slow_down")
		or side.find_ability_matching(hero, {"slow_down", "brake", "reverse", "stop"})
	local jump_ab = side.find_ability_matching(hero, {"unicycle_jump", "race_jump", "bike_jump", "hop", "leap"})
	local hmods = side.all_mods_str(hero)
	local riding = (boost ~= nil) or (brake ~= nil)
		or hmods:find("unicycle", 1, true) ~= nil
		or hmods:find("motorcycle", 1, true) ~= nil
		or hmods:find("bike", 1, true) ~= nil
		or hmods:find("riding", 1, true) ~= nil
		or hmods:find("derby", 1, true) ~= nil

	if not riding then
		-- Not mounted yet: find the nearest FREE unicycle / bike / vehicle (skip occupied ones!)
		uni.loop, uni.stuck_since, uni.stuck_dir = nil, nil, nil
		uni.loop_from_coins, uni.loop_is_ring, uni.ring_built_t = nil, nil, nil
		uni.bbox, uni.coins_seeded, uni.bad_spots, uni.last_stun_t = nil, nil, nil, nil
		local peers = plates.ally_info(hero)
		uni.bad_rides = uni.bad_rides or {}
		local ride = nearest_npc(hero, function(name, n)
			local nid = Entity.GetIndex(n)
			if uni.bad_rides[nid] and t < uni.bad_rides[nid] then return false end
			local ln = (name or ""):lower()
			local is_veh = ln == "npc_dota_ringmaster_unicycle"
				or ln:find("unicycle", 1, true) ~= nil
				or ln:find("motorcycle", 1, true) ~= nil
				or ln:find("motorbike", 1, true) ~= nil
				or (ln:find("bike", 1, true) ~= nil and not ln:find("spike", 1, true))
				or ln:find("vehicle", 1, true) ~= nil
			if not is_veh then return false end
			local ro = Entity.GetAbsOrigin(n)
			for _, pe in ipairs(peers) do
				if (pe.pos - ro):Length2D() < 85 then return false end
			end
			return true
		end, 6000)
		if ride then
			set_task("sideshow", "unicycle: getting on")
			local rid = Entity.GetIndex(ride)
			local ro = Entity.GetAbsOrigin(ride)
			local dr = (ro - pos):Length2D()
			if dr > 190 then
				uni.mount_id, uni.mount_since = rid, nil
				walk_to(ro)
			else
				if uni.mount_id ~= rid or not uni.mount_since then
					uni.mount_id, uni.mount_since = rid, t
				elseif t - uni.mount_since > 4.5 then
					uni.bad_rides[rid] = t + 10.0
					uni.mount_id, uni.mount_since = nil, nil
					log("unicycle: skipping unresponsive ride", rid)
					return true
				end
				if t >= (uni.mount_flip or 0) then
					uni.mount_flip = t + 0.65
					talk_to(ride)
				else
					move_to(ro, false)
				end
			end
			return true
		end
		return false
	end

	-- Speed & stuck tracking
	if uni.last_pos and t > uni.last_t then
		local dt = t - uni.last_t
		if dt > 0.01 and dt < 1.0 then
			uni.speed = 0.65 * uni.speed + 0.35 * (pos - uni.last_pos):Length2D() / dt
		end
	end
	uni.last_pos, uni.last_t = pos, t
	if side.derby.ride(hero, pos, t, boost, brake) then return true end
	if not uni.anchor_pos or (pos - uni.anchor_pos):Length2D() > 75 then
		uni.anchor_pos, uni.stuck_since = pos, nil
	else
		uni.stuck_since = uni.stuck_since or t
	end

	local forward = Entity.GetRotation(hero):GetForward()
	local fx0, fy0 = forward.x, forward.y
	local fl0 = math.max(0.001, math.sqrt(fx0 * fx0 + fy0 * fy0))
	fx0, fy0 = fx0 / fl0, fy0 / fl0

	local rewards, hazards = side.scan_pickups_and_hazards(hero, pos, 1800)
	-- Scan npc_dota_thinker hazards (bananas / peels / traps / obstacles on the unicycle track)
	-- and filter out any reward that happens to overlap or match a banana/hazard string!
	local extra_haz = {}
	for _, npc in ipairs(NPCs.GetAll()) do
		if npc ~= hero and not NPC.IsHero(npc) and not Entity.IsDormant(npc) then
			local un = (NPC.GetUnitName(npc) or ""):lower()
			if un == "npc_dota_thinker" or un:find("banana", 1, true) or un:find("peel", 1, true)
				or un:find("obstacle", 1, true) or un:find("hazard", 1, true) or un:find("cone", 1, true)
				or un:find("barrel", 1, true) or un:find("trap", 1, true) or un:find("bumper", 1, true) then
				local o = Entity.GetAbsOrigin(npc)
				if o and (o - pos):Length2D() <= 1700 and math.abs((o.z or pos.z) - pos.z) <= 320 then
					local ms = side.all_mods_str(npc)
					local mdl = ""
					if optional.modelName then
						local ok_m, m_res = pcall(optional.modelName, npc)
						if ok_m and type(m_res) == "string" then mdl = m_res:lower() end
					end
					local desc = un .. " " .. ms .. " " .. mdl
					local is_coin = desc:find("coin", 1, true) ~= nil or desc:find("checkpoint", 1, true) ~= nil
						or desc:find("finish", 1, true) ~= nil or desc:find("boost", 1, true) ~= nil
						or desc:find("speed_pad", 1, true) ~= nil or desc:find("lap", 1, true) ~= nil
						or desc:find("arrow", 1, true) ~= nil
					if not is_coin and (side.is_hazard_str(desc) or desc:find("slow", 1, true)
						or desc:find("knock", 1, true) or desc:find("spin", 1, true) or desc:find("crash", 1, true)) then
						extra_haz[#extra_haz + 1] = {pos = o, vx = 0, vy = 0, r = 155, tag = "uni_haz"}
					end
				end
			end
		end
	end
	for _, hz in ipairs(extra_haz) do hazards[#hazards + 1] = hz end

	-- Remember spots where we got stunned/slipped on an unnamed banana/trap (avoid for 20s)
	uni.bad_spots = uni.bad_spots or {}
	local is_stunned = NPC.IsStunned(hero)
	if not is_stunned then
		local own_mods = side.all_mods_str(hero)
		is_stunned = own_mods:find("banana", 1, true) ~= nil or own_mods:find("slip", 1, true) ~= nil
			or own_mods:find("spin_out", 1, true) ~= nil
	end
	if is_stunned and (not uni.last_stun_t or t - uni.last_stun_t > 1.5) then
		uni.last_stun_t = t
		uni.bad_spots[#uni.bad_spots + 1] = {pos = Vector(pos.x, pos.y, pos.z), until_t = t + 20.0}
	end
	local kept_bs = {}
	for _, bs in ipairs(uni.bad_spots) do
		if t < bs.until_t then
			kept_bs[#kept_bs + 1] = bs
			hazards[#hazards + 1] = {pos = bs.pos, vx = 0, vy = 0, r = 160, tag = "stun_mem"}
		end
	end
	uni.bad_spots = kept_bs

	-- Remove any reward near a known banana/hazard so we NEVER steer into a banana for a 10g coin!
	local safe_rewards = {}
	for _, rw in ipairs(rewards) do
		local ok_r = not side.is_hazard_str(rw.tag or "")
		if ok_r then
			for _, hz in ipairs(hazards) do
				if (rw.pos - hz.pos):Length2D() < (hz.r or 150) + 45 then ok_r = false break end
			end
		end
		if ok_r then safe_rewards[#safe_rewards + 1] = rw end
	end
	rewards = safe_rewards

	-- Track bounding box of arena (all heroes + initial coins) so we ALWAYS know track center for CW laps!
	local peers = plates.ally_info(hero)
	local bb = uni.bbox or {minx = pos.x, maxx = pos.x, miny = pos.y, maxy = pos.y, samples = 0}
	local function bb_add(pt)
		if pt.x < bb.minx then bb.minx = pt.x end
		if pt.x > bb.maxx then bb.maxx = pt.x end
		if pt.y < bb.miny then bb.miny = pt.y end
		if pt.y > bb.maxy then bb.maxy = pt.y end
		bb.samples = bb.samples + 1
	end
	bb_add(pos)
	for _, pe in ipairs(peers) do bb_add(pe.pos) end
	if not uni.coins_seeded then
		local all_coins = field_things(function(m) return m:find("coin", 1, true) ~= nil and not side.is_hazard_str(m) end)
		if #all_coins >= 8 then
			for _, cp in ipairs(all_coins) do bb_add(cp) end
			uni.coins_seeded = true
		elseif #rewards >= 6 then
			for _, rw in ipairs(rewards) do bb_add(rw.pos) end
		end
	end
	uni.bbox = bb
	local span_x, span_y = bb.maxx - bb.minx, bb.maxy - bb.miny

	-- Build & KEEP a persistent CLOCKWISE lap loop (One Lap = 200g; coins do NOT respawn and are only 10g!)
	if not uni.loop or (uni.loop_is_ring and not uni.loop_from_coins and span_x > 1100 and span_y > 1100 and (t - (uni.ring_built_t or 0)) > 6.0) then
		local coin_loop = build_loop(pos, forward)
		if coin_loop then
			uni.loop, uni.idx, uni.loop_from_coins, uni.loop_is_ring = coin_loop, 1, true, false
			log("unicycle CW coin loop", #uni.loop, "points")
		elseif not uni.loop_from_coins and math.max(span_x, span_y) >= 850 then
			local cx, cy = (bb.minx + bb.maxx) * 0.5, (bb.miny + bb.maxy) * 0.5
			local ref_r = math.max(span_x, span_y) * 0.44
			uni.loop = build_cw_ring(cx, cy, pos.z, ref_r)
			uni.idx, uni.loop_is_ring, uni.ring_built_t = 1, true, t
			log("unicycle CW ring", #uni.loop, string.format("center=%.0f,%.0f r=%.0f", cx, cy, ref_r))
		elseif not uni.loop then
			-- Early start before peers spread out: estimate CW center to our RIGHT (since CW = right-hand inside curve!)
			local est_r = 1050
			local rx, ry = fy0, -fx0
			local cx, cy = pos.x + rx * est_r, pos.y + ry * est_r
			-- Verify traversability on right vs left; if we spawned at bottom-right heading left (-X), center is +Y (right of -X is +Y!)
			local test_r = side.ray_clear_dist(pos, rx, ry, 700, 70)
			local test_l = side.ray_clear_dist(pos, -rx, -ry, 700, 70)
			if test_r < 220 and test_l > 420 then
				cx, cy = pos.x - rx * est_r, pos.y - ry * est_r
			end
			uni.loop = build_cw_ring(cx, cy, pos.z, est_r)
			uni.idx, uni.loop_is_ring, uni.ring_built_t = 1, true, t
		end
	end

	-- Determine base desired direction: ALWAYS prioritize forward CLOCKWISE lap completion (One Lap = 200g)!
	-- Never turn backward or stall in one corner chasing leftover 10g coins!
	local goal_pt, far_pt = nil, nil
	local loop = uni.loop
	if loop and #loop >= 6 then
		local n = #loop
		local best, best_d = uni.idx, (loop[uni.idx] - pos):Length2D()
		-- Advance strictly forward along the CW loop (check 1..8 nodes ahead)
		for k = 1, math.min(n, 8) do
			local i = (uni.idx + k - 1) % n + 1
			local d = (loop[i] - pos):Length2D()
			if d < best_d then best, best_d = i, d end
		end
		if best_d > 780 then
			for i = 1, n do
				local d = (loop[i] - pos):Length2D()
				if d < best_d then best, best_d = i, d end
			end
		end
		uni.idx = best
		local function ahead(dist)
			local i, acc, prev = uni.idx, 0, pos
			for _ = 1, n do
				local nxt = loop[i % n + 1]
				acc = acc + (nxt - prev):Length2D()
				prev, i = nxt, i % n + 1
				if acc >= dist then return nxt end
			end
			return prev
		end
		goal_pt = ahead(340 + uni.speed * 0.36)
		far_pt = ahead(680)
	end

	-- Pure CW tangent helper around arena center (in Dota 2 +X right/+Y up, CW tangent is (+sin(th), -cos(th)))
	local cw_tx, cw_ty = fx0, fy0
	if math.max(span_x, span_y) >= 700 then
		local cx, cy = (bb.minx + bb.maxx) * 0.5, (bb.miny + bb.maxy) * 0.5
		local ox, oy = pos.x - cx, pos.y - cy
		local ol = math.sqrt(ox * ox + oy * oy)
		if ol > 120 then
			cw_tx, cw_ty = oy / ol, -ox / ol
		end
	end

	-- If no loop yet, steer along CW tangent (or follow a faster teammate moving clockwise)
	if not goal_pt then
		local best_p, best_pd = nil, 2400
		for _, pe in ipairs(peers) do
			local d = (pe.pos - pos):Length2D()
			if d > 180 and d < best_pd and NPC.IsRunning(pe.unit) then
				local dx, dy = (pe.pos.x - pos.x) / d, (pe.pos.y - pos.y) / d
				if dx * cw_tx + dy * cw_ty > 0.25 then
					best_p, best_pd = pe.pos, d
				end
			end
		end
		goal_pt = best_p or Vector(pos.x + cw_tx * 450, pos.y + cw_ty * 450, pos.z)
	end

	-- Unstuck maneuver if wedged against a wall/obstacle for >= 0.75s (while race is active, not stunned/waiting at start line)
	local base_ang = goal_pt and math.atan(goal_pt.y - pos.y, goal_pt.x - pos.x) or math.atan(cw_ty, cw_tx)
	local is_ready_now = side.sready and side.sready.has_ready_mod(hero)
	if uni.stuck_since and t - uni.stuck_since > 0.75 and not is_ready_now and not is_stunned then
		local best_a, best_c = base_ang, -1e9
		for k = 0, 15 do
			local a = k * math.pi / 8
			local ux, uy = math.cos(a), math.sin(a)
			local clr = side.ray_clear_dist(pos, ux, uy, 520, 60)
			-- Prefer escaping in the CLOCKWISE lap direction while avoiding bananas!
			clr = clr + (ux * cw_tx + uy * cw_ty) * 200
			if goal_pt then
				local gx, gy = goal_pt.x - pos.x, goal_pt.y - pos.y
				local gl = math.max(1, math.sqrt(gx * gx + gy * gy))
				clr = clr + ((ux * gx + uy * gy) / gl) * 160
			end
			for _, hz in ipairs(hazards) do
				local rx, ry = hz.pos.x - pos.x, hz.pos.y - pos.y
				local proj = rx * ux + ry * uy
				if proj > 0 and proj < 380 then
					local perp = fight.dist(pos.x + ux * proj, pos.y + uy * proj, hz.pos.x, hz.pos.y)
					if perp < (hz.r or 150) + 50 then clr = clr - 900 end
				end
			end
			if clr > best_c then best_a, best_c = a, clr end
		end
		local esc = Vector(pos.x + math.cos(best_a) * 340, pos.y + math.sin(best_a) * 340, pos.z)
		set_task("sideshow", "unicycle (unstuck)")
		move_to(esc, false)
		return true
	end

	-- 15-ray steering fan [-91° .. +91°] around CW lap heading: aggressively dodges bananas & mini-obstacles!
	local look = math.max(260, math.min(540, 240 + uni.speed * 0.40))
	local best_pt, best_sc, danger_ahead = nil, -1e9, false
	for step_i = -7, 7 do
		local off = math.rad(step_i * 13)
		local ang = base_ang + off
		local ux, uy = math.cos(ang), math.sin(ang)
		local clr = side.ray_clear_dist(pos, ux, uy, look + 160, 55)
		local sc = -math.abs(step_i) * 16
		if clr < look then sc = sc - (look - clr) * 3.0 end
		-- Strong preference for keeping CLOCKWISE track flow & forward momentum
		local fdot = ux * fx0 + uy * fy0
		local cwdot = ux * cw_tx + uy * cw_ty
		sc = sc + fdot * 24 + cwdot * 52
		-- Strong banana / obstacle / moving-hazard repulsion along the entire ray segment
		local hit_pen = 0
		for _, hz in ipairs(hazards) do
			local hx = hz.pos.x + (hz.vx or 0) * 0.30
			local hy = hz.pos.y + (hz.vy or 0) * 0.30
			local rx, ry = hx - pos.x, hy - pos.y
			local proj = rx * ux + ry * uy
			if proj > -35 and proj < look + 220 then
				local clamped = math.max(0, math.min(look + 80, proj))
				local perp = fight.dist(pos.x + ux * clamped, pos.y + uy * clamped, hx, hy)
				local safe_r = (hz.r or 150) + 56
				if perp < safe_r then
					local weight = (safe_r - perp) / safe_r
					local close_m = proj < 290 and 2.1 or 1.15
					hit_pen = hit_pen + 1650 * weight * close_m
					if math.abs(step_i) <= 1 and proj > 0 and proj < 260 and perp < safe_r * 0.78 then
						danger_ahead = true
					end
				end
			end
		end
		sc = sc - hit_pen
		-- Tiny opportunistic nudge for coins ONLY strictly ahead (|step_i|<=2) AND completely banana-free!
		-- Never detour off the CW lap line for 10g coins when One Lap = 200g!
		if hit_pen == 0 and math.abs(step_i) <= 2 then
			for _, rw in ipairs(rewards) do
				local rx, ry = rw.pos.x - pos.x, rw.pos.y - pos.y
				local proj = rx * ux + ry * uy
				if proj > 40 and proj < look + 120 then
					local perp = fight.dist(pos.x + ux * proj, pos.y + uy * proj, rw.pos.x, rw.pos.y)
					if perp < 85 then
						-- Big bonus only for boost pads / tomes / lives; tiny nudge for 10g coins
						local is_big = (rw.val or 0) >= 80 or (rw.tag and rw.tag:find("boost", 1, true) ~= nil)
						sc = sc + (is_big and 65 or 11) * (1.0 - perp / 90)
					end
				end
			end
		end
		if sc > best_sc then
			best_sc = sc
			local dist_click = math.max(160, math.min(look, clr - 30))
			best_pt = Vector(pos.x + ux * dist_click, pos.y + uy * dist_click, pos.z)
		end
	end

	local target = best_pt or goal_pt or Vector(pos.x + cw_tx * 340, pos.y + cw_ty * 340, pos.z)
	-- Use jump to hop over unavoidable banana/obstacle right ahead; brake on sharp turns/crowded hazards; boost on clear CW straights
	if danger_ahead and jump_ab and Ability.IsCastable(jump_ab, NPC.GetMana(hero)) then
		Ability.CastNoTarget(jump_ab, false, ext.enabled(), true, TAG)
	else
		local ref = far_pt or target
		local rfx, rfy = ref.x - pos.x, ref.y - pos.y
		local rflen = math.max(1, math.sqrt(rfx * rfx + rfy * rfy))
		local turn = math.acos(math.max(-1, math.min(1, (rfx * fx0 + rfy * fy0) / rflen)))
		if brake and (turn > math.rad(66) or danger_ahead) and uni.speed > 420 and Ability.IsCastable(brake, NPC.GetMana(hero)) then
			Ability.CastNoTarget(brake, false, ext.enabled(), true, TAG)
		elseif boost and not danger_ahead and turn < math.rad(24) and Ability.IsCastable(boost, NPC.GetMana(hero)) then
			local clr_fwd = side.ray_clear_dist(pos, fx0, fy0, 620, 80)
			if clr_fwd >= 500 then
				Ability.CastNoTarget(boost, false, ext.enabled(), true, TAG)
			end
		end
	end
	set_task("sideshow", "unicycle_cw")
	move_to(target, false)
	return true
end

-- Globetrotting / Rolling Globe ("на шарах с ветром"):
-- Heroes balance on rolling balls on a bounded SQUARE wooden platform, collecting falling rewards
-- (rolling_globe_drop.vpcf / pickups / gold bags / tomes / lives) while dodging hazards & wind gusts.
-- Uses rectangular platform bounds (so corner & edge rewards are collected!), real-time velocity +
-- wind drift PD lead compensation, live entity-attached particle positions, and ally de-confliction.
-- The ball's burst (dark_carnival_rolling_globe_mad_dash) toward (x, y): a point-target one is aimed
-- there; a no-target one goes the way the ball faces, so it waits until the ball faces there. It was
-- never pressed: the edge and bomb code only pressed anchors, brakes, shields and hops (first test).
-- Its data isn't in npc_abilities.json, so the kind is read off its flags; logged once with debug on.
function side.globe_dash(hero, ab, x, y)
	if not (ab and Ability.IsCastable(ab, NPC.GetMana(hero))) then return false end
	local flags = Ability.GetBehavior(ab, true) or 0
	if not side.dash_logged then
		side.dash_logged = true
		log("globe ability", Ability.GetName(ab), "flags", flags)
	end
	local pos = Entity.GetAbsOrigin(hero)
	if math.floor(flags / 16) % 2 == 1 then
		Ability.CastPosition(ab, Vector(x, y, pos.z), false, ext.enabled(), true, TAG)
		return true
	end
	local f = Entity.GetRotation(hero):GetForward()
	local dx, dy = x - pos.x, y - pos.y
	local d, fl = math.sqrt(dx * dx + dy * dy), math.sqrt(f.x * f.x + f.y * f.y)
	if d < 1 or fl < 0.01 or (dx * f.x + dy * f.y) / (d * fl) < 0.75 then return false end
	Ability.CastNoTarget(ab, false, ext.enabled(), true, TAG)
	return true
end

-- Where the Rolling Globe is played. The round is rolled on a platform, and whoever stands on it when the
-- round starts gets a ball; a start pad by the entry isn't it. In the second test (2026-12-09) the hero
-- stood "ready" on the airlock's star plate 2800 from the platform while the team walked over the bridge,
-- and had to be led there by hand. The platform is found by the round's own thinkers
-- (modifier_dark_carnival_rolling_globe_thinker, seen in that test's log) or by where the teammates have
-- gone. (A centre remembered from an earlier round is not used any more: the rooms are not where they were
-- in another match, and in the seventeenth test, 2026-12-09, the hero walked off to last match's platform,
-- away from the balls.)
---@return Vector|nil centre
---@return string|nil why
function side.globe_arena(hero, pos)
	local t = now()
	local c = side.globe_arena_cache
	if c and t < c.until_t then return c.pos, c.why end
	local found, why
	local sx, sy, n = 0, 0, 0
	for _, npc in ipairs(NPCs.GetAll()) do
		if NPC.GetUnitName(npc) == "npc_dota_thinker" and not Entity.IsDormant(npc) then
			local o = Entity.GetAbsOrigin(npc)
			if fight.dist(pos.x, pos.y, o.x, o.y) < 6500 and first_modifier(npc):find("rolling_globe", 1, true) then
				sx, sy, n = sx + o.x, sy + o.y, n + 1
			end
		end
	end
	if n >= 3 then found, why = Vector(sx / n, sy / n, pos.z), "thinkers" end
	if not found then
		-- two or more teammates well away from us: they have gone to it
		local cx, cy, m = 0, 0, 0
		for _, pe in ipairs(plates.ally_info(hero)) do
			if fight.dist(pos.x, pos.y, pe.pos.x, pe.pos.y) > 700 then
				cx, cy, m = cx + pe.pos.x, cy + pe.pos.y, m + 1
			end
		end
		if m >= 2 then found, why = Vector(cx / m, cy / m, pos.z), "team" end
	end
	side.globe_arena_cache = {pos = found, why = why, until_t = t + 0.5}
	return found, why
end

local function rolling_globe(hero)
	local t = now()
	local g = side.globe
	local enc = run.encounter or ""
	-- (a new round of the same sideshow in another room is a new start: keyed by when it began too)
	if g.enc ~= enc or g.enc_at ~= run.encounter_at then
		g.enc, g.enc_at, g.center, g.safe_r = enc, run.encounter_at, nil, 680
		g.min_x, g.max_x, g.min_y, g.max_y = 0, 0, 0, 0
		g.grid_ok, g.mounted_cal, g.mount_flip = true, false, 0
		g.prev_pos, g.prev_t = nil, 0
		g.vel_x, g.vel_y, g.wind_x, g.wind_y = 0, 0, 0, 0
		g.cmd_dx, g.cmd_dy, g.cmd_t, g.logged = 0, 0, 0, false
		g.arena, g.arena_from = nil, nil
	end

	local pos = Entity.GetAbsOrigin(hero)
	local hmods = side.all_mods_str(hero)
	local peers = plates.ally_info(hero)
	local rewards, hazards = side.scan_pickups_and_hazards(hero, pos, 2400)

	local has_mount_mod = hmods:find("globe", 1, true) ~= nil or hmods:find("rolling", 1, true) ~= nil
		or hmods:find("balloon", 1, true) ~= nil or hmods:find("ball", 1, true) ~= nil
		or hmods:find("balance", 1, true) ~= nil or hmods:find("ride", 1, true) ~= nil
		or hmods:find("mount", 1, true) ~= nil or hmods:find("vehicle", 1, true) ~= nil

	-- The round is over (the exit is open) and we are not on a globe: back to the brain, which walks the hero
	-- out, never back to a ball or a start button (from the v2.4.2 script by another author). Only in the
	-- Rolling Globe room itself: other rooms hand pickups and bombs to this controller too.
	if backstage_open() and not has_mount_mod and (enc == "bonus_rolling_globe" or enc:find("globe", 1, true)) then
		side.globe_done = run.encounter_at
		return false
	end

	-- Pre-start: check if there is a FREE striped rolling globe/ball unit to get onto (skip occupied ones!)
	if not has_mount_mod then
		local mount = nearest_npc(hero, function(name, n)
			local ln = (name or ""):lower()
			if ln:find("thinker", 1, true) or ln:find("target", 1, true) or ln:find("cannon", 1, true)
				or ln:find("fireball", 1, true) or ln:find("snowball", 1, true) or ln:find("bone_ball", 1, true)
				or ln:find("bomb", 1, true) or ln:find("drop", 1, true) or ln:find("pickup", 1, true) then
				return false
			end
			local ok_m = ln:find("rolling_globe", 1, true) ~= nil or ln:find("globe", 1, true) ~= nil
				or ln:find("balloon", 1, true) ~= nil or ln:find("sphere", 1, true) ~= nil
				or ln:find("ball", 1, true) ~= nil
			if not ok_m then return false end
			if t < ((g.bad_mounts or {})[Entity.GetIndex(n)] or 0) then return false end
			local mo = Entity.GetAbsOrigin(n)
			for _, pe in ipairs(peers) do
				if (pe.pos - mo):Length2D() < 85 then return false end
			end
			return true
		end, 4500)
		if mount then
			local mo = Entity.GetAbsOrigin(mount)
			local dm = (mo - pos):Length2D()
			-- If already standing right on top of our own ball (<= 55u) and rewards/hazards exist, treat as mounted!
			if not (dm <= 55 and (#rewards > 0 or #hazards > 0)) then
				set_task("sideshow", "globe: getting on")
				if dm > 175 then
					walk_to(mo)
				else
					-- a ball that won't take us in 4.2 s is left for 12 s (from the v2.4 script by another author)
					local mid = Entity.GetIndex(mount)
					g.bad_mounts = g.bad_mounts or {}
					if g.mount_id ~= mid or not g.mount_since then
						g.mount_id, g.mount_since = mid, t
					elseif t - g.mount_since > 4.2 then
						g.bad_mounts[mid] = t + 12
						g.mount_id, g.mount_since = nil, nil
						log("globe: skipping unresponsive mount", mid)
						return true
					end
					-- Alternate interacting (a move-to-target and, per the v2.4 script, an attack order: it found only
					-- the latter mounts) and stepping onto the centre, in case the mount triggers by proximity
					if t >= (g.mount_flip or 0) then
						g.mount_flip = t + 0.65
						g.mount_alt = not g.mount_alt
						if g.mount_alt then order(ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET, mount) else talk_to(mount) end
					else
						move_to(mo, false)
					end
				end
				return true
			end
			has_mount_mod = true
		elseif (side.live_enc or "") ~= (run.encounter or "") then
			-- Before the round goes live (no reward seen yet in this encounter) everyone has to stand on a start
			-- pad. This used to run only while nothing at all was around: a single hazard nearby and the hero
			-- dodged about the entry for the whole countdown. The waiting teammates show where the line is.
			-- (After the v2.4 script by another author.)
			-- First of all onto the platform itself (side.globe_arena): standing on a pad by the entry, the
			-- hero missed the start
			local arena, why = side.globe_arena(hero, pos)
			-- Once found in this round the platform is kept. Found by the teammates (two or more 700 away from
			-- us) it went away as we came near them, and the hero turned to the start line and the entry's
			-- button, then back to them: half-second flips from 622 to 633 s until the player led it in
			-- (fifteenth test, 2026-12-09). A better find (the round's thinkers) still replaces it.
			if arena then
				g.arena, g.arena_from = arena, why
			elseif g.arena then
				arena, why = g.arena, g.arena_from
			end
			if arena then
				if (arena - pos):Length2D() > 500 then
					if g.arena_why ~= why then
						g.arena_why = why
						log("globe: to the arena", why, string.format("%.0f,%.0f", arena.x, arena.y))
					end
					set_task("sideshow", "globe: to the arena")
					walk_to(arena)
				else
					set_task("sideshow", "globe: in the arena")
				end
				return true
			end
			local sr = side.sready
			local rpeers, still = {}, {}
			if sr and sr.update_peers then
				local _
				_, rpeers, still = sr.update_peers(hero, t)
			end
			local group = (#rpeers > 0) and rpeers or still
			if #group > 0 then
				local cx, cy = 0, 0
				for _, pe in ipairs(group) do cx, cy = cx + pe.pos.x, cy + pe.pos.y end
				local tgt = Vector(cx / #group, cy / #group, pos.z)
				if (tgt - pos):Length2D() > 250 then
					set_task("sideshow", "globe: to the start line")
					walk_to(tgt)
					return true
				end
			end
			if sr and sr.step(hero, "globe", nil, {rect_ok = true}) then return true end
			set_task("sideshow", "globe: ready")
			return true
		elseif enc == "bonus_rolling_globe" or enc:find("globe", 1, true) then
			-- The round is on, we are on no globe and no free one is in sight: to the teammates already riding
			-- theirs (on the platform, where the balls are), never back to a start button (from the v2.4.2
			-- script by another author)
			local ride_pos, ride_d
			for _, pe in ipairs(peers) do
				local am = side.all_mods_str(pe.unit)
				if am:find("globe", 1, true) or am:find("rolling", 1, true) or am:find("mount", 1, true) or am:find("vehicle", 1, true) then
					local d = (pe.pos - pos):Length2D()
					if not ride_d or d < ride_d then ride_pos, ride_d = pe.pos, d end
				end
			end
			if ride_pos and ride_d > 260 then
				set_task("sideshow", "globe: to platform")
				walk_to(ride_pos, false)
				return true
			end
		end
	end

	-- Recalibrate square platform bounds once mounted on the wooden platform (not while crossing the bridge!)
	local need_cal = (not g.center)
		or (has_mount_mod and not g.mounted_cal)
		or (pos - g.center):Length2D() > math.max(g.safe_r * 1.75, 1300)
	if need_cal then
		local sx, sy, cnt = 0, 0, 0
		local min_px, max_px, min_py, max_py = math.huge, -math.huge, math.huge, -math.huge
		local function add_seed(p)
			sx, sy, cnt = sx + p.x, sy + p.y, cnt + 1
			if p.x < min_px then min_px = p.x end
			if p.x > max_px then max_px = p.x end
			if p.y < min_py then min_py = p.y end
			if p.y > max_py then max_py = p.y end
		end
		add_seed(pos)
		for _, pe in ipairs(peers) do
			if (pe.pos - pos):Length2D() < 2200 and math.abs((pe.pos.z or pos.z) - pos.z) < 220 then
				add_seed(pe.pos)
			end
		end
		local seed = Vector(sx / cnt, sy / cnt, pos.z)
		-- Ensure seed itself is on traversable ground before raycasting
		local seed_trav = GridNav.IsTraversable(seed)
		local hero_trav = GridNav.IsTraversable(pos)
		g.grid_ok = hero_trav or seed_trav
		if not seed_trav and hero_trav then seed = pos end

		local min_x, max_x, min_y, max_y = min_px - 260, max_px + 260, min_py - 260, max_py + 260
		if g.grid_ok and GridNav.IsTraversable(seed) then
			-- Axis-aligned + diagonal scan to measure true square platform edges accurately
			local r_e = side.ray_clear_dist(seed, 1, 0, 1500, 40)
			local r_w = side.ray_clear_dist(seed, -1, 0, 1500, 40)
			local r_n = side.ray_clear_dist(seed, 0, 1, 1500, 40)
			local r_s = side.ray_clear_dist(seed, 0, -1, 1500, 40)
			if (r_e + r_w) >= 420 and (r_n + r_s) >= 420 then
				min_x, max_x = seed.x - r_w, seed.x + r_e
				min_y, max_y = seed.y - r_s, seed.y + r_n
			else
				-- Fallback 16-ray scan (handles rotated platforms or narrow seed)
				local rx1, rx2, ry1, ry2 = seed.x, seed.x, seed.y, seed.y
				for k = 0, 15 do
					local a = k * math.pi / 8
					local ux, uy = math.cos(a), math.sin(a)
					local cd = side.ray_clear_dist(seed, ux, uy, 1500, 45)
					local ex, ey = seed.x + ux * cd, seed.y + uy * cd
					if ex < rx1 then rx1 = ex end
					if ex > rx2 then rx2 = ex end
					if ey < ry1 then ry1 = ey end
					if ey > ry2 then ry2 = ey end
				end
				if (rx2 - rx1) >= 420 and (ry2 - ry1) >= 420 then
					min_x, max_x, min_y, max_y = rx1, rx2, ry1, ry2
				else
					-- Wooden plank prop arena where GridNav marks floor non-traversable
					g.grid_ok = false
					min_x, max_x = seed.x - 640, seed.x + 640
					min_y, max_y = seed.y - 640, seed.y + 640
				end
			end
		else
			min_x, max_x = seed.x - 640, seed.x + 640
			min_y, max_y = seed.y - 640, seed.y + 640
		end
		-- Ensure reasonable minimum half-size (wooden platform is ~600..900u half-width)
		local cx, cy = (min_x + max_x) * 0.5, (min_y + max_y) * 0.5
		local hx = math.max(500, math.min(1400, (max_x - min_x) * 0.5))
		local hy = math.max(500, math.min(1400, (max_y - min_y) * 0.5))
		g.min_x, g.max_x, g.min_y, g.max_y = cx - hx, cx + hx, cy - hy, cy + hy
		g.center = Vector(cx, cy, pos.z)
		g.safe_r = math.min(hx, hy)
		if has_mount_mod then
			g.mounted_cal = true
		end
		if not g.logged then
			g.logged = true
			log("globe arena", string.format("center=%.0f,%.0f half=%.0fx%.0f grid=%s rewards=%d hazards=%d",
				cx, cy, hx, hy, tostring(g.grid_ok), #rewards, #hazards))
		end
	end

	-- Dynamically trust & expand platform box slightly to cover live allies & landed rewards on the same plane
	local function maybe_expand(p, pad)
		if not p or math.abs((p.z or pos.z) - pos.z) > 220 then return end
		if math.abs(p.x - g.center.x) > 1350 or math.abs(p.y - g.center.y) > 1350 then return end
		if p.x - pad < g.min_x then g.min_x = p.x - pad end
		if p.x + pad > g.max_x then g.max_x = p.x + pad end
		if p.y - pad < g.min_y then g.min_y = p.y - pad end
		if p.y + pad > g.max_y then g.max_y = p.y + pad end
	end
	if has_mount_mod then
		for _, pe in ipairs(peers) do
			if (pe.pos - g.center):Length2D() < 1200 then maybe_expand(pe.pos, 90) end
		end
		for _, rw in ipairs(rewards) do
			if (rw.pos - g.center):Length2D() < 1150 then maybe_expand(rw.pos, 75) end
		end
		g.center = Vector((g.min_x + g.max_x) * 0.5, (g.min_y + g.max_y) * 0.5, pos.z)
		g.safe_r = math.min((g.max_x - g.min_x) * 0.5, (g.max_y - g.min_y) * 0.5)
	end
	-- If hero itself is rolling cleanly on non-traversable GridNav (raised wooden prop), disable hard GridNav reject
	if g.grid_ok and has_mount_mod and not GridNav.IsTraversable(pos) then
		g.grid_ok = false
	end

	-- Estimate real velocity & wind vector (EMA of actual_v - expected commanded velocity)
	local mspd = math.max(220, NPC.GetMoveSpeed(hero) or 320)
	if g.prev_pos and t > g.prev_t then
		local dt = t - g.prev_t
		if dt >= 0.03 and dt <= 0.45 then
			local vx = (pos.x - g.prev_pos.x) / dt
			local vy = (pos.y - g.prev_pos.y) / dt
			local vlen = math.sqrt(vx * vx + vy * vy)
			if vlen < 1600 then
				g.vel_x = g.vel_x * 0.55 + vx * 0.45
				g.vel_y = g.vel_y * 0.55 + vy * 0.45
				local exp_x, exp_y = 0, 0
				if t - g.cmd_t < 0.70 then
					local scale = math.min(mspd, vlen > 40 and mspd * 0.78 or mspd * 0.55)
					exp_x, exp_y = g.cmd_dx * scale, g.cmd_dy * scale
				end
				local dwx, dwy = vx - exp_x, vy - exp_y
				local dlen = math.sqrt(dwx * dwx + dwy * dwy)
				if dlen > 650 then dwx, dwy = dwx * 650 / dlen, dwy * 650 / dlen end
				g.wind_x = g.wind_x * 0.78 + dwx * 0.22
				g.wind_y = g.wind_y * 0.78 + dwy * 0.22
			else
				g.vel_x, g.vel_y, g.wind_x, g.wind_y = 0, 0, 0, 0
			end
		end
	end
	g.prev_pos, g.prev_t = pos, t

	local wind_mod = hmods:find("wind", 1, true) ~= nil or hmods:find("gust", 1, true) ~= nil
		or hmods:find("blow", 1, true) ~= nil or hmods:find("push", 1, true) ~= nil
	local wind_spd = math.sqrt(g.wind_x * g.wind_x + g.wind_y * g.wind_y)
	local windy = wind_mod or wind_spd > 155
	local wux, wuy = wind_spd > 20 and (g.wind_x / wind_spd) or 0, wind_spd > 20 and (g.wind_y / wind_spd) or 0

	-- Rectangular edge clearance so all 4 corners of the square platform are usable!
	local function edge_margin(px, py, trust_reward)
		local mx = math.min(px - g.min_x, g.max_x - px)
		local my = math.min(py - g.min_y, g.max_y - py)
		local m = math.min(mx, my)
		if g.grid_ok and not trust_reward and not GridNav.IsTraversable(Vector(px, py, pos.z)) then
			return -260
		end
		if windy then
			local dc = fight.dist(px, py, g.center.x, g.center.y)
			if dc > 90 then
				local out_x, out_y = (px - g.center.x) / dc, (py - g.center.y) / dc
				local down_dot = out_x * wux + out_y * wuy
				if down_dot > 0.25 then m = m - down_dot * math.min(200, wind_spd * 0.50) end
			end
		end
		return m
	end

	local function hazard_cost(px, py, lead_t)
		local cost = 0
		for _, hz in ipairs(hazards) do
			local hvx, hvy = hz.vx or 0, hz.vy or 0
			local sp2 = hvx * hvx + hvy * hvy
			local hx, hy
			if sp2 > 3600 then
				-- A projectile: where it passes closest to the spot within the next 1.2 s. A quarter of a second
				-- ahead, as for the bombs, the ball only moved once the thing was on top of it.
				local tt = ((px - hz.pos.x) * hvx + (py - hz.pos.y) * hvy) / sp2
				tt = math.max(0, math.min(1.2, tt))
				hx, hy = hz.pos.x + hvx * tt, hz.pos.y + hvy * tt
			else
				hx = hz.pos.x + hvx * (lead_t or 0.25)
				hy = hz.pos.y + hvy * (lead_t or 0.25)
			end
			local d = fight.dist(px, py, hx, hy)
			-- (a wider berth than the blast itself: the ball takes a moment to turn)
			local sr = (hz.r or 185) + 70
			if d < sr then
				local k = (sr - d) / sr
				cost = cost + 1200 * k * k + 240 * k
			end
		end
		return cost
	end

	local def_ab = side.find_ability_matching(hero, {"shield", "anchor", "stabiliz", "brake", "jump", "hop", "dash", "boost"})
	local cur_haz = hazard_cost(pos.x, pos.y, 0.20)
	-- The margin where the ball is and where it will be in 0.45 s at this speed: it has inertia, and in the
	-- second test it rolled 76 past the edge while the margin "here" still read as safe.
	local cur_margin = math.min(edge_margin(pos.x, pos.y, false),
		edge_margin(pos.x + g.vel_x * 0.45, pos.y + g.vel_y * 0.45, false))

	local upwind_shift = windy and math.min(g.safe_r * 0.28, wind_spd * 0.45) or 0
	local home_x = g.center.x - wux * upwind_shift
	local home_y = g.center.y - wuy * upwind_shift

	local target_x, target_y = home_x, home_y
	local state_lbl = windy and "globe (wind)" or "globe"
	local chasing_rw = false

	-- the burst back toward the (upwind) middle before the wind or the roll takes the ball over the edge
	local dash_name = def_ab and (Ability.GetName(def_ab) or ""):lower() or ""
	local dash_ab = (dash_name:find("dash", 1, true) or dash_name:find("boost", 1, true)) and def_ab or nil
	if dash_ab and ((windy and cur_margin < 90) or cur_margin < 20) and side.globe_dash(hero, dash_ab, home_x, home_y) then
		log("globe dash", "edge", math.floor(cur_margin), windy and "wind" or "")
		set_task("sideshow", "globe (dash home)")
		run.next_order = t + 0.3
		return true
	end

	if cur_margin < 80 then
		-- Too close to the actual drop-off edge: pull back safely toward upwind center
		target_x, target_y = home_x, home_y
		state_lbl = "globe (edge!)"
		if def_ab and cur_margin < 5 and Ability.IsCastable(def_ab, NPC.GetMana(hero)) then
			local an = (Ability.GetName(def_ab) or ""):lower()
			if an:find("anchor", 1, true) or an:find("brake", 1, true) or an:find("stabiliz", 1, true) or an:find("shield", 1, true) then
				Ability.CastNoTarget(def_ab, false, ext.enabled(), true, TAG)
			end
		end
	elseif cur_haz > 125 then
		-- Active bomb / danger nearby: choose safest ring escape point (bonus toward nearby rewards)
		state_lbl = "globe (dodge)"
		local best_s = -1e9
		for _, r in ipairs({220, 350, 480}) do
			for k = 0, 15 do
				local a = k * math.pi / 8
				local px, py = pos.x + math.cos(a) * r, pos.y + math.sin(a) * r
				local em = edge_margin(px, py, false)
				local hc = hazard_cost(px, py, 0.35)
				local dc = fight.dist(px, py, home_x, home_y)
				local sc = -hc + math.min(em, 240) * 1.25 - dc * 0.16
				if em < 70 then sc = sc - 900 end
				if sc > best_s then best_s, target_x, target_y = sc, px, py end
			end
		end
		if def_ab and cur_haz > 420 and Ability.IsCastable(def_ab, NPC.GetMana(hero)) then
			local an = (Ability.GetName(def_ab) or ""):lower()
			if an:find("shield", 1, true) or an:find("jump", 1, true) or an:find("hop", 1, true) then
				Ability.CastNoTarget(def_ab, false, ext.enabled(), true, TAG)
			elseif dash_ab then
				-- a burst out from under the bomb, when the way it goes stays well clear of the edge
				local ex, ey = target_x - pos.x, target_y - pos.y
				local el = math.max(1, math.sqrt(ex * ex + ey * ey))
				if edge_margin(target_x + ex / el * 300, target_y + ey / el * 300, false) >= 60
					and side.globe_dash(hero, dash_ab, target_x, target_y) then
					log("globe dash", "bomb", math.floor(cur_haz))
					set_task("sideshow", "globe (dash out)")
					run.next_order = t + 0.3
					return true
				end
			end
		end
	elseif #rewards > 0 then
		-- Safe: pick the highest-value safe reward anywhere on the square platform (incl. corners!)
		local min_em = windy and 120 or 70
		local best_sc = -1e9
		for _, rw in ipairs(rewards) do
			local em = edge_margin(rw.pos.x, rw.pos.y, true)
			if em >= min_em then
				local hc = hazard_cost(rw.pos.x, rw.pos.y, 0.40)
				if hc < 210 then
					local d = fight.dist(pos.x, pos.y, rw.pos.x, rw.pos.y)
					local mid_hc = hazard_cost((pos.x + rw.pos.x) * 0.5, (pos.y + rw.pos.y) * 0.5, 0.28)
					if mid_hc < 380 then
						-- Slightly penalize a reward that a teammate is already much closer to grabbing
						local contested = 0
						for _, pe in ipairs(peers) do
							local pd = fight.dist(pe.pos.x, pe.pos.y, rw.pos.x, rw.pos.y)
							if pd + 140 < d and pd < 260 then contested = 0.45; break end
						end
						local eff_val = rw.val * (1 - contested)
						local sc = (eff_val * 380) / (d + 135) + math.min(em, 220) * 0.08 - hc * 0.30 - mid_hc * 0.18
						if sc > best_sc then
							best_sc, target_x, target_y, chasing_rw = sc, rw.pos.x, rw.pos.y, true
						end
					end
				end
			end
		end
		if chasing_rw then
			state_lbl = string.format("globe (loot: %d)", #rewards)
		end
	end

	-- PD inertia + wind drift compensation so the ball hits rewards accurately and fights gusts
	local wind_gain = wind_mod and 0.68 or (windy and 0.52 or 0.18)
	local vel_gain = chasing_rw and 0.24 or 0.34
	local aim_x = target_x - g.vel_x * vel_gain - g.wind_x * wind_gain
	local aim_y = target_y - g.vel_y * vel_gain - g.wind_y * wind_gain
	local adx, ady = aim_x - pos.x, aim_y - pos.y
	local ad = math.sqrt(adx * adx + ady * ady)
	if ad > 18 then
		local step_d = math.max(140, math.min(420, ad))
		local ux, uy = adx / ad, ady / ad
		g.cmd_dx, g.cmd_dy, g.cmd_t = ux, uy, t
		set_task("sideshow", state_lbl)
		move_to(Vector(pos.x + ux * step_d, pos.y + uy * step_d, pos.z), false)
	else
		g.cmd_dx, g.cmd_dy, g.cmd_t = 0, 0, t
		set_task("sideshow", state_lbl)
	end
	return true
end

-- Balance Act: walk the rope to the far end. Daggers fly along the ropes from both ends; when one
-- is coming down ours, hop to a free neighbouring rope, or raise the shield while the hop is on
-- cooldown. A step sideways is a fall, so the Dodger stands down here.
-- Setup (30-45 s): the mode holds the start until everyone stands on a rope's green start pad.
local rope = {daggers = {}, axis = nil, logged = {}, next_log = 0}
local ROPE_GAP = 140
local ROPE_WALKING = "modifier_dark_carnival_walking_tight_rope"
local ROPE_READY = "modifier_dark_carnival_tight_rope_ready"
local ROPE_DOWN = {"modifier_dark_carnival_tight_rope_death", "modifier_dark_carnival_tight_rope_reviving"}

local function rope_cast(hero, ability, x, y)
	local flags = Ability.GetBehavior(ability, true) or 0
	if math.floor(flags / 16) % 2 == 1 then
		Ability.CastPosition(ability, Vector(x, y, Entity.GetAbsOrigin(hero).z), false, ext.enabled(), true, TAG)
	else
		Ability.CastNoTarget(ability, false, ext.enabled(), true, TAG)
	end
end

-- seconds until a dagger reaches us on the rope offset `off` from ours, or nil when none is coming
local function dagger_eta(pos, off, nx, ny, t)
	local soonest
	for _, d in pairs(rope.daggers) do
		local age = t - d.t
		local x, y = d.x + d.vx * age, d.y + d.vy * age
		local speed = math.sqrt(d.vx * d.vx + d.vy * d.vy)
		local ux, uy = d.vx / speed, d.vy / speed
		local rx, ry = pos.x + nx * off - x, pos.y + ny * off - y
		local ahead = rx * ux + ry * uy
		local side = math.abs(rx * -uy + ry * ux)
		if ahead > -40 and side < 70 then
			local eta = ahead / speed
			if not soonest or eta < soonest then soonest = eta end
		end
	end
	return soonest
end

-- start pad relative to the rope's logic unit, learned from the first walk
local rope_pad_offset

-- Generic sideshow / bonus start-button & pressure-plate helper so Self-Play never sits AFK
-- waiting out the 45-60s lobby timer when a minigame requires every player to step on a start pad.
---@class SreadyCand a start pad to try (sready.gather builds them, sready.step walks to sready.cur)
---@field pos Vector
---@field prio number lower goes first
---@field npc CNPC|nil a unit to click, when the pad is one
---@field click boolean
---@field vis boolean|nil false when the spot is in the fog
local sready = {enc = "", started = 0, cur = nil, arrived = nil, clicked = false, tried = {}, still = {}, logged = false}
side.sready = sready

function sready.reset(enc)
	sready.enc = enc or ""
	sready.started = now()
	sready.cur = nil
	sready.arrived = nil
	sready.clicked = false
	sready.tried = {}
	sready.bad_wall = {}
	sready.cooldown = {}
	sready.still = {}
	sready.logged = false
	sready.ref_pos = nil
	sready.btn_cache, sready.ready_why = nil, nil
end

-- Start buttons by their props (sready.is_button_model): true on one (within 110), false when some are
-- within 2500 and we're on none, nil when none are known. The list is made every 2 s.
function sready.on_button(pos)
	local t = now()
	if not sready.btn_cache or t >= (sready.btn_until or 0) then
		local list = {}
		for _, e in ipairs(plates.get_scene_lists()) do
			if Entities.Contains(e) and sready.is_button_model(sready.prop_model(e)) then
				list[#list + 1] = Entity.GetAbsOrigin(e)
			end
		end
		sready.btn_cache, sready.btn_until = list, t + 2
	end
	local any = false
	for _, o in ipairs(sready.btn_cache) do
		local d = (o - pos):Length2D()
		if d < 2500 then
			any = true
			if d < 110 and math.abs(o.z - pos.z) <= 80 then return true end
		end
	end
	if any then return false end
	return nil
end

-- The plate mark, unless it is the airlock's carried through the teleport. It used to be told by where the
-- hero stood when the stage began and only for 16 s; the place is noted before the teleport, so the hero
-- read as "ready" from the first second, never went to a start button, and the round began on the 45 s
-- timer with a teammate pinging (fourth test, 2026-12-09). The mark's own date settles it: put on before
-- this encounter began, it is the airlock's.
function sready.plate_mark_here(unit)
	if not NPC.HasModifier(unit, PLATE) then return false end
	local plate = NPC.GetModifier(unit, PLATE)
	local ok, made = pcall(Modifier.GetCreationTime, plate)
	if ok and type(made) == "number" and run.encounter_gt and made < run.encounter_gt - 1.5 then return false end
	local upos = Entity.GetAbsOrigin(unit)
	if run.stage_start_pos and upos and (upos - run.stage_start_pos):Length2D() < 420
		and (now() - (run.stage_start_at or 0)) < 16 then
		return false
	end
	return true
end

-- Where the old entrance's buttons are: the hero's last place in the airlock (run.last_al_pos), else where
-- the stage began. The v2.4.2 port skipped everything within 560 of where the stage began, and that place
-- is the hero's position at the stage-start notification: in a room the hero is teleported into it can be
-- the spawn point beside the very start pads to stand on.
function sready.old_entrance()
	return run.last_al_pos or run.stage_start_pos
end

function sready.has_ready_mod(unit, opts)
	if not (unit and Entity.IsAlive(unit)) then return false end
	if opts and opts.rope then
		-- Tight-rope start pads grant ROPE_READY; ignore stale airlock pressure-plate standing modifiers!
		return NPC.HasModifier(unit, ROPE_READY) or NPC.HasModifier(unit, ROPE_WALKING)
	end
	if opts and opts.mystery then
		-- Mystery Box start buttons grant mystery_box_silence alongside pressure_plate_standing;
		-- ignore a stale airlock pressure_plate_standing carried across the room teleport!
		-- And whichever mark it is, the unit has to be on a start button when the buttons are known: in the
		-- seventh test (2026-12-09) the hero read as ready from the first second of the round, nowhere near
		-- one, and the team had to wait for the user to walk it there (the script had been reloaded in the
		-- room; which mark it carried is not in the log - logged once now).
		-- (not the silence: every hero in the room has it from the first second - "ready by silence" with no
		-- button anywhere near, tenth test, 2026-12-09)
		local why
		if sready.plate_mark_here(unit) then
			why = "plate"
		end
		if not why then return false end
		local on = sready.on_button(Entity.GetAbsOrigin(unit))
		if on == false then return false end
		if unit == Heroes.GetLocal() and sready.ready_why ~= why then
			sready.ready_why = why
			log("mystery: ready by", why, "button", tostring(on))
		end
		return true
	end
	-- Outside the backstage before the exit opens, a plate by the entrance (a retired airlock's, or where the
	-- stage began) is the old airlock's even with a fresh mark: stepped on again on the way (from the v2.4.2
	-- script by another author)
	if not run.in_airlock and not backstage_open() then
		local upos = Entity.GetAbsOrigin(unit)
		local old_in = sready.old_entrance()
		if upos and (plates.is_old_point(upos, 520) or (old_in and (upos - old_in):Length2D() < 560)) then
			return false
		end
	end
	-- A mark put on before this encounter began is the one from the airlock plate the hero stood on
	-- before the teleport, not a start button here. In the first test the hero stood "ready" at the
	-- start of the Rolling Globe while a teammate asked for someone to stand on the button.
	local since = run.encounter_gt
	local function fresh(m)
		if not since then return true end
		local ok, created = pcall(Modifier.GetCreationTime, m)
		return not (ok and type(created) == "number" and created < since - 1.5)
	end
	if NPC.HasModifier(unit, PLATE) then
		local plate = NPC.GetModifier(unit, PLATE)
		if not plate or fresh(plate) then return true end
	end
	if NPC.HasModifier(unit, ROPE_READY) then return true end
	for _, m in ipairs(NPC.GetModifiers(unit) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if mn ~= "" and not mn:find("unready", 1, true) and not mn:find("not_ready", 1, true)
			and not mn:find("already", 1, true) and not mn:find("cooldown", 1, true) then
			if (mn:find("pressure_plate", 1, true) or mn:find("tight_rope_ready", 1, true)
				or mn:find("ready_pad", 1, true) or mn:find("start_pad", 1, true)
				or mn:find("on_button", 1, true) or mn:find("on_plate", 1, true)
				or mn:find("button_stand", 1, true) or mn:find("plate_stand", 1, true)
				or (mn:find("dark_carnival", 1, true) and (mn:find("ready", 1, true) or mn:find("stand", 1, true))))
				and fresh(m) then
				return true
			end
		end
	end
	return false
end

function sready.was_tried(pt, radius)
	local r = radius or 95
	local t = now()
	for _, tp in ipairs(sready.tried) do
		if (tp - pt):Length2D() < r then return true end
	end
	-- Short-term ban list: a pad we just peeled off because a teammate took it stays banned this stage
	local keep = {}
	for _, cd in ipairs(sready.cooldown or {}) do
		if t < cd.until_t then
			keep[#keep + 1] = cd
			if (cd.pos - pt):Length2D() < r then sready.cooldown = keep return true end
		end
	end
	sready.cooldown = keep
	return false
end

function sready.mark_cooldown(pt, ttl)
	sready.cooldown = sready.cooldown or {}
	sready.cooldown[#sready.cooldown + 1] = {pos = Vector(pt.x, pt.y, pt.z), until_t = now() + (ttl or 6.0)}
end

function sready.occupied(others, pt, radius)
	local r = radius or 118
	for _, o in ipairs(others) do
		if (o.pos - pt):Length2D() < r then return true end
	end
	return false
end

function sready.is_button_unit(name)
	if not name or name == "" then return false end
	if name:find("shopkeeper", 1, true) or name:find("shrine", 1, true) or name:find("thinker", 1, true) then return false end
	return name == "npc_dota_dark_carnival_press_button"
		or name:find("press_button", 1, true) ~= nil
		or name:find("pressure_plate", 1, true) ~= nil
		or name:find("start_pad", 1, true) ~= nil
		or name:find("ready_pad", 1, true) ~= nil
		or name:find("start_button", 1, true) ~= nil
		or name:find("ready_button", 1, true) ~= nil
		or name:find("trigger_pad", 1, true) ~= nil
		or name:find("pedestal", 1, true) ~= nil
		or name:find("lever", 1, true) ~= nil
		or (name:find("dark_carnival", 1, true) ~= nil and (name:find("button", 1, true) ~= nil or name:find("plate", 1, true) ~= nil))
end

function sready.update_peers(hero, t, opts)
	local peers, ready_peers, still_peers = {}, {}, {}
	-- the heroes list: a handful of entries instead of every NPC on the map
	for _, u in ipairs(Heroes.GetAll()) do
		if u ~= hero and Entity.IsAlive(u) and NPC.IsHero(u) and not NPC.IsIllusion(u) then
			local idx = Entity.GetIndex(u)
			local p = Entity.GetAbsOrigin(u)
			local is_r = sready.has_ready_mod(u, opts)
			local st = sready.still[idx]
			if not st or (st.pos - p):Length2D() > 35 then
				sready.still[idx] = {pos = p, since = t}
				st = sready.still[idx]
			end
			local info = {unit = u, pos = p, ready = is_r, still_s = t - st.since}
			peers[#peers + 1] = info
			if is_r then ready_peers[#ready_peers + 1] = info end
			if info.still_s >= 2.2 then still_peers[#still_peers + 1] = info end
		end
	end
	return peers, ready_peers, still_peers
end

function sready.is_bad_wall(pt, t)
	if not (sready.bad_wall and pt) then return false end
	local now_t = t or now()
	for _, bw in ipairs(sready.bad_wall) do
		if now_t < bw.until_t and (bw.pos - pt):Length2D() < 115 then return true end
	end
	return false
end

function sready.push_pt(out, pt, prio, npc, click, min_sep)
	if not pt then return end
	if not GridNav.IsTraversable(pt) then return end
	local vis = plates.point_visible(pt) ~= false
	-- Reject retired backstage start plates behind walls / closed curtains (much wider radius when fogged!),
	-- and outside the backstage the entrance buttons by where the stage began too (sready.exclude_start, set
	-- by sready.gather; from the v2.4.2 script by another author: the old airlock's plates read as start pads)
	local old_r = sready.exclude_start and (vis and 560 or 900) or (vis and 420 or 820)
	if plates.is_old_point(pt, old_r) then return end
	local old_in = sready.exclude_start and sready.old_entrance()
	if old_in and (pt - old_in):Length2D() < 560 then return end
	local rpos = sready.ref_pos
	if rpos then
		local max_dz = sready.max_dz or 520
		if math.abs((pt.z or rpos.z) - rpos.z) > max_dz then return end
		local d = (pt - rpos):Length2D()
		if d > 130 then
			local ok_p, plen = plates.near_path_ok(rpos, pt, 105)
			if not ok_p then return end
			-- A loop through a distant wall gap into an adjacent room is a huge detour; a real U/Z corridor
			-- to a button in sight is allowed (v2.4.2: it was 2.6x + 650 for all)
			local max_plen = vis and (d * 4.5 + 1600) or (d * 3.0 + 900)
			if plen > max_plen then return end
		end
		-- Strongly penalize fogged buttons (usually old/next backstage behind a closed curtain)
		if not vis then
			-- Also skip fogged points sitting right behind our room entry spawn (previous backstage airlock!)
			if run.stage_start_pos and (pt - run.stage_start_pos):Length2D() < 680 then return end
			prio = prio + 6.5
		end
	end
	if sready.is_bad_wall(pt) then return end
	if sready.was_tried(pt, min_sep or 90) then return end
	for _, c in ipairs(out) do
		if (c.pos - pt):Length2D() < (min_sep or 75) then return end
	end
	out[#out + 1] = {pos = pt, prio = prio, npc = npc, click = click == true, vis = vis}
end

function sready.prop_model(e)
	if optional.modelName then
		local ok, m = pcall(optional.modelName, e)
		if ok and type(m) == "string" and m ~= "" then return m:lower() end
	end
	if Entity.GetField then
		local ok, m = pcall(Entity.GetField, e, "m_ModelName")
		if ok and type(m) == "string" and m ~= "" then return m:lower() end
	end
	return nil
end

function sready.is_button_model(m)
	if not m then return false end
	return m:find("button", 1, true) ~= nil
		or m:find("pressure_plate", 1, true) ~= nil
		or m:find("floor_plate", 1, true) ~= nil
		or m:find("ready_pad", 1, true) ~= nil
		or m:find("start_pad", 1, true) ~= nil
		or m:find("star_pad", 1, true) ~= nil
end

function sready.add_rect_extrapolation(out, group, peers, props, prio)
	if #group < 3 then return false end
	local added = false
	for i = 1, #group do
		for j = i + 1, #group do
			for k = j + 1, #group do
				local pts = {group[i].pos, group[j].pos, group[k].pos}
				for ci = 1, 3 do
					local c = pts[ci]
					local a = pts[ci == 1 and 2 or 1]
					local b = pts[ci == 3 and 2 or 3]
					if math.abs(a.z - c.z) <= 65 and math.abs(b.z - c.z) <= 65 then
						local dax, day = a.x - c.x, a.y - c.y
						local dbx, dby = b.x - c.x, b.y - c.y
						local la = math.sqrt(dax * dax + day * day)
						local lb = math.sqrt(dbx * dbx + dby * dby)
						if la >= 95 and la <= 1900 and lb >= 95 and lb <= 1900 then
							local cos_ang = (dax * dbx + day * dby) / (la * lb)
							-- ~66..114 degrees catches square & rectangular 4-corner button arenas
							if math.abs(cos_ang) <= 0.40 then
								local dpt = Vector(a.x + b.x - c.x, a.y + b.y - c.y, (a.z + b.z) * 0.5)
								-- Snap onto the exact C_DynamicProp button if one sits near the predicted corner
								local best_pd, snap = 280, nil
								for _, pr in ipairs(props) do
									if math.abs(pr.pos.z - dpt.z) <= 65 then
										local pd = (pr.pos - dpt):Length2D()
										if pd < best_pd then best_pd, snap = pd, pr.pos end
									end
								end
								local target = snap or dpt
								if not sready.occupied(peers, target, 95) then
									local score = prio + math.abs(cos_ang) * 0.5 - (snap and 0.15 or 0)
									sready.push_pt(out, target, score, nil, false, 85)
									added = true
								end
							end
						end
					end
				end
			end
		end
	end
	return added
end

function sready.add_line_extrapolation(out, group, peers, prio)
	if #group < 2 then return end
	-- Find closest pair spaced like start pads (90..480u) and project the rest of the row
	local best_d, a, b = math.huge, nil, nil
	for i = 1, #group do
		for j = i + 1, #group do
			local d = (group[j].pos - group[i].pos):Length2D()
			if d >= 90 and d <= 480 and d < best_d then
				best_d, a, b = d, group[i].pos, group[j].pos
			end
		end
	end
	if not a or not b then return end
	local dx, dy = b.x - a.x, b.y - a.y
	local z = a.z
	-- Check midpoint if spacing looks like 1 skipped pad in a row of 4
	if best_d >= 250 then
		local mid = Vector((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, z)
		if not sready.occupied(peers, mid, 80) then sready.push_pt(out, mid, prio, nil, false, 75) end
	end
	for _, k in ipairs({-1, 2, -2, 3}) do
		local p = Vector(a.x + dx * k, a.y + dy * k, z)
		if not sready.occupied(peers, p, 80) then sready.push_pt(out, p, prio + math.abs(k) * 0.1, nil, false, 75) end
	end
	-- The pair may be one side (or the diagonal) of a 2x2 square of pads: its corners across from the pair
	-- too (from the v2.4.2 script by another author)
	if best_d >= 95 and best_d <= 440 then
		-- (b is a + (dx, dy))
		local px, py = -dy, dx
		local mx, my = a.x + dx * 0.5, a.y + dy * 0.5
		for _, pt in ipairs({
			Vector(a.x + px, a.y + py, z), Vector(a.x - px, a.y - py, z),
			Vector(a.x + dx + px, a.y + dy + py, z), Vector(a.x + dx - px, a.y + dy - py, z),
			Vector(mx + px * 0.5, my + py * 0.5, z), Vector(mx - px * 0.5, my - py * 0.5, z),
		}) do
			if not sready.occupied(peers, pt, 80) then sready.push_pt(out, pt, prio + 0.08, nil, false, 75) end
		end
	end
end

function sready.gather(hero, pos, anchor, opts)
	local t = now()
	local want_cannon = opts and opts.cannon
	-- where the search is made from: sready.push_pt drops pads on another level or behind a long way round
	sready.ref_pos = pos
	-- Outside the backstage the entrance buttons by where the stage began are not start pads (sready.push_pt);
	-- on the tight-rope only when the stage began on an old plate (its pads sit by the entrance). Ramps and
	-- stairs out of the backstage: up to 520 of height, the path check still has to pass (the cannon hill
	-- used to be 460, the rest 260). From the v2.4.2 script by another author.
	local rope_from_old = (opts and opts.rope) and run.stage_start_pos ~= nil and plates.is_old_point(run.stage_start_pos, 650)
	sready.exclude_start = (not run.in_airlock) and (not backstage_open()) and (not (opts and opts.rope) or rope_from_old)
	sready.max_dz = 520
	local peers, ready_peers, still_peers = sready.update_peers(hero, t, opts)
	local strict = opts and opts.strict
	local out = {}
	local saw_signal = (#ready_peers > 0) or wants("StandOnPressurePlate")

	-- Check if >=2 ready peers stand far apart (proves individual buttons, never a single shared pad)
	local individual_pads = false
	for i = 1, #ready_peers do
		for j = i + 1, #ready_peers do
			if (ready_peers[j].pos - ready_peers[i].pos):Length2D() > 120 then
				individual_pads = true
				break
			end
		end
		if individual_pads then break end
	end

	-- 0) Particle-tracked glowing start pads / pressure plates (none in Hero Cannonball: the one there
	--    is the airlock's own plate, see side.cannon_walk)
	side.prune_fx(t)
	for _, pd in pairs(want_cannon and {} or side.pads) do
		if pd.pos and (pd.pos - pos):Length2D() < 3800 and not sready.occupied(peers, pd.pos, 118) then
			saw_signal = true
			sready.push_pt(out, pd.pos, 1.15, nil, false, 85)
		end
	end

	-- 1) Explicit button / plate / lever / cannon NPCs (skip dormant & retired previous-room NPCs!)
	for _, npc in ipairs(NPCs.GetAll()) do
		if npc ~= hero and Entity.IsAlive(npc) and not Entity.IsDormant(npc) and not NPC.IsHero(npc) and not plates.is_old_npc(npc) then
			local name = (NPC.GetUnitName(npc) or ""):lower()
			local o = Entity.GetAbsOrigin(npc)
			local d = (o - pos):Length2D()
			if d < 4200 then
				if want_cannon and (name:find("cannon", 1, true) or name:find("launcher", 1, true))
					and not name:find("target", 1, true) and not name:find("ball", 1, true)
					and not name:find("duck", 1, true) and not name:find("ring", 1, true) then
					saw_signal = true
					if not sready.occupied(peers, o, 115) then
						sready.push_pt(out, o, 0.75, npc, true, 85)
					end
				elseif sready.is_button_unit(name) then
					saw_signal = true
					if not sready.occupied(peers, o, 118) then
						sready.push_pt(out, o, 1, npc, true, 85)
					end
				elseif name == "npc_dota_thinker" then
					local mod = (first_modifier(npc) or ""):lower()
					if mod:find("plate", 1, true) or mod:find("button", 1, true)
						or mod:find("start_pad", 1, true) or mod:find("ready_pad", 1, true)
						or mod:find("start_zone", 1, true) or (mod:find("ready", 1, true) and mod:find("dark_carnival", 1, true)) then
						saw_signal = true
						if not sready.occupied(peers, o, 118) then
							sready.push_pt(out, o, 1.35, nil, false, 85)
						end
					end
				end
			end
		end
	end

	-- Reuse cached C_DynamicProp list instead of scanning every world entity every tick
	local props = {}
	local all_props = plates.get_scene_lists()
	for _, e in ipairs(all_props) do
		if Entities.Contains(e) then
			local o = Entity.GetAbsOrigin(e)
			-- (4600, was 3600: the 4-pad detector below looks out to 4400; v2.4.2)
			if (o - pos):Length2D() < 4600 then
				local m = sready.prop_model(e)
				props[#props + 1] = {pos = o, model = m}
				local is_cannon_prop = want_cannon and m ~= nil
					and (m:find("cannon", 1, true) or m:find("launcher", 1, true))
					and not m:find("target", 1, true) and not m:find("ball", 1, true)
					and not m:find("duck", 1, true) and not m:find("ring", 1, true)
					and not m:find("balloon", 1, true) and not m:find("debris", 1, true)
				if is_cannon_prop then
					saw_signal = true
					if not sready.occupied(peers, o, 110) then
						local stand_p = GridNav.IsTraversable(o) and o or spot.snap_walkable(o, 180)
						if stand_p then sready.push_pt(out, stand_p, 0.95, nil, false, 80) end
					end
				elseif sready.is_button_model(m) and (not strict or saw_signal or #still_peers >= 2) then
					saw_signal = true
					local occ = sready.occupied(peers, o, 90)
					if not occ then
						sready.push_pt(out, o, 1.5, nil, false, 80)
					end
				end
			end
		end
	end

	-- Learn button prop model from props sitting directly under ready peers (or >=2 still peers on identical model)
	local learned_models = {}
	for _, rp in ipairs(ready_peers) do
		local best_d, best_m, best_z = 110, nil, rp.pos.z
		for _, pr in ipairs(props) do
			if pr.model and math.abs(pr.pos.z - rp.pos.z) <= 55 then
				local d = (pr.pos - rp.pos):Length2D()
				if d < best_d then best_d, best_m, best_z = d, pr.model, pr.pos.z end
			end
		end
		if best_m then learned_models[best_m] = best_z end
	end
	if not next(learned_models) and #still_peers >= 2 then
		local seen_m, seen_z = {}, {}
		for _, sp in ipairs(still_peers) do
			local best_d, best_m, best_z = 95, nil, sp.pos.z
			for _, pr in ipairs(props) do
				if pr.model and math.abs(pr.pos.z - sp.pos.z) <= 55 then
					local d = (pr.pos - sp.pos):Length2D()
					if d < best_d then best_d, best_m, best_z = d, pr.model, sp.pos.z end
				end
			end
			if best_m then
				seen_m[best_m] = (seen_m[best_m] or 0) + 1
				seen_z[best_m] = best_z
			end
		end
		for m, cnt in pairs(seen_m) do
			if cnt >= 2 then learned_models[m] = seen_z[m] end
		end
	end
	if next(learned_models) then
		-- Filter out common floor/wall/torch decoration models (>6 copies at this height): real buttons come in sets of 2..6
		local model_counts = {}
		for _, pr in ipairs(props) do
			local ref_z = pr.model and learned_models[pr.model]
			if ref_z and math.abs(pr.pos.z - ref_z) <= 60 then
				model_counts[pr.model] = (model_counts[pr.model] or 0) + 1
			end
		end
		for _, pr in ipairs(props) do
			local ref_z = pr.model and learned_models[pr.model]
			local cnt = pr.model and model_counts[pr.model] or 0
			if ref_z and cnt >= 2 and cnt <= 6 and math.abs(pr.pos.z - ref_z) <= 60 and not sready.occupied(peers, pr.pos, 90) then
				saw_signal = true
				sready.push_pt(out, pr.pos, 1.3, nil, false, 80)
			end
		end
	end

	-- Four identical props on one level at the corners of a square or rectangle: the start pads (Big Top
	-- Brawl's corner buttons, a 2x2 start square). It ran for the brawl only, from the hero's own height and
	-- after the strict-mode cut; now also for `opts.quad_ok` and the "stand on the plate" task, before that
	-- cut, with the four on one level (65) whatever the hero's, out to 4400 (from the v2.4.2 script by
	-- another author).
	if (opts and (opts.brawl or opts.quad_ok)) or wants("StandOnPressurePlate") then
		local by_m = {}
		local q_max_d = (opts and opts.brawl) and 3200 or 4400
		local q_old_r = sready.exclude_start and 560 or 420
		for _, pr in ipairs(props) do
			if pr.model and math.abs(pr.pos.z - pos.z) <= 520 and (pr.pos - pos):Length2D() <= q_max_d
				and GridNav.IsTraversable(pr.pos) and not plates.is_old_point(pr.pos, q_old_r)
				and not (sready.exclude_start and sready.old_entrance() and (pr.pos - sready.old_entrance()):Length2D() < 560) then
				local g = by_m[pr.model]
				if not g then g = {}; by_m[pr.model] = g end
				g[#g + 1] = pr.pos
			end
		end
		local min_r = (opts and opts.brawl) and 240 or 75
		local min_e = (opts and opts.brawl) and 280 or 95
		for _, g in pairs(by_m) do
			if #g == 4 then
				local cx = (g[1].x + g[2].x + g[3].x + g[4].x) * 0.25
				local cy = (g[1].y + g[2].y + g[3].y + g[4].y) * 0.25
				local rmin, rmax, zmin, zmax = math.huge, 0, math.huge, -math.huge
				for _, p4 in ipairs(g) do
					local rd = math.sqrt((p4.x - cx) ^ 2 + (p4.y - cy) ^ 2)
					if rd < rmin then rmin = rd end
					if rd > rmax then rmax = rd end
					if p4.z < zmin then zmin = p4.z end
					if p4.z > zmax then zmax = p4.z end
				end
				-- a rectangle's 4 corners are equidistant from its centre
				if zmax - zmin <= 65 and rmin >= min_r and rmax <= 1550 and rmax <= rmin * 1.24 then
					local min_edge = math.huge
					for a = 1, 4 do
						for b = a + 1, 4 do
							local ed = (g[a] - g[b]):Length2D()
							if ed < min_edge then min_edge = ed end
						end
					end
					if min_edge >= min_e then
						saw_signal = true
						for _, p4 in ipairs(g) do
							if not sready.occupied(peers, p4, 92) then
								sready.push_pt(out, p4, 1.42, nil, false, 80)
							end
						end
					end
				end
			end
		end
	end

	-- Strict mode (used in non-bonus rooms & mystery box): only act when a real button or ready peer exists
	-- (or when rect_only=true and 3 stationary peers form 3 corners of a wide 4-button rectangle)
	if strict and not saw_signal then
		if opts and opts.rect_ok and #still_peers >= 3 then
			if sready.add_rect_extrapolation(out, still_peers, peers, props, 2.0) then
				table.sort(out, function(a, b)
					if math.abs(a.prio - b.prio) > 0.05 then return a.prio < b.prio end
					return (a.pos - pos):Length2D() < (b.pos - pos):Length2D()
				end)
				return out, true, peers, ready_peers
			end
		end
		return out, false, peers, ready_peers
	end

	-- 2) 4-corner rectangle extrapolation (e.g. wide 2x2 minigame button arenas 200..1900u apart)
	if opts and (opts.brawl or opts.mystery) then
		-- Also honor fresh teammate pings (e.g. "Someone stand on this button!"); in the Mystery Box only
		-- one that lands on a prop (a ping can be about anything)
		if run.last_ping and run.last_ping.pos and (t - (run.last_ping.at or 0)) < 18.0 then
			local lp = run.last_ping.pos
			if (lp - pos):Length2D() < 2800 and not sready.occupied(peers, lp, 95) then
				local best_pd, snap = 220, nil
				for _, pr in ipairs(props) do
					if math.abs(pr.pos.z - pos.z) <= 85 then
						local pd = (pr.pos - lp):Length2D()
						if pd < best_pd then best_pd, snap = pd, pr.pos end
					end
				end
				if snap or opts.brawl then
					sready.push_pt(out, snap or Vector(lp.x, lp.y, pos.z), 1.60, nil, false, 80)
				end
			end
		end
	end
	if #ready_peers >= 3 then
		sready.add_rect_extrapolation(out, ready_peers, peers, props, 1.65)
	end
	-- Combine ready + still peers in case some teammates' pads don't grant a known ready modifier
	if #still_peers >= 3 then
		sready.add_rect_extrapolation(out, still_peers, peers, props, #ready_peers > 0 and 1.9 or 2.8)
	elseif #ready_peers > 0 and #ready_peers + #still_peers >= 3 then
		local combo_peers, seen_u = {}, {}
		for _, rp in ipairs(ready_peers) do combo_peers[#combo_peers + 1] = rp; seen_u[rp.unit] = true end
		for _, sp in ipairs(still_peers) do if not seen_u[sp.unit] then combo_peers[#combo_peers + 1] = sp end end
		if #combo_peers >= 3 then
			sready.add_rect_extrapolation(out, combo_peers, peers, props, 1.85)
		end
	end

	-- 2a) Learned row extrapolation from ready peers (or stationary peers inside bonus setup).
	-- On tight-rope the 4 start pads always stand in a single straight line next to the chasm -> top priority!
	local ref_group = #ready_peers >= 2 and ready_peers or (#still_peers >= 2 and still_peers or {})
	if #ref_group >= 2 then
		local line_prio = (opts and opts.rope and #ready_peers >= 2) and 0.85 or (#ready_peers >= 2 and 2.2 or 4.2)
		sready.add_line_extrapolation(out, ref_group, peers, line_prio)
	end

	-- 2b) Standalone 2x2 / 4-pad C_DynamicProp button cluster near ready allies or grouped team (the
	--     entrance's own pads by where the stage began left out: v2.4.2)
	local _, _, team_c = plates.ally_info(hero)
	local cl_avoid = sready.exclude_start and sready.old_entrance() or nil
	local cluster = plates.find_cluster(hero, (ready_peers[1] and ready_peers[1].pos) or anchor or team_c, 4600, cl_avoid, cl_avoid and 680 or nil)
	if #cluster >= 3 then
		local base_p = (#ready_peers > 0) and 2.3 or (team_c and 3.1 or 3.8)
		for ci, pt in ipairs(cluster) do
			local occ = sready.occupied(peers, pt, 88)
			if not occ then
				sready.push_pt(out, pt, base_p + ci * 0.05, nil, false, 78)
			end
		end
	end

	-- 3) Dynamic props near ready peers or the mode's logic anchor (expanded to 1650u for wide arenas)
	local hubs = {}
	for _, rp in ipairs(ready_peers) do hubs[#hubs + 1] = {pos = rp.pos, p = 2.9} end
	if anchor then hubs[#hubs + 1] = {pos = anchor, p = 3.6} end
	if #hubs == 0 then
		for _, sp in ipairs(still_peers) do hubs[#hubs + 1] = {pos = sp.pos, p = 4.8} end
		if #hubs == 0 and team_c and (team_c - pos):Length2D() > 450 then
			hubs[#hubs + 1] = {pos = team_c, p = 5.2}
		end
	end
	if #hubs > 0 then
		for _, pr in ipairs(props) do
			local o = pr.pos
			for _, h in ipairs(hubs) do
				local d = (o - h.pos):Length2D()
				if d >= 80 and d <= 1650 and math.abs(o.z - h.pos.z) <= 65 then
					if not sready.occupied(peers, o, 88) then
						sready.push_pt(out, o, h.p + d / 2600, nil, false, 80)
					end
					break
				end
			end
		end
	end

	-- 4) Shared button fallback: ONLY when ready peers aren't spread across individual buttons,
	-- and ranked last so we never stack on top of a teammate while an empty button exists.
	if not individual_pads and #ready_peers == 1 then
		sready.push_pt(out, ready_peers[1].pos, 8.8, nil, false, 70)
	end
	if anchor and not sready.occupied(peers, anchor, 88) then
		sready.push_pt(out, anchor, 5.6, nil, false, 70)
	end

	-- 5) Search ring around ready peer / anchor / stationary peer cluster
	local center = (ready_peers[1] and ready_peers[1].pos) or anchor or (still_peers[1] and still_peers[1].pos)
	if center then
		for _, r in ipairs({180, 300, 440}) do
			for k = 0, 7 do
				local ang = k * math.pi / 4
				local pt = Vector(center.x + math.cos(ang) * r, center.y + math.sin(ang) * r, center.z)
				if not sready.occupied(peers, pt, 88) then
					sready.push_pt(out, pt, 7.2 + r / 500, nil, false, 95)
				end
			end
		end
	end

	-- On tight-rope, once at least one teammate has ROPE_READY, drop stale entrance-airlock pads
	-- and far-side chasm props (>900u away from every ready peer) so we never stall like 3885/-13311 or 8192/-13412.
	if opts and opts.rope and #ready_peers > 0 then
		local filtered = {}
		for _, c in ipairs(out) do
			local near_rp = false
			for _, rp in ipairs(ready_peers) do
				if (c.pos - rp.pos):Length2D() <= 900 then near_rp = true break end
			end
			local stale_entry = run.stage_start_pos and (c.pos - run.stage_start_pos):Length2D() < 360
				and (ready_peers[1].pos - run.stage_start_pos):Length2D() > 500
			if near_rp and not stale_entry then filtered[#filtered + 1] = c end
		end
		if #filtered > 0 then out = filtered end
	end

	table.sort(out, function(a, b)
		if (a.vis ~= false) ~= (b.vis ~= false) then return a.vis ~= false end
		if math.abs(a.prio - b.prio) > 0.05 then return a.prio < b.prio end
		return (a.pos - pos):Length2D() < (b.pos - pos):Length2D()
	end)
	return out, saw_signal or (#out > 0), peers, ready_peers
end

-- Fallback for cannonball sideshow: if no button/launcher entity was found yet (or while down at the entry arch),
-- climb up onto the visible raised central cannon hill (dz >= +64u) toward cannon props / peers.
function sready.cannon_hill_fallback(hero, pos)
	local best, best_sc = nil, math.huge
	for _, npc in ipairs(NPCs.GetAll()) do
		if npc ~= hero and Entity.IsAlive(npc) and not Entity.IsDormant(npc) and not NPC.IsHero(npc) and not plates.is_old_npc(npc) then
			local nm = (NPC.GetUnitName(npc) or ""):lower()
			if (nm:find("cannon", 1, true) or nm:find("launcher", 1, true))
				and not nm:find("target", 1, true) and not nm:find("ball", 1, true)
				and not nm:find("duck", 1, true) and not nm:find("ring", 1, true) then
				local o = Entity.GetAbsOrigin(npc)
				local d = (o - pos):Length2D()
				if d > 110 and d < 3600 and plates.point_visible(o) ~= false and not plates.is_old_point(o, 500) then
					local wp = GridNav.IsTraversable(o) and o or spot.snap_walkable(o, 210)
					if wp then
						local sc = d - math.max(0, (wp.z or pos.z) - pos.z) * 2.5 - 300
						if sc < best_sc then best, best_sc = wp, sc end
					end
				end
			end
		end
	end
	local all_props = plates.get_scene_lists()
	for _, e in ipairs(all_props) do
		if Entities.Contains(e) then
			local m = sready.prop_model(e)
			if m and (m:find("cannon", 1, true) or m:find("launcher", 1, true))
				and not m:find("target", 1, true) and not m:find("ball", 1, true) and not m:find("duck", 1, true) then
				local o = Entity.GetAbsOrigin(e)
				local d = (o - pos):Length2D()
				if d > 110 and d < 3200 and plates.point_visible(o) ~= false and not plates.is_old_point(o, 500) then
					local wp = GridNav.IsTraversable(o) and o or spot.snap_walkable(o, 210)
					if wp then
						local sc = d - math.max(0, (wp.z or pos.z) - pos.z) * 2.5
						if sc < best_sc then best, best_sc = wp, sc end
					end
				end
			end
		end
	end
	if not best then
		local t_now = now()
		local peers = sready.update_peers(hero, t_now, {cannon = true})
		for _, pr in ipairs(peers) do
			if pr.pos and (pr.pos.z or pos.z) >= pos.z + 48 and (pr.pos - pos):Length2D() > 140 then
				local wp = spot.snap_walkable(pr.pos, 180)
				if wp then
					local d = (wp - pos):Length2D()
					if d < best_sc then best, best_sc = wp, d end
				end
			end
		end
	end
	if best and (best - pos):Length2D() > 110 then
		set_task("sideshow", "cannonball: to cannons")
		walk_to(best)
		return true
	end
	return false
end

function sready.log_once(hero, pos, ready_peers)
	if sready.logged then return end
	sready.logged = true
	local mods = {}
	for _, rp in ipairs(ready_peers) do
		for _, m in ipairs(NPC.GetModifiers(rp.unit) or {}) do
			local mn = Modifier.GetName(m) or ""
			if mn:find("dark_carnival", 1, true) then mods[#mods + 1] = mn end
		end
		if #mods >= 4 then break end
	end
	local units = {}
	for _, npc in ipairs(NPCs.GetAll()) do
		if npc ~= hero and Entity.IsAlive(npc) and not NPC.IsHero(npc) then
			local d = (Entity.GetAbsOrigin(npc) - pos):Length2D()
			if d < 1800 then
				local n = NPC.GetUnitName(npc) or ""
				if n ~= "" and n ~= "npc_dota_thinker" and #units < 6 then
					units[#units + 1] = string.format("%s@%.0f", n:gsub("^npc_dota_dark_carnival_", "dc_"), d)
				end
			end
		end
	end
	Log.Write(string.format("[Self-Play] Поиск стартовой кнопки (%s): ready_peers=%d mods=[%s] near=[%s]",
		tostring(run.encounter), #ready_peers, table.concat(mods, ","), table.concat(units, ",")))
end

function sready.step(hero, label, anchor, opts)
	local enc = run.encounter or ""
	-- The brain's last-resort start-button search ("start") stays off the buttons of a Mystery Box, Hero
	-- Cannonball or Rolling Globe round that is over: the hero went back onto them (from the v2.4.2 script
	-- by another author)
	if label == "start" and run.encounter_at ~= nil and (side.mbox_done == run.encounter_at
		or side.cannon_done == run.encounter_at or side.globe_done == run.encounter_at) then
		return false
	end
	if sready.enc ~= enc then sready.reset(enc) end
	local pos = Entity.GetAbsOrigin(hero)
	local t = now()

	if sready.has_ready_mod(hero, opts) then
		-- Never sit AFK stacked on top of another teammate sharing the exact same individual start pad!
		local r_peers, r_ready = sready.update_peers(hero, t, opts)
		local sharer, individual = nil, false
		for _, pe in ipairs(r_peers) do
			if (pe.pos - pos):Length2D() < 116 and math.abs(pe.pos.z - pos.z) <= 65 then
				sharer = pe
				break
			end
		end
		if sharer then
			if opts and (opts.rope or opts.mystery or opts.brawl) then
				individual = true
			else
				for _, rp in ipairs(r_ready) do
					if (rp.pos - pos):Length2D() > 140 then individual = true break end
				end
			end
		end
		-- Only peel off when pads are actually individual (never step off a shared group ready pad every 0.7s!)
		if sharer and individual then
			sready.overlap_since = sready.overlap_since or t
			sready.ready_since = sready.ready_since or t
			local my_id = Entity.GetIndex(hero)
			local s_id = Entity.GetIndex(sharer.unit)
			local ov = t - sready.overlap_since
			if (my_id > s_id and ov >= 0.7) or ov >= 2.0 then
				sready.tried[#sready.tried + 1] = Vector(pos.x, pos.y, pos.z)
				sready.cur, sready.arrived, sready.clicked = nil, nil, false
				sready.overlap_since, sready.ready_since = nil, nil
				log("sready: yielding shared start button to ally", label)
			else
				set_task("sideshow", label .. ": ready")
				return true
			end
		else
			sready.overlap_since = nil
			sready.ready_since = sready.ready_since or t
			if opts and opts.rope and rope.logic and not rope_pad_offset then
				rope_pad_offset = pos - rope.logic
				log("rope pad learned on ready", string.format("%.0f,%.0f", rope_pad_offset.x, rope_pad_offset.y))
			end
			sready.cur, sready.arrived = nil, nil
			set_task("sideshow", label .. ": ready")
			return true
		end
	else
		sready.overlap_since, sready.ready_since = nil, nil
	end

	-- Fast path when a genuine destination airlock plate circle exists right here
	-- (skip the old entrance airlock behind us if teammates or ready peers are elsewhere!)
	if not (opts and opts.rope) and not (opts and opts.cannon) and not (opts and opts.brawl) and not (opts and opts.globe) then
		local _, rpeers, team_c = plates.ally_info(hero)
		local airlock = find_airlock(hero)
		if airlock and (not (opts and opts.strict) or wants("StandOnPressurePlate") or #rpeers > 0) then
			local ao = Entity.GetAbsOrigin(airlock)
			-- the airlock we came out of: by the stage's first spot as well (v2.4.2 script by another author)
			local is_old_spawn = (not run.in_airlock) and (
				(run.safe and (ao - run.safe):Length2D() < 1100)
				or (run.stage_start_pos and (ao - run.stage_start_pos):Length2D() < 1100))
			local peer_elsewhere = (rpeers[1] and (rpeers[1].pos - ao):Length2D() > 550)
				or (team_c and (team_c - ao):Length2D() > 750)
			if (ao - pos):Length2D() < 1600 and not is_old_spawn and not peer_elsewhere then
				return stand_on_plate(hero)
			end
		end
	end

	-- Re-evaluate active candidate (immediately peel off if a teammate occupies it or it hits a wall!)
	if sready.cur then
		---@type SreadyCand
		local cur = sready.cur
		local d = (cur.pos - pos):Length2D()
		local cur_peers = sready.update_peers(hero, t)
		local taken = (cur.prio < 8.5) and sready.occupied(cur_peers, cur.pos, 96)
		if d < 52 then
			sready.arrived = sready.arrived or t
			if cur.click and not sready.clicked and cur.npc and Entity.IsEntity(cur.npc) and Entity.IsAlive(cur.npc) and t - sready.arrived > 0.45 then
				sready.clicked = true
				talk_to(cur.npc)
			end
		end
		-- a pad that gives no ready mark in 0.95 s isn't one (stall 2.2 s, hold 0.95 s, brawl corner 3.6 s:
		-- were 2.6 / 1.7 / 4.2; from the v2.4.2 script by another author)
		local hit_wall = d > 95 and stalled(pos, cur.pos, 2.2)
		local hold_lim = (opts and opts.brawl and cur.prio <= 2.85) and 3.6 or 0.95
		local expired = (taken and (d > 85 or (sready.arrived and t - sready.arrived > 0.55)))
			or (sready.arrived and t - sready.arrived > hold_lim)
			or hit_wall
		if expired then
			if hit_wall then
				sready.bad_wall = sready.bad_wall or {}
				sready.bad_wall[#sready.bad_wall + 1] = {pos = Vector(cur.pos.x, cur.pos.y, cur.pos.z), until_t = t + 28.0}
				log("sready: skipping behind-wall/stalled start button", string.format("%.0f,%.0f", cur.pos.x, cur.pos.y))
			elseif taken then
				-- Teammate claimed this pad while we stood there: ban it briefly so gather doesn't ping-pong us back into it
				sready.mark_cooldown(cur.pos, 6.5)
				log("sready: yielding start pad (teammate claimed it)", string.format("%.0f,%.0f", cur.pos.x, cur.pos.y))
			end
			sready.tried[#sready.tried + 1] = cur.pos
			sready.cur, sready.arrived, sready.clicked = nil, nil, false
		end
	end

	if not sready.cur then
		local cands, _, _, ready_peers = sready.gather(hero, pos, anchor, opts)
		if #cands == 0 then
			if not (opts and opts.strict) and #sready.tried > 0 then
				-- Reset tried list and loop once in case a teammate freed a pad
				sready.tried = {}
				cands, _, _, ready_peers = sready.gather(hero, pos, anchor, opts)
			end
			if #cands == 0 then
				if not (opts and opts.strict) and t - sready.started > 4 then
					sready.log_once(hero, pos, ready_peers)
				end
				return false
			end
		end
		if t - sready.started > 4 then sready.log_once(hero, pos, ready_peers) end
		sready.cur = cands[1]
		sready.arrived, sready.clicked = nil, false
	end

	set_task("sideshow", label .. ": start button")
	---@type SreadyCand
	local cur = sready.cur
	local cur_d = (cur.pos - pos):Length2D()
	if cur.click and cur.npc and Entity.IsEntity(cur.npc) and Entity.IsAlive(cur.npc) and cur_d < 190 then
		talk_to(cur.npc)
	elseif cur_d <= 26 then
		-- Standing squarely on the exact center of the start pad
		return true
	elseif cur_d <= 135 then
		move_to(cur.pos, false)
	else
		walk_to(cur.pos)
	end
	return true
end

-- No start button found yet (still at the doorway, the pads in the fog, teammates running on ahead): walk
-- on into the room instead of standing there - to the ready teammates, else the teammate furthest on from
-- where the stage began, else the mode's landmark (opts.fallback_pos), the map hint, the arrow or the
-- teammates' middle. Never to the entrance's own pads. From the v2.4.2 script by another author (its last
-- step, exploring the corridor, is left out: ours explores only in the backstage). False: nowhere to go.
function sready.advance_into_room(hero, label, opts)
	-- only before the start: once the exit is open the brain walks the hero out
	if backstage_open() or run.in_airlock then return false end
	local pos = Entity.GetAbsOrigin(hero)
	local peers, ready_peers = sready.update_peers(hero, now(), opts)
	local rope_from_old = (opts and opts.rope) and run.stage_start_pos ~= nil and plates.is_old_point(run.stage_start_pos, 650)
	local start_p = (not run.in_airlock and not backstage_open() and (not (opts and opts.rope) or rope_from_old)) and sready.old_entrance() or nil
	local my_from_start = start_p and (pos - start_p):Length2D() or 0
	local function is_old(pt)
		if not pt then return true end
		if start_p and (pt - start_p):Length2D() < 560 then return true end
		return plates.is_old_point(pt, start_p and 520 or 320)
	end
	local dest
	-- 1) the ready teammates' middle, even with their neighbouring pads still in the fog
	local sx, sy, sz, cnt = 0, 0, 0, 0
	for _, rp in ipairs(ready_peers) do
		if not is_old(rp.pos) then sx, sy, sz, cnt = sx + rp.pos.x, sy + rp.pos.y, sz + rp.pos.z, cnt + 1 end
	end
	if cnt > 0 then
		local c = Vector(sx / cnt, sy / cnt, sz / cnt)
		if (c - pos):Length2D() > 220 then dest = c end
	end
	-- 2) the teammate furthest on into the room
	if not dest then
		local best_score = -1
		for _, pe in ipairs(peers) do
			if not is_old(pe.pos) then
				local d_me = (pe.pos - pos):Length2D()
				local d_st = start_p and (pe.pos - start_p):Length2D() or d_me
				local ahead = (not start_p and d_me > 260) or (start_p ~= nil and d_st > my_from_start + 200 and d_me > 220)
				if ahead and d_me < 4800 and d_st > best_score and plates.near_path_ok(pos, pe.pos, 160) then
					dest, best_score = pe.pos, d_st
				end
			end
		end
	end
	-- 3) a landmark
	if not dest then
		for _, cand in ipairs({opts and opts.fallback_pos or false, hint_spot(hero) or false, run.arrow or false,
			spot.arena_center(hero, pos) or false}) do
			if cand and not is_old(cand) and (cand - pos):Length2D() > 260 and plates.near_path_ok(pos, cand, 160) then
				dest = cand
				break
			end
		end
	end
	if not dest then return false end
	set_task("sideshow", label .. ": into room")
	walk_to(dest, false)
	return true
end

-- The "stand on the plate" task with no button in sight (the 4-button start of the stage before the boss,
-- its pads deeper in the fog): on into the room - the map hint, the arrow, the exit marker or the teammates'
-- middle - until they come into sight; never back to where the stage began. From the v2.4.2 script by
-- another author. False: nowhere to go.
function plates.walk_into_fog(hero, pos)
	if run.in_airlock or backstage_open() then return false end
	for _, fwd in ipairs({hint_spot(hero) or false, run.arrow or false, exit_spot(hero, true) or false,
		spot.arena_center(hero, pos) or false}) do
		if fwd and (fwd - pos):Length2D() > 260
			and not (sready.old_entrance() and (fwd - sready.old_entrance()):Length2D() < 560) then
			set_task("plate_go")
			walk_to(fwd, false)
			return true
		end
	end
	return false
end

-- Before the start: stand on a start pad until the mode says we're ready. Uses learned offset first,
-- then ready teammates / row extrapolation / nearby props so we never stall on the first run.
-- Teammates already on their ropes while we are not: the walk has started without us (the timer ran
-- out), and there is no start button left to find. In the first test the hero went on searching.
local function rope_setup(hero, pos)
	if not NPC.HasModifier(hero, ROPE_READY) then
		-- A teammate carries the walking mark from the moment it steps on its start pad (fourth test,
		-- 2026-12-09: with this check as it was, the hero stopped looking for its own pad 3 s into the prep
		-- and stood through all 45 s of it, teammates pinging). Walking is having moved 300 along the rope
		-- from where the mark was first seen.
		rope.walk_from = rope.walk_from or {}
		for _, ally in ipairs(Heroes.GetAll()) do
			if ally ~= hero and Entity.IsAlive(ally) and Entity.GetTeamNum(ally) == Entity.GetTeamNum(hero)
				and NPC.HasModifier(ally, ROPE_WALKING) then
				local idx, ap = Entity.GetIndex(ally), Entity.GetAbsOrigin(ally)
				local from = rope.walk_from[idx]
				if not from then
					rope.walk_from[idx] = ap
				elseif (ap - from):Length2D() > 300 then
					set_task("sideshow", "balance act: started without us")
					return true
				end
			end
		end
	end
	if NPC.HasModifier(hero, ROPE_READY) then
		if rope.logic and not rope_pad_offset then
			rope_pad_offset = pos - rope.logic
		end
		if not rope.ready_logged then
			rope.ready_logged = true
			log("rope ready at", string.format("%.0f,%.0f", pos.x, pos.y))
		end
		set_task("sideshow", "balance act: ready")
		return true
	end
	if rope.logic == nil then
		local npc = nearest_npc(hero, function(name) return name == "npc_dota_dark_carnival_tight_rope" end)
		rope.logic = npc and Entity.GetAbsOrigin(npc) or false
		log("rope logic unit", rope.logic and string.format("%.0f,%.0f", rope.logic.x, rope.logic.y) or "not found",
			"hero at", string.format("%.0f,%.0f", pos.x, pos.y))
	end
	if not rope.surveyed and ui.debug:Get() then
		rope.surveyed = true
		local count, near = {}, {}
		for _, e in ipairs(Entities.GetAll()) do
			local class = Entity.GetClassName(e) or "?"
			local o = Entity.GetAbsOrigin(e)
			local d = (o - pos):Length2D()
			if d < 3000 then
				count[class] = (count[class] or 0) + 1
				if not near[class] or d < near[class].d then near[class] = {d = d, p = o} end
			end
		end
		for class, n in pairs(count) do
			log("rope survey", class, n, string.format("nearest %.0f,%.0f", near[class].p.x, near[class].p.y))
		end
	end
	local anchor = rope.logic and (rope_pad_offset and rope.logic + rope_pad_offset or rope.logic) or nil
	if sready.step(hero, "balance act", anchor, {rope = true, quad_ok = true}) then return true end
	-- the pads still out of sight: on into the room, toward the rope's logic unit if nothing better (v2.4.2)
	if sready.advance_into_room(hero, "balance act", {rope = true, fallback_pos = anchor}) then return true end
	set_task("sideshow", "balance act")
	return true
end

local function tight_rope(hero)
	local t = now()
	if run.rope_fresh then
		run.rope_fresh = false
		rope.axis, rope.daggers, rope.logic, rope.surveyed, rope.start_seen = nil, {}, nil, false, nil
		rope.exit_seen, rope.ready_logged, rope.on_since, rope.walk_from = nil, false, nil, nil
		rope.curtain_open, rope.ready_pos, rope.ready_last_t, rope.prev_scan_pos, rope.enter_since = false, nil, nil, nil, nil
	end
	-- (the curtain's state is this round's: a new encounter starts it closed)
	if rope.enc_at ~= run.encounter_at then
		rope.enc_at = run.encounter_at
		rope.curtain_open, rope.ready_pos, rope.ready_last_t, rope.prev_scan_pos, rope.enter_since = false, nil, nil, nil, nil
	end
	local pos = Entity.GetAbsOrigin(hero)
	local on_rope = NPC.HasModifier(hero, ROPE_WALKING)
	if on_rope and not rope.start_seen then
		rope.start_seen = pos
		rope.curtain_open = true
		log("rope walk starts at", string.format("%.0f,%.0f", pos.x, pos.y))
	end
	local jump = shared.hero_spell(hero, "dark_carnival_tight_rope_jump")
	local shield = shared.hero_spell(hero, "dark_carnival_tight_rope_shield")
	-- The curtain is open - the walk has begun - by signs other than our own walking mark (from the v2.4.2/2.4.3
	-- script by another author): the rope's jump or shield shows on our bar, the hero was moved more than 160
	-- between two looks (put on the rope), our ready mark went while we stood alone on our pad, or a teammate
	-- went 340 further toward the rope's logic unit than our pad. Until then the hero looked for start pads,
	-- and after a missed start it stood at them. (A teammate's walking mark is no sign: it has it on its pad.)
	if not rope.curtain_open then
		local has_rope_ab = (jump and not Ability.IsHidden(jump)) or (shield and not Ability.IsHidden(shield))
		local jumped_out = rope.prev_scan_pos ~= nil and (pos - rope.prev_scan_pos):Length2D() > 160
		local ready = NPC.HasModifier(hero, ROPE_READY)
		local team = Entity.GetTeamNum(hero)
		if ready then
			local alone = true
			for _, a in ipairs(Heroes.GetAll()) do
				if a ~= hero and Entity.IsAlive(a) and Entity.GetTeamNum(a) == team and not NPC.IsIllusion(a)
					and (Entity.GetAbsOrigin(a) - pos):Length2D() < 115 then
					alone = false
					break
				end
			end
			if alone then rope.ready_pos, rope.ready_last_t = pos, t end
		end
		local why
		if has_rope_ab then why = "rope ability"
		elseif jumped_out then why = "moved onto it"
		elseif not ready and rope.ready_pos and (pos - rope.ready_pos):Length2D() <= 120 and t - (rope.ready_last_t or -99) <= 2.5 then
			why = "ready mark dropped on the pad"
		elseif rope.ready_pos and rope.logic then
			for _, a in ipairs(Heroes.GetAll()) do
				if a ~= hero and Entity.IsAlive(a) and Entity.GetTeamNum(a) == team and not NPC.IsIllusion(a)
					and (Entity.GetAbsOrigin(a) - rope.logic):Length2D() + 340 < (rope.ready_pos - rope.logic):Length2D() then
					why = "a teammate went past the start"
					break
				end
			end
		end
		if why then
			rope.curtain_open = true
			log("rope curtain open:", why)
		end
	end
	rope.prev_scan_pos = pos
	-- what the mode puts on us, logged once each
	if ui.debug:Get() and t >= rope.next_log then
		rope.next_log = t + 2
		for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
			local name = Modifier.GetName(m) or ""
			if not rope.logged[name] then rope.logged[name] = true log("rope modifier", name) end
		end
		for _, ab in ipairs({jump, shield}) do
			if ab and not rope.logged[ab] then
				rope.logged[ab] = true
				log("rope ability", Ability.GetName(ab), "flags", Ability.GetBehavior(ab, true) or 0)
			end
		end
	end
	for h, d in pairs(rope.daggers) do
		if t - d.t > d.life then rope.daggers[h] = nil end
	end
	-- fallen: the mode puts us back on the rope by itself
	for _, m in ipairs(ROPE_DOWN) do
		if NPC.HasModifier(hero, m) then
			rope.curtain_open = true
			set_task("sideshow", "balance act: fell")
			return true
		end
	end
	-- mid-hop: orders would cut it short
	if NPC.HasModifier(hero, "modifier_dark_carnival_tight_rope_jump") then return true end
	local exit = exit_spot(hero)
	if exit and not rope.exit_seen then rope.exit_seen = t end
	if not on_rope then
		-- the way backstage open: the stage's own step takes the hero there (with no exit marker read, the
		-- walk "to the exit" below stood still; from the v2.4.2/2.4.3 script by another author)
		if backstage_open() then return false end
		-- the walk is over ("Escape!"): an ordinary walk out
		if rope.start_seen then
			set_task("sideshow", "balance act: to the exit")
			if exit and (exit - pos):Length2D() > 150 then walk_to(exit) end
			return true
		end
		-- The curtain open and we not on the rope (a start missed): on through the curtain onto the rope, the
		-- way the exit, the rope's logic unit, a hint or the arrow lies (snapped to the map's axes), a step of
		-- 420 at a time; stuck for 1.4 s or 2.5 s on, straight to that point (from the same script)
		if rope.curtain_open then
			rope.enter_since = rope.enter_since or t
			local goal = exit or rope.logic or hint_spot(hero) or run.arrow or spot.arena_center(hero, pos)
			if not rope.axis and goal then
				local dx, dy = goal.x - pos.x, goal.y - pos.y
				if math.abs(dx) > 40 or math.abs(dy) > 40 then
					if math.abs(dx) >= math.abs(dy) then rope.axis = {x = dx > 0 and 1 or -1, y = 0}
					else rope.axis = {x = 0, y = dy > 0 and 1 or -1} end
				end
			end
			set_task("sideshow", "balance act: onto rope")
			if rope.axis then
				local ahead = Vector(pos.x + rope.axis.x * 420, pos.y + rope.axis.y * 420, pos.z)
				if goal and (stalled(pos, ahead, 1.4) or t - rope.enter_since > 2.5) then
					walk_to(goal, false)
				else
					move_to(ahead, false)
				end
			elseif goal then
				walk_to(goal, false)
			end
			return true
		end
		-- Stay on the green start pad until the walk actually starts (rope.start_seen)!
		-- Previously `t - rope.exit_seen < 6` made the bot walk off the ready pad after 6s while waiting for teammates.
		return rope_setup(hero, pos)
	end
	if rope.start_seen and not rope_pad_offset and rope.logic then
		rope_pad_offset = rope.start_seen - rope.logic
		log("rope pad learned", string.format("%.0f,%.0f from the logic unit", rope_pad_offset.x, rope_pad_offset.y))
	end
	-- Coordinate with Umbrella's built-in Tightrope Helper when enabled: let it walk/dodge while moving,
	-- and step in automatically only if the hero stalls > 2.2s. Only while the helper is seen giving
	-- orders: in the first test its script failed on every frame of the walk, and waiting on it left
	-- the hero to the daggers (our hop and shield below never ran).
	local helper_working = t - (ext.foreign_at.dark_carnival_tightrope or -99) < 1.5
	if helper_working and ext.umb_minigame_on("rope") then
		if not side.rope_last_pos or (pos - side.rope_last_pos):Length2D() > 18 then
			side.rope_last_pos = pos
			side.rope_still_since = t
		end
		if t - (side.rope_still_since or t) < 2.2 then
			set_task("sideshow", "balance act (umbrella)")
			return true
		end
	end
	-- along the rope toward the exit marker, fixed for the whole walk and snapped to the map axis:
	-- a few degrees of drift over a long walk is a fall
	if not rope.axis and exit then
		local dx, dy = exit.x - pos.x, exit.y - pos.y
		if math.abs(dx) >= math.abs(dy) then rope.axis = {x = dx > 0 and 1 or -1, y = 0}
		else rope.axis = {x = 0, y = dy > 0 and 1 or -1} end
		log("rope axis", rope.axis.x, rope.axis.y)
	elseif not rope.axis and rope.on_since and t - rope.on_since >= 1.2 then
		local ok_r, fwd = pcall(function() return Entity.GetRotation(hero):GetForward() end)
		if ok_r and fwd and (math.abs(fwd.x) > 0.1 or math.abs(fwd.y) > 0.1) then
			if math.abs(fwd.x) >= math.abs(fwd.y) then rope.axis = {x = fwd.x > 0 and 1 or -1, y = 0}
			else rope.axis = {x = 0, y = fwd.y > 0 and 1 or -1} end
			log("rope axis (fwd fallback)", rope.axis.x, rope.axis.y)
		end
	end
	rope.on_since = rope.on_since or t
	if not rope.axis then
		set_task("sideshow", "balance act")
		return true
	end
	local ax, ay = rope.axis.x, rope.axis.y
	local nx, ny = -ay, ax
	if jump or shield then
		local eta = dagger_eta(pos, 0, nx, ny, t)
		-- (the shield from 1.6 s, the hop only in the last 0.9: from the v2.4.2/2.4.3 script by another author; the
		-- shield lasts 2 s, npc_abilities_event_rounds.txt)
		if eta and eta < 1.6 then
			if jump and eta < 0.9 and Ability.IsCastable(jump, NPC.GetMana(hero)) then
				-- the neighbour with nothing coming (or the latest arrival); try both sides
				local best_off, best_eta
				for _, off in ipairs({ROPE_GAP, -ROPE_GAP}) do
					local e = dagger_eta(pos, off, nx, ny, t) or math.huge
					if not best_eta or e > best_eta then best_off, best_eta = off, e end
				end
				if best_eta > eta + 0.4 then
					rope_cast(hero, jump, pos.x + nx * best_off, pos.y + ny * best_off)
					log("rope hop", string.format("dagger in %.1fs", eta))
					run.next_order = t + 0.25
					return true
				end
			end
			if shield and Ability.IsCastable(shield, NPC.GetMana(hero)) then
				rope_cast(hero, shield, pos.x, pos.y)
				log("rope shield", string.format("dagger in %.1fs", eta))
				run.next_order = t + 0.2
				return true
			end
		end
	end
	set_task("sideshow", "balance act")
	-- a step ahead on our own line, so the walk never drifts off the rope
	move_to(Vector(pos.x + ax * 400, pos.y + ay * 400, pos.z), false)
	return true
end

function selfplay.OnLinearProjectileCreate(data)
	if not ui.enable:Get() or not in_mode() then return end
	local enc = run.encounter or ""
	if not enc:find("^bonus_") or enc == "bonus_player_battle" then return end
	local name = (data and (data.fullName or data.name) or ""):lower()
	-- Event pickups, wind gusts, consumables and rolling_globe_drop effects also travel as linear projectiles!
	if side_is_reward_fx(name) or name:find("wind", 1, true) or name:find("confetti", 1, true)
		or name:find("balloon", 1, true) or name:find("firework", 1, true) or name:find("gold", 1, true)
		or name:find("bag", 1, true) or name:find("xp", 1, true) or name:find("drop", 1, true)
		or name:find("unicycle", 1, true) then
		return
	end
	local o, v = data.origin, data.velocity
	if not o or not v then return end
	local speed = math.sqrt(v.x * v.x + v.y * v.y)
	if speed < 50 then return end
	local distance = (data.distance and data.distance > 0) and data.distance or 3000
	local entry = {x = o.x, y = o.y, vx = v.x, vy = v.y, t = now(), life = distance / speed}
	if enc == "bonus_tight_rope" then
		if not rope.logged[name] then rope.logged[name] = true log("rope projectile", name) end
		rope.daggers[data.handle or #rope.daggers + 1] = entry
	elseif enc:find("globe", 1, true) then
		-- In Rolling Globe only dodge projectiles that look like real hazards (never own/ally/reward effects)
		local hazard = name ~= "" and side.is_hazard_str(name)
		side.seen_proj = side.seen_proj or {}
		if not side.seen_proj[name] then
			side.seen_proj[name] = true
			log("globe projectile", name ~= "" and name or "?", hazard and "hazard" or "ignored", string.format("speed %.0f", speed))
		end
		if not hazard then return end
		side.projs[data.handle or (#side.projs + 1)] = entry
	else
		side.projs[data.handle or (#side.projs + 1)] = entry
	end
end

function selfplay.OnLinearProjectileDestroy(data)
	if data and data.handle then
		rope.daggers[data.handle] = nil
		side.projs[data.handle] = nil
	end
end

-- Hero Cannonball: the cannons are scenery, not units, so where they stand is learned from the heroes
-- sitting in them (they hold the fire spell and stand still) and kept between runs in Config
-- dc_shared/cannon_spots (the stage rooms are parts of the same map). In the second test (2026-12-08) the
-- start-pad search found no cannon, took the airlock's own plate for a start pad and walked the hero into
-- the airlock wall until the player took over; the hero's cannon was 2600 away.
function side.cannon_spots()
	if not side.cannons then
		side.cannons = {}
		for x, y in Config.ReadString("dc_shared", "cannon_spots", ""):gmatch("(-?%d+),(-?%d+)") do
			side.cannons[#side.cannons + 1] = {x = tonumber(x), y = tonumber(y)}
		end
	end
	return side.cannons
end

function side.cannon_heroes(hero)
	local out = {}
	for _, h in ipairs(Heroes.GetAll()) do
		if Entity.IsAlive(h) and not NPC.IsIllusion(h) and Entity.GetTeamNum(h) == Entity.GetTeamNum(hero)
			and NPC.GetAbility(h, "dark_carnival_hero_cannonball_fire") then
			out[#out + 1] = h
		end
	end
	return out
end

function side.learn_cannons(hero)
	local t = now()
	if t < (side.cannon_scan_at or 0) then return end
	side.cannon_scan_at = t + 0.5
	local spots, seen, added = side.cannon_spots(), side.cannon_seen or {}, false
	local next_seen = {}
	for _, h in ipairs(side.cannon_heroes(hero)) do
		local p, idx = Entity.GetAbsOrigin(h), Entity.GetIndex(h)
		local was = seen[idx]
		-- standing still across two looks: in the cannon, not flying out of it
		if was and fight.dist(p.x, p.y, was.x, was.y) < 30 then
			local known = false
			for _, s in ipairs(spots) do
				if fight.dist(p.x, p.y, s.x, s.y) < 200 then known = true break end
			end
			if not known and #spots < 16 then
				spots[#spots + 1] = {x = math.floor(p.x + 0.5), y = math.floor(p.y + 0.5)}
				added = true
			end
		end
		next_seen[idx] = {x = p.x, y = p.y}
		-- who has sat in a cannon this round (one standing about at the entrance never lands anywhere)
		if side.cannon_gun_enc ~= run.encounter_at or not side.cannon_gunners then
			side.cannon_gun_enc, side.cannon_gunners = run.encounter_at, {}
		end
		side.cannon_gunners[idx] = true
	end
	-- Once the round is on, a hero of ours that has been in a cannon and now stands still without the
	-- spell, away from the cannons, has landed: where it aimed (side.cannon_blind shoots beside such spots
	-- when it finds no target itself)
	if side.cannon_enc ~= nil and side.cannon_enc == run.encounter_at and side.cannon_gunners then
		local land = side.cannon_land or {}
		for _, h in ipairs(Heroes.GetAll()) do
			if Entity.IsAlive(h) and not NPC.IsIllusion(h) and Entity.GetTeamNum(h) == Entity.GetTeamNum(hero)
				and side.cannon_gunners[Entity.GetIndex(h)]
				and not NPC.GetAbility(h, "dark_carnival_hero_cannonball_fire") then
				local p, idx = Entity.GetAbsOrigin(h), Entity.GetIndex(h)
				local was = seen[idx]
				if was and fight.dist(p.x, p.y, was.x, was.y) < 30 then
					local fresh = true
					for _, s in ipairs(spots) do
						if fight.dist(p.x, p.y, s.x, s.y) < 350 then fresh = false break end
					end
					local last = land[#land]
					if fresh and not (last and fight.dist(p.x, p.y, last.x, last.y) < 150) then
						land[#land + 1] = {x = p.x, y = p.y, t = t}
						if #land > 30 then table.remove(land, 1) end
					end
				end
				next_seen[idx] = {x = p.x, y = p.y}
			end
		end
		side.cannon_land = land
	end
	side.cannon_seen = next_seen
	if added then
		local parts = {}
		for _, s in ipairs(spots) do parts[#parts + 1] = s.x .. "," .. s.y end
		Config.WriteString("dc_shared", "cannon_spots", table.concat(parts, ";"))
		log("cannonball: cannon spots learned", #spots)
	end
end

-- Before the first shot: to the nearest known cannon nobody sits in, by the game's route (the way out of
-- the airlock goes round its walls); with none known, toward the teammates already in theirs. A spot that
-- doesn't take us in 3 s is left for 20 s. False when there is nowhere to go.
function side.cannon_walk(hero)
	local t = now()
	local pos = Entity.GetAbsOrigin(hero)
	side.cannon_bad = side.cannon_bad or {}
	local best, bd
	for _, s in ipairs(side.cannon_spots()) do
		local d = fight.dist(pos.x, pos.y, s.x, s.y)
		if d < 4000 and t >= (side.cannon_bad[s.x .. "," .. s.y] or 0) then
			local taken = false
			for _, h in ipairs(Heroes.GetAll()) do
				if h ~= hero and Entity.IsAlive(h) then
					local hp = Entity.GetAbsOrigin(h)
					if fight.dist(hp.x, hp.y, s.x, s.y) < 120 then taken = true break end
				end
			end
			if not taken and (not bd or d < bd) then best, bd = s, d end
		end
	end
	if best then
		local key = best.x .. "," .. best.y
		if bd < 90 then
			if side.cannon_at_key ~= key then side.cannon_at_key, side.cannon_at_t = key, t end
			if t - side.cannon_at_t > 3 then
				side.cannon_bad[key] = t + 20
				side.cannon_at_key = nil
				log("cannonball: no cannon at", key)
			end
		else
			side.cannon_at_key = nil
		end
		set_task("sideshow", "cannonball: to a cannon")
		walk_to(Vector(best.x, best.y, pos.z))
		return true
	end
	local cx, cy, n = 0, 0, 0
	for _, h in ipairs(side.cannon_heroes(hero)) do
		local p = Entity.GetAbsOrigin(h)
		cx, cy, n = cx + p.x, cy + p.y, n + 1
	end
	if n == 0 then side.cannon_anchor = nil return false end
	side.cannon_anchor = Vector(cx / n, cy / n, pos.z)
	if fight.dist(pos.x, pos.y, side.cannon_anchor.x, side.cannon_anchor.y) <= 600 then return false end
	set_task("sideshow", "cannonball: to the cannons")
	walk_to(side.cannon_anchor)
	return true
end

-- What the hero shoots at in Hero Cannonball. [unclear] what the ducks are: in the second test
-- (2026-12-08) no unit with "target" in its name stood within 2500 of the cannon (heroes and one thinker
-- only), so the search by unit name found nothing and the hero fired only while the cheat's own
-- Cannonball Auto Fire did: six shots, then it sat in the cannon. This looks at every entity near the
-- field, a unit or not, by unit name, class name and model name. What an entity is doesn't change, so
-- that is read once per entity; the entity list is gone through once a second, and a look at the
-- targets already known costs one position each. What stands on the field is written to the log once
-- per round (side.cannon_dump), so that a test settles what the ducks are.
side.CANNON_WORDS = {"duck", "target", "bullseye", "balloon", "gallery", "dummy", "pinata", "cannonball"}
side.CANNON_NOT = {"ability", "item", "modifier", "particle", "player", "gamerules", "team", "launcher",
	"event_npc", "shopkeeper", "thinker", "trigger", "info_"}

-- What kind of cannonball target is which. The targets are all one class with no model to read
-- (Entity.GetModelName isn't there in game: all 80 of a round read the same, so every one was worth 4 and
-- the shots went where most of them stood, red ducks included - the user, seventeenth test, 2026-12-09).
-- What a hit was is told by its effect - hero_cannonball_points (a target), ..._points_golden (a golden one:
-- 250 gold) and a land-mine blast (a red duck: "avoid the red ducks", the mode's objective text) - and the
-- target that stood there is remembered by what can be read off it: m_flModelHeight (the class's networked
-- field, client.dll) and how high it is. Hits by anyone teach it. A trait that turns out two ways is no
-- guide ("mixed"). [unclear: whether the kinds differ in those at all: the log line shows it]
function side.cannon_fx_value(nm)
	if nm:find("hero_cannonball_points_golden", 1, true) then return 25 end
	if nm:find("hero_cannonball_points", 1, true) then return 4 end
	if nm:find("land_mine_explode", 1, true) then return -15 end
	return nil
end

function side.cannon_trait(e, o)
	local ok, mh = pcall(Entity.GetField, e, "m_flModelHeight", false)
	local h = (ok and type(mh) == "number") and string.format("h%.0f", mh) or "h?"
	return h .. string.format("/z%d", math.floor((o.z or 0) / 60 + 0.5))
end

function side.cannon_learn(ent, pos, value)
	local known = side.cannon_known
	if not known then return end
	local k
	if ent then
		local ok_i, idx = pcall(Entity.GetIndex, ent)
		k = ok_i and known[idx] or nil
		if k and not k.hit then k = nil end
	end
	if not k and pos then
		local best
		for _, c in pairs(known) do
			if c.hit and c.lx then
				local d = fight.dist(pos.x, pos.y, c.lx, c.ly)
				if d < 260 and (not best or d < best) then k, best = c, d end
			end
		end
	end
	if not (k and k.trait) then return end
	side.cannon_kinds = side.cannon_kinds or {}
	local was = side.cannon_kinds[k.trait]
	if was == nil then
		side.cannon_kinds[k.trait] = value
		log("cannon: learned", k.trait, "=", value)
	elseif was ~= "mixed" and was ~= value then
		side.cannon_kinds[k.trait] = "mixed"
		log("cannon: trait", k.trait, "is no guide (", was, "and", value, ")")
	end
end

function side.cannon_scan(hero, pos, t)
	if side.cannon_scan_enc ~= run.encounter_at or not side.cannon_known then
		-- entity indexes are handed out again: nothing is carried into the next round
		side.cannon_scan_enc, side.cannon_known, side.cannon_live, side.cannon_list_t = run.encounter_at, {}, {}, 0
	end
	if t < (side.cannon_list_t or 0) then return end
	side.cannon_list_t = t + 1.0
	local known, live = side.cannon_known, {}
	for _, e in ipairs(Entities.GetAll()) do
		if e ~= hero and not Entity.IsDormant(e) then
			local o = Entity.GetAbsOrigin(e)
			local d = fight.dist(pos.x, pos.y, o.x, o.y)
			if d > 220 and d < 3600 then
				local idx = Entity.GetIndex(e)
				local k = known[idx]
				if not k or k.e ~= e then
					local is_npc = Entity.IsNPC(e)
					local desc, hit = nil, false
					-- Not a hero, not an ability or an item (the fire spell is called "..._cannonball_fire" and sits
					-- at the map's origin like every ability: the first build of this search shot at 0,0), not a player
					if not (is_npc and NPC.IsHero(e --[[@as CNPC]])) and not Entity.IsAbility(e) and not Entity.IsPlayer(e)
						and not (o.x == 0 and o.y == 0) then
						local ok_n, nm = pcall(is_npc and NPC.GetUnitName or Entity.GetUnitName, e)
						desc = (Entity.GetClassName(e) or ""):lower() .. " " .. ((ok_n and type(nm) == "string") and nm:lower() or "")
							.. " " .. (sready.prop_model(e) or "")
						for _, w in ipairs(side.CANNON_WORDS) do
							if desc:find(w, 1, true) then hit = true break end
						end
						for _, w in ipairs(side.CANNON_NOT) do
							if desc:find(w, 1, true) then hit = false break end
						end
					end
					k = {e = e, npc = is_npc, hit = hit, desc = desc, value = hit and cannon_value(desc) or 0,
						trait = hit and side.cannon_trait(e, o) or nil}
					known[idx] = k
				end
				if k.hit then live[#live + 1] = k end
			end
		end
	end
	side.cannon_live = live
end

---@return table[] targets each {x, y, vx, vy, value}
function side.cannon_targets(hero, pos)
	local t = now()
	side.cannon_scan(hero, pos, t)
	local spots, out = side.cannon_spots(), {}
	for _, k in ipairs(side.cannon_live or {}) do
		local e = k.e
		local there
		if k.npc then there = Entity.IsEntity(e) and Entity.IsAlive(e) else there = Entities.Contains(e) end
		if there and not Entity.IsDormant(e) then
			local o = Entity.GetAbsOrigin(e)
			local at_cannon = false
			for _, s in ipairs(spots) do
				if fight.dist(o.x, o.y, s.x, s.y) < 200 then at_cannon = true break end
			end
			-- (where it was last seen: a hit's effect is matched to it, side.cannon_learn)
			k.lx, k.ly = o.x, o.y
			if not at_cannon then
				-- how it moves, from where it was at least 0.2 s ago (a jump across the field isn't a speed)
				if not k.pt then
					k.px, k.py, k.pt, k.vx, k.vy = o.x, o.y, t, 0, 0
				elseif t - k.pt >= 0.2 then
					local dt = t - k.pt
					local vx, vy = (o.x - k.px) / dt, (o.y - k.py) / dt
					if dt > 1.5 or vx * vx + vy * vy > 1200 * 1200 then vx, vy = 0, 0 end
					k.px, k.py, k.pt, k.vx, k.vy = o.x, o.y, t, vx, vy
				end
				-- what its kind has turned out to be (side.cannon_learn), else what its name says
				local learned = side.cannon_kinds and k.trait and side.cannon_kinds[k.trait]
				out[#out + 1] = {x = o.x, y = o.y, vx = k.vx, vy = k.vy,
					value = type(learned) == "number" and learned or k.value}
			end
		end
	end
	return out
end

-- Once per round, to the cheat's log whether the debug log is on or not: what stands on the field (class,
-- name, model and how many), the ones taken for targets marked with "*".
function side.cannon_dump()
	if side.cannon_dumped == run.encounter_at or not side.cannon_known then return end
	side.cannon_dumped = run.encounter_at
	local counts, marks, keys = {}, {}, {}
	for _, k in pairs(side.cannon_known) do
		if k.desc then
			local key = k.desc:gsub("%S*/", "")
			if not counts[key] then keys[#keys + 1] = key end
			counts[key] = (counts[key] or 0) + 1
			if k.hit then marks[key] = true end
		end
	end
	table.sort(keys, function(a, b)
		if (marks[a] == true) ~= (marks[b] == true) then return marks[a] == true end
		return counts[a] < counts[b]
	end)
	-- the targets by what can be read off them (side.cannon_trait), to see whether their kinds differ in it
	local traits, tkeys = {}, {}
	for _, k in pairs(side.cannon_known) do
		if k.hit and k.trait then
			if not traits[k.trait] then tkeys[#tkeys + 1] = k.trait end
			traits[k.trait] = (traits[k.trait] or 0) + 1
		end
	end
	local tparts = {}
	for _, key in ipairs(tkeys) do tparts[#tparts + 1] = string.format("%s x%d", key, traits[key]) end
	Log.Write("[SelfPlay] cannonball targets by trait: " .. table.concat(tparts, ", "))
	local line, shown = "[SelfPlay] cannonball field:", 0
	for _, key in ipairs(keys) do
		if shown >= 70 then break end
		if marks[key] or counts[key] <= 40 then
			local part = string.format(" %s%dx %s;", marks[key] and "*" or "", counts[key], key)
			if #line + #part > 900 then
				Log.Write(line)
				line = "[SelfPlay] cannonball field (more):"
			end
			line = line .. part
			shown = shown + 1
		end
	end
	Log.Write(line)
end

-- Nothing found to aim at for 2 s: a shot beside where a hero has landed in the last 45 s (they land
-- on what they aimed at, and that one is gone), rather than sitting in the cannon.
function side.cannon_blind(hero, spell)
	local t = now()
	local pts = {}
	for _, p in ipairs(side.cannon_land or {}) do
		if t - p.t < 45 then pts[#pts + 1] = p end
	end
	if #pts == 0 then return false end
	local p = pts[math.random(#pts)]
	local a = math.random() * 2 * math.pi
	local x, y = p.x + math.cos(a) * 260, p.y + math.sin(a) * 260
	Ability.CastPosition(spell, Vector(x, y, Entity.GetAbsOrigin(hero).z), false, ext.enabled(), true, TAG)
	log("cannon blind", string.format("%.0f,%.0f", x, y))
	run.next_order = now() + 0.6
	return true
end

local function sideshow_step(hero)
	scan_field(hero)
	local t = now()
	local name = run.encounter or ""
	local lname = name:lower()

	if lname == "bonus_hero_cannonball" or lname:find("cannon", 1, true) then
		local spell = shared.hero_spell(hero, "dark_carnival_hero_cannonball_fire")
			or side.find_ability_matching(hero, {"cannonball_fire", "cannon_fire"})
		side.learn_cannons(hero)
		-- the targets are followed all round, in flight too: a hit's effect is matched to the one that stood
		-- there (side.cannon_learn), and most hits are seen while the hero isn't in its cannon
		side.cannon_targets(hero, Entity.GetAbsOrigin(hero))
		-- (keyed by when this encounter began: the next cannonball room of the match starts over)
		if spell then side.cannon_enc = run.encounter_at end
		-- The round is over (the exit is open) and we are not in a cannon: back to the brain, which walks the
		-- hero out; "in flight" below held it in the arena for good (from the v2.4.2 script by another author;
		-- side.cannon_done also keeps the brain's start-button fallback off this round's buttons)
		if not spell and backstage_open() then
			side.cannon_done = run.encounter_at
			side.cannon_ready_since = nil
			return false
		end
		if not spell and side.cannon_enc ~= nil and side.cannon_enc == run.encounter_at then
			-- after a shot the game puts the hero back into its cannon by itself: the walks to a "start
			-- button" between shots only pulled it about
			set_task("sideshow", "cannonball: in flight")
			return true
		end
		if spell then
			if not Ability.IsCastable(spell, NPC.GetMana(hero)) then
				side.cannon_ready_since = nil
				set_task("sideshow", "cannonball")
				return true
			end
			side.cannon_ready_since = side.cannon_ready_since or t
			-- (Umbrella's Cannonball Auto Fire seen firing: its shots, ours when it stops - see ext.helper_drives)
			if ext.helper_drives({"cannon"}, now()) then
				set_task("sideshow", "cannonball (umbrella)")
				return true
			end
			-- Our own shot the moment the cannon is ready and there is something to aim at. It used to wait
			-- 1.35 s for Umbrella's Cannonball Auto Fire first, and that one fired six times in a round and
			-- then stopped (second test, 2026-12-08); it still fires if it gets there before us.
			local fired = cannonball(hero, spell)
			side.cannon_dump()
			if fired then
				set_task("sideshow", "cannonball")
				return true
			end
			if t - side.cannon_ready_since > 2.0 and side.cannon_blind(hero, spell) then
				set_task("sideshow", "cannonball (blind)")
				return true
			end
			set_task("sideshow", ext.umb_minigame_on("cannon") and "cannonball (umbrella)" or "cannonball: no target")
			return true
		end
		side.cannon_ready_since = nil
		-- Pre-start phase: to a FREE cannon, then the start-button search around the cannons
		if side.cannon_walk(hero) then return true end
		if sready.step(hero, "cannonball", side.cannon_anchor, {cannon = true, quad_ok = true}) then return true end
		if sready.cannon_hill_fallback(hero, Entity.GetAbsOrigin(hero)) then return true end
		-- nothing in sight yet: on into the room (v2.4.2)
		if sready.advance_into_room(hero, "cannonball", {cannon = true}) then return true end
		set_task("sideshow", "cannonball")
		return true

	elseif lname == "bonus_unicycle_race" or lname:find("unicycle", 1, true) or lname:find("motorcycle", 1, true) or lname:find("bike", 1, true) or lname:find("race", 1, true) then
		if ext.helper_drives({"unicycle", "unicycle_rewards"}, now()) then
			set_task("sideshow", "unicycle (umbrella)")
			return true
		end
		if unicycle(hero) then return true end
		if sready.step(hero, "unicycle", nil, {}) then return true end
		set_task("sideshow", "unicycle")
		return true

	elseif lname == "bonus_rolling_globe" or lname:find("globe", 1, true) or lname:find("balloon", 1, true) or lname:find("ball", 1, true) and not lname:find("cannon", 1, true) then
		if ext.helper_drives({"globe"}, now()) then
			set_task("sideshow", "globe (umbrella)")
			return true
		end
		return rolling_globe(hero)

	elseif lname == "bonus_tight_rope" or lname:find("tight_rope", 1, true) or lname:find("rope", 1, true) then
		return tight_rope(hero)

	elseif lname == "bonus_mystery_box" or lname:find("mystery", 1, true) then
		if ext.helper_drives({"boxes_open"}, now()) then
			set_task("sideshow", "mystery (umbrella)")
			return true
		end
		local hpos = Entity.GetAbsOrigin(hero)
		-- what one round keeps starts over with the next (it used to live until the end of the match: a
		-- second Mystery Box would have begun as "already shuffled")
		if side.mbox_enc ~= run.encounter_at then
			side.mbox_enc = run.encounter_at
			side.mbox_pos, side.mbox_last_move, side.mbox_saw_move, side.mbox_ready_since = nil, nil, nil, nil
			side.mbox_cur, side.mbox_opened, side.mbox_seen_use = nil, nil, run.round_ability_at
			side.mbox_last_click, side.mbox_open_logged = nil, nil
			side.mbox_tries, side.mbox_bad = nil, nil
			side.mbox_saw_spell, side.mbox_spell_charges, side.mbox_mode, side.mbox_spell_gone = false, false, nil, nil
		end
		-- a new shuffle (notice 18): the boxes' tries and "bad" marks of the shuffle before are void (from the
		-- v2.4.2/2.4.3 script by another author)
		if run.mbox_shuffle_at and side.mbox_shuffle_seen ~= run.mbox_shuffle_at then
			side.mbox_shuffle_seen = run.mbox_shuffle_at
			side.mbox_tries, side.mbox_bad = nil, nil
		end
		local has_open = shared.hero_spell(hero, "dark_carnival_mystery_box_open", true)
		local in_box = NPC.HasModifier(hero, "modifier_dark_carnival_mystery_box_in_box")
		local open_ready = has_open and not Ability.IsHidden(has_open) and Ability.IsActivated(has_open)
		-- whether this round gave us the open spell, and whether it counts charges (v2.4.2 script by another author)
		if has_open and open_ready then
			side.mbox_saw_spell, side.mbox_spell_gone = true, nil
			if (Ability.GetCurrentCharges(has_open) or 0) > 0 then side.mbox_spell_charges = true end
		elseif side.mbox_saw_spell then
			side.mbox_spell_gone = side.mbox_spell_gone or t
		end
		-- Count spawned Ringmaster mystery boxes (24 spawn once the minigame actually starts)
		local box_cnt, nearest_closed, nearest_d = 0, nil, math.huge
		-- Which entities are boxes is worked out twice a second (a walk over every entity on the map with
		-- three calls each; it used to run on every think of the whole minigame). Their state and place
		-- are still read on every think.
		local boxes = side.mbox_list
		if not boxes or t >= (side.mbox_list_until or 0) then
			boxes = {}
			local all_ents = Entities.GetAll()
			if type(all_ents) == "table" then
				for _, u in pairs(all_ents) do
					if u and Entity.IsEntity(u) then
						local cn = Entity.GetClassName(u) or ""
						local un = Entity.GetUnitName(u) or ""
						-- (not the hero's own "open the box" ability, which is called ..._mystery_box_open: the hero
						-- spent four clicks on it in the fourth test)
						-- (the client-side class name too, C_DOTA_...: from the v2.4.2 script by another author)
						if (cn == "CDOTA_DarkCarnival_RingmasterBox" or cn == "C_DOTA_DarkCarnival_RingmasterBox"
							or un == "npc_dota_dark_carnival_ringmaster_box"
							or un:lower():find("mystery_box", 1, true)) and not Entity.IsAbility(u) then
							boxes[#boxes + 1] = u
						end
					end
				end
			end
			side.mbox_list, side.mbox_list_until = boxes, t + 0.5
		end
		-- whether the boxes still move: our own watch on their places (after the v2.4 script by another
		-- author), for when the helper's shuffle tracking isn't there
		local any_moved = false
		side.mbox_pos = side.mbox_pos or {}
		do
			for _, u in ipairs(boxes) do
				if Entities.Contains(u) then
					do
						local bp = Entity.GetAbsOrigin(u)
						if bp and (bp - hpos):Length2D() <= 3600 then
							box_cnt = box_cnt + 1
							local st = Entity.GetField(u, "m_nBoxState", false)
							local bidx_scan = Entity.GetIndex(u)
							local prev_bp = side.mbox_pos[bidx_scan]
							if prev_bp and (bp - prev_bp):Length2D() > 14 then any_moved = true end
							side.mbox_pos[bidx_scan] = bp
							local is_bad_b = side.mbox_bad and side.mbox_bad[bidx_scan] and t < side.mbox_bad[bidx_scan]
							if not is_bad_b and (st == nil or (type(st) == "number" and st >= 0 and st < 5)) then
								local bd = (bp - hpos):Length2D()
								if bd < nearest_d then nearest_closed, nearest_d = u, bd end
							end
						end
					end
				end
			end
		end
		if any_moved then
			side.mbox_last_move, side.mbox_saw_move = t, true
		elseif box_cnt >= 8 and not side.mbox_last_move then
			side.mbox_last_move = t
		end
		-- Has the round got going? The shuffle was announced (ui_notification 18 or 7), the boxes have
		-- moved, the open spell is there, or a minute and a quarter has gone by.
		local started = run.mbox_shuffled or run.mbox_picking or side.mbox_saw_move or open_ready or in_box
			or (now() - (run.encounter_at or now()) > 75)
		-- The round is over (the exit is open, or every box went after a shuffle): back to the brain, so
		-- the hero walks out with the team instead of standing in the arena (from the v2.4 script). This
		-- used to be asked after the start-button search, which then ran again in the emptied arena.
		if backstage_open() or (started and not in_box and box_cnt == 0) then
			side.mbox_ready_since = nil
			-- (and the brain's start-button fallback leaves this round's buttons alone: v2.4.2)
			side.mbox_done = run.encounter_at
			return false
		end
		-- Before the start: a FREE start button. The 24 boxes stand there from the first second and the
		-- prep clock is already counting, which this took for the pick phase: the hero walked to the boxes
		-- while the team waited for it on the buttons (third test, 2026-12-09).
		if not started then
			-- What a start button gives and what the buttons are made of are not known yet: the heroes'
			-- modifiers and the props around, once a round (debug), to find out.
			if ui.debug:Get() and side.mbox_marks_logged ~= run.encounter_at and t - (run.encounter_at or t) > 4 then
				side.mbox_marks_logged = run.encounter_at
				for _, h in ipairs(Heroes.GetAll()) do
					if Entity.IsAlive(h) then
						local names = {}
						for _, m in ipairs(NPC.GetModifiers(h) or {}) do names[#names + 1] = Modifier.GetName(m) or "?" end
						log("mystery marks", NPC.GetUnitName(h), table.concat(names, ","))
					end
				end
				local models = {}
				for _, e in ipairs(plates.get_scene_lists()) do
					if Entities.Contains(e) and (Entity.GetAbsOrigin(e) - hpos):Length2D() < 1800 then
						local m = sready.prop_model(e)
						if m then models[m] = (models[m] or 0) + 1 end
					end
				end
				local list = {}
				for m, n in pairs(models) do list[#list + 1] = m:gsub("^models/", "") .. " x" .. n end
				log("mystery props", #list > 0 and table.concat(list, ", ") or "none")
			end
			local relaxed = sready.enc == name and (t - (sready.started or t) > 2.5)
			if sready.step(hero, "mystery", nil, {mystery = true, strict = not relaxed, rect_ok = true, quad_ok = true}) then
				return true
			end
			-- the buttons not in sight yet: on into the room (v2.4.2 script by another author)
			if sready.advance_into_room(hero, "mystery", {mystery = true}) then return true end
			set_task("sideshow", "mystery: before the start")
			return true
		end
		-- Once channelling a box open, never interrupt with stray move orders!
		if NPC.IsChannellingAbility(hero) then
			side.mbox_ready_since = nil
			set_task("sideshow", "mystery opening")
			return true
		end
		-- Active pick phase: ui_notification 7, active countdown timer after spawn, open_ready ability,
		-- the helper's confirmed stop, or our own: the boxes still for 2 s after a shuffle
		local left = phase_left()
		local mb = shared.mbox
		local mb_fresh = mb and mb.at and (t - mb.at < 2.5)
		local helper_still = mb_fresh and mb.locked and mb.last_move and (t - mb.last_move >= 1.5)
		local self_still = box_cnt >= 8 and side.mbox_saw_move and side.mbox_last_move and (t - side.mbox_last_move >= 2.0)
		local pick_phase = open_ready or run.mbox_picking or helper_still or self_still
		if pick_phase and not in_box then
			shared.mbox_pick_phase = shared.mbox_pick_phase or t
			side.mbox_ready_since = side.mbox_ready_since or t
			side.mbox_tries = side.mbox_tries or {}
			side.mbox_bad = side.mbox_bad or {}
			-- Our own opening: the round's ability went off right after an order on the box. The box is
			-- done at once (the hero used to click it three more times before giving it up as
			-- "unresponsive"), and three opened is all the round allows.
			if run.round_ability_at and run.round_ability_at ~= side.mbox_seen_use then
				side.mbox_seen_use = run.round_ability_at
				-- the box clicked last, whether or not it is still the one in hand
				local lc = side.mbox_last_click
				if lc and t - lc.t < 3.0 then
					side.mbox_bad[lc.idx] = t + 120
					side.mbox_opened = (side.mbox_opened or 0) + 1
					-- the kind of click that opened it goes first next time (v2.4.2 script by another author)
					if lc.mode then side.mbox_mode = lc.mode end
					log("mbox opened", lc.label or "?", "number", side.mbox_opened)
					if side.mbox_cur and side.mbox_cur.idx == lc.idx then side.mbox_cur = nil end
					side.mbox_last_click = nil
				end
			end
			-- The round's open spell gone (hidden or deactivated: for 1.6 s, longer than a box takes to open) or
			-- out of charges after we had it: our picks are used up (from the v2.4.2 script by another author)
			local spell_spent = side.mbox_saw_spell and ((side.mbox_spell_gone ~= nil and t - side.mbox_spell_gone >= 1.6)
				or (side.mbox_spell_charges and has_open and (Ability.GetCurrentCharges(has_open) or 0) <= 0))
			if (side.mbox_opened or 0) >= 3 or spell_spent or (run.mbox_picking and type(left) == "number" and left <= 0) then
				set_task("sideshow", "mystery: done")
				return true
			end
			-- Prefer helper's ranked best prize (500g > life > 150g > +3 attr) over arbitrary nearest closed box:
			-- its picks in their order, the first one not opened or given up (v2.4.2: once the first was
			-- gone the hero went to the nearest box instead of the second pick)
			local best_box, best_label
			for _, pk in ipairs((mb_fresh and mb.picks) or {}) do
				local be = pk.entity
				if be and Entity.IsEntity(be) then
					local bst = Entity.GetField(be, "m_nBoxState", false)
					local b_idx = Entity.GetIndex(be)
					if not (t < (side.mbox_bad[b_idx] or 0)) and not (type(bst) == "number" and bst >= 5) then
						best_box, best_label = be, pk.label
						break
					end
				end
			end
			-- The nearest unknown box only when the helper's settings allow one: Open Unknown Boxes is on, or
			-- it has seen no prize at all this round, or it isn't there (v2.4.2)
			if not best_box and mb_fresh and mb.saw_any_label and not mb.open_unknown then nearest_closed = nil end
			-- One box at a time, kept until it is opened, gone, given up or 9 s have passed. The helper's
			-- best pick changes with where the hero stands, and following it think by think the hero
			-- walked between two boxes 1400 apart for ten of the round's 24 seconds.
			local cur = side.mbox_cur
			if cur then
				local there = Entities.Contains(cur.ent)
				local cst = there and Entity.GetField(cur.ent, "m_nBoxState", false)
				if not there or t < (side.mbox_bad[cur.idx] or 0) or (type(cst) == "number" and cst >= 5) then
					cur = nil
				elseif t - cur.since > 9 then
					side.mbox_bad[cur.idx] = t + 10.0
					log("mbox giving up on a box", cur.idx)
					cur = nil
				end
			end
			if not cur then
				local pick = best_box or nearest_closed
				-- (the nearest closed box was found before this think's "opened": not that one again)
				if pick and t < (side.mbox_bad[Entity.GetIndex(pick)] or 0) then pick = best_box end
				if pick then
					cur = {ent = pick, idx = Entity.GetIndex(pick), since = t, label = (pick == best_box and best_label) or "nearest"}
				end
			end
			side.mbox_cur = cur
			local target_box = cur and cur.ent
			-- A box takes about 0.8 s to open after the click (the round-ability event follows the order by
			-- 0.4-0.8 s in the logs), and the next order cuts it short: clicking every 0.7 s, the hero left
			-- four boxes in a row as "unresponsive" (fourth test). One click, then 1.5 s for it to work.
			if target_box and cur and cur.clicked and t - cur.clicked < 1.5 then
				set_task("sideshow", "mystery opening")
				return true
			end
			if target_box and (t - side.mbox_ready_since >= 0.6) then
				local bpos = Entity.GetAbsOrigin(target_box)
				local bd = bpos and (bpos - hpos):Length2D() or 9999
				local tidx = Entity.GetIndex(target_box)
				-- The box is opened by casting dark_carnival_mystery_box_open on it: a HIDDEN unit-target ability
				-- with "IsCastableWhileHidden" "1", range 200 and a 1 s channel (npc_abilities_event_rounds.txt);
				-- the game's right-click on a box does exactly that. It was only cast while visible, so never:
				-- the move and attack orders below open nothing, and in the tenth test every box that opened
				-- was the user's own click (the bot took the credit). Hidden or not, then; walk to it first,
				-- since a cast from afar is a walk the next order cancels.
				local can_open = has_open and Ability.IsActivated(has_open)
					and (Ability.IsCastable(has_open, NPC.GetMana(hero)) or (Ability.GetCooldown(has_open) or 0) <= 0)
				if has_open and not side.mbox_open_logged then
					side.mbox_open_logged = true
					log("mbox open ability: hidden", tostring(Ability.IsHidden(has_open)), "activated", tostring(Ability.IsActivated(has_open)),
						"castable", tostring(Ability.IsCastable(has_open, NPC.GetMana(hero))), "cooldown", tostring(Ability.GetCooldown(has_open)))
				end
				if has_open and Ability.IsActivated(has_open) and (Ability.GetCooldown(has_open) or 0) > 0 then
					-- the open spell is cooling down: wait for it, no right-clicks meanwhile (v2.4.2 script by
					-- another author; they went out below and counted the box as unresponsive)
					set_task("sideshow", "mystery pick")
					return true
				elseif can_open and bd > 200 then
					walk_to(bpos)
					set_task("sideshow", "mystery pick")
					return true
				elseif can_open then
					fight.mark(has_open)
					Ability.CastTarget(has_open, target_box, false, false, false, TAG)
					if cur then cur.clicked = t end
					side.mbox_last_click = {idx = tidx, t = t, label = cur and cur.label, mode = "spell"}
					log("mbox open spell", (cur and cur.label) or "nearest")
					side.mbox_tries[tidx] = (side.mbox_tries[tidx] or 0) + 1
					if side.mbox_tries[tidx] >= 4 then
						side.mbox_bad[tidx] = t + 10.0
						side.mbox_tries[tidx] = 0
					end
					side.mbox_ready_since = t - 0.1
				elseif bd > 220 then
					walk_to(bpos)
					set_task("sideshow", "mystery pick")
					return true
				else
					-- Act 2 opens Ringmaster boxes via right-click: a move-to-target and an attack order by turns
					-- (the v2.4 script found only the attack order opens them; not seen in our logs yet)
					-- (the kind that opened a box this round goes first: side.mbox_mode, v2.4.2)
					local first_attack = side.mbox_mode ~= "move"
					local by_attack = ((side.mbox_tries[tidx] or 0) % 2 == 0) == first_attack
					order(by_attack and ORDER.DOTA_UNIT_ORDER_ATTACK_TARGET or ORDER.DOTA_UNIT_ORDER_MOVE_TO_TARGET, target_box)
					if cur then cur.clicked = t end
					side.mbox_last_click = {idx = tidx, t = t, label = cur and cur.label, mode = by_attack and "attack" or "move"}
					log("mbox open interact", (cur and cur.label) or "nearest")
					side.mbox_tries[tidx] = (side.mbox_tries[tidx] or 0) + 1
					if side.mbox_tries[tidx] >= 4 then
						side.mbox_bad[tidx] = t + 10.0
						side.mbox_tries[tidx] = 0
						log("mbox skipping unresponsive box", tidx)
					end
					side.mbox_ready_since = t - 0.1
				end
			end
			set_task("sideshow", "mystery pick")
			return true
		else
			side.mbox_ready_since = nil
		end
		set_task("sideshow", "mystery shuffle")
		return true
	end

	-- Any other / future bonus minigame (incl. Big Top Brawl pre-start):
	local pos = Entity.GetAbsOrigin(hero)
	-- 0) Big Top Brawl before the fight starts: a free corner button first (four identical buttons in the
	--    corners of the arena, found by sready.gather's quad detector; after the v2.4 script by another author)
	local brawl_prep = name == "bonus_player_battle" and not fight.brawl
	if brawl_prep and sready.step(hero, "brawl", nil, {rect_ok = true, quad_ok = true, brawl = true}) then return true end
	-- the corner buttons not in sight yet: on into the arena (v2.4.2 script by another author)
	if brawl_prep and not sready.has_ready_mod(hero, {brawl = true}) and sready.advance_into_room(hero, "brawl", {brawl = true}) then
		return true
	end
	-- 1) Active enemies -> hand back to combat logic (`return false`)
	if #fight.enemies(hero, pos, 3000) > 0 then return false end
	-- 2) Collect visible rewards & dodge bombs using the rolling_globe controller if pickups/hazards exist
	local rewards, hazards = side.scan_pickups_and_hazards(hero, pos, 2000)
	if #rewards > 0 or #hazards > 0 then
		return rolling_globe(hero)
	end
	-- 3) Otherwise step onto a FREE start button / plate so teammates never wait out the full timer
	local short = (name ~= "" and name or "bonus"):gsub("^bonus_", ""):gsub("_", " ")
	if sready.step(hero, short, nil, {rect_ok = true, quad_ok = true}) then return true end
	-- 4) still at the doorway of a room we don't know, nothing found: on into it, so its start buttons come
	--    into sight (v2.4.2 script by another author)
	if sready.advance_into_room(hero, short, {}) then return true end
	return false
end
--#endregion

scope.sideshow_step = sideshow_step
scope.sready = sready
scope.side = side
end
