return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local has, B_UNIT, B_POINT, B_NO_TARGET = scope.has, scope.B_UNIT, scope.B_POINT, scope.B_NO_TARGET
local B_PASSIVE, MUTED, ready, mark = scope.B_PASSIVE, scope.MUTED, scope.ready, scope.mark
local special, is_dc_boss_name = scope.special, scope.is_dc_boss_name

function hb.axe_call(hero, call, ctx)
	local bm = NPC.GetItem(hero, "item_blade_mail", true)
	if bm and ready(hero,bm) and not NPC.HasState(hero,MUTED)
		and not hb.has_mod(hero,"modifier_item_blade_mail_reflect")
		and Ability.CastNoTarget(bm,false,ctx.push==true,true,ctx.tag)~=false then
		mark(bm)
	end
	return hb.cast_nt(call, ctx)
end

function hb.cull_target(units, x, y, reach, radius, stationary)
	local best, best_score
	for _, u in ipairs(units) do
		if not u.decoy and u.visible ~= false and not u.prio_destroy and dist(x, y, u.x, u.y) <= reach then
			if u.npc and (NPC.IsBoss(u.npc) or is_dc_boss_name((u.name or ""):lower())) then return u end
			local cx, cy = stationary and x or u.x, stationary and y or u.y
			local n, elite = 0, 0
			for _, other in ipairs(units) do
				if not other.decoy and other.visible ~= false and not other.prio_destroy and dist(cx, cy, other.x, other.y) <= radius then
					n = n + 1
					if fight.elite(other) then elite = elite + 1 end
				end
			end
			local score = elite * 3 + n
			if (elite >= 3 or n >= 7) and (not best_score or score > best_score) then
				best, best_score = u, score
			end
		end
	end
	return best
end

