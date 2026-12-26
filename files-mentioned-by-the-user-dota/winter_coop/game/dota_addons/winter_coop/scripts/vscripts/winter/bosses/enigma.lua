local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.6 Boss: Enigma
-- Pure caster boss: Malefice projectile, Midnight Pulse spawning 1 Eidolon/tick/hero inside,
-- Eidolon Merge into Greater Eidolons, and a Moving Black Hole vortex.
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")

local Enigma = {}

Enigma.CFG = {
 unitName = "npc_winter_enigma_boss",
 eidolonUnitName = "npc_winter_enigma_eidolon",
 greaterEidolonUnitName = "npc_winter_enigma_greater_eidolon",
 duration = 300,
 maleficeSpeed = 1050, -- [П]
 maleficeDamage = 115,
 maleficeStun = 0.75,
 maleficeDuration = 4.2,
 pulseRadius = 560, -- [П]
 pulseDuration = 6.0,
 pulseTick = 1.2, -- spawns 1 Eidolon per tick per hero standing inside (R6 §2.4.6)
 pulseMaxEidolons = 18,
 mergeThreshold = 3, -- 3 surviving Eidolons merge into 1 Greater Eidolon [П]
 maxMergeTier = 2, -- cap re-merge tier to prevent unbounded stat overflow [П]
 blackHoleWindup = 1.35,
 blackHoleDuration = 4.5,
 blackHoleRadius = 420,
 blackHoleMoveSpeed = 145, -- Moving Black Hole! (R6 §2.4.6)
 blackHolePullSpeed = 240,
 blackHoleDps = 175,
 arenaMaxRadius = 820, -- fallback walkable arena bound for Moving Black Hole [П]
}

