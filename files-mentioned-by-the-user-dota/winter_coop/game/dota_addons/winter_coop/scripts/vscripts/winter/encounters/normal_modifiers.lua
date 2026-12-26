-- Unified Lua modifiers for Normal Encounters #3-#7 and #9 (Trolls, Stone, Winged, Bears, Meepo, Forest).
-- Linked via scripts/vscripts/wc_encounters.lua.
local M={}

-- =========================================================================
-- Encounter #6: Bear Den (Hibernation, Clap Slow, Fury Swipes, Enrage)
-- =========================================================================

-- Watcher passive on all bears: triggers one-time hibernation at <=15% HP (§2.3.6).
modifier_wc_bear_hibernation_watch=class({})
function modifier_wc_bear_hibernation_watch:IsHidden() return true end
function modifier_wc_bear_hibernation_watch:IsPurgable() return false end
function modifier_wc_bear_hibernation_watch:DeclareFunctions()
 return {MODIFIER_EVENT_ON_TAKEDAMAGE}
end
function modifier_wc_bear_hibernation_watch:OnTakeDamage(e)
 if not IsServer() then return end
 local parent=self:GetParent()
 if not parent or parent:IsNull() or e.unit~=parent or not parent:IsAlive() then return end
 if parent.wcHibernated then return end
 local hpPct=parent:GetHealthPercent()
 if hpPct<=15 and hpPct>0 then
  parent.wcHibernated=true
  local regen=parent.wcHibernateRegen or 35
  local wake=parent.wcHibernateWakeDmg or 220
  local dur=parent.wcHibernateDur or 10
  parent:AddNewModifier(parent,nil,"modifier_wc_bear_hibernation",{duration=dur,regen=regen,wake=wake})
  local EM=GameRules and GameRules.WinterEncounters
  if EM and EM.events then
   EM.events:emit("bear_hibernation_started",{unit=parent,kind=parent.wc,regen=regen,wakeThreshold=wake})
  end
 end
end

-- Active hibernation: cannot move/attack/cast; increased NATURAL HP regen (NOT heal, NOT invulnerable);
-- wakes up only when accumulated damage reaches wakeThreshold (§2.3.6).
modifier_wc_bear_hibernation=class({})
function modifier_wc_bear_hibernation:IsHidden() return false end
function modifier_wc_bear_hibernation:IsDebuff() return false end
function modifier_wc_bear_hibernation:IsPurgable() return false end
function modifier_wc_bear_hibernation:GetEffectName() return "particles/generic_gameplay/generic_sleep.vpcf" end
function modifier_wc_bear_hibernation:GetEffectAttachType() return PATTACH_OVERHEAD_FOLLOW end
function modifier_wc_bear_hibernation:OnCreated(kv)
 self.regen=(kv and tonumber(kv.regen)) or 35
 self.wake=(kv and tonumber(kv.wake)) or 220
 self.accum=0
 if IsServer() then
  local p=self:GetParent()
  if p and not p:IsNull() then
   p.wcBusy=true
   if p.Stop then p:Stop() end
  end
 end
end
function modifier_wc_bear_hibernation:OnDestroy()
 if IsServer() then
  local p=self:GetParent()
  if p and not p:IsNull() then p.wcBusy=false end
  local EM=GameRules and GameRules.WinterEncounters
  if EM and EM.events then
   EM.events:emit("bear_hibernation_ended",{unit=p,accumDamage=self.accum})
  end
 end
end
function modifier_wc_bear_hibernation:CheckState()
 return {[MODIFIER_STATE_STUNNED]=true}
end
function modifier_wc_bear_hibernation:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
  MODIFIER_EVENT_ON_TAKEDAMAGE,
 }
end
function modifier_wc_bear_hibernation:GetModifierConstantHealthRegen() return self.regen or 35 end
function modifier_wc_bear_hibernation:OnTakeDamage(e)
 if not IsServer() then return end
 local p=self:GetParent()
 if not p or p:IsNull() or e.unit~=p then return end
 self.accum=(self.accum or 0)+(e.damage or 0)
 if self.accum>=(self.wake or 220) then
  self:Destroy()
 end
end

modifier_wc_bear_clap_slow=class({})
function modifier_wc_bear_clap_slow:IsHidden() return false end
function modifier_wc_bear_clap_slow:IsDebuff() return true end
function modifier_wc_bear_clap_slow:IsPurgable() return true end
function modifier_wc_bear_clap_slow:DeclareFunctions()
 return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT}
