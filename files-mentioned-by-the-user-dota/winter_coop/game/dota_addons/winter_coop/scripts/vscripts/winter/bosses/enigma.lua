local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.6 / Package 5 §10.1–10.5 / Package 6 §4 Boss: Enigma
-- Dodgeable linear Malefice (2 procs, 300u knockback from live Enigma pos),
-- overlapping Midnight Pulse (6s CD / 9s dur), smooth moving Black Hole dummy
-- (single PATTACH_ABSORIGIN_FOLLOW vortex, dissolves at ArenaCfg.courtLimit()),
-- sequential pairwise Eidolon merges (>=5 pairs / 10 live eidolons, 1.4s cadence, ~7.0s+ continuous outward push, max 14 live),
-- and wide 2500u resistible outward push field during merge (0 dmg, 0 stun/root, Dec 28 Delta §3.6).
local ArenaCfg = require("winter.arena_cfg")
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")
local BossImmunity = require("winter.boss_immunity")

if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_enigma_malefice_debuff", "winter/bosses/modifier_wc_enigma_motion", LUA_MODIFIER_MOTION_NONE or 0)
 LinkLuaModifier("modifier_wc_enigma_malefice_push", "winter/bosses/modifier_wc_enigma_motion", LUA_MODIFIER_MOTION_HORIZONTAL or 1)
 LinkLuaModifier("modifier_wc_enigma_bh_mover", "winter/bosses/modifier_wc_enigma_motion", LUA_MODIFIER_MOTION_HORIZONTAL or 1)
 LinkLuaModifier("modifier_wc_enigma_bh_victim", "winter/bosses/modifier_wc_enigma_motion", LUA_MODIFIER_MOTION_HORIZONTAL or 1)
 LinkLuaModifier("modifier_wc_enigma_scepter_pull", "winter/bosses/modifier_wc_enigma_motion", LUA_MODIFIER_MOTION_NONE or 0)
 LinkLuaModifier("modifier_wc_enigma_eidolon_split", "winter/bosses/modifier_wc_enigma_motion", LUA_MODIFIER_MOTION_NONE or 0)
end

local Enigma = {}

Enigma.CFG = {
 unitName = "npc_winter_enigma_boss",
 eidolonUnitName = "npc_winter_enigma_eidolon",
 greaterEidolonUnitName = "npc_winter_enigma_greater_eidolon",
 duration = 300,
 maleficeTravelTime = 2.80, -- [TRIAL_PARAM] 450 * 2.80 = 1260u total dodgeable travel
 maleficeSpeed = 450, -- [TRIAL_PARAM] slow dodgeable speed matching Frostmage ice projectile (420-480)
 maleficeHitRadius = 85,
 maleficeDamage = 115,
 maleficeStun = 0.75,
 maleficeTickRate = 1.20, -- [У] Dec 28 Delta §3.6 tick interval 1.20s (was 1.8s)
 maleficeTicks = 2, -- strictly 2 triggers (immediate + 2nd tick)
 maleficePushDistance = 300, -- 300u knockback from Enigma's CURRENT pos per trigger
 maleficePushDuration = 0.25,
 maleficeDuration = 2.05, -- covers 1.20s interval + 0.75s 2nd stun + 0.1s margin
 pulseRadius = 560, -- [П]
 pulseCooldown = 6.0, -- §10.2 6s interval
 pulseDuration = 9.0, -- §10.2 9s duration (allows overlapping zones)
 pulseTick = 1.2, -- spawns 1 Eidolon per tick per hero standing inside
 pulseMaxEidolons = 14, -- hard cap of 14 live Eidolons total so >=5 pairs (10+) reliably accumulate
 eidolonSplitAttacks = 6, -- [TRIAL_PARAM] normal tier-0 Eidolons split into 2 after 6 attacks landed (Dec 28 Delta §3.6)
 mergeThreshold = 2, -- pairwise merges (2 same-tier -> 1 next-tier)
 minMergePairs = 5, -- owner-approved: only trigger merge/gravity push with >=5 mergeable pairs (>=10 live eidolons)
 mergeCadence = 1.4, -- owner-approved: sequential 1.4s cadence (5 merges = ~7.0s continuous outward push)
 maxMergeTier = 2, -- cap re-merge tier to prevent unbounded stat overflow [П]
 scepterPullRadius = 2500, -- [У] Dec 28 Delta §3.6 outward push radius 2500 (clamped to active ArenaCfg.courtLimit())
 scepterPullSpeed = 150, -- [TRIAL_PARAM] gentle resistible outward push speed (u/s)
 blackHoleWindup = 1.35,
 blackHoleDuration = 22.0, -- long enough to reach ArenaCfg.courtLimit() from center
 blackHoleCooldown = 20.0,
 blackHoleRadius = 420,
 blackHoleMoveSpeed = 145, -- Moving Black Hole!
 blackHolePullSpeed = 240,
 blackHoleDps = 175,
}

Enigma.ASSETS = {
 ambientEyesFx = "particles/units/heroes/hero_enigma/enigma_ambient_eyes.vpcf",
 ambientBodyFx = "particles/units/heroes/hero_enigma/enigma_ambient_body.vpcf",
 pulseFx = "particles/units/heroes/hero_enigma/enigma_midnight_pulse.vpcf",
 holeFx = "particles/units/heroes/hero_enigma/enigma_blackhole.vpcf",
 maleficeProjFx = "particles/units/heroes/hero_enigma/enigma_base_attack.vpcf",
 maleficeFx = "particles/units/heroes/hero_enigma/enigma_malefice.vpcf",
 mergeFx = "particles/units/heroes/hero_enigma/enigma_demonic_conversion.vpcf",
 scepterRingsFx = "particles/units/heroes/hero_enigma/enigma_gravity_effect_rings.vpcf",
 scepterFieldFx = "particles/units/heroes/hero_enigma/enigma_gravity_effect.vpcf",
 scepterConnectorFx = "particles/units/heroes/hero_enigma/enigma_black_hole_scepter_pull_debuff_connector.vpcf",
 telegraphFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundMalefice = "Hero_Enigma.Malefice",
 soundPulse = "Hero_Enigma.Midnight_Pulse",
 soundMerge = "Hero_Enigma.Demonic_Conversion",
 soundHole = "Hero_Enigma.Black_Hole",
}

