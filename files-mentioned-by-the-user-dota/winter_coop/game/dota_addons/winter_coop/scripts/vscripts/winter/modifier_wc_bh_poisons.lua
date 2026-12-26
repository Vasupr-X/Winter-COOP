-- Client-VM safe independent Jinada poison debuffs for Bounty Hunter Gift 2.
-- ZERO require() calls, ZERO server-only globals, ZERO top-level Valve enum reads.
-- Three independently expiring modifiers (4.0s duration set on apply):
--   1. modifier_wc_poison_dot  (Green)  - 20% attacker ATK/s per stack via OnIntervalThink + Venomancer debuff VFX
--   2. modifier_wc_poison_slow (Blue)   - -15% MS & -15 AS per stack + Lich cold slow VFX
--   3. modifier_wc_poison_vuln (Purple) - +10% incoming damage per stack + Bane enfeeble VFX

local FX_POISON_DOT = "particles/units/heroes/hero_venomancer/venomancer_poison_debuff.vpcf"
local FX_POISON_SLOW = "particles/units/heroes/hero_lich/lich_slowed_cold.vpcf"
local FX_POISON_VULN = "particles/units/heroes/hero_bane/bane_enfeeble.vpcf"

local function attachTrackedFx(mod, path, useOverhead)
 if not IsServer() then return end
 local parent = mod.GetParent and mod:GetParent() or nil
 if not parent or (parent.IsNull and parent:IsNull()) then return end
 if not ParticleManager or not ParticleManager.CreateParticle then return end
 local attach
 if useOverhead then
  attach = rawget(_G, "PATTACH_OVERHEAD_FOLLOW") or PATTACH_ABSORIGIN_FOLLOW
 else
  attach = rawget(_G, "PATTACH_POINT_FOLLOW") or PATTACH_ABSORIGIN_FOLLOW
 end
 local fx = ParticleManager:CreateParticle(path, attach, parent)
 if not fx then return end
 if not useOverhead and ParticleManager.SetParticleControlEnt then
  local pos = parent.GetAbsOrigin and parent:GetAbsOrigin() or nil
  if pos then
   ParticleManager:SetParticleControlEnt(fx, 0, parent, attach, "attach_hitloc", pos, true)
  end
 end
 if mod.AddParticle then
  mod:AddParticle(fx, false, false, -1, false, false)
 else
  mod._wcFx = fx
 end
end

local function applyStacks(mod, kv)
 if kv and tonumber(kv.stacks) ~= nil and mod.SetStackCount then
  local nextStacks = math.max(0, math.floor(tonumber(kv.stacks)))
  mod:SetStackCount(nextStacks)
 end
end

local function destroyTrackedFx(mod)
 if not IsServer() then return end
 local fx = mod._wcFx
 if fx and ParticleManager then
  mod._wcFx = nil
  if ParticleManager.DestroyParticle then ParticleManager:DestroyParticle(fx, false) end
  if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(fx) end
 end
end

-- =========================================================================
-- 1. Green Poison: Damage over Time (20% attacker ATK/s per stack)
-- =========================================================================
modifier_wc_poison_dot = class({})

function modifier_wc_poison_dot:IsHidden() return false end
function modifier_wc_poison_dot:IsDebuff() return true end
function modifier_wc_poison_dot:IsPurgable() return true end
function modifier_wc_poison_dot:RemoveOnDeath() return true end
-- UNVERIFIED_L3: icon texture & venomancer_poison_debuff.vpcf attachment point pending live L3 check.
function modifier_wc_poison_dot:GetTexture() return "venomancer_poison_sting" end

function modifier_wc_poison_dot:AddCustomTransmitterData()
 return { eff_mult = self.effMult or 1 }
end

function modifier_wc_poison_dot:HandleCustomTransmitterData(data)
 if data and tonumber(data.eff_mult) ~= nil then
  self.effMult = tonumber(data.eff_mult) or 1
 end
end

