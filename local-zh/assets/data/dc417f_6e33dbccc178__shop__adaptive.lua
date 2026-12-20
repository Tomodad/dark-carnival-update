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
-- Match the ability family first. A souvenir can change the effect
-- of a spell without changing every affix on that spell.
local default_axis={
	lina_fiery="speed",lina_light="magic",lina_slow="magic",legion_commander_overwhelming="magic",
	shredder_timber="tank",snapfire_mortimer="magic",void_spirit_astral="magic",
	dark_seer_vacuum="magic",invoker_alacrity="speed",dazzle_nothl="heal",
	venomancer_snakekiss="heal",bex_eldritch="magic",axe_counter="tank",
}
for id,kind in pairs(default_axis) do B.skill_axes[id]=kind end
local also={
	autocannon="snapfire_scatterblast",dragon_shells="snapfire_mortimer",
	whirlwind_rig="shredder_timber",smoldering_soul="lina_slow",
	kraws_old_faithful="kez_grappling",aether_echoes="void_spirit_dissimilate",
	dancing_dragon="lina_light",sunburst_quiver="mirana_celestial",
	warped_saw="shredder_twisted",pulsar_explosion="dawnbreaker_celestial",
	frosty_locket="crystal_maiden_glacial",aviators_radio="gyrocopter_call",
	conifer_caltrops="hoodwink_acorn",bandits_net="hoodwink_acorn",
}
local function family(hero,id)
	local token=id:match("^"..hero.."_(%w+)")
	return token and hero.."_"..token
end
local function link(out,prefix,kind)
	if not prefix then return end
	out.linked[prefix]=true
	out.effects[prefix]=out.effects[prefix] or {}
	out.effects[prefix][kind]=true
