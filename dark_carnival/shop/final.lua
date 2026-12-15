return function(scope)
local B, buyer, shop = scope.B, scope.buyer, scope.shop
local F = {}
	-- Keep failed destinations through a brief reopen of the same shop.
	local retry
scope.final_shop = F

-- The normal queue waits for the shop to close. In the last shop use direct
-- placement only. Closing the inventory grid here can dismiss the whole shop.
local function board(hero, lib)
	local view = scope.read_grid(true)
	local by_item, slotted, counts, ids = lib.read_affix_manager(B._gm and Entities.Contains(B._gm) and B._gm or nil)
	local cells, free, occupied = {}, 0, {}
	for slot = 0, 5 do
		local item = NPC.GetItemByIndex(hero, slot)
		if item then
			local id = Entity.GetIndex(item)
			local row = {slot=slot,sockets={}}
			local count = counts[id]
			local shown = {}
			for _, cell in ipairs(view and view.cells or {}) do
				if cell.slot == slot then
					for _, s in ipairs(cell.sockets or {}) do shown[s.index] = s end
				end
			end
			for i = 0, 6 do
				local s = shown[i]
				if (count and i < count) or (not count and s) then
					local aff = ids[id] and ids[id][i]
					local name = by_item[id] and by_item[id][i]
					local empty = not aff and not name and (not s or s.empty)
					row.sockets[#row.sockets+1] = {index=i,empty=empty,ability=name or (s and s.ability),rarity=s and s.rarity}
					if empty then free=free+1
					else occupied[id .. ":" .. i] = aff or true end
				end
			end
			if #row.sockets > 0 then cells[#cells+1] = row end
		end
	end
	return {cells=cells},free,occupied,slotted,by_item,counts
end

local function allowed(name, hk)
	local n = name:gsub("^item_dark_carnival_affix_", "")
	if n:find("glass_cannon",1,true) or n:find("tiny_shrink",1,true) then return false end
	return (hk ~= "" and n:sub(1,#hk+1) == hk.."_") or n:match("^item_")
		or n:match("^support_") or n:match("^event_npc_")
end

local function wake(t)
	local sh = scope.use("assets.dc_shared")
	if sh then sh.shop_active_at = t end
	buyer.next = t+0.18
	return true
end

-- Returns busy while waiting for one placement, otherwise an affordable scroll
-- (if any). Never buy an augment without a matching empty equipped socket.
function F.step(t, money, key)
	local hero = Heroes.GetLocal()
	if not hero or not Entity.IsAlive(hero) then return false end
	local lib = B.AUG or scope.use("assets.dc_augments")
	local view, free, occupied, slotted, by_item, counts = board(hero, lib)
	local sig = B.inv_signature()
	if not retry or retry.hero~=hero or retry.sig~=sig or t<retry.last or t-retry.last>35 then
		retry={hero=hero,sig=sig,failed={},misses={},slots={}}
	end
	retry.last=t
	local f = buyer.final
	if not f or f.sig ~= sig then
		f = {sig=sig, start=t, misses=retry.misses, placed={}}
		buyer.final=f
	end
	local pending = f.pending
	if pending then
		local value = occupied[pending.dest]
		if slotted[pending.id] or value == pending.id or (value == true and (B.socket_changed_at or 0) > pending.at) then
			B.slotted_affixes = B.slotted_affixes or {}
			B.slotted_affixes[pending.id] = true
			f.placed[pending.id] = true
			retry.stalls=0
			retry.failed[pending.id]=nil
			retry.slots[pending.slot]=nil
			f.pending = nil
			Log.Write("[Build] Финал — подтверждена вставка #" .. pending.id)
		elseif t-pending.at < 1.15 then return wake(t)
		else
			f.misses[pending.id] = (f.misses[pending.id] or 0)+1
			retry.stalls=(retry.stalls or 0)+1
			retry.failed[pending.id]=pending.slot
			retry.slots[pending.slot]=(retry.slots[pending.slot] or 0)+1
			f.pending = nil
			Log.Write("[Build] Финал — нет подтверждения вставки #" .. pending.id)
		end
	end
	if #view.cells == 0 and t-f.start < 1.2 then return wake(t) end
	if free == 0 or (retry.stalls or 0)>=3 then return false end
	B.sockets_full_sig = nil
	local v = B.stats_view()
	local prof = scope.hero_profile(v)
	local ctx = {affix_by_item=by_item, sock_counts=counts, keep_score=B.keep_score,
		item_data=scope.ITEM_DATA, prof=prof, v=v, state=shop.state}
	local blocked={}
	for key,n in pairs(retry.slots) do if n>=2 then blocked[key]=true end end
	ctx.bad_slots=blocked
	local function target(aug, name, id)
		if lib.classify(aug,name) == "curse" then return end
		local previous=id and retry.failed[id]
		local avoid=previous and not blocked[previous]
		if avoid then blocked[previous]=true end
		local adv=lib.best_socket(view,aug,name,hero,ctx)
		if avoid then blocked[previous]=nil end
		if adv and adv.kind=="place" then return adv.target end
	end
	local hk = scope.hero_key():lower()
	local cur = scope.affix_set()
	local candidates = {}
	local managed = next(slotted) ~= nil and next(counts) ~= nil
	local queued = {}
	for _, list in ipairs({B.loose_queue or {}, B.shop_new_affixes or {}}) do
		for _, id in ipairs(list) do queued[id]=true end
	end
	for id,name in pairs(cur) do
		local known = queued[id] or (B.deferred_loose and B.deferred_loose[id]) or id==f.bought
		if allowed(name,hk) and not (B.perm_bad_affixes and B.perm_bad_affixes[id]) and not slotted[id] and not f.placed[id] and (f.misses[id] or 0)<2
			and (managed or (known and not (B.slotted_affixes and B.slotted_affixes[id]))) then
			local rank = id==f.bought and 4 or (name:find("affix_"..hk.."_",1,true) and 3 or (known and 2 or 1))
			candidates[#candidates+1] = {id=id,name=name,rank=rank-(f.misses[id] or 0)*5}
		end
	end
	table.sort(candidates,function(a,b) if a.rank==b.rank then return a.id<b.id end return a.rank>b.rank end)
	for _,c in ipairs(candidates) do
		local dst=target(nil,c.name,c.id)
		if dst and t-f.start < 12 then
			local item=Entity.GetIndex(dst.item)
			f.pending={id=c.id,dest=item..":"..dst.sock.index,slot=dst.slot..":"..dst.sock.index,at=t}
			scope.net.send("dark_carnival_move_affix", {{"affix",c.id},{"dest_item",item},{"dest_slot",-1},{"dest_socket",dst.sock.index}})
			Log.Write(string.format("[Build] Финал — вставляю #%d в %s, гнездо %d", c.id,Ability.GetName(dst.item),dst.sock.index))
			return wake(t)
		end
	end
	local best, score
	for _,p in ipairs((shop.specials and shop.specials.scrolls) or {}) do
		local cost = p.price or p.cost
		local value = p.aug and p.aug.worth or 0
		if p.index ~= nil and cost and cost>0 and cost<=money and value>0 and not p.is_curse and p.aug.fit ~= "bad" and not buyer.skip[key(p)]
			and target(p.aug,nil) and (not best or value>score or (value==score and cost<best.cost)) then
			p.cost=cost
			best,score=p,value
		end
	end
	return false,best
end
end
