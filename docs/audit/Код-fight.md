# fight · исходное соответствие

[Карта всего проекта](Карта.md) · [Решения](Сравнение.md)

Указаны номера строк 3.8.94 и 3.6.1. Прочерк означает отсутствие однозначного соответствия по имени. Область функций, вызываемых через другие таблицы и обёртки, проверяйте в разделе решений.


## [fight/aim](../../dark_carnival/fight/aim.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.observe_team` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L5) | — |
| `observe` | [14](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L14) | — |
| `hb.support_rows` | [45](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L45) | — |
| `hb.promised` | [66](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L66) | — |
| `hb.graved` | [72](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L72) | — |
| `hb.aid_target` | [78](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L78) | — |
| `consider` | [82](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L82) | — |
| `hb.future_hits` | [106](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L106) | — |
| `hb.magic_hit` | [120](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L120) | — |
| `hb.blast_cone` | [130](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L130) | — |
| `aim` | [149](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L149) | — |
| `hb.radius` | [170](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L170) | — |
| `hb.can_channel` | [175](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L175) | — |
| `hb.contact` | [188](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L188) | — |
| `active_zones` | [204](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L204) | — |
| `hb.new_zone` | [219](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L219) | — |
| `free` | [222](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L222) | — |
| `hb.place` | [243](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L243) | — |
| `hb.line_hits` | [257](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/aim.lua#L257) | — |

## [fight/core](../../dark_carnival/fight/core.lua)

Зависимости, названные явно — `assets.dc_item_ids`.

В файле встречаются обращения к `Entities.GetAll`, `Heroes.GetAll`, `NPCs.GetAll`, `PhysicalItems.GetAll`.

| Функция | Форк | Оригинал |
|---|---|---|
| `fight.spell_setting` | [9](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L9) | — |
| `fight.has_relic` | [14](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L14) | — |
| `fight.combat_health` | [22](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L22) | — |
| `fight.has_scepter` | [33](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L33) | — |
| `fight.loadout` | [40](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L40) | — |
| `remember` | [43](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L43) | — |
| `log` | [72](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L72) | — |
| `fight.item_icon_path` | [276](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L276) | [5666](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5666) |
| `fight.spell_icon_path` | [282](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L282) | [5672](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5672) |
| `disabled` | [296](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L296) | [5686](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5686) |
| `cur_frame` | [305](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L305) | [5695](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5695) |
| `fight.invalidate_world` | [309](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L309) | [5699](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5699) |
| `fight.world` | [317](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L317) | [5707](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5707) |
| `fight.entities` | [326](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L326) | [5716](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5716) |
| `fight.heroes` | [335](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L335) | [5725](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5725) |
| `fight.physical_items` | [344](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L344) | [5734](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5734) |
| `motion` | [357](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L357) | [5747](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5747) |
| `fight.forget` | [399](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L399) | [5787](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5787) |
| `hittable` | [413](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L413) | — |
| `match_prio_destroy` | [455](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L455) | [5832](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5832) |
| `is_dc_boss_name` | [463](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L463) | [5840](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5840) |
| `fight.sample_health` | [484](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L484) | — |
| `fight.expected_health` | [499](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L499) | — |
| `fight.spire_shield` | [507](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L507) | — |
| `fight.safe_spire` | [514](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L514) | — |
| `fight.enemies` | [531](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L531) | [5934](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5934) |
| `origin` | [592](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L592) | [5949](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5949) |
| `dist` | [597](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L597) | [5954](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5954) |
| `fight.skipped` | [635](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L635) | [5992](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L5992) |
| `is_save` | [651](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L651) | [6008](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6008) |
| `has` | [666](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L666) | — |
| `special` | [673](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L673) | [6030](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6030) |
| `fight.spell_info` | [686](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L686) | [6043](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6043) |
| `lead` | [914](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L914) | [6276](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6276) |
| `circle_score` | [921](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L921) | [6292](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6292) |
| `fight.best_circle` | [943](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L943) | [6331](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6331) |
| `add_cand` | [972](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L972) | — |
| `fight.best_line` | [1080](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L1080) | [6469](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6469) |
| `fight.nearest` | [1156](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L1156) | [6541](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6541) |
| `fight.best_unit` | [1169](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/core.lua#L1169) | [6554](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6554) |

## [fight/defense](../../dark_carnival/fight/defense.lua)

Зависимости, названные явно — `assets.dc_shared`.

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastPosition`, `Ability.CastTarget`, `NPCs.GetAll`.

| Функция | Форк | Оригинал |
|---|---|---|
| `rd.reset` | [43](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L43) | [11079](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11079) |
| `rd.ext_armlet_active` | [53](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L53) | [11091](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11091) |
| `fight.ext_armlet_active` | [59](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L59) | [11097](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11097) |
| `toggle` | [63](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L63) | — |
| `rd.restore` | [72](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L72) | — |
| `rd.armlet` | [93](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L93) | — |
| `rd.sample` | [127](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L127) | [11101](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11101) |
| `rd.scan_inv` | [160](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L160) | [11153](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11153) |
| `rd.get_spells` | [181](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L181) | [11174](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11174) |
| `rd.find_spell` | [200](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L200) | [11194](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11194) |
| `rd.item_ready` | [213](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L213) | [11207](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11207) |
| `rd.cast_item` | [230](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L230) | [11224](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11224) |
| `rd.cast_spell_on` | [257](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L257) | [11266](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11266) |
| `rd.try_item_self` | [286](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L286) | [11347](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11347) |
| `rd.try_item_ally` | [301](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L301) | [11368](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11368) |
| `fight.reactive_defense_tick` | [325](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/defense.lua#L325) | [11422](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11422) |

## [fight/dodger](../../dark_carnival/fight/dodger.lua)

Зависимости, названные явно — `assets.dc_fight`, `assets.dc_hazard`, `assets.dc_nav`, `assets.dc_shared`.

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastPosition`, `Ability.CastTarget`, `Heroes.GetAll`, `NPCs.InRadius`, `Player.PrepareUnitOrders`, `Render.Text`.

| Функция | Форк | Оригинал |
|---|---|---|
| `mod_rem` | [27](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L27) | [23175](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23175) |
| `gt_now` | [66](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L66) | — |
| `D.motion` | [76](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L76) | — |
| `D.mass_time` | [115](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L115) | — |
| `D.impact_shield` | [137](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L137) | — |
| `hero_defenses` | [142](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L142) | [23223](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23223) |
| `check_context` | [209](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L209) | [23315](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23315) |
| `should_dodge` | [261](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L261) | [23367](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23367) |
| `should_break_channel` | [381](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L381) | [23445](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23445) |
| `auto_latency` | [392](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L392) | [23456](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23456) |
| `check_walkable` | [443](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L443) | [23506](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23506) |
| `hero_forward` | [483](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L483) | [23546](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23546) |
| `face_time` | [495](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L495) | — |
| `dead_end_penalty` | [510](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L510) | [23573](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23573) |
| `ally_positions` | [523](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L523) | [23586](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23586) |
| `nearest_ally_dist` | [539](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L539) | [23649](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23649) |
| `ent_facing` | [563](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L563) | [23691](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23691) |
| `collect_enemies` | [580](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L580) | [23707](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23707) |
| `creep_crowd_penalty` | [732](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L732) | [23853](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23853) |
| `segment_bodyblocked` | [816](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L816) | [23953](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23953) |
| `nearest_spotlight` | [837](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L837) | [23974](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23974) |
| `light_core` | [853](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L853) | [23991](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23991) |
| `D.light_attack_ok` | [868](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L868) | — |
| `melee_hulls` | [879](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L879) | — |
| `spotlight_lead` | [884](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L884) | [23995](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23995) |
| `radial_gaps` | [897](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L897) | — |
| `radial_margin` | [973](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L973) | — |
| `meteor` | [991](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L991) | — |
| `D.lane_volley` | [998](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L998) | — |
| `D.volley_edges` | [1005](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1005) | — |
| `D.watch_volley` | [1025](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1025) | — |
| `D.volley_blocked` | [1037](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1037) | — |
| `D.exit_angles` | [1048](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1048) | — |
| `D.ball_angles` | [1086](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1086) | — |
| `build_candidates` | [1105](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1105) | [24405](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L24405) |
| `add` | [1108](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1108) | — |
| `volley_window` | [1567](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1567) | [24903](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L24903) |
| `D.melee_pressure` | [1577](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1577) | — |
| `collect_wheels` | [1589](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1589) | [24942](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L24942) |
| `wheel_future_risk` | [1611](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1611) | [24962](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L24962) |
| `D.wheel_turn` | [1660](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1660) | — |
| `clear` | [1664](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1664) | — |
| `open` | [1668](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1668) | — |
| `D.follow_wheel` | [1722](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1722) | — |
| `leg` | [1732](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1732) | — |
| `D.wheel_arrival` | [1760](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1760) | — |
| `D.primal_gap` | [1776](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1776) | — |
| `others` | [1779](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1779) | — |
| `D.wheel_gap` | [1816](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1816) | — |
| `clear` | [1848](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1848) | — |
| `packed` | [1880](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1880) | — |
| `find_best_escape` | [1910](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L1910) | [25005](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25005) |
| `other` | [2421](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2421) | [25505](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25505) |
| `can_cast_ab` | [2438](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2438) | [25522](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25522) |
| `mark_sent` | [2446](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2446) | [25530](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25530) |
| `cookie_value` | [2453](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2453) | — |
| `cookie_candidate` | [2459](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2459) | — |
| `avoid` | [2498](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2498) | — |
| `cookie_save` | [2514](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2514) | — |
| `threat` | [2534](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2534) | — |
| `D.force_escape` | [2565](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2565) | — |
| `avoid` | [2593](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2593) | — |
| `D.end_field` | [2628](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2628) | — |
| `cm_evade` | [2639](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2639) | — |
| `avoid` | [2664](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2664) | — |
| `check` | [2670](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2670) | — |
| `try_defensive_escape` | [2727](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2727) | [25543](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25543) |
| `cast` | [2737](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2737) | — |
| `humanizer_ready` | [2830](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2830) | [25619](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25619) |
| `D.clone_failed` | [2850](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2850) | — |
| `D.edge_window` | [2859](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2859) | — |
| `D.note_escape` | [2871](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2871) | — |
| `D.light_lag` | [2893](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2893) | — |
| `D.try_shukuchi` | [2905](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2905) | — |
| `issue_dodge_move` | [2929](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L2929) | [25637](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25637) |
| `count_nearby_barrage` | [3028](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3028) | [25700](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25700) |
| `D.wheel_pressure` | [3044](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3044) | — |
| `D.cm_exit_path` | [3064](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3064) | — |
| `avoid` | [3075](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3075) | — |
| `D.breakout_clear` | [3086](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3086) | [25755](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25755) |
| `filter` | [3091](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3091) | [25761](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25761) |
| `D.keep_sidestep` | [3106](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3106) | — |
| `D.filter_order` | [3127](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3127) | [25775](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25775) |
| `filter_fn` | [3138](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3138) | — |
| `D.objective_danger` | [3272](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3272) | — |
| `D.light_entry` | [3289](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3289) | — |
| `test` | [3296](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3296) | — |
| `D.tick` | [3348](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3348) | [25953](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L25953) |
| `filter_fn` | [3390](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3390) | — |
| `filter_fn` | [3417](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L3417) | — |
| `D.draw_preview` | [4092](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4092) | [26553](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26553) |
| `D.reset` | [4111](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4111) | [26572](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26572) |
| `publish` | [4167](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4167) | — |
| `apply` | [4187](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4187) | — |
| `sync` | [4213](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4213) | — |
| `D.sync_umbrella` | [4224](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4224) | — |
| `D.setup_umbrella` | [4239](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4239) | — |
| `D.retry_umbrella_restore` | [4252](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4252) | — |
| `D.release` | [4259](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4259) | [26607](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26607) |
| `D.set_preview` | [4265](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4265) | [26603](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26603) |
| `D.primal_close` | [4271](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4271) | — |
| `D.can_cast_at` | [4277](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4277) | [26613](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26613) |
| `D.boss_approach` | [4299](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4299) | — |
| `route` | [4309](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4309) | — |
| `D.spotlight_action` | [4339](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/dodger.lua#L4339) | — |

## [fight/engagement](../../dark_carnival/fight/engagement.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `fight.elite` | [20](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L20) | — |
| `fight.volley_target` | [28](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L28) | — |
| `fight.engagement` | [38](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L38) | — |
| `fight.safe_dash` | [95](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L95) | — |
| `ward_hold` | [122](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L122) | — |
| `fight.hold_damage` | [140](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L140) | — |
| `fight.cast_window` | [191](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L191) | [6788](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6788) |
| `fight.managed_spell` | [197](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/engagement.lua#L197) | — |

## [fight/escape](../../dark_carnival/fight/escape.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `E.siphon` | [7](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L7) | — |
| `E.siphon_reach` | [25](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L25) | — |
| `E.kidnap` | [64](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L64) | — |
| `E.finale` | [104](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L104) | — |
| `E.fan_gap` | [143](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L143) | — |
| `E.urgent` | [153](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L153) | — |
| `E.time_gap` | [160](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L160) | — |
| `E.time_edges` | [164](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L164) | — |
| `clip_axis` | [182](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L182) | — |
| `E.time_path` | [193](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L193) | — |
| `E.burning` | [217](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L217) | — |
| `E.jelly` | [244](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L244) | — |
| `E.pool` | [254](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L254) | — |
| `E.pulverize` | [269](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L269) | — |
| `E.primal_close` | [315](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L315) | — |
| `E.sample_motion` | [328](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L328) | — |
| `E.trample` | [344](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L344) | — |
| `E.sweep` | [370](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L370) | — |
| `E.ball_landing` | [413](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L413) | — |
| `E.merge_landings` | [522](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L522) | — |
| `E.show_ball` | [552](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L552) | — |
| `E.impact_gap` | [567](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L567) | — |
| `E.cleave_gap` | [582](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L582) | — |
| `E.cleave` | [599](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L599) | — |
| `E.shock_contact` | [608](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L608) | — |
| `gap` | [614](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L614) | — |
| `E.shock` | [637](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L637) | — |
| `E.shock_radius` | [662](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L662) | — |
| `E.shock_ring` | [673](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L673) | — |
| `E.field_edges` | [693](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L693) | — |
| `E.candidates` | [736](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/escape.lua#L736) | — |

## [fight/golem](../../dark_carnival/fight/golem.lua)

Зависимости, названные явно — `assets.dc_hazard`, `assets.dc_nav`, `assets.dc_shared`.

В файле встречаются обращения к `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `G.is` | [11](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L11) | — |
| `G.owned` | [15](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L15) | — |
| `live` | [44](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L44) | — |
| `order` | [48](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L48) | — |
| `physical` | [77](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L77) | — |
| `route` | [81](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L81) | — |
| `escape` | [85](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L85) | — |
| `consider` | [91](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L91) | — |
| `command` | [127](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L127) | — |
| `G.reset` | [198](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L198) | — |
| `G.pulse` | [202](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L202) | — |
| `G.refresh` | [226](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/golem.lua#L226) | — |

## [fight/hazards](../../dark_carnival/fight/hazards.lua)

Зависимости, названные явно — `assets.dc_escape`, `assets.dc_infest`, `assets.dc_menu`, `assets.dc_shared`.

В файле встречаются обращения к `Heroes.GetAll`, `NPCs.GetAll`, `NPCs.InRadius`, `Render.PolyLine`, `Render.Text`.

| Функция | Форк | Оригинал |
|---|---|---|
| `H.ls_rage` | [376](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L376) | [18924](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L18924) |
| `H.ls_flank` | [391](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L391) | [18939](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L18939) |
| `pt_ignored` | [408](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L408) | [18956](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L18956) |
| `match_rule` | [740](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L740) | [19287](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19287) |
| `gt_now` | [770](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L770) | — |
| `safe_uname` | [778](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L778) | [19327](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19327) |
| `ent_forward` | [787](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L787) | [19423](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19423) |
| `is_ally_npc` | [800](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L800) | [19436](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19436) |
| `refresh_ally_heroes` | [810](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L810) | [19446](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19446) |
| `team_has_hero` | [825](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L825) | [19461](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19461) |
| `extract_radius` | [834](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L834) | [19470](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19470) |
| `short_label` | [844](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L844) | [19480](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19480) |
| `rebuild_dense` | [852](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L852) | [19488](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19488) |
| `whoopie_shot` | [923](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L923) | [19530](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19530) |
| `is_morph_spell` | [953](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L953) | [19554](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19554) |
| `H.hw_lane` | [962](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L962) | — |
| `H.hw_handoff` | [989](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L989) | — |
| `morph_song` | [1002](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1002) | [19588](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19588) |
| `H.on_start_sound` | [1013](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1013) | [19599](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19599) |
| `handoff_ranged` | [1027](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1027) | — |
| `H.clear_tendrils` | [1057](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1057) | — |
| `H.tendrils_shot` | [1062](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1062) | — |
| `H.tendrils_aim` | [1081](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1081) | — |
| `lane` | [1088](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1088) | — |
| `linear_range` | [1108](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1108) | [19610](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19610) |
| `waveform_form` | [1114](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1114) | [19617](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19617) |
| `refine_waveform` | [1125](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1125) | [19636](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19636) |
| `H.burn_lane` | [1136](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1136) | — |
| `register_linear` | [1153](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1153) | [19644](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19644) |
| `H.on_linear_create` | [1281](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1281) | [19700](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19700) |
| `H.on_linear_destroy` | [1321](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1321) | [19740](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19740) |
| `sync_linear_projectiles` | [1328](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1328) | [19746](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19746) |
| `on_track_proj` | [1379](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1379) | [19798](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19798) |
| `H.on_target_projectile_destroy` | [1445](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1445) | [19842](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19842) |
| `observe_release` | [1462](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1462) | [19859](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19859) |
| `H.wheel_forecast` | [1475](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1475) | [19890](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19890) |
| `in_cogliacci` | [1491](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1491) | [19923](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19923) |
| `merge_blast` | [1501](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1501) | [19933](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19933) |
| `retain_strike` | [1517](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1517) | [19949](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19949) |
| `is_pie_marker` | [1545](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1545) | [19987](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L19987) |
| `rock_landing` | [1561](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1561) | — |
| `H.sven_hammer` | [1583](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1583) | — |
| `H.morph_room` | [1612](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1612) | — |
| `H.allied_shrapnel_thinker` | [1619](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1619) | — |
| `H.shrapnel_recent` | [1626](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1626) | — |
| `H.shrapnel_warning` | [1631](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1631) | — |
| `H.shrapnel_launch` | [1641](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1641) | — |
| `H.shrapnel_confirm` | [1651](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1651) | — |
| `H.shrapnel_ground` | [1672](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1672) | — |
| `H.morph_mark` | [1686](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1686) | — |
| `H.lich_room` | [1711](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1711) | — |
| `H.ice_mark` | [1716](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1716) | — |
| `H.sven_mark` | [1723](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1723) | — |
| `update_landing` | [1744](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1744) | [20001](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20001) |
| `retain_landing` | [1789](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1789) | [20119](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20119) |
| `H.bubble_impact` | [1827](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1827) | — |
| `H.on_particle_create` | [1835](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L1835) | [20272](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20272) |
| `light_motion` | [2013](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2013) | [20417](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20417) |
| `update_spotlight_slot` | [2038](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2038) | [20435](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20435) |
| `on_pt_cp` | [2073](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2073) | [20518](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20518) |
| `H.on_particle_update_ent` | [2318](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2318) | [20696](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20696) |
| `H.on_particle_destroy` | [2377](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2377) | [20752](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20752) |
| `H.smash_info` | [2413](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2413) | [20781](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20781) |
| `thinker_rule` | [2436](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2436) | [20805](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20805) |
| `H.clown_jump` | [2452](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2452) | — |
| `H.giant_ready` | [2470](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2470) | — |
| `H.clown_ready` | [2489](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2489) | — |
| `H.on_modifier_create` | [2521](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2521) | [20821](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20821) |
| `H.on_modifier_update` | [2701](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2701) | [20992](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20992) |
| `H.on_modifier_destroy` | [2705](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2705) | [20996](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L20996) |
| `match_moving_spec` | [2741](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2741) | [21038](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21038) |
| `H.lich_shield` | [2755](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2755) | — |
| `register_moving_ent` | [2762](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2762) | [21050](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21050) |
| `H.on_entity_create` | [2779](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2779) | [21066](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21066) |
| `H.on_entity_destroy` | [2784](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2784) | [21071](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21071) |
| `H.barrel_radius` | [2802](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2802) | [21089](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21089) |
| `cast_spec` | [2812](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2812) | [21099](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21099) |
| `H.tide_slide` | [2826](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2826) | — |
| `H.track_slide` | [2848](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2848) | — |
| `H.onslaught` | [2867](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2867) | — |
| `H.archer_lane` | [2918](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2918) | — |
| `H.bubble_lane` | [2941](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2941) | — |
| `H.flame_lane` | [2960](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2960) | — |
| `H.morph_field` | [2985](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2985) | — |
| `register_cast_hazard` | [2999](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L2999) | [21115](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21115) |
| `H.on_unit_animation` | [3227](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3227) | [21297](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21297) |
| `H.release_icicle` | [3263](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3263) | — |
| `H.on_unit_animation_end` | [3278](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3278) | [21329](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21329) |
| `H.on_npc_dying` | [3308](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3308) | [21383](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21383) |
| `H.flop_ready` | [3335](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3335) | — |
| `H.track_flop` | [3355](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3355) | — |
| `landing` | [3391](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3391) | — |
| `H.sven_ready` | [3417](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3417) | — |
| `H.swipe_reach` | [3447](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3447) | — |
| `H.tusk_windup` | [3497](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3497) | — |
| `H.elite_fire` | [3528](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3528) | — |
| `scan_casts_and_units` | [3538](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3538) | [21438](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21438) |
| `update_moving_units` | [3816](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3816) | [21736](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21736) |
| `scan_spotlight_thinkers` | [3891](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3891) | [21842](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21842) |
| `roll_ball` | [3958](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3958) | — |
| `H.tick` | [3978](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L3978) | [21907](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L21907) |
| `H.active_list` | [4082](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4082) | [22011](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22011) |
| `H.finale_channel_unsafe` | [4088](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4088) | — |
| `H.lich_channel_unsafe` | [4107](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4107) | — |
| `H.safe_zones` | [4121](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4121) | [22013](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22013) |
| `H.reset` | [4123](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4123) | [22020](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22020) |
| `contact` | [4179](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4179) | [22076](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22076) |
| `H.fire_width` | [4195](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4195) | — |
| `H.fire_gap` | [4199](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4199) | — |
| `H.line_radius` | [4209](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4209) | [22090](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22090) |
| `ball_contact` | [4220](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4220) | — |
| `eval_one` | [4229](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4229) | [22099](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22099) |
| `H.clown_volley` | [4402](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4402) | — |
| `H.query` | [4420](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4420) | [22250](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22250) |
| `clip_axis` | [4510](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4510) | — |
| `phase_contact` | [4520](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4520) | [22343](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22343) |
| `moving_contact_at` | [4528](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4528) | [22350](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22350) |
| `moving_contact` | [4559](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4559) | [22378](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22378) |
| `wheel_phase` | [4619](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4619) | — |
| `wheel_path` | [4628](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4628) | [22442](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22442) |
| `H.radial_step_gap` | [4649](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4649) | — |
| `wheel_contact` | [4675](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4675) | [22510](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22510) |
| `H.forecast_crossing` | [4705](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4705) | [22539](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22539) |
| `area_contact` | [4719](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4719) | [22555](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22555) |
| `in_light` | [4766](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4766) | [22618](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22618) |
| `H.landing_in_light` | [4779](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4779) | — |
| `H.eval_segment` | [4784](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4784) | [22630](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22630) |
| `inside` | [4871](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L4871) | [15516](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L15516) |
| `danger_at_scalar` | [5003](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5003) | [22788](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22788) |
| `H.enable_bus` | [5057](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5057) | [22841](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22841) |
| `H._reset_shadow` | [5068](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5068) | [22852](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22852) |
| `hit_key` | [5073](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5073) | [22857](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22857) |
| `H.shadow_tick` | [5086](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5086) | [22870](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22870) |
| `probe` | [5096](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5096) | [22880](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22880) |
| `match_hit` | [5117](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5117) | [22901](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22901) |
| `H.check_light` | [5142](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5142) | — |
| `H.on_entity_hurt` | [5174](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5174) | [22924](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22924) |
| `H.shadow_stats` | [5252](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5252) | [22977](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22977) |
| `tier_color` | [5259](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5259) | [22984](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22984) |
| `draw_world_circle` | [5267](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5267) | [22991](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L22991) |
| `draw_world_capsule` | [5283](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5283) | [23006](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23006) |
| `draw_world_cone` | [5318](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5318) | [23041](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23041) |
| `H.draw` | [5343](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/hazards.lua#L5343) | [23066](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L23066) |

## [fight/infest](../../dark_carnival/fight/infest.lua)

В файле встречаются обращения к `Heroes.GetAll`.

| Функция | Форк | Оригинал |
|---|---|---|
| `active_host` | [7](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/infest.lua#L7) | — |
| `I.dirty` | [19](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/infest.lua#L19) | — |
| `I.reset` | [23](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/infest.lua#L23) | — |
| `I.scan` | [29](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/infest.lua#L29) | — |
| `I.exits` | [65](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/infest.lua#L65) | — |

## [fight/preview](../../dark_carnival/fight/preview.lua)

Зависимости, названные явно — `assets.dc_dodger`, `assets.dc_hazard`, `assets.dc_menu`, `assets.dc_shared`.

В файле встречаются обращения к `Render.Text`.

| Функция | Форк | Оригинал |
|---|---|---|
| `in_carnival` | [36](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L36) | [26674](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26674) |
| `active_ok` | [45](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L45) | [26683](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26683) |
| `M.OnUpdate` | [51](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L51) | — |
| `notice_lines` | [65](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L65) | — |
| `draw_notice` | [86](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L86) | — |
| `M.OnDraw` | [123](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L123) | [26699](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26699) |
| `M.OnStartSound` | [131](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L131) | [26706](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26706) |
| `M.OnParticleCreate` | [137](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L137) | [26712](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26712) |
| `M.OnParticleUpdate` | [142](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L142) | [26717](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26717) |
| `M.OnParticleUpdateEntity` | [149](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L149) | [26724](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26724) |
| `M.OnParticleDestroy` | [154](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L154) | [26729](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26729) |
| `M.OnLinearProjectileCreate` | [159](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L159) | [26734](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26734) |
| `M.OnLinearProjectileDestroy` | [164](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L164) | [26739](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26739) |
| `M.OnProjectile` | [169](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L169) | [26744](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26744) |
| `M.OnProjectileLoc` | [174](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L174) | [26749](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26749) |
| `M.OnTargetProjectileDestroy` | [179](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L179) | [26754](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26754) |
| `M.OnModifierCreate` | [184](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L184) | [26759](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26759) |
| `M.OnModifierUpdate` | [189](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L189) | [26764](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26764) |
| `M.OnModifierDestroy` | [194](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L194) | [26769](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26769) |
| `M.OnUnitAnimation` | [199](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L199) | [26774](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26774) |
| `M.OnUnitAnimationEnd` | [204](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L204) | [26779](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26779) |
| `M.OnNpcDying` | [209](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L209) | [26784](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26784) |
| `M.OnEntityCreate` | [214](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L214) | [26789](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26789) |
| `M.OnEntityDestroy` | [219](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L219) | [26794](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26794) |
| `M.OnEntityHurt` | [224](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L224) | [26799](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L26799) |
| `M.OnPreReload` | [229](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L229) | — |
| `M.OnGameEnd` | [234](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/preview.lua#L234) | — |

## [fight/registry](../../dark_carnival/fight/registry.lua)

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastTarget`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.reset` | [31](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L31) | [11884](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11884) |
| `hb.valid_ab` | [68](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L68) | [11916](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11916) |
| `hb.find_ab` | [77](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L77) | [11925](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11925) |
| `hb.ready_ok` | [88](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L88) | [11940](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11940) |
| `hb.ab_beh` | [95](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L95) | [11948](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11948) |
| `hb.ab_range` | [99](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L99) | [11952](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11952) |
| `hb.has_mod` | [105](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L105) | [11958](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11958) |
| `hb.enemies_in` | [109](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L109) | [11962](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11962) |
| `hb.urgent_save` | [124](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L124) | — |
| `hb.best_ally` | [141](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L141) | [11976](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11976) |
| `hb.hero_forward` | [177](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L177) | [12010](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12010) |
| `hb.cast_nt` | [187](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L187) | [12027](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12027) |
| `hb.cast_tgt` | [196](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L196) | [12038](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12038) |
| `hb.cast_pos` | [205](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L205) | [12048](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12048) |
| `hb.cast_vec` | [212](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L212) | [12054](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12054) |
| `hb.cast_vec_tgt` | [223](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L223) | [12064](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12064) |
| `fight.ensure_autocasts` | [249](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L249) | [12090](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12090) |
| `fight.check_channel_stop` | [289](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L289) | [12132](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12132) |
| `fight.support_idle` | [340](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L340) | — |
| `fight.hero_brain_step` | [348](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/registry.lua#L348) | [12338](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12338) |

## [fight/rotation](../../dark_carnival/fight/rotation.lua)

Зависимости, названные явно — `assets.dc_hazard`, `assets.dc_shared`.

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `refresh_worth` | [25](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L25) | [10564](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10564) |
| `safe_moving_item` | [39](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L39) | — |
| `can_berserk` | [53](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L53) | — |
| `fight.meteor_wait` | [98](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L98) | — |
| `fight.observe_meteor` | [111](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L111) | — |
| `finish` | [115](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L115) | — |
| `fight.meteor_cast` | [149](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L149) | — |
| `receipt_id` | [226](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L226) | — |
| `charges` | [234](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L234) | — |
| `receipt` | [242](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L242) | — |
| `reserved` | [247](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L247) | — |
| `active_on` | [268](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L268) | — |
| `sprint` | [278](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L278) | — |
| `fight.abyss_tick` | [296](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L296) | — |
| `static_charge` | [310](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L310) | — |
| `consider` | [320](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L320) | — |
| `fight.use_item` | [404](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L404) | [10699](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10699) |
| `fight.items_in_order` | [545](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L545) | [10849](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10849) |
| `fight.combo_order` | [579](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L579) | [10883](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10883) |
| `fight.hero_spells` | [635](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L635) | [10939](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L10939) |
| `fight.busy` | [664](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/rotation.lua#L664) | [11032](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L11032) |

## [fight/spells](../../dark_carnival/fight/spells.lua)

Зависимости, названные явно — `assets.dc_dodger`, `assets.dc_shared`.

В файле встречаются обращения к `Ability.CastNoTarget`, `Ability.CastPosition`, `Ability.CastTarget`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `fight.context` | [35](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L35) | [6676](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6676) |
| `mark` | [54](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L54) | [6696](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6696) |
| `fight.shukuchi` | [66](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L66) | — |
| `single_ok_spell` | [88](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L88) | [6703](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6703) |
| `fight.spell_silenced` | [97](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L97) | — |
| `ready` | [101](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L101) | [6711](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6711) |
| `cast_route_ok` | [133](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L133) | [6823](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6823) |
| `cast_point` | [139](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L139) | [6836](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6836) |
| `cast_vector` | [161](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L161) | [6862](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6862) |
| `attack_damage` | [177](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L177) | [6880](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6880) |
| `clone_spell` | [186](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L186) | [6975](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6975) |
| `hp_in` | [196](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L196) | [6985](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6985) |
| `precious` | [205](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L205) | [6994](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6994) |
| `precious_ok` | [211](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L211) | [7000](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7000) |
| `worth` | [222](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L222) | [7012](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7012) |
| `leaves_ult_mana` | [255](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L255) | [7045](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7045) |
| `fighting_range` | [267](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L267) | [7057](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7057) |
| `spell_worth` | [272](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L272) | [7062](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7062) |
| `ally_stats` | [283](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L283) | [7073](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7073) |
| `fight.contact_targets` | [313](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L313) | [7103](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7103) |
| `fight.cast_spell` | [332](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L332) | [7178](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7178) |
| `enemies_around` | [648](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L648) | [7526](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7526) |
| `item_charges` | [779](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L779) | [7659](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7659) |
| `item_cd_len` | [785](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L785) | [7669](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7669) |
| `item_is_active` | [793](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L793) | [7677](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7677) |
| `fight.item_spec` | [804](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L804) | [7688](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7688) |
| `fight.item_buff_active` | [871](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L871) | — |
| `fight.need_bloodstone` | [906](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L906) | — |
| `gate` | [920](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L920) | [7732](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7732) |
| `cast_friendly_item` | [1008](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/spells.lua#L1008) | [7805](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L7805) |

## [fight/summons](../../dark_carnival/fight/summons.lua)

Зависимости, названные явно — `assets.dc_menu`.

В файле встречаются обращения к `Player.AttackTarget`.

| Функция | Форк | Оригинал |
|---|---|---|
| `hb.pick_summon_focus` | [29](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L29) | [12210](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12210) |
| `hb.is_my_summon` | [54](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L54) | [12232](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12232) |
| `fight.book_units` | [87](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L87) | — |
| `fight.spear_order` | [104](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L104) | — |
| `fight.spear_focus` | [112](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L112) | — |
| `spear_victim` | [118](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L118) | — |
| `fight.micro_summons` | [127](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L127) | [12264](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12264) |
| `fight.micro_summons_tick` | [192](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/fight/summons.lua#L192) | [12305](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L12305) |
