return function(scope)
local use, modern, routines = scope.use, scope.modern, scope.routines

-- Act 2 self-play: plays the run on its own. Fights with the shared fight module (dc_fight), levels
-- spells, works the airlock list (event NPCs, door prize, shop, chest, plates) and heads backstage
-- when told to. NPC choices come from the Build Helper (dc_build publishes its pick).
local selfplay = {}

local fight = use("assets.dc_fight")
local net = use("assets.dc_net")
local HERO_PLAN = use("assets.dc_hero_plan")
local STATS = use("assets.dc_stats")
local PAGES = use("assets.dc_menu")
local shared = use("assets.dc_shared")

--#region Text
local TEXT = {
	en = {
		group = "1. Start & Controls", tasks = "2. Bot Actions",
		leave_grp = "3. Auto-Disconnect & Leavers", compat_grp = "4. Compatibility & Debug",
		quick_hint = "Tip: also enable Dodger & Auto-Search in Umbrella's main tab",
		compat_hint = "Backstage dodging is auto-disabled between waves",
		enable = "Enable Self-Play", enable_tip = "Main switch: plays the entire Dark Carnival run for you.\nUse Pause Key to pause/resume anytime;\nholding the Combo key pauses while held.",
		key = "Pause / Resume Key", key_tip = "Press during a match to temporarily pause or resume the bot.",
		lock_camera = "Lock Camera on Hero", lock_camera_tip = "Keeps your client camera centered on your hero while Self-Play runs.\nHold middle mouse (scroll wheel) to briefly pan around freely.",
		auto_dc_end = "Fast Disconnect After Match", auto_dc_end_tip = "Runs 'disconnect' right after victory/defeat so you don't wait 2 minutes\nfor the server to kick you out (lets Umbrella Auto-Search requeue immediately).",
		auto_dc_delay = "Post-Match Delay", auto_dc_delay_tip = "Seconds to wait on the post-game screen before disconnecting.",
		fight = "Auto-Fight (Spells)", fight_tip = "Clears waves with your abilities, aiming AoE at the biggest packs.",
		level = "Auto-Level Spells", level_tip = "Automatically spends skill points: ultimate first, then top meta spells.",
		objectives = "Objectives & Shopping", objectives_tip = "Talks to NPCs, takes door prizes, opens chests, shops automatically,\nsteps on FREE wave-start buttons and runs backstage.",
		optional = "Optional Objectives (3★)", optional_tip = "During Survive: breaks cages, channels outposts, holds buttons\nand capture circles, carries crystals and escorts the VIP.",
		sideshows = "Minigames (Sideshows)", sideshows_tip = "Plays all bonus rounds: Unicycle, Globetrotting (wind + bombs),\nTightrope, Cannonball, Big Top Brawl, Mystery Shuffle.\nPresses free start buttons and cooperates with Umbrella Minigames Helpers.",
		exit_mode = "Room Style (Exit)",
		exit_mode_tip = "Smart (recommended): fights across easy rooms for 3★, moves to exit\nnear the end or when low HP/crowded.\nAggressive: farms until the last seconds.\nSafe: moves near the exit earlier (good for high difficulty).",
		exit_modes = {"Smart (recommended)", "Aggressive (farm 3★)", "Safe (hold exit)"},
		spotlight = "Boss Spotlight Helper", spotlight_tip = "Runs into Puppet King's moving safe circle (and dodges hook)\nwhen the circle is far away and Umbrella Dodger misses it.",
		items = "Auto-Use Items", items_tip = "Uses combat and heal items. BKB and Manta stay reserved for Umbrella Dodger.",
		party_roles = "Party Roles (all four are bots)",
		party_roles_tip = "Splits optional objectives across the team: one hero per button, two capture and the rest\nguard on rings, two lead the VIP. Every bot works it out the same way, so switch it on only\nwhen the whole party runs this script: a human given a role won't know about it.",
		pt_abuse = "Power Treads Abuse",
		pt_abuse_tip = "Switches Power Treads to Intelligence while a spell winds up, so its mana comes out of\na bigger pool, and back to the hero's main attribute after it.",
		status = "Show Status Bar", status_tip = "Displays what the bot is currently doing at the top of the screen.",
		dodge_yield = "Dodger Pause",
		dodge_yield_tip = "How long (ms) the bot pauses after Umbrella Dodger moves your hero.\nAuto-disabled backstage between waves so shopping never stalls.",
		yield_manual = "Yield to Mouse Clicks",
		yield_manual_tip = "Briefly hands control back whenever you click with your mouse.",
		safe_leave = "Leave When Safe to Leave",
		safe_leave_tip = "Listens for Dota's official 'Safe to Leave' chat event (21/40/48/82),\ndisconnects (5s countdown), and presses SafeLeaveButton on DOTAPlay.\nNEVER clicks Abandon — if Safe Leave doesn't appear within 20s,\nautomatically reconnects to protect you from penalty/LP.",
		auto_reconnect = "Auto Reconnect on Disconnect",
		auto_reconnect_tip = "If disconnected from a Dark Carnival match (or Safe Leave isn't offered\nwithin 20s), clicks ReconnectButton with exponential backoff (5-60s).",
		session_lbl = "Session: ",
		sess = {
			idle = "Idle", in_match = "In match", in_safe = "In match (safe to leave)",
			leaving = "Leaving safely", waiting_play = "Waiting for play menu",
			waiting_safe = "Waiting for safe leave (%ds)", reconnecting = "Reconnecting",
			reconnect_try = "Reconnecting (attempt %d)", dc_off = "Disconnected (auto-reconnect off)",
		},
		auto_leave = "Leave When Allies Quit",
		auto_leave_tip = "Prevents standing AFK all night when teammates abandon.\nTriggers after Abandon (15s countdown) or long Disconnect.\nPress Pause Key during countdown to cancel.",
		auto_leave_modes = {"Off", "Only when alone (all 3 left)", "When 2+ allies left", "When any ally left (1+)"},
		leave_dc_wait = "Disconnect Wait",
		leave_dc_wait_tip = "How long to wait for a disconnected (not yet abandoned) ally\nbefore counting them as a leaver (seconds).",
		leave_abandon = "Auto-Click Safe Leave in Menu",
		leave_abandon_tip = "After disconnecting, clicks SafeLeaveButton in DOTAPlay\n(when CanSafeLeaveGame is set and CanAbandonGame is NOT set)\nso Umbrella Auto-Search can immediately queue the next match.",
		umb_off_warn = " [enable Umbrella Dodger!]",
		debug = "Debug Log", debug_tip = "Writes detailed bot decisions to Umbrella's console/debug log.",
		state = {
			off = "off", idle = "waiting", fight = "fighting", approach = "closing in", hunt = "looking for enemies", talk = "talking to %s",
			shop = "shopping", plate = "on a plate", plate_go = "moving to a plate", backstage = "heading backstage", explore = "exploring backstage",
			leaving = "auto-leave in %ds (allies left)",
			chest = "opening the chest", dead = "dead", pickup = "picking up", paused = "paused (combo key)", optional = "optional: %s", sideshow = "sideshow: %s", retreat = "falling back to heal", hold = "holding ground", reposition = "repositioning", spotlight = "moving to spotlight", spotlight_in = "in spotlight", dodge = "dodging", dodge_ext = "dodging (Umbrella)", dodge_manual = "manual control", to_exit = "heading to the exit", pull = "pulling a pack", cornered = "cornered, fighting back", kite = "spacing out", breakout = "breaking out of the pack", evade = "outrunning the crowd", dodge_zone = "stepping out of an attack",
		},
	},
	ru = {
		group = "1. Запуск и управление", tasks = "2. Что делает бот",
		leave_grp = "3. Авто-выход (конец игры и лив)", compat_grp = "4. Совместимость и отладка",
		quick_hint = "Совет: включите Dodger и Auto-Search в меню Umbrella",
		compat_hint = "За кулисами между волнами уступка доджеру отключена",
		enable = "Включить автоигру", enable_tip = "Главный тумблер: полностью проходит забег Dark Carnival.\nКнопка паузы ниже ставит на паузу и запускает обратно;\nзажатая клавиша комбо ставит на паузу пока держите.",
		key = "Кнопка паузы", key_tip = "Нажмите в игре, чтобы быстро поставить бота на паузу или продолжить.",
		lock_camera = "Закрепить камеру на герое", lock_camera_tip = "Держит камеру на клиенте по центру вашего героя во время автоигры.\nЗажмите колёсико мыши, чтобы временно осмотреть карту вручную.",
		auto_dc_end = "Быстрый выход после матча", auto_dc_end_tip = "Сразу делает disconnect при победе/поражении, чтобы не ждать 2 минуты\nпока игра сама выкинет (автопоиск Umbrella сразу начнёт новую катку).",
		auto_dc_delay = "Задержка выхода", auto_dc_delay_tip = "Сколько секунд подождать на экране итогов перед disconnect.",
		fight = "Авто-бой (скиллы)", fight_tip = "Зачищает волны способностями, AoE кидает в самые плотные пачки.",
		level = "Авто-прокачка скиллов", level_tip = "Сам тратит очки навыков: сначала ульта, затем лучшие скиллы по сборке.",
		objectives = "Задания и лавка", objectives_tip = "Говорит с NPC, забирает приз, открывает сундук, закупается в лавке,\nвстаёт на СВОБОДНУЮ кнопку старта и переходит за кулисы.",
		optional = "Доп. задания (3★)", optional_tip = "На выживании: ломает клетку, захватывает аванпосты и точки,\nдержит кнопки, носит кристаллы и сопровождает VIP.",
		sideshows = "Мини-игры (сайдшоу)", sideshows_tip = "Играет все бонусные раунды: Моноцикл, Шары с ветром, Канаты,\nПушечное ядро, Драку под куполом, Шкатулки.\nСам жмёт стартовые кнопки и дружит с Minigames Helpers Umbrella.",
		exit_mode = "Стиль комнат (выход)",
		exit_mode_tip = "Умно (рекомендуется): чистит лёгкие комнаты на 3★ и идёт к выходу\nпод конец таймера или при низком HP / большой толпе.\nАгрессивно: фармит до последних секунд.\nБезопасно: отходит к выходу заранее (для высоких сложностей).",
		exit_modes = {"Умно (рекомендуется)", "Агрессивно (фарм 3★)", "Безопасно (ждать выход)"},
		spotlight = "Прожектор босса", spotlight_tip = "Сам ведёт героя в безопасный круг Короля кукол (и от хука),\nкогда круг далеко и доджер Umbrella его не видит.",
		items = "Авто-предметы", items_tip = "Нажимает боевые и хил-предметы. BKB и Manta остаются доджеру Umbrella.",
		party_roles = "Роли в пати (все четверо — боты)",
		party_roles_tip = "Делит дополнительные задания между командой: по одному герою на кнопку, двое захватывают,\nостальные охраняют круг, двое ведут VIP. Каждый бот считает роли одинаково, поэтому включать\nтолько когда вся пати играет этим скриптом: живой игрок о своей роли не узнает.",
		pt_abuse = "Абуз Power Treads",
		pt_abuse_tip = "Пока заклинание замахивается, переключает Power Treads в интеллект: мана уходит\nиз большего запаса. После каста — обратно в основной атрибут героя.",
		status = "Статус сверху экрана", status_tip = "Показывает компактную плашку вверху экрана, что сейчас делает бот.",
		dodge_yield = "Пауза под доджер",
		dodge_yield_tip = "На сколько мс бот уступает после приказа Umbrella Dodger.\nЗа кулисами между волнами автоматически отключается, чтобы не виснуть.",
		yield_manual = "Уступать кликам мыши",
		yield_manual_tip = "На секунду отдаёт управление вам, когда вы сами кликаете мышкой.",
		safe_leave = "Выходить при Safe to Leave",
		safe_leave_tip = "Ловит официальное событие «игру можно безопасно покинуть» (21/40/48/82),\nделает disconnect (отсчёт 5с) и жмёт SafeLeaveButton в меню DOTAPlay.\nНИКОГДА не жмёт Abandon: если Safe Leave не появился за 20с —\nсам переподключается обратно, чтобы не получить штраф/ЛП.",
		auto_reconnect = "Авто-реконнект при вылете",
		auto_reconnect_tip = "Если вылетел из матча Dark Carnival (или Safe Leave не появился за 20с),\nсам жмёт ReconnectButton с паузами 5→10→20→40→60с.",
		session_lbl = "Сессия: ",
		sess = {
			idle = "Ожидание", in_match = "В матче", in_safe = "В матче (Safe to Leave)",
			leaving = "Безопасный выход...", waiting_play = "Ждём меню DOTAPlay",
			waiting_safe = "Ждём Safe Leave (%dс)", reconnecting = "Переподключение...",
			reconnect_try = "Реконнект (попытка %d)", dc_off = "Отключён (авто-реконнект выкл)",
		},
		auto_leave = "Выходить при ливе",
		auto_leave_tip = "Чтобы бот не стоял AFK всю ночь, если команда вышла из игры.\nПри Abandon — отсчёт 15с; при обычном Disconnect — ждёт таймер ниже.\nНажмите кнопку паузы во время отсчёта, чтобы отменить выход.",
		auto_leave_modes = {"Выкл", "Когда остался один (все 3)", "Если ливнули 2+ союзника", "Если ливнул любой (1+)"},
		leave_dc_wait = "Ждать дисконнект",
		leave_dc_wait_tip = "Сколько секунд ждать отключившегося игрока (без Abandon),\nпрежде чем считать его ливером.",
		leave_abandon = "Жать Safe Leave в меню",
		leave_abandon_tip = "После disconnect сам жмёт SafeLeaveButton в DOTAPlay\n(только при CanSafeLeaveGame без CanAbandonGame),\nчтобы автопоиск Umbrella сразу нашёл новую катку.",
		umb_off_warn = " [вкл. Umbrella Dodger!]",
		debug = "Подробный лог (отладка)", debug_tip = "Пишет подробные решения бота в консоль/лог Umbrella.",
		state = {
			off = "выкл", idle = "ждёт союзников", fight = "бой", approach = "сближается", hunt = "ищет врагов", talk = "говорит: %s",
			shop = "в лавке", plate = "на плите (готов)", plate_go = "идёт на плиту", backstage = "идёт за кулисы", explore = "идёт по коридору",
			leaving = "авто-выход через %dс (союзники вышли)",
			chest = "открывает сундук", dead = "мёртв", pickup = "подбирает", paused = "пауза (клавиша комбо)", optional = "доп.: %s", sideshow = "сайдшоу: %s", retreat = "отходит подлечиться", hold = "держит позицию", reposition = "занимает позицию", spotlight = "идёт в прожектор", spotlight_in = "в прожекторе", dodge = "уклоняется", dodge_ext = "уклоняется (Umbrella)", dodge_manual = "ручное управление", to_exit = "идёт к выходу", pull = "выманивает пачку", cornered = "зажат, отбивается", kite = "держит дистанцию", breakout = "вырывается из окружения", evade = "убегает от толпы", dodge_zone = "выходит из-под удара",
		},
	},
}

