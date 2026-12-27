-- Shared Observation & Telemetry Layer (WorldObserver).
-- Implements 01_DIRECTOR.md 3-metric separation (Intensity, UpcomingThreat, TeamReserve),
-- 30s door-proximity history for R6 §16.4 weighted safe-room selection, and strict
-- Alien: Isolation local perception filtering for combat units.
local ArenaCfg = require("winter.arena_cfg")
local Observer = {}
Observer.__index = Observer

local function isFiniteNum(v)
 return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function finiteOr(v, fallback)
 if isFiniteNum(v) then return v end
 return fallback
end

local function hasFinitePos(p)
 return p ~= nil and isFiniteNum(p.x) and isFiniteNum(p.y)
end

local function isValidEntity(ent)
 if ent == nil then return true end
 if (type(ent) == "userdata" or type(ent) == "table") and ent.IsNull then
  local ok, isNull = pcall(ent.IsNull, ent)
  return ok and not isNull
 end
 return true
end

local function clamp(v, lo, hi)
 if not isFiniteNum(v) then return lo end
 if v < lo then return lo end
 if v > hi then return hi end
 return v
end

local function dist2D(a, b)
 if not hasFinitePos(a) or not hasFinitePos(b) then return math.huge end
 local dx = a.x - b.x
 local dy = a.y - b.y
 local d = math.sqrt(dx * dx + dy * dy)
 return isFiniteNum(d) and d or math.huge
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
 if attacker and isValidEntity(attacker) then
  local atkKey = attacker.id
  if attacker.entindex then
   local ok, idx = pcall(attacker.entindex, attacker)
   if ok and idx ~= nil then atkKey = idx end
  end
  if atkKey ~= nil and atkKey == heroKey then return true end
  local name = attacker.unitName
  if attacker.GetUnitName then
   local ok, n = pcall(attacker.GetUnitName, attacker)
   if ok and type(n) == "string" then name = n end
  end
  if type(name) == "string" and string.find(name, "dummy", 1, true) then return true end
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
  totalHealAmount = 0,
  semanticProviders = {}, -- optional provider callbacks for voidDebt / highBounty / etc.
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
 self.totalHealAmount = 0
 self.lastSummary = nil
end

-- Register an optional semantic provider callback: fn(heroEntity, heroSnap, snap) -> value|nil.
-- Output is exposed only on Director telemetry (summary.heroSemantics), never in localPerception().
function Observer:registerSemanticProvider(name, fn)
 assert(type(name) == "string" and type(fn) == "function", "Observer:registerSemanticProvider(name, fn)")
 self.semanticProviders[name] = fn
end

function Observer:clearSemanticProvider(name)
 if name == nil then
  self.semanticProviders = {}
 else
  self.semanticProviders[name] = nil
 end
end

function Observer:setDoorPositions(doors)
 self.doorPositions = doors
end

function Observer:setReservedThreat(value)
 self.reservedThreat = math.max(0, finiteOr(tonumber(value), 0))
end

function Observer:onHeroDamage(heroKey, amount, attacker, abilityName, maxHp)
 local safeAmt = finiteOr(tonumber(amount), 0)
 if heroKey == nil or safeAmt <= 0 then return end
 if isDummyOrSelf(heroKey, attacker, abilityName) then return end
 local lastMax = finiteOr(self.heroLastMaxHp[heroKey], 1000)
 local denom = math.max(100, finiteOr(tonumber(maxHp), lastMax))
 local delta = (safeAmt / denom) * finiteOr(self.cfg.damageWeightMaxHp, 1.65)
 if not isFiniteNum(delta) or delta <= 0 then return end
 self.heroPendingDelta[heroKey] = finiteOr(self.heroPendingDelta[heroKey], 0) + math.min(0.65, delta)
end

function Observer:onHeroDown(heroKey)
 if heroKey == nil then return end
 self.heroPendingDelta[heroKey] = finiteOr(self.heroPendingDelta[heroKey], 0) + finiteOr(self.cfg.downDelta, 0.55)
end

function Observer:onHeroRevive(heroKey)
 if heroKey == nil then return end
 self.heroIntensity[heroKey] = math.min(finiteOr(self.heroIntensity[heroKey], 0), 0.45)
