-- Client-VM safe Lich Gift 2 (Frost Shield Cocoon) modifiers per Winter Coop R8 (03_HEROES/lich.md).
-- One-time lethal save per Frost Shield: encases the protected hero in a 5s Cold Embrace cocoon
-- (stunned, frozen, physical-damage immune) restoring (25 + lich_8)% max HP (or max Vital Mana for Lich G4) over 5s.

local function readLichCocoonBonus(caster)
 if not IsServer or not IsServer() then return 0 end
 if not caster or (caster.IsNull and caster:IsNull()) or not caster.GetPlayerOwnerID then return 0 end
 local okP, pid = pcall(caster.GetPlayerOwnerID, caster)
 if not okP or pid == nil or pid < 0 then return 0 end
 local ok, sf = pcall(require, "winter.snowflakes")
 if not ok or type(sf) ~= "table" or type(sf.getStat) ~= "function" then return 0 end
 local okV, val = pcall(sf.getStat, pid, "lich_8", caster)
 if not okV or type(val) ~= "number" or val ~= val then return 0 end
 return val
end

modifier_wc_rescue = class({})

function modifier_wc_rescue:IsHidden() return false end
function modifier_wc_rescue:IsDebuff() return false end
function modifier_wc_rescue:IsPurgable() return true end
function modifier_wc_rescue:GetTexture() return "lich_frost_shield" end

function modifier_wc_rescue:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 self._triggered = false
 self._healPct = tonumber(kv and kv.heal_pct) or (25 + readLichCocoonBonus(self:GetCaster()))
end

function modifier_wc_rescue:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 self._triggered = false
 self._healPct = tonumber(kv and kv.heal_pct) or (25 + readLichCocoonBonus(self:GetCaster()))
end

function modifier_wc_rescue:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_MIN_HEALTH,
  MODIFIER_EVENT_ON_TAKEDAMAGE,
 }
end

function modifier_wc_rescue:GetMinHealth()
 if IsServer and not IsServer() then return 0 end
 if self._triggered then return 0 end
 return 1
end

function modifier_wc_rescue:OnTakeDamage(e)
 if not IsServer or not IsServer() then return end
 if self._triggered or not e or (tonumber(e.damage) or 0) <= 0 then return end
 local p = self:GetParent()
 if not p or (p.IsNull and p:IsNull()) or e.unit ~= p or not p:IsAlive() then return end
 local nowT = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
 if p.wcSavedAt == nowT or (p.HasModifier and p:HasModifier("modifier_wc_rescue_cocoon")) then return end
 if (p:GetHealth() or 0) <= 1 then
  self._triggered = true
  p.wcSavedAt = nowT
  local caster = self:GetCaster()
  local ab = self:GetAbility()
  local healPct = tonumber(self._healPct) or (25 + readLichCocoonBonus(caster))
  p:AddNewModifier(caster or p, ab, "modifier_wc_rescue_cocoon", {
   duration = 5.0,
   heal_pct = healPct,
  })
  if p.EmitSound then pcall(p.EmitSound, p, "Hero_Winter_Wyvern.ColdEmbrace.Cast") end
  self:Destroy()
 end
end

modifier_wc_rescue_cocoon = class({})

function modifier_wc_rescue_cocoon:IsHidden() return false end
function modifier_wc_rescue_cocoon:IsDebuff() return false end
function modifier_wc_rescue_cocoon:IsPurgable() return false end
function modifier_wc_rescue_cocoon:GetTexture() return "winter_wyvern_cold_embrace" end
function modifier_wc_rescue_cocoon:GetEffectName() return "particles/units/heroes/hero_winter_wyvern/wyvern_cold_embrace_buff.vpcf" end
function modifier_wc_rescue_cocoon:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end

function modifier_wc_rescue_cocoon:CheckState()
 return {
  [MODIFIER_STATE_STUNNED] = true,
  [MODIFIER_STATE_FROZEN] = true,
 }
end

function modifier_wc_rescue_cocoon:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL,
 }
end

function modifier_wc_rescue_cocoon:GetAbsoluteNoDamagePhysical()
 return 1
end

function modifier_wc_rescue_cocoon:OnCreated(kv)
 if not IsServer or not IsServer() then return end
 self._healPct = tonumber(kv and kv.heal_pct) or 25
 self._tickInterval = 0.25
 self._totalDuration = 5.0
 self:StartIntervalThink(self._tickInterval)
end

function modifier_wc_rescue_cocoon:OnRefresh(kv)
 if not IsServer or not IsServer() then return end
 self._healPct = tonumber(kv and kv.heal_pct) or self._healPct or 25
end

function modifier_wc_rescue_cocoon:OnIntervalThink()
 if not IsServer or not IsServer() then return end
 local p = self:GetParent()
 if not p or (p.IsNull and p:IsNull()) or not p:IsAlive() then return end
 local frac = (self._healPct / 100) * (self._tickInterval / self._totalDuration)
 local blue = p.FindModifierByName and p:FindModifierByName("modifier_wc_blue") or nil
 if blue and p.GetMaxMana and p.GiveMana then
  local maxMana = tonumber(p:GetMaxMana()) or 0
  if maxMana > 0 then
   p:GiveMana(maxMana * frac)
   if blue.SyncVitalMana then pcall(blue.SyncVitalMana, blue, { skipHpDrop = true }) end
  end
 elseif p.GetMaxHealth and p.Heal then
  local maxHp = tonumber(p:GetMaxHealth()) or 0
  if maxHp > 0 then
   p:Heal(maxHp * frac, self:GetAbility())
  end
 end
end
