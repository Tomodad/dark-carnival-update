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
local run, hit, next_sample = nil, nil, nil
local function reset()
	run, hit, next_sample = nil, nil, nil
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

function history.OnEntityHurt(data)
	if not run or not enabled:Get() or not data or not data.target or data.target ~= Heroes.GetLocal() then return end
	if not data.damage or data.damage <= 0 or not data.source or not Entity.IsEntity(data.source) or not Entity.IsNPC(data.source) then return end
	local source = (NPC.GetUnitName(data.source) or "?"):gsub("^npc_dota_", ""):gsub("^dark_carnival_", "")
	hit = {time = GameRules.GetGameTime(), text = source .. " (" .. math.floor(data.damage) .. ")"}
end

function history.OnUpdate()
	if not enabled:Get() then return end
	if not Engine.IsInGame() or Engine.GetLevelNameShort() ~= "camp" then finish() return end
	local now = GameRules.GetGameTime()
	if run and now < run.last - 1 then finish() end
	if next_sample and now < next_sample then return end
	next_sample = now + 0.25
	local state = scope.routines.session
	if not state or not state.on then hit = nil return end
	local hero = Heroes.GetLocal()
	if not hero then return end
	local alive = Entity.IsAlive(hero)
	if not run then
		run = {hero = (NPC.GetUnitName(hero) or "?"):gsub("^npc_dota_hero_", ""),
			start = now, last = now, alive = alive, stage = "—", deaths = 0}
	end
	run.last = now
	if state.encounter and state.encounter ~= "" then run.stage = state.encounter end
	if run.alive and not alive then
		run.deaths = run.deaths + 1
		run.source = hit and now >= hit.time and now - hit.time <= 2 and hit.text or nil
		hit = nil
	end
	run.alive = alive
end

history.OnGameEnd = finish
history.OnPreReload = finish
return history
end
