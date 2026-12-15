return function(scope)
local hb, optional, fight, dist = scope.hb, scope.optional, scope.fight, scope.dist
local origin, mark, sent, MUTED = scope.origin, scope.mark, scope.sent, scope.MUTED
local HEXED, __hero_channel_like, SILENCED, ready = scope.HEXED, scope.__hero_channel_like, scope.SILENCED, scope.ready
local has, B_NO_TARGET, B_POINT, TEAM_FRIENDLY_BIT = scope.has, scope.B_NO_TARGET, scope.B_POINT, scope.TEAM_FRIENDLY_BIT
local lead, fighting_range = scope.lead, scope.fighting_range

--#region Hero: Arc Warden
-- Dedicated Arc Warden brain + continuous Tempest Double clone controller:
--   * Bulletproof clone detection: NPC.IsTempestDouble + dynamic modifier scan (*tempest_double* / *riftshadow*) + owner/controllability check.
--   * Runs continuously from fight.micro_summons_tick (even while main hero dodges, orb-walks, channels, or is DEAD!).
--   * Magnetic Field (arc_warden_magnetic_field_dc): ALWAYS placed UNDER main hero/allies/clone (never on enemies!),
--     stacking charges with Double Bubble souvenir (item_dark_carnival_relic_double_bubble).
--   * Summon Runes (arc_warden_summon_runes_dc): spawns 2 power runes right next to hero (40u) so plates.grab_nearby_rune
--     instantly picks them up via DOTA_UNIT_ORDER_PICKUP_RUNE; clone can also grab runes near itself if main hero is dead/far!
--   * Flux (arc_warden_flux_dc): heals & buffs critically hurt main hero/ally when needed, else nukes & knocks back around focus!
--   * Clone uses ALL active items (slots 0..5 + neutral slot 16), retargets prio_destroy/bosses immediately, closes range, and kites at low HP.
--   * Souvenirs: Double Bubble, Flux Repulsor, Blastfire Wraith (auto-skips passive Spark Wraith), Attunement Core.

function hb.aw_is_my_double(hero, npc)
	if not npc or npc == hero or not Entity.IsAlive(npc) or Entity.IsDormant(npc) then return false end
	if Entity.GetTeamNum(npc) ~= Entity.GetTeamNum(hero) then return false end
	local un = (NPC.GetUnitName(npc) or ""):lower()
	if not un:find("arc_warden", 1, true) then return false end
	-- 1) Check ownership / player control FIRST so we never try to control a teammate's clone
	local is_mine = false
	local own = Entity.GetOwner(npc)
	if own == hero then
		is_mine = true
	elseif Entity.OwnedBy then
		local ok_o, ob = pcall(Entity.OwnedBy, npc, hero)
		if ok_o and ob then is_mine = true end
	end
	if not is_mine then
		local lp = Players.GetLocal()
		if lp and Entity.IsControllableByPlayer and Player.GetPlayerID then
			local ok_c, ctrl = pcall(Entity.IsControllableByPlayer, npc, Player.GetPlayerID(lp))
			if ok_c and ctrl then is_mine = true end
		end
	end
	if not is_mine and own ~= nil then return false end
	-- 2) Check Tempest Double / Riftshadow / Illusion identity (handles both vanilla & _dc modifiers!)
	if optional.isDouble then
		local ok_td, is_td = pcall(optional.isDouble, npc)
		if ok_td and is_td then return true end
	end
	if NPC.HasModifier(npc, "modifier_arc_warden_tempest_double")
		or NPC.HasModifier(npc, "modifier_arc_warden_tempest_double_dc")
		or NPC.HasModifier(npc, "modifier_item_dark_carnival_relic_riftshadow_crystal") then
		return true
	end
	if NPC.GetModifiers and Modifier and Modifier.GetName then
		local ok_m, mods = pcall(NPC.GetModifiers, npc)
		if ok_m and type(mods) == "table" then
			for i = 1, #mods do
				local ok_n, mn = pcall(Modifier.GetName, mods[i])
				if ok_n and type(mn) == "string" then
					local ml = mn:lower()
					if ml:find("tempest_double", 1, true) or ml:find("riftshadow", 1, true) then
						return true
					end
				end
			end
		end
	end
	-- 3) Any owned/controllable Arc Warden clone that isn't a plain Manta illusion
	if is_mine and not NPC.IsIllusion(npc) then
		return true
	end
	return false
end

-- Check if a point is walkable and free of active boss/AoE hazards
function hb.aw_safe_pt(x, y, z, danger_fn)
	if GridNav and GridNav.IsTraversable then
		local ok_g, trav = pcall(GridNav.IsTraversable, Vector(x, y, z or 0))
		if ok_g and trav == false then return false end
	end
	if danger_fn and (danger_fn(x, y) or 0) > 0.25 then return false end
	return true
end

-- Read Magnetic Field buff status and remaining duration on any unit (handles both vanilla and _dc modifier names)
function hb.aw_mf_info(unit, t)
	if not unit or not Entity.IsAlive(unit) then return false, 0, 0 end
	t = t or GameRules.GetGameTime()
	local best_rem, count = 0, 0
	if NPC.GetModifiers and Modifier and Modifier.GetName then
		local ok_m, mods = pcall(NPC.GetModifiers, unit)
		if ok_m and type(mods) == "table" then
			for i = 1, #mods do
				local m = mods[i]
				local ok_n, mn = pcall(Modifier.GetName, m)
				if ok_n and type(mn) == "string" then
					local ml = mn:lower()
					if ml:find("magnetic_field", 1, true) and not ml:find("thinker", 1, true) then
						count = count + 1
						local die = (Modifier.GetDieTime and Modifier.GetDieTime(m)) or 0
						local rem = die > 0 and math.max(0, die - t) or 1.5
						if rem > best_rem then best_rem = rem end
					end
				end
			end
		end
	elseif NPC.HasModifier(unit, "modifier_arc_warden_magnetic_field_attack_speed") then
		return true, 2.0, 1
	end
	return count > 0, best_rem, count
end

function hb.aw_mf_radius(ab)
	if ab and optional.specialValue then
		for _, k in ipairs({"radius", "aoe_radius"}) do
			local ok_v, v = pcall(optional.specialValue, ab, k)
			if ok_v and type(v) == "number" and v >= 150 and v <= 900 then return v end
		end
	end
	return 325
end

function hb.aw_mf_duration(ab)
	if ab and optional.specialValue then
		for _, k in ipairs({"duration", "field_duration"}) do
			local ok_v, v = pcall(optional.specialValue, ab, k)
			if ok_v and type(v) == "number" and v >= 2.0 and v <= 20.0 then return v end
		end
	end
	return 5.5
end

function hb.aw_has_double_bubble(hero, clone, mf_ab)
	if hero and Entity.IsAlive(hero) and hb.has_mod(hero, "modifier_item_dark_carnival_relic_double_bubble") then
		return true
	end
	if clone and Entity.IsAlive(clone) and hb.has_mod(clone, "modifier_item_dark_carnival_relic_double_bubble") then
		return true
	end
	if mf_ab and Ability.GetCurrentCharges then
		local ok_c, ch = pcall(Ability.GetCurrentCharges, mf_ab)
		if ok_c and type(ch) == "number" and ch >= 2 then return true end
	end
	return false
end

