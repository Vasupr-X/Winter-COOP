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

-- Verified vmdl_meta.json vertical bounds (minZ, maxZ) and ground-seating offsets.
-- present_centered has pivot mid-body (minZ = -45.325) so lift Z by +45.325 * scale.
-- riveredge_rocks_small001_snow starts above 0 (minZ = +10.615) so sink Z by -12 * scale.
-- icicle_01 is top-pivoted (minZ = -63.999, maxZ = 0.781) and hangs down from eaves/rims.
-- cf_palace_banner_a_static is top-pivoted (minZ = -516.849, maxZ = 0) and hangs down.
Cfg.MODEL_BOUNDS = {
 wall1 = { minZ = -257.283, maxZ = 156.751, skinCount = 2 },
 wall2 = { minZ = -256.000, maxZ = 146.165, skinCount = 2 },
 wall3 = { minZ = -261.507, maxZ = 147.106, skinCount = 2 },
 wall4 = { minZ = -257.219, maxZ = 147.106, skinCount = 2 },
 wall5 = { minZ = -256.956, maxZ = 146.679, skinCount = 2 },
 slab1 = { minZ = -1.903, maxZ = 14.876, skinCount = 1 },
 cliff1 = { minZ = -2.591, maxZ = 306.471, skinCount = 2 },
 cliff2 = { minZ = -0.753, maxZ = 300.157, skinCount = 2 },
 cliff3 = { minZ = -3.402, maxZ = 173.005, skinCount = 2 },
 cliff4 = { minZ = -2.219, maxZ = 183.241, skinCount = 2 },
 gift = { minZ = -45.325, maxZ = 66.727, skinCount = 2, zLift = 45.325 },
 rocks = { minZ = 10.615, maxZ = 57.070, skinCount = 1, zLift = -12.0 },
 icicle = { minZ = -63.999, maxZ = 0.781, skinCount = 1 },
 banner = { minZ = -516.849, maxZ = 0.000, skinCount = 1 },
 iceLrg = { minZ = -12.000, maxZ = 208.057, skinCount = 1 },
 iceMed = { minZ = -12.000, maxZ = 147.039, skinCount = 1 },
 drift1 = { minZ = -7.230, maxZ = 60.033, skinCount = 1 },
 drift2 = { minZ = -5.642, maxZ = 88.642, skinCount = 1 },
 driftLrg = { minZ = -12.000, maxZ = 211.189, skinCount = 1 },
 spire = { minZ = 56.268, maxZ = 474.418, skinCount = 1 },
}

Cfg.PARTICLES = {
 flame = "models/events/crownfall/survivors/particles/crownfall_palace_brazier_fire.vpcf",
 glow = "models/events/crownfall/survivors/particles/crownfall_palace_brazier_fire_glow.vpcf",
 wind = "particles/rain_fx/snow_drift.vpcf",
 flakes = "particles/rain_fx/snow_b.vpcf",
 halo = "particles/ui_mouseactions/range_finder_aoe.vpcf",
}

-- Strict spatial playability contract for inner_5280 combat arena ([-2640, 2640]^2 at Z = -128).
Cfg.RULES = {
 profileId = "inner_5280",
 courtHalf = 2640,
 floorZ = -128,
 tileSize = 480,
 gridHalf = 5,
 minCenterRadius = 900,
 minCardinalClear = 540,
 minRimMargin = 420,
 minInterArcClear = 500,
 obstructionStep = 112,
 wallVisHeightMin = 135,
 wallVisHeightMax = 195,
}

