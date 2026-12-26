-- Shared Observation & Telemetry Layer (WorldObserver).
-- Implements 01_DIRECTOR.md 3-metric separation (Intensity, UpcomingThreat, TeamReserve),
-- 30s door-proximity history for R6 §16.4 weighted safe-room selection, and strict
-- Alien: Isolation local perception filtering for combat units.
local ArenaCfg = require("winter.arena_cfg")
local Observer = {}
Observer.__index = Observer

local function clamp(v, lo, hi)
 if v < lo then return lo end
 if v > hi then return hi end
 return v
end

local function dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

-- Provisional R6 / AI Research tuning parameters (all configurable).
Observer.DEFAULTS = {
 intensityTau = 11.0, -- exponential decay time constant (seconds) [П]
 damageWeightMaxHp = 1.65, -- delta intensity per 100% maxHp taken [П]
 ccDelta = 0.16, -- delta intensity when hit by hard CC [П]
 downDelta = 0.55, -- delta intensity on hero death [П]
 lowHpBoostThreshold = 35, -- % HP below which passive stress ticks up [П]
 lowHpBoostPerSec = 0.045,
 personalCrisisFloor = 0.72, -- floor when a hero is critically endangered or 0-heart [П]
 doorWindowSeconds = 30.0, -- R6 §16.4 rolling door-proximity window
 doorNearRadius = 2200, -- proximity threshold to count door camping [П]
 localVisionRadius = 1350, -- default local perception radius for combat units [П]
 roleThreat = {
  ordinary = 0.035,
  small = 0.030,
  medium = 0.095,
  ranged = 0.060,
  caster = 0.090,
  support = 0.080,
  captain = 0.240,
  boss = 0.650,
 },
}

-- Safe room fallback coordinates around arena center (offset dynamically by arena center if present).
Observer.DEFAULT_DOOR_OFFSETS = {
 left = { x = -3600, y = 0, z = 0 },
 right = { x = 3600, y = 0, z = 0 },
 bottom = { x = 0, y = -3600, z = 0 },
}

local function isDummyOrSelf(heroKey, attacker, abilityName)
 if abilityName == "pudge_rot" or abilityName == "huskar_burning_spear" or abilityName == "phoenix_icarus_dive" or abilityName == "phoenix_sun_ray" then
  return true
 end
 if attacker then
  local atkKey = attacker.entindex and attacker:entindex() or attacker.id
  if atkKey ~= nil and atkKey == heroKey then return true end
  local name = attacker.GetUnitName and attacker:GetUnitName() or attacker.unitName
  if name and string.find(name, "dummy", 1, true) then return true end
 end
 return false
end

function Observer.new(opts)
 opts = opts or {}
 local cfg = {}
 for k, v in pairs(Observer.DEFAULTS) do cfg[k] = v end
 for k, v in pairs(opts.cfg or {}) do cfg[k] = v end
 return setmetatable({
  cfg = cfg,
  lastUpdateAt = nil,
  heroIntensity = {}, -- [heroKey] = 0..1
  heroPendingDelta = {}, -- [heroKey] = accumulated spike since last update
  heroLastMaxHp = {},
  doorSamples = {}, -- rolling list of { t, weights = { left=..., right=..., bottom=... } }
  doorPositions = nil, -- optional explicit world coords { left={x,y,z}, right=..., bottom=... }
  reservedThreat = 0,
  counters = {
   heals = 0,
   ccEvents = 0,
   targetSwitches = 0,
  },
  lastSummary = nil,
 }, Observer)
end

function Observer:reset()
 self.lastUpdateAt = nil
 self.heroIntensity = {}
 self.heroPendingDelta = {}
 self.heroLastMaxHp = {}
 self.doorSamples = {}
 self.reservedThreat = 0
 self.counters = { heals = 0, ccEvents = 0, targetSwitches = 0 }
 self.lastSummary = nil
end

function Observer:setDoorPositions(doors)
 self.doorPositions = doors
end

function Observer:setReservedThreat(value)
 self.reservedThreat = math.max(0, tonumber(value) or 0)
end

