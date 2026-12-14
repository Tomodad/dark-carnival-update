return function(scope)
local Config = scope.Config
local use, SHOPKEEPER, build, modern = scope.use, scope.SHOPKEEPER, scope.build, scope.modern
local ui, protobuf, HERO_PLAN, ITEM_DATA = scope.ui, scope.protobuf, scope.HERO_PLAN, scope.ITEM_DATA

--#region Events
-- shop and dialog open/close arrive as CUserMsg_CustomGameEvent (148): event name + base64 KV blob
-- (decoded by dc_net; the same base64 and KV reading used to be written out here a second time)
local from_base64, read_kv = use("assets.dc_net").from_base64, use("assets.dc_net").read_kv

local B = {} -- forward declaration so net handlers, read_craftable_specials & refresh_shop can access B at runtime
---@type {npc:string, entindex:integer?, opened:number, options_logged?:boolean}?
scope.dialog = nil -- {npc = unit name, entindex, opened}

local function on_custom_event(name, data)
	local hero = Heroes.GetLocal()
	local lp = Players and Players.GetLocal and Players.GetLocal() or nil
	local my_pid = lp and Player and Player.GetPlayerID and Player.GetPlayerID(lp) or nil
	if my_pid ~= nil and data.player_id ~= nil and data.player_id ~= my_pid then return end
	if hero and data.entindex_hero ~= nil and data.entindex_hero ~= Entity.GetIndex(hero) then return end
	if name == "interact_event_npc" then
		local npc_nm = data.event_npc_name or ""
		if npc_nm == SHOPKEEPER and scope.dialog and scope.dialog.npc == SHOPKEEPER and B and B.shop_panel_visible and B.shop_panel_visible() then
			-- Teammate opened shop while OUR shop is already open: keep our visit timestamp so buyer state doesn't reset!
			return
		end
		scope.dialog = {npc = npc_nm, entindex = data.entindex_event_npc, opened = os.clock()}
	elseif name == "interact_event_npc_response" then
		local dismissed = (data.dismiss or 0) == 1 or (data.event_npc_response or 0) == 0
		local non_shop_pick = scope.dialog and scope.dialog.npc ~= SHOPKEEPER and (data.event_npc_response or 0) > 0
		if dismissed or non_shop_pick then
			-- Ignore teammate shop close broadcast while OUR ShopIsOpen panel is still actively visible!
			if scope.dialog and scope.dialog.npc == SHOPKEEPER and B and B.shop_panel_visible and B.shop_panel_visible() then
				return
			end
			-- Clear immediately so souvenir/NPC hints vanish right after clicking an option;
			-- multi-step NPCs re-attach automatically via recover_dialog() if EventDialogActive stays set.
			-- (The entity index is kept for that: re-attached without it, the pick was published as "-1:N",
			-- which self-play doesn't take for its own dialog, and the recommendation was lost.)
			if scope.dialog and B then B.last_dialog = {npc = scope.dialog.npc, entindex = scope.dialog.entindex, at = os.clock()} end
			scope.dialog = nil
			Config.WriteString("dc_shared", "npc_pick", "")
		end
	end
end

function build.OnPostReceivedNetMessage(msg)
	if modern and not ui.planner:Get() then return end
	if msg.message_id ~= 148 then return end
	local js = protobuf.decodeToJSONfromObject(msg.msg_object)
	local name = js:match('"event_name":%s*"([^"]*)"')
	if name == "on_affix_socket_changed" then
		-- Another player's change must not confirm our own pending move. The event's fields aren't known
		-- for certain: when it names a player or a hero, and that isn't us, it is skipped; when it names
		-- nobody, it counts as before.
		local who = {}
		local data64_s = js:match('"data":%s*"([^"]*)"')
		if data64_s then
			-- a cut-off blob makes the decoder throw; the event must still count then
			local ok_kv, kv_s = pcall(function() return read_kv(from_base64(data64_s)) end)
			if ok_kv and type(kv_s) == "table" then who = kv_s end
		end
		local lp_s = Players.GetLocal()
		local pid_s = lp_s and Player.GetPlayerID(lp_s) or nil
		local hero_s = Heroes.GetLocal()
		local someone_else = (pid_s ~= nil and who.player_id ~= nil and who.player_id ~= pid_s)
			or (hero_s ~= nil and who.entindex_hero ~= nil and who.entindex_hero ~= Entity.GetIndex(hero_s))
		if B and not someone_else then
			local now = os.clock()
			B.socket_changed_at = now
			B.sockets_full_sig = nil
			if B.pending_loose_move then
				B.pending_loose_move.acked = true
				B.loose_next = math.min(B.loose_next or (now + 0.18), now + 0.18)
			end
		end
		return
	end
	if name ~= "interact_event_npc" and name ~= "interact_event_npc_response" then return end
	local data64 = js:match('"data":%s*"([^"]*)"')
	local kv = data64 and read_kv(from_base64(data64)) or {}
	on_custom_event(name, kv)
end
--#endregion

--#region Hero
local function title_case(text)
	return (text:lower():gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end

-- Asked thousands of times in one read of the shop (every plan_index goes through it): the hero's name
-- is read from the game a few times a second, not on every call.
local hero_key_memo = {key = "", until_t = 0}
local function hero_key()
	local t = os.clock()
	if t < hero_key_memo.until_t then return hero_key_memo.key end
	local hero = Heroes.GetLocal()
	hero_key_memo.key = hero and NPC.GetUnitName(hero):gsub("^npc_dota_hero_", "") or ""
	hero_key_memo.until_t = t + 0.25
	return hero_key_memo.key
end

local NO_PLAN = {items = {}, abilities = {}}
local function plan()
	return HERO_PLAN[hero_key()] or NO_PLAN
end

local function is_caster()
	return not plan().attacker
end

local ATTRIBUTE = {[0] = "str", [1] = "agi", [2] = "int"}

-- per-stat multiplier on gold value for this hero; primary attribute counts extra since it adds damage
local function hero_profile(v)
	local hero = Heroes.GetLocal()
	local is_att = plan().attacker
	-- if replay data clearly builds right-click core (e.g. Act 2 Lina), adapt weights automatically
	if v and v.path then
		local att_c, spl_c = 0, 0
		for name in pairs(v.path) do
			local d = ITEM_DATA[name]
			if d and d.e == "a" then att_c = att_c + 1
			elseif d and d.e == "s" then spl_c = spl_c + 1 end
		end
		if att_c >= 3 and att_c > spl_c then is_att = true
		elseif spl_c >= 3 and spl_c > att_c then is_att = false end
	end
	local attack = is_att and 0.78 or 0.25
	local spell = 1 - attack
	local ranged = hero and NPC.IsRanged(hero)
	local surv = ui.survivability ~= nil and ui.survivability:Get() == true
	local w = {
		damage = 0.35 + 1.15 * attack, attack_speed = 0.35 + 1.15 * attack,
		lifesteal = (surv and 0.45 or 0.30) + attack * 0.95,
		attack_range = ranged and 0.35 + 1.1 * attack or 0,
		spell_amp = 0.35 + 1.18 * spell, cdr = 0.45 + 1.05 * spell, cast_range = 0.28 + 0.78 * spell,
		spell_lifesteal = (surv and 0.45 or 0.30) + spell * 0.95,
		mana = 0.40 + 0.50 * spell, mana_regen = 0.40 + 0.50 * spell,
		hp = surv and 1.08 or 0.80, armor = surv and 0.98 or 0.80, magic_res = surv and 0.98 or 0.78,
		hp_regen = surv and 0.85 or 0.60, evasion = 0.85, status_res = 0.82, ms = 0.65,
		str = surv and 0.88 or 0.72, agi = 0.78, int = 0.76,
	}
	local primary = hero and ATTRIBUTE[Hero.GetPrimaryAttribute(hero)]
	if primary then w[primary] = math.max(w[primary], 1.2) else w.str, w.agi, w.int = 1, 1, 1 end
	w.all = (w.str + w.agi + w.int) / 3
	return {w = w, effect = {a = 0.4 + attack, s = 0.4 + spell, n = 1}, surv = surv, attacker = is_att}
end

local function strip_dc(name)
	return (name:gsub("_dc$", ""))
end

-- weight of an augment on this ability; nil when it isn't one of ours
local function ability_factor(ability)
	local hero = Heroes.GetLocal()
	if not hero then return nil end
	local key = hero_key()
	local short = strip_dc(ability)
	if short:sub(1, #key + 1) ~= key .. "_" then return nil end
	for i, stem in ipairs(plan().abilities) do
		if short:find(stem, 1, true) then return i == 1 and 1.6 or 1.2, i == 1 end
	end
	for i = 0, 23 do
		local a = NPC.GetAbilityByIndex(hero, i)
		if a and strip_dc(Ability.GetName(a)) == short then
			if Ability.IsUltimate(a) then return 1.1, false end
			-- the game rolls innate augments at half weight
			if Ability.IsInnate(a) then return 0.5, false end
			return Ability.GetLevel(a) > 0 and 0.9 or 0.6, false
		end
	end
	return 0.6, false
end
--#endregion

scope.B = B
scope.hero_key = hero_key
scope.plan = plan
scope.strip_dc = strip_dc
scope.ability_factor = ability_factor
scope.title_case = title_case
scope.hero_profile = hero_profile
scope.is_caster = is_caster
end
