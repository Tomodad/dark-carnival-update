return function(scope)
local fight, hb, origin, dist = scope.fight, scope.hb, scope.origin, scope.dist
local function heavy(u) return u.big or u.hero end

hb.profile("juggernaut",{healing_ward="point",omni_slash="enemy",blade_fury="self"},
function(hero,ctx,skill,pick,_,hx,hy)
	local ward = skill("healing_ward")
	if ward then
		local mate = hb.best_ally(hero,500,"hurt",ctx.units)
		if ctx.hp<0.6 or (mate and Entity.GetHealth(mate)<Entity.GetMaxHealth(mate)*0.45) then
			local near = fight.nearest(hx,hy,ctx.units)
			if near then
				local d=math.max(1,dist(hx,hy,near.x,near.y))
				local r=math.min(180,hb.ab_range(hero,ward,350))
				local x,y=hx+(hx-near.x)*r/d,hy+(hy-near.y)*r/d
				if not ctx.danger_fn or (ctx.danger_fn(x,y) or 0)<=0.25 then return hb.cast_pos(ward,x,y,ctx) end
			end
		end
	end
	local ult=skill("omni_slash")
	local u=ult and pick(ult,350,0,true)
	if u and heavy(u) and not ctx.kiting and hb.enemies_in(ctx.units,u.x,u.y,425)<=2
		and fight.safe_dash(ctx,u.x,u.y) then return hb.cast_tgt(ult,u.npc,ctx) end
	local spin=skill("blade_fury")
	if spin then
		local n,score=fight.contact_targets(spin,ctx.units,hx,hy,260)
		if n>=2 or (n>0 and (ctx.hp<0.45 or score>=2.8)) then return hb.cast_nt(spin,ctx) end
	end
	return false
end)

hb.profile("sven",{storm_bolt="enemy",gods_strength="self",warcry="self"},
function(hero,ctx,skill,pick,_,hx,hy)
	local bolt=skill("storm_bolt")
	local u=bolt and pick(bolt,600,250)
	if u and not scope.disabled(u.npc) and (heavy(u) or hb.enemies_in(ctx.units,u.x,u.y,250)>=2) then
		if not NPC.HasScepter(hero) or fight.safe_dash(ctx,u.x,u.y) then return hb.cast_tgt(bolt,u.npc,ctx) end
	end
	local buff=skill("gods_strength")
	local n,score=hb.enemies_in(ctx.units,hx,hy,NPC.GetAttackRange(hero)+150)
	if buff and not ctx.kiting and (n>=3 or score>=2.8) and not hb.has_mod(hero,"modifier_sven_gods_strength") then
		return hb.cast_nt(buff,ctx)
	end
	local cry=skill("warcry")
	if cry and (ctx.hp<0.6 or ctx.kiting or n>=2) and hb.enemies_in(ctx.units,hx,hy,650)>0 then
		return hb.cast_nt(cry,ctx)
	end
	return false
end)

hb.profile("phantom_assassin",{phantom_strike="enemy",stifling_dagger="enemy",blur="self"},
function(hero,ctx,skill,pick,_,hx,hy)
	local blur=skill("blur")
	if blur and ctx.hp<0.48 and hb.enemies_in(ctx.units,hx,hy,550)>0 then return hb.cast_nt(blur,ctx) end
	local jump=skill("phantom_strike")
	local u=jump and pick(jump,850,0,true)
	if u and not ctx.kiting and ctx.hp>=0.55 and (heavy(u) or u.hp>scope.attack_damage(hero))
		and not hb.has_mod(hero,"modifier_phantom_assassin_phantom_strike")
		and hb.enemies_in(ctx.units,u.x,u.y,320)<=2 and fight.safe_dash(ctx,u.x,u.y) then
		return hb.cast_tgt(jump,u.npc,ctx)
	end
	local dagger=skill("stifling_dagger")
	local v=dagger and pick(dagger,900,0,true)
	if v and (heavy(v) or dist(hx,hy,v.x,v.y)>NPC.GetAttackRange(hero)+50) then
		return hb.cast_tgt(dagger,v.npc,ctx)
	end
	return false
end)

