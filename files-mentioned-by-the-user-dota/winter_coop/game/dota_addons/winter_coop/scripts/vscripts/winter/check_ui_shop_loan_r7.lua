-- Self-contained Lua 5.1 / LuaJIT behavioral test suite for Playtest Package 4 Track 3:
-- Economy (purchaseHeart, numeric UID sorting, targeted amp/cleanse, stash insertion, Opus M1/M2/M3),
-- NPCs (Wheel of Fortune immediate 4th slot + pending consumption, Ogre 40/30/20/7/3, Fool nil/dead guard, Opus M6 Yaykin & Star),
-- Faceless Void (loanState scar math, takeLoan clamping, backward-compatible R.loan string),
-- Gifts (scepter/shard/slots with no cancelled R7 Pulse text, G.hudData),
-- and UISync (all 8 C2S events, guards, NetTable delta dedup, feedback events).
-- Exposes `return { run = function() ... end }` and restores all _G and package.loaded entries on exit.

local function runInner()
 local savedGlobals = {}
 local savedMeta = getmetatable(_G)
 local savedLoaded = {}
 for k, v in pairs(_G) do savedGlobals[k] = v end
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local function restoreAll()
  setmetatable(_G, nil)
  for k in pairs(_G) do
   if savedGlobals[k] == nil then rawset(_G, k, nil) end
  end
  for k, v in pairs(savedGlobals) do
   if rawget(_G, k) ~= v then rawset(_G, k, v) end
  end
  setmetatable(_G, savedMeta)
  for k in pairs(package.loaded) do
   if savedLoaded[k] == nil then package.loaded[k] = nil end
  end
  for k, v in pairs(savedLoaded) do
   if package.loaded[k] ~= v then package.loaded[k] = v end
  end
 end

 local ok, err = pcall(function()
  setmetatable(_G, nil)
  for k in pairs(package.loaded) do
   if k:match("^winter%.") or k:match("^wc_") or k:match("^modifier_") then
    package.loaded[k] = nil
   end
  end

  local simTime = 100.0
  local isPaused = false
  local netTables = {}
  local netPushCount = 0
  local registeredListeners = {}
  local sentToPlayer = {}
  local players = {}

  rawset(_G, "IsServer", function() return true end)
  rawset(_G, "IsClient", function() return false end)
  rawset(_G, "IsValidEntity", function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end)
  rawset(_G, "class", function(base) return base or {} end)
  rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
  rawset(_G, "DOTA_TEAM_BADGUYS", 3)
  rawset(_G, "DOTA_ModifyGold_Unspecified", 0)
  rawset(_G, "DOTA_ModifyGold_PurchaseItem", 11)
  rawset(_G, "DOTA_RUNE_REGENERATION", 4)
  rawset(_G, "DOTA_RUNE_HASTE", 1)
  rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
  rawset(_G, "MODIFIER_PROPERTY_AVOID_DAMAGE", 1)
  rawset(_G, "MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE", 2)
  rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 3)
  rawset(_G, "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT", 4)
  rawset(_G, "MODIFIER_PROPERTY_MIN_HEALTH", 5)
  rawset(_G, "MODIFIER_EVENT_ON_TAKEDAMAGE", 6)
  rawset(_G, "MODIFIER_EVENT_ON_HEALTH_GAINED", 7)
  rawset(_G, "MODIFIER_STATE_NO_HEALTH_BAR", 8)
  rawset(_G, "MODIFIER_STATE_NOT_ON_MINIMAP", 9)
  rawset(_G, "MODIFIER_STATE_ATTACK_IMMUNE", 10)
  rawset(_G, "MODIFIER_STATE_INVULNERABLE", 11)
  rawset(_G, "MODIFIER_STATE_UNSELECTABLE", 12)
  rawset(_G, "MODIFIER_STATE_COMMAND_RESTRICTED", 13)
  rawset(_G, "MODIFIER_STATE_ROOTED", 14)
  rawset(_G, "MODIFIER_STATE_NO_UNIT_COLLISION", 15)
  rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
  rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 2)
  rawset(_G, "PrecacheResource", function() end)
  rawset(_G, "PrecacheUnitByNameSync", function() end)
  rawset(_G, "PrecacheItemByNameSync", function() end)
  rawset(_G, "LinkLuaModifier", function() end)
  rawset(_G, "ListenToGameEvent", function() return 1 end)
  rawset(_G, "UTIL_Remove", function(u) if u then u._null = true end end)
  rawset(_G, "Vector", function(x, y, z)
   local v = { x = x or 0, y = y or 0, z = z or 0 }
   return setmetatable(v, {
    __add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end,
    __sub = function(a, b) return Vector(a.x - b.x, a.y - b.y, a.z - b.z) end,
    Length2D = function(a) return math.sqrt(a.x * a.x + a.y * a.y) end,
   })
  end)
  rawset(_G, "GameRules", {
   GetGameTime = function() return simTime end,
   IsGamePaused = function() return isPaused end,
  })
  rawset(_G, "CustomNetTables", {
   SetTableValue = function(_, tbl, key, val)
    netPushCount = netPushCount + 1
    netTables[tbl] = netTables[tbl] or {}
    netTables[tbl][key] = val
   end,
   GetTableValue = function(_, tbl, key)
    return netTables[tbl] and netTables[tbl][key] or nil
   end,
  })
  rawset(_G, "CustomGameEventManager", {
   RegisterListener = function(_, name, fn)
    registeredListeners[name] = fn
    return 1
   end,
   Send_ServerToPlayer = function(_, player, evName, payload)
    sentToPlayer[#sentToPlayer + 1] = { pid = player._pid, event = evName, payload = payload }
   end,
   Send_ServerToAllClients = function() end,
  })
  rawset(_G, "PlayerResource", {
   GetPlayer = function(_, pid) return players[pid] end,
  })

  local function lastFeedbackFor(pid)
   for i = #sentToPlayer, 1, -1 do
    local e = sentToPlayer[i]
    if e.pid == pid and e.event == "wc_ui_feedback" then return e.payload end
   end
   return nil
  end

  local function makeHero(opts)
   opts = opts or {}
   local pid = opts.pid or 0
   players[pid] = { _pid = pid }
   local h = {
    _pid = pid,
    _name = opts.name or "npc_dota_hero_sven",
    _team = opts.team or DOTA_TEAM_GOODGUYS,
    _pos = Vector(0, 0, 128),
    _hp = opts.hp or 1000,
    _maxHp = opts.maxHp or 1000,
    _mp = opts.mp or 400,
    _maxMp = opts.maxMp or 400,
    _level = opts.level or 18,
    _gold = opts.gold or 0,
    _alive = opts.alive ~= false,
    _null = false,
    _scepter = opts.scepter == true,
    _mods = {},
    _items = {},
    _spentLog = {},
   }
   if opts.shard then h._mods["modifier_item_aghanims_shard"] = true end
   function h:IsNull() return self._null end
   function h:IsAlive() return self._alive and not self._null end
   function h:entindex() return self._pid + 1 end
   function h:GetPlayerOwnerID() return self._pid end
   function h:GetUnitName() return self._name end
   function h:GetTeamNumber() return self._team end
   function h:GetAbsOrigin() return self._pos end
   function h:GetLevel() return self._level end
   function h:GetHealth() return self._hp end
   function h:GetMaxHealth() return self._maxHp end
   function h:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
   function h:Heal(v) self:SetHealth(self._hp + (v or 0)) end
   function h:GetMana() return self._mp end
   function h:GetMaxMana() return self._maxMp end
   function h:SetMana(v) self._mp = math.max(0, math.min(self._maxMp, v)) end
   function h:GetGold() return self._gold end
   function h:HasScepter() return self._scepter end
   function h:HasModifier(n) return self._mods[n] ~= nil end
   function h:ModifyGold(d, _, reason)
    self._gold = math.max(0, self._gold + (d or 0))
    self._spentLog[#self._spentLog + 1] = { method = "ModifyGold", delta = d, reason = reason }
   end
   if opts.useSpendGold ~= false then
    function h:SpendGold(amt, reason)
     self._gold = math.max(0, self._gold - (amt or 0))
     self._spentLog[#self._spentLog + 1] = { method = "SpendGold", delta = -(amt or 0), reason = reason }
    end
   end
   function h:AddItemByName(name)
    if self._addItemFail then return nil end
    local it = { name = name }
    self._items[#self._items + 1] = it
    return it
   end
   function h:RemoveItem(it)
    for i = #self._items, 1, -1 do
     if self._items[i] == it then table.remove(self._items, i) return true end
    end
    return false
   end
   return h
  end

  local C = require("winter.ui_contract")
  local Mode = require("winter.mode_cfg")
  local Run = require("winter.run")
  local RNG = require("winter.rng")
  local Snowflakes = require("winter.snowflakes")
  local CommonGifts = require("winter.common_gifts")
  local Economy = require("winter.economy")
  local NPCs = require("winter.npcs")
  local Progression = require("winter.progression")
  local UISync = require("winter.ui_sync")

  local savedMode = Mode.current
  Mode.current = "game"

  -- ----------------------------------------------------------------------
  -- (a) Economy.purchaseHeart
  -- ----------------------------------------------------------------------
  local runState = Run.new()
  runState.phase = "rest"
  local hHero = makeHero({ pid = 0, gold = 799 })
  Run.setHearts(runState, 0, 3)

  local okLow, errLow = Economy.purchaseHeart(0, hHero, runState, Run)
  assert(okLow == false and errLow == "not_enough_gold" and hHero:GetGold() == 799 and Run.hearts(runState, 0) == 3,
   "purchaseHeart must reject < 800g without deducting gold")

  hHero:ModifyGold(1, true, 0) -- 800g
  local okH1, resH1 = Economy.purchaseHeart(0, hHero, runState, Run)
  assert(okH1 == true and resH1.hearts == 4 and resH1.cost == 800 and hHero:GetGold() == 0 and Run.hearts(runState, 0) == 4,
   "purchaseHeart must buy heart 3 -> 4 for 800g")

  Run.setHearts(runState, 0, 5)
  hHero:ModifyGold(1000, true, 0)
  local okMax, errMax = Economy.purchaseHeart(0, hHero, runState, Run)
  assert(okMax == false and errMax == "max_hearts" and hHero:GetGold() == 1000 and Run.hearts(runState, 0) == 5,
   "purchaseHeart must reject hearts >= 5 without deducting gold")

  -- Wrong hero owner check (Opus M3)
  local otherHero = makeHero({ pid = 9, gold = 2000 })
  local okOwn, errOwn = Economy.purchaseHeart(0, otherHero, runState, Run)
  assert(okOwn == false and errOwn == "wrong_hero_owner" and otherHero:GetGold() == 2000,
   "purchaseHeart must reject mismatched hero owner")

  -- ----------------------------------------------------------------------
  -- (b) Economy.purchaseShopSlot: numeric UID sort, targeted amp/cleanse,
  --     stash insertion, and Opus M1/M2/M3 atomicity guards
  -- ----------------------------------------------------------------------
  Economy.reset()
  Snowflakes.reset()
  local shop = Economy.generateShop(0, 1, { hero = "sven" }, {}, RNG.newStream(101, "eco"))
  local pHero = makeHero({ pid = 0, gold = 5000 })

  -- Numeric UID ordering: create it_2 (defect) and it_10 (defect); auto-select MUST pick it_2 before it_10!
  local defId = Snowflakes.Data.DEFECTS[1].id
  Snowflakes.playerItems[0] = {
   it_10 = { uid = "it_10", itemName = "item_chainmail", passiveAmpPct = 0, sockets = { Snowflakes.createInstance("sf_sven_1", "common", defId) } },
   it_2  = { uid = "it_2",  itemName = "item_broadsword", passiveAmpPct = 0, sockets = { Snowflakes.createInstance("sf_sven_1", "common", defId) } },
  }
  shop.specials[1] = { kind = "defect_remover", label = "Cleanse", price = 100, locked = false, purchased = false }
  local resAutoCleanse = Economy.purchaseShopSlot(0, 1, pHero, "specials")
  assert(resAutoCleanse.ok == true and resAutoCleanse.snowflakeItem.uid == "it_2",
   "Numeric UID sort must pick it_2 before it_10 (got " .. tostring(resAutoCleanse.snowflakeItem and resAutoCleanse.snowflakeItem.uid) .. ")")
  assert(Snowflakes.playerItems[0].it_2.sockets[1].defect == nil and Snowflakes.playerItems[0].it_10.sockets[1].defect ~= nil)

  -- Targeted defect_remover on specific item + socket index (via Track 3 prompt 7-arg signature too!)
  Snowflakes.playerItems[0].it_10.sockets[2] = Snowflakes.createInstance("sf_sven_2", "rare", defId)
  shop.specials[2] = { kind = "defect_remover", label = "Cleanse 2", price = 100, locked = false, purchased = false }
  local resTargCleanse = Economy.purchaseShopSlot(0, "specials", 2, pHero, Snowflakes, "it_10", 2)
  assert(resTargCleanse.ok == true and Snowflakes.playerItems[0].it_10.sockets[2].defect == nil and Snowflakes.playerItems[0].it_10.sockets[1].defect ~= nil,
   "Targeted defect_remover must cleanse only specified item+socket")

  -- Targeted passive_amp + Opus M3 socketless item exclusion
  Snowflakes.playerItems[0].it_1 = { uid = "it_1", itemName = "item_gloves", passiveAmpPct = 0, sockets = {} }
  shop.specials[3] = { kind = "passive_amp", rarity = "rare", ampPct = 20, label = "Amp", price = 100, locked = false, purchased = false }
  local resNoSockAmp = Economy.purchaseShopSlot(0, 3, pHero, "specials", { targetItemUid = "it_1" })
  assert(resNoSockAmp.ok == false and resNoSockAmp.reason == "no_eligible_item" and pHero:GetGold() == 4800,
   "Opus M3: socketless item must NOT accept passive_amp")
  local resTargAmp = Economy.purchaseShopSlot(0, 3, pHero, "specials", { targetItemUid = "it_10" })
  assert(resTargAmp.ok == true and resTargAmp.snowflakeItem.uid == "it_10" and Snowflakes.playerItems[0].it_10.passiveAmpPct > 0 and Snowflakes.playerItems[0].it_1.passiveAmpPct == 0,
   "Targeted passive_amp must upgrade only it_10")

  -- Opus M2: unknown special offer kind rejected before spending gold
  local goldBeforeM2 = pHero:GetGold()
  shop.specials[4] = { kind = "bogus_exploit", label = "Bad", price = 50, locked = false, purchased = false }
  local resM2 = Economy.purchaseShopSlot(0, 4, pHero, "specials")
  assert(resM2.ok == false and resM2.reason == "unknown_offer_kind" and pHero:GetGold() == goldBeforeM2 and not shop.specials[4].purchased,
   "Opus M2: unknown special offer kind must fail before spending gold")

  -- Opus M3: buying Shard/Scepter from specials must NOT register fake socketable item
  local itemsCountBefore = 0
  for _ in pairs(Snowflakes.playerItems[0]) do itemsCountBefore = itemsCountBefore + 1 end
  shop.specials[5] = { kind = "shard", itemName = "item_aghanims_shard", label = "Shard", price = 200, locked = false, purchased = false }
  local resShard = Economy.purchaseShopSlot(0, 5, pHero, "specials")
  local itemsCountAfter = 0
  for _ in pairs(Snowflakes.playerItems[0]) do itemsCountAfter = itemsCountAfter + 1 end
  assert(resShard.ok == true and resShard.snowflakeItem == nil and itemsCountAfter == itemsCountBefore,
   "Opus M3: Shard from specials must NOT register in Snowflakes.playerItems")

  -- Opus M3: buying a clean socketless component from columns DOES register (for future socketing)
  shop.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 100, varianceTag = "normal", socket = nil, socketTag = "empty", locked = false, purchased = false }
  local resCleanComp = Economy.purchaseShopSlot(0, 1, pHero, "columns")
  assert(resCleanComp.ok == true and resCleanComp.snowflakeItem ~= nil and #resCleanComp.snowflakeItem.sockets == 0,
   "Opus M3: clean component bought from columns must register with empty sockets for later socketing")

  -- Opus M1: mock snowMod with stash + applyToHero + throw/false rollback tests
  local stashLog = {}
  local applyToHeroCalls = 0
  local failStashMode = nil
  local mockSnow = {
   playerItems = Snowflakes.playerItems,
   createInstance = Snowflakes.createInstance,
   registerItem = Snowflakes.registerItem,
   applyPassiveAmplifier = Snowflakes.applyPassiveAmplifier,
   removeDefect = Snowflakes.removeDefect,
   getStash = function() return stashLog end,
   addToStash = function(_, entry)
    if failStashMode == "false" then return false end
    if failStashMode == "throw" then error("boom_stash") end
    local copy = { uid = "st_" .. (#stashLog + 1), flakeId = entry.flakeId, rarity = entry.rarity, label = entry.label }
    stashLog[#stashLog + 1] = copy
    return copy
   end,
   socketFromStash = function(pid, stashUid, targetUid)
    for i, st in ipairs(stashLog) do
     if st.uid == stashUid then
      local item = Snowflakes.playerItems[pid] and Snowflakes.playerItems[pid][targetUid]
      if not item then return false, "invalid_target" end
      table.remove(stashLog, i)
      item.sockets[#item.sockets + 1] = Snowflakes.createInstance(st.flakeId, st.rarity, nil)
      return true, item
     end
    end
    return false, "missing_stash"
   end,
   applyToHero = function() applyToHeroCalls = applyToHeroCalls + 1 end,
  }
  shop.specials[6] = { kind = "snowflake", flakeId = "sf_sven_1", rarity = "epic", label = "Epic Flake", price = 300, locked = false, purchased = false }
  local gPre = pHero:GetGold()
  failStashMode = "false"
  local resStFail = Economy.purchaseShopSlot(0, 6, pHero, "specials", { snowMod = mockSnow })
  assert(resStFail.ok == false and resStFail.reason == "stash_add_failed" and pHero:GetGold() == gPre and not shop.specials[6].purchased,
   "Opus M1: addToStash returning false must refund gold and leave slot unbought")
  failStashMode = "throw"
  local resStThrow = Economy.purchaseShopSlot(0, 6, pHero, "specials", { snowMod = mockSnow })
  assert(resStThrow.ok == false and resStThrow.reason == "apply_error" and pHero:GetGold() == gPre and not shop.specials[6].purchased,
   "Opus M1: addToStash throwing must refund gold and leave slot unbought")
  failStashMode = nil
  local resStOk = Economy.purchaseShopSlot(0, 6, pHero, "specials", { snowMod = mockSnow })
  assert(resStOk.ok == true and #stashLog == 1 and resStOk.stashEntry.uid == "st_1" and pHero:GetGold() == gPre - 300,
   "Snowflake purchase must insert into Snowflakes stash when addToStash exists")

  -- Opus M1: missing effect handler checked BEFORE spending gold
  local noHandlerSnow = { playerItems = Snowflakes.playerItems }
  shop.specials[7] = { kind = "passive_amp", rarity = "rare", ampPct = 10, label = "Amp", price = 50, locked = false, purchased = false }
  local gNoH = pHero:GetGold()
  local resNoH = Economy.purchaseShopSlot(0, 7, pHero, "specials", { snowMod = noHandlerSnow })
  assert(resNoH.ok == false and resNoH.reason == "missing_effect_handler" and pHero:GetGold() == gNoH and not shop.specials[7].purchased,
   "Opus M1: missing applyPassiveAmplifier must fail before spending gold")

  -- ----------------------------------------------------------------------
  -- (c) NPCs: Wheel of Fortune immediate 4th slot + pending consumption,
  --     Ogre weights 40/30/20/7/3, Fool nil/dead guard, Opus M6 Yaykin & Star
  -- ----------------------------------------------------------------------
  NPCs.reset()
  Economy.reset()
  -- Ogre weights exact check
  local wSum = 0
  local expectedW = { 40, 30, 20, 7, 3 }
  assert(NPCs.OGRE_MULT_WEIGHTS and #NPCs.OGRE_MULT_WEIGHTS == 5, "OGRE_MULT_WEIGHTS must have 5 entries")
  for i, entry in ipairs(NPCs.OGRE_MULT_WEIGHTS) do
   assert(entry.m == i and entry.weight == expectedW[i], "Ogre weight mismatch at x" .. i .. ": got " .. tostring(entry.weight))
   wSum = wSum + entry.weight
  end
  assert(wSum == 100, "Ogre weights must sum to 100 (got " .. wSum .. ")")

  local function findCard(id)
   for _, c in ipairs(NPCs.ORACLE_CARDS) do if c.id == id then return c end end
   error("missing card " .. tostring(id))
  end

  -- Wheel of Fortune WITH active shop: immediately unlocks 4th special slot & does NOT double-pending
  local activeShop = Economy.generateShop(0, 1, { hero = "sven" }, {}, RNG.newStream(202, "eco"))
  assert(#activeShop.specials == 3)
  local okW1, dW1 = NPCs.applyOracleCard(0, pHero, findCard("wheel_of_fortune"), runState, Run)
  assert(okW1 and dW1.shopUpdated == true and #Economy.shops[0].specials == 4 and Economy.shops[0].specials[4] ~= nil,
   "Wheel of Fortune must immediately roll 4th special slot in active shop")
  assert((NPCs.state.oracle[0].pendingExtraSpecialSlots or 0) == 0 and (NPCs.state.oracle[0].pendingFreeRerolls or 0) == 0,
   "Applied active-shop Wheel of Fortune must not double-queue pending bonuses")

  -- Wheel of Fortune WITHOUT active shop: queues pending bonuses consumed by next generateShop
  local okW2, dW2 = NPCs.applyOracleCard(5, nil, findCard("wheel_of_fortune"), runState, Run)
  assert(okW2 and dW2.shopUpdated == false and NPCs.state.oracle[5].pendingFreeRerolls == 2 and NPCs.state.oracle[5].pendingExtraSpecialSlots == 1)
  local consumedShop = Economy.generateShop(5, 1, { hero = "sven" }, {}, RNG.newStream(203, "eco"))
  assert(consumedShop.freeRerollsLeft >= 2 and consumedShop.extraSpecialSlots == 1 and #consumedShop.specials == 4,
   "generateShop must consume pending Oracle Wheel bonuses and roll 4 specials")
  assert(NPCs.state.oracle[5].pendingFreeRerolls == 0 and NPCs.state.oracle[5].pendingExtraSpecialSlots == 0,
   "Pending Oracle bonuses must clear to 0 once consumed")

  -- Fool safe with nil / dead hero
  NPCs.applyOracleCard(0, pHero, findCard("the_fool"), runState, Run)
  assert(NPCs.applyFoolCreepKillBonus(0, 100, nil) == 50)
  assert(NPCs.applyFoolCreepKillBonus(nil, 100, nil) == 0)
  local deadHero = makeHero({ pid = 0, alive = false })
  assert(NPCs.applyFoolCreepKillBonus(0, 100, deadHero) == 0, "Dead hero must return 0 Fool bonus safely")

  -- Opus M6: Yaykin fail-closed on nil/false; Star only reports goldGranted when valid hero received gold
  NPCs.yaykinTakeEgg(7, 1, false)
  local yNil, yWhy = NPCs.yaykinSettle(7)
  assert(yNil == 0 and yWhy == "not_boss_stage" and not NPCs.state.yaykin[7].settled, "Opus M6: nil isBossStage must fail closed")
  assert(NPCs.yaykinSettle(7, true) == 3000)
  Run.setHearts(runState, 7, Run.config.maxHearts)
  local okStarNil, dStarNil = NPCs.applyOracleCard(7, nil, findCard("the_star"), runState, Run)
  assert(okStarNil and dStarNil.grantedHeart == false and dStarNil.goldGranted == 0,
   "Opus M6: Star must report goldGranted=0 when no valid hero exists to receive gold")

  -- ----------------------------------------------------------------------
  -- (d) Faceless Void loanState, takeLoan clamping, R.loan string compat,
  --     and Gifts.hudData / G.sync R7 labels
  -- ----------------------------------------------------------------------
  Progression.buildCampaign(RNG.newStream(77, "dir"))
  local voidRun = Run.new()
  voidRun.phase = "rest"
  voidRun.campaign = true
  voidRun.round = 1
  local vHero = makeHero({ pid = 2, name = "npc_dota_hero_faceless_void", gold = 100, scepter = true, shard = true })
  local mockR = {
   game = voidRun,
   config = { void = { chance = 15, extend = 2, speed = 12, per = 45, copies = 2, life = 8, interval = 4, landing = 0.25, wave = 950, rate = 760, stop = 0.25, cd = 0.18, slow = 0.45, zone = 550, duration = 6 } },
   modules = {},
   spells = {},
   X = {
    valid = function(u) return u and (not u.IsNull or not u:IsNull()) end,
    live = function(u) return u and (not u.IsNull or not u:IsNull()) and u:IsAlive() end,
    log = function() end,
    now = function() return simTime end,
   },
   mod = function() return {} end,
   skill = function() return {} end,
   buff = function() return { SetStackCount = function() end } end,
   swap = function() end,
   call = function(m, method)
    local t = m and m.kind and package.loaded["winter.roster"].modules[m.kind]
    if t and t[method] then return t[method](m, nil, m.h, m.on) end
   end,
  }
  require("winter.faceless_void")(mockR)
  local V = mockR.modules.faceless_void
  local voidMod = { kind = "faceless_void", h = vHero, on = { 1, 0, 1, 1 }, limit = 4, stance = 1, power = false, temp = {}, perm = 0 }
  voidRun.credits = { [2] = { scars = 2 } }
  local lState = V.loanState(voidMod)
  assert(lState.eligibleHero == 1 and lState.giftEnabled == 1 and lState.canTakeNow == 1, "Void loanState must allow rest loan")
  assert(lState.maxAmount == Economy.CFG.fightBudgets[1], "Void maxAmount must match dynamic stage fightBudget (got " .. tostring(lState.maxAmount) .. ")")
  assert(lState.scars == 2 and lState.cdMultPct == 156 and lState.speedScalePct == 56, "Scar math mismatch: " .. tostring(lState.cdMultPct) .. "/" .. tostring(lState.speedScalePct))

  -- Clamped takeLoan(m, 500)
  local okLoan, resLoan = mockR.takeLoan(voidMod, 500)
  assert(okLoan == true and resLoan.debt == 500 and vHero:GetGold() == 600, "takeLoan(500) must grant 500g")
  assert(type(mockR.loan(voidMod)) == "string", "R.loan must remain string-returning for -wc loan compatibility")

  -- Clamped takeLoan(m, 99999) defaults to maxAmount in new round
  voidRun.credits[2].debt = nil
  voidRun.round = 2
  Progression.state.stageIndex = 2
  local msgLoan = mockR.loan(voidMod)
  assert(type(msgLoan) == "string" and msgLoan:find("1900", 1, true), "R.loan(m) with nil amount must grant full next round ceiling (1900), got: " .. tostring(msgLoan))

  -- Stub Gifts.hudData for UISync + test real winter.gifts slot metadata has no cancelled R7 Pulse text
  package.loaded["winter.roster"] = mockR
  package.loaded["winter.third"] = { B = { discount = function() return 0 end }, J = {}, sync = function() end, status = function() return nil end }
  package.loaded["winter.second"] = { limit = {}, cfg = {}, sync = function() end, status = function() return nil end }
  package.loaded["winter.pack"] = { attack = function() end, landed = function() end, tick = function() end, sync = function() end }
  local Gifts = require("winter.gifts")
  Gifts.mods = { [2] = voidMod, [0] = { kind = "sven", h = pHero, on = { 1, 1, 0, 0 }, limit = 4, stance = 1, power = false, temp = {}, perm = 0 } }
  local voidSlots = Gifts.buildSlots("faceless_void", voidMod.on, 4)
  assert(voidSlots[2].cancelled == 1 and not voidSlots[2].title:find("Временная пульсация", 1, true),
   "Faceless Void slot 2 metadata must NOT contain outdated 'Временная пульсация'")
  local vHud = Gifts.hudData(2)
  assert(vHud and vHud.hero.scepter == 1 and vHud.hero.shard == 1 and vHud.voidLoan and vHud.voidLoan.scars == 2,
   "Gifts.hudData must return scepter, shard, and voidLoan")
  -- Verify G.sync payload carries scepter, shard, and slots
  sentToPlayer = {}
  voidMod.SendBuffRefreshToClients = function() end
  Gifts.sync(2, voidMod)
  local sawSync = false
  for _, e in ipairs(sentToPlayer) do
   if e.event == "winter_gifts" then
    assert(e.payload.scepter == 1 and e.payload.shard == 1 and type(e.payload.slots) == "table" and #e.payload.slots == 4)
    sawSync = true
   end
  end
  assert(sawSync, "G.sync must emit winter_gifts with scepter, shard, and slots")

  -- ----------------------------------------------------------------------
  -- (e) UISync: all 8 C2S listeners, phase/pause/anti-spam guards,
  --     all 7 mutation handlers, NetTable delta dedup, and feedback events
  -- ----------------------------------------------------------------------
  CommonGifts.reset()
  assert(CommonGifts.grant(0, "rune_stash", 0, "game") == true)
  assert(CommonGifts.storeRune(0, "regeneration") == true)
  assert(CommonGifts.grant(0, "heritage", 0, "game") == true)
  pHero:SetHealth(400)
  pHero:ModifyGold(3000, true, 0)
  voidRun.credits[2] = { scars = 1 } -- reset debt for UISync loan test
  voidRun.phase = "fight"
  Mode.current = "game"
  Economy.shops[0] = shop
  shop.specials[8] = { kind = "passive_amp", rarity = "common", ampPct = 10, label = "Amp", price = 50, locked = false, purchased = false }

  UISync.reset()
  UISync.init({
   runState = voidRun,
   Run = Run,
   Mode = Mode,
   Gifts = Gifts,
   Economy = Economy,
   Snowflakes = mockSnow,
   CommonGifts = CommonGifts,
   NPCs = NPCs,
   Progression = Progression,
   Roster = mockR,
   team = { [0] = pHero, [2] = vHero },
  })
  local evCount = 0
  for _, evName in pairs(C.EVENTS_C2S) do
   assert(registeredListeners[evName] ~= nil, "Missing C2S listener registration for " .. evName)
   evCount = evCount + 1
  end
  assert(evCount == 8, "Expected 8 registered C2S listeners")

  -- Phase guard: fight in game mode rejects shop & loan
  local okPhShop, fbPhShop = UISync.handleShopBuyHeart(0, {})
  assert(okPhShop == false and fbPhShop.reason == "wrong_phase", "Fight phase in game mode must reject shop heart purchase")
  simTime = simTime + 0.2
  local okPhLoan, fbPhLoan = UISync.handleVoidLoanTake(2, { amount = 100 })
  assert(okPhLoan == false and fbPhLoan.reason == "wrong_phase", "Fight phase in game mode must reject Void loan")

  -- Pause guard
  voidRun.phase = "rest"
  isPaused = true
  simTime = simTime + 0.2
  local okPause, fbPause = UISync.handleShopToggleLock(0, { section = "columns", slotIndex = 2 })
  assert(okPause == false and fbPause.reason == "game_paused", "Paused game must reject C2S action")
  isPaused = false

  -- Anti-spam guard (< 0.15s)
  simTime = simTime + 0.2
  local okLock1, fbLock1 = UISync.handleShopToggleLock(0, { section = "columns", slotIndex = 2 })
  assert(okLock1 == true and fbLock1.reason == "locked")
  simTime = simTime + 0.05
  local okSpam, fbSpam = UISync.handleShopToggleLock(0, { section = "columns", slotIndex = 2 })
  assert(okSpam == false and fbSpam.reason == "rate_limited", "Rapid repeat within 0.15s must be rate limited")

  -- Mutation 1: shop purchase
  simTime = simTime + 0.2
  local okBuy, fbBuy = UISync.handleShopPurchase(0, { section = "specials", slotIndex = 8, targetItemUid = "it_2" })
  assert(okBuy == true and fbBuy.reason == "purchased", "UISync shop purchase must succeed")

  -- Mutation 2: shop reroll
  simTime = simTime + 0.2
  local gBeforeReroll = pHero:GetGold()
  local okReroll, fbReroll = UISync.handleShopReroll(0, {})
  assert(okReroll == true and fbReroll.reason == "rerolled" and pHero:GetGold() < gBeforeReroll, "UISync paid reroll must deduct gold")

  -- Mutation 3: buy heart
  Run.setHearts(voidRun, 0, 2)
  simTime = simTime + 0.2
  local okHeart, fbHeart = UISync.handleShopBuyHeart(0, {})
  assert(okHeart == true and fbHeart.reason == "heart_bought" and Run.hearts(voidRun, 0) == 3, "UISync buy heart must increment hearts")

  -- Mutation 4: snowflake socket from stash
  assert(#stashLog == 1, "Precondition: 1 snowflake in stash")
  simTime = simTime + 0.2
  local okSock, fbSock = UISync.handleSnowflakeSocket(0, { stashUid = stashLog[1].uid, targetItemUid = "it_1" })
  assert(okSock == true and fbSock.reason == "socketed" and #Snowflakes.playerItems[0].it_1.sockets == 1, "UISync socket must place stashed snowflake into clean item")

  -- Mutation 5: Void loan take with explicit amount + scar math in NetTable
  simTime = simTime + 0.2
  local gVoidPre = vHero:GetGold()
  local okVLoan, fbVLoan = UISync.handleVoidLoanTake(2, { amount = 400 })
  assert(okVLoan == true and fbVLoan.reason == "loan_taken" and vHero:GetGold() == gVoidPre + 400, "UISync Void loan must grant requested amount")
  assert(netTables[C.NET_TABLES.HUD][C.playerKey(2)].voidLoan.debt == 400)
  assert(netTables[C.NET_TABLES.HUD][C.playerKey(2)].voidLoan.cdMultPct == 125)

  -- Mutation 6: common gift consume_rune
  simTime = simTime + 0.2
  local okRune, fbRune = UISync.handleCommonGiftAction(0, { action = "consume_rune" })
  assert(okRune == true and fbRune.reason == "rune_consumed" and pHero:GetHealth() == pHero:GetMaxHealth(), "UISync consume_rune must restore hero HP")

  -- Mutation 7: common gift heritage_upgrade (must reject free upgrade without boss charge, succeed once after charge granted)
  simTime = simTime + 0.2
  local okHerNoCharge, fbHerNoCharge = UISync.handleCommonGiftAction(0, { action = "heritage_upgrade", targetItemUid = "it_2" })
  assert(okHerNoCharge == false and fbHerNoCharge.reason == "no_heritage_charges", "UISync heritage_upgrade must require boss charge")
  if CommonGifts.grantHeritageCharge then CommonGifts.grantHeritageCharge(0, 1) end
  simTime = simTime + 0.2
  local okHer, fbHer = UISync.handleCommonGiftAction(0, { action = "heritage_upgrade", targetItemUid = "it_2" })
  assert(okHer == true and fbHer.reason == "heritage_upgraded", "UISync heritage_upgrade must upgrade snowflake after charge granted")

  -- Test mode lazy shop generation during fight phase
  Mode.current = "test"
  voidRun.phase = "fight"
  Economy.shops[0] = nil
  simTime = simTime + 0.2
  local okLazy, fbLazy = UISync.handleShopToggleLock(0, { section = "columns", slotIndex = 1 })
  assert(okLazy == true and fbLazy.reason == "locked" and Economy.shops[0] ~= nil, "Test mode must allow shop during fight and lazily generate shop")

  -- NetTable delta deduplication (syncAll twice with zero state change -> 0 extra pushes!)
  UISync.syncAll()
  local pushesAfterFirst = netPushCount
  UISync.syncAll()
  assert(netPushCount == pushesAfterFirst, "Repeated syncAll with unchanged state must perform 0 NetTable pushes")

  -- Request sync event forces fresh push
  simTime = simTime + 0.2
  registeredListeners[C.EVENTS_C2S.UI_REQUEST_SYNC](nil, { PlayerID = 0 })
  assert(netPushCount > pushesAfterFirst, "UI_REQUEST_SYNC must force NetTable push")
  assert(netTables[C.NET_TABLES.RUN][C.NET_KEYS.RUN_STATE] ~= nil)
  assert(netTables[C.NET_TABLES.HUD][C.playerKey(0)] ~= nil)
  assert(netTables[C.NET_TABLES.SHOP][C.playerKey(0)] ~= nil)
  assert(lastFeedbackFor(0) ~= nil)

  Mode.current = savedMode
  print("[WC] Package 4 Track 3 UI/Shop/Loan/NPC R7 tests passed")
 end)

 restoreAll()
 if not ok then error(err, 0) end
 return true
end

return {
 run = runInner,
}
