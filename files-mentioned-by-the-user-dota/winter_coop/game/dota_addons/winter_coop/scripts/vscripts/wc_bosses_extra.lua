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
function modifier_wc_bone_chill:OnCreated(kv)
 if not IsServer() then return end
 self.dpsPerStack = tonumber(kv and kv.dps_per_stack) or 3
 self:StartIntervalThink(1.0)
end
function modifier_wc_bone_chill:OnIntervalThink()
 if not IsServer() then return end
 local p = self:GetParent()
 if not p or p:IsNull() or not p:IsAlive() then
  self:StartIntervalThink(-1)
  self:Destroy()
  return
 end
 local stacks = self:GetStackCount() or 0
 if stacks <= 0 then return end
 local c = self:GetCaster()
 local attacker = (c and not c:IsNull()) and c or p
 -- Periodic DoT only; strictly never calls AA.addBoneChill (no self-stacking per KB §2.4.4).
 ApplyDamage({
  victim = p,
  attacker = attacker,
  damage = stacks * (self.dpsPerStack or 3),
  damage_type = DAMAGE_TYPE_MAGICAL,
  damage_flags = DOTA_DAMAGE_FLAG_NONE,
 })
end
function modifier_wc_bone_chill:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_bone_chill:GetModifierMoveSpeedBonus_Percentage()
 return -math.min(40, self:GetStackCount() * 2)
end

-- Segmented 6-hit Snowman modifier (KB §2.4.4 / R7_AUDIT_RECONCILIATION.md:30):
-- Immune to raw damage & spell bursts; strictly decrements 1 hit per real enemy attack.
modifier_wc_aa_snowman_hits = class({})
function modifier_wc_aa_snowman_hits:IsHidden() return false end
function modifier_wc_aa_snowman_hits:IsDebuff() return false end
function modifier_wc_aa_snowman_hits:IsPurgable() return false end
function modifier_wc_aa_snowman_hits:GetTexture() return "ancient_apparition_ice_vortex" end
function modifier_wc_aa_snowman_hits:CheckState()
 return {
  [MODIFIER_STATE_ROOTED] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_MAGIC_IMMUNE] = true,
 }
end
function modifier_wc_aa_snowman_hits:OnCreated()
 self._allowKill = false
end
function modifier_wc_aa_snowman_hits:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
  MODIFIER_PROPERTY_MIN_HEALTH,
  MODIFIER_EVENT_ON_ATTACK_LANDED,
 }
end
function modifier_wc_aa_snowman_hits:GetAbsoluteNoDamagePhysical() return 1 end
function modifier_wc_aa_snowman_hits:GetAbsoluteNoDamageMagical() return 1 end
function modifier_wc_aa_snowman_hits:GetAbsoluteNoDamagePure() return 1 end
function modifier_wc_aa_snowman_hits:GetMinHealth()
 if self._allowKill then return 0 end
 return 1
end
function modifier_wc_aa_snowman_hits:OnAttackLanded(e)
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or parent:IsNull() or not parent:IsAlive() or not e or e.target ~= parent then return end
 local attacker = e.attacker
 if not attacker or attacker:IsNull() or attacker:GetTeamNumber() == parent:GetTeamNumber() then return end
 if attacker.IsIllusion and attacker:IsIllusion() then return end
 if type(parent.wcOnSegmentHit) == "function" then
  pcall(parent.wcOnSegmentHit, attacker, self)
  return
 end
 local nextHp = (parent:GetHealth() or 1) - 1
 if nextHp <= 0 then
  self._allowKill = true
  parent:ForceKill(false)
 else
  parent:SetHealth(nextHp)
 end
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
function modifier_wc_boss_frozen:GetEffectName()
 return "particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf"
end
function modifier_wc_boss_frozen:GetEffectAttachType()
 return PATTACH_ABSORIGIN_FOLLOW
end
function modifier_wc_boss_frozen:OnCreated()
 if not IsServer or not IsServer() then return end
 local p = self:GetParent()
 if p and not p:IsNull() and p.EmitSound then
  pcall(function() p:EmitSound("hero_Crystal.frostbite") end)
 end
end
function modifier_wc_boss_frozen:CheckState()
 return { [MODIFIER_STATE_STUNNED] = true, [MODIFIER_STATE_FROZEN] = true }
end

