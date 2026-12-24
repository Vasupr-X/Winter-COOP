-- Shared Spatial & Server-Side Physics Primitives for Winter Coop (R7 + CIA Technical Research).
-- Provides:
--   1. Swept segment-circle intersection (anti-tunneling for fast projectiles like Tinker rockets/cogs)
--   2. Portal-aware spatial geometry (effectiveDistance, shortestPath, residualRadius for Io & future spells)
--   3. Floor tile support evaluation (Elder Titan collapsible arena tiles)
--   4. Cubic Bezier curve interpolation (Juggernaut detached Blade Fury boomerang arc)
local Spatial = {}

function Spatial.dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

-- Exact analytical segment-vs-circle first entry intersection on XY plane.
-- Returns: hit (bool), tEnter (0..1), hitPos ({x,y,z}).
function Spatial.segmentCircleHit(a, b, center, radius)
 if not a or not b or not center then return false, nil, nil end
 local r = math.max(0, tonumber(radius) or 0)
 local ax, ay = a.x or 0, a.y or 0
 local bx, by = b.x or 0, b.y or 0
 local cx, cy = center.x or 0, center.y or 0
 local dx, dy = bx - ax, by - ay
 local fx, fy = ax - cx, ay - cy

 -- Already inside circle at start of segment (including zero-length segment A==B)
 local cVal = fx * fx + fy * fy - r * r
 if cVal <= 0 then
  return true, 0.0, { x = ax, y = ay, z = a.z or 0 }
 end

 local aVal = dx * dx + dy * dy
 if aVal < 1e-8 then
  return false, nil, nil
 end

 local bVal = 2.0 * (fx * dx + fy * dy)
 local disc = bVal * bVal - 4.0 * aVal * cVal
 if disc < 0 then
  return false, nil, nil
 end

 local sqrtDisc = math.sqrt(disc)
 local t1 = (-bVal - sqrtDisc) / (2.0 * aVal)
 local t2 = (-bVal + sqrtDisc) / (2.0 * aVal)
 local tHit = nil
 if t1 >= 0 and t1 <= 1 then
  tHit = t1
 elseif t2 >= 0 and t2 <= 1 then
  tHit = t2
 end
 if not tHit then
  return false, nil, nil
 end
 return true, tHit, {
  x = ax + dx * tHit,
  y = ay + dy * tHit,
  z = (a.z or 0) + ((b.z or a.z or 0) - (a.z or 0)) * tHit,
 }
end

-- Find the FIRST target intersected along swept segment prevPos -> curPos (strictly by minimum tEnter).
function Spatial.firstSweptHit(prevPos, curPos, targets, hitRadius, filterFn, getPosFn)
 if not prevPos or not curPos or not targets then return nil, nil, nil end
 local bestTarget, bestT, bestPos = nil, 2.0, nil
 for _, target in ipairs(targets) do
  if not filterFn or filterFn(target) then
   local tPos = getPosFn and getPosFn(target) or (target.GetAbsOrigin and target:GetAbsOrigin()) or target.pos
   local hit, tEnter, hPos = Spatial.segmentCircleHit(prevPos, curPos, tPos, hitRadius)
   if hit and tEnter < bestT then
    bestT = tEnter
    bestTarget = target
    bestPos = hPos
   end
  end
 end
 if bestTarget then return bestTarget, bestT, bestPos end
 return nil, nil, nil
end

-- =========================================================================
-- Shared Portal-Aware Spatial Geometry (R7 §17.3.17 — Io & General Space)
-- =========================================================================

-- Compute shortest effective distance between posA and posB, accounting for active portal pairs.
-- portals: list of { a = {x,y,z}, b = {x,y,z}, active = true }
-- Returns: effectiveDist, mode ("direct"|"a_to_b"|"b_to_a"), portalPair
function Spatial.effectiveDistance(posA, posB, portals)
 local direct = Spatial.dist2D(posA, posB)
 local bestDist = direct
 local bestMode = "direct"
 local bestPair = nil
 for _, pair in ipairs(portals or {}) do
  if pair and pair.active and pair.a and pair.b then
   local dAB = Spatial.dist2D(posA, pair.a) + Spatial.dist2D(pair.b, posB)
   if dAB < bestDist then
    bestDist = dAB
    bestMode = "a_to_b"
    bestPair = pair
   end
   local dBA = Spatial.dist2D(posA, pair.b) + Spatial.dist2D(pair.a, posB)
   if dBA < bestDist then
    bestDist = dBA
    bestMode = "b_to_a"
    bestPair = pair
   end
  end
 end
 return bestDist, bestMode, bestPair
end

-- Compute residual AoE/aura circles projected through active portal pairs (R7 §17.3.17: e.g. R=500, d=200 -> residual=300).
function Spatial.residualRadii(origin, radius, portals)
 local out = {}
 radius = math.max(0, tonumber(radius) or 0)
 for _, pair in ipairs(portals or {}) do
  if pair and pair.active and pair.a and pair.b then
   local dA = Spatial.dist2D(origin, pair.a)
   if dA < radius then
    out[#out + 1] = { center = pair.b, radius = radius - dA, via = "a_to_b", pair = pair }
   end
   local dB = Spatial.dist2D(origin, pair.b)
   if dB < radius then
    out[#out + 1] = { center = pair.a, radius = radius - dB, via = "b_to_a", pair = pair }
   end
  end
 end
 return out
end

-- =========================================================================
-- Floor Support Evaluation (Elder Titan Collapsible Tiles)
-- =========================================================================

-- Check whether a unit footprint (pos, hullRadius) has solid/warning floor support.
-- Units elevated far above the tile Z plane (e.g. upper floor / leaping) are treated as supported.
function Spatial.hasFloorSupport(pos, tiles, hullRadius, planeZ)
 if not pos or not tiles then return true, nil end
 hullRadius = tonumber(hullRadius) or 48
 if planeZ and pos.z and (pos.z - planeZ) > 140 then
  return true, nil
 end
 local inAnyTile = false
 local collapsedTile = nil
 for _, tile in pairs(tiles) do
  local half = (tile.halfSize or 240)
  local dx = math.abs((pos.x or 0) - tile.center.x)
  local dy = math.abs((pos.y or 0) - tile.center.y)
  if dx <= half + hullRadius and dy <= half + hullRadius then
   inAnyTile = true
   if tile.state ~= "collapsed" and not tile.collapsed then
    return true, nil -- partial edge footing on an adjacent solid tile keeps hero safe!
   elseif dx <= half and dy <= half then
    collapsedTile = tile
   end
  end
 end
 if not inAnyTile then return true, nil end
 return false, collapsedTile
end

-- =========================================================================
-- Cubic Bezier Curve Helper (Curved Returning Blade Fury / Skillshots)
-- =========================================================================

function Spatial.cubicBezier(p0, p1, p2, p3, t)
 t = math.max(0, math.min(1, tonumber(t) or 0))
 local u = 1 - t
 local tt, uu = t * t, u * u
 local uuu, ttt = uu * u, tt * t
 return {
  x = uuu * p0.x + 3 * uu * t * p1.x + 3 * u * tt * p2.x + ttt * p3.x,
  y = uuu * p0.y + 3 * uu * t * p1.y + 3 * u * tt * p2.y + ttt * p3.y,
  z = (p0.z or 0) * u + (p3.z or p0.z or 0) * t,
 }
end

return Spatial
