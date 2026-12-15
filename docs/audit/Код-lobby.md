# lobby · исходное соответствие

[Карта всего проекта](Карта.md) · [Решения](Сравнение.md)

Указаны номера строк 3.8.94 и 3.6.1. Прочерк означает отсутствие однозначного соответствия по имени. Область функций, вызываемых через другие таблицы и обёртки, проверяйте в разделе решений.


## [lobby/data](../../dark_carnival/lobby/data.lua)

В файле встречаются обращения к `GC.SendMessage`.

| Функция | Форк | Оригинал |
|---|---|---|
| `now` | [187](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/data.lua#L187) | — |
| `json_encode` | [189](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/data.lua#L189) | [46545](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46545) |
| `json_decode` | [200](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/data.lua#L200) | [46556](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46556) |
| `account_id` | [211](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/data.lua#L211) | [46567](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46567) |
| `send_gc` | [225](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/data.lua#L225) | [46578](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46578) |

## [lobby/event](../../dark_carnival/lobby/event.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `event.request` | [77](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/event.lua#L77) | — |
| `event.poll` | [101](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/event.lua#L101) | — |
| `event.belongs` | [110](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/event.lua#L110) | — |
| `event.accept_inventory` | [115](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/event.lua#L115) | — |
| `event.rank` | [132](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/event.lua#L132) | — |
| `event.waiting` | [152](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/event.lua#L152) | — |
| `ask_event_points` | [156](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/event.lua#L156) | [46590](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46590) |

## [lobby/menu](../../dark_carnival/lobby/menu.lua)

Зависимости, названные явно — `assets.dc_ach`, `assets.dc_menu`, `assets.dc_shared`, `assets.dc_stats`, `assets.dc_team`.

| Функция | Форк | Оригинал |
|---|---|---|
| `group` | [73](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/menu.lua#L73) | — |
| `sync_diff5_from_mode` | [119](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/menu.lua#L119) | [46347](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46347) |
| `sync_lobby_vis` | [159](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/menu.lua#L159) | [46383](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46383) |

## [lobby/selection](../../dark_carnival/lobby/selection.lua)

Зависимости, названные явно — `assets.dc_build_data`, `assets.dc_hero_plan`.

В файле встречаются обращения к `Engine.RunScript`, `Panorama.GetPanelByName`.

| Функция | Форк | Оригинал |
|---|---|---|
| `is_unlocked` | [13](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L13) | [46597](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46597) |
| `fit_for` | [43](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L43) | — |
| `visit` | [46](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L46) | — |
| `collection_order` | [72](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L72) | — |
| `diff5_active` | [103](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L103) | — |
| `ranked` | [108](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L108) | — |
| `remember_selection` | [113](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L113) | — |
| `pool_status` | [125](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L125) | — |
| `hero_order` | [135](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L135) | [46605](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46605) |
| `level_cost` | [163](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L163) | [46636](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46636) |
| `affordable_levels` | [167](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L167) | [46640](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46640) |
| `chosen_hero` | [176](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L176) | [46649](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46649) |
| `brain_upgrade_stats` | [189](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L189) | [46660](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46660) |
| `plan_for` | [206](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L206) | [46677](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46677) |
| `selected_hero_id` | [324](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L324) | [46917](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46917) |
| `teammate_picked_info` | [336](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L336) | [46955](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46955) |
| `diff5_fallback` | [356](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L356) | — |
| `next_unlock` | [360](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L360) | [46805](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46805) |
| `permitted` | [362](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L362) | — |
| `diff5_purchase` | [379](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L379) | — |
| `upgrade_step` | [393](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L393) | [46829](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46829) |
| `read_points` | [439](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L439) | [46868](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46868) |
| `decode` | [465](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L465) | — |
| `autoplay.OnGCMessage` | [472](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L472) | [46891](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46891) |
| `my_slot_index` | [503](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L503) | [46929](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46929) |
| `role_ranked_order` | [531](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L531) | [46977](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L46977) |
| `rotated_order` | [588](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L588) | [47034](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L47034) |
| `try_pick` | [606](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L606) | [47050](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L47050) |
| `send_ready` | [816](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L816) | [47217](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L47217) |
| `local_result` | [831](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L831) | — |
| `reset_post` | [853](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L853) | [47230](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L47230) |
| `in_mode` | [863](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L863) | — |
| `autoplay.OnFrame` | [870](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L870) | [47246](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L47246) |
| `autoplay.OnGameEnd` | [1031](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/lobby/selection.lua#L1031) | [47385](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L47385) |