Enigma.ASSETS = {
 pulseFx = "particles/units/heroes/hero_enigma/enigma_midnight_pulse.vpcf",
 holeFx = "particles/units/heroes/hero_enigma/enigma_blackhole.vpcf",
 maleficeProjFx = "particles/units/heroes/hero_enigma/enigma_base_attack.vpcf",
 telegraphFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundMalefice = "Hero_Enigma.Malefice",
 soundPulse = "Hero_Enigma.Midnight_Pulse",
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

local function stopHoleSound(boss)
 if not boss or boss:IsNull() then return end
 if boss.StopSound then pcall(function() boss:StopSound(Enigma.ASSETS.soundHole) end) end
 if StopSoundOn then pcall(StopSoundOn, Enigma.ASSETS.soundHole, boss) end
end

local function eidolonTier(e)
 if not e then return 0 end
 if e.wcMergeTier ~= nil then return e.wcMergeTier end
 return e.wcGreater and 1 or 0
end

local function clampToArena(mgr, pos, fallbackPos)
 local c = (mgr and mgr.arena and mgr.arena.center) or Vector(0, 0, pos.z or 0)
 local maxR = (mgr and mgr.arena and (mgr.arena.safeRadius or mgr.arena.radius))
  or (mgr and mgr.run and mgr.run.config and mgr.run.config.safeRadius)
  or Enigma.CFG.arenaMaxRadius
 local dx = pos.x - c.x
 local dy = pos.y - c.y
 local dist = math.sqrt(dx * dx + dy * dy)
 local candidate = pos
 if dist > maxR and dist > 0 then
  local scale = maxR / dist
  candidate = Vector(c.x + dx * scale, c.y + dy * scale, pos.z or c.z or 0)
 end
 if GridNav and GridNav.IsTraversable then
  if not GridNav:IsTraversable(candidate) or (GridNav.IsBlocked and GridNav:IsBlocked(candidate)) then
   if fallbackPos then return fallbackPos end
   return Vector(c.x, c.y, pos.z or c.z or 0)
  end
 end
 return candidate
end

function Enigma.spawnEidolon(mgr, st, pos, greater, tier)
 if not st or not isAlive(st.boss) then return nil end
 st.eidolons = st.eidolons or {}
 local live = 0
 for i = #st.eidolons, 1, -1 do
  if isAlive(st.eidolons[i]) then live = live + 1 else table.remove(st.eidolons, i) end
 end
 if not greater and live >= Enigma.CFG.pulseMaxEidolons then return nil end
 local uname = greater and Enigma.CFG.greaterEidolonUnitName or Enigma.CFG.eidolonUnitName
 local e = CreateUnitByName(uname, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
 if not e or e:IsNull() then return nil end
 local resolvedTier = greater and math.min(Enigma.CFG.maxMergeTier, math.max(1, tonumber(tier) or 1)) or 0
 e.winterFoe = true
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
 return e
end

function Enigma.castMaleficeProjectile(mgr, st, target)
 if not st or not isAlive(st.boss) or not isAlive(target) then return false end
 if st.boss.FaceTowards then st.boss:FaceTowards(target:GetAbsOrigin()) end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
 if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundMalefice) end
 local cur = st.boss:GetAbsOrigin() + Vector(0, 0, 96)
 local dst0 = target:GetAbsOrigin() + Vector(0, 0, 64)
 local fx = nil
 if ParticleManager then
  fx = ParticleManager:CreateParticle(Enigma.ASSETS.maleficeProjFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, cur)
  ParticleManager:SetParticleControl(fx, 1, dst0)
  ParticleManager:SetParticleControl(fx, 2, Vector(Enigma.CFG.maleficeSpeed, 0, 0))
  ParticleManager:SetParticleControl(fx, 3, cur)
  mgr:trackParticle(fx)
 end
 local function releaseProj()
  if fx then
   mgr:releaseParticle(fx)
   fx = nil
  end
 end
 local active = true
 local expiresAt = GameRules:GetGameTime() + 4.0
 mgr:trackTimer(function()
  active = false
  releaseProj()
 end)
 Driver.think(mgr,st,uniqueId("enigma_malefice"), function()
  if not active or not isAlive(st.boss) or not isAlive(target) or GameRules:GetGameTime() >= expiresAt then
   releaseProj()
   return nil
  end
  local dst = target:GetAbsOrigin() + Vector(0, 0, 64)
  local d = dst - cur
  d.z = 0
  local dist = d:Length2D()
  local step = Enigma.CFG.maleficeSpeed * 0.05
  if dist <= step + 48 then
   releaseProj()
   target:AddNewModifier(st.boss, nil, "modifier_wc_enigma_malefice", {
    duration = Enigma.CFG.maleficeDuration,
    damage = Enigma.CFG.maleficeDamage,
    stun = Enigma.CFG.maleficeStun,
   })
   return nil
  end
  cur = cur + d:Normalized() * step
  cur.z = dst.z
  if fx and ParticleManager then
   ParticleManager:SetParticleControl(fx, 0, cur)
   ParticleManager:SetParticleControl(fx, 1, dst)
   ParticleManager:SetParticleControl(fx, 3, cur)
  end
  return 0.05
 end, 0.05)
 Trace.log("boss", 2, "ENIGMA_MALEFICE", "target=" .. tostring(target:GetUnitName()))
 return true
end

function Enigma.castMidnightPulse(mgr, st, pos)
 if not st or not isAlive(st.boss) then return false end
 pos = pos or st.boss:GetAbsOrigin()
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
  ParticleManager:SetParticleControl(fx, 1, Vector(Enigma.CFG.pulseRadius, 0, 0))
  mgr:trackParticle(fx)
 end
 local active = true
 mgr:trackTimer(function() active = false end)
 Driver.think(mgr,st,uniqueId("enigma_pulse"), function()
  if not active or not isAlive(st.boss) or GameRules:GetGameTime() >= endsAt then
   if fx and ParticleManager then
    mgr:releaseParticle(fx)
   end
   return nil
  end
  -- R6 §2.4.6: 1 Eidolon per tick per hero standing inside Midnight Pulse
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) and (h:GetAbsOrigin() - pos):Length2D() <= Enigma.CFG.pulseRadius then
    Driver.damage({ victim = h, attacker = st.boss, damage = h:GetMaxHealth() * 0.04, damage_type = DAMAGE_TYPE_PURE })
    Enigma.spawnEidolon(mgr, st, h:GetAbsOrigin() + RandomVector(120), false)
   end
  end
  return Enigma.CFG.pulseTick
 end, 0.2)
 Trace.log("boss", 2, "ENIGMA_MIDNIGHT_PULSE", hid)
 return true
