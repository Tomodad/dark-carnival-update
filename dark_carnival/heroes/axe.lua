return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local has, B_UNIT, B_POINT, B_NO_TARGET = scope.has, scope.B_UNIT, scope.B_POINT, scope.B_NO_TARGET
local B_PASSIVE, MUTED, ready, mark = scope.B_PASSIVE, scope.MUTED, scope.ready, scope.mark
local special, is_dc_boss_name = scope.special, scope.is_dc_boss_name

function hb.axe_call(hero, call, ctx, drum)
	local bm = NPC.GetItem(hero, "item_blade_mail", true)
	if bm and ready(hero,bm) and not NPC.HasState(hero,MUTED)
		and not hb.has_mod(hero,"modifier_item_blade_mail_reflect")
		and Ability.CastNoTarget(bm,false,ctx.push==true,true,ctx.tag)~=false then
		mark(bm)
	end
	local mana=NPC.GetMana(hero)
	local ok,cp,inst=hb.cast_nt(call,ctx)
	if ok and drum then hb.axe_drum={hero=hero,t=GameRules.GetGameTime(),mana=mana} end
	return ok,cp,inst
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

-- Battle Hunger with Bloody Stew shares half the healing within 600
-- of the *recipient*. Preserve emergency saves before comparing clusters.
local function hunger_target(hero,ctx,rng,stew)
	local hx,hy=origin(hero)
	local candidates={}
	local function add(a)
		if not Entity.IsAlive(a) or Entity.IsDormant(a) or NPC.IsIllusion(a)
			or Entity.GetTeamNum(a)~=Entity.GetTeamNum(hero)
			or NPC.HasState(a,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then return end
		local x,y=origin(a)
		if dist(hx,hy,x,y)>rng+(stew and 600 or 0) then return end
		local hp=Entity.GetHealth(a)/math.max(1,Entity.GetMaxHealth(a))
		candidates[#candidates+1]={a=a,x=x,y=y,hp=hp,need=1-hp}
	end
	add(hero)
	if not fight.brawl then
		for _,a in ipairs(fight.heroes()) do if a~=hero then add(a) end end
	end
	local best,rank
	for _,a in ipairs(candidates) do
		if dist(hx,hy,a.x,a.y)<=rng and not NPC.HasModifier(a.a,"modifier_axe_battle_hunger_dc") then
			local near=hb.enemies_in(ctx.units,a.x,a.y,590)
			local value=a.need+math.min(3,near)*0.043+(a.hp<0.33 and 2 or 0)
			if a.a==hero and a.hp<0.75 and (ctx.kiting or ctx.trapped or ctx.exit_rush)
				and near>=2 then value=value+0.54 end
			local share=0
			if stew then
				for _,b in ipairs(candidates) do
					if a~=b and dist(a.x,a.y,b.x,b.y)<=600 then share=share+0.5*b.need end
				end
				value=value+share
			end
			if (a.hp<0.65 or (stew and share>=0.25 and near>0) or (a.a==hero and near>0 and (a.hp<0.88 or (a.hp<0.96 and near>=3))))
				and (not rank or value>rank) then best,rank=a.a,value end
		end
	end
	return best
end

local function drum_running(hero,call,t)
	local state=hb.axe_drum
	if not state or state.hero~=hero or t<state.t or t>state.t+7.3 then return false end
	if not state.active and ((Ability.GetCooldown(call) or 0)>0 or NPC.GetMana(hero)<state.mana-45
		or NPC.HasModifier(hero,"modifier_axe_berserkers_call_armor")) then state.active=true end
	return state.active or t<state.t+0.65
end

local function rotor_step(hero,ctx,helix,t,count,boss)
	local r=hb.axe_rotor
	if not r or r.hero~=hero or t<r.start or t>(r.until_t or r.start+2) then
		r={hero=hero,start=t,count=0}
		hb.axe_rotor=r
	end
	if r.until_t then return false end
	local cost=math.max(60,Ability.GetManaCost(helix) or 0)
	local mp=NPC.GetMana(hero)
	if r.pending then
		if (Ability.GetCooldown(helix) or 0)>0 or mp<=r.mana-cost*0.68 then
			r.count=r.count+1
			if r.count==5 then r.until_t=r.pending+3;return false end
			r.pending=nil
		elseif t-r.pending<0.32 then return false
		else r.pending=nil end
	end
	if count==0 or ctx.dodge_pending or (ctx.kiting and not ctx.trapped) then return false end
	if r.count==0 then
		if not (boss or count>=4 or (ctx.trapped and count>=3)) or mp<5*cost then return false end
		r.start=t
	end
	if not hb.ready_ok(hero,helix,ctx) then return false end
	local sent,cp,inst=hb.cast_nt(helix,ctx)
	if sent then
		r.pending,r.mana=t,mp
		ctx.aim_log=" rotor="..(r.count+1).."/5"
		return true,cp,inst
	end
	return false
end

-- Culling Blade kills normal creeps outright. Damage and the execute
-- threshold only affect the decision for captains and bosses.
local function leap_ok(ctx,x,y)
	return (not GridNav or not GridNav.IsTraversable or GridNav.IsTraversable(Vector(x,y,Entity.GetAbsOrigin(ctx.hero).z)))
		and fight.safe_dash(ctx,x,y)
end

-- Culling Blade kills normal creeps outright. During retreat use the next
-- walkable bend, not the centre of a group behind Axe.
function fight.axe_escape(hero,ctx,goal,slack,allow_fn)
	if not goal or ctx.no_dash or ctx.dodge_pending or ctx.dodge_only or fight.brawl then return false end
	local hx,hy=origin(hero)
	local dx,dy=goal.x-hx,goal.y-hy
	local d=math.sqrt(dx*dx+dy*dy)
	if d<245 then return false end
	local near=hb.enemies_in(ctx.units,hx,hy,420)
	local blade=hb.find_ab(hero,{"axe_culling_blade_dc"},allow_fn)
	if near>0 and (ctx.hp<0.44 or near>=3) and blade and hb.ready_ok(hero,blade,ctx) and has(hb.ab_beh(blade),B_POINT) then
		local reach=math.min(d-18,hb.ab_range(hero,blade,500)-18)
		local radius=hb.radius(blade,250)-12
		local speed=special(blade,{"leap_speed"})
		if speed<100 then speed=1000 end
		local t=GameRules.GetGameTime()
		local best,rank
		for _,off in ipairs({0,0.42,-0.42,0.76,-0.76}) do
			local c,s=math.cos(off),math.sin(off)
			local x=hx+(c*dx-s*dy)*reach/d
			local y=hy+(c*dy+s*dx)*reach/d
			local gain=d-dist(x,y,goal.x,goal.y)
			if gain>=192 and leap_ok(ctx,x,y) then
				local n,risk=0,0
				local eta=0.1+reach/speed
				for _,u in ipairs(ctx.units) do
					if fight.volley_target(u,true) then
						local gap=dist(x,y,u.x+(u.vx or 0)*eta,u.y+(u.vy or 0)*eta)
						if gap<=radius and not (fight.elite(u) or u.caster_boss or NPC.IsBoss(u.npc) or is_dc_boss_name(u.name or "")) then
							if fight.expected_health(u,Entity.GetHealth(u.npc),t,eta)>0 then n=n+1 end
						elseif gap<math.min(420,math.max(275,(u.reach or 150)+64)) then
							risk=risk+(fight.elite(u) and 3 or 1)
						end
					end
				end
				local score=gain+math.min(n,5)*105-risk*220
				if risk<=1 and (n>=2 or (ctx.hp<0.46 and n>0) or (ctx.hp<0.30 and risk==0 and near>=2))
					and (not rank or score>rank) then best,rank={x=x,y=y,gain=gain,n=n},score end
			end
		end
		if best then
			ctx.aim_log=string.format(" exit kills=%d gain=%.0f",best.n,best.gain)
			return hb.cast_pos(blade,best.x,best.y,ctx)
		end
	end
	if ctx.hp<0.64 and slack>=0.58 and (not ctx.danger_fn or (ctx.danger_fn(hx,hy) or 0)<0.2)
		and not hb.has_mod(hero,"modifier_axe_battle_hunger_dc") then
		local w=hb.find_ab(hero,{"axe_battle_hunger_dc"},allow_fn)
		if w and hb.ready_ok(hero,w,ctx) then
			ctx.aim_log=" exit heal=self"
			return hb.cast_tgt(w,hero,ctx)
		end
	end
	return false
end

local function cull_execute(hero,ctx,ab,rng,radius,t)
	local hx,hy=origin(hero)
	local execute=special(ab,{"captain_execute_pct"})
	local dmg=special(ab,{"damage","kill_threshold"})
	local speed=special(ab,{"leap_speed"})
	if speed<100 then speed=1050 end
	local active,priority={},nil
	for _,u in ipairs(ctx.units) do
		if fight.volley_target(u,true) and dist(hx,hy,u.x,u.y)<=rng+radius+150 then
			local dt=0.1+math.min(rng,dist(hx,hy,u.x,u.y))/speed
			local hp=fight.expected_health(u,Entity.GetHealth(u.npc),t,dt)
			if hp>0 then
				active[#active+1]=u
				local boss=NPC.IsBoss(u.npc) or is_dc_boss_name(u.name or "")
				local captain=u.elite or (u.name or ""):find("captain",1,true)
				if (captain and not boss and hp*100<=Entity.GetMaxHealth(u.npc)*execute)
					or ((boss or captain) and hp<=dmg) then
					local px,py=u.x+(u.vx or 0)*dt,u.y+(u.vy or 0)*dt
					local d=dist(hx,hy,px,py)
					if d>rng then
						px,py=hx+(px-hx)*rng/d,hy+(py-hy)*rng/d
					end
					if d<=rng+radius-35 and leap_ok(ctx,px,py) then
						if captain and not boss then return px,py,"execute" end
						priority={px,py}
					end
				end
			end
		end
	end
	if priority then return priority[1],priority[2],"finish" end
	return nil,nil,nil,active,speed
end

local function cull_landing(hero,ctx,rng,radius,active,speed)
	if not active or #active==0 then return end
	local hx,hy=origin(hero)
	local whet=fight.has_relic(hero,"executioners_whetstone")
	local focus=ctx.focus and fight.volley_target(ctx.focus,true) and ctx.focus or nil
	local lead=0.1+math.min(0.65,(focus and dist(hx,hy,focus.x,focus.y) or rng*0.65)/speed)
	local x,y=fight.best_circle(hx,hy,active,radius,rng,lead,focus,whet)
	if not x or not leap_ok(ctx,x,y) then return end
	local dt=0.1+dist(hx,hy,x,y)/speed
	local creeps,major,boss=0,0,false
	for _,u in ipairs(active) do
		if dist(x,y,u.x+(u.vx or 0)*dt,u.y+(u.vy or 0)*dt)<=radius then
			if NPC.IsBoss(u.npc) or is_dc_boss_name(u.name or "") then boss=true
			elseif fight.elite(u) then major=major+1
			else creeps=creeps+1 end
		end
	end
	if boss or creeps+major>=3 or (major>0 and creeps>=1) or (whet and creeps>=2) then
		return x,y,"creeps="..creeps.." captains="..major
	end
end

function hb.axe(hero, ctx, allow_fn)
	local hx,hy=origin(hero)
	local t=GameRules.GetGameTime()
	local units=ctx.units
	local cull=hb.find_ab(hero,{"axe_culling_blade_dc","axe_culling_blade"},allow_fn)
	local flags,rng,radius,active,speed
	if cull and ctx.hp>=0.38 and not ctx.kiting and not ctx.dodge_pending and not ctx.dodge_only and hb.ready_ok(hero,cull,ctx) then
		flags,rng,radius=hb.ab_beh(cull),hb.ab_range(hero,cull,500),hb.radius(cull,250)
		if has(flags,B_POINT) then
			local x,y,why
			x,y,why,active,speed=cull_execute(hero,ctx,cull,rng,radius,t)
			if x then
				ctx.aim_log=" cull="..why
				return hb.cast_pos(cull,x,y,ctx)
			end
		end
	else cull=nil end
	local call=hb.find_ab(hero,{"axe_berserkers_call_dc","axe_berserkers_call"},allow_fn)
	local drum=call and fight.has_relic(hero,"red_mist_war_drum")
	local running=drum and drum_running(hero,call,t)
	local call_pack=false
	if call and not running and hb.ready_ok(hero,call,ctx) then
		local radius=hb.radius(call,315)
		local n,score,hits=fight.contact_targets(call,units,hx,hy,radius)
		local major=false
		for _,u in ipairs(hits) do if fight.elite(u) then major=true;break end end
		if drum and not ctx.kiting and not ctx.dodge_pending then
			-- Incoming enemies can enter the travelling taunt after activation.
			local approaching,big=hb.contact(ctx,radius-20,0.58)
			if approaching>=2 or big then major=true end
		end
		if major or (n>=2 and ctx.hp<0.45) then return hb.axe_call(hero,call,ctx,drum) end
		call_pack=n>=3 or score>=3 or (n>=1 and ctx.hp<0.60)
	end

	local helix=hb.find_ab(hero,{"axe_counter_helix_dc","axe_counter_helix"},allow_fn)
	if helix and Ability.GetLevel(helix)>0 and not Ability.IsHidden(helix) then
		local beh=hb.ab_beh(helix)
		local rotor=fight.has_relic(hero,"raging_rotor")
		if has(beh,B_NO_TARGET) and (rotor or not has(beh,B_PASSIVE)) then
			local n,_,contacts=fight.contact_targets(helix,units,hx,hy,275)
			local boss=false
			for _,u in ipairs(contacts) do if fight.elite(u) then boss=true; break end end
			if rotor then
				local sent,cp,inst=rotor_step(hero,ctx,helix,t,n,boss)
				if sent then return true,cp,inst end
			elseif hb.ready_ok(hero,helix,ctx) and (ctx.mana or 0)>=((ctx.trapped or ctx.hp<0.45) and 0.16 or 0.30)
				and (n>=5 or (boss and ctx.mana>=0.35) or (ctx.trapped and n>=3) or (ctx.hp<0.5 and n>=4)) then
				return hb.cast_nt(helix,ctx)
			end
		end
	end
	if call_pack then return hb.axe_call(hero,call,ctx,drum) end
	local hunger=hb.find_ab(hero,{"axe_battle_hunger_dc"},allow_fn)
	if hunger and hb.ready_ok(hero,hunger,ctx) then
		local target=hunger_target(hero,ctx,hb.ab_range(hero,hunger,600),fight.has_relic(hero,"bloody_stew"))
		if target then
			ctx.aim_log=" hunger="..(NPC.GetUnitName(target) or "?")
			return hb.cast_tgt(hunger,target,ctx)
		end
	end

	if not cull then return false end
	local stationary=has(flags,B_NO_TARGET) and not has(flags,B_UNIT) and not has(flags,B_POINT)
	if not has(flags,B_POINT) then
		local target=hb.cull_target(units,hx,hy,stationary and radius or rng,radius,stationary)
		if not target or (not stationary and not leap_ok(ctx,target.x,target.y)) then return false end
		if has(flags,B_UNIT) then return hb.cast_tgt(cull,target.npc,ctx) end
		if stationary then return hb.cast_nt(cull,ctx) end
		return hb.cast_pos(cull,target.x,target.y,ctx)
	end
	local x,y,why=cull_landing(hero,ctx,rng,radius,active,speed)
	if x then
		ctx.aim_log=" cull="..why
		return hb.cast_pos(cull,x,y,ctx)
	end
	return false
end

hb.DISPATCH.axe = hb.axe
end
