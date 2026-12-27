-- Winter Coop Arena Navigation & Collision Model
-- Consumes real winter/arena_cfg.lua (default profile: inner_3840) to model:
--   - Court [-1920, +1920], permanent stone curb +/-2160
--   - Linear ramp 2160..3680 (Z: -128 -> 0) and outer walkable apron up to +/-4800
--   - Cardinal doorways & 4 safe rooms (north, left/west, right/east, bottom/south)
--   - Outer perimeter walls + dynamic circular/box obstacles (fissures, collapsed ET tiles, pillars)

local ArenaCfg = require("winter.arena_cfg")

local MapNav = {}
MapNav.__index = MapNav

local function isFinite(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function MapNav.new(opts)
    opts = opts or {}
    local profileId = opts.profile or "inner_3840"
    local prof = ArenaCfg.PROFILES[profileId] or ArenaCfg.active()
    local m = prof.map or {}
    local rooms = prof.rooms or {}
    local et = prof.et or {}

    local courtHalf = m.courtHalf or 1920
    local curbHalf = m.courtMeshHalf or 2160
    local rampWidth = m.rampWidth or 1520
    local rampEnd = curbHalf + rampWidth -- 3680 on inner_3840
    local outerHalf = math.min(m.coliseumHalf or 4880, opts.outerHalf or 4800)
    local innerDoorHalf = m.innerDoorHalf or 560
    local roomDoorHalf = m.roomDoorHalf or 1000
    local startHallDoorHalf = m.startHallDoorHalf or 1280
    local courtZ = m.courtZ or -128
    local upperZ = m.upperZ or 0

    local northCfg = rooms.north or { x = 0, y = 4600, z = 36, throneY = 5040, killRadius = 330 }
    local leftCfg = rooms.left or { x = -4430, y = 0, z = 0, shopX = -5090, radius = 540 }
    local rightCfg = rooms.right or { x = 4430, y = 0, z = 0, radius = 540 }
    local bottomCfg = rooms.bottom or { x = 0, y = -4430, z = 0, radius = 540, spawnY = -5230 }

    -- Room rectangles connect seamlessly across the +/-outerHalf perimeter doorways
    local safeRooms = {
        north = {
            id = "north",
            minX = -math.min(roomDoorHalf, 780),
            maxX = math.min(roomDoorHalf, 780),
            minY = outerHalf - 160,
            maxY = (northCfg.throneY or 5040) + 280,
            doorHalf = innerDoorHalf,
            center = { x = northCfg.x or 0, y = northCfg.y or 4600, z = northCfg.z or upperZ },
        },
        left = {
            id = "left",
            minX = (leftCfg.shopX or -5090) - 240,
            maxX = -outerHalf + 160,
            minY = -(leftCfg.radius or 540),
            maxY = (leftCfg.radius or 540),
            doorHalf = innerDoorHalf,
            center = { x = leftCfg.x or -4430, y = leftCfg.y or 0, z = leftCfg.z or upperZ },
        },
        right = {
            id = "right",
            minX = outerHalf - 160,
            maxX = (rightCfg.x or 4430) + (rightCfg.radius or 540) + 240,
            minY = -(rightCfg.radius or 540),
            maxY = (rightCfg.radius or 540),
            doorHalf = innerDoorHalf,
            center = { x = rightCfg.x or 4430, y = rightCfg.y or 0, z = rightCfg.z or upperZ },
        },
        bottom = {
            id = "bottom",
            minX = -math.min(startHallDoorHalf, 1000),
            maxX = math.min(startHallDoorHalf, 1000),
            minY = (bottomCfg.spawnY or -5230) - 320,
            maxY = -outerHalf + 160,
            doorHalf = startHallDoorHalf,
            center = { x = bottomCfg.x or 0, y = bottomCfg.y or -4430, z = bottomCfg.z or upperZ },
        },
    }

    local self = setmetatable({
        profileId = prof.id or profileId,
        profile = prof,
        courtHalf = courtHalf,
        curbHalf = curbHalf,
        rampWidth = rampWidth,
        rampEnd = rampEnd,
        outerHalf = outerHalf,
        innerDoorHalf = innerDoorHalf,
        roomDoorHalf = roomDoorHalf,
        startHallDoorHalf = startHallDoorHalf,
        courtZ = courtZ,
        upperZ = upperZ,
        rooms = safeRooms,
        et = {
            gridMin = et.gridMin or 0,
            gridMax = et.gridMax or 7,
            centerIdx = et.centerIdx or 3.5,
            tileSize = et.tileSize or 480,
        },
        center = { x = 0, y = 0, z = courtZ },
        obstacles = {},       -- [id] = { id, kind="circle"|"box", ... }
        obstacleOrder = {},   -- sorted deterministic list of ids
        collapsedTiles = {},  -- ["gx:gy"] = obstacleId
        worldHalf = m.worldBoundsHalf or 6144,
        bfsCellSize = opts.bfsCellSize or 128,
        bfsMaxExpansions = opts.bfsMaxExpansions or 2500,
    }, MapNav)

    if opts.obstacles then
        for _, obs in ipairs(opts.obstacles) do
            if obs.kind == "circle" then
                self:addCircleObstacle(obs.id, obs.x, obs.y, obs.radius)
            elseif obs.kind == "box" then
                self:addBoxObstacle(obs.id, obs.minX, obs.minY, obs.maxX, obs.maxY)
            end
        end
    end

    return self
end

function MapNav:_rebuildOrder()
    local order = {}
    for id in pairs(self.obstacles) do
        order[#order + 1] = id
    end
    table.sort(order, function(a, b) return tostring(a) < tostring(b) end)
    self.obstacleOrder = order
end

function MapNav:addCircleObstacle(id, x, y, radius)
    assert(id ~= nil, "MapNav:addCircleObstacle requires id")
    self.obstacles[id] = {
        id = id,
        kind = "circle",
        x = tonumber(x) or 0,
        y = tonumber(y) or 0,
        radius = math.max(1, tonumber(radius) or 32),
    }
    self:_rebuildOrder()
    return self.obstacles[id]
end

function MapNav:addBoxObstacle(id, minX, minY, maxX, maxY)
    assert(id ~= nil, "MapNav:addBoxObstacle requires id")
    local loX, hiX = math.min(minX, maxX), math.max(minX, maxX)
    local loY, hiY = math.min(minY, maxY), math.max(minY, maxY)
    self.obstacles[id] = {
        id = id,
        kind = "box",
        minX = loX,
        minY = loY,
        maxX = hiX,
        maxY = hiY,
    }
    self:_rebuildOrder()
    return self.obstacles[id]
end

function MapNav:removeObstacle(id)
    if self.obstacles[id] then
        self.obstacles[id] = nil
        self:_rebuildOrder()
        return true
    end
    return false
end

function MapNav:clearObstacles()
    self.obstacles = {}
    self.obstacleOrder = {}
    self.collapsedTiles = {}
end

function MapNav:setCollapsedTile(gx, gy, collapsed)
    local key = tostring(gx) .. ":" .. tostring(gy)
    local obsId = "et_tile_" .. tostring(gx) .. "_" .. tostring(gy)
    if not collapsed then
        self.collapsedTiles[key] = nil
        return self:removeObstacle(obsId)
    end
    local ts = self.et.tileSize
    local cx = (tonumber(gx) - self.et.centerIdx) * ts
    local cy = (tonumber(gy) - self.et.centerIdx) * ts
    local half = ts * 0.5
    self.collapsedTiles[key] = obsId
    return self:addBoxObstacle(obsId, cx - half, cy - half, cx + half, cy + half)
end

function MapNav:isInStaticWalkable(x, y, hull)
    local r = math.max(0, tonumber(hull) or 0)
    local lim = self.outerHalf - r
    -- Main coliseum square: court [-1920,1920] + curb +/-2160 + ramp 2160..3680 + outer apron +/-4800
    if math.abs(x) <= lim and math.abs(y) <= lim then
        return true
    end
    -- Cardinal doorways + 4 safe rooms
    for _, room in pairs(self.rooms) do
        if x >= room.minX + r and x <= room.maxX - r and y >= room.minY + r and y <= room.maxY - r then
            return true
        end
    end
    return false
end

function MapNav:hitsDynamicObstacle(x, y, hull)
    local r = math.max(0, tonumber(hull) or 0)
    for i = 1, #self.obstacleOrder do
        local obs = self.obstacles[self.obstacleOrder[i]]
        if obs then
            if obs.kind == "circle" then
                local dx = x - obs.x
                local dy = y - obs.y
                local rr = obs.radius + r
                if (dx * dx + dy * dy) < (rr * rr) then
                    return true, obs
                end
            elseif obs.kind == "box" then
                if x > (obs.minX - r) and x < (obs.maxX + r) and y > (obs.minY - r) and y < (obs.maxY + r) then
                    return true, obs
                end
            end
        end
    end
    return false, nil
end

function MapNav:isBlocked(x, y, hull)
    if not isFinite(x) or not isFinite(y) then return true end
    if not self:isInStaticWalkable(x, y, hull) then return true end
    local hit = self:hitsDynamicObstacle(x, y, hull)
    return hit
end

function MapNav:isTraversable(x, y, hull)
    return not self:isBlocked(x, y, hull)
end

function MapNav:getGroundZ(x, y)
    if not isFinite(x) or not isFinite(y) then return self.courtZ end
    local m = math.max(math.abs(x), math.abs(y))
    if m <= self.curbHalf then
        return self.courtZ
    end
    if m >= self.rampEnd then
        return self.upperZ
    end
    local frac = (m - self.curbHalf) / math.max(1, self.rampEnd - self.curbHalf)
    return self.courtZ + (self.upperZ - self.courtZ) * frac
end

function MapNav:getRoom(id)
    return self.rooms[id]
end

function MapNav:getDoorPositions()
    return {
        left = { x = -self.outerHalf + 600, y = 0, z = self.upperZ },
        right = { x = self.outerHalf - 600, y = 0, z = self.upperZ },
        bottom = { x = 0, y = -self.outerHalf + 600, z = self.upperZ },
        north = { x = 0, y = self.outerHalf - 600, z = self.upperZ },
    }
end

function MapNav:pushOutOfObstacles(x, y, hull)
    local r = math.max(0, tonumber(hull) or 0)
    local px, py = x, y
    local hitAny = false
    for _ = 1, 3 do
        local moved = false
        for i = 1, #self.obstacleOrder do
            local obs = self.obstacles[self.obstacleOrder[i]]
            if obs then
                if obs.kind == "circle" then
                    local dx = px - obs.x
                    local dy = py - obs.y
                    local minDist = obs.radius + r + 0.5
                    local dSq = dx * dx + dy * dy
                    if dSq < (minDist * minDist) then
                        hitAny = true
                        moved = true
                        local d = math.sqrt(dSq)
                        if d < 1e-4 then
                            px = obs.x + minDist
                            py = obs.y
                        else
                            local s = minDist / d
                            px = obs.x + dx * s
                            py = obs.y + dy * s
                        end
                    end
                elseif obs.kind == "box" then
                    local loX, hiX = obs.minX - r - 0.5, obs.maxX + r + 0.5
                    local loY, hiY = obs.minY - r - 0.5, obs.maxY + r + 0.5
                    if px > loX and px < hiX and py > loY and py < hiY then
                        hitAny = true
                        moved = true
                        local dl = px - loX
                        local dr = hiX - px
                        local db = py - loY
                        local dt = hiY - py
                        local minPen = math.min(dl, dr, db, dt)
                        if minPen == dl then px = loX
                        elseif minPen == dr then px = hiX
                        elseif minPen == db then py = loY
                        else py = hiY end
                    end
                end
            end
        end
        if not moved then break end
    end
    return px, py, hitAny
end

function MapNav:clampWalkable(x, y, margin)
    local m = math.max(0, tonumber(margin) or 0)
    local px = isFinite(x) and x or 0
    local py = isFinite(y) and y or 0

    if not self:isInStaticWalkable(px, py, m) then
        -- Check if inside one of the cardinal room corridors; clamp to that room instead of pulling inside outer wall
        local bestRoom = nil
        local bestDistSq = math.huge
        for _, room in pairs(self.rooms) do
            local cx = clamp(px, room.minX + m, room.maxX - m)
            local cy = clamp(py, room.minY + m, room.maxY - m)
            local dx, dy = px - cx, py - cy
            local dSq = dx * dx + dy * dy
            if dSq < bestDistSq then
                bestDistSq = dSq
                bestRoom = { cx, cy }
            end
        end
        local lim = self.outerHalf - m
        local mx = clamp(px, -lim, lim)
        local my = clamp(py, -lim, lim)
        local mdSq = (px - mx) * (px - mx) + (py - my) * (py - my)
        if bestRoom and bestDistSq < mdSq then
            px, py = bestRoom[1], bestRoom[2]
        else
            px, py = mx, my
        end
    end

    if self:hitsDynamicObstacle(px, py, m) then
        px, py = self:pushOutOfObstacles(px, py, m)
        if not self:isInStaticWalkable(px, py, m) then
            local lim = self.outerHalf - m
            px = clamp(px, -lim, lim)
            py = clamp(py, -lim, lim)
        end
    end

    -- Fallback radial search if sandwiched between obstacles
    if self:isBlocked(px, py, m) then
        for radius = 48, 768, 48 do
            for k = 0, 15 do
                local ang = k * (math.pi / 8)
                local cx = px + math.cos(ang) * radius
                local cy = py + math.sin(ang) * radius
                if not self:isBlocked(cx, cy, m) then
                    return cx, cy, self:getGroundZ(cx, cy)
                end
            end
        end
        return 0, 0, self.courtZ
    end
    return px, py, self:getGroundZ(px, py)
end

function MapNav:clampToCourt(x, y, margin)
    local pt = ArenaCfg.clampPointToCourt(self.center, { x = x, y = y, z = self:getGroundZ(x, y) }, margin)
    return pt.x, pt.y, self:getGroundZ(pt.x, pt.y)
end

function MapNav:hasClearLine(x1, y1, x2, y2, stepSize, hull)
    local dx = x2 - x1
    local dy = y2 - y1
    local dist = math.sqrt(dx * dx + dy * dy)
    local step = math.max(16, tonumber(stepSize) or 48)
    local n = math.max(1, math.ceil(dist / step))
    for i = 0, n do
        local f = i / n
        if self:isBlocked(x1 + dx * f, y1 + dy * f, hull) then
            return false
        end
    end
    return true
end

function MapNav:canFindPath(x1, y1, x2, y2, hull)
    if not isFinite(x1) or not isFinite(y1) or not isFinite(x2) or not isFinite(y2) then
        return false
    end
    if self:isBlocked(x1, y1, hull) or self:isBlocked(x2, y2, hull) then
        return false
    end
    if self:hasClearLine(x1, y1, x2, y2, 48, hull) then
        return true
    end
    if #self.obstacleOrder == 0 then
        -- Static arena + 4 connected cardinal rooms form a single connected component
        return true
    end
    -- Bounded coarse grid BFS around dynamic obstacles / fissures / collapsed tiles
    local cs = self.bfsCellSize
    local sx, sy = math.floor(x1 / cs + 0.5), math.floor(y1 / cs + 0.5)
    local gx, gy = math.floor(x2 / cs + 0.5), math.floor(y2 / cs + 0.5)
    if sx == gx and sy == gy then return true end

    local queueX = { sx }
    local queueY = { sy }
    local head = 1
    local tail = 1
    local visited = {}
    local function key(ix, iy) return ix * 10000 + iy end
    visited[key(sx, sy)] = true
    local dirsX = { 1, -1, 0, 0, 1, 1, -1, -1 }
    local dirsY = { 0, 0, 1, -1, 1, -1, 1, -1 }
    local expansions = 0
    local maxExp = self.bfsMaxExpansions
    while head <= tail and expansions < maxExp do
        local cx, cy = queueX[head], queueY[head]
        head = head + 1
        expansions = expansions + 1
        for d = 1, 8 do
            local nx, ny = cx + dirsX[d], cy + dirsY[d]
            if nx == gx and ny == gy then
                return true
            end
            local k = key(nx, ny)
            if not visited[k] then
                visited[k] = true
                local wx, wy = nx * cs, ny * cs
                if not self:isBlocked(wx, wy, hull) then
                    tail = tail + 1
                    queueX[tail] = nx
                    queueY[tail] = ny
                end
            end
        end
    end
    return false
end

-- Wall-sliding & obstacle deflection resolver.
-- Returns rx, ry, hitWall (boolean), rz
function MapNav:resolveMovement(x, y, nx, ny, hullRadius)
    local r = math.max(0, tonumber(hullRadius) or 0)
    if not isFinite(nx) or not isFinite(ny) then
        return x, y, true, self:getGroundZ(x, y)
    end
    -- Fast path: desired endpoint and midpoint are clear
    local midX, midY = (x + nx) * 0.5, (y + ny) * 0.5
    if not self:isBlocked(nx, ny, r) and not self:isBlocked(midX, midY, r) then
        return nx, ny, false, self:getGroundZ(nx, ny)
    end

    -- Try single-axis wall slides (X-only, then Y-only)
    local dx = nx - x
    local dy = ny - y
    if math.abs(dx) > 1e-4 and not self:isBlocked(nx, y, r) and not self:isBlocked((x + nx) * 0.5, y, r) then
        return nx, y, true, self:getGroundZ(nx, y)
    end
    if math.abs(dy) > 1e-4 and not self:isBlocked(x, ny, r) and not self:isBlocked(x, (y + ny) * 0.5, r) then
        return x, ny, true, self:getGroundZ(x, ny)
    end

    -- Deflect out of overlapping obstacles or static perimeter clamp
    local px, py, pushed = self:pushOutOfObstacles(nx, ny, r)
    if pushed and not self:isBlocked(px, py, r) then
        return px, py, true, self:getGroundZ(px, py)
    end
    local cx, cy = self:clampWalkable(nx, ny, r)
    if not self:isBlocked(cx, cy, r) then
        -- Limit jump distance so units cannot teleport across thick walls
        local jdx, jdy = cx - x, cy - y
        local stepLen = math.sqrt(dx * dx + dy * dy) + r + 8
        if (jdx * jdx + jdy * jdy) <= (stepLen * stepLen) then
            return cx, cy, true, self:getGroundZ(cx, cy)
        end
    end
    return x, y, true, self:getGroundZ(x, y)
end

return MapNav