-- 4 deliberately asymmetric curved ancient stone constructions in NW, NE, SE, SW sectors.
-- Every wall segment uses real weathered colosseum_wall001..005.vmdl (sunk Z ~ -257..+157).
-- Placing origins near floor Z = -128 with scale ~0.95..1.06 & zOffset -4..+14 yields
-- visible height strictly ~138..178u above floor (slightly above hero height, never blocking camera).
-- tangentShift offsets the local-X-asymmetric wall005 endcap so broken ends taper outward cleanly.
Cfg.COMBAT_ARCS = {
 {
  id = "nw_bastion",
  sector = "NW",
  cx = -920, cy = 920, radius = 860,
  startDeg = 102, endDeg = 168, -- arc len ~991u, convex shield bastion
  segments = {
   { u = 0.08, key = "wall5", scale = 0.96, zOffset = -2, skin = 0, yawFlip = true },
   { u = 0.28, key = "wall1", scale = 1.03, zOffset = 10, skin = 1 },
   { u = 0.50, key = "wall4", scale = 1.05, zOffset = 12, skin = 0 },
   { u = 0.72, key = "wall1", scale = 1.01, zOffset = 6, skin = 0 },
   { u = 0.92, key = "wall5", scale = 0.95, zOffset = -3, skin = 1 },
  },
  -- Low ruined rock spurs, flagstones, snowdrifts & boulders hugging the stone arc
  decor = {
   { key = "cliff3", x = -1622, y = 1552, zOffset = -10, yaw = 142, scale = 0.76, skin = 0 },
   { key = "drift1", x = -1395, y = 1790, zOffset = -4, yaw = 28, scale = 1.05 },
   { key = "drift2", x = -1825, y = 1315, zOffset = -6, yaw = 114, scale = 0.72 },
   { key = "slab1", x = -1245, y = 1560, zOffset = 2, yaw = 37, scale = 1.15 },
   { key = "slab1", x = -1530, y = 1295, zOffset = 2, yaw = 128, scale = 0.95 },
   { key = "rocks", x = -1045, y = 1805, zOffset = -12, yaw = 62, scale = 0.95 },
   { key = "rocks2", x = -1795, y = 1045, zOffset = -10, yaw = 19, scale = 0.90 },
   { key = "lamp", x = -1170, y = 1625, zOffset = 0, yaw = 225, scale = 1.05 },
  },
 },
 {
  id = "ne_crescent",
  sector = "NE",
  cx = 1720, cy = 1680, radius = 640,
  startDeg = 196, endDeg = 262, -- arc len ~737u, concave pocket opening toward center
  segments = {
   { u = 0.10, key = "wall5", scale = 0.97, zOffset = -1, skin = 1, yawFlip = true },
   { u = 0.36, key = "wall4", scale = 1.04, zOffset = 10, skin = 0 },
   { u = 0.64, key = "wall2", scale = 1.02, zOffset = 7, skin = 1, yawDelta = -22 },
   { u = 0.90, key = "wall5", scale = 0.96, zOffset = -4, skin = 0 },
  },
  decor = {
   { key = "cliff4", x = 1325, y = 1310, zOffset = -10, yaw = 46, scale = 0.72, skin = 1 },
   { key = "drift1", x = 1390, y = 1215, zOffset = -5, yaw = -42, scale = 0.92 },
   { key = "slab1", x = 1150, y = 1410, zOffset = 2, yaw = 112, scale = 1.08 },
   { key = "slab1", x = 1520, y = 1095, zOffset = 2, yaw = 18, scale = 1.00 },
   { key = "rocks", x = 1060, y = 1575, zOffset = -11, yaw = 145, scale = 0.88 },
   { key = "rocks2", x = 1715, y = 1045, zOffset = -10, yaw = 278, scale = 0.84 },
   { key = "lamp", x = 1250, y = 1145, zOffset = 0, yaw = 45, scale = 1.05 },
  },
 },
 {
  id = "se_rampart",
  sector = "SE",
  cx = 560, cy = -480, radius = 1220,
  startDeg = -58, endDeg = -18, -- arc len ~852u, broad shallow eastern-leaning rampart
  segments = {
   { u = 0.09, key = "wall4", scale = 1.00, zOffset = 4, skin = 1 },
   { u = 0.35, key = "wall1", scale = 1.06, zOffset = 14, skin = 0 },
   { u = 0.65, key = "wall4", scale = 1.02, zOffset = 8, skin = 1 },
   { u = 0.91, key = "wall5", scale = 0.95, zOffset = -2, skin = 0 },
  },
  decor = {
   { key = "cliff4", x = 1475, y = -1425, zOffset = -12, yaw = 312, scale = 0.78, skin = 0 },
   { key = "drift2", x = 1665, y = -1180, zOffset = -6, yaw = 68, scale = 0.68 },
   { key = "slab1", x = 1350, y = -1220, zOffset = 2, yaw = 54, scale = 1.12 },
   { key = "slab1", x = 1610, y = -980, zOffset = 2, yaw = 141, scale = 0.92 },
   { key = "rocks", x = 1170, y = -1590, zOffset = -12, yaw = 88, scale = 0.98 },
   { key = "rocks2", x = 1790, y = -820, zOffset = -10, yaw = 205, scale = 0.88 },
   { key = "lamp", x = 1480, y = -1155, zOffset = 0, yaw = 135, scale = 1.05 },
  },
 },
 {
  id = "sw_ruin",
  sector = "SW",
  cx = -1040, cy = -1140, radius = 480,
  startDeg = 182, endDeg = 248, -- arc len ~553u, compact tight skirmish ruin
  segments = {
   { u = 0.14, key = "wall5", scale = 0.98, zOffset = 1, skin = 0, yawFlip = true },
   { u = 0.50, key = "wall3", scale = 1.03, zOffset = 9, skin = 1, yawDelta = 15 },
   { u = 0.86, key = "wall5", scale = 0.95, zOffset = -4, skin = 1 },
  },
  decor = {
   { key = "cliff3", x = -1515, y = -1440, zOffset = -10, yaw = 216, scale = 0.72, skin = 1 },
   { key = "drift1", x = -1395, y = -1595, zOffset = -4, yaw = 152, scale = 0.88 },
   { key = "slab1", x = -1355, y = -1235, zOffset = 2, yaw = 22, scale = 1.04 },
   { key = "rocks", x = -1580, y = -1115, zOffset = -12, yaw = 310, scale = 0.92 },
   { key = "rocks2", x = -1150, y = -1625, zOffset = -10, yaw = 74, scale = 0.86 },
   { key = "lamp", x = -1310, y = -1310, zOffset = 0, yaw = 315, scale = 1.00 },
  },
 },
}

