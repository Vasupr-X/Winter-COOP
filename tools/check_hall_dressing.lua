-- Standalone L2 verification for Ancient Winter Colosseum dressing, central 3840x3840
-- exclusion zone (full scaled bounding footprints!), flat Z=0 outer-ring playability,
-- VPK path integrity (patch 7052), precache, Start Hall gate isolation, and removal of
-- dead Elder Titan tile-collapse Hall hooks.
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

local function readFileText(path)
 local f = assert(io.open(path, "r"), "Unable to open " .. path)
 local txt = f:read("*a")
 f:close()
 return txt
end

local ArenaCfg = require("winter.arena_cfg")
local DressingCfg = require("winter.hall_dressing_cfg")
local Hall = require("winter.hall")
local vpkSet, vpkCount, vpkPath = findVpkPaths()

-- Reverse map model path -> conservative base radius (handles aliases like tree/pine)
local modelToRadius = {}
for key, rel in pairs(DressingCfg.MODELS) do
 local full = "models/" .. rel .. ".vmdl"
 local rad = DressingCfg.FOOTPRINT_RADIUS and DressingCfg.FOOTPRINT_RADIUS[key]
 assert(rad ~= nil, "Missing DressingCfg.FOOTPRINT_RADIUS for model key: " .. key)
 if not modelToRadius[full] or rad > modelToRadius[full] then
  modelToRadius[full] = rad
 end
end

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
  assert(DressingCfg.FOOTPRINT_RADIUS[k] and DressingCfg.FOOTPRINT_RADIUS[k] > 0,
   "Missing positive FOOTPRINT_RADIUS for " .. k)
 end
 for k, fx in pairs(DressingCfg.PARTICLES) do
  assert(vpkSet[fx], "Config particle missing from vpk_paths.txt (" .. k .. "): " .. fx)
  assert(precachedFxSet[fx], "Config particle not precached (" .. k .. "): " .. fx)
 end

 ArenaCfg.ACTIVE_PROFILE = "inner_3840"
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

