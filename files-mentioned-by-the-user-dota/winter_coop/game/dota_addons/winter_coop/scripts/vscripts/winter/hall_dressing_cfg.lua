-- Pure-data Ancient Winter Colosseum dressing & tactical arena obstacle config.
-- Client-VM safe (zero require, zero engine globals).
-- Artistic direction (Owner-approved): "Ancient stone colosseum that has survived many
-- winters and is decorated for the New Year holiday." (Frostivus & Aghanim's Labyrinth).
-- Asset audit: EVERY model/particle path verified verbatim in patch 7052 vpk_paths.txt.
-- NEVER use models/props_tree/frostivus_tree.vmdl (reserved exclusively for Treant Protector).

local Cfg = {}

-- Exact model keys relative to "models/<path>.vmdl".
-- Models marked UNVERIFIED_VMDL_META exist verbatim in vpk_paths.txt (patch 7052),
-- but lack vmdl_meta.json bounds/pivot/skin entries and require L3/L4 visual verification.
Cfg.MODELS = {
 -- Existing architecture & core props (verified in vmdl_meta.json)
 column = "events/crownfall/survivors/architecture/palace/cf_palace_new_column_large_a_w_brazier",
 banner = "events/crownfall/survivors/architecture/palace/cf_palace_banner_a_static",
 arch = "events/crownfall/survivors/architecture/palace/cf_palace_outer_wall_a_back_arch",
 bowl = "events/crownfall/survivors/architecture/palace/cf_palace_brazier",
 throne = "items/wraith_king/arcana/wk_arc_throne_model",
 throneFallback = "events/crownfall/survivors/imperia_throne/imperia_throne",
 -- Reserve frostivus_tree.vmdl exclusively for Treant Protector's Enchanted Trees (Package 5 §8).
 tree = "props_tree/tree_pine_01_heavysnow",
 pine = "props_tree/tree_pine_01_heavysnow",
 pine2 = "props_tree/tree_pine_02_heavysnow", -- UNVERIFIED_VMDL_META
 pineSnow = "props_tree/tree_pine_snow_01", -- UNVERIFIED_VMDL_META
 rocks = "props_debris/riveredge_rocks_small001_snow",
 rocks2 = "props_debris/riveredge_rocks_small002_snow", -- UNVERIFIED_VMDL_META
 lamp = "props_debris/lantern001",
 gate = "props_generic/gate_wooden_closed_01",
 snowman = "props_frostivus/frostivus_snowman",
 igloo = "props_frostivus/frostivus_ancient/frostivus_igloo",
 gift = "props_winter/present_centered",
 shop = "props_debris/secret_shop001",
 sideShop = "props_structures/sideshop_radiant001", -- UNVERIFIED_VMDL_META
 shopTable = "props_structures/shopkeeper_table001", -- UNVERIFIED_VMDL_META
 weaponRack = "props_structures/weapon_rack_00", -- UNVERIFIED_VMDL_META
 crate = "props_debris/shop_set_box001",
 barrel = "props_generic/barrel_01",
 spire = "heroes/lich/ice_spire",
 -- Ancient weathered colosseum stone (verified in vmdl_meta.json; skins 0, 1)
 wall1 = "props_stone/colosseum_wall/colosseum_wall001",
 wall2 = "props_stone/colosseum_wall/colosseum_wall002",
 wall3 = "props_stone/colosseum_wall/colosseum_wall003",
 wall4 = "props_stone/colosseum_wall/colosseum_wall004",
 wall5 = "props_stone/colosseum_wall/colosseum_wall005",
 slab1 = "props_stone/colosseum_wall/colosseum_slab01",
 col0 = "props_stone/column/colosseum_column000", -- UNVERIFIED_VMDL_META
 col1 = "props_stone/column/colosseum_column001", -- UNVERIFIED_VMDL_META
 col2 = "props_stone/column/colosseum_column002", -- UNVERIFIED_VMDL_META
 -- Snow, cliffs & ice (verified in vmdl_meta.json; cliffs have skins 0, 1)
 cliff1 = "props_nature/cliff_wall001_snow",
 cliff2 = "props_nature/cliff_wall002_snow",
 cliff3 = "props_nature/cliff_wall003_snow",
 cliff4 = "props_nature/cliff_wall004_snow",
 drift1 = "props_winter/snowdrift_001",
 drift2 = "props_winter/snowdrift_002",
 driftLrg = "props_winter/snowdrift_straight_lrg",
 icicle = "props_winter/icicle_01",
 iceLrg = "props_winter/ice_spike_lrg",
 iceMed = "props_winter/ice_spike_med",
 -- Festive accents, merchant room & distant winter village (UNVERIFIED_VMDL_META)
 bannerWinter = "props_teams/banner_radiant_winter", -- UNVERIFIED_VMDL_META
 sconce = "props_structures/sconce_coloseum_000", -- UNVERIFIED_VMDL_META
 rug = "props_carnival/carnival_rug/carnival_rug", -- UNVERIFIED_VMDL_META
 firepit = "props_carnival/carnival_firepit/carnival_firepit", -- UNVERIFIED_VMDL_META
 villageHouse = "props_structures/snow_village_building_1", -- UNVERIFIED_VMDL_META
 villageTower = "props_structures/snow_village_tower_1", -- UNVERIFIED_VMDL_META
}

