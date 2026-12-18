return function(scope)
local use = scope.use

-- Sniper: Assassinate finishes captains one shot can kill. Each captain it kills gives +3 agility,
-- +50 Assassinate damage and 5% shorter aim (up to 50%), for the rest of the run.
local sniper = {}

local PAGES = use("assets.dc_menu")
local shared = use("assets.dc_shared")

--#region Text
local TEXT = {
	en = {
		group = "Sniper", enable = "Assassinate Captains",
		enable_tip = "With Training Scope, finish captains with Assassinate when playing manually. Autoplay uses its own ability switch.",
	},
	ru = {
		group = "Снайпер", enable = "Применять по капитанам",
		enable_tip = "В ручном режиме добивает капитанов ультой только с Training Scope. В автобое действует переключатель способности у бота.",
	},
}

local language_code = PAGES.language
local S = TEXT[language_code] or TEXT.en
--#endregion

--#region Menu
local menu = PAGES.group(PAGES.fight, "Sniper")
menu:ForceLocalization(language_code == "ru" and "Sniper  ·  Assassinate" or "Sniper  ·  Assassinate")
local ui = {}
ui.enable = menu:Find("Assassinate Captains") or menu:Switch("Assassinate Captains", true, "\u{f05b}")
ui.enable:ForceLocalization(S.enable)
ui.enable:ToolTip(S.enable_tip)
--#endregion

local TAG = "dc_sniper"
local fight=use("assets.dc_fight")
local next_check=0

function sniper.OnUpdate()
    local play=scope.routines.play_switch
    if not ui.enable:Get() or (play and play:Get()) or shared.level()~="camp"
        or shared.in_airlock then return end
    local t=os.clock()
    if t<next_check then return end
    next_check=t+0.1
    local hero=Heroes.GetLocal()
    if not hero or not Entity.IsAlive(hero) then return end
    local name=NPC.GetUnitName(hero)
    if name~="npc_dota_hero_sniper" and name~="npc_dota_hero_sniper_dc" then return end
    local now=GameRules.GetGameTime()
    if shared.player_driving and shared.player_driving(hero,now) then return end
    if shared.dodging() or shared.dc_spotlight_active then
        fight.sniper_evade(hero,now,TAG)
        return
    end
    if fight.sniper_recheck(hero,now,TAG) then return end
    if NPC.IsStunned(hero) or NPC.IsSilenced(hero) or NPC.IsChannellingAbility(hero)
        or not fight.has_relic(hero,"training_scope") then return end
    local ab=NPC.GetAbility(hero,"sniper_assassinate_dc") or NPC.GetAbility(hero,"sniper_assassinate")
    if not ab or Ability.GetLevel(ab)<=0 or Ability.IsInAbilityPhase(ab)
        or Ability.GetCooldown(ab)>0 or not Ability.IsCastable(ab,NPC.GetMana(hero)) then return end
    local units=fight.enemies(hero,Entity.GetAbsOrigin(hero),math.max(3000,Ability.GetCastRange(ab) or 0)+(NPC.GetCastRangeBonus(hero) or 0))
    local ctx=fight.context(hero,units,nil,TAG,true)
    ctx.captains_only=true
    fight.sniper_autocast(hero,ctx)
end

return sniper
end