end
function modifier_wc_bear_clap_slow:GetModifierMoveSpeedBonus_Percentage() return -35 end
function modifier_wc_bear_clap_slow:GetModifierAttackSpeedBonus_Constant() return -30 end

-- Captain Ursa: Fury Swipes passive attacker + stackable debuff on victim
modifier_wc_ursa_fury_attacker=class({})
function modifier_wc_ursa_fury_attacker:IsHidden() return true end
function modifier_wc_ursa_fury_attacker:IsPurgable() return false end
function modifier_wc_ursa_fury_attacker:DeclareFunctions() return {MODIFIER_EVENT_ON_ATTACK_LANDED} end
function modifier_wc_ursa_fury_attacker:OnAttackLanded(e)
 if not IsServer() then return end
 local p=self:GetParent()
 if not p or p:IsNull() or e.attacker~=p or not e.target or e.target:IsNull() or not e.target:IsAlive() then return end
 local mod=e.target:FindModifierByName("modifier_wc_ursa_fury_swipes")
 if not mod then
  mod=e.target:AddNewModifier(p,nil,"modifier_wc_ursa_fury_swipes",{duration=12})
 end
 if mod then
  mod:SetDuration(12,true)
  mod:IncrementStackCount()
  local stacks=mod:GetStackCount()
  local bonus=stacks*(p.wcFuryPerStack or 18)
  ApplyDamage({victim=e.target,attacker=p,damage=bonus,damage_type=DAMAGE_TYPE_PHYSICAL})
 end
end

modifier_wc_ursa_fury_swipes=class({})
function modifier_wc_ursa_fury_swipes:IsHidden() return false end
function modifier_wc_ursa_fury_swipes:IsDebuff() return true end
function modifier_wc_ursa_fury_swipes:IsPurgable() return false end
function modifier_wc_ursa_fury_swipes:GetEffectName() return "particles/units/heroes/hero_ursa/ursa_fury_swipes_debuff.vpcf" end
function modifier_wc_ursa_fury_swipes:GetEffectAttachType() return PATTACH_OVERHEAD_FOLLOW end

modifier_wc_ursa_enrage=class({})
function modifier_wc_ursa_enrage:IsHidden() return false end
function modifier_wc_ursa_enrage:IsDebuff() return false end
function modifier_wc_ursa_enrage:IsPurgable() return false end
function modifier_wc_ursa_enrage:GetEffectName() return "particles/units/heroes/hero_ursa/ursa_enrage_buff.vpcf" end
function modifier_wc_ursa_enrage:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function modifier_wc_ursa_enrage:DeclareFunctions()
 return {MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING}
end
function modifier_wc_ursa_enrage:GetModifierIncomingDamage_Percentage() return -60 end
function modifier_wc_ursa_enrage:GetModifierStatusResistanceStacking() return 50 end

-- =========================================================================
-- Encounter #3: Trolls (Voodoo Aura 50% R, Ground Net Root, Thief Jinada)
-- =========================================================================

modifier_wc_troll_net_root=class({})
function modifier_wc_troll_net_root:IsHidden() return false end
function modifier_wc_troll_net_root:IsDebuff() return true end
function modifier_wc_troll_net_root:IsPurgable() return true end
function modifier_wc_troll_net_root:GetEffectName() return "particles/units/heroes/hero_meepo/meepo_earthbind.vpcf" end
function modifier_wc_troll_net_root:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function modifier_wc_troll_net_root:CheckState() return {[MODIFIER_STATE_ROOTED]=true} end

modifier_wc_troll_thief_flee=class({})
function modifier_wc_troll_thief_flee:IsHidden() return false end
function modifier_wc_troll_thief_flee:IsDebuff() return false end
function modifier_wc_troll_thief_flee:IsPurgable() return false end
function modifier_wc_troll_thief_flee:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_troll_thief_flee:GetModifierMoveSpeedBonus_Percentage() return 30 end

-- =========================================================================
-- Encounter #4: Stone Giants (Tiny Shrinking Grow Stages)
-- =========================================================================

modifier_wc_tiny_grow_stage=class({})
function modifier_wc_tiny_grow_stage:IsHidden() return false end
function modifier_wc_tiny_grow_stage:IsDebuff() return false end
function modifier_wc_tiny_grow_stage:IsPurgable() return false end
function modifier_wc_tiny_grow_stage:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,
  MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
  MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,
  MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,
 }