-- Snowy pine groups near arc ends + standalone pines between compositions.
-- Small point_simple_obstruction is spawned ONLY on trunk centers of large pines (hasObstruction = true).
Cfg.COMBAT_PINES = {
 -- NW arc end clusters
 { key = "pine", x = -1920, y = 1260, yaw = 18, scale = 1.28, hasObstruction = true, group = "nw_end" },
 { key = "pine2", x = -1840, y = 1520, yaw = 104, scale = 0.92, hasObstruction = false, group = "nw_end" },
 { key = "pineSnow", x = -1290, y = 1980, yaw = 247, scale = 1.18, hasObstruction = true, group = "nw_end" },
 { key = "pine2", x = -960, y = 1940, yaw = 63, scale = 0.82, hasObstruction = false, group = "nw_end" },
 { key = "pine", x = -1980, y = 960, yaw = 192, scale = 1.08, hasObstruction = true, group = "nw_solo" },
 -- NE arc end clusters
 { key = "pine", x = 1840, y = 1780, yaw = 41, scale = 1.34, hasObstruction = true, group = "ne_end" },
 { key = "pineSnow", x = 1610, y = 1960, yaw = 158, scale = 0.86, hasObstruction = false, group = "ne_end" },
 { key = "pine2", x = 1980, y = 1340, yaw = 294, scale = 1.12, hasObstruction = true, group = "ne_end" },
 { key = "pine", x = 920, y = 1760, yaw = 117, scale = 0.94, hasObstruction = false, group = "ne_solo" },
 -- SE arc end clusters
 { key = "pine2", x = 1080, y = -1820, yaw = 76, scale = 1.24, hasObstruction = true, group = "se_end" },
 { key = "pineSnow", x = 1340, y = -1960, yaw = 212, scale = 0.78, hasObstruction = false, group = "se_end" },
 { key = "pine", x = 1960, y = -1040, yaw = 335, scale = 1.14, hasObstruction = true, group = "se_end" },
 { key = "pine2", x = 1920, y = -1580, yaw = 148, scale = 1.30, hasObstruction = true, group = "se_end" },
 -- SW arc end clusters
 { key = "pine", x = -1780, y = -1240, yaw = 264, scale = 1.22, hasObstruction = true, group = "sw_end" },
 { key = "pineSnow", x = -1640, y = -1520, yaw = 88, scale = 0.88, hasObstruction = false, group = "sw_end" },
 { key = "pine2", x = -1080, y = -1880, yaw = 183, scale = 1.06, hasObstruction = true, group = "sw_end" },
 { key = "pine", x = -1960, y = -1880, yaw = 319, scale = 1.32, hasObstruction = true, group = "sw_end" },
 -- Standalone corner pines framing outer diagonal bowl
 { key = "pine2", x = -2020, y = 2020, yaw = 52, scale = 1.26, hasObstruction = true, group = "outer_solo" },
 { key = "pine", x = 2020, y = 2000, yaw = 139, scale = 1.16, hasObstruction = true, group = "outer_solo" },
 { key = "pineSnow", x = 2040, y = -1980, yaw = 229, scale = 0.96, hasObstruction = false, group = "outer_solo" },
 { key = "pine2", x = -860, y = -1980, yaw = 12, scale = 0.84, hasObstruction = false, group = "outer_solo" },
}