-- Verified vmdl_meta.json vertical bounds (minZ, maxZ), skin counts, ground-seating offsets,
-- and conservative horizontal bounding-circle radii (rXY = ceil(max corner distance in XY))
-- from local_vpk_cache/auto-7052-v2/vmdl_meta.json.
-- present_centered has pivot mid-body (minZ = -45.325) so lift Z by +45.325 * scale.
-- riveredge_rocks_small001_snow starts above 0 (minZ = +10.615) so sink Z by -12 * scale.
-- icicle_01 is top-pivoted (minZ = -63.999, maxZ = 0.781) and hangs down from eaves/rims.
-- cf_palace_banner_a_static is top-pivoted (minZ = -516.849, maxZ = 0) and hangs down.
Cfg.MODEL_BOUNDS = {
 wall1 = { minZ = -257.283, maxZ = 156.751, skinCount = 2, rXY = 161 },
 wall2 = { minZ = -256.000, maxZ = 146.165, skinCount = 2, rXY = 195 },
 wall3 = { minZ = -261.507, maxZ = 147.106, skinCount = 2, rXY = 236 },
 wall4 = { minZ = -257.219, maxZ = 147.106, skinCount = 2, rXY = 160 },
 wall5 = { minZ = -256.956, maxZ = 146.679, skinCount = 2, rXY = 160 },
 slab1 = { minZ = -1.903, maxZ = 14.876, skinCount = 1, rXY = 77 },
 cliff1 = { minZ = -2.591, maxZ = 306.471, skinCount = 2, rXY = 291 },
 cliff2 = { minZ = -0.753, maxZ = 300.157, skinCount = 2, rXY = 225 },
 cliff3 = { minZ = -3.402, maxZ = 173.005, skinCount = 2, rXY = 193 },
 cliff4 = { minZ = -2.219, maxZ = 183.241, skinCount = 2, rXY = 165 },
 gift = { minZ = -45.325, maxZ = 66.727, skinCount = 2, zLift = 45.325, rXY = 63 },
 rocks = { minZ = 10.615, maxZ = 57.070, skinCount = 1, rXY = 89 },
 icicle = { minZ = -63.999, maxZ = 0.781, skinCount = 1, rXY = 23 },
 banner = { minZ = -516.849, maxZ = 0.000, skinCount = 1, rXY = 44 },
 iceLrg = { minZ = -12.000, maxZ = 208.057, skinCount = 1, rXY = 84 },
 iceMed = { minZ = -12.000, maxZ = 147.039, skinCount = 1, rXY = 75 },
 drift1 = { minZ = -7.230, maxZ = 60.033, skinCount = 1, rXY = 191 },
 drift2 = { minZ = -5.642, maxZ = 88.642, skinCount = 1, rXY = 255 },
 driftLrg = { minZ = -12.000, maxZ = 211.189, skinCount = 1, rXY = 343 },
 spire = { minZ = 56.268, maxZ = 474.418, skinCount = 1, rXY = 76 },
}

-- Conservative worst-case XY footprint radius at scale=1.0 for EVERY model key.
-- Keys present in vmdl_meta.json use ceil(max XY corner distance); UNVERIFIED_VMDL_META
-- keys use conservative upper bounds (flagged in comments).
Cfg.FOOTPRINT_RADIUS = {
 column = 191,
 banner = 44,
 arch = 183,
 bowl = 75,
 throne = 256,
 throneFallback = 830,
 tree = 131,
 pine = 131,
 pine2 = 155,       -- UNVERIFIED_VMDL_META conservative
 pineSnow = 155,    -- UNVERIFIED_VMDL_META conservative
 rocks = 89,
 rocks2 = 110,      -- UNVERIFIED_VMDL_META conservative
 lamp = 20,
 gate = 271,
 snowman = 105,
 igloo = 135,
 gift = 63,
 shop = 196,
 sideShop = 240,    -- UNVERIFIED_VMDL_META conservative
 shopTable = 150,   -- UNVERIFIED_VMDL_META conservative
 weaponRack = 140,  -- UNVERIFIED_VMDL_META conservative
 crate = 70,
 barrel = 58,
 spire = 76,
 wall1 = 161,
 wall2 = 195,
 wall3 = 236,
 wall4 = 160,
 wall5 = 160,
 slab1 = 77,
 col0 = 260,        -- UNVERIFIED_VMDL_META conservative (covers tilted column length)
 col1 = 260,        -- UNVERIFIED_VMDL_META conservative
 col2 = 260,        -- UNVERIFIED_VMDL_META conservative
 cliff1 = 291,
 cliff2 = 225,
 cliff3 = 193,
 cliff4 = 165,
 drift1 = 191,
 drift2 = 255,
 driftLrg = 343,
 icicle = 23,
 iceLrg = 84,
 iceMed = 75,
 bannerWinter = 70, -- UNVERIFIED_VMDL_META conservative
 sconce = 60,       -- UNVERIFIED_VMDL_META conservative
 rug = 220,         -- UNVERIFIED_VMDL_META conservative
 firepit = 100,     -- UNVERIFIED_VMDL_META conservative
 villageHouse = 350,-- UNVERIFIED_VMDL_META conservative
 villageTower = 300,-- UNVERIFIED_VMDL_META conservative
}

Cfg.PARTICLES = {
 flame = "models/events/crownfall/survivors/particles/crownfall_palace_brazier_fire.vpcf",
 glow = "models/events/crownfall/survivors/particles/crownfall_palace_brazier_fire_glow.vpcf",
 wind = "particles/rain_fx/snow_drift.vpcf",
 flakes = "particles/rain_fx/snow_b.vpcf",
 halo = "particles/ui_mouseactions/range_finder_aoe.vpcf",
}

