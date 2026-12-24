-- Final Boss: Mirror Copies (R6 §2.5 & 02_PLAYER_DOUBLES.md).
-- 3-layer separation:
--   1. Identity / BuildSnapshot -> independent enemy-side hero entity (ZERO shared handles / player-slot rights)
--   2. CombatPolicy -> legal hero ability/item/attack/kite/peel action generator
--   3. StyleProfile Utility AI -> score = baseline + styleDeviation + continuity + teamSignal - risk
--      + observed reaction delay + short-lived Team Request Board.
local Profiler = require("winter.ai.player_profiler")
local Registry = require("winter.encounters.registry")
local RNG = require("winter.rng")
local Trace = require("winter.trace")

local Mirror = {}

Mirror.CFG = {
 decisionInterval = 0.20,
 requestTTL = 2.5,
 styleWeight = 1.45,
 continuityBonus = 0.18,
 teamSignalWeight = 0.40,
 riskWeight = 0.55,
 duration = 360,
}

local function isAlive(u)
 return u and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive())
end

local function dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function getPos(u)
 if not u then return { x = 0, y = 0, z = 0 } end
 if u.GetAbsOrigin then
  local p = u:GetAbsOrigin()
  return { x = p.x, y = p.y, z = p.z }
 end
 return u.pos or { x = 0, y = 0, z = 0 }
end