function hb.aw_record_field(x, y, r, dur, t)
	t = t or GameRules.GetGameTime()
	local until_t = t + math.max(2.5, (dur or 5.5) - 0.15)
	hb.aw_fields = hb.aw_fields or {}
	local kept = {}
	for i = 1, #hb.aw_fields do
		local f = hb.aw_fields[i]
		if f and t < f.until_t then kept[#kept + 1] = f end
	end
	kept[#kept + 1] = {x = x, y = y, r = r or 325, until_t = until_t, created = t}
	hb.aw_fields = kept
	hb.aw_mf_cast_t = t
	fight.aw_field = kept[#kept]
end

-- Return freshest active Magnetic Field (preferring one nearest to (px, py) or covering it)
function hb.aw_active_field(px, py, t)
	t = t or GameRules.GetGameTime()
	local fields = hb.aw_fields
	if not fields or #fields == 0 then
		fight.aw_field = nil
		return nil
	end
	local best, best_sc = nil, -1e9
	local alive = {}
	for i = 1, #fields do
		local f = fields[i]
		if f and t < f.until_t then
			alive[#alive + 1] = f
			local d = (px and py) and dist(px, py, f.x, f.y) or 0
			local rem = f.until_t - t
			local sc = rem * 60 - d
			if sc > best_sc then best_sc, best = sc, f end
		end
	end
	hb.aw_fields = alive
	fight.aw_field = best
	return best
end

-- Find all currently alive owned Tempest Doubles for Arc Warden
function hb.aw_find_clones(hero)
	local all_h = fight.heroes()
	local clones, seen_c = {}, {}
	for i = 1, #all_h do
		local c = all_h[i]
		if hb.aw_is_my_double(hero, c) then
			local cid = Entity.GetIndex(c)
			if not seen_c[cid] then seen_c[cid] = true; clones[#clones + 1] = c end
		end
	end
	for _, npc in ipairs(fight.world()) do
		if hb.aw_is_my_double(hero, npc) then
			local cid = Entity.GetIndex(npc)
			if not seen_c[cid] then seen_c[cid] = true; clones[#clones + 1] = npc end
		end
	end
	return clones
end

-- Compute optimal Magnetic Field placement (Max-DPS overlap):
--   1) When both hero and clone are close enough (<= 2*r - 85), center between them so BOTH get full AS + 100% Evasion!
--   2) Slightly shift away from the nearest melee threat (keeping hero/clone inside!) so melee enemies stay OUTSIDE the bubble.
--   3) When kiting, bias ~0.30*r in the retreat direction so the hero stays inside while stepping back.
function hb.aw_best_field_pos(caster, hero, hero_alive, partner, units, rng, rad, kiting, danger_fn)
	local cpos = Entity.GetAbsOrigin(caster)
	local cx, cy, cz = cpos.x, cpos.y, cpos.z
	local ax, ay = cx, cy
	local use_hero = hero_alive and hero ~= nil
	if use_hero then
		ax, ay = origin(hero)
	end
	local bx, by = nil, nil
	if partner and Entity.IsAlive(partner) and partner ~= hero then
		bx, by = origin(partner)
	elseif not use_hero then
		bx, by = nil, nil
	end

	local tx, ty = ax, ay
	local safe_rad = math.max(120, (rad or 325) - 55)
	if bx and by then
		local dhc = dist(ax, ay, bx, by)
		if dhc <= safe_rad * 1.92 then
			-- Cover BOTH hero and clone (weighted 58% toward main hero so main hero has extra breathing room)
			tx = ax * 0.58 + bx * 0.42
			ty = ay * 0.58 + by * 0.42
		elseif caster ~= hero and dist(cx, cy, ax, ay) > rng then
			-- Clone out of range of main hero -> place under clone
			tx, ty = cx, cy
		end
	elseif caster ~= hero and (not use_hero or dist(cx, cy, ax, ay) > rng) then
		tx, ty = cx, cy
	end

	-- Edge-evasion / kite offset: shift slightly away from nearest melee enemy while guaranteeing anchor stays inside!
	local near = units and #units > 0 and fight.nearest(tx, ty, units) or nil
	if near then
		local nd = dist(tx, ty, near.x, near.y)
		if nd > 1 and nd < 560 and (kiting or not near.ranged) then
			local shift = kiting and math.min(115, safe_rad * 0.36) or math.min(75, safe_rad * 0.24)
			local sx, sy = (tx - near.x) / nd, (ty - near.y) / nd
			local cand_x, cand_y = tx + sx * shift, ty + sy * shift
			local anchor_ok = dist(ax, ay, cand_x, cand_y) <= safe_rad
			local partner_ok = (not bx) or (dist(ax, ay, bx, by) > safe_rad * 1.92) or (dist(bx, by, cand_x, cand_y) <= safe_rad + 15)
			if anchor_ok and partner_ok and hb.aw_safe_pt(cand_x, cand_y, cz, danger_fn) then
				tx, ty = cand_x, cand_y
			end
		end
	end

	-- Clamp within cast range of caster
	local dc = dist(cx, cy, tx, ty)
	if rng > 0 and dc > rng - 15 then
		local scale = (rng - 15) / math.max(1, dc)
		tx = cx + (tx - cx) * scale
		ty = cy + (ty - cy) * scale
	end
	return tx, ty, cz
end

function hb.aw_clone_order(player, clone, ord, target, pos, ab, ctx)
	local push = ctx.push == true
	local ok = pcall(Player.PrepareUnitOrders, player, ord, target, pos or Vector(0, 0, 0), ab,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, clone, false, false, push, true, ctx.tag)
	if ok and ab then mark(ab) end
	return ok
end

hb.AW_CLONE_SELF_ITEMS = {
	"item_black_king_bar", "item_satanic", "item_crimson_guard", "item_pipe",
	"item_guardian_greaves", "item_mekansm", "item_manta", "item_shivas_guard",
	"item_blade_mail", "item_bloodstone", "item_phase_boots", "item_buckler",
	"item_boots_of_bearing", "item_dc_boots_of_bearing", "item_ancient_janggo",
	"item_dc_havoc_hammer", "item_havoc_hammer", "item_dc_ogre_seal_totem", "item_ogre_seal_totem",
	"item_dc_trickster_cloak", "item_dc_ofrenda", "item_caduceus", "item_bloodslinger",
	"item_dark_carnival_relic_shukuchi", "item_eternal_shroud",
	"item_silver_edge", "item_invis_sword",
}
hb.AW_CLONE_TOGGLE_ITEMS = {
	"item_armlet", "item_berserkers_sabatons", "item_revenants_brooch",
}
hb.AW_CLONE_TARGET_ITEMS = {
	"item_bloodthorn", "item_orchid", "item_sheepstick", "item_nullifier",
	"item_ethereal_blade", "item_dagon_5", "item_dagon_4", "item_dagon_3", "item_dagon_2", "item_dagon",
	"item_dc_devils_will", "item_rod_of_atos", "item_diffusal_blade", "item_disperser",
}
hb.AW_CLONE_POINT_ITEMS = {
	"item_gungir", "item_veil_of_discord", "item_crellas_crozier", "item_starforge", "item_fallen_sky",
}
hb.AW_DEBUFF_MODS = {
	item_bloodthorn = {"modifier_bloodthorn_debuff", "modifier_orchid_malevolence_debuff"},
	item_orchid = {"modifier_orchid_malevolence_debuff", "modifier_bloodthorn_debuff"},
	item_sheepstick = {"modifier_sheepstick_debuff"},
	item_nullifier = {"modifier_item_nullifier_mute"},
	item_veil_of_discord = {"modifier_item_veil_of_discord_debuff"},
}
-- Items whose exact timing/chaining is exclusively orchestrated by fight.arc_warden_burst_items
-- (prevents generic fight.use_item from self-silencing with MoM before spells or double-stacking clone debuffs!)
hb.AW_MANAGED_ITEMS = {
	item_mask_of_madness = true,
	item_refresher = true,
	item_bloodthorn = true,
	item_orchid = true,
	item_sheepstick = true,
	item_nullifier = true,
	item_veil_of_discord = true,
}

function fight.aw_item_managed(iname)
	return iname ~= nil and hb.AW_MANAGED_ITEMS[iname] == true
end

-- Item-safe readiness check (works for regular, neutral, and custom DC items even if Ability.GetLevel == 0)
function hb.aw_item_ready(unit, it, mana, t)
	if not (it and hb.valid_ab(it)) then return false end
	if Ability.IsHidden and Ability.IsHidden(it) then return false end
	if fight.item_buff_active(unit,it) then return false end
	local idx = Entity.GetIndex(it)
	local last = sent[idx]
	if last then
		local dt = (t or GameRules.GetGameTime()) - last
		if dt < 0 then
			sent[idx] = nil
		elseif dt < 0.42 then
			return false
		end
	end
	return Ability.IsCastable(it, mana)
end

-- Check remaining duration of a debuff modifier list on an enemy (for clean main+clone debuff chaining!)
function hb.aw_debuff_rem(npc, mods, t)
	if not (npc and mods) then return 0 end
	t = t or GameRules.GetGameTime()
	local best = 0
	for i = 1, #mods do
		local m = NPC.GetModifier and NPC.GetModifier(npc, mods[i]) or nil
		if m then
			local die = (Modifier.GetDieTime and Modifier.GetDieTime(m)) or 0
			local rem = die > 0 and math.max(0, die - t) or 1.5
			if rem > best then best = rem end
		elseif NPC.HasModifier(npc, mods[i]) then
			if 1.5 > best then best = 1.5 end
		end
	end
	return best
end

-- Pick best target for a debuff item (chains onto focus when rem <= 0.6s, else picks 2nd best un-debuffed enemy!)
function hb.aw_pick_debuff_target(cx, cy, units, rng, focus, mods, t)
	if focus and focus.npc and dist(cx, cy, focus.x, focus.y) <= rng + 20 then
		if (not mods) or hb.aw_debuff_rem(focus.npc, mods, t) <= 0.60 then
			return focus
		end
	end
	local best, best_sc = nil, -1e9
	for i = 1, #units do
		local u = units[i]
		if u and u.npc and dist(cx, cy, u.x, u.y) <= rng + 20 then
			local rem = mods and hb.aw_debuff_rem(u.npc, mods, t) or 0
			if rem <= 0.60 then
				local sc = (u.big and 500 or 0) + (u.hero and 400 or 0) + (u.weight or 1) * 40 + (u.hp or 0) * 0.02 - dist(cx, cy, u.x, u.y) * 0.1
				if sc > best_sc then best_sc, best = sc, u end
			end
		end
	end
	return best
end

-- Fire up to 3 instant zero-cast-point items per tick on Tempest Double (shields + buffs + debuffs/burst)
function hb.aw_clone_use_items(player, clone, hero, hero_alive, units, focus, ctx, spells_ready_any)
	if NPC.HasState(clone, MUTED) then return 0 end
	local t = GameRules.GetGameTime()
	local cx, cy = origin(clone)
	local cz = Entity.GetAbsOrigin(clone).z
	local chp = Entity.GetHealth(clone) / math.max(1, Entity.GetMaxHealth(clone))
	local cmana = NPC.GetMana(clone) or 0
	local inv = {}
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(clone, slot)
		if it and hb.valid_ab(it) then
			local ok_n, nm = pcall(Ability.GetName, it)
			if ok_n and nm and nm ~= "" then inv[nm] = it end
		end
	end
	local neut = NPC.GetItemByIndex(clone, 16)
	if neut and hb.valid_ab(neut) then
		local ok_n, nm = pcall(Ability.GetName, neut)
		if ok_n and nm and nm ~= "" then inv[nm] = neut end
	end

	local fired = 0
	local max_fire = 3

	-- 0) Clone free DPS toggles (Armlet / Berserker's Sabatons / Revenant's Brooch)
	for i = 1, #hb.AW_CLONE_TOGGLE_ITEMS do
		if fired >= max_fire then break end
		local nm = hb.AW_CLONE_TOGGLE_ITEMS[i]
		local it = inv[nm]
		if it and hb.aw_item_ready(clone, it, cmana, t) and Ability.GetToggleState and not Ability.GetToggleState(it) then
			local ok_t = (nm ~= "item_revenants_brooch") or (cmana >= 120)
			if ok_t and hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TOGGLE, nil, nil, it, ctx) then
				fired = fired + 1
			end
		end
	end

	-- 1) Mjollnir / Solar Crest / Lotus / Pavise / Glimmer / Disperser on main hero (if alive & close) or clone
	for _, sname in ipairs({"item_mjollnir", "item_solar_crest", "item_lotus_orb", "item_pavise", "item_glimmer_cape", "item_disperser"}) do
		if fired >= max_fire then break end
		local it = inv[sname]
		if it and hb.aw_item_ready(clone, it, cmana, t) then
			local rng = hb.ab_range(clone, it, 800)
			local mod = (sname == "item_mjollnir" and "modifier_item_mjollnir_static")
				or (sname == "item_lotus_orb" and "modifier_item_lotus_orb_active")
				or (sname == "item_pavise" and "modifier_item_pavise_shield")
				or (sname == "item_glimmer_cape" and "modifier_item_glimmer_cape_fade")
				or (sname == "item_disperser" and "modifier_item_disperser_movespeed_buff")
				or "modifier_item_solar_crest_armor_addition"
			local main_hp_i = hero_alive and (Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))) or 1
			local need_save_only = (sname == "item_glimmer_cape")
			local tgt = nil
			if hero_alive and not NPC.HasModifier(hero, mod) and ((not need_save_only) or main_hp_i < 0.42) then
				local hx, hy = origin(hero)
				if dist(cx, cy, hx, hy) <= rng then tgt = hero end
			end
			if not tgt and not NPC.HasModifier(clone, mod) and ((not need_save_only) or chp < 0.42) then tgt = clone end
			if tgt and hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, tgt, nil, it, ctx) then
				fired = fired + 1
			end
		end
	end

	-- 2) Instant self/team/AoE items
	for i = 1, #hb.AW_CLONE_SELF_ITEMS do
		if fired >= max_fire then break end
		local nm = hb.AW_CLONE_SELF_ITEMS[i]
		local it = inv[nm]
		if it and hb.aw_item_ready(clone, it, cmana, t) then
			local ok_use = true
			if nm == "item_bloodstone" then ok_use = fight.need_bloodstone(clone,units)
			elseif nm == "item_satanic" then ok_use = chp < 0.78
			elseif nm == "item_black_king_bar" then ok_use = chp < 0.65 or ctx.big or hb.enemies_in(units, cx, cy, 520) >= 3
			elseif nm == "item_shivas_guard" then ok_use = hb.enemies_in(units, cx, cy, 850) >= 1 or ctx.big
			elseif nm == "item_blade_mail" or nm == "item_dc_havoc_hammer" or nm == "item_havoc_hammer" then
				ok_use = hb.enemies_in(units, cx, cy, 420) >= 1
			elseif nm == "item_dark_carnival_relic_shukuchi" then
				ok_use = chp < 0.65 or hb.enemies_in(units, cx, cy, 400) >= 2
			end
			if ok_use and hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, nil, it, ctx) then
				fired = fired + 1
			end
		end
	end

	-- Mask of Madness: ONLY activate after clone's key spells are on CD so MoM self-silence never blocks bubble/runes/flux!
	if fired < max_fire and not spells_ready_any then
		local mom = inv["item_mask_of_madness"]
		if mom and hb.aw_item_ready(clone, mom, cmana, t) and #units >= 1 then
			if hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, nil, mom, ctx) then
				fired = fired + 1
			end
		end
	end

	-- 3) Hurricane Pike peel + instant 4-attack burst when melee dives onto clone
	if fired < max_fire then
		local pike = inv["item_hurricane_pike"]
		if pike and hb.aw_item_ready(clone, pike, cmana, t) then
			local near = fight.nearest(cx, cy, units)
			if near and not near.ranged and dist(cx, cy, near.x, near.y) <= 260 and (chp < 0.72 or near.big) then
				if hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, near.npc, nil, pike, ctx) then
					fired = fired + 1
				end
			end
		end
	end

	-- 4) Point AoE items (Gleipnir / Veil / Crella / Starforge) — chains Veil instead of overlapping!
	for i = 1, #hb.AW_CLONE_POINT_ITEMS do
		if fired >= max_fire then break end
		local nm = hb.AW_CLONE_POINT_ITEMS[i]
		local it = inv[nm]
		if it and hb.aw_item_ready(clone, it, cmana, t) then
			local rng = hb.ab_range(clone, it, 950)
			local skip_veil = (nm == "item_veil_of_discord" and focus and focus.npc
				and hb.aw_debuff_rem(focus.npc, hb.AW_DEBUFF_MODS.item_veil_of_discord, t) > 0.70 and #units <= 2)
			if not skip_veil then
				local x, y, sc, hits = fight.best_circle(cx, cy, units, 420, rng, 0.2, focus)
				if x and (hits >= 1 and (ctx.big or hits >= 2 or sc >= 1.8)) then
					if hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(x, y, cz), it, ctx) then
						fired = fired + 1
					end
				end
			end
		end
	end

	-- 5) Unit-target offensive items (Bloodthorn / Orchid / Hex / Nullifier / Dagon / Ethereal) with smart chaining!
	for i = 1, #hb.AW_CLONE_TARGET_ITEMS do
		if fired >= max_fire then break end
		local nm = hb.AW_CLONE_TARGET_ITEMS[i]
		local it = inv[nm]
		if it and hb.aw_item_ready(clone, it, cmana, t) then
			local rng = hb.ab_range(clone, it, 850)
			local dmods = hb.AW_DEBUFF_MODS[nm]
			local u = hb.aw_pick_debuff_target(cx, cy, units, rng, focus, dmods, t)
			if u and (u.big or u.hero or #units >= 2 or nm:find("dagon", 1, true) or nm == "item_ethereal_blade") then
				if hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, u.npc, nil, it, ctx) then
					fired = fired + 1
				end
			end
		end
	end

	-- 6) Hand of Midas on clone (always free gold/XP!)
	if fired < max_fire then
		local midas = inv["item_hand_of_midas"]
		if midas and hb.aw_item_ready(clone, midas, cmana, t) then
			local rng = hb.ab_range(clone, midas, 600)
			local best_m, best_hp = nil, -1
			for i = 1, #units do
				local u = units[i]
				if not u.big and not u.hero and not u.prio_destroy and dist(cx, cy, u.x, u.y) <= rng and (u.hp or 0) > best_hp then
					best_m, best_hp = u, (u.hp or 0)
				end
			end
			if best_m and hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, best_m.npc, nil, midas, ctx) then
				fired = fired + 1
			end
		end
	end
	return fired
