return function(scope)
local B, buyer, shop = scope.B, scope.buyer, scope.shop
local F = {}
	-- Keep failed destinations through a brief reopen of the same shop.
	local retry
scope.final_shop = F

-- The normal queue waits for the shop to close. In the last shop use direct
-- placement only. Closing the inventory grid here can dismiss the whole shop.
local function allowed(name, hk, known)
	local n = name:gsub("^item_dark_carnival_affix_", "")
	if B.block_auto_affix(n) then return false end
	if B.augment_relic(n) then return known end
	return (hk ~= "" and n:sub(1,#hk+1) == hk.."_") or n:match("^item_")
		or n:match("^support_") or n:match("^event_npc_")
end

local function wake(t)
	local sh = scope.use("assets.dc_shared")
	if sh then sh.shop_active_at = t end
	buyer.next = t+0.18
	return true
end

-- The final shop has no next-round savings target. Keep enough to buy
-- a scroll or a souvenir after rolling, including discounted offers.
function F.roll_budget(money,cost)
	if not money or not cost or cost<0 or cost>money then return false,nil end
	local sp=shop.specials or {}
	local sockets=shop.state and (shop.state.empty_sockets or 0)>0
	local floor
	local function consider(p)
		local price=p.price or p.cost
		if price and price>0 and not p.is_curse and (not floor or price<floor) then floor=price end
	end
	if sockets then for _,p in ipairs(sp.scrolls or {}) do consider(p) end end
	for _,p in ipairs(sp.offers or {}) do
		if p.item and p.item:match("^item_dark_carnival_relic_") then consider(p) end
	end
	if money-cost<(floor or 400) then return false,nil end
	if cost==0 then return (buyer.free_rerolls or 0)<6,0 end
	return (buyer.rerolls or 0)<5,cost
end

-- ZH: after normal purchases and useful scrolls, spend surplus even with no sockets.
-- Use the real (not simulated) relic set and the existing hero/affix exclusions.
function F.souvenir(money,key)
	local best,score
	for _,p in ipairs((shop.specials and shop.specials.offers) or {}) do
		local id=p.item and p.item:match("^item_dark_carnival_relic_(.+)$")
		local cost=p.price or p.cost
		if id and p.kind=="offer" and p.index~=nil and p.worth and cost and cost>0 and cost<=money
			and not p.is_curse and not buyer.skip[key(p)] and not B.NEVER_BUY[p.item]
			and not B.purchase_block(p.item) and B.plan_allows(shop.strategy,p)
			and not B.route_blocked(shop.strategy,p,shop.counts,false)
			and B.souvenir_fit(id,shop.prof)>0 then
			local value=p.worth(shop.state)
			if value and value>0 and (not best or value>score or (value==score and cost<best.cost)) then
				p.cost=cost
				best,score=p,value
			end
		end
	end
	return best
end

-- Returns busy while waiting for one placement, otherwise an affordable scroll
-- (if any). Never buy an augment without a matching empty equipped socket.
function F.step(t, money, key)
	local hero = Heroes.GetLocal()
	if not hero or not Entity.IsAlive(hero) then return false end
	local lib = B.AUG or scope.use("assets.dc_augments")
	local by_item,slotted,counts,ids=lib.read_affix_manager(B.game_mode())
	-- Backpack purchases never create a new equipped socket. Keep the
	-- failure budget across backpack changes and short shop reopens.
	if B.pending_loose_move then return wake(t) end
	local sig = B.socket_signature()
    if not retry or retry.hero~=hero or retry.shop~=B.endshop or retry.round~=B.current_round() or t<retry.last then
        retry={hero=hero,shop=B.endshop,round=B.current_round(),failed={},misses={},unplaced={},slots={}}
    end
    retry.last=t
    for id in pairs(retry.unplaced) do
        if slotted[id] or (B.slotted_affixes and B.slotted_affixes[id]) then
            retry.unplaced[id]=nil
            retry.stalls=0
        end
    end
	local f = buyer.final
	if not f or f.sig ~= sig or f.misses~=retry.misses then
        local same=f and f.hero==hero and f.misses==retry.misses and t>=f.start
		f = {hero=hero,sig=sig, start=t, misses=retry.misses, placed={},
			pending=same and f.pending or nil,bought=same and f.bought or nil}
		buyer.final=f
	end
	local pending = f.pending
	if pending then
		-- The change event is global and the item may have changed slots.
		-- Confirm this exact affix on this exact item before moving on.
        if B.scroll_reused(pending) then
            B.trace_socket('final-index-changed',pending.id,'discard')
            f.pending=nil;return true
        end
		local value=ids[pending.item] and ids[pending.item][pending.socket]
		if value == pending.id or (not value and (pending.receipt==pending.id or B.scroll_host(pending))) then
			if not value then B.hold_socket(pending,t) end
			B.slotted_affixes = B.slotted_affixes or {}
			B.slotted_affixes[pending.id] = true
			f.placed[pending.id] = true
			B.trace_socket("final-confirm",pending.id,pending.slot)
			retry.stalls=0
			retry.failed[pending.id]=nil
            retry.slots[pending.dest]=nil
            retry.unplaced[pending.id]=nil
			f.pending = nil
			Log.Write("[Build] Финал — подтверждена вставка #" .. pending.id)
		elseif slotted[pending.id] then
			-- A manual move or combine owns the destination now.
            f.pending=nil
            retry.stalls=0
            retry.unplaced[pending.id]=nil
        elseif not value and t-pending.at>=2 and B.socket_progress(pending) then
			B.hold_socket(pending,t)
			B.bad_affixes=B.bad_affixes or {}
			B.bad_affixes[pending.id]=t
			B.trace_socket("final-grid-filled",pending.id,pending.slot)
			f.pending=nil
			retry.stalls=0
            retry.unplaced[pending.id]=nil
        elseif t-pending.at < 2 then return wake(t)
		else
			B.hold_socket(pending,t,counts[pending.item] and 2)
			f.misses[pending.id] = (f.misses[pending.id] or 0)+1
			retry.stalls=(retry.stalls or 0)+1
            retry.failed[pending.id]=pending.dest
			B.need_hud_loose_click=true
			B.trace_socket("final-timeout",pending.id,pending.slot)
            if pending.paid then retry.unplaced[pending.id]=pending.name end
            if f.misses[pending.id]>=2 then B.end_socket_fail(pending.id) end
            retry.slots[pending.dest]=true
			f.pending = nil
			Log.Write("[Build] Финал — нет подтверждения вставки #" .. pending.id)
		end
	end
	local view=lib.charge_grid(hero,counts,by_item,ids,scope.read_grid(true))
	if #view.cells == 0 and t-f.start < 1.2 then return wake(t) end
	local free=false
	for _,cell in ipairs(view.cells) do
		for _,sock in ipairs(cell.sockets) do if sock.empty then free=true;break end end
		if free then break end
	end
	if not free then return false end
	local stalled=(retry.stalls or 0)>=3
	B.sockets_full_sig = nil
	local v = B.stats_view()
	local prof = scope.hero_profile(v)
	local ctx = {affix_by_item=by_item, sock_counts=counts, keep_score=B.keep_score,
		item_data=scope.ITEM_DATA, prof=prof, v=v, state=shop.state}
	local blocked=B.socket_blocks(hero,t)
    -- Quarantine the item handle + socket, not the position on the HUD.
    local verified={}
    for _,cell in ipairs(view.cells) do
        for _,s in ipairs(cell.sockets) do
            local k=cell.slot..":"..s.index
            local physical=cell.item_idx..":"..s.index
            if retry.slots[physical] then blocked[k]=true end
            if blocked[k] or (counts[cell.item_idx] or 0)<=s.index then verified[k]=true end
        end
    end
	ctx.bad_slots=blocked
	local function target(aug, name, id)
		if lib.classify(aug,name) == "curse" then return end
        local strict=id and retry.failed[id] or not id and (stalled or next(retry.unplaced))
        ctx.bad_slots=strict and verified or blocked
        local adv=lib.best_socket(view,aug,name,hero,ctx)
		if adv and adv.kind=="place" then
			local dst=adv.target
			-- After a series of timeouts never spend on a HUD-only socket.
			if not stalled or (counts[Entity.GetIndex(dst.item)] or 0)>dst.sock.index then return dst end
		end
	end
	local hk = scope.hero_key():lower()
	local cur,owners={},{}
    cur,owners=scope.affix_set()
    owners=owners or {}
	local own,uncertain=B.track_rewards(cur,owners or {},t)
	local candidates = {}
	local covered=B.socket_coverage(view,cur,slotted)
	local managed = next(slotted) ~= nil and next(counts) ~= nil
	local queued = {}
	for _, id in ipairs(B.loose_queue or {}) do queued[id]=true end
	for id,name in pairs(cur) do
		local known = own[id] or queued[id] or (B.deferred_loose and B.deferred_loose[id]) or id==f.bought
		-- The global ability list and shop_new_affixes include allies.
		-- A generic affix seen there alone is not a placement candidate.
		local own_skill=hk~="" and name:find("affix_"..hk.."_",1,true)
        if owners[id]~=false and (not uncertain[id] or id==f.bought) and (not stalled or id==f.bought or retry.unplaced[id])
            and (known or own_skill) and allowed(name,hk,known)
			and not (B.perm_bad_affixes and B.perm_bad_affixes[id]) and not slotted[id] and not f.placed[id] and (f.misses[id] or 0)<2
			and (managed or known) and not covered[id] and not (B.slotted_affixes and B.slotted_affixes[id])
            and not B.end_socket_skip(id)
			and not (B.bad_affixes and B.bad_affixes[id]) then
			local rank = id==f.bought and 4 or (own_skill and 3 or 2)
			candidates[#candidates+1] = {id=id,name=name,rank=rank-(f.misses[id] or 0)*5}
		end
	end
	table.sort(candidates,function(a,b) if a.rank==b.rank then return a.id<b.id end return a.rank>b.rank end)
	for _,c in ipairs(candidates) do
		local dst=target(nil,c.name,c.id)
		if dst and t-f.start < 12 then
			local item=Entity.GetIndex(dst.item)
			f.pending={id=c.id,scroll=B.scroll_handles and B.scroll_handles[c.id],host=dst.item,name=c.name,empty=true,item=item,socket=dst.sock.index,dest=item..":"..dst.sock.index,slot=dst.slot..":"..dst.sock.index,at=t}
            f.pending.paid=c.id==f.bought or retry.unplaced[c.id]~=nil
            if retry.failed[c.id] then B.trace_socket('final-retry',c.id,f.pending.dest) end
			scope.net.send("dark_carnival_move_affix", {{"affix",c.id},{"dest_item",item},{"dest_slot",-1},{"dest_socket",dst.sock.index}})
			Log.Write(string.format("[Build] Финал — вставляю #%d в %s, гнездо %d", c.id,Ability.GetName(dst.item),dst.sock.index))
			return wake(t)
		end
	end
    -- An unconfirmed purchase blocks that skill, not other useful upgrades.
    -- Stop buying scrolls after two unresolved purchases; equipment is unaffected.
    local function duplicate(aug)
        local unresolved=0
        for _,name in pairs(retry.unplaced) do
            unresolved=unresolved+1
            if unresolved>=2 or not aug.ability or aug.ability=='' or B.same_scroll(aug.ability,name) then return true end
        end
        return false
    end
	local best, score
	for _,p in ipairs((shop.specials and shop.specials.scrolls) or {}) do
		local cost = p.price or p.cost
		local value = p.aug and p.aug.worth or 0
		if p.index ~= nil and cost and cost>0 and cost<=money and value>0 and not p.is_curse and p.aug.fit ~= "bad" and not buyer.skip[key(p)]
            and not duplicate(p.aug) and target(p.aug,nil) and (not best or value>score or (value==score and cost<best.cost)) then
			p.cost=cost
			best,score=p,value
		end
	end
	return false,best
end
end
