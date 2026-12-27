-- Black-box behavioral regression test suite for Track 2R:
-- Physical Trade-Room Merchants (3 rooms) + Temporary Placement of All 7 Approved NPCs
-- + Multi-player concurrent modal isolation + Economy.sellItem anti-dupe
-- + Client-VM load of winter/npc_modifiers.lua + Full end-to-end NPC services, trials & cleanup.
--
-- Can be executed standalone via LuaJIT CLI or required from smoke_mock_dota.lua:
--   luajit-cli.exe .../scripts/vscripts/winter/check_merchants_npcs_r7.lua

local function resolveVscriptsRoot()
 local src = (debug and debug.getinfo and debug.getinfo(1, "S").source) or ""
 src = src:gsub("^@", ""):gsub("\\", "/")
 local dir = src:match("^(.*)/winter/check_merchants_npcs_r7%.lua$")
 if dir and dir ~= "" then return dir end
 return "."
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 return setmetatable(v, {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, (a.z or 0) + (b.z or 0)) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, (a.z or 0) - (b.z or 0)) end,
  __index = {
   Length2D = function(self) return math.sqrt(self.x * self.x + self.y * self.y) end,
  },
 })
end

local function makeEntity(kind, name, pos, teamNum, nextId)
 local id = nextId()
 local ent = {
  _id = id,
  _kind = kind,
  _name = name,
  _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 0),
  _fwd = makeVec(1, 0, 0),
  _team = teamNum or 2,
  _hp = 1000,
  _maxHp = 1000,
  _null = false,
  _alive = true,
  _mods = {},
  _follow = nil,
  _model = nil,
 }
 function ent:entindex() return self._id end
 function ent:IsNull() return self._null end
 function ent:IsAlive() return self._alive and not self._null end
 function ent:GetUnitName() return self._name end
 function ent:GetAbsOrigin() return self._pos end
 function ent:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
 function ent:SetForwardVector(f) self._fwd = makeVec(f.x, f.y, f.z) end
 function ent:GetTeamNumber() return self._team end
 function ent:GetHealth() return self._hp end
 function ent:GetMaxHealth() return self._maxHp end
 function ent:SetBaseMaxHealth(v) self._maxHp = v end
 function ent:SetMaxHealth(v) self._maxHp = v end
 function ent:SetHealth(v) self._hp = v end
 function ent:SetMana() end
 function ent:GetMaxMana() return 500 end
 function ent:GetModelName() return self._model or "models/heroes/sven/sven.vmdl" end
 function ent:SetModel(m) self._model = m end
 function ent:SetOriginalModel(m) self._model = m end
 function ent:FollowEntity(parent, bm) self._follow = { parent = parent, boneMerge = bm } end
 function ent:MoveToPosition(p) self._moveTarget = makeVec(p.x, p.y, p.z) end
 function ent:MoveToTargetToAttack(t) self._attackTarget = t end
 function ent:CutDown() self._null = true; self._alive = false; self._cut = true end
 function ent:ForceKill() self._null = true; self._alive = false end
 function ent:HasModifier(n) return self._mods[n] ~= nil end
 function ent:FindModifierByName(n) return self._mods[n] end
 function ent:RemoveModifierByName(n)
  local m = self._mods[n]
  if m and m.OnDestroy then pcall(m.OnDestroy, m) end
  self._mods[n] = nil
 end
 function ent:AddNewModifier(_caster, _ab, modName, kv)
  local cls = rawget(_G, modName)
  if type(cls) ~= "table" then return nil end
  local m = self._mods[modName]
  if not m then
   m = setmetatable({ _parent = self, _stacks = 0 }, { __index = cls })
   function m:GetParent() return self._parent end
   function m:GetStackCount() return self._stacks or 0 end
   function m:SetStackCount(n) self._stacks = n end
   function m:SetHasCustomTransmitterData(v) self._txOn = v end
   function m:SendBuffRefreshToClients() self._txSent = (self._txSent or 0) + 1 end
   function m:StartIntervalThink(dt) self._thinkDt = dt end
   function m:Destroy() self._parent:RemoveModifierByName(modName) end
   self._mods[modName] = m
   if m.OnCreated then m:OnCreated(kv or {}) end
  elseif m.OnRefresh then
   m:OnRefresh(kv or {})
  end
  return m
 end
 return ent
end

local function makeHero(pid, name, pos, nextId, opts)
 opts = opts or {}
 local h = makeEntity("hero", name or "npc_dota_hero_sven", pos or makeVec(0, 0, 0), 2, nextId)
 h._pid = pid
 h._gold = opts.gold or 5000
 h._str = opts.str or 50
 h._agi = opts.agi or 25
 h._int = opts.intel or 40
 h._slots = {}
 h._itemSeq = 5000 + pid * 100
 function h:IsRealHero() return true end
 function h:GetPlayerOwnerID() return self._pid end
 function h:GetGold() return self._gold end
 function h:SpendGold(amt) self._gold = math.max(0, self._gold - amt); return true end
 function h:ModifyGold(d) self._gold = math.max(0, self._gold + d); return true end
 function h:GetBaseStrength() return self._str end
 function h:SetBaseStrength(v) self._str = v end
 function h:GetBaseAgility() return self._agi end
 function h:SetBaseAgility(v) self._agi = v end
 function h:GetBaseIntellect() return self._int end
 function h:SetBaseIntellect(v) self._int = v end
 function h:CalculateStatBonus() self._calcCalls = (self._calcCalls or 0) + 1 end
 function h:GetItemInSlot(slot) return self._slots[slot] end
 function h:AddItemByName(itemName)
  for slot = 0, 5 do
   if not self._slots[slot] then
    self._itemSeq = self._itemSeq + 1
    local ei = self._itemSeq
    local it = {
     _ent = ei,
     _name = itemName,
     _null = false,
     IsNull = function(s) return s._null end,
     entindex = function() return ei end,
     GetAbilityName = function() return itemName end,
     GetName = function() return itemName end,
    }
    self._slots[slot] = it
    return it
   end
  end
  return nil
 end
 function h:RemoveItem(it)
  for slot = 0, 14 do
   if self._slots[slot] == it then
    it._null = true
    self._slots[slot] = nil
    return true
   end
  end
  return false
 end
 return h
end

