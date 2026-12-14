return function(scope)
local use = scope.use

-- shared Act 2 fight logic: who to hit, where to aim, which item to press
local fight = {}

-- every time mark below is kept on the shared clock, which doesn't start over with a new match
local clock = use("assets.dc_shared").now

--#region Items
-- usable items and what each is for; anything missing is passive, a stat switch or a dodger escape
--   role: blink    jump into the fight
--         buff     no-target self buff
--         self     cast on ourselves
--         toggle   switch on while fighting
--         aoe      no-target blast around us (radius from `key`)
--         ground   point AoE (radius from `key`)
--         disable  single-target lockdown
--         nuke     single-target damage
--         pull     drag a target that is out of reach
--         refresh  Refresher, once the big cooldowns are spent
--         heal     sustain between and during fights (self-play only)
--   when: big    only with a hero, boss or 4+ creeps around
--         hurt   only under 55% health
--         mana   only under 45% mana
--         chase  only while the target is out of attack range
--         hero   only on heroes
--   dodge: the dodger saves it for dodging, so nothing else presses it unless the user says so
---@type table<string, {role: string, when?: string, key?: string, dodge?: boolean}>
fight.ITEMS = {
	item_blink = {role = "blink"},
	item_arcane_blink = {role = "blink"},
	item_swift_blink = {role = "blink"},
	item_overwhelming_blink = {role = "blink", key = "radius"},

	item_black_king_bar = {role = "buff", when = "big", dodge = true},
	item_manta = {role = "buff", when = "big", dodge = true},
	item_ghost = {role = "buff", when = "hurt", dodge = true},
	item_book_of_shadows = {role = "self", when = "hurt", dodge = true},
	item_dc_force_boots = {role = "buff", when = "chase", dodge = true},
	item_force_boots = {role = "buff", when = "chase", dodge = true},

	item_crimson_guard = {role = "buff", when = "danger"},
	item_pipe = {role = "buff", when = "danger"},
	item_blade_mail = {role = "buff", when = "close_danger"},
	item_glimmerdark_shield = {role = "buff", when = "danger"},
	item_eternal_shroud = {role = "buff", when = "danger"},
	item_oblivions_locket = {role = "buff", when = "hurt"},
	item_disperser = {role = "self", when = "danger"},
	item_lotus_orb = {role = "self", when = "danger"},
	item_pavise = {role = "self", when = "danger"},
	item_medallion_of_courage = {role = "self", when = "danger"},
	item_glimmer_cape = {role = "self", when = "hurt"},
	item_dc_trickster_cloak = {role = "buff", when = "hurt"},
	item_trickster_cloak = {role = "buff", when = "hurt"},
	item_flicker = {role = "buff", when = "hurt"},
	item_mask_of_madness = {role = "buff"},
	item_satanic = {role = "buff", when = "hurt"},
	item_necronomicon = {role = "buff", when = "big"},
	item_necronomicon_2 = {role = "buff", when = "big"},
	item_necronomicon_3 = {role = "buff", when = "big"},
	item_necronomicon_4 = {role = "buff", when = "big"},
	item_pocket_roshan = {role = "buff", when = "big"},
	item_ancient_janggo = {role = "buff", when = "danger"},
	item_boots_of_bearing = {role = "buff", when = "danger"},
	item_dc_boots_of_bearing = {role = "buff", when = "danger"},
	item_phase_boots = {role = "buff", when = "chase"},
	item_spider_legs = {role = "buff", when = "chase"},
	item_dc_mistwoods_striders = {role = "buff", when = "chase"},
	item_slippers_of_the_abyss = {role = "buff", when = "danger"},
	item_silver_edge = {role = "buff", when = "big"},
	item_invis_sword = {role = "buff", when = "big"},
	-- (its active: spell lifesteal 70% for 5 s, cooldown 30, no health cost - items.json; see "bleeding")
	item_bloodstone = {role = "buff", when = "bleeding"},
	item_minotaur_horn = {role = "buff", when = "danger"},
	item_conjurers_catalyst = {role = "buff", when = "big"},
	item_dc_conjurers_catalyst = {role = "buff", when = "big"},
	item_dc_bronze_legion_gauntlets = {role = "buff", when = "danger"},
	item_dc_crusaders_sabatons = {role = "buff", when = "danger"},
	item_dc_demolitionists_boots = {role = "buff", when = "danger"},
	item_dc_tesla_coil = {role = "buff", when = "danger"},
	item_dc_explosive_spring = {role = "buff", when = "danger"},
	item_dc_ofrenda = {role = "buff", when = "big"},
	item_caduceus = {role = "buff", when = "team_hurt"},
	item_bloodslinger = {role = "buff", when = "danger"},
	item_treads_of_ermacor = {role = "buff", when = "danger", min_cd = 3},
	item_wraith_pact = {role = "self", when = "danger"},
	item_mjollnir = {role = "self", when = "danger"},
	item_solar_crest = {role = "self", when = "danger"},

	item_armlet = {role = "toggle"},
	item_berserkers_sabatons = {role = "toggle"},
	item_revenants_brooch = {role = "toggle"},

	item_shivas_guard = {role = "aoe", key = "blast_radius"},
	item_crellas_crozier = {role = "aoe", key = "active_radius"},
	item_veil_of_discord = {role = "aoe", key = "debuff_radius"},
	item_dc_havoc_hammer = {role = "aoe", key = "range"},
	item_havoc_hammer = {role = "aoe", key = "range"},
	item_dc_ogre_seal_totem = {role = "aoe", key = "radius"},
	item_ogre_seal_totem = {role = "aoe", key = "radius"},
	item_dc_pyrebrand = {role = "aoe", key = "radius"},
	item_watchers_gaze = {role = "aoe", key = "radius"},
	item_gungir = {role = "ground", key = "radius"},
	item_dc_cluster_bomb = {role = "ground", key = "radius"},
	item_blood_grenade = {role = "ground", key = "radius"},
	item_fallen_sky = {role = "ground", key = "impact_radius"},
	item_starforge = {role = "ground", key = "area_of_effect"},

	item_rod_of_atos = {role = "disable", when = "big"},
	item_orchid = {role = "disable", when = "big"},
	item_bloodthorn = {role = "disable", when = "big"},
	item_sheepstick = {role = "disable", when = "big"},
	item_abyssal_blade = {role = "disable", when = "big"},
	item_heavens_halberd = {role = "disable", when = "big"},
	item_skypiercer = {role = "disable", when = "big"},
	item_nullifier = {role = "disable", when = "big"},
	item_diffusal_blade = {role = "disable", when = "big"},
	item_dc_minotaur_horn = {role = "disable", when = "danger"},
	item_cyclone = {role = "disable", when = "hero", dodge = true},
	item_wind_waker = {role = "disable", when = "hero", dodge = true},
	item_harpoon = {role = "pull", when = "big"},

	item_dagon = {role = "nuke"},
	item_dagon_2 = {role = "nuke"},
	item_dagon_3 = {role = "nuke"},
	item_dagon_4 = {role = "nuke"},
	item_dagon_5 = {role = "nuke"},
	item_dc_devils_will = {role = "nuke"},
	item_dc_bandits_arbalest = {role = "nuke"},
	item_ethereal_blade = {role = "nuke", when = "big"},
	item_hand_of_midas = {role = "midas"},

	item_refresher = {role = "refresh"},
	item_refresher_shard = {role = "refresh"},
	item_ex_machina = {role = "refresh"},

	-- sustain: self-play only, the combo leaves these to the player
	item_mekansm = {role = "heal", when = "team_hurt"},
	item_guardian_greaves = {role = "heal", when = "team_hurt"},
	item_dc_tranquil_boots = {role = "heal", when = "sustain_hp"},
	item_tranquil_boots = {role = "heal", when = "sustain_hp"},
	item_dark_carnival_health_potion = {role = "heal", when = "hurt"},
	item_magic_wand = {role = "heal", when = "wand", charges = 6},
	item_magic_stick = {role = "heal", when = "wand", charges = 4},
	item_holy_locket = {role = "heal", when = "wand", charges = 5},
	item_faerie_fire = {role = "heal", when = "low_hp"},
	item_greater_faerie_fire = {role = "heal", when = "low_hp"},
	item_cheese = {role = "heal", when = "low_hp"},
	item_royale_with_cheese = {role = "heal", when = "low_hp"},
	item_bottle = {role = "heal", when = "hurt", charges = 1, skip_mod = "modifier_bottle_regeneration"},
	item_flask = {role = "heal", when = "ooc_hurt", skip_mod = "modifier_flask_healing"},
	item_clarity = {role = "heal", when = "ooc_mana", skip_mod = "modifier_clarity_potion"},
	item_enchanted_mango = {role = "heal", when = "mana"},
	item_dark_carnival_goblins_greed_bag_of_gold = {role = "heal", when = "always"},
	item_wand_of_the_brine = {role = "self", when = "hurt"},
	item_urn_of_shadows = {role = "heal", when = "hurt", charges = 1, skip_mod = "modifier_item_urn_heal"},
	item_spirit_vessel = {role = "heal", when = "hurt", charges = 1, skip_mod = "modifier_item_spirit_vessel_heal"},
	item_essence_distiller = {role = "heal", when = "hurt", charges = 1},
	item_soul_ring = {role = "heal", when = "soul_mana"},
	item_arcane_boots = {role = "heal", when = "team_mana"},
	item_dark_carnival_mana_potion = {role = "heal", when = "mana"},
}

-- The combo's item list, in menu order: openers, lockdown, damage, then buffs. Off by default:
-- what the dodger keeps for dodging.
fight.COMBO_ITEMS = {
	"item_blink", "item_overwhelming_blink", "item_swift_blink", "item_arcane_blink",
	"item_sheepstick", "item_abyssal_blade", "item_rod_of_atos", "item_orchid", "item_bloodthorn",
	"item_heavens_halberd", "item_skypiercer", "item_nullifier", "item_diffusal_blade", "item_dc_minotaur_horn", "item_harpoon",
	"item_dagon_5", "item_dagon_4", "item_dagon_3", "item_dagon_2", "item_dagon",
	"item_dc_devils_will", "item_ethereal_blade", "item_gungir", "item_starforge", "item_shivas_guard",
	"item_crellas_crozier", "item_veil_of_discord", "item_dc_havoc_hammer", "item_dc_ogre_seal_totem", "item_watchers_gaze",
	"item_refresher", "item_refresher_shard", "item_hand_of_midas",
	"item_crimson_guard", "item_pipe", "item_blade_mail", "item_lotus_orb", "item_pavise", "item_glimmer_cape",
	"item_dc_trickster_cloak", "item_disperser", "item_wraith_pact", "item_caduceus", "item_bloodslinger", "item_dc_ofrenda",
	"item_mask_of_madness", "item_armlet", "item_berserkers_sabatons", "item_revenants_brooch", "item_satanic", "item_mjollnir", "item_solar_crest",
	"item_bloodstone", "item_silver_edge", "item_invis_sword", "item_necronomicon", "item_necronomicon_2", "item_necronomicon_3", "item_necronomicon_4",
	"item_ancient_janggo", "item_boots_of_bearing", "item_dc_boots_of_bearing", "item_phase_boots", "item_slippers_of_the_abyss",
	"item_black_king_bar", "item_manta", "item_ghost", "item_dc_force_boots", "item_cyclone", "item_wind_waker",
}

-- the order items are tried in during a fight: get there, lock them down, then everything else
local ROLE_RANK = {heal = 0, blink = 1, toggle = 2, buff = 3, self = 3, disable = 4, pull = 4, ground = 5, aoe = 5, nuke = 6, midas = 7, refresh = 9}

-- items whose picture isn't named after the item
local ITEM_TEXTURE = {
	item_dc_boots_of_bearing = "boots_of_bearing", item_dc_tranquil_boots = "tranquil_boots", item_dc_force_boots = "force_boots",
	item_dc_minotaur_horn = "minotaur_horn", item_dc_havoc_hammer = "havoc_hammer", item_necronomicon_4 = "demonicon",
	item_dc_trickster_cloak = "trickster_cloak", item_dc_ogre_seal_totem = "ogre_seal_totem", item_dc_ofrenda = "ofrenda",
	item_dc_devils_will = "dark_carnival_game_mode/devils_will",
	item_dark_carnival_health_potion = "dark_carnival_game_mode/dark_carnival_health_potion",
	item_dark_carnival_mana_potion = "dark_carnival_game_mode/dark_carnival_mana_potion",
}

---@param name string
---@return string
function fight.item_icon_path(name)
	return "panorama/images/items/" .. (ITEM_TEXTURE[name] or name:sub(6)) .. "_png.vtex_c"
end

---@param name string
---@return string
function fight.spell_icon_path(name)
	return "panorama/images/spellicons/" .. name:gsub("_dc$", "") .. "_png.vtex_c"
end
--#endregion

--#region Units
local INVULNERABLE = Enum.ModifierState.MODIFIER_STATE_INVULNERABLE
local UNTARGETABLE = Enum.ModifierState.MODIFIER_STATE_UNTARGETABLE
local OUT_OF_GAME = Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME
local MAGIC_IMMUNE = Enum.ModifierState.MODIFIER_STATE_MAGIC_IMMUNE
local SILENCED = Enum.ModifierState.MODIFIER_STATE_SILENCED
local MUTED = Enum.ModifierState.MODIFIER_STATE_MUTED
local HEXED = Enum.ModifierState.MODIFIER_STATE_HEXED

local function disabled(npc)
	return NPC.IsStunned(npc) or NPC.HasState(npc, HEXED)
end

-- last two sightings of each unit, to lead moving targets
local seen = {}

---@param npc CNPC
---@param now number? the shared clock, when the caller already has it
---@param key integer? the unit's entity index, when the caller already has it
---@return number x, number y, number vx, number vy, number z
local function motion(npc, now, key)
	local pos = Entity.GetAbsOrigin(npc)
	now = now or clock()
	key = key or Entity.GetIndex(npc)
	local s = seen[key]
	if not s then
		seen[key] = {x = pos.x, y = pos.y, t = now, vx = 0, vy = 0}
		return pos.x, pos.y, 0, 0, pos.z
	end
	local dt = now - s.t
	if dt > 0.05 then
		if dt < 0.6 then
			-- smoothed, so one stutter step doesn't throw the aim
			s.vx = s.vx * 0.4 + (pos.x - s.x) / dt * 0.6
			s.vy = s.vy * 0.4 + (pos.y - s.y) / dt * 0.6
		else
			s.vx, s.vy = 0, 0
		end
		s.x, s.y, s.t = pos.x, pos.y, now
	end
	return pos.x, pos.y, s.vx, s.vy, pos.z
end

-- Per-match memory, dropped when a match ends: entity indexes are handed out again in the next one,
-- and a mark left under the old index would stick to a stranger.
---@type fun()[]
local forgetters = {}

function fight.forget()
	seen = {}
	for _, drop in ipairs(forgetters) do drop() end
end

---@param npc CNPC
---@return boolean
local function hittable(npc)
	return Entity.IsAlive(npc) and not Entity.IsDormant(npc) and not NPC.IsWaitingToSpawn(npc)
		and not NPC.HasState(npc, INVULNERABLE) and not NPC.HasState(npc, UNTARGETABLE) and not NPC.HasState(npc, OUT_OF_GAME)
end