local language_code = PAGES.language
local S = TEXT[language_code] or TEXT.en
--#endregion

--#region Menu
local main = PAGES.group(PAGES.autoplay, "Self-Play")
if not modern then main:ForceLocalization(S.group) end
local tasks = PAGES.group(PAGES.autoplay, "What It Does")
if not modern then tasks:ForceLocalization(S.tasks) end

local ui = routines.play or {}
local function switch(group, id, default, icon, title, tip)
	local w = group:Find(id) or group:Switch(id, default, icon)
	w:ForceLocalization(title)
	w:ToolTip(tip)
	return w
end
if modern then
	local ru = language_code == "ru"
	local compat_g = PAGES.group(PAGES.autoplay, "Compatibility")
	S.exit_modes[4] = ru and "По ситуации (3.6)" or "Adaptive (3.6)"
	ui.exit_mode = main:Find("Exit Positioning") or main:Combo("Exit Positioning", S.exit_modes, 3)
	ui.exit_mode:Icon("\u{f52b}")
	ui.exit_mode:ForceLocalization(S.exit_mode)
	ui.exit_mode:ToolTip(S.exit_mode_tip)
	ui.pt_abuse = switch(tasks, "Power Treads Abuse", true, "\u{f362}", S.pt_abuse, S.pt_abuse_tip)
	ui.dodge_yield = compat_g:Find("Dodge Yield") or compat_g:Slider("Dodge Yield", 200, 1500, 550, "%dms")
	ui.dodge_yield:Icon("\u{f252}")
	ui.dodge_yield:ForceLocalization(S.dodge_yield)
	ui.dodge_yield:ToolTip(S.dodge_yield_tip)
	ui.native_dodge = switch(compat_g, "Native Dodger", true, "\u{f3ed}",
		ru and "Встроенное уклонение v4" or "Native Dodger v4",
		ru and "Отключите для управления уклонением через Umbrella. Задержка задаёт время ожидания после внешнего приказа."
			or "Turn off to let Umbrella dodge. Dodge Yield controls how long to wait after an external order.")
	ui.independent = switch(tasks, "Independent Minigames", true, "\u{f630}",
		ru and "Самостоятельные мини-игры" or "Independent Minigames",
		ru and "Проходить мини-игры по правилам 2.1, когда внешние помощники выключены."
			or "Use the 2.1 minigame controls when external helpers are off.")
	ui.routes = switch(tasks, "Airlock Routes 2.1", false, "\u{f277}",
		ru and "Маршруты за кулисами 2.1" or "Airlock Routes 2.1",
		ru and "Обход NPC, лавки, сундуков и плит по маршрутам 2.1."
			or "Use the 2.1 paths for NPCs, shop, chests and pressure plates.")
	ui.wave = switch(tasks, "Wave Tactics 2.1", false, "\u{f71d}",
		ru and "Тактика волн 2.1" or "Wave Tactics 2.1",
		ru and "Бой, способности и цели на обычных этапах по правилам 2.1."
			or "Use 2.1 combat, spell and objective logic on regular stages.")
	ui.boss = switch(tasks, "Boss Tactics 2.1", false, "\u{f6d5}",
		ru and "Тактика боссов 2.1" or "Boss Tactics 2.1",
		ru and "Бой с боссами и прожектор по правилам 2.1." or "Use 2.1 boss combat and spotlight logic.")
