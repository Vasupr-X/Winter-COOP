-- Pure-Lua Regression Self-Test Suite for R7 Reworks & CIA Spatial Primitives (§17.7).
local function run()
 local profile=require("winter.ai.player_profiler").new()
 profile:recordOpportunity(0,{chosenAction="cast_damage",castName="item_dagon",time=15})
 assert(profile:getSummary(0).castCounts.cast_damage.item_dagon>0)
 local Spatial = require("winter.spatial")
 local Mechanical = require("winter.encounters.mechanical")
 local Waves = require("winter.waves")
 local IoR7 = require("winter.io_r7")
 local Snowflakes = require("winter.snowflakes")

 -- 1. Spatial Swept Segment-Circle Hit Detection (anti-tunneling)
 local hit0, t0 = Spatial.segmentCircleHit({ x = 50, y = 0, z = 0 }, { x = 50, y = 0, z = 0 }, { x = 50, y = 0, z = 0 }, 80)
 assert(hit0 and t0 == 0, "Zero-length segment inside circle must hit at t=0")

 local first = Spatial.firstSweptHit({ x = 0, y = 0, z = 0 }, { x = 1000, y = 0, z = 0 }, {
  { id = "far", pos = { x = 750, y = 0, z = 0 } },
  { id = "near", pos = { x = 250, y = 0, z = 0 } },
 }, 75)
 assert(first and first.id == "near", "Swept hit must strictly return earliest hero along A->B")

 -- Verify Mechanical rocket uses swept hit detection without tunneling
 local proj = { prevPos = { x = 0, y = 0, z = 0 }, pos = { x = 900, y = 0, z = 0 } }
 local rHit = Mechanical.checkRocketHit(proj, {
  { id = "h_far", alive = true, pos = { x = 700, y = 0, z = 0 } },
  { id = "h_near", alive = true, pos = { x = 300, y = 0, z = 0 } },
 }, 90)
 assert(rHit and rHit.id == "h_near", "Tinker rocket must hit nearest hero along swept segment even on large step")

 -- 2. Spatial Portal Geometry & Residual Radius
 local pair = { a = { x = 300, y = 0, z = 0 }, b = { x = 5000, y = 0, z = 0 }, active = true }
 local effD, mode = IoR7.effectiveTetherDistance({ x = 0, y = 0, z = 0 }, { x = 5400, y = 0, z = 0 }, { pair })
 assert(math.abs(effD - 700) < 0.01 and mode == "a_to_b", "Tether through portal must yield 300+400=700 effective length")

 local res = Spatial.residualRadii({ x = 100, y = 0, z = 0 }, 500, { pair })
 assert(#res == 1 and math.abs(res[1].radius - 300) < 0.01, "Residual AoE radius through portal must equal 500-200=300")

 -- 3. Spatial Floor Support (Elder Titan)
 local tiles = {
  t_solid = { center = { x = 0, y = 0, z = 0 }, halfSize = 240, state = "solid", collapsed = false },
  t_hole = { center = { x = 480, y = 0, z = 0 }, halfSize = 240, state = "collapsed", collapsed = true },
 }
 assert(Spatial.hasFloorSupport({ x = 480, y = 0, z = 0 }, tiles, 40, 0) == false, "Center of collapsed tile must lack support")
 assert(Spatial.hasFloorSupport({ x = 480, y = 0, z = 220 }, tiles, 40, 0) == true, "Upper elevation Z must remain supported")
 assert(Spatial.hasFloorSupport({ x = 250, y = 0, z = 0 }, tiles, 40, 0) == true, "Partial edge footing on adjacent solid tile must remain supported")

 -- 4. Techies Gift 4 Mine Pinball Knockback (§17.3.15)
 local destCenter, toMine1, dCenter = Waves.computeMineKnockback({ x = 0, y = 0, z = 0 }, { x = 50, y = 0, z = 0 }, 500, {})
 local _, _, dEdge = Waves.computeMineKnockback({ x = 0, y = 0, z = 0 }, { x = 480, y = 0, z = 0 }, 500, {})
 assert(not toMine1 and dCenter > dEdge and math.abs(dCenter - 600) < 1, "Center mine knockback must be full 600 and stronger than edge")
 local destMine, toMine2 = Waves.computeMineKnockback({ x = 0, y = 0, z = 0 }, { x = 80, y = 0, z = 0 }, 500, { { x = 620, y = 50, z = 0 } })
 assert(toMine2 and destMine.x == 620, "Reachable neighboring mine within +15% must steer pinball launch toward that mine")

 -- 5. Io Complete R7 (§17.3.17 — Confirmed Dec 24, 18:53 MSK)
 assert(IoR7.transferSharePerAlly(0) == 0)
 assert(math.abs(IoR7.transferSharePerAlly(1) - 1.50) < 1e-6)
 assert(math.abs(IoR7.transferSharePerAlly(2) - 0.75) < 1e-6)
 assert(math.abs(IoR7.transferSharePerAlly(3) - 0.50) < 1e-6)

 -- Exact 1000 dmg table for 1, 2, 3 links (ally original target)
 local sp1 = IoR7.computeEmpathySplit(1000, false, "a1", { "a1" })
 assert(math.abs(sp1.allies.a1 - 850) < 1e-6 and math.abs(sp1.io - 150) < 1e-6)
 local sp2 = IoR7.computeEmpathySplit(1000, false, "a1", { "a1", "a2" })
 assert(math.abs(sp2.allies.a1 - 775) < 1e-6 and math.abs(sp2.io - 150) < 1e-6 and math.abs(sp2.allies.a2 - 75) < 1e-6)
 local sp3 = IoR7.computeEmpathySplit(1000, false, "a1", { "a1", "a2", "a3" })
 assert(math.abs(sp3.allies.a1 - 750) < 1e-6 and math.abs(sp3.io - 150) < 1e-6 and math.abs(sp3.allies.a2 - 50) < 1e-6 and math.abs(sp3.allies.a3 - 50) < 1e-6)

 -- Exact Io original target & fractional 10s stun duration split
 local spIo = IoR7.computeEmpathySplit(1000, true, nil, { "a1", "a2", "a3" })
 assert(math.abs(spIo.io - 850) < 1e-6 and math.abs(spIo.allies.a1 - 50) < 1e-6)
 local dur3 = IoR7.computeEmpathySplit(10.0, false, "a1", { "a1", "a2", "a3" })
 assert(math.abs(dur3.allies.a1 - 7.5) < 1e-6 and math.abs(dur3.io - 1.5) < 1e-6 and math.abs(dur3.allies.a2 - 0.5) < 1e-6)

 -- Portal Pair placement, exit lockout & Greevil safety guard
 IoR7.clearPortals()
 local pA = IoR7.placePortal("io1", { x = 0, y = 0, z = 0 }, 10)
 assert(pA and not pA.active, "Single portal end A without B must not activate")
 local pBad, errBad = IoR7.placePortal("io1", { x = 100, y = 0, z = 0 }, 10)
 assert(pBad == nil and errBad == "too_close_to_other_portal", "Portal B closer than 300u must be rejected")
 local pAB = IoR7.placePortal("io1", { x = 1000, y = 0, z = 0 }, 10)
 assert(pAB and pAB.active, "Valid A+B pair must activate")
 local tp1, d1 = IoR7.stepUnitPortalCheck(pAB, "h1", { x = 20, y = 0, z = 0 }, false)
 assert(tp1 and math.abs(d1.x - 1005) < 10, "Hero entering A must teleport to B")
 local tp2 = IoR7.stepUnitPortalCheck(pAB, "h1", { x = 1005, y = 0, z = 0 }, false)
 assert(not tp2, "Stationary hero at exit B must NOT ping-pong back to A")
 local tpGreevil = IoR7.stepUnitPortalCheck(pAB, "h2", { x = 20, y = 0, z = 0 }, true)
 assert(not tpGreevil, "Hero with latched Greevils must respect portal evacuation guard")

 -- 6. Snowflakes §17.6 Conflict Map exclusion
 local gifts={true,true,true,true}
 assert(#Snowflakes.getEligiblePool({hero="faceless_void",personalGifts=gifts})==12)
 assert(not Snowflakes.createInstance("sf_wisp_10","rare"))
 assert(Snowflakes.isCompatible("sf_wisp_9",{hero="wisp",personalGifts=gifts}))
 assert(not Snowflakes.isCompatible("sf_wisp_11",{hero="wisp",personalGifts=gifts}))
 for _, realId in ipairs({
  { id = "sf_faceless_void_5", hero = "faceless_void" },
  { id = "sf_faceless_void_7", hero = "faceless_void" },
  { id = "sf_faceless_void_14", hero = "faceless_void" },
  { id = "sf_faceless_void_15", hero = "faceless_void" },
  { id = "sf_pudge_17", hero = "pudge" },
  { id = "sf_brewmaster_4", hero = "brewmaster" },
  { id = "sf_techies_14", hero = "techies" },
 }) do
  local okEx, whyEx = Snowflakes.isCompatible(realId.id, { hero = realId.hero, personalGifts = gifts })
  assert(not okEx and whyEx == "excluded_in_r7", realId.id .. " must be excluded in R7")
 end
 for _, staleId in ipairs({ "sf_faceless_void_dilation_slow", "sf_drow_ranger_g3_heavy_arrow_pierce" }) do
  local okSt, whySt = Snowflakes.isCompatible(staleId, { hero = "faceless_void" })
  assert(not okSt and whySt == "unknown_snowflake", "Stale descriptive ID " .. staleId .. " must return unknown_snowflake")
 end

 print("[WC] R7 reworks & spatial regression self-tests passed")
end

return function()
 local io=require("winter.io_r7")
 local saved=io.activePortals
 io.activePortals={}
 local ok,err=pcall(run)
 io.activePortals=saved
 if not ok then error(err) end
end
