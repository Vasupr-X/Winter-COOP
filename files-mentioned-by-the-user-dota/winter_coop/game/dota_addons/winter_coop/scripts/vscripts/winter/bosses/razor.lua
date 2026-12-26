local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.7 Boss: Razor
-- 8 Perimeter Generators, untargetable Static Link stealing damage to Razor,
-- synchronized Plasma Fields (boss + active generators), and Chained Basic Attack
-- with D/N damage redistribution across N live generators.
-- STRICTLY NO Eye of the Storm per approved R6 spec!
local ArenaCfg = require("winter.arena_cfg")
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")
local BossImmunity = require("winter.boss_immunity")

local Razor = {}

Razor.CFG = {
 unitName = "npc_winter_razor_boss",
 generatorUnitName = "npc_winter_razor_generator",
 duration = 300,
 generatorCount = 8, -- R6 §2.4.7: 8 perimeter generators
 generatorOrbitRadius = 1150, -- [П]
 generatorZoneRadius = 480, -- [П] visible generator zone radius (slight adjacent overlap for multi-hit test)
 generatorHp = 1200, -- [П]
 staticLinkBreakDist = 760, -- [П]
 staticLinkDuration = 7.0,
 staticLinkStealPerSec = 24,
 plasmaRadius = 680, -- [П]
 plasmaGenRadius = 360, -- [П]
 plasmaWindup = 1.1,
 plasmaDamage = 210,
 chainAttackDamage = 360, -- base D redistributed as D / N across N live generators!
}

