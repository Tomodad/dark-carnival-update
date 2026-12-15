return function(scope)
local hb,origin,fight,dist=scope.hb,scope.origin,scope.fight,scope.dist
local has,B_POINT,B_UNIT=scope.has,scope.B_POINT,scope.B_UNIT

local function shooting(hero)
	if hb.has_mod(hero,"modifier_sniper_take_aim_active") or hb.has_mod(hero,"modifier_sniper_take_aim_dc_active") then return true end
	-- A permanent passive range modifier is not an active Take Aim burst.
	for _,name in ipairs({"modifier_sniper_take_aim","modifier_sniper_take_aim_dc"}) do
		if hb.has_mod(hero,name) then
			local mod=NPC.GetModifier and NPC.GetModifier(hero,name)
			if not mod or (Modifier.GetDuration(mod) or -1)>0 then return true end
		end
	end
	return false
end

local function pressure(hero,ctx,hx,hy)
	local who,closest=nil,math.huge
	for _,u in ipairs(ctx.units) do
		if not u.caster_boss and not u.ranged and fight.volley_target(u) then
			local d=dist(hx,hy,u.x,u.y)
			local closing=dist(hx,hy,u.x+(u.vx or 0)*0.45,u.y+(u.vy or 0)*0.45)
			if d<closest and math.min(d,closing)<365 and d<500
				and (u.on_me or u.closing or closing<d-26 or ctx.trapped or ctx.kiting or d<240)
				and ((u.hp or 0)>scope.attack_damage(hero) or ctx.hp<0.44) then
				who,closest=u,d
			end
		end
	end
	return who,closest
end

local function grenade(hero,ctx,allow,hx,hy,near,d)
	if not near or ctx.no_dash or ctx.spotlight or d<1 then return false end
	local ab=hb.find_ab(hero,{"sniper_concussive_grenade","sniper_concussive_grenade_dc"},allow)
	if not ab or not hb.ready_ok(hero,ab,ctx) then return false end
	local push=scope.special(ab,{"knockback_distance"})
	if push<=0 then push=475 end
	local ux,uy=(near.x-hx)/d,(near.y-hy)/d
	local best,gain
	for _,a in ipairs({0,0.54,-0.54,0.98,-0.98}) do
		local dx,dy=ux*math.cos(a)-uy*math.sin(a),uy*math.cos(a)+ux*math.sin(a)
		local x,y=hx-push*dx,hy-push*dy
		local tx,ty=hx+dx*d*0.5,hy+dy*d*0.5
		if dist(tx,ty,near.x,near.y)<=hb.radius(ab,375)-12 and fight.safe_dash(ctx,x,y,true)
			and not (GridNav and GridNav.IsTraversable and not GridNav.IsTraversable(Vector(x,y,Entity.GetAbsOrigin(hero).z))) then
			local n=hb.future_hits(ctx.units,x,y,310,0.48)
			local score=hb.future_hits(ctx.units,tx,ty,360,0.15)-n*4-math.abs(a)
			if n==0 and (not gain or gain<score) then best,gain={tx,ty},score end
		end
	end
	if best then
		ctx.aim_log="escape clearance="..math.floor(push)
		return hb.cast_pos(ab,best[1],best[2],ctx)
	end
	return false
end

local function finish_damage(hero,u,raw)
	-- Assassinate in the carnival includes a normal attack. Use the minimum
	-- roll after armour and never assume a proc or a crit.
	local armor=NPC.GetPhysicalArmorValue and NPC.GetPhysicalArmorValue(u.npc,false)
	local factor=type(armor)=="number" and 1-0.06*armor/(1+0.06*math.abs(armor)) or 0.65
	return hb.magic_hit(hero,u,raw)+math.floor(math.max(0,scope.attack_damage(hero))*factor)
end

