-- Client-VM safe runtime modifier applying aggregated Winter Coop Snowflakes,
-- Passive Amplifiers, Attached Defects, and Standalone Negatives.
-- Zero require() calls — pure Dota 2 Lua modifier class with CustomTransmitterData sync.

local FIELDS = {
 "armor",
 "health",
 "mana",
 "move_speed",
 "attack_speed",
 "damage",
 "spell_amp",
 "cooldown_pct",
 "hp_regen",
 "mana_regen",
 "magic_resist",
 "outgoing_dmg_pct",
 "mana_cost_pct",
 "strength",
 "agility",
 "intelligence",
 "evasion",
 "flakeCount",
}

-- Only values not already added by gift handlers. Use raw values to avoid recursion.
local specials = {
 techies_reactive_tazer={bonus_ms="techies_5"},
 primal_beast_uproar={roared_bonus_armor="primal_beast_11"},
 pudge_flesh_heap={damage_block="pudge_8"},
 pudge_dismember={strength_damage="pudge_12"},
 lycan_howl={armor="lycan_4",attack_damage_reduction="lycan_5"},
 lycan_shapeshift={crit_multiplier="lycan_10"},
 lich_frost_nova={radius="lich_2"},
 chen_penitence={bonus_attack_speed="chen_2"},
 techies_mutually_assured_destruction={bonus_mana_as_mana_regen="techies_14",max_mana_pct_as_damage="techies_15"},
 earth_spirit_boulder_smash={rock_distance="earth_spirit_2",move_slow="earth_spirit_3"},
 earth_spirit_rolling_boulder={damage_str="earth_spirit_5",distance="earth_spirit_7"},
 earth_spirit_magnetize={cast_radius="earth_spirit_14"},
 wisp_tether={tether_heal_amp="wisp_1",tether_mana_amp="wisp_1",radius="wisp_2",movespeed="wisp_3"},
 wisp_spirits={hero_hit_radius="wisp_5"},
 brewmaster_cinder_brew={total_ignite_damage="brewmaster_5"},
 brewmaster_drunken_brawler={crit_multiplier="brewmaster_9",magic_resist="brewmaster_9",bonus_armor="brewmaster_9",dodge_chance="brewmaster_9",bonus_move_speed="brewmaster_9",attack_speed="brewmaster_9",brewed_up_duration="brewmaster_10"},
 brewmaster_primal_split={bonus_brewling_hp="brewmaster_12",bonus_damage="brewmaster_13",duration="brewmaster_14",AbilityCooldown="brewmaster_15"},
 faceless_void_time_walk = {range="faceless_void_1", backtrack_duration="faceless_void_2"},
 faceless_void_time_lock = {chance_pct="faceless_void_8", duration="faceless_void_10", duration_creep="faceless_void_10"},
 faceless_void_chronosphere = {radius="faceless_void_11"},
 sven_great_cleave = {cleave_distance="sven_7", cleave_ending_width="sven_8"},
 juggernaut_blade_dance = {blade_dance_crit_chance="juggernaut_7", blade_dance_crit_mult="juggernaut_8"},
 dark_seer_ion_shell = {damage_per_second="templar_assassin_4"},
 arc_warden_magnetic_field = {duration="templar_assassin_4"},
 void_spirit_resonant_pulse = {base_absorb_amount="templar_assassin_4"},
 abaddon_aphotic_shield = {damage_absorb="templar_assassin_4"},
 ember_spirit_flame_guard = {absorb_amount="templar_assassin_4"},
 ogre_magi_smash = {damage_absorb_pct="templar_assassin_4"},
 lich_frost_shield = {damage_reduction="templar_assassin_4"},
 omniknight_guardian_angel = {duration="templar_assassin_4"},
 oracle_false_promise = {duration="templar_assassin_4"},
 templar_assassin_refraction = {shield_per_instance="templar_assassin_4", bonus_damage="templar_assassin_1", instances="templar_assassin_2"},
 templar_assassin_meld = {bonus_armor="templar_assassin_6"},
 templar_assassin_psionic_trap = {trap_bonus_damage="templar_assassin_11", movement_speed_min="templar_assassin_12", movement_speed_max="templar_assassin_12"},
 templar_assassin_inner_peace = {max_hp_regen="templar_assassin_14", max_mana_regen="templar_assassin_14"},
 techies_land_mines = {radius="techies_12", AbilityChargeRestoreTime="techies_13"},
 drow_ranger_multishot = {arrow_damage_pct="drow_ranger_7"},
 drow_ranger_marksmanship = {chance="drow_ranger_10"},
 drow_ranger_trueshot = {trueshot_agi_bonus="drow_ranger_13"},
 wisp_relocate = {cast_delay="wisp_12"},
 wisp_equilibrium = {damage_amplification="wisp_13", heal_amplification="wisp_13"},
}
local relative = {wisp_1=true,templar_assassin_14=true, drow_ranger_13=true, wisp_13=true}
local seen = {}
for _,keys in pairs(specials) do
 for _,field in pairs(keys) do
  if not seen[field] then FIELDS[#FIELDS+1]=field seen[field]=true end
 end
end

local function lookup(self,e)
 local a=e and e.ability
 if not a or (a.IsNull and a:IsNull()) or not a.GetAbilityName or not a.GetLevelSpecialValueNoOverride then return end
 local keys=specials[a:GetAbilityName()]
 local field=keys and keys[e.ability_special_value]
 if field and (self[field] or 0)~=0 then return field end
end

modifier_wc_snowflakes = class({})

function modifier_wc_snowflakes:GetModifierOverrideAbilitySpecial(e)
 return lookup(self,e) and 1 or 0
end

function modifier_wc_snowflakes:GetModifierOverrideAbilitySpecialValue(e)
 local field=lookup(self,e)
 if not field then return 0 end
 local base=e.ability:GetLevelSpecialValueNoOverride(e.ability_special_value,e.ability_special_level or 0) or 0
 local delta=self[field]
 if field=="pudge_12" then return base+delta/100 end
 if field=="templar_assassin_4" then
  local value=base*(1+delta/100)
  local key=e.ability_special_value
  if key=="damage_reduction" or key=="damage_absorb_pct" then return math.min(100,value) end
  return value
 end
 if field=="brewmaster_9" then
  local neutral=e.ability_special_value=="crit_multiplier" and 100 or 0
  return base+(base-neutral)*delta/100
 end
 if relative[field] then return base*(1+delta/100) end
 if field=="templar_assassin_6" then return base-delta end
 if field=="wisp_12" or field=="techies_13" then return math.max(0,base+delta) end
 return base+delta
end

function modifier_wc_snowflakes:IsHidden() return false end
function modifier_wc_snowflakes:IsDebuff() return false end
function modifier_wc_snowflakes:IsPurgable() return false end
function modifier_wc_snowflakes:IsPermanent() return true end
function modifier_wc_snowflakes:RemoveOnDeath() return false end

function modifier_wc_snowflakes:_resetFields()
 for _, k in ipairs(FIELDS) do
  self[k] = 0
 end
end

function modifier_wc_snowflakes:ApplyPayload(payload)
 if not IsServer() then return end
 payload = payload or {}
 for _, k in ipairs(FIELDS) do
  self[k] = tonumber(payload[k]) or 0
 end
 if self.SendBuffRefreshToClients then
  self:SendBuffRefreshToClients()
 end
end

function modifier_wc_snowflakes:OnCreated(kv)
 self:_resetFields()
 if not IsServer() then return end
 if self.SetHasCustomTransmitterData then
  self:SetHasCustomTransmitterData(true)
 end
 self._appliedInOnCreated = true
 self:ApplyPayload(kv)
end

function modifier_wc_snowflakes:OnRefresh(kv)
 if not IsServer() then return end
 if kv then
  self:ApplyPayload(kv)
 end
end

function modifier_wc_snowflakes:AddCustomTransmitterData()
 local out = {}
 for _, k in ipairs(FIELDS) do
  out[k] = self[k] or 0
 end
 return out
end

function modifier_wc_snowflakes:HandleCustomTransmitterData(data)
 if not data then return end
 for _, k in ipairs(FIELDS) do
  self[k] = tonumber(data[k]) or 0
 end
end

function modifier_wc_snowflakes:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL,
  MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE,
  MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
  MODIFIER_PROPERTY_HEALTH_BONUS,
  MODIFIER_PROPERTY_MANA_BONUS,
  MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
  MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
  MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,
  MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE,
  MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
  MODIFIER_PROPERTY_MANA_REGEN_CONSTANT,
  MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS,
  MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE,
  MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING,
  MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
  MODIFIER_PROPERTY_STATS_AGILITY_BONUS,
  MODIFIER_PROPERTY_STATS_INTELLECT_BONUS,
  MODIFIER_PROPERTY_EVASION_CONSTANT,
 }
