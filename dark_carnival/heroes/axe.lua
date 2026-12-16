return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local has, B_UNIT, B_POINT, B_NO_TARGET = scope.has, scope.B_UNIT, scope.B_POINT, scope.B_NO_TARGET
local B_PASSIVE, MUTED, ready, mark = scope.B_PASSIVE, scope.MUTED, scope.ready, scope.mark
local special, is_dc_boss_name = scope.special, scope.is_dc_boss_name

local function souvenir(hero,key)
    local name="item_dark_carnival_relic_"..key
    local mod=NPC.GetModifier and NPC.GetModifier(hero,"modifier_"..name)
    local item=mod and Modifier.GetAbility and Modifier.GetAbility(mod)
    if not item then item=NPC.GetItem(hero,name,true) end
    return hb.valid_ab(item) and item or nil
end

local function value(item,key,base)
    local v=item and special(item,{key})
    return v and v>0 and v or base
end

-- Keep the actual aura for its full duration, including extra taunts.  Only
-- estimate expiry while the engine has not exposed the aura to this client.
local drum_mod="modifier_item_dark_carnival_relic_red_mist_war_drum_call"
local rage_mod="modifier_item_dark_carnival_relic_raging_rotor_frenzy"
local function drum_running(hero,call,t)
    local state=hb.axe_drum
    if NPC.HasModifier(hero,drum_mod) then
        hb.axe_drum={hero=hero,t=t,observed=true}
        return true
    end
    if not state or state.hero~=hero or t<state.t then return false end
    if state.observed or t>state.expires then hb.axe_drum=nil; return false end
    if not state.active and ((Ability.GetCooldown(call) or 0)>0
        or NPC.HasModifier(hero,"modifier_axe_berserkers_call_armor")
        or (t-state.t<=1.1 and NPC.GetMana(hero)<state.mana-45)) then state.active=true end
    if not state.active and t>=state.t+0.65 then hb.axe_drum=nil; return false end
    return true
end

local function spinning(r,t)
    return r and t>=r.start and (r.frenzy or (r.until_t and t<r.until_t)
        or (t-r.start<r.window and (r.pending~=nil or r.count>0)))
end

-- Sample before the dodge/attack branches. Issuing an order is not a paid
-- spin. Passive procs can put Helix on cooldown without spending any mana.
function fight.axe_observe(hero,t)
    local r=hb.axe_rotor
    if r and (r.hero~=hero or t<r.start or not fight.has_relic(hero,"raging_rotor")) then
        hb.axe_rotor,r=nil,nil
    end
    if NPC.HasModifier(hero,rage_mod) then
        if not (r and r.frenzy) then
            if scope.log then scope.log("axe rotor frenzy",r and string.format("%.2fs",t-r.start) or "active") end
            hb.axe_rotor={hero=hero,start=t,frenzy=true}
        end
        return hb.axe_rotor
    end
    if not r then return end
    if r.frenzy or (r.until_t and t>=r.until_t) then hb.axe_rotor=nil; return end
    if r.until_t then return r end
    local sent=r.pending
    if sent then
        local spent=r.mana-NPC.GetMana(hero)
        local m=NPC.GetModifier and NPC.GetModifier(hero,"modifier_item_dark_carnival_relic_raging_rotor")
        local stacks=m and Modifier.GetStackCount and Modifier.GetStackCount(m)
        if (stacks and stacks==r.count+1 and stacks~=r.prev_stacks)
            or (spent>=r.cost*0.68 and spent<=r.cost*1.12) then
            r.count=r.count+1
            r.pending=nil
            if scope.log then scope.log("axe rotor paid",r.count,"of",r.goal,string.format("%.2fs",sent-r.start)) end
            if r.count>=r.goal and sent-r.start<r.window then
                r.until_t=sent+r.duration
                return r
            end
        elseif t-sent>=0.32 then
            r.pending=nil
        end
    end
    if t-r.start>=r.window and not r.pending then hb.axe_rotor=nil; return end
    return r
end

