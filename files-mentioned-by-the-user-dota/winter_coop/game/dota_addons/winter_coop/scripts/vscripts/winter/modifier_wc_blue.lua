-- Client-VM safe modifier for Lich Gift 4 (Unified Blue Vital Mana).
-- ZERO require() calls, ZERO server-only globals, ZERO top-level Valve enum reads.
-- Hides native green+blue overhead bar via MODIFIER_STATE_NO_HEALTH_BAR so Panorama
-- renders the crisp 60 FPS #LichOverheadBar directly.

modifier_wc_blue = class({})

function modifier_wc_blue:IsHidden() return false end
function modifier_wc_blue:IsDebuff() return false end
function modifier_wc_blue:IsPurgable() return false end
function modifier_wc_blue:RemoveOnDeath() return false end
function modifier_wc_blue:GetTexture() return "lich_frost_nova" end

function modifier_wc_blue:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING,
  MODIFIER_EVENT_ON_MANA_GAINED,
  MODIFIER_PROPERTY_DISABLE_HEALING,
 }
end

function modifier_wc_blue:CheckState()
 return {
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
 }
end

function modifier_wc_blue:GetModifierPercentageManacostStacking()
 return 100
end

-- R6 §3.14: Lich Gift 4 blocks ordinary HP healing/regen except mana-linked heals,
-- spell leech, and Frost Shield (W) cocoon (modifier_lich_frost_shield / modifier_wc_frozen).
function modifier_wc_blue:GetDisableHealing()
 if self.allowHeal then return 0 end
 local p = self:GetParent()
 if p and (not p.IsNull or not p:IsNull()) and p.HasModifier and
    (p:HasModifier("modifier_lich_frost_shield") or p:HasModifier("modifier_wc_frozen")) then
  return 0
 end
 return 1
end

function modifier_wc_blue:OnManaGained(e)
 if not IsServer() or self.adjust or not e or e.unit ~= self:GetParent() then return end
 if e.gain and e.gain > 0 and e.unit and e.unit.Heal then
  self.allowHeal = true
  e.unit:Heal(e.gain, nil)
  self.allowHeal = nil
 end
end
