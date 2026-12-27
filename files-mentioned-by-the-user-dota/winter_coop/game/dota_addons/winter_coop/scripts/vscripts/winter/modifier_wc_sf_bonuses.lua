-- Client-VM safe runtime modifiers for Winter Coop personal snowflake bonuses.
-- Zero require() calls — pure Dota 2 Lua modifier classes with CustomTransmitterData sync.

modifier_wc_warcry_bonus = class({})

function modifier_wc_warcry_bonus:IsHidden() return true end
function modifier_wc_warcry_bonus:IsDebuff() return false end
function modifier_wc_warcry_bonus:IsPurgable() return true end

function modifier_wc_warcry_bonus:OnCreated(kv)
 self.armor = 0
 self.ms_pct = 0
 if not IsServer() then return end
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if kv then
  self.armor = tonumber(kv.armor) or 0
  self.ms_pct = tonumber(kv.ms_pct) or 0
 end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_warcry_bonus:OnRefresh(kv)
 if not IsServer() or not kv then return end
 self.armor = tonumber(kv.armor) or 0
 self.ms_pct = tonumber(kv.ms_pct) or 0
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_warcry_bonus:AddCustomTransmitterData()
 return {
  armor = self.armor or 0,
  ms_pct = self.ms_pct or 0,
 }
end

function modifier_wc_warcry_bonus:HandleCustomTransmitterData(data)
 if not data then return end
 self.armor = tonumber(data.armor) or 0
 self.ms_pct = tonumber(data.ms_pct) or 0
end

function modifier_wc_warcry_bonus:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
 }
end

function modifier_wc_warcry_bonus:GetModifierPhysicalArmorBonus()
 return self.armor or 0
end

function modifier_wc_warcry_bonus:GetModifierMoveSpeedBonus_Percentage()
 return self.ms_pct or 0
end

modifier_wc_gods_strength_bonus = class({})

function modifier_wc_gods_strength_bonus:IsHidden() return true end
function modifier_wc_gods_strength_bonus:IsDebuff() return false end
function modifier_wc_gods_strength_bonus:IsPurgable() return false end

function modifier_wc_gods_strength_bonus:OnCreated(kv)
 self.dmg_pct = 0
 if not IsServer() then return end
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if kv then
  self.dmg_pct = tonumber(kv.dmg_pct) or 0
 end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_gods_strength_bonus:OnRefresh(kv)
 if not IsServer() or not kv then return end
 self.dmg_pct = tonumber(kv.dmg_pct) or 0
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_gods_strength_bonus:AddCustomTransmitterData()
 return {
  dmg_pct = self.dmg_pct or 0,
 }
end

function modifier_wc_gods_strength_bonus:HandleCustomTransmitterData(data)
 if not data then return end
 self.dmg_pct = tonumber(data.dmg_pct) or 0
end

function modifier_wc_gods_strength_bonus:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE,
 }
end

function modifier_wc_gods_strength_bonus:GetModifierBaseDamageOutgoing_Percentage()
 local parent = self.GetParent and self:GetParent()
 if not parent or (parent.IsNull and parent:IsNull()) then return 0 end
 if parent.HasModifier and not parent:HasModifier("modifier_sven_gods_strength") then return 0 end
 return self.dmg_pct or 0
end

modifier_wc_lycan_wolf_bonus = class({})

function modifier_wc_lycan_wolf_bonus:IsHidden() return true end
function modifier_wc_lycan_wolf_bonus:IsDebuff() return false end
function modifier_wc_lycan_wolf_bonus:IsPurgable() return false end
function modifier_wc_lycan_wolf_bonus:IsPermanent() return true end

function modifier_wc_lycan_wolf_bonus:OnCreated(kv)
 self.hp = 0
 self.dmg = 0
 if not IsServer() then return end
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if kv then
  self.hp = tonumber(kv.hp) or 0
  self.dmg = tonumber(kv.dmg) or 0
 end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_lycan_wolf_bonus:OnRefresh(kv)
 if not IsServer() or not kv then return end
 self.hp = tonumber(kv.hp) or 0
 self.dmg = tonumber(kv.dmg) or 0
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_lycan_wolf_bonus:AddCustomTransmitterData()
 return {
  hp = self.hp or 0,
  dmg = self.dmg or 0,
 }
end

function modifier_wc_lycan_wolf_bonus:HandleCustomTransmitterData(data)
 if not data then return end
 self.hp = tonumber(data.hp) or 0
 self.dmg = tonumber(data.dmg) or 0
end

function modifier_wc_lycan_wolf_bonus:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_HEALTH_BONUS,
  MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE,
 }
end

function modifier_wc_lycan_wolf_bonus:GetModifierHealthBonus()
 return self.hp or 0
end

function modifier_wc_lycan_wolf_bonus:GetModifierBaseAttack_BonusDamage()
 return self.dmg or 0
end

modifier_wc_frost_arrow_slow_bonus = class({})

function modifier_wc_frost_arrow_slow_bonus:IsHidden() return true end
function modifier_wc_frost_arrow_slow_bonus:IsDebuff() return true end
function modifier_wc_frost_arrow_slow_bonus:IsPurgable() return true end

function modifier_wc_frost_arrow_slow_bonus:OnCreated(kv)
 self.slow_pct = 0
 if not IsServer() then return end
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if kv then
  self.slow_pct = tonumber(kv.slow_pct) or 0
 end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_frost_arrow_slow_bonus:OnRefresh(kv)
 if not IsServer() or not kv then return end
 self.slow_pct = tonumber(kv.slow_pct) or 0
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_frost_arrow_slow_bonus:AddCustomTransmitterData()
 return {
  slow_pct = self.slow_pct or 0,
 }
end

function modifier_wc_frost_arrow_slow_bonus:HandleCustomTransmitterData(data)
 if not data then return end
 self.slow_pct = tonumber(data.slow_pct) or 0
end

function modifier_wc_frost_arrow_slow_bonus:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
 }
end

function modifier_wc_frost_arrow_slow_bonus:GetModifierMoveSpeedBonus_Percentage()
 local s = self.slow_pct or 0
 return s ~= 0 and -s or 0
end
