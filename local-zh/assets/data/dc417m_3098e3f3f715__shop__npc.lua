return function(scope)
local Config = scope.Config
local B, use, stats_view, hero_profile = scope.B, scope.use, scope.stats_view, scope.hero_profile
local augment_worth, ITEM_DATA, inventory_state, each_child = scope.augment_worth, scope.ITEM_DATA, scope.inventory_state, scope.each_child
local text_of, item_by_title, image_src, upper = scope.text_of, scope.item_by_title, scope.image_src, scope.upper
local S, hero_key, is_caster, STATS = scope.S, scope.hero_key, scope.is_caster, scope.STATS
local ACH, SOUVENIR_TIER, TIER_POINTS, OPTION_TITLES = scope.ACH, scope.SOUVENIR_TIER, scope.TIER_POINTS, scope.OPTION_TITLES
local item_title, find, measure, fill = scope.item_title, scope.find, scope.measure, scope.fill
local font, GOLD, glow, frame_rect = scope.font, scope.GOLD, scope.glow, scope.frame_rect
local bounds = scope.bounds

--#region Event NPCs
-- Cached live augment-board summary for board-aware Event NPC choices (Ditto, Doozy, AugmentSmith, AugmentTuner, ScrollDealer).
function B.npc_board_summary()
	local t = os.clock()
	local c = B._npc_board_c
	local hero = Heroes.GetLocal()
	if c and c.hero==hero and c.changed==B.socket_changed_at and t<c.until_t then return c.board end
	local aug_lib = B.AUG or use("assets.dc_augments")
	B.AUG = aug_lib
	local v = stats_view()
	local prof = hero_profile(v)
	local view = B.read_grid and B.read_grid(true) or B._last_grid_snap
	local by_item,_,counts,ids = aug_lib.read_affix_manager(B.game_mode())
	view=aug_lib.charge_grid(hero,counts,by_item,ids,view)
	local board = aug_lib.board_summary(hero, view, {
		affix_by_item = by_item,
		keep_score = B.keep_score,
		eval_worth = augment_worth,
		item_data = ITEM_DATA,
		prof = prof,
		v = v,
		state = inventory_state(prof, v,false),
	})
	B._npc_board_c = {until_t = t + 0.5, board = board,hero=hero,changed=B.socket_changed_at}
	return board
end

-- Find an EventOption card representing a specific inventory item (used by Ditto, AugmentSmith, AugmentTuner item pickers).
function B.find_item_option_card(panel, want_item)
	if not (panel and want_item and want_item ~= "") then return nil end
	local want_short = want_item:gsub("^item_", ""):lower()
	local found = nil
	each_child(panel, function(p)
		if found or not p:IsVisible() then return false end
		local id = p:GetID() or ""
		if not id:match("^EventOption%d+$") then return end
		local matched = false
		each_child(p, function(c)
			if matched or not c:IsVisible() then return false end
			local txt = text_of(c)
			if txt and txt ~= "" then
				local by_t = item_by_title(txt)
				if by_t == want_item then matched = true; return false end
			end
			if c:GetPanelType() == "Image" then
				local src = image_src(c)
				if type(src) == "string" and src:lower():find(want_short, 1, true) then
					matched = true; return false
				end
			end
		end)
		if matched then found = p; return false end
		return false
	end)
	return found
end

-- Splashy uses the same translated title for six different exchanges.
function B.splashy_trade(blob)
	local s=upper(tostring(blob or ""):gsub("<[^>]+>"," "):gsub("–","-"):gsub("−","-"):gsub("—","-"):gsub(" "," "):gsub(" "," "))
	local plunge=s:find("PLUNGE",1,true) or s:find("ПОГРУЖ",1,true)
	if not (plunge or s:find("%f[%a]SPLASH%f[%A]") or s:find("ВСПЛЕСК",1,true)) then return end
	s=s:gsub("ПОТЕРЯТЬ%s+","-"):gsub("LOSE%s+","-"):gsub("GAIN%s+","+")
		:gsub("([^%s:]+)%s*:%s*([%+%-]%s*%d+)","%2 %1"):gsub("(%d)%s+К%s+","%1 ")
	local gain,loss,plus,minus
	for sign,num,word in s:gmatch("([%+%-])%s*(%d+)%s*([^%s,%.;:]+)") do
		local key
		if word=="STR" or word=="STRENGTH" or word:find("^СИЛ") then key="str"
		elseif word=="AGI" or word=="AGILITY" or word:find("^ЛОВКОСТ") then key="agi"
		elseif word=="INT" or word:find("^INTELL") or word:find("^ИНТЕЛЛЕКТ") then key="int" end
		if not key then return true end
		if sign=="+" and not gain then gain,plus=key,tonumber(num)
		elseif sign=="-" and not loss then loss,minus=key,tonumber(num)
		else return true end
	end
	return true,gain,loss,not plunge and plus==10 and minus==5
