return function(scope)
local fight, special, has=scope.fight,scope.special,scope.has
local cog,practice="npc_dota_boss_cogliacci","npc_dota_practice_cogliacci"

-- Stage bosses are distinct from large enemies in a survival wave. Objects
-- belonging to Aghanim can be attack targets but never anchor a combo.
function fight.stage_name(name)
	if not name or name=="" then return false end
	local n=name:lower()
	if n=="npc_dota_boss_aghanim_crystal" or n=="npc_dota_boss_aghanim_spear" then return false end
	return n==practice or n:find("_automaton$")~=nil or n:find("^npc_dota_boss_")~=nil
		or n:find("dark_carnival_boss",1,true)~=nil or n:find("puppet_king",1,true)~=nil
		or n:find("showstopper",1,true)~=nil or n:find("boss_aghanim",1,true)~=nil
end

function fight.room_boss(name,room)
	if not room or room=="" then return true end
	if room=="combat_15_cogliacci" or room=="combat_16_cogliacci_transformed"
		or room:find("ringmaster",1,true) then return name==cog or name==practice end
	if room=="combat_15_aghanim" then return name=="npc_dota_boss_aghanim" end
	local key=room:match("^combat_%d+_(.+_automaton)$")
	return not key or name=="npc_dota_"..key
end

-- Keep untargetable phase changes and old positions out of the spell plan.
-- Spell immunity is evaluated separately for each kind of follow-up.
function fight.boss_available(u)
	if not u or u.hero or u.decoy or u.prio_destroy or u.attack_only or u.visible==false
		or (u.hp or 1)<=0 or not u.npc or not u.x or not u.y then return false end
	local n=u.npc
	if not Entity.IsEntity(n) or not Entity.IsAlive(n) or Entity.IsDormant(n) or (Entity.GetHealth(n) or 0)<=0
		or NPC.IsWaitingToSpawn(n) or (NPC.IsVisible and not NPC.IsVisible(n)) then return false end
	if (scope.INVULNERABLE and NPC.HasState(n,scope.INVULNERABLE))
		or (scope.OUT_OF_GAME and NPC.HasState(n,scope.OUT_OF_GAME))
		or (scope.UNTARGETABLE and NPC.HasState(n,scope.UNTARGETABLE))
		or fight.transforming(n,u.name) then return false end
	local deadline=(u.track and u.track.settle_until) or u.settle_until
	if deadline and GameRules.GetGameTime()<deadline then return false end
	local pos=Entity.GetAbsOrigin(n)
	return pos and (pos.x-u.x)^2+(pos.y-u.y)^2<320^2 or false
end

-- The cached handle can break a tie. A vanished boss never replaces
-- a current target. Do not steal focus from a rescue or a priority object.
function fight.set_combo_boss(ctx,cached,objective,room)
	ctx.boss_fight,ctx.boss_u,ctx.final_boss,ctx.boss_room=false,nil,false,room
	if fight.brawl then return end
	local rank=-1
	local in_final=room=="combat_15_cogliacci" or room=="combat_16_cogliacci_transformed"
	local stage=objective or in_final or room=="combat_15_aghanim" or (room and room:find("_automaton$",1)~=nil)
	if not stage and (not room or room=="") and cached and Entity.IsEntity(cached) and Entity.IsAlive(cached) then
		stage=fight.stage_name(NPC.GetUnitName(cached))
	end
	for _,u in ipairs(ctx.units) do
		if (stage or u.big or u.npc==cached) and not u.hero and not u.decoy and not u.prio_destroy
			and fight.stage_name(u.name) and fight.room_boss(u.name,room) then
			stage=true
			if u.name==cog or u.name==practice then in_final=true end
			if fight.boss_available(u) then
				local priority=(ctx.focus and ctx.focus.npc==u.npc and 2 or 0)+(cached==u.npc and 1 or 0)
				if priority>rank then rank,ctx.boss_u=priority,u end
			end
		end
	end
	ctx.boss_fight,ctx.final_boss=stage==true,in_final
end

local offensive={
	axe_culling_blade=true, gyrocopter_call_down=true, kunkka_ghostship=true,
	venomancer_noxious_plague=true, lina_laguna_blade=true,
	windrunner_focusfire=true,windranger_focusfire=true,windrunner_focus_fire=true,
	windranger_focus_fire=true,spirit_breaker_nether_strike=true,
	lina_dragon_slave=true,mirana_starfall=true,arc_warden_spark_wraith=true,
}

