local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.4 Boss: Ancient Apparition
-- Segmented-HP Snowmen spawned on Ice Vortex (vortex lingers 2s after Snowman death),
-- scaling 1..5 Mini Ice Blast projectiles (NO instant shatter kill),
-- and 20-stack Bone Chill -> Cold Feet freeze.
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")

local AA = {}

AA.CFG = {
 unitName = "npc_winter_aa_boss",
 snowmanUnitName = "npc_winter_aa_snowman",
 duration = 300,
 snowmanSegments = 6, -- segmented hit HP [П]
 snowballInterval = 2.4, -- Snowman snowball attack interval [П]
 snowballRange = 900, -- Snowman snowball attack range [П]
 snowballSpeed = 950, -- Snowman snowball projectile speed [П]
 snowballDamage = 55, -- Snowman snowball light magical damage [П]
 snowballChillStacks = 1, -- Snowman snowball Bone Chill stacks [П]
 vortexRadius = 300, -- [П]
 vortexLinger = 2.0, -- R6 §2.4.4: Ice Vortex remains 2s after Snowman dies
 vortexSlowDamage = 65, -- [П]
 miniBlastWindup = 1.45, -- [П]
 miniBlastStagger = 0.45, -- sequential stagger between 1..5 blasts [П]
 miniBlastRadius = 260, -- [П]
 miniBlastRadiusStep = 35, -- escalating radius per shot in series [П]
 miniBlastDamage = 240, -- [П]
 miniBlastDmgStep = 40, -- escalating damage per shot in series [П]
 noHealDuration = 6.0, -- [П] (strictly NO shatter kill!)
 boneChillStacksPerHit = 5, -- 4 hits -> 20 stacks [П]
 boneChillThreshold = 20, -- R6 §2.4.4: 20 stacks trigger Cold Feet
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

AA.ASSETS = {
 vortexFx = "particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex.vpcf",
 blastFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_explode.vpcf",
 snowballFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_base_attack.vpcf",
 telegraphFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundVortex = "Hero_Ancient_Apparition.IceVortexCast",
 soundBlast = "Hero_Ancient_Apparition.IceBlast.Target",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function clearBlastHazards(mgr, st, reason)
 if not st or not mgr or not mgr.objects then return end
 for hid in pairs(st.blastHazardIds or {}) do
  mgr.objects:removeHazard(hid, reason or "aa_blast_cleanup")
 end
 st.blastHazardIds = {}
end

local function cleanupSnowmen(mgr, st, reason)
 if not st or not st.snowmen then return end
 for i = #st.snowmen, 1, -1 do
  local rec = st.snowmen[i]
  if rec.vortexId and mgr and mgr.objects then
   mgr.objects:removeHazard(rec.vortexId, reason or "aa_cleanup")
  end
  if rec.objId and mgr and mgr.objects then
   mgr.objects:destroyObject(rec.objId, reason or "aa_cleanup")
  end
  if rec.fx and mgr then
   mgr:releaseParticle(rec.fx)
   rec.fx = nil
  end
  if isAlive(rec.unit) and rec.unit.ForceKill then
   rec.unit:ForceKill(false)
  end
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

function AA.addBoneChill(boss, hero, stacks)
 if not isAlive(hero) then return 0, false end
 local mod = hero:FindModifierByName("modifier_wc_bone_chill")
  or hero:AddNewModifier(boss, nil, "modifier_wc_bone_chill", {
   duration = 12.0,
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
 return nextStacks, false
end

function AA.fireSnowmanSnowball(mgr, st, rec, target)
 if not st or not isAlive(st.boss) or not rec or not isAlive(rec.unit) or not isAlive(target) then return false end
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

function AA.spawnSnowmanVortex(mgr, st, pos)
 if not st or not isAlive(st.boss) then return false end
 pos = pos or (st.boss:GetAbsOrigin() + RandomVector(450))
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
 if st.boss.EmitSound then st.boss:EmitSound(AA.ASSETS.soundVortex) end
 local sm = CreateUnitByName(AA.CFG.snowmanUnitName, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
 if not sm or sm:IsNull() then return false end
 sm.winterFoe = true
 sm.wc = "aa_snowman"
 if sm.SetBaseMaxHealth then sm:SetBaseMaxHealth(AA.CFG.snowmanSegments) end
 sm:SetMaxHealth(AA.CFG.snowmanSegments)
 sm:SetHealth(AA.CFG.snowmanSegments)
 mgr:trackEntity(sm, "aa_snowman")

 local vid = "aa_vortex_" .. tostring(sm:entindex())
 local objId = "obj_" .. vid
 local fx = nil
 if ParticleManager then
  fx = ParticleManager:CreateParticle(AA.ASSETS.vortexFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, pos)
  ParticleManager:SetParticleControl(fx, 5, Vector(AA.CFG.vortexRadius, 0, 0))
  mgr:trackParticle(fx)
 end
 mgr.objects:registerHazard({
  id = vid,
  kind = "aa_ice_vortex",
  shape = "circle",
  pos = { x = pos.x, y = pos.y, z = pos.z },
  radius = AA.CFG.vortexRadius,
  severity = 2,
 })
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
 sm.wcOnSegmentHit = function(attacker)
  if not isAlive(sm) then return end
  local destroyed = mgr.objects:damageObject(objId, 1, attacker, true)
  local obj = mgr.objects:getObject(objId)
  if destroyed or not obj or (obj.segments or 0) <= 0 then
   if sm.ForceKill then sm:ForceKill(false) end
  else
   if sm.SetHealth then sm:SetHealth(obj.segments) end
  end
 end
 if sm.AddNewModifier then
  sm:AddNewModifier(st.boss, nil, "modifier_wc_aa_snowman_hits", {})
 end
 st.snowmen[#st.snowmen + 1] = {
  unit = sm,
  pos = pos,
  objId = objId,
  vortexId = vid,
  fx = fx,
  deadAt = nil,
  nextSnowballAt = GameRules:GetGameTime() + AA.CFG.snowballInterval * 0.5,
 }
 Trace.log("boss", 2, "AA_SNOWMAN", vid)
 return true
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
 count = math.max(1, math.min(5, math.floor(tonumber(count) or 1)))
 local aliveNow = false
 for _, h in pairs(mgr.team or {}) do
  if isAlive(h) then aliveNow = true break end
 end
 if not aliveNow then return false end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_4) end
 if st.boss.EmitSound then st.boss:EmitSound(AA.ASSETS.soundBlast) end
 st.blastHazardIds = st.blastHazardIds or {}
 st.blastSeq = (st.blastSeq or 0) + 1
 local seriesId = st.blastSeq
 local active = true
 mgr:trackTimer(function()
  active = false
 end)

 local function launchShot(i)
  if not active or not isAlive(st.boss) then return end
  local heroes = {}
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) then heroes[#heroes + 1] = h end
  end
  if #heroes == 0 then return end
  local targetH = heroes[((i - 1) % #heroes) + 1]
  local offset = i > #heroes and Vector(math.cos(i * 1.9) * 240, math.sin(i * 1.9) * 240, 0) or Vector(0, 0, 0)
  local targetPos = targetH:GetAbsOrigin() + offset
  local startPos = st.boss:GetAbsOrigin() + Vector(0, 0, 96)
  local endPos = targetPos + Vector(0, 0, 48)
  local windup = AA.CFG.miniBlastWindup
  local radius = AA.CFG.miniBlastRadius + (i - 1) * AA.CFG.miniBlastRadiusStep
  local damage = AA.CFG.miniBlastDamage + (i - 1) * AA.CFG.miniBlastDmgStep
  local startedAt = GameRules:GetGameTime()
  local hid = "aa_blast_" .. seriesId .. "_" .. i .. "_" .. math.floor(startedAt * 10)
  st.blastHazardIds[hid] = true
  if st.boss.FaceTowards then st.boss:FaceTowards(targetPos) end
  if i > 1 and st.boss.EmitSound then st.boss:EmitSound(AA.ASSETS.soundBlast) end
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
   teleFx = ParticleManager:CreateParticle(AA.ASSETS.telegraphFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(teleFx, 0, targetPos)
   ParticleManager:SetParticleControl(teleFx, 1, Vector(radius, 1, 1))
   mgr:trackParticle(teleFx)

   local speed = math.max(200, (targetPos - startPos):Length2D() / math.max(0.1, windup))
   projFx = ParticleManager:CreateParticle(AA.ASSETS.snowballFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(projFx, 0, startPos)
   ParticleManager:SetParticleControl(projFx, 1, endPos)
   ParticleManager:SetParticleControl(projFx, 2, Vector(speed, 0, 0))
   ParticleManager:SetParticleControl(projFx, 3, startPos)
   mgr:trackParticle(projFx)
  end
  local function releaseCastFx()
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
  local shotActive = true
  mgr:trackTimer(function()
   shotActive = false
   releaseCastFx()
   clearShotHazard("aa_blast_aborted")
  end)
  Driver.think(mgr, st, DoUniqueString("aa_blast"), function()
   if not active or not shotActive or not isAlive(st.boss) then
    releaseCastFx()
    clearShotHazard("aa_blast_cancelled")
    return nil
   end
   local elapsed = GameRules:GetGameTime() - startedAt
   if elapsed < windup then
    local frac = math.max(0, math.min(1, elapsed / windup))
    local cur = startPos + (endPos - startPos) * frac
    if projFx and ParticleManager then
     ParticleManager:SetParticleControl(projFx, 0, cur)
     ParticleManager:SetParticleControl(projFx, 3, cur)
    end
    return 0.05
   end
   releaseCastFx()
   clearShotHazard("aa_blast_impact")
   if ParticleManager then
    local fx = ParticleManager:CreateParticle(AA.ASSETS.blastFx, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(fx, 0, targetPos)
    ParticleManager:ReleaseParticleIndex(fx)
   end
   for _, h in pairs(mgr.team or {}) do
    if isAlive(h) and (h:GetAbsOrigin() - targetPos):Length2D() <= radius then
     -- Strictly NO shatter instant-kill threshold per R6 §2.4.4!
     Driver.damage({ victim = h, attacker = st.boss, damage = damage, damage_type = DAMAGE_TYPE_MAGICAL })
     h:AddNewModifier(st.boss, nil, "modifier_wc_aa_no_heal", { duration = AA.CFG.noHealDuration })
     AA.addBoneChill(st.boss, h, AA.CFG.boneChillStacksPerHit)
    end
   end
   return nil
  end, 0.05)
 end

 -- Sequential escalating 1..5 series (KB §2.4.4): shot 1 launches immediately, shots 2..N stagger cleanly.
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
 PrecacheResource("particle", AA.ASSETS.snowballFx, ctx)
 PrecacheResource("particle", AA.ASSETS.telegraphFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_ancient_apparition.vsndevts", ctx)
end

function AA.init()
 Registry.register({
  id = "boss_ancient_apparition",
  title = "Древний Призрак (Ancient Apparition)",
  kind = "boss",
  duration = AA.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local boss = CreateUnitByName(AA.CFG.unitName, c + Vector(0, 650, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "ancient_apparition"
   boss.wcCategory = "boss"
   mgr:trackEntity(boss, "boss_aa")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   encState.aaState = { boss = boss, snowmen = {}, blastHazardIds = {}, blastSeq = 0, lastPhase = "phase_1", nextActionAt = GameRules:GetGameTime() + 2.5, nextVortexTick = GameRules:GetGameTime() + 1.0 }
   Driver.register(mgr,{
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
    clearBlastHazards(mgr, st, "aa_boss_died")
    cleanupSnowmen(mgr, st, "aa_boss_died")
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("ancient_apparition")
   local targets=Driver.tick(mgr,bState,world,now)
   local pCfg = AA.getPhaseConfig(bState and bState.phase)
   if bState and bState.phase ~= st.lastPhase then
    st.lastPhase = bState.phase
    if bState.patterns then
     if bState.patterns.mini_ice_blast then bState.patterns.mini_ice_blast.cooldown = pCfg.blastCooldown end
     if bState.patterns.snowman_vortex then bState.patterns.snowman_vortex.cooldown = pCfg.vortexCooldown end
    end
   end
   -- Snowman periodic snowball attacks (KB §2.4.4)
   for _, rec in ipairs(st.snowmen) do
    if isAlive(rec.unit) and now >= (rec.nextSnowballAt or 0) then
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
   -- Tick Ice Vortices & enforce 2.0s linger after Snowman death
   if now >= st.nextVortexTick then
    st.nextVortexTick = now + 0.5
    for i = #st.snowmen, 1, -1 do
     local rec = st.snowmen[i]
     local alive = isAlive(rec.unit)
     if not alive and not rec.deadAt then rec.deadAt = now end
     if rec.deadAt and now - rec.deadAt >= AA.CFG.vortexLinger then
      mgr.objects:removeHazard(rec.vortexId, "vortex_linger_ended")
      if rec.fx and ParticleManager then
       mgr:releaseParticle(rec.fx)
       rec.fx = nil
      end
      table.remove(st.snowmen, i)
     else
      for _, h in pairs(mgr.team or {}) do
       if isAlive(h) and (h:GetAbsOrigin() - rec.pos):Length2D() <= AA.CFG.vortexRadius then
        Driver.damage({ victim = h, attacker = st.boss, damage = AA.CFG.vortexSlowDamage * 0.5, damage_type = DAMAGE_TYPE_MAGICAL })
        AA.addBoneChill(st.boss, h, 2)
       end
      end
     end
    end
   end
   if not targets or now < st.nextActionAt then return end
   local patId,hint=Driver.choose(mgr,bState,world,now,targets)
   if not patId then return end
   st.nextActionAt = now + pCfg.actionInterval
   Driver.issue(mgr,bState,patId,hint.target,function()
   if patId == "snowman_vortex" then
    local p = hint and hint.pos and Vector(hint.pos.x, hint.pos.y, hint.pos.z) or nil
    return AA.spawnSnowmanVortex(mgr, st, p)
   elseif patId == "mini_ice_blast" then
    return AA.castMiniIceBlasts(mgr, st)
   end
   end)
  end,
  onCleanup = function(mgr, encState)
   clearBlastHazards(mgr, encState.aaState, "aa_encounter_cleanup")
   cleanupSnowmen(mgr, encState.aaState, "aa_encounter_cleanup")
   encState.aaState = nil
  end,
 })
end

return AA
