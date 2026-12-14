return function(scope)
local fight, hb, ready, MUTED = scope.fight, scope.hb, scope.ready, scope.MUTED
local mark, dist, is_dc_boss_name, origin = scope.mark, scope.dist, scope.is_dc_boss_name, scope.origin
local has, B_NO_TARGET, B_PASSIVE, special = scope.has, scope.B_NO_TARGET, scope.B_PASSIVE, scope.special
local B_UNIT, B_POINT, MAGIC_IMMUNE, cast_route_ok = scope.B_UNIT, scope.B_POINT, scope.MAGIC_IMMUNE, scope.cast_route_ok
local precious_ok = scope.precious_ok

--#region Heroes: Tanks (Axe, Legion Commander, Mars, Dawnbreaker, Spirit Breaker, Kunkka)

-- =============================================================================
-- AXE: Call + Blade Mail first on boss contact, Helix first on packs ->
--      Friendly Battle Hunger -> Point-AoE Culling Blade Leap-Dunk
-- =============================================================================
fight.tactical_spells = {
	axe_culling_blade=true, troll_warlord_battle_trance=true, legion_commander_gladiators_unite=true,
	crystal_maiden_crystal_nova=true, crystal_maiden_freezing_field=true, crystal_maiden_brilliance_aura=true,
	venomancer_venomous_gale=true, venomancer_noxious_plague=true, venomancer_snakekiss=true
}

function hb.axe_call(hero, call, ctx)
	local bm = NPC.GetItem(hero, "item_blade_mail", true)
	if bm and ready(hero, bm) and not NPC.HasState(hero, MUTED) then
		Ability.CastNoTarget(bm, false, ctx.push == true, true, ctx.tag)
		mark(bm)
	end
	return hb.cast_nt(call, ctx)
end

-- Use the actual behavior flags. Different upgrades can change the targeting type.
function fight.elite(u)
	if u.decoy or u.prio_destroy or u.visible == false then return false end
	return u.hero or u.big or (u.name and u.name:find("captain", 1, true) ~= nil)
		or (u.npc and NPC.IsConsideredHero and NPC.IsConsideredHero(u.npc))
end
function hb.cull_target(units, x, y, reach, radius, stationary)
	local best, best_score
	for _, u in ipairs(units) do
		if not u.decoy and u.visible ~= false and not u.prio_destroy and dist(x, y, u.x, u.y) <= reach then
			if u.npc and (NPC.IsBoss(u.npc) or is_dc_boss_name((u.name or ""):lower())) then return u end
			local cx, cy = stationary and x or u.x, stationary and y or u.y
			local n, elite = 0, 0
			for _, other in ipairs(units) do
				if not other.decoy and other.visible ~= false and not other.prio_destroy and dist(cx, cy, other.x, other.y) <= radius then
					n = n + 1
					if fight.elite(other) then elite = elite + 1 end
				end
			end
			local score = elite * 3 + n
			if (elite >= 3 or n >= 7) and (not best_score or score > best_score) then
				best, best_score = u, score
			end
		end
	end
	return best
end