local function run()
 local vscripts = resolveVscriptsRoot()
 local oldPath = package.path
 package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. oldPath

 local seq = 100
 local function nextId() seq = seq + 1; return seq end
 local now = 10.0
 local sentEvents = {}
 local spawnedEntities = {}
 local createdFx = {}
 local playedSounds = {}
 local stoppedSounds = {}
 local linkedMods = {}

 -- Save & install isolated mock Dota globals
 local savedG = {
  Vector = rawget(_G, "Vector"),
  IsServer = rawget(_G, "IsServer"),
  class = rawget(_G, "class"),
  LinkLuaModifier = rawget(_G, "LinkLuaModifier"),
  CreateUnitByName = rawget(_G, "CreateUnitByName"),
  SpawnEntityFromTableSynchronous = rawget(_G, "SpawnEntityFromTableSynchronous"),
  CreateTempTreeWithModel = rawget(_G, "CreateTempTreeWithModel"),
  UTIL_Remove = rawget(_G, "UTIL_Remove"),
  PrecacheModel = rawget(_G, "PrecacheModel"),
  PrecacheUnitByNameSync = rawget(_G, "PrecacheUnitByNameSync"),
  PrecacheResource = rawget(_G, "PrecacheResource"),
  EmitSoundOn = rawget(_G, "EmitSoundOn"),
  StopSoundOn = rawget(_G, "StopSoundOn"),
  ParticleManager = rawget(_G, "ParticleManager"),
  GameRules = rawget(_G, "GameRules"),
  PlayerResource = rawget(_G, "PlayerResource"),
  CustomGameEventManager = rawget(_G, "CustomGameEventManager"),
  CustomNetTables = rawget(_G, "CustomNetTables"),
  FindUnitsInRadius = rawget(_G, "FindUnitsInRadius"),
  ApplyDamage = rawget(_G, "ApplyDamage"),
  DOTA_TEAM_GOODGUYS = rawget(_G, "DOTA_TEAM_GOODGUYS"),
  DOTA_TEAM_BADGUYS = rawget(_G, "DOTA_TEAM_BADGUYS"),
  MODIFIER_STATE_INVULNERABLE = rawget(_G, "MODIFIER_STATE_INVULNERABLE"),
  MODIFIER_STATE_NO_UNIT_COLLISION = rawget(_G, "MODIFIER_STATE_NO_UNIT_COLLISION"),
  MODIFIER_STATE_ATTACK_IMMUNE = rawget(_G, "MODIFIER_STATE_ATTACK_IMMUNE"),
  MODIFIER_STATE_NO_HEALTH_BAR = rawget(_G, "MODIFIER_STATE_NO_HEALTH_BAR"),
  MODIFIER_STATE_DISARMED = rawget(_G, "MODIFIER_STATE_DISARMED"),
  MODIFIER_STATE_ROOTED = rawget(_G, "MODIFIER_STATE_ROOTED"),
  MODIFIER_STATE_STUNNED = rawget(_G, "MODIFIER_STATE_STUNNED"),
  MODIFIER_STATE_COMMAND_RESTRICTED = rawget(_G, "MODIFIER_STATE_COMMAND_RESTRICTED"),
  MODIFIER_STATE_LOW_ATTACK_PRIORITY = rawget(_G, "MODIFIER_STATE_LOW_ATTACK_PRIORITY"),
  MODIFIER_PROPERTY_MIN_HEALTH = rawget(_G, "MODIFIER_PROPERTY_MIN_HEALTH"),
  MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE"),
  MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE"),
  MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE"),
  MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT = rawget(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT"),
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE"),
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = rawget(_G, "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT"),
  MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS = rawget(_G, "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS"),
  MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS = rawget(_G, "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS"),
  MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET = rawget(_G, "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET"),
  MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_SOURCE = rawget(_G, "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_SOURCE"),
  MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE"),
  MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING = rawget(_G, "MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING"),
  MODIFIER_PROPERTY_TURN_RATE_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_TURN_RATE_PERCENTAGE"),
  MODIFIER_PROPERTY_CAST_RANGE_BONUS_STACKING = rawget(_G, "MODIFIER_PROPERTY_CAST_RANGE_BONUS_STACKING"),
  MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE"),
  MODIFIER_PROPERTY_MANA_BONUS = rawget(_G, "MODIFIER_PROPERTY_MANA_BONUS"),
  MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT = rawget(_G, "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT"),
  MODIFIER_PROPERTY_STATS_INTELLECT_BONUS_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_STATS_INTELLECT_BONUS_PERCENTAGE"),
  MODIFIER_PROPERTY_STATS_STRENGTH_BONUS_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS_PERCENTAGE"),
  MODIFIER_PROPERTY_STATS_AGILITY_BONUS_PERCENTAGE = rawget(_G, "MODIFIER_PROPERTY_STATS_AGILITY_BONUS_PERCENTAGE"),
  MODIFIER_EVENT_ON_TAKEDAMAGE = rawget(_G, "MODIFIER_EVENT_ON_TAKEDAMAGE"),
 }

 local function restore()
  package.path = oldPath
  for k, v in pairs(savedG) do rawset(_G, k, v) end
 end

 local okAll, errAll = pcall(function()
  rawset(_G, "Vector", makeVec)
  rawset(_G, "IsServer", function() return true end)
  rawset(_G, "class", function(base) return base or {} end)
  rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
  rawset(_G, "DOTA_TEAM_BADGUYS", 3)
  rawset(_G, "MODIFIER_STATE_INVULNERABLE", 1)
  rawset(_G, "MODIFIER_STATE_NO_UNIT_COLLISION", 2)
  rawset(_G, "MODIFIER_STATE_ATTACK_IMMUNE", 3)
  rawset(_G, "MODIFIER_STATE_NO_HEALTH_BAR", 4)
  rawset(_G, "MODIFIER_STATE_DISARMED", 5)
  rawset(_G, "MODIFIER_STATE_ROOTED", 6)
  rawset(_G, "MODIFIER_STATE_STUNNED", 7)
  rawset(_G, "MODIFIER_STATE_COMMAND_RESTRICTED", 8)
  rawset(_G, "MODIFIER_STATE_LOW_ATTACK_PRIORITY", 9)
  rawset(_G, "MODIFIER_PROPERTY_MIN_HEALTH", 101)
  rawset(_G, "MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE", 102)
  rawset(_G, "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE", 103)
  rawset(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE", 104)
  rawset(_G, "MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT", 105)
  rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 106)
  rawset(_G, "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT", 107)
  rawset(_G, "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS", 108)
  rawset(_G, "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS", 109)
  rawset(_G, "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET", 110)
  rawset(_G, "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_SOURCE", 111)
  rawset(_G, "MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE", 112)
  rawset(_G, "MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING", 113)
  rawset(_G, "MODIFIER_PROPERTY_TURN_RATE_PERCENTAGE", 114)
  rawset(_G, "MODIFIER_PROPERTY_CAST_RANGE_BONUS_STACKING", 115)
  rawset(_G, "MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE", 116)
  rawset(_G, "MODIFIER_PROPERTY_MANA_BONUS", 117)
  rawset(_G, "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT", 118)
  rawset(_G, "MODIFIER_PROPERTY_STATS_INTELLECT_BONUS_PERCENTAGE", 119)
  rawset(_G, "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS_PERCENTAGE", 120)
  rawset(_G, "MODIFIER_PROPERTY_STATS_AGILITY_BONUS_PERCENTAGE", 121)
  rawset(_G, "MODIFIER_EVENT_ON_TAKEDAMAGE", 201)

  rawset(_G, "LinkLuaModifier", function(n, f, m) linkedMods[n] = { file = f, motion = m } end)
  rawset(_G, "CreateUnitByName", function(name, pos, _clear, _o, _p, teamNum)
   local u = makeEntity("unit", name, pos, teamNum, nextId)
   spawnedEntities[#spawnedEntities + 1] = u
   return u
  end)
  rawset(_G, "SpawnEntityFromTableSynchronous", function(cls, kv)
   local e = makeEntity(cls, kv.model or cls, kv.origin, 2, nextId)
   e._model = kv.model
   spawnedEntities[#spawnedEntities + 1] = e
   return e
  end)
  rawset(_G, "CreateTempTreeWithModel", function(pos, _dur, mdl)
   local t = makeEntity("tree", mdl, pos, 4, nextId)
   t._model = mdl
   spawnedEntities[#spawnedEntities + 1] = t
   return t
  end)
  rawset(_G, "UTIL_Remove", function(e) if e then e._null = true; e._alive = false end end)
  rawset(_G, "PrecacheModel", function() end)
  rawset(_G, "PrecacheUnitByNameSync", function() end)
  rawset(_G, "PrecacheResource", function() end)
  rawset(_G, "EmitSoundOn", function(s, _u) playedSounds[#playedSounds + 1] = s end)
  rawset(_G, "StopSoundOn", function(s, _u) stoppedSounds[#stoppedSounds + 1] = s end)
  local fxSeq = 0
  rawset(_G, "ParticleManager", {
   CreateParticle = function(_, path) fxSeq = fxSeq + 1; createdFx[fxSeq] = { path = path, alive = true }; return fxSeq end,
   SetParticleControl = function() end,
   DestroyParticle = function(_, id) if createdFx[id] then createdFx[id].alive = false end end,
   ReleaseParticleIndex = function(_, id) if createdFx[id] then createdFx[id].released = true end end,
  })
  rawset(_G, "GameRules", {
   GetGameTime = function() return now end,
   IsGamePaused = function() return false end,
  })
  rawset(_G, "PlayerResource", {
   GetPlayer = function(_, pid) return { _pid = pid } end,
  })
  rawset(_G, "CustomGameEventManager", {
   RegisterListener = function() end,
   Send_ServerToPlayer = function(_, player, ev, payload)
    sentEvents[#sentEvents + 1] = { pid = player._pid, ev = ev, payload = payload }
   end,
  })
  rawset(_G, "CustomNetTables", { SetTableValue = function() end })
  local hitTargets = {}
  rawset(_G, "FindUnitsInRadius", function() return hitTargets end)
  rawset(_G, "ApplyDamage", function(tbl) tbl.victim._lastDmg = tbl.damage end)

  -- 1. Client-VM safety check on winter/npc_modifiers.lua
  local clientEnv = setmetatable({
   IsServer = function() return false end,
   require = function() error("Client VM forbids require() inside npc_modifiers.lua") end,
   class = function(b) return b or {} end,
   rawget = rawget,
   tonumber = tonumber,
   tostring = tostring,
   ipairs = ipairs,
   pairs = pairs,
   pcall = pcall,
   math = math,
   type = type,
  }, { __index = {} })
  local chunk, loadErr = loadfile(vscripts .. "/winter/npc_modifiers.lua")
  assert(chunk, "npc_modifiers.lua must compile: " .. tostring(loadErr))
  setfenv(chunk, clientEnv)
  chunk()
  assert(type(clientEnv.modifier_wc_npc_mephisto) == "table", "Client VM must define modifier_wc_npc_mephisto")
  assert(type(clientEnv.modifier_wc_npc_oracle_card) == "table", "Client VM must define modifier_wc_npc_oracle_card")
  assert(type(clientEnv.modifier_wc_npc_timber_reactive) == "table", "Client VM must define modifier_wc_npc_timber_reactive")
  assert(type(clientEnv.modifier_wc_npc_ogre_buff) == "table", "Client VM must define modifier_wc_npc_ogre_buff")
  assert(type(clientEnv.modifier_wc_npc_phoenix_save) == "table", "Client VM must define modifier_wc_npc_phoenix_save")
  assert(type(clientEnv.modifier_wc_npc_interactable) == "table", "Client VM must define modifier_wc_npc_interactable")

  -- 2. Register modifiers on Server VM + load modules
  local LinkMods = require("winter.link_modifiers")
  LinkMods.registerAll()
  for _, mn in ipairs({
   "modifier_wc_npc_interactable", "modifier_wc_npc_mephisto", "modifier_wc_npc_oracle_card",
   "modifier_wc_npc_timber_reactive", "modifier_wc_npc_ogre_buff", "modifier_wc_npc_phoenix_save",
  }) do
   assert(linkedMods[mn] and linkedMods[mn].file == "winter/npc_modifiers", "Missing LinkLuaModifier for " .. mn)
  end
  require("winter.npc_modifiers")

  local Hall = require("winter.hall")
  local NPCs = require("winter.npcs")
  local Economy = require("winter.economy")
  local Snowflakes = require("winter.snowflakes")
  local UISync = require("winter.ui_sync")
  local RNG = require("winter.rng")

  NPCs.reset()
  Economy.reset()
  Snowflakes.reset()

  -- 3. Spawn 3 Merchants + Test-mode all-7 NPCs simultaneously
  assert(Hall.spawnMerchants() == 3, "Must spawn exactly 3 physical trade-room merchants")
  assert(Hall.merchants.merchant_west and Hall.merchants.merchant_east and Hall.merchants.merchant_bottom)
  assert(Hall.merchantProps.merchant_bottom and Hall.merchantProps.merchant_bottom._model == "models/props_structures/shopkeeper_store001.vmdl", "South booth prop must spawn")
  assert(Hall.merchants.merchant_west:HasModifier("modifier_wc_npc_interactable"), "Merchants must be interactable & invulnerable")

  local testNpcs = Hall.spawnRestNpcs("test")
  assert(#testNpcs == 7, "Test mode must spawn ALL 7 approved NPCs simultaneously (got " .. #testNpcs .. ")")
  assert(Hall.npcs.master and Hall.npcs.oracle and Hall.npcs.mephistopheles and Hall.npcs.yaykin and Hall.npcs.timber and Hall.npcs.ogre_magi and Hall.npcs.phoenix)
  assert(#Hall.npcWearables == 7, "Mephistopheles must attach 7 verified Doom default .vmdl wearables via FollowEntity")
  for _, w in ipairs(Hall.npcWearables) do
   assert(w._follow and w._follow.parent == Hall.npcs.mephistopheles and w._follow.boneMerge == true)
  end

  -- 4. Multi-player concurrent proximity/modal isolation (NO cross-player bleed!)
  local h0 = makeHero(0, "npc_dota_hero_sven", makeVec(-4900, 0, 0), nextId, { gold = 10000 })
  local h1 = makeHero(1, "npc_dota_hero_lich", makeVec(0, 0, 0), nextId, { gold = 10000 })
  h1._mods["modifier_wc_blue"] = {} -- Lich Vital Mana active!
  local team = { [0] = h0, [1] = h1 }
  UISync.init({ runState = { phase = "rest", act = 1 }, Mode = { isTest = function() return true end }, Economy = Economy, Snowflakes = Snowflakes, NPCs = NPCs, Hall = Hall, team = team })
  sentEvents = {}
  Hall.pollProximity(team, {
   onShopRangeChanged = function(pid, inR, sId, prev)
    if prev and not inR then UISync.sendShopModal(pid, false, "", false) end
    UISync.sendNpcState(pid)
   end,
   onNpcRangeChanged = function(pid, near, prev)
    if prev and not near then UISync.sendNpcState(pid, { modalOpen = false }) else UISync.sendNpcState(pid) end
   end,
  })
  assert(Hall.playerNear[0].inShopRange == true and Hall.playerNear[0].shopId == "merchant_west")
  assert(Hall.playerNear[1].inShopRange == false and Hall.playerNear[1].shopId == nil, "Player 1 far away must NOT enter shop range")
  UISync.sendShopModal(0, true, "merchant_west", true)
  assert(UISync.playerModals[0].shopOpen == true and not (UISync.playerModals[1] and UISync.playerModals[1].shopOpen), "Opening Player 0 modal must NOT affect Player 1")
  for _, ev in ipairs(sentEvents) do
   assert(ev.pid == 0, "All proximity/modal events must go strictly to Player 0, never Player 1")
  end
  -- Player 0 walks >400u away -> auto-close ONLY Player 0
  h0:SetAbsOrigin(makeVec(-4400, 0, 0))
  h1:SetAbsOrigin(makeVec(5000, -340, 0))
  UISync.sendShopModal(1, true, "merchant_east", true)
  Hall.pollProximity(team, {
   onShopRangeChanged = function(pid, inR, sId, prev)
    if prev and not inR then UISync.sendShopModal(pid, false, "", false) end
   end,
  })
  assert(UISync.playerModals[0].shopOpen == false and UISync.playerModals[1].shopOpen == true, "Walking away auto-closes only that player's modal")

  -- 5. Game mode stage-gated rest NPCs (strictly active safe room ONLY + cleanup!)
  local gNpcs1 = NPCs.getRestNpcsForStage(1, 1)
  local spawnedG1 = Hall.spawnRestNpcs("game", "right", gNpcs1)
  assert(Hall.npcs.oracle and Hall.npcs.mephistopheles and Hall.npcs.yaykin and not Hall.npcs.master, "Stage 1 Act 1 must NOT spawn Master")
  for _, id in ipairs(spawnedG1) do
   local u = Hall.npcs[id]
   assert(u:GetAbsOrigin().x > 4000, "Game-mode rest NPCs must spawn inside active safe room ('right')")
  end
  Hall.cleanupRestNpcs()
  assert(Hall.npcs.oracle == nil and #Hall.npcWearables == 0, "cleanupRestNpcs must remove all NPCs & Doom wearables")

  -- Respawn test layout for remaining trials
  Hall.spawnRestNpcs("test")

  -- 6. Economy.sellItem (50% refund + anti-dupe + Yaykin egg block)
  local blade = h0:AddItemByName("item_broadsword") -- base cost 1000 -> refund 500
  local bladeRec = Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_sven_1", "common"), { entindex = blade:entindex() })
  local goldPreSell = h0:GetGold()
  local sRes = Economy.sellItem(0, bladeRec.uid, h0, Snowflakes)
  assert(sRes.ok and sRes.refund == 500 and h0:GetGold() == goldPreSell + 500 and h0:GetItemInSlot(0) == nil, "sellItem must refund 50% and remove live item")
  local sDup = Economy.sellItem(0, bladeRec.uid, h0, Snowflakes)
  assert(not sDup.ok and h0:GetGold() == goldPreSell + 500, "sellItem double-call must fail without duping gold")

  -- 7. Yaykin 2-slot locked egg + unsellable guard + death break + 2-fight 5000g hatch
  local yTake = NPCs.yaykinTakeEgg(0, 1, false, h0, { fightHatch = true })
  assert(yTake and yTake.hasEgg and h0:GetItemInSlot(0):GetAbilityName() == "item_wc_yaykin_egg" and h0:GetItemInSlot(1):GetAbilityName() == "item_wc_yaykin_egg_slot", "Yaykin must occupy 2 real inventory slots")
  local eggRec = Snowflakes.registerItem(0, "item_wc_yaykin_egg", nil, { entindex = h0:GetItemInSlot(0):entindex() })
  assert(Economy.sellItem(0, eggRec.uid, h0, Snowflakes).ok == false, "Yaykin egg must be unsellable")
  local gPreHatch = h0:GetGold()
  assert(select(2, NPCs.yaykinOnFightComplete(0, h0)) == false, "Egg must not hatch after 1 fight")
  local hatchGold, hatched = NPCs.yaykinOnFightComplete(0, h0)
  assert(hatched and hatchGold == 5000 and h0:GetGold() == gPreHatch + 5000 and h0:GetItemInSlot(0) == nil and h0:GetItemInSlot(1) == nil, "Yaykin egg must hatch 5000g after 2 fights and free both slots")
  NPCs.yaykinTakeEgg(0, 1, false, h0)
  assert(NPCs.yaykinOnHeroDeath(0, h0) == true and h0:GetItemInSlot(0) == nil and h0:GetItemInSlot(1) == nil, "Hero death must break & remove both Yaykin egg items")

  -- 8. Master 6 services + Escrow hold & finishMasterTestVisit reclaim
  local escIt = h0:AddItemByName("item_gloves")
  local escRec = Snowflakes.registerItem(0, "item_gloves", Snowflakes.createInstance("sf_sven_1", "common"), { entindex = escIt:entindex(), maxSockets = 2 })
  local okEsc = NPCs.escrowMasterItem(0, escRec.uid, h0)
  assert(okEsc and Snowflakes.playerItems[0][escRec.uid] == nil and h0:GetItemInSlot(0) == nil, "Escrow must hold item out of inventory")
  local retCnt = NPCs.finishMasterTestVisit(0, h0, RNG.newStream(777, "npc"))
  assert(retCnt == 1 and Snowflakes.playerItems[0][escRec.uid] and #Snowflakes.playerItems[0][escRec.uid].sockets == 2, "finishMasterTestVisit must reclaim escrowed item with empty sockets filled")

  -- 9. Mephistopheles real modifier + Lich Vital Mana guard
  local visit0 = NPCs.rollMephistoVisit(0, RNG.newStream(1, "npc"))
  visit0.offers[1] = NPCs.MEPHISTO_DEALS[3] -- titan_bulk: +25% maxHP / -15% MS
  assert(NPCs.acceptMephistoDeal(0, "titan_bulk", h0) == true)
  local m0 = h0:FindModifierByName("modifier_wc_npc_mephisto")
  assert(m0 and m0:GetModifierExtraHealthPercentage() == 25 and m0:GetModifierMoveSpeedBonus_Percentage() == -15)
  local visit1 = NPCs.rollMephistoVisit(1, RNG.newStream(2, "npc"))
  visit1.offers[1] = NPCs.MEPHISTO_DEALS[3] -- titan_bulk on Lich (modifier_wc_blue)
  assert(NPCs.acceptMephistoDeal(1, "titan_bulk", h1) == true)
  local m1 = h1:FindModifierByName("modifier_wc_npc_mephisto")
  assert(m1 and m1:GetModifierExtraHealthPercentage() == 0, "Lich modifier_wc_blue MUST block Mephisto maxHpPct")

  -- 10. Oracle KB cards (Death/World/Lovers/Tower barrier recharge + Fool direct kill gold)
  assert(NPCs.applyOracleCard(0, h0, NPCs.KB_ORACLE_CARDS.death))
  assert(h0:FindModifierByName("modifier_wc_npc_oracle_card"):GetModifierSpellAmplify_Percentage() == 40)
  assert(NPCs.applyOracleCard(0, h0, NPCs.KB_ORACLE_CARDS.world))
  assert(h0:FindModifierByName("modifier_wc_npc_oracle_card"):GetModifierBonusStats_Intellect_Percentage() == 150)
  assert(NPCs.applyOracleCard(0, h0, NPCs.KB_ORACLE_CARDS.lovers))
  assert(h0:FindModifierByName("modifier_wc_npc_oracle_card"):GetModifierHealAmplify_PercentageSource() == 40)
  assert(NPCs.applyOracleCard(0, h0, NPCs.KB_ORACLE_CARDS.tower))
  local tm = h0:FindModifierByName("modifier_wc_npc_oracle_card")
  assert(tm:GetModifierIncomingDamageConstant({ damage = 150 }) == -150 and tm.barrier == 250, "Tower barrier must absorb incoming damage")
  now = now + 7.5
  tm:OnIntervalThink()
  assert(tm.barrier == 400, "Tower barrier must recharge to 400 after 7s out of damage")
  assert(NPCs.applyOracleCard(0, h0, NPCs.KB_ORACLE_CARDS.fool))
  assert(NPCs.applyFoolCreepKillBonus(0, 100, h0) == 50, "Fool card must grant +50% bonus gold on direct creep kill")

  -- 11. Timbersaw 5-pine tree trial + Reactive Armor modifier + Lich regen guard + cleanup
  local tTrial = NPCs.startTimberTrial(Hall.npcs.timber:GetAbsOrigin(), Hall.npcs.timber)
  assert(tTrial.active and #tTrial.trees == 5)
  for i = 1, 5 do
   assert(tTrial.trees[i]._model == "models/props_tree/tree_pine_01_heavysnow.vmdl", "Never use frostivus_tree.vmdl for Timbersaw!")
   NPCs.chopTimberTree(i)
  end
  assert(NPCs.state.timberTrial.completed == true and NPCs.state.timberTrial.active == false and next(NPCs.state.timberTrial.trees) == nil)
  assert(NPCs.timberBuyStack(0, 9999, h0) and h0:FindModifierByName("modifier_wc_npc_timber_reactive"):GetModifierPhysicalArmorBonus() == 1.0)
  assert(h0:FindModifierByName("modifier_wc_npc_timber_reactive"):GetModifierConstantHealthRegen() == 1.5)
  assert(NPCs.timberBuyStack(1, 9999, h1) and h1:FindModifierByName("modifier_wc_npc_timber_reactive"):GetModifierConstantHealthRegen() == 0, "Lich modifier_wc_blue MUST block Timber HP regen")

  -- 12. Ogre Magi Strength-Tester trial + buff + real STR/INT swap (1x/visit) clamped >= 1
  local ogreUnit = Hall.npcs.ogre_magi
  NPCs.startOgreTrial(ogreUnit, now)
  assert(ogreUnit:FindModifierByName("modifier_wc_npc_interactable"):GetStackCount() == 1, "Ogre trial must switch interactable modifier to targetable state")
  NPCs.ogreRollMulticast(0, nil, 5, ogreUnit)
  assert(NPCs.state.ogreTrial.completed == true and ogreUnit:FindModifierByName("modifier_wc_npc_interactable"):GetStackCount() == 0, "Completing Ogre trial must restore invulnerable state")
  local str0, int0 = h0:GetBaseStrength(), h0:GetBaseIntellect()
  local okSw, sw = NPCs.ogreCustomStatSwap(0, h0, 20, "str_to_int", { floatRange = function() return 1.5 end, intRange = function() return 20 end })
  assert(okSw and sw.lost == 20 and sw.gained == 30 and h0:GetBaseStrength() == str0 - 20 and h0:GetBaseIntellect() == int0 + 30)
  local okDupSw, errDupSw = NPCs.ogreCustomStatSwap(0, h0, 20, "str_to_int", { floatRange = function() return 1.5 end })
  assert(not okDupSw and errDupSw == "already_used_this_visit", "Ogre custom stat swap must enforce 1-use-per-visit limit")
  NPCs.ogreOnFightComplete()
  local okClamp, swClamp = NPCs.ogreCustomStatSwap(0, h0, 50, "str_to_int", { floatRange = function() return 1.5 end })
  assert(okClamp and h0:GetBaseStrength() == 1 and swClamp.gained <= 75, "Ogre stat swap must clamp never below 1 and cap gain at 75 after visit reset")
  assert(NPCs.ogreBuyBuff(0, h0, 400) and h0:FindModifierByName("modifier_wc_npc_ogre_buff"):GetModifierAttackSpeedBonus_Constant() == 25)

  -- 13. Phoenix 20-hit Supernova trial (win + fail + cleanup) & 1-use lethal save rebirth
  local pWin = NPCs.startPhoenixTrial({ now = now, attackerCount = 4 })
  assert(pWin.active and pWin.hitsLeft == 20 and pWin.eggUnit ~= nil and #pWin.attackers == 4)
  assert(select(1, NPCs.completePhoenixTrial()) == true and NPCs.state.phoenix.saved == true and pWin.eggUnit == nil and #pWin.attackers == 0)

  local pFail = NPCs.startPhoenixTrial({ now = now, attackerCount = 2 })
  for _ = 1, 19 do assert(select(1, NPCs.onPhoenixEggAttacked()) == true) end
  local brokenOk, brokenWhy = NPCs.onPhoenixEggAttacked()
  assert(brokenOk == false and brokenWhy == "egg_broken" and NPCs.state.phoenix.saved == false and #pFail.attackers == 0)

  -- Re-save to test paid self-Supernova lethal intercept + C3 stack/sound/no-regrant/dead-parent guards
  NPCs.startPhoenixTrial({ now = now })
  NPCs.completePhoenixTrial()
  assert(NPCs.phoenixBuySelfSupernova(0, 5000, 1600, h0) == true)
  local ps = h0:FindModifierByName("modifier_wc_npc_phoenix_save")
  assert(ps and ps:GetMinHealth() == 1 and ps:GetStackCount() == 0)
  local enemyDummy = makeEntity("unit", "npc_winter_pinecone", makeVec(0, 0, 0), 3, nextId)
  hitTargets[1] = enemyDummy
  local stoppedParentSfx = {}
  h0.StopSound = function(_, s) stoppedParentSfx[#stoppedParentSfx + 1] = s end
  stoppedSounds = {}
  h0:SetHealth(1)
  ps:OnTakeDamage({ unit = h0, damage = 999 })
  assert(ps._inEgg == true and ps:GetStackCount() == 1 and h0._model == "models/heroes/phoenix/phoenix_egg.vmdl", "Lethal hit must transform hero into phoenix_egg.vmdl and set stack=1")
  assert(NPCs.state.phoenix.selfNovaOwners[0] == nil, "C3: TriggerRebirth must clear selfNovaOwners so syncHeroNpcModifiers never re-grants")
  -- Client-VM check for phoenix_save stack encoding (0 ready, 1 inEgg, 2 used)
  local savedIsServer = rawget(_G, "IsServer")
  rawset(_G, "IsServer", function() return false end)
  local cPs = setmetatable({ _st = 1, GetStackCount = function(s) return s._st end }, { __index = modifier_wc_npc_phoenix_save })
  assert(cPs:GetMinHealth() == 1 and cPs:CheckState()[MODIFIER_STATE_INVULNERABLE] == true, "C3: Client VM stack=1 must reflect inEgg state")
  cPs._st = 2
  assert(cPs:GetMinHealth() == 0 and cPs:CheckState()[MODIFIER_STATE_INVULNERABLE] == nil, "C3: Client VM stack=2 must reflect used state")
  rawset(_G, "IsServer", savedIsServer)
  ps:OnIntervalThink()
  assert(ps._inEgg == false and h0:GetHealth() == h0:GetMaxHealth() and enemyDummy._lastDmg == 300 and h0._mods["modifier_wc_npc_phoenix_save"] == nil, "Rebirth must restore hero model, heal to max, damage enemies, and consume charge")
  assert(#stoppedSounds > 0 and stoppedSounds[1] == "Hero_Phoenix.SuperNova.Begin" and stoppedParentSfx[1] == "Hero_Phoenix.SuperNova.Begin", "C3: _restoreVisuals must stop SuperNova.Begin sound")
  NPCs.syncHeroNpcModifiers(0, h0)
  assert(h0:FindModifierByName("modifier_wc_npc_phoenix_save") == nil, "C3: syncHeroNpcModifiers must NOT re-grant consumed 1-use Phoenix save")
  -- Dead parent must not be healed by OnIntervalThink
  NPCs.startPhoenixTrial({ now = now })
  NPCs.completePhoenixTrial()
  assert(NPCs.phoenixBuySelfSupernova(0, 5000, 1600, h0) == true)
  local psDead = h0:FindModifierByName("modifier_wc_npc_phoenix_save")
  psDead:TriggerRebirth()
  h0._alive = false
  h0:SetHealth(0)
  psDead:OnIntervalThink()
  assert(h0:GetHealth() == 0 and h0:FindModifierByName("modifier_wc_npc_phoenix_save") == nil, "C3: OnIntervalThink must not heal dead parent")
  h0._alive = true
  h0:SetHealth(h0:GetMaxHealth())

  -- 14. Regression suite for C1, C2, C4, C5, M3, M4, M7, M9
  -- C4: Oracle Tower barrier report_max == 0 (Lua truthiness bug) vs report_max == 1
  assert(NPCs.applyOracleCard(0, h0, NPCs.KB_ORACLE_CARDS.tower))
  local tmC4 = h0:FindModifierByName("modifier_wc_npc_oracle_card")
  assert(tmC4:GetModifierIncomingDamageConstant({ report_max = 1, damage = 150 }) == 400 and tmC4.barrier == 400, "C4: report_max=1 must return maxBarrier without consuming")
  assert(tmC4:GetModifierIncomingDamageConstant({ report_max = 0, damage = 150 }) == -150 and tmC4.barrier == 250, "C4: report_max=0 must absorb damage on server")
  rawset(_G, "IsServer", function() return false end)
  assert(tmC4:GetModifierIncomingDamageConstant({ report_max = 1 }) == 400, "C4: Client VM report_max=1 must return maxBarrier")
  assert(tmC4:GetModifierIncomingDamageConstant({ report_max = 0 }) == 250, "C4: Client VM report_max=0 must return current barrier")
  rawset(_G, "IsServer", savedIsServer)

  -- C1: Game-mode UISync.handleNpcAction auth (dead, phase, activeRestNpcs, proximity, test_only, Yaykin server-side)
  NPCs.reset()
  Snowflakes.reset()
  NPCs.state.activeRestNpcs = { "oracle", "mephistopheles", "yaykin" }
  Hall.spawnRestNpcs("game", "left", { "oracle", "mephistopheles", "yaykin" })
  Hall.playerNear = {}
  local gTeam = { [0] = h0 }
  h0:SetAbsOrigin(makeVec(0, 0, 0)) -- far from left room (-4550)
  local gRun = { phase = "fight", act = 1 }
  UISync.init({
   runState = gRun,
   Progression = { state = { act = 1 } },
   Mode = { isTest = function() return false end },
   Economy = Economy, Snowflakes = Snowflakes, NPCs = NPCs, Hall = Hall, team = gTeam,
  })
  local okDeadAct, fbDead = UISync.handleNpcAction(0, { npcId = "oracle", action = "predict", stars = 2 })
  h0._alive = false
  now = now + 1.0
  local okDeadReal, fbDeadReal = UISync.handleNpcAction(0, { npcId = "oracle", action = "predict", stars = 2 })
  assert(not okDeadReal and fbDeadReal.reason == "invalid_hero", "C1: Dead hero must be rejected for NPC actions")
  now = now + 1.0
  local okDeadClose = UISync.handleNpcAction(0, { npcId = "oracle", action = "close" })
  assert(okDeadClose, "C1: Dead hero must still be allowed to close modal")
  h0._alive = true
  assert(not okDeadAct and fbDead.reason == "wrong_phase", "C1: Game mode must reject NPC actions outside rest phase")
  gRun.phase = "rest"
  now = now + 1.0
  local okInactive, fbInactive = UISync.handleNpcAction(0, { npcId = "master", action = "open" })
  assert(not okInactive and fbInactive.reason == "npc_not_active", "C1: Game mode must reject inactive NPC")
  now = now + 1.0
  local okFar, fbFar = UISync.handleNpcAction(0, { npcId = "yaykin", action = "take_egg", double = 1, fightHatch = 1 })
  assert(not okFar and fbFar.reason == "out_of_range", "C1: Game mode must reject out-of-range NPC action")
  local yPos = Hall.getNpcUnit("yaykin"):GetAbsOrigin()
  h0:SetAbsOrigin(makeVec(yPos.x + 100, yPos.y, yPos.z))
  now = now + 1.0
  local okYGame = UISync.handleNpcAction(0, { npcId = "yaykin", action = "take_egg", double = 1, fightHatch = 1 })
  assert(okYGame and NPCs.state.yaykin[0].act == 1 and NPCs.state.yaykin[0].doubled == false and NPCs.state.yaykin[0].fightMode == false,
   "C1: Game-mode yaykin take_egg must ignore client double/fightHatch and derive act=1 server-side")
  -- yaykinTakeEgg refuses overwrite while active/broken/unsettled
  local yDup, yDupErr = NPCs.yaykinTakeEgg(0, 2, true, h0)
  assert(yDup == nil and yDupErr == "already_has_egg", "C1: yaykinTakeEgg must refuse while hasEgg=true")
  NPCs.yaykinOnHeroDeath(0, h0)
  local yBrk, yBrkErr = NPCs.yaykinTakeEgg(0, 2, true, h0)
  assert(yBrk == nil and yBrkErr == "egg_broken_pending_settle", "C1: yaykinTakeEgg must refuse while broken=true")
  -- test_only gates in game mode
  local mPos = Hall.getNpcUnit("mephistopheles"):GetAbsOrigin()
  h0:SetAbsOrigin(makeVec(mPos.x + 50, mPos.y, mPos.z))
  now = now + 1.0
  local okMRoll, fbMRoll = UISync.handleNpcAction(0, { npcId = "mephistopheles", action = "roll" })
  assert(not okMRoll and fbMRoll.reason == "test_only", "C1: mephistopheles roll must be test_only")
  Hall.spawnRestNpcs("game", "left", { "timber", "ogre_magi" })
  local tUnitPos = Hall.getNpcUnit("timber"):GetAbsOrigin()
  NPCs.startTimberTrial(tUnitPos, Hall.getNpcUnit("timber"))
  h0:SetAbsOrigin(makeVec(tUnitPos.x + 50, tUnitPos.y, tUnitPos.z))
  now = now + 1.0
  local okTChop, fbTChop = UISync.handleNpcAction(0, { npcId = "timber", action = "chop_tree", idx = 1 })
  assert(not okTChop and fbTChop.reason == "test_only", "C1: timber chop_tree must be test_only")
  NPCs.cleanupTimberTrial()
  local oUnitPos = Hall.getNpcUnit("ogre_magi"):GetAbsOrigin()
  NPCs.startOgreTrial(Hall.getNpcUnit("ogre_magi"), now)
  h0:SetAbsOrigin(makeVec(oUnitPos.x + 50, oUnitPos.y, oUnitPos.z))
  now = now + 1.0
  local okORoll, fbORoll = UISync.handleNpcAction(0, { npcId = "ogre_magi", action = "roll_multicast" })
  assert(not okORoll and fbORoll.reason == "test_only", "C1: ogre_magi roll_multicast must be test_only")
  NPCs.cleanupOgreTrial()

  -- M7: game-mode Hall.spawnRestNpcs preserves Yaykin egg Z offset relative to spec.z
  local spawnedY = Hall.spawnRestNpcs("game", "bottom", { "yaykin" })
  assert(#spawnedY == 1 and #Hall.npcProps == 2)
  assert(Hall.npcProps[1]._model == "models/props_winter/nest_01.vmdl" and Hall.npcProps[1]:GetAbsOrigin().z == -96)
  assert(Hall.npcProps[2]._model == "models/props_winter/egg.vmdl" and Hall.npcProps[2]:GetAbsOrigin().z == -82, "M7: egg prop must keep +14 Z offset above nest in game mode")

  -- C2, C5 & M9: Ground-drop sellItem, Master destroy physical removal, escrow fill cap & full-inv claim, missingSince across all Master services
  Snowflakes.reset()
  NPCs.reset()
  for slot = 0, 14 do h0._slots[slot] = nil end
  local dropIt = h0:AddItemByName("item_broadsword")
  local dropRec = Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_sven_1", "common"), { entindex = dropIt:entindex(), maxSockets = 2 })
  dropRec.missingSince = now
  local preGoldC2 = h0:GetGold()
  assert(Economy.sellItem(0, dropRec.uid, h0, Snowflakes).ok == false and h0:GetGold() == preGoldC2, "C2: sellItem must reject missingSince item")
  local okEscMiss, errEscMiss = NPCs.escrowMasterItem(0, dropRec.uid, h0)
  assert(not okEscMiss and errEscMiss == "item_not_in_inventory", "C2: escrowMasterItem must reject missingSince item")
  for _, svc in ipairs({ "delete", "extract", "replace", "destroy", "copy", "fill" }) do
   local okMM, errMM = NPCs.useMasterService(0, svc, { itemUid = dropRec.uid, socketIdx = 1, hero = h0, heroCtx = { hero = "sven" } })
   assert(not okMM and errMM == "item_not_in_inventory", "M9: Master " .. svc .. " must reject missingSince item")
  end
  dropRec.missingSince = nil
  h0._slots[0] = nil -- simulate item vanished from slots 0..14
  assert(Economy.sellItem(0, dropRec.uid, h0, Snowflakes).reason == "item_not_in_inventory" and h0:GetGold() == preGoldC2, "C2: sellItem must reject missing liveItem")
  assert(select(2, NPCs.useMasterService(0, "destroy", { itemUid = dropRec.uid, hero = h0 })) == "item_not_in_inventory", "C5: Master destroy must fail closed if liveItem missing")
  h0._slots[0] = dropIt
  local origRem = h0.RemoveItem
  h0.RemoveItem = function() return false end
  assert(Economy.sellItem(0, dropRec.uid, h0, Snowflakes).reason == "remove_item_failed" and h0:GetGold() == preGoldC2, "C2: sellItem must fail if RemoveItem returns false")
  assert(select(2, NPCs.useMasterService(0, "destroy", { itemUid = dropRec.uid, hero = h0 })) == "remove_item_failed" and #Snowflakes.getStash(0) == 0, "C5: Master destroy must fail before stashing if RemoveItem fails")
  h0.RemoveItem = function() error("remove_boom") end
  assert(Economy.sellItem(0, dropRec.uid, h0, Snowflakes).reason == "remove_item_failed" and h0:GetGold() == preGoldC2, "C2: sellItem must fail cleanly if RemoveItem throws")
  h0.RemoveItem = origRem
  assert(select(1, NPCs.useMasterService(0, "destroy", { itemUid = dropRec.uid, hero = h0 })) == true and h0:GetItemInSlot(0) == nil and #Snowflakes.getStash(0) == 1, "C5: Master destroy must remove physical item and stash sockets")
  -- Escrow fill 1x/visit gate + claimMasterEscrow keeps items when inventory full
  local e1It = h0:AddItemByName("item_gloves")
  local e1Rec = Snowflakes.registerItem(0, "item_gloves", nil, { entindex = e1It:entindex(), maxSockets = 2 })
  local e2It = h0:AddItemByName("item_robe")
  local e2Rec = Snowflakes.registerItem(0, "item_robe", nil, { entindex = e2It:entindex(), maxSockets = 2 })
  assert(select(1, NPCs.escrowMasterItem(0, e1Rec.uid, h0)) == true)
  local okE2, errE2 = NPCs.escrowMasterItem(0, e2Rec.uid, h0)
  assert(not okE2 and errE2 == "already_used_this_visit", "C5: escrowMasterItem must enforce masterUsed.fill 1x/visit cap")
  for slot = 0, 5 do h0._slots[slot] = { _ent = 9900 + slot, IsNull = function() return false end, entindex = function() return 9900 + slot end } end
  local fullClaimCnt = NPCs.claimMasterEscrow(0, h0, RNG.newStream(11, "npc"))
  assert(fullClaimCnt == 0 and #NPCs.state.masterEscrow[0] == 1, "C5: claimMasterEscrow must retain entry when AddItemByName returns nil")
  h0._slots[0] = nil
  local okClaimCnt = NPCs.claimMasterEscrow(0, h0, RNG.newStream(11, "npc"))
  assert(okClaimCnt == 1 and #NPCs.state.masterEscrow[0] == 0 and Snowflakes.playerItems[0][e1Rec.uid] ~= nil, "C5: claimMasterEscrow must reclaim once slot frees up")

  -- M3: Mephistopheles skips wide_reach for all heroes and Lich-distorted deals for modifier_wc_blue
  local lichSkipSet = { magic_ward = true, arcane_surge = true, vital_mending = true, titan_bulk = true }
  for seed = 1, 20 do
   local vNorm = NPCs.rollMephistoVisit(0, RNG.newStream(seed, "npc"), h0)
   for _, d in ipairs(vNorm.offers) do
    assert(d.id ~= "wide_reach", "M3: rollMephistoVisit must skip unimplemented wide_reach")
   end
   local vLich = NPCs.rollMephistoVisit(1, RNG.newStream(seed, "npc"), h1)
   for _, d in ipairs(vLich.offers) do
    assert(d.id ~= "wide_reach" and not lichSkipSet[d.id], "M3: rollMephistoVisit must skip Lich-distorted deal " .. tostring(d.id))
   end
  end

  -- M4: NPCs.tickTrials completes Phoenix trial on timeout & cleans up Ogre trial on timeout
  NPCs.startPhoenixTrial({ now = 200, duration = 12, attackerCount = 0 })
  NPCs.startOgreTrial(Hall.npcs.ogre_magi, 200)
  NPCs.tickTrials(205)
  assert(NPCs.state.phoenix.active == true and NPCs.state.ogreTrial.active == true)
  NPCs.tickTrials(213)
  assert(NPCs.state.phoenix.active == false and NPCs.state.phoenix.saved == true, "M4: tickTrials must complete Phoenix trial at endsAt")
  assert(NPCs.state.ogreTrial.active == true, "M4: Ogre trial lasts 20s")
  NPCs.tickTrials(221)
  assert(NPCs.state.ogreTrial.active == false, "M4: tickTrials must clean up Ogre trial at endsAt")

  Hall.cleanupRestNpcs()
  NPCs.cleanupAllTrials()
 end)

 restore()
 if not okAll then error(errAll) end
 print("[WC] Track 2R merchants & NPCs black-box regression suite PASSED")
end

-- Execute immediately when run standalone via CLI; return runner when require()d.
if type(arg) == "table" and arg[0] and tostring(arg[0]):find("check_merchants_npcs_r7%.lua") then
 run()
end
return run