function modifier_wc_poison_dot:OnCreated(kv)
 if not IsServer() then return end
 self._caster = self.GetCaster and self:GetCaster() or nil
 self._ability = self.GetAbility and self:GetAbility() or nil
 self.effMult = tonumber(kv and kv.eff_mult) or 1
 local perStack = kv and tonumber(kv.dmg_per_stack) or nil
 if perStack and perStack > 0 then
  self._dmgPerStack = perStack
 else
  local parent = self.GetParent and self:GetParent() or nil
  local atk = (self._caster and (not self._caster.IsNull or not self._caster:IsNull()) and self._caster.GetAverageTrueAttackDamage)
   and self._caster:GetAverageTrueAttackDamage(parent) or 0
  self._dmgPerStack = (tonumber(atk) or 0) * 0.20 * self.effMult
 end
 applyStacks(self, kv)
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 -- UNVERIFIED_L3: PATTACH_POINT_FOLLOW + attach_hitloc for venomancer_poison_debuff.vpcf (vpk_paths.txt:101508).
 attachTrackedFx(self, FX_POISON_DOT, false)
 self._thinkActive = true
 if self.StartIntervalThink then
  self:StartIntervalThink(1.0)
 end
end

function modifier_wc_poison_dot:OnRefresh(kv)
 if not IsServer() then return end
 if self.GetCaster then self._caster = self:GetCaster() end
 if self.GetAbility then self._ability = self:GetAbility() end
 self.effMult = tonumber(kv and kv.eff_mult) or 1
 local perStack = kv and tonumber(kv.dmg_per_stack) or nil
 if perStack and perStack > 0 then
  self._dmgPerStack = perStack
 else
  local parent = self.GetParent and self:GetParent() or nil
  local atk = (self._caster and (not self._caster.IsNull or not self._caster:IsNull()) and self._caster.GetAverageTrueAttackDamage)
   and self._caster:GetAverageTrueAttackDamage(parent) or 0
  if (tonumber(atk) or 0) > 0 then
   self._dmgPerStack = tonumber(atk) * 0.20 * self.effMult
  end
 end
 applyStacks(self, kv)
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 if not self._thinkActive and self.StartIntervalThink then
  self._thinkActive = true
  self:StartIntervalThink(1.0)
 end
end

function modifier_wc_poison_dot:OnIntervalThink()
 if not IsServer() then return end
 local parent = self.GetParent and self:GetParent() or nil
 if not parent or (parent.IsNull and parent:IsNull()) or (parent.IsAlive and not parent:IsAlive()) then
  if self.Destroy then self:Destroy() end
  return
 end
 local stacks = (self.GetStackCount and tonumber(self:GetStackCount())) or 0
 if stacks <= 0 then
  if self.Destroy then self:Destroy() end
  return
 end
 local perStack = tonumber(self._dmgPerStack) or 0
 local caster = self._caster
 if perStack <= 0 and caster and (not caster.IsNull or not caster:IsNull()) and caster.GetAverageTrueAttackDamage then
  perStack = (tonumber(caster:GetAverageTrueAttackDamage(parent)) or 0) * 0.20 * (self.effMult or 1)
 end
 local dmg = perStack * stacks
 if dmg > 0 and ApplyDamage then
  local attacker = (caster and (not caster.IsNull or not caster:IsNull())) and caster or parent
  local ab = (self._ability and (not self._ability.IsNull or not self._ability:IsNull())) and self._ability or nil
  ApplyDamage({
   victim = parent,
   attacker = attacker,
   ability = ab,
   damage = dmg,
   damage_type = DAMAGE_TYPE_MAGICAL,
  })
 end
end

function modifier_wc_poison_dot:OnDestroy()
 if not IsServer() then return end
 self._thinkActive = false
 if self.StartIntervalThink then
  self:StartIntervalThink(-1)
 end
 destroyTrackedFx(self)
end

-- =========================================================================
-- 2. Blue Poison: Cold Slow (-15% Move Speed & -15 AS per stack)
-- =========================================================================
modifier_wc_poison_slow = class({})

