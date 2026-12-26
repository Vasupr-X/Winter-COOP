local ArenaCfg = require("winter.arena_cfg")
local DressingCfg = require("winter.hall_dressing_cfg")

local H = {
 pads = {},
 gates = {},
 blocks = {},
 combatBlocks = {},
 tileProps = {},
 collapsedTiles = {},
 dressingProps = {},
 arcStats = {},
 throne = nil,
 throneModelUsed = nil,
}

local models = DressingCfg.MODELS
local bounds = DressingCfg.MODEL_BOUNDS or {}
local particles = DressingCfg.PARTICLES
local flame = particles.flame
local glow = particles.glow
local wind = particles.wind
local flakes = particles.flakes
local halo = particles.halo
local EF_NODRAW_FLAG = EF_NODRAW or 32

function H.getLayout()
 local prof = ArenaCfg.active()
 local map = prof.map or {}
 local rooms = prof.rooms or {}
 local north = rooms.north or { x = 0, y = 4720, z = 36, throneY = 5160, killRadius = 330 }
 local left = rooms.left or { x = -4550, y = 0, z = 0, shopX = -5210, radius = 540 }
 local right = rooms.right or { x = 4550, y = 0, z = 0, radius = 540 }
 local bottom = rooms.bottom or { x = 0, y = -4550, z = 0, radius = 540, spawnY = -5350, padY = -4408, gateY = -4060, padRadius = 114 }
 local coliseumHalf = map.coliseumHalf or 5000
 return {
  profileId = prof.id or "current_6000",
  scaleFactor = prof.scaleFactor or 1.0,
  courtHalf = map.courtHalf or 2640,
  courtZ = map.courtZ or -128,
  coliseumHalf = coliseumHalf,
  ringOffset = coliseumHalf - 5000,
  startPitZ = map.startPitZ or -96,
  north = north, left = left, right = right, bottom = bottom,
  thronePos = Vector(north.x or 0, north.throneY or 5160, north.z or 36),
  models = models,
 }
end

function H.tileIndexForXY(x, y)
 local rules = DressingCfg.RULES
 local ts = rules.tileSize or 480
 local gHalf = rules.gridHalf or 5
 local i = math.floor((x + ts * 0.5) / ts)
 local j = math.floor((y + ts * 0.5) / ts)
 if i < -gHalf then i = -gHalf elseif i > gHalf then i = gHalf end
 if j < -gHalf then j = -gHalf elseif j > gHalf then j = gHalf end
 return i, j
end

local function tileKey(i, j)
 return tostring(i) .. "_" .. tostring(j)
end

local function isValidEnt(e)
 return e ~= nil and (not e.IsNull or not e:IsNull())
end

local function getTileBucket(i, j)
 local k = tileKey(i, j)
 local b = H.tileProps[k]
 if not b then
  b = { i = i, j = j, props = {}, obstructions = {}, collapsed = false }
  H.tileProps[k] = b
 end
 return b
end

function H.precache(ctx)
 for _, m in pairs(models) do
  PrecacheModel("models/" .. m .. ".vmdl", ctx)
 end
 for _, p in ipairs({ flame, halo, wind, flakes, glow }) do
  PrecacheResource("particle", p, ctx)
 end
end

local function applyPivotLift(key, v, scale, opts)
 if opts and opts.noLift then return v end
 local info = bounds[key]
 if info and info.zLift and key == "gift" then
  return Vector(v.x, v.y, v.z + info.zLift * (scale or 1))
 end
 return v
end

local function prop(key, v, yaw, scale, opts)
 local modelRel = models[key]
 if not modelRel then return nil end
 local s = scale or 1
 local pos = applyPivotLift(key, v, s, opts)
 local pitch = (opts and opts.pitch) or 0
 local roll = (opts and opts.roll) or 0
 local spawnTbl = {
  model = "models/" .. modelRel .. ".vmdl",
  origin = pos,
  angles = Vector(pitch, yaw or 0, roll),
  solid = 0,
  modelscale = s,
 }
 if opts and opts.skin ~= nil then
  spawnTbl.skin = opts.skin
 end
 local e = SpawnEntityFromTableSynchronous("prop_dynamic", spawnTbl)
 if opts and opts.trackDressing ~= false then
  H.dressingProps[#H.dressingProps + 1] = {
   key = key,
   model = spawnTbl.model,
   origin = { x = pos.x, y = pos.y, z = pos.z },
   scale = s,
   skin = opts and opts.skin or nil,
   zone = (opts and opts.zone) or "outer",
  }
 end
 if opts and opts.trackTile and e then
  local ti, tj = H.tileIndexForXY(pos.x, pos.y)
  local b = getTileBucket(ti, tj)
  b.props[#b.props + 1] = {
   ent = e,
   homeOrigin = Vector(pos.x, pos.y, pos.z),
   hidden = false,
  }
 end
 return e
