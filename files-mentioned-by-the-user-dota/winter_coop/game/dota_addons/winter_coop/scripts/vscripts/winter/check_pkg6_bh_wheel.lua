-- Standalone Lua 5.1/LuaJIT behavioral + static contract test suite for Package 6 Track 6B-3:
-- Bounty Hunter Jinada 3-Sector Poison Wheel on Hold W:
--   1. Server wc_bh_wheel_state listener + second.lua SetExecuteOrderFilter suppression
--      (blocks CAST_TARGET / CAST_NO_TARGET / CAST_TOGGLE_AUTO on bounty_hunter_jinada while open;
--       never blocks other abilities, move orders, or attack orders)
--   2. Immediate re-enable on { open = 0 }, keepalive extension, and 5.0s fail-open safety timeout
--   3. Guard rejections: non-BH, Gift 2 OFF, paused game, nil/invalid payloads, death/cleanup/reset/toggle-off
--   4. Server winter_mix 0.03s throttle + 3-slot FIFO queue (rapid +0.04s flicks, duplicate repeats,
--      4th-flick eviction, < 0.03s spam drop, modifier_wc_poison stack math unchanged, hudData sync)
--   5. Static contract audit of winter.js, winter.xml, winter.css (50px neutral radius, 0.15s hold,
--      wc_bh_wheel_state, Alt/Ctrl/Shift/Pause guards, dynamic slot-1 keybind lookup, balanced syntax,
--      unique XML IDs, zero broken BH selectors, zero leftover #WinterMix, UNVERIFIED_L3 notes)
-- Exposes: return { run = function() ... end } and supports direct CLI execution.

local function findRepoRoot()
 local src = debug.getinfo(1, "S").source or ""
 local dir = src:match("^@?(.*)[/\\][^/\\]+$") or "."
 local root = dir:gsub("[/\\]files%-mentioned%-by%-the%-user%-dota[/\\]winter_coop[/\\]game[/\\]dota_addons[/\\]winter_coop[/\\]scripts[/\\]vscripts[/\\]winter$", "")
 if root ~= dir and root ~= "" then return root end
 return "."
end

local function readFile(path)
 local fh = assert(io.open(path, "rb"), "Missing file: " .. path)
 local data = fh:read("*a")
 fh:close()
 return data
end

local function checkJsBalanced(src)
 local i, n = 1, #src
 local stack = {}
 local pairsMap = { ["{"] = "}", ["("] = ")", ["["] = "]" }
 local closeMap = { ["}"] = "{", [")"] = "(", ["]"] = "[" }
 local line = 1
 while i <= n do
  local c = src:sub(i, i)
  local c2 = src:sub(i, i + 1)
  if c == "\n" then
   line = line + 1
   i = i + 1
  elseif c2 == "//" then
   local nl = src:find("\n", i + 2, true)
   i = nl and nl or (n + 1)
  elseif c2 == "/*" then
   local endC = src:find("*/", i + 2, true)
   assert(endC, "Unclosed block comment in winter.js at line " .. line)
   for _ in src:sub(i, endC + 1):gmatch("\n") do line = line + 1 end
   i = endC + 2
  elseif c == '"' or c == "'" then
   local q = c
   local j = i + 1
   while j <= n do
    local ch = src:sub(j, j)
    if ch == "\\" then
     if src:sub(j + 1, j + 1) == "\n" then line = line + 1 end
     j = j + 2
    elseif ch == q then
     break
    else
     if ch == "\n" then line = line + 1 end
     j = j + 1
    end
   end
   assert(j <= n, "Unclosed string literal in winter.js at line " .. line)
   i = j + 1
  elseif pairsMap[c] then
   stack[#stack + 1] = { ch = c, line = line }
   i = i + 1
  elseif closeMap[c] then
   local top = stack[#stack]
   assert(top and top.ch == closeMap[c], "Unmatched '" .. c .. "' in winter.js at line " .. line)
   stack[#stack] = nil
   i = i + 1
  else
   i = i + 1
  end
 end
 assert(#stack == 0, "Unclosed '" .. (stack[#stack] and stack[#stack].ch or "?") .. "' in winter.js at line " .. (stack[#stack] and stack[#stack].line or 0))
end

local function checkCssBalanced(src)
 local i, n = 1, #src
 local depth = 0
 local line = 1
 while i <= n do
  local c = src:sub(i, i)
  local c2 = src:sub(i, i + 1)
  if c == "\n" then
   line = line + 1
   i = i + 1
  elseif c2 == "/*" then
   local endC = src:find("*/", i + 2, true)
   assert(endC, "Unclosed CSS comment at line " .. line)
   for _ in src:sub(i, endC + 1):gmatch("\n") do line = line + 1 end
   i = endC + 2
  elseif c == '"' or c == "'" then
   local q = c
   local j = i + 1
   while j <= n do
    local ch = src:sub(j, j)
    if ch == "\\" then j = j + 2
    elseif ch == q then break
    else j = j + 1 end
   end
   assert(j <= n, "Unclosed CSS string at line " .. line)
   i = j + 1
  elseif c == "{" then
   depth = depth + 1
   i = i + 1
  elseif c == "}" then
   depth = depth - 1
   assert(depth >= 0, "Unmatched '}' in winter.css at line " .. line)
   i = i + 1
  else
   i = i + 1
  end
 end
 assert(depth == 0, "Unclosed '{' in winter.css (remaining depth " .. depth .. ")")
end

local function checkXmlBalancedAndIds(src)
 local stripped = src:gsub("<!%-%-.-%-%->", "")
 local ids = {}
 local stack = {}
 local pos = 1
 while true do
  local s, e, closing, tag, rest, selfClose = stripped:find("<(/?)([%w_:-]+)([^>]-)(/?)>", pos)
  if not s then break end
  if closing == "/" then
   local top = stack[#stack]
   assert(top == tag, "Mismatched XML closing tag </" .. tag .. "> (expected </" .. tostring(top) .. ">)")
   stack[#stack] = nil
  else
   for id in rest:gmatch('id="([^"]+)"') do
    assert(not ids[id], "Duplicate XML id: " .. id)
    ids[id] = true
   end
   if selfClose ~= "/" then
    stack[#stack + 1] = tag
   end
  end
  pos = e + 1
 end
 assert(#stack == 0, "Unclosed XML tag: <" .. tostring(stack[#stack]) .. ">")
 return ids
end

local function runSuite()
 local now = 100.0
 local isPaused = false
 local isSrv = true
 local listeners = {}
 local orderFilter = nil
 local entMap = {}
 local nextEnt = 1
 local uniqueSeq = 0

 local function makeAbility(name, level)
  local idx = nextEnt
  nextEnt = nextEnt + 1
  local ab = {
   _idx = idx,
   _name = name,
   _level = level or 1,
   _null = false,
   _hidden = false,
   _activated = true,
  }
  function ab:entindex() return self._idx end
  function ab:IsNull() return self._null end
  function ab:GetAbilityName() return self._name end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(l) self._level = l end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(h) self._hidden = h end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(a) self._activated = a end
  function ab:GetBehaviorInt() return 0 end
  function ab:GetCooldownTimeRemaining() return 0 end
  function ab:IsCooldownReady() return true end
  function ab:GetManaCost() return 0 end
  function ab:GetSpecialValueFor() return 0 end
  entMap[idx] = ab
  return ab
 end

 local function makeHero(kind, pid)
  local idx = nextEnt
  nextEnt = nextEnt + 1
  local h = {
   _idx = idx,
   _name = "npc_dota_hero_" .. kind,
   _pid = pid,
   _alive = true,
   _null = false,
   _mods = {},
   _abilities = {},
   _hp = 800,
   _maxHp = 800,
   _mp = 400,
   _maxMp = 400,
  }
  function h:entindex() return self._idx end
  function h:IsNull() return self._null end
  function h:IsAlive() return self._alive end
  function h:GetUnitName() return self._name end
  function h:GetPlayerOwnerID() return self._pid end
  function h:GetTeamNumber() return 2 end
  function h:GetHealth() return self._hp end
  function h:GetMaxHealth() return self._maxHp end
  function h:GetMana() return self._mp end
  function h:GetMaxMana() return self._maxMp end
  function h:GetLevel() return 10 end
  function h:HasScepter() return false end
  function h:HasModifier(n) return self._mods[n] ~= nil end
  function h:FindModifierByName(n) return self._mods[n] end
  function h:FindAbilityByName(n) return self._abilities[n] end
  function h:AddAbility(n)
   local a = makeAbility(n, 0)
   self._abilities[n] = a
   return a
  end
  function h:GetAbilityByIndex() return nil end
  function h:GetItemInSlot() return nil end
  function h:RemoveModifierByName(n) self._mods[n] = nil end
  function h:AddNewModifier(_, _, n)
   local m = {
    _name = n,
    _parent = self,
    _stacks = 0,
    IsNull = function() return false end,
    GetParent = function() return self end,
    SetStackCount = function(s, v) s._stacks = v end,
    GetStackCount = function(s) return s._stacks end,
    SetHasCustomTransmitterData = function() end,
    StartIntervalThink = function() end,
    SendBuffRefreshToClients = function() end,
   }
   local cls = _G[n]
   if type(cls) == "table" then setmetatable(m, { __index = cls }) end
   self._mods[n] = m
   if m.OnCreated then m:OnCreated() end
   return m
  end
  entMap[idx] = h
  return h
 end

 rawset(_G, "IsServer", function() return isSrv end)
 rawset(_G, "IsClient", function() return not isSrv end)
 rawset(_G, "class", function(base)
  local c = base or {}
  c.__index = c
  setmetatable(c, { __call = function(cls) return setmetatable({}, cls) end })
  return c
 end)
 rawset(_G, "Vector", function(x, y, z) return { x = x or 0, y = y or 0, z = z or 0 } end)
 rawset(_G, "DoUniqueString", function(p) uniqueSeq = uniqueSeq + 1; return tostring(p or "u") .. "_" .. uniqueSeq end)
 rawset(_G, "LinkLuaModifier", function() end)
 rawset(_G, "EntIndexToHScript", function(idx) return entMap[idx] end)
 rawset(_G, "DOTA_UNIT_ORDER_MOVE_TO_POSITION", 1)
 rawset(_G, "DOTA_UNIT_ORDER_ATTACK_TARGET", 4)
 rawset(_G, "DOTA_UNIT_ORDER_CAST_TARGET", 5)
 rawset(_G, "DOTA_UNIT_ORDER_CAST_NO_TARGET", 8)
 rawset(_G, "DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO", 20)
 rawset(_G, "DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION", 30)
 rawset(_G, "DOTA_ABILITY_BEHAVIOR_TOGGLE", 512)
 rawset(_G, "DOTA_ABILITY_BEHAVIOR_PASSIVE", 2)
 rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 10)
 rawset(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", 11)
 rawset(_G, "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT", 12)
 rawset(_G, "MODIFIER_PROPERTY_MODEL_SCALE", 13)
 rawset(_G, "MODIFIER_EVENT_ON_SPENT_MANA", 20)
 rawset(_G, "MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT", 21)
 rawset(_G, "MODIFIER_EVENT_ON_ATTACK", 22)
 rawset(_G, "MODIFIER_EVENT_ON_ATTACK_FAIL", 23)
 rawset(_G, "MODIFIER_PROPERTY_PROJECTILE_NAME", 24)
 rawset(_G, "MODIFIER_PROPERTY_MIN_HEALTH", 25)
 rawset(_G, "MODIFIER_EVENT_ON_TAKEDAMAGE", 26)
 rawset(_G, "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE", 27)
 rawset(_G, "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS", 28)
 rawset(_G, "MODIFIER_EVENT_ON_ATTACK_LANDED", 29)
 rawset(_G, "MODIFIER_EVENT_ON_ATTACK_START", 30)
 rawset(_G, "MODIFIER_EVENT_ON_ABILITY_EXECUTED", 31)
 rawset(_G, "MODIFIER_EVENT_ON_DEATH", 32)
 rawset(_G, "MODIFIER_PROPERTY_STATS_INTELLECT_BONUS", 33)
 rawset(_G, "MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE", 34)
 rawset(_G, "MODIFIER_STATE_DISARMED", 40)
 rawset(_G, "MODIFIER_STATE_SILENCED", 41)
 rawset(_G, "MODIFIER_STATE_NO_UNIT_COLLISION", 42)
 rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
 rawset(_G, "PATTACH_WORLDORIGIN", 2)
 rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 3)
 rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)

 local sentEvents = {}
 rawset(_G, "CustomGameEventManager", {
  RegisterListener = function(_, name, fn) listeners[name] = fn end,
  Send_ServerToPlayer = function(_, player, name, payload)
   sentEvents[#sentEvents + 1] = { player = player, name = name, payload = payload }
  end,
 })
 rawset(_G, "PlayerResource", {
  GetPlayer = function(_, pid) return { pid = pid } end,
 })
 rawset(_G, "GameRules", {
  GetGameTime = function() return now end,
  IsGamePaused = function() return isPaused end,
  GetGameModeEntity = function()
   return { SetContextThink = function() end }
  end,
 })

 local mockMode = {
  SetExecuteOrderFilter = function(_, fn) orderFilter = fn end,
 }

 -- Minimal stubs strictly for unrelated subsystems required by gifts.lua / second.lua.
 -- Real modules tested: winter.hunter, winter.second, winter.gifts.
 local noop = function() end
 package.loaded["winter.pack_common"] = {
  fx = {},
  models = {},
  log = noop,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  now = function() return now end,
  remove = noop,
  all = function() return {} end,
 }
 package.loaded["winter.third_cfg"] = {
  discountCap = 25, discountStep = 5, resetDiscount = true,
  maxSpeed = 30, speedPer = 1, minSize = 0.7, shrinkPer = 0.01,
  mark = 30, pocketRange = 500, shadow = 5,
 }
 package.loaded["winter.mode_cfg"] = {
  current = "test",
  defaultFlags = function() return { 1, 1, 0, 0 } end,
  cfg = function() return { allowToggleAnytime = true, startLevel = 1 } end,
  isTest = function() return true end,
  maxGifts = function() return 2 end,
 }
 package.loaded["winter.roster"] = {
  modules = {},
  call = function() return nil end,
  bossOrder = function() return false end,
  steer = function() return false end,
  game = { phase = "lobby" },
 }
 package.loaded["winter.pack"] = {
  sync = noop, attack = noop, landed = noop, tick = noop,
 }
 package.loaded["winter.trace"] = {
  event = noop, gifts = noop, note = noop,
 }
 package.loaded["winter.common_gifts"] = {
  playerState = {},
  spent = function() return false end,
 }
 package.loaded["winter.ui_sync"] = {
  syncPlayerHud = noop,
 }
 package.loaded["winter.snowflakes"] = {
  onGiftAcquired = noop,
 }
 package.loaded["winter.wardrobe"] = {
  equip = noop, hide = noop,
 }
 package.loaded["winter.second_cfg"] = {
  pudge = { regen = 0, slots = 4, digest = 35 },
  lich = { ice = 5, regen = 5 },
  partners = { heroes = { "a", "b", "c", "d" } },
 }
 package.loaded["winter.second_pudge"] = { tick = noop, empty = noop, cleanup = noop }
 package.loaded["winter.second_lycan"] = {
  own = function() return true end,
  wolf = function() return false end,
  onAttackOrder = noop,
  save = noop,
  onAttackLanded = noop,
  onHowl = noop,
  tick = noop,
  activate = noop,
  isAutoPounceEnabled = function() return true end,
  cleanup = noop,
 }
 package.loaded["winter.second_lich"] = { finish = noop }
 package.loaded["winter.second_drow"] = { bonus = function() return 0 end, mode = noop, tick = noop }
 package.loaded["winter.partners"] = { precache = noop }

 -- Clear target modules so we load fresh copies from the worktree.
 package.loaded["winter.hunter"] = nil
 package.loaded["winter.third"] = nil
 package.loaded["winter.second"] = nil
 package.loaded["winter.gifts"] = nil

 local B = require("winter.hunter")
 package.loaded["winter.third"] = {
  B = B,
  J = { tick = noop, cleanup = noop },
  swap = noop,
  sync = noop,
  status = function(m) return m.kind == "bounty_hunter" and B.status(m) or "" end,
 }
 local Second = require("winter.second")
 local Gifts = require("winter.gifts")

 Second.init(mockMode)
 assert(type(orderFilter) == "function", "Second.init must register SetExecuteOrderFilter")

 local state = { phase = "lobby" }
 local bh = makeHero("bounty_hunter", 0)
 local abJinada = makeAbility("bounty_hunter_jinada", 4)
 local abToss = makeAbility("bounty_hunter_shuriken_toss", 4)
 local abWalk = makeAbility("bounty_hunter_wind_walk", 4)
 bh._abilities["bounty_hunter_jinada"] = abJinada
 bh._abilities["bounty_hunter_shuriken_toss"] = abToss
 bh._abilities["bounty_hunter_wind_walk"] = abWalk

 local jug = makeHero("juggernaut", 1)
 local team = { [0] = bh, [1] = jug }
 Gifts.init(state, team)

 local mixFn = assert(listeners["winter_mix"], "gifts.lua must register winter_mix listener")
 local wheelFn = assert(listeners["wc_bh_wheel_state"], "gifts.lua must register wc_bh_wheel_state listener")

 local mBh = Gifts.attach(bh, false)
 mBh.on = { 1, 1, 0, 0 }
 Gifts.mods[0] = mBh

 local mJug = Gifts.attach(jug, false)
 mJug.on = { 1, 1, 0, 0 }
 Gifts.mods[1] = mJug

 local function castOrder(pid, orderType, ability)
  return orderFilter(nil, {
   issuer_player_id_const = pid,
   order_type = orderType,
   entindex_ability = ability and ability:entindex() or -1,
   entindex_target = -1,
   units = { [0] = bh:entindex() },
  })
 end

 -- 1. Open wheel -> suppresses Jinada CAST_TARGET / CAST_NO_TARGET / CAST_TOGGLE_AUTO only.
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TARGET, abJinada) == true, "Jinada allowed when wheel closed")
 wheelFn(nil, { PlayerID = 0, open = 1 })
 assert(mBh.bhWheelOpen == true, "wc_bh_wheel_state open=1 must set m.bhWheelOpen=true")
 assert(math.abs(mBh.bhWheelUntil - (now + 5.0)) < 1e-6, "wc_bh_wheel_state must set 5.0s fail-open deadline")

 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TARGET, abJinada) == false, "Jinada CAST_TARGET must be suppressed while wheel open")
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_NO_TARGET, abJinada) == false, "Jinada CAST_NO_TARGET must be suppressed while wheel open")
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO, abJinada) == false, "Jinada CAST_TOGGLE_AUTO must be suppressed while wheel open")
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TARGET, abToss) == true, "Shuriken Toss must NOT be suppressed")
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_NO_TARGET, abWalk) == true, "Shadow Walk must NOT be suppressed")
 assert(castOrder(0, DOTA_UNIT_ORDER_MOVE_TO_POSITION, nil) == true, "Move orders must NOT be suppressed")
 assert(castOrder(0, DOTA_UNIT_ORDER_ATTACK_TARGET, nil) == true, "Attack orders must NOT be suppressed")

 -- 2. Close wheel -> immediately re-enables Jinada orders.
 wheelFn(nil, { PlayerID = 0, open = 0 })
 assert(mBh.bhWheelOpen == false and mBh.bhWheelUntil == 0, "open=0 must clear bhWheelOpen/bhWheelUntil")
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TARGET, abJinada) == true, "Jinada CAST_TARGET re-enabled after close")
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_NO_TARGET, abJinada) == true, "Jinada CAST_NO_TARGET re-enabled after close")
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO, abJinada) == true, "Jinada CAST_TOGGLE_AUTO re-enabled after close")

 -- 3. Safety timeout fail-open (> 5.0s without keepalive) & keepalive refresh.
 wheelFn(nil, { PlayerID = 0, open = 1 })
 now = now + 2.0
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TARGET, abJinada) == false, "Still suppressed at +2.0s")
 wheelFn(nil, { PlayerID = 0, open = 1 }) -- keepalive refresh
 now = now + 4.9
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TARGET, abJinada) == false, "Still suppressed at +4.9s after keepalive")
 now = now + 0.15 -- +5.05s since last keepalive
 assert(castOrder(0, DOTA_UNIT_ORDER_CAST_TARGET, abJinada) == true, "Fail-open timeout must allow Jinada after >5.0s")
 B.tick(mBh)
 assert(mBh.bhWheelOpen == false and mBh.bhWheelUntil == 0, "B.tick must clear expired bhWheelOpen")

 -- 4. Guards: non-BH, Gift 2 OFF, paused game, invalid payloads, toggle-off, death, cleanup, reset.
 wheelFn(nil, { PlayerID = 1, open = 1 })
 assert(not mJug.bhWheelOpen, "Non-BH must not toggle bhWheelOpen")
 mBh.on[2] = 0
 wheelFn(nil, { PlayerID = 0, open = 1 })
 assert(not mBh.bhWheelOpen, "Gift-2-OFF BH must not toggle bhWheelOpen")
 mBh.on[2] = 1
 isPaused = true
 wheelFn(nil, { PlayerID = 0, open = 1 })
 assert(not mBh.bhWheelOpen, "Paused player must not open bhWheelOpen")
 isPaused = false
 wheelFn(nil, nil)
 wheelFn(nil, { open = 1 })
 wheelFn(nil, { PlayerID = 0, open = 2 })
 wheelFn(nil, { PlayerID = 0, open = "bad" })
 assert(not mBh.bhWheelOpen, "Invalid payloads must not set bhWheelOpen")
 wheelFn(nil, { PlayerID = 0, open = 1 })
 isPaused = true
 wheelFn(nil, { PlayerID = 0, open = 0 })
 assert(mBh.bhWheelOpen == false and mBh.bhWheelUntil == 0, "Closing wheel (open=0) must be allowed during pause so unpause never leaves bhWheelOpen stale")
 isPaused = false
 wheelFn(nil, { PlayerID = 0, open = 1 })
 listeners["winter_action"](nil, { PlayerID = 0, slot = 2 }) -- toggles Gift 2 off
 assert(mBh.on[2] == 0 and mBh.bhWheelOpen == false and mBh.bhWheelUntil == 0, "Toggling Gift 2 off must reset bhWheelOpen")
 mBh.on[2] = 1
 wheelFn(nil, { PlayerID = 0, open = 1 })
 mBh:OnDeath({ unit = bh })
 assert(mBh.bhWheelOpen == false and mBh.bhWheelUntil == 0, "BH death must reset bhWheelOpen")
 wheelFn(nil, { PlayerID = 0, open = 1 })
 B.cleanup(mBh)
 assert(mBh.bhWheelOpen == false and mBh.bhWheelUntil == 0, "B.cleanup must reset bhWheelOpen")
 wheelFn(nil, { PlayerID = 0, open = 1 })
 B.reset(mBh)
 assert(mBh.bhWheelOpen == false and mBh.bhWheelUntil == 0, "B.reset must reset bhWheelOpen")

 -- 5. winter_mix 0.03s throttle + 3-slot FIFO queue (rapid +0.04s flicks, duplicates, eviction, <0.03s drop).
 mBh.mix = nil
 mBh.mixNext = nil
 now = 200.00
 mixFn(nil, { PlayerID = 0, part = 1 })
 local q = B.getMix(mBh)
 assert(q[1] == 2 and q[2] == 3 and q[3] == 1, "Initial flick 1 expected [2,3,1], got " .. table.concat(q, ","))

 now = 200.01 -- < 0.02s spam -> dropped
 mixFn(nil, { PlayerID = 0, part = 3 })
 q = B.getMix(mBh)
 assert(q[1] == 2 and q[2] == 3 and q[3] == 1, "Spam within <0.02s must be dropped")

 now = 200.04 -- +0.04s -> repeat 1 accepted
 mixFn(nil, { PlayerID = 0, part = 1 })
 q = B.getMix(mBh)
 assert(q[1] == 3 and q[2] == 1 and q[3] == 1, "Second flick 1 at +0.04s expected [3,1,1], got " .. table.concat(q, ","))

 now = 200.08 -- +0.04s -> 2 accepted -> [1,1,2]
 mixFn(nil, { PlayerID = 0, part = 2 })
 q = B.getMix(mBh)
 assert(q[1] == 1 and q[2] == 1 and q[3] == 2, "Third flick 2 at +0.04s expected [1,1,2], got " .. table.concat(q, ","))

 now = 200.12 -- +0.04s -> 4th flick 3 evicts oldest 1 -> [1,2,3]
 mixFn(nil, { PlayerID = 0, part = 3 })
 q = B.getMix(mBh)
 assert(q[1] == 1 and q[2] == 2 and q[3] == 3, "Fourth flick 3 expected [1,2,3], got " .. table.concat(q, ","))

 -- Verify modifier_wc_poison callbacks still match [1,2,3] -> stacks=11 -> -15% slow, +10% amp.
 local pm = bh:AddNewModifier(bh, abJinada, "modifier_wc_poison", { duration = 3 })
 pm:SetStackCount(11)
 assert(pm:GetModifierMoveSpeedBonus_Percentage() == -15, "Poison slow stack math changed")
 assert(pm:GetModifierIncomingDamage_Percentage() == 10, "Poison amp stack math changed")

 -- Verify triple identical poison [3,3,3] allowed.
 now = 200.20; mixFn(nil, { PlayerID = 0, part = 3 })
 now = 200.24; mixFn(nil, { PlayerID = 0, part = 3 })
 now = 200.28; mixFn(nil, { PlayerID = 0, part = 3 })
 q = B.getMix(mBh)
 assert(q[1] == 3 and q[2] == 3 and q[3] == 3, "Triple duplicate poison expected [3,3,3], got " .. table.concat(q, ","))

 -- Invalid/unauthorized winter_mix calls rejected.
 now = 201.00
 mixFn(nil, { PlayerID = 0, part = 0 })
 mixFn(nil, { PlayerID = 0, part = 4 })
 mixFn(nil, { PlayerID = 0, part = 1.5 })
 mixFn(nil, { PlayerID = 0, part = 0 / 0 })
 mixFn(nil, { PlayerID = 1, part = 1 }) -- non-BH
 mBh.on[2] = 0; mixFn(nil, { PlayerID = 0, part = 1 }); mBh.on[2] = 1
 isPaused = true; mixFn(nil, { PlayerID = 0, part = 1 }); isPaused = false
 q = B.getMix(mBh)
 assert(q[1] == 3 and q[2] == 3 and q[3] == 3, "Invalid/unauthorized winter_mix must not mutate queue")

 -- hudData exposes matching 3-slot queue.
 local hud = Gifts.hudData(0)
 assert(hud and hud.bhPoison and hud.bhPoison.enabled == 1, "hudData missing bhPoison.enabled")
 assert(hud.bhPoison.orbs[1] == 3 and hud.bhPoison.orbs[2] == 3 and hud.bhPoison.orbs[3] == 3, "hudData bhPoison.orbs mismatch")

 -- 6. Static contract audit of winter.js, winter.xml, winter.css.
 local repoRoot = findRepoRoot()
 local panoBase = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama"
 local js = readFile(panoBase .. "/scripts/custom_game/winter.js")
 local xml = readFile(panoBase .. "/layout/custom_game/winter.xml")
 local css = readFile(panoBase .. "/styles/custom_game/winter.css")

 checkJsBalanced(js)
 checkCssBalanced(css)
 local xmlIds = checkXmlBalancedAndIds(xml)

 assert(not js:find("WinterMix", 1, true), "winter.js still references #WinterMix")
 assert(not xml:find("WinterMix", 1, true), "winter.xml still references WinterMix")
 assert(not css:find("WinterMix", 1, true), "winter.css still references #WinterMix")

 assert(js:find("BH_WHEEL_NEUTRAL_RADIUS%s*=%s*50"), "winter.js must define BH_WHEEL_NEUTRAL_RADIUS = 50")
 assert(js:find("BH_WHEEL_HOLD_DELAY_SEC%s*=%s*0%.15"), "winter.js must define BH_WHEEL_HOLD_DELAY_SEC = 0.15")
 assert(js:find("BH_WHEEL_KEEPALIVE_SEC%s*=%s*2%.0"), "winter.js must define BH_WHEEL_KEEPALIVE_SEC = 2.0")
 assert(js:find("wc_bh_wheel_state", 1, true), "winter.js must emit wc_bh_wheel_state")
 assert(js:find("winter_mix", 1, true), "winter.js must emit winter_mix")
 assert(js:find("GameUI%.IsAltDown"), "winter.js missing Alt conflict guard")
 assert(js:find("GameUI%.IsControlDown"), "winter.js missing Ctrl conflict guard")
 assert(js:find("GameUI%.IsShiftDown"), "winter.js missing Shift conflict guard")
 assert(js:find("Game%.IsGamePaused"), "winter.js missing Game.IsGamePaused guard")
 assert(js:find("Entities%.GetAbilityByName") and js:find("bounty_hunter_jinada", 1, true), "winter.js missing bounty_hunter_jinada lookup")
 assert(js:find("Abilities%.GetKeybind"), "winter.js missing Abilities.GetKeybind lookup")
 assert(js:find("Game%.GetKeybindForAbility%(1%)"), "winter.js missing Game.GetKeybindForAbility(1) fallback")
 assert(js:find("needsCenterForSame", 1, true) and js:find("lastQueuedSector", 1, true), "winter.js missing sector re-arm state machine")
 assert(js:find("UNVERIFIED_L3", 1, true), "winter.js must mark unverified keycode/Panorama assumptions UNVERIFIED_L3")
 assert(js:find("Quickcast on Key Down", 1, true), "winter.js must document Quickcast on Key Down limitation")
 assert(js:find("const active = hero === \"lycan\" && flag%(1%);"), "winter.js must preserve smoke_mock_dota Drow/Lycan #Gift5 idiom")

 -- Verify BH block stays ES5-strict (no let / arrow functions / template literals).
 local bhStart = assert(js:find("function getNowSec%(%)", 1), "Missing BH helper block start")
 local bhEnd = assert(js:find("function preview%(%)", bhStart), "Missing BH helper block end")
 local bhBlock = js:sub(bhStart, bhEnd)
 assert(not bhBlock:find("%blet%s+"), "BH block in winter.js must stay ES5 (no 'let')")
 assert(not bhBlock:find("=>", 1, true), "BH block in winter.js must stay ES5 (no arrow functions)")
 assert(not bhBlock:find("`", 1, true), "BH block in winter.js must stay ES5 (no template literals)")

 -- Verify required XML IDs & CSS rules.
 local reqIds = {
  "BhWheel", "Mix0", "Mix1", "Mix2", "MixCenter", "MixCenterLabel",
  "BhWheelQueue", "BhWheelOrb0", "BhWheelOrb1", "BhWheelOrb2",
  "BhWheelOrbText0", "BhWheelOrbText1", "BhWheelOrbText2",
  "BhPoisonQueue", "BhPoisonHint", "BhWheelToggleBtn", "BhWheelToggleLabel",
  "ShopPanel", "SnowflakesPanel",
 }
 for _, id in ipairs(reqIds) do
  assert(xmlIds[id], "winter.xml missing required id: " .. id)
 end
 assert(css:find("#BhWheel%s*{"), "winter.css missing #BhWheel rule")
 assert(css:find("#BhWheelQueue%s*{"), "winter.css missing #BhWheelQueue rule")
 assert(css:find("%.BhWheelOrb%s*{"), "winter.css missing .BhWheelOrb rule")
 local mixCenterBlock = assert(css:match("%.MixCenter%s*(%b{})"), "winter.css missing .MixCenter rule")
 assert(mixCenterBlock:find("width:%s*100px") and mixCenterBlock:find("height:%s*100px") and mixCenterBlock:find("border%-radius:%s*50px"),
  "winter.css .MixCenter must represent exact 50px neutral center radius (100x100, border-radius 50px)")

 -- Verify all static CSS #Id selectors (outside declaration blocks) exist in winter.xml (allow JS-created #WinterTests).
 local cssNoComments = css:gsub("/%*.-%*/", "")
 local cssSelectorsOnly = cssNoComments:gsub("%b{}", " ")
 for selId in cssSelectorsOnly:gmatch("#([A-Za-z_][%w_-]*)") do
  assert(xmlIds[selId] or selId == "WinterTests", "winter.css references unknown XML id #" .. selId)
 end
 -- Verify all literal $("#...") selectors in BH block exist in winter.xml.
 for selId in bhBlock:gmatch('%$%("#([A-Za-z_][%w_-]*)"%)') do
  assert(xmlIds[selId], "winter.js BH block references unknown XML id #" .. selId)
 end

 print("[WC] PASS check_pkg6_bh_wheel: wc_bh_wheel_state, second.lua filter, 5.0s fail-open, 0.03s throttle, FIFO queue, and Panorama static audit passed")
end

local function run()
 local savedG = {}
 for k, v in pairs(_G) do savedG[k] = v end
 local savedLoaded = {}
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local ok, err = pcall(runSuite)

 for k in pairs(_G) do if savedG[k] == nil then _G[k] = nil end end
 for k, v in pairs(savedG) do _G[k] = v end
 for k in pairs(package.loaded) do if savedLoaded[k] == nil then package.loaded[k] = nil end end
 for k, v in pairs(savedLoaded) do package.loaded[k] = v end

 if not ok then error(err, 0) end
 return true
end

if (...) == nil then
 local src = debug.getinfo(1, "S").source
 local dir = src:match("^@?(.*)[/\\][^/\\]+$") or "."
 local vscripts = dir:gsub("[/\\]winter$", "")
 package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. package.path
 run()
 os.exit(0)
end

return { run = run }