-- Jakiro Liquid Fire burn DoT + attack speed slow (-40 AS, 4s default, KB §2.4.5).
modifier_wc_jakiro_liquid_fire = class({})
function modifier_wc_jakiro_liquid_fire:IsHidden() return false end
function modifier_wc_jakiro_liquid_fire:IsDebuff() return true end
function modifier_wc_jakiro_liquid_fire:IsPurgable() return true end
function modifier_wc_jakiro_liquid_fire:GetTexture() return "jakiro_liquid_fire" end
function modifier_wc_jakiro_liquid_fire:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 self.dps = tonumber(kv and kv.dps) or 30
 local asSlow = math.abs(math.floor(tonumber(kv and kv.as_slow) or -40))
 self:SetStackCount(asSlow > 0 and asSlow or 40)
 self:StartIntervalThink(0.5)
end
function modifier_wc_jakiro_liquid_fire:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 self.dps = tonumber(kv and kv.dps) or self.dps or 30
 local asSlow = math.abs(math.floor(tonumber(kv and kv.as_slow) or -40))
 self:SetStackCount(asSlow > 0 and asSlow or 40)
end
function modifier_wc_jakiro_liquid_fire:OnIntervalThink()
 if not IsServer or not IsServer() then return end
 local p = self:GetParent()
 if not p or p:IsNull() or not p:IsAlive() then
  self:StartIntervalThink(-1)
  self:Destroy()
  return
 end
 local c = self:GetCaster()
 local attacker = (c and not c:IsNull()) and c or p
 ApplyDamage({
  victim = p,
  attacker = attacker,
  damage = (self.dps or 30) * 0.5,
  damage_type = DAMAGE_TYPE_MAGICAL,
  damage_flags = DOTA_DAMAGE_FLAG_NONE,
 })
end
function modifier_wc_jakiro_liquid_fire:DeclareFunctions()
 return { MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT }
end
function modifier_wc_jakiro_liquid_fire:GetModifierAttackSpeedBonus_Constant()
 local s = self:GetStackCount() or 0
 return s > 0 and -s or -40
end

-- Jakiro Liquid Frost movement speed slow (-25% MS, 4s default, KB §2.4.5).
modifier_wc_jakiro_liquid_frost = class({})
function modifier_wc_jakiro_liquid_frost:IsHidden() return false end
function modifier_wc_jakiro_liquid_frost:IsDebuff() return true end
function modifier_wc_jakiro_liquid_frost:IsPurgable() return true end
function modifier_wc_jakiro_liquid_frost:GetTexture() return "jakiro_liquid_ice" end
function modifier_wc_jakiro_liquid_frost:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -25))
 self:SetStackCount(msSlow > 0 and msSlow or 25)
end
function modifier_wc_jakiro_liquid_frost:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -25))
 self:SetStackCount(msSlow > 0 and msSlow or 25)
end
function modifier_wc_jakiro_liquid_frost:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_jakiro_liquid_frost:GetModifierMoveSpeedBonus_Percentage()
 local s = self:GetStackCount() or 0
 return s > 0 and -s or -25
end

-- Jakiro Dual Breath residual burn DoT.
modifier_wc_jakiro_dual_breath_burn = class({})
function modifier_wc_jakiro_dual_breath_burn:IsHidden() return false end
function modifier_wc_jakiro_dual_breath_burn:IsDebuff() return true end
function modifier_wc_jakiro_dual_breath_burn:IsPurgable() return true end
function modifier_wc_jakiro_dual_breath_burn:GetTexture() return "jakiro_dual_breath" end
function modifier_wc_jakiro_dual_breath_burn:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 self.dps = tonumber(kv and kv.dps) or 35
 self:StartIntervalThink(0.5)
end
function modifier_wc_jakiro_dual_breath_burn:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 self.dps = tonumber(kv and kv.dps) or self.dps or 35
end
function modifier_wc_jakiro_dual_breath_burn:OnIntervalThink()
 if not IsServer or not IsServer() then return end
 local p = self:GetParent()
 if not p or p:IsNull() or not p:IsAlive() then
  self:StartIntervalThink(-1)
  self:Destroy()
  return
 end
 local c = self:GetCaster()
 local attacker = (c and not c:IsNull()) and c or p
 ApplyDamage({
  victim = p,
  attacker = attacker,
  damage = (self.dps or 35) * 0.5,
  damage_type = DAMAGE_TYPE_MAGICAL,
  damage_flags = DOTA_DAMAGE_FLAG_NONE,
 })
end

-- Jakiro Dual Breath chill slow (-25% MS / -25 AS).
modifier_wc_jakiro_dual_breath_slow = class({})
function modifier_wc_jakiro_dual_breath_slow:IsHidden() return false end
function modifier_wc_jakiro_dual_breath_slow:IsDebuff() return true end
function modifier_wc_jakiro_dual_breath_slow:IsPurgable() return true end
function modifier_wc_jakiro_dual_breath_slow:GetTexture() return "jakiro_dual_breath" end
function modifier_wc_jakiro_dual_breath_slow:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -25))
 self:SetStackCount(msSlow > 0 and msSlow or 25)