end

function Enigma.tryEidolonMerge(mgr, st)
 if not st or not isAlive(st.boss) then return false, 0 end
 local eligible = {}
 local aliveList = {}
 for _, e in ipairs(st.eidolons or {}) do
  if isAlive(e) then
   aliveList[#aliveList + 1] = e
   if eidolonTier(e) < Enigma.CFG.maxMergeTier then
    eligible[#eligible + 1] = e
   end
  end
 end
 st.eidolons = aliveList
 if #eligible < Enigma.CFG.mergeThreshold then return false, 0 end
 local used = {}
 local mergedCount = 0
 local threshold = Enigma.CFG.mergeThreshold
 local removed = {}
 for i = 1, #eligible do
  local anchor = eligible[i]
  if not used[anchor] and isAlive(anchor) then
   local aPos = anchor:GetAbsOrigin()
   local candidates = {}
   for j = i + 1, #eligible do
    local other = eligible[j]
    if not used[other] and isAlive(other) then
     candidates[#candidates + 1] = { e = other, d = (other:GetAbsOrigin() - aPos):Length2D() }
    end
   end
   if #candidates >= threshold - 1 then
    table.sort(candidates, function(x, y) return x.d < y.d end)
    local group = { anchor }
    local maxTier = eidolonTier(anchor)
    used[anchor] = true
    removed[anchor] = true
    for k = 1, threshold - 1 do
     local mate = candidates[k].e
     used[mate] = true
     removed[mate] = true
     group[#group + 1] = mate
     local t = eidolonTier(mate)
     if t > maxTier then maxTier = t end
    end
    local nextTier = math.min(Enigma.CFG.maxMergeTier, maxTier + 1)
    for k = 1, #group do
     local e = group[k]
     if e and not e:IsNull() and UTIL_Remove then pcall(UTIL_Remove, e) end
    end
    Enigma.spawnEidolon(mgr, st, aPos, true, nextTier)
    mergedCount = mergedCount + 1
   end
  end
 end
 if mergedCount == 0 then return false, 0 end
 local kept = {}
 for _, e in ipairs(st.eidolons) do
  if not removed[e] and isAlive(e) then kept[#kept + 1] = e end
 end
 st.eidolons = kept
 if mgr and mgr.arena and mgr.arena.foes then
  local foes = mgr.arena.foes
  for i = #foes, 1, -1 do
   local f = foes[i]
   if removed[f] or not f or (f.IsNull and f:IsNull()) then
    table.remove(foes, i)
   end
  end
 end
 Trace.log("boss", 2, "ENIGMA_EIDOLON_MERGE", "groups=" .. mergedCount, "threshold=" .. threshold)
 return true, mergedCount
end

function Enigma.castMovingBlackHole(mgr, st, startPos, targetPos)
 if not st or not isAlive(st.boss) then return false end
 local cur = startPos or (st.boss:GetAbsOrigin() + st.boss:GetForwardVector() * 350)
 cur = clampToArena(mgr, cur, mgr.arena and mgr.arena.center or cur)
 local dir = targetPos and (Vector(targetPos.x, targetPos.y, cur.z) - cur) or Vector(1, 0, 0)
 dir.z = 0
 dir = dir:Length2D() > 1 and dir:Normalized() or Vector(1, 0, 0)
 if st.boss.FaceTowards then st.boss:FaceTowards(cur + dir * 200) end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_4) end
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
 local soundStarted = false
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
   end
  end
 end
 local function endHole()
  releaseTele()
  if fx then
   mgr:releaseParticle(fx)
   fx = nil
  end
  if soundStarted then
   soundStarted = false
   st.holeSoundPlaying = false
   stopHoleSound(st.boss)
  end
  clearPullModifiers(mgr.team)
 end
 local active = true
 mgr:trackTimer(function()
  active = false
  endHole()
 end)
 Driver.think(mgr,st,uniqueId("enigma_bh_windup"), function()
  releaseTele()
  if not active or not isAlive(st.boss) then
   mgr.objects:removeHazard(hid, "blackhole_aborted")
   return nil
  end
  if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundHole) end
  soundStarted = true
  st.holeSoundPlaying = true
  local endsAt = GameRules:GetGameTime() + Enigma.CFG.blackHoleDuration
  if ParticleManager then
   fx = ParticleManager:CreateParticle(Enigma.ASSETS.holeFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, cur)
   mgr:trackParticle(fx)
  end
  Driver.think(mgr,st,uniqueId("enigma_bh_move"), function()
   if not active or not isAlive(st.boss) or GameRules:GetGameTime() >= endsAt then
    endHole()
    mgr.objects:removeHazard(hid, "blackhole_ended")
    return nil
   end
   local dt = 0.1
   cur = clampToArena(mgr, cur + dir * (Enigma.CFG.blackHoleMoveSpeed * dt), cur)
   if fx and ParticleManager then ParticleManager:SetParticleControl(fx, 0, cur) end
   mgr.objects:updateHazard(hid, { pos = { x = cur.x, y = cur.y, z = cur.z }, telegraph = false })
   for _, h in pairs(mgr.team or {}) do
    if isAlive(h) then
     local rel = cur - h:GetAbsOrigin()
     rel.z = 0
     local dist = rel:Length2D()
     if dist <= Enigma.CFG.blackHoleRadius then
      if h.AddNewModifier then
       h:AddNewModifier(st.boss, nil, "modifier_wc_enigma_blackhole_pull", { duration = 0.25 })
      end
      if dist > 40 then
       local pulled = GetGroundPosition(h:GetAbsOrigin() + rel:Normalized() * (Enigma.CFG.blackHolePullSpeed * dt), h)
       local canMove = true
       if GridNav then
        if GridNav.IsTraversable and not GridNav:IsTraversable(pulled) then canMove = false end
        if GridNav.IsBlocked and GridNav:IsBlocked(pulled) then canMove = false end
       end
       if canMove then
        FindClearSpaceForUnit(h, pulled, false)
       end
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
 PrecacheResource("particle", Enigma.ASSETS.pulseFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.holeFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.maleficeProjFx, ctx)
 PrecacheResource("particle", Enigma.ASSETS.telegraphFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_enigma.vsndevts", ctx)
end

function Enigma.init()
 Registry.register({
  id = "boss_enigma",
  title = "Энигма (Enigma)",
  kind = "boss",
  duration = Enigma.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local boss = CreateUnitByName(Enigma.CFG.unitName, c + Vector(0, 650, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "enigma"
   boss.wcCategory = "boss"
   boss.wcRole = "caster"
   mgr:trackEntity(boss, "boss_enigma")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   encState.enigmaState = { boss = boss, eidolons = {}, nextActionAt = GameRules:GetGameTime() + 2.5 }
   Driver.register(mgr,{
    id = "enigma",
    kind = "enigma",
    entity = boss,
    phases = { { id = "caster_phase", minHpPct = 0 } },
    patterns = {
     { id = "malefice", cooldown = 7, priority = 1.5, prefersRanged = true },
     { id = "midnight_pulse", cooldown = 11, priority = 1.8, prefersCluster = true },
     { id = "eidolon_merge", canExecute=function()
      local n=0
      for _,e in ipairs(encState.enigmaState.eidolons) do if isAlive(e) and eidolonTier(e)<Enigma.CFG.maxMergeTier then n=n+1 end end
      return n>=Enigma.CFG.mergeThreshold
     end, cooldown = 13, priority = 1.4 },
     { id = "moving_black_hole", cooldown = 18, priority = 2.0, major = true, prefersCluster = true },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.enigmaState
   if not st then return end
   if not isAlive(st.boss) then
    if st.holeSoundPlaying then
     st.holeSoundPlaying = false
     stopHoleSound(st.boss)
    end
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("enigma")
   local targets=Driver.tick(mgr,bState,world,now)
   if not targets or now < st.nextActionAt then return end
   local patId,hint=Driver.choose(mgr,bState,world,now,targets)
   if not patId then return end
   st.nextActionAt = now + 3.8
   Driver.issue(mgr,bState,patId,hint.target,function()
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
   local st = encState.enigmaState
   if st and st.boss then
    st.holeSoundPlaying = false
    stopHoleSound(st.boss)
   end
   encState.enigmaState = nil
  end,
 })
end

return Enigma
