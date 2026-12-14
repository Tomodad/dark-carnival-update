return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_UNIT, attack_damage = scope.dist, scope.has, scope.B_UNIT, scope.attack_damage
local B_POINT, B_NO_TARGET, TEAM_ENEMY_BIT, B_PASSIVE = scope.B_POINT, scope.B_NO_TARGET, scope.TEAM_ENEMY_BIT, scope.B_PASSIVE

--#region Heroes: Agile (Kez, Marci, Void Spirit, Slark, Ursa, Troll Warlord)

-- =============================================================================
-- KEZ: Dual-stance Katana + Sai brain!
--   Katana: Echo Slash (+ Resonant Uchigatana) -> Grappling Claw (+ Kraw's Old Faithful) ->
--           Kazurai Katana active burst -> Raptor Dance (debuff-immune AoE slash!)
--   Sai:    Raven's Veil (+ Shadowhawk's Charm team buff!) -> Falcon Rush -> Talon Toss (bouncing silence!)
--   Never spams Shodo Sai (which disarms Kez!). Smartly swaps stance when current skills are on CD!
-- =============================================================================
function hb.kez(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- Katana stance abilities (visible when holding Katana)
	local rdance = hb.find_ab(hero, {"kez_raptor_dance"}, allow_fn)
	if rdance and hb.ready_ok(hero, rdance, ctx) and precious_ok(ctx) then
		if hb.enemies_in(units, hx, hy, 450) >= 3 or (ctx.big and hb.enemies_in(units, hx, hy, 450) >= 1) then
			return hb.cast_nt(rdance, ctx)
		end
	end

	local eslash = hb.find_ab(hero, {"kez_echo_slash"}, allow_fn)
	if eslash and hb.ready_ok(hero, eslash, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, 620, 0, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.25) then
			return hb.cast_pos(eslash, x, y, ctx)
		end
	end

	local gclaw = hb.find_ab(hero, {"kez_grappling_claw"}, allow_fn)
	if gclaw and hb.ready_ok(hero, gclaw, ctx) and ctx.hp >= 0.40 and not ctx.kiting then
		local rng = hb.ab_range(hero, gclaw, 800)
		local kraw = hb.has_mod(hero, "modifier_item_dark_carnival_relic_kraws_old_faithful")
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
		if u and dist(hx, hy, u.x, u.y) >= (kraw and 155 or 220) and fight.safe_dash(ctx,u.x,u.y) then
			return hb.cast_tgt(gclaw, u.npc, ctx)
		end
	end

	local kkat = hb.find_ab(hero, {"kez_kazurai_katana"}, allow_fn)
	if kkat and hb.ready_ok(hero, kkat, ctx) and has(hb.ab_beh(kkat), B_UNIT) then
		local u = fight.best_unit(hx, hy, units, 300, 0, ctx.focus, false)
		if u and (u.big or u.hero or (u.hp or 0) > attack_damage(hero) * 2.0) then
			return hb.cast_tgt(kkat, u.npc, ctx)
		end
	end

	-- Sai stance abilities (visible when holding Sai)
	-- Adept's Talon souvenir: Shodo Sai parries ANY damage type + applies 50% lifesteal mark -> defensive parry!
	if hb.has_mod(hero, "modifier_item_dark_carnival_relic_adepts_talon") then
		local shodo = hb.find_ab(hero, {"kez_shodo_sai"}, allow_fn)
		if shodo and hb.ready_ok(hero, shodo, ctx) then
			local n_close = hb.enemies_in(units, hx, hy, 420)
			if (ctx.hp < 0.56 and n_close >= 1) or n_close >= 3 then
				local near = fight.nearest(hx, hy, units)
				if near and has(hb.ab_beh(shodo), B_POINT) then
					return hb.cast_pos(shodo, near.x, near.y, ctx)
				elseif has(hb.ab_beh(shodo), B_NO_TARGET) then
					return hb.cast_nt(shodo, ctx)
				end
			end
		end
	end

	local rveil = hb.find_ab(hero, {"kez_ravens_veil"}, allow_fn)
	local shawk = hb.has_mod(hero, "modifier_item_dark_carnival_relic_shadowhawks_charm")
	if rveil and hb.ready_ok(hero, rveil, ctx) and (precious_ok(ctx) or ctx.hp < 0.45 or shawk) then
		if hb.enemies_in(units, hx, hy, 650) >= (shawk and 1 or 2) or ctx.hp < 0.45 then
			return hb.cast_nt(rveil, ctx)
		end
	end

	local frush = hb.find_ab(hero, {"kez_falcon_rush"}, allow_fn)
	if frush and hb.ready_ok(hero, frush, ctx) then
		if hb.enemies_in(units, hx, hy, 600) >= 1 then
			return hb.cast_nt(frush, ctx)
		end
	end

	local ttoss = hb.find_ab(hero, {"kez_talon_toss"}, allow_fn)
	if ttoss and hb.ready_ok(hero, ttoss, ctx) then
		local rng = hb.ab_range(hero, ttoss, 1100)
		local u = fight.best_unit(hx, hy, units, rng, 350, ctx.focus, true)
		if u then return hb.cast_tgt(ttoss, u.npc, ctx) end
	end

	-- Smart weapon swap: if current stance spells are all on CD and >= 2.2s since last swap, flip to the other stance!
	local sw = hb.find_ab(hero, {"kez_switch_weapons"}, allow_fn)
	if sw and hb.ready_ok(hero, sw, ctx) and (t - (hb.stance_t or -99)) >= 2.2 and hb.enemies_in(units, hx, hy, 750) >= 1 then
		hb.stance_t = t
		return hb.cast_nt(sw, ctx)
	end
	return false
end

-- =============================================================================
-- MARCI: Grapple Throw (Porter's Gauntlets) -> Bodyguard (NO_TARGET or ally) ->
--        Unleash -> Special Delivery -> Enemy-only Dispose
-- =============================================================================
function hb.marci(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Grapple Throw (Porter's Gauntlets souvenir): throw held units immediately into densest enemy pack!
	local gthrow = hb.find_ab(hero, {"marci_grapple_throw_dc"}, allow_fn)
	if gthrow and hb.ready_ok(hero, gthrow, ctx) then
		local rng = hb.ab_range(hero, gthrow, 650)
		local x, y, _, hits = fight.best_circle(hx, hy, units, 300, rng, 0.25, ctx.focus)
		if x and hits >= 1 then
			return hb.cast_pos(gthrow, x, y, ctx)
		end
		return hb.cast_pos(gthrow, hx, hy, ctx)
	end

	-- 2) Bodyguard: handles BOTH Royal Escort Sash (NO_TARGET aura) and standard UNIT_TARGET!
	local bg = hb.find_ab(hero, {"marci_bodyguard_dc", "marci_bodyguard"}, allow_fn)
	if bg and hb.ready_ok(hero, bg, ctx) then
		local beh = hb.ab_beh(bg)
		if has(beh, B_NO_TARGET) and not has(beh, B_UNIT) then
			if hb.enemies_in(units, hx, hy, 700) >= 1 then
				return hb.cast_nt(bg, ctx)
			end
		else
			local rng = hb.ab_range(hero, bg, 600)
			local ally = hb.best_ally(hero, rng, "frontline", units)
			if ally and (ctx.big or hb.enemies_in(units, hx, hy, 700) >= 2) then
				return hb.cast_tgt(bg, ally, ctx)
			elseif ctx.hp < 0.65 and hb.enemies_in(units, hx, hy, 600) >= 1 then
				return hb.cast_tgt(bg, hero, ctx)
			end
		end
	end

	-- 3) Unleash on boss or pack
	local ult = hb.find_ab(hero, {"marci_unleash"}, allow_fn)
	if ult and hb.ready_ok(hero, ult, ctx) and precious_ok(ctx) then
		if not ctx.kiting and (hb.enemies_in(units, hx, hy, 550) >= 2 or ctx.big) then
			return hb.cast_nt(ult, ctx)
		end
	end

	-- 3b) Springstep Boots souvenir: landing from Rebound (marci_companion_run) grants a full Unleash Fury combo
	--     or extends active Unleash by +3s! Bounce off a safe ally (or focus if allowed) onto the enemy cluster!
	local spring = hb.has_mod(hero, "modifier_item_dark_carnival_relic_springstep_boots")
	if ctx.hp >= 0.46 and not ctx.kiting then
		local reb = hb.find_ab(hero, {"marci_companion_run_dc", "marci_companion_run"}, allow_fn)
		if reb and hb.ready_ok(hero, reb, ctx) then
			local rng = hb.ab_range(hero, reb, 800)
			local anchor = hb.best_ally(hero, rng, "frontline", units)
			if not anchor and ctx.focus and dist(hx, hy, ctx.focus.x, ctx.focus.y) <= rng then
				local tteam = Ability.GetTargetTeam(reb) or 0
				if has(tteam, TEAM_ENEMY_BIT) then anchor = ctx.focus.npc end
			end
			if anchor then
				local ax, ay = origin(anchor)
				local x, y, sc, hits = fight.best_circle(ax, ay, units, 320, 680, 0.25, ctx.focus)
				if x and (hits >= (spring and 1 or 2) or sc >= 2.5) and hb.enemies_in(units, x, y, 280) <= 5
					and fight.safe_dash(ctx, ax, ay) and fight.safe_dash(ctx, x, y) then
					return hb.cast_vec_tgt(reb, anchor, x, y, ctx)
				end
			end
		end
	end

	-- 4) Special Delivery (Dark Carnival custom POINT courier nuke!)
	local sd = hb.find_ab(hero, {"marci_special_delivery_dc"}, allow_fn)
	if sd and hb.ready_ok(hero, sd, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 220, 1000, 900, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			return hb.cast_pos(sd, x, y, ctx)
		end
	end

	-- 5) Dispose (ENEMIES ONLY! Never grab allies!)
	local grap = hb.find_ab(hero, {"marci_grapple_dc", "marci_grapple"}, allow_fn)
	if grap and hb.ready_ok(hero, grap, ctx) then
		local rng = hb.ab_range(hero, grap, 185)
		local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
		if u and dist(hx, hy, u.x, u.y) <= rng + 40 then
			return hb.cast_tgt(grap, u.npc, ctx)
		end
	end
	return false
