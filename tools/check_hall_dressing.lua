-- Standalone L2 verification for Ancient Winter Colosseum dressing, spatial playability,
-- VPK path integrity (patch 7052), precache, Start Hall gate isolation, and ET 121-tile hooks.
-- Usage: luajit tools/check_hall_dressing.lua [repo_root]

local repoRoot = arg and arg[1] or "."
repoRoot = repoRoot:gsub("[/\\]+$", "")
local vscripts = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. package.path

-- Minimal faithful Dota 2 Mock API
local VecMeta = {}
VecMeta.__index = VecMeta
local function mkVec(x, y, z)
 return setmetatable({ x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }, VecMeta)
end
VecMeta.__add = function(a, b) return mkVec(a.x + b.x, a.y + b.y, a.z + b.z) end
VecMeta.__sub = function(a, b) return mkVec(a.x - b.x, a.y - b.y, a.z - b.z) end
VecMeta.__tostring = function(a) return string.format("Vector(%.1f, %.1f, %.1f)", a.x, a.y, a.z) end
function VecMeta:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
_G.Vector = mkVec
_G.PATTACH_WORLDORIGIN = 0
_G.EF_NODRAW = 32
_G.DOTA_TEAM_BADGUYS = 3
_G.DAMAGE_TYPE_PHYSICAL = 1
_G.ACT_DOTA_ANCESTRAL_SPIRIT = 1
_G.ACT_DOTA_CAST_ABILITY_1 = 2
_G.LUA_MODIFIER_MOTION_NONE = 0
_G.LUA_MODIFIER_MOTION_VERTICAL = 1
_G.LUA_MODIFIER_MOTION_HORIZONTAL = 2

local env = {
 props = {},
 obstructions = {},
 particles = {},
 precachedModels = {},
 precachedParticles = {},
 fxSeq = 0,
 gameTime = 1.0,
}

local function resetEnv()
 env.props = {}
 env.obstructions = {}
 env.particles = {}
 env.precachedModels = {}
 env.precachedParticles = {}
 env.fxSeq = 0
 env.gameTime = 1.0
end

local function makeEnt(cls, tbl)
 local orig = tbl.origin and mkVec(tbl.origin.x, tbl.origin.y, tbl.origin.z) or mkVec(0, 0, 0)
 local e = {
  _cls = cls,
  _model = tbl.model,
  _origin = orig,
  _angles = tbl.angles,
  _scale = tbl.modelscale,
  _solid = tbl.solid,
  _skin = tbl.skin,
  _blockFow = tbl.block_fow,
  _null = false,
  _effects = 0,
 }
 function e:IsNull() return self._null end
 function e:GetAbsOrigin() return self._origin end
 function e:SetAbsOrigin(v) self._origin = mkVec(v.x, v.y, v.z) end
 function e:GetModelName() return self._model or "" end
 function e:GetClassname() return self._cls end
 function e:AddEffects(f) self._effects = self._effects + (f or 0); self._nodraw = true end
 function e:RemoveEffects(f) self._effects = math.max(0, self._effects - (f or 0)); self._nodraw = false end
 function e:HasNoDraw() return self._nodraw == true end
 function e:SetRenderColor() end
 function e:SetAbsAngles() end
 function e:GetName() return tbl.targetname or "" end
 return e
end

