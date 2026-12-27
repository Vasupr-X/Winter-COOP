-- Shared Arena Geometry Contract for Winter Coop R7 (Client & Server VM safe, zero require).
-- Single source of truth for map dimensions, cardinal rooms, combat bounds, ET tile grid, and boss spawns.
-- Default profile is inner_3840 (Option A: 8x8x480u destructible ET floor = 3840x3840, +/-1920,
-- et_tile_0_0..et_tile_7_7, 240u permanent stone curb +/-1920..+/-2160, world_bounds +/-6144, rooms shifted by S=-120).
-- ArenaCfg.detectFromMap() checks et_tile_7_7 FIRST (inner_3840), then negative corners:
-- et_tile_-5_-5 (inner_5280), et_tile_-3_-3 (enlarged_9000), et_tile_-2_-2 (current_6000).

local ArenaCfg = {}

ArenaCfg.ACTIVE_PROFILE = "inner_3840"

ArenaCfg.PROFILES = {
 inner_3840 = {
  id = "inner_3840",
  scaleFactor = 1.0,
  map = {
   courtHalf = 1920,
   courtMeshHalf = 2160,
   rampWidth = 1520,
   walkwayWidth = 200,
   outerRingWidth = 1000,
   coliseumHalf = 4880,
   innerDoorHalf = 560,
   roomDoorHalf = 1000,
   startHallDoorHalf = 1280,
   roomDepth = 1560,
   startHallDepth = 1900,
   worldBoundsHalf = 6144,
   courtZ = -128,
   upperZ = 0,
   startPitZ = -96,
  },
  rooms = {
   north  = { x = 0, y = 4600, z = 36, throneY = 5040, killRadius = 330 },
   left   = { x = -4430, y = 0, z = 0, shopX = -5090, radius = 540 },
   right  = { x = 4430, y = 0, z = 0, radius = 540 },
   bottom = { x = 0, y = -4430, z = 0, radius = 540, spawnY = -5230, padY = -4288, gateY = -3940, padRadius = 114 },
  },
  combat = {
   centerSearchHalf = 1024,
   heroPlaceRadius = 270,
   safeRadius = 1700,
   courtPlayableMargin = 200,
   waveSpawnRadii = { 1150, 1400, 1650 },
   greevilRadii = { 1150, 1550 },
   duelArenaOffsetX = 1050,
   duelSpawnOffset = 450,
  },
  et = {
   gridMin = 0,
   gridMax = 7,
   gridCount = 8,
   centerIdx = 3.5,
   gridHalf = 3.5,
   tileSize = 480,
   rimWidth = 240,
   rimCenterOffset = 2040,
   floorZ = -128,
   brushMidZ = -168,
   pitFloorZ = -2048,
   restorativeThreshold = 0.50,
   restorativeStompRadius = 850,
   spiritCount = 8,
   spiritCooldown = 9.0,
   north = 1920,
   squareRadii = { 1350, 675 },
  },
  bossSpawns = {
   defaultOffsetY = 650,
   ogreOffsetX = 340,
   ogreOffsetY = 120,
   treantOffsetY = 760,
   mirrorRingRadius = 650,
   razorOrbitRadius = 1000,
   razorZoneRadius = 420,
  },
 },
 inner_5280 = {
  id = "inner_5280",
  scaleFactor = 1.0,
  map = {
   courtHalf = 2640,
   courtMeshHalf = 2880,
   rampWidth = 800,
   walkwayWidth = 200,
   outerRingWidth = 1000,
   coliseumHalf = 4880,
   innerDoorHalf = 560,
   roomDoorHalf = 1000,
   startHallDoorHalf = 1280,
   roomDepth = 1560,
   startHallDepth = 1900,
   worldBoundsHalf = 6144,
   courtZ = -128,
   upperZ = 0,
   startPitZ = -96,
  },
  rooms = {
   north  = { x = 0, y = 4600, z = 36, throneY = 5040, killRadius = 330 },
   left   = { x = -4430, y = 0, z = 0, shopX = -5090, radius = 540 },
   right  = { x = 4430, y = 0, z = 0, radius = 540 },
   bottom = { x = 0, y = -4430, z = 0, radius = 540, spawnY = -5230, padY = -4288, gateY = -3940, padRadius = 114 },
  },
  combat = {
   centerSearchHalf = 1024,
   heroPlaceRadius = 270,
   safeRadius = 2200,
   courtPlayableMargin = 200,
   waveSpawnRadii = { 1600, 1950, 2250 },
   greevilRadii = { 1550, 2050 },
   duelArenaOffsetX = 1350,
   duelSpawnOffset = 500,
  },
  et = {
   gridHalf = 5,
   tileSize = 480,
   rimWidth = 240,
   rimCenterOffset = 2760,
   floorZ = -128,
   brushMidZ = -168,
   pitFloorZ = -2048,
   restorativeThreshold = 0.50,
   restorativeStompRadius = 950,
   spiritCount = 8,
   spiritCooldown = 9.0,
   north = 2640,
   squareRadii = { 1800, 900 },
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
 return ArenaCfg.PROFILES[ArenaCfg.ACTIVE_PROFILE] or ArenaCfg.PROFILES.inner_3840
end

-- Auto-detect the compiled Hammer map profile on Server VM by checking et_tile_7_7 FIRST (so et_tile_5_5
-- inside 0..7 never misdetects 8x8 as inner_5280), then negative corners of legacy odd grids:
-- et_tile_7_7 -> inner_3840 (8x8x480), et_tile_-5_-5 -> inner_5280 (11x11x480),
-- et_tile_-3_-3 -> enlarged_9000 (7x7x1216), et_tile_-2_-2 -> current_6000 (5x5x480).
-- Pure no-op on Client VM.
function ArenaCfg.detectFromMap()
 if IsServer and not IsServer() then
  return ArenaCfg.ACTIVE_PROFILE
 end
 if Entities and Entities.FindByName then
  local ok8, tile8 = pcall(function() return Entities:FindByName(nil, "et_tile_7_7") end)
  if ok8 and tile8 ~= nil then
   ArenaCfg.ACTIVE_PROFILE = "inner_3840"
   return ArenaCfg.ACTIVE_PROFILE
  end
  local okInner, innerTile = pcall(function() return Entities:FindByName(nil, "et_tile_-5_-5") end)
  if okInner and innerTile ~= nil then
   ArenaCfg.ACTIVE_PROFILE = "inner_5280"
   return ArenaCfg.ACTIVE_PROFILE
  end
  local okBig, bigTile = pcall(function() return Entities:FindByName(nil, "et_tile_-3_-3") end)
  if okBig and bigTile ~= nil then
   ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
   return ArenaCfg.ACTIVE_PROFILE
  end
  local okSmall, smallTile = pcall(function() return Entities:FindByName(nil, "et_tile_-2_-2") end)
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