-- Scattered ancient clutter (boulders, fallen broken columns, flat slabs, low snowdrifts).
-- Purely visual (solid = 0, zero obstructions) so heroes and AI never snag on debris.
Cfg.COMBAT_CLUTTER = {
 -- Fallen / tilted broken column ruins (UNVERIFIED_VMDL_META — check pivot/scale in L4!)
 { key = "col1", x = -980, y = 1380, zOffset = -28, pitch = 68, yaw = 42, roll = 12, scale = 0.72 },
 { key = "col2", x = 1480, y = 1520, zOffset = -22, pitch = 14, yaw = 195, roll = 8, scale = 0.68 },
 { key = "col0", x = 940, y = -1240, zOffset = -26, pitch = 74, yaw = 118, roll = -10, scale = 0.70 },
 { key = "col1", x = -1180, y = -980, zOffset = -20, pitch = 18, yaw = 285, roll = 6, scale = 0.66 },
 -- Scattered weathered snow boulders
 { key = "rocks", x = -780, y = 1120, zOffset = -11, yaw = 31, scale = 0.85 },
 { key = "rocks2", x = -1680, y = 780, zOffset = -10, yaw = 148, scale = 0.92 },
 { key = "rocks", x = 790, y = 1320, zOffset = -11, yaw = 94, scale = 0.78 },
 { key = "rocks2", x = 1880, y = 840, zOffset = -10, yaw = 221, scale = 0.95 },
 { key = "rocks", x = 820, y = -960, zOffset = -11, yaw = 176, scale = 0.82 },
 { key = "rocks2", x = 1540, y = -1820, zOffset = -10, yaw = 44, scale = 0.94 },
 { key = "rocks", x = -820, y = -1420, zOffset = -11, yaw = 263, scale = 0.86 },
 { key = "rocks2", x = -1940, y = -820, zOffset = -10, yaw = 67, scale = 0.88 },
 -- Low weathered snowdrifts softening ruins & diagonal corners
 { key = "drift1", x = -2040, y = 1680, zOffset = -5, yaw = 58, scale = 1.00 },
 { key = "drift2", x = 2040, y = 1580, zOffset = -6, yaw = 132, scale = 0.82 },
 { key = "drift1", x = 1820, y = -1790, zOffset = -5, yaw = 219, scale = 0.96 },
 { key = "drift2", x = -1860, y = -1660, zOffset = -6, yaw = 301, scale = 0.86 },
 { key = "slab1", x = -1040, y = 980, zOffset = 2, yaw = 76, scale = 1.10 },
 { key = "slab1", x = 960, y = 960, zOffset = 2, yaw = 164, scale = 1.02 },
 { key = "slab1", x = 1090, y = -1110, zOffset = 2, yaw = 23, scale = 1.08 },
 { key = "slab1", x = -940, y = -1180, zOffset = 2, yaw = 118, scale = 0.98 },
}

-- West Trade Room (-X): Cozy Warm Merchant Market / Armory.
-- Offsets are relative to room origin (left.x, left.y, left.z). Back wall ~ dx = -920..-1010.
Cfg.WEST_ROOM = {
 props = {
  { key = "rug", dx = -440, dy = 0, dz = 2, yaw = 0, scale = 1.45 },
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
  { key = "slab1", dx = 390, dy = -210, dz = 2, yaw = 12, scale = 1.35 },
  { key = "slab1", dx = 390, dy = 210, dz = 2, yaw = 168, scale = 1.30 },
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
  { dx = -475, dy = -30, dz = 18, yaw = -90, scale = 1.05 },
  { dx = 475, dy = -30, dz = 18, yaw = -90, scale = 1.05 },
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
