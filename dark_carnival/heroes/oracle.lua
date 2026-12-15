return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local special = scope.special

function hb.oracle(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) False Promise: emergency save on low HP, OR off-CD permanent stage-amp stacking with False Prophet's Manuscripts!
	local fp = hb.find_ab(hero, {"oracle_false_promise_dc", "oracle_false_promise"}, allow_fn)
	if fp and hb.ready_ok(hero, fp, ctx) then
		local rng = hb.ab_range(hero, fp, 850)
		local ms = hb.has_mod(hero, "modifier_item_dark_carnival_relic_false_prophets_manuscripts")
		local target = hb.urgent_save(hero, ctx, rng)
		if target then
			return hb.cast_tgt(fp, target, ctx)
		elseif ms and not hb.has_mod(hero,"modifier_oracle_false_promise")
			and not hb.has_mod(hero,"modifier_oracle_false_promise_timer") and hb.enemies_in(units, hx, hy, 1100) >= 1 then
			-- False Prophet's Manuscripts gives 1.5x stronger permanent MS + dmg amp on Oracle (or frontline ally)!
			return hb.cast_tgt(fp, hero, ctx)
		end
	end

	-- 2) Purifying Flames on any False-Promised ally IMMEDIATELY (zero damage, 2x amplified heal!)
	local pf = hb.find_ab(hero, {"oracle_purifying_flames_dc", "oracle_purifying_flames"}, allow_fn)
	if pf and hb.ready_ok(hero, pf, ctx) then
		local rng = hb.ab_range(hero, pf, 850)
		local team = Entity.GetTeamNum(hero)
		local pick,lowest=nil,math.huge
		for _, a in ipairs(fight.heroes()) do
			if Entity.IsAlive(a) and not Entity.IsDormant(a) and not NPC.IsIllusion(a) and Entity.GetTeamNum(a) == team then
				local ax, ay = origin(a)
				if dist(hx, hy, ax, ay) <= rng and (hb.has_mod(a, "modifier_oracle_false_promise")
					or hb.has_mod(a, "modifier_oracle_false_promise_timer")) then
					local hp=Entity.GetHealth(a)/math.max(1,Entity.GetMaxHealth(a))
					if hp<lowest and not NPC.HasState(a,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then
						pick,lowest=a,hp
					end
				end
			end
		end
		if pick then return hb.cast_tgt(pf,pick,ctx) end
	end

	-- 3) Fate's Edict (Dark Carnival: FRIENDLY-ONLY damage reduction shield + Fatespinner AoE reflect!)
	local fe = hb.find_ab(hero, {"oracle_fates_edict_dc"}, allow_fn)
	if fe and hb.ready_ok(hero, fe, ctx) then
		local rng = hb.ab_range(hero, fe, 700)
		local refl = hb.has_mod(hero, "modifier_item_dark_carnival_relic_fatespinners_threads")
		local ally = hb.best_ally(hero, rng, refl and "frontline" or "hurt", units)
		local ahp = ally and (Entity.GetHealth(ally) / math.max(1, Entity.GetMaxHealth(ally))) or 1
		if ally and (ahp < 0.72 or (refl and ctx.big)) and not hb.has_mod(ally, "modifier_oracle_fates_edict") then
			return hb.cast_tgt(fe, ally, ctx)
		elseif (ctx.hp < 0.72 or (refl and hb.enemies_in(units, hx, hy, 450) >= 2))
			and not hb.has_mod(hero, "modifier_oracle_fates_edict") then
			return hb.cast_tgt(fe, hero, ctx)
		end
	end

	-- 4) Rain of Destiny (heals allies + damages enemies in AoE!)
	local rod = hb.find_ab(hero, {"oracle_rain_of_destiny_dc", "oracle_rain_of_destiny"}, allow_fn)
	if rod and hb.ready_ok(hero, rod, ctx) then
		local rng = hb.ab_range(hero, rod, 650)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 450, rng, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2) then
			return hb.cast_pos(rod, x, y, ctx)
		end
	end

	-- Flames deals damage before healing. Never gamble on an unprotected ally.
	if pf and hb.ready_ok(hero,pf,ctx) then
		local rng=hb.ab_range(hero,pf,850)
		local ally=hb.aid_target(hero,ctx,rng,0.78,false)
		if ally and (hb.has_mod(ally,"modifier_oracle_fates_edict")
			or hb.has_mod(ally,"modifier_oracle_fates_edict_dc")) then return hb.cast_tgt(pf,ally,ctx) end
		local u=fight.best_unit(hx,hy,units,rng,0,ctx.focus,true)
		local damage=scope.special(pf,{"damage"})
		if u and (u.big or u.hero or (damage>0 and u.hp<=damage*0.65)) then return hb.cast_tgt(pf,u.npc,ctx) end
	end

	-- 6) Fortune's End (AoE root + dispel + crit with Wheel of Fortune!)
	local fend = hb.find_ab(hero, {"oracle_fortunes_end_dc", "oracle_fortunes_end"}, allow_fn)
	if fend and hb.ready_ok(hero, fend, ctx) and hb.can_channel(ctx,250) then
		local rng = hb.ab_range(hero, fend, 850)
		local u = fight.best_unit(hx, hy, units, rng, 300, ctx.focus, true)
		if u then return hb.cast_tgt(fend, u.npc, ctx) end
	end
	return false
end

hb.DISPATCH.oracle = hb.oracle
end