end

local function spawnObstruction(v, blockFow, trackTile)
 local bf = blockFow or 0
 local e = SpawnEntityFromTableSynchronous("point_simple_obstruction", {
  origin = v,
  block_fow = bf,
 })
 if e then
  H.combatBlocks[#H.combatBlocks + 1] = e
 end
 if trackTile then
  local ti, tj = H.tileIndexForXY(v.x, v.y)
  local b = getTileBucket(ti, tj)
  b.obstructions[#b.obstructions + 1] = {
   origin = Vector(v.x, v.y, v.z),
   blockFow = bf,
   ent = e,
  }
 end
 return e
end

local function fx(path, v)
 local p = ParticleManager:CreateParticle(path, PATTACH_WORLDORIGIN, nil)
 ParticleManager:SetParticleControl(p, 0, v)
 return p
end

local function fire(v, yaw, scale, zone)
 local s = scale or 1
 prop("bowl", v, yaw or 0, s, { zone = zone or "brazier" })
 ParticleManager:ReleaseParticleIndex(fx(glow, v + Vector(0, 0, 96 * s)))
 ParticleManager:ReleaseParticleIndex(fx(flame, v + Vector(0, 0, 88 * s)))
end

local function firepitFx(v, yaw, scale, zone)
 local s = scale or 1
 prop("firepit", v, yaw or 0, s, { zone = zone or "west_room" })
 -- UNVERIFIED_VMDL_META: carnival_firepit flame height estimated at +40u/+48u; tune in L4.
 ParticleManager:ReleaseParticleIndex(fx(glow, v + Vector(0, 0, 48 * s)))
 ParticleManager:ReleaseParticleIndex(fx(flame, v + Vector(0, 0, 40 * s)))
end

local function ground(x, y)
 return GetGroundPosition(Vector(x, y, 256), nil)
end

-- Hide/drop combat-floor props & remove obstructions strictly on collapsed ET tile (i, j).
function H.onTileCollapsed(i, j)
 if i == nil or j == nil then return 0 end
 local k = tileKey(i, j)
 local b = H.tileProps[k]
 if not b or b.collapsed then return 0 end
 b.collapsed = true
 H.collapsedTiles[k] = true
 local affected = 0
 for _, rec in ipairs(b.props) do
  if isValidEnt(rec.ent) then
   if rec.ent.SetAbsOrigin then
    rec.ent:SetAbsOrigin(Vector(rec.homeOrigin.x, rec.homeOrigin.y, -1800))
   end
   if rec.ent.AddEffects then
    rec.ent:AddEffects(EF_NODRAW_FLAG)
   end
   rec.hidden = true
   affected = affected + 1
  end
 end
 for _, ob in ipairs(b.obstructions) do
  if isValidEnt(ob.ent) then
   UTIL_Remove(ob.ent)
   ob.ent = nil
   affected = affected + 1
  end
 end
 return affected
end

local function pruneCombatBlocks()
 local kept = {}
 for _, e in ipairs(H.combatBlocks) do
  if isValidEnt(e) then kept[#kept + 1] = e end
 end
 H.combatBlocks = kept
end

local function restoreTileBucket(k)
 local b = H.tileProps[k]
 local restored = 0
 if not b or (not b.collapsed and not H.collapsedTiles[k]) then
  H.collapsedTiles[k] = nil
  return 0
 end
 for _, rec in ipairs(b.props) do
  if isValidEnt(rec.ent) then
   if rec.ent.SetAbsOrigin then
    rec.ent:SetAbsOrigin(rec.homeOrigin)
   end
   if rec.ent.RemoveEffects then
    rec.ent:RemoveEffects(EF_NODRAW_FLAG)
   end
   rec.hidden = false
   restored = restored + 1
  end
 end
 for _, ob in ipairs(b.obstructions) do
  if not isValidEnt(ob.ent) then
   local e = SpawnEntityFromTableSynchronous("point_simple_obstruction", {
    origin = ob.origin,
    block_fow = ob.blockFow or 0,
   })
   ob.ent = e
   if e then
    H.combatBlocks[#H.combatBlocks + 1] = e
    restored = restored + 1
   end
  end
 end
 b.collapsed = false
 H.collapsedTiles[k] = nil
 return restored
end

-- Restore dropped combat-floor props & recreate obstructions strictly on ET tile (i, j).
-- Safe and idempotent if called multiple times or on a non-collapsed tile.
function H.onTileRestored(i, j)
 if i == nil or j == nil then return 0 end
 local k = tileKey(i, j)
 local b = H.tileProps[k]
 if not b or (not b.collapsed and not H.collapsedTiles[k]) then return 0 end
 pruneCombatBlocks()
 return restoreTileBucket(k)
end

-- Restore all dropped combat-floor props & recreate their point_simple_obstruction entities.
-- Safe and idempotent if called multiple times.
function H.onTilesRestored()
 local restored = 0
 local keys = {}
 for k in pairs(H.collapsedTiles) do
  keys[#keys + 1] = k
 end
 table.sort(keys)
 pruneCombatBlocks()
 for _, k in ipairs(keys) do
  restored = restored + restoreTileBucket(k)
 end
 return restored
end

local function spawnCombatDressing(layout)
 if layout.profileId ~= "inner_5280" then return end
 local floorZ = layout.courtZ or -128
 local obsStep = (DressingCfg.RULES and DressingCfg.RULES.obstructionStep) or 64

 -- 1. 4 deliberately asymmetric curved ancient stone constructions with collision parity
 for _, arc in ipairs(DressingCfg.COMBAT_ARCS or {}) do
  local sweepRad = math.rad(arc.endDeg - arc.startDeg)
  local arcLen = math.abs(sweepRad) * arc.radius
  local minVisH, maxVisH = math.huge, -math.huge
  local segPoints = {}
  local obsPoints = {}

  for _, seg in ipairs(arc.segments or {}) do
   local deg = arc.startDeg + (arc.endDeg - arc.startDeg) * seg.u
   local rad = math.rad(deg)
   local px = arc.cx + math.cos(rad) * arc.radius
   local py = arc.cy + math.sin(rad) * arc.radius
   local pz = floorZ + (seg.zOffset or 0)
   local yaw = deg + 90 + (seg.yawDelta or 0)
   if seg.yawFlip then yaw = yaw + 180 end
   local s = seg.scale or 1.0
   prop(seg.key, Vector(px, py, pz), yaw, s, {
    skin = seg.skin,
    zone = "combat_arc:" .. arc.id,
    trackTile = true,
   })
   local b = bounds[seg.key]
   if b and b.maxZ then
    local visH = b.maxZ * s + (seg.zOffset or 0)
    if visH < minVisH then minVisH = visH end
    if visH > maxVisH then maxVisH = visH end
   end
   segPoints[#segPoints + 1] = { x = px, y = py, z = pz, key = seg.key, scale = s, yaw = yaw, skin = seg.skin }
  end

  local nObs = math.max(2, math.ceil(arcLen / obsStep) + 1)
  for idx = 0, nObs - 1 do
   local u = idx / (nObs - 1)
   local deg = arc.startDeg + (arc.endDeg - arc.startDeg) * u
   local rad = math.rad(deg)
   local ox = arc.cx + math.cos(rad) * arc.radius
   local oy = arc.cy + math.sin(rad) * arc.radius
   local dup = false
   for _, prev in ipairs(obsPoints) do
    local dx, dy = ox - prev.x, oy - prev.y
    if (dx * dx + dy * dy) < 1600 then
     dup = true
     break
    end
   end
   if not dup then
    local op = Vector(ox, oy, floorZ)
    spawnObstruction(op, 0, true)
    obsPoints[#obsPoints + 1] = { x = ox, y = oy, z = floorZ }
   end
  end

  for _, d in ipairs(arc.decor or {}) do
   prop(d.key, Vector(d.x, d.y, floorZ + (d.zOffset or 0)), d.yaw or 0, d.scale or 1, {
    skin = d.skin,
    pitch = d.pitch,
    roll = d.roll,
    zone = "combat_arc_decor:" .. arc.id,
    trackTile = true,
   })
  end

  H.arcStats[#H.arcStats + 1] = {
   id = arc.id,
   sector = arc.sector,
   arcLength = arcLen,
   radius = arc.radius,
   sweepDeg = math.abs(arc.endDeg - arc.startDeg),
   segmentCount = #segPoints,
   obstructionCount = #obsPoints,
   minVisHeight = minVisH,
   maxVisHeight = maxVisH,
   points = segPoints,
   obstructionPoints = obsPoints,
  }
 end

 -- 2. Snowy pine groups near arc ends + standalone pines (obstruction ONLY on large trunks)
 for _, p in ipairs(DressingCfg.COMBAT_PINES or {}) do
  local v = Vector(p.x, p.y, floorZ)
  prop(p.key, v, p.yaw or 0, p.scale or 1, {
   zone = "combat_pine:" .. (p.group or "solo"),
   trackTile = true,
  })
  if p.hasObstruction then
   spawnObstruction(v, 0, true)
  end
 end

 -- 3. Scattered weathered boulders, tilted broken columns, slabs & snowdrifts (solid=0)
 for _, c in ipairs(DressingCfg.COMBAT_CLUTTER or {}) do
  prop(c.key, Vector(c.x, c.y, floorZ + (c.zOffset or 0)), c.yaw or 0, c.scale or 1, {
   pitch = c.pitch,
   roll = c.roll,
   skin = c.skin,
   zone = "combat_clutter",
   trackTile = true,
  })
 end
end

local function spawnSideRoomDressing(layout)
 local north, left, right, bottom = layout.north, layout.left, layout.right, layout.bottom
 local lx, ly, lz = left.x or -4430, left.y or 0, left.z or 0
 local rx, ry, rz = right.x or 4430, right.y or 0, right.z or 0
 local nx, ny = north.x or 0, north.y or 4600
 local by = bottom.y or -4430
 local spawnY = bottom.spawnY or -5230
 local pitZ = layout.startPitZ or -96

 -- West Trade Room (-X): Cozy Warm Merchant Market / Armory
 prop("shop", Vector(left.shopX or (lx - 660), ly, lz), 0, 1.25, { zone = "west_room" })
 for _, d in ipairs(DressingCfg.WEST_ROOM.props or {}) do
  prop(d.key, Vector(lx + d.dx, ly + d.dy, lz + (d.dz or 0)), d.yaw or 0, d.scale or 1, {
   skin = d.skin, zone = "west_room",
  })
 end
 for _, fp in ipairs(DressingCfg.WEST_ROOM.firepits or {}) do
  firepitFx(Vector(lx + fp.dx, ly + fp.dy, lz + (fp.dz or 0)), fp.yaw or 0, fp.scale or 1, "west_room")
 end
 for _, b in ipairs(DressingCfg.WEST_ROOM.braziers or {}) do
  fire(Vector(lx + b.dx, ly + b.dy, lz + (b.dz or 0)), b.yaw or 0, b.scale or 1, "west_room")
 end

 -- East Trade Room (+X): Ancient Frostivus Sanctuary / Mystic Exchange
 for _, d in ipairs(DressingCfg.EAST_ROOM.props or {}) do
  prop(d.key, Vector(rx + d.dx, ry + d.dy, rz + (d.dz or 0)), d.yaw or 0, d.scale or 1, {
   skin = d.skin, zone = "east_room",
  })
 end
 for _, b in ipairs(DressingCfg.EAST_ROOM.braziers or {}) do
  fire(Vector(rx + b.dx, ry + b.dy, rz + (b.dz or 0)), b.yaw or 0, b.scale or 1, "east_room")
 end

 -- North Dais & Old Year's Throne Sanctuary (+Y)
 for _, d in ipairs(DressingCfg.NORTH_ROOM.props or {}) do
  prop(d.key, Vector(nx + d.dx, ny + d.dy, d.dz or 0), d.yaw or 0, d.scale or 1, {
   skin = d.skin, zone = "north_room",
  })
 end
 for _, b in ipairs(DressingCfg.NORTH_ROOM.braziers or {}) do
  fire(Vector(nx + b.dx, ny + b.dy, b.dz or 0), b.yaw or 0, b.scale or 1, "north_room")
 end

 -- South Start Hall (-Y): Festive welcoming gathering hall & low rear vista wall backdrop
 for _, d in ipairs(DressingCfg.SOUTH_HALL.upperProps or {}) do
  prop(d.key, Vector(d.dx, by + d.dy, d.dz or 0), d.yaw or 0, d.scale or 1, {
   skin = d.skin, zone = "south_hall",
  })
 end
 for _, b in ipairs(DressingCfg.SOUTH_HALL.upperBraziers or {}) do
  fire(Vector(b.dx, by + b.dy, b.dz or 0), b.yaw or 0, b.scale or 1, "south_hall")
 end
 for _, d in ipairs(DressingCfg.SOUTH_HALL.lowerProps or {}) do
  prop(d.key, Vector(d.dx, spawnY + d.dy, pitZ + (d.dz or 0)), d.yaw or 0, d.scale or 1, {
   skin = d.skin, zone = "south_hall",
  })
 end
 for _, b in ipairs(DressingCfg.SOUTH_HALL.lowerBraziers or {}) do
  fire(Vector(b.dx, spawnY + b.dy, pitZ + (b.dz or 0)), b.yaw or 0, b.scale or 1, "south_hall")
 end
end

local function spawnOuterArchitecture(layout)
 local dR = layout.ringOffset
 local sf = layout.scaleFactor
 local pineKeys = { "pine", "pine2", "pineSnow" }

 for i = 0, 7 do
  local a = i * math.pi / 4
  local cosA, sinA = math.cos(a), math.sin(a)
  local function at(x, y, z)
   return Vector(x * cosA - y * sinA, x * sinA + y * cosA, z)
  end
  local yaw = i * 45 - 90

  ParticleManager:ReleaseParticleIndex(fx(flakes, at(0, 2620 + dR, 200)))
  local foot = at(-820, 3090 + dR, 16)
  local drift = fx(wind, foot)
  ParticleManager:SetParticleControl(drift, 1, foot + Vector(850, 210, 0))
  ParticleManager:ReleaseParticleIndex(drift)

  if i % 2 == 0 then
   -- Cardinal side: Doorway arch + flanks + 14 buttresses + 2 side snow wings
   local da = DressingCfg.DOORWAY_ACCENTS[i] or { archZ = 0, archScale = 0.64, bannerKey = "banner", extraIcicles = 3, colScale = 0.43 }
   local doorway = (i == 4) and 1280 or 1000
   local pat = DressingCfg.BUTTRESS_PATTERNS[i] or { "banner", "sconce", "brazier", "bannerWinter", "sconce", "banner", "sconce" }

   prop("arch", at(0, 4160 + dR, da.archZ or 0), yaw, da.archScale or 0.64, { zone = "doorway" })

   for _, s in ipairs({ -1, 1 }) do
    -- Doorway frame columns, braziers, lanterns & winter banners (subtly varied per room)
    prop("column", at(s * 661, 3950 + dR, 0), yaw, da.colScale or 0.43, { zone = "doorway" })
    fire(at(s * 662, 3730 + dR, 4), yaw, 1.0, "doorway")
    prop("lamp", at(s * 785, 4530 + dR, 4), yaw, 1.38 + ((i + s) % 2) * 0.08, { zone = "doorway" })
    prop(da.bannerKey, at(s * 835, 3972 + dR, 345), yaw, 0.72, { zone = "doorway" })

    -- Hanging icicles along doorway flank eaves (top-pivoted icicle_01)
    for ic = 1, da.extraIcicles do
     local ix = s * (590 + ic * 78)
     local iz = 358 - (ic % 2) * 6
     prop("icicle", at(ix, 3974 + dR, iz), yaw + ic * 37, 0.85 + (ic % 3) * 0.22, { zone = "doorway" })
    end

    -- Non-repetitive 7-buttress outer wall dressing (matches build.cjs x = doorway+240+k*520)
    for k = 0, 6 do
     local bx = doorway + 240 + k * 520
     if bx < 4900 + dR then
      local kind = pat[((k + (s > 0 and 1 or 0)) % #pat) + 1]
      if kind == "brazier" then
       fire(at(s * bx, 4760 + dR, 0), yaw, 0.96 + (k % 2) * 0.08, "buttress")
      elseif kind == "sconce" then
       prop("sconce", at(s * bx, 4920 + dR, 240 + (k % 2) * 20), yaw, 1.05, { zone = "buttress" })
      else
       prop(kind, at(s * bx, 4932 + dR, 520), yaw, 0.98 + (k % 2) * 0.14, { zone = "buttress" })
      end
      -- Snowdrifts hugging wall bases between alternating buttresses
      if k % 2 == 0 then
       local dKey = ((k + i) % 4 == 0) and "driftLrg" or "drift2"
       local dScale = (dKey == "driftLrg") and 0.65 or 0.95
       prop(dKey, at(s * (bx + 240), 4905 + dR, -8), yaw + 90 + s * 6, dScale, { zone = "wall_base" })
      end
      -- Occasional wall-eave icicles
      if (k + i) % 3 == 0 then
       prop("icicle", at(s * (bx - 45), 4930 + dR, 565), yaw + k * 41, 1.05 + (k % 2) * 0.28, { zone = "wall_eave" })
      end
     end
    end

    -- Layered snowy evergreen groves across the 8 wide outer snow wings (non-mirrored scales/yaws)
    local wingSeed = i * 3 + (s > 0 and 1 or 0)
    local pNear = pineKeys[(wingSeed % 3) + 1]
    local pMid = pineKeys[((wingSeed + 1) % 3) + 1]
    local pFar = pineKeys[((wingSeed + 2) % 3) + 1]
    prop(pNear, at(s * (doorway + 180 + (i % 4) * 35), 4410 + dR, 12), yaw + s * 22, 1.48 + (i % 3) * 0.12, { zone = "outer_wing" })
    prop(pMid, at(s * (doorway + 490), 4510 + dR, 16), yaw + s * 51, 1.82 + (s > 0 and 0.16 or -0.08), { zone = "outer_wing" })
    prop(pFar, at(s * (doorway + 920), 4320 + dR, 0), yaw + s * 17, 1.32 + (i % 2) * 0.18, { zone = "outer_wing" })
    prop(pNear, at(s * (doorway + 1580), 4480 + dR, 0), yaw - s * 39, 1.65 + (s > 0 and -0.14 or 0.12), { zone = "outer_wing" })
    prop(pMid, at(s * (doorway + 2180), 4260 + dR, 0), yaw + s * 68, 1.40 + (i % 3) * 0.15, { zone = "outer_wing" })
    prop(pFar, at(s * (doorway + 2780), 4540 + dR, 0), yaw - s * 14, 1.76, { zone = "outer_wing" })
    prop("rocks", at(s * (doorway + 370), 3920 + dR, -12), yaw + s * 18, 1.32, { zone = "outer_wing" })
    prop("rocks2", at(s * (doorway + 1180), 4060 + dR, -10), yaw - s * 44, 1.18, { zone = "outer_wing" })
    prop("drift1", at(s * (doorway + 760), 3980 + dR, -6), yaw + 90 + s * 12, 1.12, { zone = "outer_wing" })

    -- Soften sharp outer wing wall corners with snowy cliffs (skins alternating 0/1)
    local cliffKey = ((i + (s > 0 and 1 or 0)) % 2 == 0) and "cliff1" or "cliff2"
    prop(cliffKey, at(s * (3980 + dR), 4620 + dR, -10), yaw + s * 45, 0.96, {
     skin = (i + s > 0) and 1 or 0, zone = "outer_corner",
    })

    if i ~= 4 then
     prop("tree", at(s * 792, 5200 + dR, 0), yaw + s * 19, 1.12, { zone = "outer_wing" })
    end

    -- Permanent stone rim & ramp mouth markers (outside destructible +/-2640 floor!)
    if layout.profileId == "inner_5280" then
     prop("rocks", at(s * 680, 2790, -134), yaw, 0.72, { zone = "rim" })
     prop("lamp", at(s * 590, 2760, -128), yaw, 1.02, { zone = "rim" })
     -- Subtle hanging icicles beneath the permanent abyss lip (+/-2644)
     prop("icicle", at(s * 420, 2644, -132), yaw + 15, 1.05, { zone = "abyss_lip" })
     prop("icicle", at(s * 1120, 2644, -132), yaw + 67, 1.25, { zone = "abyss_lip" })
     prop("icicle", at(s * 1880, 2644, -132), yaw + 142, 0.92, { zone = "abyss_lip" })
    else
     prop("rocks", at(s * 394 * sf, 1390 * sf, -124), yaw, 0.64, { zone = "rim" })
     prop("lamp", at(s * 365 * sf, 976 * sf, -128), yaw, 1.0, { zone = "rim" })
    end
   end
  else
   -- Diagonal side: corner cliffs, flat outer-terrace snowdrifts & corner rim rubble
   for _, s in ipairs({ -1, 1 }) do
    prop("cliff3", at(s * 960, 4420 + dR, -8), yaw + s * 28, 0.92, { skin = (i % 2), zone = "diag_wall" })
    -- Place drift2 on verified flat Z=0 outer wing/apron snow terrace outside sloped ramps (inner_5280: |x|,|y| ~ 2036, 4327).
    prop("drift2", at(s * 1620, 4620 + dR, -6), yaw + 90 + s * 15, 0.95, { zone = "diag_wall" })
    prop("pine2", at(s * 1180, 4240 + dR, 0), yaw + s * 33, 1.56, { zone = "diag_wall" })
    prop("pineSnow", at(s * 1490, 4020 + dR, 0), yaw - s * 18, 1.22, { zone = "diag_wall" })
    if layout.profileId == "inner_5280" then
     -- Diagonal corner rim sits inside +/-2640..+/-2880 (at(s*90, 3900) => |x|,|y| in [2694, 2821]).
     prop("rocks", at(s * 90, 3900, -134), yaw + s * 32, 0.55, { zone = "rim" })
    else
     prop("rocks", at(s * 188 * sf, 1365 * sf, -127), yaw + s * 32, 0.5, { zone = "rim" })
    end
   end
  end
 end

 -- 4 distant diagonal winter village / cliff skyline silhouettes beyond the perimeter walls
 for _, cv in ipairs(DressingCfg.CORNER_VISTAS or {}) do
  local sx = cv.x >= 0 and (cv.x + dR) or (cv.x - dR)
  local sy = cv.y >= 0 and (cv.y + dR) or (cv.y - dR)
  prop(cv.cliffKey, Vector(sx, sy, cv.z - 120), cv.yaw, 1.85, { skin = 0, zone = "vista" })
  prop("pine", Vector(sx * 0.96, sy, cv.z - 40), cv.yaw + 24, 2.25, { zone = "vista" })
  prop("pine2", Vector(sx, sy * 0.96, cv.z - 40), cv.yaw - 37, 2.05, { zone = "vista" })
  if cv.tower then
   prop("villageTower", Vector(sx, sy, cv.z), cv.yaw, 1.35, { zone = "vista" })
  else
   prop("villageHouse", Vector(sx, sy, cv.z), cv.yaw, 1.40, { zone = "vista" })
  end
 end
end

function H.init()
 local layout = H.getLayout()
 local sf = layout.scaleFactor
 local north, left, right, bottom = layout.north, layout.left, layout.right, layout.bottom
 local spawnY = bottom.spawnY or -5350
 local padY = bottom.padY or -4408
 local gateY = bottom.gateY or -4060
 local padR = bottom.padRadius or 114

 H.pads = {}
 H.gates = {}
 H.blocks = {}
 H.combatBlocks = {}
 H.tileProps = {}
 H.collapsedTiles = {}
 H.dressingProps = {}
 H.arcStats = {}
 H.since = nil
 H.moving = nil
 H.open = nil
 H.throne = nil
 H.throneModelUsed = nil

 for _, loc in ipairs({
  { 0, 0 },
  { 0, -layout.coliseumHalf },
  { 0, (north.y or 4720) + 210 },
  { (left.x or -4550) - 250, 0 },
  { (right.x or 4550) + 250, 0 },
 }) do
  ParticleManager:ReleaseParticleIndex(fx(flakes, Vector(loc[1], loc[2], 200)))
 end

 -- 1. Full ancient winter colosseum architecture, buttresses, wings & diagonal vistas
 spawnOuterArchitecture(layout)

 -- 2. Reuse OldYear singleton throne if it already spawned before H.init().
 local oy = GameRules and GameRules.WinterOldYear
 local existingThrone = oy and oy.getThrone and oy.getThrone()
 if existingThrone and (not existingThrone.IsNull or not existingThrone:IsNull()) then
  H.throne = existingThrone
  H.throneModelUsed = oy.state and oy.state.throneModelUsed or ("models/" .. models.throne .. ".vmdl")
 else
  -- UNVERIFIED_VPK: wk_arc_throne_model.vmdl scale (1.0 vs prior imperia_throne 0.4) & yaw require L4 visual check.
  local t = prop("throne", layout.thronePos, 0, 1.0, { zone = "throne", trackDressing = false })
  if t then
   H.throne = t
   H.throneModelUsed = "models/" .. models.throne .. ".vmdl"
  else
   H.throne = prop("throneFallback", layout.thronePos, 0, 0.4, { zone = "throne", trackDressing = false })
   if H.throne then H.throneModelUsed = "models/" .. models.throneFallback .. ".vmdl" end
  end
 end

 -- 3. Distinct identity dressing for North Dais, West Market, East Frostivus Sanctuary & Start Hall
 spawnSideRoomDressing(layout)

 -- 4. Combat arena tactical asymmetric curved stone obstacles, pines & ruins (inner_5280 only)
 spawnCombatDressing(layout)

 -- 5. Start Hall 4 pressure pads & gates
 for i = 1, 4 do
  local x = i * 280 - 700
  local v = Vector(x, padY, 19)
  local p = fx(halo, v)
  ParticleManager:SetParticleControl(p, 1, Vector(97, 97, 97))
  ParticleManager:SetParticleControl(p, 2, Vector(124, 182, 239))
  H.pads[i] = { v = v, p = p }
 end
 for _, x in ipairs({ -276, 276 }) do
  local v = Vector(x, gateY, 4)
  table.insert(H.gates, { e = prop("gate", v, 0, 0.78, { zone = "gate", trackDressing = false }), v = v })
 end
 for _, xy in ipairs({
  { 0, spawnY }, { 140, padY }, { 0, gateY + 560 }, { 0, (north.throneY or 5160) - 40 },
  { (left.x or -4550) - 250, 0 }, { (right.x or 4550) + 250, 0 },
  { 0, -1200 * sf }, { 0, 0 }, { left.x or -4550, 0 }, { right.x or 4550, 0 },
  { 0, bottom.y or -4550 }, { 0, north.y or 4720 },
 }) do
  local p = ground(xy[1], xy[2])
  print("[Winter] nav " .. tostring(p) .. " path=" .. tostring(GridNav:CanFindPath(p, ground(0, 0))))
 end
 -- Start Hall gate obstructions (strictly separate from H.combatBlocks!)
 for x = -544, 544, 64 do
  local e = SpawnEntityFromTableSynchronous("point_simple_obstruction", { origin = Vector(x, gateY, 4), block_fow = 0 })
  if e then table.insert(H.blocks, e) end
 end
 H.padRadius = padR
 H.gateGuardY = gateY - 40
 H.gateReturnY = gateY - 180
 H.spawnY = spawnY
 H.padY = padY
end

function H.spawn(h, id, slot)
 local layout = H.getLayout()
 FindClearSpaceForUnit(h, ground(slot * 280 - 700, layout.bottom.spawnY or -5350), true)
 h:SetForwardVector(Vector(0, 1, 0))
 h:SetHealth(h:GetMaxHealth())
 h:SetMana(h:GetMaxMana())
 PlayerResource:SetCameraTarget(id, h)
 GameRules:GetGameModeEntity():SetContextThink("winter_camera_" .. id, function()
  PlayerResource:SetCameraTarget(id, nil)
 end, 0.65)
end

function H.tick(team, n, t)
 local layout = H.getLayout()
 local padR = H.padRadius or layout.bottom.padRadius or 114
 local gateGuardY = H.gateGuardY or ((layout.bottom.gateY or -4060) - 40)
 local gateReturnY = H.gateReturnY or ((layout.bottom.gateY or -4060) - 180)
 local padY = H.padY or layout.bottom.padY or -4408
 local used, count = {}, 0
 for id, h in pairs(team) do
  if not h:IsNull() and h:IsAlive() then
   local v = h:GetAbsOrigin()
   if v.y > gateGuardY then FindClearSpaceForUnit(h, ground(0, gateReturnY), true) end
   for i, pad in ipairs(H.pads) do
    if not used[i] and (v - pad.v):Length2D() < padR then
     used[i] = true
     count = count + 1
     break
    end
   end
  end
 end
 for i, pad in ipairs(H.pads) do
  if used[i] ~= pad.on then
   pad.on = used[i]
   ParticleManager:SetParticleControl(pad.p, 2, pad.on and Vector(84, 255, 110) or Vector(124, 182, 239))
   if pad.on then
    pad.light = prop("lamp", pad.v + Vector(0, 94, 0), 0, 0.8, { trackDressing = false })
   elseif pad.light then
    UTIL_Remove(pad.light)
    pad.light = nil
   end
  end
 end
 if count == n and n > 0 then
  H.since = H.since or t
 elseif not H.moving then
  H.since = nil
 end
 if H.since and t - H.since >= 0.5 then
  H.moving = true
  local progress = math.min(1, t - H.since - 0.5)
  for _, g in ipairs(H.gates) do
   if g.e then g.e:SetAbsOrigin(g.v - Vector(0, 0, 720 * progress)) end
  end
  if progress >= 1 then
   for _, e in ipairs(H.blocks) do UTIL_Remove(e) end
   for _, g in ipairs(H.gates) do if g.e then UTIL_Remove(g.e) end end
   for _, p in ipairs(H.pads) do
    ParticleManager:DestroyParticle(p.p, false)
    ParticleManager:ReleaseParticleIndex(p.p)
   end
   H.open = true
   GameRules:GetGameModeEntity():SetContextThink("hall_path", function()
    print("[Winter] exit path " .. tostring(GridNav:CanFindPath(ground(140, padY), ground(0, 0))))
   end, 0.5)
   print("[Winter] gate open")
  end
 end
 return count
end

return H