-- Strict spatial playability contract for inner_3840 (Option A: 8x8 x 480u):
-- 1. Central 3840x3840 court ([-1920, 1920]^2, all 64 ET tiles) is 100% FREE of all
--    permanent prop_dynamic & point_simple_obstruction entities (full scaled footprint!).
-- 2. All 4 asymmetric curved stone constructions, pine clusters, standalone pines & ruins
--    live on the flat Z = 0 outer snow wings/terraces (S = -120: ramps end at 3680,
--    outer walls at 4880, buttresses protrude inward to 4820).
Cfg.RULES = {
 profileId = "inner_3840",
 courtHalf = 1920,
 courtMargin = 10,
 floorZ = -128,
 outerFloorZ = 0,
 rampEnd = 3680,
 outerWallInner = 4880,
 buttressInner = 4820,
 doorwayNorth = 1000,
 doorwaySouth = 1280,
 minDoorwayClear = 1500,
 minDoorwayClearSouth = 1750,
 minRampPassage = 240,
 minWallPassage = 220,
 minInterArcClear = 1200,
 obstructionStep = 64,
 wallVisHeightMin = 135,
 wallVisHeightMax = 195,
}

-- 4 deliberately asymmetric curved ancient stone constructions on the flat Z = 0 outer
-- snow wings/terraces (NW, NE, SE, SW sectors).
-- Every wall segment uses real weathered colosseum_wall001..005.vmdl (zMin ~ -257, zMax ~ +157).
-- Placing origins near outerFloorZ = 0 with scale ~0.95..1.06 & zOffset -4..+14 yields
-- visible height strictly ~135..181u above Z = 0 (slightly above hero height, never blocking camera).
-- Field names COMBAT_ARCS / COMBAT_PINES / COMBAT_CLUTTER are preserved for back-compat.
Cfg.COMBAT_ARCS = {
 {
  id = "nw_bastion",
  sector = "NW",
  cx = -3080, cy = 3420, radius = 1240,
  startDeg = 148, endDeg = 194, -- arc len ~996u, 5-seg bastion curving from West wing into NW corner
  segments = {
   { u = 0.08, key = "wall5", scale = 0.96, zOffset = -2, skin = 0, yawFlip = true },
   { u = 0.28, key = "wall1", scale = 1.03, zOffset = 10, skin = 1 },
   { u = 0.50, key = "wall4", scale = 1.05, zOffset = 12, skin = 0 },
   { u = 0.72, key = "wall1", scale = 1.01, zOffset = 6, skin = 0 },
   { u = 0.92, key = "wall5", scale = 0.95, zOffset = -3, skin = 1 },
  },
  -- Low ruined rock spurs, flagstones, snowdrifts & boulders hugging the stone arc on flat Z = 0
  decor = {
   { key = "cliff3", x = -4120, y = 4120, zOffset = -10, yaw = 140, scale = 0.72, skin = 0 },
   { key = "drift1", x = -4365, y = 3910, zOffset = -4, yaw = 128, scale = 0.92 },
   { key = "drift2", x = -4425, y = 3360, zOffset = -6, yaw = 96, scale = 0.68 },
   { key = "slab1", x = -4040, y = 3760, zOffset = 2, yaw = 35, scale = 1.10 },
   { key = "slab1", x = -4140, y = 3260, zOffset = 2, yaw = 115, scale = 0.96 },
   { key = "rocks", x = -4000, y = 4235, zOffset = -12, yaw = 62, scale = 0.90 },
   { key = "rocks2", x = -4120, y = 3040, zOffset = -10, yaw = 19, scale = 0.88 },
   { key = "lamp", x = -4080, y = 3550, zOffset = 0, yaw = 0, scale = 1.05 },
  },
 },
 {
  id = "ne_crescent",
  sector = "NE",
  cx = 2640, cy = 3480, radius = 820,
  startDeg = 60, endDeg = 114, -- arc len ~773u, 4-seg concave pocket along North wing opening to ramp
  segments = {
   { u = 0.10, key = "wall5", scale = 0.97, zOffset = -1, skin = 1, yawFlip = true },
   { u = 0.36, key = "wall4", scale = 1.04, zOffset = 10, skin = 0 },
   { u = 0.64, key = "wall2", scale = 1.02, zOffset = 7, skin = 1, yawDelta = -18 },
   { u = 0.90, key = "wall5", scale = 0.96, zOffset = -4, skin = 0 },
  },
  decor = {
   { key = "cliff4", x = 3105, y = 4215, zOffset = -10, yaw = 42, scale = 0.68, skin = 1 },
   { key = "drift1", x = 2660, y = 4455, zOffset = -5, yaw = -88, scale = 0.90 },
   { key = "slab1", x = 2850, y = 4050, zOffset = 2, yaw = 102, scale = 1.08 },
   { key = "slab1", x = 2470, y = 4040, zOffset = 2, yaw = 18, scale = 0.98 },
   { key = "rocks", x = 2195, y = 4225, zOffset = -11, yaw = 145, scale = 0.88 },
   { key = "rocks2", x = 3180, y = 4010, zOffset = -10, yaw = 278, scale = 0.84 },
   { key = "lamp", x = 2675, y = 4110, zOffset = 0, yaw = -90, scale = 1.05 },
  },
 },
 {
  id = "se_rampart",
  sector = "SE",
  cx = 2900, cy = -2460, radius = 1380,
  startDeg = -22, endDeg = 14, -- arc len ~867u, 4-seg broad shallow rampart along East wing
  segments = {
   { u = 0.09, key = "wall4", scale = 1.00, zOffset = 4, skin = 1 },
   { u = 0.35, key = "wall1", scale = 1.06, zOffset = 14, skin = 0 },
   { u = 0.65, key = "wall4", scale = 1.02, zOffset = 8, skin = 1 },
   { u = 0.91, key = "wall5", scale = 0.95, zOffset = -2, skin = 0 },
  },
  decor = {
   { key = "cliff4", x = 4345, y = -2955, zOffset = -12, yaw = 310, scale = 0.70, skin = 0 },
   { key = "drift2", x = 4435, y = -2470, zOffset = -6, yaw = 4, scale = 0.64 },
   { key = "slab1", x = 4060, y = -2710, zOffset = 2, yaw = 54, scale = 1.10 },
   { key = "slab1", x = 4080, y = -2310, zOffset = 2, yaw = 141, scale = 0.94 },
   { key = "rocks", x = 4180, y = -3110, zOffset = -12, yaw = 88, scale = 0.92 },
   { key = "rocks2", x = 4140, y = -2020, zOffset = -10, yaw = 205, scale = 0.86 },
   { key = "lamp", x = 4100, y = -2520, zOffset = 0, yaw = 180, scale = 1.05 },
  },
 },
 {
  id = "sw_ruin",
  sector = "SW",
  cx = -2960, cy = -4760, radius = 560,
  startDeg = 62, endDeg = 118, -- arc len ~547u, 3-seg tight skirmish ruin convex toward South ramp
  segments = {
   { u = 0.14, key = "wall5", scale = 0.98, zOffset = 1, skin = 0, yawFlip = true },
   { u = 0.50, key = "wall3", scale = 1.03, zOffset = 9, skin = 1, yawDelta = 12 },
   { u = 0.86, key = "wall5", scale = 0.95, zOffset = -4, skin = 1 },
  },
  decor = {
   { key = "cliff3", x = -3335, y = -4315, zOffset = -10, yaw = 215, scale = 0.64, skin = 1 },
   { key = "drift1", x = -2960, y = -4410, zOffset = -4, yaw = 92, scale = 0.86 },
   { key = "slab1", x = -2810, y = -4040, zOffset = 2, yaw = 22, scale = 1.04 },
   { key = "rocks", x = -2610, y = -4285, zOffset = -12, yaw = 310, scale = 0.88 },
   { key = "rocks2", x = -3395, y = -4095, zOffset = -10, yaw = 74, scale = 0.82 },
   { key = "lamp", x = -2960, y = -4035, zOffset = 0, yaw = 90, scale = 1.00 },
  },
 },
}

