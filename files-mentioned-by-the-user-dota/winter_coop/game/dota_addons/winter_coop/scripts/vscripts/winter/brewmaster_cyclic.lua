-- Package 6 §7 Brewmaster Cyclic Active Ultimate R (replaces disabled manual Primal Split while Gift 4 is ON).
-- Passive sequential Matryoshka spirit shells (Earth 75% -> Fire 50% -> Storm 25% -> Scepter Void 5%) remain
-- owned by winter/support.lua; this module NEVER resets or consumes brewmaster_primal_split's passive shell cooldown.
-- Defines global ability_lua classes for "ScriptFile" "winter/brewmaster_cyclic" AND exports BrewCyclic API.

local BossImmunity = require("winter.boss_immunity")

local BrewCyclic = {}

BrewCyclic.BASE_CYCLE = {
 "wc_brew_earth_boulder",
 "wc_brew_fire_fury",
 "wc_brew_storm_tornado",
}

BrewCyclic.SCEPTER_CYCLE = {
 "wc_brew_earth_boulder",
 "wc_brew_fire_fury",
 "wc_brew_storm_tornado",
 "wc_brew_void_pull",
}

BrewCyclic.ALL_ABILITIES = {
 "wc_brew_earth_boulder",
 "wc_brew_fire_fury",
 "wc_brew_storm_tornado",
 "wc_brew_void_pull",
}

BrewCyclic.NATIVE_SPLIT = "brewmaster_primal_split"

-- Package 6 §7 parameters ([П] pending owner L4 tuning).
-- NOTE: Storm distances {750, 975, 1200} are exact half of {1500, 1950, 2400} per Package 6 §7 brief
-- (docs/reference/dota2/heroes/invoker.md:211 lists 1500..3900 across 9 Wex levels).
BrewCyclic.CFG = {
 SHARED_COOLDOWN = 10.0, -- [П]
 earth = {
  castRange = 800,
  speed = 800,
  aoeRadius = 250, -- [П]
  stunDuration = 1.6, -- [П]
  damage = { 120, 180, 240 }, -- [П]
 },
 fire = {
  duration = 10.0, -- [П]
  radius = 220, -- [П]
  tickInterval = 1.0, -- [П]
  dps = { 40, 60, 80 }, -- [П]
  msBonusPct = 20, -- [П]
  statusResistPct = 20, -- [П]
 },
 storm = {
  castRange = 1200,
  speed = 1000,
  radius = 200,
  distance = { 750, 975, 1200 }, -- half of 1500 / 1950 / 2400
  liftDuration = { 1.4, 1.8, 2.2 }, -- [П]
  liftHeight = 240, -- [П]
  landingDamage = { 140, 210, 280 }, -- [П]
 },
 void = {
  castRange = 850, -- [П]
  aoeRadius = 300, -- [П]
  pullDistance = 320, -- [П]
  pullDuration = 0.45, -- [П]
  vectorFreshSeconds = 1.5, -- [П]
  damage = { 120, 180, 240 }, -- [П]
 },
}

-- UNVERIFIED_L3: particle paths specified by Package 6 brief; CP layouts and VPK presence not independently
-- confirmed on this remote workstation (absent from docs/reference/dota2/resources/assets.csv).
BrewCyclic.ASSETS = {
 earthBoulderFx = "particles/units/heroes/hero_brewmaster/brewmaster_hurl_boulder.vpcf",
 earthExplodeFx = "particles/units/heroes/hero_brewmaster/brewmaster_hurl_boulder_explode.vpcf",
 fireOwnerFx = "particles/units/heroes/hero_brewmaster/brewmaster_fire_immolation_owner_flame.vpcf",
 fireRingFx = "particles/units/heroes/hero_brewmaster/brewmaster_drunken_stance_fire_ground_ring.vpcf",
 fireHitFx = "particles/units/heroes/hero_brewmaster/brewmaster_fire_immolation_child.vpcf",
 stormTornadoFx = "particles/units/heroes/hero_invoker/invoker_tornado.vpcf",
 stormCycloneFx = "particles/units/heroes/hero_brewmaster/brewmaster_cyclone.vpcf",
 voidPulseFx = "particles/units/heroes/hero_brewmaster/brewmaster_void_pulse.vpcf",
 voidGroundFx = "particles/units/heroes/hero_brewmaster/brewmaster_void_pulse_ground_dark.vpcf",
 voidPullTargetFx = "particles/units/heroes/hero_brewmaster/brewmaster_void_astral_pull_effect.vpcf",
}