-- 2. Central 3840x3840 square ([-1920, 1920]^2) 100% FREE of ALL props & obstructions (full footprint!)
check("central_court_100pct_free_full_footprint", function()
 local r = DressingCfg.RULES
 local half = r.courtHalf
 local margin = r.courtMargin or 10
 local minPropGap, minPropDesc = math.huge, ""
 local minObsGap, minObsDesc = math.huge, ""
 assert(#env.props > 0, "Expected spawned props")
 for _, p in ipairs(env.props) do
  local orig = p:GetAbsOrigin()
  local s = p._scale or 1.0
  local baseR = modelToRadius[p._model]
  assert(baseR ~= nil, "No conservative footprint radius mapped for spawned model: " .. tostring(p._model))
  local footR = baseR * s
  local cheb = math.max(math.abs(orig.x), math.abs(orig.y))
  local gap = cheb - footR - half
  if gap < minPropGap then
   minPropGap = gap
   minPropDesc = string.format("%s @(%.0f,%.0f,%.0f) s=%.2f footR=%.1f", p._model:match("[^/]+$"), orig.x, orig.y, orig.z, s, footR)
  end
  assert(gap >= margin,
   string.format("Prop footprint enters/too close to [-%d,%d]^2: %s @(%.1f,%.1f) s=%.2f footR=%.1f gap=%.2f < %d",
    half, half, p._model, orig.x, orig.y, s, footR, gap, margin))
 end
 assert(#env.obstructions > 0, "Expected spawned obstructions")
 for _, ob in ipairs(env.obstructions) do
  local orig = ob:GetAbsOrigin()
  local gap = math.max(math.abs(orig.x), math.abs(orig.y)) - half
  if gap < minObsGap then
   minObsGap = gap
   minObsDesc = string.format("@(%.0f,%.0f,%.0f)", orig.x, orig.y, orig.z)
  end
  assert(gap >= margin,
   string.format("Obstruction enters/too close to [-%d,%d]^2: @(%.1f,%.1f) gap=%.2f < %d",
    half, half, orig.x, orig.y, gap, margin))
 end
 print(string.format("       checked %d props (tightest gap=+%.1fu: %s)", #env.props, minPropGap, minPropDesc))
 print(string.format("       checked %d obstructions (tightest gap=+%.1fu: %s)", #env.obstructions, minObsGap, minObsDesc))
end)

-- 3. 4 asymmetric curved stone constructions on flat Z=0 + height + obstruction parity
check("four_asymmetric_arcs_height_and_collision", function()
 assert(#Hall.arcStats == 4, "Expected exactly 4 outer-ring stone arcs, got " .. tostring(#Hall.arcStats))
 local sectors, lens, radii = {}, {}, {}
 for _, st in ipairs(Hall.arcStats) do
  assert(not sectors[st.sector], "Duplicate sector: " .. st.sector)
  sectors[st.sector] = true
  assert(st.segmentCount >= 3, st.id .. " must have >= 3 wall segments")
  assert(st.minVisHeight >= 135 and st.maxVisHeight <= 195,
   string.format("%s visible height [%.1f, %.1f] outside [135, 195]", st.id, st.minVisHeight, st.maxVisHeight))
  for _, pt in ipairs(st.points) do
   assert(math.abs(pt.z) <= 20, string.format("%s segment Z=%.1f not seated on outer flat Z=0", st.id, pt.z))
  end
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
 for i = 1, 4 do
  for j = i + 1, 4 do
   assert(math.abs(lens[i] - lens[j]) >= 50, string.format("Arcs %d and %d have too-similar lengths: %.0f vs %.0f", i, j, lens[i], lens[j]))
   assert(math.abs(radii[i] - radii[j]) >= 100, string.format("Arcs %d and %d have too-similar radii: %.0f vs %.0f", i, j, radii[i], radii[j]))
  end
 end
end)

-- 4. Flat Z=0 outer-ring playability: wide corridors, clear doorways, non-overlapping legacy props
check("outer_ring_playability_clearances", function()
 local r = DressingCfg.RULES
 local wallHalfThick = 85
 local minRampPass, minWallPass, minDoorGap = math.huge, math.huge, math.huge
 local minLegacyArcGap = math.huge

 local function checkDoorwayClear(label, x, y)
  if y > r.rampEnd and math.abs(x) < r.minDoorwayClear then
   error(string.format("%s (%.0f,%.0f) encroaches on North doorway approach (|x| < %d)", label, x, y, r.minDoorwayClear))
  end
  if y < -r.rampEnd and math.abs(x) < r.minDoorwayClearSouth then
   error(string.format("%s (%.0f,%.0f) encroaches on South doorway approach (|x| < %d)", label, x, y, r.minDoorwayClearSouth))
  end
  if math.abs(x) > r.rampEnd and math.abs(y) < r.minDoorwayClear then
   error(string.format("%s (%.0f,%.0f) encroaches on W/E doorway approach (|y| < %d)", label, x, y, r.minDoorwayClear))
  end
  local dg = math.huge
  if math.abs(y) > r.rampEnd then dg = math.min(dg, math.abs(x)) end
  if math.abs(x) > r.rampEnd then dg = math.min(dg, math.abs(y)) end
  if dg < minDoorGap then minDoorGap = dg end
 end

 -- Every combat_* prop must sit on flat Z=0 terrace outside rampEnd, inside buttressInner, and clear doorways
 local legacyFixed = {}
 for _, dp in ipairs(Hall.dressingProps) do
  local x, y = dp.origin.x, dp.origin.y
  if dp.zone:sub(1, 7) == "combat_" then
   local cheb = math.max(math.abs(x), math.abs(y))
   assert(cheb >= r.rampEnd, string.format("%s (%s) @(%.0f,%.0f) sits inside sloped ramp (< %d)", dp.key, dp.zone, x, y, r.rampEnd))
   assert(cheb <= r.buttressInner, string.format("%s (%s) @(%.0f,%.0f) sits inside outer wall/buttress (> %d)", dp.key, dp.zone, x, y, r.buttressInner))
   checkDoorwayClear(dp.key .. ":" .. dp.zone, x, y)
   if dp.zone:sub(1, 11) == "combat_arc:" then
    assert(math.abs(dp.origin.z) <= 20, string.format("Arc segment Z=%.1f off flat Z=0", dp.origin.z))
   elseif dp.zone:sub(1, 12) == "combat_pine:" then
    assert(dp.origin.z == 0, string.format("Pine Z=%.1f off flat Z=0", dp.origin.z))
   end
  elseif dp.zone == "doorway" or dp.zone == "buttress" or dp.zone == "wall_base" or dp.zone == "outer_corner" then
   legacyFixed[#legacyFixed + 1] = dp
  end
 end

 -- Every combat arc obstruction point must leave wide walkable corridors on BOTH ramp & buttress sides
 local allArcObs = {}
 for _, st in ipairs(Hall.arcStats) do
  for _, ob in ipairs(st.obstructionPoints) do
   allArcObs[#allArcObs + 1] = ob
   local cheb = math.max(math.abs(ob.x), math.abs(ob.y))
   local rampPass = cheb - wallHalfThick - r.rampEnd
   local wallPass = r.buttressInner - cheb - wallHalfThick
   if rampPass < minRampPass then minRampPass = rampPass end
   if wallPass < minWallPass then minWallPass = wallPass end
   assert(rampPass >= r.minRampPassage,
    string.format("%s ramp passage %.0fu < %du at (%.0f,%.0f)", st.id, rampPass, r.minRampPassage, ob.x, ob.y))
   assert(wallPass >= r.minWallPassage,
    string.format("%s wall/buttress passage %.0fu < %du at (%.0f,%.0f)", st.id, wallPass, r.minWallPassage, ob.x, ob.y))
   checkDoorwayClear(st.id .. "_obs", ob.x, ob.y)
   for _, lf in ipairs(legacyFixed) do
    local d = dist2D(ob.x, ob.y, lf.origin.x, lf.origin.y)
    if d < minLegacyArcGap then minLegacyArcGap = d end
    local minAllowed = (lf.zone == "outer_corner") and 400 or 260
    assert(d >= minAllowed,
     string.format("%s obs (%.0f,%.0f) overlaps/crowds %s %s (%.0f,%.0f) dist=%.0f < %d",
      st.id, ob.x, ob.y, lf.zone, lf.key, lf.origin.x, lf.origin.y, d, minAllowed))
   end
  end
 end

 -- Check large combat pines do not sit inside outer buttress braziers/wall_base drifts or arc walls
 for _, p in ipairs(DressingCfg.COMBAT_PINES) do
  if p.hasObstruction then
   assert(p.scale >= 1.0, "Only large pines (scale >= 1.0) should spawn trunk obstructions")
  else
   assert(p.scale < 1.0, "Large pines (scale >= 1.0) should have trunk obstruction enabled")
  end
  for _, ob in ipairs(allArcObs) do
   local d = dist2D(p.x, p.y, ob.x, ob.y)
   assert(d >= 200, string.format("Pine (%s %.0f,%.0f) crowds stone arc obstruction (%.0f,%.0f) dist=%.0f",
    p.key, p.x, p.y, ob.x, ob.y, d))
  end
  for _, lf in ipairs(legacyFixed) do
   if lf.zone == "buttress" and lf.key == "bowl" then
    local d = dist2D(p.x, p.y, lf.origin.x, lf.origin.y)
    assert(d >= 200, string.format("Pine (%s %.0f,%.0f) crowds buttress brazier (%.0f,%.0f) dist=%.0f",
     p.key, p.x, p.y, lf.origin.x, lf.origin.y, d))
   elseif lf.zone == "outer_corner" then
    local d = dist2D(p.x, p.y, lf.origin.x, lf.origin.y)
    assert(d >= 260, string.format("Pine (%s %.0f,%.0f) crowds outer_corner cliff (%.0f,%.0f) dist=%.0f",
     p.key, p.x, p.y, lf.origin.x, lf.origin.y, d))
   end
  end
 end

 -- Check EVERY combat obstruction block_fow=0 & parity
 assert(#Hall.combatBlocks > 0, "Expected outer-ring combat point_simple_obstruction entities")
 local expectedLargePines = 0
 for _, p in ipairs(DressingCfg.COMBAT_PINES) do
  if p.hasObstruction then expectedLargePines = expectedLargePines + 1 end
 end
 for _, ob in ipairs(Hall.combatBlocks) do
  assert(ob._blockFow == 0, "Outer-ring obstruction must have block_fow=0")
  local p = ob:GetAbsOrigin()
  checkDoorwayClear("combatBlock", p.x, p.y)
  assert(math.max(math.abs(p.x), math.abs(p.y)) >= r.rampEnd, "Obstruction inside sloped ramp!")
 end
 assert(#Hall.combatBlocks - #allArcObs == expectedLargePines,
  string.format("Expected %d pine obstructions, got %d", expectedLargePines, #Hall.combatBlocks - #allArcObs))

 -- Inter-arc separation across the 4 sectors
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
 assert(minInterArc >= r.minInterArcClear, string.format("Inter-arc clearance %.0f < %d", minInterArc, r.minInterArcClear))

 -- Confirm NO legacy symmetric mid-wing outer_wing pines or diag_wall props in inner_3840
 for _, dp in ipairs(Hall.dressingProps) do
  assert(dp.zone ~= "diag_wall", "inner_3840 should not spawn legacy diag_wall props")
  assert(dp.zone ~= "abyss_lip", "inner_3840 should not spawn abyss_lip icicles overhanging central court")
  if dp.zone == "outer_wing" then
   assert(dp.key == "tree", "inner_3840 outer_wing should only keep perimeter-outside trees, found " .. dp.key)
  end
 end

 print(string.format("       minRampPass=%.0fu minWallPass=%.0fu minDoorAxis=%.0fu minInterArc=%.0fu minLegacyArcGap=%.0fu totalObs=%d",
  minRampPass, minWallPass, minDoorGap, minInterArc, minLegacyArcGap, #Hall.combatBlocks))
end)

-- 5. Room identities, throne singleton & present_centered Z lift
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
 assert(byZone.outer_corner and (byZone.outer_corner.cliff1 or byZone.outer_corner.cliff2),
  "Outer corner cliffs missing")
 assert(byZone.vista and byZone.vista.villageTower and byZone.vista.villageHouse,
  "Outer corner vistas missing snow village silhouettes")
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
 local thrones = 0
 for _, p in ipairs(env.props) do
  if p._model == "models/items/wraith_king/arcana/wk_arc_throne_model.vmdl" then thrones = thrones + 1 end
 end
 assert(thrones == 1, "Expected exactly 1 throne prop, got " .. thrones)
 assert(Hall.throne:GetAbsOrigin().y == 5040 and Hall.throne:GetAbsOrigin().z == 36)
 assert(#Hall.pads == 4 and Hall.pads[1].v.y == -4288)
 assert(#Hall.gates == 2 and Hall.gates[1].v.y == -3940)
end)

-- 6. Start Hall gate opening must NOT remove outer-ring combatBlocks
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
 assert(aliveCombat == beforeCombat, string.format("Gate open damaged outer-ring blocks: %d/%d alive", aliveCombat, beforeCombat))
end)

-- 7. Dead Elder Titan Hall collapse/restore hooks cleanly removed
check("no_legacy_hall_tile_collapse_hooks", function()
 for _, sym in ipairs({ "tileIndexForXY", "onTileCollapsed", "onTileRestored", "onTilesRestored", "tileProps", "collapsedTiles" }) do
  assert(Hall[sym] == nil, "Hall." .. sym .. " must be removed now that central court is empty")
 end
 local etPath = vscripts .. "/winter/bosses/elder_titan.lua"
 local tfPath = vscripts .. "/winter/bosses/titan_floor.lua"
 local etSrc = readFileText(etPath)
 local tfSrc = readFileText(tfPath)
 local forbidden = { "onTileCollapsed", "onTileRestored", "onTilesRestored", "_wcHallHooked", "notifyHallTile", "getHall", "notifyTileSettled", "Floor.onTileSettled", "F.onTileSettled" }
 for _, pat in ipairs(forbidden) do
  assert(not etSrc:find(pat, 1, true), "elder_titan.lua still contains dead hook symbol: " .. pat)
  assert(not tfSrc:find(pat, 1, true), "titan_floor.lua still contains dead hook symbol: " .. pat)
 end
 local _ = require("winter.bosses.elder_titan")
 local Floor = require("winter.bosses.titan_floor")
 assert(Floor._wcHallHooked == nil, "titan_floor.lua must not have _wcHallHooked after loading elder_titan.lua")
end)

-- 8. Multi-profile compatibility (inner_5280, current_6000 & enlarged_9000)
check("multi_profile_compatibility", function()
 local orig = ArenaCfg.ACTIVE_PROFILE
 resetEnv()
 ArenaCfg.ACTIVE_PROFILE = "inner_5280"
 Hall.init()
 assert(#Hall.arcStats == 4, "inner_5280 must still spawn 4 outer-ring stone arcs")
 assert(Hall.throne:GetAbsOrigin().y == 5040)
 assert(Hall.pads[1].v.y == -4288)
 assert(Hall.gates[1].v.y == -3940)
 for _, p in ipairs(env.props) do
  assert(not p._model:find("frostivus_tree", 1, true), "inner_5280 must NOT spawn frostivus_tree")
 end
 for _, prof in ipairs({ { id = "current_6000", ty = 5160, py = -4408, gy = -4060 }, { id = "enlarged_9000", ty = 6660, py = -5908, gy = -5560 } }) do
  resetEnv()
  ArenaCfg.ACTIVE_PROFILE = prof.id
  Hall.init()
  assert(#Hall.arcStats == 0, prof.id .. " must NOT spawn inner outer-ring stone arcs")
  assert(#Hall.combatBlocks == 0, prof.id .. " must NOT spawn inner outer-ring combat blocks")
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
