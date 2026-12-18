return function(scope)
local Config = scope.Config
local run, now, SHOPKEEPER, set_task = scope.run, scope.now, scope.SHOPKEEPER, scope.set_task
local hud_panel, shared, net, PLATE = scope.hud_panel, scope.shared, scope.net, scope.PLATE
local move_to, NPC_PREFIX, log, wants = scope.move_to, scope.NPC_PREFIX, scope.log, scope.wants

--#region Dialogs
-- dc_build writes "entindex:option" for the dialog it is showing advice on
local function published_pick(entindex)
	local text = Config.ReadString("dc_shared", "npc_pick", "")
	local idx, option = text:match("^(%-?%d+):(%-?%d+)$")
	if tonumber(idx) == entindex then return tonumber(option) end
	return nil
end

-- True while a dialog holds us.
-- A teammate can finish the chest as the shop opens. Look once before
-- spending, release the shop and return after the drop. Never leave a pad.
function shared.chest_before_shop()
	local d=run.dialog
	local t=now()
	if not d or d.npc~=SHOPKEEPER or run.chest_detour or not run.on or not scope.ui.enable:Get() or not scope.ui.objectives:Get()
		or not run.in_airlock or run.al_suspect or run.al_wave or next(run.shop_finishes or {})
		or not run.chest_opened or t-run.chest_opened>12 or t-d.opened>7
		or (run.manual_until and run.manual_until>t) then return end
	local hero=Heroes.GetLocal()
	if not hero or not Entity.IsAlive(hero) or NPC.IsChannellingAbility(hero) or NPC.IsStunned(hero) then return end
	local item,info=scope.plates.chest_drop(hero,scope.phase_left())
	if not item or (info.kind~="life" and not run.chest_site) then return end
	if scope.ext.loot_unsafe(hero,scope.fight.enemies(hero,Entity.GetAbsOrigin(hero),650)) then return end
	return item,info
end

