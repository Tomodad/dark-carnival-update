return function(scope)
local Config = scope.Config
local use, PAGES, ITEM_BY_TITLE, upper = scope.use, scope.PAGES, scope.ITEM_BY_TITLE, scope.upper
local ITEM_IDS, B, shop, shop_open = scope.ITEM_IDS, scope.B, scope.shop, scope.shop_open
local ITEM_DATA, hero_profile, read_grid, ACH = scope.ITEM_DATA, scope.hero_profile, scope.read_grid, scope.ACH
local ui, find, grid_open, sockets = scope.ui, scope.find, scope.grid_open, scope.sockets
local inventory_state, augment_worth, hero_key, socket_advice = scope.inventory_state, scope.augment_worth, scope.hero_key, scope.socket_advice
local HERO_PLAN, routines, gold = scope.HERO_PLAN, scope.routines, scope.gold
local read_shop, TOOL_GOLD = scope.read_shop, scope.TOOL_GOLD

--#region Self-play buying
-- one purchase per step; one that doesn't move the gold gets one retry another way, then is skipped
local net = use("assets.dc_net")

local buyer = {next = 0, gold = nil, key = nil, misses = 0, way = 1, done = false, visit = nil, skip = {}, bought_at = {}}

-- Hosts returning no value still require a later receipt. An explicit
-- refusal is never an accepted click, even when pcall itself succeeded.
local function click(script,panel)
	local ok,result=pcall(Engine.RunScript,script,panel)
	return ok and result~=false
end

local function selfplay_on()
	local w = PAGES.find(PAGES.autoplay, "Self-Play", "Enable")
	return w ~= nil and w:Get()
end

-- the augment riding on a part row, as the shop event wants it: id and level, or -1 for none
local function row_affix(part, way)
	local aug = part.augments and part.augments[1]
	if not aug or way > 1 then return -1, 0 end
    local name
    local zh=scope.DC_ZH
    local title=zh.clean(aug.title)
    if zh.groups[title] then
        local owner,r=zh.augment(title,aug.lines)
        local known=aug.ability
        if known and known~='' then
            if not r then owner,r=zh.augment(title,aug.lines,known) end
            if r and known~=owner and known~=r.id and known~=owner:gsub('^item_dark_carnival_affix_', '')
                and known~=owner:gsub('^item_dark_carnival_', '') and known~=owner:gsub('_dc$', '') then return -1,0 end
        end
        if r and r.number and ITEM_IDS[r.id]==r.number then name=r.id end
    elseif not zh.items[title] then
        name=aug.title and ITEM_BY_TITLE[upper(aug.title)]
    end
	local id = name and ITEM_IDS[name]
	if not id then return -1, 0 end
	local lvl = (aug.rarity and aug.rarity > 0) and math.floor(aug.rarity) or 1
	return id, lvl
end

B.BUY_ROW_JS = [[
try {
  var root = $.GetContextPanel();
  if (root && root.IsValid && root.IsValid()) {
    var target = null;
    var walk = function(p, depth) {
      if (!p || depth > 5 || target) return;
      if (p.visible === false) return;
      var pt = p.paneltype || '';
      var pid = (p.id || '').toLowerCase();
      if (p !== root && (pt === 'Button' || pt === 'TextButton' || pid.indexOf('buy') !== -1 || pid.indexOf('purchase') !== -1 || pid.indexOf('button') !== -1)) {
        if (p.enabled !== false && (!p.BHasClass || !p.BHasClass('Disabled'))) {
          target = p;
          return;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), depth + 1);
    };
    walk(root, 0);
    $.DispatchEvent('Activated', target || root, 'mouse');
  }
} catch (e) {}
]]

-- a bought scroll's augment is whichever index wasn't there before
-- Stores lowercased affix name as value (truthy for all set checks) so callers don't re-scan Abilities.GetAll().
-- A scroll in the local backpack may arrive before the global ability list.
-- Keep the actual handles to detect recycled entity indices on later scans.
function B.scroll_inventory()
	local hero=Heroes.GetLocal()
	local loose,hosts={},{}
	if hero then
		for slot=0,8 do
			local it=NPC.GetItemByIndex(hero,slot)
			if it then
				local name=Ability.GetName(it) or ""
				if name:find("^item_dark_carnival_affix_") then loose[Entity.GetIndex(it)]=it
				else hosts[it]=true end
			end
		end
	end
	return loose,hosts
end

function B.scroll_host(p)
	local id=p.affix or p.id
	if not id or not p.scroll or not Entity.GetOwner then return end
	local ok,host=pcall(function()
		if not Entities.Contains(p.scroll) or Entity.GetIndex(p.scroll)~=id then return end
		if p.name and Ability.GetName(p.scroll):lower()~=p.name then return end
		local item=Entity.GetOwner(p.scroll)
		if item and item==p.host and Entities.Contains(item) then return Entity.GetIndex(item) end
	end)
	return ok and host and host==(p.item_idx or p.item)
end

function B.scroll_reused(p)
    local id=p.id or p.affix
    if not (id and p.scroll) then return false end
    local current=B.scroll_handles and B.scroll_handles[id]
    if current and current~=p.scroll then return true end
    if p.host and Entities and Entities.Contains then
        local ok,valid=pcall(Entities.Contains,p.host)
        if ok and not valid then return true end
    end
    return false
end
local function affix_set()
	local set,owners,handles={},{},{}
	local loose,hosts=B.scroll_inventory()
	local player=Players and Players.GetLocal and Players.GetLocal()
	local me=player and Player and Player.GetPlayerID and Player.GetPlayerID(player)
	for _,ab in ipairs(Abilities.GetAll()) do
		local name=Ability.GetName(ab) or ""
		if name:find("^item_dark_carnival_affix_") then
			local id=Entity.GetIndex(ab)
			if type(me)=="number" and me>=0 and me<64 and Item and Item.GetPlayerOwnerID then
				local ok,pid=pcall(Item.GetPlayerOwnerID,ab)
				if ok and type(pid)=="number" and pid>=0 and pid<64 then owners[id]=pid==me end
			end
			if owners[id]~=false then set[id],handles[id]=name:lower(),ab end
		end
	end
	for id,it in pairs(loose) do
		set[id],handles[id],owners[id]=Ability.GetName(it):lower(),it,true
	end
	for id,it in pairs(handles) do
		local old=B.scroll_handles and B.scroll_handles[id]
		local attached=false
		if Entity.GetOwner then
			local ok,owner=pcall(Entity.GetOwner,it)
			attached=ok and owner and hosts[owner]
		end
		if (old and old~=it) or (loose[id] and B.attached_scrolls and B.attached_scrolls[id]) then
			for _,key in ipairs({"slotted_affixes","bad_affixes","bad_affix_fails","perm_bad_affixes","retry_socket","seen_affixes","deferred_loose","attached_scrolls"}) do
				if B[key] then B[key][id]=nil end
			end
		end
		if attached and not loose[id] then
			B.slotted_affixes=B.slotted_affixes or {}
			B.attached_scrolls=B.attached_scrolls or {}
			B.slotted_affixes[id],B.attached_scrolls[id]=true,true
		end
	end
	B.scroll_handles=handles
	return set,owners,loose
end

local function reward_source(nm)
	local key=nm:gsub("^item_dark_carnival_affix_","")
	if key=="support_all" or key=="item_extra_charge" then return "doozy" end
	if key=="event_npc_tiny_grow" then return "tubby" end
	return key:match("^event_npc_(%a+)_")
end

-- Capture only at the local option click. A teammate opening a dialog is
-- not evidence that the next globally spawned augment belongs to us.
local reward_npcs={doozy=true,zappy=true,tubby=true,tonko=true,splashy=true,tiny=true}
function B.begin_reward(npc)
	local key=npc:match("event_npc_(%a+)$")
	if not reward_npcs[key] then return end
	if key=="tiny" then key="tubby" end
	local t=os.clock()
	B.reward_watch=B.reward_watch or {}
	B.reward_watch[key]={before=affix_set(),at=t,seen={}}
	B.loose_next,B.loose_idle_scan=t+0.12,0
end
use("assets.dc_shared").before_reward=B.begin_reward

function B.track_rewards(cur,owners,t)
	local own,uncertain={},{}
	for key,r in pairs(B.reward_watch or {}) do
		if t<r.at or t-r.at>90 then
			B.reward_watch[key]=nil
		elseif t-r.at<=6 then
			for id,nm in pairs(cur) do
				if r.before[id]~=nm and reward_source(nm)==key and r.seen[nm]~=false and r.seen[nm]~=id then
					if r.seen[nm] then r.seen[nm]=false else r.seen[nm]=id end
					B.trace_socket("reward-"..key,id,r.seen[nm] and "new" or "ambiguous")
					B.hud_loose_sig,B.hud_loose_next,B.sockets_full_sig=nil,0,nil
				end
			end
			B.loose_next=math.min(B.loose_next or t+0.3,t+0.3)
		end
	end
	for id,nm in pairs(cur) do
		local key=reward_source(nm)
		local r=B.reward_watch and B.reward_watch[key]
		if owners[id] or (r and r.seen[nm]==id) then own[id]=true
		elseif key=="zappy" or (r and r.seen[nm]==false) then uncertain[id]=true end
	end
	return own,uncertain
end

function B.inv_signature(equipped_only)
	local hero = Heroes.GetLocal()
	if not hero then return "" end
	local parts = {}
	for slot = 0, equipped_only and 5 or 8 do
		local it = NPC.GetItemByIndex(hero, slot)
		parts[#parts + 1] = it and (slot .. ":" .. Entity.GetIndex(it) .. ":" .. (Ability.GetName(it) or "")) or ""
	end
	return table.concat(parts, "|")
end

function B.count_owned(item_name)
	if shop.read_counts then return shop.read_counts[item_name] or 0 end
	local hero = Heroes.GetLocal()
	if not (hero and item_name) then return 0 end
	local n = 0
	for slot = 0, 8 do
		local it = NPC.GetItemByIndex(hero, slot)
		if it and Ability.GetName(it) == item_name then n = n + 1 end
	end
	return n
end

function B.part_panel_valid(part)
	if not (part and part.panel) then return false end
	local ok_v, val = pcall(part.panel.IsValid, part.panel)
	return ok_v and val == true
end

function B.all_parts_buyable(offer)
	if not (offer and offer.parts and #offer.parts > 0 and offer.slot ~= nil) then
		return false, "нет списка частей"
	end
	local missing = 0
	for _, part in ipairs(offer.parts) do
		if not part.owned then
			missing = missing + 1
			local has_id = part.item ~= nil and ITEM_IDS[part.item] ~= nil
			local has_panel = B.part_panel_valid(part)
			if not has_id and not has_panel then
				if not part.item then
					return false, "не распознана часть #" .. tostring(part.index)
				end
				return false, "нет ITEM_ID для " .. tostring(part.item)
			end
			if part.index == nil then
				return false, "нет индекса части " .. tostring(part.item or "?")
			end
		end
	end
	if missing == 0 then return false, "все части уже есть" end
	return true, nil
end

function B.slots_can_fit(offer,extra_slot)
	local hero = Heroes.GetLocal()
	if not hero then return false, 0 end
	local main_free, bp_free, counts_now = 0, 0, {}
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(hero, slot)
		if not it then main_free = main_free + 1
		else local nm = Ability.GetName(it); if nm then counts_now[nm] = (counts_now[nm] or 0) + 1 end end
	end
	for slot = 6, 8 do
		local it = NPC.GetItemByIndex(hero, slot)
		if not it then bp_free = bp_free + 1
		else local nm = Ability.GetName(it); if nm then counts_now[nm] = (counts_now[nm] or 0) + 1 end end
	end
	local total_free = main_free + bp_free + (extra_slot or 0)
	local non_recipe_missing, owned_parts, has_recipe_missing = 0, 0, false
	for _, part in ipairs(offer.parts or {}) do
		if part.owned then
			owned_parts = owned_parts + 1
		elseif part.recipe then
			has_recipe_missing = true
		else
			non_recipe_missing = non_recipe_missing + 1
		end
	end
	if non_recipe_missing == 0 then return true, total_free end
	-- Single final piece of an owned upgrade combines directly into the existing slot
	if non_recipe_missing == 1 and owned_parts > 0 then return true, total_free end
	-- Single item that immediately auto-combines with an already-owned sibling (e.g. Veil + Soul Booster -> Bloodstone)
	if non_recipe_missing == 1 and offer.item then
		local _, auto_comb = B.pair_upgrade_info(offer.item, counts_now, nil)
		if auto_comb then return true, total_free end
	end
	-- Without a separate recipe, buying the last component auto-combines all parts immediately (needs 1 fewer free slot!)
	local need_free = (not has_recipe_missing and non_recipe_missing >= 2) and (non_recipe_missing - 1) or non_recipe_missing
	return total_free >= need_free, total_free
end

function B.part_priority(part)
	local sc = part.price or 0
	for _, aug in ipairs(part.augments or {}) do
		if aug.fit == "great" then sc = sc + 5000
		elseif aug.fit == "good" then sc = sc + 1800
		elseif (aug.rarity or 1) < 0 then sc = sc - 2500 end
	end
	if part.price and part.old and part.price < part.old then sc = sc + 900 end
	return sc
end

-- Non-recipe parts first (great augment -> discounted -> most expensive); recipe strictly last & never while disabled
function B.next_unowned_part(offer, skip_idx, max_price)
	if B.purchase_block(offer.item) then return nil end
	local best, best_sc
	local any_non_recipe = false
	local bought_at = (buyer and buyer.bought_at) or nil
	for _, part in ipairs(offer.parts or {}) do
		local bought_recently = bought_at and part.item and bought_at[part.item] and (os.clock() - bought_at[part.item]) < 2.6
		if not part.owned and not part.recipe then any_non_recipe=true end
		if not bought_recently and not part.owned and part.index ~= nil then
			local can_buy = (part.item and ITEM_IDS[part.item]) or B.part_panel_valid(part)
			if not part.recipe then
				local p = part.price or 0
				if can_buy and part.index ~= skip_idx and not part.disabled and (not max_price or (p > 0 and p <= max_price)) then
					local sc = B.part_priority(part)
					if not best or sc > best_sc then best, best_sc = part, sc end
				end
			end
		end
	end
	if best then return best end
	-- Only allow buying the recipe once ALL non-recipe components are owned
	if any_non_recipe then return nil end
	for _, part in ipairs(offer.parts or {}) do
		if part.recipe and not part.owned and part.index ~= nil and part.index ~= skip_idx and not part.disabled then
			local can_buy = (part.item and ITEM_IDS[part.item]) or B.part_panel_valid(part)
			local p = part.price or 0
			if can_buy and (not max_price or (p > 0 and p <= max_price)) then
				return part
			end
		end
	end
	return nil
end

function B.find_offer(slot, item_name)
	for _, o in ipairs(shop.offers or {}) do
		if o.slot == slot and o.item == item_name then return o end
	end
	for _, o in ipairs(shop.offers or {}) do
		if o.item == item_name then return o end
	end
	return nil
end

-- Remember equipped instances before the boss takes them. Two identical
-- items can have different socket contents, so a name alone is not an ID.
-- Only the four chase boxes can steal. A lingering box, an ally's box
-- and a respawn box must not stall recovery for the whole summoning phase.
-- Several boxes can reach one hero in a staggered wave. A single
-- quiet scan between boxes is too short to restore even three slots.
-- Track only threats that targeted this hero, not every nearby summon.
local function box_clearance(t)
    local since=B.box_layout and B.box_layout.started or t
	local count=0
	for _,w in pairs(B.box_tracks) do
		if w.mine_at and w.mine_at>=since and t>=w.mine_at and t-w.mine_at<=0.62 then
			count=count+1
			if count>=2 then return 0.72 end
		end
	end
	return 0.27
end

local function box_near(hero,t,query)
	local h=Entity.GetAbsOrigin(hero)
	local team=Entity.GetTeamNum(hero)
	local units=NPCs.InRadius(h,1050,team,Enum.TeamType.TEAM_ENEMY)
	local tracks=query or B.box_tracks
	local eta,box,distance
	local near,threat=false,false
	for key,w in pairs(tracks) do
		if t-w.seen>4 then tracks[key]=nil end
	end
	for _,u in ipairs(units or {}) do
		if Entity.IsAlive(u) and not Entity.IsDormant(u) and NPC.GetUnitName(u)=="npc_dota_cogliacci_summon_box" then
			if NPC.HasModifier(u,"modifier_dark_carnival_cogliacci_respawn_box") then
				tracks[Entity.GetIndex(u)]=nil
				goto next_box
			end
			local p=Entity.GetAbsOrigin(u)
			local d=(p-h):Length2D()
			local key=Entity.GetIndex(u)
			local w=tracks[key]
			if not w or w.npc~=u then
				w={npc=u,start=t,x=p.x,y=p.y,d=d,at=t,speed=0,closing=0}
				tracks[key]=w
			end
			w.seen=t
			local dt=t-w.at
			if dt>=(query and 0.035 or 0.075) then
				local dx,dy=p.x-w.x,p.y-w.y
				w.speed=math.sqrt(dx*dx+dy*dy)/dt
				w.closing=(dx*(h.x-p.x)+dy*(h.y-p.y))/math.max(1,d*dt)
				w.relative,w.d=(w.d-d)/dt,d
				w.x,w.y,w.at=p.x,p.y,t
			end
			if d<=125 then w.hit=w.hit or t end
			local chasing=w.closing>80 and w.closing>w.speed*0.68
			local live=(not w.hit or t-w.hit<=0.55) and t-w.start<3.6
				and (t-w.start<1.28 or w.speed>60) and (d<=215 or w.closing>=-60)
			if live and (query or d<=math.min(1000,math.max(720,w.closing*0.65+160))) then
				local mine=true
				if d>215 or query then
					for _,ally in ipairs(Heroes.InRadius(p,d,team,Enum.TeamType.TEAM_FRIEND,true,true) or {}) do
						if ally~=hero and Entity.IsAlive(ally) and not NPC.IsIllusion(ally)
							and (Entity.GetAbsOrigin(ally)-p):Length2D()+40<d then mine=false; break end
					end
				end
				if query then
					if mine then threat=true end
					-- The target can move too. Direction is checked on the box
					-- itself so running toward a stationary prop never triggers Eul.
					local rate=w.relative or 0
					local close=d<=215 and not w.relative
					if mine and (close or chasing and rate>40) and (not w.hit or t-w.hit<=0.10) then
						local left=close and 0 or math.max(0,d-100)/rate
						if not eta or left<eta then eta,box,distance=left,u,d end
					end
				elseif mine and (d<=720 or chasing) then
					w.mine_at=t
					if not w.reported or t-w.reported>0.5 then
						Log.Write(string.format("[Build] %.2f угроза ящика #%d, дистанция %.0f, сближение %.0f, возраст %.2f с",t,key,d,w.closing,t-w.start))
					end
					w.reported=t
					threat=true
				elseif w.mine_at and t-w.mine_at<0.33 and d<=720 and w.closing>=-50 then
					-- Nearby teammates can alternate as the nearest hero on consecutive frames.
					-- Keep the existing shelter only while the same box is still approaching.
					if B.box_layout then threat=true end
				end
				if d<=520 then near=true end
			end
		end
		::next_box::
	end
	return near,threat,eta,box,distance
end

do
	local sh=use("assets.dc_shared")
	local samples={}
	local function final()
		return sh.run_stage=="combat_15_cogliacci" or sh.run_stage=="combat_16_cogliacci_transformed"
	end
	function sh.box_eta(unit,t)
		if not final() or not unit or not Entity.IsAlive(unit) then return end
		local id=Entity.GetIndex(unit)
		local s=samples[id]
		if not s or s.unit~=unit or s.stage~=sh.run_stage or t<s.t then
			s={unit=unit,tracks={},stage=sh.run_stage}
			samples[id]=s
		elseif t-s.t<0.03 then return s.eta,s.box,s.d,s.threat end
		local _,threat,eta,box,d=box_near(unit,t,s.tracks)
		s.t,s.eta,s.box,s.d,s.threat=t,eta,box,d,threat
		return eta,box,d,threat
	end
	local function ready(hero,t)
		if NPC.IsStunned(hero) or NPC.IsChannellingAbility(hero)
			or NPC.HasModifier(hero,"modifier_dark_carnival_mystery_box_in_box") then return end
		local ms=Enum.ModifierState
		if (ms.MODIFIER_STATE_MUTED and NPC.HasState(hero,ms.MODIFIER_STATE_MUTED))
			or (ms.MODIFIER_STATE_HEXED and NPC.HasState(hero,ms.MODIFIER_STATE_HEXED))
			or (ms.MODIFIER_STATE_INVULNERABLE and NPC.HasState(hero,ms.MODIFIER_STATE_INVULNERABLE))
			or (ms.MODIFIER_STATE_COMMAND_RESTRICTED and NPC.HasState(hero,ms.MODIFIER_STATE_COMMAND_RESTRICTED))
			or (ms.MODIFIER_STATE_OUT_OF_GAME and NPC.HasState(hero,ms.MODIFIER_STATE_OUT_OF_GAME)) then return end
		local wind,found
		for slot=0,5 do
			local item=NPC.GetItemByIndex(hero,slot)
			local name=item and Ability.GetName(item)
			if name=="item_cyclone" or name=="item_wind_waker" then
				found=true
				if Ability.IsActivated(item) and not Ability.IsHidden(item) and Ability.IsCastable(item,NPC.GetMana(hero)) then
					if name=="item_cyclone" then return item end
					wind=item
				end
			end
		end
		if not found then B.no_box_eul_until=t+0.18 end
		return wind
	end
	local function airborne(hero)
		if NPC.HasModifier(hero,"modifier_eul_cyclone") or NPC.HasModifier(hero,"modifier_wind_waker_cyclone") then return true end
		local ms=Enum.ModifierState
		if NPC.IsStunned(hero) or (ms.MODIFIER_STATE_INVULNERABLE and NPC.HasState(hero,ms.MODIFIER_STATE_INVULNERABLE)) then
			for _,mod in ipairs(NPC.GetModifiers(hero) or {}) do
				if (Modifier.GetName(mod) or ""):find("cyclone",1,true) then return true end
			end
		end
		return false
	end
	local function lead()
		local lag=0
		if NetChannel and NetChannel.GetAvgLatency then
			for i=0,1 do
				local ok,n=pcall(NetChannel.GetAvgLatency,i)
				if ok and type(n)=="number" and n>0 then lag=lag+n end
			end
		end
		-- Leave time for the 150 ms cast receipt and the first fallback move.
		return 0.43+math.min(lag,0.22)
	end
	local function release()
		B.box_eul_hold=nil
		B.hold_box_native(false)
	end
	local function failed(t)
		B.box_eul_failed,B.box_eul_pending=t+0.9,nil
		B.swap_next,B._upd_next=0,0
		release()
	end
	function B.clear_box_eul()
		samples={}
		if B.box_eul_pending and sh.cyclone_until==B.box_eul_pending then sh.cyclone_until=nil end
		B.box_eul_pending,B.box_eul_failed,B.box_eul_hero,B.box_eul_at,B.no_box_eul_until=nil,nil,nil,nil,nil
		release()
	end
	function sh.box_self_save(hero,t)
		if final() and hero and hero==B.box_eul_hero and t>=B.box_eul_at and t<(B.no_box_eul_until or 0)
			and not B.box_eul_hold and not airborne(hero) then return false end
		if not final() or sh.in_airlock or not hero or not Entity.IsAlive(hero) or not ui.box_eul:Get()
			or not sh.box_items_allowed or not sh.box_items_allowed(t) then
			if B.box_eul_hero or B.box_eul_hold then B.clear_box_eul() end
			return false
		end
		if hero~=B.box_eul_hero or t<(B.box_eul_at or -1) then B.clear_box_eul() end
		B.box_eul_hero,B.box_eul_at=hero,t
		-- A successful API call or cooldown alone does not prove a self-lift.
		local lifted=airborne(hero)
		if lifted then
			if B.box_eul_pending then Log.Write("[Build] Ящик · подтверждён циклон на себе") end
			B.box_eul_pending,B.box_eul_failed=nil,nil
		elseif B.box_eul_pending and t>=B.box_eul_pending then
			Log.Write("[Build] Ящик · циклон не подтверждён, возвращаем выбранный свапер")
			failed(t)
			return false
		end
		if lifted or B.box_eul_pending then
			B.box_eul_hold=true
			B.hold_box_native(true)
			return true
		end
		if t<(B.box_eul_failed or 0) or t<(sh.cyclone_until or 0) or t<(sh.ally_cyclone_until or 0)
			or B.pending_swap or B.box_layout then release();return false end
		local item=ready(hero,t)
		if not item then release();return false end
		local eta,box,d,threat=sh.box_eta(hero,t)
		if not threat then release();return false end
		-- Reserve only the shuffle. Movement and the dodger remain available.
		B.box_eul_hold=true
		B.hold_box_native(true)
		if B.swap_native or not eta or eta>lead() then return false end
		local ok,result=pcall(Ability.CastTarget,item,hero,false,false,true,"dc_selfplay")
		if not ok or result==false then failed(t);return false end
		B.box_eul_pending=t+0.15
		sh.cyclone_until=B.box_eul_pending
		Log.Write(string.format("[Build] %.2f ящик #%d · %s на себя · дистанция %.0f · до контакта %.2f с",
			t,Entity.GetIndex(box),Ability.GetName(item),d,eta))
		return true
	end
	B.box_self_save=sh.box_self_save
	-- The combat controller may stop ticking while the hero is dead, under
	-- manual control, or outside the encounter. Never strand a paused widget.
	function B.check_box_hold(hero,t)
		if not B.box_eul_hero then return end
		if not final() or hero~=B.box_eul_hero or not Entity.IsAlive(hero) or sh.in_airlock or t<B.box_eul_at
			or B.box_eul_hold and (not ui.box_eul:Get() or not sh.box_items_allowed or not sh.box_items_allowed(t)) then
			B.clear_box_eul()
		elseif B.box_eul_pending and t>=B.box_eul_pending or t-B.box_eul_at>0.3 then
			if B.box_eul_hold and airborne(hero) then
				B.box_eul_at,B.box_eul_pending=t,nil
			elseif B.box_eul_pending then failed(t)
			else B.clear_box_eul() end
		end
	end
end

local function retry_swap(ps,t)
	local n=math.min(4,ps.failures+1)
	B.swap_retry[ps.idx]={failures=n,after=t+0.25*2^(n-1),src=ps.src}
	local layout=B.box_layout
	if layout and not ps.restore and ps.src<6 and ps.dst>=6 then
		layout.failed=(layout.failed or 0)+1
		layout.rejected=ps.dst
		if layout.failed<=2 then
			Log.Write(string.format("[Build] Ящик · %.2f нет подтверждения %s %d → Р%d за %.2f с",t,ps.bp_name,ps.src+1,ps.dst-5,t-ps.sent))
		end
		-- Back off across different items too. No delay for returning equipment.
		if layout.failed>=2 then layout.defer=t+math.min(0.7,0.17*(layout.failed-1)) end
	end
	B._swap_skip_sig=nil
end

local function send_swap(hero,best_bp,worst_main,t)
	local item_idx=Entity.GetIndex(best_bp.item)
	local hero_idx=Entity.GetIndex(hero)
	local retry=B.swap_retry[item_idx]
	if retry and t<retry.after then return end
	local current=NPC.GetItemByIndex(hero,worst_main.slot)
	if NPC.GetItemByIndex(hero,best_bp.slot)~=best_bp.item or current~=worst_main.item then return end
	local ps={from=best_bp.item,old=current,old_idx=current and Entity.GetIndex(current),
        manual=best_bp.equip,delta=(best_bp.keep or 0)-(worst_main.keep or 0),
        src=best_bp.slot,dst=worst_main.slot,idx=item_idx,bp_name=best_bp.name,old_name=worst_main.name,
		failures=retry and retry.failures or 0,sent=t}
	local hud=Panorama.GetPanelByName("DotaHud",false)
	if not (hud and hud:IsValid()) then return end
	local js=string.format(
		"try{var ot=(typeof dotaunitorder_t!=='undefined'&&dotaunitorder_t.DOTA_UNIT_ORDER_MOVE_ITEM)||19;var oi=(typeof PlayerOrderIssuer_t!=='undefined'&&PlayerOrderIssuer_t.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY)||3;if(typeof Game!=='undefined'&&Game.PrepareUnitOrders){Game.PrepareUnitOrders({OrderType:ot,TargetIndex:%d,AbilityIndex:%d,UnitIndex:%d,OrderIssuer:oi,Queue:false,ShowEffects:false});}}catch(e){}",
		math.floor(ps.dst),math.floor(item_idx),math.floor(hero_idx)
	)
	local ok,result=pcall(Engine.RunScript,js,hud)
	if ok and result~=false then
		B.pending_swap=ps
		B.swap_next=t+0.045
	else retry_swap(ps,t) end
end

-- Protect only free backpack slots. Never displace equipped items on return.
function B.keep_for_fight(hero,name)
	if name=="item_ultimate_scepter" or name=="item_ultimate_scepter_2" then
		local key=(NPC.GetUnitName(hero) or ""):gsub("_dc$","")
		return key=="npc_dota_hero_crystal_maiden" or key=="npc_dota_hero_largo"
	end
	return false
end

function B.swap_substitute(hero,name,item)
	return name and B.swap_rule(name)==4 and B.is_cap_item(name,item) and not B.keep_for_fight(hero,name)
end

-- Both the menu preview and the command use the same order. Equal
-- prices retain the actual slot order, even after a manual rearrangement.
-- Cache by active slot only. The preview and the actual move use the
-- same result without retaining past items or game objects.
local hp_slots={}
local hp_keys={"bonus_health","bonus_hp","bonus_strength","bonus_all_stats","bonus_str","strength","bonus_health_pct"}
local health_gear={item_octarine_core=true,item_bloodstone=true,item_heart=true,item_dc_trident=true,
	item_ultimate_scepter=true,item_skadi=true,item_satanic=true,item_black_king_bar=true,
	item_hydras_breath=true,item_power_treads=true}
-- Socket contents can change without changing an item's name or level.
-- One manager snapshot per interval, shared by preview and order selection.
local function hp_affix(idx)
	local hero,t=Heroes.GetLocal(),os.clock()
	local cache=B._hp_affixes
	local ttl=(B.swap_observation or B.box_layout) and 1.5 or 10
	if not cache or cache.hero~=hero or cache.changed~=B.socket_changed_at or t<cache.at or t-cache.at>=ttl then
		cache={hero=hero,changed=B.socket_changed_at,at=t}
		B._hp_affixes=cache
		local gm=B.game_mode()
		if gm then
			local by=(B.AUG or use("assets.dc_augments")).read_affix_manager(gm)
			for item,sockets in pairs(by) do
				for _,raw in pairs(sockets) do
					if raw=="item_dark_carnival_affix_event_npc_tiny_grow"
						or raw:match("^item_dark_carnival_affix_event_npc_splashy_plunge_str_")
						or raw:match("^item_dark_carnival_affix_event_npc_splashy_splash_str_") then
						cache[item]=true
						break
					end
				end
			end
		end
	end
	return cache[idx]==true
end
function B.swap_hp_bonus(slot,item,name)
	if health_gear[name] then return true end
	local stats=ITEM_DATA[name] and ITEM_DATA[name].s
	if stats and ((stats.str or 0)>0 or (stats.hp or 0)>0 or (stats.all or 0)>0) then return true end
	local idx=Entity.GetIndex(item)
	local entry=hp_slots[slot]
	local level=math.max(0,(Ability.GetLevel(item) or 1)-1)
	if entry and entry.id==idx and entry.name==name and entry.level==level then return entry.hp or hp_affix(idx) end
	local hp=false
	for _,key in ipairs(hp_keys) do
		local ok,v=pcall(Ability.GetLevelSpecialValueFor,item,key,level)
		if ok and type(v)=="number" and v>0 then hp=true;break end
	end
	hp_slots[slot]={id=idx,name=name,hp=hp,level=level}
	return hp or hp_affix(idx)
end

-- A controller setting is not proof of who issued an order. Observe actual
-- changes separately, including inventory managed outside this script.
function B.observe_swap(hero,stage,t)
	if not hero or (stage~="combat_15_cogliacci" and stage~="combat_16_cogliacci_transformed") then
		B.swap_observation=nil
		return
	end
	local mode=B.box_native_paused and "Umbrella/Eul" or B.swap_native and "Umbrella" or (B.swap_custom and ui.box_swap:Get() and "custom" or "off")
	local o=B.swap_observation
	if not o or o.hero~=hero or o.stage~=stage or t<o.at or mode~=o.mode then
		o={hero=hero,stage=stage,mode=mode}
		B.swap_observation=o
	elseif t-o.at<0.12 then return end
	o.at=t
	local hp=Entity.GetMaxHealth(hero) or 0
	-- The HP update can precede the inventory update by a few frames.
	if o.hp and hp<o.hp and (not o.drop_at or t-o.drop_at>0.6) then
		o.pre_drop,o.drop_at=o.hp,t
	end
	local changed,pack=false,false
	for i=0,8 do
		local item=NPC.GetItemByIndex(hero,i)
		local id=item and Entity.GetIndex(item)
		if id~=o[i] then
			changed=true
			if i>=6 then pack=true end
			o[i]=id
		end
	end
	if o.before and t>o.until_t then o.before=nil end
	if pack and o.hp and o.hp>0 then
		local recent=o.drop_at and t-o.drop_at<=0.6 and o.pre_drop or 0
		o.before,o.until_t=math.max(o.before or 0,o.hp,recent),t+9
	end
	if not o.hp or changed or math.abs(hp-o.logged)>=100 then
		local slots={}
		for i=0,8 do
			local item=NPC.GetItemByIndex(hero,i)
			slots[i+1]=item and Ability.GetName(item) or "-"
		end
		Log.Write(string.format("[Build] %.2f %s · режим %s · макс. HP %d · 1–6, Р1–3 [%s]",
			t,stage,mode,hp,table.concat(slots,",")))
		o.logged=hp
	end
	o.hp=hp
end

function B.box_plan(hero,layout,t)
	local list={}
	local slots=math.min(3,math.max(1,ui.swap_limit:Get()))-(layout and layout.current or 0)
	if slots<=0 then return list end
	for i=0,5 do
		local item=NPC.GetItemByIndex(hero,i)
		if item then
			local name=Ability.GetName(item)
			local retry=layout and B.swap_retry[Entity.GetIndex(item)]
			local data=ITEM_DATA[name]
			local rule=B.swap_rule(name)
			local allowed=rule==2 or (rule==0 and not ui.swap_only:Get() and not (data and data.boots)
				and not name:find("boots",1,true) and not name:find("satanic",1,true)
				and not name:find("armlet",1,true) and not B.keep_for_fight(hero,name)
				and not (ui.swap_health:Get() and B.swap_hp_bonus(i,item,name)))
			if allowed and (not layout or (layout[i] and layout[i].idx==Entity.GetIndex(item)))
				and B.is_cap_item(name,item) and (not retry or t>=retry.after) then
				local ok,cost=pcall(Item.GetCost,item)
				local price=B.item_cost(name,(ok and tonumber(cost)) or 0) or 0
				if rule==2 then price=price+100000 end
				list[#list+1]={slot=i,item=item,name=name,score=price}
			end
		end
	end
	table.sort(list,function(a,b)
		if a.score==b.score then return a.slot<b.slot end
		return a.score>b.score
	end)
	for i=#list,slots+1,-1 do list[i]=nil end
	return list
end

-- Accepted orders and server inventory snapshots are distinct. A delayed
-- update, rearrangement or manual swap can put an item in a different slot.
local function watch_pack(hero,layout,t)
	local count=0
	for slot=6,8 do
		local item=NPC.GetItemByIndex(hero,slot)
		if item then
			local id=Entity.GetIndex(item)
			local main=layout.main[id]
			if main and layout.owned[id]==Ability.GetName(item) then
				count=count+1
				local late=layout.late[id]
				if late then
					-- The game applied an order past the confirmation window.
					layout.late[id],B.swap_retry[id]=nil,nil
					layout.hidden=layout.hidden+1
					layout.failed,layout.rejected,layout.defer=nil,nil,nil
					Log.Write(string.format("[Build] Ящик · %.2f подтверждение %s через %.2f с",t,late.bp_name,t-late.sent))
				end
				if not layout.seen[id] then
					layout.seen[id]=true
				-- Retain only confirmed names and their original 1-based slots.
				layout.sheltered=layout.sheltered or {}
				layout.sheltered[main]=layout.owned[id]
					layout.seen_count=layout.seen_count+1
					if not layout.sent[id] or layout.sent[id]~=slot then
						Log.Write(string.format("[Build] Ящик · найден %s из %d в Р%d, ожидали %s",
							layout.owned[id],main,slot-5,layout.sent[id] and "Р"..(layout.sent[id]-5) or "без команды"))
					end
				end
			end
		end
	end
	layout.current=count
	layout.peak=math.max(count,layout.peak)
end

local function shelter(hero,t)
	local layout=B.box_layout
	if layout.defer and t<layout.defer then return end
	-- Reserve the moving item and destination for one retry interval.
	-- A second MOVE_ITEM could otherwise displace the first one.
	if t<(layout.grace or 0) or layout.current>=ui.swap_limit:Get() then return end
	local dst,spare
	for i=6,8 do
		local item=NPC.GetItemByIndex(hero,i)
		if not item then
			if i~=layout.rejected then dst={slot=i,name="<empty>"}; break end
			spare={slot=i,name="<empty>"}
		end
		local name=item and Ability.GetName(item)
		if item and B.swap_substitute(hero,name,item)
			and not layout.owned[Entity.GetIndex(item)] then
			-- Only an explicitly marked backpack item may be exposed to theft.
			local price=B.item_cost(name,0) or 0
			if not dst or price<dst.price then dst={slot=i,item=item,name=name,price=price} end
		end
	end
	if spare and (not dst or dst.item) then dst=spare end
	if not dst then
		if not layout.warned and layout.hidden==0 then
			layout.warned=true
			Log.Write("[Build] Ящик: нет свободных мест или разрешённой подмены в рюкзаке")
		end
		return
	end
	local best=B.box_plan(hero,layout,t)[1]
	if best then
		if dst.item then
			local idx=Entity.GetIndex(dst.item)
			layout.owned[idx]=dst.name
			layout[dst.slot]={idx=idx,name=dst.name}
		end
		send_swap(hero,best,dst,t)
		if B.pending_swap then
			layout.late[B.pending_swap.idx]=nil
			layout.sent[B.pending_swap.idx]=dst.slot
			layout.orders=layout.orders+1
		end
		if dst.item and not B.pending_swap then
			layout.owned[Entity.GetIndex(dst.item)],layout[dst.slot]=nil,nil
		end
	end
end

-- Keep the pre-wave layout even if the game drops a stolen item into
-- another free main slot. Only exchange two items from this snapshot.
local function recover_layout(hero,t)
	local layout=B.box_layout
	if not layout then return false end
	if t>layout.expires then
		B.swap_report={hero=hero,at=t,timeout=true,peak=layout.peak or 0,
			items=layout.sheltered,orders=layout.orders,confirmed=layout.hidden,resumes=layout.resumes,locked=layout.restore_lock}
		Log.Write(string.format("[Build] %.2f истекло время ожидания исходных предметов",t))
		B.box_layout=nil
		return false
	end
	local misplaced,missing=false,false
	-- Snapshot once. The same item can move between two polls, and a
	-- player may occupy its old slot with an item outside the snapshot.
	local at,by_id,spare={},{},nil
	for slot=0,8 do
		local item=NPC.GetItemByIndex(hero,slot)
		at[slot]=item
		if item then by_id[Entity.GetIndex(item)]=slot
		elseif slot<6 and not layout[slot] and spare==nil then spare=slot end
	end
	local choices={}
	for dst=0,8 do
		local original=layout[dst]
		if original then
			local cur=at[dst]
			if not cur or Entity.GetIndex(cur)~=original.idx or Ability.GetName(cur)~=original.name then
				local slot=by_id[original.idx]
				local src=slot and Ability.GetName(at[slot])==original.name and {slot=slot,item=at[slot],name=original.name}
				if not src then
					if dst<6 then missing=true end
				else
					misplaced=true
					local retry=B.swap_retry[original.idx]
					local other=cur and layout.owned[Entity.GetIndex(cur)]
					if (not retry or t>=retry.after) and (not cur or other==Ability.GetName(cur)) then
						local score=(dst<6 and 8 or 0)+(not cur and 4 or 0)+(src.slot>=6 and 2 or 0)
						if not choices.score or score>choices.score then
							choices={score=score,src=src,dst={slot=dst,item=cur,name=cur and other or "<empty>"}}
						end
					elseif dst<6 and src.slot>=6 and spare and not other and layout.seen[original.idx]
						and (not retry or t>=retry.after) and not choices.score then
						choices={score=0,src=src,dst={slot=spare,name="<empty>"},redirect=dst}
					end
				end
			end
		end
	end
	if choices.src then
		send_swap(hero,choices.src,choices.dst,t)
		if B.pending_swap then
			if choices.redirect then
				local old,new=choices.redirect,choices.dst.slot
				layout[new],layout[old]=layout[old],nil
				layout.main[B.pending_swap.idx]=new+1
				layout.redirected=true
				Log.Write(string.format("[Build] Слот %d занят вручную, возврат в свободный слот %d",old+1,new+1))
			end
			if not layout.return_at then
				layout.return_at=t
				Log.Write(string.format("[Build] %.2f начало возврата, без угрозы %.2f с%s",t,t-(layout.clear or t),layout.series and " (серия)" or ""))
			end
			B.pending_swap.restore=true
		end
		return true
	end
	if not misplaced and not missing then
		if t<(layout.grace or 0) and next(layout.late) then return true end
		if layout.hidden>0 or layout.seen_count>0 or layout.orders>0 then
			local hp=Entity.GetMaxHealth(hero)
			B.swap_report={hero=hero,at=t,peak=layout.peak,resumes=layout.resumes,
				items=layout.sheltered,orders=layout.orders,confirmed=layout.hidden,elapsed=t-(layout.clear or t),redirected=layout.redirected,
				locked=math.min(layout.restore_lock or 0,t-(layout.clear or t))}
			if layout.peak==0 then
				Log.Write(string.format("[Build] %.2f ящик · ни один перенос не подтверждён, команд %d",t,layout.orders))
			else
				Log.Write(string.format("[Build] %.2f раскладка восстановлена, переносов в рюкзак %d, возврат %.2f с, максимум HP %d/%d",
					t,layout.hidden,t-(layout.clear or t),hp,layout.hp))
			end
			Log.Write(string.format("[Build] Ящик · команд %d, подтверждено %d, в рюкзаке замечено %d, одновременно %d, контроль %.2f с, всего %.2f с, блокировка возврата %.2f с, повторных угроз при возврате %d",
				layout.orders,layout.hidden,layout.seen_count,layout.peak,layout.locked,t-layout.started,B.swap_report.locked,layout.resumes or 0))
			if hp<layout.hp and layout.peak>0 then B.box_recovery={at=t,hp=layout.hp} end
		end
		B.box_layout=nil
	end
	return misplaced or missing
end

function B.try_swap_backpack(drain_only,organize)
	local enabled=not drain_only and selfplay_on() and
        ((not organize and B.swap_custom) or (organize and shop_open() and B.shop_swap_enabled()))
	-- Changing modes must still settle the moves started by our controller.
	if not enabled and not (B.box_layout or B.pending_swap) then return end
	local protect=enabled and not organize and ui.box_swap:Get()
	local auto=enabled and ui.auto_swap:Get()
	local hero=Heroes.GetLocal()
	if not hero or not Entity.IsAlive(hero) or (shop_open() and not organize) then
		if B.box_layout then B.box_layout.paused=true end
		return
	end
	local t=GameRules.GetGameTime()
	if enabled and not organize and not B.pending_swap and not B.box_layout then
		if B.box_self_save(hero,t) or B.box_eul_hold then return end
	end
	if hero~=B.swap_hero or t<(B.swap_last or -1) then
		B.retirable,B.retire_pending=nil,nil
        B.swap_hero,B.swap_origin,B.swap_retry,B.box_layout=hero,{},{},nil
		B.pending_swap,B._swap_skip_sig,B.swap_next,B.box_until=nil,nil,0,nil
		B.box_tracks,B.box_recovery,B.swap_report={},nil,nil
	end
	if t<B.swap_next then return end
	local check=B.box_recovery
	if check and not B.box_layout then
		local hp=Entity.GetMaxHealth(hero)
		if hp>=check.hp or t-check.at>=9 then
			Log.Write(string.format("[Build] %.2f через %.2f с после возврата максимум HP %d/%d",t,t-check.at,hp,check.hp))
			B.box_recovery=nil
		end
	end
	if not (protect or auto or B.pending_swap or B.box_layout or B.box_recovery) then return end
	B.swap_last,B.swap_next=t,t+((B.pending_swap or B.box_layout) and 0.045 or 0.14)
	local free={}
	for slot=0,5 do
		local item=NPC.GetItemByIndex(hero,slot)
		if item then
			local idx=Entity.GetIndex(item)
			B.swap_origin[slot]={idx=idx,name=Ability.GetName(item),seen=t}
			local retry=B.swap_retry[idx]
			if retry and (retry.src~=slot or t>retry.after+5) then B.swap_retry[idx]=nil end
		else
			free[#free+1]=slot
		end
	end
	if B.box_layout then
		if B.box_layout.paused then
			B.box_layout.expires=math.max(B.box_layout.expires,t+3)
			B.box_layout.paused=nil
		end
		watch_pack(hero,B.box_layout,t)
	end
	local ps=B.pending_swap
	if ps then
		local cur=NPC.GetItemByIndex(hero,ps.dst)
		if cur and Entity.GetIndex(cur)==ps.idx and Ability.GetName(cur)==ps.bp_name then
			B.replaced(hero,ps,cur,t)
            if ps.src and ps.src<6 and ps.dst<6 then
				Log.Write(string.format("[Build] Вернул %s из слота %d в %d",ps.bp_name,ps.src,ps.dst))
			elseif ps.dst>=6 and ps.src<6 and not ps.restore then
				if B.box_layout then
					B.box_layout.hidden=B.box_layout.hidden+1
					B.box_layout.failed,B.box_layout.rejected,B.box_layout.defer=nil,nil,nil
				end
				Log.Write(string.format("[Build] Убрал %s в рюкзак, слот %d",ps.bp_name,ps.dst))
			else
				Log.Write(string.format("[Build] Переложил %s из рюкзака в слот %d вместо %s",ps.bp_name,ps.dst,ps.old_name))
			end
			B.swap_retry[ps.idx]=nil
		elseif t-ps.sent<(B.box_layout and 0.38 or 0.85) and (not cur or Ability.GetName(cur)==ps.old_name) then
			return
		else
			local layout=B.box_layout
			-- A delayed update may report a different backpack destination.
			local source=NPC.GetItemByIndex(hero,ps.src)
			if source and Entity.GetIndex(source)==ps.idx and Ability.GetName(source)==ps.bp_name then
				if layout and not ps.restore and ps.dst>=6 and ps.src<6 then
					layout.late[ps.idx]=ps
					layout.grace=t+0.24
				end
				retry_swap(ps,t)
			end
		end
		B.pending_swap=nil
		B._swap_skip_sig=nil
	end

-- Check backpack slots 6..8 BEFORE reading Panorama grid so empty backpacks cost 0ms!
	local bp_cands,restore,reserved,prefer={},nil,false,false
	for slot=6,8 do
		local it=NPC.GetItemByIndex(hero,slot)
		if it then
			local name,idx=Ability.GetName(it),Entity.GetIndex(it)
			local retry=B.swap_retry[idx]
			local consumable=name=="item_moon_shard" or name=="item_aghanims_shard" or name=="item_ultimate_scepter_roshan"
			local rule=B.swap_rule(name)
			if not consumable and B.is_cap_item(name,it) and rule~=1 and rule~=4 and (not ui.equip_only:Get() or rule==3) then
				local ready=not retry or t>=retry.after
				local candidate={slot=slot,item=it,name=name,equip=rule==3}
				for _,dst in ipairs(free) do
					local old=B.swap_origin[dst]
					if old and old.idx==idx and old.name==name and t-old.seen<60 then
						reserved=true
						if ready and (not restore or old.seen>restore.seen) then restore={entry=candidate,dst=dst,seen=old.seen} end
					end
				end
				if ready and (candidate.equip or (not B.is_raw_component(name) and not B.EARLY_JUNK[name])) then
					bp_cands[#bp_cands+1]=candidate
					prefer=prefer or candidate.equip
				end
			end
		end
	end
	local blocked=NPC.IsStunned(hero) or NPC.IsChannellingAbility(hero)
	if blocked and not B.box_layout then return end
	local near,threat=false,false
	if protect or B.box_layout or (organize and auto) then near,threat=box_near(hero,t) end
    if organize and (near or threat or t<(B.box_until or 0)) then return end
	if threat then
		local delay=box_clearance(t)
		-- Once a series starts, keep the same delay for the tail of the
		-- last box. Ignore a stale track from a previous layout.
		if B.box_layout and delay>0.27 then B.box_layout.series=true end
		if B.box_layout and B.box_layout.series then delay=0.72 end
		B.box_until=math.max(B.box_until or 0,t+delay)
	end
	if B.box_layout then
		local layout=B.box_layout
		-- A substitute may still be in the backpack on timeout. Keep the
		-- original pair until the same grace window as the delayed main item.
		if t>=(layout.grace or 0) then
			for idx,late in pairs(layout.late) do
				local old=layout[late.dst]
				local cur=old and NPC.GetItemByIndex(hero,late.dst)
				if cur and Entity.GetIndex(cur)==old.idx and Ability.GetName(cur)==old.name then
					layout.owned[old.idx],layout[late.dst]=nil,nil
				end
				layout.late[idx]=nil
			end
		end
		if threat then
			if layout.return_at then
				Log.Write(string.format("[Build] %.2f ящик при возврате через %.2f с, в рюкзаке %d",t,t-layout.return_at,layout.current))
				layout.return_at=nil
				layout.resumes=(layout.resumes or 0)+1
			end
			layout.restore_lock=0
		end
		if blocked then
			layout.locked_since=layout.locked_since or t
			if threat then
				layout.expires,layout.clear=t+15,nil
			else layout.clear=layout.clear or t end
			return
		end
		if layout.locked_since then
			layout.expires=math.max(layout.expires,t+3)
			if layout.clear and not threat then
				layout.restore_lock=(layout.restore_lock or 0)+t-math.max(layout.locked_since,layout.clear)
			end
			layout.locked=layout.locked+t-layout.locked_since
			layout.locked_since=nil
		end
	end
	-- A mode change cancels future shelter orders. Never expose the items
	-- already in our care until the theft window closes.
	if threat and not protect and B.box_layout then
		B.box_layout.expires,B.box_layout.clear=t+15,nil
		B.swap_next=t+0.045
		return
	end
	if threat then
		if not B.box_layout then
			-- A second box can arrive before the first set of item bonuses reactivates.
			local baseline=Entity.GetMaxHealth(hero)
			if check and check==B.box_recovery and t>=check.at and t-check.at<9 then
				baseline=math.max(baseline,check.hp)
			end
			local layout={owned={},guard_last=not reserved or #free<5,hp=baseline,hidden=0,
				main={},sent={},seen={},late={},orders=0,seen_count=0,peak=0,current=0,locked=0,started=t,
			series=B.box_until>t+0.28}
			for i=0,5 do
				local original=B.swap_origin[i]
				if original and t-original.seen<=0.4 then
					layout[i],layout.owned[original.idx]=original,original.name
					layout.main[original.idx]=i+1
				end
			end
			B.box_layout=layout
			watch_pack(hero,layout,t)
		end
		B.box_layout.expires,B.box_layout.clear=t+15,nil
		B.swap_next=t+0.045
		-- An empty MAIN slot does not consume any backpack capacity.
		if #free<5 or (#free==5 and B.box_layout.guard_last) then shelter(hero,t) end
		return
	end
	if B.box_layout then B.box_layout.clear=B.box_layout.clear or t end
	if B.box_layout and t<(B.box_until or 0) then return end
	if recover_layout(hero,t) then return end
	if near or not auto then return end
	if not restore and (reserved or #bp_cands==0) then B._swap_skip_sig=nil return end
	if restore then
		send_swap(hero,restore.entry,{slot=restore.dst,name="<empty>"},t)
		return
	end
	-- An empty slot must stay eligible even when the inventory signature
	-- has not changed after a failed order or a second theft.
	if #free>0 then B._swap_skip_sig=nil end
	local inv_sig_sw = (organize and "shop:" or "field:") .. (B.inv_signature and B.inv_signature() or "") .. "@" .. tostring(B.socket_changed_at or 0)
	-- Affix visibility may change without an inventory or socket event.
    -- Recheck shop decisions after a short delay; keep the field cache unchanged.
    if B._swap_skip_sig == inv_sig_sw and (not organize or t < (B._shop_skip_until or 0)) then return end
    if organize then B._shop_skip_until=t+0.5 end

	-- Scan main slots 0..5 FIRST (cheap C++ calls) so we skip Panorama read_grid(true) & combat scans when nothing is swappable!
	local has_empty_main = false
	local any_maybe_swappable = false
	local boots_main = 0
	for slot = 0, 5 do
		local it = NPC.GetItemByIndex(hero, slot)
		if not it then
			has_empty_main = true
		else
			local nm = Ability.GetName(it)
			local d = nm and ITEM_DATA[nm]
			local is_b = d and d.boots == true
			if is_b then boots_main = boots_main + 1 end
			local is_aghs = (nm == "item_ultimate_scepter" or nm == "item_ultimate_scepter_2" or nm == "item_ultimate_scepter_roshan")
			local rule=nm and B.swap_rule(nm)
			if nm and not is_aghs and (rule==0 or rule==4) then
				local ok_c, ic = pcall(Item.GetCost, it)
				local mc = B.item_cost(nm, (ok_c and tonumber(ic)) or 1500)
				if organize or prefer or B.is_raw_component(nm) or (B.SEMI_COMPONENTS and B.SEMI_COMPONENTS[nm] == true)
					or (B.EARLY_JUNK and B.EARLY_JUNK[nm] == true) or mc < 2600 or is_b then
					any_maybe_swappable = true
				end
			end
		end
	end
	if not has_empty_main and not any_maybe_swappable then
		B._swap_skip_sig = inv_sig_sw
		return
	end

	-- Check if hero is currently in combat (swapping non-empty slots mid-fight triggers a 6s backpack CD!)
	local in_combat = false
	if not has_empty_main then
		local sh_sw = use("assets.dc_shared")
		if not (sh_sw and sh_sw.in_airlock) then
			local fight_sw = use("assets.dc_fight")
			local hpos = Entity.GetAbsOrigin(hero)
			if fight_sw and fight_sw.enemies and hpos and #(fight_sw.enemies(hero, hpos, 1600) or {}) > 0 then
				in_combat = true
			end
		end
		-- In combat with no empty active slot, never touch read_grid() or swap anything!
		if in_combat then return end
	end

	local v = B.stats_view()
	local prof = hero_profile(v)

	-- Bonus value for already-socketed augments so augmented items (e.g. Mekansm w/ 2 gems) move out of backpack into 0..5!
	local sock_bonus, sock_filled, observed = {}, {}, {}
	local gv = read_grid(true)
	if gv and gv.cells then
		for _, cell in ipairs(gv.cells) do
			local filled = 0
            if cell.slot~=nil and cell.sockets then observed[cell.slot]=true end
            for _, sk in ipairs(cell.sockets or {}) do
				if not sk.empty then
					filled = filled + ((sk.rarity or 1) >= 3 and 2 or 1)
				end
			end
			if filled > 0 then
				sock_filled[cell.slot] = filled
				sock_bonus[cell.slot] = filled * 340
			end
		end
	end

	-- Manager occupancy wins even when the hidden grid is stale. A complete
    -- manager row also lets us sort safely without a rendered grid cell.
    if organize then
        local lib=B.AUG or use("assets.dc_augments")
        local by,_,counts,ids=lib.read_affix_manager(B.game_mode())
        for slot=0,5 do
            local equipped=NPC.GetItemByIndex(hero,slot)
            local idx=equipped and Entity.GetIndex(equipped)
            if idx then
                if counts and counts[idx]~=nil then observed[slot]=true end
                if (ids and ids[idx] and next(ids[idx])) or (by and by[idx] and next(by[idx])) then
                    sock_filled[slot]=math.max(sock_filled[slot] or 0,1)
                end
            end
        end
    end
    local function destination(candidate)
        local worst_main
        for slot = 0, 5 do
            local it = NPC.GetItemByIndex(hero, slot)
            if not it then
                worst_main = {slot = slot, name = "<empty>", keep = 0, cost = 0, replaceable = true}
                break
            end
            if not in_combat and not candidate.offbuild_relic then
                local name = Ability.GetName(it)
                local is_b = ITEM_DATA[name] and ITEM_DATA[name].boots == true
                -- Shop only: a finished upgrade may displace a lower-value unsocketed core.
                -- Outside the shop preserve the previous candidate policy.
                local is_aghs = (name == "item_ultimate_scepter" or name == "item_ultimate_scepter_2" or name == "item_ultimate_scepter_roshan")
                local ok_c, ic = pcall(Item.GetCost, it)
                local mc = B.item_cost(name, (ok_c and tonumber(ic)) or 1500)
                local is_weak_or_part = B.is_raw_component(name) or (B.SEMI_COMPONENTS and B.SEMI_COMPONENTS[name] == true)
                    or (B.EARLY_JUNK and B.EARLY_JUNK[name] == true) or (mc < 2600 and (sock_filled[slot] or 0) == 0)
                local dup_boot_swap = candidate.boots and is_b and (sock_filled[slot] or 0) == 0
                local rule=B.swap_rule(name)
                local upgrade = organize and observed[slot] and (candidate.cost or 0)>=2400
                    and not B.is_raw_component(candidate.name) and not (B.SEMI_COMPONENTS and B.SEMI_COMPONENTS[candidate.name])
                    and not B.EARLY_JUNK[candidate.name]
                local allowed = is_weak_or_part or dup_boot_swap or upgrade
                if organize and (sock_filled[slot] or 0)>0 then allowed=false end
                if not is_aghs and (rule==0 or rule==4) and (candidate.equip or allowed) then
                    local k = B.keep_score(name, prof, v, nil) + (sock_bonus[slot] or 0)
                    if candidate.boots and boots_main>0 then
                        if is_b and (not worst_main or k < worst_main.keep) then
                            worst_main = {slot = slot, name = name, keep = k, cost = mc}
                        end
                    elseif not (is_b and boots_main <= 1) then
                        if not worst_main or k < worst_main.keep then
                            worst_main = {slot = slot, name = name, keep = k, cost = mc}
                        end
                    end
                end
            end
        end
        if worst_main and (candidate.equip or worst_main.name=="<empty>" or
            (candidate.cost>=2400 and candidate.keep>=worst_main.keep+500)) then
            return worst_main
        end
    end
    local best_bp,worst_main
    for _,bc in ipairs(bp_cands) do
        local off = ACH and ACH.is_relic and ACH.is_relic(bc.name) and not (v and v.path and v.path[bc.name]) and not B.plan_index(bc.name)
        if bc.equip or has_empty_main or not off then
            local value=B.keep_score(bc.name,prof,v,nil)+(sock_bonus[bc.slot] or 0)+(bc.equip and 1000000 or 0)
            local candidate={slot=bc.slot,item=bc.item,name=bc.name,keep=value,cost=B.item_cost(bc.name,0) or 0,
                equip=bc.equip,offbuild_relic=not bc.equip and off,boots=ITEM_DATA[bc.name] and ITEM_DATA[bc.name].boots==true}
            if organize and not has_empty_main then
                local dest=destination(candidate)
                if dest then
                    local gain=value-dest.keep
                    if not best_bp or (bc.equip and not best_bp.equip) or
                       ((not bc.equip)==(not best_bp.equip) and gain>best_bp.keep-worst_main.keep) then
                        best_bp,worst_main=candidate,dest
                    end
                end
            elseif not best_bp or value>best_bp.keep then
                best_bp=candidate
            end
        end
    end
    if best_bp and not worst_main then worst_main=destination(best_bp) end
    if not worst_main then
        B._swap_skip_sig=inv_sig_sw
        return
    end

	worst_main.item=NPC.GetItemByIndex(hero,worst_main.slot)
	if worst_main.name=="<empty>" and worst_main.item then return end
	if worst_main.name~="<empty>" and (not worst_main.item or Ability.GetName(worst_main.item)~=worst_main.name) then return end
	send_swap(hero,best_bp,worst_main,t)
    if organize and B.pending_swap then B.pending_swap.shop_sort=true end
end

B.REROLL_JS_1 = [[
try {
  var root = $.GetContextPanel();
  if (root && root.id !== 'RerollItem' && root.FindChildTraverse) {
    var found = root.FindChildTraverse('RerollItem');
    if (found) root = found;
  }
  if (root && root.IsValid && root.IsValid()) {
    var target = null;
    var walk = function(p, depth) {
      if (!p || depth > 5 || target) return;
      if (p.visible === false) return;
      var pt = p.paneltype || '';
      var pid = (p.id || '').toLowerCase();
      if (p !== root && (pt === 'Button' || pt === 'TextButton' || pid.indexOf('button') !== -1 || pid.indexOf('btn') !== -1)) {
        if (p.enabled !== false && (!p.BHasClass || !p.BHasClass('Disabled'))) {
          target = p;
          return;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), depth + 1);
    };
    walk(root, 0);
    $.DispatchEvent('Activated', target || root, 'mouse');
  }
} catch (e) {}
]]

B.REROLL_JS_2 = [[
try {
  var root = $.GetContextPanel();
  if (root && root.id !== 'RerollItem' && root.FindChildTraverse) {
    var found = root.FindChildTraverse('RerollItem');
    if (found) root = found;
  }
  if (root && root.IsValid && root.IsValid()) {
    $.DispatchEvent('Activated', root, 'mouse');
    var n = root.GetChildCount ? root.GetChildCount() : 0;
    for (var i = 0; i < n; i++) {
      var ch = root.GetChild(i);
      if (ch && ch.visible !== false && ch.enabled !== false) {
        var pt = ch.paneltype || '';
        if (pt === 'Button' || pt === 'TextButton') {
          $.DispatchEvent('Activated', ch, 'keyboard');
          break;
        }
      }
    }
  }
} catch (e) {}
]]

function B.shop_signature()
	local parts = {}
	for _, o in ipairs(shop.offers or {}) do
		parts[#parts + 1] = tostring(o.item or "?") .. ":" .. tostring(o.cost or o.price or 0)
	end
	for _, e in ipairs((shop.specials and shop.specials.scrolls) or {}) do
		parts[#parts + 1] = "s:" .. tostring(e.aug and e.aug.ability or "?") .. ":" .. tostring(e.price or 0)
	end
	for _, e in ipairs((shop.specials and shop.specials.offers) or {}) do
		parts[#parts + 1] = "o:" .. tostring(e.item or "?") .. ":" .. tostring(e.price or 0)
	end
	parts[#parts + 1] = "r:" .. tostring(shop.specials and shop.specials.reroll or -1)
	if shop.specials and shop.specials.free_left then
		parts[#parts+1]="free:"..tostring(shop.specials.free_left)
	end
	return table.concat(parts, "|")
end

function B.free_total_slots()
	local hero = Heroes.GetLocal()
	if not hero then return 0 end
	local free = 0
	for slot = 0, 8 do
		if not NPC.GetItemByIndex(hero, slot) then free = free + 1 end
	end
	return free
end

-- NOTE: dispatch Activated ONCE only (double-dispatching on child + parent toggles pin ON then OFF!).
B.TOGGLE_PIN_JS = [[
try {
  var p = $.GetContextPanel();
  if (p && p.IsValid && p.IsValid()) {
    var target = p;
    var pt = p.paneltype || '';
    if (pt !== 'Button' && pt !== 'ToggleButton' && p.GetChildCount) {
      var n = p.GetChildCount();
      for (var i = 0; i < n; i++) {
        var ch = p.GetChild(i);
        if (ch && ch.visible !== false) {
          var ct = ch.paneltype || '';
          if (ct === 'Button' || ct === 'ToggleButton') { target = ch; break; }
        }
      }
    }
    $.DispatchEvent('Activated', target, 'mouse');
  }
} catch (e) {}
]]

function B.toggle_pin_by_slot_js(slot_idx, mode)
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not (hud and hud:IsValid()) then return false end
	local js = string.format([[
try {
  var hud = $.GetContextPanel();
  var c = hud && hud.FindChildTraverse ? hud.FindChildTraverse('BasicItemsContainer') : null;
  var card = c && c.GetChild ? c.GetChild(%d) : null;
  var mode = %d;
  if (card && card.visible !== false) {
    var cr = card.GetPositionWithinWindow ? card.GetPositionWithinWindow() : {x: 0, y: 0};
    var cw = card.actuallayoutwidth || 280;
    var found = null, btnFallback = null, geomFallback = null;
    var walk = function(p, d) {
      if (!p || d > 6 || p.visible === false) return;
      var pid = (p.id || '').toLowerCase();
      if (pid === 'itemcomponentcontainer') return;
      var pt = p.paneltype || '';
      var hasCls = p.BHasClass && (p.BHasClass('PinButton') || p.BHasClass('LockButton') || p.BHasClass('Pin')
        || p.BHasClass('PinToggle') || p.BHasClass('PinIcon') || p.BHasClass('FreezeButton'));
      if (pid.indexOf('pin') !== -1 || pid.indexOf('lock') !== -1 || pid.indexOf('freeze') !== -1 || pid.indexOf('keep') !== -1 || hasCls) {
        if (pt === 'Button' || pt === 'ToggleButton' || pt === 'TextButton') { found = p; return; }
        if (!found) found = p;
      }
      var w = p.actuallayoutwidth || 0, h = p.actuallayoutheight || 0;
      if (!btnFallback && (pt === 'Button' || pt === 'ToggleButton' || pt === 'TextButton') && w >= 14 && w <= 72 && h >= 14 && h <= 72) {
        btnFallback = p;
      }
      if (!geomFallback && pt !== 'Label' && pt !== 'DOTAItemImage' && w >= 18 && w <= 52 && h >= 18 && h <= 52 && Math.abs(w - h) <= 10) {
        var pp = p.GetPositionWithinWindow ? p.GetPositionWithinWindow() : {x: 0, y: 0};
        var relY = pp.y - cr.y;
        var relCx = Math.abs((pp.x + w * 0.5) - (cr.x + cw * 0.5));
        if (relY >= 14 && relY <= 130 && relCx <= cw * 0.30) {
          geomFallback = p;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
    };
    walk(card, 0);
    var tgt = found || btnFallback || geomFallback;
    if (tgt && mode === 2 && tgt.GetParent) {
      var par = tgt.GetParent();
      if (par && par !== card && (par.paneltype === 'Button' || par.paneltype === 'ToggleButton' || (par.actuallayoutwidth || 999) <= 90)) {
        tgt = par;
      }
    }
    if (tgt) {
      $.DispatchEvent('Activated', tgt, 'mouse');
    }
  }
} catch (e) {}
]], math.floor(slot_idx or 0), math.floor(mode or 1))
	return click(js,hud)
end

-- Auto-click helper for "CRAFTABLE FROM INVENTORY:" recipe buttons (fallback when recipe ID is unknown)
B.BUY_CRAFT_JS = [[
(function() {
try {
  var root = $.GetContextPanel();
  var badRe = /(life|reroll|refresh|replace|tome|socket|scroll|enchant|lock|pin|tool|жизн|обнов|переброс|заменит|сменит|свиток|свитк|сокет|ячейк|реролл|книг|фолиант|примочк|закреп)/i;
  var isBad = function(p) {
    if (!p) return false;
    var s = String(p.id || '') + ' ' + String(p.className || '');
    if (badRe.test(s)) return true;
    if (p.paneltype === 'Label' && p.text && badRe.test(String(p.text))) return true;
    return false;
  };
  var hasBadTree = function(p, d) {
    if (!p || d > 4) return false;
    if (isBad(p)) return true;
    var n = p.GetChildCount ? p.GetChildCount() : 0;
    for (var i = 0; i < n; i++) {
      if (hasBadTree(p.GetChild(i), d + 1)) return true;
    }
    return false;
  };
  if (root && root.IsValid && root.IsValid() && root.visible !== false) {
    var anc = root;
    for (var k = 0; k < 3 && anc; k++) {
      if (isBad(anc)) return;
      anc = anc.GetParent ? anc.GetParent() : null;
    }
    var tgt = root;
    var pt = root.paneltype || '';
    if (pt !== 'Button' && pt !== 'TextButton' && pt !== 'ToggleButton' && root.GetChildCount) {
      var walk = function(p, d) {
        if (!p || d > 3 || tgt !== root || p.visible === false || isBad(p)) return;
        var ct = p.paneltype || '';
        if ((ct === 'Button' || ct === 'TextButton' || ct === 'ToggleButton') && p.enabled !== false && !hasBadTree(p, 0)) {
          tgt = p; return;
        }
        var n = p.GetChildCount ? p.GetChildCount() : 0;
        for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
      };
      walk(root, 0);
    }
    if (hasBadTree(tgt, 0)) return;
    $.DispatchEvent('Activated', tgt, 'mouse');
  }
} catch (e) {}
})();
]]

-- Auto-click helper for "CRAFTABLE FROM INVENTORY:" recipe buttons (Way 2: root search by itemname / price / index)
function B.buy_craft_by_root_js(craft_idx, item_name, price)
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not (hud and hud:IsValid()) then return false end
	local safe_name = tostring(item_name or ""):gsub("[^%w_]", "")
	local js = string.format([[
(function() {
try {
  var hud = $.GetContextPanel();
  var basic = hud && hud.FindChildTraverse ? hud.FindChildTraverse('BasicItemsContainer') : null;
  if (!basic) return;
  var root = basic;
  for (var k = 0; k < 5; k++) {
    if (!root.GetParent || !root.GetParent()) break;
    root = root.GetParent();
    var rid = (root.id || '').toLowerCase();
    if (rid.indexOf('shop') !== -1 && rid.indexOf('container') === -1) break;
  }
  var skip = {'BasicItemsContainer':1,'EnchantmentScrollsContainer':1,'LimitedTimeOffersContainer':1,'LifeItem':1,'RerollItem':1};
  var badRe = /(life|reroll|refresh|replace|tome|socket|scroll|enchant|lock|pin|tool|жизн|обнов|переброс|заменит|сменит|свиток|свитк|сокет|ячейк|реролл|книг|фолиант|примочк|закреп)/i;
  var box = null, foundHdr = false;
  var cids = [
    'CraftableItemsContainer','CraftableFromInventory','CraftableContainer','InventoryCraftContainer',
    'CraftableRecipesContainer','CraftableItems','RecipeUpgradesContainer','UpgradeItemsContainer',
    'InventoryUpgradesContainer','AvailableUpgradesContainer','AvailableRecipesContainer',
    'CombineItemsContainer','QuickCraftContainer','QuickUpgradeContainer','OwnedRecipesContainer',
    'ShopCraftableContainer','BottomCraftContainer','CraftableRow','CraftableRecipes','RecipeBar','CraftableBar'
  ];
  for (var ci = 0; ci < cids.length; ci++) {
    var cp = root.FindChildTraverse ? root.FindChildTraverse(cids[ci]) : null;
    if (cp && cp.visible !== false) { box = cp; break; }
  }
  if (!box) {
    var hdrRe = /(CRAFTABLE|FROM INVENTORY|READY TO CRAFT|CAN BE CRAFTED|AVAILABLE RECIPE|AVAILABLE UPGRADE|МОЖНО СОБРАТ|МОЖНО СКРАФТ|МОЖНО СОЗДАТ|МОЖНО УЛУЧШ|ИЗ ИНВЕНТАР|ИЗ ПРЕДМЕТОВ|ДОСТУПНЫЕ РЕЦЕПТ|ДОСТУПНЫЕ УЛУЧШ|ДОСТУПНО ДЛЯ СБОРК|ГОТОВО К СБОРК|СОБРАТЬ ИЗ|СБОРКА ИЗ|КРАФТ ИЗ|РЕЦЕПТЫ ИЗ)/i;
    var findHdr = function(p, d) {
      if (!p || box || d > 8 || p.visible === false || skip[p.id || '']) return;
      if (p.paneltype === 'Label' && p.text) {
        if (hdrRe.test(String(p.text))) {
          box = p.GetParent ? p.GetParent() : null;
          foundHdr = true;
          return;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) findHdr(p.GetChild(i), d + 1);
    };
    findHdr(root, 0);
  }
  if (!box) return;
  var scale = Math.max(1.0, (hud.actuallayoutwidth || 1920) / 1920);
  var maxW = Math.max(460, 420 * scale);
  var maxH = Math.max(150, 140 * scale);
  var wantName = '%s';
  var wantPrice = %d;
  var wantIdx = %d;
  var btns = [];
  var walk = function(p, d) {
    if (!p || d > 5 || p.visible === false) return;
    var pid = p.id || '';
    if (skip[pid] || badRe.test(pid)) return;
    var w = p.actuallayoutwidth || 0, h = p.actuallayoutheight || 0;
    var pp = p.GetPositionWithinWindow ? p.GetPositionWithinWindow() : {x:0,y:0};
    if (w >= 55 && w <= maxW && h >= 22 && h <= maxH) {
      var hasImg = false, bad = false, iname = '', pnum = -1;
      var scan = function(q, qd) {
        if (!q || bad || qd > 4 || q.visible === false) return;
        if (skip[q.id || ''] || badRe.test(q.id || '')) { bad = true; return; }
        if (q.paneltype === 'DOTAItemImage') { hasImg = true; if (q.itemname) iname = String(q.itemname); }
        else if (q.paneltype === 'Label' && q.text) {
          if (badRe.test(String(q.text))) { bad = true; return; }
          var dig = String(q.text).replace(/[^\d]/g, '');
          if (dig === '0' || (dig.length >= 2 && dig.length <= 5)) pnum = parseInt(dig, 10);
        }
        var cn = q.GetChildCount ? q.GetChildCount() : 0;
        for (var j = 0; j < cn; j++) scan(q.GetChild(j), qd + 1);
      };
      scan(p, 0);
      if (!bad && hasImg && pnum >= 0) {
        btns.push({p: p, x: pp.x, name: iname, price: pnum});
        return;
      }
    }
    var n = p.GetChildCount ? p.GetChildCount() : 0;
    for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
  };
  walk(box, 0);
  if (btns.length === 0 && foundHdr && box !== root && box.GetParent) {
    var gp = box.GetParent();
    if (gp && gp !== root && !skip[gp.id || '']) {
      var rh = root.actuallayoutheight || 1080;
      if ((gp.actuallayoutheight || 0) <= rh * 0.55) walk(gp, 0);
    }
  }
  btns.sort(function(a, b) { return a.x - b.x; });
  var pick = null;
  for (var i = 0; i < btns.length; i++) {
    if (wantName && btns[i].name && btns[i].name === wantName) { pick = btns[i].p; break; }
  }
  if (!pick && wantPrice >= 0) {
    for (var i = 0; i < btns.length; i++) {
      if (btns[i].price === wantPrice && (!wantName || !btns[i].name)) { pick = btns[i].p; break; }
    }
  }
  if (pick && wantIdx >= -1) $.DispatchEvent('Activated', pick, 'mouse');
} catch (e) {}
})();
]], safe_name, math.floor(price or 0), math.floor(craft_idx or 0))
	return click(js,hud)
end

B.BUY_PANEL_JS = [[
try {
  var root = $.GetContextPanel();
  if (root && root.IsValid && root.IsValid()) {
    var target = null;
    var walk = function(p, depth) {
      if (!p || depth > 5 || target) return;
      if (p.visible === false) return;
      var pid = (p.id || '').toLowerCase();
      if (pid.indexOf('pin') !== -1 || pid.indexOf('lock') !== -1) return;
      var pt = p.paneltype || '';
      if (pt === 'Button' || pt === 'TextButton' || pid.indexOf('buy') !== -1 || pid.indexOf('purchase') !== -1) {
        if (p.enabled !== false && (!p.BHasClass || !p.BHasClass('Disabled'))) {
          target = p;
          return;
        }
      }
      var n = p.GetChildCount ? p.GetChildCount() : 0;
      for (var i = 0; i < n; i++) walk(p.GetChild(i), depth + 1);
    };
    walk(root, 0);
    $.DispatchEvent('Activated', target || root, 'mouse');
  }
} catch (e) {}
]]

function B.buy_row_by_root_js(slot_idx, row_idx, vis_idx)
	local hud = Panorama.GetPanelByName("DotaHud", false)
	if not (hud and hud:IsValid()) then return false end
	local js = string.format(
		"try{var hud=$.GetContextPanel();var c=hud&&hud.FindChildTraverse?hud.FindChildTraverse('BasicItemsContainer'):null;if(c){var card=c.GetChild(%d);var rows=card&&card.FindChildTraverse?card.FindChildTraverse('ItemComponentContainer'):null;if(rows){var row=rows.GetChild(%d);if(!row||row.visible===false){var vi=0;var n=rows.GetChildCount();for(var i=0;i<n;i++){var r=rows.GetChild(i);if(r&&r.visible!==false){if(vi===%d){row=r;break;}vi++;}}}if(row&&row.visible!==false){var btn=null;var walk=function(p,d){if(!p||d>4||btn||p.visible===false)return;var pt=p.paneltype||'';if((pt==='Button'||pt==='TextButton')&&p.enabled!==false&&(!p.BHasClass||!p.BHasClass('Disabled'))){btn=p;return;}var m=p.GetChildCount?p.GetChildCount():0;for(var j=0;j<m;j++)walk(p.GetChild(j),d+1);};walk(row,0);$.DispatchEvent('Activated',btn||row,'mouse');}}}}catch(e){}",
		math.floor(slot_idx or 0), math.floor(row_idx or 0), math.floor(vis_idx or 0)
	)
	return click(js,hud)
end

function B.toggle_pin_panel(panel)
	if not panel then return false end
	local ok_v, val = pcall(panel.IsValid, panel)
	if not (ok_v and val) then return false end
	return click(B.TOGGLE_PIN_JS,panel)
end

-- Count owned parts on a card, separating real bought components from the free default starting item_boots.
function B.card_part_counts(offer)
	local owned_all, owned_real, missing_n, non_rec_miss = 0, 0, 0, 0
	for _, pt in ipairs(offer.parts or {}) do
		if pt.owned then
			owned_all = owned_all + 1
			if pt.item ~= "item_boots" then
				owned_real = owned_real + 1
			end
		else
			missing_n = missing_n + 1
			if not pt.recipe then non_rec_miss = non_rec_miss + 1 end
		end
	end
	return owned_all, owned_real, missing_n, non_rec_miss
end

-- Auto-pin/unpin needed build cards (partially crafted, core targets, direct upgrade steps) and strong augments
-- Direct Valve server net-event for toggling shop card pin/lock (verified via dc_action_dumper):
-- CClientMsg_CustomGameEvent (280) "dark_carnival_lock_item" { item_index = <0-based slot> }
-- Only toggles sent by this client belong to the automatic planner.
-- Only verified automatic pins in this match survive a Lua reload. With no
-- match ID the conservative fallback is to keep every unfamiliar pin.
local function remember_pin(slot,observed)
	if not (Config and Config.ReadString and Config.WriteString and GameRules and GameRules.GetMatchID) then return end
	local ok,mid=pcall(GameRules.GetMatchID)
	if not ok or not tonumber(mid) or tonumber(mid)<=0 or not slot or slot<0 or slot>12 then return end
	local id=tostring(mid)
	if B.pin_match~=id then B.pin_match,B.pin_seen=id,{} end
	local key="auto_pin_"..slot
	local old=B.pin_seen[slot]
	if not old then
		local good,val=pcall(Config.ReadString,"dc_shared",key,"")
		if not good then return end
		old=val or ""
		if observed and not B.locked_slots[slot] and old==id.."/"..observed then B.locked_slots[slot]=observed end
	end
	local current=observed and observed==B.locked_slots[slot] and id.."/"..observed or ""
	if old~=current then pcall(Config.WriteString,"dc_shared",key,current) end
	B.pin_seen[slot]=current
end

function B.sync_pin(o,t,preview)
	-- A blank card during Panorama refresh says nothing about the old pin.
	if not o.item then o.manual_pin=false; return end
	local i=o.slot
	B.locked_slots=B.locked_slots or {}
	B.lock_pending=B.lock_pending or {}
	local pending=B.lock_pending[i]
	if preview then o.observed_pin=o.pinned end
	if pending then
		if pending.item==o.item and (o.pin_read_at or t)<pending.until_t and o.pinned~=pending.want then
			o.pinned=pending.want
		elseif not preview then
			B.lock_pending[i]=nil
		end
	end
	if preview then
		o.manual_pin=o.pinned and B.locked_slots[i]~=o.item
		return
	end
	if not B.lock_pending[i] and o.item then remember_pin(i,o.pinned and o.item) end
	if not o.pinned or B.locked_slots[i]~=o.item then B.locked_slots[i]=nil end
	o.manual_pin=o.pinned and o.item~=nil and B.locked_slots[i]~=o.item
end

function B.keep_pin(o)
	return o.pinned and o.manual_pin and ui.manual_pin:Get()
end

function B.send_lock_item(slot_idx, item_name, want_lock)
	if slot_idx == nil then return false end
	local idx = math.floor(slot_idx)
	if idx < 0 then return false end
	B.locked_slots = B.locked_slots or {}
	B.lock_pending = B.lock_pending or {}
	local ok,sent = pcall(net.send, "dark_carnival_lock_item", {{"item_index", idx}})
	if not ok or sent==false then return false end
	-- A batch can take several seconds when the game is in the background.
	-- Never commit the pre-click card state after issuing a new lock.
	shop.batch,shop.next=nil,0
	local wl = want_lock == true
	B.lock_pending[idx] = {item = item_name, want = wl, until_t = os.clock() + 1.4}
	if wl then
		B.locked_slots[idx] = item_name or true
	else
		B.locked_slots[idx] = nil
	end
	return true
end

-- Score every shop card to choose up to 2 best unaffordable wanted cards (plus any actively started crafts!)
-- Works at ANY gold level (even 249g!) while respecting the max-items cap (default 7) and capping to top 2 pins.
-- UI may still be rendering the owned row on the first frame after a purchase.
function B.has_upgrade_part(o,counts)
	for _,p in ipairs(o.parts or {}) do
		if p.item and not p.recipe and p.item~="item_boots" and p.item~=o.item then
			if p.owned then return true end
			for name,n in pairs(counts or {}) do
				if n>0 and B.same_item(name,p.item) then return true end
			end
		end
	end
	return false
end

-- A partial purchase is a commitment to the parent, not a new bid for
-- a free slot after we have already paid. Manual pins always own their slots.
local MAX_PINS=3
-- Use the same inventory snapshot for decisions on the card, reroll and
-- fallback. Keep a second copy only when the recipe actually needs two.
local function covered(o)
	return B.plan_covered(shop.strategy,o,shop.counts) or B.sword_covered(o.item,shop.counts)
end
local function already_owned(o)
	return covered(o) or (B.count_owned(o.item)>0 and not B.needs_copy(shop.strategy,o.item,shop.counts))
end
function B.can_reserve_part(o,offers,final_s)
	if covered(o) or not B.plan_allows(shop.strategy,o) or B.oracle_skip(o) or B.route_blocked(shop.strategy,o,shop.counts,true) then return false end
	if o.item=="item_dc_trident" and hero_key()=="oracle" and not B.keep_pin(o)
		and not (B.wanted(o.item) or B.target_relic(o.item)) then return false end
	if o.pinned or final_s or not ui.auto_pin:Get() then return true end
	local n=0
	for _,card in ipairs(offers or shop.offers or {}) do
		if card.slot~=nil and card.pinned and (card.parts or card.kind==nil) then n=n+1 end
	end
	return n<MAX_PINS
end

function B.part_paid(act,t)
	if not act or not act.partial or not act.item or act.slot==nil then return end
	if B.count_owned(act.item)>(act.before_count or 0) then return end
	buyer.crafted_items=buyer.crafted_items or {}
	buyer.crafted_items[act.item]=true
	B.crafted_items=buyer.crafted_items
	if ui.auto_pin:Get() and not act.was_pinned and not act.manual_pin then
		buyer.part_pin={item=act.item,slot=act.slot,at=t,tries=0}
	end
end

-- Read the settled card before sending a toggle. A pending toggle is
-- optimistic in sync_pin, so only a new HUD read can confirm the result.
local function keep_late_satanic(o,counts)
	local c=shop.strategy
	return o.item=="item_satanic" and o.defer=="horizon" and c and c.round==12
		and c.six and c.six.flexible and c.six.meta.item_satanic==2
		and B.same_count(counts,"item_lifesteal")>0 and B.same_count(counts,o.item)==0
		and not B.excluded(o.item)
end

function B.reserve_paid_part(t,money,final_s)
	local req=buyer.part_pin
	if not req then return false end
	local function finish(reason)
		buyer.part_pin=nil
		if reason then
			buyer.reroll_blocked=true
			Log.Write("[Build] Не закрепил "..req.item.." после покупки части ("..reason.."). Реролл пропущен")
		end
		return false
	end
	if final_s or not ui.auto_pin:Get() or t<req.at or already_owned(req)
		or B.NEVER_BUY[req.item] or B.purchase_block(req.item,true) then return finish() end
	local o=B.find_offer(req.slot,req.item)
	if not o or o.slot~=req.slot then
		if t-req.at<1.1 then buyer.next=t+0.12;return true end
		return finish("карточка сменилась")
	end
	if o.defer and not keep_late_satanic(o,shop.counts) then return finish("ограничение "..tostring(o.defer)) end
	local pending=B.lock_pending and B.lock_pending[o.slot]
	if pending and pending.item==o.item then
		if t-req.at>4 then return finish("нет ответа лавки") end
		buyer.next=math.max(t+0.12,math.min(pending.until_t,t+0.55))
		return true
	end
	if o.pinned then
		if req.tries>0 then Log.Write("[Build] Лавка подтвердила закреп "..req.item) end
		return finish()
	end
	if req.tries>=2 or t-req.at>4 then return finish("нет подтверждения") end
	if not B.can_reserve_part(o,shop.offers,false) then return finish("лимит закрепов") end
	if t<(buyer.pin_next or 0) then buyer.next=buyer.pin_next;return true end
	req.tries=req.tries+1
	buyer.pin_tries=buyer.pin_tries or {}
	buyer.pin_tries[string.format("slot:%d:%s:1",o.slot,o.item)]=1
	if B.send_lock_item(o.slot,o.item,true) then
		o.pinned=true
		Log.Write(string.format("[Build] Запрос закрепа %s после покупки части (слот %d, остаток %dg)",o.item,o.slot+1,money))
	end
	buyer.pin_next,buyer.next=t+0.45,t+0.45
	return true
end

-- The scroll header is a toggle just like item cards. Keep only a value
-- signature, never Panorama objects. Unknown pins belong to the user.
local function scroll_pin_key(sp)
	local keys={}
	for i,sc in ipairs(sp.scrolls or {}) do
		local aug=sc.aug or {}
		keys[i]=table.concat({sc.index or i,sc.price or 0,aug.ability or "",aug.title or "",aug.rarity or 0},":")
	end
	if #keys>0 then return table.concat(keys,"|") end
end

function B.manage_pins(money,reserve)
	if not (ui.auto_pin and ui.auto_pin:Get()) then return false end
	local t = os.clock()
	if t < (buyer.pin_next or 0) then return false end
	buyer.pin_tries = buyer.pin_tries or {}
	buyer.crafted_items = buyer.crafted_items or {}
	local save_it = shop.save_target and shop.save_target.kind ~= "craft" and shop.save_target.item or nil
	local counts = shop.counts or {}
	local v = shop.view
	local st = shop.state
	local final_s = B.is_final_shop and B.is_final_shop() or false

	-- Score every shop card once and cache per-offer metadata so Pass 1 & Pass 2 NEVER disagree.
	local want_map, cands, meta = {}, {}, {}
	local manual_slots=0
	for _, o in ipairs(shop.offers or {}) do
		if o.item and o.slot ~= nil then
			local owned_all, owned_real, missing_n = B.card_part_counts(o)
			local eff_owned = math.max(owned_all, B.effective_owned_parts(o, counts))
			local already_have = already_owned(o)
			local is_banned = B.NEVER_BUY[o.item] == true or B.purchase_block(o.item)~=nil
			local paid=buyer.crafted_items[o.item] and B.has_upgrade_part(o,counts)
			local is_curse_noncore = (o.aug_fit == "curse") and not o.is_core and not paid
			local c_parent, _, c_depth, c_boot_p = B.core_part_of(o.item, v, counts)
			local c_pair = B.owned_pair_upgrade(o.item, counts, v)
			local is_guided_boot = o.is_boots_upgrade and (o.is_core or c_boot_p or (o.mult or 0) >= 1.0)
			local started_craft = B.has_upgrade_part(o,counts)
			local is_ach_relic = B.target_relic(o.item) and (o.aug_fit ~= "curse") and (not already_have)
			local ach_rp_pin, ach_rp_sib_pin = nil, 0
			if not is_ach_relic and o.aug_fit ~= "curse" then
				ach_rp_pin, ach_rp_sib_pin = B.target_relic_part(o.item, counts)
			end
			local is_ach_part = ach_rp_pin ~= nil
			local cap_ok = B.cap_allows(o.item, eff_owned, st, o.is_core, o.cost, c_pair ~= nil, o.pinned, v)
			local why_pin = started_craft and "начатый крафт"
				or (is_ach_relic and "реликвия")
				or (is_ach_part and "часть реликвии")
				or ((save_it ~= nil and o.item == save_it) and "копим")
				or (o.is_core and "кор")
				or "билд"
			meta[o] = {
				missing_n = missing_n, already_have = already_have, is_banned = is_banned,
				is_curse_noncore = is_curse_noncore, started_craft = started_craft,
				is_ach_relic = is_ach_relic, is_ach_part = is_ach_part, cap_ok = cap_ok,
				why_pin = why_pin,
			}
			-- Preserve an already-pinned wanted card even once affordable (don't unpin it right before buying it!)
			-- In the final shop before Cogliacci, NEVER pin unaffordable cards (no future shop exists -> unpin them so rerolls refresh all 4 slots!)
			local final_unaffordable = final_s and ((o.cost or 0) > money)
			if B.keep_pin(o) then
				want_map[o]=true
				manual_slots=manual_slots+1
			elseif not final_s and not is_banned and not already_have and keep_late_satanic(o,counts) then
				meta[o].why_pin="Morbid Mask для Satanic"
				cands[#cands+1]={o=o,pri=paid and 17000 or 5000,premium=true}
			elseif not final_s and cap_ok and not is_banned and not already_have and o.aug_fit~="curse"
				and (not o.defer or o.defer=="hero_route" or o.defer=="branch" or o.defer=="horizon")
				and (B.trident_part(shop.strategy,o,counts) or B.wind_step(shop.strategy,o,counts))
				and (o.cost or 0)<=money+math.min(3,shop.strategy.six.visits or 0)*(shop.strategy.income or 1800) then
				local wind=B.wind_step(shop.strategy,o,counts)
				meta[o].why_pin=wind and "Eul’s для Wind Waker" or "компонент Trident"
				cands[#cands+1]={o=o,pri=(paid and 12000 or 0)+(started_craft and 5000 or 0)
					+(wind and 3500 or B.trident_part(shop.strategy,o,counts)=="finish" and 4200 or 2600),premium=true}
			elseif not o.defer and B.plan_allows(shop.strategy,o) and not B.route_skip(o) and (not already_have) and (not is_banned) and (not is_curse_noncore) and (not final_unaffordable)
				and (started_craft or cap_ok or is_ach_relic or is_ach_part)
				and ((o.cost or 0) > money or o.pinned or (reserve and started_craft)) then
				local gain_ok = started_craft or (o.gain == nil) or (o.gain > 0)
				local is_good_part = c_parent ~= nil and c_depth == 1 and (o.mult or 0) >= 0.90 and not B.is_raw_component(o.item)
				local is_good_upg = (o.is_upgrade and owned_real > 0 and (o.mult or 0) >= 0.85) or is_guided_boot
				local plan_rank=B.plan_rank(shop.strategy,o)
				local is_wanted = started_craft or (gain_ok and (B.wanted(o.item) or plan_rank>0))
					or is_ach_relic
					or is_ach_part
					or (gain_ok and (
						(save_it ~= nil and o.item == save_it)
						or (o.is_core and (o.mult or 0) >= 0.88)
						or (c_pair ~= nil and (o.mult or 0) >= 0.85)
						or is_good_part
						or is_good_upg
						or (o.pinned and (o.mult or 0) >= 0.84)
					))
				if is_wanted then
					local pri = (started_craft and 5000 or 0) + (paid and 12000 or 0) + plan_rank*260
						+ (B.wanted(o.item) and 4200 or 0)
						+ (is_ach_relic and 4200 or 0)
						+ (is_ach_part and (ach_rp_sib_pin > 0 and 2700 or 1900) or 0)
						+ (o.is_core and 2900 or 0)
						+ (c_pair and 1800 or 0)
						+ (is_good_upg and 1400 or 0)
						+ (is_guided_boot and 1200 or 0)
						+ (is_good_part and 950 or 0)
						+ ((save_it and o.item == save_it) and 1100 or 0)
						+ ((o.mult or 0) * 500)
					-- Only off-build pure relics count against the 1-relic pin quota; core/started crafts keep normal build slots!
					local offbuild_relic = is_ach_relic and not o.is_core and not started_craft
					cands[#cands + 1] = {o = o, pri = pri, force = started_craft, offbuild_relic = offbuild_relic}
				end
			end
		end
	end
	-- Pin contest with INERTIA: an already-pinned card gets +1500 so evaluation noise never churns pins.
	local cand_score = {}
	for _, c in ipairs(cands) do
		local sc = c.pri + (c.o.pinned and 1500 or 0)
		if save_it and c.o.item == save_it then sc = sc + 2600 end
		c.score = sc
		cand_score[c.o] = sc
	end
	table.sort(cands, function(a, b) return (a.score or 0) > (b.score or 0) end)
	-- Smart pin cap: default 2 pins, expanding to 3 when a 3rd candidate is genuinely premium
	-- (started craft, top core item with mult >= 1.0, upgrade pair, or achievement relic)
	-- so we do not unpin a suitable core item just because 2 other good cards are already pinned!
	local base_pins = 2
	local max_pins = MAX_PINS
	local kept_pins, kept_relic_pins = manual_slots, 0
	for _, c in ipairs(cands) do
		local is_premium = c.force or c.premium
			or (c.o.is_core and (c.o.mult or 0) >= 1.00)
			or (meta[c.o] and meta[c.o].is_ach_relic)
			or (c.o.is_upgrade and (c.o.mult or 0) >= 1.00)
			or ((c.o.mult or 0) >= 1.15)
		local allow_slot = (kept_pins < base_pins) or (kept_pins < max_pins and is_premium)
		if allow_slot then
			if not c.offbuild_relic or kept_relic_pins < 1 then
				want_map[c.o] = true
				kept_pins = kept_pins + 1
				if c.offbuild_relic then kept_relic_pins = kept_relic_pins + 1 end
			end
		end
	end
	local eff_max_pins = math.max(base_pins, kept_pins)
	-- Deterministic excess eviction: if more than eff_max_pins are currently pinned, evict the lowest-scored unwanted card first.
	local pinned_list = {}
	for _, o in ipairs(shop.offers or {}) do
		if o.pinned then
			pinned_list[#pinned_list + 1] = {o = o, score = cand_score[o] or -math.huge}
		end
	end
	table.sort(pinned_list, function(a, b) return a.score < b.score end)
	local excess = #pinned_list - eff_max_pins
	local forced_unpin = {}
	for _, pl in ipairs(pinned_list) do
		if excess <= 0 then break end
		if not want_map[pl.o] then
			forced_unpin[pl.o] = true
			excess = excess - 1
		end
	end

	for _, o in ipairs(shop.offers or {}) do
		local m = meta[o]
		if m and o.item and o.slot ~= nil and not B.keep_pin(o) then
			local want_pin = want_map[o] == true
			local off_plan=not B.plan_allows(shop.strategy,o)
			local hard_invalid = off_plan or o.defer or m.already_have or m.is_banned or m.is_curse_noncore
				or (final_s and ((o.cost or 0) > money))
			local ach_exempt = m.is_ach_relic or m.is_ach_part
			local do_pin = want_pin and (not o.pinned) and #pinned_list < max_pins
			local unpin_why = nil
			if (not want_pin) and o.pinned then
				if o.defer=="sword_owned" or o.defer=="covered_part" then unpin_why="компонент уже собран"
				elseif off_plan then unpin_why="вне плана Battlepass"
				elseif o.defer=="ally_aura" then unpin_why = "аура уже есть у союзника"
				elseif o.defer=="relic_delay" then unpin_why = "сохраняем основную сборку"
				elseif o.defer=="snap_mom" then unpin_why = "Slippers пока не подходят для сборки"
				elseif o.defer=="veno_mom" then unpin_why = "Веномансеру нужна свобода применения способностей"
				elseif o.defer=="largo_crit" then unpin_why = "Ларго не атакует во время пения"
				elseif o.defer then unpin_why = "не подходит для этого этапа"
				elseif m.already_have then unpin_why = "уже куплен"
				elseif m.is_banned then unpin_why = "в бане"
				elseif m.is_curse_noncore then unpin_why = "проклятье"
				elseif final_s and ((o.cost or 0) > money) then unpin_why = "финал, не хватает золота"
				elseif forced_unpin[o] then unpin_why = "лимит пинов"
				elseif (not m.cap_ok) and (not m.started_craft) and (not ach_exempt) then unpin_why = "лимит слотов"
				elseif (o.mult or 0) < 0.82 and (not m.started_craft) and (not ach_exempt) then
					unpin_why = (ACH.is_relic(o.item) and ACH.has_relic(o.item)) and "реликвия уже в ачивке" or "слабый предмет"
				end
			end
			local do_unpin = unpin_why ~= nil
			if o.pinned and not off_plan and o.defer~="relic_delay" and not m.already_have and not m.is_banned and not m.is_curse_noncore
				and (m.missing_n == 0 or m.started_craft) and not (final_s and (o.cost or 0) > money) then
				do_unpin = false
			end
			-- Never unpin a card we JUST pinned in this exact shop visit unless it became hard-invalid!
			local pin_k = string.format("slot:%d:%s:1", math.floor(o.slot), o.item)
			if do_unpin and (not hard_invalid) and (buyer.pin_tries[pin_k] or 0) > 0 then
				do_unpin = false
			end
			if do_pin or do_unpin then
				local target_state = do_pin
				local pk = string.format("slot:%d:%s:%s", math.floor(o.slot), o.item, target_state and "1" or "0")
				-- dark_carnival_lock_item is a SERVER TOGGLE: send strictly ONCE per (slot, item, state)!
				local tries = buyer.pin_tries[pk] or 0
				if tries < 1 then
					buyer.pin_tries[pk] = 1
					if hard_invalid and do_unpin then
						buyer.pin_tries[pin_k] = nil
					end
					if B.send_lock_item(o.slot, o.item, target_state) then
						o.pinned = target_state
						shop.next = 0
						buyer.pin_next = t + 0.45
						local pmsg = string.format("[Build] %s %s (слот %d, %s)",
							target_state and "Закрепили" or "Открепили",
							(o.item or "?"):gsub("^item_", ""), math.floor(o.slot + 1),
							target_state and m.why_pin or tostring(unpin_why))
						Log.Write(pmsg)
						local sh_p = use("assets.dc_shared")
						if sh_p and sh_p.push_log then sh_p.push_log(pmsg) end
						return true
					end
				end
			end
		end
	end
	-- Pin AUGMENTS header if a strong (non-curse) scroll is offered and we have empty sockets & lack gold right now
	-- (never pin unaffordable scrolls in the final shop — unpin so rerolls refresh scrolls too!)
	local sp = shop.specials
	if sp and sp.aug_pin_panel then
		local key=scroll_pin_key(sp)
		local pending=B.aug_pin_pending
		if pending and pending.key==key and t<pending.until_t and (not not sp.aug_pinned)~=pending.want then
			return false
		end
		if pending then
			B.aug_pin_key=(pending.want and pending.key==key and sp.aug_pinned) and key or nil
			B.aug_pin_pending=nil
		end
		if not sp.aug_pinned or B.aug_pin_key~=key then B.aug_pin_key=nil end
		if sp.aug_pinned and ui.manual_pin:Get() and not B.aug_pin_key then return false end
		local emp = st and (st.empty_sockets or 0) or 1
		local want_aug_pin, all_weak_or_curse = false, true
		if not final_s then
			for _, sc in ipairs(sp.scrolls or {}) do
				if not sc.is_curse and sc.price and sc.price > 0 and B.scroll_fits(sc,st)
					and not (sc.needs_neighbors and (not st or (st.amplifier_sockets or 0)<1)) then
					local strong = sc.top_scroll or (sc.aug and (sc.aug.worth or 0) >= sc.price * 1.05)
					if strong and emp > 0 and sc.price > money then
						want_aug_pin = true
						all_weak_or_curse = false
					elseif strong then
						all_weak_or_curse = false
					end
				end
			end
		end
		local apk = "aug:" .. (want_aug_pin and "1" or "0")
		if (want_aug_pin and not sp.aug_pinned) or (sp.aug_pinned and (final_s or all_weak_or_curse) and not want_aug_pin) then
			local tries = buyer.pin_tries[apk] or 0
			if tries < 2 then
				buyer.pin_tries[apk] = tries + 1
				if B.toggle_pin_panel(sp.aug_pin_panel) then
					B.aug_pin_pending={key=key,want=want_aug_pin,until_t=t+1.4}
					shop.next,shop.batch = 0,nil
					buyer.pin_next = t + 0.45
					Log.Write(string.format("[Build] %s слот примочек", want_aug_pin and "Закреплён" or "Откреплён"))
					return true
				end
			end
		end
	end
	return false
end

-- Recursive / step-by-step partial crafting:
-- Respects the max-items cap (default 7) and saves gold when a "CRAFTABLE FROM INVENTORY" recipe is ready!
-- When the same saved card is already pinned, spending on a useful part
-- reduces the balance due by exactly the same amount. Leave room to combine.
function B.pinned_start(o,money,cost,cur_cap,free)
	if not o or B.route_skip(o,true) or not B.allow_partial_aura(o,money) or not o.pinned or o.aug_fit=="curse" or o.defer or not o.item or not o.parts or #o.parts<2
		or (cost or 0)<=money or money<math.max(420,cost*0.36) or (cur_cap or 6)>3 or (free or 0)<3
		or B.NEVER_BUY[o.item] or B.purchase_block(o.item) or not B.slots_can_fit(o) then return false end
	local pt=B.next_unowned_part(o,nil,money)
	if not pt or pt.recipe or not pt.item or pt.price<300 or B.purchase_block(pt.item)
		or B.part_priority(pt)<0 then return false end
	return not buyer.skip[(o.item or "?")..":"..tostring(o.slot or 0)..":p"..tostring(pt.index)]
end

-- Scoped to one hero/round. A UI visit may close and reopen during the round.
do
local function fresh()
    local h,r,t=Heroes.GetLocal(),B.current_round(),GameRules.GetGameTime()
    local f=B.endshop
    if not f or f.hero~=h or t<f.time or r<f.round then
        f={age={},hero=h};B.endshop=f
    end
    if r~=f.round then
        f.round=r;f.failed={};f.socket={};f.failures=0;f.sales={};f.pending=nil
        f.reject={};f.sent={};f.abort=false;f.summary=nil;f.awaiting=nil;f.ticket=nil
    end
    f.time=t
    if f.visit~=buyer.visit or not f.summary then
        if f.visit~=buyer.visit then f.ticket=nil;f.pending=nil;f.awaiting=nil end
        f.visit=buyer.visit
        f.summary={items={},why={},ignored={},start=shop.money,free=buyer.free_rerolls or 0,paid=buyer.rerolls or 0}
    end
    return f
end
function B.end_note(id,why)
    local a=B.endshop and B.endshop.summary
    if not a then return end
    local s=tostring(id or '未知'):gsub('^item_','')..'='..tostring(why)
    if a.ignored[s] then return end
    a.ignored[s]=true;a.why[#a.why+1]=s
end
function B.end_track(money)
    local f=fresh();local s=f.summary;s.start=s.start or money
    -- Cash or a part receipt alone does not prove delivery of the replacement.
    local wait=f.awaiting
    if wait then
        local n=0
        for i=0,8 do
            local item=NPC.GetItemByIndex(f.hero,i)
            if item and Ability.GetName(item)==wait.id then n=n+1 end
        end
        if n>wait.before then
            f.awaiting=nil;f.ticket=nil
            f.sales[wait.row]=wait.from..'→'..wait.id
            Log.Write('[商店换装] 成品已到账 '..wait.id)
        else
            B.end_note(wait.id,'成品未到账前禁止再卖')
        end
    end
    local seen={};local st=shop.state or {};s.idle={};s.n=#(st.equipped or {})
    for _,entries in ipairs({st.equipped or {},st.backpack or {}}) do
        for _,e in ipairs(entries) do
            if e.slot and e.name and (B.is_raw_component(e.name) or B.EARLY_JUNK[e.name] or e.raw) then
                local it=NPC.GetItemByIndex(f.hero,e.slot)
                if it and Ability.GetName(it)==e.name then
                    local key=e.name..':'..Entity.GetIndex(it)
                    local first=f.age[key] or f.round
                    seen[key]=first
                    local age=f.round-first
                    if age>=2 or B.is_final_shop() then
                        s.idle[#s.idle+1]=e.name:gsub('^item_','')..'@'..e.slot..'/'..age..'轮'
                        if age==2 then B.end_note(e.name,'已两轮，复核合成与替换') end
                    end
                end
            end
        end
    end
    if st.equipped and st.backpack then f.age=seen end
end
function B.end_age(id,it)
    local f=B.endshop
    return f and it and f.round-(f.age[id..':'..Entity.GetIndex(it)] or f.round) or 0
end
function B.end_bad_recipe(id,why)
    local f=fresh()
    if id then f.failed[id]=true end
    B.end_note(id,'本轮隔离配方：'..why)
end
function B.end_recipe(o,money)
    local id=o.item
    local key=(id or o.kind or '?')..':'..tostring(o.slot or o.index or 0)
    local f=B.endshop
    local why
    if not id or o.unknown_craft then why='未知配方'
    elseif f and f.failed[id] or buyer.skip[key] then why='已跳过'
    elseif o.defer then why='计划延后'
    elseif not o.cost or o.cost<0 or o.cost>money then why='余额不足或价格不明'
    elseif B.purchase_block(id) or B.excluded(id) or B.NEVER_BUY[id] or B.oracle_skip(o) or B.route_skip(o) then why='禁购或不适配'
    elseif not B.spend_allowed(shop.strategy,o,money) then why='核心预留' end
    if why then B.end_note(id,why);return false end
    return true
end
-- A list entry is not a commitment. Pick only live, evaluated improvements.
function B.end_craft(money,final)
    local best,score=nil,0
    for _,o in ipairs(shop.evaluated_crafts or {}) do
        if B.end_recipe(o,money) then
            local gain=o.gain or -9999
            local net=gain-o.cost*(final and 0.1 or (shop.lambda or 0.9))
            local selected=false
            for _,p in ipairs(shop.picked or {}) do
                if (p.live or p)==o then selected=true;break end
            end
            if gain>0 and (selected or (net>0 and (final or o.is_core))) and (o.mult or 0)>=0.68
                and B.plan_allows(shop.strategy,o) and not covered(o) then
                local rank=math.max(1,net)+(selected and 1000 or 0)
                if rank>score then best,score=o,rank end
            else B.end_note(o.item,'非有效升级/未入计划') end
        end
    end
    return best
end
function B.end_roll(reason,money,pick)
    local f=B.endshop
    if not f then return end
    local a,sp=f.summary,shop.specials or {}
    if pick then reason=reason..'/先买:'..tostring(pick.item or pick.kind) end
    local enabled=ui.auto_reroll and ui.auto_reroll:Get()
    local free=ui.free_search and ui.free_search:Get()
    local valid=sp.reroll_panel and sp.reroll_panel:IsValid()
    local msg=string.format('自动=%s 仅免费=%s 按钮=%s 价格=%s 免费余=%s 余额=%s 刷后=%s 结论=%s',
        tostring(enabled),tostring(free),not valid and '未加载' or (sp.reroll_ready and '可用' or sp.reroll_reason or '未识价'),
        tostring(sp.reroll),tostring(sp.free_left),tostring(money),tostring(sp.reroll and money-sp.reroll),reason)
    if a.roll~=msg then
        a.roll=msg
        if B.is_final_shop() then Log.Write('[商店刷新] '..msg) end
    end
end
function B.end_receipt(id,cost)
    local f=B.endshop
    if f then
        local a=f.summary
        a.items[#a.items+1]=tostring(id or '?'):gsub('^item_','')..'('..math.floor(cost)..')'
    end
end
function B.end_socket_fail(id,retryable)
    local f=fresh()
    if not id then return end
    f.failures=f.failures+1
    if not retryable then f.socket[id]=true end
    B.end_note(id,retryable and '镶嵌未确认，可换孔重试' or '镶嵌未确认，本轮跳过')
end
function B.end_socket_skip(id)
    local f=B.endshop
    return id and f and f.round==B.current_round() and f.socket[id]
end
function B.end_report(reason)
    local f=B.endshop
    if not f or not f.summary or f.summary.reported then return end
    local a=f.summary
    local money=gold() or shop.money or -1
    local idle=table.concat(a.idle or {},',')
    local abnormal=money>=3000 and idle~='' and f.round>=10
    local function list(v) return #v>0 and table.concat(v,',') or '无' end
    local why=shop.save_target and ('预留:'..tostring(shop.save_target.item)) or (f.round>=13 and '终局采购结束' or '本轮无更多有效购买')
    if buyer.reroll_blocked then why='刷新未确认' end
    Log.Write(string.format('[商店总结] %s 第%d轮 金币%s→%s 交易回执=%s 换装=%s 免费/付费刷新=%d/%d 装备=%s/6 闲置=%s 本轮镶嵌未确认=%d 结束=%s (%s)',
        hero_key(),f.round,tostring(a.start),tostring(money),list(a.items),list(f.sales),
        (buyer.free_rerolls or 0)-a.free,(buyer.rerolls or 0)-a.paid,tostring(a.n),idle~='' and idle or '无',f.failures,why,tostring(reason)))
    Log.Write('[商店刷新结论] '..(a.roll or '前序操作结束，未进入刷新判断'))
    local limit=abnormal and #a.why or math.min(6,#a.why)
    if abnormal then Log.Write('[商店异常] 余款较高且有低级零件；逐项复核') end
    for i=1,limit,5 do Log.Write('[商店跳过] '..table.concat(a.why,'；',i,math.min(limit,i+4))) end
    a.reported=true
end
end

function B.pick_partial_craft(money)
	local free_tot = B.free_total_slots()
	if free_tot <= 0 then return nil, nil end
	local cap = B.max_items_cap()
	local cur_cap = B.owned_cap_count(shop.state)
    -- A non-selected recipe does not own the queue.
	local lam = shop.lambda or 0.90
	local final_s = B.is_final_shop and B.is_final_shop() or false
	-- Final shop before Cogliacci: there is NO next shop to finish an unaffordable multi-part card!
	-- When all 6 active slots are already full, buying a lone component (Vitality Booster / Staff of Wizardry)
	-- just leaves it dead in the inactive backpack instead of spending gold on scrolls / socket tools / rerolls.
	if final_s and ((shop.state and shop.state.free) or 0) <= 0 then
		return nil, nil
	end
	local st_item = shop.save_target and shop.save_target.kind ~= "craft" and shop.save_target.item or nil
	local st_cost = shop.save_target and shop.save_target.cost or 0
	-- Find any card we ALREADY started crafting (or pinned/core/relic save target) so we don't fragment saved gold
	-- onto a brand-new unrelated partial craft (e.g. buying Boots of Elves for Yasha right after pinning Consecrated Wraps!).
	local active_started, active_next_need = nil, 0
	if not final_s then
		for _, o in ipairs(shop.offers or {}) do
			if not o.defer and B.plan_allows(shop.strategy,o) and o.item and o.parts and not B.purchase_block(o.item) and B.allow_partial_aura(o,money) and not already_owned(o) then
				local _, or_n, miss_n = B.card_part_counts(o)
				local is_st = (or_n > 0) or (buyer.crafted_items and buyer.crafted_items[o.item] == true)
				if miss_n > 0 and (is_st or o.pinned or (st_item ~= nil and o.item == st_item)) then
					local np = B.next_unowned_part(o, nil, nil)
					local need_p = (np and np.price) or o.cost or 0
					if is_st or (st_item ~= nil and o.item == st_item and (o.pinned or o.is_core or o.is_ach_relic or B.plan_index(o.item) ~= nil)) then
						if not active_started or is_st then
							active_started = o
							active_next_need = need_p
						end
					end
				end
			end
		end
	end
	local protect_save = (not final_s) and (
		(active_started ~= nil and (active_started.pinned == true or active_next_need <= 0 or money >= active_next_need * 0.35))
		or (st_item ~= nil and st_cost > 0
			and (shop.save_target.pinned == true
				or (money >= st_cost * 0.38 and (shop.save_target.is_core == true or shop.save_target.is_ach_relic == true or B.plan_index(st_item) ~= nil))))
	)
	local best_offer, best_part, best_score
	for _, o in ipairs(shop.offers or {}) do
		local k = (o.item or "?") .. ":" .. tostring(o.slot or 0)
		if not o.defer and o.parts and #o.parts>=2 and o.slot~=nil and B.partial_useful(shop.strategy,o,money,final_s) and B.can_reserve_part(o,shop.offers,final_s) and not buyer.skip[k] and not B.purchase_block(o.item) and B.allow_partial_aura(o,money) and not already_owned(o) then
			local owned_n, owned_real, _, non_rec_miss = B.card_part_counts(o)
			local is_curse_noncore = (o.aug_fit == "curse") and not o.is_core
			local is_save_card = (st_item ~= nil and o.item == st_item) or (active_started ~= nil and o.item == active_started.item)
			local is_ach_r_pc = B.target_relic(o.item) and (o.aug_fit ~= "curse")
			local ach_rp_pc, ach_rp_sib_pc = nil, 0
			if not is_ach_r_pc and o.aug_fit ~= "curse" then
				ach_rp_pc, ach_rp_sib_pc = B.target_relic_part(o.item, shop.counts)
			end
			local is_ach_any = is_ach_r_pc or (ach_rp_pc ~= nil)
			local save_is_ach = active_started and active_started.is_ach_relic == true
			-- Don't blow saved gold on a brand-new unrelated partial craft when an active started/pinned/save card is waiting!
			if protect_save and not is_save_card and owned_real == 0 and not (is_ach_r_pc and not save_is_ach) then
				-- skip
			else
			local full_item_c = B.item_cost(o.item, o.cost or 0)
			-- Avoid accumulating orphaned raw components at 5/6: only start a fresh partial craft at 5/6
			-- for a real core/save T3+ item (>= 3200g) when not already holding an un-upgraded raw part.
			local raw_held = 0
			if cur_cap >= cap - 1 and owned_real == 0 and shop.counts then
				for on, cnt in pairs(shop.counts) do
					if cnt > 0 and B.is_cap_item(on) and B.is_raw_component(on) and not (ITEM_DATA[on] and ITEM_DATA[on].boots) then
						raw_held = raw_held + cnt
					end
				end
			end
			local fresh_5_ok = (cur_cap < cap - 1) or (owned_real > 0) or (raw_held == 0 and full_item_c >= 3200 and (o.is_core or is_save_card))
			-- Fixed 6-item cap: at 6+ items ONLY partial-craft cards that DIRECTLY upgrade an item we ALREADY own,
			-- OR uncollected achievement relics when Farm Relics is enabled (and backpack has room)!
			local allowed_by_cap = ((cur_cap < cap) and fresh_5_ok)
				or (owned_real > 0)
				or (o.is_boots_upgrade and owned_n > 0)
				or (is_ach_r_pc and free_tot >= 1)
				or (ach_rp_pc ~= nil and (ach_rp_sib_pc > 0 or o.item:find("^item_dc_") ~= nil) and free_tot >= 1)
			local worth_craft = allowed_by_cap and (not is_curse_noncore) and (
				is_ach_r_pc
				or (ach_rp_pc ~= nil)
				or (owned_real > 0 and (o.mult or 0) >= (final_s and 0.60 or 0.82))
				or (cur_cap < cap and o.is_core)
				or (cur_cap < cap - 1 and (o.mult or 0) >= 1.15 and (o.gain or 0) > lam * (o.cost or 0) * 0.95)
				or (cur_cap < cap and is_save_card)
			)
			local need_all = math.max(o.cost or 0, o.parts_sum or 0)
			-- Never revive a rejected speculative purchase via the alternate buyer.
			local pinned_step=not final_s and o.item==st_item and B.pinned_start(o,money,need_all,cur_cap,free_tot)
			local can_start=owned_real>0 or is_ach_any or final_s or (o.part_net or 0)>0 or pinned_step
			if can_start and worth_craft and non_rec_miss > 0 and need_all > money then
				-- Keep >= 2 free backpack craft buffer slots when starting a fresh card; >= 1 when finishing an upgrade or farming relics
				local slot_ok = (non_rec_miss == 1 and owned_n > 0) or is_ach_r_pc or (free_tot >= 2)
				if slot_ok then
					local pt = B.next_unowned_part(o, nil, money)
					if pt and not pt.recipe and (pt.price or 0) > 0 and (pt.price or 0) <= money then
						-- NEVER start a brand-new card by dropping a tiny <900g raw piece (e.g. 309g Orb of Frost for a 5768g Skadi!)
						-- into the 6th active slot or when we're broke (<38% of card cost): that clogs 6/6 and hijacks pins!
						local pt_is_tiny_raw = (owned_real == 0) and (not o.is_boots_upgrade) and (not is_ach_any) and B.is_raw_component(pt.item) and (pt.price or 0) < 900
						local clogs_6th_slot = (owned_real == 0) and (not o.is_boots_upgrade) and (not is_ach_any) and (cur_cap >= cap - 1) and (pt.price or 0) < 1200
						local too_broke_new = (owned_real == 0) and (not o.is_boots_upgrade) and (not is_ach_any) and (not final_s) and money < need_all * 0.36 and (pt.price or 0) < 1200
						local pk = k .. ":p" .. tostring(pt.index)
						if B.spend_allowed(shop.strategy,o,money,pt.price) and (not pt_is_tiny_raw or pinned_step) and not clogs_6th_slot and not too_broke_new and not buyer.skip[pk] then
							local sc = (is_ach_r_pc and 4200 or 0)
								+ (ach_rp_pc and (ach_rp_sib_pc > 0 and 2600 or 1600) or 0)
								+ (is_save_card and 2600 or 0)
								+ (o.is_core and 2600 or 0)
								+ (o.pinned and 1200 or 0)
								+ owned_real * 1100 + owned_n * 400
								+ (o.mult or 0) * 800
								+ B.part_priority(pt) * 0.15
								- (need_all - money) * 0.10
							if not best_score or sc > best_score then
								best_offer, best_part, best_score = o, pt, sc
							end
						end
					end
				end
			end
			end
		end
	end
	return best_offer, best_part
end

-- Late-game 6/6 weak-slot swap: when sitting on large excess gold (e.g. 6.5k-27k+) with no direct upgrade available,
-- safely replace 1 dead orphaned raw component (e.g. Blade of Alacrity / Talisman of Evasion) or wrong-boot-branch
-- item (e.g. Drums alongside Arcane Boots) ONLY when a strong finished T3/T4 card (>= 3800g) is affordable right now.
local function route_replaceable(name,slot,cost,filled,card,offers,targets)
	if slot>=6 or filled~=0 or cost>2100 or B.wanted(name) or B.target_relic(name)
		or targets[name] or B.is_part_of(name,card.item,1) then return false end
	for _,o in ipairs(offers or {}) do
		if o.pinned and (o.item==name or B.is_part_of(name,o.item,1)) then return false end
	end
	return (name=="item_yasha" and (hero_key()=="oracle" or B.route_skip({item=name}))) or B.EARLY_JUNK[name] or (B.is_raw_component(name) and cost<=1600)
end


function B.end_empty_socket(slot,idx)
    if B.extract_locks and B.extract_locks[idx] then return false end
    local lib=B.AUG or use('assets.dc_augments')
    local _,_,counts,ids=lib.read_affix_manager(B.game_mode())
    if not ids or not counts or (ids[idx] and next(ids[idx])) then return false end
    local grid=scope.read_grid and scope.read_grid(true)
    for _,cell in ipairs(grid and grid.cells or {}) do
        if cell.slot==slot and cell.sockets then
            for _,sock in ipairs(cell.sockets) do if not sock.empty then return false end end
            if #cell.sockets>0 then return true end
        end
    end
    return counts[idx]==0
end
function B.end_slot_defer(reason)
    return (B.is_final_shop() or B.is_late_shop()) and (reason=='strict' or reason=='horizon')
end
-- Replace only on observed stock. No sale proceeds count toward the budget.
do
local function eligible(o,money,final,after)
    local id=o.item
    if not id or o.slot==nil or not o.parts then return false end
    local key=id..':'..o.slot
    local why
    local cost=math.max(o.parts_sum or 0,o.cost or 0)
    local first=B.next_unowned_part(o)
    local data=ITEM_DATA[id]
    if buyer.skip[key] or B.endshop.reject[key] then why='已跳过'
    elseif cost<=0 or cost>money then why='预算不足或价格未知'
    elseif B.NEVER_BUY[id] or B.EARLY_JUNK[id] or (B.REMOVED_742 and B.REMOVED_742[id])
        or B.excluded(id) or B.purchase_block(id,true) or o.aug_fit=='curse' then why='禁购/诅咒'
    elseif already_owned(o) or (data and data.boots and B.owned_boot_branch(shop.counts)) then why='已有/重复'
    elseif not first or not B.all_parts_buyable(o) then why='零件不齐或按钮失效'
    elseif B.oracle_skip(o) or B.route_skip(o) or B.route_blocked(shop.strategy,o,shop.counts,false) then why='路线不适配'
    elseif not B.spend_allowed(shop.strategy,o,money,cost) then why='核心预留'
    elseif not B.is_cap_item(id) or not data then why='非可估值装备'
    elseif not B.plan_allows(shop.strategy,o) and (o.recipe_only or not (final or B.is_late_shop()) or
        (shop.strategy and shop.strategy.six and shop.strategy.six.mode=='custom')) then why='计划保护'
    elseif o.defer and not B.end_slot_defer(o.defer) then why='延后:'..tostring(o.defer)
    else
        for _,part in ipairs(o.parts) do
        if not part.owned and (not part.item or B.purchase_block(part.item,true) or B.NEVER_BUY[part.item]
          or B.sword_covered(part.item,shop.counts) or not part.price or part.price<0) then why='缺件限购/未识价';break end
        end
    end
    if why then B.end_note(id,why);return false end
    if after and not B.slots_can_fit(o) then return false end
    return true,cost
end
local function held(o)
    return o.observed_pin and o.pinned and not (B.lock_pending and B.lock_pending[o.slot])
end
local function pause(t)
    shop.batch,shop.next=nil,0
    buyer.next=t+0.18
    return true
end
local function permit(o,mode,cost,t)
    local f=B.endshop
    local q={mode=mode,id=o.item,slot=o.slot,visit=buyer.visit,hero=f.hero,round=f.round,limit=cost,expires=t+18,parts={}}
    for _,p in ipairs(o.parts) do
        if not p.owned then q.parts[p.index]={item=p.item,price=p.price} end
    end
    f.ticket=q
    return q
end
local function same(q,o)
    return q and o and q.id==o.item and q.slot==o.slot and q.visit==buyer.visit and q.hero==Heroes.GetLocal()
        and B.endshop and B.endshop.ticket==q and q.round==B.current_round()
end
function B.end_permitted(o,money,p)
    local a=buyer.active
    local q=a and a.end_order
    if not same(q,o) or os.clock()>q.expires or a.partial or q.invalid or q.limit<=0 then return false end
    local final=B.is_final_shop()
    if (q.mode=='swap' and (not held(o) or not B.endshop.awaiting)) or (q.mode=='fill' and not final) then return false end
    if not eligible(o,money,final,true) then return false end
    local unpaid=0
    for _,x in ipairs(o.parts) do
        if not x.owned then
            local r=q.parts[x.index]
            if not r or x.item~=r.item or x.price>r.price or r.done then return false end
            unpaid=unpaid+x.price
        end
    end
    if unpaid>math.min(money,q.limit) then return false end
    if not p then return true end
    local r=q.parts[p.index]
    return r and not r.done and not p.owned and p.item==r.item and p.price and p.price<=r.price
end
function B.end_order_check(o,money,p)
    if buyer.active and buyer.active.end_order then
        if B.end_permitted(o,money,p) then return true end
        B.end_note(o.item,'目标、实锁、价格或购买条件变化，停止追单')
        return false
    end
    return B.plan_allows(shop.strategy,o)
end
function B.end_paid(a,spent)
    local q=a and a.end_order
    if not q then return end
    local row=q.parts[a.last_part_idx]
    if not row or row.done or spent>row.price then q.invalid=true;return end
    row.done=true;q.limit=q.limit-row.price
end
function B.end_fill(money,t)
    local st,f=shop.state,B.endshop
    if not B.is_final_shop() or not f or f.pending or f.awaiting or buyer.active or not st or not shop.prof
        or (st.free or 0)<1 or B.owned_cap_count(st)>=B.max_items_cap() then return end
    local hero=Heroes.GetLocal()
    if not hero or not Entity.IsAlive(hero) then return end
    local empty=false
    for i=0,5 do if not NPC.GetItemByIndex(hero,i) then empty=true;break end end
    if not empty then return end
    local best,amount,score=nil,nil,0
    for _,o in ipairs(shop.offers or {}) do
        local ok,cost=eligible(o,money,true,true)
        if ok and not o.recipe_only and not B.is_raw_component(o.item) and not o.parent_item then
            local used={}
            for _,part in ipairs(o.parts) do if part.owned then used[#used+1]=part.item end end
            local gain,worth,rep,eq,bp,_,mult=scope.slot_change(o.item,used,st,shop.prof,shop.view,cost,o.pinned)
            local net=worth or 0
            for i in pairs(eq or {}) do net=net-(st.equipped[i].value or math.huge) end
            for i in pairs(bp or {}) do net=net-(st.backpack[i].value or math.huge) end
            net=math.min(net,gain or 0)
            if not rep and (mult or 0)>=0.75 and net>=180 and net>score then best,amount,score=o,cost,net
            else B.end_note(o.item,'补位收益不足或需要挤占装备') end
        end
    end
    if best then
        permit(best,'fill',amount,t)
        Log.Write('[商店补位] 终局空格，复核通过 '..best.item..' 预算='..amount..' 净增='..math.floor(score))
        return best
    end
end
function B.end_follow(t,money,final)
    local f=B.endshop
    local p=f.pending
    if not p then return end
    if p.visit~=buyer.visit or f.hero~=Heroes.GetLocal() then f.pending=nil;return end
    for i=0,8 do
        local it=NPC.GetItemByIndex(f.hero,i)
        if it and Entity.GetIndex(it)==p.idx and Ability.GetName(it)==p.from then
            if t<p.until_t then return nil,pause(t) end
            f.reject[p.key]=true;f.pending=nil;f.abort=true
            B.end_note(p.from,'出售未确认，停止本轮换装');return
        end
    end
    f.pending=nil
    f.sales[#f.sales+1]=p.from..'→待购:'..p.id
    for _,o in ipairs(shop.offers or {}) do
        if o.item==p.id and o.slot==p.slot and held(o) and eligible(o,money,final,true)
            and math.max(o.cost or 0,o.parts_sum or 0)<=p.cost then
            f.awaiting={id=p.id,from=p.from,before=p.before,row=#f.sales}
            permit(o,'swap',p.cost,t)
            Log.Write('[商店换装] 已确认出售，复核通过，优先补购 '..p.id)
            return o
        end
    end
    f.abort=true;f.reject[p.key]=true
    B.end_note(p.id,'出售后目标变化，取消追单，重新规划')
    Log.Write('[商店换装] 售后价格、锁定或库存已变，停止继续出售')
end
local function protected(e,it,o,final)
    local id=e.name
    local d=ITEM_DATA[id]
    if not d or d.boots or e.boots or e.is_core or e.core or B.wanted(id) or B.target_relic(id)
        or B.is_part_of(id,o.item) or B.same_item(id,o.item) or (Item.IsCombineLocked and Item.IsCombineLocked(it)) then return true end
    local ctx=shop.strategy
    local targets=hero_key()=='oracle' and B.oracle_core or ctx and ctx.targets
    if targets and targets[id] then return true end
    local age=B.end_age(id,it)
    local stale=final or age>=3
    if not stale and B.plan_keep(ctx,id,shop.counts,shop.offers) then return true end
    for _,card in ipairs(shop.offers or {}) do
        if card.item and (B.same_item(id,card.item) or B.is_part_of(id,card.item)) then
            if B.keep_pin(card) or (not card.defer and not buyer.skip[card.item..':'..tostring(card.slot or 0)]
                and B.all_parts_buyable(card) and (card.cost or math.huge)<=(shop.money or 0)
                and B.slots_can_fit(card) and (card.gain or 0)>0 and not B.purchase_block(card.item)) then return true end
        end
    end
    return false
end
-- Estimate using a separate inventory without the exact victim, not the planner’s inferred weakest item.
local function delta(o,e,st,prof,view,cost)
    local sim={}
    for k,v in pairs(st) do sim[k]=v end
    sim.counts={};for k,v in pairs(st.counts) do sim.counts[k]=v end
    sim.equipped={};sim.backpack={}
    for _,x in ipairs(st.equipped) do if x~=e then sim.equipped[#sim.equipped+1]=x end end
    for _,x in ipairs(st.backpack) do if x~=e then sim.backpack[#sim.backpack+1]=x end end
    sim.counts[e.name]=math.max(0,(sim.counts[e.name] or 0)-1)
    if e.slot<6 then sim.free=(st.free or 0)+1;sim.cap_items=B.owned_cap_count(st)-1
    else sim.bp_free=(st.bp_free or 0)+1 end
    local used={}
    for _,p in ipairs(o.parts) do if p.owned and p.item then used[#used+1]=p.item end end
    local gain,worth,rep,eq,bp,_,mult,tag,core=scope.slot_change(o.item,used,sim,prof,view,cost,o.pinned)
    if not gain or gain<=0 or not worth or worth<=0 or rep or not mult or mult<0.75 then return end
    local lost=e.value or B.keep_score(e.name,prof,view,nil)
    if not lost or lost<=0 then return end
    for i in pairs(eq or {}) do lost=lost+(sim.equipped[i].value or math.huge) end
    for i in pairs(bp or {}) do lost=lost+(sim.backpack[i].value or math.huge) end
    return math.min(worth-lost,gain-(e.value or 0)),mult,core
end
-- Only a two-sided, auto-observed exchange can create a retirement ticket.
function B.replaced(hero,ps,cur,t)
    if not ps.old or not ps.from or cur~=ps.from or ps.src<6 or ps.dst>=6 or ps.restore or B.box_layout then return end
    local it=NPC.GetItemByIndex(hero,ps.src)
    if it~=ps.old or Entity.GetIndex(it)~=ps.old_idx or Ability.GetName(it)~=ps.old_name then return end
    Log.Write('[装备整理] 双向确认 '..ps.bp_name..' 换下 '..ps.old_name)
    if B.EARLY_JUNK[ps.old_name] and not ps.manual and ps.delta>=500 then
        B.retirable=B.retirable or {}
        B.retirable[ps.src]={hero=hero,ps=ps,at=t}
    end
end

function B.retire_step(t,money,final)
    local hero=Heroes.GetLocal()
    local pending=B.retire_pending
    if pending then
        if hero~=pending.hero or t<pending.sent or buyer.visit~=pending.visit then B.retire_pending=nil;return false end
        local gone=true
        for i=0,8 do
            local it=NPC.GetItemByIndex(hero,i)
            if it and (it==pending.old or Entity.GetIndex(it)==pending.id) then gone=false end
        end
        local gained=money and money>pending.balance
        if not (gone and gained) and t-pending.sent<1.6 then buyer.next=t+0.16;return true end
        B.retire_pending=nil
        Log.Write('[过渡装备] '..pending.name..(gone and gained and ' 已离栏并观察到金币增加' or ' 出售未确认，不重发'))
        shop.next=0;buyer.next=t+0.25
        return true
    end
    local pool=B.retirable
    local state=shop.state
    local f=B.endshop
    if not pool or not next(pool) or not state or not state.backpack or not shop.prof or not shop.offers or not shop.counts
        or not money or not hero or not Entity.IsAlive(hero) or not shop_open() or not selfplay_on() or not buyer.visit
        or not ui.sell_weak:Get() or not B.swap_custom or not ui.auto_swap:Get() or ui.equip_only:Get()
        or buyer.active or buyer.gold or buyer.tool_job or buyer.socket or buyer.reroll_wait or buyer.life_job or buyer.pending_tool
        or B.pending_swap or B.box_layout or B.pending_loose_move or B.close_grid_plan or grid_open() or t<(buyer.next_swap_t or 0)
        or (f and (f.abort or f.awaiting or f.pending or f.ticket)) or B.retired_visit==buyer.visit then return false end
    local player=Players and Players.GetLocal and Players.GetLocal()
    if not player or not Item.IsCombineLocked then return false end
    local now=GameRules.GetGameTime()
    for slot=0,5 do if not NPC.GetItemByIndex(hero,slot) then return false end end
    for slot=6,8 do
        local r=pool[slot]
        if r then
            local p=r.ps
            local it,up=NPC.GetItemByIndex(hero,slot),NPC.GetItemByIndex(hero,p.dst)
            local id=p.old_name
            if hero~=r.hero or now<r.at or now-r.at>300 or it~=p.old or up~=p.from or Ability.GetName(it)~=id
                or Ability.GetName(up)~=p.bp_name or Entity.GetIndex(it)~=p.old_idx or Entity.GetIndex(up)~=p.idx then
                pool[slot]=nil
            elseif now-r.at>=0.65 and B.EARLY_JUNK[id] and B.swap_rule(id)==0 and B.is_cap_item(id,it)
                and B.is_cap_item(p.bp_name,up) and B.item_cost(p.bp_name)>B.item_cost(id) and B.end_age(id,it)>=2
                and not B.plan_keep(shop.strategy,id,shop.counts,shop.offers) then
                for _,e in pairs(state.backpack) do
                    if e.slot==slot and e.name==id and not protected(e,it,{item=p.bp_name},final)
                        and B.keep_score(p.bp_name,shop.prof,shop.view,nil)>=B.keep_score(id,shop.prof,shop.view,nil)+500
                        and B.end_empty_socket(slot,p.old_idx) and NPC.GetItemByIndex(hero,slot)==it and NPC.GetItemByIndex(hero,p.dst)==up then
                        local lib=B.AUG or use('assets.dc_augments')
                        local by,_,counts,ids=lib.read_affix_manager(B.game_mode())
                        if not counts or counts[p.old_idx]==nil or not ids or not by or next(ids[p.old_idx] or {}) or next(by[p.old_idx] or {}) then return false end
                        local ord=Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_SELL_ITEM or 17
                        local issuer=Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY or 3
                        pool[slot]=nil;B.retired_visit=buyer.visit
                        local ok,sent=pcall(Player.PrepareUnitOrders,player,ord,nil,Vector(0,0,0),it,issuer,hero,false,false,false,true,'dc_build')
                        if ok and sent~=false then
                            B.retire_pending={hero=hero,visit=buyer.visit,sent=t,old=it,id=p.old_idx,name=id,balance=money}
                            Log.Write('[过渡装备] 请求出售 '..id..'，等待读回')
                        else Log.Write('[过渡装备] 请求失败 '..id) end
                        buyer.next_swap_t=t+3;buyer.next=t+0.25
                        return true
                    end
                end
            end
        end
    end
    return false
end

function B.try_swap_weak_slot(money,final,t)
    if not ui.sell_weak:Get() or buyer.tool_job or buyer.socket or buyer.active then return false end
    if not B.endshop then B.end_track(money) end
    local f=B.endshop
    if f.abort or f.pending or f.awaiting or (buyer.swaps or 0)>=(final and 3 or 2) or t<(buyer.next_swap_t or 0) then return false end
    local st,hero,player=shop.state,Heroes.GetLocal(),Players and Players.GetLocal and Players.GetLocal()
    if not st or not hero or not player or not Entity.IsAlive(hero) or not shop.prof or not st.equipped or not st.backpack
        or B.owned_cap_count(st)<B.max_items_cap() then return false end
    local late=final or B.is_late_shop()
    local best,score=nil,0
    local function consider(o,cost,e)
        if not e.slot or e.slot>=6 then return end
        local it=NPC.GetItemByIndex(hero,e.slot)
        if not it or Ability.GetName(it)~=e.name or not B.is_cap_item(e.name,it) then return end
        local id,idx=e.name,Entity.GetIndex(it)
        local weak=e.raw or B.is_raw_component(id) or B.EARLY_JUNK[id]
        local age=B.end_age(id,it)
        if not final and not late and (not weak or age<2) then return end
        if not final and weak and age<3 and (not late or B.plan_keep(shop.strategy,id,shop.counts,shop.offers)) then return end
        if protected(e,it,o,final) then B.end_note(id,'核心/在用零件/保留');return end
        if not B.end_empty_socket(e.slot,idx) then B.end_note(id,'镶嵌、提取锁或状态未知');return end
        local net,m,core=delta(o,e,st,shop.prof,shop.view,cost)
        local floor=final and 180 or (late and 500 or 950)
        if not net or net<floor or (not weak and (net<1100 or not late)) or (not late and not core and m<1.05) then
            B.end_note(o.item,'替换净收益不足');return
        end
        local rank=net+(core and 300 or 0)+(weak and 200 or 0)
        if rank>score then best={o=o,e=e,it=it,idx=idx,cost=cost,net=net};score=rank end
    end
    for _,o in ipairs(shop.offers or {}) do
        local ok,cost=eligible(o,money,final)
        if ok then
            if B.slots_can_fit(o,1) then
                for _,e in ipairs(st.equipped) do consider(o,cost,e) end
            else B.end_note(o.item,'出售一件后仍缺格') end
        end
    end
    if not best then return false end
    local o,e=best.o,best.e
    local k=o.item..':'..o.slot
    if not held(o) then
        if B.lock_pending and B.lock_pending[o.slot] and t<(B.lock_pending[o.slot].until_t or 0) then return pause(t) end
        if f.sent[k] or not (ui.auto_pin and ui.auto_pin:Get()) or not B.send_lock_item(o.slot,o.item,true) then
            f.reject[k]=true;B.end_note(o.item,'锁定未确认，不卖');return false
        end
        f.sent[k]=true;return pause(t)
    end
    if NPC.GetItemByIndex(hero,e.slot)~=best.it or not eligible(o,gold() or 0,final) or not B.end_empty_socket(e.slot,best.idx) then return false end
    local victim,before=best.it,0
    for i=0,8 do
        local item=NPC.GetItemByIndex(hero,i)
        if item and Ability.GetName(item)==o.item then before=before+1 end
    end
	local sell_ord = Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_SELL_ITEM or 17
	local issuer = Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY or 3
	local ok_sell,sent = pcall(Player.PrepareUnitOrders, player, sell_ord, nil, Vector(0, 0, 0), victim, issuer, hero, false, false, false, true, "dc_build")
	if ok_sell and sent~=false then
		buyer.swaps = (buyer.swaps or 0) + 1
		buyer.next_swap_t = t + 3.0
        f.pending={idx=best.idx,from=e.name,id=o.item,key=k,cost=best.cost,slot=o.slot,visit=buyer.visit,until_t=t+1.5,before=before}
        Log.Write(string.format('[商店换装] 实锁 %s 预算%d，卖出%s，预计净增%d',o.item,math.floor(best.cost),e.name,math.floor(best.net)))
        return pause(t)
    end
    f.reject[k]=true;B.end_note(o.item,'出售指令失败');return false
end
end


-- Closing the window and returning to the same shop does not refill its budget.
function B.reroll_visit(round,hero,t)
	local prev=buyer.reroll_round
	if not prev or prev.hero~=hero or round<=0 or prev.round~=round or t<prev.t then
		buyer.rerolls,buyer.free_rerolls,buyer.reroll_spent,buyer.visit_money=0,0,0,nil
	end
	buyer.reroll_round={round=round,hero=hero,t=t}
	B.shop_rerolls_done=buyer.rerolls or 0
end

-- Called only after buying and pin management. A locked card will survive a roll.
local function underbuilt(money)
	local st=shop.state
	return money>=3500 and st and (st.free or 0)>=2 and B.owned_cap_count(st)<B.max_items_cap()
end

local function free_search(sp,st,can_socket,search_build)
	local c=shop.strategy or {}
	local open=false
	for _,o in ipairs(shop.offers or {}) do
		local id=o.item
		if not id then return false end
		if not o.pinned then
			open=true
			if not B.excluded(id) and not B.is_banned_item(id,shop.view) and not already_owned(o) then
				if B.wanted(id) or B.target_relic(id) or o.is_ach_relic or o.is_ach_relic_part then return false end
				-- At a large balance the planner already passed on generic cards.
				-- Preserve specific build goals and unfinished upgrades, even if too expensive.
				if not o.defer and B.plan_allows(c,o) and o.aug_fit~="curse" and not B.route_skip(o,false)
					and (B.plan_rank(c,o)>0 or ((not c.six or not c.six.strict) and (o.is_core or o.is_upgrade)) or id==c.finish or (not c.six and c.targets and c.targets[id])
						or (buyer.crafted_items and buyer.crafted_items[id])
						or (not search_build and (o.mult or 0)>=1)) then return false end
			end
		end
	end
	if not sp.aug_pinned and can_socket then
		for _,sc in ipairs(sp.scrolls or {}) do
			if not sc.is_curse and B.scroll_fits(sc,st) and (sc.top_scroll
				or (sc.extra_charge and (st.sabre_socket or 0)>0)) then return false end
		end
	end
	return open
end

-- A discounted alternative should not consume the whole budget before we
-- have looked for the active build. This path can only request a free roll.
function B.search_before_purchase(p,money)
	local c=shop.strategy
	local a=c and c.prof and c.prof.bias
	if not (a and a.meta and shop.specials and shop.specials.reroll_ready and shop.specials.reroll==0
		and ui.auto_reroll:Get() and underbuilt(money)) or c.spike or c.round>=13 or buyer.reroll_blocked
		or shop.save_target or (buyer.free_rerolls or 0)>=6 then return false end
	if not p.item or (p.kind and p.kind~="offer") or (p.cost or 0)<money*0.60
		or not B.is_cap_item(p.item) or p.pinned or p.is_upgrade or p.is_boots_upgrade or p.is_ach_relic
		or p.is_ach_relic_part or p.is_good_souvenir or p.signature_aug or p.strategy=="dodge"
		or p.item=="item_cyclone" or p.item=="item_wind_waker" or B.wanted(p.item)
		or p.item==c.finish or (ITEM_DATA[p.item] or {}).boots then return false end
	if c.six then
		if B.plan_rank(c,p)>0 then return false end
	else
		for _,id in ipairs(a.meta.items) do
			if id==p.item or B.is_part_of(p.item,id) then return false end
		end
	end
	for _,o in ipairs(shop.picked or {}) do
		local item=(o.live or o).item
		if item and ((c.six and c.six.by[item]) or (not c.six and a.meta_index[item])) then return false end
	end
	return true
end

-- Paid rerolls are charged at dispatch, not at acknowledgement. These entries
-- survive shop closes, round changes and hero handle changes. Keep only one run.
do
    local key='roll_budget_v1'
    local function match_id()
        if not (GameRules and GameRules.GetMatchID) then return end
        local ok,v=pcall(GameRules.GetMatchID)
        local n=ok and tonumber(v)
        if n and n>0 and n%1==0 then return string.format('%.0f',n) end
    end
    local function save(a)
        if not (a.id and Config and Config.WriteString) then return end
        local text=string.format('%s:%d:%d:%d:%d:%d',a.id,a[10],a[11],a[12],a.n,a.gold)
        if (a.extra or 0)>0 then text=text..':'..a.extra end
        local ok,res=pcall(Config.WriteString,'dc_shared',key,text)
        if not ok or res==false then Log.Write('[刷新预算] 保存失败，本局继续按内存限额') end
    end
    local function ledger()
        local id=match_id()
        local a=buyer.roll_ledger
        if a and (not id or a.id==id) then return a end
        local prev=a and not a.id and a
        a={id=id,[10]=0,[11]=0,[12]=0,n=0,gold=0}
        if id and Config and Config.ReadString then
            local ok,v=pcall(Config.ReadString,'dc_shared',key,'')
            if not ok or type(v)~='string' then return nil end
            if v:sub(1,#id+1)==id..':' then
                local body,extra=v:match('^(%d+:%d+:%d+:%d+:%d+:%d+):(%d+)$')
                local x,y,z,n,g=(body or v):match('^%d+:(%d+):(%d+):(%d+):(%d+):(%d+)$')
                a.extra=tonumber(extra) or 0
                if a.extra>99 then return nil end
                if not x or #v>80 then return nil end
                a[10],a[11],a[12],a.n,a.gold=tonumber(x),tonumber(y),tonumber(z),tonumber(n),tonumber(g)
                if a.n>5 or (a.n==0)~=(a.gold==0) then return nil end
            end
        end
        -- Match IDs can be delayed. Never give back a slot used before one appeared.
        if prev then
            for i=10,12 do a[i]=math.max(a[i],prev[i]) end
            a.n,a.gold=math.max(a.n,prev.n),math.max(a.gold,prev.gold)
            a.extra=math.max(a.extra or 0,prev.extra or 0)
            save(a)
        end
        buyer.roll_ledger=a
        return a
    end
    function B.reset_roll_budget()
        local a=buyer.roll_ledger
        buyer.roll_ledger=nil
        if a and a.id and Config and Config.ReadString and Config.WriteString then
            local ok,v=pcall(Config.ReadString,'dc_shared',key,'')
            if ok and type(v)=='string' and v:sub(1,#a.id+1)==a.id..':' then
                pcall(Config.WriteString,'dc_shared',key,'')
            end
        end
    end
    local function ordinary(a)
        local n=a.extra or 0
        for i=10,12 do if a[i]>0 then n=n+1 end end
        return n,a[10]+a[11]+a[12]
    end
    -- A charge matching a refresh quote isn't proof of a reroll. Reserve it
    -- defensively, even when the unexpected debit exceeds the normal cap.
    function B.reserve_suspect(r,spent)
        buyer.reroll_blocked=true
        if not (spent>0 and spent<math.huge) then return end
        spent=math.ceil(spent)
        buyer.reroll_spent=(buyer.reroll_spent or 0)+spent
        buyer.rerolls=(buyer.rerolls or 0)+1
        local a=ledger()
        if not a or not (r==13 or (r and a[r] and type(r)=='number')) then
            Log.Write('[刷新预算] 无法核验轮次或账本，停止本店刷新')
            return
        end
        local n,total
        if r==13 then
            a.n,a.gold=math.min(5,a.n+1),a.gold+spent
            n,total=a.n,a.gold
        else
            if a[r]>0 then a.extra=math.min(99,(a.extra or 0)+1) end
            a[r]=a[r]+spent
            n,total=ordinary(a)
        end
        save(a)
        Log.Write(string.format('[刷新预算] 第%d轮 疑似同价扣款%d金 保守占额%d次/%d金，停止本店刷新',r,spent,n,total))
    end
    function B.safe_roll_budget(money,cost,final)
        if type(money)~='number' or money~=money or type(cost)~='number' or cost<0 or cost>money or cost%1~=0 then return false,'价格或余额异常' end
        if cost==0 then return true end
        local r=B.current_round()
        if type(r)~='number' or r%1~=0 or r<10 or r>13 or (r==13)~=final then return false,'仅第10–12轮及第13轮允许付费' end
        if not final then
            if shop.save_target then return false,'正在攒钱' end
            local six=shop.strategy and shop.strategy.six
            if six and money-cost<math.max(six.reserve or 0,six.finish and six.finish.amount or 0) then return false,'为核心装备留金' end
        end
        local a=ledger()
        if not a then return false,'无法核验本局预算' end
        local spent=buyer.reroll_spent or 0
        local used=buyer.rerolls or 0
        if final then
            spent=math.max(spent,a.gold)
            local count=math.max(used,a.n)
            if count>=5 then return false,'终局3+2次已用完' end
            if spent+cost>1500 then return false,'终局累计刷新费上限1500金' end
            if count>=3 then
                -- Check purchasing power in final_shop.roll_budget at selection and again before dispatch.
                local e,f=B.endshop,buyer.final
                if buyer.reroll_blocked or buyer.reroll_wait or buyer.gold~=nil or buyer.active or buyer.craft_expect
                    or buyer.socket or buyer.life_job or buyer.tool_job or B.pending_swap or B.pending_loose_move or (f and (f.pending or f.bought))
                    or (e and (e.pending or e.ticket or e.awaiting)) then
                    return false,'终局加刷等待交易或镶嵌确认'
                end
            end
        else
            local n,total=ordinary(a)
            if used>0 or a[r]>0 then return false,'普通每轮最多1次' end
            if n>=2 or total+cost>500 then return false,'普通整局限额2次/500金' end
            if spent+cost>math.floor((money+spent)*0.16) then return false,'普通轮16%保护' end
        end
        return true,nil,a,r
    end
    -- Only called after validating the live button, price and balance. An uncertain
    -- click or a timeout must not trigger a second attempt with the same budget.
    function B.book_roll(money,cost,final)
        local ok,_,a,r=B.safe_roll_budget(money,cost,final)
        if not ok or not a then return false end
        local n,total,limit
        if final then
            a.n,a.gold=a.n+1,a.gold+cost
            n,total,limit=a.n,a.gold,'终局 3+2次/1500金'
            if n>3 then
                Log.Write(string.format('[终局加刷] 预占第%d/2次 余额%d 报价%d，确认后优先复购',n-3,money,cost))
            end
        else
            a[r]=cost
            n,total=ordinary(a)
            limit='普通整局 2次/500金'
        end
        save(a)
        Log.Write(string.format('[刷新预算] 第%d轮 本次预占%d金 累计%d次/%d金 上限%s',r,cost,n,total,limit))
        return true
    end
    function B.roll_overcharge(r,delta)
        local a=buyer.roll_ledger
        if not a or not r or delta<=0 then return end
        if r==13 and a.n>0 then a.gold=a.gold+delta
        elseif a[r] and a[r]>0 then a[r]=a[r]+delta
        else return end
        save(a)
    end
end
-- A zero-price shop roll still consumes a limited charge. Require evidence
-- of purchasing power in the current unlocked stock, not just a free slot.
do
    local function priced(price,money)
        return type(price)=='number' and price>0 and price<=money
    end
    function B.free_roll_affordable(money)
        if type(money)~='number' or not (money>0 and money<math.huge) then return false end
        local sp,st=shop.specials,shop.state
        if not sp or not st then return false end
        for _,o in ipairs(shop.offers or {}) do
            if o.item and o.slot~=nil and not o.pinned and not o.observed_pin and not o.defer
                and not B.NEVER_BUY[o.item] and o.aug_fit~='curse' then
                -- The planner adjusts cost for parts already owned. Don't use
                -- a single cheap component or the undiscounted display price.
                local cost,parts=o.cost or o.price or 0,o.parts_sum or 0
                if type(cost)=='number' and type(parts)=='number' and priced(math.max(cost,parts),money)
                    and not B.purchase_block(o.item) and B.all_parts_buyable(o) and B.slots_can_fit(o) then return true end
            end
        end
        if not sp.aug_pinned and (st.empty_sockets or 0)>0
            and not (B.sockets_full_sig and B.sockets_full_sig==B.socket_signature()) then
            for _,sc in ipairs(sp.scrolls or {}) do
                if sc.aug and sc.index~=nil and not sc.pinned and not sc.defer and not sc.is_curse
                    and priced(sc.price or sc.cost,money) and B.scroll_fits(sc,st) then return true end
            end
        end
        for _,p in ipairs(sp.offers or {}) do
            if p.kind=='offer' and p.item and p.index~=nil and not p.pinned and not p.defer
                and not p.is_curse and not B.NEVER_BUY[p.item] and priced(p.price or p.cost,money)
                and not B.purchase_block(p.item) then return true end
        end
        return false
    end
    -- Check after re-reading the button, just before either click path.
    function B.free_roll_live()
        local balance=gold()
        return shop.specials and shop.specials.reroll==0 and balance==shop.money
            and B.free_roll_affordable(balance)
    end
end
function B.can_reroll(money, life, want_max_life)
	if not (ui.auto_reroll and ui.auto_reroll:Get()) then return false, nil end
	if buyer.reroll_blocked then return false, nil end
	local final_s = B.is_final_shop()
	local counts = shop.counts or {}
	-- NEVER reroll past an affordable, buyable pinned card (prevents rolling around the 6th pinned item!)
	for _, o in ipairs(shop.offers or {}) do
		if not o.defer and o.pinned and o.item and o.parts and o.slot ~= nil and not B.NEVER_BUY[o.item]
			and B.plan_allows(shop.strategy,o) and not B.route_skip(o) then
			local k = (o.item or "?") .. ":" .. tostring(o.slot or 0)
			if not buyer.skip[k] and not already_owned(o) then
				local need_g = math.max(o.cost or 0, o.parts_sum or 0)
				local owned_all = math.max(B.card_part_counts(o), B.effective_owned_parts(o, counts))
				local has_pair = B.owned_pair_upgrade(o.item, counts, shop.view) ~= nil
				if need_g > 0 and money >= need_g and ((o.mult or 0) >= 0.80 or o.is_ach_relic or o.is_ach_relic_part)
					and B.cap_allows(o.item, owned_all, shop.state, o.is_core, o.cost, has_pair, true)
					and B.all_parts_buyable(o) and B.slots_can_fit(o) then
					return false, nil
				end
			end
		end
	end
	-- Only block reroll for save_target when it is an unpinned card (and never in the final pre-boss shop)
	if not final_s and shop.save_target and shop.save_target.kind ~= "craft" and not shop.save_target.pinned then
		return false, nil
	end
	local sp = shop.specials
	if not (sp and sp.reroll_ready and sp.reroll ~= nil and sp.reroll_panel and sp.reroll_panel:IsValid()) then
		return false, nil
	end
	local cost = sp.reroll
	if ui.free_search:Get() and (cost~=0 or (shop.save_target and not shop.save_target.pinned)) then return false,nil end
    if cost==0 and not B.free_roll_affordable(money) then
        B.end_roll('免费保留:无可负担的未锁商品',money)
        return false,nil
    end
    local allowed,why=B.safe_roll_budget(money,cost,final_s)
    if not allowed then
        B.end_roll(why,money)
        return false,nil
    end
	if final_s then
		if want_max_life and life and life.price and money>=life.price then return false,nil end
		return scope.final_shop.roll_budget(money,cost)
	end
	local st = shop.state
	local cap_n = B.owned_cap_count(st)
	local phase = B.build_phase(st, shop.view)
	local paid = buyer.rerolls or 0
	local has_open_sockets = st and (st.empty_sockets or 0) > 0 and not (B.sockets_full_sig and B.sockets_full_sig == B.socket_signature())
	-- Count pinned vs unpinned item offers and total gold still needed for pinned cards!
	local pinned_offers, unpinned_offers, pinned_need = 0, 0, 0
	local has_good_unpinned = false
	for _, o in ipairs(shop.offers or {}) do
		if o.item then
			if o.pinned then
				pinned_offers = pinned_offers + 1
				pinned_need = pinned_need + math.max(o.cost or 0, o.parts_sum or 0)
			else
				unpinned_offers = unpinned_offers + 1
				if not o.defer and B.plan_allows(shop.strategy,o) and (B.plan_rank(shop.strategy,o)>0 or o.is_core or (o.mult or 0) >= 1.00) and o.aug_fit ~= "curse" and not already_owned(o) then
					has_good_unpinned = true
				end
			end
		end
	end
	local aug_pinned = sp.aug_pinned == true
	if cost == 0 then
		if (buyer.free_rerolls or 0) >= 6 then return false, nil end
		local search_build=not final_s and underbuilt(money)
		if ui.free_search:Get() or search_build then
			if free_search(sp,st,has_open_sockets,search_build) then return true,0 end
			return false,nil
		end
		-- Skip even a free reroll if literally every item slot AND augments are pinned (or no open sockets)
		if unpinned_offers == 0 and (aug_pinned or not has_open_sockets) then return false, nil end
		local any_buyable_now = false
		for _, o in ipairs(shop.offers or {}) do
			if o.item and not o.pinned then
				local need = math.max(o.cost or 0, o.parts_sum or 0)
				if o.defer or (need > 0 and money >= need) then any_buyable_now = true break end
			end
		end
		local aug_use = has_open_sockets and not aug_pinned
		if not any_buyable_now and not aug_use then return false, nil end
		-- Don't burn a free reroll when 2+ cards are already pinned and only 0-1 unpinned slot exists (unless hunting scrolls in affixes phase)
		if pinned_offers >= 2 and unpinned_offers <= 1 and not (phase == "affixes" and aug_use) then
			return false, nil
		end
		-- Don't roll away a genuinely strong unpinned card just to use a free reroll
		if has_good_unpinned and not final_s then return false, nil end
		return true, 0
	end
	-- Paid reroll budget: per-visit spend cap + never dip into the gold reserved for a hearts purchase we want.
	-- Phase 5 (Build Brain 4.0): in the FINAL pre-boss shop, convert ~90% of spare gold into S-augments/Tools/consumables!
	buyer.visit_money = math.max(buyer.visit_money or 0, money)
	local reserve = 0
	if life and life.price and not buyer.life_blocked and B.want_life_priority(life) and B.spend_allowed(shop.strategy,life,money,life.price) then reserve = life.price end
	if not final_s and shop.strategy and shop.strategy.six then
		local p=shop.strategy.six
		reserve=reserve+math.max(p.reserve or 0,p.finish and p.finish.amount or 0)
	end
	local budget = math.max(final_s and 1200 or 500, buyer.visit_money * (final_s and 0.90 or 0.14))
	if (buyer.reroll_spent or 0) + cost > budget or (money - cost) < reserve then
		return false, nil
	end
	-- Hard low-gold floor: NEVER blow last gold on a paid reroll when we can't afford anything after!
	if (not final_s and (money < 1200 or (money - cost) < 750))
		or (final_s and (money < 650 or (money - cost) < 400)) then
		return false, nil
	end
	-- If 2+ item cards are ALREADY pinned (even in a 4-card shop!), stop burning paid reroll gold!
	-- Every gold spent rolling delays buying the 2-3 core items we ALREADY found and pinned.
	if unpinned_offers == 0 then
		if not (has_open_sockets and not aug_pinned and money >= (final_s and 1800 or 3600)) then
			return false, nil
		end
	elseif pinned_offers >= 2 then
		local hunting_scroll = phase == "affixes" and has_open_sockets and not aug_pinned and money >= 3200
		local rich_surplus = (final_s and money >= 1800)
			or (money >= math.max(7000, pinned_need + 2200) and (money - cost) >= 3500)
		if not hunting_scroll and not rich_surplus then
			return false, nil
		end
	end
	-- NEVER waste paid reroll gold while a ready "CRAFTABLE FROM INVENTORY" recipe is waiting to be combined!
	if not final_s then
		for _, cr in ipairs(sp.crafts or {}) do
			if not cr.defer and B.plan_allows(shop.strategy,cr) and not covered(cr) and cr.cost and cr.cost > 0 and money < cr.cost + 900 then
				return false, nil
			end
		end
		-- If we have a pinned save_target, protect gold once we're >=45% of the way (or within 1200g) to buying it!
		if shop.save_target and shop.save_target.cost and shop.save_target.cost > money then
			local gap = shop.save_target.cost - money
			if gap <= 1200 or (money >= shop.save_target.cost * 0.45 and money < 6000) then
				return false, nil
			end
		end
		-- Only protect gold for a LAST missing life (filled <= 1) when lives policy actually wants it & close to affording!
		local last_life = want_max_life and life and (life.filled or 0) <= 1
		if last_life and life.price and money < life.price
			and money >= life.price * 0.72 and (life.price - money) <= 1100 then
			return false, nil
		end
	end
	-- Phase-aware paid reroll thresholds (scales up cleanly in final shop for 100% gold conversion!)
	if phase == "affixes" and has_open_sockets then
		local max_ap = money >= 9000 and 8 or 4
		if money >= 1600 and paid < max_ap and cost <= math.min(900, money * 0.16) and (money - cost) >= 900 then
			return true, cost
		end
		if money < 2400 then return false, nil end
	elseif cap_n >= B.max_items_cap() and money < 2400 then
		return false, nil
	end
	if st and (st.free or 0) <= 0 and (st.bp_free or 0) <= 0 and phase ~= "affixes" and money < 4200 then
		return false, nil
	end
	-- Achievement Relic / Souvenir hunt reroll: when farming missing relics with surplus gold & < 2 pins, roll to find them!
	if ACH and ACH.relic_mode and ACH.relic_mode() and pinned_offers < 2 and unpinned_offers >= 2 then
		local has_relic_shown = false
		for _, o in ipairs(shop.offers or {}) do
			if o.is_ach_relic then has_relic_shown = true break end
		end
		if not has_relic_shown and money >= 2600 and paid < 5 and cost <= math.min(600, money * 0.14) and (money - cost) >= 1800 then
			return true, cost
		end
	end
	-- Detect completely weak / off-build / cursed shop (worth an affordable early reroll!)
	local all_weak = unpinned_offers >= 2
	for _, o in ipairs(shop.offers or {}) do
		if not o.pinned and (o.is_core or (o.mult or 0) >= 0.96) and o.aug_fit ~= "curse" then
			all_weak = false
			break
		end
	end
	-- A paid reroll only makes sense when the current offers are really bad (nothing core / strong to roll around)
	if money < 11000 and not all_weak then return false, nil end
	if money >= 18000 then
		if paid < 12 and cost <= math.min(2400, money * 0.12) and (money - cost) >= 6500 then return true, cost end
	elseif money >= 11000 then
		if paid < 8 and cost <= math.min(1600, money * 0.14) and (money - cost) >= 4800 then return true, cost end
	elseif money >= 7000 then
		if paid < 6 and cost <= math.min(1200, money * 0.16) and (money - cost) >= 3400 then return true, cost end
	elseif money >= 4500 then
		if paid < 4 and cost <= math.min(800, money * 0.14) and (money - cost) >= 2600 then return true, cost end
	elseif money >= 2800 then
		if paid < 3 and cost <= math.min(500, money * 0.13) and (money - cost) >= 1700 then return true, cost end
	elseif money >= 1400 and unpinned_offers >= 2 and (all_weak or (st and (st.real_items or 0) <= 2)) then
		local max_p = all_weak and 2 or 1
		if paid < max_p and cost <= math.min(220, money * 0.12) and (money - cost) >= 1000 then return true, cost end
	end
	return false, nil
end

function B.trigger_reroll(way,cost)
	local panel = shop.specials and shop.specials.reroll_panel
    if buyer.reroll_blocked or not ui.auto_reroll:Get() or type(cost)~='number' then return false end
    if cost~=0 and not B.safe_roll_budget(gold(),cost,B.is_final_shop()) then return false end
	if B.is_final_shop() then
		if way~=1 or not ui.auto_reroll:Get() or not panel or not panel:IsValid() then return false end
		local live={}
		B.read_reroll(live)
		if not live.reroll_ready or live.reroll_panel~=panel or live.reroll~=cost then return false end
        if cost>0 then
            local balance=gold()
            if ui.free_search:Get() or (shop.money and balance~=shop.money) or not scope.final_shop.roll_budget(balance,cost) then return false end
            if not B.book_roll(balance,cost,true) then return false end
        end
		if cost==0 and (live.free_left~=shop.specials.free_left or not B.free_roll_live()) then return false end
		return click(B.REROLL_JS_1,panel)
	end
	if cost==0 or ui.free_search:Get() then
		if way~=1 or cost~=0 or not panel or not panel:IsValid() or not B.live_free_roll(panel,shop.specials.free_left) then return false end
		if not B.free_roll_live() then return false end
		return click(B.REROLL_JS_1,panel)
	end
    -- Ordinary paid rerolls must use the same live panel and the same quote.
    if way~=1 or not ui.auto_reroll:Get() or buyer.reroll_blocked or type(cost)~='number' or cost<=0
        or not panel or not panel:IsValid() or cost~=shop.specials.reroll then return false end
    local live={}
    B.read_reroll(live)
    if not live.reroll_ready or live.reroll_panel~=panel or live.reroll~=cost or live.free_left~=shop.specials.free_left then return false end
    local balance=gold()
    if type(balance)~='number' or balance<cost or (shop.money and balance~=shop.money) then return false end
    if not B.book_roll(balance,cost,false) then return false end
    return click(B.REROLL_JS_1,panel)
end

-- JS helpers for socket picker (InventoryAugmentGrid):
-- 1) Click the exact socket panel directly (works for starting augments even without affix diff!)
B.CLICK_SOCKET_JS = [[
try {
  var p = $.GetContextPanel();
  if (p && p.IsValid && p.IsValid() && p.visible !== false && p.enabled !== false && p.BHasClass("EmptySocket")) {
    var target = p;
    var pt = p.paneltype || '';
    if (pt !== 'Button' && pt !== 'TextButton' && p.GetChildCount) {
      var n = p.GetChildCount();
      for (var i = 0; i < n; i++) {
        var ch = p.GetChild(i);
        if (ch && ch.visible !== false && (ch.paneltype === 'Button' || ch.paneltype === 'TextButton')) {
          target = ch; break;
        }
      }
    }
    $.DispatchEvent('Activated', target, 'mouse');
  }
} catch (e) {}
]]
B.CLICK_FILLED_JS = [[
try {
  var p = $.GetContextPanel();
  if (p && p.IsValid && p.IsValid() && p.visible !== false && p.enabled !== false && p.BHasClass && !p.BHasClass("EmptySocket") && !p.BHasClass("Disabled")) {
    var target = p;
    var pt = p.paneltype || '';
    if (pt !== 'Button' && pt !== 'TextButton' && p.GetChildCount) {
      var n = p.GetChildCount();
      for (var i = 0; i < n; i++) {
        var ch = p.GetChild(i);
        if (ch && ch.enabled !== false && ch.visible !== false && (ch.paneltype === 'Button' || ch.paneltype === 'TextButton')) {
          target = ch; break;
        }
      }
    }
    if (target.enabled !== false) $.DispatchEvent('Activated', target, 'mouse');
  }
} catch (e) {}
]]


-- 2) Close the InventoryAugmentGrid prompt ("Choose a socket to apply this augment to") after placing an augment
B.CLOSE_GRID_JS = [[
try {
  var grid = $.GetContextPanel();
  if (grid && grid.IsValid && grid.IsValid()) {
    var closed = false;
    var ids = ['CloseButton', 'CancelButton', 'ExitButton', 'DismissButton', 'Close'];
    for (var i = 0; i < ids.length; i++) {
      var b = grid.FindChildTraverse ? grid.FindChildTraverse(ids[i]) : null;
      if (b && b.IsValid && b.IsValid() && b.visible !== false && b.enabled !== false) {
        $.DispatchEvent('Activated', b, 'mouse');
        closed = true;
        break;
      }
    }
    if (!closed) {
      var gp = grid.GetParent ? grid.GetParent() : null;
      var searchRoot = gp || grid;
      var gr = grid.GetPositionWithinWindow ? grid.GetPositionWithinWindow() : {x: 0, y: 0};
      var gw = grid.actuallayoutwidth || 0;
      var bestBtn = null, bestScore = -1e9;
      var walk = function(p, d) {
        if (!p || d > 4 || p.visible === false) return;
        var pid = (p.id || '').toLowerCase();
        var pt = p.paneltype || '';
        if (pid === 'inventorygrid') return;
        if ((pt === 'Button' || pt === 'TextButton') || pid.indexOf('close') !== -1 || pid.indexOf('cancel') !== -1) {
          var pw = p.actuallayoutwidth || 0, ph = p.actuallayoutheight || 0;
          if (pw >= 16 && pw <= 88 && ph >= 16 && ph <= 88 && p.enabled !== false) {
            var pos = p.GetPositionWithinWindow ? p.GetPositionWithinWindow() : {x: 0, y: 0};
            var isClose = (pid.indexOf('close') !== -1 || pid.indexOf('cancel') !== -1) ? 5000 : 0;
            var sc = isClose + (pos.x - gr.x) - (pos.y - gr.y) * 2;
            if (isClose > 0 || (gw > 200 && pos.x >= gr.x + gw * 0.72 && pos.y <= gr.y + 120)) {
              if (sc > bestScore) { bestScore = sc; bestBtn = p; }
            }
          }
        }
        var n = p.GetChildCount ? p.GetChildCount() : 0;
        for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
      };
      walk(grid, 0);
      if (!bestBtn && searchRoot !== grid) walk(searchRoot, 0);
      if (bestBtn) {
        $.DispatchEvent('Activated', bestBtn, 'mouse');
        closed = true;
      }
    }
    if (!closed) {
      try { $.DispatchEvent('Cancel', grid); } catch (e2) {}
      try { $.DispatchEvent('UIPopupButtonClicked', grid); } catch (e3) {}
    }
  }
} catch (e) {}
]]

B.HIDE_GRID_JS = [[
try {
  var grid = $.GetContextPanel();
  if (grid && grid.IsValid && grid.IsValid() && grid.BHasClass && grid.BHasClass('ShowGrid')) {
    grid.RemoveClass('ShowGrid');
  }
} catch (e) {}
]]

-- 3) Only click an explicitly identified pending augment control.
-- (IMPORTANT: scan ALL of DotaHud, NOT CustomUIRoot — official Valve Dark Carnival HUD sits under HUDElements/DarkCarnivalGameHUD!)
B.OPEN_LOOSE_AUG_JS = [[
(function(){
try {
  var hud = $.GetContextPanel();
  if (!hud || !hud.IsValid || !hud.IsValid()) return;
  var best = null;
  var skipId = function(id) {
    return id === 'inventoryaugmentgrid' || id === 'darkcarnivalshop' || id === 'shoppanel'
      || id === 'basicitemscontainer' || id === 'enchantmentscrollscontainer'
      || id === 'limitedtimeofferscontainer' || id === 'npcdialogpanel'
      || id === 'minimap_container' || id === 'minimap_block'
      || id === 'inventory_list_container' || id === 'inventory_backpack_list'
      || id === 'inventory_tpscroll_container' || id === 'inventory_neutral_slot_container'
      || id === 'abilities' || id === 'ability_list' || id === 'scoreboard'
      || id === 'topbar' || id === 'killcam' || id === 'shop' || id === 'quickbuy'
      || id === 'combat_events' || id === 'hudchat' || id === 'shop_launcher_block';
  };
  // The permanent "All augments" button also has a gear icon.
  // Never infer a loose pickup from size, screen position or icon alone.
  var walk = function(p, d) {
    if (best || !p || d > 13 || p.visible === false || p.enabled === false || p.actualopacity <= 0.05) return;
    var id = (p.id || '').toLowerCase().replace(/[-_]/g,'');
    if (skipId((p.id || '').toLowerCase()) || /allaugment|allaffix|augmentall|affixall|affixviewer|augmentviewer|backpack|stash|library|collection|overview|inventoryslot/.test(id)) return;
    var cls = function(k) { return p.BHasClass && p.BHasClass(k); };
    if (cls('Hidden') || cls('Collapsed') || cls('Empty') || cls('EmptySocket') || cls('AllAugments') || cls('AugmentBackpack')) return;
    if ((p.paneltype === 'Button' || p.paneltype === 'TextButton') &&
        (/^(loose|pending|unassigned|queued|free)(augment|affix)(button|pickup|slot)?[0-9]*$/.test(id)
        || cls('LooseAugment') || cls('PendingAugment') || cls('UnassignedAugment'))) {
      best=p;
      return;
    }
    var n = p.GetChildCount ? p.GetChildCount() : 0;
    for (var i = 0; i < n; i++) walk(p.GetChild(i), d + 1);
  };
  walk(hud, 0);
  if (best) {
    $.DispatchEvent('Activated', best, 'mouse');
  }
} catch (e) {}
})();
]]

function B.schedule_close_grid(t, delay)
	B.close_grid_plan = {at = (t or os.clock()) + (delay or 0.35), tries = 0}
end

function B.close_socket_grid(force_hide)
	local grid = find("InventoryAugmentGrid")
	if not grid then return false end
	local ok_v, val = pcall(grid.IsValid, grid)
	if not (ok_v and val) then return false end
	if not grid_open() then return true end
	-- While the shop is open, NEVER run CLOSE_GRID_JS (it clicks parent CloseButton / dispatches Cancel,
	-- which closes the shop dialog itself!). Soft-hide the ShowGrid class instead.
	if shop_open() then
		pcall(Engine.RunScript, B.HIDE_GRID_JS, grid)
	else
		pcall(Engine.RunScript, B.CLOSE_GRID_JS, grid)
		if force_hide then
			pcall(Engine.RunScript, B.HIDE_GRID_JS, grid)
		end
	end
	sockets.next = 0
	return true
end

function B.tick_close_grid()
	local plan = B.close_grid_plan
	if not plan then return end
	local t = os.clock()
	if not grid_open() then
		B.close_grid_plan = nil
		sockets.view = nil
		return
	end
	if t < plan.at then return end
	plan.tries = (plan.tries or 0) + 1
	B.close_socket_grid(plan.tries >= 3)
	if plan.tries >= 4 then
		B.close_grid_plan = nil
	else
		plan.at = t + 0.45
	end
end

-- The global list can also gain an ally's augment on the same frame.
-- Match the ability stem and reject ambiguous batches instead of taking
-- the first entity in the hash iteration order.
-- Keep exact entity names for purchases. Normalize only the icon/skill comparison.
local icons={
	largo_song_fight_song="largo_fight_song",largo_song_good_vibrations="largo_healing_song",
	largo_song_double_time="largo_double_time",troll_warlord_whirling_axes_melee="troll_warlord_whirling_axes",
	troll_warlord_whirling_axes_ranged="troll_warlord_whirling_axes",tiny_grow="event_npc_tiny_grow",
	tubby_grow="event_npc_tiny_grow",zappy_spell_amp="event_npc_zappy_spell_amp",
	doozy_item_extra_charge="item_extra_charge",doozy_universal_amplifier="support_all",
}
local function skill_key(name)
	local key=(name or ""):lower():gsub("^item_dark_carnival_affix_",""):gsub("^dark_carnival_affix_","")
		:gsub("^item_dark_carnival_relic_","relic_"):gsub("_dc$",""):gsub("_dc_","_")
		:gsub("^hoodwink_bushwack%f[%A]","hoodwink_bushwhack")
	return icons[key] or key
end

local function matches_skill(ability,name)
	local want,key=skill_key(ability),skill_key(name)
	if want=="" then return false end
	if key==want then return true end
	if want=="keeper_of_the_light_spirit_form" and key:find("^keeper_of_the_light_spirit_form_illuminate_") then return false end
	return not ability:lower():find("dark_carnival_affix_",1,true) and not want:find("^item_")
		and key:sub(1,#want+1)==want.."_"
end
B.same_scroll=matches_skill
function B.scroll_receipt(before,cur,aug,local_items)
	local want=aug and aug.ability
	local found
	for idx in pairs(local_items or {}) do
		local name=cur[idx]
		if name and not before[idx] and not B.block_auto_affix(name) and (not want or want=="" or matches_skill(want,name)) then
			if found then return nil end
			found=idx
		end
	end
	if found then return found end
	for idx,name in pairs(cur) do
		if not before[idx] and not B.block_auto_affix(name) and (not want or want=="" or matches_skill(want,name)) then
			if found then return nil end
			found=idx
		end
	end
	return found
end

-- a bought scroll waits on the socket prompt; dark_carnival_move_affix answers it (slot -1)
-- Local bounded trace survives rotation of Umbrella's general debug.log.
function B.trace_socket(event,id,detail)
	pcall(function()
		local msg=table.concat({hero_key(),event,tostring(id or "-"),tostring(detail or "")}," ")
		if B.last_socket_msg==msg and os.clock()<(B.last_socket_log or 0)+8 then return end
		B.last_socket_msg,B.last_socket_log=msg,os.clock()
		local dir=Engine.GetCheatDirectory():gsub("[\\/]$","").."\\assets\\data\\"
		local file=dir.."dc_sockets.log"
		local input=io.open(file,"rb")
		local old=input and input:read(16384) or ""
		if input then input:close() end
		if #old>=12288 then old=old:sub(-8000):gsub("^[^\n]*\n","") end
		local out=io.open(file,"wb")
		if out then
			out:write(old,tostring(os.time())," ",msg:sub(1,180),"\n")
			out:close()
		end
	end)
end

-- An occupied socket can become free without changing the item handle.
-- Stale panels, a rejected click or an incompatible scroll are not evidence
-- that the entire inventory is full.
-- A missing row is not evidence that all slots are occupied. An affix
-- name without a resolved entity id is still an occupied socket.
function B.socket_capacity(hero,counts,ids,by)
	local known,partial=false,false
	for slot=0,5 do
		local it=NPC.GetItemByIndex(hero,slot)
		if it and Ability.GetName(it)~="item_moon_shard" then
			local ix=Entity.GetIndex(it)
			local n=ix and counts[ix]
			if not n or n<0 or n>7 then partial=true
			else
				for i=0,n-1 do
					known=true
					if not ((ids[ix] and ids[ix][i]) or (by and by[ix] and by[ix][i])) then
						return "free"
					end
				end
			end
		end
	end
	if partial or not known then return "unknown" end
	return "full"
end

function B.recheck_sockets(t,cur,slotted,counts,ids,hero,by)
	local status=B.socket_capacity(hero,counts,ids,by)
	local free=status=="free"
	if status=="unknown" and next(B.perm_bad_affixes or {}) and t>=(B.socket_probe or 0) then
		B.socket_probe=t+1
		local grid=scope.read_grid(true)
		local skip=B.socket_blocks(hero,t,B.bad_sock_slots)
		for _,cell in ipairs(grid and grid.cells or {}) do
			local it=cell.slot<=5 and NPC.GetItemByIndex(hero,cell.slot)
			local ix=it and Entity.GetIndex(it)
			if ix and not counts[ix] then
				for _,sock in ipairs(cell.sockets) do
					if sock.empty and not skip[cell.slot..":"..sock.index] and not (ids[ix] and ids[ix][sock.index]) then free=true end
				end
			end
		end
	end
	if status~="full" then B.sockets_full_sig=nil end
	for id,since in pairs(B.perm_bad_affixes or {}) do
		if not cur[id] or slotted[id] then
			B.perm_bad_affixes[id],B.bad_affixes[id],B.bad_affix_fails[id]=nil,nil,nil
		elseif free and type(since)=="number" and t-since>=6 and (B.bad_affix_fails[id] or 0)==2 then
			-- One last attempt only after the manager or the HUD shows capacity.
			B.perm_bad_affixes[id],B.bad_affixes[id]=nil,nil
			local key=B.retry_socket and B.retry_socket[id]
			if key then B.bad_sock_slots[key],B.sock_slot_fails[key]=nil,nil end
			if B.loose_queue and not (B.slotted_affixes and B.slotted_affixes[id]) then
				local queued=false
				for _,other in ipairs(B.loose_queue) do if other==id then queued=true;break end end
				if not queued then B.loose_queue[#B.loose_queue+1]=id end
			end
			if B.retry_socket then B.retry_socket[id]=nil end
			B.trace_socket("retry-verified",id,key)
		end
	end
end

-- Global events are wakeups. Only an explicit local destination and affix
-- can acknowledge a pending move without waiting for replication.
function B.socket_event(data,now)
	local p=B.pending_loose_move or (buyer.socket and buyer.socket.pending) or (buyer.final and buyer.final.pending)
	if not p then return end
	local id=p.affix or p.id
	local sent=p.sent_at or p.sent or p.at
	if not id or not sent or now<sent or now-sent>2 or type(data)~="table" then return end
	if not B.socket_event_keys then
		local keys={}
		for key in pairs(data) do keys[#keys+1]=tostring(key) end
		table.sort(keys)
		B.socket_event_keys=true
		B.trace_socket("event-keys",id,table.concat(keys,","))
	end
	local pid=data.player_id or data.PlayerID
	if pid then
		local me=Players.GetLocal()
		if not me or not tonumber(pid) or tonumber(pid)<0 or tonumber(pid)~=Player.GetPlayerID(me) then return end
	end
	local hero=Heroes.GetLocal()
	if data.entindex_hero and (not hero or tonumber(data.entindex_hero)~=Entity.GetIndex(hero)) then return end
	if tonumber(data.dest_item or data.entindex_item or data.item_entindex or data.item_idx or data.item)==(p.item_idx or p.item)
		and tonumber(data.dest_socket or data.socket_index or data.socket_idx or data.socket)==(p.sock_idx or p.socket)
		and tonumber(data.new_affix or data.entindex_affix or data.affix_entindex or data.affix)==id then
		p.receipt=id
	end
end

-- A filled icon can prove progress, but cannot distinguish two copies.
function B.socket_progress(p,actual,cur)
	if not p.empty or not p.name then return false end
	if actual then return cur and cur[actual] and matches_skill(p.name,cur[actual]) end
	local hero=Heroes.GetLocal()
	if not hero then return false end
	local grid=scope.read_grid(true)
	for _,cell in ipairs(grid and grid.cells or {}) do
		local item=NPC.GetItemByIndex(hero,cell.slot)
		if item and Entity.GetIndex(item)==(p.item_idx or p.item) then
			for _,sock in ipairs(cell.sockets) do
				if sock.index==(p.sock_idx or p.socket) and sock.empty==false then
					return matches_skill(sock.ability,p.name) or matches_skill(sock.second,p.name)
				end
			end
		end
	end
	return false
end

-- Each occupied icon accounts for at most one copy. Keep this inference
-- local to the snapshot, never turn an icon into an entity confirmation.
function B.socket_coverage(view,cur,slotted)
	local covered,icons={},{}
	for _,cell in ipairs(view and view.cells or {}) do
		for _,sock in ipairs(cell.sockets or {}) do
			if sock.affix then covered[sock.affix]=true
			elseif sock.empty==false and sock.ability and sock.ability~="" then
				icons[#icons+1]=sock.ability
			end
		end
	end
	for _,icon in ipairs(icons) do
		local best,rank
		for id,name in pairs(cur) do
			if not covered[id] and not slotted[id] and matches_skill(icon,name) then
				local priority=(B.slotted_affixes and B.slotted_affixes[id]) and 2
					or ((B.bad_affixes and B.bad_affixes[id]) and 1 or 0)
				if not best or priority>rank or (priority==rank and id<best) then best,rank=id,priority end
			end
		end
		if best then covered[best]=true end
	end
	return covered
end

-- A timeout is not proof that the socket was empty. Quarantine that
-- physical destination across queues, including after an inventory reorder.
function B.hold_socket(p,t,delay)
	local item,index=p.item_idx or p.item,p.sock_idx or p.socket
	B.socket_holds=B.socket_holds or {}
	local row=B.socket_holds[item] or {}
	B.socket_holds[item]=row
	row[index]=t+(delay or 6)
end

function B.socket_blocks(hero,t,base)
	local blocked={}
	for key,v in pairs(base or {}) do blocked[key]=v end
	if not B.socket_holds then return blocked end
	for item,row in pairs(B.socket_holds) do
		for i,until_t in pairs(row) do if until_t<=t then row[i]=nil end end
		if not next(row) then B.socket_holds[item]=nil end
	end
	for slot=0,5 do
		local it=NPC.GetItemByIndex(hero,slot)
		local row=it and B.socket_holds[Entity.GetIndex(it)]
		for i in pairs(row or {}) do blocked[slot..":"..i]=true end
	end
	return blocked
end

local function socket_step()
	local job = buyer.socket
	if not job then return end
	local t = os.clock()
	if job.pending then
        if B.scroll_reused(job.pending) then
            B.trace_socket('shop-index-changed',job.pending.id,'discard')
            buyer.socket=nil;return
        end
		local p=job.pending
		if t<(job.next or 0) then return end
		local lib=B.AUG or use("assets.dc_augments")
		local _,slotted,_,ids=lib.read_affix_manager(B.game_mode())
        slotted,ids=slotted or {},ids or {}
        local actual=ids[p.item] and ids[p.item][p.socket]
		if actual==p.id or (not actual and (p.receipt==p.id or B.scroll_host(p))) then
			if not actual then B.hold_socket(p,t) end
			B.slotted_affixes=B.slotted_affixes or {}
			B.slotted_affixes[p.id]=true
			B.trace_socket("shop-confirm",p.id,p.item..":"..p.socket)
			B._emp_sock_sig,B._npc_board_c,B._run_vec_c=nil,nil,nil
			Log.Write("[Build] Подтверждена вставка примочки #"..p.id)
        elseif not slotted[p.id] and not actual and B.socket_progress(p) then
            if t-p.sent<1.8 then job.next=t+0.15;return end
			B.hold_socket(p,t)
			B.bad_affixes=B.bad_affixes or {}
			B.bad_affixes[p.id]=t
			B.trace_socket("shop-grid-filled",p.id,p.item..":"..p.socket)
		elseif not slotted[p.id] then
            if t-p.sent<1.8 then
				job.next=t+0.15
				return
			end
			B.deferred_loose=B.deferred_loose or {}
			B.hold_socket(p,t)
			B.deferred_loose[p.id]=true
			B.need_hud_loose_click=true
        B.end_socket_fail(p.id)
			B.trace_socket("shop-timeout",p.id,p.item..":"..p.socket)
			Log.Write("[Build] Вставка #"..p.id.." не подтверждена, повторная проверка после лавки")
		end
		B.schedule_close_grid(t,0.15)
		buyer.socket=nil
		return
	end
	if t > job.until_t then
		local why = job.why or "it never showed up"
        B.end_socket_fail(job.id)
		B.trace_socket("shop-timeout",nil,why)
		Log.Write("[Build] Примочка не вставлена: " .. why)
		B.loose_next,B.sockets_full_sig=0,nil
		if grid_open() then B.schedule_close_grid(t, 0.15) end
		buyer.socket = nil
		return
	end
	if t < (job.next or 0) then return end
	job.next = t + 0.3
	local cur_aff,_,loose = affix_set()
	local new=B.scroll_receipt(job.before,cur_aff,job.aug,loose)
    if not new or (job.id and new~=job.id) then return end
    job.id=new
    if B.end_socket_skip(new) then buyer.socket=nil;return end
	if job.final and buyer.final and shop_open() then
		buyer.final.bought, buyer.final.start = new, t
		B.loose_queue = B.loose_queue or {}
		B.loose_queue[#B.loose_queue+1] = new
		buyer.socket = nil
		return
	end
	local hero = Heroes.GetLocal()
	if not hero then return end
	local v = B.stats_view()
	local prof = hero_profile(v)
	local aug_lib = B.AUG or use("assets.dc_augments")
	B.AUG = aug_lib
	local by_item, slotted, sock_counts,ids = aug_lib.read_affix_manager(B.game_mode())
	if slotted[new] or (B.slotted_affixes and B.slotted_affixes[new]) then buyer.socket=nil;return end
	local grid=read_grid(true)
	local view=aug_lib.charge_grid(hero,sock_counts,by_item,ids,grid)
	if #view.cells==0 then job.why="no socket grid";return end
	local aug_hint = job.aug or (grid and grid.placing)
	local state = inventory_state(prof, v,false)
	local adv = aug_lib.best_socket(view, aug_hint, cur_aff[new], hero, {
		affix_by_item = by_item, ids=ids, live=grid_open(), same=B.same_scroll, blocked=B.block_auto_affix,
		sock_counts = sock_counts,
		keep_score = B.keep_score,
		eval_worth = augment_worth,
		item_data = ITEM_DATA,
		prof = prof,
		v = v,
		state = state,
		bad_slots = B.socket_blocks(hero,t,B.bad_sock_slots),
	})
	local best = adv and (adv.kind == "place" or adv.kind == "swap") and adv.target or nil
	if best and adv.kind=='swap' then
        local prev=ids[Entity.GetIndex(best.item)]
        if not (prev and prev[best.sock.index]==best.incumbent and B.scroll_handles[new]
            and NPC.GetItemByIndex(hero,best.cell.slot)==best.item and not job.replaced_once) then return end
        job.replaced_once=true
        B.trace_socket('shop-swap',new,tostring(best.incumbent)..' gain='..math.floor(best.gain))
    end
    local seen = {}
	for _, cell in ipairs(view.cells) do
		local item = hero and NPC.GetItemByIndex(hero, cell.slot)
		local free = 0
		for _, sock in ipairs(cell.sockets) do
			if sock.empty then free = free + 1 end
		end
		if item then seen[#seen + 1] = string.format("%d:%d/%d", math.floor(cell.slot or 0), math.floor(free), #cell.sockets) end
	end
	if not best then
		if adv and adv.kind == "keep" and aug_lib.host_bound(adv.aug_kind) then
			B.deferred_loose = B.deferred_loose or {}
			B.deferred_loose[new] = true
			Log.Write(string.format("[Build] Отложил примочку #%d (%s) до подходящего гнезда!", math.floor(new), tostring(adv.aug_kind)))
			B.schedule_close_grid(t, 0.20)
			buyer.socket = nil
			return
		end
		job.why = "no empty socket (" .. table.concat(seen, " ") .. ")"
		return
	end
	B.sockets_full_sig = nil
	job.pending={id=new,scroll=B.scroll_handles[new],host=best.item,item=Entity.GetIndex(best.item),socket=best.sock.index,sent=t,name=cur_aff[new],empty=best.sock.empty}
	net.send("dark_carnival_move_affix", {{"affix", new}, {"dest_item", Entity.GetIndex(best.item)},
		{"dest_slot", -1}, {"dest_socket", best.sock.index}})
	Log.Write(string.format("[Build] Вставляю примочку %d (%s) в %s (сокет %d | %s)",
		math.floor(new), tostring(adv and adv.aug_kind or "?"), Ability.GetName(best.item), math.floor(best.sock.index), table.concat(seen, " ")))
	if B.seen_affixes then B.seen_affixes[new] = true end
	B.trace_socket("shop-send",new,Ability.GetName(best.item)..":"..best.sock.index)
	job.next=t+0.15
end

-- Auto-socket loose augments obtained outside the shop:
--   * starting augments from the Strange Exchange upgrade tree (starting_augment_1/2/3 -> goes into starting item_boots!)
--   * augments dropped from NPC dialogs, chests, floor pickups
function B.grid_affix_id(ability,cur,slotted,include_failed)
	local id
	for idx,name in pairs(cur) do
		if matches_skill(ability,name) and not slotted[idx] and not B.slotted_affixes[idx]
			and (include_failed or not B.bad_affixes[idx]) then
			if id then return nil,true end
			id=idx
		end
	end
	return id
end

-- Swapping two equipped items or changing the backpack creates no new sockets.
function B.socket_signature()
	local hero=Heroes.GetLocal()
	if not hero then return "" end
	local items={}
	for slot=0,5 do
		local item=NPC.GetItemByIndex(hero,slot)
		if item then items[#items+1]=Entity.GetIndex(item)..":"..(Ability.GetName(item) or "") end
	end
	table.sort(items)
	return table.concat(items,"|")
end

local function request_loose_hud(t,sig)
	if B.hud_loose_sig~=sig then
		B.hud_loose_sig,B.hud_loose_tries=sig,0
	end
	local sh=use("assets.dc_shared")
	if not (sh and sh.in_airlock) or shop_open() or grid_open() or B.pending_loose_move
		or (B.hud_loose_tries or 0)>=1 or t<(B.hud_loose_next or 0) or B.close_grid_plan then return false end
	local hud=Panorama and Panorama.GetPanelByName and Panorama.GetPanelByName("DotaHud",false)
	if not (hud and hud:IsValid()) then return false end
	B.hud_loose_tries=B.hud_loose_tries+1
	B.hud_loose_next=t+4
	B.need_hud_loose_click=nil
	local sent,result=pcall(Engine.RunScript,B.OPEN_LOOSE_AUG_JS,hud)
	B.trace_socket("hud-open",nil,B.hud_loose_tries)
	if not sent or result==false then return false end
	if B._find_next then B._find_next.InventoryAugmentGrid=nil end
	B.hud_request_until,B.loose_open_next,B.loose_next=t+3,t+1.5,t+0.20
	return true
end

-- Panorama exposes the skill icon, which may represent several different
-- affixes. A newly filled socket proves progress, not the identity of a copy.
-- Grid clicks and direct moves share one outstanding request. A global
-- socket change can come from an ally and is never a receipt on its own.
function B.check_loose_move(t,cur,slotted,ids)
	local pm=B.pending_loose_move
	if not pm then return false end
	local id=pm.affix
    slotted,ids=slotted or {},ids or {}
    local actual=ids[pm.item_idx] and ids[pm.item_idx][pm.sock_idx]
	if id and pm.scroll and B.scroll_handles and B.scroll_handles[id] and B.scroll_handles[id]~=pm.scroll then
		B.trace_socket("recycled-id",id,pm.item_idx)
		B.pending_loose_move=nil
		return true
	end
	local landed=id and (actual==id or (not actual and (pm.receipt==id or B.scroll_host(pm))))
	local exact=id and (landed or slotted[id])
	local elapsed=t-pm.sent_at
	if not exact and elapsed<0.45 then return true end
	local changed=not exact and (not id or not actual) and B.socket_progress(pm,actual,cur)
    if changed and id and not actual and elapsed<2.0 then return true end
	if exact or changed then
		local confirmed=exact and id or actual
		if not actual then B.hold_socket(pm,t) end
		if confirmed then
			B.slotted_affixes[confirmed]=true
			if B.deferred_loose then B.deferred_loose[confirmed]=nil end
			if B.bad_affix_fails then B.bad_affix_fails[confirmed]=nil end
			if B.perm_bad_affixes then B.perm_bad_affixes[confirmed]=nil end
			B.bad_affixes[confirmed]=nil
		elseif id then
			-- The target changed as expected, but that icon cannot prove an
			-- entity ID. Suppress further blind sends for this inventory.
			B.bad_affixes[id]=t
		end
		B.trace_socket(exact and "confirmed" or "grid-filled",confirmed,pm.item_idx..":"..pm.sock_idx)
		B.pending_loose_move,B.need_hud_loose_click=nil,nil
		B.hud_loose_tries,B.hud_loose_next,B.hud_request_until=0,t+0.5,nil
		B._emp_sock_sig,B._npc_board_c,B._run_vec_c=nil,nil,nil
		B.socket_changed_at,B.sockets_full_sig=t,nil
		if confirmed then
			Log.Write("[Build] "..((actual==confirmed or landed) and "Подтверждена авто-вставка #" or "Уже в другом гнезде #")..confirmed)
		else
			Log.Write("[Build] Гнездо заполнено через HUD, ожидаю ID для "..pm.name)
		end
		return true
	end
    if elapsed<2.0 then return true end
	B.hold_socket(pm,t)
	B.pending_loose_move=nil
	B.need_hud_loose_click=true
	if not id then
		B.trace_socket("hud-no-receipt",nil,pm.name)
		return true
	end
	if not cur[id] then return true end
	B.bad_affix_fails=B.bad_affix_fails or {}
	local fails=(B.bad_affix_fails[id] or 0)+1
	B.bad_affix_fails[id]=fails
	B.trace_socket("no-receipt",id,pm.item_idx..":"..pm.sock_idx.." observed="..tostring(actual).." tries="..fails)
	if not pm.guessed_sock and not actual then
		local key=pm.slot..":"..pm.sock_idx
		B.retry_socket=B.retry_socket or {}
		B.retry_socket[id]=key
		B.sock_slot_fails[key]=(B.sock_slot_fails[key] or 0)+1
		if B.sock_slot_fails[key]>=2 then B.bad_sock_slots[key]=true end
	end
	B.deferred_loose=B.deferred_loose or {}
	B.deferred_loose[id]=true
	B.sockets_full_sig=nil
	if fails>=2 then
		B.perm_bad_affixes=B.perm_bad_affixes or {}
		B.perm_bad_affixes[id],B.bad_affixes[id]=t,t
	else
		B.loose_next=t+1.5
	end
	Log.Write("[Build] Нет подтверждения #"..id..(fails>=2 and ", отложено до смены предметов" or ", перепроверю гнездо"))
	return true
end

function B.try_auto_socket_loose(sync_only)
	if buyer.tool_job or (not sync_only and buyer.socket) then return end
	local t = os.clock()
	if t < (B.loose_next or 0) then return end
	local sh=use("assets.dc_shared")
	if not sync_only and sh and not sh.in_airlock and not B.pending_loose_move then
		local gap=sh.last_attack_t and GameRules.GetGameTime()-sh.last_attack_t
		local finale=sh.run_stage=="combat_15_cogliacci" or sh.run_stage=="combat_16_cogliacci_transformed"
		if finale or sh.dc_dodger_pending or (gap and gap>=0 and gap<3) then
			B.loose_next=t+0.45
			return
		end
	end
	local gopen = grid_open()
	local active_ui = gopen or shop_open() or B.pending_loose_move ~= nil
	local has_q = (B.loose_queue and #B.loose_queue > 0) and not (B.sockets_full_sig and B.sockets_full_sig == B.last_inv_sig)
	-- Only scan Abilities.GetAll() rapidly while the socket grid is open or a move is in-flight;
	-- when sync_only (shop open, grid closed), 0.90s is plenty and avoids hammering Abilities.GetAll() during shopping!
	B.loose_next = t + ((gopen or B.pending_loose_move ~= nil) and 0.30 or (sync_only and 0.90 or (has_q and 1.1 or 2.5)))
	if not sync_only and not active_ui and B.seen_affixes ~= nil then
		local sh_al = use("assets.dc_shared")
		local in_al = sh_al and sh_al.in_airlock
		if in_al == nil then
			local gh = find("DarkCarnivalGameHUD")
			if gh then
				local ok_al, v_al = pcall(B._pclass, gh, "Airlock")
				in_al = ok_al and v_al == true
			end
		end
		if not in_al then
			local sig_now = B.socket_signature()
			if sig_now ~= "" and sig_now == B.last_inv_sig and not has_q then
				if t<(B.loose_idle_scan or 0) and not B.need_hud_loose_click then return end
				B.loose_idle_scan=t+6
			end
		end
	end
	local cur,owners = affix_set()
	local own,uncertain=B.track_rewards(cur,owners,t)
	-- Filter before discovery, reconciliation and HUD fallback. Abilities.GetAll
	-- can list a rejected card again after the grid closes or Lua reloads.
	local blocked = false
	for idx, nm in pairs(cur) do
		if B.block_auto_affix(nm) then
			cur[idx], blocked = nil, true
			if B.deferred_loose then B.deferred_loose[idx] = nil end
		end
	end
	local tick_new = {}
	if not B.seen_affixes then
		-- Do NOT silently swallow starting augments that already exist on match start!
		-- Keep seen_affixes populated AND queue any unslotted starting affixes belonging to our hero.
		B.seen_affixes = {}
		B.loose_queue = {}
		B.shop_new_affixes = {}
		local hk0 = hero_key():lower()
		local hp0 = hk0 ~= "" and ("item_dark_carnival_affix_" .. hk0 .. "_") or nil
		for idx, nm in pairs(cur) do
			B.seen_affixes[idx] = true
			local is_hero_aff = (not hp0) or (nm:sub(1, #hp0) == hp0)
			local is_gen_aff = nm:find("^item_dark_carnival_affix_item_") ~= nil
				or nm:find("^item_dark_carnival_affix_support_") ~= nil
				or nm:find("^item_dark_carnival_affix_event_npc_") ~= nil
				or nm:find("^item_dark_carnival_affix_relic_") ~= nil
			if is_hero_aff or is_gen_aff then
				B.loose_queue[#B.loose_queue + 1] = idx
			end
		end
	else
		B.loose_queue = B.loose_queue or {}
		B.shop_new_affixes = B.shop_new_affixes or {}
		for idx in pairs(cur) do
			if not B.seen_affixes[idx] then
				B.seen_affixes[idx] = true
				tick_new[#tick_new + 1] = idx
				if sync_only then
					B.shop_new_affixes[#B.shop_new_affixes + 1] = idx
				else
					B.loose_queue[#B.loose_queue + 1] = idx
				end
			end
		end
	end
	if sync_only and not B.pending_loose_move then return end

	-- Prune affixes that no longer exist
	local aug_lib = B.AUG or use("assets.dc_augments")
	B.AUG = aug_lib
	local affix_by_item,mgr_slotted,mgr_sock_counts,mgr_ids=aug_lib.read_affix_manager(B.game_mode())
	B.slotted_affixes=B.slotted_affixes or {}
	B.bad_affixes=B.bad_affixes or {}
	B.bad_sock_slots=B.bad_sock_slots or {}
	B.sock_slot_fails=B.sock_slot_fails or {}
	if B.check_loose_move(t,cur,mgr_slotted,mgr_ids) or sync_only then return end
	if not gopen and t<(B.loose_open_next or 0) and B.hud_request_until then
		B.loose_next=t+0.20
		return
	end
	local layout=B.inv_signature(true)
	if B.socket_layout and layout~=B.socket_layout then
		-- Slot numbers are positional. Only the per-affix budget survives a reorder.
		B.bad_sock_slots,B.sock_slot_fails,B.retry_socket={},{},{}
	end
	B.socket_layout=layout
	local me=Heroes.GetLocal()
	if me and (B.sockets_full_sig or next(B.perm_bad_affixes or {})) then
		B.recheck_sockets(t,cur,mgr_slotted,mgr_sock_counts,mgr_ids,me,affix_by_item)
	end
	local kept={}
	for _,idx in ipairs(B.loose_queue) do
		if cur[idx] and not mgr_slotted[idx] and not B.slotted_affixes[idx] and not B.bad_affixes[idx] then
			kept[#kept+1]=idx
		end
	end
	B.loose_queue=kept
	local open=gopen
	local view=open and read_grid() or nil
	if open then
		if not view then return end
		if view.placing then
			view.advice = socket_advice(view, hero_profile(B.stats_view()),t<=(B.hud_request_until or -1))
		end
		B.loose_grid_since = B.loose_grid_since or t
		local age = t - B.loose_grid_since
		-- If the socket menu is open with NO augment being placed (leftover after insertion), close it!
		if not view.placing then
			if age >= 0.80 then
				B.loose_grid_since = nil
				B.schedule_close_grid(t, 0.05)
			end
			return
		end
		-- Never auto-socket cursed Eldritch augments into our equipped items; close the menu instead
		if view.placing.eldritch or (view.placing.rarity and view.placing.rarity < 0)
			or B.block_auto_card(view.placing)
			or (blocked and not view.placing.ability and not view.placing.title) then
			if age >= 1.2 then
				Log.Write("[Build] Пропускаем опасную или неопознанную примочку, закрываем окно сокетов")
				B.loose_grid_since = nil
				B.loose_next = t + 2.5
				B.schedule_close_grid(t, 0.05)
			end
			return
		end
		if age < 0.45 then return end
		local adv = view.advice
		if not (adv and (adv.kind == "place" or adv.kind == "swap") and adv.target and adv.target.cell and adv.target.sock) then
			-- A charge with no matching active item must not block other augments.
			if age >= 2.2 then
				B.sockets_full_sig = nil
				B.trace_socket("grid-no-target",nil,adv and adv.kind)
				B.loose_grid_since = nil
				B.loose_next = t + 2.0
				B.schedule_close_grid(t, 0.05)
			end
			return
		end
		local hero = Heroes.GetLocal()
		local item = hero and NPC.GetItemByIndex(hero, adv.target.cell.slot)
		if not item then return end
		local sock = adv.target.sock
		local dest=Entity.GetIndex(item)
		local capacity=mgr_sock_counts[dest]
		local ability=view.placing.ability
		local requested=t<=(B.hud_request_until or -1)
		local id,ambiguous=B.grid_affix_id(ability,cur,mgr_slotted,requested)
		local local_card=requested and (ambiguous or (id and uncertain[id]))
			and (skill_key(ability):find("^event_npc_") or skill_key(ability)=="support_all" or skill_key(ability)=="item_extra_charge")
		if local_card then id=nil end
		-- The local prompt already owns its selected affix. With duplicate
		-- skill icons only click its own socket button, never guess an ID.
		local hk=hero_key():lower()
		local own_duplicate=requested and ambiguous and hk~="" and skill_key(ability):sub(1,#hk+1)==hk.."_"
		local occupied=not sock.empty or (capacity and sock.index>=capacity)
			or (mgr_ids[dest] and mgr_ids[dest][sock.index])
		local replace=adv.kind=='swap'
        if replace then
            local incumbent=mgr_ids[dest] and mgr_ids[dest][sock.index]
            local sh=use('assets.dc_shared')
            if not (sh and sh.in_airlock and requested and id and not ambiguous and not uncertain[id]
                and not B.bad_affixes[id] and B.scroll_handles[id] and matches_skill(ability,cur[id])
                and incumbent and incumbent==adv.target.incumbent and item==adv.target.item
                and capacity and sock.index<capacity and not sock.empty and sock.panel
                and not B.socket_blocks(hero,t,B.bad_sock_slots)[adv.target.cell.slot..':'..sock.index]) then
                B.schedule_close_grid(t,0.05);return
            end
            if B.last_replacement==B.scroll_handles[id] then B.schedule_close_grid(t,0.05);return end
            B.last_replacement=B.scroll_handles[id]
            B.trace_socket('grid-swap',id,tostring(incumbent)..' gain='..math.floor(adv.target.gain))
        end
        if not (id or own_duplicate or local_card) or (occupied and not replace) then
			if age>=1.2 then
				B.loose_grid_since=nil
				B.schedule_close_grid(t,0.05)
			end
			return
		end
		local move={affix=id,scroll=B.scroll_handles[id],host=item,name=cur[id] or ability,empty=not replace,item_idx=dest,slot=adv.target.cell.slot,
			sock_idx=sock.index,queued=true,sent_at=t}
		local clicked=false
		if sock.panel then
			local ok,valid=pcall(sock.panel.IsValid,sock.panel)
			if ok and valid then
				B.pending_loose_move=move
				local sent,result=pcall(Engine.RunScript,replace and B.CLICK_FILLED_JS or B.CLICK_SOCKET_JS,sock.panel)
				clicked=sent and result~=false
			end
		end
		if not clicked then
			if replace or not id or uncertain[id] or B.bad_affixes[id] then
				B.pending_loose_move=nil
				B.schedule_close_grid(t,0.05)
				return
			end
			B.pending_loose_move=move
			net.send("dark_carnival_move_affix",{{"affix",id},{"dest_item",dest},{"dest_socket",sock.index},{"dest_slot",-1}})
		end
		B.trace_socket(clicked and "grid-click" or "grid-send",id,Ability.GetName(item)..":"..sock.index)
		B.loose_grid_since,B.sockets_full_sig,B.loose_next,B.hud_request_until=nil,nil,t+0.25,nil
		Log.Write(string.format("[Build] Вставка %s -> %s (%d), жду подтверждения",id and "#"..id or ability,Ability.GetName(item),sock.index))
		B.schedule_close_grid(t,0.45)
		return
	end

	-- Grid is currently CLOSED: send direct Valve net-event "dark_carnival_move_affix"
	-- {affix=<idx>, dest_item=<item_idx>, dest_slot=-1, dest_socket=<sock_idx>} (verified via dc_action_dumper).
	-- Owner can be absent. Only a matching local item handle is evidence.
	-- We identify our own hero's augments via prefix "item_dark_carnival_affix_<hero_key>_" (coop enforces unique heroes),
	-- exclude teammates' hero prefixes, track confirmed slotted affixes + filled socket counts, and verify each move
	-- from the observed destination. Global notifications alone are not acknowledgements.
	B.loose_grid_since = nil

	local hero = Heroes.GetLocal()
	if not (hero and Entity.IsAlive(hero)) then return end
	local hk = hero_key():lower()
	local hero_pref = hk ~= "" and ("item_dark_carnival_affix_" .. hk .. "_") or nil

	-- Collect exact slotted entity indices, per-item affix map & real server socket counts from m_hAffixManager
	-- BEFORE scanning InventoryAugmentGrid so stale closed-grid child indices (e.g. phantom socket 4/5) are filtered out!
	local gview = read_grid(true)
	local blocks=B.socket_blocks(hero,t,B.bad_sock_slots)
	local merged=aug_lib.charge_grid(hero,mgr_sock_counts,affix_by_item,mgr_ids,gview)
	if #merged.cells>0 or gview then gview=merged end
	local best_sock, best_keep, filled_total, filled_hero_total = nil, -1e9, 0, 0
	local covered=B.socket_coverage(gview,cur,mgr_slotted)
	if gview and gview.cells then
		local v_s = B.stats_view()
		local prof_s = hero_profile(v_s)
		for _, cell in ipairs(gview.cells) do
			local it_c = NPC.GetItemByIndex(hero, cell.slot)
			local it_nm = it_c and Ability.GetName(it_c) or ""
			local it_idx = it_c and Entity.GetIndex(it_c) or nil
			local real_n_sk = it_idx and mgr_sock_counts[it_idx] or nil
			local cell_affs = it_idx and affix_by_item[it_idx] or nil
			for _, sk in ipairs(cell.sockets or {}) do
				local sidx = sk.index or 0
				if real_n_sk == nil or sidx < real_n_sk then
					local mgr_occ = cell_affs ~= nil and cell_affs[sidx] ~= nil
					if sk.empty and not mgr_occ then
						local sk_key = tostring(cell.slot) .. ":" .. tostring(sidx)
						if it_c and cell.slot <= 5 and not blocks[sk_key] then
							local ks = B.keep_score(it_nm, prof_s, v_s, nil)
							if it_nm~="item_moon_shard" and ks > best_keep then
								best_keep = ks
								best_sock = {item = it_c, slot = cell.slot, sock = sk}
							end
						end
					else
						filled_total = filled_total + 1
						local ab_txt = (sk.ability and sk.ability ~= "") and sk.ability or (cell_affs and cell_affs[sidx] or nil)
						if ab_txt and ab_txt ~= "" then
							local la = skill_key(ab_txt)
							if hk ~= "" and la:find("^" .. hk .. "_") then
								filled_hero_total = filled_hero_total + 1
							end
						end
					end
				end
			end
		end
	end

	-- The global event can accompany an unrelated craft. Only the exact
	-- destination confirms the command, even when Panorama has not opened.
	for idx in pairs(B.slotted_affixes) do if not cur[idx] then B.slotted_affixes[idx] = nil end end
	for idx in pairs(B.bad_affixes) do if not cur[idx] then B.bad_affixes[idx] = nil end end
	if B.perm_bad_affixes then
		for idx in pairs(B.perm_bad_affixes) do
			if not cur[idx] then
				B.perm_bad_affixes[idx] = nil
				if B.bad_affix_fails then B.bad_affix_fails[idx] = nil end
			end
		end
	end

	-- When filled_total grows right after new affixes appeared (e.g. bought an item carrying an augment in the shop),
	-- mark ONLY those newly spawned affixes (never older starting augments already waiting in B.loose_queue!)
	local fresh_batch = {}
	for _, sidx in ipairs(B.shop_new_affixes or {}) do
		if cur[sidx] then fresh_batch[#fresh_batch + 1] = sidx end
	end
	for _, nidx in ipairs(tick_new) do
		if cur[nidx] then fresh_batch[#fresh_batch + 1] = nidx end
	end
	B.shop_new_affixes = {}
	local queued={}
	for _,idx in ipairs(B.loose_queue) do queued[idx]=true end
	for _,idx in ipairs(fresh_batch) do
		if not mgr_slotted[idx] and not queued[idx] and not B.slotted_affixes[idx] and not B.bad_affixes[idx] then
			B.loose_queue[#B.loose_queue+1]=idx
			queued[idx]=true
		end
	end
	if gview and B.last_filled_total ~= nil and filled_total > B.last_filled_total then
		local gained = filled_total - B.last_filled_total
		if #fresh_batch > 0 and #fresh_batch <= gained then
			local fset = {}
			for _, fidx in ipairs(fresh_batch) do
				if mgr_slotted[fidx] then
					B.slotted_affixes[fidx] = true
					fset[fidx] = true
				end
			end
			local nq = {}
			for _, qidx in ipairs(B.loose_queue or {}) do
				if not fset[qidx] then nq[#nq + 1] = qidx end
			end
			B.loose_queue = nq
		end
	end
	if gview then B.last_filled_total = filled_total end

	if shop_open() or scope.dialog ~= nil then return end
	local cur_sig = B.socket_signature()
	if cur_sig == "" then return end
	B.deferred_loose = B.deferred_loose or {}
	for didx in pairs(B.deferred_loose) do
		if not cur[didx] or B.slotted_affixes[didx] then B.deferred_loose[didx] = nil end
	end
	-- Whenever inventory changes (new item/upgrade bought -> new empty socket!), reset sockets_full & bad_affixes
	-- and re-queue any loose/NPC augments that were deferred earlier while sockets were full!
	if B.last_inv_sig == nil then
		B.inv_sig_changed_at = t
	elseif B.last_inv_sig ~= cur_sig then
		B.sockets_full_sig = nil
		B.bad_affixes = {}
		B.perm_bad_affixes = {}
		B.bad_affix_fails = {}
		B.retry_socket={}
		B.bad_sock_slots = {}
		B.sock_slot_fails = {}
		B.hud_loose_next = 0
		B.hud_loose_tries = 0
		B.hud_loose_sig = nil
		B.inv_sig_changed_at = t
		local qset = {}
		for _, qidx in ipairs(B.loose_queue or {}) do qset[qidx] = true end
		for didx in pairs(B.deferred_loose) do
			if cur[didx] and not B.slotted_affixes[didx] and not (B.perm_bad_affixes and B.perm_bad_affixes[didx]) and not qset[didx] then
				B.loose_queue[#B.loose_queue + 1] = didx
				qset[didx] = true
			end
		end
	end
	B.last_inv_sig = cur_sig
	if best_sock then B.sockets_full_sig=nil end
	-- Give the native local prompt a turn before another blind global ID.
	if (B.need_hud_loose_click or (not gview and #B.loose_queue>0)) and t>=(B.loose_open_next or 0)
		and request_loose_hud(t,cur_sig) then return end
	if gview and not best_sock and #B.loose_queue>0 and t>=(B.loose_open_next or 0)
        and B.socket_capacity(hero,mgr_sock_counts,mgr_ids,affix_by_item)=='full' then
        local candidate=B.loose_queue[1]
        if candidate and cur[candidate] and not uncertain[candidate] and not mgr_slotted[candidate]
            and B.scroll_handles[candidate] and B.scroll_handles[candidate]~=B.last_replacement
            and request_loose_hud(t,cur_sig..':full:'..candidate) then return end
    end
if B.sockets_full_sig and B.sockets_full_sig == cur_sig then return end
	if gview and not best_sock then
		local status=B.socket_capacity(hero,mgr_sock_counts,mgr_ids,affix_by_item)
		if status~="full" then
			if #B.loose_queue>0 then
				B.trace_socket(status=="unknown" and "incomplete-grid" or "waiting-for-compatible-slot",B.loose_queue[1],#gview.cells)
				B.loose_next=t+0.75
			end
			return
		end
		if #B.loose_queue>0 then B.trace_socket("no-free-slot",B.loose_queue[1],#gview.cells) end
		-- All sockets are currently full: remember queued augments in B.deferred_loose so we auto-socket them
		-- immediately as soon as a new item with an empty socket enters the inventory!
		for _, qidx in ipairs(B.loose_queue or {}) do
			if cur[qidx] and not B.slotted_affixes[qidx] then B.deferred_loose[qidx] = true end
		end
		B.sockets_full_sig = cur_sig
		return
	end
	if t < (B.loose_open_next or 0) then return end

	-- Fallback item target when InventoryAugmentGrid hasn't initialized yet (very start of match)
	local guessed_sock = false
	if not best_sock then
		-- With no capacity data allow one probe per item. Never invent socket
		-- indices from a failed move, or keep probing the same item on reorder.
		B.socket_probed=B.socket_probed or {}
		local v_s = B.stats_view()
		local prof_s = hero_profile(v_s)
		for sl = 0, 5 do
			local it_c = NPC.GetItemByIndex(hero, sl)
			local ix=it_c and Entity.GetIndex(it_c)
			if ix and not B.socket_probed[ix] and not blocks[sl..":0"] and mgr_sock_counts[ix]==nil and not (mgr_ids[ix] and mgr_ids[ix][0])
				and Ability.GetName(it_c)~="item_moon_shard" then
				local ks = B.keep_score(Ability.GetName(it_c), prof_s, v_s, nil)
				if ks > best_keep then
					best_keep = ks
					best_sock = {item = it_c, slot = sl, sock = {index = 0}}
				end
			end
		end
		if not best_sock then
			if #B.loose_queue>0 then B.trace_socket("wait-grid",B.loose_queue[1],"no verified destination") end
			B.loose_next=t+0.75
			return
		end
		guessed_sock = true
	end

	-- Collect teammate hero prefixes so we NEVER try to move a teammate's augment in 4-player co-op
	local ally_prefs = {}
	local ok_hl, all_heroes = pcall(Heroes.GetAll)
	if ok_hl and type(all_heroes) == "table" then
		for _, h in ipairs(all_heroes) do
			if h and h ~= hero then
				local un = (NPC.GetUnitName(h) or ""):gsub("^npc_dota_hero_", ""):lower()
				if un ~= "" and un ~= hk then
					ally_prefs[#ally_prefs + 1] = "item_dark_carnival_affix_" .. un .. "_"
				end
			end
		end
	end

	local in_queue = {}
	for _, qidx in ipairs(B.loose_queue or {}) do in_queue[qidx] = true end

	-- Precompute HERO_PLAN affix prefixes once per hero instead of rebuilding strings in the inner loop
	if type(HERO_PLAN) == "table" and B._plan_pref_hk ~= hk then
		B._plan_pref_hk = hk
		local pp = {}
		for ohk in pairs(HERO_PLAN) do
			if ohk ~= hk and type(ohk) == "string" then
				pp[#pp + 1] = "item_dark_carnival_affix_" .. ohk:lower() .. "_"
			end
		end
		B._plan_prefs = pp
	end

	-- Reuse already-scanned cur affix map (no second Abilities.GetAll()!)
	local mgr_has_data = next(mgr_slotted) ~= nil and next(mgr_sock_counts) ~= nil
	local filled_generic = math.max(0, filled_total - filled_hero_total)
	local recent_inv_chg = B.inv_sig_changed_at ~= nil and (t - B.inv_sig_changed_at) < 45.0
	local has_deferred = next(B.deferred_loose or {}) ~= nil
	-- Also check once whenever inventory changed and we have a verified empty socket (covers NPC augments
	-- received earlier when sockets were full, or augments sitting in the backpack badge after hot-reload!).
	local allow_unqueued_gen = mgr_has_data
		or (gview and filled_generic == 0)
		or (gview and best_sock ~= nil and (recent_inv_chg or has_deferred))
		or (not gview and (next(B.slotted_affixes) == nil or has_deferred))
	local hero_affs, generic_affs = {}, {}
	for idx, nm in pairs(cur) do
		if not nm:find("^item_dark_carnival_affix_relic_") or (in_queue[idx] and B.augment_relic(nm)) then
			local is_my_hero_aff = hero_pref and nm:sub(1, #hero_pref) == hero_pref
			if idx and not mgr_slotted[idx] and not covered[idx] and not B.slotted_affixes[idx]
				and not B.bad_affixes[idx] and not (B.perm_bad_affixes and B.perm_bad_affixes[idx]) then
				if is_my_hero_aff then
					hero_affs[#hero_affs + 1] = {idx = idx, name = nm, queued = in_queue[idx] == true}
				elseif uncertain[idx] and not B.slotted_affixes[idx] then
					has_deferred=true
				elseif (own[idx] or in_queue[idx] or (B.deferred_loose and B.deferred_loose[idx]) or allow_unqueued_gen)
					and (not B.slotted_affixes[idx]) and (not B.bad_affixes[idx]) then
					local is_ally = false
					for _, ap in ipairs(ally_prefs) do
						if nm:sub(1, #ap) == ap then is_ally = true break end
					end
					if not is_ally and B._plan_prefs then
						for _, op in ipairs(B._plan_prefs) do
							if nm:sub(1, #op) == op then is_ally = true break end
						end
					end
					if not is_ally then
						generic_affs[#generic_affs + 1] = {idx = idx, name = nm, reward=own[idx], queued = in_queue[idx] == true or (B.deferred_loose and B.deferred_loose[idx] == true)}
					end
				end
			end
		end
	end
	local misses=B.bad_affix_fails or {}
	if #generic_affs > 1 then
		table.sort(generic_affs, function(a, b)
			if a.reward~=b.reward then return a.reward==true end
			if (misses[a.idx] or 0)~=(misses[b.idx] or 0) then return (misses[a.idx] or 0)<(misses[b.idx] or 0) end
			if a.queued ~= b.queued then return a.queued end
			return a.idx < b.idx
		end)
	end

	table.sort(hero_affs, function(a,b)
		if (misses[a.idx] or 0)~=(misses[b.idx] or 0) then return (misses[a.idx] or 0)<(misses[b.idx] or 0) end
		if a.queued~=b.queued then return a.queued end
		return a.idx<b.idx
	end)
	local target_aff=hero_affs[1]
	if B.kunkka_sabre() then
		for _,af in ipairs(generic_affs) do
			if aug_lib.classify(nil,af.name)=="extra_charge" then target_aff=af;break end
		end
	end
	if not target_aff and #generic_affs > 0 then
		target_aff = generic_affs[1]
	end

	if target_aff then
		-- Smart augment-aware socket selection: match target_aff (+1 Charge / Active Bonus / Stat Bonus / Adjacent & Universal Amp)
		-- to the geometrically & mechanically optimal item + socket!
		local chosen = best_sock
		local chosen_kind = aug_lib.classify(nil, target_aff.name)
		local restricted=aug_lib.host_bound(chosen_kind)
		-- Never fall back to an arbitrary affix on the reserved Sabre socket.
		if B.kunkka_sabre() and Ability.GetName(chosen.item)=="item_echo_sabre" then restricted=true end
		if guessed_sock and restricted then
			gview=aug_lib.charge_grid(hero,mgr_sock_counts,affix_by_item,mgr_ids)
			if #gview.cells==0 then
				B.need_hud_loose_click=true
				B.loose_open_next=t+0.65
				return
			end
			guessed_sock=false
		end
		if gview and not guessed_sock then
			local v_s = B.stats_view()
			local prof_s = hero_profile(v_s)
			local avoid=B.retry_socket and B.retry_socket[target_aff.idx]
			local skip=blocks
			if avoid then skip=setmetatable({[avoid]=true},{__index=skip}) end
			local adv_l = aug_lib.best_socket(gview, nil, target_aff.name, hero, {
				affix_by_item = affix_by_item,
				sock_counts = mgr_sock_counts,
				keep_score = B.keep_score,
				eval_worth = augment_worth,
				item_data = ITEM_DATA,
				prof = prof_s,
				v = v_s,
				state = inventory_state(prof_s, v_s,false),
				bad_slots = skip,
			})
			if adv_l and adv_l.kind == "place" and adv_l.target then
				chosen = adv_l.target
			elseif not restricted or avoid or next(B.socket_holds or {}) then
				-- The solver rejected every free destination. Do not silently
				-- reuse the blocked first socket through the fallback.
				B.loose_next=t+0.75
				if avoid then B.retry_socket[target_aff.idx]=nil end
				return
			else
				-- Don't waste +1 Item Charge / Active Bonus on passive-only items! Defer until an active item enters inventory.
				B.deferred_loose = B.deferred_loose or {}
				B.deferred_loose[target_aff.idx] = true
				B.bad_affixes[target_aff.idx] = t
				B.trace_socket("needs-compatible-slot",target_aff.idx,chosen_kind)
				local nq = {}
				for _, qidx in ipairs(B.loose_queue or {}) do
					if qidx ~= target_aff.idx then nq[#nq + 1] = qidx end
				end
				B.loose_queue = nq
				B.loose_open_next = t + 2.0
				Log.Write(string.format("[Build] Отложил примочку #%d (%s) до появления подходящего гнезда", math.floor(target_aff.idx), chosen_kind))
				return
			end
		end
		local sock_idx = chosen.sock.index
		if guessed_sock then B.socket_probed[Entity.GetIndex(chosen.item)]=true end
		local source=guessed_sock and "unverified" or (mgr_sock_counts[Entity.GetIndex(chosen.item)] and "manager" or "hud")
		local short_nm = target_aff.name:gsub("^item_dark_carnival_affix_", "")
		B.trace_socket("send",target_aff.idx,short_nm.." "..Ability.GetName(chosen.item)..":"..sock_idx.." via="..source)
		B.pending_loose_move = {
			affix = target_aff.idx, name=target_aff.name, empty=not guessed_sock,
			scroll=B.scroll_handles[target_aff.idx],host=chosen.item,
			item_idx = Entity.GetIndex(chosen.item),
			slot = chosen.slot,
			sock_idx = sock_idx,
			is_hero = (hero_pref ~= nil and target_aff.name:sub(1, #hero_pref) == hero_pref),
			queued = target_aff.queued == true,
			sent_at = t,
			guessed_sock = guessed_sock,
		}
		B.loose_open_next = t + 0.55
		B.loose_next = t + 0.25
		B.sockets_full_sig = nil
		-- Remove from loose_queue immediately
		local nq = {}
		for _, qidx in ipairs(B.loose_queue or {}) do
			if qidx ~= target_aff.idx then nq[#nq + 1] = qidx end
		end
		B.loose_queue = nq
		net.send("dark_carnival_move_affix", {
			{"affix", target_aff.idx},
			{"dest_item", Entity.GetIndex(chosen.item)},
			{"dest_slot", -1},
			{"dest_socket", sock_idx},
		})
		Log.Write(string.format("[Build] Авто-вставка примочки #%d (%s | %s) -> %s (сокет %d%s)",
			math.floor(target_aff.idx), short_nm, chosen_kind,
			Ability.GetName(chosen.item):gsub("^item_", ""), math.floor(sock_idx),
			guessed_sock and ", без грида" or ""))
		if buyer.socket and (not buyer.socket.before or not buyer.socket.before[target_aff.idx]) then
			buyer.socket = nil
		end
		return
	end
	local likely=B.need_hud_loose_click or #B.loose_queue>0 or has_deferred
		or (mgr_has_data and (#hero_affs>0 or #generic_affs>0))
	if likely and best_sock and not guessed_sock and request_loose_hud(t,cur_sig) then return end
	B.loose_open_next=t+1.5
end

-- Panel gold and inventory are delivered on different frames. A direct
-- buy and the next component of an active card need the same receipt check.
function B.part_request(act,part,t)
	if not act or not part then return end
	act.receipt={sent=t,name=part.item,count=B.count_owned(part.item)}
	buyer.next=math.max(buyer.next or 0,t+0.32)
end

function B.part_receipt(act,t,money)
	local rec=act and act.receipt
	if not rec then return end
	local age=t-rec.sent
	if age<0 then act.receipt=nil;return end
	local delivered=(rec.name and B.count_owned(rec.name)>rec.count)
		or B.count_owned(act.item)>(act.before_count or 0)
	if money<buyer.gold then act.receipt=nil;return "paid" end
	if age<0.92 or (delivered and age<1.38) then
		buyer.next=t+0.10
		return "wait"
	end
	act.receipt=nil
	if delivered then return "inventory" end
	if rec.name and buyer.bought_at then buyer.bought_at[rec.name]=nil end
	return "retry"
end

-- Unknown inventory recipes have no trusted target name. A manual slot
-- rearrangement must not look like a completed free combine.
function B.craft_signature()
	local hero=Heroes.GetLocal()
	if not hero then return "" end
	local items={}
	for i=0,8 do
		local it=NPC.GetItemByIndex(hero,i)
		if it then items[#items+1]=tostring(Entity.GetIndex(it))..":"..(Ability.GetName(it) or "") end
	end
	table.sort(items)
	return table.concat(items,"|")
end

-- A gold update and an inventory combine may arrive in either order.
-- Never resend a delivered recipe or disable crafting on the first frame
-- after the debit. A paid but unverified combine still stops the buyer.
function B.craft_receipt(ce,t,money)
	if not ce then return end
	local age=t-ce.sent
	local paid=money<buyer.gold
	local delivered=(ce.unknown and B.craft_signature()~=ce.sig)
		or (not ce.unknown and ce.item and B.count_owned(ce.item)>ce.before)
	if delivered and (paid or ce.price==0) then return "delivered" end
	if age>=0 and age<((paid or delivered) and 1.6 or 0.95) then
		buyer.next=t+0.12
		return "wait"
	end
	if delivered and not ce.unknown then return "inventory" end
	if paid then return "unverified" end
	return "retry"
end

local function send_purchase(pick, way, money, forced_part)
	-- Only the last-shop fallback can use gold reserved for a future combine.
	local surplus = not forced_part and B.is_final_shop() and (pick.kind=="scroll"
		or (pick.kind=="offer" and pick.item and pick.item:match("^item_dark_carnival_relic_")))
	if not surplus and not B.spend_allowed(shop.strategy,pick,money,forced_part and forced_part.price) then return false end
    if not B.end_order_check(pick,money,forced_part) or covered(pick)
		or B.sword_covered(forced_part and forced_part.item or pick.part_item,shop.counts) then return false end
	if B.route_blocked(shop.strategy,pick,shop.counts,pick.kind=="part" or (forced_part and pick.cost and shop.money and pick.cost>shop.money)) then return false end
	-- A teammate may have completed the aura since the cards were scored.
	local blocked=B.purchase_block(pick.item,true) or (forced_part and B.purchase_block(forced_part.item,true))
	if not blocked and pick.kind=="part" and not B.allow_partial_aura(pick,shop.money) then return false end
	if blocked then
		if blocked=="ally_aura" then Log.Write("[Build] Покупка отменена, аура уже у союзника: "..tostring(pick.item)) end
		return false
	end
	if ui.protect:Get() and (forced_part or pick.item) then
		local ready = routines.protect_part(pick, forced_part, B, shop.view, shop.counts)
		if ready == false then return false, nil, "wait_lock" end
		if ready == nil then return false end
	end
	if pick.kind == "craft" then
		-- "CRAFTABLE FROM INVENTORY:" recipe upgrade
		-- Way 1 (exact client protocol from dc_action_dumper): dark_carnival_buy_item with recipe item_id, affix_id=-1, shop_item_index=-1, shop_component_index=-1.
		-- Never touches Panorama DOM so it can NEVER accidentally click RerollButton!
		local rid, rec_name, item_id = nil, nil, nil
		local is_free_craft = (pick.no_recipe == true) or ((pick.cost or pick.price or 0) == 0)
		if pick.item and not pick.unknown_craft then
			item_id = ITEM_IDS[pick.item]
			local short = pick.item:gsub("^item_", "")
			rec_name = B.recipe_token(pick.item) or "item_recipe_" .. short
			rid = ITEM_IDS[rec_name]
			if not rid and short:find("^dc_") then
				local alt = "item_recipe_" .. short:gsub("^dc_", "")
				if ITEM_IDS[alt] then rec_name, rid = alt, ITEM_IDS[alt] end
			elseif not rid then
				local alt = "item_recipe_dc_" .. short
				if ITEM_IDS[alt] then rec_name, rid = alt, ITEM_IDS[alt] end
			end
		end
		if is_free_craft then
			-- 0g recipe-less combines (e.g. Bloodstone = Veil + Soul Booster, Kaya & Sange, S&Y, Y&K):
			-- way 1: direct net packet with final item_id (safe, never touches Panorama);
			-- way 2: click the exact bottom "CRAFTABLE FROM INVENTORY" button panel;
			-- way 3: root JS lookup inside Craftable container (strictly excludes RerollButton);
			-- way 4: fallback net packet with item_recipe_* id (in case server expects 0g recipe id).
			if way == 1 and item_id then
				net.send("dark_carnival_buy_item", {
					{"item_id", item_id},
					{"affix_id", -1},
					{"affix_level", 0},
					{"shop_item_index", -1},
					{"shop_component_index", -1},
				})
				Log.Write(string.format("[Build] Бесплатный крафт 0g (net #%d): %s (way=1)",
					math.floor(item_id), tostring(pick.item):gsub("^item_", "")))
				return true, nil
			end
			if way <= 2 and pick.panel and pick.panel ~= (shop.specials and shop.specials.reroll_panel) then
				local ok_v, val = pcall(pick.panel.IsValid, pick.panel)
				if ok_v and val and click(B.BUY_CRAFT_JS,pick.panel) then
					Log.Write(string.format("[Build] Бесплатный крафт 0g (кнопка): %s (way=2)",
						tostring(pick.item or "?"):gsub("^item_", "")))
					return true, nil
				end
			end
			if way <= 3 and B.buy_craft_by_root_js(pick.index or 0, pick.unknown_craft and "" or pick.item, 0) then
				Log.Write(string.format("[Build] Бесплатный крафт 0g (JS): %s (way=3)",
					tostring(pick.item or "?"):gsub("^item_", "")))
				return true, nil
			end
			if rid then
				net.send("dark_carnival_buy_item", {
					{"item_id", rid},
					{"affix_id", -1},
					{"affix_level", 0},
					{"shop_item_index", -1},
					{"shop_component_index", -1},
				})
				Log.Write(string.format("[Build] Бесплатный крафт 0g (net recipe #%d): %s (way=4)",
					math.floor(rid), (rec_name or "?"):gsub("^item_recipe_", "")))
				return true, nil
			end
			return false, "free craft failed"
		end
		if way == 1 and rid then
			net.send("dark_carnival_buy_item", {
				{"item_id", rid},
				{"affix_id", -1},
				{"affix_level", 0},
				{"shop_item_index", -1},
				{"shop_component_index", -1},
			})
			Log.Write(string.format("[Build] Крафт рецепта (net #%d): %s (%dg, way=1)",
				math.floor(rid), (rec_name or "?"):gsub("^item_recipe_", ""), math.floor(pick.cost or 0)))
			return true, nil
		end
		if pick.synthetic then return false, "synthetic net recipe failed" end
		if way <= 2 and pick.panel and pick.panel ~= (shop.specials and shop.specials.reroll_panel) then
			local ok_v, val = pcall(pick.panel.IsValid, pick.panel)
			if ok_v and val and click(B.BUY_CRAFT_JS,pick.panel) then
				Log.Write(string.format("[Build] Крафт из инвентаря: %s (%dg, way=2)",
					tostring(pick.item or "?"):gsub("^item_", ""), math.floor(pick.cost or 0)))
				return true, nil
			end
		end
		if way <= 3 and B.buy_craft_by_root_js(pick.index or 0, pick.unknown_craft and "" or pick.item, pick.cost or 0) then
			Log.Write(string.format("[Build] Крафт из инвентаря: %s (%dg, way=3)",
				tostring(pick.item or "?"):gsub("^item_", ""), math.floor(pick.cost or 0)))
			return true, nil
		end
		if rid then
			net.send("dark_carnival_buy_item", {
				{"item_id", rid},
				{"affix_id", -1},
				{"affix_level", 0},
				{"shop_item_index", -1},
				{"shop_component_index", -1},
			})
			return true, nil
		end
		return false, nil
	elseif pick.kind == "life" then
		if way == 2 and pick.panel then
			local ok_v, val = pcall(pick.panel.IsValid, pick.panel)
			if ok_v and val and click(B.BUY_PANEL_JS,pick.panel) then return true, nil end
		end
		net.send("dark_carnival_purchase_life", {})
		return true, nil
	elseif pick.kind == "scroll" and pick.index ~= nil then
        local guard=B.AUG or use("assets.dc_augments")
        local kind=guard.classify(pick.aug)
        if pick.needs_active or pick.needs_neighbors or pick.needs_stat or guard.host_bound(kind) then
            -- A craft, swap or manual socket change can invalidate the plan.
            local aug=B.AUG or use("assets.dc_augments")
            local by,_,counts,ids=aug.read_affix_manager(B.game_mode())
            local _,free,_,multi,sabre,stat=aug.free_sockets(Heroes.GetLocal(),B.read_grid(true),counts,by,ids,ITEM_DATA)
            if (pick.needs_stat or kind=='stat_bonus') and (stat or 0)==0 then return false,"нет подходящего предмета для усиления характеристик" end
            if (kind=='support_all' or kind=='support_adjacent') and (multi or 0)==0 then return false,"нет соседнего гнезда для усилителя" end
            if (kind=='extra_charge' or kind=='active_bonus') and (free or 0)==0 and not (kind=='extra_charge' and (sabre or 0)>0) then return false,"нет активного предмета" end
            if not B.scroll_fits(pick,{charge_sockets=free,sabre_socket=sabre,stat_sockets=stat,amplifier_sockets=multi}) then return false,"нет свободного гнезда в активном предмете" end
            if pick.needs_neighbors and (multi or 0)==0 then return false,"нет соседнего гнезда для усилителя" end
        end
		-- the scroll lands as a loose augment; socket_step puts it in the best long-term item
		-- Never send a panel fallback for a delayed or stale scroll order.
		local idx = 'scroll-stock:'..tostring(pick.index)
		if way~=1 or buyer.socket or buyer.skip[idx] then return false,'本批卷轴已发单' end
		local sp=shop.specials or {}
		local now=os.clock()
		buyer.socket={before=affix_set(), started=now, until_t=now+2.8, aug=pick.aug, final=buyer.final~=nil,
		    pending_sale=true, quote=tonumber(sp.reroll or sp.reroll_cost), round=B.current_round(), index=pick.index}
		buyer.skip[idx]=true
		net.send("dark_carnival_purchase_enchantment_scroll", {{"purchase_index", pick.index}})
		return true, nil
	elseif pick.kind == "offer" and pick.index ~= nil then
		buyer.pending_target=nil
        if B.managed_tool(pick.item) then
            if grid_open() or not buyer.visit or not selfplay_on() then return false end
            local value,target=B.tool_quote(pick.item,pick.price,nil,nil,nil,true)
            if not target or value<=0 then return false end
            buyer.pending_target=target
        end
        if B.managed_tool(pick.item) or pick.item == "item_dark_carnival_socket_tool_duplicate" then
			buyer.pending_tool = pick.item
			buyer.pending_tool_aff = affix_set()
		else
			buyer.pending_tool = nil
			buyer.pending_tool_aff = nil
		end
		if way == 2 and pick.panel then
			local ok_v, val = pcall(pick.panel.IsValid, pick.panel)
			if ok_v and val and click(B.BUY_PANEL_JS,pick.panel) then return true, nil end
		end
		net.send("dark_carnival_purchase_limited_time_offer", {{"purchase_index", pick.index}})
		return true, nil
	elseif pick.parts and pick.slot ~= nil then
		local part = forced_part or B.next_unowned_part(pick)
		local id = part and part.item and ITEM_IDS[part.item]
		if part and part.index ~= nil then
			B.part_request(buyer.active,part,os.clock())
			-- Rotate through 4 distinct delivery methods starting from the cached working one (`B.preferred_buy_way`):
			-- 1 = net event + affix_id, 2 = native Panorama row button JS, 3 = net event without affix_id, 4 = DotaHud root JS by slot+vis_index
			local pref = B.preferred_buy_way or 1
			local mode = ((pref - 1 + (way - 1)) % 4) + 1
			-- If ITEM_IDS lacks this component name (e.g. brand-new patch item), jump straight to JS click
			if not id and (mode == 1 or mode == 3) then mode = (way % 2 == 1) and 2 or 4 end
			if mode == 2 and B.part_panel_valid(part) then
				if click(B.BUY_ROW_JS,part.panel) then return true, part, mode end
			elseif mode == 4 then
				if B.buy_row_by_root_js(pick.slot, part.index, part.vis_index or part.index) then return true, part, mode end
			end
			if id then
				local affix, level = row_affix(part, mode == 3 and 2 or 1)
				net.send("dark_carnival_buy_item", {{"item_id", id}, {"affix_id", affix}, {"affix_level", level},
					{"shop_item_index", pick.slot}, {"shop_component_index", part.index}})
				buyer.bought_at[part.item or ("slot:" .. tostring(part.index))] = os.clock()
				return true, part, mode
			end
			if B.part_panel_valid(part) and click(B.BUY_ROW_JS,part.panel) then
				return true, part, 2
			end
			if B.buy_row_by_root_js(pick.slot, part.index, part.vis_index or part.index) then
				return true, part, 4
			end
		end
	end
	return false, nil, nil
end

local function pick_key(pick)
	return (pick.item or (pick.aug and pick.aug.ability) or pick.kind or "?") .. ":" .. tostring(pick.slot or pick.index or 0)
end

-- Respect the player's choice even when the ordinary build score is low.
function B.manual_choice(money,final_s)
	if not ui.manual_pin:Get() then return end
	local c=shop.strategy
	if c and c.six and c.six.flexible then
		-- Manual pins remain protected by manage_pins. Leave purchases to
		-- the scored plan and the pinned-card fallback after that plan.
		return
	end
	local save
	for _,o in ipairs(shop.offers or {}) do
		if B.keep_pin(o) and not B.sword_covered(o.item,shop.counts) and not buyer.skip[pick_key(o)] and not B.NEVER_BUY[o.item]
			and not B.purchase_block(o.item) and not already_owned(o)
			and B.all_parts_buyable(o) and B.slots_can_fit(o) then
			local owned=math.max(B.card_part_counts(o),B.effective_owned_parts(o,shop.counts))
			local pair=B.owned_pair_upgrade(o.item,shop.counts or {},shop.view)~=nil
			local cost=math.max(o.cost or 0,o.parts_sum or 0)
			if cost>0 and B.cap_allows(o.item,owned,shop.state,o.is_core,cost,pair,true,shop.view) then
				if cost<=money then return o end
				if not final_s then save=save or o end
			end
		end
	end
	return nil,save
end

-- Keep the airlock and the Panorama buyer on the same visit, including
-- multi-frame planning and the delay between a life and the first gear buy.
function B.shop_heartbeat(t)
	local sh=use("assets.dc_shared")
	if not sh or not scope.dialog or not buyer.visit or buyer.done then return end
	local a=sh.shop_work
	if not a or a.visit~=buyer.visit or a.done or t<a.at then
		a={visit=buyer.visit,started=t,ent=scope.dialog.entindex or sh.shop_entindex,stage=sh.run_stage}
		sh.shop_work=a
	end
	a.at,sh.shop_active_at=t,t
	return a
end

function B.last_shop_check(t,money,final_s)
	if not buyer.visit or (not final_s and money<1500) then return false end
	if final_s then
		if buyer.rechecked==buyer.visit then return false end
		buyer.rechecked=buyer.visit
		Log.Write(string.format('[终局复查] 余额%d，重新读取商品一次',money))
	else
		if not underbuilt(money) or shop.save_target or buyer.stock_check==buyer.visit then return false end
		buyer.stock_check=buyer.visit
	end
	scope.cached.RerollItem=nil
	if B._find_next then B._find_next.RerollItem=nil end
	buyer.plan_logged,buyer.next,shop.next=false,t+0.38,0
	shop.batch,shop.plan_tick,B._gold_panel=nil,nil,nil
	scope.cached["Currency"],scope.cached["ShopFrame"],scope.cached["BasicItemsContainer"]=nil,nil,nil
	Log.Write(string.format("[Build] %s ещё раз читаю лавку, золото %d, карточек %d, кадр %.0f мс, этап %s %.1f мс",
		final_s and "Перед финалом" or "Есть свободные слоты,",money,#(shop.offers or {}),(shop.frame_dt or 0)*1000,shop.peak_phase or "-",shop.peak_ms or 0))
	return true
end

local function finish_shopping(reason)
    B.end_report(reason)
    B.dc_diag('FINISH',reason)
	routines.unlock_parts(true)
	buyer.done = true
	buyer.active = nil
	B.shop_done_at = os.clock()
	local sh = use("assets.dc_shared")
	if sh and sh.shop_work then sh.shop_work.done,sh.shop_work.completed=true,true end
	local eid = (scope.dialog and scope.dialog.entindex) or (sh and sh.shop_entindex) or -1
	Config.WriteString("dc_shared", "shop_done", tostring(eid))
	local extra = reason and (" (" .. reason .. ")") or ""
	local left=gold()
	local round=B.current_round()
	if left and left>=0 and round>0 then B.departure={hero=Heroes.GetLocal(),round=round,left=left} end
	local done_msg = "[Build] Лавка завершена, золото: " .. tostring(left) .. extra
	Log.Write(done_msg)
	if sh and sh.push_log then sh.push_log(done_msg) end
end

local function force_read_shop(t)
	if shop.plan_tick == t and shop.plan_visit == buyer.visit then return true end
	shop.next = t + 1.0
	local profile_started = shop.profile_start()
	local loaded = read_shop(true)
	shop.profile_finish("read", profile_started)
	if not loaded then
		buyer.next = shop.batch and t or t + 0.20
		return false
	end
	shop.plan_tick, shop.plan_visit = t, buyer.visit
	return true
end

local function log_shop_plan(money)
	if buyer.plan_logged then return end
	buyer.plan_logged = true
	local v = shop.view
	local src = (v and v.data and (v.data.games or 0) >= 12)
		and string.format("stats:%dg", math.floor(v.data.games)) or "offline_plan"
	local items = {}
	for i, p in ipairs(shop.picked or {}) do
		local nm = p.item or (p.aug and p.aug.ability) or p.kind or "?"
		items[#items + 1] = string.format("%d)%s[%s,c=%d,net=%+d]", i, nm:gsub("^item_", ""), tostring(p.tag or "")..(p.strategy and "/"..p.strategy or ""), math.floor(p.cost or 0), math.floor(p.net or 0))
	end
	local save_txt = ""
	if shop.save_target then
		local st_tag = shop.save_target.kind == "craft" and "рецепт " or ""
		save_txt = string.format(" | копим на %s%s (%d/%d)", st_tag, (shop.save_target.item or "?"):gsub("^item_", ""), math.floor(money), math.floor(shop.save_target.cost or 0))
	end
	local craft_txt = ""
	local crs = shop.specials and shop.specials.crafts or {}
	if #crs > 0 then
		local cn = {}
		for _, cr in ipairs(crs) do
			cn[#cn + 1] = string.format("%s(%dg)", (cr.item or "recipe"):gsub("^item_", ""), math.floor(cr.cost or 0))
		end
		craft_txt = " | craft: " .. table.concat(cn, ",")
	end
	local cap_n = B.owned_cap_count(shop.state)
	local off_n = #(shop.offers or {})
	local gnote = money == 0 and ("/" .. tostring(B.last_gold_src or "?")) or ""
	local ph = B.build_phase(shop.state, shop.view)
	local ph_ru = ph == "affixes" and "примочки" or (ph == "upgrade" and "апгрейд" or "сбор")
	local plan_msg = string.format("[Build] План (%s, gold=%d%s, offers=%d, items=%d/%d [%s], lam=%.2f): %s%s%s",
		src, math.floor(money), gnote, math.floor(off_n), math.floor(cap_n), math.floor(B.max_items_cap()), ph_ru, shop.lambda or 0.95,
		#items > 0 and table.concat(items, " ") or (B.is_final_shop() and "проверить примочки" or "копить"), save_txt, craft_txt)
	local ctx=shop.strategy
	if ctx then
		if ctx.six and ctx.six.flexible then
			local r=ctx.six.finish
			if r then
				plan_msg=plan_msg..string.format(" | резерв %dg на %s, осталось %dg",r.amount,r.id,math.max(0,r.price-money))
			end
			local pins={}
			for _,o in ipairs(shop.offers or {}) do
				if B.keep_pin(o) then pins[#pins+1]=o.item:gsub("^item_","") end
			end
			plan_msg=plan_msg.." | Battlepass "..tostring(ctx.six.route.skill)
				..(#pins>0 and " | ручные закрепы "..table.concat(pins,", ") or "")
		end
		local skipped={}
		for _,o in ipairs(shop.offers or {}) do
			if o.defer then
				local why=(o.defer=="sword_owned" or o.defer=="covered_part") and "компонент уже собран"
					or o.defer=="strict" and "вне выбранной сборки Battlepass"
					or o.defer=="hero_route" and "не подходит герою и текущей сборке"
					or o.defer=="oracle_attack" and "Ораклу нужна магическая сборка"
					or o.defer=="horizon" and "слишком долго копить"
					or o.defer=="branch" and "не подходит ветка или бюджет"
					or o.defer=="covered" and "уже есть вампиризм"
					or o.defer=="skip_souvenir" and "несовместимый сувенир"
					or o.defer=="relic_delay" and "сохраняем основную сборку"
					or o.defer=="snap_mom" and "нет цели Slippers или не готова основная сборка"
					or o.defer=="veno_mom" and "MoM мешает применять способности Веномансера"
					or o.defer=="ally_aura" and "аура уже у союзника"
					or o.defer=="largo_crit" and "Ларго не атакует во время пения"
					or o.defer=="timing" and "рано по этапу" or "мало урона или времени на атаки"
				skipped[#skipped+1]=o.item:gsub("^item_","").." ("..why..")"
			end
		end
		plan_msg=plan_msg..string.format(" | PvE R%d %s/%s%s%s%s%s%s",ctx.round,ctx.phase,ctx.role,
			ctx.hurt and " lowHP" or "",ctx.dry and " lowMP" or "",
			ctx.share and string.format(" атаки %.0f%%",ctx.share*100) or "",
			ctx.income and string.format(" доход ~%.0f",ctx.income) or "",
			#skipped>0 and (" | пропуск "..table.concat(skipped,", ")) or "")
	end
	if #items==0 and (cap_n>=B.max_items_cap() or money>=3500) then
		local cards={}
		for _,o in ipairs(shop.offers or {}) do
			if o.item then
				cards[#cards+1]=string.format("%s=%d (%s)",o.item:gsub("^item_",""),math.floor(o.cost or 0),o.defer or o.tag or "?")
			end
		end
		local sp=shop.specials or {}
		plan_msg=plan_msg.." | витрина "..table.concat(cards,", ")..string.format(
			" | замена=%s бесплатно=%s готова=%s авто=%s только0=%s блок=%s",
			tostring(sp.reroll),tostring(sp.free_left),tostring(sp.reroll_ready),
			tostring(ui.auto_reroll:Get()),tostring(ui.free_search:Get()),tostring(buyer.reroll_blocked==true))
	end
	Log.Write(plan_msg)
	local sh_bp = use("assets.dc_shared")
	if sh_bp and sh_bp.push_log then sh_bp.push_log(plan_msg) end
	if sh_bp and sh_bp.think_log then sh_bp.think_log("BUILD", "plan:" .. ph, plan_msg, 2.0) end
end

-- Hearts have their own receipt. A change to gold alone can be caused by
-- a reroll or a manual purchase. Never resubmit an ambiguous paid action.
function B.settle_life(t,money,work)
	local j=buyer.life_job
	if not j and not (buyer.key=="life:0" and buyer.gold~=nil) then return false end
	local confirmed
	if j and j.visit==buyer.visit and buyer.key=="life:0" then
		if money~=j.sample then j.sample,j.sample_t=money,t end
		if money<j.before and t-j.sent>=0.65 and t-j.sample_t>=0.18 then
			local check={}
			B.read_lives(check,true)
			local n=check.measured_hearts
			if check.life_max_observed then n=math.min(4,j.filled+1) end
			if n and n>j.filled then confirmed=n end
		end
		if not confirmed and t-j.sent<2.8 then buyer.next=t+0.25;return true end
	end
	if confirmed then
		B._life_visit_floor=math.max(B._life_visit_floor or 0,confirmed)
		Log.Write(string.format("[Build] Жизни подтверждены %d -> %d, цена %d, баланс %d -> %d",j.filled,confirmed,j.price,j.before,money))
		buyer.misses=0
	else
		buyer.life_blocked=true
		buyer.skip["life:0"]=true
		Log.Write("[Build] Сердце не подтверждено, до следующего визита покупаю только предметы")
	end
	B._life_probe_gen=(B._life_probe_gen or 0)+1
	B._life_probe_key,B._life_probe_val=nil,nil
	buyer.life_job,buyer.gold,buyer.expect_cost,buyer.shop_sig=nil,nil,nil,nil
	buyer.key,buyer.way,buyer.plan_logged=nil,1,false
	if work then work.money,work.planned=money,false end
	shop.batch,shop.next,buyer.next=nil,0,t+0.25
	return true
end

-- Observation only. Emit primitive values, never keep entities, panels or offers.
do
    local cur,game
    local function counters()
        return {visits=0,gate=0,scanned=0,part=0,card=0,refund=0,changed=0,stop=0,stale=0}
    end
    game=counters()
    local function bump(k)
        cur[k]=cur[k]+1;game[k]=game[k]+1
    end
    local function val(x)
        local ty=type(x)
        if x==nil then return '-' end
        if ty=='boolean' then return x and '1' or '0' end
        if ty=='number' then return tostring(x) end
        if ty=='string' then return (x:gsub('[%c]',' ')):sub(1,160) end
        return ty
    end
    local function status(w)
        if not w then return 'missing' end
        local ok,v=pcall(function() return w:Get() end)
        return ok and val(v) or '?'
    end
    local function emit(text)
        pcall(function() Log.Write('[DC-RefreshDiag] '..text) end)
    end
    local function counts(r)
        return ' gate='..r.gate..' scanned='..r.scanned..' part_started='..r.part..' card_started='..r.card..
            ' refund_seen='..r.refund..' change_seen='..r.changed..' stop='..r.stop..' pre_click_changed='..r.stale
    end
    local function close(why)
        if not cur then return end
        local c=cur;cur=nil
        emit(c.tag..'END reason='..val(why)..counts(c)..' last='..c.last..' part='..c.pwhy..' card='..c.cwhy..
            ' repeated='..c.repeat_n..' limited='..c.limited)
    end
    local function open(id)
        if cur and cur.id~=nil and id~=nil and id~=cur.id then close('visit_changed') end
        if cur then if cur.id==nil then cur.id=id end;return end
        cur=counters();bump('visits')
        cur.tag='shop='..game.visits..' ';cur.id=id
        cur.last,cur.pwhy,cur.cwhy='observed','not_scanned','not_scanned'
        cur.once,cur.n,cur.repeat_n,cur.limited={},0,0,0
        emit(cur.tag..'OPEN visit='..val(id)..' part_on='..status(ui.dc_part_refresh)..' card_on='..status(ui.dc_card_refresh))
    end
    local function output(event,text,critical)
        local c=cur
        local line=event..' '..text
        if not critical then
            if c.once[line] then c.repeat_n=c.repeat_n+1;return end
            local detail=event=='REJECT' or event=='CANDIDATE'
            if (detail and c.n>=40) or c.n>=72 then
                c.limited=c.limited+1
                if c.limited==1 then emit(c.tag..'LIMIT repeated details suppressed; results and END retained') end
                return
            end
            c.once[line]=true;c.n=c.n+1
        end
        emit(c.tag..line)
    end
    local function observe(event,a,b,d,e,f,g,h)
        if event=='CLOSE' then close(a);return end
        if event=='GAME' then
            close('game_end')
            emit('GAME_END shops='..game.visits..counts(game)..' part_on='..status(ui.dc_part_refresh)..' card_on='..status(ui.dc_card_refresh))
            game=counters();return
        end
        if event=='OPEN' then open(a);return end
        if event=='GATE' then
            open(b);bump('gate');cur.last='gate'
            output(event,'gold='..val(a)..' src='..val(B.last_gold_src)..' part_on='..status(ui.dc_part_refresh)..' card_on='..status(ui.dc_card_refresh));return
        end
        if not cur then return end
        local c=cur
        if event=='PRIORITY' or event=='SKIP' then
            c.last=a
            output(event,'reason='..a..' gold='..val(b)..' detail='..val(d)..' extra='..val(e)..' src='..val(B.last_gold_src));return
        end
        if event=='SCAN' then
            bump('scanned');c.last='scanning';c.pwhy,c.cwhy='not_scanned','not_scanned'
            output(event,'gold='..val(a)..' src='..val(B.last_gold_src)..' bag='..val(b)..'/9 free='..val(9-b)..' offers='..val(d));return
        end
        if event=='KIND' then
            if a=='part' then c.pwhy=b else c.cwhy=b end
            output(event,'kind='..val(a)..' reason='..val(b));return
        end
        if event=='REJECT' or event=='CANDIDATE' or event=='BEST' then
            local o,p=d,e
            local target=o and o.item
            local reason=b
            if b=='blocked' then
                local id=p and p.item or target
                if not id or not ITEM_IDS[id] then reason='unknown_id'
                elseif B.NEVER_BUY[id] then reason='never_buy' else reason='purchase_block' end
            end
            if event=='BEST' then c.last='selected_'..a end
            output(event,'kind='..val(a)..' reason='..val(reason)..' slot='..val(o and o.slot)..' item='..val(target)..
                ' row='..val(f)..' component='..val(p and p.item)..' price='..val(p and p.price)..' cost='..val(g)..' detail='..val(h),event=='BEST');return
        end
        if event=='RESULT' then
            bump(a);c.last=a
            output(event,'event='..val(a)..' kind='..val(b and b.kind)..' target='..val(b and b.target)..' phase='..val(b and b.phase)..
                ' gold='..val(d)..' total='..val(b and b.total)..' spent='..val(b and b.spent)..' detail='..val(e),true);return
        end
        if event=='FINISH' then output(event,'reason='..val(a)..' last='..c.last..counts(c)) end
    end
    function B.dc_diag(...)
        pcall(observe,...)
    end
end
-- DC trial, 4.1.7 zh. One outstanding order, no resends. The clocks are
-- local cutoffs, NOT evidence of a server-side full refund window.
do
local trial, visit, tried, halted
local function note(text)
    pcall(function() Log.Write('[DC-Refresh] '..text) end)
end
local function enabled(kind)
    local w=kind=='part' and ui.dc_part_refresh or ui.dc_card_refresh
    return w and w:Get()
end
local function blocked(id)
    return not id or not ITEM_IDS[id] or B.NEVER_BUY[id] or B.purchase_block(id,true)~=nil
end
local function snapshot(hero)
    local inv={n=0,by={},names={}}
    for slot=0,8 do
        local it=NPC.GetItemByIndex(hero,slot)
        if it then
            local key,name=Entity.GetIndex(it),Ability.GetName(it)
            assert(type(key)=='number' and key>0 and not inv.by[key] and name and name~='', 'inventory identity')
            inv.by[key]={obj=it,name=name,key=key,slot=slot}
            inv.names[name]=true
            inv.n=inv.n+1
        end
    end
    return inv
end
local function same(a,b)
    return a and b and a.obj==b.obj and a.name==b.name and a.key==b.key and a.slot==b.slot
end
local function contains(now,old)
    for k,r in pairs(old.by) do if not same(r,now.by[k]) then return false end end
    return true
end
local function extra(now,old)
    if now.n~=old.n+1 or not contains(now,old) then return end
    for k,r in pairs(now.by) do if not old.by[k] then return r end end
end
local function lock_state(r)
    local v=Item.IsCombineLocked(r.obj)
    assert(type(v)=='boolean','no lock state')
    return v
end
local function issue(j,r,order,arg)
    assert(order and Players.GetLocal()==j.player and Heroes.GetLocal()==j.hero, 'order identity')
    assert(Player.PrepareUnitOrders(j.player,order,arg,Vector(0,0,0),r.obj,
        Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,j.hero,false,false,false,true,'dc_build')~=false,'order rejected')
end
local function set_lock(j,on)
    issue(j,j.first,Enum.UnitOrder.DOTA_UNIT_ORDER_SET_ITEM_COMBINE_LOCK,on and 1 or 0)
end
local function invalidate()
    shop.batch,shop.plan_tick,shop.plan_visit=nil,nil,nil
    buyer.next=os.clock()+0.35
end
local function halt(why)
    local j=trial
    halted,trial=true,nil
    B.dc_diag('RESULT','stop',j,nil,why)
    invalidate()
    note('STOP '..tostring(why)..(j and (' phase='..j.phase..' target='..j.target..' spent='..j.spent) or '')..'; check items/gold manually')
    -- Only release our own acknowledged combine lock. No sell on abort.
    if j and j.lockSent and not j.unlockSent then
        local ok,released=pcall(function()
            if Heroes.GetLocal()~=j.hero or Players.GetLocal()~=j.player then return false end
            local r=snapshot(j.hero).by[j.first.key]
            if not same(r,j.first) or not lock_state(r) then return false end
            set_lock(j,false)
            return true
        end)
        note(ok and released and 'cleanup unlock requested; verify manually' or 'verify first component lock manually')
    end
end
local function card_at(slot)
    local list=find('BasicItemsContainer',true)
    if not list or not list:IsValid() or not list:IsVisible() or slot>=list:GetChildCount() then return end
    local panel=list:GetChild(slot)
    if not panel or not panel:IsValid() or not panel:IsVisible() then return end
    return scope.read_offer(panel,true)
end
local function stamp(row)
    local s={tostring(row.item),tostring(row.price),tostring(row.recipe)}
    for _,a in ipairs(row.augments or {}) do
        s[#s+1]=table.concat({tostring(a.ability),tostring(a.title),tostring(a.rarity),tostring(a.eldritch)},':')
    end
    return table.concat(s,'|')
end
local function signature(o)
    local s={o.item}
    for _,p in ipairs(o.parts) do s[#s+1]=stamp(p) end
    return table.concat(s,';')
end
local function curse(p)
    local lib=B.AUG or use('assets.dc_augments')
    for _,a in ipairs(p.augments or {}) do if lib.classify(a,a.ability)=='curse' then return true end end
    return false
end
local function usable(p)
    return p and p.item and not p.owned and not p.disabled and type(p.price)=='number'
        and p.price>0 and p.price%1==0 and not blocked(p.item) and B.part_panel_valid(p) and p.panel:IsVisible()
end
local function owned(inv,name)
    for k in pairs(inv.names) do if B.same_item(k,name) then return true end end
end
-- Refuse a purchase which could consume an existing item, even if it is
-- unrelated to the displayed card. Include the eventual finished item.
local function conflict(inv,ids)
    for _,data in pairs(ITEM_DATA) do
        if data.parts then
            local hasOld,hasNew=false,false
            for _,p in ipairs(data.parts) do
                if ids[p] then hasNew=true end
                if inv.names[p] then hasOld=true end
            end
            if hasOld and hasNew then return true end
        end
    end
end
local function plan(o,kind,inv,money)
    local function reject(reason,p,i,total,detail) B.dc_diag('REJECT',kind,reason,o,p,i,total,detail);return false end
    if not o then reject('no_offer');return end
    if o.pinned then reject('pinned');return end
    if o.manual_pin then reject('manual_pin');return end
    if o.slot==nil then reject('no_slot');return end
    if blocked(o.item) then reject('blocked');return end
    if owned(inv,o.item) then reject('already_owned');return end
    local data=ITEM_DATA[o.item]
    if not data then reject('no_data');return end
    if not data.parts then reject('no_formula');return end
    if not o.parts then reject('missing_rows');return end
    local rows,cost,ids={},0,{}
    if kind=='part' then
        if inv.n>=9 then reject('bag_full');return end
        for i,p in ipairs(o.parts) do
            if p.recipe then reject('recipe_row',p,i)
            elseif not usable(p) then reject('unusable_row',p,i)
            elseif not (p.price<=money) then reject('insufficient_gold',p,i,p.price)
            elseif not curse(p) then reject('not_cursed',p,i)
            elseif owned(inv,p.item) then reject('owned_component',p,i)
            elseif conflict(inv,{[p.item]=true}) then reject('combine_conflict',p,i)
            else

                rows[1]={i=i,name=p.item,price=p.price,sig=stamp(p)}
                cost=p.price;break
            end
        end
        if not rows[1] then reject('no_eligible_curse');return end
    else
        if #o.parts<2 then reject('too_few_rows',nil,nil,nil,#o.parts);return end
        if #o.parts~=#data.parts then reject('part_count_mismatch',nil,nil,nil,#o.parts);return end
        if inv.n+#o.parts>9 then reject('bag_space',nil,nil,nil,#o.parts);return end
        local needed,recipe={},nil
        ids[o.item]=true
        for _,id in ipairs(data.parts) do needed[id]=(needed[id] or 0)+1 end
        for i,p in ipairs(o.parts) do
            if p.owned then reject('row_owned',p,i);return end
            if not p.item then reject('missing_component',p,i);return end
            if (needed[p.item] or 0)<1 then reject('unexpected_component',p,i);return end
            if owned(inv,p.item) then reject('owned_component',p,i);return end
            if blocked(p.item) then reject('blocked',p,i);return end
            if not p.price then reject('missing_price',p,i);return end
            if p.price<=0 then reject('invalid_price',p,i);return end
            if p.price%1~=0 then reject('fractional_price',p,i);return end

            needed[p.item]=needed[p.item]-1
            ids[p.item]=true
            local r={i=i,name=p.item,price=p.price,sig=stamp(p)}
            if p.recipe then
                if recipe then reject('duplicate_recipe',p,i);return end
                if p.item~=B.recipe_token(o.item) then reject('wrong_recipe',p,i);return end
                recipe=r
            elseif p.item:match('^item_recipe_') then reject('unexpected_recipe',p,i);return
            elseif not usable(p) then reject('unusable_row',p,i);return
            else rows[#rows+1]=r end
            cost=cost+p.price
        end
        if not recipe then reject('no_recipe',nil,nil,cost);return end
        if #rows==0 then reject('missing_parts',nil,nil,cost);return end
        if cost>money then reject('insufficient_gold',nil,nil,cost);return end
        if conflict(inv,ids) then reject('combine_conflict',nil,nil,cost);return end
        rows[#rows+1]=recipe
    end
    if not B.spend_allowed(shop.strategy,{kind='item',item=o.item,cost=cost},money,cost,shop.counts or {}) then reject('spend_policy',nil,nil,cost);return end
    B.dc_diag('CANDIDATE',kind,'eligible',o,o.parts[rows[1].i],rows[1].i,cost,#rows)
    return {kind=kind,slot=o.slot,target=o.item,rows=rows,original=signature(o),total=cost,
        base=inv,prev=inv,money=money,source=B.last_gold_src,spent=0,index=1,seen={},phase='buy'}
end
local function context(j)
    return scope.dialog and scope.dialog==j.dialog and buyer.visit==j.visit and scope.dialog.opened==j.visit
        and scope.dialog.npc==scope.SHOPKEEPER and not buyer.done and ui.enable:Get() and enabled(j.kind)
        and Heroes.GetLocal()==j.hero and Players.GetLocal()==j.player and Entity.IsAlive(j.hero)
        and not (buyer.gold or buyer.reroll_wait or buyer.tool_job or buyer.socket or buyer.life_job or B.pending_swap)
end
local function current(j,row)
    local o=card_at(j.slot)
    if not o or o.item~=j.target or o.pinned or o.manual_pin or blocked(o.item) then return end
    if j.index==1 and signature(o)~=j.original then return end
    local p=o.parts[row.i]
    if usable(p) and stamp(p)==row.sig and (j.kind~='part' or curse(p)) then return p end
end
local function send_buy(j,t)
    local row=j.rows[j.index]
    local p=current(j,row)
    if not p then return false end
    j.phase,j.sent='receipt',t
    note(j.kind..' slot='..j.slot..' buy '..row.name..' cost='..row.price)
    assert(click(B.BUY_ROW_JS,p.panel),'buy rejected')
    return true
end
local function sell(j,r,t)
    assert(j.spent==j.total and t-j.start<3 and not lock_state(r),'late/locked sale')
    j.sale,j.sent,j.phase=r,t,'refund'
    issue(j,r,Enum.UnitOrder.DOTA_UNIT_ORDER_SELL_ITEM,nil)
    note('sell '..r.name..' #'..r.key..' expect='..j.spent)
end
local function receipt(j,inv,cash,t)
    local row=j.rows[j.index]
    local cost=j.money-j.spent
    assert(cash==cost or cash==cost-row.price,'unexpected payment')
    assert(contains(inv,j.prev),'old inventory changed')
    if j.index>1 then assert(lock_state(j.first),'lock lost') end
    if inv.n==j.prev.n then return end
    local r=extra(inv,j.prev)
    assert(r and r.name==row.name and not j.seen[r.key] and not lock_state(r),'wrong purchase')
    if cash==cost then return end
    j.prev,j.spent,j.seen[r.key]=inv,j.spent+row.price,true
    note('received '..r.name..' #'..r.key..' debit='..row.price)
    if j.kind=='part' then sell(j,r,t);return end
    if j.index==1 then
        j.first,j.phase,j.sent=r,'locking',t
        set_lock(j,true)
        j.lockSent=true
    elseif j.index==#j.rows then
        j.phase,j.sent='combine',t
        set_lock(j,false)
        j.unlockSent=true
    else
        j.phase,j.sent='next',t
    end
end
local function advance(j,t)
    assert(t>=j.start and t-j.start<4.5 and t-j.sent<1.25,'timeout')
    assert(context(j) and shop_open() and not buyer.active,'shop or transaction changed')
    B.shop_heartbeat(t)
    local inv,cash=snapshot(j.hero),gold()
    assert(contains(inv,j.base),'original inventory changed')
    assert(type(cash)=='number' and B.last_gold_src==j.source,'unreliable balance')
    if j.phase=='receipt' then return receipt(j,inv,cash,t) end
    local due=j.money-j.spent
    if j.phase=='refund' then
        assert(cash==due or cash==j.money,'partial or unexpected refund: '..cash..' expected '..j.money)
        if inv.n~=j.base.n then
            assert(inv.n==j.base.n+1 and same(inv.by[j.sale.key],j.sale),'wrong sale')
            return
        end
        if cash~=j.money then return end
        j.phase,j.sent='refresh',t
        note('full refund observed: '..cash)
        B.dc_diag('RESULT','refund',j,cash)
        return
    elseif j.phase=='refresh' then
        assert(cash==j.money and inv.n==j.base.n,'changed after refund')
        local o=card_at(j.slot)
        if o and o.item and o.parts and #o.parts>0 and signature(o)~=j.original then
            if j.kind=='part' then
                local r=o.parts[j.rows[1].i]
                if o.item~=j.target or not r or r.item~=j.rows[1].name or r.owned or stamp(r)==j.rows[1].sig then return end
                note('part changed; still curse='..tostring(curse(r)))
            else
                note('slot changed: '..j.target..' -> '..o.item)
            end
            B.dc_diag('RESULT','changed',j,cash,o.item)
            trial=nil
            invalidate()
        end
        return
    end
    assert(cash==due,'balance drift')
    if j.phase=='combine' then
        if inv.n==j.prev.n and contains(inv,j.prev) then return end
        local r=extra(inv,j.base)
        if not r or r.name~=j.target then
            for k,x in pairs(inv.by) do assert(same(x,j.prev.by[k]),'unexpected combine') end
            return
        end
        assert(not j.seen[r.key],'ambiguous combined instance')
        return sell(j,r,t)
    end
    assert(inv.n==j.prev.n and contains(inv,j.prev),'components changed')
    if not lock_state(j.first) then assert(j.phase=='locking','lock lost');return end
    if t-j.sent<0.08 then return end
    j.index=j.index+1
    if not send_buy(j,t) then j.index=j.index-1 end
end

-- One attempt per visit, including failures. Opening another shop cannot
-- re-arm after an anomaly: the user must inspect and reload the script.
local function start(t,money)
    if trial then B.dc_diag('SKIP','trial_busy',money);return false end
    if halted then B.dc_diag('SKIP','halted',money);return false end
    if not scope.dialog then B.dc_diag('SKIP','no_dialog',money);return false end
    if buyer.active then B.dc_diag('SKIP','active_purchase',money);return false end
    if not buyer.visit then B.dc_diag('SKIP','no_visit',money);return false end
    if not selfplay_on() then B.dc_diag('SKIP','selfplay_off',money);return false end
    if visit~=buyer.visit then visit,tried=buyer.visit,false end
    if tried then B.dc_diag('SKIP','already_tried',money);return false end
    if not (enabled('part') or enabled('card')) then B.dc_diag('SKIP','both_off',money);return false end
    if not money then B.dc_diag('SKIP','no_balance',money);return false end
    if money<=0 then B.dc_diag('SKIP','no_gold',money);return false end
    if B.pending_loose_move then B.dc_diag('SKIP','loose_move',money);return false end
    if buyer.pending_tool then B.dc_diag('SKIP','pending_tool',money);return false end
    if buyer.craft_expect then B.dc_diag('SKIP','pending_craft',money);return false end
    local hero,player=Heroes.GetLocal(),Players.GetLocal()
    if not hero then B.dc_diag('SKIP','no_hero',money);return false end
    if not player then B.dc_diag('SKIP','no_player',money);return false end
    if not Item then B.dc_diag('SKIP','no_item_api',money);return false end
    if type(Item.IsCombineLocked)~='function' then B.dc_diag('SKIP','no_lock_state',money);return false end
    if not Enum.UnitOrder then B.dc_diag('SKIP','no_order_api',money);return false end
    if not Enum.UnitOrder.DOTA_UNIT_ORDER_SELL_ITEM then B.dc_diag('SKIP','no_sell_order',money);return false end
    if not Enum.PlayerOrderIssuer then B.dc_diag('SKIP','no_issuer_api',money);return false end
    if not Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY then B.dc_diag('SKIP','no_unit_issuer',money);return false end


    -- Only trade against a stable, visible currency panel. A switch from
    -- a UI balance to the player's general gold could fake a refund.
    local verified=gold()
    if verified~=money then B.dc_diag('SKIP','balance_changed',money,verified);return false end
    if B.last_gold_src~='cached_gold' then B.dc_diag('SKIP','unsafe_gold_source',money);return false end
    if not B._gold_panel then B.dc_diag('SKIP','missing_gold_panel',money);return false end
    local inv=snapshot(hero)
    B.dc_diag('SCAN',money,inv.n,#(shop.offers or {}))
    for _,kind in ipairs({'part','card'}) do
        local switched=enabled(kind)
        if switched and (kind=='part' or Enum.UnitOrder.DOTA_UNIT_ORDER_SET_ITEM_COMBINE_LOCK) then
            local best,chosen
            for _,o in ipairs(shop.offers or {}) do
                if o.defer then B.dc_diag('REJECT',kind,'deferred',o)
                elseif o.observed_pin then B.dc_diag('REJECT',kind,'observed_pin',o)
                elseif o.pending_pin then B.dc_diag('REJECT',kind,'pending_pin',o)
                else
                    local j=plan(o,kind,inv,money)
                    if j and (not best or j.total<best.total) then best,chosen=j,o end
                end
            end
            if best then
                B.dc_diag('KIND',kind,'selected')
                B.dc_diag('BEST',kind,'lowest_cost',chosen,chosen.parts[best.rows[1].i],best.rows[1].i,best.total,#best.rows)
                if kind=='part' then B.dc_diag('KIND','card','part_first') end
                best.hero,best.player,best.dialog,best.visit=hero,player,scope.dialog,buyer.visit
                best.start,best.balance_panel=t,B._gold_panel
    if not context(best) then B.dc_diag('SKIP','context_changed',money);return false end
    if not shop_open() then B.dc_diag('SKIP','shop_closed',money);return false end
                trial,tried=best,true
                if send_buy(best,t) then B.dc_diag('RESULT',kind,best,money);B.shop_heartbeat(t);return true end
                trial=nil
                B.dc_diag('RESULT','stale',best,money,'changed_before_click')
                note('offer changed before first click; skipped')
                invalidate()
                return true
            else B.dc_diag('KIND',kind,'no_candidate')
            end
        else B.dc_diag('KIND',kind,switched and 'no_combine_lock_order' or 'off')
        end
    end
    B.dc_diag('SKIP','no_candidate',money)
    return false
end
function B.dc_refresh_start(t,money)
    B.dc_diag('GATE',money,buyer.visit)
    if halted then B.dc_diag('SKIP','halted',money);return false end
    if not (ui.dc_part_refresh or ui.dc_card_refresh) then B.dc_diag('SKIP','controls_missing',money);return false end
    local ok,used=pcall(start,t,money)
    if not ok then halt(used);return true end
    return used
end
function B.dc_refresh_tick()
    if not trial then return false end
    local ok,err=pcall(function()
        local sh=use('assets.dc_shared')
        assert(selfplay_on() and not (sh and sh.shop_reviewing and sh.shop_reviewing()),'paused')
        advance(trial,os.clock())
    end)
    if not ok then halt(err) end
    return true
end
function B.dc_refresh_cancel(reason)
    if not trial then return end
    -- Never dereference old entities on game end or after leaving the mode.
    B.dc_diag('RESULT','stop',trial,nil,reason)
    halted,trial=true,nil
    note('STOP '..reason..'; verify any remaining items and locks manually')
end
end

-- Shop only: after life/receipt work; regular swap machinery owns two-sided readback.
do
-- A price is not a receipt. Quote from manager identities and corroborated UI ranks;
-- only a matching visible mode may authorize the later, single target click.
local up='item_dark_carnival_socket_tool_upgrade'
local clean='item_dark_carnival_socket_tool_cleanse'
local function managed(name) return name==up or name==clean end
B.managed_tool=managed
local function prompt(tool)
    if not grid_open() then return false end
    local root=find('InventoryAugmentGrid')
    local count,hit,conflict=0,false,false
    local function scan(p,d)
        if not p or not p:IsValid() or not p:IsVisible() then return end
        count=count+1
        if d>12 or count>480 then conflict=true;return end
        if p:GetPanelType()=='Label' then
            local s=(p:GetText() or ''):lower():gsub('%s+','')
            local mode=(s=='选择强化来升级' or s=='chooseanaugmenttoupgrade') and up
                or (s=='选择一个要净化的邪异强化' or s=='chooseaneldritchaugmenttocleanse') and clean
            if mode==tool then hit=true
            elseif mode or s:find('choosean',1,true) or s:find('选择强化来',1,true) or s:find('净化',1,true) then conflict=true end
        end
        if p:GetID()=='InventoryGrid' then return end
        for i=0,p:GetChildCount()-1 do
            scan(p:GetChild(i),d+1)
            if conflict then return end
        end
    end
    scan(root,0)
    return hit and not conflict
end
local function main_slots(hero)
    local lib=B.AUG or use('assets.dc_augments')
    local by,_,counts,ids=lib.read_affix_manager(B.game_mode())
    if not (by and counts and ids) then return end
    local rows={}
    for slot=0,5 do
        local host=NPC.GetItemByIndex(hero,slot)
        local k=host and Entity.GetIndex(host)
        local n=k and counts[k]
        if n and n>0 and n<=16 and by[k] and ids[k] then
            rows[slot]={host=host,key=k,name=Ability.GetName(host),n=n,raw=by[k],ids=ids[k],sockets={}}
        end
    end
    return rows,lib
end
local function collect(hero,live)
    local rows,lib=main_slots(hero)
    if not rows or (live and not grid_open()) then return end
    local grid=read_grid(true)
    for _,cell in ipairs(grid and grid.cells or {}) do
        local row=rows[cell.slot]
        if row then
            for _,s in ipairs(cell.sockets or {}) do
                local j,r=s.index,s.rarity
                local raw,id=row.raw[j],row.ids[j]
                if j and j>=0 and j<row.n and type(id)=='number' and id>0 and raw and raw~=''
                    and not s.empty and s.ability and s.ability~='' and B.same_scroll(s.ability,raw)
                    and type(r)=='number' and r%1==0 and (r==-3 or (r>=1 and r<=8))
                    and (not live or (s.panel and s.panel:IsValid() and s.panel:IsVisible())) then
                    local k=lib.classify({ability=s.ability,rarity=r},raw)
                    row.sockets[j]={slot=cell.slot,index=j,level=r,id=id,raw=raw,kind=k,panel=s.panel,
                        host=row.host,key=row.key,name=row.name,ability=s.ability}
                end
            end
        end
    end
    return rows,lib
end
local function same(a,b)
    return a and b and a.host==b.host and a.key==b.key and a.slot==b.slot and a.index==b.index
        and a.id==b.id and a.raw==b.raw and a.level==b.level and a.name==b.name
end
-- Heuristic gold-equivalent utility, not DPS or a guaranteed roll.
local tier={260,500,820,1180,1600,2100,2650,3300}
local function gain(tool,row,s,prof,v,state,paid)
    local r,k=s.level,s.kind
    if tool==clean then
        if r~=-3 or k~='curse' then return 0 end
        local data=ITEM_DATA[row.name]
        local cost=data and tonumber(data.c) or 0
        return 650+math.min(1250,cost*0.20)
    end
    if tool~=up or r<1 or r>=8 or k=='curse' or k=='extra_charge' or B.block_auto_affix(s.raw) then return 0 end
    local cannon=row.name=='item_greater_crit'
    local boost=k=='support_all' or k=='support_adjacent'
    if paid and (not cannon or not (k=='stat_bonus' or boost)) then return 0 end
    local delta=tier[r+1]-tier[r]
    local function worth(x,level)
        local a={ability=x.raw,rarity=level,lines={}}
        local w=augment_worth(a,row.name,prof,v,state)
        return math.max(0,w or 0)
    end
    local other=0
    for i=0,row.n-1 do
        local x=row.sockets[i]
        if x and i~=s.index and x.level>0 and x.kind~='curse' and x.kind~='extra_charge' then
            local near=math.abs(i-s.index)==1
            if boost and (k=='support_all' or near) and x.kind~='support_adjacent' and x.kind~='support_all' then
                other=other+math.min(3,x.kind=='stat_bonus' and cannon and 2.5 or worth(x,x.level)/900)
            elseif k=='stat_bonus' and (x.kind=='support_all' or (near and x.kind=='support_adjacent')) then
                other=other+math.min(1,x.level*0.14)
            end
        end
    end
    if boost then return delta*math.min(5,other*(cannon and 1.5 or 1)) end
    if k=='stat_bonus' then
        local _,st,ef=scope.item_worth(row.name,prof)
        local base=math.max(0,(st or 0)+(cannon and math.max(0,ef or 0) or 0))
        local factor=math.min(4,base/1350)*(1+math.min(0.65,other))
        return delta*factor
    end
    return math.max(0,worth(s,r+1)-worth(s,r))
end
local function choose(tool,hero,prof,v,state,paid,live)
    local rows=collect(hero,live)
    local best,score=nil,0
    for slot=0,5 do
        local row=rows and rows[slot]
        if row and row.name and not managed(row.name) then
            for j=0,row.n-1 do
                local s=row.sockets[j]
                if s then
                    local n=gain(tool,row,s,prof,v,state,paid)
                    if n>score then best,score=s,n end
                end
            end
        end
    end
    return best,math.floor(score)
end
local function new_choice(tool,hero,paid,live)
    local v=B.stats_view()
    local prof=hero_profile(v)
    return choose(tool,hero,prof,v,inventory_state(prof,v),paid,live)
end
local function carried(hero,tool)
    for i=0,8 do
        local it=NPC.GetItemByIndex(hero,i)
        if it and Ability.GetName(it)==tool then return it,i end
    end
end
local function reset(hero)
    if B.tool_owner~=hero or B.tool_visit~=buyer.visit then
        B.tool_owner,B.tool_visit,B.tool_tries,B.tool_paid=hero,buyer.visit,{},{}
        B.tool_check_at=nil
    end
end
local function quote(tool,price,prof,v,state,send)
    local hero=Heroes.GetLocal()
    if not (managed(tool) and hero and price and price>0 and price<math.huge) then return 0 end
    reset(hero)
    if buyer.tool_job or buyer.pending_tool or B.tool_paid[tool] or carried(hero,tool) then return 0 end
    local target,value
    if send then target,value=new_choice(tool,hero,true,false)
    else target,value=choose(tool,hero,prof,v,state,true,false) end
    if not target or value<price then return 0 end
    return value,target
end
function B.tool_quote(...)
    local ok,n,target=pcall(quote,...)
    if ok then return n,target end
    return 0
end
function B.begin_paid(job,t)
    job.managed,job.hero,job.visit,job.paid=true,Heroes.GetLocal(),buyer.visit,true
    job.expect=buyer.pending_target
    buyer.pending_target=nil
    reset(job.hero)
    B.tool_paid[job.tool]=true
    job.next=t+0.15
end

local function label(tool) return tool==clean and '净化' or '升级' end
local function usable(it,hero)
    local flags=Ability.GetBehavior(it,false)
    return type(flags)=='number' and (flags & 31)==4 and Ability.IsCastable(it,NPC.GetMana(hero))
end
local function cast(job,t,it,slot)
    if not it or slot==nil or slot>5 or B.tool_tries[it] or grid_open() or not usable(it,job.hero) then return false end
    if NPC.GetItemByIndex(job.hero,slot)~=it or Ability.GetName(it)~=job.tool then return false end
    B.tool_tries[it]=true
    job.handle,job.slot,job.sent,job.next=it,slot,t,t+0.2
    job.until_t=t+3.6
    buyer.tool_job=job
    local ok,res=pcall(Ability.CastNoTarget,it,false,false,true,'dc_held_tool')
    if not ok or res==false then
        buyer.tool_job=nil;Log.Write('[强化] '..label(job.tool)..'工具未发出');return false
    end
    Log.Write('[强化] 已请求使用'..label(job.tool)..'工具，等待对应提示')
    return true
end
local function held(t,hero)
    local shared=use('assets.dc_shared')
    if not (shared and shared.in_airlock and B.tool_step and B.same_scroll) or not buyer.visit or buyer.tool_job
        or buyer.pending_tool or B.pending_swap or B.retire_pending or grid_open() then return false end
    reset(hero)
    if t<(B.tool_check_at or 0) then return false end
    B.tool_check_at=t+0.55
    for slot=0,5 do
        local it=NPC.GetItemByIndex(hero,slot)
        local tool=it and Ability.GetName(it)
        if managed(tool) and not B.tool_tries[it] and usable(it,hero) then
            local target=new_choice(tool,hero,false,false)
            if target then
                local job={managed=true,hero=hero,visit=buyer.visit,tool=tool,expect=target,started=t}
                return cast(job,t,it,slot)
            end
        end
    end
    return false
end
function B.held_upgrade(t,hero)
    local ok,active=pcall(held,t,hero)
    if not ok then B.tool_check_at=t+2 end
    return ok and active or false
end
local function receipt(job)
    local x=job.expect
    local rows=main_slots(job.hero)
    local row=rows and rows[x.slot]
    if not (row and row.host==x.host and row.key==x.key and row.name==x.name and x.index<row.n) then return end
    if job.tool==clean then
        if row.ids[x.index]~=nil or row.raw[x.index]~=nil then return end
        local view=read_grid(true)
        for _,c in ipairs(view and view.cells or {}) do
            if c.slot==x.slot then
                for _,s in ipairs(c.sockets or {}) do
                    if s.index==x.index and s.empty then return '邪异孔已清空' end
                end
            end
        end
    else
        local snapshot=collect(job.hero,false)
        local r=snapshot and snapshot[x.slot]
        local y=r and r.sockets[x.index]
        if y and y.host==x.host and y.key==x.key and y.id==x.id and y.raw==x.raw and y.level>x.level then
            return '等级回读 '..x.level..'→'..y.level
        end
    end
end
function B.owned_step(job,t)
    local function finish(reason,close)
        buyer.tool_job=nil;shop.next=0;buyer.next=t+0.16
        Log.Write('[强化] '..label(job.tool)..' '..reason)
        if close and prompt(job.tool) then B.schedule_close_grid(t,0.12) end
    end
    local shared=use('assets.dc_shared')
    if not job.expect or t<job.started or buyer.visit~=job.visit or not selfplay_on() or not shop_open()
        or not (shared and shared.in_airlock) or (shared.shop_reviewing and shared.shop_reviewing())
        or job.hero~=Heroes.GetLocal() or not Entity.IsAlive(job.hero) or buyer.socket or buyer.active or B.pending_swap then
        return finish('已取消')
    end
    if t<(job.next or 0) then return end
    job.next=t+0.18
    if job.clicked then
        local message=receipt(job)
        if message then return finish(message,true) end
    end
    if t>job.until_t then return finish(job.clicked and '未见回执，不重试' or '未确认对应提示或目标',job.seen) end
    if job.clicked then return end
    if not grid_open() then
        job.stable=nil
        if job.paid and not job.sent and not job.seen and t-job.started>=0.6 then
            local it,slot=carried(job.hero,job.tool)
            if it and slot<=5 and same(job.expect,new_choice(job.tool,job.hero,true,false)) then cast(job,t,it,slot) end
        end
        return
    end
    if not prompt(job.tool) or t-(job.sent or job.started)<0.35 then job.stable=nil;return end
    job.seen=true
    if job.handle and (NPC.GetItemByIndex(job.hero,job.slot)~=job.handle or Ability.GetName(job.handle)~=job.tool) then return finish('工具已移动') end
    local x=new_choice(job.tool,job.hero,job.paid,true)
    if not same(job.expect,x) then return finish('目标已变化，跳过',true) end
    if not same(job.stable,x) then job.stable=x;return end
    job.clicked=true
    local ok,result=pcall(Engine.RunScript,B.CLICK_FILLED_JS,x.panel)
    if not ok or result==false then return finish('目标点击失败',true) end
    B.socket_changed_at,B.sockets_full_sig=t,nil
    Log.Write('[强化] 请求'..label(job.tool)..' '..x.raw..' 孔='..x.index..' 等级='..x.level)
end
end

function B.organize_shop(t,money,final)
    if not selfplay_on() or not shop_open() or not buyer.visit or not money or B.box_layout or B.box_recovery
        or buyer.active or buyer.gold or buyer.socket or buyer.tool_job or buyer.pending_tool or buyer.life_job
        or buyer.reroll_wait or B.close_grid_plan or B.pending_loose_move or grid_open() then return false end
    local hero=Heroes.GetLocal()
    if not hero or not Entity.IsAlive(hero) then return false end
    if B.sort_visit~=buyer.visit or B.sort_hero~=hero then
        B.sort_visit,B.sort_hero,B.sort_sends=buyer.visit,hero,0
        B._swap_skip_sig=nil
    end
    if B.pending_swap or (B.shop_swap_enabled() and ui.auto_swap:Get() and B.sort_sends<3 and t>=(buyer.next_swap_t or 0)) then
        local was=B.pending_swap
        B.try_swap_backpack(false,true)
        local now=B.pending_swap
        if now and now~=was then B.sort_sends=B.sort_sends+1 end
        if was or now then
            shop.next=0;buyer.next=t+0.12
            return true
        end
    end
    if B.retire_step(t,money,final) then return true end
    return B.held_upgrade(t,hero)
end

local function auto_buy()
	local t = os.clock()
	local work=B.shop_heartbeat(t)
	-- a bought augment or socket tool gets applied before the next purchase
	if buyer.socket and not buyer.socket.pending_sale then
	    B.dc_diag('PRIORITY','socket')
		local sh_s = use("assets.dc_shared")
		if sh_s then sh_s.shop_active_at = t end
		socket_step()
		return
	end
	if buyer.tool_job then
	    B.dc_diag('PRIORITY','tool_job')
		local sh_t = use("assets.dc_shared")
		if sh_t then sh_t.shop_active_at = t end
		if B.tool_step then B.tool_step() end
		return
	end
    if B.retire_pending and B.retire_step(t,gold(),false) then return end
	if buyer.done or t < buyer.next then return end

	local money = gold()
	-- A disappearing Currency panel returns zero with no source. This
	-- differs from a visible zero, especially after buying the last life.
	if money==0 and B.last_gold_src=="none" and (buyer.gold~=nil or buyer.reroll_wait) then
	    B.dc_diag('PRIORITY','missing_balance',money)
		buyer.missing_balance_since=buyer.missing_balance_since or t
		if t-buyer.missing_balance_since<2.8 then buyer.next=t+0.15;return end
		if buyer.socket and buyer.socket.pending_sale then buyer.socket=nil end
		buyer.gold,buyer.reroll_wait,buyer.craft_expect=nil,nil,nil
		buyer.pending_tool,buyer.pending_tool_aff=nil,nil
		finish_shopping("не удалось подтвердить остаток золота")
		return
	end
	buyer.missing_balance_since=nil
	if B.settle_life(t,money,work) then B.dc_diag('PRIORITY','settle_life',money);return end

	-- Evaluate pending shop reroll click
	if buyer.reroll_wait then
	    B.dc_diag('PRIORITY','reroll_wait',money)
		local rw = buyer.reroll_wait
		if not force_read_shop(t) then return end
		local cur_sig_shop = B.shop_signature()
		local sig_changed = cur_sig_shop ~= rw.sig
		if rw.free_left then
			-- Cards and the price label can update on different frames. Wait for
			-- the counter before permitting another click, even for identical stock.
			local sp=shop.specials or {}
			sig_changed=(sp.free_left and sp.free_left<rw.free_left)
				or (rw.free_left==1 and (sp.reroll or 0)>0)
		end
		local gold_dropped = money < rw.gold
            local paid=(rw.cost or 0)>0
            local confirmed=sig_changed and not paid
            if paid then
                confirmed=gold_dropped and (sig_changed or t>=rw.until_t)
                if confirmed and (not sig_changed or rw.gold-money~=rw.cost) then buyer.reroll_blocked=true end
            elseif gold_dropped then
                buyer.reroll_blocked=true
                Log.Write('[商店复核] 免费刷新期间余额下降，本次进店停止刷新')
            end
		if confirmed then
            B.end_roll('刷新已确认 商品变化='..tostring(sig_changed),money)
			local spent = math.max(0, rw.gold - money)
            if paid and spent>rw.cost then B.roll_overcharge(rw.budget_round,spent-rw.cost) end
            if paid and rw.budget_round==13 and buyer.roll_ledger and buyer.roll_ledger.n>3 then
                Log.Write(string.format('[终局加刷] 第%d/2次 实扣%d 余%d %s',buyer.roll_ledger.n-3,spent,money,
                    buyer.reroll_blocked and '异常，停止刷新并复核商品' or '重新评估购买队列'))
            end
			if (rw.cost or 0) == 0 and spent == 0 then
				buyer.free_rerolls = (buyer.free_rerolls or 0) + 1
				Log.Write(string.format("[Build] Бесплатный реролл лавки #%d (осталось %d)", buyer.free_rerolls, math.floor(money)))
			else
				buyer.rerolls = (buyer.rerolls or 0) + 1
				buyer.reroll_spent = (buyer.reroll_spent or 0) + spent
				B.shop_rerolls_done = buyer.rerolls
				Log.Write(string.format("[Build] Реролл лавки #%d за %d (осталось %d)", buyer.rerolls, math.floor(spent), math.floor(money)))
			end
			buyer.reroll_wait = nil
			buyer.gold, buyer.expect_cost, buyer.shop_sig = nil, nil, nil
			buyer.skip = {}
			buyer.pin_tries = {}
			buyer.misses = 0
			buyer.plan_logged = false
			buyer.next = t + 0.35
			return
		elseif t < rw.until_t then
			buyer.next = t + 0.30
			return
		else
            B.end_roll('刷新未确认 商品变化='..tostring(sig_changed),money)
			buyer.reroll_wait = nil
			buyer.reroll_blocked = true
			Log.Write("[Build] Реролл лавки не обновил товары — завершаем визит")
		end
	end

	-- Evaluate outcome of previous purchase packet (including 0g free inventory combines where gold doesn't drop!)
	if buyer.gold ~= nil then
	    B.dc_diag('PRIORITY','purchase_pending',money)
		local receipt=B.craft_receipt(buyer.craft_expect,t,money) or B.part_receipt(buyer.active,t,money)
		local order=buyer.socket
		if order and order.pending_sale then
		    -- Don't advance to socket placement (or retry delivery) on gold alone.
		    local cur,_,loose=affix_set()
		    local id=B.scroll_receipt(order.before,cur,order.aug,loose)
		    local debit=math.max(0,buyer.gold-money)
		    if t<order.until_t and (not id or debit==0) then
		        buyer.next=t+0.12
		        return
		    end
		    if not id then
		        local same=order.quote and order.quote>0 and math.abs(debit-order.quote)<=2
		        if same then B.reserve_suspect(order.round,debit) end
		        if debit>0 then buyer.reroll_blocked=true end
		        Log.Write(string.format('[卷轴回执] %s 未确认，扣款%d 预期%s 刷新报价%s，本批不重发',
		            tostring(buyer.key),math.floor(debit),tostring(buyer.expect_cost),tostring(order.quote)))
		        B.end_note(buyer.key,'卷轴交付未确认，扣款'..math.floor(debit))
		        buyer.socket,buyer.gold,buyer.expect_cost,buyer.shop_sig=nil,nil,nil,nil
		        buyer.way,buyer.plan_logged=1,false
		        shop.next,buyer.next=0,t+0.45
		        if work then work.money=money end
		        return
		    end
		    order.pending_sale,order.id,order.until_t=nil,id,t+2.8
		    receipt=debit>0 and 'delivered' or 'inventory'
		    Log.Write(string.format('[卷轴回执] %s 到账#%s 扣款%d',tostring(buyer.key),tostring(id),math.floor(debit)))
		end
		if receipt=="wait" then return end
		if money < buyer.gold or receipt=="delivered" or receipt=="inventory" then
			local spent = math.max(0, buyer.gold - money)
			local ce = buyer.craft_expect
			buyer.craft_expect = nil
			if ce then
				local price_ok = ((ce.price or 0) == 0 and spent == 0)
					or ((ce.price or 0) > 0 and math.abs(spent - ce.price) <= math.max(80, ce.price * 0.25))
                if receipt=="unverified" or not price_ok then
                Log.Write('[商店合成] 扣款或交付异常，隔离该配方：'..tostring(ce.item)..' 实付='..spent..' 预计='..tostring(ce.price))
                buyer.skip[ce.key or buyer.key or '?'] = true
                B.end_bad_recipe(ce.item,'回执不符')
					buyer.misses, buyer.way, buyer.gold = 0, 1, nil
                shop.next,shop.batch = 0,nil
					buyer.next = t + 0.50
					return
				end
			end
            local rr_c = shop.specials and (shop.specials.reroll or shop.specials.reroll_cost)
			local exp_c = buyer.expect_cost or (buyer.active and (buyer.active.cost or buyer.active.price))
			local shop_rerolled = false
			if not ce and not order and rr_c and rr_c > 0 and math.abs(spent - rr_c) <= 2 then
				if not exp_c or math.abs(spent - exp_c) >= 20 then
					shop_rerolled = true
				elseif buyer.shop_sig then
					if not force_read_shop(t) then return end
					if B.shop_signature() ~= buyer.shop_sig then shop_rerolled = true end
				end
			end
			if shop_rerolled then
				B.reserve_suspect(B.current_round(),spent)
				Log.Write(string.format('[商店回执] %s 扣款%d与刷新报价%d相符，复核商品',
				    tostring(buyer.last_part_name or buyer.key or '?'),math.floor(spent),math.floor(rr_c)))
				buyer.pending_tool, buyer.pending_tool_aff = nil, nil
				buyer.misses, buyer.way, buyer.gold, buyer.expect_cost, buyer.shop_sig = 0, 1, nil, nil, nil
				shop.next = 0
				buyer.next = t + 0.45
				return
			end
        B.end_receipt(ce and ce.item or buyer.last_part_name or buyer.key,spent)
        B.end_paid(buyer.active,spent)
			if work then
				work.money=money
				work.gear=true
			end
			if not buyer.active and buyer.key and ((buyer.final and buyer.last_kind == "scroll")
				or (buyer.last_kind=="offer" and B.is_final_shop())) then
				buyer.skip[buyer.key] = true
			end
			if buyer.last_mode then B.preferred_buy_way = buyer.last_mode end
			local buy_msg = string.format("[Build] Куплено %s за %d (осталось %d%s)",
				buyer.last_part_name or buyer.key or "?", math.floor(spent), math.floor(money),
				buyer.active and buyer.active.partial and ", часть" or "")
			if receipt=="inventory" then
				buy_msg=string.format("[Build] %s уже в инвентаре, жду обновления баланса",buyer.last_part_name or buyer.key or "?")
			elseif exp_c and math.abs(spent-exp_c)>2 then
				buy_msg=string.format("[Build] После запроса %s баланс изменился на %d, ожидалось %d, осталось %d",
					buyer.last_part_name or buyer.key or "?",math.floor(spent),math.floor(exp_c),math.floor(money))
			end
			Log.Write(buy_msg)
			local sh_bb = use("assets.dc_shared")
			if sh_bb and sh_bb.push_log then sh_bb.push_log(buy_msg) end
			buyer.misses, buyer.way = 0, 1
			buyer.gold, buyer.expect_cost, buyer.shop_sig = nil, nil, nil
			if buyer.pending_tool then
				buyer.tool_job = {
					tool = buyer.pending_tool,
					started = t,
					until_t = t + 4.8,
					clicked = false,
					before_aff = buyer.pending_tool_aff or affix_set(),
                }
                if B.managed_tool(buyer.pending_tool) then B.begin_paid(buyer.tool_job,t) end
				buyer.pending_tool, buyer.pending_tool_aff = nil, nil
			end
			if buyer.last_part_name == "item_aghanims_shard" then
				B.shard_bought_at = t
				if buyer.key then buyer.skip[buyer.key] = true end
				buyer.plan_logged = false
			end
			if buyer.active then
				buyer.active.wait_ui_until = t + 1.8
				buyer.active.last_spent_at = t
				buyer.active.sig_after = B.inv_signature()
				if buyer.active.partial then
					if receipt=="inventory" or not exp_c or math.abs(spent-exp_c)<=2 then
						B.part_paid(buyer.active,t)
					end
					buyer.active = nil
				end
			end
			-- The next decision reads the settled inventory and offers. A
			-- second simulation here would only see the purchase animation.
			buyer.next = t + (receipt=="inventory" and 0.62 or 0.30)
			return
		else
			buyer.misses = buyer.misses + 1
			buyer.way = buyer.way + 1
			buyer.gold = nil
    if buyer.craft_expect and buyer.way>4 then B.end_bad_recipe(buyer.craft_expect.item,'重试耗尽') end
			buyer.craft_expect = nil
			local max_way = buyer.active and 4 or (buyer.last_kind == "craft" and 4 or 2)
			if buyer.way > max_way then
				buyer.pending_tool,buyer.pending_tool_aff=nil,nil
				local pinfo = buyer.last_part_name and string.format(" (id=%s, free=%d)", tostring(ITEM_IDS[buyer.last_part_name]), B.free_total_slots()) or ""
				Log.Write("[Build] Не удалось купить " .. tostring(buyer.last_part_name or buyer.key) .. pinfo .. ", пропуск")
				if buyer.active and buyer.active.partial and buyer.active.last_part_idx ~= nil then
					buyer.skip[(buyer.key or "?") .. ":p" .. tostring(buyer.active.last_part_idx)] = true
				else
					buyer.skip[buyer.key or "?"] = true
				end
				buyer.way = 1
				buyer.active = nil
			elseif buyer.active then
				-- Retry the exact same component using the next delivery method (net+affix / row JS / net no-affix / root JS)
				buyer.active.last_part_idx = nil
				buyer.active.wait_ui_until = 0
			end
		end
	end

	buyer.next = t + 0.70
	if buyer.misses >= 11 then
		finish_shopping("слишком много отказов")
		return
	end

	-- Atomic completion of a started multi-part card (never leave orphaned Staff/Helm behind!)
	if buyer.active then
	    B.dc_diag('PRIORITY','active_purchase',money)
		local act = buyer.active
		if not force_read_shop(t) then return end
		-- Done if owned count of finished item increased
		if B.count_owned(act.item) > act.before_count then
			Log.Write("[Build] Собрано полностью: " .. tostring(act.item))
			buyer.active,buyer.plan_logged = nil,false
			B.sockets_full_sig = nil
			buyer.next = t + 0.35
			return
		end
		if B.purchase_block(act.item,true) then
			buyer.active,buyer.plan_logged,buyer.next=nil,false,t+0.12
			Log.Write("[Build] Остановлена начатая сборка "..tostring(act.item).." (повторная проверка)")
			return
		end
		local offer = B.find_offer(act.slot, act.item)
		if act.manual_pin and offer and not B.keep_pin(offer) then
			buyer.active=nil
			return
		end
		if not offer then
			Log.Write("[Build] Карточка завершена/закрыта: " .. tostring(act.item))
			buyer.active = nil
			buyer.next = t + 0.35
			return
		end
		-- Wait briefly for UI to flip the just-bought row to OwnedItem so we never double-buy it
		if act.last_part_idx ~= nil and t < (act.wait_ui_until or 0) then
			for _, pt in ipairs(offer.parts or {}) do
				if pt.index == act.last_part_idx and not pt.owned then
					buyer.next = t + 0.25
					return
				end
			end
			act.last_part_idx = nil
		end
        if covered(offer) or (B.next_unowned_part(offer) and not B.end_order_check(offer,money))
			or (act.partial and not B.partial_useful(shop.strategy,offer,money,B.is_final_shop())) then
			buyer.active,buyer.plan_logged,buyer.next=nil,false,t+0.12
			return
		end
		local next_part = B.next_unowned_part(offer, act.last_part_idx, act.partial and money or nil)
		if not next_part then
			local still_missing = act.partial and B.next_unowned_part(offer, nil, nil) or nil
			if still_missing then
				-- Finished buying all affordable components of a partial craft (e.g. bought Ogre Axe for Sange):
				-- remember & pin the card immediately so it stays for the next backstage shop!
				buyer.crafted_items = buyer.crafted_items or {}
				buyer.crafted_items[act.item] = true
				if ui.auto_pin and ui.auto_pin:Get() and not offer.pinned and offer.slot ~= nil then
					if B.send_lock_item(offer.slot, offer.item, true) then
						offer.pinned = true
						buyer.pin_tries = buyer.pin_tries or {}
						buyer.pin_tries[string.format("slot:%d:%s:1", math.floor(offer.slot), offer.item)] = 1
						shop.next = 0
						buyer.pin_next = t + 0.45
						Log.Write(string.format("[Build] Куплена часть %s — закрепили карточку для докрафта (осталось %d)",
							(act.item or "?"):gsub("^item_", ""), math.floor(money)))
					end
				end
			elseif not act.partial then
				Log.Write("[Build] Все части куплены: " .. tostring(act.item))
			end
			buyer.active = nil
			buyer.next = t + 0.50
			return
		end
		if next_part.price and next_part.price > money then
			Log.Write(string.format("[Build] Не хватило золота дособрать %s (%s стоит %d, есть %d) — закрепляем",
				tostring(act.item), tostring(next_part.item), math.floor(next_part.price), math.floor(money)))
			buyer.crafted_items = buyer.crafted_items or {}
			buyer.crafted_items[act.item] = true
			if ui.auto_pin and ui.auto_pin:Get() and not offer.pinned and offer.slot ~= nil then
				if B.send_lock_item(offer.slot, offer.item, true) then
					offer.pinned = true
					buyer.pin_tries = buyer.pin_tries or {}
					buyer.pin_tries[string.format("slot:%d:%s:1", math.floor(offer.slot), offer.item)] = 1
					shop.next = 0
					buyer.pin_next = t + 0.45
				end
			end
			buyer.skip[pick_key(offer)] = true
			buyer.active = nil
			return
		end
		if t - act.started > 18 then
			Log.Write("[Build] Таймаут сборки карточки " .. tostring(act.item))
			buyer.skip[pick_key(offer)] = true
			buyer.active = nil
			return
		end
		buyer.key = pick_key(offer)
		buyer.last_part_name = next_part.item or ("part#" .. tostring(next_part.index))
		local ok_s, sent, mode = send_purchase(offer, buyer.way, money, next_part)
		if mode == "wait_lock" then return end
		if ok_s and sent then
			act.last_part_idx = type(sent) == "table" and sent.index or nil
			buyer.last_mode = mode
			buyer.gold = money
			buyer.expect_cost = next_part.price or 0
			buyer.shop_sig = B.shop_signature()
		else
			buyer.skip[buyer.key] = true
			buyer.active = nil
		end
		return
	end

	-- Fresh visit / next item from plan: wait up to 2 short beats if Panorama hasn't populated gold or shop cards yet
	if not buyer.plan_logged then
		local tries = buyer.zero_gold_tries or 0
		if tries < 2 and (money == 0 or #(shop.offers or {}) == 0) then
			scope.cached["Currency"], scope.cached["ShopFrame"], scope.cached["BasicItemsContainer"] = nil, nil, nil
			if not force_read_shop(t) then return end
			money = gold()
			if money == 0 or #(shop.offers or {}) == 0 then
				buyer.zero_gold_tries = tries + 1
				buyer.next = t + 0.55
				return
			end
		end
	end
	if not force_read_shop(t) then return end
	money = shop.money or gold()
	if work then work.planned,work.money=true,money end
	log_shop_plan(money)

	local cur_sig = B.socket_signature()
	local final_s = B.is_final_shop()
    B.end_track(money)
    if final_s then B.end_roll('检查购买队列',money) end
	if B.reserve_paid_part(t,money,final_s) then B.dc_diag('PRIORITY','reserve_paid_part',money);return end
	if final_s and buyer.final and (buyer.final.pending or buyer.final.bought) then
		if scope.final_shop.step(t,money,pick_key) then B.dc_diag('PRIORITY','final_shop_pending',money);return end
		buyer.final.bought = nil
	end
	local sh_act = use("assets.dc_shared")
	if sh_act and sh_act.chest_before_shop and sh_act.chest_before_shop() then
	    B.dc_diag('PRIORITY','chest_first',money)
		buyer.next=t+0.20
		return
	end
	local life = shop.specials and shop.specials.life
	local life_key = life and pick_key(life) or "life:0"
	local want_life_prio, life_why = B.want_life_priority(life)
	local want_max_life = want_life_prio and not buyer.life_blocked and not buyer.skip[life_key]
		and B.spend_allowed(shop.strategy,life,money,life and life.price)
    local pick,waiting=B.end_follow(t,money,final_s)
    if waiting then return end
    if not pick and B.endshop.ticket and not buyer.active then
        local q=B.endshop.ticket
        if q.retry and q.retry<4 and t<=q.expires and q.mode=='swap' then
            local o=B.find_offer(q.slot,q.id)
            if o and o.observed_pin and o.pinned and math.max(o.parts_sum or 0,o.cost or 0)<=q.limit then pick=o end
        end
        if not pick then B.endshop.ticket=nil end
    end
	-- The reserve may defer a spare life, never the first or a pre-boss life.
	-- Only the current offer can authorize a life purchase, including retries.
	-- The plan may predate a purchase, a teammate reward or a slider change.
	if not pick and want_life_prio and not buyer.life_blocked and not buyer.skip[life_key] and money>=life.price then
		local check={}
		B.read_lives(check,true)
		local fresh=check.life
		if fresh then
			fresh.filled=math.max(fresh.filled,life.filled)
			life=fresh
		end
		want_max_life,life_why=B.want_life_priority(fresh)
		if want_max_life then want_max_life=B.spend_allowed(shop.strategy,fresh,money,fresh.price) end
	end
	if not pick and want_max_life and money>=life.price then
		pick = life
		if sh_act and sh_act.think_log then
			sh_act.think_log("BUILD", "life:" .. tostring(life_why),
				string.format("Покупаю жизнь (%dg, золото=%dg, режим=%s)", math.floor(life.price or 0), math.floor(money), tostring(life_why)), 2.0)
		end
	end
	if not pick then
		local save
		pick,save=B.manual_choice(money,final_s)
		if save then
			-- Saving for a manual target blocks spending but must not lose available upgrades.
			if B.manage_pins(money,save) then
			    B.dc_diag('PRIORITY','pin_manual_target',money)
				if sh_act then sh_act.shop_active_at = t end
				buyer.next = t + 0.45
				return
			end
			if not want_max_life and B.pinned_start(save,money,math.max(save.cost or 0,save.parts_sum or 0),B.owned_cap_count(shop.state),B.free_total_slots()) then
				pick={}
				for key,val in pairs(save) do pick[key]=val end
				pick.kind="part"
			else
				B.dc_diag('PRIORITY','saving_manual',money,save.item)
				finish_shopping("копим на закреплённый вручную "..save.item)
				return
			end
		end
	end
	if not pick then
		for _, projected in ipairs(shop.picked or {}) do
			local p=projected.live or projected
			local k = pick_key(p)
			if (not projected.live or (p.gain or 0)>0) and p.kind~="life" and B.spend_allowed(shop.strategy,p,money)
				and (p.kind~="part" or (B.partial_useful(shop.strategy,p,money,final_s) and B.can_reserve_part(p,shop.offers,final_s))) and not p.defer and not B.purchase_block(p.item) and not buyer.skip[k] and not (final_s and p.kind == "scroll") then
				if p.kind == "craft" and (p.cost or 0) <= money then
                if not B.end_recipe(p,money) then
						buyer.skip[k] = true
					else
						-- Ready "CRAFTABLE FROM INVENTORY" recipe combines owned components and FREES slots (works even at 9/9!)
						pick = p
						break
					end
				elseif p.kind == "scroll" and B.sockets_full_sig and B.sockets_full_sig == cur_sig then
					buyer.skip[k] = true
					Log.Write("[Build] Пропуск свитка (нет пустых сокетов)")
				elseif p.parts and p.slot ~= nil then
					local need_gold = math.max(p.cost or 0, p.parts_sum or 0)
					local buyable, why_no = B.all_parts_buyable(p)
					local fits, free_tot
					if p.kind == "part" then
						free_tot = B.free_total_slots()
						fits = free_tot >= 1
					else
						fits, free_tot = B.slots_can_fit(p)
					end
					local owned_all = math.max(B.card_part_counts(p), B.effective_owned_parts(p, shop.counts))
					local has_pair = B.owned_pair_upgrade(p.item, shop.counts or {}, shop.view) ~= nil
					local active_free = (shop.state and shop.state.free) or 0
					local cap_ok = (final_s and p.kind == "part" and active_free >= 1)
						or B.cap_allows(p.item, owned_all, shop.state, p.is_core, p.cost, has_pair, p.pinned, shop.view)
					if not cap_ok then
                    B.end_note(p.item,'达到装备上限，另评换装')
						Log.Write(string.format("[Build] Пропуск %s: лимит предметов (%d/%d, только апгрейды)",
							tostring(p.item):gsub("^item_", ""), math.floor(B.owned_cap_count(shop.state)), math.floor(B.max_items_cap())))
					elseif not buyable then
						buyer.skip[k] = true
						Log.Write("[Build] Пропуск " .. tostring(p.item) .. ": " .. tostring(why_no))
					elseif money < need_gold then
						buyer.skip[k] = true
					elseif not fits then
                    B.end_note(p.item,'缺格，另评换装')
						Log.Write(string.format("[Build] Пропуск %s: мало слотов (свободно %d)", tostring(p.item), math.floor(free_tot or 0)))
					else
						pick = p
						break
					end
				elseif (p.cost or 0) <= money then
					local is_equip_lto = p.kind == "offer" and p.item
						and p.item ~= "item_aghanims_shard"
						and not p.item:find("^item_dark_carnival_relic_")
						and not TOOL_GOLD[p.item]
					local lto_pair = is_equip_lto and B.owned_pair_upgrade(p.item, shop.counts or {}, shop.view) ~= nil
					if is_equip_lto and not B.cap_allows(p.item, 0, shop.state, p.is_core, p.cost, lto_pair, false, shop.view) then
						buyer.skip[k] = true
						Log.Write(string.format("[Build] Пропуск LTO %s: лимит предметов (%d/%d, только апгрейды)",
							tostring(p.item):gsub("^item_", ""), math.floor(B.owned_cap_count(shop.state)), math.floor(B.max_items_cap())))
					elseif is_equip_lto and B.free_total_slots() < 1 then
						buyer.skip[k] = true
						Log.Write("[Build] Пропуск LTO " .. tostring(p.item) .. ": нет свободных слотов (9/9)")
					else
						pick = p
						break
					end
				end
			end
		end
	end

	-- Fallback: if plan_shop skipped a card we explicitly pinned or already started crafting (e.g. tight 5/6 slot_tax),
	-- buy it directly once we have the gold instead of rerolling around our own pinned item!
	if not pick then
		local best_pin, best_pm
		for _, o in ipairs(shop.offers or {}) do
			local k = pick_key(o)
			if not o.defer and o.item and o.parts and o.slot ~= nil and not buyer.skip[k] and B.plan_allows(shop.strategy,o) and not B.purchase_block(o.item) and not B.NEVER_BUY[o.item] and not already_owned(o) then
				local owned_all, owned_real = B.card_part_counts(o)
				local eff_owned = math.max(owned_all, B.effective_owned_parts(o, shop.counts))
				local started = owned_real > 0 or (buyer.crafted_items and buyer.crafted_items[o.item] == true)
				local curse_bad = (o.aug_fit == "curse") and not o.is_core
				if (o.pinned or started) and not B.route_blocked(shop.strategy,o,shop.counts) and not curse_bad and ((o.mult or 0) >= ((final_s and started) and 0.60 or 0.80) or o.is_ach_relic or o.is_ach_relic_part) then
					local need_gold = math.max(o.cost or 0, o.parts_sum or 0)
					local has_pair = B.owned_pair_upgrade(o.item, shop.counts or {}, shop.view) ~= nil
					if need_gold > 0 and money >= need_gold and B.spend_allowed(shop.strategy,o,money,need_gold)
						and B.cap_allows(o.item, eff_owned, shop.state, o.is_core, o.cost, has_pair, o.pinned)
						and B.all_parts_buyable(o) and B.slots_can_fit(o) then
						local pm = B.meta_grade(shop.strategy,o)*5 + (started and 2.0 or 0) + (o.is_core and 1.0 or 0) + (o.mult or 0)
						if not best_pin or pm > best_pm then best_pin, best_pm = o, pm end
					end
				end
			end
		end
		if best_pin then
			pick = best_pin
			Log.Write(string.format("[Build] Покупаем закреплённый/начатый %s за %dg (items=%d/%d)",
				(pick.item or "?"):gsub("^item_", ""), math.floor(pick.cost or 0),
				math.floor(B.owned_cap_count(shop.state)), math.floor(B.max_items_cap())))
		end
	end
    if not pick then pick=B.end_craft(money,final_s) end
    if not pick and final_s then pick=B.end_fill(money,t) end
	-- Save for an unaffordable life ONLY when lives policy actually wants one, truly on last life (0-1 hearts),
	-- NOT in the final pre-boss shop, and within <=1000g (>=75% already in hand).
	local last_life = want_max_life and life and (life.filled or 0) <= 1
	local saving_last_life = (not final_s) and last_life and life.price and money < life.price
		and money >= life.price * 0.75 and (life.price - money) <= 1000
    if not saving_last_life and not (pick and pick.kind=='life') and B.organize_shop(t,money,final_s) then return end
    if pick then B.end_roll('执行计划后复评',money,pick) end
	if pick and pick.scroll_check and buyer.scroll_check~=pick.scroll_check then
		buyer.scroll_check=pick.scroll_check
		Log.Write("[Build] Сравнение примочки и сборки (цена/польза) "..pick.scroll_check.." выбор="..(pick.item or pick.kind))
	end
	if pick and not B.endshop.ticket and saving_last_life and pick.kind ~= "life" and pick.kind ~= "craft" then
		if B.manage_pins(money) then
		    B.dc_diag('PRIORITY','pin_save_life',money)
			if sh_act then sh_act.shop_active_at = t end
			buyer.next = t + 0.45
			return
		end
		B.dc_diag('PRIORITY','saving_last_life',money)
		finish_shopping(string.format("копим %d/%d на последнюю жизнь", math.floor(money), math.floor(life.price)))
		return
	end

	if not pick then
		if not final_s and not saving_last_life and B.last_shop_check(t,money,false) then B.dc_diag('PRIORITY','last_shop_check',money);return end
		-- Late-game 6/6 weak-slot swap (e.g. 27k gold stuck with orphaned raw components like Blade of Alacrity / Talisman of Evasion)
		if not saving_last_life and B.try_swap_weak_slot and B.try_swap_weak_slot(money, final_s, t) then
		    B.dc_diag('PRIORITY','swap_weak_slot',money)
			if sh_act then sh_act.shop_active_at = t end
			buyer.next = t + 0.65
			return
		end
		-- Try step-by-step partial crafting of an unaffordable core/build card BEFORE rerolling or leaving!
		if not saving_last_life then
			local p_offer, p_part = B.pick_partial_craft(money)
			if p_offer and p_part then
				local pk = pick_key(p_offer)
				if pk ~= buyer.key then buyer.way = 1 end
				buyer.key = pk
				buyer.active = {
					item = p_offer.item,
					slot = p_offer.slot,
					started = t,
					before_count = B.count_owned(p_offer.item),
					last_part_idx = nil,
					wait_ui_until = 0,
					partial = true, was_pinned = p_offer.pinned,
				}
				buyer.last_part_name = p_part.item or ("part#" .. tostring(p_part.index))
				Log.Write(string.format("[Build] Пошаговый крафт %s: берём %s (%d/%d)",
					(p_offer.item or "?"):gsub("^item_", ""),
					(buyer.last_part_name):gsub("^item_", ""),
					math.floor(p_part.price or 0), math.floor(money)))
				local ok_s, sent, mode = send_purchase(p_offer, buyer.way, money, p_part)
				if mode == "wait_lock" then buyer.active = nil; return end
				if ok_s and sent then
					if sh_act then sh_act.shop_active_at = t end
					buyer.active.last_part_idx = type(sent) == "table" and sent.index or nil
					buyer.last_mode = mode
					buyer.gold = money
					buyer.expect_cost = p_part.price or 0
					buyer.shop_sig = B.shop_signature()
					B.dc_diag('PRIORITY','partial_purchase',money,p_part.item,p_part.price)
					return
				else
					buyer.skip[pk .. ":p" .. tostring(p_part.index)] = true
					buyer.active = nil
				end
			end
		end

		if final_s then
			local busy
			busy, pick = scope.final_shop.step(t, money, pick_key)
			if busy then B.dc_diag('PRIORITY','final_shop_busy',money);return end
			if not pick then pick = scope.final_shop.souvenir(money,pick_key) end
		end
	end
	if not pick or B.search_before_purchase(pick,money) then
		-- Manage Pin/Lock toggles BEFORE rerolling or exiting so partially crafted / save_target cards survive!
		if B.manage_pins(money) then
		    B.dc_diag('PRIORITY','manage_pins',money)
			if sh_act then sh_act.shop_active_at = t end
			buyer.next = t + 0.45
			return
		end

		if pick then B.dc_diag('PRIORITY','normal_pick',money,pick.item,pick.kind) elseif final_s then B.dc_diag('PRIORITY','final_shop',money) end
		if not pick and not final_s and B.dc_refresh_start(t,money) then return end
		local do_reroll, rcost = B.can_reroll(money, life, want_max_life)
    B.end_roll(do_reroll and '允许刷新' or (buyer.reroll_blocked and '上次刷新异常' or '不符合原有刷新条件'),money,pick)
		if do_reroll and (not pick or rcost==0) then
			local sig_before = B.shop_signature()
			if B.trigger_reroll(1,rcost) then
				if pick then Log.Write("[Build] Бесплатная замена перед покупкой альтернативы "..pick.item) end
				if sh_act then
					sh_act.shop_active_at = t
					if sh_act.think_log then
						sh_act.think_log("BUILD", "reroll:" .. tostring(math.floor(money)),
							string.format("Реролл лавки (цена=%dg, золото=%dg)", math.floor(rcost or 0), math.floor(money)), 1.5)
					end
				end
				buyer.gold, buyer.expect_cost, buyer.shop_sig = nil, nil, nil
				buyer.reroll_wait = {
					sig = sig_before,
					gold = money,
					cost = rcost,
                    budget_round = rcost>0 and B.current_round() or nil,
					final = final_s,
					free_left = shop.specials.free_left,
					way = 1,
					until_t = t + 1.15,
				}
				buyer.next = t + 0.70
				return
			else
				buyer.reroll_blocked = true
				Log.Write("[Build] Замена отменена при повторной проверке кнопки или отказе интерфейса")
			end
		end
	end
	if not pick then
		if final_s and B.last_shop_check(t,money,true) then return end
		local why = shop.save_target
			and string.format("копим на %s (%d%s)", (shop.save_target.item or "?"):gsub("^item_", ""),
				math.floor(shop.save_target.cost or 0), shop.save_target.pinned and ", закреплён" or "")
			or (final_s and "финальный закуп завершён" or "нет выгодных покупок")
		finish_shopping(why)
		return
	end

	if sh_act then sh_act.shop_active_at = t end

	local key = pick_key(pick)
	if key ~= buyer.key then buyer.way = 1 end
	buyer.key = key
	if pick.parts and pick.slot ~= nil then
		local is_part_step = (pick.kind == "part")
		buyer.active = {
			item = pick.item,
			slot = pick.slot,
			started = t,
			before_count = B.count_owned(pick.item),
			last_part_idx = nil,
			wait_ui_until = 0,
			partial = is_part_step, was_pinned = pick.pinned,
			manual_pin = B.keep_pin(pick),
            end_order = B.endshop.ticket and B.endshop.ticket.id==pick.item and B.endshop.ticket.slot==pick.slot and B.endshop.ticket or nil,
		}
		local first_part = B.next_unowned_part(pick, nil, is_part_step and money or nil)
		buyer.last_part_name = first_part and (first_part.item or ("part#" .. tostring(first_part.index))) or pick.item
		local ok_s, sent, mode = send_purchase(pick, buyer.way, money, first_part)
        if mode == 'wait_lock' then
            local q=buyer.active.end_order
            if q then q.retry=(q.retry or 0)+1;if q.retry>=4 then buyer.skip[key]=true end end
            buyer.active=nil;return
        end
		if ok_s and sent then
			if sh_act and sh_act.think_log then
				sh_act.think_log("BUILD", "buy:" .. tostring(buyer.last_part_name),
					string.format("Покупаю %s (для %s, цена=%dg, золото=%dg, тег=%s)",
						tostring(buyer.last_part_name or "?"):gsub("^item_", ""),
						tostring(pick.item or "?"):gsub("^item_", ""),
						math.floor((first_part and first_part.price) or pick.cost or 0),
						math.floor(money), tostring(pick.tag or pick.kind or "")), 1.0)
			end
			buyer.active.last_part_idx = type(sent) == "table" and sent.index or nil
			buyer.last_mode = mode
			buyer.gold = money
			buyer.expect_cost = first_part and first_part.price or pick.cost or pick.price or 0
			buyer.shop_sig = B.shop_signature()
		else
            if buyer.active.end_order then Log.Write('[商店复核] 发单拒绝 '..key..'，本轮不再卖装') end
			Log.Write("[Build] Невозможно купить " .. key)
			buyer.skip[key] = true
			buyer.active = nil
		end
	else
		buyer.last_kind = pick.kind
		buyer.last_part_name = (pick.kind == "life" and (pick.tag or "life")) or pick.item or (pick.aug and pick.aug.ability) or pick.kind
		if pick.kind == "craft" then
			buyer.craft_expect = {
				key = key,
				item = pick.item,
				unknown = pick.unknown_craft == true,
				before = pick.item and B.count_owned(pick.item) or 0,
				sig = pick.unknown_craft and B.craft_signature() or nil,
				sent = t,
				price = pick.cost or pick.price or 0,
			}
		else
			buyer.craft_expect = nil
		end
		local ok_s, _, mode = send_purchase(pick, buyer.way, money)
		if mode == "wait_lock" then buyer.craft_expect=nil;return end
		if ok_s then
			if pick.kind=="life" then
				buyer.life_job={sent=t,visit=buyer.visit,filled=pick.filled,before=money,price=pick.price}
			end
			if pick.kind=='scroll' then buyer.skip[key]=true end
			buyer.gold = money
			buyer.expect_cost = pick.cost or pick.price or 0
			buyer.shop_sig = B.shop_signature()
		else
			Log.Write("[Build] Невозможно купить " .. key)
			buyer.skip[key] = true
        if pick.kind=='craft' then B.end_bad_recipe(pick.item,'未能发单') end
			buyer.craft_expect = nil
		end
	end
end

scope.affix_set = affix_set
scope.buyer = buyer
scope.net = net
scope.selfplay_on = selfplay_on
scope.socket_step = socket_step
scope.auto_buy = auto_buy
end
