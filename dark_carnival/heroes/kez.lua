return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_UNIT, attack_damage = scope.dist, scope.has, scope.B_UNIT, scope.attack_damage
local B_POINT, B_NO_TARGET = scope.B_POINT, scope.B_NO_TARGET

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
		local count,elite=hb.contact(ctx,hb.radius(rdance,450),0.45)
		if not ctx.dodge_pending and (count>=3 or elite or (count>=1 and ctx.hp<0.38)) then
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
		if not ctx.kiting and hb.future_hits(units,hx,hy,600,0.3)>=1 then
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
	if sw and not ctx.dodge_pending and not hb.has_mod(hero,"modifier_kez_falcon_rush_buff") and hb.ready_ok(hero, sw, ctx) and (t - (hb.stance_t or -99)) >= 2.2 and hb.enemies_in(units, hx, hy, 750) >= 1 then
		local ok,cp,instant=hb.cast_nt(sw,ctx)
		if ok then hb.stance_t=t end
		return ok,cp,instant
	end
	return false
end

hb.DISPATCH.kez = hb.kez
end
