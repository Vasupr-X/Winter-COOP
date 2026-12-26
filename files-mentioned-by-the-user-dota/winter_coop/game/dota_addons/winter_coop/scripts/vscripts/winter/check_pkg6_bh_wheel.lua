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
  function ab:GetSpecialValueFor(k) return self._specials and self._specials[k] or 0 end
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
   _gold = 0,
   _pos = { x = 0, y = 0, z = 128 },
   _atk = 100,
   _isHero = true,
  }
  function h:entindex() return self._idx end
  function h:IsNull() return self._null end
  function h:IsAlive() return self._alive end
  function h:IsRealHero() return self._isHero end
  function h:IsIllusion() return false end
  function h:IsMagicImmune() return false end
  function h:PassivesDisabled() return false end
  function h:HasScepter() return false end
  function h:TriggerSpellAbsorb() return false end
  function h:GetUnitName() return self._name end
  function h:GetPlayerOwnerID() return self._pid end
  function h:GetTeamNumber() return 2 end
  function h:GetHealth() return self._hp end
  function h:GetMaxHealth() return self._maxHp end
  function h:GetMana() return self._mp end
  function h:GetMaxMana() return self._maxMp end
  function h:GetGold() return self._gold end
  function h:ModifyGold(d) self._gold = self._gold + (d or 0) end
  function h:GetLevel() return 10 end
  function h:GetAbsOrigin() return self._pos end
  function h:SetAbsOrigin(p) self._pos = p end
  function h:GetAverageTrueAttackDamage() return self._atk end
  function h:EmitSound() end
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
  function h:RemoveModifierByName(n)
   local existing = self._mods[n]
   if existing and existing.Destroy then existing:Destroy() else self._mods[n] = nil end
  end
  function h:AddNewModifier(caster, ability, n, kv)
   local existing = self._mods[n]
   if existing and not existing._null then
    existing._caster = caster
    existing._ability = ability
    existing._duration = kv and kv.duration or existing._duration
    if existing.OnRefresh then existing:OnRefresh(kv) end
    return existing
   end
   local m = {
    _name = n,
    _parent = self,
    _caster = caster,
    _ability = ability,
    _duration = kv and kv.duration or -1,
    _stacks = 0,
    _null = false,
    _addedParticles = {},
    _thinkInterval = -1,
    IsNull = function(s) return s._null end,
    GetParent = function(s) return s._parent end,
    GetCaster = function(s) return s._caster end,
    GetAbility = function(s) return s._ability end,
    SetStackCount = function(s, v) s._stacks = v end,
    GetStackCount = function(s) return s._stacks end,
    SetHasCustomTransmitterData = function() end,
    StartIntervalThink = function(s, iv) s._thinkInterval = iv end,
    SendBuffRefreshToClients = function() end,
    AddParticle = function(s, id, bDestroyImm, bStatus, iPrio, bHero, bOverhead)
     s._addedParticles[#s._addedParticles + 1] = { id = id, bDestroyImmediately = bDestroyImm, bStatusEffect = bStatus, iPriority = iPrio, bHeroEffect = bHero, bOverheadEffect = bOverhead }
    end,
    Destroy = function(s)
     if s._null then return end
     s._null = true
     if self._mods[n] == s then self._mods[n] = nil end
     if s.OnDestroy then s:OnDestroy() end
     if s._addedParticles and _G.ParticleManager then
      for _, rec in ipairs(s._addedParticles) do
       _G.ParticleManager:DestroyParticle(rec.id, false)
       _G.ParticleManager:ReleaseParticleIndex(rec.id)
      end
     end
    end,
   }
   local cls = _G[n]
   if type(cls) == "table" then setmetatable(m, { __index = cls }) end
   self._mods[n] = m
   if m.OnCreated then m:OnCreated(kv) end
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
 rawset(_G, "Vector", function(x, y, z)
  local v = { x = x or 0, y = y or 0, z = z or 0 }
  return setmetatable(v, {
   __add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end,
   __sub = function(a, b) return Vector(a.x - b.x, a.y - b.y, a.z - b.z) end,
  })
 end)
 rawset(_G, "DoUniqueString", function(p) uniqueSeq = uniqueSeq + 1; return tostring(p or "u") .. "_" .. uniqueSeq end)
 rawset(_G, "LinkLuaModifier", function(_, file)
  if file == "winter/modifier_wc_bh_poisons" then
   local modPath = file:gsub("/", ".")
   package.loaded[modPath] = nil
   require(modPath)
  end
 end)
 local fxSeq = 0
 local fxLog = {}
 local aliveFx = {}
 local fxEntCalls = {}
 local projectiles = {}
 local createdUnits = {}
 local damageLog = {}
 local precachedParticles = {}
 rawset(_G, "ParticleManager", {
  CreateParticle = function(_, path, attach, owner)
   fxSeq = fxSeq + 1
   fxLog[fxSeq] = { id = fxSeq, path = path, attach = attach, owner = owner }
   aliveFx[fxSeq] = path
   return fxSeq
  end,
  SetParticleControl = function() end,
  SetParticleControlEnt = function(_, id, cp, ent, attach, attachName, pos)
   fxEntCalls[#fxEntCalls + 1] = { id = id, cp = cp, ent = ent, attach = attach, attachName = attachName, pos = pos }
  end,
  DestroyParticle = function(_, id) aliveFx[id] = nil end,
  ReleaseParticleIndex = function() end,
 })
 rawset(_G, "ProjectileManager", {
  CreateTrackingProjectile = function(_, opts)
   projectiles[#projectiles + 1] = opts
   return #projectiles
  end,
 })
 rawset(_G, "CreateUnitByName", function(name, pos)
  local u = { _name = name, _pos = pos, _null = false, IsNull = function(s) return s._null end, SetAbsOrigin = function(s, p) s._pos = p end, GetAbsOrigin = function(s) return s._pos end }
  createdUnits[#createdUnits + 1] = u
  return u
 end)
 rawset(_G, "ApplyDamage", function(tbl)
  damageLog[#damageLog + 1] = tbl
  if tbl.victim and tbl.victim._hp then
   tbl.victim._hp = math.max(0, tbl.victim._hp - (tbl.damage or 0))
   if tbl.victim._hp <= 0 then tbl.victim._alive = false end
  end
  return tbl.damage or 0
 end)
 rawset(_G, "PrecacheResource", function(kind, path)
  if kind == "particle" then precachedParticles[path] = true end
 end)
 rawset(_G, "PrecacheItemByNameSync", function() end)
 rawset(_G, "ListenToGameEvent", function() end)
 rawset(_G, "EntIndexToHScript", function(idx) return entMap[idx] end)
 rawset(_G, "DOTA_UNIT_ORDER_MOVE_TO_POSITION", 1)
 rawset(_G, "DOTA_UNIT_ORDER_ATTACK_TARGET", 4)
 rawset(_G, "DOTA_UNIT_ORDER_CAST_TARGET", 5)
 rawset(_G, "DOTA_UNIT_ORDER_CAST_NO_TARGET", 8)
 rawset(_G, "DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO", 20)
 rawset(_G, "DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION", 30)
 rawset(_G, "DOTA_ABILITY_BEHAVIOR_TOGGLE", 512)
 rawset(_G, "DOTA_ABILITY_BEHAVIOR_PASSIVE", 2)
 rawset(_G, "DOTA_PROJECTILE_ATTACHMENT_NONE", 0)
 rawset(_G, "DOTA_PROJECTILE_ATTACHMENT_ATTACK_1", 1)
 rawset(_G, "DOTA_PROJECTILE_ATTACHMENT_HITLOCATION", 2)
 rawset(_G, "DAMAGE_TYPE_MAGICAL", 2)
 rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 10)
 rawset(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", 11)
 rawset(_G, "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT", 12)
 rawset(_G, "MODIFIER_PROPERTY_MODEL_SCALE", 13)
 rawset(_G, "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT", 14)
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
 rawset(_G, "PATTACH_POINT_FOLLOW", 4)
 rawset(_G, "PATTACH_CUSTOMORIGIN", 5)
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
 package.loaded["winter.potions"] = { items = {} }
 package.loaded["winter.swordsman"] = { tick = noop, cleanup = noop, wards = {}, sync = noop, status = function() return "" end, landed = noop, bonus = function() return 0 end }
 package.loaded["winter.pack_common"] = {
  epoch = 1,
  fx = {},
  models = {},
  log = noop,
  valid = function(u) return u and not u:IsNull() end,
  live = function(u) return u and not u:IsNull() and u:IsAlive() end,
  now = function() return now end,
  remove = function(u) if u then u._null = true end end,
  all = function() return {} end,
  timer = noop,
  pop = noop,
  hurt = function(h, a, u, n) return ApplyDamage({ victim = u, attacker = h, ability = a, damage = n }) end,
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
 local RealThird = require("winter.third")
 local Second = require("winter.second")
 local Gifts = require("winter.gifts")
 assert(package.loaded["winter.pack_common"].fx.toss == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_toss.vpcf",
  "third.lua must set X.fx.toss to canonical bounty_hunter_suriken_toss.vpcf")
 RealThird.precache({})
 assert(precachedParticles["particles/units/heroes/hero_venomancer/venomancer_poison_debuff.vpcf"], "third.lua must precache venomancer_poison_debuff.vpcf")
 assert(precachedParticles["particles/units/heroes/hero_lich/lich_slowed_cold.vpcf"], "third.lua must precache lich_slowed_cold.vpcf")
 assert(precachedParticles["particles/units/heroes/hero_bane/bane_enfeeble.vpcf"], "third.lua must precache bane_enfeeble.vpcf")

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

 -- Real fly() with bounty_hunter_suriken_toss.vpcf + bVisibleToEnemies + dead-target Z+80 anchor
 local origToss = makeAbility("bounty_hunter_shuriken_toss", 4)
 origToss._specials = { speed = 1000, bonus_damage = 100, bounce_aoe = 1200, slow_duration = 0.5, passthrough_width = 175 }
 bh._abilities["bounty_hunter_shuriken_toss"] = origToss
 local wcToss = setmetatable(makeAbility("wc_toss", 4), { __index = _G.wc_toss })
 wcToss.GetCaster = function() return bh end
 local targetA = makeHero("creep_a", -1)
 targetA._name = "npc_dota_creep_a"
 targetA._isHero = false
 targetA.winterFoe = true
 targetA._pos = { x = 300, y = 0, z = 128 }
 targetA._hp = 50
 local targetB = makeHero("creep_b", -1)
 targetB._name = "npc_dota_creep_b"
 targetB._isHero = false
 targetB.winterFoe = true
 targetB._pos = { x = 500, y = 0, z = 128 }
 targetB._hp = 500
 mBh.marks[targetB] = now + 10
 package.loaded["winter.pack_common"].all = function() return { targetB } end
 wcToss.GetCursorTarget = function() return targetA end
 projectiles = {}
 createdUnits = {}
 wcToss:OnSpellStart()
 assert(#projectiles == 1 and projectiles[1].EffectName == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_suriken_toss.vpcf" and projectiles[1].bVisibleToEnemies == true,
  "wc_toss primary flight must use bounty_hunter_suriken_toss.vpcf with bVisibleToEnemies=true")
 wcToss:OnProjectileHit_ExtraData(targetA, targetA._pos, { flight = wcToss.serial })
 assert(#projectiles == 2 and #createdUnits == 1 and math.abs(createdUnits[1]._pos.z - (targetA._pos.z + 80)) < 1e-3,
  "Dead-target bounce anchor must spawn at startPos + Vector(0,0,80)")
 assert(projectiles[2].bVisibleToEnemies == true, "Bounce projectile must also set bVisibleToEnemies=true")
 B.cleanup(mBh)

 -- Real modifier_wc_mark native Track (shield overhead + PATTACH_POINT_FOLLOW trail) & modifier_wc_slow3
 local trackAb = makeAbility("bounty_hunter_track", 3)
 trackAb._specials = { target_damage_amp = 14 }
 fxEntCalls = {}
 local markMod = targetB:AddNewModifier(bh, trackAb, "modifier_wc_mark", { duration = 18 })
 assert(markMod:GetEffectName() == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_shield.vpcf" and markMod:GetEffectAttachType() == PATTACH_OVERHEAD_FOLLOW,
  "modifier_wc_mark must use native track_shield overhead")
 assert(#markMod._addedParticles == 1 and fxLog[markMod._addedParticles[1].id].path == "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_trail.vpcf",
  "modifier_wc_mark must attach only track_trail via AddParticle")
 assert(#fxEntCalls >= 1 and fxEntCalls[1].attach == PATTACH_POINT_FOLLOW and fxEntCalls[1].attachName == "attach_hitloc",
  "track_trail must attach via PATTACH_POINT_FOLLOW attach_hitloc")
 local slow3 = targetB:AddNewModifier(bh, origToss, "modifier_wc_slow3", { duration = 1 })
 assert(slow3:IsDebuff() == true and slow3:GetTexture() == "bounty_hunter_shuriken_toss", "modifier_wc_slow3 must declare IsDebuff=true and texture")
 slow3._ability = nil
 assert(slow3:GetModifierMoveSpeedBonus_Percentage() == 0, "modifier_wc_slow3 must guard nil GetAbility()")

 -- Real jin() with 3 independent poison modifiers (20% ATK/s DoT, -15% MS & AS, +10% vuln, coexistence & independent cleanup)
 abJinada._specials = { gold_steal = 25, bonus_damage = 70 }
 abJinada.IsCooldownReady = function() return true end
 abJinada.GetAutoCastState = function() return true end
 local foeP = makeHero("creep_p", -1)
 foeP._name = "npc_dota_creep_p"
 foeP._isHero = false
 foeP.winterFoe = true
 foeP._hp = 1000
 foeP._maxHp = 1000
 bh._atk = 100
 aliveFx = {}
 fxEntCalls = {}
 damageLog = {}
 mBh.mix = { 1, 2, 3 }
 B.start(mBh, { target = foeP, record = 11 })
 B.landed(mBh, { target = foeP, record = 11 })
 assert(#fxEntCalls == 2, "DoT and Cold Slow must attach via SetParticleControlEnt to attach_hitloc")
 for _, ec in ipairs(fxEntCalls) do
  assert(ec.attach == PATTACH_POINT_FOLLOW and ec.attachName == "attach_hitloc",
   "Poison hitloc FX must use PATTACH_POINT_FOLLOW (not PATTACH_ABSORIGIN_FOLLOW)")
 end
 local dotM = foeP:FindModifierByName("modifier_wc_poison_dot")
 local slowM = foeP:FindModifierByName("modifier_wc_poison_slow")
 local vulnM = foeP:FindModifierByName("modifier_wc_poison_vuln")
 assert(dotM and slowM and vulnM, "jin() with {1,2,3} must attach all 3 independent poison modifiers")
 assert(dotM._duration == 4.0 and slowM._duration == 4.0 and vulnM._duration == 4.0, "All 3 poison debuffs must last 4.0s")
 assert(dotM:GetStackCount() == 1 and slowM:GetStackCount() == 1 and vulnM:GetStackCount() == 1)
 assert(dotM._thinkInterval == 1.0, "DoT must tick via OnIntervalThink(1.0)")
 assert(slowM:GetModifierMoveSpeedBonus_Percentage() == -15 and slowM:GetModifierAttackSpeedBonus_Constant() == -15,
  "Cold poison must apply -15% MS AND -15 AS per stack")
 assert(vulnM:GetModifierIncomingDamage_Percentage() == 10, "Vuln poison must apply +10% incoming damage per stack")
 dotM:OnIntervalThink()
 assert(#damageLog == 1 and math.abs(damageLog[1].damage - 20) < 1e-4, "DoT must deal 20% ATK/s per stack (100 * 0.20 = 20)")
 -- Verify coexistence of all 3 native VFX
 local sawVeno, sawLich, sawBane = false, false, false
 for _, p in pairs(aliveFx) do
  if p == "particles/units/heroes/hero_venomancer/venomancer_poison_debuff.vpcf" then sawVeno = true end
  if p == "particles/units/heroes/hero_lich/lich_slowed_cold.vpcf" then sawLich = true end
  if p == "particles/units/heroes/hero_bane/bane_enfeeble.vpcf" then sawBane = true end
 end
 assert(sawVeno and sawLich and sawBane, "All 3 native poison VFX (Venomancer/Lich/Bane) must coexist")
 -- Independent cleanup when DoT expires: Venomancer FX destroyed, cold & vuln intact
 dotM:Destroy()
 assert(not foeP:HasModifier("modifier_wc_poison_dot") and foeP:HasModifier("modifier_wc_poison_slow") and foeP:HasModifier("modifier_wc_poison_vuln"),
  "Expiring DoT must NOT remove cold or vulnerability debuffs")
 local hasVenoAfter, hasLichAfter, hasBaneAfter = false, false, false
 for _, p in pairs(aliveFx) do
  if p == "particles/units/heroes/hero_venomancer/venomancer_poison_debuff.vpcf" then hasVenoAfter = true end
  if p == "particles/units/heroes/hero_lich/lich_slowed_cold.vpcf" then hasLichAfter = true end
  if p == "particles/units/heroes/hero_bane/bane_enfeeble.vpcf" then hasBaneAfter = true end
 end
 assert(not hasVenoAfter and hasLichAfter and hasBaneAfter, "DoT cleanup must destroy only Venomancer FX")

 -- Practice dummy triggers jin() poisons without paying gold!
 local dummy = makeHero("practice", -1)
 dummy._name = "npc_wc_practice"
 dummy._isHero = false
 dummy.wcPractice = true
 dummy._hp = 1000
 bh._gold = 0
 mBh.mix = { 1, 1, 2 }
 B.start(mBh, { target = dummy, record = 12 })
 B.landed(mBh, { target = dummy, record = 12 })
 assert(bh._gold == 0, "Practice dummy must NOT pay Jinada gold")
 assert(dummy:FindModifierByName("modifier_wc_poison_dot") and dummy:FindModifierByName("modifier_wc_poison_dot"):GetStackCount() == 2,
  "Practice dummy must receive 2-stack DoT poison")
 assert(dummy:FindModifierByName("modifier_wc_poison_slow"):GetModifierAttackSpeedBonus_Constant() == -15)
 damageLog = {}
 dummy:FindModifierByName("modifier_wc_poison_dot"):OnIntervalThink()
 assert(#damageLog == 1 and math.abs(damageLog[1].damage - 40) < 1e-4, "2-stack DoT must deal 40 dmg/tick (2 * 20%)")

 -- B.status must NOT duplicate poison queue
 local bhStatus = B.status(mBh)
 assert(bhStatus:find("Скидка") and bhStatus:find("Крит") and not bhStatus:find("Урон") and not bhStatus:find("Холод") and not bhStatus:find("Уязвимость"),
  "B.status must show only Discount & Crit, not duplicate poison queue")

 -- Verify triple identical poison [3,3,3] allowed via winter_mix FIFO.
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

 -- Verify Lich HUD B-M1/B-M2/B-M5 regression guards & ES5 strictness.
 local lichStart = assert(js:find("function isPanelValid%(", 1), "Missing Lich isPanelValid helper")
 local lichEnd = assert(js:find("function renderHeroTelemetry%(%)", lichStart), "Missing renderHeroTelemetry boundary")
 local lichBlock = js:sub(lichStart, lichEnd)
 assert(not lichBlock:find("%f[%w_]let%s+"), "Lich HUD block in winter.js must stay ES5 (no 'let')")
 assert(not lichBlock:find("=>", 1, true), "Lich HUD block in winter.js must stay ES5 (no arrow functions)")
 assert(not lichBlock:find("`", 1, true), "Lich HUD block in winter.js must stay ES5 (no template literals)")
 assert(js:find("var lichHudGen = 0;", 1, true) and lichBlock:find("if %(gen !== lichHudGen%)"),
  "winter.js must guard lichHudTick with monotonic lichHudGen generation token (B-M1)")
 assert(lichBlock:find("lichHudPanelCache", 1, true) and lichBlock:find("getCachedHealthMana", 1, true) and lichBlock:find("getCachedAbilitySlotPanels", 1, true),
  "winter.js must cache #health_mana, #abilities, and #Ability0..5 refs in lichHudPanelCache (B-M5)")
 assert(lichBlock:find("isPanelValid%("), "winter.js must guard cached panel mutations with isPanelValid() (B-M5)")
 assert(lichBlock:find("lichOrigManaPanels", 1, true) and lichBlock:find("findSnapshotEntry%(", 1) and lichBlock:find("differentAbility", 1, true) and lichBlock:find("Abilities%.GetManaCost"),
  "winter.js must snapshot Lich ability panels by reference (lichOrigManaPanels/findSnapshotEntry), guard differentAbility, and restore live Abilities.GetManaCost() (B-M2/S1-M1)")

 -- Verify wc_aim race guard (token check, aimGen, finite coords, pause guard)
 assert(js:find("aimGen", 1, true), "winter.js wc_aim must use aimGen generation counter")
 assert(js:find("if %(!e%.token || aiming === e%.token%)"), "winter.js wc_aim must guard deactivation by token")
 assert(js:find("isFinite%(p%[0%]%) && isFinite%(p%[1%]%)"), "winter.js wc_aim must validate finite world coordinates")

 -- Verify required XML IDs & CSS rules.
 local reqIds = {
  "LichOverheadBar", "LichOverheadFill", "LichOverheadTicks", "LichAllyOverheadLayer",
  "BhWheel", "Mix0", "Mix1", "Mix2", "MixCenter", "MixCenterLabel",
  "BhWheelQueue", "BhWheelOrb0", "BhWheelOrb1", "BhWheelOrb2",
  "BhWheelOrbText0", "BhWheelOrbText1", "BhWheelOrbText2",
  "BhPoisonQueue", "BhOrb0", "BhOrb1", "BhOrb2", "BhOrbText0", "BhOrbText1", "BhOrbText2",
  "ShopPanel", "SnowflakesPanel",
 }
 for _, id in ipairs(reqIds) do
  assert(xmlIds[id], "winter.xml missing required id: " .. id)
 end
 for _, removedId in ipairs({ "VitalManaBar", "VitalManaTrack", "VitalManaFill", "VitalManaText", "VitalManaCosts", "VitalCostPill", "BhPoisonHint", "BhWheelToggle" }) do
  assert(not xml:find(removedId, 1, true), "winter.xml still contains removed " .. removedId)
  assert(not css:find(removedId, 1, true), "winter.css still contains removed " .. removedId)
  assert(not js:find(removedId, 1, true), "winter.js still contains removed " .. removedId)
 end
 local xmlNoComments = xml:gsub("<!%-%-.-%-%->", "")
 assert(xmlNoComments:match('<Panel class="Winter"[^>]*>%s*<Panel id="LichOverheadBar"'),
  "#LichOverheadBar must be the first child of <Panel class=\"Winter\">")
 assert(js:find("health_mana", 1, true) and js:find("ManaCost", 1, true) and js:find("DOTAShowTextTooltip", 1, true),
  "winter.js must integrate native #health_mana, #AbilityN #ManaCost, and BH orb tooltips")
 assert(css:find("#LichOverheadBar%s*{"), "winter.css missing #LichOverheadBar rule")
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