-- Every enemy worth hitting near `center`, with how much each one matters. Heroes count most so
-- that in the FFA arena a hero standing in a creep pack still decides the aim.


-- Big Top Brawl: the other players stay on our team but are the ones to fight
fight.brawl = false

-- crates/vases are loot; Cogliacci daggers and bounce balls are hazard movers, not attack targets
local NOT_A_TARGET = {
	npc_dota_thinker = true, npc_dota_crate = true, npc_dota_vase = true,
	npc_dota_cogliacci_impalement_dagger = true, npc_dota_cogliacci_bounce_ball = true,
}
-- finale bosses (the automatons, Cogliacci) by name too, in case the flags don't say so; asked once per name
local BIG_NAME = {}
local function big_name(name)
	local big = BIG_NAME[name]
	if big == nil then
		big = name:find("_automaton$") ~= nil or name:find("cogliacci", 1, true) ~= nil
		BIG_NAME[name] = big
	end
	return big
end
-- The ones worth going for before the creeps: bosses and the hero-like "nightmare" bosses whose kill is
-- the reward (second test, 2026-12-08: the hero cut down creeps with those standing next to it). The
-- event's units aren't in the cheat's data files, so this goes by the game's own flags and, in case
-- they don't say so, by the names seen in that test's log.
local PRIZE_WORDS = {"undead_tusk", "faceless_void", "death_prophet", "primal_beast", "roshan"}

-- Enemies that cannot move ("MovementCapabilities" "DOTA_UNIT_CAP_MOVE_NONE" in the mode's
-- npc_units_custom.txt, dota_addons/dark_carnival) and hit by a telegraphed strike, with how far the
-- strike reaches. The tentacle has no attack at all ("DOTA_UNIT_CAP_NO_ATTACK"), yet reports an attack
-- range of 700 and 350+ damage: the fight code took it for a melee mob of threat 12 with a reach of 800,
-- and Venomancer (range 450) kept backing off from it, and from the creeps beside it, for the whole stage
-- (fifth test, 2026-12-09). It counts as a hero for targeting ("ConsideredHero" "1"), which made it a
-- "prize" to go for as well: both at once was the running back and forth. Running from one of these is
-- no use (it does not follow); its strike is dodged on the danger map.
fight.STATIC_STRIKERS = {
	-- dark_carnival_tendril_of_beyond_strike: cast range 700, strike_radius 150, cast point 1.2, cooldown 3
	npc_dota_dark_carnival_tendril_of_beyond = 850,
	-- pie_catapult_pie_launch: radius 275 at the target, cast point 0.7, cooldown 5 (cast range 5000,
	-- attack range 1500: the reach to keep out of when there is a choice)
	npc_dota_pie_catapult = 1500,
}

-- Bosses whose blow comes too fast to step out of once it starts: how far from them it lands, and the
-- ability. The Lifestealer automaton's Swipe (npc_abilities_custom.txt): cast range and radius 500, 80
-- degrees, about 0.6 s from start to blow, every 2 s. In the eighteenth test (2026-12-09) a ranged hero,
-- shooting from 450, saw every swipe coming (the cleave warning) and stepped out of none in time: 240 to
-- walk in 0.6 s. A ranged hero stays outside the reach while the blow is ready and goes in to shoot while
-- it cools down (combat_step).
fight.MELEE_REACH = {
	npc_dota_life_stealer_automaton = {reach = 500, ability = "dark_carnival_life_stealer_automaton_swipe"},
	-- The frog shaman's Swing: a point within 400 and damage_radius 115, every 4 s, 300-324 a hit; his Fish Hex
	-- (2 s) holds the hero for it. In the twenty-second test (2026-12-09) a ranged hero shot him from 450 and took
	-- three swings in twelve seconds.
	npc_dota_dark_carnival_frog_shaman = {reach = 515, ability = "dark_carnival_frog_shaman_swing"},
}

-- How far from this unit (centre to centre) a ranged hero stays right now: past its blow while the blow is
-- ready or nearly (under 0.8 s left); nil when there is no such blow or it cools down. Whether the reach
-- counts the hero's hull is [unclear]: the hull and 20 on are kept. (A hero with 450 range still shoots
-- from there: range is counted edge to edge, the automaton's hull is large.)
function fight.reach_keep(hero, u)
	local mr = u.name and fight.MELEE_REACH[u.name]
	if not mr then return nil end
	local ab = NPC.GetAbility(u.npc, mr.ability)
	if not ab then return nil end
	local ok, cd = pcall(Ability.GetCooldown, ab)
	if not ok or (cd or 0) >= 0.8 then return nil end
	return mr.reach + (NPC.GetHullRadius(hero) or 24) + 20
end

local function prize_unit(npc, name)
	if big_name(name) or NPC.IsBoss(npc) or NPC.IsRoshan(npc) or NPC.IsConsideredHero(npc) then return true end
	for _, w in ipairs(PRIZE_WORDS) do
		if name:find(w, 1, true) then return true end
	end
	return false
end