end

function B.block_auto_affix(name,host)
	local n = tostring(name or ""):lower()
	return (B.AUG or use("assets.dc_augments")).curse_id(n)
		or B.inactive_affix(n,host)
		or n:find("glass_cannon",1,true) ~= nil or n:find("tiny_shrink",1,true) ~= nil
		or n:match("splashy_plunge_%a+_str$") ~= nil or n:match("splashy_splash_%a+_str$") ~= nil
end

function B.block_auto_card(aug,host)
	if not aug then return false end
	if (B.AUG or use("assets.dc_augments")).classify(aug)=="curse" then return true end
	local ab = tostring(aug.ability or "")
	if B.block_auto_affix(ab,host) then return true end
	local swap,_,loss = B.splashy_trade((aug.title or "") .. " " .. table.concat(aug.lines or {}, " "))
	if swap then return not loss or loss == "str" end
	return false
end

function B.pick_splashy_card(panel, hero)
	if not (panel and hero and Hero and Hero.GetPrimaryAttribute) then return nil end
	local ok_a, pa = pcall(Hero.GetPrimaryAttribute, hero)
	if not (ok_a and type(pa) == "number") then return nil end
	-- 0=STR, 1=AGI, 2=INT (skip Universal=3: losing any stat hurts universal damage)
	if pa < 0 or pa > 2 then return nil end
	local want = ({"str","agi","int"})[pa+1]
	local best = nil
	each_child(panel, function(p)
		if best or not p:IsVisible() then return false end
		local id = p:GetID() or ""
		if not id:match("^EventOption%d+$") then return end
		local blob = ""
		each_child(p, function(c)
			if not c:IsVisible() then return false end
			local t = text_of(c)
			if t and t ~= "" then blob = blob .. " " .. t end
		end)
		local swap,gain,loss,small = B.splashy_trade(blob)
		if swap and small and gain == want and loss and loss ~= "str" and loss ~= gain then best = p end
		return false
	end)
	return best
end

local function npc_choice(npc)
	local short = npc:gsub("^npc_dota_dark_carnival_funhouse_event_npc_", "")
	local hero = Heroes.GetLocal()
	local hints = S.npc_hint
	local aug_lib = B.AUG or use("assets.dc_augments")
	B.AUG = aug_lib
	local v = stats_view()
	local diff = B.match_difficulty and B.match_difficulty() or 1
	local board = B.npc_board_summary()
	local dec_key, want_item, safe_dismiss = aug_lib.npc_decision(short, hero, hero_key(), diff, is_caster(), board, v)
	if safe_dismiss then
		return hints[short] or "", nil, nil, true
	end
	if dec_key then
		local h = hints[short]
		if short == "doozy" then
			h = dec_key == "doozy_item_extra_charge" and (S.npc_hint.doozy_charge or "+1 Item Charge") or hints.doozy
		elseif short == "tonko" then
			h = dec_key == "tonko_aoe_bonus" and hints.tonko_caster or (dec_key == "tonko_cooldown_reduction" and hints.tonko_other or hints.tubby_ranged)
		elseif short == "zappy" then
			h = dec_key == "zappy_spell_amp" and hints.zappy_caster or (dec_key == "zappy_magic_resistance" and hints.zappy_other or hints.tubby_ranged)
		elseif short == "tubby" then
			h = dec_key == "tubby_grow" and hints.tubby_melee or hints.tubby_ranged
		end
		return h, dec_key, want_item, false
	end
	local keys = {
		ogre_magi = "ogre_magi_random_gold", egg_keeper = "egg_keeper_take_egg",
		rubick = "rubick_buy_item_dark_carnival_tome_of_aghanim",
	}
	return hints[short], keys[short], nil, false
end

