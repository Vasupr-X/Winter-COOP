local ArenaCfg = require("winter.arena_cfg")
local DressingCfg = require("winter.hall_dressing_cfg")

local H = {
 pads = {},
 gates = {},
 blocks = {},
 combatBlocks = {},
 dressingProps = {},
 arcStats = {},
 throne = nil,
 throneModelUsed = nil,
 merchants = {},
 merchantProps = {},
 npcs = {},
 npcProps = {},
 npcWearables = {},
 playerNear = {},
}

H.INTERACT_RADIUS = {
 shopOpen = 340,
 npcOpen = 300,
 autoClose = 400,
}

H.MERCHANT_SPECS = {
 { id = "merchant_west", room = "left", unit = "npc_winter_merchant_west", x = -4980, y = 0, z = 0, yaw = 0 },
 { id = "merchant_east", room = "right", unit = "npc_winter_merchant_east", x = 5030, y = -340, z = 0, yaw = 180 },
 { id = "merchant_bottom", room = "bottom", unit = "npc_winter_merchant_bottom", x = -420, y = -5560, z = -96, yaw = 45,
   booth = { model = "models/props_structures/shopkeeper_store001.vmdl", x = -500, y = -5660, z = -96, yaw = 45, scale = 1.0 } },
}

-- Temporary full-roster placement across all 3 trade rooms (test mode) + safe-room ring offsets (game mode).
H.NPC_TEST_SPECS = {
 { id = "master", unit = "npc_winter_npc_master", room = "left", x = -4700, y = 360, z = 0, yaw = 315,
   props = { { model = "models/props_gameplay/anvil/anvil_00.vmdl", x = -4640, y = 310, z = 0, yaw = 225, scale = 1.0 } } },
 { id = "oracle", unit = "npc_winter_npc_oracle", room = "left", x = -4700, y = -360, z = 0, yaw = 45 },
 { id = "mephistopheles", unit = "npc_winter_npc_mephisto", room = "left", x = -4250, y = 520, z = 0, yaw = 270,
   -- UNVERIFIED_L3: doom_bringer default ItemDefs absent from items_subset.json; attach verified VPK default .vmdls via FollowEntity.
   followWearables = {
    "models/heroes/doom/belt.vmdl",
    "models/heroes/doom/bracer.vmdl",
    "models/heroes/doom/doom_helm.vmdl",
    "models/heroes/doom/doom_sword.vmdl",
    "models/heroes/doom/shoulders.vmdl",
    "models/heroes/doom/tail.vmdl",
    "models/heroes/doom/wings.vmdl",
   } },
 { id = "yaykin", unit = "npc_winter_npc_yaykin", room = "left", x = -4250, y = -520, z = 0, yaw = 90,
   props = {
    { model = "models/props_winter/nest_01.vmdl", x = -4180, y = -490, z = 0, yaw = 0, scale = 1.0 },
    { model = "models/props_winter/egg.vmdl", x = -4180, y = -490, z = 14, yaw = 0, scale = 1.0 },
   } },
 { id = "timber", unit = "npc_winter_npc_timber", room = "right", x = 4360, y = 240, z = 0, yaw = 180 },
 { id = "ogre_magi", unit = "npc_winter_npc_ogre_magi", room = "right", x = 4360, y = -320, z = 0, yaw = 180 },
 { id = "phoenix", unit = "npc_winter_npc_phoenix", room = "bottom", x = 360, y = -5540, z = -96, yaw = 135 },
}

H.NPC_ROOM_ANCHORS = {
 left = { x = -4550, y = 0, z = 0, yaw = 0 },
 right = { x = 4550, y = 0, z = 0, yaw = 180 },
 bottom = { x = 0, y = -5200, z = -96, yaw = 90 },
}