end

-- Find a nearby safe ground rune for the clone to pick up (only if main hero is dead or far away so clone doesn't steal from main!)
function hb.aw_clone_nearby_rune(clone, hero, hero_alive, danger_fn)
	if not (Runes and Runes.GetAll) then return nil end
	local ok_r, rlist = pcall(Runes.GetAll)
	if not (ok_r and type(rlist) == "table" and #rlist > 0) then return nil end
	local cx, cy = origin(clone)
	local hx, hy = nil, nil
	if hero_alive then hx, hy = origin(hero) end
	local best, best_d = nil, 420
	for _, r in pairs(rlist) do
		if r and Entity.IsEntity(r) and not Entity.IsDormant(r) then
			local ro = Entity.GetAbsOrigin(r)
			if ro then
				local dc = dist(cx, cy, ro.x, ro.y)
				if dc < best_d then
					local main_close = hero_alive and hx and dist(hx, hy, ro.x, ro.y) < 340
					local unsafe = danger_fn and (danger_fn(ro.x, ro.y) or 0) > 0.25
					if not main_close and not unsafe then
						best, best_d = r, dc
					end
				end
			end
		end
	end
	return best
end

-- Pick a safe walkable kite step for the clone (never runs blindly into a wall or boss AoE; prefers staying in Magnetic Field!)
function hb.aw_clone_safe_step(cx, cy, cz, away_x, away_y, active_f, c_focus, c_rng, danger_fn)
	local base_ang = math.atan(cy - away_y, cx - away_x)
	local best_x, best_y, best_sc = nil, nil, -1e9
	for _, step_d in ipairs({260, 190}) do
		for _, off in ipairs({0, 0.55, -0.55, 1.10, -1.10, 1.75, -1.75}) do
			local a = base_ang + off
			local px, py = cx + math.cos(a) * step_d, cy + math.sin(a) * step_d
			if hb.aw_safe_pt(px, py, cz, danger_fn) then
				local sc = -math.abs(off) * 40
				if active_f and dist(px, py, active_f.x, active_f.y) <= math.max(90, (active_f.r or 325) - 35) then
					sc = sc + 160
				end
				if c_focus and dist(px, py, c_focus.x, c_focus.y) <= c_rng + 40 then
					sc = sc + 90
				end
				if sc > best_sc then best_sc, best_x, best_y = sc, px, py end
			end
		end
		if best_x then break end
	end
	return best_x, best_y
end

-- Check if clone is currently mid-cast animation (CRITICAL: never send another spell/move/attack during a 0.30s cast point!)
function hb.aw_clone_in_cast_phase(clone, cid, t)
	hb.clone_busy_until = hb.clone_busy_until or {}
	local bu = hb.clone_busy_until[cid]
	if bu and t < bu then
		return true
	end
	if Ability.IsInAbilityPhase then
		for i = 0, 5 do
			local ab = NPC.GetAbilityByIndex(clone, i)
			if ab and hb.valid_ab(ab) then
				local ok_p, in_p = pcall(Ability.IsInAbilityPhase, ab)
				if ok_p and in_p then return true end
			end
		end
	end
	return false
end

function hb.aw_clone_mark_cast(cid, ab, t)
	hb.clone_busy_until = hb.clone_busy_until or {}
	local cp = (ab and (Ability.GetCastPoint(ab, false) or Ability.GetCastPoint(ab, true))) or 0.25
	if cp < 0.05 then cp = 0.05 end
	hb.clone_busy_until[cid] = t + cp + 0.06
	-- Reset attack throttle so clone attacks IMMEDIATELY on the very next tick after the cast finishes!
	hb.clone_atk_t = -99
end

-- Full Turbo Tempest Double parallel controller (runs at ~16Hz via fight.micro_summons_tick & fight.micro_summons)
function hb.arc_warden_micro_clone(hero, ctx)
	local t = GameRules.GetGameTime()
	if t < hb.clone_micro_t then hb.clone_micro_t, hb.clone_atk_t, hb.clone_busy_until = -99, -99, {} end
	if t - hb.clone_micro_t < 0.06 then return false end
	hb.clone_micro_t = t

	local player = ctx.player or Players.GetLocal()
	if not player then return false end
	local hero_alive = Entity.IsAlive(hero)
	local hx, hy, hz = 0, 0, 0
	if hero_alive then
		local hpv = Entity.GetAbsOrigin(hero)
		hx, hy, hz = hpv.x, hpv.y, hpv.z
	end

	local clones = hb.aw_find_clones(hero)
	if #clones == 0 then return false end

	for ci = 1, #clones do
		local clone = clones[ci]
		local cid = Entity.GetIndex(clone)
		if not NPC.IsStunned(clone) and not NPC.HasState(clone, HEXED) and not __hero_channel_like(clone)
			and not hb.aw_clone_in_cast_phase(clone, cid, t) then
			local cpos = Entity.GetAbsOrigin(clone)
			local cx, cy, cz = cpos.x, cpos.y, cpos.z
			local cmana = NPC.GetMana(clone) or 0
			local c_units = (ctx.units and #ctx.units > 0) and ctx.units or fight.enemies(clone, cpos, 1800)
			if #c_units == 0 then
				c_units = fight.enemies(clone, cpos, 2200)
			end
			local targets = ctx.attack_units and #ctx.attack_units > 0 and ctx.attack_units or c_units
			local c_focus = hb.pick_summon_focus(cx, cy, targets, ctx.focus)
			local active_f = hb.aw_active_field(cx, cy, t)
			local cast_acted = false

			-- 0) If clone is right next to a rune that main hero isn't grabbing, pick it up!
			local near_rune = hb.aw_clone_nearby_rune(clone, hero, hero_alive, ctx.danger_fn)
			if near_rune and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_PICKUP_RUNE then
				cast_acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_PICKUP_RUNE, near_rune, nil, nil, ctx)
			end

			-- Check whether clone has any key non-passive spells ready before firing Mask of Madness
			local mf = hb.find_ab(clone, {"arc_warden_magnetic_field_dc", "arc_warden_magnetic_field"})
			local sr = hb.find_ab(clone, {"arc_warden_summon_runes_dc"})
			local flx = hb.find_ab(clone, {"arc_warden_flux_dc", "arc_warden_flux"})
			local sw = hb.find_ab(clone, {"arc_warden_spark_wraith_dc", "arc_warden_spark_wraith"})
			local silenced = NPC.HasState(clone, SILENCED)
			local spells_ready_any = (not silenced) and (
				(mf and ready(clone, mf) and Ability.IsCastable(mf, cmana))
				or (sr and ready(clone, sr) and Ability.IsCastable(sr, cmana))
				or (flx and ready(clone, flx) and Ability.IsCastable(flx, cmana))
			)

			-- 1) Clone instant items (fires up to 3 instant buffs/shields/debuffs WITHOUT blocking spell cast on the same tick!)
			if not cast_acted and #c_units > 0 then
				hb.aw_clone_use_items(player, clone, hero, hero_alive, c_units, c_focus, ctx, spells_ready_any)
			end

			-- 2) Clone spells (Max-DPS priority: Magnetic Field overlap/stack -> Summon Runes -> Flux -> Spark Wraith)
			--    CRITICAL: Every spell locks hb.clone_busy_until[cid] for its exact cast point + 0.06s so the next tick
			--    NEVER cancels Magnetic Field / Runes / Flux mid-animation!
			if not cast_acted and #c_units > 0 and not silenced then
				-- 2a) Magnetic Field: overlap/stack under BOTH hero + clone (or under clone if main hero is dead/far!)
				if mf and ready(clone, mf) and Ability.IsCastable(mf, cmana) then
					local mf_r = hb.aw_mf_radius(mf)
					local mf_dur = hb.aw_mf_duration(mf)
					local mf_rng = hb.ab_range(clone, mf, 900)
					local dbl = hb.aw_has_double_bubble(hero, clone, mf)
					local m_has, m_rem, m_cnt = false, 0, 0
					if hero_alive then m_has, m_rem, m_cnt = hb.aw_mf_info(hero, t) end
					local c_has, c_rem, c_cnt = hb.aw_mf_info(clone, t)
					local just_cast = (t - (hb.aw_mf_cast_t or -99)) < 0.55
					local hero_in_rng = hero_alive and dist(cx, cy, hx, hy) <= mf_rng + 40
					local want_mf = false
					if dbl then
						-- Double Bubble / multi-charge: stack 2nd overlapping bubble right on top of hero+clone!
						local low_cnt = (hero_in_rng and m_cnt < 2) or (c_cnt < 2)
						want_mf = low_cnt and ((t - (hb.aw_mf_cast_t or -99)) >= 0.35)
					elseif not just_cast then
						-- Max-DPS: keep BOTH main hero and clone bubbled with 0 downtime (refresh at rem <= 0.75s)
						if hero_in_rng and ((not m_has) or m_rem <= 0.75) then
							want_mf = true
						elseif (not c_has) or c_rem <= 0.75 then
							want_mf = true
						end
					end
					if want_mf then
						local mx, my, mz = hb.aw_best_field_pos(clone, hero, hero_alive and hero_in_rng, clone, c_units, mf_rng, mf_r, false, ctx.danger_fn)
						cast_acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(mx, my, mz), mf, ctx)
						if cast_acted then
							hb.aw_clone_mark_cast(cid, mf, t)
							hb.aw_record_field(mx, my, mf_r, mf_dur, t)
							active_f = hb.aw_active_field(cx, cy, t)
						end
					end
				end

				-- 2b) Summon Runes RIGHT NEXT TO MAIN HERO (40u safe walkable offset so main hero immediately picks up both power runes!)
				if not cast_acted and sr and ready(clone, sr) and Ability.IsCastable(sr, cmana) then
					if has(hb.ab_beh(sr), B_NO_TARGET) and not has(hb.ab_beh(sr), B_POINT) then
						cast_acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET, nil, nil, sr, ctx)
					else
						local rng = hb.ab_range(clone, sr, 1000)
						local rx, ry, rz = cx, cy, cz
						if hero_alive and dist(cx, cy, hx, hy) <= rng - 45 then
							local fx, fy = hb.hero_forward(hero)
							rx, ry, rz = hx + (fx or 0) * 40, hy + (fy or 0) * 40, hz
							if not hb.aw_safe_pt(rx, ry, rz, ctx.danger_fn) then rx, ry = hx, hy end
						else
							local fx, fy = hb.hero_forward(clone)
							local tx, ty = cx + (fx or 0) * 40, cy + (fy or 0) * 40
							if hb.aw_safe_pt(tx, ty, cz, ctx.danger_fn) then rx, ry = tx, ty end
						end
						cast_acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(rx, ry, rz), sr, ctx)
					end
					if cast_acted then
						hb.aw_clone_mark_cast(cid, sr, t)
						hb.aw_rune_spawn_t = t
						fight.aw_rune_spawn_t = t
					end
				end

				-- 2c) Flux: Max-DPS nuke/slow/knockback on boss/focus; emergency heal only if main hero < 30% or ally < 28%
				if not cast_acted and flx and ready(clone, flx) and Ability.IsCastable(flx, cmana) then
					local rng = hb.ab_range(clone, flx, 700)
					local tteam = Ability.GetTargetTeam and (Ability.GetTargetTeam(flx) or 0) or 0
					local can_ally = has(tteam, TEAM_FRIENDLY_BIT)
					local main_hp = hero_alive and (Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))) or 1
					local heal_tgt = nil
					if can_ally and hero_alive and main_hp < 0.30 and dist(cx, cy, hx, hy) <= rng then
						heal_tgt = hero
					elseif can_ally then
						local ally = hb.best_ally(clone, rng, "hurt", c_units)
						if ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) < 0.28 then
							heal_tgt = ally
						end
					end
					if heal_tgt then
						cast_acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, heal_tgt, nil, flx, ctx)
					else
						local u = (c_focus and c_focus.npc and not c_focus.attack_only and not c_focus.immune and dist(cx, cy, c_focus.x, c_focus.y) <= rng + 20) and c_focus
							or fight.best_unit(cx, cy, c_units, rng, 0, c_focus, true)
						if u and (u.big or u.hero or not hb.has_mod(u.npc,"modifier_arc_warden_flux")) then
							cast_acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET, u.npc, nil, flx, ctx)
						end
					end
					if cast_acted then
						hb.aw_clone_mark_cast(cid, flx, t)
					end
				end

				-- 2d) Spark Wraith with velocity lead (auto-skipped if Blastfire Wraith makes it passive)
				if not cast_acted and sw and ready(clone, sw) and Ability.IsCastable(sw, cmana) and has(hb.ab_beh(sw), B_POINT) then
					local rng = hb.ab_range(clone, sw, 1800)
					local sx, sy = hb.aw_best_spark_pos(cx, cy, c_units, rng, c_focus, 1.0, true)
					if sx then
						cast_acted = hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION, nil, Vector(sx, sy, cz), sw, ctx)
						if cast_acted then
							hb.aw_clone_mark_cast(cid, sw, t)
						end
					end
				end
			end

			-- 3) Clone positioning & continuous high-tempo target-switching:
			--    a) Safe fan kite out of boss AoE or melee pile (orb-step back from diving melee bosses too!)
			--    b) Step cleanly INTO a nearby safe Magnetic Field if standing just outside without the buff!
			--    c) Immediately attack & retarget prio_destroy/boss/focus with zero dead delay after spells!
			if not cast_acted and (t - (hb.clone_atk_t or -99)) >= 0.14 then
				hb.clone_atk_t = t
				local chp = Entity.GetHealth(clone) / math.max(1, Entity.GetMaxHealth(clone))
				local near = #c_units > 0 and fight.nearest(cx, cy, c_units) or nil
				local c_haz = ctx.danger_fn and (ctx.danger_fn(cx, cy) or 0) > 0.30
				local c_rng = (NPC.GetAttackRange(clone) or 625) + (NPC.GetAttackRangeBonus and NPC.GetAttackRangeBonus(clone) or 0)
				local clone_in_mf = hb.aw_mf_info(clone, t)
				local melee_on_clone = near and (not near.ranged) and dist(cx, cy, near.x, near.y) < 250
				local want_kite = c_haz
					or (melee_on_clone and chp < 0.42)
					or (melee_on_clone and near and near.big and (not clone_in_mf or chp < 0.58) and not NPC.IsAttacking(clone))
				if want_kite then
					local ax_k = near and near.x or (hero_alive and hx or (cx + 1))
					local ay_k = near and near.y or (hero_alive and hy or cy)
					local kx, ky = hb.aw_clone_safe_step(cx, cy, cz, ax_k, ay_k, active_f, c_focus, c_rng, ctx.danger_fn)
					if kx then
						hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, Vector(kx, ky, cz), nil, ctx)
					end
				else
					-- Check if clone is just outside a live safe Magnetic Field (and doesn't already have the buff!)
					-- Never cancel an active swing or loop-move when clone already has Magnetic Field!
					local stepped_in = false
					if active_f and not c_haz and not NPC.IsAttacking(clone) and not clone_in_mf then
						local fr = math.max(95, (active_f.r or 325) - 40)
						local df = dist(cx, cy, active_f.x, active_f.y)
						if df > fr and df <= fr + 220 then
							local ratio = math.max(0, (df - fr + 45) / math.max(1, df))
							local ix = cx + (active_f.x - cx) * ratio
							local iy = cy + (active_f.y - cy) * ratio
							local in_rng_ok = (not c_focus) or (dist(ix, iy, c_focus.x, c_focus.y) <= c_rng + 40)
							if in_rng_ok and hb.aw_safe_pt(ix, iy, cz, ctx.danger_fn) then
								hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, Vector(ix, iy, cz), nil, ctx)
								stepped_in = true
							end
						end
					end
					if not stepped_in and c_focus and c_focus.npc then
						local tid = Entity.GetIndex(c_focus.npc)
						local prev = hb.clone_target[cid]
						local attacking = NPC.IsAttacking(clone)
						local must_retarget = (prev ~= tid) and (c_focus.prio_destroy or c_focus.big or not attacking)
						local d_foc = dist(cx, cy, c_focus.x, c_focus.y)
						if must_retarget or (not attacking) or d_foc > c_rng + 65 then
							hb.clone_target[cid] = tid
							hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET, c_focus.npc, nil, nil, ctx)
						end
					elseif not stepped_in and hero_alive and dist(cx, cy, hx, hy) > 520 then
						-- No enemies near clone yet: follow main hero into the next pack!
						hb.aw_clone_order(player, clone, Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil, Vector(hx, hy, hz), nil, ctx)
					end
				end
			end
		end
	end
	return true
