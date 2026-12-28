-- Lua modifiers for Boss 2.4.2 (Treant Protector — Босс леса).
-- Linked via scripts/vscripts/wc_treant.lua.
local C=require("winter.bosses.treant_cfg")

local M={}

-- 1. Nature's Guise stealth state during Ambush Phase (tree-walking + invisibility, no teleport).
modifier_wc_treant_guise=class({})
function modifier_wc_treant_guise:IsHidden() return false end
function modifier_wc_treant_guise:IsDebuff() return false end
function modifier_wc_treant_guise:IsPurgable() return false end
function modifier_wc_treant_guise:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_INVISIBILITY_LEVEL,
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
 }
end
function modifier_wc_treant_guise:GetModifierInvisibilityLevel() return 1 end
function modifier_wc_treant_guise:GetModifierMoveSpeedBonus_Percentage()
 return C.ambush.bonusMoveSpeedPct
end
function modifier_wc_treant_guise:CheckState()
 return {
  [MODIFIER_STATE_INVISIBLE]=true,
  [MODIFIER_STATE_ALLOW_PATHING_THROUGH_TREES]=true,
  [MODIFIER_STATE_NO_UNIT_COLLISION]=true,
 }
end

-- 2. Ambush strike root/entangle debuff applied on target hero when Treant strikes from stealth.
modifier_wc_treant_ambush_root=class({})
function modifier_wc_treant_ambush_root:IsHidden() return false end
function modifier_wc_treant_ambush_root:IsDebuff() return true end
function modifier_wc_treant_ambush_root:IsPurgable() return true end
function modifier_wc_treant_ambush_root:GetEffectName()
 return C.assets.particles.ambushRoot
end
function modifier_wc_treant_ambush_root:GetEffectAttachType()
 return PATTACH_ABSORIGIN_FOLLOW
end
function modifier_wc_treant_ambush_root:CheckState()
 return {
  [MODIFIER_STATE_ROOTED]=true,
 }
end

-- 3. Reinforced Living Armor: fixed, additive, NON-DEPLETING damage block proportional to alive enchanted trees (1..3).
-- Never depletes on incoming hits; stack count directly reflects active enchanted tree count.
modifier_wc_treant_living_armor=class({})
function modifier_wc_treant_living_armor:IsHidden() return false end
function modifier_wc_treant_living_armor:IsDebuff() return false end
function modifier_wc_treant_living_armor:IsPurgable() return false end
function modifier_wc_treant_living_armor:GetEffectName()
 return C.assets.particles.livingArmor
end
function modifier_wc_treant_living_armor:GetEffectAttachType()
 return PATTACH_ABSORIGIN_FOLLOW
end
function modifier_wc_treant_living_armor:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK,
 }
end
function modifier_wc_treant_living_armor:GetModifierTotal_ConstantBlock(kv)
 if not IsServer() then return 0 end
 local stacks=self:GetStackCount() or 0
 if stacks<=0 then return 0 end
 if kv and kv.damage and kv.damage<=0 then return 0 end
 return stacks*C.enchanted.blockPerTree
end

-- 4. Segmented-HP Enchanted Tree behavior: immune to raw damage / spell bursts / instant tree cuts;
-- takes exactly 1 segment per landed attack (like totems / towers).
modifier_wc_treant_enchanted_tree=class({})
function modifier_wc_treant_enchanted_tree:IsHidden() return false end
function modifier_wc_treant_enchanted_tree:IsDebuff() return false end
function modifier_wc_treant_enchanted_tree:IsPurgable() return false end
function modifier_wc_treant_enchanted_tree:CheckState()
 return {
  [MODIFIER_STATE_ROOTED]=true,
  [MODIFIER_STATE_DISARMED]=true,
  [MODIFIER_STATE_MAGIC_IMMUNE]=true,
  [MODIFIER_STATE_NO_UNIT_COLLISION]=false,
 }
end
function modifier_wc_treant_enchanted_tree:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE,
  MODIFIER_PROPERTY_MIN_HEALTH,
  MODIFIER_EVENT_ON_ATTACK_LANDED,
 }
end
function modifier_wc_treant_enchanted_tree:GetAbsoluteNoDamagePhysical() return 1 end
function modifier_wc_treant_enchanted_tree:GetAbsoluteNoDamageMagical() return 1 end
function modifier_wc_treant_enchanted_tree:GetAbsoluteNoDamagePure() return 1 end
function modifier_wc_treant_enchanted_tree:GetMinHealth() return 1 end
function modifier_wc_treant_enchanted_tree:OnAttackLanded(e)
 if not IsServer() then return end
 local parent=self:GetParent()
 if not parent or parent:IsNull() or e.target~=parent then return end
 local attacker=e.attacker
 if not attacker or attacker:IsNull() or attacker:GetTeamNumber()==parent:GetTeamNumber() then return end
 if type(parent.wcOnSegmentHit)=="function" then
  pcall(parent.wcOnSegmentHit,attacker)
 end
end

-- 5. Nature's Grasp vine movement slow debuff.
modifier_wc_treant_vine_slow=class({})
function modifier_wc_treant_vine_slow:IsHidden() return false end
function modifier_wc_treant_vine_slow:IsDebuff() return true end
function modifier_wc_treant_vine_slow:IsPurgable() return true end
function modifier_wc_treant_vine_slow:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,
 }
end
function modifier_wc_treant_vine_slow:GetModifierMoveSpeedBonus_Percentage()
 return C.enchanted.vineSlowPct
end

-- 6. Leech Seed debuff on target hero: moving-radius heal/damage pulses are driven by treant.lua
--    so pulses cancel cleanly on dispel, death, or arena cleanup.
modifier_wc_treant_leech_seed=class({})
function modifier_wc_treant_leech_seed:IsHidden() return false end
function modifier_wc_treant_leech_seed:IsDebuff() return true end
function modifier_wc_treant_leech_seed:IsPurgable() return true end
function modifier_wc_treant_leech_seed:GetTexture() return "treant_leech_seed" end
function modifier_wc_treant_leech_seed:GetEffectName()
 return C.assets.particles.leechSeed
end
function modifier_wc_treant_leech_seed:GetEffectAttachType()
 return PATTACH_ABSORIGIN_FOLLOW
end

function M.init()
 for _,name in ipairs({
  "modifier_wc_treant_guise",
  "modifier_wc_treant_ambush_root",
  "modifier_wc_treant_living_armor",
  "modifier_wc_treant_enchanted_tree",
  "modifier_wc_treant_vine_slow",
  "modifier_wc_treant_leech_seed",
 }) do
  LinkLuaModifier(name,"wc_treant",LUA_MODIFIER_MOTION_NONE)
 end
end

return M
