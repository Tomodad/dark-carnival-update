return function(scope)
local Config = scope.Config
local B, use, stats_view, hero_profile = scope.B, scope.use, scope.stats_view, scope.hero_profile
local augment_worth, ITEM_DATA, inventory_state, each_child = scope.augment_worth, scope.ITEM_DATA, scope.inventory_state, scope.each_child
local text_of, item_by_title, image_src, upper = scope.text_of, scope.item_by_title, scope.image_src, scope.upper
local S, hero_key, is_caster, STATS = scope.S, scope.hero_key, scope.is_caster, scope.STATS
local ACH, SOUVENIR_TIER, TIER_POINTS, OPTION_TITLES = scope.ACH, scope.SOUVENIR_TIER, scope.TIER_POINTS, scope.OPTION_TITLES
local item_title, find, measure, fill = scope.item_title, scope.find, scope.measure, scope.fill
local font, GOLD, glow, frame_rect = scope.font, scope.GOLD, scope.glow, scope.frame_rect
local bounds = scope.bounds

--#region Event NPCs
-- Cached live augment-board summary for board-aware Event NPC choices (Ditto, Doozy, AugmentSmith, AugmentTuner, ScrollDealer).
function B.npc_board_summary()
	local t = os.clock()
	local c = B._npc_board_c
	local hero = Heroes.GetLocal()
	if c and c.hero==hero and c.changed==B.socket_changed_at and t<c.until_t then return c.board end
	local aug_lib = B.AUG or use("assets.dc_augments")
	B.AUG = aug_lib
	local v = stats_view()
	local prof = hero_profile(v)
	local view = B.read_grid and B.read_grid(true) or B._last_grid_snap
	local by_item,_,counts,ids = aug_lib.read_affix_manager(B.game_mode())
	view=aug_lib.charge_grid(hero,counts,by_item,ids,view)
	local board = aug_lib.board_summary(hero, view, {
		affix_by_item = by_item,
		keep_score = B.keep_score,
		eval_worth = augment_worth,
		item_data = ITEM_DATA,
		prof = prof,
		v = v,
		state = inventory_state(prof, v,false),
	})
	B._npc_board_c = {until_t = t + 0.5, board = board,hero=hero,changed=B.socket_changed_at}
	return board
end

-- Find an EventOption card representing a specific inventory item (used by Ditto, AugmentSmith, AugmentTuner item pickers).
function B.find_item_option_card(panel, want_item)
	if not (panel and want_item and want_item ~= "") then return nil end
	local want_short = want_item:gsub("^item_", ""):lower()
	local found = nil
	each_child(panel, function(p)
		if found or not p:IsVisible() then return false end
		local id = p:GetID() or ""
		if not id:match("^EventOption%d+$") then return end
		local matched = false
		each_child(p, function(c)
			if matched or not c:IsVisible() then return false end
			local txt = text_of(c)
			if txt and txt ~= "" then
				local by_t = item_by_title(txt)
				if by_t == want_item then matched = true; return false end
			end
			if c:GetPanelType() == "Image" then
				local src = image_src(c)
				if type(src) == "string" and src:lower():find(want_short, 1, true) then
					matched = true; return false
				end
			end
		end)
		if matched then found = p; return false end
		return false
	end)
	return found
end

-- Splashy uses the same translated title for six different exchanges.
function B.splashy_trade(blob)
	local s=upper(tostring(blob or ""):gsub("<[^>]+>"," "):gsub("–","-"):gsub("−","-"):gsub("—","-"):gsub(" "," "):gsub(" "," "))
	local plunge=s:find("PLUNGE",1,true) or s:find("ПОГРУЖ",1,true)
	if not (plunge or s:find("%f[%a]SPLASH%f[%A]") or s:find("ВСПЛЕСК",1,true)) then return end
	s=s:gsub("ПОТЕРЯТЬ%s+","-"):gsub("LOSE%s+","-"):gsub("GAIN%s+","+")
		:gsub("([^%s:]+)%s*:%s*([%+%-]%s*%d+)","%2 %1"):gsub("(%d)%s+К%s+","%1 ")
	local gain,loss,plus,minus
	for sign,num,word in s:gmatch("([%+%-])%s*(%d+)%s*([^%s,%.;:]+)") do
		local key
		if word=="STR" or word=="STRENGTH" or word:find("^СИЛ") then key="str"
		elseif word=="AGI" or word=="AGILITY" or word:find("^ЛОВКОСТ") then key="agi"
		elseif word=="INT" or word:find("^INTELL") or word:find("^ИНТЕЛЛЕКТ") then key="int" end
		if not key then return true end
		if sign=="+" and not gain then gain,plus=key,tonumber(num)
		elseif sign=="-" and not loss then loss,minus=key,tonumber(num)
		else return true end
	end
	return true,gain,loss,not plunge and plus==10 and minus==5
end

function B.block_auto_affix(name,host)
	local n = tostring(name or ""):lower()
	return (B.AUG or use("assets.dc_augments")).curse_id(n)
		or B.inactive_affix(n,host)
		or n:find("glass_cannon",1,true) ~= nil or n:find("tiny_shrink",1,true) ~= nil
		or n:match("splashy_plunge_%a+_str$") ~= nil or n:match("splashy_splash_%a+_str$") ~= nil
end

function B.block_auto_card(aug,host)
	if not aug then return false end
	if (B.AUG or use("assets.dc_augments")).classify(aug)=="curse" then return true end
	local ab = tostring(aug.ability or "")
	if B.block_auto_affix(ab,host) then return true end
	local swap,_,loss = B.splashy_trade((aug.title or "") .. " " .. table.concat(aug.lines or {}, " "))
	if swap then return not loss or loss == "str" end
	return false
end

function B.pick_splashy_card(panel, hero)
	if not (panel and hero and Hero and Hero.GetPrimaryAttribute) then return nil end
	local ok_a, pa = pcall(Hero.GetPrimaryAttribute, hero)
	if not (ok_a and type(pa) == "number") then return nil end
	-- 0=STR, 1=AGI, 2=INT (skip Universal=3: losing any stat hurts universal damage)
	if pa < 0 or pa > 2 then return nil end
	local want = ({"str","agi","int"})[pa+1]
	local best = nil
	each_child(panel, function(p)
		if best or not p:IsVisible() then return false end
		local id = p:GetID() or ""
		if not id:match("^EventOption%d+$") then return end
		local blob = ""
		each_child(p, function(c)
			if not c:IsVisible() then return false end
			local t = text_of(c)
			if t and t ~= "" then blob = blob .. " " .. t end
		end)
		local swap,gain,loss,small = B.splashy_trade(blob)
		if swap and small and gain == want and loss and loss ~= "str" and loss ~= gain then best = p end
		return false
	end)
	return best
end

local function npc_choice(npc)
	local short = npc:gsub("^npc_dota_dark_carnival_funhouse_event_npc_", "")
	local hero = Heroes.GetLocal()
	local hints = S.npc_hint
	local aug_lib = B.AUG or use("assets.dc_augments")
	B.AUG = aug_lib
	local v = stats_view()
	local diff = B.match_difficulty and B.match_difficulty() or 1
	local board = B.npc_board_summary()
	local dec_key, want_item, safe_dismiss = aug_lib.npc_decision(short, hero, hero_key(), diff, is_caster(), board, v)
	if safe_dismiss then
		return hints[short] or "", nil, nil, true
	end
	if dec_key then
		local h = hints[short]
		if short == "doozy" then
			h = dec_key == "doozy_item_extra_charge" and (S.npc_hint.doozy_charge or "+1 Item Charge") or hints.doozy
		elseif short == "tonko" then
			h = dec_key == "tonko_aoe_bonus" and hints.tonko_caster or (dec_key == "tonko_cooldown_reduction" and hints.tonko_other or hints.tubby_ranged)
		elseif short == "zappy" then
			h = dec_key == "zappy_spell_amp" and hints.zappy_caster or (dec_key == "zappy_magic_resistance" and hints.zappy_other or hints.tubby_ranged)
		elseif short == "tubby" then
			h = dec_key == "tubby_grow" and hints.tubby_melee or hints.tubby_ranged
		end
		return h, dec_key, want_item, false
	end
	local keys = {
		ogre_magi = "ogre_magi_random_gold", egg_keeper = "egg_keeper_take_egg",
		rubick = "rubick_buy_item_dark_carnival_tome_of_aghanim",
	}
	return hints[short], keys[short], nil, false
