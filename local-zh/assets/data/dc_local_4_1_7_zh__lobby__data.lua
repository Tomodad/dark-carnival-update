return function(scope)
local ui, pick_group, S, sync_lobby_vis = scope.ui, scope.pick_group, scope.S, scope.sync_lobby_vis
local JSON_MOD, protobuf = scope.JSON_MOD, scope.protobuf

--#region Data
local EVENT_ID = 54
local ACTION_LEVEL, ACTION_COGS_IN, ACTION_COGS_OUT = 12000, 9000, 9001
local LEVEL_MAX, LEVEL_BASE, LEVEL_STEP, UNLOCK_COST = 80, 20, 2, 100

local MSG = {
	points = 7387, points_reply = 7388,
	buy_level = 9131, buy_level_reply = 9132,
	save = 9133, save_reply = 9134,
	unlock = 9139, unlock_reply = 9140,
}

local BLESSINGS = {
	primary_stat_1 = {id = 48, cost = 1}, primary_stat_2 = {id = 49, cost = 1}, all_stat_1 = {id = 112, cost = 1},
	starting_augment_1 = {id = 19, cost = 3}, primary_stat_3 = {id = 93, cost = 2}, starting_augment_2 = {id = 20, cost = 2},
	all_stat_2 = {id = 129, cost = 2}, starting_augment_3 = {id = 21, cost = 6},
	health_per_level_1 = {id = 29, cost = 1}, mana_per_level_1 = {id = 32, cost = 1}, potion_recovery_1 = {id = 34, cost = 1},
	starting_life_1 = {id = 41, cost = 3}, potion_recovery_2 = {id = 35, cost = 2}, mana_per_level_2 = {id = 33, cost = 2},
	health_per_level_2 = {id = 30, cost = 2}, max_life_1 = {id = 46, cost = 6},
	attack_damage_1 = {id = 121, cost = 1}, attack_speed_1 = {id = 51, cost = 1}, attack_damage_2 = {id = 122, cost = 1},
	attack_range_1 = {id = 54, cost = 3}, attack_speed_2 = {id = 52, cost = 2}, attack_damage_3 = {id = 123, cost = 2},
	attack_speed_pct_1 = {id = 96, cost = 2}, lifesteal_1 = {id = 62, cost = 6},
	cast_range_1 = {id = 58, cost = 1}, spell_amp_1 = {id = 60, cost = 1}, cast_range_2 = {id = 59, cost = 1},
	cooldown_1 = {id = 108, cost = 3}, spell_amp_2 = {id = 61, cost = 2}, aoe_bonus_1 = {id = 56, cost = 4},
	spell_amp_3 = {id = 100, cost = 2}, spell_lifesteal_1 = {id = 64, cost = 6},
	magic_resistance_1 = {id = 125, cost = 1}, movement_speed_1 = {id = 42, cost = 1}, armor_1 = {id = 124, cost = 1},
	evasion_1 = {id = 126, cost = 3}, movement_speed_2 = {id = 43, cost = 2}, magic_resistance_2 = {id = 127, cost = 2},
	movement_speed_3 = {id = 92, cost = 2}, movement_speed_pct_1 = {id = 44, cost = 6},
	starting_gold_1 = {id = 7, cost = 1}, shop_reroll_cost_1 = {id = 11, cost = 1}, starting_gold_2 = {id = 8, cost = 1},
	lto_slot_1 = {id = 23, cost = 3}, free_reroll_2 = {id = 12, cost = 2}, starting_gold_3 = {id = 9, cost = 2},
	free_reroll_3 = {id = 111, cost = 2}, shop_slot_1 = {id = 22, cost = 6},
}

