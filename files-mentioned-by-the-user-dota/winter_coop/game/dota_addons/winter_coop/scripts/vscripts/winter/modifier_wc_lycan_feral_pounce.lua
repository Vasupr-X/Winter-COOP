-- Client-VM safe intrinsic aura modifier for unified wc_lycan_pounce (Feral Impulse + Pounce).
-- Applies Feral Impulse bonus damage (%) and HP regen to Lycan and his own player-owned wolves/summons.
-- Respects PassivesDisabled() (Break). Zero require() calls; no Valve enum constants at load time.

local DEFAULT_BONUS_DAMAGE = { 10, 20, 30, 40 }
local DEFAULT_BONUS_HP_REGEN = { 2, 4, 6, 8 }
local DEFAULT_AURA_RADIUS = 1200

local function isValidUnit(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function readAuraLevelValue(mod, key, fallbackTable)
 local caster = mod.GetCaster and mod:GetCaster() or nil
 if isValidUnit(caster) and caster.PassivesDisabled and caster:PassivesDisabled() then
  return 0
 end
 local ab = mod.GetAbility and mod:GetAbility() or nil
 if not ab or (ab.IsNull and ab:IsNull()) then
  return 0
 end
 if ab.IsHidden and ab:IsHidden() then return 0 end
 if ab.IsActivated and not ab:IsActivated() then return 0 end
 local lvl = (ab.GetLevel and ab:GetLevel()) or 0
 if lvl <= 0 then return 0 end
 if ab.GetSpecialValueFor then
  local v = tonumber(ab:GetSpecialValueFor(key))
  if v and v > 0 then return v end
 end
 local idx = math.min(#fallbackTable, math.max(1, lvl))
 return fallbackTable[idx]
end

modifier_wc_lycan_feral_pounce = class({})

function modifier_wc_lycan_feral_pounce:IsHidden() return true end
function modifier_wc_lycan_feral_pounce:IsDebuff() return false end
function modifier_wc_lycan_feral_pounce:IsPurgable() return false end
function modifier_wc_lycan_feral_pounce:IsPermanent() return true end
function modifier_wc_lycan_feral_pounce:RemoveOnDeath() return false end
function modifier_wc_lycan_feral_pounce:GetTexture() return "lycan_feral_impulse" end

function modifier_wc_lycan_feral_pounce:IsAura()
 return true
end

function modifier_wc_lycan_feral_pounce:GetModifierAura()
 return "modifier_wc_lycan_feral_pounce_buff"
end

function modifier_wc_lycan_feral_pounce:GetAuraRadius()
 local ab = self.GetAbility and self:GetAbility() or nil
 if ab and (not ab.IsNull or not ab:IsNull()) and ab.GetSpecialValueFor then
  local r = tonumber(ab:GetSpecialValueFor("aura_radius"))
  if r and r > 0 then return r end
 end
 return DEFAULT_AURA_RADIUS
end

function modifier_wc_lycan_feral_pounce:GetAuraSearchTeam()
 return DOTA_UNIT_TARGET_TEAM_FRIENDLY
end

function modifier_wc_lycan_feral_pounce:GetAuraSearchType()
 return DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC
end

function modifier_wc_lycan_feral_pounce:GetAuraSearchFlags()
 return DOTA_UNIT_TARGET_FLAG_NONE
end

function modifier_wc_lycan_feral_pounce:GetAuraDuration()
 return 0.5
end

function modifier_wc_lycan_feral_pounce:GetAuraEntityReject(hEntity)
 local caster = self.GetCaster and self:GetCaster() or nil
 if not isValidUnit(caster) then return true end
 if caster.PassivesDisabled and caster:PassivesDisabled() then return true end
 local ab = self.GetAbility and self:GetAbility() or nil
 if not ab or (ab.IsNull and ab:IsNull()) then return true end
 if ab.IsHidden and ab:IsHidden() then return true end
 if ab.IsActivated and not ab:IsActivated() then return true end
 if ab.GetLevel and ab:GetLevel() <= 0 then
  return true
 end
 if not isValidUnit(hEntity) then return true end
 if hEntity == caster then return false end
 if hEntity.wcGhost then return true end
 if hEntity.IsIllusion and hEntity:IsIllusion() then return true end
 if hEntity.GetTeamNumber and caster.GetTeamNumber and hEntity:GetTeamNumber() ~= caster:GetTeamNumber() then
  return true
 end
 local casterPid = caster.GetPlayerOwnerID and caster:GetPlayerOwnerID() or -1
 local entPid = hEntity.GetPlayerOwnerID and hEntity:GetPlayerOwnerID() or -2
 if casterPid < 0 or entPid ~= casterPid then return true end
 local unitName = hEntity.GetUnitName and hEntity:GetUnitName() or ""
 local isWolf = (unitName:find("^npc_dota_lycan_wolf%d+$") ~= nil) or (unitName == "npc_dota_lycan_spirit_wolf")
 local isOwnSummon = isWolf or (hEntity.IsSummoned and hEntity:IsSummoned())
 if isOwnSummon then return false end
 return true
end

modifier_wc_lycan_feral_pounce_buff = class({})

function modifier_wc_lycan_feral_pounce_buff:IsHidden() return false end
function modifier_wc_lycan_feral_pounce_buff:IsDebuff() return false end
function modifier_wc_lycan_feral_pounce_buff:IsPurgable() return false end
function modifier_wc_lycan_feral_pounce_buff:GetTexture() return "lycan_feral_impulse" end

function modifier_wc_lycan_feral_pounce_buff:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE,
  MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT,
 }
end

local function readSnowflakeBonusDamage(mod)
 local caster = mod.GetCaster and mod:GetCaster() or nil
 if not isValidUnit(caster) or not caster.FindModifierByName then return 0 end
 local aura = caster:FindModifierByName("modifier_wc_lycan_feral_pounce")
 if aura and aura.GetStackCount then
  local stacks = tonumber(aura:GetStackCount()) or 0
  if stacks > 0 then return stacks / 100 end
 end
 return 0
end

function modifier_wc_lycan_feral_pounce_buff:GetModifierDamageOutgoing_Percentage()
 local base = readAuraLevelValue(self, "bonus_damage", DEFAULT_BONUS_DAMAGE)
 if base <= 0 then return 0 end
 return base + readSnowflakeBonusDamage(self)
end

function modifier_wc_lycan_feral_pounce_buff:GetModifierConstantHealthRegen()
 return readAuraLevelValue(self, "bonus_hp_regen", DEFAULT_BONUS_HP_REGEN)
end
