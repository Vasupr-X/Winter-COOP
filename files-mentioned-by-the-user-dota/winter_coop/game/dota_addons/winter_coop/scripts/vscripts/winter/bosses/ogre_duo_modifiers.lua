-- Modifiers for Boss 2.4.1: Ogre Brute & Ogre Frostmage.
local C=require("winter.bosses.ogre_duo_cfg")
local M={}

-- Scripted swings and casts own facing until recovery. PerformAttack remains available.
modifier_wc_ogre_action_lock=class({})
function modifier_wc_ogre_action_lock:IsHidden() return true end
function modifier_wc_ogre_action_lock:IsPurgable() return false end
function modifier_wc_ogre_action_lock:DeclareFunctions()
 return {MODIFIER_PROPERTY_DISABLE_TURNING}
end
function modifier_wc_ogre_action_lock:GetModifierDisableTurning() return 1 end
function modifier_wc_ogre_action_lock:CheckState()
 return {[MODIFIER_STATE_ROOTED]=true}
end

-- 2. Single transferable Frost Shield (Neutral Ogre Ice Armor reference).
modifier_wc_ogre_frost_shield=class({})
local Shield=modifier_wc_ogre_frost_shield
function Shield:IsHidden() return false end
function Shield:IsPurgable() return false end
function Shield:GetTexture() return "ogre_magi_frost_armor" end
function Shield:GetStatusEffectName() return C.assets.armorStatus end
function Shield:StatusEffectPriority() return 10 end
function Shield:OnCreated()
 if not IsServer() then return end
 local u=self:GetParent()
 local fx=ParticleManager:CreateParticle(C.assets.frostShield,PATTACH_ABSORIGIN_FOLLOW,u)
 ParticleManager:SetParticleControlEnt(fx,0,u,PATTACH_POINT_FOLLOW,"attach_hitloc",u:GetAbsOrigin(),true)
 self:AddParticle(fx,false,false,-1,false,false)
end
function Shield:DeclareFunctions()
 return {MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,MODIFIER_EVENT_ON_ATTACK_LANDED}
end
function Shield:GetModifierPhysicalArmorBonus()
 return C.mage.shieldArmor
end
function Shield:OnAttackLanded(e)
 if not IsServer() then return end
 local parent=self:GetParent()
 if e.target~=parent or not e.attacker or e.attacker:IsNull() or not e.attacker:IsAlive() then return end
 if e.attacker:GetTeamNumber()==parent:GetTeamNumber() then return end
 e.attacker:AddNewModifier(parent,nil,"modifier_wc_ogre_frost_slow",{duration=C.mage.shieldSlowDuration})
end

-- 3. Frost Slow debuff applied to attackers hitting the shielded Ogre (and brief chill from push).
modifier_wc_ogre_frost_slow=class({})
local Slow=modifier_wc_ogre_frost_slow
function Slow:IsDebuff() return true end
function Slow:IsPurgable() return true end
function Slow:GetTexture() return "ogre_magi_frost_armor" end
function Slow:DeclareFunctions()
 return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT}
end
function Slow:GetModifierMoveSpeedBonus_Percentage() return C.mage.shieldSlowMS end
function Slow:GetModifierAttackSpeedBonus_Constant() return C.mage.shieldSlowAS end

-- 4. Ogre Frostmage channeling state during Heal Beam (cannot move, attack, or cast).
modifier_wc_ogre_channel=class({})
local Chan=modifier_wc_ogre_channel
function Chan:IsHidden() return false end
function Chan:IsPurgable() return false end
function Chan:GetTexture() return "pugna_life_drain" end
function Chan:CheckState()
 return {
  [MODIFIER_STATE_ROOTED]=true,
  [MODIFIER_STATE_DISARMED]=true,
 }
end

function M.init()
 for _,name in ipairs({
  "modifier_wc_ogre_action_lock",
  "modifier_wc_ogre_frost_shield",
  "modifier_wc_ogre_frost_slow",
  "modifier_wc_ogre_channel",
 }) do
  LinkLuaModifier(name,"wc_ogre_duo",LUA_MODIFIER_MOTION_NONE)
 end
end

return M