function hb.axe(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- Call before spending mana on the active Helix when a boss will still
	-- be inside the taunt at the end of the cast point.
	local call = hb.find_ab(hero, {"axe_berserkers_call_dc", "axe_berserkers_call"}, allow_fn)
	local call_pack = false
	if call and hb.ready_ok(hero, call, ctx) then
		local n, score, hits = fight.contact_targets(call, units, hx, hy, 315)
		for _, u in ipairs(hits) do
			if u.big then return hb.axe_call(hero, call, ctx) end
		end
		call_pack = n >= 3 or score >= 3.0 or (n >= 1 and ctx.hp < 0.60)
	end

	-- Active Counter Helix (souvenir makes 3rd skill manually castable for mana):
	--    Do NOT spam off cooldown on 1-3 creeps (free passive Counter Helix handles small packs & saves mana for Call/Hunger/Cull!).
	--    Only manually cast when there's a real crowd inside spin radius, a boss/hero in spin radius, or Axe is trapped/surrounded!
	local helix = hb.find_ab(hero, {"axe_counter_helix_dc", "axe_counter_helix"}, allow_fn)
	if helix and hb.ready_ok(hero, helix, ctx) then
		local beh = hb.ab_beh(helix)
		if has(beh, B_NO_TARGET) and not has(beh, B_PASSIVE) then
			local rotor = hb.has_mod(hero, "modifier_item_dark_carnival_relic_raging_rotor")
			local h_rad = special(helix, {"radius", "helix_radius", "aoe_radius"})
			if h_rad < 200 or h_rad > 420 then h_rad = 275 end
			local n_hx, _, contacts = fight.contact_targets(helix, units, hx, hy, h_rad)
			local boss_in = false
			for _,u in ipairs(contacts) do
				if u.big or u.hero then boss_in=true; break end
			end
			local mana_ok = (ctx.mana or 0) >= ((ctx.trapped or ctx.hp < 0.45) and 0.16 or 0.30)
			local crowd_ok = (n_hx >= 5)
				or (rotor and n_hx >= 4 and (ctx.mana or 0) >= 0.45)
				or (boss_in and (ctx.mana or 0) >= 0.35)
				or (ctx.trapped == true and n_hx >= 3)
				or (ctx.hp < 0.50 and n_hx >= 4)
			if mana_ok and crowd_ok then
				return hb.cast_nt(helix, ctx)
			end
		end
	end

	-- Preserve the usual Helix-first order against ordinary packs.
	if call_pack then return hb.axe_call(hero, call, ctx) end

	-- 3) Battle Hunger (Dark Carnival: FRIENDLY UNIT_TARGET heal + lifesteal; Bloody Stew heals nearby allies!)
	local hunger = hb.find_ab(hero, {"axe_battle_hunger_dc"}, allow_fn)
	if hunger and hb.ready_ok(hero, hunger, ctx) then
		local rng = hb.ab_range(hero, hunger, 700)
		local n_near = hb.enemies_in(units, hx, hy, 650)
		local ally=hb.aid_target(hero,ctx,rng,0.65,false)
		if ally then
			return hb.cast_tgt(hunger, ally, ctx)
		elseif n_near >= 1 and (ctx.hp < 0.88 or ctx.big or n_near >= 3) then
			return hb.cast_tgt(hunger, hero, ctx)
		end
	end

	-- 4) Culling Blade (DC: POINT | AOE leap-dunk! Executioner's Whetstone stacks +20 pure boss dmg per creep dunk!)
	local cull = hb.find_ab(hero, {"axe_culling_blade_dc", "axe_culling_blade"}, allow_fn)
	if cull and hb.ready_ok(hero, cull, ctx) and ctx.hp >= 0.38 then
		local rng = hb.ab_range(hero, cull, 550)
		local radius = hb.radius(cull,250)
		local execute = special(cull,{"captain_execute_pct"})
		if execute>0 and has(hb.ab_beh(cull),B_POINT) and not ctx.kiting then
			for _,u in ipairs(units) do
				if (u.name or ""):find("captain",1,true) and u.npc and u.hp>0
					and u.hp*100<=Entity.GetMaxHealth(u.npc)*execute and dist(hx,hy,u.x,u.y)<=rng
					and fight.safe_dash(ctx,u.x,u.y) then return hb.cast_pos(cull,u.x,u.y,ctx) end
			end
		end
		if ctx.formation then
			local flags = hb.ab_beh(cull)
			local stationary = has(flags, B_NO_TARGET) and not has(flags, B_UNIT) and not has(flags, B_POINT)
			local target = hb.cull_target(units, hx, hy, stationary and radius or rng, radius, stationary)
			if not target or (not stationary and not fight.safe_dash(ctx,target.x,target.y)) then return false end
			if has(flags, B_UNIT) then return hb.cast_tgt(cull, target.npc, ctx) end
			if stationary then return hb.cast_nt(cull, ctx) end
			return hb.cast_pos(cull, target.x, target.y, ctx)
		end
		local thresh = special(cull, {"kill_threshold", "damage"})
		if thresh <= 0 then thresh = 350 end
		local whet = hb.has_mod(hero, "modifier_item_dark_carnival_relic_executioners_whetstone")
		for i = 1, #units do
			local u = units[i]
			if (u.big or u.hero) and u.hp <= thresh * 1.15 and dist(hx, hy, u.x, u.y) <= rng then
				if fight.safe_dash(ctx,u.x,u.y) then return hb.cast_pos(cull, u.x, u.y, ctx) end
			end
		end
		if whet and not ctx.kiting then
			local best_x, best_y, best_k = nil, nil, 0
			for i = 1, #units do
				local u = units[i]
				if not u.big and u.hp <= thresh * 1.10 and dist(hx, hy, u.x, u.y) <= rng then
					local k = 0
					for j = 1, #units do
						local o = units[j]
						if o.hp <= thresh * 1.10 and dist(u.x, u.y, o.x, o.y) <= radius then k = k + 1 end
					end
					if k > best_k and fight.safe_dash(ctx,u.x,u.y) then best_k, best_x, best_y = k, u.x, u.y end
				end
			end
			if best_x and best_k >= 2 then
				return hb.cast_pos(cull, best_x, best_y, ctx)
			end
		end
		if not ctx.kiting then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, radius, rng, 0.25, ctx.focus)
			if x and (hits >= 3 or (ctx.big and sc >= 3.0)) and fight.safe_dash(ctx,x,y) then
				return hb.cast_pos(cull, x, y, ctx)
			end
		end
	end
	return false
