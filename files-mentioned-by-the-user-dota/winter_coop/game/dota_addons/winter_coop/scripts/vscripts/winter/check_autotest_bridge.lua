-- Comprehensive L2 verification suite for winter/autotest_bridge.lua & single-source winter/dev.lua.
-- Exposes: return { run = run } + standalone luajit entry point.

local M = {}

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {}
 mt.__index = mt
 function mt.__add(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end
 function mt.__sub(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end
 function mt.__mul(a, b)
  if type(a) == "number" then return makeVec(b.x * a, b.y * a, b.z * a) end
  return makeVec(a.x * b, a.y * b, a.z * b)
 end
 function mt:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
 function mt:Normalized()
  local l = self:Length2D()
  if l < 1e-6 then return makeVec(0, 0, 0) end
  return makeVec(self.x / l, self.y / l, 0)
 end
 return setmetatable(v, mt)
end

-- Minimal strict JSON decoder for verifying [WC][PROBE] output.
local function jsonDecode(str)
 local pos = 1
 local len = #str
 local function skipWs()
  while pos <= len do
   local c = str:sub(pos, pos)
   if c == " " or c == "\t" or c == "\r" or c == "\n" then
    pos = pos + 1
   else
    break
   end
  end
 end
 local parseVal
 local function parseStr()
  assert(str:sub(pos, pos) == '"', "Expected '\"' at " .. pos)
  pos = pos + 1
  local out = {}
  while pos <= len do
   local c = str:sub(pos, pos)
   if c == '"' then pos = pos + 1; return table.concat(out) end
   if c == "\\" then
    pos = pos + 1
    local e = str:sub(pos, pos)
    if e == '"' or e == "\\" or e == "/" then out[#out + 1] = e
    elseif e == "n" then out[#out + 1] = "\n"
    elseif e == "r" then out[#out + 1] = "\r"
    elseif e == "t" then out[#out + 1] = "\t"
    elseif e == "b" then out[#out + 1] = "\b"
    elseif e == "f" then out[#out + 1] = "\f"
    elseif e == "u" then
     local hex = str:sub(pos + 1, pos + 4)
     local code = tonumber(hex, 16) or 32
     out[#out + 1] = code < 128 and string.char(code) or "?"
     pos = pos + 4
    else
     error("Bad escape '\\" .. e .. "' at " .. pos)
    end
   else
    out[#out + 1] = c
   end
   pos = pos + 1
  end
  error("Unterminated JSON string")
 end
 local function parseNum()
  local s, e = str:find("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
  assert(s, "Expected number at " .. pos)
  local n = tonumber(str:sub(s, e))
  assert(n ~= nil, "Invalid number: " .. str:sub(s, e))
  pos = e + 1
  return n
 end
 local function parseArr()
  pos = pos + 1
  local arr = {}
  skipWs()
  if str:sub(pos, pos) == "]" then pos = pos + 1; return arr end
  while true do
   skipWs()
   arr[#arr + 1] = parseVal()
   skipWs()
   local c = str:sub(pos, pos)
   if c == "]" then pos = pos + 1; return arr end
   assert(c == ",", "Expected ',' or ']' at " .. pos)
   pos = pos + 1
  end
 end
 local function parseObj()
  pos = pos + 1
  local obj = {}
  skipWs()
  if str:sub(pos, pos) == "}" then pos = pos + 1; return obj end
  while true do
   skipWs()
   local k = parseStr()
   skipWs()
   assert(str:sub(pos, pos) == ":", "Expected ':' at " .. pos)
   pos = pos + 1
   skipWs()
   obj[k] = parseVal()
   skipWs()
   local c = str:sub(pos, pos)
   if c == "}" then pos = pos + 1; return obj end
   assert(c == ",", "Expected ',' or '}' at " .. pos)
   pos = pos + 1
  end
 end
 parseVal = function()
  skipWs()
  local c = str:sub(pos, pos)
  if c == "{" then return parseObj()
  elseif c == "[" then return parseArr()
  elseif c == '"' then return parseStr()
  elseif c == "t" then
   assert(str:sub(pos, pos + 3) == "true", "Bad true literal at " .. pos)
   pos = pos + 4; return true
  elseif c == "f" then
   assert(str:sub(pos, pos + 4) == "false", "Bad false literal at " .. pos)
   pos = pos + 5; return false
  elseif c == "n" then
   assert(str:sub(pos, pos + 3) == "null", "Bad null literal at " .. pos)
   pos = pos + 4; return nil
  else
   return parseNum()
  end
 end
 local val = parseVal()
 skipWs()
 assert(pos > len, "Trailing characters at " .. pos .. ": " .. str:sub(pos, pos + 16))
 return val
end

local function hasLine(lines, pat)
 for _, l in ipairs(lines) do
  if l:find(pat, 1, true) then return l end
 end
 return nil
end

local function countLines(lines, pat)
 local n = 0
 for _, l in ipairs(lines) do
  if l:find(pat, 1, true) then n = n + 1 end
 end
 return n
end

local function run()
 local saved = {
  print = _G.print,
  Convars = rawget(_G, "Convars"),
  SendToServerConsole = rawget(_G, "SendToServerConsole"),
  ExecuteOrderFromTable = rawget(_G, "ExecuteOrderFromTable"),
  GameRules = rawget(_G, "GameRules"),
  IsServer = rawget(_G, "IsServer"),
  IsInToolsMode = rawget(_G, "IsInToolsMode"),
  ListenToGameEvent = rawget(_G, "ListenToGameEvent"),
  Say = rawget(_G, "Say"),
  Vector = rawget(_G, "Vector"),
  GetGroundPosition = rawget(_G, "GetGroundPosition"),
  FindClearSpaceForUnit = rawget(_G, "FindClearSpaceForUnit"),
  DoUniqueString = rawget(_G, "DoUniqueString"),
  Entities = rawget(_G, "Entities"),
  PlayerResource = rawget(_G, "PlayerResource"),
  PrecacheUnitByNameAsync = rawget(_G, "PrecacheUnitByNameAsync"),
  UTIL_Remove = rawget(_G, "UTIL_Remove"),
  CreateUnitByName = rawget(_G, "CreateUnitByName"),
  ParticleManager = rawget(_G, "ParticleManager"),
  DOTA_TEAM_GOODGUYS = rawget(_G, "DOTA_TEAM_GOODGUYS"),
  DOTA_TEAM_BADGUYS = rawget(_G, "DOTA_TEAM_BADGUYS"),
  DOTA_GAMERULES_STATE_GAME_IN_PROGRESS = rawget(_G, "DOTA_GAMERULES_STATE_GAME_IN_PROGRESS"),
  DOTA_GAMERULES_STATE_POST_GAME = rawget(_G, "DOTA_GAMERULES_STATE_POST_GAME"),
  DOTA_UNIT_ORDER_CAST_POSITION = rawget(_G, "DOTA_UNIT_ORDER_CAST_POSITION"),
  DOTA_UNIT_ORDER_MOVE_TO_POSITION = rawget(_G, "DOTA_UNIT_ORDER_MOVE_TO_POSITION"),
 }
 local loadedKeys = {
  "winter.autotest_bridge", "winter.dev", "winter.mode_cfg",
  "winter.trace", "winter.partners", "winter.second_drow",
  "addon_game_mode",
 }
 local savedLoaded = {}
 for _, k in ipairs(loadedKeys) do
  savedLoaded[k] = package.loaded[k]
 end

 local ok, err = pcall(function()
  local logs = {}
  local consoleCmds = {}
  local ordersIssued = {}
  local registeredCmds = {}
  local registeredConvars = {}
  local convarVals = {}
  local gameEventHandlers = {}
  local says = {}
  local thinks = {}
  local thinkSeq = 0
  local now = 10.0
  local grState = 7
  local entSeq = 100
  local gustUnits = {}
  local obsEnts = {}
  local cameraCalls = {}
  local removedEnts = {}
  local destroyedFx = {}
  local releasedFx = {}

  _G.print = function(...)
   local parts = {}
   for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
   logs[#logs + 1] = table.concat(parts, "\t")
  end
  _G.Vector = makeVec
  _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z) end
  _G.FindClearSpaceForUnit = function(u, p) u._pos = makeVec(p.x, p.y, p.z) end
  _G.DoUniqueString = function(prefix) thinkSeq = thinkSeq + 1; return tostring(prefix) .. "_" .. thinkSeq end
  _G.IsServer = function() return true end
  _G.IsInToolsMode = function() return true end
  _G.DOTA_TEAM_GOODGUYS = 2
  _G.DOTA_TEAM_BADGUYS = 3
  _G.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS = 7
  _G.DOTA_GAMERULES_STATE_POST_GAME = 8
  _G.DOTA_UNIT_ORDER_CAST_POSITION = 5
  _G.DOTA_UNIT_ORDER_MOVE_TO_POSITION = 1
  _G.UTIL_Remove = function(u)
   if u then
    u._null = true
    u._alive = false
    removedEnts[#removedEnts + 1] = u
   end
  end
  _G.ParticleManager = {
   DestroyParticle = function(_, id) destroyedFx[#destroyedFx + 1] = id end,
   ReleaseParticleIndex = function(_, id) releasedFx[#releasedFx + 1] = id end,
  }

  -- 1. Client VM guard check
  _G.IsServer = function() return false end
  package.loaded["winter.autotest_bridge"] = nil
  local clientBridge = require("winter.autotest_bridge")
  assert(type(clientBridge) == "table" and next(clientBridge) == nil, "Client VM require must return empty table")
  _G.IsServer = function() return true end

  -- Setup mock environment
  _G.Convars = {
   RegisterCommand = function(_, name, fn, help, flags)
    registeredCmds[name] = { fn = fn, help = help, flags = flags }
   end,
   RegisterConvar = function(_, name, def, help, flags)
    registeredConvars[name] = { def = def, help = help, flags = flags }
    convarVals[name] = def
   end,
   GetStr = function(_, name) return convarVals[name] or "" end,
  }
  _G.SendToServerConsole = function(cmd)
   consoleCmds[#consoleCmds + 1] = cmd
  end
  _G.ListenToGameEvent = function(ev, fn)
   gameEventHandlers[ev] = gameEventHandlers[ev] or {}
   gameEventHandlers[ev][#gameEventHandlers[ev] + 1] = fn
  end
  _G.Say = function(_, msg)
   says[#says + 1] = msg
  end
  local mockStaticObs = {}
  _G.Entities = {
   FindAllByName = function(_, name)
    if name == "npc_wc_gust_ice" then return gustUnits end
    return {}
   end,
   FindAllByClassname = function(_, cls)
    if cls == "point_simple_obstruction" then
     local combined = {}
     for _, e in ipairs(mockStaticObs) do combined[#combined + 1] = e end
     for _, e in ipairs(obsEnts) do combined[#combined + 1] = e end
     return combined
    end
    return {}
   end,
  }

  local function makeMockHero(shortName)
   entSeq = entSeq + 1
   local idx = entSeq
   local h = {
    _id = idx,
    _name = "npc_dota_hero_" .. shortName,
    _pos = makeVec(0, 0, 0),
    _fwd = makeVec(1, 0, 0),
    _hp = 1200,
    _maxHp = 1200,
    _mana = 600,
    _maxMana = 600,
    _level = 18,
    _alive = true,
    _null = false,
    _scepter = false,
    _shard = false,
    _abilities = {},
    _mods = {
     {
      GetName = function() return "modifier_winter_gifts" end,
      GetStackCount = function() return 1 end,
      GetRemainingTime = function() return -1 end,
      IsNull = function() return false end,
      IsDebuff = function() return false end,
     },
    },
   }
   local abList = { "drow_ranger_frost_arrows", "drow_ranger_wave_of_silence", "drow_ranger_multishot", "drow_ranger_marksmanship" }
   for i, nm in ipairs(abList) do
    local abIdx = idx * 10 + i
    local ab = {
     _name = nm, _idx = abIdx, _lv = 4, _cd = 0, _hidden = false,
     IsNull = function() return false end,
     GetAbilityName = function(s) return s._name end,
     entindex = function(s) return s._idx end,
     GetLevel = function(s) return s._lv end,
     SetLevel = function(s, v) s._lv = v end,
     GetMaxLevel = function() return 4 end,
     EndCooldown = function(s) s._cd = 0 end,
     GetCooldownTimeRemaining = function(s) return s._cd end,
     GetManaCost = function() return 90 end,
     IsHidden = function(s) return s._hidden end,
    }
    h._abilities[i - 1] = ab
   end
   function h:IsNull() return self._null end
   function h:IsAlive() return self._alive and not self._null end
   function h:entindex() return self._id end
   function h:GetUnitName() return self._name end
   function h:GetAbsOrigin() return self._pos end
   function h:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function h:GetForwardVector() return self._fwd end
   function h:SetForwardVector(f) self._fwd = makeVec(f.x, f.y, f.z) end
   function h:FaceTowards() end
   function h:GetHealth() return self._hp end
   function h:GetMaxHealth() return self._maxHp end
   function h:SetHealth(v) self._hp = v end
   function h:GetMana() return self._mana end
   function h:GetMaxMana() return self._maxMana end
   function h:SetMana(v) self._mana = v end
   function h:GetLevel() return self._level end
   function h:HeroLevelUp() self._level = self._level + 1 end
   function h:GetGold() return 5000 end
   function h:SetGold() end
   function h:HasScepter() return self._scepter end
   function h:HasModifier(n)
    if n == "modifier_item_aghanims_shard" then return self._shard end
    return false
   end
   function h:FindModifierByName() return nil end
   function h:FindAllModifiers() return self._mods end
   function h:GetAbilityCount() return 4 end
   function h:GetAbilityByIndex(slot) return self._abilities[slot] end
   function h:FindAbilityByName(name)
    for _, ab in pairs(self._abilities) do
     if ab._name == name then return ab end
    end
    return nil
   end
   function h:RespawnHero() self._alive = true; self._hp = self._maxHp end
   return h
  end

  local gameMode = {
   SetContextThink = function(_, name, fn, delay)
    thinks[#thinks + 1] = { name = name, fn = fn, due = now + (delay or 0), done = false }
   end,
  }
  local function advanceTo(targetTime)
   local safety = 0
   while safety < 500 do
    safety = safety + 1
    local bestIdx, bestDue = nil, math.huge
    for i, th in ipairs(thinks) do
     if not th.done and th.due <= targetTime and th.due < bestDue then
      bestIdx, bestDue = i, th.due
     end
    end
    if not bestIdx then break end
    local th = thinks[bestIdx]
    now = th.due
    local nextDelay = th.fn()
    if type(nextDelay) == "number" and nextDelay >= 0 then
     th.due = now + nextDelay
    else
     th.done = true
    end
   end
   now = targetTime
  end
  local function activeThinkCount()
   local n = 0
   for _, th in ipairs(thinks) do if not th.done then n = n + 1 end end
   return n
  end

  local team = { [0] = makeMockHero("drow_ranger") }
  local runState = { phase = "test_idle", round = 1, lives = { [0] = 3 } }
  local spawnedWolves = {}
  local mockBaselineStuck = false
  local mockBaselineShort = false
  local mockBaselineAggroDrift = false
  local mockPostCleanupStuck = false
  local mockWolfPassesWall = false
  local mockHeroTeleport = false
  local wallCleanedCount = 0
  local arena
  local giftMod

  local function makeMockWolf(pos)
   entSeq = entSeq + 1
   local w = {
    _id = entSeq,
    _name = "npc_winter_wolf",
    _pos = makeVec(pos.x, pos.y, pos.z or 0),
    _fwd = makeVec(1, 0, 0),
    _hp = 380,
    _maxHp = 380,
    _alive = true,
    _null = false,
    _speed = 310,
    _moveCap = true,
    _idleAcquire = true,
    _acqRange = 600,
    _directMoveCalls = 0,
    winterFoe = true,
    wc = "wolf",
   }
   function w:IsNull() return self._null end
   function w:IsAlive() return self._alive and not self._null end
   function w:entindex() return self._id end
   function w:GetUnitName() return self._name end
   function w:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function w:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z or 0) end
   function w:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
   function w:SetForwardVector(f) self._fwd = makeVec(f.x, f.y, f.z or 0) end
   function w:FaceTowards() end
   function w:Stop() self._orderGoal = nil end
   function w:SetIdleAcquire(v) self._idleAcquire = (v == true) end
   function w:SetAcquisitionRange(r) self._acqRange = tonumber(r) or 0 end
   function w:GetAttackTarget() return nil end
   function w:GetHealth() return self._hp end
   function w:GetMaxHealth() return self._maxHp end
   function w:SetBaseMaxHealth(v) self._maxHp = v end
   function w:SetMaxHealth(v) self._maxHp = v end
   function w:SetHealth(v) self._hp = v end
   function w:HasMovementCapability() return self._moveCap end
   function w:GetIdealSpeed() return self._speed end
   function w:MoveToPosition(goal)
    self._directMoveCalls = self._directMoveCalls + 1
    local isBaseline = (wallCleanedCount == 0 and next(giftMod.walls) == nil)
    local isPostCleanup = (wallCleanedCount > 0 and next(giftMod.walls) == nil)
    local hasWall = (next(giftMod.walls) ~= nil)
    if (isBaseline and mockBaselineStuck) or (isPostCleanup and mockPostCleanupStuck) then
     return
    end
    local target = makeVec(goal.x, goal.y, goal.z or 0)
    gameMode:SetContextThink(DoUniqueString("mock_wolf_move"), function()
     if not w:IsAlive() then return nil end
     if isBaseline and (mockBaselineAggroDrift or w._idleAcquire or w._acqRange > 0) then
      -- Reproduce pilot2 aggro pull toward allied partner at (430, 430): startX=620 -> endX=523.9, disp=237.7
      w._pos = makeVec(523.9, 217.4, target.z)
     elseif hasWall and not mockWolfPassesWall then
      -- Blocked by active Ice Shards wall at x=760
      w._pos = makeVec(715, 0, target.z)
     elseif isBaseline and mockBaselineShort then
      -- Moves >=100 units (620 -> 740), past old 700 gate, but fails tightened >780 wall-plane crossing check
      w._pos = makeVec(740, target.y, target.z)
     else
      -- Normal wolf travel: 620 + 310 * 0.8 = 868 > 780 (strictly crosses wall plane x=760)
      local dx = target.x - w._pos.x
      local step = math.min(math.abs(dx), w._speed * 0.8)
      w._pos = makeVec(w._pos.x + (dx >= 0 and step or -step), target.y, target.z)
     end
     return nil
    end, 0.45)
   end
   return w
  end

  arena = {
   center = makeVec(0, 0, 0),
   foes = {},
   units = {},
   clear = function() arena.foes = {}; arena.units = {} end,
   spawn = function(_, _, _, _, pos)
    local w = makeMockWolf(pos or makeVec(0, 0, 0))
    spawnedWolves[#spawnedWolves + 1] = w
    arena.units[#arena.units + 1] = w
    arena.foes[#arena.foes + 1] = w
    return w
   end,
  }
  _G.CreateUnitByName = function(name, pos)
   if name == "npc_winter_wolf" then
    return arena.spawn("wolf", 1, 1, 1, pos)
   end
   return nil
  end
  giftMod = { kind = "drow_ranger", on = { 1, 0, 0, 0 }, limit = 4, walls = {}, snowUnits = {}, marks = {} }
  local gifts = {
   mods = { [0] = giftMod },
   sync = function() end,
   attach = function(h) giftMod.kind = h:GetUnitName():sub(15); return giftMod end,
   applyLoadout = function() end,
  }
  local runMod = { up = function() end, trials = { { title = "Wolf" } } }
  local hall = { open = true, gates = {}, blocks = {}, pads = {}, spawn = function() end }

  _G.PlayerResource = {
   GetPlayerCountForTeam = function() return 1 end,
   GetSelectedHeroEntity = function() return team[0] end,
   SetCameraTarget = function(_, pid, ent)
    cameraCalls[#cameraCalls + 1] = { pid = pid, ent = ent, t = now }
   end,
   ReplaceHeroWith = function(_, name)
    local short = name:sub(15)
    local rep = makeMockHero(short)
    team[0] = rep
    return rep
   end,
  }
  _G.PrecacheUnitByNameAsync = function(_, cb) cb() end

  local liveTrackedEnt = { IsNull = function() return false end, entindex = function() return 777 end }
  local traceStub = {
   on = false,
   seq = 0,
   entities = { [777] = { ent = liveTrackedEnt, tag = "test_live", name = "live", owner = "-", at = 1.0 } },
   particles = { [5] = { key = "test_fx", path = "p.vpcf", owner = "-", at = 1.0 } },
   note = function() end,
   event = function() end,
   gifts = function() end,
   snapshot = function() end,
   auditCleanup = function()
    logs[#logs + 1] = "AUDIT_CLEANUP_SHOULD_NOT_BE_CALLED_BY_PROBE"
    return 1, 1
   end,
  }
  package.loaded["winter.trace"] = traceStub
  package.loaded["winter.mode_cfg"] = {
   current = "test",
   deferred = {},
   cfg = function() return { testCommands = true, maxGifts = 4, startLevel = 18 } end,
   roster = function() return { "drow_ranger", "bounty_hunter", "brewmaster" }, {} end,
   isHeroAllowed = function(s) return s == "drow_ranger" or s == "bounty_hunter" or s == "brewmaster" end,
   maxGifts = function() return 4 end,
  }

  local dummyEnt = nil
  package.loaded["winter.partners"] = {
   enabled = true,
   units = {},
   dummy = nil,
   spawnDummy = function(A, pos)
    dummyEnt = {
     _id = 888, _pos = pos or makeVec(450, 0, 0), _alive = true, _null = false, wcPractice = true, winterFoe = true,
     IsNull = function(s) return s._null end,
     IsAlive = function(s) return s._alive and not s._null end,
     entindex = function(s) return s._id end,
     GetAbsOrigin = function(s) return s._pos end,
     SetAbsOrigin = function(s, p) s._pos = makeVec(p.x, p.y, p.z) end,
     GetUnitName = function() return "npc_wc_practice" end,
    }
    package.loaded["winter.partners"].dummy = dummyEnt
    return dummyEnt
   end,
  }

  local drowCalls = { stack = 0, mark = 0, proc = 0, cleanup = 0 }
  package.loaded["winter.second_drow"] = {
   stack = function(_, u)
    drowCalls.stack = drowCalls.stack + 1
    giftMod.snowUnits[u] = true
   end,
   markTarget = function(_, u, dur)
    drowCalls.mark = drowCalls.mark + 1
    giftMod.marks[u] = { at = now + dur }
   end,
   procMark = function()
    drowCalls.proc = drowCalls.proc + 1
    return 500
   end,
   cleanup = function()
    drowCalls.cleanup = drowCalls.cleanup + 1
    giftMod.walls = {}
    giftMod.snowUnits = {}
    giftMod.marks = {}
    gustUnits = {}
    obsEnts = {}
    if team[0] and team[0].wcDrowSlideSession then
     team[0].wcDrowSlideSession.cleaned = true
     team[0].wcDrowSlideSession = nil
    end
   end,
  }

  local activeEnc = nil
  local etState = nil
  local ogreCtx = nil
  local bosses = {}
  local mockGetBossesThrow = false
  local mockCastNoSpawn = false
  local mockMassEmpty = false
  local mockOgrePushBusyUntil = 0
  local mockOgreIceOk = true
  local mockOgreIceTime = nil
  local mockOgrePushTime = nil
  local mockDummyPassesWall = false
  local mockDrowSlide = false
  local encMgr = {
   registry = {
    get = function(id)
     if id == "wolf" or id == "ghost" or id == "boss_elder_titan" or id == "ogre_duo" then
      return { id = id, title = id, kind = (id:find("^boss_") or id == "ogre_duo") and "boss" or "normal" }
     end
     return nil
    end,
   },
   getState = function() return activeEnc end,
   bosses = {
    getBosses = function()
     if mockGetBossesThrow then error("simulated_getBosses_boom") end
     return bosses
    end,
    getBoss = function(_, id)
     for _, b in ipairs(bosses) do if b.id == id then return b end end
     return nil
    end,
    executeAttack = function(_, bossId, patternId)
     if bossId == "elder_titan" and patternId == "astral_spirits" then
      if mockCastNoSpawn then return true, "noop_no_spirits" end
      return false, "use_real_et_integration_test"
     elseif bossId == "ogre_frostmage" and patternId == "ice_projectile" then
      mockOgreIceTime = now
      for _, b in ipairs(bosses) do
       if b.id == "ogre_frostmage" and b.activeAttack ~= nil then
        return false, "busy_active_attack"
       end
      end
      if not mockOgreIceOk then return false, "ice_rejected" end
      return true, "Cast ice_projectile"
     end
     return true, "Cast " .. tostring(patternId)
    end,
   },
  }

  local ttCalls = {}
  local fakeTT = {
   rules = { timescale = 1.0, enemyAiEnabled = true },
   spawnedUnits = {},
   _trackSpawnedUnit = function(s, u) s.spawnedUnits[#s.spawnedUnits + 1] = u end,
   execute = function(self, pid, actionId, params)
    ttCalls[#ttCalls + 1] = { pid = pid, actionId = actionId, params = params or {} }
    if actionId == "hero.select" then
     team[0] = makeMockHero(params.hero)
     giftMod.kind = params.hero
     return true, "Hero: " .. tostring(params.hero)
    elseif actionId == "rule.toggle_enemy_ai" then
     if params.enabled == "off" or params.enabled == false or params.enabled == 0 then
      self.rules.enemyAiEnabled = false
     elseif params.enabled == "on" or params.enabled == true or params.enabled == 1 then
      self.rules.enemyAiEnabled = true
     else
      self.rules.enemyAiEnabled = not self.rules.enemyAiEnabled
     end
     return true, "AI=" .. tostring(self.rules.enemyAiEnabled)
    elseif actionId == "hero.gifts_all" then
     local val = (params.state == "on") and 1 or 0
     giftMod.on = { val, val, val, val }
     return true, "Gifts: " .. table.concat(giftMod.on)
    elseif actionId == "hero.gift_toggle" then
     giftMod.on[params.slot] = (params.state == "on") and 1 or 0
     return true, "Gifts: " .. table.concat(giftMod.on)
    elseif actionId == "hero.set_level" then
     team[0]._level = params.level or 30
     return true, "Level " .. team[0]._level
    elseif actionId == "hero.heal" then
     team[0]._hp = team[0]._maxHp
     team[0]._mana = team[0]._maxMana
     return true, "Refreshed"
    elseif actionId == "debug.clear_arena" then
     arena.foes = {}
     return true, "Cleared"
    elseif actionId == "boss.start" then
     local bid = params.bossId
     activeEnc = { id = bid, active = true, kind = "boss" }
     if bid == "boss_elder_titan" then
      etState = {
       tiles = { t1 = { state = "solid" }, t2 = { state = "collapsed", collapsed = true } },
       spirits = {},
       cfg = { echoStompWindup = 2.4 },
       floorCycle = 1,
       bonusStacks = 0,
      }
      activeEnc.etState = etState
      bosses = { { id = "elder_titan", kind = "elder_titan", phase = "phase_1", entity = makeMockHero("elder_titan") } }
     elseif bid == "ogre_duo" then
      ogreCtx = {
       brute = makeMockHero("ogre_magi"),
       mage = makeMockHero("ogre_magi"),
       bruteEnraged = false,
       mageSolo = false,
      }
      activeEnc.ogreCtx = ogreCtx
      bosses = {
       { id = "ogre_brute", kind = "ogre_brute", phase = "duo_active", entity = ogreCtx.brute },
       { id = "ogre_frostmage", kind = "ogre_frostmage", phase = "duo_active", entity = ogreCtx.mage },
      }
     end
     return true, "Started " .. tostring(bid)
    elseif actionId == "boss.cast_pattern" then
     return encMgr.bosses:executeAttack(params.bossId, params.patternId, { forced = true, target = team[0] }, {})
    elseif actionId == "ogre.force_mage_push" then
     mockOgrePushTime = now
     if mockOgrePushBusyUntil > now then
      for _, b in ipairs(bosses) do
       if b.id == "ogre_frostmage" then
        b.activeAttack = { id = "frost_push", startedAt = now }
        gameMode:SetContextThink(DoUniqueString("mock_push_done"), function()
         b.activeAttack = nil
         return nil
        end, mockOgrePushBusyUntil - now)
       end
      end
     end
     return true, "Frost push"
    elseif actionId == "encounter.start" then
     activeEnc = { id = params.encounterId, active = true, kind = "normal" }
     if mockMassEmpty then
      arena.foes = {}
     else
      arena.foes = { { _alive = true, wc = "wolf", IsNull = function() return false end, IsAlive = function() return true end } }
     end
     return true, "Encounter " .. tostring(params.encounterId)
    elseif actionId == "encounter.clear" then
     activeEnc = nil
     etState = nil
     ogreCtx = nil
     bosses = {}
     arena.foes = {}
     return true, "Cleared enc"
    elseif actionId == "custom.test" then
     return true, string.format("num=%s flag=%s txt=%s", tostring(params.n), tostring(params.flag), tostring(params.txt))
    end
    return false, "unknown:" .. tostring(actionId)
   end,
  }

  _G.GameRules = {
   GetGameTime = function() return now end,
   State_Get = function() return grState end,
   GetGameModeEntity = function() return gameMode end,
   WinterTestTools = fakeTT,
   WinterEncounters = encMgr,
  }

  -- Simulate Drow G2 wall spawn & natural expiry + mobile wolf MoveToPosition!
  local wallShouldLeak = false
  _G.ExecuteOrderFromTable = function(ord)
   ordersIssued[#ordersIssued + 1] = ord
   if ord.OrderType == _G.DOTA_UNIT_ORDER_MOVE_TO_POSITION then
    if mockDummyPassesWall and dummyEnt then
     dummyEnt:SetAbsOrigin(ord.Position)
     return
    end
    for _, w in ipairs(spawnedWolves) do
     if w:entindex() == ord.UnitIndex and w:IsAlive() then
      w:MoveToPosition(ord.Position)
      return
     end
    end
    return
   end
   if ord.OrderType == _G.DOTA_UNIT_ORDER_CAST_POSITION then
    if mockDrowSlide and ord.AbilityIndex and team[0] then
     local ab = team[0]:FindAbilityByName("drow_ranger_multishot")
     if ab and ab:entindex() == ord.AbilityIndex then
      team[0].wcDrowSlideSession = { cleaned = false, trail = { { x = 1, y = 0 } } }
      return
     end
    end
    local wallObj = {
     active = true,
     cleaned = false,
     models = { { IsNull = function(s) return s._null end, _null = false } },
     blocks = { { IsNull = function(s) return s._null end, _null = false } },
     fx = { 901 },
    }
    -- Spawn after 0.65s (wallDist 760 / wave_speed 1200), expire naturally +4.0s later!
    gameMode:SetContextThink(DoUniqueString("mock_gust_spawn"), function()
     giftMod.walls[wallObj] = true
     gustUnits = wallObj.models
     obsEnts = wallObj.blocks
     gameMode:SetContextThink(DoUniqueString("mock_gust_expire"), function()
      if not wallShouldLeak then
       wallObj.active = false
       wallObj.cleaned = true
       wallObj.models[1]._null = true
       wallObj.blocks[1]._null = true
       giftMod.walls[wallObj] = nil
       gustUnits = {}
       obsEnts = {}
       wallCleanedCount = wallCleanedCount + 1
      end
      return nil
     end, 4.0)
     return nil
    end, 0.65)
   end
  end

  -- Load real winter/dev.lua and winter/autotest_bridge.lua
  package.loaded["winter.dev"] = nil
  package.loaded["winter.autotest_bridge"] = nil
  local devHandle = require("winter.dev")(runState, team, arena, gifts, runMod, hall)
  assert(type(GameRules.WinterDevExec) == "function", "dev.lua must export GameRules.WinterDevExec")
  assert(type(devHandle) == "table" and type(devHandle.exec) == "function", "dev.lua must return callable handle with .exec")

  local Bridge = require("winter.autotest_bridge").init({
   runState = runState, team = team, arena = arena, gifts = gifts,
   run = runMod, hall = hall, encounters = encMgr, testTools = fakeTT, dev = devHandle,
  })
  assert(GameRules.WinterAutotestBridge == Bridge, "GameRules.WinterAutotestBridge must be set")

  -- 2. Verify ConVar/Command registration
  for _, cmdName in ipairs({ "wc_tt", "wc_cmd", "wc_probe", "wc_autotest" }) do
   assert(registeredCmds[cmdName] ~= nil, "Missing console command: " .. cmdName)
  end
  assert(registeredConvars["wc_autotest_case"] ~= nil, "Missing convar wc_autotest_case")
  assert(registeredConvars["wc_autotest_quit"] ~= nil, "Missing convar wc_autotest_quit")

  -- 3. Verify wc_tt parses kv params & logs TT_RESULT
  logs = {}
  registeredCmds.wc_tt.fn("wc_tt", "custom.test", "n=42", "flag=true", "txt=hello")
  local ttLine = hasLine(logs, "[WC][AUTOTEST] TT_RESULT action=custom.test ok=true msg=num=42 flag=true txt=hello")
  assert(ttLine, "wc_tt did not emit expected TT_RESULT line; got: " .. table.concat(logs, " | "))

  -- 4. Verify wc_cmd & player_chat share dev.lua's exact handler
  logs = {}
  says = {}
  registeredCmds.wc_cmd.fn("wc_cmd", "mode")
  assert(hasLine(logs, "[WC][AUTOTEST] CMD_DONE cmd=mode"), "wc_cmd mode missing CMD_DONE")
  assert(hasLine(says, "mode=test"), "wc_cmd mode did not execute dev.lua handler")
  says = {}
  gameEventHandlers.player_chat[1]({ playerid = 0, text = "-wc mode" })
  assert(hasLine(says, "mode=test"), "player_chat -wc mode stopped working")

  -- 5. Verify wc_probe emits valid JSON and is read-only on leaks
  logs = {}
  registeredCmds.wc_probe.fn("wc_probe", "unit_test")
  local probeLine = hasLine(logs, "[WC][PROBE] ")
  assert(probeLine, "wc_probe did not emit [WC][PROBE] line")
  assert(not hasLine(logs, "AUDIT_CLEANUP_SHOULD_NOT_BE_CALLED_BY_PROBE"), "wc_probe must read trace counts read-only")
  local jsonText = probeLine:match("%[WC%]%[PROBE%] (.+)$")
  local parsed = jsonDecode(jsonText)
  assert(parsed.scope == "unit_test" and parsed.mode == "test" and parsed.phase == "test_idle", "Probe metadata mismatch")
  assert(parsed.hero and parsed.hero.name == "npc_dota_hero_drow_ranger" and #parsed.hero.pos == 3 and #parsed.hero.fwd == 3, "Probe hero mismatch")
  assert(type(parsed.hero.gifts) == "table" and type(parsed.hero.modifiers) == "table" and type(parsed.hero.abilities) == "table", "Probe hero arrays missing")
  assert(parsed.arena and type(parsed.arena.foeCount) == "number" and type(parsed.arena.dummyCount) == "number", "Probe arena missing")
  assert(parsed.leaks and parsed.leaks.trackedEnts == 1 and parsed.leaks.trackedFx == 1, "Probe leaks count mismatch")
  assert(not liveTrackedEnt:IsNull(), "wc_probe must never destroy live entities")

  -- 6. Verify wc_autotest drow_g2 opens lobby, sets test_idle, snaps+releases camera, runs 3-phase mobile wolf proof, emits NO jpeg!
  runState.phase = "lobby"
  hall.open = false
  local mockGateEnt = { _null = false, IsNull = function(s) return s._null end }
  local mockBlockEnt = { _null = false, IsNull = function(s) return s._null end }
  hall.gates = { { e = mockGateEnt, v = makeVec(0, -4060, 0) } }
  hall.blocks = { mockBlockEnt }
  hall.pads = { { v = makeVec(0, -4408, 0), p = 42 } }
  cameraCalls = {}
  removedEnts = {}
  destroyedFx = {}
  releasedFx = {}
  spawnedWolves = {}
  wallCleanedCount = 0
  fakeTT.rules.enemyAiEnabled = true
  logs = {}
  consoleCmds = {}
  ordersIssued = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  assert(hall.open == true, "drow_g2 must open lobby hall")
  assert(runState.phase == "test_idle", "drow_g2 must switch runState.phase to test_idle")
  assert(mockGateEnt._null and mockBlockEnt._null, "drow_g2 must remove lobby gate and block entities")
  assert(#hall.gates == 0 and #hall.blocks == 0, "drow_g2 must clear hall.gates and hall.blocks")
  assert(destroyedFx[1] == 42 and releasedFx[1] == 42, "drow_g2 must destroy and release lobby pad fx")
  assert(hasLine(consoleCmds, "sv_cheats 1"), "drow_g2 must set sv_cheats 1")
  advanceTo(now + 13.0)
  assert(hasLine(logs, "step=01_baseline_move"), "drow_g2 missing 01_baseline_move; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "step=01_precast"), "drow_g2 missing 01_precast; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "step=02_wall_active"), "drow_g2 missing 02_wall_active; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "step=03_blocked_path"), "drow_g2 missing 03_blocked_path; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "step=04_cleanup"), "drow_g2 missing 04_cleanup; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "step=05_post_cleanup_move"), "drow_g2 missing 05_post_cleanup_move; logs=" .. table.concat(logs, " | "))
  assert(countLines(logs, "[WC][AUTOTEST] SHOT case=drow_g2") == 6, "drow_g2 must emit 6 SHOT markers")
  assert(countLines(consoleCmds, "jpeg") == 0, "drow_g2 must NEVER send unsupported jpeg command")
  assert(hasLine(consoleCmds, "host_timescale 0.50"), "drow_g2 must set host_timescale 0.50 during wall phase")
  assert(hasLine(consoleCmds, "host_timescale 1"), "drow_g2 must restore host_timescale 1")
  assert(hasLine(logs, "[WC][AUTOTEST] CASE_DONE case=drow_g2 ok=true"), "drow_g2 must finish ok=true; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "heroStableOk=true baselineMoveOk=true castOk=true wallSeen=true wallBlockedOk=true cleanEnd=true postCleanupMoveOk=true"), "drow_g2 missing explicit proof flags; logs=" .. table.concat(logs, " | "))
  assert(Bridge.getState().activeRun == nil, "drow_g2 must clear activeRun")
  assert(#arena.foes == 0 and #spawnedWolves == 1 and spawnedWolves[1]._null, "drow_g2 must remove mobile test wolf on cleanup")
  assert(spawnedWolves[1]._idleAcquire == false and spawnedWolves[1]._acqRange == 0, "drow_g2 must disable native auto-acquire on test wolf")
  assert(spawnedWolves[1]._directMoveCalls >= 3, "drow_g2 must use direct MoveToPosition across all 3 movement phases")
  assert(package.loaded["winter.partners"].enabled == true, "drow_g2 must restore partners.enabled=true on cleanup")
  assert(fakeTT.rules.enemyAiEnabled == true, "drow_g2 must restore enemyAiEnabled=true on cleanup")
  local sawCamLock, sawCamRelease = false, false
  for _, cc in ipairs(cameraCalls) do
   if cc.ent ~= nil then sawCamLock = true end
   if cc.ent == nil then sawCamRelease = true end
  end
  assert(sawCamLock and sawCamRelease, "drow_g2 must call SetCameraTarget(0, ent) and release SetCameraTarget(0, nil)")

  -- 6b. Negative regression 1: Hero teleports to [0, -4120, 4] -> ok=false (hero_position_unstable)
  mockHeroTeleport = true
  logs = {}
  consoleCmds = {}
  spawnedWolves = {}
  wallCleanedCount = 0
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  gameMode:SetContextThink(DoUniqueString("mock_lobby_tp"), function()
   if mockHeroTeleport and team[0] then team[0]:SetAbsOrigin(makeVec(0, -4120, 4)) end
   return nil
  end, 0.10)
  advanceTo(now + 5.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false hero_position_unstable"), "drow_g2 must fail with hero_position_unstable when hero teleports; logs=" .. table.concat(logs, " | "))
  assert(fakeTT.rules.enemyAiEnabled == true, "hero_position_unstable must preserve enemyAiEnabled=true")
  mockHeroTeleport = false

  -- 6c. Negative regression 2: Mobile unit fails to move in Phase 1 -> ok=false (baseline_unit_did_not_move)
  mockBaselineStuck = true
  logs = {}
  consoleCmds = {}
  spawnedWolves = {}
  wallCleanedCount = 0
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 5.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false baseline_unit_did_not_move"), "drow_g2 must fail with baseline_unit_did_not_move; logs=" .. table.concat(logs, " | "))
  assert(#arena.foes == 0 and spawnedWolves[1] and spawnedWolves[1]._null, "baseline failure must remove test wolf")
  assert(fakeTT.rules.enemyAiEnabled == true, "baseline failure must restore enemyAiEnabled=true")
  mockBaselineStuck = false

  -- 6c-ii. Negative regression 2b: Wolf moves 120 units (620 -> 740) without crossing wall plane (x > 780) -> ok=false
  mockBaselineShort = true
  logs = {}
  consoleCmds = {}
  spawnedWolves = {}
  wallCleanedCount = 0
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 5.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false baseline_unit_did_not_move"), "drow_g2 must fail when wolf stops at x=740 (<= 780); logs=" .. table.concat(logs, " | "))
  mockBaselineShort = false

  -- 6c-iii. Negative regression 2c: Wolf drifts off-corridor toward partner (pilot2: x=620 -> 523.9, disp=237.7) -> ok=false
  mockBaselineAggroDrift = true
  logs = {}
  consoleCmds = {}
  spawnedWolves = {}
  wallCleanedCount = 0
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 5.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false baseline_unit_did_not_move"), "drow_g2 must fail on off-corridor aggro drift (endX=523.9, disp=237.7); logs=" .. table.concat(logs, " | "))
  assert(#arena.foes == 0 and spawnedWolves[1] and spawnedWolves[1]._null, "aggro-drift baseline failure must remove test wolf")
  assert(package.loaded["winter.partners"].enabled == true, "aggro-drift baseline failure must restore partners.enabled=true")
  mockBaselineAggroDrift = false

  -- 6d. Negative regression 3: Wall leaks obstructions/models on cleanup -> ok=false (cleanEnd=false)
  wallShouldLeak = true
  logs = {}
  consoleCmds = {}
  spawnedWolves = {}
  wallCleanedCount = 0
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 13.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false"), "drow_g2 must report ok=false when wall leaks")
  assert(hasLine(logs, "cleanEnd=false"), "drow_g2 must report cleanEnd=false when wall leaks")
  assert(hasLine(consoleCmds, "host_timescale 1"), "drow_g2 must still restore host_timescale 1 on failure")
  assert(#arena.foes == 0 and spawnedWolves[1] and spawnedWolves[1]._null, "wall leak failure must still remove test wolf")
  assert(fakeTT.rules.enemyAiEnabled == true, "wall leak failure must still restore enemyAiEnabled=true")
  wallShouldLeak = false
  gustUnits = {}
  obsEnts = {}
  giftMod.walls = {}

  -- 6e. Negative regression 4: Mobile unit stays stuck after wall disappears -> ok=false (postCleanupMoveOk=false)
  mockPostCleanupStuck = true
  logs = {}
  consoleCmds = {}
  spawnedWolves = {}
  wallCleanedCount = 0
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 13.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false"), "drow_g2 must fail when unit stays stuck post-cleanup; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "postCleanupMoveOk=false"), "drow_g2 must report postCleanupMoveOk=false; logs=" .. table.concat(logs, " | "))
  assert(#arena.foes == 0 and spawnedWolves[1] and spawnedWolves[1]._null, "post-cleanup failure must remove test wolf")
  assert(fakeTT.rules.enemyAiEnabled == true, "post-cleanup failure must restore enemyAiEnabled=true")
  mockPostCleanupStuck = false
  gustUnits = {}
  obsEnts = {}
  giftMod.walls = {}

  -- 7. Verify all other 5 scenarios start, emit probes/markers, and stop/cancel cleanly
  for _, spec in ipairs({
   { case = "drow_full", extra = nil, marker = "step=01_g1_snowman" },
   { case = "et_spirits", extra = nil, marker = "step=01_start" },
   { case = "ogre_duo", extra = nil, marker = "step=01_start" },
   { case = "mass_encounter", extra = "ghost", marker = "step=01_start" },
   { case = "complex_input", extra = "bounty_hunter", marker = "READY_FOR_INPUT case=complex_input" },
   { case = "complex_input", extra = "brewmaster", marker = "READY_FOR_INPUT case=complex_input hero=brewmaster" },
  }) do
   logs = {}
   consoleCmds = {}
   cameraCalls = {}
   runState.phase = "lobby"
   hall.open = false
   registeredCmds.wc_autotest.fn("wc_autotest", spec.case, spec.extra)
   assert(hall.open == true and runState.phase == "test_idle", spec.case .. " must open hall and enter test_idle")
   assert(countLines(consoleCmds, "jpeg") == 0, spec.case .. " must NEVER send jpeg")
   assert(#cameraCalls >= 1 and cameraCalls[1].ent ~= nil, spec.case .. " must snap camera onto active scene")
   assert(hasLine(logs, spec.marker), spec.case .. " missing marker: " .. spec.marker .. " logs=" .. table.concat(logs, " | "))
   assert(hasLine(logs, "[WC][PROBE] "), spec.case .. " missing [WC][PROBE]")
   registeredCmds.wc_autotest.fn("wc_autotest", "stop")
   assert(hasLine(logs, "[WC][AUTOTEST] STOPPED case=" .. spec.case), spec.case .. " did not log STOPPED")
   assert(hasLine(consoleCmds, "host_timescale 1"), spec.case .. " stop did not restore host_timescale 1")
   assert(Bridge.getState().activeRun == nil, spec.case .. " activeRun still set after stop")
   -- Advance clock to confirm cancelled thinks return nil cleanly without firing extra steps
   local stepCountBefore = countLines(logs, "[WC][AUTOTEST] STEP")
   advanceTo(now + 10.0)
   assert(countLines(logs, "[WC][AUTOTEST] STEP") == stepCountBefore, spec.case .. " leaked timer after stop")
  end

  -- 8. Verify wc_autotest_case auto-trigger ignores empty string, fires once when set, and wc_autotest_quit works
  logs = {}
  convarVals["wc_autotest_case"] = ""
  assert(Bridge.checkAutoTrigger() == false, "Empty wc_autotest_case must not trigger")
  convarVals["wc_autotest_case"] = "mass_encounter"
  convarVals["wc_autotest_quit"] = "1"
  assert(Bridge.checkAutoTrigger() == true, "Non-empty wc_autotest_case must trigger")
  assert(hasLine(logs, "[WC][AUTOTEST] AUTO_TRIGGER case=mass_encounter"), "Missing AUTO_TRIGGER log")
  assert(Bridge.checkAutoTrigger() == false, "wc_autotest_case must only trigger once per match")
  consoleCmds = {}
  advanceTo(now + 15.0)
  assert(hasLine(logs, "[WC][AUTOTEST] CASE_DONE case=mass_encounter"), "Auto-triggered mass_encounter must finish")
  assert(hasLine(consoleCmds, "quit"), "wc_autotest_quit=1 must send quit 2s after CASE_DONE")

  -- 8b. Negative test: et_spirits MUST report ok=false if spiritCount == 0 (even when boss.cast_pattern returns true)
  mockCastNoSpawn = true
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "et_spirits")
  advanceTo(now + 10.0)
  assert(hasLine(logs, "CASE_DONE case=et_spirits ok=false"), "et_spirits must fail when spiritCount == 0; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "spirits=0"), "et_spirits failure log must report spirits=0")
  mockCastNoSpawn = false

  -- 8c. Negative test: mass_encounter MUST report ok=false if foes == 0
  mockMassEmpty = true
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "mass_encounter", "wolf")
  advanceTo(now + 8.0)
  assert(hasLine(logs, "CASE_DONE case=mass_encounter ok=false"), "mass_encounter must fail when foes == 0; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "foes=0"), "mass_encounter failure log must report foes=0")
  mockMassEmpty = false

  -- 8d. drow_g2 static map obstruction baseline (startObs=3) + Negative regression 5: wolf walks straight through active wall
  local sObs1 = { IsNull = function() return false end }
  local sObs2 = { IsNull = function() return false end }
  local sObs3 = { IsNull = function() return false end }
  mockStaticObs = { sObs1, sObs2, sObs3 }
  spawnedWolves = {}
  wallCleanedCount = 0
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 13.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=true"), "drow_g2 must pass when endObs <= startObs (3); logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "startObs=3 endObs=3"), "drow_g2 must log startObs=3 endObs=3; logs=" .. table.concat(logs, " | "))

  -- 8d-ii. Negative regression 5: mobile wolf walks straight through active wall -> ok=false (wallBlockedOk=false)
  mockWolfPassesWall = true
  spawnedWolves = {}
  wallCleanedCount = 0
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 13.0)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false"), "drow_g2 must fail when mobile wolf crosses active wall; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "wallBlockedOk=false"), "drow_g2 must log wallBlockedOk=false when wolf passes through; logs=" .. table.concat(logs, " | "))
  mockWolfPassesWall = false
  mockStaticObs = {}
  gustUnits = {}
  obsEnts = {}
  giftMod.walls = {}

  -- 8e. drow_full must fail when G3 slide never triggers, and pass when all 4 gifts + clean are observed
  mockDrowSlide = false
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_full")
  advanceTo(now + 10.0)
  assert(hasLine(logs, "CASE_DONE case=drow_full ok=false"), "drow_full must fail when G3 slide is absent; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "g3=false"), "drow_full must report g3=false when slide never activated")

  mockDrowSlide = true
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_full")
  advanceTo(now + 10.0)
  assert(hasLine(logs, "CASE_DONE case=drow_full ok=true"), "drow_full must pass when G1..G4 and clean succeed; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "g1=true g2=true g3=true g4=true"), "drow_full must confirm all 4 gifts; logs=" .. table.concat(logs, " | "))
  if team[0] then team[0].wcDrowSlideSession = nil end
  mockDrowSlide = false

  -- 8f. ogre_duo must wait for frost_push activeAttack to clear (> 1.5s) before ice_projectile, and fail if ice fails
  mockOgrePushBusyUntil = now + 0.6 + 3.3
  mockOgreIceOk = true
  mockOgrePushTime = nil
  mockOgreIceTime = nil
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "ogre_duo")
  advanceTo(now + 12.0)
  assert(hasLine(logs, "CASE_DONE case=ogre_duo ok=true"), "ogre_duo must wait for push finish and pass; logs=" .. table.concat(logs, " | "))
  assert(mockOgrePushTime and mockOgreIceTime and (mockOgreIceTime - mockOgrePushTime) >= 3.2, "ogre_duo must wait until frost_push finishes before ice_projectile")

  mockOgrePushBusyUntil = 0
  mockOgreIceOk = false
  logs = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "ogre_duo")
  advanceTo(now + 12.0)
  assert(hasLine(logs, "CASE_DONE case=ogre_duo ok=false"), "ogre_duo must fail when ice_projectile returns false; logs=" .. table.concat(logs, " | "))
  assert(hasLine(logs, "okIce=false"), "ogre_duo failure log must include okIce=false")
  mockOgreIceOk = true

  -- 8g. scheduleThink returning false must immediately restore host_timescale 1 and clear activeRun
  local origSetCtxThink = gameMode.SetContextThink
  gameMode.SetContextThink = function() error("simulated_think_failure") end
  logs = {}
  consoleCmds = {}
  Bridge.runScenario("drow_g2")
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false think_failed"), "throwing SetContextThink must emit think_failed; logs=" .. table.concat(logs, " | "))
  assert(hasLine(consoleCmds, "host_timescale 1"), "think_failed must restore host_timescale 1")
  assert(Bridge.getState().activeRun == nil, "think_failed must clear activeRun")

  gameMode.SetContextThink = nil
  logs = {}
  consoleCmds = {}
  Bridge.runScenario("et_spirits")
  assert(hasLine(logs, "CASE_DONE case=et_spirits ok=false think_failed"), "nil SetContextThink must emit think_failed; logs=" .. table.concat(logs, " | "))
  assert(hasLine(consoleCmds, "host_timescale 1"), "nil SetContextThink must restore host_timescale 1")
  assert(Bridge.getState().activeRun == nil, "nil SetContextThink must clear activeRun")
  gameMode.SetContextThink = origSetCtxThink
  fakeTT:execute(0, "encounter.clear", {})

  -- 8h. wc_cmd stop and wc_cmd gifts with team[0] == nil must NOT throw nil errors
  local savedHero = team[0]
  team[0] = nil
  local savedMod0 = gifts.mods[0]
  gifts.mods[0] = giftMod
  logs = {}
  local stopOk, stopErr = pcall(GameRules.WinterDevExec, 0, "-wc stop", { fromConsole = true })
  assert(stopOk, "wc_cmd stop with nil hero threw: " .. tostring(stopErr))
  local giftsOk, giftsErr = pcall(GameRules.WinterDevExec, 0, "-wc gifts", { fromConsole = true })
  assert(giftsOk, "wc_cmd gifts with nil hero threw: " .. tostring(giftsErr))
  local giftsOnOk, giftsOnErr = pcall(GameRules.WinterDevExec, 0, "-wc gifts on", { fromConsole = true })
  assert(giftsOnOk, "wc_cmd gifts on with nil hero threw: " .. tostring(giftsOnErr))
  gifts.mods[0] = nil
  local giftsNoModOk, giftsNoModErr = pcall(GameRules.WinterDevExec, 0, "-wc gifts", { fromConsole = true })
  assert(giftsNoModOk, "wc_cmd gifts with nil hero & nil mod threw: " .. tostring(giftsNoModErr))
  gifts.mods[0] = savedMod0
  team[0] = savedHero

  -- 8i. wc_probe safely guards EM.bosses.getBosses errors
  mockGetBossesThrow = true
  local probeOk, probeRes = pcall(Bridge.buildProbe, "safe_guard")
  mockGetBossesThrow = false
  assert(probeOk and type(probeRes) == "table" and probeRes.arena.activeBoss == nil, "buildProbe must guard throwing getBosses")

  assert(activeThinkCount() >= 0, "sanity")
 end)

 -- Restore globals and package.loaded
 _G.print = saved.print
 rawset(_G, "Convars", saved.Convars)
 rawset(_G, "SendToServerConsole", saved.SendToServerConsole)
 rawset(_G, "ExecuteOrderFromTable", saved.ExecuteOrderFromTable)
 rawset(_G, "GameRules", saved.GameRules)
 rawset(_G, "IsServer", saved.IsServer)
 rawset(_G, "IsInToolsMode", saved.IsInToolsMode)
 rawset(_G, "ListenToGameEvent", saved.ListenToGameEvent)
 rawset(_G, "Say", saved.Say)
 rawset(_G, "Vector", saved.Vector)
 rawset(_G, "GetGroundPosition", saved.GetGroundPosition)
 rawset(_G, "FindClearSpaceForUnit", saved.FindClearSpaceForUnit)
 rawset(_G, "DoUniqueString", saved.DoUniqueString)
 rawset(_G, "Entities", saved.Entities)
 rawset(_G, "PlayerResource", saved.PlayerResource)
 rawset(_G, "PrecacheUnitByNameAsync", saved.PrecacheUnitByNameAsync)
 rawset(_G, "UTIL_Remove", saved.UTIL_Remove)
 rawset(_G, "CreateUnitByName", saved.CreateUnitByName)
 rawset(_G, "ParticleManager", saved.ParticleManager)
 rawset(_G, "DOTA_TEAM_GOODGUYS", saved.DOTA_TEAM_GOODGUYS)
 rawset(_G, "DOTA_TEAM_BADGUYS", saved.DOTA_TEAM_BADGUYS)
 rawset(_G, "DOTA_GAMERULES_STATE_GAME_IN_PROGRESS", saved.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS)
 rawset(_G, "DOTA_GAMERULES_STATE_POST_GAME", saved.DOTA_GAMERULES_STATE_POST_GAME)
 rawset(_G, "DOTA_UNIT_ORDER_CAST_POSITION", saved.DOTA_UNIT_ORDER_CAST_POSITION)
 rawset(_G, "DOTA_UNIT_ORDER_MOVE_TO_POSITION", saved.DOTA_UNIT_ORDER_MOVE_TO_POSITION)
 for _, k in ipairs(loadedKeys) do package.loaded[k] = savedLoaded[k] end

 if not ok then error(err, 0) end

 -- 9. Verify boot isolation: simulate crash in autotest_bridge.init during full addon_game_mode Activate()
 -- Uses the full Mock Dota environment provided by smoke_mock_dota.lua (when LinkLuaModifier exists).
 if type(rawget(_G, "LinkLuaModifier")) == "function" and saved.GameRules and saved.GameRules.GetGameModeEntity then
  local bootLogs = {}
  local origPrint = _G.print
  local savedAgm = package.loaded["addon_game_mode"]
  local savedBr = package.loaded["winter.autotest_bridge"]
  local gm = saved.GameRules:GetGameModeEntity()
  local origSetCtx = gm.SetContextThink
  local dirRegistered = false
  local bootOk, bootErr = pcall(function()
   _G.print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    bootLogs[#bootLogs + 1] = table.concat(parts, "\t")
   end
   gm.SetContextThink = function(s, nm, fn, d)
    if nm == "winter_director" then dirRegistered = true end
    return origSetCtx(s, nm, fn, d)
   end
   package.loaded["winter.autotest_bridge"] = {
    init = function() error("simulated_bridge_crash") end,
   }
   package.loaded["addon_game_mode"] = nil
   require("addon_game_mode")
   assert(type(_G.Activate) == "function", "Activate missing")
   _G.Activate()
  end)
  gm.SetContextThink = origSetCtx
  _G.print = origPrint
  package.loaded["winter.autotest_bridge"] = savedBr
  package.loaded["addon_game_mode"] = savedAgm
  assert(bootOk, "addon_game_mode Activate() crashed on autotest_bridge error: " .. tostring(bootErr))
  assert(dirRegistered, "Activate() must still register winter_director when autotest_bridge fails")
  assert(hasLine(bootLogs, "[WC] ERROR autotest_bridge") and hasLine(bootLogs, "simulated_bridge_crash"), "Activate() must log isolated bridge error; got: " .. table.concat(bootLogs, " | "))
 end

 -- 10. Real unmocked Elder Titan + BossPhase + Manager + AutotestBridge integration test.
 -- Proves astral_spirits pattern actually spawns 8 real spirits on etState.spirits without mocking boss.cast_pattern,
 -- clears boss.activeAttack cleanly after castPoint, and rejects repeat casts while spirits are active without sticking.
 do
  local function makeEtVec(x, y, z)
   local v = { x = x or 0, y = y or 0, z = z or 0 }
   local mt = {
    __add = function(a, b) return makeEtVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
    __sub = function(a, b) return makeEtVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
    __mul = function(a, b)
     if type(a) == "number" then return makeEtVec(a * b.x, a * b.y, a * b.z) end
     if type(b) == "number" then return makeEtVec(a.x * b, a.y * b, a.z * b) end
     return makeEtVec(a.x * b.x, a.y * b.y, a.z * b.z)
    end,
    __div = function(a, s) return makeEtVec(a.x / s, a.y / s, a.z / s) end,
    __unm = function(a) return makeEtVec(-a.x, -a.y, -a.z) end,
    __index = {
     Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
     Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
     Normalized = function(s)
      local l = s:Length()
      if l < 1e-6 then return makeEtVec(0, 0, 0) end
      return makeEtVec(s.x / l, s.y / l, s.z / l)
     end,
     Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
    },
   }
   return setmetatable(v, mt)
  end

  local etTrackedG = {
   "print", "Vector", "class", "IsServer", "IsClient", "IsInToolsMode", "DoUniqueString",
   "LinkLuaModifier", "PrecacheUnitByNameSync", "PrecacheResource", "GetGroundPosition",
   "GetGroundHeight", "FindClearSpaceForUnit", "EmitSoundOnLocationWithCaster", "ScreenShake",
   "DoEntFireByInstanceHandle", "SpawnEntityFromTableSynchronous", "UTIL_Remove",
   "CreateUnitByName", "ApplyDamage", "GridNav", "Entities", "ParticleManager",
   "GameRules", "PlayerResource", "Convars", "SendToServerConsole",
   "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DOTA_TEAM_NEUTRALS",
   "DAMAGE_TYPE_PHYSICAL", "DAMAGE_TYPE_MAGICAL",
   "PATTACH_WORLDORIGIN", "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_OVERHEAD_FOLLOW",
   "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_HORIZONTAL", "LUA_MODIFIER_MOTION_VERTICAL",
   "MODIFIER_STATE_STUNNED", "MODIFIER_STATE_NO_UNIT_COLLISION",
   "MODIFIER_STATE_COMMAND_RESTRICTED", "MODIFIER_STATE_DISARMED",
   "MODIFIER_STATE_FLYING", "MODIFIER_STATE_ROOTED",
   "ACT_DOTA_RUN", "ACT_DOTA_DISABLED", "ACT_DOTA_CAST_ABILITY_1", "ACT_DOTA_CAST_ABILITY_5",
   "ACT_DOTA_ANCESTRAL_SPIRIT",
  }
  local etSavedG = {}
  for _, k in ipairs(etTrackedG) do etSavedG[k] = rawget(_G, k) end
  local etSavedLoaded = {}
  for k, v in pairs(package.loaded) do etSavedLoaded[k] = v end

  local etOk, etErr = pcall(function()
   for k in pairs(package.loaded) do
    if k:match("^winter%.") then package.loaded[k] = nil end
   end
   local etLogs = {}
   local etNow = 20.0
   local etUid = 0
   local etEntSeq = 0
   local etFxSeq = 0
   local etBrushes = {}
   local etUnitThinks = {}
   local etGmThinks = {}
   local etConvars = {}

   local function makeEtUnit(name, pos, teamNum, isHero, pid)
    etEntSeq = etEntSeq + 1
    local eid = etEntSeq
    local u = {
     _id = eid, _name = name, _pos = makeEtVec(pos.x, pos.y, pos.z or -128),
     _fwd = makeEtVec(0, 1, 0), _team = teamNum or 3, _isHero = isHero == true,
     _pid = pid or -1, _alive = true, _null = false, _hp = 2000, _maxHp = 2000,
     _mana = 500, _maxMana = 500, _mods = {}, _orders = {},
    }
    function u:entindex() return self._id end
    function u:GetUnitName() return self._name end
    function u:GetName() return self._name end
    function u:GetAbsOrigin() return makeEtVec(self._pos.x, self._pos.y, self._pos.z) end
    function u:SetAbsOrigin(p) self._pos = makeEtVec(p.x, p.y, p.z) end
    function u:GetForwardVector() return makeEtVec(self._fwd.x, self._fwd.y, self._fwd.z) end
    function u:SetForwardVector(v)
     local n = makeEtVec(v.x, v.y, 0):Normalized()
     if n:Length2D() > 0 then self._fwd = n end
    end
    function u:FaceTowards(p)
     local d = makeEtVec(p.x - self._pos.x, p.y - self._pos.y, 0)
     if d:Length2D() > 1 then self._fwd = d:Normalized() end
    end
    function u:GetTeamNumber() return self._team end
    function u:GetPlayerOwnerID() return self._pid end
    function u:IsHero() return self._isHero end
    function u:IsRealHero() return self._isHero end
    function u:IsNull() return self._null end
    function u:IsAlive() return self._alive and not self._null end
    function u:IsInvulnerable() return false end
    function u:IsOutOfGame() return false end
    function u:IsStunned() return false end
    function u:IsHexed() return false end
    function u:Interrupt() end
    function u:GetHealth() return self._hp end
    function u:GetMaxHealth() return self._maxHp end
    function u:GetMana() return self._mana end
    function u:GetMaxMana() return self._maxMana end
    function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
    function u:SetMana(v) self._mana = v end
    function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
    function u:GetAttackTarget() return nil end
    function u:ForceKill() self._alive = false; self._hp = 0 end
    function u:Stop() end
    function u:MoveToPosition() end
    function u:MoveToTargetToAttack() end
    function u:EmitSound() end
    function u:StopSound() end
    function u:RemoveHorizontalMotionController() end
    function u:StartGesture() end
    function u:StartGestureWithPlaybackRate() end
    function u:FadeGesture() end
    function u:GetAbilityCount() return 0 end
    function u:FindAllModifiers() return {} end
    function u:AddNewModifier(_, _, mname, kv)
     local mod = {
      _name = mname, _stacks = 0, _null = false, kv = kv,
      IsNull = function(s) return s._null end,
      GetName = function(s) return s._name end,
      GetStackCount = function(s) return s._stacks end,
      SetStackCount = function(s, v) s._stacks = v end,
      GetRemainingTime = function() return -1 end,
      Destroy = function(s) s._null = true; self._mods[mname] = nil end,
     }
     self._mods[mname] = mod
     return mod
    end
    function u:FindModifierByName(mname) return self._mods[mname] end
    function u:HasModifier(mname) return self._mods[mname] ~= nil end
    function u:RemoveModifierByName(mname) self._mods[mname] = nil end
    function u:SetContextThink(key, fn, delay)
     local k = tostring(self._id) .. ":" .. tostring(key)
     if fn == nil then etUnitThinks[k] = nil; return end
     etUnitThinks[k] = { fn = fn, nextAt = etNow + math.max(0, delay or 0) }
    end
    return u
   end

   local function advanceEt(dt, step)
    local inc = step or 0.03
    local target = etNow + dt
    while etNow + 1e-6 < target do
     etNow = math.min(target, etNow + inc)
     for k, rec in pairs(etUnitThinks) do
      if etUnitThinks[k] == rec and rec.nextAt and etNow >= rec.nextAt then
       rec.nextAt = nil
       local nd = rec.fn()
       if type(nd) == "number" and nd >= 0 and etUnitThinks[k] == rec then
        rec.nextAt = etNow + nd
       elseif etUnitThinks[k] == rec then
        etUnitThinks[k] = nil
       end
      end
     end
     for k, rec in pairs(etGmThinks) do
      if etGmThinks[k] == rec and rec.nextAt and etNow >= rec.nextAt then
       rec.nextAt = nil
       local nd = rec.fn()
       if type(nd) == "number" and nd >= 0 and etGmThinks[k] == rec then
        rec.nextAt = etNow + nd
       elseif etGmThinks[k] == rec then
        etGmThinks[k] = nil
       end
      end
     end
    end
   end

   _G.print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    etLogs[#etLogs + 1] = table.concat(parts, "\t")
   end
   rawset(_G, "Vector", makeEtVec)
   rawset(_G, "class", function(base) return base or {} end)
   rawset(_G, "IsServer", function() return true end)
   rawset(_G, "IsClient", function() return false end)
   rawset(_G, "IsInToolsMode", function() return true end)
   rawset(_G, "DoUniqueString", function(p) etUid = etUid + 1; return tostring(p or "u") .. "_" .. etUid end)
   rawset(_G, "LinkLuaModifier", function() end)
   rawset(_G, "PrecacheUnitByNameSync", function() end)
   rawset(_G, "PrecacheResource", function() end)
   rawset(_G, "GetGroundPosition", function(p) return makeEtVec(p.x, p.y, -128) end)
   rawset(_G, "GetGroundHeight", function() return -128 end)
   rawset(_G, "FindClearSpaceForUnit", function(u, p) if u and u.SetAbsOrigin then u:SetAbsOrigin(p) end end)
   rawset(_G, "EmitSoundOnLocationWithCaster", function() end)
   rawset(_G, "ScreenShake", function() end)
   rawset(_G, "DoEntFireByInstanceHandle", function(ent, cmd)
    if ent and cmd == "Disable" then ent._hidden = true end
    if ent and cmd == "Enable" then ent._hidden = false end
   end)
   rawset(_G, "SpawnEntityFromTableSynchronous", function(_, kv)
    return makeEtUnit("prop", kv and kv.origin or makeEtVec(0, 0, -128), 3, false, -1)
   end)
   rawset(_G, "UTIL_Remove", function(u) if u then u._null = true; u._alive = false end end)
   rawset(_G, "CreateUnitByName", function(nm, pos, _, _, _, tm)
    return makeEtUnit(nm, pos, tm or 3, false, -1)
   end)
   rawset(_G, "ApplyDamage", function(spec) return spec and spec.damage or 0 end)
   rawset(_G, "GridNav", { IsTraversable = function() return true end, IsBlocked = function() return false end, CanFindPath = function() return true end })
   rawset(_G, "Entities", {
    FindByName = function(_, nm)
     for _, b in ipairs(etBrushes) do if b:GetName() == nm then return b end end
     return nil
    end,
    FindAllByClassname = function(_, cls)
     if cls == "func_brush" then return etBrushes end
     return {}
    end,
   })
   rawset(_G, "ParticleManager", {
    CreateParticle = function() etFxSeq = etFxSeq + 1; return etFxSeq end,
    SetParticleControl = function() end,
    SetParticleControlEnt = function() end,
    SetParticleControlForward = function() end,
    DestroyParticle = function() end,
    ReleaseParticleIndex = function() end,
   })
   rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
   rawset(_G, "DOTA_TEAM_BADGUYS", 3)
   rawset(_G, "DOTA_TEAM_NEUTRALS", 4)
   rawset(_G, "DAMAGE_TYPE_PHYSICAL", 1)
   rawset(_G, "DAMAGE_TYPE_MAGICAL", 2)
   rawset(_G, "PATTACH_WORLDORIGIN", 0)
   rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
   rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 2)
   rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
   rawset(_G, "LUA_MODIFIER_MOTION_HORIZONTAL", 1)
   rawset(_G, "LUA_MODIFIER_MOTION_VERTICAL", 2)
   rawset(_G, "MODIFIER_STATE_STUNNED", 1)
   rawset(_G, "MODIFIER_STATE_NO_UNIT_COLLISION", 2)
   rawset(_G, "MODIFIER_STATE_COMMAND_RESTRICTED", 3)
   rawset(_G, "MODIFIER_STATE_DISARMED", 4)
   rawset(_G, "MODIFIER_STATE_FLYING", 5)
   rawset(_G, "MODIFIER_STATE_ROOTED", 6)
   rawset(_G, "ACT_DOTA_RUN", 1502)
   rawset(_G, "ACT_DOTA_DISABLED", 1507)
   rawset(_G, "ACT_DOTA_CAST_ABILITY_1", 1510)
   rawset(_G, "ACT_DOTA_CAST_ABILITY_5", 1514)
   rawset(_G, "ACT_DOTA_ANCESTRAL_SPIRIT", 1520)
   rawset(_G, "SendToServerConsole", function() end)
   rawset(_G, "Convars", {
    RegisterCommand = function() end,
    RegisterConvar = function(_, nm, def) etConvars[nm] = def end,
    GetStr = function(_, nm) return etConvars[nm] or "" end,
   })

   local etGm = {
    SetContextThink = function(_, nm, fn, delay)
     etGmThinks[nm] = { fn = fn, nextAt = etNow + math.max(0, delay or 0) }
    end,
   }
   local etHero = makeEtUnit("npc_dota_hero_sven", makeEtVec(0, -480, -128), 2, true, 0)
   local etTeam = { [0] = etHero }
   local etArena = { center = makeEtVec(0, 0, -128), foes = {} }
   etArena.clear = function() etArena.foes = {} end
   local etRunMod = {
    new = function() return { phase = "test_idle", round = 1, lives = { [0] = 3 } } end,
    hearts = function() return 3 end,
   }
   rawset(_G, "PlayerResource", {
    GetPlayerCountForTeam = function() return 1 end,
    GetSelectedHeroEntity = function() return etTeam[0] end,
   })
   rawset(_G, "GameRules", {
    GetGameTime = function() return etNow end,
    IsGamePaused = function() return false end,
    GetGameModeEntity = function() return etGm end,
    State_Get = function() return 7 end,
   })

   -- Build 8x8 Hammer brush grid for inner_3840
   for gx = 0, 7 do
    for gy = 0, 7 do
     local pos = makeEtVec((gx - 3.5) * 480, (gy - 3.5) * 480, -168)
     local b = { _name = "et_tile_" .. gx .. "_" .. gy, _pos = pos, _null = false, _hidden = false }
     function b:IsNull() return self._null end
     function b:GetName() return self._name end
     function b:GetAbsOrigin() return makeEtVec(self._pos.x, self._pos.y, self._pos.z) end
     function b:SetAbsOrigin(p) self._pos = makeEtVec(p.x, p.y, p.z) end
     function b:SetAbsAngles() end
     function b:SetRenderColor() end
     etBrushes[#etBrushes + 1] = b
    end
   end

   local ArenaCfg = require("winter.arena_cfg")
   ArenaCfg.ACTIVE_PROFILE = "inner_3840"
   local Manager = require("winter.encounters.manager")
   local ET = require("winter.bosses.elder_titan")
   local mgr = Manager.new({ timeFn = function() return etNow end })
   mgr:bind({ arena = etArena, run = etRunMod, runState = etRunMod.new(), team = etTeam })
   ET.init()

   local realTT = {
    rules = { timescale = 1.0 },
    execute = function(_, _, actionId, params)
     if actionId == "boss.start" then
      local started = mgr:start(params.bossId, 2, etNow)
      return started ~= nil and started ~= false, "started=" .. tostring(started ~= nil and started ~= false)
     elseif actionId == "boss.cast_pattern" then
      local b = mgr.bosses:getBoss(params.bossId)
      if not b then return false, "unknown_boss" end
      if b.activeAttack then return false, "busy_active_attack" end
      local world = mgr:getWorldSnapshot(true)
      return mgr.bosses:executeAttack(b.id, params.patternId, { forced = true, target = etHero }, world)
     elseif actionId == "encounter.clear" then
      mgr:abort("autotest_clear")
      return true, "cleared"
     end
     return false, "unknown:" .. tostring(actionId)
    end,
   }
   _G.GameRules.WinterTestTools = realTT
   _G.GameRules.WinterEncounters = mgr

   local EtBridge = require("winter.autotest_bridge").init({
    runState = etRunMod.new(), team = etTeam, arena = etArena,
    encounters = mgr, testTools = realTT,
   })

   -- Run real et_spirits scenario end-to-end (zero mocking of boss.cast_pattern!)
   local okStartScenario = EtBridge.runScenario("et_spirits")
   assert(okStartScenario == true, "real et_spirits scenario failed to start")
   advanceEt(0.65)
   local etSt = mgr.active and mgr.active.etState
   local bState = mgr.bosses:getBoss("elder_titan")
   assert(etSt and #etSt.spirits == 8, "real astral_spirits pattern must spawn 8 spirits, got " .. tostring(etSt and #etSt.spirits) .. "; logs=" .. table.concat(etLogs, " | "))
   assert(bState and bState.activeAttack and bState.activeAttack.id == "astral_spirits", "activeAttack should be astral_spirits during cast lock")

   -- After castPoint (0.4s), frame(st) must finish astral_spirits so activeAttack never sticks forever
   advanceEt(0.55)
   assert(bState.activeAttack == nil, "elder_titan activeAttack stuck after castPoint expiry")

   -- Rejected repeat cast while spirits are active must return false and leave activeAttack nil
   local repOk, repErr = mgr.bosses:executeAttack("elder_titan", "astral_spirits", { forced = true, target = etHero }, mgr:getWorldSnapshot(true))
   assert(repOk == false and tostring(repErr):find("astral_spirits_unavailable"), "repeat astral_spirits cast must fail honestly; got " .. tostring(repOk) .. "/" .. tostring(repErr))
   assert(bState.activeAttack == nil, "rejected astral_spirits cast must not leave activeAttack stuck")

   -- Finish full scenario cleanly
   advanceEt(7.0)
   assert(hasLine(etLogs, "CASE_DONE case=et_spirits ok=true"), "real et_spirits must finish ok=true; logs=" .. table.concat(etLogs, " | "))
   assert(hasLine(etLogs, "spirits=8"), "real et_spirits must report spirits=8")
   assert(hasLine(etLogs, "echoStompWindup=2.4"), "real et_spirits must report echoStompWindup=2.4")
   assert(hasLine(etLogs, "clean=true"), "real et_spirits must report clean=true")
   assert(mgr.active == nil, "real et_spirits must clean up active encounter")

   -- Verify aborting during active 0.4s cast lock clears activeAttack cleanly
   mgr:start("boss_elder_titan", 2, etNow)
   local b2 = mgr.bosses:getBoss("elder_titan")
   local ok2 = mgr.bosses:executeAttack("elder_titan", "astral_spirits", { forced = true, target = etHero }, mgr:getWorldSnapshot(true))
   assert(ok2 == true and b2.activeAttack and b2.activeAttack.id == "astral_spirits")
   mgr:abort("abort_during_cast_lock")
   assert(b2.activeAttack == nil, "abort during astral_spirits cast lock must clear activeAttack")
  end)

  for k in pairs(package.loaded) do
   if etSavedLoaded[k] == nil then package.loaded[k] = nil end
  end
  for k, v in pairs(etSavedLoaded) do package.loaded[k] = v end
  for _, k in ipairs(etTrackedG) do rawset(_G, k, etSavedG[k]) end
  if not etOk then error("real ET integration failed: " .. tostring(etErr), 0) end
 end

 return true
end

M.run = run

if arg and arg[0] and arg[0]:find("check_autotest_bridge%.lua$") then
 run()
 print("check_autotest_bridge: PASS")
end

return M
