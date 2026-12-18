return function(scope)
local hb,origin,precious_ok,fight=scope.hb,scope.origin,scope.precious_ok,scope.fight
local dist,has,special=scope.dist,scope.has,scope.special

local function partners(hero)
	local out={}
	if fight.brawl then return out end
	for _,a in ipairs(fight.heroes()) do
		if a~=hero and Entity.IsAlive(a) and not Entity.IsDormant(a) and not NPC.IsIllusion(a)
			and Entity.GetTeamNum(a)==Entity.GetTeamNum(hero)
			and not NPC.HasState(a,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then
			local x,y=origin(a)
			out[#out+1]={npc=a,x=x,y=y,hp=Entity.GetHealth(a)/math.max(1,Entity.GetMaxHealth(a))}
		end
	end
	return out
end

local function open(x,y,z)
	return not (GridNav and GridNav.IsTraversable) or GridNav.IsTraversable(Vector(x,y,z))
end

local function exposed(allies,x,y)
	for _,a in ipairs(allies) do
		if a.hp<0.42 and (x-a.x)^2+(y-a.y)^2<305^2 then return true end
	end
	return false
end

-- Dispose lands behind Marci. With the gauntlets it instead takes a
-- group around the chosen victim and Throw supplies the landing point.
local function grapple(hero,ctx,ab)
	local hx,hy=origin(hero)
	local pack=fight.has_relic(hero,"porters_gauntlets")
	local range=hb.ab_range(hero,ab,175)
	local cp=Ability.GetCastPoint(ab,false) or 0.2
	local behind=special(ab,{"throw_distance_behind"})
	if behind<=0 then behind=250 end
	local best,rank,caught
	local allies=not pack and partners(hero)
	local valid={}
	for _,u in ipairs(ctx.units) do
		if (u.x-hx)^2+(u.y-hy)^2<=(range+880)^2 and fight.volley_target(u)
			and (not pack or not NPC.IsBoss(u.npc)) then valid[#valid+1]=u end
	end
	for _,u in ipairs(valid) do
		local d=dist(hx,hy,u.x,u.y)
		if d<=range+math.min(24,u.hull or 0) and not NPC.IsBoss(u.npc) then
			local x,y,rad,delay
			if pack then
				x,y,rad,delay=u.x+(u.vx or 0)*cp,u.y+(u.vy or 0)*cp,250,cp
			else
				x,y=hx-(u.x-hx)*behind/math.max(1,d),hy-(u.y-hy)*behind/math.max(1,d)
				rad,delay=300,cp+0.5
			end
			if pack or not exposed(allies,x,y) then
				local n,major=0,0
				for _,v in ipairs(valid) do
					if v==u or (v.x+(v.vx or 0)*delay-x)^2+(v.y+(v.vy or 0)*delay-y)^2<=rad^2 then
						n=n+1
						if fight.elite(v) then major=major+1 end
					end
				end
				local score=n+major*0.75+(ctx.focus==u and 0.12 or 0)-d*0.0004
				if (n>=2 or major>0 or ctx.trapped or ctx.hp<0.48) and (not rank or score>rank) then
					best,rank,caught=u,score,n
				end
			end
		end
	end
	if not best then return false end
	local ok,time,inst=hb.cast_tgt(ab,best.npc,ctx)
	if ok then
		ctx.aim_log=" dispose="..caught
		if pack then
			hb.marci_lift={hero=hero,t=GameRules.GetGameTime(),range=range+600,
				dx=best.x-hx,dy=best.y-hy,count=caught}
		end
	end
	return ok,time,inst
end

function fight.marci_pending(hero,t)
	local lift=hb.marci_lift
	if not lift or lift.hero~=hero then return false end
	if t<lift.t or t-lift.t>4.35 then hb.marci_lift=nil; return false end
	if lift.sent and t-lift.sent<0.42 then return false end
	local ab=NPC.GetAbility(hero,"marci_grapple_throw_dc")
	if hb.valid_ab(ab) and (Ability.GetLevel(ab) or 0)>0 and not Ability.IsHidden(ab) then return true end
	if t>lift.t+0.75 and not NPC.HasModifier(hero,"modifier_marci_grapple_dc_holding") then hb.marci_lift=nil end
	return false
end

function fight.marci_throw(hero,ctx,allow_fn)
	if ctx.dodge_pending or ctx.dodge_only then return false end
	local ab=hb.find_ab(hero,{"marci_grapple_throw_dc"},allow_fn)
	if not ab or not hb.ready_ok(hero,ab,ctx) then return false end
	local base=NPC.GetAbility(hero,"marci_grapple_dc")
	if base and allow_fn and allow_fn(base)==false then return false end
	local t=GameRules.GetGameTime()
	local lift=hb.marci_lift
	if lift and (lift.hero~=hero or lift.t>t or t-lift.t>4.35) then lift=nil end
	if lift and lift.sent and t-lift.sent<0.42 then return false end
	local fallback=lift and lift.range or 775+(NPC.GetCastRangeBonus(hero) or 0)
	local raw=Ability.GetCastRange(ab) or 0
	local rng=(raw>0 and hb.ab_range(hero,ab,775) or fallback)-8
	local hx,hy=origin(hero)
	local z=Entity.GetAbsOrigin(hero).z
	local allies,units=partners(hero),{}
	local lead=(Ability.GetCastPoint(ab,false) or 0.1)+0.5
	for _,u in ipairs(ctx.units) do
		if fight.volley_target(u) and fight.expected_health(u,Entity.GetHealth(u.npc),t,lead)>0 then
			units[#units+1]=u
		end
	end
	local x,y,_,hits=fight.best_circle(hx,hy,units,300,rng,lead,nil,true)
	local min_d=math.min(245,rng*0.7)
	local function good(px,py)
		return px and dist(hx,hy,px,py)>=min_d and open(px,py,z) and not exposed(allies,px,py)
	end
	-- Even when every enemy is suspended, a throw must be issued. Keep
	-- the landing in front and away from a wounded ally or our own feet.
	if not good(x,y) then
		local fx,fy
		if x then fx,fy=x-hx,y-hy elseif lift then fx,fy=lift.dx,lift.dy end
		if not fx or fx*fx+fy*fy<1 then fx,fy=hb.hero_forward(hero) end
		if not fx then fx,fy=1,0 end
		local angle=math.atan(fy,fx)
		x,y=nil,nil
		local best
		for _,a in ipairs({0,0.72,-0.72,1.53,-1.53,2.38,-2.38,math.pi}) do
			for _,d in ipairs({math.min(435,rng),min_d}) do
				local px,py=hx+math.cos(angle+a)*d,hy+math.sin(angle+a)*d
				if good(px,py) then
					local count=0
					for _,u in ipairs(units) do
						if (u.x+(u.vx or 0)*lead-px)^2+(u.y+(u.vy or 0)*lead-py)^2<=300^2 then count=count+1 end
					end
					local value=count*5-math.abs(a)+d*0.002
					if not best or value>best then x,y,best,hits=px,py,value,count end
				end
			end
		end
	end
	if not x then return false end
	local ok,cp,inst=hb.cast_pos(ab,x,y,ctx)
	if ok then
		if lift then lift.sent=t end
		ctx.aim_log=string.format(" throw=%d at=(%.0f,%.0f) nearby=%d",lift and lift.count or 0,x,y,hits or 0)
	end
	return ok,cp,inst
end

local function rebound(hero,ctx,ab,spring,sash)
	if ctx.hp<0.46 or ctx.kiting or ctx.trapped or ctx.no_dash or ctx.formation then return false end
	-- Alternate Rebound takes the partner along. Don't drag a teammate.
	if Ability.GetAutoCastState and Ability.GetAutoCastState(ab) then return false end
	local hx,hy=origin(hero)
	local z=Entity.GetAbsOrigin(hero).z
	local rng=hb.ab_range(hero,ab,450)
	local leap=special(ab,{"max_jump_distance"})
	if leap<=0 then leap=math.min(750,rng) end
	local radius=special(ab,{"landing_radius"})
	if radius<=0 then radius=300 end
	local team=Ability.GetTargetTeam(ab) or 0
	local allies=partners(hero)
	local targets={}
	for _,u in ipairs(ctx.units) do if fight.volley_target(u) then targets[#targets+1]=u end end
	local best
	local function test(a,ax,ay)
		local gap=dist(hx,hy,ax,ay)
		if gap>rng or not fight.safe_dash(ctx,ax,ay) then return end
		local delay=0.25+gap/1700
		local x,y,_,n=fight.best_circle(ax,ay,targets,radius,leap,delay,ctx.focus,true)
		if not x or n==0 or dist(x,y,ax,ay)>leap+1 or not open(x,y,z) or not fight.safe_dash(ctx,x,y) then return end
		if ctx.danger_fn then
			local steps=math.ceil(dist(ax,ay,x,y)/100)
			for i=1,steps-1 do
				if (ctx.danger_fn(ax+(x-ax)*i/steps,ay+(y-ay)*i/steps) or 0)>0.25 then return end
			end
		end
		local hits,important=0,false
		for _,u in ipairs(targets) do
			if (u.x+(u.vx or 0)*delay-x)^2+(u.y+(u.vy or 0)*delay-y)^2<=radius^2 then
				hits=hits+1
				if fight.elite(u) then important=true end
			end
		end
		if hits<1 or (hits==1 and not (important or spring)) or (hits>5 and ctx.hp<0.8) then return end
		local score=hits+(important and 2 or 0)-gap*0.0003
		if sash then
			for _,p in ipairs(allies) do
				if (p.x-x)^2+(p.y-y)^2<=400^2 then score=score+0.65+0.4*(1-p.hp) end
			end
		end
		if not best or score>best.score then best={score=score,anchor=a,x=x,y=y,n=hits} end
	end
	if team==0 or has(team,scope.TEAM_FRIENDLY_BIT) then
		for _,a in ipairs(allies) do test(a.npc,a.x,a.y) end
	end
	if has(team,scope.TEAM_ENEMY_BIT) and ctx.focus and fight.volley_target(ctx.focus) then
		test(ctx.focus.npc,ctx.focus.x,ctx.focus.y)
	end
	if not best then return false end
	ctx.aim_log=string.format(" rebound=%d at=(%.0f,%.0f)",best.n,best.x,best.y)
	return hb.cast_vec_tgt(ab,best.anchor,best.x,best.y,ctx)
end

function hb.marci(hero,ctx,allow_fn)
	if ctx.dodge_pending or ctx.dodge_only then return false end
	local hx,hy=origin(hero)
	local held=NPC.GetAbility(hero,"marci_grapple_throw_dc")
	if held and hb.valid_ab(held) and not Ability.IsHidden(held) and Ability.GetLevel(held)>0 then
		return fight.marci_throw(hero,ctx,allow_fn)
	end
	local sash=fight.has_relic(hero,"royal_escort_sash")
	local bg=not sash and hb.find_ab(hero,{"marci_bodyguard_dc","marci_bodyguard"},allow_fn)
	local buff,rng,cleanse
	if bg and hb.ready_ok(hero,bg,ctx) and not Ability.IsPassive(bg) then
		rng=hb.ab_range(hero,bg,600)
		cleanse=special(bg,{"strong_dispel"})>0
		buff=hb.ab_beh(bg)
		if has(buff,scope.B_UNIT) then
			local save=hb.aid_target(hero,ctx,rng,0.38,cleanse)
			if save and not NPC.HasModifier(save,"modifier_marci_bodyguard_dc_escort") then
				return hb.cast_tgt(bg,save,ctx)
			end
		end
	end

	local ult=hb.find_ab(hero,{"marci_unleash_dc","marci_unleash"},allow_fn)
	local spring=ult and Ability.GetLevel(ult)>0 and fight.has_relic(hero,"springstep_boots")
	local tempest=fight.has_relic(hero,"tempest_wraps")
	local flurry=NPC.HasModifier(hero,"modifier_marci_unleash_flurry")
	local active=flurry or NPC.HasModifier(hero,"modifier_marci_unleash")
	local n,elite=hb.contact(ctx,math.min(300,(NPC.GetAttackRange(hero) or 150)+100),0.18)
	-- During the actual flurry keep the attack chain intact. Between
	-- flurries a fresh Rebound can extend Unleash or close a new gap.
	if flurry and n>0 and not ctx.kiting then return false end
	if not active and not ctx.kiting and ult and hb.ready_ok(hero,ult,ctx) and precious_ok(ctx) then
		local count=0
		for _,u in ipairs(ctx.units) do
			if (u.x-hx+0.35*(u.vx or 0))^2+(u.y-hy+0.35*(u.vy or 0))^2<=360^2
				and fight.boss_target(ctx,u) and fight.can_strike(hero,u,0.35) then
				count=count+1
				if ctx.boss_fight or count>=2 or fight.elite(u) then return hb.cast_nt(ult,ctx) end
			end
		end
	end
	if buff then
		if has(buff,scope.B_NO_TARGET) and not has(buff,scope.B_UNIT) then
			if hb.enemies_in(ctx.units,hx,hy,700)>0 then return hb.cast_nt(bg,ctx) end
		else
			local a=hb.best_ally(hero,rng,"frontline",ctx.units)
			if a and not NPC.HasModifier(a,"modifier_marci_bodyguard_dc_escort")
				and (ctx.big or hb.enemies_in(ctx.units,hx,hy,700)>=2) then return hb.cast_tgt(bg,a,ctx)
			elseif ctx.hp<0.65 and hb.enemies_in(ctx.units,hx,hy,600)>0 then return hb.cast_tgt(bg,hero,ctx) end
		end
	end
	local close=active and n>0 and (elite or tempest)
	local reb=hb.find_ab(hero,{"marci_companion_run_dc","marci_companion_run"},allow_fn)
	if reb and (not close or spring) and hb.ready_ok(hero,reb,ctx) then
		local ok,cp,inst=rebound(hero,ctx,reb,spring,sash)
		if ok then return ok,cp,inst end
	end
	-- With Tempest Wraps each pulse that hits a captain refunds two
	-- seconds on basic abilities. Keep the captain close to the next pulse.
	if not close or ctx.trapped then
		local grap=hb.find_ab(hero,{"marci_grapple_dc","marci_grapple"},allow_fn)
		if grap and hb.ready_ok(hero,grap,ctx) then
			local sent,cp,inst=grapple(hero,ctx,grap)
			if sent then return sent,cp,inst end
		end
	end
	local sd=hb.find_ab(hero,{"marci_special_delivery_dc"},allow_fn)
	if sd and hb.ready_ok(hero,sd,ctx) then
		local x,y,sc,hits=fight.best_line(hx,hy,ctx.units,200,1500,850,0.2,ctx.focus)
		if x and (hits>=2 or sc>=2.2) then return hb.cast_pos(sd,x,y,ctx) end
	end
	return false
end

hb.DISPATCH.marci=hb.marci
end
