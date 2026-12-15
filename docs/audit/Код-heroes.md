# heroes · исходное соответствие

[Карта всего проекта](Карта.md) · [Решения](Сравнение.md)

Указаны номера строк 3.8.94 и 3.6.1. Прочерк означает отсутствие однозначного соответствия по имени. Область функций, вызываемых через другие таблицы и обёртки, проверяйте в разделе решений.


## [heroes/arc_warden](../../dark_carnival/heroes/arc_warden.lua)

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastPosition`, `Ability.CastTarget`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.aw_is_my_double` | [20](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L20) | [12391](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12391) |
| `hb.aw_safe_pt` | [74](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L74) | [12445](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12445) |
| `hb.aw_mf_info` | [84](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L84) | [12455](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12455) |
| `hb.aw_mf_radius` | [111](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L111) | [12482](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12482) |
| `hb.aw_mf_duration` | [121](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L121) | [12493](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12493) |
| `hb.aw_has_double_bubble` | [131](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L131) | [12504](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12504) |
| `hb.aw_record_field` | [145](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L145) | [12518](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12518) |
| `hb.aw_active_field` | [161](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L161) | [12534](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12534) |
| `hb.aw_find_clones` | [186](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L186) | [12559](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12559) |
| `hb.aw_best_field_pos` | [209](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L209) | [12582](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12582) |
| `hb.aw_clone_order` | [266](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L266) | [12641](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12641) |
| `fight.aw_item_managed` | [316](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L316) | [12767](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12767) |
| `hb.aw_item_ready` | [321](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L321) | [12772](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12772) |
| `hb.aw_debuff_rem` | [339](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L339) | [12789](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12789) |
| `hb.aw_debuff_sent` | [359](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L359) | — |
| `hb.aw_pick_debuff_target` | [367](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L367) | [12807](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12807) |
| `eligible` | [368](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L368) | — |
| `hb.aw_clone_use_items` | [394](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L394) | [12832](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12832) |
| `double_order` | [424](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L424) | — |
| `hb.aw_clone_nearby_rune` | [575](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L575) | [13005](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13005) |
| `hb.aw_clone_safe_step` | [602](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L602) | [13032](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13032) |
| `hb.aw_clone_in_cast_phase` | [626](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L626) | [13056](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13056) |
| `hb.aw_clone_mark_cast` | [644](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L644) | [13074](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13074) |
| `hb.arc_warden_micro_clone` | [654](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L654) | [13084](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13084) |
| `hb.aw_safe_spawn_pos` | [883](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L883) | — |
| `hb.aw_best_spark_pos` | [917](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L917) | [13326](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13326) |
| `fight.arc_warden_burst_items` | [943](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L943) | [13352](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13352) |
| `add` | [949](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L949) | — |
| `note` | [968](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L968) | [13402](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13402) |
| `available` | [973](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L973) | — |
| `find` | [1006](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L1006) | — |
| `primed` | [1010](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L1010) | — |
| `hb.arc_warden` | [1022](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/arc_warden.lua#L1022) | [13601](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13601) |

## [heroes/axe](../../dark_carnival/heroes/axe.lua)

В файле встречаются обращения к `Ability.CastNoTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `souvenir` | [7](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L7) | — |
| `value` | [15](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L15) | — |
| `drum_running` | [24](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L24) | — |
| `spinning` | [39](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L39) | — |
| `fight.axe_observe` | [46](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L46) | — |
| `hb.axe_call` | [83](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L83) | [13737](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13737) |
| `hb.cull_target` | [101](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L101) | — |
| `hunger_target` | [125](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L125) | — |
| `add` | [133](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L133) | — |
| `gain` | [154](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L154) | — |
| `reserve_mana` | [183](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L183) | — |
| `soon` | [185](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L185) | — |
| `fight.axe_spin` | [200](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L200) | — |
| `leap_ok` | [239](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L239) | — |
| `fight.axe_escape` | [246](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L246) | — |
| `cull_execute` | [300](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L300) | — |
| `cull_landing` | [334](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L334) | — |
| `hb.axe` | [356](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/axe.lua#L356) | [13767](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13767) |

## [heroes/bex](../../dark_carnival/heroes/bex.lua)

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastPosition`, `Ability.CastTarget`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `bex_is_boss` | [8](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L8) | [10075](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10075) |
| `bex_get_ab` | [19](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L19) | [10086](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10086) |
| `bex_in_mass` | [25](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L25) | [10090](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10090) |
| `fight.bex_mass_active` | [37](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L37) | — |
| `bex_is_mad` | [41](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L41) | [10102](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10102) |
| `bex_allowed` | [47](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L47) | [10108](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10108) |
| `value` | [62](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L62) | — |
| `reach` | [67](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L67) | — |
| `real` | [72](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L72) | — |
| `ally` | [77](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L77) | — |
| `issued` | [82](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L82) | — |
| `forecast` | [91](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L91) | — |
| `in_beam` | [96](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L96) | — |
| `blood_pact` | [105](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L105) | — |
| `shriek_cast` | [110](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L110) | — |
| `add` | [145](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L145) | — |
| `evaluate` | [183](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L183) | — |
| `direction` | [217](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L217) | — |
| `active_stop` | [256](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L256) | — |
| `fight.bex_shrieking` | [277](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L277) | — |
| `end_beam` | [282](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L282) | — |
| `fight.bex_evade` | [291](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L291) | — |
| `fight.bex_check_shriek_stop` | [313](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L313) | [10152](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10152) |
| `covers` | [335](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L335) | — |
| `can_use` | [359](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L359) | — |
| `grasp_cast` | [364](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L364) | — |
| `consider` | [376](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L376) | — |
| `horrors_cast` | [413](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L413) | — |
| `tendril_cast` | [467](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L467) | — |
| `engorge` | [505](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L505) | — |
| `fight.bex_cover` | [538](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L538) | — |
| `fight.bex_step` | [590](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L590) | [10232](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10232) |
| `forward` | [611](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L611) | — |
| `scope.reset_bex` | [703](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/bex.lua#L703) | — |

## [heroes/crystal_maiden](../../dark_carnival/heroes/crystal_maiden.lua)

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastPosition`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `value` | [6](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L6) | — |
| `fight.cm_mana` | [13](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L13) | — |
| `consider` | [20](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L20) | — |
| `frost_line` | [57](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L57) | — |
| `field_plan` | [102](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L102) | — |
| `fight.cm_clone_pending` | [131](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L131) | — |
| `fight.cm_field_pending` | [136](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L136) | — |
| `fight.cm_clear_field` | [141](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L141) | — |
| `fight.cm_field_active` | [147](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L147) | — |
| `fight.cm_field_steers` | [156](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L156) | — |
| `fight.cm_field_locks` | [160](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L160) | — |
| `fight.cm_field_mode` | [164](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L164) | — |
| `fight.cm_field_actions` | [169](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L169) | — |
| `fight.cm_cancel` | [175](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L175) | — |
| `hb.cm_channel` | [201](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L201) | — |
| `watch_clone` | [258](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L258) | — |
| `watch_team` | [264](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L264) | — |
| `fight.cm_rescue` | [268](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L268) | — |
| `threat` | [277](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L277) | — |
| `test` | [306](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L306) | — |
| `fight.cm_observe` | [345](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L345) | — |
| `fight.cm_reserve_shard` | [370](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L370) | — |
| `clone_start` | [377](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L377) | — |
| `exit_clone` | [422](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L422) | — |
| `exit_nova` | [469](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L469) | — |
| `consider` | [501](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L501) | — |
| `fight.cm_exit_run` | [527](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L527) | — |
| `fight.cm_escape` | [569](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L569) | — |
| `fight.cm_follow` | [585](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L585) | — |
| `fight.cm_hold_steer` | [613](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L613) | — |
| `fight.cm_riding` | [617](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L617) | — |
| `fight.cm_cycle_ready` | [621](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L621) | — |
| `fight.cm_mount` | [634](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L634) | — |
| `fight.cm_course` | [644](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L644) | — |
| `fight.cm_driven` | [704](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L704) | — |
| `open_field` | [715](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L715) | — |
| `hb.cm` | [739](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L739) | [14707](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14707) |
| `freeze` | [812](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/crystal_maiden.lua#L812) | — |

## [heroes/dark_seer](../../dark_carnival/heroes/dark_seer.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `carriers` | [7](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L7) | — |
| `buffed` | [20](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L20) | — |
| `cast_ally` | [24](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L24) | — |
| `surge_target` | [30](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L30) | — |
| `shell_target` | [50](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L50) | — |
| `wall_at` | [76](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L76) | — |
| `hb.dark_seer` | [105](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L105) | [14822](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14822) |
| `chase` | [168](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dark_seer.lua#L168) | — |

## [heroes/dawnbreaker](../../dark_carnival/heroes/dawnbreaker.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `fight.solar_guardian` | [7](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dawnbreaker.lua#L7) | — |
| `consider` | [17](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dawnbreaker.lua#L17) | — |
| `score` | [42](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dawnbreaker.lua#L42) | — |
| `pulse_zone` | [88](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dawnbreaker.lua#L88) | — |
| `heal` | [104](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dawnbreaker.lua#L104) | — |
| `hb.dawnbreaker` | [121](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dawnbreaker.lua#L121) | [14267](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14267) |

## [heroes/dazzle](../../dark_carnival/heroes/dazzle.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `dazzle_aid` | [8](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dazzle.lua#L8) | — |
| `hb.dazzle` | [46](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/dazzle.lua#L46) | [14557](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14557) |

## [heroes/gyrocopter](../../dark_carnival/heroes/gyrocopter.lua)

В файле встречаются обращения к `Ability.CastNoTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.gyro_calldown_dir` | [6](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L6) | [15040](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15040) |
| `eval_dir` | [9](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L9) | [15043](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15043) |
| `flak_ready` | [64](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L64) | — |
| `prime_flak` | [115](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L115) | — |
| `barrage` | [121](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L121) | — |
| `consider` | [149](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L149) | — |
| `missile` | [179](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L179) | — |
| `fight.gyro_breakout` | [218](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L218) | — |
| `strike` | [229](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L229) | — |
| `hb.gyro` | [274](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L274) | [15097](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15097) |
| `allow` | [294](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/gyrocopter.lua#L294) | — |

## [heroes/hoodwink](../../dark_carnival/heroes/hoodwink.lua)

В файле встречаются обращения к `Ability.CastNoTarget`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `value` | [3](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L3) | — |
| `skill` | [10](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L10) | — |
| `impact` | [14](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L14) | — |
| `live` | [17](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L17) | — |
| `projected` | [22](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L22) | — |
| `tree` | [25](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L25) | — |
| `doomed` | [40](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L40) | — |
| `trap` | [54](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L54) | — |
| `acorn` | [87](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L87) | — |
| `captain` | [146](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L146) | — |
| `shoot` | [151](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L151) | — |
| `hb.hoodwink` | [193](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L193) | [16162](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L16162) |
| `aim` | [291](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L291) | — |
| `enough` | [355](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L355) | — |
| `hb.hoodwink_release` | [397](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L397) | — |
| `fight.hw_evade` | [417](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L417) | — |
| `fight.hw_charge` | [443](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/hoodwink.lua#L443) | — |

## [heroes/invoker](../../dark_carnival/heroes/invoker.lua)

Зависимости, названные явно — `assets.dc_dodger`.

В файле встречаются обращения к `Abilities.GetAll`, `Ability.CastNoTarget`, `Ability.CastPosition`, `Ability.CastTarget`, `Engine.RunScript`, `Panorama.GetPanelByName`, `Player.AttackTarget`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `inv_reset_mem` | [62](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L62) | [8794](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8794) |
| `inv_ab_name` | [81](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L81) | [8813](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8813) |
| `inv_safe_cast_pos` | [97](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L97) | [8829](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8829) |
| `inv_safe_cast_target` | [107](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L107) | [8840](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8840) |
| `inv_safe_cast_nt` | [117](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L117) | [8851](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8851) |
| `inv_dump_slots_once` | [126](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L126) | [8861](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8861) |
| `inv_valid_ab` | [146](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L146) | [8881](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8881) |
| `inv_record_cast` | [156](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L156) | [8891](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8891) |
| `inv_get_invoke` | [167](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L167) | [8902](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8902) |
| `inv_canon` | [178](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L178) | [8913](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8913) |
| `inv_latency` | [183](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L183) | [8918](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8918) |
| `invoker_bar` | [191](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L191) | [8926](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8926) |
| `invoker_bar_matches` | [220](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L220) | [8955](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8955) |
| `invoker_presses_full` | [233](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L233) | [8968](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8968) |
| `invoker_minimal_orbs` | [241](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L241) | [8976](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8976) |
| `inv_orb_info` | [275](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L275) | [9010](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9010) |
| `inv_recipe_learned` | [287](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L287) | [9022](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9022) |
| `inv_slots` | [294](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L294) | [9029](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9029) |
| `inv_find_ability` | [322](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L322) | [9057](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9057) |
| `inv_spell_cd` | [362](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L362) | [9097](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9097) |
| `inv_spell_allowed` | [377](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L377) | [9112](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9112) |
| `inv_is_invis` | [389](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L389) | [9124](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9124) |
| `inv_has_quas_scepter` | [394](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L394) | [9129](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9129) |
| `inv_has_cataclysm` | [408](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L408) | [9143](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9143) |
| `inv_hero_forward` | [415](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L415) | [9150](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9150) |
| `inv_clamp_pos` | [427](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L427) | [9162](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9162) |
| `inv_count_forged` | [436](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L436) | [9171](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9171) |
| `inv_micro_forges` | [450](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L450) | [9185](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9185) |
| `inv_eval_cast` | [467](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L467) | [9209](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9209) |
| `fight.invoker_auto_orbs` | [758](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L758) | [9530](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9530) |
| `fight.invoker_fast_tick` | [835](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L835) | [9607](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9607) |
| `fail_want` | [848](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L848) | [9620](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9620) |
| `fight.invoker_step` | [955](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L955) | [9730](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9730) |
| `fight.invoker_pick_aghanim` | [1071](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L1071) | [9880](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9880) |
| `send_choice` | [1082](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L1082) | [9891](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9891) |
| `findByType` | [1108](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L1108) | [9917](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9917) |
| `findClickable` | [1118](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L1118) | [9927](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9927) |
| `selectAndConfirm` | [1130](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/invoker.lua#L1130) | [9939](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L9939) |

## [heroes/keeper_of_the_light](../../dark_carnival/heroes/keeper_of_the_light.lua)

В файле встречаются обращения к `Ability.CastNoTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `chakra` | [7](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/keeper_of_the_light.lua#L7) | — |
| `hb.kotl` | [45](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/keeper_of_the_light.lua#L45) | [14623](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14623) |
| `fight.kotl_check_release` | [124](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/keeper_of_the_light.lua#L124) | [10043](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10043) |

## [heroes/kez](../../dark_carnival/heroes/kez.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.kez` | [13](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kez.lua#L13) | [15524](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15524) |

## [heroes/kunkka](../../dark_carnival/heroes/kunkka.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `value` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L5) | — |
| `charges_of` | [10](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L10) | — |
| `fight.tide_cone` | [16](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L16) | — |
| `fight.cast_tide` | [28](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L28) | — |
| `fight.cleave_score` | [53](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L53) | — |
| `record` | [79](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L79) | — |
| `fight.kunkka_damage` | [90](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L90) | — |
| `fight.kunkka_results` | [115](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L115) | — |
| `fight.kunkka_wave_blocked` | [141](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L141) | — |
| `torrent_delay` | [150](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L150) | — |
| `forecast` | [156](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L156) | — |
| `targets` | [193](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L193) | — |
| `center` | [212](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L212) | — |
| `turn_time` | [234](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L234) | — |
| `aim_torrent` | [242](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L242) | — |
| `combo` | [278](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L278) | — |
| `fight.ship_pending` | [348](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L348) | — |
| `hb.kunkka` | [355](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/kunkka.lua#L355) | [14386](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14386) |

## [heroes/largo](../../dark_carnival/heroes/largo.lua)

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastPosition`, `Ability.CastTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `largo_kit` | [22](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L22) | [7855](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7855) |
| `is_song_slot` | [51](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L51) | [7884](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7884) |
| `largo_log` | [75](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L75) | [7908](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7908) |
| `largo_rhapsody_mod` | [79](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L79) | [7912](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7912) |
| `largo_groovin_state` | [96](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L96) | [7929](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7929) |
| `performing` | [115](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L115) | — |
| `largo_is_singing` | [124](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L124) | [7948](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7948) |
| `fight.largo_active` | [130](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L130) | — |
| `largo_beat_interval` | [138](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L138) | [7973](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7973) |
| `largo_switch_ult` | [162](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L162) | [7997](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7997) |
| `largo_note_ready` | [201](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L201) | [8037](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8037) |
| `largo_dump_song_diag` | [218](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L218) | [8054](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8054) |
| `largo_has_buff` | [248](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L248) | [8084](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8084) |
| `fight.largo_on_particle` | [259](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L259) | [8095](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8095) |
| `support` | [297](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L297) | — |
| `sample` | [312](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L312) | — |
| `fight.largo_support` | [378](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L378) | — |
| `fight.largo_hold` | [382](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L382) | — |
| `resolve_note` | [389](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L389) | — |
| `evidence` | [405](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L405) | — |
| `fight.largo_results` | [441](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L441) | — |
| `largo_strum_on_beat` | [454](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L454) | [8162](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8162) |
| `usable` | [548](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L548) | — |
| `play` | [554](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L554) | — |
| `kind` | [590](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L590) | — |
| `song_state` | [610](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L610) | — |
| `fight.largo_step` | [631](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L631) | [8358](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8358) |
| `spell_range` | [700](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L700) | [8440](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8440) |
| `best_enemy_for` | [706](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L706) | [8446](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8446) |
| `has_croak_buff` | [722](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L722) | [8462](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8462) |
| `available` | [810](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L810) | — |
| `cast` | [816](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L816) | — |
| `back` | [980](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L980) | — |
| `fight.largo_beat_tick` | [1027](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L1027) | [8662](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8662) |
| `fight.largo_between_rounds` | [1054](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L1054) | — |
| `fight.largo_rest` | [1060](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L1060) | — |
| `fight.largo_idle` | [1079](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/largo.lua#L1079) | [8719](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L8719) |

## [heroes/legion_commander](../../dark_carnival/heroes/legion_commander.lua)

Зависимости, названные явно — `item_harpoon`.

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `fight.lc_item_managed` | [7](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L7) | [13884](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13884) |
| `fight.legion_burst_items` | [24](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L24) | [13901](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13901) |
| `can_use` | [37](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L37) | — |
| `fire_nt` | [45](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L45) | [13922](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13922) |
| `fire_toggle_on` | [55](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L55) | [13932](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L13932) |
| `eligible` | [135](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L135) | — |
| `stage_boss` | [141](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L141) | — |
| `control` | [147](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L147) | — |
| `state` | [149](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L149) | — |
| `fight.legion_rescue` | [158](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L158) | — |
| `consider` | [166](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L166) | — |
| `cluster` | [201](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L201) | — |
| `hb.legion` | [231](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/legion_commander.lua#L231) | [14011](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14011) |

## [heroes/lina](../../dark_carnival/heroes/lina.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `relevant` | [4](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/lina.lua#L4) | — |
| `fire_line` | [10](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/lina.lua#L10) | — |
| `laguna_target` | [55](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/lina.lua#L55) | — |
| `hb.lina` | [87](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/lina.lua#L87) | [15270](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15270) |

## [heroes/marci](../../dark_carnival/heroes/marci.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `partners` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L5) | — |
| `open` | [19](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L19) | — |
| `exposed` | [23](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L23) | — |
| `grapple` | [32](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L32) | — |
| `fight.marci_pending` | [83](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L83) | — |
| `fight.marci_throw` | [94](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L94) | — |
| `good` | [118](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L118) | — |
| `rebound` | [154](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L154) | — |
| `test` | [170](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L170) | — |
| `hb.marci` | [209](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/marci.lua#L209) | [15611](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15611) |

## [heroes/mars](../../dark_carnival/heroes/mars.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.mars` | [6](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/mars.lua#L6) | [14148](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14148) |

## [heroes/mirana](../../dark_carnival/heroes/mirana.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.mirana` | [9](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/mirana.lua#L9) | [15420](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15420) |

## [heroes/muerta](../../dark_carnival/heroes/muerta.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `captain` | [6](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/muerta.lua#L6) | — |
| `attackable` | [10](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/muerta.lua#L10) | — |
| `ricochet` | [17](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/muerta.lua#L17) | — |
| `hb.muerta` | [76](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/muerta.lua#L76) | [16076](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L16076) |

## [heroes/oracle](../../dark_carnival/heroes/oracle.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `edict_on` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/oracle.lua#L5) | — |
| `oracle_support` | [9](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/oracle.lua#L9) | — |
| `hb.oracle` | [71](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/oracle.lua#L71) | [14472](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14472) |

## [heroes/shredder](../../dark_carnival/heroes/shredder.lua)

В файле встречаются обращения к `Ability.CastNoTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `nearby_trees` | [9](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L9) | — |
| `clear_chain` | [37](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L37) | — |
| `chain` | [47](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L47) | — |
| `saw_target` | [100](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L100) | — |
| `hb.timber` | [130](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L130) | [16009](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L16009) |
| `fight.manual_chakram` | [218](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L218) | [10968](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10968) |
| `recall_reason` | [225](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L225) | [10975](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10975) |
| `fight.recall_chakram` | [246](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/shredder.lua#L246) | [10995](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10995) |

## [heroes/snapfire](../../dark_carnival/heroes/snapfire.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `available` | [11](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/snapfire.lua#L11) | — |
| `scatter_direction` | [18](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/snapfire.lua#L18) | — |
| `value` | [20](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/snapfire.lua#L20) | — |
| `fight.kisses_aim` | [31](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/snapfire.lua#L31) | — |
| `hb.snapfire` | [62](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/snapfire.lua#L62) | [16228](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L16228) |

## [heroes/sniper](../../dark_carnival/heroes/sniper.lua)

В файле встречаются обращения к `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `shooting` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L5) | — |
| `pressure` | [17](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L17) | — |
| `grenade` | [33](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L33) | — |
| `safe_finish` | [61](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L61) | — |
| `can_shoot` | [90](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L90) | — |
| `current_aim` | [103](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L103) | — |
| `cancel_aim` | [119](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L119) | — |
| `fight.sniper_evade` | [130](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L130) | — |
| `fight.sniper_recheck` | [135](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L135) | — |
| `fight.sniper_autocast` | [152](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L152) | — |
| `take_aim` | [200](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L200) | — |
| `blast_radius` | [235](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L235) | — |
| `physical_hit` | [241](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L241) | — |
| `splash` | [247](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L247) | — |
| `explosion_plan` | [259](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L259) | — |
| `fight.sniper_flak_target` | [287](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L287) | — |
| `shrapnel` | [326](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L326) | — |
| `clear` | [337](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L337) | — |
| `accept` | [380](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L380) | [31600](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L31600) |
| `hb.sniper` | [407](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/sniper.lua#L407) | [15172](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15172) |

## [heroes/spirit_breaker](../../dark_carnival/heroes/spirit_breaker.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `charging` | [9](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L9) | — |
| `bulldozing` | [13](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L13) | — |
| `valid_charge` | [18](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L18) | — |
| `landing` | [25](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L25) | — |
| `fight.sb_exit` | [39](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L39) | — |
| `can_return` | [83](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L83) | — |
| `watch_ward` | [99](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L99) | — |
| `has_ward` | [113](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L113) | — |
| `charge_beam` | [122](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L122) | — |
| `charge_bonus` | [143](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L143) | — |
| `ward_center` | [161](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L161) | — |
| `hb.spirit_breaker` | [196](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/spirit_breaker.lua#L196) | [14343](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14343) |

## [heroes/techies](../../dark_carnival/heroes/techies.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `value` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L5) | — |
| `affordable` | [12](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L12) | — |
| `tazer` | [21](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L21) | — |
| `stop_tazer` | [74](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L74) | — |
| `sticky` | [90](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L90) | — |
| `mines` | [104](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L104) | — |
| `blast` | [136](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L136) | — |
| `mad` | [169](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L169) | — |
| `hb.techies` | [193](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/techies.lua#L193) | [16351](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L16351) |

## [heroes/troll_warlord](../../dark_carnival/heroes/troll_warlord.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.troll_warlord` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/troll_warlord.lua#L5) | [15885](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15885) |

## [heroes/ursa](../../dark_carnival/heroes/ursa.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `shock` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/ursa.lua#L5) | — |
| `hb.ursa` | [35](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/ursa.lua#L35) | [15845](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15845) |

## [heroes/venomancer](../../dark_carnival/heroes/venomancer.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `striker` | [6](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/venomancer.lua#L6) | — |
| `consider` | [10](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/venomancer.lua#L10) | — |
| `ward_position` | [46](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/venomancer.lua#L46) | — |
| `test` | [54](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/venomancer.lua#L54) | — |
| `plague_target` | [120](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/venomancer.lua#L120) | — |
| `hb.venomancer` | [141](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/venomancer.lua#L141) | [14947](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L14947) |
| `skill` | [146](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/venomancer.lua#L146) | — |

## [heroes/void_spirit](../../dark_carnival/heroes/void_spirit.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.void_spirit` | [8](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/void_spirit.lua#L8) | [15708](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15708) |

## [heroes/windrunner](../../dark_carnival/heroes/windrunner.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `shackle_target` | [11](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/windrunner.lua#L11) | — |
| `value` | [20](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/windrunner.lua#L20) | — |
| `hb.windrunner` | [50](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/heroes/windrunner.lua#L50) | [15331](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15331) |