local function handle_dialog(hero)
	local d = run.dialog
	if not d then return false end
	local t = now()
	if d.npc == SHOPKEEPER then
		set_task("shop")
		-- If the shop HUD already closed (e.g. missed interact_event_npc_response or manual Esc), release immediately
		local ui_root = hud_panel("CustomUIRoot")
		local ok_so, shop_vis = false, true
		if ui_root then ok_so, shop_vis = pcall(ui_root.HasClass, ui_root, "ShopIsOpen") end
		local sd = Config.ReadString("dc_shared", "shop_done", "")
		local done = sd ~= "" and (sd == tostring(d.entindex) or sd == "-1")
		if ok_so and not shop_vis and t - d.opened > 2.2 then
			scope.ext.shop_exit(d, done or d.review)
			return false
		end
		if shared.shop_reviewing() then return true end
		if not done then
			local item,info=shared.chest_before_shop()
			if item then
				run.chest_detour=true
				log("shop: first collect chest drop",info.kind,info.idx)
				net.pick_option(0,d.entindex)
				shared.shop_entindex,run.dialog=nil,nil
				run.shop_premature,run.shop_closed=1,t-2.8
				Config.WriteString("dc_shared","shop_done","")
				scope.plates.approach_pickup(hero,item,info,6.0)
				return true
			end
		end
		local work=scope.ext.shop_working(d.entindex)
		local shop_busy = shared.shop_active_at and (os.clock() - shared.shop_active_at < 9.0)
		local shop_limit = work and 74 or shop_busy and 54 or 26
		if (done and t - d.opened > 1.2) or t - d.opened > shop_limit then
			net.pick_option(0, d.entindex)
			scope.ext.shop_exit(d, true)
			Config.WriteString("dc_shared", "shop_done", "")
			-- Close lingering shop overlay via gentle step ONLY when our shop panel is actually still open
			-- and we are NOT already standing on a ready pressure plate (never step off a plate on a teammate's shop event!)
			if ok_so and shop_vis and not NPC.HasModifier(hero, PLATE) and not (run.objectives and run.objectives.StandOnPressurePlate == true) then
				local hpos = Entity.GetAbsOrigin(hero)
				move_to(hpos + Vector(140, 0, 0), false)
			end
		end
		return true
	end
	set_task("talk", d.npc:gsub("^" .. NPC_PREFIX, ""))
	if d.picked then
		if t - d.picked > 0.72 then
			run.dialog = nil
			run.last_dialog_end = t
		end
		return true
	end
	local safe_only = d.npc:find("scrappy", 1, true) ~= nil or d.npc:find("life_broker", 1, true) ~= nil
	local is_tuner = d.npc:find("augment_tuner", 1, true) ~= nil
    local souvenir=shared.souvenir_npc(d.npc)
    local pick
    if souvenir then
        if t-d.opened>0.45 and t>=(d.next_souvenir or 0) then
            d.next_souvenir=t+0.12
            local ok,idx,why,detail=pcall(shared.souvenir_pick,d.npc,d.entindex,t-d.opened>1.8)
            if ok then pick=idx end
            local msg=not ok and ("exception: "..tostring(idx))
                or (why=="dismiss" and ("dismiss: "..tostring(detail)))
                or (idx~=nil and ("selected index="..tostring(idx)))
                or tostring(why or "empty result")
            msg=msg:gsub("%c"," "):sub(1,850)
            if msg~=d.trace_why and ((d.trace_count or 0)<4 or pick~=nil) then
                d.trace_why,d.trace_count=msg,(d.trace_count or 0)+1
                pcall(function() Log.Write(string.format("[DC-Souvenir] %s id=%s +%.2fs %s",tostring(d.npc),tostring(d.entindex),t-d.opened,msg)) end)
            end
            d.trace_last=msg
        end
        -- An excluded or still unreadable reward must not become option 0
        -- on a repeat visit, even with an active "Claim Door Prize" task.
        if not pick and t-d.opened>2.2 then
            pcall(function() Log.Write("[DC-Souvenir] walk-away "..tostring(d.npc).." last="..tostring(d.trace_last)) end)
            pick=-1
        end
    else
        pick=published_pick(d.entindex)
    end
	-- Special signal -1 from Build Helper: option 0 looked destructive (e.g. Scrappy item card) and
	-- no safe Leave button was found — step away without picking so we never destroy gear/lives.
	if pick == -1 and t - d.opened > 0.55 then
		log("pick safe walk-away", d.npc)
		run.talked[d.entindex] = "walked"
		run.last_dialog_end = t
		local pos = Entity.GetAbsOrigin(hero)
		move_to(pos + Vector(260, 0, 0), false)
		run.dialog = nil
		return true
	end
	-- For Scrappy / Life Broker, dismiss swiftly if Build Helper didn't publish within ~1.0s (option 0 is Leave/Exit).
	if not pick and safe_only and t - d.opened > (d.visit > 1 and 0.85 or 1.15) then
		pick = 0
	end
	-- No recognized title in Build Helper (e.g. localized RU augment_tuner card): do NOT stall 3s + walk away + revisit!
	-- Build Helper scans every 0.25s, so by 1.10s take option 0 right away when a quest/revisit or tuner dialog is open.
	local need_talk = wants("TalkToEventNPC") or wants("ClaimDoorPrize")
	if not pick and not souvenir and not safe_only and not d.npc:find("splashy",1,true) and (need_talk or is_tuner or d.visit > 1) and t - d.opened > 1.10 then
		pick = 0
	end
	-- Free-choice funhouse NPCs (Zappy/Tonko/Bashy/Splashy/Tubby/OgreMagi/Ditto/Doozy/ScrollDealer/Crumpy/
	-- Egg Keeper): when Build Helper publishes no pick, take option 0 anyway — every option is a free gain,
	-- walking away grants nothing. Rubick spends gold, Scrappy/LifeBroker are destructive (handled above).
	if not pick and not souvenir and not safe_only then
		local ln = d.npc:lower()
		local free = ln:find("zappy", 1, true) or ln:find("tonko", 1, true) or ln:find("bashy", 1, true)
			or ln:find("tubby", 1, true) or ln:find("ogre_magi", 1, true)
			or ln:find("ditto", 1, true) or ln:find("doozy", 1, true) or ln:find("scroll_dealer", 1, true)
			or ln:find("egg_keeper", 1, true) or ln:find("egg", 1, true)
		if free and t - d.opened > (d.visit > 1 and 1.0 or 1.35) then
			pick = 0
		end
	end
	if pick and pick >= 0 and t - d.opened > 0.45 then
		log("pick", pick, d.npc)
		if shared.before_reward then pcall(shared.before_reward,d.npc) end
		net.pick_option(pick, d.entindex)
		d.picked = t
		run.talked[d.entindex] = ((safe_only or is_tuner) and pick == 0) and "dismiss" or true
		run.last_dialog_end = t
	elseif not souvenir and t - d.opened > 1.45 then
		if not need_talk then
			run.talked[d.entindex] = "walked"
		end
		run.last_dialog_end = t
		-- nothing worth taking: walk away, which dismisses the dialog
		local pos = Entity.GetAbsOrigin(hero)
		move_to(pos + Vector(250, 0, 0), false)
		run.dialog = nil
	end
	return true
end
--#endregion

scope.handle_dialog = handle_dialog
end