end

-- Pick a safe, walkable spawn point for Tempest Double (inside active Magnetic Field if available, else safe flank)
function hb.aw_safe_spawn_pos(hx, hy, hz, near, active_f, rng, danger_fn)
	local base_ang = 0
	if near then
		base_ang = math.atan(hy - near.y, hx - near.x)
	end
	-- 1) If an active Magnetic Field already covers/hugs us, spawn Tempest Double INSIDE it!
	if active_f then
		local df = dist(hx, hy, active_f.x, active_f.y)
		local fr = math.max(100, (active_f.r or 325) - 55)
		if df <= fr + 140 then
			for _, ang_off in ipairs({0, 0.75, -0.75, 1.5, -1.5}) do
				local a = base_ang + ang_off
				local px = active_f.x + math.cos(a) * math.min(95, fr * 0.45)
				local py = active_f.y + math.sin(a) * math.min(95, fr * 0.45)
				if (rng <= 0 or dist(hx, hy, px, py) <= rng - 15) and hb.aw_safe_pt(px, py, hz, danger_fn) then
					return px, py
				end
			end
		end
	end
	-- 2) Otherwise test safe fan behind/beside hero (away from nearest enemy)
	local step = math.min(155, math.max(90, (rng > 0 and rng - 25 or 155)))
	for _, ang_off in ipairs({0, 0.70, -0.70, 1.35, -1.35, 2.0, -2.0}) do
		local a = base_ang + ang_off
		local px, py = hx + math.cos(a) * step, hy + math.sin(a) * step
		if hb.aw_safe_pt(px, py, hz, danger_fn) then
			return px, py
		end
	end
	return hx, hy
