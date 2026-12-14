return function(scope)
local use, routines, modern = scope.use, scope.routines, scope.modern

local build = {}

local protobuf = use("protobuf")
local PAGES = use("assets.dc_menu")
local STATS = use("assets.dc_stats")

--#region Text
local TEXT = {
	en = {
		group = "Build Helper", enable = "Enable",
		enable_tip = "Win (W) and pick (P) rates from real Act 2 replays on the\npick screen, in the shop and in NPC dialogs, plus the build\nguide and the next skill point.",
		profile = "Profile Shop Performance", profile_tip = "When enabled, logs average and peak time for shop parsing and overlay drawing every five seconds.",
		survivability = "Favor Survivability (HP / Lifesteal)",
		survivability_tip = "Prioritizes HP, armor, magic resistance, lifesteal and defensive\ncore items (Satanic, Skadi, BKB, Crimson, Pipe, Greaves, etc.)\nwhen auto-buying in Self-Play.",
		max_lives = "Max Lives First",
		max_lives_tip = "Always buys extra lives in the shop first until you are at\nmax lives, before spending gold on items or scrolls.",
		auto_reroll = "Auto-Reroll Shop",
		auto_reroll_tip = "Rerolls the shop during Self-Play when nothing worthwhile is\noffered and you have free rerolls or spare gold.",
		guide_panel = "Build Guide Panel",
		sell_weak = "Sell a Weak Item for a Strong One",
		sell_weak_tip = "At 6/6 with plenty of gold and nothing else to buy: sells one weak item (a leftover\ncomponent, junk, a part of the wrong boots) to make room for an affordable strong card\n(3800 gold and more) that is on offer. At most twice a shop visit.",
		guide_panel_tip = "Draws the build guide (replay stats, core items, popular augments)\nto the right of the shop. Turn it off if it covers the game's own guide.",
		auto_pin = "Auto-Pin Build Items",
		auto_pin_tip = "Pins needed/partially crafted core items and top augments\nso rerolls and stage transitions keep them in the shop.",
		pinned_badge = "PINNED",
		save_for = "Save for", life = "Life", advice = "Build Helper", nothing = "Nothing here beats what you have",
		why_copy = "copy: unique effect won't stack", why_cant = "can't afford", why_have_shard = "shard already owned",
		why_life = "lives %d/%d", why_tier = "%s tier", recommended = "pick this", plan_title = "Build",
		worth_price = "worth %s · price %s", socket_short = "into", reroll_chip = "Re-roll the shop · %d",
		buy_n = "BUY %d", best_buy = "Best buy", also_buy = "Worth buying too", worse_than = "worse than your %s",
		not_now = "not worth it now", sock_place = "best socket", sock_swap = "replace this one",
		sock_park = "park it here (inactive)", sock_keep = "keep it in the stash for now",
		sock_inactive = "backpack: augments off", core = "core item", core_share = "CORE · %d%% OF WINNERS", core_part = "PART OF", win_word = "win", of_winners = "% of winners", wr_caption = "win rate", usually_on = "winners put it here", runs = "%d runs", best_pick = "BEST PICK", guide = "BUILD GUIDE", core_items = "CORE ITEMS", situational = "SITUATIONAL", augments_title = "AUGMENTS", souvenirs_title = "SOUVENIRS", skills_title = "SKILL BUILD", games_n = "%d games", all_diff = "all difficulties", no_data = "no replay data yet", win_runs = "win · %d runs", picked_word = "picked", aug_great = "top aug", aug_good = "good aug", aug_weak = "weak aug", aug_curse = "curse",
		npc_hint = {
			scroll_dealer = "Random Augment", tubby_melee = "Grow (+25% HP)", tubby_ranged = "Take the gold",
			ogre_magi = "Reach for the Chest (100-1000 gold)", tonko_caster = "Area of Effect augment",
			tonko_other = "Cooldown Reduction augment", bashy = "Take the gold", splashy = "Take the gold",
			zappy_caster = "Spell Amplification augment", zappy_other = "Magic Resistance augment",
			life_broker = "Don't trade lives", augment_smith = "Fill sockets on an item you won't sell",
			augment_tuner = "Tune augments onto your main spell", scrappy = "Only scrap an item you've outgrown",
			ditto = "Duplicate on the item with main-spell augments", doozy = "Augment Amplifier on your best item",
			egg_keeper = "Take the egg, turn it in after the boss", rubick = "Buy the Tome of Aghanim",
			souvenir = "Best souvenir: %s (%s tier)",
		},
	},
	ru = {
		group = "Помощник сборки", enable = "Включить",
		enable_tip = "Победы (W) и выбор (P) по реальным реплеям Акта 2 на выборе\nгероя, в лавке и у NPC, плюс гайд по сборке и следующее очко навыка.",
		profile = "Профиль производительности лавки", profile_tip = "Показывает в логе среднее и пиковое время разбора лавки и отрисовки каждые пять секунд.",
		survivability = "Упор в выживаемость (HP / вампиризм)",
		survivability_tip = "При автопокупке в Self-Play отдаёт приоритет здоровью, броне,\nсопротивлению магии, вампиризму и защитным основным предметам\n(Satanic, Skadi, BKB, Crimson, Pipe, Greaves и т.д.).",
		max_lives = "Максить жизни в лавке",
		max_lives_tip = "Всегда сначала покупает жизни в лавке до максимума,\nпрежде чем тратить золото на предметы и свитки.",
		auto_reroll = "Авто-реролл лавки",
		auto_reroll_tip = "В режиме автоигры обновляет лавку, если нет выгодных покупок\nи есть бесплатный реролл или достаточный запас золота.",
		guide_panel = "Панель подсказок сборки",
		sell_weak = "Продавать слабый предмет ради сильного",
		sell_weak_tip = "При 6/6, большом запасе золота и когда покупать больше нечего: продаёт один слабый\nпредмет (лишний компонент, хлам, часть не тех ботинок), чтобы освободить место под\nдоступную сильную карточку (от 3800 золота). Не больше двух раз за визит в лавку.",
		guide_panel_tip = "Рисует подсказки по сборке (статистика матчей, основные предметы, частые\nпримочки) справа от лавки. Выключите, если она закрывает подсказки самой игры.",
		auto_pin = "Авто-закреп предметов",
		auto_pin_tip = "Закрепляет нужные и частично собранные предметы сборки\n(и топ-примочки), чтобы реролл и смена комнаты их не сбросили.",
		pinned_badge = "ЗАКРЕП",
		save_for = "Копить на", life = "Жизнь", advice = "Помощник сборки", nothing = "Ничего лучше ваших предметов",
		why_copy = "копия: эффект не складывается", why_cant = "не хватает", why_have_shard = "шард уже есть",
		why_life = "жизни %d/%d", why_tier = "ранг %s", recommended = "берите это", plan_title = "Сборка",
		worth_price = "ценность %s · цена %s", socket_short = "в", reroll_chip = "Обновить лавку · %d",
		buy_n = "КУПИТЬ %d", best_buy = "Лучшая покупка", also_buy = "Тоже стоит взять", worse_than = "хуже вашего %s",
		not_now = "сейчас не стоит", sock_place = "лучше сюда", sock_swap = "заменить эту",
		sock_park = "в запас (не работает)", sock_keep = "пока оставьте в запасе",
		sock_inactive = "в рюкзаке: примочки выкл.", core = "основной", core_share = "ОСНОВНОЙ · У %d%% ПОБЕДИТЕЛЕЙ", core_part = "ЧАСТЬ", win_word = "побед", of_winners = "% победителей", wr_caption = "% побед", usually_on = "победители ставят сюда", runs = "игр: %d", best_pick = "ЛУЧШИЙ ВЫБОР", guide = "ГАЙД ПО СБОРКЕ", core_items = "ОСНОВНЫЕ ПРЕДМЕТЫ", situational = "ПО СИТУАЦИИ", augments_title = "ПРИМОЧКИ", souvenirs_title = "СУВЕНИРЫ", skills_title = "ПРОКАЧКА", games_n = "игр: %d", all_diff = "все сложности", no_data = "пока нет данных", win_runs = "побед · игр: %d", picked_word = "берут", aug_great = "топ прим.", aug_good = "примочка", aug_weak = "слаб. прим.", aug_curse = "проклятие",
		npc_hint = {
			scroll_dealer = "Случайная примочка", tubby_melee = "Рост (+25% здоровья)", tubby_ranged = "Взять золото",
			ogre_magi = "Открыть шкатулку (100-1000 золота)", tonko_caster = "Примочка на радиус",
			tonko_other = "Примочка на перезарядку", bashy = "Взять золото", splashy = "Взять золото",
			zappy_caster = "Примочка на усиление заклинаний", zappy_other = "Примочка на сопротивление магии",
			life_broker = "Не менять жизни", augment_smith = "Заполнить ячейки предмета, который не продадите",
			augment_tuner = "Перенастроить примочки на главный навык", scrappy = "Разбирать только ненужный предмет",
			ditto = "Копировать на предмете с примочками главного навыка", doozy = "Усилитель на лучший предмет",
			egg_keeper = "Взять яйцо и сдать после босса", rubick = "Купить Tome of Aghanim",
			souvenir = "Лучший сувенир: %s (ранг %s)",
		},
	},
}

