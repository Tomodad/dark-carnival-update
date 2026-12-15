return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, fighting_range, special = scope.dist, scope.fighting_range, scope.special

-- =============================================================================
-- SNAPFIRE: Lil' Shredder (boss armor shred!) -> Scatterblast ->
--           Safe Firesnap Cookie (+ Sugarsnaps!) -> Safe Mortimer Kisses (+ Autocannon!)
-- =============================================================================
function hb.snapfire(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Lil' Shredder (shreds boss armor + huge Spread Shooter AoE!)
	local shred = hb.find_ab(hero, {"snapfire_lil_shredder"}, allow_fn)
	if shred and hb.ready_ok(hero, shred, ctx) then
		if not ctx.kiting and not ctx.snap_volley and (ctx.snap_shot or hb.enemies_in(units, hx, hy, fighting_range(ctx)-100) >= 1) then
			return hb.cast_nt(shred, ctx)
		end
	end

	-- 2) Scatterblast
	if ctx.snap_shot or ctx.snap_volley then return false end
	local blast = hb.find_ab(hero, {"snapfire_scatterblast"}, allow_fn)
	if blast and hb.ready_ok(hero, blast, ctx) then
		local rng = hb.ab_range(hero, blast, 800)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 280, rng, 1800, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.30) then
			return hb.cast_pos(blast, x, y, ctx)
		end
	end

	-- 3) Firesnap Cookie
	local cook = hb.find_ab(hero, {"snapfire_firesnap_cookie"}, allow_fn)
	if cook and hb.ready_ok(hero, cook, ctx) then
		local rng = hb.ab_range(hero, cook, 700)
		local sugar = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sugarsnaps")
		if sugar and ctx.hp < 0.58 then
			local fx, fy = hb.hero_forward(hero)
			if fx and hb.enemies_in(units, hx + fx * 420, hy + fy * 420, 280) <= 1
				and fight.safe_dash(ctx,hx+fx*420,hy+fy*420,true) then
				return hb.cast_tgt(cook, hero, ctx)
			end
		end
		local ally = hb.best_ally(hero, rng, sugar and "hurt" or "frontline", units)
		if ally then
			local ax, ay = origin(ally)
			local fx,fy=hb.hero_forward(ally)
			local jump=scope.special(cook,{"jump_horizontal_distance","jump_distance"})
			if jump<=0 then jump=420 end
			if fx then
				local x,y=ax+fx*jump,ay+fy*jump
				local n,score=hb.future_hits(units,x,y,300,0.5)
				local healthy=Entity.GetHealth(ally)>=Entity.GetMaxHealth(ally)*0.45
				if healthy and (n>=2 or score>=2.8) and (not ctx.danger_fn or (ctx.danger_fn(x,y) or 0)<=0.25) then
					return hb.cast_tgt(cook,ally,ctx)
				end
			end
		end
	end

	-- 4) Safe Mortimer Kisses (Autocannon souvenir fires rapid volleys -> eager on bosses too!)
	local ult = hb.find_ab(hero, {"snapfire_mortimer_kisses"}, allow_fn)
	local autocan = hb.has_mod(hero, "modifier_item_dark_carnival_relic_autocannon")
	if not ctx.snap_in_range and ult and hb.ready_ok(hero, ult, ctx) and not ctx.kiting and ctx.hp >= 0.48 and (precious_ok(ctx) or autocan) then
		if hb.can_channel(ctx,460) then
			local rng = hb.ab_range(hero, ult, 2400)
			local x, y, sc, hits = fight.best_circle(hx, hy, units, 320, rng, 0.8, ctx.focus)
			if x and dist(hx, hy, x, y) >= 560 and (hits >= 3 or sc >= (autocan and 2.4 or 3.2)) then
				return hb.cast_pos(ult, x, y, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.snapfire = hb.snapfire
end
