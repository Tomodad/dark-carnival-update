return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local precious_ok, has, B_POINT, B_UNIT = scope.precious_ok, scope.has, scope.B_POINT, scope.B_UNIT

--#region Heroes: Supports (Oracle, Dazzle, Keeper of the Light, Crystal Maiden, Dark Seer)

-- =============================================================================
-- ORACLE: False Promise -> Purifying Flames heal-spam -> FRIENDLY Fate's Edict (+ Fatespinner) ->
--         Rain of Destiny -> Fortune's End (+ Wheel of Fortune)
-- =============================================================================
-- Rank both the caster and allies. Do not spend two emergency saves on the same unit.
local function urgent_save(hero, ctx, rng)
	local hx,hy = origin(hero)
	local pick, best
	local function consider(a)
		if not Entity.IsAlive(a) or Entity.IsDormant(a) or NPC.IsIllusion(a)
			or Entity.GetTeamNum(a) ~= Entity.GetTeamNum(hero)
			or NPC.HasState(a, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then return end
		local hp = Entity.GetHealth(a) / math.max(1,Entity.GetMaxHealth(a))
		if hp >= 0.34 or hb.has_mod(a,"modifier_dazzle_shallow_grave")
			or hb.has_mod(a,"modifier_oracle_false_promise") or hb.has_mod(a,"modifier_oracle_false_promise_timer") then return end
		local x,y = origin(a)
		if dist(hx,hy,x,y) > rng then return end
		local pressure = hb.enemies_in(ctx.units,x,y,480)
		local score = 1-hp + math.min(3,pressure)*0.04 + (NPC.IsStunned(a) and 0.10 or 0)
		if not best or score > best then best,pick = score,a end
	end
	consider(hero)
	for _,a in ipairs(fight.heroes()) do if a ~= hero then consider(a) end end
	return pick
end

function hb.oracle(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) False Promise: emergency save on low HP, OR off-CD permanent stage-amp stacking with False Prophet's Manuscripts!
	local fp = hb.find_ab(hero, {"oracle_false_promise_dc", "oracle_false_promise"}, allow_fn)
	if fp and hb.ready_ok(hero, fp, ctx) then
		local rng = hb.ab_range(hero, fp, 850)
		local ms = hb.has_mod(hero, "modifier_item_dark_carnival_relic_false_prophets_manuscripts")
		local target = urgent_save(hero, ctx, rng)
		if target then
			return hb.cast_tgt(fp, target, ctx)
		elseif ms and hb.enemies_in(units, hx, hy, 1100) >= 1 then
			-- False Prophet's Manuscripts gives 1.5x stronger permanent MS + dmg amp on Oracle (or frontline ally)!
			return hb.cast_tgt(fp, hero, ctx)
		end
	end

	-- 2) Purifying Flames on any False-Promised ally IMMEDIATELY (zero damage, 2x amplified heal!)
	local pf = hb.find_ab(hero, {"oracle_purifying_flames_dc", "oracle_purifying_flames"}, allow_fn)
	if pf and hb.ready_ok(hero, pf, ctx) then
		local rng = hb.ab_range(hero, pf, 850)
		local team = Entity.GetTeamNum(hero)
		for _, a in ipairs(fight.heroes()) do
			if Entity.IsAlive(a) and not Entity.IsDormant(a) and not NPC.IsIllusion(a) and Entity.GetTeamNum(a) == team then
				local ax, ay = origin(a)
				if dist(hx, hy, ax, ay) <= rng and (hb.has_mod(a, "modifier_oracle_false_promise")
					or hb.has_mod(a, "modifier_oracle_false_promise_timer")) then
					return hb.cast_tgt(pf, a, ctx)
				end
			end
		end
	end

	-- 3) Fate's Edict (Dark Carnival: FRIENDLY-ONLY damage reduction shield + Fatespinner AoE reflect!)
	local fe = hb.find_ab(hero, {"oracle_fates_edict_dc"}, allow_fn)
	if fe and hb.ready_ok(hero, fe, ctx) then
		local rng = hb.ab_range(hero, fe, 700)
		local refl = hb.has_mod(hero, "modifier_item_dark_carnival_relic_fatespinners_threads")
		local ally = hb.best_ally(hero, rng, refl and "frontline" or "hurt", units)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and (ahp < 0.72 or (refl and ctx.big)) and not hb.has_mod(ally, "modifier_oracle_fates_edict") then
			return hb.cast_tgt(fe, ally, ctx)
		elseif (ctx.hp < 0.72 or (refl and hb.enemies_in(units, hx, hy, 450) >= 2))
			and not hb.has_mod(hero, "modifier_oracle_fates_edict") then
			return hb.cast_tgt(fe, hero, ctx)
		end
	end

	-- 4) Rain of Destiny (heals allies + damages enemies in AoE!)
	local rod = hb.find_ab(hero, {"oracle_rain_of_destiny_dc", "oracle_rain_of_destiny"}, allow_fn)
	if rod and hb.ready_ok(hero, rod, ctx) then
		local rng = hb.ab_range(hero, rod, 650)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			return hb.cast_pos(rod, x, y, ctx)
		end
	end

	-- Flames deals damage before healing. Never gamble on an unprotected ally.
	if pf and hb.ready_ok(hero,pf,ctx) then
		local rng=hb.ab_range(hero,pf,850)
		local ally=hb.aid_target(hero,ctx,rng,0.78,false)
		if ally and (hb.has_mod(ally,"modifier_oracle_fates_edict")
			or hb.has_mod(ally,"modifier_oracle_fates_edict_dc")) then return hb.cast_tgt(pf,ally,ctx) end
		local u=fight.best_unit(hx,hy,units,rng,0,ctx.focus,true)
		local damage=scope.special(pf,{"damage"})
		if u and (u.big or u.hero or (damage>0 and u.hp<=damage*0.65)) then return hb.cast_tgt(pf,u.npc,ctx) end
	end

	-- 6) Fortune's End (AoE root + dispel + crit with Wheel of Fortune!)
	local fend = hb.find_ab(hero, {"oracle_fortunes_end_dc", "oracle_fortunes_end"}, allow_fn)
	if fend and hb.ready_ok(hero, fend, ctx) and hb.can_channel(ctx,250) then
		local rng = hb.ab_range(hero, fend, 850)
		local u = fight.best_unit(hx, hy, units, rng, 300, ctx.focus, true)
		if u then return hb.cast_tgt(fend, u.npc, ctx) end
	end
	return false