-- Layer 1: Pure Build Snapshot (copies values, NEVER entity handles or player ownership).
function Mirror.captureBuildSnapshot(hero, playerId)
 local unitName = hero and (hero.GetUnitName and hero:GetUnitName() or hero.unitName) or "npc_dota_hero_sven"
 local level = hero and (hero.GetLevel and hero:GetLevel() or hero.level) or 18
 local abilities, items = {}, {}
 if hero and hero.GetAbilityCount then
  for i = 0, math.min(5, hero:GetAbilityCount() - 1) do
   local a = hero:GetAbilityByIndex(i)
   if a and not a:IsNull() then
    abilities[#abilities + 1] = { name = a:GetAbilityName(), level = a:GetLevel() }
   end
  end
 end
 if hero and hero.GetItemInSlot then
  for slot = 0, 5 do
   local it = hero:GetItemInSlot(slot)
   if it and not it:IsNull() then
    items[#items + 1] = it:GetAbilityName()
   end
  end
 end
 return {
  playerId = playerId,
  unitName = unitName,
  level = level,
  abilities = abilities,
  items = items,
  copiedFromOriginal = false, -- strict guarantee: no handle reference retained
 }
end

-- Spawn an independent enemy-side hero copy (DOTA_TEAM_BADGUYS, zero player control rights).
function Mirror.spawnCopyEntity(snapshot, pos)
 if not CreateUnitByName then return nil end
 local spawnPos = Vector(pos.x or 0, pos.y or 0, pos.z or 0)
 local copy = CreateUnitByName(snapshot.unitName, spawnPos, true, nil, nil, DOTA_TEAM_BADGUYS)
 if not copy or copy:IsNull() then return nil end
 copy.winterFoe = true
 copy.boss = true
 copy.wc = "mirror_copy"
 copy.wcCategory = "boss"
 copy.wcMirrorOf = snapshot.playerId
 if copy.SetControllableByPlayer then
  -- Strictly ensure no Radiant player has control rights
  for pid = 0, 3 do copy:SetControllableByPlayer(pid, false) end
 end
 if copy.HeroLevelUp then
  while copy:GetLevel() < (snapshot.level or 1) do
   local before=copy:GetLevel()
   copy:HeroLevelUp(false)
   if copy:GetLevel()<=before then break end
  end
 end
 for _, ab in ipairs(snapshot.abilities or {}) do
  local a = copy:FindAbilityByName(ab.name)
  if a and ab.level and ab.level > 0 then a:SetLevel(ab.level) end
 end
 for _, itemName in ipairs(snapshot.items or {}) do
  if copy.AddItemByName then copy:AddItemByName(itemName) end
 end
 if copy.SetHealth and copy.GetMaxHealth then copy:SetHealth(copy:GetMaxHealth()) end
 if copy.SetMana and copy.GetMaxMana then copy:SetMana(copy:GetMaxMana()) end
 return copy
end

-- Layer 2 + Layer 3: Pure-Lua Utility AI Action Scorer (deterministic & unit-testable!).
function Mirror.scoreActions(copyState, worldCtx, profiler, teamBoard)
 profiler = profiler or Profiler.shared
 local pid = copyState.profilePlayerId
 local hpPct = copyState.hpPct or 100
 local coarseCtx = hpPct < 35 and "low_hp" or (worldCtx.clustered and "clustered" or "duel")
 local dist = profiler:getActionDistribution(pid, coarseCtx, "std")
 local summary = profiler:getSummary(pid) or { preferredRange = 420, retreatHpPct = 30, reactionDelay = 0.2, targetBias = "nearest" }

 local targetDist = worldCtx.targetDist or 450
 local allyUnderFire = worldCtx.allyUnderFire == true
 local hasDamageReady = worldCtx.hasDamageReady ~= false
 local hasControlReady = worldCtx.hasControlReady ~= false
 local hasDefensiveReady = worldCtx.hasDefensiveReady == true

 -- Check active Team Request Board signals
 local boardBoost = {}
 local now = worldCtx.time or 0
 for _, req in ipairs(teamBoard or {}) do
  if req.expiresAt > now and req.fromId ~= copyState.id then
   if req.kind == "peel_request" then boardBoost.peel_ally = (boardBoost.peel_ally or 0) + 1.0 end
   if req.kind == "focus_target" then boardBoost.cast_damage = (boardBoost.cast_damage or 0) + 0.8 end
   if req.kind == "combo_setup" then boardBoost.cast_control = (boardBoost.cast_control or 0) + 0.9 end
  end
 end

 local legal = {
  engage_melee = true,
  kite_range = true,
  cast_damage = hasDamageReady,
  cast_control = hasControlReady,
  cast_defensive = hasDefensiveReady,
  peel_ally = allyUnderFire,
  retreat_low_hp = hpPct <= (summary.retreatHpPct + 20),
  hold_attack = true,
 }

 local bestAction, bestScore = "hold_attack", -1e9
 local scores = {}
 for _, a in ipairs(Profiler.ACTIONS) do
  if legal[a] then
   local baseline = 0.35
   if a == "engage_melee" then
    baseline = targetDist > summary.preferredRange and 0.55 or 0.42
   elseif a == "kite_range" then
    baseline = targetDist < (summary.preferredRange - 90) and 0.60 or 0.28
   elseif a == "cast_damage" then
    baseline = 0.52
   elseif a == "cast_control" then
    baseline = 0.48
   elseif a == "cast_defensive" then
    baseline = hpPct < 55 and 0.62 or 0.22
   elseif a == "peel_ally" then
    baseline = allyUnderFire and 0.58 or 0.15
   elseif a == "retreat_low_hp" then
    baseline = hpPct <= summary.retreatHpPct and 0.72 or 0.15
   end

   local prior = Profiler.DEFAULT_PRIOR[a] or 0.125
   local styleDev = ((dist[a] or prior) - prior) * Mirror.CFG.styleWeight
   local continuity = (copyState.lastAction == a) and Mirror.CFG.continuityBonus or 0
   local teamSignal = (boardBoost[a] or 0) * Mirror.CFG.teamSignalWeight
   local risk = 0
   if a == "engage_melee" and hpPct < summary.retreatHpPct then risk = Mirror.CFG.riskWeight end
   if a == "kite_range" and targetDist > summary.preferredRange + 250 then risk = 0.35 end

   local score = baseline + styleDev + continuity + teamSignal - risk
   scores[a] = score
   if score > bestScore then
    bestScore = score
    bestAction = a
   end
  end
 end

 return bestAction, bestScore, scores, summary
end

local function selectTargetForBias(copyPos, heroes, bias)
 local best, bestMetric = nil, -1e9
 for _, h in ipairs(heroes or {}) do
  if h.alive then
   local d = dist2D(copyPos, h.pos)
   local metric = -d
   if bias == "lowest_hp" then metric = (100 - (h.hpPct or 100)) * 20 - d * 0.25
   elseif bias == "backline" then metric = d * 0.4 + (100 - (h.hpPct or 100)) * 8
   elseif bias == "peel_ally" then metric = -d * 0.9 + (h.recentDamage or 0) * 0.2 end
   if metric > bestMetric then bestMetric = metric best = h end
  end
 end
 return best
end

local function executeAction(copyState, action, targetHero, summary)
 local u = copyState.entity
 if not isAlive(u) or not targetHero or not isAlive(targetHero.entity) then return end
 local tEnt = targetHero.entity
 local uPos = getPos(u)
 local tPos = getPos(tEnt)

 if action == "retreat_low_hp" or action == "kite_range" then
  local dx = uPos.x - tPos.x
  local dy = uPos.y - tPos.y
  local len = math.max(1, math.sqrt(dx * dx + dy * dy))
  local dest = Vector(uPos.x + (dx / len) * 320, uPos.y + (dy / len) * 320, uPos.z or 0)
  u:MoveToPosition(dest)
 elseif action == "cast_damage" or action == "cast_control" or action == "cast_defensive" or action == "peel_ally" then
  local casted=false
  local counts=(summary.castCounts or {})[action=="peel_ally" and "cast_control" or action] or {}
  local options={}
  local function consider(ab,item)
   if not ab or ab:IsNull() or ab:IsHidden() or not ab:IsActivated() or not ab:IsFullyCastable() then return end
   local weight=counts[ab:GetAbilityName()] or 0
   if item and weight==0 then return end
   if not item and ab:GetLevel()<1 then return end
   local beh=ab:GetBehaviorInt()
   if bit.band(beh,DOTA_ABILITY_BEHAVIOR_PASSIVE+DOTA_ABILITY_BEHAVIOR_TOGGLE)~=0 then return end
   options[#options+1]={ability=ab,behavior=beh,weight=weight,index=#options}
  end
  for i=0,u:GetAbilityCount()-1 do consider(u:GetAbilityByIndex(i),false) end
  for i=0,5 do consider(u:GetItemInSlot(i),true) end
  table.sort(options,function(a,b)
   if a.weight==b.weight then return a.index<b.index end
   return a.weight>b.weight
  end)
  local victim=action=="cast_defensive" and u or tEnt
  for _,opt in ipairs(options) do
   local ab,beh=opt.ability,opt.behavior
   local range=ab:GetCastRange(u:GetAbsOrigin(),victim)
   local inRange=range<=0 or (victim:GetAbsOrigin()-u:GetAbsOrigin()):Length2D()<=range+u:GetCastRangeBonus()
   if bit.band(beh,DOTA_ABILITY_BEHAVIOR_NO_TARGET)~=0 then
    u:CastAbilityNoTarget(ab,-1) casted=true
   elseif inRange and bit.band(beh,DOTA_ABILITY_BEHAVIOR_UNIT_TARGET)~=0 then
    local team=victim==u and DOTA_UNIT_TARGET_TEAM_FRIENDLY or DOTA_UNIT_TARGET_TEAM_ENEMY
    if bit.band(ab:GetAbilityTargetTeam(),team)~=0 then u:CastAbilityOnTarget(victim,ab,-1) casted=true end
   elseif inRange and bit.band(beh,DOTA_ABILITY_BEHAVIOR_POINT)~=0 then
    u:CastAbilityOnPosition(victim:GetAbsOrigin(),ab,-1) casted=true
   end
   if casted then break end
  end
  if not casted then u:MoveToTargetToAttack(tEnt) end
 else
  u:MoveToTargetToAttack(tEnt)
 end
end

function Mirror.init()
 Registry.register({
  id = "boss_mirror_copies",
  title = "Финал: Зеркальные Копии (Mirror Copies)",
  kind = "boss",
  duration = Mirror.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local copies = {}
   local idx = 0
   for pid, h in pairs(mgr.team or {}) do
    if h and (not h.IsNull or not h:IsNull()) then
     idx = idx + 1
     local snap = Mirror.captureBuildSnapshot(h, pid)
     local ang = (idx - 1) * (math.pi * 0.5)
     local pos = { x = c.x + math.cos(ang) * 700, y = c.y + math.sin(ang) * 700, z = c.z or 0 }
     local copy = Mirror.spawnCopyEntity(snap, pos)
     if copy then
      mgr:trackEntity(copy, "mirror_copy_" .. tostring(pid))
      if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = copy end
      local cState = {
       id = "mirror_" .. tostring(pid),
       profilePlayerId = pid,
       entity = copy,
       snapshot = snap,
       lastAction = nil,
       nextDecisionAt = GameRules:GetGameTime() + 0.5,
      }
      copies[#copies + 1] = cState
      mgr.bosses:registerBoss({
       id = cState.id,
       kind = "mirror_copy",
       entity = copy,
       phases = { { id = "mirror_fight", minHpPct = 0 } },
       patterns = {},
      })
     end
    end
   end
   encState.mirrorState = { copies = copies, teamBoard = {} }
   Trace.log("mirror", 1, "MIRROR_START", "copies=" .. #copies)
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.mirrorState
   if not st then return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = (world and world.time) or GameRules:GetGameTime()
   -- Prune expired team board requests
   for i = #st.teamBoard, 1, -1 do
    if st.teamBoard[i].expiresAt <= now then table.remove(st.teamBoard, i) end
   end
   local allyUnderFire = false
   for _, cs in ipairs(st.copies) do
    if isAlive(cs.entity) and cs.entity:GetHealthPercent() < 42 then
     allyUnderFire = true
     st.teamBoard[#st.teamBoard + 1] = { fromId = cs.id, kind = "peel_request", expiresAt = now + Mirror.CFG.requestTTL }
    end
   end
   for _, cs in ipairs(st.copies) do
    if isAlive(cs.entity) and now >= cs.nextDecisionAt then
     cs.hpPct = cs.entity:GetHealthPercent()
     local summary = Profiler.shared:getSummary(cs.profilePlayerId) or { targetBias = "nearest", reactionDelay = 0.20 }
     local targetH = selectTargetForBias(getPos(cs.entity), world.heroes, summary.targetBias)
     if targetH then
      local action, score = Mirror.scoreActions(cs, {
       time = now,
       targetDist = dist2D(getPos(cs.entity), targetH.pos),
       allyUnderFire = allyUnderFire,
       hasDamageReady = true,
       hasControlReady = true,
       hasDefensiveReady = cs.hpPct < 55,
      }, Profiler.shared, st.teamBoard)
      cs.lastAction = action
      cs.lastScore = score
      -- Reaction delay models observed player latency
      cs.nextDecisionAt = now + math.max(Mirror.CFG.decisionInterval, summary.reactionDelay or 0.2)
      executeAction(cs, action, targetH, summary)
      Trace.log("mirror", 3, "MIRROR_ACT", cs.id, action, string.format("score=%.2f", score))
     end
    end
   end
  end,
  onCleanup = function(mgr, encState)
   encState.mirrorState = nil
  end,
 })
end

return Mirror
