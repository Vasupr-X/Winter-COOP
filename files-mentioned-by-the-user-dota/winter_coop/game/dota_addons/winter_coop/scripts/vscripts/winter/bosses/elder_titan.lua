local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.3 Boss: Elder Titan
-- Collapsible arena tiles (chasms costing 1 heart), 6 Astral Spirits + Echo Stomp,
-- and 3 Earth Splitter patterns (single_line, cross_split, radial_fissure).
local Registry = require("winter.encounters.registry")
local Spatial = require("winter.spatial")
local Trace = require("winter.trace")

local ET = {}

ET.CFG = {
 unitName = "npc_winter_elder_titan_boss",
 spiritUnitName = "npc_winter_et_spirit",
 duration = 300,
 tileSize = 480, -- [П]
 gridHalf = 2, -- 5x5 collapsible tile grid [П]
 spiritCount = 6, -- R6 §2.4.3: 6 Astral Spirits
 spiritOrbitRadius = 760, -- [П]
 echoStompWindup = 1.6, -- [П]
 echoStompRadius = 420, -- [П]
 echoStompDamage = 240, -- [П]
 echoStompSleep = 2.6, -- [П]
 splitterWindup = 2.4, -- [П]
 splitterLength = 1900, -- [П]
 splitterWidth = 280, -- [П]
 splitterDamage = 380, -- [П]
 chasmCheckInterval = 0.25,
}