function hb.axe_call(hero, call, ctx, drum)
	local bm = NPC.GetItem(hero, "item_blade_mail", true)
	if bm and ready(hero,bm) and not NPC.HasState(hero,MUTED)
		and not hb.has_mod(hero,"modifier_item_blade_mail_reflect")
		and Ability.CastNoTarget(bm,false,ctx.push==true,true,ctx.tag)~=false then
		mark(bm)
	end
	local mana=NPC.GetMana(hero)
	local ok,cp,inst=hb.cast_nt(call,ctx)
	if ok and drum then
        local t=GameRules.GetGameTime()
        local duration=value(souvenir(hero,"red_mist_war_drum"),"active_duration",7)
        hb.axe_drum={hero=hero,t=t,mana=mana,expires=t+(cp or 0.3)+duration}
        ctx.aim_log=" banner="..duration.."s"
    end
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
local function hunger_target(hero,ctx,ab,stew)
    local hx,hy=origin(hero)
    local rng=hb.ab_range(hero,ab,600)
    local src=stew and souvenir(hero,"bloody_stew")
    local radius=stew and value(src,"ally_heal_radius",600) or 0
    local share=stew and value(src,"ally_heal_pct",50)*0.01 or 0
    local base=value(ab,"heal_per_second",16)*value(ab,"duration",9)
    local candidates={}
    local function add(a)
        if not Entity.IsAlive(a) or Entity.IsDormant(a) or NPC.IsIllusion(a)
            or Entity.GetTeamNum(a)~=Entity.GetTeamNum(hero)
            or NPC.HasState(a,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then return end
        local x,y=origin(a)
        local d=dist(hx,hy,x,y)
        if d>rng+radius then return end
        local cap,hp=math.max(1,Entity.GetMaxHealth(a)),Entity.GetHealth(a)
        if hp<=0 then return end
        candidates[#candidates+1]={a=a,x=x,y=y,hp=hp/cap,loss=math.max(0,cap-hp),d=d}
    end
    add(hero)
    if not fight.brawl then
        for _,a in ipairs(fight.heroes()) do if a~=hero then add(a) end end
    end
    local best,rank,covered
    for _,a in ipairs(candidates) do
        if a.d<=rng and not NPC.HasModifier(a.a,"modifier_axe_battle_hunger_dc") then
            local near=hb.enemies_in(ctx.units,a.x,a.y,590)
            local frontline=near>0 and (NPC.IsAttacking(a.a) or (a.a==hero and
                (near>=2 or NPC.HasModifier(hero,rage_mod) or NPC.HasModifier(hero,drum_mod))))
            local function gain(b,fraction)
                local missing=1-b.hp
                if b.loss<=0 then return 0 end
                -- Estimate useful regeneration, cap overheal, and weight the
                -- lower HP fraction first when several allies share a hit.
                return math.min(b.loss/base,fraction)*0.19+missing*fraction
            end
            local score=gain(a,1)+math.min(3,near)*0.043
            if a.hp<0.33 then score=score+4 end
            if a.a==hero and a.hp<0.75 and (ctx.kiting or ctx.trapped or ctx.exit_rush)
                and near>=2 then score=score+0.54 end
            local shared,n=0,0
            if stew then
                for _,b in ipairs(candidates) do
                    if a~=b and b.loss>0 and dist(a.x,a.y,b.x,b.y)<=radius then
                        shared=shared+gain(b,share)+(b.hp<0.33 and 1 or 0)
                        n=n+1
                    end
                end
                score=score+shared+(frontline and 0.1 or 0)
            end
            if (a.hp<0.65 or (stew and shared>=0.26 and (near>0 or a.loss>0 or shared>=1))
                or (a.a==hero and near>0 and (a.hp<0.88 or (a.hp<0.96 and near>=3))))
                and (not rank or score>rank) then best,rank,covered=a.a,score,n end
        end
    end
    return best,covered
end

local function reserve_mana(hero,allow_fn,ctx)
    local reserve=0
    local function soon(name,fallback)
        local ab=hb.find_ab(hero,{name},allow_fn)
        if not ab or Ability.GetLevel(ab)<=0 or Ability.IsHidden(ab) or (Ability.GetCooldown(ab) or 0)>2 then return 0 end
        local cost=Ability.GetManaCost(ab) or 0
        return cost>0 and cost or fallback
    end
    if not NPC.HasModifier(hero,"modifier_axe_battle_hunger_dc")
        and (ctx.hp<0.85 or fight.has_relic(hero,"bloody_stew")) then
        reserve=soon("axe_battle_hunger_dc",80)
    end
    return reserve+soon("axe_culling_blade_dc",50)
end

-- While evading, only continue a burst already in progress. Never stop,
-- turn, chase or queue a cast to complete a series.
function fight.axe_spin(hero,ctx,allow_fn,continuation)
    local t=GameRules.GetGameTime()
    local r=fight.axe_observe(hero,t)
    if r and (r.frenzy or r.until_t or r.pending) then return false end
    local started=r and r.count>0
    if not started and (continuation or ctx.dodge_pending or ctx.dodge_only or ctx.exit_rush
        or (ctx.kiting and not ctx.trapped)) then return false end
    if not fight.has_relic(hero,"raging_rotor") then return false end
    local e=hb.find_ab(hero,{"axe_counter_helix_dc","axe_counter_helix"},allow_fn)
    if not e or Ability.GetLevel(e)<=0 or Ability.IsHidden(e) or not hb.ready_ok(hero,e,ctx) then return false end
    local flags=hb.ab_beh(e)
    if not has(flags,B_NO_TARGET) or has(flags,128)
        or (Ability.GetCastPoint(e,false) or Ability.GetCastPoint(e,true) or 0)>0.03 then return false end
    local reach=hb.radius(e,275)-18
    local n,major=hb.contact(ctx,reach,0.06)
    if n==0 or (not started and not (major or n>=4 or (ctx.trapped and n>=3))) then return false end
    local mp=NPC.GetMana(hero)
    if not started then
        local src=souvenir(hero,"raging_rotor")
        r={hero=hero,start=t,count=0,goal=value(src,"trigger_casts",5),window=value(src,"trigger_window",2),
            duration=value(src,"frenzy_duration",3),reserve=reserve_mana(hero,allow_fn,ctx)}
        r.cost=Ability.GetManaCost(e) or 0
        if r.cost<=0 then r.cost=value(src,"mana_cost",60) end
    end
    if mp<(r.goal-r.count)*r.cost+r.reserve or t-r.start>=r.window then return false end
    local m=NPC.GetModifier and NPC.GetModifier(hero,"modifier_item_dark_carnival_relic_raging_rotor")
    local stacks=m and Modifier.GetStackCount and Modifier.GetStackCount(m)
    local sent,cp,inst=hb.cast_nt(e,ctx)
    if sent then
        r.pending,r.mana,r.prev_stacks,r.reach=t,mp,stacks,reach
        hb.axe_rotor=r
        ctx.aim_log=string.format(" rotor=%d/%d reserve=%d",r.count+1,r.goal,math.floor(r.reserve))
        return true,cp,inst
    end
    return false
end

-- Culling Blade kills normal creeps outright. Damage and the execute
-- threshold only affect the decision for captains and bosses.
local function leap_ok(ctx,x,y,eta,escape)
	return (not GridNav or not GridNav.IsTraversable or GridNav.IsTraversable(Vector(x,y,Entity.GetAbsOrigin(ctx.hero).z)))
		and fight.safe_dash(ctx,x,y,escape,eta)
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
			local eta=0.1+reach/speed
			if gain>=192 and leap_ok(ctx,x,y,eta,true) then
				local n,risk=0,0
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
		if fight.boss_target(ctx,u) and fight.volley_target(u,true) and dist(hx,hy,u.x,u.y)<=rng+radius+150 then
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
					if d<=rng+radius-35 and leap_ok(ctx,px,py,dt) then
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
	if not x then return end
	local dt=0.1+dist(hx,hy,x,y)/speed
	if not leap_ok(ctx,x,y,dt) then return end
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
	if cull and not ctx.final_boss and ctx.hp>=0.38 and not ctx.kiting and not ctx.dodge_pending and not ctx.dodge_only and hb.ready_ok(hero,cull,ctx) then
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
	local rotor=fight.axe_observe(hero,t)
    if spinning(rotor,t) and not rotor.frenzy and not rotor.until_t then
        local sent,cp,inst=fight.axe_spin(hero,ctx,allow_fn,true)
        if sent then return true,cp,inst end
        -- Leave the swing and movement controllers free between spins. A
        -- nonlethal jump must not spend the combo's remaining cast window.
        if rotor.pending or hb.contact(ctx,rotor.reach or 257,0.10)>0 then return false end
    end
    if ctx.dodge_only then return false end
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

	if call_pack and drum then return hb.axe_call(hero,call,ctx,true) end
    local hunger=hb.find_ab(hero,{"axe_battle_hunger_dc"},allow_fn)
    if hunger and hb.ready_ok(hero,hunger,ctx) then
        local stew=fight.has_relic(hero,"bloody_stew")
        local target,covered=hunger_target(hero,ctx,hunger,stew)
        if target then
            ctx.aim_log=" hunger="..(NPC.GetUnitName(target) or "?")..(stew and " shared="..covered or "")
            return hb.cast_tgt(hunger,target,ctx)
        end
    end

    if fight.has_relic(hero,"raging_rotor") then
        local sent,cp,inst=fight.axe_spin(hero,ctx,allow_fn,false)
        if sent then return true,cp,inst end
    else
        local e=hb.find_ab(hero,{"axe_counter_helix_dc","axe_counter_helix"},allow_fn)
        if e and Ability.GetLevel(e)>0 and not Ability.IsHidden(e) and has(hb.ab_beh(e),B_NO_TARGET)
            and not has(hb.ab_beh(e),B_PASSIVE) and hb.ready_ok(hero,e,ctx)
            and (ctx.mana or 0)>=((ctx.trapped or ctx.hp<0.45) and 0.16 or 0.30) then
            local reach=hb.radius(e,275)-18
    local n,major=hb.contact(ctx,reach,0.06)
            if n>=5 or (major and ctx.mana>=0.35) or (ctx.trapped and n>=3)
                or (ctx.hp<0.5 and n>=4) then return hb.cast_nt(e,ctx) end
        end
    end
    if call_pack then return hb.axe_call(hero,call,ctx,drum) end

    if not cull then return false end
	local stationary=has(flags,B_NO_TARGET) and not has(flags,B_UNIT) and not has(flags,B_POINT)
	if not has(flags,B_POINT) then
		local target=hb.cull_target(units,hx,hy,stationary and radius or rng,radius,stationary)
		if not target or not fight.boss_target(ctx,target) or (not stationary and not leap_ok(ctx,target.x,target.y)) then return false end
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