end

-- Non-Chinese compatibility only. All Chinese souvenir keys come from DC_ZH.
local SOUVENIR_BY_TITLE = {


    ["UNICYCLE"]="unicycle", ["МОНОЦИКЛ"]="unicycle", ["ВЕЛОСИПЕД"]="unicycle",
	["BLOCK OF CHEESE"] = "block_of_cheese",
	["БЛОК СЫРА"] = "block_of_cheese",
	["СЫРНЫЙ БЛОК"] = "block_of_cheese",
	["FLIGHTLESS TACHI"] = "kazurai_katana",
	["PHOENIX ASH"] = "supernova",
	["ПЕПЕЛ ФЕНИКСА"] = "supernova",
	["PYREBRAND"] = "pyrebrand",
}

-- Prefer the internal item name from the dedicated souvenir icon.
local function card_souvenir(card,prof,v)
	local has_picture, relic, icon_relic, details = false, nil, nil, nil
	local icon_type, icon_item, icon_src
	local labels = {}
	each_child(card, function(p)
		if not p:IsVisible() then return false end
		local id, pt = p:GetID(), p:GetPanelType()
		if id == "EventOptionSouvenirImage" then
			has_picture = true
			icon_type = pt
			icon_item = scope.panel_item(p)
			icon_src = image_src(p)
			icon_relic = icon_item and icon_item:match("^item_dark_carnival_relic_([%w_]+)$")
			if not icon_relic and type(icon_src) == "string" then
				local stem = icon_src:lower():match("dark_carnival_relic_([%w_]+)")
				icon_relic = stem and stem:gsub("_png$", "")
			end
		end
		if pt == "DOTADarkCarnivalAugmentDetails" then
			details = details or {}
			details[#details+1] = p
			return false
		end
		if relic then return end
		local text = text_of(p)
		if type(text) ~= "string" then return end
		local clean = text:gsub("\194\160", " "):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then return end
		if #labels < 4 and #clean <= 160 then labels[#labels+1] = clean:gsub("%c", " ") end
		local item = item_by_title(clean)
		relic = scope.DC_ZH.souvenir(clean) or SOUVENIR_BY_TITLE[upper(clean)] or (item and item:match("^item_dark_carnival_relic_([%w_]+)$"))
	end)
	if not has_picture then return nil, "souvenir image missing" end
	relic = icon_relic or relic
	if not relic then
		return nil, string.format("unrecognized souvenir title or image [type=%s item=%s src=%s labels=%s]",
			tostring(icon_type), tostring(icon_item), tostring(icon_src):sub(1,180), table.concat(labels, " | "))
	end
	if B.skip_souvenir(relic) then return nil, "excluded:" .. relic end
	local fit=B.souvenir_fit(relic,prof)
	if fit<=0 then return nil, "incompatible:" .. relic end
	local extra=0
	if details then
		local host="item_dark_carnival_relic_"..relic
		for _,p in ipairs(details) do
			local aug=scope.read_augment(p)
			if aug then
				if B.block_auto_card(aug,host) then return nil, "blocked augment:" .. relic end
				local w=augment_worth(aug,host,prof,v)
				if w<0 then return nil, "negative augment value:" .. relic end
				extra=extra+w/1000
			end
		end
	end
	return relic,fit,math.min(1.25,extra)
end

local function souvenir_stats(v, relic)
	if not v then return nil end
	local kind = scope.dialog and STATS.npc_kind(scope.dialog.npc)
	local o = (kind and v.dialogs[kind] or {})[relic] or (v.dialogs.DoorPrize or {})[relic]
	local held = v.souvenirs[relic]
	local st = {wr = held and held.wr, runs = held and held.n or 0, pick = o and o.offered >= 3 and o.pick_rate or nil}
	if st.runs < 2 and not st.pick then return nil end
	return st
end

-- Crumpy rolls an augment for a random owned souvenir. Compare the whole
-- pool, and never turn a trade, random reward or a Leave button into an upgrade.
-- Strictly match reward labels, never explanatory text or an affix tooltip.
local reward_titles={
    ["传奇纪念品强化"]=5,["稀有纪念品强化"]=3,
    ["LEGENDARY SOUVENIR AUGMENT"]=5,["ЛЕГЕНДАРНАЯ ПРИМОЧКА ДЛЯ СУВЕНИРА"]=5,
    ["RARE SOUVENIR AUGMENT"]=3,["РЕДКАЯ ПРИМОЧКА ДЛЯ СУВЕНИРА"]=3,
}
local function reward_kind(card,dealer)
    local rarity,blocked
    if card:HasClass("Disabled") or card:HasClass("CannotAfford") then blocked="unavailable" end
    if dealer then
        local title_seen,other_title,fallback,mixed
        each_child(card,function(p)
            if not p:IsVisible() then return false end
            local id=(p:GetID() or ""):lower()
            local pt=(p:GetPanelType() or ""):lower()
            if id:find("desc",1,true) or id:find("tooltip",1,true) or id:find("detail",1,true)
                or pt:find("detail",1,true) or pt:find("tooltip",1,true) then return false end
            local t=text_of(p)
            if type(t)~="string" or t=="" then return end
            local name=upper(t:gsub("<[^>]+>",""):gsub("\194\160"," "):gsub("　"," "):gsub("%s+"," "):match("^%s*(.-)%s*$"))
            if name=="" then return end
            if name:find("^TRADE YOUR ") or name:find("^ЗАМЕНИТЬ ") or name:find("^用你的.-交换") then blocked="trade" end
            if name=="随机获得一个纪念品" or name=="RECEIVE A RANDOM SOUVENIR" or name=="离开" or name=="LEAVE" then blocked="other" end
            local tier=reward_titles[name]
            if id:find("title",1,true) then
                title_seen=true
                if not tier then other_title=true end
                if tier and rarity and tier~=rarity then blocked="ambiguous" end
                rarity=tier or rarity
            elseif tier then
                if fallback and tier~=fallback then mixed=true end
                fallback=tier
            end
        end)
        if not title_seen then
            rarity=fallback
            if mixed then blocked="ambiguous" end
        elseif rarity and other_title then blocked="ambiguous" end
    end
    return rarity,blocked
end
local function reward_label(r)
    return r==5 and "legendary" or r==3 and "rare" or "?"
end
local function trace_pick(npc,rows)
    -- Only called on a real pick attempt; the per-frame hint never logs.
    local d=scope.dialog
    local sig=table.concat(rows,"|")
    if d and d.sv_trace_sig==sig then return end
    if d then d.sv_trace_sig=sig end
    local prefix="[DC-Souvenir] "..tostring(npc).." id="..tostring(d and d.entindex).." "
    for _,row in ipairs(rows) do
        pcall(function() Log.Write(prefix..row:gsub("%c"," ")) end)
    end
end


-- Guide sha256 c9c3c3df568c788f43cc0d30e8b34d23f6082c31a53a0eaccab38711c450f0ec: {socket id, rare, legendary}; {} = no listed augment.
local sv_guide={
    ["adepts_talon"]={{"relic_adepts_talon_lifesteal",0.60000,1.00000}},
    ["admirals_cutlass"]={{"relic_admirals_cutlass_damage_cleave",0.53704,0.80952},{"relic_admirals_cutlass_cleave_size",0.25220,0.50440}},
    ["aether_echoes"]={{"relic_aether_echoes_remnant_effectiveness_pct",0.28571,0.57143}},
    ["aggrons_lucky_tibia"]={{"relic_aggrons_lucky_tibia_chance",0.28000,0.68000}},
    ["arcane_bolt"]={{"relic_arcane_bolt_damage",0.43333,0.56667},{"relic_arcane_bolt_cooldown",0.16279,0.35135}},
    ["arctic_coat"]={{"relic_arctic_coat_range_speed",0.50000,1.00000}},
    ["attunement_core"]={{"relic_attunement_core_duration_AbilityCooldown",0.36525,0.56818}},
    ["autocannon"]={{"relic_autocannon_interval",0.33333,1.00000}},
    ["aviators_radio"]={{"relic_aviators_radio_power",0.40000,0.66667}},
    ["bandits_net"]={{"relic_bandits_net_duration_interval",0.14875,0.29693}},
    ["barbed_plate"]={{"relic_barbed_plate_damage",0.80000,1.00000}},
    ["bear_scouts_sash"]={{"relic_bear_scouts_sash_cub_swipes_modifier",0.57143,1.00000}},
    ["behemoths_sinew"]={{"relic_behemoths_sinew_damage_per_marked_kill",0.87500,1.00000}},
    ["berserkers_blood"]={{"relic_berserkers_blood_burn",0.75000,1.00000},{"relic_berserkers_blood_regen",0.75000,1.00000}},
    ["berserkers_kit"]={{"relic_berserkers_kit_rage_effect_pct",0.50000,1.00000}},
    ["blade_dance"]={{"relic_blade_dance_chance",0.32000,0.48000},{"relic_blade_dance_swiftslash",0.33140,0.62568}},
    ["bladed_fletchettes"]={{"relic_bladed_fletchettes_attack_damage_pct",0.50000,0.78571}},
    ["blastfire_wraith"]={{"relic_blastfire_wraith_num_attacks",0.50000,1.00000}},
    ["bloated_bilesac"]={{"relic_bloated_bilesac_impact_pct",0.30000,0.65000}},
    ["bloody_stew"]={{"relic_bloody_stew_ally_heal_pct",0.28333,0.56667}},
    ["bombastic_ordnance"]={{"relic_bombastic_ordnance_aoe",0.40000,0.80000}},
    ["bone_guard"]={{"relic_bone_guard_warriors",1.00000,1.00000},{"relic_bone_guard_archers",1.00000,1.00000}},
    ["boomstick"]={{"relic_boomstick_explosion_damage_pct",0.50000,0.83333}},
    ["bottomless_gullet"]={{"relic_bottomless_gullet_strength_per_kill_barrier_strength_multiplier",0.42857,1.00000}},
    ["brightest_core"]={{"relic_brightest_core_fireballs",0.28571,0.57143}},
    ["bristleback"]={{"relic_bristleback_reduction",0.25000,0.65000},{"relic_bristleback_quills",0.77500,1.00000}},
    ["bronze_legion_emblem"]={{"relic_bronze_legion_emblem_strikes",0.25556,0.61429}},
    ["captains_wheel"]={{"relic_captains_wheel_duration",0.33333,1.00000}},
    ["caustic_finale"]={{"relic_caustic_finale_damage",0.25000,0.75000},{"relic_caustic_finale_radius",0.25000,0.50000}},
    ["celestial_saddle"]={{"relic_celestial_saddle_solar_bind_duration",0.37500,0.62500}},
    ["chaotic_sacrifice"]={{"relic_chaotic_sacrifice_golem_health",1.00000,1.00000},{"relic_chaotic_sacrifice_golem_damage",0.75000,1.00000}},
    ["chilling_cane"]={{"relic_chilling_cane_mana_damage",0.50000,1.00000}},
    ["claddish_cutlass"]={{"relic_claddish_cutlass_speed_stacks",0.50000,1.00000}},
    ["clasureme_cloak"]={{"relic_clasureme_cloak_chance",0.22424,0.63636}},
    ["cluster_charge"]={{"relic_cluster_charge_bombs",0.50000,1.00000}},
    ["colosseum"]={{"relic_colosseum_ring_count",0.18000,0.32000}},
    ["commanders_warhorn"]={{"relic_commanders_warhorn_troopers",0.66667,1.00000}},
    ["conifer_caltrops"]={{"relic_conifer_caltrops_distance",0.27250,0.53750}},
    ["counter_helix"]={{"relic_counter_helix_damage",0.80000,1.00000},{"relic_counter_helix_radius",0.18182,0.36364}},
    ["curiosity"]={{"relic_curiosity_amp",0.65000,1.00000},{"relic_curiosity_gain",0.00000,1.00000}},
    ["curse_whistle"]={{"relic_curse_whistle_lifesteal_pct",0.12500,0.37500}},
    ["damathryx_belt"]={{"relic_damathryx_belt_heal",0.50000,1.00000}},
    ["dancing_dragon"]={{"relic_dancing_dragon_cast_range",0.60000,0.80000}},
    ["dark_rift_scythe"]={{"relic_dark_rift_scythe_growth",0.60714,0.87500},{"relic_dark_rift_scythe_cleave",0.75000,1.00000}},
    ["deadeye_flintlocks"]={{"relic_deadeye_flintlocks_bounce_strength",0.20000,0.40000}},
    ["death_ward"]={{"relic_death_ward_damage",0.41667,0.75000},{"relic_death_ward_duration",0.28571,0.57143}},
    ["deploy_turrets"]={{"relic_deploy_turrets_turrets",0.52222,0.91111},{"relic_deploy_turrets_damage",0.56818,0.60976}},
    ["dezun_charm"]={{"relic_dezun_charm_barrier",0.60000,1.00000}},
    ["dimensional_blade"]={{"relic_dimensional_blade_cleave_size",0.27302,0.65714}},
    ["dirty_claws"]={{"relic_dirty_claws_stacks_applied",0.45000,0.90000}},
    ["double_bubble"]={{"relic_double_bubble_bonus_charges",0.50000,0.90000}},
    ["dragon_shells"]={{"relic_dragon_shells_charges",1.00000,1.00000}},
    ["drum_magazine"]={{"relic_drum_magazine_attack_speed",0.40000,0.80000}},
    ["eldwurms_heart"]={{"relic_eldwurms_heart_duration",0.13333,0.26667},{"relic_eldwurms_heart_splash",0.44805,0.68182}},
    ["emberfall_gauntlets"]={{"relic_emberfall_gauntlets_attack_damage_burn_duration",0.34889,0.57333}},
    ["engorgers_orb"]={{"relic_engorgers_orb_aoe_per_kill",1.00000,1.00000}},
    ["executioners_whetstone"]={{"relic_executioners_whetstone_damage_per_creep",0.40000,1.00000}},
    ["false_prophets_manuscripts"]={{"relic_false_prophets_manuscripts_damage_amp",0.33333,1.00000}},
    ["fatal_bonds"]={{"relic_fatal_bonds_share",0.73333,1.00000},{"relic_fatal_bonds_duration",0.25000,0.50000}},
    ["fatespinners_threads"]={{"relic_fatespinners_threads_reflect_damage_pct",0.33333,0.66667}},
    ["fertile_wraps"]={{"relic_fertile_wraps_spawn_chance",0.15385,0.46154}},
    ["fire_remnant"]={{"relic_fire_remnant_damage",0.80000,1.00000},{"relic_fire_remnant_radius",0.80000,1.00000}},
    ["flak_bombs"]={{"relic_flak_bombs_damage_pct_stun_duration",0.95000,1.00000}},
    ["flux_repulsor"]={{"relic_flux_repulsor_push_damage_multiplier",0.75000,1.00000}},
    ["frenzied_whistle"]={{"relic_frenzied_whistle_charges",0.50000,1.00000}},
    ["frogling_flippers"]={{"relic_frogling_flippers_damage_pct_per_strength_step",0.50000,1.00000}},
    ["froglings"]={{"relic_froglings_damage",1.00000,1.00000},{"relic_froglings_support",0.63600,0.86400}},
    ["frostbite_skull"]={{"relic_frostbite_skull_slow",0.52083,0.81250},{"relic_frostbite_skull_damage",0.47500,0.87500}},
    ["frostbound_compass"]={{"relic_frostbound_compass_damage_distance",0.23923,0.47846}},
    ["frosty_locket"]={{"relic_frosty_locket_damage",0.38462,1.00000}},
    ["gatling_core"]={{"relic_gatling_core_attack_speed",0.75000,1.00000},{"relic_gatling_core_stacks",0.70000,1.00000}},
    ["gleaming_hammer"]={{"relic_gleaming_hammer_solar_guardian_pct",0.50000,1.00000}},
    ["goblins_greed"]={{"relic_goblins_greed_gold",0.55000,0.80000}},
    ["gorgons_gem"]={{"relic_gorgons_gem_mana_leech",0.66667,1.00000}},
    ["gravediggers_cloak"]={{"relic_gravediggers_cloak_heal",0.50000,1.00000}},
    ["gummy_vitamin"]={{"relic_gummy_vitamin_zombies",0.00000,0.80000},{"relic_gummy_vitamin_damage",0.62500,1.00000}},
    ["healing_hammer"]={{"relic_healing_hammer_heal",0.66667,1.00000},{"relic_healing_hammer_damage",0.50000,1.00000}},
    ["healing_ward"]={{"relic_healing_ward_heal",0.37500,0.62500},{"relic_healing_ward_radius",0.25000,0.50000}},
    ["heavy_dice"]={{"relic_heavy_dice_chance",0.18154,0.38462}},
    ["hexbloom_orchid"]={{"relic_hexbloom_orchid_chance",0.80000,1.00000}},
    ["holy_persuasion"]={{"relic_holy_persuasion_health",1.00000,1.00000},{"relic_holy_persuasion_speed",0.70000,0.80000}},
    ["hypnotic_salts"]={{"relic_hypnotic_salts_duration_per_kill",0.62500,1.00000}},
    ["imperators_regalia"]={{"relic_imperators_regalia_effectiveness",0.27692,0.46154}},
    ["ishkafels_kaleidoscope"]={{"relic_ishkafels_kaleidoscope_slow",0.50000,1.00000}},
    ["jaw_of_the_vile"]={{"relic_jaw_of_the_vile_lifesteal",0.38889,0.61111},{"relic_jaw_of_the_vile_health",0.70000,0.80000}},
    ["juxtapose"]={{"relic_juxtapose_illusions",0.23833,0.46167},{"relic_juxtapose_damage",0.21500,0.41000}},
    ["kazurai_katana"]={{"relic_kazurai_katana_bleed",0.75000,1.00000}},
    ["kraken_shell"]={{"relic_kraken_shell_block",0.38500,0.51500},{"relic_kraken_shell_fish",0.55000,1.00000}},
    ["kraws_old_faithful"]={{"relic_kraws_old_faithful_slash",0.60000,0.70000}},
    ["legion_standard"]={{"relic_legion_standard_scepter_bonus_damage",1.00000,1.00000}},
    ["lifeline_chain"]={{"relic_lifeline_chain_barrier",0.21538,0.56923}},
    ["lightning_hands"]={{"relic_lightning_hands_damage",0.47143,0.70000},{"relic_lightning_hands_jumps",0.30159,0.88889}},
    ["mark"]={{"relic_mark_crit",0.71429,1.00000},{"relic_mark_stun_radius",0.53333,0.90000}},
    ["medic_spring"]={{"relic_medic_spring_heal",0.50000,1.00000}},
    ["meteoric_lodestone"]={{"relic_meteoric_lodestone_bonus_meteors",0.50000,1.00000}},
    ["miasma_fang"]={{"relic_miasma_fang_magic_resist_reduction",0.45833,0.83333}},
    ["miniature_igloo"]={{"relic_miniature_igloo_duration_heal",0.42857,0.92857}},
    ["monkeys_paw"]={},
    ["moon_glaive"]={{"relic_moon_glaive_bounces",0.66667,1.00000},{"relic_moon_glaive_falloff",0.15500,0.24500}},
    ["moonlit_fletching"]={{"relic_moonlit_fletching_chance",0.50000,1.00000}},
    ["moonstrider_saddle"]={{"relic_moonstrider_saddle_magic_resistance",0.40000,0.80000}},
    ["napalm_array"]={{"relic_napalm_array_damage",0.25000,0.91667}},
    ["nesting_urn"]={{"relic_nesting_urn_health_pct_damage_pct",0.01818,0.05455}},
    ["nishai_totem"]={{"relic_nishai_totem_stun_damage",0.47980,0.68182},{"relic_nishai_totem_launch_damage",0.62500,1.00000}},
    ["nothl_sigil"]={{"relic_nothl_sigil_attack_speed_lifesteal",0.47500,0.72500}},
    ["old_pebble"]={{"relic_old_pebble_defense",0.75000,1.00000},{"relic_old_pebble_damage",0.75000,1.00000}},
    ["overload"]={{"relic_overload_damage",0.80000,1.00000},{"relic_overload_area",0.45000,0.71667}},
    ["oyo_malt_draught"]={{"relic_oyo_malt_draught_threshold_status_resist",0.53500,0.74000},{"relic_oyo_malt_draught_regen_speed",0.67500,1.00000}},
    ["planeshifting_gauntlets"]={{"relic_planeshifting_gauntlets_attack_speed",0.37865,0.75000}},
    ["pocket_mirror"]={{"relic_pocket_mirror_duration",0.33333,0.66667}},
    ["porters_gauntlets"]={{"relic_porters_gauntlets_grab_radius_throw_range",0.41111,0.82222}},
    ["prayer_beads"]={{"relic_prayer_beads_additional_heroes",1.00000,1.00000}},
    ["proximity_mine"]={{"relic_proximity_mine_damage",0.72500,1.00000},{"relic_proximity_mine_frequency",0.02000,0.06000}},
    ["pulsar_explosion"]={{"relic_pulsar_explosion_break_of_dawn_duration",0.35000,0.85000}},
    ["purification"]={{"relic_purification_damage",0.66667,1.00000},{"relic_purification_radius",0.22222,0.44444}},
    ["pyrebrand"]={{"relic_pyrebrand_damage",0.50000,1.00000}},
    ["pyromancers_flint"]={{"relic_pyromancers_flint_efficacy_pct",0.33333,0.55556}},
    ["quantum_knuckles"]={{"relic_quantum_knuckles_int",0.50000,1.00000}},
    ["rage_band"]={{"relic_rage_band_rage_attack_damage_pct",0.40000,0.80000}},
    ["raging_rotor"]={{"relic_raging_rotor_frenzy_duration",0.33333,0.66667}},
    ["rampage_paws"]={{"relic_rampage_paws_interval",0.19048,0.47059}},
    ["red_mist_war_drum"]={{"relic_red_mist_war_drum_active_duration",0.54286,0.78571}},
    ["resonant_uchigatana"]={{"relic_resonant_uchigatana_width",0.26370,0.58286}},
    ["resounding_gong"]={{"relic_resounding_gong_duration_attack_speed_damage",0.28889,0.66667}},
    ["restless_round"]={{"relic_restless_round_duration",0.70000,0.90000}},
    ["revenant_charm"]={{"relic_revenant_charm_base_attack_time",1.00000,1.00000}},
    ["reverberating_gloves"]={{"relic_reverberating_gloves_attack_speed_pct",0.50000,1.00000}},
    ["rift_aid_kit"]={{"relic_rift_aid_kit_heal_pct",0.61538,1.00000}},
    ["riftshadow_crystal"]={},
    ["rocket_rig"]={{"relic_rocket_rig_duration",0.33333,1.00000}},
    ["royal_escort_sash"]={{"relic_royal_escort_sash_barrier_multiplier",0.14286,0.42857}},
    ["runic_infusion"]={{"relic_runic_infusion_interval",0.16279,0.35135},{"relic_runic_infusion_effectiveness",0.25000,0.45000}},
    ["sanctified_shroud"]={{"relic_sanctified_shroud_evasion_pct",0.20000,0.33333}},
    ["sawed_off_barrel"]={{"relic_sawed_off_barrel_multiplier_distance",0.25932,0.57761}},
    ["scattering_prism"]={{"relic_scattering_prism_attacks_per_second",0.27273,0.45455}},
    ["sea_legs"]={{"relic_sea_legs_power",0.53333,1.00000}},
    ["seed_repeater"]={{"relic_seed_repeater_chance",0.37500,0.62500}},
    ["serpent_locket"]={{"relic_serpent_locket_burst_damage_pct",0.75000,1.00000}},
    ["shadow_wave"]={{"relic_shadow_wave_damage",0.80000,1.00000},{"relic_shadow_wave_armor",0.45000,0.90000}},
    ["shadowhawks_charm"]={{"relic_shadowhawks_charm_cooldown_reduction",0.50000,1.00000}},
    ["sharp_shredders"]={{"relic_sharp_shredders_base_stacks",1.00000,1.00000}},
    ["shopkeepers_favor"]={{"relic_shopkeepers_favor_rerolls",0.50000,1.00000}},
    ["shukuchi"]={{"relic_shukuchi_damage",1.00000,1.00000},{"relic_shukuchi_duration",0.37500,0.62500}},
    ["side_gunner"]={{"relic_side_gunner_gunners",0.00000,1.00000},{"relic_side_gunner_fire_rate",1.00000,1.00000}},
    ["smoldering_soul"]={{"relic_smoldering_soul_burn_power",0.66667,1.00000}},
    ["solar_battery"]={{"relic_solar_battery_bonuses",0.30000,0.70000}},
    ["solar_mirror"]={{"relic_solar_mirror_chill_damage_duration",0.22500,0.45000}},
    ["spare_coil"]={{"relic_spare_coil_attack_rate",1.00000,1.00000}},
    ["spectral_prowlers"]={{"relic_spectral_prowlers_speed",0.50000,0.70000},{"relic_spectral_prowlers_damage",0.50000,0.70000}},
    ["spiteblood_gland"]={{"relic_spiteblood_gland_plague_damage_pct",0.08000,0.16000},{"relic_spiteblood_gland_health_loss_pct",0.06667,0.20000}},
    ["splintered_bolt"]={{"relic_splintered_bolt_damage",0.50000,1.00000}},
    ["spread_shooter"]={{"relic_spread_shooter_extra_targets",0.50000,1.00000}},
    ["springstep_boots"]={{"relic_springstep_boots_fury_hits_duration",0.36667,0.73333}},
    ["squirrel_scope"]={{"relic_squirrel_scope_spell_amp",0.50000,1.00000}},
    ["starcallers_sight"]={{"relic_starcallers_sight_cast_range",0.43750,0.62500}},
    ["stomping_metronome"]={{"relic_stomping_metronome_frogstomp_damage_pct",0.33333,1.00000}},
    ["stonehall_gauntlet"]={{"relic_stonehall_gauntlet_chance",0.36000,0.60000}},
    ["stormcrafters_armor"]={{"relic_stormcrafters_armor_invulnerability_knockback",0.00000,1.00000},{"relic_stormcrafters_armor_damage",0.54167,0.83333}},
    ["strygwyrs_tooth"]={{"relic_strygwyrs_tooth_heal",1.00000,1.00000},{"relic_strygwyrs_tooth_blood_rite",0.40976,0.73529}},
    ["sugarsnaps"]={{"relic_sugarsnaps_movement_speed_duration",0.50000,1.00000}},
    ["sun_beam"]={{"relic_sun_beam_damage",0.66667,1.00000},{"relic_sun_beam_heal",0.40000,0.80000}},
    ["sunbreeze_twine"]={{"relic_sunbreeze_twine_buff_duration",0.25000,0.50000}},
    ["sunburst_quiver"]={{"relic_sunburst_quiver_charges",0.40000,0.80000}},
    ["sunward_armor"]={{"relic_sunward_armor_counter_chance",0.58824,1.00000}},
    ["supernova"]={{"relic_supernova_burn",0.62500,1.00000},{"relic_supernova_egg",0.53333,0.90000}},
    ["swan_song_score"]={{"relic_swan_song_score_explosion_pct",0.40000,0.80000}},
    ["tag_team"]={{"relic_tag_team_slow",0.66667,1.00000},{"relic_tag_team_damage",0.87500,1.00000}},
    ["tailwind"]={{"relic_tailwind_speed",0.58333,0.83333},{"relic_tailwind_duration",0.33333,0.66667}},
    ["tempest_wraps"]={{"relic_tempest_wraps_cooldown_reduction",0.25000,0.50000}},
    ["tether"]={{"relic_tether_speed_restore",0.64333,0.77333},{"relic_tether_reach",0.00000,0.61481}},
    ["tiny_boat"]={{"relic_tiny_boat_factor",0.50000,1.00000}},
    ["total_rebuke"]={{"relic_total_rebuke_bonus_knockback_distance",0.18000,0.32000}},
    ["training_scope"]={{"relic_training_scope_captain_agility_gain",0.56250,0.92083}},
    ["trample_hooves"]={{"relic_trample_hooves_damage",0.63333,0.86667},{"relic_trample_hooves_distance",0.03429,0.06857}},
    ["trick_hatchets"]={{"relic_trick_hatchets_radius_bonus_pct_axe_count",0.41030,0.93818}},
    ["unicycle"]={{"relic_unicycle_damage",0.53333,0.56667}},
    ["veil_of_avernus"]={{"relic_veil_of_avernus_barrier",0.45640,0.67568},{"relic_veil_of_avernus_explosion",0.26157,0.46065}},
    ["veilwalkers_shroud"]={{"relic_veilwalkers_shroud_extension",0.62500,1.00000}},
    ["warped_saw"]={{"shredder_twisted_chakram_range",0.18000,0.32000}},
    ["wheel_of_fortune"]={{"relic_wheel_of_fortune_crit_multiplier",0.37500,0.62500}},
    ["whirling_death"]={{"relic_whirling_death_damage",0.62500,1.00000},{"relic_whirling_death_attributes",0.75000,1.00000}},
    ["whirlwind_rig"]={{"relic_whirlwind_rig_whirling_death_pct",0.30769,0.92308}},
    ["wild_raptors"]={{"relic_wild_raptors_hawks",0.50000,1.00000},{"relic_wild_raptors_dive",0.83333,1.00000}},
    ["wingmans_badge"]={{"relic_wingmans_badge_count",0.50000,1.00000}},
    ["wisp_spirits"]={{"relic_wisp_spirits_count",0.66667,1.00000},{"relic_wisp_spirits_damage",0.60500,0.87500}},
    ["wizards_staff"]={{"relic_wizards_staff_empower_pct",0.80000,1.00000},{"relic_wizards_staff_empower_duration",0.33333,0.66667}},
}

-- Soft votes only. The eligibility checks and achievement override stay authoritative.
local function sv_stage(ctx)
    local r=tonumber(B.current_round and B.current_round()) or 0
    ctx.boss=r>=13 or (B.is_pre_boss_shop and B.is_pre_boss_shop()) or false
    ctx.early=r>0 and r<5 and not ctx.boss
    ctx.late=r>=10 or ctx.boss
    local p,b=ctx.prof,ctx.bias
    ctx.role=((B.pve_profiles or {})[p.hero] or {})[1]
    if ctx.trace then
        ctx.info=string.format('round=%d boss=%s pressure=%s dry=%s focus=%s role=%s',r,tostring(ctx.boss),tostring(not not p.pressure),tostring(not not p.dry),tostring(b.focus or (p.attacker and 'attack' or 'spell')),tostring(ctx.role or '-'))
    end
end
local function sv_route(ctx,key)
    local m=ctx.bias.meta
    if m and m.relics and B.meta_rank then return B.meta_rank(ctx.prof,key) end
end
local function sv_family(key)
    return ((B.relic_builds or {})[key] or {})[1] or 'neutral'
end
local function sv_support(ctx,key,kind)
    -- build_bias already counts each owned relic once. Do not let it vote for itself.
    local weight=(ctx.bias.weights or {})[kind] or 0
    if (ctx.bias.held or {})[key] then weight=weight-1 end
    return math.min(3,math.max(0,weight))
end
local function sv_context(ctx,key)
    local p,b=ctx.prof,ctx.bias
    local kind=sv_family(key)
    local rank=sv_route(ctx,key)
    local route=rank and (rank==1 and 0.23 or rank==2 and 0.15 or 0.08)*math.min(1,math.max(0,b.confidence or 0.55)) or 0
    local synergy=sv_support(ctx,key,kind)*0.04
    if kind=='hit' or kind=='speed' then synergy=synergy+(p.attacker and 0.06 or -0.05)
    elseif kind=='magic' or kind=='cooldown' then synergy=synergy+(p.attacker and -0.03 or 0.06)
    elseif kind=='summon' and ctx.role=='summon' then synergy=synergy+0.07 end
    if key=='kraken_shell' and B.kunkka_sabre and B.kunkka_sabre() then synergy=synergy+0.18 end
    local need=0
    if kind=='tank' or kind=='heal' then
        if p.pressure then need=ctx.late and 0.27 or 0.19
        elseif p.surv or ctx.role=='frontline' then need=0.07
        elseif ctx.boss then need=0.04 end
    elseif kind=='mana' and p.dry then need=ctx.late and 0.24 or 0.18 end
    local mult=math.max(0.85,math.min(1.48,1+route+synergy+need))
    return mult,ctx.trace and string.format('%s rank=%s route=%+.2f synergy=%+.2f need=%+.2f x%.3f',kind,tostring(rank or '-'),route,synergy,need,mult) or ''
end
local function sv_focus(ctx,key)
    -- Preserve a concentrated build only with evidence of a core. No targeted roll assumed.
    local kind=sv_family(key)
    local rank=sv_route(ctx,key)
    local strong=rank==1 or sv_support(ctx,key,kind)>=1.5
    local bonus=strong and 0.12 or rank and 0.06 or 0
    if ctx.early then bonus=bonus*1.25 elseif ctx.late then bonus=bonus*0.5 end
    local factor=1+bonus/math.max(1,#ctx.keys)
    return factor,ctx.trace and string.format(' focusx%.3f',factor) or ''
end

-- One unit system: utility of a new base relic vs marginal utility of a random roll.
-- Pool model, not measured drop odds: average groups inside each owned relic FIRST.
local function bound(v,lo,hi) return math.max(lo,math.min(hi,v)) end
local function utility(ctx,key,fit,extra)
    local tier=TIER_POINTS[SOUVENIR_TIER[key]] or 2
    local st=souvenir_stats(ctx.v,key)
    local delta=0
    if st then
        local prior=(ctx.v.data and ctx.v.data.wr) or 0.5
        if st.wr and st.runs>=2 then delta=bound((st.wr-prior)*24*st.runs/(st.runs+40),-5,5) end
        if st.pick then delta=delta+bound((st.pick-0.5)*4,-2,2) end
    end
    local base=(20+10*tier+delta+12*(extra or 0))*bound(fit or 1,0,1.5)
    local mult,reason=sv_context(ctx,key)
    return base*mult,reason,delta
end
local function marginal(ctx,key,rarity)
    local groups=sv_guide[key]
    if not groups then return nil end
    if #groups==0 then return 0 end
    local sum=0
    for _,g in ipairs(groups) do
        local linked=ctx.affixes[g[1]:lower()] or 0
        local index=g[rarity==5 and 3 or 2]
        -- Only observed matching affixes count; do not infer actual stacks or their level.
        sum=sum+index/(1+0.30*linked*index)
    end
    return sum/#groups
end
local function pool_score(ctx,rarity)
    if ctx.cache[rarity] then return ctx.cache[rarity] end
    local count,sum,valid=0,0,0
    local parts=ctx.trace and {}
    for _,key in ipairs(ctx.keys) do
        local index=marginal(ctx,key,rarity)
        local points,why=0,'unknown'
        if index then
            if B.skip_souvenir(key) then why='excluded'
            elseif index==0 then why='no-data'
            else
                local quality,reason=utility(ctx,key,1,0)
                local factor,focus=sv_focus(ctx,key)
                points=quality*((rarity==5 and 0.54 or 0.26)+0.96*index)*factor
                valid=valid+1
                why=reason..focus
            end
        end
        -- Unknown or unusable held relics dilute EV, never grant a free high roll.
        count=count+1;sum=sum+points
        if parts then parts[#parts+1]=string.format('%s:%.2f(x%.3f,%s)',key,points,index or 0,why) end
    end
    local res={score=valid>0 and sum/count or nil,desc=parts and table.concat(parts,',')}
    ctx.cache[rarity]=res
    return res
end
local function best_souvenir(dialog_panel,npc,rejected)
    local dealer=npc and (npc:find('crumpy',1,true) or npc:find('souvenir_dealer',1,true))
    local v=stats_view()
    local prof=hero_profile(v)
    B.room_profile(prof)
    local bias=prof.bias or {}
    local ctx={prof=prof,v=v,bias=bias,cache={},keys={},affixes={},trace=rejected~=nil}
    for key,held in pairs(bias.held or {}) do
        if held and type(key)=='string' then ctx.keys[#ctx.keys+1]=key end
    end
    table.sort(ctx.keys)
    for _,raw in ipairs(bias.affixes or {}) do
        if type(raw)=='string' then
            local id=raw:lower():gsub('^item_dark_carnival_affix_','')
            ctx.affixes[id]=(ctx.affixes[id] or 0)+1
        end
    end
    sv_stage(ctx)
    local ach=ACH.souvenir_mode()
    local best,unseen,rows=nil,nil,rejected and {}
    local function refuse(id,why)
        if rows then
            local line=id..' reject='..(why or 'unknown')
            rows[#rows+1]=line;rejected[#rejected+1]=line
        end
        return false
    end
    each_child(dialog_panel,function(p)
        local id=p:GetID() or ''
        if not id:match('^EventOption%d+$') then return end
        if not p:IsVisible() then return refuse(id,'hidden') end
        local kind,why=reward_kind(p,dealer)
        if why then return refuse(id,why) end
        local key,points
        if kind then
            local ev=pool_score(ctx,kind)
            if not ev.score then return refuse(id,reward_label(kind)..':empty-or-ineligible') end
            points=ev.score
            if rows then rows[#rows+1]=string.format('%s %s EV=%.2f pool=%d [%s]',id,reward_label(kind),points,#ctx.keys,ev.desc) end
        else
            local fit,extra
            key,fit,extra=card_souvenir(p,prof,v)
            if not key then return refuse(id,fit) end
            if (bias.held and bias.held[key]) or (B.souvenir_conflict and B.souvenir_conflict(key,bias.held)) then return refuse(id,'held/conflict:'..key) end
            local reason,delta
            points,reason,delta=utility(ctx,key,fit,extra)
            if rows then rows[#rows+1]=string.format('%s new=%s/%s score=%.2f fit=%.2f extra=%.2f stats=%+.2f %s',id,key,SOUVENIR_TIER[key] or '?',points,fit,extra,delta,reason) end
        end
        local offer={key=key,score=points,panel=p,kind=kind}
        if not best or points>best.score then best=offer end
        if key and ach and not ACH.has_souvenir(key) and (not unseen or points>unseen.score) then unseen=offer end
        return false
    end)
    local chosen=unseen or best
    if rows then
        rows[#rows+1]='pick='..(chosen and chosen.panel:GetID() or 'none')..' '..(chosen and (chosen.key or reward_label(chosen.kind)) or '-')..' reason='..(unseen and 'achievement' or chosen and 'utility' or 'no-eligible')..' hero='..tostring(prof.hero)..' '..(ctx.info or '')
        trace_pick(npc,rows)
    end
    if chosen then return chosen.key,chosen.score,chosen.panel,chosen.kind end
end


local shared=use("assets.dc_shared")
-- The list may change after the ranking was published. Re-read it at
-- dispatch time so a delayed first card never becomes a blind choice.
function shared.souvenir_pick(npc,entindex,allow_skip)
    if not shared.souvenir_npc(npc) then return end
    local d=scope.dialog
    if d and (d.npc~=npc or (d.entindex and entindex and d.entindex~=entindex)) then return nil, "dialog identity mismatch" end
    local panel=find("EventNPCDialog")
    if not panel then return nil, "dialog panel missing" end
    if not B.npc_panel_visible(panel,true) then return nil, "dialog panel inactive" end
    local rejected = {}
    local _,_,card=best_souvenir(panel,npc,rejected)
    if card and card:IsVisible() then
        return tonumber((card:GetID() or ""):match("^EventOption(%d+)$"))
    end
    if allow_skip then
        local index = B.safe_dismiss_index(panel,true)
        if index then return index, "dismiss", (#rejected>0 and table.concat(rejected, ", ") or "no EventOption cards found") end
    end
    if #rejected == 0 then return nil, "no EventOption cards found" end
    return nil, table.concat(rejected, ", ")
end

local function option_panel(dialog_panel, key)
	local titles = key and OPTION_TITLES[key]
	if not titles then return nil end
	local exact, partial
	each_child(dialog_panel, function(p)
		local t = text_of(p)
		if not t or t == "" then return end
		local ut = upper(t)
		for _, want in ipairs(titles) do
			if want and want ~= "" then
				if t == want or ut == upper(want) then
					exact = p
					return false
				elseif not partial and #want >= 4 and ut:find(upper(want), 1, true) then
					partial = p
				end
			end
		end
	end)
	local found = exact or partial
	-- walk up to the option card so the frame goes around the whole thing
	for _ = 1, 16 do
		if not found then break end
		local ok_v, val = pcall(B._pvalid, found)
		if not (ok_v and val) then found = nil; break end
		local ok_id, fid = pcall(B._pid, found)
		if ok_id and type(fid) == "string" and fid:match("^EventOption%d+$") then break end
		local ok_p, par = pcall(B._pparent, found)
		found = ok_p and par or nil
	end
	if found then
		local ok_id, fid = pcall(B._pid, found)
		if not (ok_id and type(fid) == "string" and fid:match("^EventOption%d+$")) then found = nil end
	end
	return found
end

-- the option card advice points at; shared with draw_npc and self-play
local function npc_target(panel)
	local dnpc = (scope.dialog and type(scope.dialog.npc) == "string") and scope.dialog.npc or ""
	if dnpc == "" then return nil, nil, false end
	local hint, key, want_item, safe_dismiss = npc_choice(dnpc)
	if safe_dismiss then return nil, hint, true end
	local relic, points, souvenir_panel
	-- souvenir pictures linger in the dialog panel; Crumpy's event calls him souvenir_dealer
	if shared.souvenir_npc(dnpc) then
		local rarity
		relic, points, souvenir_panel, rarity = best_souvenir(panel,dnpc)
		if rarity then return souvenir_panel, scope.PAGES.is_ru and "Улучшить сувенир" or "Upgrade souvenir",false end
        if not relic then return nil,nil,false end
	end
	if relic and points then
        local tier=SOUVENIR_TIER[relic]
		hint = string.format(S.npc_hint.souvenir, item_title(relic), tier or "?")
		local target = souvenir_panel
		for _ = 1, 16 do
			if not target then break end
			local ok_v, val = pcall(B._pvalid, target)
			if not (ok_v and val) then target = nil; break end
			local ok_id, tid = pcall(B._pid, target)
			if ok_id and type(tid) == "string" and tid:match("^EventOption%d+$") then break end
			local ok_p, par = pcall(B._pparent, target)
			target = ok_p and par or nil
		end
		if target then
			local ok_id, tid = pcall(B._pid, target)
			if not (ok_id and type(tid) == "string" and tid:match("^EventOption%d+$")) then target = nil end
		end
		return target, hint, false
	end
	-- AugmentSmith: always prioritize "Collect" when returning to claim a forged item!
	if dnpc:find("augment_smith", 1, true) then
		local col = option_panel(panel, "augment_smith_collect")
		if col then return col, hint, false end
	end
	-- Ditto / AugmentSmith / AugmentTuner: if the dialog shows inventory item cards, pick our board-optimal item!
	if want_item then
		local item_card = B.find_item_option_card(panel, want_item)
		if item_card then return item_card, hint, false end
	end
	-- Take only a confirmed +10 primary / -5 secondary trade. Never default to the first card.
	if dnpc:find("splashy", 1, true) then
		local sp_card = B.pick_splashy_card(panel, Heroes.GetLocal())
		return sp_card or option_panel(panel,"splashy_gold"), sp_card and text_of(sp_card) or hint, false
	end
	if dnpc:find("egg_keeper", 1, true) or dnpc:find("egg", 1, true) then
		local egg_opt = option_panel(panel, "egg_keeper_turn_in_egg") or option_panel(panel, "egg_keeper_take_egg")
		if egg_opt then return egg_opt, hint, false end
		-- Fallback: pick the first visible non-leave option card in Egg Keeper's dialog
		local leave_re = {"LEAVE", "DECLINE", "NO THANKS", "NEVERMIND", "CANCEL", "CLOSE", "REFUSE", "PASS",
			"УЙТИ", "ОТКАЗ", "НЕ НАДО", "ОТМЕНА", "ЗАКРЫТЬ", "ПОКИНУТЬ", "ОСТАВИТЬ", "НЕТ"}
		local fallback_opt
		each_child(panel, function(p)
			if fallback_opt or not p:IsVisible() then return false end
			local id = p:GetID() or ""
			if not id:match("^EventOption%d+$") then return end
			local is_leave = false
			each_child(p, function(c)
				if is_leave or not c:IsVisible() then return false end
				local t = text_of(c)
				if t and t ~= "" then
					local ut = upper(t)
					for _, w in ipairs(leave_re) do
						if ut:find(w, 1, true) then is_leave = true break end
					end
				end
			end)
			if not is_leave then fallback_opt = p end
			return false
		end)
		if fallback_opt then return fallback_opt, hint, false end
	end
	-- Doozy fallback: if preferred option wasn't offered, fall back to the other Doozy option
	local opt = option_panel(panel, key)
	if not opt and dnpc:find("doozy", 1, true) then
		opt = option_panel(panel, key == "doozy_item_extra_charge" and "doozy_universal_amplifier" or "doozy_item_extra_charge")
	elseif not opt and dnpc:find("scroll_dealer", 1, true) and key == "scroll_dealer_cleanse" then
		opt = option_panel(panel, "scroll_dealer_random_affix")
	end
	return opt, hint, false
end

-- self-play reads "entindex:option" from dc_shared/npc_pick
local published = nil
local publish_next = 0
-- Safe dismiss finder for destructive NPCs (Scrappy / Life Broker):
-- returns Leave/Decline option index, 0 when option 0 is clearly not an item/trade card,
-- or -1 when EventOption0 looks destructive so self-play walks away without breaking gear/lives.
function B.safe_dismiss_index(panel,explicit_only)
	local leave_words = {"LEAVE", "DECLINE", "WALK AWAY", "NO THANKS", "NEVERMIND", "NEVER MIND",
		"NOTHING", "CANCEL", "SKIP", "CLOSE", "PASS", "BACK", "GOODBYE", "KEEP",
		"УЙТИ", "ОТКАЗА", "НИЧЕГО", "НЕ НАДО", "ОТМЕНА", "ПРОПУСТ", "ЗАКРЫТЬ", "НАЗАД",
		"ПОКИНУТЬ", "НЕ ТРОГАТЬ", "ОСТАВИТЬ", "ДО СВИД"}
	local danger_words = {"SCRAP", "DISMANTLE", "DESTROY", "SALVAGE", "TRADE", "SACRIFICE", "SELL",
		"РАЗОБРА", "СЛОМА", "УНИЧТОЖ", "УТИЛИЗ", "ОБМЕН", "ПРОДА", "ОТДАТЬ ЖИЗН", "ПОЖЕРТВ"}
	local opt0_danger = false
	local leave_idx
	each_child(panel, function(p)
		if not p:IsVisible() then return false end
		local id = p:GetID() or ""
		local idx = tonumber(id:match("^EventOption(%d+)$"))
		if not idx then return end
		if explicit_only and card_souvenir(p) then return false end
        local has_leave, has_danger = false, false
		each_child(p, function(c)
			if not c:IsVisible() then return false end
			local t = text_of(c)
			if not t or t == "" then return end
			local ut = upper(t)
			if item_by_title(t) then has_danger = true end
			for _, w in ipairs(danger_words) do
				if ut:find(w, 1, true) then has_danger = true break end
			end
			for _, w in ipairs(leave_words) do
				if ut:find(w, 1, true) then has_leave = true break end
			end
		end)
		if idx == 0 and has_danger and not has_leave then opt0_danger = true end
		if has_leave and not has_danger and not leave_idx then leave_idx = idx end
		return false
	end)
	if leave_idx ~= nil then return leave_idx end
	return (explicit_only or opt0_danger) and -1 or 0
end

local function publish_npc_pick()
	local now = os.clock()
	if now < publish_next then return end
	publish_next = now + 0.25
	local panel = find("EventNPCDialog")
	local text = ""
	if scope.dialog and B.npc_panel_visible(panel) then
		local npc_name = scope.dialog.npc or ""
		if npc_name:find("scrappy", 1, true) or npc_name:find("life_broker", 1, true) then
			text = string.format("%d:%d", scope.dialog.entindex or -1, B.safe_dismiss_index(panel))
		else
			local target, _, want_dismiss = npc_target(panel)
			if want_dismiss then
				text = string.format("%d:%d", scope.dialog.entindex or -1, B.safe_dismiss_index(panel))
			else
				local index = target and tonumber((target:GetID() or ""):match("^EventOption(%d+)$"))
				if index then
					text = string.format("%d:%d", scope.dialog.entindex or -1, index)
				elseif npc_name:find("augment_tuner", 1, true) and (now - (scope.dialog.opened or now)) >= 0.65 then
					-- Avoid stalling AFK on unrecognized localized augment_tuner options: pick safe dismiss right away
					text = string.format("%d:%d", scope.dialog.entindex or -1, B.safe_dismiss_index(panel))
				end
			end
		end
	end
	if text ~= published then
		published = text
		Config.WriteString("dc_shared", "npc_pick", text)
	end
end

local function souvenir_npc()
	if not scope.dialog then return false end
	local npc = scope.dialog.npc
	return shared.souvenir_npc(npc)
end

-- per card id: win rate, runs, pick rate
local function option_stats(panel)
	local v = stats_view()
	if not scope.dialog then return {} end
	local kind, short = STATS.npc_kind(scope.dialog.npc)
	local options = v and v.dialogs[kind] or {}
	local out = {}
	if short and short ~= "" then
		for key in pairs(OPTION_TITLES) do
			if key:sub(1, #short + 1) == short .. "_" then
				local card = option_panel(panel, key)
				local o = card and options[key:sub(#short + 2)]
				if card and o then
					out[card:GetID()] = {wr = o.wr, runs = o.picked or 0, pick = o.offered >= 3 and o.pick_rate or nil}
				end
			end
		end
	end
	if souvenir_npc() then
		each_child(panel, function(p)
			if not (p:GetID() or ""):match("^EventOption%d+$") then return end
			local relic = card_souvenir(p)
			if relic then out[p:GetID()] = souvenir_stats(v, relic) or {none = true} end
			return false
		end)
	end
	return out, v
end

-- a strip along the bottom of an option card: big numbers, small words under them
local function option_strip(r, st, v, bg)
	if st.none then
		local text = S.no_data
		local ts = measure(12, text)
		local x, y = r.x + r.w / 2 - ts.x / 2 - 10, r.y + r.h - ts.y - 26
		fill(x, y, ts.x + 20, ts.y + 10, Color(bg.r, bg.g, bg.b, 200), 6)
		Render.Text(font, 12, text, Vec2(x + 10, y + 5), Color(150, 150, 160, 255))
		return
	end
	local cells = {}
	if st.wr and st.runs >= 2 then
		local sure = st.runs >= STATS.MIN_BUYS
		cells[#cells + 1] = {big = STATS.pct(st.wr), small = string.format(S.win_runs, st.runs),
			color = sure and v and STATS.tone(st.wr, v.data.wr) or STATS.PLAIN}
	end
	if st.pick then cells[#cells + 1] = {big = STATS.pct(st.pick), small = S.picked_word, color = GOLD} end
	if #cells == 0 then return end
	local h = 44
	local x, y, w = r.x + 10, r.y + r.h - h - 14, r.w - 20
	fill(x, y, w, h, Color(bg.r, bg.g, bg.b, 235), 8)
	local cw = w / #cells
	for i, cell in ipairs(cells) do
		local cx = x + (i - 0.5) * cw
		local bs = measure(17, cell.big)
		Render.Text(font, 17, cell.big, Vec2(cx - bs.x / 2, y + 5), cell.color)
		local ss = measure(11, cell.small)
		Render.Text(font, 11, cell.small, Vec2(cx - ss.x / 2, y + 27), Color(165, 165, 175, 255))
		if i > 1 then Render.Line(Vec2(x + (i - 1) * cw, y + 9), Vec2(x + (i - 1) * cw, y + h - 9), Color(255, 255, 255, 25), 1) end
	end
end

-- the pick glows gold with a ribbon on top; the rest step back
local function mark_best(r)
	glow(r.x, r.y, r.w, r.h, GOLD, 10)
	frame_rect(r.x - 2, r.y - 2, r.w + 4, r.h + 4, GOLD, 10, 2.5)
	local s = measure(13, S.best_pick)
	local w, h = s.x + 26, s.y + 10
	local x, y = r.x + r.w / 2 - w / 2, r.y - h / 2
	fill(x, y, w, h, GOLD, h / 2)
	Render.Text(font, 13, S.best_pick, Vec2(x + 13, y + 5), Color(30, 22, 10, 255))
end

scope.npc_view = {at = 0, cards = {}}

local function read_npc_view(panel)
	local now = os.clock()
	if now < scope.npc_view.at and scope.npc_view.panel == panel then
		local all_ok = true
		for _, c in ipairs(scope.npc_view.cards or {}) do
			local ok_v, valid = pcall(B._pvalid, c.panel)
			if not (ok_v and valid) then all_ok = false; break end
		end
		if all_ok and scope.npc_view.target then
			local ok_t, tvalid = pcall(B._pvalid, scope.npc_view.target)
			if not (ok_t and tvalid) then all_ok = false end
		end
		if all_ok then return scope.npc_view end
	end
	local target, hint = npc_target(panel)
	local stats, v = option_stats(panel)
	local cards = {}
	each_child(panel, function(p)
		local id = p:GetID() or ""
		if not id:match("^EventOption%d+$") then return end
		if p:IsVisible() then cards[#cards + 1] = {id = id, panel = p, rect = bounds(p)} end
		return false
	end)
	local ok_tid, tid = false, nil
	if target then ok_tid, tid = pcall(B._pid, target) end
	scope.npc_view = {
		at = now + 0.25, panel = panel, panel_rect = bounds(panel),
		target = target, target_id = ok_tid and tid or nil, target_rect = target and bounds(target) or nil,
		hint = hint, stats = stats, v = v, cards = cards,
	}
	return scope.npc_view
end

local function draw_npc()
	local panel = find("EventNPCDialog")
	if not B.npc_panel_visible(panel) then scope.npc_view = {at = 0, cards = {}}; return end
	local tc = os.clock()
	if not scope.npc_view._bg or tc >= (scope.npc_view._bg_t or 0) then
		scope.npc_view._bg = Menu.Style("additional_background")
		scope.npc_view._bg_t = tc + 0.50
	end
	local bg = scope.npc_view._bg
	local view = read_npc_view(panel)
	local target_id, hint = view.target_id, view.hint
	for _, card in ipairs(view.cards) do
		local r = card.rect
		if r and r.w > 0 then
			if target_id and card.id ~= target_id then fill(r.x, r.y, r.w, r.h, Color(0, 0, 0, 110), 8) end
			if view.stats[card.id] then option_strip(r, view.stats[card.id], view.v, bg) end
		end
	end
	local r = view.target_rect
	if r and r.w > 0 then mark_best(r) end
	-- souvenir cards say it all; other NPCs get the reason in a line under the dialog
	if hint and not souvenir_npc() then
		local pr = view.panel_rect
		if pr then
			local line = S.advice .. ": " .. hint
			local s = measure(14, line)
			local x, y = pr.x + pr.w / 2 - s.x / 2, pr.y + pr.h + 8
			fill(x - 10, y - 5, s.x + 20, s.y + 10, Color(bg.r, bg.g, bg.b, 235), 6)
			Render.Text(font, 14, line, Vec2(x, y), GOLD)
		end
	end
end
--#endregion

scope.publish_npc_pick = publish_npc_pick
scope.draw_npc = draw_npc
end
