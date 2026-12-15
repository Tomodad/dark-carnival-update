return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local special = scope.special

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
		local target = hb.urgent_save(hero, ctx, rng)
		if target then
			return hb.cast_tgt(sg, target, ctx)
		end
	end

	-- A low-health ally may not survive another offensive cast.
	local sw = hb.find_ab(hero, {"dazzle_shadow_wave_dc", "dazzle_shadow_wave"}, allow_fn)
	local can_wave=sw and hb.ready_ok(hero,sw,ctx)
	if can_wave then
		local hurt=hb.aid_target(hero,ctx,hb.ab_range(hero,sw,800),0.62,false)
		if hurt then
			local x,y=origin(hurt)
			if Entity.GetHealth(hurt)<Entity.GetMaxHealth(hurt)*0.46
				or hb.has_mod(hurt,"modifier_dazzle_shallow_grave") or hb.future_hits(units,x,y,380,0.2)>=2 then
				return hb.cast_tgt(sw,hurt,ctx)
			end
		end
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
	if np and not ctx.dodge_pending and not ctx.trapped and hb.ready_ok(hero, np, ctx) and (precious_ok(ctx) or ctx.hp < 0.45 or (sigil and (#units >= 2 or ctx.big))) then
		local near = fight.nearest(hx, hy, units)
		if near then
			local dx, dy = near.x - hx, near.y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			return hb.cast_pos(np, hx + dx / dl * 200, hy + dy / dl * 200, ctx)
		end
	end
	return false
end

hb.DISPATCH.dazzle = hb.dazzle
end
