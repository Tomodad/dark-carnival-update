return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local has, B_UNIT, B_POINT, MUTED = scope.has, scope.B_UNIT, scope.B_POINT, scope.MUTED
local ready, mark = scope.ready, scope.mark

function hb.gyro_calldown_dir(hx, hy, sx, sy, units, focus)
	-- 1) Pick best line direction across 12 compass rays + direct target-to-target rays from (sx, sy)
	local best_dx, best_dy, best_sc = nil, nil, -1
	local function eval_dir(ux, uy)
		local sc = 0
		for i = 1, #units do
			local u = units[i]
			-- Predict enemy position 1.4s ahead (average Call Down strike delay)
			local px = u.x + (u.vx or 0) * 1.4
			local py = u.y + (u.vy or 0) * 1.4
			local rx, ry = px - sx, py - sy
			local along = rx * ux + ry * uy
			if along >= -180 and along <= 1050 then
				local side = math.abs(rx * uy - ry * ux)
				if side <= 340 then
					local w = (u.weight or 1) * (u.big and 2.2 or 1.0)
					if focus and u.npc == focus.npc then w = w * 1.4 end
					-- Slight preference for hits in the 120..850u follow-up strike band
					if along >= 100 and along <= 850 then w = w * 1.2 end
					sc = sc + w
				end
			end
		end
		if sc > best_sc then
			best_sc, best_dx, best_dy = sc, ux, uy
		end
	end
	-- Candidate A: focus/boss velocity direction (tracks moving bosses cleanly!)
	if focus then
		local vx, vy = focus.vx or 0, focus.vy or 0
		local sp = math.sqrt(vx * vx + vy * vy)
		if sp >= 40 then
			eval_dir(vx / sp, vy / sp)
		end
	end
	-- Candidate B: ray from (sx, sy) toward each other enemy within 1050u
	for i = 1, #units do
		local u = units[i]
		local rx, ry = u.x - sx, u.y - sy
		local rl = math.sqrt(rx * rx + ry * ry)
		if rl >= 90 and rl <= 1150 then
			eval_dir(rx / rl, ry / rl)
		end
	end
	-- Candidate C: 8 compass directions around (sx, sy)
	for k = 0, 7 do
		local ang = k * 0.785398
		eval_dir(math.cos(ang), math.sin(ang))
	end
	if not best_dx then
		local dx, dy = sx - hx, sy - hy
		local dl = math.max(1, math.sqrt(dx * dx + dy * dy))
		best_dx, best_dy = dx / dl, dy / dl
	end
	return sx + best_dx * 650, sy + best_dy * 650
end

-- A no-target order is not a confirmed buff. Bridge one acknowledgement gap,
-- then rely on the actual modifier/cooldown so interrupted casts can retry.
local last_flak,flak_time
local function flak_ready(hero,ctx,allow,hx,hy)
	local ab=hb.find_ab(hero,{"gyrocopter_flak_cannon","gyrocopter_flak_cannon_dc"},allow)
	if not ab or not hb.ready_ok(hero,ab,ctx) or hb.has_mod(hero,"modifier_gyrocopter_flak_cannon")
		or hb.has_mod(hero,"modifier_gyrocopter_flak_cannon_dc") then return end
	local state=Enum.ModifierState.MODIFIER_STATE_DISARMED
	if state and NPC.HasState(hero,state) then return end
	local t=GameRules.GetGameTime()
	if last_flak==ab and t>=flak_time and t-flak_time<1 then return end
	local reach=(NPC.GetAttackRange(hero) or 365)+(NPC.GetAttackRangeBonus(hero) or 0)
	local radius=hb.radius(ab,1100)
	local n,in_range,front=0,false,false
	for _,u in ipairs(ctx.units) do
		local dx,dy=u.x-hx,u.y-hy
		local d2=dx*dx+dy*dy
		if d2<=radius*radius then
			n=n+1
			local r=reach+math.min(u.hull or 0,32)
			if d2<=r*r and (dx+(u.vx or 0)*0.20)^2+(dy+(u.vy or 0)*0.20)^2<=(r+24)^2 then
				in_range=true
				if fight.elite(u) and (u.hp or 0)>scope.attack_damage(hero) then front=true end
			end
		end
	end
	-- Napalm belongs to the first Flak volleys. Never burn a charge on a
	-- distant wave or while disarmed. An elite on its own can take the trail.
	if in_range and (n>=2 or (front and fight.has_relic(hero,"napalm_array"))) then return ab end