-- Non-Chinese compatibility only. All Chinese souvenir keys come from DC_ZH.
local SOUVENIR_BY_TITLE = {


    ["UNICYCLE"]="unicycle", ["МОНОЦИКЛ"]="unicycle", ["ВЕЛОСИПЕД"]="unicycle",
	["BLOCK OF CHEESE"] = "block_of_cheese",
	["БЛОК СЫРА"] = "block_of_cheese",
	["СЫРНЫЙ БЛОК"] = "block_of_cheese",
	["FLIGHTLESS TACHI"] = "kazurai_katana",
	["PHOENIX ASH"] = "supernova",
	["ПЕПЕЛ ФЕНИКСА"] = "supernova",
	["PYREBRAND"] = "pyrebrand",
}

-- Prefer the internal item name from the dedicated souvenir icon.
local function card_souvenir(card,prof,v)
	local has_picture, relic, icon_relic, details = false, nil, nil, nil
	local icon_type, icon_item, icon_src
	local labels = {}
	each_child(card, function(p)
		if not p:IsVisible() then return false end
		local id, pt = p:GetID(), p:GetPanelType()
		if id == "EventOptionSouvenirImage" then
			has_picture = true
			icon_type = pt
			icon_item = scope.panel_item(p)
			icon_src = image_src(p)
			icon_relic = icon_item and icon_item:match("^item_dark_carnival_relic_([%w_]+)$")
			if not icon_relic and type(icon_src) == "string" then
				local stem = icon_src:lower():match("dark_carnival_relic_([%w_]+)")
				icon_relic = stem and stem:gsub("_png$", "")
			end
		end
		if pt == "DOTADarkCarnivalAugmentDetails" then
			details = details or {}
			details[#details+1] = p
			return false
		end
		if relic then return end
		local text = text_of(p)
		if type(text) ~= "string" then return end
		local clean = text:gsub("\194\160", " "):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then return end
		if #labels < 4 and #clean <= 160 then labels[#labels+1] = clean:gsub("%c", " ") end
		local item = item_by_title(clean)
		relic = scope.DC_ZH.souvenir(clean) or SOUVENIR_BY_TITLE[upper(clean)] or (item and item:match("^item_dark_carnival_relic_([%w_]+)$"))
	end)
	if not has_picture then return nil, "souvenir image missing" end
	relic = icon_relic or relic
	if not relic then
		return nil, string.format("unrecognized souvenir title or image [type=%s item=%s src=%s labels=%s]",
			tostring(icon_type), tostring(icon_item), tostring(icon_src):sub(1,180), table.concat(labels, " | "))
	end
	if B.skip_souvenir(relic) then return nil, "excluded:" .. relic end
	local fit=B.souvenir_fit(relic,prof)
	if fit<=0 then return nil, "incompatible:" .. relic end
	local extra=0
	if details then
		local host="item_dark_carnival_relic_"..relic
		for _,p in ipairs(details) do
			local aug=scope.read_augment(p)
			if aug then
				if B.block_auto_card(aug,host) then return nil, "blocked augment:" .. relic end
				local w=augment_worth(aug,host,prof,v)
				if w<0 then return nil, "negative augment value:" .. relic end
				extra=extra+w/1000
			end
		end
	end
	return relic,fit,math.min(1.25,extra)
end

local function souvenir_stats(v, relic)
	if not v then return nil end
	local kind = scope.dialog and STATS.npc_kind(scope.dialog.npc)
	local o = (kind and v.dialogs[kind] or {})[relic] or (v.dialogs.DoorPrize or {})[relic]
	local held = v.souvenirs[relic]
	local st = {wr = held and held.wr, runs = held and held.n or 0, pick = o and o.offered >= 3 and o.pick_rate or nil}
	if st.runs < 2 and not st.pick then return nil end
	return st
end

-- Crumpy rolls an augment for a random owned souvenir. Compare the whole
-- pool, and never turn a trade, random reward or a Leave button into an upgrade.
local reward_titles={
	["LEGENDARY SOUVENIR AUGMENT"]=2,["ЛЕГЕНДАРНАЯ ПРИМОЧКА ДЛЯ СУВЕНИРА"]=2,
	["RARE SOUVENIR AUGMENT"]=1,["РЕДКАЯ ПРИМОЧКА ДЛЯ СУВЕНИРА"]=1,
}
local function reward_kind(card)
	local rarity,trade
	each_child(card,function(p)
		if not p:IsVisible() then return false end
		local t=text_of(p)
		if not t or t=="" then return end
		local name=upper(t):match("^%s*(.-)%s*$")
		if name:find("^TRADE YOUR ") or name:find("^ЗАМЕНИТЬ ") then trade=true end
		rarity=reward_titles[name] or rarity
	end)
	if trade then return -1 end
	if rarity and not card:HasClass("Disabled") and not card:HasClass("CannotAfford") then return rarity end
end

function B.prefer_augment(prof,rarity,key,fit,extra,st)
	local bias=prof and prof.bias
	if not (rarity and bias and bias.meta) then return false end
	local n,sum=0,0
	for id,owned in pairs(bias.held or {}) do
		if owned then
			n=n+1
			local rank=B.meta_rank(prof,id)
			if not B.skip_souvenir(id) then sum=sum+(rank==1 and 1 or rank and 0.8 or 0.35) end
		end
	end
	if n==0 or sum==0 then return false end
	if not key then return true end
	local rank=B.meta_rank(prof,key)
	if rank==1 or (key=="kraken_shell" and B.kunkka_sabre()) then return false end
	local quality=rank and (rank==2 and 0.92 or 0.77) or (TIER_POINTS[SOUVENIR_TIER[key]] or 2)*0.14
	local stats=st and st.pick and math.min(0.15,st.pick*0.15) or 0
	local gain=(rarity==2 and 0.54 or 0.19)+(sum/n)*0.45
	return gain>quality*(fit or 1)+math.min(0.20,(extra or 0)*0.15)+stats
end

-- replay data beats the tier list; the tier list only decides when no card has data.
-- When Achievement Souvenir mode is on, uncollected souvenirs always take priority over already collected ones.
local function best_souvenir(dialog_panel,npc,rejected)
	local upgrade,rarity,best_fit,best_extra,best_stats
	local crumpy=npc and (npc:find("crumpy",1,true) or npc:find("souvenir_dealer",1,true))
	local best, best_points, best_panel
	local best_new, best_new_points, best_new_panel
	local v = stats_view()
	local prof=hero_profile(v)
	B.room_profile(prof)
	local ach_sv = ACH.souvenir_mode()
	each_child(dialog_panel, function(p)
		local id = p:GetID() or ""
		if not id:match("^EventOption%d+$") then return end
		if not p:IsVisible() then
			if rejected then rejected[#rejected + 1] = id .. "=hidden" end
			return false
		end
		if crumpy then
			local kind=reward_kind(p)
			if kind then
				if kind>0 and kind>(rarity or 0) then upgrade,rarity=p,kind end
				return false
			end
		end
		local relic,fit,extra=card_souvenir(p,prof,v)
		if not relic then
			if rejected then rejected[#rejected + 1] = id .. "=" .. fit end
			return false
		end
        local tier = relic and SOUVENIR_TIER[relic]
		local points = tier and TIER_POINTS[tier] or (relic and 1) or 0
		local st = relic and souvenir_stats(v, relic)
		if st then
			points = 10 + (st.pick or 0) * 5
			-- a handful of runs barely counts: 4 runs once beat 70 just by luck
			if v and v.data and v.data.wr and st.wr and st.runs >= 2 then points = points + (st.wr - v.data.wr) * 100 * st.runs / (st.runs + 25) end
		end
		if relic then
			points=math.max(0.1,points+extra)*fit
			local rank=B.meta_rank(prof,relic)
			if rank and fit>=0.9 then points=points+(rank==1 and 17 or 7/rank)*prof.bias.confidence end
			if relic=="kraken_shell" and B.kunkka_sabre() then points=points+20 end
			if not best_points or points > best_points then
				best, best_points, best_panel = relic, points, p
				best_fit,best_extra,best_stats=fit,extra,st
			end
			if ach_sv and not ACH.has_souvenir(relic) then
				if not best_new_points or points > best_new_points then best_new, best_new_points, best_new_panel = relic, points, p end
			end
		end
		return false
	end)
	if ach_sv and best_new then
		return best_new, best_new_points, best_new_panel
	end
	if upgrade and B.prefer_augment(prof,rarity,best,best_fit,best_extra,best_stats) then
		return nil,nil,upgrade,rarity
	end
	return best, best_points, best_panel
end

local shared=use("assets.dc_shared")
-- The list may change after the ranking was published. Re-read it at
-- dispatch time so a delayed first card never becomes a blind choice.
function shared.souvenir_pick(npc,entindex,allow_skip)
    if not shared.souvenir_npc(npc) then return end
    local d=scope.dialog
    if d and (d.npc~=npc or (d.entindex and entindex and d.entindex~=entindex)) then return nil, "dialog identity mismatch" end
    local panel=find("EventNPCDialog")
    if not panel then return nil, "dialog panel missing" end
    if not B.npc_panel_visible(panel,true) then return nil, "dialog panel inactive" end
    local rejected = {}
    local _,_,card=best_souvenir(panel,npc,rejected)
    if card and card:IsVisible() then
        return tonumber((card:GetID() or ""):match("^EventOption(%d+)$"))
    end
    if allow_skip then
        local index = B.safe_dismiss_index(panel,true)
        if index then return index, "dismiss", (#rejected>0 and table.concat(rejected, ", ") or "no EventOption cards found") end
    end
    if #rejected == 0 then return nil, "no EventOption cards found" end
    return nil, table.concat(rejected, ", ")
end

local function option_panel(dialog_panel, key)
	local titles = key and OPTION_TITLES[key]
	if not titles then return nil end
	local exact, partial
	each_child(dialog_panel, function(p)
		local t = text_of(p)
		if not t or t == "" then return end
		local ut = upper(t)
		for _, want in ipairs(titles) do
			if want and want ~= "" then
				if t == want or ut == upper(want) then
					exact = p
					return false
				elseif not partial and #want >= 4 and ut:find(upper(want), 1, true) then
					partial = p
				end
			end
		end
	end)
	local found = exact or partial
	-- walk up to the option card so the frame goes around the whole thing
	for _ = 1, 16 do
		if not found then break end
		local ok_v, val = pcall(B._pvalid, found)
		if not (ok_v and val) then found = nil; break end
		local ok_id, fid = pcall(B._pid, found)
		if ok_id and type(fid) == "string" and fid:match("^EventOption%d+$") then break end
		local ok_p, par = pcall(B._pparent, found)
		found = ok_p and par or nil
	end
	if found then
		local ok_id, fid = pcall(B._pid, found)
		if not (ok_id and type(fid) == "string" and fid:match("^EventOption%d+$")) then found = nil end
	end
	return found
end

-- the option card advice points at; shared with draw_npc and self-play
local function npc_target(panel)
	local dnpc = (scope.dialog and type(scope.dialog.npc) == "string") and scope.dialog.npc or ""
	if dnpc == "" then return nil, nil, false end
	local hint, key, want_item, safe_dismiss = npc_choice(dnpc)
	if safe_dismiss then return nil, hint, true end
	local relic, points, souvenir_panel
	-- souvenir pictures linger in the dialog panel; Crumpy's event calls him souvenir_dealer
	if shared.souvenir_npc(dnpc) then
		local rarity
		relic, points, souvenir_panel, rarity = best_souvenir(panel,dnpc)
		if rarity then return souvenir_panel, scope.PAGES.is_ru and "Улучшить сувенир" or "Upgrade souvenir",false end
        if not relic then return nil,nil,false end
	end
	if relic and points then
		local tier
		for letter, value in pairs(TIER_POINTS) do if value == points then tier = letter end end
		hint = string.format(S.npc_hint.souvenir, item_title(relic), tier or "?")
		local target = souvenir_panel
		for _ = 1, 16 do
			if not target then break end
			local ok_v, val = pcall(B._pvalid, target)
			if not (ok_v and val) then target = nil; break end
			local ok_id, tid = pcall(B._pid, target)
			if ok_id and type(tid) == "string" and tid:match("^EventOption%d+$") then break end
			local ok_p, par = pcall(B._pparent, target)
			target = ok_p and par or nil
		end
		if target then
			local ok_id, tid = pcall(B._pid, target)
			if not (ok_id and type(tid) == "string" and tid:match("^EventOption%d+$")) then target = nil end
		end
		return target, hint, false
	end
	-- AugmentSmith: always prioritize "Collect" when returning to claim a forged item!
	if dnpc:find("augment_smith", 1, true) then
		local col = option_panel(panel, "augment_smith_collect")
		if col then return col, hint, false end
	end
	-- Ditto / AugmentSmith / AugmentTuner: if the dialog shows inventory item cards, pick our board-optimal item!
	if want_item then
		local item_card = B.find_item_option_card(panel, want_item)
		if item_card then return item_card, hint, false end
	end
	-- Take only a confirmed +10 primary / -5 secondary trade. Never default to the first card.
	if dnpc:find("splashy", 1, true) then
		local sp_card = B.pick_splashy_card(panel, Heroes.GetLocal())
		return sp_card or option_panel(panel,"splashy_gold"), sp_card and text_of(sp_card) or hint, false
	end
	if dnpc:find("egg_keeper", 1, true) or dnpc:find("egg", 1, true) then
		local egg_opt = option_panel(panel, "egg_keeper_turn_in_egg") or option_panel(panel, "egg_keeper_take_egg")
		if egg_opt then return egg_opt, hint, false end
		-- Fallback: pick the first visible non-leave option card in Egg Keeper's dialog
		local leave_re = {"LEAVE", "DECLINE", "NO THANKS", "NEVERMIND", "CANCEL", "CLOSE", "REFUSE", "PASS",
			"УЙТИ", "ОТКАЗ", "НЕ НАДО", "ОТМЕНА", "ЗАКРЫТЬ", "ПОКИНУТЬ", "ОСТАВИТЬ", "НЕТ"}
		local fallback_opt
		each_child(panel, function(p)
			if fallback_opt or not p:IsVisible() then return false end
			local id = p:GetID() or ""
			if not id:match("^EventOption%d+$") then return end
			local is_leave = false
			each_child(p, function(c)
				if is_leave or not c:IsVisible() then return false end
				local t = text_of(c)
				if t and t ~= "" then
					local ut = upper(t)
					for _, w in ipairs(leave_re) do
						if ut:find(w, 1, true) then is_leave = true break end
					end
				end
			end)
			if not is_leave then fallback_opt = p end
			return false
		end)
		if fallback_opt then return fallback_opt, hint, false end
	end
	-- Doozy fallback: if preferred option wasn't offered, fall back to the other Doozy option
	local opt = option_panel(panel, key)
	if not opt and dnpc:find("doozy", 1, true) then
		opt = option_panel(panel, key == "doozy_item_extra_charge" and "doozy_universal_amplifier" or "doozy_item_extra_charge")
	elseif not opt and dnpc:find("scroll_dealer", 1, true) and key == "scroll_dealer_cleanse" then
		opt = option_panel(panel, "scroll_dealer_random_affix")
	end
	return opt, hint, false
end

-- self-play reads "entindex:option" from dc_shared/npc_pick
local published = nil
local publish_next = 0
-- Safe dismiss finder for destructive NPCs (Scrappy / Life Broker):
-- returns Leave/Decline option index, 0 when option 0 is clearly not an item/trade card,
-- or -1 when EventOption0 looks destructive so self-play walks away without breaking gear/lives.
function B.safe_dismiss_index(panel,explicit_only)
	local leave_words = {"LEAVE", "DECLINE", "WALK AWAY", "NO THANKS", "NEVERMIND", "NEVER MIND",
		"NOTHING", "CANCEL", "SKIP", "CLOSE", "PASS", "BACK", "GOODBYE", "KEEP",
		"УЙТИ", "ОТКАЗА", "НИЧЕГО", "НЕ НАДО", "ОТМЕНА", "ПРОПУСТ", "ЗАКРЫТЬ", "НАЗАД",
		"ПОКИНУТЬ", "НЕ ТРОГАТЬ", "ОСТАВИТЬ", "ДО СВИД"}
	local danger_words = {"SCRAP", "DISMANTLE", "DESTROY", "SALVAGE", "TRADE", "SACRIFICE", "SELL",
		"РАЗОБРА", "СЛОМА", "УНИЧТОЖ", "УТИЛИЗ", "ОБМЕН", "ПРОДА", "ОТДАТЬ ЖИЗН", "ПОЖЕРТВ"}
	local opt0_danger = false
	local leave_idx
	each_child(panel, function(p)
		if not p:IsVisible() then return false end
		local id = p:GetID() or ""
		local idx = tonumber(id:match("^EventOption(%d+)$"))
		if not idx then return end
		if explicit_only and card_souvenir(p) then return false end
        local has_leave, has_danger = false, false
		each_child(p, function(c)
			if not c:IsVisible() then return false end
			local t = text_of(c)
			if not t or t == "" then return end
			local ut = upper(t)
			if item_by_title(t) then has_danger = true end
			for _, w in ipairs(danger_words) do
				if ut:find(w, 1, true) then has_danger = true break end
			end
			for _, w in ipairs(leave_words) do
				if ut:find(w, 1, true) then has_leave = true break end
			end
		end)
		if idx == 0 and has_danger and not has_leave then opt0_danger = true end
		if has_leave and not has_danger and not leave_idx then leave_idx = idx end
		return false
	end)
	if leave_idx ~= nil then return leave_idx end
	return (explicit_only or opt0_danger) and -1 or 0
end

local function publish_npc_pick()
	local now = os.clock()
	if now < publish_next then return end
	publish_next = now + 0.25
	local panel = find("EventNPCDialog")
	local text = ""
	if scope.dialog and B.npc_panel_visible(panel) then
		local npc_name = scope.dialog.npc or ""
		if npc_name:find("scrappy", 1, true) or npc_name:find("life_broker", 1, true) then
			text = string.format("%d:%d", scope.dialog.entindex or -1, B.safe_dismiss_index(panel))
		else
			local target, _, want_dismiss = npc_target(panel)
			if want_dismiss then
				text = string.format("%d:%d", scope.dialog.entindex or -1, B.safe_dismiss_index(panel))
			else
				local index = target and tonumber((target:GetID() or ""):match("^EventOption(%d+)$"))
				if index then
					text = string.format("%d:%d", scope.dialog.entindex or -1, index)
				elseif npc_name:find("augment_tuner", 1, true) and (now - (scope.dialog.opened or now)) >= 0.65 then
					-- Avoid stalling AFK on unrecognized localized augment_tuner options: pick safe dismiss right away
					text = string.format("%d:%d", scope.dialog.entindex or -1, B.safe_dismiss_index(panel))
				end
			end
		end
	end
	if text ~= published then
		published = text
		Config.WriteString("dc_shared", "npc_pick", text)
	end
end

local function souvenir_npc()
	if not scope.dialog then return false end
	local npc = scope.dialog.npc
	return shared.souvenir_npc(npc)
end

-- per card id: win rate, runs, pick rate
local function option_stats(panel)
	local v = stats_view()
	if not scope.dialog then return {} end
	local kind, short = STATS.npc_kind(scope.dialog.npc)
	local options = v and v.dialogs[kind] or {}
	local out = {}
	if short and short ~= "" then
		for key in pairs(OPTION_TITLES) do
			if key:sub(1, #short + 1) == short .. "_" then
				local card = option_panel(panel, key)
				local o = card and options[key:sub(#short + 2)]
				if card and o then
					out[card:GetID()] = {wr = o.wr, runs = o.picked or 0, pick = o.offered >= 3 and o.pick_rate or nil}
				end
			end
		end
	end
	if souvenir_npc() then
		each_child(panel, function(p)
			if not (p:GetID() or ""):match("^EventOption%d+$") then return end
			local relic = card_souvenir(p)
			if relic then out[p:GetID()] = souvenir_stats(v, relic) or {none = true} end
			return false
		end)
	end
	return out, v
end

-- a strip along the bottom of an option card: big numbers, small words under them
local function option_strip(r, st, v, bg)
	if st.none then
		local text = S.no_data
		local ts = measure(12, text)
		local x, y = r.x + r.w / 2 - ts.x / 2 - 10, r.y + r.h - ts.y - 26
		fill(x, y, ts.x + 20, ts.y + 10, Color(bg.r, bg.g, bg.b, 200), 6)
		Render.Text(font, 12, text, Vec2(x + 10, y + 5), Color(150, 150, 160, 255))
		return
	end
	local cells = {}
	if st.wr and st.runs >= 2 then
		local sure = st.runs >= STATS.MIN_BUYS
		cells[#cells + 1] = {big = STATS.pct(st.wr), small = string.format(S.win_runs, st.runs),
			color = sure and v and STATS.tone(st.wr, v.data.wr) or STATS.PLAIN}
	end
	if st.pick then cells[#cells + 1] = {big = STATS.pct(st.pick), small = S.picked_word, color = GOLD} end
	if #cells == 0 then return end
	local h = 44
	local x, y, w = r.x + 10, r.y + r.h - h - 14, r.w - 20
	fill(x, y, w, h, Color(bg.r, bg.g, bg.b, 235), 8)
	local cw = w / #cells
	for i, cell in ipairs(cells) do
		local cx = x + (i - 0.5) * cw
		local bs = measure(17, cell.big)
		Render.Text(font, 17, cell.big, Vec2(cx - bs.x / 2, y + 5), cell.color)
		local ss = measure(11, cell.small)
		Render.Text(font, 11, cell.small, Vec2(cx - ss.x / 2, y + 27), Color(165, 165, 175, 255))
		if i > 1 then Render.Line(Vec2(x + (i - 1) * cw, y + 9), Vec2(x + (i - 1) * cw, y + h - 9), Color(255, 255, 255, 25), 1) end
	end
end

-- the pick glows gold with a ribbon on top; the rest step back
local function mark_best(r)
	glow(r.x, r.y, r.w, r.h, GOLD, 10)
	frame_rect(r.x - 2, r.y - 2, r.w + 4, r.h + 4, GOLD, 10, 2.5)
	local s = measure(13, S.best_pick)
	local w, h = s.x + 26, s.y + 10
	local x, y = r.x + r.w / 2 - w / 2, r.y - h / 2
	fill(x, y, w, h, GOLD, h / 2)
	Render.Text(font, 13, S.best_pick, Vec2(x + 13, y + 5), Color(30, 22, 10, 255))
end

scope.npc_view = {at = 0, cards = {}}

local function read_npc_view(panel)
	local now = os.clock()
	if now < scope.npc_view.at and scope.npc_view.panel == panel then
		local all_ok = true
		for _, c in ipairs(scope.npc_view.cards or {}) do
			local ok_v, valid = pcall(B._pvalid, c.panel)
			if not (ok_v and valid) then all_ok = false; break end
		end
		if all_ok and scope.npc_view.target then
			local ok_t, tvalid = pcall(B._pvalid, scope.npc_view.target)
			if not (ok_t and tvalid) then all_ok = false end
		end
		if all_ok then return scope.npc_view end
	end
	local target, hint = npc_target(panel)
	local stats, v = option_stats(panel)
	local cards = {}
	each_child(panel, function(p)
		local id = p:GetID() or ""
		if not id:match("^EventOption%d+$") then return end
		if p:IsVisible() then cards[#cards + 1] = {id = id, panel = p, rect = bounds(p)} end
		return false
	end)
	local ok_tid, tid = false, nil
	if target then ok_tid, tid = pcall(B._pid, target) end
	scope.npc_view = {
		at = now + 0.25, panel = panel, panel_rect = bounds(panel),
		target = target, target_id = ok_tid and tid or nil, target_rect = target and bounds(target) or nil,
		hint = hint, stats = stats, v = v, cards = cards,
	}
	return scope.npc_view
end

local function draw_npc()
	local panel = find("EventNPCDialog")
	if not B.npc_panel_visible(panel) then scope.npc_view = {at = 0, cards = {}}; return end
	local tc = os.clock()
	if not scope.npc_view._bg or tc >= (scope.npc_view._bg_t or 0) then
		scope.npc_view._bg = Menu.Style("additional_background")
		scope.npc_view._bg_t = tc + 0.50
	end
	local bg = scope.npc_view._bg
	local view = read_npc_view(panel)
	local target_id, hint = view.target_id, view.hint
	for _, card in ipairs(view.cards) do
		local r = card.rect
		if r and r.w > 0 then
			if target_id and card.id ~= target_id then fill(r.x, r.y, r.w, r.h, Color(0, 0, 0, 110), 8) end
			if view.stats[card.id] then option_strip(r, view.stats[card.id], view.v, bg) end
		end
	end
	local r = view.target_rect
	if r and r.w > 0 then mark_best(r) end
	-- souvenir cards say it all; other NPCs get the reason in a line under the dialog
	if hint and not souvenir_npc() then
		local pr = view.panel_rect
		if pr then
			local line = S.advice .. ": " .. hint
			local s = measure(14, line)
			local x, y = pr.x + pr.w / 2 - s.x / 2, pr.y + pr.h + 8
			fill(x - 10, y - 5, s.x + 20, s.y + 10, Color(bg.r, bg.g, bg.b, 235), 6)
			Render.Text(font, 14, line, Vec2(x, y), GOLD)
		end
	end
end
--#endregion

scope.publish_npc_pick = publish_npc_pick
scope.draw_npc = draw_npc
end