end

-- =============================================================================
-- VOID SPIRIT: Resonant Pulse (+ Reverberating Gloves!) -> Vector Aether Remnant ->
--              Dissimilate (dodge/nuke!) -> Safe Astral Step (+ Dimensional Blade / Aether Echoes)
-- =============================================================================
function hb.void_spirit(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Resonant Pulse (physical shield + AoE nuke; Reverberating Gloves adds huge AS!)
	local rp = hb.find_ab(hero, {"void_spirit_resonant_pulse_dc", "void_spirit_resonant_pulse"}, allow_fn)
	if rp and hb.ready_ok(hero, rp, ctx) then
		if hb.enemies_in(units, hx, hy, 500) >= 1 then
			return hb.cast_nt(rp, ctx)
		end
	end

	-- 2) Aether Remnant (VECTOR TARGETING: place at edge of cluster facing into pack!)
	local ar = hb.find_ab(hero, {"void_spirit_aether_remnant_dc", "void_spirit_aether_remnant"}, allow_fn)
	if ar and hb.ready_ok(hero, ar, ctx) then
		local rng = hb.ab_range(hero, ar, 850)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 260, rng, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.30) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local nx, ny = dx / dl, dy / dl
			return hb.cast_vec(ar, x - nx * 120, y - ny * 120, x + nx * 350, y + ny * 350, ctx)
		end
	end

	-- 3) Dissimilate (phase invuln dodge at low HP OR AoE slam on >= 3 enemies!)
	local dis = hb.find_ab(hero, {"void_spirit_dissimilate"}, allow_fn)
	if dis and hb.ready_ok(hero, dis, ctx) then
		local n_d = hb.enemies_in(units, hx, hy, 450)
		if (ctx.hp < 0.48 and n_d >= 1) or n_d >= 3 or (ctx.big and n_d >= 1) then
			return hb.cast_nt(dis, ctx)
		end
	end

	-- 4) Astral Step (dash through enemy line when safe; Dimensional Blade grants 3 huge 700u cleave attacks,
	--    Aether Echoes spawns Remnants at start+end -> fire eagerly on bosses/packs!)
	local as = hb.find_ab(hero, {"void_spirit_astral_step"}, allow_fn)
	if as and hb.ready_ok(hero, as, ctx) and ctx.hp >= 0.44 then
		local rng = hb.ab_range(hero, as, 900)
		if ctx.hp<0.65 and Ability.GetCurrentCharges then
			local ok, charges = pcall(Ability.GetCurrentCharges, as)
			if ok and charges==1 then return false end
		end
		local eager_step = hb.has_mod(hero, "modifier_item_dark_carnival_relic_dimensional_blade")
			or hb.has_mod(hero, "modifier_item_dark_carnival_relic_aether_echoes")
		local x, y, sc, hits = fight.best_line(hx, hy, units, 200, rng, 0, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or (eager_step and (hits >= 1 and (ctx.big or sc >= 1.5)))) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local step_d = math.min(rng - 40, math.max(300, dl + 140))
			local lx, ly = hx + dx / dl * step_d, hy + dy / dl * step_d
			if hb.enemies_in(units, lx, ly, 260) <= 3 and fight.safe_dash(ctx, lx, ly) then
				return hb.cast_pos(as, lx, ly, ctx)
			end
		end
	end
	return false
