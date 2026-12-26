local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.5 Boss: Jakiro
-- Dual independent heads (Fire Head & Ice Head) laying progressive Macropyre & Ice Path trails
-- plus continuous sweeping Dual Breath cone.
local ArenaCfg = require("winter.arena_cfg")
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")
local BossImmunity = require("winter.boss_immunity")

local Jakiro = {}

Jakiro.CFG = {
 unitName = "npc_winter_jakiro_boss",
 duration = 300,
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
 dualBreathDuration = 2.4, -- sweeping cone [П]
 dualBreathArcRad = 2.1, -- ~120 deg sweep [П]
 dualBreathRange = 850,
 dualBreathDps = 150,
 fireHeadCd = 7.5,
 iceHeadCd = 8.5,
 sweepCd = 13.0,
}

Jakiro.ASSETS = {
 macroFx = "particles/units/heroes/hero_jakiro/jakiro_macropyre.vpcf",
 iceFx = "particles/units/heroes/hero_jakiro/jakiro_ice_path_b.vpcf",
 breathFx = "particles/units/heroes/hero_jakiro/jakiro_dual_breath_fire.vpcf",
 breathIceFx = "particles/units/heroes/hero_jakiro/jakiro_dual_breath_ice.vpcf",
 telegraphFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundMacro = "Hero_Jakiro.Macropyre.Cast",
 soundIce = "Hero_Jakiro.IcePath.Cast",
 soundBreath = "Hero_Jakiro.DualBreath.Cast",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function stopJakiroSounds(boss)
 if not boss or boss:IsNull() then return end
 for _, snd in ipairs({ Jakiro.ASSETS.soundMacro, Jakiro.ASSETS.soundIce, Jakiro.ASSETS.soundBreath }) do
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

local function releaseFx(mgr, st, fx)
 if not fx then return end
 if st and st.effects then st.effects[fx] = nil end
 if mgr and mgr.releaseParticle then mgr:releaseParticle(fx) end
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

local function clearTrailsAndHazards(mgr, st, reason)
 if not st then return end
 expire(mgr, st, math.huge)
 if mgr and mgr.objects and st.hazardIds then
  for hid in pairs(st.hazardIds) do
   mgr.objects:removeHazard(hid, reason or "jakiro_cleanup")
  end
 end
 st.hazardIds = {}
 st.trails = {}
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

local function castPathTrail(mgr, st, targetPos, cfg)
 if not st or not isAlive(st.boss) then return false end
 local origin = st.boss:GetAbsOrigin()
 local dir = targetPos and (Vector(targetPos.x, targetPos.y, origin.z) - origin) or st.boss:GetForwardVector()
 dir.z = 0
 dir = dir:Length2D() > 1 and dir:Normalized() or cfg.defaultDir
 if st.boss.FaceTowards then st.boss:FaceTowards(origin + dir * cfg.stepDist) end
 if st.boss.StartGesture then st.boss:StartGesture(cfg.gesture) end
 if st.boss.EmitSound then st.boss:EmitSound(cfg.sound) end
 st.hazardIds = st.hazardIds or {}
 local now0 = GameRules:GetGameTime()
 local teleFxList = {}
 local teleHids = {}
 local positions = {}
 local center = (mgr and mgr.arena and mgr.arena.center) or Vector(0, 0, 0)
 local lim = ArenaCfg.courtLimit()
 for i = 1, cfg.segments do
  local pos = origin + dir * (i * cfg.stepDist)
  if math.abs(pos.x - center.x) > lim or math.abs(pos.y - center.y) > lim then
   break
  end
  positions[#positions + 1] = pos
  local teleHid = nextHazardId(st, cfg.hazardPrefix .. "_tele", i, now0)
  teleHids[#teleHids + 1] = teleHid
  st.hazardIds[teleHid] = true
  mgr.objects:registerHazard({
   id = teleHid,
   kind = cfg.hazardKind,
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = cfg.radius,
   telegraph = true,
   severity = cfg.severity,
   expiresAt = now0 + cfg.windup,
  })
  local tfx = makeTelegraphFx(mgr, pos, cfg.radius)
  if tfx then teleFxList[#teleFxList + 1] = tfx end
 end
 if #positions == 0 then
  positions[1] = ArenaCfg.clampPointToCourt(center, origin + dir * cfg.stepDist)
 end
 local function clearTelegraph(reason)
  for i = #teleFxList, 1, -1 do
   local tfx = teleFxList[i]
   teleFxList[i] = nil
   if mgr and mgr.releaseParticle then mgr:releaseParticle(tfx) end
  end
  for i = #teleHids, 1, -1 do
   local hid = teleHids[i]
   teleHids[i] = nil
   if st.hazardIds then st.hazardIds[hid] = nil end
   if mgr and mgr.objects then mgr.objects:removeHazard(hid, reason or "telegraph_ended") end
  end
 end
 local seg = 0
 local active = true
 local windupDone = false
 mgr:trackTimer(function()
  active = false
  clearTelegraph("aborted")
 end)
 Driver.think(mgr, st, DoUniqueString(cfg.thinkPrefix), function()
  if not active or not isAlive(st.boss) then
   clearTelegraph("boss_died")
   return nil
  end
  if not windupDone then
   windupDone = true
   clearTelegraph("windup_complete")
  end
  seg = seg + 1
  local pos = positions[seg]
  if not pos then return nil end
  local now = GameRules:GetGameTime()
  local hid = nextHazardId(st, cfg.hazardPrefix, seg, now)
  st.hazardIds[hid] = true
  mgr.objects:registerHazard({
   id = hid,
   kind = cfg.hazardKind,
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = cfg.radius,
   telegraph = false,
   severity = cfg.severity,
   expiresAt = now + cfg.duration,
  })
  st.trails[#st.trails + 1] = {
   kind = cfg.trailKind,
   hid = hid,
   pos = pos,
   radius = cfg.radius,
   armedAt = now,
   expiresAt = now + cfg.duration,
   frozen = cfg.trailKind == "ice" and {} or nil,
  }
  local half = dir * (cfg.stepDist * 0.5)
  trailFx(mgr, st, cfg.fx, pos - half, pos + half, cfg.duration)
  if seg < #positions then return cfg.stepDelay end
  return nil
 end, cfg.windup)
 Trace.log("boss", 2, cfg.traceTag, "segments=" .. #positions, "windup=" .. cfg.windup)
 return true
end

function Jakiro.castMacropyreTrail(mgr, st, targetPos)
 return castPathTrail(mgr, st, targetPos, {
  defaultDir = Vector(1, 0, 0),
  gesture = ACT_DOTA_CAST_ABILITY_4,
  sound = Jakiro.ASSETS.soundMacro,
  segments = Jakiro.CFG.macropyreSegments,
  stepDist = Jakiro.CFG.macropyreStepDist,
  stepDelay = Jakiro.CFG.macropyreStepDelay,
  windup = Jakiro.CFG.macropyreWindup,
  radius = Jakiro.CFG.macropyreRadius,
  duration = Jakiro.CFG.macropyreDuration,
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
  defaultDir = Vector(0, 1, 0),
  gesture = ACT_DOTA_CAST_ABILITY_2,
  sound = Jakiro.ASSETS.soundIce,
  segments = Jakiro.CFG.icePathSegments,
  stepDist = Jakiro.CFG.icePathStepDist,
  stepDelay = Jakiro.CFG.icePathStepDelay,
  windup = Jakiro.CFG.icePathWindup,
  radius = Jakiro.CFG.icePathRadius,
  duration = Jakiro.CFG.icePathDuration,
  hazardPrefix = "jakiro_ice",
  hazardKind = "jakiro_ice_path",
  trailKind = "ice",
  severity = 3,
  fx = Jakiro.ASSETS.iceFx,
  thinkPrefix = "jakiro_ice",
  traceTag = "JAKIRO_ICE_PATH",
 })
end

function Jakiro.castSweepingDualBreath(mgr, st, targetPos)
 if not st or not isAlive(st.boss) then return false end
 local origin = st.boss:GetAbsOrigin()
 local baseAng = targetPos and math.atan2((targetPos.y or 0) - origin.y, (targetPos.x or 0) - origin.x) or 0
 local startAng = baseAng - Jakiro.CFG.dualBreathArcRad * 0.5
 local endPt = origin + Vector(math.cos(startAng), math.sin(startAng), 0) * Jakiro.CFG.dualBreathRange
 if st.boss.FaceTowards then st.boss:FaceTowards(endPt) end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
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
 local startedAt = GameRules:GetGameTime()
 if st.boss.EmitSound then st.boss:EmitSound(Jakiro.ASSETS.soundBreath) end
 local active = true
 mgr:trackTimer(function()
  active = false
  releaseBeams()
 end)
 Driver.think(mgr, st, DoUniqueString("jakiro_sweep"), function()
  if not active or not isAlive(st.boss) then
   releaseBeams()
   return nil
  end
  local now = GameRules:GetGameTime()
  local frac = (now - startedAt) / Jakiro.CFG.dualBreathDuration
  if frac > 1 then
   releaseBeams()
   return nil
  end
  local ang = startAng + Jakiro.CFG.dualBreathArcRad * frac
  local dir = Vector(math.cos(ang), math.sin(ang), 0)
  local side = Vector(-dir.y, dir.x, 0) * 24
  local curOrigin = st.boss:GetAbsOrigin()
  -- Fire head uses attach_attack1, Ice head uses attach_attack2 (fallback to offset muzzle).
  local mouthFire = getHeadOrigin(st.boss, "attach_attack1", side)
  local mouthIce = getHeadOrigin(st.boss, "attach_attack2", Vector(-side.x, -side.y, 0))
  local tip = curOrigin + dir * Jakiro.CFG.dualBreathRange
  if st.boss.FaceTowards then st.boss:FaceTowards(tip) end
  if not fireBeam then
   fireBeam = trailFx(mgr, st, Jakiro.ASSETS.breathFx, mouthFire, tip + side, Jakiro.CFG.dualBreathDuration)
  elseif st.effects and st.effects[fireBeam] and ParticleManager then
   ParticleManager:SetParticleControl(fireBeam, 0, mouthFire)
   ParticleManager:SetParticleControl(fireBeam, 1, tip + side)
  end
  if not iceBeam then
   iceBeam = trailFx(mgr, st, Jakiro.ASSETS.breathIceFx, mouthIce, tip - side, Jakiro.CFG.dualBreathDuration)
  elseif st.effects and st.effects[iceBeam] and ParticleManager then
   ParticleManager:SetParticleControl(iceBeam, 0, mouthIce)
   ParticleManager:SetParticleControl(iceBeam, 1, tip - side)
  end
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) then
    local rel = h:GetAbsOrigin() - curOrigin
    rel.z = 0
    local dist = rel:Length2D()
    if dist > 1 and dist <= Jakiro.CFG.dualBreathRange then
     local dot = (rel.x * dir.x + rel.y * dir.y) / dist
     if dot >= 0.90 then -- ~25 deg cone around sweeping beam
      Driver.damage({ victim = h, attacker = st.boss, damage = Jakiro.CFG.dualBreathDps * 0.2, damage_type = DAMAGE_TYPE_MAGICAL })
     end
    end
   end
  end
  return 0.2
 end, 0.05)
 Trace.log("boss", 2, "JAKIRO_DUAL_BREATH_SWEEP", "arc=" .. tostring(Jakiro.CFG.dualBreathArcRad))
 return true
end

function Jakiro.precache(ctx)
 PrecacheUnitByNameSync(Jakiro.CFG.unitName, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.macroFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.iceFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.breathFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.breathIceFx, ctx)
 PrecacheResource("particle", Jakiro.ASSETS.telegraphFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_jakiro.vsndevts", ctx)
end

function Jakiro.init()
 Registry.register({
  id = "boss_jakiro",
  title = "Джакиро (Jakiro)",
  kind = "boss",
  duration = Jakiro.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local spawnY = (ArenaCfg.active().bossSpawns and ArenaCfg.active().bossSpawns.defaultOffsetY) or 620
   local boss = CreateUnitByName(Jakiro.CFG.unitName, c + Vector(0, spawnY, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "jakiro"
   boss.wcCategory = "boss"
   BossImmunity.apply(boss)
   mgr:trackEntity(boss, "boss_jakiro")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local now = GameRules:GetGameTime()
   encState.jakiroState = {
    boss = boss,
    trails = {},
    effects = {},
    hazardIds = {},
    hazardSeq = 0,
    nextFireHeadAt = now + 2.5,
    nextIceHeadAt = now + 4.5,
    nextSweepAt = now + 8.5,
    nextTrailTick = now + 0.5,
   }
   Driver.register(mgr,{
    id = "jakiro",
    kind = "jakiro",
    entity = boss,
    phases = { { id = "dual_heads", minHpPct = 0 } },
    patterns = {
     { id = "macropyre_trail", cooldown = Jakiro.CFG.fireHeadCd, priority = 1.6 },
     { id = "ice_path_trail", cooldown = Jakiro.CFG.iceHeadCd, priority = 1.6 },
     { id = "dual_breath_sweep", cooldown = Jakiro.CFG.sweepCd, priority = 1.9, major = true },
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
   local bState=mgr.bosses:getBoss("jakiro")
   local targets=Driver.tick(mgr,bState,world,now)
   expire(mgr, st, now)
   -- Tick active fire & ice trails
   if now >= st.nextTrailTick then
    st.nextTrailTick = now + 0.35
    for i = #st.trails, 1, -1 do
     local tr = st.trails[i]
     if now >= tr.expiresAt then
      if tr.hid then
       if st.hazardIds then st.hazardIds[tr.hid] = nil end
       if mgr and mgr.objects then mgr.objects:removeHazard(tr.hid, "expired") end
      end
      table.remove(st.trails, i)
     else
      for id, h in pairs(mgr.team or {}) do
       if isAlive(h) and (h:GetAbsOrigin() - tr.pos):Length2D() <= tr.radius then
        if tr.kind == "fire" then
         Driver.damage({ victim = h, attacker = st.boss, damage = Jakiro.CFG.macropyreDps * 0.35, damage_type = DAMAGE_TYPE_MAGICAL })
        elseif tr.kind == "ice" and now >= (tr.armedAt or 0) and not tr.frozen[id] then
         tr.frozen[id] = true
         h:AddNewModifier(st.boss, nil, "modifier_wc_boss_frozen", { duration = Jakiro.CFG.icePathStun })
         Driver.damage({ victim = h, attacker = st.boss, damage = Jakiro.CFG.icePathDamage, damage_type = DAMAGE_TYPE_MAGICAL })
        end
       end
      end
     end
    end
   end
   -- Independent Fire Head & Ice Head scheduling (R6 §2.4.5)
   if not targets then return end
   local heroes = targets
   local targetA = heroes[1] and heroes[1].pos or nil
   local targetB = (heroes[2] or heroes[1]) and (heroes[2] or heroes[1]).pos or nil
   if now >= st.nextSweepAt then
    st.nextSweepAt = now + Jakiro.CFG.sweepCd
    Driver.issue(mgr,bState,"dual_breath_sweep",heroes[1].entity,function() return Jakiro.castSweepingDualBreath(mgr, st, targetA) end)
   else
    if now >= st.nextFireHeadAt then
     st.nextFireHeadAt = now + Jakiro.CFG.fireHeadCd
     Driver.issue(mgr,bState,"macropyre_trail",heroes[1].entity,function() return Jakiro.castMacropyreTrail(mgr, st, targetA) end)
    end
    if now >= st.nextIceHeadAt then
     st.nextIceHeadAt = now + Jakiro.CFG.iceHeadCd
     Driver.issue(mgr,bState,"ice_path_trail",(heroes[2] or heroes[1]).entity,function() return Jakiro.castIcePathTrail(mgr, st, targetB) end)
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
