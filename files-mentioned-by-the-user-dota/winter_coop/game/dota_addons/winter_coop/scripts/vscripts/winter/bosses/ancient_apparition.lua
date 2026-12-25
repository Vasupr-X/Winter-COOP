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
 miniBlastRadius = 260, -- [П]
 miniBlastDamage = 240, -- [П]
 noHealDuration = 6.0, -- [П] (strictly NO shatter kill!)
 boneChillStacksPerHit = 5, -- 4 hits -> 20 stacks [П]
 boneChillThreshold = 20, -- R6 §2.4.4: 20 stacks trigger Cold Feet
 boneChillDpsPerStack = 3, -- Periodic DoT per stack (non-self-stacking) [П]
 coldFeetDuration = 4.0,
 coldFeetBreakDist = 740,
 coldFeetFreeze = 3.0,
}

AA.ASSETS = {
 vortexFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_vortex.vpcf",
 blastFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_explode.vpcf",
 snowballFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_base_attack.vpcf",
 telegraphFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundVortex = "Hero_Ancient_Apparition.IceVortexCast",
 soundBlast = "Hero_Ancient_Apparition.IceBlast.Target",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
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
 local count = countOverride or AA.miniBlastCountForHp(hpPct)
 local heroes = {}
 for _, h in pairs(mgr.team or {}) do
  if isAlive(h) then heroes[#heroes + 1] = h end
 end
 if #heroes == 0 then return false end
 if st.boss.EmitSound then st.boss:EmitSound(AA.ASSETS.soundBlast) end
 local now = GameRules:GetGameTime()
 for i = 1, count do
  local targetH = heroes[((i - 1) % #heroes) + 1]
  local offset = i > #heroes and Vector(math.cos(i * 1.9) * 240, math.sin(i * 1.9) * 240, 0) or Vector(0, 0, 0)
  local targetPos = targetH:GetAbsOrigin() + offset
  local startPos = st.boss:GetAbsOrigin() + Vector(0, 0, 96)
  local endPos = targetPos + Vector(0, 0, 48)
  local windup = AA.CFG.miniBlastWindup
  mgr.objects:registerHazard({
   id = "aa_blast_" .. i .. "_" .. math.floor(now * 10),
   kind = "aa_mini_ice_blast",
   shape = "circle",
   pos = { x = targetPos.x, y = targetPos.y, z = targetPos.z },
   radius = AA.CFG.miniBlastRadius,
   telegraph = true,
   severity = 3,
   expiresAt = now + windup,
  })
  local teleFx = nil
  local projFx = nil
  if ParticleManager then
   teleFx = ParticleManager:CreateParticle(AA.ASSETS.telegraphFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(teleFx, 0, targetPos)
   ParticleManager:SetParticleControl(teleFx, 1, Vector(AA.CFG.miniBlastRadius, 1, 1))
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
  local active = true
  local startedAt = now
  mgr:trackTimer(function()
   active = false
   releaseCastFx()
  end)
  Driver.think(mgr, st, DoUniqueString("aa_blast"), function()
   if not active or not isAlive(st.boss) then
    releaseCastFx()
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
   if ParticleManager then
    local fx = ParticleManager:CreateParticle(AA.ASSETS.blastFx, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(fx, 0, targetPos)
    ParticleManager:ReleaseParticleIndex(fx)
   end
   for _, h in pairs(mgr.team or {}) do
    if isAlive(h) and (h:GetAbsOrigin() - targetPos):Length2D() <= AA.CFG.miniBlastRadius then
     -- Strictly NO shatter instant-kill threshold per R6 §2.4.4!
     Driver.damage({ victim = h, attacker = st.boss, damage = AA.CFG.miniBlastDamage, damage_type = DAMAGE_TYPE_MAGICAL })
     h:AddNewModifier(st.boss, nil, "modifier_wc_aa_no_heal", { duration = AA.CFG.noHealDuration })
     AA.addBoneChill(st.boss, h, AA.CFG.boneChillStacksPerHit)
    end
   end
   return nil
  end, 0.05)
 end
 Trace.log("boss", 2, "AA_MINI_BLASTS", "count=" .. count)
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
   encState.aaState = { boss = boss, snowmen = {}, nextActionAt = GameRules:GetGameTime() + 2.5, nextVortexTick = GameRules:GetGameTime() + 1.0 }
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
     { id = "snowman_vortex", cooldown = 11, priority = 1.8 },
     { id = "mini_ice_blast", cooldown = 8, priority = 1.7, major = true, prefersRanged = true },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.aaState
   if not st then return end
   if not isAlive(st.boss) then
    cleanupSnowmen(mgr, st, "aa_boss_died")
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("ancient_apparition")
   local targets=Driver.tick(mgr,bState,world,now)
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
   st.nextActionAt = now + 3.6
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
   cleanupSnowmen(mgr, encState.aaState, "aa_encounter_cleanup")
   encState.aaState = nil
  end,
 })
end

return AA
