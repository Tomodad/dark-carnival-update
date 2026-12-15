# core · исходное соответствие

[Карта всего проекта](Карта.md) · [Решения](Сравнение.md)

Указаны номера строк 3.8.94 и 3.6.1. Прочерк означает отсутствие однозначного соответствия по имени. Область функций, вызываемых через другие таблицы и обёртки, проверяйте в разделе решений.


## [core/catalog](../../dark_carnival/core/catalog.lua)

[Таблицы и инициализация](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/catalog.lua).


## [core/config](../../dark_carnival/core/config.lua)

В файле встречаются обращения к `Config.WriteInt`, `Config.WriteString`.

| Функция | Форк | Оригинал |
|---|---|---|
| `read` | [8](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/config.lua#L8) | — |
| `write` | [13](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/config.lua#L13) | — |

## [core/dispatch](../../dark_carnival/core/dispatch.lua)

[Таблицы и инициализация](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/dispatch.lua).


## [core/release](../../dark_carnival/core/release.lua)

Зависимости, названные явно — `main`.

| Функция | Форк | Оригинал |
|---|---|---|
| `release.unpack` | [6](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/release.lua#L6) | — |
| `release.install` | [37](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/release.lua#L37) | — |

## [core/settings](../../dark_carnival/core/settings.lua)

| Функция | Форк | Оригинал |
|---|---|---|
| `extension` | [5](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L5) | — |
| `callbacks` | [13](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L13) | — |
| `animation` | [14](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L14) | — |
| `sleeps` | [15](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L15) | — |
| `json` | [16](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L16) | — |
| `integration` | [18](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L18) | — |
| `optional.panelEnabled` | [31](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L31) | — |
| `learned` | [36](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L36) | — |
| `vnum` | [49](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L49) | [16536](https://github.com/vovchikscripts/dark-carnival-update/blob/df8bbc44adedc6f141a7ee9ed3f3f9c8d61b8ec7/dark_carnival/dark_carnival.lua#L16536) |
| `release_name` | [55](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L55) | — |
| `stats_enabled` | [60](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L60) | — |
| `find_widget` | [66](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/settings.lua#L66) | — |

## [core/version](../../dark_carnival/core/version.lua)

Зависимости, названные явно — `assets.dc_menu`.

В файле встречаются обращения к `Config.WriteString`.

[Таблицы и инициализация](https://github.com/int3re/dark-carnival-update/blob/82beee777ee1c5619d5036318ce15fb79018e815/dark_carnival/core/version.lua).