end

-- =============================================================================
-- SLARK: Saltwater Shiv autocast -> Shadow Dance save -> Depth Shroud ->
--        Dark Pact (dispel + AoE heal!) -> Facing-checked Pounce
-- =============================================================================
function hb.slark(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Shadow Dance (untargetable + massive regen!)
	local sd = hb.find_ab(hero, {"darkcarnival_slark_shadow_dance", "slark_shadow_dance"}, allow_fn)
	if sd and hb.ready_ok(hero, sd, ctx) then
		if ctx.hp < 0.46 or (ctx.big and ctx.hp < 0.62 and hb.enemies_in(units, hx, hy, 450) >= 2) then
			return hb.cast_nt(sd, ctx)
		end
	end

	-- 2) Depth Shroud (Shard AoE cloud on hurt ally or self)
	local ds = hb.find_ab(hero, {"slark_depth_shroud"}, allow_fn)
	if ds and hb.ready_ok(hero, ds, ctx) then
		local rng = hb.ab_range(hero, ds, 800)
		local ally = hb.best_ally(hero, rng, "hurt", units)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and ahp < 0.45 then
			local ax, ay = origin(ally)
			return hb.cast_pos(ds, ax, ay, ctx)
		elseif ctx.hp < 0.50 and hb.enemies_in(units, hx, hy, 600) >= 1 then
			return hb.cast_pos(ds, hx, hy, ctx)
		end
	end

	-- 3) Dark Pact (strong dispel + AoE damage + heal per enemy hit!)
	local dp = hb.find_ab(hero, {"darkcarnival_slark_dark_pact", "slark_dark_pact"}, allow_fn)
	if dp and hb.ready_ok(hero, dp, ctx) then
		if hb.enemies_in(units, hx, hy, 350) >= 1 then
			return hb.cast_nt(dp, ctx)
		end
	end

	-- 4) Pounce (only when facing focus within leap range!)
	local pnc = hb.find_ab(hero, {"darkcarnival_slark_pounce", "slark_pounce"}, allow_fn)
	if pnc and hb.ready_ok(hero, pnc, ctx) and ctx.hp >= 0.36 and ctx.focus and not ctx.kiting then
		local fd = dist(hx, hy, ctx.focus.x, ctx.focus.y)
		if fd >= 110 and fd <= 620 then
			local fx, fy = hb.hero_forward(hero)
			if fx then
				local lead=math.min(0.55,fd/1100)
				local dx=ctx.focus.x-hx+(ctx.focus.vx or 0)*lead
				local dy=ctx.focus.y-hy+(ctx.focus.vy or 0)*lead
				local along=dx*fx+dy*fy
				local width=scope.special(pnc,{"pounce_radius","radius"})
				if width<=0 or width>300 then width=110 end
				if along>=0 and along<=620 and math.abs(dx*fy-dy*fx)<=width
					and fight.safe_dash(ctx, hx+fx*620, hy+fy*620) then
					return hb.cast_nt(pnc, ctx)
				end
			end
		end
	end
	return false
