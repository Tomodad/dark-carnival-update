return function(scope)
local run, ui, states, font = scope.run, scope.ui, scope.S.state, scope.font
local ru = scope.use("assets.dc_menu").is_ru
local colors = {
	surface = Color(16, 22, 34, 237), edge = Color(143, 166, 202, 80),
	text = Color(246, 248, 254, 255), muted = Color(180, 196, 220, 255),
	active = Color(89, 226, 186, 255), paused = Color(255, 197, 107, 255),
	alert = Color(255, 130, 123, 255), manual = Color(135, 192, 255, 255),
}
local function action()
	if not run.on then return states.off, colors.paused end
	local task = run.task or "idle"
	local text = states[task] or task
	if run.detail ~= nil then
		local ok, value = pcall(string.format, text, run.detail)
		if ok then text = value end
	end
	if task == "dead" or task == "leaving" then return text, colors.alert end
	if task == "paused" or task == "dodge_manual" then return text, colors.manual end
	return text, colors.active
end

-- Cut at a character boundary even on clients without the optional utf8 library.
local function fit(text, limit)
	local width = Render.TextSize(font, 14, text).x
	if width <= limit then return text, width end
	local best, lo, hi = "…", 1, #text
	while lo <= hi do
		local mid = (lo + hi) // 2
		local n = mid
		while n > 0 and text:byte(n + 1) and text:byte(n + 1) >= 128 and text:byte(n + 1) < 192 do n = n - 1 end
		local candidate = text:sub(1, n) .. "…"
		if Render.TextSize(font, 14, candidate).x <= limit then
			best, lo = candidate, mid + 1
		else hi = mid - 1 end
	end
	return best, Render.TextSize(font, 14, best).x
end

local function layout(tc, round, seconds, screen)
	local tag = round and string.format(ru and "ЭТАП %02d" or "ROUND %02d", round)
	local clock = seconds and string.format("%02d:%02d", seconds // 60, seconds % 60)
	local left = tag and Render.TextSize(font, 11, tag).x + 21 or 0
	local right = clock and Render.TextSize(font, 13, clock).x + 24 or 0
	local text, accent = action()
	local title, width = fit(text, math.max(32, math.min(380, screen.x - left - right - 70)))
	local w = left + 40 + width + right
	local x = math.floor((screen.x - w) / 2)
	local y = math.floor(math.max(66, math.min(102, screen.y / 12)))
	local mid = y + 17
	local dot = Vec2(x + left + 14, mid)
	local urgent = seconds and seconds <= 10
	return {
		task = run.task, detail = run.detail, on = run.on, round = round, seconds = seconds,
		sw = screen.x, sh = screen.y, tag = tag, clock = clock, title = title,
		start = Vec2(x, y), stop = Vec2(x + w, y + 34), dot = dot, accent = accent,
		halo = Color(accent.r, accent.g, accent.b, 35),
		label = Vec2(x + left + 25, mid - 7), tag_pos = Vec2(x + 13, mid - 6),
		line_a = Vec2(x + left, y + 9), line_b = Vec2(x + left, y + 25),
		time_a = Vec2(x + w - right, y + 5), time_b = Vec2(x + w - 5, y + 29),
		time_pos = Vec2(x + w - right + 9, mid - 7),
		time_bg = urgent and Color(86, 45, 50, 255) or Color(40, 54, 75, 255),
		time_fg = urgent and colors.alert or colors.text, next_read = tc + 0.2,
	}
end

function scope.draw_status(tc)
	local dc = run._draw_c
	if not dc or tc >= dc.next_read or dc.task ~= run.task or dc.detail ~= run.detail or dc.on ~= run.on then
		-- Read the cached game mode only. Drawing must never start an entity scan.
		local gm = run.gamemode
		local round, seconds
		if gm and Entities.Contains(gm) then
			local rn = ui.show_round:Get() and Entity.GetField(gm, "m_nCurrentRoundNumber")
			local left = ui.show_timer:Get() and Entity.GetField(gm, "m_nPhaseTimeLeft")
			if type(rn) == "number" and rn > 0 then round = math.floor(rn) end
			if type(left) == "number" and left >= 0 then seconds = math.ceil(left) end
		end
		local screen = Render.ScreenSize()
		if not dc or dc.task ~= run.task or dc.detail ~= run.detail or dc.on ~= run.on
			or dc.round ~= round or dc.seconds ~= seconds or dc.sw ~= screen.x or dc.sh ~= screen.y then
			dc = layout(tc, round, seconds, screen)
			run._draw_c = dc
		else dc.next_read = tc + 0.2 end
	end
	local corners = Enum.DrawFlags.RoundCornersAll
	Render.FilledRect(dc.start, dc.stop, colors.surface, 10, corners)
	Render.Rect(dc.start, dc.stop, colors.edge, 10, corners, 1)
	if dc.tag then
		Render.Text(font, 11, dc.tag, dc.tag_pos, colors.muted)
		Render.Line(dc.line_a, dc.line_b, colors.edge, 1)
	end
	Render.FilledCircle(dc.dot, 7, dc.halo)
	Render.FilledCircle(dc.dot, 3.5, dc.accent)
	Render.Text(font, 14, dc.title, dc.label, colors.text)
	if dc.clock then
		Render.FilledRect(dc.time_a, dc.time_b, dc.time_bg, 6, corners)
		Render.Text(font, 13, dc.clock, dc.time_pos, dc.time_fg)
	end
end
end
