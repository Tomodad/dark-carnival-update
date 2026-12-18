return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, has, B_UNIT, B_POINT = scope.dist, scope.has, scope.B_UNIT, scope.B_POINT

-- =============================================================================
-- SPIRIT BREAKER: Bulldoze (+ Imperator's Regalia) -> Planar Pocket ->
--                 Nether Strike (POINT AoE + Planeshifting!) -> Safe Charge
-- =============================================================================
local function charging(hero)
	return hb.has_mod(hero,"modifier_spirit_breaker_charge_of_darkness")
		or hb.has_mod(hero,"modifier_spirit_breaker_charge_of_darkness_dc")
end
local function bulldozing(hero)
	return hb.has_mod(hero,"modifier_spirit_breaker_bulldoze")
		or hb.has_mod(hero,"modifier_spirit_breaker_bulldoze_dc")
end

local function valid_charge(u)
	return u.npc and Entity.IsAlive(u.npc) and u.visible~=false and (u.hp or 1)>0
		and not (u.immune or u.attack_only or u.decoy or u.prio_destroy)
end

-- Don't pay for a chain of bashes by charging into a second pack. Count
-- the units around the destination, including enemies outside attack range.
local function landing(units,x,y,lead,except,cap)
	local n=0
	for _,v in ipairs(units) do
		if v~=except and not v.decoy and not v.attack_only and v.visible~=false and (v.hp or 1)>0 then
			local dx,dy=v.x+(v.vx or 0)*lead-x,v.y+(v.vy or 0)*lead-y
			if dx*dx+dy*dy<430*430 then
				n=n+((v.big or v.elite) and 2 or 1)
				if n>cap then return n end
			end
		end
	end
	return n
end

function fight.sb_exit(hero,ctx,goal,allow_fn,route)
	if not goal or ctx.dodge_pending or ctx.no_dash or charging(hero) then return false end
	local hx,hy=origin(hero)
	local gx,gy=goal.x-hx,goal.y-hy
	local len=math.sqrt(gx*gx+gy*gy)
	if len<360 then return false end
	local chg=hb.find_ab(hero,{"spirit_breaker_charge_of_darkness_dc","spirit_breaker_charge_of_darkness"},allow_fn)
	local best,score
	if chg and len>=570 and not fight.has_relic(hero,"frenzied_whistle") and hb.ready_ok(hero,chg,ctx) then
		local speed=math.max(500,(NPC.GetMoveSpeed(hero) or 300)+(scope.special(chg,{"movement_speed"}) or 0))
		local cap=ctx.hp<0.33 and 1 or (ctx.hp<0.62 and 2 or 4)
		for _,u in ipairs(ctx.units) do
			local d=dist(hx,hy,u.x,u.y)
			if d>=485 and d<=math.min(1900,len+85) and valid_charge(u) and not (u.big or u.hero or u.elite) then
				local lead=math.min(1.45,0.10+d/speed)
				local x,y=u.x+(u.vx or 0)*lead,u.y+(u.vy or 0)*lead
				local progress=len-dist(x,y,goal.x,goal.y)
				local side=math.abs((x-hx)*gy-(y-hy)*gx)/len
				if progress>=385 and progress>=d*0.68 and side<=math.min(395,d*0.38)
					and len-dist(u.x,u.y,goal.x,goal.y)>d*0.65 then
					local pack=landing(ctx.units,x,y,lead,u,cap)
					local sc=progress-side*0.85-pack*175
					if pack<=cap and (not score or sc>score) and route(u.x,u.y) and route(x,y)
						and fight.safe_dash(ctx,u.x,u.y,true) and fight.safe_dash(ctx,x,y,true) then
						best,score=u,sc
					end
				end
			end
		end
	end
	local w=hb.find_ab(hero,{"spirit_breaker_bulldoze_dc","spirit_breaker_bulldoze"},allow_fn)
	if w and not bulldozing(hero) and hb.ready_ok(hero,w,ctx)
		and (not best or NPC.GetMana(hero)>=(Ability.GetManaCost(chg) or 0)+(Ability.GetManaCost(w) or 0)) then
		return hb.cast_nt(w,ctx)
	end
	if best then
		ctx.aim_log=string.format(" +%d",math.floor(len-dist(best.x,best.y,goal.x,goal.y)))
		return hb.cast_tgt(chg,best.npc,ctx)
	end
	return false
end

-- Do not spend the exit margin on an offensive jump. sb_exit still runs
-- separately and only accepts a charge that makes progress down a clear path.
local function can_return(ctx,hx,hy,x,y,delay)
	local left=ctx.wave_left
	if not left or left>55 then return true end
	if left<=6 then return false end
	local g=ctx.exit_goal
	if not g then return left>10 end
	local after=dist(x,y,g.x,g.y)
	local speed=math.max(225,math.min(420,NPC.GetMoveSpeed(ctx.hero) or 300))
	if left<=12 and after>dist(hx,hy,g.x,g.y)+60 then return false end
	return left>delay+4+after*1.35/speed
end

-- Voodoo Staff is triggered by casting R. A lethal slam on a few stragglers
-- leaves the ward with nothing to bounce to. Score survivors at cast completion.
-- A dodge can cancel Nether Strike during its one-second cast. The
-- request alone does not consume Voodoo Staff. Watch during cooldown too.
local function watch_ward(hero,t)
	local p=hb.sb_ward_check
	if not p then return end
	if t<p.at or t-p.at>=20 then hb.sb_ward_check=nil;return end
	local ns=NPC.GetAbility(hero,p.name)
	if not ns or ns~=p.ns then hb.sb_ward_check=nil;return end
	if (Ability.GetCooldown(ns) or 0)>0 and not Ability.IsInAbilityPhase(ns) then
		hb.sb_ward_at=p.at
		hb.sb_ward_check=nil
	elseif t>=p.due and not Ability.IsInAbilityPhase(ns) then
		hb.sb_ward_check=nil
	end
end

local function has_ward(hero,t)
	if not fight.has_relic(hero,"death_ward") then return false end
	if hb.sb_ward_check or (hb.sb_ward_at and t>=hb.sb_ward_at and t-hb.sb_ward_at<20) then return false end
	local it=NPC.GetItem(hero,"item_dark_carnival_relic_death_ward",true)
	return not it or (Ability.GetCooldown(it) or 0)<=0
end

-- Sun Beam follows facing. Score the first ticks from the cast position;
-- avoid credit for units behind us or for a beam still on cooldown.
local function charge_beam(hero,hx,hy)
	if not fight.has_relic(hero,"sun_beam") or fight.has_relic(hero,"sun_beam_cooldown")
		or fight.has_relic(hero,"sun_beam_active") then return end
	local item=NPC.GetItem(hero,"item_dark_carnival_relic_sun_beam",true)
	if item and (Ability.GetCooldown(item) or 0)>0 then return end
	local length=item and scope.special(item,{"beam_length"}) or 0
	if not length or length<=0 then length=1000 end
	local allies,team={},Entity.GetTeamNum(hero)
	for _,u in ipairs(fight.heroes()) do
		if u~=hero and Entity.IsAlive(u) and not Entity.IsDormant(u) and Entity.GetTeamNum(u)==team
			and not NPC.IsIllusion(u) and not NPC.HasState(u,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then
			local x,y=origin(u)
			local frac=Entity.GetHealth(u)/math.max(1,Entity.GetMaxHealth(u))
			if frac<0.92 and dist(hx,hy,x,y)<=length then
				allies[#allies+1]={dx=x-hx,dy=y-hy,bonus=math.min(1.05,(1-frac)*1.6)}
			end
		end
	end
	return {allies=allies,length=length}
end

local function charge_bonus(ctx,beam,trail,hx,hy,x,y,speed)
	local len=dist(hx,hy,x,y)
	if len<1 then return 0 end
	local nx,ny=(x-hx)/len,(y-hy)/len
	local bonus=0
	if trail then
		local count=hb.line_hits(ctx,x,y,138,0.12,speed)
		bonus=math.min(4,math.max(0,count-1))*0.20
	end
	if not beam then return bonus end
	local count=hb.line_hits(ctx,hx+nx*beam.length,hy+ny*beam.length,130,0.26,100000)
	local heal=0
	for _,a in ipairs(beam.allies) do
		if a.dx*nx+a.dy*ny>0 and math.abs(a.dx*ny-a.dy*nx)<=130 then heal=heal+a.bonus end
	end
	return bonus+math.min(count,5)*0.18+math.min(heal,1.45)
end

local function ward_center(hero,ctx,ns,hx,hy,rng,lead,radius)
	local damage=scope.special(ns,{"damage"}) or 0
	if damage<=0 then damage=50+100*Ability.GetLevel(ns) end
	local list={}
	for _,u in ipairs(ctx.units) do
		if valid_charge(u) and (u.hp or 0)>damage and (u.big or u.hero or u.elite or (u.hits_to_kill or 3)>1.5) then
			local px,py=u.x+u.vx*lead,u.y+u.vy*lead
			if (px-hx)^2+(py-hy)^2<=(rng+radius+575)^2 then list[#list+1]=u end
		end
	end
	if #list<2 then return end
	local x,y,_,hits=fight.best_circle(hx,hy,list,radius,rng,lead,ctx.focus,true)
	if not x or hits<2 then return end
	-- Count up to six neighbours reachable from a real first target in the slam.
	local n,priority=0,false
	for i,u in ipairs(list) do
		local px,py=u.x+u.vx*lead,u.y+u.vy*lead
		if (px-x)^2+(py-y)^2<=radius*radius then
			priority=priority or u.hero or u.big or u.elite
			local count=1
			for j,v in ipairs(list) do
				if i~=j and (v.x+v.vx*lead-px)^2+(v.y+v.vy*lead-py)^2<=575^2 then
					count=count+1
					if count==7 then break end
				end
			end
			n=math.max(count,n)
			if n==7 then break end
		end
	end
	if n<3 and not (n>=2 and priority) then return end
	if not fight.safe_dash(ctx,x,y) then return end
	return x,y,n
end

function hb.spirit_breaker(hero, ctx, allow_fn)
	if hb.sb_ward_check then watch_ward(hero,GameRules.GetGameTime()) end
	local hx, hy = origin(hero)
	local units = ctx.units
	local regalia=fight.has_relic(hero,"imperators_regalia")
	if charging(hero) then return false end

	-- 1) Bulldoze (status resist + MS; Imperator's Regalia drops bash clones behind him -> keep active!)
	local bull = hb.find_ab(hero, {"spirit_breaker_bulldoze_dc","spirit_breaker_bulldoze"}, allow_fn)
	if bull and hb.ready_ok(hero, bull, ctx) and not bulldozing(hero) then
		local imp = regalia
		if hb.enemies_in(units, hx, hy, imp and 1280 or 850) >= (imp and 1 or 2) or ctx.big or ctx.hp < 0.70 then
			return hb.cast_nt(bull, ctx)
		end
	end

	-- 2) Planar Pocket (Shard damage redirect shield on self)
	local pp = hb.find_ab(hero, {"spirit_breaker_planar_pocket"}, allow_fn)
	if pp and hb.ready_ok(hero, pp, ctx) then
		if hb.enemies_in(units, hx, hy, 700) >= 2 or ctx.big then
			return hb.cast_nt(pp, ctx)
		end
	end

	-- 3) Nether Strike (DC: POINT | AOE Greater Bash slam; Planeshifting Gauntlets grants 6s ethereal + 75 AS)
	local ns = hb.find_ab(hero, {"spirit_breaker_nether_strike_dc", "spirit_breaker_nether_strike"}, allow_fn)
	local pshift=fight.has_relic(hero,"planeshifting_gauntlets")
	local swarmed=hb.enemies_in(units,hx,hy,420)>=5
	local low=ctx.kiting or ctx.trapped or ctx.hp<0.56
	if ns and (not ctx.wave_left or ctx.wave_left>6) and hb.ready_ok(hero, ns, ctx) and ctx.hp >= (pshift and 0.25 or 0.36)
		and not ctx.dodge_pending and not ctx.exit_rush and not (low and swarmed and not pshift) then
		local t=GameRules.GetGameTime()
		local ward=has_ward(hero,t)
		local ordinary=precious_ok(ctx) or pshift
		local beh = hb.ab_beh(ns)
		local rng = hb.ab_range(hero, ns, 750)
		if has(beh, B_POINT) then
			local lead=Ability.GetCastPoint(ns,false) or 1.0
			local radius=hb.radius(ns,400)
			local x,y,n
			if ward and not ctx.boss_fight and not low and (not ctx.wave_left or ctx.wave_left>8) then
				x,y,n=ward_center(hero,ctx,ns,hx,hy,rng,lead,radius)
			end
			if ctx.boss_fight and ordinary then
				local boss=ctx.boss_u
				if fight.boss_available(boss) and fight.volley_target(boss) then
					local px,py=boss.x+(boss.vx or 0)*lead,boss.y+(boss.vy or 0)*lead
					local f=math.min(1,rng/math.max(1,dist(hx,hy,px,py)))
					local bx,by=hx+(px-hx)*f,hy+(py-hy)*f
					if dist(bx,by,px,py)<=radius-35 and fight.safe_dash(ctx,bx,by,false,lead)
						and (pshift or not low or hb.enemies_in(units,bx,by,360)<5) then x,y=bx,by end
				end
			elseif not x and ordinary then
				local sc,hits
				x,y,sc,hits=fight.best_circle(hx,hy,units,radius,rng,lead,ctx.focus)
				if x and ((low and not pshift and hb.enemies_in(units,x,y,360)>=5)
					or (hits < (pshift and 2 or 3) and sc < (pshift and 2.2 or 2.8))
					or not fight.safe_dash(ctx,x,y,false,lead)) then x=nil end
			end
			if x and can_return(ctx,hx,hy,x,y,lead) then
				local ok,cp,inst=hb.cast_pos(ns,x,y,ctx)
				if ok and ward then
					hb.sb_ward_check={at=t,due=t+math.max(0.35,lead+0.29),ns=ns,name=Ability.GetName(ns)}
					if n then ctx.aim_log=" Voodoo Staff targets="..n end
				end
				return ok,cp,inst
			end
		elseif ordinary and has(beh, B_UNIT) then
			local u = ctx.boss_fight and ctx.boss_u or fight.best_unit(hx, hy, units, rng, 0, ctx.focus, false)
			if u and (u.big or u.hero or pshift) and fight.boss_target(ctx,u) and dist(hx,hy,u.x,u.y)<=rng and can_return(ctx,hx,hy,u.x,u.y,1) and fight.safe_dash(ctx,u.x,u.y) then
				return hb.cast_tgt(ns, u.npc, ctx)
			end
		end
	end

	-- 4) Charge of Darkness (charge through enemy line when healthy & not already charging!)
	local chg = hb.find_ab(hero, {"spirit_breaker_charge_of_darkness_dc", "spirit_breaker_charge_of_darkness"}, allow_fn)
	if chg and (not ctx.wave_left or ctx.wave_left>6) and not ctx.exit_rush and not ctx.kiting and not ctx.dodge_pending and hb.ready_ok(hero, chg, ctx) and ctx.hp >= 0.46
		and not hb.has_mod(hero, "modifier_spirit_breaker_charge_of_darkness") then
		local best_u, best_score = nil, -math.huge
		local whistle=fight.has_relic(hero,"frenzied_whistle")
		local dice=fight.has_relic(hero,"heavy_dice")
		local repeated=false
		-- Whistle can add two uncontrollable long charges. Count the return
		-- walk before the first order, including mana needed for Bulldoze.
		if whistle then
			local reserve=0
			if bull and not bulldozing(hero) then reserve=Ability.GetManaCost(bull) or 0 end
			local mana=NPC.GetMana(hero) or 0
			local extra=math.min(2,math.max(0,math.floor(mana/math.max(1,Ability.GetManaCost(chg) or 0))-1))
			if extra>0 then
				repeated=true
				local back=ctx.exit_goal and dist(hx,hy,ctx.exit_goal.x,ctx.exit_goal.y) or 0
				local deadline=9+(back+extra*2500)/math.max(225,NPC.GetMoveSpeed(hero) or 300)
				if ctx.hp<0.7 or (ctx.wave_left and ctx.wave_left<=deadline)
					or (#units<3 and not ctx.big) or hb.enemies_in(units,hx,hy,550)>=9
					or mana<(1+extra)*(Ability.GetManaCost(chg) or 0)+reserve then return false end
			end
		end
		local speed=math.max(500,(NPC.GetMoveSpeed(hero) or 300)+(scope.special(chg,{"movement_speed"}) or 0))
		local width=math.max(135,hb.radius(chg,275)-45)
		local cap=ctx.hp<0.62 and 3 or (bulldozing(hero) and 7 or 5)
		local landing_units=ctx.landing_units or units
		local beam=charge_beam(hero,hx,hy)
		local trail=fight.has_relic(hero,"spectral_prowlers")
		for i = 1, #units do
			local u = units[i]
			local d = dist(hx, hy, u.x, u.y)
			if d>420 and d<=1600 and valid_charge(u)
				and (u.big or u.hero or #units>=2) then
				local lead=math.min(1.25,0.1+d/speed)
				local x,y=u.x+(u.vx or 0)*lead,u.y+(u.vy or 0)*lead
				local n = hb.line_hits(ctx,x,y,width,0.1,speed)
				local beyond=ctx.exit_goal and ctx.wave_left and ctx.wave_left<=26
					and dist(x,y,ctx.exit_goal.x,ctx.exit_goal.y)>dist(hx,hy,ctx.exit_goal.x,ctx.exit_goal.y)+225
				local score=(u.weight or 1)+math.min(6,n)*(dice and 1.0 or 0.78)-d/1800
				if regalia then score=score+math.floor(d/600)*0.65 end
				if beam or trail then score=score+charge_bonus(ctx,beam,trail,hx,hy,x,y,speed) end
				if repeated and not u.big and not u.hero and n<3 then score=-math.huge end
				if not beyond and (u.big or u.hero or n>=2) and (not whistle or ctx.hp>=0.60 or u.big) and score>best_score and dist(hx,hy,x,y)<=1600
					and can_return(ctx,hx,hy,x,y,lead) and landing(landing_units,x,y,lead,u,cap)<=cap
					and fight.safe_dash(ctx,u.x,u.y) and fight.safe_dash(ctx,x,y) then
					best_score,best_u=score,u
				end
			end
		end
		if best_u then
			return hb.cast_tgt(chg, best_u.npc, ctx)
		end
	end
	return false
end

hb.DISPATCH.spirit_breaker = hb.spirit_breaker
end
