return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local attack_damage = scope.attack_damage
local function relevant(u)
	return not (u.attack_only or u.immune or u.decoy) and u.visible~=false and (u.hp or 1)>0
end

-- Dragon Slave narrows along its flight. With Dancing Dragon, favour lines
-- that also intersect the discrete half-radius strikes every 250 units.
local function fire_line(hero,ab,ctx,hx,hy,rng,dancing)
	local speed=scope.special(ab,{"dragon_slave_speed"})
	if speed<100 then speed=1200 end
	local cp=Ability.GetCastPoint(ab,false) or 0.35
	local far=scope.special(ab,{"dragon_slave_width_end"})
	if far<30 then far=200 end
	local near=scope.special(ab,{"dragon_slave_width_initial"})
	if near<30 then near=275 end
	local samples={}
	for _,u in ipairs(ctx.units) do
		if relevant(u) then
			local d=scope.dist(hx,hy,u.x,u.y)
			if d<=rng+near then
				local dt=math.min(1.35,cp+d/speed)
				local x,y=u.x-hx+(u.vx or 0)*dt,u.y-hy+(u.vy or 0)*dt
				local len=math.sqrt(x*x+y*y)
				if len>1 and len<=rng+far then
					samples[#samples+1]={x=x,y=y,len=len,w=(u.weight or 1)+(u==ctx.focus and 0.4 or 0),u=u}
				end
				if #samples>=22 then break end
			end
		end
	end
	local bx,by,top,n,burn,primary=nil,nil,-100,0,0,nil
	for _,s in ipairs(samples) do
		local dx,dy=s.x/s.len,s.y/s.len
		local hits,pillars,score=0,0,0
		for _,v in ipairs(samples) do
			local f=v.x*dx+v.y*dy
			local r=math.abs(v.x*dy-v.y*dx)
			if f>=0 and f<=rng and r<=near+(far-near)*f/rng then
				hits,score=hits+1,score+v.w
				local node=math.max(1,math.floor(f/250+0.5))*250
				if dancing and node<=rng and (node-f)^2+r*r<=125^2 then
					pillars,score=pillars+1,score+v.w*0.68
				end
			end
		end
		if hits>0 and score>top then
			bx,by,top,n,burn,primary=hx+dx*rng,hy+dy*rng,score,hits,pillars,s.u
		end
	end
	return bx,by,top,n,burn,primary
end

local function laguna_target(ctx,hx,hy,rng,damage,split,eta)
	local now=GameRules.GetGameTime()
	local best,top=nil,-math.huge
	for _,u in ipairs(ctx.units) do
		if relevant(u) then
			local dx,dy=u.x-hx,u.y-hy
			local len=math.sqrt(dx*dx+dy*dy)
			if len<=rng and len>1 then
				local hp=u.hp or 0
				local important=fight.elite(u)
				local score=(u.weight or 1)+(important and 4 or 0)+(ctx.focus==u and 0.6 or 0)
				local useful=hp>=damage*3 or (important and hp>damage*0.45)
				if split then
					local extra=0
					for _,v in ipairs(ctx.units) do
						if v~=u and relevant(v) then
							local x,y=v.x-hx+(v.vx or 0)*0.45,v.y-hy+(v.vy or 0)*0.45
							local d2=x*x+y*y
							if d2<=rng*rng and (dx*x+dy*y)>0.84*len*math.sqrt(d2) then
								extra=extra+1
								score=score+math.min(2,v.weight or 1)*(fight.elite(v) and 1.5 or 0.65)
							end
						end
					end
					useful=useful or (extra>=2 and hp>damage)
				end
				if useful and score>top and fight.boss_target(ctx,u) and fight.volley_target(u) and not Entity.IsDormant(u.npc)
					and fight.expected_health(u,Entity.GetHealth(u.npc),now,eta)>0 then best,top=u,score end
			end
		end
	end
	return best
end

function hb.lina(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- Take a likely lethal hit on an elite before starting a slower sequence.
	-- Do not infer kill damage from a percentage of maximum health.
	local damage=math.max(1,attack_damage(hero))
	local reach=(NPC.GetAttackRange(hero) or 600)+(NPC.GetAttackRangeBonus(hero) or 0)
	local lag=hb.find_ab(hero,{"lina_laguna_blade_dc","lina_laguna_blade"},allow_fn)
	local ready_lag=lag and not ctx.dodge_pending and not ctx.dodge_only and hb.ready_ok(hero,lag,ctx)
	local eta
	if ready_lag then
		local delay=scope.special(lag,{"damage_delay"})
		eta=(Ability.GetCastPoint(lag,false) or 0.3)+(delay>0 and delay or 0.25)
	end
	if ready_lag and not ctx.kiting and not ctx.exit_rush then
		local raw=scope.special(lag,{"damage"})
		if raw>0 then
			local range=hb.ab_range(hero,lag,750)
			local pick,weight
			for _,u in ipairs(units) do
				local d=scope.dist(hx,hy,u.x,u.y)
				if u.hp and d<=range and fight.boss_target(ctx,u) and (d>reach or u.hp>damage) and fight.elite(u) and fight.volley_target(u) then
					local score=(u.weight or 1)+(u==ctx.focus and 0.6 or 0)
					if (not pick or score>weight) and hb.magic_finish(hero,u,raw,eta) then
						pick,weight=u,score
					end
				end
			end
			if pick then return hb.cast_tgt(lag,pick.npc,ctx) end
		end
	end

	-- 1) Flame Cloak (Scepter spell amp + flying + magic resist)
	local fc = hb.find_ab(hero, {"lina_flame_cloak"}, allow_fn)
	if fc and hb.ready_ok(hero, fc, ctx) and (ctx.big or #units >= 3 or ctx.hp < 0.65) then
		return hb.cast_nt(fc, ctx)
	end

	-- 2) Light Strike Array (Brightest Core launches fireballs toward nearest enemies!)
	local lsa=hb.find_ab(hero,{"lina_light_strike_array_dc","lina_light_strike_array"},allow_fn)
	local scorch=fight.has_relic(hero,"smoldering_soul")
	if lsa and hb.ready_ok(hero,lsa,ctx) then
		local rng=hb.ab_range(hero,lsa,700)
		local radius=scope.special(lsa,{"light_strike_array_aoe"})
		if radius<50 then radius=hb.radius(lsa,250) end
		local delay=scope.special(lsa,{"light_strike_array_delay_time"})
		local eta=(Ability.GetCastPoint(lsa,false) or 0.45)+(delay>0 and delay or 0.5)
		local balls=fight.has_relic(hero,"brightest_core")
		local x,y,sc,hits=fight.best_circle(hx,hy,units,radius,rng,eta,ctx.focus,balls)
		if x and hb.future_hits(units,x,y,radius,eta)>0 then
			local f=ctx.focus
			local durable=f and relevant(f) and ((f.hp or 0)>damage*2 or fight.elite(f))
			local proc=balls and durable and (f.x-x)^2+(f.y-y)^2<=(radius+110)^2
			if hits>=2 or sc>=2.0 or proc or ctx.kiting or ctx.trapped then
				ctx.aim_log=string.format(" LSA eta=%.2f hits=%d%s",eta,hits,balls and " orbs" or "")
				return hb.cast_pos(lsa,x,y,ctx)
			end
		end
	end

	local ds=hb.find_ab(hero,{"lina_dragon_slave_dc","lina_dragon_slave"},allow_fn)
	if ds and hb.ready_ok(hero,ds,ctx) then
		local dance=fight.has_relic(hero,"dancing_dragon")
		local alt=dance and Ability.GetAutoCastState and Ability.GetAutoCastState(ds)
		local rng=hb.ab_range(hero,ds,1075)
		if dance then rng=math.max(rng,1175) end
		local x,y,score,hits,pillars,first=fire_line(hero,ds,ctx,hx,hy,rng,dance)
		if x and first and not alt then
			local single=hits==1 and not fight.elite(first)
			local easy=single and (first.hp or 0)<=damage*(scorch and 2 or 1)
				and scope.dist(hx,hy,first.x,first.y)<=reach
			if not easy and (hits>=2 or score>=1.8 or (not single and pillars>0) or ctx.mana>=0.30) then
				ctx.aim_log=string.format(" Dragon hits=%d pillars=%d",hits,pillars)
				return hb.cast_pos(ds,x,y,ctx)
			end
		end
	end

	if ready_lag then
		local split=fight.has_relic(hero,"splintered_bolt")
		if precious_ok(ctx) or split then
			local u=laguna_target(ctx,hx,hy,hb.ab_range(hero,lag,750),damage,split,eta)
			if fight.volley_target(u) and not (#units==1 and u.hp and u.hp<=damage and scope.dist(hx,hy,u.x,u.y)<=reach) then
				return hb.cast_tgt(lag,u.npc,ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.lina = hb.lina
end