end

function Observer:onHeroHeal(heroKey, amount)
 self.counters.heals = self.counters.heals + 1
 local safeAmt = finiteOr(tonumber(amount), 0)
 if safeAmt > 0 then
  self.totalHealAmount = (self.totalHealAmount or 0) + safeAmt
 end
 if heroKey ~= nil and safeAmt > 0 then
  local denom = math.max(100, finiteOr(self.heroLastMaxHp[heroKey], 1000))
  local relief = math.min(0.12, (safeAmt / denom) * 0.25)
  self.heroIntensity[heroKey] = clamp(finiteOr(self.heroIntensity[heroKey], 0) - relief, 0, 1)
 end
end

function Observer:onHeroCC(heroKey, duration)
 self.counters.ccEvents = self.counters.ccEvents + 1
 if heroKey ~= nil then
  local scale = clamp(finiteOr(tonumber(duration), 1.0) / 1.5, 0.35, 1.5)
  self.heroPendingDelta[heroKey] = finiteOr(self.heroPendingDelta[heroKey], 0) + finiteOr(self.cfg.ccDelta, 0.16) * scale
 end
end

function Observer:onTargetSwitch()
 self.counters.targetSwitches = self.counters.targetSwitches + 1
end

local function resolveDoors(self, center)
 if self.doorPositions then return self.doorPositions end
 local cx, cy = finiteOr(center and center.x, 0), finiteOr(center and center.y, 0)
 local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local scale = finiteOr(prof and prof.scaleFactor, 1.0)
 local isInner = prof and (prof.id == "inner_3840" or prof.id == "inner_5280")
 local coliseumHalf = finiteOr(prof and prof.map and prof.map.coliseumHalf, 5000)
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
 now = finiteOr(now, 0)
 local doors = resolveDoors(self, center)
 local prof = ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local scale = finiteOr(prof and prof.scaleFactor, 1.0)
 local courtLim = (ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or math.huge
 local nearR = math.max(1, math.min(finiteOr(self.cfg.doorNearRadius, 2200) * scale, isFiniteNum(courtLim) and courtLim or math.huge))
 if #self.doorSamples > 0 and finiteOr(self.doorSamples[#self.doorSamples].t, -math.huge) > now then
  self.doorSamples = {}
 end
 local sample = { t = now, weights = {} }
 for doorId, dpos in pairs(doors) do
  local score = 0
  local aliveCnt = 0
  for _, h in ipairs(heroes or {}) do
   if type(h) == "table" and h.alive and isValidEntity(h.entity) then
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
 local cutoff = now - math.max(0, finiteOr(self.cfg.doorWindowSeconds, 30.0))
 while #self.doorSamples > 0 and (not isFiniteNum(self.doorSamples[1].t) or self.doorSamples[1].t < cutoff) do
  table.remove(self.doorSamples, 1)
 end
 local avg = {}
 for doorId in pairs(doors) do
  local sum = 0
  for i = 1, #self.doorSamples do
   sum = sum + finiteOr(self.doorSamples[i].weights[doorId], 0)
  end
  avg[doorId] = #self.doorSamples > 0 and (sum / #self.doorSamples) or 0
 end
 return avg
end

-- Update all 3 Director metrics + door exposure from a freshly built WorldState snapshot.
function Observer:update(snap)
 snap = snap or {}
 local now = finiteOr(snap.time, isFiniteNum(self.lastUpdateAt) and self.lastUpdateAt or 0)
 local dt = (self.lastUpdateAt and isFiniteNum(self.lastUpdateAt)) and math.max(0, math.min(2.0, now - self.lastUpdateAt)) or 0.2
 self.lastUpdateAt = now
 local decay = math.exp(-dt / math.max(0.5, finiteOr(self.cfg.intensityTau, 11.0)))

 -- 1. Per-hero & Team Intensity
 local perHero = {}
 local heroSemantics = {}
 local seenKeys = {}
 local livingMax, livingSum, livingCount = 0, 0, 0
 local zeroHeartCount = 0
 local crisisHeroId = nil
 local maxPersonalCrisis = 0
 local hpRatioSum, mpRatioSum, heartRatioSum, readyRatioSum = 0, 0, 0, 0

 local heroes = snap.heroes or {}
 for _, h in ipairs(heroes) do
  if type(h) == "table" then
   local key = h.entindex
   if key == nil then key = h.playerId end
   if key ~= nil and isValidEntity(h.entity) then
    seenKeys[key] = true
    self.heroLastMaxHp[key] = math.max(100, finiteOr(tonumber(h.maxHp), 1000))
    local prev = finiteOr(self.heroIntensity[key], 0)
    local delta = finiteOr(self.heroPendingDelta[key], 0)
    self.heroPendingDelta[key] = 0

    local hpPct = finiteOr(tonumber(h.hpPct), h.alive and 100 or 0)
    local manaPct = finiteOr(tonumber(h.manaPct), 0)
    local hearts = finiteOr(tonumber(h.hearts), 0)

    if h.alive then
     if hpPct < finiteOr(self.cfg.lowHpBoostThreshold, 35) then
      delta = delta + finiteOr(self.cfg.lowHpBoostPerSec, 0.045) * dt
     end
     if h.status and (h.status.stunned or h.status.rooted or h.status.silenced) then
      delta = delta + 0.08 * dt
     end
    end

    local cur = clamp(prev * decay + delta, 0, 1)
    self.heroIntensity[key] = cur
    if h.playerId ~= nil then
     perHero[h.playerId] = cur
     local semOut = nil
     if type(h.semantics) == "table" then
      for sName, sVal in pairs(h.semantics) do
       if sVal ~= nil then
        semOut = semOut or {}
        semOut[sName] = sVal
       end
      end
     end
     for pName, pFn in pairs(self.semanticProviders) do
      local okP, pVal = pcall(pFn, h.entity, h, snap)
      if okP and pVal ~= nil then
       semOut = semOut or {}
       semOut[pName] = pVal
      end
     end
     if semOut then heroSemantics[h.playerId] = semOut end
    end

    if hearts <= 0 then zeroHeartCount = zeroHeartCount + 1 end
    if h.alive then
     livingCount = livingCount + 1
     livingSum = livingSum + cur
     if cur > livingMax then livingMax = cur end
     hpRatioSum = hpRatioSum + clamp(hpPct / 100, 0, 1)
     mpRatioSum = mpRatioSum + clamp(manaPct / 100, 0, 1)
     heartRatioSum = heartRatioSum + clamp(hearts / 3, 0, 1)
     local abList = h.abilities or {}
     local readyCnt, abCnt = 0, #abList
     for _, ab in ipairs(abList) do
      if type(ab) == "table" and ab.ready then readyCnt = readyCnt + 1 end
     end
     readyRatioSum = readyRatioSum + (abCnt > 0 and (readyCnt / abCnt) or 0.5)

     local personalCrisis = 0
     if hpPct <= 22 then personalCrisis = personalCrisis + 0.55 end
     if hearts <= 0 then personalCrisis = personalCrisis + 0.45 end
     if personalCrisis > maxPersonalCrisis then
      maxPersonalCrisis = personalCrisis
      crisisHeroId = h.playerId
     end
    end
   end
  end
 end

 -- Prune stale hero state entries when a live hero list is present and no pending delta awaits consumption
 if next(seenKeys) ~= nil then
  for k in pairs(self.heroIntensity) do
   if not seenKeys[k] and finiteOr(self.heroPendingDelta[k], 0) == 0 then
    self.heroIntensity[k] = nil
    self.heroPendingDelta[k] = nil
    self.heroLastMaxHp[k] = nil
   end
  end
  for k in pairs(self.heroLastMaxHp) do
   if not seenKeys[k] and self.heroIntensity[k] == nil and finiteOr(self.heroPendingDelta[k], 0) == 0 then
    self.heroLastMaxHp[k] = nil
   end
  end
 end

 local livingMean = livingCount > 0 and (livingSum / livingCount) or 0
 local teamIntensity = clamp(0.65 * livingMax + 0.35 * livingMean, 0, 1)
 local crisisFloor = finiteOr(self.cfg.personalCrisisFloor, 0.72)
 if maxPersonalCrisis >= 0.85 and teamIntensity < crisisFloor then
  teamIntensity = crisisFloor
 end

 -- 2. Upcoming Threat (enemies + hazards + pending + reserved)
 local enemyThreat = 0
 local roleThreat = self.cfg.roleThreat or Observer.DEFAULTS.roleThreat
 for _, e in ipairs(snap.enemies or {}) do
  if type(e) == "table" then
   local w = finiteOr(roleThreat[e.category] or roleThreat[e.role] or roleThreat.ordinary, 0.035)
   enemyThreat = enemyThreat + w
  end
 end
 local hazardThreat = 0
 for _, hz in ipairs(snap.hazards or {}) do
  if type(hz) == "table" then
   hazardThreat = hazardThreat + 0.06 * finiteOr(tonumber(hz.severity), 1) + (hz.telegraph and 0.05 or 0)
  end
 end
 local pendingThreat = math.max(0, finiteOr(tonumber(snap.pendingCount), 0)) * 0.055
 local safeReserved = math.max(0, finiteOr(self.reservedThreat, 0))
 local upcomingThreat = clamp(enemyThreat + hazardThreat + pendingThreat + safeReserved, 0, 2.0)

 -- 3. Team Reserve (hearts, HP/MP, cooldowns, alive fraction)
 local totalHeroes = math.max(1, finiteOr(tonumber(snap.heroCount), 1))
 local aliveFrac = clamp(livingCount / totalHeroes, 0, 1)
 local avgHp = livingCount > 0 and (hpRatioSum / livingCount) or 0
 local avgMp = livingCount > 0 and (mpRatioSum / livingCount) or 0
 local avgHearts = livingCount > 0 and (heartRatioSum / livingCount) or 0
 local avgReady = livingCount > 0 and (readyRatioSum / livingCount) or 0
 local teamReserve = clamp(
  0.30 * aliveFrac + 0.28 * avgHp + 0.22 * avgHearts + 0.12 * avgReady + 0.08 * avgMp,
  0, 1
 )

 -- 4. Rolling 30s door exposure for R6 §16.4 weighted-random safe-room selection
 local doorExposure = sampleDoors(self, now, heroes, snap.environment and snap.environment.center)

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
  totalHealAmount = self.totalHealAmount or 0,
  heroSemantics = heroSemantics,
 }
 self.lastSummary = summary
 return summary
