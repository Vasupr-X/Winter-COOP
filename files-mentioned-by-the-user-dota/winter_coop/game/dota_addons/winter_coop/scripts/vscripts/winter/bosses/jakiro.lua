local Driver = require("winter.bosses.cast_driver")
-- R6 §2.4.5 Boss: Jakiro
-- Single entity with two independent head controllers (Fire Head: Liquid Fire projectile -> reduced Macropyre trail,
-- Ice Head: Liquid Frost projectile -> reduced Ice Path trail), full-line Macropyre & Ice Path casts,
-- and continuous sweeping Dual Breath cone with arc windup telegraph.
-- Explicitly NO separate HP bars, NO steam explosions, NO fire/ice neutralization (KB §2.4.5).
local ArenaCfg = require("winter.arena_cfg")
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")
local BossImmunity = require("winter.boss_immunity")

local Jakiro = {}

Jakiro.CFG = {
 unitName = "npc_winter_jakiro_boss",
 duration = 300,
 -- Full signature line trails
 macropyreSegments = 7, -- progressive trail segments [П]
 macropyreStepDist = 210,
 macropyreStepDelay = 0.22,
 macropyreRadius = 185,
 macropyreWindup = 0.55, -- readable telegraph before burn starts [П]
 macropyreDuration = 7.5,
 macropyreDps = 130,
 icePathSegments = 7, -- progressive ice trail [П]
 icePathStepDist = 200,
 icePathStepDelay = 0.20,
 icePathWindup = 0.65,
 icePathRadius = 165,
 icePathDuration = 4.5,
 icePathStun = 1.8,
 icePathDamage = 135,
 -- Independent Fire Head: Liquid Fire projectile laying 1.5s Macropyre segments (Dec 28 §3.5)
 liquidFireSpeed = 900,
 liquidFireRange = 1100,
 liquidFireStepDt = 0.05,
 liquidFireSegmentStep = 175,
 liquidFireRadius = 115,
 liquidFireDuration = 1.5, -- [У] Dec 28 §3.5: 1.5s fire trail (was 3.5s)
 liquidFireTrailDps = 85,
 liquidFireImpactRadius = 175,
 liquidFireImpactDamage = 65,
 liquidFireBurnDps = 30,
 liquidFireAsSlow = -40,
 liquidFireDebuffDur = 4.0,
 liquidFireCd = 3.2,
 -- Independent Ice Head: Liquid Frost projectile laying 1.5s slowing Invoker Ice Wall (NO STUN per Dec 28 §3.5!)
 liquidFrostSpeed = 850,
 liquidFrostRange = 1100,
 liquidFrostStepDt = 0.05,
 liquidFrostSegmentStep = 175,
 liquidFrostRadius = 110,
 liquidFrostDuration = 1.5, -- [У] Dec 28 §3.5: 1.5s ice trail (was 2.8s)
 liquidFrostStun = 0, -- [И] Ice Path stun on basic attack is EXCLUDED
 liquidFrostDamage = 0, -- slow-wall ticks deal iceWallDps instead of stun burst
 iceWallDps = 45, -- [TRIAL_PARAM] slowing Ice Wall periodic damage
 iceWallMsSlow = -35, -- [TRIAL_PARAM] Invoker Ice Wall movement slow
 iceWallSlowDur = 1.5, -- [TRIAL_PARAM]
 liquidFrostImpactRadius = 175,
 liquidFrostImpactDamage = 65,
 liquidFrostMsSlow = -25,
 liquidFrostDebuffDur = 4.0,
 liquidFrostCd = 3.6,
 -- Sequential alternating head shot cadence (Dec 28 §3.5: slower readable Fire -> Ice -> Fire -> Ice)
 headAttackInterval = 2.0, -- [TRIAL_PARAM] within 1.8s-2.2s
 -- Circular Icarus Dive Ring + Center 360 deg Dual Breath (Dec 28 §3.5)
 ringDuration = 10.0, -- [У] ring persists 10s once formed
 ringGapAfterExpire = 5.0, -- [У] 5s gap AFTER previous ring disappears
 ringDiveDuration = 1.6, -- [TRIAL_PARAM] circular flight time around hero cluster
 ringSegments = 12, -- [TRIAL_PARAM] segments forming full 360 deg ring
 ringRadiusMin = 380, -- [TRIAL_PARAM]
 ringRadiusMax = 680, -- [TRIAL_PARAM]
 ringPadding = 160, -- [TRIAL_PARAM] margin outside farthest enclosed hero
 ringTrailRadius = 150, -- [TRIAL_PARAM]
 ringCenterMoveTime = 0.65, -- [TRIAL_PARAM] smooth move from ring edge to center
 ringSweepDuration = 4.0, -- [TRIAL_PARAM] ONE full smooth 360 deg sweep
 ringSweepWindup = 0.25, -- [TRIAL_PARAM] brief windup once positioned at center
 ringInitialDelay = 6.5, -- [TRIAL_PARAM]
 -- Continuous sweeping Dual Breath cone
 dualBreathWindup = 0.8, -- arc windup telegraph before sweep starts
 dualBreathDuration = 2.4, -- sweeping cone [П]
 dualBreathArcRad = 2.1, -- ~120 deg sweep [П]
 dualBreathRange = 850,
 dualBreathSpeed = 1050, -- Valve jakiro_dual_breath speed from KV (C_INIT_VelocityFromCP on CP1)
 dualBreathConeHalfDeg = 14, -- tightened cone matching visible beam width (~28 deg full cone)
 dualBreathDps = 150,
 dualBreathBurnDps = 35,
 dualBreathBurnDur = 3.0,
 dualBreathSlowDur = 3.0,
 dualBreathSlowPct = -25,
 -- Scheduling
 fireHeadCd = 7.5,
 iceHeadCd = 8.5,
 sweepCd = 13.0,
 trailTickInterval = 0.35,
}

Jakiro.ASSETS = {
 macroFx = "particles/units/heroes/hero_jakiro/jakiro_macropyre.vpcf",
 iceFx = "particles/units/heroes/hero_jakiro/jakiro_ice_path_b.vpcf",
 -- [UNVERIFIED_L3] particles/units/heroes/hero_invoker/invoker_ice_wall.vpcf is absent from local filter_manifest.json;
 -- fallback to verified ancient_ice_vortex.vpcf so slowing Ice Wall stays visually distinct from stunning Ice Path!
 iceWallFx = "particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex.vpcf",
 -- [UNVERIFIED_L3] phoenix_icarus_dive.vpcf is absent from local filter_manifest.json; dive draws verified macroFx/iceFx progressively.
 breathFx = "particles/units/heroes/hero_jakiro/jakiro_dual_breath_fire.vpcf",
 breathIceFx = "particles/units/heroes/hero_jakiro/jakiro_dual_breath_ice.vpcf",
 telegraphFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 liquidFireProjFx = "particles/units/heroes/hero_jakiro/jakiro_base_attack_fire.vpcf", -- path verified in patch-7052 vpk_paths.txt; CP layout not in vpcf_raw_meta_s2v.json (confirm in L3)
 liquidFireImpactFx = "particles/units/heroes/hero_jakiro/jakiro_liquid_fire_explosion.vpcf", -- verified in patch-7052 vpk_paths.txt & vpcf_raw_meta_s2v.json (CP 0,1)
 liquidFrostProjFx = "particles/units/heroes/hero_jakiro/jakiro_liquid_ice_projectile_attack.vpcf", -- verified in patch-7052 vpk_paths.txt & vpcf_raw_meta_s2v.json (CP1=C_OP_AttractToControlPoint, CPs 1,2,3,9)
 soundMacro = "Hero_Jakiro.Macropyre.Cast",
 soundIce = "Hero_Jakiro.IcePath.Cast",
 soundBreath = "Hero_Jakiro.DualBreath.Cast",
 soundLiquidFire = "Hero_Jakiro.LiquidFire", -- unverified in local catalog; confirm in L3 VPK check
 soundLiquidFrost = "Hero_Jakiro.LiquidFrost", -- unverified in local catalog; confirm in L3 VPK check
}

