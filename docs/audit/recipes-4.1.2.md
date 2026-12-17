# Проверка рецептов и закупки 4.1.2

Сверка от 18 декабря 2026 года по установленным файлам игры. Базовые определения взяты из `scripts/npc/items.txt` в `pak01_dir.vpk`, дополнения из `dark_carnival/scripts/npc/npc_items_custom.txt`. В таблице приведены внутренние имена без префикса `item_`.

## Что проверено

- Сопоставлены 183 результата, включая 52 из события, с 434 записями каталога скрипта. Для 175 результатов проверены наборы компонентов с учётом количества, платного свитка и его внутреннего имени. Все компоненты этих рецептов есть в каталоге. Базовые цены свитков сверены с игрой. В лавке применяется цена текущего предложения.
- Для Trident вся пара считается одной вещью. Для Vambrace нужны две одинаковые вещи. Для Power Treads и Apex достаточно одного из трёх вариантов атрибута. Для девяти рецептов важна кратность одинаковых деталей.
- Для 11 предметов без опубликованной цены готовой вещи отключено автоматическое создание предложения из инвентаря. Покупка возможна при наличии реальной карточки и допуска планировщика. Восемь результатов без пригодного для лавки рецепта или цены оставлены за пределами каталога. Объединение вардов выполняет игра.
- Все 117 веток для 31 героя проверены в шести режимах. В двух режимах меты проверен запрет посторонних предметов и частичных покупок, включая крафт. Остальные режимы сохраняют свои приоритеты. Приоритеты пользователя, ручные закрепы, покупки ради достижений, жизни, шард и инструменты обрабатываются отдельно.
- Проверки выполнялись на локальных данных и в симуляции Lua. Они не подтверждают фактическую выдачу предмета сервером.

## Сверка каталога

