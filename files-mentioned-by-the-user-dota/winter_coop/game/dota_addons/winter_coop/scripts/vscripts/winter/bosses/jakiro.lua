-- R6 §2.4.5 Boss: Jakiro
-- Dual independent heads (Fire Head & Ice Head) laying progressive Macropyre & Ice Path trails
-- plus continuous sweeping Dual Breath cone.
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")

local Jakiro = {}

Jakiro.CFG = {
 unitName = "npc_winter_jakiro_boss",
 duration = 300,
 macropyreSegments = 7, -- progressive trail segments [П]
 macropyreStepDist = 210,
 macropyreStepDelay = 0.22,
 macropyreRadius = 185,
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
 soundMacro = "Hero_Jakiro.Macropyre.Cast",
 soundIce = "Hero_Jakiro.IcePath.Cast",
 soundBreath = "Hero_Jakiro.DualBreath.Cast",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

function Jakiro.castMacropyreTrail(mgr, st, targetPos)
 if not st or not isAlive(st.boss) then return false end
 local origin = st.boss:GetAbsOrigin()
 local dir = targetPos and (Vector(targetPos.x, targetPos.y, origin.z) - origin) or st.boss:GetForwardVector()
 dir.z = 0
 dir = dir:Length2D() > 1 and dir:Normalized() or Vector(1, 0, 0)
 if st.boss.EmitSound then st.boss:EmitSound(Jakiro.ASSETS.soundMacro) end
 local seg = 0
 local active = true
 mgr:trackTimer(function() active = false end)
 st.boss:SetContextThink(DoUniqueString("jakiro_macro"), function()
  if not active or not isAlive(st.boss) then return nil end
  seg = seg + 1
  local pos = origin + dir * (seg * Jakiro.CFG.macropyreStepDist)
  local now = GameRules:GetGameTime()
  local hid = "jakiro_macro_" .. seg .. "_" .. math.floor(now * 10)
  mgr.objects:registerHazard({
   id = hid,
   kind = "jakiro_macropyre",
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = Jakiro.CFG.macropyreRadius,
   severity = 2,
   expiresAt = now + Jakiro.CFG.macropyreDuration,
  })
  st.trails[#st.trails + 1] = { kind = "fire", pos = pos, radius = Jakiro.CFG.macropyreRadius, expiresAt = now + Jakiro.CFG.macropyreDuration }
  if seg < Jakiro.CFG.macropyreSegments then return Jakiro.CFG.macropyreStepDelay end
  return nil
 end, 0.05)
 Trace.log("boss", 2, "JAKIRO_MACROPYRE", "segments=" .. Jakiro.CFG.macropyreSegments)
 return true
end

function Jakiro.castIcePathTrail(mgr, st, targetPos)
 if not st or not isAlive(st.boss) then return false end
 local origin = st.boss:GetAbsOrigin()
 local dir = targetPos and (Vector(targetPos.x, targetPos.y, origin.z) - origin) or st.boss:GetForwardVector()
 dir.z = 0
 dir = dir:Length2D() > 1 and dir:Normalized() or Vector(0, 1, 0)
 if st.boss.EmitSound then st.boss:EmitSound(Jakiro.ASSETS.soundIce) end
 local seg = 0
 local active = true
 mgr:trackTimer(function() active = false end)
 st.boss:SetContextThink(DoUniqueString("jakiro_ice"), function()
  if not active or not isAlive(st.boss) then return nil end
  seg = seg + 1
  local pos = origin + dir * (seg * Jakiro.CFG.icePathStepDist)
  local now = GameRules:GetGameTime()
  local hid = "jakiro_ice_" .. seg .. "_" .. math.floor(now * 10)
  mgr.objects:registerHazard({
   id = hid,
   kind = "jakiro_ice_path",
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = Jakiro.CFG.icePathRadius,
   telegraph = true,
   severity = 3,
   expiresAt = now + Jakiro.CFG.icePathWindup + Jakiro.CFG.icePathDuration,
  })
  st.trails[#st.trails + 1] = {
   kind = "ice",
   pos = pos,
   radius = Jakiro.CFG.icePathRadius,
   armedAt = now + Jakiro.CFG.icePathWindup,
   expiresAt = now + Jakiro.CFG.icePathWindup + Jakiro.CFG.icePathDuration,
   frozen = {},
  }
  if seg < Jakiro.CFG.icePathSegments then return Jakiro.CFG.icePathStepDelay end
  return nil
 end, 0.05)
 Trace.log("boss", 2, "JAKIRO_ICE_PATH", "segments=" .. Jakiro.CFG.icePathSegments)
 return true
end

function Jakiro.castSweepingDualBreath(mgr, st, targetPos)
 if not st or not isAlive(st.boss) then return false end
 local origin = st.boss:GetAbsOrigin()
 local baseAng = targetPos and math.atan2((targetPos.y or 0) - origin.y, (targetPos.x or 0) - origin.x) or 0
 local startAng = baseAng - Jakiro.CFG.dualBreathArcRad * 0.5
 local startedAt = GameRules:GetGameTime()
 if st.boss.EmitSound then st.boss:EmitSound(Jakiro.ASSETS.soundBreath) end
 local active = true
 mgr:trackTimer(function() active = false end)
 st.boss:SetContextThink(DoUniqueString("jakiro_sweep"), function()
  if not active or not isAlive(st.boss) then return nil end
  local now = GameRules:GetGameTime()
  local frac = (now - startedAt) / Jakiro.CFG.dualBreathDuration
  if frac > 1 then return nil end
  local ang = startAng + Jakiro.CFG.dualBreathArcRad * frac
  local dir = Vector(math.cos(ang), math.sin(ang), 0)
  local curOrigin = st.boss:GetAbsOrigin()
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) then
    local rel = h:GetAbsOrigin() - curOrigin
    rel.z = 0
    local dist = rel:Length2D()
    if dist > 1 and dist <= Jakiro.CFG.dualBreathRange then
     local dot = (rel.x * dir.x + rel.y * dir.y) / dist
     if dot >= 0.90 then -- ~25 deg cone around sweeping beam
      ApplyDamage({ victim = h, attacker = st.boss, damage = Jakiro.CFG.dualBreathDps * 0.2, damage_type = DAMAGE_TYPE_MAGICAL })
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
   local boss = CreateUnitByName(Jakiro.CFG.unitName, c + Vector(0, 620, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "jakiro"
   boss.wcCategory = "boss"
   mgr:trackEntity(boss, "boss_jakiro")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local now = GameRules:GetGameTime()
   encState.jakiroState = {
    boss = boss,
    trails = {},
    nextFireHeadAt = now + 2.5,
    nextIceHeadAt = now + 4.5,
    nextSweepAt = now + 8.5,
    nextTrailTick = now + 0.5,
   }
   mgr.bosses:registerBoss({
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
   if not st or not isAlive(st.boss) then return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = (world and world.time) or GameRules:GetGameTime()
   -- Tick active fire & ice trails
   if now >= st.nextTrailTick then
    st.nextTrailTick = now + 0.35
    for i = #st.trails, 1, -1 do
     local tr = st.trails[i]
     if now >= tr.expiresAt then
      table.remove(st.trails, i)
     else
      for id, h in pairs(mgr.team or {}) do
       if isAlive(h) and (h:GetAbsOrigin() - tr.pos):Length2D() <= tr.radius then
        if tr.kind == "fire" then
         ApplyDamage({ victim = h, attacker = st.boss, damage = Jakiro.CFG.macropyreDps * 0.35, damage_type = DAMAGE_TYPE_MAGICAL })
        elseif tr.kind == "ice" and now >= (tr.armedAt or 0) and not tr.frozen[id] then
         tr.frozen[id] = true
         h:AddNewModifier(st.boss, nil, "modifier_wc_boss_frozen", { duration = Jakiro.CFG.icePathStun })
         ApplyDamage({ victim = h, attacker = st.boss, damage = Jakiro.CFG.icePathDamage, damage_type = DAMAGE_TYPE_MAGICAL })
        end
       end
      end
     end
    end
   end
   -- Independent Fire Head & Ice Head scheduling (R6 §2.4.5)
   local heroes = world.heroes or {}
   local targetA = heroes[1] and heroes[1].pos or nil
   local targetB = (heroes[2] or heroes[1]) and (heroes[2] or heroes[1]).pos or nil
   if now >= st.nextSweepAt then
    st.nextSweepAt = now + Jakiro.CFG.sweepCd
    Jakiro.castSweepingDualBreath(mgr, st, targetA)
   else
    if now >= st.nextFireHeadAt then
     st.nextFireHeadAt = now + Jakiro.CFG.fireHeadCd
     Jakiro.castMacropyreTrail(mgr, st, targetA)
    end
    if now >= st.nextIceHeadAt then
     st.nextIceHeadAt = now + Jakiro.CFG.iceHeadCd
     Jakiro.castIcePathTrail(mgr, st, targetB)
    end
   end
  end,
  onCleanup = function(mgr, encState)
   encState.jakiroState = nil
  end,
 })
end

return Jakiro
