return function(scope)
local use, modern, routines = scope.use, scope.modern, scope.routines

-- A map of the ground that is about to be hit: telegraphed casts, ground markers, thinkers, linear
-- projectiles and units to stay away from. It gives no orders. Self-play asks it (shared.danger_at)
-- when it rates a spot to stand on, so that after Umbrella's dodger has stepped the hero out of an
-- attack the next step doesn't go straight back into it; and (shared.danger_soon / danger_exit)
-- whether a walk would take the hero into an attack about to land, and where to step out of one
-- the dodger let through (an attack switched off in its list: the first test found several of the
-- Tidehunter automaton's off).
-- The threat tables below, and the way a threat is read off a cast, a particle, a thinker or a
-- projectile, come from the dodger module of the script this one grew out of (dark_carnival2.lua).
-- Its dodging, its window and its Puppet King tracking are not taken: the dodging here is Umbrella's,
-- and the spotlight has its own code in self-play. Not checked in game yet: "Draw Danger Zones"
-- shows on the ground what the map sees.
local danger = {}
local shared = use("assets.dc_shared")
local PAGES = use("assets.dc_menu")

--#region Menu
local ru = PAGES.language == "ru"
local group = PAGES.group(PAGES.autoplay, "Compatibility")
local ui = {}
ui.enable = group:Find("Danger Map") or group:Switch("Danger Map", true, "\u{f3ed}")
ui.enable:ForceLocalization(ru and "Не вставать в опасные зоны" or "Keep Out of Danger Zones")
ui.enable:ToolTip(ru
	and "Автоигра не заходит в атаку, которая сейчас готовится (замах гиганта,\nметка на земле, линия снаряда, зона вокруг Р'шана), и выходит из неё,\nесли доджер Umbrella её пропустил (атака выключена в его списке)."
	or "Self-Play doesn't walk into an attack that is being wound up (a giant's\nsmash, a ground marker, a projectile's lane, the zone around R'shan) and\nsteps out of one that Umbrella's dodger lets through (switched off in its list).")
ui.draw = group:Find("Draw Danger Zones") or group:Switch("Draw Danger Zones", false, "\u{f06e}")
ui.draw:ForceLocalization(ru and "Рисовать опасные зоны" or "Draw Danger Zones")
ui.draw:ToolTip(ru
	and "Рисует на земле зоны, которые видит карта опасности,\nчтобы сверить их с настоящими атаками."
	or "Draws the zones the danger map sees on the ground,\nto check them against the real attacks.")
--#endregion

--#region Data
-- Cast-based threats: what the ability covers once its cast point ends. shape:
--   circle_target  delayed circle where it is aimed (our hero when nothing better is known)
--   circle_self    circle around the caster
--   cone           in front of the caster (angle in degrees)
--   line           corridor in front of the caster; speed > 0 makes it travel; aimed = true: toward
--                  the point it aims at (as circle_target picks it), as long as that plus `tip`;
--                  follow = true: along the caster's facing until it goes, and then the caster itself
--                  (a charge); follow = "aim": along the facing until it goes, then where it was fired
-- `width` is the whole width of a line. The mode's data gives the half of it: its "width",
-- "projectile_width", "*_radius" are a linear projectile's radius, as in Dota. The Morphling's Waveform
-- ("width" 250) drawn 250 wide was half as wide as the game's own marker (thirteenth test, 2026-12-09):
-- every line from the data is twice its value now.
--   keepaway       stay farther than radius from the caster while it lasts
-- delay is time after the cast point; danger 3 = disable or a big hit, 2 = damage/slow, 1 = minor.
local THREATS = {
	giant_clown_melee_smash = {shape = "circle_target", radius = 225, danger = 3},
	giga_clown_melee_smash = {shape = "circle_target", radius = 250, danger = 3},
	giga_frog_melee_smash = {shape = "circle_target", radius = 230, danger = 3},
	giga_clown_jump_smash = {shape = "circle_target", radius = 375, danger = 3},
	giga_clown_earth_shock = {shape = "circle_self", radius = 375, danger = 2},
	giga_frog_rock_throw = {shape = "circle_target", radius = 225, delay = 1.0, danger = 3},
	dark_carnival_flamethrower = {shape = "cone", radius = 750, angle = 45, duration = 3, danger = 2},
	-- The ranged clown ("Остротомёт"): a skillshot, cast point 0.8, 80 wide at 950 a second, cast range 1500
	-- (npc_abilities_custom.txt); it hit the hero five times in the ninth test and wasn't here at all
	ranged_clown_attack = {shape = "line", width = 160, range = 1500, speed = 950, danger = 2},
	-- the whoopie clown's blast: cast point 1.0, 140 wide at 600 a second, cast range 1500
	dark_carnival_whoopie_blast = {shape = "line", width = 280, range = 1500, speed = 600, danger = 2},
	-- three tendrils: straight ahead and yaw_offset (17 degrees) to each side
	dark_carnival_frogmen_tendrils_of_the_deep = {shape = "line", width = 220, range = 600, speed = 400, danger = 3, spread = 17},
	-- the frog shaman ("Жабеня-шаман"): Fish Hex, cast point 0.7, a 2 s hex from a projectile 110 in radius at
	-- 900 a second for 1000 (npc_abilities_custom.txt)
	dark_carnival_frog_shaman_fish_hex = {shape = "line", width = 220, range = 1000, speed = 900, danger = 3},
	-- His Swing (he has no attack but this): a point within 400, cast point 0.85, damage_radius 115, a 2 s
	-- slow and a 200 knockback; 340-730 a hit in the eighteenth test (2026-12-09), every one with no step at
	-- all - it wasn't here. Whether it is a sweep or a blow at the point is [unclear]: a cone 400 + 115 deep
	-- and 120 degrees wide toward where he faces covers both.
	dark_carnival_frog_shaman_swing = {shape = "cone", aimed = true, radius = 515, angle = 120, delay = 0.1, duration = 0.1,
		danger = 3},
	dark_carnival_frog_mystic_bubble_lob = {shape = "circle_target", radius = 300, delay = 1.5, danger = 3},
	frog_emerge = {shape = "circle_self", radius = 300, danger = 3},
	pie_catapult_pie_launch = {shape = "circle_target", radius = 275, speed = 950, danger = 2},
	snail_trebuchet_rock_cluster = {shape = "circle_target", radius = 400, delay = 1.2, danger = 3},
	jester_arrow_barrage = {shape = "line", width = 280, range = 1400, duration = 1, danger = 2},
	jester_summon_jack_in_the_box = {shape = "circle_target", radius = 330, duration = 1.5, danger = 1},
	dark_carnival_monkey_king_boundless_strike = {shape = "line", width = 350, range = 1100, danger = 3},
	-- Onslaught (npc_abilities_custom.txt): aimed at a hero, a 2.5 s wind-up while it turns to its target
	-- (turn_rate 6), then 1.3 s at 1700 (some 2200), knockback_radius 220, twice in a row. A line along its
	-- facing at the cast missed where it went: the hero stepped aside at once and was in the way again when
	-- it had turned (eleventh test, 2026-12-09). Now the line follows its facing and, once it runs, the
	-- beast itself (`follow`); the step out comes as it is about to go.
	dark_carnival_primal_beast_boss_onslaught = {shape = "line", width = 440, range = 2200, delay = 2.5, speed = 1700,
		follow = true, danger = 3},
	dark_carnival_primal_beast_pulverize = {shape = "keepaway", radius = 600, duration = 4, danger = 2},
	-- Trample: for 5.5 s every step he takes hits all within 300 of him (effect_radius, npc_abilities_custom.txt;
	-- not here before the seventeenth test, 2026-12-09: "the beasts' trample isn't dodged")
	dark_carnival_primal_beast_trample = {shape = "keepaway", radius = 300, duration = 5.5, danger = 2},
	dark_carnival_undying_clown_decay = {shape = "circle_target", radius = 345, delay = 1.2, danger = 2},
	dark_carnival_death_prophet_spirit_siphon = {shape = "keepaway", radius = 520, duration = 3, danger = 2},
	dark_carnival_nyx_assassin_impale = {shape = "line", width = 310, range = 750, speed = 500, danger = 3},
	-- The tentacle slams down along its length: its effect (tendril_of_beyond_strike.vpcf) runs from CP0,
	-- "origin" with the caster's angles, to CP1, "end", and is scaled by the distance between the two.
	-- strike_radius 150, cast range 700 (npc_abilities_custom.txt). It used to be a circle of 150 where
	-- the hero stood, which is not where it hits (fifth test, 2026-12-09). The whole length doing damage
	-- is read off the effect, not seen [unclear]; the effect's points are logged once to check.
	dark_carnival_tendril_of_beyond_strike = {shape = "line", aimed = true, width = 300, range = 700, tip = 150, danger = 3},
	dark_carnival_splitting_horror_eldritch_grasp = {shape = "line", width = 220, range = 900, speed = 1100, danger = 3},
	dark_carnival_undead_ogre_seal_flop = {shape = "circle_self", radius = 360, offset = 150, danger = 3},
	-- The undead Tusk's snowball (bone ball): a 1.5 s wind-up, then he rolls at 350 for 4 s - after his target, as
	-- Tusk's Snowball does, not straight (the user, seventeenth test, 2026-12-09). Radius 220 growing 25 a
	-- second; what is within 330 of him through the wind-up is taken along (windup, speed, duration, radius,
	-- grow_rate, windup_grab_radius: npc_abilities_custom.txt). The line follows the way he faces through the
	-- wind-up and then the ball itself, like the Primal Beast's charge. `chase`: rolling after our hero, the
	-- line runs from him to the hero whichever way he faces, and the way out is straight away from him
	-- (exit_from). A step aside only had him turn after the hero, who went from side to side until the ball
	-- came (twenty-ninth test, 2026-12-09: nine steps aside in 2.5 s, hits of 321 and 511 and a kick of 877
	-- next to him). With a 1.5 s start a hero of 300 a second or more stays ahead of it.
	dark_carnival_undead_tusk_bone_ball = {shape = "line", width = 520, range = 1400, delay = 1.5, speed = 350,
		follow = true, chase = true, danger = 3},
	dark_carnival_undead_tusk_walrus_kick = {shape = "circle_self", radius = 220, danger = 3},
	dark_carnival_faceless_void_time_zone_bolt = {shape = "line", width = 200, range = 1000, speed = 900, danger = 3},
	dark_carnival_gaoler_melee_smash = {shape = "circle_target", radius = 250, danger = 2},
	dark_carnival_broodmother_kidnap = {shape = "keepaway", radius = 300, danger = 3},
	dark_carnival_roshan_grab_and_throw = {shape = "keepaway", radius = 650, danger = 3},
	-- The automaton's Gush is a shard wave rolling out from it, not a splash at the target: a point within 5000,
	-- cast point 1.0, "aoe" 250 (a radius: 500 across), 545 a second, 410-575 and a 3 s slow (npc_abilities_
	-- custom.txt). Taken 300 wide and 1400 long until the twenty-second test (2026-12-09: two hits of 346 in
	-- three seconds, "it dodges Tide's Gush terribly"); now 500 wide, to where it aims and 800 on.
	dark_carnival_tidehunter_automaton_gush = {shape = "line", aimed = true, width = 500, range = 5000, tip = 800,
		reach_min = 1500, speed = 545, danger = 3},
	dark_carnival_tidehunter_automaton_ravage = {shape = "line", width = 300, range = 1250, speed = 650, danger = 3},
	-- Backstroke is a Waveform (its talents are the Morphling's): he flies at the point himself, 675 a second,
	-- "width" 200 (400 across), within 3000 after a 1.0 s cast point, 295-415 ("when he flies with his body",
	-- the same test). To where it aims and 250 on, as the Morphling's.
	dark_carnival_tidehunter_automaton_backstroke = {shape = "line", aimed = true, width = 400, range = 3000, tip = 250,
		reach_min = 600, speed = 675, danger = 3},
	-- (a channel of 1.5 s, his attack range 225 and additional_range 250, his hull on top: 500)
	dark_carnival_tidehunter_automaton_anchor_smash = {shape = "circle_self", radius = 500, delay = 1.5, danger = 2},
	-- His Swipe: radius 500, angle 80, cast point 0.36 played at 0.6 speed (about 0.6 s; raging, 2.0 speed and
	-- a 0.5 s cooldown), 180-460 and a 150 knockback. Aimed at the hero he is turned to, and held until the
	-- slowed swing lands (eighteenth test: thirteen swipes, and the hero kept its place at the edge of reach)
	dark_carnival_life_stealer_automaton_swipe = {shape = "cone", aimed = true, radius = 500, angle = 80, delay = 0.25,
		duration = 0.2, danger = 3},
	-- his leap (Open Wounds): cast point 1.0, then 0.5 s in the air to land, radius 350, an 80% slow for 4 s
	-- that leaves the hero to his swipes - a big hit
	dark_carnival_life_stealer_automaton_open_wounds = {shape = "circle_target", radius = 350, delay = 0.5, danger = 3},
	-- The Lich automaton (npc_abilities_custom.txt). Icicle Bomb: cast point 0.75, a projectile at 1200 to the
	-- point (600 at least), 275 round it, then 8 icicles out of it (1200 a second, 1500 long), 900-1400 each.
	-- It landed a fixed 1.0 s after the cast point until the eighteenth test: now when its flight ends.
	-- Icicle Bomb (npc_abilities_custom.txt): cast point 0.75, the bomb flies at 1200 to a point no nearer him
	-- than 600, bursts 275 round and fires icicle_count 8 icicles out of the burst, 100 in radius (200 across),
	-- 1200 a second for 1500; 900-1400 a hit and a full slow for 1 s, each. Only the burst was here: the hero
	-- stood in the icicles' lanes near the middle - three of them over it at the hit (769 twice, twenty-third test,
	-- 2026-12-09; "stand between the launches, the middle blows up too"). Near the burst the lanes (45 degrees
	-- apart) overlap and come at once; past ~700 there is ground between them and time to step into it. So the
	-- hero keeps 850 off where it lands from the cast on (`near`), and the icicles' own lanes (lich_icicle) do
	-- the rest. Which way the eight go is not in the data [unclear]: the first sprays are logged.
	dark_carnival_lich_automaton_icicle_bomb = {shape = "circle_target", radius = 275, speed = 1200, min_range = 600,
		near = 850, danger = 3},
	-- Icicle: cast point 0.8, a shot 100 in radius at 1200 to 2500 (its projectile, lich_icicle, takes over)
	dark_carnival_lich_automaton_icicle = {shape = "line", aimed = true, width = 200, range = 2500, reach_min = 2500,
		speed = 1200, danger = 3},
	dark_carnival_lich_automaton_impending_gaze = {shape = "keepaway", radius = 900, duration = 4, danger = 2},
	dark_carnival_sven_automaton_cleaving_strike = {shape = "cone", radius = 500, angle = 140, danger = 3},
	dark_carnival_sven_automaton_cleave_wave = {shape = "line", width = 150, range = 1200, speed = 1200, danger = 2},
	-- The Morphling Automaton, from the mode's npc_abilities_morphling_boss.txt. Seventh test (2026-12-09):
	-- most of the damage was Adaptive Strike (agility), a channel with no cast point that the cast-phase
	-- poll never saw, and only three of his attacks were here at all, so self-play's own walks (a pickup,
	-- an approach) went straight into the rest. Only what the data pins down: where a spell lands when it
	-- isn't on a unit, or how far it reaches. Aimed ones are taken as aimed at us when he faces us [unclear:
	-- his two Adaptive Strikes go to two heroes]. Starstorm, Chaos Meteor, Spark Wraith and the like land at
	-- random or move about: left to Umbrella's dodger.
	-- Adaptive Strike (agility): channel 1.0, no cast point, radius 350, impact_delay 1.4, strike_count 2
	dark_carnival_morphling_automaton_agi_adaptive_strike = {shape = "circle_target", radius = 350, delay = 1.4,
		duration = 0.3, channel = true, danger = 3},
	-- Adaptive Strike (strength): cast point 0.2, radius 450 around him, impact_delay 1.4, a 3 s stun (and
	-- rings 850 apart, up to 3, not modelled [unclear])
	dark_carnival_morphling_automaton_str_adaptive_strike = {shape = "circle_self", radius = 450, delay = 1.4, danger = 3},
	-- Waveform: he surges to the point, "width" 300 (agility, cast range 925) or 250 (strength, 2000 away,
	-- cast point 1.2), speed 1250: 600 and 500 across
	dark_carnival_morphling_automaton_agi_waveform = {shape = "line", width = 600, range = 925, speed = 1250, danger = 2},
	-- (and never shorter than min_travel_distance 600: aimed at a hero close by, he still surges 600)
	dark_carnival_morphling_automaton_str_waveform = {shape = "line", aimed = true, width = 500, range = 2000, tip = 250,
		reach_min = 600, speed = 1250, danger = 2},
	-- Dragon Slave: cast point 2.75, three of them, "width" 400 (trail_radius 400), 1500 long at 300 a second,
	-- the trail burns 3 s
	dark_carnival_morphling_automaton_lina_dragon_slave = {shape = "line", width = 800, range = 1500, speed = 300,
		duration = 3, danger = 2},
	-- Shrapnel: cast point 0.4, radius 300, hits from 1.2 s on and lasts 8 s
	dark_carnival_morphling_automaton_sniper_shrapnel = {shape = "circle_target", radius = 300, delay = 1.2, duration = 8, danger = 2},
	-- Ghost Ship: cast point 0.3, ghostship_width 650, 2000 long at 650 a second, a 2.5 s stun (whether the
	-- ship's way hurts or only its crash, and so how wide, is [unclear]: kept at 650)
	dark_carnival_morphling_automaton_kunkka_ghostship = {shape = "line", width = 650, range = 2000, speed = 650, danger = 3},
	-- Nether Strike: cast point 1.2, he charges to the point, bash_radius 350, 1500+ damage, a 2 s stun
	dark_carnival_morphling_automaton_spirit_breaker_nether_strike = {shape = "circle_target", radius = 350, danger = 3},
	-- Earthshock: cast point 1.5, he leaps to the point, shock_radius 450
	dark_carnival_morphling_automaton_ursa_earthshock = {shape = "circle_target", radius = 450, danger = 2},
	-- Blast Off: cast point 1.0, he flies to the point (duration 1.2), radius 480, a 2.5 s stun
	dark_carnival_morphling_automaton_techies_suicide = {shape = "circle_target", radius = 480, delay = 1.2, danger = 3},
	-- Scatterblast: cast point 0.4, 300 wide at him to 700 at 1400 (cast range), at 3000 a second: the whole
	-- of it, wherever the aim (taken 700 wide all along; whether these widths are halves too is [unclear]).
	-- As Snapfire he turns to his target while he winds up (the morph: intro_duration 1.5, charge_time 3.0,
	-- turn_rate 90): the blast fixed the way he faced at the cast went where he no longer aimed (thirteenth
	-- test), so the line follows his facing until it goes; the morph itself gives the first warning.
	dark_carnival_morphling_automaton_snapfire_scatterblast = {shape = "line", width = 700, range = 1400, speed = 3000,
		follow = "aim", danger = 3},
	dark_carnival_morphling_automaton_morph_snapfire_scatterblast = {shape = "line", width = 700, range = 1400,
		delay = 4.5, speed = 3000, follow = "aim", danger = 3},
	-- Freezing Field: a channel of 8 s, explosions anywhere within 1000 of him
	dark_carnival_morphling_automaton_crystal_maiden_freezing_field = {shape = "keepaway", radius = 1000, duration = 8,
		channel = true, danger = 2},
	-- Raptor Dance: cast point 1.0, radius 750 around him, four strikes 0.25 s apart
	dark_carnival_morphling_automaton_kez_raptor_dance = {shape = "circle_self", radius = 750, duration = 1.0, danger = 3},
	-- Culling Blade: no cast point, radius 420 at the point, cull_delay 2.7
	dark_carnival_morphling_automaton_axe_culling_blade = {shape = "circle_target", radius = 420, delay = 2.7, danger = 3},
	-- The whip (npc_abilities_cogliacci_boss.txt): channelled 1.3-1.55 s with no cast point, three lashes
	-- 0.5 s apart; start_width 450 at the boss, end_width 225; its effect (cogliacci_whip_aoe.vpcf) is a
	-- range-finder line with a ring. A cone of 700 and 60 degrees was a guess that took a ranged hero in
	-- front of the boss out of reach on every lash. Now a lash 450 wide toward where it aims, re-aimed
	-- while the channel lasts. How long the lash is, is not in the data [unclear]: to the aim and 225 on.
	dark_carnival_cogliacci_whip = {shape = "line", aimed = true, width = 450, range = 1100, tip = 225, delay = 0.2,
		duration = 0.6, channel = true, danger = 3},
	dark_carnival_cogliacci_unicycle_move = {shape = "line", width = 450, range = 2000, speed = 1500, danger = 3},
	dark_carnival_cogliacci_bounce_attack = {shape = "circle_target", radius = 200, delay = 1.0, danger = 2},
	-- The saws fly out from the boss (1700 a hit, three hits killed a 4300-health hero in the third test,
	-- 2026-12-09). The name is the one in the damage record with the prefix the others carry; the radius
	-- and the time are [unclear], taken wide: next to the boss there is no time to step out of a saw's way.
	-- (Wheel of Wonder: no keep-away from him any more - it was a guess of 800, and it sent the hero to the
	-- edge of the arena, where the saws have it cornered (eighth test). The saws themselves are effects the
	-- server places, cogliacci_wheel_projectile_linear: SAW below; they were taken for linear projectiles, in
	-- LINEAR_WIDTH, until the eighteenth test.)
	breathe_fire = {shape = "line", width = 140, range = 1000, speed = 1050, danger = 2},
	-- The Pugna Automaton's Decrepify (npc_abilities_pugna_boss.txt): cast point 2.5, then three waves 1.5 s
	-- apart, 7 of 10 projectiles each, 200 in radius at 320 a second, outward from him to 3000; 245-345 a hit and
	-- -45% speed. Its projectiles were here (pugna_dc_decrepify_projectile, LINEAR_WIDTH), its wind-up wasn't:
	-- Largo stood next to him through it and died as the first wave went off (test of 2026-12-09, "he stood right
	-- next to Pugna when it cast - a mass spell, killed me at once"). Next to him the projectiles overlap; 36
	-- degrees apart they leave room between them (400 wide with the hero's hull) from about 730 out. So 800 off
	-- him from the wind-up until the third wave is out.
	-- (strict: it counts on a walk to hit him too - a melee hero's attack on him walked it back in)
	dark_carnival_pugna_automaton_decrepify = {shape = "keepaway", radius = 800, duration = 3.2, danger = 3, strict = true},
}

-- A channelled drain on our hero (the Pugna Automaton's Life Drain: cast range 1000, drain_buffer 400, 10 s, a
-- ramp up to 215-300 damage; npc_abilities_pugna_boss.txt): it breaks with the distance, so the hero keeps out
-- of the drainer's reach plus the buffer, 1450, for as long as the drain holds it (shared.drain_hit, set by
-- self-play's OnEntityHurt, or a "life_drain" modifier on our hero - its exact name is [unclear]). In the test
-- of 2026-12-09 Largo stood in melee in it and went from 100% to 38% in 6 s.
local DRAIN_RADIUS = 1450

-- Ground telegraphs: CP0 is the centre, CP1.x the radius, and the effect ends when it lands.
local TELEGRAPHS = {
	["particles/enemies/elite_meteoric_target.vpcf"] = {life = 2.5, danger = 3},
	["particles/enemies/calldown_marker.vpcf"] = {life = 1.0, danger = 2},
	["particles/enemies/calldown_marker_ring.vpcf"] = {life = 8.0, danger = 2, zone = true},
	["particles/enemies/submerge_frog_puddle.vpcf"] = {life = 1.5, danger = 3},
	["particles/units/heroes/hero_pugna/pugna_dc_netherblast_pre.vpcf"] = {life = 1.5, danger = 2},
	["particles/enemies/frog_mystic_bubble_lob_ground_decal.vpcf"] = {life = 1.5, danger = 3},
	["particles/gameplay/summoning_box_target.vpcf"] = {life = 1.0, danger = 2},
}
-- anything else under particles/enemies/ that is named like a telegraph
local GENERIC_TELEGRAPH = {life = 1.2, danger = 2}
-- The whip's own telegraphs: cogliacci_whip_aoe.vpcf, a range-finder line (ui_mouseactions/range_finder_line)
-- and a ring, made by the boss. What lands late is the whip's cracks: from 1.66 s after the cast, 3 of them
-- 0.33 s apart, 225 on from the aim and scattered within 350 (crack_* in npc_abilities_cogliacci_boss.txt).
-- In the twelfth test (2026-12-09) the hero stepped out of the lash every 0.5 s and walked back into the
-- cracks: seven hits of 1400-1500. The effect's points, logged in the sixteenth test: a ring, CP0 its
-- centre and CP3.x its radius (WHIP.update); the zone lasts from the effect's creation until it is gone.
-- works: whether these telegraphs gave a shape this match (then the cast-based lash is left out: re-aimed
-- at the hero every 0.5 s, it had the hero dart from side to side); logged: how many were written out.
local WHIP = {fx = "particles/enemies/cogliacci/cogliacci_whip_aoe.vpcf", width = 450, ring = 400, life = 3.2,
	danger = 3, works = false, logged = 0}
-- The Puppet King's saws (Wheel of Wonder, npc_abilities_cogliacci_boss.txt: 20 saws a wave, 4 waves, radius 70,
-- 650-800 a second, 1500-2000 pure a hit). They never came as linear projectiles: OnLinearProjectileCreate did
-- not fire for one in any test, and in the eighteenth (2026-12-09) the hero stood attacking the boss through
-- seven hits of 700-1800, the danger map empty. Each saw is an effect the server makes itself
-- (cogliacci_wheel_projectile_linear.vpcf, custom origin, no owner), so its lane is read from the effect's
-- points: CP0 is taken for where the saw is, and CP1, when it reads as a velocity (flat, 150-3000 long), for
-- where it goes (the effect turns a point into its velocity, as linear projectile effects do); when CP0 moves
-- instead, the velocity is how it moved over 0.08 s or more. What each point means is [unclear]: the first
-- saws' points are logged ("danger: saw fx"). A saw whose way isn't known yet is a circle where it stands.
-- center: the wheel's thinker, boss: the Puppet King (both only for the log).
local SAW = {fx = "particles/enemies/cogliacci/cogliacci_wheel_projectile_linear.vpcf", radius = 70, reach = 2400,
	danger = 3, logged = 0, center = nil, boss = nil}
-- Most delayed hits put a thinker on the target spot first; its duration is the time to impact.
-- radius_by lets one modifier serve several abilities (the giga clowns reuse the giant clown's thinker).
-- zone = harmful for as long as the thinker lives; otherwise it lands when the duration runs out.
local THINKERS = {
	modifier_giant_clown_melee_smash_thinker = {radius = 225, danger = 3,
		radius_by = {giga_clown_melee_smash = 250, giga_clown_jump_smash = 375}},
	modifier_dark_carnival_undying_clown_decay_thinker = {radius = 345, danger = 2},
	modifier_dark_carnival_elite_meteoric_thinker = {radius = 275, danger = 3},
	modifier_dark_carnival_elite_shock_bolt_thinker = {radius = 250, danger = 2, impact = 1.0},
	modifier_dark_carnival_elite_shock_thinker = {radius = 250, danger = 2, impact = 1.0},
	modifier_dark_carnival_monkey_king_spring_telegraph = {radius = 375, danger = 3},
	-- the thinker the Monkey King's Primal Spring really leaves (logged as unknown in the fifteenth test):
	-- impact_radius 415 after a 1.75 s channel (npc_abilities_custom.txt)
	modifier_monkey_king_spring_thinker = {radius = 415, danger = 3, impact = 1.75},
	modifier_pie_target_thinker = {radius = 275, danger = 2, impact = 0.8},
	modifier_ringmaster_whoopee_cushion_thinker = {radius = 440, danger = 1, zone = true},
	modifier_dark_carnival_cogliacci_whoopee_cloud = {radius = 250, danger = 2, zone = true},
	-- where the Wheel of Wonder's saws come from (logged as unknown in the sixteenth and seventeenth tests): the
	-- saws are thickest there, so that ground is kept off while the wheel lasts (rear_wheel_distance 400)
	modifier_dark_carnival_cogliacci_wheel_of_wonder_thinker = {radius = 450, danger = 2, zone = true},
	modifier_dark_carnival_cosmic_jelly_acid_pool = {radius = 330, danger = 2, zone = true},
	modifier_jack_in_the_box_dummy_thinker = {radius = 330, danger = 1, zone = true},
}

-- Thinkers known by the ability that made them, when their modifier's name isn't known: the Morphling's
-- Ion Shell scatters 9 zones within 1400 of him, radius 360, landing after 1 s and burning 350-490 a second
-- for 8 s (npc_abilities_morphling_boss.txt). Not drawn or avoided at all in the tenth test.
local THINKER_ABILITIES = {
	dark_carnival_morphling_automaton_dark_seer_ion_shell = {radius = 360, danger = 2, zone = true},
}
local thinker_logged, infest_logged = {}, {}

-- the cleave warning carries its cone in CP1: x = radius, y = angle
local CONE_TELEGRAPHS = {
	["particles/enemies/cleave_warning.vpcf"] = {life = 0.5, danger = 3},
}

-- Linear projectiles that are not attacks (attacks go through the linear list too but hurt little). The
-- numbers are a projectile's radius, as the mode's data has them (half the width: see THREATS).
local LINEAR_WIDTH = {
	["particles/enemies/bubble_cannon.vpcf"] = 110,
	["particles/enemies/whoopie_blast.vpcf"] = 140,
	["particles/units/heroes/hero_pugna/pugna_dc_decrepify_projectile.vpcf"] = 200,
	["particles/units/heroes/hero_ringmaster/ringmaster_wheel_dagger.vpcf"] = 90,
	-- the Puppet King's saws: wheel_radius 70 (npc_abilities_cogliacci_boss.txt), 120 until the seventeenth test
	["particles/enemies/cogliacci/cogliacci_wheel_projectile_linear.vpcf"] = 70,
	["particles/econ/items/magnataur/shock_of_the_anvil/magnataur_shockanvil.vpcf"] = 150,
	["particles/enemies/lich_icicle.vpcf"] = 100,
	-- the Lich automaton's Chain Frost (dark_carnival_lich_automaton_chain_frost_linear: radius 75, 700 a second,
	-- 1000-1600 a hit, bouncing off his ice spires to a hero within 800); taken 60 until the eighteenth test
	["particles/enemies/lich_linear_chain_frost.vpcf"] = 75,
	["particles/base_attacks/ranged_tower_good_linear.vpcf"] = 80,
	["particles/neutral_fx/mini_rosh_fire.vpcf"] = 70,
	["particles/enemies/splitting_horror/splitting_horror_eldritch_grasp.vpcf"] = 110,
	-- seen in the fifteenth test's log (2026-12-09), each by its firer's ability in the mode's data: the stun
	-- frog's Tendrils (projectile_width 110), Nyx's Impale (width 155), the Tidehunter automaton's Gush (no
	-- width in the data: 150, as its cast line) and Ravage (projectile_width 150), the jester archer's Arrow
	-- Barrage (projectile_width 140). Hero effects all but the frog's: ignored as ours until then.
	["particles/neutral_fx/frogmen_arm_of_the_deep_projectile.vpcf"] = 110,
	["particles/units/heroes/hero_nyx_assassin/nyx_assassin_impale.vpcf"] = 155,
	-- (its "aoe" 250 in the data, a radius as the mode's widths are: 150 until the twenty-second test, two Gushes
	-- of 346 hit the hero, 2026-12-09)
	["particles/econ/items/tidehunter/dark_carnival/tidehunter_carnival_gush_agh.vpcf"] = 250,
	["particles/units/heroes/hero_tidehunter/tidehunter_arm_of_the_deep_projectile.vpcf"] = 150,
	["particles/units/heroes/hero_clinkz/clinkz_searing_arrow_linear_proj.vpcf"] = 140,
	-- The Morphling (sixteenth test): his Waveform (width 250-300, as the cast), his Chakram as Timbersaw (radius
	-- 250 all along its way, 300-420 pure damage a pass and a slow: npc_abilities_morphling_boss.txt; taken 120
	-- wide, the step out of it fell short and the saw caught the hero), the Venomous Gale of his wards (radius 125)
	["particles/econ/items/morphling/morphling_dark_carnival/morphling_dark_carnival_waveform.vpcf"] = 300,
	["particles/units/heroes/hero_shredder/shredder_chakram_morphling_dc.vpcf"] = 250,
	["particles/units/heroes/hero_venomancer/venomancer_venomous_gale.vpcf"] = 125,
	-- the frog shaman's Fish Hex (projectile_radius 110): taken 60 until the eighteenth test, the lane of its
	-- cast (220 wide) was swapped for one 120 wide as the shot came out
	["particles/enemies/frog_shaman_hex_shockwave.vpcf"] = 110,
}
local LINEAR_DANGER = {
	-- a root (the frog's Tendrils) and a stun (Nyx's Impale)
	["particles/neutral_fx/frogmen_arm_of_the_deep_projectile.vpcf"] = 3,
	["particles/units/heroes/hero_nyx_assassin/nyx_assassin_impale.vpcf"] = 3,
	["particles/units/heroes/hero_shredder/shredder_chakram_morphling_dc.vpcf"] = 3,
	["particles/units/heroes/hero_venomancer/venomancer_venomous_gale.vpcf"] = 1,
	["particles/enemies/frog_shaman_hex_shockwave.vpcf"] = 3,
	-- the Lich automaton's icicles (900-1400 and a full slow) and Chain Frost (1000-1600)
	["particles/enemies/lich_icicle.vpcf"] = 3,
	["particles/enemies/lich_linear_chain_frost.vpcf"] = 3,
	-- wheel_damage 1500-2000 a saw (npc_abilities_cogliacci_boss.txt)
	["particles/enemies/cogliacci/cogliacci_wheel_projectile_linear.vpcf"] = 3,
	["particles/enemies/splitting_horror/splitting_horror_eldritch_grasp.vpcf"] = 3,
	["particles/units/heroes/hero_pugna/pugna_dc_decrepify_projectile.vpcf"] = 3,
	-- The ranged clown's shot (203-213 a hit on a hero of 787 in the twenty-first test, 2026-12-09: four hits).
	-- It was 1, minor: the cast's lane (2) went as the shot came out, and the shot's own lane made no step and
	-- held back no walk into it. Our own side's shots are dropped before this (Entity.IsSameTeam).
	["particles/base_attacks/ranged_tower_good_linear.vpcf"] = 2,
	-- the Tidehunter automaton's Gush (410-575 and a 3 s slow, npc_abilities_custom.txt)
	["particles/econ/items/tidehunter/dark_carnival/tidehunter_carnival_gush_agh.vpcf"] = 3,
}
-- Effects from the event's own pickups and sideshows fly as linear projectiles too.
local LINEAR_IGNORE = {"tight_rope_", "rolling_globe", "unicycle", "hero_cannonball", "/heroes/hero_hoodwink/",
	"/heroes/hero_lina/", "/heroes/hero_tinker/", "/heroes/hero_gyrocopter/"}

local KEEPAWAY_UNITS = {
	npc_dota_cosmic_roshan = {radius = 650, danger = 3},
	npc_dota_cogliacci_summon_box = {radius = 170, danger = 2},
}
--#endregion

--#region Threat store
local MARGIN = 40 -- extra distance kept from the edge of an attack (the old dodger's default)
local now = shared.now
local threats, particles = {}, {}
local cast_until = {} -- ability index -> until when its cast counts as already taken
local cast_seen = {} -- ability name -> when its last cast was seen (for the effect log below)
-- effects whose control points are logged a few times, to check a shape against the game
local LOG_FX = {
	["particles/enemies/tendril_of_beyond/tendril_of_beyond_strike.vpcf"] = "dark_carnival_tendril_of_beyond_strike",
}
local fx_logged = 0
-- the first cleave warnings of a match are logged point by point, with who made them and where he faced
local cone_logged = 0
local slots_of = {} -- unit name -> indexes of its abilities that are listed in THREATS
-- entity index -> true for a unit with nothing to watch (no listed ability, not a keep-away unit): most
-- of a wave. Forgotten every few seconds, because indexes are handed out again.
local dull = {}
local active, broken = false, false
local next_scan, next_tidy = 0, 0

local function in_mode()
	return Engine.IsInGame() and shared.level() == "camp"
end

local function selfplay_on()
	-- another module's switch: found by its menu path once
	if not ui.selfplay then ui.selfplay = PAGES.find(PAGES.autoplay, "Self-Play", "Enable") end
	return ui.selfplay ~= nil and ui.selfplay:Get()
end

local function dist(ax, ay, bx, by)
	local dx, dy = ax - bx, ay - by
	return math.sqrt(dx * dx + dy * dy)
end

local function norm(x, y)
	local l = math.sqrt(x * x + y * y)
	if l < 0.0001 then return 1, 0 end
	return x / l, y / l
end

local function facing(unit)
	local f = Entity.GetRotation(unit):GetForward()
	return norm(f.x, f.y)
end

-- The last Icicle Bomb (where it lands, when, and the way it came from the Lich), to log which ways its
-- icicles go: `logged` sprays so far, a few a match
local ICY = {logged = 0}

-- A threat: kind "circle" / "keepaway" (x, y, radius), "cone" (x, y, radius, dx, dy, angle) or "line"
-- (x, y -> x2, y2, width); `impact` is when it lands, `ends` when it is over, `danger` 1..3.
local function add(threat)
	-- (room for the Puppet King's saws: 20 a wave, three entries each until it goes - its circle and its two
	-- ghosts - and the waves overlap. At 160 the oldest went first, a saw still on its way among them: 114-146
	-- threats at the hits of the twenty-fifth test. Now what is over goes first, then the soonest to end.)
	if #threats >= 300 then
		local t = now()
		for i = #threats, 1, -1 do
			if threats[i].ends < t then table.remove(threats, i) end
		end
		if #threats >= 300 then
			local soon_i, soon_end = 1, math.huge
			for i, th in ipairs(threats) do
				if th.ends < soon_end then soon_i, soon_end = i, th.ends end
			end
			table.remove(threats, soon_i)
		end
	end
	threats[#threats + 1] = threat
end

-- Which of our side's heroes the caster is turned to, within `range` and about 37 degrees either way of its
-- facing: where an aimed spell lands. It used to be "us, unless it faces away", which put a circle on our
-- hero for every spell sent anywhere ahead of the caster (tenth test, 2026-12-09: zones on the hero where
-- nothing came). nil when nobody is. Second: that hero.
local function aimed_at(o, fx, fy, range)
	local hero = Heroes.GetLocal()
	if not hero then return nil end
	local best, best_dot, best_h
	for _, h in ipairs(Heroes.GetAll()) do
		if Entity.IsAlive(h) and Entity.IsSameTeam(h, hero) and not NPC.IsIllusion(h) then
			local hp = Entity.GetAbsOrigin(h)
			local d = dist(o.x, o.y, hp.x, hp.y)
			if d > 1 and d <= range + 150 then
				local dot = ((hp.x - o.x) * fx + (hp.y - o.y) * fy) / d
				if dot >= 0.8 and (not best_dot or dot > best_dot) then best, best_dot, best_h = hp, dot, h end
			end
		end
	end
	return best, best_h
end

---@param name string ability name, a key of THREATS
---@param castpoint number seconds until the spell goes off
local function threat_from_cast(name, caster, ability, castpoint)
	local def = THREATS[name]
	local hero = Heroes.GetLocal()
	if not def or not hero then return end
	-- (the whip's own telegraphs say where it lands: see WHIP)
	if name == "dark_carnival_cogliacci_whip" and WHIP.works then return end
	local o, me = Entity.GetAbsOrigin(caster), Entity.GetAbsOrigin(hero)
	local fx, fy = facing(caster)
	local t = now()
	local impact = t + castpoint + (def.delay or 0)
	-- (caster: a projectile from the same unit around its impact replaces a travelling line, see
	-- OnLinearProjectileCreate)
	local base = {name = name, danger = def.danger or 2, z = o.z, caster = Entity.GetIndex(caster)}
	if def.shape == "circle_target" then
		-- on the hero (ours or an ally) the caster is turned to; with none, ahead of it as far as we are
		local range = Ability.GetCastRange(ability) or 600
		-- (as far as 5200: the pie catapult's 5000)
		local at = aimed_at(o, fx, fy, math.min(range, 5200))
		local cx, cy
		if at then
			cx, cy = at.x, at.y
		else
			local reach = math.min(dist(o.x, o.y, me.x, me.y), range)
			cx, cy = o.x + fx * reach, o.y + fy * reach
		end
		-- (not nearer the caster than its min_range: it lands that far along the way)
		local dc = dist(o.x, o.y, cx, cy)
		if def.min_range and dc < def.min_range then
			local ux, uy = norm(cx - o.x, cy - o.y)
			if dc < 1 then ux, uy = fx, fy end
			cx, cy = o.x + ux * def.min_range, o.y + uy * def.min_range
		end
		if def.speed then impact = impact + dist(o.x, o.y, cx, cy) / def.speed end
		base.kind, base.x, base.y, base.radius = "circle", cx, cy, def.radius
		base.impact, base.ends = impact, impact + (def.duration or 0.15)
		-- What flies out of it once it lands (the Lich's Icicle Bomb: 8 icicles), too thick to step between
		-- within `near` of where it lands: kept out of from the cast on (see THREATS)
		if def.near then
			add({name = name .. " (near)", danger = def.danger or 2, z = o.z, kind = "circle", x = cx, y = cy, radius = def.near,
				impact = t, ends = impact + 0.2})
			ICY.bomb = {x = cx, y = cy, at = impact, from = math.deg(math.atan(cy - o.y, cx - o.x))}
		end
	elseif def.shape == "circle_self" then
		local off = def.offset or 0
		base.kind, base.x, base.y, base.radius = "circle", o.x + fx * off, o.y + fy * off, def.radius
		base.impact, base.ends = impact, impact + (def.duration or 0.15)
	elseif def.shape == "cone" then
		-- (aimed: toward the hero the caster is turned to, not its facing as it starts to turn)
		if def.aimed then
			local at = aimed_at(o, fx, fy, def.radius + 100)
			if at then fx, fy = norm(at.x - o.x, at.y - o.y) end
		end
		base.kind, base.x, base.y, base.dx, base.dy = "cone", o.x, o.y, fx, fy
		base.radius, base.angle = def.radius, math.rad(def.angle or 90) / 2
		base.impact, base.ends = impact, impact + (def.duration or 0.15)
	elseif def.shape == "line" then
		local range = def.range or 1000
		if def.aimed then
			-- at us unless the caster faces away, then along its facing (as circle_target); it goes as far
			-- as the aim and `tip` on
			local at = aimed_at(o, fx, fy, range)
			local reach = math.min(dist(o.x, o.y, me.x, me.y), range)
			if at then
				fx, fy = norm(at.x - o.x, at.y - o.y)
				reach = math.min(dist(o.x, o.y, at.x, at.y), range)
			end
			range = math.max(reach + (def.tip or 0), def.reach_min or 0)
			cast_seen[name] = t
		end
		base.kind, base.x, base.y, base.x2, base.y2 = "line", o.x, o.y, o.x + fx * range, o.y + fy * range
		base.width, base.impact, base.speed = def.width or 120, impact, def.speed
		if def.follow then base.follow, base.reach, base.aim_only = Entity.GetIndex(caster), range, def.follow == "aim" end
		if def.chase then
			-- whom it rolls after: the hero of ours the caster is turned to (looked for again through the
			-- wind-up, in scan); roll_at: when it starts to roll
			local _, who = aimed_at(o, fx, fy, range)
			base.chase, base.roll_at, base.chase_idx = true, impact, who and Entity.GetIndex(who) or nil
		end
		base.ends = impact + (def.speed and range / def.speed or 0.15) + (def.duration or 0)
		if def.spread then
			-- side lines of a fan, rotated off the main one
			for _, deg in ipairs({-def.spread, def.spread}) do
				local a = math.rad(deg)
				local sx, sy = fx * math.cos(a) - fy * math.sin(a), fx * math.sin(a) + fy * math.cos(a)
				local side = {}
				for key, value in pairs(base) do side[key] = value end
				side.x2, side.y2 = o.x + sx * range, o.y + sy * range
				add(side)
			end
		end
	elseif def.shape == "keepaway" then
		-- stay away from the caster while it lasts (it is followed by index in scan())
		base.kind, base.x, base.y, base.radius = "keepaway", o.x, o.y, def.radius
		base.unit_index, base.impact, base.ends = Entity.GetIndex(caster), t, impact + (def.duration or 2)
		base.strict = def.strict
	end
	if base.kind then add(base) end
end

-- Each cast is taken once, by whichever sees it first: the animation event or the poll.
local function note_cast(caster, ability, castpoint, t)
	local name = Ability.GetName(ability)
	local def = THREATS[name]
	if not def then return end
	local idx = Entity.GetIndex(ability)
	if t < (cast_until[idx] or 0) then return end
	-- (a keep-away follows its caster for all its duration: taken once, not again every poll of a channel)
	cast_until[idx] = t + castpoint + (def.delay or 0) + (def.shape == "keepaway" and (def.duration or 2) or 0.3)
	threat_from_cast(name, caster, ability, castpoint)
end

-- Which ability slots of this kind of unit can make a threat (asked once per unit name). The Morphling
-- gets the spells he borrows as the fight goes on (his unit has five abilities in npc_units_custom.txt,
-- none of them Scatterblast or Dragon Slave): asked once, his list never had them, and not one of them
-- was ever seen cast (twelfth and thirteenth tests, 2026-12-09). His is asked again every second, over
-- all the slots a unit can have.
local function threat_slots(unit, name)
	local slots = slots_of[name]
	local dynamic = name == "npc_dota_morphling_automaton"
	if not slots or (dynamic and now() - (slots.at or 0) > 1) then
		slots = {at = now()}
		for i = 0, dynamic and 34 or 15 do
			local ab = NPC.GetAbilityByIndex(unit, i)
			if ab and THREATS[Ability.GetName(ab)] then slots[#slots + 1] = i end
		end
		slots_of[name] = slots
	end
	return slots
end

-- Balls that bounce and then roll on (the Puppet King's Bounce Attack, npc_abilities_cogliacci_boss.txt:
-- bounce_count 3, bounce_speed 583, then roll_speed 500 for up to roll_max_distance 4000, roll_radius
-- 175-200 with 1500-2500 damage and a 1 s stun). Umbrella's dodger has the impact and the burn in its list,
-- not the roll (gui.json, "Boss Attacks/Puppet King"), and the danger map had only the first impact: the
-- ball kept rolling through the hero (fifth test, 2026-12-09). Each ball is followed as a unit: where it is
-- and the way it is going for the next 1.4 s, from its last two positions.
local ROLLERS = {
	npc_dota_cogliacci_bounce_ball = {radius = 200, ahead = 1.4, danger = 3},
	-- The Box Summons: boxes fly at heroes (box_travel_time ~1 s, chase for up to 2.5 s, chase_hit_radius 100,
	-- a 600 knockback; the same file). A box on its way is followed like a ball.
	npc_dota_cogliacci_summon_box = {radius = 150, ahead = 0.8, danger = 3},
}
local roll_prev = {}
local function roller(unit, idx, name, t)
	local def = ROLLERS[name]
	local at = Entity.GetAbsOrigin(unit)
	local prev = roll_prev[idx]
	roll_prev[idx] = {x = at.x, y = at.y, t = t}
	local x2, y2, speed = at.x, at.y, nil
	if prev and t - prev.t > 0.04 and t - prev.t < 0.6 then
		local vx, vy = (at.x - prev.x) / (t - prev.t), (at.y - prev.y) / (t - prev.t)
		local v = math.sqrt(vx * vx + vy * vy)
		if v > 120 then
			local reach = math.min(v * def.ahead, 1200)
			x2, y2, speed = at.x + vx / v * reach, at.y + vy / v * reach, v
		end
	end
	-- (its front is where it is now: `impact` is this scan, and `speed` how fast it comes on, for danger_eta)
	for _, th in ipairs(threats) do
		if th.roller == idx then
			th.x, th.y, th.z, th.x2, th.y2, th.ends, th.impact, th.speed = at.x, at.y, at.z, x2, y2, t + 0.3, t, speed
			return
		end
	end
	add({kind = "line", name = name, roller = idx, x = at.x, y = at.y, z = at.z, x2 = x2, y2 = y2,
		width = def.radius * 2, danger = def.danger, impact = t, ends = t + 0.3, speed = speed})
end

-- Units that watch a line in front of them and pull whoever crosses it: the Morphling's Aether Remnant
-- copies (remnant_watch_distance 800, remnant_watch_radius 160, 600-840 damage and a pull; on the neutral
-- team, MOVE_NONE: npc_abilities_morphling_boss.txt, npc_units_custom.txt). Not on the map in the tenth test.
local WATCHERS = {npc_dota_dark_carnival_morphling_aether_remnant = {length = 800, width = 320, danger = 3}}
local watch_next, morph_seen = 0, -99
local function watchers(hero, pos, t)
	if t < watch_next or t - morph_seen > 15 then return end
	watch_next = t + 0.25
	for _, unit in ipairs(NPCs.InRadius(pos, 1800, Entity.GetTeamNum(hero), Enum.TeamType.TEAM_BOTH, true, true) or {}) do
		local def = WATCHERS[NPC.GetUnitName(unit) or ""]
		if def and Entity.IsAlive(unit) then
			local at = Entity.GetAbsOrigin(unit)
			local fx, fy = facing(unit)
			local idx, known = Entity.GetIndex(unit), false
			for _, th in ipairs(threats) do
				if th.watcher == idx then
					th.x, th.y, th.x2, th.y2, th.ends = at.x, at.y, at.x + fx * def.length, at.y + fy * def.length, t + 0.5
					known = true
				end
			end
			if not known then
				add({kind = "line", name = "aether_remnant", watcher = idx, x = at.x, y = at.y, z = at.z,
					x2 = at.x + fx * def.length, y2 = at.y + fy * def.length, width = def.width, danger = def.danger,
					impact = t, ends = t + 0.5})
			end
		end
	end
end

-- Ten times a second: casts in progress around the hero (the animation event can come before the
-- ability reports its cast phase, or not at all) and the units to stay away from.
local function scan(hero, t)
	local pos = Entity.GetAbsOrigin(hero)
	-- an infested host moves, and its burst circle with it; a circle that sits on our hero (the modifier on
	-- the boss inside us) is ours to carry away from the allies (shared.infested_me_until)
	for _, th in ipairs(threats) do
		if th.host and th.ends >= t then
			local ok_h, at = pcall(Entity.GetAbsOrigin, th.host)
			if ok_h and at then th.x, th.y, th.z = at.x, at.y, at.z end
			if dist(th.x, th.y, pos.x, pos.y) < 60 then
				shared.infested_me_until = th.ends
				th.ends = t
			end
		end
	end
	-- 2600 around: the Morphling's Waveform is cast from up to 2000 away (cast range, npc_abilities_morphling_boss
	-- .txt), and within 1600 a cast from farther out was never seen - every Waveform that hit in the sixteenth
	-- test (2026-12-09) came with no step at all. Units with nothing to watch cost a table lookup (`dull`).
	-- (3100 since the twenty-second test: the Tidehunter automaton's Backstroke flies at a point within 3000)
	-- (and every 0.3 s as far as 5200: the pie catapult throws at 5000 - cast range, npc_abilities_custom.txt -
	-- with a 0.7 s wind-up, and from beyond 3100 its pies came unseen: 591 with nothing on the map where it
	-- landed, test of 2026-12-09)
	local scan_r = 3100
	if t >= (SAW.far_scan_at or 0) then
		SAW.far_scan_at = t + 0.3
		scan_r = 5200
	end
	local list = NPCs.InRadius(pos, scan_r, Entity.GetTeamNum(hero), Enum.TeamType.TEAM_ENEMY, true, true) or {}
	for _, unit in ipairs(list) do
		local unit_index = Entity.GetIndex(unit)
		local name = not dull[unit_index] and not NPC.IsHero(unit) and NPC.GetUnitName(unit) or nil
		if name == "npc_dota_morphling_automaton" then morph_seen = t end
		if name and not KEEPAWAY_UNITS[name] and not ROLLERS[name] and #threat_slots(unit, name) == 0 then name = nil end
		if not name then
			dull[unit_index] = true
		elseif Entity.IsAlive(unit) then
			if name == "npc_dota_boss_cogliacci" then SAW.boss = unit end
			if ROLLERS[name] then roller(unit, unit_index, name, t) end
			local keep = KEEPAWAY_UNITS[name]
			if keep then
				local at, idx, known = Entity.GetAbsOrigin(unit), unit_index, false
				for _, th in ipairs(threats) do
					if th.kind == "keepaway" and th.unit_index == idx and th.standing then
						th.x, th.y, th.z, th.ends = at.x, at.y, at.z, t + 0.5
						known = true
					end
				end
				if not known then
					add({kind = "keepaway", name = name, standing = true, unit_index = idx, x = at.x, y = at.y, z = at.z,
						radius = keep.radius, danger = keep.danger, impact = t, ends = t + 0.5})
				end
			end
			local slots = threat_slots(unit, name)
			if #slots > 0 then
				-- a keep-away cast follows its caster
				local idx = unit_index
				for _, th in ipairs(threats) do
					if th.kind == "keepaway" and th.unit_index == idx and not th.standing then
						local at = Entity.GetAbsOrigin(unit)
						th.x, th.y = at.x, at.y
					elseif th.follow == idx and not (th.aim_only and t > th.impact) then
						-- a charge that turns: from where the caster is, the way it faces now; once it runs its
						-- front is the caster (impact moves with it, for danger_eta), and what is left of the run
						local at = Entity.GetAbsOrigin(unit)
						local fx, fy = facing(unit)
						local left = th.reach
						if t > th.impact then
							left = math.max(0, (th.ends - t) * (th.speed or 0))
							th.impact = t
						end
						th.x, th.y, th.x2, th.y2 = at.x, at.y, at.x + fx * left, at.y + fy * left
						if th.chase then
							-- a ball after a hero: whom, looked for again through the wind-up; after ours, the
							-- line runs to our hero (as far as the ball still gets) whichever way the caster faces
							if t < th.roll_at then
								local _, who = aimed_at(at, fx, fy, th.reach)
								if who then th.chase_idx = Entity.GetIndex(who) end
							end
							th.chase_me = false
							if th.chase_idx and th.chase_idx == Entity.GetIndex(hero) then
								local d = dist(at.x, at.y, pos.x, pos.y)
								if d > 1 then
									local len = math.min(d, left)
									th.x2, th.y2 = at.x + (pos.x - at.x) / d * len, at.y + (pos.y - at.y) / d * len
									th.chase_me = true
								end
							end
						end
					end
				end
				for _, i in ipairs(slots) do
					local ab = NPC.GetAbilityByIndex(unit, i)
					-- (a channel with no cast point, like the whip, has no cast phase to catch: its channel is)
					if ab and (Ability.IsInAbilityPhase(ab) or (THREATS[Ability.GetName(ab)].channel and Ability.IsChannelling(ab))) then
						note_cast(unit, ab, Ability.GetCastPoint(ab, true) or 0.3, t)
						break
					end
				end
			end
		end
	end
	-- a drain on our hero: out of the drainer's reach (DRAIN_RADIUS). Not tied to the drainer as the unit we
	-- go to hit: an attack on it must not walk the hero back in.
	local drainer
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		if (Modifier.GetName(m) or ""):lower():find("life_drain", 1, true) then
			local c = Modifier.GetCaster(m)
			if c and c ~= hero and Entity.GetTeamNum(c) ~= Entity.GetTeamNum(hero) then
				drainer = c
				break
			end
		end
	end
	local dh = shared.drain_hit
	if not drainer and dh and t - dh.t < 0.6 then drainer = dh.src end
	if drainer and Entity.IsAlive(drainer) then
		local at, idx, known = Entity.GetAbsOrigin(drainer), Entity.GetIndex(drainer), false
		for _, th in ipairs(threats) do
			if th.drain == idx then
				th.x, th.y, th.z, th.ends = at.x, at.y, at.z, t + 0.5
				known = true
			end
		end
		if not known then
			add({kind = "keepaway", name = "life_drain", drain = idx, x = at.x, y = at.y, z = at.z, radius = DRAIN_RADIUS,
				danger = 3, impact = t, ends = t + 0.5})
		end
	end
end

---@param enemy boolean|nil fired by a unit known to be an enemy
local function linear_ignored(name, enemy)
	if LINEAR_WIDTH[name] then return false end
	-- hero and cosmetic effects are ours or our allies' unless listed above (or fired by a known enemy)
	if not enemy and (name:find("/heroes/hero_", 1, true) or name:find("particles/econ/", 1, true)) then return true end
	for _, part in ipairs(LINEAR_IGNORE) do
		if name:find(part, 1, true) then return true end
	end
	return false
end

local function hits(th, x, y, t)
	if th.ends < t then return false end
	local kind = th.kind
	if kind == "circle" or kind == "keepaway" then
		return dist(x, y, th.x, th.y) <= th.radius + MARGIN
	elseif kind == "cone" then
		local dx, dy = x - th.x, y - th.y
		local d = math.sqrt(dx * dx + dy * dy)
		if d > th.radius + MARGIN then return false end
		if d < 60 then return true end
		local cos = (dx * th.dx + dy * th.dy) / d
		return math.acos(math.max(-1, math.min(1, cos))) <= th.angle + MARGIN / d
	elseif kind == "line" then
		local lx, ly = th.x2 - th.x, th.y2 - th.y
		local len = lx * lx + ly * ly
		local proj = len > 0 and ((x - th.x) * lx + (y - th.y) * ly) / len or 0
		local f = math.max(0, math.min(1, proj))
		local pad = th.width / 2 + (th.margin or (MARGIN + 30))
		if dist(x, y, th.x + lx * f, th.y + ly * f) > pad then return false end
		-- A travelling line has gone past what lies behind its front: that ground is safe again. Taken whole,
		-- the lanes of the Puppet King's saws left only the ground behind where they come from, and the hero
		-- went there and died (seventeenth test, 2026-12-09).
		if th.speed and th.speed > 0 and t > th.impact and len > 0 then
			local front = (t - th.impact) * th.speed
			if proj * math.sqrt(len) < front - pad then return false end
		end
		return true
	end
	return false
end

-- When a threat reaches (x, y): a travelling line when its front does (it leaves its start at `impact`),
-- anything else at `impact`. A lane whose saw or shot is still far off isn't "about to land" yet.
local function reach_time(th, x, y)
	-- (a ball rolling after our hero comes whatever the hero does: now, from its cast on)
	if th.chase_me then return math.min(th.impact, now()) end
	if th.kind == "line" and th.speed and th.speed > 0 then
		local lx, ly = th.x2 - th.x, th.y2 - th.y
		local len = math.sqrt(lx * lx + ly * ly)
		if len > 1 then
			local along = ((x - th.x) * lx + (y - th.y) * ly) / len
			return th.impact + math.max(0, along - th.width / 2) / th.speed
		end
	end
	return th.impact
end

local function worst_at(x, y)
	local t = now()
	local worst = 0
	for i = 1, #threats do
		local th = threats[i]
		if th.danger > worst and hits(th, x, y, t) then worst = th.danger end
	end
	return worst
end

-- How dangerous the point is right now: 0 (clear), 1 (minor), 2 (damage, slow), 3 (a disable or a big hit).
-- Called from self-play's think, so it must never throw: after an error the map switches itself off.
shared.danger_at = function(x, y)
	if not active or #threats == 0 or not ui.enable:Get() then return 0 end
	-- the sideshows have their own hazard code in self-play
	local encounter = shared.encounter
	if encounter and encounter:find("^bonus_") then return 0 end
	local ok, worst = pcall(worst_at, x, y)
	if ok then return worst end
	broken, active, threats, particles = true, false, {}, {}
	Log.Write("[DarkCarnival] danger map switched off after an error: " .. tostring(worst))
	return 0
end
if modern then
	routines.danger_at = shared.danger_at
	if not routines.live.danger_at then routines.live.danger_at = shared.danger_at end
end

-- The worst threat at a point that lands within `horizon` seconds or is already on the ground.
-- skip_unit: the entity index of a unit whose keep-away circle doesn't count (the unit we go to hit).
-- no_saw: the Puppet King's saws left out (they have their own planner: saw_plan)
local SAW_NAME = "cogliacci_wheel_projectile_linear"
local function soon_at(x, y, horizon, skip_unit, no_saw)
	local t = now()
	local worst = 0
	for i = 1, #threats do
		local th = threats[i]
		if th.danger > worst and th.impact <= t + horizon and (skip_unit == nil or th.unit_index ~= skip_unit or th.strict)
			and not (no_saw and th.name == SAW_NAME)
			and hits(th, x, y, t) and reach_time(th, x, y) <= t + horizon then
			worst = th.danger
		end
	end
	return worst
end

-- the name of the worst threat at a point within `horizon` seconds (for the log)
local function name_at(x, y, horizon)
	local t = now()
	local worst, name = 0, nil
	for i = 1, #threats do
		local th = threats[i]
		if th.danger > worst and th.impact <= t + horizon and hits(th, x, y, t) and reach_time(th, x, y) <= t + horizon then
			worst, name = th.danger, th.name
		end
	end
	return name
end

local function usable()
	if not active or #threats == 0 or not ui.enable:Get() then return false end
	local encounter = shared.encounter
	return not (encounter and encounter:find("^bonus_"))
end

local function fail(err)
	broken, active, threats, particles = true, false, {}, {}
	Log.Write("[DarkCarnival] danger map switched off after an error: " .. tostring(err))
end

-- Like danger_at, but only for what is about to land (or already has): self-play asks it whether to
-- step out of where it stands and whether a walk would take it into an attack.
---@param x number
---@param y number
---@param horizon number seconds ahead
---@param skip_unit integer|nil
---@param no_saw boolean|nil the Puppet King's saws left out
---@return integer
shared.danger_soon = function(x, y, horizon, skip_unit, no_saw)
	if not usable() then return 0 end
	local ok, worst = pcall(soon_at, x, y, horizon, skip_unit, no_saw)
	if ok then return worst end
	fail(worst)
	return 0
end

-- Seconds until the soonest threat of at least `min_danger` reaches (x, y), within `horizon`; nil for none.
-- A travelling line (projectile, charge, ball) reaches the point when its front does: the front leaves the
-- start at `impact` and comes on at `speed`; one whose front is past the point is not counted.
local function eta_at(x, y, horizon, min_danger)
	local t = now()
	local best
	for i = 1, #threats do
		local th = threats[i]
		if th.danger >= min_danger and th.impact <= t + horizon and hits(th, x, y, t) then
			local eta
			if th.kind == "line" and th.speed and th.speed > 0 then
				local lx, ly = th.x2 - th.x, th.y2 - th.y
				local len = math.sqrt(lx * lx + ly * ly)
				local along = len > 1 and ((x - th.x) * lx + (y - th.y) * ly) / len or 0
				eta = th.impact + along / th.speed - t
				if eta < -(th.width or 120) / th.speed then eta = nil else eta = math.max(0, eta) end
			else
				eta = math.max(0, th.impact - t)
			end
			if eta and eta <= horizon and (not best or eta < best) then best = eta end
		end
	end
	return best
end

---@return number|nil
shared.danger_eta = function(x, y, horizon, min_danger)
	if not usable() then return nil end
	local ok, eta = pcall(eta_at, x, y, horizon, min_danger)
	if ok then return eta end
	fail(eta)
	return nil
end

-- For the log when an attack lands on the hero: the threats the map has that cover the point (lines by their
-- whole length, whether their front has passed or not), each with when it lands and ends, against now. Four
-- shots of the ranged clowns hit the hero with no step before two of them, and the log couldn't tell a
-- shot the map never had from one it had and the hero walked into (test of 2026-12-09).
---@return string
shared.danger_explain = function(x, y)
	if not active then return "map off" end
	local t = now()
	local parts, n = {}, 0
	for i = 1, #threats do
		local th = threats[i]
		if th.ends >= t - 1 then
			n = n + 1
			local covers
			if th.kind == "line" then
				local lx, ly = th.x2 - th.x, th.y2 - th.y
				local len = lx * lx + ly * ly
				local f = len > 0 and math.max(0, math.min(1, ((x - th.x) * lx + (y - th.y) * ly) / len)) or 0
				covers = dist(x, y, th.x + lx * f, th.y + ly * f) <= th.width / 2 + 60
			elseif th.radius then
				covers = dist(x, y, th.x, th.y) <= th.radius + 60
			end
			if covers and #parts < 3 then
				parts[#parts + 1] = string.format("%s lands %+.2f ends %+.2f", tostring(th.name), th.impact - t, th.ends - t)
			end
		end
	end
	return string.format("map: %d threats, here: %s", n, #parts > 0 and table.concat(parts, "; ") or "none")
end

---@return string|nil
shared.danger_name = function(x, y, horizon)
	if not usable() then return nil end
	local ok, name = pcall(name_at, x, y, horizon)
	if ok then return name end
	fail(name)
	return nil
end

-- rings searched for a way out, nearest first: the first ring with a clear, walkable point wins
local EXIT_RINGS = {150, 240, 340, 450, 580, 720}
-- What a way out may have on it, tried in turn: {worst danger allowed, seconds looked ahead beyond the horizon}.
-- Among the saws' lanes nothing stays clear for long; a point that is clear for now (the saws on its lane
-- still far) beats standing in the lane of the one coming.
local EXIT_TRIES = {{0, 1}, {1, 1}, {1, 0}, {1, -0.8}}

-- With nothing clear for long (a row of the Puppet King's saws, each about to go off one way or the other):
-- the point that stays clear longest after the walk there (at 300 a second), with a quarter second to spare.
-- The nearest point clear "for now" had the hero hop from column to column, into the next to go off (the
-- mock of the eighteenth test's saw rows). The point is kept for half the time it was found clear.
local function latest_clear(x, y, z)
	local best_x, best_y, best_m, best_eta
	for _, r in ipairs(EXIT_RINGS) do
		for k = 0, 23 do
			local a = k * math.pi / 12
			local px, py = x + math.cos(a) * r, y + math.sin(a) * r
			if GridNav.IsTraversable(Vector(px, py, z)) then
				local eta = eta_at(px, py, 5, 2) or 5
				local m = eta - r / 300
				-- (a nearer point wins unless a further one is clearly longer clear)
				if m >= 0.25 and (not best_m or m > best_m + 0.05) then best_x, best_y, best_m, best_eta = px, py, m, eta end
			end
		end
	end
	if best_x then return best_x, best_y, math.max(0.3, best_eta * 0.5) end
	return nil, nil, nil
end

local function exit_from(x, y, z, horizon)
	local t = now()
	-- A ball rolling after our hero (THREATS: chase): straight away from it - or as near that as the ground
	-- lets - 600 out, where nothing worse than a minor zone lands. Rings round the hero found a point aside,
	-- the caster turned after the hero, and the next point was on the other side (twenty-ninth test).
	for i = 1, #threats do
		local th = threats[i]
		if th.chase_me and hits(th, x, y, t) then
			local away = math.atan(y - th.y, x - th.x)
			for _, off in ipairs({0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4, 1.75, -1.75}) do
				local ca, sa = math.cos(away + off), math.sin(away + off)
				local px, py = x + ca * 600, y + sa * 600
				if GridNav.IsTraversable(Vector(x + ca * 300, y + sa * 300, z)) and GridNav.IsTraversable(Vector(px, py, z)) then
					local worst = 0
					for j = 1, #threats do
						local o = threats[j]
						if not o.chase_me and o.danger > worst and o.impact <= t + horizon and hits(o, px, py, t)
							and reach_time(o, px, py) <= t + horizon then
							worst = o.danger
						end
					end
					if worst <= 1 then return px, py, horizon end
				end
			end
			break
		end
	end
	-- in a boss arena, of the ways out of one ring the one toward the middle (shared.arena_center): room on
	-- every side for what comes next, where the edge leaves none
	local mid = shared.arena_center
	-- First a point clear of everything; with none (a fight among several shots' lanes and the minor zones
	-- around them), one where nothing worse than a minor zone lands: no point at all left the hero standing
	-- in a ranged clown's lane (fourteenth test, 2026-12-09). Then the point clear for longest (latest_clear),
	-- and only then one clear for the next moment.
	for i, try in ipairs(EXIT_TRIES) do
		if i == 3 then
			local lx, ly, la = latest_clear(x, y, z)
			if lx then return lx, ly, la end
		end
		local pass, ahead = try[1], horizon + try[2]
		for _, r in ipairs(EXIT_RINGS) do
			local best_x, best_y, best_room, best_mid
			-- (24 ways round: between saw lanes the free ground is narrow, and 16 missed it)
			for k = 0, 23 do
				local a = k * math.pi / 12
				local ca, sa = math.cos(a), math.sin(a)
				local px, py = x + ca * r, y + sa * r
				-- a little longer than the threat itself, so the hero isn't sent back in as it ends
				if soon_at(px, py, ahead) <= pass and GridNav.IsTraversable(Vector(px, py, z)) then
					-- room to spare: the point a step further out is clear too
					local room = soon_at(px + ca * 120, py + sa * 120, ahead) <= pass and 1 or 0
					local md = mid and dist(px, py, mid.x, mid.y) or 0
					if not best_room or room > best_room or (room == best_room and md < best_mid) then
						best_x, best_y, best_room, best_mid = px, py, room, md
					end
					if room == 1 and not mid then break end
				end
			end
			if best_x then return best_x, best_y, ahead end
		end
	end
	-- Inside a keep-away wider than the rings reach (a drain's 1450, Freezing Field's 1000) and near its
	-- caster: no ring gets out of it, and the hero stood. Now a step of 500 straight away from its centre (or
	-- the first walkable way within 90 degrees of that) where nothing else lands; the next think steps on.
	-- (A circle as wide as that too: the ground around an Icicle Bomb, 850.)
	local wide
	for i = 1, #threats do
		local th = threats[i]
		if (th.kind == "keepaway" or th.kind == "circle") and th.ends >= t and th.radius > EXIT_RINGS[#EXIT_RINGS] - 100
			and dist(x, y, th.x, th.y) <= th.radius + MARGIN and (not wide or th.radius > wide.radius) then
			wide = th
		end
	end
	if wide then
		local base = math.atan(y - wide.y, x - wide.x)
		for _, off in ipairs({0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.57, -1.57}) do
			local a = base + off
			local px, py = x + math.cos(a) * 500, y + math.sin(a) * 500
			if GridNav.IsTraversable(Vector(px, py, z)) then
				local worst = 0
				for i = 1, #threats do
					local o = threats[i]
					if o ~= wide and o.danger > worst and o.impact <= t + horizon and hits(o, px, py, t)
						and reach_time(o, px, py) <= t + horizon then
						worst = o.danger
					end
				end
				if worst <= 1 then return px, py, horizon end
			end
		end
	end
	return nil, nil, nil
end

-- A clear, walkable point near (x, y), out of everything that lands within `horizon` seconds; nil when
-- there is none within reach.
---@param x number
---@param y number
---@param z number
---@param horizon number
---@return number|nil x
---@return number|nil y
---@return number|nil ahead seconds ahead the point was found clear for
shared.danger_exit = function(x, y, z, horizon)
	if not usable() then return nil, nil, nil end
	local ok, ex, ey, ahead = pcall(exit_from, x, y, z, horizon)
	if ok then return ex, ey, ahead end
	fail(ex)
	return nil, nil, nil
end

-- The Puppet King's saws, planned in time. A row of 20 saws 150 apart, each going off one way or the other
-- along the arena at 740 at its own moment (SAW): with lanes 140 wide and 35 to spare every point near the row
-- is in some lane, and the way out picked by exit_from (the point clear longest) was judged at its end only -
-- the walk there crossed lanes whose saws were already on their way. The user, again after the twenty-fourth
-- test (2026-12-09): four hits of 1800 with the hero "stepping out" fifteen times in ten seconds, two or three
-- lanes over it at each hit. Here each saw is a body moving in time: on its start until it goes, then along its
-- lane (a ghost both ways while its way is unknown). A plan is a walk at the hero's speed, after a moment to
-- react, to a point around (16 ways, 160-640 out), then a stay there; it is good when no saw's body comes
-- within its radius, the hero's hull and `pad` of the hero over the next `horizon` seconds. Staying put is
-- good enough when it is clear; else the nearest good point (the one walked to before, if still good), else
-- the one hit latest.
-- (react: an order reaches the hero and it turns in about a quarter of a second)
local SAW_PLAN = {horizon = 2.0, step = 0.1, react = 0.25, pad = 45, near = 1100}
local SAW_RINGS = {160, 320, 480, 640}

-- cur_to: where the hero is walking now (it goes on there until a new order takes hold)
local function saw_plan(x, y, z, speed, prev, cur_to)
	local t = now()
	local list = {}
	for i = 1, #threats do
		local th = threats[i]
		if th.name == SAW_NAME and th.ends >= t then
			local s = {kind = th.kind, x = th.x, y = th.y, impact = th.impact or t, ends = th.ends}
			local near
			if th.kind == "line" then
				local lx, ly = th.x2 - th.x, th.y2 - th.y
				local len = math.sqrt(lx * lx + ly * ly)
				if len > 1 then
					s.ux, s.uy, s.len, s.speed = lx / len, ly / len, len, th.speed or 0
					local f = math.max(0, math.min(len, (x - th.x) * s.ux + (y - th.y) * s.uy))
					near = dist(x, y, th.x + s.ux * f, th.y + s.uy * f) <= SAW_PLAN.near
				end
			else
				near = dist(x, y, th.x, th.y) <= SAW_PLAN.near
			end
			if near then list[#list + 1] = s end
		end
	end
	if #list == 0 then return nil end
	local reach = SAW.radius + 24 + SAW_PLAN.pad
	local reach2 = reach * reach
	local H, dt, react = SAW_PLAN.horizon, SAW_PLAN.step, SAW_PLAN.react
	local n = #list
	-- where the hero is after the moment to react: still on its way to cur_to, or where it stands
	local rx, ry = x, y
	if cur_to then
		local dc = dist(x, y, cur_to.x, cur_to.y)
		if dc > 1 then
			local f = math.min(1, react * speed / dc)
			rx, ry = x + (cur_to.x - x) * f, y + (cur_to.y - y) * f
		end
	end
	-- the first moment (seconds from now) a walk to (px, py) and a stay there meets a saw; nil for none
	local function first_hit(px, py)
		local d = dist(rx, ry, px, py)
		local walk = math.max(0.001, d / speed)
		local tau = 0
		while tau <= H do
			local qx, qy
			if tau <= react then
				local f = react > 0 and tau / react or 1
				qx, qy = x + (rx - x) * f, y + (ry - y) * f
			elseif d >= 1 then
				local f = math.min(1, (tau - react) / walk)
				qx, qy = rx + (px - rx) * f, ry + (py - ry) * f
			else
				qx, qy = rx, ry
			end
			local at = t + tau
			for i = 1, n do
				local s = list[i]
				local sx, sy
				if s.ux then
					if at < s.impact then
						sx, sy = s.x, s.y
					else
						local f = (at - s.impact) * s.speed
						if f <= s.len then sx, sy = s.x + s.ux * f, s.y + s.uy * f end
					end
				elseif at >= s.impact - 0.05 and at <= s.ends then
					sx, sy = s.x, s.y
				end
				if sx then
					local ex, ey = qx - sx, qy - sy
					if ex * ex + ey * ey <= reach2 then return tau end
				end
			end
			tau = tau + dt
		end
		return nil
	end
	-- (a probe: only how one walk fares, see saw_walk_hit)
	if prev and prev.probe then return {probe_hit = first_hit(prev.x, prev.y)} end
	-- ("staying": going on as the hero goes now, then standing there)
	local stay_hit = first_hit(rx, ry)
	if not stay_hit then return {move = false} end
	-- what else lands at a point (not a saw) rules it out
	local function usable_pt(px, py)
		return GridNav.IsTraversable(Vector(px, py, z)) and soon_at(px, py, 1.2, nil, true) < 2
	end
	local best_x, best_y, best_hit, best_d
	local function consider(px, py, bonus)
		if not usable_pt(px, py) then return end
		local h = first_hit(px, py)
		local d = dist(x, y, px, py) - (bonus or 0)
		local better
		if not best_x then
			better = true
		elseif not h then
			better = best_hit ~= nil or d < best_d
		elseif best_hit then
			better = h > best_hit + 0.05 or (math.abs(h - best_hit) <= 0.05 and d < best_d)
		end
		if better then best_x, best_y, best_hit, best_d = px, py, h, d end
	end
	-- (the point walked to before first, a little ahead of the rest: no hopping between equals)
	if prev and prev.x and prev.y then consider(prev.x, prev.y, 120) end
	for _, r in ipairs(SAW_RINGS) do
		for k = 0, 15 do
			local a = k * math.pi / 8
			consider(x + math.cos(a) * r, y + math.sin(a) * r)
		end
		-- a clear point on this ring: farther rings only cost more walking
		if best_x and not best_hit then break end
	end
	if not best_x then return {move = false, stay_hit = stay_hit} end
	-- (nothing better than staying: stay)
	if best_hit and best_hit <= stay_hit then return {move = false, stay_hit = stay_hit} end
	return {move = true, x = best_x, y = best_y, hit = best_hit, stay_hit = stay_hit}
end

-- When a walk from (x, y) to (px, py) at `speed`, and a stay there, first meets a saw (seconds from now, within
-- the plan's horizon); nil for none or no saw near. For self-play's own walks (ext.walks_into_danger): an
-- attack or a step back that walks into a saw's column was only held back for what lands within 1.2 s.
local function saw_walk_hit(x, y, px, py, speed)
	local plan = saw_plan(x, y, 0, speed, {x = px, y = py, probe = true})
	return plan and plan.probe_hit or nil
end

---@return number|nil
shared.saw_walk_hit = function(x, y, px, py, speed)
	if not usable() then return nil end
	local ok, h = pcall(saw_walk_hit, x, y, px, py, speed)
	if ok then return h end
	fail(h)
	return nil
end

-- The saws' plan for the hero at (x, y) walking at `speed` (saw_plan): nil when no saw is near; {move = false}
-- when staying is as good as it gets; {move = true, x, y, hit, stay_hit} to walk there.
---@return table|nil
shared.saw_plan = function(x, y, z, speed, prev, cur_to)
	if not usable() then return nil end
	local ok, plan = pcall(saw_plan, x, y, z, speed, prev, cur_to)
	if ok then return plan end
	fail(plan)
	return nil
end
--#endregion

--#region Callbacks
function danger.OnUpdate()
	local want = not broken and in_mode() and (ui.draw:Get() or (ui.enable:Get() and selfplay_on()))
	if not want then
		if active then active, threats, particles = false, {}, {} end
		return
	end
	active = true
	local t = now()
	for i = #threats, 1, -1 do
		if threats[i].ends < t - 0.1 then table.remove(threats, i) end
	end
	local hero = Heroes.GetLocal()
	if hero and t >= next_scan and Entity.IsAlive(hero) then
		next_scan = t + 0.1
		scan(hero, t)
		watchers(hero, Entity.GetAbsOrigin(hero), t)
	end
	if t >= next_tidy then
		-- telegraphs whose end never came, and cast marks long past
		next_tidy = t + 5
		for index, p in pairs(particles) do
			if t - p.created > 20 then
				if p.saw then SAW.log(p) end
				particles[index] = nil
			end
		end
		for index, r in pairs(roll_prev) do
			if t - r.t > 5 then roll_prev[index] = nil end
		end
		for index, till in pairs(cast_until) do
			if t > till + 5 then cast_until[index] = nil end
		end
		dull = {}
	end
end

function danger.OnUnitAnimation(data)
	if not active or not data or not data.unit then return end
	local hero = Heroes.GetLocal()
	local unit = data.unit
	if not hero or unit == hero then return end
	-- an object handed to a callback isn't always what the doc says: the first touch is guarded
	local ok, is_npc = pcall(Entity.IsNPC, unit)
	if not (ok and is_npc) or NPC.IsHero(unit) or Entity.IsSameTeam(hero, unit) then return end
	local slots = threat_slots(unit, NPC.GetUnitName(unit))
	if #slots == 0 then return end
	local t = now()
	for _, i in ipairs(slots) do
		local ab = NPC.GetAbilityByIndex(unit, i)
		if ab and Ability.IsInAbilityPhase(ab) then
			-- the event's castpoint already carries the playback rate (docs/GOTCHAS.md, section 13)
			note_cast(unit, ab, data.castpoint or Ability.GetCastPoint(ab, true) or 0.3, t)
			return
		end
	end
end

-- Most delayed hits put a thinker on the target spot first; its duration is the time to impact.
function danger.OnModifierCreate(entity, modifier)
	if not active or not entity or not modifier then return end
	local ok, mod_name = pcall(Modifier.GetName, modifier)
	local def = ok and THINKERS[mod_name]
	local ability = Modifier.GetAbility(modifier)
	-- The Lifestealer automaton ("Зубастый зубач") inside somebody: Infest (a hero, 3 s) or Infest Ally (one of
	-- his, 4 s), then he bursts out for 450-750 within 450, with a 0.6 s stun (npc_abilities_custom.txt);
	-- the game shows a pink circle meanwhile. Two Infest Ally bursts were 830 of his damage in the seventeenth
	-- test (2026-12-09). The user: keep out of the circle, and with our hero the host, take him away from the
	-- allies. Whichever unit the modifier is on - the host, or the boss inside it, who goes where it goes -
	-- the circle is around it and follows it (scan); on our hero it is shared.infested_me_until instead.
	local inf_name = ability and Ability.GetName(ability) or ""
	if inf_name:find("life_stealer_automaton_infest", 1, true) then
		local t = now()
		local dur = Modifier.GetDuration(modifier) or -1
		if dur <= 0 then dur = inf_name:find("ally", 1, true) and 4 or 3 end
		local hero = Heroes.GetLocal()
		if not infest_logged[mod_name] then
			infest_logged[mod_name] = true
			Log.Write(string.format("[DarkCarnival] danger: infest %s on %s, %.1f s", tostring(mod_name),
				Entity.IsNPC(entity) and NPC.GetUnitName(entity) or "?", dur))
		end
		if hero and Entity.GetIndex(entity) == Entity.GetIndex(hero) then
			shared.infested_me_until = t + dur
			return
		end
		local at = Entity.GetAbsOrigin(entity)
		add({kind = "circle", name = "infest_burst", x = at.x, y = at.y, z = at.z, radius = 450, danger = 3,
			impact = t, ends = t + dur + 0.3, host = entity, on = Entity.GetIndex(entity), mod = mod_name})
		return
	end
	if not def and ok and ability and Entity.IsNPC(entity) and NPC.GetUnitName(entity) == "npc_dota_thinker" then
		local ab_name = Ability.GetName(ability) or ""
		def = THINKER_ABILITIES[ab_name]
		-- (an enemy thinker we don't know: its modifier and ability, once each, to add it here)
		if not def and not thinker_logged[mod_name] then
			thinker_logged[mod_name] = true
			local hero0 = Heroes.GetLocal()
			local caster0 = Modifier.GetCaster(modifier)
			if hero0 and caster0 and not Entity.IsSameTeam(hero0, caster0) then
				Log.Write("[DarkCarnival] danger: unknown thinker " .. tostring(mod_name) .. " from " .. ab_name)
			end
		end
	end
	if not def then return end
	local hero = Heroes.GetLocal()
	local caster = Modifier.GetCaster(modifier)
	if hero and caster and Entity.IsSameTeam(hero, caster) then return end
	local radius = def.radius
	if def.radius_by and ability then radius = def.radius_by[Ability.GetName(ability)] or radius end
	local t = now()
	local duration = Modifier.GetDuration(modifier) or -1
	local lands = duration > 0 and duration or def.impact or 1.0
	local at = Entity.GetAbsOrigin(entity)
	if mod_name == "modifier_dark_carnival_cogliacci_wheel_of_wonder_thinker" then SAW.center = {x = at.x, y = at.y} end
	add({kind = "circle", name = mod_name, x = at.x, y = at.y, z = at.z, radius = radius, danger = def.danger,
		impact = def.zone and t or t + lands,
		ends = def.zone and t + (duration > 0 and duration or 30) or t + lands + 0.15,
		on = Entity.GetIndex(entity), mod = mod_name})
end

function danger.OnModifierDestroy(entity, modifier)
	if not active or #threats == 0 or not entity or not modifier then return end
	local ok, mod_name = pcall(Modifier.GetName, modifier)
	if not ok then return end
	local ability = Modifier.GetAbility(modifier)
	local ab_name = ability and Ability.GetName(ability) or ""
	-- (the Lifestealer out of his host: the burst is now, its circle a moment longer)
	local infest = ab_name:find("life_stealer_automaton_infest", 1, true) ~= nil
	if not THINKERS[mod_name] and not infest then
		if not THINKER_ABILITIES[ab_name] then return end
	end
	local ok_on, on = pcall(Entity.GetIndex, entity)
	if not ok_on then return end
	local t = now()
	local hero = Heroes.GetLocal()
	if infest and hero and on == Entity.GetIndex(hero) then shared.infested_me_until = nil end
	for _, th in ipairs(threats) do
		if th.mod == mod_name and th.on == on then th.ends = math.min(th.ends, t + (infest and 0.3 or 0.1)) end
	end
end

-- Linear projectiles by who fires them, when the effect's name says nothing: radius as the mode's data has it
-- (the ranged clown's shot: attack_width_initial 80, npc_abilities_custom.txt).
local LINEAR_BY_SOURCE = {npc_dota_ranged_clown = 80}
local linear_logged, saw_logged = {}, 0

function danger.OnLinearProjectileCreate(data)
	if not active or not data then return end
	local name = data.fullName or data.name or ""
	local o, v = data.origin, data.velocity
	if not o or not v then return end
	local hero = Heroes.GetLocal()
	-- An enemy's shot counts whatever its effect is called: the mode's creeps fire hero effects too, and
	-- "/heroes/hero_" was taken for ours. The ranged clown ("Остротомёт") hit the hero three times in the
	-- fourteenth test (2026-12-09) with not one step out of its shot's lane, only of its wind-up.
	local enemy, source_name = false, nil
	if hero and data.source then
		local ok, ours = pcall(Entity.IsSameTeam, hero, data.source)
		if ok and ours then return end
		enemy = ok
		local ok_n, nm = pcall(NPC.GetUnitName, data.source)
		if ok_n then source_name = nm end
	end
	local ignored = linear_ignored(name, enemy)
	local key = name .. "|" .. tostring(source_name)
	if not linear_logged[key] and (linear_logged.n or 0) < 40 then
		linear_logged[key], linear_logged.n = true, (linear_logged.n or 0) + 1
		Log.Write(string.format("[DarkCarnival] danger: projectile %s from %s%s", name, tostring(source_name), ignored and " (ignored)" or ""))
	end
	if ignored then return end
	local speed = math.sqrt(v.x * v.x + v.y * v.y)
	if speed < 50 then return end
	local distance = (data.distance and data.distance > 0) and data.distance or 1500
	local t = now()
	-- The shot itself says where it goes: the line guessed from the cast (the caster's facing at its wind-up)
	-- is dropped once the same unit's projectile is out. Both were drawn and kept off - two lanes for one
	-- shot of the whoopie clown, the guessed one wrong (the user, seventeenth test, 2026-12-09).
	-- (a shot whose effect has no width listed keeps the width and danger of the cast lane it replaces: the
	-- frog shaman's hex, 220 wide by its cast, flew as 120 wide - eighteenth test)
	local cast_width, cast_danger
	local ok_si, src_idx = pcall(Entity.GetIndex, data.source)
	if ok_si and src_idx then
		for _, th in ipairs(threats) do
			if th.caster == src_idx and th.kind == "line" and th.speed and not th.handle and (not th.follow or th.aim_only)
				and t >= th.impact - 0.4 and t <= th.impact + 1.0 then
				th.ends = t
				cast_width = math.max(cast_width or 0, th.width or 0)
				cast_danger = math.max(cast_danger or 0, th.danger or 0)
			end
		end
	end
	local radius = LINEAR_WIDTH[name] or (source_name and LINEAR_BY_SOURCE[source_name])
		or (cast_width and cast_width > 0 and cast_width / 2) or 60
	local saw = name:find("cogliacci_wheel_projectile", 1, true) ~= nil
	add({kind = "line", name = name:match("([^/]+)%.vpcf") or name, danger = LINEAR_DANGER[name] or cast_danger or 2,
		x = o.x, y = o.y, z = o.z, x2 = o.x + v.x / speed * distance, y2 = o.y + v.y / speed * distance,
		width = 2 * radius, impact = t, ends = t + distance / speed, handle = data.handle, speed = speed,
		-- (the saws come many at once, 150 apart: with the usual 70 to spare around each there was no ground
		-- left between them, only a hull and a little)
		margin = saw and 35 or nil})
	-- while saws fly, self-play doesn't close in on the boss (see combat_step)
	if saw then shared.saws_until = math.max(shared.saws_until or 0, t + distance / speed) end
	-- which ways an Icicle Bomb's icicles go, against the way the bomb came (the first three sprays; ICY)
	local bomb = ICY.bomb
	if bomb and ICY.logged < 24 and name:find("lich_icicle", 1, true) and math.abs(t - bomb.at) < 1.0
		and dist(o.x, o.y, bomb.x, bomb.y) < 250 then
		ICY.logged = ICY.logged + 1
		Log.Write(string.format("[DarkCarnival] danger: icicle out of the bomb heading %.0f deg (the bomb came heading %.0f, %.0f from its middle)",
			math.deg(math.atan(v.y, v.x)), bomb.from, dist(o.x, o.y, bomb.x, bomb.y)))
	end
	-- the first saws of each fight, where they come from and go (to check the pattern against the game)
	if saw and saw_logged < 8 then
		saw_logged = saw_logged + 1
		local me = hero and Entity.GetAbsOrigin(hero)
		Log.Write(string.format("[DarkCarnival] danger: saw from %.0f,%.0f heading %.0f deg at %.0f, %.0f long; hero %s",
			o.x, o.y, math.deg(math.atan(v.y, v.x)), speed, distance, me and string.format("%.0f,%.0f", me.x, me.y) or "?"))
	end
end

function danger.OnLinearProjectileDestroy(data)
	if not data or not data.handle then return end
	for i = #threats, 1, -1 do
		if threats[i].handle == data.handle then table.remove(threats, i) end
	end
end

-- The whip's zone from its telegraph's points: a ring. Seen in the sixteenth test's log (2026-12-09), four
-- fights: CP0 = CP1 = CP2 = the ring's centre (on the ground near the hero), CP3 = (radius, 0, 0) with radius
-- 225-430, CP4 a colour; two effects per crack (an outer and an inner ring), living 0.2-1.5 s. There is no
-- line from the boss in it: the corridor drawn from him to the ring until then kept the hero off ground
-- that was safe. The ring is the largest radius seen, moved as points arrive.
function WHIP.update(p)
	local c = p.cps[0] or p.cps[1] or p.cps[2]
	if not c then return end
	local size
	for _, v in pairs(p.cps) do
		if math.abs(v.z) < 1 and math.abs(v.y) < 1 and v.x >= 50 and v.x <= 1200 then size = math.max(size or 0, v.x) end
	end
	local radius = math.max(150, math.min(550, size or WHIP.ring))
	if p.threat then
		p.threat.x, p.threat.y, p.threat.radius = c.x, c.y, radius
		return
	end
	local t = now()
	p.threat = {kind = "circle", name = "cogliacci_whip_aoe", danger = WHIP.danger, x = c.x, y = c.y, z = c.z,
		radius = radius, impact = t, ends = p.created + WHIP.life}
	add(p.threat)
	WHIP.works = true
end

-- the first few whip telegraphs, point by point, with how long each lived (to check the shape against the game)
function WHIP.log(p)
	if WHIP.logged >= 4 then return end
	WHIP.logged = WHIP.logged + 1
	local parts = {}
	for cp, v in pairs(p.cps) do parts[#parts + 1] = string.format("%d=%.0f,%.0f,%.0f", cp, v.x, v.y, v.z) end
	table.sort(parts)
	local ok, is_ent = pcall(Entity.IsEntity, p.owner)
	local o = (ok and is_ent) and Entity.GetAbsOrigin(p.owner) or nil
	local hero = Heroes.GetLocal()
	local me = hero and Entity.GetAbsOrigin(hero)
	Log.Write(string.format("[DarkCarnival] danger: whip fx lived %.2f s, points %s, boss %s, hero %s, zone %s",
		now() - p.created, table.concat(parts, " "), o and string.format("%.0f,%.0f", o.x, o.y) or "?",
		me and string.format("%.0f,%.0f", me.x, me.y) or "?", p.threat and "yes" or "no"))
end

-- A saw's lane from what its effect has said so far (see SAW above): a line from where it was last seen
-- (or where it was when its velocity came) along the velocity, its front leaving there then; a circle
-- while it has no way.
function SAW.refresh(p, t)
	local pos = p.pos
	if not pos then return end
	local vx, vy, from_t
	if p.vel then
		vx, vy, from_t = p.vel.x, p.vel.y, math.max(p.pos_t, p.vel_t)
	elseif p.drift then
		vx, vy, from_t = p.drift.x, p.drift.y, p.pos_t
	end
	local th = p.threat
	if not th then
		th = {kind = "circle", name = "cogliacci_wheel_projectile_linear", danger = SAW.danger, margin = 35,
			x = pos.x, y = pos.y, z = pos.z, radius = SAW.radius, impact = t, ends = t + 1.0}
		p.threat = th
		add(th)
	end
	local speed = vx and math.sqrt(vx * vx + vy * vy) or 0
	if speed >= 100 then
		local ux, uy = vx / speed, vy / speed
		th.kind, th.x, th.y, th.z = "line", pos.x, pos.y, pos.z
		th.x2, th.y2, th.width, th.speed = pos.x + ux * SAW.reach, pos.y + uy * SAW.reach, 2 * SAW.radius, speed
		th.impact, th.ends = from_t, from_t + SAW.reach / speed
	else
		th.kind, th.x, th.y, th.z, th.radius = "circle", pos.x, pos.y, pos.z, SAW.radius
		th.speed, th.impact, th.ends = nil, t, math.max(t + 1.0, (p.release or 0) + 0.2)
	end
	SAW.ghosts(p, t, speed >= 100)
	-- (self-play doesn't walk to the boss while saws are out: combat_step)
	shared.saws_until = math.max(shared.saws_until or 0, math.min(th.ends, t + 3))
end

-- The way the saws go, from the effect's CP4 while no saw has gone yet this match: it lay 13 degrees off the
-- saws' way in the eighteenth test, so a direction within 20 degrees of the map's axes is taken as the axis.
-- The way a saw that went off this match went is taken when it lies within 25 degrees of this one's CP4
-- (either way): the saws seen so far all went along one axis, but a saw from another wave or room must not
-- turn this one's lanes.
function SAW.axis_of(p)
	local c4 = p.cp4
	local cx, cy
	if c4 and p.pos then
		local dx, dy = c4.x - p.pos.x, c4.y - p.pos.y
		if dx * dx + dy * dy >= 100 * 100 then
			local a = math.atan(dy, dx)
			local snapped = math.floor(a / (math.pi / 2) + 0.5) * (math.pi / 2)
			if math.abs(a - snapped) <= math.rad(20) then a = snapped end
			cx, cy = math.cos(a), math.sin(a)
		end
	end
	local ax = SAW.axis
	if ax and (not cx or math.abs(ax.x * cx + ax.y * cy) >= math.cos(math.rad(25))) then return ax.x, ax.y end
	return cx, cy
end

-- A saw that hasn't gone yet: its lanes both ways from where it spins, from the moment it goes. In the
-- eighteenth test (2026-12-09) the saws of a wave stood in a row 150 apart (wheel_spacing) and each went off
-- on its own, one way or the other along the arena, its time told by CP1 at its making: (0, 0, X), off after
-- 250 / X s (0.6-2.4 s, all 88 logged). Seen only once off, a saw coming on 750 away gave 0.9 s; the column
-- the hero stepped into was the next to go. Both lanes are dropped as soon as the saw goes (its real one stays).
function SAW.ghosts(p, t, gone)
	local ghosts = p.ghosts
	if gone or not (p.release and p.pos) then
		if ghosts then
			for _, g in ipairs(ghosts) do g.ends = math.min(g.ends, t) end
			p.ghosts = nil
		end
		return
	end
	local ax, ay = SAW.axis_of(p)
	if not ax then return end
	local speed = SAW.speed or 740
	local pos = p.pos
	if not ghosts then
		ghosts = {}
		for i, sign in ipairs({1, -1}) do
			ghosts[i] = {kind = "line", name = "cogliacci_wheel_projectile_linear", danger = SAW.danger, margin = 35,
				width = 2 * SAW.radius, sign = sign}
			add(ghosts[i])
		end
		p.ghosts = ghosts
	end
	for _, g in ipairs(ghosts) do
		g.x, g.y, g.z = pos.x, pos.y, pos.z
		g.x2, g.y2 = pos.x + g.sign * ax * SAW.reach, pos.y + g.sign * ay * SAW.reach
		g.speed, g.impact, g.ends = speed, p.release, p.release + SAW.reach / speed
	end
end

function SAW.update(p, cp, at)
	local t = now()
	p.updates = p.updates + 1
	if #p.trace < 12 then
		p.trace[#p.trace + 1] = string.format("%.2f:%s=%.0f,%.0f,%.0f", t - p.created, tostring(cp), at.x, at.y, at.z)
	end
	if cp == 0 then
		-- how it moved since the last look 0.08 s or more ago (a jump from a first placeholder point is no move)
		local a = p.anchor
		if not a then
			p.anchor = {x = at.x, y = at.y, t = t}
		elseif t - a.t >= 0.08 then
			local dt = t - a.t
			local vx, vy = (at.x - a.x) / dt, (at.y - a.y) / dt
			local v = math.sqrt(vx * vx + vy * vy)
			if v >= 100 and v <= 3000 then p.drift = {x = vx, y = vy} elseif v < 20 then p.drift = nil end
			p.anchor = {x = at.x, y = at.y, t = t}
		end
		p.pos, p.pos_t = {x = at.x, y = at.y, z = at.z}, t
	elseif cp == 1 then
		local v = math.sqrt(at.x * at.x + at.y * at.y)
		if math.abs(at.z) <= 60 and v >= 150 and v <= 3000 then
			p.vel, p.vel_t = {x = at.x, y = at.y}, t
			-- the way and the pace of this match's saws, for the ones still spinning
			SAW.axis, SAW.speed = {x = at.x / v, y = at.y / v}, v
		elseif v < 1 and at.z >= 50 and at.z <= 2000 and not p.vel then
			-- (0, 0, X): it goes off 250 / X s after it was made (see SAW.ghosts)
			p.release = p.created + 250 / at.z
		end
	elseif cp == 4 then
		p.cp4 = {x = at.x, y = at.y}
	end
	SAW.refresh(p, t)
end

-- the first saws of a match, point by point, with the wheel's thinker, the boss and the hero (to check the
-- reading above against the game)
function SAW.log(p)
	if SAW.logged >= 8 then return end
	SAW.logged = SAW.logged + 1
	local hero = Heroes.GetLocal()
	local me = hero and Entity.GetAbsOrigin(hero)
	local ok_b, boss_at = pcall(Entity.GetAbsOrigin, SAW.boss)
	local c, th = SAW.center, p.threat
	local lane = "none"
	if th and th.kind == "line" then
		lane = string.format("line %.0f,%.0f heading %.0f deg at %.0f", th.x, th.y,
			math.deg(math.atan(th.y2 - th.y, th.x2 - th.x)), th.speed or 0)
	elseif th then
		lane = "circle"
	end
	Log.Write(string.format("[DarkCarnival] danger: saw fx lived %.2f s, %d updates: %s; lane %s; off predicted %s, seen %s; thinker %s, boss %s, hero %s",
		now() - p.created, p.updates, table.concat(p.trace, " "), lane,
		p.release and string.format("%.2f", p.release - p.created) or "?",
		p.vel_t and string.format("%.2f", p.vel_t - p.created) or "?",
		c and string.format("%.0f,%.0f", c.x, c.y) or "?",
		(ok_b and boss_at) and string.format("%.0f,%.0f", boss_at.x, boss_at.y) or "?",
		me and string.format("%.0f,%.0f", me.x, me.y) or "?"))
end

-- Ground telegraphs: CP0 is the centre, CP1.x the radius (CP1.y the angle of a cone), and the effect
-- ends when the hit lands. CP0 and CP1 arrive right after the create.
function danger.OnParticleCreate(data)
	if not active or not data or not data.fullName then return end
	local name = data.fullName
	if name == WHIP.fx then
		particles[data.index] = {name = name, whip = true, owner = data.entity, created = now(), cps = {}}
		return
	end
	if name == SAW.fx then
		particles[data.index] = {name = name, saw = true, created = now(), trace = {}, updates = 0}
		return
	end
	local def = TELEGRAPHS[name] or CONE_TELEGRAPHS[name]
	-- (the Puppet King's effects read differently; the spotlight code in self-play has them)
	if not def and name:find("particles/enemies/", 1, true) and not name:find("cogliacci", 1, true)
		and (name:find("_pre", 1, true) or name:find("target", 1, true) or name:find("warning", 1, true) or name:find("marker", 1, true)) then
		def = GENERIC_TELEGRAPH
	end
	if def then
		local cone = CONE_TELEGRAPHS[name] ~= nil
		particles[data.index] = {name = name, def = def, cone = cone, owner = data.entity, created = now(),
			trace = (cone and cone_logged < 4) and {} or nil}
	elseif LOG_FX[name] and fx_logged < 4 then
		particles[data.index] = {name = name, log_only = true, created = now()}
	end
end

function danger.OnParticleUpdate(data)
	local p = data and particles[data.index]
	local at = p and data.position
	if not at then return end
	if p.whip then
		p.cps[data.controlPoint or -1] = {x = at.x, y = at.y, z = at.z}
		WHIP.update(p)
		return
	end
	if p.saw then
		SAW.update(p, data.controlPoint, at)
		return
	end
	if p.log_only then
		if data.controlPoint == 0 then p.x, p.y = at.x, at.y elseif data.controlPoint == 1 then p.x2, p.y2 = at.x, at.y end
		if p.x and p.x2 and not p.logged and fx_logged < 4 then
			p.logged, fx_logged = true, fx_logged + 1
			local hero = Heroes.GetLocal()
			local me = hero and Entity.GetAbsOrigin(hero)
			local seen = cast_seen[LOG_FX[p.name]]
			Log.Write(string.format("[DarkCarnival] danger: %s CP0 %.0f,%.0f CP1 %.0f,%.0f length %.0f, hero %s, cast seen %s",
				p.name:match("([^/]+)%.vpcf") or p.name, p.x, p.y, p.x2, p.y2, dist(p.x, p.y, p.x2, p.y2),
				me and string.format("%.0f,%.0f", me.x, me.y) or "?",
				seen and string.format("%.2f s before", now() - seen) or "never"))
		end
		return
	end
	-- the cleave warning's points, for the log (CONE_LOG)
	if p.cone and p.trace and #p.trace < 8 then
		p.trace[#p.trace + 1] = string.format("%.2f:%s=%.0f,%.0f,%.0f", now() - p.created, tostring(data.controlPoint), at.x, at.y, at.z)
	end
	if data.controlPoint == 0 then
		-- (a point no longer than 2 is a direction, not a place: never seen, but it must not move the zone to
		-- the middle of the map)
		if math.abs(at.x) <= 2 and math.abs(at.y) <= 2 then
			if at.x * at.x + at.y * at.y > 0.25 then p.fx, p.fy = norm(at.x, at.y) end
			return
		end
		p.x, p.y, p.z = at.x, at.y, at.z
	elseif data.controlPoint == 1 then
		p.radius, p.angle = at.x, at.y
	elseif data.controlPoint == 2 and p.cone then
		-- the cleave warning's own time to the blow (its effect: progress = age / CP2.x)
		if at.x >= 0.1 and at.x <= 3 then
			p.life = at.x
			if p.threat then p.threat.impact, p.threat.ends = p.created + at.x, p.created + at.x + 0.15 end
		end
		return
	else
		return
	end
	-- (a later update moves the zone: the first CP0 isn't always where it lands - in the tenth test a
	-- circle was drawn beside the marker, where nothing came down)
	if p.threat then
		p.threat.x, p.threat.y, p.threat.z = p.x, p.y, p.z
		if p.radius and p.radius >= 40 and p.radius <= 1200 then p.threat.radius = p.radius end
		return
	end
	if p.x and p.radius and not p.threat then
		if p.radius < 40 or p.radius > 1200 then return end
		local life = p.life or p.def.life
		local th = {name = p.name:match("([^/]+)%.vpcf") or p.name, danger = p.def.danger, x = p.x, y = p.y, z = p.z,
			radius = p.radius, impact = p.created + life, ends = p.created + life + 0.15}
		local ok, owner_is_entity = pcall(Entity.IsEntity, p.owner)
		if p.cone and (p.fx or (ok and owner_is_entity)) then
			th.kind = "cone"
			if p.fx then
				th.dx, th.dy = p.fx, p.fy
			else
				-- toward the hero the striker is turned to (it may still be turning to its mark)
				th.dx, th.dy = facing(p.owner)
				local at = aimed_at(Vector(p.x, p.y, p.z or 0), th.dx, th.dy, p.radius + 100)
				if at then th.dx, th.dy = norm(at.x - p.x, at.y - p.y) end
			end
			th.angle = math.rad(p.angle > 0 and p.angle or 90) / 2
		else
			th.kind = "circle"
			if p.def.zone then th.impact = now() end
		end
		p.threat = th
		add(th)
	end
end

danger.OnParticleUpdateFallback = danger.OnParticleUpdate

-- (the whip's telegraph may have points on the boss himself, and a saw may ride a unit: those come through here)
function danger.OnParticleUpdateEntity(data)
	local p = data and particles[data.index]
	if p and (p.whip or p.saw) then danger.OnParticleUpdate(data) end
end

function danger.OnParticleDestroy(data)
	local p = data and particles[data.index]
	if not p then return end
	if p.saw then
		-- the saw is gone, and its lane with it
		SAW.log(p)
		if p.threat then p.threat.ends = math.min(p.threat.ends, now()) end
		SAW.ghosts(p, now(), true)
		particles[data.index] = nil
		return
	end
	if p.whip then
		-- (a little after it is gone: whether it goes as the crack lands or just before is not known)
		WHIP.log(p)
		if p.threat then p.threat.ends = math.min(p.threat.ends, now() + 0.25) end
		particles[data.index] = nil
		return
	end
	if p.trace and cone_logged < 4 then
		cone_logged = cone_logged + 1
		local ok, is_ent = pcall(Entity.IsEntity, p.owner)
		local who, face = "?", "?"
		if ok and is_ent then
			who = Entity.IsNPC(p.owner) and NPC.GetUnitName(p.owner) or Entity.GetClassName(p.owner)
			local fx, fy = facing(p.owner)
			face = string.format("%.0f deg", math.deg(math.atan(fy, fx)))
		end
		local hero = Heroes.GetLocal()
		local me = hero and Entity.GetAbsOrigin(hero)
		local th = p.threat
		Log.Write(string.format("[DarkCarnival] danger: cleave warning lived %.2f s, points %s; by %s facing %s; cone %s; hero %s",
			now() - p.created, table.concat(p.trace, " "), who, face,
			(th and th.kind == "cone") and string.format("%.0f deg, %.0f wide, radius %.0f", math.deg(math.atan(th.dy, th.dx)),
				math.deg(th.angle * 2), th.radius) or (th and th.kind or "none"),
			me and string.format("%.0f,%.0f", me.x, me.y) or "?"))
	end
	-- the telegraph is gone: it has landed, so the zone is over a moment later
	if p.threat then p.threat.ends = math.min(p.threat.ends, now() + 0.1) end
	particles[data.index] = nil
end

function danger.OnGameEnd()
	active, threats, particles, cast_until, dull = false, {}, {}, {}, {}
	cast_seen, roll_prev = {}, {}
	next_scan, next_tidy = 0, 0
	WHIP.works, WHIP.logged, saw_logged = false, 0, 0
	SAW.logged, SAW.center, SAW.boss, SAW.axis, SAW.speed = 0, nil, nil, nil, nil
	cone_logged = 0
end
--#endregion

--#region Drawing
local function ring(x, y, z, radius, color, from_angle, to_angle)
	local points = {}
	from_angle, to_angle = from_angle or 0, to_angle or math.pi * 2
	for i = 0, 32 do
		local a = from_angle + (to_angle - from_angle) * i / 32
		local s, visible = Render.WorldToScreen(Vector(x + math.cos(a) * radius, y + math.sin(a) * radius, z))
		if visible and s then
			points[#points + 1] = s
		else
			if #points > 1 then Render.PolyLine(points, color, 2) end
			points = {}
		end
	end
	if #points > 1 then Render.PolyLine(points, color, 2) end
end

local function segment(ax, ay, bx, by, z, color)
	local sa, va = Render.WorldToScreen(Vector(ax, ay, z))
	local sb, vb = Render.WorldToScreen(Vector(bx, by, z))
	if va and vb and sa and sb then Render.Line(sa, sb, color, 2) end
end

function danger.OnDraw()
	if not active or #threats == 0 or not ui.draw:Get() then return end
	local t = now()
	for _, th in ipairs(threats) do
		if th.ends >= t then
			-- fades in as the hit gets closer; red for a disable or a big hit, amber for the rest
			local left = th.impact - t
			local alpha = left > 0 and math.floor(120 + 110 * (1 - math.min(1, left / 1.5))) or 230
			local color = th.danger >= 3 and Color(255, 84, 84, alpha) or Color(255, 176, 64, alpha)
			local z = th.z or 128
			if th.kind == "circle" or th.kind == "keepaway" then
				ring(th.x, th.y, z, th.radius, color)
			elseif th.kind == "cone" then
				local a = math.atan(th.dy, th.dx)
				ring(th.x, th.y, z, th.radius, color, a - th.angle, a + th.angle)
				segment(th.x, th.y, th.x + math.cos(a - th.angle) * th.radius, th.y + math.sin(a - th.angle) * th.radius, z, color)
				segment(th.x, th.y, th.x + math.cos(a + th.angle) * th.radius, th.y + math.sin(a + th.angle) * th.radius, z, color)
			elseif th.kind == "line" then
				local dx, dy = norm(th.x2 - th.x, th.y2 - th.y)
				local w = th.width / 2
				segment(th.x - dy * w, th.y + dx * w, th.x2 - dy * w, th.y2 + dx * w, z, color)
				segment(th.x + dy * w, th.y - dx * w, th.x2 + dy * w, th.y2 - dx * w, z, color)
				segment(th.x - dy * w, th.y + dx * w, th.x + dy * w, th.y - dx * w, z, color)
				segment(th.x2 - dy * w, th.y2 + dx * w, th.x2 + dy * w, th.y2 - dx * w, z, color)
			end
		end
	end
end
--#endregion

return danger
end