end
-- Stage 3 (largest): highest damage & range; Stage 0 (smallest): fastest speed & highest armor (§2.3.4)
function modifier_wc_tiny_grow_stage:GetModifierPreAttack_BonusDamage()
 local s=self:GetStackCount()
 return s*45
end
function modifier_wc_tiny_grow_stage:GetModifierAttackSpeedBonus_Constant()
 local s=self:GetStackCount()
 return (3-s)*45
end
function modifier_wc_tiny_grow_stage:GetModifierMoveSpeedBonus_Constant()
 local s=self:GetStackCount()
 return (3-s)*35
end
function modifier_wc_tiny_grow_stage:GetModifierPhysicalArmorBonus()
 local s=self:GetStackCount()
 return (3-s)*5
end
function modifier_wc_tiny_grow_stage:GetModifierAttackRangeBonus()
 local s=self:GetStackCount()
 return s*45
end

-- =========================================================================
-- Encounter #2: Ghosts / Winter Spirits (The Calling Slow & Spirit Siphon Slow)
-- =========================================================================

modifier_wc_calling_slow=class({})
function modifier_wc_calling_slow:IsHidden() return false end
function modifier_wc_calling_slow:IsDebuff() return true end
function modifier_wc_calling_slow:IsPurgable() return true end
function modifier_wc_calling_slow:GetTexture() return "muerta_the_calling" end
function modifier_wc_calling_slow:DeclareFunctions()
 return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE}
end
function modifier_wc_calling_slow:GetModifierMoveSpeedBonus_Percentage() return -15 end

modifier_wc_spirit_siphon_slow=class({})
function modifier_wc_spirit_siphon_slow:IsHidden() return false end
function modifier_wc_spirit_siphon_slow:IsDebuff() return true end
function modifier_wc_spirit_siphon_slow:IsPurgable() return true end
function modifier_wc_spirit_siphon_slow:GetTexture() return "death_prophet_spirit_siphon" end
function modifier_wc_spirit_siphon_slow:DeclareFunctions()
 return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE}
end
function modifier_wc_spirit_siphon_slow:GetModifierMoveSpeedBonus_Percentage() return -15 end

-- =========================================================================
-- Encounter #5: Winged Flock (Tornado Cyclone, Hawk 50% Slow, Helper State)
-- =========================================================================

modifier_wc_tornado_cyclone=class({})
function modifier_wc_tornado_cyclone:IsHidden() return false end
function modifier_wc_tornado_cyclone:IsDebuff() return true end
function modifier_wc_tornado_cyclone:IsPurgable() return true end
function modifier_wc_tornado_cyclone:GetEffectName() return "particles/units/heroes/hero_invoker/invoker_tornado_child.vpcf" end
function modifier_wc_tornado_cyclone:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function modifier_wc_tornado_cyclone:OnCreated(kv)
 self.landDmg=(kv and tonumber(kv.damage)) or 140
 self.sourceEnt=self:GetCaster()
 self._aborted=false
 if IsServer() then
  local dur=(kv and tonumber(kv.duration)) or (self.GetDuration and self:GetDuration()) or 0
  if dur>0 and GameRules and GameRules.GetGameTime then
   self.endAt=GameRules:GetGameTime()+dur
  end
  local EM=GameRules and GameRules.WinterEncounters
  self.hadActiveEncounter=(EM~=nil and EM.active~=nil and EM.active.active==true and EM.active.id=="winged")
 end
end
function modifier_wc_tornado_cyclone:OnDestroy()
 if not IsServer() then return end
 if self._aborted then return end
 local src=self.sourceEnt
 if not src or src:IsNull() or (src.IsAlive and not src:IsAlive()) then return end
 if self.hadActiveEncounter then
  local EM=GameRules and GameRules.WinterEncounters
  if not EM or not EM.active or not EM.active.active or EM.active.id~="winged" then return end
 end
 local earlyDispel=false
 if self.GetRemainingTime then
  local rem=self:GetRemainingTime()
  if type(rem)=="number" and rem>0.05 then earlyDispel=true end
 end
 if not earlyDispel and self.endAt and GameRules and GameRules.GetGameTime then
  if GameRules:GetGameTime()<self.endAt-0.05 then earlyDispel=true end
 end
 if earlyDispel then return end
 local p=self:GetParent()
 if p and not p:IsNull() and p:IsAlive() and (self.landDmg or 0)>0 then
  ApplyDamage({victim=p,attacker=src,damage=self.landDmg,damage_type=DAMAGE_TYPE_MAGICAL})
 end
