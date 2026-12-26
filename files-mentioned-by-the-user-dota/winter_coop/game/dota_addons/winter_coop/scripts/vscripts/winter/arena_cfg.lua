-- Shared Arena Geometry Contract for Winter Coop R7 (Client & Server VM safe, zero require).
-- Single source of truth for map dimensions, cardinal rooms, combat bounds, ET tile grid, and boss spawns.
-- Package 6 [У]: enlarged_9000 (9000x9000 central court, world_bounds +/-7800, ET 7x7x1216u) is owner-approved
-- and default in map-generator/build.cjs. ACTIVE_PROFILE defaults to "current_6000" until ArenaCfg.detectFromMap()
-- detects et_tile_3_3 on the compiled 9000x9000 VPK, preventing map/Lua coordinate drift across both VPK sizes.

local ArenaCfg = {}

ArenaCfg.ACTIVE_PROFILE = "current_6000"

ArenaCfg.PROFILES = {
 current_6000 = {
  id = "current_6000",
  scaleFactor = 1.0,
  map = {
   courtHalf = 3000,
   rampWidth = 800,
   walkwayWidth = 200,
   outerRingWidth = 1000,
   coliseumHalf = 5000,
   innerDoorHalf = 560,
   roomDoorHalf = 1000,
   startHallDoorHalf = 1280,
   roomDepth = 1560,
   startHallDepth = 1900,
   worldBoundsHalf = 6200,
   courtZ = -128,
   upperZ = 0,
   startPitZ = -96,
  },
  rooms = {
   north = { x = 0, y = 4720, z = 36, throneY = 5160, killRadius = 330 },
   left  = { x = -4550, y = 0, z = 0, shopX = -5210, radius = 540 },
   right = { x = 4550, y = 0, z = 0, radius = 540 },
   bottom = { x = 0, y = -4550, z = 0, radius = 540, spawnY = -5350, padY = -4408, gateY = -4060, padRadius = 114 },
  },
  combat = {
   centerSearchHalf = 1024,
   heroPlaceRadius = 270,
   safeRadius = 1800,
   courtPlayableMargin = 220,
   waveSpawnRadii = { 1900, 2200, 2500 },
   greevilRadii = { 1550, 2100 },
   duelArenaOffsetX = 1400,
   duelSpawnOffset = 520,
  },
  et = {
   gridHalf = 2,
   tileSize = 480,
   rimWidth = 1800,
   rimCenterOffset = 1440,
   floorZ = -128,
   brushMidZ = -168,
   pitFloorZ = -2048,
   restorativeThreshold = 0.50,
   restorativeStompRadius = 850,
   spiritCount = 8,
   spiritCooldown = 14.0,
  },
  bossSpawns = {
   defaultOffsetY = 650,
   ogreOffsetX = 340,
   ogreOffsetY = 120,
   treantOffsetY = 760,
   mirrorRingRadius = 700,
   razorOrbitRadius = 1150,
   razorZoneRadius = 480,
  },
 },
 -- Owner-approved 1.5x enlarged unified arena (Package 6 [У]: 9000x9000 court, +/-7800 world bounds, 7x7x1216u ET floor)
 enlarged_9000 = {
  id = "enlarged_9000",
  scaleFactor = 1.5,
  map = {
   courtHalf = 4500,
   rampWidth = 800,
   walkwayWidth = 200,
   outerRingWidth = 1000,
   coliseumHalf = 6500,
   innerDoorHalf = 560,
   roomDoorHalf = 1000,
   startHallDoorHalf = 1280,
   roomDepth = 1560,
   startHallDepth = 1900,
   worldBoundsHalf = 7800,
   courtZ = -128,
   upperZ = 0,
   startPitZ = -96,
  },
  rooms = {
   north = { x = 0, y = 6220, z = 36, throneY = 6660, killRadius = 330 },
   left  = { x = -6050, y = 0, z = 0, shopX = -6710, radius = 600 },
   right = { x = 6050, y = 0, z = 0, radius = 600 },
   bottom = { x = 0, y = -6050, z = 0, radius = 600, spawnY = -6850, padY = -5908, gateY = -5560, padRadius = 114 },
  },
  combat = {
   centerSearchHalf = 1024,
   heroPlaceRadius = 320,
   safeRadius = 2800,
   courtPlayableMargin = 260,
   waveSpawnRadii = { 2600, 3000, 3400 },
   greevilRadii = { 2200, 3000 },
   duelArenaOffsetX = 2100,
   duelSpawnOffset = 650,
  },
  et = {
   gridHalf = 3,
   tileSize = 1216,
   rimWidth = 244,
   rimCenterOffset = 4378,
   floorZ = -128,
   brushMidZ = -168,
   pitFloorZ = -2048,
   restorativeThreshold = 0.50,
   restorativeStompRadius = 1200,
   spiritCount = 8,
   spiritCooldown = 14.0,
   north = 5500,
   squareRadii = { 2100, 1050 },
  },
  bossSpawns = {
   defaultOffsetY = 900,
   ogreOffsetX = 480,
   ogreOffsetY = 160,
   treantOffsetY = 1050,
   mirrorRingRadius = 1050,
   razorOrbitRadius = 1550,
   razorZoneRadius = 640,
  },
 },
}

function ArenaCfg.active()
 return ArenaCfg.PROFILES[ArenaCfg.ACTIVE_PROFILE] or ArenaCfg.PROFILES.current_6000
end

-- Auto-detect the compiled Hammer map profile on Server VM by checking for the 7x7 corner brush et_tile_3_3.
-- Keeps current_6000 active on legacy 6000x6000 VPKs and switches immediately to enlarged_9000 on 9000x9000 VPKs
-- without manual Lua edits or map/Lua coordinate drift. Pure no-op on Client VM.
function ArenaCfg.detectFromMap()
 if IsServer and not IsServer() then
  return ArenaCfg.ACTIVE_PROFILE
 end
 if Entities and Entities.FindByName then
  local okBig, bigTile = pcall(function() return Entities:FindByName(nil, "et_tile_3_3") end)
  if okBig and bigTile ~= nil then
   ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
   return ArenaCfg.ACTIVE_PROFILE
  end
  local okSmall, smallTile = pcall(function() return Entities:FindByName(nil, "et_tile_2_2") end)
  if okSmall and smallTile ~= nil then
   ArenaCfg.ACTIVE_PROFILE = "current_6000"
   return ArenaCfg.ACTIVE_PROFILE
  end
 end
 return ArenaCfg.ACTIVE_PROFILE
end

function ArenaCfg.courtLimit(margin)
 local prof = ArenaCfg.active()
 local m = tonumber(margin) or prof.combat.courtPlayableMargin or 220
 return math.max(400, (prof.map.courtHalf or 3000) - m)
end

function ArenaCfg.clampPointToCourt(center, pos, margin)
 if not pos then return pos end
 local cx = center and center.x or 0
 local cy = center and center.y or 0
 local lim = ArenaCfg.courtLimit(margin)
 local dx = math.max(-lim, math.min(lim, (pos.x or 0) - cx))
 local dy = math.max(-lim, math.min(lim, (pos.y or 0) - cy))
 if Vector then
  return Vector(cx + dx, cy + dy, pos.z or 0)
 end
 return { x = cx + dx, y = cy + dy, z = pos.z or 0 }
end

return ArenaCfg
