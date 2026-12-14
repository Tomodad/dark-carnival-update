return function(scope)
local shared, utf8_lo, j_decode, ui = scope.shared, scope.utf8_lo, scope.j_decode, scope.ui
local get_tg_key, get_base_url, get_steam_info, ACH = scope.get_tg_key, scope.get_base_url, scope.get_steam_info, scope.ACH
local post_json, trim, DC_VERSION = scope.post_json, scope.trim, scope.DC_VERSION

--#region Match Telemetry & TG Logger
local GS = (Enum and Enum.GameState) or {}
local STATE_IN_PROGRESS = GS.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS or 5
local STATE_POST_GAME = GS.DOTA_GAMERULES_STATE_POST_GAME or 6

local match = {
	active = false,
	saw_in_progress = false,
	logged = false,
	sent_mid = nil,
	match_id = 0,
	start_gt = nil,
	start_wall = nil,
	max_dota_time = 0,
	max_play_time = 0,
	post_seen_at = nil,
	pending_post = nil,
	hero = "",
	diff = 0,
	diff_hud = false,
	stage = "",
	hurt_dmg = 0,
	tp_dmg = 0,
	healing = 0,
	kills = 0,
	lasthits = 0,
	deaths = 0,
	real_deaths = 0,
	was_alive = nil,
	was_post_game = false,
	assists = 0,
	networth = 0,
	teammates = {},
	next_snap = 0,
	next_post_scan = 0,
	next_aura_scan = 0,
	want_hurt = false,
	local_hero = nil,
	in_game_outcome = nil,
	lobby_outcome = nil,
	lobby_outcome_mid = "",
	gr_ent = nil,
	-- Phase 6: Death diagnostics & squad aura telemetry
	in_hurt = {},
	death_stage = "",
	death_cause = {},
	unused_saves = {},
	death_log = {},
	team_auras = {},
	-- v4.0 Phase 0: Per-boss DPS / Dodge telemetry
	boss_cur = nil,
	boss_stats = {},
	next_boss_tick = 0,
}

local DIAG_SAVE_ITEMS = {
	item_black_king_bar = true, item_satanic = true, item_manta = true,
	item_ghost = true, item_wind_waker = true, item_book_of_shadows = true,
	item_dc_force_boots = true, item_force_boots = true, item_crimson_guard = true,
	item_pipe = true, item_guardian_greaves = true, item_mekansm = true,
	item_glimmer_cape = true, item_lotus_orb = true, item_disperser = true,
	item_cheese = true, item_royale_with_cheese = true, item_faerie_fire = true,
	item_greater_faerie_fire = true, item_magic_wand = true, item_holy_locket = true,
	item_blade_mail = true, item_bloodstone = true, item_dark_carnival_health_potion = true,
}
local DIAG_SAVE_SPELLS = {
	"shallow_grave", "false_promise", "time_lapse", "enrage", "shadow_dance",
	"fates_edict", "press_the_attack", "frost_shield", "shadow_wave", "snakekiss",
	"reactive_tazer", "windrun", "resonant_pulse", "cold_embrace", "blade_fury",
	"blur", "guardian_angel", "battle_trance", "dissimilate",
}
local DIAG_TEAM_AURAS = {
	item_pipe = true, item_crimson_guard = true, item_vladmir = true,
	item_guardian_greaves = true, item_assault = true, item_shivas_guard = true,
	item_veil_of_discord = true, item_desolator = true, item_dc_stygian_desolator = true,
	item_ristuls_devotion = true, item_boots_of_bearing = true, item_dc_boots_of_bearing = true,
	item_wraith_pact = true, item_mekansm = true, item_lotus_orb = true,
	item_solar_crest = true, item_pavise = true, item_radiance = true,
}

