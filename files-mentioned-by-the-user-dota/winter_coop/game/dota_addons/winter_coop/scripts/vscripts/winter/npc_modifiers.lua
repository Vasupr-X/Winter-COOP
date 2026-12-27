-- Client-VM-safe runtime modifiers for Winter Coop Merchants & Approved NPCs.
-- STRICTLY ZERO top-level require(), ZERO server-only globals, ZERO top-level enum reads.
-- Registered centrally in winter/link_modifiers.lua.

local function mkClass()
 if class then return class({}) end
 return {}
end

local function isServer()
 local fn = rawget(_G, "IsServer")
 return type(fn) == "function" and fn() == true
end

local function hasBlue(unit)
 if not unit then return false end
 if unit.IsNull and unit:IsNull() then return false end
 if unit.HasModifier then
  local ok, v = pcall(unit.HasModifier, unit, "modifier_wc_blue")
  if ok and v == true then return true end
 end
 return false
end

local function getNow()
 local gr = rawget(_G, "GameRules")
 if gr and gr.GetGameTime then
  local ok, v = pcall(gr.GetGameTime, gr)
  if ok and type(v) == "number" then return v end
 end
 return 0
end

local function getEnum(name)
 return rawget(_G, name)
end

-- =========================================================================
-- 1. modifier_wc_npc_interactable
--    stackCount == 0: invulnerable, no health bar, attack-immune, no collision.
--    stackCount == 1: Ogre Strength-Tester targetable dummy state (min HP = 1).
-- =========================================================================
modifier_wc_npc_interactable = modifier_wc_npc_interactable or mkClass()

function modifier_wc_npc_interactable:IsHidden() return true end
function modifier_wc_npc_interactable:IsPurgable() return false end
function modifier_wc_npc_interactable:IsDebuff() return false end
function modifier_wc_npc_interactable:RemoveOnDeath() return false end

function modifier_wc_npc_interactable:DeclareFunctions()
 local p = getEnum("MODIFIER_PROPERTY_MIN_HEALTH")
 if p ~= nil then return { p } end
 return {}
end

function modifier_wc_npc_interactable:GetMinHealth()
 return 1
end

function modifier_wc_npc_interactable:CheckState()
 local s = {}
 local stacks = (self.GetStackCount and self:GetStackCount()) or 0
 local stNoCol = getEnum("MODIFIER_STATE_NO_UNIT_COLLISION")
 local stDisarm = getEnum("MODIFIER_STATE_DISARMED")
 local stRoot = getEnum("MODIFIER_STATE_ROOTED")
 local stCmd = getEnum("MODIFIER_STATE_COMMAND_RESTRICTED")
 if stNoCol ~= nil then s[stNoCol] = true end
 if stDisarm ~= nil then s[stDisarm] = true end
 if stacks == 1 then
  -- Ogre Strength-Tester active trial: attackable & spell-targetable dummy, cannot move or die
  if stRoot ~= nil then s[stRoot] = true end
  return s
 end
 local stInv = getEnum("MODIFIER_STATE_INVULNERABLE")
 local stNoBar = getEnum("MODIFIER_STATE_NO_HEALTH_BAR")
 local stAtkImm = getEnum("MODIFIER_STATE_ATTACK_IMMUNE")
 local stLow = getEnum("MODIFIER_STATE_LOW_ATTACK_PRIORITY")
 if stInv ~= nil then s[stInv] = true end
 if stNoBar ~= nil then s[stNoBar] = true end
 if stAtkImm ~= nil then s[stAtkImm] = true end
 if stLow ~= nil then s[stLow] = true end
 if stCmd ~= nil then s[stCmd] = true end
 return s
end

-- =========================================================================
-- 2. modifier_wc_npc_mephisto
--    Cumulative persistent deals synced via CustomTransmitterData.
--    Lich Vital Mana (modifier_wc_blue) guard zeros maxHpPct & healAmpPct.
-- =========================================================================
local MEPHISTO_FIELDS = {
 "dmgPct",
 "spellDmgPct",
 "dmgInPct",
 "msPct",
 "asPct",
 "armor",
 "magicResist",
 "healAmpPct",
 "cdrPct",
 "manaCostPct",
 "turnRatePct",
 "castRangeBonus",
 "maxHpPct",
 "maxManaPct",
 "aoeRadiusPct",
}

