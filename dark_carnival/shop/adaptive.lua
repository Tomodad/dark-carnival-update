return function(scope)
local B,items=scope.B,scope.ITEM_DATA
local clamp,abs= B.clamp,math.abs
local function words(s)
	local out={}
	for word in s:gmatch("%S+") do out["item_"..word]=true end
	return out
end

-- Effects are additive, with diminishing returns for overlapping sources.
local fits={
	hit=words("greater_crit hydras_breath desolator monkey_king_bar satanic lesser_crit"),
	speed=words("power_treads treads_of_ermacor mjollnir maelstrom butterfly assault moon_shard"),
	run=words("yasha hurricane_pike force_staff dragon_lance sange_and_yasha dc_force_boots mjollnir"),
	magic=words("kaya kaya_and_sange ethereal_blade shivas_guard dc_trident veil_of_discord bloodstone"),
	heal=words("holy_locket guardian_greaves dc_boots_of_bearing mekansm pipe octarine_core"),
	mana=words("arcane_boots bloodstone kaya soul_booster octarine_core kaya_and_sange"),
	tank=words("vanguard blade_mail shivas_guard crimson_guard heart eternal_shroud black_king_bar"),
	cooldown=words("octarine_core dc_spell_prism aether_lens refresher ultimate_scepter"),
	summon=words("vladmir assault guardian_greaves necronomicon_4 dc_boots_of_bearing octarine_core"),
}
local function axis(id)
	if id:find("attack_speed") or id:find("chance") then return "speed" end
	if id:find("attack") or id:find("crit") or id:find("agi") then return "hit" end
	if id:find("health") or id:find("armor") or id:find("resist") or id:find("strength") then return "tank" end
	if id:find("heal") or id:find("barrier") then return "heal" end
	if id:find("cooldown") or id:find("charge") or id:find("duration") then return "cooldown" end
	if id:find("mana") or id:find("intellect") then return "mana" end
	if id:find("move") or id:find("speed") then return "run" end
	if id:find("spell") or id:find("radius") or id:find("magic") then return "magic" end
end

local function add(t,key,w)
	if key then t[key]=(t[key] or 0)+w end
end

B.skill_axes={}
local extra={
	summon="arc_warden_summon gyrocopter_side hoodwink_decoy invoker_forge",
	tank="axe_one dark_seer_aggrandize dark_seer_normal invoker_quas kunkka_admirals mars_dauntless shredder_exposure",
	hit="kez_kazurai marci_special mirana_celestial muerta_spectral snapfire_boomstick sniper_keen ursa_maul void_spirit_intrinsic",
	speed="lina_fiery largo_double muerta_supernatural troll_warlord_switch legion_commander_outfight",
	magic="bex_madness bex_tendril hoodwink_hunters invoker_emp invoker_exort kunkka_tidal legion_commander_overwhelming lina_flame shredder_flamethrower shredder_twisted shredder_whirling snapfire_scatterblast techies_mutually venomancer_poison void_spirit_aether",
	run="gyrocopter_afterburner hoodwink_mistwoods invoker_ghost invoker_wex kez_grappling sniper_concussive spirit_breaker_bull windrunner_tailwind",
	heal="crystal_maiden_glacial dawnbreaker_break dazzle_innate largo_healing oracle_diviners oracle_rain",
	cooldown="hoodwink_bushwack hoodwink_bushwhack invoker_ice invoker_tornado keeper_of_the_light_bright keeper_of_the_light_will kez_falcon kez_talon largo_encore largo_fight",
}
for kind,list in pairs(extra) do
	for prefix in list:gmatch("%S+") do B.skill_axes[prefix]=kind end
end
for _,rule in pairs(B.relic_builds) do
	local prefix=rule[2]
	if prefix then
		local prior=B.skill_axes[prefix]
		B.skill_axes[prefix]=prior and prior~=rule[1] and "cooldown" or rule[1]
	end
