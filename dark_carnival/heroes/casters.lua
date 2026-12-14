return function(scope)
local hb, fight, origin, dist = scope.hb, scope.fight, scope.origin, scope.dist
local function heavy(u) return u.big or u.hero end

hb.profile("lich", {frost_shield="ally", chain_frost="enemy", frost_nova="enemy"},
function(hero,ctx,skill,pick,_,hx,hy)
	local shield = skill("frost_shield")
	if shield then
		local ally = hb.best_ally(hero,hb.ab_range(hero,shield,800),"frontline",ctx.units)
		local threat = hb.enemies_in(ctx.units,hx,hy,370)
		local target = hero
		if ally then
			local x,y = origin(ally)
			local n = hb.enemies_in(ctx.units,x,y,370)
			if n>threat and ctx.hp>0.42 then target,threat=ally,n end
		end
		if threat>0 and (threat>=2 or Entity.GetHealth(target)<Entity.GetMaxHealth(target)*0.65)
			and not hb.has_mod(target,"modifier_lich_frost_shield") then return hb.cast_tgt(shield,target,ctx) end
	end
	local ult = skill("chain_frost")
	if ult then
		local r = scope.special(ult,{"jump_range","bounce_range"})
		if r<=0 then r=550 end
		local u = pick(ult,750,r)
		if u then
			local links=0
			for _,v in ipairs(ctx.units) do
				if v~=u and not v.immune and dist(u.x+u.vx*0.35,u.y+u.vy*0.35,v.x+v.vx*0.35,v.y+v.vy*0.35)<=r then
					links=links+1
				end
			end
			if links>=2 or (links==1 and (heavy(u) or u.hp>scope.attack_damage(hero)*2)) then
				return hb.cast_tgt(ult,u.npc,ctx)
			end
		end
	end
	local nova = skill("frost_nova")
	local u = nova and pick(nova,600,300)
	if u and (heavy(u) or ctx.mana>0.35 or hb.enemies_in(ctx.units,u.x,u.y,300)>=2) then
		return hb.cast_tgt(nova,u.npc,ctx)
	end
	return false
end)

hb.profile("zuus",{arc_lightning="enemy",lightning_bolt="enemy",thundergods_wrath="self"},
function(hero,ctx,skill,pick)
	local ult = skill("thundergods_wrath")
	if ult then
		local damage = scope.special(ult,{"damage","base_damage"})
		local hits,finish = 0,false
		for _,u in ipairs(ctx.units) do
			if u.hero and not u.immune then
				hits=hits+1
				if damage>0 and u.hp<=damage*0.65 then finish=true end
			end
		end
		if finish or hits>=2 then return hb.cast_nt(ult,ctx) end
	end
	local bolt = skill("lightning_bolt")
	local u = bolt and pick(bolt,700)
	if u and (heavy(u) or NPC.IsChannellingAbility(u.npc)) then return hb.cast_tgt(bolt,u.npc,ctx) end
	local arc = skill("arc_lightning")
	local v = arc and pick(arc,800,450)
	if v and (heavy(v) or hb.enemies_in(ctx.units,v.x,v.y,450)>=2 or ctx.mana>0.45) then
		return hb.cast_tgt(arc,v.npc,ctx)
	end
	return false
end)

hb.profile("witch_doctor",{paralyzing_cask="enemy",maledict="point",death_ward="point"},
function(hero,ctx,skill,pick,circle,hx,hy)
	local cask = skill("paralyzing_cask")
	local u = cask and pick(cask,700,450)
	if u and not scope.disabled(u.npc) and (hb.enemies_in(ctx.units,u.x,u.y,450)>1 or dist(hx,hy,u.x,u.y)<350) then
		return hb.cast_tgt(cask,u.npc,ctx)
	end
	local curse = skill("maledict")
	if curse then
		local x,y,score,n = circle(curse,600,200)
		if x and (n>=2 or score>=2.5) then return hb.cast_pos(curse,x,y,ctx) end
	end
	local ward = skill("death_ward")
	if ward and ctx.hp>0.45 and hb.can_channel(ctx,400) then
		local x,y,score,n = circle(ward,600,500)
		if x and (n>=3 or score>=2.7) then return hb.cast_pos(ward,x,y,ctx) end
	end
	return false
end)