end
local function prime_flak(ab,ctx)
	local fired,cp,instant=hb.cast_nt(ab,ctx)
	if fired then last_flak,flak_time=ab,GameRules.GetGameTime() end
	return fired,cp,instant
end

local function barrage(hero,ctx,allow,hx,hy,boxed)
	local ab=hb.find_ab(hero,{"gyrocopter_rocket_barrage_dc","gyrocopter_rocket_barrage"},allow)
	if not ab or not hb.ready_ok(hero,ab,ctx) or hb.has_mod(hero,"modifier_gyrocopter_rocket_barrage")
		or hb.has_mod(hero,"modifier_gyrocopter_rocket_barrage_dc") then return false end
	local flags=hb.ab_beh(ab)
	local area=hb.radius(ab,400)
	local units=ctx.units
	if not (has(flags,B_POINT) or has(flags,B_UNIT) or fight.has_relic(hero,"rocket_rig")) then
		local n=hb.future_hits(units,hx,hy,area,0.3)
		if n<(boxed and 2 or 1) then return false end
		if n==1 and not (ctx.kiting or ctx.trapped) then
			local worthwhile=false
			for _,u in ipairs(units) do
				local x,y=u.x-hx+(u.vx or 0)*0.30,u.y-hy+(u.vy or 0)*0.30
				if x*x+y*y<=area*area and not u.immune and (fight.elite(u) or (u.hp or math.huge)>scope.attack_damage(hero)) then
					worthwhile=true; break
				end
			end
			if not worthwhile then return false end
		end
		return hb.cast_nt(ab,ctx)
	end
	-- Rocket Rig follows a frontline ally or stays at a ground position.
	-- Score both at the same two horizons. Never walk into range to cast it.
	local rng=hb.ab_range(hero,ab,650)
	local best,who,tx,ty=0
	local function consider(x,y,ally)
		if (x-hx)^2+(y-hy)^2>rng*rng+1 then return end
		local n,v=hb.future_hits(units,x,y,area,0.18)
		local m,w=hb.future_hits(units,x,y,area,0.92)
		if math.max(n,m)<2 and (boxed or math.max(v,w)<2) then return end
		local score=v+w*1.1+(ally and 0.1 or 0)
		if score>best then best,who,tx,ty=score,ally,x,y end
	end
	if has(flags,B_UNIT) then
		consider(hx,hy,hero)
		if not boxed then
			local ally=hb.best_ally(hero,rng,"frontline",units)
			if ally then
				local ax,ay=origin(ally)
				consider(ax,ay,ally)
			end
		end
	end
	if has(flags,B_POINT) then
		if boxed then consider(hx,hy) else
			local x,y=fight.best_circle(hx,hy,units,area,rng,0.55,ctx.focus)
			if x then consider(x,y) end
		end
	end
	if who then return hb.cast_tgt(ab,who,ctx) end
	if tx then return hb.cast_pos(ab,tx,ty,ctx) end
	return false
end