local uidFallbackSeq = 0
local function uniqueId(prefix)
 if DoUniqueString then return DoUniqueString(prefix) end
 uidFallbackSeq = uidFallbackSeq + 1
 return tostring(prefix or "enigma_") .. uidFallbackSeq
end

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function arenaCenter(mgr)
 return (mgr and mgr.arena and mgr.arena.center) or Vector(0, 0, 0)
end

local function arenaLimit(mgr)
 local explicit = mgr and mgr.arena and (mgr.arena.safeRadius or mgr.arena.radius)
 if explicit and explicit > 0 then return explicit end
 return ArenaCfg.courtLimit()
end

local function effectivePullRadius(mgr)
 return math.min(Enigma.CFG.scepterPullRadius, arenaLimit(mgr))
end

local function stopHoleSound(boss)
 if not boss or boss:IsNull() then return end
 if boss.StopSound then pcall(function() boss:StopSound(Enigma.ASSETS.soundHole) end) end
 if StopSoundOn then pcall(StopSoundOn, Enigma.ASSETS.soundHole, boss) end
end

local function stopEnigmaSounds(boss)
 if not boss or boss:IsNull() then return end
 for _, snd in ipairs({ Enigma.ASSETS.soundHole, Enigma.ASSETS.soundMalefice, Enigma.ASSETS.soundPulse, Enigma.ASSETS.soundMerge }) do
  if boss.StopSound then pcall(function() boss:StopSound(snd) end) end
  if StopSoundOn then pcall(StopSoundOn, snd, boss) end
 end
end

local function eidolonTier(e)
 if not e then return 0 end
 if e.wcMergeTier ~= nil then return e.wcMergeTier end
 return e.wcGreater and 1 or 0
end

local function clampToArena(mgr, pos, fallbackPos)
 local c = arenaCenter(mgr)
 local maxR = arenaLimit(mgr)
 local explicit = mgr and mgr.arena and (mgr.arena.safeRadius or mgr.arena.radius)
 local candidate
 if explicit and explicit > 0 then
  local dx = pos.x - c.x
  local dy = pos.y - c.y
  local dist = math.sqrt(dx * dx + dy * dy)
  candidate = pos
  if dist > maxR and dist > 0 then
   local scale = maxR / dist
   candidate = Vector(c.x + dx * scale, c.y + dy * scale, pos.z or c.z or 0)
  end
 else
  candidate = ArenaCfg.clampPointToCourt(c, pos)
 end
 if GridNav and GridNav.IsTraversable then
  if not GridNav:IsTraversable(candidate) or (GridNav.IsBlocked and GridNav:IsBlocked(candidate)) then
   if fallbackPos then return fallbackPos end
   return Vector(c.x, c.y, pos.z or c.z or 0)
  end
 end
 return candidate
end

local function isAtBoundary(mgr, pos)
 local c = arenaCenter(mgr)
 local lim = arenaLimit(mgr)
 local explicit = mgr and mgr.arena and (mgr.arena.safeRadius or mgr.arena.radius)
 local dx = pos.x - c.x
 local dy = pos.y - c.y
 if explicit and explicit > 0 then
  return math.sqrt(dx * dx + dy * dy) >= lim - 1
 end
 return math.abs(dx) >= lim - 1 or math.abs(dy) >= lim - 1
end

