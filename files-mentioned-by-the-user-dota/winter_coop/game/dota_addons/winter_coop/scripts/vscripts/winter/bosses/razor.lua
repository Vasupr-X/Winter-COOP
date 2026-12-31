local Driver = require("winter.bosses.cast_driver")
-- R6 §2.4.7 Boss: Razor
-- 8 Perimeter Generators, untargetable Static Link (with visible magnetic shield & color swap)
-- stealing damage to Razor, expanding+contracting annulus synchronized Plasma Fields (independent per-ring hits
-- + distance scaling + slow), generator destruction burst + N->N-1 overload surge, and Chained Basic Attack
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
 genShieldRadius = 145, -- visible Static Link protection dome radius
 staticLinkBreakBuffer = 250, -- breakDist = zoneRadius() + staticLinkBreakBuffer (scales with enlarged_9000!)
 staticLinkDuration = 7.0,
 staticLinkStealPerSec = 24,
 -- Expanding + contracting Plasma Field annulus (KB §2.4.7)
 plasmaRadius = 680, -- [П]
 plasmaGenRadius = 360, -- [П]
 plasmaWindup = 1.1, -- outward leg duration (0 -> R)
 plasmaContractTime = 1.1, -- inward leg duration (R -> 0); totalTime = 2.2s
 plasmaStepDt = 0.03,
 plasmaBandHalfWidth = 95, -- annulus thickness |dist - curR| <= bandHalfWidth
 plasmaMinDamage = 60,
 plasmaDamage = 210, -- boss max damage near outer edge
 plasmaGenMinDamage = 40,
 plasmaGenMaxDamage = 140,
 plasmaSlowDur = 1.5,
 plasmaSlowPct = -25,
 chainAttackDamage = 360, -- base D redistributed as D / N across N live generators!
 -- Zeus Arc Lightning across living generators + heroes (Dec 28 §3.7; NEVER resurrects dead generators!)
 arcLightningCooldown = 10.0, -- [TRIAL_PARAM]
 arcLightningInitialDelay = 6.0, -- [TRIAL_PARAM]
 arcLightningJumpRadius = 700, -- [TRIAL_PARAM]
 arcLightningMaxBounces = 6, -- [TRIAL_PARAM] total links per chain
 arcLightningHeroDamage = 135, -- [TRIAL_PARAM]
 arcLightningGenHeal = 240, -- [TRIAL_PARAM] restores HP to living generators only
 -- Ball Lightning Recovery Phase (Dec 28 §3.7)
 -- NOTE: Storm Spirit reference doc (docs/reference/dota2/heroes/storm_spirit.md) KV lists 1400/1850/2300;
 -- brief specifies historical Lv1 speed 1250 as [TRIAL_PARAM] pending owner/patch check.
 ballLightningSpeed = 1250, -- [TRIAL_PARAM]
 recoveryFlights = 3, -- [У] 3 sequential flights across living nodes
 recoveryStayDuration = 3.0, -- [TRIAL_PARAM] stay inside occupied node
 recoveryHealPcts = { 6, 8, 10 }, -- [TRIAL_PARAM] stepped % max HP heal per completed stay (NOT reset-to-25%)
 recoveryCooldown = 28.0, -- [TRIAL_PARAM]
 recoveryHpThresholds = { 70, 40 }, -- [TRIAL_PARAM] % HP triggers
 recoveryStunDuration = 3.0, -- [TRIAL_PARAM] punish stun on occupied node destruction (bypasses BossImmunity via self-cast)
 recoveryAttackInterval = 0.9, -- [TRIAL_PARAM] faster Razor attacks fired by occupied node
 -- Scaling multi-target attack chains (8->6: 1, 5->3: 2, 2->1: 3, 0: 4 with 4th!=3rd non-recursive)
 attackChainJumpRadius = 550, -- [TRIAL_PARAM]
 attackChainDamage = 110, -- [TRIAL_PARAM] per-bounce basic lightning attack damage
}

Razor.ASSETS = {
 plasmaFx = "particles/units/heroes/hero_razor/razor_plasmafield.vpcf",
 linkFx = "particles/units/heroes/hero_razor/razor_static_link.vpcf",
 chainFx = "particles/units/heroes/hero_razor/razor_base_attack_impact.vpcf",
 -- Verified in filter_manifest.json (zuus_arc_lightning_head.vpcf also in resource_references.csv continuum).
 arcLightningFx = "particles/units/heroes/hero_zuus/zuus_arc_lightning.vpcf",
 arcLightningImpactFx = "particles/units/heroes/hero_zuus/zuus_arc_lightning_impact.vpcf",
 -- [UNVERIFIED_L3] stormspirit_ball_lightning.vpcf is absent from local filter_manifest.json; fallback to verified razor_static_link_beam.vpcf.
 ballLightningFx = "particles/units/heroes/hero_razor/razor_static_link_beam.vpcf",
 shieldFx = "particles/units/heroes/hero_arc_warden/arc_warden_magnetic.vpcf",
 explodeFx = "particles/units/heroes/hero_techies/techies_tazer_explode.vpcf",
 zoneFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundPlasma = "Ability.PlasmaField",
 soundPlasmaImpact = "Hero_razor.Attack", -- verified in patch-7052 soundevents_index.json
 soundLink = "Ability.static.start",
 soundGenExplode = "Ability.static.end", -- unverified in local catalog; confirm in L3 VPK check
 soundChainTrigger = "Hero_razor.Attack", -- verified in patch-7052 soundevents_index.json
 soundChainStrike = "Hero_razor.Attack", -- one-shot discharge (never looping Ability.static.start on generators!)
 soundArcLightning = "Hero_Zuus.ArcLightning.Cast", -- [UNVERIFIED_L3] verify event resolution in patch 7052
}

local COLOR_FREE = { 255, 195, 110 } -- warm amber: attackable generator
local COLOR_PROTECTED = { 100, 210, 255 } -- cyan-blue: channeling / protected generator
local COLOR_OVERLOAD = { 255, 245, 160 } -- brief bright surge flash on N -> N-1
local COLOR_BLOCKED = { 90, 95, 115 } -- dimmed slate: inactive/blocked during recovery phase
local COLOR_OCCUPIED = { 120, 255, 255 } -- bright electric cyan: Razor hosted inside this breakable node

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function groundPos(pos)
 if GetGroundPosition and pos then
  return GetGroundPosition(pos, nil)
 end
 return pos
end

local function setColor(u, rgb)
 if u and not u:IsNull() and u.SetRenderColor and rgb then
  u:SetRenderColor(rgb[1], rgb[2], rgb[3])
 end
end

local function createGenLinkFx(gen, target, fallbackPos, fallbackZ)
 if not ParticleManager or not gen or gen:IsNull() or not target or target:IsNull() then return nil end
 local pos = fallbackPos or gen:GetAbsOrigin()
 local attIdx = gen.ScriptLookupAttachment and gen:ScriptLookupAttachment("attach_hitloc") or 0
 local fx
 if attIdx and attIdx > 0 and ParticleManager.SetParticleControlEnt then
  fx = ParticleManager:CreateParticle(Razor.ASSETS.linkFx, PATTACH_POINT_FOLLOW, gen)
  ParticleManager:SetParticleControlEnt(fx, 0, gen, PATTACH_POINT_FOLLOW, "attach_hitloc", pos, true)
 else
  -- radiant_tower001.vmdl (ModelScale 0.65) may lack attach_hitloc; use PATTACH_CUSTOMORIGIN so CP0 honors world Z+150 (UNVERIFIED_L3).
  fx = ParticleManager:CreateParticle(Razor.ASSETS.linkFx, PATTACH_CUSTOMORIGIN, nil)
  if ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(fx, 0, pos + Vector(0, 0, fallbackZ or 150))
  end
 end
 if fx and ParticleManager.SetParticleControlEnt then
  ParticleManager:SetParticleControlEnt(fx, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target:GetAbsOrigin(), true)
 end
 return fx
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

