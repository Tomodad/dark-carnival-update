return function(scope)
local use, DC_DEV_BUILD = scope.use, scope.DC_DEV_BUILD

-- Dark Carnival v4.0 (Phases 1 + 2): Threat Field (`assets.dc_hazard`) + Native Dodger v4 (`assets.dc_dodger`) UI & callbacks.
local PAGES = use("assets.dc_menu")
local HAZ = use("assets.dc_hazard")
local DODGER = use("assets.dc_dodger")

local is_ru = PAGES.is_ru == true
local grp = PAGES.group(PAGES.autoplay, "Dodger v4")
grp:ForceLocalization(is_ru and "Карта угроз" or "Threat map")

local ui_overlay = grp:Find("Show Hazard Hitboxes") or grp:Switch("Show Hazard Hitboxes", false, "\u{f06e}")
ui_overlay:ForceLocalization(is_ru and "Зоны атак и путь уклонения" or "Hitboxes and escape route")
ui_overlay:ToolTip(is_ru
	and "Рисует контуры угроз (красный=LETHAL, оранжевый=HEAVY, жёлтый=CHIP, голубой=прожектор), TTI в мс, зелёную стрелку уклонения и Coverage."
	or "Draws threat hitboxes, TTI in ms, green escape arrow, and Coverage pill.")

-- Hide deprecated widgets on hot-reload if present (ping margin is now 100% automatic from NetChannel latency!)
do
	for _, old_id in ipairs({"Dodger Mode v4", "Enable Hazard Field", "Dodge Margin ms"}) do
		local old_w = grp:Find(old_id)
		if old_w and old_w.Visible then pcall(old_w.Visible, old_w, false) end
	end
end

do
	for _, id in ipairs({"Hazard Recorder", "Save Hazard Dump"}) do
		local old = PAGES.find(PAGES.autoplay, "Compatibility", id)
		if old and old.Visible then pcall(old.Visible, old, false) end
	end
end

local in_mode_v, in_mode_t = false, 0

local function in_carnival()
	local tc = os.clock()
	if tc >= in_mode_t then
		in_mode_t = tc + 0.4
		in_mode_v = Engine and Engine.IsInGame and Engine.IsInGame() and Engine.GetLevelNameShort() == "camp"
	end
	return in_mode_v
end

local function active_ok()
	return in_carnival()
end

local M = {}
local overlay

function M.OnUpdate()
	DODGER.retry_umbrella_restore()
	if not in_carnival() then return end
	overlay=ui_overlay:Get()==true
	DODGER.set_preview(overlay)
	HAZ.enable_bus(true)
	local hero = Heroes and Heroes.GetLocal and Heroes.GetLocal() or nil
	if not hero then return end
	HAZ.tick(hero)
	HAZ.shadow_tick(hero)
end

-- This is a settings change, so show it even when the status HUD, hazard
-- overlay and autoplay are off. No chat, console command or team message.
local notice_font,card
local function notice_lines(ev)
    if ev.phase=="restored" then
        return {is_ru and "Dark Carnival вернул настройки доджера Umbrella" or "Dark Carnival restored your Umbrella dodger settings"}
    end
    if ev.phase=="restoring" then
        return is_ru and {"Возвращаю настройки доджера Umbrella","Повторю попытку, как только меню станет доступно."}
            or {"Restoring Umbrella dodger settings","Will retry as soon as the menu is available."}
    end
    local name=is_ru and ({"общий доджер Umbrella","доджер режима в Umbrella","оба доджера Umbrella"})[ev.mask]
        or ({"Umbrella’s global dodger","Umbrella’s Dark Carnival dodger","both Umbrella dodgers"})[ev.mask]
    return is_ru and {
        "Dark Carnival временно отключил "..name,
        ev.phase=="waiting" and "Проверяю второй переключатель Umbrella." or "Уклонением управляет скрипт, чтобы команды не конфликтовали.",
        "Бот → Управление и уклонение → Вернуть Umbrella",
    } or {
        "Dark Carnival temporarily disabled "..name,
        ev.phase=="waiting" and "Checking the other Umbrella switch." or "The script handles dodging to avoid conflicting commands.",
        "Autoplay → Controls and dodging → Restore Umbrella",
    }
end