modifier_wc_npc_mephisto = modifier_wc_npc_mephisto or mkClass()

function modifier_wc_npc_mephisto:IsHidden() return false end
function modifier_wc_npc_mephisto:IsDebuff() return false end
function modifier_wc_npc_mephisto:IsPurgable() return false end
function modifier_wc_npc_mephisto:IsPermanent() return true end
function modifier_wc_npc_mephisto:RemoveOnDeath() return false end

function modifier_wc_npc_mephisto:_reset()
 for _, k in ipairs(MEPHISTO_FIELDS) do
  self[k] = 0
 end
end

function modifier_wc_npc_mephisto:ApplyPayload(payload)
 if not isServer() then return end
 payload = payload or {}
 for _, k in ipairs(MEPHISTO_FIELDS) do
  self[k] = tonumber(payload[k]) or 0
 end
 if self.SendBuffRefreshToClients then
  self:SendBuffRefreshToClients()
 end
end

function modifier_wc_npc_mephisto:OnCreated(kv)
 self:_reset()
 if not isServer() then return end
 if self.SetHasCustomTransmitterData then
  self:SetHasCustomTransmitterData(true)
 end
 self:ApplyPayload(kv)
end

function modifier_wc_npc_mephisto:OnRefresh(kv)
 if not isServer() then return end
 if kv then
  self:ApplyPayload(kv)
 end
end

function modifier_wc_npc_mephisto:AddCustomTransmitterData()
 local out = {}
 for _, k in ipairs(MEPHISTO_FIELDS) do
  out[k] = self[k] or 0
 end
 return out
end

function modifier_wc_npc_mephisto:HandleCustomTransmitterData(data)
 if not data then return end
 for _, k in ipairs(MEPHISTO_FIELDS) do
  self[k] = tonumber(data[k]) or 0
 end
end

