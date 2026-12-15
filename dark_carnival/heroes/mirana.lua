return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local has, attack_damage, B_POINT, special = scope.has, scope.attack_damage, scope.B_POINT, scope.special

-- =============================================================================
-- MIRANA: Celestial Quiver autocast -> Solar Flare -> Sacred Arrow ->
--         Starstorm (+ Starcaller!) -> Safe Leap (+ Moonstrider Saddle!)
-- =============================================================================
function hb.mirana(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Solar Flare (Dark Carnival team AS + dmg ultimate; Sunburst Quiver amps heavily!)
	local flare = hb.find_ab(hero, {"mirana_solar_flare"}, allow_fn)
	if flare and hb.ready_ok(hero, flare, ctx) and (precious_ok(ctx) or hb.has_mod(hero, "modifier_item_dark_carnival_relic_sunburst_quiver")) then
		local sunb = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sunburst_quiver")
		if hb.enemies_in(units, hx, hy, 1050) >= (sunb and 2 or 3) or ctx.big then
			return hb.cast_nt(flare, ctx)
		end
	end

	-- 2) Sacred Arrow
	local arr = hb.find_ab(hero, {"mirana_arrow"}, allow_fn)
	if arr and hb.ready_ok(hero, arr, ctx) and not ctx.dodge_pending then
		local x,y = fight.best_line(hx,hy,units,140,1500,950,0.25,ctx.focus)
		if x then
			local _,first = hb.line_hits(ctx,x,y,70,0.25,950)
			if first and not first.immune and (fight.elite(first) or
				(ctx.mana>=0.35 and not ctx.big and first.hp>attack_damage(hero))) then
				return hb.cast_pos(arr,x,y,ctx)
			end
		end
	end

	-- 3) Starstorm: handles BOTH standard NO_TARGET and Starcaller's Sight (POINT channeled)!
	local star = hb.find_ab(hero, {"mirana_starfall_dc", "mirana_starfall"}, allow_fn)
	if star and hb.ready_ok(hero, star, ctx) then
		local beh = hb.ab_beh(star)
		if has(beh, B_POINT) then
			if ctx.hp>=0.48 and hb.can_channel(ctx,300) then
				local rng = hb.ab_range(hero, star, 900)
				local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.3, ctx.focus)
				if x and (hits >= 2 or sc >= 2.4) then
					return hb.cast_pos(star, x, y, ctx)
				end
			end
		else
			local n_s, sc_s = hb.future_hits(units,hx,hy,hb.radius(star,620),Ability.GetCastPoint(star,false) or 0)
			if n_s >= 2 or sc_s >= 2.4 or (n_s >= 1 and ctx.mana >= 0.35) then
				return hb.cast_nt(star, ctx)
			end
		end
	end

	-- 4) Safe Leap (escape if swarmed at low HP, or Moonstrider Saddle invuln + team buff!)
	local leap = hb.find_ab(hero, {"mirana_leap"}, allow_fn)
	if leap and hb.ready_ok(hero, leap, ctx) then
		local fx, fy = hb.hero_forward(hero)
		if fx then
			local length=scope.special(leap,{"leap_distance"})
			if length<=0 then length=550 end
			local lx,ly=hx+fx*length,hy+fy*length
			local land_n = hb.future_hits(units,lx,ly,300,0.35)
			local close_n = hb.enemies_in(units, hx, hy, 320)
			local moon = hb.has_mod(hero, "modifier_item_dark_carnival_relic_moonstrider_saddle")
			if land_n == 0 and fight.safe_dash(ctx, lx, ly, true) and ((close_n >= 2 and ctx.hp < 0.55) or (moon and ctx.big and close_n >= 1)) then
				return hb.cast_nt(leap, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.mirana = hb.mirana
end
