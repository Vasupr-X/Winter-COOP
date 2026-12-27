-- Self-contained Lua 5.1 / LuaJIT behavioral verification suite for R7 Snowflakes
-- alignment, Stash & Manual Socketing API, modifier_wc_snowflakes runtime application,
-- Client-VM transmitter round-trip, Panic Attack kill-heal, and Heritage charge tracking (M7).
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
  for k in pairs(package.loaded) do
   if k:match("^winter%.") or k:match("^wc_") or k:match("^modifier_") then
    package.loaded[k] = nil
   end
  end

  local simTime = 50.0
  local linkedMods = {}
  local isServerFlag = true

  rawset(_G, "IsServer", function() return isServerFlag end)
  rawset(_G, "IsClient", function() return not isServerFlag end)
  rawset(_G, "IsValidEntity", function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end)
  rawset(_G, "class", function(base) return base or {} end)
  rawset(_G, "LUA_MODIFIER_MOTION_NONE", 0)
  rawset(_G, "GameRules", { GetGameTime = function() return simTime end })
  rawset(_G, "LinkLuaModifier", function(name, file, motion)
   linkedMods[name] = { file = file, motion = motion }
  end)

  local propNames = {
   "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS",
   "MODIFIER_PROPERTY_HEALTH_BONUS",
   "MODIFIER_PROPERTY_MANA_BONUS",
   "MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT",
   "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT",
   "MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE",
   "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE",
   "MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE",
   "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT",
   "MODIFIER_PROPERTY_MANA_REGEN_CONSTANT",
   "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS",
   "MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE",
   "MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING",
  }
  for idx, pname in ipairs(propNames) do
   rawset(_G, pname, 2000 + idx)
  end

  local function makeModInstance(cls, kv)
   local inst = setmetatable({ _txEnabled = false, _refreshCount = 0 }, { __index = cls })
   function inst:SetHasCustomTransmitterData(v) self._txEnabled = not not v end
   function inst:SendBuffRefreshToClients() self._refreshCount = self._refreshCount + 1 end
   if inst.OnCreated then inst:OnCreated(kv) end
   return inst
  end

  local function makeHero(opts)
   opts = opts or {}
   local h = {
    _name = opts.name or "npc_dota_hero_sven",
    _hp = opts.hp or 1000,
    _maxHp = opts.maxHp or 1000,
    _baseMs = opts.ms or 300,
    _null = false,
    _mods = {},
    _thinks = {},
    _healLog = {},
   }
   function h:IsNull() return self._null end
   function h:GetUnitName() return self._name end
   function h:GetHealth() return self._hp end
   function h:GetMaxHealth() return self._maxHp end
   function h:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
   function h:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
   function h:Heal(amt)
    self._healLog[#self._healLog + 1] = amt
    self:SetHealth(self._hp + (amt or 0))
   end
   function h:GetBaseMoveSpeed() return self._baseMs end
   function h:SetBaseMoveSpeed(v) self._baseMs = v end
   function h:SetContextThink(key, fn, delay)
    if fn == nil then self._thinks[key] = nil
    else self._thinks[key] = { fn = fn, at = simTime + (delay or 0) } end
   end
   function h:AddNewModifier(_, _, name, kv)
    local cls = rawget(_G, name)
    assert(cls ~= nil, "Modifier class missing: " .. tostring(name))
    local mod = makeModInstance(cls, kv)
    self._mods[name] = mod
    return mod
   end
   function h:FindModifierByName(name) return self._mods[name] end
   function h:HasModifier(name) return self._mods[name] ~= nil end
   function h:RemoveModifierByName(name) self._mods[name] = nil end
   return h
  end

  local function poolHas(pool, id)
   for _, def in ipairs(pool) do
    if def.id == id then return true end
   end
   return false
  end

  local function assertPureData(tbl, path)
   local t = type(tbl)
   assert(t ~= "function" and t ~= "userdata" and t ~= "thread", "Non-serializable value at " .. path .. ": " .. t)
   if t == "table" then
    for k, v in pairs(tbl) do
     assertPureData(k, path .. ".<key>")
     assertPureData(v, path .. "." .. tostring(k))
    end
   end
  end

  local Snowflakes = require("winter.snowflakes")
  local Data = Snowflakes.Data
  local CommonGifts = require("winter.common_gifts")
  require("winter.modifier_wc_snowflakes")

  assert(linkedMods["modifier_wc_snowflakes"] ~= nil, "snowflakes.lua must register modifier_wc_snowflakes via LinkLuaModifier")
  assert(linkedMods["modifier_wc_snowflakes"].file == "winter/modifier_wc_snowflakes")

  -- ----------------------------------------------------------------------
  -- (a) R7 Gift Gates, Exclusions & Labels
  -- ----------------------------------------------------------------------
  assert(Data.PERSONAL_BY_ID["sf_juggernaut_14"].requiresGift == 4, "sf_juggernaut_14 must require Gift 4 (not 3)")
  assert(Data.AUTO_REPLACE["sf_juggernaut_12"][4] == "sf_juggernaut_14" and Data.AUTO_REPLACE["sf_juggernaut_12"][3] == nil, "AUTO_REPLACE sf_juggernaut_12 must map [4] -> sf_juggernaut_14")
  assert(not Snowflakes.isCompatible("sf_juggernaut_14", { hero = "juggernaut", personalGifts = { [3] = true } }), "sf_juggernaut_14 must be rejected with Gift 3 only")
  assert(Snowflakes.isCompatible("sf_juggernaut_14", { hero = "juggernaut", personalGifts = { [4] = true } }), "sf_juggernaut_14 must be allowed with Gift 4")
  assert(Snowflakes.isCompatible("sf_juggernaut_14", { hero = "juggernaut", personalGifts = { ["4"] = true } }), "sf_juggernaut_14 must accept string gift key '4'")
  assert(Data.PERSONAL_BY_ID["sf_juggernaut_3"].label:find("Blade Fury", 1, true) ~= nil, "sf_juggernaut_3 label must reference Blade Fury boomerang reach")
  assert(Data.PERSONAL_BY_ID["sf_lycan_12"].label:find("W Howl", 1, true) == 1, "sf_lycan_12 label must start with 'W Howl'")

  -- Brewmaster G3 stance leak
  for _, bmId in ipairs({ "sf_brewmaster_9", "sf_brewmaster_10" }) do
   assert(Snowflakes.isCompatible(bmId, { hero = "brewmaster", personalGifts = {} }), bmId .. " must be allowed without Gift 3")
   assert(Snowflakes.isCompatible(bmId, { hero = "brewmaster", personalGifts = { [3] = 0 } }), bmId .. " must treat Gift 3 = 0 as inactive")
   for _, ctx in ipairs({
    { hero = "brewmaster", personalGifts = { [3] = true } },
    { hero = "brewmaster", personalGifts = { ["3"] = true } },
    { hero = "brewmaster", personalGifts = { [3] = 1 } },
   }) do
    local okBm, whyBm = Snowflakes.isCompatible(bmId, ctx)
    assert(not okBm and whyBm == "forbidden_by_gift", bmId .. " must be forbidden when Gift 3 is active")
    assert(not poolHas(Snowflakes.getEligiblePool(ctx), bmId), bmId .. " must NOT appear in eligible pool with Gift 3 active")
   end
  end

  -- Primal Beast & Batrider forbidsGift gates
  assert(Snowflakes.isCompatible("sf_primal_beast_3", { hero = "primal_beast", personalGifts = {} }))
  local okPb3, whyPb3 = Snowflakes.isCompatible("sf_primal_beast_3", { hero = "primal_beast", personalGifts = { [1] = true } })
  assert(not okPb3 and whyPb3 == "forbidden_by_gift", "sf_primal_beast_3 must be forbidden with Gift 1")
  for _, pbId in ipairs({ "sf_primal_beast_15", "sf_primal_beast_16" }) do
   assert(Snowflakes.isCompatible(pbId, { hero = "primal_beast", personalGifts = {} }))
   local okPb, whyPb = Snowflakes.isCompatible(pbId, { hero = "primal_beast", personalGifts = { [4] = true } })
   assert(not okPb and whyPb == "forbidden_by_gift", pbId .. " must be forbidden with Gift 4")
  end
  assert(Snowflakes.isCompatible("sf_batrider_11", { hero = "batrider", personalGifts = {} }))
  local okBat, whyBat = Snowflakes.isCompatible("sf_batrider_11", { hero = "batrider", personalGifts = { [3] = true } })
  assert(not okBat and whyBat == "forbidden_by_gift", "sf_batrider_11 must be forbidden with Gift 3")

  -- Techies M.A.D./barrel exclusions & Sven innate Gift 4 gate
  for _, tId in ipairs({ "sf_techies_14", "sf_techies_15" }) do
   assert(Snowflakes.isExcludedInR7(tId), tId .. " must be in R7_EXCLUDED")
   local okT, whyT = Snowflakes.isCompatible(tId, { hero = "techies" })
   assert(not okT and whyT == "excluded_in_r7", tId .. " must return excluded_in_r7")
   assert(Snowflakes.createInstance(tId, "common") == nil, tId .. " createInstance must return nil")
   local stBad, stBadWhy = Snowflakes.addToStash(0, { kind = "snowflake", flakeId = tId, rarity = "common" })
   assert(stBad == nil and stBadWhy == "excluded_in_r7", tId .. " addToStash must reject excluded snowflake")
  end
  assert(Data.PERSONAL_BY_ID["sf_sven_16"].requiresGift == 4, "sf_sven_16 must require Gift 4")
  assert(not Snowflakes.isCompatible("sf_sven_16", { hero = "sven", personalGifts = {} }))
  assert(Snowflakes.isCompatible("sf_sven_16", { hero = "sven", personalGifts = { [4] = true } }))

  -- ----------------------------------------------------------------------
  -- (b) onGiftAcquired copies sock.secondary
  -- ----------------------------------------------------------------------
  Snowflakes.reset()
  local savedLichRep = Data.AUTO_REPLACE["sf_lich_1"]
  Data.AUTO_REPLACE["sf_lich_1"] = { [4] = "sf_lich_12" }
  local lichItem = Snowflakes.registerItem(0, "item_staff_of_wizardry", Snowflakes.createInstance("sf_lich_1", "epic", "def_fragile"))
  assert(lichItem.sockets[1].secondary == nil)
  local nRep = Snowflakes.onGiftAcquired(0, 4, "lich")
  Data.AUTO_REPLACE["sf_lich_1"] = savedLichRep
  assert(nRep == 1 and lichItem.sockets[1].flakeId == "sf_lich_12")
  assert(lichItem.sockets[1].secondary == 15, "onGiftAcquired must copy newDef.secondary[tier] (epic -> 15)")
  assert(lichItem.sockets[1].defect and lichItem.sockets[1].defect.id == "def_fragile", "onGiftAcquired must preserve defect")

  -- Also verify real Juggernaut Gift 4 auto-replace (and clearing stale secondary)
  local jugItem = Snowflakes.registerItem(1, "item_broadsword", Snowflakes.createInstance("sf_juggernaut_12", "rare"))
  jugItem.sockets[1].secondary = 99
  assert(Snowflakes.onGiftAcquired(1, 3, "juggernaut") == 0, "Juggernaut Gift 3 must NOT transform sf_juggernaut_12")
  assert(Snowflakes.onGiftAcquired(1, 4, "juggernaut") == 1, "Juggernaut Gift 4 must transform sf_juggernaut_12 -> sf_juggernaut_14")
  assert(jugItem.sockets[1].flakeId == "sf_juggernaut_14" and jugItem.sockets[1].secondary == nil)

  -- ----------------------------------------------------------------------
  -- (c) Unmounted Stash & Manual Socketing API + getStat + serializePlayer
  -- ----------------------------------------------------------------------
  Snowflakes.reset()
  local itemP0 = Snowflakes.registerItem(0, "item_chainmail", nil)
  local itemP1 = Snowflakes.registerItem(1, "item_blades_of_attack", nil)

  local stFlake = Snowflakes.addToStash(0, { kind = "snowflake", flakeId = "sf_sven_1", rarity = "rare" })
  local stAmp = Snowflakes.addToStash(0, { kind = "passive_amp", rarity = "epic", ampPct = 30 })
  assert(stFlake and stFlake.stashUid == "st_1" and stFlake.value == 60)
  assert(stAmp and stAmp.stashUid == "st_2" and stAmp.ampPct == 30)
  assert(#Snowflakes.getStash(0) == 2 and #Snowflakes.getStash(1) == 0)

  local okCross1, errCross1 = Snowflakes.socketFromStash(1, stFlake.stashUid, itemP1.uid)
  assert(not okCross1 and errCross1 == "stash_entry_not_found", "Cross-player stashUid must be rejected")
  local okCross2, errCross2 = Snowflakes.socketFromStash(0, stFlake.stashUid, itemP1.uid)
  assert(not okCross2 and errCross2 == "target_item_not_found", "Cross-player targetItemUid must be rejected")
  local okWrongHero, errWrongHero = Snowflakes.socketFromStash(0, stFlake.stashUid, itemP0.uid, { hero = "lich" })
  assert(not okWrongHero and errWrongHero == "wrong_hero", "Incompatible heroCtx must be rejected without consuming stash")
  assert(#Snowflakes.getStash(0) == 2)

  local okSock, errSock = Snowflakes.socketFromStash(0, stFlake.stashUid, itemP0.uid, { hero = "sven" })
  assert(okSock and errSock == "ok" and #itemP0.sockets == 1 and itemP0.sockets[1].flakeId == "sf_sven_1")
  assert(#Snowflakes.getStash(0) == 1)

  local okAmp, errAmp = Snowflakes.socketFromStash(0, stAmp.stashUid, itemP0.uid)
  assert(okAmp and errAmp == "ok" and itemP0.passiveAmpPct == 30 and #Snowflakes.getStash(0) == 0)
  -- KB §15.3 (C2): item passive_amp boosts ONLY the amplified item's passive stats, NEVER hero snowflakes.
  assert(math.abs(Snowflakes.getStat(0, "sven_1") - 60) < 1e-6, "getStat must NOT multiply hero snowflake sven_1 by passiveAmpPct (stays 60)")
  assert(Snowflakes.getStat(0, "missing_stat") == 0, "getStat must return 0 for missing statKey")

  local snap = Snowflakes.serializePlayer(0)
  assertPureData(snap, "winter_hud.snowflakes")
  assert(snap.aggregate and math.abs(snap.aggregate.stats.sven_1 - 60) < 1e-6 and snap.aggregate.passiveAmpPct == 30 and snap.aggregate.itemPassiveAmp[itemP0.uid] == 30 and #snap.items == 1 and #snap.stash == 0,
   "serializePlayer must keep hero snowflake stats uninflated and track itemPassiveAmp per item")

  -- ----------------------------------------------------------------------
  -- (d) modifier_wc_snowflakes Runtime Application & Transmitter Round-Trip
  -- ----------------------------------------------------------------------
  Snowflakes.reset()
  local mHero = makeHero({ name = "npc_dota_hero_chen" })
  local mItem = Snowflakes.registerItem(0, "item_platemail", Snowflakes.createInstance("sf_chen_8", "legendary", "def_fragile"))
  mItem.sockets[2] = Snowflakes.createInstance("sf_lycan_8", "legendary", "def_sluggish")
  mItem.sockets[3] = Snowflakes.createInstance("sf_chen_9", "rare", "def_mana_tax")
  mItem.sockets[4] = { kind = "negative", negativeId = "neg_frostbite", stat = "outgoing_dmg_pct", value = -8, label = "frostbite" }
  mItem.sockets[5] = { kind = "negative", negativeId = "neg_drain", stat = "mana_regen", value = -3, label = "drain" }
  mItem.sockets[6] = { kind = "snowflake", flakeId = "sf_chen_8", rarity = "common", statKey = "magic_resist", label = "test_mr", value = 10 }
  Snowflakes.applyPassiveAmplifier(0, mItem.uid, "epic") -- +30%
  Snowflakes.applyPassiveAmplifier(0, mItem.uid, "rare") -- +20% (total +50%)

  local mod = Snowflakes.applyToHero(0, mHero)
  assert(mod ~= nil and mod._txEnabled == true and mHero:HasModifier("modifier_wc_snowflakes"))
  -- KB §15.3 (C2): passiveAmpPct is tracked per item only; hero snowflakes & defects are NOT amplified!
  local mAgg = Snowflakes.aggregateStats(0)
  assert(mAgg.passiveAmpPct == 50 and mAgg.itemPassiveAmp[mItem.uid] == 50, "itemPassiveAmp must track +50% on amplified item")
  -- chen_8 armor = 2 (unamplified); def_fragile = -4 (unamplified); item_platemail (+10 armor) * +50% passive_amp = +5 => net +3
  assert(math.abs(mod:GetModifierPhysicalArmorBonus() - 3.0) < 1e-6, "Armor must combine unamplified +2, unamplified -4, and amplified item_platemail +5 = +3")
  -- lycan_8 (4) + chen_9 (2) = 6 HP regen (never inflated by item passiveAmpPct)
  assert(math.abs(mod:GetModifierConstantHealthRegen() - 6.0) < 1e-6, "HP regen must remain unamplified 6.0")
  assert(math.abs(mod:GetModifierMoveSpeedBonus_Constant() - (-18.0)) < 1e-6, "Defect move_speed must remain -18 (not amplified)")
  assert(math.abs(mod:GetModifierDamageOutgoing_Percentage() - (-8.0)) < 1e-6, "Standalone outgoing_dmg_pct must remain -8 (not amplified)")
  assert(math.abs(mod:GetModifierConstantManaRegen() - (-3.0)) < 1e-6, "Standalone mana_regen must remain -3 (not amplified)")
  assert(math.abs(mod:GetModifierMagicalResistanceBonus() - 10.0) < 1e-6, "Hero magic_resist snowflake must remain unamplified 10")
  assert(math.abs(mod:GetModifierPercentageManacostStacking() - (-12.0)) < 1e-6, "Mana tax defect +12% must map to -12 on manacost stacking")

  -- Simulate strict Client-VM load & CustomTransmitterData sync
  local txData = mod:AddCustomTransmitterData()
  assertPureData(txData, "txData")
  isServerFlag = false
  local savedRequire = rawget(_G, "require")
  local savedReqErr = nil
  rawset(_G, "require", function(m) savedReqErr = "Client VM called require(" .. tostring(m) .. ")"; error(savedReqErr) end)
  local clientMod = makeModInstance(rawget(_G, "modifier_wc_snowflakes"), nil)
  rawset(_G, "require", savedRequire)
  isServerFlag = true
  assert(savedReqErr == nil, "modifier_wc_snowflakes must never call require() on Client VM")
  clientMod:HandleCustomTransmitterData(txData)
  assert(math.abs(clientMod:GetModifierPhysicalArmorBonus() - mod:GetModifierPhysicalArmorBonus()) < 1e-6)
  assert(math.abs(clientMod:GetModifierConstantHealthRegen() - mod:GetModifierConstantHealthRegen()) < 1e-6)
  assert(math.abs(clientMod:GetModifierMoveSpeedBonus_Constant() - mod:GetModifierMoveSpeedBonus_Constant()) < 1e-6)
  assert(math.abs(clientMod:GetModifierDamageOutgoing_Percentage() - mod:GetModifierDamageOutgoing_Percentage()) < 1e-6)
  assert(math.abs(clientMod:GetModifierPercentageManacostStacking() - mod:GetModifierPercentageManacostStacking()) < 1e-6)

  -- resetPlayer cleanly removes modifier and clears stash/items
  Snowflakes.addToStash(0, { kind = "passive_amp", rarity = "common" })
  Snowflakes.resetPlayer(0)
  assert(not mHero:HasModifier("modifier_wc_snowflakes") and #Snowflakes.getStash(0) == 0)

  -- ----------------------------------------------------------------------
  -- (e) sf_common_panic_attack_heal + M7 Heritage Charges + serializePlayer
  -- ----------------------------------------------------------------------
  CommonGifts.reset()
  Snowflakes.reset()
  local pHero = makeHero({ hp = 300, maxHp = 1000, ms = 300 })
  assert(not CommonGifts.onHeroKill(0, pHero, simTime), "onHeroKill must fail without panic_attack")
  assert(CommonGifts.grant(0, "panic_attack", 0, "game"))
  local preOk, preWhy = CommonGifts.onHeroKill(0, pHero, simTime)
  assert(not preOk and preWhy == "panic_not_active", "onHeroKill must fail when panic buff is not active")

  local paItem = Snowflakes.registerItem(0, "item_sange", Snowflakes.createInstance("sf_common_panic_attack_heal", "legendary"))
  Snowflakes.applyPassiveAmplifier(0, paItem.uid, "rare") -- +20% tracked on item_sange only (must NOT inflate hero snowflake 0.4 pp!)
  local pTriggered = CommonGifts.onHeroDamaged(0, pHero, simTime)
  assert(pTriggered == true and pHero:GetHealth() == 450)
  local kOk, kHeal, kPct = CommonGifts.onHeroKill(0, pHero, simTime + 1.0)
  -- base 2.0% + 0.4% = 2.4% of 1000 = 24 HP
  assert(kOk == true and kHeal == 24 and math.abs(kPct - 2.4) < 1e-6, "Kill heal must be 2% base + unamplified sf_common_panic_attack_heal (2.4%)")
  assert(pHero:GetHealth() == 474 and pHero._healLog[#pHero._healLog] == 24)
  local expOk, expWhy = CommonGifts.onHeroKill(0, pHero, simTime + 5.0)
  assert(not expOk and expWhy == "panic_not_active", "onHeroKill must fail after panic buff expires")

  -- M7: Heritage per-boss charges + automatic hero modifier refresh
  assert(CommonGifts.grant(0, "heritage", 0, "game"))
  local hItem = Snowflakes.registerItem(0, "item_chainmail", Snowflakes.createInstance("sf_chen_8", "common"))
  Snowflakes.applyToHero(0, pHero)
  local reqFail = CommonGifts.upgradeHeritageSnowflake(0, hItem.uid, { requireCharge = true })
  assert(not reqFail.upgraded and reqFail.reason == "no_heritage_charges", "requireCharge must block upgrade with 0 charges")
  local okCh, chCount = CommonGifts.grantHeritageCharge(0, 1)
  assert(okCh and chCount == 1 and CommonGifts.getHeritageCharges(0) == 1)
  local badSlot = CommonGifts.upgradeHeritageSnowflake(0, "it_missing")
  assert(not badSlot.upgraded and badSlot.reason == "invalid_slot" and CommonGifts.getHeritageCharges(0) == 1, "Invalid slot must NOT burn heritage charge")
  local upOk = CommonGifts.upgradeHeritageSnowflake(0, hItem.uid, { hero = pHero })
  assert(upOk.upgraded and upOk.chargesLeft == 0 and CommonGifts.getHeritageCharges(0) == 0)
  -- chen_8 rare = 1.0 (NOT inflated by paItem's +20% item passiveAmpPct)
  assert(math.abs(pHero:FindModifierByName("modifier_wc_snowflakes"):GetModifierPhysicalArmorBonus() - 1.0) < 1e-6)
  assert(Snowflakes.aggregateStats(0).itemPassiveAmp[paItem.uid] == 20 and Snowflakes.aggregateStats(0).itemPassiveAmp[hItem.uid] == nil)
  local upAgain = CommonGifts.upgradeHeritageSnowflake(0, hItem.uid)
  assert(not upAgain.upgraded and upAgain.reason == "no_heritage_charges", "Second upgrade without new boss charge must be rejected")

  -- CommonGifts.serializePlayer
  assert(CommonGifts.grant(0, "rune_stash", 0, "game"))
  CommonGifts.storeRune(0, "arcane")
  local cgSnap = CommonGifts.serializePlayer(0, simTime + 1.0)
  assertPureData(cgSnap, "winter_hud.commonGifts")
  assert(#cgSnap.active == 3 and #cgSnap.items == 3 and #cgSnap.runeStash == 1 and cgSnap.runeStash[1].kind == "arcane")

  -- ----------------------------------------------------------------------
  -- (f) NPCs.useMasterService ownership check & server hardening
  -- ----------------------------------------------------------------------
  local NPCs = require("winter.npcs")
  local Economy = require("winter.economy")
  local UISync = require("winter.ui_sync")
  local RNG = require("winter.rng")
  Snowflakes.reset()
  Economy.reset()
  NPCs.reset()
  CommonGifts.reset()
  UISync.reset()

  local function makeOwnedHero(opts)
   opts = opts or {}
   local h = makeHero(opts)
   h._ownerId = opts.ownerId
   h._gold = opts.gold or 0
   h._spentLog = {}
   h._modGoldLog = {}
   h._items = opts.items or {}
   h._scepter = opts.scepter == true
   h._str = opts.str or 30
   h._intel = opts.intel or 15
   h._statRecalc = 0
   function h:GetPlayerOwnerID() return self._ownerId end
   function h:GetGold() return self._gold end
   function h:SpendGold(amt)
    local loss = math.min(self._gold, math.max(0, math.floor(tonumber(amt) or 0)))
    self._gold = self._gold - loss
    self._spentLog[#self._spentLog + 1] = loss
    return true
   end
   function h:ModifyGold(delta)
    self._gold = math.max(0, self._gold + (tonumber(delta) or 0))
    self._modGoldLog[#self._modGoldLog + 1] = delta
    return self._gold
   end
   function h:GetItemInSlot(slot) return self._items[slot] end
   function h:HasScepter() return self._scepter end
   function h:GetLevel() return opts.level or 10 end
   function h:GetMana() return opts.mp or 400 end
   function h:GetMaxMana() return opts.maxMp or 400 end
   function h:IsAlive() return opts.alive ~= false end
   function h:GetBaseStrength() return self._str end
   function h:SetBaseStrength(v) self._str = v end
   function h:GetBaseIntellect() return self._intel end
   function h:SetBaseIntellect(v) self._intel = v end
   function h:CalculateStatBonus() self._statRecalc = self._statRecalc + 1 end
   return h
  end

  local mItem = Snowflakes.registerItem(0, "item_sange", Snowflakes.createInstance("sf_sven_1", "common"), { maxSockets = 3 })
  mItem.sockets[2] = Snowflakes.createInstance("sf_chen_8", "rare")
  local foreignHero = makeOwnedHero({ ownerId = 1, gold = 5000, str = 40, intel = 12 })
  for _, svc in ipairs({ "delete", "extract", "replace", "destroy", "copy", "fill" }) do
   local okM, errM, costM = NPCs.useMasterService(0, svc, { itemUid = mItem.uid, socketIdx = 1, hero = foreignHero, heroCtx = { hero = "sven" } })
   assert(okM == false and errM == "wrong_hero_owner" and costM == 0,
    "Master service '" .. svc .. "' must reject wrong-owner hero with wrong_hero_owner")
  end
  assert(foreignHero:GetGold() == 5000 and #foreignHero._spentLog == 0 and #foreignHero._modGoldLog == 0,
   "Wrong-owner Master rejection must never deduct or modify hero gold")
  assert(Snowflakes.playerItems[0][mItem.uid] == mItem and #mItem.sockets == 2 and #Snowflakes.getStash(0) == 0,
   "Wrong-owner Master rejection must never mutate items, sockets, or stash")
  assert(NPCs.state.masterUsed[0] == nil, "Wrong-owner Master rejection must not pollute masterUsed")

  local ownerHero = makeOwnedHero({ ownerId = 0, gold = 1000 })
  local okOwn, _, costOwn = NPCs.useMasterService(0, "delete", { itemUid = mItem.uid, socketIdx = 1, hero = ownerHero })
  assert(okOwn == true and costOwn == 400 and ownerHero:GetGold() == 600 and #mItem.sockets == 1 and NPCs.state.masterUsed[0].delete == true,
   "Matching-owner Master delete must succeed and deduct exact 400g")

  local okNilPid, errNilPid, costNilPid = NPCs.useMasterService(nil, "delete", { itemUid = mItem.uid, socketIdx = 1 })
  assert(okNilPid == false and errNilPid == "invalid_player" and costNilPid == 0, "Master must reject nil playerId")

  -- NPC hardening checks: NaN/negative gold, negative Phoenix cost, Ogre wrong owner
  local okTNaN, errTNaN = NPCs.timberBuyStack(0, 0 / 0)
  assert(okTNaN == false and errTNaN == "not_enough_gold" and NPCs.state.timber[0] == nil, "timberBuyStack must reject NaN gold")
  local okTNeg, errTNeg = NPCs.timberBuyStack(0, -50)
  assert(okTNeg == false and errTNeg == "not_enough_gold" and NPCs.state.timber[0] == nil, "timberBuyStack must reject negative gold")
  NPCs.phoenixStart(simTime)
  assert(NPCs.phoenixCompleteDefend() == true)
  local okPNaN, errPNaN = NPCs.phoenixBuySelfSupernova(0, 0 / 0, 1600)
  assert(okPNaN == false and errPNaN == "not_enough_gold", "phoenixBuySelfSupernova must reject NaN gold")
  local okPNegCost, errPNegCost, pNegCost = NPCs.phoenixBuySelfSupernova(0, 100, -500)
  assert(okPNegCost == false and errPNegCost == "not_enough_gold" and pNegCost == 1600,
   "phoenixBuySelfSupernova must fall back negative cost to 1600g")
  NPCs.ogreTesterSpellHit(0, nil, 5)
  local okOgreWrong, errOgreWrong = NPCs.ogreConfirmStrIntSwap(0, foreignHero)
  assert(okOgreWrong == false and errOgreWrong == "wrong_hero_owner" and foreignHero:GetBaseStrength() == 40 and foreignHero:GetBaseIntellect() == 12,
   "ogreConfirmStrIntSwap must reject wrong-owner hero without swapping stats")
  assert(not NPCs.state.ogreTester[0].swapped, "Rejected ogreConfirmStrIntSwap must not set swapped=true")

  -- Nulled hero handle must return invalid_hero (never silently fall back to opts.gold or burn Ogre swap)
  local nulledHero = makeOwnedHero({ ownerId = 0, gold = 5000 })
  nulledHero.IsNull = function() return true end
  local okNullMaster, errNullMaster = NPCs.useMasterService(0, "extract", { itemUid = mItem.uid, socketIdx = 1, hero = nulledHero, gold = 9999 })
  assert(okNullMaster == false and errNullMaster == "invalid_hero", "Master must reject nulled hero handle with invalid_hero")
  local okNullOgre, errNullOgre = NPCs.ogreConfirmStrIntSwap(0, nulledHero)
  assert(okNullOgre == false and errNullOgre == "invalid_hero" and not NPCs.state.ogreTester[0].swapped,
   "Ogre swap must reject nulled hero handle without burning swap")

  -- Master post-mutation rollback (SpendGold returns false -> must restore item.sockets, inv entry, AND remove added stash entries)
  local failGoldHero = makeOwnedHero({ ownerId = 0, gold = 5000 })
  failGoldHero.SpendGold = function() return false end
  failGoldHero.ModifyGold = nil
  local beforeFailSockCount = #mItem.sockets
  local beforeFailStashCount = #(Snowflakes.playerStash[0] or {})
  local okFailExt, errFailExt = NPCs.useMasterService(0, "extract", { itemUid = mItem.uid, socketIdx = 1, hero = failGoldHero })
  assert(okFailExt == false and errFailExt == "gold_deduct_failed"
   and #mItem.sockets == beforeFailSockCount and #(Snowflakes.playerStash[0] or {}) == beforeFailStashCount
   and not (NPCs.state.masterUsed[0] and NPCs.state.masterUsed[0].extract),
   "Master extract post-mutation rollback must restore sockets, clean stash, and not mark service used")
  local okFailDest, errFailDest = NPCs.useMasterService(0, "destroy", { itemUid = mItem.uid, hero = failGoldHero })
  assert(okFailDest == false and errFailDest == "gold_deduct_failed"
   and Snowflakes.playerItems[0][mItem.uid] == mItem and #mItem.sockets == beforeFailSockCount
   and #(Snowflakes.playerStash[0] or {}) == beforeFailStashCount
   and not (NPCs.state.masterUsed[0] and NPCs.state.masterUsed[0].destroy),
   "Master destroy post-mutation rollback must restore item, sockets, and stash")

  -- Oracle wheel_of_fortune immediate-apply must pass preserved personalGifts/commonGifts + heroEntity into Economy.unlockExtraSpecialSlots
  Economy.reset()
  local wofHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_sven", gold = 2000 })
  Economy.generateShop(0, 2, { hero = "sven", heroEntity = wofHero, personalGifts = { [1] = true }, commonGifts = { lucky = true } }, {}, RNG.newStream(777, "eco"))
  NPCs.oraclePredict(0, 3)
  NPCs.oracleResolve(0, 3)
  local capturedWofCtx = nil
  local origUnlock = Economy.unlockExtraSpecialSlots
  Economy.unlockExtraSpecialSlots = function(pid, ctx, rng)
   capturedWofCtx = ctx
   return origUnlock(pid, ctx, rng)
  end
  local okWofCall, okWof, resWof = pcall(NPCs.applyOracleCard, 0, wofHero, { id = "wheel_of_fortune", freeRerolls = 2 }, nil, nil, { deferToNextShop = false })
  Economy.unlockExtraSpecialSlots = origUnlock
  assert(okWofCall and okWof == true and resWof and resWof.shopUpdated == true, "wheel_of_fortune immediate-apply must update open shop")
  assert(capturedWofCtx ~= nil and capturedWofCtx.hero == "sven" and capturedWofCtx.heroEntity == wofHero
   and capturedWofCtx.personalGifts and capturedWofCtx.personalGifts[1] == true
   and capturedWofCtx.commonGifts and capturedWofCtx.commonGifts.lucky == true,
   "wheel_of_fortune must forward preserved lastHeroCtx.personalGifts/commonGifts and heroEntity into unlockExtraSpecialSlots")

  -- Regression guard for gifts.lua Silencer C3 snowflakes (silencer_2/3/12 must call R.X.timer, never undefined global timer)
  Snowflakes.reset()
  Snowflakes.registerItem(0, "item_mystic_staff", Snowflakes.createInstance("sf_silencer_2", "common"))
  Snowflakes.registerItem(0, "item_mystic_staff", Snowflakes.createInstance("sf_silencer_3", "common"))
  Snowflakes.registerItem(0, "item_mystic_staff", Snowflakes.createInstance("sf_silencer_12", "common"))
  local Gifts = require("winter.gifts")
  local Roster = require("winter.roster")
  local origRXTimer = Roster.X.timer
  local silTimerCount = 0
  Roster.X.timer = function(u, delay, fn)
   silTimerCount = silTimerCount + 1
   return nil
  end
  local silHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_silencer", gold = 1000 })
  silHero.GetAbsOrigin = function() return Vector(0, 0, 0) end
  silHero.GetTeamNumber = function() return DOTA_TEAM_GOODGUYS end
  silHero.FindAbilityByName = function() return nil end
  local silMod = setmetatable({ h = silHero, kind = "silencer", on = { 0, 0, 0, 0 }, buff = {}, temp = {} }, { __index = modifier_winter_gifts })
  local okCurse, errCurse = pcall(function()
   silMod:OnAbilityExecuted({
    unit = silHero,
    ability = {
     IsItem = function() return false end,
     GetAbilityName = function() return "silencer_curse_of_the_silent" end,
     GetCursorPosition = function() return Vector(100, 0, 0) end,
     GetSpecialValueFor = function(_, k) if k == "radius" then return 425 elseif k == "duration" then return 6 end return 0 end,
     GetLevel = function() return 4 end,
    },
   })
   silMod:OnAbilityExecuted({
    unit = silHero,
    ability = {
     IsItem = function() return false end,
     GetAbilityName = function() return "silencer_global_silence" end,
     GetSpecialValueFor = function(_, k) if k == "tooltip_duration" then return 5 end return 0 end,
     GetLevel = function() return 3 end,
    },
   })
  end)
  Roster.X.timer = origRXTimer
  assert(okCurse, "Silencer OnAbilityExecuted with silencer_2/3/12 must not crash: " .. tostring(errCurse))
  assert(silTimerCount >= 2, "Silencer Arcane Curse & Global Silence snowflakes must schedule via R.X.timer (got " .. tostring(silTimerCount) .. ")")

  -- ----------------------------------------------------------------------
  -- (g) UISync & Economy stashed Scepter/Shard parity (slots 0..14)
  -- ----------------------------------------------------------------------
  local function makeItemHandle(name)
   return {
    IsNull = function() return false end,
    GetAbilityName = function() return name end,
   }
  end
  local stashHero = makeOwnedHero({
   ownerId = 0,
   name = "npc_dota_hero_sven",
   scepter = false,
   gold = 5000,
   items = {
    [10] = makeItemHandle("item_ultimate_scepter"),
    [11] = makeItemHandle("item_aghanims_shard"),
   },
  })
  local emptyHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_sven", scepter = false, items = {} })
  local outOfRangeHero = makeOwnedHero({
   ownerId = 0,
   name = "npc_dota_hero_sven",
   scepter = false,
   items = {
    [15] = makeItemHandle("item_ultimate_scepter"),
   },
  })
  assert(UISync.heroHasScepter(stashHero) == true, "UISync.heroHasScepter must detect stashed item_ultimate_scepter (slot 10)")
  assert(UISync.heroHasShard(stashHero) == true, "UISync.heroHasShard must detect stashed item_aghanims_shard (slot 11)")
  assert(UISync.heroHasScepter(emptyHero) == false and UISync.heroHasShard(emptyHero) == false,
   "UISync helpers must return false when hero has no Scepter/Shard modifier or item")
  assert(UISync.heroHasScepter(outOfRangeHero) == false,
   "UISync.heroHasScepter must match economy.lua 0..14 slot bound (ignore slot 15)")

  local capturedNet = {}
  rawset(_G, "CustomNetTables", {
   SetTableValue = function(_, tbl, key, val)
    capturedNet[tbl] = capturedNet[tbl] or {}
    capturedNet[tbl][key] = val
   end,
  })
  local runState = { phase = "rest", act = 1, round = 1, hearts = {} }
  local runStub = { hearts = function() return 3 end, config = { maxHearts = 5 } }
  local UIContract = require("winter.ui_contract")
  UISync.init({ runState = runState, Run = runStub, Economy = Economy, Snowflakes = Snowflakes, CommonGifts = CommonGifts, NPCs = NPCs, team = { [0] = stashHero } })
  UISync.syncPlayerHud(0)
  local hudFallback = capturedNet[UIContract.NET_TABLES.HUD] and capturedNet[UIContract.NET_TABLES.HUD][UIContract.playerKey(0)]
  assert(hudFallback and hudFallback.hero.scepter == 1 and hudFallback.hero.shard == 1,
   "UISync.syncPlayerHud fallback path must report scepter=1 and shard=1 for stashed items")

  -- Even when Gifts.hudData returns scepter=0/shard=0, UISync.syncPlayerHud must enforce 0..14 parity
  UISync.reset()
  capturedNet = {}
  UISync.init({
   runState = runState,
   Run = runStub,
   Economy = Economy,
   Snowflakes = Snowflakes,
   CommonGifts = CommonGifts,
   NPCs = NPCs,
   Gifts = {
    hudData = function()
     return {
      hero = { kind = "sven", unitName = "npc_dota_hero_sven", level = 10, hp = 1000, maxHp = 1000, mana = 400, maxMana = 400, scepter = 0, shard = 0 },
      personalGifts = { limit = 4, maxAllowed = 2, flags = "0000", canToggle = 0, slots = {} },
      abilityState = { statusText = "", metrics = {} },
      voidLoan = nil,
     }
    end,
   },
   team = { [0] = stashHero },
  })
  UISync.syncPlayerHud(0)
  local hudWithGifts = capturedNet[UIContract.NET_TABLES.HUD] and capturedNet[UIContract.NET_TABLES.HUD][UIContract.playerKey(0)]
  assert(hudWithGifts and hudWithGifts.hero.scepter == 1 and hudWithGifts.hero.shard == 1,
   "UISync.syncPlayerHud must upgrade stale Gifts.hudData scepter/shard flags when items sit in slots 0..14")

  local parityShop = Economy.generateShop(0, 1, { hero = "sven", ownsScepter = false, ownsShard = false, heroEntity = stashHero }, {}, RNG.newStream(1234, "parity"), stashHero, NPCs.state)
  assert(parityShop.lastHeroCtx.ownsScepter == true and parityShop.lastHeroCtx.ownsShard == true,
   "Economy.generateShop lastHeroCtx must agree with UISync for stashed Scepter/Shard")

  -- ----------------------------------------------------------------------
  -- (h) C3 personal snowflake behavioral math, Client-VM guards & R7_EXCLUDED
  -- ----------------------------------------------------------------------
  local rarityOrder = { "common", "rare", "epic", "legendary" }
  local expectedLevels = {
   { id = "sf_pudge_16", statKey = "pudge_16", vals = { 0.25, 0.5, 0.75, 1 } },
   { id = "sf_chen_10", statKey = "chen_10", vals = { 1, 2, 3, 4 } },
   { id = "sf_earth_spirit_3", statKey = "earth_spirit_3", vals = { 3, 4, 5, 6 } },
   { id = "sf_techies_4", statKey = "techies_4", vals = { 25, 50, 75, 100 } },
   { id = "sf_bounty_hunter_6", statKey = "bounty_hunter_6", vals = { 5, 10, 15, 20 } },
   { id = "sf_lich_8", statKey = "lich_8", vals = { 2, 3, 4, 5 } },
  }
  for _, spec in ipairs(expectedLevels) do
   for tierIdx, rarId in ipairs(rarityOrder) do
    Snowflakes.reset()
    Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance(spec.id, rarId))
    local got = Snowflakes.getStat(0, spec.statKey)
    assert(math.abs(got - spec.vals[tierIdx]) < 1e-6,
     spec.id .. " (" .. rarId .. ") expected getStat(" .. spec.statKey .. ")=" .. tostring(spec.vals[tierIdx]) .. ", got " .. tostring(got))
   end
  end

  -- Real consumer math & Client-VM guard verification (second_pudge, chen, earth_spirit, combat)
  local savedVec = rawget(_G, "Vector")
  local savedFindSpace = rawget(_G, "FindClearSpaceForUnit")
  local savedPM = rawget(_G, "ParticleManager")
  local savedCfgMod = rawget(_G, "DOTA_DAMAGE_CATEGORY_ATTACK")
  rawset(_G, "Vector", function(x, y, z)
   return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, {
    __add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end,
    __sub = function(a, b) return Vector(a.x - b.x, a.y - b.y, a.z - b.z) end,
   })
  end)
  rawset(_G, "FindClearSpaceForUnit", function() end)
  rawset(_G, "ParticleManager", {})
  rawset(_G, "DOTA_DAMAGE_CATEGORY_ATTACK", 1)

  -- 1) second_pudge.lua: pudge_16 fractional carry accumulator & Client-VM guard
  Snowflakes.reset()
  Snowflakes.registerItem(0, "item_ogre_axe", Snowflakes.createInstance("sf_pudge_16", "common")) -- +0.25
  local pudgeHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_pudge" })
  pudgeHero.GetAbsOrigin = function() return Vector(0, 0, 0) end
  local pudgeMod = require("winter.second_pudge")
  local function digestOne(mObj)
   local alive = true
   local creep = {
    wcInside = true,
    IsNull = function() return false end,
    IsAlive = function() return alive end,
    RemoveModifierByName = function() end,
    RemoveNoDraw = function() end,
    Kill = function() alive = false end,
   }
   mObj.belly = { { u = creep, at = simTime - 1, a = nil } }
   pudgeMod.empty(mObj)
  end
  local pudgeState = { h = pudgeHero, belly = {}, digestStrFrac = 0, _stacks = 0 }
  function pudgeState:GetStackCount() return self._stacks end
  function pudgeState:SetStackCount(v) self._stacks = v end
  for _ = 1, 3 do digestOne(pudgeState) end
  assert(pudgeState._stacks == 9 and math.abs(pudgeState.digestStrFrac - 0.75) < 1e-6,
   "pudge_16 3x common (+0.25) must grant 9 STR with 0.75 carry")
  digestOne(pudgeState)
  assert(pudgeState._stacks == 13 and math.abs(pudgeState.digestStrFrac - 0) < 1e-6,
   "pudge_16 4x common (+0.25) must roll carry into +13 total STR and 0 leftover")

  Snowflakes.reset()
  Snowflakes.registerItem(0, "item_ogre_axe", Snowflakes.createInstance("sf_pudge_16", "epic")) -- +0.75
  local pudgeEpicState = { h = pudgeHero, belly = {}, digestStrFrac = 0, _stacks = 0 }
  function pudgeEpicState:GetStackCount() return self._stacks end
  function pudgeEpicState:SetStackCount(v) self._stacks = v end
  digestOne(pudgeEpicState)
  digestOne(pudgeEpicState)
  assert(pudgeEpicState._stacks == 7 and math.abs(pudgeEpicState.digestStrFrac - 0.5) < 1e-6,
   "pudge_16 2x epic (+0.75) must grant 7 STR with 0.5 carry")

  -- Client-VM guard on real second_pudge.lua sfStat (must return 0 without calling require)
  Snowflakes.reset()
  Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_pudge_2", "legendary")) -- +225 range
  local fakeHookAb = {
   GetCastRange = function() return 1300 end,
   GetCooldown = function() return 14 end,
  }
  pudgeHero.FindAbilityByName = function(_, name)
   if name == "pudge_meat_hook" then return fakeHookAb end
   return nil
  end
  local hookCls = rawget(_G, "wc_reverse_hook")
  hookCls.GetCaster = function() return pudgeHero end
  assert(hookCls:GetCastRange(Vector(0, 0, 0), nil) == 1525, "Server VM wc_reverse_hook must add pudge_2 (+225)")
  isServerFlag = false
  local savedReq = rawget(_G, "require")
  local clientReqErr = nil
  rawset(_G, "require", function(modName)
   clientReqErr = "Client VM called require(" .. tostring(modName) .. ")"
   error(clientReqErr)
  end)
  local clientHookRange = hookCls:GetCastRange(Vector(0, 0, 0), nil)
  rawset(_G, "require", savedReq)
  isServerFlag = true
  assert(clientReqErr == nil and clientHookRange == 1300,
   "Client VM guard in second_pudge.lua must return 0 bonus without calling require()")

  -- 2) chen.lua: chen_10 link heal & Client-VM guard
  Snowflakes.reset()
  Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_chen_10", "legendary")) -- +4 pp
  local chenHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_chen" })
  chenHero.FindAbilityByName = function() return nil end
  local chenAlly = makeHero({ hp = 100, maxHp = 2000 })
  chenAlly.IsAlive = function() return true end
  local chenR = {
   X = {
    live = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive()) end,
    valid = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end,
    fx = {},
    all = function() return {} end,
   },
   config = { chen = { link = 0.5, convert = 0.5, barrier = 0.5 } },
   modules = {},
   mod = function() return {} end,
   skill = function() return {} end,
   val = function(_, _, d) return d end,
  }
  require("winter.chen")(chenR)
  local chenState = { h = chenHero, bless = chenAlly, on = { 0, 0, 1, 0 } }
  chenR.modules.chen.hurt(chenState, { unit = { winterFoe = true }, attacker = chenHero, damage = 1000 }, chenHero, chenState.on)
  assert(math.abs(chenAlly._healLog[#chenAlly._healLog] - 540) < 1e-6,
   "chen_10 legendary (+4 pp) must raise 0.50 link heal to 0.54 (540 on 1000 dmg)")
  isServerFlag = false
  clientReqErr = nil
  rawset(_G, "require", function(modName) clientReqErr = "Client VM called require(" .. tostring(modName) .. ")"; error(clientReqErr) end)
  chenR.modules.chen.hurt(chenState, { unit = { winterFoe = true }, attacker = chenHero, damage = 1000 }, chenHero, chenState.on)
  rawset(_G, "require", savedReq)
  isServerFlag = true
  assert(clientReqErr == nil and math.abs(chenAlly._healLog[#chenAlly._healLog] - 500) < 1e-6,
   "Client VM guard in chen.lua must ignore chen_10 without calling require()")

  -- 3) earth_spirit.lua: earth_spirit_3 rockslow & Client-VM guard
  Snowflakes.reset()
  Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_earth_spirit_3", "legendary")) -- +6 pp
  local esHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_earth_spirit" })
  local esMods = {}
  local esR = {
   X = { live = function() return true end, valid = function() return true end, fx = {} },
   config = { earth = { slow = 1.0, enemy = 4, ally = 4 } },
   modules = {},
   mod = function(name) local t = {}; esMods[name] = t; return t end,
   skill = function() return {} end,
   val = function(_, _, d) return d end,
  }
  require("winter.earth_spirit")(esR)
  local rockSlow = esMods["rockslow"]
  rockSlow.GetAbility = function() return { GetSpecialValueFor = function() return 50 end } end
  rockSlow.GetCaster = function() return esHero end
  assert(rockSlow:GetModifierMoveSpeedBonus_Percentage() == -56,
   "earth_spirit_3 legendary (+6 pp) must increase 50% slow to -56%")
  isServerFlag = false
  clientReqErr = nil
  rawset(_G, "require", function(modName) clientReqErr = "Client VM called require(" .. tostring(modName) .. ")"; error(clientReqErr) end)
  local clientSlow = rockSlow:GetModifierMoveSpeedBonus_Percentage()
  rawset(_G, "require", savedReq)
  isServerFlag = true
  assert(clientReqErr == nil and clientSlow == -50,
   "Client VM guard in earth_spirit.lua must ignore earth_spirit_3 without calling require()")

  -- 4) combat.lua: lich_8 cocoon heal math & Client-VM guard
  Snowflakes.reset()
  Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_lich_8", "legendary")) -- +5 pp total
  local lichHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_lich" })
  local lichTarget = makeHero({ hp = 100, maxHp = 1000 })
  lichTarget.IsAlive = function() return true end
  require("winter.combat")
  local frozenCls = rawget(_G, "modifier_wc_frozen")
  local frozenInst = {
   last = 50.0,
   stop = 55.0,
   GetParent = function() return lichTarget end,
   GetCaster = function() return lichHero end,
   GetAbility = function() return nil end,
  }
  simTime = 51.0
  frozenCls.OnIntervalThink(frozenInst)
  assert(math.abs(lichTarget._healLog[#lichTarget._healLog] - 60) < 1e-6,
   "lich_8 legendary (+5 pp) must raise 5s*5%=25% cocoon heal to 30% (60 HP/s on 1000 maxHP)")
  isServerFlag = false
  clientReqErr = nil
  rawset(_G, "require", function(modName)
   if modName == "winter.snowflakes" then
    clientReqErr = "Client VM called require(winter.snowflakes)"
    error(clientReqErr)
   end
   return savedReq(modName)
  end)
  simTime = 52.0
  frozenCls.OnIntervalThink(frozenInst)
  rawset(_G, "require", savedReq)
  isServerFlag = true
  assert(clientReqErr == nil and math.abs(lichTarget._healLog[#lichTarget._healLog] - 50) < 1e-6,
   "Client VM guard in combat.lua must ignore lich_8 without calling require('winter.snowflakes')")

  rawset(_G, "Vector", savedVec)
  rawset(_G, "FindClearSpaceForUnit", savedFindSpace)
  rawset(_G, "ParticleManager", savedPM)
  rawset(_G, "DOTA_DAMAGE_CATEGORY_ATTACK", savedCfgMod)

  -- R7_EXCLUDED exhaustive non-roll / non-generation guarantees
  local requiredExcluded = {
   "sf_pudge_17",
   "sf_brewmaster_4",
   "sf_brewmaster_12",
   "sf_faceless_void_5",
   "sf_faceless_void_7",
   "sf_wisp_10",
   "sf_techies_14",
  }
  local excludedHeroes = {}
  local excludedSet = {}
  for _, exId in ipairs(requiredExcluded) do
   assert(Snowflakes.isExcludedInR7(exId) == true, exId .. " must be marked excluded in Snowflakes.R7_EXCLUDED")
   excludedSet[exId] = true
  end
  for exId in pairs(Snowflakes.R7_EXCLUDED) do
   excludedSet[exId] = true
   local def = Snowflakes.getById(exId)
   assert(def ~= nil, "R7_EXCLUDED id missing from catalog: " .. tostring(exId))
   excludedHeroes[def.hero] = true
   local okEx, whyEx = Snowflakes.isCompatible(exId, { hero = def.hero, personalGifts = { [1] = true, [2] = true, [3] = true, [4] = true } })
   assert(not okEx and whyEx == "excluded_in_r7", exId .. " must fail isCompatible with excluded_in_r7")
   assert(Snowflakes.createInstance(exId, "legendary") == nil, exId .. " createInstance must return nil")
   local stEx, stExErr = Snowflakes.addToStash(0, { kind = "snowflake", flakeId = exId, rarity = "rare" })
   assert(stEx == nil and stExErr == "excluded_in_r7", exId .. " addToStash must reject excluded snowflake")
  end
  local rollRng = RNG.newStream(987654, "excl")
  for heroName in pairs(excludedHeroes) do
   for mask = 0, 15 do
    local pGifts = {
     [1] = (mask % 2) == 1,
     [2] = (math.floor(mask / 2) % 2) == 1,
     [3] = (math.floor(mask / 4) % 2) == 1,
     [4] = (math.floor(mask / 8) % 2) == 1,
    }
    local pool = Snowflakes.getEligiblePool({ hero = heroName, personalGifts = pGifts })
    for _, def in ipairs(pool) do
     assert(not excludedSet[def.id], "Excluded snowflake leaked into eligible pool: " .. tostring(def.id))
    end
   end
   local fullCtx = { hero = heroName, personalGifts = { [1] = true, [2] = true, [3] = true, [4] = true } }
   for _ = 1, 500 do
    local sock = Snowflakes.rollComponentSocket(fullCtx, rollRng)
    if sock and sock.flakeId then
     assert(not excludedSet[sock.flakeId], "rollComponentSocket rolled excluded snowflake: " .. tostring(sock.flakeId))
    end
   end
   for _ = 1, 300 do
    local offer = Economy.rollSpecialSlot(fullCtx, rollRng, 0)
    if offer and offer.flakeId then
     assert(not excludedSet[offer.flakeId], "Economy.rollSpecialSlot generated excluded snowflake: " .. tostring(offer.flakeId))
    end
   end
  end

  Snowflakes.reset()
  Economy.reset()
  NPCs.reset()
  CommonGifts.reset()
  UISync.reset()

  print("[WC] Snowflakes R7 alignment, stash, modifier & panic-attack kill-heal tests passed")
 end)

 restoreAll()
 if not ok then error(err, 0) end
 return true
end

return {
 run = runInner,
}