local function pruneEidolons(st)
 local alive = {}
 for _, e in ipairs(st.eidolons or {}) do
  if isAlive(e) then alive[#alive + 1] = e end
 end
 st.eidolons = alive
 return alive
end

-- Finds the closest pair of live same-tier eidolons below maxMergeTier (lowest tier first).
local function findMergePair(st)
 local alive = pruneEidolons(st)
 local byTier = {}
 for _, e in ipairs(alive) do
  local t = eidolonTier(e)
  if t < Enigma.CFG.maxMergeTier then
   byTier[t] = byTier[t] or {}
   byTier[t][#byTier[t] + 1] = e
  end
 end
 for t = 0, Enigma.CFG.maxMergeTier - 1 do
  local list = byTier[t]
  if list and #list >= 2 then
   local bestA, bestB, bestD = nil, nil, math.huge
   for i = 1, #list - 1 do
    local p1 = list[i]:GetAbsOrigin()
    for j = i + 1, #list do
     local d = (list[j]:GetAbsOrigin() - p1):Length2D()
     if d < bestD then
      bestD = d
      bestA = list[i]
      bestB = list[j]
     end
    end
   end
   if bestA and bestB then return bestA, bestB, t end
  end
 end
 return nil, nil, nil
end

local function countMergeablePairs(st)
 local alive = pruneEidolons(st)
 local counts = {}
 for _, e in ipairs(alive) do
  local t = eidolonTier(e)
  if t < Enigma.CFG.maxMergeTier then
   counts[t] = (counts[t] or 0) + 1
  end
 end
 local pairsTotal = 0
 for t = 0, Enigma.CFG.maxMergeTier - 1 do
  local n = counts[t] or 0
  pairsTotal = pairsTotal + math.floor(n / 2)
 end
 return pairsTotal
end

local function removeFromFoes(mgr, removedMap)
 if not mgr or not mgr.arena or not mgr.arena.foes then return end
 local foes = mgr.arena.foes
 for i = #foes, 1, -1 do
  local f = foes[i]
  if removedMap[f] or not f or (f.IsNull and f:IsNull()) then
   table.remove(foes, i)
  end
 end
end

function Enigma.spawnEidolon(mgr, st, pos, greater, tier)
 if not st or not isAlive(st.boss) then return nil end
 local alive = pruneEidolons(st)
 -- hard cap of 14 live Eidolons total (normal + greater).
 -- Anti-stall guard: if the cap is full with mixed tiers yielding < minMergePairs
 -- (e.g., 6 tier-2 + 4 tier-1 + 4 tier-0 = 14 eidolons, 4 pairs), let non-greater
 -- Midnight Pulse spawns replace the oldest max-tier eidolon so merge phase never stalls.
 if #alive >= Enigma.CFG.pulseMaxEidolons then
  if not greater and not st.merging and countMergeablePairs(st) < Enigma.CFG.minMergePairs then
   local oldestIdx, oldestEnt = nil, nil
   for i, oldE in ipairs(alive) do
    if eidolonTier(oldE) >= Enigma.CFG.maxMergeTier then
     oldestIdx = i
     oldestEnt = oldE
     break
    end
   end
   if oldestEnt then
    table.remove(st.eidolons, oldestIdx)
    removeFromFoes(mgr, { [oldestEnt] = true })
    if oldestEnt and not oldestEnt:IsNull() and UTIL_Remove then
     pcall(UTIL_Remove, oldestEnt)
    end
    alive = pruneEidolons(st)
    Trace.log("boss", 2, "ENIGMA_EIDOLON_CAP_RECYCLE", "tier=" .. tostring(Enigma.CFG.maxMergeTier))
   else
    return nil
   end
  else
   return nil
  end
 end
 local uname = greater and Enigma.CFG.greaterEidolonUnitName or Enigma.CFG.eidolonUnitName
 local e = CreateUnitByName(uname, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
 if not e or e:IsNull() then return nil end
 local resolvedTier = greater and math.min(Enigma.CFG.maxMergeTier, math.max(1, tonumber(tier) or 1)) or 0
 e.winterFoe = true
 e.wcUntameable = true
 e.wc = greater and "greater_eidolon" or "eidolon"
 e.wcGreater = greater == true
 e.wcMergeTier = resolvedTier
 if resolvedTier > 1 then
  local mult = 1 + 0.5 * (resolvedTier - 1)
  local maxHp = (e.GetMaxHealth and e:GetMaxHealth()) or 1450
  local scaledHp = math.floor(maxHp * mult)
  if e.SetBaseMaxHealth then e:SetBaseMaxHealth(scaledHp) end
  if e.SetMaxHealth then e:SetMaxHealth(scaledHp) end
  if e.SetHealth then e:SetHealth(scaledHp) end
  if e.SetBaseDamageMin and e.GetBaseDamageMin then
   e:SetBaseDamageMin(math.floor((e:GetBaseDamageMin() or 82) * mult))
  end
  if e.SetBaseDamageMax and e.GetBaseDamageMax then
   e:SetBaseDamageMax(math.floor((e:GetBaseDamageMax() or 96) * mult))
  end
  if e.SetModelScale then e:SetModelScale(1.55 + 0.25 * (resolvedTier - 1)) end
 end
 mgr:trackEntity(e, e.wc)
 if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = e end
 st.eidolons[#st.eidolons + 1] = e
 -- Dec 28 Delta §3.6 [У]: normal tier-0 Eidolons split into 2 after N attacks landed (capped);
 -- merged / greater Eidolons NEVER split.
 if not greater then
  e.wcOnEidolonSplit = function(unit)
   if not st or not isAlive(st.boss) or not isAlive(unit) then return nil end
   if unit.wcGreater or (unit.wcMergeTier or 0) > 0 then return nil end
   local aliveNow = pruneEidolons(st)
   if #aliveNow >= Enigma.CFG.pulseMaxEidolons then return nil end
   local offset = RandomVector and RandomVector(90) or Vector(90, 0, 0)
   local childPos = clampToArena(mgr, unit:GetAbsOrigin() + offset, unit:GetAbsOrigin())
   if unit.SetHealth and unit.GetMaxHealth then
    unit:SetHealth(unit:GetMaxHealth())
   end
   return Enigma.spawnEidolon(mgr, st, childPos, false, 0)
  end
  if e.AddNewModifier then
   e:AddNewModifier(st.boss, nil, "modifier_wc_enigma_eidolon_split", {
    split_attacks = Enigma.CFG.eidolonSplitAttacks or 6,
   })
  end
 else
  e.wcOnEidolonSplit = nil
 end
 return e
end

-- §10.1: Dodgeable linear dark-energy projectile (~1.20s flight, locked direction at cast).
-- Applies modifier_wc_enigma_malefice_debuff (strictly 2 procs, 300u knockback from live Enigma pos).
function Enigma.castMaleficeProjectile(mgr, st, target)
 if not st or not isAlive(st.boss) or not isAlive(target) then return false end
 local bossOrigin = st.boss:GetAbsOrigin()
 local aimPos = target:GetAbsOrigin()
 local d0 = Vector(aimPos.x - bossOrigin.x, aimPos.y - bossOrigin.y, 0)
 local dir = d0:Length2D() > 1 and d0:Normalized() or (st.boss.GetForwardVector and st.boss:GetForwardVector() or Vector(1, 0, 0))
 dir = Vector(dir.x, dir.y, 0)
 if dir:Length2D() < 0.001 then dir = Vector(1, 0, 0) else dir = dir:Normalized() end
 if st.boss.FaceTowards then st.boss:FaceTowards(bossOrigin + dir * 300) end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
 if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundMalefice) end
 local startPos = bossOrigin + Vector(0, 0, 96)
 local cur = startPos
 local travelTime = Enigma.CFG.maleficeTravelTime
 local maxDist = Enigma.CFG.maleficeSpeed * travelTime
 local endPt = startPos + dir * maxDist
 local fx = nil
 if ParticleManager then
  fx = ParticleManager:CreateParticle(Enigma.ASSETS.maleficeProjFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, startPos)
  ParticleManager:SetParticleControl(fx, 1, endPt)
  ParticleManager:SetParticleControl(fx, 2, Vector(Enigma.CFG.maleficeSpeed, 0, 0))
  ParticleManager:SetParticleControl(fx, 3, startPos)
  mgr:trackParticle(fx)
 end
 local function releaseProj()
  if fx then
   mgr:releaseParticle(fx)
   fx = nil
  end
 end
 local active = true
 local startedAt = GameRules:GetGameTime()
 local c = arenaCenter(mgr)
 local lim = arenaLimit(mgr)
 local dt = 0.03
 mgr:trackTimer(function()
  active = false
  releaseProj()
 end)
 Driver.think(mgr, st, uniqueId("enigma_malefice"), function()
  if not active or not isAlive(st.boss) then
   releaseProj()
   return nil
  end
  local rawElapsed = GameRules:GetGameTime() - startedAt
  if rawElapsed >= travelTime then
   releaseProj()
   return nil
  end
  local elapsed = math.max(0, math.min(travelTime, rawElapsed))
  cur = startPos + dir * (Enigma.CFG.maleficeSpeed * elapsed)
  -- Check collision against ANY alive hero along the linear path (dodgeable by sidestepping).
  local hitHero = nil
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) then
    local hp = h:GetAbsOrigin()
    local dx = hp.x - cur.x
    local dy = hp.y - cur.y
    if math.sqrt(dx * dx + dy * dy) <= Enigma.CFG.maleficeHitRadius then
     hitHero = h
     break
    end
   end
  end
  if hitHero then
   releaseProj()
   if hitHero.AddNewModifier then
    hitHero:AddNewModifier(st.boss, nil, "modifier_wc_enigma_malefice_debuff", {
     duration = Enigma.CFG.maleficeDuration,
     damage = Enigma.CFG.maleficeDamage,
     stun = Enigma.CFG.maleficeStun,
     tick_rate = Enigma.CFG.maleficeTickRate,
     ticks = Enigma.CFG.maleficeTicks,
     push_dist = Enigma.CFG.maleficePushDistance,
     push_dur = Enigma.CFG.maleficePushDuration,
     center_x = c.x,
     center_y = c.y,
     court_limit = lim,
    })
   end
   -- Track one overhead/body Malefice VFX cleanly; released on expiry, dispel, death, or abort.
   if ParticleManager then
    local mfx = ParticleManager:CreateParticle(Enigma.ASSETS.maleficeFx, PATTACH_ABSORIGIN_FOLLOW, hitHero)
    mgr:trackParticle(mfx)
    local fxEnd = GameRules:GetGameTime() + Enigma.CFG.maleficeDuration
    local mActive = true
    local function releaseMaleficeFx()
     if mfx then
      mgr:releaseParticle(mfx)
      mfx = nil
     end
    end
    mgr:trackTimer(function()
     mActive = false
     releaseMaleficeFx()
    end)
    Driver.think(mgr, st, uniqueId("enigma_malefice_fx"), function()
     if not mActive or not isAlive(st.boss) or not isAlive(hitHero)
      or GameRules:GetGameTime() >= fxEnd
      or (hitHero.HasModifier and not hitHero:HasModifier("modifier_wc_enigma_malefice_debuff")) then
      releaseMaleficeFx()
      return nil
     end
     return 0.1
    end, 0.1)
   end
   return nil
  end
  if fx and ParticleManager then
   ParticleManager:SetParticleControl(fx, 0, cur)
   ParticleManager:SetParticleControl(fx, 1, endPt)
   ParticleManager:SetParticleControl(fx, 3, cur)
  end
  return dt
 end, 0.05)
 Trace.log("boss", 2, "ENIGMA_MALEFICE", "target=" .. tostring(target:GetUnitName()), "linear=true")
 return true
end

-- §10.2: Midnight Pulse (6s cooldown/interval, 9s duration, overlapping simultaneous zones).
function Enigma.castMidnightPulse(mgr, st, pos)
 if not st or not isAlive(st.boss) then return false end
 pos = clampToArena(mgr, pos or st.boss:GetAbsOrigin(), st.boss:GetAbsOrigin())
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_3) end
 if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundPulse) end
 local now = GameRules:GetGameTime()
 local endsAt = now + Enigma.CFG.pulseDuration
 local hid = uniqueId("enigma_pulse_")
 mgr.objects:registerHazard({
  id = hid,
  kind = "enigma_midnight_pulse",
  shape = "circle",
  pos = { x = pos.x, y = pos.y, z = pos.z },
  radius = Enigma.CFG.pulseRadius,
  severity = 2,
  expiresAt = endsAt,
 })
 local fx = nil
 if ParticleManager then
  fx = ParticleManager:CreateParticle(Enigma.ASSETS.pulseFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, pos)
  -- CP1.x matches actual gameplay damage radius exactly.
  ParticleManager:SetParticleControl(fx, 1, Vector(Enigma.CFG.pulseRadius, 0, 0))
  mgr:trackParticle(fx)
 end
 local closed = false
 local function endPulse(reason)
  if closed then return end
  closed = true
  if fx then
   mgr:releaseParticle(fx)
   fx = nil
  end
  if st.pulses then st.pulses[hid] = nil end
  if mgr and mgr.objects then
   mgr.objects:removeHazard(hid, reason or "pulse_ended")
  end
 end
 st.pulses = st.pulses or {}
 st.pulses[hid] = endPulse
 local active = true
 mgr:trackTimer(function()
  active = false
  endPulse("pulse_aborted")
 end)
 Driver.think(mgr, st, uniqueId("enigma_pulse"), function()
  if closed or not active or not isAlive(st.boss) or GameRules:GetGameTime() >= endsAt then
   endPulse(not isAlive(st.boss) and "boss_died" or "pulse_expired")
   return nil
  end
  -- Spawns 1 Eidolon per tick per hero standing inside Midnight Pulse (capped at 14 total).
  for _, h in pairs(mgr.team or {}) do
   if not isAlive(st.boss) then
    endPulse("boss_died")
    return nil
   end
   if isAlive(h) and (h:GetAbsOrigin() - pos):Length2D() <= Enigma.CFG.pulseRadius then
    Driver.damage({ victim = h, attacker = st.boss, damage = h:GetMaxHealth() * 0.04, damage_type = DAMAGE_TYPE_PURE })
    if isAlive(st.boss) then
     Enigma.spawnEidolon(mgr, st, h:GetAbsOrigin() + RandomVector(120), false)
    end
   end
  end
  local remaining = endsAt - GameRules:GetGameTime()
  if remaining <= 0 then
   endPulse("pulse_expired")
   return nil
  end
  return math.min(Enigma.CFG.pulseTick, math.max(0.05, remaining))
 end, 0.2)
 Trace.log("boss", 2, "ENIGMA_MIDNIGHT_PULSE", hid)
 return true