end

-- Helper: cast Spark Wraith with velocity lead on boss/focus or dense cluster (auto-skips passive Blastfire Wraith)
-- Returns x, y, hits
function hb.aw_best_spark_pos(cx, cy, units, rng, focus, mana_frac, is_clone)
	-- Check moving boss / high-priority focus first for tight velocity-predicted burst
	if focus and (focus.big or focus.hero or focus.prio_destroy) then
		local fx, fy = lead(focus, cx, cy, 0.85, 0)
		if dist(cx, cy, fx, fy) <= rng then
			local near_hits = hb.enemies_in(units, fx, fy, 350)
			return fx, fy, math.max(1, near_hits)
		end
	end
	local x, y, sc, hits = fight.best_circle(cx, cy, units, 350, rng, 0.85, focus)
	if not x or hits <= 0 then return nil, nil, 0 end
	-- Skip wasting Spark Wraith on a single weak creep about to die in 1 auto-attack
	if hits == 1 and sc < 1.3 then
		local single = fight.nearest(x, y, units)
		if single and not single.big and not single.hero and not single.prio_destroy and (single.hits_to_kill or 9) <= 1.2 then
			return nil, nil, 0
		end
	end
	if is_clone or hits >= 2 or sc >= 1.5 or (mana_frac or 1) >= 0.22 then
		return x, y, hits
	end
	return nil, nil, 0