-- Snowy pine groups near arc ends + standalone pines framing all 4 flat Z = 0 outer wings.
-- Small point_simple_obstruction is spawned ONLY on trunk centers of large pines (hasObstruction = true).
Cfg.COMBAT_PINES = {
 -- NW arc end clusters (West wing & NW corner)
 { key = "pine", x = -4060, y = 4420, yaw = 18, scale = 1.22, hasObstruction = true, group = "nw_end" },
 { key = "pineSnow", x = -3760, y = 4480, yaw = 104, scale = 0.88, hasObstruction = false, group = "nw_end" },
 { key = "pine2", x = -4380, y = 4240, yaw = 247, scale = 0.84, hasObstruction = false, group = "nw_end" },
 { key = "pine", x = -4360, y = 2860, yaw = 63, scale = 1.28, hasObstruction = true, group = "nw_end" },
 { key = "pine2", x = -4030, y = 2880, yaw = 192, scale = 0.86, hasObstruction = false, group = "nw_end" },
 { key = "pineSnow", x = -4220, y = 2580, yaw = 301, scale = 1.14, hasObstruction = true, group = "nw_end" },
 -- NW standalone pines along North & West wings
 { key = "pine", x = -3260, y = 4360, yaw = 42, scale = 1.24, hasObstruction = true, group = "nw_solo" },
 { key = "pine2", x = -2960, y = 4460, yaw = 165, scale = 0.86, hasObstruction = false, group = "nw_solo" },
 { key = "pineSnow", x = -2420, y = 4220, yaw = 288, scale = 1.12, hasObstruction = true, group = "nw_solo" },
 { key = "pine", x = -1940, y = 4410, yaw = 77, scale = 1.18, hasObstruction = true, group = "nw_solo" },
 { key = "pine2", x = -1680, y = 4240, yaw = 214, scale = 0.82, hasObstruction = false, group = "nw_solo" },
 { key = "pine2", x = -4240, y = 1980, yaw = 119, scale = 1.20, hasObstruction = true, group = "nw_solo" },
 { key = "pineSnow", x = -4080, y = 1720, yaw = 344, scale = 0.86, hasObstruction = false, group = "nw_solo" },

 -- NE arc end clusters (North wing)
 { key = "pine", x = 2030, y = 4380, yaw = 41, scale = 1.20, hasObstruction = true, group = "ne_end" },
 { key = "pineSnow", x = 1860, y = 4120, yaw = 158, scale = 0.84, hasObstruction = false, group = "ne_end" },
 { key = "pine2", x = 1620, y = 4320, yaw = 294, scale = 1.10, hasObstruction = true, group = "ne_end" },
 { key = "pine2", x = 3380, y = 4400, yaw = 117, scale = 1.26, hasObstruction = true, group = "ne_end" },
 { key = "pineSnow", x = 3580, y = 4120, yaw = 231, scale = 0.86, hasObstruction = false, group = "ne_end" },
 -- NE standalone pines framing corner plaza & East wing
 { key = "pine", x = 4080, y = 4180, yaw = 52, scale = 1.32, hasObstruction = true, group = "ne_solo" },
 { key = "pine2", x = 4240, y = 3820, yaw = 173, scale = 0.90, hasObstruction = false, group = "ne_solo" },
 { key = "pine", x = 4160, y = 3260, yaw = 266, scale = 1.22, hasObstruction = true, group = "ne_solo" },
 { key = "pineSnow", x = 4340, y = 2920, yaw = 95, scale = 0.88, hasObstruction = false, group = "ne_solo" },
 { key = "pine2", x = 4200, y = 2320, yaw = 208, scale = 1.16, hasObstruction = true, group = "ne_solo" },
 { key = "pine", x = 4080, y = 1840, yaw = 317, scale = 1.10, hasObstruction = true, group = "ne_solo" },

 -- SE arc end clusters (East wing)
 { key = "pine", x = 4340, y = -1820, yaw = 76, scale = 1.18, hasObstruction = true, group = "se_end" },
 { key = "pineSnow", x = 4040, y = -1700, yaw = 212, scale = 0.82, hasObstruction = false, group = "se_end" },
 { key = "pine2", x = 4360, y = -3360, yaw = 335, scale = 1.28, hasObstruction = true, group = "se_end" },
 { key = "pineSnow", x = 4040, y = -3520, yaw = 148, scale = 0.88, hasObstruction = false, group = "se_end" },
 -- SE standalone pines framing corner plaza & South wing
 { key = "pine", x = 4040, y = -4100, yaw = 139, scale = 1.30, hasObstruction = true, group = "se_solo" },
 { key = "pine2", x = 3600, y = -4280, yaw = 244, scale = 0.88, hasObstruction = false, group = "se_solo" },
 { key = "pineSnow", x = 3180, y = -4360, yaw = 36, scale = 1.16, hasObstruction = true, group = "se_solo" },
 { key = "pine", x = 2660, y = -4140, yaw = 191, scale = 1.20, hasObstruction = true, group = "se_solo" },
 { key = "pine2", x = 2180, y = -4380, yaw = 298, scale = 0.84, hasObstruction = false, group = "se_solo" },
 { key = "pine", x = 1960, y = -4140, yaw = 68, scale = 1.08, hasObstruction = true, group = "se_solo" },

 -- SW arc end clusters (South wing)
 { key = "pine", x = -2360, y = -4340, yaw = 264, scale = 1.16, hasObstruction = true, group = "sw_end" },
 { key = "pineSnow", x = -2160, y = -4080, yaw = 88, scale = 0.84, hasObstruction = false, group = "sw_end" },
 { key = "pine2", x = -1940, y = -4380, yaw = 183, scale = 1.10, hasObstruction = true, group = "sw_end" },
 { key = "pine2", x = -3560, y = -4380, yaw = 319, scale = 1.24, hasObstruction = true, group = "sw_end" },
 { key = "pineSnow", x = -3760, y = -4080, yaw = 49, scale = 0.86, hasObstruction = false, group = "sw_end" },
 -- SW standalone pines framing corner plaza & West wing
 { key = "pine", x = -4180, y = -4060, yaw = 229, scale = 1.32, hasObstruction = true, group = "sw_solo" },
 { key = "pine2", x = -4320, y = -3560, yaw = 12, scale = 0.88, hasObstruction = false, group = "sw_solo" },
 { key = "pine", x = -4160, y = -3040, yaw = 144, scale = 1.22, hasObstruction = true, group = "sw_solo" },
 { key = "pineSnow", x = -4280, y = -2420, yaw = 278, scale = 0.86, hasObstruction = false, group = "sw_solo" },
 { key = "pine2", x = -4100, y = -1940, yaw = 61, scale = 1.14, hasObstruction = true, group = "sw_solo" },
}