end

-- §10.4 + §10.5 / Dec 28 Delta §3.6 [У]: Sequential pairwise Eidolon merge (>=5 pairs, 1.4s cadence, max 14 live)
-- paired with wide 2500u resistible OUTWARD push field away from Enigma (clamped to active ArenaCfg.courtLimit(), 0 dmg, 0 stun/root, NO Black Hole).
function Enigma.tryEidolonMerge(mgr, st)
 if not st or not isAlive(st.boss) or st.merging then return false, 0 end
 local planned = countMergeablePairs(st)
 if planned < Enigma.CFG.minMergePairs then return false, 0 end
 local firstA, firstB = findMergePair(st)
 if not firstA or not firstB then return false, 0 end
 st.merging = true
 st.mergePairsDone = 0
 local c = arenaCenter(mgr)
 local lim = arenaLimit(mgr)
 local bossPos0 = st.boss:GetAbsOrigin()
 local pullR = effectivePullRadius(mgr)
 local ringsFx, fieldFx, perimeterFx = nil, nil, nil
 local connectors = {}

 if ParticleManager then
  ringsFx = ParticleManager:CreateParticle(Enigma.ASSETS.scepterRingsFx, PATTACH_ABSORIGIN_FOLLOW, st.boss)
  ParticleManager:SetParticleControl(ringsFx, 0, bossPos0)
  -- Patch-7052 enigma_gravity_effect_rings.vpcf uses CPs [0,7] (no CP1); CP7 binds C_INIT_InitFloat (scalar meaning pending L3 Particle Editor verify).
  mgr:trackParticle(ringsFx)
  fieldFx = ParticleManager:CreateParticle(Enigma.ASSETS.scepterFieldFx, PATTACH_ABSORIGIN_FOLLOW, st.boss)
  ParticleManager:SetParticleControl(fieldFx, 0, bossPos0)
  -- Patch-7052 enigma_gravity_effect.vpcf uses CPs [0,7] (no CP1); confirm CP7 scale semantics in L3 Particle Editor.
  mgr:trackParticle(fieldFx)
  -- Readable ground perimeter ring matching the exact effective pull radius clamped to ArenaCfg.courtLimit().
  -- NOTE (L3/L4 unverified): darkmoon_generic_aoe.vpcf CP1 radius vector layout pending L3/L4 check.
  perimeterFx = ParticleManager:CreateParticle(Enigma.ASSETS.telegraphFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(perimeterFx, 0, bossPos0)
  ParticleManager:SetParticleControl(perimeterFx, 1, Vector(pullR, pullR, pullR))
  mgr:trackParticle(perimeterFx)
 end

 local function clearConnector(h)
  local cfx = connectors[h]
  if cfx then
   connectors[h] = nil
   mgr:releaseParticle(cfx)
  end
 end

 local function syncScepterPull()
  if not isAlive(st.boss) then return end
  local bossPos = st.boss:GetAbsOrigin()
  if perimeterFx and ParticleManager then
   ParticleManager:SetParticleControl(perimeterFx, 0, bossPos)
  end
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) then
    local dist = (h:GetAbsOrigin() - bossPos):Length2D()
    if dist <= pullR then
     if h.AddNewModifier then
      h:AddNewModifier(st.boss, nil, "modifier_wc_enigma_scepter_pull", {
       duration = 0.25,
       pull_speed = Enigma.CFG.scepterPullSpeed,
       radius = pullR,
       outward = 1,
       center_x = c.x,
       center_y = c.y,
       court_limit = lim,
      })
     end
     if not connectors[h] and ParticleManager then
      local cfx = ParticleManager:CreateParticle(Enigma.ASSETS.scepterConnectorFx, PATTACH_POINT_FOLLOW, h)
      if ParticleManager.SetParticleControlEnt then
       ParticleManager:SetParticleControlEnt(cfx, 0, h, PATTACH_POINT_FOLLOW, "attach_hitloc", h:GetAbsOrigin(), true)
       ParticleManager:SetParticleControlEnt(cfx, 1, st.boss, PATTACH_POINT_FOLLOW, "attach_hitloc", bossPos, true)
      else
       ParticleManager:SetParticleControl(cfx, 0, h:GetAbsOrigin())
       ParticleManager:SetParticleControl(cfx, 1, bossPos)
      end
      mgr:trackParticle(cfx)
      connectors[h] = cfx
     end
    else
     if h.RemoveModifierByName then h:RemoveModifierByName("modifier_wc_enigma_scepter_pull") end
     clearConnector(h)
    end
   else
    if h and not h:IsNull() and h.RemoveModifierByName then
     h:RemoveModifierByName("modifier_wc_enigma_scepter_pull")
    end
    clearConnector(h)
   end
  end
 end

 local ended = false
 local function endMerge()
  if ended then return end
  ended = true
  st.merging = false
  st.endMerge = nil
  if ringsFx then mgr:releaseParticle(ringsFx); ringsFx = nil end
  if fieldFx then mgr:releaseParticle(fieldFx); fieldFx = nil end
  if perimeterFx then mgr:releaseParticle(perimeterFx); perimeterFx = nil end
  local toClear = {}
  for h in pairs(connectors) do toClear[#toClear + 1] = h end
  for i = 1, #toClear do clearConnector(toClear[i]) end
  for _, h in pairs(mgr.team or {}) do
   if h and not h:IsNull() and h.RemoveModifierByName then
    h:RemoveModifierByName("modifier_wc_enigma_scepter_pull")
   end
  end
 end
 st.endMerge = endMerge

 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_2) end
 syncScepterPull()

 local active = true
 mgr:trackTimer(function()
  active = false
  endMerge()
 end)

 -- Pull refresh loop (0.1s) keeps connectors & resistible pull synced cleanly.
 Driver.think(mgr, st, uniqueId("enigma_scepter_pull"), function()
  if ended or not active or not isAlive(st.boss) then
   endMerge()
   return nil
  end
  syncScepterPull()
  return 0.1
 end, 0.1)

 -- Sequential pairwise merge cadence (1.4s): re-reads live same-tier eidolons below maxMergeTier every step.
 Driver.think(mgr, st, uniqueId("enigma_merge_seq"), function()
  if ended or not active or not isAlive(st.boss) then
   endMerge()
   return nil
  end
  local a, b, tier = findMergePair(st)
  if not a or not b or tier == nil or tier >= Enigma.CFG.maxMergeTier then
   endMerge()
   return nil
  end
  local pA = a:GetAbsOrigin()
  local pB = b:GetAbsOrigin()
  local mid = Vector((pA.x + pB.x) * 0.5, (pA.y + pB.y) * 0.5, (pA.z + pB.z) * 0.5)
  local nextTier = math.min(Enigma.CFG.maxMergeTier, tier + 1)
  local removed = { [a] = true, [b] = true }
  if a and not a:IsNull() and UTIL_Remove then pcall(UTIL_Remove, a) end
  if b and not b:IsNull() and UTIL_Remove then pcall(UTIL_Remove, b) end
  local kept = {}
  for _, e in ipairs(st.eidolons or {}) do
   if not removed[e] and isAlive(e) then kept[#kept + 1] = e end
  end
  st.eidolons = kept
  removeFromFoes(mgr, removed)

  if ParticleManager then
   local mfx = ParticleManager:CreateParticle(Enigma.ASSETS.mergeFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(mfx, 0, mid)
   -- Patch-7052 enigma_demonic_conversion.vpcf binds CP1 to C_OP_ConstrainDistanceToPath.m_nStartControlPointNumber.
   ParticleManager:SetParticleControl(mfx, 1, mid)
   mgr:trackParticle(mfx)
   local fxActive = true
   local function releaseMfx()
    if mfx then mgr:releaseParticle(mfx); mfx = nil end
   end
   mgr:trackTimer(function() fxActive = false; releaseMfx() end)
   Driver.think(mgr, st, uniqueId("enigma_merge_fx"), function()
    if fxActive then releaseMfx() end
    return nil
   end, 1.0)
  end
  if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundMerge) end
  Enigma.spawnEidolon(mgr, st, mid, true, nextTier)
  st.mergePairsDone = (st.mergePairsDone or 0) + 1
  Trace.log("boss", 2, "ENIGMA_EIDOLON_PAIR_MERGE", "step=" .. st.mergePairsDone, "tier=" .. nextTier)

  local nextA, nextB = findMergePair(st)
  if not nextA or not nextB then
   endMerge()
   return nil
  end
  return Enigma.CFG.mergeCadence
 end, Enigma.CFG.mergeCadence)

 Trace.log("boss", 2, "ENIGMA_EIDOLON_MERGE_START", "planned_pairs=" .. planned)
 return true, planned
end

-- §10.3: Smooth Moving Black Hole using ONE persistent enigma_blackhole.vpcf attached
-- via PATTACH_ABSORIGIN_FOLLOW to a moving dummy with modifier_wc_enigma_bh_mover.
-- Dissolves smoothly upon reaching ArenaCfg.courtLimit() or expiry/death/abort.
function Enigma.castMovingBlackHole(mgr, st, startPos, targetPos)
 if not st or not isAlive(st.boss) then return false end
 local cur = startPos or (st.boss:GetAbsOrigin() + st.boss:GetForwardVector() * 350)
 cur = clampToArena(mgr, cur, arenaCenter(mgr))
 local dir = targetPos and (Vector(targetPos.x, targetPos.y, cur.z) - cur) or Vector(1, 0, 0)
 dir.z = 0
 dir = dir:Length2D() > 1 and dir:Normalized() or Vector(1, 0, 0)
 if st.boss.FaceTowards then st.boss:FaceTowards(cur + dir * 200) end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_4) end
 local c = arenaCenter(mgr)
 local lim = arenaLimit(mgr)
 local now = GameRules:GetGameTime()
 local hid = uniqueId("enigma_blackhole_")
 mgr.objects:registerHazard({
  id = hid,
  kind = "enigma_black_hole",
  shape = "circle",
  pos = { x = cur.x, y = cur.y, z = cur.z },
  radius = Enigma.CFG.blackHoleRadius,
  telegraph = true,
  severity = 4,
  expiresAt = now + Enigma.CFG.blackHoleWindup + Enigma.CFG.blackHoleDuration,
 })
 local teleFx = nil
 if ParticleManager then
  teleFx = ParticleManager:CreateParticle(Enigma.ASSETS.telegraphFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(teleFx, 0, cur)
  ParticleManager:SetParticleControl(teleFx, 1, Vector(Enigma.CFG.blackHoleRadius, 1, 1))
  mgr:trackParticle(teleFx)
 end
 local fx = nil
 local vortexDummy = nil
 local soundStarted = false
 local ended = false
 local function releaseTele()
  if teleFx then
   mgr:releaseParticle(teleFx)
   teleFx = nil
  end
 end
 local function clearPullModifiers(team)
  for _, h in pairs(team or {}) do
   if h and not h:IsNull() and h.RemoveModifierByName then
    h:RemoveModifierByName("modifier_wc_enigma_blackhole_pull")
    h:RemoveModifierByName("modifier_wc_enigma_bh_victim")
   end
  end
 end
 local function endHole(reason)
  if ended then return end
  ended = true
  releaseTele()
  if fx then
   mgr:releaseParticle(fx)
   fx = nil
  end
  if soundStarted then
   soundStarted = false
   st.holeSoundPlaying = false
   pcall(stopHoleSound, st.boss)
  end
  clearPullModifiers(mgr.team)
  if vortexDummy and not vortexDummy:IsNull() then
   vortexDummy.wcOnBoundary = nil
   if vortexDummy.RemoveModifierByName then
    vortexDummy:RemoveModifierByName("modifier_wc_enigma_bh_mover")
   end
   if UTIL_Remove then pcall(UTIL_Remove, vortexDummy) end
   vortexDummy = nil
  end
  if st.activeHoles then st.activeHoles[hid] = nil end
  if mgr and mgr.objects then
   mgr.objects:removeHazard(hid, reason or "blackhole_ended")
  end
 end
 st.activeHoles = st.activeHoles or {}
 st.activeHoles[hid] = endHole
 local active = true
 mgr:trackTimer(function()
  active = false
  endHole("blackhole_aborted")
 end)
 Driver.think(mgr, st, uniqueId("enigma_bh_windup"), function()
  releaseTele()
  if ended or not active or not isAlive(st.boss) then
   endHole("blackhole_aborted")
   return nil
  end
  if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundHole) end
  soundStarted = true
  st.holeSoundPlaying = true
  local endsAt = GameRules:GetGameTime() + Enigma.CFG.blackHoleDuration
  -- Spawn ONE moving modifier thinker; attach ONE persistent enigma_blackhole.vpcf with explicit CP0/CP1/CP2.
  -- NOTE (L3/L4 unverified): enigma_blackhole.vpcf CP1 radius vector & CreateModifierThinker horizontal motion pending L3/L4 check.
  local bhR = Enigma.CFG.blackHoleRadius
  local moverKv = {
   duration = Enigma.CFG.blackHoleDuration + 0.5,
   dir_x = dir.x,
   dir_y = dir.y,
   speed = Enigma.CFG.blackHoleMoveSpeed,
   center_x = c.x,
   center_y = c.y,
   court_limit = lim,
  }
  if CreateModifierThinker then
   vortexDummy = CreateModifierThinker(st.boss, nil, "modifier_wc_enigma_bh_mover", moverKv, cur, DOTA_TEAM_BADGUYS, false)
  else
   vortexDummy = CreateUnitByName("npc_dota_thinker", cur, false, st.boss, st.boss, DOTA_TEAM_BADGUYS)
  end
  local hole = {
   manualMove = false,
   lastCheckPos = Vector(cur.x, cur.y, cur.z or 0),
   stuckChecks = 0,
   moverMod = nil,
   startedAt = GameRules:GetGameTime(),
  }
  if vortexDummy and not vortexDummy:IsNull() then
   if vortexDummy.SetAbsOrigin then vortexDummy:SetAbsOrigin(cur) end
   vortexDummy.wcOnBoundary = function()
    endHole("blackhole_boundary")
   end
   mgr:trackEntity(vortexDummy, "enigma_bh_vortex")
   if vortexDummy.FindModifierByName then
    hole.moverMod = vortexDummy:FindModifierByName("modifier_wc_enigma_bh_mover")
   end
   if (not (vortexDummy.HasModifier and vortexDummy:HasModifier("modifier_wc_enigma_bh_mover"))) and vortexDummy.AddNewModifier then
    hole.moverMod = vortexDummy:AddNewModifier(st.boss, nil, "modifier_wc_enigma_bh_mover", moverKv)
   end
   if ParticleManager then
    fx = ParticleManager:CreateParticle(Enigma.ASSETS.holeFx, PATTACH_ABSORIGIN_FOLLOW, vortexDummy)
    ParticleManager:SetParticleControl(fx, 0, cur)
    ParticleManager:SetParticleControl(fx, 1, Vector(bhR, bhR, bhR))
    ParticleManager:SetParticleControl(fx, 2, cur)
    mgr:trackParticle(fx)
   end
  elseif ParticleManager then
   fx = ParticleManager:CreateParticle(Enigma.ASSETS.holeFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, cur)
   ParticleManager:SetParticleControl(fx, 1, Vector(bhR, bhR, bhR))
   ParticleManager:SetParticleControl(fx, 2, cur)
   mgr:trackParticle(fx)
  end
  Driver.think(mgr, st, uniqueId("enigma_bh_move"), function()
   if ended or not active or not isAlive(st.boss) or GameRules:GetGameTime() >= endsAt then
    endHole(not isAlive(st.boss) and "boss_died" or "blackhole_ended")
    return nil
   end
   local dt = 0.1
   if vortexDummy and not vortexDummy:IsNull() and not hole.manualMove then
    local dummyPos = vortexDummy:GetAbsOrigin()
    local elapsed = GameRules:GetGameTime() - hole.startedAt
    if elapsed >= 0.2 then
     if (dummyPos - hole.lastCheckPos):Length2D() < 2 then
      hole.stuckChecks = hole.stuckChecks + 1
      if hole.stuckChecks >= 2 then
       hole.manualMove = true
       if vortexDummy.RemoveModifierByName then
        vortexDummy:RemoveModifierByName("modifier_wc_enigma_bh_mover")
       end
       hole.moverMod = nil
       print("[WC][Enigma] thinker motion controller inactive; engaging manual BH movement fallback")
      end
     else
      hole.stuckChecks = 0
     end
    end
    hole.lastCheckPos = Vector(dummyPos.x, dummyPos.y, dummyPos.z or 0)
    cur = dummyPos
   end
   if hole.manualMove or not vortexDummy or vortexDummy:IsNull() then
    cur = clampToArena(mgr, cur + dir * (Enigma.CFG.blackHoleMoveSpeed * dt), cur)
    if vortexDummy and not vortexDummy:IsNull() and vortexDummy.SetAbsOrigin then
     vortexDummy:SetAbsOrigin(cur)
    end
    if fx and ParticleManager then
     ParticleManager:SetParticleControl(fx, 0, cur)
     ParticleManager:SetParticleControl(fx, 2, cur)
    end
   end
   if isAtBoundary(mgr, cur) then
    endHole("blackhole_boundary")
    return nil
   end
   mgr.objects:updateHazard(hid, { pos = { x = cur.x, y = cur.y, z = cur.z }, telegraph = false })
   local vortexIdx = (vortexDummy and not vortexDummy:IsNull() and vortexDummy.entindex) and vortexDummy:entindex() or -1
   for _, h in pairs(mgr.team or {}) do
    if not isAlive(st.boss) then
     endHole("boss_died")
     return nil
    end
    if isAlive(h) then
     local rel = cur - h:GetAbsOrigin()
     rel.z = 0
     local dist = rel:Length2D()
     if dist <= Enigma.CFG.blackHoleRadius then
      if h.AddNewModifier then
       h:AddNewModifier(st.boss, nil, "modifier_wc_enigma_blackhole_pull", { duration = 0.25 })
       h:AddNewModifier(st.boss, nil, "modifier_wc_enigma_bh_victim", {
        duration = 0.25,
        vortex_ent = vortexIdx,
        pull_speed = Enigma.CFG.blackHolePullSpeed,
        radius = Enigma.CFG.blackHoleRadius,
        center_x = c.x,
        center_y = c.y,
        court_limit = lim,
       })
      end
      Driver.damage({ victim = h, attacker = st.boss, damage = Enigma.CFG.blackHoleDps * dt, damage_type = DAMAGE_TYPE_PURE })
     end
    end
   end
   return dt
  end, 0.05)
  return nil
 end, Enigma.CFG.blackHoleWindup)
 Trace.log("boss", 2, "ENIGMA_MOVING_BLACK_HOLE", hid)
 return true