end

-- Strict information-isolation view for local combat units (Alien: Isolation rule).
-- Never exposes Director metrics, team reserve, economy/debt tags, or hidden safe-room choice.
function Observer.localPerception(world, unit, radius)
 local r = math.max(0, finiteOr(tonumber(radius), Observer.DEFAULTS.localVisionRadius))
 local pos = { x = 0, y = 0, z = 0 }
 if unit and isValidEntity(unit) then
  if unit.GetAbsOrigin then
   local ok, p = pcall(unit.GetAbsOrigin, unit)
   if ok and hasFinitePos(p) then
    pos = { x = p.x, y = p.y, z = finiteOr(p.z, 0) }
   end
  elseif hasFinitePos(unit.pos) then
   pos = { x = unit.pos.x, y = unit.pos.y, z = finiteOr(unit.pos.z, 0) }
  end
 end
 local visibleHeroes, nearbyAllies, nearbyHazards, nearbyObjects = {}, {}, {}, {}
 for _, h in ipairs((world and world.heroes) or {}) do
  if type(h) == "table" and h.alive and isValidEntity(h.entity) and dist2D(pos, h.pos) <= r then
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
  if type(e) == "table" and e.alive and isValidEntity(e.entity) and e.entity ~= unit and dist2D(pos, e.pos) <= r then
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
  if type(hz) == "table" and hasFinitePos(hz.pos) and dist2D(pos, hz.pos) <= r + math.max(0, finiteOr(hz.radius, 0)) then
   nearbyHazards[#nearbyHazards + 1] = {
    id = hz.id,
    kind = hz.kind,
    pos = hz.pos,
    radius = math.max(0, finiteOr(hz.radius, 0)),
    telegraph = hz.telegraph == true,
   }
  end
 end
 for _, obj in ipairs((world and world.objects) or {}) do
  if type(obj) == "table" and hasFinitePos(obj.pos) and dist2D(pos, obj.pos) <= r then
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
