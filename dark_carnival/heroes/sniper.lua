return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local has, B_POINT, B_UNIT, fighting_range = scope.has, scope.B_POINT, scope.B_UNIT, scope.fighting_range

function hb.sniper(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 1) Concussive Grenade (Shard knockback peel when melee approaches!)
	local cg = hb.find_ab(hero, {"sniper_concussive_grenade"}, allow_fn)
	if cg and hb.ready_ok(hero, cg, ctx) then
		local near = fight.nearest(hx, hy, units)
		if near and dist(hx, hy, near.x, near.y) <= 380 then
			return hb.cast_pos(cg, (hx + near.x) * 0.5, (hy + near.y) * 0.5, ctx)
		end
	end

	-- Give Training Scope first pick after emergency peel. Do not let a creep
	-- selected for right clicks hide a captain or a wounded target in range.
	local ass = hb.find_ab(hero, {"sniper_assassinate_dc", "sniper_assassinate"}, allow_fn)
	if ass and hb.ready_ok(hero, ass, ctx) then
		local scope = hb.has_mod(hero, "modifier_item_dark_carnival_relic_training_scope")
			or hb.has_mod(hero, "modifier_dark_carnival_relic_training_scope")
			or NPC.GetItem(hero, "item_dark_carnival_relic_training_scope", true) ~= nil
		if (not ctx.kiting or (scope and (ctx.hp or 1) >= 0.6))
			and hb.enemies_in(units, hx, hy, ctx.kiting and 600 or 400) == 0 then
			local range = hb.ab_range(hero, ass, 2800)
			local pick, best
			for _, u in ipairs(units) do
				local captain = (u.name or ""):find("captain", 1, true) ~= nil
				if (scope or captain or u.big or u.hero) and u.visible ~= false and not u.decoy
					and not u.attack_only and not u.immune and dist(hx, hy, u.x, u.y) <= range then
					local score = (captain and 4 or (u.big or u.hero) and 2 or 0) + 1 / math.max(1, u.hp or 1)
					if not best or score > best then best, pick = score, u end
				end
			end
			if pick then
				local flags = hb.ab_beh(ass)
				if has(flags, B_POINT) and not has(flags, B_UNIT) then
					local lead = math.min(1.2, Ability.GetCastPoint(ass,false) or 0)
					local x,y = pick.x+pick.vx*lead, pick.y+pick.vy*lead
					if dist(hx,hy,x,y) <= range then return hb.cast_pos(ass,x,y,ctx) end
					return false
				end
				return hb.cast_tgt(ass, pick.npc, ctx)
			end
		end
	end

	-- 2) Active Headshot (Sawed-Off Barrel souvenir: guaranteed Headshot cone blast!)
	local hs = hb.find_ab(hero, {"sniper_headshot_dc"}, allow_fn)
	if hs and hb.ready_ok(hero, hs, ctx) and has(hb.ab_beh(hs), B_POINT) then
		local rng = hb.ab_range(hero, hs, 600)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 300, rng, 0, 0.1, ctx.focus)
		if x and hits >= 1 then
			return hb.cast_pos(hs, x, y, ctx)
		end
	end

	-- 3) Shrapnel (never double-stack the same circle within 4s; Flak Bombs explode dying creeps!)
	local sh = hb.find_ab(hero, {"sniper_shrapnel"}, allow_fn)
	if sh and hb.ready_ok(hero, sh, ctx) then
		local rng = hb.ab_range(hero, sh, 1600)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.8, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			local same_spot = hb.shrap_x and (t - hb.shrap_t) < 4.5 and dist(x, y, hb.shrap_x, hb.shrap_y) < 340
			if not same_spot then
				hb.shrap_x, hb.shrap_y, hb.shrap_t = x, y, t
				return hb.cast_pos(sh, x, y, ctx)
			end
		end
	end

	-- 4) Safe Take Aim (slows Sniper; Drum Magazine stacks +50 AS/attack so allow at >= 300u if no melee is adjacent!)
	local ta = hb.find_ab(hero, {"sniper_take_aim_dc", "sniper_take_aim"}, allow_fn)
	if ta and hb.ready_ok(hero, ta, ctx) and not ctx.kiting then
		local has_drum = hb.has_mod(hero, "modifier_item_dark_carnival_relic_drum_magazine")
		local near = fight.nearest(hx, hy, units)
		if near then
			local nd = dist(hx, hy, near.x, near.y)
			local close_melee = 0
			for i = 1, #units do
				local u = units[i]
				if not u.ranged and not u.caster_boss and dist(hx, hy, u.x, u.y) < 310 then
					close_melee = close_melee + 1
				end
			end
			local min_safe = (has_drum and close_melee == 0) and 290 or 420
			if nd >= min_safe and nd <= fighting_range(ctx) + 340 then
				return hb.cast_nt(ta, ctx)
			end
		end
	end

	return false
end

-- =============================================================================
-- LINA: Flame Cloak (Scepter) -> Dragon Slave (+ Dancing Dragon LSA!) ->
--       Light Strike Array (+ Brightest Core!) -> Laguna Blade (+ Splintered Bolt!)
-- =============================================================================
end