local function shot(hero,ctx,allow,hx,hy,range,burst)
	local ab=hb.find_ab(hero,{"sniper_assassinate_dc","sniper_assassinate"},allow)
	if not ab or not hb.ready_ok(hero,ab,ctx) or ctx.exit_rush or ctx.spotlight then return end
	local cp=Ability.GetCastPoint(ab,false) or 2
	if fight.has_scepter(hero) then
		local fast=scope.special(ab,{"scepter_cast_point"})
		cp=math.min(cp,fast>0 and fast or 0.5)
	end
	if not hb.can_channel(ctx,cp>0.72 and 430 or 335) then return end
	if ctx.wave_left and ctx.wave_left<=cp+0.35 then return end
	local training=fight.has_relic(hero,"training_scope")
	local max_d=hb.ab_range(hero,ab,3000)
	local raw=scope.special(ab,{"damage"})
	if raw<=0 then raw=200+100*Ability.GetLevel(ab) end
	local speed=scope.special(ab,{"projectile_speed"})
	if speed<=0 then speed=2500 end
	local pick,best,urgent,detail
	for _,u in ipairs(ctx.units) do
		local captain=(u.name or ""):find("captain",1,true)~=nil
		local elite=fight.elite(u)
		local d=dist(hx,hy,u.x,u.y)
		if (training or elite) and d<=max_d and fight.volley_target(u) then
			local eta=cp+d/speed
			local lead=math.min(1.50,eta)
			local x,y=u.x+(u.vx or 0)*lead,u.y+(u.vy or 0)*lead
			local lethal=(u.hp or math.huge)<=finish_damage(hero,u,raw)
			local stack=training and captain and lethal
			local score=(elite and 5 or 0)+(lethal and 2 or 0)+(stack and 16 or 0)
			local pierce=0
			if training then
				local dx,dy=x-hx,y-hy
				local len=math.max(1,math.sqrt(dx*dx+dy*dy))
				for _,v in ipairs(ctx.units) do
					if v~=u and fight.volley_target(v) then
						local rx,ry=v.x+(v.vx or 0)*lead-x,v.y+(v.vy or 0)*lead-y
						local ahead=(rx*dx+ry*dy)/len
						if ahead>0 and ahead<=400 and math.abs(rx*dy-ry*dx)<=ahead*len then
							pierce=pierce+1
							score=score+(fight.elite(v) and 3.2 or 1)
						end
					end
				end
			end
			local in_range=d<=range-8
			local attack=math.max(1,scope.attack_damage(hero))
			local spa=math.max(0.17,NPC.GetSecondsPerAttack(hero) or 1)
			local cheaper=in_range and (u.hp or math.huge)<=attack*0.68
			local dps=in_range and not lethal and not ctx.kiting and cp>0.6
				and cp/spa*attack*0.70>=finish_damage(hero,u,raw)
			score=score+1/math.max(1,u.hp or 1)
			if (elite or pierce>=2) and (stack or not (burst and in_range or cheaper or (dps and pierce<2)))
				and (not best or score>best) then
				pick,best,urgent=u,score,stack or (lethal and elite) or (elite and cp<=0.55 and not burst)
				detail=string.format("assassinate hp=%.0f lethal=%d pierce=%d cp=%.2f",u.hp or 0,lethal and 1 or 0,pierce,cp)
			end
		end
	end
	if pick then
		return function()
			if not fight.volley_target(pick) then return false end
			ctx.aim_log=detail
			local flags=hb.ab_beh(ab)
			if has(flags,B_POINT) and not has(flags,B_UNIT) then
				local lead=math.min(1.2,cp)
				local x,y=pick.x+(pick.vx or 0)*lead,pick.y+(pick.vy or 0)*lead
				if dist(hx,hy,x,y)<=max_d then return hb.cast_pos(ab,x,y,ctx) end
				return false
			end
			return hb.cast_tgt(ab,pick.npc,ctx)
		end,urgent
	end
end

