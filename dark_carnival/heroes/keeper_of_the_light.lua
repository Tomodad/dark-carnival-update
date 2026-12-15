return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_UNIT, B_POINT = scope.dist, scope.has, scope.B_UNIT, scope.B_POINT
local ready, mark = scope.ready, scope.mark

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
		local ally=not fight.brawl and hb.best_ally(hero,hb.ab_range(hero,ch,900),"mana",units)
		if ally and has(hb.ab_beh(ch),B_UNIT) and ctx.mana>=0.35
			and (NPC.GetMana(ally) or 0)<(NPC.GetMaxMana(ally) or 0)*0.22 then
			return hb.cast_tgt(ch,ally,ctx)
		end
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

-- KotL safety helper: if channeling regular Illuminate while swarmed at low HP or standing in danger,
-- release Illuminate early so it blasts the wave AND lets KotL dodge instead of dying mid-channel!
function fight.kotl_check_release(hero, units, tag, push, danger_fn)
	if not hero or not Entity.IsAlive(hero) then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if not hname:find("keeper_of_the_light", 1, true) then return false end
	if not NPC.IsChannellingAbility(hero) then return false end
	local rel = NPC.GetAbility(hero, "keeper_of_the_light_illuminate_end")
		or NPC.GetAbility(hero, "keeper_of_the_light_spirit_form_illuminate_end")
	if not rel or Ability.IsHidden(rel) or not ready(hero, rel) then return false end
	local hx, hy = origin(hero)
	local hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))
	local in_hazard = danger_fn and (danger_fn(hx, hy) or 0) > 0
	local swarmed = false
	if hp < 0.58 and units then
		for i = 1, #units do
			if dist(hx, hy, units[i].x, units[i].y) <= 270 then swarmed = true; break end
		end
	end
	if in_hazard or swarmed then
		Ability.CastNoTarget(rel, false, push == true, true, tag or "dc_kotl")
		mark(rel)
		return true
	end
	return false
end

hb.DISPATCH.keeper_of_the_light = hb.kotl
end