end

-- =============================================================================
-- URSA: Enrage (+ Rampage Paws!) -> Active Fury Swipes (Bear Scout's Sash!) ->
--       Overpower (+ Sharp Shredders!) -> Earthshock (+ Dirty Claws!)
-- =============================================================================
function hb.ursa(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Enrage (80% dmg reduction + status resist; Rampage Paws pulses Earthshock!)
	local enr = hb.find_ab(hero, {"ursa_enrage"}, allow_fn)
	if enr and hb.ready_ok(hero, enr, ctx) then
		local paws = hb.has_mod(hero, "modifier_item_dark_carnival_relic_rampage_paws")
		local n_close = hb.enemies_in(units, hx, hy, 450)
		if (ctx.hp < 0.54 and n_close >= 1) or (paws and (n_close >= 3 or ctx.big)) or (ctx.big and n_close >= 2) then
			return hb.cast_nt(enr, ctx)
		end
	end

	-- 2) Active Fury Swipes (Bear Scout's Sash souvenir: summons invulnerable bear cubs!)
	local fs = hb.find_ab(hero, {"ursa_fury_swipes_dc", "ursa_fury_swipes"}, allow_fn)
	if fs and hb.ready_ok(hero, fs, ctx) and has(hb.ab_beh(fs), B_NO_TARGET) and not has(hb.ab_beh(fs), B_PASSIVE) then
		if hb.enemies_in(units, hx, hy, 850) >= 1 then
			return hb.cast_nt(fs, ctx)
		end
	end

	-- 3) Overpower (keep permanently active in melee/approach; refreshes on kill with Sharp Shredders!)
	local op = hb.find_ab(hero, {"ursa_overpower"}, allow_fn)
	if op and hb.ready_ok(hero, op, ctx) and not hb.has_mod(hero, "modifier_ursa_overpower") then
		if not ctx.kiting and hb.enemies_in(units, hx, hy, 650) >= 1 then
			return hb.cast_nt(op, ctx)
		end
	end

	-- 4) Earthshock (Dirty Claws adds Fury Swipes burst + spell lifesteal!)
	local es = hb.find_ab(hero, {"ursa_earthshock"}, allow_fn)
	if es and hb.ready_ok(hero, es, ctx) then
		if fight.contact_targets(es, units, hx, hy, 385) >= 1 then
			return hb.cast_nt(es, ctx)
		end
	end
	return false
end

-- =============================================================================
-- TROLL WARLORD: Battle Trance (+ Hypnotic Salts!) -> Smart Berserker's Rage stance
--                (+ Trick Hatchets!) -> Whirling Axes Melee / Ranged (+ Berserker's Kit!)
-- =============================================================================
end