end
function modifier_wc_jakiro_dual_breath_slow:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -25))
 self:SetStackCount(msSlow > 0 and msSlow or 25)
end
function modifier_wc_jakiro_dual_breath_slow:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
 }
end
function modifier_wc_jakiro_dual_breath_slow:GetModifierMoveSpeedBonus_Percentage()
 local s = self:GetStackCount() or 0
 return s > 0 and -s or -25
end
function modifier_wc_jakiro_dual_breath_slow:GetModifierAttackSpeedBonus_Constant()
 return -25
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

-- AA Snowman Ice Vortex movement-slow debuff (Owner Pkg5 §9, Client-VM safe pure constant).
modifier_wc_aa_vortex_slow = class({})
function modifier_wc_aa_vortex_slow:IsHidden() return false end
function modifier_wc_aa_vortex_slow:IsDebuff() return true end
function modifier_wc_aa_vortex_slow:IsPurgable() return true end
function modifier_wc_aa_vortex_slow:GetTexture() return "ancient_apparition_ice_vortex" end
function modifier_wc_aa_vortex_slow:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_aa_vortex_slow:GetModifierMoveSpeedBonus_Percentage()
 return -20
end

-- Runtime disarm for AA boss so all basic attacks are strictly non-homing Mini Ice Blasts (Owner Pkg5 §9).
modifier_wc_aa_boss_disarm = class({})
function modifier_wc_aa_boss_disarm:IsHidden() return true end
function modifier_wc_aa_boss_disarm:IsDebuff() return false end
function modifier_wc_aa_boss_disarm:IsPurgable() return false end
function modifier_wc_aa_boss_disarm:CheckState()
 return { [MODIFIER_STATE_DISARMED] = true }
end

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

-- Moving Black Hole hold/disable modifier (KB §2.4.6): visibly disables and flails heroes inside the vortex.
modifier_wc_enigma_blackhole_pull = class({})
function modifier_wc_enigma_blackhole_pull:IsHidden() return false end
function modifier_wc_enigma_blackhole_pull:IsDebuff() return true end
function modifier_wc_enigma_blackhole_pull:IsPurgable() return false end
function modifier_wc_enigma_blackhole_pull:GetTexture() return "enigma_black_hole" end
function modifier_wc_enigma_blackhole_pull:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_COMMAND_RESTRICTED] = true,
 }
end
function modifier_wc_enigma_blackhole_pull:DeclareFunctions()
 return { MODIFIER_PROPERTY_OVERRIDE_ANIMATION }
end
function modifier_wc_enigma_blackhole_pull:GetOverrideAnimation()
 return ACT_DOTA_FLAIL
end

-- Razor Plasma Field slow debuff (-25% MS, 1.5s default, KB §2.4.7).
modifier_wc_razor_plasma_slow = class({})
function modifier_wc_razor_plasma_slow:IsHidden() return false end
function modifier_wc_razor_plasma_slow:IsDebuff() return true end
function modifier_wc_razor_plasma_slow:IsPurgable() return true end
function modifier_wc_razor_plasma_slow:GetTexture() return "razor_plasma_field" end
function modifier_wc_razor_plasma_slow:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -25))
 self:SetStackCount(msSlow > 0 and msSlow or 25)
end
function modifier_wc_razor_plasma_slow:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -25))
 self:SetStackCount(msSlow > 0 and msSlow or 25)
end
function modifier_wc_razor_plasma_slow:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_razor_plasma_slow:GetModifierMoveSpeedBonus_Percentage()
 local s = self:GetStackCount() or 0
 return s > 0 and -s or -25
end

-- Razor Generator channeling Static Link (KB §2.4.7): untargetable & attack-immune while active, not invulnerable.
-- Visually tinted bright cyan-blue while protected; restored to warm amber when free/attackable.
modifier_wc_razor_gen_channeling = class({})
function modifier_wc_razor_gen_channeling:IsHidden() return false end
function modifier_wc_razor_gen_channeling:IsDebuff() return false end
function modifier_wc_razor_gen_channeling:IsPurgable() return false end
function modifier_wc_razor_gen_channeling:GetTexture() return "razor_static_link" end
function modifier_wc_razor_gen_channeling:OnCreated()
 if not IsServer or not IsServer() then return end
 local p = self:GetParent()
 if p and not p:IsNull() and p.SetRenderColor then
  p:SetRenderColor(100, 210, 255)
 end