end
function modifier_wc_tornado_cyclone:CheckState()
 return {[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true}
end
function modifier_wc_tornado_cyclone:DeclareFunctions()
 return {MODIFIER_PROPERTY_VISUAL_Z_DELTA,MODIFIER_PROPERTY_OVERRIDE_ANIMATION}
end
function modifier_wc_tornado_cyclone:GetVisualZDelta() return 240 end
function modifier_wc_tornado_cyclone:GetOverrideAnimation() return ACT_DOTA_FLAIL end

modifier_wc_hawk_slow=class({})
function modifier_wc_hawk_slow:IsHidden() return false end
function modifier_wc_hawk_slow:IsDebuff() return true end
function modifier_wc_hawk_slow:IsPurgable() return true end
function modifier_wc_hawk_slow:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_hawk_slow:GetModifierMoveSpeedBonus_Percentage() return -50 end

modifier_wc_enc_helper_fly=class({})
function modifier_wc_enc_helper_fly:IsHidden() return true end
function modifier_wc_enc_helper_fly:IsPurgable() return false end
function modifier_wc_enc_helper_fly:CheckState()
 return {
  [MODIFIER_STATE_INVULNERABLE]=true,
  [MODIFIER_STATE_NO_HEALTH_BAR]=true,
  [MODIFIER_STATE_UNSELECTABLE]=true,
  [MODIFIER_STATE_NO_UNIT_COLLISION]=true,
  [MODIFIER_STATE_ATTACK_IMMUNE]=true,
  [MODIFIER_STATE_MAGIC_IMMUNE]=true,
  [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true,
 }
end

-- =========================================================================
-- Encounter #9: Forest (Mushroom Rot Gas Slow)
-- =========================================================================

modifier_wc_mushroom_rot_slow=class({})
function modifier_wc_mushroom_rot_slow:IsHidden() return false end
function modifier_wc_mushroom_rot_slow:IsDebuff() return true end
function modifier_wc_mushroom_rot_slow:IsPurgable() return true end
function modifier_wc_mushroom_rot_slow:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_mushroom_rot_slow:GetModifierMoveSpeedBonus_Percentage() return -28 end

-- =========================================================================
-- Encounter #7: Meepo (MegaMeepo Stack Stage & Destructible Hole)
-- =========================================================================

modifier_wc_megameepo_stack=class({})
function modifier_wc_megameepo_stack:IsHidden() return false end
function modifier_wc_megameepo_stack:IsDebuff() return false end
function modifier_wc_megameepo_stack:IsPurgable() return false end
function modifier_wc_megameepo_stack:DeclareFunctions()
 return {MODIFIER_PROPERTY_MODEL_SCALE,MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE}
end
function modifier_wc_megameepo_stack:GetModifierModelScale()
 local s=self:GetStackCount()
 return math.max(0,(s-1)*18)
end
function modifier_wc_megameepo_stack:GetModifierPreAttack_BonusDamage()
 local s=self:GetStackCount()
 return math.max(0,(s-1)*24)
end

modifier_wc_meepo_hole=class({})
function modifier_wc_meepo_hole:IsHidden() return false end
function modifier_wc_meepo_hole:IsDebuff() return false end
function modifier_wc_meepo_hole:IsPurgable() return false end
function modifier_wc_meepo_hole:CheckState()
 return {[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true}
end

function M.init()
 for _,name in ipairs({
  "modifier_wc_bear_hibernation_watch",
  "modifier_wc_bear_hibernation",
  "modifier_wc_bear_clap_slow",
  "modifier_wc_ursa_fury_attacker",
  "modifier_wc_ursa_fury_swipes",
  "modifier_wc_ursa_enrage",
  "modifier_wc_troll_net_root",
  "modifier_wc_troll_thief_flee",
  "modifier_wc_tiny_grow_stage",
  "modifier_wc_calling_slow",
  "modifier_wc_spirit_siphon_slow",
  "modifier_wc_tornado_cyclone",
  "modifier_wc_hawk_slow",
  "modifier_wc_enc_helper_fly",
  "modifier_wc_mushroom_rot_slow",
  "modifier_wc_megameepo_stack",
  "modifier_wc_meepo_hole",
 }) do
  LinkLuaModifier(name,"wc_encounters",LUA_MODIFIER_MOTION_NONE)
 end
end

return M