ET.ASSETS = {
 stompFx = "particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_physical.vpcf",
 splitterFx = "particles/units/heroes/hero_elder_titan/elder_titan_earth_splitter.vpcf",
 chasmFx = "particles/units/heroes/hero_elder_titan/elder_titan_ancestral_spirit_ambient.vpcf",
 soundStomp = "Hero_ElderTitan.EchoStomp",
 soundSplitter = "Hero_ElderTitan.EarthSplitter.Cast",
 soundDestroy = "Hero_ElderTitan.EarthSplitter.Destroy",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function makeTileId(gx, gy)
 return "et_tile_" .. tostring(gx) .. "_" .. tostring(gy)
end

local function tileWorldCenter(center, gx, gy)
 return {
  x = center.x + gx * ET.CFG.tileSize,
  y = center.y + gy * ET.CFG.tileSize,
  z = center.z or 0,
 }
end

function ET.buildTileGrid(center)
 local tiles = {}
 for gx = -ET.CFG.gridHalf, ET.CFG.gridHalf do
  for gy = -ET.CFG.gridHalf, ET.CFG.gridHalf do
   local id = makeTileId(gx, gy)
   tiles[id] = {
    id = id,
    gx = gx,
    gy = gy,
    center = tileWorldCenter(center, gx, gy),
    halfSize = ET.CFG.tileSize * 0.5,
    state = "solid", -- solid | warning | collapsed | restoring
    collapsed = false,
    prop = nil,
    blocker = nil,
    fx = nil,
   }
  end
 end
 return tiles
end

function ET.isInsideTile(pos, tile)
 if not pos or not tile then return false end
 return math.abs((pos.x or 0) - tile.center.x) <= tile.halfSize
  and math.abs((pos.y or 0) - tile.center.y) <= tile.halfSize
end

function ET.collapseTile(mgr, st, tileId)
 local tile = st.tiles and st.tiles[tileId]
 if not tile or tile.collapsed then return false end
 -- Never collapse center tile (0,0) so at least one safe refuge exists
 if tile.gx == 0 and tile.gy == 0 then return false end
 tile.collapsed = true
 tile.state = "collapsed"
 -- Spawn visible dark chasm marker + nav obstruction so players see the hole and NPCs avoid walking straight into it
 if SpawnEntityFromTableSynchronous and Vector then
  local origin = Vector(tile.center.x, tile.center.y, tile.center.z or 0)
  tile.blocker = SpawnEntityFromTableSynchronous("point_simple_obstruction", { origin = origin, block_fow = 0 })
  if tile.blocker and mgr then mgr:trackEntity(tile.blocker, "et_chasm_blocker") end
 end
 if ParticleManager and Vector then
  local fx = ParticleManager:CreateParticle(ET.ASSETS.chasmFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(fx, 0, Vector(tile.center.x, tile.center.y, (tile.center.z or 0) + 12))
  tile.fx = fx
  if mgr then mgr:trackParticle(fx) end
 end
 if mgr and mgr.world then
  mgr.world:setUnavailableZone(tileId, { pos = tile.center, radius = tile.halfSize, kind = "chasm" })
 end
 if mgr and mgr.objects then
  mgr.objects:registerHazard({
   id = tileId,
   kind = "et_chasm",
   shape = "circle",
   pos = tile.center,
   radius = tile.halfSize * 0.9,
   severity = 4,
   telegraph = false,
  })
 end
 Trace.log("boss", 2, "ET_CHASM", tileId)
 return true
end

function ET.restoreTile(mgr, st, tileId)
 local tile = st.tiles and st.tiles[tileId]
 if not tile or not tile.collapsed then return false end
 tile.collapsed = false
 tile.state = "solid"
 if tile.blocker and not tile.blocker:IsNull() and UTIL_Remove then
  pcall(UTIL_Remove, tile.blocker)
 end
 tile.blocker = nil
 if tile.fx and ParticleManager then
  ParticleManager:DestroyParticle(tile.fx, false)
  ParticleManager:ReleaseParticleIndex(tile.fx)
 end
 tile.fx = nil
 if mgr and mgr.world then mgr.world:setUnavailableZone(tileId, nil) end
 if mgr and mgr.objects then mgr.objects:removeHazard(tileId, "tile_restored") end
 return true
end

function ET.checkChasmFalls(mgr, st)
 if not st or not st.tiles then return 0 end
 local falls = 0
 for id, h in pairs((mgr and mgr.team) or {}) do
  if isAlive(h) then
   local p = h:GetAbsOrigin()
   local supported, tile = Spatial.hasFloorSupport(p, st.tiles, 56, st.center and st.center.z)
   if not supported and tile then
    falls = falls + 1
    -- Falling into a chasm kills the hero ONCE (consumes 1 heart via standard Run.down!)
    local safePos = tileWorldCenter(st.center, 0, 0)
    h.deathPlace = Vector and Vector(safePos.x, safePos.y, safePos.z) or safePos
    if st.boss and isAlive(st.boss) then
     h:Kill(nil, st.boss)
    else
     h:ForceKill(false)
    end
    Trace.log("boss", 1, "ET_CHASM_FALL", "player=" .. tostring(id), "tile=" .. tile.id)
   end
  end
 end
 return falls
end

function ET.castAstralSpirits(mgr, st)
 if not st or not isAlive(st.boss) then return false end
 st.spirits = st.spirits or {}
 -- Clear previous spirits before spawning 6 fresh Astral Spirits
 for _, sp in ipairs(st.spirits) do
  if sp and not sp:IsNull() and UTIL_Remove then pcall(UTIL_Remove, sp) end
 end
 st.spirits = {}
 local origin = st.boss:GetAbsOrigin()
 for i = 1, ET.CFG.spiritCount do
  local ang = (i - 1) / ET.CFG.spiritCount * math.pi * 2
  local pos = origin + Vector(math.cos(ang), math.sin(ang), 0) * ET.CFG.spiritOrbitRadius
  local sp = CreateUnitByName(ET.CFG.spiritUnitName, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
  if sp and not sp:IsNull() then
   sp:AddNewModifier(st.boss, nil, "modifier_wc_boss_no_hpbar", {})
   st.spirits[#st.spirits + 1] = sp
   mgr:trackEntity(sp, "et_astral_spirit")
  end
 end
 Trace.log("boss", 2, "ET_SPIRITS", "count=" .. #st.spirits)
 return true
end

function ET.castEchoStomp(mgr, st)
 if not st or not isAlive(st.boss) then return false end
 local sources = { st.boss:GetAbsOrigin() }
 for _, sp in ipairs(st.spirits or {}) do
  if sp and not sp:IsNull() then sources[#sources + 1] = sp:GetAbsOrigin() end
 end
 if st.boss.EmitSound then st.boss:EmitSound(ET.ASSETS.soundStomp) end
 local hidList = {}
 for idx, pos in ipairs(sources) do
  local hid = "et_stomp_" .. tostring(idx) .. "_" .. tostring(math.floor((GameRules:GetGameTime() or 0) * 10))
  mgr.objects:registerHazard({
   id = hid,
   kind = "et_echo_stomp",
   shape = "circle",
   pos = { x = pos.x, y = pos.y, z = pos.z },
   radius = ET.CFG.echoStompRadius,
   telegraph = true,
   severity = 3,
   expiresAt = GameRules:GetGameTime() + ET.CFG.echoStompWindup,
  })
  hidList[#hidList + 1] = hid
 end
 local timerActive = true
 mgr:trackTimer(function() timerActive = false end)
 Driver.think(mgr,st,DoUniqueString("et_stomp"), function()
  if not timerActive or not isAlive(st.boss) then return nil end
  for _, pos in ipairs(sources) do
   if ParticleManager then
    local fx = ParticleManager:CreateParticle(ET.ASSETS.stompFx, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(fx, 0, pos)
    ParticleManager:ReleaseParticleIndex(fx)
   end
   for _, h in pairs(mgr.team or {}) do
    if isAlive(h) and (h:GetAbsOrigin() - pos):Length2D() <= ET.CFG.echoStompRadius then
     h:AddNewModifier(st.boss, nil, "modifier_wc_et_sleep", { duration = ET.CFG.echoStompSleep })
     Driver.damage({ victim = h, attacker = st.boss, damage = ET.CFG.echoStompDamage, damage_type = DAMAGE_TYPE_PHYSICAL })
    end
   end
  end
  return nil
 end, ET.CFG.echoStompWindup)
 return true
end

-- 3 Earth Splitter patterns: "single_line", "cross_split", "radial_fissure"
function ET.getSplitterAngles(pattern, baseAngle)
 baseAngle = baseAngle or 0
 if pattern == "cross_split" then
  return { baseAngle, baseAngle + math.pi * 0.5, baseAngle + math.pi, baseAngle + math.pi * 1.5 }
 elseif pattern == "radial_fissure" then
  return { baseAngle, baseAngle + math.pi / 3, baseAngle + 2 * math.pi / 3, baseAngle + math.pi, baseAngle + 4 * math.pi / 3, baseAngle + 5 * math.pi / 3 }
 end
 return { baseAngle }
end

function ET.castEarthSplitter(mgr, st, pattern, targetPos)
 if not st or not isAlive(st.boss) then return false end
 pattern = pattern or "single_line"
 local origin = st.boss:GetAbsOrigin()
 local baseAngle = 0
 if targetPos then
  baseAngle = math.atan2((targetPos.y or 0) - origin.y, (targetPos.x or 0) - origin.x)
 end
 local angles = ET.getSplitterAngles(pattern, baseAngle)
 if st.boss.EmitSound then st.boss:EmitSound(ET.ASSETS.soundSplitter) end
 local now = GameRules:GetGameTime()
 for i, ang in ipairs(angles) do
  local endPos = origin + Vector(math.cos(ang), math.sin(ang), 0) * ET.CFG.splitterLength
  local midPos = (origin + endPos) * 0.5
  mgr.objects:registerHazard({
   id = "et_split_" .. pattern .. "_" .. i .. "_" .. math.floor(now * 10),
   kind = "et_earth_splitter",
   shape = "line",
   pos = { x = midPos.x, y = midPos.y, z = midPos.z },
   radius = ET.CFG.splitterWidth,
   telegraph = true,
   severity = 3,
   expiresAt = now + ET.CFG.splitterWindup,
  })
  if ParticleManager then
   local fx = ParticleManager:CreateParticle(ET.ASSETS.splitterFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, origin)
   ParticleManager:SetParticleControl(fx, 1, endPos)
   ParticleManager:SetParticleControl(fx, 3, Vector(0, ET.CFG.splitterWindup, 0))
   ParticleManager:ReleaseParticleIndex(fx)
  end
 end

 local active = true
 mgr:trackTimer(function() active = false end)
 Driver.think(mgr,st,DoUniqueString("et_split"), function()
  if not active or not isAlive(st.boss) then return nil end
  if st.boss.EmitSound then st.boss:EmitSound(ET.ASSETS.soundDestroy) end
  -- Collapse outer tiles intersected along EVERY splitter fissure line (CIA research §4.3 fix)
  local collapsedThisCast = 0
  for _, ang in ipairs(angles) do
   local dir = Vector(math.cos(ang), math.sin(ang), 0)
   for distStep = ET.CFG.tileSize, ET.CFG.tileSize * 2.2, ET.CFG.tileSize * 0.6 do
    local samplePos = origin + dir * distStep
    for id, tile in pairs(st.tiles or {}) do
     if not tile.collapsed and ET.isInsideTile(samplePos, tile) then
      if ET.collapseTile(mgr, st, id) then
       collapsedThisCast = collapsedThisCast + 1
       break
      end
     end
    end
    if collapsedThisCast >= math.min(4, #angles) then break end
   end
  end
  for _, h in pairs(mgr.team or {}) do
   if isAlive(h) then
    local hp = h:GetAbsOrigin()
    for _, ang in ipairs(angles) do
     local d = Vector(math.cos(ang), math.sin(ang), 0)
     local rel = hp - origin
     local along = rel.x * d.x + rel.y * d.y
     local perp = math.abs(rel.x * (-d.y) + rel.y * d.x)
     if along >= 0 and along <= ET.CFG.splitterLength and perp <= ET.CFG.splitterWidth * 0.5 then
      Driver.damage({ victim = h, attacker = st.boss, damage = ET.CFG.splitterDamage, damage_type = DAMAGE_TYPE_MAGICAL })
      break
     end
    end
   end
  end
  return nil
 end, ET.CFG.splitterWindup)
 return true
end

function ET.precache(ctx)
 PrecacheUnitByNameSync(ET.CFG.unitName, ctx)
 PrecacheUnitByNameSync(ET.CFG.spiritUnitName, ctx)
 PrecacheResource("particle", ET.ASSETS.stompFx, ctx)
 PrecacheResource("particle", ET.ASSETS.splitterFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts", ctx)
end

function ET.init()
 Registry.register({
  id = "boss_elder_titan",
  title = "Древний Титан (Elder Titan)",
  kind = "boss",
  duration = ET.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local boss = CreateUnitByName(ET.CFG.unitName, c + Vector(0, 600, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "elder_titan"
   boss.wcCategory = "boss"
   mgr:trackEntity(boss, "boss_elder_titan")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local st = {
    boss = boss,
    center = { x = c.x, y = c.y, z = c.z },
    tiles = ET.buildTileGrid({ x = c.x, y = c.y, z = c.z }),
    spirits = {},
    nextActionAt = GameRules:GetGameTime() + 3.0,
    nextChasmCheck = GameRules:GetGameTime() + 0.5,
   }
   encState.etState = st
   Driver.register(mgr,{
    id = "elder_titan",
    kind = "elder_titan",
    entity = boss,
    phases = {
     { id = "phase_1", minHpPct = 55 },
     { id = "phase_2", minHpPct = 0 },
    },
    patterns = {
     { id = "astral_spirits", cooldown = 18, priority = 2.0 },
     { id = "echo_stomp", cooldown = 11, priority = 1.6, prefersMelee = true },
     { id = "splitter_line", cooldown = 9, priority = 1.4, major = true },
     { id = "splitter_cross", cooldown = 14, priority = 1.7, major = true, prefersCluster = true },
     { id = "splitter_radial", cooldown = 18, priority = 1.9, major = true, phaseTag = "phase_2" },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.etState
   if not st or not isAlive(st.boss) then return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("elder_titan")
   local targets=Driver.tick(mgr,bState,world,now)
   if now >= st.nextChasmCheck then
    st.nextChasmCheck = now + ET.CFG.chasmCheckInterval
    ET.checkChasmFalls(mgr, st)
   end
   if not targets or now < st.nextActionAt then return end
   local patId,hint=Driver.choose(mgr,bState,world,now,targets)
   if not patId then return end
   st.nextActionAt = now + 4.2
   Driver.issue(mgr,bState,patId,hint.target,function()
   if patId == "astral_spirits" then return ET.castAstralSpirits(mgr, st)
   elseif patId == "echo_stomp" then return ET.castEchoStomp(mgr, st)
   elseif patId == "splitter_line" then return ET.castEarthSplitter(mgr, st, "single_line", hint and hint.pos)
   elseif patId == "splitter_cross" then return ET.castEarthSplitter(mgr, st, "cross_split", hint and hint.pos)
   elseif patId == "splitter_radial" then return ET.castEarthSplitter(mgr, st, "radial_fissure", hint and hint.pos) end
   end)
  end,
  onCleanup = function(mgr, encState)
   if encState.etState and encState.etState.tiles then
    for id in pairs(encState.etState.tiles) do
     ET.restoreTile(mgr, encState.etState, id)
    end
   end
   encState.etState = nil
  end,
 })
end

return ET