end

function Enigma.precache(ctx)
 PrecacheUnitByNameSync(Enigma.CFG.unitName, ctx)
 PrecacheUnitByNameSync(Enigma.CFG.eidolonUnitName, ctx)
 PrecacheUnitByNameSync(Enigma.CFG.greaterEidolonUnitName, ctx)
 PrecacheResource("particle", Enigma.ASSETS.ambientEyesFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.ambientBodyFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.pulseFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.holeFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.maleficeProjFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.maleficeFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.mergeFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.scepterRingsFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.scepterFieldFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.scepterConnectorFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.telegraphFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_enigma.vsndevts", ctx)
end

local function cleanupState(st, mgr)
 if not st then return end
 if st.endMerge then pcall(st.endMerge) end
 if st.ambientFx then
  for _, fx in ipairs(st.ambientFx) do
   if fx and mgr and mgr.releaseParticle then
    pcall(mgr.releaseParticle, mgr, fx)
   end
  end
  st.ambientFx = nil
 end
 if st.activeHoles then
  local list = {}
  for _, fn in pairs(st.activeHoles) do list[#list + 1] = fn end
  for i = 1, #list do pcall(list[i], "enigma_cleanup") end
  st.activeHoles = {}
 end
 if st.pulses then
  local list = {}
  for _, fn in pairs(st.pulses) do list[#list + 1] = fn end
  for i = 1, #list do pcall(list[i], "enigma_cleanup") end
  st.pulses = {}
 end
 st.holeSoundPlaying = false
 if st.boss then
  pcall(stopEnigmaSounds, st.boss)
 end
end

function Enigma.init()
 Registry.register({
  id = "boss_enigma",
  title = "Энигма (Enigma)",
  kind = "boss",
  duration = Enigma.CFG.duration,
  onStart = function(mgr, encState)
   local c = arenaCenter(mgr)
   local spawnY = (ArenaCfg.active().bossSpawns and ArenaCfg.active().bossSpawns.defaultOffsetY) or 650
   local boss = CreateUnitByName(Enigma.CFG.unitName, c + Vector(0, spawnY, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   if not boss or boss:IsNull() then return end
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "enigma"
   boss.wcCategory = "boss"
   boss.wcRole = "caster"
   BossImmunity.apply(boss)
   mgr:trackEntity(boss, "boss_enigma")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   -- UNVERIFIED_L3: enigma_ambient_eyes/body.vpcf verified in VPK 7052-v2; confirm exact attachment/CP layout in live L3 check.
   local ambientFx = {}
   if ParticleManager then
    for _, fxPath in ipairs({ Enigma.ASSETS.ambientEyesFx, Enigma.ASSETS.ambientBodyFx }) do
     local afx = ParticleManager:CreateParticle(fxPath, PATTACH_ABSORIGIN_FOLLOW, boss)
     if afx then
      mgr:trackParticle(afx)
      ambientFx[#ambientFx + 1] = afx
     end
    end
   end
   encState.enigmaState = {
    boss = boss,
    ambientFx = ambientFx,
    eidolons = {},
    pulses = {},
    activeHoles = {},
    merging = false,
    mergePairsDone = 0,
    nextActionAt = GameRules:GetGameTime() + 2.5,
   }
   local st = encState.enigmaState
   Driver.register(mgr, {
    id = "enigma",
    kind = "enigma",
    entity = boss,
    phases = { { id = "caster_phase", minHpPct = 0 } },
    patterns = {
     { id = "malefice", cooldown = 7, priority = 1.5, prefersRanged = true },
     { id = "midnight_pulse", cooldown = Enigma.CFG.pulseCooldown, priority = 1.8, prefersCluster = true },
     {
      id = "eidolon_merge",
      canExecute = function()
       return not st.merging and countMergeablePairs(st) >= Enigma.CFG.minMergePairs
      end,
      cooldown = 13,
      priority = 1.4,
     },
     {
      id = "moving_black_hole",
      canExecute = function() return not st.merging end,
      cooldown = Enigma.CFG.blackHoleCooldown,
      priority = 2.0,
      major = true,
      prefersCluster = true,
     },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.enigmaState
   if not st then return end
   if not isAlive(st.boss) then
    cleanupState(st, mgr)
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState = mgr.bosses:getBoss("enigma")
   if not bState then return end
   local targets = Driver.tick(mgr, bState, world, now)
   if not targets or now < st.nextActionAt then return end
   local patId, hint = Driver.choose(mgr, bState, world, now, targets)
   if not patId then return end
   st.nextActionAt = now + 3.8
   Driver.issue(mgr, bState, patId, hint.target, function()
    if patId == "malefice" and hint and hint.target then
     return Enigma.castMaleficeProjectile(mgr, st, hint.target)
    elseif patId == "midnight_pulse" then
     local p = hint and hint.pos and Vector(hint.pos.x, hint.pos.y, hint.pos.z) or st.boss:GetAbsOrigin()
     return Enigma.castMidnightPulse(mgr, st, p)
    elseif patId == "eidolon_merge" then
     return Enigma.tryEidolonMerge(mgr, st)
    elseif patId == "moving_black_hole" then
     return Enigma.castMovingBlackHole(mgr, st, nil, hint and hint.pos)
    end
   end)
  end,
  onCleanup = function(mgr, encState)
   if not encState then return end
   cleanupState(encState.enigmaState, mgr)
   encState.enigmaState = nil
  end,
 })
end

return Enigma