local NPC_ROOM_RING_OFFSETS = {
 master = { dx = -150, dy = 240 },
 oracle = { dx = -150, dy = -240 },
 mephistopheles = { dx = 180, dy = 260 },
 yaykin = { dx = 180, dy = -260 },
 timber = { dx = 0, dy = 260 },
 ogre_magi = { dx = 0, dy = -260 },
 phoenix = { dx = 260, dy = 0 },
}

local models = DressingCfg.MODELS
local bounds = DressingCfg.MODEL_BOUNDS or {}
local particles = DressingCfg.PARTICLES
local flame = particles.flame
local glow = particles.glow
local wind = particles.wind
local flakes = particles.flakes
local halo = particles.halo

function H.getLayout()
 local prof = ArenaCfg.active()
 local map = prof.map or {}
 local rooms = prof.rooms or {}
 local north = rooms.north or { x = 0, y = 4720, z = 36, throneY = 5160, killRadius = 330 }
 local left = rooms.left or { x = -4550, y = 0, z = 0, shopX = -5210, radius = 540 }
 local right = rooms.right or { x = 4550, y = 0, z = 0, radius = 540 }
 local bottom = rooms.bottom or { x = 0, y = -4550, z = 0, radius = 540, spawnY = -5350, padY = -4408, gateY = -4060, padRadius = 114 }
 local coliseumHalf = map.coliseumHalf or 5000
 local profileId = prof.id or "current_6000"
 return {
  profileId = profileId,
  isInnerCourt = (profileId == "inner_3840" or profileId == "inner_5280"),
  scaleFactor = prof.scaleFactor or 1.0,
  courtHalf = map.courtHalf or 1920,
  courtMeshHalf = map.courtMeshHalf or map.courtHalf or 2160,
  courtZ = map.courtZ or -128,
  coliseumHalf = coliseumHalf,
  ringOffset = coliseumHalf - 5000,
  startPitZ = map.startPitZ or -96,
  north = north, left = left, right = right, bottom = bottom,
  thronePos = Vector(north.x or 0, north.throneY or 5160, north.z or 36),
  models = models,
 }
end

function H.precache(ctx)
 for _, m in pairs(models) do
  PrecacheModel("models/" .. m .. ".vmdl", ctx)
 end
 for _, p in ipairs({ flame, halo, wind, flakes, glow }) do
  PrecacheResource("particle", p, ctx)
 end
 for _, spec in ipairs(H.MERCHANT_SPECS) do
  if PrecacheUnitByNameSync then pcall(PrecacheUnitByNameSync, spec.unit, ctx) end
  if spec.booth then PrecacheModel(spec.booth.model, ctx) end
 end
 for _, spec in ipairs(H.NPC_TEST_SPECS) do
  if PrecacheUnitByNameSync then pcall(PrecacheUnitByNameSync, spec.unit, ctx) end
  for _, pr in ipairs(spec.props or {}) do PrecacheModel(pr.model, ctx) end
  for _, w in ipairs(spec.followWearables or {}) do PrecacheModel(w, ctx) end
 end
 local okN, NPCs = pcall(require, "winter.npcs")
 if okN and NPCs and type(NPCs.precache) == "function" then
  pcall(NPCs.precache, ctx)
 end
end

local function isEntValid(e)
 return e ~= nil and (not e.IsNull or not e:IsNull())
end

local function safeRemove(e)
 if isEntValid(e) and UTIL_Remove then
  pcall(UTIL_Remove, e)
 end
end

local function yawToForward(yaw)
 local rad = math.rad(yaw or 0)
 return Vector(math.cos(rad), math.sin(rad), 0)
end

local function spawnSimpleProp(modelPath, pos, yaw, scale)
 if not SpawnEntityFromTableSynchronous then return nil end
 return SpawnEntityFromTableSynchronous("prop_dynamic", {
  model = modelPath,
  origin = pos,
  angles = Vector(0, yaw or 0, 0),
  solid = 0,
  modelscale = scale or 1.0,
 })
end

