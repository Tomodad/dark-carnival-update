return function(scope)
local hb, origin, fight, dist = scope.hb, scope.origin, scope.fight, scope.dist
local has, B_POINT, B_UNIT, fighting_range = scope.has, scope.B_POINT, scope.B_UNIT, scope.fighting_range

function hb.sniper(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	-- 1) Concussive Grenade (Shard knockback peel when melee approaches!)
	local cg = hb.find_ab(hero, {"sniper_concussive_grenade"}, allow_fn)
	if cg and hb.ready_ok(hero, cg, ctx) then
		local near = fight.nearest(hx, hy, units)
		if near and dist(hx, hy, near.x, near.y) <= 380 then
			return hb.cast_pos(cg, (hx + near.x) * 0.5, (hy + near.y) * 0.5, ctx)
		end
	end

	-- Give Training Scope first pick after emergency peel. Do not let a creep
	-- selected for right clicks hide a captain or a wounded target in range.
	local ass = hb.find_ab(hero, {"sniper_assassinate_dc", "sniper_assassinate"}, allow_fn)
	if ass and hb.ready_ok(hero, ass, ctx) and not ctx.dodge_pending then
		local training=fight.has_relic(hero,"training_scope")
		if hb.can_channel(ctx,400) then
			local range=hb.ab_range(hero,ass,3000)
			local raw=scope.special(ass,{"damage"})
			if raw<=0 then raw=200+100*Ability.GetLevel(ass) end
			local pick,best
			for _,u in ipairs(units) do
				local captain=(u.name or ""):find("captain",1,true)~=nil
				local d=dist(hx,hy,u.x,u.y)
				if (training or fight.elite(u)) and u.visible~=false and not (u.decoy or u.immune or u.attack_only)
					and (u.hp or 0)>0 and d<=range and u.npc and Entity.IsAlive(u.npc) then
					local lethal=(u.hp or math.huge)<=hb.magic_hit(hero,u,raw)
					local score=(fight.elite(u) and 5 or 0)+(lethal and 2 or 0)
					local pierce=0
					if training then
						if captain then score=score+(lethal and 16 or 2) end
						local lead=math.min(1.25,(Ability.GetCastPoint(ass,false) or 0)+d/2500)
						local x,y=u.x+u.vx*lead,u.y+u.vy*lead
						local dx,dy=x-hx,y-hy
						local len=math.max(1,math.sqrt(dx*dx+dy*dy))
						for _,v in ipairs(units) do
							if v~=u and v.visible~=false and not (v.decoy or v.immune or v.attack_only) and (v.hp or 0)>0 then
								local rx,ry=v.x+v.vx*lead-x,v.y+v.vy*lead-y
								local ahead=(rx*dx+ry*dy)/len
								if ahead>0 and ahead<=400 and math.abs(rx*dy-ry*dx)<=ahead*len then
									pierce=pierce+1
									score=score+(fight.elite(v) and 3.2 or 1)
								end
							end
						end
					end
					score=score+1/math.max(1,u.hp)
					if (fight.elite(u) or pierce>=2) and (not best or score>best) then best,pick=score,u end
				end
			end
			if pick then
				local flags = hb.ab_beh(ass)
				if has(flags, B_POINT) and not has(flags, B_UNIT) then
					local lead = math.min(1.2, Ability.GetCastPoint(ass,false) or 0)
					local x,y = pick.x+pick.vx*lead, pick.y+pick.vy*lead
					if dist(hx,hy,x,y) <= range then return hb.cast_pos(ass,x,y,ctx) end
					return false
				end
				return hb.cast_tgt(ass, pick.npc, ctx)
			end
		end
	end

	-- 2) Active Headshot (Sawed-Off Barrel souvenir: guaranteed Headshot cone blast!)
	local hs = hb.find_ab(hero, {"sniper_headshot_dc","sniper_headshot"}, allow_fn)
	if hs and hb.ready_ok(hero,hs,ctx) and (has(hb.ab_beh(hs),B_POINT) or fight.has_relic(hero,"sawed_off_barrel")) then
		local rng=math.min(hb.ab_range(hero,hs,600),600)
		local x,y=hb.blast_cone(ctx,hx,hy,units,rng,225,450,3000,225,Ability.GetCastPoint(hs,false) or 0.30)
		if x then
			return hb.cast_pos(hs, x, y, ctx)
		end
	end

	-- 3) Shrapnel (never double-stack the same circle within 4s; Flak Bombs explode dying creeps!)
	local sh = hb.find_ab(hero, {"sniper_shrapnel"}, allow_fn)
	if sh and hb.ready_ok(hero, sh, ctx) then
		local rng = hb.ab_range(hero, sh, 1600)
		local flak=fight.has_relic(hero,"flak_bombs")
		local delay=scope.special(sh,{"damage_delay"})+(Ability.GetCastPoint(sh,false) or 0)
		local duration=scope.special(sh,{"duration"})
		local radius=hb.radius(sh,450)
		local x,y=hb.new_zone("shrap",ctx,radius,rng,math.max(0.8,delay),340,2,2.2,flak)
		if x then return hb.place("shrap",sh,x,y,ctx,duration>0 and duration or 4.5) end
	end

	-- 4) Safe Take Aim (slows Sniper; Drum Magazine stacks +50 AS/attack so allow at >= 300u if no melee is adjacent!)
	local ta = hb.find_ab(hero, {"sniper_take_aim_dc", "sniper_take_aim"}, allow_fn)
	if ta and hb.ready_ok(hero, ta, ctx) and not ctx.kiting then
		local has_drum = fight.has_relic(hero,"drum_magazine")
		local near = fight.nearest(hx, hy, units)
		if near then
			local nd = dist(hx, hy, near.x, near.y)
			local close_melee = 0
			for i = 1, #units do
				local u = units[i]
				if not u.ranged and not u.caster_boss and dist(hx, hy, u.x, u.y) < 310 then
					close_melee = close_melee + 1
				end
			end
			local min_safe = (has_drum and close_melee == 0) and 290 or 420
			local sustained=not has_drum or fight.elite(near) or (near.hp or 0)>=scope.attack_damage(hero)*2
				or hb.future_hits(units,hx,hy,fighting_range(ctx)+150,0.60)>=2
			if sustained and not ctx.dodge_pending and nd>=min_safe and nd<=fighting_range(ctx)+340 then
				return hb.cast_nt(ta, ctx)
			end
		end
	end

	return false
end

hb.DISPATCH.sniper = hb.sniper
end