local function draw_notice()
    local ev=DODGER.umbrella_notice
    if not ev or not Render or (not card and ev.mask==0) then return end
    local now=os.clock()
    if not card or card.ev~=ev then
        card={ev=ev,lines=notice_lines(ev),until_t=now+(ev.mask==0 and 3 or 10)}
    end
    if now>=card.until_t then card.expired=true; return end
    notice_font=notice_font or Render.LoadFont("Inter",Enum.FontCreate.FONTFLAG_ANTIALIAS,600)
    if not notice_font then return end
    local screen=Render.ScreenSize()
    if not screen or screen.x<1 or screen.y<1 then return end
    if card.sw~=screen.x or card.sh~=screen.y then
        local size=math.max(13,math.min(19,math.floor(screen.y/72)))
        local width=0
        for i,line in ipairs(card.lines) do
            width=math.max(width,Render.TextSize(notice_font,i==1 and size or size-1,line).x)
        end
        local x=math.floor(screen.x-width-52)
        local y=math.max(76,math.floor(screen.y*0.14))
        local h=18+#card.lines*(size+7)
        card.sw,card.sh=screen.x,screen.y
        card.a,card.b=Vec2(x,y),Vec2(screen.x-18,y+h)
        card.bar_a,card.bar_b=Vec2(x+6,y+9),Vec2(x+9,y+h-9)
        card.tint=ev.mask==0 and Color(111,232,177,255) or Color(255,199,102,255)
        card.bg,card.text,card.hint=Color(14,22,34,244),Color(241,245,251,255),Color(183,214,250,255)
        card.size,card.pos=size,{}
        for i in ipairs(card.lines) do card.pos[i]=Vec2(x+18,y+9+(i-1)*(size+7)) end
    end
    Render.FilledRect(card.a,card.b,card.bg,8,Enum.DrawFlags.RoundCornersAll)
    Render.FilledRect(card.bar_a,card.bar_b,card.tint,1,Enum.DrawFlags.RoundCornersAll)
    for i,line in ipairs(card.lines) do
        Render.Text(notice_font,i==1 and card.size or card.size-1,line,card.pos[i],
            i==1 and card.tint or i==2 and card.text or card.hint)
    end
end

function M.OnDraw()
	local ev=DODGER.umbrella_notice
	if not overlay and (not ev or (card and card.ev==ev and card.expired)) then return end
	if not active_ok() then return end
	if ev then draw_notice() end
	if not overlay then return end
	HAZ.draw(true)
	DODGER.draw_preview()
end

function M.OnStartSound(data)
	if not data or (data.name~=HAZ.SONG_SOUND
		and data.name~="Hero_Morphling.ReplicateEnd") then return end
	if active_ok() then HAZ.on_start_sound(data) end
end

function M.OnParticleCreate(data)
	if not active_ok() then return end
	HAZ.on_particle_create(data)
end

function M.OnParticleUpdate(data)
	if not active_ok() then return end
	HAZ.on_particle_update(data)
end

M.OnParticleUpdateFallback = M.OnParticleUpdate

function M.OnParticleUpdateEntity(data)
	if not active_ok() then return end
	HAZ.on_particle_update_ent(data)
end

function M.OnParticleDestroy(data)
	if not active_ok() then return end
	HAZ.on_particle_destroy(data)
end

function M.OnLinearProjectileCreate(data)
	if not active_ok() then return end
	HAZ.on_linear_create(data)
end

function M.OnLinearProjectileDestroy(data)
	if not active_ok() then return end
	HAZ.on_linear_destroy(data)
end

function M.OnProjectile(data)
	if not active_ok() then return end
	HAZ.on_projectile(data)
end

function M.OnProjectileLoc(data)
	if not active_ok() then return end
	HAZ.on_projectile_loc(data)
end

function M.OnTargetProjectileDestroy(data)
	if not active_ok() then return end
	HAZ.on_target_projectile_destroy(data)
end

function M.OnModifierCreate(npc, mod)
	if not active_ok() then return end
	HAZ.on_modifier_create(npc, mod)
end

function M.OnModifierUpdate(npc, mod)
	if not active_ok() then return end
	HAZ.on_modifier_update(npc, mod)
end

function M.OnModifierDestroy(npc, mod)
	if not active_ok() then return end
	HAZ.on_modifier_destroy(npc, mod)
end

function M.OnUnitAnimation(data)
	if not active_ok() then return end
	HAZ.on_unit_animation(data)
end

function M.OnUnitAnimationEnd(data)
	if not active_ok() then return end
	HAZ.on_unit_animation_end(data)
end

function M.OnNpcDying(npc)
	if not active_ok() then return end
	HAZ.on_npc_dying(npc)
end

function M.OnEntityCreate(ent)
	if not active_ok() then return end
	HAZ.on_entity_create(ent)
end

function M.OnEntityDestroy(ent)
	if not active_ok() then return end
	HAZ.on_entity_destroy(ent)
end

function M.OnEntityHurt(data)
	if not active_ok() then return end
	HAZ.on_entity_hurt(data)
end

function M.OnPreReload()
	use("assets.dc_shared").boss_hazards=nil
	DODGER.release()
end

function M.OnGameEnd()
	local det, miss, pct, late, ambiguous, detail = HAZ.shadow_stats()
	if Log and Log.Write then
		Log.Write(string.format("[DC-Shadow] Match summary: Coverage=%s (detected=%d, under100ms=%d, missed=%d, ambiguous=%d) raw=%d arena=%d instant=%d repeat=%d warningOnly=%d earlyHit=%d proxy=%d",
			pct and string.format("%.1f%%",pct) or "N/A",det,late,miss,ambiguous,
			detail.raw,detail.arena,detail.instant,detail.repeat_hit,detail.warning,detail.timing,detail.proxy))
	end
	HAZ.reset()
	HAZ.enable_bus(false)
	DODGER.release()
    card,overlay=nil,nil
	in_mode_v, in_mode_t = false, 0
end

return M
end