local language_code = PAGES.language
local S = TEXT[language_code] or TEXT.en
--#endregion

--#region Menu
local ui = routines.build or {}
if modern then
	local ab_menu = routines.auto_buy_menu
	ui.guide_panel = ab_menu:Find("Build Guide Panel") or ab_menu:Switch("Build Guide Panel", true, "\u{f05a}")
	ui.guide_panel:ForceLocalization(S.guide_panel)
	ui.guide_panel:ToolTip(S.guide_panel_tip)
	ui.sell_weak = ab_menu:Find("Sell a Weak Item for a Strong One") or ab_menu:Switch("Sell a Weak Item for a Strong One", true, "\u{f155}")
	ui.sell_weak:ForceLocalization(S.sell_weak)
	ui.sell_weak:ToolTip(S.sell_weak_tip)
else
local menu = PAGES.group(PAGES.shop, "Build Helper")
menu:ForceLocalization(language_code == "ru" and "1. Подсказки и статистика" or "1. Overlays & Guide")

do
	pcall(menu.Label, menu, language_code == "ru"
		and "Показывает винрейт, гайд и лучшие сувениры; нужен для авто-закупа"
		or "Shows winrates, guide & best souvenirs; required for auto-buy", "\u{f05a}")
	ui.enable = menu:Find("Enable") or menu:Switch("Enable", true, "\u{f0ad}")
	routines.build_switch = ui.enable
	ui.enable:ForceLocalization(language_code == "ru" and "Включить помощник сборки" or "Enable Build Helper")
	ui.enable:ToolTip(S.enable_tip)
	ui.refresh_stats = menu:Find("Refresh Stats") or menu:Button("Refresh Stats", function() end)
	ui.refresh_stats:SetCallback(function()
		if STATS and STATS.force_refresh then STATS.force_refresh() end
	end)
	ui.refresh_stats:ForceLocalization(language_code == "ru" and "Обновить базу dc-build-brain" or "Refresh dc-build-brain Stats")
	ui.refresh_stats:ToolTip(language_code == "ru"
		and "Принудительно перекачать свежую статистику матчей, билдов, скиллов и дерева улучшений.\nАвтоматически проверяется каждые 30 минут через version.txt (кэш 6ч)."
		or "Force re-download latest replay stats, builds, skill orders & upgrade tree.\nAlso checks version.txt automatically every 30 min (6h cache).")

	local ab_menu = PAGES.group(PAGES.shop, "Auto-Buy")
	ab_menu:ForceLocalization(language_code == "ru" and "2. Авто-закуп в лавке (для Автоигры)" or "2. Auto-Buy Rules (Self-Play)")
	pcall(ab_menu.Label, ab_menu, language_code == "ru"
		and "Сам крафтит по частям (Octarine, Soul Booster и др.) и избегает проклятий"
		or "Supports step-by-step partial crafting & avoids cursed augments", "\u{f07a}")
	ui.max_lives = ab_menu:Find("Max Lives First") or ab_menu:Switch("Max Lives First", true, "\u{f21e}")
	ui.max_lives:ForceLocalization(S.max_lives)
	ui.max_lives:ToolTip(S.max_lives_tip)
	ui.survivability = ab_menu:Find("Favor Survivability") or ab_menu:Switch("Favor Survivability", false, "\u{f004}")
	ui.survivability:ForceLocalization(S.survivability)
	ui.survivability:ToolTip(S.survivability_tip)
	ui.auto_pin = ab_menu:Find("Auto-Pin Build Items") or ab_menu:Switch("Auto-Pin Build Items", true, "\u{f08d}")
	ui.auto_pin:ForceLocalization(S.auto_pin)
	ui.auto_pin:ToolTip(S.auto_pin_tip)
	ui.auto_reroll = ab_menu:Find("Auto-Reroll Shop") or ab_menu:Switch("Auto-Reroll Shop", true, "\u{f021}")
	ui.auto_reroll:ForceLocalization(S.auto_reroll)
	ui.auto_reroll:ToolTip(S.auto_reroll_tip)
	-- (a switch for it, from the v2.4.2/2.4.3 script by another author, where it is off by default; on here,
	-- as it always was)
	ui.guide_panel = ab_menu:Find("Build Guide Panel") or ab_menu:Switch("Build Guide Panel", true, "\u{f05a}")
	ui.guide_panel:ForceLocalization(S.guide_panel)
	ui.guide_panel:ToolTip(S.guide_panel_tip)
	ui.sell_weak = ab_menu:Find("Sell a Weak Item for a Strong One") or ab_menu:Switch("Sell a Weak Item for a Strong One", true, "\u{f155}")
	ui.sell_weak:ForceLocalization(S.sell_weak)
	ui.sell_weak:ToolTip(S.sell_weak_tip)

	local dbg_menu = PAGES.group(PAGES.shop, "Shop Debug")
	dbg_menu:ForceLocalization(language_code == "ru" and "3. Отладка" or "3. Debug")
	ui.profile = dbg_menu:Find("Profile Shop Performance") or dbg_menu:Switch("Profile Shop Performance", false, "\u{f201}")
	ui.profile:ForceLocalization(S.profile)
	ui.profile:ToolTip(S.profile_tip)
end
end

local font = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, 600)

-- cached text widths
local sizes, sizes_n = {}, 0
---@param size number
---@param text string
---@return Vec2
local function measure(size, text)
	local key = size .. "\0" .. text
	local v = sizes[key]
	if v then return v end
	if sizes_n > 4000 then sizes, sizes_n = {}, 0 end
	v = Render.TextSize(font, size, text)
	sizes[key] = v
	sizes_n = sizes_n + 1
	return v
end
--#endregion

scope.build = build
scope.ui = ui
scope.protobuf = protobuf
scope.STATS = STATS
scope.S = S
scope.PAGES = PAGES
scope.measure = measure
scope.font = font
scope.TEXT = TEXT
end
