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

  print("[WC] Snowflakes R7 alignment, stash, modifier & panic-attack kill-heal tests passed")
 end)

 restoreAll()
 if not ok then error(err, 0) end
 return true
end

return {
 run = runInner,
}