end
function B.build_bias(hero,vector)
	local out={weights={},linked={},ties={},sources={},hero=hero,held=vector.held,affixes=vector.affixes or {}}
	for key in pairs(vector.held or {}) do
		local rule=B.relic_builds[key]
		if rule then
			out.sources[#out.sources+1]=key
		end
		if rule and rule[1]~="neutral" then
			add(out.weights,rule[1],1)
			if rule[2] then out.linked[rule[2]]=true end
			for i=3,#rule do add(out.ties,rule[i],1) end
		end
	end
	table.sort(out.sources)
	for _,id in ipairs(vector.affixes or {}) do
		local linked=B.augment_relic(id)
		if linked then
			local r=B.relic_builds[linked]
			if r and vector.held and vector.held[linked] then add(out.weights,r[1],0.65) end
		else
			local matched=false
			for prefix in pairs(out.linked) do
				if id:sub(1,#prefix)==prefix then add(out.weights,B.skill_axes[prefix],0.55);matched=true end
			end
			if id:find("^mirana_leap_") then add(out.weights,"speed",0.45) end
			if not matched then
				local family=id:match("^"..hero.."_(%w+)")
				local role=family and B.skill_axes[hero.."_"..family]
				add(out.weights,role or axis(id) or "cooldown",0.32)
			end
		end
	end
	out.conifer=vector.held and vector.held.conifer_caltrops
	if out.conifer then add(out.weights,"hit",1.3) end
	return out
end

function B.affix_fit(id,prof,v,host)
	local bias=prof and prof.bias
	if not bias or not id then return 1 end
	local key=id:lower():gsub("^item_dark_carnival_affix_","")
	local gain=0
	for prefix in pairs(bias.linked) do
		if key:sub(1,#prefix)==prefix then gain=0.28;break end
	end
	if bias.hero=="mirana" then
		if key:find("^mirana_leap_") then gain=gain+0.12 end
		if key:find("^mirana_celestial_") and bias.held and bias.held.sunburst_quiver then gain=0.28 end
	end
	local rel=B.augment_relic(key)
	if rel and bias.held and bias.held[rel] then gain=0.33 end
	local row=v and v.augments and (v.augments[id] or v.augments[key])
	if row and (row.n or 0)>=35 and host then
		for i,preferred in ipairs(row.hosts or {}) do
			if preferred==host then gain=gain+0.12/i;break end
		end
	end
	return 1+gain
end

-- The offline snapshot and live paths are preferences. Keep permanent
-- recipe definitions and the original ability order independent.
function B.sync_core(prof,v)
	local h=prof.hero or ""
	if not B.offline_core[h] then h=h:gsub("_dc$","") end
	local bias=B.build_bias(h,B.run_vector())
	prof.bias=bias
	local ranked={}
	if v and v.data and (v.data.games or 0)>=12 then
		for _,row in ipairs(v.data.build_path or {}) do
			if items[row.item] and (row.share or 0)>=0.30 then ranked[#ranked+1]=row.item end
		end
	end
	bias.live=#ranked>0
	if not bias.live then ranked=B.offline_core[h] or {} end
	bias.core=ranked

end

-- Keep damage types and observation time separate. A room with no
-- recorded hits is unknown, not proof the player's spells deal no damage.
local function metrics(h,c)
	local r=B.room
	if r and r.hero~=h then r=nil end
	local hp=math.max(1,Entity.GetMaxHealth(h) or 1)
	local armor=NPC.GetPhysicalArmorValue and NPC.GetPhysicalArmorValue(h,false) or 0
	local resist=NPC.GetMagicalArmorValue and NPC.GetMagicalArmorValue(h) or 0
	if resist>1 then resist=resist/100 end
	local seconds=math.max(1,r and r.seconds or 0)
	local pack=r and (r.foes or 0)/math.max(1,r.n) or 0
	return {group=pack>=15 and "wave20" or pack>=8 and "wave10" or "wave5",hp=hp,armor=armor,resist=clamp(resist,-0.5,0.9),atk=c.dmg or 0,aps=c.aps or 0,
		magic=(r and r.cast_dmg or 0)/seconds,incoming=(r and r.incoming or 0)/seconds,
		regen=NPC.GetHealthRegen and NPC.GetHealthRegen(h) or 0,cycle=r and r.mana_cycle or 0,
		mana=NPC.GetMaxMana(h) or 0}
end

local function stats(id)
	return items[id] and items[id].s or {}
end
local function mitigation(a) return 1-0.06*a/(1+0.06*abs(a)) end
local function output(m,c,s,proc)
	local agi=(s.agi or 0)+(s.all or 0)
	local str=(s.str or 0)+(s.all or 0)
	local main=c.prof.primary
	local damage=m.atk+(s.damage or 0)+(main and ((s[main] or 0)+(s.all or 0)) or (str+agi+(s.int or 0)+(s.all or 0))*0.45)
	local aps=math.max(0,m.aps+((s.attack_speed or 0)+agi)/170)
	local phys=damage*aps
	local spell=m.magic*(1+(s.spell_amp or 0)/100)/(1-math.min(0.55,(s.cdr or 0)/100))
	local a=m.armor+(s.armor or 0)+agi/6
	local hp=math.max(1,m.hp+str*22+(s.hp or 0))
	local mix=c.spells and 0.7 or 0.35
	local reduction=mix*(1-m.resist)*(1-math.min(0.8,(s.magic_res or 0)/100))
		+(1-mix)*mitigation(a)*(1-math.min(0.7,(s.evasion or 0)/100))
	local ehp=hp/math.max(0.05,reduction)
	local heal=m.regen+(s.hp_regen or 0)+phys*(s.lifesteal or 0)/100+spell*(s.spell_lifesteal or 0)/100
	local base=mix*(1-m.resist)+(1-mix)*mitigation(m.armor)
	local loss=m.incoming*reduction/math.max(0.05,base)-heal
	local ttd=loss>0 and hp/loss or nil
	local function target(n)
		return phys+spell+proc*aps*math.min(8,n)
	end
	return {phys=phys,spell=spell,ehp=ehp,heal=heal,ttd=ttd,boss=target(1),
		wave5=target(5),wave10=target(10),wave20=target(20),
		mana=m.mana+(s.mana or 0)+12*((s.int or 0)+(s.all or 0))-m.cycle}
end

local function proc(id)
	-- Conservative expected proc damage, capped at eight targets.
	return id=="item_mjollnir" and 45 or id=="item_maelstrom" and 25 or 0
end

function B.estimate(c,id,removed)
	local delta={}
	for k,v in pairs(stats(id)) do delta[k]=v end
	local chain=(c.metrics.chain or 0)+proc(id)
	for _,old in ipairs(removed or {}) do
		for k,v in pairs(stats(old)) do delta[k]=(delta[k] or 0)-v end
		chain=chain-proc(old)
	end
	return output(c.metrics,c,delta,math.max(0,chain))
end

local bosses={
	life_stealer=words("hurricane_pike force_staff skadi butterfly halberd"),
	tidehunter=words("black_king_bar satanic heart sange_and_yasha"),
	pugna=words("pipe glimmer_cape black_king_bar eternal_shroud"),
	sven=words("shivas_guard assault ghost hurricane_pike butterfly"),
	morphling=words("black_king_bar sphere hurricane_pike force_staff"),
	lich=words("pipe glimmer_cape black_king_bar eternal_shroud"),
	cogliacci=words("force_staff hurricane_pike cyclone wind_waker dc_force_boots satanic"),
	aghanim=words("black_king_bar pipe hurricane_pike force_staff"),
}
B.boss_profiles=bosses
function B.adapt_route(c,st,boss)
	local h=Heroes.GetLocal()
	if not h or not c.prof.bias then return end
	local a=c.prof.bias
	c.metrics=metrics(h,c)
	for _,e in ipairs(st.equipped or {}) do
		c.metrics.chain=math.max(c.metrics.chain or 0,proc(e.name))
	end
	c.baseline=B.estimate(c,nil)
	c.boss_key=boss
	c.edges={}
	local function boost(id,value)
		if items[id] then add(c.edges,id,value) end
	end
	for kind,n in pairs(a.weights) do
		for id in pairs(fits[kind] or {}) do boost(id,0.11*math.min(2,n)) end
	end
	for id,n in pairs(a.ties) do boost(id,0.055*math.min(2,n)) end
	for i,id in ipairs(a.core) do
		local stage=B.path_step(c.view,id)
		local typical=type(stage)=="table" and tonumber(stage.round)
		local near=not typical or typical<=c.round+2
		boost(id,(near and 0.085 or 0.025)/math.sqrt(i))
	end
	for id in pairs(bosses[boss] or {}) do boost(id,0.16) end
	if c.boss and not boss then
		for id in pairs(words("black_king_bar force_staff hurricane_pike satanic")) do boost(id,0.07) end
	end
	for id,v in pairs(c.edges) do
		if v>=0.15 then c.preferred[id]=true end
	end
end

function B.adaptive_gain(o,value,rep,st,c)
	local id=o.item
	if not c or not c.metrics or not id or not items[id] or value<=0 or o.defer
		or (o.kind and o.kind~="offer" and o.kind~="craft") or o.is_ach_relic then return value end
	local removed,used={},{}
	if o.consumed_equipped then
		for i in pairs(o.consumed_equipped) do
			local old=st.equipped and st.equipped[i]
			if old then add(used,old.name,1);removed[#removed+1]=old.name end
		end
	else
		for _,part in ipairs(items[id].parts or {}) do
			if ((st.counts or {})[part] or 0)>(used[part] or 0) then
				add(used,part,1)
				removed[#removed+1]=part
			end
		end
	end
	if type(rep)=="table" and rep.name and not used[rep.name] then removed[#removed+1]=rep.name end
	local before,after=c.baseline,B.estimate(c,id,removed)
	local group=c.packs and not c.boss and (c.metrics.group or "wave5") or "boss"
	local dps=(after[group]-before[group])/math.max(50,before[group])
	local ehp=(after.ehp-before.ehp)/math.max(500,before.ehp)
	local bonus=clamp(dps*0.17+ehp*(c.hurt and 0.33 or 0.14)+(after.heal-before.heal)/900,-0.09,0.14)
	if c.dry and after.mana>before.mana then bonus=bonus+0.04 end
	local edge=c.edges[id] or 0
	local row,total=c.history and c.history[id],c.history and c.history.total
	if row and total and row[1]>=8 and total[1]>=16 then
		local prior=total[2]/total[1]
		edge=edge+clamp((row[2]-prior*row[1])/(row[1]+24),-0.06,0.06)
	end
	if c.hurt and ehp<=0 then edge=edge*0.55 end

	if not o.order and not o.projection then
		o.projection=after
		o.per1000=(after[group]-before[group])*1000/math.max(1,o.cost or 0)
	end
	return value*(1+clamp(edge+bonus,-0.09,0.55))
end
end
