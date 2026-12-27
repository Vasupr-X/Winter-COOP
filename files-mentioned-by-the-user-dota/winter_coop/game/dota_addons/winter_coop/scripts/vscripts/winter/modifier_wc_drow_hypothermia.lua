-- Client-VM safe standalone modifiers for Drow Ranger Scepter Hypothermia.
-- STRICTLY ZERO top-level require() calls, ZERO top-level Valve enum reads,
-- ZERO server-only globals at top level. Server burst logic delegates inside IsServer().

local DEFAULT_REGEN_PCT = 13
local DEFAULT_BURST_RADIUS = 650
local DEFAULT_BURST_DMG = 70
local DEFAULT_BURST_SLOW_PCT = 40
local DEFAULT_BURST_SLOW_DUR = 2

modifier_wc_drow_hypothermia_slow = class({})

function modifier_wc_drow_hypothermia_slow:IsHidden() return false end
function modifier_wc_drow_hypothermia_slow:IsDebuff() return true end
function modifier_wc_drow_hypothermia_slow:IsPurgable() return true end
function modifier_wc_drow_hypothermia_slow:GetTexture() return "drow_ranger_frost_arrows" end

function modifier_wc_drow_hypothermia_slow:OnCreated(kv)
 self.slowPct = DEFAULT_BURST_SLOW_PCT
 if not IsServer() then return end
 self.slowPct = tonumber(kv and kv.slow_pct) or DEFAULT_BURST_SLOW_PCT
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_drow_hypothermia_slow:OnRefresh(kv)
 if not IsServer() then return end
 self.slowPct = tonumber(kv and kv.slow_pct) or self.slowPct or DEFAULT_BURST_SLOW_PCT
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_drow_hypothermia_slow:AddCustomTransmitterData()
 return { slowPct = self.slowPct or DEFAULT_BURST_SLOW_PCT }
end

function modifier_wc_drow_hypothermia_slow:HandleCustomTransmitterData(d)
 if d and d.slowPct ~= nil then
  self.slowPct = tonumber(d.slowPct) or DEFAULT_BURST_SLOW_PCT
 end
end

function modifier_wc_drow_hypothermia_slow:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end

function modifier_wc_drow_hypothermia_slow:GetModifierMoveSpeedBonus_Percentage()
 return -(self.slowPct or DEFAULT_BURST_SLOW_PCT)
end

modifier_wc_drow_hypothermia = class({})

function modifier_wc_drow_hypothermia:IsHidden() return false end
function modifier_wc_drow_hypothermia:IsDebuff() return true end
function modifier_wc_drow_hypothermia:IsPurgable() return true end
function modifier_wc_drow_hypothermia:GetTexture() return "drow_ranger_frost_arrows" end

function modifier_wc_drow_hypothermia:OnCreated(kv)
 self.regenPct = DEFAULT_REGEN_PCT
 if not IsServer() then return end
 self.regenPct = tonumber(kv and kv.regen_pct) or DEFAULT_REGEN_PCT
 self.burstRadius = tonumber(kv and kv.burst_radius) or DEFAULT_BURST_RADIUS
 self.burstDmg = tonumber(kv and kv.burst_dmg) or DEFAULT_BURST_DMG
 self.burstSlowPct = tonumber(kv and kv.burst_slow_pct) or DEFAULT_BURST_SLOW_PCT
 self.burstSlowDur = tonumber(kv and kv.burst_slow_dur) or DEFAULT_BURST_SLOW_DUR
 self._burstFired = false
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_drow_hypothermia:OnRefresh(kv)
 if not IsServer() then return end
 self.regenPct = tonumber(kv and kv.regen_pct) or self.regenPct or DEFAULT_REGEN_PCT
 self.burstRadius = tonumber(kv and kv.burst_radius) or self.burstRadius or DEFAULT_BURST_RADIUS
 self.burstDmg = tonumber(kv and kv.burst_dmg) or self.burstDmg or DEFAULT_BURST_DMG
 self.burstSlowPct = tonumber(kv and kv.burst_slow_pct) or self.burstSlowPct or DEFAULT_BURST_SLOW_PCT
 self.burstSlowDur = tonumber(kv and kv.burst_slow_dur) or self.burstSlowDur or DEFAULT_BURST_SLOW_DUR
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_drow_hypothermia:AddCustomTransmitterData()
 return { regenPct = self.regenPct or DEFAULT_REGEN_PCT }
end

function modifier_wc_drow_hypothermia:HandleCustomTransmitterData(d)
 if d and d.regenPct ~= nil then
  self.regenPct = tonumber(d.regenPct) or DEFAULT_REGEN_PCT
 end
end

function modifier_wc_drow_hypothermia:DeclareFunctions()
 return { MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE, MODIFIER_EVENT_ON_DEATH }
end

function modifier_wc_drow_hypothermia:GetModifierHPRegenAmplify_Percentage()
 local stacks = self.GetStackCount and self:GetStackCount() or 0
 return -stacks * (self.regenPct or DEFAULT_REGEN_PCT)
end

function modifier_wc_drow_hypothermia:OnDeath(e)
 if not IsServer() or self._burstFired then return end
 local p = self:GetParent()
 if not e or e.unit ~= p then return end
 local stacks = self.GetStackCount and self:GetStackCount() or 0
 if stacks <= 0 then return end
 self._burstFired = true
 require("winter.second_drow").triggerHypothermiaBurst(
  self:GetCaster(),
  self:GetAbility(),
  p,
  stacks,
  self.burstRadius or DEFAULT_BURST_RADIUS,
  self.burstDmg or DEFAULT_BURST_DMG,
  self.burstSlowPct or DEFAULT_BURST_SLOW_PCT,
  self.burstSlowDur or DEFAULT_BURST_SLOW_DUR
 )
end
