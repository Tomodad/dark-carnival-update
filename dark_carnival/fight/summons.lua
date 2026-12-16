return function(scope)
local fight, hb, dist, origin = scope.fight, scope.hb, scope.dist, scope.origin
local pages = scope.use("assets.dc_menu")
local ru = pages.is_ru
local group = pages.group(pages.autoplay, "Summons")
group:ForceLocalization(ru and "Призывы и иллюзии" or "Summons and illusions")
local enabled = group:Find("Units & Illusions") or group:Switch("Units & Illusions", true)
enabled:ForceLocalization(ru and "Управлять юнитами" or "Control units")
enabled:ToolTip(ru and "Призывы и иллюзии во время боя. Двойник Arc Warden управляется отдельно."
	or "Combat summons and illusions. Arc Warden's double has a separate controller.")
local modes = ru and {"Автоматически", "Сначала капитаны", "Цель героя", "Ближайший"}
	or {"Automatic", "Captains first", "Hero target", "Nearest"}
local focus_mode = group:Find("Focus") or group:Combo("Focus", modes, 0)
focus_mode:ForceLocalization(ru and "Приоритет цели" or "Target priority")

local golem=hb.golem
golem.enabled=group:Find("Chaotic Sacrifice") or group:Switch("Chaotic Sacrifice",true)
golem.enabled:ForceLocalization(ru and "Вести голема в бой" or "Lead the golem into battle")
golem.enabled:ToolTip(ru and "Голем Chaotic Sacrifice атакует рядом с героем и догоняет его на переходах. После смерти героя помогает живым союзникам."
    or "Chaotic Sacrifice golems fight near their owner and follow between packs. When the owner dies, they help surviving allies.")
golem.dodge=group:Find("Golem dodge") or group:Switch("Golem dodge",true)
golem.dodge:ForceLocalization(ru and "Уклонение голема" or "Golem dodging")
golem.dodge:ToolTip(ru and "Голем выбирает безопасный путь со своей позиции. Требуется включить «Доджер» и управление големом."
    or "The golem dodges from its own position. Requires Dodger and golem control.")
pages.reveal(enabled, focus_mode, golem.enabled, golem.dodge)

-- Attack-only structures are valid here, unlike spell targets.
local function attackable(u)
	if not u or not u.npc or u.decoy or u.visible==false or (u.hp or 1)<=0
		or not Entity.IsEntity(u.npc) or not Entity.IsAlive(u.npc) or Entity.IsDormant(u.npc) then return false end
	local st=Enum.ModifierState
	return not ((st.MODIFIER_STATE_ATTACK_IMMUNE and NPC.HasState(u.npc,st.MODIFIER_STATE_ATTACK_IMMUNE))
		or (st.MODIFIER_STATE_INVULNERABLE and NPC.HasState(u.npc,st.MODIFIER_STATE_INVULNERABLE))
		or (st.MODIFIER_STATE_OUT_OF_GAME and NPC.HasState(u.npc,st.MODIFIER_STATE_OUT_OF_GAME)))
end

-- Pick highest-value attack target for clones & controllable summons:
-- prio_destroy (Ice Spire / Nether Ward / Tombstone / Vessel) > boss > focus > nearest enemy.
function hb.pick_summon_focus(sx, sy, units, pref_focus, mode)
	local best, best_sc = nil, -1e9
	for i = 1, #units do
		local u = units[i]
		if u and u.npc and u.x and u.y and u.visible~=false and not u.decoy and (u.hp or 1)>0 then
			local d = dist(sx, sy, u.x, u.y)
			local sc = (u.prio_destroy and 6000 or 0)
				+ (u.big and 2500 or 0)
				+ (u.hero and 1800 or 0)
				+ ((pref_focus and pref_focus.npc == u.npc) and 900 or 0)
				+ (u.weight or 1) * 80
				- d * 0.9
			if mode == 1 and (u.captain or (Entity.IsEntity(u.npc) and fight.elite(u))) then sc = sc + 20000
			elseif mode == 2 and pref_focus and pref_focus.npc == u.npc then sc = sc + 20000
			elseif mode == 3 then sc = -d end
			if sc > best_sc and attackable(u) then
				best_sc, best = sc, u
			end
		end
	end
	return best
end

