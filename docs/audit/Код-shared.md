# shared · исходное соответствие

[Карта всего проекта](Карта.md) · [Решения](Сравнение.md)

Указаны номера строк 3.8.94 и 3.6.1. Прочерк означает отсутствие однозначного соответствия по имени. Область функций, вызываемых через другие таблицы и обёртки, проверяйте в разделе решений.


## [shared/combo](../../dark_carnival/shared/combo.lua)

Зависимости, названные явно — `assets.dc_fight`, `assets.dc_menu`, `assets.dc_shared`.

В файле встречаются обращения к `Config.WriteInt`, `NPC.MoveTo`, `Player.AttackTarget`, `Player.PrepareUnitOrders`.

| Функция | Форк | Оригинал |
|---|---|---|
| `shared.combo_held` | [50](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L50) | — |
| `spell_allowed` | [74](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L74) | — |
| `refresh_abilities` | [79](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L79) | — |
| `in_mode` | [105](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L105) | — |
| `pick_focus` | [110](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L110) | — |
| `try_items` | [124](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L124) | — |
| `try_spells` | [133](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L133) | — |
| `keep_attacking` | [153](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L153) | [6896](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L6896) |
| `combo.OnUpdate` | [176](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L176) | — |
| `combo.OnGameEnd` | [226](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/combo.lua#L226) | — |

## [shared/helpers](../../dark_carnival/shared/helpers.lua)

Зависимости, названные явно — `assets.dc_menu`, `assets.dc_shared`.

В файле встречаются обращения к `Ability.CastTarget`, `Entities.GetAll`, `NPCs.GetAll`, `Player.PrepareUnitOrders`, `Render.PolyLine`, `Render.Text`.

| Функция | Форк | Оригинал |
|---|---|---|
| `group` | [43](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L43) | — |
| `toggle` | [59](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L59) | — |
| `mirror` | [68](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L68) | — |
| `sync` | [73](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L73) | — |
| `refresh_status` | [117](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L117) | — |
| `visibility` | [128](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L128) | — |
| `sync_settings` | [144](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L144) | — |
| `helper.OnFrame` | [151](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L151) | — |
| `draw_prizes` | [155](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L155) | — |
| `open_boxes` | [159](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L159) | — |
| `in_mode` | [175](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L175) | — |
| `position` | [179](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L179) | — |
| `ground_circle` | [189](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L189) | — |
| `label_at` | [209](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L209) | — |
| `state.reset` | [236](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L236) | — |
| `state.lock` | [251](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L251) | — |
| `is_box` | [256](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L256) | — |
| `still_closed` | [266](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L266) | — |
| `state.scan` | [284](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L284) | — |
| `read_label` | [310](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L310) | — |
| `nearest_box` | [329](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L329) | — |
| `find_owner` | [349](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L349) | — |
| `locate_prize` | [366](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L366) | — |
| `remember_prize` | [397](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L397) | — |
| `prize_rank` | [445](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L445) | — |
| `plan_picks` | [460](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L460) | — |
| `auto_open` | [491](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L491) | — |
| `update_boxes` | [540](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L540) | — |
| `draw_box` | [621](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L621) | — |
| `on_drop_created` | [647](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L647) | — |
| `alive` | [699](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L699) | — |
| `scan_markers` | [703](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L703) | — |
| `draw_markers` | [721](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L721) | — |
| `helper.OnUpdate` | [743](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L743) | — |
| `helper.OnParticleCreate` | [763](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L763) | — |
| `helper.OnParticleUpdate` | [770](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L770) | — |
| `helper.OnParticleUpdateEntity` | [807](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L807) | — |
| `helper.OnParticleDestroy` | [828](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L828) | — |
| `helper.OnEntityDestroy` | [840](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L840) | — |
| `helper.OnDraw` | [872](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L872) | — |
| `helper.OnGameEnd` | [887](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/helpers.lua#L887) | — |

## [shared/items](../../dark_carnival/shared/items.lua)

[Таблицы и инициализация](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/items.lua).


## [shared/net](../../dark_carnival/shared/net.lua)

Зависимости, названные явно — `protobuf`.

| Функция | Форк | Оригинал |
|---|---|---|
| `net.from_base64` | [22](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L22) | [828](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L828) |
| `net.to_base64` | [39](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L39) | [845](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L845) |
| `xor` | [54](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L54) | [860](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L860) |
| `build_table` | [64](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L64) | [870](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L870) |
| `net.crc32` | [81](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L81) | [887](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L887) |
| `net.encode` | [97](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L97) | [903](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L903) |
| `net.read_kv` | [116](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L116) | [922](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L922) |
| `cstring` | [119](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L119) | — |
| `net.send` | [152](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L152) | [958](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L958) |
| `net.parse` | [159](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L159) | [965](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L965) |
| `net.pick_option` | [170](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L170) | [976](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L976) |
| `net.parse_chat_event` | [176](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/net.lua#L176) | [982](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L982) |

## [shared/runtime](../../dark_carnival/shared/runtime.lua)

В файле встречаются обращения к `Abilities.GetAll`.

| Функция | Форк | Оригинал |
|---|---|---|
| `shared.souvenir_npc` | [4](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/runtime.lua#L4) | — |
| `shared.now` | [15](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/runtime.lua#L15) | — |
| `shared.level` | [30](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/runtime.lua#L30) | — |
| `shared.hero_spell` | [50](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/runtime.lua#L50) | — |
| `shared.hero_spell_dump` | [88](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/runtime.lua#L88) | — |
| `shared.dodging` | [105](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/runtime.lua#L105) | — |

## [shared/sniper](../../dark_carnival/shared/sniper.lua)

Зависимости, названные явно — `assets.dc_fight`, `assets.dc_menu`, `assets.dc_shared`.

| Функция | Форк | Оригинал |
|---|---|---|
| `sniper.OnUpdate` | [40](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/shared/sniper.lua#L40) | — |