end
-- Match the public route to the current run. The first entry is the site's
-- default. A single generic drop should not overwhelm a signature souvenir.
local function matches(id,prefix)
	return id==prefix or id:sub(1,#prefix+1)==prefix.."_"
end
function B.pick_meta(hero,vector,previous)
	local routes=B.meta_routes[hero]
	if not routes or not scope.ui.meta:Get() or not scope.ui.adaptive:Get() then return end
	local best,score
	for i,r in ipairs(routes) do
		if hero=="kunkka" and B.kunkka_sabre() and r.prefix=="kunkka_tidebringer" then return r end
		local prior=(i==1 and 1.25 or 0)+clamp(r.delta or 0,-5,5)*0.12*r.n/(r.n+400)
		local votes=0
		for j,id in ipairs(r.relics) do
			if vector.held and vector.held[id] then votes=votes+(j==1 and 3.5 or 0.9/j) end
		end
		local aff=0
		for _,id in ipairs(vector.affixes or {}) do
			if matches(id:lower():gsub("^item_dark_carnival_affix_",""),r.prefix) then aff=aff+1 end
		end
		for _,ab in ipairs(vector.learned or {}) do
			if matches(ab.name,r.prefix) then votes=votes+math.min(ab.level or 0,4)*0.07 end
		end
		local value=prior+votes+math.min(aff,4)*1.12
		if previous and previous.route==r and previous.invested>0 then
			-- A weak new signal should not strand a partly completed build.
			value=value+math.min(1.05,previous.invested/5000)
		end
		if not score or value>score then score,best=value,r end
	end
	return best
end

function B.meta_rank(prof,key)
	local route=prof and prof.bias and prof.bias.meta
	if route then
		for i,id in ipairs(route.relics) do if id==key then return i end end
	end
end

function B.build_bias(hero,vector,previous)
	local out={weights={},linked={},effects={},ties={},sources={},hero=hero,held=vector.held or {},affixes=vector.affixes or {}}
	out.focus_learned=vector.learned
	out.meta=B.pick_meta(hero,vector,previous)
	if out.meta then
		out.meta_index={}
		for i,id in ipairs(out.meta.items) do out.meta_index[id]=i end
		out.confidence=out.meta.delta and 0.65+0.35*out.meta.n/(out.meta.n+500) or 0.55
	end
	local lean=0
	local function signal(kind,w,personal)
		if not kind or kind=="neutral" then return end
		add(out.weights,kind,w)
		local amt=personal and w or w*0.25
		if kind=="hit" or kind=="speed" then lean=lean+amt
		elseif kind=="magic" or kind=="mana" or kind=="heal" or kind=="cooldown" or kind=="summon" then lean=lean-amt end
	end
	for key,owned in pairs(out.held) do
		local rule=B.relic_builds[key]
		if rule and owned then out.sources[#out.sources+1]=key end
	end
	table.sort(out.sources)
	for _,key in ipairs(out.sources) do
		local r=B.relic_builds[key]
		signal(r[1],1,r[2])
		link(out,r[2],r[1])
		link(out,also[key],r[1])
		for i=3,#r do add(out.ties,r[i],1) end
	end
	for _,raw in ipairs(out.affixes) do
		local id=raw:lower():gsub("^item_dark_carnival_affix_","")
		local linked=B.augment_relic(id)
		if linked then
			local r=B.relic_builds[linked]
			if r and out.held[linked] then signal(r[1],0.65,r[2]) end
		else
			local prefix=family(hero,id)
			local effect=prefix and out.effects[prefix]
			if hero=="hoodwink" and prefix and prefix:find("^hoodwink_bush") then effect=out.effects.hoodwink_bush end
			if effect then
				local n=0
				for _ in pairs(effect) do n=n+1 end
				for kind in pairs(effect) do signal(kind,0.55/n,true) end
			elseif prefix then
				signal(B.skill_axes[prefix] or axis(id),0.32,true)
			elseif id=="support_ability_hoodwink_acorn_shot" and hero=="hoodwink" then
				signal("hit",0.32,true)
			elseif id:find("^event_npc_tonko_") or id=="event_npc_zappy_spell_amp" then
				signal(id:find("cooldown") and "cooldown" or "magic",0.32,false)
			end
			if id:find("^mirana_leap_") then signal("speed",0.45,true) end
		end
	end
	-- Learned levels add a small, bounded vote. An unlearned ultimate
	-- and hidden replacement buttons cannot redirect the opening purchase.
	for _,spell in ipairs(vector.learned or {}) do
		local prefix=family(hero,spell.name)
		local kind=B.skill_axes[prefix]
		if kind then
			signal(kind,0.055*math.min(4,spell.level),true)
		end
	end
	out.conifer=out.held.conifer_caltrops
	if out.conifer then signal("hit",1.3,true) end
	local rule=B.hero_routes[hero]
	if rule then
		local base=rule.weight
		local hybrid=(base>=0.40 and base<=0.75) or out.held.quantum_knuckles
			or out.held.emberfall_gauntlets or out.held.hexbloom_orchid or out.held.nothl_sigil
		local low=base>=0.76 and 0.66 or hybrid and 0.22 or 0.08
		local high=hybrid and 0.88 or base>=0.76 and 0.92 or 0.39
		local weight=base
		if hybrid and base<0.40 then weight=0.44 end
		out.attack=clamp(weight+clamp(lean,-2,2)*0.18,low,high)
		out.caster=base<0.30 and not hybrid
		out.focus=out.attack>=0.54 and "attack" or "spell"
	end
	return out
end

-- Cache the analysis on the inventory snapshot. The socket reader replaces
-- this snapshot on loadout changes, including changes within the same visit.
function B.loadout(hero)
	if not B.hero_routes[hero] or not scope.ui.adaptive:Get() then return end
	local vec=B.run_vector()
	local cache=B.loadout_cache
	if not cache or cache.vec~=vec or cache.bias.hero~=hero then
		local previous=B.branch
		if previous and (previous.hero~=Heroes.GetLocal() or B.current_round()<previous.round) then previous=nil end
		cache={vec=vec,bias=B.build_bias(hero,vec,previous)}
		B.loadout_cache=cache
	end
	return cache.bias
end

-- Avoid off-role standalone components, including automatic pairs.
-- A full Trident card is scored separately from a speculative partial buy.
local attack_only=words("yasha sange_and_yasha yasha_and_kaya maelstrom mjollnir lesser_crit greater_crit desolator monkey_king_bar butterfly echo_sabre harpoon basher bfury hydras_breath dc_ballista satanic armlet mask_of_madness dc_mask_of_madness")
local spells_only=words("kaya kaya_and_sange yasha_and_kaya soul_booster tiara_of_selemene bloodstone octarine_core ethereal_blade veil_of_discord")
local ranged_only=words("hydras_breath dc_ballista")
local melee_only=words("echo_sabre bfury")
local melee={axe=true,dark_seer=true,dawnbreaker=true,kez=true,kunkka=true,largo=true,
	legion_commander=true,marci=true,mars=true,shredder=true,spirit_breaker=true,ursa=true,void_spirit=true}
function B.route_reject(id,bias)
	if not bias or not id or not B.hero_routes[bias.hero] then return false end
	local h=bias.hero
	if h~="troll_warlord" and ((melee[h] and ranged_only[id]) or (not melee[h] and melee_only[id])) then return true end
	if bias.caster and attack_only[id] then return true end
	if h=="axe" and (id=="item_greater_crit" or id=="item_lesser_crit" or id=="item_maelstrom" or id=="item_mjollnir") then return true end
	if B.hero_routes[h].weight>=0.76 and spells_only[id] then return true end
	return false
end

function B.route_skip(o,partial)
	local id=o.item
	local bias=B.loadout(scope.hero_key())
	if not bias or not id then return false end
	local avoid=B.route_reject(id,bias) or B.route_reject(o.part_item,bias)
		or (partial and bias.caster and (id=="item_dc_trident" or id=="item_trident"))
	if not avoid or o.is_ach_relic or o.is_ach_relic_part or B.keep_pin(o)
		or B.wanted(id) or B.wanted(o.part_item) or B.target_relic(id) then return false end
	return true
end

-- Field guide c9c3c3df568c788f43cc0d30e8b34d23f6082c31a53a0eaccab38711c450f0ec. Zero = no listed gain at that tier.
local groups={
    ["adepts_talon"]={{"relic_adepts_talon_lifesteal",0,0,0.60000,0.90000,1.00000}},
    ["admirals_cutlass"]={{"relic_admirals_cutlass_damage_cleave",0,0,0.53704,0.75000,0.80952},{"relic_admirals_cutlass_cleave_size",0,0,0.25220,0.37830,0.50440}},
    ["aether_echoes"]={{"relic_aether_echoes_remnant_effectiveness_pct",0,0,0.28571,0.42857,0.57143}},
    ["aggrons_lucky_tibia"]={{"relic_aggrons_lucky_tibia_chance",0,0,0.28000,0.48000,0.68000}},
    ["arcane_bolt"]={{"relic_arcane_bolt_damage",0,0,0.43333,0.55000,0.56667},{"relic_arcane_bolt_cooldown",0,0,0.16279,0.25000,0.35135}},
    ["arctic_coat"]={{"relic_arctic_coat_range_speed",0,0,0.50000,0.75000,1.00000}},
    ["attunement_core"]={{"relic_attunement_core_duration_abilitycooldown",0,0,0.36525,0.54945,0.56818}},
    ["autocannon"]={{"relic_autocannon_interval",0,0,0.33333,0.66667,1.00000}},
    ["aviators_radio"]={{"relic_aviators_radio_power",0,0,0.40000,0.53333,0.66667}},
    ["bandits_net"]={{"relic_bandits_net_duration_interval",0,0,0.14875,0.22222,0.29693}},
    ["barbed_plate"]={{"relic_barbed_plate_damage",0,0,0.80000,1.00000,1.00000}},
    ["bear_scouts_sash"]={{"relic_bear_scouts_sash_cub_swipes_modifier",0,0,0.57143,0.85714,1.00000}},
    ["behemoths_sinew"]={{"relic_behemoths_sinew_damage_per_marked_kill",0.37500,0.62500,0.87500,1.00000,1.00000}},
    ["berserkers_blood"]={{"relic_berserkers_blood_burn",0,0,0.75000,1.00000,1.00000},{"relic_berserkers_blood_regen",0,0,0.75000,1.00000,1.00000}},
    ["berserkers_kit"]={{"relic_berserkers_kit_rage_effect_pct",0,0,0.50000,1.00000,1.00000}},
    ["blade_dance"]={{"relic_blade_dance_chance",0,0,0.32000,0.40000,0.48000},{"relic_blade_dance_swiftslash",0,0,0.33140,0.47500,0.62568}},
    ["bladed_fletchettes"]={{"relic_bladed_fletchettes_attack_damage_pct",0.21429,0.35714,0.50000,0.64286,0.78571}},
    ["blastfire_wraith"]={{"relic_blastfire_wraith_num_attacks",0,0.25000,0.50000,0.75000,1.00000}},
    ["bloated_bilesac"]={{"relic_bloated_bilesac_impact_pct",0,0,0.30000,0.60000,0.65000}},
    ["bloody_stew"]={{"relic_bloody_stew_ally_heal_pct",0,0,0.28333,0.42500,0.56667}},
    ["bombastic_ordnance"]={{"relic_bombastic_ordnance_aoe",0,0,0.40000,0.60000,0.80000}},
    ["bone_guard"]={{"relic_bone_guard_warriors",0,0,1.00000,1.00000,1.00000},{"relic_bone_guard_archers",0,0,1.00000,1.00000,1.00000}},
    ["boomstick"]={{"relic_boomstick_explosion_damage_pct",0,0,0.50000,0.66667,0.83333}},
    ["bottomless_gullet"]={{"relic_bottomless_gullet_strength_per_kill_barrier_strength_multiplier",0,0,0.42857,0.85714,1.00000}},
    ["brightest_core"]={{"relic_brightest_core_fireballs",0,0,0.28571,0.42857,0.57143}},
    ["bristleback"]={{"relic_bristleback_reduction",0,0,0.25000,0.45000,0.65000},{"relic_bristleback_quills",0,0,0.77500,1.00000,1.00000}},
    ["bronze_legion_emblem"]={{"relic_bronze_legion_emblem_strikes",0,0,0.25556,0.42500,0.61429}},
    ["captains_wheel"]={{"relic_captains_wheel_duration",0,0,0.33333,0.66667,1.00000}},
    ["caustic_finale"]={{"relic_caustic_finale_damage",0,0,0.25000,0.50000,0.75000},{"relic_caustic_finale_radius",0,0,0.25000,0.37500,0.50000}},
    ["celestial_saddle"]={{"relic_celestial_saddle_solar_bind_duration",0,0,0.37500,0.50000,0.62500}},
    ["chaotic_sacrifice"]={{"relic_chaotic_sacrifice_golem_health",0,0,1.00000,1.00000,1.00000},{"relic_chaotic_sacrifice_golem_damage",0,0,0.75000,0.87500,1.00000}},
    ["chilling_cane"]={{"relic_chilling_cane_mana_damage",0,0,0.50000,0.75000,1.00000}},
    ["claddish_cutlass"]={{"relic_claddish_cutlass_speed_stacks",0,0,0.50000,0.91667,1.00000}},
    ["clasureme_cloak"]={{"relic_clasureme_cloak_chance",0,0,0.22424,0.43030,0.63636}},
    ["cluster_charge"]={{"relic_cluster_charge_bombs",0,0,0.50000,1.00000,1.00000}},
    ["colosseum"]={{"relic_colosseum_ring_count",0,0,0.18000,0.32000,0.32000}},
    ["commanders_warhorn"]={{"relic_commanders_warhorn_troopers",0,0,0.66667,1.00000,1.00000}},
    ["conifer_caltrops"]={{"relic_conifer_caltrops_distance",0,0,0.27250,0.52500,0.53750}},
    ["counter_helix"]={{"relic_counter_helix_damage",0,0,0.80000,1.00000,1.00000},{"relic_counter_helix_radius",0,0,0.18182,0.27273,0.36364}},
    ["curiosity"]={{"relic_curiosity_amp",0,0,0.65000,1.00000,1.00000},{"relic_curiosity_gain",0,0,0,1.00000,1.00000}},
    ["curse_whistle"]={{"relic_curse_whistle_lifesteal_pct",0,0,0.12500,0.25000,0.37500}},
    ["damathryx_belt"]={{"relic_damathryx_belt_heal",0,0,0.50000,1.00000,1.00000}},
    ["dancing_dragon"]={{"relic_dancing_dragon_cast_range",0,0,0.60000,0.70000,0.80000}},
    ["dark_rift_scythe"]={{"relic_dark_rift_scythe_growth",0,0,0.60714,0.81250,0.87500},{"relic_dark_rift_scythe_cleave",0,0,0.75000,1.00000,1.00000}},
    ["deadeye_flintlocks"]={{"relic_deadeye_flintlocks_bounce_strength",0,0,0.20000,0.30000,0.40000}},
    ["death_ward"]={{"relic_death_ward_damage",0,0,0.41667,0.66667,0.75000},{"relic_death_ward_duration",0,0,0.28571,0.42857,0.57143}},
    ["deploy_turrets"]={{"relic_deploy_turrets_turrets",0,0,0.52222,0.86667,0.91111},{"relic_deploy_turrets_damage",0,0,0.56818,0.58824,0.60976}},
    ["dezun_charm"]={{"relic_dezun_charm_barrier",0,0,0.60000,0.80000,1.00000}},
    ["dimensional_blade"]={{"relic_dimensional_blade_cleave_size",0,0,0.27302,0.46508,0.65714}},
    ["dirty_claws"]={{"relic_dirty_claws_stacks_applied",0,0,0.45000,0.80000,0.90000}},
    ["double_bubble"]={{"relic_double_bubble_bonus_charges",0,0.30000,0.50000,0.70000,0.90000}},
    ["dragon_shells"]={{"relic_dragon_shells_charges",0,0,1.00000,1.00000,1.00000}},
    ["drum_magazine"]={{"relic_drum_magazine_attack_speed",0,0,0.40000,0.60000,0.80000}},
    ["eldwurms_heart"]={{"relic_eldwurms_heart_duration",0,0,0.13333,0.20000,0.26667},{"relic_eldwurms_heart_splash",0,0,0.44805,0.63636,0.68182}},
    ["emberfall_gauntlets"]={{"relic_emberfall_gauntlets_attack_damage_burn_duration",0,0,0.34889,0.54000,0.57333}},
    ["engorgers_orb"]={{"relic_engorgers_orb_aoe_per_kill",0,0,1.00000,1.00000,1.00000}},
    ["executioners_whetstone"]={{"relic_executioners_whetstone_damage_per_creep",0,0,0.40000,0.80000,1.00000}},
    ["false_prophets_manuscripts"]={{"relic_false_prophets_manuscripts_damage_amp",0,0,0.33333,0.66667,1.00000}},
    ["fatal_bonds"]={{"relic_fatal_bonds_share",0,0,0.73333,1.00000,1.00000},{"relic_fatal_bonds_duration",0,0,0.25000,0.37500,0.50000}},
    ["fatespinners_threads"]={{"relic_fatespinners_threads_reflect_damage_pct",0,0.16667,0.33333,0.50000,0.66667}},
    ["fertile_wraps"]={{"relic_fertile_wraps_spawn_chance",0,0,0.15385,0.30769,0.46154}},
    ["fire_remnant"]={{"relic_fire_remnant_damage",0,0,0.80000,1.00000,1.00000},{"relic_fire_remnant_radius",0,0,0.80000,1.00000,1.00000}},
    ["flak_bombs"]={{"relic_flak_bombs_damage_pct_stun_duration",0,0,0.95000,1.00000,1.00000}},
    ["flux_repulsor"]={{"relic_flux_repulsor_push_damage_multiplier",0,0.39167,0.75000,0.87500,1.00000}},
    ["frenzied_whistle"]={{"relic_frenzied_whistle_charges",0,0,0.50000,1.00000,1.00000}},
    ["frogling_flippers"]={{"relic_frogling_flippers_damage_pct_per_strength_step",0,0,0.50000,1.00000,1.00000}},
    ["froglings"]={{"relic_froglings_damage",0,0,1.00000,1.00000,1.00000},{"relic_froglings_support",0,0,0.63600,0.86400,0.86400}},
    ["frostbite_skull"]={{"relic_frostbite_skull_slow",0,0,0.52083,0.75000,0.81250},{"relic_frostbite_skull_damage",0,0,0.47500,0.75000,0.87500}},
    ["frostbound_compass"]={{"relic_frostbound_compass_damage_distance",0,0,0.23923,0.35885,0.47846}},
    ["frosty_locket"]={{"relic_frosty_locket_damage",0,0,0.38462,0.76923,1.00000}},
    ["gatling_core"]={{"relic_gatling_core_attack_speed",0,0,0.75000,1.00000,1.00000},{"relic_gatling_core_stacks",0,0,0.70000,1.00000,1.00000}},
    ["gleaming_hammer"]={{"relic_gleaming_hammer_solar_guardian_pct",0,0,0.50000,1.00000,1.00000}},
    ["goblins_greed"]={{"relic_goblins_greed_gold",0,0,0.55000,0.80000,0.80000}},
    ["gorgons_gem"]={{"relic_gorgons_gem_mana_leech",0,0,0.66667,1.00000,1.00000}},
    ["gravediggers_cloak"]={{"relic_gravediggers_cloak_heal",0,0,0.50000,1.00000,1.00000}},
    ["gummy_vitamin"]={{"relic_gummy_vitamin_zombies",0,0,0,0.70000,0.80000},{"relic_gummy_vitamin_damage",0,0,0.62500,1.00000,1.00000}},
    ["healing_hammer"]={{"relic_healing_hammer_heal",0,0,0.66667,1.00000,1.00000},{"relic_healing_hammer_damage",0,0,0.50000,0.75000,1.00000}},
    ["healing_ward"]={{"relic_healing_ward_heal",0,0,0.37500,0.50000,0.62500},{"relic_healing_ward_radius",0,0,0.25000,0.37500,0.50000}},
    ["heavy_dice"]={{"relic_heavy_dice_chance",0,0,0.18154,0.28308,0.38462}},
    ["hexbloom_orchid"]={{"relic_hexbloom_orchid_chance",0,0,0.80000,1.00000,1.00000}},
    ["holy_persuasion"]={{"relic_holy_persuasion_health",0,0,1.00000,1.00000,1.00000},{"relic_holy_persuasion_speed",0,0,0.70000,0.75000,0.80000}},
    ["hypnotic_salts"]={{"relic_hypnotic_salts_duration_per_kill",0,0,0.62500,1.00000,1.00000}},
    ["imperators_regalia"]={{"relic_imperators_regalia_effectiveness",0,0,0.27692,0.36923,0.46154}},
    ["ishkafels_kaleidoscope"]={{"relic_ishkafels_kaleidoscope_slow",0,0,0.50000,1.00000,1.00000}},
    ["jaw_of_the_vile"]={{"relic_jaw_of_the_vile_lifesteal",0,0,0.38889,0.50000,0.61111},{"relic_jaw_of_the_vile_health",0,0,0.70000,0.75000,0.80000}},
    ["juxtapose"]={{"relic_juxtapose_illusions",0,0,0.23833,0.35000,0.46167},{"relic_juxtapose_damage",0,0,0.21500,0.34750,0.41000}},
    ["kazurai_katana"]={{"relic_kazurai_katana_bleed",0,0,0.75000,1.00000,1.00000}},
    ["kraken_shell"]={{"relic_kraken_shell_block",0,0,0.38500,0.51250,0.51500},{"relic_kraken_shell_fish",0,0,0.55000,1.00000,1.00000}},
    ["kraws_old_faithful"]={{"relic_kraws_old_faithful_slash",0,0,0.60000,0.65000,0.70000}},
    ["legion_standard"]={{"relic_legion_standard_scepter_bonus_damage",0,0,1.00000,1.00000,1.00000}},
    ["lifeline_chain"]={{"relic_lifeline_chain_barrier",0,0,0.21538,0.39231,0.56923}},
    ["lightning_hands"]={{"relic_lightning_hands_damage",0,0,0.47143,0.65714,0.70000},{"relic_lightning_hands_jumps",0,0,0.30159,0.59524,0.88889}},
    ["mark"]={{"relic_mark_crit",0,0,0.71429,1.00000,1.00000},{"relic_mark_stun_radius",0,0,0.53333,0.80000,0.90000}},
    ["medic_spring"]={{"relic_medic_spring_heal",0,0,0.50000,1.00000,1.00000}},
    ["meteoric_lodestone"]={{"relic_meteoric_lodestone_bonus_meteors",0,0,0.50000,1.00000,1.00000}},
    ["miasma_fang"]={{"relic_miasma_fang_magic_resist_reduction",0,0,0.45833,0.71429,0.83333}},
    ["miniature_igloo"]={{"relic_miniature_igloo_duration_heal",0,0,0.42857,0.85714,0.92857}},
    ["monkeys_paw"]={},
    ["moon_glaive"]={{"relic_moon_glaive_bounces",0,0,0.66667,1.00000,1.00000},{"relic_moon_glaive_falloff",0,0,0.15500,0.20000,0.24500}},
    ["moonlit_fletching"]={{"relic_moonlit_fletching_chance",0,0,0.50000,0.75000,1.00000}},
    ["moonstrider_saddle"]={{"relic_moonstrider_saddle_magic_resistance",0,0,0.40000,0.60000,0.80000}},
    ["napalm_array"]={{"relic_napalm_array_damage",0,0,0.25000,0.83333,0.91667}},
    ["nesting_urn"]={{"relic_nesting_urn_health_pct_damage_pct",0,0,0.01818,0.03636,0.05455}},
    ["nishai_totem"]={{"relic_nishai_totem_stun_damage",0,0,0.47980,0.63636,0.68182},{"relic_nishai_totem_launch_damage",0,0,0.62500,1.00000,1.00000}},
    ["nothl_sigil"]={{"relic_nothl_sigil_attack_speed_lifesteal",0,0,0.47500,0.60000,0.72500}},
    ["old_pebble"]={{"relic_old_pebble_defense",0,0,0.75000,1.00000,1.00000},{"relic_old_pebble_damage",0,0,0.75000,1.00000,1.00000}},
    ["overload"]={{"relic_overload_damage",0,0,0.80000,1.00000,1.00000},{"relic_overload_area",0,0,0.45000,0.66667,0.71667}},
    ["oyo_malt_draught"]={{"relic_oyo_malt_draught_threshold_status_resist",0,0,0.53500,0.70000,0.74000},{"relic_oyo_malt_draught_regen_speed",0,0,0.67500,0.90000,1.00000}},
    ["planeshifting_gauntlets"]={{"relic_planeshifting_gauntlets_attack_speed",0,0,0.37865,0.58187,0.75000}},
    ["pocket_mirror"]={{"relic_pocket_mirror_duration",0,0,0.33333,0.50000,0.66667}},
    ["porters_gauntlets"]={{"relic_porters_gauntlets_grab_radius_throw_range",0,0,0.41111,0.70000,0.82222}},
    ["prayer_beads"]={{"relic_prayer_beads_additional_heroes",0,0,1.00000,1.00000,1.00000}},
    ["proximity_mine"]={{"relic_proximity_mine_damage",0,0,0.72500,1.00000,1.00000},{"relic_proximity_mine_frequency",0,0,0.02000,0.04000,0.06000}},
    ["pulsar_explosion"]={{"relic_pulsar_explosion_break_of_dawn_duration",0,0,0.35000,0.60000,0.85000}},
    ["purification"]={{"relic_purification_damage",0,0,0.66667,1.00000,1.00000},{"relic_purification_radius",0,0,0.22222,0.33333,0.44444}},
    ["pyrebrand"]={{"relic_pyrebrand_damage",0,0,0.50000,1.00000,1.00000}},
    ["pyromancers_flint"]={{"relic_pyromancers_flint_efficacy_pct",0,0.22222,0.33333,0.44444,0.55556}},
    ["quantum_knuckles"]={{"relic_quantum_knuckles_int",0,0,0.50000,0.75000,1.00000}},
    ["rage_band"]={{"relic_rage_band_rage_attack_damage_pct",0,0,0.40000,0.60000,0.80000}},
    ["raging_rotor"]={{"relic_raging_rotor_frenzy_duration",0,0,0.33333,0.50000,0.66667}},
    ["rampage_paws"]={{"relic_rampage_paws_interval",0,0,0.19048,0.31579,0.47059}},
    ["red_mist_war_drum"]={{"relic_red_mist_war_drum_active_duration",0,0,0.54286,0.71429,0.78571}},
    ["resonant_uchigatana"]={{"relic_resonant_uchigatana_width",0,0,0.26370,0.52333,0.58286}},
    ["resounding_gong"]={{"relic_resounding_gong_duration_attack_speed_damage",0,0,0.28889,0.47778,0.66667}},
    ["restless_round"]={{"relic_restless_round_duration",0,0,0.70000,0.80000,0.90000}},
    ["revenant_charm"]={{"relic_revenant_charm_base_attack_time",0,0,1.00000,1.00000,1.00000}},
    ["reverberating_gloves"]={{"relic_reverberating_gloves_attack_speed_pct",0,0,0.50000,1.00000,1.00000}},
    ["rift_aid_kit"]={{"relic_rift_aid_kit_heal_pct",0,0,0.61538,0.92308,1.00000}},
    ["riftshadow_crystal"]={},
    ["rocket_rig"]={{"relic_rocket_rig_duration",0,0,0.33333,0.66667,1.00000}},
    ["royal_escort_sash"]={{"relic_royal_escort_sash_barrier_multiplier",0,0,0.14286,0.28571,0.42857}},
    ["runic_infusion"]={{"relic_runic_infusion_interval",0,0,0.16279,0.25000,0.35135},{"relic_runic_infusion_effectiveness",0,0,0.25000,0.35000,0.45000}},
    ["sanctified_shroud"]={{"relic_sanctified_shroud_evasion_pct",0,0,0.20000,0.26667,0.33333}},
    ["sawed_off_barrel"]={{"relic_sawed_off_barrel_multiplier_distance",0,0,0.25932,0.41846,0.57761}},
    ["scattering_prism"]={{"relic_scattering_prism_attacks_per_second",0,0,0.27273,0.36364,0.45455}},
    ["sea_legs"]={{"relic_sea_legs_power",0,0,0.53333,0.80000,1.00000}},
    ["seed_repeater"]={{"relic_seed_repeater_chance",0,0,0.37500,0.50000,0.62500}},
    ["serpent_locket"]={{"relic_serpent_locket_burst_damage_pct",0,0,0.75000,0.90000,1.00000}},
    ["shadow_wave"]={{"relic_shadow_wave_damage",0,0,0.80000,1.00000,1.00000},{"relic_shadow_wave_armor",0,0,0.45000,0.67500,0.90000}},
    ["shadowhawks_charm"]={{"relic_shadowhawks_charm_cooldown_reduction",0,0,0.50000,0.75000,1.00000}},
    ["sharp_shredders"]={{"relic_sharp_shredders_base_stacks",0,0,1.00000,1.00000,1.00000}},
    ["shopkeepers_favor"]={{"relic_shopkeepers_favor_rerolls",0,0,0.50000,1.00000,1.00000}},
    ["shukuchi"]={{"relic_shukuchi_damage",0,0,1.00000,1.00000,1.00000},{"relic_shukuchi_duration",0,0,0.37500,0.50000,0.62500}},
    ["side_gunner"]={{"relic_side_gunner_gunners",0,0,0,1.00000,1.00000},{"relic_side_gunner_fire_rate",0,0,1.00000,1.00000,1.00000}},
    ["smoldering_soul"]={{"relic_smoldering_soul_burn_power",0,0,0.66667,1.00000,1.00000}},
    ["solar_battery"]={{"relic_solar_battery_bonuses",0,0,0.30000,0.50000,0.70000}},
    ["solar_mirror"]={{"relic_solar_mirror_chill_damage_duration",0,0,0.22500,0.33750,0.45000}},
    ["spare_coil"]={{"relic_spare_coil_attack_rate",0,0,1.00000,1.00000,1.00000}},
    ["spectral_prowlers"]={{"relic_spectral_prowlers_speed",0,0,0.50000,0.60000,0.70000},{"relic_spectral_prowlers_damage",0,0,0.50000,0.65000,0.70000}},
    ["spiteblood_gland"]={{"relic_spiteblood_gland_plague_damage_pct",0,0,0.08000,0.12000,0.16000},{"relic_spiteblood_gland_health_loss_pct",0,0,0.06667,0.13333,0.20000}},
    ["splintered_bolt"]={{"relic_splintered_bolt_damage",0,0,0.50000,1.00000,1.00000}},
    ["spread_shooter"]={{"relic_spread_shooter_extra_targets",0,0,0.50000,1.00000,1.00000}},
    ["springstep_boots"]={{"relic_springstep_boots_fury_hits_duration",0,0,0.36667,0.55000,0.73333}},
    ["squirrel_scope"]={{"relic_squirrel_scope_spell_amp",0,0,0.50000,1.00000,1.00000}},
    ["starcallers_sight"]={{"relic_starcallers_sight_cast_range",0,0,0.43750,0.59375,0.62500}},
    ["stomping_metronome"]={{"relic_stomping_metronome_frogstomp_damage_pct",0,0,0.33333,0.66667,1.00000}},
    ["stonehall_gauntlet"]={{"relic_stonehall_gauntlet_chance",0,0,0.36000,0.48000,0.60000}},
    ["stormcrafters_armor"]={{"relic_stormcrafters_armor_invulnerability_knockback",0,0,0,0.87500,1.00000},{"relic_stormcrafters_armor_damage",0,0,0.54167,0.75000,0.83333}},
    ["strygwyrs_tooth"]={{"relic_strygwyrs_tooth_heal",0,0,1.00000,1.00000,1.00000},{"relic_strygwyrs_tooth_blood_rite",0,0,0.40976,0.58333,0.73529}},
    ["sugarsnaps"]={{"relic_sugarsnaps_movement_speed_duration",0,0,0.50000,0.83333,1.00000}},
    ["sun_beam"]={{"relic_sun_beam_damage",0,0,0.66667,1.00000,1.00000},{"relic_sun_beam_heal",0,0,0.40000,0.60000,0.80000}},
    ["sunbreeze_twine"]={{"relic_sunbreeze_twine_buff_duration",0,0,0.25000,0.37500,0.50000}},
    ["sunburst_quiver"]={{"relic_sunburst_quiver_charges",0,0,0.40000,0.60000,0.80000}},
    ["sunward_armor"]={{"relic_sunward_armor_counter_chance",0,0,0.58824,1.00000,1.00000}},
    ["supernova"]={{"relic_supernova_burn",0,0,0.62500,1.00000,1.00000},{"relic_supernova_egg",0,0,0.53333,0.80000,0.90000}},
    ["swan_song_score"]={{"relic_swan_song_score_explosion_pct",0,0,0.40000,0.60000,0.80000}},
    ["tag_team"]={{"relic_tag_team_slow",0,0,0.66667,0.83333,1.00000},{"relic_tag_team_damage",0,0,0.87500,1.00000,1.00000}},
    ["tailwind"]={{"relic_tailwind_speed",0,0,0.58333,0.75000,0.83333},{"relic_tailwind_duration",0,0,0.33333,0.50000,0.66667}},
    ["tempest_wraps"]={{"relic_tempest_wraps_cooldown_reduction",0,0,0.25000,0.37500,0.50000}},
    ["tether"]={{"relic_tether_speed_restore",0,0,0.64333,0.77333,0.77333},{"relic_tether_reach",0,0,0,0.52963,0.61481}},
    ["tiny_boat"]={{"relic_tiny_boat_factor",0,0,0.50000,0.75000,1.00000}},
    ["total_rebuke"]={{"relic_total_rebuke_bonus_knockback_distance",0,0,0.18000,0.32000,0.32000}},
    ["training_scope"]={{"relic_training_scope_captain_agility_gain",0,0,0.56250,0.88750,0.92083}},
    ["trample_hooves"]={{"relic_trample_hooves_damage",0,0,0.63333,0.85000,0.86667},{"relic_trample_hooves_distance",0,0,0.03429,0.05143,0.06857}},
    ["trick_hatchets"]={{"relic_trick_hatchets_radius_bonus_pct_axe_count",0,0,0.41030,0.93818,0.93818}},
    ["unicycle"]={{"relic_unicycle_damage",0,0,0.53333,0.55000,0.56667}},
    ["veil_of_avernus"]={{"relic_veil_of_avernus_barrier",0,0,0.45640,0.62500,0.67568},{"relic_veil_of_avernus_explosion",0,0,0.26157,0.36111,0.46065}},
    ["veilwalkers_shroud"]={{"relic_veilwalkers_shroud_extension",0,0,0.62500,1.00000,1.00000}},
    ["warped_saw"]={{"shredder_twisted_chakram_range",0,0,0.18000,0.25000,0.32000,true}},
    ["wheel_of_fortune"]={{"relic_wheel_of_fortune_crit_multiplier",0,0.25000,0.37500,0.50000,0.62500}},
    ["whirling_death"]={{"relic_whirling_death_damage",0,0,0.62500,0.87500,1.00000},{"relic_whirling_death_attributes",0,0,0.75000,1.00000,1.00000}},
    ["whirlwind_rig"]={{"relic_whirlwind_rig_whirling_death_pct",0,0,0.30769,0.61538,0.92308}},
    ["wild_raptors"]={{"relic_wild_raptors_hawks",0,0,0.50000,1.00000,1.00000},{"relic_wild_raptors_dive",0,0,0.83333,1.00000,1.00000}},
    ["wingmans_badge"]={{"relic_wingmans_badge_count",0,0,0.50000,1.00000,1.00000}},
    ["wisp_spirits"]={{"relic_wisp_spirits_count",0,0,0.66667,1.00000,1.00000},{"relic_wisp_spirits_damage",0,0,0.60500,0.75000,0.87500}},
    ["wizards_staff"]={{"relic_wizards_staff_empower_pct",0,0,0.80000,1.00000,1.00000},{"relic_wizards_staff_empower_duration",0,0,0.33333,0.50000,0.66667}},
}
-- Shared by NPC rolls and the shop. Never persist the counterfactual as B.branch.
local function normalize(id)
    return id:lower():gsub('^item_dark_carnival_affix_','')
end
local function without_self(b,key)
    if not (b.held and b.held[key]) then return b end
    -- One bias per inventory snapshot; cache only inputs independent of room needs.
    local memo=b.focus_without
    if not memo then memo={};b.focus_without=memo end
    if memo[key] then return memo[key] end
    local v={held={},affixes={},learned=b.focus_learned or {}}
    for k,x in pairs(b.held) do if k~=key and x then v.held[k]=x end end
    for _,raw in ipairs(b.affixes or {}) do
        if type(raw)=='string' and B.augment_relic(normalize(raw))~=key then
            v.affixes[#v.affixes+1]=raw
        end
    end
    -- Don't inherit a previous route selected because of this very relic.
    local result=B.build_bias(b.hero,v,nil)
    memo[key]=result
    return result
end
-- Some heroes have no configured build. Keep their actual relics available to
-- the scorer, without changing the normal hero profile or assigning a route.
function B.focus_bias(p)
    if p.bias then return p.bias end
    if not scope.ui.adaptive:Get() then return end
    local hero=(p.hero or scope.hero_key() or ''):gsub('_dc$','')
    local vec=B.run_vector()
    if p.focus_vec~=vec or not p.focus_bias or p.focus_bias.hero~=hero then
        p.focus_vec=vec
        p.focus_bias=B.build_bias(hero,vec,nil)
    end
    return p.focus_bias
end
function B.focus_evidence(p,key)
    local b=without_self(p.bias or {},key)
    local family=((B.relic_builds or {})[key] or {})[1] or 'neutral'
    local rank=b.meta and b.meta.relics and B.meta_rank({bias=b},key) or nil
    local support=math.min(3,math.max(0,(b.weights or {})[family] or 0))
    local tier=scope.TIER_POINTS[scope.SOUVENIR_TIER[key]] or 2
    local attack=p.attacker
    if b.focus then attack=b.focus=='attack' end
    local fit=0
    if family=='hit' or family=='speed' then fit=attack and 0.06 or -0.05
    elseif family=='magic' or family=='cooldown' then fit=attack and -0.03 or 0.06
    elseif family=='summon' and ((B.pve_profiles or {})[p.hero] or {})[1]=='summon' then fit=0.07 end
    if key=='kraken_shell' and B.kunkka_sabre and B.kunkka_sabre() then fit=fit+0.18 end
    local route=rank and (rank==1 and 0.23 or rank==2 and 0.15 or 0.08)*math.min(1,math.max(0,b.confidence or 0.55)) or 0
    local synergy=support*0.04+fit
    -- A/B/C/D are priors, not an eligibility list. A merely owned C/D is not a core.
    local core=rank==1 or support>=1.5 or (tier>=4 and fit>0)
    local focus=0
    if core and (tier>=3 or (rank==1 and support>=1)) then focus=0.12
    elseif (rank or support>=1) and tier>=3 then focus=0.06 end
    return family,rank,route,synergy,focus,tier,support
end
local by_affix={}
for key,rows in pairs(groups) do
    for _,row in ipairs(rows) do by_affix[row[1]]={key=key,row=row} end
end
function B.focus_marginal(key,id,rarity,n)
    local entry=by_affix[id]
    if not entry or entry.key~=key or not rarity or rarity<1 or rarity>5 then return nil end
    local x=entry.row[rarity+1]
    if not x or x<=0 then return nil end
    return x/(1+0.30*(n or 0)*x)
end
function B.focus_target(p,key,id,rarity)
    -- Ownership unlocks the effect, never a flat premium. No pool-size term here.
    local b=p and p.bias
    if not (b and b.held and b.held[key]) or B.skip_souvenir(key) then return 1 end
    local n=0
    for _,raw in ipairs(b.affixes or {}) do
        if type(raw)=='string' and normalize(raw)==id then n=n+1 end
    end
    local x=B.focus_marginal(key,id,rarity,n)
    if not x then return 1 end -- missing/unsupported: leave generic item valuation alone
    local family,rank,route,synergy,focus,tier,support=B.focus_evidence(p,key)
    local need=0
    if (family=='heal' or family=='tank') and p.pressure then need=0.12
    elseif family=='mana' and p.dry then need=0.10 end
    -- Gold base already prices the rarity. Only score incremental utility here.
    local premium=(tier-3)*0.075 + 0.65*route + synergy + 0.5*focus + need + (x-0.5)*0.28
    if tier<3 and not rank and support<1 and need==0 then premium=math.min(0,premium) end
    return 1+math.max(-0.24,math.min(0.33,premium))
end

function B.affix_fit(id,prof,v,host,rarity)
	local bias=prof and prof.bias
	if not id then return 1 end
	if not bias then
		local rel=B.augment_relic(normalize(id))
		if not (rel and prof) then return 1 end
		bias=B.focus_bias(prof)
		if not bias then return 1 end
		prof=setmetatable({bias=bias},{__index=prof})
	end
	local key=id:lower():gsub("^item_dark_carnival_affix_","")
	local kind=B.skill_axes[family(bias.hero,key)]
	local gain=0
	if kind then
		local attack=kind=="hit" or kind=="speed"
		if (attack and bias.focus=="attack") or (not attack and bias.focus=="spell") then gain=0.08 end
	end
	for prefix in pairs(bias.linked) do
		if key:sub(1,#prefix)==prefix then gain=0.28;break end
	end
	if bias.hero=="mirana" then
		if key:find("^mirana_leap_") then gain=gain+0.12 end
		if key:find("^mirana_celestial_") and bias.held and bias.held.sunburst_quiver then gain=0.28 end
	end
	local rel=B.augment_relic(key)
	if rel then gain=B.focus_target(prof,rel,key,rarity)-1
	elseif bias.meta and matches(key,bias.meta.prefix) then gain=math.max(gain,0.22*bias.confidence)+0.06*bias.confidence end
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
	local bias={}
	for k,value in pairs(prof.bias or B.build_bias(h,B.run_vector())) do bias[k]=value end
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
local function special(ab,key)
	if not Ability.GetLevelSpecialValueFor then return 0 end
	local ok,n=pcall(Ability.GetLevelSpecialValueFor,ab,key,math.max(0,(Ability.GetLevel(ab) or 1)-1))
	return ok and tonumber(n) or 0
end
local function spell_model(h,c)
	local route=c.prof.bias.meta
	if not route or not Ability.GetCooldownLength then return end
	local model={spells={}}
	for i=0,11 do
		local ab=NPC.GetAbilityByIndex(h,i)
		if ab and (Ability.GetLevel(ab) or 0)>0 and not Ability.IsHidden(ab) then
			local name=(Ability.GetName(ab) or ""):gsub("_dc$","")
			local cd=Ability.GetCooldownLength(ab) or 0
			if cd>=0.5 and cd<=300 and (not Ability.IsPassive or not Ability.IsPassive(ab)) then
				local row={name=name,cd=cd}
				if name=="ursa_enrage" then row.duration=special(ab,"duration")
				elseif name=="oracle_purifying_flames" then
					row.heal=special(ab,"total_heal_tooltip")
					if row.heal<=0 then row.heal=special(ab,"heal_per_second")*special(ab,"duration") end
				elseif name=="hoodwink_acorn_shot" then
					row.bounces=clamp(special(ab,"bounce_count"),0,12)
					row.scale=clamp(special(ab,"acorn_shot_damage_pct")/100,0,2)
				end
				model.spells[name]=row
				if name==route.prefix then model.main=name end
			end
		end
	end
	return model
end
local function metrics(h,c)
	local r=B.room
	if r and r.hero~=h then r=nil end
	local hp=math.max(1,Entity.GetMaxHealth(h) or 1)
	local armor=NPC.GetPhysicalArmorValue and NPC.GetPhysicalArmorValue(h,false) or 0
	local resist=NPC.GetMagicalArmorValue and NPC.GetMagicalArmorValue(h) or 0
	if resist>1 then resist=resist/100 end
	local seconds=math.max(1,r and r.seconds or 0)
	local pack=r and (r.foes or 0)/math.max(1,r.n) or 0
	return {kit=spell_model(h,c),reach=r and r.reach,samples=r and r.n or 0,group=pack>=15 and "wave20" or pack>=8 and "wave10" or "wave5",hp=hp,armor=armor,resist=clamp(resist,-0.5,0.9),atk=c.dmg or 0,aps=c.aps or 0,
		magic=(r and r.cast_dmg or 0)/seconds,incoming=(r and r.incoming or 0)/seconds,
		regen=NPC.GetHealthRegen and NPC.GetHealthRegen(h) or 0,cycle=r and r.mana_cycle or 0,
		mana=NPC.GetMaxMana(h) or 0}
end

local function stats(id)
	return items[id] and items[id].s or {}
end
local function mitigation(a) return 1-0.06*a/(1+0.06*abs(a)) end
-- Fallback expected hit multipliers for unseen cards. Use the actual
-- specials for equipped crits. Two different crits never multiply together.
local crits={item_greater_crit=1.375,item_lesser_crit=1.18}
local function output(m,c,s,proc,crit)
	local agi=(s.agi or 0)+(s.all or 0)
	local str=(s.str or 0)+(s.all or 0)
	local main=c.prof.primary
	local damage=m.atk+(s.damage or 0)+(main and ((s[main] or 0)+(s.all or 0)) or (str+agi+(s.int or 0)+(s.all or 0))*0.45)
	local aps=math.max(0,m.aps+((s.attack_speed or 0)+agi)/170)
	local casts=1/(1-clamp((s.cdr or 0)/100,-0.55,0.55))
	local phys=damage*aps*crit
	local spell=m.magic*(1+(s.spell_amp or 0)/100)*casts
	local seconds=0
	if m.reach and m.samples>=8 and s.attack_range then
		local bins=math.floor(s.attack_range/10)
		for bin,n in pairs(m.reach) do
			if bin>0 and bin<=bins then seconds=seconds+n
			elseif bin<=0 and bin>bins then seconds=seconds-n end
		end
		seconds=seconds*10/m.samples
	end
	local kit=m.kit and m.kit.spells
	local main=kit and kit[m.kit.main]
	local enrage=kit and kit.ursa_enrage
	local heal_spell=kit and kit.oracle_purifying_flames
	local nut=kit and kit.hoodwink_acorn_shot
	local shock=kit and kit.ursa_earthshock
	local acorn=nut and nut.scale>0 and (damage*nut.scale*crit+proc)*(1+(c.packs and nut.bounces or 0)) or nil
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
		reach_seconds=seconds,skill=main and main.name,casts=main and 60*casts/main.cd,
		enrage=enrage and enrage.duration>0 and math.min(60,60*casts*enrage.duration/enrage.cd) or nil,
		shock=shock and 60*casts/shock.cd,
		healing=heal_spell and heal_spell.heal>0 and heal_spell.heal*60*casts/heal_spell.cd or nil,
		acorn=acorn,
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
	local crit=crits[id] or 1
	local lost={}
	for _,old in ipairs(removed or {}) do
		for k,v in pairs(stats(old)) do delta[k]=(delta[k] or 0)-v end
		chain=chain-proc(old)
		lost[old]=true
	end
	for key,k in pairs(c.metrics.crits or {}) do
		if not lost[key] then crit=math.max(crit,k) end
	end
	return output(c.metrics,c,delta,math.max(0,chain),crit)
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
local boots={item_dc_boots_of_bearing="tranquil",item_boots_of_bearing="tranquil",
	item_guardian_greaves="arcane",item_treads_of_ermacor="treads",item_berserkers_sabatons="phase"}
function B.conflicting_boot(id,counts)
	local d=items[id]
	if not d or not d.boots then return false end
	local branch=B.owned_boot_branch(counts)
	if not branch then return false end
	return branch=="t3_done" or (boots[id] and boots[id]~=branch) or B.is_wrong_boot_sibling(id,branch,counts)
end
function B.adapt_route(c,st,boss)
	local h=Heroes.GetLocal()
	if not h or not c.prof.bias then return end
	local a=c.prof.bias
	c.metrics=metrics(h,c)
	c.metrics.crits={}
	for slot=0,5 do
		local it=NPC.GetItemByIndex(h,slot)
		local id=it and Ability.GetName(it)
		if crits[id] then
			local chance,scale=special(it,"crit_chance"),special(it,"crit_multiplier")
			c.metrics.crits[id]=chance>0 and scale>=100 and 1+math.min(chance,100)/100*(scale/100-1) or crits[id]
		end
	end
	for _,e in ipairs(st.equipped or {}) do
		c.metrics.chain=math.max(c.metrics.chain or 0,proc(e.name))
	end
	c.baseline=B.estimate(c,nil)
	c.boss_key=boss
	c.edges={}
	local function boost(id,value)
		if items[id] then add(c.edges,id,value) end
	end
	local rule=B.hero_routes[a.hero]
	if rule then
		-- Use observed attack damage only with reliable combat samples.
		-- It cannot unlock an unrelated route on a specialist.
		local attack=a.attack
		if c.share and not a.caster then attack=attack+clamp((c.share-attack)*0.28,-0.09,0.09) end
		if a.meta and a.hero=="kunkka" then
			if a.meta.prefix=="kunkka_tidebringer" then attack=math.max(attack,0.60)
			elseif attack<=0.65 then attack=math.min(attack,0.48) end
		end
		c.focus=attack>=0.54 and "attack" or "spell"
		c.targets={}
		local function prefer(id,weight)
			if not items[id] or B.purchase_block(id) or B.route_reject(id,a) then return end
			if B.conflicting_boot(id,st.counts) then return end
			c.targets[id]=true
			boost(id,weight)
		end
		if a.meta then
			local strength=a.confidence*(c.spike and 0.42 or c.hurt and 0.7 or 1)
			-- Late alternatives are useful when offered. They must not force a
			-- wave-clear build against a lone boss or occupy two slots for one upgrade.
			for i,id in ipairs(a.meta.items) do
				if i>3 and id=="item_bfury" and not c.packs and (st.counts.item_pers or 0)==0 then
					boost(id,0.10*strength)
				else
					prefer(id,(i<=3 and (0.79-i*0.07) or (0.53-i*0.045))*strength)
				end
			end
			if a.meta_index.item_dc_spell_prism then prefer("item_dc_quickening_charm",0.30*strength) end
			if c.round>=10 and (st.counts.item_wind_waker or 0)==0 then prefer("item_cyclone",0.28) end
			prefer(a.meta.boot,0.30*strength)
			if c.round<=3 then
				for _,id in ipairs(a.meta.opening) do
					if not B.purchase_block(id) and not B.conflicting_boot(id,st.counts) then
						c.preferred[id]=true
						boost(id,0.12*strength)
					end
				end
			end
		end
		for i,id in ipairs(rule.core) do
			if not (attack<0.5 and attack_only[id] and rule.weight>=0.40) then prefer(id,0.24-0.03*i) end
		end
		for i,id in ipairs(rule[c.focus]) do prefer(id,0.25-0.04*i) end
		if c.hurt or c.spike then prefer(rule.defense,0.32) end
		if (c.dry or c.baseline.mana<0) and attack<0.60 then prefer("item_octarine_core",0.26) end
		if a.caster and (a.weights.heal or 0)>0 then prefer("item_guardian_greaves",0.18) end
		if (a.weights.summon or 0)>0 and (c.role=="summon" or a.hero=="bex") then prefer("item_ristuls_devotion",0.19) end
		if a.held.frogling_flippers or a.held.pyrebrand then prefer("item_heart",0.24) end
		if a.held.raging_rotor then prefer("item_octarine_core",0.23) end
		if a.held.frosty_locket then prefer("item_dc_spell_prism",0.20) end
		if a.held.frenzied_whistle or a.held.imperators_regalia then prefer("item_berserkers_sabatons",0.23) end
		if a.conifer then prefer("item_treads_of_ermacor",0.20) end
		if a.held.flak_bombs and c.packs then prefer("item_mjollnir",0.22) end
		if a.held.moonstrider_saddle then prefer("item_mjollnir",0.18) end
	end
	for kind,n in pairs(a.weights) do
		for id in pairs(fits[kind] or {}) do boost(id,0.11*math.min(2,n)) end
	end
	for id,n in pairs(a.ties) do boost(id,0.055*math.min(2,n)) end
	for i,id in ipairs(a.core or {}) do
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
		if B.route_reject(id,a) or B.purchase_block(id) or B.conflicting_boot(id,st.counts) then
			c.edges[id],c.preferred[id]=nil,nil
		elseif v>=0.15 then c.preferred[id]=true end
	end
end

-- Tie-break already eligible offers. Never grant a new purchase permission
-- or count a consumed component as a lost utility item after an upgrade.
local utility={
	item_pipe="magic",item_crimson_guard="physical",
	item_mekansm="heal",item_guardian_greaves="heal",
	item_cyclone="escape",item_wind_waker="escape",item_force_staff="escape",item_hurricane_pike="escape",
	item_meteor_hammer="area",item_starforge="area",item_shivas_guard="area",item_maelstrom="area",item_mjollnir="area"
}
function B.coverage_gain(o,st,c,removed)
	if o.is_curse or o.aug_fit=="curse" or o.unknown_craft or o.is_ach_relic_part then return 0 end
	-- Already valued once per affix in augment_worth. Only count equipment utility here.
	local bonus=0
	local role=utility[o.item]
	if not role and #removed==0 then return bonus end
	local count={}
	for _,e in ipairs(st.equipped or {}) do
		local kind=utility[e.name]
		if kind then count[kind]=(count[kind] or 0)+1 end
	end
	local support=c.role=="support" or c.role=="shield"
	local function needed(kind)
		if kind=="magic" then return support and c.spells end
		if kind=="physical" then return support and c.packs and not c.spells end
		if kind=="heal" then return support end
		if kind=="escape" then return c.boss or c.hurt end
		if kind=="area" then return c.packs and not c.boss end
	end
	if role and not count[role] and needed(role) then bonus=bonus+0.05 end
	for _,id in ipairs(removed) do
		local kind=utility[id]
		if kind and kind~=role and count[kind] then
			count[kind]=count[kind]-1
			if count[kind]==0 and needed(kind) then bonus=bonus-0.08 end
		end
	end
	return clamp(bonus,-0.10,0.10)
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
	bonus=bonus+B.coverage_gain(o,st,c,removed)
	if c.dry and after.mana>before.mana then bonus=bonus+0.04 end
	bonus=bonus+clamp((after.reach_seconds or 0)*0.024,-0.09,0.12)
	if after.enrage then bonus=bonus+clamp((after.enrage-before.enrage)/40,-0.08,0.10) end
	if after.shock then bonus=bonus+clamp((after.shock-before.shock)*0.025,-0.06,0.08) end
	if after.healing then bonus=bonus+clamp((after.healing-before.healing)/math.max(100,before.healing)*0.35,-0.09,0.12) end
	if after.acorn then bonus=bonus+clamp((after.acorn-before.acorn)/math.max(50,before.acorn)*0.25,-0.09,0.12) end
	local edge=c.edges[id] or 0
	if c.targets and not c.targets[id] and not o.is_upgrade and not o.pinned and not B.wanted(id)
		and (c.focus=="spell" and attack_only[id] or c.focus=="attack" and spells_only[id]) then
		edge=math.min(0,edge)-0.09
	end
	local row,total=c.history and c.history[id],c.history and c.history.total
	if row and total and row[1]>=8 and total[1]>=16 then
		local prior=total[2]/total[1]
		edge=edge+clamp((row[2]-prior*row[1])/(row[1]+24),-0.06,0.06)
	end
	if c.hurt and ehp<=0 then edge=edge*0.55 end

	if not o.order then
		o.projection=after
		o.per1000=(after[group]-before[group])*1000/math.max(1,o.cost or 0)
	end
	return value*(1+clamp(edge+bonus,-0.09,0.55))
end
end
