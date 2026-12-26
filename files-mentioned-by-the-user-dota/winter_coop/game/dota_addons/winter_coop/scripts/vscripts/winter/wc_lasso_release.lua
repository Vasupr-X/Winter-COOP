-- Sub-ability swapped onto Batrider's R slot during boss reverse-spin Flaming Lasso (Package 6 §8).
-- Client-VM safe: zero top-level require() calls or server-only enum reads.
wc_lasso_release = class({})

function wc_lasso_release:IsHiddenWhenStolen()
 return true
end

local function resolveEarlyRelease(ability, caster)
 if package and package.loaded then
  local roster = package.loaded["winter.roster"]
  if type(roster) == "table" and type(roster.modules) == "table" and type(roster.modules.batrider) == "table" and type(roster.modules.batrider.requestEarlyRelease) == "function" then
   return roster.modules.batrider.requestEarlyRelease(caster)
  end
  local sup = package.loaded["winter.support"]
  if type(sup) == "table" and type(sup.F) == "table" and type(sup.F.requestEarlyRelease) == "function" then
   return sup.F.requestEarlyRelease(caster)
  end
 end
 if ability and type(ability._wcReleaseHandler) == "function" then
  return ability._wcReleaseHandler(caster)
 end
 if caster and caster.FindModifierByName then
  local m = caster:FindModifierByName("modifier_winter_gifts")
  if m and type(m._wcRequestLassoRelease) == "function" then
   return m._wcRequestLassoRelease(caster)
  end
 end
 return false
end

function wc_lasso_release:OnSpellStart()
 if not IsServer() then return end
 local caster = self:GetCaster()
 if not caster or (caster.IsNull and caster:IsNull()) then return end
 local ok, err = pcall(resolveEarlyRelease, self, caster)
 if not ok then
  print("[WC] ERROR wc_lasso_release: " .. tostring(err))
 end
end