end

-- =============================================================================
-- LEGION COMMANDER: Max-DPS Melee Tank Combo
--   Instant Tank Item Burst (Sabatons/Armlet, Phase, Satanic, Blade Mail, Ristul,
--   Crimson, Pipe, BKB, Shiva, Harpoon, MoM-guard) ->
--   Press the Attack (Strong Dispel / Approach MS+AS / Ally Save / Pyrebrand) ->
--   Overwhelming Odds (AoE Burst + Shard Barrier + AS/MS, even while moving!) ->
--   Gladiators, Unite! (Self+Pack/Boss centered arena + Warhorn Troopers + Arena Anchor)
-- =============================================================================
function fight.lc_item_managed(iname)
	return iname == "item_berserkers_sabatons"
		or iname == "item_armlet"
		or iname == "item_phase_boots"
		or iname == "item_satanic"
		or iname == "item_blade_mail"
		or iname == "item_ristuls_devotion"
		or iname == "item_crimson_guard"
		or iname == "item_pipe"
		or iname == "item_black_king_bar"
		or iname == "item_shivas_guard"
		or iname == "item_watchers_gaze"
		or iname == "item_manta"
		or iname == "item_harpoon"
		or iname == "item_mask_of_madness"
end

function fight.legion_burst_items(hero, ctx, allow_fn, spell_enabled)
	if not hero or not ctx or not ctx.units or #ctx.units == 0 then return 0, nil end
	if NPC.HasState(hero, MUTED) then return 0, nil end
	local hx, hy = origin(hero)
	local units = ctx.units
	local focus = ctx.focus or fight.nearest(hx, hy, units)
	local d_foc = focus and dist(hx, hy, focus.x, focus.y) or 9999
	local n350 = hb.enemies_in(units, hx, hy, 350)
	local n600 = hb.enemies_in(units, hx, hy, 600)
	local n950 = hb.enemies_in(units, hx, hy, 950)
	if n950 == 0 and d_foc > 1150 then return 0, nil end

	local fired, first_nm = 0, nil
	local function can_use(iname, panic)
		local it = NPC.GetItem(hero, iname, true)
		if not it then return nil end
		local spec = fight.item_spec(it)
		if allow_fn and spec and not allow_fn(iname, spec, panic) then return nil end
		if not ready(hero, it) or fight.item_buff_active(hero,it) then return nil end
		return it
	end
	local function fire_nt(iname, panic)
		if fired >= 3 then return false end
		local it = can_use(iname, panic)
		if not it then return false end
		Ability.CastNoTarget(it, false, ctx.push == true, true, ctx.tag)
		mark(it)
		fired = fired + 1
		if not first_nm then first_nm = iname end
		return true
	end
	local function fire_toggle_on(iname)
		if fired >= 3 then return false end
		if fight.ext_armlet_active and fight.ext_armlet_active(iname) then return false end
		local it = can_use(iname)
		if not it or (Ability.GetToggleState and Ability.GetToggleState(it)) then return false end
		Ability.Toggle(it, false, ctx.push == true, true, ctx.tag)
		mark(it)
		fired = fired + 1
		if not first_nm then first_nm = iname end
		return true
	end

	-- Reserve the three instant orders for survival before boots and damage.
	-- Satanic: pop only when actually in melee range so Moment of Courage + right-clicks heal to 100%
	if (ctx.hp or 1) <= 0.58 and (n350 >= 1 or d_foc <= 310) then
		fire_nt("item_satanic")
	end
	-- BKB when trapped, low HP in heavy pack, or low HP on boss
	local immune = NPC.HasState(hero, MAGIC_IMMUNE)
	if not immune and (
		(ctx.trapped and (ctx.hp or 1) < 0.72)
		or ((ctx.hp or 1) < 0.44 and n600 >= 3)
		or (ctx.big and (ctx.hp or 1) < 0.55 and d_foc <= 600)
	) then
		immune = fire_nt("item_black_king_bar", true)
	end
	-- Manta Style: save the dispel when BKB has already covered the emergency
	local is_rooted = (Enum and Enum.ModifierState and Enum.ModifierState.MODIFIER_STATE_ROOTED
		and NPC.HasState(hero, Enum.ModifierState.MODIFIER_STATE_ROOTED)) == true
	if not immune and (is_rooted or (ctx.trapped and ctx.hp < 0.55)) then
		fire_nt("item_manta", true)
	end
	-- Berserker's Sabatons / Armlet toggle ON while fighting healthy
	if (ctx.hp or 1) >= 0.24 and (n600 >= 1 or d_foc <= 750) then
		fire_toggle_on("item_berserkers_sabatons")
		fire_toggle_on("item_armlet")
	end
	-- Phase Boots: pop for gap-close, body-phasing in packs, or armor while brawling
	if (d_foc >= 220 and d_foc <= 1150) or n350 >= 2 or ctx.kiting or (ctx.hp or 1) < 0.78 then
		fire_nt("item_phase_boots")
	end
	-- Blade Mail / Ristul's Devotion / Crimson Guard / Pipe / Shiva's Guard / Watcher's Gaze
	if n350 >= 2 or ctx.trapped or (n350 >= 1 and ((ctx.hp or 1) < 0.74 or ctx.big)) then
		fire_nt("item_blade_mail")
	end
	if n600 >= 2 or ctx.trapped or ctx.big or (n600 >= 1 and (ctx.hp or 1) < 0.78) then
		fire_nt("item_ristuls_devotion")
		fire_nt("item_crimson_guard")
		fire_nt("item_pipe")
	end
	if n600 >= 2 or (ctx.big and d_foc <= 650) or ctx.trapped then
		fire_nt("item_shivas_guard")
		fire_nt("item_watchers_gaze")
	end
	-- Harpoon: instant gap-close pull onto priority target/boss out of melee range
	if fired < 3 and not ctx.kiting and (ctx.hp or 1) >= 0.40 and focus and not focus.immune
		and d_foc >= 270 and d_foc <= 720 then
		local harp = can_use("item_harpoon")
		if harp and focus.npc and cast_route_ok(ctx.tag, harp, Entity.GetAbsOrigin(focus.npc)) then
			Ability.CastTarget(harp, focus.npc, false, ctx.push == true, true, ctx.tag)
			mark(harp)
			fired = fired + 1
			if not first_nm then first_nm = "item_harpoon" end
		end
	end
	-- Mask of Madness: ONLY when PTA, Overwhelming Odds & Gladiators Unite are all on CD/unavailable
	if fired < 3 and (n350 >= 1 or d_foc <= 320) and (ctx.hp or 1) >= 0.48 and not ctx.kiting
		and NPC.GetItem(hero, "item_mask_of_madness", true) then
		local pta_m = hb.find_ab(hero, {"legion_commander_press_the_attack"}, spell_enabled)
		local oo_m = hb.find_ab(hero, {"legion_commander_overwhelming_odds_dc", "legion_commander_overwhelming_odds"}, spell_enabled)
		local ult_m = hb.find_ab(hero, {"legion_commander_gladiators_unite"}, spell_enabled)
		local spells_ready = (pta_m and ready(hero, pta_m)) or (oo_m and ready(hero, oo_m))
			or (ult_m and ready(hero, ult_m) and precious_ok(ctx))
		if not spells_ready then
			fire_nt("item_mask_of_madness")
		end
	end
	return fired, first_nm
end
end
