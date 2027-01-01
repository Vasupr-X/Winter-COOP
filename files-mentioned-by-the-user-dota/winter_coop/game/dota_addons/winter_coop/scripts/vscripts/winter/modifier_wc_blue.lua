-- Client-VM safe modifier for Lich Gift 4 (Unified Blue Vital Mana — Reverse-Huskar Architecture).
-- ZERO require() calls, ZERO server-only globals, ZERO top-level Valve enum reads.
-- Hides native green+blue overhead bar via MODIFIER_STATE_NO_HEALTH_BAR so Panorama
-- renders the crisp 60 FPS #LichOverheadBar directly.
--
-- Reverse-Huskar contract:
--   * MaxHealth is locked 1:1 to MaxMana via MODIFIER_PROPERTY_HEALTH_BONUS (_hpComp).
--     STR, Vitality Booster, Heart, and Snowflake health contribute 0 net MaxHP.
--     INT, Energy Booster, Mystic Staff, and Snowflake mana contribute +1:1 Max Vital Mana.
--     Point Booster / Scepter contribute ONLY their Mana component (no double-counting).
--   * Authoritative _vital float is driven ONLY by genuine mana gains and damage drops.
--     Phantom upward HP is ignored and overwritten. MaxMana changes preserve exact % ratio
--     (zero free heal on item drop/buy/sell/swap/level-up).
--   * GetDisableHealing() returns 1 unconditionally (no Heal/lifesteal/Frost Shield bypass).
--   * Native AbilityManaCost overridden via OVERRIDE_ABILITY_SPECIAL (+ CustomTransmitterData)
--     without MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING (no def_mana_tax collision).

modifier_wc_blue = class({})

local function clamp(v, lo, hi)
 if v < lo then return lo end
 if v > hi then return hi end
 return v
end