end
function modifier_wc_razor_gen_channeling:OnDestroy()
 if not IsServer or not IsServer() then return end
 local p = self:GetParent()
 if p and not p:IsNull() and p:IsAlive() and p.SetRenderColor then
  p:SetRenderColor(255, 195, 110)
 end
end
function modifier_wc_razor_gen_channeling:CheckState()
 return {
  [MODIFIER_STATE_ATTACK_IMMUNE] = true,
  [MODIFIER_STATE_UNTARGETABLE] = true,
 }
end

-- Native basic-attack hook for Razor's Chained Basic Attack (KB §2.4.7):
-- Triggers Razor's generator network pulse only when Razor lands a real basic attack on an enemy hero (non-recursive).
modifier_wc_razor_chain_proc = class({})
function modifier_wc_razor_chain_proc:IsHidden() return true end
function modifier_wc_razor_chain_proc:IsDebuff() return false end
function modifier_wc_razor_chain_proc:IsPurgable() return false end
function modifier_wc_razor_chain_proc:DeclareFunctions()
 return { MODIFIER_EVENT_ON_ATTACK_LANDED }
end
function modifier_wc_razor_chain_proc:OnAttackLanded(e)
 if not IsServer() then return end
 local parent = self:GetParent()
 if not parent or parent:IsNull() or not parent:IsAlive() or not e or e.attacker ~= parent then return end
 local target = e.target
 if not target or target:IsNull() or not target:IsAlive() then return end
 if target:GetTeamNumber() == parent:GetTeamNumber() then return end
 if target.IsHero and not target:IsHero() then return end
 if parent._wcChainProcGuard then return end
 if type(parent.wcOnAttackLanded) == "function" then
  parent._wcChainProcGuard = true
  pcall(parent.wcOnAttackLanded, target)
  parent._wcChainProcGuard = false
 end
end

-- AA Snowman death Crystal Nova debuff: MS & AS slow ONLY (strictly NOT Frostbite root, Dec 28 §3.4).
modifier_wc_aa_crystal_nova_slow = class({})
function modifier_wc_aa_crystal_nova_slow:IsHidden() return false end
function modifier_wc_aa_crystal_nova_slow:IsDebuff() return true end
function modifier_wc_aa_crystal_nova_slow:IsPurgable() return true end
function modifier_wc_aa_crystal_nova_slow:GetTexture() return "crystal_maiden_crystal_nova" end
function modifier_wc_aa_crystal_nova_slow:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -30))
 self:SetStackCount(msSlow > 0 and msSlow or 30)
 local rawAs = kv and tonumber(kv.as_slow)
 self.asSlow = rawAs ~= nil and math.abs(math.floor(rawAs)) or 30
end
function modifier_wc_aa_crystal_nova_slow:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -30))
 self:SetStackCount(msSlow > 0 and msSlow or 30)
 local rawAs = kv and tonumber(kv.as_slow)
 self.asSlow = rawAs ~= nil and math.abs(math.floor(rawAs)) or 30
end
function modifier_wc_aa_crystal_nova_slow:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
 }
end
function modifier_wc_aa_crystal_nova_slow:GetModifierMoveSpeedBonus_Percentage()
 local s = self:GetStackCount() or 0
 return s > 0 and -s or -30
end
function modifier_wc_aa_crystal_nova_slow:GetModifierAttackSpeedBonus_Constant()
 if self.asSlow ~= nil then
  return -self.asSlow
 end
 return -30
end

-- AA Big Ice Blast self-flight state (hidden/invulnerable/untargetable during projectile transit).
modifier_wc_aa_ice_blast_flight = class({})
function modifier_wc_aa_ice_blast_flight:IsHidden() return true end
function modifier_wc_aa_ice_blast_flight:IsDebuff() return false end
function modifier_wc_aa_ice_blast_flight:IsPurgable() return false end
function modifier_wc_aa_ice_blast_flight:CheckState()
 return {
  [MODIFIER_STATE_INVULNERABLE] = true,
  [MODIFIER_STATE_UNTARGETABLE] = true,
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
  [MODIFIER_STATE_UNSELECTABLE] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_ROOTED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end
function modifier_wc_aa_ice_blast_flight:OnDestroy()
 if IsServer and IsServer() then
  local parent = self:GetParent()
  if parent and not parent:IsNull() and parent.RemoveNoDraw then
   parent:RemoveNoDraw()
  end
 end
end

-- Runtime disarm for Jakiro boss so every basic attack is an alternating Fire/Ice projectile trail (Dec 28 §3.5).
modifier_wc_jakiro_disarm = class({})
function modifier_wc_jakiro_disarm:IsHidden() return true end
function modifier_wc_jakiro_disarm:IsDebuff() return false end
function modifier_wc_jakiro_disarm:IsPurgable() return false end
function modifier_wc_jakiro_disarm:CheckState()
 return { [MODIFIER_STATE_DISARMED] = true }
end

-- Jakiro basic Ice trail (Invoker Ice Wall style): movement slow ONLY, strictly NO STUN (Dec 28 §3.5).
modifier_wc_jakiro_ice_wall_slow = class({})
function modifier_wc_jakiro_ice_wall_slow:IsHidden() return false end
function modifier_wc_jakiro_ice_wall_slow:IsDebuff() return true end
function modifier_wc_jakiro_ice_wall_slow:IsPurgable() return true end
function modifier_wc_jakiro_ice_wall_slow:GetTexture() return "invoker_ice_wall" end
function modifier_wc_jakiro_ice_wall_slow:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -35))
 self:SetStackCount(msSlow > 0 and msSlow or 35)