end

-- =============================================================================
-- DAZZLE: Shallow Grave -> Poison Touch (debuff FIRST + Hexbloom!) ->
--         Shadow Wave (+ Dezun Charm barrier!) -> Nothl Projection
-- =============================================================================
function hb.dazzle(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Shallow Grave on critical ally / self (Gravedigger's Cloak heals on kills under Grave!)
	local sg = hb.find_ab(hero, {"dazzle_shallow_grave"}, allow_fn)
	if sg and hb.ready_ok(hero, sg, ctx) then
		local rng = hb.ab_range(hero, sg, 900)
		local target = urgent_save(hero, ctx, rng)
		if target then
			return hb.cast_tgt(sg, target, ctx)
		end
	end

	-- A low-health ally may not survive another offensive cast.
	local sw = hb.find_ab(hero, {"dazzle_shadow_wave_dc", "dazzle_shadow_wave"}, allow_fn)
	local can_wave=sw and hb.ready_ok(hero,sw,ctx)
	if can_wave then
		local hurt=hb.aid_target(hero,ctx,hb.ab_range(hero,sw,800),0.46,false)
		if hurt then return hb.cast_tgt(sw,hurt,ctx) end
	end

	-- 2) Poison Touch applies Weave and spreads Hexbloom.
	local pt = hb.find_ab(hero, {"dazzle_poison_touch"}, allow_fn)
	if pt and hb.ready_ok(hero, pt, ctx) then
		local rng = hb.ab_range(hero, pt, 700)
		local u = fight.best_unit(hx, hy, units, rng, 280, ctx.focus, true)
		if u then return hb.cast_tgt(pt, u.npc, ctx) end
	end

	-- 3) Shadow Wave (heal hurt ally OR bounce off frontline ally surrounded by melee for huge physical AoE!)
	if can_wave then
		local wave_radius=scope.special(sw,{"damage_radius"})
		if wave_radius<=0 then wave_radius=185 end
		local rng = hb.ab_range(hero, sw, 800)
		local ally_h = hb.best_ally(hero, rng, "hurt", units)
		local ahp = ally_h and (Entity.GetHealth(ally_h) / math.max(1, Entity.GetMaxHealth(ally_h))) or 1
		if ally_h and ahp < 0.72 then
			return hb.cast_tgt(sw, ally_h, ctx)
		elseif ctx.hp < 0.72 then
			return hb.cast_tgt(sw, hero, ctx)
		else
			local ally_f = hb.best_ally(hero, rng, "frontline", units)
			if ally_f then
				local ax, ay = origin(ally_f)
				if hb.enemies_in(units, ax, ay, wave_radius) >= 2 then
					return hb.cast_tgt(sw, ally_f, ctx)
				end
			end
			if hb.enemies_in(units, hx, hy, wave_radius) >= 2 then
				return hb.cast_tgt(sw, hero, ctx)
			end
		end
	end

	-- 4) Nothl Projection (safe offset point cast in big fight or low HP; Nothl Sigil boosts soul lifesteal -> eager!)
	local np = hb.find_ab(hero, {"dazzle_nothl_projection_dc"}, allow_fn)
	local sigil = hb.has_mod(hero, "modifier_item_dark_carnival_relic_nothl_sigil")
	if np and hb.ready_ok(hero, np, ctx) and (precious_ok(ctx) or ctx.hp < 0.45 or (sigil and (#units >= 2 or ctx.big))) then
		local near = fight.nearest(hx, hy, units)
		if near then
			local dx, dy = near.x - hx, near.y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			return hb.cast_pos(np, hx + dx / dl * 200, hy + dy / dl * 200, ctx)
		end
	end
	return false
end

-- =============================================================================
-- KEEPER OF THE LIGHT: Spirit Form (+ Wizard's Staff) -> Chakra Magic (+ Prayer Beads) ->
--                      Radiant Bind (magic amp FIRST!) -> Blinding Light -> Illuminate -> Will-o-Wisp
-- =============================================================================
function hb.kotl(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Spirit Form FIRST (makes Illuminate instant/unchanneled; Wizard's Staff deals AoE aura damage!)
	local sf = hb.find_ab(hero, {"keeper_of_the_light_spirit_form"}, allow_fn)
	local wstaff = hb.has_mod(hero, "modifier_item_dark_carnival_relic_wizards_staff")
	if sf and hb.ready_ok(hero, sf, ctx) and (precious_ok(ctx) or #units >= (wstaff and 2 or 3)) then
		return hb.cast_nt(sf, ctx)
	end

	-- 2) Chakra Magic (self CDR + mana battery, or mana-starved ally; Prayer Beads hits extra heroes!)
	local ch = hb.find_ab(hero, {"keeper_of_the_light_chakra_magic"}, allow_fn)
	if ch and hb.ready_ok(hero, ch, ctx) then
		if fight.cast_spell(ch, ctx) then return true, 0.25, false end
	end

	-- 3) Radiant Bind (Dark Carnival: POINT | AOE magic-resistance reduction debuff FIRST!)
	local rb = hb.find_ab(hero, {"keeper_of_the_light_radiant_bind_dc", "keeper_of_the_light_radiant_bind"}, allow_fn)
	if rb and hb.ready_ok(hero, rb, ctx) then
		local rng = hb.ab_range(hero, rb, 750)
		local beh = hb.ab_beh(rb)
		if has(beh, B_POINT) then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, hb.radius(rb,300), rng, 0.2, ctx.focus)
			if x and (hits >= 2 or sc >= 2.2) then
				return hb.cast_pos(rb, x, y, ctx)
			end
		elseif has(beh, B_UNIT) then
			local u = fight.best_unit(hx, hy, units, rng, 0, ctx.focus, true)
			if u then return hb.cast_tgt(rb, u.npc, ctx) end
		end
	end

	-- 4) Will-o-Wisp (Scepter AoE sleep/control on dense pack or boss)
	local wisp = hb.find_ab(hero, {"keeper_of_the_light_will_o_wisp"}, allow_fn)
	if wisp and hb.ready_ok(hero, wisp, ctx) and precious_ok(ctx) then
		local rng = hb.ab_range(hero, wisp, 900)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 650, rng, 0.4, ctx.focus)
		if x and (hits >= 4 or sc >= 3.5) then
			return hb.cast_pos(wisp, x, y, ctx)
		end
	end

	-- 5) Blinding Light (knockback + miss; Sanctified Shroud grants allies inside a damage barrier!)
	local bl = hb.find_ab(hero, {"keeper_of_the_light_blinding_light"}, allow_fn)
	if bl and hb.ready_ok(hero, bl, ctx) then
		local rng = hb.ab_range(hero, bl, 600)
		local shroud = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sanctified_shroud")
		if shroud then
			local ally = hb.aid_target(hero,ctx,rng,0.65,false)
			if ally then
				local ax, ay = origin(ally)
				if hb.future_hits(units, ax, ay, hb.radius(bl,550), 0.2) >= 1 then
					return hb.cast_pos(bl, ax, ay, ctx)
				end
			end
		end
		local x, y, sc, hits = fight.best_circle(hx, hy, units, hb.radius(bl,550), rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or hb.enemies_in(units, hx, hy, 350) >= 1) then
			return hb.cast_pos(bl, x, y, ctx)
		end
	end

	-- 6) Illuminate (prefer Spirit Form instant Illuminate; regular Illuminate only when safe!)
	local ill_sf = hb.find_ab(hero, {"keeper_of_the_light_spirit_form_illuminate"}, allow_fn)
	local ill = ill_sf or hb.find_ab(hero, {"keeper_of_the_light_illuminate"}, allow_fn)
	if ill and hb.ready_ok(hero, ill, ctx) then
		local is_sf = (ill == ill_sf) or hb.has_mod(hero, "modifier_keeper_of_the_light_spirit_form")
		if is_sf or (ctx.hp >= 0.48 and hb.can_channel(ctx,320)) then
			local x, y, sc, hits = fight.best_line(hx, hy, units, 375, 1550, 900, 0.65, ctx.focus)
			if x and (hits >= 2 or sc >= 2.0) then
				return hb.cast_pos(ill, x, y, ctx)
			end
		end
	end
	return false
end

-- =============================================================================
-- CRYSTAL MAIDEN: Chilling Cane toggle -> Brilliance Aura -> Frostbite (+ Igloo) ->
--                 Crystal Nova (+ Frosty Locket) -> Freezing Field (+ Arctic Coat POINT!)
-- =============================================================================
end
