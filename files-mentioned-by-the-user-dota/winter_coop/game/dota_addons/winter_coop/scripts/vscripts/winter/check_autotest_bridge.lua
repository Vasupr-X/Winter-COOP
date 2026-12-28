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
  DOTA_TEAM_GOODGUYS = rawget(_G, "DOTA_TEAM_GOODGUYS"),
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
  _G.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS = 7
  _G.DOTA_GAMERULES_STATE_POST_GAME = 8
  _G.DOTA_UNIT_ORDER_CAST_POSITION = 5
  _G.DOTA_UNIT_ORDER_MOVE_TO_POSITION = 1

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
  _G.Entities = {
   FindAllByName = function(_, name)
    if name == "npc_wc_gust_ice" then return gustUnits end
    return {}
   end,
   FindAllByClassname = function(_, cls)
    if cls == "point_simple_obstruction" then return obsEnts end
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
  local arena = {
   center = makeVec(0, 0, 0),
   foes = {},
   clear = function() arena.foes = {} end,
  }
  local giftMod = { kind = "drow_ranger", on = { 1, 0, 0, 0 }, limit = 4, walls = {}, snowUnits = {}, marks = {} }
  local gifts = {
   mods = { [0] = giftMod },
   sync = function() end,
   attach = function(h) giftMod.kind = h:GetUnitName():sub(15); return giftMod end,
   applyLoadout = function() end,
  }
  local runMod = { up = function() end, trials = { { title = "Wolf" } } }
  local hall = { open = true, gates = {}, blocks = {}, spawn = function() end }

  _G.PlayerResource = {
   GetPlayerCountForTeam = function() return 1 end,
   GetSelectedHeroEntity = function() return team[0] end,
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
   end,
  }

  local activeEnc = nil
  local etState = nil
  local ogreCtx = nil
  local bosses = {}
  local encMgr = {
   registry = {
    get = function(id)
     if id == "wolf" or id == "ghost" or id == "boss_elder_titan" or id == "ogre_duo" then
      return { id = id, title = id, kind = id:find("^boss_") or id == "ogre_duo" and "boss" or "normal" }
     end
     return nil
    end,
   },
   getState = function() return activeEnc end,
   bosses = {
    getBosses = function() return bosses end,
    getBoss = function(_, id)
     for _, b in ipairs(bosses) do if b.id == id then return b end end
     return nil
    end,
   },
  }

  local ttCalls = {}
  local fakeTT = {
   rules = { timescale = 1.0 },
   spawnedUnits = {},
   _trackSpawnedUnit = function(s, u) s.spawnedUnits[#s.spawnedUnits + 1] = u end,
   execute = function(_, pid, actionId, params)
    ttCalls[#ttCalls + 1] = { pid = pid, actionId = actionId, params = params or {} }
    if actionId == "hero.select" then
     team[0] = makeMockHero(params.hero)
     giftMod.kind = params.hero
     return true, "Hero: " .. tostring(params.hero)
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
     if params.bossId == "elder_titan" and params.patternId == "astral_spirits" and etState then
      etState.spirits = { { role = "pursuer", state = "seek", pos = makeVec(100, 100, 0) } }
     end
     return true, "Cast " .. tostring(params.patternId)
    elseif actionId == "ogre.force_mage_push" then
     return true, "Frost push"
    elseif actionId == "encounter.start" then
     activeEnc = { id = params.encounterId, active = true, kind = "normal" }
     arena.foes = { { _alive = true, wc = "wolf", IsNull = function() return false end, IsAlive = function() return true end } }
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

  -- Simulate Drow G2 wall spawn & natural expiry when ExecuteOrderFromTable casts Gust!
  local wallShouldLeak = false
  _G.ExecuteOrderFromTable = function(ord)
   ordersIssued[#ordersIssued + 1] = ord
   if ord.OrderType == _G.DOTA_UNIT_ORDER_CAST_POSITION then
    local wallObj = {
     active = true,
     cleaned = false,
     models = { { IsNull = function(s) return s._null end, _null = false } },
     blocks = { { IsNull = function(s) return s._null end, _null = false } },
     fx = { 901 },
    }
    -- Spawn after 0.25s, expire naturally at +4.4s (matching real Gust Ice Shards timing!)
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
      end
      return nil
     end, 4.15)
     return nil
    end, 0.25)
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

  -- 6. Verify wc_autotest drow_g2 runs all 4 steps, timescale 0.25 -> 1, SHOTs, CASE_DONE ok=true
  logs = {}
  consoleCmds = {}
  ordersIssued = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  assert(hasLine(consoleCmds, "sv_cheats 1"), "drow_g2 must set sv_cheats 1")
  assert(hasLine(consoleCmds, "host_timescale 0.25"), "drow_g2 must set host_timescale 0.25")
  advanceTo(now + 6.5)
  assert(hasLine(logs, "step=01_precast"), "drow_g2 missing 01_precast")
  assert(hasLine(logs, "step=02_wall_active"), "drow_g2 missing 02_wall_active")
  assert(hasLine(logs, "step=03_blocked_path"), "drow_g2 missing 03_blocked_path")
  assert(hasLine(logs, "step=04_cleanup"), "drow_g2 missing 04_cleanup")
  assert(countLines(logs, "[WC][AUTOTEST] SHOT case=drow_g2") == 4, "drow_g2 must emit 4 SHOT markers")
  assert(countLines(consoleCmds, "jpeg") == 4, "drow_g2 must send jpeg 4 times")
  assert(hasLine(consoleCmds, "host_timescale 1"), "drow_g2 must restore host_timescale 1")
  assert(hasLine(logs, "[WC][AUTOTEST] CASE_DONE case=drow_g2 ok=true"), "drow_g2 must finish ok=true; logs=" .. table.concat(logs, " | "))
  assert(Bridge.getState().activeRun == nil, "drow_g2 must clear activeRun")

  -- 6b. Verify drow_g2 honestly reports ok=false when wall leaks
  wallShouldLeak = true
  logs = {}
  consoleCmds = {}
  registeredCmds.wc_autotest.fn("wc_autotest", "drow_g2")
  advanceTo(now + 6.5)
  assert(hasLine(logs, "CASE_DONE case=drow_g2 ok=false"), "drow_g2 must report ok=false when wall leaks")
  assert(hasLine(consoleCmds, "host_timescale 1"), "drow_g2 must still restore host_timescale 1 on failure")
  wallShouldLeak = false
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
   registeredCmds.wc_autotest.fn("wc_autotest", spec.case, spec.extra)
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
 rawset(_G, "DOTA_TEAM_GOODGUYS", saved.DOTA_TEAM_GOODGUYS)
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

 return true
end

M.run = run

if arg and arg[0] and arg[0]:find("check_autotest_bridge%.lua$") then
 run()
 print("check_autotest_bridge: PASS")
end

return M