local function isValidEnt(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function isUltimateAbility(ab)
 if not isValidEnt(ab) then return false end
 local name = (ab.GetAbilityName and ab:GetAbilityName()) or ""
 if name == "lich_chain_frost" or name == "wc_orbit" then return true end
 if ab.GetAbilityType then
  local ultType = rawget(_G, "ABILITY_TYPE_ULTIMATE") or 1
  local okT, t = pcall(ab.GetAbilityType, ab)
  if okT and t == ultType then return true end
 end
 return false
end

local function computeVitalCost(curVital, frac)
 local v = tonumber(curVital) or 0
 if v <= 0 then return 0 end
 local f = tonumber(frac) or 0
 if f <= 0 then return 0 end
 return math.floor(v * f + 0.5)
end

local function updateDerivedCosts(self)
 local rawVital = (self._vital ~= nil) and tonumber(self._vital) or 0
 local nextCur = (rawVital < 0.5) and 0 or math.max(0, math.floor(rawVital + 0.5))
 local nextSpellCost = computeVitalCost(nextCur, self._costFrac or 0.15)
 local nextUltCost = computeVitalCost(nextCur, self._ultCostFrac or 0.25)
 local changed = false
 if nextCur ~= self._curVital then
  self._curVital = nextCur
  changed = true
 end
 if nextSpellCost ~= self._spellCost then
  self._spellCost = nextSpellCost
  changed = true
 end
 if nextUltCost ~= self._ultCost then
  self._ultCost = nextUltCost
  changed = true
 end
 return changed
end

local function isOverridableAbility(ab, parent)
 if not isValidEnt(ab) then return false end
 if ab.IsItem and ab:IsItem() then return false end
 local name = (ab.GetAbilityName and ab:GetAbilityName()) or ""
 if name == "" or name == "wc_exit" or name == "wc_jump" then return false end
 if name == "wc_orbit" and isValidEnt(parent) and parent.HasModifier and parent:HasModifier("modifier_wc_orbit") then
  return false
 end
 if parent ~= nil and ab.GetCaster then
  local okC, caster = pcall(ab.GetCaster, ab)
  if okC and caster ~= nil and caster ~= parent then return false end
 end
 local passiveMask = rawget(_G, "DOTA_ABILITY_BEHAVIOR_PASSIVE") or 0
 if passiveMask > 0 and ab.GetBehaviorInt and bit and bit.band then
  local okB, behavior = pcall(ab.GetBehaviorInt, ab)
  if okB and type(behavior) == "number" and bit.band(behavior, passiveMask) ~= 0 then
   return false
  end
 end
 return true
end

function modifier_wc_blue:IsHidden() return false end
function modifier_wc_blue:IsDebuff() return false end
function modifier_wc_blue:IsPurgable() return false end
function modifier_wc_blue:RemoveOnDeath() return false end
function modifier_wc_blue:GetTexture() return "lich_frost_nova" end

function modifier_wc_blue:DeclareFunctions()
 return {
  MODIFIER_PROPERTY_HEALTH_BONUS,
  MODIFIER_PROPERTY_DISABLE_HEALING,
  MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL,
  MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE,
  MODIFIER_EVENT_ON_MANA_GAINED,
  MODIFIER_EVENT_ON_SPENT_MANA,
  MODIFIER_EVENT_ON_TAKEDAMAGE,
  MODIFIER_EVENT_ON_ABILITY_EXECUTED,
  MODIFIER_EVENT_ON_RESPAWN,
 }
end

function modifier_wc_blue:CheckState()
 return {
  [MODIFIER_STATE_NO_HEALTH_BAR] = true,
 }
end

function modifier_wc_blue:GetModifierHealthBonus()
 return self._hpComp or 0
end

function modifier_wc_blue:GetDisableHealing()
 return 1
end

function modifier_wc_blue:GetModifierOverrideAbilitySpecial(params)
 if not params or params.ability_special_value ~= "AbilityManaCost" then return 0 end
 local p = self.GetParent and self:GetParent() or nil
 if not isOverridableAbility(params.ability, p) then return 0 end
 return 1
end

function modifier_wc_blue:GetModifierOverrideAbilitySpecialValue(params)
 if not params or params.ability_special_value ~= "AbilityManaCost" then return nil end
 local p = self.GetParent and self:GetParent() or nil
 if not isOverridableAbility(params.ability, p) then return nil end
 if self._secondWindFree == 1 then return 0 end
 local curV = tonumber(self._curVital)
 if curV == nil then
  curV = (isValidEnt(p) and p.GetHealth and tonumber(p:GetHealth())) or 0
 end
 local frac = isUltimateAbility(params.ability) and (tonumber(self._ultCostFrac) or 0.25) or (tonumber(self._costFrac) or 0.15)
 return computeVitalCost(curV, frac)
end

function modifier_wc_blue:OnCreated(kv)
 self._hpComp = 0
 self._costFrac = (kv and tonumber(kv.cost_frac)) or 0.15
 self._ultCostFrac = (kv and tonumber(kv.ult_cost_frac)) or 0.25
 self._maxMana = nil
 self._curVital = nil
 self._spellCost = 0
 self._ultCost = 0
 self._secondWindFree = 0
 self._vital = nil
 self._syncedHp = nil
 self._syncedMana = nil
 self._wasDead = false
 self._syncing = false
 if not IsServer() then return end
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.StartIntervalThink then self:StartIntervalThink(0.03) end
 self:SyncVitalMana({ init = true })
end

function modifier_wc_blue:OnRefresh(kv)
 if kv and tonumber(kv.cost_frac) then
  self._costFrac = tonumber(kv.cost_frac)
 end
 if kv and tonumber(kv.ult_cost_frac) then
  self._ultCostFrac = tonumber(kv.ult_cost_frac)
 end
 if not IsServer() then return end
 self:SyncVitalMana()
end

function modifier_wc_blue:OnDestroy()
 if not IsServer() then return end
 local h = self.GetParent and self:GetParent() or nil
 self._hpComp = 0
 if isValidEnt(h) and h.CalculateStatBonus then
  pcall(h.CalculateStatBonus, h, true)
 end
end

function modifier_wc_blue:AddCustomTransmitterData()
 local curV = self._curVital
 if curV == nil then
  local rawV = (self._vital ~= nil) and tonumber(self._vital) or 0
  curV = (rawV < 0.5) and 0 or math.max(0, math.floor(rawV + 0.5))
 end
 return {
  hpComp = self._hpComp or 0,
  maxMana = self._maxMana or 1,
  curVital = curV,
  costFrac = self._costFrac or 0.15,
  ultCostFrac = self._ultCostFrac or 0.25,
  spellCost = self._spellCost or 0,
  ultCost = self._ultCost or 0,
  secondWindFree = self._secondWindFree or 0,
 }
end

function modifier_wc_blue:HandleCustomTransmitterData(d)
 if not d then return end
 self._hpComp = tonumber(d.hpComp) or 0
 self._maxMana = math.max(1, tonumber(d.maxMana) or 1)
 if d.curVital ~= nil then
  self._curVital = math.max(0, tonumber(d.curVital) or 0)
 end
 self._costFrac = tonumber(d.costFrac) or 0.15
 self._ultCostFrac = tonumber(d.ultCostFrac) or 0.25
 self._spellCost = math.max(0, tonumber(d.spellCost) or 0)
 self._ultCost = math.max(0, tonumber(d.ultCost) or 0)
 self._secondWindFree = (tonumber(d.secondWindFree) == 1) and 1 or 0
end

function modifier_wc_blue:UpdateVitalAndTransmit(nextVital)
 if not IsServer() then return end
 local val = tonumber(nextVital)
 if val == nil then return end
 if val < 0 then val = 0 end
 self._vital = val
 if updateDerivedCosts(self) and self.SendBuffRefreshToClients then
  self:SendBuffRefreshToClients()
 end
end

function modifier_wc_blue:SetSecondWindFree(flag)
 if not IsServer() then return end
 local nextVal = (flag == true or flag == 1) and 1 or 0
 if nextVal ~= (self._secondWindFree or 0) then
  self._secondWindFree = nextVal
  if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 end
end

function modifier_wc_blue:RestoreEngineManaOnly(amount)
 if not IsServer() then return end
 amount = tonumber(amount) or 0
 if amount <= 0 then return end
 local h = self.GetParent and self:GetParent() or nil
 if not isValidEnt(h) then return end
 local maxMana = math.max(1, (h.GetMaxMana and tonumber(h:GetMaxMana())) or (self._maxMana or 1))
 local curMana = (h.GetMana and tonumber(h:GetMana())) or 0
 local nextMana = clamp(curMana + amount, 0, maxMana)
 local prevSync = self._syncing
 self._syncing = true
 if h.SetMana and math.abs(curMana - nextMana) > 0.01 then h:SetMana(nextMana) end
 self._syncedMana = nextMana
 self._syncing = prevSync
end

function modifier_wc_blue:RefundVitalMana(amount)
 if not IsServer() then return end
 amount = tonumber(amount) or 0
 if amount <= 0 then return end
 local h = self.GetParent and self:GetParent() or nil
 if not isValidEnt(h) or (h.IsAlive and not h:IsAlive()) then return end
 local maxMana = math.max(1, (h.GetMaxMana and tonumber(h:GetMaxMana())) or (self._maxMana or 1))
 local nextVital = clamp((self._vital or 0) + amount, 0, maxMana)
 local targetHp = (nextVital < 0.5) and 0 or math.max(1, math.floor(nextVital + 0.5))
 local desiredMana = clamp(nextVital + (self._soulRingTempMana or 0), 0, maxMana)
 local prevSync = self._syncing
 self._syncing = true
 self._vital = nextVital
 self._syncedHp = targetHp
 self._syncedMana = desiredMana
 if targetHp > 0 and h.SetHealth and (not h.GetHealth or h:GetHealth() ~= targetHp) then h:SetHealth(targetHp) end
 if h.SetMana and (not h.GetMana or math.abs((tonumber(h:GetMana()) or 0) - desiredMana) > 0.01) then h:SetMana(desiredMana) end
 self._syncing = prevSync
 if updateDerivedCosts(self) and self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end

function modifier_wc_blue:SyncVitalMana(opts)
 if not IsServer() or self._syncing then return end
 local h = self.GetParent and self:GetParent() or nil
 if not isValidEnt(h) then return end
 self._syncing = true
 local ok, err = pcall(function()
  local dirty = false
  if h.IsAlive and not h:IsAlive() then
   self._wasDead = true
   self._vital = 0
   self._syncedHp = 0
   self._syncedMana = 0
   if updateDerivedCosts(self) then dirty = true end
   if dirty and self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
   return
  end

  local curMaxMana = math.max(1, (h.GetMaxMana and tonumber(h:GetMaxMana())) or 1)
  local targetMax = math.max(1, math.floor(curMaxMana + 0.5))
  local hpCompChanged = false
  if h.GetMaxHealth then
   local rawCurMaxHp = tonumber(h:GetMaxHealth()) or targetMax
   local rawNonBlueMaxHp
   -- CRITICAL anti-clamp fix: if dropping a large +HP item (e.g. Heart +1200 HP) clamped engine MaxHP to 1
   -- under a large negative _hpComp, temporarily probe unclamped MaxHP so we converge in ONE synchronous step!
   if rawCurMaxHp <= 1 and (self._hpComp or 0) < 0 and h.CalculateStatBonus then
    self._hpComp = 0
    pcall(h.CalculateStatBonus, h, true)
    rawNonBlueMaxHp = tonumber(h:GetMaxHealth()) or targetMax
    local nextComp = math.floor((targetMax - rawNonBlueMaxHp) + 0.5)
    self._hpComp = nextComp
    hpCompChanged = true
    dirty = true
    pcall(h.CalculateStatBonus, h, true)
   else
    rawNonBlueMaxHp = rawCurMaxHp - (self._hpComp or 0)
    local nextComp = math.floor((targetMax - rawNonBlueMaxHp) + 0.5)
    if nextComp ~= (self._hpComp or 0) then
     self._hpComp = nextComp
     hpCompChanged = true
     dirty = true
     if h.CalculateStatBonus then pcall(h.CalculateStatBonus, h, true) end
    end
   end
  end

  local respawned = self._wasDead or (opts and opts.respawn == true)
  if respawned then
   self._wasDead = false
   self._maxMana = curMaxMana
   self._vital = curMaxMana
   dirty = true
   local targetHp = math.max(1, math.floor(self._vital + 0.5))
   if h.SetHealth and (not h.GetHealth or h:GetHealth() ~= targetHp) then
    h:SetHealth(targetHp)
   end
   if h.SetMana and (not h.GetMana or math.abs((tonumber(h:GetMana()) or 0) - self._vital) > 0.5) then
    h:SetMana(self._vital)
   end
   self._syncedHp = targetHp
   self._syncedMana = self._vital
   updateDerivedCosts(self)
   if dirty and self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
   return
  end

  local curHp = (h.GetHealth and tonumber(h:GetHealth())) or curMaxMana
  local curMana = (h.GetMana and tonumber(h:GetMana())) or curMaxMana

  if self._vital == nil or self._maxMana == nil then
   self._maxMana = curMaxMana
   self._vital = clamp(curMana, 1, curMaxMana)
   self._syncedHp = math.max(1, math.floor(self._vital + 0.5))
   self._syncedMana = self._vital
   dirty = true
   if h.SetHealth and curHp ~= self._syncedHp then h:SetHealth(self._syncedHp) end
   if h.SetMana and math.abs(curMana - self._vital) > 0.5 then h:SetMana(self._vital) end
   updateDerivedCosts(self)
   if dirty and self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
   return
  end

  local baseMana = self._syncedMana
  local maxManaChanged = false
  local shrankMaxMana = false
  if math.abs(curMaxMana - self._maxMana) > 0.01 then
   maxManaChanged = true
   local oldMax = math.max(1, self._maxMana)
   shrankMaxMana = curMaxMana < oldMax
   local ratio = clamp(self._vital / oldMax, 0, 1)
   local expected = ratio * curMaxMana
   if (self._soulRingTempMana or 0) > 0 then
    self._soulRingTempMana = (self._soulRingTempMana or 0) * (curMaxMana / oldMax)
   end
   self._vital = expected
   self._maxMana = curMaxMana
   baseMana = clamp(expected + (self._soulRingTempMana or 0), 0, curMaxMana)
   dirty = true
  end

  local hasSoulRingBuff = (h.HasModifier and h:HasModifier("modifier_item_soul_ring_buff")) and true or false
  if hasSoulRingBuff and not self._hadSoulRingBuff then
   -- Buff transitioned false -> true (covers OnManaGained arriving before OnAbilityExecuted too!).
   self._soulRingBudget = math.max(self._soulRingBudget or 0, 150)
  elseif not hasSoulRingBuff and not (opts and opts.soulRingCast == true) then
   -- Expiring borrowed mana is not damage to the real pool.
   if baseMana and (self._soulRingTempMana or 0)>0 then baseMana=math.min(baseMana,math.max(curMana,self._vital)) end
   self._soulRingTempMana = 0
   self._soulRingBudget = 0
  end
  self._hadSoulRingBuff = hasSoulRingBuff

  if baseMana == nil then baseMana = curMana end
  local explicitGain = (opts and tonumber(opts.gain) and tonumber(opts.gain) > 0) and tonumber(opts.gain) or 0
  local manaDelta = curMana - baseMana
  -- Enemy mana removal is distinct from both HP damage and cast payment.
  -- I.cast reconciles the latter against _syncedMana, in either event order.
  local burnedOut=false
  local pendingDrop = manaDelta < -0.5 and not maxManaChanged
  if pendingDrop and opts and opts.checkBurn then
   local borrowed=math.min(-manaDelta,self._soulRingTempMana or 0)
   self._soulRingTempMana=(self._soulRingTempMana or 0)-borrowed
   self._vital=math.max(0,self._vital+manaDelta+borrowed)
   burnedOut=self._vital<0.5
   dirty=true
  end
  local appliedGain = 0
  -- Idempotent mana accounting: on normal ticks use manaDelta (zero 2x double-count if SyncVitalMana ran before OnManaGained);
  -- only use explicitGain on shrankMaxMana ticks where curMana dropped below old _syncedMana.
  if shrankMaxMana then
   if explicitGain > 0 then appliedGain = explicitGain end
  elseif manaDelta > 0 then
   appliedGain = manaDelta
  end
  if appliedGain > 0 then
   local budget = self._soulRingBudget or 0
   if budget > 0 and (hasSoulRingBuff or (opts and opts.soulRingCast == true)) then
    -- Divert ONLY up to the 150 Soul Ring budget (capped to actual headroom below MaxMana); genuine simultaneous gains (e.g. Arcane Boots) pass through!
    local divert = math.min(appliedGain, budget)
    self._soulRingBudget = math.max(0, budget - divert)
    if curMana >= curMaxMana - 0.5 then self._soulRingBudget = 0 end
    local headroom = math.max(0, curMaxMana - self._vital - (self._soulRingTempMana or 0))
    self._soulRingTempMana = (self._soulRingTempMana or 0) + math.min(divert, headroom)
    local genuine = appliedGain - divert
    if genuine > 0 then
     self._vital = clamp(self._vital + genuine, 0, curMaxMana)
    end
   else
    self._vital = clamp(self._vital + appliedGain, 0, curMaxMana)
   end
  end

  local skipHpDrop = (opts and opts.skipHpDrop == true) or maxManaChanged or hpCompChanged
  if not skipHpDrop and self._syncedHp ~= nil then
   local hpDrop = self._syncedHp - curHp
   if hpDrop > 0 then
    self._vital = math.max(0, self._vital - hpDrop)
   end
  elseif (maxManaChanged or hpCompChanged) and opts and tonumber(opts.damage) and tonumber(opts.damage) > 0 then
   self._vital = math.max(0, self._vital - tonumber(opts.damage))
  end

  -- Prevent fractional 0 < _vital < 0.5 from resurrecting a lethal-damaged hero via SetHealth(1)!
  if curHp <= 0 or self._vital < 0.5 then
   self._vital = 0
  end
  local targetHp = (self._vital < 0.5) and 0 or math.max(1, math.floor(self._vital + 0.5))
  if burnedOut and curHp>0 and h.Kill then
   self._syncedMana=0
   self._syncedHp=0
   h:Kill(nil,opts and opts.attacker or nil)
   return
  end
  if targetHp > 0 and h.SetHealth and (not h.GetHealth or h:GetHealth() ~= targetHp) then
   h:SetHealth(targetHp)
  end
  local preserveManaDrop = (opts and opts.preserveManaDrop == true) or (pendingDrop and not (opts and opts.checkBurn))
  local desiredMana = clamp(self._vital + (self._soulRingTempMana or 0), 0, curMaxMana)
  if not preserveManaDrop and h.SetMana and (not h.GetMana or math.abs((tonumber(h:GetMana()) or 0) - desiredMana) > 0.5) then
   h:SetMana(desiredMana)
  end
  self._syncedHp = targetHp
  if not (preserveManaDrop and curMana < desiredMana) then
   self._syncedMana = desiredMana
  end
  if updateDerivedCosts(self) then
   dirty = true
  end

  if dirty and self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
 end)
 self._syncing = false
 if not ok then error(err, 0) end
end

function modifier_wc_blue:OnIntervalThink()
 if not IsServer() then return end
 self:SyncVitalMana({checkBurn=true})
end

function modifier_wc_blue:OnRespawn(e)
 if not IsServer() or not e or e.unit ~= self:GetParent() then return end
 self:SyncVitalMana({ respawn = true })
end

function modifier_wc_blue:OnTakeDamage(e)
 if not IsServer() or not e or e.unit ~= self:GetParent() then return end
 self:SyncVitalMana({ damage = e.damage, attacker = e.attacker, checkBurn=true })
end

function modifier_wc_blue:OnManaGained(e)
 if not IsServer() or not e or e.unit ~= self:GetParent() then return end
 self:SyncVitalMana({ gain = e.gain })
end

function modifier_wc_blue:OnSpentMana(e)
 if not IsServer() or not e or e.unit ~= self:GetParent() then return end
 self:SyncVitalMana({ preserveManaDrop = (e.ability ~= nil) })
end

function modifier_wc_blue:OnAbilityExecuted(e)
 if not IsServer() or not e or e.unit ~= self:GetParent() then return end
 local abName = e.ability and e.ability.GetAbilityName and e.ability:GetAbilityName() or nil
 if abName == "item_soul_ring" then
  -- Only arm budget if buff transition has not already allocated/consumed it on this cast!
  if not self._hadSoulRingBuff then
   self._soulRingBudget = math.max(self._soulRingBudget or 0, 150)
  end
  self:SyncVitalMana({ preserveManaDrop = false, soulRingCast = true })
  return
 end
 self:SyncVitalMana({ preserveManaDrop = (e.ability ~= nil) })
end