-- Check whether an NPC is our controllable combat summon/illusion (Chaotic Sacrifice Golem,
-- Dark Seer Pocket Mirror / Wall illusions, Manta illusions, Warlock Golems, Forged Spirits, etc.)
function hb.is_my_summon(hero, npc, pid)
	if not npc or npc == hero or not Entity.IsEntity(npc) or not Entity.IsAlive(npc) or Entity.IsDormant(npc) then return false end
	if Entity.GetTeamNum(npc) ~= Entity.GetTeamNum(hero) then return false end
	local un = (NPC.GetUnitName(npc) or ""):lower()
	if un == "" or un:find("arc_warden", 1, true) or un:find("ward", 1, true)
		or un:find("courier", 1, true) or un:find("mine", 1, true) or un:find("trap", 1, true)
		or un:find("dummy", 1, true) or un:find("thinker", 1, true) then
		return false
	end
	-- Shared control is not ownership. Use the same explicit-owner checks as Chaotic Sacrifice.
	if NPC.IsIllusion(npc) or un:find("golem", 1, true) or un:find("bear", 1, true) or un:find("wolf", 1, true)
		or un:find("eidolon", 1, true) or un:find("forged_spirit", 1, true) or un:find("necronomicon", 1, true)
		or un:find("wingman", 1, true) or un:find("boar", 1, true) or un:find("hawk", 1, true)
		or un:find("familiar", 1, true) or un:find("spider", 1, true) then
		return golem.owned(hero,npc,pid)
	end
	return false
end

-- Parallel controllable summon & clone micro (runs every combat tick without blocking main hero!):
-- handles Arc Warden Tempest Double (full spells + items + runes + attack + kiting) AND generic controllable
-- summons (Chaotic Sacrifice Golem, Riftshadow Crystal clone, Dark Seer Pocket Mirror illusions, Manta, Warlock Golems).
function fight.book_units(hero,previous)
	local player=Players.GetLocal()
	local pid=player and Player.GetPlayerID and Player.GetPlayerID(player)
	local ids,count={},0
	for _,npc in ipairs(fight.world()) do
		if npc~=hero and (NPC.GetUnitName(npc) or ""):find("necronomicon",1,true)
			and hb.is_my_summon(hero,npc,pid) then
			local id=Entity.GetIndex(npc)
			ids[id]=true
			if not previous or not previous[id] then count=count+1 end
		end
	end
	return ids,count
end

-- Azwraith's Spear copies the owner's attack. Retain the accepted target
-- for a single attack cycle only. Resolve it again from current live units.
function fight.spear_order(hero,npc,t,interval)
    if fight.has_relic(hero,"juxtapose") then
        hb.spear={hero=hero,npc=npc,t=t,expires=t+math.max(0.82,math.min(1.8,interval+0.32))}
    else
        hb.spear=nil
    end
end

function fight.spear_focus(hero,t)
    local s=hb.spear
    if not s or s.hero~=hero or t<s.t or t>s.expires or not fight.has_relic(hero,"juxtapose") then return nil end
    return s.npc
end

local function spear_victim(hero,t,units)
    local target=fight.spear_focus(hero,t)
    if not target then return end
    for _,u in ipairs(units) do
        if u.npc==target and attackable(u) then return u end
    end
end