end

-- Main Arc Warden instant multi-item burst (fires up to 3 zero-cast-point items on the SAME tick WITHOUT
-- returning true / stalling Tempest Double, Magnetic Field, or auto-attacks, with full main+clone debuff chaining!)
function fight.arc_warden_burst_items(hero, ctx, allowed_item)
	if not (hero and Entity.IsAlive(hero)) or NPC.HasState(hero, MUTED) then return 0, nil end
	local units = ctx and ctx.units
	if not (units and #units > 0) then return 0, nil end
	local t = GameRules.GetGameTime()
	local hpos = Entity.GetAbsOrigin(hero)
	local hx, hy, hz = hpos.x, hpos.y, hpos.z
	local near = fight.nearest(hx, hy, units)
	if not near then return 0, nil end
	local near_d = dist(hx, hy, near.x, near.y)
	local hp = ctx.hp or (Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero)))
	local mana = NPC.GetMana(hero) or 0
	local mana_frac = ctx.mana or (mana / math.max(1, NPC.GetMaxMana(hero)))
	local push = ctx.push == true
	local focus = ctx.focus
	local frng = fighting_range(ctx)
	local tight_kite = (ctx.kiting == true) and near_d < 350 and hp < 0.55

	local inv = {}
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(hero, slot)
		if it and hb.valid_ab(it) and ((not allowed_item) or allowed_item(it)) then
			local ok_n, nm = pcall(Ability.GetName, it)
			if ok_n and nm and nm ~= "" then inv[nm] = it end
		end
	end
	local neut = NPC.GetItemByIndex(hero, 16)
	if neut and hb.valid_ab(neut) and ((not allowed_item) or allowed_item(neut)) then
		local ok_n, nm = pcall(Ability.GetName, neut)
		if ok_n and nm and nm ~= "" then inv[nm] = neut end
	end

	-- Check if main hero has key spells ready so Mask of Madness never self-silences before Double/Bubble/Runes/Flux!
	local td = hb.find_ab(hero, {"arc_warden_tempest_double_dc", "arc_warden_tempest_double"})
	local mf = hb.find_ab(hero, {"arc_warden_magnetic_field_dc", "arc_warden_magnetic_field"})
	local sr = hb.find_ab(hero, {"arc_warden_summon_runes_dc"})
	local flx = hb.find_ab(hero, {"arc_warden_flux_dc", "arc_warden_flux"})
	local silenced = NPC.HasState(hero, SILENCED)
	local spells_ready_any = (not silenced) and (
		(td and ready(hero, td))
		or (mf and ready(hero, mf))
		or (sr and (not tight_kite) and hp >= 0.42 and ready(hero, sr))
		or (flx and ready(hero, flx))
	)

	local clones = hb.aw_find_clones(hero)
	local clone1 = clones[1]
	local fired, first_nm = 0, nil
	local max_fire = 3
	local function note(nm)
		fired = fired + 1
		if not first_nm then first_nm = nm end
	end

	-- 0) Instant DPS toggles (Armlet / Berserker's Sabatons respecting external Armlet Abuse, Revenant's Brooch)
	for i = 1, #hb.AW_CLONE_TOGGLE_ITEMS do
		if fired >= max_fire then break end
		local nm = hb.AW_CLONE_TOGGLE_ITEMS[i]
		local it = inv[nm]
		if it and hb.aw_item_ready(hero, it, mana, t) and Ability.GetToggleState and not Ability.GetToggleState(it) then
			local ok_t = true
			if nm == "item_armlet" or nm == "item_berserkers_sabatons" then
				if (fight.ext_armlet_active and fight.ext_armlet_active(nm)) or hp < 0.24 or near_d > math.max(frng, 780) then
					ok_t = false
				end
			elseif nm == "item_revenants_brooch" then
				ok_t = mana_frac >= 0.24 and near_d <= math.max(frng + 120, 780)
			end
			if ok_t then
				Ability.Toggle(it, false, push, true, ctx.tag)
				mark(it)
				note(nm)
			end
		end
	end

	-- 1) Ally/self shields & buffs (Mjollnir / Solar Crest / Lotus / Pavise / Glimmer / Disperser — buffs clone too!)
	if near_d <= math.max(frng + 320, 1050) then
		for _, sname in ipairs({"item_mjollnir", "item_solar_crest", "item_lotus_orb", "item_pavise", "item_glimmer_cape", "item_disperser"}) do
			if fired >= max_fire then break end
			local it = inv[sname]
			if it and hb.aw_item_ready(hero, it, mana, t) then
				local rng = hb.ab_range(hero, it, 800)
				local mod = (sname == "item_mjollnir" and "modifier_item_mjollnir_static")
					or (sname == "item_lotus_orb" and "modifier_item_lotus_orb_active")
					or (sname == "item_pavise" and "modifier_item_pavise_shield")
					or (sname == "item_glimmer_cape" and "modifier_item_glimmer_cape_fade")
					or (sname == "item_disperser" and "modifier_item_disperser_movespeed_buff")
					or "modifier_item_solar_crest_armor_addition"
				local need_save_only = (sname == "item_glimmer_cape")
				local tgt = nil
				if not NPC.HasModifier(hero, mod) and ((not need_save_only) or hp < 0.42) then
					tgt = hero
				elseif clone1 and Entity.IsAlive(clone1) and not NPC.HasModifier(clone1, mod) and not need_save_only then
					local cx, cy = origin(clone1)
					if dist(hx, hy, cx, cy) <= rng then tgt = clone1 end
				end
				if tgt then
					Ability.CastTarget(it, tgt, false, push, true, ctx.tag)
					mark(it)
					note(sname)
				end
			end
		end
	end

	-- 2) Instant no-target self/team/AoE buffs (never interrupt movement or attack windup!)
	if near_d <= math.max(frng + 350, 1100) then
		for i = 1, #hb.AW_CLONE_SELF_ITEMS do
			if fired >= max_fire then break end
			local nm = hb.AW_CLONE_SELF_ITEMS[i]
			if nm ~= "item_guardian_greaves" and nm ~= "item_mekansm" then
				local it = inv[nm]
				if it and hb.aw_item_ready(hero, it, mana, t) then
					local ok_use = true
					if nm == "item_satanic" then ok_use = ctx.tag~="dc_selfplay" and hp < 0.68 and near_d <= frng + 120
					elseif nm == "item_black_king_bar" then ok_use = hp < 0.62 or (ctx.big and near_d <= 850) or hb.enemies_in(units, hx, hy, 520) >= 3
					elseif nm == "item_shivas_guard" then ok_use = hb.enemies_in(units, hx, hy, 850) >= 1 or ctx.big
					elseif nm == "item_blade_mail" or nm == "item_dc_havoc_hammer" or nm == "item_havoc_hammer" then
						ok_use = hb.enemies_in(units, hx, hy, 420) >= 1
					elseif nm == "item_dark_carnival_relic_shukuchi" then
						ok_use = hp < 0.65 or hb.enemies_in(units, hx, hy, 400) >= 2
					elseif nm == "item_bloodstone" then
						ok_use = fight.need_bloodstone(hero,units)
					elseif nm == "item_silver_edge" or nm == "item_invis_sword" then
						ok_use = (ctx.big or near_d <= frng + 180) and not tight_kite
					end
					if ok_use then
						Ability.CastNoTarget(it, false, push, true, ctx.tag)
						mark(it)
						note(nm)
					end
				end
			end
		end
	end

	-- 3) Mask of Madness: ONLY after Tempest Double / Magnetic Field / Runes / Flux are on CD!
	if fired < max_fire and not spells_ready_any and near_d <= frng + 140 then
		local mom = inv["item_mask_of_madness"]
		if mom and hb.aw_item_ready(hero, mom, mana, t) then
			Ability.CastNoTarget(mom, false, push, true, ctx.tag)
			mark(mom)
			note("item_mask_of_madness")
		end
	end

	-- 4) Hurricane Pike instant peel + 4-hit uncapped burst when a melee enemy dives onto main hero
	if fired < max_fire then
		local pike = inv["item_hurricane_pike"]
		if pike and hb.aw_item_ready(hero, pike, mana, t) and not near.ranged and near_d <= 260 and (hp < 0.72 or near.big) then
			Ability.CastTarget(pike, near.npc, false, push, true, ctx.tag)
			mark(pike)
			note("item_hurricane_pike")
		end
	end

	-- 5) Point AoE items (Gleipnir / Veil with chaining / Crella / Starforge / Fallen Sky)
	if not tight_kite then
		for i = 1, #hb.AW_CLONE_POINT_ITEMS do
			if fired >= max_fire then break end
			local nm = hb.AW_CLONE_POINT_ITEMS[i]
			local it = inv[nm]
			if it and hb.aw_item_ready(hero, it, mana, t) then
				local rng = hb.ab_range(hero, it, 950)
				local skip_veil = (nm == "item_veil_of_discord" and focus and focus.npc
					and hb.aw_debuff_rem(focus.npc, hb.AW_DEBUFF_MODS.item_veil_of_discord, t) > 0.70 and #units <= 2)
				if not skip_veil then
					local x, y, sc, hits = fight.best_circle(hx, hy, units, 420, rng, 0.2, focus)
					if x and (hits >= 1 and (ctx.big or hits >= 2 or sc >= 1.8)) then
						Ability.CastPosition(it, Vector(x, y, hz), false, push, true, ctx.tag)
						mark(it)
						note(nm)
					end
				end
			end
		end
	end

	-- 6) Unit-target debuffs & nukes (Bloodthorn / Orchid / Hex / Nullifier / Dagon / Ethereal) chained with Tempest Double!
	if not tight_kite then
		for i = 1, #hb.AW_CLONE_TARGET_ITEMS do
			if fired >= max_fire then break end
			local nm = hb.AW_CLONE_TARGET_ITEMS[i]
			if nm ~= "item_disperser" then
				local it = inv[nm]
				if it and hb.aw_item_ready(hero, it, mana, t) then
					local rng = hb.ab_range(hero, it, 850)
					local dmods = hb.AW_DEBUFF_MODS[nm]
					local u = hb.aw_pick_debuff_target(hx, hy, units, rng, focus, dmods, t)
					if u and (u.big or u.hero or #units >= 2 or nm:find("dagon", 1, true) or nm == "item_ethereal_blade") then
						Ability.CastTarget(it, u.npc, false, push, true, ctx.tag)
						mark(it)
						note(nm)
					end
				end
			end
		end
	end

	-- 7) Hand of Midas on highest-HP non-boss creep
	if fired < max_fire and not tight_kite then
		local midas = inv["item_hand_of_midas"]
		if midas and hb.aw_item_ready(hero, midas, mana, t) then
			local rng = hb.ab_range(hero, midas, 600) + 120
			local best_m, best_hp = nil, -1
			for i = 1, #units do
				local u = units[i]
				if not u.big and not u.hero and not u.prio_destroy and not u.immune and dist(hx, hy, u.x, u.y) <= rng and (u.hp or 0) > best_hp then
					best_m, best_hp = u, (u.hp or 0)
				end
			end
			if best_m then
				Ability.CastTarget(midas, best_m.npc, false, push, true, ctx.tag)
				mark(midas)
				note("item_hand_of_midas")
			end
		end
	end

	-- 8) Refresher Orb on boss/big fights once Tempest Double AND Magnetic Field are spent (2x clone + 2x bubble + full item reset!)
	if fired < max_fire and ctx.big and hp >= 0.30 then
		local ref = inv["item_refresher"]
		if ref and hb.aw_item_ready(hero, ref, mana, t) then
			local td_cd = td and Ability.GetCooldown(td) or 0
			local mf_ready = mf and ready(hero, mf)
			if td_cd > 10 and not mf_ready then
				Ability.CastNoTarget(ref, false, push, true, ctx.tag)
				mark(ref)
				note("item_refresher")
			end
		end
	end

	return fired, first_nm