local function attachFollowWearables(unit, modelList)
 local attached = {}
 if not isEntValid(unit) or not modelList or not SpawnEntityFromTableSynchronous then
  return attached
 end
 local origin = (unit.GetAbsOrigin and unit:GetAbsOrigin()) or Vector(0, 0, 0)
 for _, mdl in ipairs(modelList) do
  local propEnt = SpawnEntityFromTableSynchronous("prop_dynamic", {
   model = mdl,
   origin = origin,
   solid = 0,
  })
  if isEntValid(propEnt) then
   if propEnt.FollowEntity then pcall(propEnt.FollowEntity, propEnt, unit, true) end
   attached[#attached + 1] = propEnt
  end
 end
 return attached
end

local function makeInteractableUnit(unitName, pos, yaw, interactKind, interactId)
 if not CreateUnitByName then return nil end
 local teamNum = rawget(_G, "DOTA_TEAM_GOODGUYS") or 2
 local u = CreateUnitByName(unitName, pos, true, nil, nil, teamNum)
 if not isEntValid(u) then return nil end
 if u.SetAbsOrigin then pcall(u.SetAbsOrigin, u, pos) end
 if u.SetForwardVector then pcall(u.SetForwardVector, u, yawToForward(yaw)) end
 if u.AddNewModifier then
  local okM, mod = pcall(u.AddNewModifier, u, u, nil, "modifier_wc_npc_interactable", { duration = -1 })
  if okM and mod and mod.SetStackCount then
   pcall(mod.SetStackCount, mod, 0)
  end
 end
 u.wcInteractKind = interactKind
 u.wcInteractId = interactId
 return u
end

function H.spawnMerchants()
 local spawned = 0
 for _, spec in ipairs(H.MERCHANT_SPECS) do
  local existing = H.merchants[spec.id]
  if not isEntValid(existing) or (existing.IsAlive and not existing:IsAlive()) then
   local pos = Vector(spec.x, spec.y, spec.z)
   local u = makeInteractableUnit(spec.unit, pos, spec.yaw, "merchant", spec.id)
   if u then
    H.merchants[spec.id] = u
    spawned = spawned + 1
   end
  end
  if spec.booth and not isEntValid(H.merchantProps[spec.id]) then
   local b = spec.booth
   local bp = spawnSimpleProp(b.model, Vector(b.x, b.y, b.z), b.yaw, b.scale)
   if bp then H.merchantProps[spec.id] = bp end
  end
 end
 return spawned
end

function H.cleanupRestNpcs()
 for id, u in pairs(H.npcs) do
  safeRemove(u)
  H.npcs[id] = nil
 end
 for i = #H.npcProps, 1, -1 do
  safeRemove(H.npcProps[i])
  H.npcProps[i] = nil
 end
 for i = #H.npcWearables, 1, -1 do
  safeRemove(H.npcWearables[i])
  H.npcWearables[i] = nil
 end
end

local function specById(id)
 for _, spec in ipairs(H.NPC_TEST_SPECS) do
  if spec.id == id then return spec end
 end
 return nil
end

function H.spawnRestNpcs(mode, roomId, stageNpcs)
 H.cleanupRestNpcs()
 local spawned = {}
 if mode == "test" then
  for _, spec in ipairs(H.NPC_TEST_SPECS) do
   local pos = Vector(spec.x, spec.y, spec.z)
   local u = makeInteractableUnit(spec.unit, pos, spec.yaw, "npc", spec.id)
   if u then
    H.npcs[spec.id] = u
    spawned[#spawned + 1] = spec.id
    for _, pr in ipairs(spec.props or {}) do
     local pe = spawnSimpleProp(pr.model, Vector(pr.x, pr.y, pr.z), pr.yaw, pr.scale)
     if pe then H.npcProps[#H.npcProps + 1] = pe end
    end
    if spec.followWearables then
     local ws = attachFollowWearables(u, spec.followWearables)
     for _, w in ipairs(ws) do H.npcWearables[#H.npcWearables + 1] = w end
    end
   end
  end
  return spawned
 end

 -- Normal "game" mode: populate ONLY the active safe room with stage-gated NPCs.
 local anchor = H.NPC_ROOM_ANCHORS[roomId or "left"] or H.NPC_ROOM_ANCHORS.left
 local wanted = stageNpcs
 if type(wanted) ~= "table" then
  local okN, NPCs = pcall(require, "winter.npcs")
  if okN and NPCs and NPCs.state then wanted = NPCs.state.activeRestNpcs end
 end
 for _, npcId in ipairs(wanted or {}) do
  local spec = specById(npcId)
  if spec then
   local off = NPC_ROOM_RING_OFFSETS[npcId] or { dx = 120, dy = 0 }
   local pos = Vector(anchor.x + off.dx, anchor.y + off.dy, anchor.z)
   local u = makeInteractableUnit(spec.unit, pos, anchor.yaw, "npc", spec.id)
   if u then
    H.npcs[spec.id] = u
    spawned[#spawned + 1] = spec.id
    for _, pr in ipairs(spec.props or {}) do
     local dz = (pr.z or 0) - (spec.z or 0)
     local pe = spawnSimpleProp(pr.model, Vector(pos.x + 65, pos.y + 30, pos.z + dz), anchor.yaw, pr.scale)
     if pe then H.npcProps[#H.npcProps + 1] = pe end
    end
    if spec.followWearables then
     local ws = attachFollowWearables(u, spec.followWearables)
     for _, w in ipairs(ws) do H.npcWearables[#H.npcWearables + 1] = w end
    end
   end
  end
 end
 return spawned
end

function H.getInteractableKind(unit)
 if not isEntValid(unit) then return nil end
 if unit.wcInteractKind and unit.wcInteractId then
  return { kind = unit.wcInteractKind, id = unit.wcInteractId, unit = unit }
 end
 for id, u in pairs(H.merchants) do
  if u == unit then return { kind = "merchant", id = id, unit = u } end
 end
 for id, u in pairs(H.npcs) do
  if u == unit then return { kind = "npc", id = id, unit = u } end
 end
 return nil
end

function H.getNpcUnit(npcId)
 local u = H.npcs[npcId]
 if isEntValid(u) then return u end
 return nil
end

function H.getMerchantUnit(shopId)
 local u = H.merchants[shopId]
 if isEntValid(u) then return u end
 return nil
end

function H.findNearestShop(pos)
 if not pos then return nil, math.huge end
 local bestId, bestDist = nil, math.huge
 for id, u in pairs(H.merchants) do
  if isEntValid(u) and u.GetAbsOrigin then
   local d = (pos - u:GetAbsOrigin()):Length2D()
   if d < bestDist then bestId, bestDist = id, d end
  end
 end
 return bestId, bestDist
end

function H.findNearestNpc(pos)
 if not pos then return nil, math.huge end
 local bestId, bestDist = nil, math.huge
 for id, u in pairs(H.npcs) do
  if isEntValid(u) and u.GetAbsOrigin then
   local d = (pos - u:GetAbsOrigin()):Length2D()
   if d < bestDist then bestId, bestDist = id, d end
  end
 end
 return bestId, bestDist
end

-- Per-player proximity poll (0.2s interval). NEVER broadcasts modal state across players!
function H.pollProximity(team, opts)
 opts = opts or {}
 local shopOpenR = H.INTERACT_RADIUS.shopOpen
 local npcOpenR = H.INTERACT_RADIUS.npcOpen
 local closeR = H.INTERACT_RADIUS.autoClose
 for pid, h in pairs(team or {}) do
  if isEntValid(h) and (not h.IsAlive or h:IsAlive()) and h.GetAbsOrigin then
   local pos = h:GetAbsOrigin()
   local st = H.playerNear[pid] or { inShopRange = false, shopId = nil, nearbyNpc = nil, pendingTarget = nil }
   H.playerNear[pid] = st

   local sId, sDist = H.findNearestShop(pos)
   local prevInShop = st.inShopRange
   local prevShopId = st.shopId
   local nextInShop = prevInShop
   local nextShopId = prevShopId
   if sId and sDist <= shopOpenR then
    nextInShop = true
    nextShopId = sId
   elseif sDist > closeR then
    nextInShop = false
    nextShopId = nil
   end
   st.inShopRange = nextInShop
   st.shopId = nextShopId

   local nId, nDist = H.findNearestNpc(pos)
   local prevNpc = st.nearbyNpc
   local nextNpc = prevNpc
   if nId and nDist <= npcOpenR then
    nextNpc = nId
   elseif nDist > closeR then
    nextNpc = nil
   end
   st.nearbyNpc = nextNpc

   if (nextInShop ~= prevInShop or nextShopId ~= prevShopId) and type(opts.onShopRangeChanged) == "function" then
    opts.onShopRangeChanged(pid, nextInShop, nextShopId, prevInShop)
   end
   if nextNpc ~= prevNpc and type(opts.onNpcRangeChanged) == "function" then
    opts.onNpcRangeChanged(pid, nextNpc, prevNpc)
   end

   -- Auto-open on arrival after ExecuteOrderFilter redirected player to walk over.
   local pending = st.pendingTarget
   if pending then
    if pending.kind == "merchant" and nextInShop and nextShopId == pending.id then
     st.pendingTarget = nil
     if type(opts.onInteractOpen) == "function" then opts.onInteractOpen(pid, "merchant", pending.id) end
    elseif pending.kind == "npc" and nextNpc == pending.id then
     st.pendingTarget = nil
     if type(opts.onInteractOpen) == "function" then opts.onInteractOpen(pid, "npc", pending.id) end
    end
   end
  end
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
 if not opts or opts.trackDressing ~= false then
  H.dressingProps[#H.dressingProps + 1] = {
   key = key,
   model = spawnTbl.model,
   origin = { x = pos.x, y = pos.y, z = pos.z },
   scale = s,
   yaw = yaw or 0,
   pitch = pitch,
   roll = roll,
   skin = opts and opts.skin or nil,
   zone = (opts and opts.zone) or "outer",
  }
 end
 return e
end

local function spawnObstruction(v, blockFow)
 local bf = blockFow or 0
 local e = SpawnEntityFromTableSynchronous("point_simple_obstruction", {
  origin = v,
  block_fow = bf,
 })
 if e then
  H.combatBlocks[#H.combatBlocks + 1] = e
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

-- Outer flat Z=0 ring dressing (strictly outside central destructible court and sloped ramps |x|,|y| <= 3680).
local function spawnOuterRingDressing(layout)
 if not layout.isInnerCourt then return end
 local floorZ = (DressingCfg.RULES and DressingCfg.RULES.outerFloorZ) or 0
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
    spawnObstruction(op, 0)
    obsPoints[#obsPoints + 1] = { x = ox, y = oy, z = floorZ }
   end
  end

  for _, d in ipairs(arc.decor or {}) do
   prop(d.key, Vector(d.x, d.y, floorZ + (d.zOffset or 0)), d.yaw or 0, d.scale or 1, {
    skin = d.skin,
    pitch = d.pitch,
    roll = d.roll,
    zone = "combat_arc_decor:" .. arc.id,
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

 -- 2. Snowy pine groups near arc ends + standalone pines across outer wings (obstruction ONLY on large trunks)
 for _, p in ipairs(DressingCfg.COMBAT_PINES or {}) do
  local v = Vector(p.x, p.y, floorZ)
  prop(p.key, v, p.yaw or 0, p.scale or 1, {
   zone = "combat_pine:" .. (p.group or "solo"),
  })
  if p.hasObstruction then
   spawnObstruction(v, 0)
  end
 end

 -- 3. Scattered weathered boulders, tilted broken columns, slabs & snowdrifts (solid=0)
 for _, c in ipairs(DressingCfg.COMBAT_CLUTTER or {}) do
  prop(c.key, Vector(c.x, c.y, floorZ + (c.zOffset or 0)), c.yaw or 0, c.scale or 1, {
   pitch = c.pitch,
   roll = c.roll,
   skin = c.skin,
   zone = "combat_clutter",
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

    -- Legacy symmetric outer-wing pine/rock loops apply only to non-inner profiles;
    -- inner_3840 and inner_5280 replace them with asymmetric outer-ring constructions, pine groves & ruins
    -- in spawnOuterRingDressing(layout) to prevent overlap and preserve wide corridors.
    if not layout.isInnerCourt then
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

     local cliffKey = ((i + (s > 0 and 1 or 0)) % 2 == 0) and "cliff1" or "cliff2"
     prop(cliffKey, at(s * (3980 + dR), 4620 + dR, -10), yaw + s * 45, 0.96, {
      skin = (i + s > 0) and 1 or 0, zone = "outer_corner",
     })
    elseif s > 0 then
     -- Tuck one snowy cliff into each 90-degree outer wall corner ((+/-4560, +/-4560))
     -- keeping all 4 diagonal flat Z=0 plazas wide open for asymmetric ruins & corridors.
     local cliffKey = ((i / 2) % 2 == 0) and "cliff1" or "cliff2"
     prop(cliffKey, at(4680 + dR, 4680 + dR, -10), yaw + 45, 0.84, {
      skin = ((i / 2) % 2), zone = "outer_corner",
     })
    end

    if i ~= 4 then
     prop("tree", at(s * 792, 5200 + dR, 0), yaw + s * 19, 1.12, { zone = "outer_wing" })
    end

    -- Permanent stone rim & ramp mouth markers (derived from layout.courtMeshHalf; strictly outside central court incl. full footprint!)
    if layout.isInnerCourt then
     prop("rocks", at(s * 680, layout.courtMeshHalf - 90, -136), yaw, 0.72, { zone = "rim" })
     prop("lamp", at(s * 590, layout.courtMeshHalf - 120, -128), yaw, 1.02, { zone = "rim" })
    else
     prop("rocks", at(s * 394 * sf, 1390 * sf, -124), yaw, 0.64, { zone = "rim" })
     prop("lamp", at(s * 365 * sf, 976 * sf, -128), yaw, 1.0, { zone = "rim" })
    end
   end
  else
   -- Diagonal side: corner cliffs/drifts (legacy profiles only) & corner rim rubble
   for _, s in ipairs({ -1, 1 }) do
    if not layout.isInnerCourt then
     prop("cliff3", at(s * 960, 4420 + dR, -8), yaw + s * 28, 0.92, { skin = (i % 2), zone = "diag_wall" })
     prop("drift2", at(s * 1620, 4620 + dR, -6), yaw + 90 + s * 15, 0.95, { zone = "diag_wall" })
     prop("pine2", at(s * 1180, 4240 + dR, 0), yaw + s * 33, 1.56, { zone = "diag_wall" })
     prop("pineSnow", at(s * 1490, 4020 + dR, 0), yaw - s * 18, 1.22, { zone = "diag_wall" })
    end
    if layout.isInnerCourt then
     -- Diagonal corner rim: 2910 on inner_3840 (courtMeshHalf=2160), 3930 on inner_5280 (courtMeshHalf=2880).
     local diagRim = (layout.profileId == "inner_3840") and 2910 or 3930
     prop("rocks", at(s * 90, diagRim, -134), yaw + s * 32, 0.55, { zone = "rim" })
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

 -- 4. Asymmetric curved stone constructions, pine clusters & ruins on flat Z=0 outer wings (inner_3840 / inner_5280)
 spawnOuterRingDressing(layout)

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
