-- Server-side test-mode rule modifiers for the Universal Dev Panel (winter/test_tools.lua).
-- Linked via scripts/vscripts/wc_test_tools.lua. Active strictly in test mode.
local M={}

-- 1. Hero immortality rule (cannot drop below 1 HP in test mode).
modifier_wc_test_godmode=class({})
function modifier_wc_test_godmode:IsHidden() return false end
function modifier_wc_test_godmode:IsDebuff() return false end
function modifier_wc_test_godmode:IsPurgable() return false end
function modifier_wc_test_godmode:RemoveOnDeath() return false end
function modifier_wc_test_godmode:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MIN_HEALTH,
 }
end
function modifier_wc_test_godmode:GetMinHealth() return 1 end

-- 2. No-cooldowns / free-spells rule (resets ability/item cooldowns and restores mana on cast).
modifier_wc_test_no_cd=class({})
function modifier_wc_test_no_cd:IsHidden() return false end
function modifier_wc_test_no_cd:IsDebuff() return false end
function modifier_wc_test_no_cd:IsPurgable() return false end
function modifier_wc_test_no_cd:RemoveOnDeath() return false end
function modifier_wc_test_no_cd:DeclareFunctions()
 return {
  MODIFIER_EVENT_ON_ABILITY_FULLY_CAST,
  MODIFIER_EVENT_ON_ABILITY_EXECUTED,
 }
end
local function clearUnitCooldowns(u)
 if not u or u:IsNull() then return end
 for i=0,u:GetAbilityCount()-1 do
  local a=u:GetAbilityByIndex(i)
  if a and not a:IsNull() then
   a:EndCooldown()
   if a.RefreshCharges then pcall(a.RefreshCharges,a) end
  end
 end
 for i=0,8 do
  local it=u:GetItemInSlot(i)
  if it and not it:IsNull() then it:EndCooldown() end
 end
 if u.SetMana and u.GetMaxMana then u:SetMana(u:GetMaxMana()) end
end
function modifier_wc_test_no_cd:OnAbilityExecuted(e)
 if not IsServer() or e.unit~=self:GetParent() then return end
 clearUnitCooldowns(e.unit)
end
function modifier_wc_test_no_cd:OnAbilityFullyCast(e)
 if not IsServer() or e.unit~=self:GetParent() then return end
 clearUnitCooldowns(e.unit)
end

function M.init()
 for _,name in ipairs({
  "modifier_wc_test_godmode",
  "modifier_wc_test_no_cd",
 }) do
  LinkLuaModifier(name,"wc_test_tools",LUA_MODIFIER_MOTION_NONE)
 end
end

return M