function Observer:onHeroDamage(heroKey, amount, attacker, abilityName, maxHp)
 if not heroKey or (amount or 0) <= 0 then return end
 if isDummyOrSelf(heroKey, attacker, abilityName) then return end
 local denom = math.max(100, tonumber(maxHp) or self.heroLastMaxHp[heroKey] or 1000)
 local delta = (amount / denom) * self.cfg.damageWeightMaxHp
 self.heroPendingDelta[heroKey] = (self.heroPendingDelta[heroKey] or 0) + math.min(0.65, delta)
end

function Observer:onHeroDown(heroKey)
 if not heroKey then return end
 self.heroPendingDelta[heroKey] = (self.heroPendingDelta[heroKey] or 0) + self.cfg.downDelta
end

function Observer:onHeroRevive(heroKey)
 if not heroKey then return end
 self.heroIntensity[heroKey] = math.min(self.heroIntensity[heroKey] or 0, 0.45)
end

function Observer:onHeroHeal(heroKey, amount)
 self.counters.heals = self.counters.heals + 1
 if heroKey and (amount or 0) > 0 then
  local denom = math.max(100, self.heroLastMaxHp[heroKey] or 1000)
  local relief = math.min(0.12, (amount / denom) * 0.25)
  self.heroIntensity[heroKey] = clamp((self.heroIntensity[heroKey] or 0) - relief, 0, 1)
 end
end

function Observer:onHeroCC(heroKey, duration)
 self.counters.ccEvents = self.counters.ccEvents + 1
 if heroKey then
  local scale = clamp((tonumber(duration) or 1.0) / 1.5, 0.35, 1.5)
  self.heroPendingDelta[heroKey] = (self.heroPendingDelta[heroKey] or 0) + self.cfg.ccDelta * scale
 end
end

function Observer:onTargetSwitch()
 self.counters.targetSwitches = self.counters.targetSwitches + 1
end

local function resolveDoors(self, center)
 if self.doorPositions then return self.doorPositions end
 local cx, cy = center and center.x or 0, center and center.y or 0
 local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local scale = (prof and prof.scaleFactor) or 1.0
 local isInner = prof and prof.id == "inner_5280"
 local coliseumHalf = (prof and prof.map and prof.map.coliseumHalf) or 5000
 local ringOffset = isInner and (coliseumHalf - 5000) or 0
 local out = {}
 for id, off in pairs(Observer.DEFAULT_DOOR_OFFSETS) do
  local ox = off.x == 0 and 0 or ((off.x > 0 and 1 or -1) * (math.abs(off.x) * scale + ringOffset))
  local oy = off.y == 0 and 0 or ((off.y > 0 and 1 or -1) * (math.abs(off.y) * scale + ringOffset))
  out[id] = { x = cx + ox, y = cy + oy, z = off.z }
 end
 return out
end

