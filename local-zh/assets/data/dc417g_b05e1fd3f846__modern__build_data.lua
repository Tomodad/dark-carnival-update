local function zh_catalog()
-- miluantujian.com (2026-12-17, 7038). Pure Lua. No file or game API needed.
local M = {titles={}, items={}, souvenirs={}, groups={}}
local function clean(value)
    if type(value) ~= 'string' then return '' end
    local s=value:gsub('<[^<>]*>',''):gsub('&nbsp;',' '):gsub('\194\160',' '):gsub('　',' '):gsub('\226\128\139','')
    return (s:gsub('^%s+',''):gsub('%s+$',''))
end
M.clean=clean
local function add(name,id,key)
    M.titles[name]=id
    M.items[name]=id
    if key then M.souvenirs[name]=key end
end
local function group(name,kind,owner,id,number,labels)
    local t=M.groups[name] or {}
    M.groups[name]=t
    if kind=='generic' then M.titles[name]=id end
    t[#t+1]={name=name,kind=kind,owner=owner,id=id,number=number,labels=labels}
end
add("能手之爪","item_dark_carnival_relic_adepts_talon","adepts_talon")
add("统帅的弯刀","item_dark_carnival_relic_admirals_cutlass","admirals_cutlass")
add("以太回响","item_dark_carnival_relic_aether_echoes","aether_echoes")
add("阿格隆的幸运胫骨","item_dark_carnival_relic_aggrons_lucky_tibia","aggrons_lucky_tibia")
add("天裔之杖","item_dark_carnival_relic_arcane_bolt","arcane_bolt")
add("北极外套","item_dark_carnival_relic_arctic_coat","arctic_coat")
add("调谐核心","item_dark_carnival_relic_attunement_core","attunement_core")
add("自动火炮","item_dark_carnival_relic_autocannon","autocannon")
add("飞行员电台","item_dark_carnival_relic_aviators_radio","aviators_radio")
add("强盗之网","item_dark_carnival_relic_bandits_net","bandits_net")
add("带刺护板","item_dark_carnival_relic_barbed_plate","barbed_plate")
add("熊童军肩带","item_dark_carnival_relic_bear_scouts_sash","bear_scouts_sash")
add("巨兽之筋","item_dark_carnival_relic_behemoths_sinew","behemoths_sinew")
add("虚无之矛","item_dark_carnival_relic_berserkers_blood","berserkers_blood")
add("狂战士器具","item_dark_carnival_relic_berserkers_kit","berserkers_kit")
add("尤涅若的太刀","item_dark_carnival_relic_blade_dance","blade_dance")
add("带刃箭羽","item_dark_carnival_relic_bladed_fletchettes","bladed_fletchettes")
add("爆火幽魂","item_dark_carnival_relic_blastfire_wraith","blastfire_wraith")
add("胆囊肿胀","item_dark_carnival_relic_bloated_bilesac","bloated_bilesac")
add("血腥浓汤","item_dark_carnival_relic_bloody_stew","bloody_stew")
add("爆炸性军械","item_dark_carnival_relic_bombastic_ordnance","bombastic_ordnance")
add("骷髅魔典","item_dark_carnival_relic_bone_guard","bone_guard")
add("猎枪","item_dark_carnival_relic_boomstick","boomstick")
add("无底食道","item_dark_carnival_relic_bottomless_gullet","bottomless_gullet")
add("最亮核心","item_dark_carnival_relic_brightest_core","brightest_core")
add("瑞格沃的背甲","item_dark_carnival_relic_bristleback","bristleback")
add("古铜军团徽章","item_dark_carnival_relic_bronze_legion_emblem","bronze_legion_emblem")
add("船长舵轮","item_dark_carnival_relic_captains_wheel","captains_wheel")
add("王之钳","item_dark_carnival_relic_caustic_finale","caustic_finale")
add("天界鞍座","item_dark_carnival_relic_celestial_saddle","celestial_saddle")
add("混沌献身","item_dark_carnival_relic_chaotic_sacrifice","chaotic_sacrifice")
add("极寒手杖","item_dark_carnival_relic_chilling_cane","chilling_cane")
add("铁帆弯刀","item_dark_carnival_relic_claddish_cutlass","claddish_cutlass")
add("超维视界披风","item_dark_carnival_relic_clasureme_cloak","clasureme_cloak")
add("集束电荷","item_dark_carnival_relic_cluster_charge","cluster_charge")
add("大角斗场","item_dark_carnival_relic_colosseum","colosseum")
add("指挥官战号","item_dark_carnival_relic_commanders_warhorn","commanders_warhorn")
add("针叶铁蒺藜","item_dark_carnival_relic_conifer_caltrops","conifer_caltrops")
add("斧王","item_dark_carnival_relic_counter_helix","counter_helix")
add("大魔导师法杖","item_dark_carnival_relic_curiosity","curiosity")
add("诅咒口哨","item_dark_carnival_relic_curse_whistle","curse_whistle")
add("达玛瑞克斯的腰带","item_dark_carnival_relic_damathryx_belt","damathryx_belt")
add("龙翼","item_dark_carnival_relic_dancing_dragon","dancing_dragon")
add("艾兹尤格镰刀","item_dark_carnival_relic_dark_rift_scythe","dark_rift_scythe")
add("神枪手燧发枪","item_dark_carnival_relic_deadeye_flintlocks","deadeye_flintlocks")
add("巫毒法杖","item_dark_carnival_relic_death_ward","death_ward")
add("基恩信标","item_dark_carnival_relic_deploy_turrets","deploy_turrets")
add("德尊护符","item_dark_carnival_relic_dezun_charm","dezun_charm")
add("跨维度之刃","item_dark_carnival_relic_dimensional_blade","dimensional_blade")
add("脏脏利爪","item_dark_carnival_relic_dirty_claws","dirty_claws")
add("双倍泡泡","item_dark_carnival_relic_double_bubble","double_bubble")
add("龙炎炮弹","item_dark_carnival_relic_dragon_shells","dragon_shells")
add("弹鼓","item_dark_carnival_relic_drum_magazine","drum_magazine")
add("斯莱瑞克之心","item_dark_carnival_relic_eldwurms_heart","eldwurms_heart")
add("盖斯特的聚焦透镜","item_dark_carnival_relic_emberfall_gauntlets","emberfall_gauntlets")
add("鲸吞宝珠","item_dark_carnival_relic_engorgers_orb","engorgers_orb")
add("刽子手的磨刀石","item_dark_carnival_relic_executioners_whetstone","executioners_whetstone")
add("虚妄先知的手稿","item_dark_carnival_relic_false_prophets_manuscripts","false_prophets_manuscripts")
add("秘湮地狱锁链","item_dark_carnival_relic_fatal_bonds","fatal_bonds")
add("命运纺织者的丝线","item_dark_carnival_relic_fatespinners_threads","fatespinners_threads")
add("丰饶外衣","item_dark_carnival_relic_fertile_wraps","fertile_wraps")
add("炘之烈焰","item_dark_carnival_relic_fire_remnant","fire_remnant")
add("高射炮弹","item_dark_carnival_relic_flak_bombs","flak_bombs")
add("乱流电容器","item_dark_carnival_relic_flux_repulsor","flux_repulsor")
add("狂乱哨声","item_dark_carnival_relic_frenzied_whistle","frenzied_whistle")
add("蛙仔脚蹼","item_dark_carnival_relic_frogling_flippers","frogling_flippers")
add("青蛙铃铛","item_dark_carnival_relic_froglings","froglings")
add("霜燃颅骨","item_dark_carnival_relic_frostbite_skull","frostbite_skull")
add("塞卓昂的四重碎片","item_dark_carnival_relic_frostbound_compass","frostbound_compass")
add("霜冻吊坠","item_dark_carnival_relic_frosty_locket","frosty_locket")
add("加特林核心","item_dark_carnival_relic_gatling_core","gatling_core")
add("闪光重锤","item_dark_carnival_relic_gleaming_hammer","gleaming_hammer")
add("拉泽尔的迈达斯补剂","item_dark_carnival_relic_goblins_greed","goblins_greed")
add("蛇发女妖宝石","item_dark_carnival_relic_gorgons_gem","gorgons_gem")
add("掘墓人斗篷","item_dark_carnival_relic_gravediggers_cloak","gravediggers_cloak")
add("维生素软糖","item_dark_carnival_relic_gummy_vitamin","gummy_vitamin")
add("完人之锤","item_dark_carnival_relic_healing_hammer","healing_hammer")
add("安抚面具","item_dark_carnival_relic_healing_ward","healing_ward")
add("沉重骰子","item_dark_carnival_relic_heavy_dice","heavy_dice")
add("咒术兰华","item_dark_carnival_relic_hexbloom_orchid","hexbloom_orchid")
add("爱由莎的吊坠","item_dark_carnival_relic_holy_persuasion","holy_persuasion")
add("迷幻盐","item_dark_carnival_relic_hypnotic_salts","hypnotic_salts")
add("统帅华服","item_dark_carnival_relic_imperators_regalia","imperators_regalia")
add("依什卡菲尔的万花筒","item_dark_carnival_relic_ishkafels_kaleidoscope","ishkafels_kaleidoscope")
add("邪恶之颚","item_dark_carnival_relic_jaw_of_the_vile","jaw_of_the_vile")
add("阿兹瑞斯的长矛","item_dark_carnival_relic_juxtapose","juxtapose")
add("陆行太刀","item_dark_carnival_relic_kazurai_katana","kazurai_katana")
add("鱼竿","item_dark_carnival_relic_kraken_shell","kraken_shell")
add("克洛的老伙计","item_dark_carnival_relic_kraws_old_faithful","kraws_old_faithful")
add("军团战旗","item_dark_carnival_relic_legion_standard","legion_standard")
add("生命锯链","item_dark_carnival_relic_lifeline_chain","lifeline_chain")
add("奥林匹斯护手","item_dark_carnival_relic_lightning_hands","lightning_hands")
add("翔影短刀","item_dark_carnival_relic_mark","mark")
add("医疗弹簧","item_dark_carnival_relic_medic_spring","medic_spring")
add("塔拉克的三重天球","item_dark_carnival_relic_meteoric_lodestone","meteoric_lodestone")
add("瘴毒之牙","item_dark_carnival_relic_miasma_fang","miasma_fang")
add("微型冰屋","item_dark_carnival_relic_miniature_igloo","miniature_igloo")
add("猴爪","item_dark_carnival_relic_monkeys_paw","monkeys_paw")
add("银夜战刃","item_dark_carnival_relic_moon_glaive","moon_glaive")
add("月光箭羽","item_dark_carnival_relic_moonlit_fletching","moonlit_fletching")
add("月行者鞍座","item_dark_carnival_relic_moonstrider_saddle","moonstrider_saddle")
add("燃油阵列","item_dark_carnival_relic_napalm_array","napalm_array")
add("巢居之瓮","item_dark_carnival_relic_nesting_urn","nesting_urn")
add("尼西埃图腾","item_dark_carnival_relic_nishai_totem","nishai_totem")
add("虚无徽记","item_dark_carnival_relic_nothl_sigil","nothl_sigil")
add("老石头","item_dark_carnival_relic_old_pebble","old_pebble")
add("闪电将军之帽","item_dark_carnival_relic_overload","overload")
add("奥尤社麦芽生啤","item_dark_carnival_relic_oyo_malt_draught","oyo_malt_draught")
add("位面转移护手","item_dark_carnival_relic_planeshifting_gauntlets","planeshifting_gauntlets")
add("袖珍镜","item_dark_carnival_relic_pocket_mirror","pocket_mirror")
add("搬运工护手","item_dark_carnival_relic_porters_gauntlets","porters_gauntlets")
add("念珠","item_dark_carnival_relic_prayer_beads","prayer_beads")
add("爆炸靴","item_dark_carnival_relic_proximity_mine","proximity_mine")
add("脉冲星爆炸","item_dark_carnival_relic_pulsar_explosion","pulsar_explosion")
add("全能之神的圆环","item_dark_carnival_relic_purification","purification")
add("焚火烙印","item_dark_carnival_relic_pyrebrand","pyrebrand")
add("织焰者的火花","item_dark_carnival_relic_pyromancers_flint","pyromancers_flint")
add("量子指套","item_dark_carnival_relic_quantum_knuckles","quantum_knuckles")
add("狂暴乐队","item_dark_carnival_relic_rage_band","rage_band")
add("狂暴旋翼","item_dark_carnival_relic_raging_rotor","raging_rotor")
add("横行之爪","item_dark_carnival_relic_rampage_paws","rampage_paws")
add("血腥战旗","item_dark_carnival_relic_red_mist_war_drum","red_mist_war_drum")
add("共鸣打刀","item_dark_carnival_relic_resonant_uchigatana","resonant_uchigatana")
add("布鲁冯特之金辉光环","item_dark_carnival_relic_resounding_gong","resounding_gong")
add("无休之弹","item_dark_carnival_relic_restless_round","restless_round")
add("亡魂护符","item_dark_carnival_relic_revenant_charm","revenant_charm")
add("回荡手套","item_dark_carnival_relic_reverberating_gloves","reverberating_gloves")
add("裂隙急救包","item_dark_carnival_relic_rift_aid_kit","rift_aid_kit")
add("影墟水晶","item_dark_carnival_relic_riftshadow_crystal","riftshadow_crystal")
add("火箭装置","item_dark_carnival_relic_rocket_rig","rocket_rig")
add("皇家护卫肩带","item_dark_carnival_relic_royal_escort_sash","royal_escort_sash")
add("神符宝库","item_dark_carnival_relic_runic_infusion","runic_infusion")
add("神圣法衣","item_dark_carnival_relic_sanctified_shroud","sanctified_shroud")
add("短管枪筒","item_dark_carnival_relic_sawed_off_barrel","sawed_off_barrel")
add("散射棱镜","item_dark_carnival_relic_scattering_prism","scattering_prism")
add("深海之足","item_dark_carnival_relic_sea_legs","sea_legs")
add("种子连发器","item_dark_carnival_relic_seed_repeater","seed_repeater")
add("毒蛇挂坠","item_dark_carnival_relic_serpent_locket","serpent_locket")
add("暗影牧师的祭披","item_dark_carnival_relic_shadow_wave","shadow_wave")
add("隼影护符","item_dark_carnival_relic_shadowhawks_charm","shadowhawks_charm")
add("利爪撕碎者","item_dark_carnival_relic_sharp_shredders","sharp_shredders")
add("神秘商人的恩惠","item_dark_carnival_relic_shopkeepers_favor","shopkeepers_favor")
add("织机卫士的护腿","item_dark_carnival_relic_shukuchi","shukuchi")
add("侧翼机枪","item_dark_carnival_relic_side_gunner","side_gunner")
add("隐燃之魂","item_dark_carnival_relic_smoldering_soul","smoldering_soul")
add("太阳能电池","item_dark_carnival_relic_solar_battery","solar_battery")
add("邪阳之镜","item_dark_carnival_relic_solar_mirror","solar_mirror")
add("备用线圈","item_dark_carnival_relic_spare_coil","spare_coil")
add("幽影潜行者","item_dark_carnival_relic_spectral_prowlers","spectral_prowlers")
add("怨血腺体","item_dark_carnival_relic_spiteblood_gland","spiteblood_gland")
add("碎裂之矢","item_dark_carnival_relic_splintered_bolt","splintered_bolt")
add("散射铁手","item_dark_carnival_relic_spread_shooter","spread_shooter")
add("弹跳之靴","item_dark_carnival_relic_springstep_boots","springstep_boots")
add("松鼠瞄准镜","item_dark_carnival_relic_squirrel_scope","squirrel_scope")
add("唤星者之视","item_dark_carnival_relic_starcallers_sight","starcallers_sight")
add("跺脚节拍器","item_dark_carnival_relic_stomping_metronome","stomping_metronome")
add("石堂城护手","item_dark_carnival_relic_stonehall_gauntlet","stonehall_gauntlet")
add("风暴术师的护甲","item_dark_carnival_relic_stormcrafters_armor","stormcrafters_armor")
add("史德利古尔之牙","item_dark_carnival_relic_strygwyrs_tooth","strygwyrs_tooth")
add("翻糖饼干","item_dark_carnival_relic_sugarsnaps","sugarsnaps")
add("夺目之羽","item_dark_carnival_relic_sun_beam","sun_beam")
add("晴风细绳","item_dark_carnival_relic_sunbreeze_twine","sunbreeze_twine")
add("旭日箭袋","item_dark_carnival_relic_sunburst_quiver","sunburst_quiver")
add("向阳铠甲","item_dark_carnival_relic_sunward_armor","sunward_armor")
add("凤凰余烬","item_dark_carnival_relic_supernova","supernova")
add("绝唱乐谱","item_dark_carnival_relic_swan_song_score","swan_song_score")
add("钴蓝雪球","item_dark_carnival_relic_tag_team","tag_team")
add("扎茹吉娜披风","item_dark_carnival_relic_tailwind","tailwind")
add("风暴束衣","item_dark_carnival_relic_tempest_wraps","tempest_wraps")
add("基本法则之线","item_dark_carnival_relic_tether","tether")
add("小船","item_dark_carnival_relic_tiny_boat","tiny_boat")
add("全面谴戒","item_dark_carnival_relic_total_rebuke","total_rebuke")
add("训练瞄准镜","item_dark_carnival_relic_training_scope","training_scope")
add("踏之爪","item_dark_carnival_relic_trample_hooves","trample_hooves")
add("飞斧戏法","item_dark_carnival_relic_trick_hatchets","trick_hatchets")
add("独轮车","item_dark_carnival_relic_unicycle","unicycle")
add("魔霭面纱","item_dark_carnival_relic_veil_of_avernus","veil_of_avernus")
add("越界行者之衣","item_dark_carnival_relic_veilwalkers_shroud","veilwalkers_shroud")
add("扭曲锯刃","item_dark_carnival_relic_warped_saw","warped_saw")
add("命运之轮","item_dark_carnival_relic_wheel_of_fortune","wheel_of_fortune")
add("瑞兹拉克的电锯","item_dark_carnival_relic_whirling_death","whirling_death")
add("旋风装置","item_dark_carnival_relic_whirlwind_rig","whirlwind_rig")
add("斯洛姆哨声","item_dark_carnival_relic_wild_raptors","wild_raptors")
add("僚机徽章","item_dark_carnival_relic_wingmans_badge","wingmans_badge")
add("光之球","item_dark_carnival_relic_wisp_spirits","wisp_spirits")
add("巫师法杖","item_dark_carnival_relic_wizards_staff","wizards_staff")
add("以太透镜","item_aether_lens",nil)
add("阿哈利姆魔晶","item_aghanims_shard",nil)
add("韧鼓","item_ancient_janggo",nil)
add("秘奥闪光","item_arcane_blink",nil)
add("奥术鞋","item_arcane_boots",nil)
add("莫尔迪基安的臂章","item_armlet",nil)
add("强袭胸甲","item_assault",nil)
add("力量腰带","item_belt_of_strength",nil)
add("莫尔迪基安的护足","item_berserkers_sabatons",nil)
add("狂战斧","item_bfury",nil)
add("黑皇杖","item_black_king_bar",nil)
add("欢欣之刃","item_blade_of_alacrity",nil)
add("攻击之爪","item_blades_of_attack",nil)
add("枯萎之珠","item_blight_stone",nil)
add("闪烁匕首","item_blink",nil)
add("闪电指套","item_blitz_knuckles",nil)
add("血精石","item_bloodstone",nil)
add("血棘","item_bloodthorn",nil)
add("速度之靴","item_boots",nil)
add("精灵布带","item_boots_of_elves",nil)
add("护腕","item_bracer",nil)
add("阔剑","item_broadsword",nil)
add("扫帚柄","item_broom_handle",nil)
add("玄冥盾牌","item_buckler",nil)
add("蝴蝶","item_butterfly",nil)
add("双蛇杖","item_caduceus",nil)
add("锁子甲","item_chainmail",nil)
add("裂隙之石","item_chasm_stone",nil)
add("圆环","item_circlet",nil)
add("大剑","item_claymore",nil)
add("抗魔斗篷","item_cloak",nil)
add("圣化护服","item_consecrated_wraps",nil)
add("克莱拉牧杖","item_crellas_crozier",nil)
add("赤红甲","item_crimson_guard",nil)
add("王冠","item_crown",nil)
add("Eul的神圣法杖","item_cyclone",nil)
add("达贡之神力（1级）","item_dagon",nil)
add("达贡之神力（2级）","item_dagon_2",nil)
add("达贡之神力（3级）","item_dagon_3",nil)
add("达贡之神力（4级）","item_dagon_4",nil)
add("达贡之神力（5级）","item_dagon_5",nil)
add("坚毅之件","item_dark_carnival_unwavering_condition",nil)
add("极","item_dc_apex",nil)
add("秘术师铠甲","item_dc_arcanists_armor",nil)
add("弩炮","item_dc_ballista",nil)
add("宽容之靴","item_dc_boots_of_bearing",nil)
add("魔鬼意志","item_dc_devils_will",nil)
add("精灵外衣","item_dc_elven_tunic",nil)
add("魔力箭袋","item_dc_enchanted_quiver",nil)
add("仙灵饰品","item_dc_fairy_trinket",nil)
add("原力鞋","item_dc_force_boots",nil)
add("巨人之戒","item_dc_giants_ring",nil)
add("浩劫巨锤","item_dc_havoc_hammer",nil)
add("基恩镜片","item_dc_keen_optic",nil)
add("绝刃","item_dc_khanda",nil)
add("恶牛角","item_dc_minotaur_horn",nil)
add("骑士剑","item_dc_paladin_sword",nil)
add("五锋长剑","item_dc_penta_edged_sword",nil)
add("亲王短刀","item_dc_princes_knife",nil)
add("加速护符","item_dc_quickening_charm",nil)
add("法术棱镜","item_dc_spell_prism",nil)
add("望远镜","item_dc_telescope",nil)
add("永恒遗物","item_dc_timeless_relic",nil)
add("静谧之鞋","item_dc_tranquil_boots",nil)
add("欺诈师斗篷","item_dc_trickster_cloak",nil)
add("三叉戟","item_dc_trident",nil)
add("臂甲","item_dc_vambrace",nil)
add("朱红长袍","item_dc_vermillion_robe",nil)
add("正义之斧","item_dc_vindicators_axe",nil)
add("恶魔刀锋","item_demon_edge",nil)
add("黯灭","item_desolator",nil)
add("圣斧","item_devastator",nil)
add("宝冕","item_diadem",nil)
add("魔龙枪","item_dragon_lance",nil)
add("鹰歌弓","item_eagle",nil)
add("回音战刃","item_echo_sabre",nil)
add("能量之球","item_energy_booster",nil)
add("虚灵之刃","item_ethereal_blade",nil)
add("猎鹰战刃","item_falcon_blade",nil)
add("毛毛帽","item_fluffy_hat",nil)
add("原力法杖","item_force_staff",nil)
add("力量手套","item_gauntlets",nil)
add("幽魂权杖","item_ghost",nil)
add("微光披风","item_glimmer_cape",nil)
add("加速手套","item_gloves",nil)
add("代达罗斯之殇","item_greater_crit",nil)
add("卫士胫甲","item_guardian_greaves",nil)
add("缚灵索","item_gungir",nil)
add("鱼叉","item_harpoon",nil)
add("恢复头巾","item_headdress",nil)
add("铁意头盔","item_helm_of_iron_will",nil)
add("飓风长戟","item_hurricane_pike",nil)
add("怪蛇之息","item_hydras_breath",nil)
add("振奋宝石","item_hyperstone",nil)
add("慧光","item_kaya",nil)
add("散慧对剑","item_kaya_and_sange",nil)
add("水晶剑","item_lesser_crit",nil)
add("吸血面具","item_lifesteal",nil)
add("漩涡","item_maelstrom",nil)
add("法师克星","item_mage_slayer",nil)
add("幻影斧","item_manta",nil)
add("智力斗篷","item_mantle",nil)
add("疯狂面具","item_mask_of_madness",nil)
add("梅肯斯姆","item_mekansm",nil)
add("陨星锤","item_meteor_hammer",nil)
add("秘银锤","item_mithril_hammer",nil)
add("雷神之锤","item_mjollnir",nil)
add("金箍棒","item_monkey_king_bar",nil)
add("银月之晶","item_moon_shard",nil)
add("神秘法杖","item_mystic_staff",nil)
add("死灵书（1级）","item_necronomicon",nil)
add("死灵书（2级）","item_necronomicon_2",nil)
add("死灵书（3级）","item_necronomicon_3",nil)
add("冥灵书","item_necronomicon_4",nil)
add("空灵挂件","item_null_talisman",nil)
add("空明杖","item_oblivion_staff",nil)
add("玲珑心","item_octarine_core",nil)
add("食人魔之斧","item_ogre_axe",nil)
add("冰霜之珠","item_orb_of_frost",nil)
add("淬毒之珠","item_orb_of_venom",nil)
add("紫怨","item_orchid",nil)
add("盛势闪光","item_overwhelming_blink",nil)
add("长盾","item_pavise",nil)
add("暮狼毛皮","item_pelt_of_the_old_wolf",nil)
add("坚韧球","item_pers",nil)
add("相位鞋","item_phase_boots",nil)
add("灵匣","item_phylactery",nil)
add("洞察烟斗","item_pipe",nil)
add("板甲","item_platemail",nil)
add("精气之球","item_point_booster",nil)
add("动力鞋","item_power_treads",nil)
add("短棍","item_quarterstaff",nil)
add("压制之刃","item_quelling_blade",nil)
add("辉耀","item_radiance",nil)
add("掠夺者之斧","item_reaver",nil)
add("刷新球","item_refresher",nil)
add("圣者遗物","item_relic",nil)
add("王者之戒","item_ring_of_basilius",nil)
add("治疗指环","item_ring_of_health",nil)
add("守护指环","item_ring_of_protection",nil)
add("回复戒指","item_ring_of_regen",nil)
add("恐鳌之戒","item_ring_of_tarrasque",nil)
add("瑞斯图尔的奉献","item_ristuls_devotion",nil)
add("法师长袍","item_robe",nil)
add("阿托斯之棍","item_rod_of_atos",nil)
add("散华","item_sange",nil)
add("散夜对剑","item_sange_and_yasha",nil)
add("撒旦之邪力","item_satanic",nil)
add("暗影护符","item_shadow_amulet",nil)
add("披巾","item_shawl",nil)
add("希瓦的守护","item_shivas_guard",nil)
add("斯嘉蒂之眼","item_skadi",nil)
add("敏捷便鞋","item_slippers",nil)
add("深渊便鞋","item_slippers_of_the_abyss",nil)
add("贤者面罩","item_sobi_mask",nil)
add("炎阳纹章","item_solar_crest",nil)
add("振魂石","item_soul_booster",nil)
add("行家阵列","item_specialists_array",nil)
add("片甲","item_splintmail",nil)
add("魔力法杖","item_staff_of_wizardry",nil)
add("锻星炉","item_starforge",nil)
add("迅疾闪光","item_swift_blink",nil)
add("闪避护符","item_talisman_of_evasion",nil)
add("赛莉蒙妮之冠","item_tiara_of_selemene",nil)
add("艾莫克之鞋","item_treads_of_ermacor",nil)
add("极限法球","item_ultimate_orb",nil)
add("阿哈利姆神杖","item_ultimate_scepter",nil)
add("吸血鬼獠牙","item_vampire_fangs",nil)
add("先锋盾","item_vanguard",nil)
add("纷争面纱","item_veil_of_discord",nil)
add("活力之球","item_vitality_booster",nil)
add("弗拉迪米尔的祭品","item_vladmir",nil)
add("虚无宝石","item_void_stone",nil)
add("巫毒面具","item_voodoo_mask",nil)
add("苍洋魔杖","item_wand_of_the_brine",nil)
add("守卫之眼","item_watchers_gaze",nil)
add("风灵之纹","item_wind_lace",nil)
add("风之杖","item_wind_waker",nil)
add("巫师之刃","item_witch_blade",nil)
add("巫师帽","item_wizard_hat",nil)
add("怨灵系带","item_wraith_band",nil)
add("夜叉","item_yasha",nil)
add("慧夜对剑","item_yasha_and_kaya",nil)
group("压倒性优势","hero","legion_commander_overwhelming_odds_dc","item_dark_carnival_affix_legion_commander_overwhelming_odds_dc_AbilityCooldown_AbilityManaCost",12501,{"冷却时间降低","魔法消耗降低"})
group("压倒性优势","hero","legion_commander_overwhelming_odds_dc","item_dark_carnival_affix_legion_commander_overwhelming_odds_dc_damage_per_unit",12502,{"每个小兵提供伤害","每个英雄提供伤害"})
group("压倒性优势","hero","legion_commander_overwhelming_odds_dc","item_dark_carnival_affix_legion_commander_overwhelming_odds_dc_bonus_attack_speed",12503,{"攻击速度加成"})
group("压倒性优势","hero","legion_commander_overwhelming_odds_dc","item_dark_carnival_affix_legion_commander_overwhelming_odds_dc_level",12504,{"额外技能等级"})
group("强攻","hero","legion_commander_press_the_attack","item_dark_carnival_affix_legion_commander_press_the_attack_duration",12505,{"持续时间"})
group("强攻","hero","legion_commander_press_the_attack","item_dark_carnival_affix_legion_commander_press_the_attack_move_speed",12506,{"移动速度加成"})
group("强攻","hero","legion_commander_press_the_attack","item_dark_carnival_affix_legion_commander_press_the_attack_hp_regen",12507,{"生命恢复"})
group("强攻","hero","legion_commander_press_the_attack","item_dark_carnival_affix_legion_commander_press_the_attack_level",12508,{"额外技能等级"})
group("勇气之霎","hero","legion_commander_moment_of_courage_dc","item_dark_carnival_affix_legion_commander_moment_of_courage_hp_leech_percent",12509,{"吸血"})
group("勇气之霎","hero","legion_commander_moment_of_courage_dc","item_dark_carnival_affix_legion_commander_moment_of_courage_secondary_attack_damage",12510,{"攻击伤害"})
group("勇气之霎","hero","legion_commander_moment_of_courage_dc","item_dark_carnival_affix_legion_commander_moment_of_courage_level",12511,{"额外技能等级"})
group("格斗士集结！","hero","legion_commander_gladiators_unite","item_dark_carnival_affix_legion_commander_gladiators_unite_radius_duration",12896,{"范围","持续时间"})
group("格斗士集结！","hero","legion_commander_gladiators_unite","item_dark_carnival_affix_legion_commander_gladiators_unite_bonus_damage",12514,{"每个单位阵亡额外攻击力","每个队长阵亡额外攻击力","每次施法最高永久攻击力"})
group("格斗士集结！","hero","legion_commander_gladiators_unite","item_dark_carnival_affix_legion_commander_gladiators_unite_AbilityCooldown_AbilityManaCost",12515,{"冷却时间降低","魔法消耗降低"})
group("格斗士集结！","hero","legion_commander_gladiators_unite","item_dark_carnival_affix_legion_commander_gladiators_unite_level",12516,{"额外技能等级"})
group("迎难而战！","hero","legion_commander_outfight_them","item_dark_carnival_affix_legion_commander_outfight_them_armor",12517,{"护甲"})
group("压倒性优势","hero","legion_commander_overwhelming_odds_dc","item_dark_carnival_affix_legion_commander_overwhelming_odds_dc_shard_barrier_per_unit_shard_barrier_per_captain",12518,{"每个单位提供护盾","每个队长提供护盾"})
group("压倒性优势","hero","legion_commander_overwhelming_odds_dc","item_dark_carnival_affix_legion_commander_overwhelming_odds_dc_shield_duration",12519,{"护盾持续时间"})
group("强攻","hero","legion_commander_press_the_attack","item_dark_carnival_affix_legion_commander_press_the_attack_radius",12520,{"范围"})
group("爆栗出击","hero","hoodwink_acorn_shot","item_dark_carnival_affix_hoodwink_acorn_shot_bounce_count",12445,{"弹射次数"})
group("爆栗出击","hero","hoodwink_acorn_shot","item_dark_carnival_affix_hoodwink_acorn_shot_base_damage_pct",12446,{"额外伤害","基础攻击力"})
group("爆栗出击","hero","hoodwink_acorn_shot","item_dark_carnival_affix_hoodwink_acorn_shot_AbilityCooldown_AbilityManaCost",12447,{"冷却时间降低","魔法消耗降低"})
group("爆栗出击","hero","hoodwink_acorn_shot","item_dark_carnival_affix_hoodwink_acorn_shot_level",12448,{"额外技能等级"})
group("野地奇袭","hero","hoodwink_bushwhack","item_dark_carnival_affix_hoodwink_bushwack_trap_radius",12449,{"作用范围"})
group("野地奇袭","hero","hoodwink_bushwhack","item_dark_carnival_affix_hoodwink_bushwack_total_damage",12450,{"总伤害"})
group("野地奇袭","hero","hoodwink_bushwhack","item_dark_carnival_affix_hoodwink_bushwack_AbilityCooldown_AbilityManaCost",12451,{"冷却时间降低","魔法消耗降低"})
group("野地奇袭","hero","hoodwink_bushwhack","item_dark_carnival_affix_hoodwink_bushwhack_level",12452,{"额外技能等级"})
group("密林奔走","hero","hoodwink_scurry","item_dark_carnival_affix_hoodwink_scurry_movement_speed_pct",12453,{"移动速度加成"})
group("密林奔走","hero","hoodwink_scurry","item_dark_carnival_affix_hoodwink_scurry_duration",12454,{"加成持续时间"})
group("密林奔走","hero","hoodwink_scurry","item_dark_carnival_affix_hoodwink_scurry_level",12455,{"额外技能等级"})
group("一箭穿心","hero","hoodwink_sharpshooter","item_dark_carnival_affix_hoodwink_sharpshooter_max_damage",12456,{"最高伤害"})
group("一箭穿心","hero","hoodwink_sharpshooter","item_dark_carnival_affix_hoodwink_sharpshooter_AbilityCooldown_AbilityManaCost",12457,{"冷却时间降低","魔法消耗降低"})
group("一箭穿心","hero","hoodwink_sharpshooter","item_dark_carnival_affix_hoodwink_sharpshooter_level",12458,{"额外技能等级"})
group("林渊旅人","hero","hoodwink_mistwoods_wayfarer","item_dark_carnival_affix_hoodwink_mistwoods_wayfarer_redirect_chance",12459,{"转向几率"})
group("猎手旋镖","hero","hoodwink_hunters_boomerang","item_dark_carnival_affix_hoodwink_hunters_boomerang_damage_spell_amp",12460,{"伤害","技能伤害提升"})
group("猎手旋镖","hero","hoodwink_hunters_boomerang","item_dark_carnival_affix_hoodwink_hunters_boomerang_AbilityCooldown_AbilityManaCost",12461,{"冷却时间降低","魔法消耗降低"})
group("诱敌奇术","hero","hoodwink_decoy","item_dark_carnival_affix_hoodwink_decoy_AbilityCooldown_AbilityManaCost",12462,{"冷却时间降低","魔法消耗降低"})
group("诱敌奇术","hero","hoodwink_decoy","item_dark_carnival_affix_hoodwink_decoy_sharpshooter_damage_pct_detonate_radius",12463,{"一箭穿心伤害","野地奇袭作用范围"})
group("唤魂","hero","muerta_the_calling","item_dark_carnival_affix_muerta_the_calling_num_revenants",12464,{"亡魂数量","最大速度"})
group("唤魂","hero","muerta_the_calling","item_dark_carnival_affix_muerta_the_calling_dead_zone_distance",12465,{"范围"})
group("唤魂","hero","muerta_the_calling","item_dark_carnival_affix_muerta_the_calling_level",12466,{"额外技能等级"})
group("唤魂","hero","muerta_the_calling","item_dark_carnival_affix_muerta_the_calling_damage",12467,{"伤害"})
group("弹无虚发","hero","muerta_dead_shot","item_dark_carnival_affix_muerta_dead_shot_AbilityCooldown_AbilityManaCost",12468,{"冷却时间降低","魔法消耗降低"})
group("弹无虚发","hero","muerta_dead_shot","item_dark_carnival_affix_muerta_dead_shot_damage",12469,{"伤害"})
group("弹无虚发","hero","muerta_dead_shot","item_dark_carnival_affix_muerta_dead_shot_radius",12470,{"作用范围","范围","弹射范围"})
group("弹无虚发","hero","muerta_dead_shot","item_dark_carnival_affix_muerta_dead_shot_level",12471,{"额外技能等级"})
group("唤魂","hero","muerta_the_calling","item_dark_carnival_affix_muerta_the_calling_AbilityCooldown_AbilityManaCost",12472,{"冷却时间降低","魔法消耗降低"})
group("神枪在手","hero","muerta_gunslinger","item_dark_carnival_affix_muerta_gunslinger_double_shot_chance",12473,{"触发几率"})
group("神枪在手","hero","muerta_gunslinger","item_dark_carnival_affix_muerta_gunslinger_bonus_damage",12474,{"额外伤害"})
group("神枪在手","hero","muerta_gunslinger","item_dark_carnival_affix_muerta_gunslinger_level",12475,{"额外技能等级"})
group("越界","hero","muerta_pierce_the_veil","item_dark_carnival_affix_muerta_pierce_the_veil_AbilityCooldown_AbilityManaCost",12476,{"冷却时间降低","魔法消耗降低"})
group("越界","hero","muerta_pierce_the_veil","item_dark_carnival_affix_muerta_pierce_the_veil_duration",12477,{"持续时间"})
group("越界","hero","muerta_pierce_the_veil","item_dark_carnival_affix_muerta_pierce_the_veil_base_damage_percent",12478,{"基础攻击力加成"})
group("越界","hero","muerta_pierce_the_veil","item_dark_carnival_affix_muerta_pierce_the_veil_level",12479,{"额外技能等级"})
group("超自然","hero","muerta_supernatural_dc","item_dark_carnival_affix_muerta_supernatural_spell_amp_per_round",12480,{"每个关卡技能增强"})
group("幽魂爆弹","hero","muerta_spectral_blast","item_dark_carnival_affix_muerta_spectral_blast_AbilityCooldown_AbilityManaCost",12481,{"冷却时间降低","魔法消耗降低"})
group("幽魂爆弹","hero","muerta_spectral_blast","item_dark_carnival_affix_muerta_spectral_blast_damage_knockback_distance",12482,{"伤害","最远击退距离"})
group("弹无虚发","hero","muerta_dead_shot","item_dark_carnival_affix_muerta_dead_shot_ricochet_radius_expansion_per_second",12483,{"每秒跳弹扩展范围"})
group("粘性炸弹","hero","techies_sticky_bomb","item_dark_carnival_affix_techies_sticky_bomb_AbilityCooldown_AbilityManaCost",12484,{"冷却时间降低","魔法消耗降低"})
group("粘性炸弹","hero","techies_sticky_bomb","item_dark_carnival_affix_techies_sticky_bomb_damage",12485,{"伤害"})
group("粘性炸弹","hero","techies_sticky_bomb","item_dark_carnival_affix_techies_sticky_bomb_radius",12486,{"粘附作用范围","爆炸范围"})
group("粘性炸弹","hero","techies_sticky_bomb","item_dark_carnival_affix_techies_sticky_bomb_level",12487,{"额外技能等级"})
group("活性电击","hero","techies_reactive_tazer_dc","item_dark_carnival_affix_techies_reactive_tazer_duration",12488,{"效果持续时间"})
group("活性电击","hero","techies_reactive_tazer_dc","item_dark_carnival_affix_techies_reactive_tazer_damage",12489,{"伤害"})
group("活性电击","hero","techies_reactive_tazer_dc","item_dark_carnival_affix_techies_reactive_tazer_bonus_ms",12490,{"移动速度加成"})
group("活性电击","hero","techies_reactive_tazer_dc","item_dark_carnival_affix_techies_reactive_tazer_level",12491,{"额外技能等级"})
group("爆破起飞！","hero","techies_suicide","item_dark_carnival_affix_techies_suicide_radius",12492,{"爆炸范围"})
group("爆破起飞！","hero","techies_suicide","item_dark_carnival_affix_techies_suicide_damage",12493,{"全额伤害"})
group("爆破起飞！","hero","techies_suicide","item_dark_carnival_affix_techies_suicide_AbilityCooldown_AbilityManaCost",12494,{"冷却时间降低","魔法消耗降低"})
group("爆破起飞！","hero","techies_suicide","item_dark_carnival_affix_techies_suicide_level",12495,{"额外技能等级"})
group("感应地雷","hero","techies_land_mines","item_dark_carnival_affix_techies_land_mines_radius",12496,{"爆炸范围"})
group("感应地雷","hero","techies_land_mines","item_dark_carnival_affix_techies_land_mines_AbilityCharges_AbilityManaCost",12497,{"充能次数","魔法消耗降低"})
group("感应地雷","hero","techies_land_mines","item_dark_carnival_affix_techies_land_mines_damage",12498,{"伤害"})
group("感应地雷","hero","techies_land_mines","item_dark_carnival_affix_techies_land_mines_level",12499,{"额外技能等级"})
group("同归于尽","hero","techies_mutually_assured_destruction","item_dark_carnival_affix_techies_mutually_assured_destruction_bonus_mana_as_mana_regen",12500,{"魔法值转为恢复"})
group("回音重斩","hero","kez_echo_slash","item_dark_carnival_affix_kez_echo_slash_katana_strikes",12521,{"攻击次数"})
group("回音重斩","hero","kez_echo_slash","item_dark_carnival_affix_kez_echo_slash_katana_echo_damage",12522,{"攻击伤害"})
group("回音重斩","hero","kez_echo_slash","item_dark_carnival_affix_kez_echo_slash_falcon_rush_AbilityCooldown_AbilityManaCost",12523,{"冷却时间降低","魔法消耗降低"})
group("天隼冲击","hero","kez_falcon_rush","item_dark_carnival_affix_kez_echo_slash_falcon_rush_AbilityCooldown_AbilityManaCost",12523,{"冷却时间降低","魔法消耗降低"})
group("回音重斩","hero","kez_echo_slash","item_dark_carnival_affix_kez_echo_slash_falcon_rush_level",12524,{"额外技能等级"})
group("天隼冲击","hero","kez_falcon_rush","item_dark_carnival_affix_kez_echo_slash_falcon_rush_level",12524,{"额外技能等级"})
group("天隼冲击","hero","kez_falcon_rush","item_dark_carnival_affix_kez_falcon_rush_duration",12525,{"持续时间"})
group("天隼冲击","hero","kez_falcon_rush","item_dark_carnival_affix_kez_falcon_rush_base_echo_damage",12526,{"回声攻击伤害"})
group("制敌爪钩","hero","kez_grappling_claw","item_dark_carnival_affix_kez_grappling_claw_cast_range_speed",12527,{"施法距离","钩爪速度"})
group("制敌爪钩","hero","kez_grappling_claw","item_dark_carnival_affix_kez_grappling_claw_talon_toss_AbilityCooldown_AbilityManaCost",12528,{"冷却时间降低","魔法消耗降低"})
group("利爪飞掷","hero","kez_talon_toss","item_dark_carnival_affix_kez_grappling_claw_talon_toss_AbilityCooldown_AbilityManaCost",12528,{"冷却时间降低","魔法消耗降低"})
group("制敌爪钩","hero","kez_grappling_claw","item_dark_carnival_affix_kez_grappling_claw_talon_toss_level",12529,{"额外技能等级"})
group("利爪飞掷","hero","kez_talon_toss","item_dark_carnival_affix_kez_grappling_claw_talon_toss_level",12529,{"额外技能等级"})
group("利爪飞掷","hero","kez_talon_toss","item_dark_carnival_affix_kez_talon_toss_damage",12530,{"伤害"})
group("利爪飞掷","hero","kez_talon_toss","item_dark_carnival_affix_kez_talon_toss_bounces",12531,{"弹射次数"})
group("影武长刀","hero","kez_kazurai_katana","item_dark_carnival_affix_kez_kazurai_katana_katana_bleed_attack_damage_pct",12532,{"每秒伤害"})
group("影武长刀","hero","kez_kazurai_katana","item_dark_carnival_affix_kez_kazurai_katana_shodo_sai_level",12533,{"额外技能等级"})
group("翔影之钗","hero","kez_shodo_sai","item_dark_carnival_affix_kez_kazurai_katana_shodo_sai_level",12533,{"额外技能等级"})
group("翔影之钗","hero","kez_shodo_sai","item_dark_carnival_affix_kez_shodo_sai_base_crit_pct",12534,{"致命一击伤害"})
group("翔影之钗","hero","kez_shodo_sai","item_dark_carnival_affix_kez_shodo_sai_sai_proc_vuln_chance",12535,{"致命一击概率"})
group("影武长刀","hero","kez_kazurai_katana","item_dark_carnival_affix_kez_kazurai_katana_shodo_sai_AbilityCooldown_AbilityManaCost",12536,{"冷却时间降低","魔法消耗降低"})
group("翔影之钗","hero","kez_shodo_sai","item_dark_carnival_affix_kez_kazurai_katana_shodo_sai_AbilityCooldown_AbilityManaCost",12536,{"冷却时间降低","魔法消耗降低"})
group("猛禽之舞","hero","kez_raptor_dance","item_dark_carnival_affix_kez_raptor_dance_strikes",12537,{"斩击次数"})
group("猛禽之舞","hero","kez_raptor_dance","item_dark_carnival_affix_kez_raptor_dance_radius",12538,{"作用范围"})
group("猛禽之舞","hero","kez_raptor_dance","item_dark_carnival_affix_kez_raptor_dance_damage",nil,{"基础伤害"})
group("渡鸦之纱","hero","kez_ravens_veil","item_dark_carnival_affix_kez_ravens_veil_duration_ms",12628,{"加成持续时间","移动速度加成"})
group("猛禽之舞","hero","kez_raptor_dance","item_dark_carnival_affix_kez_raptor_dance_ravens_veil_AbilityCooldown_AbilityManaCost",12539,{"冷却时间降低","魔法消耗降低"})
group("渡鸦之纱","hero","kez_ravens_veil","item_dark_carnival_affix_kez_raptor_dance_ravens_veil_AbilityCooldown_AbilityManaCost",12539,{"冷却时间降低","魔法消耗降低"})
group("猛禽之舞","hero","kez_raptor_dance","item_dark_carnival_affix_kez_raptor_dance_ravens_veil_level",12540,{"额外技能等级"})
group("渡鸦之纱","hero","kez_ravens_veil","item_dark_carnival_affix_kez_raptor_dance_ravens_veil_level",12540,{"额外技能等级"})
group("瘴气","hero","venomancer_venomous_gale","item_dark_carnival_affix_venomancer_venomous_gale_AbilityCooldown_AbilityManaCost",12541,{"冷却时间降低","魔法消耗降低"})
group("瘴气","hero","venomancer_venomous_gale","item_dark_carnival_affix_venomancer_venomous_gale_cast_range_speed",12542,{"施法距离","弹道速度"})
group("瘴气","hero","venomancer_venomous_gale","item_dark_carnival_affix_venomancer_venomous_gale_strike_damage_tick_damage",12543,{"初始伤害","每次伤害"})
group("瘴气","hero","venomancer_venomous_gale","item_dark_carnival_affix_venomancer_venomous_gale_level",12544,{"额外技能等级"})
group("蛇吻","hero","venomancer_snakekiss","item_dark_carnival_affix_venomancer_snakekiss_heal",12545,{"初始治疗","每秒治疗量"})
group("蛇吻","hero","venomancer_snakekiss","item_dark_carnival_affix_venomancer_snakekiss_attack_speed_movement_speed",12546,{"额外移动速度","攻击速度加成"})
group("蛇吻","hero","venomancer_snakekiss","item_dark_carnival_affix_venomancer_snakekiss_duration",12547,{"持续时间"})
group("蛇吻","hero","venomancer_snakekiss","item_dark_carnival_affix_venomancer_snakekiss_level",12548,{"额外技能等级"})
group("瘟疫守卫","hero","venomancer_plague_ward","item_dark_carnival_affix_venomancer_plague_ward_AbilityCooldown_AbilityManaCost",12549,{"冷却时间降低","魔法消耗降低"})
group("瘟疫守卫","hero","venomancer_plague_ward","item_dark_carnival_affix_venomancer_plague_ward_ward_base_damage",12550,{"守卫攻击力","守卫生命值"})
group("瘟疫守卫","hero","venomancer_plague_ward","item_dark_carnival_affix_venomancer_plague_ward_level",12551,{"额外技能等级"})
group("毒刺","hero","venomancer_poison_sting","item_dark_carnival_affix_venomancer_poison_sting_damage",12552,{"每秒伤害"})
group("恶性瘟疫","hero","venomancer_noxious_plague","item_dark_carnival_affix_venomancer_noxious_plague_AbilityCooldown_AbilityManaCost",12553,{"冷却时间降低","魔法消耗降低"})
group("恶性瘟疫","hero","venomancer_noxious_plague","item_dark_carnival_affix_venomancer_noxious_plague_spread_count",12554,{"扩散次数"})
group("恶性瘟疫","hero","venomancer_noxious_plague","item_dark_carnival_affix_venomancer_noxious_plague_impact_damage",12555,{"初始伤害","每秒伤害"})
group("恶性瘟疫","hero","venomancer_noxious_plague","item_dark_carnival_affix_venomancer_noxious_plague_level",12556,{"额外技能等级"})
group("安可","hero","largo_encore","item_dark_carnival_affix_largo_encore_buff_amplification",12557,{"额外持续时间"})
group("动人之舐","hero","largo_dc_catchy_lick","item_dark_carnival_affix_largo_catchy_lick_damage",12558,{"额外生命恢复","伤害"})
group("动人之舐","hero","largo_dc_catchy_lick","item_dark_carnival_affix_largo_catchy_lick_AbilityCooldown_AbilityManaCost",12559,{"冷却时间降低","魔法消耗降低"})
group("动人之舐","hero","largo_dc_catchy_lick","item_dark_carnival_affix_largo_catchy_lick_pull_cast_range",12561,{"施法距离","敌人拉回距离","友军拉回距离"})
group("动人之舐","hero","largo_dc_catchy_lick","item_dark_carnival_affix_largo_catchy_lick_level",12562,{"额外技能等级"})
group("蛙力千钧","hero","largo_frogstomp","item_dark_carnival_affix_largo_frogstomp_radius",12563,{"作用范围"})
group("蛙力千钧","hero","largo_frogstomp","item_dark_carnival_affix_largo_frogstomp_total_ticks",12564,{"每次践踏伤害","践踏次数"})
group("蛙力千钧","hero","largo_frogstomp","item_dark_carnival_affix_largo_frogstomp_AbilityCooldown_AbilityManaCost",12565,{"冷却时间降低","魔法消耗降低"})
group("蛙力千钧","hero","largo_frogstomp","item_dark_carnival_affix_largo_frogstomp_level",12566,{"额外技能等级"})
group("灵呱一闪","hero","largo_croak_of_genius","item_dark_carnival_affix_largo_croak_of_genius_mana_cost_reduction",12567,{"魔法消耗降低"})
group("灵呱一闪","hero","largo_croak_of_genius","item_dark_carnival_affix_largo_croak_of_genius_damage_portion_pct",12568,{"伤害回响"})
group("灵呱一闪","hero","largo_croak_of_genius","item_dark_carnival_affix_largo_croak_of_genius_level",12569,{"额外技能等级"})
group("两栖狂想曲","hero","largo_amphibian_rhapsody","item_dark_carnival_affix_largo_amphibian_rhapsody_level",12572,{"额外技能等级"})
group("巨腹闪电战","hero","largo_song_fight_song","item_dark_carnival_affix_largo_fight_song",12573,{"伤害"})
group("大屿灵药","hero","largo_song_good_vibrations","item_dark_carnival_affix_largo_healing_song",12574,{"治疗"})
group("疾步生风","hero","largo_song_double_time","item_dark_carnival_affix_largo_double_time",12575,{"移动速度"})
group("猎枪","hero","snapfire_boomstick","item_dark_carnival_affix_snapfire_boomstick_damage_amp_max",12576,{"最高伤害增强"})
group("电光石火","hero","snapfire_scatterblast","item_dark_carnival_affix_snapfire_scatterblast_damage",12577,{"伤害"})
group("电光石火","hero","snapfire_scatterblast","item_dark_carnival_affix_snapfire_scatterblast_AbilityCastRange",12578,{"施法距离","平射距离","末端宽度"})
group("电光石火","hero","snapfire_scatterblast","item_dark_carnival_affix_snapfire_scatterblast_AbilityCooldown_AbilityManaCost",12579,{"冷却时间降低","魔法消耗降低"})
group("电光石火","hero","snapfire_scatterblast","item_dark_carnival_affix_snapfire_scatterblast_level",12580,{"额外技能等级"})
group("龙炎饼干","hero","snapfire_firesnap_cookie","item_dark_carnival_affix_snapfire_firesnap_cookie_impact_damage_target_heal",12581,{"撞击伤害"})
group("龙炎饼干","hero","snapfire_firesnap_cookie","item_dark_carnival_affix_snapfire_firesnap_cookie_impact_radius",12582,{"撞击范围"})
group("龙炎饼干","hero","snapfire_firesnap_cookie","item_dark_carnival_affix_snapfire_firesnap_cookie_AbilityCooldown_AbilityManaCost",12583,{"冷却时间降低","魔法消耗降低"})
group("龙炎饼干","hero","snapfire_firesnap_cookie","item_dark_carnival_affix_snapfire_firesnap_cookie_level",12584,{"额外技能等级"})
group("霹雳铁手","hero","snapfire_lil_shredder","item_dark_carnival_affix_snapfire_lil_shredder_damage",12585,{"每次射击基础伤害","攻击伤害"})
group("霹雳铁手","hero","snapfire_lil_shredder","item_dark_carnival_affix_snapfire_lil_shredder_buffed_attacks",12586,{"攻击次数"})
group("霹雳铁手","hero","snapfire_lil_shredder","item_dark_carnival_affix_snapfire_lil_shredder_AbilityCooldown_AbilityManaCost",12587,{"冷却时间降低","魔法消耗降低"})
group("霹雳铁手","hero","snapfire_lil_shredder","item_dark_carnival_affix_snapfire_lil_shredder_level",12588,{"额外技能等级"})
group("蜥蜴绝吻","hero","snapfire_mortimer_kisses","item_dark_carnival_affix_snapfire_mortimer_kisses_damage_per_impact_burn_damage",12589,{"火团伤害","每秒烧灼"})
group("蜥蜴绝吻","hero","snapfire_mortimer_kisses","item_dark_carnival_affix_snapfire_mortimer_kisses_burn_ground_duration_impact_radius",12590,{"炎洼持续时间","冲击范围"})
group("蜥蜴绝吻","hero","snapfire_mortimer_kisses","item_dark_carnival_affix_snapfire_mortimer_kisses_projectile_count",12591,{"火团数量"})
group("蜥蜴绝吻","hero","snapfire_mortimer_kisses","item_dark_carnival_affix_snapfire_mortimer_kisses_AbilityCooldown_AbilityManaCost",12592,{"冷却时间降低","魔法消耗降低"})
group("蜥蜴绝吻","hero","snapfire_mortimer_kisses","item_dark_carnival_affix_snapfire_mortimer_kisses_level",12593,{"额外技能等级"})
group("天界箭袋","hero","mirana_celestial_quiver_dc","item_dark_carnival_affix_mirana_celestial_quiver_bonus_damage",12594,{"冷却时间降低","额外伤害"})
group("群星风暴","hero","mirana_starfall_dc","item_dark_carnival_affix_mirana_starfall_damage",12596,{"伤害"})
group("群星风暴","hero","mirana_starfall_dc","item_dark_carnival_affix_mirana_starfall_radius",12597,{"范围","二次星落范围"})
group("群星风暴","hero","mirana_starfall_dc","item_dark_carnival_affix_mirana_starfall_AbilityCooldown_AbilityManaCost",12598,{"冷却时间降低","魔法消耗降低"})
group("群星风暴","hero","mirana_starfall_dc","item_dark_carnival_affix_mirana_starfall_level",12599,{"额外技能等级"})
group("月神之箭","hero","mirana_arrow","item_dark_carnival_affix_mirana_arrow_arrow_bonus_damage",12600,{"最大额外伤害"})
group("月神之箭","hero","mirana_arrow","item_dark_carnival_affix_mirana_arrow_AbilityCooldown_AbilityManaCost",12601,{"冷却时间降低","魔法消耗降低"})
group("月神之箭","hero","mirana_arrow","item_dark_carnival_affix_mirana_arrow_level",12602,{"额外技能等级"})
group("跳跃","hero","mirana_leap","item_dark_carnival_affix_mirana_leap_additional_charges",12603,{"充能次数"})
group("跳跃","hero","mirana_leap","item_dark_carnival_affix_mirana_leap_speedbonus",12604,{"移动速度加成","攻击速度加成"})
group("跳跃","hero","mirana_leap","item_dark_carnival_affix_mirana_leap_level",12605,{"额外技能等级"})
group("太阳金辉","hero","mirana_solar_flare","item_dark_carnival_affix_mirana_solar_flare_max_attack_speed_increase_max_damage_increase",12606,{"最大攻击速度","最大伤害"})
group("太阳金辉","hero","mirana_solar_flare","item_dark_carnival_affix_mirana_solar_flare_duration",12607,{"总持续时间"})
group("太阳金辉","hero","mirana_solar_flare","item_dark_carnival_affix_mirana_solar_flare_AbilityCooldown_AbilityManaCost",12608,{"冷却时间降低","魔法消耗降低"})
group("太阳金辉","hero","mirana_solar_flare","item_dark_carnival_affix_mirana_solar_flare_level",12609,{"额外技能等级"})
group("慢热","hero","lina_slow_burn","item_dark_carnival_affix_lina_slow_burn_burn_damage_pct",12610,{"燃烧伤害"})
group("龙破斩","hero","lina_dragon_slave_dc","item_dark_carnival_affix_lina_dragon_slave_damage",12611,{"伤害"})
group("龙破斩","hero","lina_dragon_slave_dc","item_dark_carnival_affix_lina_dragon_slave_width",12612,{"宽度","末端宽度"})
group("龙破斩","hero","lina_dragon_slave_dc","item_dark_carnival_affix_lina_dragon_slave_AbilityCooldown_AbilityManaCost",12613,{"冷却时间降低","魔法消耗降低"})
group("龙破斩","hero","lina_dragon_slave_dc","item_dark_carnival_affix_lina_dragon_slave_level",12614,{"额外技能等级"})
group("光击阵","hero","lina_light_strike_array","item_dark_carnival_affix_lina_light_strike_array_damage",12615,{"伤害"})
group("光击阵","hero","lina_light_strike_array","item_dark_carnival_affix_lina_light_strike_array_aoe_stun_duration",12616,{"作用范围","眩晕时间"})
group("光击阵","hero","lina_light_strike_array","item_dark_carnival_affix_lina_light_strike_array_AbilityCooldown_AbilityManaCost",12617,{"冷却时间降低","魔法消耗降低"})
group("光击阵","hero","lina_light_strike_array","item_dark_carnival_affix_lina_light_strike_array_level",12618,{"额外技能等级"})
group("炽魂","hero","lina_fiery_soul","item_dark_carnival_affix_lina_fiery_soul_max_stacks",12619,{"最大叠加数"})
group("炽魂","hero","lina_fiery_soul","item_dark_carnival_affix_lina_fiery_soul_attack_speed_move_speed",12620,{"攻击速度提升","移动速度提升"})
group("炽魂","hero","lina_fiery_soul","item_dark_carnival_affix_lina_fiery_soul_level",12621,{"额外技能等级"})
group("神灭斩","hero","lina_laguna_blade","item_dark_carnival_affix_lina_laguna_blade_damage",12622,{"伤害"})
group("神灭斩","hero","lina_laguna_blade","item_dark_carnival_affix_lina_laguna_blade_AbilityCooldown_AbilityManaCost",12623,{"冷却时间降低","魔法消耗降低"})
group("神灭斩","hero","lina_laguna_blade","item_dark_carnival_affix_lina_laguna_blade_level",12624,{"额外技能等级"})
group("腾焰斗篷","hero","lina_flame_cloak","item_dark_carnival_affix_lina_flame_cloak_flame_cloak_duration",12625,{"持续时间"})
group("腾焰斗篷","hero","lina_flame_cloak","item_dark_carnival_affix_lina_flame_cloak_spell_amp_magic_resistance",12626,{"技能增强","魔法抗性"})
group("冰川护体","hero","crystal_maiden_glacial_guard","item_dark_carnival_affix_crystal_maiden_glacial_guard_mana_multiplier_barrier_duration",12627,{"魔法转为护盾"})
group("冰霜新星","hero","crystal_maiden_crystal_nova","item_dark_carnival_affix_crystal_maiden_crystal_nova_damage",12629,{"伤害"})
group("冰霜新星","hero","crystal_maiden_crystal_nova","item_dark_carnival_affix_crystal_maiden_crystal_nova_duration",12630,{"作用范围","移动速度减缓"})
group("冰霜新星","hero","crystal_maiden_crystal_nova","item_dark_carnival_affix_crystal_maiden_crystal_nova_AbilityCooldown_AbilityManaCost",12631,{"冷却时间降低","魔法消耗降低"})
group("冰霜新星","hero","crystal_maiden_crystal_nova","item_dark_carnival_affix_crystal_maiden_crystal_nova_level",12632,{"额外技能等级"})
group("冰封禁制","hero","crystal_maiden_frostbite_dc","item_dark_carnival_affix_crystal_maiden_frostbite_damage_per_second",12633,{"每秒伤害"})
group("冰封禁制","hero","crystal_maiden_frostbite_dc","item_dark_carnival_affix_crystal_maiden_frostbite_duration",12634,{"持续时间"})
group("冰封禁制","hero","crystal_maiden_frostbite_dc","item_dark_carnival_affix_crystal_maiden_frostbite_AbilityCooldown_AbilityManaCost",12635,{"冷却时间降低","魔法消耗降低"})
group("冰封禁制","hero","crystal_maiden_frostbite_dc","item_dark_carnival_affix_crystal_maiden_frostbite_level",12636,{"额外技能等级"})
group("奥术光环","hero","crystal_maiden_brilliance_aura_dc","item_dark_carnival_affix_crystal_maiden_brilliance_aura_mana_regen",12637,{"魔法恢复","魔法回复"})
group("奥术光环","hero","crystal_maiden_brilliance_aura_dc","item_dark_carnival_affix_crystal_maiden_brilliance_aura_AbilityCooldown_AbilityManaCost",12638,{"冷却时间降低"})
group("奥术光环","hero","crystal_maiden_brilliance_aura_dc","item_dark_carnival_affix_crystal_maiden_brilliance_aura_level",12639,{"额外技能等级"})
group("极寒领域","hero","crystal_maiden_freezing_field_dc","item_dark_carnival_affix_crystal_maiden_freezing_field_radius_slows",12640,{"范围","攻击速度降低","移动速度减缓"})
group("极寒领域","hero","crystal_maiden_freezing_field_dc","item_dark_carnival_affix_crystal_maiden_freezing_field_damage",12642,{"冰爆伤害","爆炸次数"})
group("极寒领域","hero","crystal_maiden_freezing_field_dc","item_dark_carnival_affix_crystal_maiden_freezing_field_AbilityCooldown_AbilityManaCost",12643,{"冷却时间降低","魔法消耗降低"})
group("极寒领域","hero","crystal_maiden_freezing_field_dc","item_dark_carnival_affix_crystal_maiden_freezing_field_level",12644,{"额外技能等级"})
group("基恩瞄准镜","hero","sniper_keen_scope","item_dark_carnival_affix_sniper_keen_scope_bonus_damage_for_range",12645,{"额外伤害"})
group("榴霰弹","hero","sniper_shrapnel","item_dark_carnival_affix_sniper_shrapnel_damage",12646,{"伤害"})
group("榴霰弹","hero","sniper_shrapnel","item_dark_carnival_affix_sniper_shrapnel_radius",12647,{"作用范围"})
group("榴霰弹","hero","sniper_shrapnel","item_dark_carnival_affix_sniper_shrapnel_AbilityChargeRestoreTime_AbilityManaCost",12648,{"充能时间降低","魔法消耗降低"})
group("榴霰弹","hero","sniper_shrapnel","item_dark_carnival_affix_sniper_shrapnel_level",12649,{"额外技能等级"})
group("爆头","hero","sniper_headshot_dc","item_dark_carnival_affix_sniper_headshot_damage_knockback_distance",12650,{"额外伤害","最远击退距离"})
group("爆头","hero","sniper_headshot_dc","item_dark_carnival_affix_sniper_headshot_proc_chance",12651,{"触发几率"})
group("爆头","hero","sniper_headshot_dc","item_dark_carnival_affix_sniper_headshot_level",12652,{"额外技能等级"})
group("瞄准","hero","sniper_take_aim_dc","item_dark_carnival_affix_sniper_take_aim_attack_range",12653,{"主动效果攻击距离加成","被动额外攻击距离"})
group("瞄准","hero","sniper_take_aim_dc","item_dark_carnival_affix_sniper_take_aim_duration",12654,{"持续时间"})
group("瞄准","hero","sniper_take_aim_dc","item_dark_carnival_affix_sniper_take_aim_level",12655,{"额外技能等级"})
group("暗杀","hero","sniper_assassinate_dc","item_dark_carnival_affix_sniper_assassinate_damage",12656,{"伤害"})
group("暗杀","hero","sniper_assassinate_dc","item_dark_carnival_affix_sniper_assassinate_AbilityCooldown_AbilityManaCost",12954,{"冷却时间降低","魔法消耗降低"})
group("震荡手雷","hero","sniper_concussive_grenade","item_dark_carnival_affix_sniper_concussive_grenade_damage_knockback_distance",12955,{"伤害","击退距离"})
group("震荡手雷","hero","sniper_concussive_grenade","item_dark_carnival_affix_sniper_concussive_grenade_radius_slow_debuff_duration",13009,{"作用范围","移动速度减缓","减速持续时间"})
group("暗杀","hero","sniper_assassinate_dc","item_dark_carnival_affix_sniper_assassinate_level",12659,{"额外技能等级"})
group("暴露疗法","hero","shredder_exposure_therapy","item_dark_carnival_affix_shredder_exposure_therapy_mana_restore",12660,{"魔法回复"})
group("死亡旋风","hero","shredder_whirling_death_dc","item_dark_carnival_affix_shredder_whirling_death_radius",12661,{"范围","每个击中单位提供属性"})
group("死亡旋风","hero","shredder_whirling_death_dc","item_dark_carnival_affix_shredder_whirling_death_damage_tree_damage_scale",12662,{"伤害","树倒额外伤害"})
group("死亡旋风","hero","shredder_whirling_death_dc","item_dark_carnival_affix_shredder_whirling_death_AbilityCooldown_AbilityManaCost",12663,{"冷却时间降低","魔法消耗降低"})
group("死亡旋风","hero","shredder_whirling_death_dc","item_dark_carnival_affix_shredder_whirling_death_level",12664,{"额外技能等级"})
group("伐木锯链","hero","shredder_timber_chain_dc","item_dark_carnival_affix_shredder_timber_chain_AbilityCastRange_speed",12665,{"施法距离","速度"})
group("伐木锯链","hero","shredder_timber_chain_dc","item_dark_carnival_affix_shredder_timber_chain_radius_damage",12666,{"范围","伤害"})
group("伐木锯链","hero","shredder_timber_chain_dc","item_dark_carnival_affix_shredder_timber_chain_AbilityCooldown_AbilityManaCost",12667,{"冷却时间降低","魔法消耗降低"})
group("伐木锯链","hero","shredder_timber_chain_dc","item_dark_carnival_affix_shredder_timber_chain_level",12668,{"额外技能等级"})
group("活性护甲","hero","shredder_reactive_armor_dc","item_dark_carnival_affix_shredder_reactive_armor_bonus_armor_bonus_hp_regen",12669,{"额外护甲","额外生命恢复"})
group("活性护甲","hero","shredder_reactive_armor_dc","item_dark_carnival_affix_shredder_reactive_armor_stack_limit",12670,{"最大叠加层数"})
group("活性护甲","hero","shredder_reactive_armor_dc","item_dark_carnival_affix_shredder_reactive_armor_stack_duration",12671,{"叠加效果持续时间"})
group("活性护甲","hero","shredder_reactive_armor_dc","item_dark_carnival_affix_shredder_reactive_armor_level",12672,{"额外技能等级"})
group("锯齿飞轮","hero","shredder_chakram","item_dark_carnival_affix_shredder_chakram_radius",12673,{"作用范围"})
group("锯齿飞轮","hero","shredder_chakram","item_dark_carnival_affix_shredder_chakram_damage",12674,{"飞行伤害","每秒造成伤害"})
group("锯齿飞轮","hero","shredder_chakram","item_dark_carnival_affix_shredder_chakram_level",12675,{"额外技能等级"})
group("喷火装置","hero","shredder_flamethrower","item_dark_carnival_affix_shredder_flamethrower_damage_per_second_width_length",12676,{"每秒伤害","宽度","距离"})
group("喷火装置","hero","shredder_flamethrower","item_dark_carnival_affix_shredder_flamethrower_duration",12677,{"持续时间"})
group("加力燃烧器","hero","gyrocopter_afterburner","item_dark_carnival_affix_gyrocopter_afterburner_bonus_movement_speed",12696,{"移动速度（英雄）","移动速度（非英雄）"})
group("火箭弹幕","hero","gyrocopter_rocket_barrage_dc","item_dark_carnival_affix_gyrocopter_rocket_barrage_radius",12697,{"范围"})
group("火箭弹幕","hero","gyrocopter_rocket_barrage_dc","item_dark_carnival_affix_gyrocopter_rocket_barrage_rockets_per_second",12698,{"每秒发射导弹数"})
group("火箭弹幕","hero","gyrocopter_rocket_barrage_dc","item_dark_carnival_affix_gyrocopter_rocket_barrage_AbilityCooldown_AbilityManaCost",12699,{"冷却时间降低","魔法消耗降低"})
group("火箭弹幕","hero","gyrocopter_rocket_barrage_dc","item_dark_carnival_affix_gyrocopter_rocket_barrage_level",12700,{"额外技能等级"})
group("追踪导弹","hero","gyrocopter_homing_missile_dc","item_dark_carnival_affix_gyrocopter_homing_missile_damage_amplification",12701,{"伤害加深","伤害加深持续时间"})
group("追踪导弹","hero","gyrocopter_homing_missile_dc","item_dark_carnival_affix_gyrocopter_homing_missile_damage",12702,{"伤害"})
group("追踪导弹","hero","gyrocopter_homing_missile_dc","item_dark_carnival_affix_gyrocopter_homing_missile_AbilityChargeRestoreTime_AbilityManaCost",12703,{"充能时间降低","魔法消耗降低"})
group("追踪导弹","hero","gyrocopter_homing_missile_dc","item_dark_carnival_affix_gyrocopter_homing_missile_level",12704,{"额外技能等级"})
group("高射火炮","hero","gyrocopter_flak_cannon","item_dark_carnival_affix_gyrocopter_flak_cannon_max_attacks",12705,{"最多攻击次数"})
group("高射火炮","hero","gyrocopter_flak_cannon","item_dark_carnival_affix_gyrocopter_flak_cannon_additional_targets",12706,{"额外目标数量"})
group("高射火炮","hero","gyrocopter_flak_cannon","item_dark_carnival_affix_gyrocopter_flak_cannon_AbilityCooldown_AbilityManaCost",12707,{"冷却时间降低","魔法消耗降低"})
group("高射火炮","hero","gyrocopter_flak_cannon","item_dark_carnival_affix_gyrocopter_flak_cannon_level",12708,{"额外技能等级"})
group("召唤飞弹","hero","gyrocopter_call_down","item_dark_carnival_affix_gyrocopter_call_down_radius_slow",12710,{"作用范围","导弹减速"})
group("召唤飞弹","hero","gyrocopter_call_down","item_dark_carnival_affix_gyrocopter_call_down_total_strikes",12711,{"打击次数","导弹伤害"})
group("召唤飞弹","hero","gyrocopter_call_down","item_dark_carnival_affix_gyrocopter_call_down_AbilityCooldown_AbilityManaCost",12712,{"冷却时间降低","魔法消耗降低"})
group("召唤飞弹","hero","gyrocopter_call_down","item_dark_carnival_affix_gyrocopter_call_down_level",12713,{"额外技能等级"})
group("侧翼机枪","hero","gyrocopter_side_gunner_spawn_ability_dc","item_dark_carnival_affix_gyrocopter_side_gunner_spawn_ability_dc_num_sidegunners",12880,{"侧翼机枪数量"})
group("侧翼机枪","hero","gyrocopter_side_gunner_spawn_ability_dc","item_dark_carnival_affix_gyrocopter_side_gunner_spawn_ability_dc_sidegunner_fire_rate",12892,{"攻击间隔"})
group("战斗姿态","hero","troll_warlord_switch_stance","item_dark_carnival_affix_troll_warlord_switch_stance_armor_per_interval",12714,{"每30攻击速度提供护甲"})
group("旋风飞斧（远程）","hero","troll_warlord_whirling_axes_ranged","item_dark_carnival_affix_troll_warlord_whirling_axes_damage",12715,{"飞斧伤害"})
group("旋风飞斧（近战）","hero","troll_warlord_whirling_axes_melee","item_dark_carnival_affix_troll_warlord_whirling_axes_damage",12715,{"伤害"})
group("旋风飞斧（远程）","hero","troll_warlord_whirling_axes_ranged","item_dark_carnival_affix_troll_warlord_whirling_axes_range_radius",12716,{"距离","减速持续时间"})
group("旋风飞斧（近战）","hero","troll_warlord_whirling_axes_melee","item_dark_carnival_affix_troll_warlord_whirling_axes_range_radius",12716,{"作用范围","攻击落空持续时间"})
group("旋风飞斧（远程）","hero","troll_warlord_whirling_axes_ranged","item_dark_carnival_affix_troll_warlord_whirling_axes_AbilityCooldown_AbilityManaCost",12718,{"冷却时间降低","魔法消耗降低"})
group("旋风飞斧（近战）","hero","troll_warlord_whirling_axes_melee","item_dark_carnival_affix_troll_warlord_whirling_axes_AbilityCooldown_AbilityManaCost",12718,{"冷却时间降低","魔法消耗降低"})
group("旋风飞斧（远程）","hero","troll_warlord_whirling_axes_ranged","item_dark_carnival_affix_troll_warlord_whirling_axes_level",12719,{"额外技能等级"})
group("旋风飞斧（近战）","hero","troll_warlord_whirling_axes_melee","item_dark_carnival_affix_troll_warlord_whirling_axes_level",12719,{"额外技能等级"})
group("热血战魂","hero","troll_warlord_fervor","item_dark_carnival_affix_troll_warlord_fervor_max_stacks",12720,{"最大叠加层数"})
group("热血战魂","hero","troll_warlord_fervor","item_dark_carnival_affix_troll_warlord_fervor_attack_speed",12721,{"每层效果攻速加成"})
group("热血战魂","hero","troll_warlord_fervor","item_dark_carnival_affix_troll_warlord_fervor_level",12722,{"额外技能等级"})
group("狂战士之怒","hero","troll_warlord_berserkers_rage","item_dark_carnival_affix_troll_warlord_berserkers_rage_chance",12723,{"诱捕概率","残废几率","诱捕持续时间","残废持续时间"})
group("狂战士之怒","hero","troll_warlord_berserkers_rage","item_dark_carnival_affix_troll_warlord_berserkers_rage_maim",12725,{"残废伤害","残废攻击速度降低","残废移动速度减缓"})
group("狂战士之怒","hero","troll_warlord_berserkers_rage","item_dark_carnival_affix_troll_warlord_berserkers_rage_bonus_move_speed",12726,{"移动速度加成"})
group("狂战士之怒","hero","troll_warlord_berserkers_rage","item_dark_carnival_affix_troll_warlord_berserkers_rage_level",12727,{"额外技能等级"})
group("战斗专注","hero","troll_warlord_battle_trance","item_dark_carnival_affix_troll_warlord_battle_trance_trance_duration",12728,{"专注持续时间"})
group("战斗专注","hero","troll_warlord_battle_trance","item_dark_carnival_affix_troll_warlord_battle_trance_lifesteal",12729,{"吸血"})
group("战斗专注","hero","troll_warlord_battle_trance","item_dark_carnival_affix_troll_warlord_battle_trance_attack_speed",12730,{"攻击速度"})
group("战斗专注","hero","troll_warlord_battle_trance","item_dark_carnival_affix_troll_warlord_battle_trance_AbilityCooldown_AbilityManaCost",12731,{"冷却时间降低","魔法消耗降低"})
group("战斗专注","hero","troll_warlord_battle_trance","item_dark_carnival_affix_troll_warlord_battle_trance_level",12732,{"额外技能等级"})
group("统帅朗姆酒","hero","kunkka_admirals_rum","item_dark_carnival_affix_kunkka_admirals_rum_ghostship_absorb_AbilityCooldown",12733,{"延后结算伤害","冷却时间降低"})
group("洪流","hero","kunkka_torrent","item_dark_carnival_affix_kunkka_torrent_torrent_damage",12734,{"伤害"})
group("洪流","hero","kunkka_torrent","item_dark_carnival_affix_kunkka_torrent_radius_movespeed_bonus",12735,{"作用范围","移速减缓"})
group("洪流","hero","kunkka_torrent","item_dark_carnival_affix_kunkka_torrent_AbilityCooldown_AbilityManaCost",12736,{"冷却时间降低","魔法消耗降低"})
group("洪流","hero","kunkka_torrent","item_dark_carnival_affix_kunkka_torrent_level",12737,{"额外技能等级"})
group("潮汐使者","hero","kunkka_tidebringer","item_dark_carnival_affix_kunkka_tidebringer_damage_bonus_cleave_damage",12738,{"攻击力加成","分裂伤害"})
group("潮汐使者","hero","kunkka_tidebringer","item_dark_carnival_affix_kunkka_tidebringer_cleave_distance",12739,{"分裂距离"})
group("潮汐使者","hero","kunkka_tidebringer","item_dark_carnival_affix_kunkka_tidebringer_AbilityCooldown",12740,{"冷却时间降低"})
group("潮汐使者","hero","kunkka_tidebringer","item_dark_carnival_affix_kunkka_tidebringer_level",12741,{"额外技能等级"})
group("X标记","hero","kunkka_x_marks_the_spot_dc","item_dark_carnival_affix_kunkka_x_marks_the_spot_level",12742,{"额外技能等级"})
group("X标记","hero","kunkka_x_marks_the_spot_dc","item_dark_carnival_affix_kunkka_x_marks_the_spot_return_damage",12743,{"返回伤害"})
group("X标记","hero","kunkka_x_marks_the_spot_dc","item_dark_carnival_affix_kunkka_x_marks_the_spot_ally_ms_armor",12744,{"移动速度加成","护甲加成"})
group("幽灵船","hero","kunkka_ghostship","item_dark_carnival_affix_kunkka_ghostship_AbilityDamage",12745,{"伤害"})
group("幽灵船","hero","kunkka_ghostship","item_dark_carnival_affix_kunkka_ghostship_width_stun_duration",12746,{"作用宽度","眩晕时间"})
group("幽灵船","hero","kunkka_ghostship","item_dark_carnival_affix_kunkka_ghostship_AbilityCooldown_AbilityManaCost",12747,{"冷却时间降低","魔法消耗降低"})
group("幽灵船","hero","kunkka_ghostship","item_dark_carnival_affix_kunkka_ghostship_level",12748,{"额外技能等级"})
group("潮汐波","hero","kunkka_tidal_wave","item_dark_carnival_affix_kunkka_tidal_wave_damage",12749,{"伤害"})
group("潮汐波","hero","kunkka_tidal_wave","item_dark_carnival_affix_kunkka_tidal_wave_radius_duration",12750,{"作用范围","拖拽持续时间"})
group("幽灵船","hero","kunkka_ghostship","item_dark_carnival_affix_kunkka_ghostship_fleet_count",12751,{"额外舰船数量"})
group("幽灵船","hero","kunkka_ghostship","item_dark_carnival_affix_kunkka_ghostship_cannon_ball_damage_pct",12753,{"炮弹伤害","炮弹波数"})
group("才思敏捷","hero","dark_seer_aggrandize","item_dark_carnival_affix_dark_seer_aggrandize_int_to_damage",12754,{"每点智力攻击速度"})
group("真空","hero","dark_seer_vacuum_dc","item_dark_carnival_affix_dark_seer_vacuum_dc_radius",12755,{"范围"})
group("真空","hero","dark_seer_vacuum_dc","item_dark_carnival_affix_dark_seer_vacuum_dc_damage",12756,{"伤害"})
group("真空","hero","dark_seer_vacuum_dc","item_dark_carnival_affix_dark_seer_vacuum_dc_AbilityCooldown_AbilityManaCost",12757,{"冷却时间降低","魔法消耗降低"})
group("真空","hero","dark_seer_vacuum_dc","item_dark_carnival_affix_dark_seer_vacuum_dc_level",12758,{"额外技能等级"})
group("离子外壳","hero","dark_seer_ion_shell","item_dark_carnival_affix_dark_seer_ion_shell_radius",12759,{"作用范围"})
group("离子外壳","hero","dark_seer_ion_shell","item_dark_carnival_affix_dark_seer_ion_shell_damage_per_second",12760,{"每秒伤害"})
group("离子外壳","hero","dark_seer_ion_shell","item_dark_carnival_affix_dark_seer_ion_shell_AbilityCooldown_AbilityManaCost",12762,{"冷却时间降低","魔法消耗降低"})
group("离子外壳","hero","dark_seer_ion_shell","item_dark_carnival_affix_dark_seer_ion_shell_level",12763,{"额外技能等级"})
group("奔腾不息","hero","dark_seer_surge_dc","item_dark_carnival_affix_dark_seer_surge_duration",12764,{"持续时间"})
group("奔腾不息","hero","dark_seer_surge_dc","item_dark_carnival_affix_dark_seer_surge_speed_boost",12765,{"移动速度加成"})
group("奔腾不息","hero","dark_seer_surge_dc","item_dark_carnival_affix_dark_seer_surge_AbilityCooldown_AbilityManaCost",12766,{"冷却时间降低","魔法消耗降低"})
group("奔腾不息","hero","dark_seer_surge_dc","item_dark_carnival_affix_dark_seer_surge_level",12767,{"额外技能等级"})
group("复制之墙","hero","dark_seer_wall_of_replica_dc","item_dark_carnival_affix_dark_seer_wall_of_replica_dc_duration",12768,{"幻象伤害","复制体攻击力","墙体持续时间"})
group("复制之墙","hero","dark_seer_wall_of_replica_dc","item_dark_carnival_affix_dark_seer_wall_of_replica_dc_wall_damage_slow_duration",12770,{"伤害","减速持续时间"})
group("复制之墙","hero","dark_seer_wall_of_replica_dc","item_dark_carnival_affix_dark_seer_wall_of_replica_dc_AbilityCooldown_AbilityManaCost",12771,{"冷却时间降低","魔法消耗降低"})
group("复制之墙","hero","dark_seer_wall_of_replica_dc","item_dark_carnival_affix_dark_seer_wall_of_replica_dc_level",12772,{"额外技能等级"})
group("奔腾不息","hero","dark_seer_surge_dc","item_dark_carnival_affix_dark_seer_surge_trail_radius_trail_move_slow",12773,{"路径作用范围","路径减速"})
group("奔腾不息","hero","dark_seer_surge_dc","item_dark_carnival_affix_dark_seer_surge_trail_damage",12774,{"路径每秒伤害"})
group("普通一拳","hero","dark_seer_normal_punch_dc","item_dark_carnival_affix_dark_seer_normal_punch_dc_max_damage",12775,{"伤害上限"})
group("普通一拳","hero","dark_seer_normal_punch_dc","item_dark_carnival_affix_dark_seer_normal_punch_dc_max_stun_knockback_distance",12776,{"最大眩晕时间","最远击退距离"})
group("一人之军","hero","axe_one_man_army_dc","item_dark_carnival_affix_axe_one_man_army_armor_pct_as_strength",12777,{"护甲转为力量"})
group("狂战士之吼","hero","axe_berserkers_call_dc","item_dark_carnival_affix_axe_berserkers_call_radius",12778,{"护甲提升","额外攻击速度"})
group("狂战士之吼","hero","axe_berserkers_call_dc","item_dark_carnival_affix_axe_berserkers_call_bonus_armor",12780,{"范围","持续时间"})
group("狂战士之吼","hero","axe_berserkers_call_dc","item_dark_carnival_affix_axe_berserkers_call_AbilityCooldown_AbilityManaCost",12781,{"冷却时间降低","魔法消耗降低"})
group("狂战士之吼","hero","axe_berserkers_call_dc","item_dark_carnival_affix_axe_berserkers_call_level",12782,{"额外技能等级"})
group("战斗饥渴","hero","axe_battle_hunger_dc","item_dark_carnival_affix_axe_battle_hunger_dc_duration",12783,{"持续时间"})
group("战斗饥渴","hero","axe_battle_hunger_dc","item_dark_carnival_affix_axe_battle_hunger_dc_lifesteal_percent",12785,{"吸血","每秒治疗"})
group("战斗饥渴","hero","axe_battle_hunger_dc","item_dark_carnival_affix_axe_battle_hunger_dc_AbilityCooldown_AbilityManaCost",12786,{"冷却时间降低","魔法消耗降低"})
group("战斗饥渴","hero","axe_battle_hunger_dc","item_dark_carnival_affix_axe_battle_hunger_dc_level",12787,{"额外技能等级"})
group("反击螺旋","hero","axe_counter_helix_dc","item_dark_carnival_affix_axe_counter_helix_dc_damage",12788,{"伤害"})
group("反击螺旋","hero","axe_counter_helix_dc","item_dark_carnival_affix_axe_counter_helix_dc_radius",12789,{"范围"})
group("反击螺旋","hero","axe_counter_helix_dc","item_dark_carnival_affix_axe_counter_helix_dc_level",12790,{"额外技能等级"})
group("淘汰之刃","hero","axe_culling_blade_dc","item_dark_carnival_affix_axe_culling_blade_dc_leap_distance",12791,{"跳跃距离","施法距离"})
group("淘汰之刃","hero","axe_culling_blade_dc","item_dark_carnival_affix_axe_culling_blade_dc_damage",12792,{"伤害"})
group("淘汰之刃","hero","axe_culling_blade_dc","item_dark_carnival_affix_axe_culling_blade_dc_speed_bonus_speed_duration",12793,{"速度提升","加速持续时间"})
group("淘汰之刃","hero","axe_culling_blade_dc","item_dark_carnival_affix_axe_culling_blade_dc_level",12794,{"额外技能等级"})
group("反击螺旋","hero","axe_counter_helix_dc","item_dark_carnival_affix_axe_counter_helix_dc_damage_reduction",12795,{"攻击伤害降低"})
group("内在优势","hero","void_spirit_intrinsic_edge_dc","item_dark_carnival_affix_void_spirit_intrinsic_edge_dc_stat_bonus",12796,{"次级属性加成","属性伤害加成"})
group("残阴","hero","void_spirit_aether_remnant_dc","item_dark_carnival_affix_void_spirit_aether_remnant_dc_impact_damage",12797,{"伤害"})
group("残阴","hero","void_spirit_aether_remnant_dc","item_dark_carnival_affix_void_spirit_aether_remnant_dc_pull_duration",12798,{"牵引持续时间","观察距离","观察范围"})
group("残阴","hero","void_spirit_aether_remnant_dc","item_dark_carnival_affix_void_spirit_aether_remnant_dc_AbilityCooldown_AbilityManaCost",12799,{"冷却时间降低","魔法消耗降低"})
group("残阴","hero","void_spirit_aether_remnant_dc","item_dark_carnival_affix_void_spirit_aether_remnant_dc_level",12800,{"额外技能等级"})
group("异化","hero","void_spirit_dissimilate","item_dark_carnival_affix_void_spirit_dissimilate_damage",12801,{"伤害"})
group("异化","hero","void_spirit_dissimilate","item_dark_carnival_affix_void_spirit_dissimilate_AbilityCooldown_AbilityManaCost",12802,{"冷却时间降低","魔法消耗降低"})
group("异化","hero","void_spirit_dissimilate","item_dark_carnival_affix_void_spirit_dissimilate_level",12803,{"额外技能等级"})
group("共鸣脉冲","hero","void_spirit_resonant_pulse_dc","item_dark_carnival_affix_void_spirit_resonant_pulse_dc_damage",12804,{"伤害"})
group("共鸣脉冲","hero","void_spirit_resonant_pulse_dc","item_dark_carnival_affix_void_spirit_resonant_pulse_dc_barrier",12805,{"基础伤害护盾","每个击中队长提供护盾","每个击中单位提供护盾"})
group("共鸣脉冲","hero","void_spirit_resonant_pulse_dc","item_dark_carnival_affix_void_spirit_resonant_pulse_dc_AbilityCooldown_AbilityManaCost",12806,{"冷却时间降低","魔法消耗降低"})
group("共鸣脉冲","hero","void_spirit_resonant_pulse_dc","item_dark_carnival_affix_void_spirit_resonant_pulse_dc_level",12807,{"额外技能等级"})
group("共鸣脉冲","hero","void_spirit_resonant_pulse_dc","item_dark_carnival_affix_void_spirit_resonant_pulse_dc_scepter_mark_pct",12176,{"印记威力"})
group("共鸣脉冲","hero","void_spirit_resonant_pulse_dc","item_dark_carnival_affix_void_spirit_resonant_pulse_dc_max_charges",12177,{"最大能量点数"})
group("太虚之径","hero","void_spirit_astral_step","item_dark_carnival_affix_void_spirit_astral_step_max_travel_distance",12808,{"距离","额外物品威力"})
group("太虚之径","hero","void_spirit_astral_step","item_dark_carnival_affix_void_spirit_astral_step_pop_damage_movement_slow",12809,{"太虚印记伤害","移动速度减缓"})
group("太虚之径","hero","void_spirit_astral_step","item_dark_carnival_affix_void_spirit_astral_step_AbilityChargeRestoreTime_AbilityManaCost",12810,{"充能时间降低","魔法消耗降低"})
group("太虚之径","hero","void_spirit_astral_step","item_dark_carnival_affix_void_spirit_astral_step_level",12811,{"额外技能等级"})
group("冰","hero","invoker_quas","item_dark_carnival_affix_invoker_quas_level",12812,{"额外技能等级"})
group("雷","hero","invoker_wex","item_dark_carnival_affix_invoker_wex_level",12813,{"额外技能等级"})
group("火","hero","invoker_exort","item_dark_carnival_affix_invoker_exort_level",12814,{"额外技能等级"})
group("急速冷却","hero","invoker_cold_snap_dc","item_dark_carnival_affix_invoker_cold_snap_dc_AbilityCooldown_AbilityManaCost",12815,{"冷却时间降低","魔法消耗降低"})
group("急速冷却","hero","invoker_cold_snap_dc","item_dark_carnival_affix_invoker_cold_snap_dc_freeze_damage_duration",12816,{"冷却伤害（冰）","急速冷却持续时间（冰）"})
group("幽灵漫步","hero","invoker_ghost_walk","item_dark_carnival_affix_invoker_ghost_walk_AbilityCooldown_AbilityManaCost",12817,{"冷却时间降低","魔法消耗降低"})
group("幽灵漫步","hero","invoker_ghost_walk","item_dark_carnival_affix_invoker_ghost_walk_self_slow_health_regen",12818,{"自身速度变化（雷）","生命恢复（冰）"})
group("飓风","hero","invoker_tornado_dc","item_dark_carnival_affix_invoker_tornado_dc_AbilityCooldown_AbilityManaCost",12819,{"冷却时间降低","魔法消耗降低"})
group("飓风","hero","invoker_tornado_dc","item_dark_carnival_affix_invoker_tornado_dc_base_damage_travel_distance",12820,{"基础伤害","行进距离（雷）"})
group("电磁脉冲","hero","invoker_emp_dc","item_dark_carnival_affix_invoker_emp_dc_AbilityCooldown_AbilityManaCost",12821,{"冷却时间降低","魔法消耗降低"})
group("电磁脉冲","hero","invoker_emp_dc","item_dark_carnival_affix_invoker_emp_dc_mana_restore_damage",12822,{"每个击中单位恢复魔法","每个击中队长恢复魔法","伤害（雷）"})
group("电磁脉冲","hero","invoker_emp_dc","item_dark_carnival_affix_invoker_emp_dc_area_of_effect",12823,{"范围"})
group("灵动迅捷","hero","invoker_alacrity","item_dark_carnival_affix_invoker_alacrity_AbilityCooldown_AbilityManaCost",12824,{"冷却时间降低","魔法消耗降低"})
group("灵动迅捷","hero","invoker_alacrity","item_dark_carnival_affix_invoker_alacrity_bonus_attack_speed_duration",12825,{"攻击速度提升（雷）","攻击力提升（火）","持续时间"})
group("混沌陨石","hero","invoker_chaos_meteor_dc","item_dark_carnival_affix_invoker_chaos_meteor_AbilityCooldown_AbilityManaCost",12826,{"冷却时间降低","魔法消耗降低"})
group("混沌陨石","hero","invoker_chaos_meteor_dc","item_dark_carnival_affix_invoker_chaos_meteor_burn_dps_travel_distance",12827,{"撞击伤害（火）","每秒烧灼伤害（火）","滚动距离（雷）"})
group("阳炎冲击","hero","invoker_sun_strike_dc","item_dark_carnival_affix_invoker_sun_strike_dc_AbilityCooldown_AbilityManaCost",12828,{"冷却时间降低","魔法消耗降低"})
group("阳炎冲击","hero","invoker_sun_strike_dc","item_dark_carnival_affix_invoker_sun_strike_dc_area_of_effect_damage",12829,{"范围","伤害（火）"})
group("熔炉精灵","hero","invoker_forge_spirit","item_dark_carnival_affix_invoker_forge_spirit_AbilityCooldown_AbilityManaCost",12830,{"冷却时间降低","魔法消耗降低"})
group("熔炉精灵","hero","invoker_forge_spirit","item_dark_carnival_affix_invoker_forge_spirit_spirit_damage_spirit_hp",12831,{"攻击力（火）","生命值（冰）"})
group("熔炉精灵","hero","invoker_forge_spirit","item_dark_carnival_affix_invoker_forge_spirit_spirit_count",13498,{"精灵数量（冰）","精灵数量（火）"})
group("寒冰之墙","hero","invoker_ice_wall","item_dark_carnival_affix_invoker_ice_wall_AbilityCooldown_AbilityManaCost",12832,{"冷却时间降低","魔法消耗降低"})
group("寒冰之墙","hero","invoker_ice_wall","item_dark_carnival_affix_invoker_ice_wall_damage_per_second_duration",12833,{"每秒伤害（火）","持续时间（冰）"})
group("超震声波","hero","invoker_deafening_blast","item_dark_carnival_affix_invoker_deafening_blast_AbilityCooldown_AbilityManaCost",12834,{"冷却时间降低","魔法消耗降低"})
group("超震声波","hero","invoker_deafening_blast","item_dark_carnival_affix_invoker_deafening_blast_damage_knockback_duration",12835,{"伤害（火）","击退持续时间（冰）"})
group("过肩摔","hero","marci_grapple_dc","item_dark_carnival_affix_marci_grapple_impact_damage",12855,{"冲击伤害"})
group("过肩摔","hero","marci_grapple_dc","item_dark_carnival_affix_marci_grapple_debuff_duration_movement_slow_pct_landing_radius",12856,{"减速持续时间","移动速度降低","范围"})
group("过肩摔","hero","marci_grapple_dc","item_dark_carnival_affix_marci_grapple_AbilityCooldown_AbilityManaCost",12857,{"冷却时间降低","魔法消耗降低"})
group("过肩摔","hero","marci_grapple_dc","item_dark_carnival_affix_marci_grapple_level",12858,{"额外技能等级"})
group("回身踢","hero","marci_companion_run","item_dark_carnival_affix_marci_companion_run_impact_damage_debuff_duration",13010,{"撞击伤害","眩晕时间"})
group("回身踢","hero","marci_companion_run","item_dark_carnival_affix_marci_companion_run_AbilityCastRange",12860,{"施法距离","施法 / 跳跃距离"})
group("回身踢","hero","marci_companion_run","item_dark_carnival_affix_marci_companion_run_AbilityCooldown_AbilityManaCost",12862,{"冷却时间降低","魔法消耗降低"})
group("回身踢","hero","marci_companion_run","item_dark_carnival_affix_marci_companion_run_level",12863,{"额外技能等级"})
group("护卫术","hero","marci_bodyguard_dc","item_dark_carnival_affix_marci_bodyguard_lifesteal_pct",12864,{"吸血"})
group("护卫术","hero","marci_bodyguard_dc","item_dark_carnival_affix_marci_bodyguard_bonus_damage",12865,{"攻击力加成"})
group("护卫术","hero","marci_bodyguard_dc","item_dark_carnival_affix_marci_bodyguard_shared_barrier_duration",12866,{"共用护盾数值","持续时间"})
group("护卫术","hero","marci_bodyguard_dc","item_dark_carnival_affix_marci_bodyguard_level",12867,{"额外技能等级"})
group("怒拳破","hero","marci_unleash","item_dark_carnival_affix_marci_unleash_duration_charges_per_flurry",13013,{"持续时间","单次连技出拳次数"})
group("怒拳破","hero","marci_unleash","item_dark_carnival_affix_marci_unleash_pulse_radius_pulse_damage",12870,{"脉冲作用范围","脉冲伤害"})
group("怒拳破","hero","marci_unleash","item_dark_carnival_affix_marci_unleash_AbilityCooldown_AbilityManaCost",12871,{"冷却时间降低","魔法消耗降低"})
group("怒拳破","hero","marci_unleash","item_dark_carnival_affix_marci_unleash_level",12872,{"额外技能等级"})
group("特快专递","hero","marci_special_delivery_dc","item_dark_carnival_affix_marci_special_delivery_dc_radius_damage",13012,{"范围","伤害"})
group("神符灌注","hero","arc_warden_summon_runes_dc","item_dark_carnival_affix_arc_warden_summon_runes_dc_rune_duration",13185,{"神符增益持续时间"})
group("神符灌注","hero","arc_warden_summon_runes_dc","item_dark_carnival_affix_arc_warden_summon_runes_dc_num_runes",13246,{"神符数量"})
group("乱流","hero","arc_warden_flux_dc","item_dark_carnival_affix_arc_warden_flux_dc_duration",13219,{"持续时间"})
group("乱流","hero","arc_warden_flux_dc","item_dark_carnival_affix_arc_warden_flux_dc_damage_per_second",13220,{"每秒伤害/治疗"})
group("乱流","hero","arc_warden_flux_dc","item_dark_carnival_affix_arc_warden_flux_dc_AbilityCooldown_AbilityManaCost",13221,{"冷却时间降低","魔法消耗降低"})
group("乱流","hero","arc_warden_flux_dc","item_dark_carnival_affix_arc_warden_flux_dc_level",13222,{"额外技能等级"})
group("磁场","hero","arc_warden_magnetic_field_dc","item_dark_carnival_affix_arc_warden_magnetic_field_dc_attack_speed_bonus",13223,{"攻击速度加成"})
group("磁场","hero","arc_warden_magnetic_field_dc","item_dark_carnival_affix_arc_warden_magnetic_field_dc_radius",13224,{"范围","持续时间"})
group("磁场","hero","arc_warden_magnetic_field_dc","item_dark_carnival_affix_arc_warden_magnetic_field_dc_AbilityCooldown_AbilityManaCost",13225,{"冷却时间降低","魔法消耗降低"})
group("磁场","hero","arc_warden_magnetic_field_dc","item_dark_carnival_affix_arc_warden_magnetic_field_dc_level",13226,{"额外技能等级"})
group("闪光幽魂","hero","arc_warden_spark_wraith_dc","item_dark_carnival_affix_arc_warden_spark_wraith_dc_spark_damage_base",13227,{"额外伤害"})
group("闪光幽魂","hero","arc_warden_spark_wraith_dc","item_dark_carnival_affix_arc_warden_spark_wraith_dc_damage_radius",13228,{"幽魂攻击作用范围","搜寻范围"})
group("闪光幽魂","hero","arc_warden_spark_wraith_dc","item_dark_carnival_affix_arc_warden_spark_wraith_dc_AbilityCooldown_AbilityManaCost",13229,{"冷却时间降低","魔法消耗降低","减速持续时间"})
group("闪光幽魂","hero","arc_warden_spark_wraith_dc","item_dark_carnival_affix_arc_warden_spark_wraith_dc_level",13230,{"额外技能等级"})
group("闪光幽魂","hero","arc_warden_spark_wraith_dc","item_dark_carnival_affix_arc_warden_spark_wraith_dc_maximum_targets",13234,{"幽魂总数"})
group("风暴双雄","hero","arc_warden_tempest_double_dc","item_dark_carnival_affix_arc_warden_tempest_double_dc_duration",13231,{"持续时间"})
group("风暴双雄","hero","arc_warden_tempest_double_dc","item_dark_carnival_affix_arc_warden_tempest_double_dc_AbilityCooldown_AbilityCastRange",13232,{"冷却时间降低","施法距离"})
group("剧毒之触","hero","dazzle_poison_touch","item_dark_carnival_affix_dazzle_poison_touch_targets",13045,{"目标数"})
group("剧毒之触","hero","dazzle_poison_touch","item_dark_carnival_affix_dazzle_poison_touch_damage",13046,{"每秒伤害"})
group("剧毒之触","hero","dazzle_poison_touch","item_dark_carnival_affix_dazzle_poison_touch_AbilityCooldown_AbilityManaCost",13048,{"冷却时间降低","魔法消耗降低"})
group("剧毒之触","hero","dazzle_poison_touch","item_dark_carnival_affix_dazzle_poison_touch_level",13082,{"额外技能等级"})
group("薄葬","hero","dazzle_shallow_grave","item_dark_carnival_affix_dazzle_shallow_grave_duration",13106,{"持续时间"})
group("薄葬","hero","dazzle_shallow_grave","item_dark_carnival_affix_dazzle_shallow_grave_heal_amplify",13107,{"每缺失10%生命增强治疗"})
group("薄葬","hero","dazzle_shallow_grave","item_dark_carnival_affix_dazzle_shallow_grave_AbilityCooldown_AbilityManaCost",13108,{"冷却时间降低","魔法消耗降低"})
group("薄葬","hero","dazzle_shallow_grave","item_dark_carnival_affix_dazzle_shallow_grave_level",13109,{"额外技能等级"})
group("暗影波","hero","dazzle_shadow_wave_dc","item_dark_carnival_affix_dazzle_shadow_wave_damage",13110,{"伤害"})
group("暗影波","hero","dazzle_shadow_wave_dc","item_dark_carnival_affix_dazzle_shadow_wave_max_targets",13111,{"最大目标数","最大治疗目标数"})
group("暗影波","hero","dazzle_shadow_wave_dc","item_dark_carnival_affix_dazzle_shadow_wave_AbilityCooldown_AbilityManaCost",13112,{"冷却时间降低","魔法消耗降低"})
group("暗影波","hero","dazzle_shadow_wave_dc","item_dark_carnival_affix_dazzle_shadow_wave_level",13113,{"额外技能等级"})
group("虚无投影","hero","dazzle_nothl_projection_dc","item_dark_carnival_affix_dazzle_nothl_projection_AbilityCastRange_leash_start",13135,{"施法距离"})
group("虚无投影","hero","dazzle_nothl_projection_dc","item_dark_carnival_affix_dazzle_nothl_projection_max_duration",13136,{"最大持续时间"})
group("虚无投影","hero","dazzle_nothl_projection_dc","item_dark_carnival_affix_dazzle_nothl_projection_AbilityCooldown_AbilityManaCost",13137,{"冷却时间降低","魔法消耗降低"})
group("虚无投影","hero","dazzle_nothl_projection_dc","item_dark_carnival_affix_dazzle_nothl_projection_level",13138,{"额外技能等级"})
group("编织","hero","dazzle_innate_weave","item_dark_carnival_affix_dazzle_innate_weave_armor_change",13212,{"每次叠加改变护甲"})
group("暗影冲刺","hero","spirit_breaker_charge_of_darkness_dc","item_dark_carnival_affix_spirit_breaker_charge_of_darkness_movement_speed",13139,{"冲刺移速加成"})
group("暗影冲刺","hero","spirit_breaker_charge_of_darkness_dc","item_dark_carnival_affix_spirit_breaker_charge_of_darkness_AbilityCooldown_AbilityManaCost",13140,{"冷却时间降低","魔法消耗降低"})
group("暗影冲刺","hero","spirit_breaker_charge_of_darkness_dc","item_dark_carnival_affix_spirit_breaker_charge_of_darkness_level",13141,{"额外技能等级"})
group("威吓","hero","spirit_breaker_bulldoze","item_dark_carnival_affix_spirit_breaker_bulldoze_movement_speed",13142,{"移动速度提升"})
group("威吓","hero","spirit_breaker_bulldoze","item_dark_carnival_affix_spirit_breaker_bulldoze_duration",13143,{"持续时间"})
group("威吓","hero","spirit_breaker_bulldoze","item_dark_carnival_affix_spirit_breaker_bulldoze_AbilityCooldown_AbilityManaCost",13144,{"冷却时间降低","魔法消耗降低"})
group("威吓","hero","spirit_breaker_bulldoze","item_dark_carnival_affix_spirit_breaker_bulldoze_level",13145,{"额外技能等级"})
group("巨力重击","hero","spirit_breaker_greater_bash_dc","item_dark_carnival_affix_spirit_breaker_greater_bash_chance_pct",13146,{"重击概率"})
group("巨力重击","hero","spirit_breaker_greater_bash_dc","item_dark_carnival_affix_spirit_breaker_greater_bash_damage",13147,{"移动速度转为伤害"})
group("巨力重击","hero","spirit_breaker_greater_bash_dc","item_dark_carnival_affix_spirit_breaker_greater_bash_level",13148,{"额外技能等级"})
group("巨力重击","hero","spirit_breaker_greater_bash_dc","item_dark_carnival_affix_spirit_breaker_greater_bash_debuff_immune_bonus_damage_pct",13418,{"对减益免疫的额外伤害"})
group("幽冥一击","hero","spirit_breaker_nether_strike_dc","item_dark_carnival_affix_spirit_breaker_nether_strike_AbilityCastRange",13149,{"施法距离"})
group("幽冥一击","hero","spirit_breaker_nether_strike_dc","item_dark_carnival_affix_spirit_breaker_nether_strike_damage",13150,{"额外伤害"})
group("幽冥一击","hero","spirit_breaker_nether_strike_dc","item_dark_carnival_affix_spirit_breaker_nether_strike_AbilityCooldown_AbilityManaCost",13151,{"冷却时间降低","魔法消耗降低"})
group("幽冥一击","hero","spirit_breaker_nether_strike_dc","item_dark_carnival_affix_spirit_breaker_nether_strike_level",13152,{"额外技能等级"})
group("威吓","hero","spirit_breaker_bulldoze","item_dark_carnival_affix_spirit_breaker_bulldoze_damage_barrier",13153,{"全伤害护盾"})
group("神行太保","hero","spirit_breaker_bull_rush","item_dark_carnival_affix_spirit_breaker_bull_rush_movespeed_percent",13213,{"英雄移动速度","非英雄移动速度"})
group("暴烈之爪","hero","ursa_maul","item_dark_carnival_affix_ursa_maul_health_as_damage_pct",13191,{"生命值转为攻击力"})
group("震撼大地","hero","ursa_earthshock","item_dark_carnival_affix_ursa_earthshock_AbilityCooldown_AbilityManaCost",13192,{"冷却时间降低","魔法消耗降低"})
group("震撼大地","hero","ursa_earthshock","item_dark_carnival_affix_ursa_earthshock_shock_radius_hop_distance",13193,{"作用范围","跳跃距离","移动速度减缓"})
group("震撼大地","hero","ursa_earthshock","item_dark_carnival_affix_ursa_earthshock_AbilityDamage",13194,{"伤害"})
group("超强力量","hero","ursa_overpower","item_dark_carnival_affix_ursa_overpower_AbilityCooldown_AbilityManaCost",13195,{"冷却时间降低","魔法消耗降低"})
group("超强力量","hero","ursa_overpower","item_dark_carnival_affix_ursa_overpower_max_attacks",13196,{"攻击次数"})
group("超强力量","hero","ursa_overpower","item_dark_carnival_affix_ursa_overpower_attack_speed_bonus_pct",13197,{"攻击速度提升"})
group("怒意狂击","hero","ursa_fury_swipes_dc","item_dark_carnival_affix_ursa_fury_swipes_dc_damage_per_stack",13198,{"每次攻击伤害"})
group("怒意狂击","hero","ursa_fury_swipes_dc","item_dark_carnival_affix_ursa_fury_swipes_dc_max_swipe_stack",13199,{"最大叠加层数","重置时间","重置时间（首领）"})
group("激怒","hero","ursa_enrage","item_dark_carnival_affix_ursa_enrage_AbilityCooldown",13201,{"冷却时间降低"})
group("激怒","hero","ursa_enrage","item_dark_carnival_affix_ursa_enrage_damage_reduction",13202,{"承受伤害降低"})
group("激怒","hero","ursa_enrage","item_dark_carnival_affix_ursa_enrage_duration",13203,{"持续时间"})
group("占卜师牌组","hero","oracle_diviners_deck_dc","item_dark_carnival_affix_oracle_diviners_deck_dc_cards_pulled",13255,{"塔罗牌加成"})
group("气运之末","hero","oracle_fortunes_end_dc","item_dark_carnival_affix_oracle_fortunes_end_dc_damage",13256,{"伤害"})
group("气运之末","hero","oracle_fortunes_end_dc","item_dark_carnival_affix_oracle_fortunes_end_dc_purge_duration_radius",13257,{"最短缠绕时间","最长缠绕时间","范围"})
group("气运之末","hero","oracle_fortunes_end_dc","item_dark_carnival_affix_oracle_fortunes_end_dc_AbilityCooldown_AbilityManaCost",13258,{"冷却时间降低","魔法消耗降低"})
group("气运之末","hero","oracle_fortunes_end_dc","item_dark_carnival_affix_oracle_fortunes_end_dc_level",13259,{"额外技能等级"})
group("命运敕令","hero","oracle_fates_edict_dc","item_dark_carnival_affix_oracle_fates_edict_dc_damage_reduction_pct",13260,{"攻击力/技能伤害降低"})
group("命运敕令","hero","oracle_fates_edict_dc","item_dark_carnival_affix_oracle_fates_edict_dc_duration",13261,{"持续时间"})
group("命运敕令","hero","oracle_fates_edict_dc","item_dark_carnival_affix_oracle_fates_edict_dc_AbilityChargeRestoreTime",13262,{"充能时间降低"})
group("命运敕令","hero","oracle_fates_edict_dc","item_dark_carnival_affix_oracle_fates_edict_dc_AbilityCastRange_AbilityManaCost",13263,{"施法距离","魔法消耗降低"})
group("涤罪之焰","hero","oracle_purifying_flames_dc","item_dark_carnival_affix_oracle_purifying_flames_dc_damage",13264,{"伤害"})
group("涤罪之焰","hero","oracle_purifying_flames_dc","item_dark_carnival_affix_oracle_purifying_flames_dc_heal_per_second",13265,{"每秒治疗量","治疗生命值总量"})
group("涤罪之焰","hero","oracle_purifying_flames_dc","item_dark_carnival_affix_oracle_purifying_flames_dc_AbilityCooldown_AbilityManaCost",13266,{"冷却时间降低","魔法消耗降低"})
group("涤罪之焰","hero","oracle_purifying_flames_dc","item_dark_carnival_affix_oracle_purifying_flames_dc_level",13267,{"额外技能等级"})
group("虚妄之诺","hero","oracle_false_promise_dc","item_dark_carnival_affix_oracle_false_promise_dc_duration",13268,{"持续时间"})
group("虚妄之诺","hero","oracle_false_promise_dc","item_dark_carnival_affix_oracle_false_promise_dc_heal_amp_pct",13269,{"结算治疗增强"})
group("虚妄之诺","hero","oracle_false_promise_dc","item_dark_carnival_affix_oracle_false_promise_dc_AbilityCooldown_AbilityManaCost",13270,{"冷却时间降低","魔法消耗降低"})
group("虚妄之诺","hero","oracle_false_promise_dc","item_dark_carnival_affix_oracle_false_promise_dc_level",13271,{"额外技能等级"})
group("天命之雨","hero","oracle_rain_of_destiny_dc","item_dark_carnival_affix_oracle_rain_of_destiny_dc_damage_duration_radius",13272,{"每秒伤害/治疗","持续时间","范围"})
group("天命之雨","hero","oracle_rain_of_destiny_dc","item_dark_carnival_affix_oracle_rain_of_destiny_dc_AbilityCooldown_AbilityManaCost",13279,{"冷却时间降低","魔法消耗降低"})
group("冲击波","hero","keeper_of_the_light_illuminate","item_dark_carnival_affix_keeper_of_the_light_illuminate_total_damage",12943,{"最高伤害"})
group("冲击波","hero","keeper_of_the_light_illuminate","item_dark_carnival_affix_keeper_of_the_light_illuminate_range",12948,{"距离"})
group("冲击波","hero","keeper_of_the_light_illuminate","item_dark_carnival_affix_keeper_of_the_light_illuminate_AbilityCooldown_AbilityManaCost",12951,{"冷却时间降低","魔法消耗降低"})
group("致盲之光","hero","keeper_of_the_light_blinding_light","item_dark_carnival_affix_keeper_of_the_light_blinding_light_damage",12958,{"伤害"})
group("致盲之光","hero","keeper_of_the_light_blinding_light","item_dark_carnival_affix_keeper_of_the_light_blinding_light_duration",12965,{"持续时间"})
group("致盲之光","hero","keeper_of_the_light_blinding_light","item_dark_carnival_affix_keeper_of_the_light_blinding_light_AbilityCooldown_AbilityManaCost",12972,{"冷却时间降低","魔法消耗降低"})
group("致盲之光","hero","keeper_of_the_light_blinding_light","item_dark_carnival_affix_keeper_of_the_light_blinding_light_level",12974,{"额外技能等级"})
group("查克拉魔法","hero","keeper_of_the_light_chakra_magic","item_dark_carnival_affix_keeper_of_the_light_chakra_magic_mana_restore",13022,{"魔法回复"})
group("查克拉魔法","hero","keeper_of_the_light_chakra_magic","item_dark_carnival_affix_keeper_of_the_light_chakra_magic_cooldown_reduction",13023,{"冷却时间减少"})
group("查克拉魔法","hero","keeper_of_the_light_chakra_magic","item_dark_carnival_affix_keeper_of_the_light_chakra_magic_AbilityCooldown",13024,{"冷却时间降低"})
group("查克拉魔法","hero","keeper_of_the_light_chakra_magic","item_dark_carnival_affix_keeper_of_the_light_chakra_magic_level",13026,{"额外技能等级"})
group("灵魂形态","hero","keeper_of_the_light_spirit_form","item_dark_carnival_affix_keeper_of_the_light_spirit_form_duration",13179,{"持续时间","施法距离加成"})
group("灵魂形态","hero","keeper_of_the_light_spirit_form","item_dark_carnival_affix_keeper_of_the_light_spirit_form_illuminate_heal",13180,{"冲击波治疗"})
group("灵魂形态","hero","keeper_of_the_light_spirit_form","item_dark_carnival_affix_keeper_of_the_light_spirit_form_AbilityCooldown_AbilityManaCost",13293,{"冷却时间降低","魔法消耗降低"})
group("灵魂形态","hero","keeper_of_the_light_spirit_form","item_dark_carnival_affix_keeper_of_the_light_spirit_form_level",13301,{"额外技能等级"})
group("灵光","hero","keeper_of_the_light_will_o_wisp","item_dark_carnival_affix_keeper_of_the_light_will_o_wisp_wisp_damage",13332,{"伤害"})
group("光明速度","hero","keeper_of_the_light_bright_speed_dc","item_dark_carnival_affix_keeper_of_the_light_bright_speed_movement_speed_bonus",13341,{"移动速度加成"})
group("一路顺风","hero","windrunner_tailwind_dc","item_dark_carnival_affix_windrunner_tailwind_dc_duration",13381,{"持续时间"})
group("一路顺风","hero","windrunner_tailwind_dc","item_dark_carnival_affix_windrunner_tailwind_dc_movespeed_bonus_max_movespeed",13382,{"每层叠加移动速度加成","最大移动速度"})
group("束缚击","hero","windrunner_shackleshot_dc","item_dark_carnival_affix_windrunner_shackleshot_dc_stun_duration",13383,{"束缚时间"})
group("束缚击","hero","windrunner_shackleshot_dc","item_dark_carnival_affix_windrunner_shackleshot_dc_AbilityCooldown_AbilityManaCost",13384,{"冷却时间降低","魔法消耗降低"})
group("束缚击","hero","windrunner_shackleshot_dc","item_dark_carnival_affix_windrunner_shackleshot_dc_damage_amplification",13385,{"伤害"})
group("束缚击","hero","windrunner_shackleshot_dc","item_dark_carnival_affix_windrunner_shackleshot_dc_level",13386,{"额外技能等级"})
group("强力击","hero","windrunner_powershot_dc","item_dark_carnival_affix_windrunner_powershot_dc_slow_slow_duration",13387,{"额外伤害"})
group("强力击","hero","windrunner_powershot_dc","item_dark_carnival_affix_windrunner_powershot_dc_arrow_width_arrow_range_AbilityCastRange",13388,{"弩箭宽度","移动速度减缓","减速持续时间"})
group("强力击","hero","windrunner_powershot_dc","item_dark_carnival_affix_windrunner_powershot_dc_AbilityCooldown_AbilityManaCost",13389,{"冷却时间降低","魔法消耗降低"})
group("强力击","hero","windrunner_powershot_dc","item_dark_carnival_affix_windrunner_powershot_dc_level",13390,{"额外技能等级"})
group("风行","hero","windrunner_windrun_dc","item_dark_carnival_affix_windrunner_windrun_dc_movespeed_bonus_pct",13391,{"移动速度加成"})
group("风行","hero","windrunner_windrun_dc","item_dark_carnival_affix_windrunner_windrun_dc_AbilityDuration",13392,{"持续时间"})
group("风行","hero","windrunner_windrun_dc","item_dark_carnival_affix_windrunner_windrun_dc_AbilityCooldown_AbilityManaCost",13393,{"冷却时间降低","魔法消耗降低"})
group("风行","hero","windrunner_windrun_dc","item_dark_carnival_affix_windrunner_windrun_dc_level",13394,{"额外技能等级"})
group("集中火力","hero","windrunner_focusfire_dc","item_dark_carnival_affix_windrunner_focusfire_dc_focusfire_damage_reduction",13395,{"攻击力/技能伤害降低"})
group("集中火力","hero","windrunner_focusfire_dc","item_dark_carnival_affix_windrunner_focusfire_dc_AbilityDuration",13396,{"持续时间"})
group("集中火力","hero","windrunner_focusfire_dc","item_dark_carnival_affix_windrunner_focusfire_dc_AbilityCooldown_AbilityManaCost",13397,{"冷却时间降低","魔法消耗降低"})
group("集中火力","hero","windrunner_focusfire_dc","item_dark_carnival_affix_windrunner_focusfire_dc_level",13398,{"额外技能等级"})
group("战神迅矛","hero","mars_spear_dc","item_dark_carnival_affix_mars_spear_dc_damage",13362,{"伤害"})
group("战神迅矛","hero","mars_spear_dc","item_dark_carnival_affix_mars_spear_dc_stun_duration",13363,{"眩晕时间","长矛宽度"})
group("战神迅矛","hero","mars_spear_dc","item_dark_carnival_affix_mars_spear_dc_AbilityCooldown_AbilityManaCost",13364,{"冷却时间降低","魔法消耗降低"})
group("战神迅矛","hero","mars_spear_dc","item_dark_carnival_affix_mars_spear_dc_level",13365,{"额外技能等级"})
group("神之谴戒","hero","mars_gods_rebuke_dc","item_dark_carnival_affix_mars_gods_rebuke_dc_crit_mult",13366,{"致命一击伤害"})
group("神之谴戒","hero","mars_gods_rebuke_dc","item_dark_carnival_affix_mars_gods_rebuke_dc_radius",13367,{"对队长和首领的额外伤害"})
group("神之谴戒","hero","mars_gods_rebuke_dc","item_dark_carnival_affix_mars_gods_rebuke_dc_AbilityCooldown_AbilityManaCost",13368,{"冷却时间降低","魔法消耗降低"})
group("神之谴戒","hero","mars_gods_rebuke_dc","item_dark_carnival_affix_mars_gods_rebuke_dc_level",13369,{"额外技能等级"})
group("护身甲盾","hero","mars_bulwark_dc","item_dark_carnival_affix_mars_bulwark_dc_physical_damage_reduction",13370,{"正面伤害降低","侧面伤害降低"})
group("护身甲盾","hero","mars_bulwark_dc","item_dark_carnival_affix_mars_bulwark_dc_redirect_speed_penatly",13371,{"开启后移速损失","护甲加成"})
group("护身甲盾","hero","mars_bulwark_dc","item_dark_carnival_affix_mars_bulwark_dc_level",13372,{"额外技能等级"})
group("无畏","hero","mars_dauntless_dc","item_dark_carnival_affix_mars_dauntless_dc_regen_pct",13373,{"每个单位提供生命恢复","每个队长提供生命恢复","每个首领提供生命恢复"})
group("热血竞技场","hero","mars_arena_of_blood_dc","item_dark_carnival_affix_mars_arena_of_blood_dc_spear_damage",13374,{"战矛伤害"})
group("热血竞技场","hero","mars_arena_of_blood_dc","item_dark_carnival_affix_mars_arena_of_blood_dc_health_regen",13376,{"友军生命恢复"})
group("热血竞技场","hero","mars_arena_of_blood_dc","item_dark_carnival_affix_mars_arena_of_blood_dc_AbilityCooldown_AbilityManaCost",13377,{"冷却时间降低","魔法消耗降低"})
group("热血竞技场","hero","mars_arena_of_blood_dc","item_dark_carnival_affix_mars_arena_of_blood_dc_level",13378,{"额外技能等级"})
group("战神迅矛","hero","mars_spear_dc","item_dark_carnival_affix_mars_spear_dc_shard_dps",13379,{"长矛每秒伤害","最多刺中队长数量"})
group("热血竞技场","hero","mars_arena_of_blood_dc","item_dark_carnival_affix_mars_arena_of_blood_dc_arena_kill_buff",13405,{"击杀后攻击力","击杀后生命/魔法"})
group("星破天惊","hero","dawnbreaker_fire_wreath","item_dark_carnival_affix_dawnbreaker_fire_wreath_damage",13419,{"挥击/撞击额外伤害","撞击额外伤害"})
group("星破天惊","hero","dawnbreaker_fire_wreath","item_dark_carnival_affix_dawnbreaker_fire_wreath_radius_stun",13420,{"挥击/撞击范围","撞击范围","撞击眩晕时间"})
group("星破天惊","hero","dawnbreaker_fire_wreath","item_dark_carnival_affix_dawnbreaker_fire_wreath_AbilityCooldown_AbilityManaCost",13421,{"冷却时间降低","魔法消耗降低"})
group("星破天惊","hero","dawnbreaker_fire_wreath","item_dark_carnival_affix_dawnbreaker_fire_wreath_level",13422,{"额外技能等级"})
group("上界重锤","hero","dawnbreaker_celestial_hammer","item_dark_carnival_affix_dawnbreaker_celestial_hammer_damage",13423,{"战锤伤害","炽烈之径每秒烧灼","炽烈之径持续时间"})
group("上界重锤","hero","dawnbreaker_celestial_hammer","item_dark_carnival_affix_dawnbreaker_celestial_hammer_range_radius",13424,{"施法距离","炽烈之径作用范围"})
group("上界重锤","hero","dawnbreaker_celestial_hammer","item_dark_carnival_affix_dawnbreaker_celestial_hammer_AbilityCooldown_AbilityManaCost",13425,{"冷却时间降低","魔法消耗降低"})
group("上界重锤","hero","dawnbreaker_celestial_hammer","item_dark_carnival_affix_dawnbreaker_celestial_hammer_level",13426,{"额外技能等级"})
group("熠熠生辉","hero","dawnbreaker_luminosity_dc","item_dark_carnival_affix_dawnbreaker_luminosity_heal",13427,{"来自队长的治疗","来自单位的治疗","治疗作用范围"})
group("熠熠生辉","hero","dawnbreaker_luminosity_dc","item_dark_carnival_affix_dawnbreaker_luminosity_bonus_damage",13428,{"致命一击伤害"})
group("熠熠生辉","hero","dawnbreaker_luminosity_dc","item_dark_carnival_affix_dawnbreaker_luminosity_level",13429,{"额外技能等级"})
group("辰星破晓","hero","dawnbreaker_break_of_dawn_dc","item_dark_carnival_affix_dawnbreaker_break_of_dawn_damage",13496,{"每层攻击力"})
group("天光现世","hero","dawnbreaker_solar_guardian","item_dark_carnival_affix_dawnbreaker_solar_guardian_pulse",13430,{"每次脉冲治疗","每次脉冲伤害"})
group("天光现世","hero","dawnbreaker_solar_guardian","item_dark_carnival_affix_dawnbreaker_solar_guardian_radius_landing",13431,{"落地作用范围","落地眩晕时间","落地伤害"})
group("天光现世","hero","dawnbreaker_solar_guardian","item_dark_carnival_affix_dawnbreaker_solar_guardian_AbilityCooldown_AbilityManaCost",13432,{"冷却时间降低","魔法消耗降低"})
group("天光现世","hero","dawnbreaker_solar_guardian","item_dark_carnival_affix_dawnbreaker_solar_guardian_level",13433,{"额外技能等级"})
group("天光现世","hero","dawnbreaker_solar_guardian","item_dark_carnival_affix_dawnbreaker_solar_guardian_scepter_aura_duration",13434,{"神杖升级光环持续时间"})
group("寰宇魔物","hero","bex_cosmic_horrors","item_dark_carnival_affix_bex_cosmic_horrors_impact",13457,{"冲击伤害","作用范围","缠绕持续时间"})
group("寰宇魔物","hero","bex_cosmic_horrors","item_dark_carnival_affix_bex_cosmic_horrors_horror_stats",13458,{"魔物生命值","魔物伤害","魔物最低生命值","魔物最高生命值","魔物移动速度"})
group("寰宇魔物","hero","bex_cosmic_horrors","item_dark_carnival_affix_bex_cosmic_horrors_AbilityCooldown_AbilityManaCost",13459,{"冷却时间降低","魔法消耗降低"})
group("寰宇魔物","hero","bex_cosmic_horrors","item_dark_carnival_affix_bex_cosmic_horrors_level",13460,{"额外技能等级"})
group("邪异之握","hero","bex_eldritch_grasp","item_dark_carnival_affix_bex_eldritch_grasp_damage",13461,{"每秒伤害","拉拽伤害"})
group("邪异之握","hero","bex_eldritch_grasp","item_dark_carnival_affix_bex_eldritch_grasp_radius_slow_snap",13462,{"作用范围","抓取范围","移动速度减缓","挣脱距离"})
group("邪异之握","hero","bex_eldritch_grasp","item_dark_carnival_affix_bex_eldritch_grasp_AbilityCooldown_AbilityManaCost",13463,{"冷却时间降低","魔法消耗降低"})
group("邪异之握","hero","bex_eldritch_grasp","item_dark_carnival_affix_bex_eldritch_grasp_level",13464,{"额外技能等级"})
group("舒格斯尖啸","hero","bex_shriek","item_dark_carnival_affix_bex_shriek_damage_instances",13465,{"每次伤害","伤害次数"})
group("舒格斯尖啸","hero","bex_shriek","item_dark_carnival_affix_bex_shriek_radius",13466,{"作用范围","神嚎之沌作用范围"})
group("舒格斯尖啸","hero","bex_shriek","item_dark_carnival_affix_bex_shriek_AbilityCooldown_AbilityManaCost",13467,{"冷却时间降低","魔法消耗降低"})
group("舒格斯尖啸","hero","bex_shriek","item_dark_carnival_affix_bex_shriek_level",13468,{"额外技能等级"})
group("神嚎之沌","hero","bex_howling_mass","item_dark_carnival_affix_bex_howling_mass_duration_barrier",13469,{"持续时间","护盾"})
group("神嚎之沌","hero","bex_howling_mass","item_dark_carnival_affix_bex_howling_mass_damage",13470,{"每秒伤害","伤害范围"})
group("鲸吞","hero","bex_engorge","item_dark_carnival_affix_bex_howling_mass_damage",13470,{"伤害"})
group("神嚎之沌","hero","bex_howling_mass","item_dark_carnival_affix_bex_howling_mass_AbilityCooldown_AbilityManaCost",13471,{"冷却时间降低","魔法消耗降低"})
group("鲸吞","hero","bex_engorge","item_dark_carnival_affix_bex_howling_mass_AbilityCooldown_AbilityManaCost",13471,{"冷却时间降低","魔法消耗降低"})
group("神嚎之沌","hero","bex_howling_mass","item_dark_carnival_affix_bex_howling_mass_level",13472,{"额外技能等级"})
group("神嚎之沌","hero","bex_howling_mass","item_dark_carnival_affix_bex_howling_mass_horror_release_threshold",13473,{"护盾临界值"})
group("疯狂之渊","hero","bex_madness","item_dark_carnival_affix_bex_madness_damage",13474,{"额外魔法伤害","爆发伤害"})
group("彼端触须","hero","bex_tendril","item_dark_carnival_affix_bex_tendril_damage_attack_rate",13475,{"伤害","攻击频率"})
group("彼端触须","hero","bex_tendril","item_dark_carnival_affix_bex_tendril_attack_range_slow",13476,{"攻击距离","减速持续时间"})
group("能手之爪","souvenir","item_dark_carnival_relic_adepts_talon","item_dark_carnival_affix_relic_adepts_talon_lifesteal",12978,{"招架标记吸血"})
group("统帅的弯刀","souvenir","item_dark_carnival_relic_admirals_cutlass","item_dark_carnival_affix_relic_admirals_cutlass_damage_cleave",12900,{"额外攻击力","分裂伤害","冷却时间降低"})
group("统帅的弯刀","souvenir","item_dark_carnival_relic_admirals_cutlass","item_dark_carnival_affix_relic_admirals_cutlass_cleave_size",12908,{"分裂距离","分裂宽度"})
group("以太回响","souvenir","item_dark_carnival_relic_aether_echoes","item_dark_carnival_affix_relic_aether_echoes_remnant_effectiveness_pct",13098,{"残阴威力"})
group("阿格隆的幸运胫骨","souvenir","item_dark_carnival_relic_aggrons_lucky_tibia","item_dark_carnival_affix_relic_aggrons_lucky_tibia_chance",12888,{"刷新概率"})
group("天裔之杖","souvenir","item_dark_carnival_relic_arcane_bolt","item_dark_carnival_affix_relic_arcane_bolt_damage",12925,{"伤害","智力转为伤害"})
group("天裔之杖","souvenir","item_dark_carnival_relic_arcane_bolt","item_dark_carnival_affix_relic_arcane_bolt_cooldown",13289,{"冷却时间降低"})
group("北极外套","souvenir","item_dark_carnival_relic_arctic_coat","item_dark_carnival_affix_relic_arctic_coat_range_speed",12941,{"施法距离","领域移动速度"})
group("调谐核心","souvenir","item_dark_carnival_relic_attunement_core","item_dark_carnival_affix_relic_attunement_core_duration_AbilityCooldown",13238,{"额外持续时间","风暴双雄 · 冷却时间降低"})
group("自动火炮","souvenir","item_dark_carnival_relic_autocannon","item_dark_carnival_affix_relic_autocannon_interval",13089,{"冷却时间降低"})
group("飞行员电台","souvenir","item_dark_carnival_relic_aviators_radio","item_dark_carnival_affix_relic_aviators_radio_power",12942,{"召唤飞弹威力"})
group("强盗之网","souvenir","item_dark_carnival_relic_bandits_net","item_dark_carnival_affix_relic_bandits_net_duration_interval",12931,{"树木持续时间","引爆间隔"})
group("带刺护板","souvenir","item_dark_carnival_relic_barbed_plate","item_dark_carnival_affix_relic_barbed_plate_damage",12988,{"锯齿飞轮经过伤害"})
group("熊童军肩带","souvenir","item_dark_carnival_relic_bear_scouts_sash","item_dark_carnival_affix_relic_bear_scouts_sash_cub_swipes_modifier",13209,{"熊崽怒意狂击伤害"})
group("巨兽之筋","souvenir","item_dark_carnival_relic_behemoths_sinew","item_dark_carnival_affix_relic_behemoths_sinew_damage_per_marked_kill",13400,{"每次击杀提升伤害"})
group("虚无之矛","souvenir","item_dark_carnival_relic_berserkers_blood","item_dark_carnival_affix_relic_berserkers_blood_burn",13291,{"每层叠加灼烧伤害"})
group("虚无之矛","souvenir","item_dark_carnival_relic_berserkers_blood","item_dark_carnival_affix_relic_berserkers_blood_regen",13292,{"来自力量的生命恢复"})
group("狂战士器具","souvenir","item_dark_carnival_relic_berserkers_kit","item_dark_carnival_affix_relic_berserkers_kit_rage_effect_pct",13118,{"攻击和残废/诱捕效果"})
group("尤涅若的太刀","souvenir","item_dark_carnival_relic_blade_dance","item_dark_carnival_affix_relic_blade_dance_chance",12945,{"致命一击概率","致命一击伤害的敏捷系数"})
group("尤涅若的太刀","souvenir","item_dark_carnival_relic_blade_dance","item_dark_carnival_affix_relic_blade_dance_swiftslash",12912,{"迅风斩攻击速度","冷却时间降低"})
group("带刃箭羽","souvenir","item_dark_carnival_relic_bladed_fletchettes","item_dark_carnival_affix_relic_bladed_fletchettes_attack_damage_pct",13401,{"攻击伤害"})
group("爆火幽魂","souvenir","item_dark_carnival_relic_blastfire_wraith","item_dark_carnival_affix_relic_blastfire_wraith_num_attacks",13237,{"闪光幽魂伤害"})
group("胆囊肿胀","souvenir","item_dark_carnival_relic_bloated_bilesac","item_dark_carnival_affix_relic_bloated_bilesac_impact_pct",13490,{"冲击伤害和疯狂值","减速持续时间"})
group("血腥浓汤","souvenir","item_dark_carnival_relic_bloody_stew","item_dark_carnival_affix_relic_bloody_stew_ally_heal_pct",13034,{"友军治疗威力","友军治疗范围"})
group("爆炸性军械","souvenir","item_dark_carnival_relic_bombastic_ordnance","item_dark_carnival_affix_relic_bombastic_ordnance_aoe",13069,{"爆炸范围"})
group("骷髅魔典","souvenir","item_dark_carnival_relic_bone_guard","item_dark_carnival_affix_relic_bone_guard_warriors",13294,{"战士生命值","战士攻击力"})
group("骷髅魔典","souvenir","item_dark_carnival_relic_bone_guard","item_dark_carnival_affix_relic_bone_guard_archers",13295,{"射手生命值","射手攻击力"})
group("猎枪","souvenir","item_dark_carnival_relic_boomstick","item_dark_carnival_affix_relic_boomstick_explosion_damage_pct",13406,{"基于迅矛伤害的爆炸伤害"})
group("无底食道","souvenir","item_dark_carnival_relic_bottomless_gullet","item_dark_carnival_affix_relic_bottomless_gullet_strength_per_kill_barrier_strength_multiplier",13100,{"每次击杀力量","护盾力量倍数"})
group("最亮核心","souvenir","item_dark_carnival_relic_brightest_core","item_dark_carnival_affix_relic_brightest_core_fireballs",12983,{"火球数量"})
group("瑞格沃的背甲","souvenir","item_dark_carnival_relic_bristleback","item_dark_carnival_affix_relic_bristleback_reduction",12949,{"侧面伤害减少","背后伤害减少"})
group("瑞格沃的背甲","souvenir","item_dark_carnival_relic_bristleback","item_dark_carnival_affix_relic_bristleback_quills",13296,{"刺针伤害","刺针叠加伤害"})
group("古铜军团徽章","souvenir","item_dark_carnival_relic_bronze_legion_emblem","item_dark_carnival_affix_relic_bronze_legion_emblem_strikes",12937,{"优势效果","冷却时间降低"})
group("船长舵轮","souvenir","item_dark_carnival_relic_captains_wheel","item_dark_carnival_affix_relic_captains_wheel_duration",12928,{"持续时间"})
group("王之钳","souvenir","item_dark_carnival_relic_caustic_finale","item_dark_carnival_affix_relic_caustic_finale_damage",13297,{"属性总和转为伤害"})
group("王之钳","souvenir","item_dark_carnival_relic_caustic_finale","item_dark_carnival_affix_relic_caustic_finale_radius",13298,{"爆炸范围"})
group("天界鞍座","souvenir","item_dark_carnival_relic_celestial_saddle","item_dark_carnival_affix_relic_celestial_saddle_solar_bind_duration",13313,{"炎阳之缚持续时间","移动速度持续时间"})
group("混沌献身","souvenir","item_dark_carnival_relic_chaotic_sacrifice","item_dark_carnival_affix_relic_chaotic_sacrifice_golem_health",12944,{"地狱火生命值","地狱火生命恢复"})
group("混沌献身","souvenir","item_dark_carnival_relic_chaotic_sacrifice","item_dark_carnival_affix_relic_chaotic_sacrifice_golem_damage",12946,{"地狱火攻击力","地狱火护甲"})
group("极寒手杖","souvenir","item_dark_carnival_relic_chilling_cane","item_dark_carnival_affix_relic_chilling_cane_mana_damage",12939,{"额外伤害","额外魔法消耗"})
group("铁帆弯刀","souvenir","item_dark_carnival_relic_claddish_cutlass","item_dark_carnival_affix_relic_claddish_cutlass_speed_stacks",12929,{"每层移速和攻击力","最大叠加层数","潮汐使者能量点数"})
group("超维视界披风","souvenir","item_dark_carnival_relic_clasureme_cloak","item_dark_carnival_affix_relic_clasureme_cloak_chance",12906,{"触发几率","持续时间","移动速度"})
group("集束电荷","souvenir","item_dark_carnival_relic_cluster_charge","item_dark_carnival_affix_relic_cluster_charge_bombs",13067,{"额外炸弹数量"})
group("大角斗场","souvenir","item_dark_carnival_relic_colosseum","item_dark_carnival_affix_relic_colosseum_ring_count",13409,{"额外竞技场持续时间"})
group("指挥官战号","souvenir","item_dark_carnival_relic_commanders_warhorn","item_dark_carnival_affix_relic_commanders_warhorn_troopers",12940,{"步兵数量"})
group("针叶铁蒺藜","souvenir","item_dark_carnival_relic_conifer_caltrops","item_dark_carnival_affix_relic_conifer_caltrops_distance",12932,{"树木距离","爆栗出击弹跳次数"})
group("斧王","souvenir","item_dark_carnival_relic_counter_helix","item_dark_carnival_affix_relic_counter_helix_damage",12953,{"螺旋伤害"})
group("斧王","souvenir","item_dark_carnival_relic_counter_helix","item_dark_carnival_affix_relic_counter_helix_radius",13299,{"螺旋范围"})
group("大魔导师法杖","souvenir","item_dark_carnival_relic_curiosity","item_dark_carnival_affix_relic_curiosity_amp",13300,{"每层奇心增益/减益持续时间","每层奇心作用范围加成"})
group("大魔导师法杖","souvenir","item_dark_carnival_relic_curiosity","item_dark_carnival_affix_relic_curiosity_gain",12915,{"每次施法奇心","每次击杀队长永久奇心"})
group("诅咒口哨","souvenir","item_dark_carnival_relic_curse_whistle","item_dark_carnival_affix_relic_curse_whistle_lifesteal_pct",13492,{"物理和魔法吸血"})
group("达玛瑞克斯的腰带","souvenir","item_dark_carnival_relic_damathryx_belt","item_dark_carnival_affix_relic_damathryx_belt_heal",12956,{"治疗量"})
group("龙翼","souvenir","item_dark_carnival_relic_dancing_dragon","item_dark_carnival_affix_relic_dancing_dragon_cast_range",12982,{"施法距离加成","光击阵威力"})
group("艾兹尤格镰刀","souvenir","item_dark_carnival_relic_dark_rift_scythe","item_dark_carnival_affix_relic_dark_rift_scythe_growth",13283,{"每次击杀分裂延展","持续时间"})
group("艾兹尤格镰刀","souvenir","item_dark_carnival_relic_dark_rift_scythe","item_dark_carnival_affix_relic_dark_rift_scythe_cleave",13284,{"分裂伤害"})
group("神枪手燧发枪","souvenir","item_dark_carnival_relic_deadeye_flintlocks","item_dark_carnival_affix_relic_deadeye_flintlocks_bounce_strength",13057,{"弹跳威力"})
group("巫毒法杖","souvenir","item_dark_carnival_relic_death_ward","item_dark_carnival_affix_relic_death_ward_damage",13318,{"每次攻击伤害","最大弹跳次数"})
group("巫毒法杖","souvenir","item_dark_carnival_relic_death_ward","item_dark_carnival_affix_relic_death_ward_duration",13319,{"守卫持续时间"})
group("基恩信标","souvenir","item_dark_carnival_relic_deploy_turrets","item_dark_carnival_affix_relic_deploy_turrets_turrets",13302,{"炮塔数量","炮塔持续时间"})
group("基恩信标","souvenir","item_dark_carnival_relic_deploy_turrets","item_dark_carnival_affix_relic_deploy_turrets_damage",13303,{"导弹伤害","导弹间隔"})
group("德尊护符","souvenir","item_dark_carnival_relic_dezun_charm","item_dark_carnival_affix_relic_dezun_charm_barrier",13155,{"每层编织护盾"})
group("跨维度之刃","souvenir","item_dark_carnival_relic_dimensional_blade","item_dark_carnival_affix_relic_dimensional_blade_cleave_size",13092,{"分裂距离","分裂末端宽度","分裂攻击次数"})
group("脏脏利爪","souvenir","item_dark_carnival_relic_dirty_claws","item_dark_carnival_affix_relic_dirty_claws_stacks_applied",13210,{"怒意狂击叠加层数","震撼大地技能吸血"})
group("双倍泡泡","souvenir","item_dark_carnival_relic_double_bubble","item_dark_carnival_affix_relic_double_bubble_bonus_charges",13236,{"额外攻击伤害","攻击距离加成"})
group("龙炎炮弹","souvenir","item_dark_carnival_relic_dragon_shells","item_dark_carnival_affix_relic_dragon_shells_charges",13090,{"攻击次数"})
group("弹鼓","souvenir","item_dark_carnival_relic_drum_magazine","item_dark_carnival_affix_relic_drum_magazine_attack_speed",13075,{"每次攻击攻击速度"})
group("斯莱瑞克之心","souvenir","item_dark_carnival_relic_eldwurms_heart","item_dark_carnival_affix_relic_eldwurms_heart_duration",12879,{"持续时间"})
group("斯莱瑞克之心","souvenir","item_dark_carnival_relic_eldwurms_heart","item_dark_carnival_affix_relic_eldwurms_heart_splash",12848,{"溅射范围","溅射伤害"})
group("盖斯特的聚焦透镜","souvenir","item_dark_carnival_relic_emberfall_gauntlets","item_dark_carnival_affix_relic_emberfall_gauntlets_attack_damage_burn_duration",13241,{"攻击伤害","额外灼烧持续时间","额外灵动迅捷持续时间"})
group("鲸吞宝珠","souvenir","item_dark_carnival_relic_engorgers_orb","item_dark_carnival_affix_relic_engorgers_orb_aoe_per_kill",13493,{"每次击杀提供作用范围"})
group("刽子手的磨刀石","souvenir","item_dark_carnival_relic_executioners_whetstone","item_dark_carnival_affix_relic_executioners_whetstone_damage_per_creep",13029,{"每个小兵提供伤害"})
group("虚妄先知的手稿","souvenir","item_dark_carnival_relic_false_prophets_manuscripts","item_dark_carnival_affix_relic_false_prophets_manuscripts_damage_amp",13278,{"每层叠加伤害增强"})
group("秘湮地狱锁链","souvenir","item_dark_carnival_relic_fatal_bonds","item_dark_carnival_affix_relic_fatal_bonds_share",13311,{"共享伤害"})
group("秘湮地狱锁链","souvenir","item_dark_carnival_relic_fatal_bonds","item_dark_carnival_affix_relic_fatal_bonds_duration",13312,{"连接持续时间"})
group("命运纺织者的丝线","souvenir","item_dark_carnival_relic_fatespinners_threads","item_dark_carnival_affix_relic_fatespinners_threads_reflect_damage_pct",13184,{"反弹伤害"})
group("丰饶外衣","souvenir","item_dark_carnival_relic_fertile_wraps","item_dark_carnival_affix_relic_fertile_wraps_spawn_chance",13491,{"寰宇魔物产生几率"})
group("炘之烈焰","souvenir","item_dark_carnival_relic_fire_remnant","item_dark_carnival_affix_relic_fire_remnant_damage",13025,{"主属性转为冲刺伤害"})
group("炘之烈焰","souvenir","item_dark_carnival_relic_fire_remnant","item_dark_carnival_affix_relic_fire_remnant_radius",13322,{"主属性转为伤害"})
group("高射炮弹","souvenir","item_dark_carnival_relic_flak_bombs","item_dark_carnival_affix_relic_flak_bombs_damage_pct_stun_duration",13080,{"所受榴霰弹伤害","眩晕时间"})
group("乱流电容器","souvenir","item_dark_carnival_relic_flux_repulsor","item_dark_carnival_affix_relic_flux_repulsor_push_damage_multiplier",13248,{"伤害系数","额外击退范围"})
group("狂乱哨声","souvenir","item_dark_carnival_relic_frenzied_whistle","item_dark_carnival_affix_relic_frenzied_whistle_charges",13159,{"最大额外冲刺次数"})
group("蛙仔脚蹼","souvenir","item_dark_carnival_relic_frogling_flippers","item_dark_carnival_affix_relic_frogling_flippers_damage_pct_per_strength_step",13102,{"每次践踏伤害"})
group("青蛙铃铛","souvenir","item_dark_carnival_relic_froglings","item_dark_carnival_affix_relic_froglings_damage",13320,{"巨腹闪电战伤害"})
group("青蛙铃铛","souvenir","item_dark_carnival_relic_froglings","item_dark_carnival_affix_relic_froglings_support",13321,{"疾步生风移动速度","大屿灵药治疗"})
group("霜燃颅骨","souvenir","item_dark_carnival_relic_frostbite_skull","item_dark_carnival_affix_relic_frostbite_skull_slow",12981,{"每层叠加移速减缓","叠加效果持续时间"})
group("霜燃颅骨","souvenir","item_dark_carnival_relic_frostbite_skull","item_dark_carnival_affix_relic_frostbite_skull_damage",12986,{"每秒伤害","智力转为伤害"})
group("塞卓昂的四重碎片","souvenir","item_dark_carnival_relic_frostbound_compass","item_dark_carnival_affix_relic_frostbound_compass_damage_distance",13240,{"每根冰锥冻结伤害","冰锥距离","寒冰之墙伤害"})
group("霜冻吊坠","souvenir","item_dark_carnival_relic_frosty_locket","item_dark_carnival_affix_relic_frosty_locket_damage",12934,{"伤害转为护盾"})
group("加特林核心","souvenir","item_dark_carnival_relic_gatling_core","item_dark_carnival_affix_relic_gatling_core_attack_speed",12895,{"每层叠加攻速加成"})
group("加特林核心","souvenir","item_dark_carnival_relic_gatling_core","item_dark_carnival_affix_relic_gatling_core_stacks",12922,{"最大叠加层数"})
group("闪光重锤","souvenir","item_dark_carnival_relic_gleaming_hammer","item_dark_carnival_affix_relic_gleaming_hammer_solar_guardian_pct",13442,{"天光现世威力"})
group("拉泽尔的迈达斯补剂","souvenir","item_dark_carnival_relic_goblins_greed","item_dark_carnival_affix_relic_goblins_greed_gold",12899,{"最低金钱","最高金钱"})
group("蛇发女妖宝石","souvenir","item_dark_carnival_relic_gorgons_gem","item_dark_carnival_affix_relic_gorgons_gem_mana_leech",12891,{"魔法吸取"})
group("掘墓人斗篷","souvenir","item_dark_carnival_relic_gravediggers_cloak","item_dark_carnival_affix_relic_gravediggers_cloak_heal",13156,{"每次击杀最大生命值治疗"})
group("维生素软糖","souvenir","item_dark_carnival_relic_gummy_vitamin","item_dark_carnival_affix_relic_gummy_vitamin_zombies",12887,{"僵尸","僵尸持续时间"})
group("维生素软糖","souvenir","item_dark_carnival_relic_gummy_vitamin","item_dark_carnival_affix_relic_gummy_vitamin_damage",12904,{"僵尸攻击力","来自力量的僵尸伤害"})
group("完人之锤","souvenir","item_dark_carnival_relic_healing_hammer","item_dark_carnival_affix_relic_healing_hammer_heal",12907,{"攻击力转为治疗"})
group("完人之锤","souvenir","item_dark_carnival_relic_healing_hammer","item_dark_carnival_affix_relic_healing_hammer_damage",12966,{"攻击力转为纯粹伤害"})
group("安抚面具","souvenir","item_dark_carnival_relic_healing_ward","item_dark_carnival_affix_relic_healing_ward_heal",13021,{"每秒最大生命值治疗"})
group("安抚面具","souvenir","item_dark_carnival_relic_healing_ward","item_dark_carnival_affix_relic_healing_ward_radius",13315,{"范围"})
group("沉重骰子","souvenir","item_dark_carnival_relic_heavy_dice","item_dark_carnival_affix_relic_heavy_dice_chance",13161,{"再次重击几率","重击吸血"})
group("咒术兰华","souvenir","item_dark_carnival_relic_hexbloom_orchid","item_dark_carnival_affix_relic_hexbloom_orchid_chance",13157,{"触发几率"})
group("爱由莎的吊坠","souvenir","item_dark_carnival_relic_holy_persuasion","item_dark_carnival_affix_relic_holy_persuasion_health",12952,{"额外生命值"})
group("爱由莎的吊坠","souvenir","item_dark_carnival_relic_holy_persuasion","item_dark_carnival_affix_relic_holy_persuasion_speed",12957,{"移动速度加成","对友军持续时间"})
group("迷幻盐","souvenir","item_dark_carnival_relic_hypnotic_salts","item_dark_carnival_affix_relic_hypnotic_salts_duration_per_kill",13121,{"每次击杀持续时间","每个队长阵亡持续时间"})
group("统帅华服","souvenir","item_dark_carnival_relic_imperators_regalia","item_dark_carnival_affix_relic_imperators_regalia_effectiveness",13160,{"重击威力"})
group("依什卡菲尔的万花筒","souvenir","item_dark_carnival_relic_ishkafels_kaleidoscope","item_dark_carnival_affix_relic_ishkafels_kaleidoscope_slow",12959,{"移动速度降低"})
group("邪恶之颚","souvenir","item_dark_carnival_relic_jaw_of_the_vile","item_dark_carnival_affix_relic_jaw_of_the_vile_lifesteal",12921,{"吸血"})
group("邪恶之颚","souvenir","item_dark_carnival_relic_jaw_of_the_vile","item_dark_carnival_affix_relic_jaw_of_the_vile_health",13285,{"每个队长最大生命值","击杀小兵获得生命上限"})
group("阿兹瑞斯的长矛","souvenir","item_dark_carnival_relic_juxtapose","item_dark_carnival_affix_relic_juxtapose_illusions",12975,{"幻象数量上限","几率"})
group("阿兹瑞斯的长矛","souvenir","item_dark_carnival_relic_juxtapose","item_dark_carnival_affix_relic_juxtapose_damage",12916,{"幻象伤害","幻象造成伤害"})
group("陆行太刀","souvenir","item_dark_carnival_relic_kazurai_katana","item_dark_carnival_affix_relic_kazurai_katana_bleed",12909,{"流血每秒伤害"})
group("鱼竿","souvenir","item_dark_carnival_relic_kraken_shell","item_dark_carnival_affix_relic_kraken_shell_block",13304,{"伤害格挡","每次驱散需要伤害"})
group("鱼竿","souvenir","item_dark_carnival_relic_kraken_shell","item_dark_carnival_affix_relic_kraken_shell_fish",12961,{"每条鱼伤害格挡","每条鱼攻击距离"})
group("克洛的老伙计","souvenir","item_dark_carnival_relic_kraws_old_faithful","item_dark_carnival_affix_relic_kraws_old_faithful_slash",12979,{"制敌爪钩吸血","猛禽之舞范围"})
group("军团战旗","souvenir","item_dark_carnival_relic_legion_standard","item_dark_carnival_affix_relic_legion_standard_scepter_bonus_damage",13408,{"士兵额外伤害"})
group("生命锯链","souvenir","item_dark_carnival_relic_lifeline_chain","item_dark_carnival_affix_relic_lifeline_chain_barrier",13411,{"护盾强度","护盾持续时间"})
group("奥林匹斯护手","souvenir","item_dark_carnival_relic_lightning_hands","item_dark_carnival_affix_relic_lightning_hands_damage",12926,{"基础伤害","智力转为伤害","触发几率"})
group("奥林匹斯护手","souvenir","item_dark_carnival_relic_lightning_hands","item_dark_carnival_affix_relic_lightning_hands_jumps",13290,{"弹跳次数","弹跳范围"})
group("翔影短刀","souvenir","item_dark_carnival_relic_mark","item_dark_carnival_affix_relic_mark_crit",12905,{"致命一击伤害"})
group("翔影短刀","souvenir","item_dark_carnival_relic_mark","item_dark_carnival_affix_relic_mark_stun_radius",12910,{"眩晕时间","范围"})
group("医疗弹簧","souvenir","item_dark_carnival_relic_medic_spring","item_dark_carnival_affix_relic_medic_spring_heal",13063,{"治疗","爆破起飞！额外施法距离"})
group("塔拉克的三重天球","souvenir","item_dark_carnival_relic_meteoric_lodestone","item_dark_carnival_affix_relic_meteoric_lodestone_bonus_meteors",13243,{"额外陨石数量"})
group("瘴毒之牙","souvenir","item_dark_carnival_relic_miasma_fang","item_dark_carnival_affix_relic_miasma_fang_magic_resist_reduction",12845,{"魔法抗性降低","冷却时间降低"})
group("微型冰屋","souvenir","item_dark_carnival_relic_miniature_igloo","item_dark_carnival_affix_relic_miniature_igloo_duration_heal",12935,{"额外持续时间","治疗","冰封禁制反击持续时间"})
group("银夜战刃","souvenir","item_dark_carnival_relic_moon_glaive","item_dark_carnival_affix_relic_moon_glaive_bounces",12884,{"弹跳次数"})
group("银夜战刃","souvenir","item_dark_carnival_relic_moon_glaive","item_dark_carnival_affix_relic_moon_glaive_falloff",12881,{"每次弹跳伤害损失","弹跳范围"})
group("月光箭羽","souvenir","item_dark_carnival_relic_moonlit_fletching","item_dark_carnival_affix_relic_moonlit_fletching_chance",12779,{"每次击杀提升伤害"})
group("月行者鞍座","souvenir","item_dark_carnival_relic_moonstrider_saddle","item_dark_carnival_affix_relic_moonstrider_saddle_magic_resistance",12136,{"魔法抗性加成"})
group("燃油阵列","souvenir","item_dark_carnival_relic_napalm_array","item_dark_carnival_affix_relic_napalm_array_damage",12962,{"燃烧伤害","路径持续时间","燃油攻击次数"})
group("巢居之瓮","souvenir","item_dark_carnival_relic_nesting_urn","item_dark_carnival_affix_relic_nesting_urn_health_pct_damage_pct",12849,{"总生命值","总攻击力"})
group("尼西埃图腾","souvenir","item_dark_carnival_relic_nishai_totem","item_dark_carnival_affix_relic_nishai_totem_stun_damage",12914,{"眩晕时间","眩晕伤害"})
group("尼西埃图腾","souvenir","item_dark_carnival_relic_nishai_totem","item_dark_carnival_affix_relic_nishai_totem_launch_damage",12898,{"击飞伤害","击飞力量伤害"})
group("虚无徽记","souvenir","item_dark_carnival_relic_nothl_sigil","item_dark_carnival_affix_relic_nothl_sigil_attack_speed_lifesteal",13158,{"灵魂攻击速度","灵魂吸血"})
group("老石头","souvenir","item_dark_carnival_relic_old_pebble","item_dark_carnival_affix_relic_old_pebble_defense",13028,{"每次长大护甲","每次长大移动速度"})
group("老石头","souvenir","item_dark_carnival_relic_old_pebble","item_dark_carnival_affix_relic_old_pebble_damage",13035,{"每次长大基础攻击力"})
group("闪电将军之帽","souvenir","item_dark_carnival_relic_overload","item_dark_carnival_affix_relic_overload_damage",12960,{"最大魔法值伤害"})
group("闪电将军之帽","souvenir","item_dark_carnival_relic_overload","item_dark_carnival_affix_relic_overload_area",12963,{"范围","攻击次数"})
group("奥尤社麦芽生啤","souvenir","item_dark_carnival_relic_oyo_malt_draught","item_dark_carnival_affix_relic_oyo_malt_draught_threshold_status_resist",12882,{"生命临界值","状态抗性加成"})
group("奥尤社麦芽生啤","souvenir","item_dark_carnival_relic_oyo_malt_draught","item_dark_carnival_affix_relic_oyo_malt_draught_regen_speed",12886,{"最大生命值恢复","移动速度加成"})
group("位面转移护手","souvenir","item_dark_carnival_relic_planeshifting_gauntlets","item_dark_carnival_affix_relic_planeshifting_gauntlets_attack_speed",13171,{"虚无持续时间","攻击速度","移动速度"})
group("袖珍镜","souvenir","item_dark_carnival_relic_pocket_mirror","item_dark_carnival_affix_relic_pocket_mirror_duration",12964,{"幻象持续时间"})
group("搬运工护手","souvenir","item_dark_carnival_relic_porters_gauntlets","item_dark_carnival_affix_relic_porters_gauntlets_grab_radius_throw_range",13131,{"抓取范围","额外投掷距离","每个投掷敌人提供伤害"})
group("念珠","souvenir","item_dark_carnival_relic_prayer_beads","item_dark_carnival_affix_relic_prayer_beads_additional_heroes",13328,{"额外英雄数量"})
group("爆炸靴","souvenir","item_dark_carnival_relic_proximity_mine","item_dark_carnival_affix_relic_proximity_mine_damage",13305,{"地雷伤害","魔法抗性降低"})
group("爆炸靴","souvenir","item_dark_carnival_relic_proximity_mine","item_dark_carnival_affix_relic_proximity_mine_frequency",13306,{"每颗地雷距离"})
group("脉冲星爆炸","souvenir","item_dark_carnival_relic_pulsar_explosion","item_dark_carnival_affix_relic_pulsar_explosion_break_of_dawn_duration",13445,{"重锤数量","辰星破晓保持时间"})
group("全能之神的圆环","souvenir","item_dark_carnival_relic_purification","item_dark_carnival_affix_relic_purification_damage",12924,{"治疗转为伤害"})
group("全能之神的圆环","souvenir","item_dark_carnival_relic_purification","item_dark_carnival_affix_relic_purification_radius",13288,{"范围"})
group("焚火烙印","souvenir","item_dark_carnival_relic_pyrebrand","item_dark_carnival_affix_relic_pyrebrand_damage",12936,{"恢复转为伤害","最大生命值恢复"})
group("织焰者的火花","souvenir","item_dark_carnival_relic_pyromancers_flint","item_dark_carnival_affix_relic_pyromancers_flint_efficacy_pct",13277,{"涤罪之焰威力"})
group("量子指套","souvenir","item_dark_carnival_relic_quantum_knuckles","item_dark_carnival_affix_relic_quantum_knuckles_int",12967,{"每个敌人提供智力","分裂"})
group("狂暴乐队","souvenir","item_dark_carnival_relic_rage_band","item_dark_carnival_affix_relic_rage_band_rage_attack_damage_pct",13119,{"狂暴攻击伤害"})
group("狂暴旋翼","souvenir","item_dark_carnival_relic_raging_rotor","item_dark_carnival_affix_relic_raging_rotor_frenzy_duration",13123,{"癫狂持续时间"})
group("横行之爪","souvenir","item_dark_carnival_relic_rampage_paws","item_dark_carnival_affix_relic_rampage_paws_interval",13208,{"冷却时间降低"})
group("血腥战旗","souvenir","item_dark_carnival_relic_red_mist_war_drum","item_dark_carnival_affix_relic_red_mist_war_drum_active_duration",13027,{"主动效果持续时间","每次嘲讽增加护甲"})
group("共鸣打刀","souvenir","item_dark_carnival_relic_resonant_uchigatana","item_dark_carnival_affix_relic_resonant_uchigatana_width",13053,{"宽度加成","回音重斩 · 攻击次数","回音重斩 · 回音延迟"})
group("布鲁冯特之金辉光环","souvenir","item_dark_carnival_relic_resounding_gong","item_dark_carnival_affix_relic_resounding_gong_duration_attack_speed_damage",13499,{"混乱持续时间","混乱攻击速度","混乱额外伤害"})
group("无休之弹","souvenir","item_dark_carnival_relic_restless_round","item_dark_carnival_affix_relic_restless_round_duration",13059,{"亡魂持续时间","亡魂打击次数"})
group("亡魂护符","souvenir","item_dark_carnival_relic_revenant_charm","item_dark_carnival_affix_relic_revenant_charm_base_attack_time",13055,{"亡魂基础攻击间隔"})
group("回荡手套","souvenir","item_dark_carnival_relic_reverberating_gloves","item_dark_carnival_affix_relic_reverberating_gloves_attack_speed_pct",13096,{"护盾转为攻击速度"})
group("裂隙急救包","souvenir","item_dark_carnival_relic_rift_aid_kit","item_dark_carnival_affix_relic_rift_aid_kit_heal_pct",13094,{"异化伤害治疗"})
group("火箭装置","souvenir","item_dark_carnival_relic_rocket_rig","item_dark_carnival_affix_relic_rocket_rig_duration",12969,{"额外持续时间"})
group("皇家护卫肩带","souvenir","item_dark_carnival_relic_royal_escort_sash","item_dark_carnival_affix_relic_royal_escort_sash_barrier_multiplier",13186,{"护盾系数"})
group("神符宝库","souvenir","item_dark_carnival_relic_runic_infusion","item_dark_carnival_affix_relic_runic_infusion_interval",12970,{"冷却时间降低"})
group("神符宝库","souvenir","item_dark_carnival_relic_runic_infusion","item_dark_carnival_affix_relic_runic_infusion_effectiveness",12890,{"神符威力"})
group("神圣法衣","souvenir","item_dark_carnival_relic_sanctified_shroud","item_dark_carnival_affix_relic_sanctified_shroud_evasion_pct",13327,{"伤害转为护盾"})
group("短管枪筒","souvenir","item_dark_carnival_relic_sawed_off_barrel","item_dark_carnival_affix_relic_sawed_off_barrel_multiplier_distance",13076,{"减速倍数","伤害倍数","距离"})
group("散射棱镜","souvenir","item_dark_carnival_relic_scattering_prism","item_dark_carnival_affix_relic_scattering_prism_attacks_per_second",13402,{"每秒箭矢数"})
group("深海之足","souvenir","item_dark_carnival_relic_sea_legs","item_dark_carnival_affix_relic_sea_legs_power",12927,{"洪流伤害"})
group("种子连发器","souvenir","item_dark_carnival_relic_seed_repeater","item_dark_carnival_affix_relic_seed_repeater_chance",12971,{"爆栗出击几率"})
group("毒蛇挂坠","souvenir","item_dark_carnival_relic_serpent_locket","item_dark_carnival_affix_relic_serpent_locket_burst_damage_pct",12847,{"爆发伤害","驱散的负面效果数量"})
group("暗影牧师的祭披","souvenir","item_dark_carnival_relic_shadow_wave","item_dark_carnival_affix_relic_shadow_wave_damage",13316,{"治疗/伤害"})
group("暗影牧师的祭披","souvenir","item_dark_carnival_relic_shadow_wave","item_dark_carnival_affix_relic_shadow_wave_armor",13317,{"护甲改变","最大目标数"})
group("隼影护符","souvenir","item_dark_carnival_relic_shadowhawks_charm","item_dark_carnival_affix_relic_shadowhawks_charm_cooldown_reduction",12980,{"冷却时间减少","隐身持续时间"})
group("利爪撕碎者","souvenir","item_dark_carnival_relic_sharp_shredders","item_dark_carnival_affix_relic_sharp_shredders_base_stacks",13211,{"额外攻击次数"})
group("神秘商人的恩惠","souvenir","item_dark_carnival_relic_shopkeepers_favor","item_dark_carnival_affix_relic_shopkeepers_favor_rerolls",12918,{"免费重选次数"})
group("织机卫士的护腿","souvenir","item_dark_carnival_relic_shukuchi","item_dark_carnival_affix_relic_shukuchi_damage",13323,{"伤害"})
group("织机卫士的护腿","souvenir","item_dark_carnival_relic_shukuchi","item_dark_carnival_affix_relic_shukuchi_duration",13324,{"持续时间"})
group("侧翼机枪","souvenir","item_dark_carnival_relic_side_gunner","item_dark_carnival_affix_relic_side_gunner_gunners",12889,{"侧翼机枪数量"})
group("侧翼机枪","souvenir","item_dark_carnival_relic_side_gunner","item_dark_carnival_affix_relic_side_gunner_fire_rate",12838,{"攻击间隔"})
group("隐燃之魂","souvenir","item_dark_carnival_relic_smoldering_soul","item_dark_carnival_affix_relic_smoldering_soul_burn_power",12984,{"每层叠加烧灼威力"})
group("太阳能电池","souvenir","item_dark_carnival_relic_solar_battery","item_dark_carnival_affix_relic_solar_battery_bonuses",13446,{"持续时间","攻击速度加成"})
group("邪阳之镜","souvenir","item_dark_carnival_relic_solar_mirror","item_dark_carnival_affix_relic_solar_mirror_chill_damage_duration",13242,{"阳炎冲击范围","陨石烧灼伤害"})
group("备用线圈","souvenir","item_dark_carnival_relic_spare_coil","item_dark_carnival_affix_relic_spare_coil_attack_rate",13065,{"攻击间隔"})
group("幽影潜行者","souvenir","item_dark_carnival_relic_spectral_prowlers","item_dark_carnival_affix_relic_spectral_prowlers_speed",12913,{"移动速度加成"})
group("幽影潜行者","souvenir","item_dark_carnival_relic_spectral_prowlers","item_dark_carnival_affix_relic_spectral_prowlers_damage",12917,{"每秒伤害","敏捷伤害系数"})
group("怨血腺体","souvenir","item_dark_carnival_relic_spiteblood_gland","item_dark_carnival_affix_relic_spiteblood_gland_plague_damage_pct",13410,{"瘟疫伤害"})
group("怨血腺体","souvenir","item_dark_carnival_relic_spiteblood_gland","item_dark_carnival_affix_relic_spiteblood_gland_health_loss_pct",12850,{"生命损失临界值"})
group("碎裂之矢","souvenir","item_dark_carnival_relic_splintered_bolt","item_dark_carnival_affix_relic_splintered_bolt_damage",12985,{"额外光束数量"})
group("散射铁手","souvenir","item_dark_carnival_relic_spread_shooter","item_dark_carnival_affix_relic_spread_shooter_extra_targets",13087,{"额外目标数"})
group("弹跳之靴","souvenir","item_dark_carnival_relic_springstep_boots","item_dark_carnival_affix_relic_springstep_boots_fury_hits_duration",13132,{"狂怒威力","怒拳破延长"})
group("松鼠瞄准镜","souvenir","item_dark_carnival_relic_squirrel_scope","item_dark_carnival_affix_relic_squirrel_scope_spell_amp",12933,{"每个队长技能增强"})
group("唤星者之视","souvenir","item_dark_carnival_relic_starcallers_sight","item_dark_carnival_affix_relic_starcallers_sight_cast_range",12989,{"施法距离","最大持续施法时间"})
group("跺脚节拍器","souvenir","item_dark_carnival_relic_stomping_metronome","item_dark_carnival_affix_relic_stomping_metronome_frogstomp_damage_pct",12570,{"蛙力千钧伤害"})
group("石堂城护手","souvenir","item_dark_carnival_relic_stonehall_gauntlet","item_dark_carnival_affix_relic_stonehall_gauntlet_chance",12938,{"几率"})
group("风暴术师的护甲","souvenir","item_dark_carnival_relic_stormcrafters_armor","item_dark_carnival_affix_relic_stormcrafters_armor_invulnerability_knockback",12902,{"无敌持续时间","击退距离"})
group("风暴术师的护甲","souvenir","item_dark_carnival_relic_stormcrafters_armor","item_dark_carnival_affix_relic_stormcrafters_armor_damage",12903,{"伤害","智力转为伤害"})
group("史德利古尔之牙","souvenir","item_dark_carnival_relic_strygwyrs_tooth","item_dark_carnival_affix_relic_strygwyrs_tooth_heal",12885,{"击杀时最大生命值治疗"})
group("史德利古尔之牙","souvenir","item_dark_carnival_relic_strygwyrs_tooth","item_dark_carnival_affix_relic_strygwyrs_tooth_blood_rite",12883,{"血祭伤害","冷却时间降低"})
group("翻糖饼干","souvenir","item_dark_carnival_relic_sugarsnaps","item_dark_carnival_affix_relic_sugarsnaps_movement_speed_duration",13088,{"移动速度加成","持续时间","力量转为伤害"})
group("夺目之羽","souvenir","item_dark_carnival_relic_sun_beam","item_dark_carnival_affix_relic_sun_beam_damage",13307,{"光束持续时间","每秒伤害","每秒治疗量"})
group("夺目之羽","souvenir","item_dark_carnival_relic_sun_beam","item_dark_carnival_affix_relic_sun_beam_heal",13308,{"力量转为伤害","力量转为治疗"})
group("晴风细绳","souvenir","item_dark_carnival_relic_sunbreeze_twine","item_dark_carnival_affix_relic_sunbreeze_twine_buff_duration",13399,{"效果持续时间"})
group("旭日箭袋","souvenir","item_dark_carnival_relic_sunburst_quiver","item_dark_carnival_affix_relic_sunburst_quiver_charges",12836,{"箭袋加成"})
group("向阳铠甲","souvenir","item_dark_carnival_relic_sunward_armor","item_dark_carnival_affix_relic_sunward_armor_counter_chance",13447,{"反击几率"})
group("凤凰余烬","souvenir","item_dark_carnival_relic_supernova","item_dark_carnival_affix_relic_supernova_burn",13081,{"每秒烧灼伤害"})
group("凤凰余烬","souvenir","item_dark_carnival_relic_supernova","item_dark_carnival_affix_relic_supernova_egg",13282,{"眩晕时间","生命格数"})
group("绝唱乐谱","souvenir","item_dark_carnival_relic_swan_song_score","item_dark_carnival_affix_relic_swan_song_score_explosion_pct",13104,{"造成剩余伤害"})
group("钴蓝雪球","souvenir","item_dark_carnival_relic_tag_team","item_dark_carnival_affix_relic_tag_team_slow",13286,{"移动速度减缓","海象飞踢暴击伤害"})
group("钴蓝雪球","souvenir","item_dark_carnival_relic_tag_team","item_dark_carnival_affix_relic_tag_team_damage",13287,{"承受物理伤害","攻击速度减少"})
group("扎茹吉娜披风","souvenir","item_dark_carnival_relic_tailwind","item_dark_carnival_affix_relic_tailwind_speed",12968,{"每层叠加移动速度","每层叠加闪避"})
group("扎茹吉娜披风","souvenir","item_dark_carnival_relic_tailwind","item_dark_carnival_affix_relic_tailwind_duration",12973,{"持续时间"})
group("风暴束衣","souvenir","item_dark_carnival_relic_tempest_wraps","item_dark_carnival_affix_relic_tempest_wraps_cooldown_reduction",13175,{"脉冲冷却时间减少"})
group("基本法则之线","souvenir","item_dark_carnival_relic_tether","item_dark_carnival_affix_relic_tether_speed_restore",12897,{"移动速度加成","共享生命和魔法","羁绊魔法回复分享"})
group("基本法则之线","souvenir","item_dark_carnival_relic_tether","item_dark_carnival_affix_relic_tether_reach",12901,{"最大连接数","连接范围","失效距离"})
group("小船","souvenir","item_dark_carnival_relic_tiny_boat","item_dark_carnival_affix_relic_tiny_boat_factor",12930,{"小船系数"})
group("全面谴戒","souvenir","item_dark_carnival_relic_total_rebuke","item_dark_carnival_affix_relic_total_rebuke_bonus_knockback_distance",13407,{"额外距离"})
group("训练瞄准镜","souvenir","item_dark_carnival_relic_training_scope","item_dark_carnival_affix_relic_training_scope_captain_agility_gain",13078,{"每个队长阵亡获得敏捷","锥形伤害","每个队长阵亡额外暗杀伤害","每次击杀队长减少施法前摇"})
group("踏之爪","souvenir","item_dark_carnival_relic_trample_hooves","item_dark_carnival_affix_relic_trample_hooves_damage",12894,{"攻击伤害","范围"})
group("踏之爪","souvenir","item_dark_carnival_relic_trample_hooves","item_dark_carnival_affix_relic_trample_hooves_distance",12893,{"每次践踏距离"})
group("飞斧戏法","souvenir","item_dark_carnival_relic_trick_hatchets","item_dark_carnival_affix_relic_trick_hatchets_radius_bonus_pct_axe_count",13117,{"近战飞斧环绕半径","远程飞斧数量","冷却时间降低"})
group("独轮车","souvenir","item_dark_carnival_relic_unicycle","item_dark_carnival_affix_relic_unicycle_damage",12976,{"伤害","最大速度"})
group("魔霭面纱","souvenir","item_dark_carnival_relic_veil_of_avernus","item_dark_carnival_affix_relic_veil_of_avernus_barrier",12991,{"最大生命值护盾","冷却时间降低"})
group("魔霭面纱","souvenir","item_dark_carnival_relic_veil_of_avernus","item_dark_carnival_affix_relic_veil_of_avernus_explosion",12992,{"护盾转为伤害","爆炸范围"})
group("越界行者之衣","souvenir","item_dark_carnival_relic_veilwalkers_shroud","item_dark_carnival_affix_relic_veilwalkers_shroud_extension",13061,{"队长击杀延长","击杀延长"})
group("扭曲锯刃","souvenir","item_dark_carnival_relic_warped_saw","item_dark_carnival_affix_shredder_twisted_chakram_range",13412,{})
group("命运之轮","souvenir","item_dark_carnival_relic_wheel_of_fortune","item_dark_carnival_affix_relic_wheel_of_fortune_crit_multiplier",12104,{"致命一击伤害"})
group("瑞兹拉克的电锯","souvenir","item_dark_carnival_relic_whirling_death","item_dark_carnival_affix_relic_whirling_death_damage",13325,{"伤害","每棵树提供额外伤害"})
group("瑞兹拉克的电锯","souvenir","item_dark_carnival_relic_whirling_death","item_dark_carnival_affix_relic_whirling_death_attributes",13326,{"每层叠加护甲","每层生命恢复"})
group("旋风装置","souvenir","item_dark_carnival_relic_whirlwind_rig","item_dark_carnival_affix_relic_whirlwind_rig_whirling_death_pct",12837,{"死亡旋风威力"})
group("斯洛姆哨声","souvenir","item_dark_carnival_relic_wild_raptors","item_dark_carnival_affix_relic_wild_raptors_hawks",12947,{"猛禽数量"})
group("斯洛姆哨声","souvenir","item_dark_carnival_relic_wild_raptors","item_dark_carnival_affix_relic_wild_raptors_dive",12950,{"俯冲伤害","来自力量的俯冲伤害"})
group("僚机徽章","souvenir","item_dark_carnival_relic_wingmans_badge","item_dark_carnival_affix_relic_wingmans_badge_count",12977,{"僚机数量"})
group("光之球","souvenir","item_dark_carnival_relic_wisp_spirits","item_dark_carnival_affix_relic_wisp_spirits_count",13309,{"最高幽魂数量"})
group("光之球","souvenir","item_dark_carnival_relic_wisp_spirits","item_dark_carnival_affix_relic_wisp_spirits_damage",13310,{"爆炸伤害","属性总和爆炸伤害"})
group("巫师法杖","souvenir","item_dark_carnival_relic_wizards_staff","item_dark_carnival_affix_relic_wizards_staff_empower_pct",13440,{"每次施法伤害和范围"})
group("巫师法杖","souvenir","item_dark_carnival_relic_wizards_staff","item_dark_carnival_affix_relic_wizards_staff_empower_duration",13441,{"增强持续时间"})
group("物品基础属性","generic","item_dark_carnival_affix_item_stat_bonus","item_dark_carnival_affix_item_stat_bonus",12873,{"属性和被动加成"})
group("物品主动技能","generic","item_dark_carnival_affix_item_active_bonus","item_dark_carnival_affix_item_active_bonus",12874,{"主动技能加成"})
group("物品额外充能","generic","item_dark_carnival_affix_item_extra_charge","item_dark_carnival_affix_item_extra_charge",12875,{"额外充能次数"})
group("相邻增幅","generic","item_dark_carnival_affix_support_adjacent","item_dark_carnival_affix_support_adjacent",12876,{"相邻强化威力"})
group("强化增幅","generic","item_dark_carnival_affix_support_all","item_dark_carnival_affix_support_all",12877,{"强化威力"})
function M.item(title) return M.items[clean(title)] end
function M.souvenir(title) return M.souvenirs[clean(title)] end
local function effect(line)
    local s=clean(line):gsub('%s+',''):gsub('：',':'):gsub('％','%%'):gsub('−','-')
    -- Only strip complete numeric decorations, never digits within the label.
    s=s:gsub('^[+%-]?%d+%.?%d*%%?:?',''):gsub(':?[+%-]?%d+%.?%d*%%?$','')
    return s
end
local function equal(labels,lines)
    if #lines~=#labels then return false end
    for i=1,#labels do
        if effect(lines[i])~=effect(labels[i]) then return false end
    end
    return true
end
-- First result is the host (or generic ability). The second is a full record
-- ONLY on a unique group match. Missing source/effects never choose a tie.
function M.augment(title,lines,source)
    local groups=M.groups[clean(title)]
    if not groups then return nil,nil end
    lines=type(lines)=='table' and lines or {}
    local single,found,n=nil,nil,0
    for _,r in ipairs(groups) do
        if not source or source==r.kind or source==r.owner then
            if single==nil then single=r.owner elseif single~=r.owner then single=false end
            if equal(r.labels,lines) or (r.kind=='generic' and #lines==0) then
                n=n+1; found=r
            end
        end
    end
    if n==1 then return found.owner,found end
    if single then return single,nil end
    return nil,nil
end
return M

end
return function()
-- @generated by research/dark_carnival/tools
local SOUVENIR_TIER = {
	adepts_talon = "B", admirals_cutlass = "B", aether_echoes = "A", aggrons_lucky_tibia = "A", arcane_bolt = "A",
	arctic_coat = "S", attunement_core = "B", autocannon = "S", aviators_radio = "A", bandits_net = "A",
	barbed_plate = "A", bear_scouts_sash = "A", behemoths_sinew = "A", berserkers_blood = "B", berserkers_kit = "A",
	blade_dance = "A", bladed_fletchettes = "B", blastfire_wraith = "A", bloody_stew = "B", bombastic_ordnance = "A",
	bone_guard = "B", boomstick = "A", bottomless_gullet = "B", brightest_core = "S", bristleback = "B",
	bronze_legion_emblem = "S", captains_wheel = "S", caustic_finale = "A", celestial_saddle = "A",
	chaotic_sacrifice = "B", chilling_cane = "A", claddish_cutlass = "A", clasureme_cloak = "B", cluster_charge = "S",
	colosseum = "A", commanders_warhorn = "A", conifer_caltrops = "B", counter_helix = "A", curiosity = "C",
	damathryx_belt = "C", dancing_dragon = "C", dark_rift_scythe = "A", deadeye_flintlocks = "A", death_ward = "A",
	deploy_turrets = "A", dezun_charm = "B", dimensional_blade = "A", dirty_claws = "A", double_bubble = "B",
	dragon_shells = "A", drum_magazine = "B", eldwurms_heart = "A", emberfall_gauntlets = "B",
	executioners_whetstone = "B", false_prophets_manuscripts = "C", fatal_bonds = "A", fatespinners_threads = "B",
	fire_remnant = "C", flak_bombs = "S", flux_repulsor = "A", frenzied_whistle = "A", frogling_flippers = "A",
	froglings = "B", frostbite_skull = "A", frostbound_compass = "A", frosty_locket = "A", gatling_core = "B",
	goblins_greed = "A", gorgons_gem = "B", gravediggers_cloak = "B", gummy_vitamin = "B", healing_hammer = "B",
	healing_ward = "D", heavy_dice = "A", hexbloom_orchid = "A", holy_persuasion = "C", hypnotic_salts = "B",
	imperators_regalia = "B", ishkafels_kaleidoscope = "A", jaw_of_the_vile = "S", juxtapose = "B",
	kazurai_katana = "A", kraken_shell = "A", kraws_old_faithful = "B", legion_standard = "B", lifeline_chain = "C",
	lightning_hands = "A", mark = "B", medic_spring = "D", meteoric_lodestone = "S", miasma_fang = "A",
	miniature_igloo = "B", moon_glaive = "S", moonlit_fletching = "B", moonstrider_saddle = "C", napalm_array = "S",
	nesting_urn = "A", nishai_totem = "S", nothl_sigil = "B", old_pebble = "A", overload = "S", oyo_malt_draught = "B",
	planeshifting_gauntlets = "B", pocket_mirror = "A", porters_gauntlets = "A", prayer_beads = "C",
	proximity_mine = "B", purification = "B", pyrebrand = "B", pyromancers_flint = "A", quantum_knuckles = "A",
	rage_band = "B", raging_rotor = "A", rampage_paws = "A", red_mist_war_drum = "S", resonant_uchigatana = "A",
	resounding_gong = "A", restless_round = "B", revenant_charm = "A", reverberating_gloves = "B", rift_aid_kit = "C",
	rocket_rig = "A", royal_escort_sash = "B", runic_infusion = "B", sanctified_shroud = "B", sawed_off_barrel = "A",
	scattering_prism = "S", sea_legs = "A", seed_repeater = "A", serpent_locket = "B", shadow_wave = "B",
	shadowhawks_charm = "B", sharp_shredders = "A", shopkeepers_favor = "A", shukuchi = "C", side_gunner = "A",
	smoldering_soul = "A", solar_mirror = "C", spare_coil = "B", spectral_prowlers = "B", spiteblood_gland = "B",
	splintered_bolt = "A", spread_shooter = "A", springstep_boots = "B", squirrel_scope = "A", starcallers_sight = "S",
	stomping_metronome = "B", stonehall_gauntlet = "A", stormcrafters_armor = "B", strygwyrs_tooth = "A",
	sugarsnaps = "C", sun_beam = "B", sunbreeze_twine = "B", sunburst_quiver = "B", supernova = "C",
	swan_song_score = "A", tag_team = "B", tailwind = "B", tempest_wraps = "A", tether = "B", tiny_boat = "A",
	total_rebuke = "A", training_scope = "B", trample_hooves = "A", trick_hatchets = "A", unicycle = "D",
	veil_of_avernus = "A", veilwalkers_shroud = "B", warped_saw = "A", wheel_of_fortune = "A", whirling_death = "A",
	whirlwind_rig = "S", wild_raptors = "S", wingmans_badge = "S", wisp_spirits = "A", wizards_staff = "B",
}
local OPTION_TITLES = {
	scroll_dealer_random_affix = {"Random Augment", "Случайное улучшение", "Случайная примочка", "Случайный аффикс", "Случайный свиток"},
	scroll_dealer_cleanse = {"Cleanse", "Cleanse Tool", "Purge Curse", "Очистить", "Очищение", "Снять проклятие", "Инструмент очищения"},
	tubby_grow = {"Grow Augment", "Примочка роста", "Увеличение", "Рост", "Усилить улучшение", "Вырастить"},
	tubby_gold = {"Take the Gold", "Золото", "Взять золото", "Забрать золото"},
	ogre_magi_random_gold = {"Reach for the Chest", "Открыть шкатулку", "Потянуться к сундуку", "Открыть сундук"},
	tonko_aoe_bonus = {"Area of Effect Augment", "Keeno's Area of Effect", "Большие радиусы", "Область действия", "Радиус", "Улучшение радиуса"},
	tonko_cooldown_reduction = {"Cooldown Reduction Augment", "Keeno's Cooldown Reduction", "Быстрые перезарядки", "Перезарядка", "Снижение перезарядки", "Уменьшение перезарядки"},
	tonko_gold = {"Take the Gold", "Золото", "Взять золото", "Забрать золото"},
	bashy_gold = {"Take the Gold", "Золото", "Взять золото", "Забрать золото"},
	splashy_gold = {"Take the Gold", "Золото", "Взять золото", "Забрать золото"},
	zappy_spell_amp = {"Spell Amplification Augment", "Усиление заклинаний", "Урон от заклинаний"},
	zappy_magic_resistance = {"Magic Resistance Augment", "Сопротивление магии", "Сопротивление магическому урону"},
	zappy_gold = {"Take the Gold", "Золото", "Взять золото", "Забрать золото"},
	augment_smith_collect = {"Collect", "Claim", "Retrieve", "Забрать", "Получить", "Забрать предмет"},
	augment_smith_fill = {"Fill Augment Slots", "Заполнить слоты примочек", "Заполнить ячейки примочек", "Заполнить гнёзда примочек", "Вставить примочки", "Заполнить ячейки", "Заполнить слоты", "Заполнить гнёзда"},
	augment_tuner_reroll = {"Tune Augments", "Reroll Augments", "Настроить примочки", "Настройка примочек", "Перенастроить примочки", "Перековать примочки", "Сменить примочку", "Изменить примочку", "Улучшить примочку", "Подкрутить примочки", "Настроить улучшения", "Перековать", "Перенастроить"},
	ditto_duplicate = {"Duplicate Augment", "Дублировать примочку", "Скопировать примочку", "Копия примочки", "Дублировать", "Скопировать", "Копия улучшения"},
	doozy_universal_amplifier = {"Augment Amplifier", "Усилитель примочек", "Универсальный усилитель примочек", "Усилитель улучшений", "Универсальный усилитель"},
	doozy_item_extra_charge = {"+1 Item Charge augment", "Item Extra Charge", "Extra Charge", "Примочка +1 заряд", "+1 заряд", "Дополнительный заряд", "Второй заряд"},
	egg_keeper_take_egg = {"Take the Egg", "Accept the Egg", "Carry the Egg", "Hold the Egg", "Взять яйцо", "Забрать яйцо", "Принять яйцо", "Взять"},
	egg_keeper_turn_in_egg = {"TURN IN THE EGG", "Hand in the Egg", "Return the Egg", "Give the Egg", "Hatch the Egg", "СДАТЬ ЯЙЦО", "ВЕРНУТЬ ЯЙЦО", "ОТДАТЬ ЯЙЦО", "ПЕРЕДАТЬ ЯЙЦО", "ВЫСИДЕТЬ ЯЙЦО", "ОТДАТЬ", "СДАТЬ"},
	rubick_buy_item_dark_carnival_tome_of_aghanim = {"Buy a Tome of Aghanim", "Купить Tome of Aghanim", "Книга Аганима", "Купить книгу Аганима", "Фолиант Аганима"},
}
-- shop card titles, upper-cased, EN and RU, to item names
-- Dark Carnival tool titles; price must come from the visible offer.
local ITEM_BY_TITLE = {
    ["强化升级工具"] = "item_dark_carnival_socket_tool_upgrade",
    ["强化净化工具"] = "item_dark_carnival_socket_tool_cleanse",
    ["AUGMENT CLEANSER"] = "item_dark_carnival_socket_tool_cleanse",
	["万灵药水"] = "item_elixer",
	["三元重戟"] = "item_trident",
	["不朽之守护"] = "item_aegis",
	["丰饶之环"] = "item_cornucopia",
	["仁慈与恩泽"] = "item_muertas_gun",
	["仙灵之火"] = "item_faerie_fire",
	["仙灵榴弹"] = "item_paintball",
	["侦察·岗哨守卫"] = "item_ward_dispenser",
	["侦察守卫"] = "item_ward_observer",
	["先哲之石"] = "item_seer_stone",
	["先祖的财富"] = "item_ofrenda_pledge",
	["净化药水"] = "item_clarity",
	["净魂之刃"] = "item_diffusal_blade",
	["凌厉长鞭"] = "item_bullwhip",
	["凝魂之露"] = "item_infused_raindrop",
	["刃甲"] = "item_blade_mail",
	["利维坦的鱼"] = "item_tidehunter_fish",
	["刷新球碎片"] = "item_refresher_shard",
	["占卜之铲"] = "item_ofrenda_shovel",
	["双面币"] = "item_doubloon",
	["古龙诗集"] = "item_eldwurms_edda",
	["召回之石"] = "item_stone_of_recall",
	["否决坠饰"] = "item_nullifier",
	["咒术师触媒"] = "item_dc_conjurers_catalyst",
	["回城卷轴"] = "item_tpscroll",
	["图纸（Eul的神圣法杖）"] = "item_recipe_cyclone",
	["图纸（三元重戟）"] = "item_recipe_trident",
	["图纸（代达罗斯之殇）"] = "item_recipe_greater_crit",
	["图纸（以太透镜）"] = "item_recipe_aether_lens",
	["图纸（克莱拉牧杖）"] = "item_recipe_crellas_crozier",
	["图纸（净魂之刃）"] = "item_recipe_diffusal_blade",
	["图纸（刃甲）"] = "item_recipe_blade_mail",
	["图纸（刷新球）"] = "item_recipe_refresher",
	["图纸（卫士胫甲）"] = "item_recipe_guardian_greaves",
	["图纸（原力法杖）"] = "item_recipe_force_staff",
	["图纸（双蛇杖）"] = "item_recipe_caduceus",
	["图纸（否决坠饰）"] = "item_recipe_nullifier",
	["图纸（圣剑）"] = "item_recipe_rapier",
	["图纸（圣化护服）"] = "item_recipe_consecrated_wraps",
	["图纸（圣斧）"] = "item_recipe_devastator",
	["图纸（圣洁吊坠）"] = "item_recipe_holy_locket",
	["图纸（夜叉）"] = "item_recipe_yasha",
	["图纸（天堂之戟）"] = "item_recipe_heavens_halberd",
	["图纸（天崩）"] = "item_recipe_fallen_sky",
	["图纸（奥术鞋）"] = "item_recipe_arcane_boots",
	["图纸（宽容之靴）"] = "item_recipe_boots_of_bearing",
	["图纸（寒铁钢爪）"] = "item_recipe_iron_talon",
	["图纸（巫师之刃）"] = "item_recipe_witch_blade",
	["图纸（希瓦的守护）"] = "item_recipe_shivas_guard",
	["图纸（幻影斧）"] = "item_recipe_manta",
	["图纸（弗拉迪米尔的祭品）"] = "item_recipe_vladmir",
	["图纸（强袭胸甲）"] = "item_recipe_assault",
	["图纸（影之灵龛）"] = "item_recipe_urn_of_shadows",
	["图纸（微光披风）"] = "item_recipe_glimmer_cape",
	["图纸（怨灵系带）"] = "item_recipe_wraith_band",
	["图纸（怪蛇之息）"] = "item_recipe_hydras_breath",
	["图纸（恐鳌之心）"] = "item_recipe_heart",
	["图纸（恢复头巾）"] = "item_recipe_headdress",
	["图纸（慧光）"] = "item_recipe_kaya",
	["图纸（慧夜对剑）"] = "item_recipe_yasha_and_kaya",
	["图纸（护腕）"] = "item_recipe_bracer",
	["图纸（撒旦之邪力）"] = "item_recipe_satanic",
	["图纸（支配头盔）"] = "item_recipe_helm_of_the_dominator",
	["图纸（散华）"] = "item_recipe_sange",
	["图纸（散慧对剑）"] = "item_recipe_kaya_and_sange",
	["图纸（散魂剑）"] = "item_recipe_disperser",
	["图纸（斯嘉蒂之眼）"] = "item_recipe_skadi",
	["图纸（林肯法球）"] = "item_recipe_sphere",
	["图纸（梅肯斯姆）"] = "item_recipe_mekansm",
	["图纸（死灵书）"] = "item_recipe_necronomicon",
	["图纸（水晶剑）"] = "item_recipe_lesser_crit",
	["图纸（永世法衣）"] = "item_recipe_eternal_shroud",
	["图纸（永恒之盘）"] = "item_recipe_aeon_disk",
	["图纸（洞察烟斗）"] = "item_recipe_pipe",
	["图纸（深渊之刃）"] = "item_recipe_abyssal_blade",
	["图纸（清莲宝珠）"] = "item_recipe_lotus_orb",
	["图纸（漩涡）"] = "item_recipe_maelstrom",
	["图纸（灵匣）"] = "item_recipe_phylactery",
	["图纸（灵魂之戒）"] = "item_recipe_soul_ring",
	["图纸（炎阳纹章）"] = "item_recipe_solar_crest",
	["图纸（狂战斧）"] = "item_recipe_bfury",
	["图纸（猎鹰战刃）"] = "item_recipe_falcon_blade",
	["图纸（玄冥盾牌）"] = "item_recipe_buckler",
	["图纸（王者之戒）"] = "item_recipe_ring_of_basilius",
	["图纸（玲珑心）"] = "item_recipe_octarine_core",
	["图纸（瑞斯图尔的奉献）"] = "item_recipe_ristuls_devotion",
	["图纸（疯狂面具）"] = "item_recipe_mask_of_madness",
	["图纸（白银之锋）"] = "item_recipe_silver_edge",
	["图纸（盛势闪光）"] = "item_recipe_overwhelming_blink",
	["图纸（破天之矛）"] = "item_recipe_skypiercer",
	["图纸（碎颅锤）"] = "item_recipe_basher",
	["图纸（秘奥闪光）"] = "item_recipe_arcane_blink",
	["图纸（空灵挂件）"] = "item_recipe_null_talisman",
	["图纸（精之灵器）"] = "item_recipe_essence_distiller",
	["图纸（紫怨）"] = "item_recipe_orchid",
	["图纸（纷争面纱）"] = "item_recipe_veil_of_discord",
	["图纸（绝刃）"] = "item_recipe_dc_khanda",
	["图纸（统御头盔）"] = "item_recipe_helm_of_the_overlord",
	["图纸（缚灵索）"] = "item_recipe_gungir",
	["图纸（腐蚀之珠）"] = "item_recipe_orb_of_corrosion",
	["图纸（莫尔迪基安的臂章）"] = "item_recipe_armlet",
	["图纸（虚灵之刃）"] = "item_recipe_ethereal_blade",
	["图纸（血棘）"] = "item_recipe_bloodthorn",
	["图纸（血精石）"] = "item_recipe_bloodstone",
	["图纸（行家阵列）"] = "item_recipe_specialists_array",
	["图纸（赤红甲）"] = "item_recipe_crimson_guard",
	["图纸（辉耀）"] = "item_recipe_radiance",
	["图纸（达贡之神力）"] = "item_recipe_dagon",
	["图纸（迅疾闪光）"] = "item_recipe_swift_blink",
	["图纸（迈达斯之手）"] = "item_recipe_hand_of_midas",
	["图纸（远行鞋）"] = "item_recipe_travel_boots",
	["图纸（邪恶镰刀）"] = "item_recipe_sheepstick",
	["图纸（金箍棒）"] = "item_recipe_monkey_king_bar",
	["图纸（锻星炉）"] = "item_recipe_starforge",
	["图纸（长盾）"] = "item_recipe_pavise",
	["图纸（阿哈利姆魔晶已消耗）"] = "item_recipe_aghanims_shard_2",
	["图纸（阿哈利姆魔晶）"] = "item_recipe_aghanims_shard",
	["图纸（阿托斯之棍）"] = "item_recipe_rod_of_atos",
	["图纸（陨星锤）"] = "item_recipe_meteor_hammer",
	["图纸（雷神之锤）"] = "item_recipe_mjollnir",
	["图纸（静谧之鞋）"] = "item_recipe_tranquil_boots",
	["图纸（韧鼓）"] = "item_recipe_ancient_janggo",
	["图纸（风之杖）"] = "item_recipe_wind_waker",
	["图纸（飓风长戟）"] = "item_recipe_hurricane_pike",
	["图纸（魂之灵瓮）"] = "item_recipe_spirit_vessel",
	["图纸（魔杖）"] = "item_recipe_magic_wand",
	["图纸（魔龙枪）"] = "item_recipe_dragon_lance",
	["图纸（鱼叉）"] = "item_recipe_harpoon",
	["图纸（黑皇杖）"] = "item_recipe_black_king_bar",
	["圆盾"] = "item_stout_shield",
	["圣剑"] = "item_rapier",
	["圣洁吊坠"] = "item_holy_locket",
	["大战斗号角"] = "item_horn_of_battle_greater",
	["大疗伤莲花"] = "item_great_famango",
	["天堂之戟"] = "item_heavens_halberd",
	["天赐华冠"] = "item_dc_divine_regalia",
	["天鹰之戒"] = "item_ring_of_aquila",
	["失节华冠"] = "item_dc_divine_regalia_broken",
	["奥术指环"] = "item_arcane_ring",
	["奶酪"] = "item_cheese",
	["奶酪块"] = "item_royale_with_cheese",
	["学徒之礼"] = "item_pupils_gift",
	["宁静种籽"] = "item_seeds_of_serenity",
	["安全泡泡"] = "item_safety_bubble",
	["寂灭"] = "item_dc_stygian_desolator",
	["小贪魔太妃糖"] = "item_halloween_candy_corn",
	["岗哨守卫"] = "item_ward_sentry",
	["崎岖外衣"] = "item_craggy_coat",
	["巨大疗伤莲花"] = "item_greater_famango",
	["巨神残铁"] = "item_titan_sliver",
	["平世剑"] = "item_the_leveller",
	["幻术师披风"] = "item_illusionsts_cape",
	["幽冥披巾"] = "item_nether_shawl",
	["影之灵龛"] = "item_urn_of_shadows",
	["影刃"] = "item_invis_sword",
	["怨灵之契"] = "item_wraith_pact",
	["恐鳌之心"] = "item_heart",
	["战斗号角"] = "item_horn_of_battle",
	["托莫干伞盖"] = "item_foragers_mana",
	["挑战头巾"] = "item_hood_of_defiance",
	["挚爱回忆"] = "item_dc_ofrenda",
	["支配头盔"] = "item_helm_of_the_dominator",
	["散魂剑"] = "item_disperser",
	["无知小帽"] = "item_witless_shako",
	["显影之尘"] = "item_dust",
	["暗影邪典"] = "item_book_of_shadows",
	["暗淡胸针"] = "item_faded_broach",
	["机械之心"] = "item_ex_machina",
	["林地神行靴"] = "item_woodland_striders",
	["林肯法球"] = "item_sphere",
	["林野长弓"] = "item_dc_grove_bow",
	["标枪"] = "item_javelin",
	["树之祭祀"] = "item_tango",
	["树之祭祀（共享）"] = "item_tango_single",
	["永世法衣"] = "item_eternal_shroud",
	["永恒之盘"] = "item_aeon_disk",
	["治疗药膏"] = "item_flask",
	["活力伞菌"] = "item_foragers_health",
	["海洋之心"] = "item_ocean_heart",
	["深渊之刃"] = "item_abyssal_blade",
	["清莲宝珠"] = "item_lotus_orb",
	["火焰斗篷"] = "item_cloak_of_flames",
	["灵魂之戒"] = "item_soul_ring",
	["炎龙之鳞"] = "item_dragon_scale",
	["烈士鳞甲"] = "item_martyrs_plate",
	["狂石包"] = "item_madstone_bundle",
	["疗伤莲花"] = "item_famango",
	["白银之锋"] = "item_silver_edge",
	["真视宝石"] = "item_gem",
	["知识之书"] = "item_tome_of_knowledge",
	["破天之矛"] = "item_skypiercer",
	["碎颅锤"] = "item_basher",
	["神镜盾"] = "item_mirror_shield",
	["祭台"] = "item_dc_ofrenda",
	["笨拙渔网"] = "item_clumsy_net",
	["第1级代币"] = "item_tier1_token",
	["第2级代币"] = "item_tier2_token",
	["第3级代币"] = "item_tier3_token",
	["第4级代币"] = "item_tier4_token",
	["第5级代币"] = "item_tier5_token",
	["第三只眼"] = "item_third_eye",
	["简朴短帽"] = "item_ascetic_cap",
	["精之灵器"] = "item_essence_distiller",
	["统御头盔"] = "item_helm_of_the_overlord",
	["维修器具"] = "item_repair_kit",
	["维齐尔之眼"] = "item_eye_of_the_vizier",
	["聚合神符"] = "item_fusion_rune",
	["肉山的战旗"] = "item_roshans_banner",
	["腐蚀之珠"] = "item_orb_of_corrosion",
	["艾维娜之羽"] = "item_avianas_feather",
	["芒果树"] = "item_mango_tree",
	["蒲公英护符"] = "item_dandelion_amulet",
	["蜂王浆"] = "item_royal_jelly",
	["血腥投带"] = "item_bloodslinger",
	["血腥榴弹"] = "item_blood_grenade",
	["行巫之祸"] = "item_heavy_blade",
	["诡计之雾"] = "item_smoke_of_deceit",
	["贤者石"] = "item_philosophers_stone",
	["迈达斯之手"] = "item_hand_of_midas",
	["远行鞋"] = "item_travel_boots",
	["追击之矛"] = "item_lance_of_pursuit",
	["遗迹守护者"] = "item_ancient_guardian",
	["邪恶镰刀"] = "item_sheepstick",
	["金袋"] = "item_furion_gold_bag",
	["铁树之木"] = "item_ironwood_tree",
	["铁树坚果"] = "item_foragers_stats",
	["铁树枝干"] = "item_branches",
	["银闪护符"] = "item_quicksilver_amulet",
	["长大"] = "item_dark_carnival_affix_event_npc_tiny_grow",
	["闪灵"] = "item_flicker",
	["阿哈利姆之书"] = "item_tome_of_aghanim",
	["阿哈利姆福佑"] = "item_ultimate_scepter_2",
	["阿哈利姆福佑 - 肉山"] = "item_ultimate_scepter_roshan",
	["阿哈利姆魔晶 - 消耗品"] = "item_aghanims_shard_roshan",
	["附魂面具"] = "item_possessed_mask",
	["集光器"] = "item_light_collector",
	["集束炸弹"] = "item_dc_cluster_bomb",
	["雷火弹"] = "item_black_powder_bag",
	["静滞陷阱"] = "item_dc_tesla_coil",
	["风暴宝器"] = "item_stormcrafter",
	["食人魔海豹图腾"] = "item_dc_ogre_seal_totem",
	["驱邪护符"] = "item_grisgris",
	["高级仙灵之火"] = "item_greater_faerie_fire",
	["魂之灵瓮"] = "item_spirit_vessel",
	["魔杖"] = "item_magic_wand",
	["魔棒"] = "item_magic_stick",
	["魔法芒果"] = "item_enchanted_mango",
	["魔瓶"] = "item_bottle",
	["魔童之爪"] = "item_dc_imp_claw",

	-- 7.41 / 7.42 component items missing from older generated table (fixes Arcane Boots, Blade Mail, Gleipnir, etc.)
	["WIZARD HAT"] = "item_wizard_hat",
	["WIZARD'S HAT"] = "item_wizard_hat",
	["ШЛЯПА ВОЛШЕБНИКА"] = "item_wizard_hat",
	["КОЛПАК ВОЛШЕБНИКА"] = "item_wizard_hat",
	["SHAWL"] = "item_shawl",
	["ШАЛЬ"] = "item_shawl",
	["SPLINTMAIL"] = "item_splintmail",
	["ПЛАСТИНЧАТАЯ КОЛЬЧУГА"] = "item_splintmail",
	["ЛАМЕЛЛЯРНЫЙ ДОСПЕХ"] = "item_splintmail",
	["CHASM STONE"] = "item_chasm_stone",
	["КАМЕНЬ БЕЗДНЫ"] = "item_chasm_stone",
	["PELT OF THE OLD WOLF"] = "item_pelt_of_the_old_wolf",
	["VAMPIRE FANGS"] = "item_vampire_fangs",
	["КЛЫКИ ВАМПИРА"] = "item_vampire_fangs",
	["DAGON 5"] = "item_dagon_5",
	["NECRONOMICON 2"] = "item_necronomicon_2",
	["NECRONOMICON 3"] = "item_necronomicon_3",
	["ABYSSAL BLADE"] = "item_abyssal_blade",
	["ABYSSAL BLADE RECIPE"] = "item_recipe_abyssal_blade",
	["ACORN SHOT TOME"] = "item_dc_acorn_shot_tome",
	["ADEPT'S TALON"] = "item_dark_carnival_relic_adepts_talon",
	["ADJACENT AMPLIFIER"] = "item_dark_carnival_affix_support_adjacent",
	["ADMIRAL'S CUTLASS"] = "item_dark_carnival_relic_admirals_cutlass",
	["AEGIS OF THE IMMORTAL"] = "item_aegis",
	["AEON DISK"] = "item_aeon_disk",
	["AEON DISK RECIPE"] = "item_recipe_aeon_disk",
	["AETHER ECHOES"] = "item_dark_carnival_relic_aether_echoes",
	["AETHER LENS"] = "item_aether_lens",
	["AETHER LENS RECIPE"] = "item_recipe_aether_lens",
	["AGGRON'S LUCKY TIBIA"] = "item_dark_carnival_relic_aggrons_lucky_tibia",
	["AGHANIM'S BLESSING"] = "item_ultimate_scepter_2",
	["AGHANIM'S BLESSING - ROSHAN"] = "item_ultimate_scepter_roshan",
	["AGHANIM'S BLESSING RECIPE"] = "item_recipe_ultimate_scepter_2",
	["AGHANIM'S BLESSING — РОШАН"] = "item_ultimate_scepter_roshan",
	["AGHANIM'S SCEPTER"] = "item_ultimate_scepter",
	["AGHANIM'S SHARD"] = "item_aghanims_shard",
	["AGHANIM'S SHARD - CONSUMABLE"] = "item_aghanims_shard_roshan",
	["AGHANIM'S SHARD CONSUMED RECIPE"] = "item_recipe_aghanims_shard_2",
	["AGHANIM'S SHARD RECIPE"] = "item_recipe_aghanims_shard",
	["AGHANIM'S SHARD — РОШАН"] = "item_aghanims_shard_roshan",
	["AGHANIM'S TOME"] = "item_dark_carnival_aghanims_tome",
	["AIUSHTHA'S PENDANT"] = "item_dark_carnival_relic_holy_persuasion",
	["ANCIENT GUARDIAN"] = "item_ancient_guardian",
	["APEX"] = "item_dc_apex",
	["ARCANE BLINK"] = "item_arcane_blink",
	["ARCANE BLINK RECIPE"] = "item_recipe_arcane_blink",
	["ARCANE BOOTS"] = "item_arcane_boots",
	["ARCANE BOOTS RECIPE"] = "item_recipe_arcane_boots",
	["ARCANE RING"] = "item_arcane_ring",
	["VERMILLION ROBE"] = "item_dc_vermillion_robe",
	["VERMILLION ROBE RECIPE"] = "item_recipe_dc_vermillion_robe",
	["РЕЦЕПТ: VERMILLION ROBE"] = "item_recipe_dc_vermillion_robe",
	["ARCANIST'S ARMOR"] = "item_dc_arcanists_armor",
	["ARCANIST'S ARMOR RECIPE"] = "item_recipe_dc_arcanists_armor",
	["РЕЦЕПТ: ARCANIST'S ARMOR"] = "item_recipe_dc_arcanists_armor",
	["ARCTIC COAT"] = "item_dark_carnival_relic_arctic_coat",
	["ARMLET OF MORDIGGIAN"] = "item_armlet",
	["ARMLET OF MORDIGGIAN RECIPE"] = "item_recipe_armlet",
	["ASCETIC'S CAP"] = "item_ascetic_cap",
	["ASSAULT CUIRASS"] = "item_assault",
	["ASSAULT CUIRASS RECIPE"] = "item_recipe_assault",
	["ATTUNEMENT CORE"] = "item_dark_carnival_relic_attunement_core",
	["AUGMENT"] = "item_dark_carnival_enchantment_paper",
	["AUGMENT AMPLIFIER"] = "item_dark_carnival_affix_support_all",
	["AUGMENT DUPLICATOR"] = "item_dark_carnival_socket_tool_duplicate",
	["AUGMENT EXTRACTOR"] = "item_dark_carnival_socket_tool_extract",
	["AUGMENT UPGRADER"] = "item_dark_carnival_socket_tool_upgrade",
	["AUTOCANNON"] = "item_dark_carnival_relic_autocannon",
	["AVIANA'S FEATHER"] = "item_avianas_feather",
	["AVIATOR'S RADIO"] = "item_dark_carnival_relic_aviators_radio",
	["AXE"] = "item_dark_carnival_relic_counter_helix",
	["AZIYOG SCYTHE"] = "item_dark_carnival_relic_dark_rift_scythe",
	["AZWRAITH'S SPEAR"] = "item_dark_carnival_relic_juxtapose",
	["BAG OF GOLD"] = "item_furion_gold_bag",
	["BALL OF LIGHT"] = "item_dark_carnival_relic_wisp_spirits",
	["BALLISTA"] = "item_dc_ballista",
	["BALLISTA RECIPE"] = "item_recipe_dc_ballista",
	["BAND OF ELVENSKIN"] = "item_boots_of_elves",
	["BANDIT'S ARBALEST"] = "item_dc_bandits_arbalest",
	["BANDIT'S NET"] = "item_dark_carnival_relic_bandits_net",
	["BARBED PLATE"] = "item_dark_carnival_relic_barbed_plate",
	["BATTLE FURY"] = "item_bfury",
	["BATTLE FURY RECIPE"] = "item_recipe_bfury",
	["BEAR SCOUT'S SASH"] = "item_dark_carnival_relic_bear_scouts_sash",
	["BEHEMOTH'S SINEW"] = "item_dark_carnival_relic_behemoths_sinew",
	["BELOVED MEMORY"] = "item_dc_ofrenda",
	["BELT OF STRENGTH"] = "item_belt_of_strength",
	["BERSERKER'S KIT"] = "item_dark_carnival_relic_berserkers_kit",
	["BLACK GRIMOIRE\\N(WARLOCK)"] = "item_black_grimoire",
	["BLACK KING BAR"] = "item_black_king_bar",
	["BLACK KING BAR RECIPE"] = "item_recipe_black_king_bar",
	["BLADE MAIL"] = "item_blade_mail",
	["BLADE MAIL RECIPE"] = "item_recipe_blade_mail",
	["BLADE OF ALACRITY"] = "item_blade_of_alacrity",
	["BLADED FLETCHETTES"] = "item_dark_carnival_relic_bladed_fletchettes",
	["BLADES OF ATTACK"] = "item_blades_of_attack",
	["BLAST RIG"] = "item_black_powder_bag",
	["BLASTFIRE WRAITH"] = "item_dark_carnival_relic_blastfire_wraith",
	["BLINK DAGGER"] = "item_blink",
	["BLITZ KNUCKLES"] = "item_blitz_knuckles",
	["BLOCK OF CHEESE"] = "item_royale_with_cheese",
	["BLOOD GRENADE"] = "item_blood_grenade",
	["BLOODSLINGER"] = "item_bloodslinger",
	["BLOODSTONE"] = "item_bloodstone",
	["BLOODSTONE RECIPE"] = "item_recipe_bloodstone",
	["BLOODTHORN"] = "item_bloodthorn",
	["BLOODTHORN RECIPE"] = "item_recipe_bloodthorn",
	["BLOODY BANNER"] = "item_dark_carnival_relic_red_mist_war_drum",
	["BLOODY STEW"] = "item_dark_carnival_relic_bloody_stew",
	["BOMBASTIC ORDNANCE"] = "item_dark_carnival_relic_bombastic_ordnance",
	["BOOK OF SHADOWS"] = "item_book_of_shadows",
	["BOOK OF THE DEAD"] = "item_necronomicon_4",
	["BOOMSTICK"] = "item_dark_carnival_relic_boomstick",
	["BOOTS OF BEARING"] = "item_boots_of_bearing",
	["BOOTS OF BEARING RECIPE"] = "item_recipe_boots_of_bearing",
	["BOOTS OF SPEED"] = "item_boots",
	["BOOTS OF TRAVEL"] = "item_travel_boots",
	["BOOTS OF TRAVEL 2"] = "item_travel_boots_2",
	["BOOTS OF TRAVEL RECIPE"] = "item_recipe_travel_boots",
	["BOTTLE"] = "item_bottle",
	["BOTTOMLESS GULLET"] = "item_dark_carnival_relic_bottomless_gullet",
	["BRACER"] = "item_bracer",
	["BRACER RECIPE"] = "item_recipe_bracer",
	["BRIGHT FEATHER"] = "item_dark_carnival_relic_sun_beam",
	["BRIGHTEST CORE"] = "item_dark_carnival_relic_brightest_core",
	["BROADSWORD"] = "item_broadsword",
	["BRONZE LEGION EMBLEM"] = "item_dark_carnival_relic_bronze_legion_emblem",
	["BRONZE LEGION GAUNTLETS"] = "item_dc_bronze_legion_gauntlets",
	["BROOM HANDLE"] = "item_broom_handle",
	["BROOM HANDLE RECIPE"] = "item_recipe_broom_handle",
	["BUCKLER"] = "item_buckler",
	["BUCKLER RECIPE"] = "item_recipe_buckler",
	["BULLWHIP"] = "item_bullwhip",
	["BULUPHONT'S AUREAL HALO"] = "item_dark_carnival_relic_resounding_gong",
	["BUSHWHACK TOME"] = "item_dc_bushwhack_tome",
	["BUTTERFLY"] = "item_butterfly",
	["CADUCEUS"] = "item_caduceus",
	["CADUCEUS RECIPE"] = "item_recipe_caduceus",
	["CALMING MASK"] = "item_dark_carnival_relic_healing_ward",
	["CAPTAIN'S WHEEL"] = "item_dark_carnival_relic_captains_wheel",
	["CELESTIAL SADDLE"] = "item_dark_carnival_relic_celestial_saddle",
	["CHAINMAIL"] = "item_chainmail",
	["CHAOTIC SACRIFICE"] = "item_dark_carnival_relic_chaotic_sacrifice",
	["CHEESE"] = "item_cheese",
	["CHILLING CANE"] = "item_dark_carnival_relic_chilling_cane",
	["CIRCLET"] = "item_circlet",
	["CIRCLET OF THE OMNISCIENCE"] = "item_dark_carnival_relic_purification",
	["CLADDISH CUTLASS"] = "item_dark_carnival_relic_claddish_cutlass",
	["CLARITY"] = "item_clarity",
	["CLASZUREME CLOAK"] = "item_dark_carnival_relic_clasureme_cloak",
	["CLAYMORE"] = "item_claymore",
	["CLOAK"] = "item_cloak",
	["CLOAK OF FLAMES"] = "item_cloak_of_flames",
	["CLUMSY NET"] = "item_clumsy_net",
	["CLUSTER BOMB"] = "item_dc_cluster_bomb",
	["CLUSTER CHARGE"] = "item_dark_carnival_relic_cluster_charge",
	["COLOSSEUM"] = "item_dark_carnival_relic_colosseum",
	["COMMANDER'S WARHORN"] = "item_dark_carnival_relic_commanders_warhorn",
	["CONIFER CALTROPS"] = "item_dark_carnival_relic_conifer_caltrops",
	["CONJURER'S CATALYST"] = "item_dc_conjurers_catalyst",
	["CONSECRATED WRAPS"] = "item_consecrated_wraps",
	["CONSECRATED WRAPS RECIPE"] = "item_recipe_consecrated_wraps",
	["CORNUCOPIA"] = "item_cornucopia",
	["CRAGGY COAT"] = "item_craggy_coat",
	["CRELLA'S CROZIER"] = "item_crellas_crozier",
	["CRELLA'S CROZIER RECIPE"] = "item_recipe_crellas_crozier",
	["CRIMSON GUARD"] = "item_crimson_guard",
	["CRIMSON GUARD RECIPE"] = "item_recipe_crimson_guard",
	["CROWN"] = "item_crown",
	["CRUSADER'S SABATONS"] = "item_dc_crusaders_sabatons",
	["CRYSTALYS"] = "item_lesser_crit",
	["CRYSTALYS RECIPE"] = "item_recipe_lesser_crit",
	["DAEDALUS"] = "item_greater_crit",
	["DAEDALUS RECIPE"] = "item_recipe_greater_crit",
	["DAGON"] = "item_dagon",
	["DAGON RECIPE"] = "item_recipe_dagon",
	["DAMATHRYX' BELT"] = "item_dark_carnival_relic_damathryx_belt",
	["DANDELION AMULET"] = "item_dandelion_amulet",
	["DEADEYE FLINTLOCKS"] = "item_dark_carnival_relic_deadeye_flintlocks",
	["DEMOLITIONIST'S BOOTS"] = "item_dc_demolitionists_boots",
	["DEMOLITIONIST'S BOOTS RECIPE"] = "item_recipe_dc_demolitionists_boots",
	["DEMON EDGE"] = "item_demon_edge",
	["DESOLATOR"] = "item_desolator",
	["DEVIL'S WILL"] = "item_dc_devils_will",
	["DEVIL'S WILL RECIPE"] = "item_recipe_dc_devils_will",
	["DEZUN CHARM"] = "item_dark_carnival_relic_dezun_charm",
	["DIADEM"] = "item_diadem",
	["DIFFUSAL BLADE"] = "item_diffusal_blade",
	["DIFFUSAL BLADE RECIPE"] = "item_recipe_diffusal_blade",
	["DIMENSIONAL BLADE"] = "item_dark_carnival_relic_dimensional_blade",
	["DIRTY CLAWS"] = "item_dark_carnival_relic_dirty_claws",
	["DISGRACED REGALIA"] = "item_dc_divine_regalia_broken",
	["DISPERSER"] = "item_disperser",
	["DISPERSER RECIPE"] = "item_recipe_disperser",
	["DIVINE RAPIER"] = "item_rapier",
	["DIVINE RAPIER RECIPE"] = "item_recipe_rapier",
	["DIVINE REGALIA"] = "item_dc_divine_regalia",
	["DOUBLE BUBBLE"] = "item_dark_carnival_relic_double_bubble",
	["DOUBLOON"] = "item_doubloon",
	["DRAGON LANCE"] = "item_dragon_lance",
	["DRAGON LANCE RECIPE"] = "item_recipe_dragon_lance",
	["DRAGON SCALE"] = "item_dragon_scale",
	["DRAGON SHELLS"] = "item_dark_carnival_relic_dragon_shells",
	["DRAGON WINGS"] = "item_dark_carnival_relic_dancing_dragon",
	["DRUM MAGAZINE"] = "item_dark_carnival_relic_drum_magazine",
	["DRUM OF ENDURANCE"] = "item_ancient_janggo",
	["DRUM OF ENDURANCE RECIPE"] = "item_recipe_ancient_janggo",
	["DUST OF APPEARANCE"] = "item_dust",
	["EAGLESONG"] = "item_eagle",
	["ECHO SABRE"] = "item_echo_sabre",
	["ELDRITCH"] = "item_dark_carnival_affix_eldritch_agility",
	["ELDWURM'S EDDA"] = "item_eldwurms_edda",
	["ELIXIR"] = "item_elixer",
	["ELVEN TUNIC"] = "item_dc_elven_tunic",
	["ELVEN TUNIC RECIPE"] = "item_recipe_dc_elven_tunic",
	["ENCHANTED MANGO"] = "item_enchanted_mango",
	["ENCHANTED QUIVER"] = "item_dc_enchanted_quiver",
	["ENCHANTED QUIVER RECIPE"] = "item_recipe_dc_enchanted_quiver",
	["ENERGY BOOSTER"] = "item_energy_booster",
	["ESSENCE DISTILLER"] = "item_essence_distiller",
	["ESSENCE DISTILLER RECIPE"] = "item_recipe_essence_distiller",
	["ETERNAL SHROUD"] = "item_eternal_shroud",
	["ETERNAL SHROUD RECIPE"] = "item_recipe_eternal_shroud",
	["ETHEREAL BLADE"] = "item_ethereal_blade",
	["ETHEREAL BLADE RECIPE"] = "item_recipe_ethereal_blade",
	["EUL'S SCEPTER OF DIVINITY"] = "item_cyclone",
	["EUL'S SCEPTER RECIPE"] = "item_recipe_cyclone",
	["EX MACHINA"] = "item_ex_machina",
	["EXECUTIONER'S WHETSTONE"] = "item_dark_carnival_relic_executioners_whetstone",
	["EXPLOSIVE BOOTS"] = "item_dark_carnival_relic_proximity_mine",
	["EXPLOSIVE SPRING"] = "item_dc_explosive_spring",
	["EXPLOSIVE SPRING RECIPE"] = "item_recipe_dc_explosive_spring",
	["EYE OF SKADI"] = "item_skadi",
	["EYE OF SKADI RECIPE"] = "item_recipe_skadi",
	["EYE OF THE VIZIER"] = "item_eye_of_the_vizier",
	["FADED BROACH"] = "item_faded_broach",
	["FAE GRENADE"] = "item_paintball",
	["FAERIE FIRE"] = "item_faerie_fire",
	["FAIRY'S TRINKET"] = "item_mysterious_hat",
	["FAIRY'S TRINKET RECIPE"] = "item_recipe_dc_fairy_trinket",
	["FALCON BLADE"] = "item_falcon_blade",
	["FALCON BLADE RECIPE"] = "item_recipe_falcon_blade",
	["FALSE PROPHET'S MANUSCRIPTS"] = "item_dark_carnival_relic_false_prophets_manuscripts",
	["FATESPINNER'S THREADS"] = "item_dark_carnival_relic_fatespinners_threads",
	["FISHING POLE"] = "item_dark_carnival_relic_kraken_shell",
	["FLAK BOMBS"] = "item_dark_carnival_relic_flak_bombs",
	["FLAMEWEAVER'S SPARK"] = "item_dark_carnival_relic_pyromancers_flint",
	["FLICKER"] = "item_flicker",
	["FLIGHTLESS TACHI"] = "item_dark_carnival_kazurai_katana",
	["FLUFFY HAT"] = "item_fluffy_hat",
	["FLUX CAPACITOR"] = "item_dark_carnival_relic_flux_repulsor",
	["FORCE BOOTS"] = "item_dc_force_boots",
	["FORCE BOOTS RECIPE"] = "item_recipe_dc_force_boots",
	["FORCE STAFF"] = "item_force_staff",
	["FORCE STAFF RECIPE"] = "item_recipe_force_staff",
	["FOREBEARER'S FORTUNE"] = "item_ofrenda_pledge",
	["FRAGILE EGG"] = "item_dark_carnival_fragile_egg",
	["FRENZIED WHISTLE"] = "item_dark_carnival_relic_frenzied_whistle",
	["FROGLING BELL"] = "item_dark_carnival_relic_froglings",
	["FROGLING FLIPPERS"] = "item_dark_carnival_relic_frogling_flippers",
	["FROSTBURN SKULL"] = "item_dark_carnival_relic_frostbite_skull",
	["FROSTY LOCKET"] = "item_dark_carnival_relic_frosty_locket",
	["FUNDAMENTAL THREADS"] = "item_dark_carnival_relic_tether",
	["FUSION RUNE"] = "item_fusion_rune",
	["GASTER'S FOCUSING LENS"] = "item_dark_carnival_relic_emberfall_gauntlets",
	["GATLING CORE"] = "item_dark_carnival_relic_gatling_core",
	["GAUNTLETS OF STRENGTH"] = "item_gauntlets",
	["GEM OF TRUE SIGHT"] = "item_gem",
	["GHOST SCEPTER"] = "item_ghost",
	["GIANT'S RING"] = "item_dc_giants_ring",
	["GIANT'S RING RECIPE"] = "item_recipe_dc_giants_ring",
	["GLASS CANNON"] = "item_dark_carnival_affix_event_npc_glass_cannon",
	["GLEIPNIR"] = "item_gungir",
	["GLEIPNIR RECIPE"] = "item_recipe_gungir",
	["GLIMMER CAPE"] = "item_glimmer_cape",
	["GLIMMER CAPE RECIPE"] = "item_recipe_glimmer_cape",
	["GLOVES OF HASTE"] = "item_gloves",
	["GORGON'S GEM"] = "item_dark_carnival_relic_gorgons_gem",
	["GRAND MAGUS STAFF"] = "item_dark_carnival_relic_curiosity",
	["GRAVEDIGGER'S CLOAK"] = "item_dark_carnival_relic_gravediggers_cloak",
	["GREAT HEALING LOTUS"] = "item_great_famango",
	["GREATER FAERIE FIRE"] = "item_greater_faerie_fire",
	["GREATER HEALING LOTUS"] = "item_greater_famango",
	["GREATER HORN OF BATTLE"] = "item_horn_of_battle_greater",
	["GREEVIL TAFFY"] = "item_halloween_candy_corn",
	["GRIS-GRIS"] = "item_grisgris",
	["GROVE BOW"] = "item_dc_grove_bow",
	["GROVE BOW RECIPE"] = "item_recipe_dc_grove_bow",
	["GROW"] = "item_dark_carnival_affix_event_npc_tiny_grow",
	["GUARDIAN GREAVES"] = "item_guardian_greaves",
	["GUARDIAN GREAVES RECIPE"] = "item_recipe_guardian_greaves",
	["GUMMY VITAMIN"] = "item_dark_carnival_relic_gummy_vitamin",
	["HAND OF MIDAS"] = "item_hand_of_midas",
	["HAND OF MIDAS RECIPE"] = "item_recipe_hand_of_midas",
	["HARPOON"] = "item_harpoon",
	["HARPOON RECIPE"] = "item_recipe_harpoon",
	["HAVOC HAMMER"] = "item_dc_havoc_hammer",
	["HAVOC HAMMER RECIPE"] = "item_recipe_dc_havoc_hammer",
	["HEADDRESS"] = "item_headdress",
	["HEADDRESS RECIPE"] = "item_recipe_headdress",
	["HEALING LOTUS"] = "item_famango",
	["HEALING SALVE"] = "item_flask",
	["HEART OF TARRASQUE"] = "item_heart",
	["HEART OF TARRASQUE RECIPE"] = "item_recipe_heart",
	["HEAVEN'S HALBERD"] = "item_heavens_halberd",
	["HEAVEN'S HALBERD RECIPE"] = "item_recipe_heavens_halberd",
	["HEAVY DICE"] = "item_dark_carnival_relic_heavy_dice",
	["HELM OF IRON WILL"] = "item_helm_of_iron_will",
	["HELM OF THE DOMINATOR"] = "item_helm_of_the_dominator",
	["HELM OF THE DOMINATOR RECIPE"] = "item_recipe_helm_of_the_dominator",
	["HELM OF THE OVERLORD"] = "item_helm_of_the_overlord",
	["HELM OF THE OVERLORD RECIPE"] = "item_recipe_helm_of_the_overlord",
	["HEXBLOOM ORCHID"] = "item_dark_carnival_relic_hexbloom_orchid",
	["HEXED BARGIN"] = "item_dark_carnival_affix_event_npc_life_broker_shop_discount",
	["HOLY LOCKET"] = "item_holy_locket",
	["HOLY LOCKET RECIPE"] = "item_recipe_holy_locket",
	["HOOD OF DEFIANCE"] = "item_hood_of_defiance",
	["HORN OF BATTLE"] = "item_horn_of_battle",
	["HURRICANE PIKE"] = "item_hurricane_pike",
	["HURRICANE PIKE RECIPE"] = "item_recipe_hurricane_pike",
	["HYDRA'S BREATH"] = "item_hydras_breath",
	["HYDRA'S BREATH RECIPE"] = "item_recipe_hydras_breath",
	["HYPERSTONE"] = "item_hyperstone",
	["HYPNOTIC SALTS"] = "item_dark_carnival_relic_hypnotic_salts",
	["ILLUSIONIST'S CAPE"] = "item_illusionsts_cape",
	["IMP CLAW"] = "item_dc_imp_claw",
	["IMP CLAW RECIPE"] = "item_recipe_dc_imp_claw",
	["IMPERATOR'S REGALIA"] = "item_dark_carnival_relic_imperators_regalia",
	["INFUSED RAINDROPS"] = "item_infused_raindrop",
	["IRON BRANCH"] = "item_branches",
	["IRON TALON RECIPE"] = "item_recipe_iron_talon",
	["IRONWOOD NUT"] = "item_foragers_stats",
	["IRONWOOD TREE"] = "item_dc_ironwood_tree",
	["ISHKAFEL'S KALEIDOSCOPE"] = "item_dark_carnival_relic_ishkafels_kaleidoscope",
	["ITEM ACTIVE ABILITY"] = "item_dark_carnival_affix_item_active_bonus",
	["ITEM BASE STATS"] = "item_dark_carnival_affix_item_stat_bonus",
	["ITEM EXTRA CHARGE"] = "item_dark_carnival_affix_item_extra_charge",
	["JAVELIN"] = "item_javelin",
	["JAW OF THE VILE"] = "item_dark_carnival_relic_jaw_of_the_vile",
	["KAYA"] = "item_kaya",
	["KAYA AND SANGE"] = "item_kaya_and_sange",
	["KAYA AND SANGE RECIPE"] = "item_recipe_kaya_and_sange",
	["KAYA RECIPE"] = "item_recipe_kaya",
	["KEEN BEACON"] = "item_dark_carnival_relic_deploy_turrets",
	["KEEN OPTIC"] = "item_dc_keen_optic",
	["KEEN OPTIC RECIPE"] = "item_recipe_dc_keen_optic",
	["KHANDA"] = "item_dc_khanda",
	["KHANDA RECIPE"] = "item_recipe_dc_khanda",
	["KING'S PINCER"] = "item_dark_carnival_relic_caustic_finale",
	["KRAW'S OLD FAITHFUL"] = "item_dark_carnival_relic_kraws_old_faithful",
	["LANCE OF PURSUIT"] = "item_lance_of_pursuit",
	["LEGION STANDARD"] = "item_dark_carnival_relic_legion_standard",
	["LEVIATHAN'S FISH"] = "item_tidehunter_fish",
	["LIFELINE CHAIN"] = "item_dark_carnival_relic_lifeline_chain",
	["LIGHT COLLECTOR"] = "item_light_collector",
	["LIGHTNING GENERAL'S HAT"] = "item_dark_carnival_relic_overload",
	["LINKEN'S SPHERE"] = "item_sphere",
	["LINKEN'S SPHERE RECIPE"] = "item_recipe_sphere",
	["LOOMKEEPER'S CHAUSSES"] = "item_dark_carnival_relic_shukuchi",
	["LOTUS ORB"] = "item_lotus_orb",
	["LOTUS ORB RECIPE"] = "item_recipe_lotus_orb",
	["MADSTONE BUNDLE"] = "item_madstone_bundle",
	["MAELSTROM"] = "item_maelstrom",
	["MAELSTROM RECIPE"] = "item_recipe_maelstrom",
	["MAGE SLAYER"] = "item_mage_slayer",
	["MAGE SLAYER RECIPE"] = "item_recipe_mage_slayer",
	["MAGIC STICK"] = "item_magic_stick",
	["MAGIC WAND"] = "item_magic_wand",
	["MAGIC WAND RECIPE"] = "item_recipe_magic_wand",
	["MANGO TREE"] = "item_mango_tree",
	["MANTA STYLE"] = "item_manta",
	["MANTA STYLE RECIPE"] = "item_recipe_manta",
	["MANTLE OF INTELLIGENCE"] = "item_mantle",
	["MARTYR'S PLATE"] = "item_martyrs_plate",
	["MASK OF MADNESS"] = "item_mask_of_madness",
	["MASK OF MADNESS RECIPE"] = "item_recipe_mask_of_madness",
	["MEDIC SPRING"] = "item_dark_carnival_relic_medic_spring",
	["MEKANSM"] = "item_mekansm",
	["MEKANSM RECIPE"] = "item_recipe_mekansm",
	["MERCY & GRACE"] = "item_muertas_gun",
	["METEOR HAMMER"] = "item_meteor_hammer",
	["METEOR HAMMER RECIPE"] = "item_recipe_meteor_hammer",
	["MIASMA FANG"] = "item_dark_carnival_relic_miasma_fang",
	["MINIATURE IGLOO"] = "item_dark_carnival_relic_miniature_igloo",
	["MINOTAUR HORN"] = "item_dc_minotaur_horn",
	["MINOTAUR HORN RECIPE"] = "item_recipe_dc_minotaur_horn",
	["MIRROR SHIELD"] = "item_mirror_shield",
	["MISTWOODS STRIDERS"] = "item_dc_mistwoods_striders",
	["MITHRIL HAMMER"] = "item_mithril_hammer",
	["MJOLLNIR"] = "item_mjollnir",
	["MJOLLNIR RECIPE"] = "item_recipe_mjollnir",
	["MOMENT OF COURAGE TOME"] = "item_dc_moment_of_courage_tome",
	["MONKEY KING BAR"] = "item_monkey_king_bar",
	["MONKEY KING BAR RECIPE"] = "item_recipe_monkey_king_bar",
	["MONKEY'S PAW"] = "item_dark_carnival_relic_monkeys_paw",
	["MOON SHARD"] = "item_moon_shard",
	["MOONLIT FLETCHING"] = "item_dark_carnival_relic_moonlit_fletching",
	["MOONSTRIDER SADDLE"] = "item_dark_carnival_relic_moonstrider_saddle",
	["MORBID MASK"] = "item_lifesteal",
	["MYSTIC STAFF"] = "item_mystic_staff",
	["NAPALM ARRAY"] = "item_dark_carnival_relic_napalm_array",
	["NECRONOMICON"] = "item_necronomicon",
	["NECRONOMICON RECIPE"] = "item_recipe_necronomicon",
	["NESTING URN"] = "item_dark_carnival_relic_nesting_urn",
	["NETHER SHAWL"] = "item_nether_shawl",
	["NIGHTSILVER GLAIVE"] = "item_dark_carnival_relic_moon_glaive",
	["NISHAI TOTEM"] = "item_dark_carnival_relic_nishai_totem",
	["NIVAN DICE"] = "item_dark_carnival_relic_nivan_dice",
	["NOTHL SIGIL"] = "item_dark_carnival_relic_nothl_sigil",
	["NOTHL SPEAR"] = "item_dark_carnival_relic_berserkers_blood",
	["NULL TALISMAN"] = "item_null_talisman",
	["NULL TALISMAN RECIPE"] = "item_recipe_null_talisman",
	["NULLIFIER"] = "item_nullifier",
	["NULLIFIER RECIPE"] = "item_recipe_nullifier",
	["OBLIVION PENDANT"] = "item_dark_carnival_relic_oblivion_pendant",
	["OBLIVION STAFF"] = "item_oblivion_staff",
	["OBSERVER AND SENTRY WARDS"] = "item_ward_dispenser",
	["OBSERVER WARD"] = "item_ward_observer",
	["OCEAN HEART"] = "item_ocean_heart",
	["OCTARINE CORE"] = "item_octarine_core",
	["OCTARINE CORE RECIPE"] = "item_recipe_octarine_core",
	["OCTARINE WAND"] = "item_dark_carnival_relic_octarine_wand",
	["OFRENDA"] = "item_dc_ofrenda",
	["OGRE AXE"] = "item_ogre_axe",
	["OGRE SEAL TOTEM"] = "item_dc_ogre_seal_totem",
	["OLD PEBBLE"] = "item_dark_carnival_relic_old_pebble",
	["OLYMPIAN GAUNTLETS"] = "item_dark_carnival_relic_lightning_hands",
	["ORB OF BLIGHT"] = "item_blight_stone",
	["ORB OF CORROSION"] = "item_orb_of_corrosion",
	["ORB OF CORROSION RECIPE"] = "item_recipe_orb_of_corrosion",
	["ORB OF FROST"] = "item_orb_of_frost",
	["ORB OF VENOM"] = "item_orb_of_venom",
	["ORCHID MALEVOLENCE"] = "item_orchid",
	["ORCHID MALEVOLENCE RECIPE"] = "item_recipe_orchid",
	["OVERPROTECTIVE WISPS"] = "item_dark_carnival_relic_enchantress_wisps",
	["OVERWHELMING BLINK"] = "item_overwhelming_blink",
	["OVERWHELMING BLINK RECIPE"] = "item_recipe_overwhelming_blink",
	["OVERWHELMING ODDS TOME"] = "item_dc_overwhelming_odds_tome",
	["OYO MALT DRAUGHT"] = "item_dark_carnival_relic_oyo_malt_draught",
	["PALADIN SWORD"] = "item_dc_paladin_sword",
	["PALADIN SWORD RECIPE"] = "item_recipe_dc_paladin_sword",
	["PARAGON'S HAMMER"] = "item_dark_carnival_relic_healing_hammer",
	["PARASMA"] = "item_devastator",
	["PARASMA RECIPE"] = "item_recipe_devastator",
	["PAVISE"] = "item_pavise",
	["PAVISE RECIPE"] = "item_recipe_pavise",
	["PELT OF THE OLD WOLF RECIPE"] = "item_recipe_pelt_of_the_old_wolf",
	["PENTA-EDGED SWORD"] = "item_dc_penta_edged_sword",
	["PENTA-EDGED SWORD RECIPE"] = "item_recipe_dc_penta_edged_sword",
	["PERSEVERANCE"] = "item_pers",
	["PHASE BOOTS"] = "item_phase_boots",
	["PHILOSOPHER'S STONE"] = "item_philosophers_stone",
	["PHOENIX ASH"] = "item_phoenix_ash",
	["PHYLACTERY"] = "item_phylactery",
	["PHYLACTERY RECIPE"] = "item_recipe_phylactery",
	["PIPE OF INSIGHT"] = "item_pipe",
	["PIPE OF INSIGHT RECIPE"] = "item_recipe_pipe",
	["PLANESHIFTING GAUNTLETS"] = "item_dark_carnival_relic_planeshifting_gauntlets",
	["PLATEMAIL"] = "item_platemail",
	["PLUNGE"] = "item_dark_carnival_affix_event_npc_splashy_plunge_str_agi",
	["POCKET MIRROR"] = "item_dark_carnival_relic_pocket_mirror",
	["POINT BOOSTER"] = "item_point_booster",
	["PORTER'S GAUNTLETS"] = "item_dark_carnival_relic_porters_gauntlets",
	["POSSESSED MASK"] = "item_possessed_mask",
	["POWER TREADS"] = "item_power_treads",
	["PRAYER BEADS"] = "item_dark_carnival_relic_prayer_beads",
	["PRESS THE ATTACK TOME"] = "item_dc_press_the_attack_tome",
	["PRINCE'S KNIFE"] = "item_dc_princes_knife",
	["PRINCE'S KNIFE RECIPE"] = "item_recipe_dc_princes_knife",
	["PROXIMITY MINE TOME"] = "item_dc_proximity_mine_tome",
	["PUPIL'S GIFT"] = "item_pupils_gift",
	["PYREBRAND"] = "item_dc_pyrebrand",
	["QALDIN'S PINCER"] = "item_dark_carnival_relic_qaldins_pincer",
	["QUANTUM KNUCKLES"] = "item_dark_carnival_relic_quantum_knuckles",
	["QUARTERSTAFF"] = "item_quarterstaff",
	["QUELLING BLADE"] = "item_quelling_blade",
	["QUICKENING CHARM"] = "item_dc_quickening_charm",
	["QUICKENING CHARM RECIPE"] = "item_recipe_dc_quickening_charm",
	["QUICKSILVER AMULET"] = "item_quicksilver_amulet",
	["RADIANCE"] = "item_radiance",
	["RADIANCE RECIPE"] = "item_recipe_radiance",
	["RAGE BAND"] = "item_dark_carnival_relic_rage_band",
	["RAGING ROTOR"] = "item_dark_carnival_relic_raging_rotor",
	["RAMPAGE PAWS"] = "item_dark_carnival_relic_rampage_paws",
	["RAZZIL'S MIDAS TONIC"] = "item_dark_carnival_relic_goblins_greed",
	["REACTIVE TAZER TOME"] = "item_dc_reactive_tazer_tome",
	["REAVER"] = "item_reaver",
	["RECIPE: BOOK OF THE DEAD"] = "item_recipe_necronomicon_4",
	["RECIPE: FALLEN SKY"] = "item_recipe_fallen_sky",
	["RECIPE: SLIPPERS OF THE ABYSS"] = "item_recipe_slippers_of_the_abyss",
	["RECIPE: TREADS OF ERMACOR"] = "item_recipe_treads_of_ermacor",
	["RECIPE: VAMBRACE"] = "item_recipe_dc_vambrace",
	["RECIPE: WAND OF THE BRINE"] = "item_recipe_wand_of_the_brine",
	["RECIPE: WATCHER'S GAZE"] = "item_recipe_watchers_gaze",
	["REFRESHER ORB"] = "item_refresher",
	["REFRESHER ORB RECIPE"] = "item_recipe_refresher",
	["REFRESHER SHARD"] = "item_refresher_shard",
	["REPAIR KIT"] = "item_repair_kit",
	["RESONANT UCHIGATANA"] = "item_dark_carnival_relic_resonant_uchigatana",
	["RESTLESS STAGE"] = "item_dark_carnival_relic_restless_round",
	["REVENANT CHARM"] = "item_dark_carnival_relic_revenant_charm",
	["REVENANT'S TOME"] = "item_dc_revenants_tome",
	["REVERBERATING GLOVES"] = "item_dark_carnival_relic_reverberating_gloves",
	["RIFT AID KIT"] = "item_dark_carnival_relic_rift_aid_kit",
	["RIFTSHADOW CRYSTAL"] = "item_dark_carnival_relic_riftshadow_crystal",
	["RIGWARL'S BACKPLATE"] = "item_dark_carnival_relic_bristleback",
	["RING OF AQUILA"] = "item_ring_of_aquila",
	["RING OF BASILIUS"] = "item_ring_of_basilius",
	["RING OF BASILIUS RECIPE"] = "item_recipe_ring_of_basilius",
	["RING OF HEALTH"] = "item_ring_of_health",
	["RING OF PROTECTION"] = "item_ring_of_protection",
	["RING OF REGEN"] = "item_ring_of_regen",
	["RING OF TARRASQUE"] = "item_ring_of_tarrasque",
	["RISTUL'S DEVOTION"] = "item_ristuls_devotion",
	["RISTUL'S DEVOTION RECIPE"] = "item_recipe_ristuls_devotion",
	["RIZZRAK'S SAW"] = "item_dark_carnival_relic_whirling_death",
	["ROBE OF THE MAGI"] = "item_robe",
	["ROCKET RIG"] = "item_dark_carnival_relic_rocket_rig",
	["ROD OF ATOS"] = "item_rod_of_atos",
	["ROD OF ATOS RECIPE"] = "item_recipe_rod_of_atos",
	["ROSHAN'S BANNER"] = "item_roshans_banner",
	["ROYAL ESCORT SASH"] = "item_dark_carnival_relic_royal_escort_sash",
	["ROYAL JELLY"] = "item_royal_jelly",
	["RUNE CACHE"] = "item_dark_carnival_relic_runic_infusion",
	["SABATONS OF MORDIGGIAN"] = "item_berserkers_sabatons",
	["SACRED RELIC"] = "item_relic",
	["SADRON'S FOURFOLD SPLINTER"] = "item_dark_carnival_relic_frostbound_compass",
	["SAFETY BUBBLE"] = "item_safety_bubble",
	["SAGE'S MASK"] = "item_sobi_mask",
	["SANCTIFIED SHROUD"] = "item_dark_carnival_relic_sanctified_shroud",
	["SANGE"] = "item_sange",
	["SANGE AND YASHA"] = "item_sange_and_yasha",
	["SANGE RECIPE"] = "item_recipe_sange",
	["SATANIC"] = "item_satanic",
	["SATANIC RECIPE"] = "item_recipe_satanic",
	["SAWED-OFF BARREL"] = "item_dark_carnival_relic_sawed_off_barrel",
	["SCATTERING PRISM"] = "item_dark_carnival_relic_scattering_prism",
	["SCROLL OF AGHANIM"] = "item_dark_carnival_scroll_of_aghanim",
	["SCRYING SHOVEL"] = "item_ofrenda_shovel",
	["SCURRY TOME"] = "item_dc_scurry_tome",
	["SCYTHE OF VYSE"] = "item_sheepstick",
	["SCYTHE OF VYSE RECIPE"] = "item_recipe_sheepstick",
	["SEA LEGS"] = "item_dark_carnival_relic_sea_legs",
	["SEED REPEATER"] = "item_dark_carnival_relic_seed_repeater",
	["SEEDS OF SERENITY"] = "item_seeds_of_serenity",
	["SEER STONE"] = "item_seer_stone",
	["SENTRY WARD"] = "item_ward_sentry",
	["SERPENT LOCKET"] = "item_dark_carnival_relic_serpent_locket",
	["SHADOW AMULET"] = "item_shadow_amulet",
	["SHADOW BLADE"] = "item_invis_sword",
	["SHADOW PRIEST'S CHASUBLE"] = "item_dark_carnival_relic_shadow_wave",
	["SHADOWHAWK'S CHARM"] = "item_dark_carnival_relic_shadowhawks_charm",
	["SHARP SHREDDERS"] = "item_dark_carnival_relic_sharp_shredders",
	["SHARPSHOOTER TOME"] = "item_dc_sharpshooter_tome",
	["SHIVA'S GUARD"] = "item_shivas_guard",
	["SHIVA'S GUARD RECIPE"] = "item_recipe_shivas_guard",
	["SHODO TANTO"] = "item_dark_carnival_relic_mark",
	["SHOPKEEPER VOUCHER"] = "item_dark_carnival_relic_shopkeeper_voucher",
	["SHOPKEEPER'S FAVOR"] = "item_dark_carnival_relic_shopkeepers_favor",
	["SHRINK"] = "item_dark_carnival_affix_event_npc_tiny_shrink",
	["SIDE GUNNER"] = "item_dark_carnival_relic_side_gunner",
	["SILVER EDGE"] = "item_silver_edge",
	["SILVER EDGE RECIPE"] = "item_recipe_silver_edge",
	["SKELETAL GRIMOIRE"] = "item_dark_carnival_relic_bone_guard",
	["SKULL BASHER"] = "item_basher",
	["SKULL BASHER RECIPE"] = "item_recipe_basher",
	["SKYPIERCER"] = "item_skypiercer",
	["SKYPIERCER RECIPE"] = "item_recipe_skypiercer",
	["SLIPPERS OF AGILITY"] = "item_slippers",
	["SLIPPERS OF THE ABYSS"] = "item_slippers_of_the_abyss",
	["SLOM WHISTLE"] = "item_dark_carnival_relic_wild_raptors",
	["SLYRAK'S HEART"] = "item_dark_carnival_relic_eldwurms_heart",
	["SMOKE OF DECEIT"] = "item_smoke_of_deceit",
	["SMOLDERING SOUL"] = "item_dark_carnival_relic_smoldering_soul",
	["SNOWBALL FROM COBALT"] = "item_dark_carnival_relic_tag_team",
	["SOL APEX MIRROR"] = "item_dark_carnival_relic_solar_mirror",
	["SOLAR CREST"] = "item_solar_crest",
	["SOLAR CREST RECIPE"] = "item_recipe_solar_crest",
	["SOUL BOOSTER"] = "item_soul_booster",
	["SOUL RING"] = "item_soul_ring",
	["SOUL RING RECIPE"] = "item_recipe_soul_ring",
	["SOUVENIR BAG"] = "item_dark_carnival_relic_satchel",
	["SOUVENIRS"] = "item_dark_carnival_souvenir_activator",
	["SPARE COIL"] = "item_dark_carnival_relic_spare_coil",
	["SPECIALIST'S ARRAY"] = "item_specialists_array",
	["SPECIALIST'S ARRAY RECIPE"] = "item_recipe_specialists_array",
	["SPECTRAL PROWLERS"] = "item_dark_carnival_relic_spectral_prowlers",
	["SPELL PRISM"] = "item_dc_spell_prism",
	["SPELL PRISM RECIPE"] = "item_recipe_dc_spell_prism",
	["SPELLSLINGER"] = "item_dark_carnival_relic_spellslinger",
	["SPIRIT VESSEL"] = "item_spirit_vessel",
	["SPIRIT VESSEL RECIPE"] = "item_recipe_spirit_vessel",
	["SPITEBLOOD GLAND"] = "item_dark_carnival_relic_spiteblood_gland",
	["SPLASH"] = "item_dark_carnival_affix_event_npc_splashy_splash_str_agi",
	["SPLINTERED BOLT"] = "item_dark_carnival_relic_splintered_bolt",
	["SPREAD SHOOTER"] = "item_dark_carnival_relic_spread_shooter",
	["SPRINGSTEP BOOTS"] = "item_dark_carnival_relic_springstep_boots",
	["SQUIRREL SCOPE"] = "item_dark_carnival_relic_squirrel_scope",
	["STAFF OF THE SCION"] = "item_dark_carnival_relic_arcane_bolt",
	["STAFF OF WIZARDRY"] = "item_staff_of_wizardry",
	["STARCALLER'S SIGHT"] = "item_dark_carnival_relic_starcallers_sight",
	["STARFORGE"] = "item_starforge",
	["STARFORGE RECIPE"] = "item_recipe_starforge",
	["STASIS TRAP"] = "item_dc_tesla_coil",
	["STICKY BOMB TOME"] = "item_dc_sticky_bomb_tome",
	["STOMPING METRONOME"] = "item_dark_carnival_relic_stomping_metronome",
	["STONE OF RECALL"] = "item_stone_of_recall",
	["STONEHALL GAUNTLET"] = "item_dark_carnival_relic_stonehall_gauntlet",
	["STORMCRAFTER"] = "item_stormcrafter",
	["STORMCRAFTER'S ARMOR"] = "item_dark_carnival_relic_stormcrafters_armor",
	["STOUT SHIELD"] = "item_stout_shield",
	["STRYGWYR'S TOOTH"] = "item_dark_carnival_relic_strygwyrs_tooth",
	["STYGIAN DESOLATOR"] = "item_dc_stygian_desolator",
	["SUGARSNAPS"] = "item_dark_carnival_relic_sugarsnaps",
	["SUNBREEZE TWINE"] = "item_dark_carnival_relic_sunbreeze_twine",
	["SUNBURST QUIVER"] = "item_dark_carnival_relic_sunburst_quiver",
	["SWAN SONG SCORE"] = "item_dark_carnival_relic_swan_song_score",
	["SWIFT BLINK"] = "item_swift_blink",
	["SWIFT BLINK RECIPE"] = "item_recipe_swift_blink",
	["TALISMAN OF EVASION"] = "item_talisman_of_evasion",
	["TANGO"] = "item_tango",
	["TANGO (SHARED)"] = "item_tango_single",
	["TANGO (НЕ СВОЙ)"] = "item_tango_single",
	["TARAK'S TRIUNE ORB"] = "item_dark_carnival_relic_meteoric_lodestone",
	["TAURHORN HOOVES"] = "item_dark_carnival_relic_charge_of_darkness",
	["TELESCOPE"] = "item_spy_gadget",
	["TELESCOPE RECIPE"] = "item_recipe_dc_telescope",
	["TEMPEST WRAPS"] = "item_dark_carnival_relic_tempest_wraps",
	["TESLA COIL RECIPE"] = "item_recipe_dc_tesla_coil",
	["THE LEVELLER"] = "item_the_leveller",
	["THIRD EYE"] = "item_third_eye",
	["TIARA OF SELEMENE"] = "item_tiara_of_selemene",
	["TIER 1 TOKEN"] = "item_tier1_token",
	["TIER 2 TOKEN"] = "item_tier2_token",
	["TIER 3 TOKEN"] = "item_tier3_token",
	["TIER 4 TOKEN"] = "item_tier4_token",
	["TIER 5 TOKEN"] = "item_tier5_token",
	["TIMELESS RELIC"] = "item_dc_timeless_relic",
	["TIMELESS RELIC RECIPE"] = "item_recipe_dc_timeless_relic",
	["TINY BOAT"] = "item_dark_carnival_relic_tiny_boat",
	["TITAN SLIVER"] = "item_titan_sliver",
	["TOME OF AGHANIM"] = "item_tome_of_aghanim",
	["TOME OF KNOWLEDGE"] = "item_tome_of_knowledge",
	["TOMO'KAN BALLISTA"] = "item_dc_tomokan_ballista",
	["TOMO'KAN RINGCAP"] = "item_foragers_mana",
	["TONKO'S AREA OF EFFECT"] = "item_dark_carnival_affix_event_npc_tonko_aoe_bonus",
	["TONKO'S COOLDOWN REDUCTION"] = "item_dark_carnival_affix_event_npc_tonko_cooldown_reduction",
	["TOTAL REBUKE"] = "item_dark_carnival_relic_total_rebuke",
	["TOWN PORTAL SCROLL"] = "item_tpscroll",
	["TRAINING SCOPE"] = "item_dark_carnival_relic_training_scope",
	["TRAMPLE CLAWS"] = "item_dark_carnival_relic_trample_hooves",
	["TRANQUIL BOOTS"] = "item_tranquil_boots",
	["TRANQUIL BOOTS RECIPE"] = "item_recipe_tranquil_boots",
	["TREADS OF ERMACOR"] = "item_treads_of_ermacor",
	["TRICK HATCHETS"] = "item_dark_carnival_relic_trick_hatchets",
	["TRICKSTER CLOAK"] = "item_dc_trickster_cloak",
	["TRICKSTER CLOAK RECIPE"] = "item_recipe_dc_trickster_cloak",
	["TRIDENT"] = "item_trident",
	["TRIDENT RECIPE"] = "item_recipe_trident",
	["ULTIMATE ORB"] = "item_ultimate_orb",
	["ULTIMYR HELLCHAINS"] = "item_dark_carnival_relic_fatal_bonds",
	["UNICYCLE"] = "item_dark_carnival_relic_unicycle",
	["UNWAVERING CONDITION"] = "item_unwavering_condition",
	["URN OF SHADOWS"] = "item_urn_of_shadows",
	["URN OF SHADOWS RECIPE"] = "item_recipe_urn_of_shadows",
	["APEX RECIPE"] = "item_recipe_dc_apex",
	["RECIPE: APEX"] = "item_recipe_dc_apex",
	["VINDICATOR'S AXE RECIPE"] = "item_recipe_dc_vindicators_axe",
	["RECIPE: VINDICATOR'S AXE"] = "item_recipe_dc_vindicators_axe",
	["IRONWOOD TREE RECIPE"] = "item_recipe_dc_ironwood_tree",
	["RECIPE: IRONWOOD TREE"] = "item_recipe_dc_ironwood_tree",
	["VAMBRACE"] = "item_dc_vambrace",
	["VAMPIRE FANGS RECIPE"] = "item_recipe_vampire_fangs",
	["VANGUARD"] = "item_vanguard",
	["VEIL OF AVERNUS"] = "item_dark_carnival_relic_veil_of_avernus",
	["VEIL OF DISCORD"] = "item_veil_of_discord",
	["VEIL OF DISCORD RECIPE"] = "item_recipe_veil_of_discord",
	["VEILWALKER'S SHROUD"] = "item_dark_carnival_relic_veilwalkers_shroud",
	["VINDICATOR'S AXE"] = "item_dc_vindicators_axe",
	["VITAL TOADSTOOL"] = "item_foragers_health",
	["VITALITY BOOSTER"] = "item_vitality_booster",
	["VLADMIR'S OFFERING"] = "item_vladmir",
	["VLADMIR'S OFFERING RECIPE"] = "item_recipe_vladmir",
	["VOID STONE"] = "item_void_stone",
	["VOODOO MASK"] = "item_voodoo_mask",
	["VOODOO STAFF"] = "item_dark_carnival_relic_death_ward",
	["WAND OF THE BRINE"] = "item_wand_of_the_brine",
	["WARPED SAW"] = "item_dark_carnival_relic_warped_saw",
	["WATCHER'S GAZE"] = "item_watchers_gaze",
	["WHEEL OF FORTUNE"] = "item_dark_carnival_relic_wheel_of_fortune",
	["WHIRLWIND RIG"] = "item_dark_carnival_relic_whirlwind_rig",
	["WIND LACE"] = "item_wind_lace",
	["WIND WAKER"] = "item_wind_waker",
	["WIND WAKER RECIPE"] = "item_recipe_wind_waker",
	["WINGMAN'S BADGE"] = "item_dark_carnival_relic_wingmans_badge",
	["WITCH BLADE"] = "item_witch_blade",
	["WITCH BLADE RECIPE"] = "item_recipe_witch_blade",
	["WITCHBANE"] = "item_heavy_blade",
	["WITLESS SHAKO"] = "item_witless_shako",
	["WIZARD'S STAFF"] = "item_dark_carnival_relic_wizards_staff",
	["WOODLAND STRIDERS"] = "item_woodland_striders",
	["WRAITH BAND"] = "item_wraith_band",
	["WRAITH BAND RECIPE"] = "item_recipe_wraith_band",
	["WRAITH PACT"] = "item_wraith_pact",
	["WRAITH PACT RECIPE"] = "item_recipe_wraith_pact",
	["XIN'S FLAME"] = "item_dark_carnival_relic_fire_remnant",
	["YASHA"] = "item_yasha",
	["YASHA AND KAYA"] = "item_yasha_and_kaya",
	["YASHA AND KAYA RECIPE"] = "item_recipe_yasha_and_kaya",
	["YASHA RECIPE"] = "item_recipe_yasha",
	["YURNERO'S KATANA"] = "item_dark_carnival_relic_blade_dance",
	["ZAPPY'S MAGIC RESISTANCE"] = "item_dark_carnival_affix_event_npc_zappy_magic_resistance",
	["ZAPPY'S SPELL AMPLIFICATION"] = "item_dark_carnival_affix_event_npc_zappy_spell_amp",
	["ZARU'KINA CAPE"] = "item_dark_carnival_relic_tailwind",
	["ВАРДЫ"] = "item_ward_dispenser",
	["ВСПЛЕСК"] = "item_dark_carnival_affix_event_npc_splashy_splash_str_agi",
	["ГРУДА БЕЗУМРУДОВ"] = "item_madstone_bundle",
	["ГРЯВОЛЬСКАЯ ТЯНУЧКА"] = "item_halloween_candy_corn",
	["ЖЕТОН 1 РАЗРЯДА"] = "item_tier1_token",
	["ЖЕТОН 2 РАЗРЯДА"] = "item_tier2_token",
	["ЖЕТОН 3 РАЗРЯДА"] = "item_tier3_token",
	["ЖЕТОН 4 РАЗРЯДА"] = "item_tier4_token",
	["ЖЕТОН 5 РАЗРЯДА"] = "item_tier5_token",
	["МЕШОЧЕК С ЗОЛОТОМ"] = "item_furion_gold_bag",
	["ПОГРУЖЕНИЕ"] = "item_dark_carnival_affix_event_npc_splashy_plunge_str_agi",
	["РЕЦЕПТ: ABYSSAL BLADE"] = "item_recipe_abyssal_blade",
	["РЕЦЕПТ: AEON DISK"] = "item_recipe_aeon_disk",
	["РЕЦЕПТ: AETHER LENS"] = "item_recipe_aether_lens",
	["РЕЦЕПТ: AGHANIM'S BLESSING"] = "item_recipe_ultimate_scepter_2",
	["РЕЦЕПТ: AGHANIM'S SHARD"] = "item_recipe_aghanims_shard",
	["РЕЦЕПТ: AGHANIM'S SHARD (ПОГЛОЩЁННЫЙ)"] = "item_recipe_aghanims_shard_2",
	["РЕЦЕПТ: ARCANE BLINK"] = "item_recipe_arcane_blink",
	["РЕЦЕПТ: ARCANE BOOTS"] = "item_recipe_arcane_boots",
	["РЕЦЕПТ: ARMLET OF MORDIGGIAN"] = "item_recipe_armlet",
	["РЕЦЕПТ: ASSAULT CUIRASS"] = "item_recipe_assault",
	["РЕЦЕПТ: BATTLE FURY"] = "item_recipe_bfury",
	["РЕЦЕПТ: BLACK KING BAR"] = "item_recipe_black_king_bar",
	["РЕЦЕПТ: BLADE MAIL"] = "item_recipe_blade_mail",
	["РЕЦЕПТ: BLOODSTONE"] = "item_recipe_bloodstone",
	["РЕЦЕПТ: BLOODTHORN"] = "item_recipe_bloodthorn",
	["РЕЦЕПТ: BOOTS OF BEARING"] = "item_recipe_boots_of_bearing",
	["РЕЦЕПТ: BOOTS OF TRAVEL"] = "item_recipe_travel_boots",
	["РЕЦЕПТ: BRACER"] = "item_recipe_bracer",
	["РЕЦЕПТ: BUCKLER"] = "item_recipe_buckler",
	["РЕЦЕПТ: CADUCEUS"] = "item_recipe_caduceus",
	["РЕЦЕПТ: CONSECRATED WRAPS"] = "item_recipe_consecrated_wraps",
	["РЕЦЕПТ: CRELLA'S CROZIER"] = "item_recipe_crellas_crozier",
	["РЕЦЕПТ: CRIMSON GUARD"] = "item_recipe_crimson_guard",
	["РЕЦЕПТ: CRYSTALYS"] = "item_recipe_lesser_crit",
	["РЕЦЕПТ: DAEDALUS"] = "item_recipe_greater_crit",
	["РЕЦЕПТ: DAGON"] = "item_recipe_dagon",
	["РЕЦЕПТ: DIFFUSAL BLADE"] = "item_recipe_diffusal_blade",
	["РЕЦЕПТ: DISPERSER"] = "item_recipe_disperser",
	["РЕЦЕПТ: DIVINE RAPIER"] = "item_recipe_rapier",
	["РЕЦЕПТ: DRAGON LANCE"] = "item_recipe_dragon_lance",
	["РЕЦЕПТ: DRUM OF ENDURANCE"] = "item_recipe_ancient_janggo",
	["РЕЦЕПТ: ESSENCE DISTILLER"] = "item_recipe_essence_distiller",
	["РЕЦЕПТ: ETERNAL SHROUD"] = "item_recipe_eternal_shroud",
	["РЕЦЕПТ: ETHEREAL BLADE"] = "item_recipe_ethereal_blade",
	["РЕЦЕПТ: EUL'S SCEPTER OF DIVINITY"] = "item_recipe_cyclone",
	["РЕЦЕПТ: EYE OF SKADI"] = "item_recipe_skadi",
	["РЕЦЕПТ: FALCON BLADE"] = "item_recipe_falcon_blade",
	["РЕЦЕПТ: FALLEN SKY"] = "item_recipe_fallen_sky",
	["РЕЦЕПТ: FORCE STAFF"] = "item_recipe_force_staff",
	["РЕЦЕПТ: GLEIPNIR"] = "item_recipe_gungir",
	["РЕЦЕПТ: GLIMMER CAPE"] = "item_recipe_glimmer_cape",
	["РЕЦЕПТ: GUARDIAN GREAVES"] = "item_recipe_guardian_greaves",
	["РЕЦЕПТ: HAND OF MIDAS"] = "item_recipe_hand_of_midas",
	["РЕЦЕПТ: HARPOON"] = "item_recipe_harpoon",
	["РЕЦЕПТ: HEADDRESS"] = "item_recipe_headdress",
	["РЕЦЕПТ: HEART OF TARRASQUE"] = "item_recipe_heart",
	["РЕЦЕПТ: HEAVEN'S HALBERD"] = "item_recipe_heavens_halberd",
	["РЕЦЕПТ: HELM OF THE DOMINATOR"] = "item_recipe_helm_of_the_dominator",
	["РЕЦЕПТ: HELM OF THE OVERLORD"] = "item_recipe_helm_of_the_overlord",
	["РЕЦЕПТ: HOLY LOCKET"] = "item_recipe_holy_locket",
	["РЕЦЕПТ: HURRICANE PIKE"] = "item_recipe_hurricane_pike",
	["РЕЦЕПТ: HYDRA'S BREATH"] = "item_recipe_hydras_breath",
	["РЕЦЕПТ: IRON TALON"] = "item_recipe_iron_talon",
	["РЕЦЕПТ: KAYA"] = "item_recipe_kaya",
	["РЕЦЕПТ: KAYA AND SANGE"] = "item_recipe_kaya_and_sange",
	["РЕЦЕПТ: KHANDA"] = "item_recipe_dc_khanda",
	["РЕЦЕПТ: LINKEN'S SPHERE"] = "item_recipe_sphere",
	["РЕЦЕПТ: LOTUS ORB"] = "item_recipe_lotus_orb",
	["РЕЦЕПТ: MAELSTROM"] = "item_recipe_maelstrom",
	["РЕЦЕПТ: MAGE SLAYER"] = "item_recipe_mage_slayer",
	["РЕЦЕПТ: MAGIC WAND"] = "item_recipe_magic_wand",
	["РЕЦЕПТ: MANTA STYLE"] = "item_recipe_manta",
	["РЕЦЕПТ: MASK OF MADNESS"] = "item_recipe_mask_of_madness",
	["РЕЦЕПТ: MEKANSM"] = "item_recipe_mekansm",
	["РЕЦЕПТ: METEOR HAMMER"] = "item_recipe_meteor_hammer",
	["РЕЦЕПТ: MJOLLNIR"] = "item_recipe_mjollnir",
	["РЕЦЕПТ: MONKEY KING BAR"] = "item_recipe_monkey_king_bar",
	["РЕЦЕПТ: NECRONOMICON"] = "item_recipe_necronomicon",
	["РЕЦЕПТ: NULL TALISMAN"] = "item_recipe_null_talisman",
	["РЕЦЕПТ: NULLIFIER"] = "item_recipe_nullifier",
	["РЕЦЕПТ: OCTARINE CORE"] = "item_recipe_octarine_core",
	["РЕЦЕПТ: ORB OF CORROSION"] = "item_recipe_orb_of_corrosion",
	["РЕЦЕПТ: ORCHID MALEVOLENCE"] = "item_recipe_orchid",
	["РЕЦЕПТ: OVERWHELMING BLINK"] = "item_recipe_overwhelming_blink",
	["РЕЦЕПТ: PARASMA"] = "item_recipe_devastator",
	["РЕЦЕПТ: PAVISE"] = "item_recipe_pavise",
	["РЕЦЕПТ: PHYLACTERY"] = "item_recipe_phylactery",
	["РЕЦЕПТ: PIPE OF INSIGHT"] = "item_recipe_pipe",
	["РЕЦЕПТ: RADIANCE"] = "item_recipe_radiance",
	["РЕЦЕПТ: REFRESHER ORB"] = "item_recipe_refresher",
	["РЕЦЕПТ: RING OF BASILIUS"] = "item_recipe_ring_of_basilius",
	["РЕЦЕПТ: RISTUL'S DEVOTION"] = "item_recipe_ristuls_devotion",
	["РЕЦЕПТ: ROD OF ATOS"] = "item_recipe_rod_of_atos",
	["РЕЦЕПТ: SANGE"] = "item_recipe_sange",
	["РЕЦЕПТ: SATANIC"] = "item_recipe_satanic",
	["РЕЦЕПТ: SCYTHE OF VYSE"] = "item_recipe_sheepstick",
	["РЕЦЕПТ: SHIVA'S GUARD"] = "item_recipe_shivas_guard",
	["РЕЦЕПТ: SILVER EDGE"] = "item_recipe_silver_edge",
	["РЕЦЕПТ: SKULL BASHER"] = "item_recipe_basher",
	["РЕЦЕПТ: SKYPIERCER"] = "item_recipe_skypiercer",
	["РЕЦЕПТ: SOLAR CREST"] = "item_recipe_solar_crest",
	["РЕЦЕПТ: SOUL RING"] = "item_recipe_soul_ring",
	["РЕЦЕПТ: SPECIALIST'S ARRAY"] = "item_recipe_specialists_array",
	["РЕЦЕПТ: SPIRIT VESSEL"] = "item_recipe_spirit_vessel",
	["РЕЦЕПТ: STARFORGE"] = "item_recipe_starforge",
	["РЕЦЕПТ: SWIFT BLINK"] = "item_recipe_swift_blink",
	["РЕЦЕПТ: TRANQUIL BOOTS"] = "item_recipe_tranquil_boots",
	["РЕЦЕПТ: TRIDENT"] = "item_recipe_trident",
	["РЕЦЕПТ: URN OF SHADOWS"] = "item_recipe_urn_of_shadows",
	["РЕЦЕПТ: VEIL OF DISCORD"] = "item_recipe_veil_of_discord",
	["РЕЦЕПТ: VLADMIR'S OFFERING"] = "item_recipe_vladmir",
	["РЕЦЕПТ: WIND WAKER"] = "item_recipe_wind_waker",
	["РЕЦЕПТ: WITCH BLADE"] = "item_recipe_witch_blade",
	["РЕЦЕПТ: WRAITH BAND"] = "item_recipe_wraith_band",
	["РЕЦЕПТ: WRAITH PACT"] = "item_recipe_wraith_pact",
	["РЕЦЕПТ: YASHA"] = "item_recipe_yasha",
	["РЕЦЕПТ: YASHA AND KAYA"] = "item_recipe_yasha_and_kaya",
	["РОСТ"] = "item_dark_carnival_affix_event_npc_tiny_grow",
	["РЫБА ЛЕВИАФАНА"] = "item_tidehunter_fish",
	["СОПРОТИВЛЕНИЕ МАГИИ ОТ ЭЛЕКТРИКА"] = "item_dark_carnival_affix_event_npc_zappy_magic_resistance",
	["СТЕКЛЯННАЯ ПУШКА"] = "item_dark_carnival_affix_event_npc_glass_cannon",
	["СУШКА"] = "item_dark_carnival_affix_event_npc_tiny_shrink",
	["УСИЛЕНИЕ ЗАКЛИНАНИЙ ОТ ЭЛЕКТРИКА"] = "item_dark_carnival_affix_event_npc_zappy_spell_amp",
	["ХРУПКОЕ ЯЙЦО"] = "item_dark_carnival_fragile_egg",
}
-- item values: gold per stat point, item stats, shard targets
local GOLD_PER = {agi = 75, all = 112.5, armor = 125, attack_range = 8, attack_speed = 22.5, cast_range = 5, cdr = 120, damage = 50, evasion = 86.67, hp = 4, hp_regen = 140, int = 75, lifesteal = 50, magic_res = 50, mana = 3.2, mana_regen = 250, ms = 15, spell_amp = 70, spell_lifesteal = 45, status_res = 50, str = 75}
local ITEM_DATA = {
	item_abyssal_blade = {c = 6150, s = {agi = 15, damage = 35, str = 30}, e = "a", act = true, parts = {"item_basher", "item_dragon_lance", "item_recipe_abyssal_blade"}},
	item_aeon_disk = {c = 3000, s = {hp = 250, mana = 300, status_res = 75}, parts = {"item_vitality_booster", "item_energy_booster", "item_recipe_aeon_disk"}},
	item_aether_lens = {c = 2100, s = {cast_range = 200, mana = 300, mana_regen = 2.5}, parts = {"item_energy_booster", "item_void_stone", "item_recipe_aether_lens"}},
	item_aghanims_shard = {c = 1400},
	item_aghanims_shard_roshan = {c = 1400, act = true},
	item_ambient_sorcery = {c = 1500, s = {int = 10}},
	item_ancient_janggo = {c = 1625, s = {int = 0, str = 8}, e = "a", act = true, parts = {"item_headdress", "item_belt_of_strength", "item_wind_lace", "item_recipe_ancient_janggo"}},
	item_angels_demise = {c = 5600, s = {all = 8, hp = 450, hp_regen = 7, mana = 450, mana_regen = 3}, e = "a", parts = {"item_phylactery", "item_soul_booster"}},
	item_arcane_blink = {c = 6800, s = {int = 25}, act = true, mob = true, parts = {"item_blink", "item_mystic_staff", "item_recipe_arcane_blink"}},
	item_arcane_boots = {c = 1500, s = {mana = 150, mana_regen = 0.25, ms = 50}, act = true, boots = true, parts = {"item_boots", "item_ring_of_basilius", "item_wizard_hat", "item_recipe_arcane_boots"}},
	item_armlet = {c = 2500, s = {armor = 6, attack_speed = 25, damage = 15, hp_regen = 5}, act = true, parts = {"item_helm_of_iron_will", "item_gloves", "item_blades_of_attack", "item_recipe_armlet"}},
	item_assault = {c = 5125, s = {armor = 10, attack_speed = 30}, e = "a", parts = {"item_buckler", "item_hyperstone", "item_platemail", "item_recipe_assault"}},
	item_basher = {c = 2875, s = {damage = 30, str = 10}, e = "a", parts = {"item_mithril_hammer", "item_belt_of_strength", "item_recipe_basher"}},
	item_bear_cloak = {c = 750, s = {magic_res = 15}},
	item_belt_of_strength = {c = 450, s = {str = 6}},
	item_berserkers_sabatons = {c = 5950, s = {armor = 10, attack_speed = 30, damage = 40, hp_regen = 5}, act = true, boots = true, parts = {"item_phase_boots", "item_armlet", "item_recipe_berserkers_sabatons"}},
	item_bfury = {c = 3900, s = {damage = 50, hp_regen = 7.5, mana_regen = 2.75}, e = "a", act = true, parts = {"item_pers", "item_broadsword", "item_broadsword", "item_quelling_blade", "item_recipe_bfury"}},
	item_black_king_bar = {c = 4050, s = {damage = 24, str = 10}, act = true, parts = {"item_mithril_hammer", "item_ogre_axe", "item_recipe_black_king_bar"}},
	item_blade_mail = {c = 2350, s = {armor = 7, damage = 15, int = 0}, act = true, parts = {"item_broadsword", "item_splintmail", "item_recipe_blade_mail"}},
	item_blade_of_alacrity = {c = 1000, s = {agi = 10}},
	item_blades_of_attack = {c = 450, s = {damage = 9}},
	item_blight_stone = {c = 300, e = "a"},
	item_blink = {c = 2250, act = true, mob = true},
	item_blitz_knuckles = {c = 1000, s = {attack_speed = 35}},
	item_blood_grenade = {c = 50, s = {hp = 50}, act = true},
	item_bloodslinger = {c = 925, s = {hp = 100, int = 8, mana_regen = 1.25}, act = true, parts = {"item_sobi_mask", "item_mantle", "item_mantle", "item_blood_grenade", "item_recipe_bloodslinger"}},
	item_bloodstone = {c = 4700, s = {hp = 625, hp_regen = 0, int = 15, mana = 450, spell_lifesteal = 20}, e = "s", act = true, parts = {"item_veil_of_discord", "item_soul_booster"}},
	item_bloodthorn = {c = 6250, s = {attack_speed = 70, damage = 20, int = 25, mana_regen = 4}, e = "a", act = true, parts = {"item_orchid", "item_oblivion_staff", "item_recipe_bloodthorn"}},
	item_bogduggs_baldric = {c = 1250, s = {armor = 10}},
	item_bogduggs_cudgel = {c = 3000, s = {damage = 20, str = 20}, e = "a"},
	item_bogduggs_lucky_femur = {c = 3250},
	item_boots = {c = 500, s = {ms = 45}, boots = true},
	item_boots_of_bearing = {c = 4225, s = {hp_regen = 18, int = 0, ms = 65, str = 8}, e = "a", act = true, boots = true, parts = {"item_tranquil_boots", "item_ancient_janggo", "item_ring_of_tarrasque"}},
	item_boots_of_elves = {c = 450, s = {agi = 6}},
	item_bottle = {c = 675, act = true},
	item_bracer = {c = 505, s = {agi = 2, damage = 0, hp = 50, hp_regen = 0.75, int = 2, str = 5}, parts = {"item_circlet", "item_gauntlets", "item_recipe_bracer"}},
	item_branches = {c = 55, s = {all = 1}, act = true},
	item_broadsword = {c = 1000, s = {damage = 15}},
	item_broom_handle = {c = 0, s = {armor = 4, damage = 8}, e = "a", parts = {"item_ring_of_protection", "item_quelling_blade", "item_recipe_broom_handle"}},
	item_buckler = {c = 425},
	item_butterfly = {c = 5000, s = {agi = 30, attack_speed = 30, damage = 30, evasion = 30}, parts = {"item_eagle", "item_talisman_of_evasion", "item_quarterstaff"}},
	item_caduceus = {c = 5400, s = {agi = 8, hp = 175, hp_regen = 6, int = 20, mana_regen = 3, str = 8}, e = "a", act = true, mob = true, parts = {"item_force_staff", "item_phylactery", "item_recipe_caduceus"}},
	item_carapace_of_qaldin = {c = 6000, s = {mana = 500}},
	item_caster_rapier = {c = 5600, s = {spell_amp = 50}, e = "s"},
	item_chainmail = {c = 500, s = {armor = 4}},
	item_chasm_stone = {c = 900, s = {hp = 0}},
	item_cheese = {c = 1000, act = true},
	item_circlet = {c = 155, s = {all = 2}},
	item_clarity = {c = 60, s = {mana_regen = 6}, act = true},
	item_claymore = {c = 1350, s = {damage = 20}},
	item_cloak = {c = 900, s = {magic_res = 18}},
	item_consecrated_wraps = {c = 2600, s = {all = 5, hp = 250, magic_res = 12}, parts = {"item_vitality_booster", "item_shawl", "item_crown", "item_recipe_consecrated_wraps"}},
	item_cornucopia = {c = 1200, s = {damage = 7, hp_regen = 5, mana_regen = 2}},
	item_courier = {c = 50, act = true},
	item_creed_of_omniscience = {c = 750},
	item_crellas_crozier = {c = 4800, s = {all = 6, hp = 450, mana = 450}, act = true, parts = {"item_ghost", "item_soul_booster", "item_recipe_crellas_crozier"}},
	item_crimson_guard = {c = 3725, s = {armor = 5, hp = 250, hp_regen = 9}, act = true, parts = {"item_vanguard", "item_buckler", "item_helm_of_iron_will", "item_recipe_crimson_guard"}},
	item_crown = {c = 450, s = {all = 4}},
	item_cyclone = {c = 2600, s = {int = 10, mana_regen = 2.5, ms = 20}, act = true, parts = {"item_staff_of_wizardry", "item_void_stone", "item_wind_lace", "item_recipe_cyclone"}},
	item_dagon = {c = 3000, s = {all = 6, cast_range = 60, hp = 200, mana = 350}, e = "s", act = true, parts = {"item_point_booster", "item_crown", "item_wizard_hat", "item_recipe_dagon"}},
	item_dagon_2 = {c = 4100, s = {all = 6, cast_range = 60, hp = 200, mana = 350}, e = "s", act = true, parts = {"item_dagon", "item_recipe_dagon"}},
	item_dagon_3 = {c = 5200, s = {all = 6, cast_range = 60, hp = 200, mana = 350}, e = "s", act = true, parts = {"item_dagon_2", "item_recipe_dagon"}},
	item_dagon_4 = {c = 6300, s = {all = 6, cast_range = 60, hp = 200, mana = 350}, e = "s", act = true, parts = {"item_dagon_3", "item_recipe_dagon"}},
	item_dagon_5 = {c = 7400, s = {all = 6, cast_range = 60, hp = 200, mana = 350}, e = "s", act = true, parts = {"item_dagon_4", "item_recipe_dagon"}},
	item_dark_carnival_fragile_egg = {c = 0},
	item_dark_carnival_goblins_greed_bag_of_gold = {c = 99999, act = true},
	item_dark_carnival_health_potion = {c = 0, act = true, tex = "dark_carnival_game_mode/dark_carnival_health_potion"},
	item_dark_carnival_huge_stuffed_animal = {c = 500, s = {ms = -20}, tex = "dark_carnival_game_mode/dark_carnival_huge_stuffed_animal"},
	item_dark_carnival_mana_potion = {c = 0, act = true, tex = "dark_carnival_game_mode/dark_carnival_mana_potion"},
	item_dark_carnival_socket_tool_duplicate = {c = 3125, tex = "dark_carnival_game_mode/dark_carnival_socket_tool_duplicate"},
	item_dark_carnival_socket_tool_extract = {c = 500, tex = "dark_carnival_game_mode/dark_carnival_socket_tool_extract"},
	item_dark_carnival_socket_tool_upgrade = {c = 1500, tex = "dark_carnival_game_mode/dark_carnival_socket_tool_upgrade"},
	item_dc_acorn_shot_tome = {c = 1000},
	item_dc_ballista = {c = 6500, s = {agi = 15, damage = 80, int = 10, str = 10}, e = "a", parts = {"item_dc_enchanted_quiver", "item_dragon_lance", "item_recipe_dc_ballista"}},
	item_dc_vermillion_robe = {c = 9425, s = {hp = 300, hp_regen = 10, armor = 6, damage = 60, evasion = 25}, act = true, tex = "dark_carnival_game_mode/vermillion_robe", parts = {"item_radiance", "item_crimson_guard", "item_recipe_dc_vermillion_robe"}},
	item_dc_arcanists_armor = {c = 8250, s = {hp = 250, all = 5, armor = 5, hp_regen = 15, magic_res = 30}, act = true, tex = "force_field", parts = {"item_consecrated_wraps", "item_pipe", "item_buckler", "item_recipe_dc_arcanists_armor"}},
	item_recipe_dc_vermillion_robe = {c = 1000},
	item_recipe_dc_arcanists_armor = {c = 1500},
	item_dc_boots_of_bearing = {c = 4225, s = {hp_regen = 18, int = 0, ms = 65, str = 8}, e = "a", act = true, tex = "boots_of_bearing", boots = true, parts = {"item_dc_tranquil_boots", "item_ancient_janggo", "item_ring_of_tarrasque"}},
	item_dc_bushwhack_tome = {c = 800, act = true},
	item_dc_conjurers_catalyst = {c = 3100, s = {int = 16, spell_amp = 10}, tex = "dark_carnival_game_mode/dc_conjurers_catalyst", parts = {"item_kaya", "item_chasm_stone", "item_recipe_dc_conjurers_catalyst"}},
	item_dc_devils_will = {c = 8500, s = {all = 11, cast_range = 210, hp = 250, mana = 475}, e = "s", act = true, tex = "dark_carnival_game_mode/devils_will", parts = {"item_dagon_5", "item_recipe_dc_devils_will"}},
	item_dc_divine_regalia = {c = 5000, s = {all = 10, damage = 60}, tex = "dark_carnival_game_mode/dc_divine_regalia", parts = {"item_relic", "item_diadem", "item_recipe_dc_divine_regalia"}},
	item_dc_elven_tunic = {c = 5500, s = {armor = 6, attack_speed = 60, evasion = 30}, tex = "dark_carnival_game_mode/dc_elven_tunic", parts = {"item_pelt_of_the_old_wolf", "item_hyperstone", "item_talisman_of_evasion", "item_recipe_dc_elven_tunic"}},
	item_dc_enchanted_quiver = {c = 2700, s = {attack_range = 85, damage = 291, int = 12}, e = "a", tex = "dark_carnival_game_mode/dc_enchanted_quiver", parts = {"item_broadsword", "item_staff_of_wizardry", "item_recipe_dc_enchanted_quiver"}},
	item_dc_fairy_trinket = {c = 850, s = {hp = 175, int = 5, spell_amp = 5}, e = "s", tex = "dark_carnival_game_mode/dc_fairy_trinket", parts = {"item_fluffy_hat", "item_mantle", "item_recipe_dc_fairy_trinket"}},
	item_dc_force_boots = {c = 4800, s = {cast_range = 200, hp = 175, int = 10, mana = 300, mana_regen = 2.5, ms = 115}, act = true, mob = true, boots = true, parts = {"item_boots", "item_force_staff", "item_aether_lens"}},
	item_dc_giants_ring = {c = 5700, s = {hp_regen = 5, str = 40}, tex = "dark_carnival_game_mode/dc_giants_ring", parts = {"item_ring_of_health", "item_reaver", "item_ogre_axe", "item_recipe_dc_giants_ring"}},
	item_dc_grove_bow = {c = 2000, s = {agi = 6, mana_regen = 0.7}, e = "a", parts = {"item_blitz_knuckles", "item_boots_of_elves", "item_sobi_mask", "item_recipe_dc_grove_bow"}},
	item_dc_havoc_hammer = {c = 5300, s = {damage = 35, str = 35}, e = "a", act = true, parts = {"item_reaver", "item_chasm_stone", "item_mithril_hammer"}},
	item_dc_imp_claw = {c = 2300, s = {damage = 45}, e = "a", parts = {"item_claymore", "item_blades_of_attack", "item_recipe_dc_imp_claw"}},
	item_dc_keen_optic = {c = 600, s = {cast_range = 85, int = 5, mana_regen = 1.4}, parts = {"item_sobi_mask", "item_mantle", "item_recipe_dc_keen_optic"}},
	item_dc_khanda = {c = 4600, s = {all = 6, damage = 32, hp_regen = 5.5, mana_regen = 2.25}, e = "a", parts = {"item_phylactery", "item_lesser_crit"}},
	item_dc_minotaur_horn = {c = 3925, s = {hp = 350, hp_regen = 6, ms = 925, str = 20}, e = "a", act = true, parts = {"item_sange", "item_vanguard", "item_wind_lace"}},
	item_dc_moment_of_courage_tome = {c = 800},
	item_dc_ofrenda = {c = 6800, s = {hp = 625, hp_regen = 0, int = 15, mana = 450, spell_lifesteal = 20}, e = "s", act = true, tex = "dark_carnival_game_mode/dc_ofrenda", parts = {"item_bloodstone", "item_chasm_stone", "item_dc_revenants_tome", "item_recipe_dc_ofrenda"}},
	item_dc_ogre_seal_totem = {c = 1250, s = {str = 8}, act = true},
	item_dc_overwhelming_odds_tome = {c = 800},
	item_dc_paladin_sword = {c = 4950, s = {damage = 45, spell_lifesteal = 10, str = 20}, e = "a", tex = "dark_carnival_game_mode/dc_paladin_sword", parts = {"item_sange", "item_vampire_fangs", "item_recipe_dc_paladin_sword"}},
	item_dc_penta_edged_sword = {c = 6500, s = {armor = 7}, e = "a", parts = {"item_broom_handle", "item_broadsword", "item_relic", "item_recipe_dc_penta_edged_sword"}},
	item_dc_press_the_attack_tome = {c = 1000},
	item_dc_princes_knife = {c = 4700, s = {damage = 26, hp = 200, hp_regen = 5.5, magic_res = 18, mana_regen = 4.3}, parts = {"item_falcon_blade", "item_mage_slayer", "item_recipe_dc_princes_knife"}},
	item_dc_proximity_mine_tome = {c = 850},
	item_dc_quickening_charm = {c = 2000, s = {cdr = 12, hp_regen = 7.5, mana_regen = 2.75}, tex = "dark_carnival_game_mode/dc_quickening_charm", parts = {"item_pers", "item_recipe_dc_quickening_charm"}},
	item_dc_reactive_tazer_tome = {c = 700, e = "a", act = true},
	item_dc_revenants_tome = {c = 1000},
	item_dc_scurry_tome = {c = 400},
	item_dc_sharpshooter_tome = {c = 400},
	item_dc_spell_prism = {c = 5400, s = {all = 15, cdr = 20, hp_regen = 8, mana_regen = 4}, tex = "dark_carnival_game_mode/dc_spell_prism", parts = {"item_dc_quickening_charm", "item_ultimate_orb", "item_recipe_dc_spell_prism"}},
	item_dc_sticky_bomb_tome = {c = 750},
	item_dc_stygian_desolator = {c = 5700, s = {damage = 100}, e = "a", tex = "dark_carnival_game_mode/dc_stygian_desolator", parts = {"item_desolator", "item_demon_edge"}},
	item_dc_telescope = {c = 5675, s = {agi = 15, int = 20, mana = 325, mana_regen = 4, str = 15}, e = "s", parts = {"item_dc_keen_optic", "item_aether_lens", "item_ultimate_orb"}},
	item_dc_timeless_relic = {c = 4650, s = {hp = 225, int = 35, spell_amp = 15}, e = "s", tex = "dark_carnival_game_mode/dc_timeless_relic", parts = {"item_dc_fairy_trinket", "item_mystic_staff", "item_recipe_dc_timeless_relic"}},
	item_dc_tranquil_boots = {c = 900, s = {hp_regen = 6, ms = 65}, act = true, tex = "tranquil_boots", boots = true, parts = {"item_boots", "item_wind_lace", "item_ring_of_regen"}},
	item_dc_trickster_cloak = {c = 5925, s = {armor = 10, hp = 225, magic_res = 25, mana = 225}, e = "a", act = true, parts = {"item_solar_crest", "item_glimmer_cape", "item_recipe_dc_trickster_cloak"}},
	item_dc_trident = {c = 7000, s = {agi = 30, attack_speed = 30, damage = 30, int = 30, spell_amp = 15, status_res = 30, str = 30}, e = "s", tex = "dark_carnival_game_mode/dc_trident", parts = {"item_kaya", "item_sange", "item_yasha", "item_recipe_dc_trident"}},
	-- Event gear without a published total is valued from its components only on a real offer.
	item_dc_mistwoods_striders = {c = 4325, offer_only = true, boots = true, parts = {"item_arcane_boots", "item_ancient_janggo", "item_recipe_dc_mistwoods_striders"}},
	item_recipe_dc_mistwoods_striders = {c = 1200},
	item_dc_pyrebrand = {c = 5700, offer_only = true, parts = {"item_radiance", "item_recipe_dc_pyrebrand"}},
	item_recipe_dc_pyrebrand = {c = 1000},
	item_dc_bronze_legion_gauntlets = {c = 4205, offer_only = true, parts = {"item_armlet", "item_bracer", "item_recipe_dc_bronze_legion_gauntlets"}},
	item_recipe_dc_bronze_legion_gauntlets = {c = 1200},
	item_dc_crusaders_sabatons = {c = 4350, offer_only = true, boots = true, parts = {"item_phase_boots", "item_vanguard", "item_recipe_dc_crusaders_sabatons"}},
	item_recipe_dc_crusaders_sabatons = {c = 1200},
	item_dc_bandits_arbalest = {c = 5150, offer_only = true, parts = {"item_maelstrom", "item_blitz_knuckles", "item_recipe_dc_bandits_arbalest"}},
	item_recipe_dc_bandits_arbalest = {c = 1200},
	item_dc_tomokan_ballista = {c = 4875, offer_only = true, parts = {"item_specialists_array", "item_falcon_blade", "item_recipe_dc_tomokan_ballista"}},
	item_recipe_dc_tomokan_ballista = {c = 1200},
	item_dc_ironwood_tree = {c = 4100, offer_only = true, parts = {"item_kaya", "item_chasm_stone", "item_recipe_dc_ironwood_tree"}},
	item_recipe_dc_ironwood_tree = {c = 1200},
	item_dc_cluster_bomb = {c = 4200, offer_only = true, parts = {"item_aether_lens", "item_chasm_stone", "item_recipe_dc_cluster_bomb"}},
	item_recipe_dc_cluster_bomb = {c = 1200},
	item_dc_tesla_coil = {c = 3955, offer_only = true, parts = {"item_rod_of_atos", "item_null_talisman", "item_recipe_dc_tesla_coil"}},
	item_recipe_dc_tesla_coil = {c = 1200},
	item_dc_explosive_spring = {c = 3850, offer_only = true, parts = {"item_voodoo_mask", "item_kaya", "item_recipe_dc_explosive_spring"}},
	item_recipe_dc_explosive_spring = {c = 1200},
	item_dc_demolitionists_boots = {c = 7200, offer_only = true, boots = true, parts = {"item_arcane_boots", "item_octarine_core", "item_recipe_dc_demolitionists_boots"}},
	item_recipe_dc_demolitionists_boots = {c = 600},
	item_dc_apex = {c = 7800, s = {all = 10, hp = 175, hp_regen = 3, armor = 6, mana_regen = 3, attack_speed = 20}, act = true, parts = {"item_dc_vambrace", "item_reaver", "item_recipe_dc_apex"}},
	item_recipe_dc_apex = {c = 3000},
	item_dc_vindicators_axe = {c = 6250, s = {agi = 20, damage = 60, attack_speed = 30, lifesteal = 22}, act = true, parts = {"item_mask_of_madness", "item_demon_edge", "item_yasha", "item_recipe_dc_vindicators_axe"}},
	item_recipe_dc_vindicators_axe = {c = 250},
	item_dc_vambrace = {c = 2000, s = {armor = 6, attack_speed = 20, hp = 175, hp_regen = 3, mana_regen = 3}, act = true, parts = {"item_bracer", "item_bracer", "item_recipe_dc_vambrace"}},
	item_demon_edge = {c = 2200, s = {damage = 40}},
	item_desolator = {c = 3500, s = {damage = 55}, e = "a", parts = {"item_mithril_hammer", "item_mithril_hammer", "item_blight_stone"}},
	item_devastator = {c = 5975, s = {armor = 7, attack_speed = 40, int = 40, mana_regen = 1.5}, e = "a", parts = {"item_witch_blade", "item_mystic_staff", "item_recipe_devastator"}},
	item_diadem = {c = 1000, s = {all = 6}},
	item_diffusal_blade = {c = 2500, s = {agi = 15, int = 10}, e = "a", act = true, parts = {"item_blade_of_alacrity", "item_robe", "item_recipe_diffusal_blade"}},
	item_disperser = {c = 6100, s = {agi = 40, int = 10}, act = true, parts = {"item_diffusal_blade", "item_eagle", "item_recipe_disperser"}},
	item_dragon_lance = {c = 2000, s = {agi = 15, attack_range = 130, str = 10}, e = "a", parts = {"item_blade_of_alacrity", "item_belt_of_strength", "item_recipe_dragon_lance"}},
	item_dust = {c = 80, act = true},
	item_eagle = {c = 2800, s = {agi = 25}},
	item_echo_sabre = {c = 2700, s = {damage = 20, mana_regen = 1.75, str = 15}, e = "a", parts = {"item_ogre_axe", "item_broadsword", "item_void_stone"}},
	item_enchanted_mango = {c = 65, act = true},
	item_energy_booster = {c = 800, s = {mana = 250}},
	item_essence_distiller = {c = 1775, s = {all = 3, armor = 6, mana = 150, mana_regen = 1.5}, act = true, parts = {"item_urn_of_shadows", "item_chainmail", "item_wizard_hat", "item_recipe_essence_distiller"}},
	item_eternal_shroud = {c = 3900, s = {hp = 250, magic_res = 20, str = 10}, parts = {"item_cloak", "item_ogre_axe", "item_vitality_booster", "item_recipe_eternal_shroud"}},
	item_ethereal_blade = {c = 5200, s = {agi = 25, int = 25, str = 25}, act = true, parts = {"item_ultimate_orb", "item_ghost", "item_recipe_ethereal_blade"}},
	item_faerie_fire = {c = 65, s = {damage = 2}, act = true},
	item_falcon_blade = {c = 1125, s = {damage = 14, hp = 200, mana_regen = 1.8}, parts = {"item_blades_of_attack", "item_fluffy_hat", "item_sobi_mask", "item_recipe_falcon_blade"}},
	item_flask = {c = 100, s = {hp_regen = 30}, act = true},
	item_fluffy_hat = {c = 250, s = {hp = 125}},
	item_flying_courier = {c = 100, act = true},
	item_force_staff = {c = 2200, s = {hp = 175, int = 10}, e = "s", act = true, mob = true, parts = {"item_staff_of_wizardry", "item_fluffy_hat", "item_recipe_force_staff"}},
	item_gauntlets = {c = 140, s = {str = 3}},
	item_gem = {c = 900, act = true},
	item_ghost = {c = 1500, s = {all = 5}, act = true},
	item_glimmer_cape = {c = 2150, s = {magic_res = 20}, act = true, parts = {"item_shadow_amulet", "item_shawl", "item_recipe_glimmer_cape"}},
	item_glimmerdark_shield = {c = 5500, s = {agi = 15, armor = 20, hp_regen = 40, int = 15, str = 15}, act = true},
	item_gloves = {c = 450, s = {attack_speed = 20}},
	item_gravel_foot = {c = 3000, s = {all = 8, hp_regen = 8, ms = 50}},
	item_greater_crit = {c = 5200, s = {damage = 88}, e = "a", parts = {"item_lesser_crit", "item_demon_edge", "item_recipe_greater_crit"}},
	item_guardian_greaves = {c = 4350, s = {armor = 5, mana = 150, mana_regen = 1, ms = 55}, act = true, boots = true, parts = {"item_arcane_boots", "item_mekansm", "item_recipe_guardian_greaves"}},
	item_guardian_shell = {c = 4250, s = {armor = 10, magic_res = 25}},
	item_gungir = {c = 4650, s = {int = 20, mana = 200}, act = true, parts = {"item_rod_of_atos", "item_point_booster", "item_chasm_stone", "item_recipe_gungir"}},
	item_hand_of_midas = {c = 2200, s = {attack_speed = 40}, act = true, parts = {"item_gloves", "item_recipe_hand_of_midas"}},
	item_harpoon = {c = 4700, s = {agi = 15, damage = 25, mana_regen = 2.5, str = 30}, e = "a", act = true, mob = true, parts = {"item_echo_sabre", "item_dragon_lance"}},
	item_headdress = {c = 425, s = {hp_regen = 0.5}},
	item_heart = {c = 5300, s = {str = 40}, parts = {"item_reaver", "item_ring_of_tarrasque", "item_recipe_heart"}},
	item_heavens_halberd = {c = 2400, s = {armor = 4.5, hp_regen = 4.5, str = 12}, act = true, parts = {"item_ogre_axe", "item_helm_of_iron_will", "item_recipe_heavens_halberd"}},
	item_helm_of_iron_will = {c = 975, s = {armor = 4, hp_regen = 4}},
	item_helm_of_the_dominator = {c = 2550, s = {all = 6, armor = 6, hp_regen = 6}, act = true, parts = {"item_helm_of_iron_will", "item_crown", "item_recipe_helm_of_the_dominator"}},
	item_helm_of_the_overlord = {c = 5650, s = {all = 21, armor = 7, hp_regen = 7}, act = true, parts = {"item_helm_of_the_dominator", "item_ultimate_orb", "item_recipe_helm_of_the_overlord"}},
	item_holy_locket = {c = 2250, s = {all = 7, hp = 0, mana = 0}, act = true, parts = {"item_magic_wand", "item_crown", "item_recipe_holy_locket"}},
	item_hurricane_pike = {c = 4550, s = {agi = 20, attack_range = 130, attack_speed = 100, hp = 200, int = 15, str = 15}, act = true, mob = true, parts = {"item_force_staff", "item_dragon_lance", "item_recipe_hurricane_pike"}},
	item_hydras_breath = {c = 5900, s = {attack_range = 150}, e = "a", parts = {"item_specialists_array", "item_dragon_lance", "item_orb_of_venom", "item_recipe_hydras_breath"}},
	item_hyperstone = {c = 2000, s = {attack_speed = 60}},
	item_ice_dragon_maw = {c = 1500, s = {attack_range = 100, damage = 12}},
	item_infused_raindrop = {c = 225, s = {mana_regen = 0.6}},
	item_invis_sword = {c = 3250, s = {attack_speed = 35, damage = 25}, act = true, parts = {"item_claymore", "item_blitz_knuckles", "item_shadow_amulet"}},
	item_javelin = {c = 900, e = "a"},
	item_kaya = {c = 2000, s = {int = 16, spell_amp = 6}, parts = {"item_staff_of_wizardry", "item_robe", "item_recipe_kaya"}},
	item_kaya_and_sange = {c = 4000, s = {int = 16, spell_amp = 10, str = 16}, e = "s", parts = {"item_kaya", "item_sange"}},
	item_lesser_crit = {c = 2000, s = {damage = 32}, e = "a", parts = {"item_claymore", "item_blades_of_attack", "item_recipe_lesser_crit"}},
	item_lifesteal = {c = 900, s = {lifesteal = 18}},
	item_longclaws_amulet = {c = 750, e = "s"},
	item_lotus_orb = {c = 3850, s = {armor = 10, hp_regen = 6.5, mana = 250, mana_regen = 4}, act = true, parts = {"item_pers", "item_platemail", "item_energy_booster", "item_recipe_lotus_orb"}},
	item_maelstrom = {c = 2950, s = {attack_speed = 25, damage = 25}, e = "a", parts = {"item_mithril_hammer", "item_gloves", "item_recipe_maelstrom"}},
	item_mage_slayer = {c = 3100, s = {damage = 12, hp_regen = 5.5, magic_res = 18, mana_regen = 2.5}, e = "s", parts = {"item_pers", "item_cloak", "item_blades_of_attack", "item_orb_of_venom"}},
	item_magic_stick = {c = 200, act = true},
	item_magic_wand = {c = 460, s = {all = 3}, act = true, parts = {"item_magic_stick", "item_branches", "item_branches", "item_recipe_magic_wand"}},
	item_manta = {c = 4550, s = {agi = 26, attack_speed = 15, int = 10, ms = 6, str = 10}, act = true, parts = {"item_yasha", "item_diadem", "item_recipe_manta"}},
	item_mantle = {c = 140, s = {int = 3}},
	item_mask_of_madness = {c = 1800, s = {attack_speed = 10, damage = 15, lifesteal = 22}, e = "a", act = true, parts = {"item_lifesteal", "item_quarterstaff"}},
	item_mekansm = {c = 1775, s = {armor = 5}, act = true, parts = {"item_headdress", "item_chainmail", "item_recipe_mekansm"}},
	item_meteor_hammer = {c = 2750, s = {agi = 6, int = 22, spell_amp = 6, str = 6}, act = true, parts = {"item_kaya", "item_crown", "item_recipe_meteor_hammer"}},
	item_mithril_hammer = {c = 1600, s = {damage = 24}},
	item_mjollnir = {c = 5500, s = {attack_speed = 90, damage = 25}, e = "a", act = true, parts = {"item_maelstrom", "item_hyperstone", "item_recipe_mjollnir"}},
	item_monkey_king_bar = {c = 5000, s = {attack_speed = 50, damage = 55}, e = "a", parts = {"item_demon_edge", "item_blitz_knuckles", "item_quarterstaff", "item_recipe_monkey_king_bar"}},
	item_moon_shard = {c = 4000, s = {attack_speed = 140}, act = true, parts = {"item_hyperstone", "item_hyperstone"}},
	item_mystic_staff = {c = 2800, s = {int = 25}},
	item_necronomicon = {c = 2700, s = {int = 15, str = 6}, act = true, parts = {"item_staff_of_wizardry", "item_belt_of_strength", "item_recipe_necronomicon"}},
	item_necronomicon_2 = {c = 3950, s = {int = 15, str = 6}, act = true, parts = {"item_necronomicon", "item_recipe_necronomicon"}},
	item_necronomicon_3 = {c = 5200, s = {int = 15, str = 6}, act = true, parts = {"item_necronomicon_2", "item_recipe_necronomicon"}},
	item_necronomicon_4 = {c = 6450, s = {int = 45, str = 35}, act = true, parts = {"item_necronomicon_3", "item_recipe_necronomicon_4"}},
	item_null_talisman = {c = 505, s = {agi = 2, int = 5, mana = 60, mana_regen = 1, str = 2}, parts = {"item_circlet", "item_mantle", "item_recipe_null_talisman"}},
	item_nullifier = {c = 4350, s = {armor = 10, damage = 75, hp_regen = 0}, act = true, parts = {"item_relic", "item_splintmail"}},
	item_oblivion_staff = {c = 1625, s = {attack_speed = 35, int = 10, mana_regen = 1.25}, parts = {"item_blitz_knuckles", "item_robe", "item_sobi_mask"}},
	item_oblivions_locket = {c = 600, s = {all = 5}, act = true},
	item_octarine_core = {c = 5100, s = {cdr = 20, hp = 450, mana = 450, mana_regen = 6}, parts = {"item_soul_booster", "item_tiara_of_selemene", "item_recipe_octarine_core"}},
	item_ogre_axe = {c = 1000, s = {str = 10}},
	item_orb_of_corrosion = {c = 880, s = {agi = 7}, e = "a", parts = {"item_orb_of_frost", "item_blight_stone", "item_slippers", "item_slippers"}},
	item_orb_of_frost = {c = 300},
	item_orb_of_venom = {c = 350},
	item_orchid = {c = 3275, s = {attack_speed = 35, damage = 20, int = 12, mana_regen = 2.5}, act = true, parts = {"item_oblivion_staff", "item_claymore", "item_recipe_orchid"}},
	item_overwhelming_blink = {c = 6800, s = {str = 25}, e = "a", act = true, mob = true, parts = {"item_blink", "item_reaver", "item_recipe_overwhelming_blink"}},
	item_pavise = {c = 1250, s = {armor = 3, hp = 175, mana = 175}, act = true, parts = {"item_wizard_hat", "item_fluffy_hat", "item_ring_of_protection", "item_recipe_pavise"}},
	item_paw_of_lucius = {c = 1250, s = {attack_speed = 15, str = 8}},
	item_pelt_of_the_old_wolf = {c = 1700, s = {armor = 4, evasion = 16}, parts = {"item_wind_lace", "item_ring_of_protection", "item_talisman_of_evasion"}},
	item_pers = {c = 1400, s = {hp_regen = 5.5, mana_regen = 2.25}, parts = {"item_ring_of_health", "item_void_stone"}},
	item_phase_boots = {c = 1450, s = {armor = 4, attack_speed = 0, damage = 15}, act = true, boots = true, parts = {"item_boots", "item_chainmail", "item_blades_of_attack"}},
	item_phylactery = {c = 2600, s = {all = 6, hp_regen = 5.5, mana_regen = 2.25}, e = "a", parts = {"item_pers", "item_diadem", "item_recipe_phylactery"}},
	item_pipe = {c = 3725, s = {all = 0, hp_regen = 14, magic_res = 20}, act = true, parts = {"item_ring_of_tarrasque", "item_cloak", "item_shawl", "item_recipe_pipe"}},
	item_platemail = {c = 1400, s = {armor = 10}},
	item_pocket_roshan = {c = 1000, act = true},
	item_point_booster = {c = 1200, s = {hp = 175, mana = 175}},
	item_power_treads = {c = 1400, s = {attack_speed = 25, damage = 0}, act = true, boots = true, parts = {"item_boots", "item_gloves", "item_belt_of_strength"}},
	item_precious_egg = {c = 600, s = {all = 6}},
	item_preserved_skull = {c = 3000, s = {int = 15}, e = "s"},
	item_quarterstaff = {c = 900, s = {damage = 10}},
	item_quelling_blade = {c = 100, act = true},
	item_radiance = {c = 4700, s = {damage = 55}, act = true, parts = {"item_relic", "item_talisman_of_evasion"}},
	item_rapier = {c = 5600, s = {damage = 250, spell_amp = 25}, act = true, parts = {"item_relic", "item_demon_edge"}},
	item_reaver = {c = 2800, s = {str = 25}},
	item_recipe_abyssal_blade = {c = 1275},
	item_recipe_aeon_disk = {c = 1200},
	item_recipe_aether_lens = {c = 600},
	item_recipe_ancient_janggo = {c = 525},
	item_recipe_arcane_blink = {c = 1750},
	item_recipe_arcane_boots = {c = 325},
	item_recipe_armlet = {c = 625},
	item_recipe_assault = {c = 1300},
	item_recipe_basher = {c = 825},
	item_recipe_berserkers_sabatons = {c = 2000},
	item_recipe_bfury = {c = 400},
	item_recipe_black_king_bar = {c = 1450},
	item_recipe_blade_mail = {c = 400},
	item_recipe_bloodslinger = {c = 420},
	item_recipe_bloodthorn = {c = 1350},
	item_recipe_bracer = {c = 210},
	item_recipe_broom_handle = {c = 325},
	item_recipe_caduceus = {c = 600},
	item_recipe_consecrated_wraps = {c = 700},
	item_recipe_crellas_crozier = {c = 300},
	item_recipe_crimson_guard = {c = 625},
	item_recipe_cyclone = {c = 675},
	item_recipe_dagon = {c = 1100},
	item_recipe_dc_ballista = {c = 1800},
	item_recipe_dc_conjurers_catalyst = {c = 200},
	item_recipe_dc_devils_will = {c = 1100},
	item_recipe_dc_divine_regalia = {c = 600},
	item_recipe_dc_elven_tunic = {c = 500},
	item_recipe_dc_enchanted_quiver = {c = 700},
	item_recipe_dc_fairy_trinket = {c = 460},
	item_recipe_dc_giants_ring = {c = 1200},
	item_recipe_dc_grove_bow = {c = 375},
	item_recipe_dc_imp_claw = {c = 500},
	item_recipe_dc_keen_optic = {c = 200},
	item_recipe_dc_ofrenda = {c = 200},
	item_recipe_dc_paladin_sword = {c = 1000},
	item_recipe_dc_penta_edged_sword = {c = 1500},
	item_recipe_dc_princes_knife = {c = 750},
	item_recipe_dc_quickening_charm = {c = 600},
	item_recipe_dc_spell_prism = {c = 600},
	item_recipe_dc_timeless_relic = {c = 1000},
	item_recipe_dc_trickster_cloak = {c = 1200},
	item_recipe_dc_trident = {c = 1000},
	item_recipe_dc_vambrace = {c = 990},
	item_recipe_devastator = {c = 400},
	item_recipe_diffusal_blade = {c = 1050},
	item_recipe_disperser = {c = 800},
	item_recipe_dragon_lance = {c = 550},
	item_recipe_essence_distiller = {c = 150},
	item_recipe_eternal_shroud = {c = 900},
	item_recipe_ethereal_blade = {c = 900},
	item_recipe_falcon_blade = {c = 250},
	item_recipe_force_staff = {c = 950},
	item_recipe_glimmer_cape = {c = 800},
	item_recipe_greater_crit = {c = 1000},
	item_recipe_guardian_greaves = {c = 1075},
	item_recipe_gungir = {c = 300},
	item_recipe_hand_of_midas = {c = 1750},
	item_recipe_heart = {c = 800},
	item_recipe_heavens_halberd = {c = 425},
	item_recipe_helm_of_the_dominator = {c = 1125},
	item_recipe_helm_of_the_overlord = {c = 300},
	item_recipe_holy_locket = {c = 1340},
	item_recipe_hurricane_pike = {c = 350},
	item_recipe_hydras_breath = {c = 1000},
	item_recipe_kaya = {c = 550},
	item_recipe_lesser_crit = {c = 200},
	item_recipe_lotus_orb = {c = 250},
	item_recipe_maelstrom = {c = 900},
	item_recipe_magic_wand = {c = 150},
	item_recipe_manta = {c = 1550},
	item_recipe_mekansm = {c = 850},
	item_recipe_meteor_hammer = {c = 300},
	item_recipe_mjollnir = {c = 550},
	item_recipe_monkey_king_bar = {c = 900},
	item_recipe_necronomicon = {c = 1250},
	item_recipe_necronomicon_4 = {c = 1250},
	item_recipe_null_talisman = {c = 210},
	item_recipe_octarine_core = {c = 400},
	item_recipe_orchid = {c = 300},
	item_recipe_overwhelming_blink = {c = 1750},
	item_recipe_pavise = {c = 575},
	item_recipe_phylactery = {c = 200},
	item_recipe_pipe = {c = 675},
	item_recipe_refresher = {c = 1600},
	item_recipe_rod_of_atos = {c = 250},
	item_recipe_sange = {c = 550},
	item_recipe_sheepstick = {c = 700},
	item_recipe_shivas_guard = {c = 1250},
	item_recipe_silver_edge = {c = 250},
	item_recipe_skypiercer = {c = 300},
	item_recipe_slippers_of_the_abyss = {c = 1150},
	item_recipe_solar_crest = {c = 600},
	item_recipe_soul_ring = {c = 350},
	item_recipe_specialists_array = {c = 550},
	item_recipe_sphere = {c = 600},
	item_recipe_spirit_vessel = {c = 850},
	item_recipe_starforge = {c = 450},
	item_recipe_swift_blink = {c = 1750},
	item_recipe_travel_boots = {c = 2000},
	item_recipe_treads_of_ermacor = {c = 2000},
	item_recipe_trident = {c = 1},
	item_recipe_ultimate_scepter_2 = {c = 1600},
	item_recipe_urn_of_shadows = {c = 370},
	item_recipe_vampire_fangs = {c = 300},
	item_recipe_veil_of_discord = {c = 350},
	item_recipe_wand_of_the_brine = {c = 600},
	item_recipe_watchers_gaze = {c = 1500},
	item_recipe_wind_waker = {c = 1400},
	item_recipe_witch_blade = {c = 650},
	item_recipe_wraith_band = {c = 210},
	item_recipe_wraith_pact = {c = 400},
	item_recipe_yasha = {c = 550},
	item_refresher = {c = 5000, s = {damage = 0, hp_regen = 14, mana_regen = 7}, act = true, parts = {"item_ring_of_tarrasque", "item_tiara_of_selemene", "item_recipe_refresher"}},
	item_refresher_shard = {c = 1000, s = {damage = 0, hp_regen = 0, mana_regen = 0}, act = true},
	item_relic = {c = 3400, s = {damage = 55}},
	item_ring_of_basilius = {c = 425, s = {mana_regen = 0.25}},
	item_ring_of_health = {c = 700, s = {hp_regen = 4.5}},
	item_ring_of_protection = {c = 175, s = {armor = 2}},
	item_ring_of_regen = {c = 175, s = {hp_regen = 1.25}},
	item_ring_of_tarrasque = {c = 1700, s = {hp_regen = 12}},
	item_ristuls_devotion = {c = 3800, s = {mana_regen = 1}, e = "s", parts = {"item_vladmir", "item_splintmail", "item_voodoo_mask"}},
	item_robe = {c = 450, s = {int = 6}},
	item_rod_of_atos = {c = 2250, s = {int = 15}, act = true, parts = {"item_staff_of_wizardry", "item_vitality_booster", "item_recipe_rod_of_atos"}},
	item_royale_with_cheese = {c = 2, act = true},
	item_sange = {c = 2000, s = {str = 16}, parts = {"item_ogre_axe", "item_belt_of_strength", "item_recipe_sange"}},
	item_sange_and_yasha = {c = 4000, s = {agi = 16, attack_speed = 20, status_res = 16, str = 16}, parts = {"item_sange", "item_yasha"}},
	item_satanic = {c = 5050, s = {damage = 25, lifesteal = 25, str = 25}, act = true, parts = {"item_reaver", "item_claymore", "item_lifesteal"}},
	item_shadow_amulet = {c = 900, act = true},
	item_shawl = {c = 450, s = {magic_res = 10}},
	item_sheepstick = {c = 5200, s = {int = 30, mana_regen = 8.5}, act = true, parts = {"item_mystic_staff", "item_tiara_of_selemene", "item_recipe_sheepstick"}},
	item_shivas_guard = {c = 4500, s = {armor = 17, hp_regen = 0}, e = "a", act = true, parts = {"item_platemail", "item_splintmail", "item_chasm_stone", "item_recipe_shivas_guard"}},
	item_sign_of_the_arachnid = {c = 2500, s = {agi = 15, attack_speed = 20}},
	item_silver_edge = {c = 5700, s = {attack_speed = 35, damage = 70, int = 0, mana_regen = 0, str = 0}, act = true, parts = {"item_invis_sword", "item_demon_edge", "item_recipe_silver_edge"}},
	item_skadi = {c = 5900, s = {all = 32, hp = 0, mana = 0}, e = "a", parts = {"item_ultimate_orb", "item_ultimate_orb", "item_orb_of_frost"}},
	item_skypiercer = {c = 6000, s = {armor = 5, evasion = 25, hp_regen = 5, str = 35}, act = true, parts = {"item_heavens_halberd", "item_sange", "item_talisman_of_evasion", "item_recipe_skypiercer"}},
	item_slippers = {c = 140, s = {agi = 3}},
	item_slippers_of_the_abyss = {c = 5800, s = {armor = 6, evasion = 20, lifesteal = 25, ms = 65}, e = "a", act = true, boots = true, parts = {"item_phase_boots", "item_mask_of_madness", "item_talisman_of_evasion", "item_recipe_slippers_of_the_abyss"}},
	item_smoke_of_deceit = {c = 50, s = {ms = 25}, act = true},
	item_sobi_mask = {c = 175, s = {mana_regen = 0.7}},
	item_solar_crest = {c = 2575, s = {all = 0, armor = 7, hp = 200, mana = 200}, e = "a", act = true, parts = {"item_pavise", "item_chainmail", "item_wind_lace", "item_recipe_solar_crest"}},
	item_soul_booster = {c = 3000, s = {hp = 425, mana = 425}, parts = {"item_point_booster", "item_vitality_booster", "item_energy_booster"}},
	item_soul_ring = {c = 805, s = {armor = 2, str = 6}, act = true, parts = {"item_ring_of_protection", "item_gauntlets", "item_gauntlets", "item_recipe_soul_ring"}},
	item_specialists_array = {c = 2550, e = "a", parts = {"item_blade_of_alacrity", "item_broadsword", "item_recipe_specialists_array"}},
	item_sphere = {c = 4800, s = {all = 17, hp_regen = 6.5, mana_regen = 4.25}, act = true, parts = {"item_pers", "item_ultimate_orb", "item_recipe_sphere"}},
	item_spirit_vessel = {c = 2725, s = {all = 10, armor = 2, hp = 0, mana_regen = 1.75}, act = true, parts = {"item_urn_of_shadows", "item_diadem", "item_recipe_spirit_vessel"}},
	item_splintmail = {c = 950, s = {armor = 7}},
	item_staff_of_wizardry = {c = 1000, s = {int = 10}},
	item_starforge = {c = 6000, s = {agi = 24, int = 40, spell_amp = 6, str = 24}, act = true, parts = {"item_meteor_hammer", "item_ultimate_orb", "item_recipe_starforge"}},
	item_stonework_pendant = {c = 3750, s = {spell_lifesteal = 10}},
	item_stony_coat = {c = 3250, s = {armor = 8, str = 16}},
	item_stout_shield = {c = 100},
	item_swift_blink = {c = 6800, s = {agi = 25, ms = 40}, act = true, mob = true, parts = {"item_blink", "item_eagle", "item_recipe_swift_blink"}},
	item_talisman_of_evasion = {c = 1300, s = {evasion = 15}},
	item_tango = {c = 90, s = {hp_regen = 7}, act = true},
	item_tango_single = {c = 30, s = {hp_regen = 3.5}, act = true},
	item_tiara_of_selemene = {c = 1700, s = {mana_regen = 5}},
	item_tome_of_knowledge = {c = 75, act = true},
	item_tpscroll = {c = 100, act = true},
	item_tranquil_boots = {c = 900, s = {armor = 0, hp_regen = 14, ms = 65}, boots = true, parts = {"item_boots", "item_wind_lace", "item_ring_of_regen"}},
	item_travel_boots = {c = 2500, s = {ms = 90}, boots = true, parts = {"item_boots", "item_recipe_travel_boots"}},
	item_travel_boots_2 = {c = 4500, s = {ms = 110}, boots = true, parts = {"item_travel_boots", "item_recipe_travel_boots"}},
	item_treads_of_ermacor = {c = 5400, s = {all = 12, attack_speed = 30, ms = 70}, e = "a", act = true, boots = true, parts = {"item_power_treads", "item_dc_vambrace", "item_recipe_treads_of_ermacor"}},
	item_trident = {c = 6001, s = {agi = 30, attack_speed = 30, int = 30, spell_amp = 30, status_res = 30, str = 30}, e = "a", parts = {"item_kaya", "item_sange", "item_yasha", "item_recipe_trident"}},
	item_ultimate_orb = {c = 2800, s = {all = 15}},
	item_ultimate_scepter = {c = 4200, s = {all = 10, hp = 175, mana = 175}, parts = {"item_point_booster", "item_staff_of_wizardry", "item_ogre_axe", "item_blade_of_alacrity"}},
	item_ultimate_scepter_2 = {c = 5800, parts = {"item_ultimate_scepter", "item_recipe_ultimate_scepter_2"}},
	item_ultimate_scepter_roshan = {c = 5800, act = true},
	item_urn_of_shadows = {c = 875, s = {all = 2, armor = 2, mana_regen = 1}, act = true, parts = {"item_sobi_mask", "item_ring_of_protection", "item_circlet", "item_recipe_urn_of_shadows"}},
	item_vampire_fangs = {c = 0, s = {spell_lifesteal = 8}, e = "a", parts = {"item_lifesteal", "item_voodoo_mask", "item_recipe_vampire_fangs"}},
	item_vanguard = {c = 1700, s = {hp = 250, hp_regen = 4.5}, parts = {"item_vitality_booster", "item_ring_of_health"}},
	item_veil_of_discord = {c = 1700, s = {hp = 175, int = 10, spell_amp = 8, spell_lifesteal = 18}, act = true, parts = {"item_voodoo_mask", "item_robe", "item_fluffy_hat", "item_recipe_veil_of_discord"}},
	item_vitality_booster = {c = 1000, s = {hp = 250}},
	item_vladmir = {c = 2200, s = {mana_regen = 0.75}, parts = {"item_buckler", "item_ring_of_basilius", "item_lifesteal", "item_blades_of_attack"}},
	item_void_stone = {c = 700, s = {mana_regen = 1.75}},
	item_voodoo_mask = {c = 650, s = {spell_lifesteal = 15}},
	item_wand_of_the_brine = {c = 5500, s = {int = 50, spell_amp = 10}, act = true, parts = {"item_mystic_staff", "item_kaya", "item_recipe_wand_of_the_brine"}},
	item_ward_dispenser = {c = 50, s = {hp = 75}, e = "s", act = true, parts = {"item_ward_sentry", "item_ward_observer"}},
	item_ward_observer = {c = 0, act = true},
	item_ward_sentry = {c = 50, act = true},
	item_watchers_gaze = {c = 5975, s = {armor = 8, damage = 80, hp_regen = 8}, e = "a", act = true, parts = {"item_desolator", "item_helm_of_iron_will", "item_recipe_watchers_gaze"}},
	item_wind_lace = {c = 225, s = {ms = 15}},
	item_wind_waker = {c = 6800, s = {int = 35, mana_regen = 3, ms = 25}, act = true, parts = {"item_cyclone", "item_mystic_staff", "item_recipe_wind_waker"}},
	item_winter_embrace = {c = 750, s = {armor = 3, int = 9}, e = "a"},
	item_witch_blade = {c = 2775, s = {armor = 5, attack_speed = 40, int = 12, mana_regen = 1.5}, e = "a", parts = {"item_oblivion_staff", "item_chainmail", "item_recipe_witch_blade"}},
	item_wizard_hat = {c = 250, s = {mana = 125}},
	item_wraith_band = {c = 505, s = {agi = 5, armor = 1.75, attack_speed = 10, int = 2, str = 2}, parts = {"item_circlet", "item_slippers", "item_recipe_wraith_band"}},
	item_wraith_pact = {c = 3800, s = {hp = 250, mana = 250}, act = true, parts = {"item_vladmir", "item_point_booster", "item_recipe_wraith_pact"}},
	item_yasha = {c = 2000, s = {agi = 16, attack_speed = 15}, parts = {"item_blade_of_alacrity", "item_boots_of_elves", "item_recipe_yasha"}},
	item_yasha_and_kaya = {c = 4000, s = {agi = 16, attack_speed = 20, int = 16, spell_amp = 10}, parts = {"item_yasha", "item_kaya"}},
}
local SHARD_OF = {
	arc_warden = {"tempest_double"},
	axe = {"culling_blade"},
	dark_seer = {"surge"},
	dazzle = {"nothl_projection"},
	gyrocopter = {"homing_missile"},
	invoker = {"emp", "sun_strike"},
	keeper_of_the_light = {"radiant_bind"},
	legion_commander = {"overwhelming_odds"},
	mars = {"spear"},
	void_spirit = {"aether_remnant"},
}
-- @generated end

-- rarity words as the shop prints them, in both languages
local RARITY = {
	COMMON = 1, UNCOMMON = 2, RARE = 3, EPIC = 4, MYTHICAL = 4, LEGENDARY = 5, ANCIENT = 6, DIVINE = 7, IMMORTAL = 8,
	ELDRITCH = -3, CURSED = -3, CURSE = -3,
	["ОБЫЧНАЯ"] = 1, ["ОБЫЧНЫЙ"] = 1, ["ОБЫЧНОЕ"] = 1,
	["НЕОБЫЧНАЯ"] = 2, ["НЕОБЫЧНЫЙ"] = 2, ["НЕОБЫЧНОЕ"] = 2,
	["РЕДКАЯ"] = 3, ["РЕДКИЙ"] = 3, ["РЕДКОЕ"] = 3,
	["ЭПИЧЕСКАЯ"] = 4, ["ЭПИЧЕСКИЙ"] = 4, ["ЭПИЧЕСКОЕ"] = 4,
	["МИФИЧЕСКАЯ"] = 4, ["МИФИЧЕСКИЙ"] = 4, ["МИФИЧЕСКОЕ"] = 4,
	["ЛЕГЕНДАРНАЯ"] = 5, ["ЛЕГЕНДАРНЫЙ"] = 5, ["ЛЕГЕНДАРНОЕ"] = 5,
	["ДРЕВНЯЯ"] = 6, ["ДРЕВНИЙ"] = 6, ["ДРЕВНЕЕ"] = 6,
	["БОЖЕСТВЕННАЯ"] = 7, ["БОЖЕСТВЕННЫЙ"] = 7, ["БОЖЕСТВЕННОЕ"] = 7,
	["БЕССМЕРТНАЯ"] = 8, ["БЕССМЕРТНЫЙ"] = 8, ["БЕССМЕРТНОЕ"] = 8,
	["ЖУТКАЯ"] = -3, ["ЖУТКИЙ"] = -3, ["ЖУТКОЕ"] = -3,
	["ПОТУСТОРОННЯЯ"] = -3, ["ПОТУСТОРОННИЙ"] = -3, ["ПОТУСТОРОННЕЕ"] = -3,
	["ПРОКЛЯТАЯ"] = -3, ["ПРОКЛЯТЫЙ"] = -3, ["ПРОКЛЯТОЕ"] = -3,
	["НЕВЕДОМАЯ"] = -3, ["НЕВЕДОМЫЙ"] = -3, ["НЕВЕДОМОЕ"] = -3,
	["КОШМАРНАЯ"] = -3, ["КОШМАРНЫЙ"] = -3, ["КОШМАРНОЕ"] = -3,
	-- title-case aliases in case a caller bypasses upper()
	["Обычная"] = 1, ["Обычный"] = 1, ["Обычное"] = 1,
	["Необычная"] = 2, ["Необычный"] = 2, ["Необычное"] = 2,
	["Редкая"] = 3, ["Редкий"] = 3, ["Редкое"] = 3,
	["Эпическая"] = 4, ["Эпический"] = 4, ["Эпическое"] = 4,
	["Мифическая"] = 4, ["Мифический"] = 4, ["Мифическое"] = 4,
	["Легендарная"] = 5, ["Легендарный"] = 5, ["Легендарное"] = 5,
	["Древняя"] = 6, ["Древний"] = 6, ["Древнее"] = 6,
	["Божественная"] = 7, ["Божественный"] = 7, ["Божественное"] = 7,
	["Бессмертная"] = 8, ["Бессмертный"] = 8, ["Бессмертное"] = 8,
	["Жуткая"] = -3, ["Жуткий"] = -3, ["Жуткое"] = -3,
	["Потусторонняя"] = -3, ["Потусторонний"] = -3, ["Потустороннее"] = -3,
	["Проклятая"] = -3, ["Проклятый"] = -3, ["Проклятое"] = -3,
}
local TIER_POINTS = {S = 5, A = 4, B = 3, C = 2, D = 1}
local SHOPKEEPER = "npc_dota_dark_carnival_funhouse_event_npc_funhouse_shopkeeper"

local zh=zh_catalog()
for title,id in pairs(zh.titles) do ITEM_BY_TITLE[title]=id end
return {
    DC_ZH = zh,
	SOUVENIR_TIER = SOUVENIR_TIER,
	OPTION_TITLES = OPTION_TITLES,
	ITEM_BY_TITLE = ITEM_BY_TITLE,
	GOLD_PER = GOLD_PER,
	ITEM_DATA = ITEM_DATA,
	SHARD_OF = SHARD_OF,
	RARITY = RARITY,
	TIER_POINTS = TIER_POINTS,
	SHOPKEEPER = SHOPKEEPER,
}
end
