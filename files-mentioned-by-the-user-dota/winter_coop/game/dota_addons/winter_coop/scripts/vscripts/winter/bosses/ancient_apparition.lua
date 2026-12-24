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
 vortexRadius = 300, -- [П]
 vortexLinger = 2.0, -- R6 §2.4.4: Ice Vortex remains 2s after Snowman dies
 vortexSlowDamage = 65, -- [П]
 miniBlastWindup = 1.45, -- [П]
 miniBlastRadius = 260, -- [П]
 miniBlastDamage = 240, -- [П]
 noHealDuration = 6.0, -- [П] (strictly NO shatter kill!)
 boneChillStacksPerHit = 5, -- 4 hits -> 20 stacks [П]
 boneChillThreshold = 20, -- R6 §2.4.4: 20 stacks trigger Cold Feet
 coldFeetDuration = 4.0,
 coldFeetBreakDist = 740,
 coldFeetFreeze = 3.0,
}

AA.ASSETS = {
 vortexFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_vortex.vpcf",
 blastFx = "particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_explode.vpcf",
 soundVortex = "Hero_Ancient_Apparition.IceVortexCast",
 soundBlast = "Hero_Ancient_Apparition.IceBlast.Target",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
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
  or hero:AddNewModifier(boss, nil, "modifier_wc_bone_chill", { duration = 12.0 })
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

function AA.spawnSnowmanVortex(mgr, st, pos)
 if not st or not isAlive(st.boss) then return false end
 pos = pos or (st.boss:GetAbsOrigin() + RandomVector(450))
 if st.boss.EmitSound then st.boss:EmitSound(AA.ASSETS.soundVortex) end
 local sm = CreateUnitByName(AA.CFG.snowmanUnitName, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
 if not sm or sm:IsNull() then return false end
 sm.winterFoe = true
 sm.wc = "aa_snowman"
 sm:SetMaxHealth(AA.CFG.snowmanSegments)
 sm:SetHealth(AA.CFG.snowmanSegments)
 mgr:trackEntity(sm, "aa_snowman")

 local vid = "aa_vortex_" .. tostring(sm:entindex())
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
  id = "obj_" .. vid,
  kind = "aa_snowman",
  entity = sm,
  pos = { x = pos.x, y = pos.y, z = pos.z },
  hpSegments = AA.CFG.snowmanSegments,
 })
 st.snowmen[#st.snowmen + 1] = { unit = sm, pos = pos, vortexId = vid, fx = fx, deadAt = nil }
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
  mgr.objects:registerHazard({
   id = "aa_blast_" .. i .. "_" .. math.floor(now * 10),
   kind = "aa_mini_ice_blast",
   shape = "circle",
   pos = { x = targetPos.x, y = targetPos.y, z = targetPos.z },
   radius = AA.CFG.miniBlastRadius,
   telegraph = true,
   severity = 3,
   expiresAt = now + AA.CFG.miniBlastWindup,
  })
  local active = true
  mgr:trackTimer(function() active = false end)
  st.boss:SetContextThink(DoUniqueString("aa_blast"), function()
   if not active or not isAlive(st.boss) then return nil end
   if ParticleManager then
    local fx = ParticleManager:CreateParticle(AA.ASSETS.blastFx, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(fx, 0, targetPos)
    ParticleManager:ReleaseParticleIndex(fx)
   end
   for _, h in pairs(mgr.team or {}) do
    if isAlive(h) and (h:GetAbsOrigin() - targetPos):Length2D() <= AA.CFG.miniBlastRadius then
     -- Strictly NO shatter instant-kill threshold per R6 §2.4.4!
     ApplyDamage({ victim = h, attacker = st.boss, damage = AA.CFG.miniBlastDamage, damage_type = DAMAGE_TYPE_MAGICAL })
     h:AddNewModifier(st.boss, nil, "modifier_wc_aa_no_heal", { duration = AA.CFG.noHealDuration })
     AA.addBoneChill(st.boss, h, AA.CFG.boneChillStacksPerHit)
    end
   end
   return nil
  end, AA.CFG.miniBlastWindup)
 end
 Trace.log("boss", 2, "AA_MINI_BLASTS", "count=" .. count)
 return true
end

function AA.precache(ctx)
 PrecacheUnitByNameSync(AA.CFG.unitName, ctx)
 PrecacheUnitByNameSync(AA.CFG.snowmanUnitName, ctx)
 PrecacheResource("particle", AA.ASSETS.vortexFx, ctx)
 PrecacheResource("particle", AA.ASSETS.blastFx, ctx)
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
   mgr.bosses:registerBoss({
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
   if not st or not isAlive(st.boss) then return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = (world and world.time) or GameRules:GetGameTime()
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
       ParticleManager:DestroyParticle(rec.fx, false)
       ParticleManager:ReleaseParticleIndex(rec.fx)
      end
      table.remove(st.snowmen, i)
     else
      for _, h in pairs(mgr.team or {}) do
       if isAlive(h) and (h:GetAbsOrigin() - rec.pos):Length2D() <= AA.CFG.vortexRadius then
        ApplyDamage({ victim = h, attacker = st.boss, damage = AA.CFG.vortexSlowDamage * 0.5, damage_type = DAMAGE_TYPE_MAGICAL })
        AA.addBoneChill(st.boss, h, 2)
       end
      end
     end
    end
   end
   if now < st.nextActionAt then return end
   local bState = mgr.bosses:getBoss("ancient_apparition")
   local eligible = mgr.bosses:getEligiblePatterns("ancient_apparition", now)
   local patId, hint = mgr.director:selectBossAttack(bState, eligible, { manager = mgr }, world)
   if not patId then return end
   mgr.bosses:markPatternUsed("ancient_apparition", patId, now)
   st.nextActionAt = now + 3.6
   if patId == "snowman_vortex" then
    local p = hint and hint.pos and Vector(hint.pos.x, hint.pos.y, hint.pos.z) or nil
    AA.spawnSnowmanVortex(mgr, st, p)
   elseif patId == "mini_ice_blast" then
    AA.castMiniIceBlasts(mgr, st)
   end
  end,
  onCleanup = function(mgr, encState)
   encState.aaState = nil
  end,
 })
end

return AA
