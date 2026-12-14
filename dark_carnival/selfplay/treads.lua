return function(scope)
local ext, run, ui = scope.ext, scope.run, scope.ui
local now, fight, TAG = scope.now, scope.fight, scope.TAG
local hero_restricted = scope.hero_restricted

-- Power Treads abuse. A spell's mana goes when its cast point ends; with the treads on Intelligence by
-- then, the same cost is a smaller share of a bigger pool, and the share is what stays when they go back.
-- item_power_treads is an IMMEDIATE no-target item (items.json, 2026-12-08): a press doesn't
-- break the cast, and each press moves the attribute one step, Strength -> Intelligence -> Agility.
-- PowerTreads.GetStats (powertreads.md:9) says where they are; if it won't take the item, the abuse is off.
function ext.pt_item(hero)
	if not (ui.pt_abuse and ui.pt_abuse:Get()) or ext.pt_broken then return nil, nil end
	local pt = NPC.GetItem(hero, "item_power_treads", true)
	if not pt then return nil, nil end
	---@cast pt CPowerTreads
	local ok, cur = pcall(function() return PowerTreads.GetStats(pt) end)
	if not ok or type(cur) ~= "number" then
		ext.pt_broken = true
		Log.Write("[SelfPlay] Абуз Power Treads выключен: не удалось прочитать атрибут (" .. tostring(cur) .. ")")
		return nil, nil
	end
	return pt, cur
end

-- the attribute to come back to: the hero's primary one (a universal hero keeps Strength)
function ext.pt_home(hero)
	local a = Hero.GetPrimaryAttribute(hero)
	local A = Enum.Attributes
	if a == A.DOTA_ATTRIBUTE_AGILITY or a == A.DOTA_ATTRIBUTE_INTELLECT then return a end
	return A.DOTA_ATTRIBUTE_STRENGTH
end

-- after a spell order: on to Intelligence while it winds up (a cast point under 0.15 s spends the mana
-- before the press lands, so not for those), back home once it has gone off
function ext.pt_on_cast(hero, cast_point)
	if cast_point < 0.15 then return end
	local pt, cur = ext.pt_item(hero)
	if not pt then return end
	local int = Enum.Attributes.DOTA_ATTRIBUTE_INTELLECT
	if ext.pt_home(hero) == int then return end
	local t = now()
	run.pt_cycle = {want = int, back_at = t + cast_point + 0.35}
	if cur ~= int then
		Ability.CastNoTarget(pt, false, true, true, TAG)
		run.pt_next = t + 0.18
	end
end

-- every think: one press at a time toward where the treads should be, re-reading them each time (a
-- second press sent before the first shows would overshoot)
function ext.pt_tick(hero)
	local c = run.pt_cycle
	if not c then return end
	local pt, cur = ext.pt_item(hero)
	if not pt or not Entity.IsAlive(hero) then
		run.pt_cycle = nil
		return
	end
	local t = now()
	local want = c.want
	if t >= c.back_at and not fight.busy(hero) then want = ext.pt_home(hero) end
	if cur == want then
		if want ~= c.want then run.pt_cycle = nil end -- home again
		return
	end
	if t < (run.pt_next or 0) or hero_restricted(hero) then return end
	run.pt_next = t + 0.18
	Ability.CastNoTarget(pt, false, true, true, TAG)
end
end