end
function modifier_wc_jakiro_ice_wall_slow:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 local msSlow = math.abs(math.floor(tonumber(kv and kv.ms_slow) or -35))
 self:SetStackCount(msSlow > 0 and msSlow or 35)
end
function modifier_wc_jakiro_ice_wall_slow:DeclareFunctions()
 return { MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE }
end
function modifier_wc_jakiro_ice_wall_slow:GetModifierMoveSpeedBonus_Percentage()
 local s = self:GetStackCount() or 0
 return s > 0 and -s or -35
end

-- Jakiro circular Icarus Dive flight state (no unit collision + disarmed while drawing ring).
modifier_wc_jakiro_dive_flight = class({})
function modifier_wc_jakiro_dive_flight:IsHidden() return true end
function modifier_wc_jakiro_dive_flight:IsDebuff() return false end
function modifier_wc_jakiro_dive_flight:IsPurgable() return false end
function modifier_wc_jakiro_dive_flight:CheckState()
 return {
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
  [MODIFIER_STATE_DISARMED] = true,
 }
end

-- Razor Ball Lightning recovery flight / hosted-inside-generator state (invulnerable & untargetable while hosted).
modifier_wc_razor_ball_flight = class({})
function modifier_wc_razor_ball_flight:IsHidden() return false end
function modifier_wc_razor_ball_flight:IsDebuff() return false end
function modifier_wc_razor_ball_flight:IsPurgable() return false end
function modifier_wc_razor_ball_flight:GetTexture() return "storm_spirit_ball_lightning" end
function modifier_wc_razor_ball_flight:CheckState()
 return {
  [MODIFIER_STATE_INVULNERABLE] = true,
  [MODIFIER_STATE_UNTARGETABLE] = true,
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
  [MODIFIER_STATE_UNSELECTABLE] = true,
  [MODIFIER_STATE_DISARMED] = true,
  [MODIFIER_STATE_ROOTED] = true,
  [MODIFIER_STATE_NO_UNIT_COLLISION] = true,
 }
end
function modifier_wc_razor_ball_flight:OnDestroy()
 if IsServer and IsServer() then
  local parent = self:GetParent()
  if parent and not parent:IsNull() and parent.RemoveNoDraw then
   parent:RemoveNoDraw()
  end
 end
end

-- Razor non-occupied generators blocked during Ball Lightning recovery phase (Dec 28 §3.7).
modifier_wc_razor_gen_blocked = class({})
function modifier_wc_razor_gen_blocked:IsHidden() return false end
function modifier_wc_razor_gen_blocked:IsDebuff() return false end
function modifier_wc_razor_gen_blocked:IsPurgable() return false end
function modifier_wc_razor_gen_blocked:GetTexture() return "razor_static_link" end
function modifier_wc_razor_gen_blocked:CheckState()
 return {
  [MODIFIER_STATE_ATTACK_IMMUNE] = true,
  [MODIFIER_STATE_UNTARGETABLE] = true,
  [MODIFIER_STATE_DISARMED] = true,
 }
end

-- Razor self-inflicted punish stun when players destroy the node currently hosting Razor (Dec 28 §3.7).
-- Applied with caster = Razor so BossImmunity same-team bypass cleanly allows this intentional mechanic break.
modifier_wc_razor_overload_stun = class({})
function modifier_wc_razor_overload_stun:IsHidden() return false end
function modifier_wc_razor_overload_stun:IsDebuff() return true end
function modifier_wc_razor_overload_stun:IsPurgable() return false end
function modifier_wc_razor_overload_stun:GetTexture() return "razor_unstable_current" end
function modifier_wc_razor_overload_stun:CheckState()
 return { [MODIFIER_STATE_STUNNED] = true }
end