function modifier_wc_npc_mephisto:DeclareFunctions()
 local names = {
  "MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE",
  "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE",
  "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE",
  "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
  "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT",
  "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS",
  "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS",
  "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET",
  "MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE",
  "MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING",
  "MODIFIER_PROPERTY_TURN_RATE_PERCENTAGE",
  "MODIFIER_PROPERTY_CAST_RANGE_BONUS_STACKING",
  "MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE",
  "MODIFIER_PROPERTY_MANA_BONUS",
 }
 local out = {}
 for _, n in ipairs(names) do
  local v = getEnum(n)
  if v ~= nil then out[#out + 1] = v end
 end
 return out
end

function modifier_wc_npc_mephisto:GetModifierDamageOutgoing_Percentage()
 return self.dmgPct or 0
end

function modifier_wc_npc_mephisto:GetModifierSpellAmplify_Percentage()
 return self.spellDmgPct or 0
end

function modifier_wc_npc_mephisto:GetModifierIncomingDamage_Percentage()
 return self.dmgInPct or 0
end

function modifier_wc_npc_mephisto:GetModifierMoveSpeedBonus_Percentage()
 return self.msPct or 0
end

function modifier_wc_npc_mephisto:GetModifierAttackSpeedBonus_Constant()
 return self.asPct or 0
end

function modifier_wc_npc_mephisto:GetModifierPhysicalArmorBonus()
 return self.armor or 0
end

function modifier_wc_npc_mephisto:GetModifierMagicalResistanceBonus()
 return self.magicResist or 0
end

function modifier_wc_npc_mephisto:GetModifierHealAmplify_PercentageTarget()
 local parent = self.GetParent and self:GetParent() or nil
 if hasBlue(parent) then return 0 end
 return self.healAmpPct or 0
end

function modifier_wc_npc_mephisto:GetModifierPercentageCooldown()
 return self.cdrPct or 0
end

-- Valve convention (shared with modifier_wc_snowflakes): negative increases mana cost.
function modifier_wc_npc_mephisto:GetModifierPercentageManacostStacking()
 local parent = self.GetParent and self:GetParent() or nil
 if hasBlue(parent) then return 0 end
 return -(self.manaCostPct or 0)
end

function modifier_wc_npc_mephisto:GetModifierTurnRate_Percentage()
 return self.turnRatePct or 0
end

function modifier_wc_npc_mephisto:GetModifierCastRangeBonusStacking()
 return self.castRangeBonus or 0
end

function modifier_wc_npc_mephisto:GetModifierExtraHealthPercentage()
 local parent = self.GetParent and self:GetParent() or nil
 if hasBlue(parent) then return 0 end
 return self.maxHpPct or 0
end

function modifier_wc_npc_mephisto:GetModifierManaBonus()
 local pct = self.maxManaPct or 0
 if pct == 0 then return 0 end
 local parent = self.GetParent and self:GetParent() or nil
 if parent and parent.GetBaseIntellect then
  local baseMana = 75 + (tonumber(parent:GetBaseIntellect()) or 0) * 12
  return math.floor(baseMana * pct / 100 + 0.5)
 end
 return math.floor(pct * 10 + 0.5)
end

-- =========================================================================
-- 3. modifier_wc_npc_oracle_card
--    KB §15.5 Diviner's Deck cards:
--      death  (+40% spell dmg)
--      fool   (+50% direct creep kill gold — hooked in addon_game_mode entity_killed)
--      world  (+150% INT)
--      lovers (+40% outgoing heal)
--      tower  (400-dmg barrier recharging after 7s out of damage)
--    Also supports legacy R6 card keys (the_fool, the_emperor, the_hermit).
-- =========================================================================
local ORACLE_FIELDS = {
 "spellDmgPct",
 "intPct",
 "healAmpPct",
 "barrier",
 "maxBarrier",
 "allStatsPct",
 "dmgPct",
 "armor",
 "magicResist",
 "foolPct",
}

modifier_wc_npc_oracle_card = modifier_wc_npc_oracle_card or mkClass()

function modifier_wc_npc_oracle_card:IsHidden() return false end
function modifier_wc_npc_oracle_card:IsDebuff() return false end
function modifier_wc_npc_oracle_card:IsPurgable() return false end
function modifier_wc_npc_oracle_card:RemoveOnDeath() return false end

function modifier_wc_npc_oracle_card:_reset()
 self.cardId = ""
 for _, k in ipairs(ORACLE_FIELDS) do
  self[k] = 0
 end
 self._lastDamageAt = -999
end

function modifier_wc_npc_oracle_card:ApplyPayload(payload)
 if not isServer() then return end
 payload = payload or {}
 self.cardId = tostring(payload.cardId or "")
 for _, k in ipairs(ORACLE_FIELDS) do
  self[k] = tonumber(payload[k]) or 0
 end
 if self.maxBarrier > 0 then
  self.barrier = self.maxBarrier
  self._lastDamageAt = -999
  if self.StartIntervalThink then
   self:StartIntervalThink(0.25)
  end
 else
  self.barrier = 0
  if self.StartIntervalThink then
   self:StartIntervalThink(-1)
  end
 end
 if self.SendBuffRefreshToClients then
  self:SendBuffRefreshToClients()
 end
end

function modifier_wc_npc_oracle_card:OnCreated(kv)
 self:_reset()
 if not isServer() then return end
 if self.SetHasCustomTransmitterData then
  self:SetHasCustomTransmitterData(true)
 end
 self:ApplyPayload(kv)
end

function modifier_wc_npc_oracle_card:OnRefresh(kv)
 if not isServer() then return end
 if kv then
  self:ApplyPayload(kv)
 end
end

function modifier_wc_npc_oracle_card:AddCustomTransmitterData()
 local out = { cardId = self.cardId or "" }
 for _, k in ipairs(ORACLE_FIELDS) do
  out[k] = self[k] or 0
 end
 return out
end

function modifier_wc_npc_oracle_card:HandleCustomTransmitterData(data)
 if not data then return end
 self.cardId = tostring(data.cardId or "")
 for _, k in ipairs(ORACLE_FIELDS) do
  self[k] = tonumber(data[k]) or 0
 end
end

function modifier_wc_npc_oracle_card:OnIntervalThink()
 if not isServer() then return end
 if (self.maxBarrier or 0) <= 0 then return end
 if (self.barrier or 0) >= self.maxBarrier then return end
 local now = getNow()
 if (now - (self._lastDamageAt or -999)) >= 7.0 then
  self.barrier = self.maxBarrier
  if self.SendBuffRefreshToClients then
   self:SendBuffRefreshToClients()
  end
 end
end

function modifier_wc_npc_oracle_card:DeclareFunctions()
 local names = {
  "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE",
  "MODIFIER_PROPERTY_STATS_INTELLECT_BONUS_PERCENTAGE",
  "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS_PERCENTAGE",
  "MODIFIER_PROPERTY_STATS_AGILITY_BONUS_PERCENTAGE",
  "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_SOURCE",
  "MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE",
  "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS",
  "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS",
  "MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT",
  "MODIFIER_EVENT_ON_TAKEDAMAGE",
 }
 local out = {}
 for _, n in ipairs(names) do
  local v = getEnum(n)
  if v ~= nil then out[#out + 1] = v end
 end
 return out
end

function modifier_wc_npc_oracle_card:GetModifierSpellAmplify_Percentage()
 return self.spellDmgPct or 0
end

function modifier_wc_npc_oracle_card:GetModifierBonusStats_Intellect_Percentage()
 return (self.intPct or 0) + (self.allStatsPct or 0)
end

function modifier_wc_npc_oracle_card:GetModifierBonusStats_Strength_Percentage()
 return self.allStatsPct or 0
end

function modifier_wc_npc_oracle_card:GetModifierBonusStats_Agility_Percentage()
 return self.allStatsPct or 0
end

function modifier_wc_npc_oracle_card:GetModifierHealAmplify_PercentageSource()
 return self.healAmpPct or 0
end

function modifier_wc_npc_oracle_card:GetModifierDamageOutgoing_Percentage()
 return self.dmgPct or 0
end

function modifier_wc_npc_oracle_card:GetModifierPhysicalArmorBonus()
 return self.armor or 0
end

function modifier_wc_npc_oracle_card:GetModifierMagicalResistanceBonus()
 return self.magicResist or 0
end

function modifier_wc_npc_oracle_card:GetModifierIncomingDamageConstant(params)
 if not isServer() then
  if params and (params.report_max == 1 or params.report_max == true) then
   return self.maxBarrier or 0
  end
  return self.barrier or 0
 end
 if params and (params.report_max == 1 or params.report_max == true) then
  return self.maxBarrier or 0
 end
 if (self.maxBarrier or 0) <= 0 then return 0 end
 local dmg = params and tonumber(params.damage) or 0
 if dmg <= 0 then return 0 end
 self._lastDamageAt = getNow()
 local cur = self.barrier or 0
 if cur <= 0 then return 0 end
 local absorbed = math.min(cur, dmg)
 self.barrier = cur - absorbed
 if self.SendBuffRefreshToClients then
  self:SendBuffRefreshToClients()
 end
 return -absorbed
end

function modifier_wc_npc_oracle_card:OnTakeDamage(params)
 if not isServer() then return end
 if (self.maxBarrier or 0) <= 0 then return end
 local parent = self.GetParent and self:GetParent() or nil
 if not parent or not params or params.unit ~= parent then return end
 if (tonumber(params.damage) or 0) > 0 then
  self._lastDamageAt = getNow()
 end
end

-- =========================================================================
-- 4. modifier_wc_npc_timber_reactive
--    Stacks 1..20: +1 armor & +1.5 HP regen per stack for 2 fights.
--    Lich Vital Mana (modifier_wc_blue) guard returns 0 HP regen.
-- =========================================================================
modifier_wc_npc_timber_reactive = modifier_wc_npc_timber_reactive or mkClass()

function modifier_wc_npc_timber_reactive:IsHidden() return false end
function modifier_wc_npc_timber_reactive:IsDebuff() return false end
function modifier_wc_npc_timber_reactive:IsPurgable() return false end
function modifier_wc_npc_timber_reactive:RemoveOnDeath() return false end

function modifier_wc_npc_timber_reactive:OnCreated(kv)
 if not isServer() then return end
 local stacks = kv and tonumber(kv.stacks) or 1
 stacks = math.max(1, math.min(20, math.floor(stacks or 1)))
 if self.SetStackCount then self:SetStackCount(stacks) end
end

function modifier_wc_npc_timber_reactive:OnRefresh(kv)
 if not isServer() then return end
 if kv and kv.stacks ~= nil then
  local stacks = math.max(1, math.min(20, math.floor(tonumber(kv.stacks) or 1)))
  if self.SetStackCount then self:SetStackCount(stacks) end
 end
end

function modifier_wc_npc_timber_reactive:DeclareFunctions()
 local out = {}
 for _, n in ipairs({ "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS", "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT" }) do
  local v = getEnum(n)
  if v ~= nil then out[#out + 1] = v end
 end
 return out
end

function modifier_wc_npc_timber_reactive:GetModifierPhysicalArmorBonus()
 local s = (self.GetStackCount and self:GetStackCount()) or 0
 return s * 1.0
end

function modifier_wc_npc_timber_reactive:GetModifierConstantHealthRegen()
 local parent = self.GetParent and self:GetParent() or nil
 if hasBlue(parent) then return 0 end
 local s = (self.GetStackCount and self:GetStackCount()) or 0
 return s * 1.5
end

-- =========================================================================
-- 5. modifier_wc_npc_ogre_buff
--    AS / MS / spell-amp Multicast buff for next fight.
-- =========================================================================
modifier_wc_npc_ogre_buff = modifier_wc_npc_ogre_buff or mkClass()

function modifier_wc_npc_ogre_buff:IsHidden() return false end
function modifier_wc_npc_ogre_buff:IsDebuff() return false end
function modifier_wc_npc_ogre_buff:IsPurgable() return false end
function modifier_wc_npc_ogre_buff:RemoveOnDeath() return false end

function modifier_wc_npc_ogre_buff:ApplyPayload(payload)
 if not isServer() then return end
 payload = payload or {}
 self.asBonus = tonumber(payload.asBonus) or 25
 self.msPct = tonumber(payload.msPct) or 10
 self.spellAmpPct = tonumber(payload.spellAmpPct) or 15
 if self.SendBuffRefreshToClients then
  self:SendBuffRefreshToClients()
 end
end

function modifier_wc_npc_ogre_buff:OnCreated(kv)
 self.asBonus = 25
 self.msPct = 10
 self.spellAmpPct = 15
 if not isServer() then return end
 if self.SetHasCustomTransmitterData then
  self:SetHasCustomTransmitterData(true)
 end
 self:ApplyPayload(kv)
end

function modifier_wc_npc_ogre_buff:OnRefresh(kv)
 if not isServer() then return end
 if kv then self:ApplyPayload(kv) end
end

function modifier_wc_npc_ogre_buff:AddCustomTransmitterData()
 return {
  asBonus = self.asBonus or 25,
  msPct = self.msPct or 10,
  spellAmpPct = self.spellAmpPct or 15,
 }
end

function modifier_wc_npc_ogre_buff:HandleCustomTransmitterData(data)
 if not data then return end
 self.asBonus = tonumber(data.asBonus) or 0
 self.msPct = tonumber(data.msPct) or 0
 self.spellAmpPct = tonumber(data.spellAmpPct) or 0
end

function modifier_wc_npc_ogre_buff:DeclareFunctions()
 local out = {}
 for _, n in ipairs({
  "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT",
  "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
  "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE",
 }) do
  local v = getEnum(n)
  if v ~= nil then out[#out + 1] = v end
 end
 return out
end

function modifier_wc_npc_ogre_buff:GetModifierAttackSpeedBonus_Constant()
 return self.asBonus or 0
end

function modifier_wc_npc_ogre_buff:GetModifierMoveSpeedBonus_Percentage()
 return self.msPct or 0
end

function modifier_wc_npc_ogre_buff:GetModifierSpellAmplify_Percentage()
 return self.spellAmpPct or 0
end

-- =========================================================================
-- 6. modifier_wc_npc_phoenix_save
--    1-use lethal save: intercepts lethal hit -> 4s invulnerable phoenix_egg.vmdl
--    form -> rebirth explosion + full heal instead of losing a Heart.
-- =========================================================================
modifier_wc_npc_phoenix_save = modifier_wc_npc_phoenix_save or mkClass()

function modifier_wc_npc_phoenix_save:IsHidden() return false end
function modifier_wc_npc_phoenix_save:IsDebuff() return false end
function modifier_wc_npc_phoenix_save:IsPurgable() return false end
function modifier_wc_npc_phoenix_save:IsPermanent() return true end
function modifier_wc_npc_phoenix_save:RemoveOnDeath() return false end

function modifier_wc_npc_phoenix_save:OnCreated(_kv)
 self._used = false
 self._inEgg = false
 self._origModel = nil
 self._eggFx = nil
 if isServer() and self.SetStackCount then
  pcall(self.SetStackCount, self, 0)
 end
end

function modifier_wc_npc_phoenix_save:_isInEgg()
 if isServer() then return self._inEgg == true end
 local st = (self.GetStackCount and self:GetStackCount()) or 0
 return st == 1
end

function modifier_wc_npc_phoenix_save:_isUsed()
 if isServer() then return self._used == true end
 local st = (self.GetStackCount and self:GetStackCount()) or 0
 return st == 2
end

function modifier_wc_npc_phoenix_save:DeclareFunctions()
 local out = {}
 for _, n in ipairs({ "MODIFIER_PROPERTY_MIN_HEALTH", "MODIFIER_EVENT_ON_TAKEDAMAGE" }) do
  local v = getEnum(n)
  if v ~= nil then out[#out + 1] = v end
 end
 return out
end

function modifier_wc_npc_phoenix_save:GetMinHealth()
 if self:_isInEgg() or not self:_isUsed() then
  return 1
 end
 return 0
end

function modifier_wc_npc_phoenix_save:CheckState()
 local s = {}
 if self:_isInEgg() then
  for _, n in ipairs({
   "MODIFIER_STATE_INVULNERABLE",
   "MODIFIER_STATE_STUNNED",
   "MODIFIER_STATE_DISARMED",
   "MODIFIER_STATE_NO_UNIT_COLLISION",
  }) do
   local v = getEnum(n)
   if v ~= nil then s[v] = true end
  end
 end
 return s
end

function modifier_wc_npc_phoenix_save:_restoreVisuals()
 local parent = self.GetParent and self:GetParent() or nil
 local pm = rawget(_G, "ParticleManager")
 if self._eggFx and pm then
  if pm.DestroyParticle then pcall(pm.DestroyParticle, pm, self._eggFx, false) end
  if pm.ReleaseParticleIndex then pcall(pm.ReleaseParticleIndex, pm, self._eggFx) end
  self._eggFx = nil
 end
 if parent and (not parent.IsNull or not parent:IsNull()) then
  local stopFn = rawget(_G, "StopSoundOn")
  if stopFn then pcall(stopFn, "Hero_Phoenix.SuperNova.Begin", parent) end
  if parent.StopSound then pcall(parent.StopSound, parent, "Hero_Phoenix.SuperNova.Begin") end
 end
 if self._origModel and parent and (not parent.IsNull or not parent:IsNull()) then
  if parent.SetOriginalModel then pcall(parent.SetOriginalModel, parent, self._origModel) end
  if parent.SetModel then pcall(parent.SetModel, parent, self._origModel) end
  self._origModel = nil
 end
 self._inEgg = false
 if isServer() and self.SetStackCount then
  pcall(self.SetStackCount, self, self._used and 2 or 0)
 end
end

function modifier_wc_npc_phoenix_save:TriggerRebirth()
 if not isServer() then return false end
 if self._used or self._inEgg then return false end
 local parent = self.GetParent and self:GetParent() or nil
 if not parent or (parent.IsNull and parent:IsNull()) then return false end

 self._used = true
 self._inEgg = true
 if self.SetStackCount then
  pcall(self.SetStackCount, self, 1)
 end
 -- Consume persistent ownership on Server VM immediately so syncHeroNpcModifiers never re-grants this 1-use save.
 if parent.GetPlayerOwnerID then
  local okPid, pid = pcall(parent.GetPlayerOwnerID, parent)
  if okPid and pid ~= nil then
   local okN, npcsMod = pcall(require, "winter.npcs")
   if okN and npcsMod and npcsMod.state and npcsMod.state.phoenix and npcsMod.state.phoenix.selfNovaOwners then
    npcsMod.state.phoenix.selfNovaOwners[pid] = nil
   end
  end
 end
 if parent.GetModelName then
  local okM, mdl = pcall(parent.GetModelName, parent)
  if okM and type(mdl) == "string" and mdl ~= "" then
   self._origModel = mdl
  end
 end
 if parent.SetModel then
  pcall(parent.SetModel, parent, "models/heroes/phoenix/phoenix_egg.vmdl")
 end
 if parent.SetHealth then
  pcall(parent.SetHealth, parent, 1)
 end

 local pm = rawget(_G, "ParticleManager")
 local pattach = getEnum("PATTACH_ABSORIGIN_FOLLOW") or 1
 if pm and pm.CreateParticle then
  local fx = pm:CreateParticle("particles/units/heroes/hero_phoenix/phoenix_supernova_egg.vpcf", pattach, parent)
  if fx and pm.SetParticleControl and parent.GetAbsOrigin then
   pm:SetParticleControl(fx, 0, parent:GetAbsOrigin())
  end
  self._eggFx = fx
 end
 local emit = rawget(_G, "EmitSoundOn")
 if emit then pcall(emit, "Hero_Phoenix.SuperNova.Begin", parent) end
 if self.StartIntervalThink then
  self:StartIntervalThink(4.0)
 end
 return true
end

function modifier_wc_npc_phoenix_save:OnIntervalThink()
 if not isServer() then return end
 if not self._inEgg then return end
 if self.StartIntervalThink then self:StartIntervalThink(-1) end
 local parent = self.GetParent and self:GetParent() or nil
 if not parent or (parent.IsNull and parent:IsNull()) or (parent.IsAlive and not parent:IsAlive()) then
  self:_restoreVisuals()
  if self.Destroy then pcall(self.Destroy, self) end
  return
 end
 self:_restoreVisuals()
 if parent and (not parent.IsNull or not parent:IsNull()) then
  local maxHp = (parent.GetMaxHealth and parent:GetMaxHealth()) or 100
  if parent.SetHealth then pcall(parent.SetHealth, parent, maxHp) end
  if parent.SetMana and parent.GetMaxMana then pcall(parent.SetMana, parent, parent:GetMaxMana()) end
  local pm = rawget(_G, "ParticleManager")
  local pattach = getEnum("PATTACH_ABSORIGIN_FOLLOW") or 1
  if pm and pm.CreateParticle then
   local fx = pm:CreateParticle("particles/units/heroes/hero_phoenix/phoenix_supernova_reborn.vpcf", pattach, parent)
   if fx and pm.SetParticleControl and parent.GetAbsOrigin then
    pm:SetParticleControl(fx, 0, parent:GetAbsOrigin())
   end
   if fx and pm.ReleaseParticleIndex then
    pm:ReleaseParticleIndex(fx)
   end
  end
  local emit = rawget(_G, "EmitSoundOn")
  if emit then pcall(emit, "Hero_Phoenix.SuperNova.Explode", parent) end
  -- Rebirth shockwave damages nearby enemy creatures cleanly
  local findUnits = rawget(_G, "FindUnitsInRadius")
  local applyDmg = rawget(_G, "ApplyDamage")
  if findUnits and applyDmg and parent.GetAbsOrigin and parent.GetTeamNumber then
   local okF, enemies = pcall(findUnits,
    parent:GetTeamNumber(),
    parent:GetAbsOrigin(),
    nil,
    500,
    getEnum("DOTA_UNIT_TARGET_TEAM_ENEMY") or 2,
    (getEnum("DOTA_UNIT_TARGET_HERO") or 1) + (getEnum("DOTA_UNIT_TARGET_BASIC") or 18),
    getEnum("DOTA_UNIT_TARGET_FLAG_NONE") or 0,
    0,
    false
   )
   if okF and type(enemies) == "table" then
    for _, enemy in ipairs(enemies) do
     if enemy and (not enemy.IsNull or not enemy:IsNull()) and enemy ~= parent and (not enemy.IsAlive or enemy:IsAlive()) then
      pcall(applyDmg, {
       victim = enemy,
       attacker = parent,
       damage = 300,
       damage_type = getEnum("DAMAGE_TYPE_MAGICAL") or 2,
      })
     end
    end
   end
  end
 end
 if self.Destroy then pcall(self.Destroy, self) end
end

function modifier_wc_npc_phoenix_save:OnTakeDamage(params)
 if not isServer() then return end
 if self._used or self._inEgg then return end
 local parent = self.GetParent and self:GetParent() or nil
 if not parent or not params or params.unit ~= parent then return end
 local hp = (parent.GetHealth and parent:GetHealth()) or 0
 local dmg = tonumber(params.damage) or 0
 -- Engine clamps HP at GetMinHealth()=1 when damage >= hp
 if dmg > 0 and hp <= 1 then
  self:TriggerRebirth()
 end
end

function modifier_wc_npc_phoenix_save:OnDestroy()
 self:_restoreVisuals()
end