local FROZEN_VFX = "particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf"

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function groundPos(pos)
 if GetGroundPosition and pos then
  return GetGroundPosition(pos, nil)
 end
 return pos
end

local function stopJakiroSounds(boss)
 if not boss or boss:IsNull() then return end
 for _, snd in ipairs({
  Jakiro.ASSETS.soundMacro,
  Jakiro.ASSETS.soundIce,
  Jakiro.ASSETS.soundBreath,
  Jakiro.ASSETS.soundLiquidFire,
  Jakiro.ASSETS.soundLiquidFrost,
 }) do
  if boss.StopSound then pcall(function() boss:StopSound(snd) end) end
  if StopSoundOn then pcall(StopSoundOn, snd, boss) end
 end
end

local function getHeadOrigin(unit, attachName, sideOffset)
 local origin = unit:GetAbsOrigin()
 if unit.ScriptLookupAttachment and unit.GetAttachmentOrigin then
  local idx = unit:ScriptLookupAttachment(attachName)
  if idx and idx > 0 then
   local pt = unit:GetAttachmentOrigin(idx)
   if pt then return pt end
  end
 end
 return origin + Vector(0, 0, 110) + sideOffset
end

local function collectTargets(mgr)
 local out = {}
 local seen = {}
 local function add(u)
  if isAlive(u) and not seen[u] then
   seen[u] = true
   out[#out + 1] = u
  end
 end
 for _, h in pairs((mgr and mgr.team) or {}) do add(h) end
 local allies = mgr and mgr.arena and mgr.arena.combatAllies
 if allies then
  for _, a in ipairs(allies) do add(a) end
 end
 return out
end

local function releaseFx(mgr, st, fx)
 if not fx then return end
 if st and st.effects then st.effects[fx] = nil end
 if mgr and mgr.releaseParticle then mgr:releaseParticle(fx) end
end

local function dualBreathVel(startPos, endPos, speed)
 local d = endPos - startPos
 d.z = 0
 local dir = d:Length2D() > 1 and d:Normalized() or Vector(1, 0, 0)
 return dir * speed
end

-- Patch-7052 jakiro_dual_breath_fire (CP1) & _ice (CP1,2,6) bind CP1 = C_INIT_VelocityFromCP (velocity, NOT destination).
local function breathBeamFx(mgr, st, asset, startPos, endPos, speed, duration, setCp2, explicitVel)
 if not ParticleManager then return nil end
 local fx = ParticleManager:CreateParticle(asset, PATTACH_WORLDORIGIN, nil)
 st.effects = st.effects or {}
 st.effects[fx] = duration and (GameRules:GetGameTime() + duration) or math.huge
 ParticleManager:SetParticleControl(fx, 0, startPos)
 ParticleManager:SetParticleControl(fx, 1, explicitVel or dualBreathVel(startPos, endPos, speed))
 if setCp2 and duration then
  -- Note (L3): jakiro_dual_breath_ice.vpcf binds CP2 = C_INIT_InitFloat; confirm scalar meaning in Particle Editor.
  ParticleManager:SetParticleControl(fx, 2, Vector(duration, 0, 0))
 end
 if mgr and mgr.trackParticle then mgr:trackParticle(fx) end
 return fx
end

local function trailFx(mgr, st, asset, startPos, endPos, duration)
 if not ParticleManager then return nil end
 local fx = ParticleManager:CreateParticle(asset, PATTACH_WORLDORIGIN, nil)
 st.effects = st.effects or {}
 st.effects[fx] = duration and (GameRules:GetGameTime() + duration) or math.huge
 ParticleManager:SetParticleControl(fx, 0, startPos)
 ParticleManager:SetParticleControl(fx, 1, endPos)
 if duration then
  ParticleManager:SetParticleControl(fx, 2, Vector(duration, 0, 0))
 end
 if mgr and mgr.trackParticle then mgr:trackParticle(fx) end
 return fx
end

local function expire(mgr, st, now)
 if not st or not st.effects then return end
 local due = {}
 for fx, deadline in pairs(st.effects) do
  if now >= deadline then due[#due + 1] = fx end
 end
 for i = 1, #due do
  releaseFx(mgr, st, due[i])
 end
end

local function trackCast(st, kind, cancelFn)
 st.activeCasts = st.activeCasts or {}
 local rec = { kind = kind, cancel = cancelFn, done = false }
 st.activeCasts[#st.activeCasts + 1] = rec
 return rec
end

local function finishCast(st, rec)
 if not rec then return end
 rec.done = true
 if st and st.activeCasts then
  for i = #st.activeCasts, 1, -1 do
   if st.activeCasts[i] == rec or st.activeCasts[i].done then
    table.remove(st.activeCasts, i)
   end
  end
 end
end

local function cancelCastsByKind(st, kind, reason)
 if not st or not st.activeCasts then return end
 local list = {}
 for i = #st.activeCasts, 1, -1 do
  local rec = st.activeCasts[i]
  if not kind or rec.kind == kind then
   list[#list + 1] = rec
   table.remove(st.activeCasts, i)
  end
 end
 for i = 1, #list do
  local rec = list[i]
  if not rec.done and rec.cancel then
   rec.done = true
   pcall(rec.cancel, reason or "cancelled")
  end
 end
end

local function clearTrailsAndHazards(mgr, st, reason)
 if not st then return end
 cancelCastsByKind(st, nil, reason or "jakiro_cleanup")
 expire(mgr, st, math.huge)
 if mgr and mgr.objects and st.hazardIds then
  for hid in pairs(st.hazardIds) do
   mgr.objects:removeHazard(hid, reason or "jakiro_cleanup")
  end
 end
 st.hazardIds = {}
 st.trails = {}
 st.sweeping = false
 st.diveActive = false
 if st.boss and not st.boss:IsNull() then
  st.boss.wcBusy = false
  if st.boss.RemoveModifierByName then st.boss:RemoveModifierByName("modifier_wc_jakiro_dive_flight") end
 end
end

local function makeTelegraphFx(mgr, pos, radius)
 if not ParticleManager then return nil end
 local fx = ParticleManager:CreateParticle(Jakiro.ASSETS.telegraphFx, PATTACH_WORLDORIGIN, nil)
 ParticleManager:SetParticleControl(fx, 0, pos)
 ParticleManager:SetParticleControl(fx, 1, Vector(radius, 1, 1))
 if mgr and mgr.trackParticle then mgr:trackParticle(fx) end
 return fx
end

local function nextHazardId(st, prefix, seg, now)
 st.hazardSeq = (st.hazardSeq or 0) + 1
 return prefix .. "_" .. st.hazardSeq .. "_" .. seg .. "_" .. math.floor(now * 10)
end

local function addTrailSegment(mgr, st, spec)
 local now = GameRules:GetGameTime()
 local hid = nextHazardId(st, spec.hazardPrefix, spec.seg, now)
 st.hazardIds = st.hazardIds or {}
 st.hazardIds[hid] = true
 mgr.objects:registerHazard({
  id = hid,
  kind = spec.hazardKind,
  shape = "circle",
  pos = { x = spec.pos.x, y = spec.pos.y, z = spec.pos.z },
  radius = spec.radius,
  telegraph = false,
  severity = spec.severity,
  expiresAt = now + spec.duration,
 })
 st.trails[#st.trails + 1] = {
  kind = spec.trailKind,
  castId = spec.castId,
  hid = hid,
  pos = spec.pos,
  radius = spec.radius,
  armedAt = now,
  expiresAt = now + spec.duration,
  dps = spec.dps,
  stun = spec.stun,
  damage = spec.damage,
  frozen = spec.trailKind == "ice" and (spec.frozenSet or {}) or nil,
 }
 local half = spec.dir * (spec.stepDist * 0.5)
 trailFx(mgr, st, spec.fx, spec.pos - half, spec.pos + half, spec.duration)
end

-- Selects independent targets for Fire Head and Ice Head (KB §2.4.5):
-- prefers distinct alive targets whenever >=2 targets are available.
function Jakiro.pickHeadTargets(targets)
 if not targets or #targets == 0 then return nil, nil end
 local fireT = targets[1]
 local iceT = (#targets >= 2) and targets[2] or targets[1]
 return fireT, iceT
end

local function castPathTrail(mgr, st, targetPos, cfg)
 if not st or not isAlive(st.boss) then return false end
 local origin = st.boss:GetAbsOrigin()
 local dir = targetPos and (Vector(targetPos.x, targetPos.y, origin.z) - origin) or st.boss:GetForwardVector()
 dir.z = 0
 dir = dir:Length2D() > 1 and dir:Normalized() or cfg.defaultDir
 if st.boss.FaceTowards then st.boss:FaceTowards(origin + dir * cfg.stepDist) end
 if st.boss.StartGesture then st.boss:StartGesture(cfg.gesture) end
 st.hazardIds = st.hazardIds or {}
 st.castSeq = (st.castSeq or 0) + 1
 local castId = cfg.trailKind .. "_line_" .. st.castSeq
 -- Per-cast frozen set shared across ALL segments of this Ice Path so seams never double-stun/double-damage!
 local sharedFrozen = (cfg.trailKind == "ice") and {} or nil
 local now0 = GameRules:GetGameTime()
 local teleFxBySeg = {}
 local teleHidBySeg = {}
 local positions = {}
 local center = (mgr and mgr.arena and mgr.arena.center) or Vector(0, 0, 0)
 local lim = ArenaCfg.courtLimit()
 local function addSegmentTelegraph(i, pos)
  positions[i] = pos
  local teleHid = nextHazardId(st, cfg.hazardPrefix .. "_tele", i, now0)
  teleHidBySeg[i] = teleHid
  st.hazardIds[teleHid] = true
  mgr.objects:registerHazard({
   id = teleHid,
   kind = cfg.hazardKind,
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = cfg.radius,
   telegraph = true,
   severity = cfg.severity,
   expiresAt = now0 + cfg.windup + (i - 1) * cfg.stepDelay,
  })
  teleFxBySeg[i] = makeTelegraphFx(mgr, pos, cfg.radius)
 end
 for i = 1, cfg.segments do
  local pos = groundPos(origin + dir * (i * cfg.stepDist))
  if math.abs(pos.x - center.x) > lim or math.abs(pos.y - center.y) > lim then
   break
  end
  addSegmentTelegraph(i, pos)
 end
 if #positions == 0 then
  addSegmentTelegraph(1, groundPos(ArenaCfg.clampPointToCourt(center, origin + dir * cfg.stepDist)))
 end

 local function clearSegmentTelegraph(idx, reason)
  local tfx = teleFxBySeg[idx]
  if tfx then
   teleFxBySeg[idx] = nil
   if mgr and mgr.releaseParticle then mgr:releaseParticle(tfx) end
  end
  local hid = teleHidBySeg[idx]
  if hid then
   teleHidBySeg[idx] = nil
   if st.hazardIds then st.hazardIds[hid] = nil end
   if mgr and mgr.objects then mgr.objects:removeHazard(hid, reason or "segment_erupted") end
  end
 end

 local function clearAllTelegraphs(reason)
  for i = 1, #positions do
   clearSegmentTelegraph(i, reason)
  end
 end

 local seg = 0
 local active = true
 local castRec
 local function abortCast(reason)
  if not active then return end
  active = false
  clearAllTelegraphs(reason or "aborted")
  finishCast(st, castRec)
 end
 castRec = trackCast(st, cfg.castKind, abortCast)
 mgr:trackTimer(function() abortCast("aborted") end)

 Driver.think(mgr, st, DoUniqueString(cfg.thinkPrefix), function()
  if not active or not isAlive(st.boss) then
   abortCast("boss_died")
   return nil
  end
  seg = seg + 1
  local pos = positions[seg]
  if not pos then
   abortCast("complete")
   return nil
  end
  -- Clear ONLY this segment's telegraph right when this segment erupts!
  clearSegmentTelegraph(seg, "segment_erupted")
  -- Sync eruption audio to segment 1 eruption (not 0.55-0.65s early during windup).
  if seg == 1 and st.boss.EmitSound then
   st.boss:EmitSound(cfg.sound)
  end
  addTrailSegment(mgr, st, {
   hazardPrefix = cfg.hazardPrefix,
   hazardKind = cfg.hazardKind,
   trailKind = cfg.trailKind,
   castId = castId,
   seg = seg,
   pos = pos,
   dir = dir,
   stepDist = cfg.stepDist,
   radius = cfg.radius,
   duration = cfg.duration,
   severity = cfg.severity,
   fx = cfg.fx,
   dps = cfg.dps,
   stun = cfg.stun,
   damage = cfg.damage,
   frozenSet = sharedFrozen,
  })
  if seg < #positions then return cfg.stepDelay end
  active = false
  finishCast(st, castRec)
  return nil
 end, cfg.windup)
 Trace.log("boss", 2, cfg.traceTag, "segments=" .. #positions, "windup=" .. cfg.windup)
 return true
end

function Jakiro.castMacropyreTrail(mgr, st, targetPos)
 return castPathTrail(mgr, st, targetPos, {
  castKind = "macropyre_trail",
  defaultDir = Vector(1, 0, 0),
  gesture = ACT_DOTA_CAST_ABILITY_4,
  sound = Jakiro.ASSETS.soundMacro,
  segments = Jakiro.CFG.macropyreSegments,
  stepDist = Jakiro.CFG.macropyreStepDist,
  stepDelay = Jakiro.CFG.macropyreStepDelay,
  windup = Jakiro.CFG.macropyreWindup,
  radius = Jakiro.CFG.macropyreRadius,
  duration = Jakiro.CFG.macropyreDuration,
  dps = Jakiro.CFG.macropyreDps,
  hazardPrefix = "jakiro_macro",
  hazardKind = "jakiro_macropyre",
  trailKind = "fire",
  severity = 2,
  fx = Jakiro.ASSETS.macroFx,
  thinkPrefix = "jakiro_macro",
  traceTag = "JAKIRO_MACROPYRE",
 })
end

function Jakiro.castIcePathTrail(mgr, st, targetPos)
 return castPathTrail(mgr, st, targetPos, {
  castKind = "ice_path_trail",
  defaultDir = Vector(0, 1, 0),
  gesture = ACT_DOTA_CAST_ABILITY_2,
  sound = Jakiro.ASSETS.soundIce,
  segments = Jakiro.CFG.icePathSegments,
  stepDist = Jakiro.CFG.icePathStepDist,
  stepDelay = Jakiro.CFG.icePathStepDelay,
  windup = Jakiro.CFG.icePathWindup,
  radius = Jakiro.CFG.icePathRadius,
  duration = Jakiro.CFG.icePathDuration,
  stun = Jakiro.CFG.icePathStun,
  damage = Jakiro.CFG.icePathDamage,
  hazardPrefix = "jakiro_ice",
  hazardKind = "jakiro_ice_path",
  trailKind = "ice",
  severity = 3,
  fx = Jakiro.ASSETS.iceFx,
  thinkPrefix = "jakiro_ice",
  traceTag = "JAKIRO_ICE_PATH",
 })
end

-- Shared projectile-laid trail engine for independent Fire Head (Liquid Fire) & Ice Head (Liquid Frost).
-- Fires a visible linear dodgeable projectile from the head's model attachment and progressively spawns
-- reduced Macropyre / Ice Path segments along the real traveled trajectory (KB §2.4.5).
local function castHeadProjectile(mgr, st, targetPos, cfg)
 if not st or not isAlive(st.boss) then return false end
 local origin = st.boss:GetAbsOrigin()
 local rawDir = targetPos and (Vector(targetPos.x, targetPos.y, origin.z) - origin) or st.boss:GetForwardVector()
 rawDir.z = 0
 local targetDist = rawDir:Length2D()
 local dir = targetDist > 1 and rawDir:Normalized() or cfg.defaultDir
 local side = Vector(-dir.y, dir.x, 0) * cfg.sideSign * 28
 local startPos = getHeadOrigin(st.boss, cfg.attachName, side)
 local travelDist = targetDist > 1 and math.min(cfg.range, math.max(cfg.segmentStep, targetDist)) or cfg.range
 local center = (mgr and mgr.arena and mgr.arena.center) or Vector(0, 0, 0)
 local dest = ArenaCfg.clampPointToCourt(center, Vector(origin.x, origin.y, startPos.z) + dir * travelDist)
 dest.z = startPos.z
 local flightVec = Vector(dest.x - startPos.x, dest.y - startPos.y, 0)
 local flightLen = math.max(1, flightVec:Length2D())
 local flightDir = flightVec:Normalized()
 local flightDuration = flightLen / cfg.speed
 if cfg.gesture and st.boss.StartGesture then
  st.boss:StartGesture(cfg.gesture)
 end
 if st.boss.EmitSound then
  st.boss:EmitSound(cfg.sound)
 end

 st.castSeq = (st.castSeq or 0) + 1
 local castId = cfg.trailKind .. "_head_" .. st.castSeq
 local sharedFrozen = (cfg.trailKind == "ice") and {} or nil
 local projFx = nil
 if ParticleManager then
  projFx = ParticleManager:CreateParticle(cfg.projFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(projFx, 0, startPos)
  -- Patch-7052 jakiro_liquid_ice_projectile_attack.vpcf binds CP1 = C_OP_AttractToControlPoint (expects world destination, not velocity).
  -- jakiro_base_attack_fire.vpcf CP layout is not in vpcf_raw_meta_s2v.json; pass destination pending L3 Particle Editor check.
  ParticleManager:SetParticleControl(projFx, 1, dest)
  ParticleManager:SetParticleControl(projFx, 2, Vector(cfg.speed, 0, 0))
  if mgr and mgr.trackParticle then mgr:trackParticle(projFx) end
 end
 local function releaseProj()
  if projFx then
   local fx = projFx
   projFx = nil
   if mgr and mgr.releaseParticle then mgr:releaseParticle(fx) end
  end
 end

 local active = true
 local castRec
 local function abortCast()
  if not active then return end
  active = false
  releaseProj()
  finishCast(st, castRec)
 end
 castRec = trackCast(st, cfg.castKind, abortCast)
 mgr:trackTimer(abortCast)

 local startedAt = GameRules:GetGameTime()
 local nextSegDist = cfg.segmentStep * 0.65
 local segCount = 0

 local function onImpact(hitPos)
  local impactPos = groundPos(hitPos)
  if cfg.impactFx and ParticleManager then
   local fx = ParticleManager:CreateParticle(cfg.impactFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, impactPos)
   ParticleManager:SetParticleControl(fx, 1, Vector(cfg.impactRadius, 1, 1))
   ParticleManager:ReleaseParticleIndex(fx)
  elseif cfg.trailKind == "ice" then
   local half = flightDir * 60
   trailFx(mgr, st, Jakiro.ASSETS.iceFx, impactPos - half, impactPos + half, 1.2)
  end
  if st.boss and not st.boss:IsNull() and st.boss.EmitSound then
   st.boss:EmitSound(cfg.sound)
  end
  for _, h in ipairs(collectTargets(mgr)) do
   if (h:GetAbsOrigin() - impactPos):Length2D() <= cfg.impactRadius then
    Driver.damage({ victim = h, attacker = st.boss, damage = cfg.impactDamage, damage_type = DAMAGE_TYPE_MAGICAL })
    if cfg.debuffName and h.AddNewModifier then
     h:AddNewModifier(st.boss, nil, cfg.debuffName, cfg.debuffKv)
    end
   end
  end
 end

 Driver.think(mgr, st, DoUniqueString(cfg.thinkPrefix), function()
  if not active or not isAlive(st.boss) then
   abortCast()
   return nil
  end
  local now = GameRules:GetGameTime()
  local elapsed = now - startedAt
  local frac = math.min(1, elapsed / math.max(0.05, flightDuration))
  local traveled = flightLen * frac
  local curPos = Vector(
   startPos.x + flightDir.x * traveled,
   startPos.y + flightDir.y * traveled,
   startPos.z
  )
  if projFx and ParticleManager then
   ParticleManager:SetParticleControl(projFx, 0, curPos)
  end
  -- Progressively lay reduced Macropyre / Ice Path segments along real traveled path!
  while traveled >= nextSegDist do
   segCount = segCount + 1
   local segPos = groundPos(Vector(
    startPos.x + flightDir.x * nextSegDist,
    startPos.y + flightDir.y * nextSegDist,
    startPos.z
   ))
   addTrailSegment(mgr, st, {
    hazardPrefix = cfg.hazardPrefix,
    hazardKind = cfg.hazardKind,
    trailKind = cfg.trailKind,
    castId = castId,
    seg = segCount,
    pos = segPos,
    dir = flightDir,
    stepDist = cfg.segmentStep,
    radius = cfg.radius,
    duration = cfg.duration,
    severity = cfg.severity,
    fx = cfg.trailFx,
    dps = cfg.dps,
    stun = cfg.stun,
    damage = cfg.damage,
    frozenSet = sharedFrozen,
   })
   nextSegDist = nextSegDist + cfg.segmentStep
  end
  if frac >= 1 then
   releaseProj()
   onImpact(dest)
   active = false
   finishCast(st, castRec)
   return nil
  end
  return cfg.stepDt
 end, cfg.stepDt)

 Trace.log("boss", 2, cfg.traceTag, "dist=" .. math.floor(flightLen), "dur=" .. string.format("%.2f", flightDuration))
 return true
end

function Jakiro.castLiquidFire(mgr, st, targetPos)
 return castHeadProjectile(mgr, st, targetPos, {
  castKind = "liquid_fire",
  attachName = "attach_attack1",
  sideSign = 1,
  defaultDir = Vector(1, 0, 0),
  gesture = ACT_DOTA_CAST_ABILITY_3 or ACT_DOTA_ATTACK,
  sound = Jakiro.ASSETS.soundLiquidFire,
  projFx = Jakiro.ASSETS.liquidFireProjFx,
  impactFx = Jakiro.ASSETS.liquidFireImpactFx,
  trailFx = Jakiro.ASSETS.macroFx,
  speed = Jakiro.CFG.liquidFireSpeed,
  range = Jakiro.CFG.liquidFireRange,
  stepDt = Jakiro.CFG.liquidFireStepDt,
  segmentStep = Jakiro.CFG.liquidFireSegmentStep,
  radius = Jakiro.CFG.liquidFireRadius,
  duration = Jakiro.CFG.liquidFireDuration,
  dps = Jakiro.CFG.liquidFireTrailDps,
  impactRadius = Jakiro.CFG.liquidFireImpactRadius,
  impactDamage = Jakiro.CFG.liquidFireImpactDamage,
  debuffName = "modifier_wc_jakiro_liquid_fire",
  debuffKv = {
   duration = Jakiro.CFG.liquidFireDebuffDur,
   dps = Jakiro.CFG.liquidFireBurnDps,
   as_slow = Jakiro.CFG.liquidFireAsSlow,
  },
  hazardPrefix = "jakiro_lfire",
  hazardKind = "jakiro_macropyre",
  trailKind = "fire",
  severity = 2,
  thinkPrefix = "jakiro_lfire",
  traceTag = "JAKIRO_LIQUID_FIRE",
 })
end

function Jakiro.castLiquidFrost(mgr, st, targetPos)
 return castHeadProjectile(mgr, st, targetPos, {
  castKind = "liquid_frost",
  attachName = "attach_attack2",
  sideSign = -1,
  defaultDir = Vector(0, 1, 0),
  gesture = ACT_DOTA_ATTACK2 or ACT_DOTA_ATTACK,
  sound = Jakiro.ASSETS.soundLiquidFrost,
  projFx = Jakiro.ASSETS.liquidFrostProjFx,
  impactFx = nil,
  trailFx = Jakiro.ASSETS.iceWallFx,
  speed = Jakiro.CFG.liquidFrostSpeed,
  range = Jakiro.CFG.liquidFrostRange,
  stepDt = Jakiro.CFG.liquidFrostStepDt,
  segmentStep = Jakiro.CFG.liquidFrostSegmentStep,
  radius = Jakiro.CFG.liquidFrostRadius,
  duration = Jakiro.CFG.liquidFrostDuration,
  dps = Jakiro.CFG.iceWallDps,
  stun = 0,
  damage = 0,
  impactRadius = Jakiro.CFG.liquidFrostImpactRadius,
  impactDamage = Jakiro.CFG.liquidFrostImpactDamage,
  debuffName = "modifier_wc_jakiro_liquid_frost",
  debuffKv = {
   duration = Jakiro.CFG.liquidFrostDebuffDur,
   ms_slow = Jakiro.CFG.liquidFrostMsSlow,
  },
  hazardPrefix = "jakiro_icewall",
  hazardKind = "jakiro_ice_wall",
  trailKind = "ice_wall",
  severity = 2,
  thinkPrefix = "jakiro_lfrost",
  traceTag = "JAKIRO_LIQUID_FROST",
 })
end

-- Dec 28 §3.5: Compute a circular ring enclosing ALL living heroes within arena bounds.
-- Returns center, radius, true on success; or nil, nil, false if heroes cannot be enclosed.
function Jakiro.computeEnclosingRing(mgr, targets)
 local list = {}
 for _, entry in ipairs(targets or {}) do
  local u = type(entry) == "table" and entry.entity or entry
  if isAlive(u) then
   list[#list + 1] = u:GetAbsOrigin()
  end
 end
 if #list == 0 then
  for _, h in ipairs(collectTargets(mgr)) do
   list[#list + 1] = h:GetAbsOrigin()
  end
 end
 if #list == 0 then return nil, nil, false end
 local sx, sy, sz = 0, 0, list[1].z or 0
 for _, p in ipairs(list) do sx = sx + p.x; sy = sy + p.y end
 local cx, cy = sx / #list, sy / #list
 local maxDist = 0
 for _, p in ipairs(list) do
  local dx, dy = p.x - cx, p.y - cy
  local d = math.sqrt(dx * dx + dy * dy)
  if d > maxDist then maxDist = d end
 end
 local radius = math.max(Jakiro.CFG.ringRadiusMin, maxDist + Jakiro.CFG.ringPadding)
 if radius > Jakiro.CFG.ringRadiusMax then
  return nil, nil, false
 end
 local arenaCenter = (mgr and mgr.arena and mgr.arena.center) or Vector(0, 0, sz)
 local lim = ArenaCfg.courtLimit()
 if math.abs(cx - arenaCenter.x) + radius > lim or math.abs(cy - arenaCenter.y) + radius > lim then
  return nil, nil, false
 end
 local center = groundPos(Vector(cx, cy, sz))
 return center, radius, true
end

function Jakiro.castSweepingDualBreath(mgr, st, targetPos, opts)
 if not st or not isAlive(st.boss) then return false end
 if st.sweeping or st.diveActive then return false end
 opts = opts or {}
 local origin = st.boss:GetAbsOrigin()
 local arcRad = opts.arcRad or Jakiro.CFG.dualBreathArcRad
 local sweepDuration = opts.duration or Jakiro.CFG.dualBreathDuration
 local sweepDir = opts.sweepDir or 1
 local baseAng = targetPos and math.atan2((targetPos.y or 0) - origin.y, (targetPos.x or 0) - origin.x) or 0
 local startAng = (arcRad >= math.pi * 2 - 1e-4) and baseAng or (baseAng - arcRad * 0.5)
 local endPt = origin + Vector(math.cos(startAng), math.sin(startAng), 0) * Jakiro.CFG.dualBreathRange
 local windup = math.max(0.05, opts.windup or Jakiro.CFG.dualBreathWindup)
 local minDot = math.cos(math.rad(Jakiro.CFG.dualBreathConeHalfDeg))

 -- Lock boss orders so arena.step stops fighting FaceTowards during windup & sweep!
 st.boss.wcBusy = true
 st.sweeping = true
 st.lastSweepArcRad = arcRad
 st.lastSweepDir = sweepDir
 if st.boss.FaceTowards then st.boss:FaceTowards(endPt) end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end

 -- Clear windup telegraph before beams fire
 local now0 = GameRules:GetGameTime()
 local teleFxList = {}
 local teleHids = {}
 st.hazardIds = st.hazardIds or {}
 local arcSamples = (arcRad >= math.pi * 2 - 1e-4) and 8 or 5
 for i = 0, arcSamples - 1 do
  local frac = (arcRad >= math.pi * 2 - 1e-4) and (i / arcSamples) or ((arcSamples > 1) and (i / (arcSamples - 1)) or 0)
  local ang = startAng + sweepDir * arcRad * frac
  local pos = groundPos(origin + Vector(math.cos(ang), math.sin(ang), 0) * (Jakiro.CFG.dualBreathRange * 0.65))
  local hid = nextHazardId(st, "jakiro_breath_tele", i + 1, now0)
  teleHids[#teleHids + 1] = hid
  st.hazardIds[hid] = true
  mgr.objects:registerHazard({
   id = hid,
   kind = "jakiro_dual_breath",
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = 200,
   telegraph = true,
   severity = 2,
   expiresAt = now0 + windup,
  })
  local tfx = makeTelegraphFx(mgr, pos, 200)
  if tfx then teleFxList[#teleFxList + 1] = tfx end
 end

 local function clearTelegraphs(reason)
  for i = #teleFxList, 1, -1 do
   local tfx = teleFxList[i]
   teleFxList[i] = nil
   if mgr and mgr.releaseParticle then mgr:releaseParticle(tfx) end
  end
  for i = #teleHids, 1, -1 do
   local hid = teleHids[i]
   teleHids[i] = nil
   if st.hazardIds then st.hazardIds[hid] = nil end
   if mgr and mgr.objects then mgr.objects:removeHazard(hid, reason or "breath_telegraph_ended") end
  end
 end

 local fireBeam, iceBeam
 local function releaseBeams()
  if fireBeam then
   releaseFx(mgr, st, fireBeam)
   fireBeam = nil
  end
  if iceBeam then
   releaseFx(mgr, st, iceBeam)
   iceBeam = nil
  end
 end

 local active = true
 local sweepStartedAt = nil
 local castRec
 local function finishSweep(reason)
  if not active then return end
  active = false
  clearTelegraphs(reason or "sweep_ended")
  releaseBeams()
  st.sweeping = false
  if st.boss and not st.boss:IsNull() then
   st.boss.wcBusy = false
  end
  finishCast(st, castRec)
 end
 castRec = trackCast(st, "dual_breath_sweep", finishSweep)
 mgr:trackTimer(function() finishSweep("aborted") end)

 Driver.think(mgr, st, DoUniqueString("jakiro_sweep"), function()
  local ok, res = pcall(function()
   if not active or not isAlive(st.boss) then
    finishSweep("boss_died")
    return nil
   end
   local now = GameRules:GetGameTime()
   if not sweepStartedAt then
    sweepStartedAt = now
    clearTelegraphs("windup_complete")
    if st.boss.EmitSound then st.boss:EmitSound(Jakiro.ASSETS.soundBreath) end
   end
   local frac = (now - sweepStartedAt) / math.max(0.1, sweepDuration)
   if frac > 1 then
    finishSweep("complete")
    return nil
   end
   -- Unified rotating facing vector so fire + ice render as ONE combined Dual Breath stream!
   local ang = startAng + sweepDir * arcRad * frac
   local dir = Vector(math.cos(ang), math.sin(ang), 0)
   local curOrigin = st.boss:GetAbsOrigin()
   local mouthFire = getHeadOrigin(st.boss, "attach_attack1", Vector(0, 0, 0))
   local mouthIce = getHeadOrigin(st.boss, "attach_attack2", Vector(0, 0, 0))
   local tip = curOrigin + dir * Jakiro.CFG.dualBreathRange
   local beamVel = dualBreathVel(curOrigin, tip, Jakiro.CFG.dualBreathSpeed)
   st.lastSweepAngle = ang
   if st.boss.FaceTowards then st.boss:FaceTowards(tip) end
   if not fireBeam then
    fireBeam = breathBeamFx(mgr, st, Jakiro.ASSETS.breathFx, mouthFire, tip, Jakiro.CFG.dualBreathSpeed, sweepDuration, false, beamVel)
   elseif st.effects and st.effects[fireBeam] and ParticleManager then
    ParticleManager:SetParticleControl(fireBeam, 0, mouthFire)
    ParticleManager:SetParticleControl(fireBeam, 1, beamVel)
   end
   if not iceBeam then
    iceBeam = breathBeamFx(mgr, st, Jakiro.ASSETS.breathIceFx, mouthIce, tip, Jakiro.CFG.dualBreathSpeed, sweepDuration, true, beamVel)
   elseif st.effects and st.effects[iceBeam] and ParticleManager then
    ParticleManager:SetParticleControl(iceBeam, 0, mouthIce)
    ParticleManager:SetParticleControl(iceBeam, 1, beamVel)
   end
   for _, h in ipairs(collectTargets(mgr)) do
    if not isAlive(st.boss) then
     finishSweep("boss_died")
     return nil
    end
    local hPos = h:GetAbsOrigin()
    local rel = hPos - curOrigin
    rel.z = 0
    local dist = rel:Length2D()
    if dist > 1 and dist <= Jakiro.CFG.dualBreathRange then
     local dot = (rel.x * dir.x + rel.y * dir.y) / dist
     if dot >= minDot then
      Driver.damage({ victim = h, attacker = st.boss, damage = Jakiro.CFG.dualBreathDps * 0.2, damage_type = DAMAGE_TYPE_MAGICAL })
      if isAlive(h) then
       if h.AddNewModifier then
        h:AddNewModifier(st.boss, nil, "modifier_wc_jakiro_dual_breath_burn", {
         duration = Jakiro.CFG.dualBreathBurnDur,
         dps = Jakiro.CFG.dualBreathBurnDps,
        })
        h:AddNewModifier(st.boss, nil, "modifier_wc_jakiro_dual_breath_slow", {
         duration = Jakiro.CFG.dualBreathSlowDur,
         ms_slow = Jakiro.CFG.dualBreathSlowPct,
        })
       end
       if ParticleManager then
        local fx = ParticleManager:CreateParticle(Jakiro.ASSETS.liquidFireImpactFx, PATTACH_ABSORIGIN_FOLLOW, h)
        ParticleManager:SetParticleControl(fx, 0, hPos)
        ParticleManager:SetParticleControl(fx, 1, Vector(90, 1, 1))
        ParticleManager:ReleaseParticleIndex(fx)
       end
      end
     end
    end
   end
   return 0.2
  end)
  if not ok then
   finishSweep("error")
   error(res, 0)
  end
  return res
 end, windup)
 Trace.log("boss", 2, "JAKIRO_DUAL_BREATH_SWEEP", "arc=" .. tostring(arcRad), "windup=" .. tostring(windup))
 return true
end

-- Dec 28 §3.5: Circular Icarus Dive forming a 10s Macropyre OR Ice Path ring,
-- followed by moving to ring center and channeling ONE combined 360 deg Dual Breath sweep!
function Jakiro.castCircularDiveRing(mgr, st, ringKind, opts)
 if not st or not isAlive(st.boss) then return false end
 if st.diveActive or st.sweeping then return false end
 opts = opts or {}
 local now0 = GameRules:GetGameTime()
 if not opts.ignoreCooldown and now0 < (st.nextRingAllowedAt or 0) then return false end

 local ringCenter, ringRadius
 if opts.center and opts.radius then
  ringCenter = groundPos(opts.center)
  ringRadius = opts.radius
 else
  local okEnclose
  ringCenter, ringRadius, okEnclose = Jakiro.computeEnclosingRing(mgr, opts.targets)
  if not okEnclose then return false end
 end

 local kind = ringKind or st.nextRingKind or "fire"
 if kind ~= "fire" and kind ~= "ice" then kind = "fire" end
 st.nextRingKind = (kind == "fire") and "ice" or "fire"

 local diveDur = math.max(0.2, Jakiro.CFG.ringDiveDuration)
 local maxStep = math.max(120, (Jakiro.CFG.ringTrailRadius or 180) * 1.6)
 local minSegsForRadius = math.ceil((2 * math.pi * ringRadius) / maxStep)
 local segCount = math.max(6, Jakiro.CFG.ringSegments, minSegsForRadius)
 local ringDur = Jakiro.CFG.ringDuration
 local moveTime = math.max(0.1, Jakiro.CFG.ringCenterMoveTime)
 local stepDt = 0.05
 local startPos = st.boss:GetAbsOrigin()
 local startAng = math.atan2(startPos.y - ringCenter.y, startPos.x - ringCenter.x)
 local sharedFrozen = (kind == "ice") and {} or nil
 st.castSeq = (st.castSeq or 0) + 1
 local castId = "ring_" .. kind .. "_" .. st.castSeq

 st.diveActive = true
 st.boss.wcBusy = true
 if st.boss.AddNewModifier then
  st.boss:AddNewModifier(st.boss, nil, "modifier_wc_jakiro_dive_flight", { duration = diveDur + moveTime + 0.5 })
 end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_4) end
 if st.boss.EmitSound then
  st.boss:EmitSound(kind == "fire" and Jakiro.ASSETS.soundMacro or Jakiro.ASSETS.soundIce)
 end

 local active = true
 local castRec
 local function finishDive(reason, keepBusy)
  if not active then return end
  active = false
  st.diveActive = false
  if st.boss and not st.boss:IsNull() then
   if st.boss.RemoveModifierByName then st.boss:RemoveModifierByName("modifier_wc_jakiro_dive_flight") end
   if not keepBusy then st.boss.wcBusy = false end
  end
  finishCast(st, castRec)
 end
 castRec = trackCast(st, "circular_dive_ring", function(r) finishDive(r, false) end)
 mgr:trackTimer(function() finishDive("aborted", false) end)

 local startedAt = now0
 local segsPlaced = 0
 local ringFormed = false
 local moveStartedAt = nil
 local endEdgePos = nil
 local stepDist = (2 * math.pi * ringRadius) / segCount

 Driver.think(mgr, st, DoUniqueString("jakiro_ring_dive"), function()
  local ok, res = pcall(function()
   if not active or not isAlive(st.boss) then
    finishDive("boss_died", false)
    return nil
   end
   local now = GameRules:GetGameTime()
   if not ringFormed then
    local frac = math.max(0, math.min(1, (now - startedAt) / diveDur))
    local ang = startAng + frac * math.pi * 2
    local cur = groundPos(Vector(ringCenter.x + math.cos(ang) * ringRadius, ringCenter.y + math.sin(ang) * ringRadius, ringCenter.z))
    if st.boss.SetAbsOrigin then st.boss:SetAbsOrigin(cur) end
    local tangent = Vector(-math.sin(ang), math.cos(ang), 0)
    if st.boss.FaceTowards then st.boss:FaceTowards(cur + tangent * 200) end
    local targetSegs = math.min(segCount, math.floor(frac * segCount))
    while segsPlaced < targetSegs do
     segsPlaced = segsPlaced + 1
     local sAng = startAng + (segsPlaced - 1) * (math.pi * 2 / segCount)
     local sPos = groundPos(Vector(ringCenter.x + math.cos(sAng) * ringRadius, ringCenter.y + math.sin(sAng) * ringRadius, ringCenter.z))
     local sDir = Vector(-math.sin(sAng), math.cos(sAng), 0)
     addTrailSegment(mgr, st, {
      hazardPrefix = "jakiro_ring_" .. kind,
      hazardKind = (kind == "fire") and "jakiro_macropyre" or "jakiro_ice_path",
      trailKind = kind,
      castId = castId,
      seg = segsPlaced,
      pos = sPos,
      dir = sDir,
      stepDist = stepDist,
      radius = Jakiro.CFG.ringTrailRadius,
      duration = ringDur,
      severity = 3,
      fx = (kind == "fire") and Jakiro.ASSETS.macroFx or Jakiro.ASSETS.iceFx,
      dps = (kind == "fire") and Jakiro.CFG.macropyreDps or nil,
      stun = (kind == "ice") and Jakiro.CFG.icePathStun or nil,
      damage = (kind == "ice") and Jakiro.CFG.icePathDamage or nil,
      frozenSet = sharedFrozen,
     })
    end
    if frac >= 1 then
     ringFormed = true
     moveStartedAt = now
     endEdgePos = cur
     st.ringActiveKind = kind
     st.ringExpiresAt = now + ringDur
     st.nextRingAllowedAt = st.ringExpiresAt + Jakiro.CFG.ringGapAfterExpire
     if mgr and mgr.events then
      mgr.events:emit("jakiro_ring_formed", {
       kind = kind,
       center = ringCenter,
       radius = ringRadius,
       segments = segsPlaced,
       expiresAt = st.ringExpiresAt,
       nextAllowedAt = st.nextRingAllowedAt,
      })
     end
    end
    return stepDt
   end

   local mFrac = math.max(0, math.min(1, (now - moveStartedAt) / moveTime))
   local mPos = endEdgePos + (ringCenter - endEdgePos) * mFrac
   if st.boss.SetAbsOrigin then st.boss:SetAbsOrigin(mPos) end
   if mFrac >= 1 then
    if st.boss.SetAbsOrigin then st.boss:SetAbsOrigin(ringCenter) end
    finishDive("ring_complete", true)
    st.sweepDir = -(st.sweepDir or -1)
    local targetPt = ringCenter + Vector(math.cos(startAng), math.sin(startAng), 0) * Jakiro.CFG.dualBreathRange
    local okSweep = Jakiro.castSweepingDualBreath(mgr, st, targetPt, {
     windup = Jakiro.CFG.ringSweepWindup,
     duration = Jakiro.CFG.ringSweepDuration,
     arcRad = math.pi * 2,
     sweepDir = st.sweepDir,
     fromCenter = true,
    })
    if not okSweep and isAlive(st.boss) then st.boss.wcBusy = false end
    return nil
   end
   return stepDt
  end)
  if not ok then
   finishDive("dive_error", false)
   error(res, 0)
  end
  return res
 end, stepDt, function()
  finishDive("dive_error", false)
 end)

 Trace.log("boss", 2, "JAKIRO_CIRCULAR_DIVE_RING", "kind=" .. kind, "r=" .. math.floor(ringRadius))
 return true
end

function Jakiro.precache(ctx)
 PrecacheUnitByNameSync(Jakiro.CFG.unitName, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.macroFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.iceFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.iceWallFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.breathFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.breathIceFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.telegraphFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.liquidFireProjFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.liquidFireImpactFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.liquidFrostProjFx, ctx)
 PrecacheResource("particle", FROZEN_VFX, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_jakiro.vsndevts", ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_crystalmaiden.vsndevts", ctx)
end

function Jakiro.init()
 if LinkLuaModifier then
  for _, name in ipairs({
   "modifier_wc_jakiro_liquid_fire",
   "modifier_wc_jakiro_liquid_frost",
   "modifier_wc_jakiro_ice_wall_slow",
   "modifier_wc_jakiro_disarm",
   "modifier_wc_jakiro_dive_flight",
   "modifier_wc_jakiro_dual_breath_burn",
   "modifier_wc_jakiro_dual_breath_slow",
  }) do
   LinkLuaModifier(name, "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
  end
 end
 Registry.register({
  id = "boss_jakiro",
  title = "Джакиро (Jakiro)",
  kind = "boss",
  duration = Jakiro.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local spawnY = (ArenaCfg.active().bossSpawns and ArenaCfg.active().bossSpawns.defaultOffsetY) or 620
   local boss = CreateUnitByName(Jakiro.CFG.unitName, c + Vector(0, spawnY, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   if not boss or boss:IsNull() then return end
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "jakiro"
   boss.wcCategory = "boss"
   BossImmunity.apply(boss)
   -- Disable untrailed right-clicks & arena.lua chase orders; Jakiro alternates Fire/Ice projectile trails!
   boss.wcBehaviorHook = function() return true end
   if boss.AddNewModifier then
    boss:AddNewModifier(boss, nil, "modifier_wc_jakiro_disarm", {})
   end
   mgr:trackEntity(boss, "boss_jakiro")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local now = GameRules:GetGameTime()
   local st = {
    boss = boss,
    trails = {},
    effects = {},
    hazardIds = {},
    hazardSeq = 0,
    castSeq = 0,
    activeCasts = {},
    sweeping = false,
    diveActive = false,
    nextHead = "fire",
    nextHeadShotAt = now + Jakiro.CFG.headAttackInterval,
    nextRingKind = "fire",
    nextRingAllowedAt = now + Jakiro.CFG.ringInitialDelay,
    ringExpiresAt = 0,
    sweepDir = 1,
    nextTrailTick = now + 0.5,
   }
   encState.jakiroState = st
   local function targetPosFromHint(hint, altIdx)
    if hint and hint.pos then return hint.pos end
    if hint and hint.target and isAlive(hint.target) then return hint.target:GetAbsOrigin() end
    local list = collectTargets(mgr)
    local t = (altIdx and #list >= altIdx) and list[altIdx] or list[1]
    return t and t:GetAbsOrigin() or nil
   end
   Driver.register(mgr, {
    id = "jakiro",
    kind = "jakiro",
    entity = boss,
    phases = { { id = "dual_heads", minHpPct = 0 } },
    patterns = {
     {
      id = "liquid_fire",
      cooldown = Jakiro.CFG.liquidFireCd,
      duration = 0.6,
      priority = 1.5,
      execute = function(_, hint)
       return Jakiro.castLiquidFire(mgr, st, targetPosFromHint(hint, 1))
      end,
      onInterrupt = function(_, reason)
       cancelCastsByKind(st, "liquid_fire", reason)
      end,
     },
     {
      id = "liquid_frost",
      cooldown = Jakiro.CFG.liquidFrostCd,
      duration = 0.6,
      priority = 1.5,
      execute = function(_, hint)
       return Jakiro.castLiquidFrost(mgr, st, targetPosFromHint(hint, 2))
      end,
      onInterrupt = function(_, reason)
       cancelCastsByKind(st, "liquid_frost", reason)
      end,
     },
     {
      id = "macropyre_trail",
      cooldown = Jakiro.CFG.fireHeadCd,
      duration = Jakiro.CFG.macropyreWindup + 0.4,
      priority = 1.6,
      execute = function(_, hint)
       return Jakiro.castMacropyreTrail(mgr, st, targetPosFromHint(hint, 1))
      end,
      onInterrupt = function(_, reason)
       cancelCastsByKind(st, "macropyre_trail", reason)
      end,
     },
     {
      id = "ice_path_trail",
      cooldown = Jakiro.CFG.iceHeadCd,
      duration = Jakiro.CFG.icePathWindup + 0.4,
      priority = 1.6,
      execute = function(_, hint)
       return Jakiro.castIcePathTrail(mgr, st, targetPosFromHint(hint, 2))
      end,
      onInterrupt = function(_, reason)
       cancelCastsByKind(st, "ice_path_trail", reason)
      end,
     },
     {
      id = "circular_dive_ring",
      cooldown = Jakiro.CFG.ringDuration + Jakiro.CFG.ringGapAfterExpire,
      duration = Jakiro.CFG.ringDiveDuration + Jakiro.CFG.ringCenterMoveTime + Jakiro.CFG.ringSweepWindup + Jakiro.CFG.ringSweepDuration,
      priority = 2.0,
      major = true,
      canExecute = function(_, world)
       local _, _, ok = Jakiro.computeEnclosingRing(mgr, world and world.heroes)
       return ok and GameRules:GetGameTime() >= (st.nextRingAllowedAt or 0)
      end,
      execute = function()
       return Jakiro.castCircularDiveRing(mgr, st, nil)
      end,
      onInterrupt = function(_, reason)
       cancelCastsByKind(st, "circular_dive_ring", reason)
       cancelCastsByKind(st, "dual_breath_sweep", reason)
      end,
     },
     {
      id = "dual_breath_sweep",
      cooldown = Jakiro.CFG.sweepCd,
      duration = Jakiro.CFG.dualBreathWindup + Jakiro.CFG.dualBreathDuration,
      priority = 1.9,
      major = true,
      execute = function(_, hint)
       return Jakiro.castSweepingDualBreath(mgr, st, targetPosFromHint(hint, 1))
      end,
      onInterrupt = function(_, reason)
       cancelCastsByKind(st, "dual_breath_sweep", reason)
      end,
     },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.jakiroState
   if not st then return end
   if not isAlive(st.boss) then
    clearTrailsAndHazards(mgr, st, "jakiro_boss_died")
    stopJakiroSounds(st.boss)
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState = mgr.bosses:getBoss("jakiro")
   local targets = Driver.tick(mgr, bState, world, now)
   expire(mgr, st, now)
   -- Tick active fire & ice trails with strict overlap deduplication!
   if now >= st.nextTrailTick then
    st.nextTrailTick = now + Jakiro.CFG.trailTickInterval
    local aliveUnits = collectTargets(mgr)
    -- Deduplicate fire & ice_wall DPS across overlapping segments (never 2x!).
    local fireBestDps = {}
    local iceWallBestDps = {}
    for i = #st.trails, 1, -1 do
     local tr = st.trails[i]
     if now >= tr.expiresAt then
      if tr.hid then
       if st.hazardIds then st.hazardIds[tr.hid] = nil end
       if mgr and mgr.objects then mgr.objects:removeHazard(tr.hid, "expired") end
      end
      table.remove(st.trails, i)
     else
      for _, h in ipairs(aliveUnits) do
       if (h:GetAbsOrigin() - tr.pos):Length2D() <= tr.radius then
        if tr.kind == "fire" then
         local dps = tr.dps or Jakiro.CFG.macropyreDps
         if not fireBestDps[h] or dps > fireBestDps[h] then
          fireBestDps[h] = dps
         end
        elseif tr.kind == "ice_wall" then
         -- Basic Ice attack: Invoker Ice Wall slow ONLY, strictly NO STUN (Dec 28 §3.5)!
         local dps = tr.dps or Jakiro.CFG.iceWallDps
         if not iceWallBestDps[h] or dps > iceWallBestDps[h] then
          iceWallBestDps[h] = dps
         end
         if h.AddNewModifier then
          h:AddNewModifier(st.boss, nil, "modifier_wc_jakiro_ice_wall_slow", {
           duration = Jakiro.CFG.iceWallSlowDur,
           ms_slow = Jakiro.CFG.iceWallMsSlow,
          })
         end
        elseif tr.kind == "ice" and now >= (tr.armedAt or 0) and not tr.frozen[h] then
         -- tr.frozen is shared per-cast so Ice Path ring/line seams NEVER double-stun or double-damage!
         tr.frozen[h] = true
         if h.AddNewModifier then
          h:AddNewModifier(st.boss, nil, "modifier_wc_boss_frozen", { duration = tr.stun or Jakiro.CFG.icePathStun })
         end
         Driver.damage({ victim = h, attacker = st.boss, damage = tr.damage or Jakiro.CFG.icePathDamage, damage_type = DAMAGE_TYPE_MAGICAL })
        end
       end
      end
     end
    end
    for h, dps in pairs(fireBestDps) do
     Driver.damage({ victim = h, attacker = st.boss, damage = dps * Jakiro.CFG.trailTickInterval, damage_type = DAMAGE_TYPE_MAGICAL })
    end
    for h, dps in pairs(iceWallBestDps) do
     Driver.damage({ victim = h, attacker = st.boss, damage = dps * Jakiro.CFG.trailTickInterval, damage_type = DAMAGE_TYPE_MAGICAL })
    end
   end
   -- Sequential Fire -> Ice head alternation & Circular Icarus Dive Ring (Dec 28 §3.5)
   if not targets or st.sweeping or st.diveActive then return end
   local fireEntry, iceEntry = Jakiro.pickHeadTargets(targets)
   local targetA = fireEntry and fireEntry.pos or nil
   local targetB = iceEntry and iceEntry.pos or nil
   if now >= (st.nextRingAllowedAt or 0) then
    local _, _, canEnclose = Jakiro.computeEnclosingRing(mgr, targets)
    if canEnclose then
     Driver.issue(mgr, bState, "circular_dive_ring", fireEntry and fireEntry.entity, function()
      return Jakiro.castCircularDiveRing(mgr, st, nil, { targets = targets })
     end)
     return
    end
   end
   if now >= (st.nextHeadShotAt or 0) then
    st.nextHeadShotAt = now + Jakiro.CFG.headAttackInterval
    if st.nextHead == "fire" then
     st.nextHead = "ice"
     Driver.issue(mgr, bState, "liquid_fire", fireEntry and fireEntry.entity, function()
      return Jakiro.castLiquidFire(mgr, st, targetA)
     end)
    else
     st.nextHead = "fire"
     Driver.issue(mgr, bState, "liquid_frost", iceEntry and iceEntry.entity, function()
      return Jakiro.castLiquidFrost(mgr, st, targetB)
     end)
    end
   end
  end,
  onCleanup = function(mgr, encState)
   if encState.jakiroState then
    clearTrailsAndHazards(mgr, encState.jakiroState, "jakiro_cleanup")
    stopJakiroSounds(encState.jakiroState.boss)
   end
   encState.jakiroState = nil
  end,
 })
end

return Jakiro