-- Scattered ancient clutter (boulders, fallen broken columns, flat slabs, low snowdrifts)
-- across the flat Z = 0 outer wings/corners. Purely visual (solid = 0, zero obstructions).
Cfg.COMBAT_CLUTTER = {
 -- Fallen / tilted broken column ruins (UNVERIFIED_VMDL_META — check pivot/scale in L4!)
 { key = "col1", x = -3620, y = 4080, zOffset = -28, pitch = 68, yaw = 42, roll = 12, scale = 0.70 },
 { key = "col2", x = 3920, y = 3890, zOffset = -22, pitch = 14, yaw = 195, roll = 8, scale = 0.66 },
 { key = "col0", x = 3940, y = -3840, zOffset = -26, pitch = 74, yaw = 118, roll = -10, scale = 0.68 },
 { key = "col1", x = -3960, y = -3810, zOffset = -20, pitch = 18, yaw = 285, roll = 6, scale = 0.66 },
 -- Scattered weathered snow boulders across open wing stretches
 { key = "rocks", x = -2700, y = 4020, zOffset = -11, yaw = 31, scale = 0.92 },
 { key = "rocks2", x = -1820, y = 3960, zOffset = -10, yaw = 148, scale = 0.95 },
 { key = "rocks", x = -3960, y = 2280, zOffset = -11, yaw = 214, scale = 0.88 },
 { key = "rocks2", x = 1820, y = 3940, zOffset = -10, yaw = 94, scale = 0.86 },
 { key = "rocks", x = 3980, y = 2660, zOffset = -11, yaw = 221, scale = 0.94 },
 { key = "rocks2", x = 3940, y = 2120, zOffset = -10, yaw = 312, scale = 0.84 },
 { key = "rocks", x = 3960, y = -1940, zOffset = -11, yaw = 176, scale = 0.88 },
 { key = "rocks2", x = 2940, y = -3980, zOffset = -10, yaw = 44, scale = 0.96 },
 { key = "rocks", x = 2380, y = -3940, zOffset = -11, yaw = 263, scale = 0.86 },
 { key = "rocks2", x = -2120, y = -3920, zOffset = -10, yaw = 67, scale = 0.88 },
 { key = "rocks", x = -3980, y = -2720, zOffset = -11, yaw = 128, scale = 0.90 },
 -- Low weathered snowdrifts softening outer wings & diagonal corners
 { key = "drift1", x = -3460, y = 3960, zOffset = -5, yaw = 58, scale = 0.96 },
 { key = "drift2", x = -2220, y = 4080, zOffset = -6, yaw = 112, scale = 0.78 },
 { key = "drift1", x = 3680, y = 4280, zOffset = -5, yaw = 132, scale = 0.94 },
 { key = "drift2", x = 4260, y = 3560, zOffset = -6, yaw = 4, scale = 0.76 },
 { key = "drift1", x = 3520, y = -4020, zOffset = -5, yaw = 219, scale = 0.94 },
 { key = "drift2", x = 4240, y = -3760, zOffset = -6, yaw = 172, scale = 0.76 },
 { key = "drift1", x = -3840, y = -4280, zOffset = -5, yaw = 301, scale = 0.92 },
 { key = "drift2", x = -4340, y = -3260, zOffset = -6, yaw = 92, scale = 0.74 },
 -- Ancient weathered flagstones tucked near ruins and wings
 { key = "slab1", x = -3360, y = 4140, zOffset = 2, yaw = 76, scale = 1.08 },
 { key = "slab1", x = 3980, y = 3520, zOffset = 2, yaw = 164, scale = 1.04 },
 { key = "slab1", x = 3420, y = -4140, zOffset = 2, yaw = 23, scale = 1.08 },
 { key = "slab1", x = -3960, y = -3340, zOffset = 2, yaw = 118, scale = 1.02 },
}