end

function modifier_wc_snowflakes:GetModifierPhysicalArmorBonus()
 return self.armor or 0
end

function modifier_wc_snowflakes:GetModifierHealthBonus()
 return self.health or 0
end

function modifier_wc_snowflakes:GetModifierManaBonus()
 return self.mana or 0
end

function modifier_wc_snowflakes:GetModifierMoveSpeedBonus_Constant()
 return self.move_speed or 0
end

function modifier_wc_snowflakes:GetModifierAttackSpeedBonus_Constant()
 return self.attack_speed or 0
end

function modifier_wc_snowflakes:GetModifierPreAttack_BonusDamage()
 return self.damage or 0
end

function modifier_wc_snowflakes:GetModifierSpellAmplify_Percentage()
 return self.spell_amp or 0
end

function modifier_wc_snowflakes:GetModifierPercentageCooldown()
 return self.cooldown_pct or 0
end

function modifier_wc_snowflakes:GetModifierConstantHealthRegen()
 return self.hp_regen or 0
end

function modifier_wc_snowflakes:GetModifierConstantManaRegen()
 return self.mana_regen or 0
end

function modifier_wc_snowflakes:GetModifierMagicalResistanceBonus()
 return self.magic_resist or 0
end

function modifier_wc_snowflakes:GetModifierDamageOutgoing_Percentage()
 return self.outgoing_dmg_pct or 0
end

-- Unverified L3 sign convention (needsL3Verification in dota_modifier_api.json):
-- Valve manacost stacking returns positive for cost reduction and negative for cost tax.
function modifier_wc_snowflakes:GetModifierPercentageManacostStacking()
 local parent = self.GetParent and self:GetParent() or nil
 if parent and (not parent.IsNull or not parent:IsNull()) and parent.HasModifier and parent:HasModifier("modifier_wc_blue") then
  return 0
 end
 return -(self.mana_cost_pct or 0)
end

function modifier_wc_snowflakes:GetModifierBonusStats_Strength()
 return self.strength or 0
end

function modifier_wc_snowflakes:GetModifierBonusStats_Agility()
 return self.agility or 0
end

function modifier_wc_snowflakes:GetModifierBonusStats_Intellect()
 return self.intelligence or 0
end

function modifier_wc_snowflakes:GetModifierEvasion_Constant()
 return self.evasion or 0
end