hb.profile("bristleback",{quill_spray="self",viscous_nasal_goo="enemy"},
function(hero,ctx,skill,pick,_,hx,hy)
	local quill=skill("quill_spray")
	if quill then
		local n,score,targets=fight.contact_targets(quill,ctx.units,hx,hy,700)
		if n>=2 or score>=2.8 or (n==1 and ctx.mana>=0.5 and targets[1].hp>scope.attack_damage(hero)) then
			return hb.cast_nt(quill,ctx)
		end
	end
	local goo=skill("viscous_nasal_goo")
	local u=goo and pick(goo,600)
	if u and (heavy(u) or (ctx.mana>0.3 and dist(hx,hy,u.x,u.y)>300)) then
		return hb.cast_tgt(goo,u.npc,ctx)
	end
	return false
end)

-- Time Lapse needs a real observation from the destination time. Never assume
-- the hero was healthy or safe before a reload, a pause in combat or a respawn.
local history,owner,last = {},nil,nil
local function forget()
	history,owner,last={},nil,nil
end
table.insert(fight.brain_resets,forget)
local function past(hero,ctx,hx,hy,duration)
	local t=GameRules.GetGameTime()
	if owner~=hero or not last or t<last or t-last>1 then forget() end
	if not last or t-last>=0.15 then
		history[#history+1]={t=t,hp=ctx.hp,x=hx,y=hy}
		last,owner=t,hero
	end
	local wanted=t-duration
	while #history>0 and history[1].t<wanted-0.35 do table.remove(history,1) end
	local best,delta=nil,0.36
	for _,s in ipairs(history) do
		local gap=math.abs(s.t-wanted)
		if gap<delta then best,delta=s,gap end
	end
	return best
end

hb.profile("weaver",{time_lapse="self",shukuchi="self",the_swarm="point"},
function(hero,ctx,skill,_,_,hx,hy)
	local lapse=skill("time_lapse")
	local duration=lapse and scope.special(lapse,{"time_lapse","backtrack_time"}) or 0
	local old=past(hero,ctx,hx,hy,(duration>=2 and duration<=8) and duration or 5)
	if lapse and old and ctx.hp<0.48 and old.hp>=ctx.hp+0.22 and not ctx.no_dash
		and dist(hx,hy,old.x,old.y)<=1100 and hb.enemies_in(ctx.units,old.x,old.y,350)<=2
		and (not ctx.danger_fn or (ctx.danger_fn(old.x,old.y) or 0)<=0.25) then
		return hb.cast_nt(lapse,ctx)
	end
	local dash=skill("shukuchi")
	if dash and (ctx.kiting or ctx.hp<0.4) and hb.enemies_in(ctx.units,hx,hy,500)>0 then return hb.cast_nt(dash,ctx) end
	local swarm=skill("the_swarm")
	if swarm then
		local x,y,score,n=fight.best_line(hx,hy,ctx.units,300,hb.ab_range(hero,swarm,1600),1200,0.3,ctx.focus)
		if x and (n>=2 or score>=2.6) then return hb.cast_pos(swarm,x,y,ctx) end
	end
	return false
end)

hb.profile("medusa",{stone_gaze="self",mystic_snake="enemy",split_shot="toggle"},
function(hero,ctx,skill,pick,_,hx,hy)
	local gaze=skill("stone_gaze")
	local close=hb.enemies_in(ctx.units,hx,hy,500)
	if gaze and (close>=3 or (close>0 and (ctx.mana<0.25 or ctx.hp<0.45))) then return hb.cast_nt(gaze,ctx) end
	local snake=skill("mystic_snake")
	local u=snake and pick(snake,700,400)
	if u and (heavy(u) or ctx.mana<0.5 or hb.enemies_in(ctx.units,u.x,u.y,400)>=2) then
		return hb.cast_tgt(snake,u.npc,ctx)
	end
	local split=skill("split_shot")
	if split then
		local range=NPC.GetAttackRange(hero)+NPC.GetAttackRangeBonus(hero)
		local n=hb.enemies_in(ctx.units,hx,hy,range)
		if n>=3 then return hb.toggle(split,true,ctx) end
		if n==1 and hb.enemies_in(ctx.units,hx,hy,range+100)==1 then return hb.toggle(split,false,ctx) end
	end
	return false
end)
end