local function now()
 return (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
end

local function isValid(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function isAlive(u)
 return isValid(u) and (not u.IsAlive or u:IsAlive())
end

local function clampLvl(lvl)
 local n = math.floor(tonumber(lvl) or 1)
 if n < 1 then return 1 end
 if n > 3 then return 3 end
 return n
end

local function borFlags(...)
 local args = { ... }
 if bit and bit.bor then
  local res = 0
  for _, v in ipairs(args) do res = bit.bor(res, v or 0) end
  return res
 end
 local res = 0
 for _, v in ipairs(args) do res = res + (v or 0) end
 return res
end

local function isBossUnit(u)
 return BossImmunity.isBoss(u)
end

local function resolveOwner(unit)
 if not isValid(unit) then return nil end
 if unit.wcBrewShell and isValid(unit.wcBrewOwner) then
  return unit.wcBrewOwner
 end
 return unit
end

local function getGiftsMod(unit)
 local owner = resolveOwner(unit)
 if not owner or not owner.FindModifierByName then return nil, owner end
 return owner:FindModifierByName("modifier_winter_gifts"), owner
end

local function getCycle(h)
 if isValid(h) and h.HasScepter and h:HasScepter() then
  return BrewCyclic.SCEPTER_CYCLE
 end
 return BrewCyclic.BASE_CYCLE
end

local function findIndex(list, name)
 for i, v in ipairs(list) do
  if v == name then return i end
 end
 return nil
end

local function hideAbility(ab)
 if not isValid(ab) then return end
 if ab.SetHidden then ab:SetHidden(true) end
 if ab.SetActivated then ab:SetActivated(false) end
end

local function showAbility(ab)
 if not isValid(ab) then return end
 if ab.SetHidden then ab:SetHidden(false) end
 if ab.SetActivated then ab:SetActivated(true) end
end

local function popWorldFx(path, pos, radius)
 if not path or not ParticleManager then return nil end
 local fx = ParticleManager:CreateParticle(path, PATTACH_WORLDORIGIN, nil)
 if fx ~= nil then
  if pos then ParticleManager:SetParticleControl(fx, 0, pos) end
  if radius then ParticleManager:SetParticleControl(fx, 1, Vector(radius, radius, radius)) end
  ParticleManager:ReleaseParticleIndex(fx)
 end
 return fx
end

local function popAttachFx(path, target, pos)
 if not path or not ParticleManager or not isValid(target) then return nil end
 local fx = ParticleManager:CreateParticle(path, PATTACH_ABSORIGIN_FOLLOW, target)
 if fx ~= nil then
  if pos then ParticleManager:SetParticleControl(fx, 0, pos) end
  ParticleManager:ReleaseParticleIndex(fx)
 end
 return fx
end

local function emitSafeSound(unit, soundName)
 if isValid(unit) and unit.EmitSound and soundName then
  pcall(unit.EmitSound, unit, soundName)
 end
end

local function hideAllOtherCyclic(h, keepName)
 if not isValid(h) or not h.FindAbilityByName then return end
 for _, name in ipairs(BrewCyclic.ALL_ABILITIES) do
  if name ~= keepName then
   hideAbility(h:FindAbilityByName(name))
  end
 end
end

local function ensureAbility(h, name)
 if not isValid(h) then return nil end
 local ab = h.FindAbilityByName and h:FindAbilityByName(name) or nil
 if not isValid(ab) and h.AddAbility then
  ab = h:AddAbility(name)
 end
 return isValid(ab) and ab or nil
end

local function applySharedCooldown(ab, remCd)
 if not isValid(ab) or remCd <= 0 then return end
 local curCd = (ab.GetCooldownTimeRemaining and ab:GetCooldownTimeRemaining()) or 0
 if curCd < remCd - 0.05 and ab.StartCooldown then
  ab:StartCooldown(remCd)
 end
end

local function restoreNativeSplit(m, h)
 if not isValid(h) then
  if m then m.brewCycleActive = nil end
  return
 end
 local split = h.FindAbilityByName and h:FindAbilityByName(BrewCyclic.NATIVE_SPLIT) or nil
 local activeName = m and m.brewCycleActive or nil
 if activeName and activeName ~= BrewCyclic.NATIVE_SPLIT then
  local activeAb = h.FindAbilityByName and h:FindAbilityByName(activeName) or nil
  if isValid(activeAb) and isValid(split) and h.SwapAbilities then
   h:SwapAbilities(activeName, BrewCyclic.NATIVE_SPLIT, false, true)
  end
 end
 hideAllOtherCyclic(h, nil)
 showAbility(split)
 if m then m.brewCycleActive = nil end
end

function BrewCyclic.init()
 if LinkLuaModifier then
  LinkLuaModifier("modifier_wc_brew_fire_fury", "winter/modifier_wc_brew_cyclic", LUA_MODIFIER_MOTION_NONE)
  LinkLuaModifier("modifier_wc_brew_storm_cyclone", "winter/modifier_wc_brew_cyclic", LUA_MODIFIER_MOTION_VERTICAL)
  LinkLuaModifier("modifier_wc_brew_void_pull", "winter/modifier_wc_brew_cyclic", LUA_MODIFIER_MOTION_HORIZONTAL)
 end
end
-- Link on both Server and Client VM load so client tooltips/prediction stay in sync.
BrewCyclic.init()

function BrewCyclic.precache(ctx)
 if not PrecacheResource then return end
 for _, path in pairs(BrewCyclic.ASSETS) do
  PrecacheResource("particle", path, ctx)
 end
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_invoker.vsndevts", ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_brewmaster.vsndevts", ctx)
end

function BrewCyclic.sync(m)
 if not m or m.kind ~= "brewmaster" then return false end
 local h = m.h
 if not isValid(h) then return false end
 local split = h.FindAbilityByName and h:FindAbilityByName(BrewCyclic.NATIVE_SPLIT) or nil
 local giftOn = m.on and m.on[4] == 1
 if not giftOn then
  restoreNativeSplit(m, h)
  return false
 end
 local activeExisting = m.brewCycleActive and h.FindAbilityByName and h:FindAbilityByName(m.brewCycleActive) or nil
 local splitLvlRaw = (isValid(split) and split.GetLevel and split:GetLevel()) or 0
 local activeLvlRaw = (isValid(activeExisting) and activeExisting.GetLevel and activeExisting:GetLevel()) or 0
 local effectiveLvl = math.max(splitLvlRaw, activeLvlRaw)
 if not isValid(split) or effectiveLvl < 1 then
  if m.brewCycleActive then
   restoreNativeSplit(m, h)
  else
   hideAllOtherCyclic(h, nil)
  end
  return false
 end
 if activeLvlRaw > splitLvlRaw and split.SetLevel then
  split:SetLevel(clampLvl(activeLvlRaw))
 end
 local splitLvl = clampLvl(effectiveLvl)

 local cycle = getCycle(h)
 local idx = math.floor(tonumber(m.brewCycleIdx) or 1)
 if idx < 1 or idx > #cycle then
  idx = 1
 end
 m.brewCycleIdx = idx
 local targetName = cycle[idx]
 local targetAb = ensureAbility(h, targetName)
 if not targetAb then
  return false
 end

 local prevName = m.brewCycleActive or BrewCyclic.NATIVE_SPLIT
 local swappedNow = false
 local livePrevRem = nil
 if prevName ~= targetName then
  local prevAb = h.FindAbilityByName and h:FindAbilityByName(prevName) or nil
  if prevName ~= BrewCyclic.NATIVE_SPLIT and isValid(prevAb) and prevAb.GetCooldownTimeRemaining then
   livePrevRem = math.max(0, tonumber(prevAb:GetCooldownTimeRemaining()) or 0)
  end
  if isValid(prevAb) and h.SwapAbilities then
   h:SwapAbilities(prevName, targetName, false, true)
  end
  hideAbility(prevAb)
  m.brewCycleActive = targetName
  swappedNow = true
 end

 hideAbility(split)
 hideAllOtherCyclic(h, targetName)
 showAbility(targetAb)
 if targetAb.SetLevel and ((targetAb.GetLevel and targetAb:GetLevel()) or 0) ~= splitLvl then
  targetAb:SetLevel(splitLvl)
 end

 -- Preserve shared R cooldown across syncs and passive Matryoshka shell transitions while respecting
 -- freezeRest (shifted on active ability) and Refresher Orb (EndCooldown clearing live CD to 0).
 local curTime = now()
 local liveTargetRem = (targetAb.GetCooldownTimeRemaining and tonumber(targetAb:GetCooldownTimeRemaining())) or 0
 if not swappedNow then
  if liveTargetRem <= 0.01 and (tonumber(m.brewCycleCdUntil) or 0) > curTime then
   -- Active R ability was externally refreshed (e.g., Refresher Orb): clear stale timestamp instead of re-applying 10s CD.
   m.brewCycleCdUntil = 0
  elseif liveTargetRem > 0 then
   local untilFromLive = curTime + liveTargetRem
   if untilFromLive > (tonumber(m.brewCycleCdUntil) or 0) + 0.05 then
    m.brewCycleCdUntil = untilFromLive
   end
  end
 elseif livePrevRem ~= nil then
  -- Swapping between two cyclic abilities (e.g., Scepter dropped while on Void): trust live CD from previous cyclic handle.
  m.brewCycleCdUntil = livePrevRem > 0 and (curTime + livePrevRem) or 0
  if livePrevRem > 0 then
   applySharedCooldown(targetAb, livePrevRem)
  elseif targetAb.EndCooldown then
   targetAb:EndCooldown()
  end
  return true
 end

 local remCd = math.max(0, (tonumber(m.brewCycleCdUntil) or 0) - curTime)
 if remCd > 0 and liveTargetRem < remCd - 0.05 then
  applySharedCooldown(targetAb, remCd)
 end
 return true
end

function BrewCyclic.advanceAndStartCooldown(h, castAbilityName)
 local m, owner = getGiftsMod(h)
 if not m or m.kind ~= "brewmaster" or not m.on or m.on[4] ~= 1 or not isValid(owner) then
  return false
 end
 local split = owner.FindAbilityByName and owner:FindAbilityByName(BrewCyclic.NATIVE_SPLIT) or nil
 local castAb = (owner.FindAbilityByName and castAbilityName and owner:FindAbilityByName(castAbilityName)) or nil
 local splitLvl = clampLvl(math.max(
  (isValid(split) and split.GetLevel and split:GetLevel()) or 0,
  (isValid(castAb) and castAb.GetLevel and castAb:GetLevel()) or 0,
  1
 ))

 local cycle = getCycle(owner)
 local curIdx = findIndex(cycle, castAbilityName) or math.floor(tonumber(m.brewCycleIdx) or 1)
 local nextIdx
 if curIdx < 1 or curIdx >= #cycle then
  nextIdx = 1
 else
  nextIdx = curIdx + 1
 end

 local prevName = m.brewCycleActive or castAbilityName or BrewCyclic.NATIVE_SPLIT
 local nextName = cycle[nextIdx]
 local nextAb = ensureAbility(owner, nextName)
 if not nextAb then return false end

 if prevName ~= nextName then
  local prevAb = owner.FindAbilityByName and owner:FindAbilityByName(prevName) or nil
  if isValid(prevAb) and owner.SwapAbilities then
   owner:SwapAbilities(prevName, nextName, false, true)
  end
  hideAbility(prevAb)
 end

 hideAbility(split)
 hideAllOtherCyclic(owner, nextName)
 showAbility(nextAb)
 if nextAb.SetLevel then nextAb:SetLevel(splitLvl) end

 local cd = BrewCyclic.CFG.SHARED_COOLDOWN
 m.brewCycleIdx = nextIdx
 m.brewCycleActive = nextName
 m.brewCycleCdUntil = now() + cd

 if nextAb.EndCooldown then nextAb:EndCooldown() end
 if nextAb.StartCooldown then nextAb:StartCooldown(cd) end
 if isValid(castAb) and castAb ~= nextAb and castAb.StartCooldown then
  castAb:StartCooldown(cd)
 end
 return true
end

function BrewCyclic.cleanup(m)
 if not m then return end
 m.brewTornadoToken = (m.brewTornadoToken or 0) + 1
 local h = m.h
 if isValid(h) then
  local stormAb = h.FindAbilityByName and h:FindAbilityByName("wc_brew_storm_tornado") or nil
  if isValid(stormAb) then
   stormAb._stormHitMap = nil
   stormAb._stormCastSeq = 0
  end
  if h.RemoveModifierByName then
   h:RemoveModifierByName("modifier_wc_brew_fire_fury")
  end
  restoreNativeSplit(m, h)
 end
 m.brewCycleCdUntil = nil
 m.brewCycleIdx = nil
 m.brewCycleActive = nil
end

-- =========================================================================
-- Stage 1 — Earth: wc_brew_earth_boulder (Hurl Boulder, 250 AoE)
-- =========================================================================
wc_brew_earth_boulder = class({})

function wc_brew_earth_boulder:GetAbilityTextureName()
 return "brewmaster_earth_hurl_boulder"
end

function wc_brew_earth_boulder:GetBehavior()
 return borFlags(DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_ABILITY_BEHAVIOR_AOE)
end

function wc_brew_earth_boulder:GetAOERadius()
 return BrewCyclic.CFG.earth.aoeRadius
end

function wc_brew_earth_boulder:GetCastRange()
 return BrewCyclic.CFG.earth.castRange
end

function wc_brew_earth_boulder:GetAbilityTargetTeam()
 return DOTA_UNIT_TARGET_TEAM_ENEMY
end

function wc_brew_earth_boulder:GetAbilityTargetType()
 return borFlags(DOTA_UNIT_TARGET_HERO, DOTA_UNIT_TARGET_BASIC)
end

function wc_brew_earth_boulder:OnSpellStart()
 if not IsServer() then return end
 local caster = self:GetCaster()
 local target = self:GetCursorTarget()
 if not isValid(caster) or not isAlive(target) then return end
 -- UNVERIFIED_L3: sound event name pending verification against game_sounds_brewmaster.vsndevts.
 emitSafeSound(caster, "Hero_Brewmaster.Attack")
 if ProjectileManager and ProjectileManager.CreateTrackingProjectile then
  require("winter.io_r7").track({
   Target = target,
   Source = caster,
   Ability = self,
   EffectName = BrewCyclic.ASSETS.earthBoulderFx,
   iMoveSpeed = BrewCyclic.CFG.earth.speed,
   bDodgeable = true,
   bVisibleToEnemies = true,
   bProvidesVision = true,
   iVisionRadius = BrewCyclic.CFG.earth.aoeRadius,
   iVisionTeamNumber = caster:GetTeamNumber(),
  })
 end
 BrewCyclic.advanceAndStartCooldown(caster, "wc_brew_earth_boulder")
end

function wc_brew_earth_boulder:OnProjectileThink_ExtraData(pos,data)
 require("winter.io_r7").thinkTracking(pos,data)
end
function wc_brew_earth_boulder:OnProjectileHit_ExtraData(target,loc,extra)
 if not require("winter.io_r7").endTracking(extra) then return true end
 return self:OnProjectileHit(target,loc)
end

function wc_brew_earth_boulder:OnProjectileHit(target, loc)
 if not IsServer() then return true end
 if not isValid(target) then return true end
 local caster = self:GetCaster()
 if not isValid(caster) then return true end
 local impactPos = loc or (target.GetAbsOrigin and target:GetAbsOrigin()) or Vector(0, 0, 0)
 local lvl = clampLvl(self:GetLevel())
 local radius = BrewCyclic.CFG.earth.aoeRadius
 local dmg = BrewCyclic.CFG.earth.damage[lvl]
 local stunDur = BrewCyclic.CFG.earth.stunDuration

 -- UNVERIFIED_L3: CP layout for brewmaster_hurl_boulder_explode.vpcf pending L3 check.
 popWorldFx(BrewCyclic.ASSETS.earthExplodeFx, impactPos, radius)
 -- UNVERIFIED_L3: sound event name pending verification against game_sounds_brewmaster.vsndevts.
 emitSafeSound(target, "Hero_Brewmaster.Brawler.Crit")

 if FindUnitsInRadius then
  local enemies = FindUnitsInRadius(
   caster:GetTeamNumber(),
   impactPos,
   nil,
   radius,
   DOTA_UNIT_TARGET_TEAM_ENEMY,
   borFlags(DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_HERO),
   DOTA_UNIT_TARGET_FLAG_NONE,
   FIND_CLOSEST,
   false
  )
  for _, u in ipairs(enemies or {}) do
   if isAlive(u) and not (u.IsMagicImmune and u:IsMagicImmune()) then
    if u.AddNewModifier and not isBossUnit(u) then
     u:AddNewModifier(caster, self, "modifier_stunned", { duration = stunDur })
    end
    if ApplyDamage then
     ApplyDamage({
      victim = u,
      attacker = caster,
      ability = self,
      damage = dmg,
      damage_type = DAMAGE_TYPE_MAGICAL,
     })
    end
   end
  end
 end
 return true
end

-- =========================================================================
-- Stage 2 — Fire: wc_brew_fire_fury (10s Immolation + Phase)
-- =========================================================================
wc_brew_fire_fury = class({})

function wc_brew_fire_fury:GetAbilityTextureName()
 return "brewmaster_fire_permanent_immolation"
end

function wc_brew_fire_fury:GetBehavior()
 return borFlags(DOTA_ABILITY_BEHAVIOR_NO_TARGET, DOTA_ABILITY_BEHAVIOR_IMMEDIATE)
end

function wc_brew_fire_fury:OnSpellStart()
 if not IsServer() then return end
 local caster = self:GetCaster()
 if not isAlive(caster) then return end
 local lvl = clampLvl(self:GetLevel())
 -- UNVERIFIED_L3: sound event name pending verification against game_sounds_brewmaster.vsndevts.
 emitSafeSound(caster, "Hero_Brewmaster.ThunderClap")
 if caster.AddNewModifier then
  caster:AddNewModifier(caster, self, "modifier_wc_brew_fire_fury", {
   duration = BrewCyclic.CFG.fire.duration,
   radius = BrewCyclic.CFG.fire.radius,
   dps = BrewCyclic.CFG.fire.dps[lvl],
   tick_interval = BrewCyclic.CFG.fire.tickInterval,
   ms_bonus = BrewCyclic.CFG.fire.msBonusPct,
   status_resist = BrewCyclic.CFG.fire.statusResistPct,
   owner_fx = BrewCyclic.ASSETS.fireOwnerFx,
   ring_fx = BrewCyclic.ASSETS.fireRingFx,
   hit_fx = BrewCyclic.ASSETS.fireHitFx,
  })
 end
 BrewCyclic.advanceAndStartCooldown(caster, "wc_brew_fire_fury")
end

-- =========================================================================
-- Stage 3 — Storm / Air: wc_brew_storm_tornado (4-way half-range Tornado)
-- =========================================================================
wc_brew_storm_tornado = class({})

function wc_brew_storm_tornado:GetAbilityTextureName()
 return "invoker_tornado"
end

function wc_brew_storm_tornado:GetBehavior()
 return DOTA_ABILITY_BEHAVIOR_POINT
end

function wc_brew_storm_tornado:GetCastRange()
 return BrewCyclic.CFG.storm.castRange
end

function wc_brew_storm_tornado:OnSpellStart()
 if not IsServer() then return end
 local caster = self:GetCaster()
 if not isValid(caster) then return end
 local origin = caster:GetAbsOrigin()
 local cursor = self:GetCursorPosition()
 local dx, dy = 0, 0
 if cursor then
  dx = (cursor.x or 0) - (origin.x or 0)
  dy = (cursor.y or 0) - (origin.y or 0)
 end
 local dlen = math.sqrt(dx * dx + dy * dy)
 if dlen < 1e-4 then
  local fwd = caster.GetForwardVector and caster:GetForwardVector() or Vector(1, 0, 0)
  dx, dy = fwd.x or 1, fwd.y or 0
  dlen = math.sqrt(dx * dx + dy * dy)
 end
 if dlen < 1e-4 then
  dx, dy = 1, 0
 else
  dx, dy = dx / dlen, dy / dlen
 end

 local lvl = clampLvl(self:GetLevel())
 local dist = BrewCyclic.CFG.storm.distance[lvl]
 local speed = BrewCyclic.CFG.storm.speed
 local radius = BrewCyclic.CFG.storm.radius

 self._stormCastSeq = (self._stormCastSeq or 0) + 1
 self._stormHitMap = {}

 -- UNVERIFIED_L3: sound event name pending verification against game_sounds_invoker.vsndevts.
 emitSafeSound(caster, "Hero_Invoker.Tornado.Cast")

 -- Exact 0 / 90 / 180 / 270 degree orthogonal basis (avoids trig epsilon drift).
 local dirs = {
  Vector(dx, dy, 0),
  Vector(-dy, dx, 0),
  Vector(-dx, -dy, 0),
  Vector(dy, -dx, 0),
 }
 if ProjectileManager and ProjectileManager.CreateLinearProjectile then
  for _, dir in ipairs(dirs) do
   require("winter.io_r7").linear({
    Ability = self,
    EffectName = BrewCyclic.ASSETS.stormTornadoFx,
    vSpawnOrigin = Vector(origin.x, origin.y, origin.z),
    fDistance = dist,
    fStartRadius = radius,
    fEndRadius = radius,
    Source = caster,
    iUnitTargetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY,
    iUnitTargetType = borFlags(DOTA_UNIT_TARGET_HERO, DOTA_UNIT_TARGET_BASIC),
    iUnitTargetFlags = DOTA_UNIT_TARGET_FLAG_NONE,
    vVelocity = dir * speed,
    bHasFrontalCone = false,
    bProvidesVision = true,
    iVisionRadius = radius,
    iVisionTeamNumber = caster:GetTeamNumber(),
   })
  end
 end
 BrewCyclic.advanceAndStartCooldown(caster, "wc_brew_storm_tornado")
end

function wc_brew_storm_tornado:OnProjectileHit_ExtraData(target,loc,extra)
 if not target then require("winter.io_r7").resumeLinear(extra,loc) return false end
 return self:OnProjectileHit(target,loc)
end

function wc_brew_storm_tornado:OnProjectileHit(target, loc)
 if not IsServer() then return false end
 if not isAlive(target) then return false end
 local caster = self:GetCaster()
 if not isValid(caster) then return false end
 if target.IsMagicImmune and target:IsMagicImmune() then return false end
 if target.HasModifier and target:HasModifier("modifier_wc_brew_storm_cyclone") then return false end

 local lvl = clampLvl(self:GetLevel())
 local liftDur = BrewCyclic.CFG.storm.liftDuration[lvl]
 local landingDmg = BrewCyclic.CFG.storm.landingDamage[lvl]
 local busy = (target.IsCurrentlyVerticalMotionControlled and target:IsCurrentlyVerticalMotionControlled())
  or (target.IsCurrentlyHorizontalMotionControlled and target:IsCurrentlyHorizontalMotionControlled())

 if isBossUnit(target) or busy then
  if self._stormCastSeq and self._stormCastSeq > 0 then
   self._stormHitMap = self._stormHitMap or {}
   local key = (target.entindex and target:entindex()) or tostring(target)
   if self._stormHitMap[key] == self._stormCastSeq then
    return false
   end
   self._stormHitMap[key] = self._stormCastSeq
  end
  if ApplyDamage then
   ApplyDamage({
    victim = target,
    attacker = caster,
    ability = self,
    damage = landingDmg,
    damage_type = DAMAGE_TYPE_MAGICAL,
   })
  end
 elseif target.AddNewModifier then
  target:AddNewModifier(caster, self, "modifier_wc_brew_storm_cyclone", {
   duration = liftDur,
   height = BrewCyclic.CFG.storm.liftHeight,
   landing_damage = landingDmg,
   cyclone_fx = BrewCyclic.ASSETS.stormCycloneFx,
  })
 end
 return false
end

-- =========================================================================
-- Stage 4 — Void (Scepter ONLY): wc_brew_void_pull (300 AoE vector pull)
-- =========================================================================
wc_brew_void_pull = class({})

function wc_brew_void_pull:GetAbilityTextureName()
 return "brewmaster_void_astral_pulse"
end

function wc_brew_void_pull:GetBehavior()
 return borFlags(
  DOTA_ABILITY_BEHAVIOR_POINT,
  DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING,
  DOTA_ABILITY_BEHAVIOR_AOE
 )
end

function wc_brew_void_pull:GetAOERadius()
 return BrewCyclic.CFG.void.aoeRadius
end

function wc_brew_void_pull:GetCastRange()
 return BrewCyclic.CFG.void.castRange
end

function wc_brew_void_pull:GetVectorTargetRange()
 return BrewCyclic.CFG.void.pullDistance
end

function wc_brew_void_pull:GetVectorTargetStartRadius()
 return BrewCyclic.CFG.void.aoeRadius
end

function wc_brew_void_pull:GetVectorTargetEndRadius()
 return BrewCyclic.CFG.void.aoeRadius
end

function wc_brew_void_pull:OnSpellStart()
 if not IsServer() then return end
 local caster = self:GetCaster()
 if not isValid(caster) then return end
 local casterPos = caster:GetAbsOrigin()
 local cursor = self:GetCursorPosition() or casterPos

 -- Consume generalized vector target stored by winter/second.lua (DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION).
 local dx, dy = 0, 0
 local vecRec = caster.wcVectors and caster.wcVectors["wc_brew_void_pull"] or nil
 if vecRec and vecRec.pos and (now() - (tonumber(vecRec.at) or -100)) <= BrewCyclic.CFG.void.vectorFreshSeconds then
  dx = (vecRec.pos.x or 0) - (cursor.x or 0)
  dy = (vecRec.pos.y or 0) - (cursor.y or 0)
  caster.wcVectors["wc_brew_void_pull"] = nil
 end
 local dlen = math.sqrt(dx * dx + dy * dy)
 if dlen < 1e-4 then
  dx = (cursor.x or 0) - (casterPos.x or 0)
  dy = (cursor.y or 0) - (casterPos.y or 0)
  dlen = math.sqrt(dx * dx + dy * dy)
 end
 if dlen < 1e-4 then
  local fwd = caster.GetForwardVector and caster:GetForwardVector() or Vector(1, 0, 0)
  dx, dy = fwd.x or 1, fwd.y or 0
  dlen = math.sqrt(dx * dx + dy * dy)
 end
 if dlen < 1e-4 then
  dx, dy = 1, 0
 else
  dx, dy = dx / dlen, dy / dlen
 end

 local lvl = clampLvl(self:GetLevel())
 local radius = BrewCyclic.CFG.void.aoeRadius
 local dmg = BrewCyclic.CFG.void.damage[lvl]

 -- UNVERIFIED_L3: CP layouts for Void Pulse / Ground Dark particles pending L3 check.
 popWorldFx(BrewCyclic.ASSETS.voidPulseFx, cursor, radius)
 popWorldFx(BrewCyclic.ASSETS.voidGroundFx, cursor, radius)
 -- Verified native Brewmaster sound event from Valve aghanim2020/continuum (resource_references.csv:6108,
 -- game_sounds_brewmaster.vsndevts); replaces unconfirmed Hero_Brewmaster.Void.Pulse until Void-specific
 -- soundbank entries are exported locally.
 emitSafeSound(caster, "Hero_Brewmaster.Brawler.Cast")

 if FindUnitsInRadius then
  local enemies = FindUnitsInRadius(
   caster:GetTeamNumber(),
   cursor,
   nil,
   radius,
   DOTA_UNIT_TARGET_TEAM_ENEMY,
   borFlags(DOTA_UNIT_TARGET_BASIC, DOTA_UNIT_TARGET_HERO),
   DOTA_UNIT_TARGET_FLAG_NONE,
   FIND_CLOSEST,
   false
  )
  for _, u in ipairs(enemies or {}) do
   if isAlive(u) and not (u.IsMagicImmune and u:IsMagicImmune()) then
    -- UNVERIFIED_L3: CP layout for brewmaster_void_astral_pull_effect.vpcf pending L3 check.
    popAttachFx(BrewCyclic.ASSETS.voidPullTargetFx, u, u.GetAbsOrigin and u:GetAbsOrigin() or cursor)
    if ApplyDamage then
     ApplyDamage({
      victim = u,
      attacker = caster,
      ability = self,
      damage = dmg,
      damage_type = DAMAGE_TYPE_MAGICAL,
     })
    end
    local busy = (u.IsCurrentlyHorizontalMotionControlled and u:IsCurrentlyHorizontalMotionControlled())
     or (u.IsCurrentlyVerticalMotionControlled and u:IsCurrentlyVerticalMotionControlled())
    if isAlive(u) and not isBossUnit(u) and not busy and u.AddNewModifier then
     u:AddNewModifier(caster, self, "modifier_wc_brew_void_pull", {
      duration = BrewCyclic.CFG.void.pullDuration,
      distance = BrewCyclic.CFG.void.pullDistance,
      dir_x = dx,
      dir_y = dy,
     })
    end
   end
  end
 end

 BrewCyclic.advanceAndStartCooldown(caster, "wc_brew_void_pull")
end

return BrewCyclic
