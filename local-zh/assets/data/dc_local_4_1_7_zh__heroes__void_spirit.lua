return function(scope)
local hb, origin, fight = scope.hb, scope.origin, scope.fight

-- =============================================================================
-- VOID SPIRIT: Resonant Pulse (+ Reverberating Gloves!) -> Vector Aether Remnant ->
--              Dissimilate (dodge/nuke!) -> Safe Astral Step (+ Dimensional Blade / Aether Echoes)
-- =============================================================================
-- Keep the confirmed vector anchor only long enough for the next cast.
-- A moving pack must still intersect the pull and the center portal.
local function pulled(hero,ctx,t,phase,radius)
	local pull=hb.void_pull
	if not pull or pull.hero~=hero or t<pull.t or t-pull.t>0.70 or phase>1.2 then return false end
	local hx,hy=origin(hero)
	if (hx-pull.x)^2+(hy-pull.y)^2>(radius-30)^2 then return false end
	local count=0
	for _,u in ipairs(ctx.units) do
		if u.visible~=false and not u.decoy and not u.attack_only and not u.immune and (u.hp or 1)>0 then
			local dx=u.x+(u.vx or 0)*0.20-pull.x
			local dy=u.y+(u.vy or 0)*0.20-pull.y
			local along=dx*pull.nx+dy*pull.ny
			if along>=-40 and along<=450 and math.abs(dx*pull.ny-dy*pull.nx)<135 then
				count=count+1
				if count>=2 or fight.elite(u) then return true end
			end
		end
	end
	return false
end

local function retreat(hero,ctx,step,hx,hy)
	if not step or ctx.no_dash or ctx.exit_rush or ctx.spotlight or ctx.boss_fight or ctx.dodge_pending
		or not ctx.landing_safe or not hb.ready_ok(hero,step,ctx) then return end
	local cap=scope.special(step,{"max_travel_distance"})
	local d=math.min(580,hb.ab_range(hero,step,cap>0 and cap or 900)-35,cap>0 and cap-35 or 900)
	if d<300 then return end
	local best,bx,by
	for i=0,7 do
		local x,y=hx+d*math.cos(i*math.pi/4),hy+d*math.sin(i*math.pi/4)
		local clear=720
		for _,u in ipairs(ctx.units) do
			local dx,dy=u.x+(u.vx or 0)*0.35-x,u.y+(u.vy or 0)*0.35-y
			clear=math.min(clear,math.sqrt(dx*dx+dy*dy))
		end
		if clear>360 and (not best or clear>best) and fight.safe_dash(ctx,x,y,true,0.35) then
			best,bx,by=clear,x,y
		end
	end
	if bx then return hb.cast_pos(step,bx,by,ctx) end
end