hb.profile("ogre_magi",{fireblast="enemy",ignite="enemy",bloodlust="ally"},
function(hero,ctx,skill,pick,_,hx,hy)
	local stun = skill("fireblast")
	local u = stun and pick(stun,500)
	if u and not scope.disabled(u.npc) and (heavy(u) or dist(hx,hy,u.x,u.y)<360 or NPC.IsChannellingAbility(u.npc)) then
		return hb.cast_tgt(stun,u.npc,ctx)
	end
	local buff = skill("bloodlust")
	if buff and ctx.big then
		local target, best = nil,-1
		local reach = hb.ab_range(hero,buff,600)
		for _,a in ipairs(fight.heroes()) do
			if Entity.IsAlive(a) and not Entity.IsDormant(a) and Entity.GetTeamNum(a)==Entity.GetTeamNum(hero)
				and not NPC.IsIllusion(a) and not hb.has_mod(a,"modifier_ogre_magi_bloodlust") then
				local x,y=origin(a)
				if dist(hx,hy,x,y)<=reach and hb.enemies_in(ctx.units,x,y,NPC.GetAttackRange(a)+120)>0 then
					local damage=scope.attack_damage(a)
					if damage>best then target,best=a,damage end
				end
			end
		end
		if target then return hb.cast_tgt(buff,target,ctx) end
	end
	local slow = skill("ignite")
	local v = slow and pick(slow,700,300)
	if v and not hb.has_mod(v.npc,"modifier_ogre_magi_ignite") and (heavy(v) or ctx.mana>0.3) then
		return hb.cast_tgt(slow,v.npc,ctx)
	end
	return false
end)

hb.profile("disruptor",{kinetic_field="point",static_storm="point",thunder_strike="enemy"},
function(_,ctx,skill,pick,circle)
	local field = skill("kinetic_field")
	if field then
		local x,y,score,n = circle(field,800,350,0.8)
		if x and (n>=2 or score>=2.7) then return hb.cast_pos(field,x,y,ctx) end
	end
	local storm = skill("static_storm")
	if storm then
		local x,y,score,n = circle(storm,800,400,0.25)
		local focus=ctx.focus
		local trapped=x and focus and heavy(focus) and not focus.immune
			and dist(x,y,focus.x,focus.y)<=320 and scope.disabled(focus.npc)
		if x and (n>=3 or score>=3.5 or trapped) then
			return hb.cast_pos(storm,x,y,ctx)
		end
	end
	local strike = skill("thunder_strike")
	local u = strike and pick(strike,800,240)
	if u and not hb.has_mod(u.npc,"modifier_disruptor_thunder_strike") then return hb.cast_tgt(strike,u.npc,ctx) end
	return false
end)

hb.profile("skywrath_mage",{ancient_seal="enemy",mystic_flare="point",arcane_bolt="enemy"},
function(_,ctx,skill,pick,_,hx,hy)
	local seal = skill("ancient_seal")
	local u = seal and pick(seal,700)
	if u and (heavy(u) or NPC.IsChannellingAbility(u.npc)) and not hb.has_mod(u.npc,"modifier_skywrath_mage_ancient_seal") then
		return hb.cast_tgt(seal,u.npc,ctx)
	end
	local flare = skill("mystic_flare")
	if flare then
		local r = hb.ab_range(ctx.hero,flare,1100)
		local v = pick(flare,1100)
		if v and heavy(v) then
			local stopped = scope.disabled(v.npc)
			local lead = stopped and 0 or (Ability.GetCastPoint(flare,false) or 0)+0.4
			local x,y = v.x+v.vx*lead,v.y+v.vy*lead
			if (stopped or v.vx*v.vx+v.vy*v.vy<=160^2) and dist(hx,hy,x,y)<=r
				and hb.enemies_in(ctx.units,x,y,170)<=1 then return hb.cast_pos(flare,x,y,ctx) end
		end
	end
	local bolt = skill("arcane_bolt")
	local target = bolt and pick(bolt,800)
	if target and (heavy(target) or ctx.mana>=0.35) then return hb.cast_tgt(bolt,target.npc,ctx) end
	return false
end)
end
