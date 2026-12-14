return function(scope)
local use, DC_DEV_BUILD = scope.use, scope.DC_DEV_BUILD

-- Dark Carnival v4.0 (Phases 1 + 2): Threat Field (`assets.dc_hazard`) + Native Dodger v4 (`assets.dc_dodger`) UI & callbacks.
local PAGES = use("assets.dc_menu")
local HAZ = use("assets.dc_hazard")
local DODGER = use("assets.dc_dodger")

local is_ru = PAGES.is_ru == true
local grp = PAGES.group(PAGES.autoplay, "Dodger v4")
grp:ForceLocalization(is_ru and "Доджер v4" or "Dodger v4")

local ui_overlay = grp:Find("Show Hazard Hitboxes") or grp:Switch("Show Hazard Hitboxes", DC_DEV_BUILD == true, "\u{f06e}")
ui_overlay:ForceLocalization(is_ru and "Показать хитбоксы и стрелку v4" or "Show Hitboxes & v4 Arrow")
ui_overlay:ToolTip(is_ru
	and "Рисует контуры угроз (красный=LETHAL, оранжевый=HEAVY, жёлтый=CHIP, голубой=прожектор), TTI в мс, зелёную стрелку шага v4 и Coverage."
	or "Draws threat hitboxes, TTI in ms, green v4 escape preview arrow, and Coverage pill.")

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

function M.OnUpdate()
	DODGER.retry_umbrella_restore()
	if not in_carnival() then return end
	DODGER.set_preview(ui_overlay:Get() == true)
	HAZ.enable_bus(true)
	local hero = Heroes and Heroes.GetLocal and Heroes.GetLocal() or nil
	if not hero then return end
	HAZ.tick(hero)
	HAZ.shadow_tick(hero)
end

function M.OnDraw()
	if not active_ok() then return end
	if ui_overlay:Get() ~= true then return end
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
	local det, miss, pct, late, ambiguous = HAZ.shadow_stats()
	if Log and Log.Write then
		Log.Write(string.format("[DC-Shadow] Match summary: Coverage=%s (detected=%d, under100ms=%d, missed=%d, ambiguous=%d)",
			pct and string.format("%.1f%%",pct) or "N/A", det, late, miss, ambiguous))
	end
	HAZ.reset()
	HAZ.enable_bus(false)
	DODGER.release()
	in_mode_v, in_mode_t = false, 0
end

return M
end