_G.SpawnEntityFromTableSynchronous = function(cls, tbl)
 local e = makeEnt(cls, tbl or {})
 if cls == "prop_dynamic" then
  env.props[#env.props + 1] = e
 elseif cls == "point_simple_obstruction" then
  env.obstructions[#env.obstructions + 1] = e
 end
 return e
end
_G.UTIL_Remove = function(e) if e then e._null = true end end
_G.PrecacheModel = function(m) env.precachedModels[#env.precachedModels + 1] = m end
_G.PrecacheResource = function(kind, path)
 if kind == "model" then env.precachedModels[#env.precachedModels + 1] = path
 elseif kind == "particle" then env.precachedParticles[#env.precachedParticles + 1] = path end
end
_G.PrecacheUnitByNameSync = function() end
_G.LinkLuaModifier = function() end
_G.DoEntFireByInstanceHandle = function() end
_G.DoUniqueString = function(p) env.fxSeq = env.fxSeq + 1; return tostring(p) .. "_" .. tostring(env.fxSeq) end
_G.ScreenShake = function() end
_G.EmitSoundOnLocationWithCaster = function() end
_G.GetGroundPosition = function(v) return mkVec(v.x, v.y, 0) end
_G.FindClearSpaceForUnit = function(u, v) if u and u.SetAbsOrigin then u:SetAbsOrigin(v) end end
_G.GridNav = { CanFindPath = function() return true end, IsTraversable = function() return true end, IsBlocked = function() return false end }
_G.PlayerResource = { SetCameraTarget = function() end }
_G.ParticleManager = {
 CreateParticle = function(_, path)
  env.fxSeq = env.fxSeq + 1
  env.particles[env.fxSeq] = { path = path, controls = {}, destroyed = false }
  return env.fxSeq
 end,
 SetParticleControl = function(_, id, idx, v)
  if env.particles[id] then env.particles[id].controls[idx] = v end
 end,
 DestroyParticle = function(_, id) if env.particles[id] then env.particles[id].destroyed = true end end,
 ReleaseParticleIndex = function() end,
}
_G.GameRules = {
 GetGameTime = function() return env.gameTime end,
 IsGamePaused = function() return false end,
 GetGameModeEntity = function() return { SetContextThink = function() end } end,
}
_G.Entities = {
 FindByName = function() return nil end,
 FindAllByClassname = function() return {} end,
}

-- Resolve VPK cache file (worktree or main repo root)
local function findVpkPaths()
 local candidates = {
  repoRoot .. "/local_vpk_cache/auto-7052-v2/vpk_paths.txt",
  "E:/Projects/tempdoner/local_vpk_cache/auto-7052-v2/vpk_paths.txt",
 }
 for _, p in ipairs(candidates) do
  local f = io.open(p, "r")
  if f then
   local set = {}
   local count = 0
   for line in f:lines() do
    local clean = line:gsub("\r", "")
    set[clean] = true
    count = count + 1
   end
   f:close()
   return set, count, p
  end
 end
 return nil, 0, nil
end

local passed, failed = 0, 0
local function check(name, fn)
 local ok, err = pcall(fn)
 if ok then
  passed = passed + 1
  print("[PASS] " .. name)
 else
  failed = failed + 1
  print("[FAIL] " .. name .. " -> " .. tostring(err))
 end
end

local function dist2D(x1, y1, x2, y2)
 local dx, dy = x1 - x2, y1 - y2
 return math.sqrt(dx * dx + dy * dy)
end

local ArenaCfg = require("winter.arena_cfg")
local DressingCfg = require("winter.hall_dressing_cfg")
local Hall = require("winter.hall")
local vpkSet, vpkCount, vpkPath = findVpkPaths()

-- 1. VPK path & forbidden frostivus_tree check + precache parity
check("vpk_paths_and_no_frostivus_tree", function()
 assert(vpkSet ~= nil, "vpk_paths.txt not found (required for strict patch-7052 verification)")
 print("       loaded " .. tostring(vpkCount) .. " VPK paths from " .. tostring(vpkPath))

 resetEnv()
 Hall.precache({})
 local precachedModelSet = {}
 for _, m in ipairs(env.precachedModels) do
  assert(not m:find("frostivus_tree", 1, true), "FORBIDDEN frostivus_tree precached: " .. m)
  assert(vpkSet[m], "Precached model missing from vpk_paths.txt: " .. m)
  precachedModelSet[m] = true
 end
 local precachedFxSet = {}
 for _, fx in ipairs(env.precachedParticles) do
  assert(vpkSet[fx], "Precached particle missing from vpk_paths.txt: " .. fx)
  precachedFxSet[fx] = true
 end
 for k, rel in pairs(DressingCfg.MODELS) do
  local full = "models/" .. rel .. ".vmdl"
  assert(not full:find("frostivus_tree", 1, true), "FORBIDDEN frostivus_tree in DressingCfg.MODELS." .. k)
  assert(vpkSet[full], "Config model missing from vpk_paths.txt (" .. k .. "): " .. full)
  assert(precachedModelSet[full], "Config model not precached (" .. k .. "): " .. full)
 end
 for k, fx in pairs(DressingCfg.PARTICLES) do
  assert(vpkSet[fx], "Config particle missing from vpk_paths.txt (" .. k .. "): " .. fx)
  assert(precachedFxSet[fx], "Config particle not precached (" .. k .. "): " .. fx)
 end

 ArenaCfg.ACTIVE_PROFILE = "inner_5280"
 Hall.init()
 for _, p in ipairs(env.props) do
  assert(not p._model:find("frostivus_tree", 1, true), "FORBIDDEN frostivus_tree spawned: " .. p._model)
  assert(vpkSet[p._model], "Spawned model missing from vpk_paths.txt: " .. p._model)
  assert(precachedModelSet[p._model], "Spawned model was not precached: " .. p._model)
 end
 for _, fx in pairs(env.particles) do
  assert(vpkSet[fx.path], "Spawned particle missing from vpk_paths.txt: " .. fx.path)
  assert(precachedFxSet[fx.path], "Spawned particle was not precached: " .. fx.path)
 end
end)

-- 2. 4 asymmetric curved stone constructions + height + obstruction parity
check("four_asymmetric_arcs_height_and_collision", function()
 assert(#Hall.arcStats == 4, "Expected exactly 4 combat arcs, got " .. tostring(#Hall.arcStats))
 local sectors, lens, radii = {}, {}, {}
 for _, st in ipairs(Hall.arcStats) do
  assert(not sectors[st.sector], "Duplicate sector: " .. st.sector)
  sectors[st.sector] = true
  assert(st.segmentCount >= 3, st.id .. " must have >= 3 wall segments")
  assert(st.minVisHeight >= 135 and st.maxVisHeight <= 195,
   string.format("%s visible height [%.1f, %.1f] outside [135, 195]", st.id, st.minVisHeight, st.maxVisHeight))
  -- Check consecutive obstruction spacing <= 64.5u and block_fow == 0
  for i = 2, #st.obstructionPoints do
   local a, b = st.obstructionPoints[i - 1], st.obstructionPoints[i]
   local gap = dist2D(a.x, a.y, b.x, b.y)
   assert(gap <= 64.5, string.format("%s obstruction gap %.1f > 64.5u", st.id, gap))
  end
  assert(#st.obstructionPoints >= 4, st.id .. " has too few obstructions: " .. #st.obstructionPoints)
  lens[#lens + 1] = st.arcLength
  radii[#radii + 1] = st.radius
  print(string.format("       arc %s (%s): len=%.0fu R=%.0fu segs=%d obs=%d visH=[%.1f,%.1f]",
   st.id, st.sector, st.arcLength, st.radius, st.segmentCount, st.obstructionCount, st.minVisHeight, st.maxVisHeight))
 end
 -- Verify non-symmetry (all 4 lengths & radii distinct!)
 for i = 1, 4 do
  for j = i + 1, 4 do
   assert(math.abs(lens[i] - lens[j]) >= 50, string.format("Arcs %d and %d have too-similar lengths: %.0f vs %.0f", i, j, lens[i], lens[j]))
   assert(math.abs(radii[i] - radii[j]) >= 100, string.format("Arcs %d and %d have too-similar radii: %.0f vs %.0f", i, j, radii[i], radii[j]))
  end
 end
end)

-- 3. Strict spatial playability guarantees
check("spatial_playability_clearances", function()
 local r = DressingCfg.RULES
 local minR, minLane, minRim = math.huge, math.huge, math.huge
 -- Check every combat prop (arcs, pines, clutter)
 for _, dp in ipairs(Hall.dressingProps) do
  if dp.zone:sub(1, 7) == "combat_" then
   local x, y = dp.origin.x, dp.origin.y
   local d = math.sqrt(x * x + y * y)
   local lane = math.min(math.abs(x), math.abs(y))
   local rim = math.min(r.courtHalf - math.abs(x), r.courtHalf - math.abs(y))
   if d < minR then minR = d end
   if lane < minLane then minLane = lane end
   if rim < minRim then minRim = rim end
   assert(d >= r.minCenterRadius, string.format("%s (%s) violates center clearance r=%.1f < %d", dp.key, dp.zone, d, r.minCenterRadius))
   assert(lane >= r.minCardinalClear, string.format("%s (%s) violates cardinal lane %.1f < %d", dp.key, dp.zone, lane, r.minCardinalClear))
   assert(rim >= r.minRimMargin, string.format("%s (%s) violates rim margin %.1f < %d", dp.key, dp.zone, rim, r.minRimMargin))
  end
 end
 -- Check every combat point_simple_obstruction
 assert(#Hall.combatBlocks > 0, "Expected combat point_simple_obstruction entities")
 for _, ob in ipairs(Hall.combatBlocks) do
  local p = ob:GetAbsOrigin()
  assert(ob._blockFow == 0, "Combat obstruction must have block_fow=0")
  local d = math.sqrt(p.x * p.x + p.y * p.y)
  local lane = math.min(math.abs(p.x), math.abs(p.y))
  local rim = math.min(r.courtHalf - math.abs(p.x), r.courtHalf - math.abs(p.y))
  assert(d >= r.minCenterRadius, string.format("Obstruction violates center clearance r=%.1f", d))
  assert(lane >= r.minCardinalClear, string.format("Obstruction violates cardinal lane %.1f", lane))
  assert(rim >= r.minRimMargin, string.format("Obstruction violates rim margin %.1f", rim))
 end
 -- Verify inter-arc passage clearance >= 500u
 local minInterArc = math.huge
 for i = 1, #Hall.arcStats do
  for j = i + 1, #Hall.arcStats do
   for _, a in ipairs(Hall.arcStats[i].obstructionPoints) do
    for _, b in ipairs(Hall.arcStats[j].obstructionPoints) do
     local d = dist2D(a.x, a.y, b.x, b.y)
     if d < minInterArc then minInterArc = d end
    end
   end
  end
 end
 assert(minInterArc >= r.minInterArcClear, string.format("Inter-arc clearance %.1f < %d", minInterArc, r.minInterArcClear))
 -- Verify pine obstruction rule: large pines obstructed, small pines & clutter NOT obstructed
 local pineObsCount, expectedLargePines = 0, 0
 for _, p in ipairs(DressingCfg.COMBAT_PINES) do
  if p.hasObstruction then
   assert(p.scale >= 1.0, "Only large pines (scale >= 1.0) should spawn trunk obstructions")
   expectedLargePines = expectedLargePines + 1
  end
 end
 local totalArcObs = 0
 for _, st in ipairs(Hall.arcStats) do totalArcObs = totalArcObs + st.obstructionCount end
 pineObsCount = #Hall.combatBlocks - totalArcObs
 assert(pineObsCount == expectedLargePines, string.format("Expected %d pine obstructions, got %d", expectedLargePines, pineObsCount))
 print(string.format("       minCenterR=%.0fu minCardinal=%.0fu minRim=%.0fu minInterArc=%.0fu totalObs=%d",
  minR, minLane, minRim, minInterArc, #Hall.combatBlocks))
end)

-- 4. Room identities, throne singleton & present_centered Z lift
check("room_identities_throne_and_present_lift", function()
 local byZone = {}
 for _, dp in ipairs(Hall.dressingProps) do
  byZone[dp.zone] = byZone[dp.zone] or {}
  byZone[dp.zone][dp.key] = (byZone[dp.zone][dp.key] or 0) + 1
 end
 assert(byZone.west_room and byZone.west_room.shop and byZone.west_room.shopTable and byZone.west_room.weaponRack
  and byZone.west_room.rug and byZone.west_room.firepit and byZone.west_room.barrel and byZone.west_room.crate,
  "West merchant market missing expected identity props")
 assert(byZone.east_room and byZone.east_room.sideShop and byZone.east_room.igloo and byZone.east_room.iceLrg
  and byZone.east_room.iceMed and byZone.east_room.slab1 and byZone.east_room.spire,
  "East Frostivus sanctuary missing expected identity props")
 assert(byZone.north_room and byZone.north_room.bannerWinter and byZone.north_room.gift and byZone.north_room.bowl,
  "North dais sanctuary missing expected identity props")
 assert(byZone.south_hall and byZone.south_hall.snowman and byZone.south_hall.gift and byZone.south_hall.villageTower,
  "South start hall missing expected identity props")
 assert(byZone.buttress and byZone.buttress.sconce and byZone.buttress.bannerWinter and byZone.buttress.banner,
  "Outer buttresses missing varied non-repetitive dressing")
 assert(byZone.vista and byZone.vista.villageTower and byZone.vista.villageHouse,
  "Outer corner vistas missing snow village silhouettes")
 -- Present Z lift check: present_centered pivot min.z = -45.325 must rest ON floor (z > 30 above room floor; South lower pitZ=-96)
 local checkedGifts = 0
 for _, dp in ipairs(Hall.dressingProps) do
  if dp.key == "gift" then
   local expectedLift = 45.325 * dp.scale
   local isSouthLower = dp.zone == "south_hall" and dp.origin.y <= -4800
   local baseZ = isSouthLower and -96 or (dp.zone == "south_hall" and 4 or 0)
   local minZ = isSouthLower and -70 or 30
   assert(dp.origin.z >= baseZ + expectedLift - 1 and dp.origin.z > minZ,
    string.format("Gift prop Z looks un-lifted (%s y=%.1f z=%.2f base=%d lift=%.2f)", dp.zone, dp.origin.y, dp.origin.z, baseZ, expectedLift))
   checkedGifts = checkedGifts + 1
  end
 end
 assert(checkedGifts >= 12, "Expected >= 12 lifted festive gifts, got " .. checkedGifts)
 -- Exactly 1 throne at (0, 5040, 36)
 local thrones = 0
 for _, p in ipairs(env.props) do
  if p._model == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl" then thrones = thrones + 1 end
 end
 assert(thrones == 1, "Expected exactly 1 throne prop, got " .. thrones)
 assert(Hall.throne:GetAbsOrigin().y == 5040 and Hall.throne:GetAbsOrigin().z == 36)
 assert(#Hall.pads == 4 and Hall.pads[1].v.y == -4288)
 assert(#Hall.gates == 2 and Hall.gates[1].v.y == -3940)
end)

-- 5. Start Hall gate opening must NOT remove combat arc obstructions
check("start_gate_open_preserves_combat_blocks", function()
 local beforeCombat = #Hall.combatBlocks
 local beforeGate = #Hall.blocks
 assert(beforeGate > 0 and beforeCombat > 0)
 local heroes = {}
 for i = 1, 4 do
  local pad = Hall.pads[i]
  heroes[i - 1] = {
   IsNull = function() return false end,
   IsAlive = function() return true end,
   GetAbsOrigin = function() return pad.v end,
  }
 end
 Hall.tick(heroes, 4, 1.0)
 Hall.tick(heroes, 4, 2.6)
 assert(Hall.open == true, "Start Hall gate should open")
 for _, gb in ipairs(Hall.blocks) do
  assert(gb:IsNull(), "Start Hall gate block should be removed")
 end
 local aliveCombat = 0
 for _, cb in ipairs(Hall.combatBlocks) do
  if not cb:IsNull() then aliveCombat = aliveCombat + 1 end
 end
 assert(aliveCombat == beforeCombat, string.format("Gate open damaged combat blocks: %d/%d alive", aliveCombat, beforeCombat))
end)

-- 6. Elder Titan 121-tile collapse & restore isolation + idempotency
check("et_121_tile_collapse_and_restore", function()
 -- Verify tile index math for all 121 tiles
 assert(select(1, Hall.tileIndexForXY(0, 0)) == 0 and select(2, Hall.tileIndexForXY(0, 0)) == 0)
 assert(select(1, Hall.tileIndexForXY(-2640, -2640)) == -5 and select(2, Hall.tileIndexForXY(-2640, -2640)) == -5)
 assert(select(1, Hall.tileIndexForXY(2640, 2640)) == 5 and select(2, Hall.tileIndexForXY(2640, 2640)) == 5)
 -- Find a populated tile holding BOTH props and obstructions
 local targetKey, targetBucket
 local keys = {}
 for k in pairs(Hall.tileProps) do keys[#keys + 1] = k end
 table.sort(keys)
 for _, k in ipairs(keys) do
  local b = Hall.tileProps[k]
  if #b.props > 0 and #b.obstructions > 0 then
   targetKey, targetBucket = k, b
   break
  end
 end
 assert(targetBucket ~= nil, "No combat tile bucket has both props and obstructions")
 -- Snapshot another populated tile to confirm untouched
 local otherBucket
 for _, k in ipairs(keys) do
  if k ~= targetKey and #Hall.tileProps[k].props > 0 and #Hall.tileProps[k].obstructions > 0 then
   otherBucket = Hall.tileProps[k]
   break
  end
 end
 assert(otherBucket ~= nil)
 local otherHome = otherBucket.props[1].homeOrigin
 local otherOb = otherBucket.obstructions[1].ent

 local affected = Hall.onTileCollapsed(targetBucket.i, targetBucket.j)
 assert(affected == #targetBucket.props + #targetBucket.obstructions, "Unexpected affected count: " .. affected)
 assert(Hall.onTileCollapsed(targetBucket.i, targetBucket.j) == 0, "Double collapse must be idempotent")
 for _, rec in ipairs(targetBucket.props) do
  assert(rec.ent:GetAbsOrigin().z == -1800, "Collapsed prop must drop to Z=-1800")
  assert(rec.ent:HasNoDraw(), "Collapsed prop must have EF_NODRAW")
 end
 for _, ob in ipairs(targetBucket.obstructions) do
  assert(ob.ent == nil, "Collapsed tile obstruction reference must clear")
 end
 -- Verify other tile untouched
 assert(otherBucket.props[1].ent:GetAbsOrigin().z == otherHome.z, "Other tile prop must NOT move")
 assert(not otherBucket.props[1].ent:HasNoDraw(), "Other tile prop must NOT gain EF_NODRAW")
 assert(not otherOb:IsNull(), "Other tile obstruction must stay alive")

 -- Restore and verify full restoration + idempotency
 local restored = Hall.onTilesRestored()
 assert(restored == #targetBucket.props + #targetBucket.obstructions, "Unexpected restored count: " .. restored)
 for _, rec in ipairs(targetBucket.props) do
  local p = rec.ent:GetAbsOrigin()
  assert(math.abs(p.x - rec.homeOrigin.x) < 0.01 and math.abs(p.y - rec.homeOrigin.y) < 0.01 and math.abs(p.z - rec.homeOrigin.z) < 0.01,
   "Restored prop did not return to exact homeOrigin")
  assert(not rec.ent:HasNoDraw(), "Restored prop must clear EF_NODRAW")
 end
 local obsCountBeforeSecond = #env.obstructions
 for _, ob in ipairs(targetBucket.obstructions) do
  assert(ob.ent ~= nil and not ob.ent:IsNull(), "Restored obstruction must be alive")
  assert(ob.ent._blockFow == 0, "Restored obstruction must keep block_fow=0")
 end
 assert(Hall.onTilesRestored() == 0, "Second onTilesRestored must be idempotent")
 assert(#env.obstructions == obsCountBeforeSecond, "Second onTilesRestored must NOT spawn duplicate obstructions")
end)

-- 7. Live elder_titan.lua pcall hook integration against Floor.drop & Floor.restoreAll (sync + animated per-tile)
check("elder_titan_floor_hooks_pcall", function()
 local ET = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 assert(Floor._wcHallHooked == true, "elder_titan.lua must hook Floor.drop / Floor.restoreAll")
 local b1, b2
 local sortedKeys = {}
 for k in pairs(Hall.tileProps) do sortedKeys[#sortedKeys + 1] = k end
 table.sort(sortedKeys)
 for _, k in ipairs(sortedKeys) do
  local bucket = Hall.tileProps[k]
  if #bucket.props > 0 and #bucket.obstructions > 0 then
   if not b1 then
    b1 = bucket
   elseif dist2D(b1.i * 480, b1.j * 480, bucket.i * 480, bucket.j * 480) >= 960 then
    b2 = bucket
    break
   end
  end
 end
 assert(b1 ~= nil and b2 ~= nil, "Need 2 populated combat tiles >= 960u apart for animated restore test")
 local function makeTile(b)
  local tid = "et_tile_" .. b.i .. "_" .. b.j
  local fakeBrush = makeEnt("func_brush", { targetname = tid, origin = mkVec(b.i * 480, b.j * 480, -168) })
  return tid, {
   id = tid, gx = b.i, gy = b.j,
   center = mkVec(b.i * 480, b.j * 480, -128),
   home = mkVec(b.i * 480, b.j * 480, -168),
   halfSize = 240, brush = fakeBrush, destructible = true, collapsed = false, state = "solid",
  }
 end
 local tid1, t1 = makeTile(b1)
 local tid2, t2 = makeTile(b2)
 local k1, k2 = b1.i .. "_" .. b1.j, b2.i .. "_" .. b2.j
 local fakeMgr = {
  team = {},
  world = { setUnavailableZone = function() end },
  objects = { registerHazard = function() end, removeHazard = function() end },
 }
 local fakeBoss = {
  IsNull = function() return false end,
  IsAlive = function() return true end,
  GetAbsOrigin = function() return mkVec(0, 0, -128) end,
 }
 local st = {
  boss = fakeBoss, center = mkVec(0, 0, -128), tiles = { [tid1] = t1, [tid2] = t2 },
  cfg = ET.CFG, closed = false, inside = ET.isInsideTile, falls = {},
 }
 local dropped = Floor.drop(fakeMgr, st, t1)
 assert(dropped == true, "Floor.drop should succeed on populated combat tile")
 assert(Hall.collapsedTiles[k1] == true, "Floor.drop must invoke Hall.onTileCollapsed(i, j)")
 assert(b1.props[1].ent:HasNoDraw(), "Prop should be hidden via ET Floor.drop hook")

 -- Synchronous restore (animate = false) restores immediately
 local restored = Floor.restoreAll(fakeMgr, st, { animate = false })
 assert(restored == 1, "Floor.restoreAll should restore 1 tile")
 assert(Hall.collapsedTiles[k1] == nil, "Floor.restoreAll(animate=false) must invoke Hall.onTilesRestored()")
 assert(not b1.props[1].ent:HasNoDraw(), "Prop should be visible via ET Floor.restoreAll(animate=false) hook")

 -- Animated restore (animate = true): props stay hidden while rising and restore per-tile ONLY when settled (u >= 1)
 env.gameTime = 10.0
 assert(Floor.drop(fakeMgr, st, t1) == true)
 assert(Floor.drop(fakeMgr, st, t2) == true)
 assert(Hall.collapsedTiles[k1] == true and Hall.collapsedTiles[k2] == true)
 assert(b1.props[1].ent:HasNoDraw() and b2.props[1].ent:HasNoDraw())
 local animRestored = Floor.restoreAll(fakeMgr, st, { animate = true, origin = t1.center })
 assert(animRestored == 2, "Animated Floor.restoreAll should queue 2 tiles")
 assert(t1.rise ~= nil and t2.rise ~= nil and t2.rise.startAt > t1.rise.startAt,
  "Tiles at different distances must settle at staggered times")
 assert(Hall.collapsedTiles[k1] == true and Hall.collapsedTiles[k2] == true,
  "Animated Floor.restoreAll must NOT restore Hall tiles synchronously at t=0")
 assert(b1.props[1].ent:HasNoDraw() and b1.props[1].ent:GetAbsOrigin().z == -1800,
  "Tile 1 props must stay hidden at t=0")
 assert(b2.props[1].ent:HasNoDraw() and b2.props[1].ent:GetAbsOrigin().z == -1800,
  "Tile 2 props must stay hidden at t=0")

 -- Mid-rise (t=10.4): both still rising -> both still hidden
 env.gameTime = 10.4
 Floor.tick(fakeMgr, st)
 assert(Hall.collapsedTiles[k1] == true and Hall.collapsedTiles[k2] == true,
  "Props must remain hidden while tiles are mid-rise")
 assert(b1.props[1].ent:HasNoDraw() and b2.props[1].ent:HasNoDraw())

 -- Tile 1 settled (t=10.85, dur=0.80), tile 2 still rising
 env.gameTime = 10.85
 Floor.tick(fakeMgr, st)
 assert(t1.rise == nil and t2.rise ~= nil, "Expected tile 1 settled while tile 2 still rising")
 assert(Hall.collapsedTiles[k1] == nil, "Tile 1 must restore immediately when settled")
 assert(not b1.props[1].ent:HasNoDraw() and b1.props[1].ent:GetAbsOrigin().z == b1.props[1].homeOrigin.z,
  "Tile 1 prop must return to homeOrigin when settled")
 assert(b1.obstructions[1].ent ~= nil and not b1.obstructions[1].ent:IsNull(),
  "Tile 1 obstruction must respawn when settled")
 assert(Hall.collapsedTiles[k2] == true, "Tile 2 must remain collapsed while still rising")
 assert(b2.props[1].ent:HasNoDraw() and b2.props[1].ent:GetAbsOrigin().z == -1800,
  "Tile 2 prop must remain hidden while still rising")
 assert(b2.obstructions[1].ent == nil, "Tile 2 obstruction must stay removed while still rising")
 assert(Hall.onTileRestored(b1.i, b1.j) == 0, "Hall.onTileRestored must be idempotent")

 -- Tile 2 settled (t=11.60)
 env.gameTime = 11.60
 Floor.tick(fakeMgr, st)
 assert(t2.rise == nil, "Expected tile 2 settled")
 assert(Hall.collapsedTiles[k2] == nil, "Tile 2 must restore when settled")
 assert(not b2.props[1].ent:HasNoDraw() and b2.props[1].ent:GetAbsOrigin().z == b2.props[1].homeOrigin.z)
 assert(b2.obstructions[1].ent ~= nil and not b2.obstructions[1].ent:IsNull())

 -- Floor.clear() mid-rise restores all remaining collapsed tiles immediately
 env.gameTime = 20.0
 assert(Floor.drop(fakeMgr, st, t1) == true)
 Floor.restoreAll(fakeMgr, st, { animate = true, origin = t1.center })
 assert(Hall.collapsedTiles[k1] == true)
 Floor.clear(fakeMgr, st)
 assert(Hall.collapsedTiles[k1] == nil and not b1.props[1].ent:HasNoDraw(),
  "Floor.clear() must immediately restore remaining rising Hall tiles")

 -- Confirm pcall isolation if Hall.onTileCollapsed or Hall.onTileRestored throws
 local origCollapse = Hall.onTileCollapsed
 local origTileRestore = Hall.onTileRestored
 t1.collapsed = false
 t1.state = "solid"
 Hall.onTileCollapsed = function() error("injected hall collapse error") end
 local okDrop, resDrop = pcall(Floor.drop, fakeMgr, st, t1)
 Hall.onTileCollapsed = origCollapse
 assert(okDrop and resDrop == true, "ET Floor.drop must stay safe via pcall if Hall throws")

 env.gameTime = 30.0
 Floor.restoreAll(fakeMgr, st, { animate = true, origin = t1.center })
 Hall.onTileRestored = function() error("injected hall tile restore error") end
 env.gameTime = 31.0
 local okTick = pcall(Floor.tick, fakeMgr, st)
 Hall.onTileRestored = origTileRestore
 assert(okTick, "Floor.tick must stay safe via pcall if Hall.onTileRestored throws")
 Floor.restoreAll(fakeMgr, st, { animate = false })
end)

-- 8. Multi-profile compatibility (current_6000 & enlarged_9000)
check("multi_profile_compatibility", function()
 local orig = ArenaCfg.ACTIVE_PROFILE
 for _, prof in ipairs({ { id = "current_6000", ty = 5160, py = -4408, gy = -4060 }, { id = "enlarged_9000", ty = 6660, py = -5908, gy = -5560 } }) do
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = prof.id
  Hall.init()
  assert(#Hall.arcStats == 0, prof.id .. " must NOT spawn inner_5280 combat arcs")
  assert(#Hall.combatBlocks == 0, prof.id .. " must NOT spawn inner_5280 combat blocks")
  assert(Hall.throne:GetAbsOrigin().y == prof.ty, prof.id .. " throne Y mismatch")
  assert(Hall.pads[1].v.y == prof.py, prof.id .. " pad Y mismatch")
  assert(Hall.gates[1].v.y == prof.gy, prof.id .. " gate Y mismatch")
  for _, p in ipairs(env.props) do
   assert(not p._model:find("frostivus_tree", 1, true), prof.id .. " must NOT spawn frostivus_tree")
  end
 end
 ArenaCfg.ACTIVE_PROFILE = orig
end)

print(string.format("\n=== check_hall_dressing.lua: %d PASS, %d FAIL ===", passed, failed))
if failed > 0 then os.exit(1) end