local function take_aim(hero,ctx,allow,hx,hy,range)
	local ab=hb.find_ab(hero,{"sniper_take_aim_dc","sniper_take_aim"},allow)
	if not ab or not hb.ready_ok(hero,ab,ctx) or ctx.kiting or ctx.trapped or ctx.exit_rush
		or ctx.spotlight or (ctx.danger_fn and (ctx.danger_fn(hx,hy) or 0)>0.25) then return false end
	local st=Enum.ModifierState.MODIFIER_STATE_DISARMED
	if st and NPC.HasState(hero,st) then return false end
	local extra=scope.special(ab,{"active_attack_range_bonus"})
	local reach=math.max(1,range+extra-8)
	local drum=fight.has_relic(hero,"drum_magazine")
	local low=drum and 310 or 390
	local n,sustain=0,false
	for _,u in ipairs(ctx.units) do
		if fight.volley_target(u,true) then
			local d=dist(hx,hy,u.x,u.y)
			local future=dist(hx,hy,u.x+(u.vx or 0)*0.78,u.y+(u.vy or 0)*0.78)
			if not u.ranged and not u.caster_boss and math.min(d,future)<low then return false end
			if d<=reach and future<=reach and d>=low then
				n=n+1
				sustain=sustain or fight.elite(u) or (u.hp or 0)>=scope.attack_damage(hero)*2
			end
		end
	end
	if n>=2 or sustain then
		ctx.aim_log=string.format("aim targets=%d reach=%.0f drum=%d",n,reach,drum and 1 or 0)
		return hb.cast_nt(ab,ctx)
	end
	return false
end

function hb.sniper(hero,ctx,allow)
	if ctx.dodge_pending or ctx.dodge_only or #ctx.units==0 then return false end
	local hx,hy=origin(hero)
	local range=(NPC.GetAttackRange(hero) or 550)+(NPC.GetAttackRangeBonus(hero) or 0)
	local near,d=pressure(hero,ctx,hx,hy)
	local ok,cp,inst=grenade(hero,ctx,allow,hx,hy,near,d)
	if ok then return ok,cp,inst end
	local burst=shooting(hero) and hb.future_hits(ctx.units,hx,hy,range,0.2)>0
	local ass,urgent=shot(hero,ctx,allow,hx,hy,range,burst)
	if urgent then return ass() end
	local hs=hb.find_ab(hero,{"sniper_headshot_dc","sniper_headshot"},allow)
	if (near or not burst) and hs and hb.ready_ok(hero,hs,ctx) and (has(hb.ab_beh(hs),B_POINT) or fight.has_relic(hero,"sawed_off_barrel")) then
		local rng=math.min(hb.ab_range(hero,hs,600),600)
		local x,y,hits=hb.blast_cone(ctx,hx,hy,ctx.units,rng,225,450,3000,225,Ability.GetCastPoint(hs,false) or 0.30)
		if x then
			ctx.aim_log="cone hits="..hits
			return hb.cast_pos(hs,x,y,ctx)
		end
	end
	local sh=hb.find_ab(hero,{"sniper_shrapnel"},allow)
	if sh and hb.ready_ok(hero,sh,ctx) and not ctx.exit_rush and not burst then
		local rng=hb.ab_range(hero,sh,1800)
		local flak=fight.has_relic(hero,"flak_bombs")
		local delay=scope.special(sh,{"damage_delay"})+(Ability.GetCastPoint(sh,false) or 0)
		local duration=scope.special(sh,{"duration"})
		local radius=hb.radius(sh,400)
		local x,y=hb.new_zone("shrap",ctx,radius,rng,math.max(0.8,delay),math.max(340,radius*0.95),2,2.2,flak)
		if x then
			ctx.aim_log=flak and "shrapnel chain" or "shrapnel zone"
			return hb.place("shrap",sh,x,y,ctx,duration>0 and duration or 4.5)
		end
	end
	if not near and not burst then
		ok,cp,inst=take_aim(hero,ctx,allow,hx,hy,range)
		if ok then return ok,cp,inst end
	end
	if ass then return ass() end
	return false
end

hb.DISPATCH.sniper=hb.sniper
end
