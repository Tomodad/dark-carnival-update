return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_TOGGLE, mark = scope.dist, scope.has, scope.B_TOGGLE, scope.mark

function hb.troll_warlord(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local t = GameRules.GetGameTime()

	-- 1) Battle Trance (undying lifesteal save at low HP OR boss DPS melt; Hypnotic Salts extends on kill!)
	local bt = hb.find_ab(hero, {"troll_warlord_battle_trance_dc", "troll_warlord_battle_trance"}, allow_fn)
	if bt and hb.ready_ok(hero, bt, ctx) and not hb.has_mod(hero,"modifier_troll_warlord_battle_trance") then
		local n_close = hb.enemies_in(units, hx, hy, 550)
		if (ctx.hp < (ctx.formation and 0.40 or 0.38) and n_close >= 1) or (not ctx.formation and not ctx.kiting and not ctx.dodge_pending and precious_ok(ctx) and ctx.big and hb.contact(ctx,math.max(310,NPC.GetAttackRange(hero) or 0),0.4)>=1 and ctx.hp < 0.72) then
			local flags=hb.ab_beh(bt)
			if has(flags,scope.B_UNIT) and not has(flags,scope.B_NO_TARGET) then return hb.cast_tgt(bt,hero,ctx) end
			return hb.cast_nt(bt, ctx)
		end
	end

	-- 2) Whirling Axes Melee (blind + AoE damage + Ensnare with Berserker's Kit)
	local wam = hb.find_ab(hero, {"troll_warlord_whirling_axes_melee"}, allow_fn)
	if wam and hb.ready_ok(hero, wam, ctx) then
		if fight.contact_targets(wam, units, hx, hy, 450) >= 1 then
			return hb.cast_nt(wam, ctx)
		end
	end

	-- 3) Whirling Axes Ranged (cone slow + nuke + Maim with Berserker's Kit)
	local war = hb.find_ab(hero, {"troll_warlord_whirling_axes_ranged"}, allow_fn)
	if war and hb.ready_ok(hero, war, ctx) then
		local rng = hb.ab_range(hero, war, 950)
		local x, y, sc, hits = fight.best_line(hx, hy, units, 240, rng, 1500, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.0 or ctx.mana >= 0.25) then
			return hb.cast_pos(war, x, y, ctx)
		end
	end

	-- 4) Smart Berserker's Rage stance toggle (melee <= 270u for bash/armor, ranged when kiting or > 380u!)
	--    Trick Hatchets souvenir: switching stances every 3s fires FREE Whirling Axes on next attack -> weave every 3.3s!
	-- The current slot 1 is the toggle. Slot 5 is the learned passive.
	local rage = hb.find_ab(hero, {"troll_warlord_switch_stance", "troll_warlord_berserkers_rage"}, allow_fn)
	if rage and not (has(hb.ab_beh(rage),B_TOGGLE) or has(hb.ab_beh(rage),scope.B_NO_TARGET)) then return false end
	if rage and hb.ready_ok(hero, rage, ctx) and (t - (hb.stance_t or -99)) >= 1.2 then
		local is_melee = Ability.GetToggleState(rage) or (NPC.GetAttackRange(hero) or 150) < 260
		local near = ctx.focus or fight.nearest(hx, hy, units)
		local nd = near and dist(hx, hy, near.x, near.y) or 9999
		local hold_d = near and dist(hx,hy,near.x+near.vx*0.3,near.y+near.vy*0.3) or nd
		local want_melee = (not ctx.kiting) and nd <= 270 and hold_d<=320 and ctx.hp >= 0.40
		local want_ranged = ctx.kiting or (nd>380 and hold_d>320) or ctx.hp<0.34
		local trick = fight.has_relic(hero,"trick_hatchets")
		local weave_trick = trick and (not ctx.kiting) and ctx.hp >= 0.44 and nd <= 520
			and (is_melee or want_melee)
			and (t - (hb.troll_hatchet_t or -99)) >= 3.3
		if (want_melee and not is_melee) or (want_ranged and is_melee) or weave_trick then
			local ok,cp,instant
			if has(hb.ab_beh(rage), B_TOGGLE) then
				if Ability.Toggle(rage, false, ctx.push == true, true, ctx.tag)==false then return false end
				mark(rage)
				ok,cp,instant=true,0,true
			else
				ok,cp,instant=hb.cast_nt(rage,ctx)
			end
			if ok then
				hb.stance_t=t
				if trick then hb.troll_hatchet_t=t end
			end
			return ok,cp,instant
		end
	end
	return false
end

hb.DISPATCH.troll_warlord = hb.troll_warlord
end
