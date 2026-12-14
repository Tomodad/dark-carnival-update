return function(scope)
local use, routines = scope.use, scope.routines

-- Sniper: Assassinate finishes captains one shot can kill. Each captain it kills gives +3 agility,
-- +50 Assassinate damage and 5% shorter aim (up to 50%), for the rest of the run.
local sniper = {}

local PAGES = use("assets.dc_menu")
local shared = use("assets.dc_shared")

--#region Text
local TEXT = {
	en = {
		group = "Sniper", enable = "Assassinate Captains",
		enable_tip = "As Sniper, Assassinate fires on a captain in range once the\nshot (attack damage plus the spell's bonus, after armor) is\nenough to kill it. Each captain killed this way gives +3\nagility, +50 Assassinate damage and 5% shorter aim (up to 50%).",
	},
	ru = {
		group = "Снайпер", enable = "Ульта по капитанам",
		enable_tip = "За Снайпера Assassinate стреляет в капитана в радиусе, когда\nвыстрела (урон атаки плюс бонус способности, с учётом брони)\nхватает, чтобы его добить. Каждый такой капитан даёт +3\nловкости, +50 урона Assassinate и на 5% быстрее прицеливание (до 50%).",
	},
}

local language_code = PAGES.language
local S = TEXT[language_code] or TEXT.en
--#endregion

--#region Menu
local menu = PAGES.group(PAGES.fight, "Sniper")
menu:ForceLocalization(language_code == "ru" and "2. Снайпер (авто-ульта)" or "2. Sniper Auto-Ult")
local ui = {}
ui.enable = menu:Find("Assassinate Captains") or menu:Switch("Assassinate Captains", true, "\u{f05b}")
ui.enable:ForceLocalization(S.enable)
ui.enable:ToolTip(S.enable_tip)
--#endregion

local TAG = "dc_sniper"
local ELITE = "modifier_dark_carnival_elite_"
local next_check, last_cast = 0, -10

-- captains count as heroes for the game; bosses do too, so they're left out by name
---@return boolean captain
---@return number scale share of the damage that lands
local function worth(npc)
	local name = NPC.GetUnitName(npc)
	if not NPC.IsConsideredHero(npc) or name:find("boss", 1, true) or name:find("automaton", 1, true) or name:find("roshan", 1, true) then return false, 1 end
	local scale = 1
	-- a captain can be elite too: shell reflects target spells while it's up, bulwark takes most of a hit from the front
	for _, m in ipairs(NPC.GetModifiers(npc) or {}) do
		local mod = Modifier.GetName(m)
		if mod:sub(1, #ELITE) == ELITE then
			if mod:find("counterspell", 1, true) then return false, 0 end
			if mod:find("bulwark", 1, true) then scale = 0.25 end
		end
	end
	return true, scale
end

local function shot_damage(hero, ability)
	-- the level is passed outright (-1 is the documented default, "current level"): an argument the doc
	-- calls optional is not always one for the binding
	return NPC.GetTrueDamage(hero) + (Ability.GetLevelSpecialValueFor(ability, "damage", -1) or 0)
end

function sniper.OnUpdate()
	if not ui.enable:Get() or shared.level() ~= "camp" then return end
	local t = os.clock()
	if t < next_check then return end
	next_check = t + 0.1
	local hero = Heroes.GetLocal()
	if not hero or NPC.GetUnitName(hero) ~= "npc_dota_hero_sniper" or not Entity.IsAlive(hero) then return end
	if routines.dodging() then return end
	if NPC.IsStunned(hero) or NPC.IsSilenced(hero) or NPC.IsChannellingAbility(hero) then return end
	local ability = NPC.GetAbility(hero, "sniper_assassinate_dc")
	if not ability or Ability.GetLevel(ability) <= 0 or t - last_cast < 1 then return end
	if Ability.IsInAbilityPhase(ability) or Ability.GetCooldown(ability) > 0 or not Ability.IsCastable(ability, NPC.GetMana(hero)) then return end
	local range = Ability.GetCastRange(ability) + NPC.GetCastRangeBonus(hero)
	local damage = shot_damage(hero, ability)
	local best, best_hp
	for _, npc in ipairs(NPCs.InRadius(Entity.GetAbsOrigin(hero), range, Entity.GetTeamNum(hero), Enum.TeamType.TEAM_ENEMY, true, true) or {}) do
		if not NPC.IsHero(npc) and Entity.IsAlive(npc) and not Entity.IsDormant(npc) and not NPC.IsWaitingToSpawn(npc) then
			local ok, scale = worth(npc)
			local hp = Entity.GetHealth(npc)
			-- a little short of the estimate: regen and rounding during the aim
			if ok and hp <= damage * scale * NPC.GetArmorDamageMultiplier(npc) * 0.9 and (not best or hp > best_hp) then
				best, best_hp = npc, hp
			end
		end
	end
	if not best then return end
	Ability.CastTarget(ability, best, false, true, true, TAG)
	last_cast = t
end

return sniper
end