-- West Trade Room (-X): Cozy Warm Merchant Market / Armory.
-- Offsets are relative to room origin (left.x, left.y, left.z). Back wall ~ dx = -920..-1010.
Cfg.WEST_ROOM = {
 props = {
  { key = "rug", dx = -440, dy = 0, dz = 3, yaw = 0, scale = 1.45 },
  { key = "shopTable", dx = -720, dy = -470, dz = 0, yaw = 16, scale = 1.15 },
  { key = "weaponRack", dx = -840, dy = 520, dz = 0, yaw = -18, scale = 1.15 },
  { key = "weaponRack", dx = -560, dy = 780, dz = 0, yaw = -82, scale = 1.08 },
  { key = "crate", dx = -560, dy = -710, dz = 0, yaw = 24, scale = 1.55 },
  { key = "crate", dx = -790, dy = -690, dz = 0, yaw = -32, scale = 1.32 },
  { key = "barrel", dx = -380, dy = -760, dz = 0, yaw = 15, scale = 1.05 },
  { key = "barrel", dx = -270, dy = -790, dz = 0, yaw = 72, scale = 0.92 },
  { key = "barrel", dx = -820, dy = 310, dz = 0, yaw = 40, scale = 1.00 },
  { key = "lamp", dx = -420, dy = -560, dz = 0, yaw = 20, scale = 1.25 },
  { key = "lamp", dx = -420, dy = 560, dz = 0, yaw = -20, scale = 1.25 },
  { key = "bannerWinter", dx = -960, dy = -560, dz = 380, yaw = 0, scale = 0.95 },
  { key = "bannerWinter", dx = -960, dy = 560, dz = 380, yaw = 0, scale = 0.95 },
  { key = "gift", dx = -610, dy = 360, dz = 0, yaw = 38, scale = 0.92, skin = 0 },
  { key = "gift", dx = -675, dy = 425, dz = 0, yaw = 112, scale = 0.78, skin = 1 },
  { key = "gift", dx = -530, dy = -490, dz = 0, yaw = 64, scale = 0.84, skin = 1 },
  { key = "drift1", dx = 310, dy = -820, dz = -4, yaw = 86, scale = 0.82 },
  { key = "drift1", dx = 310, dy = 820, dz = -4, yaw = 94, scale = 0.78 },
 },
 firepits = {
  { dx = -160, dy = -660, dz = 0, yaw = 0, scale = 1.05 },
  { dx = -160, dy = 660, dz = 0, yaw = 90, scale = 1.05 },
 },
 braziers = {
  { dx = -880, dy = -260, dz = 0, yaw = 0, scale = 1.00 },
  { dx = -880, dy = 260, dz = 0, yaw = 0, scale = 1.00 },
 },
}