| Результат | Компоненты по вариантам, включая платный рецепт | Статус |
|---|---|---|
| abyssal_blade | basher + dragon_lance + recipe_abyssal_blade | сверено |
| aeon_disk | energy_booster + recipe_aeon_disk + vitality_booster | сверено |
| aether_lens | energy_booster + recipe_aether_lens + void_stone | сверено |
| ancient_janggo | belt_of_strength + headdress + recipe_ancient_janggo + wind_lace | сверено |
| angels_demise | phylactery + soul_booster | сверено |
| arcane_blink | blink + mystic_staff + recipe_arcane_blink | сверено |
| arcane_boots | boots + recipe_arcane_boots + ring_of_basilius + wizard_hat | сверено |
| armlet | blades_of_attack + gloves + helm_of_iron_will + recipe_armlet | сверено |
| assault | buckler + hyperstone + platemail + recipe_assault | сверено |
| basher | belt_of_strength + mithril_hammer + recipe_basher | сверено |
| berserkers_sabatons | armlet + phase_boots + recipe_berserkers_sabatons | сверено |
| bfury | 2 × broadsword + pers + quelling_blade + recipe_bfury | сверено |
| black_king_bar | mithril_hammer + ogre_axe + recipe_black_king_bar | сверено |
| blade_mail | broadsword + recipe_blade_mail + splintmail | сверено |
| bloodslinger | blood_grenade + 2 × mantle + recipe_bloodslinger + sobi_mask | сверено |
| bloodstone | soul_booster + veil_of_discord | сверено |
| bloodthorn | oblivion_staff + orchid + recipe_bloodthorn | сверено |
| boots_of_bearing | ancient_janggo + ring_of_tarrasque + tranquil_boots | сверено |
| bracer | circlet + gauntlets + recipe_bracer | сверено |
| broom_handle | quelling_blade + recipe_broom_handle + ring_of_protection | сверено |
| butterfly | eagle + quarterstaff + talisman_of_evasion | сверено |
| caduceus | force_staff + phylactery + recipe_caduceus | сверено |
| consecrated_wraps | crown + recipe_consecrated_wraps + shawl + vitality_booster | сверено |
| crellas_crozier | ghost + recipe_crellas_crozier + soul_booster | сверено |
| crimson_guard | buckler + helm_of_iron_will + recipe_crimson_guard + vanguard | сверено |
| cyclone | recipe_cyclone + staff_of_wizardry + void_stone + wind_lace | сверено |
| dagon | crown + point_booster + recipe_dagon + wizard_hat | сверено |
| dagon_2 | dagon + recipe_dagon | сверено |
| dagon_3 | dagon_2 + recipe_dagon | сверено |
| dagon_4 | dagon_3 + recipe_dagon | сверено |
| dagon_5 | dagon_4 + recipe_dagon | сверено |
| dc_apex | dc_vambrace + reaver + recipe_dc_apex<br>dc_vambrace + mystic_staff + recipe_dc_apex<br>dc_vambrace + eagle + recipe_dc_apex | сверено |
| dc_arcanists_armor | buckler + consecrated_wraps + pipe + recipe_dc_arcanists_armor | сверено |
| dc_ballista | dc_enchanted_quiver + dragon_lance + recipe_dc_ballista | сверено |
| dc_bandits_arbalest | blitz_knuckles + maelstrom + recipe_dc_bandits_arbalest | только карточка |
| dc_boots_of_bearing | ancient_janggo + dc_tranquil_boots + ring_of_tarrasque | сверено |
| dc_bronze_legion_gauntlets | armlet + bracer + recipe_dc_bronze_legion_gauntlets | только карточка |
| dc_cluster_bomb | aether_lens + chasm_stone + recipe_dc_cluster_bomb | только карточка |
| dc_conjurers_catalyst | chasm_stone + kaya + recipe_dc_conjurers_catalyst | сверено |
| dc_crusaders_sabatons | phase_boots + recipe_dc_crusaders_sabatons + vanguard | только карточка |
| dc_demolitionists_boots | arcane_boots + octarine_core + recipe_dc_demolitionists_boots | только карточка |
| dc_devils_will | dagon_5 + recipe_dc_devils_will | сверено |
| dc_divine_regalia | diadem + recipe_dc_divine_regalia + relic | сверено |
| dc_elven_tunic | hyperstone + pelt_of_the_old_wolf + recipe_dc_elven_tunic + talisman_of_evasion | сверено |
| dc_enchanted_quiver | broadsword + recipe_dc_enchanted_quiver + staff_of_wizardry | сверено |
| dc_explosive_spring | kaya + recipe_dc_explosive_spring + voodoo_mask | только карточка |
| dc_fairy_trinket | fluffy_hat + mantle + recipe_dc_fairy_trinket | сверено |
| dc_force_boots | aether_lens + boots + force_staff | сверено |
| dc_giants_ring | ogre_axe + reaver + recipe_dc_giants_ring + ring_of_health | сверено |
| dc_grove_bow | blitz_knuckles + boots_of_elves + recipe_dc_grove_bow + sobi_mask | сверено |
| dc_havoc_hammer | chasm_stone + mithril_hammer + reaver | сверено |
| dc_imp_claw | blades_of_attack + claymore + recipe_dc_imp_claw | сверено |
| dc_ironwood_tree | chasm_stone + kaya + recipe_dc_ironwood_tree | только карточка |
| dc_keen_optic | mantle + recipe_dc_keen_optic + sobi_mask | сверено |
| dc_khanda | lesser_crit + phylactery | сверено |
| dc_minotaur_horn | sange + vanguard + wind_lace | сверено |
| dc_mistwoods_striders | ancient_janggo + arcane_boots + recipe_dc_mistwoods_striders | только карточка |
| dc_ofrenda | bloodstone + chasm_stone + dc_revenants_tome + recipe_dc_ofrenda | сверено |
| dc_paladin_sword | recipe_dc_paladin_sword + sange + vampire_fangs | сверено |
| dc_penta_edged_sword | broadsword + broom_handle + recipe_dc_penta_edged_sword + relic | сверено |
| dc_princes_knife | falcon_blade + mage_slayer + recipe_dc_princes_knife | сверено |
| dc_pyrebrand | radiance + recipe_dc_pyrebrand | только карточка |
| dc_quickening_charm | pers + recipe_dc_quickening_charm | сверено |
| dc_spell_prism | dc_quickening_charm + recipe_dc_spell_prism + ultimate_orb | сверено |
| dc_stygian_desolator | demon_edge + desolator | сверено |
| dc_telescope | aether_lens + dc_keen_optic + ultimate_orb | сверено |
| dc_tesla_coil | null_talisman + recipe_dc_tesla_coil + rod_of_atos | только карточка |
| dc_timeless_relic | dc_fairy_trinket + mystic_staff + recipe_dc_timeless_relic | сверено |
| dc_tomokan_ballista | falcon_blade + recipe_dc_tomokan_ballista + specialists_array | только карточка |
| dc_tranquil_boots | boots + ring_of_regen + wind_lace | сверено |
| dc_trickster_cloak | glimmer_cape + recipe_dc_trickster_cloak + solar_crest | сверено |
| dc_trident | kaya + recipe_dc_trident + sange + yasha<br>kaya_and_sange + recipe_dc_trident + yasha<br>kaya + recipe_dc_trident + sange_and_yasha<br>recipe_dc_trident + sange + yasha_and_kaya | сверено |
| dc_vambrace | 2 × bracer + recipe_dc_vambrace<br>2 × null_talisman + recipe_dc_vambrace<br>recipe_dc_vambrace + 2 × wraith_band | сверено |
| dc_vermillion_robe | crimson_guard + radiance + recipe_dc_vermillion_robe | сверено |
| dc_vindicators_axe | demon_edge + mask_of_madness + recipe_dc_vindicators_axe + yasha | сверено |
| desolator | blight_stone + 2 × mithril_hammer | сверено |
| devastator | mystic_staff + recipe_devastator + witch_blade | сверено |
| diffusal_blade | blade_of_alacrity + recipe_diffusal_blade + robe | сверено |
| disperser | diffusal_blade + eagle + recipe_disperser | сверено |
| dragon_lance | belt_of_strength + blade_of_alacrity + recipe_dragon_lance | сверено |
| echo_sabre | broadsword + ogre_axe + void_stone | сверено |
| essence_distiller | chainmail + recipe_essence_distiller + urn_of_shadows + wizard_hat | сверено |
| eternal_shroud | cloak + ogre_axe + recipe_eternal_shroud + vitality_booster | сверено |
| ethereal_blade | ghost + recipe_ethereal_blade + ultimate_orb | сверено |
| falcon_blade | blades_of_attack + fluffy_hat + recipe_falcon_blade + sobi_mask | сверено |
| fallen_sky | — | вне закупки |
| force_staff | fluffy_hat + recipe_force_staff + staff_of_wizardry | сверено |
| glimmer_cape | recipe_glimmer_cape + shadow_amulet + shawl | сверено |
| great_famango | 3 × famango | вне закупки |
| greater_crit | demon_edge + lesser_crit + recipe_greater_crit | сверено |
| greater_famango | 2 × great_famango | вне закупки |
| guardian_greaves | arcane_boots + mekansm + recipe_guardian_greaves | сверено |
| gungir | chasm_stone + point_booster + recipe_gungir + rod_of_atos | сверено |
| hand_of_midas | gloves + recipe_hand_of_midas | сверено |
| harpoon | dragon_lance + echo_sabre | сверено |
| heart | reaver + recipe_heart + ring_of_tarrasque | сверено |
| heavens_halberd | helm_of_iron_will + ogre_axe + recipe_heavens_halberd | сверено |
| helm_of_the_dominator | crown + helm_of_iron_will + recipe_helm_of_the_dominator | сверено |
| helm_of_the_overlord | helm_of_the_dominator + recipe_helm_of_the_overlord + ultimate_orb | сверено |
| holy_locket | crown + magic_wand + recipe_holy_locket | сверено |
| hood_of_defiance | — | вне закупки |
| hurricane_pike | dragon_lance + force_staff + recipe_hurricane_pike | сверено |
| hydras_breath | dragon_lance + orb_of_venom + recipe_hydras_breath + specialists_array | сверено |
| invis_sword | blitz_knuckles + claymore + shadow_amulet | сверено |
| iron_talon | quelling_blade + recipe_iron_talon + ring_of_protection | вне закупки |
| kaya | recipe_kaya + robe + staff_of_wizardry | сверено |
| kaya_and_sange | kaya + sange | сверено |
| lesser_crit | blades_of_attack + claymore + recipe_lesser_crit | сверено |
| lotus_orb | energy_booster + pers + platemail + recipe_lotus_orb | сверено |
| maelstrom | gloves + mithril_hammer + recipe_maelstrom | сверено |
| mage_slayer | blades_of_attack + cloak + orb_of_venom + pers | сверено |
| magic_wand | 2 × branches + magic_stick + recipe_magic_wand | сверено |
| manta | diadem + recipe_manta + yasha | сверено |
| mask_of_madness | lifesteal + quarterstaff | сверено |
| medallion_of_courage | blight_stone + chainmail + sobi_mask | вне закупки |
| mekansm | chainmail + headdress + recipe_mekansm | сверено |
| meteor_hammer | crown + kaya + recipe_meteor_hammer | сверено |
| mjollnir | hyperstone + maelstrom + recipe_mjollnir | сверено |
| monkey_king_bar | blitz_knuckles + demon_edge + quarterstaff + recipe_monkey_king_bar | сверено |
| moon_shard | 2 × hyperstone | сверено |
| necronomicon | belt_of_strength + recipe_necronomicon + staff_of_wizardry | сверено |
| necronomicon_2 | necronomicon + recipe_necronomicon | сверено |
| necronomicon_3 | necronomicon_2 + recipe_necronomicon | сверено |
| necronomicon_4 | necronomicon_3 + recipe_necronomicon_4 | сверено |
| null_talisman | circlet + mantle + recipe_null_talisman | сверено |
| nullifier | relic + splintmail | сверено |
| oblivion_staff | blitz_knuckles + robe + sobi_mask | сверено |
| octarine_core | recipe_octarine_core + soul_booster + tiara_of_selemene | сверено |
| orb_of_corrosion | blight_stone + orb_of_frost + 2 × slippers | сверено |
| orchid | claymore + oblivion_staff + recipe_orchid | сверено |
| overwhelming_blink | blink + reaver + recipe_overwhelming_blink | сверено |
| pavise | fluffy_hat + recipe_pavise + ring_of_protection + wizard_hat | сверено |
| pelt_of_the_old_wolf | ring_of_protection + talisman_of_evasion + wind_lace | сверено |
| pers | ring_of_health + void_stone | сверено |
| phase_boots | blades_of_attack + boots + chainmail | сверено |
| phylactery | diadem + pers + recipe_phylactery | сверено |
| pipe | cloak + recipe_pipe + ring_of_tarrasque + shawl | сверено |
| poor_mans_shield | — | вне закупки |
| power_treads | belt_of_strength + boots + gloves<br>boots + gloves + robe<br>boots + boots_of_elves + gloves | сверено |
| radiance | relic + talisman_of_evasion | сверено |
| rapier | demon_edge + relic | сверено |
| refresher | recipe_refresher + ring_of_tarrasque + tiara_of_selemene | сверено |
| ring_of_aquila | — | вне закупки |
| ristuls_devotion | splintmail + vladmir + voodoo_mask | сверено |
| rod_of_atos | recipe_rod_of_atos + staff_of_wizardry + vitality_booster | сверено |
| sange | belt_of_strength + ogre_axe + recipe_sange | сверено |
| sange_and_yasha | sange + yasha | сверено |
| satanic | claymore + lifesteal + reaver | сверено |
| sheepstick | mystic_staff + recipe_sheepstick + tiara_of_selemene | сверено |
| shivas_guard | chasm_stone + platemail + recipe_shivas_guard + splintmail | сверено |
| silver_edge | demon_edge + invis_sword + recipe_silver_edge | сверено |
| skadi | orb_of_frost + 2 × ultimate_orb | сверено |
| skypiercer | heavens_halberd + recipe_skypiercer + sange + talisman_of_evasion | сверено |
| slippers_of_the_abyss | mask_of_madness + phase_boots + recipe_slippers_of_the_abyss + talisman_of_evasion | сверено |
| solar_crest | chainmail + pavise + recipe_solar_crest + wind_lace | сверено |
| soul_booster | energy_booster + point_booster + vitality_booster | сверено |
| soul_ring | 2 × gauntlets + recipe_soul_ring + ring_of_protection | сверено |
| specialists_array | blade_of_alacrity + broadsword + recipe_specialists_array | сверено |
| sphere | pers + recipe_sphere + ultimate_orb | сверено |
| spirit_vessel | diadem + recipe_spirit_vessel + urn_of_shadows | сверено |
| starforge | meteor_hammer + recipe_starforge + ultimate_orb | сверено |
| swift_blink | blink + eagle + recipe_swift_blink | сверено |
| tranquil_boots | boots + ring_of_regen + wind_lace | сверено |
| travel_boots | boots + recipe_travel_boots | сверено |
| travel_boots_2 | recipe_travel_boots + travel_boots | сверено |
| treads_of_ermacor | dc_vambrace + power_treads + recipe_treads_of_ermacor | сверено |
| trident | kaya + recipe_trident + sange + yasha<br>kaya_and_sange + recipe_trident + yasha<br>kaya + recipe_trident + sange_and_yasha<br>recipe_trident + sange + yasha_and_kaya | в событии используется dc_trident |
| ultimate_scepter | blade_of_alacrity + ogre_axe + point_booster + staff_of_wizardry | сверено |
| ultimate_scepter_2 | recipe_ultimate_scepter_2 + ultimate_scepter | сверено |
| urn_of_shadows | circlet + recipe_urn_of_shadows + ring_of_protection + sobi_mask | сверено |
| vampire_fangs | lifesteal + recipe_vampire_fangs + voodoo_mask | сверено |
| vanguard | ring_of_health + vitality_booster | сверено |
| veil_of_discord | fluffy_hat + recipe_veil_of_discord + robe + voodoo_mask | сверено |
| vladmir | blades_of_attack + buckler + lifesteal + ring_of_basilius | сверено |
| wand_of_the_brine | kaya + mystic_staff + recipe_wand_of_the_brine | сверено |
| ward_dispenser | ward_observer + ward_sentry<br>ward_dispenser + ward_sentry<br>ward_dispenser + ward_observer<br>2 × ward_dispenser | объединяет игра |
| watchers_gaze | desolator + helm_of_iron_will + recipe_watchers_gaze | сверено |
| wind_waker | cyclone + mystic_staff + recipe_wind_waker | сверено |
| witch_blade | chainmail + oblivion_staff + recipe_witch_blade | сверено |
| wraith_band | circlet + recipe_wraith_band + slippers | сверено |
| wraith_pact | point_booster + recipe_wraith_pact + vladmir | сверено |
| yasha | blade_of_alacrity + boots_of_elves + recipe_yasha | сверено |
| yasha_and_kaya | kaya + yasha | сверено |
