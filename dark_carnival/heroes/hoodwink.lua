return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist = scope.dist

-- =============================================================================
-- HOODWINK: Hunter's Boomerang (debuff!) -> Acorn Shot -> Bushwhack (+ Bandit's Net!) ->
--           Scurry (+ Conifer Caltrops) / Decoy -> Safe Sharpshooter
-- =============================================================================
function hb.hoodwink(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 1) Hunter's Boomerang FIRST (+spell amp + slow debuff!)
	local boom = hb.find_ab(hero, {"hoodwink_hunters_boomerang"}, allow_fn)
	if boom and hb.ready_ok(hero, boom, ctx) then
		local rng = hb.ab_range(hero, boom, 900)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, rng, 1100, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.big) then
			return hb.cast_pos(boom, x, y, ctx)
		end
	end

	-- 2) Bushwhack immediately onto fresh Acorn tree (or Bandit's Net souvenir!)
	local bw = hb.find_ab(hero, {"hoodwink_bushwhack"}, allow_fn)
	if bw and hb.ready_ok(hero, bw, ctx) then
		local rng = hb.ab_range(hero, bw, 1000)
		local net_s = hb.has_mod(hero, "modifier_item_dark_carnival_relic_bandits_net")
		if hb.acorn_x and t>=hb.acorn_t and (t - hb.acorn_t) <= 3.5 and dist(hx, hy, hb.acorn_x, hb.acorn_y) <= rng then
			if hb.future_hits(units,hb.acorn_x,hb.acorn_y,hb.radius(bw,265),0.35)>=1 then
				local ok,cp,inst=hb.cast_pos(bw,hb.acorn_x,hb.acorn_y,ctx)
				if ok then hb.acorn_x,hb.acorn_y=nil,nil end
				return ok,cp,inst
			end
		end
		local radius = hb.radius(bw,265)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, radius, rng, 0.35, ctx.focus)
		if x and (hits >= 2 or sc >= 2.5) then
			if not net_s and Trees and Trees.InRadius then
				local ok, trees = pcall(Trees.InRadius, Vector(x,y,Entity.GetAbsOrigin(hero).z), radius, true)
				net_s = ok and type(trees) == "table" and next(trees) ~= nil
			end
			if net_s then return hb.cast_pos(bw, x, y, ctx) end
		end
	end

	-- 3) Acorn Shot (plants tree for Bushwhack combo!)
	local ac = hb.find_ab(hero, {"hoodwink_acorn_shot"}, allow_fn)
	if ac and hb.ready_ok(hero, ac, ctx) then
		local rng = hb.ab_range(hero, ac, 900)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 300, rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.30) then
			return hb.place("acorn",ac, x, y, ctx)
		end
	end

	-- 4) Scurry / Decoy
	local scur = hb.find_ab(hero, {"hoodwink_scurry"}, allow_fn)
	if scur and hb.ready_ok(hero, scur, ctx) and not hb.has_mod(hero, "modifier_hoodwink_scurry_active") then
		local calt = hb.has_mod(hero, "modifier_item_dark_carnival_relic_conifer_caltrops")
		if ctx.kiting or ctx.hp < 0.65 or hb.enemies_in(units, hx, hy, 400) >= 1 or calt then
			return hb.cast_nt(scur, ctx)
		end
	end
	local dec = hb.find_ab(hero, {"hoodwink_decoy"}, allow_fn)
	if dec and hb.ready_ok(hero, dec, ctx) then
		if ctx.kiting or hb.enemies_in(units, hx, hy, 450) >= 2 then
			return hb.cast_nt(dec, ctx)
		end
	end

	-- 5) Safe Sharpshooter (60 Hz check_channel_stop releases early on danger! Squirrel Scope amps boss/captain snipe!)
	local ss = hb.find_ab(hero, {"hoodwink_sharpshooter"}, allow_fn)
	local sscope = hb.has_mod(hero, "modifier_item_dark_carnival_relic_squirrel_scope")
	if ss and hb.ready_ok(hero, ss, ctx) and not ctx.kiting and ctx.hp >= 0.48 and (precious_ok(ctx) or sscope) then
		if hb.can_channel(ctx,440) then
			local u = fight.best_unit(hx, hy, units, 2400, 0, ctx.focus, true)
			if u and (u.big or u.hero or #units >= (sscope and 2 or 4)) then
				return hb.cast_pos(ss, u.x, u.y, ctx)
			end
		end
	end
	return false
end

function hb.hoodwink_release(hero,pos,t,tag,push,in_hazard,hp)
	local rel=NPC.GetAbility(hero,"hoodwink_sharpshooter_release")
	if not hb.valid_ab(rel) or Ability.IsHidden(rel) or not scope.ready(hero,rel) then return false end
	if not in_hazard and hp>=0.34 and #fight.enemies(hero,pos,340)==0 then return false end
	if Ability.CastNoTarget(rel,false,push==true,true,tag or "dc_chan")==false then return false end
	scope.mark(rel)
	hb.chan_stop_t=t
	scope.log("chan_stop: Hoodwink sharpshooter_release")
	local shared=scope.rd and scope.rd.shared
	if shared and shared.think_log then
		shared.think_log("CHAN","hw_ss","60Hz Досрочно выпустил Sharpshooter (опасность/ближний враг)",1.0)
	end
	return true
end

hb.DISPATCH.hoodwink = hb.hoodwink
end