local PLANS = {
	caster = {
		"health_per_level_1", "mana_per_level_1", "potion_recovery_1", "starting_life_1",
		"primary_stat_1", "primary_stat_2", "all_stat_1", "starting_augment_1",
		"cast_range_1", "spell_amp_1", "cast_range_2", "cooldown_1",
		"starting_gold_1", "shop_reroll_cost_1", "starting_gold_2", "lto_slot_1",
		"potion_recovery_2", "mana_per_level_2", "health_per_level_2", "max_life_1",
		"primary_stat_3", "starting_augment_2", "all_stat_2", "starting_augment_3",
		"spell_amp_2", "aoe_bonus_1", "spell_amp_3", "spell_lifesteal_1",
		"free_reroll_2", "starting_gold_3", "free_reroll_3", "shop_slot_1",
		"magic_resistance_1", "movement_speed_1", "armor_1", "evasion_1",
	},
	attacker = {
		"health_per_level_1", "mana_per_level_1", "potion_recovery_1", "starting_life_1",
		"primary_stat_1", "primary_stat_2", "all_stat_1", "starting_augment_1",
		"attack_damage_1", "attack_speed_1", "attack_damage_2", "attack_range_1",
		"starting_gold_1", "shop_reroll_cost_1", "starting_gold_2", "lto_slot_1",
		"potion_recovery_2", "mana_per_level_2", "health_per_level_2", "max_life_1",
		"primary_stat_3", "starting_augment_2", "all_stat_2", "starting_augment_3",
		"attack_speed_2", "attack_damage_3", "attack_speed_pct_1", "lifesteal_1",
		"free_reroll_2", "starting_gold_3", "free_reroll_3", "shop_slot_1",
		"magic_resistance_1", "movement_speed_1", "armor_1", "evasion_1", "movement_speed_2",
	},
}

-- Exact 1-to-1 row layout matching dc-build-brain/tools/aggregate.py UPGRADE_TREE (left-to-right prerequisite chains).
-- Only rows with verified GC node IDs in BLESSINGS are listed (never invent unverified IDs).
local BLESSING_ROWS = {
	power = {"primary_stat_1", "primary_stat_2", "all_stat_1", "starting_augment_1", "primary_stat_3", "starting_augment_2", "all_stat_2", "starting_augment_3"},
	resources = {"health_per_level_1", "mana_per_level_1", "potion_recovery_1", "starting_life_1", "potion_recovery_2", "mana_per_level_2", "health_per_level_2", "max_life_1"},
	attack = {"attack_damage_1", "attack_speed_1", "attack_damage_2", "attack_range_1", "attack_speed_2", "attack_damage_3", "attack_speed_pct_1", "lifesteal_1"},
	spells = {"cast_range_1", "spell_amp_1", "cast_range_2", "cooldown_1", "spell_amp_2", "aoe_bonus_1", "spell_amp_3", "spell_lifesteal_1"},
	survival = {"magic_resistance_1", "movement_speed_1", "armor_1", "evasion_1", "movement_speed_2", "magic_resistance_2", "movement_speed_3", "movement_speed_pct_1"},
	shop = {"starting_gold_1", "shop_reroll_cost_1", "starting_gold_2", "lto_slot_1", "free_reroll_2", "starting_gold_3", "free_reroll_3", "shop_slot_1"},
}

local HEROES = {
	gyrocopter = {id = 72, attacker = true},
	crystal_maiden = {id = 5},
	shredder = {id = 98},
	legion_commander = {id = 104, attacker = true},
	lina = {id = 25, attacker = true},
	axe = {id = 2, unlock = 12012, attacker = true},
	sniper = {id = 35, unlock = 12010, attacker = true},
	mirana = {id = 9, unlock = 12003, attacker = true},
	kunkka = {id = 23, attacker = true},
	dark_seer = {id = 55},
	hoodwink = {id = 123, attacker = true},
	troll_warlord = {id = 95, unlock = 12004, attacker = true},
	venomancer = {id = 40, unlock = 12007},
	snapfire = {id = 128, unlock = 12005, attacker = true},
	void_spirit = {id = 126, unlock = 12011},
	muerta = {id = 138, unlock = 12002, attacker = true},
	ursa = {id = 70, unlock = 12014, attacker = true},
	mars = {id = 129, unlock = 12021, attacker = true},
	windrunner = {id = 21, unlock = 12020, attacker = true},
	keeper_of_the_light = {id = 90, unlock = 12019},
	spirit_breaker = {id = 71, unlock = 12016, attacker = true},
	techies = {id = 105, unlock = 12006},
	marci = {id = 136, unlock = 12009, attacker = true},
	kez = {id = 145, unlock = 12001, attacker = true},
	dazzle = {id = 50, unlock = 12015},
	oracle = {id = 111, unlock = 12018},
	arc_warden = {id = 113, unlock = 12017, attacker = true},
	invoker = {id = 74, unlock = 12008},
	largo = {id = 155, unlock = 12013},
	-- Hero ids come from npc_dota_hero_*.txt. Unlock order follows
	-- m_vecHeroUnlocks in scripts/events/dark_carnival/blessings.vdata.
	bex = {id = 150},
	dawnbreaker = {id = 135, unlock = 12022, attacker = true},
}

