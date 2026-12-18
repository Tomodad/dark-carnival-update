return function(scope)
local Config, pages = scope.Config, scope.use("assets.dc_menu")
local ru = pages.is_ru
local group = pages.group(pages.autoplay, "Run History")
group:ForceLocalization(ru and "История забегов" or "Run history")
local enabled = group:Find("Record Runs") or group:Switch("Record Runs", false)
enabled:ForceLocalization(ru and "Записывать забеги" or "Record runs")
enabled:ToolTip(ru and "Последние пять забегов автоигры. Последний удар перед смертью может не совпадать с её причиной."
	or "Last five autoplay runs. The last hit before death may not have caused it.")
local section = "dc_int3re_runs"
local rows = {}
for i = 1, 5 do
	local label = "Run " .. i
	rows[i] = group:Find(label) or group:Label(label)
end
local clear = group:Find("Clear history") or group:Button("Clear history", function() end)
clear:ForceLocalization(ru and "Очистить историю" or "Clear history")

local function restore()
	local any = false
	for i, label in ipairs(rows) do
		local text = Config.ReadString(section, "run" .. i, "")
		local used = text ~= ""
		if used then label:ForceLocalization(i .. "  ·  " .. text) end
		label:Visible(used)
		any = any or used
	end
	clear:Visible(any)
end
restore()

local history = {}
local run, next_sample = nil, nil
local function reset()
	run, next_sample = nil, nil
end
clear:SetCallback(function()
	reset()
	for i = 1, 5 do Config.WriteString(section, "run" .. i, "") end
	restore()
end)
enabled:SetCallback(function() if not enabled:Get() then reset() end end)

local function finish()
	if not run then return end
	if not enabled:Get() then reset() return end
	local elapsed = math.max(0, math.floor(run.last - run.start))
	local text = string.format("%s · %02d:%02d · %s · %s %d", run.hero, elapsed // 60,
		elapsed % 60, run.stage, ru and "смертей" or "deaths", run.deaths)
	if run.source then text = text .. (ru and " · удар " or " · hit ") .. run.source end
	reset()
	for i = 5, 2, -1 do
		Config.WriteString(section, "run" .. i, Config.ReadString(section, "run" .. (i - 1), ""))
	end
	Config.WriteString(section, "run1", text)
	restore()
end

-- Only keep the last 16 observed hits for the current life. No unit
-- handles, player names or new persistent keys are needed.
local function active()
	local state=scope.routines.session
	return run and enabled:Get() and state and state.on
end

function history.OnEntityHurt(data)
	if not active() or not run.alive or not data or not data.target or data.target~=Heroes.GetLocal() then return end
	local damage=tonumber(data.damage)
	if not damage or not (damage>0 and damage<math.huge) then return end
	if not data.source or not Entity.IsEntity(data.source) or not Entity.IsNPC(data.source) then return end
	local t=GameRules.GetGameTime()
	local hits=run.hits
	if not hits or t<hits.last then hits={idx=0}; run.hits=hits end
	hits.idx,hits.last=hits.idx%16+1,t
	local slot=hits[hits.idx] or {}
	if slot.time then hits.dropped=slot.time end
	slot.time,slot.damage=t,damage
	slot.source=(NPC.GetUnitName(data.source) or "?"):gsub("^npc_dota_", ""):gsub("^dark_carnival_", "")
	hits[hits.idx]=slot
end

local function death(now)
	if not run.alive then return end
	run.alive,run.deaths,run.source=false,run.deaths+1,nil
	local hits=run.hits
	run.hits=nil
	if not hits or now<hits.last or now-hits.last>2 then return end
	local last=hits[hits.idx]
	run.source=last.source.." ("..math.floor(last.damage)..")"
	local total,count=0,0
	for _,h in ipairs(hits) do
		if now-h.time<=2 then total,count=total+h.damage,count+1 end
	end
	if count>1 then
		local suffix=hits.dropped and now-hits.dropped<=2 and "+" or ""
		run.source=run.source..(ru and " · за 2 с " or " · 2s ")..count..suffix.." / "..math.floor(total)..suffix
	end
end

function history.OnNpcDying(npc)
	if active() and npc and npc==Heroes.GetLocal() then
		local now=GameRules.GetGameTime()
		if now>=run.last then death(now); run.last=now end
	end
end

function history.OnUpdate()
	if not enabled:Get() then return end
	if not Engine.IsInGame() or Engine.GetLevelNameShort() ~= "camp" then finish() return end
	local now = GameRules.GetGameTime()
	if run and now < run.last - 1 then finish() end
	local state = scope.routines.session
	if not state or not state.on then
		if run then run.alive,run.hits=nil,nil end
		next_sample=nil
		return
	end
	if next_sample and now < next_sample and now>=next_sample-0.25 then return end
	next_sample = now + 0.25
	local hero = Heroes.GetLocal()
	if not hero then return end
	local alive = Entity.IsAlive(hero)
	if not run then
		run = {hero = (NPC.GetUnitName(hero) or "?"):gsub("^npc_dota_hero_", ""),
			start = now, last = now, alive = alive, stage = "—", deaths = 0}
	end
	if now<run.last then run.hits=nil end
	run.last = now
	if state.encounter and state.encounter ~= "" then run.stage = state.encounter end
	if not alive then death(now) end
	run.alive = alive
end

history.OnGameEnd = finish
history.OnPreReload = finish
return history
end
