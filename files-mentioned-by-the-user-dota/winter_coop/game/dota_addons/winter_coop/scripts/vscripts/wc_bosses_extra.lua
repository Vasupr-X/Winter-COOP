-- Linked Lua modifiers for the 5 R6 regular bosses (Elder Titan, AA, Jakiro, Enigma, Razor).

modifier_wc_boss_no_hpbar = class({})
function modifier_wc_boss_no_hpbar:IsHidden() return true end
function modifier_wc_boss_no_hpbar:IsPurgable() return false end
function modifier_wc_boss_no_hpbar:CheckState()
 return {
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
  [MODIFIER_STATE_UNSELECTABLE] = true,
  [MODIFIER_STATE_INVULNERABLE] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end

modifier_wc_bone_chill = class({})
function modifier_wc_bone_chill:IsHidden() return false end
function modifier_wc_bone_chill:IsDebuff() return true end
function modifier_wc_bone_chill:IsPurgable() return true end
function modifier_wc_bone_chill:GetTexture() return "ancient_apparition_chilling_touch" end
function modifier_wc_bone_chill:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_bone_chill:GetModifierMoveSpeedBonus_Percentage()
 return -math.min(40, self:GetStackCount() * 2)
end

modifier_wc_cold_feet_boss = class({})
function modifier_wc_cold_feet_boss:IsHidden() return false end
function modifier_wc_cold_feet_boss:IsDebuff() return true end
function modifier_wc_cold_feet_boss:IsPurgable() return true end
function modifier_wc_cold_feet_boss:GetTexture() return "ancient_apparition_cold_feet" end
function modifier_wc_cold_feet_boss:OnCreated(kv)
 if not IsServer() then return end
 self.anchor = self:GetParent():GetAbsOrigin()
 self.breakDist = tonumber(kv and kv.break_dist) or 740
 self.freezeDur = tonumber(kv and kv.freeze_dur) or 3.0
 self.broken = false
 self:StartIntervalThink(0.2)
end
function modifier_wc_cold_feet_boss:OnIntervalThink()
 if not IsServer() then return end
 local p = self:GetParent()
 if not p or p:IsNull() or not p:IsAlive() then self:Destroy() return end
 if (p:GetAbsOrigin() - self.anchor):Length2D() >= self.breakDist then
  self.broken = true
  self:Destroy()
 end
end
function modifier_wc_cold_feet_boss:OnDestroy()
 if not IsServer() then return end
 local p = self:GetParent()
 if not self.broken and p and not p:IsNull() and p:IsAlive() then
  p:AddNewModifier(self:GetCaster(), nil, "modifier_wc_boss_frozen", { duration = self.freezeDur })
 end
end

modifier_wc_boss_frozen = class({})
function modifier_wc_boss_frozen:IsHidden() return false end
function modifier_wc_boss_frozen:IsDebuff() return true end
function modifier_wc_boss_frozen:IsPurgable() return true end
function modifier_wc_boss_frozen:GetTexture() return "ancient_apparition_cold_feet" end
function modifier_wc_boss_frozen:CheckState()
 return { [MODIFIER_STATE_STUNNED] = true, [MODIFIER_STATE_FROZEN] = true }
end

modifier_wc_aa_no_heal = class({})
function modifier_wc_aa_no_heal:IsHidden() return false end
function modifier_wc_aa_no_heal:IsDebuff() return true end
function modifier_wc_aa_no_heal:IsPurgable() return false end
function modifier_wc_aa_no_heal:GetTexture() return "ancient_apparition_ice_blast" end
function modifier_wc_aa_no_heal:DeclareFunctions()
 return { MODIFIER_PROPERTY_DISABLE_HEALING }
end
function modifier_wc_aa_no_heal:GetDisableHealing() return 1 end

modifier_wc_razor_link = class({})
function modifier_wc_razor_link:IsHidden() return false end
function modifier_wc_razor_link:IsDebuff() return true end
function modifier_wc_razor_link:IsPurgable() return false end
function modifier_wc_razor_link:GetTexture() return "razor_static_link" end
function modifier_wc_razor_link:DeclareFunctions()
 return { MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE }
end
function modifier_wc_razor_link:GetModifierPreAttack_BonusDamage()
 return -self:GetStackCount()
end

modifier_wc_razor_link_buff = class({})
function modifier_wc_razor_link_buff:IsHidden() return false end
function modifier_wc_razor_link_buff:IsPurgable() return false end
function modifier_wc_razor_link_buff:GetTexture() return "razor_static_link" end
function modifier_wc_razor_link_buff:DeclareFunctions()
 return { MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE }
end
function modifier_wc_razor_link_buff:GetModifierPreAttack_BonusDamage()
 return self:GetStackCount()
end

modifier_wc_enigma_malefice = class({})
function modifier_wc_enigma_malefice:IsHidden() return false end
function modifier_wc_enigma_malefice:IsDebuff() return true end
function modifier_wc_enigma_malefice:IsPurgable() return true end
function modifier_wc_enigma_malefice:GetTexture() return "enigma_malefice" end
function modifier_wc_enigma_malefice:OnCreated(kv)
 if not IsServer() then return end
 self.dmg = tonumber(kv and kv.damage) or 110
 self.stun = tonumber(kv and kv.stun) or 0.75
 self:OnIntervalThink()
 self:StartIntervalThink(1.8)
end
function modifier_wc_enigma_malefice:OnIntervalThink()
 if not IsServer() then return end
 local p = self:GetParent()
 local c = self:GetCaster()
 if not p or p:IsNull() or not p:IsAlive() then self:Destroy() return end
 p:AddNewModifier(c, nil, "modifier_stunned", { duration = self.stun })
 ApplyDamage({ victim = p, attacker = c or p, damage = self.dmg, damage_type = DAMAGE_TYPE_MAGICAL })
end

modifier_wc_et_sleep = class({})
function modifier_wc_et_sleep:IsHidden() return false end
function modifier_wc_et_sleep:IsDebuff() return true end
function modifier_wc_et_sleep:IsPurgable() return true end
function modifier_wc_et_sleep:GetTexture() return "elder_titan_echo_stomp" end
function modifier_wc_et_sleep:CheckState()
 return { [MODIFIER_STATE_STUNNED] = true, [MODIFIER_STATE_NIGHTMARED] = true }
end

function modifier_wc_et_sleep:DeclareFunctions() return {MODIFIER_EVENT_ON_TAKEDAMAGE} end
function modifier_wc_et_sleep:OnTakeDamage(e)
 if not IsServer() or e.unit~=self:GetParent() or self:GetElapsedTime()<.2 then return end
 self.wake=(self.wake or 0)+e.damage
 if self.wake>=250 then self:Destroy() end
end