-- Hero-specific souvenirs only. The other drops do not depend on the pick.
scope.collection_souvenirs={
	arc_warden={"flux_repulsor","double_bubble","blastfire_wraith","attunement_core"},
	axe={"raging_rotor","red_mist_war_drum","executioners_whetstone","bloody_stew"},
	bex={"bloated_bilesac","fertile_wraps","curse_whistle","engorgers_orb"},
	crystal_maiden={"frosty_locket","miniature_igloo","chilling_cane","arctic_coat"},
	dark_seer={"damathryx_belt","quantum_knuckles","ishkafels_kaleidoscope","pocket_mirror"},
	dawnbreaker={"gleaming_hammer","sunward_armor","pulsar_explosion","solar_battery"},
	dazzle={"dezun_charm","gravediggers_cloak","hexbloom_orchid","nothl_sigil"},
	gyrocopter={"rocket_rig","aviators_radio","napalm_array","wingmans_badge"},
	hoodwink={"seed_repeater","bandits_net","conifer_caltrops","squirrel_scope"},
	invoker={"frostbound_compass","resounding_gong","emberfall_gauntlets","meteoric_lodestone","solar_mirror"},
	keeper_of_the_light={"celestial_saddle","sanctified_shroud","prayer_beads","wizards_staff"},
	kez={"adepts_talon","kraws_old_faithful","resonant_uchigatana","shadowhawks_charm"},
	kunkka={"sea_legs","captains_wheel","claddish_cutlass","tiny_boat"},
	largo={"bottomless_gullet","frogling_flippers","swan_song_score","stomping_metronome"},
	legion_commander={"pyrebrand","bronze_legion_emblem","stonehall_gauntlet","commanders_warhorn"},
	lina={"dancing_dragon","brightest_core","smoldering_soul","splintered_bolt"},
	marci={"porters_gauntlets","springstep_boots","royal_escort_sash","tempest_wraps"},
	mars={"boomstick","total_rebuke","legion_standard","colosseum"},
	mirana={"starcallers_sight","moonlit_fletching","moonstrider_saddle","sunburst_quiver"},
	muerta={"revenant_charm","deadeye_flintlocks","restless_round","veilwalkers_shroud"},
	oracle={"wheel_of_fortune","fatespinners_threads","pyromancers_flint","false_prophets_manuscripts"},
	shredder={"warped_saw","barbed_plate","whirlwind_rig","lifeline_chain"},
	snapfire={"spread_shooter","sugarsnaps","autocannon","dragon_shells"},
	sniper={"drum_magazine","sawed_off_barrel","training_scope","flak_bombs"},
	spirit_breaker={"frenzied_whistle","imperators_regalia","heavy_dice","planeshifting_gauntlets"},
	techies={"medic_spring","spare_coil","cluster_charge","bombastic_ordnance"},
	troll_warlord={"trick_hatchets","berserkers_kit","rage_band","hypnotic_salts"},
	ursa={"rampage_paws","bear_scouts_sash","dirty_claws","sharp_shredders"},
	venomancer={"miasma_fang","serpent_locket","nesting_urn","spiteblood_gland"},
	void_spirit={"dimensional_blade","rift_aid_kit","reverberating_gloves","aether_echoes"},
	windrunner={"sunbreeze_twine","behemoths_sinew","bladed_fletchettes","scattering_prism"},
}
scope.use("assets.dc_shared").collection_souvenirs=scope.collection_souvenirs

local ORDER = {
	"axe", "largo", "shredder", "sniper", "gyrocopter", "crystal_maiden", "legion_commander", "lina", "troll_warlord",
	"mirana", "kunkka", "ursa", "mars", "windrunner", "dark_seer", "hoodwink", "venomancer", "snapfire",
	"void_spirit", "muerta", "keeper_of_the_light", "spirit_breaker", "techies", "marci", "kez",
	"dazzle", "oracle", "arc_warden", "invoker",
	"bex", "dawnbreaker",
}
--#endregion

local GS = (Enum and Enum.GameState) or {}
local STATE_HERO_SELECTION = GS.DOTA_GAMERULES_STATE_HERO_SELECTION or 2
local STATE_STRATEGY = GS.DOTA_GAMERULES_STATE_STRATEGY_TIME or 3
local STATE_GAME_IN_PROGRESS = GS.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS or 5
local STATE_POST_GAME = GS.DOTA_GAMERULES_STATE_POST_GAME or 6
local STATE_DISCONNECT = GS.DOTA_GAMERULES_STATE_DISCONNECT or 7

