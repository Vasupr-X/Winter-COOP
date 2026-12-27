-- Self-contained Lua 5.1 / LuaJIT verification suite for Direction D:
-- Economy, NPCs, Common Gifts & Progression fixes (R7).
-- Exposes `return { run = function() ... end }` with zero side effects on require()
-- and restores all _G keys/metatable and package.loaded entries on exit.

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

  -- Reset target modules so we test fresh loads from this repo/worktree
  for k in pairs(package.loaded) do
   if k:match("^winter%.") or k:match("^wc_") or k:match("^modifier_") then
    package.loaded[k] = nil
   end
  end

  local simTime = 100.0
  local removedUnits = {}
  local unitSeq = 0

  -- Minimal faithful Mock Dota globals for pure-Lua standalone execution
  rawset(_G, "IsServer", function() return true end)
  rawset(_G, "IsClient", function() return false end)
  rawset(_G, "IsValidEntity", function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end)
  rawset(_G, "class", function(base) return base or {} end)
  rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
  rawset(_G, "DOTA_TEAM_BADGUYS", 3)
  rawset(_G, "DOTA_TEAM_NEUTRALS", 4)
  rawset(_G, "DOTA_ModifyGold_Unspecified", 0)
  rawset(_G, "DOTA_ModifyGold_PurchaseItem", 11)
  rawset(_G, "DOTA_RUNE_DOUBLEDAMAGE", 0)
  rawset(_G, "DOTA_RUNE_HASTE", 1)
  rawset(_G, "DOTA_RUNE_ILLUSION", 2)
  rawset(_G, "DOTA_RUNE_INVISIBILITY", 3)
  rawset(_G, "DOTA_RUNE_REGENERATION", 4)
  rawset(_G, "DOTA_RUNE_ARCANE", 6)
  rawset(_G, "DOTA_RUNE_SHIELD", 8)
  rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
  rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
  rawset(_G, "PATTACH_OVERHEAD_FOLLOW", 2)
  rawset(_G, "GameRules", {
   GetGameTime = function() return simTime end,
  })
  rawset(_G, "Vector", function(x, y, z)
   local v = { x = x or 0, y = y or 0, z = z or 0 }
   return setmetatable(v, {
    __add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end,
    __sub = function(a, b) return Vector(a.x - b.x, a.y - b.y, a.z - b.z) end,
    Length2D = function(a) return math.sqrt(a.x * a.x + a.y * a.y) end,
   })
  end)
  rawset(_G, "UTIL_Remove", function(u)
   if u then
    u._null = true
    removedUnits[#removedUnits + 1] = u
   end
  end)
  rawset(_G, "PrecacheResource", function() end)
  rawset(_G, "PrecacheUnitByNameSync", function() end)
  rawset(_G, "PrecacheItemByNameSync", function() end)
  rawset(_G, "LinkLuaModifier", function() end)
  rawset(_G, "ListenToGameEvent", function() return 1 end)

  local function makeHero(opts)
   opts = opts or {}
   unitSeq = unitSeq + 1
   local h = {
    _id = unitSeq,
    _name = opts.name or "npc_dota_hero_sven",
    _team = opts.team or DOTA_TEAM_GOODGUYS,
    _pos = Vector(opts.x or 0, opts.y or 0, opts.z or 128),
    _hp = opts.hp or 1000,
    _maxHp = opts.maxHp or 1000,
    _mp = opts.mp or 400,
    _maxMp = opts.maxMp or 400,
    _gold = opts.gold or 0,
    _baseMs = opts.ms or 300,
    _str = opts.str or 50,
    _agi = opts.agi or 25,
    _int = opts.intel or 20,
    _dmgMin = opts.dmgMin or 100,
    _dmgMax = opts.dmgMax or 120,
    _armor = opts.armor or 5,
    _mr = opts.mr or 25,
    _null = false,
    _items = {},
    _thinks = {},
    _spentLog = {},
    _statRecalc = 0,
    _addItemResult = opts.addItemResult,
   }
   function h:IsNull() return self._null end
   function h:GetUnitName() return self._name end
   function h:GetTeamNumber() return self._team end
   function h:GetAbsOrigin() return self._pos end
   function h:GetHealth() return self._hp end
   function h:GetMaxHealth() return self._maxHp end
   function h:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
   function h:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
   function h:Heal(v) self:SetHealth(self._hp + (v or 0)) end
   function h:GetMana() return self._mp end
   function h:GetMaxMana() return self._maxMp end
   function h:SetMana(v) self._mp = math.max(0, math.min(self._maxMp, v)) end
   function h:GetGold() return self._gold end
   function h:ModifyGold(d, reliable, reason)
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
    if self._addItemResult == false then return false end
    local it = { name = name }
    self._items[#self._items + 1] = it
    return it
   end
   function h:GetBaseMoveSpeed() return self._baseMs end
   function h:SetBaseMoveSpeed(v) self._baseMs = v end
   function h:GetBaseStrength() return self._str end
   function h:SetBaseStrength(v) self._str = v end
   function h:GetBaseAgility() return self._agi end
   function h:SetBaseAgility(v) self._agi = v end
   function h:GetBaseIntellect() return self._int end
   function h:SetBaseIntellect(v) self._int = v end
   function h:GetBaseDamageMin() return self._dmgMin end
   function h:SetBaseDamageMin(v) self._dmgMin = v end
   function h:GetBaseDamageMax() return self._dmgMax end
   function h:SetBaseDamageMax(v) self._dmgMax = v end
   function h:GetPhysicalArmorBaseValue() return self._armor end
   function h:SetPhysicalArmorBaseValue(v) self._armor = v end
   function h:GetBaseMagicalResistanceValue() return self._mr end
   function h:SetBaseMagicalResistanceValue(v) self._mr = v end
   function h:CalculateStatBonus() self._statRecalc = self._statRecalc + 1 end
   function h:SetContextThink(key, fn, delay)
    if fn == nil then self._thinks[key] = nil
    else self._thinks[key] = { fn = fn, at = simTime + (delay or 0) } end
   end
   return h
  end

  local createdGolems = {}
  rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, teamNum)
   unitSeq = unitSeq + 1
   local g = {
    _id = unitSeq,
    _name = name,
    _pos = pos,
    _team = teamNum,
    _null = false,
    _hp = 500,
    _maxHp = 500,
    _modifiers = {},
   }
   function g:IsNull() return self._null end
   function g:SetControllableByPlayer() end
   function g:SetBaseMaxHealth(v) self._maxHp = v end
   function g:SetMaxHealth(v) self._maxHp = v end
   function g:SetHealth(v) self._hp = v end
   function g:SetBaseHealthRegen() end
   function g:SetPhysicalArmorBaseValue() end
   function g:SetBaseDamageMin() end
   function g:SetBaseDamageMax() end
   function g:AddNewModifier(_, _, modName, kv) self._modifiers[modName] = kv or true end
   createdGolems[#createdGolems + 1] = g
   return g
  end)

  local CommonGifts = require("winter.common_gifts")
  local Snowflakes = require("winter.snowflakes")
  local Economy = require("winter.economy")
  local NPCs = require("winter.npcs")
  local Progression = require("winter.progression")
  local Run = require("winter.run")
  local RNG = require("winter.rng")

  -- ----------------------------------------------------------------------
  -- (a) Heritage: common -> rare -> epic -> legendary, zero gold added
  -- ----------------------------------------------------------------------
  CommonGifts.reset()
  Snowflakes.reset()
  local hHero = makeHero({ gold = 500 })
  assert(CommonGifts.upgradeHeritageSnowflake(0).upgraded == false, "Heritage must require owning gift")
  assert(CommonGifts.grant(0, "heritage", 0, "game") == true)

  -- Register two items: item1 has epic, item2 has common + attached defect, item3 has standalone negative
  local itemEpic = Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_sven_1", "epic"))
  local itemCommon = Snowflakes.registerItem(0, "item_blades_of_attack", Snowflakes.createInstance("sf_lich_12", "common", "def_fragile"))
  local itemNeg = Snowflakes.registerItem(0, "item_chainmail", { kind = "negative", negativeId = "neg_brittle", stat = "armor", value = -6, label = "brittle" })

  -- Auto-pick must select lowest-rarity upgradeable item (itemCommon)
  local r1 = CommonGifts.upgradeHeritageSnowflake(0)
  assert(r1.upgraded == true and r1.item == itemCommon and r1.from == "common" and r1.to == "rare", "Step 1 must upgrade common -> rare")
  assert(itemCommon.sockets[1].rarity == "rare" and itemCommon.sockets[1].defect and itemCommon.sockets[1].defect.id == "def_fragile", "Defect must persist across Heritage upgrade")
  assert(itemCommon.sockets[1].secondary == Snowflakes.getById("sf_lich_12").secondary[2], "Secondary value must update with rarity")

  local r2 = CommonGifts.upgradeHeritageSnowflake(0, itemCommon.uid)
  assert(r2.upgraded == true and r2.from == "rare" and r2.to == "epic", "Step 2 must upgrade rare -> epic")
  local r3 = CommonGifts.upgradeHeritageSnowflake(0, itemCommon.uid)
  assert(r3.upgraded == true and r3.from == "epic" and r3.to == "legendary", "Step 3 must upgrade epic -> legendary")
  local r4 = CommonGifts.upgradeHeritageSnowflake(0, itemCommon.uid)
  assert(r4.upgraded == false and r4.reason == "no_upgradeable_snowflake", "Legendary must not upgrade further")
  assert(CommonGifts.upgradeHeritageSnowflake(0, itemNeg.uid).upgraded == false, "Standalone negative must not upgrade")
  assert(CommonGifts.upgradeHeritageSnowflake(0, "it_missing").reason == "invalid_slot", "Invalid slot must fail cleanly")
  -- Register multi-socket crafted item (common + legendary) to verify KB §14.1 all-sockets upgrade
  local itemMulti = Snowflakes.registerItem(0, "item_sange", Snowflakes.createInstance("sf_sven_1", "common", "def_mana_tax"))
  itemMulti.sockets[2] = Snowflakes.createInstance("sf_sven_2", "legendary")
  local rMulti = CommonGifts.upgradeHeritageSnowflake(0, itemMulti.uid)
  assert(rMulti.upgraded == true and rMulti.count == 1 and itemMulti.sockets[1].rarity == "rare" and itemMulti.sockets[2].rarity == "legendary", "Multi-socket upgrade must skip legendary and preserve defect")
  assert(itemMulti.sockets[1].defect and itemMulti.sockets[1].defect.id == "def_mana_tax")
  -- Cleanly remove itemMulti before checking Untargeted epic item
  Snowflakes.playerItems[0][itemMulti.uid] = nil
  assert(itemEpic.sockets[1].rarity == "epic", "Untargeted epic item must stay unchanged while targeting itemCommon")
  assert(hHero:GetGold() == 500, "Heritage must NEVER add gold")
  assert(Economy.computeFightReward(1, 3, 1.0, 0, true) == 0, "Heritage must NEVER save 0-heart gold penalty")

  -- ----------------------------------------------------------------------
  -- (b) Guardian Golem cleanup on fight end
  -- ----------------------------------------------------------------------
  CommonGifts.reset()
  createdGolems = {}
  removedUnits = {}
  local gHero0 = makeHero({ name = "npc_dota_hero_sven" })
  local gHero1 = makeHero({ name = "npc_dota_hero_lich" })
  assert(CommonGifts.grant(0, "guardian_golem", 0, "game") == true)
  assert(CommonGifts.grant(1, "guardian_golem", 0, "game") == true)
  CommonGifts.onFightStart({ [0] = gHero0, [1] = gHero1 })
  CommonGifts.onDeath({ [0] = gHero0, [1] = gHero1 }, 0)
  assert(#createdGolems == 4, "Expected 4 spawned guardian golems across start + death (got " .. #createdGolems .. ")")
  -- Even if player 1 is omitted from team onFightEnd, ALL golems must be removed!
  CommonGifts.onFightEnd({ [0] = gHero0 })
  for _, g in ipairs(createdGolems) do
   assert(g:IsNull() == true, "All guardian golems must be removed on fight end")
  end
  assert(#CommonGifts.ensure(0).golems == 0 and #CommonGifts.ensure(1).golems == 0, "Golem tracking lists must be empty after fight end")

  -- ----------------------------------------------------------------------
  -- (c) Panic Attack, Rune Stash & Roomy Backpack runtime helpers
  -- ----------------------------------------------------------------------
  CommonGifts.reset()
  local pHero = makeHero({ hp = 600, maxHp = 1000, ms = 300 })
  assert(CommonGifts.onHeroDamaged(0, pHero, 100) == false, "Panic Attack must require owning gift")
  assert(CommonGifts.grant(0, "panic_attack", 0, "game") == true)
  assert(CommonGifts.onHeroDamaged(0, pHero, 100) == false, "Panic Attack must NOT trigger above 35% HP")
  pHero:SetHealth(300)
  local pOk, pBuff = CommonGifts.onHeroDamaged(0, pHero, 100)
  assert(pOk == true and pBuff.msBonusPct == 35 and pBuff.heal > 0 and pBuff.shield > 0, "Panic Attack must trigger <=35% HP")
  assert(pHero:GetHealth() == 450, "Panic Attack must apply 15% burst heal (300 -> 450)")
  assert(pHero:GetBaseMoveSpeed() == 405, "Panic Attack must boost base MS by +35% (300 -> 405)")
  assert(CommonGifts.GetPanicShieldRemaining(0, 100) == 100, "Panic Attack shield must start at 10% max HP (100)")
  local rem1, abs1 = CommonGifts.absorbPanicShield(0, 60, 101)
  assert(rem1 == 0 and abs1 == 60 and CommonGifts.GetPanicShieldRemaining(0, 101) == 40 and pHero:GetBaseMoveSpeed() == 405,
   "Panic Attack shield must fully absorb 60 dmg and leave 40 shield with active MS buff")
  local rem2, abs2 = CommonGifts.absorbPanicShield(0, 70, 102)
  assert(rem2 == 30 and abs2 == 40 and CommonGifts.GetPanicShieldRemaining(0, 102) == 0 and pHero:GetBaseMoveSpeed() == 405,
   "Panic Attack shield must partially absorb 40/70 dmg, hit 0, and NOT cancel active MS buff early")
  local rem3, abs3 = CommonGifts.absorbPanicShield(0, 50, 102.5)
  assert(rem3 == 50 and abs3 == 0, "Exhausted Panic Attack shield must absorb 0 dmg")
  pHero:SetHealth(250)
  local cdOk, cdWhy = CommonGifts.onHeroDamaged(0, pHero, 110)
  assert(cdOk == false and cdWhy == "cooldown", "Panic Attack must respect 20s cooldown")
  assert(pHero:GetBaseMoveSpeed() == 300 and CommonGifts.GetPanicShieldRemaining(0, 110) == 0, "Expired panic MS buff must revert cleanly even while on cooldown")
  local reOk = CommonGifts.onHeroDamaged(0, pHero, 121)
  assert(reOk == true and pHero:GetBaseMoveSpeed() == 405 and CommonGifts.GetPanicShieldRemaining(0, 121) == 100, "Panic Attack must trigger again after 20s cooldown with fresh shield")
  assert(CommonGifts.GetPanicShieldRemaining(0, 124.1) == 0 and pHero:GetBaseMoveSpeed() == 300, "Panic Attack shield & MS must expire cleanly after duration")
  pHero:SetHealth(250)
  local thOk = CommonGifts.onHeroDamaged(0, pHero, 145)
  assert(thOk == true and pHero._thinks["wc_panic_attack_end"] ~= nil and CommonGifts.GetPanicShieldRemaining(0, 145) == 100, "Panic Attack must schedule think timer to revert MS")
  pHero._thinks["wc_panic_attack_end"].fn()
  assert(pHero:GetBaseMoveSpeed() == 300 and CommonGifts.GetPanicShieldRemaining(0, 146) == 0, "Panic Attack think callback must revert base MS and clear shield")
  pHero:SetHealth(250)
  assert(CommonGifts.onHeroDamaged(0, pHero, 170) == true and pHero:GetBaseMoveSpeed() == 405 and CommonGifts.GetPanicShieldRemaining(0, 170) == 100)
  CommonGifts.onFightEnd({ [0] = pHero })
  assert(pHero:GetBaseMoveSpeed() == 300 and CommonGifts.GetPanicShieldRemaining(0, 171) == 0, "Fight end must clear active panic MS buff and shield")
  -- M2: re-trigger while panicBuff is still active must preserve origMs (never compound 1.35 * 1.35)
  pHero:SetHealth(250)
  assert(CommonGifts.onHeroDamaged(0, pHero, 200) == true and pHero:GetBaseMoveSpeed() == 405)
  CommonGifts.playerState[0].panicCooldownUntil = 200 -- simulate shorter cooldown than buff duration
  pHero:SetHealth(250)
  assert(CommonGifts.onHeroDamaged(0, pHero, 201) == true and pHero:GetBaseMoveSpeed() == 405 and CommonGifts.playerState[0].panicBuff.origMs == 300,
   "M2: Re-triggering Panic Attack while buff active must preserve origMs=300 and never compound MS")
  CommonGifts.onFightEnd({ [0] = pHero })
  assert(pHero:GetBaseMoveSpeed() == 300, "M2: Fight end must restore original MS=300")

  -- Rune Stash
  assert(CommonGifts.storeRune(0, "haste") == false, "Rune Stash must require owning gift")
  assert(CommonGifts.grant(0, "rune_stash", 0, "game") == true)
  local badRune, badRuneErr = CommonGifts.storeRune(0, "not_a_rune")
  assert(badRune == false and badRuneErr == "unknown_rune", "Unknown rune kind must fail")
  assert(CommonGifts.storeRune(0, "regeneration") == true)
  assert(CommonGifts.storeRune(0, "arcane") == true)
  assert(CommonGifts.storeRune(0, "haste") == true)
  local overOk, overErr = CommonGifts.storeRune(0, "shield")
  assert(overOk == false and overErr == "stash_full", "Rune Stash must enforce max cap of 3")
  local rHero = makeHero({ hp = 200, maxHp = 1000, mp = 100, maxMp = 500 })
  local c1, k1, e1 = CommonGifts.consumeRune(0, rHero)
  assert(c1 and k1 == "regeneration" and rHero:GetHealth() == 1000 and rHero:GetMana() == 500 and e1.healed == 800, "Regen rune must restore HP & MP to max")
  rHero:SetMana(100)
  local c2, k2, e2 = CommonGifts.consumeRune(0, rHero)
  assert(c2 and k2 == "arcane" and rHero:GetMana() == 300 and e2.manaRestored == 200, "Arcane rune must restore 40% max MP")
  local c3, k3 = CommonGifts.consumeRune(0, rHero)
  assert(c3 and k3 == "haste", "FIFO order must consume haste 3rd")
  local c4, e4 = CommonGifts.consumeRune(0, rHero)
  assert(c4 == false and e4 == "empty_stash", "Empty stash must fail cleanly")

  -- Roomy Backpack
  assert(CommonGifts.getExtraBackpackSlots(0) == 0, "Without roomy_backpack extra slots must be 0")
  assert(CommonGifts.grant(0, "roomy_backpack", 0, "game") == true)
  assert(CommonGifts.getExtraBackpackSlots(0) == 3, "With roomy_backpack extra slots must be 3")

  -- ----------------------------------------------------------------------
  -- (d) Economy: BH discount (cap 25%) + real purchaseShopSlot
  -- ----------------------------------------------------------------------
  Economy.reset()
  Snowflakes.reset()
  local sBase = Economy.generateShop(10, 1, { hero = "sven", bhDiscountPct = 0 }, {}, RNG.newStream(777, "eco"))
  local sDisc = Economy.generateShop(11, 1, { hero = "sven", bhDiscountPct = 20 }, {}, RNG.newStream(777, "eco"))
  local sCap = Economy.generateShop(12, 1, { hero = "sven", bhDiscountPct = 50 }, {}, RNG.newStream(777, "eco"))
  assert(sDisc.discountPct == 0.20 and sCap.discountPct == 0.25 and sCap.bhDiscountPct == 25, "BH discount must cap strictly at 25%")
  assert(sDisc.columns[1].price < sBase.columns[1].price, "20% BH discount must lower component slot price")
  assert(sCap.columns[1].price <= sDisc.columns[1].price, "25% capped BH discount must be <= 20% discounted price")

  -- Live winter.gifts.discount(hero) path (stubbed module, restored on exit)
  package.loaded["winter.gifts"] = { discount = function() return 15 end }
  local bhHero = makeHero({ name = "npc_dota_hero_bounty_hunter" })
  local sLive = Economy.generateShop(13, 1, { hero = "bounty_hunter" }, {}, RNG.newStream(777, "eco"), bhHero)
  assert(math.abs(sLive.discountPct - 0.15) < 1e-6 and sLive.bhDiscountPct == 15, "Live gifts.discount(hero) must apply 15%")
  local sReroll = Economy.rerollShop(13, 9999, { hero = "bounty_hunter", bhDiscountPct = 25 }, {}, RNG.newStream(888, "eco"))
  assert(sReroll and math.abs(sReroll.discountPct - 0.25) < 1e-6, "rerollShop must update BH discount capped at 25%")
  package.loaded["winter.gifts"] = nil

  -- purchaseShopSlot: insufficient gold, SpendGold, ModifyGold fallback, double-buy, inventory_full refund, invalid slot
  local shop = Economy.generateShop(20, 1, { hero = "sven" }, {}, RNG.newStream(1234, "eco"))
  local offer1 = shop.columns[1]
  local poorHero = makeHero({ gold = offer1.price - 1 })
  local resPoor = Economy.purchaseShopSlot(20, 1, poorHero)
  assert(resPoor.ok == false and resPoor.reason == "not_enough_gold" and poorHero:GetGold() == offer1.price - 1 and #poorHero._items == 0, "Insufficient gold must not deduct or grant")

  local richHero = makeHero({ gold = offer1.price + 500, useSpendGold = true })
  local resBuy = Economy.purchaseShopSlot(20, 1, richHero)
  assert(resBuy.ok == true and resBuy.offer.purchased == true, "Valid purchase must succeed")
  assert(richHero:GetGold() == 500, "SpendGold must deduct exact offer price")
  assert(richHero._spentLog[1].method == "SpendGold" and richHero._spentLog[1].reason == DOTA_ModifyGold_PurchaseItem, "Must use SpendGold with PurchaseItem reason")
  assert(#richHero._items == 1 and richHero._items[1].name == offer1.itemName, "AddItemByName must grant bought item")
  assert(resBuy.snowflakeItem ~= nil and Snowflakes.playerItems[20][resBuy.snowflakeItem.uid] ~= nil, "Purchased component must be recorded in Snowflakes")
  assert(next(shop.ownedRecipes) ~= nil, "Purchased component must record owned recipes for x3 weighting")

  local resDup = Economy.purchaseShopSlot(20, 1, richHero)
  assert(resDup.ok == false and resDup.reason == "already_purchased", "Double purchase must be rejected")
  local resBad = Economy.purchaseShopSlot(20, 99, richHero)
  assert(resBad.ok == false and resBad.reason == "invalid_slot", "Invalid slot must be rejected")

  local offer2 = shop.columns[2]
  local modHero = makeHero({ gold = offer2.price + 100, useSpendGold = false })
  local resMod = Economy.purchaseShopSlot(20, 2, modHero)
  assert(resMod.ok == true and modHero:GetGold() == 100 and modHero._spentLog[1].method == "ModifyGold", "ModifyGold fallback must deduct exact price")

  local offer3 = shop.columns[3]
  local fullHero = makeHero({ gold = offer3.price + 50, addItemResult = false })
  local resFull = Economy.purchaseShopSlot(20, 3, fullHero)
  assert(resFull.ok == false and resFull.reason == "inventory_full" and fullHero:GetGold() == offer3.price + 50 and not offer3.purchased, "Explicit AddItemByName false must refund gold and leave slot unbought")

  -- Live Dota 2 AddItemByName returns nil when inventory is full -> MUST also refund gold and NOT register phantom snowflakes!
  local nilHero = makeHero({ gold = offer3.price + 50 })
  nilHero.AddItemByName = function() return nil end
  local flakeCountBefore = 0
  for _ in pairs(Snowflakes.playerItems[20] or {}) do flakeCountBefore = flakeCountBefore + 1 end
  local resNil = Economy.purchaseShopSlot(20, 3, nilHero)
  local flakeCountAfter = 0
  for _ in pairs(Snowflakes.playerItems[20] or {}) do flakeCountAfter = flakeCountAfter + 1 end
  assert(resNil.ok == false and resNil.reason == "inventory_full" and nilHero:GetGold() == offer3.price + 50 and not offer3.purchased, "AddItemByName nil must refund gold and leave slot unbought")
  assert(flakeCountAfter == flakeCountBefore, "AddItemByName nil must NOT register phantom snowflakes")

  -- Special slot purchase (standalone snowflake, passive_amp, defect_remover)
  shop.specials[1] = { kind = "snowflake", flakeId = "sf_sven_1", rarity = "rare", label = "Test Flake", price = 700, locked = false, purchased = false }
  local specHero = makeHero({ gold = 1000 })
  local resSpec = Economy.purchaseShopSlot(20, 1, specHero, "specials")
  assert(resSpec.ok == true and specHero:GetGold() == 300 and #shop.purchasedSnowflakes == 1 and shop.specials[1].purchased == true, "Special snowflake purchase must deduct gold and record snowflake")

  -- passive_amp upgrades owned item passiveAmpPct via real Snowflakes API;
  -- defect_remover rejects cleanly if no socket defect exists, then removes real socket defect via Snowflakes.removeDefect!
  shop.specials[2] = { kind = "passive_amp", rarity = "rare", ampPct = 20, label = "Amp", price = 200, locked = false, purchased = false }
  local resAmp = Economy.purchaseShopSlot(20, 2, specHero, "specials")
  assert(resAmp.ok == true and resAmp.snowflakeItem and (resAmp.snowflakeItem.passiveAmpPct or 0) > 0 and specHero:GetGold() == 100, "passive_amp must upgrade item passiveAmpPct")

  shop.specials[3] = { kind = "defect_remover", label = "Cleanse", price = 50, locked = false, purchased = false }
  -- Ensure no existing item for pid=20 has a socket defect before negative test
  for _, rec in pairs(Snowflakes.playerItems[20] or {}) do
   for _, sock in ipairs(rec.sockets or {}) do sock.defect = nil end
  end
  local resNoDef = Economy.purchaseShopSlot(20, 3, specHero, "specials")
  assert(resNoDef.ok == false and resNoDef.reason == "no_defect_to_remove" and specHero:GetGold() == 100 and not shop.specials[3].purchased, "defect_remover without socket defect must NOT deduct gold")
  local defId = Snowflakes.Data.DEFECTS[1].id
  local defSock = Snowflakes.createInstance("sf_sven_1", "common", defId)
  local defItem = Snowflakes.registerItem(20, "item_chainmail", defSock)
  assert(defItem.sockets[1].defect ~= nil and next(Snowflakes.aggregateStats(20).defects) ~= nil, "Setup: real socket defect must appear in aggregateStats")
  local resDef = Economy.purchaseShopSlot(20, 3, specHero, "specials")
  assert(resDef.ok == true and defItem.sockets[1].defect == nil and next(Snowflakes.aggregateStats(20).defects) == nil and specHero:GetGold() == 50, "defect_remover must remove real socket defect via Snowflakes.removeDefect and deduct gold")

  -- ----------------------------------------------------------------------
  -- (e) NPCs: Yaykin boss-only settle + Oracle all 5 card effects
  -- ----------------------------------------------------------------------
  NPCs.reset()
  NPCs.yaykinTakeEgg(0, 1, false)
  local yNorm, yWhy = NPCs.yaykinSettle(0, false)
  assert(yNorm == 0 and yWhy == "not_boss_stage" and NPCs.state.yaykin[0].settled == false, "Yaykin must NOT settle on normal fights")
  local yBoss = NPCs.yaykinSettle(0, true)
  assert(yBoss == 3000 and NPCs.state.yaykin[0].settled == true, "Yaykin must settle on boss fights")
  assert(NPCs.yaykinSettle(0, true) == 0, "Already-settled Yaykin must return 0")
  -- Fail-closed guard (Opus M6): nil isBossStage MUST NOT settle; explicit true required for boss settle
  NPCs.yaykinTakeEgg(1, 2, true)
  NPCs.yaykinOnHeroDeath(1)
  local yNil, yNilWhy = NPCs.yaykinSettle(1)
  assert(yNil == 0 and yNilWhy == "not_boss_stage" and NPCs.state.yaykin[1].settled == false, "Nil isBossStage must fail closed and NOT settle")
  assert(NPCs.yaykinSettle(1, true) == -3000, "Explicit isBossStage=true must settle broken Act II egg for -3000")

  local function findCard(id)
   for _, c in ipairs(NPCs.ORACLE_CARDS) do if c.id == id then return c end end
   error("Missing oracle card: " .. tostring(id))
  end

  local oHero = makeHero({ str = 100, agi = 50, intel = 50, dmgMin = 100, dmgMax = 150, armor = 10, mr = 80, gold = 0 })
  local runState = Run.new()
  Run.setHearts(runState, 0, 2)

  -- 1. The Fool
  local okFool, dFool = NPCs.applyOracleCard(0, oHero, findCard("the_fool"), runState, Run)
  assert(okFool and dFool.directKillGoldCapPct == 50)
  assert(NPCs.applyFoolCreepKillBonus(0, 100) == 50, "The Fool must cap bonus at +50% on direct creep kills")
  NPCs.oracleOnFightComplete()
  assert(NPCs.applyFoolCreepKillBonus(0, 100) == 0, "The Fool must expire after 1 fight")

  -- 2. The Emperor
  local okEmp, dEmp = NPCs.applyOracleCard(0, oHero, findCard("the_emperor"), runState, Run)
  assert(okEmp and dEmp.dStr == 12 and dEmp.dAgi == 6 and dEmp.dInt == 6)
  assert(oHero:GetBaseStrength() == 112 and oHero:GetBaseAgility() == 56 and oHero:GetBaseIntellect() == 56)
  assert(oHero:GetBaseDamageMin() == 110 and oHero:GetBaseDamageMax() == 165)

  -- 3. The Hermit (also verifies Emperor is cleanly reversed so Oracle cards don't stack!)
  local okHerm, dHerm = NPCs.applyOracleCard(0, oHero, findCard("the_hermit"), runState, Run)
  assert(okHerm and dHerm.dArmor == 8 and dHerm.dMr == 10, "MR must clamp at 90% (80 -> 90, delta 10)")
  assert(oHero:GetBaseStrength() == 100 and oHero:GetBaseDamageMin() == 100, "Applying new Oracle card must clear previous Emperor buff")
  assert(oHero:GetPhysicalArmorBaseValue() == 18 and oHero:GetBaseMagicalResistanceValue() == 90)
  NPCs.oracleOnFightComplete()
  assert(oHero:GetPhysicalArmorBaseValue() == 10 and oHero:GetBaseMagicalResistanceValue() == 80, "Hermit buff must revert after 1 fight")

  -- 4. Wheel of Fortune
  Economy.generateShop(0, 1, { hero = "sven" }, {}, RNG.newStream(555, "eco"))
  local prevFree = Economy.shops[0].freeRerollsLeft
  local okWheel, dWheel = NPCs.applyOracleCard(0, oHero, findCard("wheel_of_fortune"), runState, Run)
  assert(okWheel and dWheel.freeRerolls == 2 and dWheel.extraSpecialSlots == 1 and dWheel.shopUpdated == true)
  assert(Economy.shops[0].freeRerollsLeft == prevFree + 2 and Economy.shops[0].extraSpecialSlots == 1)
  local wShop, wErr, wCost = Economy.rerollShop(0, 0, { hero = "sven" }, {}, RNG.newStream(556, "eco"))
  assert(wShop and wErr == nil and wCost == 0 and #wShop.specials == 4, "Wheel of Fortune must allow free reroll and populate 4th special slot")

  -- 5. The Star (restores +1 heart when < maxHearts, +900g when at maxHearts)
  local okStar1, dStar1 = NPCs.applyOracleCard(0, oHero, findCard("the_star"), runState, Run)
  assert(okStar1 and dStar1.grantedHeart == true and Run.hearts(runState, 0) == 3 and oHero:GetGold() == 0)
  Run.setHearts(runState, 0, Run.config.maxHearts)
  local okStar2, dStar2 = NPCs.applyOracleCard(0, oHero, findCard("the_star"), runState, Run)
  assert(okStar2 and dStar2.grantedHeart == false and dStar2.goldGranted == 900 and oHero:GetGold() == 900)

  -- ----------------------------------------------------------------------
  -- (f) Progression: validateRegistryPool + final boss wipe guard
  -- ----------------------------------------------------------------------
  local partialReg = {
   get = function(id)
    if id == "wolf" or id == "ogre_duo" or id == "boss_mirror_copies" then return nil end
    return { id = id }
   end,
  }
  local regOkBad, missingBad = Progression.validateRegistryPool(partialReg)
  assert(regOkBad == false and #missingBad == 3, "validateRegistryPool must report all 3 missing IDs")

  -- Real Registry population matching addon_game_mode.lua (fail loudly if init errors)
  local Registry = require("winter.encounters.registry")
  Registry.registerDefaults(Run)
  require("winter.encounters.pack_all").init(nil)
  require("winter.bosses.ogre_duo").init()
  require("winter.bosses.treant").init()
  require("winter.bosses.pack_extra").init()
  require("winter.ai.mirror_copies").init()
  local regOkReal, missingReal = Progression.validateRegistryPool(Registry)
  assert(regOkReal == true and missingReal == nil, "Real Registry must contain all 9 normal + 7 bosses + boss_mirror_copies (missing: " .. table.concat(missingReal or {}, ", ") .. ")")

  -- Non-final wipe: zero fake payouts (killRatio defaults to 0, NOT 1.0), no Timber/Oracle tick, clears combat effects
  Progression.buildCampaign(RNG.newStream(43, "dir"))
  NPCs.reset()
  local timberTicks = 0
  local oracleTicks = 0
  local clearCalls = 0
  local origTimber = NPCs.timberOnFightComplete
  local origOracle = NPCs.oracleOnFightComplete
  local origClear = CommonGifts.clearCombatEffects
  NPCs.timberOnFightComplete = function(...) timberTicks = timberTicks + 1; return origTimber(...) end
  NPCs.oracleOnFightComplete = function(...) oracleTicks = oracleTicks + 1; return origOracle(...) end
  CommonGifts.clearCombatEffects = function(...) clearCalls = clearCalls + 1; return origClear(...) end
  local okWipe, errWipe = pcall(function()
   local nextSt, meta = Progression.advanceStage(0, nil, { [0] = { hearts = 2 } }, true)
   assert(nextSt ~= nil and Progression.state.stageIndex == 2, "1st non-final wipe advances to rest/next stage per run.lua:156")
   assert(type(meta) == "table" and meta.wipe == true and meta.failed == true and meta.killRatio == 0,
    "Non-final wipe with nil killRatio must default killRatio=0 and flag wipe=true")
   assert(next(meta.payouts) == nil, "Non-final wipe must NEVER compute fake 40%/60% payouts")
   assert(timberTicks == 0 and oracleTicks == 0, "Non-final wipe must NOT tick Timber or Oracle fight-completion counters")
   assert(clearCalls == 1, "Non-final wipe must clear combat effects")
  end)
  NPCs.timberOnFightComplete = origTimber
  NPCs.oracleOnFightComplete = origOracle
  CommonGifts.clearCombatEffects = origClear
  if not okWipe then error(errWipe, 0) end

  Progression.buildCampaign(RNG.newStream(42, "dir"))
  assert(Progression.isFinalBossStage(nil) == false)
  assert(Progression.isFinalBossStage(Progression.state.stages[1]) == false)
  assert(Progression.isFinalBossStage(Progression.state.stages[14]) == true)

  Progression.state.stageIndex = 14
  Progression.state.act = 3
  local retrySt, retryMeta = Progression.advanceStage(0, 0.5, { [0] = { hearts = 1 } }, true)
  assert(retrySt ~= nil and retrySt.encounterId == "boss_mirror_copies", "Final boss wipe must NOT return nil victory!")
  assert(Progression.state.stageIndex == 14 and Progression.state.active == true and retryMeta.finalWipe == true and retryMeta.retry == true)

  local winSt = Progression.advanceStage(3, 1.0, { [0] = { hearts = 1 } }, false)
  assert(winSt == nil and Progression.state.active == false, "Clearing final boss must return nil victory")

  print("[WC] Direction D economy/npcs/common_gifts/progression R7 tests passed")
 end)

 restoreAll()
 if not ok then error(err, 0) end
 return true
end

return {
 run = runInner,
}