Razor.ASSETS = {
 plasmaFx = "particles/units/heroes/hero_razor/razor_plasmafield.vpcf",
 linkFx = "particles/units/heroes/hero_razor/razor_static_link.vpcf",
 chainFx = "particles/units/heroes/hero_razor/razor_base_attack_impact.vpcf",
 zoneFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundPlasma = "Ability.PlasmaField",
 soundLink = "Ability.static.start",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function stopLinkSound(caster)
 if not caster or caster:IsNull() then return end
 if caster.StopSound then pcall(function() caster:StopSound(Razor.ASSETS.soundLink) end) end
 if StopSoundOn then pcall(StopSoundOn, Razor.ASSETS.soundLink, caster) end
end

local function stopRazorSounds(boss)
 if not boss or boss:IsNull() then return end
 for _, snd in ipairs({ Razor.ASSETS.soundLink, Razor.ASSETS.soundPlasma }) do
  if boss.StopSound then pcall(function() boss:StopSound(snd) end) end
  if StopSoundOn then pcall(StopSoundOn, snd, boss) end
 end
end

local function orbitRadius()
 local bs = ArenaCfg.active().bossSpawns
 return (bs and bs.razorOrbitRadius) or Razor.CFG.generatorOrbitRadius
end

local function zoneRadius()
 local bs = ArenaCfg.active().bossSpawns
 return (bs and bs.razorZoneRadius) or Razor.CFG.generatorZoneRadius
end

local function clearPlasmaFx(mgr, st, fxList)
 if fxList then
  for i = #fxList, 1, -1 do
   local fx = fxList[i]
   fxList[i] = nil
   if fx and st and st.plasmaFx then st.plasmaFx[fx] = nil end
   if fx and mgr and mgr.releaseParticle then mgr:releaseParticle(fx) end
  end
  return
 end
 if st and st.plasmaFx then
  local ids = {}
  for fx in pairs(st.plasmaFx) do ids[#ids + 1] = fx end
  st.plasmaFx = {}
  for i = 1, #ids do
   if mgr and mgr.releaseParticle then mgr:releaseParticle(ids[i]) end
  end
 end
end

local function clearPlasmaHazards(mgr, st, reason, onlyIds)
 if not mgr or not mgr.objects then return end
 if onlyIds then
  for i = 1, #onlyIds do
   local hid = onlyIds[i]
   if st and st.plasmaHazardIds then st.plasmaHazardIds[hid] = nil end
   mgr.objects:removeHazard(hid, reason or "razor_plasma_cleared")
  end
  return
 end
 local ids = {}
 local seen = {}
 if st and st.plasmaHazardIds then
  for hid in pairs(st.plasmaHazardIds) do
   if not seen[hid] then
    seen[hid] = true
    ids[#ids + 1] = hid
   end
  end
 end
 for _, h in ipairs(mgr.objects:getHazards({ kind = "razor_plasma_field" }) or {}) do
  if h and h.id and not seen[h.id] then
   seen[h.id] = true
   ids[#ids + 1] = h.id
  end
 end
 for i = 1, #ids do
  mgr.objects:removeHazard(ids[i], reason or "razor_plasma_cleared")
 end
 if st then st.plasmaHazardIds = {} end
end

-- Pure-Lua testable D/N power redistribution helper (KB §2.4.7).
-- N = liveGenCount; returns D / N when N > 0, and 0 when N <= 0 (no ghost hits, no div-by-zero).
function Razor.computeChainDamage(totalDamage, liveGenCount)
 local n = math.floor(tonumber(liveGenCount) or 0)
 if n <= 0 then return 0 end
 return (tonumber(totalDamage) or Razor.CFG.chainAttackDamage) / n
end

function Razor.spawnGenerators(mgr, st)
 st.generators = {}
 st.genZoneFx = {}
 st.genObjIds = {}
 local c = st.center
 local oR = orbitRadius()
 local zR = zoneRadius()
 for i = 1, Razor.CFG.generatorCount do
  local ang = (i - 1) / Razor.CFG.generatorCount * math.pi * 2
  local pos = Vector(c.x + math.cos(ang) * oR, c.y + math.sin(ang) * oR, c.z or 0)
  local g = CreateUnitByName(Razor.CFG.generatorUnitName, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
  if g and not g:IsNull() then
   g.winterFoe = true
   g.wc = "razor_generator"
   g:SetMaxHealth(Razor.CFG.generatorHp)
   g:SetHealth(Razor.CFG.generatorHp)
   mgr:trackEntity(g, "razor_generator")
   local objId = "razor_gen_" .. i
   mgr.objects:registerObject({
    id = objId,
    kind = "razor_generator",
    entity = g,
    pos = { x = pos.x, y = pos.y, z = pos.z },
    radius = zR,
   })
   local zfx = nil
   if ParticleManager then
    zfx = ParticleManager:CreateParticle(Razor.ASSETS.zoneFx, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(zfx, 0, pos)
    ParticleManager:SetParticleControl(zfx, 1, Vector(zR, 1, 1))
    mgr:trackParticle(zfx)
   end
   st.genZoneFx[g] = zfx
   st.genObjIds[g] = objId
   st.generators[#st.generators + 1] = g
  end
 end
 Trace.log("boss", 2, "RAZOR_GENERATORS", "count=" .. #st.generators)
 return #st.generators
end

local function isGenFree(st, g)
 if not isAlive(g) then return false end
 if st.activeLinkGens and st.activeLinkGens[g] then return false end
 if g.HasModifier and g:HasModifier("modifier_wc_razor_gen_channeling") then return false end
 return true
end

-- Strictly selects a FREE alive generator whose zone covers `target` (KB §2.4.7: no boss fallback, no double-cast on busy generator).
local function pickLinkCaster(st, target)
 if not st or not isAlive(target) then return nil end
 local tPos = target:GetAbsOrigin()
 local zR = zoneRadius()
 local bestFree, bestFreeDist = nil, math.huge
 for _, g in ipairs(st.generators or {}) do
  if isGenFree(st, g) then
   local d = (g:GetAbsOrigin() - tPos):Length2D()
   if d <= zR and d < bestFreeDist then
    bestFreeDist = d
    bestFree = g
   end
  end
 end
 return bestFree
end

-- Finds a valid (freeGenerator, aliveHero) pair where the hero stands inside the generator's zone.
function Razor.findValidLinkPair(st, world, preferredTarget, team)
 if not st then return nil, nil end
 if isAlive(preferredTarget) then
  local g = pickLinkCaster(st, preferredTarget)
  if g then return g, preferredTarget end
 end
 local zR = zoneRadius()
 local bestGen, bestHero, bestDist = nil, nil, math.huge
 local function checkHero(h)
  if not isAlive(h) then return end
  local hPos = h:GetAbsOrigin()
  for _, g in ipairs(st.generators or {}) do
   if isGenFree(st, g) then
    local d = (g:GetAbsOrigin() - hPos):Length2D()
    if d <= zR and d < bestDist then
     bestDist = d
     bestGen = g
     bestHero = h
    end
   end
  end
 end
 if world and world.heroes then
  for _, hr in ipairs(world.heroes) do
   if hr and hr.alive ~= false then checkHero(hr.entity) end
  end
 end
 if not bestGen and team then
  for _, h in pairs(team) do
   checkHero(h)
  end
 end
 return bestGen, bestHero
end

function Razor.castStaticLink(mgr, st, target, world)
 if not st or not isAlive(st.boss) then return false end
 local caster, chosenTarget = Razor.findValidLinkPair(st, world, target, mgr and mgr.team)
 if not caster or not chosenTarget then return false end
 target = chosenTarget
 st.activeLinkGens = st.activeLinkGens or {}
 st.activeLinkGens[caster] = true
 local objId = st.genObjIds and st.genObjIds[caster] or nil
 if caster.AddNewModifier then
  caster:AddNewModifier(st.boss, nil, "modifier_wc_razor_gen_channeling", { duration = Razor.CFG.staticLinkDuration + 0.5 })
 end
 if objId and mgr.objects then
  mgr.objects:updateObjectState(objId, { state = "channeling", targetable = false })
 end
 if caster.EmitSound then caster:EmitSound(Razor.ASSETS.soundLink) end
 local endsAt = GameRules:GetGameTime() + Razor.CFG.staticLinkDuration
 local linkDur = Razor.CFG.staticLinkDuration + 6
 local debuff = target:FindModifierByName("modifier_wc_razor_link")
  or target:AddNewModifier(st.boss, nil, "modifier_wc_razor_link", { duration = linkDur })
 if debuff and not debuff:IsNull() and debuff.SetDuration then debuff:SetDuration(linkDur, true) end
 -- Stolen damage ALWAYS transfers to Razor (st.boss), never the channeling generator (KB §2.4.7).
 local buff = st.boss:FindModifierByName("modifier_wc_razor_link_buff")
  or st.boss:AddNewModifier(st.boss, nil, "modifier_wc_razor_link_buff", { duration = linkDur })
 if buff and not buff:IsNull() and buff.SetDuration then buff:SetDuration(linkDur, true) end
 local fx = nil
 if ParticleManager then
  fx = ParticleManager:CreateParticle(Razor.ASSETS.linkFx, PATTACH_POINT_FOLLOW, caster)
  ParticleManager:SetParticleControlEnt(fx, 0, caster, PATTACH_POINT_FOLLOW, "attach_hitloc", caster:GetAbsOrigin(), true)
  ParticleManager:SetParticleControlEnt(fx, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target:GetAbsOrigin(), true)
  mgr:trackParticle(fx)
 end
 local linkRec = { caster = caster, objId = objId, cleaned = false }
 local function endLink()
  if linkRec.cleaned then return end
  linkRec.cleaned = true
  if st.activeLinkGens then st.activeLinkGens[caster] = nil end
  if fx then
   mgr:releaseParticle(fx)
   fx = nil
  end
  stopLinkSound(caster)
  if caster and not caster:IsNull() and caster.RemoveModifierByName then
   caster:RemoveModifierByName("modifier_wc_razor_gen_channeling")
  end
  if objId and mgr.objects and isAlive(caster) then
   mgr.objects:updateObjectState(objId, { state = "active", targetable = true })
  end
 end
 linkRec.endLink = endLink
 st.activeLinks = st.activeLinks or {}
 st.activeLinks[#st.activeLinks + 1] = linkRec
 local active = true
 mgr:trackTimer(function()
  active = false
  endLink()
 end)
 Driver.think(mgr,st,DoUniqueString("razor_link"), function()
  if not active or not isAlive(st.boss) or not isAlive(caster) or not isAlive(target) or GameRules:GetGameTime() >= endsAt
   or (caster:GetAbsOrigin() - target:GetAbsOrigin()):Length2D() > Razor.CFG.staticLinkBreakDist then
   endLink()
   return nil
  end
  local delta = math.floor(Razor.CFG.staticLinkStealPerSec * 0.5)
  if debuff and not debuff:IsNull() then debuff:SetStackCount(debuff:GetStackCount() + delta) end
  if buff and not buff:IsNull() then buff:SetStackCount(buff:GetStackCount() + delta) end
  return 0.5
 end, 0.5)
 Trace.log("boss", 2, "RAZOR_STATIC_LINK", "caster=" .. tostring(caster:GetUnitName()), "target=" .. tostring(target:GetUnitName()))
 return true
end

function Razor.castSyncedPlasmaField(mgr, st)
 if not st or not isAlive(st.boss) then return false end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
 if st.boss.EmitSound then st.boss:EmitSound(Razor.ASSETS.soundPlasma) end
 local sources = { { entity = st.boss, pos = st.boss:GetAbsOrigin(), radius = Razor.CFG.plasmaRadius } }
 for _, g in ipairs(st.generators or {}) do
  if isAlive(g) then
   sources[#sources + 1] = { entity = g, pos = g:GetAbsOrigin(), radius = Razor.CFG.plasmaGenRadius }
  end
 end
 local now = GameRules:GetGameTime()
 local windup = math.max(0.1, Razor.CFG.plasmaWindup)
 st.plasmaHazardIds = st.plasmaHazardIds or {}
 st.plasmaFx = st.plasmaFx or {}
 st.plasmaSeq = (st.plasmaSeq or 0) + 1
 local castHazardIds = {}
 local castFxList = {}
 for i, src in ipairs(sources) do
  local hid = "razor_plasma_" .. st.plasmaSeq .. "_" .. i .. "_" .. math.floor(now * 10)
  st.plasmaHazardIds[hid] = true
  castHazardIds[#castHazardIds + 1] = hid
  mgr.objects:registerHazard({
   id = hid,
   kind = "razor_plasma_field",
   shape = "circle",
   pos = { x = src.pos.x, y = src.pos.y, z = src.pos.z },
   radius = src.radius,
   telegraph = true,
   severity = 2,
   expiresAt = now + windup,
  })
  if ParticleManager then
   local fx = ParticleManager:CreateParticle(Razor.ASSETS.plasmaFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, src.pos)
   -- Synchronize expanding ring speed (CP1.x = radius / windup) with max radius (CP1.y).
   ParticleManager:SetParticleControl(fx, 1, Vector(src.radius / windup, src.radius, 1))
   mgr:trackParticle(fx)
   st.plasmaFx[fx] = true
   castFxList[#castFxList + 1] = fx
  end
 end
 local active = true
 mgr:trackTimer(function()
  active = false
  clearPlasmaFx(mgr, st, castFxList)
  clearPlasmaHazards(mgr, st, "plasma_aborted", castHazardIds)
 end)
 Driver.think(mgr,st,DoUniqueString("razor_plasma"), function()
  if not active or not isAlive(st.boss) then
   clearPlasmaFx(mgr, st, castFxList)
   clearPlasmaHazards(mgr, st, "razor_boss_died", castHazardIds)
   return nil
  end
  clearPlasmaFx(mgr, st, castFxList)
  clearPlasmaHazards(mgr, st, "plasma_detonated", castHazardIds)
  local hitOnce = {}
  for _, src in ipairs(sources) do
   if isAlive(src.entity) then
    for id, h in pairs(mgr.team or {}) do
     if isAlive(h) and not hitOnce[id] and (h:GetAbsOrigin() - src.pos):Length2D() <= src.radius then
      hitOnce[id] = true
      Driver.damage({ victim = h, attacker = st.boss, damage = Razor.CFG.plasmaDamage, damage_type = DAMAGE_TYPE_MAGICAL })
     end
    end
   end
  end
  return nil
 end, windup)
 Trace.log("boss", 2, "RAZOR_PLASMA_FIELD", "sources=" .. #sources)
 return true
end

-- KB §2.4.7: Chained Basic Attack triggers ONLY when primaryTarget is inside >=1 live generator zone.
-- Every alive generator strikes every alive hero inside its own zone for D / N (overlapping zones hit multiple times, no recursion).
function Razor.fireChainedAttack(mgr, st, primaryTarget)
 if not st or st._chainFiring or not isAlive(st.boss) or not isAlive(primaryTarget) then return false, 0 end
 local liveGens = {}
 for _, g in ipairs(st.generators or {}) do
  if isAlive(g) then liveGens[#liveGens + 1] = g end
 end
 local liveCount = #liveGens
 if liveCount == 0 then return false, 0 end
 local zR = zoneRadius()
 local primaryPos = primaryTarget:GetAbsOrigin()
 local inAnyZone = false
 for _, g in ipairs(liveGens) do
  if (primaryPos - g:GetAbsOrigin()):Length2D() <= zR then
   inAnyZone = true
   break
  end
 end
 if not inAnyZone then return false, 0 end
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_ATTACK) end
 local buff = st.boss:FindModifierByName("modifier_wc_razor_link_buff")
 local bonus = buff and not buff:IsNull() and buff:GetStackCount() or 0
 local perGenDmg = Razor.computeChainDamage(Razor.CFG.chainAttackDamage + bonus, liveCount)
 if perGenDmg <= 0 then return false, 0 end
 st._chainFiring = true
 local hits = 0
 local ok, err = pcall(function()
  for _, g in ipairs(liveGens) do
   local gPos = g:GetAbsOrigin()
   for _, h in pairs(mgr.team or {}) do
    if isAlive(h) and (h:GetAbsOrigin() - gPos):Length2D() <= zR then
     hits = hits + 1
     if ParticleManager then
      local beam = ParticleManager:CreateParticle(Razor.ASSETS.linkFx, PATTACH_POINT_FOLLOW, g)
      ParticleManager:SetParticleControlEnt(beam, 0, g, PATTACH_POINT_FOLLOW, "attach_hitloc", gPos, true)
      ParticleManager:SetParticleControlEnt(beam, 1, h, PATTACH_POINT_FOLLOW, "attach_hitloc", h:GetAbsOrigin(), true)
      mgr:trackParticle(beam)
      local function releaseBeam()
       if beam then
        mgr:releaseParticle(beam)
        beam = nil
       end
      end
      mgr:trackTimer(releaseBeam)
      Driver.think(mgr, st, DoUniqueString("razor_chain_beam"), function()
       releaseBeam()
       return nil
      end, 0.35)

      local hit = ParticleManager:CreateParticle(Razor.ASSETS.chainFx, PATTACH_ABSORIGIN_FOLLOW, h)
      ParticleManager:SetParticleControlEnt(hit, 0, h, PATTACH_POINT_FOLLOW, "attach_hitloc", h:GetAbsOrigin(), true)
      ParticleManager:ReleaseParticleIndex(hit)
     end
     Driver.damage({ victim = h, attacker = st.boss, damage = perGenDmg, damage_type = DAMAGE_TYPE_PHYSICAL })
    end
   end
  end
 end)
 st._chainFiring = false
 if not ok then error(err) end
 Trace.log("boss", 2, "RAZOR_CHAIN_ATTACK", "gens=" .. liveCount, "hits=" .. hits, "perGen=" .. math.floor(perGenDmg))
 return true, perGenDmg
end

function Razor.precache(ctx)
 PrecacheResource("particle", Razor.ASSETS.chainFx, ctx)
 PrecacheUnitByNameSync(Razor.CFG.unitName, ctx)
 PrecacheUnitByNameSync(Razor.CFG.generatorUnitName, ctx)
 PrecacheResource("particle", Razor.ASSETS.plasmaFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.linkFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.zoneFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_razor.vsndevts", ctx)
end

function Razor.init()
 Registry.register({
  id = "boss_razor",
  title = "Рейзор (Razor)",
  kind = "boss",
  duration = Razor.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local spawnY = (ArenaCfg.active().bossSpawns and ArenaCfg.active().bossSpawns.defaultOffsetY) or 620
   local boss = CreateUnitByName(Razor.CFG.unitName, c + Vector(0, spawnY, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "razor"
   boss.wcCategory = "boss"
   BossImmunity.apply(boss)
   mgr:trackEntity(boss, "boss_razor")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local st = {
    boss = boss,
    center = { x = c.x, y = c.y, z = c.z },
    generators = {},
    genZoneFx = {},
    genObjIds = {},
    activeLinks = {},
    activeLinkGens = {},
    plasmaHazardIds = {},
    plasmaFx = {},
    plasmaSeq = 0,
    nextActionAt = GameRules:GetGameTime() + 2.5,
   }
   Razor.spawnGenerators(mgr, st)
   boss.wcOnAttackLanded = function(victim)
    Razor.fireChainedAttack(mgr, st, victim)
   end
   if boss.AddNewModifier then
    boss:AddNewModifier(boss, nil, "modifier_wc_razor_chain_proc", {})
   end
   encState.razorState = st
   Driver.register(mgr,{
    id = "razor",
    kind = "razor",
    entity = boss,
    phases = { { id = "storm_grid", minHpPct = 0 } },
    -- Strictly NO Eye of the Storm per R6 §2.4.7!
    patterns = {
     {
      id = "static_link",
      cooldown = 11,
      priority = 1.8,
      canExecute = function(_, world)
       local g, h = Razor.findValidLinkPair(st, world, nil, mgr.team)
       return g ~= nil and h ~= nil
      end,
     },
     { id = "synced_plasma_field", cooldown = 9, priority = 1.9, major = true },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.razorState
   if not st then return end
   -- Release ground zone rings and any active Static Link tether as soon as a generator dies
   if st.genZoneFx then
    for _, g in ipairs(st.generators or {}) do
     if not isAlive(g) and st.genZoneFx[g] then
      mgr:releaseParticle(st.genZoneFx[g])
      st.genZoneFx[g] = nil
     end
    end
   end
   if st.activeLinks then
    for i = #st.activeLinks, 1, -1 do
     local rec = st.activeLinks[i]
     if not rec or rec.cleaned then
      table.remove(st.activeLinks, i)
     elseif not isAlive(rec.caster) then
      if rec.endLink then rec.endLink() end
      table.remove(st.activeLinks, i)
     end
    end
   end
   if not isAlive(st.boss) then
    clearPlasmaFx(mgr, st)
    clearPlasmaHazards(mgr, st, "razor_boss_died")
    for _, rec in ipairs(st.activeLinks or {}) do
     if rec.endLink then rec.endLink() end
    end
    st.activeLinks = {}
    st.activeLinkGens = {}
    stopRazorSounds(st.boss)
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("razor")
   local targets=Driver.tick(mgr,bState,world,now)
   if not targets or now < st.nextActionAt then return end
   local patId,hint=Driver.choose(mgr,bState,world,now,targets)
   if not patId then return end
   st.nextActionAt = now + 3.8
   Driver.issue(mgr,bState,patId,hint.target,function()
   if patId == "static_link" then
    return Razor.castStaticLink(mgr, st, hint and hint.target, world)
   elseif patId == "synced_plasma_field" then
    return Razor.castSyncedPlasmaField(mgr, st)
   end
   end)
  end,
  onCleanup = function(mgr, encState)
   local st = encState.razorState
   if st then
    clearPlasmaFx(mgr, st)
    clearPlasmaHazards(mgr, st, "razor_cleanup")
    for _, rec in ipairs(st.activeLinks or {}) do
     if rec.endLink then rec.endLink() end
    end
    st.activeLinks = {}
    st.activeLinkGens = {}
    if st.boss and not st.boss:IsNull() then
     st.boss.wcOnAttackLanded = nil
    end
    stopRazorSounds(st.boss)
    if st.genZoneFx then
     for g, zfx in pairs(st.genZoneFx) do
      if zfx then mgr:releaseParticle(zfx) end
      st.genZoneFx[g] = nil
     end
    end
   end
   encState.razorState = nil
  end,
 })
end

return Razor