do
	local list = {}
	for _, name in ipairs(ORDER) do
		list[#list + 1] = {name, "panorama/images/heroes/icons/npc_dota_hero_" .. name .. "_png.vtex_c", true}
	end
	ui.heroes = pick_group:Find("Heroes") or pick_group:MultiSelect("Heroes", list, false)
	ui.heroes:Icon("\u{f0c0}")
	ui.heroes:ForceLocalization(S.heroes)
	ui.heroes:ToolTip(S.heroes_tip)
	sync_lobby_vis()
end

local gc = {
	account = nil,
	known = false,
	level = 0, cogs = 0,
	unlocked = {},
	pending = nil,
	pending_since = 0,
	saved = false,
	asked_at = -100,
}

local pick = {tried = {}, current = nil, since = 0, select_started = 0, done = false, ready_sent = false, ready_at = 0, last_picked = nil, rot_order = nil}
local post = {in_match_since = nil, saw_in_progress = false, end_seen_at = nil, next_dc = 0, tries = 0, next_ui_scan = 0}

local function now() return os.clock() end

local function json_encode(tbl)
	if not JSON_MOD then return nil end
	if type(JSON_MOD.encode) == "function" then
		local ok, res = pcall(JSON_MOD.encode, JSON_MOD, tbl)
		if ok and type(res) == "string" then return res end
		local ok2, res2 = pcall(JSON_MOD.encode, tbl)
		if ok2 and type(res2) == "string" then return res2 end
	end
	return nil
end

local function json_decode(str)
	if not (JSON_MOD and type(str) == "string" and str ~= "") then return nil end
	if type(JSON_MOD.decode) == "function" then
		local ok, res = pcall(JSON_MOD.decode, JSON_MOD, str)
		if ok and type(res) == "table" then return res end
		local ok2, res2 = pcall(JSON_MOD.decode, str)
		if ok2 and type(res2) == "table" then return res2 end
	end
	return nil
end

local function account_id()

	if not (GC and GC.GetSteamID) then return nil end
	local ok, raw = pcall(GC.GetSteamID)
	local steam = ok and math.tointeger(tonumber(raw or "")) or nil
	local acc = steam and steam > 76561197960265728 and steam - 76561197960265728 or nil
	if gc.account ~= acc then
		gc.account, gc.known, gc.saved, gc.pending = acc, false, false, nil
		gc.unlocked, gc.cogs, gc.level, gc.season = {}, 0, 0, nil
		gc.points, gc.inventory, gc.tokens = nil, nil, nil
	end
	return gc.account
end

local function send_gc(name, body, msg_type, reply)
	if not (protobuf and protobuf.encodeFromJSON and GC and GC.SendMessage) then return false end
	local payload = json_encode(body)
	if not payload then return false end
	local ok, request = pcall(protobuf.encodeFromJSON, name, payload)
	if not (ok and request and request.binary) then return false end
	local ok_s, sent = pcall(GC.SendMessage, request.binary, msg_type, request.size)
	if not ok_s or sent == false then return false end
	if reply then gc.pending, gc.pending_since = reply, now() end
	return true
end

scope.account_id = account_id
scope.gc = gc
scope.now = now
scope.send_gc = send_gc
scope.EVENT_ID = EVENT_ID
scope.MSG = MSG
scope.HEROES = HEROES
scope.ORDER = ORDER
scope.LEVEL_BASE = LEVEL_BASE
scope.LEVEL_STEP = LEVEL_STEP
scope.LEVEL_MAX = LEVEL_MAX
scope.pick = pick
scope.PLANS = PLANS
scope.BLESSING_ROWS = BLESSING_ROWS
scope.BLESSINGS = BLESSINGS
scope.UNLOCK_COST = UNLOCK_COST
scope.ACTION_LEVEL = ACTION_LEVEL
scope.ACTION_COGS_IN = ACTION_COGS_IN
scope.ACTION_COGS_OUT = ACTION_COGS_OUT
scope.json_decode = json_decode
scope.post = post
scope.STATE_GAME_IN_PROGRESS = STATE_GAME_IN_PROGRESS
scope.STATE_POST_GAME = STATE_POST_GAME
scope.STATE_HERO_SELECTION = STATE_HERO_SELECTION
scope.STATE_STRATEGY = STATE_STRATEGY
end