function hb.axe(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- Call before spending mana on the active Helix when a boss will still
	-- be inside the taunt at the end of the cast point.
	local call = hb.find_ab(hero, {"axe_berserkers_call_dc", "axe_berserkers_call"}, allow_fn)
	local call_pack = false
	if call and hb.ready_ok(hero, call, ctx) then
		local n, score, hits = fight.contact_targets(call, units, hx, hy, 315)
		for _, u in ipairs(hits) do
			if u.big or (n>=2 and ctx.hp<0.45) then return hb.axe_call(hero, call, ctx) end
		end
		call_pack = n >= 3 or score >= 3.0 or (n >= 1 and ctx.hp < 0.60)
	end

	-- Active Counter Helix (souvenir makes 3rd skill manually castable for mana):
	--    Do NOT spam off cooldown on 1-3 creeps (free passive Counter Helix handles small packs & saves mana for Call/Hunger/Cull!).
	--    Only manually cast when there's a real crowd inside spin radius, a boss/hero in spin radius, or Axe is trapped/surrounded!
	local helix = hb.find_ab(hero, {"axe_counter_helix_dc", "axe_counter_helix"}, allow_fn)
	if helix and hb.ready_ok(hero, helix, ctx) then
		local beh = hb.ab_beh(helix)
		if has(beh, B_NO_TARGET) and not has(beh, B_PASSIVE) then
			local rotor = hb.has_mod(hero, "modifier_item_dark_carnival_relic_raging_rotor")
			local h_rad = special(helix, {"radius", "helix_radius", "aoe_radius"})
			if h_rad < 200 or h_rad > 420 then h_rad = 275 end
			local n_hx, _, contacts = fight.contact_targets(helix, units, hx, hy, h_rad)
			local boss_in = false
			for _,u in ipairs(contacts) do
				if u.big or u.hero then boss_in=true; break end
			end
			local mana_ok = (ctx.mana or 0) >= ((ctx.trapped or ctx.hp < 0.45) and 0.16 or 0.30)
			local crowd_ok = (n_hx >= 5)
				or (rotor and n_hx >= 4 and (ctx.mana or 0) >= 0.45)
				or (boss_in and (ctx.mana or 0) >= 0.35)
				or (ctx.trapped == true and n_hx >= 3)
				or (ctx.hp < 0.50 and n_hx >= 4)
			if mana_ok and crowd_ok then
				return hb.cast_nt(helix, ctx)
			end
		end
	end

	-- Preserve the usual Helix-first order against ordinary packs.
	if call_pack then return hb.axe_call(hero, call, ctx) end

	-- 3) Battle Hunger (Dark Carnival: FRIENDLY UNIT_TARGET heal + lifesteal; Bloody Stew heals nearby allies!)
	local hunger = hb.find_ab(hero, {"axe_battle_hunger_dc"}, allow_fn)
	if hunger and hb.ready_ok(hero, hunger, ctx) then
		local rng = hb.ab_range(hero, hunger, 700)
		local n_near = hb.enemies_in(units, hx, hy, 650)
		local ally=hb.aid_target(hero,ctx,rng,0.65,false)
		if ally then
			return hb.cast_tgt(hunger, ally, ctx)
		elseif n_near >= 1 and (ctx.hp < 0.88 or ctx.big or n_near >= 3) then
			return hb.cast_tgt(hunger, hero, ctx)
		end
	end

	-- 4) Culling Blade (DC: POINT | AOE leap-dunk! Executioner's Whetstone stacks +20 pure boss dmg per creep dunk!)
	local cull = hb.find_ab(hero, {"axe_culling_blade_dc", "axe_culling_blade"}, allow_fn)
	if cull and hb.ready_ok(hero, cull, ctx) and ctx.hp >= 0.38 then
		local rng = hb.ab_range(hero, cull, 550)
		local radius = hb.radius(cull,250)
		local execute = special(cull,{"captain_execute_pct"})
		if execute>0 and has(hb.ab_beh(cull),B_POINT) and not ctx.kiting then
			for _,u in ipairs(units) do
				if (u.name or ""):find("captain",1,true) and u.npc and u.hp>0
					and u.hp*100<=Entity.GetMaxHealth(u.npc)*execute and dist(hx,hy,u.x,u.y)<=rng
					and fight.safe_dash(ctx,u.x,u.y) then return hb.cast_pos(cull,u.x,u.y,ctx) end
			end
		end
		if ctx.formation then
			local flags = hb.ab_beh(cull)
			local stationary = has(flags, B_NO_TARGET) and not has(flags, B_UNIT) and not has(flags, B_POINT)
			local target = hb.cull_target(units, hx, hy, stationary and radius or rng, radius, stationary)
			if not target or (not stationary and not fight.safe_dash(ctx,target.x,target.y)) then return false end
			if has(flags, B_UNIT) then return hb.cast_tgt(cull, target.npc, ctx) end
			if stationary then return hb.cast_nt(cull, ctx) end
			return hb.cast_pos(cull, target.x, target.y, ctx)
		end
		local thresh = special(cull, {"kill_threshold", "damage"})
		if thresh <= 0 then thresh = 350 end
		local whet = hb.has_mod(hero, "modifier_item_dark_carnival_relic_executioners_whetstone")
		for i = 1, #units do
			local u = units[i]
			if (u.big or u.hero) and u.hp <= thresh * 1.15 and dist(hx, hy, u.x, u.y) <= rng then
				if fight.safe_dash(ctx,u.x,u.y) then return hb.cast_pos(cull, u.x, u.y, ctx) end
			end
		end
		if whet and not ctx.kiting then
			local best_x, best_y, best_k = nil, nil, 0
			for i = 1, #units do
				local u = units[i]
				if not u.big and u.hp <= thresh * 1.10 and dist(hx, hy, u.x, u.y) <= rng then
					local k = 0
					for j = 1, #units do
						local o = units[j]
						if o.hp <= thresh * 1.10 and dist(u.x, u.y, o.x, o.y) <= radius then k = k + 1 end
					end
					if k > best_k and fight.safe_dash(ctx,u.x,u.y) then best_k, best_x, best_y = k, u.x, u.y end
				end
			end
			if best_x and best_k >= 2 then
				return hb.cast_pos(cull, best_x, best_y, ctx)
			end
		end
		if not ctx.kiting then
			local x, y, sc, hits = fight.best_circle(hx, hy, units, radius, rng, 0.25, ctx.focus)
			if x and (hits >= 3 or (ctx.big and sc >= 3.0)) and fight.safe_dash(ctx,x,y) then
				return hb.cast_pos(cull, x, y, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.axe = hb.axe
end
