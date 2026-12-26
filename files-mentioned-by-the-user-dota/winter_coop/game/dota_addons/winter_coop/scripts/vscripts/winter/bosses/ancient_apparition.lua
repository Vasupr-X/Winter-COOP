local Driver = require("winter.bosses.cast_driver")
local ArenaCfg = require("winter.arena_cfg")
-- R6 §2.4.4 / Pkg5 §9 / Pkg6 §3 Boss: Ancient Apparition
-- Segmented 6-hit Snowmen launched via snowball arc onto Ice Vortex (slows heroes, lingers 2s after death),
-- non-homing 5-step Mini Ice Blasts (130->160->190->220->250->130, NO instant shatter kill) replacing auto-attacks,
-- 5.0s refreshable healing block, and +5 Bone Chill (8.0s [П], 20 stacks -> Cold Feet freeze).
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")
local BossImmunity = require("winter.boss_immunity")

local AA = {}

AA.CFG = {
 unitName = "npc_winter_aa_boss",
 snowmanUnitName = "npc_winter_aa_snowman",
 duration = 300,
 snowmanSegments = 6, -- strictly 6 real enemy auto-attacks [У]
 snowmanFlightTime = 0.55, -- rolling/flying snowball transformation duration [П]
 snowmanArcHeight = 160, -- parabolic snowball arc height [П]
 snowballInterval = 2.4, -- Snowman snowball attack interval [П]
 snowballRange = 900, -- Snowman snowball attack range [П]
 snowballSpeed = 950, -- Snowman snowball projectile speed [П]
 snowballDamage = 55, -- Snowman snowball light magical damage [П]
 snowballChillStacks = 1, -- Snowman snowball Bone Chill stacks [П]
 vortexRadius = 300, -- Ice Vortex slow & hazard radius [П]
 vortexLinger = 2.0, -- R6 §2.4.4: Ice Vortex remains 2s after Snowman dies
 vortexSlowDamage = 65, -- [П]
 vortexSlowDuration = 0.85, -- refreshed on 0.5s vortex ticks [П]
 miniBlastAttackInterval = 1.6, -- matches npc_winter_aa_boss AttackRate 1.6 [П]
 miniBlastRange = 1100, -- basic-attack Mini Ice Blast acquisition range [П]
 miniBlastWindup = 1.45, -- flight duration to ground danger marker [П]
 miniBlastTick = 0.04, -- 25 Hz linear projectile interpolation [П]
 miniBlastStagger = 0.45, -- sequential stagger between 1..5 blasts [П]
 miniBlastMaxSteps = 5, -- cycles 1 -> 2 -> 3 -> 4 -> 5 -> 1 [У]
 miniBlastRadius = 130, -- Step 1 radius [У]
 miniBlastRadiusStep = 30, -- 130, 160, 190, 220, 250 [У]
 miniBlastMaxRadius = 250, -- strict cap at 250 [У]
 miniBlastDamage = 240, -- [П]
 miniBlastDmgStep = 40, -- escalating damage per step 1..5 [П]
 noHealDuration = 5.0, -- Pkg6 §3 [П] refreshed on repeat hit (strictly NO shatter kill!)
 boneChillStacksPerHit = 5, -- 4 hits -> 20 stacks [П]
 boneChillThreshold = 20, -- R6 §2.4.4: 20 stacks trigger Cold Feet
 boneChillDuration = 8.0, -- Pkg6 §3 [П] provisional stack duration (refreshed on repeat hit)
 boneChillDpsPerStack = 3, -- Periodic DoT per stack (non-self-stacking) [П]
 coldFeetDuration = 4.0,
 coldFeetBreakDist = 740,
 coldFeetFreeze = 3.0,
}

AA.PHASE_CFG = {
 phase_1 = { actionInterval = 4.0, blastCooldown = 9.0, vortexCooldown = 12.0, minBlasts = 1, maxBlasts = 2 },
 phase_2 = { actionInterval = 3.2, blastCooldown = 7.5, vortexCooldown = 10.5, minBlasts = 3, maxBlasts = 4 },
 phase_3 = { actionInterval = 2.5, blastCooldown = 6.0, vortexCooldown = 9.0, minBlasts = 4, maxBlasts = 5 },
}

function AA.getPhaseConfig(phaseId)
 return AA.PHASE_CFG[phaseId] or AA.PHASE_CFG.phase_1
end