end

-- Main Arc Warden Max-DPS combat brain (fully owns all Arc Warden spells)
function hb.arc_warden(hero, ctx, allow_fn)
	local hpos = Entity.GetAbsOrigin(hero)
	local hx, hy, hz = hpos.x, hpos.y, hpos.z
	local units = ctx.units
	local near = fight.nearest(hx, hy, units)
	if not near then return false end
	local near_d = dist(hx, hy, near.x, near.y)
	local t = GameRules.GetGameTime()
	local active_f = hb.aw_active_field(hx, hy, t)
	local clones = hb.aw_find_clones(hero)
	local clone1 = clones[1]
	-- Magnetic Field (100% evasion!) and Tempest Double should NEVER be blocked by mild kiting max_cp (0.22..0.28);
	-- only respect extreme panic sprint caps (<= 0.12s, e.g. last-second exit rush)!
	local key_ctx = (ctx.max_cast_point and (ctx.dodge_pending or ctx.max_cast_point <= 0.12)) and ctx or nil

	-- 1) Tempest Double FIRST: summon immediately into active Magnetic Field or safe walkable flank!
	local td = hb.find_ab(hero, {"arc_warden_tempest_double_dc", "arc_warden_tempest_double"}, allow_fn)
	if td and not ctx.last_hit and not ctx.exit_rush and not ctx.dodge_pending
		and (not ctx.wave_left or ctx.wave_left>2) and hb.ready_ok(hero,td,key_ctx) and near_d<=1550 then
		if has(hb.ab_beh(td), B_NO_TARGET) and not has(hb.ab_beh(td), B_POINT) then
			return hb.cast_nt(td, ctx)
		end
		local td_rng = hb.ab_range(hero, td, 700)
		local sx, sy = hb.aw_safe_spawn_pos(hx, hy, hz, near, active_f, td_rng, ctx.danger_fn)
		return hb.cast_pos(td, sx, sy, ctx)
	end

	-- 2) Magnetic Field (КУПОЛ — MAX DPS OVERLAP / STACK под героя + клона!):
	--    Covers BOTH main hero and clone whenever possible; stacks immediately with Double Bubble / 2+ charges,
	--    and refreshes seamlessly at <=0.75s remaining (never wasting both bubbles in the same 0.55s window without Double Bubble).
	local has_b, rem_b, cnt_b = hb.aw_mf_info(hero, t)
	local mf = hb.find_ab(hero, {"arc_warden_magnetic_field_dc", "arc_warden_magnetic_field"}, allow_fn)
	if mf and hb.ready_ok(hero, mf, key_ctx) and near_d <= fighting_range(ctx) + 380 then
		local mf_r = hb.aw_mf_radius(mf)
		local mf_dur = hb.aw_mf_duration(mf)
		local mf_rng = hb.ab_range(hero, mf, 900)
		local dbl = hb.aw_has_double_bubble(hero, clone1, mf)
		local just_cast = (t - (hb.aw_mf_cast_t or -99)) < 0.55
		local c_has_b = clone1 and hb.aw_mf_info(clone1, t) or true
		local want_mf = false
		if dbl then
			-- Double Bubble / multi-charge: aggressively stack up to 2 overlapping bubbles!
			want_mf = (not has_b) or (rem_b <= 0.80) or (cnt_b < 2 and (t - (hb.aw_mf_cast_t or -99)) >= 0.35)
		elseif not just_cast then
			-- Seamless 100% uptime + cover unbubbled clone in Max-DPS mode
			want_mf = (not has_b) or (rem_b <= 0.75) or (clone1 ~= nil and not c_has_b and dist(hx, hy, origin(clone1)) <= mf_r * 1.85)
		end
		if want_mf then
			local mx, my = hb.aw_best_field_pos(hero, hero, true, clone1, units, mf_rng, mf_r, ctx.kiting, ctx.danger_fn)
			local ok, cp, inst = hb.cast_pos(mf, mx, my, ctx)
			if ok then
				hb.aw_record_field(mx, my, mf_r, mf_dur, t)
			end
			return ok, cp, inst
		end
	end

	local tight_kite = (ctx.kiting == true) and (near_d < 380)

	-- 3) Summon Runes: spawn right at hero's safe walkable feet (40u ahead) so plates.grab_nearby_rune instantly grabs both runes!
	--    Skip while tightly chased in melee so we never drop runes inside the mob pack and stutter trying to loot them!
	local sr = hb.find_ab(hero, {"arc_warden_summon_runes_dc"}, allow_fn)
	if sr and (not tight_kite) and ctx.hp >= 0.42 and hb.ready_ok(hero, sr, ctx) and near_d <= 1500 then
		if has(hb.ab_beh(sr), B_NO_TARGET) and not has(hb.ab_beh(sr), B_POINT) then
			local ok, cp, inst = hb.cast_nt(sr, ctx)
			if ok then hb.aw_rune_spawn_t = t; fight.aw_rune_spawn_t = t end
			return ok, cp, inst
		end
		local fx, fy = hb.hero_forward(hero)
		local rx, ry = hx + (fx or 0) * 40, hy + (fy or 0) * 40
		if not hb.aw_safe_pt(rx, ry, hz, ctx.danger_fn) then
			rx, ry = hx, hy
		end
		local ok, cp, inst = hb.cast_pos(sr, rx, ry, ctx)
		if ok then
			hb.aw_rune_spawn_t = t
			fight.aw_rune_spawn_t = t
		end
		return ok, cp, inst
	end

	-- 4) Flux: Max-DPS nuke/slow/knockback on boss/focus/rushing melee; emergency heal ONLY when critically low (<30% HP)
	local flx = hb.find_ab(hero, {"arc_warden_flux_dc", "arc_warden_flux"}, allow_fn)
	if flx and hb.ready_ok(hero, flx, ctx) then
		local rng = hb.ab_range(hero, flx, 700)
		local tteam = Ability.GetTargetTeam and (Ability.GetTargetTeam(flx) or 0) or 0
		local can_ally = has(tteam, TEAM_FRIENDLY_BIT)
		if can_ally then
			local save=hb.aid_target(hero,ctx,rng,0.30,false)
			if save then return hb.cast_tgt(flx,save,ctx) end
		end
		-- Prioritize close rushing melee while kiting (slow + Flux Repulsor peel!), else focus/boss!
		local u = nil
		if tight_kite and near and near.npc and not near.immune and near_d <= rng then
			u = near
		elseif ctx.focus and ctx.focus.npc and not ctx.focus.immune and dist(hx, hy, ctx.focus.x, ctx.focus.y) <= rng + 20 then
			u = ctx.focus
		end
		if not u then
			u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
		end
		if u and (u.big or u.hero or not hb.has_mod(u.npc,"modifier_arc_warden_flux")) then
			return hb.cast_tgt(flx, u.npc, ctx)
		end
	end

	-- 5) Spark Wraith: aggressive boss/cluster spam with velocity lead (auto-skipped if Blastfire Wraith makes it passive).
	--    While tightly chased (<380u), NEVER stop to turn 180° for a 0.30s Spark Wraith — orb-walk & let Tempest Double cast it!
	--    When machine-gunning inside Magnetic Field at ultra-high Attack Speed (spa < 0.32s) on <3 targets already in attack range,
	--    weave gently (~1.35s cadence) so we don't interrupt 2+ rapid crits/procs per cast (clone still spams Spark Wraith freely!).
	local sw = hb.find_ab(hero, {"arc_warden_spark_wraith_dc", "arc_warden_spark_wraith"}, allow_fn)
	if sw and (not tight_kite) and hb.ready_ok(hero, sw, ctx) and has(hb.ab_beh(sw), B_POINT) then
		local rng = hb.ab_range(hero, sw, 1800)
		local sx, sy, hits = hb.aw_best_spark_pos(hx, hy, units, rng, ctx.focus, ctx.mana, false)
		if sx then
			local spa = NPC.GetSecondsPerAttack and NPC.GetSecondsPerAttack(hero, false) or 0.6
			local rapid_gun = has_b and spa > 0 and spa < 0.32 and near_d <= fighting_range(ctx) + 30 and (hits or 1) < 3
			if (not rapid_gun) or (t - (hb.aw_main_sw_t or -99) >= 1.35) then
				local ok, cp, inst = hb.cast_pos(sw, sx, sy, ctx)
				if ok then hb.aw_main_sw_t = t end
				return ok, cp, inst
			end
		end
	end
	return false
end

hb.DISPATCH.arc_warden = hb.arc_warden
--#endregion
end
