return function(scope)
local hb, origin, fight, has = scope.hb, scope.origin, scope.fight, scope.has
local B_NO_TARGET, B_PASSIVE = scope.B_NO_TARGET, scope.B_PASSIVE

-- =============================================================================
-- URSA: Enrage (+ Rampage Paws!) -> Active Fury Swipes (Bear Scout's Sash!) ->
--       Overpower (+ Sharp Shredders!) -> Earthshock (+ Dirty Claws!)
-- =============================================================================
function hb.ursa(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Enrage (80% dmg reduction + status resist; Rampage Paws pulses Earthshock!)
	local enr = hb.find_ab(hero, {"ursa_enrage"}, allow_fn)
	if enr and hb.ready_ok(hero, enr, ctx) then
		local paws = hb.has_mod(hero, "modifier_item_dark_carnival_relic_rampage_paws")
		local n_close = hb.enemies_in(units, hx, hy, 450)
		local count,elite=hb.contact(ctx,390,0.3)
		if not hb.has_mod(hero,"modifier_ursa_enrage") and ((ctx.hp<0.54 and n_close>=1)
			or (paws and (count>=3 or elite)) or (ctx.big and count>=2)) then
			return hb.cast_nt(enr, ctx)
		end
	end

	-- 2) Active Fury Swipes (Bear Scout's Sash souvenir: summons invulnerable bear cubs!)
	local fs = hb.find_ab(hero, {"ursa_fury_swipes_dc", "ursa_fury_swipes"}, allow_fn)
	if fs and hb.ready_ok(hero, fs, ctx) and has(hb.ab_beh(fs), B_NO_TARGET) and not has(hb.ab_beh(fs), B_PASSIVE) then
		if hb.enemies_in(units, hx, hy, 850) >= 1 then
			return hb.cast_nt(fs, ctx)
		end
	end

	-- 3) Overpower (keep permanently active in melee/approach; refreshes on kill with Sharp Shredders!)
	local op = hb.find_ab(hero, {"ursa_overpower"}, allow_fn)
	if op and hb.ready_ok(hero, op, ctx) and not hb.has_mod(hero, "modifier_ursa_overpower") then
		if not ctx.kiting and hb.contact(ctx,420,0.35)>=1 then
			return hb.cast_nt(op, ctx)
		end
	end

	-- 4) Earthshock (Dirty Claws adds Fury Swipes burst + spell lifesteal!)
	local es = hb.find_ab(hero, {"ursa_earthshock"}, allow_fn)
	if es and hb.ready_ok(hero, es, ctx) then
		if fight.contact_targets(es, units, hx, hy, 385) >= 1 then
			return hb.cast_nt(es, ctx)
		end
	end
	return false
end

hb.DISPATCH.ursa = hb.ursa
end