local missile_target,missile_until,missile_sent
local function missile(hero,ctx,allow,hx,hy)
	local ab=hb.find_ab(hero,{"gyrocopter_homing_missile_dc","gyrocopter_homing_missile"},allow)
	if not ab or not hb.ready_ok(hero,ab,ctx) then return false end
	local t=GameRules.GetGameTime()
	local rng=hb.ab_range(hero,ab,1050)
	local radio=fight.has_relic(hero,"aviators_radio")
	local damage=scope.attack_damage(hero)
	local speed,delay=scope.special(ab,{"speed"}),scope.special(ab,{"pre_flight_time"})
	if speed<=0 then speed=500 end
	if delay<=0 then delay=0.5 end
	local pick,score,flight=nil,-math.huge
	for _,u in ipairs(ctx.units) do
		local d=scope.dist(hx,hy,u.x,u.y)
		local waiting=u.npc==missile_target and t>=missile_sent and t<missile_until
		local major=fight.elite(u)
		if d<=rng and not (waiting or u.immune or u.attack_only or u.decoy) and (u.hp or 1)>0
			and (major or (u.hp or math.huge)>damage*1.15 or (ctx.kiting and d<400)) then
			local eta=delay+d/speed
			local lead=math.min(eta,1.15)
			local x,y=u.x+(u.vx or 0)*lead,u.y+(u.vy or 0)*lead
			local n=radio and hb.future_hits(ctx.units,x,y,400,lead) or 1
			local s=(u.weight or 1)+(major and 4 or 0)+(ctx.focus==u and 0.45 or 0)
				+math.min(5,n-1)*1.5+math.min(2,(u.hp or 0)/math.max(1,damage)*0.18)-eta*0.25
			if s>score and (major or ctx.kiting or (ctx.mana>=0.25 and (#ctx.units>=2 or (u.hp or 0)>damage*3))) then
				pick,score,flight=u,s,eta
			end
		end
	end
	if not pick then return false end
	local ok,cp,instant=hb.cast_tgt(ab,pick.npc,ctx)
	if ok then
		local stun=scope.special(ab,{"stun_duration"})
		missile_target,missile_sent,missile_until=pick.npc,t,t+math.min(3.2,flight+math.max(0.35,stun-0.65))
	end
	return ok,cp,instant
end

-- Fire while the way out is blocked. Reserve Flak for an actual swing.
function fight.gyro_breakout(hero,units,tag,allow,can_hit)
	if NPC.HasState(hero,scope.SILENCED) then return end
	local ctx=fight.engagement(hero,units,nil,tag)
	ctx.trapped,ctx.kiting,ctx.max_cast_point=true,true,0.12
	if ctx.dodge_pending then return end
	local hx,hy=origin(hero)
	if barrage(hero,ctx,allow,hx,hy,true) then return ctx.cast_name end
	local flak=can_hit and flak_ready(hero,ctx,allow,hx,hy)
	if flak and prime_flak(flak,ctx) then return ctx.cast_name end
end

function hb.gyro(hero,ctx,allow)
	if ctx.dodge_pending or ctx.dodge_only or #ctx.units==0 then return false end
	local hx,hy=origin(hero)
	local flak=flak_ready(hero,ctx,allow,hx,hy)
	if flak then
		if ctx.tag~="dc_selfplay" and ctx.hp<0.72 and not NPC.HasState(hero,MUTED) then
			local sat=NPC.GetItem(hero,"item_satanic",true)
			if sat and ready(hero,sat) and not hb.has_mod(hero,"modifier_item_satanic_unholy")
				and Ability.CastNoTarget(sat,false,ctx.push==true,true,ctx.tag)~=false then mark(sat) end
		end
		return prime_flak(flak,ctx)
	end
	local fired,cp,instant=missile(hero,ctx,allow,hx,hy)
	if fired then return fired,cp,instant end
	fired,cp,instant=barrage(hero,ctx,allow,hx,hy,false)
	if fired then return fired,cp,instant end
	local cd=hb.find_ab(hero,{"gyrocopter_call_down_dc","gyrocopter_call_down"},allow)
	if not cd or not hb.ready_ok(hero,cd,ctx) or (ctx.wave_left and ctx.wave_left<=1.5) then return false end
	local wing=fight.has_relic(hero,"wingmans_badge")
	local targets,focus={},nil
	local damage=scope.attack_damage(hero)
	for _,u in ipairs(ctx.units) do
		if not u.immune and not u.attack_only and not u.prio_destroy and (u.hp or math.huge)>damage*0.95 then
			targets[#targets+1]=u
			if u==ctx.focus then focus=u end
		end
	end
	if #targets==0 or not (wing or precious_ok({units=targets})) then return false end
	local rng,area=hb.ab_range(hero,cd,1000),hb.radius(cd,460)
	local sx,sy,sc,hits=fight.best_circle(hx,hy,targets,area,rng,1.0,focus)
	if sx and (hits>=3 or sc>=3 or (wing and hits>=2)) then
		local ex,ey=hb.gyro_calldown_dir(hx,hy,sx,sy,targets,focus)
		return hb.cast_vec(cd,sx,sy,ex,ey,ctx)
	end
	return false
end

hb.DISPATCH.gyrocopter = hb.gyro
end