else
	pcall(main.Label, main, S.quick_hint, "\u{f05a}")
	ui.enable = switch(main, "Enable", false, "\u{f544}", S.enable, S.enable_tip)
	routines.play_switch = ui.enable
	ui.key = main:Find("Pause Key") or main:Bind("Pause Key", Enum.ButtonCode.KEY_F7, "\u{f04c}")
	ui.key:ForceLocalization(S.key)
	ui.key:ToolTip(S.key_tip)
	ui.status = switch(main, "Show Status", true, "\u{f108}", S.status, S.status_tip)
	ui.lock_camera = switch(main, "Lock Camera on Hero", true, "\u{f030}", S.lock_camera, S.lock_camera_tip)
	ui.exit_mode = main:Find("Exit Positioning") or main:Combo("Exit Positioning", S.exit_modes, 0)
	ui.exit_mode:Icon("\u{f52b}")
	ui.exit_mode:ForceLocalization(S.exit_mode)
	ui.exit_mode:ToolTip(S.exit_mode_tip)

	ui.fight = switch(tasks, "Fight", true, "\u{f71d}", S.fight, S.fight_tip)
	ui.items = switch(tasks, "Use Items", true, "\u{f290}", S.items, S.items_tip)
	ui.pt_abuse = switch(tasks, "Power Treads Abuse", true, "\u{f362}", S.pt_abuse, S.pt_abuse_tip)
	ui.party_roles = switch(tasks, "Party Roles", false, "\u{f0c0}", S.party_roles, S.party_roles_tip)
	ui.level = switch(tasks, "Level Spells", true, "\u{f062}", S.level, S.level_tip)
	ui.objectives = switch(tasks, "Objectives", true, "\u{f0ae}", S.objectives, S.objectives_tip)
	ui.optional = switch(tasks, "Optional Objectives", true, "\u{f005}", S.optional, S.optional_tip)
	ui.sideshows = switch(tasks, "Sideshows", true, "\u{f630}", S.sideshows, S.sideshows_tip)
	ui.spotlight = switch(tasks, "Boss Spotlight", true, "\u{f185}", S.spotlight, S.spotlight_tip)

	local leave_g = PAGES.group(PAGES.autoplay, "Auto-Leave")
	leave_g:ForceLocalization(S.leave_grp)
	ui.auto_dc_end = switch(leave_g, "Auto Disconnect End", true, "\u{f011}", S.auto_dc_end, S.auto_dc_end_tip)
	ui.auto_dc_delay = leave_g:Find("End Disconnect Delay") or leave_g:Slider("End Disconnect Delay", 1, 20, 3, "%ds")
	ui.auto_dc_delay:Icon("\u{f252}")
	ui.auto_dc_delay:ForceLocalization(S.auto_dc_delay)
	ui.auto_dc_delay:ToolTip(S.auto_dc_delay_tip)
	ui.safe_leave = switch(leave_g, "Safe Leave", true, "\u{f2f5}", S.safe_leave, S.safe_leave_tip)
	ui.auto_reconnect = switch(leave_g, "Auto Reconnect", true, "\u{f021}", S.auto_reconnect, S.auto_reconnect_tip)
	ui.auto_leave = leave_g:Find("Auto Leave") or leave_g:Combo("Auto Leave", S.auto_leave_modes, 1)
	ui.auto_leave:Icon("\u{f2f5}")
	ui.auto_leave:ForceLocalization(S.auto_leave)
	ui.auto_leave:ToolTip(S.auto_leave_tip)
	ui.leave_dc_wait = leave_g:Find("Disconnect Wait") or leave_g:Slider("Disconnect Wait", 60, 600, 240, "%ds")
	ui.leave_dc_wait:Icon("\u{f017}")
	ui.leave_dc_wait:ForceLocalization(S.leave_dc_wait)
	ui.leave_dc_wait:ToolTip(S.leave_dc_wait_tip)
	ui.leave_abandon = switch(leave_g, "Leave Lobby", true, "\u{f08b}", S.leave_abandon, S.leave_abandon_tip)
	ui.leave_status = leave_g:Find("Session Status") or leave_g:Label(S.session_lbl .. S.sess.idle)
	pcall(function() ui.leave_status:ForceLocalization(S.session_lbl .. S.sess.idle) end)

	local compat_g = PAGES.group(PAGES.autoplay, "Compatibility")
	compat_g:ForceLocalization(S.compat_grp)
	pcall(compat_g.Label, compat_g, S.compat_hint, "\u{f3ed}")
	ui.yield_manual = switch(compat_g, "Yield to Manual Clicks", true, "\u{f245}", S.yield_manual, S.yield_manual_tip)
	ui.dodge_yield = compat_g:Find("Dodge Yield") or compat_g:Slider("Dodge Yield", 200, 1500, 550, "%dms")
	ui.dodge_yield:Icon("\u{f252}")
	ui.dodge_yield:ForceLocalization(S.dodge_yield)
	ui.dodge_yield:ToolTip(S.dodge_yield_tip)
	ui.debug = switch(compat_g, "Debug Log", false, "\u{f188}", S.debug, S.debug_tip)
end

local font = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, 600)
--#endregion

scope.shared = shared
scope.ui = ui
scope.fight = fight
scope.S = S
scope.selfplay = selfplay
scope.net = net
scope.STATS = STATS
scope.HERO_PLAN = HERO_PLAN
scope.PAGES = PAGES
scope.language_code = language_code
scope.font = font
end