-- East Trade Room (+X): Ancient Frostivus Sanctuary / Mystic Exchange.
-- Contrasts West's warm timber/firepit market with icy crystals, igloo & ancient stone slabs.
Cfg.EAST_ROOM = {
 props = {
  { key = "sideShop", dx = 710, dy = -340, dz = 0, yaw = 180, scale = 1.05 },
  { key = "igloo", dx = 660, dy = 560, dz = 0, yaw = 204, scale = 1.45 },
  { key = "iceLrg", dx = 840, dy = 210, dz = 0, yaw = 22, scale = 1.12 },
  { key = "iceMed", dx = 770, dy = 140, dz = 0, yaw = 114, scale = 1.04 },
  { key = "iceLrg", dx = 840, dy = -720, dz = 0, yaw = 148, scale = 1.02 },
  { key = "iceMed", dx = 720, dy = -790, dz = 0, yaw = 65, scale = 0.96 },
  { key = "spire", dx = 520, dy = -610, dz = -64, yaw = 180, scale = 0.66 },
  { key = "spire", dx = 520, dy = 610, dz = -64, yaw = 180, scale = 0.62 },
  { key = "slab1", dx = 390, dy = -210, dz = 3, yaw = 12, scale = 1.35 },
  { key = "slab1", dx = 390, dy = 210, dz = 3, yaw = 168, scale = 1.30 },
  { key = "lamp", dx = 290, dy = -560, dz = 0, yaw = 180, scale = 1.25 },
  { key = "lamp", dx = 290, dy = 560, dz = 0, yaw = 180, scale = 1.25 },
  { key = "drift2", dx = 820, dy = 680, dz = -5, yaw = 10, scale = 0.78 },
  { key = "drift1", dx = 480, dy = 820, dz = -4, yaw = 92, scale = 0.90 },
  { key = "banner", dx = 940, dy = -520, dz = 385, yaw = 180, scale = 0.90 },
  { key = "banner", dx = 940, dy = 520, dz = 385, yaw = 180, scale = 0.90 },
  { key = "gift", dx = 310, dy = 690, dz = 0, yaw = 18, scale = 0.95, skin = 0 },
  { key = "gift", dx = 392, dy = 656, dz = 0, yaw = 71, scale = 1.05, skin = 1 },
  { key = "gift", dx = 468, dy = 708, dz = 0, yaw = 129, scale = 0.86, skin = 0 },
  { key = "gift", dx = 270, dy = -690, dz = 0, yaw = 42, scale = 0.92, skin = 1 },
 },
 braziers = {
  { dx = 200, dy = -690, dz = 0, yaw = 180, scale = 1.00 },
  { dx = 200, dy = 690, dz = 0, yaw = 180, scale = 1.00 },
  { dx = 760, dy = 0, dz = 0, yaw = 180, scale = 1.08 },
 },
}

-- North Dais & Old Year's Throne Sanctuary (+Y).
-- Relative to (north.x, north.y, 0). Keeps center killRadius (330u) around Old Year clear.
Cfg.NORTH_ROOM = {
 props = {
  { key = "bannerWinter", dx = -690, dy = 720, dz = 390, yaw = -90, scale = 1.15 },
  { key = "bannerWinter", dx = 690, dy = 720, dz = 390, yaw = -90, scale = 1.15 },
  { key = "banner", dx = -920, dy = 380, dz = 380, yaw = -90, scale = 0.95 },
  { key = "banner", dx = 920, dy = 380, dz = 380, yaw = -90, scale = 0.95 },
  { key = "pine", dx = -840, dy = 620, dz = 0, yaw = 24, scale = 1.15 },
  { key = "pine2", dx = 840, dy = 620, dz = 0, yaw = 152, scale = 1.22 },
  { key = "iceMed", dx = -790, dy = 480, dz = 0, yaw = 38, scale = 0.92 },
  { key = "iceMed", dx = 790, dy = 480, dz = 0, yaw = 322, scale = 0.95 },
  { key = "drift1", dx = -860, dy = 720, dz = -5, yaw = 12, scale = 0.95 },
  { key = "drift1", dx = 860, dy = 720, dz = -5, yaw = 168, scale = 0.95 },
  { key = "lamp", dx = -560, dy = 180, dz = 0, yaw = -90, scale = 1.22 },
  { key = "lamp", dx = 560, dy = 180, dz = 0, yaw = -90, scale = 1.22 },
  { key = "gift", dx = -638, dy = 250, dz = 0, yaw = 16, scale = 0.92, skin = 0 },
  { key = "gift", dx = -708, dy = 293, dz = 0, yaw = 57, scale = 0.84, skin = 1 },
  { key = "gift", dx = -778, dy = 336, dz = 0, yaw = 104, scale = 0.96, skin = 0 },
  { key = "gift", dx = 638, dy = 250, dz = 0, yaw = 41, scale = 0.90, skin = 1 },
  { key = "gift", dx = 708, dy = 293, dz = 0, yaw = 82, scale = 0.98, skin = 0 },
  { key = "gift", dx = 778, dy = 336, dz = 0, yaw = 126, scale = 0.82, skin = 1 },
 },
 braziers = {
  { dx = -475, dy = -30, dz = 9, yaw = -90, scale = 1.05 },
  { dx = 475, dy = -30, dz = 9, yaw = -90, scale = 1.05 },
  { dx = -640, dy = 520, dz = 0, yaw = -90, scale = 1.10 },
  { dx = 640, dy = 520, dz = 0, yaw = -90, scale = 1.10 },
 },
}

