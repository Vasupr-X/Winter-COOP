-- Modifiers for Boss 2.4.1: Ogre Brute & Ogre Frostmage.
-- Client-VM safe: ZERO top-level require() calls or Valve enum reads.
local DEFAULT_CFG={
 shieldArmor=12,
 shieldSlowMS=-25,
 shieldSlowAS=-25,
 shieldSlowDuration=3.0,
 armorStatus="particles/status_fx/status_effect_frost_armor.vpcf",
 frostShield="particles/neutral_fx/ogre_magi_frost_armor.vpcf",
 frostNova="particles/units/heroes/hero_lich/lich_frost_nova.vpcf",
 shieldHitSound="Hero_Lich.ChainFrostImpact.Hero",
}
local _serverCfg
local function getCfg()
 if IsServer and IsServer() then
  if not _serverCfg then
   local ok,mod=pcall(require,"winter.bosses.ogre_duo_cfg")
   if ok and type(mod)=="table" then _serverCfg=mod end
  end
  return _serverCfg
 end
 return nil
end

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
function Shield:GetStatusEffectName()
 local c=getCfg()
 return (c and c.assets and c.assets.armorStatus) or DEFAULT_CFG.armorStatus
end
function Shield:StatusEffectPriority() return 10 end
function Shield:OnCreated()
 if not IsServer() then return end
 local c=getCfg()
 local fxPath=(c and c.assets and c.assets.frostShield) or DEFAULT_CFG.frostShield
 local u=self:GetParent()
 local fx=ParticleManager:CreateParticle(fxPath,PATTACH_ABSORIGIN_FOLLOW,u)
 ParticleManager:SetParticleControlEnt(fx,0,u,PATTACH_POINT_FOLLOW,"attach_hitloc",u:GetAbsOrigin(),true)
 self:AddParticle(fx,false,false,-1,false,false)
 self._nextHitFxAt=0
end
function Shield:DeclareFunctions()
 return {MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS,MODIFIER_EVENT_ON_ATTACK_LANDED}
end
function Shield:GetModifierPhysicalArmorBonus()
 local c=getCfg()
 return (c and c.mage and c.mage.shieldArmor) or DEFAULT_CFG.shieldArmor
end
function Shield:OnAttackLanded(e)
 if not IsServer() then return end
 local parent=self:GetParent()
 if not e or e.target~=parent or not e.attacker or (e.attacker.IsNull and e.attacker:IsNull()) or (e.attacker.IsAlive and not e.attacker:IsAlive()) then return end
 if e.attacker.GetTeamNumber and parent.GetTeamNumber and e.attacker:GetTeamNumber()==parent:GetTeamNumber() then return end
 local c=getCfg()
 local slowDur=(c and c.mage and c.mage.shieldSlowDuration) or DEFAULT_CFG.shieldSlowDuration
 e.attacker:AddNewModifier(parent,nil,"modifier_wc_ogre_frost_slow",{duration=slowDur})
 local t=(GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
 if t>=(self._nextHitFxAt or 0) then
  self._nextHitFxAt=t+0.25
  if ParticleManager and e.attacker.GetAbsOrigin then
   local novaPath=(c and c.assets and c.assets.frostNova) or DEFAULT_CFG.frostNova
   local fx=ParticleManager:CreateParticle(novaPath,PATTACH_WORLDORIGIN,nil)
   ParticleManager:SetParticleControl(fx,0,e.attacker:GetAbsOrigin())
   ParticleManager:SetParticleControl(fx,1,Vector(100,100,100))
   ParticleManager:ReleaseParticleIndex(fx)
  end
  local snd=(c and c.assets and c.assets.shieldHitSound) or DEFAULT_CFG.shieldHitSound
  if e.attacker.EmitSound then e.attacker:EmitSound(snd) end
 end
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
function Slow:GetModifierMoveSpeedBonus_Percentage()
 local c=getCfg()
 return (c and c.mage and c.mage.shieldSlowMS) or DEFAULT_CFG.shieldSlowMS
end
function Slow:GetModifierAttackSpeedBonus_Constant()
 local c=getCfg()
 return (c and c.mage and c.mage.shieldSlowAS) or DEFAULT_CFG.shieldSlowAS
end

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
 local link=rawget(_G,"LinkLuaModifier") or LinkLuaModifier
 if type(link)~="function" then return end
 local motionNone=rawget(_G,"LUA_MODIFIER_MOTION_NONE")
 if motionNone==nil then motionNone=0 end
 for _,name in ipairs({
  "modifier_wc_ogre_action_lock",
  "modifier_wc_ogre_frost_shield",
  "modifier_wc_ogre_frost_slow",
  "modifier_wc_ogre_channel",
 }) do
  link(name,"wc_ogre_duo",motionNone)
 end
end

return M
