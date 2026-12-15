return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_UNIT, B_NO_TARGET = scope.dist, scope.has, scope.B_UNIT, scope.B_NO_TARGET
local TEAM_ENEMY_BIT, special = scope.TEAM_ENEMY_BIT, scope.special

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
			local cleanse=scope.special(bg,{"strong_dispel"})>0
			local save=hb.aid_target(hero,ctx,rng,0.38,cleanse)
			if save then return hb.cast_tgt(bg,save,ctx) end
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
		local count,elite=hb.contact(ctx,360,0.35)
		if not ctx.kiting and not ctx.dodge_pending and (count>=2 or elite) then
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

hb.DISPATCH.marci = hb.marci
end