-- This scan is most of what the script asks the game for: 18 engine calls per unit, once or several
-- times per think. Two things take that down without changing what comes back:
--
-- 1. What doesn't change while a unit lives (its name, hero or boss, its hull) is asked once per unit,
--    not on every scan. Kept under the entity index together with the handle: an index handed out
--    again brings another handle, and the facts are read afresh. Emptied every few seconds.
local facts, facts_until = {}, 0
-- 2. One think asks for the enemies several times (around the hero, along the way to the exit, around
--    a spot, for the count alone). A unit's record is the same whichever question finds it, so it is
--    put together once per game tick. Each answer still gets its own copy of the record: callers
--    write their own fields (reach, threat) into what they are given.
local tick_at, tick_real, tick_records = -1, 0, {}
forgetters[#forgetters + 1] = function()
	facts, facts_until, tick_at, tick_records = {}, 0, -1, {}
end

---@return table|false record false for a unit that is not a target right now
local function unit_record(npc, now)
	local idx = Entity.GetIndex(npc)
	local rec = tick_records[idx]
	if rec ~= nil then return rec end
	local f = facts[idx]
	if not f or f.npc ~= npc then
		local name = NPC.GetUnitName(npc)
		local is_hero = NPC.IsHero(npc)
		f = {npc = npc, name = name, skip = NOT_A_TARGET[name] == true, hero = is_hero,
			big = is_hero or big_name(name) or NPC.IsBoss(npc) or NPC.IsAncient(npc),
			prize = not is_hero and not fight.STATIC_STRIKERS[name] and prize_unit(npc, name),
			hull = NPC.GetHullRadius(npc) or 24}
		facts[idx] = f
	end
	if f.skip or not hittable(npc) then
		tick_records[idx] = false
		return false
	end
	local x, y, vx, vy, oz = motion(npc, now, idx)
	local hp, max = Entity.GetHealth(npc), math.max(1, Entity.GetMaxHealth(npc))
	-- finish off what is already low
	local weight = (f.hero and 4 or f.big and 3 or 1) + (1 - hp / max) * 0.5
	-- a local server shows units in the dark too, but only visible ones can be targeted
	rec = {npc = npc, name = f.name, x = x, y = y, z = oz, vx = vx, vy = vy, hero = f.hero, big = f.big, hp = hp,
		prize = f.prize,
		weight = weight, hull = f.hull, immune = NPC.HasState(npc, MAGIC_IMMUNE), visible = NPC.IsVisible(npc)}
	tick_records[idx] = rec
	return rec
end

---@param hero CHero
---@param center Vector
---@param radius number
---@return table[]
function fight.enemies(hero, center, radius)
	local out = {}
	local team = Entity.GetTeamNum(hero)
	local list = NPCs.InRadius(center, radius, team, Enum.TeamType.TEAM_ENEMY, true, true) or {}
	if fight.brawl then
		for _, npc in ipairs(NPCs.InRadius(center, radius, team, Enum.TeamType.TEAM_FRIEND, true, true) or {}) do
			if npc ~= hero and NPC.IsHero(npc) and not NPC.IsIllusion(npc) then list[#list + 1] = npc end
		end
	end
	local now = clock()
	-- a new game tick, or the game clock standing still while real time goes on: the records start over
	local real = os.clock()
	if now ~= tick_at or real - tick_real > 0.05 then tick_at, tick_real, tick_records = now, real, {} end
	if now >= facts_until then facts, facts_until = {}, now + 4 end
	for _, npc in ipairs(list) do
		local rec = unit_record(npc, now)
		if rec then
			out[#out + 1] = {npc = rec.npc, name = rec.name, x = rec.x, y = rec.y, z = rec.z, vx = rec.vx, vy = rec.vy,
				hero = rec.hero, big = rec.big, hp = rec.hp, weight = rec.weight, hull = rec.hull, immune = rec.immune,
				visible = rec.visible, prize = rec.prize}
		end
	end
	return out
end

---@param hero CHero
---@return number, number
local function origin(hero)
	local p = Entity.GetAbsOrigin(hero)
	return p.x, p.y
end

local function dist(ax, ay, bx, by)
	local dx, dy = ax - bx, ay - by
	return math.sqrt(dx * dx + dy * dy)
end
--#endregion

--#region Aiming
local RADIUS_KEYS = {"radius", "aoe_radius", "area_of_effect", "impact_radius", "blast_radius", "explosion_radius",
	"damage_radius", "active_radius", "debuff_radius", "light_strike_array_aoe", "hit_radius", "trap_radius",
	"whirling_radius", "starfall_radius", "shock_radius", "torrent_radius", "slow_radius", "burn_radius", "aoe", "radius_tooltip",
	"leap_radius"}
local WIDTH_KEYS = {"width", "end_radius", "collision_radius", "start_radius", "arrow_width", "wave_width", "dragon_slave_width_end",
	"spear_width", "blast_width_end", "ghostship_width", "radius_end", "width_end", "hook_width"}
local LENGTH_KEYS = {"distance", "length", "range", "dash_range", "arrow_range", "dragon_slave_distance", "spear_range",
	"travel_distance", "ghostship_distance", "blast_range", "max_distance"}
local SPEED_KEYS = {"speed", "projectile_speed", "arrow_speed", "wave_speed", "dragon_slave_speed", "spear_speed", "travel_speed"}

-- never pressed on their own: second halves of two-part spells, Invoker orbs, invis, swaps,
-- tree and clone spells, and the revive-spot picker
local SKIP = {"_stop$", "_release$", "_end$", "_cancel$", "^kunkka_return", "return_chakram", "^invoker_quas", "^invoker_wex",
	"^invoker_exort", "^invoker_invoke", "ghost_walk", "^mirana_invis", "switch_weapons", "timber_chain", "minefield_sign",
	"companion_run", "crystal_clone", "^hoodwink_sharpshooter", "switch_stance", "^mirana_leap", "^dark_carnival_respawn$",
	"^largo_amphibian_rhapsody", "^largo_song_", "^dc_largo_song_",
	-- Largo's song and its notes are played by fight.largo_step (names as the v2.4.2 script by another author has them)
	"amphibian_rhapsody", "largo_song", "bullbelly", "hotfeet", "island_elixir", "good_vibrations"}
-- spells that save a life: only on ourselves, only when it is about to end
local SAVES = {shallow_grave = true, false_promise = true}

-- both answers depend on the name alone, and the fight loop asks for all 24 ability slots on every think
local skipped_by_name, save_by_name = {}, {}

---@param name string
---@return boolean
function fight.skipped(name)
	local known = skipped_by_name[name]
	if known ~= nil then return known end
	local base = name:gsub("_dc$", "")
	known = false
	for _, pattern in ipairs(SKIP) do
		if base:find(pattern) then known = true break end
	end
	skipped_by_name[name] = known
	return known
end

-- For the skill leveler: skipped by the generic caster but cast all the same - Largo's Amphibian Rhapsody
-- and basic spells go through fight.largo_step, so their points are not held back (v2.4.2 script by another
-- author)
---@param name string
---@return boolean
function fight.train_skipped(name)
	local ln = (name or ""):lower()
	if ln:find("largo", 1, true) and (ln:find("frogstomp", 1, true) or ln:find("croak", 1, true) or ln:find("lick", 1, true)
		or ln:find("amphibian", 1, true) or ln:find("rhapsody", 1, true)) then
		return false
	end
	return fight.skipped(name)
end

local function is_save(name)
	local known = save_by_name[name]
	if known ~= nil then return known end
	local base = name:gsub("_dc$", "")
	known = false
	for key in pairs(SAVES) do
		if base:find(key, 1, true) then known = true break end
	end
	save_by_name[name] = known
	return known
end

local B_HIDDEN, B_PASSIVE, B_NO_TARGET, B_UNIT, B_POINT, B_AOE = 1, 2, 4, 8, 16, 32
-- only the low bits; the high ones moved between patches and don't match the docs
local B_TOGGLE, B_DIRECTIONAL, B_ATTACK = 512, 1024, 131072
local TEAM_ENEMY_BIT = 2

local function has(flags, bit)
	return flags % (bit * 2) >= bit
end

---@param ability CAbility
---@param keys string[]
---@return number
local function special(ability, keys)
	local level = math.max(1, Ability.GetLevel(ability))
	for _, key in ipairs(keys) do
		local v = Ability.GetLevelSpecialValueFor(ability, key, level)
		if v and v > 0 then return v end
	end
	return 0
end

-- Values that make a self-centred spell a crowd spell: what it does grows with every unit it catches. The
-- mode's Overwhelming Odds (Legion Commander): 40-130 to each enemy plus 14-20 for every unit caught
-- ("damage_per_unit"), radius 600, cast point 0.3, cooldown 13, a 100% slow for 0.3 s; Void Spirit's
-- Resonant Pulse: a shield per unit hit ("absorb_per_unit_hit") - npc_abilities_custom.txt of the event,
-- read 2026-12-09.
fight.CROWD_KEYS = {"damage_per_unit", "absorb_per_unit_hit"}

-- How to aim a spell, read from its own flags and values so any hero works.
---@param ability CAbility
---@return {kind: string, radius: number, width: number, length: number, speed: number, delay: number, range: number, crowd?: boolean}|nil
local function read_spell_info(ability)
	-- live behaviour (from_static_data = false, the documented default), so a souvenir or affix that turns
	-- a passive into a pressable spell (Axe's Counter Helix) counts as active: a passive or attack bit only
	-- rules a spell out when no active bit is set (from the v2.4.2 script by another author)
	local flags = Ability.GetBehavior(ability, false) or 0
	local has_active = has(flags, B_NO_TARGET) or has(flags, B_POINT) or has(flags, B_UNIT) or has(flags, B_TOGGLE)
	if (has(flags, B_PASSIVE) or has(flags, B_ATTACK)) and not has_active then return nil end
	local info = {
		radius = special(ability, RADIUS_KEYS),
		width = 0, length = 0,
		speed = special(ability, SPEED_KEYS),
		delay = Ability.GetCastPoint(ability, true) or 0,
		range = Ability.GetCastRange(ability) or 0,
	}
	local enemy_unit = has(flags, B_UNIT) and has(Ability.GetTargetTeam(ability) or 0, TEAM_ENEMY_BIT)
	-- Dark Seer's Ion Shell targets both teams (npc_abilities.json, 2026-12-08), so it read as an enemy
	-- spell and went on a creep: it is a carrier buff for a friendly body (from the v2.4 script)
	local ability_name = Ability.GetName(ability)
	if ability_name:find("ion_shell", 1, true) then
		info.kind = "shell"
		return info
	end
	-- an active Counter Helix may carry no radius value of its own (v2.4.2 uses 275 then)
	if info.radius <= 0 and ability_name:find("counter_helix", 1, true) then info.radius = 275 end
	if is_save(Ability.GetName(ability)) then
		info.kind = "save"
	elseif has(flags, B_TOGGLE) then
		info.kind = "toggle"
	elseif enemy_unit and has(flags, B_POINT) then
		-- unit-or-point spells (Dragon Slave, Venomous Gale...) hit more when aimed at the ground
		info.width = special(ability, WIDTH_KEYS)
		if info.width > 0 or (info.speed > 0 and info.radius > 0 and info.radius <= 200) then
			info.kind = "line"
			info.width = math.max(info.width, info.radius * 2)
			info.length = math.max(special(ability, LENGTH_KEYS), info.range)
		elseif info.radius > 0 then
			info.kind = "ground"
		else
			info.kind = "unit"
		end
	elseif enemy_unit then
		info.kind = "unit"
	elseif has(flags, B_UNIT) and not has(flags, B_POINT) then
		info.kind = "self"
	elseif has(flags, B_POINT) then
		info.width = special(ability, WIDTH_KEYS)
		-- a projectile with a small radius is a skillshot line, not a circle on the ground; one marked AOE
		-- lands as a circle where it is aimed (Timbersaw's Chakram, radius 200 and speed 900, was read as
		-- a line: dropped on one unit with the rest of a 1200-long corridor counted, not on the pack)
		local projectile = info.speed > 0 and info.radius > 0 and info.radius <= 200 and not has(flags, B_AOE)
		if projectile then info.width = math.max(info.width, info.radius * 2) end
		if has(flags, B_DIRECTIONAL) or projectile or (info.width > 0 and not has(flags, B_AOE)) then
			info.kind = "line"
			info.length = math.max(special(ability, LENGTH_KEYS), info.range)
			if info.width <= 0 then info.width = 150 end
		else
			info.kind = "ground"
		end
	elseif has(flags, B_NO_TARGET) then
		info.kind = info.radius > 0 and "around" or "buff"
		-- a crowd spell: it gives more for every unit it catches (fight.CROWD_KEYS)
		if info.kind == "around" then info.crowd = special(ability, fight.CROWD_KEYS) > 0 end
	else
		return nil
	end
	return info
end

-- Reading it takes up to ~50 special-value lookups, and the fight loop asks for every spell on every
-- think. The answer is kept per ability for a second (and dropped at once when the spell is levelled),
-- which is soon enough for an augment or a talent to show. Callers must not change the table.
local info_cache = {}
forgetters[#forgetters + 1] = function() info_cache = {} end

---@return {kind: string, radius: number, width: number, length: number, speed: number, delay: number, range: number, crowd?: boolean}|nil
function fight.spell_info(ability)
	local key, level, now = Entity.GetIndex(ability), Ability.GetLevel(ability), clock()
	local c = info_cache[key]
	if c and c.level == level and now < c.until_t and c.name == Ability.GetName(ability) then return c.info or nil end
	local info = read_spell_info(ability)
	info_cache[key] = {name = Ability.GetName(ability), level = level, until_t = now + 1, info = info or false}
	return info
end

-- where a unit will be after `delay` seconds plus the flight time from (fx, fy)
local function lead(u, fx, fy, delay, speed)
	local t = delay
	if speed and speed > 0 then t = t + dist(fx, fy, u.x, u.y) / speed end
	t = math.min(t, 1.2)
	return u.x + u.vx * t, u.y + u.vy * t
end

local function circle_score(units, cx, cy, radius, delay)
	local score, hits = 0, 0
	for _, u in ipairs(units) do
		local px, py = lead(u, cx, cy, delay)
		if dist(px, py, cx, cy) <= radius + u.hull * 0.5 then
			score, hits = score + u.weight, hits + 1
		end
	end
	return score, hits
end

-- Best centre for a circle: try every unit, the middle of every close pair and the middle of
-- everything around each unit, keep the spot that covers the most weight in range.
-- With no projectile speed a unit's lead doesn't depend on where the circle goes, so every unit is
-- led once and the candidates (there can be n*n/2 of them in a pack) are scored on plain numbers.
---@return number|nil x, number|nil y, number score, number hits
function fight.best_circle(hx, hy, units, radius, range, delay, focus)
	local n = #units
	local px, py, reach, weight = {}, {}, {}, {}
	for i = 1, n do
		local u = units[i]
		px[i], py[i] = lead(u, hx, hy, delay)
		reach[i], weight[i] = radius + u.hull * 0.5, u.weight
	end
	local cxs, cys, count = {}, {}, 0
	local pair_reach = radius * 2
	for i = 1, n do
		local ax, ay = px[i], py[i]
		count = count + 1
		cxs[count], cys[count] = ax, ay
		local sx, sy, near = 0, 0, 0
		for j = 1, n do
			local bx, by = px[j], py[j]
			if dist(ax, ay, bx, by) <= pair_reach then
				sx, sy, near = sx + bx, sy + by, near + 1
				if j > i then
					count = count + 1
					cxs[count], cys[count] = (ax + bx) / 2, (ay + by) / 2
				end
			end
		end
		if near > 1 then
			count = count + 1
			cxs[count], cys[count] = sx / near, sy / near
		end
	end
	local best, bx, by, bhits = -1, nil, nil, 0
	for k = 1, count do
		local cx, cy = cxs[k], cys[k]
		local d = dist(hx, hy, cx, cy)
		if d > range and d > 0 then
			-- pull it back into range along the same line; the far edge still reaches
			cx, cy = hx + (cx - hx) / d * range, hy + (cy - hy) / d * range
		end
		local score, hits = 0, 0
		for i = 1, n do
			local dx, dy = px[i] - cx, py[i] - cy
			local r = reach[i]
			if dx * dx + dy * dy <= r * r then score, hits = score + weight[i], hits + 1 end
		end
		-- missing the focus costs by who it is: a creep focus no longer drags an AoE off the pack
		-- (weights from the v2.4 script by another author, 2026-12-08)
		if focus and dist(focus.x, focus.y, cx, cy) > radius then
			score = score * (focus.hero and 0.55 or (focus.big and 0.78 or 0.94))
		end
		-- a tie goes to the closer spot
		score = score - d * 0.0001
		if score > best then best, bx, by, bhits = score, cx, cy, hits end
	end
	return bx, by, best, bhits
end

-- Best direction for a line from the hero: aim at each unit and count who else is in the lane.
function fight.best_line(hx, hy, units, width, length, speed, delay, focus)
	local best, tx, ty, bhits = -1, nil, nil, 0
	for _, aim in ipairs(units) do
		local ax, ay = lead(aim, hx, hy, delay, speed)
		local d = dist(hx, hy, ax, ay)
		if d > 1 and d <= length + 100 then
			local dx, dy = (ax - hx) / d, (ay - hy) / d
			local score, hits, hit_focus = 0, 0, false
			for _, u in ipairs(units) do
				local px, py = lead(u, hx, hy, delay, speed)
				local along = (px - hx) * dx + (py - hy) * dy
				local side = math.abs((px - hx) * dy - (py - hy) * dx)
				if along >= 0 and along <= length and side <= width / 2 + u.hull * 0.5 then
					score, hits = score + u.weight, hits + 1
					if focus and u.npc == focus.npc then hit_focus = true end
				end
			end
			-- only a lane that misses the focus pays, and by who the focus is (it used to be every lane not
			-- aimed straight at it, focus inside or not; weights from the v2.4 script, 2026-12-08)
			if focus and not hit_focus then score = score * (focus.hero and 0.78 or (focus.big and 0.88 or 0.95)) end
			if score > best then best, tx, ty, bhits = score, ax, ay, hits end
		end
	end
	return tx, ty, best, bhits
end

---@return table|nil
function fight.nearest(x, y, units)
	local best, pick = math.huge, nil
	for _, u in ipairs(units) do
		local d = dist(x, y, u.x, u.y)
		if d < best then best, pick = d, u end
	end
	return pick
end

-- Who a single-target spell should go on: the focus if it's in reach, otherwise whoever has
-- the most company (for bounces and splashes) or matters most.
function fight.best_unit(hx, hy, units, range, radius, focus, magic)
	if focus and focus.visible ~= false and dist(hx, hy, focus.x, focus.y) <= range + 150 and not (magic and focus.immune) then return focus end
	local best, pick = -1, nil
	for _, u in ipairs(units) do
		if not (magic and u.immune) and u.visible ~= false then
			local d = dist(hx, hy, u.x, u.y)
			local score = u.weight
			if radius > 0 then score = circle_score(units, u.x, u.y, radius, 0) end
			if d > range + 150 then score = score * 0.3 end
			if disabled(u.npc) then score = score * 0.7 end
			score = score - d * 0.0002
			if score > best then best, pick = score, u end
		end
	end
	return pick
end
--#endregion

--#region Casting
-- One fight snapshot, built once per tick by the caller.
---@class FightCtx
---@field kiting? boolean
---@field caster? boolean
---@field trapped? boolean
---@field _ally_done? boolean
---@field _ally_hp? number
---@field _ally_mana? number
---@field _ally_unit? CNPC
---@field hero CHero
---@field player CPlayer
---@field units table[]
---@field focus table|nil
---@field big boolean        a hero, a boss or a crowd is in the fight
---@field hp number          our health share, 0..1
---@field mana number        our mana share, 0..1
---@field tag string         order identifier, so the dodger and the other scripts can tell us apart
---@field push boolean|nil   when true, pushes orders to OnPrepareUnitOrders so external dodgers see them
---@field min_hits number    how many creeps an AoE has to catch when there is no hero in it
---@field max_cast_point number|nil  on the run: only spells with a cast point up to this (fight_step's opts.max_cp)
---@field dodge_only boolean|nil  Umbrella's dodger walks the hero: only what doesn't stop its walk (dodge_cast)
---@field dodge_safe boolean|nil  while dodging: nothing lands where the hero stands within a second

---@param hero CHero
---@param units table[]
---@param focus table|nil
---@param tag string
---@param push boolean|nil
---@return FightCtx
function fight.context(hero, units, focus, tag, push)
	local big, heroes = false, 0
	for _, u in ipairs(units) do
		if u.big then big = true end
		if u.hero then heroes = heroes + 1 end
	end
	if #units >= 4 then big = true end
	return {
		hero = hero, player = Players.GetLocal(), units = units, focus = focus, big = big, heroes = heroes,
		hp = Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero)),
		mana = NPC.GetMana(hero) / math.max(1, NPC.GetMaxMana(hero)),
		tag = tag, push = push == true, min_hits = 2,
	}
end

-- an order just sent hasn't started the cooldown yet; don't send it twice
local sent = {}
forgetters[#forgetters + 1] = function() sent = {} end

-- Marked before the cast is sent, not after: the cast comes back through OnUnitOrderAdded (without its
-- identifier), and if that happens within the call, a mark made after it is too late and the bot takes
-- its own spell for another script's order and stands down (the smoke test's mock does it so; in the
-- game it is not known which).
local function mark(ability)
	sent[Entity.GetIndex(ability)] = clock()
end
fight.mark = mark

-- Was this ability (or item) cast by us within `window` seconds? For the order callbacks: our own casts
-- come back there without their identifier (see ext.on_order).
function fight.sent_recently(ability, window)
	local last = ability and sent[Entity.GetIndex(ability)]
	return last ~= nil and clock() - last < (window or 2.0)
end

-- Spells that provide high value even on a single chasing target (wards, mines, persistent AoE zones,
-- and an active Counter Helix: from the v2.4.2 script by another author)
local SINGLE_OK = {"plague_ward", "land_mines", "sticky_bomb", "the_calling", "frogstomp", "shrapnel", "ion_shell", "counter_helix"}

local function single_ok_spell(ability)
	local name = Ability.GetName(ability) or ""
	for _, kw in ipairs(SINGLE_OK) do
		if name:find(kw, 1, true) then return true end
	end
	return false
end

local function ready(hero, ability)
	if not ability or Ability.GetLevel(ability) <= 0 or Ability.IsHidden(ability) then return false end
	local last = sent[Entity.GetIndex(ability)]
	if last and clock() - last < 0.32 + (Ability.GetCastPoint(ability, true) or 0) then return false end
	return Ability.IsCastable(ability, NPC.GetMana(hero))
end

-- a chakram keeps burning mana until called back; where ours landed, when it gets there, and since
-- when one we didn't throw has been out
local CHAKRAMS = {{"shredder_chakram", "shredder_return_chakram"}, {"shredder_chakram_2", "shredder_return_chakram_2"}}
local chakram_spot, chakram_lands, chakram_seen = {}, {}, {}
forgetters[#forgetters + 1] = function() chakram_spot, chakram_lands, chakram_seen = {}, {}, {} end

local function cast_point(ability, x, y, ctx)
	local hpos = Entity.GetAbsOrigin(ctx.hero)
	mark(ability)
	Ability.CastPosition(ability, Vector(x, y, hpos.z), false, ctx.push == true, true, ctx.tag)
	local name = Ability.GetName(ability)
	if name:find("^shredder_chakram") then
		chakram_spot[name] = Vector(x, y, hpos.z)
		-- it flies at 900 (npc_abilities.json, 2026-12-08) once the cast point is over
		local fly = math.sqrt((x - hpos.x) ^ 2 + (y - hpos.y) ^ 2) / 900
		chakram_lands[name] = clock() + (Ability.GetCastPoint(ability, true) or 0.15) + fly
	end
	return true
end

local function attack_damage(hero)
	return (NPC.GetMinDamage(hero) or 0) + (NPC.GetBonusDamage(hero) or 0)
end

-- Hit points the spell would land on, minus one swing: when a single attack finishes everything
-- it hits, the spell is wasted.
local function hp_in(units, hits_of, hero)
	local total = 0
	for _, u in ipairs(units) do
		if hits_of(u) then total = total + (u.big and math.huge or u.hp) end
	end
	return total - attack_damage(hero) * 1.2
end

-- Ultimates and long cooldowns wait for a hero, a boss or a real pack.
local function precious(ability)
	if Ability.IsUltimate(ability) then return true end
	return (Ability.GetCooldownLength(ability) or 0) >= 30
end

-- Real stakes for a precious spell: a boss or a hero in the fight, a real pack around the hero, or the
-- hero in trouble. Hits to kill are worked out from the hero's attack (from the v2.4 script by another
-- author: ultimates used to go on a nearly cleared pack). Any ancient creep used to count as a boss, and
-- every wave has a captain: Legion Commander's Gladiators Unite went off 3 s into each stage on the
-- first five creeps (second test, 2026-12-08). Ancients now weigh 2.5 creeps in the pack instead.
-- `single`: the one unit a single-target ultimate would go on (Laguna Blade): a big one, a hero, or
-- one that takes many swings.
local function precious_ok(ctx, single)
	local swing = math.max(45, attack_damage(ctx.hero))
	if single then
		return single.big or single.hero or (single.hp or 0) / swing > 6
	end
	local hx, hy = origin(ctx.hero)
	local pack, near = 0, 0
	for _, u in ipairs(ctx.units or {}) do
		if u.hero or (u.big and (big_name(u.name or "") or NPC.IsBoss(u.npc))) then return true end
		if dist(hx, hy, u.x, u.y) <= 900 then
			near = near + 1
			if (u.hp or 0) / swing > 1.6 then pack = pack + (u.big and 2.5 or 1) end
		end
	end
	if ctx.hp < 0.4 and near >= 3 then return true end
	return pack >= 7
end

-- An AoE is worth it when it catches a hero or boss, enough creeps, or 1 meaningful target while kiting / as a caster.
local function worth(score, hits, ctx, ability)
	if hits <= 0 then return false end
	if ability and precious(ability) and not precious_ok(ctx) then return false end
	if score >= 3 then return true end
	if hits >= ctx.min_hits or (#ctx.units < ctx.min_hits and hits >= #ctx.units) then return true end
	if ability and not Ability.IsUltimate(ability) then
		local cd = Ability.GetCooldownLength(ability) or 0
		-- a spell that costs no mana is fine on one target even when mana is low (v2.4.2)
		if single_ok_spell(ability) and (ctx.mana >= 0.18 or (Ability.GetManaCost(ability) or 0) <= 0) then return true end
		if cd <= 16 and ((ctx.kiting and ctx.mana >= 0.25) or (ctx.caster and ctx.mana >= 0.36)) and score >= 1 then
			return true
		end
	end
	return false
end

-- In a big fight, don't spend the mana a ready ultimate needs on something smaller.
local function leaves_ult_mana(hero, ability, ctx)
	if not ctx.big then return true end
	for i = 0, 5 do
		local ult = NPC.GetAbilityByIndex(hero, i)
		if ult and ult ~= ability and Ability.IsUltimate(ult) and Ability.GetLevel(ult) > 0 and Ability.GetCooldown(ult) < 3 then
			if NPC.GetMana(hero) - (Ability.GetManaCost(ability) or 0) < (Ability.GetManaCost(ult) or 0) then return false end
		end
	end
	return true
end

local function fighting_range(ctx)
	return NPC.GetAttackRange(ctx.hero) + NPC.GetAttackRangeBonus(ctx.hero) + 250
end

-- Is this worth a spell at all, given who it lands on?
local function spell_worth(ability, ctx, score, burn, single)
	if precious(ability) and not precious_ok(ctx, single) then return false end
	if burn <= 0 then return false end
	return leaves_ult_mana(ctx.hero, ability, ctx)
end

-- When a crowd spell (fight.CROWD_KEYS) is worth most. Legion Commander stood in a crowd of 10-20 on 47% and
-- less and never pressed Overwhelming Odds (it went off on two or three creeps as they came, and in the crowd
-- the cast-point cap on the run, 0.28 against its 0.3, ruled it out; test 2026-12-09). Now: at once on 5
-- and more in reach, on a hero or a big one, on 2 and more when the hero is under 40% (its slow buys the step
-- out) or when no more than 2 others are within 500 past its edge; with a pack closing in it waits for it,
-- 2.5 s at most. One creep alone isn't worth its 13 s cooldown.
fight.crowd_wait = {}
forgetters[#forgetters + 1] = function() fight.crowd_wait = {} end
---@param units table[]
---@param hits number
---@param ctx FightCtx
---@return boolean
function fight.crowd_now(ability, units, hx, hy, radius, hits, ctx)
	local key = Entity.GetIndex(ability)
	local coming, big = 0, false
	for _, u in ipairs(units) do
		local d = dist(hx, hy, u.x, u.y)
		if d <= radius + u.hull * 0.5 then
			if u.hero or u.big then big = true end
		elseif d <= radius + 500 then
			coming = coming + 1
		end
	end
	if big or hits >= 5 or (hits >= 2 and (ctx.hp < 0.4 or coming <= 2)) then
		fight.crowd_wait[key] = nil
		return true
	end
	if hits < 2 then return false end
	local t = clock()
	local since = fight.crowd_wait[key]
	if not since or t - since > 6 then
		fight.crowd_wait[key] = t
		return false
	end
	if t - since < 2.5 then return false end
	fight.crowd_wait[key] = nil
	return true
end

-- Ion Shell: who got it when (shared clock), so a carrier isn't shelled again within 18 s
local shell_mem = {self_at = -99, ally = {}}
forgetters[#forgetters + 1] = function() shell_mem = {self_at = -99, ally = {}} end

-- A heal cast on a friendly unit (Venomancer's Snakekiss: "AbilityUnitTargetTeam" FRIENDLY, base_heal and
-- tick_heal, range 600 - the event's npc_abilities_custom.txt) went only on the hero itself: a unit spell
-- that isn't the enemy's reads as a self-cast (fifth test, 2026-12-09). It goes to the lowest on health
-- of us and the allies in reach, under 60%; nil when nobody is, and the self-buff rules below decide.
-- Not in the Big Top Brawl (teammates are opponents there), and not a spell that hops its target.
local HEAL_KEYS = {"base_heal", "heal", "heal_amount", "tick_heal", "heal_per_second", "total_heal"}
function fight.heal_target(hero, ability, range, ctx)
	if fight.brawl then return nil end
	if not has(Ability.GetTargetTeam(ability) or 0, 1) then return nil end
	if special(ability, HEAL_KEYS) <= 0 or special(ability, {"jump_horizontal_distance"}) > 0 then return nil end
	local hx, hy = origin(hero)
	local best, best_hp = nil, 0.6
	if ctx.hp < best_hp then best, best_hp = hero, ctx.hp end
	local allies = Heroes.InRadius(Vector(hx, hy, 0), range + 100, Entity.GetTeamNum(hero), Enum.TeamType.TEAM_FRIEND, true, true) or {}
	for _, a in ipairs(allies) do
		if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) and not Entity.IsDormant(a) then
			local f = Entity.GetHealth(a) / math.max(1, Entity.GetMaxHealth(a))
			if f < best_hp then best, best_hp = a, f end
		end
	end
	return best
end

-- Cast one hero spell the best way it can be used right now. True when an order went out.
---@param ability CAbility
---@param ctx FightCtx
---@return boolean
function fight.cast_spell(ability, ctx)
	local hero = ctx.hero
	if not ready(hero, ability) or NPC.HasState(hero, SILENCED) or #ctx.units == 0 then return false end
	local info = fight.spell_info(ability)
	if not info then return false end
	local hx, hy = origin(hero)
	local units = ctx.units
	if ctx.max_cast_point and (info.delay or 0) > ctx.max_cast_point then
		-- (a crowd spell catching 4 and more is worth a stop of up to 0.45 s on the run, unless only
		-- near-instant spells may go: a crystal carried, the last steps to an open exit)
		local crowd_hits = 0
		if info.crowd and ctx.max_cast_point >= 0.18 and info.delay <= 0.45 then
			crowd_hits = select(2, circle_score(units, hx, hy, info.radius, info.delay))
		end
		if crowd_hits < 4 then return false end
	end
	local range = info.range + NPC.GetCastRangeBonus(hero)

	if info.kind == "save" then
		local near = fight.nearest(hx, hy, units)
		if ctx.hp > 0.3 or not near or dist(hx, hy, near.x, near.y) > 900 then return false end
		mark(ability)
		Ability.CastTarget(ability, hero, false, ctx.push == true, true, ctx.tag)
		return true
	elseif info.kind == "shell" then
		-- the friendly hero (ourselves included) with the most enemies around, one not shelled in the
		-- last 18 s; teammates are opponents in the Big Top Brawl, so only ourselves then
		local t = clock()
		local r = info.radius > 0 and info.radius or 250
		local function enemies_around(px, py)
			local n = 0
			for _, u in ipairs(units) do
				if dist(px, py, u.x, u.y) <= r + 30 then n = n + 1 end
			end
			return n
		end
		local best, best_n = nil, 0
		if t - (shell_mem.self_at or -99) >= 18 then best, best_n = hero, enemies_around(hx, hy) end
		if not fight.brawl then
			local allies = Heroes.InRadius(Vector(hx, hy, 0), math.max(range, 400) + 100, Entity.GetTeamNum(hero),
				Enum.TeamType.TEAM_FRIEND, true, true) or {}
			for _, a in ipairs(allies) do
				if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a)
					and t - (shell_mem.ally[Entity.GetIndex(a)] or -99) >= 18 then
					local ap = Entity.GetAbsOrigin(a)
					local n = enemies_around(ap.x, ap.y)
					if n > best_n then best, best_n = a, n end
				end
			end
		end
		if not best or best_n == 0 then return false end
		mark(ability)
		Ability.CastTarget(ability, best, false, ctx.push == true, true, ctx.tag)
		if best == hero then
			shell_mem.self_at = t
		else
			shell_mem.ally[Entity.GetIndex(best)] = t
		end
		return true
	elseif info.kind == "toggle" then
		if Ability.GetToggleState(ability) then return false end
		mark(ability)
		Ability.Toggle(ability, false, ctx.push == true, true, ctx.tag)
		return true
	elseif info.kind == "buff" or info.kind == "self" then
		if info.kind == "self" then
			local who = fight.heal_target(hero, ability, range, ctx)
			if who then
				mark(ability)
				Ability.CastTarget(ability, who, false, ctx.push == true, true, ctx.tag)
				return true
			end
		end
		-- self buffs (Croak, Ion Shell, Surge, Press the Attack, Scurry...) fire while kiting/casting too, not only in melee range
		local near = fight.nearest(hx, hy, units)
		local reach = math.max(fighting_range(ctx), range, (ctx.kiting or ctx.caster) and 920 or 650)
		if not near or dist(hx, hy, near.x, near.y) > reach then return false end
		local burn = hp_in(units, function(u) return dist(hx, hy, u.x, u.y) <= math.max(920, reach) end, hero)
		local need_n = (ctx.kiting or ctx.hp < 0.65 or (ctx.caster and ctx.mana >= 0.4)) and 1 or 2
		if not (ctx.big or #units >= need_n) or not spell_worth(ability, ctx, near.weight, burn) then return false end
		-- A self-cast that hops the hero forward and hits where it lands (Snapfire's Firesnap Cookie: 425
		-- ahead, 300 around the landing, npc_abilities.json 2026-12-08) is a hit on whatever is in front,
		-- not a buff: only when the landing catches two enemies or a hero or boss, and isn't in an attack
		-- about to land. It used to go off whenever anything was within 920, facing wherever.
		local hop = info.kind == "self" and special(ability, {"jump_horizontal_distance"}) or 0
		if hop > 0 then
			local f = Entity.GetRotation(hero):GetForward()
			local fl = math.sqrt(f.x * f.x + f.y * f.y)
			if fl < 0.01 then return false end
			local lx, ly = hx + f.x / fl * hop, hy + f.y / fl * hop
			local impact = special(ability, {"impact_radius"})
			if impact <= 0 then impact = 300 end
			local hits, big = 0, false
			for _, u in ipairs(units) do
				if dist(lx, ly, u.x, u.y) <= impact + (u.hull or 24) * 0.5 then
					hits = hits + 1
					if u.big or u.hero then big = true end
				end
			end
			if hits < 2 and not big then return false end
			local danger_soon = use("assets.dc_shared").danger_soon
			if danger_soon and danger_soon(lx, ly, 1.0, nil) >= 2 then return false end
		end
		if info.kind == "self" then
			mark(ability)
			Ability.CastTarget(ability, hero, false, ctx.push == true, true, ctx.tag)
		else
			mark(ability)
			Ability.CastNoTarget(ability, false, ctx.push == true, true, ctx.tag)
		end
		return true
	elseif info.kind == "around" then
		local score, hits = circle_score(units, hx, hy, info.radius, info.delay)
		local burn = hp_in(units, function(u) return dist(hx, hy, u.x, u.y) <= info.radius end, hero)
		if not worth(score, hits, ctx, ability) or not spell_worth(ability, ctx, score, burn) then return false end
		if info.crowd and not fight.crowd_now(ability, units, hx, hy, info.radius, hits, ctx) then return false end
		mark(ability)
		Ability.CastNoTarget(ability, false, ctx.push == true, true, ctx.tag)
		return true
	elseif info.kind == "unit" then
		local u = fight.best_unit(hx, hy, units, math.max(range, 150), info.radius, ctx.focus, true)
		if not u then return false end
		local score, burn = u.weight, hp_in({u}, function() return true end, hero)
		if info.radius > 0 then
			score = circle_score(units, u.x, u.y, info.radius, 0)
			burn = hp_in(units, function(o) return dist(u.x, u.y, o.x, o.y) <= info.radius end, hero)
		end
		if not spell_worth(ability, ctx, score, burn, info.radius <= 0 and u or nil) then return false end
		mark(ability)
		Ability.CastTarget(ability, u.npc, false, ctx.push == true, true, ctx.tag)
		return true
	elseif info.kind == "ground" then
		local radius = math.max(info.radius, 150)
		-- a minimum range (Mortimer Kisses: 600) leaves out who stands too close to be aimed at
		local min_r = special(ability, {"min_range"})
		if min_r > 0 then
			local far = {}
			for _, u in ipairs(units) do
				if dist(hx, hy, u.x, u.y) >= min_r - 50 then far[#far + 1] = u end
			end
			units = far
			if #units == 0 then return false end
		end
		local x, y, score, hits = fight.best_circle(hx, hy, units, radius, math.max(range, 200), info.delay, ctx.focus)
		if not x or not worth(score, hits, ctx, ability) then return false end
		local burn = hp_in(units, function(u) return dist(x, y, u.x, u.y) <= radius end, hero)
		if not single_ok_spell(ability) and not spell_worth(ability, ctx, score, burn) then return false end
		if single_ok_spell(ability) and not leaves_ult_mana(hero, ability, ctx) then return false end
		return cast_point(ability, x, y, ctx)
	elseif info.kind == "line" then
		local x, y, score, hits = fight.best_line(hx, hy, units, info.width, info.length, info.speed, info.delay, ctx.focus)
		if not x or not worth(score, hits, ctx, ability) then return false end
		if not spell_worth(ability, ctx, score, math.huge) then return false end
		return cast_point(ability, x, y, ctx)
	end
	return false
end

-- Never auto-infer these utility/stat-switch/consumable/mobility items when absent from fight.ITEMS
local AUTO_ITEM_SKIP = {
	item_tpscroll = true, item_travel_boots = true, item_travel_boots_2 = true,
	item_power_treads = true, item_vambrace = true, item_dc_vambrace = true,
	item_quelling_blade = true, item_bfury = true, item_branches = true, item_ironwood_tree = true, item_dc_ironwood_tree = true,
	item_ward_observer = true, item_ward_sentry = true, item_ward_dispenser = true,
	item_smoke_of_deceit = true, item_dust = true, item_gem = true, item_rapier = true, item_aegis = true,
	item_tango = true, item_tango_single = true, item_shadow_amulet = true, item_radiance = true,
	item_force_staff = true, item_hurricane_pike = true, item_sphere = true,
	item_moon_shard = true, item_ultimate_scepter = true, item_ultimate_scepter_roshan = true, item_aghanims_shard_roshan = true,
	item_courier = true, item_flying_courier = true, item_tome_of_knowledge = true,
	item_helm_of_the_dominator = true, item_helm_of_the_overlord = true, item_meteor_hammer = true,
	item_ofrenda_shovel = true, item_ofrenda_pledge = true, item_dc_unknown_antique = true,
}

local function item_charges(item)
	local ok, v = pcall(Entity.GetField, item, "m_iCurrentCharges")
	if ok and type(v) == "number" then return v end
	return 0
end

local function item_cd_len(item)
	if Ability.GetCooldownLength then
		local ok, v = pcall(Ability.GetCooldownLength, item)
		if ok and type(v) == "number" and v > 0 then return v end
	end
	return Ability.GetLevelSpecialValueFor(item, "AbilityCooldown", 1) or 0
end

local function item_is_active(item)
	if not item then return false end
	if Ability.IsPassive and Ability.IsPassive(item) then return false end
	if Ability.IsHidden and Ability.IsHidden(item) then return false end
	if Ability.IsActivated and not Ability.IsActivated(item) then return false end
	local beh = Ability.GetBehavior(item, true) or 0
	if has(beh, B_PASSIVE) or has(beh, B_HIDDEN) then return false end
	return true, beh
end

-- Returns explicit spec from fight.ITEMS, or safely infers a buff/ground spec for unknown active mode items.
function fight.item_spec(item)
	if not item then return nil end
	local name = Ability.GetName(item)
	if not name or name == "" then return nil end
	local spec = fight.ITEMS[name]
	if spec then return spec, name end
	if AUTO_ITEM_SKIP[name] or name:find("^item_recipe_") or name:find("^item_dark_carnival_affix_")
		or name:find("^item_dark_carnival_relic_") or name:find("_tome$") then
		return nil, name
	end
	local active, beh = item_is_active(item)
	if not active or has(beh, B_TOGGLE) then return nil, name end
	-- Require a real cooldown (>= 3s) so stat-switches or zero-cd toys are never spammed
	if item_cd_len(item) < 3 then return nil, name end
	if has(beh, B_NO_TARGET) then
		return {role = "buff", when = "danger", auto = true}, name
	elseif has(beh, B_POINT) and has(beh, B_AOE) then
		return {role = "ground", when = "big", auto = true}, name
	end
	return nil, name
end

-- Lazily compute lowest living ally HP/mana within 1150u once per FightCtx (shared by heals/auras)
local function ally_stats(ctx)
	if ctx._ally_done then return ctx._ally_hp, ctx._ally_mana, ctx._ally_unit end
	ctx._ally_done = true
	local hero = ctx.hero
	local hx, hy = origin(hero)
	local min_hp, min_mp, hurt_u = 1, 1, nil
	local team = Entity.GetTeamNum(hero)
	local near = Heroes.InRadius(Vector(hx, hy, 0), 1150, team, Enum.TeamType.TEAM_FRIEND, true, true)
	for _, u in ipairs(near or {}) do
		if u ~= hero and Entity.IsAlive(u) and not NPC.IsIllusion(u) then
			local uhp = Entity.GetHealth(u) / math.max(1, Entity.GetMaxHealth(u))
			if uhp < min_hp then min_hp, hurt_u = uhp, u end
			local mxm = NPC.GetMaxMana(u)
			if mxm and mxm > 0 then
				local ump = NPC.GetMana(u) / mxm
				if ump < min_mp then min_mp = ump end
			end
		end
	end
	ctx._ally_hp, ctx._ally_mana, ctx._ally_unit = min_hp, min_mp, hurt_u
	return min_hp, min_mp, hurt_u
end

--#region Largo
-- Largo, from the v2.4.2 script by another author (its rewrite of v2.4's song player; ours skipped the
-- Rhapsody and its songs and left Largo to the generic caster). Outside the song: Croak of Genius, then
-- Frogstomp, then Catchy Lick, each held for its cast point. The Amphibian Rhapsody goes on for a boss, a
-- hero, a hurt team or a real pack (when hurt badly, before the basic spells), and off once the fight is
-- over, mana runs out, or after 8.5 s with Frogstomp/Croak ready again. Inside it the songs are played on
-- the beat: the beat is taken from the Rhapsody's modifier (its creation time and think interval), a
-- special value or 1.0 s, and the phase is corrected when a note does not add a Groovin' stack. Whether
-- the ult is a toggle or a no-target cast is found out by trying. Not tried in the game here: the names
-- are matched loosely (song_1/2/3, bullbelly, hotfeet...), and the first entry into the song writes what
-- it saw to the log ([DC-Largo]). One table, so the module keeps its locals.
local largo = {mem = {
	on = false, leave_at = nil, last_seen = 0,
	toggled_on_at = 0, last_toggle = 0, song_since = 0,
	ult_mode = nil, pending_toggle = nil,
	beat_t0 = nil, last_beat_idx = 0, phase_off = 0, phase_locked = false,
	last_groovin_stacks = 0, last_groovin_die = 0, last_groovin_app = 0, check_hit_at = 0, miss_streak = 0,
}}
forgetters[#forgetters + 1] = function()
	local m = largo.mem
	m.on, m.leave_at, m.last_seen, m.toggled_on_at, m.last_toggle, m.song_since = false, nil, 0, 0, 0, 0
	m.ult_mode, m.pending_toggle, m.beat_t0, m.last_beat_idx, m.phase_off, m.phase_locked = nil, nil, nil, 0, 0, false
	m.check_hit_at, m.miss_streak, m.in_fight_until = 0, 0, nil
end

function largo.log(fmt, ...)
	Log.Write("[DC-Largo] " .. string.format(fmt, ...))
end

---@return CAbility|nil ult, CAbility|nil blitz, CAbility|nil hustle, CAbility|nil elixir, CAbility|nil frog, CAbility|nil lick, CAbility|nil croak
function largo.kit(hero)
	local ult, blitz, hustle, elixir, frog, lick, croak
	for i = 0, 25 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab then
			local n = (Ability.GetName(ab) or ""):lower()
			if n ~= "" and not n:find("^special_bonus") then
				local is_largo = n:find("largo", 1, true) ~= nil
				if not ult and (n:find("amphibian", 1, true) or n:find("rhapsody", 1, true)) then
					ult = ab
				elseif not blitz and (n:find("bullbelly", 1, true) or n:find("blitz", 1, true) or n:find("fight_song", 1, true)
					or (is_largo and n:find("song_1", 1, true))) then
					blitz = ab
				elseif not hustle and (n:find("hotfeet", 1, true) or n:find("hustle", 1, true) or n:find("speed_song", 1, true)
					or n:find("double_time", 1, true) or (is_largo and n:find("song_2", 1, true))) then
					hustle = ab
				elseif not elixir and (n:find("island", 1, true) or n:find("elixir", 1, true) or n:find("vibrat", 1, true)
					or n:find("healing_song", 1, true) or n:find("heal_song", 1, true) or (is_largo and n:find("song_3", 1, true))) then
					elixir = ab
				elseif not frog and n:find("frogstomp", 1, true) then
					frog = ab
				elseif not lick and (n:find("catchy_lick", 1, true) or (is_largo and n:find("lick", 1, true))) then
					lick = ab
				elseif not croak and (n:find("croak_of_genius", 1, true) or (is_largo and n:find("croak", 1, true))) then
					croak = ab
				end
			end
		end
	end
	-- While singing, the Rhapsody puts the three songs into slots Q/W/E
	if not blitz or not hustle or not elixir then
		local function song_slot(ab)
			if not ab or Ability.IsHidden(ab) then return false end
			local n = (Ability.GetName(ab) or ""):lower()
			return n:find("song", 1, true) ~= nil or (n:find("largo", 1, true) ~= nil
				and not n:find("frogstomp", 1, true) and not n:find("lick", 1, true) and not n:find("croak", 1, true)
				and not n:find("amphibian", 1, true) and not n:find("rhapsody", 1, true))
		end
		local q, w, e = NPC.GetAbilityByIndex(hero, 0), NPC.GetAbilityByIndex(hero, 1), NPC.GetAbilityByIndex(hero, 2)
		if not blitz and song_slot(q) then blitz = q end
		if not hustle and song_slot(w) then hustle = w end
		if not elixir and song_slot(e) then elixir = e end
	end
	if ult and not blitz and not hustle and not elixir and not largo.mem.diag then
		largo.mem.diag = true
		for i = 0, 25 do
			local ab = NPC.GetAbilityByIndex(hero, i)
			local n = ab and Ability.GetName(ab) or ""
			if n:lower():find("largo", 1, true) then largo.log("ability: %s", n) end
		end
	end
	return ult, blitz, hustle, elixir, frog, lick, croak
end

-- the active Rhapsody modifier (not a cooldown, tracker or aura), the newest made since `since_t`
function largo.rhapsody_mod(hero, since_t)
	local best, best_ct = nil, -1
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if (mn:find("amphibian_rhapsody", 1, true) or mn:find("largo_rhapsody", 1, true))
			and not mn:find("cooldown", 1, true) and not mn:find("groovin", 1, true) and not mn:find("passive", 1, true)
			and not mn:find("tracker", 1, true) and not mn:find("intrinsic", 1, true) and not mn:find("aura", 1, true) then
			local ct = Modifier.GetCreationTime(m) or 0
			if (not since_t or since_t <= 0 or ct >= since_t - 2.0) and ct > best_ct then best, best_ct = m, ct end
		end
	end
	return best
end

-- Groovin' (the stacks a note on the beat gives) and the song buffs: most stacks, latest end, latest refresh
function largo.groovin(hero)
	local stacks, die, applied = 0, 0, 0
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if mn:find("groovin", 1, true) or mn:find("fight_song", 1, true) or mn:find("bullbelly", 1, true)
			or mn:find("healing_song", 1, true) or mn:find("island_elixir", 1, true) or mn:find("vibrat", 1, true)
			or mn:find("double_time", 1, true) or mn:find("hotfeet", 1, true) then
			stacks = math.max(stacks, Modifier.GetStackCount(m) or 0)
			die = math.max(die, Modifier.GetDieTime(m) or 0)
			applied = math.max(applied, Modifier.GetLastAppliedTime(m) or 0)
		end
	end
	return stacks, die, applied
end

-- In the song: the song slots are shown, or the toggle is on; any basic spell shown means not
function largo.singing(hero, ult, blitz, hustle, elixir, t, frog, lick, croak)
	for _, s in ipairs({blitz or false, hustle or false, elixir or false}) do
		if s and not Ability.IsHidden(s) then return true end
	end
	if ult then
		local ok_ts, tv = pcall(Ability.GetToggleState, ult)
		if ok_ts and tv == true then return true end
	end
	for _, b in ipairs({frog or false, lick or false, croak or false}) do
		if b and not Ability.IsHidden(b) then return false end
	end
	return largo.mem.toggled_on_at ~= nil and t - largo.mem.toggled_on_at < 0.35
end

function largo.beat_interval(ult, rmod)
	if rmod then
		-- (Modifier.GetThinkInterval is marked deprecated in the API docs, hence the pcall)
		local ok_ti, ti = pcall(Modifier.GetThinkInterval, rmod)
		if ok_ti and type(ti) == "number" and ti >= 0.45 and ti <= 2.0 then return ti end
	end
	if ult and (Ability.GetLevel(ult) or 0) > 0 then
		for _, k in ipairs({"rhythm_interval", "beat_interval", "song_interval", "beat_period", "rhythm_period", "interval", "tempo"}) do
			local ok, v = pcall(Ability.GetLevelSpecialValueFor, ult, k)
			if ok and type(v) == "number" and v >= 0.45 and v <= 2.0 then return v end
		end
	end
	return 1.0
end

-- The ult on or off, as a toggle or as a no-target cast (whichever worked last); a separate visible
-- "end/stop/cancel" ability is used to turn it off when there is one. Checked 0.45 s later in largo_step.
function largo.switch_ult(hero, ult, tag, want_on, t)
	local target_ab = ult
	if not want_on then
		for i = 0, 25 do
			local ab = NPC.GetAbilityByIndex(hero, i)
			if ab and ab ~= ult and not Ability.IsHidden(ab) and Ability.IsActivated(ab) then
				local n = (Ability.GetName(ab) or ""):lower()
				if (n:find("rhapsody", 1, true) or n:find("amphibian", 1, true))
					and (n:find("end", 1, true) or n:find("stop", 1, true) or n:find("cancel", 1, true) or n:find("off", 1, true)) then
					target_ab = ab
					break
				end
			end
		end
	end
	local uflags = Ability.GetBehavior(target_ab, false) or Ability.GetBehavior(target_ab, true) or 0
	if not largo.mem.ult_mode then largo.mem.ult_mode = has(uflags, B_TOGGLE) and "toggle" or "cast" end
	local mode = (target_ab ~= ult) and "cast" or largo.mem.ult_mode
	mark(target_ab)
	local ok_c, err_c
	if mode == "toggle" then
		ok_c, err_c = pcall(Ability.Toggle, target_ab, false, false, true, tag)
	else
		ok_c, err_c = pcall(Ability.CastNoTarget, target_ab, false, false, true, tag)
	end
	if not ok_c then largo.log("ult switch failed (%s): %s", mode, tostring(err_c)) end
	largo.mem.last_toggle = t
	largo.mem.pending_toggle = {want = want_on, at = t, mode = mode, uflags = uflags, name = Ability.GetName(target_ab) or "?"}
end

function largo.note_ready(hero, s)
	if not s or Ability.IsHidden(s) then return false end
	if fight.sent_recently(s, 0.22) then return false end
	local mana = NPC.GetMana(hero) or 0
	if Ability.IsCastable(s, mana) then return true end
	-- a swapped-in song may report level 0 while it can be played
	return Ability.IsActivated(s) and (Ability.GetCooldown(s) or 0) <= 0.05 and mana >= (Ability.GetManaCost(s) or 0)
end

function largo.dump_song(hero, ult, blitz, hustle, elixir, rmod)
	if largo.mem.diag_song then return end
	largo.mem.diag_song = true
	local sn, mods_s = {}, {}
	local mana = NPC.GetMana(hero) or 0
	for _, s in ipairs({blitz or false, hustle or false, elixir or false}) do
		if s then
			sn[#sn + 1] = string.format("%s(h=%s,a=%s,l=%d,cd=%.2f,mc=%.0f,c=%s)", tostring(Ability.GetName(s)),
				tostring(Ability.IsHidden(s)), tostring(Ability.IsActivated(s)), Ability.GetLevel(s) or 0,
				Ability.GetCooldown(s) or 0, Ability.GetManaCost(s) or 0, tostring(Ability.IsCastable(s, mana)))
		end
	end
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = Modifier.GetName(m) or ""
		local ln = mn:lower()
		if ln:find("largo", 1, true) or ln:find("rhapsody", 1, true) or ln:find("groov", 1, true) or ln:find("song", 1, true) then
			mods_s[#mods_s + 1] = string.format("%s(ct=%.2f,st=%d)", mn, Modifier.GetCreationTime(m) or 0, Modifier.GetStackCount(m) or 0)
		end
	end
	largo.log("song entered: beat=%.2f rmod=%s songs=[%s] mods=[%s]", largo.beat_interval(ult, rmod),
		rmod and (Modifier.GetName(rmod) or "?") or "nil", table.concat(sn, ", "), table.concat(mods_s, ", "))
end

function largo.has_buff(hero, pats)
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		for _, p in ipairs(pats) do
			if mn:find(p, 1, true) then return true end
		end
	end
	return false
end

-- What each song did, said when it ends: in the test of 2026-12-09 Largo "ran in the song doing nothing"
-- while dodging, and the log had only the first song's first six notes (then "no note ready" three times
-- with 684 mana and nothing after). Now every song: its length, notes played, on the beat or not, beats with
-- no note ready (and why, the first time), beats let pass (stunned, too late).
function largo.song_begin(t)
	largo.mem.stats = {at = t, notes = 0, hits = 0, misses = 0, noready = 0, skipped = 0}
	largo.mem.strum_logs, largo.mem.noready_logs = 3, 0
end

function largo.song_end(t)
	local s = largo.mem.stats
	if not s then return end
	largo.mem.stats = nil
	largo.log("song summary: %.1f s, notes %d (on the beat %d, off %d; %d as the songs came back), no note ready %d%s, beats let pass %d",
		t - s.at, s.notes, s.hits, s.misses, s.game_beats or 0, s.noready, s.why and (" (" .. s.why .. ")") or "", s.skipped)
end

-- why no song could be played: name, hidden, activated, cooldown, mana cost, castable, sent a moment ago
function largo.why_not(hero, songs)
	local parts, mana = {}, NPC.GetMana(hero) or 0
	for _, s in ipairs(songs) do
		if s then
			parts[#parts + 1] = string.format("%s h=%s a=%s cd=%.2f mc=%.0f c=%s sent=%s",
				(Ability.GetName(s) or "?"):gsub("^largo_song_", ""), tostring(Ability.IsHidden(s)), tostring(Ability.IsActivated(s)),
				Ability.GetCooldown(s) or 0, Ability.GetManaCost(s) or 0, tostring(Ability.IsCastable(s, mana)),
				tostring(fight.sent_recently(s, 0.22)))
		end
	end
	return string.format("mana %.0f; ", mana) .. table.concat(parts, "; ")
end

-- A beat effect on Largo (if the game makes one per beat) measures the beat
function fight.largo_on_particle(data)
	if not data or not data.name or not largo.mem.on then return end
	local nm = data.name:lower()
	if not (nm:find("largo", 1, true) or nm:find("rhapsody", 1, true)) then return end
	local hero = Heroes.GetLocal()
	if not hero or not Entity.IsAlive(hero) then return end
	if data.entity and data.entity ~= hero and data.entityForModifiers and data.entityForModifiers ~= hero then return end
	local m, t = largo.mem, GameRules.GetGameTime()
	if nm:find("beat", 1, true) or nm:find("rhythm", 1, true) or nm:find("pulse", 1, true) or nm:find("tempo", 1, true)
		or nm:find("ring", 1, true) then
		if m.last_beat_fx and t - m.last_beat_fx >= 0.45 and t - m.last_beat_fx <= 2.0 then m.fx_beat_interval = t - m.last_beat_fx end
		m.last_beat_fx = t
	end
	m.fx_seen = m.fx_seen or {}
	if not m.fx_seen[nm] and (m.fx_seen_n or 0) < 4 then
		m.fx_seen[nm] = true
		m.fx_seen_n = (m.fx_seen_n or 0) + 1
		largo.log("fx: %s (dt=%.2f)", nm, t - (m.beat_t0 or t))
	end
end

-- One note on the beat (and a second with the Scepter): heal when the team is hurt, speed when kiting or
-- pressed, damage otherwise. True when a note went out.
function largo.strum(hero, ult, blitz, hustle, elixir, ctx, t)
	if NPC.HasState(hero, SILENCED) then return false end
	local m = largo.mem
	local rmod = largo.rhapsody_mod(hero, m.song_since or t)
	local beat = m.fx_beat_interval or largo.beat_interval(ult, rmod)
	-- did the last note land on the beat (a Groovin' stack or a refreshed buff)? If not, shift the phase
	if m.check_hit_at and m.check_hit_at > 0 and t >= m.check_hit_at then
		m.check_hit_at = 0
		local st_now, die_now, app_now = largo.groovin(hero)
		local prev_st = m.last_groovin_stacks or 0
		local lost_stack = prev_st > 0 and st_now < prev_st
		local hit = st_now > prev_st or die_now > (m.last_groovin_die or 0) + 0.10 or app_now > (m.last_groovin_app or 0) + 0.10
			or (not lost_stack and prev_st >= 5 and st_now >= 5)
		if (m.strum_logs or 0) < 6 then
			m.strum_logs = (m.strum_logs or 0) + 1
			largo.log("note %s #%d -> %s (st=%d->%d off=%.2f)", tostring(m.last_note_name or "?"), m.last_beat_idx or 0,
				hit and "HIT" or "MISS", prev_st, st_now, m.phase_off or 0)
		end
		if m.stats then
			if hit then m.stats.hits = m.stats.hits + 1 else m.stats.misses = m.stats.misses + 1 end
		end
		if hit then
			m.phase_locked, m.miss_streak = true, 0
		else
			m.miss_streak = (m.miss_streak or 0) + 1
			if (not m.phase_locked and m.miss_streak >= 1) or (lost_stack and m.miss_streak >= 2) or m.miss_streak >= 3 then
				m.miss_streak, m.phase_locked = 0, false
				m.phase_off = ((m.phase_off or 0) + 0.16) % beat
				m.last_beat_idx = math.floor(((t - (m.beat_t0 or t) - m.phase_off) + 0.04) / beat)
			end
		end
	end
	local t0 = (rmod and Modifier.GetCreationTime(rmod)) or m.beat_t0 or m.song_since or t
	if not m.beat_t0 or math.abs(t0 - m.beat_t0) > 0.02 then
		m.beat_t0 = t0
		m.last_beat_idx = math.max(0, math.floor((t - t0 - (m.phase_off or 0)) / beat))
	end
	-- The game's own beat first. Between beats the songs read a cooldown though none was played - 0.35 s, with
	-- no note for seven beats running while our count of the beat went on missing the window: Largo ran ten
	-- seconds in the song doing nothing (test of 2026-12-09) - and they come back with the beat's window. The
	-- moment they come back (within 0.3 s of reading locked, 0.6 s or more after our last note: a note's own
	-- cooldown is the same lock) a note goes, and our count is set to that moment. The count below is only for
	-- songs that never read locked.
	local lock
	for _, s in ipairs({blitz or false, hustle or false, elixir or false}) do
		if s and not Ability.IsHidden(s) then
			local cd = Ability.GetCooldown(s) or 0
			if not lock or cd < lock then lock = cd end
		end
	end
	local game_beat = false
	if lock and lock > 0.02 and lock < beat * 1.5 then
		m.locked_at = t
		return false
	elseif m.locked_at and t - m.locked_at <= 0.3 and t - (m.last_note_at or -99) >= 0.6 then
		game_beat = true
		m.locked_at = nil
		m.phase_off = (t - t0) % beat
		m.last_beat_idx = math.max(0, math.floor((t - t0 - m.phase_off + 0.04) / beat) - 1)
	end
	local off = m.phase_off or 0
	local elapsed = t - t0 - off
	local beat_idx
	if game_beat then
		beat_idx = (m.last_beat_idx or 0) + 1
	else
		if elapsed < beat * 0.70 then return false end
		beat_idx = math.floor((elapsed + 0.04) / beat)
		if beat_idx < 1 or beat_idx <= (m.last_beat_idx or 0) then return false end
		local beat_t = t0 + off + beat_idx * beat
		-- on the beat: from 0.01 s before it to 0.32 s after; a window missed (stunned, silenced) is skipped
		if t < beat_t - 0.01 then return false end
		if t > beat_t + 0.32 then
			m.last_beat_idx = beat_idx
			if m.stats then m.stats.skipped = m.stats.skipped + 1 end
			return false
		end
	end
	local ahp = ally_stats(ctx)
	local hurt_team = ctx.hp < 0.72 or ahp < 0.72
	local hx, hy = origin(hero)
	local close_press = m.last_close_press == true
	if ctx.units and #ctx.units > 0 then
		close_press = false
		for _, u in ipairs(ctx.units) do
			if dist(hx, hy, u.x, u.y) <= 360 then close_press = true break end
		end
	end
	local want_kite = ctx.kiting == true or m.last_kiting == true
	local need_speed = hustle ~= nil and not largo.has_buff(hero, {"hotfeet", "hustle", "speed_song", "double_time"})
	local pref
	if hurt_team then
		pref = {elixir or false, hustle or false, blitz or false}
	elseif want_kite or (ctx.hp < 0.66 and close_press) or (need_speed and beat_idx % 3 == 2) then
		pref = {hustle or false, blitz or false, elixir or false}
	else
		pref = {blitz or false, hustle or false, elixir or false}
	end
	local note
	for _, s in ipairs(pref) do
		if s and largo.note_ready(hero, s) then note = s break end
	end
	if not note then
		if (m.noready_logs or 0) < 3 then
			m.noready_logs = (m.noready_logs or 0) + 1
			largo.dump_song(hero, ult, blitz, hustle, elixir, rmod)
			largo.log("no note ready on beat #%d (mana=%.0f)", beat_idx, NPC.GetMana(hero) or 0)
		end
		-- (counted once a beat: this runs every frame until the beat's window is over)
		if m.stats and m.stats.noready_beat ~= beat_idx then
			m.stats.noready_beat = beat_idx
			m.stats.noready = m.stats.noready + 1
			m.stats.why = m.stats.why or largo.why_not(hero, pref)
		end
		return false
	end
	m.last_groovin_stacks, m.last_groovin_die, m.last_groovin_app = largo.groovin(hero)
	m.last_note_name = Ability.GetName(note) or "?"
	local function play(ab)
		local flags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab, true) or 0
		mark(ab)
		-- push = false: an instant song is not held up by other scripts' order filters
		if has(flags, B_NO_TARGET) then
			Ability.CastNoTarget(ab, false, false, true, ctx.tag)
		elseif has(flags, B_POINT) then
			Ability.CastPosition(ab, Entity.GetAbsOrigin(hero), false, false, true, ctx.tag)
		elseif has(flags, B_UNIT) then
			Ability.CastTarget(ab, hero, false, false, true, ctx.tag)
		else
			Ability.CastNoTarget(ab, false, false, true, ctx.tag)
		end
	end
	play(note)
	if m.stats then m.stats.notes = m.stats.notes + 1 end
	-- Aghanim's Scepter: two different songs on one beat
	if NPC.HasScepter(hero) then
		for _, s2 in ipairs(pref) do
			if s2 and s2 ~= note and largo.note_ready(hero, s2) then play(s2) break end
		end
	end
	m.last_beat_idx = beat_idx
	m.last_note_at = t
	if game_beat and m.stats then m.stats.game_beats = (m.stats.game_beats or 0) + 1 end
	m.check_hit_at = t + math.min(0.28, beat * 0.38)
	return true
end

-- "basic" (+ cast point) when Croak/Frogstomp/Lick went out, "song" when the ult or a note did, "songmode"
-- while in the song with nothing to do this think, nil for the rest of the kit (the generic caster)
---@return string|nil, number|nil
function fight.largo_step(hero, ctx)
	local ult, blitz, hustle, elixir, frog, lick, croak = largo.kit(hero)
	if not ult and not frog and not lick and not croak then return nil end
	local m = largo.mem
	local t = GameRules.GetGameTime()
	-- (a new match: game time started over)
	if (m.last_seen or 0) > t + 30 then
		m.on, m.leave_at, m.diag, m.toggled_on_at, m.last_toggle, m.song_since = false, nil, false, 0, 0, 0
		m.ult_mode, m.pending_toggle, m.beat_t0, m.last_beat_idx, m.phase_off, m.phase_locked = nil, nil, nil, 0, 0, false
		m.check_hit_at, m.miss_streak, m.in_fight_until, m.stats = 0, 0, nil, nil
	end
	m.last_seen = t
	local in_song = largo.singing(hero, ult, blitz, hustle, elixir, t, frog, lick, croak)
	-- did the last ult order switch the song? If not, the other way next time (toggle <-> cast)
	local pt = m.pending_toggle
	if pt and t - pt.at >= 0.45 then
		if in_song ~= pt.want then
			m.ult_mode = (pt.mode == "toggle") and "cast" or "toggle"
			largo.log("ult mode -> %s (ab=%s fl=%s want=%s in=%s)", m.ult_mode, tostring(pt.name), tostring(pt.uflags),
				tostring(pt.want), tostring(in_song))
		end
		m.pending_toggle = nil
	end
	if in_song and not m.on then
		m.song_since = t
		local rmod = largo.rhapsody_mod(hero, t)
		m.beat_t0 = (rmod and Modifier.GetCreationTime(rmod)) or t
		m.last_beat_idx = 0
		largo.dump_song(hero, ult, blitz, hustle, elixir, rmod)
		largo.song_begin(t)
	elseif not in_song then
		if m.on then largo.song_end(t) end
		m.song_since, m.leave_at, m.beat_t0, m.last_beat_idx = 0, nil, nil, 0
	end
	m.on = in_song

	local bossish, heavy, close_p = false, 0, false
	local hx, hy = origin(hero)
	-- (hits to kill from our own swing: the units carry no such field here)
	local swing = math.max(45, attack_damage(hero))
	for _, u in ipairs(ctx.units) do
		if u.big or u.hero then
			bossish = true
		elseif (u.hp or 0) / swing > 1.4 then
			heavy = heavy + 1
		end
		if dist(hx, hy, u.x, u.y) <= 360 then close_p = true end
	end
	m.last_kiting, m.last_close_press = ctx.kiting == true, close_p
	if #ctx.units > 0 then m.in_fight_until = t + 2.0 end
	local ahp = ally_stats(ctx)
	local hurt_team = ctx.hp < 0.72 or ahp < 0.72
	local urgent_heal = ctx.hp < 0.48 or ahp < 0.48
	local has_songs = (blitz or hustle or elixir) ~= nil
	local cr_bonus = NPC.GetCastRangeBonus(hero) or 0

	local function spell_range(ab, fallback)
		local r = Ability.GetCastRange(ab) or 0
		if r <= 0 then return fallback end
		return r + cr_bonus
	end
	local function best_enemy_for(ab, fallback_r)
		local rng = spell_range(ab, fallback_r)
		local best_u, best_w = nil, -1
		for _, u in ipairs(ctx.units) do
			if not u.immune and u.visible ~= false then
				local d = dist(hx, hy, u.x, u.y)
				if d <= rng + (u.hull or 24) + 25 then
					local w = (u.weight or 1) + (u.hero and 20 or u.big and 10 or 0) - d * 0.001
					if ctx.focus and u.npc == ctx.focus.npc then w = w + 1.5 end
					if w > best_w then best_u, best_w = u, w end
				end
			end
		end
		return best_u
	end
	local function has_croak(unit)
		return largo.has_buff(unit, {"croak"})
	end

	-- While Umbrella's dodger walks the hero (ctx.dodge_only) a cast takes the place of its walk: only with the
	-- target nearly in front (a turn of 0.12 s at most; the walk is queued again after it, ext.resume_dodge)
	local function turn_ok(x, y)
		if not ctx.dodge_only then return true end
		local ok_tf, tf = pcall(NPC.GetTimeToFacePosition, hero, Vector(x, y, 0))
		return ok_tf and type(tf) == "number" and tf >= 0 and tf <= 0.12
	end

	if not in_song then
		-- 1) the basic spells before the song (unless the team needs the heal now). While the dodger walks the
		--    hero, only where nothing lands for a while (ctx.dodge_safe): Largo ran through whole dodges with
		--    Lick and Frogstomp ready (test of 2026-12-09)
		if (not ctx.dodge_only or ctx.dodge_safe) and not NPC.HasState(hero, SILENCED) and #ctx.units > 0
			and not (urgent_heal and has_songs and ult and ready(hero, ult)) then
			-- Croak of Genius: on a friend (us first, then the nearest teammate without it), or on an enemy
			if croak and ready(hero, croak) then
				local cflags = Ability.GetBehavior(croak, false) or Ability.GetBehavior(croak, true) or 0
				local cteam = Ability.GetTargetTeam(croak, false) or 0
				local cp = Ability.GetCastPoint(croak, true) or 0.2
				local enemy_only = has(cteam, TEAM_ENEMY_BIT) and not has(cteam, Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_FRIENDLY)
				if has(cflags, B_NO_TARGET) then
					mark(croak)
					Ability.CastNoTarget(croak, false, ctx.push == true, true, ctx.tag)
					return "basic", cp
				elseif has(cflags, B_UNIT) and not enemy_only then
					local ally_tgt
					if not has_croak(hero) then
						ally_tgt = hero
					else
						local best_ad = math.huge
						local near = Heroes.InRadius(Entity.GetAbsOrigin(hero), spell_range(croak, 800) + 40, Entity.GetTeamNum(hero),
							Enum.TeamType.TEAM_FRIEND, true, true)
						for _, a in ipairs(near or {}) do
							if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) and not has_croak(a) then
								local ap = Entity.GetAbsOrigin(a)
								local ad = dist(hx, hy, ap.x, ap.y)
								if ad < best_ad then ally_tgt, best_ad = a, ad end
							end
						end
					end
					local ally_at = ally_tgt and ally_tgt ~= hero and Entity.GetAbsOrigin(ally_tgt) or nil
					if ally_tgt and (not ally_at or turn_ok(ally_at.x, ally_at.y)) then
						mark(croak)
						Ability.CastTarget(croak, ally_tgt, false, ctx.push == true, true, ctx.tag)
						return "basic", cp
					end
				elseif has(cflags, B_UNIT) then
					local et = best_enemy_for(croak, 900)
					if et and turn_ok(et.x, et.y) then
						mark(croak)
						Ability.CastTarget(croak, et.npc, false, ctx.push == true, true, ctx.tag)
						return "basic", cp
					end
				elseif has(cflags, B_POINT) then
					local et = best_enemy_for(croak, 900)
					if et and turn_ok(et.x, et.y) then
						cast_point(croak, et.x, et.y, ctx)
						return "basic", cp
					end
				end
			end
			-- Frogstomp: the clear around Largo
			if frog and ready(hero, frog) then
				local fflags = Ability.GetBehavior(frog, false) or Ability.GetBehavior(frog, true) or 0
				local cp = Ability.GetCastPoint(frog, true) or 0.25
				local radius = special(frog, RADIUS_KEYS)
				if radius <= 0 then radius = 260 end
				if has(fflags, B_POINT) then
					local bx, by, _, hits = fight.best_circle(hx, hy, ctx.units, radius, spell_range(frog, 950), cp, ctx.focus)
					if bx and hits >= 1 and turn_ok(bx, by) then
						cast_point(frog, bx, by, ctx)
						return "basic", cp
					end
					local ft = best_enemy_for(frog, 950)
					if ft and turn_ok(ft.x, ft.y) then
						cast_point(frog, ft.x, ft.y, ctx)
						return "basic", cp
					end
				elseif has(fflags, B_NO_TARGET) then
					for _, u in ipairs(ctx.units) do
						if not u.immune and dist(hx, hy, u.x, u.y) <= radius + (u.hull or 24) + 80 then
							mark(frog)
							Ability.CastNoTarget(frog, false, ctx.push == true, true, ctx.tag)
							return "basic", cp
						end
					end
				elseif has(fflags, B_UNIT) then
					local ft = best_enemy_for(frog, 950)
					if ft and turn_ok(ft.x, ft.y) then
						mark(frog)
						Ability.CastTarget(frog, ft.npc, false, ctx.push == true, true, ctx.tag)
						return "basic", cp
					end
				end
			end
			-- Catchy Lick: pull and hit the best enemy in range
			if lick and ready(hero, lick) then
				local lflags = Ability.GetBehavior(lick, false) or Ability.GetBehavior(lick, true) or 0
				local cp = Ability.GetCastPoint(lick, true) or 0.25
				local lt = best_enemy_for(lick, 750)
				if lt and turn_ok(lt.x, lt.y) then
					if has(lflags, B_POINT) and not has(lflags, B_UNIT) then
						cast_point(lick, lt.x, lt.y, ctx)
					else
						mark(lick)
						if has(lflags, B_UNIT) then
							Ability.CastTarget(lick, lt.npc, false, ctx.push == true, true, ctx.tag)
						else
							Ability.CastNoTarget(lick, false, ctx.push == true, true, ctx.tag)
						end
					end
					return "basic", cp
				end
			end
		end
		-- 2) into the song: for a boss or hero, a hurt team or a real pack (while dodging only to heal)
		local want_song = ((not ctx.dodge_only and (bossish or hurt_team or (#ctx.units >= 3 and heavy >= 2)))
			or (ctx.dodge_only and urgent_heal)) and ctx.mana >= 0.15
		if want_song and has_songs and ult and Ability.GetLevel(ult) > 0 and ready(hero, ult) and t - (m.last_toggle or 0) >= 1.8 then
			largo.switch_ult(hero, ult, ctx.tag, true, t)
			-- the song's start is taken from the game (fight.largo_beat_tick), not from this order
			m.toggled_on_at, m.leave_at = t, nil
			largo.log("song on (boss=%s hp=%.2f ahp=%.2f)", tostring(bossish), ctx.hp, ahp)
			return "song"
		end
		return nil
	end

	-- In the song: out of it once the fight is over (turning it off costs no mana)
	local can_off = ult and Ability.GetLevel(ult) > 0 and not Ability.IsHidden(ult)
		and (Ability.GetCooldown(ult) or 0) <= 0 and t - (m.last_toggle or 0) >= 1.8
	if #ctx.units == 0 and ctx.hp > 0.78 and ahp > 0.78 then
		m.leave_at = m.leave_at or t
		if t - m.leave_at >= 1.2 and can_off then
			largo.switch_ult(hero, ult, ctx.tag, false, t)
			m.toggled_on_at, m.leave_at = 0, nil
			largo.log("song off (fight over)")
			return "song"
		end
		return "songmode"
	end
	m.leave_at = nil
	-- out of mana, or 8.5 s in with Frogstomp (or Croak with Frogstomp close) ready again
	local function off_cd(ab, lim) return ab ~= nil and Ability.GetLevel(ab) > 0 and (Ability.GetCooldown(ab) or 99) <= lim end
	local basic_back = off_cd(frog, 0.1) or (off_cd(croak, 0.1) and off_cd(frog, 1.5))
	local cycle_out = basic_back and #ctx.units > 0 and not urgent_heal and t - (m.song_since or t) >= 8.5 and ctx.mana >= 0.22
	-- Catchy Lick or Frogstomp back, with something in its reach and the mana for it: out of the song for it
	-- 3 s in (the song hides them, and Largo walked up to hit by hand with them ready - test of 2026-12-09;
	-- the Groovin' stacks outlast the song by 5 s, stack_duration, and the toggle costs nothing). Not while
	-- the team needs the song's heal now.
	local hit_back
	if not urgent_heal and #ctx.units > 0 and t - (m.song_since or t) >= 3.0 and not NPC.HasState(hero, SILENCED) then
		local mana = NPC.GetMana(hero) or 0
		for _, b in ipairs({{lick, 750, "Lick"}, {frog, 950, "Frogstomp"}}) do
			local ab = b[1]
			if ab and off_cd(ab, 0.1) and mana >= (Ability.GetManaCost(ab) or 0) + 60 and best_enemy_for(ab, b[2]) then
				hit_back = b[3]
				break
			end
		end
	end
	if can_off and (ctx.mana < 0.08 or cycle_out or hit_back) then
		largo.switch_ult(hero, ult, ctx.tag, false, t)
		m.toggled_on_at = 0
		largo.log(ctx.mana < 0.08 and "song off (no mana)" or hit_back and ("song off for " .. hit_back) or "song off for Frogstomp/Croak")
		return "song"
	end
	if largo.strum(hero, ult, blitz, hustle, elixir, ctx, t) then return "song" end
	return "songmode"
end

-- On every frame, before self-play's 0.1 s think: notices the song starting (by hand too) to within a
-- frame and plays the notes on the beat
function fight.largo_beat_tick(hero, tag, push)
	if not hero or not Entity.IsAlive(hero) then return false end
	local ult, blitz, hustle, elixir, frog, lick, croak = largo.kit(hero)
	if not ult or not (blitz or hustle or elixir) then return false end
	local m = largo.mem
	local t = GameRules.GetGameTime()
	if (m.last_seen or 0) > t + 30 then
		m.on, m.song_since, m.beat_t0, m.last_beat_idx, m.phase_off, m.phase_locked, m.diag_song = false, 0, nil, 0, 0, false, false
	end
	local in_song = largo.singing(hero, ult, blitz, hustle, elixir, t, frog, lick, croak)
	if in_song and not m.on then
		m.on, m.song_since = true, t
		local rmod = largo.rhapsody_mod(hero, t)
		m.beat_t0 = (rmod and Modifier.GetCreationTime(rmod)) or t
		m.last_beat_idx = 0
		largo.dump_song(hero, ult, blitz, hustle, elixir, rmod)
		largo.song_begin(t)
	elseif not in_song then
		if m.on then
			largo.song_end(t)
			m.on, m.song_since, m.beat_t0, m.last_beat_idx = false, 0, nil, 0
		end
		return false
	end
	local in_fight = m.in_fight_until ~= nil and t <= m.in_fight_until
	local units = {}
	if not in_fight then
		units = fight.enemies(hero, Entity.GetAbsOrigin(hero), 1100)
		if #units > 0 then m.in_fight_until, in_fight = t + 2.0, true end
	end
	local ctx = fight.context(hero, units, nil, tag, push)
	if not in_fight and ctx.hp >= 0.78 and ally_stats(ctx) >= 0.78 then return false end
	return largo.strum(hero, ult, blitz, hustle, elixir, ctx, t)
end

-- Between fights: heal a hurt team if still singing, or leave the song (never while a fight is near)
function fight.largo_idle(hero, tag, push)
	local ult, blitz, hustle, elixir, frog, lick, croak = largo.kit(hero)
	if not ult then return false end
	local t = GameRules.GetGameTime()
	if not largo.singing(hero, ult, blitz, hustle, elixir, t, frog, lick, croak) then
		if largo.mem.on then largo.song_end(t) end
		largo.mem.on = false
		return false
	end
	if largo.mem.in_fight_until and t <= largo.mem.in_fight_until then return false end
	if #fight.enemies(hero, Entity.GetAbsOrigin(hero), 1200) > 0 then
		largo.mem.in_fight_until = t + 2.0
		return false
	end
	return fight.largo_step(hero, fight.context(hero, {}, nil, tag, push)) == "song"
end
--#endregion


-- How much of its health (a share of the most) the hero lost over the last `window` seconds: the highest
-- reading in that time less the one now. Readings are taken as this is asked, 0.2 s apart at most.
fight.hp_samples = {}
function fight.hp_drop(hero, hp, window)
	local t = clock()
	local s = fight.hp_samples
	if #s == 0 or t - s[#s].t >= 0.2 or t < s[#s].t then s[#s + 1] = {t = t, hp = hp} end
	while #s > 0 and (t - s[1].t > window + 1 or s[1].t > t) do table.remove(s, 1) end
	local top = hp
	for _, r in ipairs(s) do
		if t - r.t <= window and r.hp > top then top = r.hp end
	end
	return top - hp
end

local function gate(spec, ctx, target, item)
	if spec.skip_mod and NPC.HasModifier(ctx.hero, spec.skip_mod) then return false end
	if spec.min_cd and item and item_cd_len(item) < spec.min_cd then return false end
	local ch = spec.charges and item and item_charges(item) or nil
	local when = spec.when
	if when == "always" then return true end
	if when == "wand" then
		if not ch or ch <= 0 then return false end
		if ctx.hp < 0.38 and ch >= 2 then return true end
		return ch >= spec.charges and (ctx.hp < 0.70 or ctx.mana < 0.38)
	end
	if ch ~= nil and ch < spec.charges then return false end
	if when == "big" then return ctx.big end
	-- Health going: under 55%, or under 80% with 12% of it gone in the last 3 s, and an enemy within 900 for the
	-- spells to drink from. For Bloodstone, whose active is lifesteal: as "danger" it went off in every fight
	-- with two creeps about (the user, 2026-12-09: "it presses Bloodstone for nothing, not when health is being
	-- spent").
	if when == "bleeding" then
		local drop = fight.hp_drop(ctx.hero, ctx.hp, 3)
		if not (ctx.hp < 0.55 or (ctx.hp < 0.8 and drop >= 0.12)) then return false end
		local hx, hy = origin(ctx.hero)
		for _, u in ipairs(ctx.units) do
			if dist(hx, hy, u.x, u.y) <= 900 then return true end
		end
		return false
	end
	if when == "danger" then
		if ctx.big or ctx.hp < 0.78 then return true end
		local ahp = ally_stats(ctx)
		if ahp < 0.74 then return true end
		local hx, hy = origin(ctx.hero)
		local cnt = 0
		for _, u in ipairs(ctx.units) do
			if dist(hx, hy, u.x, u.y) <= 880 then
				cnt = cnt + 1
				if cnt >= 2 then return true end
			end
		end
		return false
	end
	if when == "close_danger" then
		local hx, hy = origin(ctx.hero)
		local cnt = 0
		for _, u in ipairs(ctx.units) do
			local ud = dist(hx, hy, u.x, u.y)
			if ud <= 560 then
				if u.big or u.hero or ctx.hp < 0.78 then return true end
				cnt = cnt + 1
				if cnt >= 2 then return true end
			end
		end
		return false
	end
	if when == "sustain_hp" then
		if ctx.hp < ((#ctx.units > 0) and 0.85 or 0.80) then return true end
		local ahp = ally_stats(ctx)
		return ahp < 0.72
	end
	if when == "team_hurt" then
		if ctx.hp < 0.72 then return true end
		local ahp = ally_stats(ctx)
		return ahp < 0.68
	end
	if when == "team_mana" then
		if ctx.mana < 0.62 then return true end
		local _, amp = ally_stats(ctx)
		return amp < 0.50
	end
	if when == "soul_mana" then
		return ctx.mana < 0.52 and ctx.hp > 0.38
	end
	if when == "hurt" then return ctx.hp < 0.62 end
	if when == "low_hp" then return ctx.hp < 0.36 end
	if when == "ooc_hurt" then return ctx.hp < 0.60 and #ctx.units == 0 end
	if when == "ooc_mana" then return ctx.mana < 0.48 and #ctx.units == 0 end
	if when == "mana" then return ctx.mana < 0.48 end
	if when == "hero" then return target ~= nil and target.hero end
	if when == "chase" then
		local hx, hy = origin(ctx.hero)
		return target ~= nil and dist(hx, hy, target.x, target.y) > fighting_range(ctx)
	end
	return true
end

-- Cast a friendly/self item matching its actual engine behavior (NO_TARGET vs UNIT_TARGET vs POINT),
-- so mode-reworked items like item_dc_tranquil_boots / item_dc_ofrenda / item_wraith_pact always trigger.
local function cast_friendly_item(item, beh, ctx, prefer_ally)
	local hero = ctx.hero
	if has(beh, B_NO_TARGET) then
		mark(item)
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		return true
	elseif has(beh, B_UNIT) then
		local tgt = hero
		if prefer_ally then
			local ahp, _, au = ally_stats(ctx)
			if au and ahp < ctx.hp - 0.15 and ahp < 0.68 then
				local hx, hy = origin(hero)
				local ax, ay = origin(au)
				local rng = Ability.GetCastRange(item) + NPC.GetCastRangeBonus(hero)
				if rng <= 0 or dist(hx, hy, ax, ay) <= rng + 60 then tgt = au end
			end
		end
		mark(item)
		Ability.CastTarget(item, tgt, false, ctx.push == true, true, ctx.tag)
		return true
	elseif has(beh, B_POINT) then
		local hx, hy = origin(hero)
		return cast_point(item, hx, hy, ctx)
	end
	return false
end

-- the ultimate (or any long cooldown) is down, so Refresher gets it back
local function refresh_worth(hero)
	for i = 0, 5 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and Ability.IsUltimate(ab) and Ability.GetLevel(ab) > 0 and Ability.GetCooldown(ab) > 10 then return true end
	end
	return false
end

-- Use one item from the shared table (or an auto-inferred active mode item). True when an order went out.
---@param item CAbility
---@param ctx FightCtx
---@return boolean
function fight.use_item(item, ctx)
	local hero = ctx.hero
	local spec = fight.item_spec(item)
	if not spec or NPC.HasState(hero, MUTED) or not Ability.IsCastable(item, NPC.GetMana(hero)) then return false end
	local active, beh = item_is_active(item)
	if not active then return false end
	local last = sent[Entity.GetIndex(item)]
	if last and clock() - last < 0.5 then return false end
	if spec.role == "heal" then
		if not gate(spec, ctx, nil, item) then return false end
		return cast_friendly_item(item, beh, ctx, spec.when == "sustain_hp" or spec.when == "team_hurt")
	end
	if #ctx.units == 0 then return false end
	local hx, hy = origin(hero)
	local target = ctx.focus or fight.best_unit(hx, hy, ctx.units, 99999, 0, nil, false)
	if not gate(spec, ctx, target, item) then return false end
	local role = spec.role
	local range = Ability.GetCastRange(item) + NPC.GetCastRangeBonus(hero)

	if role == "blink" then
		if not target then return false end
		local d = dist(hx, hy, target.x, target.y)
		local reach = fighting_range(ctx)
		if d <= reach + 100 then return false end
		local blink_range = math.max(Ability.GetLevelSpecialValueFor(item, "blink_range", 1), 1200)
		local radius = spec.key and Ability.GetLevelSpecialValueFor(item, spec.key, 1) or 0
		local x, y
		if radius > 0 then
			-- Overwhelming Blink: land where the blast catches the most
			x, y = fight.best_circle(hx, hy, ctx.units, radius, blink_range, 0, ctx.focus)
		end
		if not x then
			-- stop just inside attack range of the target, on our side of it
			local stop = math.max(d - (reach - 250) * 0.8, 0)
			stop = math.min(stop, blink_range)
			x, y = hx + (target.x - hx) / d * stop, hy + (target.y - hy) / d * stop
		end
		return cast_point(item, x, y, ctx)
	elseif role == "toggle" then
		if Ability.GetToggleState(item) then return false end
		mark(item)
		Ability.Toggle(item, false, ctx.push == true, true, ctx.tag)
		return true
	elseif role == "buff" or role == "self" then
		local max_d = (spec.when == "hurt" or ctx.hp < 0.65) and 1200 or math.max(fighting_range(ctx), 950)
		if not target or dist(hx, hy, target.x, target.y) > max_d then return false end
		return cast_friendly_item(item, beh, ctx, role == "self" and (spec.when == "hurt" or spec.when == "danger"))
	elseif role == "aoe" then
		local radius = spec.key and Ability.GetLevelSpecialValueFor(item, spec.key, 1) or 0
		if radius <= 0 then radius = 500 end
		local score, hits = circle_score(ctx.units, hx, hy, radius, 0)
		if not worth(score, hits, ctx) then return false end
		if has(beh, B_POINT) and not has(beh, B_NO_TARGET) then
			local x, y = fight.best_circle(hx, hy, ctx.units, math.max(radius, 180), math.max(range, 250), 0, ctx.focus)
			return x ~= nil and cast_point(item, x, y, ctx)
		end
		mark(item)
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		return true
	elseif role == "ground" then
		local radius = math.max((spec.key and Ability.GetLevelSpecialValueFor(item, spec.key, 1)) or special(item, {"radius", "area_of_effect", "impact_radius"}), 180)
		local x, y, score, hits = fight.best_circle(hx, hy, ctx.units, radius, math.max(range, 250), 0, ctx.focus)
		if not x or not worth(score, hits, ctx) then return false end
		return cast_point(item, x, y, ctx)
	elseif role == "midas" then
		local best_u, best_hp = nil, -1
		local lim = math.max(range, 550) + 120
		for _, c in ipairs(ctx.units) do
			if not c.big and not c.hero and not c.immune and dist(hx, hy, c.x, c.y) <= lim and (c.hp or 0) > best_hp then
				best_u, best_hp = c, c.hp or 0
			end
		end
		if not best_u then return false end
		mark(item)
		Ability.CastTarget(item, best_u.npc, false, ctx.push == true, true, ctx.tag)
		return true
	elseif role == "disable" or role == "nuke" or role == "pull" then
		-- Mode-reworked items like item_dc_minotaur_horn may be NO_TARGET self-buffs instead of unit disables
		if has(beh, B_NO_TARGET) and not has(beh, B_UNIT) then
			if not target or dist(hx, hy, target.x, target.y) > math.max(fighting_range(ctx), 950) then return false end
			mark(item)
			Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
			return true
		end
		local u = target
		if role ~= "nuke" and not (u and (u.big or u.hero)) then
			-- lockdown items are for the dangerous ones; find one in reach
			u = nil
			for _, c in ipairs(ctx.units) do
				if c.big and (not u or c.weight > u.weight) then u = c end
			end
		end
		if not u or u.immune or dist(hx, hy, u.x, u.y) > range + 150 then return false end
		-- don't stack a lockdown on one that is already locked down; chain it later instead
		if role == "disable" and disabled(u.npc) then return false end
		if role == "nuke" and not u.big and u.hp <= attack_damage(hero) * 1.2 then return false end
		if role == "pull" and dist(hx, hy, u.x, u.y) <= fighting_range(ctx) then return false end
		mark(item)
		Ability.CastTarget(item, u.npc, false, ctx.push == true, true, ctx.tag)
		return true
	elseif role == "refresh" then
		if not ctx.big or not refresh_worth(hero) then return false end
		mark(item)
		Ability.CastNoTarget(item, false, ctx.push == true, true, ctx.tag)
		return true
	end
	return false
end

-- The fight loop asks for the item list three times in one think (sustain, the early items, the late
-- ones). Within one game tick the answer is the same, so it is kept per tick, hero and `allowed`
-- function. Callers only read it.
local items_memo = {at = -1}
forgetters[#forgetters + 1] = function() items_memo = {at = -1} end

local function sorted_items(hero, allowed)
	local list = {}
	for slot = 0, 5 do
		local item = NPC.GetItemByIndex(hero, slot)
		if item then
			local spec, name = fight.item_spec(item)
			if spec and name and allowed(name, spec) then
				list[#list + 1] = {item = item, rank = ROLE_RANK[spec.role] or 5, slot = slot}
			end
		end
	end
	table.sort(list, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.slot < b.slot
	end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.item end
	return out
end

-- The equipped items the caller allows, in the order a fight should use them.
---@param hero CHero
---@param allowed fun(name: string, spec?: table): boolean
---@return CAbility[]
function fight.items_in_order(hero, allowed)
	local now = clock()
	local memo = items_memo
	if memo.at == now and memo.hero == hero and memo.allowed == allowed and os.clock() - memo.real <= 0.05 then
		return memo.list
	end
	local list = sorted_items(hero, allowed)
	items_memo = {at = now, real = os.clock(), hero = hero, allowed = allowed, list = list}
	return list
end

-- The hero's spell list is 24 slots with eight or nine engine calls each, asked on every think of a
-- fight: it is kept for half a second per hero. Callers only read it; a spell that has just become
-- hidden or unlearnt is turned down by ready() anyway.
local spells_memo = {until_t = -1}
forgetters[#forgetters + 1] = function() spells_memo = {until_t = -1} end

local function read_hero_spells(hero)
	local out = {}
	for i = 0, 23 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab then
			local name = Ability.GetName(ab)
			-- passive both by its data and right now: Aghanim's makes some passives castable (Timbersaw's
			-- Reactive Armor gets a shield), and the static data alone kept those off the list
			if not name:find("^special_bonus") and not name:find("^seasonal_") and not Ability.IsAttributes(ab) and not fight.skipped(name)
				and not (Ability.IsInnate(ab) and Ability.IsHidden(ab)) then
				-- live behaviour first: an affix can make a static passive pressable (v2.4.2 script by another
				-- author); a spell passive in both static and live data still stays out unless it has an active bit
				local flags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab, true) or 0
				local has_active = has(flags, B_NO_TARGET) or has(flags, B_POINT) or has(flags, B_UNIT) or has(flags, B_TOGGLE)
				local passive = Ability.IsPassive(ab, true) and Ability.IsPassive(ab, false) and not has_active
				if not passive and (not has(flags, B_HIDDEN) or not Ability.IsHidden(ab)) then out[#out + 1] = ab end
			end
		end
	end
	return out
end

-- Spells the hero can actually press, in slot order (talents, stat bonus and the event toys are skipped).
---@param hero CHero
---@return CAbility[]
function fight.hero_spells(hero)
	local now = clock()
	local memo = spells_memo
	if memo.hero == hero and now < memo.until_t and now >= memo.until_t - 0.5 then return memo.list end
	local list = read_hero_spells(hero)
	spells_memo = {hero = hero, until_t = now + 0.5, list = list}
	return list
end

-- Calls a chakram we threw back once nothing is left under it, once we have walked off from it,
-- or when mana is running out. One the player threw by hand is left alone, except under self-play
-- (`auto`), where nobody throws by hand: a chakram that is out where we don't know (thrown by
-- another script, such as Umbrella's own Timbersaw kill stealer, or before a reload) comes back
-- once it has been out a while and the fight around the hero is over. In the first test one was
-- left lying, and ours were called back before they got there ("nothing under it" was asked while
-- the chakram was still flying to where the pack was walking).
---@param hero CHero
---@param tag string
---@param push boolean|nil
---@param auto boolean|nil
---@return boolean
function fight.recall_chakram(hero, tag, push, auto)
	local t = clock()
	for _, pair in ipairs(CHAKRAMS) do
		local spot = chakram_spot[pair[1]]
		local back = (spot or auto) and NPC.GetAbility(hero, pair[2])
		local out = back and not Ability.IsHidden(back)
		if out and not spot then
			chakram_seen[pair[1]] = chakram_seen[pair[1]] or t
		else
			chakram_seen[pair[1]] = nil
		end
		if out and ready(hero, back) then
			local hx, hy = origin(hero)
			local dry = NPC.GetMana(hero) < NPC.GetMaxMana(hero) * 0.2
			local call
			if spot then
				-- landed and had half a second to catch what walks in: only then can an empty spot call it
				local landed = t - (chakram_lands[pair[1]] or 0)
				-- the chakram's radius is 200 (more with its augment); a little more than that counts as under it
				local empty = landed > 0.5 and #fight.enemies(hero, spot, 320) == 0
				local far = landed > 1.5 and dist(hx, hy, spot.x, spot.y) > 1000
				call = empty or far or dry
			else
				call = dry or (t - chakram_seen[pair[1]] > 2.5 and #fight.enemies(hero, Entity.GetAbsOrigin(hero), 900) == 0)
			end
			if back and call then
				mark(back)
				Ability.CastNoTarget(back, false, push == true, true, tag)
				chakram_spot[pair[1]], chakram_seen[pair[1]] = nil, nil
				return true
			end
		elseif spot and back and not out then
			-- not out (any more): it came back by itself, out of mana or range
			local throw = NPC.GetAbility(hero, pair[1])
			local thrown = throw and sent[Entity.GetIndex(throw)]
			if not thrown or t - thrown > 3 then chakram_spot[pair[1]] = nil end
		end
	end
	return false
end

-- Timber Chain pulls Timbersaw to a tree and cuts every enemy near the way there (radius 225,
-- npc_abilities.json 2026-12-08). It used to be on the never-pressed list (it needs a tree): now it
-- is thrown at a tree with at least two enemies (or a hero or boss) along the way, the far end not in
-- an attack about to land, and not when hurt. No tree in reach: nothing happens, as before.
local CHAINS = {"shredder_timber_chain_dc", "shredder_timber_chain"}
---@param ctx table fight.context
---@return boolean
function fight.timber_chain(ctx)
	local hero = ctx.hero
	local ab
	for _, name in ipairs(CHAINS) do
		ab = ab or NPC.GetAbility(hero, name)
	end
	if not ab or not ready(hero, ab) or #ctx.units == 0 then return false end
	if Entity.GetHealth(hero) < Entity.GetMaxHealth(hero) * 0.4 then return false end
	local hpos = Entity.GetAbsOrigin(hero)
	local range = Ability.GetCastRange(ab) or 0
	if range <= 0 then range = 750 end
	local radius = special(ab, {"radius"})
	if radius <= 0 then radius = 225 end
	local danger_soon = use("assets.dc_shared").danger_soon
	local best_x, best_y, best_score
	for i, tree in ipairs(Trees.InRadius(hpos, range, true) or {}) do
		if i > 60 then break end
		local tp = Entity.GetAbsOrigin(tree)
		local lx, ly = tp.x - hpos.x, tp.y - hpos.y
		local len2 = lx * lx + ly * ly
		if len2 > 300 * 300 and not (danger_soon and danger_soon(tp.x, tp.y, 1.5, nil) >= 2) then
			local score = 0
			for _, u in ipairs(ctx.units) do
				local f = math.max(0, math.min(1, ((u.x - hpos.x) * lx + (u.y - hpos.y) * ly) / len2))
				if dist(u.x, u.y, hpos.x + lx * f, hpos.y + ly * f) <= radius + (u.hull or 24) * 0.5 then
					score = score + ((u.hero or u.big) and 2 or 1)
				end
			end
			if score >= 2 and (not best_score or score > best_score) then best_x, best_y, best_score = tp.x, tp.y, score end
		end
	end
	if not best_x then return false end
	return cast_point(ab, best_x, best_y, ctx)
end

---@param hero CHero
---@return boolean
function fight.busy(hero)
	if NPC.IsChannellingAbility(hero) then return true end
	for i = 0, 5 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and Ability.IsInAbilityPhase(ab) then return true end
	end
	return false
end

fight.dist = dist
fight.origin = origin
fight.motion = motion
--#endregion

return fight
end
