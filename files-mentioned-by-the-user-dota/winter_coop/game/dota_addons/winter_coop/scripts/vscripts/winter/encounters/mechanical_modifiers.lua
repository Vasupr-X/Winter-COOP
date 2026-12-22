-- Lua modifiers for Normal Encounter #8: Mechanical (§2.3.8).
-- Linked via scripts/vscripts/wc_mechanical.lua.
local M={}

-- Projectile state modifier for Tinker Cog and Homing Missile visual/collision entities:
-- hides health bar, prevents accidental targeting/selection, and prevents unit collision jitter.
modifier_wc_mech_projectile=class({})
function modifier_wc_mech_projectile:IsHidden() return true end
function modifier_wc_mech_projectile:IsDebuff() return false end
function modifier_wc_mech_projectile:IsPurgable() return false end
function modifier_wc_mech_projectile:CheckState()
 return {
  [MODIFIER_STATE_INVULNERABLE]=true,
  [MODIFIER_STATE_NO_HEALTH_BAR]=true,
  [MODIFIER_STATE_UNSELECTABLE]=true,
  [MODIFIER_STATE_NO_UNIT_COLLISION]=true,
  [MODIFIER_STATE_ATTACK_IMMUNE]=true,
  [MODIFIER_STATE_MAGIC_IMMUNE]=true,
 }
end

function M.init()
 LinkLuaModifier("modifier_wc_mech_projectile","wc_mechanical",LUA_MODIFIER_MOTION_NONE)
end

return M
