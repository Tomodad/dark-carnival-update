# Dark Carnival 4.1.0 · План закупки

## Где искать настройки

Откройте **Лавка → План сборки**. Для выбора режима нужны «Адаптивная сборка» и «Мета Battlepass.ru». В новом профиле оба переключателя включены. В существующем профиле сохраняется выбор игрока.

| Режим | Как меняется покупка |
| --- | --- |
| Адаптивная мета | Основной режим. Заменяет часть целей с учётом выпавших усилений, затрат на компоненты, темпа боя и угроз. |
| Строгая мета | Ограничивает обычную экипировку целями, деталями и стартовыми вещами. При нехватке совместимых целей рассматривает другие сборки того же героя. Учитывает ручные закрепления, обязательные вещи, отдельные правила для жизней, расходников, шарда и достижений. |
| Выживаемость | Поднимает приоритет персональной защиты и спасения ещё до получения большого урона. |
| Максимальный урон | Дополнительно сравнивает ожидаемый прирост урона по группе или боссу. |
| Фарм достижений | Увеличивает вес подходящих покупок для коллекции на 35%. Включите «Лавка → Автозакупка → Покупки для достижений», а для сувениров также «Лобби → Достижения → Собирать сувениры». |
| Пользовательская | После выбора героя задайте до шести предметов в нужном порядке. «Авто» оставляет выбор планировщику. Список хранится отдельно для каждого героя. |

Запрет «Не покупать» сильнее списка «Обязательные». Скрипт проверяет совместимость и наличие компонентов. Шесть целей описывают итоговый инвентарь. До завершения сборки бот может купить отдельную деталь или временную вещь. Если осталось меньше шести совместимых целей, свободные места могут остаться пустыми.

## Как читать решение

1. **Цели сборки** показывают выбранную способность Battlepass, сувениры, примочки, предметы и планируемые затраты. Наведите мышку на строки для подробностей.
2. **Решения в лавке** показывают покупку или накопление, дефицит золота и разбор обычных карточек.
3. **Расчёты и статистика** содержат прогноз урона, лечения и запаса здоровья. История похожих матчей доступна при включённой личной статистике.

Планировщик использует [базу сборок](https://github.com/int3re/dark-carnival-update/blob/meta-data/routes-full.txt) и встроенные данные. Выбор зависит от основной ветки героя, размера выборки, результата ветки, сувениров, примочек и уровней умений. Уже купленные детали дают небольшой бонус прежнему направлению.

Урса с усилениями Fury Swipes получает другие приоритеты, чем Урса через Enrage. Одна Perseverance может уменьшить цену нескольких карточек на экране. В суммарном бюджете планировщик учитывает эту деталь только один раз. В прогноз входит ожидаемый доход до 13-го раунда. В последней лавке резерв под будущие покупки равен нулю.

Значения с «~» приблизительные. Время в радиусе атаки, расход маны, перезарядки, ожидаемые криты и прочитанные параметры способностей помогают сравнивать предметы. Движение врагов, действия союзников и случайность выпадения карточек меняют итог боя.

## Персональные варианты замены

Таблица показывает приоритетные варианты для отдельных ситуаций в дополнение к выбранной сборке. Каждая строка задаёт кандидатов. Покупка зависит от режима и текущего инвентаря.

| Герой | Защита | Упор на атаки | Упор на способности | Спасение перед боссом |
| --- | --- | --- | --- | --- |
| Arc Warden | Hurricane Pike | Mjollnir | Octarine Core | Hurricane Pike |
| Axe | Heart of Tarrasque | Assault Cuirass | Octarine Core | Wind Waker |
| Bex | Shiva’s Guard | Ristul’s Devotion | Spell Prism | Wind Waker |
| Crystal Maiden | Black King Bar | Aghanim’s Scepter | Spell Prism | Force Staff |
| Dark Seer | Shiva’s Guard | Assault Cuirass | Octarine Core | Wind Waker |
| Dawnbreaker | Satanic | Echo Sabre | Aghanim’s Scepter | Black King Bar |
| Dazzle | Guardian Greaves | Aghanim’s Scepter | Octarine Core | Wind Waker |
| Gyrocopter | Satanic | Daedalus | Aghanim’s Scepter | Hurricane Pike |
| Hoodwink | Hurricane Pike | Mjollnir | Aghanim’s Scepter | Hurricane Pike |
| Invoker | Shiva’s Guard | Bloodthorn | Octarine Core | Wind Waker |
| Keeper Of The Light | Guardian Greaves | Aghanim’s Scepter | Spell Prism | Wind Waker |
| Kez | Satanic | Daedalus | Aghanim’s Scepter | Black King Bar |
| Kunkka | Heart of Tarrasque | Echo Sabre | Octarine Core | Wind Waker |
| Largo | Guardian Greaves | Ristul’s Devotion | Aghanim’s Scepter | Wind Waker |
| Legion Commander | Satanic | Assault Cuirass | Aghanim’s Scepter | Black King Bar |
| Lina | Satanic | Daedalus | Aghanim’s Scepter | Hurricane Pike |
| Marci | Satanic | Daedalus | Aghanim’s Scepter | Black King Bar |
| Mars | Shiva’s Guard | Assault Cuirass | Aghanim’s Scepter | Wind Waker |
| Mirana | Hurricane Pike | Mjollnir | Aghanim’s Scepter | Hurricane Pike |
| Muerta | Hurricane Pike | Daedalus | Aghanim’s Scepter | Hurricane Pike |
| Oracle | Shiva’s Guard | Aghanim’s Scepter | Octarine Core | Wind Waker |
| Timbersaw | Bloodstone | Shiva’s Guard | Octarine Core | Wind Waker |
| Snapfire | Satanic | Daedalus | Aghanim’s Scepter | Hurricane Pike |
| Sniper | Satanic | Daedalus | Mjollnir | Hurricane Pike |
| Spirit Breaker | Shiva’s Guard | Assault Cuirass | Octarine Core | Wind Waker |
| Techies | Black King Bar | Aghanim’s Scepter | Octarine Core | Wind Waker |
| Troll Warlord | Satanic | Daedalus | Aghanim’s Scepter | Black King Bar |
| Ursa | Black King Bar | Daedalus | Aghanim’s Scepter | Eul’s Scepter |
| Venomancer | Guardian Greaves | Ristul’s Devotion | Octarine Core | Wind Waker |
| Void Spirit | Shiva’s Guard | Daedalus | Octarine Core | Wind Waker |
| Windranger | Satanic | Daedalus | Aghanim’s Scepter | Hurricane Pike |

## Отдельная вкладка «Абузы»

**Предметы** объединяют переключение Power Treads (включено по умолчанию) и Саблю Кунки с зарядом (выключено). **Поиск в лавке** позволяет запретить платные обновления. Для поиска включите «Обновлять ассортимент» в автозакупке. Между этими разделами есть прямые переходы. Настройки перенесены из старых профилей с сохранением значений.

## Проверки

Автономные сценарии Lua проверяют 117 направлений для 31 героя во всех шести режимах, общий компонент, приоритеты и запреты, порядок целей, перенос настроек и навигацию в русской и английской версиях. Проверка не измеряет процент побед и не подтверждает поведение в живом матче.
