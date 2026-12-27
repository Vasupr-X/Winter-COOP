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

modifier_wc_snowflakes = class({})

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
