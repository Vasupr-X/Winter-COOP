-- Layer 2 Client-VM safe marker & server-side runtime safety net for Boss CC Immunity (Package 6.1 §1).
-- ZERO top-level require() calls and ZERO top-level Valve enum reads.
-- Does NOT grant magic immunity, debuff immunity, or slow immunity.

modifier_wc_boss_cc_immune = class({})

local cachedBossImmunity = nil

local function getBossImmunity()
 if not IsServer() then return nil end
 if cachedBossImmunity ~= nil then return cachedBossImmunity end
 local ok, mod = pcall(require, "winter.boss_immunity")
 if ok and type(mod) == "table" then
  cachedBossImmunity = mod
  return mod
 end
 return nil
end

function modifier_wc_boss_cc_immune:IsHidden() return false end
function modifier_wc_boss_cc_immune:IsDebuff() return false end
function modifier_wc_boss_cc_immune:IsPurgable() return false end
function modifier_wc_boss_cc_immune:IsPurgeException() return false end
function modifier_wc_boss_cc_immune:RemoveOnDeath() return true end

-- UNVERIFIED_L3: icon texture "roshan_spell_block" pending L3 verification against Dota 2 client assets.
function modifier_wc_boss_cc_immune:GetTexture()
 return "roshan_spell_block"
end

-- Explicitly NO MODIFIER_STATE_MAGIC_IMMUNE, NO MODIFIER_STATE_DEBUFF_IMMUNE, NO MODIFIER_STATE_UNSLOWABLE.
function modifier_wc_boss_cc_immune:CheckState()
 return {}
end

function modifier_wc_boss_cc_immune:OnCreated()
 if not IsServer() then return end
 if self.StartIntervalThink then
  self:StartIntervalThink(0.05)
 end
 self:OnIntervalThink()
end

function modifier_wc_boss_cc_immune:OnIntervalThink()
 if not IsServer() then return end
 local parent = self.GetParent and self:GetParent() or nil
 if not parent or (parent.IsNull and parent:IsNull()) then return end
 local BI = getBossImmunity()
 if BI and BI.sweepHostileCC then
  BI.sweepHostileCC(parent)
 end
end
