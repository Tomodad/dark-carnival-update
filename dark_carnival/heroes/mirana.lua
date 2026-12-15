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
	if flare and hb.ready_ok(hero, flare, ctx) and (precious_ok(ctx) or fight.has_relic(hero,"sunburst_quiver")) then
		local sunb = fight.has_relic(hero,"sunburst_quiver")
		if hb.enemies_in(units, hx, hy, 1050) >= (sunb and 2 or 3) or ctx.big then
			return hb.cast_nt(flare, ctx)
		end
	end

	-- 2) Sacred Arrow
	local arr = hb.find_ab(hero, {"mirana_arrow"}, allow_fn)
	if arr and hb.ready_ok(hero, arr, ctx) and not ctx.dodge_pending then
		local speed=special(arr,{"arrow_speed"})
		if speed<=0 then speed=900 end
		local length=special(arr,{"arrow_range"})
		if length<=0 then length=3000 end
		local radius=special(arr,{"arrow_width"})
		if radius<=0 then radius=115 end
		local prep=Ability.GetCastPoint(arr,false) or 0.50
		local tipped=fight.has_relic(hero,"moonlit_fletching")
		local candidates,finish={},nil
		local raw=special(arr,{"damage","AbilityDamage"})
		if raw<=0 then raw=60+100*math.min(3,Ability.GetLevel(arr)-1) end
		local bonus=special(arr,{"arrow_bonus_damage"})
		if bonus<=0 then bonus=180 end
		local best
		for _,u in ipairs(units) do
			if u.visible~=false and not (u.decoy or u.immune or u.attack_only or u.prio_destroy)
				and (u.hp or 0)>0 and u.npc and Entity.IsAlive(u.npc) and not Entity.IsDormant(u.npc) then
				local dx,dy=u.x-hx,u.y-hy
				local t=prep+math.sqrt(dx*dx+dy*dy)/speed
				-- Iterate the intercept twice. Invalid/out-of-range points
				-- are discarded instead of aiming at their old coordinates.
				for i=1,2 do
					local px,py=dx+u.vx*t,dy+u.vy*t
					t=prep+math.sqrt(px*px+py*py)/speed
				end
				local px,py=dx+u.vx*t,dy+u.vy*t
				local d=math.sqrt(px*px+py*py)
				if d>=1 and d<=length then
					local major=fight.elite(u)
					local lethal=tipped and (u.big or (u.name or ""):find("captain",1,true)) and
						u.hp<=hb.magic_hit(hero,u,raw+bonus*math.min(1,d/1500))
					local c={npc=u.npc,x=hx+px,y=hy+py,vx=0,vy=0,hull=u.hull or 24,weight=(u.weight or 1)+(major and 2 or 0),
						major=major,hp=u.hp}
					candidates[#candidates+1]=c
					if lethal and (not best or t<best) then finish,best=c,t end
				end
			end
		end
		local pierce=special(arr,{"pierce_units"})>0
		local x,y
		if finish then x,y=finish.x,finish.y
		else x,y=fight.best_line(hx,hy,candidates,radius*2,length,0,0,nil) end
		if x then
			local dx,dy=x-hx,y-hy
			local d=math.max(1,math.sqrt(dx*dx+dy*dy))
			local worth,hits,first,close=false,0,nil,math.huge
			for _,u in ipairs(candidates) do
				local rx,ry=u.x-hx,u.y-hy
				if dx*rx+dy*ry>0 and math.abs(dx*ry-dy*rx)<=(radius+u.hull*0.5)*d then
					hits=hits+1
					local along=dx*rx+dy*ry
					if along<close then first,close=u,along end
					if u.major or (ctx.mana>=0.35 and u.hp>attack_damage(hero)) then worth=true end
				end
			end
			if (pierce and (hits>=2 or worth)) or (not pierce and first and
				(first.major or (hits==1 and not ctx.big and worth))) then return hb.cast_pos(arr,x,y,ctx) end
		end
	end

	-- 3) Starstorm: handles BOTH standard NO_TARGET and Starcaller's Sight (POINT channeled)!
	local star = hb.find_ab(hero, {"mirana_starfall_dc", "mirana_starfall"}, allow_fn)
	if star and hb.ready_ok(hero, star, ctx) then
		local beh = hb.ab_beh(star)
		if has(beh, B_POINT) or fight.has_relic(hero,"starcallers_sight") then
			if ctx.hp>=0.48 and hb.can_channel(ctx,300) then
				local rng = hb.ab_range(hero, star, 800)
				local radius=special(star,{"aoe_radius","radius","starfall_radius"})
				if radius<=0 then radius=450 end
				local x,y,sc,hits=fight.best_circle(hx,hy,units,radius,rng,0.82,ctx.focus,true)
				if x and (hits>=2 or sc>=2.4) and hb.future_hits(units,x,y,radius,0.25)>0
					and hb.future_hits(units,x,y,radius,1.30)>0 then
					return hb.cast_pos(star, x, y, ctx)
				end
			end
		else
			local n_s, sc_s = hb.future_hits(units,hx,hy,math.max(hb.radius(star,620),special(star,{"starfall_radius"})),Ability.GetCastPoint(star,false) or 0)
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
			local moon = fight.has_relic(hero,"moonstrider_saddle")
			local ally=moon and hb.aid_target(hero,ctx,length+300,0.50,false)
			local help=false
			if ally and ally~=hero and close_n>0 then
				local ax,ay=origin(ally)
				help=(lx-ax)^2+(ly-ay)^2<=300^2
			end
			if land_n == 0 and fight.safe_dash(ctx, lx, ly, true) and (help or (close_n >= 2 and ctx.hp < 0.55) or (moon and ctx.big and close_n >= 1)) then
				return hb.cast_nt(leap, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.mirana = hb.mirana
end