function modifier_wc_poison_slow:IsHidden() return false end
function modifier_wc_poison_slow:IsDebuff() return true end
function modifier_wc_poison_slow:IsPurgable() return true end
function modifier_wc_poison_slow:RemoveOnDeath() return true end
-- UNVERIFIED_L3: icon texture & lich_slowed_cold.vpcf attachment point pending live L3 check.
function modifier_wc_poison_slow:GetTexture() return "lich_frost_nova" end

function modifier_wc_poison_slow:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
 }
end

function modifier_wc_poison_slow:AddCustomTransmitterData()
 return { eff_mult = self.effMult or 1 }
end

function modifier_wc_poison_slow:HandleCustomTransmitterData(data)
 if data and tonumber(data.eff_mult) ~= nil then
  self.effMult = tonumber(data.eff_mult) or 1
 end
end

function modifier_wc_poison_slow:GetModifierMoveSpeedBonus_Percentage()
 local stacks = (self.GetStackCount and tonumber(self:GetStackCount())) or 0
 local mult = self.effMult or 1
 return -15 * stacks * mult
end

function modifier_wc_poison_slow:GetModifierAttackSpeedBonus_Constant()
 local stacks = (self.GetStackCount and tonumber(self:GetStackCount())) or 0
 local mult = self.effMult or 1
 return -15 * stacks * mult
end

function modifier_wc_poison_slow:OnCreated(kv)
 if not IsServer() then return end
 self.effMult = tonumber(kv and kv.eff_mult) or 1
 applyStacks(self, kv)
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 -- UNVERIFIED_L3: PATTACH_POINT_FOLLOW + attach_hitloc for lich_slowed_cold.vpcf (vpk_paths.txt:91403).
 attachTrackedFx(self, FX_POISON_SLOW, false)
end

function modifier_wc_poison_slow:OnRefresh(kv)
 if not IsServer() then return end
 self.effMult = tonumber(kv and kv.eff_mult) or 1
 applyStacks(self, kv)
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_poison_slow:OnDestroy()
 if not IsServer() then return end
 destroyTrackedFx(self)
end

-- =========================================================================
-- 3. Purple Poison: Vulnerability (+10% Incoming Damage per stack)
-- =========================================================================
modifier_wc_poison_vuln = class({})

function modifier_wc_poison_vuln:IsHidden() return false end
function modifier_wc_poison_vuln:IsDebuff() return true end
function modifier_wc_poison_vuln:IsPurgable() return true end
function modifier_wc_poison_vuln:RemoveOnDeath() return true end
-- UNVERIFIED_L3: icon texture & bane_enfeeble.vpcf overhead attachment pending live L3 check.
function modifier_wc_poison_vuln:GetTexture() return "bane_enfeeble" end

function modifier_wc_poison_vuln:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,
 }
end

function modifier_wc_poison_vuln:AddCustomTransmitterData()
 return { eff_mult = self.effMult or 1 }
end

function modifier_wc_poison_vuln:HandleCustomTransmitterData(data)
 if data and tonumber(data.eff_mult) ~= nil then
  self.effMult = tonumber(data.eff_mult) or 1
 end
end

function modifier_wc_poison_vuln:GetModifierIncomingDamage_Percentage()
 local stacks = (self.GetStackCount and tonumber(self:GetStackCount())) or 0
 local mult = self.effMult or 1
 return 10 * stacks * mult
end

function modifier_wc_poison_vuln:OnCreated(kv)
 if not IsServer() then return end
 self.effMult = tonumber(kv and kv.eff_mult) or 1
 applyStacks(self, kv)
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 -- UNVERIFIED_L3: PATTACH_OVERHEAD_FOLLOW for bane_enfeeble.vpcf (vpk_paths.txt:82387) separates visually from body DoT/cold FX.
 attachTrackedFx(self, FX_POISON_VULN, true)
end

function modifier_wc_poison_vuln:OnRefresh(kv)
 if not IsServer() then return end
 self.effMult = tonumber(kv and kv.eff_mult) or 1
 applyStacks(self, kv)
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_poison_vuln:OnDestroy()
 if not IsServer() then return end
 destroyTrackedFx(self)
end