local function stopLinkSound(caster)
 if not caster or caster:IsNull() then return end
 if caster.StopSound then pcall(function() caster:StopSound(Razor.ASSETS.soundLink) end) end
 if StopSoundOn then pcall(StopSoundOn, Razor.ASSETS.soundLink, caster) end
end

local function stopRazorSounds(boss, generators)
 local soundList = {
  Razor.ASSETS.soundLink,
  Razor.ASSETS.soundPlasma,
  Razor.ASSETS.soundPlasmaImpact,
  Razor.ASSETS.soundGenExplode,
  Razor.ASSETS.soundChainTrigger,
 }
 if Razor.ASSETS.soundChainStrike ~= Razor.ASSETS.soundChainTrigger then
  soundList[#soundList + 1] = Razor.ASSETS.soundChainStrike
 end
 if boss and not boss:IsNull() then
  for _, snd in ipairs(soundList) do
   if boss.StopSound then pcall(function() boss:StopSound(snd) end) end
   if StopSoundOn then pcall(StopSoundOn, snd, boss) end
  end
 end
 for _, g in ipairs(generators or {}) do
  stopLinkSound(g)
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

-- Dynamic Static Link break distance scaled with arena profile (fixes enlarged_9000 tight buffer!).
function Razor.getStaticLinkBreakDist()
 return zoneRadius() + (Razor.CFG.staticLinkBreakBuffer or 250)
end

-- Pure-Lua testable D/N power redistribution helper (KB §2.4.7).
-- N = liveGenCount; returns D / N when N > 0, and 0 when N <= 0 (no ghost hits, no div-by-zero).
function Razor.computeChainDamage(totalDamage, liveGenCount)
 local n = math.floor(tonumber(liveGenCount) or 0)
 if n <= 0 then return 0 end
 return (tonumber(totalDamage) or Razor.CFG.chainAttackDamage) / n
end

-- Pure-Lua testable Plasma Field distance-scaling helper (Valve style: stronger near max radius, clamped).
function Razor.computePlasmaDamage(curRadius, maxRadius, isGenerator)
 local minDmg = isGenerator and Razor.CFG.plasmaGenMinDamage or Razor.CFG.plasmaMinDamage
 local maxDmg = isGenerator and Razor.CFG.plasmaGenMaxDamage or Razor.CFG.plasmaDamage
 local ratio = math.max(0, math.min(1, (tonumber(curRadius) or 0) / math.max(1, tonumber(maxRadius) or 1)))
 local dmg = minDmg + (maxDmg - minDmg) * ratio
 return math.max(minDmg, math.min(maxDmg, dmg))
end

function Razor.countLiveGenerators(st)
 local n = 0
 for _, g in ipairs((st and st.generators) or {}) do
  if isAlive(g) then n = n + 1 end
 end
 return n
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
   if hid then
    if st and st.plasmaHazardIds then st.plasmaHazardIds[hid] = nil end
    mgr.objects:removeHazard(hid, reason or "razor_plasma_cleared")
   end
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

local function cancelAllPlasmaCasts(st, reason)
 if not st or not st.plasmaCasts then return end
 local list = {}
 for i = #st.plasmaCasts, 1, -1 do
  list[#list + 1] = st.plasmaCasts[i]
  st.plasmaCasts[i] = nil
 end
 for i = 1, #list do
  if list[i] and list[i].cancel then
   pcall(list[i].cancel, reason or "cancelled")
  end
 end
end

function Razor.spawnGenerators(mgr, st)
 st.generators = {}
 st.genZoneFx = {}
 st.genObjIds = {}
 st.genPos = {}
 st.genDeadHandled = {}
 local c = st.center
 local oR = orbitRadius()
 local zR = zoneRadius()
 for i = 1, Razor.CFG.generatorCount do
  local ang = (i - 1) / Razor.CFG.generatorCount * math.pi * 2
  local rawPos = Vector(c.x + math.cos(ang) * oR, c.y + math.sin(ang) * oR, c.z or 0)
  local pos = groundPos(rawPos)
  local g = CreateUnitByName(Razor.CFG.generatorUnitName, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
  if g and not g:IsNull() then
   g.winterFoe = true
   g.wcUntameable = true
   g.wc = "razor_generator"
   g:SetMaxHealth(Razor.CFG.generatorHp)
   g:SetHealth(Razor.CFG.generatorHp)
   setColor(g, COLOR_FREE)
   mgr:trackEntity(g, "razor_generator")
   local objId = "razor_gen_" .. i
   mgr.objects:registerObject({
    id = objId,
    kind = "razor_generator",
    entity = g,
    pos = { x = pos.x, y = pos.y, z = pos.z },
    radius = zR,
    state = "active",
    targetable = true,
    cleanupEntity = false,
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
   st.genPos[g] = pos
   st.generators[#st.generators + 1] = g
  end
 end
 st.lastLiveGenCount = #st.generators
 Trace.log("boss", 2, "RAZOR_GENERATORS", "count=" .. #st.generators)
 return #st.generators
end

local function isGenFree(st, g)
 if not isAlive(g) then return false end
 if st.recoveryActive then return false end
 if st.recoveryBlockedGens and st.recoveryBlockedGens[g] then return false end
 if st.activeLinkGens and st.activeLinkGens[g] then return false end
 if g.HasModifier and g:HasModifier("modifier_wc_razor_gen_channeling") then return false end
 return true
end

-- Dec 28 §3.7: Scaling multi-target chain count as living nodes drop 8 -> 0.
-- 8..6 -> 1 target; 5..3 -> 2 targets; 2..1 -> 3 targets; 0 -> 4 total hits!
function Razor.getAttackChainCount(liveGenCount)
 local n = math.max(0, math.floor(tonumber(liveGenCount) or 0))
 if n >= 6 then return 1
 elseif n >= 3 then return 2
 elseif n >= 1 then return 3
 else return 4 end
end

-- Pure-Lua target selector for Razor's scaling multi-target basic attack chain (strictly non-recursive).
-- At 0 living nodes (chainCount == 4), the 4th hit MAY re-hit an earlier target EXCEPT the 3rd target!
function Razor.selectBasicChainTargets(primaryTarget, candidates, liveGenCount, jumpRadius)
 if not isAlive(primaryTarget) then return {} end
 local maxHits = Razor.getAttackChainCount(liveGenCount)
 local r = jumpRadius or Razor.CFG.attackChainJumpRadius
 local hits = { primaryTarget }
 local visited = { [primaryTarget] = true }
 local cur = primaryTarget

 local function nearestCandidate(allowVisited, forbidUnit)
  local curPos = cur:GetAbsOrigin()
  local best, bestDist = nil, r + 1e-3
  for _, c in ipairs(candidates or {}) do
   if isAlive(c) and c ~= forbidUnit and c ~= cur then
    if allowVisited or not visited[c] then
     local d = (c:GetAbsOrigin() - curPos):Length2D()
     if d <= r and d < bestDist then
      bestDist = d
      best = c
     end
    end
   end
  end
  return best
 end

 while #hits < maxHits do
  local hitIdx = #hits + 1
  local nxt = nil
  if hitIdx == 4 then
   -- 4th bounce at 0 living nodes: prefer unvisited, else re-hit earlier target EXCEPT hits[3]!
   local thirdTarget = hits[3]
   nxt = nearestCandidate(false, thirdTarget)
   if not nxt then
    nxt = nearestCandidate(true, thirdTarget)
   end
  else
   nxt = nearestCandidate(false, nil)
   if not nxt and hitIdx == 3 then
    nxt = nearestCandidate(true, hits[2])
   end
  end
  if not nxt then break end
  hits[#hits + 1] = nxt
  visited[nxt] = true
  cur = nxt
 end
 return hits
end

local function createWorldBeamFx(asset, fromPos, toPos)
 if not ParticleManager or not asset then return nil end
 local fx = ParticleManager:CreateParticle(asset, PATTACH_WORLDORIGIN, nil)
 if fx then
  ParticleManager:SetParticleControl(fx, 0, fromPos + Vector(0, 0, 96))
  ParticleManager:SetParticleControl(fx, 1, toPos + Vector(0, 0, 96))
 end
 return fx
end

local function scheduleBatchedFxRelease(mgr, st, fxList, delay, prefix)
 if not fxList or #fxList == 0 then return end
 local released = false
 local function releaseAll()
  if released then return end
  released = true
  for i = #fxList, 1, -1 do
   local fx = fxList[i]
   fxList[i] = nil
   if fx and mgr and mgr.releaseParticle then mgr:releaseParticle(fx) end
  end
 end
 mgr:trackTimer(releaseAll)
 Driver.think(mgr, st, DoUniqueString(prefix or "razor_fx_batch"), function()
  releaseAll()
  return nil
 end, delay or 0.35)
end

-- Non-recursive scaling basic lightning attack chain (from Razor OR from occupied generator during recovery).
function Razor.fireRazorBasicAttack(mgr, st, primaryTarget, originPos, opts)
 if not st or st._basicChainFiring or not isAlive(st.boss) or not isAlive(primaryTarget) then return {} end
 opts = opts or {}
 local liveCount = Razor.countLiveGenerators(st)
 local candidates = collectTargets(mgr)
 local targets = Razor.selectBasicChainTargets(primaryTarget, candidates, liveCount, Razor.CFG.attackChainJumpRadius)
 if #targets == 0 then return {} end
 st._basicChainFiring = true
 local dmg = opts.damage or Razor.CFG.attackChainDamage
 local fromPos = originPos or st.boss:GetAbsOrigin()
 local fxList = {}
 local ok, err = pcall(function()
  for idx, t in ipairs(targets) do
   if isAlive(t) then
    local tPos = t:GetAbsOrigin()
    local beam = createWorldBeamFx(Razor.ASSETS.arcLightningFx, fromPos, tPos)
    if beam then
     mgr:trackParticle(beam)
     fxList[#fxList + 1] = beam
    end
    if not (idx == 1 and opts.skipPrimaryDamage) then
     Driver.damage({ victim = t, attacker = st.boss, damage = dmg, damage_type = DAMAGE_TYPE_PHYSICAL })
    end
    fromPos = tPos
   end
  end
 end)
 scheduleBatchedFxRelease(mgr, st, fxList, 0.3, "razor_basic_chain")
 st._basicChainFiring = false
 if not ok then error(err) end
 Trace.log("boss", 2, "RAZOR_BASIC_CHAIN", "liveGens=" .. liveCount, "hits=" .. #targets)
 return targets
end

-- Dec 28 §3.7: Zeus Arc Lightning jumping across living generators and heroes.
-- Damages heroes and repairs LIVING generators ONLY (strictly NEVER resurrects dead generators!).
function Razor.castArcLightning(mgr, st, startTarget)
 if not st or not isAlive(st.boss) or st.recoveryActive then return false, {} end
 local pool = {}
 for _, g in ipairs(st.generators or {}) do
  if isAlive(g) then pool[#pool + 1] = { unit = g, isGen = true } end
 end
 for _, h in ipairs(collectTargets(mgr)) do
  pool[#pool + 1] = { unit = h, isGen = false }
 end
 if #pool == 0 then return false, {} end

 local curEntry = nil
 if startTarget and isAlive(startTarget) then
  for _, e in ipairs(pool) do
   if e.unit == startTarget then curEntry = e break end
  end
 end
 if not curEntry then
  local bPos = st.boss:GetAbsOrigin()
  local bestD = math.huge
  for _, e in ipairs(pool) do
   local d = (e.unit:GetAbsOrigin() - bPos):Length2D()
   if d < bestD then bestD = d; curEntry = e end
  end
 end
 if not curEntry then return false, {} end

 local visited = {}
 local visitedList = {}
 local fxList = {}
 local maxBounces = Razor.CFG.arcLightningMaxBounces or 6
 local jumpR = Razor.CFG.arcLightningJumpRadius or 700
 local prevPos = st.boss:GetAbsOrigin()
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
 if st.boss.EmitSound then st.boss:EmitSound(Razor.ASSETS.soundArcLightning) end

 for _ = 1, maxBounces do
  if not curEntry or not isAlive(curEntry.unit) then break end
  local u = curEntry.unit
  local uPos = u:GetAbsOrigin()
  visited[u] = true
  visitedList[#visitedList + 1] = curEntry
  local beam = createWorldBeamFx(Razor.ASSETS.arcLightningFx, prevPos, uPos)
  if beam then
   mgr:trackParticle(beam)
   fxList[#fxList + 1] = beam
  end
  if ParticleManager then
   local imp = ParticleManager:CreateParticle(Razor.ASSETS.arcLightningImpactFx, PATTACH_WORLDORIGIN, nil)
   if imp then
    ParticleManager:SetParticleControl(imp, 0, uPos + Vector(0, 0, 80))
    ParticleManager:ReleaseParticleIndex(imp)
   end
  end
  if curEntry.isGen then
   -- Repair LIVING generator only (double-check alive & hp > 0, never resurrect!).
   if isAlive(u) and u:GetHealth() > 0 then
    local mx = u:GetMaxHealth() or Razor.CFG.generatorHp
    u:SetHealth(math.min(mx, u:GetHealth() + Razor.CFG.arcLightningGenHeal))
   end
  else
   Driver.damage({ victim = u, attacker = st.boss, damage = Razor.CFG.arcLightningHeroDamage, damage_type = DAMAGE_TYPE_MAGICAL })
  end
  prevPos = uPos
  local nextEntry, bestD = nil, jumpR + 1e-3
  for _, cand in ipairs(pool) do
   if not visited[cand.unit] and isAlive(cand.unit) then
    local d = (cand.unit:GetAbsOrigin() - uPos):Length2D()
    if d <= jumpR and d < bestD then
     bestD = d
     nextEntry = cand
    end
   end
  end
  curEntry = nextEntry
 end

 scheduleBatchedFxRelease(mgr, st, fxList, 0.35, "razor_arc_fx")
 if mgr and mgr.events then
  mgr.events:emit("razor_arc_lightning_cast", { bounces = #visitedList })
 end
 Trace.log("boss", 2, "RAZOR_ARC_LIGHTNING", "bounces=" .. #visitedList)
 return #visitedList > 0, visitedList
end

local function unblockAllGenerators(mgr, st)
 if st.recoveryBlockedGens then
  for g in pairs(st.recoveryBlockedGens) do
   st.recoveryBlockedGens[g] = nil
   if g and not g:IsNull() then
    if g.RemoveModifierByName then g:RemoveModifierByName("modifier_wc_razor_gen_blocked") end
    local objId = st.genObjIds and st.genObjIds[g] or nil
    if isAlive(g) then
     local prot = (st.activeLinkGens and st.activeLinkGens[g]) or (g.HasModifier and g:HasModifier("modifier_wc_razor_gen_channeling"))
     setColor(g, prot and COLOR_PROTECTED or COLOR_FREE)
     if objId and mgr and mgr.objects then
      mgr.objects:updateObjectState(objId, { state = prot and "channeling" or "active", targetable = not prot })
     end
    end
   end
  end
 end
 st.recoveryBlockedGens = {}
end

local function closeLinksOnGenerator(st, targetGen)
 if not st or not st.activeLinks then return end
 for i = #st.activeLinks, 1, -1 do
  local rec = st.activeLinks[i]
  if rec and rec.caster == targetGen and rec.endLink then
   rec.endLink()
   table.remove(st.activeLinks, i)
  end
 end
end

local function applyRecoveryNodeBlocking(mgr, st, occupiedGen)
 st.recoveryBlockedGens = st.recoveryBlockedGens or {}
 for _, g in ipairs(st.generators or {}) do
  if isAlive(g) then
   local objId = st.genObjIds and st.genObjIds[g] or nil
   if g == occupiedGen then
    st.recoveryBlockedGens[g] = nil
    closeLinksOnGenerator(st, g) -- ensure players can ALWAYS attack the occupied node to punish Razor!
    if g.RemoveModifierByName then g:RemoveModifierByName("modifier_wc_razor_gen_blocked") end
    setColor(g, COLOR_OCCUPIED)
    if objId and mgr and mgr.objects then
     mgr.objects:updateObjectState(objId, { state = "occupied", targetable = true })
    end
   else
    st.recoveryBlockedGens[g] = true
    closeLinksOnGenerator(st, g)
    if g.AddNewModifier then
     g:AddNewModifier(st.boss, nil, "modifier_wc_razor_gen_blocked", {})
    end
    setColor(g, COLOR_BLOCKED)
    if objId and mgr and mgr.objects then
     mgr.objects:updateObjectState(objId, { state = "blocked", targetable = false })
    end
   end
  end
 end
end

local function finishRecoveryState(mgr, st, reason, ejectPos, applyStun)
 if not st or not st.recoveryActive then return end
 st.recoveryActive = false
 st.recoveryPhase = nil
 st.recoveryOccupiedGen = nil
 st.cancelRecovery = nil
 st.nextRecoveryAt = GameRules:GetGameTime() + Razor.CFG.recoveryCooldown
 if st.recoveryFlightFx and mgr and mgr.releaseParticle then
  mgr:releaseParticle(st.recoveryFlightFx)
  st.recoveryFlightFx = nil
 end
 unblockAllGenerators(mgr, st)
 if st.boss and not st.boss:IsNull() then
  st.boss.wcBusy = false
  if st.boss.RemoveModifierByName then
   st.boss:RemoveModifierByName("modifier_wc_razor_ball_flight")
  end
  if st.recoveryNoDraw and st.boss.RemoveNoDraw then
   st.boss:RemoveNoDraw()
  end
  st.recoveryNoDraw = false
  if ejectPos and st.boss.SetAbsOrigin then
   local c = mgr and mgr.arena and mgr.arena.center or st.center
   local clamped = ArenaCfg.clampPointToCourt(c, ejectPos)
   st.boss:SetAbsOrigin(groundPos(Vector(clamped.x, clamped.y, clamped.z)))
  end
  if applyStun and isAlive(st.boss) and st.boss.AddNewModifier then
   -- Self-cast (caster == st.boss) bypasses BossImmunity Layer 1/2 for this intentional mechanic-break stun!
   st.boss:AddNewModifier(st.boss, nil, "modifier_wc_razor_overload_stun", {
    duration = Razor.CFG.recoveryStunDuration,
   })
  end
 else
  st.recoveryNoDraw = false
 end
 if applyStun and mgr and mgr.events then
  mgr.events:emit("razor_recovery_interrupted", { reason = reason or "occupied_gen_destroyed", stun = Razor.CFG.recoveryStunDuration })
 end
end

-- Dec 28 §3.7: Ball Lightning Recovery Phase.
-- 3 sequential flights across living nodes at Lv1 Ball Lightning speed (1250 [TRIAL_PARAM]),
-- blocking all other nodes, firing faster Razor attacks while hosted, and healing stepped % max HP.
-- Destroying the occupied node ejects + stuns Razor and aborts all remaining flights!
function Razor.startRecoveryPhase(mgr, st, opts)
 if not st or st.recoveryActive or not isAlive(st.boss) then return false end
 if Razor.countLiveGenerators(st) == 0 then return false end
 opts = opts or {}

 local boss = st.boss
 local flightsTotal = opts.flights or Razor.CFG.recoveryFlights or 3
 local stayDur = opts.stayDuration or Razor.CFG.recoveryStayDuration or 3.0
 local speed = Razor.CFG.ballLightningSpeed or 1250
 local atkInterval = Razor.CFG.recoveryAttackInterval or 0.9
 local stepDt = 0.04

 st.recoveryActive = true
 st.recoveryFlightIndex = 0
 st.recoveryFlightsTotal = flightsTotal
 st.recoveryPhase = "picking"
 st.recoveryOccupiedGen = nil
 st.recoveryNoDraw = false
 st.nextRecoveryAt = GameRules:GetGameTime() + Razor.CFG.recoveryCooldown
 boss.wcBusy = true
 local maxFlightDur = math.max(1.0, (orbitRadius() * 2 + 600) / math.max(1, speed))
 local safetyDur = flightsTotal * (stayDur + maxFlightDur) + 2.0
 if boss.AddNewModifier then
  boss:AddNewModifier(boss, nil, "modifier_wc_razor_ball_flight", { duration = safetyDur })
 end
 if boss.AddNoDraw then
  boss:AddNoDraw()
  st.recoveryNoDraw = true
 end

 local function pickNextGen(prevGen)
  local live, diff = {}, {}
  for _, g in ipairs(st.generators or {}) do
   if isAlive(g) then
    live[#live + 1] = g
    if g ~= prevGen then diff[#diff + 1] = g end
   end
  end
  if #live == 0 then return nil end
  local pool = (#diff > 0) and diff or live
  local idx = (RandomInt and #pool > 1) and RandomInt(1, #pool) or 1
  return pool[idx]
 end

 local active = true
 local function cancelAll(reason, ejectPos, applyStun)
  if not active then return end
  active = false
  finishRecoveryState(mgr, st, reason, ejectPos, applyStun)
 end
 st.cancelRecovery = cancelAll
 mgr:trackTimer(function() cancelAll("recovery_aborted", nil, false) end)

 local phaseStart = GameRules:GetGameTime()
 local startPos = boss:GetAbsOrigin()
 local destPos = startPos
 local flightDur = 0.1
 local nextNodeAtkAt = phaseStart
 local occupied = nil

 local function beginNextFlight(prevGen)
  local nxt = pickNextGen(prevGen)
  if not nxt then
   cancelAll("no_live_generators", boss:GetAbsOrigin(), false)
   return false
  end
  occupied = nxt
  st.recoveryOccupiedGen = nxt
  st.recoveryFlightIndex = st.recoveryFlightIndex + 1
  st.recoveryPhase = "flying"
  applyRecoveryNodeBlocking(mgr, st, nxt)
  startPos = boss:GetAbsOrigin()
  destPos = nxt:GetAbsOrigin()
  local d = (destPos - startPos):Length2D()
  flightDur = math.max(0.08, d / speed)
  phaseStart = GameRules:GetGameTime()
  if boss.AddNewModifier then
   local remainingFlights = math.max(1, flightsTotal - st.recoveryFlightIndex + 1)
   local refreshDur = remainingFlights * (stayDur + math.max(flightDur, maxFlightDur)) + 2.0
   local fMod = boss.FindModifierByName and boss:FindModifierByName("modifier_wc_razor_ball_flight") or nil
   if fMod and not fMod:IsNull() and fMod.SetDuration then
    fMod:SetDuration(refreshDur, true)
   else
    boss:AddNewModifier(boss, nil, "modifier_wc_razor_ball_flight", { duration = refreshDur })
   end
  end
  if st.recoveryFlightFx and mgr and mgr.releaseParticle then
   mgr:releaseParticle(st.recoveryFlightFx)
   st.recoveryFlightFx = nil
  end
  st.recoveryFlightFx = createWorldBeamFx(Razor.ASSETS.ballLightningFx, startPos, destPos)
  if st.recoveryFlightFx then mgr:trackParticle(st.recoveryFlightFx) end
  if mgr and mgr.events then
   mgr.events:emit("razor_recovery_flight_started", {
    flightIndex = st.recoveryFlightIndex,
    flightsTotal = flightsTotal,
    gen = nxt,
   })
  end
  return true
 end

 if not beginNextFlight(nil) then return false end
 st.lastRecoveryAt = GameRules:GetGameTime()

 Driver.think(mgr, st, DoUniqueString("razor_recovery"), function()
  local ok, res = pcall(function()
   if not active then return nil end
   if not isAlive(boss) then
    cancelAll("boss_died", nil, false)
    return nil
   end
   if not occupied or not isAlive(occupied) then
    local ePos = (st.genPos and occupied and st.genPos[occupied]) or boss:GetAbsOrigin()
    cancelAll("occupied_gen_destroyed", ePos, true)
    return nil
   end
   local now = GameRules:GetGameTime()
   if st.recoveryPhase == "flying" then
    local frac = math.max(0, math.min(1, (now - phaseStart) / flightDur))
    local cur = startPos + (destPos - startPos) * frac
    if boss.SetAbsOrigin then boss:SetAbsOrigin(cur) end
    if st.recoveryFlightFx and ParticleManager then
     ParticleManager:SetParticleControl(st.recoveryFlightFx, 0, cur + Vector(0, 0, 96))
     ParticleManager:SetParticleControl(st.recoveryFlightFx, 1, destPos + Vector(0, 0, 96))
    end
    if frac >= 1 then
     st.recoveryPhase = "hosted"
     phaseStart = now
     nextNodeAtkAt = now + atkInterval * 0.5
     if boss.SetAbsOrigin then boss:SetAbsOrigin(destPos) end
     if st.recoveryFlightFx and mgr and mgr.releaseParticle then
      mgr:releaseParticle(st.recoveryFlightFx)
      st.recoveryFlightFx = nil
     end
    end
    return stepDt
   end

   -- Hosted inside occupied node: fires faster Razor attacks while keeping its own abilities.
   if now >= nextNodeAtkAt then
    nextNodeAtkAt = now + atkInterval
    local nearest, bestD = nil, math.huge
    for _, h in ipairs(collectTargets(mgr)) do
     local d = (h:GetAbsOrigin() - destPos):Length2D()
     if d < bestD then bestD = d; nearest = h end
    end
    if nearest then
     Razor.fireRazorBasicAttack(mgr, st, nearest, destPos, { skipPrimaryDamage = false })
    end
   end

   if now - phaseStart >= stayDur then
    -- Completed stay: heal stepped % max HP (strictly additive, NOT reset-to-25%!).
    local pctList = Razor.CFG.recoveryHealPcts or { 6, 8, 10 }
    local pct = pctList[st.recoveryFlightIndex] or pctList[#pctList]
    local mx = boss:GetMaxHealth() or 1
    local healAmt = math.floor(mx * pct / 100)
    if isAlive(boss) and healAmt > 0 then
     boss:SetHealth(math.min(mx, boss:GetHealth() + healAmt))
    end
    if mgr and mgr.events then
     mgr.events:emit("razor_recovery_step_healed", {
      flightIndex = st.recoveryFlightIndex,
      pct = pct,
      healAmount = healAmt,
     })
    end
    if st.recoveryFlightIndex >= flightsTotal or Razor.countLiveGenerators(st) == 0 then
     cancelAll("recovery_completed", destPos, false)
     return nil
    end
    if not beginNextFlight(occupied) then return nil end
   end
   return stepDt
  end)
  if not ok then
   cancelAll("recovery_error", (boss and not boss:IsNull() and boss.GetAbsOrigin) and boss:GetAbsOrigin() or nil, false)
   error(res, 0)
  end
  return res
 end, stepDt, function()
  cancelAll("recovery_error", (boss and not boss:IsNull() and boss.GetAbsOrigin) and boss:GetAbsOrigin() or nil, false)
 end)

 Trace.log("boss", 2, "RAZOR_RECOVERY_START", "flights=" .. flightsTotal)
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
 -- Explicit protected tint + visible magnetic shield dome so players immediately distinguish protected vs attackable generators!
 setColor(caster, COLOR_PROTECTED)
 if objId and mgr.objects then
  mgr.objects:updateObjectState(objId, { state = "channeling", targetable = false })
 end
 if caster.EmitSound then caster:EmitSound(Razor.ASSETS.soundLink) end
 local endsAt = GameRules:GetGameTime() + Razor.CFG.staticLinkDuration
 local breakDist = Razor.getStaticLinkBreakDist()
 local linkDur = Razor.CFG.staticLinkDuration + 6
 local debuff = target:FindModifierByName("modifier_wc_razor_link")
  or target:AddNewModifier(st.boss, nil, "modifier_wc_razor_link", { duration = linkDur })
 if debuff and not debuff:IsNull() and debuff.SetDuration then debuff:SetDuration(linkDur, true) end
 -- Stolen damage ALWAYS transfers to Razor (st.boss), never the channeling generator (KB §2.4.7).
 local buff = st.boss:FindModifierByName("modifier_wc_razor_link_buff")
  or st.boss:AddNewModifier(st.boss, nil, "modifier_wc_razor_link_buff", { duration = linkDur })
 if buff and not buff:IsNull() and buff.SetDuration then buff:SetDuration(linkDur, true) end
 local fx = nil
 local shieldFx = nil
 if ParticleManager then
  fx = createGenLinkFx(caster, target, caster:GetAbsOrigin(), 150)
  if fx then mgr:trackParticle(fx) end

  shieldFx = ParticleManager:CreateParticle(Razor.ASSETS.shieldFx, PATTACH_ABSORIGIN_FOLLOW, caster)
  ParticleManager:SetParticleControl(shieldFx, 0, caster:GetAbsOrigin())
  ParticleManager:SetParticleControl(shieldFx, 1, Vector(Razor.CFG.genShieldRadius, Razor.CFG.genShieldRadius, Razor.CFG.genShieldRadius))
  mgr:trackParticle(shieldFx)
 end
 local linkRec = { caster = caster, objId = objId, cleaned = false }
 local function endLink()
  if linkRec.cleaned then return end
  linkRec.cleaned = true
  if st.activeLinkGens then st.activeLinkGens[caster] = nil end
  if fx then
   local tmp = fx
   fx = nil
   mgr:releaseParticle(tmp)
  end
  if shieldFx then
   local tmp = shieldFx
   shieldFx = nil
   mgr:releaseParticle(tmp)
  end
  stopLinkSound(caster)
  if caster and not caster:IsNull() and caster.RemoveModifierByName then
   caster:RemoveModifierByName("modifier_wc_razor_gen_channeling")
  end
  if isAlive(caster) then
   setColor(caster, COLOR_FREE)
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
 Driver.think(mgr, st, DoUniqueString("razor_link"), function()
  if not active or not isAlive(st.boss) or not isAlive(caster) or not isAlive(target) or GameRules:GetGameTime() >= endsAt
   or (caster:GetAbsOrigin() - target:GetAbsOrigin()):Length2D() > breakDist then
   endLink()
   return nil
  end
  local delta = math.floor(Razor.CFG.staticLinkStealPerSec * 0.5)
  if debuff and not debuff:IsNull() then debuff:SetStackCount(debuff:GetStackCount() + delta) end
  if buff and not buff:IsNull() then buff:SetStackCount(buff:GetStackCount() + delta) end
  return 0.5
 end, 0.5)
 Trace.log("boss", 2, "RAZOR_STATIC_LINK", "caster=" .. tostring(caster:GetUnitName()), "target=" .. tostring(target:GetUnitName()), "breakDist=" .. tostring(breakDist))
 return true
end

-- KB §2.4.7: True expanding (0 -> R over 1.1s) + contracting (R -> 0 over 1.1s) annulus Plasma Field.
-- Each source (Razor + each live generator) tracks outwardHits[srcIdx] and inwardHits[srcIdx] independently:
-- NO cross-source suppression! Overlapping rings deal damage for every visible ring crossing!
function Razor.castSyncedPlasmaField(mgr, st)
 if not st or not isAlive(st.boss) then return false end
 local expandTime = math.max(0.1, Razor.CFG.plasmaWindup)
 local contractTime = math.max(0.1, Razor.CFG.plasmaContractTime)
 local totalTime = expandTime + contractTime
 local stepDt = math.max(0.01, Razor.CFG.plasmaStepDt)
 local bandHalfWidth = math.max(10, Razor.CFG.plasmaBandHalfWidth)

 st.boss.wcBusy = true
 if st.boss.StartGesture then st.boss:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
 if st.boss.EmitSound then st.boss:EmitSound(Razor.ASSETS.soundPlasma) end

 local sources = {
  { entity = st.boss, pos = st.boss:GetAbsOrigin(), radius = Razor.CFG.plasmaRadius, isGen = false },
 }
 for _, g in ipairs(st.generators or {}) do
  if isAlive(g) then
   sources[#sources + 1] = { entity = g, pos = g:GetAbsOrigin(), radius = Razor.CFG.plasmaGenRadius, isGen = true }
  end
 end

 local now0 = GameRules:GetGameTime()
 st.plasmaHazardIds = st.plasmaHazardIds or {}
 st.plasmaFx = st.plasmaFx or {}
 st.plasmaCasts = st.plasmaCasts or {}
 st.plasmaSeq = (st.plasmaSeq or 0) + 1

 local castHazardIds = {}
 local castFxList = {}
 local srcHazardByIdx = {}
 local srcFxByIdx = {}
 local srcDead = {}
 local outwardHits = {}
 local inwardHits = {}
 local hazardActivated = {}
 local lastHazardEmit = {}
 local prevOutward = true

 for i, src in ipairs(sources) do
  outwardHits[i] = {}
  inwardHits[i] = {}
  local hid = "razor_plasma_" .. st.plasmaSeq .. "_" .. i .. "_" .. math.floor(now0 * 10)
  st.plasmaHazardIds[hid] = true
  castHazardIds[#castHazardIds + 1] = hid
  srcHazardByIdx[i] = hid
  mgr.objects:registerHazard({
   id = hid,
   kind = "razor_plasma_field",
   shape = "circle",
   pos = { x = src.pos.x, y = src.pos.y, z = src.pos.z },
   radius = src.radius,
   telegraph = true,
   severity = 2,
   expiresAt = now0 + totalTime,
  })
  if ParticleManager then
   local fx = ParticleManager:CreateParticle(Razor.ASSETS.plasmaFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, src.pos)
   -- Synchronize expanding ring speed (CP1.x = radius / expandTime) with max radius (CP1.y).
   ParticleManager:SetParticleControl(fx, 1, Vector(src.radius / expandTime, src.radius, 1))
   mgr:trackParticle(fx)
   st.plasmaFx[fx] = true
   castFxList[#castFxList + 1] = fx
   srcFxByIdx[i] = fx
  end
 end

 local active = true
 local busyReleased = false
 local function releaseBusy()
  if busyReleased then return end
  busyReleased = true
  if st.boss and not st.boss:IsNull() then
   st.boss.wcBusy = false
  end
 end
 local function killSource(idx, reason)
  if srcDead[idx] then return end
  srcDead[idx] = true
  local fx = srcFxByIdx[idx]
  if fx then
   srcFxByIdx[idx] = nil
   if st.plasmaFx then st.plasmaFx[fx] = nil end
   if mgr and mgr.releaseParticle then mgr:releaseParticle(fx) end
   for j = #castFxList, 1, -1 do
    if castFxList[j] == fx then table.remove(castFxList, j) end
   end
  end
  local hid = srcHazardByIdx[idx]
  if hid then
   srcHazardByIdx[idx] = nil
   if st.plasmaHazardIds then st.plasmaHazardIds[hid] = nil end
   if mgr and mgr.objects then mgr.objects:removeHazard(hid, reason or "source_died") end
  end
 end

 local castRec
 local function cancelCast(reason)
  if not active then return end
  active = false
  releaseBusy()
  clearPlasmaFx(mgr, st, castFxList)
  clearPlasmaHazards(mgr, st, reason or "plasma_aborted", castHazardIds)
  if st.plasmaCasts then
   for i = #st.plasmaCasts, 1, -1 do
    if st.plasmaCasts[i] == castRec then table.remove(st.plasmaCasts, i) end
   end
  end
 end
 castRec = { cancel = cancelCast }
 st.plasmaCasts[#st.plasmaCasts + 1] = castRec
 mgr:trackTimer(function() cancelCast("plasma_aborted") end)

 Driver.think(mgr, st, DoUniqueString("razor_plasma"), function()
  local ok, res = pcall(function()
   if not active or not isAlive(st.boss) then
    cancelCast("razor_boss_died")
    return nil
   end
   local elapsed = GameRules:GetGameTime() - now0
   if elapsed >= expandTime then
    releaseBusy()
   end
   local isOutward = elapsed <= expandTime
   local phaseFlip = (isOutward ~= prevOutward)
   local frac
   if isOutward then
    frac = math.max(0, math.min(1, elapsed / expandTime))
   else
    frac = math.max(0, 1 - (elapsed - expandTime) / contractTime)
   end
   local aliveUnits = collectTargets(mgr)
   local hazardsTbl = mgr and mgr.objects and mgr.objects.hazards
   for i, src in ipairs(sources) do
    if not srcDead[i] then
     if not isAlive(src.entity) then
      killSource(i, "generator_died")
     else
      local curR = src.radius * frac
      local hid = srcHazardByIdx[i]
      if hid and mgr and mgr.objects then
       local hRec = hazardsTbl and hazardsTbl[hid] or nil
       if hRec then
        if not hazardActivated[i] or phaseFlip then
         hazardActivated[i] = true
         lastHazardEmit[i] = elapsed
         if mgr.objects.updateHazard then
          mgr.objects:updateHazard(hid, { radius = curR, telegraph = false })
         else
          hRec.radius = curR
          hRec.telegraph = false
         end
        else
         -- Update live hazard radius silently on intermediate 0.03s ticks to avoid ~300 hazard_updated events/sec.
         hRec.radius = curR
         hRec.telegraph = false
        end
       elseif mgr.objects.updateHazard then
        if not hazardActivated[i] or phaseFlip or (elapsed - (lastHazardEmit[i] or -1)) >= 0.30 then
         hazardActivated[i] = true
         lastHazardEmit[i] = elapsed
         mgr.objects:updateHazard(hid, { radius = curR, telegraph = false })
        end
       end
      end
      local hitSet = isOutward and outwardHits[i] or inwardHits[i]
      for _, h in ipairs(aliveUnits) do
       if not hitSet[h] then
        local hPos = h:GetAbsOrigin()
        local dist = (hPos - src.pos):Length2D()
        if math.abs(dist - curR) <= bandHalfWidth then
         hitSet[h] = true
         local dmg = Razor.computePlasmaDamage(curR, src.radius, src.isGen)
         Driver.damage({ victim = h, attacker = st.boss, damage = dmg, damage_type = DAMAGE_TYPE_MAGICAL })
         if h.AddNewModifier then
          h:AddNewModifier(st.boss, nil, "modifier_wc_razor_plasma_slow", {
           duration = Razor.CFG.plasmaSlowDur,
           ms_slow = Razor.CFG.plasmaSlowPct,
          })
         end
         if ParticleManager then
          local spark = ParticleManager:CreateParticle(Razor.ASSETS.chainFx, PATTACH_ABSORIGIN_FOLLOW, h)
          ParticleManager:SetParticleControlEnt(spark, 1, h, PATTACH_POINT_FOLLOW, "attach_hitloc", hPos, true)
          ParticleManager:ReleaseParticleIndex(spark)
         end
         if h.EmitSound then h:EmitSound(Razor.ASSETS.soundPlasmaImpact) end
        end
       end
      end
     end
    end
   end
   prevOutward = isOutward
   if elapsed >= totalTime then
    cancelCast("plasma_finished")
    return nil
   end
   return stepDt
  end)
  if not ok then
   cancelCast("plasma_error")
   error(res, 0)
  end
  return res
 end, stepDt)

 Trace.log("boss", 2, "RAZOR_PLASMA_FIELD", "sources=" .. #sources, "total=" .. tostring(totalTime))
 return true
end

-- KB §2.4.7: Generator death feedback + overload surge pulse on surviving N-1 generators.
local function handleGeneratorDeath(mgr, st, deadGen)
 if not st or not st.genDeadHandled or st.genDeadHandled[deadGen] then return end
 st.genDeadHandled[deadGen] = true
 if st.recoveryActive and st.recoveryOccupiedGen == deadGen and st.cancelRecovery then
  local ePos = (st.genPos and st.genPos[deadGen]) or (deadGen and not deadGen:IsNull() and deadGen:GetAbsOrigin()) or nil
  st.cancelRecovery("occupied_gen_destroyed", ePos, true)
 end
 if st.recoveryBlockedGens then st.recoveryBlockedGens[deadGen] = nil end
 if st.genZoneFx and st.genZoneFx[deadGen] then
  mgr:releaseParticle(st.genZoneFx[deadGen])
  st.genZoneFx[deadGen] = nil
 end
 local objId = st.genObjIds and st.genObjIds[deadGen] or nil
 if objId and mgr.objects then
  mgr.objects:updateObjectState(objId, { state = "destroyed", targetable = false })
 end
 local deadPos = (st.genPos and st.genPos[deadGen]) or (deadGen and not deadGen:IsNull() and deadGen:GetAbsOrigin()) or nil
 if deadPos and ParticleManager then
  -- razor_base_attack_impact.vpcf requires a model entity on CP1 (CreateOnModel/LockToBone), so keep only world-origin explodeFx here.
  local exp = ParticleManager:CreateParticle(Razor.ASSETS.explodeFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(exp, 0, deadPos)
  ParticleManager:SetParticleControl(exp, 1, Vector(220, 1, 1))
  ParticleManager:ReleaseParticleIndex(exp)
 end
 if st.boss and not st.boss:IsNull() and st.boss.EmitSound then
  st.boss:EmitSound(Razor.ASSETS.soundGenExplode)
 end
 -- Pulse overload surge VFX & brief tint on all surviving N-1 generators so players feel D/(N-1) scaling!
 local survivors = {}
 for _, s in ipairs(st.generators or {}) do
  if isAlive(s) then
   survivors[#survivors + 1] = s
   if ParticleManager then
    local sPos = s:GetAbsOrigin()
    local surge = ParticleManager:CreateParticle(Razor.ASSETS.chainFx, PATTACH_ABSORIGIN_FOLLOW, s)
    local attIdx = s.ScriptLookupAttachment and s:ScriptLookupAttachment("attach_hitloc") or 0
    local surgeAttach = (attIdx and attIdx > 0) and PATTACH_POINT_FOLLOW or PATTACH_ABSORIGIN_FOLLOW
    local surgeName = (attIdx and attIdx > 0) and "attach_hitloc" or ""
    ParticleManager:SetParticleControlEnt(surge, 1, s, surgeAttach, surgeName, sPos, true)
    ParticleManager:ReleaseParticleIndex(surge)
   end
   setColor(s, COLOR_OVERLOAD)
  end
 end
 local liveCount = #survivors
 st.lastLiveGenCount = liveCount
 st.overloadCount = (st.overloadCount or 0) + 1
 if liveCount > 0 and isAlive(st.boss) then
  local active = true
  mgr:trackTimer(function() active = false end)
  Driver.think(mgr, st, DoUniqueString("razor_overload_restore"), function()
   if not active then return nil end
   for _, s in ipairs(survivors) do
    if isAlive(s) then
     if st.recoveryActive then
      setColor(s, s == st.recoveryOccupiedGen and COLOR_OCCUPIED or COLOR_BLOCKED)
     else
      local protected = (st.activeLinkGens and st.activeLinkGens[s]) or (s.HasModifier and s:HasModifier("modifier_wc_razor_gen_channeling"))
      setColor(s, protected and COLOR_PROTECTED or COLOR_FREE)
     end
    end
   end
   return nil
  end, 0.35)
 end
 local nextPerGen = Razor.computeChainDamage(Razor.CFG.chainAttackDamage, liveCount)
 Trace.log("boss", 2, "RAZOR_GEN_OVERLOAD", "live=" .. tostring(liveCount), "perGen=" .. string.format("%.1f", nextPerGen))
end

-- KB §2.4.7: Chained Basic Attack triggers ONLY when primaryTarget is inside >=1 live generator zone.
-- Every alive generator strikes every alive hero inside its own zone for D / N (overlapping zones hit multiple times, no recursion).
-- Uses ONE batched beam cleanup timer per attack (no per-beam timer spam!) and NO post-hit double-swing gesture.
function Razor.fireChainedAttack(mgr, st, primaryTarget)
 if not st or st._chainFiring or not isAlive(st.boss) or not isAlive(primaryTarget) then return false, 0 end
 local liveGens = {}
 for _, g in ipairs(st.generators or {}) do
  if isAlive(g) and not (st.recoveryBlockedGens and st.recoveryBlockedGens[g]) then
   liveGens[#liveGens + 1] = g
  end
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
 local buff = st.boss:FindModifierByName("modifier_wc_razor_link_buff")
 local bonus = buff and not buff:IsNull() and buff:GetStackCount() or 0
 local perGenDmg = Razor.computeChainDamage(Razor.CFG.chainAttackDamage + bonus, liveCount)
 if perGenDmg <= 0 then return false, 0 end
 st._chainFiring = true
 local hits = 0
 local beams = {}
 local aliveTargets = collectTargets(mgr)
 local ok, err = pcall(function()
  -- Brief Razor -> network trigger cue (no post-hit ACT_DOTA_ATTACK double-swing!).
  if ParticleManager then
   local cue = ParticleManager:CreateParticle(Razor.ASSETS.chainFx, PATTACH_ABSORIGIN_FOLLOW, st.boss)
   ParticleManager:SetParticleControlEnt(cue, 1, st.boss, PATTACH_POINT_FOLLOW, "attach_hitloc", st.boss:GetAbsOrigin(), true)
   ParticleManager:ReleaseParticleIndex(cue)
  end
  if st.boss.EmitSound then st.boss:EmitSound(Razor.ASSETS.soundChainTrigger) end
  for _, g in ipairs(liveGens) do
   local gPos = g:GetAbsOrigin()
   local genDischarged = false
   for _, h in ipairs(aliveTargets) do
    if (h:GetAbsOrigin() - gPos):Length2D() <= zR then
     hits = hits + 1
     genDischarged = true
     if ParticleManager then
      local beam = createGenLinkFx(g, h, gPos, 150)
      if beam then
       mgr:trackParticle(beam)
       beams[#beams + 1] = beam
      end

      local hit = ParticleManager:CreateParticle(Razor.ASSETS.chainFx, PATTACH_ABSORIGIN_FOLLOW, h)
      ParticleManager:SetParticleControlEnt(hit, 1, h, PATTACH_POINT_FOLLOW, "attach_hitloc", h:GetAbsOrigin(), true)
      ParticleManager:ReleaseParticleIndex(hit)
     end
     Driver.damage({ victim = h, attacker = st.boss, damage = perGenDmg, damage_type = DAMAGE_TYPE_PHYSICAL })
    end
   end
   if genDischarged and g.EmitSound then
    g:EmitSound(Razor.ASSETS.soundChainStrike)
   end
  end
 end)
 if #beams > 0 then
  local beamsReleased = false
  local function releaseAllBeams()
   if beamsReleased then return end
   beamsReleased = true
   for i = #beams, 1, -1 do
    local b = beams[i]
    beams[i] = nil
    if b and mgr and mgr.releaseParticle then mgr:releaseParticle(b) end
   end
  end
  mgr:trackTimer(releaseAllBeams)
  Driver.think(mgr, st, DoUniqueString("razor_chain_beams"), function()
   releaseAllBeams()
   return nil
  end, 0.35)
 end
 st._chainFiring = false
 if not ok then error(err) end
 Trace.log("boss", 2, "RAZOR_CHAIN_ATTACK", "gens=" .. liveCount, "hits=" .. hits, "perGen=" .. math.floor(perGenDmg))
 return true, perGenDmg
end

function Razor.precache(ctx)
 PrecacheUnitByNameSync(Razor.CFG.unitName, ctx)
 PrecacheUnitByNameSync(Razor.CFG.generatorUnitName, ctx)
 PrecacheResource("particle", Razor.ASSETS.chainFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.arcLightningFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.arcLightningImpactFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.plasmaFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.linkFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.ballLightningFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.shieldFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.explodeFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.zoneFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_razor.vsndevts", ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_zuus.vsndevts", ctx)
end

function Razor.init()
 if LinkLuaModifier then
  LinkLuaModifier("modifier_wc_razor_plasma_slow", "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
  LinkLuaModifier("modifier_wc_razor_ball_flight", "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
  LinkLuaModifier("modifier_wc_razor_gen_blocked", "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
  LinkLuaModifier("modifier_wc_razor_overload_stun", "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
 end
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
    genPos = {},
    genDeadHandled = {},
    activeLinks = {},
    activeLinkGens = {},
    plasmaHazardIds = {},
    plasmaFx = {},
    plasmaCasts = {},
    plasmaSeq = 0,
    overloadCount = 0,
    lastLiveGenCount = 0,
    recoveryActive = false,
    recoveryBlockedGens = {},
    recoveryThresholdsUsed = {},
    nextRecoveryAt = GameRules:GetGameTime() + Razor.CFG.recoveryCooldown,
    nextActionAt = GameRules:GetGameTime() + 2.5,
   }
   Razor.spawnGenerators(mgr, st)
   boss.wcOnAttackLanded = function(victim)
    Razor.fireRazorBasicAttack(mgr, st, victim, boss:GetAbsOrigin(), { skipPrimaryDamage = true })
    Razor.fireChainedAttack(mgr, st, victim)
   end
   if boss.AddNewModifier then
    boss:AddNewModifier(boss, nil, "modifier_wc_razor_chain_proc", {})
   end
   encState.razorState = st
   Driver.register(mgr, {
    id = "razor",
    kind = "razor",
    entity = boss,
    phases = { { id = "storm_grid", minHpPct = 0 } },
    -- Strictly NO Eye of the Storm per R6 §2.4.7!
    patterns = {
     {
      id = "static_link",
      cooldown = 11,
      duration = 0.6,
      priority = 1.8,
      canExecute = function(_, world)
       local g, h = Razor.findValidLinkPair(st, world, nil, mgr.team)
       return g ~= nil and h ~= nil
      end,
      execute = function(_, hint, world)
       return Razor.castStaticLink(mgr, st, hint and hint.target, world)
      end,
      onInterrupt = function()
       if st.activeLinks then
        for i = #st.activeLinks, 1, -1 do
         local rec = st.activeLinks[i]
         st.activeLinks[i] = nil
         if rec and rec.endLink then rec.endLink() end
        end
       end
       st.activeLinkGens = {}
      end,
     },
     {
      id = "synced_plasma_field",
      cooldown = 9,
      duration = Razor.CFG.plasmaWindup + Razor.CFG.plasmaContractTime,
      priority = 1.9,
      major = true,
      execute = function()
       return Razor.castSyncedPlasmaField(mgr, st)
      end,
      onInterrupt = function(_, reason)
       cancelAllPlasmaCasts(st, reason or "interrupted")
       if st.boss and not st.boss:IsNull() then
        st.boss.wcBusy = false
       end
      end,
     },
     {
      id = "arc_lightning",
      cooldown = Razor.CFG.arcLightningCooldown,
      initialDelay = Razor.CFG.arcLightningInitialDelay,
      duration = 0.4,
      priority = 1.7,
      canExecute = function()
       return isAlive(boss) and (Razor.countLiveGenerators(st) > 0 or #collectTargets(mgr) > 0)
      end,
      execute = function(_, hint)
       return Razor.castArcLightning(mgr, st, hint and hint.target)
      end,
      onInterrupt = function() end,
     },
     {
      id = "ball_lightning_recovery",
      cooldown = Razor.CFG.recoveryCooldown,
      duration = Razor.CFG.recoveryFlights * (Razor.CFG.recoveryStayDuration + 1.0),
      priority = 2.0,
      major = true,
      canExecute = function()
       return not st.recoveryActive
        and GameRules:GetGameTime() >= (st.nextRecoveryAt or 0)
        and isAlive(boss)
        and Razor.countLiveGenerators(st) > 0
      end,
      execute = function()
       return Razor.startRecoveryPhase(mgr, st)
      end,
      onInterrupt = function(_, reason)
       if st.cancelRecovery then st.cancelRecovery(reason or "interrupted", nil, false) end
      end,
     },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.razorState
   if not st then return end
   -- Handle generator deaths: release ground rings, trigger explosion + N->N-1 overload surge, end active links.
   for _, g in ipairs(st.generators or {}) do
    if not isAlive(g) and not (st.genDeadHandled and st.genDeadHandled[g]) then
     handleGeneratorDeath(mgr, st, g)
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
    if st.cancelRecovery then st.cancelRecovery("razor_boss_died", nil, false) end
    cancelAllPlasmaCasts(st, "razor_boss_died")
    clearPlasmaFx(mgr, st)
    clearPlasmaHazards(mgr, st, "razor_boss_died")
    for _, rec in ipairs(st.activeLinks or {}) do
     if rec.endLink then rec.endLink() end
    end
    st.activeLinks = {}
    st.activeLinkGens = {}
    if st.boss and not st.boss:IsNull() then st.boss.wcBusy = false end
    stopRazorSounds(st.boss, st.generators)
    return
   end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState = mgr.bosses:getBoss("razor")
   local targets = Driver.tick(mgr, bState, world, now)
   if st.recoveryActive then return end
   if targets and Razor.countLiveGenerators(st) > 0 and (not st.lastRecoveryAt or now >= (st.nextRecoveryAt or 0)) then
    local hpPct = st.boss.GetHealthPercent and st.boss:GetHealthPercent() or 100
    for _, thr in ipairs(Razor.CFG.recoveryHpThresholds or {}) do
     if hpPct <= thr and not st.recoveryThresholdsUsed[thr] then
      if Razor.startRecoveryPhase(mgr, st) then
       st.recoveryThresholdsUsed[thr] = true
       st.lastRecoveryAt = now
       return
      end
     end
    end
   end
   if not targets or now < st.nextActionAt then return end
   local patId, hint = Driver.choose(mgr, bState, world, now, targets)
   if not patId then return end
   st.nextActionAt = now + 3.8
   Driver.issue(mgr, bState, patId, hint.target, function()
    if patId == "static_link" then
     return Razor.castStaticLink(mgr, st, hint and hint.target, world)
    elseif patId == "synced_plasma_field" then
     return Razor.castSyncedPlasmaField(mgr, st)
    elseif patId == "arc_lightning" then
     return Razor.castArcLightning(mgr, st, hint and hint.target)
    elseif patId == "ball_lightning_recovery" then
     return Razor.startRecoveryPhase(mgr, st)
    end
   end)
  end,
  onCleanup = function(mgr, encState)
   local st = encState.razorState
   if st then
    if st.cancelRecovery then pcall(st.cancelRecovery, "razor_cleanup", nil, false) end
    cancelAllPlasmaCasts(st, "razor_cleanup")
    clearPlasmaFx(mgr, st)
    clearPlasmaHazards(mgr, st, "razor_cleanup")
    for _, rec in ipairs(st.activeLinks or {}) do
     if rec.endLink then rec.endLink() end
    end
    st.activeLinks = {}
    st.activeLinkGens = {}
    if st.boss and not st.boss:IsNull() then
     st.boss.wcOnAttackLanded = nil
     st.boss.wcBusy = false
    end
    stopRazorSounds(st.boss, st.generators)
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