local function record_incoming_hurt(data, hero)
	if not (data and data.damage and data.damage > 0) then return end
	local src_name = "?"
	if data.source and Entity.IsEntity(data.source) then
		if Entity.IsNPC(data.source) then
			local ok_u, un = pcall(NPC.GetUnitName, data.source)
			if ok_u and type(un) == "string" and un ~= "" then
				src_name = un:gsub("^npc_dota_", ""):gsub("^dark_carnival_", "")
			end
		else
			local ok_c, cn = pcall(Entity.GetClassName, data.source)
			if ok_c and type(cn) == "string" and cn ~= "" then src_name = cn end
		end
	end
	if data.ability and (not Entity.IsAbility or (pcall(Entity.IsAbility, data.ability) and Entity.IsAbility(data.ability))) then
		local ok_a, an = pcall(Ability.GetName, data.ability)
		if ok_a and type(an) == "string" and an ~= "" then
			src_name = src_name .. "/" .. an:gsub("^dark_carnival_", "")
		end
	end
	local t_now = os.clock()
	local buf = match.in_hurt
	buf[#buf + 1] = { t = t_now, src = src_name, dmg = data.damage }
	-- Keep only last 6.5s / 64 entries so memory stays bounded
	if #buf > 64 then
		local pruned = {}
		local cut = t_now - 6.5
		for i = math.max(1, #buf - 48), #buf do
			if buf[i].t >= cut then pruned[#pruned + 1] = buf[i] end
		end
		match.in_hurt = pruned
	end
end

local function scan_unused_saves(hero)
	local out = {}
	if not (hero and Entity.IsEntity(hero)) then return out end
	local ok_m, mana = pcall(NPC.GetMana, hero)
	mana = (ok_m and type(mana) == "number") and mana or 0
	local seen = {}
	for _, slot in ipairs({0, 1, 2, 3, 4, 5, 16}) do
		local it = NPC.GetItemByIndex(hero, slot)
		if it and (not Entity.IsAbility or (pcall(Entity.IsAbility, it) and Entity.IsAbility(it))) then
			local ok_n, nm = pcall(Ability.GetName, it)
			if ok_n and type(nm) == "string" and DIAG_SAVE_ITEMS[nm] and not seen[nm] then
				local ok_cd, cd = pcall(Ability.GetCooldown, it)
				local ok_mc, mc = pcall(Ability.GetManaCost, it)
				if ok_cd and (cd or 0) <= 0.1 and mana >= ((ok_mc and mc) or 0) then
					local short = nm:gsub("^item_", "")
					seen[nm] = true
					out[#out + 1] = short
				end
			end
		end
	end
	for i = 0, 15 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab and (not Entity.IsAbility or (pcall(Entity.IsAbility, ab) and Entity.IsAbility(ab))) then
			local ok_lv, lv = pcall(Ability.GetLevel, ab)
			local ok_h, hid = pcall(Ability.IsHidden, ab)
			if ok_lv and (lv or 0) > 0 and not (ok_h and hid) then
				local ok_n, nm = pcall(Ability.GetName, ab)
				if ok_n and type(nm) == "string" and nm ~= "" then
					local lo = nm:lower()
					for _, kw in ipairs(DIAG_SAVE_SPELLS) do
						if lo:find(kw, 1, true) and not seen[lo] then
							local ok_cd, cd = pcall(Ability.GetCooldown, ab)
							local ok_mc, mc = pcall(Ability.GetManaCost, ab)
							if ok_cd and (cd or 0) <= 0.1 and mana >= ((ok_mc and mc) or 0) then
								seen[lo] = true
								out[#out + 1] = lo:gsub("_dc$", "")
							end
							break
						end
					end
				end
			end
		end
	end
	table.sort(out)
	return out
end

local function capture_death_diag(hero)
	local t_now = os.clock()
	local cut = t_now - 6.0
	local by_src = {}
	for i = 1, #(match.in_hurt or {}) do
		local e = match.in_hurt[i]
		if e and e.t >= cut then
			by_src[e.src] = (by_src[e.src] or 0) + (e.dmg or 0)
		end
	end
	local rows = {}
	for k, v in pairs(by_src) do rows[#rows + 1] = { k = k, v = v } end
	table.sort(rows, function(a, b) return a.v > b.v end)
	local top3 = {}
	for i = 1, math.min(3, #rows) do
		top3[#top3 + 1] = string.format("%s:%d", rows[i].k, math.floor(rows[i].v + 0.5))
	end
	local unused = scan_unused_saves(hero)
	local stg = (shared.run_stage and shared.run_stage ~= "" and shared.run_stage) or match.stage or ""
	match.death_stage = stg
	match.death_cause = top3
	match.unused_saves = unused
	local dlog = match.death_log
	dlog[#dlog + 1] = {
		stage = stg,
		t_sec = math.floor(math.max(match.max_play_time or 0, match.max_dota_time or 0)),
		cause = top3,
		unused_saves = unused,
	}
	if #dlog > 6 then table.remove(dlog, 1) end
	Log.Write(string.format("[DC-Diag] Смерть #%d (%s) | причины=[%s] | не нажаты сейвы=[%s]",
		match.real_deaths or #dlog, stg ~= "" and stg or "?",
		#top3 > 0 and table.concat(top3, ", ") or "-",
		#unused > 0 and table.concat(unused, ", ") or "нет"))
end

local function scan_team_auras(hero)
	if not (hero and Entity.IsEntity(hero) and Heroes and Heroes.GetAll) then return end
	local ok_t, team = pcall(Entity.GetTeamNum, hero)
	if not ok_t then return end
	local ok_all, all_h = pcall(Heroes.GetAll)
	if not (ok_all and type(all_h) == "table") then return end
	local set = {}
	for _, prev in ipairs(match.team_auras or {}) do set[prev] = true end
	for _, h in ipairs(all_h) do
		if h and Entity.IsEntity(h) and not NPC.IsIllusion(h) and Entity.GetTeamNum(h) == team then
			for slot = 0, 8 do
				local it = NPC.GetItemByIndex(h, slot)
				if it and (not Entity.IsAbility or (pcall(Entity.IsAbility, it) and Entity.IsAbility(it))) then
					local ok_n, nm = pcall(Ability.GetName, it)
					if ok_n and type(nm) == "string" and DIAG_TEAM_AURAS[nm] then
						set[nm:gsub("^item_", "")] = true
					end
				end
			end
		end
	end
	local list = {}
	for k in pairs(set) do list[#list + 1] = k end
	table.sort(list)
	match.team_auras = list
end

local function reset_match()
	match.active = false
	match.want_hurt = false
	match.local_hero = nil
	match.in_game_outcome = nil
	match.lobby_outcome = nil
	match.lobby_outcome_mid = ""
	match.gr_ent = nil
	match.saw_in_progress = false
	match.logged = false
	match.match_id = 0
	match.start_gt = nil
	match.start_wall = nil
	match.max_dota_time = 0
	match.max_play_time = 0
	match.post_seen_at = nil
	match.hero = ""
	match.diff = 0
	match.diff_hud = false
	match.stage = ""
	match.hurt_dmg = 0
	match.tp_dmg = 0
	match.healing = 0
	match.kills = 0
	match.lasthits = 0
	match.deaths = 0
	match.real_deaths = 0
	match.was_alive = nil
	match.was_post_game = false
	match.assists = 0
	match.networth = 0
	match.teammates = {}
	match.next_aura_scan = 0
	match.in_hurt = {}
	match.death_stage = ""
	match.death_cause = {}
	match.unused_saves = {}
	match.death_log = {}
	match.team_auras = {}
	match.boss_cur = nil
	shared.boss_hazards = nil
	match.boss_stats = {}
	match.next_boss_tick = 0
	shared.tg_safe_leave = nil
	shared.final_boss_killed, shared.match_final_clear = nil, nil
	shared.boss_active_name,shared.stage_boss,shared.dodge_resume_at = nil,nil,nil
	shared.last_attack_t = nil
	shared.last_cast_t = nil
end

local function finalize_boss_stats(killed)
	local bc = match.boss_cur
	if not bc then return end
	match.boss_cur = nil
	shared.boss_hazards = nil
	local dur = math.max(0, os.clock() - (bc.start_t or os.clock()))
	local game_ok, game_t = pcall(GameRules.GetGameTime)
	if game_ok and bc.start_gt and game_t and game_t >= bc.start_gt then dur=game_t-bc.start_gt end
	if dur < 2.5 and not killed then return end
	local ticks = math.max(1, bc.ticks or 0)
	local dps_pct = math.floor(((bc.dps_ticks or 0) * 1000 / ticks) + 0.5) / 10
	local dodge_pct = math.floor(((bc.dodge_ticks or 0) * 1000 / ticks) + 0.5) / 10
	local move_pct = math.floor(((bc.move_ticks or 0) * 1000 / ticks) + 0.5) / 10
	local rec = {
		boss = bc.short_name,
		stage = bc.stage or "",
		is_cogliacci = bc.is_cogliacci == true,
		killed = killed == true,
		boss_kill_sec = math.floor(dur * 10 + 0.5) / 10,
		boss_dps_uptime_pct = dps_pct,
		boss_dodge_pct = dodge_pct,
		boss_dodge_count = bc.dodge_count or 0,
		boss_move_pct = move_pct,
		boss_dmg_dealt = math.floor(bc.dmg_dealt or 0),
		encounter_dmg_dealt = math.floor(bc.encounter_dmg or 0),
		add_dmg_dealt = math.floor(bc.add_dmg or 0),
		boss_hit_count = bc.hits or 0,
		boss_target_ticks = bc.target_ticks or 0,
		boss_hit_pct = bc.target_ticks and math.floor(1000*(bc.hit_ticks or 0)/bc.target_ticks+0.5)/10 or nil,
		boss_resume_count = bc.resume_count or 0,
		boss_resume_ms = bc.resume_count and math.floor(bc.resume_total*1000/bc.resume_count+0.5) or nil,
		hurt_events = bc.hurt_events or 0,
		metrics_version = 2,
		hazard_detected = bc.hazards.detected,
		hazard_missed = bc.hazards.missed,
		hazard_late = bc.hazards.late,
		hazard_ambiguous = bc.hazards.ambiguous,
		coboss = bc.coboss,
		boss_dmg_taken = math.floor(bc.dmg_taken or 0),
	}
	if #(match.boss_stats or {}) < 12 then
		match.boss_stats[#match.boss_stats + 1] = rec
	end
	local line = string.format(
		"[DC-BossStats] %s (diff=%d, killed=%s): %.1fs | DPS_uptime=%.1f%% | dodge=%.1f%% (%dx) | move=%.1f%% | dealt=%d | taken=%d",
		tostring(rec.boss), tonumber(match.diff) or 0, rec.killed and "YES" or "NO",
		rec.boss_kill_sec, rec.boss_dps_uptime_pct, rec.boss_dodge_pct, rec.boss_dodge_count,
		rec.boss_move_pct, rec.boss_dmg_dealt, rec.boss_dmg_taken
	)
	line = line .. string.format(" | threats=%d missed=%d late=%d ambiguous=%d",
		rec.hazard_detected,rec.hazard_missed,rec.hazard_late,rec.hazard_ambiguous)
	line = line .. string.format(" | boss_hits=%d adds=%d total=%d hit_pct=%s resume_ms=%s n=%d hurt_events=%d",
		rec.boss_hit_count,rec.add_dmg_dealt,rec.encounter_dmg_dealt,tostring(rec.boss_hit_pct or "-"),
		tostring(rec.boss_resume_ms or "-"),rec.boss_resume_count,rec.hurt_events)
	if Log and Log.Write then Log.Write(line) end
	if shared.push_log then pcall(shared.push_log, line) end
end

local function boss_stats_tick(hero, t)
	if t < (match.next_boss_tick or 0) then return end
	match.next_boss_tick = t + 0.10
	local bname = shared.boss_active_name
	local in_airlock = shared.in_airlock == true
	local bkilled = shared.boss_killed == true
	if (not bname) or in_airlock or bkilled then
		local bc = match.boss_cur
	if bc then
			if bkilled or in_airlock then
				finalize_boss_stats(bkilled)
			elseif t - (bc.last_seen_t or t) >= 2.5 then
				finalize_boss_stats(false)
			end
		end
		return
	end
	local short_bn = tostring(bname):gsub("^npc_dota_", ""):gsub("^dark_carnival_", "")
	local bc = match.boss_cur
	local stage=tostring(match.stage or shared.run_stage or "")
	if bc and (bc.stage~=stage or (bc.raw_name~=bname and not (shared.is_stage_boss
		and shared.is_stage_boss(nil,bc.raw_name) and shared.is_stage_boss(nil,bname)))) then
		finalize_boss_stats(false)
		bc = nil
	end
	if not bc then
		local low = short_bn:lower()
		local gt_ok,start_gt=pcall(GameRules.GetGameTime)
		bc = {
			raw_name = bname,
			start_gt = gt_ok and start_gt or nil,
			last_resume = shared.dodge_resume_at,
			short_name = short_bn,
			stage = tostring(match.stage or shared.run_stage or ""),
			is_cogliacci = low:find("cogliacci", 1, true) ~= nil,
			start_t = t,
			last_seen_t = t,
			ticks = 0,
			dps_ticks = 0,
			dodge_ticks = 0,
			move_ticks = 0,
			dodge_count = 0,
			was_dodging = false,
			dmg_dealt = 0,
			dmg_taken = 0,
		}
		match.boss_cur = bc
		bc.hazards={detected=0,missed=0,late=0,ambiguous=0}
		shared.boss_hazards=bc.hazards
	end
	bc.last_seen_t = t
	if bc.raw_name~=bname then bc.coboss=short_bn end
	if not (hero and Entity.IsEntity(hero) and Entity.IsAlive(hero)) then
		bc.last_resume=shared.dodge_resume_at
		bc.last_hit_gt=nil
		return
	end
	bc.ticks = bc.ticks + 1
	local task = shared.cur_task
	local is_dodge = (task == "dodge" or task == "dc_dodge")
	if is_dodge then
		bc.dodge_ticks = bc.dodge_ticks + 1
		if not bc.was_dodging then bc.dodge_count = bc.dodge_count + 1 end
	end
	bc.was_dodging = is_dodge
	local ok_gt, gt = pcall(GameRules.GetGameTime)
	gt = (ok_gt and type(gt) == "number") and gt or 0
	-- Sample recent basic hits while the current stage boss is vulnerable.
	-- Separate from animation uptime, which can include adds and spells.
	local enemy=shared.stage_boss
	if enemy and Entity.IsEntity(enemy) and Entity.IsAlive(enemy) and not Entity.IsDormant(enemy)
		and not NPC.HasState(enemy,Enum.ModifierState.MODIFIER_STATE_INVULNERABLE) then
		bc.target_ticks=(bc.target_ticks or 0)+1
		if bc.last_hit_gt and gt>=bc.last_hit_gt and gt-bc.last_hit_gt<=0.45 then
			bc.hit_ticks=(bc.hit_ticks or 0)+1
		end
	end
	local is_atk = (NPC.IsAttacking and NPC.IsAttacking(hero)) or (shared.last_attack_t and gt - shared.last_attack_t <= 0.45)
	local is_cast = (NPC.IsChannellingAbility and NPC.IsChannellingAbility(hero)) or (shared.last_cast_t and gt - shared.last_cast_t <= 0.35)
	if is_atk or is_cast then
		bc.dps_ticks = bc.dps_ticks + 1
	elseif (not is_dodge) and NPC.IsRunning and NPC.IsRunning(hero) then
		bc.move_ticks = bc.move_ticks + 1
	end
end

local function read_dota_duration()
	if GameRules and GameRules.GetDOTATime then
		local ok, dt = pcall(GameRules.GetDOTATime, false, false)
		if ok and type(dt) == "number" and dt > 0 then return dt end
	end
	if GameRules and GameRules.GetGameTime then
		local ok_g, gt = pcall(GameRules.GetGameTime)
		if ok_g and type(gt) == "number" and gt > 0 then
			local st = 0
			if GameRules.GetGameStartTime then
				local ok_s, gst = pcall(GameRules.GetGameStartTime)
				if ok_s and type(gst) == "number" and gst > 0 and gst < gt then st = gst end
			end
			if st > 0 then return gt - st end
			return gt
		end
	end
	return 0
end

local function parse_mmss(txt)
	if type(txt) ~= "string" then return nil end
	local clean = txt:gsub("<[^>]+>", ""):match("^%s*(.-)%s*$") or ""
	local h, m, s = clean:match("^(%d+):(%d%d):(%d%d)$")
	if h then return tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(s) end
	local m2, s2 = clean:match("^(%d+):(%d%d)$")
	if m2 then return tonumber(m2) * 60 + tonumber(s2) end
	return nil
end

local function parse_int_label(txt)
	if type(txt) ~= "string" then return nil end
	-- Strip HTML tags, ASCII spaces, commas, NBSP (\194\160), thin space (\226\128\137), narrow NBSP (\226\128\175)
	local s = txt:gsub("<[^>]+>", ""):gsub("\194\160", ""):gsub("\226\128\137", ""):gsub("\226\128\175", ""):gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" then return nil end
	local lo = utf8_lo(s)
	-- Compact suffixes: "1.4M", "519.8k", "2,1 млн", "519.8 тыс."
	local num_s, suf = lo:match("^([%d%.,]+)%s*([a-z\208\209].*)$")
	if num_s and suf then
		local v = tonumber((num_s:gsub(",", ".")))
		if v then
			if suf:find("^m") or suf:find("млн", 1, true) then return math.floor(v * 1000000 + 0.5) end
			if suf:find("^k") or suf:find("тыс", 1, true) then return math.floor(v * 1000 + 0.5) end
		end
	end
	-- Handle dot-grouped thousands (e.g. "1.234.567") as well as space/comma-grouped integers
	local clean = s:gsub("[%s,]", "")
	if clean:match("^%d+%.%d%d%d$") or clean:match("^%d+%.%d%d%d%.%d%d%d$") then
		clean = clean:gsub("%.", "")
	end
	return tonumber(clean:match("^(%d+)$"))
end

-- Dota 2 internal hero_key -> displayed English name when they differ (used for matching PostGameHeroCard.HeroName)
local HERO_DISPLAY_ALIASES = {
	shredder = "timbersaw",
	windrunner = "windranger",
	nevermore = "shadow fiend",
	zuus = "zeus",
	rattletrap = "clockwerk",
	necrolyte = "necrophos",
	wisp = "io",
	obsidian_destroyer = "outworld destroyer",
	queenofpain = "queen of pain",
	doom_bringer = "doom",
	furion = "nature's prophet",
	life_stealer = "lifestealer",
	skeleton_king = "wraith king",
	magnataur = "magnus",
	treant = "treant protector",
	centaur = "centaur warrunner",
	abyssal_underlord = "underlord",
	vengefulspirit = "vengeful spirit",
	antimage = "anti-mage",
	bex_bogg = "bex & bogg",
	bex = "bex & bogg",
	ringmaster = "ringmaster",
	dawnbreaker = "dawnbreaker",
}

local function parse_lobby_outcome(raw_or_tbl)
	local tbl = type(raw_or_tbl) == "table" and raw_or_tbl or (type(raw_or_tbl) == "string" and j_decode(raw_or_tbl) or nil)
	local mo, mid = nil, ""
	if tbl then
		mo = tbl.match_outcome
		if tbl.match_id and tostring(tbl.match_id) ~= "0" then mid = tostring(tbl.match_id) end
	elseif type(raw_or_tbl) == "string" then
		mo = raw_or_tbl:match('"match_outcome"%s*:%s*"([^"]+)"') or tonumber(raw_or_tbl:match('"match_outcome"%s*:%s*(%d+)'))
		mid = raw_or_tbl:match('"match_id"%s*:%s*"?(%d+)"?') or ""
	end
	local out = nil
	mo = tonumber(mo) or mo
	if mo == 2 or (type(mo) == "string" and mo:find("RadVictory", 1, true)) then
		out = "win"
	elseif mo == 3 or (type(mo) == "string" and mo:find("DireVictory", 1, true)) then
		out = "loss"
	end
	return out, mid
end

-- Reads authoritative match outcome directly from Dota 2 engine / GC / in-game DOTAGameEnd HUD:
--   1) CSODOTALobby.match_outcome (RadVictory=win, DireVictory=loss)
--   2) CDOTAGamerulesProxy m_nGameWinner (2=Radiant/Players win, 3=Dire/Enemies loss)
--   3) DotaHud DOTAGameEnd (.RadiantWin / .DireWin & #DarkCarnivalVictoryLabel / #DarkCarnivalDefeatLabel)
local function read_engine_outcome(allow_hud_end)
	local function pcall1(fn, ...) local ok, r = pcall(fn, ...); return ok and r or nil end
	-- 1) Live CSODOTALobby JSON from GameRules
	if GameRules and GameRules.GetLobbyObjectJson then
		local ok_l, raw_l = pcall(GameRules.GetLobbyObjectJson)
		if ok_l and type(raw_l) == "string" and raw_l ~= "" then
			local lout, lmid = parse_lobby_outcome(raw_l)
			if lout then
				local cur_mid = (match.match_id and match.match_id ~= 0) and tostring(match.match_id) or ""
				if cur_mid == "" or lmid == "" or lmid == "0" or lmid == cur_mid then
					return lout, "LobbyJSON"
				end
			end
		end
	end
	-- 2) Live CDOTAGamerulesProxy entity m_nGameWinner (2 = Radiant win, 3 = Dire win)
	if Engine and Engine.IsInGame and Engine.IsInGame() and Entity and Entity.GetField then
		local gr = match.gr_ent
		if not (gr and Entities and Entities.Contains and Entities.Contains(gr)) then
			gr = nil
			if Entities and Entities.GetAll then
				local ok_e, ents = pcall(Entities.GetAll)
				if ok_e and type(ents) == "table" then
					for _, e in ipairs(ents) do
						local cn = pcall1(Entity.GetClassName, e)
						if cn == "CDOTAGamerulesProxy" then gr = e; match.gr_ent = e; break end
					end
				end
			end
		end
		if gr then
			for _, fld in ipairs({"m_pGameRules.m_nGameWinner", "m_nGameWinner"}) do
				local ok_w, w = pcall(Entity.GetField, gr, fld, false)
				if ok_w and type(w) == "number" then
					if w == 2 then return "win", "GameRulesWinner"
					elseif w == 3 then return "loss", "GameRulesWinner" end
				end
			end
		end
	end
	-- 3) In-game DOTAGameEnd panel inside DotaHud (verified from dota_hud_game_end_dark_carnival.vcss_c:
	--    .RadiantWin = Victory, .DireWin = Defeat, .ShowVictory = active)
	if allow_hud_end and Panorama and Panorama.GetPanelByName then
		local hud = pcall1(Panorama.GetPanelByName, "DotaHud", false)
		if hud then
			local win_c = pcall1(hud.FindChildTraverse, hud, "DarkCarnivalWinContainer")
			local ge = win_c and pcall1(win_c.GetParent, win_c) or pcall1(hud.FindChildTraverse, hud, "GameEndContainer")
			if ge and pcall1(ge.IsValid, ge) then
				local active = pcall1(ge.HasClass, ge, "ShowVictory") == true or pcall1(ge.IsVisible, ge) == true
				if active then
					if pcall1(ge.HasClass, ge, "RadiantWin") then return "win", "HudGameEndClass" end
					if pcall1(ge.HasClass, ge, "DireWin") then return "loss", "HudGameEndClass" end
					if win_c and pcall1(win_c.IsValid, win_c) then
						local vl = pcall1(win_c.FindChildTraverse, win_c, "DarkCarnivalVictoryLabel")
						local dl = pcall1(win_c.FindChildTraverse, win_c, "DarkCarnivalDefeatLabel")
						local v_vis = vl and pcall1(vl.IsValid, vl) and pcall1(vl.IsVisible, vl) == true
						local d_vis = dl and pcall1(dl.IsValid, dl) and pcall1(dl.IsVisible, dl) == true
						if v_vis and not d_vis then return "win", "HudGameEndLabel" end
						if d_vis and not v_vis then return "loss", "HudGameEndLabel" end
					end
				end
			end
		end
	end
	return nil, nil
end

-- Reads post-game Victory/Defeat, Duration, Difficulty, Damage, BossDamage, Healing, Kills, Deaths & Gold
-- using Valve's exact verified Panorama layouts:
--   * DotaHud -> DOTAGameEnd (.RadiantWin / .DireWin, #DarkCarnivalWinContainer)
--   * DotaDashboard -> DOTAPostGameDarkCarnival (.Victory / .Defeat, .Outcome, .GameDuration, #AscensionBadge,
--     .MatchIDValue, .HeroCards -> .PostGameHeroCard [.LocalPlayer / #PlayerName / .HeroName] -> #DamageStat,
--     #KillsStat, #BossDamageStat, #HealingStat, #GoldEarnedStat, .HeroStat.Deaths)
--   * DotaDashboard -> #DarkCarnivalProgressScreen (.DidWin / .DidLose)
local function read_post_game_ui(want_hero, want_persona, want_match_id, expect_diff, expect_dur)
	local info = {
		outcome = nil, dmg = 0, boss_dmg = 0, heal = 0, dur = 0, diff = 0,
		kills = 0, deaths = 0, gold = 0,
		has_dmg = false, has_heal = false, has_kills = false, has_deaths = false, has_gold = false,
		has_col = false, has_dc_pg = false, pg_mid = nil, last_stage = nil,
	}
	if not (Panorama and Panorama.GetPanelByName) then return info end
	local function pcall1(fn, ...) local ok, r = pcall(fn, ...); return ok and r or nil end

	local hero_raw = tostring(want_hero or match.hero or ""):lower()
	local hero_key = hero_raw:gsub("^npc_dota_hero_", "")
	local hero_short = hero_key:gsub("_", " ")
	local hero_lo = utf8_lo(hero_short)
	local hero_alias = HERO_DISPLAY_ALIASES[hero_key] or nil
	local pers_lo = utf8_lo(tostring(want_persona or ""))
	local want_mid_s = (want_match_id and tonumber(want_match_id) and tonumber(want_match_id) > 0) and tostring(want_match_id) or nil

	local function diff_from_text(lt)
		if lt:find("клоун", 1, true) or lt == "clown" then return 1 end
		if lt:find("джокер", 1, true) or lt == "joker" then return 2 end
		if lt:find("шут", 1, true) or lt == "jester" then return 3 end
		if lt:find("арлекин", 1, true) or lt:find("harlequin", 1, true) then return 4 end
		if lt:find("король кукол", 1, true) or lt:find("король марионет", 1, true) or lt:find("puppet king", 1, true) then return 5 end
		if lt:find("безум", 1, true) or lt:find("insanity", 1, true) then return 6 end
		return 0
	end

	local function panel_has_area(p)
		if not p or not p.GetBounds then return true end
		local ok_b, b = pcall(p.GetBounds, p)
		if not (ok_b and b) then return true end
		return (b.w or 0) >= 8 and (b.h or 0) >= 8
	end

	local function panel_fully_visible(p)
		local cur = p
		for _ = 1, 16 do
			if not cur then break end
			if not pcall1(cur.IsValid, cur) or pcall1(cur.IsVisible, cur) == false then return false end
			local pt = pcall1(cur.GetPanelType, cur)
			if pt == "DOTADashboard" or pt == "DOTAHud" then break end
			cur = pcall1(cur.GetParent, cur)
		end
		return panel_has_area(p)
	end

	local function find_by_class(root, cls_name, max_depth)
		local out = nil
		local seen = {}
		local function rec(p, d)
			if out or not p or d > (max_depth or 8) or seen[p] then return end
			seen[p] = true
			if not pcall1(p.IsValid, p) or pcall1(p.IsVisible, p) == false then return end
			if pcall1(p.HasClass, p, cls_name) then out = p; return end
			local n = pcall1(p.GetChildCount, p) or 0
			for i = 0, n - 1 do
				local ch = pcall1(p.GetChild, p, i)
				if ch then rec(ch, d + 1); if out then return end end
			end
		end
		rec(root, 0)
		return out
	end

	local function collect_by_class(root, cls_name, max_depth)
		local out = {}
		local seen = {}
		local function rec(p, d)
			if not p or d > (max_depth or 8) or seen[p] then return end
			seen[p] = true
			if not pcall1(p.IsValid, p) or pcall1(p.IsVisible, p) == false then return end
			if pcall1(p.HasClass, p, cls_name) then
				out[#out + 1] = p
				return
			end
			local n = pcall1(p.GetChildCount, p) or 0
			for i = 0, n - 1 do
				local ch = pcall1(p.GetChild, p, i)
				if ch then rec(ch, d + 1) end
			end
		end
		rec(root, 0)
		return out
	end

	local function first_label_text(root, max_depth)
		if not root then return "" end
		if pcall1(root.GetPanelType, root) == "Label" then
			return tostring(pcall1(root.GetText, root) or "")
		end
		local res = ""
		local function rec(p, d)
			if res ~= "" or not p or d > (max_depth or 4) then return end
			if not pcall1(p.IsValid, p) or pcall1(p.IsVisible, p) == false then return end
			if pcall1(p.GetPanelType, p) == "Label" then
				local t = pcall1(p.GetText, p)
				if type(t) == "string" and t:match("%S") then res = t; return end
			end
			local n = pcall1(p.GetChildCount, p) or 0
			for i = 0, n - 1 do
				local ch = pcall1(p.GetChild, p, i)
				if ch then rec(ch, d + 1); if res ~= "" then return end end
			end
		end
		rec(root, 0)
		return res
	end

	local function hero_text_matches(lt)
		if lt == "" or hero_lo == "" then return false end
		local strip = lt:gsub("^%(%d+%)%s*", ""):gsub("^%d+%s+", "")
		if lt == hero_lo or strip == hero_lo then return true end
		if hero_alias and (lt == hero_alias or strip == hero_alias) then return true end
		return false
	end

	-- Parse stats directly from a verified Valve .PostGameHeroCard panel
	local function parse_hero_card(card)
		local parsed_any = false
		-- 1) Primary: exact Valve .HeroStat rows (IDs: DamageStat, KillsStat, BossDamageStat, HealingStat, GoldEarnedStat;
		--    classes: Damage, Kills, BossDamage, Healing, GoldEarned, Deaths, DamageTaken)
		local stat_rows = collect_by_class(card, "HeroStat", 6)
		for _, row in ipairs(stat_rows) do
			local rid = (pcall1(row.GetID, row) or ""):lower()
			local val_p = find_by_class(row, "HeroStatValue", 3)
			local val = val_p and parse_int_label(first_label_text(val_p, 2)) or nil
			if val ~= nil then
				if rid == "damagestat" or (pcall1(row.HasClass, row, "Damage") and not pcall1(row.HasClass, row, "BossDamage") and not pcall1(row.HasClass, row, "DamageTaken")) then
					info.dmg = val; info.has_dmg = true; parsed_any = true
				elseif rid == "bossdamagestat" or pcall1(row.HasClass, row, "BossDamage") then
					info.boss_dmg = val; parsed_any = true
				elseif rid == "killsstat" or pcall1(row.HasClass, row, "Kills") then
					info.kills = val; info.has_kills = true; parsed_any = true
				elseif rid == "healingstat" or pcall1(row.HasClass, row, "Healing") then
					info.heal = val; info.has_heal = true; parsed_any = true
				elseif rid == "goldearnedstat" or pcall1(row.HasClass, row, "GoldEarned") then
					info.gold = val; info.has_gold = true; parsed_any = true
				elseif rid == "deathsstat" or pcall1(row.HasClass, row, "Deaths") then
					info.deaths = val; info.has_deaths = true; parsed_any = true
				end
			end
		end
		-- 2) Secondary fallback: adjacent Label key -> value pairs inside card (in case Valve renames a class/ID)
		if not parsed_any then
			local labels, cseen = {}, {}
			local function cw(p, d)
				if not p or d > 10 or cseen[p] or #labels > 140 then return end
				cseen[p] = true
				if not pcall1(p.IsValid, p) or pcall1(p.IsVisible, p) == false then return end
				if pcall1(p.GetPanelType, p) == "Label" then
					local t = pcall1(p.GetText, p)
					if type(t) == "string" then
						local clean = t:gsub("<[^>]+>", ""):match("^%s*(.-)%s*$") or ""
						if clean ~= "" then labels[#labels + 1] = {txt = clean, lo = utf8_lo(clean)} end
					end
				end
				local n = pcall1(p.GetChildCount, p) or 0
				for i = 0, n - 1 do
					local ch = pcall1(p.GetChild, p, i)
					if ch then cw(ch, d + 1) end
				end
			end
			cw(card, 0)
			local function apply_kv(lo, val)
				if val == nil then return end
				if lo == "урон" or lo == "damage" or lo == "total damage" or lo == "общий урон" or lo == "нанесённый урон" or lo == "damage dealt" then
					info.dmg = val; info.has_dmg = true; parsed_any = true
				elseif lo == "урон боссам" or lo == "boss damage" then
					info.boss_dmg = val; parsed_any = true
				elseif lo == "лечение" or lo == "healing" or lo == "healed" or lo == "исцеление" then
					info.heal = val; info.has_heal = true; parsed_any = true
				elseif lo == "убийства" or lo == "kills" or lo == "убито" then
					info.kills = val; info.has_kills = true; parsed_any = true
				elseif lo == "смерти" or lo == "deaths" then
					info.deaths = val; info.has_deaths = true; parsed_any = true
				elseif lo == "золото" or lo == "gold" or lo == "gold earned" or lo == "net worth" or lo == "общая ценность" then
					info.gold = val; info.has_gold = true; parsed_any = true
				end
			end
			for i, lbl in ipairs(labels) do
				local k_part, v_part = lbl.txt:match("^([^:]+):%s*(.+)$")
				if k_part and v_part then
					apply_kv(utf8_lo(k_part:match("^%s*(.-)%s*$") or ""), parse_int_label(v_part))
				end
				local next_lbl = labels[i + 1]
				if next_lbl then
					local nval = parse_int_label(next_lbl.txt)
					if nval ~= nil then apply_kv(lbl.lo, nval) end
				end
			end
		end
		if parsed_any then
			info.has_col = true
			info.has_dc_pg = true
		end
	end

	-- A) Check DotaDashboard -> DOTAPostGameDarkCarnival (direct targeted lookup, zero MAX_NODES cutoff!)
	local dash = pcall1(Panorama.GetPanelByName, "DotaDashboard", false)
	if dash and pcall1(dash.IsValid, dash) then
		local pg_root = nil
		-- Fast path 1: find unique Dark Carnival post-game anchors and walk up to DOTAPostGameDarkCarnival
		for _, anchor_id in ipairs({"HeroCards", "LeaveMatchButton", "AscensionBadge"}) do
			local anc = pcall1(dash.FindChildTraverse, dash, anchor_id)
			if anc and pcall1(anc.IsValid, anc) then
				local cur = anc
				for _ = 1, 10 do
					if not cur then break end
					local pt = pcall1(cur.GetPanelType, cur) or ""
					if pt == "DOTAPostGameDarkCarnival" or pcall1(cur.HasClass, cur, "PostGameContents") then
						local cand = (pt == "DOTAPostGameDarkCarnival") and cur or (pcall1(cur.GetParent, cur) or cur)
						if panel_fully_visible(cand) then pg_root = cand; break end
					end
					cur = pcall1(cur.GetParent, cur)
				end
				if pg_root then break end
			end
		end
		-- Fast path 2: scan DashboardPages immediate children for a visible DOTAPostGameDarkCarnival
		if not pg_root then
			local pages = pcall1(dash.FindChildTraverse, dash, "DashboardPages")
			if pages and pcall1(pages.IsValid, pages) then
				local function find_pg(p, d)
					if pg_root or not p or d > 5 then return end
					if not pcall1(p.IsValid, p) or pcall1(p.IsVisible, p) == false then return end
					if pcall1(p.GetPanelType, p) == "DOTAPostGameDarkCarnival" and panel_fully_visible(p) then
						pg_root = p; return
					end
					local n = pcall1(p.GetChildCount, p) or 0
					for i = 0, n - 1 do
						local ch = pcall1(p.GetChild, p, i)
						if ch then find_pg(ch, d + 1); if pg_root then return end end
					end
				end
				find_pg(pages, 0)
			end
		end

		if pg_root then
			info.has_dc_pg = true
			-- 1) Outcome ONLY from pg_root itself and .OutcomeContainer (NEVER from .PostGameRoundRow.Defeat!)
			if pcall1(pg_root.HasClass, pg_root, "Victory") then
				info.outcome = "win"
			elseif pcall1(pg_root.HasClass, pg_root, "Defeat") then
				info.outcome = "loss"
			end
			if not info.outcome then
				local oc = find_by_class(pg_root, "OutcomeContainer", 6)
				local ol = oc and find_by_class(oc, "Outcome", 3) or nil
				local otxt = ol and utf8_lo(first_label_text(ol, 2):gsub("<[^>]+>", ""):match("^%s*(.-)%s*$") or "") or ""
				if otxt:find("^victory") or otxt:find("^побед") then
					info.outcome = "win"
				elseif otxt:find("^defeat") or otxt:find("^пораж") then
					info.outcome = "loss"
				end
			end

			-- 2) Exact Match ID from .MatchIDValue (works in RU "Игра №" and EN "Match ID:")
			local mid_p = find_by_class(pg_root, "MatchIDValue", 7)
			if mid_p then
				local mt = first_label_text(mid_p, 2)
				local mm = mt:match("(%d%d%d%d%d%d%d%d%d+)")
				if mm then info.pg_mid = mm end
			end

			-- 3) Exact Duration from .GameDuration -> .GameValue
			local dur_c = find_by_class(pg_root, "GameDuration", 6)
			if dur_c then
				local gv = find_by_class(dur_c, "GameValue", 3)
				local sec = gv and parse_mmss(first_label_text(gv, 2)) or nil
				if sec and sec >= 30 and sec <= 14400 then info.dur = sec end
			end

			-- 4) Exact Difficulty from .GameAscension / #AscensionBadge (.AscensionValue = 1..6, .AscensionLabel)
			local asc = pcall1(pg_root.FindChildTraverse, pg_root, "AscensionBadge") or find_by_class(pg_root, "GameAscension", 6)
			if asc then
				local av = find_by_class(asc, "AscensionValue", 3)
				local av_n = av and parse_int_label(first_label_text(av, 2)) or nil
				if av_n and av_n >= 1 and av_n <= 6 then
					info.diff = av_n
				else
					local al = find_by_class(asc, "AscensionLabel", 3)
					local d_t = al and diff_from_text(utf8_lo(first_label_text(al, 2))) or 0
					if d_t > 0 then info.diff = d_t end
				end
			end

			-- 5) Optional last stage name from .RoundRows -> last .PostGameRoundRow -> .EncounterName
			local rrows = collect_by_class(pg_root, "PostGameRoundRow", 7)
			if #rrows > 0 then
				local last_r = rrows[#rrows]
				local en_p = find_by_class(last_r, "EncounterName", 3)
				local en_t = en_p and (first_label_text(en_p, 2):gsub("<[^>]+>", ""):match("^%s*(.-)%s*$") or "") or ""
				if en_t ~= "" then info.last_stage = en_t end
			end

			-- 6) Find OUR .PostGameHeroCard via .LocalPlayer -> #PlayerName -> .HeroName
			local cards = collect_by_class(pg_root, "PostGameHeroCard", 6)
			local best_card, best_score = nil, -1
			for _, card in ipairs(cards) do
				local score = 0
				if pcall1(card.HasClass, card, "LocalPlayer") or find_by_class(card, "LocalPlayer", 3) ~= nil then
					score = score + 100
				end
				local pn_p = pcall1(card.FindChildTraverse, card, "PlayerName") or find_by_class(card, "HeroCardPlayerName", 4)
				if pn_p and pers_lo ~= "" then
					local pn_lo = utf8_lo(first_label_text(pn_p, 3):gsub("<[^>]+>", ""):match("^%s*(.-)%s*$") or "")
					if pn_lo ~= "" and (pn_lo == pers_lo or (#pers_lo >= 3 and pn_lo:find(pers_lo, 1, true) ~= nil)) then
						score = score + 60
					end
				end
				local hn_p = find_by_class(card, "HeroName", 4)
				if hn_p then
					local hn_lo = utf8_lo(first_label_text(hn_p, 2):gsub("<[^>]+>", ""):match("^%s*(.-)%s*$") or "")
					if hero_text_matches(hn_lo) then score = score + 40 end
				end
				if score > best_score then
					best_score = score
					best_card = card
				end
			end
			if best_card and (best_score > 0 or #cards == 1) then
				parse_hero_card(best_card)
			end
		end

		-- B) Also check #DarkCarnivalProgressScreen (.DidWin / .DidLose) if outcome is still unknown
		if not info.outcome then
			local pm = pcall1(dash.FindChildTraverse, dash, "DarkCarnivalProgressMain")
			if pm and panel_fully_visible(pm) then
				local cur = pm
				for _ = 1, 4 do
					if not cur then break end
					if pcall1(cur.HasClass, cur, "DidWin") then info.outcome = "win"; info.has_dc_pg = true; break end
					if pcall1(cur.HasClass, cur, "DidLose") then info.outcome = "loss"; info.has_dc_pg = true; break end
					cur = pcall1(cur.GetParent, cur)
				end
			end
		end
	end

	info.dc_result = info.outcome
	-- C) Check in-game DotaHud DOTAGameEnd (.RadiantWin / .DireWin) if outcome is still unknown
	if not info.outcome then
		local eng_o = read_engine_outcome(true)
		if eng_o then info.outcome = eng_o end
	end

	local empty = {
		outcome = nil, dmg = 0, boss_dmg = 0, heal = 0, dur = 0, diff = 0,
		kills = 0, deaths = 0, gold = 0,
		has_dmg = false, has_heal = false, has_kills = false, has_deaths = false, has_gold = false,
		has_col = false, has_dc_pg = false, pg_mid = info.pg_mid, last_stage = nil,
	}
	-- Anti-fake / stale post-game rejection:
	-- 1) Wrong Match ID
	if want_mid_s and info.pg_mid and info.pg_mid ~= want_mid_s then
		return empty
	end
	local mid_exact = (want_mid_s ~= nil and info.pg_mid ~= nil and info.pg_mid == want_mid_s)
	-- 2) Different difficulty than this match's HUD-confirmed difficulty (skip when Match ID is an exact match!)
	if not mid_exact and expect_diff and expect_diff > 0 and info.diff > 0 and info.diff ~= expect_diff then
		return empty
	end
	-- 3) Completely different duration (>40% and >4min mismatch) = stale previous post-game tab in DotaDashboard
	--    CRITICAL: NEVER reject an exact Match ID match based on duration (e.g. mid-game script reload or airlock pauses)!
	if not mid_exact and expect_dur and expect_dur > 90 and info.dur > 0 and math.abs(info.dur - expect_dur) > math.max(240, expect_dur * 0.40) then
		return empty
	end
	if not info.has_dc_pg and not info.has_col and info.dmg == 0 and info.dur == 0 and info.kills == 0 then
		info.diff = 0
	end
	return info
end

local function send_match_log(outcome, pg_info, snap_override)
	local snap = snap_override or match
	if not snap_override and match.logged then return end
	if not ui.log_matches:Get() then return end
	local key = get_tg_key()
	if key == "" or get_base_url() == "" then return end

	local mid = (snap.match_id and snap.match_id ~= 0) and tostring(snap.match_id) or ("local_" .. tostring(os.time()))
	if match.sent_mid == mid then return end
	match.logged = true
	match.sent_mid = mid

	local pg = type(pg_info) == "table" and pg_info or {}
	local dur = (pg.dur and pg.dur > 0) and pg.dur or 0
	if dur <= 0 then
		-- Always prefer the true server match clock (max_dota_time) over max_play_time,
		-- because max_play_time resets to 0 if the script was reloaded mid-match!
		dur = math.max(snap.max_dota_time or 0, snap.max_play_time or 0, read_dota_duration())
	end
	if dur <= 0 and snap.start_gt and GameRules and GameRules.GetGameTime then
		local ok_g, gt = pcall(GameRules.GetGameTime)
		if ok_g and type(gt) == "number" and gt > snap.start_gt then dur = gt - snap.start_gt end
	end
	if dur <= 0 and snap.start_wall then
		dur = math.max(0, os.clock() - snap.start_wall)
	end

	local dmg, src = 0, ""
	local hurt_d = snap.hurt_dmg or 0
	local tp_d = snap.tp_dmg or 0
	local ui_d = pg.dmg or 0
	if pg.has_col and pg.has_dmg and ui_d > 0 then
		dmg, src = ui_d, "PostGame"
	elseif ui_d >= hurt_d and ui_d >= tp_d and ui_d > 0 then
		dmg, src = ui_d, "PostGame"
	elseif hurt_d >= tp_d and hurt_d > 0 then
		dmg, src = hurt_d, "CombatLog"
	elseif tp_d > 0 then
		dmg, src = tp_d, "TeamPlayer"
	end

	local heal = (pg.has_col and pg.has_heal) and pg.heal or math.max(snap.healing or 0, pg.heal or 0)
	-- In Dark Carnival PvE, TeamData.kills is 0 (PvP only); actual creep/boss kills live in PostGame UI or TeamPlayer.lasthit_count.
	local kills = (pg.has_col and pg.has_kills) and pg.kills
		or math.max(snap.lasthits or 0, snap.kills or 0, pg.kills or 0)
	-- Prefer PostGame deaths ONLY when actually parsed; fallback uses max(real_deaths, TeamData.deaths)
	-- so a mid-match script reload never halves the death count.
	local deaths = (pg.has_col and pg.has_deaths) and pg.deaths
		or math.max(snap.real_deaths or 0, snap.deaths or 0)
	local networth = (pg.has_col and pg.has_gold and (pg.gold or 0) > 0) and pg.gold
		or math.max(snap.networth or 0, pg.gold or 0)
	local diff = (pg.has_dc_pg and pg.diff and pg.diff > 0 and (pg.pg_mid == mid or not snap.diff_hud)) and pg.diff
		or ((snap.diff_hud and tonumber(snap.diff) and tonumber(snap.diff) > 0) and tonumber(snap.diff))
		or ((pg.diff and pg.diff > 0) and pg.diff)
		or (tonumber(snap.diff) or 0)

	local sid = get_steam_info()
	local sv_cnt, rl_cnt, h5_cnt = ACH.counts()

	if outcome == "win" and diff >= 5 and snap.hero ~= "" then
		ACH.mark_diff5(snap.hero)
		sv_cnt, rl_cnt, h5_cnt = ACH.counts()
	end
	if outcome == "win" then
		ACH.commit_pending_souvenirs()
		sv_cnt, rl_cnt, h5_cnt = ACH.counts()
	end

	local d5_list = {}
	for h, done in pairs(ACH.diff5_heroes or {}) do
		if done then d5_list[#d5_list + 1] = h end
	end
	table.sort(d5_list)

	post_json("/api/match/log", {
		key = key,
		match_id = mid,
		steam_id = sid,
		outcome = outcome or "unknown",
		hero = snap.hero ~= "" and snap.hero or "unknown",
		difficulty = diff,
		duration_sec = math.floor(dur),
		damage_dealt = math.floor(dmg),
		damage_source = src,
		healing = math.floor(heal),
		kills = kills,
		deaths = deaths,
		assists = snap.assists or 0,
		networth = math.floor(networth),
		stage = (snap.stage and snap.stage ~= "" and snap.stage) or pg.last_stage or "",
		death_stage = snap.death_stage or "",
		death_cause = snap.death_cause or {},
		unused_saves = snap.unused_saves or {},
		death_log = snap.death_log or {},
		team_auras = snap.team_auras or {},
		boss_stats = snap.boss_stats or {},
		souvenirs_n = sv_cnt,
		relics_n = rl_cnt,
		diff5_n = h5_cnt,
		diff5_heroes = d5_list,
		teammates = snap.teammates or {},
	}, function(ok, _d, code)
		Log.Write(ok and string.format("[DC-TG] Лог матча отправлен (outcome=%s, diff=%d, dmg=%d [%s], heal=%d, dur=%ds)",
			tostring(outcome), diff, math.floor(dmg), src, math.floor(heal), math.floor(dur))
			or ("[DC-TG] Ошибка отправки лога матча: " .. tostring(code)))
	end, "dc_tg_match_log")
end

local last_bug_sent_t = 0
local function send_bug_report(trigger)
	local t = os.clock()
	if t - last_bug_sent_t < 3.0 then return end
	last_bug_sent_t = t
	local key = get_tg_key()
	if key == "" or get_base_url() == "" then
		Log.Write("[DC-Bug] Привяжите TG Key в Лобби -> Telegram и пати, чтобы отправлять баг-репорты!")
		return
	end
	local sid, aid, pname = get_steam_info()
	local in_game = Engine and Engine.IsInGame and Engine.IsInGame() == true
	local hero = in_game and Heroes and Heroes.GetLocal and Heroes.GetLocal() or nil
	local hname = match.hero
	local pos_str, hp_str, mp_str, lvl = "", "", "", 0
	local inv = {}
	if hero and Entity.IsEntity(hero) then
		local ok_hn, hn = pcall(NPC.GetUnitName, hero)
		if ok_hn and type(hn) == "string" and hn ~= "" then hname = hn end
		local ok_p, p = pcall(Entity.GetAbsOrigin, hero)
		if ok_p and p then pos_str = string.format("%.0f, %.0f, %.0f", p.x, p.y, p.z) end
		local ok_hp, hp = pcall(Entity.GetHealth, hero)
		local ok_mhp, mhp = pcall(Entity.GetMaxHealth, hero)
		if ok_hp and ok_mhp then hp_str = string.format("%d/%d", math.floor(hp), math.floor(mhp)) end
		local ok_mp, mp = pcall(NPC.GetMana, hero)
		local ok_mmp, mmp = pcall(NPC.GetMaxMana, hero)
		if ok_mp and ok_mmp then mp_str = string.format("%d/%d", math.floor(mp), math.floor(mmp)) end
		local ok_lv, lv = pcall(NPC.GetCurrentLevel, hero)
		if ok_lv and lv then lvl = lv end
		for slot = 0, 8 do
			local it = NPC.GetItemByIndex(hero, slot)
			if it and Entity.IsAbility(it) then
				local ok_in, inm = pcall(Ability.GetName, it)
				if ok_in and type(inm) == "string" then inv[#inv + 1] = inm:gsub("^item_", "") end
			end
		end
	end
	local obj_parts = {}
	if type(shared.cur_objectives) == "table" then
		for k, v in pairs(shared.cur_objectives) do
			obj_parts[#obj_parts + 1] = tostring(k) .. (v and "+" or "-")
		end
		table.sort(obj_parts)
	end
	local note = trim(ui.bug_note and ui.bug_note:Get() or "")
	local logs = {}
	local cutoff = t - 60.0
	for _, entry in ipairs(shared.recent_logs or {}) do
		if type(entry) == "table" then
			if (entry.t or 0) >= cutoff and entry.s then
				logs[#logs + 1] = entry.s
			end
		elseif type(entry) == "string" then
			logs[#logs + 1] = entry
		end
	end
	post_json("/api/bugreport", {
		key = key,
		steam_id = sid,
		account_id = aid,
		persona_name = pname,
		trigger = trigger or "keybind",
		in_game = in_game,
		match_id = match.match_id ~= 0 and tostring(match.match_id) or "",
		hero = hname ~= "" and hname or "menu",
		level = lvl,
		hp = hp_str,
		mp = mp_str,
		pos = pos_str,
		difficulty = tonumber(match.diff) or 0,
		duration_sec = math.floor(math.max(match.max_dota_time or 0, read_dota_duration())),
		stage = shared.run_stage or match.stage or "",
		death_stage = match.death_stage or "",
		death_cause = match.death_cause or {},
		unused_saves = match.unused_saves or {},
		team_auras = match.team_auras or {},
		task = tostring(shared.cur_task or "") .. ((shared.cur_detail and shared.cur_detail ~= "") and (" (" .. tostring(shared.cur_detail) .. ")") or ""),
		objectives = table.concat(obj_parts, " "),
		items = inv,
		recent_logs = logs,
		comment = note,
		version = DC_VERSION,
	}, function(ok, data, code)
		if ok then
			local rid = data and data.report_id or "?"
			Log.Write(string.format("[DC-Bug] Баг-репорт #%s отправлен (%d строк логов за 60с)! Ответьте (Reply) на сообщение бота в Telegram чтобы добавить комментарий.", tostring(rid), #logs))
			if ui.bug_note and ui.bug_note.Set and note ~= "" then pcall(ui.bug_note.Set, ui.bug_note, "") end
		else
			Log.Write("[DC-Bug] Ошибка отправки баг-репорта: " .. tostring(code))
		end
	end, "dc_tg_bug")
end
--#endregion

scope.parse_lobby_outcome = parse_lobby_outcome
scope.match = match
scope.send_bug_report = send_bug_report
scope.record_incoming_hurt = record_incoming_hurt
scope.boss_stats_tick = boss_stats_tick
scope.STATE_IN_PROGRESS = STATE_IN_PROGRESS
scope.read_dota_duration = read_dota_duration
scope.capture_death_diag = capture_death_diag
scope.scan_team_auras = scan_team_auras
scope.read_post_game_ui = read_post_game_ui
scope.send_match_log = send_match_log
scope.STATE_POST_GAME = STATE_POST_GAME
scope.read_engine_outcome = read_engine_outcome
scope.finalize_boss_stats = finalize_boss_stats
scope.reset_match = reset_match
end