local function sampleDoors(self, now, heroes, center)
 local doors = resolveDoors(self, center)
 local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local scale = (prof and prof.scaleFactor) or 1.0
 local courtLim = (ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or math.huge
 local nearR = math.min(self.cfg.doorNearRadius * scale, courtLim)
 local sample = { t = now, weights = {} }
 for doorId, dpos in pairs(doors) do
  local score = 0
  local aliveCnt = 0
  for _, h in ipairs(heroes or {}) do
   if h.alive then
    aliveCnt = aliveCnt + 1
    local d = dist2D(h.pos, dpos)
    if d < nearR then
     score = score + (1 - d / nearR)
    end
   end
  end
  sample.weights[doorId] = aliveCnt > 0 and (score / aliveCnt) or 0
 end
 self.doorSamples[#self.doorSamples + 1] = sample
 local cutoff = now - self.cfg.doorWindowSeconds
 while #self.doorSamples > 0 and self.doorSamples[1].t < cutoff do
  table.remove(self.doorSamples, 1)
 end
 local avg = {}
 for doorId in pairs(doors) do
  local sum = 0
  for i = 1, #self.doorSamples do
   sum = sum + (self.doorSamples[i].weights[doorId] or 0)
  end
  avg[doorId] = #self.doorSamples > 0 and (sum / #self.doorSamples) or 0
 end
 return avg
end

-- Update all 3 Director metrics + door exposure from a freshly built WorldState snapshot.
function Observer:update(snap)
 local now = snap.time or 0
 local dt = self.lastUpdateAt and math.max(0, math.min(2.0, now - self.lastUpdateAt)) or 0.2
 self.lastUpdateAt = now
 local decay = math.exp(-dt / math.max(0.5, self.cfg.intensityTau))

 -- 1. Per-hero & Team Intensity
 local perHero = {}
 local livingMax, livingSum, livingCount = 0, 0, 0
 local zeroHeartCount = 0
 local crisisHeroId = nil
 local maxPersonalCrisis = 0
 local hpRatioSum, mpRatioSum, heartRatioSum, readyRatioSum = 0, 0, 0, 0

 for _, h in ipairs(snap.heroes or {}) do
  local key = h.entindex or h.playerId
  self.heroLastMaxHp[key] = math.max(100, h.maxHp or 1000)
  local prev = self.heroIntensity[key] or 0
  local delta = self.heroPendingDelta[key] or 0
  self.heroPendingDelta[key] = 0

  if h.alive then
   if (h.hpPct or 100) < self.cfg.lowHpBoostThreshold then
    delta = delta + self.cfg.lowHpBoostPerSec * dt
   end
   if h.status and (h.status.stunned or h.status.rooted or h.status.silenced) then
    delta = delta + 0.08 * dt
   end
  end

  local cur = clamp(prev * decay + delta, 0, 1)
  self.heroIntensity[key] = cur
  perHero[h.playerId] = cur

  if (h.hearts or 0) <= 0 then zeroHeartCount = zeroHeartCount + 1 end
  if h.alive then
   livingCount = livingCount + 1
   livingSum = livingSum + cur
   if cur > livingMax then livingMax = cur end
   hpRatioSum = hpRatioSum + clamp((h.hpPct or 0) / 100, 0, 1)
   mpRatioSum = mpRatioSum + clamp((h.manaPct or 0) / 100, 0, 1)
   heartRatioSum = heartRatioSum + clamp((h.hearts or 0) / 3, 0, 1)
   local readyCnt, abCnt = 0, #(h.abilities or {})
   for _, ab in ipairs(h.abilities or {}) do
    if ab.ready then readyCnt = readyCnt + 1 end
   end
   readyRatioSum = readyRatioSum + (abCnt > 0 and (readyCnt / abCnt) or 0.5)

   local personalCrisis = 0
   if (h.hpPct or 100) <= 22 then personalCrisis = personalCrisis + 0.55 end
   if (h.hearts or 0) <= 0 then personalCrisis = personalCrisis + 0.45 end
   if personalCrisis > maxPersonalCrisis then
    maxPersonalCrisis = personalCrisis
    crisisHeroId = h.playerId
   end
  end
 end

 local livingMean = livingCount > 0 and (livingSum / livingCount) or 0
 local teamIntensity = clamp(0.65 * livingMax + 0.35 * livingMean, 0, 1)
 if maxPersonalCrisis >= 0.85 and teamIntensity < self.cfg.personalCrisisFloor then
  teamIntensity = self.cfg.personalCrisisFloor
 end

 -- 2. Upcoming Threat (enemies + hazards + pending + reserved)
 local enemyThreat = 0
 for _, e in ipairs(snap.enemies or {}) do
  local w = self.cfg.roleThreat[e.category] or self.cfg.roleThreat[e.role] or self.cfg.roleThreat.ordinary
  enemyThreat = enemyThreat + w
 end
 local hazardThreat = 0
 for _, hz in ipairs(snap.hazards or {}) do
  hazardThreat = hazardThreat + 0.06 * (hz.severity or 1) + (hz.telegraph and 0.05 or 0)
 end
 local pendingThreat = (snap.pendingCount or 0) * 0.055
 local upcomingThreat = clamp(enemyThreat + hazardThreat + pendingThreat + self.reservedThreat, 0, 2.0)

 -- 3. Team Reserve (hearts, HP/MP, cooldowns, alive fraction)
 local totalHeroes = math.max(1, snap.heroCount or 1)
 local aliveFrac = livingCount / totalHeroes
 local avgHp = livingCount > 0 and (hpRatioSum / livingCount) or 0
 local avgMp = livingCount > 0 and (mpRatioSum / livingCount) or 0
 local avgHearts = livingCount > 0 and (heartRatioSum / livingCount) or 0
 local avgReady = livingCount > 0 and (readyRatioSum / livingCount) or 0
 local teamReserve = clamp(
  0.30 * aliveFrac + 0.28 * avgHp + 0.22 * avgHearts + 0.12 * avgReady + 0.08 * avgMp,
  0, 1
 )

 -- 4. Rolling 30s door exposure for R6 §16.4 weighted-random safe-room selection
 local doorExposure = sampleDoors(self, now, snap.heroes, snap.environment and snap.environment.center)

 local summary = {
  intensity = teamIntensity,
  perHeroIntensity = perHero,
  upcomingThreat = upcomingThreat,
  teamReserve = teamReserve,
  zeroHeartCount = zeroHeartCount,
  crisisHeroId = maxPersonalCrisis >= 0.55 and crisisHeroId or nil,
  doorExposure = doorExposure,
  aliveFraction = aliveFrac,
  avgHpPct = avgHp * 100,
  avgMpPct = avgMp * 100,
  avgHearts = avgHearts * 3,
  counters = {
   heals = self.counters.heals,
   ccEvents = self.counters.ccEvents,
   targetSwitches = self.counters.targetSwitches,
  },
 }
 self.lastSummary = summary
 return summary
end

-- Strict information-isolation view for local combat units (Alien: Isolation rule).
-- Never exposes Director metrics, team reserve, economy/debt tags, or hidden safe-room choice.
function Observer.localPerception(world, unit, radius)
 local r = tonumber(radius) or Observer.DEFAULTS.localVisionRadius
 local pos = { x = 0, y = 0, z = 0 }
 if unit then
  if unit.GetAbsOrigin then
   local p = unit:GetAbsOrigin()
   pos = { x = p.x, y = p.y, z = p.z }
  elseif unit.pos then
   pos = unit.pos
  end
 end
 local visibleHeroes, nearbyAllies, nearbyHazards, nearbyObjects = {}, {}, {}, {}
 for _, h in ipairs((world and world.heroes) or {}) do
  if h.alive and dist2D(pos, h.pos) <= r then
   visibleHeroes[#visibleHeroes + 1] = {
    playerId = h.playerId,
    entity = h.entity,
    pos = h.pos,
    hpPct = h.hpPct,
    distance = dist2D(pos, h.pos),
    stunned = h.status and h.status.stunned or false,
    rooted = h.status and h.status.rooted or false,
   }
  end
 end
 for _, e in ipairs((world and world.enemies) or {}) do
  if e.alive and e.entity ~= unit and dist2D(pos, e.pos) <= r then
   nearbyAllies[#nearbyAllies + 1] = {
    entity = e.entity,
    kind = e.kind,
    role = e.role,
    pos = e.pos,
    hpPct = e.hpPct,
    distance = dist2D(pos, e.pos),
   }
  end
 end
 for _, hz in ipairs((world and world.hazards) or {}) do
  if hz.pos and dist2D(pos, hz.pos) <= r + (hz.radius or 0) then
   nearbyHazards[#nearbyHazards + 1] = {
    id = hz.id,
    kind = hz.kind,
    pos = hz.pos,
    radius = hz.radius or 0,
    telegraph = hz.telegraph == true,
   }
  end
 end
 for _, obj in ipairs((world and world.objects) or {}) do
  if obj.pos and dist2D(pos, obj.pos) <= r then
   nearbyObjects[#nearbyObjects + 1] = obj
  end
 end
 return {
  origin = pos,
  radius = r,
  visibleHeroes = visibleHeroes,
  nearbyAllies = nearbyAllies,
  nearbyHazards = nearbyHazards,
  nearbyObjects = nearbyObjects,
 }
end

return Observer
