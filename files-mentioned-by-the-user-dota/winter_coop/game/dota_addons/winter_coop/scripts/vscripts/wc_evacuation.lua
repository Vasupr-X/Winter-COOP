-- Linked Lua modifiers for R6 Evacuation & 16 Unkillable Greevils.

modifier_wc_greevil_free = class({})
function modifier_wc_greevil_free:IsHidden() return true end
function modifier_wc_greevil_free:IsPurgable() return false end
function modifier_wc_greevil_free:DeclareFunctions()
 return { MODIFIER_PROPERTY_MIN_HEALTH, MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE }
end
function modifier_wc_greevil_free:GetMinHealth() return 1 end
function modifier_wc_greevil_free:GetModifierMoveSpeed_Absolute() return 450 end
-- Collision is ON when free (no NO_UNIT_COLLISION state).
function modifier_wc_greevil_free:CheckState()
 return { [MODIFIER_STATE_MAGIC_IMMUNE] = true }
end

modifier_wc_greevil_latched = class({})
function modifier_wc_greevil_latched:IsHidden() return false end
function modifier_wc_greevil_latched:IsPurgable() return false end
function modifier_wc_greevil_latched:GetTexture() return "slark_pounce" end
-- Collision is OFF when latched so heroes can click & hit all 4 Greevils cleanly!
function modifier_wc_greevil_latched:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_ROOTED] = true,
  [MODIFIER_STATE_MAGIC_IMMUNE] = true,
 }
end
function modifier_wc_greevil_latched:DeclareFunctions()
 return { MODIFIER_PROPERTY_MIN_HEALTH, MODIFIER_EVENT_ON_ATTACK_LANDED }
end
function modifier_wc_greevil_latched:GetMinHealth() return 1 end
-- R6 §16.6: Exactly 3 valid hero auto-attacks detach a latched Greevil (stunning it for 1s).
function modifier_wc_greevil_latched:OnAttackLanded(e)
 if not IsServer() then return end
 if e.target ~= self:GetParent() then return end
 local atk = e.attacker
 if not atk or atk:IsNull() or not atk:IsRealHero() then return end
 local ok, Evac = pcall(require, "winter.evacuation")
 if ok and Evac and Evac.onGreevilAutoAttackHit then
  Evac.onGreevilAutoAttackHit(self:GetParent(), atk)
 end
end

modifier_wc_greevil_stunned = class({})
function modifier_wc_greevil_stunned:IsHidden() return false end
function modifier_wc_greevil_stunned:IsDebuff() return true end
function modifier_wc_greevil_stunned:IsPurgable() return false end
function modifier_wc_greevil_stunned:CheckState()
 return { [MODIFIER_STATE_STUNNED] = true }
end

-- Unified drag + leash modifier on a hero with 1..4 latched Greevils.
-- Preserves latched Greevils and hit counts during ally Pudge Hook!
modifier_wc_greevil_drag = class({})
function modifier_wc_greevil_drag:IsHidden() return false end
function modifier_wc_greevil_drag:IsDebuff() return true end
function modifier_wc_greevil_drag:IsPurgable() return false end
function modifier_wc_greevil_drag:GetTexture() return "slark_pounce" end
function modifier_wc_greevil_drag:CheckState()
 -- Leash restricts blink/movement spells while latched (R6 §16.6)
 return { [MODIFIER_STATE_TETHERED] = true }
end
function modifier_wc_greevil_drag:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_greevil_drag:GetModifierMoveSpeedBonus_Percentage()
 -- Progressive resistance per latched Greevil (25% each -> 100% drag override at 4)
 return -math.min(100, self:GetStackCount() * 25)
end