function hb.void_spirit(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units
	local now=GameRules.GetGameTime()
	local near=hb.enemies_in(units,hx,hy,330)
	local risk=near>0 and (ctx.hp<0.44 or (near>=3 and ctx.hp<0.60 and (ctx.trapped or ctx.kiting)))
	local dis=hb.find_ab(hero,{"void_spirit_dissimilate","void_spirit_dissimilate_dc"},allow_fn)
	local step=hb.find_ab(hero,{"void_spirit_astral_step","void_spirit_astral_step_dc"},allow_fn)
	local phase=dis and scope.special(dis,{"phase_duration"}) or 0
	if phase<=0 then phase=1.1 end
	if phase<=1.1 and fight.has_relic(hero,"rift_aid_kit") then phase=phase+1.5 end
	local radius=dis and scope.special(dis,{"damage_radius"}) or 0
	if radius<=0 then radius=275 end
	if risk and not ctx.dodge_pending then
		local ok,cp,inst=retreat(hero,ctx,step,hx,hy)
		if ok then return ok,cp,inst end
	end
	if dis and not ctx.dodge_pending and (risk or pulled(hero,ctx,now,phase,radius)) and hb.ready_ok(hero,dis,ctx) then
		hb.void_pull=nil
		return hb.cast_nt(dis,ctx)
	end

	-- 1) Resonant Pulse (physical shield + AoE nuke; Reverberating Gloves adds huge AS!)
	local rp = hb.find_ab(hero, {"void_spirit_resonant_pulse_dc", "void_spirit_resonant_pulse"}, allow_fn)
	if rp and hb.ready_ok(hero, rp, ctx) then
		if hb.future_hits(units,hx,hy,hb.radius(rp,500),Ability.GetCastPoint(rp,false) or 0)>=1 then
			return hb.cast_nt(rp, ctx)
		end
	end

	-- 2) Aether Remnant (VECTOR TARGETING: place at edge of cluster facing into pack!)
	local ar = hb.find_ab(hero, {"void_spirit_aether_remnant_dc", "void_spirit_aether_remnant"}, allow_fn)
	if ar and hb.ready_ok(hero, ar, ctx) then
		local rng = hb.ab_range(hero, ar, 850)
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 260, rng, 0.25, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.30) then
			local dx, dy = x - hx, y - hy
			local dl=math.sqrt(dx*dx+dy*dy)
			if dl>=1 then
				local nx,ny=dx/dl,dy/dl
				local offset=dl>=450 and not ctx.boss_fight and 210 or 120
				if dis and dl<=490 and dl>=180 and phase<=1.2 and hb.ready_ok(hero,dis,ctx)
					and NPC.GetMana(hero)>=(Ability.GetManaCost(dis) or 0)+(Ability.GetManaCost(ar) or 0) then
					offset=dl-96
				end
				local px,py=x-nx*offset,y-ny*offset
				local ok,cp,inst=hb.cast_vec(ar,px,py,x+nx*350,y+ny*350,ctx)
				if ok then hb.void_pull={hero=hero,t=now,x=px,y=py,nx=nx,ny=ny} end
				return ok,cp,inst
			end
		end
	end

	-- 3) Dissimilate (phase invuln dodge at low HP OR AoE slam on >= 3 enemies!)
	if dis and not ctx.dodge_pending and hb.ready_ok(hero, dis, ctx) then
		local n_d = hb.enemies_in(units, hx, hy, 450)
		-- Damage is applied on exit. Use the center portal for offensive
		-- planning and keep the emergency escape independent of the forecast.
		local delay=(Ability.GetCastPoint(dis,false) or 0.3)+phase
		local count,elite=hb.contact(ctx,radius>0 and radius or 275,delay)
		if (ctx.hp < 0.48 and n_d >= 1) or count>=3 or elite then
			return hb.cast_nt(dis, ctx)
		end
	end

	-- 4) Astral Step (dash through enemy line when safe; Dimensional Blade grants 3 huge 700u cleave attacks,
	--    Aether Echoes spawns Remnants at start+end -> fire eagerly on bosses/packs!)
	local as = step
	if as and not ctx.kiting and not ctx.dodge_pending and hb.ready_ok(hero, as, ctx) and ctx.hp >= 0.44 then
		local cap=scope.special(as,{"max_travel_distance"})
		local rng=hb.ab_range(hero,as,cap>0 and cap or 900)
		if cap>0 then rng=math.min(rng,cap) end
		if ctx.hp<0.65 and Ability.GetCurrentCharges then
			local ok, charges = pcall(Ability.GetCurrentCharges, as)
			if ok and charges==1 then return false end
		end
		local eager_step = hb.has_mod(hero, "modifier_item_dark_carnival_relic_dimensional_blade")
			or hb.has_mod(hero, "modifier_item_dark_carnival_relic_aether_echoes")
		local x, y, sc, hits = fight.best_line(hx, hy, units, 200, rng, 0, 0.15, ctx.focus)
		if x and (hits >= 2 or sc >= 2.2 or (eager_step and (hits >= 1 and (ctx.big or sc >= 1.5)))) then
			local dx, dy = x - hx, y - hy
			local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
			local step_d = math.min(rng - 40, math.max(300, dl + 140))
			local lx, ly = hx + dx / dl * step_d, hy + dy / dl * step_d
			if hb.enemies_in(units, lx, ly, 260) <= 3 and fight.safe_dash(ctx, lx, ly) then
				return hb.cast_pos(as, lx, ly, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.void_spirit = hb.void_spirit
end