function fight.micro_summons(hero, ctx)
	if not hero or not ctx then return false end
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	if hname:find("arc_warden", 1, true) and hb.arc_warden_micro_clone then
		hb.arc_warden_micro_clone(hero, ctx)
	end
	if not enabled:Get() then golem.reset();return false end
	local t = GameRules.GetGameTime()
	if t < hb.summon_micro_t then hb.summon_micro_t = -99 end
	if t - hb.summon_micro_t < 0.35 then return false end
	hb.summon_micro_t = t
	local player = ctx.player or Players.GetLocal()
	if not player then return false end
	local pid = Player.GetPlayerID and Player.GetPlayerID(player) or nil
	local base_units = ctx.attack_units or ctx.units or {}
	local base_focus = ctx.focus
	local mode = focus_mode:Get()
	local spear=mode==0 and spear_victim(hero,t,base_units)
	local focus = scope.routines.summonFocus
	if mode == 2 and focus and t >= focus.time and t - focus.time <= 4 then base_focus = focus end
	local roster
    for _, npc in ipairs(fight.world()) do
        if hb.is_my_summon(hero, npc, pid) then
            if golem.is(NPC.GetUnitName(npc)) then
                roster=roster or {}
                roster[#roster+1]=npc
                goto next_summon
            end
            local sx, sy = origin(npc)
			local s_units = base_units
			if #s_units == 0 then
				s_units = fight.enemies(hero, Entity.GetAbsOrigin(npc), 1600)
			end
			local tgt = hb.pick_summon_focus(sx, sy, s_units, base_focus, mode)
			local mirror=spear and NPC.IsIllusion(npc) and NPC.GetUnitName(npc)==NPC.GetUnitName(hero)
                and dist(sx,sy,spear.x,spear.y)<=1250 and (not tgt or not tgt.prio_destroy)
            if mirror then tgt=spear end
            local nearby_book
			-- A retreating hero can see a different group from the book warriors.
			if #base_units>0 and (not tgt or dist(sx,sy,tgt.x,tgt.y)>1250)
				and (NPC.GetUnitName(npc) or ""):find("necronomicon",1,true) and mode~=2 then
				local nearby=fight.enemies(hero,Entity.GetAbsOrigin(npc),1000)
				nearby_book=hb.pick_summon_focus(sx,sy,nearby,nil,mode)
				tgt=nearby_book or tgt
			end
			if tgt and tgt.npc then
				local nidx = Entity.GetIndex(npc)
				local tidx = Entity.GetIndex(tgt.npc)
				local prev = hb.summon_target[nidx]
				-- Retarget immediately if idle OR if a higher-priority target (Ice Spire / Boss) appeared!
				if (not NPC.IsAttacking(npc)) or (prev ~= tidx and (mode ~= 0 or mirror or nearby_book or tgt.prio_destroy or tgt.big)) then
					local ok,sent=pcall(Player.AttackTarget, player, npc, tgt.npc, false, false, true, ctx.tag)
					if ok and sent~=false then hb.summon_target[nidx]=tidx end
				end
			end
		end
        ::next_summon::
	end
    golem.refresh(hero,ctx,t,player,roster,mode,base_focus,base_units)
	return false
end

-- Independent high-frequency summon/clone tick called from selfplay_on_update_body():
-- ensures Arc Warden's Tempest Double & controllable summons are ALWAYS commanded even while
-- the main hero is dodging, swinging, moving between packs, channeling, or DEAD!
function fight.micro_summons_tick(hero, tag, push, danger_fn, items_enabled, run)
	if not hero then return false end
	local t = GameRules.GetGameTime()
	local hname = (NPC.GetUnitName(hero) or ""):lower()
	local is_aw = hname:find("arc_warden", 1, true) ~= nil
	if not enabled:Get() then
        if golem.units then golem.reset() end
        if not is_aw then return false end
    end
	local min_dt = is_aw and 0.06 or 0.35
	if t < (hb._tick_micro_t or -99) then hb._tick_micro_t = -99 end
	if golem.units and (t-(hb._tick_micro_t or -99)<min_dt or t-hb.summon_micro_t<0.35) then
        golem.pulse(hero,t,run)
    end
    if t - (hb._tick_micro_t or -99) < min_dt then return false end
	hb._tick_micro_t = t
	local pos = Entity.GetAbsOrigin(hero)
	local units = pos and fight.enemies(hero, pos, 1800) or {}
	local focus = nil
	if #units > 0 and pos then
		focus = hb.pick_summon_focus(pos.x, pos.y, units, nil)
	end
	local ctx = {
		hero = hero,
		player = Players.GetLocal(),
		units = units,
		focus = focus,
		big = (focus and (focus.big or focus.hero)) or #units >= 4,
		hp = Entity.IsAlive(hero) and (Entity.GetHealth(hero) / math.max(1, Entity.GetMaxHealth(hero))) or 0,
		mana = Entity.IsAlive(hero) and (NPC.GetMana(hero) / math.max(1, NPC.GetMaxMana(hero))) or 0,
		tag = tag or "dc_micro",
		items_enabled = items_enabled,
        golem_run = run,
		push = push == true,
		danger_fn = danger_fn,
	}
	if is_aw and run and not (run.in_airlock or run.minigame or run.survive_boss or run.backstage_event)
		and not (run.objectives and run.objectives.Survive==false) then
		fight.set_combo_boss(ctx,nil,run.objectives and run.objectives.DefeatBoss==false,run.encounter)
	end
	return fight.micro_summons(hero, ctx)
end
end