-- Use a conservative ceiling. A relic proc, a stack refresh or a control
-- opportunity is worth more than the damage shown in a tooltip.
local function direct_damage(hero,boss,ab,name,cp)
	if name=="lina_dragon_slave" then
		if fight.has_relic(hero,"dancing_dragon") or fight.has_relic(hero,"smoldering_soul") then return end
		local soul=NPC.GetAbility(hero,"lina_fiery_soul_dc") or NPC.GetAbility(hero,"lina_fiery_soul")
		if soul and Entity.IsAbility(soul) and (Ability.GetLevel(soul) or 0)>0 then
			local cap=special(soul,{"fiery_soul_max_stacks"})
			local buff=NPC.GetModifier(hero,"modifier_lina_fiery_soul") or NPC.GetModifier(hero,"modifier_lina_fiery_soul_dc")
			if cap==0 or not buff or not Modifier or not Modifier.GetStackCount or not Modifier.GetDieTime
				or (Modifier.GetStackCount(buff) or 0)<cap
				or (Modifier.GetDieTime(buff) or 0)<GameRules.GetGameTime()+cp+2 then return end
		end
		return special(ab,{"dragon_slave_damage","damage"})
	elseif name=="mirana_starfall" then
		if has(Ability.GetBehavior(ab,false) or 0,scope.B_POINT) or fight.has_relic(hero,"starcallers_sight") then return end
		return 2*special(ab,{"damage","starfall_damage"})
	elseif name=="arc_warden_spark_wraith" then
		local state=boss.boss_state or {}
		if Ability.GetName(ab)~="arc_warden_spark_wraith_dc" or boss.closing or boss.on_me or state.enraged
			or (state.cast_r or 0)>0 or state.cast_name or (boss.vx or 0)^2+(boss.vy or 0)^2>40^2
			or NPC.IsRunning(boss.npc) or NPC.IsChannellingAbility(boss.npc)
			or fight.has_relic(hero,"blastfire_wraith") or not has(Ability.GetBehavior(ab,false) or 0,scope.B_POINT) then return end
		local second=special(ab,{"second_wraith_damage_pct"})
		if fight.has_scepter(hero) then second=math.max(second,100) end
		return special(ab,{"spark_damage_base"})*(1+second/100)
	end
end

local function attack_preferred(ctx,ab,name,cp)
	if not ctx.boss_uptime or ctx.caster~=false or #ctx.units~=1 or cp<=0.15 or (ctx.hp or 0)<0.55
		or ctx.kiting or ctx.trapped or ctx.dodge_only or ctx.dodge_pending or ctx.free_window or ctx.exit_rush or ctx.spotlight then return false end
	local hero,boss=ctx.hero,ctx.boss_u
	local lost_time=cp+0.10-(ctx.next_attack_in or 0)
	if lost_time<=0 or ctx.focus~=boss or (NPC.GetCurrentLevel(hero) or 0)<18
		or not fight.volley_target(boss,true) or not NPC.GetArmorDamageMultiplier
		or (Enum.ModifierState.MODIFIER_STATE_DISARMED and NPC.HasState(hero,Enum.ModifierState.MODIFIER_STATE_DISARMED)) then return false end
	local hp,bp=Entity.GetAbsOrigin(hero),Entity.GetAbsOrigin(boss.npc)
	local reach=(NPC.GetAttackRange(hero) or 0)+(NPC.GetAttackRangeBonus(hero) or 0)-8
	if not hp or not bp or reach<=0 or (hp.x-bp.x)^2+(hp.y-bp.y)^2>reach^2 then return false end
	local interval=NPC.GetSecondsPerAttack and NPC.GetSecondsPerAttack(hero,false)
	if not interval or interval<=0 then return false end
	local ok,armor=pcall(NPC.GetArmorDamageMultiplier,boss.npc)
	if not ok or type(armor)~="number" or armor<=0 then return false end
	local damage=direct_damage(hero,boss,ab,name,cp)
	if not damage or damage<=0 then return false end
	local amp=NPC.GetBaseSpellAmp and NPC.GetBaseSpellAmp(hero) or 0
	if amp>1 then amp=amp/100 end
	local ceiling=damage*(1+math.max(0,amp))*1.5
	local lost=scope.attack_damage(hero)*math.min(1,armor)*lost_time/interval
	if lost<=ceiling or math.min(boss.hp or math.huge,Entity.GetHealth(boss.npc) or 0)<=ceiling then return false end
	if ctx.on_attack_preferred then ctx.on_attack_preferred(name,ceiling,lost,lost_time) end
	return true
end

function fight.boss_spell_ok(ctx,ab,cp)
	if not ctx or not ctx.boss_fight or fight.brawl then return true end
	local key=(Ability.GetName(ab) or ""):gsub("_dc$","")
	if not offensive[key] then return true end
	local boss=ctx.boss_u
	if key=="arc_warden_spark_wraith" and (not ctx.boss_uptime or #ctx.units~=1) then return true end
	local wave=key=="lina_dragon_slave" or key=="mirana_starfall"
	if not fight.boss_available(boss) then
		if not wave then return false end
		local count=0
		for _,u in ipairs(ctx.units) do
			if not u.hero and not fight.stage_name(u.name) and fight.volley_target(u) then
				count=count+1
				if count>=3 then return true end
			end
		end
		return false
	end
	if not wave and key~="arc_warden_spark_wraith" then return true end
	if wave and #ctx.units==1 and boss.immune then return false end
	return not attack_preferred(ctx,ab,key,cp or 0)
end
end
