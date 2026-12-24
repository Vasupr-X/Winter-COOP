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
 blackHoleWindup = 1.35,
 blackHoleDuration = 4.5,
 blackHoleRadius = 420,
 blackHoleMoveSpeed = 145, -- Moving Black Hole! (R6 §2.4.6)
 blackHolePullSpeed = 240,
 blackHoleDps = 175,
}

Enigma.ASSETS = {
 pulseFx = "particles/units/heroes/hero_enigma/enigma_midnight_pulse.vpcf",
 holeFx = "particles/units/heroes/hero_enigma/enigma_blackhole.vpcf",
 soundMalefice = "Hero_Enigma.Malefice",
 soundPulse = "Hero_Enigma.Midnight_Pulse",
 soundHole = "Hero_Enigma.Black_Hole",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

function Enigma.spawnEidolon(mgr, st, pos, greater)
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
 e.winterFoe = true
 e.wc = greater and "greater_eidolon" or "eidolon"
 e.wcGreater = greater == true
 mgr:trackEntity(e, e.wc)
 if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = e end
 st.eidolons[#st.eidolons + 1] = e
 return e
end

function Enigma.castMaleficeProjectile(mgr, st, target)
 if not st or not isAlive(st.boss) or not isAlive(target) then return false end
 if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundMalefice) end
 local cur = st.boss:GetAbsOrigin()
 local active = true
 mgr:trackTimer(function() active = false end)
 Driver.think(mgr,st,DoUniqueString("enigma_malefice"), function()
  if not active or not isAlive(st.boss) or not isAlive(target) then return nil end
  local dst = target:GetAbsOrigin()
  local d = dst - cur
  d.z = 0
  local dist = d:Length2D()
  local step = Enigma.CFG.maleficeSpeed * 0.05
  if dist <= step + 48 then
   target:AddNewModifier(st.boss, nil, "modifier_wc_enigma_malefice", {
    duration = Enigma.CFG.maleficeDuration,
    damage = Enigma.CFG.maleficeDamage,
    stun = Enigma.CFG.maleficeStun,
   })
   return nil
  end
  cur = cur + d:Normalized() * step
  return 0.05
 end, 0.05)
 Trace.log("boss", 2, "ENIGMA_MALEFICE", "target=" .. tostring(target:GetUnitName()))
 return true
end

function Enigma.castMidnightPulse(mgr, st, pos)
 if not st or not isAlive(st.boss) then return false end
 pos = pos or st.boss:GetAbsOrigin()
 if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundPulse) end
 local now = GameRules:GetGameTime()
 local endsAt = now + Enigma.CFG.pulseDuration
 local hid = "enigma_pulse_" .. math.floor(now * 10)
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
 Driver.think(mgr,st,DoUniqueString("enigma_pulse"), function()
  if not active or not isAlive(st.boss) or GameRules:GetGameTime() >= endsAt then
   if fx and ParticleManager then
    ParticleManager:DestroyParticle(fx, false)
    ParticleManager:ReleaseParticleIndex(fx)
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
 if not st or not isAlive(st.boss) then return false end
 local small = {}
 for _, e in ipairs(st.eidolons or {}) do
  if isAlive(e) and not e.wcGreater then small[#small + 1] = e end
 end
 if #small < Enigma.CFG.mergeThreshold then return false end
 local mergePos = small[1]:GetAbsOrigin()
 for i = 1, Enigma.CFG.mergeThreshold do
  local e = small[i]
  if e and not e:IsNull() and UTIL_Remove then pcall(UTIL_Remove, e) end
 end
 Enigma.spawnEidolon(mgr, st, mergePos, true)
 Trace.log("boss", 2, "ENIGMA_EIDOLON_MERGE", "merged=" .. Enigma.CFG.mergeThreshold)
 return true
end

function Enigma.castMovingBlackHole(mgr, st, startPos, targetPos)
 if not st or not isAlive(st.boss) then return false end
 local cur = startPos or (st.boss:GetAbsOrigin() + st.boss:GetForwardVector() * 350)
 local dir = targetPos and (Vector(targetPos.x, targetPos.y, cur.z) - cur) or Vector(1, 0, 0)
 dir.z = 0
 dir = dir:Length2D() > 1 and dir:Normalized() or Vector(1, 0, 0)
 local now = GameRules:GetGameTime()
 local hid = "enigma_blackhole_" .. math.floor(now * 10)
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
 local active = true
 mgr:trackTimer(function() active = false end)
 Driver.think(mgr,st,DoUniqueString("enigma_bh_windup"), function()
  if not active or not isAlive(st.boss) then return nil end
  if st.boss.EmitSound then st.boss:EmitSound(Enigma.ASSETS.soundHole) end
  local endsAt = GameRules:GetGameTime() + Enigma.CFG.blackHoleDuration
  local fx = nil
  if ParticleManager then
   fx = ParticleManager:CreateParticle(Enigma.ASSETS.holeFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, cur)
   mgr:trackParticle(fx)
  end
  Driver.think(mgr,st,DoUniqueString("enigma_bh_move"), function()
   if not active or not isAlive(st.boss) or GameRules:GetGameTime() >= endsAt then
    if fx and ParticleManager then
     ParticleManager:DestroyParticle(fx, false)
     ParticleManager:ReleaseParticleIndex(fx)
    end
    mgr.objects:removeHazard(hid, "blackhole_ended")
    return nil
   end
   local dt = 0.1
   cur = cur + dir * (Enigma.CFG.blackHoleMoveSpeed * dt)
   if fx and ParticleManager then ParticleManager:SetParticleControl(fx, 0, cur) end
   mgr.objects:updateHazard(hid, { pos = { x = cur.x, y = cur.y, z = cur.z }, telegraph = false })
   for _, h in pairs(mgr.team or {}) do
    if isAlive(h) then
     local rel = cur - h:GetAbsOrigin()
     rel.z = 0
     local dist = rel:Length2D()
     if dist <= Enigma.CFG.blackHoleRadius then
      if dist > 40 then
       local pulled = GetGroundPosition(h:GetAbsOrigin() + rel:Normalized() * (Enigma.CFG.blackHolePullSpeed * dt), h)
       FindClearSpaceForUnit(h, pulled, false)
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
      for _,e in ipairs(encState.enigmaState.eidolons) do if isAlive(e) and not e.wcGreater then n=n+1 end end
      return n>=Enigma.CFG.mergeThreshold
     end, cooldown = 13, priority = 1.4 },
     { id = "moving_black_hole", cooldown = 18, priority = 2.0, major = true, prefersCluster = true },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.enigmaState
   if not st or not isAlive(st.boss) then return end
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
   encState.enigmaState = nil
  end,
 })
end

return Enigma