-- Start Hall (South, -Y): Festive welcoming gathering hall with snowman, braziers, gifts & pines.
-- Keeps the 4 pressure plinths (x in {-420,-140,140,420}, y = padY) & hero spawn rows clear.
Cfg.SOUTH_HALL = {
 upperProps = { -- relative to (0, bottom.y, 4)
  { key = "pine", dx = -996, dy = 100, dz = 4, yaw = -90, scale = 1.12 },
  { key = "pine2", dx = 996, dy = 100, dz = 4, yaw = -62, scale = 1.18 },
  { key = "pineSnow", dx = -1110, dy = -30, dz = 4, yaw = 24, scale = 0.88 },
  { key = "pineSnow", dx = 1110, dy = -30, dz = 4, yaw = 144, scale = 0.84 },
  { key = "lamp", dx = -760, dy = 280, dz = 4, yaw = 90, scale = 1.25 },
  { key = "lamp", dx = 760, dy = 280, dz = 4, yaw = 90, scale = 1.25 },
  { key = "gift", dx = -861, dy = -30, dz = 5, yaw = 18, scale = 0.88, skin = 0 },
  { key = "gift", dx = -926, dy = -3, dz = 5, yaw = 70, scale = 1.02, skin = 1 },
  { key = "gift", dx = -991, dy = -30, dz = 5, yaw = 122, scale = 0.84, skin = 0 },
  { key = "gift", dx = 861, dy = -30, dz = 5, yaw = 34, scale = 0.94, skin = 1 },
  { key = "gift", dx = 926, dy = -3, dz = 5, yaw = 86, scale = 0.82, skin = 0 },
  { key = "gift", dx = 991, dy = -30, dz = 5, yaw = 138, scale = 1.04, skin = 1 },
  { key = "drift1", dx = -1090, dy = 260, dz = 0, yaw = 18, scale = 0.82 },
  { key = "drift1", dx = 1090, dy = 260, dz = 0, yaw = 162, scale = 0.80 },
 },
 upperBraziers = {
  { dx = -680, dy = 160, dz = 4, yaw = 90, scale = 1.02 },
  { dx = 680, dy = 160, dz = 4, yaw = 90, scale = 1.02 },
 },
 lowerProps = { -- relative to (0, bottom.spawnY, startPitZ)
  { key = "snowman", dx = -836, dy = 180, dz = 0, yaw = -28, scale = 1.28 },
  { key = "pine", dx = -1110, dy = 120, dz = 0, yaw = 45, scale = 1.32 },
  { key = "pine2", dx = 1110, dy = 120, dz = 0, yaw = 135, scale = 1.24 },
  { key = "pineSnow", dx = -1060, dy = -260, dz = 0, yaw = 18, scale = 0.96 },
  { key = "pineSnow", dx = 1060, dy = -260, dz = 0, yaw = 192, scale = 0.92 },
  { key = "rocks", dx = -924, dy = 300, dz = -12, yaw = 90, scale = 1.02 },
  { key = "rocks2", dx = 924, dy = 300, dz = -10, yaw = 24, scale = 0.98 },
  { key = "gift", dx = -740, dy = 120, dz = 0, yaw = 22, scale = 0.86, skin = 1 },
  { key = "gift", dx = -795, dy = 85, dz = 0, yaw = 84, scale = 0.74, skin = 0 },
  { key = "gift", dx = 820, dy = 140, dz = 0, yaw = 51, scale = 0.94, skin = 0 },
  { key = "lamp", dx = -690, dy = 400, dz = 0, yaw = 90, scale = 1.20 },
  { key = "lamp", dx = 690, dy = 400, dz = 0, yaw = 90, scale = 1.20 },
  -- Low rear vista wall backdrops (visible over H=169 rear wall, inside world bounds)
  { key = "villageHouse", dx = -560, dy = -880, dz = 10, yaw = 12, scale = 1.15 },
  { key = "villageTower", dx = 640, dy = -900, dz = 10, yaw = -24, scale = 1.10 },
 },
 lowerBraziers = {
  { dx = -620, dy = -240, dz = 0, yaw = 90, scale = 0.98 },
  { dx = 620, dy = -240, dz = 0, yaw = 90, scale = 0.98 },
 },
}

-- Distant outer-corner silhouettes (outside walls at ±5000..±5900, lifted so rooftops &
-- snowy peaks frame the horizon above the z=512 perimeter walls).
Cfg.CORNER_VISTAS = {
 { sector = "NE", x = 5480, y = 5520, z = 110, yaw = 225, tower = true, cliffKey = "cliff1" },
 { sector = "NW", x = -5460, y = 5480, z = 90, yaw = 312, tower = false, cliffKey = "cliff2" },
 { sector = "SE", x = 5520, y = -5440, z = 100, yaw = 138, tower = false, cliffKey = "cliff1" },
 { sector = "SW", x = -5480, y = -5520, z = 120, yaw = 42, tower = true, cliffKey = "cliff2" },
}

-- Non-repetitive per-quadrant outer buttress accent patterns (i = 0 N, 2 W, 4 S, 6 E).
-- Each cardinal side has 7 buttresses per wing at doorway + 240 + k * 520 (k = 0..6).
Cfg.BUTTRESS_PATTERNS = {
 [0] = { "bannerWinter", "sconce", "brazier", "banner", "sconce", "bannerWinter", "sconce" },
 [2] = { "brazier", "banner", "sconce", "bannerWinter", "brazier", "sconce", "banner" },
 [4] = { "bannerWinter", "sconce", "banner", "brazier", "sconce", "bannerWinter", "brazier" },
 [6] = { "banner", "brazier", "sconce", "bannerWinter", "sconce", "banner", "sconce" },
}

-- Subtle doorway differentiation per cardinal side (0=N, 2=W, 4=S, 6=E).
Cfg.DOORWAY_ACCENTS = {
 [0] = { archZ = 0, archScale = 0.66, bannerKey = "bannerWinter", extraIcicles = 4, colScale = 0.45 },
 [2] = { archZ = -8, archScale = 0.62, bannerKey = "banner", extraIcicles = 3, colScale = 0.42 },
 [4] = { archZ = 0, archScale = 0.68, bannerKey = "bannerWinter", extraIcicles = 5, colScale = 0.44 },
 [6] = { archZ = -4, archScale = 0.64, bannerKey = "bannerWinter", extraIcicles = 5, colScale = 0.43 },
}

return Cfg
