-- Modifiers for Boss 2.4.1: Ogre Brute & Ogre Frostmage.
local C=require("winter.bosses.ogre_duo_cfg")
local M={}

-- 1. Ogre Brute passive AoE basic attack (hits heroes in area AND intentionally hits Frostmage).
modifier_wc_ogre_brute_cleave=class({})
local Cleave=modifier_wc_ogre_brute_cleave
function Cleave:IsHidden() return true end
function Cleave:IsPurgable() return false end
function Cleave:DeclareFunctions() return {MODIFIER_EVENT_ON_ATTACK_LANDED} end
function Cleave:OnAttackLanded(e)
 if not IsServer() then return end
 local brute=self:GetParent()
 if e.attacker~=brute or not e.target or e.target:IsNull() or not brute:IsAlive() then return end
 local impactPos=e.target:GetAbsOrigin()
 local radius=C.brute.basicAoeRadius
 local baseDmg=e.original_damage or e.damage or brute:GetAverageTrueAttackDamage(e.target)
 local splashDmg=baseDmg*C.brute.basicAoeDamagePct
 local fx=ParticleManager:CreateParticle(C.assets.slam,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,impactPos)
 ParticleManager:SetParticleControl(fx,1,Vector(radius,radius,radius))
 ParticleManager:ReleaseParticleIndex(fx)
 brute:EmitSound(C.assets.smashSound)
 -- Damage all heroes in AoE (excluding primary target to avoid double-hitting it)
 local heroes=FindUnitsInRadius(brute:GetTeamNumber(),impactPos,nil,radius,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,FIND_ANY_ORDER,false)
 for _,u in ipairs(heroes) do
  if u and not u:IsNull() and u:IsAlive() and u~=e.target then
   ApplyDamage({victim=u,attacker=brute,damage=splashDmg,damage_type=DAMAGE_TYPE_PHYSICAL})
  end
 end
 -- Intentional friendly-fire boss interaction: check if Ogre Frostmage is inside the smash AoE
 local cb=brute.wcOgreOnBruteAreaHit
 if cb then
  pcall(cb,impactPos,radius,baseDmg*C.brute.friendlyDamageFactor,"basic_aoe")
 end
end

-- 2. Single transferable Frost Shield (Neutral Ogre Ice Armor reference).
modifier_wc_ogre_frost_shield=class({})
local Shield=modifier_wc_ogre_frost_shield
function Shield:IsHidden() return false end
function Shield:IsPurgable() return false end
function Shield:GetTexture() return "ogre_magi_frost_armor" end
function Shield:GetEffectName() return C.assets.frostShield end
function Shield:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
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
  "modifier_wc_ogre_brute_cleave",
  "modifier_wc_ogre_frost_shield",
  "modifier_wc_ogre_frost_slow",
  "modifier_wc_ogre_channel",
 }) do
  LinkLuaModifier(name,"wc_ogre_duo",LUA_MODIFIER_MOTION_NONE)
 end
end

return M