-- All 7 VPCF paths verified present in patch 7052 vpk_paths.txt.
-- NOTE (L3/L4 unverified): CP layouts on binary .vpcf_c files have not been inspected inside VPK;
-- confirm visual scale/trajectory in owner L4 playtest (see CP assignments below).
AA.ASSETS = {
 vortexFx = "particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex.vpcf",
 blastFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_explode.vpcf",
 blastProjFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_final.vpcf",
 blastLaunchFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_initial.vpcf",
 blastMarkerFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_marker.vpcf",
 snowballFx = "particles/neutral_fx/tusk_frostmage_snowball.vpcf",
 snowballImpactFx = "particles/neutral_fx/tusk_frostmage_snowball_impact.vpcf",
 soundVortex = "Hero_Ancient_Apparition.IceVortexCast",
 soundBlast = "Hero_Ancient_Apparition.IceBlast.Target",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function clampToCourt(mgr, pos)
 local center = mgr and mgr.arena and mgr.arena.center or Vector(0, 0, pos and pos.z or 0)
 local c = ArenaCfg.clampPointToCourt(center, pos)
 return Vector(c.x, c.y, c.z)
end

local function popImpactFx(path, pos)
 if not ParticleManager then return end
 local fx = ParticleManager:CreateParticle(path, PATTACH_WORLDORIGIN, nil)
 ParticleManager:SetParticleControl(fx, 0, pos)
 ParticleManager:SetParticleControl(fx, 3, pos)
 ParticleManager:ReleaseParticleIndex(fx)
end

local function clearAllBlasts(mgr, st, reason)
 if not st then return end
 local r = reason or "aa_blast_cleanup"
 if st.activeBlasts then
  local pending = {}
  for _, entry in pairs(st.activeBlasts) do
   pending[#pending + 1] = entry
  end
  st.activeBlasts = {}
  for _, entry in ipairs(pending) do
   if entry and type(entry.cancel) == "function" then
    entry.cancel(r)
   end
  end
 end
 if mgr and mgr.objects then
  for hid in pairs(st.blastHazardIds or {}) do
   mgr.objects:removeHazard(hid, r)
  end
 end
 st.blastHazardIds = {}
end

local function removeSnowmanRecord(mgr, rec, reason)
 if not rec then return end
 rec.cancelFlight = true
 if rec.ballFx and mgr then
  mgr:releaseParticle(rec.ballFx)
  rec.ballFx = nil
 end
 if rec.vortexId and mgr and mgr.objects then
  mgr.objects:removeHazard(rec.vortexId, reason or "aa_cleanup")
  rec.vortexId = nil
 end
 if rec.objId and mgr and mgr.objects then
  mgr.objects:destroyObject(rec.objId, reason or "aa_cleanup")
  rec.objId = nil
 end
 if rec.fx and mgr then
  mgr:releaseParticle(rec.fx)
  rec.fx = nil
 end
 if rec.unit and not rec.unit:IsNull() then
  local m = rec.unit.FindModifierByName and rec.unit:FindModifierByName("modifier_wc_aa_snowman_hits")
  if m then m._allowKill = true end
  if isAlive(rec.unit) and rec.unit.ForceKill then
   rec.unit:ForceKill(false)
  end
 end
end

local function cleanupSnowmen(mgr, st, reason)
 if not st or not st.snowmen then return end
 for i = #st.snowmen, 1, -1 do
  removeSnowmanRecord(mgr, st.snowmen[i], reason or "aa_cleanup")
  table.remove(st.snowmen, i)
 end
end

function AA.miniBlastCountForHp(hpPct)
 hpPct = tonumber(hpPct) or 100
 if hpPct > 80 then return 1
 elseif hpPct > 60 then return 2
 elseif hpPct > 40 then return 3
 elseif hpPct > 20 then return 4
 else return 5 end
end

function AA.getMiniBlastStepRadius(step)
 local s = math.max(1, math.min(AA.CFG.miniBlastMaxSteps, math.floor(tonumber(step) or 1)))
 local r = AA.CFG.miniBlastRadius + (s - 1) * AA.CFG.miniBlastRadiusStep
 return math.min(AA.CFG.miniBlastMaxRadius, r)
end

function AA.getMiniBlastStepDamage(step)
 local s = math.max(1, math.min(AA.CFG.miniBlastMaxSteps, math.floor(tonumber(step) or 1)))
 return AA.CFG.miniBlastDamage + (s - 1) * AA.CFG.miniBlastDmgStep
end

function AA.addBoneChill(boss, hero, stacks)
 if not isAlive(hero) then return 0, false end
 local mod = hero:FindModifierByName("modifier_wc_bone_chill")
  or hero:AddNewModifier(boss, nil, "modifier_wc_bone_chill", {
   duration = AA.CFG.boneChillDuration,
   dps_per_stack = AA.CFG.boneChillDpsPerStack,
  })
 if not mod then return 0, false end
 local nextStacks = mod:GetStackCount() + (stacks or AA.CFG.boneChillStacksPerHit)
 if nextStacks >= AA.CFG.boneChillThreshold then
  mod:Destroy()
  hero:AddNewModifier(boss, nil, "modifier_wc_cold_feet_boss", {
   duration = AA.CFG.coldFeetDuration,
   break_dist = AA.CFG.coldFeetBreakDist,
   freeze_dur = AA.CFG.coldFeetFreeze,
  })
  return AA.CFG.boneChillThreshold, true
 end
 mod:SetStackCount(nextStacks)
 mod:ForceRefresh()
 if mod.SetDuration then
  mod:SetDuration(AA.CFG.boneChillDuration, true)
 end
 return nextStacks, false
end

function AA.fireSnowmanSnowball(mgr, st, rec, target)
 if not st or not isAlive(st.boss) or not rec or rec.forming or not isAlive(rec.unit) or not isAlive(target) then return false end
 local cur = rec.unit:GetAbsOrigin() + Vector(0, 0, 96)
 local dst0 = target:GetAbsOrigin() + Vector(0, 0, 64)
 local fx = nil
 if ParticleManager then
  fx = ParticleManager:CreateParticle(AA.ASSETS.snowballFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, cur)
  ParticleManager:SetParticleControl(fx, 1, dst0)
  ParticleManager:SetParticleControl(fx, 2, Vector(AA.CFG.snowballSpeed, 0, 0))
  ParticleManager:SetParticleControl(fx, 3, cur)
  mgr:trackParticle(fx)
 end
 local active = true
 local expiresAt = GameRules:GetGameTime() + 2.5
 local function releaseBall()
  if fx then
   mgr:releaseParticle(fx)
   fx = nil
  end
 end
 mgr:trackTimer(function()
  active = false
  releaseBall()
 end)
 Driver.think(mgr, st, DoUniqueString("aa_snowball"), function()
  if not active or not isAlive(st.boss) or not isAlive(target) or GameRules:GetGameTime() >= expiresAt then
   releaseBall()
   return nil
  end
  local dst = target:GetAbsOrigin() + Vector(0, 0, 64)
  local d = dst - cur
  d.z = 0
  local dist = d:Length2D()
  local step = AA.CFG.snowballSpeed * 0.05
  if dist <= step + 48 then
   releaseBall()
   popImpactFx(AA.ASSETS.snowballImpactFx, dst)
   Driver.damage({ victim = target, attacker = st.boss, damage = AA.CFG.snowballDamage, damage_type = DAMAGE_TYPE_MAGICAL })
   AA.addBoneChill(st.boss, target, AA.CFG.snowballChillStacks)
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
 return true
end

local function applyVortexSlowInRadius(mgr, st, pos)
 for _, h in pairs(mgr.team or {}) do
  if isAlive(h) and (h:GetAbsOrigin() - pos):Length2D() <= AA.CFG.vortexRadius then
   if h.AddNewModifier then
    h:AddNewModifier(st.boss, nil, "modifier_wc_aa_vortex_slow", { duration = AA.CFG.vortexSlowDuration })
   end
  end
 end
end

function AA.spawnSnowmanVortex(mgr, st, pos)
 if not st or not isAlive(st.boss) then return false end
 local rawPos = pos or (st.boss:GetAbsOrigin() + RandomVector(450))
 pos = clampToCourt(mgr, rawPos)
 if st.boss.FaceTowards then st.boss:FaceTowards(pos) end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
 if st.boss.EmitSound then st.boss:EmitSound(AA.ASSETS.soundVortex) end
 local sm = CreateUnitByName(AA.CFG.snowmanUnitName, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
 if not sm or sm:IsNull() then return false end
 sm.winterFoe = true
 sm.wc = "aa_snowman"
 if sm.SetBaseMaxHealth then sm:SetBaseMaxHealth(AA.CFG.snowmanSegments) end
 sm:SetMaxHealth(AA.CFG.snowmanSegments)
 sm:SetHealth(AA.CFG.snowmanSegments)
 -- Hide Snowman model until the rolling/flying snowball arrives and transforms on impact.
 if sm.AddNoDraw then sm:AddNoDraw() end
 mgr:trackEntity(sm, "aa_snowman")

 local vid = "aa_vortex_" .. tostring(sm:entindex())
 local objId = "obj_" .. vid
 mgr.objects:registerObject({
  id = objId,
  kind = "aa_snowman",
  entity = sm,
  pos = { x = pos.x, y = pos.y, z = pos.z },
  hp = AA.CFG.snowmanSegments,
  maxHp = AA.CFG.snowmanSegments,
  segments = AA.CFG.snowmanSegments,
  maxSegments = AA.CFG.snowmanSegments,
  cleanupEntity = false,
 })
 if sm.AddNewModifier then
  sm:AddNewModifier(st.boss, nil, "modifier_wc_aa_snowman_hits", {})
 end

 local startPos = st.boss:GetAbsOrigin() + Vector(0, 0, 96)
 local flightTime = AA.CFG.snowmanFlightTime
 local arcHeight = AA.CFG.snowmanArcHeight
 local startedAt = GameRules:GetGameTime()
 local ballFx = nil
 if ParticleManager then
  local speed = math.max(300, (pos - startPos):Length2D() / math.max(0.1, flightTime))
  ballFx = ParticleManager:CreateParticle(AA.ASSETS.snowballFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(ballFx, 0, startPos)
  ParticleManager:SetParticleControl(ballFx, 1, pos)
  ParticleManager:SetParticleControl(ballFx, 2, Vector(speed, 0, 0))
  ParticleManager:SetParticleControl(ballFx, 3, startPos)
  mgr:trackParticle(ballFx)
 end

 local rec = {
  unit = sm,
  pos = pos,
  objId = objId,
  vortexId = nil,
  fx = nil,
  ballFx = ballFx,
  forming = true,
  cancelFlight = false,
  skipLinger = false,
  deadAt = nil,
  nextSnowballAt = startedAt + flightTime + AA.CFG.snowballInterval * 0.5,
 }
 local function releaseBallFx()
  if rec.ballFx and mgr then
   mgr:releaseParticle(rec.ballFx)
   rec.ballFx = nil
  end
 end
 local flightActive = true
 mgr:trackTimer(function()
  flightActive = false
  rec.cancelFlight = true
  releaseBallFx()
 end)

 sm.wcOnSegmentHit = function(attacker, hitMod)
  if not isAlive(sm) then return end
  if not attacker or attacker:IsNull() then return end
  if attacker.GetTeamNumber and attacker:GetTeamNumber() == sm:GetTeamNumber() then return end
  if attacker.IsIllusion and attacker:IsIllusion() then return end
  local destroyed = mgr.objects:damageObject(objId, 1, attacker, true)
  local obj = mgr.objects:getObject(objId)
  if destroyed or not obj or (obj.segments or 0) <= 0 then
   if rec.forming then
    rec.skipLinger = true
    rec.cancelFlight = true
    flightActive = false
    releaseBallFx()
   end
   local m = sm.FindModifierByName and sm:FindModifierByName("modifier_wc_aa_snowman_hits")
   if hitMod then hitMod._allowKill = true end
   if m then m._allowKill = true end
   if sm.ForceKill then sm:ForceKill(false) end
  else
   if sm.SetHealth then sm:SetHealth(obj.segments) end
  end
 end

 st.snowmen[#st.snowmen + 1] = rec
 Driver.think(mgr, st, DoUniqueString("aa_snowman_arc"), function()
  if not flightActive or rec.cancelFlight or not isAlive(st.boss) or not isAlive(sm) then
   releaseBallFx()
   return nil
  end
  local elapsed = GameRules:GetGameTime() - startedAt
  if elapsed < flightTime then
   local frac = math.max(0, math.min(1, elapsed / math.max(0.05, flightTime)))
   local cur = startPos + (pos - startPos) * frac
   cur.z = cur.z + 4 * frac * (1 - frac) * arcHeight
   if rec.ballFx and ParticleManager then
    ParticleManager:SetParticleControl(rec.ballFx, 0, cur)
    ParticleManager:SetParticleControl(rec.ballFx, 3, cur)
   end
   return AA.CFG.miniBlastTick
  end
  releaseBallFx()
  popImpactFx(AA.ASSETS.snowballImpactFx, pos)
  if sm.RemoveNoDraw then sm:RemoveNoDraw() end
  rec.forming = false
  rec.nextSnowballAt = GameRules:GetGameTime() + AA.CFG.snowballInterval * 0.5
  if ParticleManager then
   local vfx = ParticleManager:CreateParticle(AA.ASSETS.vortexFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(vfx, 0, pos)
   ParticleManager:SetParticleControl(vfx, 5, Vector(AA.CFG.vortexRadius, 0, 0))
   mgr:trackParticle(vfx)
   rec.fx = vfx
  end
  rec.vortexId = vid
  mgr.objects:registerHazard({
   id = vid,
   kind = "aa_ice_vortex",
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = AA.CFG.vortexRadius,
   severity = 2,
  })
  applyVortexSlowInRadius(mgr, st, pos)
  return nil
 end, AA.CFG.miniBlastTick)

 Trace.log("boss", 2, "AA_SNOWMAN", vid)
 return true
end

-- Fires a single non-homing Mini Ice Blast toward the ground position where targetUnit stood at firing time.
-- Cycles step 1 -> 2 -> 3 -> 4 -> 5 -> 1 (radii 130, 160, 190, 220, 250; strict cap at 250).
function AA.fireMiniIceBlast(mgr, st, targetUnit, opts)
 if not st or not isAlive(st.boss) then return false end
 local rawPos = (opts and opts.targetPos) or (targetUnit and not targetUnit:IsNull() and targetUnit:GetAbsOrigin())
 if not rawPos then return false end
 local targetPos = clampToCourt(mgr, rawPos)
 local startPos = st.boss:GetAbsOrigin() + Vector(0, 0, 96)
 local endPos = Vector(targetPos.x, targetPos.y, targetPos.z + 48)

 local step
 if opts and opts.step then
  step = math.max(1, math.min(AA.CFG.miniBlastMaxSteps, math.floor(tonumber(opts.step) or 1)))
 else
  step = math.max(1, math.min(AA.CFG.miniBlastMaxSteps, math.floor(tonumber(st.miniBlastStep) or 1)))
 end
 st.miniBlastStep = (step % AA.CFG.miniBlastMaxSteps) + 1

 local windup = AA.CFG.miniBlastWindup
 local radius = AA.getMiniBlastStepRadius(step)
 local damage = AA.getMiniBlastStepDamage(step)
 local startedAt = GameRules:GetGameTime()
 st.blastHazardIds = st.blastHazardIds or {}
 st.activeBlasts = st.activeBlasts or {}
 local seriesId = (opts and opts.seriesId) or 0
 local shotIdx = (opts and opts.shotIdx) or step
 local hid = DoUniqueString("aa_blast_" .. tostring(seriesId) .. "_" .. tostring(shotIdx) .. "_" .. math.floor(startedAt * 10))
 st.blastHazardIds[hid] = true

 if st.boss.FaceTowards then st.boss:FaceTowards(targetPos) end
 if not (opts and opts.suppressGesture) and st.boss.StartGesture then
  st.boss:StartGesture((opts and opts.gesture) or ACT_DOTA_ATTACK)
 end

 mgr.objects:registerHazard({
  id = hid,
  kind = "aa_mini_ice_blast",
  shape = "circle",
  pos = { x = targetPos.x, y = targetPos.y, z = targetPos.z },
  radius = radius,
  telegraph = true,
  severity = 3,
  expiresAt = startedAt + windup,
 })

 local teleFx = nil
 local projFx = nil
 if ParticleManager then
  local launchFx = ParticleManager:CreateParticle(AA.ASSETS.blastLaunchFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(launchFx, 0, startPos)
  ParticleManager:SetParticleControl(launchFx, 1, targetPos)
  ParticleManager:ReleaseParticleIndex(launchFx)

  teleFx = ParticleManager:CreateParticle(AA.ASSETS.blastMarkerFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(teleFx, 0, targetPos)
  ParticleManager:SetParticleControl(teleFx, 1, Vector(radius, 1, 1))
  mgr:trackParticle(teleFx)

  local delta = endPos - startPos
  local speed = math.max(200, delta:Length() / math.max(0.1, windup))
  local vel = delta:Normalized() * speed
  local scale = 0.6 + step * 0.16
  projFx = ParticleManager:CreateParticle(AA.ASSETS.blastProjFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(projFx, 0, startPos)
  ParticleManager:SetParticleControl(projFx, 1, vel)
  ParticleManager:SetParticleControl(projFx, 2, Vector(scale, 0, 0))
  ParticleManager:SetParticleControl(projFx, 3, startPos)
  ParticleManager:SetParticleControl(projFx, 5, Vector(windup, 0, 0))
  mgr:trackParticle(projFx)
 end

 local fxReleased = false
 local shotActive = true
 local function releaseCastFx()
  if fxReleased then return end
  fxReleased = true
  if teleFx then
   mgr:releaseParticle(teleFx)
   teleFx = nil
  end
  if projFx then
   mgr:releaseParticle(projFx)
   projFx = nil
  end
 end
 local function clearShotHazard(reason)
  if st.blastHazardIds then st.blastHazardIds[hid] = nil end
  if mgr and mgr.objects then mgr.objects:removeHazard(hid, reason or "aa_blast_ended") end
 end
 local function cancelShot(reason)
  if not shotActive and fxReleased then return end
  shotActive = false
  if st.activeBlasts then st.activeBlasts[hid] = nil end
  releaseCastFx()
  clearShotHazard(reason or "aa_blast_aborted")
 end
 st.activeBlasts[hid] = { cancel = cancelShot }
 mgr:trackTimer(function()
  cancelShot("aa_blast_aborted")
 end)

 Driver.think(mgr, st, DoUniqueString("aa_blast_tick"), function()
  local parentActive = not (opts and opts.activeCheck) or opts.activeCheck()
  if not parentActive or not shotActive or not isAlive(st.boss) then
   cancelShot("aa_blast_cancelled")
   return nil
  end
  local elapsed = GameRules:GetGameTime() - startedAt
  if elapsed < windup then
   local frac = math.max(0, math.min(1, elapsed / math.max(0.05, windup)))
   local cur = startPos + (endPos - startPos) * frac
   if projFx and ParticleManager then
    ParticleManager:SetParticleControl(projFx, 0, cur)
    ParticleManager:SetParticleControl(projFx, 3, cur)
   end
   return AA.CFG.miniBlastTick
  end
  shotActive = false
  if st.activeBlasts then st.activeBlasts[hid] = nil end
  releaseCastFx()
  clearShotHazard("aa_blast_impact")
  popImpactFx(AA.ASSETS.blastFx, targetPos)
  if EmitSoundOnLocationWithCaster then
   EmitSoundOnLocationWithCaster(targetPos, AA.ASSETS.soundBlast, st.boss)
  elseif st.boss.EmitSound then
   st.boss:EmitSound(AA.ASSETS.soundBlast)
  end
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) and (h:GetAbsOrigin() - targetPos):Length2D() <= radius then
    -- Strictly NO shatter instant-kill threshold per R6 §2.4.4!
    Driver.damage({ victim = h, attacker = st.boss, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL })
    if isAlive(h) then
     if h.AddNewModifier then
      local nh = h:AddNewModifier(st.boss, nil, "modifier_wc_aa_no_heal", { duration = AA.CFG.noHealDuration })
      if nh and nh.SetDuration then nh:SetDuration(AA.CFG.noHealDuration, true) end
     end
     AA.addBoneChill(st.boss, h, AA.CFG.boneChillStacksPerHit)
    end
   end
  end
  return nil
 end, AA.CFG.miniBlastTick)
 return true, step, radius, damage
end

function AA.castMiniIceBlasts(mgr, st, countOverride)
 if not st or not isAlive(st.boss) then return false end
 local hpPct = st.boss:GetHealthPercent()
 local bState = mgr and mgr.bosses and mgr.bosses:getBoss("ancient_apparition")
 local count = countOverride or AA.miniBlastCountForHp(hpPct)
 if not countOverride and bState and bState.phase then
  local pCfg = AA.getPhaseConfig(bState.phase)
  count = math.max(pCfg.minBlasts, math.min(pCfg.maxBlasts, count))
 end
 count = math.max(1, math.min(AA.CFG.miniBlastMaxSteps, math.floor(tonumber(count) or 1)))
 local aliveNow = false
 for _, h in pairs(mgr.team or {}) do
  if isAlive(h) then aliveNow = true break end
 end
 if not aliveNow then return false end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_4) end
 st.blastHazardIds = st.blastHazardIds or {}
 st.activeBlasts = st.activeBlasts or {}
 st.blastSeq = (st.blastSeq or 0) + 1
 local seriesId = st.blastSeq
 local seriesKey = "series_" .. tostring(seriesId)
 local active = true
 local function isSeriesActive() return active end
 st.activeBlasts[seriesKey] = { cancel = function() active = false end }
 mgr:trackTimer(function()
  active = false
  if st.activeBlasts then st.activeBlasts[seriesKey] = nil end
 end)

 local function launchShot(i)
  if not active or not isAlive(st.boss) then return end
  local heroes = {}
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) then heroes[#heroes + 1] = h end
  end
  if #heroes == 0 then return end
  local targetH = heroes[((i - 1) % #heroes) + 1]
  AA.fireMiniIceBlast(mgr, st, targetH, {
   step = i,
   seriesId = seriesId,
   shotIdx = i,
   suppressGesture = true,
   activeCheck = isSeriesActive,
  })
 end

 -- Sequential escalating 1..5 series (KB §2.4.4 / Pkg5 §9): shot 1 launches immediately, shots 2..N stagger cleanly.
 launchShot(1)
 for i = 2, count do
  local shotIdx = i
  local delay = (shotIdx - 1) * AA.CFG.miniBlastStagger
  Driver.think(mgr, st, DoUniqueString("aa_blast_launch"), function()
   launchShot(shotIdx)
   return nil
  end, delay)
 end
 Trace.log("boss", 2, "AA_MINI_BLASTS", "count=" .. count, "stagger=" .. AA.CFG.miniBlastStagger)
 return true
end

function AA.precache(ctx)
 PrecacheUnitByNameSync(AA.CFG.unitName, ctx)
 PrecacheUnitByNameSync(AA.CFG.snowmanUnitName, ctx)
 PrecacheResource("particle", AA.ASSETS.vortexFx, ctx)
 PrecacheResource("particle", AA.ASSETS.blastFx, ctx)
 PrecacheResource("particle", AA.ASSETS.blastProjFx, ctx)
 PrecacheResource("particle", AA.ASSETS.blastLaunchFx, ctx)
 PrecacheResource("particle", AA.ASSETS.blastMarkerFx, ctx)
 PrecacheResource("particle", AA.ASSETS.snowballFx, ctx)
 PrecacheResource("particle", AA.ASSETS.snowballImpactFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_ancient_apparition.vsndevts", ctx)
end

function AA.init()
 if LinkLuaModifier then
  LinkLuaModifier("modifier_wc_aa_vortex_slow", "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
  LinkLuaModifier("modifier_wc_aa_boss_disarm", "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
 end
 Registry.register({
  id = "boss_ancient_apparition",
  title = "Древний Призрак (Ancient Apparition)",
  kind = "boss",
  duration = AA.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local prof = ArenaCfg.active()
   local spawnPos = clampToCourt(mgr, c + Vector(0, prof.bossSpawns.defaultOffsetY or 650, 0))
   local boss = CreateUnitByName(AA.CFG.unitName, spawnPos, true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "ancient_apparition"
   boss.wcCategory = "boss"
   BossImmunity.apply(boss)
   -- Disable ordinary right-click auto-attacks so every basic attack is a non-homing Mini Ice Blast.
   if boss.AddNewModifier then
    boss:AddNewModifier(boss, nil, "modifier_wc_aa_boss_disarm", {})
   end
   mgr:trackEntity(boss, "boss_aa")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local now = GameRules:GetGameTime()
   encState.aaState = {
    boss = boss,
    snowmen = {},
    blastHazardIds = {},
    activeBlasts = {},
    blastSeq = 0,
    miniBlastStep = 1,
    lastPhase = "phase_1",
    nextBasicBlastAt = now + AA.CFG.miniBlastAttackInterval,
    nextActionAt = now + 2.5,
    nextVortexTick = now + 0.5,
   }
   Driver.register(mgr, {
    id = "ancient_apparition",
    kind = "ancient_apparition",
    entity = boss,
    phases = {
     { id = "phase_1", minHpPct = 60 },
     { id = "phase_2", minHpPct = 25 },
     { id = "phase_3", minHpPct = 0 },
    },
    patterns = {
     { id = "snowman_vortex", cooldown = AA.PHASE_CFG.phase_1.vortexCooldown, priority = 1.8 },
     { id = "mini_ice_blast", cooldown = AA.PHASE_CFG.phase_1.blastCooldown, priority = 1.7, major = true, prefersRanged = true },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.aaState
   if not st then return end
   if not isAlive(st.boss) then
    clearAllBlasts(mgr, st, "aa_boss_died")
    cleanupSnowmen(mgr, st, "aa_boss_died")
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState = mgr.bosses:getBoss("ancient_apparition")
   local targets = Driver.tick(mgr, bState, world, now)
   local pCfg = AA.getPhaseConfig(bState and bState.phase)
   if bState and bState.phase ~= st.lastPhase then
    st.lastPhase = bState.phase
    if bState.patterns then
     if bState.patterns.mini_ice_blast then bState.patterns.mini_ice_blast.cooldown = pCfg.blastCooldown end
     if bState.patterns.snowman_vortex then bState.patterns.snowman_vortex.cooldown = pCfg.vortexCooldown end
    end
   end
   -- Periodic non-homing Mini Ice Blast replacing AA's basic auto-attack (130->160->190->220->250->130)
   if targets and now >= (st.nextBasicBlastAt or 0) then
    local bPos = st.boss:GetAbsOrigin()
    local nearestHero, bestHeroDist = nil, AA.CFG.miniBlastRange + 1
    for _, h in pairs(mgr.team or {}) do
     if isAlive(h) then
      local d = (h:GetAbsOrigin() - bPos):Length2D()
      if d <= AA.CFG.miniBlastRange and d < bestHeroDist then
       bestHeroDist = d
       nearestHero = h
      end
     end
    end
    if nearestHero then
     st.nextBasicBlastAt = now + AA.CFG.miniBlastAttackInterval
     AA.fireMiniIceBlast(mgr, st, nearestHero, { gesture = ACT_DOTA_ATTACK })
    end
   end
   -- Snowman periodic snowball attacks (KB §2.4.4)
   for _, rec in ipairs(st.snowmen) do
    if not rec.forming and isAlive(rec.unit) and now >= (rec.nextSnowballAt or 0) then
     local nearest, bestDist = nil, AA.CFG.snowballRange + 1
     local sPos = rec.unit:GetAbsOrigin()
     for _, h in pairs(mgr.team or {}) do
      if isAlive(h) then
       local d = (h:GetAbsOrigin() - sPos):Length2D()
       if d <= AA.CFG.snowballRange and d < bestDist then
        bestDist = d
        nearest = h
       end
      end
     end
     if nearest then
      rec.nextSnowballAt = now + AA.CFG.snowballInterval
      AA.fireSnowmanSnowball(mgr, st, rec, nearest)
     end
    end
   end
   -- Tick Ice Vortices, apply -20% MS debuff, & enforce 2.0s linger after Snowman death
   if now >= st.nextVortexTick then
    st.nextVortexTick = now + 0.5
    for i = #st.snowmen, 1, -1 do
     local rec = st.snowmen[i]
     local alive = isAlive(rec.unit)
     if not alive and not rec.deadAt then
      rec.deadAt = now
      rec.cancelFlight = true
      if rec.ballFx then
       mgr:releaseParticle(rec.ballFx)
       rec.ballFx = nil
      end
      if rec.forming then
       rec.skipLinger = true
       rec.forming = false
      end
     end
     if rec.skipLinger and not alive then
      removeSnowmanRecord(mgr, rec, "snowman_killed_forming")
      table.remove(st.snowmen, i)
     elseif rec.deadAt and now - rec.deadAt >= AA.CFG.vortexLinger then
      removeSnowmanRecord(mgr, rec, "vortex_linger_ended")
      table.remove(st.snowmen, i)
     elseif not rec.forming then
      for _, h in pairs(mgr.team or {}) do
       if isAlive(h) and (h:GetAbsOrigin() - rec.pos):Length2D() <= AA.CFG.vortexRadius then
        Driver.damage({ victim = h, attacker = st.boss, damage = AA.CFG.vortexSlowDamage * 0.5, damage_type = DAMAGE_TYPE_MAGICAL })
        if h.AddNewModifier then
         h:AddNewModifier(st.boss, nil, "modifier_wc_aa_vortex_slow", { duration = AA.CFG.vortexSlowDuration })
        end
        AA.addBoneChill(st.boss, h, 2)
       end
      end
     end
    end
   end
   if not targets or now < st.nextActionAt then return end
   local patId, hint = Driver.choose(mgr, bState, world, now, targets)
   if not patId then return end
   st.nextActionAt = now + pCfg.actionInterval
   Driver.issue(mgr, bState, patId, hint.target, function()
    if patId == "snowman_vortex" then
     local p = hint and hint.pos and Vector(hint.pos.x, hint.pos.y, hint.pos.z) or nil
     return AA.spawnSnowmanVortex(mgr, st, p)
    elseif patId == "mini_ice_blast" then
     return AA.castMiniIceBlasts(mgr, st)
    end
   end)
  end,
  onCleanup = function(mgr, encState)
   clearAllBlasts(mgr, encState.aaState, "aa_encounter_cleanup")
   cleanupSnowmen(mgr, encState.aaState, "aa_encounter_cleanup")
   encState.aaState = nil
  end,
 })
end

return AA
