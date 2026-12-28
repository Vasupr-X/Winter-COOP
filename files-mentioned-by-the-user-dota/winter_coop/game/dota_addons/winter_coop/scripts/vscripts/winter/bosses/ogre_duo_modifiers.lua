-- Modifiers for Boss 2.4.1: Ogre Brute & Ogre Frostmage.
-- Client-VM safe: ZERO top-level require() calls or Valve enum reads.
local DEFAULT_CFG={
 shieldArmor=12,
 shieldSlowMS=-25,
 shieldSlowAS=-25,
 shieldSlowDuration=3.0,
 enrageAttackSpeed=60,
 armorStatus="particles/status_fx/status_effect_frost_armor.vpcf",
 frostShield="particles/neutral_fx/ogre_magi_frost_armor.vpcf",
 frostNova="particles/units/heroes/hero_lich/lich_frost_nova.vpcf",
 frostbiteFx="particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf",
 coldEmbraceFx="particles/units/heroes/hero_winter_wyvern/wyvern_cold_embrace_buff.vpcf",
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

-- 5. Permanent Brute Enrage after Frostmage death (Dec 28 Delta §3.1).
modifier_wc_ogre_enrage=class({})
local Enrage=modifier_wc_ogre_enrage
function Enrage:IsHidden() return false end
function Enrage:IsPurgable() return false end
function Enrage:GetTexture() return "ogre_magi_bloodlust" end
function Enrage:DeclareFunctions()
 return {MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT}
end
function Enrage:GetModifierAttackSpeedBonus_Constant()
 local c=getCfg()
 return (c and c.brute and c.brute.enrageAttackSpeed) or DEFAULT_CFG.enrageAttackSpeed
end

-- 6. Frostbite debuff applied by Frostmage ice projectile and Frostbite pulses (2.0s [TRIAL_PARAM]).
modifier_wc_ogre_frostbite=class({})
local Fb=modifier_wc_ogre_frostbite
function Fb:IsHidden() return false end
function Fb:IsDebuff() return true end
function Fb:IsPurgable() return true end
function Fb:GetTexture() return "crystal_maiden_frostbite" end
function Fb:GetEffectName()
 local c=getCfg()
 return (c and c.assets and c.assets.frostbiteFx) or DEFAULT_CFG.frostbiteFx
end
function Fb:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function Fb:CheckState()
 return {
  [MODIFIER_STATE_ROOTED]=true,
  [MODIFIER_STATE_DISARMED]=true,
 }
end

-- 7. Intentional duo friendly-fire stun on Frostmage from Brute AoE smash (Dec 28 Delta §3.1).
modifier_wc_ogre_duo_stun=class({})
local DuoStun=modifier_wc_ogre_duo_stun
function DuoStun:IsHidden() return false end
function DuoStun:IsDebuff() return true end
function DuoStun:IsStunDebuff() return true end
function DuoStun:IsPurgable() return false end
function DuoStun:GetTexture() return "centaur_hoof_stomp" end
function DuoStun:GetEffectName() return "particles/generic_gameplay/generic_stunned.vpcf" end
function DuoStun:GetEffectAttachType() return PATTACH_OVERHEAD_FOLLOW end
function DuoStun:CheckState()
 return {[MODIFIER_STATE_STUNNED]=true}
end

-- 8. Auto Cold Embrace at <5% HP (3.0s, 25% max HP total heal = 8.33%/s, blocks PHYSICAL damage ONLY).
modifier_wc_ogre_cold_embrace=class({})
local CE=modifier_wc_ogre_cold_embrace
function CE:IsHidden() return false end
function CE:IsDebuff() return false end
function CE:IsPurgable() return false end
function CE:GetTexture() return "winter_wyvern_cold_embrace" end
function CE:GetEffectName()
 local c=getCfg()
 return (c and c.assets and c.assets.coldEmbraceFx) or DEFAULT_CFG.coldEmbraceFx
end
function CE:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function CE:CheckState()
 local states={}
 local stunEnum=rawget(_G,"MODIFIER_STATE_STUNNED")
 local frozenEnum=rawget(_G,"MODIFIER_STATE_FROZEN")
 if stunEnum~=nil then states[stunEnum]=true end
 if frozenEnum~=nil then states[frozenEnum]=true end
 return states
end
function CE:DeclareFunctions()
 local physBlock=rawget(_G,"MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL")
 if physBlock~=nil then return {physBlock} end
 return {}
end
function CE:GetAbsoluteNoDamagePhysical() return 1 end
function CE:OnCreated(kv)
 if not IsServer() then return end
 local c=getCfg()
 self._duration=math.max(0.1,tonumber(kv and kv.duration) or (c and c.mage and c.mage.coldEmbraceDuration) or 3.0)
 self._totalHealPct=math.max(0,tonumber(kv and kv.total_heal_pct) or (c and c.mage and c.mage.coldEmbraceTotalHealPct) or 25.0)
 self._tickInterval=math.max(0.05,tonumber(kv and kv.tick_interval) or (c and c.mage and c.mage.coldEmbraceTickInterval) or 0.25)
 self._elapsed=0
 if self.StartIntervalThink then self:StartIntervalThink(self._tickInterval) end
end
function CE:OnIntervalThink()
 if not IsServer() then return end
 local parent=self:GetParent()
 if not parent or (parent.IsNull and parent:IsNull()) or (parent.IsAlive and not parent:IsAlive()) then
  if self.StartIntervalThink then self:StartIntervalThink(-1) end
  if self.Destroy then self:Destroy() end
  return
 end
 local dur=self._duration or 3.0
 local step=math.min(self._tickInterval or 0.25,math.max(0,dur-(self._elapsed or 0)))
 if step>0 then
  self._elapsed=(self._elapsed or 0)+step
  local maxHp=(parent.GetMaxHealth and parent:GetMaxHealth()) or 0
  if maxHp>0 and parent.Heal then
   local amt=maxHp*((self._totalHealPct or 25.0)/100)*(step/dur)
   parent:Heal(amt,self:GetCaster() or parent)
  end
 end
 if (self._elapsed or 0)>=dur-1e-6 then
  if self.StartIntervalThink then self:StartIntervalThink(-1) end
  if self.Destroy then self:Destroy() end
 end
end
function CE:OnDestroy()
 if IsServer and IsServer() then
  if self.StartIntervalThink then self:StartIntervalThink(-1) end
  if type(self._wcOnDestroy)=="function" then
   local cb=self._wcOnDestroy
   self._wcOnDestroy=nil
   pcall(cb,self)
  end
 end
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
  "modifier_wc_ogre_enrage",
  "modifier_wc_ogre_frostbite",
  "modifier_wc_ogre_duo_stun",
  "modifier_wc_ogre_cold_embrace",
 }) do
  link(name,"winter/bosses/ogre_duo_modifiers",motionNone)
 end
end

return M
