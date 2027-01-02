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

  -- Both innate bonuses stay available with or without Mine Pinball.
  for _,id in ipairs({"sf_techies_14","sf_techies_15"}) do
   for _,g4 in ipairs({0,1}) do
    local ctx={hero="techies",personalGifts={[4]=g4}}
    assert(Snowflakes.isCompatible(id,ctx) and poolHas(Snowflakes.getEligiblePool(ctx),id))
   end
   for i,rarity in ipairs(Data.RARITIES) do
    local f=Snowflakes.createInstance(id,rarity.id)
    assert(f and math.abs(f.value-(id=="sf_techies_14" and i/100 or i+1))<1e-6)
   end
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

  do
   local function verify(field,delta,name,key,base,want)
    local event={ability_special_level=2,ability_special_value=key,ability={
     GetAbilityName=function() return name end,
     GetLevelSpecialValueNoOverride=function(_,k,l) assert(k==key and l==2) return base end}}
    mod:ApplyPayload({[field]=delta})
    isServerFlag=false
    clientMod:HandleCustomTransmitterData(mod:AddCustomTransmitterData())
    for _,obj in ipairs({mod,clientMod}) do
     assert(obj:GetModifierOverrideAbilitySpecial(event)==1,field)
     assert(math.abs(obj:GetModifierOverrideAbilitySpecialValue(event)-want)<0.0001,field)
    end
    event.ability_special_value="unrelated"
    assert(clientMod:GetModifierOverrideAbilitySpecial(event)==0)
    event.ability_special_value=key
    isServerFlag=true
    mod:ApplyPayload(txData)
    clientMod:HandleCustomTransmitterData(mod:AddCustomTransmitterData())
    assert(clientMod:GetModifierOverrideAbilitySpecial(event)==0)
   end
   for name,key in pairs({
    dark_seer_ion_shell="damage_per_second",arc_warden_magnetic_field="duration",
    void_spirit_resonant_pulse="base_absorb_amount",abaddon_aphotic_shield="damage_absorb",
    ember_spirit_flame_guard="absorb_amount",lich_frost_shield="damage_reduction",
    omniknight_guardian_angel="duration",oracle_false_promise="duration",
    ogre_magi_smash="damage_absorb_pct",templar_assassin_refraction="shield_per_instance"
   }) do
    for _,pct in ipairs({5,10,15,20}) do verify("templar_assassin_4",pct,name,key,40,40*(1+pct/100)) end
   end
   verify("templar_assassin_4",20,"lich_frost_shield","damage_reduction",90,100)
   verify("faceless_void_1",75,"faceless_void_time_walk","range",750,825)
   verify("faceless_void_2",0.4,"faceless_void_time_walk","backtrack_duration",2,2.4)
   verify("faceless_void_8",3,"faceless_void_time_lock","chance_pct",20,23)
   verify("faceless_void_10",0.15,"faceless_void_time_lock","duration",0.5,0.65)
   verify("faceless_void_10",0.15,"faceless_void_time_lock","duration_creep",0.5,0.65)
   verify("faceless_void_11",50,"faceless_void_chronosphere","radius",500,550)
   verify("brewmaster_5",45,"brewmaster_cinder_brew","total_ignite_damage",200,245)
   verify("brewmaster_9",20,"brewmaster_drunken_brawler","crit_multiplier",180,196)
   verify("brewmaster_10",2,"brewmaster_drunken_brawler","brewed_up_duration",5,7)
   verify("brewmaster_12",400,"brewmaster_primal_split","bonus_brewling_hp",0,400)
   verify("brewmaster_13",25,"brewmaster_primal_split","bonus_damage",0,25)
   verify("brewmaster_14",4,"brewmaster_primal_split","duration",24,28)
   verify("brewmaster_15",-10,"brewmaster_primal_split","AbilityCooldown",120,110)
   verify("earth_spirit_2",100,"earth_spirit_boulder_smash","rock_distance",2000,2100)
   verify("earth_spirit_3",5,"earth_spirit_boulder_smash","move_slow",40,45)
   verify("earth_spirit_5",25,"earth_spirit_rolling_boulder","damage_str",100,125)
   verify("earth_spirit_7",100,"earth_spirit_rolling_boulder","distance",800,900)
   verify("earth_spirit_14",50,"earth_spirit_magnetize","cast_radius",350,400)
   verify("wisp_1",20,"wisp_tether","tether_heal_amp",115,138)
   verify("wisp_2",75,"wisp_tether","radius",1000,1075)
   verify("wisp_3",2,"wisp_tether","movespeed",12,14)
   verify("wisp_5",25,"wisp_spirits","hero_hit_radius",110,135)
   verify("techies_14",0.04,"techies_mutually_assured_destruction","bonus_mana_as_mana_regen",0.1,0.14)
   verify("techies_15",5,"techies_mutually_assured_destruction","max_mana_pct_as_damage",45,50)
   verify("primal_beast_11",0.75,"primal_beast_uproar","roared_bonus_armor",3,3.75)
   verify("pudge_8",7.5,"pudge_flesh_heap","damage_block",14,21.5)
   verify("pudge_12",10,"pudge_dismember","strength_damage",0.5,0.6)
   verify("lycan_4",1.5,"lycan_howl","armor",4,5.5)
   verify("lycan_5",5,"lycan_howl","attack_damage_reduction",25,30)
   verify("lycan_10",15,"lycan_shapeshift","crit_multiplier",160,175)
   verify("lich_2",50,"lich_frost_nova","radius",200,250)
   verify("chen_2",15,"chen_penitence","bonus_attack_speed",40,55)
   verify("techies_5",6,"techies_reactive_tazer","bonus_ms",30,36)
   verify("sven_7",50,"sven_great_cleave","cleave_distance",600,650)
   verify("templar_assassin_11",40,"templar_assassin_psionic_trap","trap_bonus_damage",200,240)
   verify("templar_assassin_6",1.5,"templar_assassin_meld","bonus_armor",-4,-5.5)
   verify("wisp_13",15,"wisp_equilibrium","heal_amplification",20,23)
   verify("techies_13",-4,"techies_land_mines","AbilityChargeRestoreTime",3,0)
   verify("drow_ranger_7",15,"drow_ranger_multishot","arrow_damage_pct",80,95)
   verify("juggernaut_8",10,"juggernaut_blade_dance","blade_dance_crit_mult",180,190)
  end

  do
   -- Test real socket aggregation, server + Client VM updates and removal.
   local params={ability_special_level=1,ability_special_value="bonus_attack_speed",ability={
    GetAbilityName=function() return "chen_penitence" end,
    GetLevelSpecialValueNoOverride=function() return 40 end}}
   for _,rarity in ipairs({"common","rare","epic","legendary"}) do
    local gem=Snowflakes.createInstance("sf_chen_2",rarity)
    mItem.sockets[2]=gem
    Snowflakes.applyToHero(0,mHero)
    clientMod:HandleCustomTransmitterData(mod:AddCustomTransmitterData())
    assert(mod:GetModifierOverrideAbilitySpecialValue(params)==40+gem.value)
    assert(clientMod:GetModifierOverrideAbilitySpecialValue(params)==40+gem.value)
   end
   mItem.sockets[2]=nil
   Snowflakes.applyToHero(0,mHero)
   clientMod:HandleCustomTransmitterData(mod:AddCustomTransmitterData())
   assert(mod:GetModifierOverrideAbilitySpecial(params)==0 and clientMod:GetModifierOverrideAbilitySpecial(params)==0)
  end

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
  -- (g) UISync & Economy Scepter/Shard split: 0..14 shop ownership vs active-only HUD status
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
  local activeHero = makeOwnedHero({
   ownerId = 0,
   name = "npc_dota_hero_sven",
   scepter = false,
   gold = 5000,
   items = {
    [2] = makeItemHandle("item_ultimate_scepter"),
   },
  })
  activeHero._mods["modifier_item_aghanims_shard"] = {}
  local emptyHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_sven", scepter = false, items = {} })
  local outOfRangeHero = makeOwnedHero({
   ownerId = 0,
   name = "npc_dota_hero_sven",
   scepter = false,
   items = {
    [15] = makeItemHandle("item_ultimate_scepter"),
   },
  })
  -- Ownership helpers (shop anti-duplicate): include slots 0..14
  assert(UISync.heroHasScepter(stashHero) == true, "UISync.heroHasScepter must detect stashed item_ultimate_scepter (slot 10) for shop anti-duplicate")
  assert(UISync.heroHasShard(stashHero) == true, "UISync.heroHasShard must detect stashed item_aghanims_shard (slot 11) for shop anti-duplicate")
  assert(UISync.heroHasScepter(emptyHero) == false and UISync.heroHasShard(emptyHero) == false,
   "UISync helpers must return false when hero has no Scepter/Shard modifier or item")
  assert(UISync.heroHasScepter(outOfRangeHero) == false,
   "UISync.heroHasScepter must match economy.lua 0..14 slot bound (ignore slot 15)")
  -- Active HUD helpers: backpack (6..8) and stash (9..14) MUST NOT report active Scepter/Shard!
  assert(UISync.heroHasActiveScepter(stashHero) == false and UISync.heroHasActiveShard(stashHero) == false,
   "UISync active HUD helpers must NOT report stashed Scepter/Shard as active")
  assert(UISync.heroHasActiveScepter(activeHero) == true and UISync.heroHasActiveShard(activeHero) == true,
   "UISync active HUD helpers must detect active-slot Scepter (0..5) and consumed Shard buff")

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
  local hudStash = capturedNet[UIContract.NET_TABLES.HUD] and capturedNet[UIContract.NET_TABLES.HUD][UIContract.playerKey(0)]
  assert(hudStash and hudStash.hero.scepter == 0 and hudStash.hero.shard == 0,
   "UISync.syncPlayerHud must NOT report stashed Scepter/Shard as active in HUD")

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
   team = { [0] = activeHero },
  })
  UISync.syncPlayerHud(0)
  local hudWithGifts = capturedNet[UIContract.NET_TABLES.HUD] and capturedNet[UIContract.NET_TABLES.HUD][UIContract.playerKey(0)]
  assert(hudWithGifts and hudWithGifts.hero.scepter == 1 and hudWithGifts.hero.shard == 1,
   "UISync.syncPlayerHud must upgrade stale Gifts.hudData scepter/shard flags when Scepter is in active slot 0..5 / Shard buff is active")

  local parityShop = Economy.generateShop(0, 1, { hero = "sven", ownsScepter = false, ownsShard = false, heroEntity = stashHero }, {}, RNG.newStream(1234, "parity"), stashHero, NPCs.state)
  assert(parityShop.lastHeroCtx.ownsScepter == true and parityShop.lastHeroCtx.ownsShard == true,
   "Economy.generateShop lastHeroCtx must still detect stashed Scepter/Shard (0..14) for anti-duplicate shop rules")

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
   "sf_faceless_void_5",
   "sf_faceless_void_7",
   "sf_wisp_10",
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

local function runWave2CTests(ctx)
  local linkedMods = ctx.linkedMods
  local Snowflakes = ctx.Snowflakes
  local Gifts = ctx.Gifts
  local Roster = ctx.Roster
  local makeModInstance = ctx.makeModInstance
  local makeHero = ctx.makeHero
  local makeOwnedHero = ctx.makeOwnedHero
  local makeItemHandle = ctx.makeItemHandle
  local assertPureData = ctx.assertPureData
  local getSimTime, setSimTime = ctx.getSimTime, ctx.setSimTime
  local setIsServer = ctx.setIsServer
  local extraProps = {
    "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE",
    "MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE",
    "MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE",
    "MODIFIER_PROPERTY_MOVESPEED_LIMIT",
    "MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE",
    "MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS",
    "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT",
    "MODIFIER_PROPERTY_OVERRIDE_ANIMATION",
    "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL",
    "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE",
    "MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING",
    "MODIFIER_STATE_NO_UNIT_COLLISION",
    "DOTA_TEAM_GOODGUYS",
    "DOTA_TEAM_BADGUYS",
    "FIND_UNITS_EVERYWHERE",
    "FIND_CLOSEST",
    "DOTA_UNIT_TARGET_TEAM_FRIENDLY",
    "DOTA_UNIT_TARGET_TEAM_ENEMY",
    "DOTA_UNIT_TARGET_HERO",
    "DOTA_UNIT_TARGET_ALL",
    "DOTA_UNIT_TARGET_FLAG_NONE",
    "DAMAGE_TYPE_PHYSICAL",
    "DAMAGE_TYPE_MAGICAL",
    "ACT_DOTA_RUN",
   }
   for idx, name in ipairs(extraProps) do
    if rawget(_G, name) == nil then rawset(_G, name, 3000 + idx) end
   end
   local vecMT
   vecMT = {
    __add = function(a, b) return setmetatable({ x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }, vecMT) end,
    __sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, vecMT) end,
    __mul = function(a, s) return setmetatable({ x = a.x * s, y = a.y * s, z = a.z * s }, vecMT) end,
    __index = {
     Length2D = function(v) return math.sqrt(v.x * v.x + v.y * v.y) end,
     Normalized = function(v)
      local l = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
      if l < 1e-6 then return setmetatable({ x = 0, y = 0, z = 0 }, vecMT) end
      return setmetatable({ x = v.x / l, y = v.y / l, z = v.z / l }, vecMT)
     end,
    },
   }
   local function mkVec(x, y, z) return setmetatable({ x = x or 0, y = y or 0, z = z or 0 }, vecMT) end
   rawset(_G, "Vector", mkVec)
   rawset(_G, "FindClearSpaceForUnit", function() end)
   rawset(_G, "GetGroundPosition", function(p) return p end)
   rawset(_G, "ScreenShake", function() end)
   rawset(_G, "ParticleManager", {
    CreateParticle = function() return 1 end,
    SetParticleControl = function() end,
    SetParticleControlForward = function() end,
    DestroyParticle = function() end,
    ReleaseParticleIndex = function() end,
   })
   local uniqIdx = 0
   rawset(_G, "DoUniqueString", function(p) uniqIdx = uniqIdx + 1; return tostring(p) .. "_" .. uniqIdx end)
   local nearbyUnits = {}
   rawset(_G, "FindUnitsInRadius", function(_, _, _, _, teamFilter)
    local out = {}
    for _, u in ipairs(nearbyUnits) do
     if teamFilter == DOTA_UNIT_TARGET_TEAM_FRIENDLY then
      if u._team == DOTA_TEAM_GOODGUYS then out[#out + 1] = u end
     elseif teamFilter == DOTA_UNIT_TARGET_TEAM_ENEMY then
      if u._team == DOTA_TEAM_BADGUYS then out[#out + 1] = u end
     else
      out[#out + 1] = u
     end
    end
    return out
   end)

   -- 1) modifier_wc_sf_bonuses strict Client-VM load & transmitter round-trip
   for _, mName in ipairs({ "modifier_wc_warcry_bonus", "modifier_wc_gods_strength_bonus", "modifier_wc_lycan_wolf_bonus", "modifier_wc_frost_arrow_slow_bonus" }) do
    assert(linkedMods[mName] ~= nil and linkedMods[mName].file == "winter/modifier_wc_sf_bonuses",
     "gifts.lua must register " .. mName .. " -> winter/modifier_wc_sf_bonuses")
   end
   package.loaded["winter.modifier_wc_sf_bonuses"] = nil
   local savedReq2 = rawget(_G, "require")
   local sfModReqErr = nil
   setIsServer(false)
   rawset(_G, "require", function(m)
    sfModReqErr = "Client VM modifier_wc_sf_bonuses called require(" .. tostring(m) .. ")"
    error(sfModReqErr)
   end)
   local srcPath = (debug and debug.getinfo and debug.getinfo(1, "S").source) or ""
   local sfModPath = srcPath:gsub("^@", ""):gsub("check_snowflakes_r7%.lua$", "modifier_wc_sf_bonuses.lua")
   local sfChunk, sfLoadErr = loadfile(sfModPath)
   assert(sfChunk ~= nil, "Failed to load modifier_wc_sf_bonuses.lua from " .. tostring(sfModPath) .. ": " .. tostring(sfLoadErr))
   sfChunk()
   rawset(_G, "require", savedReq2)
   setIsServer(true)
   assert(sfModReqErr == nil, tostring(sfModReqErr))

   local function roundTrip(modName, kv, parent)
    local cls = rawget(_G, modName)
    assert(cls ~= nil, "Missing class " .. modName)
    local srv = makeModInstance(cls, kv)
    srv.GetParent = function() return parent end
    assert(srv._txEnabled == true, modName .. " must enable CustomTransmitterData on server")
    local tx = srv:AddCustomTransmitterData()
    assertPureData(tx, modName .. ".tx")
    setIsServer(false)
    local cli = makeModInstance(cls, nil)
    cli.GetParent = function() return parent end
    cli:HandleCustomTransmitterData(tx)
    setIsServer(true)
    return srv, cli
   end

   local gsParent = makeHero({ name = "npc_dota_hero_sven" })
   local wcSrv, wcCli = roundTrip("modifier_wc_warcry_bonus", { armor = 5, ms_pct = 6 }, gsParent)
   assert(wcSrv:IsHidden() and wcSrv:IsPurgable() and not wcSrv:IsDebuff())
   assert(wcCli:GetModifierPhysicalArmorBonus() == 5 and wcCli:GetModifierMoveSpeedBonus_Percentage() == 6)
   wcSrv:OnRefresh({ armor = 3, ms_pct = 4 })
   wcCli:HandleCustomTransmitterData(wcSrv:AddCustomTransmitterData())
   assert(wcCli:GetModifierPhysicalArmorBonus() == 3 and wcCli:GetModifierMoveSpeedBonus_Percentage() == 4)

   local gsSrv, gsCli = roundTrip("modifier_wc_gods_strength_bonus", { dmg_pct = 25 }, gsParent)
   assert(gsSrv:IsHidden() and not gsSrv:IsPurgable())
   assert(gsSrv:GetModifierBaseDamageOutgoing_Percentage() == 0 and gsCli:GetModifierBaseDamageOutgoing_Percentage() == 0,
    "modifier_wc_gods_strength_bonus must return 0 without modifier_sven_gods_strength")
   gsParent._mods["modifier_sven_gods_strength"] = {}
   assert(gsSrv:GetModifierBaseDamageOutgoing_Percentage() == 25 and gsCli:GetModifierBaseDamageOutgoing_Percentage() == 25,
    "modifier_wc_gods_strength_bonus must return dmg_pct while modifier_sven_gods_strength is active")

   local wolfSrv, wolfCli = roundTrip("modifier_wc_lycan_wolf_bonus", { hp = 125, dmg = 20 }, gsParent)
   assert(wolfSrv:IsHidden() and not wolfSrv:IsPurgable() and wolfSrv:IsPermanent())
   assert(wolfCli:GetModifierHealthBonus() == 125 and wolfCli:GetModifierBaseAttack_BonusDamage() == 20)

   local slowSrv, slowCli = roundTrip("modifier_wc_frost_arrow_slow_bonus", { slow_pct = 6 }, gsParent)
   assert(slowSrv:IsHidden() and slowSrv:IsDebuff() and slowSrv:IsPurgable())
   assert(slowCli:GetModifierMoveSpeedBonus_Percentage() == -6)
   local slowZero = makeModInstance(rawget(_G, "modifier_wc_frost_arrow_slow_bonus"), { slow_pct = 0 })
   assert(slowZero:GetModifierMoveSpeedBonus_Percentage() == 0 and (1 / slowZero:GetModifierMoveSpeedBonus_Percentage()) > 0,
    "modifier_wc_frost_arrow_slow_bonus must return +0 (not -0) when slow_pct == 0")

   -- 2) gifts.lua Client-VM getter guards + Scepter/Shard 0..14 parity in G.hudData & G.sync
   setIsServer(false)
   local guardMod = setmetatable({ kind = "bounty_hunter", on = { 0, 0, 1, 0 }, h = nil }, { __index = modifier_winter_gifts })
   guardMod.GetParent = function() return nil end
   local cs = guardMod:CheckState()
   assert(type(cs) == "table" and next(cs) == nil, "CheckState guard must return {} with nil parent")
   assert(guardMod:GetModifierSpellAmplify_Percentage() == 0, "GetModifierSpellAmplify_Percentage must return 0 on Client VM")
   guardMod.kind = "drow_ranger"
   guardMod.power = true
   assert(guardMod:GetModifierAttackPointConstant() == nil, "GetModifierAttackPointConstant guard must handle nil parent")
   setIsServer(true)

   local activeSven = makeOwnedHero({
    ownerId = 0,
    name = "npc_dota_hero_sven",
    scepter = false,
    items = {
     [3] = makeItemHandle("item_ultimate_scepter"),
    },
   })
   activeSven._mods["modifier_item_aghanims_shard"] = {}
   local stashedOnly = makeOwnedHero({
    ownerId = 1,
    name = "npc_dota_hero_sven",
    scepter = false,
    items = {
     [6] = makeItemHandle("item_ultimate_scepter"),
     [11] = makeItemHandle("item_aghanims_shard"),
    },
   })
   for idx,hero in ipairs({activeSven,stashedOnly}) do
    hero._ent=2100+idx
    hero._spells={sven_storm_bolt={GetLevel=function() return 1 end}}
    function hero:entindex() return self._ent end
    function hero:FindAbilityByName(name) return self._spells[name] end
   end
   activeSven.GetBaseAttackTime = function() return 1.7 end
   Gifts.mods = {
    [0] = { h = activeSven, kind = "sven", on = { 0, 0, 0, 0 }, stance = 1, power = false, temp = {}, perm = 0, limit = 4, SendBuffRefreshToClients = function() end },
    [1] = { h = stashedOnly, kind = "sven", on = { 0, 0, 0, 0 }, stance = 1, power = false, temp = {}, perm = 0, limit = 4, SendBuffRefreshToClients = function() end },
   }
   local hd0 = Gifts.hudData(0)
   local hd1 = Gifts.hudData(1)
   assert(hd0.hero.scepter == 1 and hd0.hero.shard == 1, "Gifts.hudData must detect active Scepter (0..5) and consumed Shard buff")
   assert(hd1.hero.scepter == 0 and hd1.hero.shard == 0, "Gifts.hudData must NOT report backpack/stashed Scepter/Shard as active")
   local savedPR = rawget(_G, "PlayerResource")
   local savedCGEM = rawget(_G, "CustomGameEventManager")
   local sentGiftsEvent = nil
   rawset(_G, "PlayerResource", { GetPlayer = function() return {} end })
   rawset(_G, "CustomGameEventManager", { Send_ServerToPlayer = function(_, _, ev, data) if ev == "winter_gifts" then sentGiftsEvent = data end end })
   Gifts.sync(0, Gifts.mods[0])
   assert(not Gifts.mods[0].packError, Gifts.mods[0].packError)
   assert(sentGiftsEvent and sentGiftsEvent.scepter == 1 and sentGiftsEvent.shard == 1,
    "Gifts.sync must report scepter=1 and shard=1 for active Scepter/consumed Shard")
   sentGiftsEvent = nil
   Gifts.sync(1, Gifts.mods[1])
   assert(not Gifts.mods[1].packError, Gifts.mods[1].packError)
   assert(sentGiftsEvent and sentGiftsEvent.scepter == 0 and sentGiftsEvent.shard == 0,
    "Gifts.sync must NOT report backpack/stashed Scepter/Shard as active")
   rawset(_G, "PlayerResource", savedPR)
   rawset(_G, "CustomGameEventManager", savedCGEM)

   -- 3) gifts.lua pudge_10 (both pudge_meat_shield and pudge_flesh_heap), sven_10/11/12/13/14, drow_ranger_2
   local scheduled = {}
   local origGiftTimer = Roster.X.timer
   Roster.X.timer = function(h, delay, fn)
    scheduled[#scheduled + 1] = { h = h, delay = delay, fn = fn }
   end
   local function flushTimers()
    local cur = scheduled
    scheduled = {}
    for _, t in ipairs(cur) do
     if t.fn then t.fn() end
    end
   end

   Snowflakes.reset()
   Snowflakes.registerItem(0, "item_chainmail", Snowflakes.createInstance("sf_pudge_10", "legendary")) -- -4s
   local pudgeCdHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_pudge" })
   pudgeCdHero.GetAbsOrigin = function() return mkVec(0, 0, 0) end
   local pudgeCdMod = setmetatable({ h = pudgeCdHero, kind = "pudge", on = { 0, 0, 0, 0 }, buff = {}, temp = {} }, { __index = modifier_winter_gifts })
   for _, abName in ipairs({ "pudge_meat_shield", "pudge_flesh_heap" }) do
    local remCd = 10
    local ab = {
     IsItem = function() return false end,
     GetAbilityName = function() return abName end,
     GetCooldownTimeRemaining = function() return remCd end,
     EndCooldown = function() remCd = 0 end,
     StartCooldown = function(_, v) remCd = v end,
     IsNull = function() return false end,
    }
    pudgeCdMod:OnAbilityExecuted({ unit = pudgeCdHero, ability = ab })
    flushTimers()
    assert(math.abs(remCd - 6) < 1e-6, abName .. " must apply pudge_10 (-4s): expected 6, got " .. tostring(remCd))
   end

   -- sven_10 (+5 armor), sven_11 (+6 ms%), sven_12 (+2.5s), sven_13 (+25% dmg), sven_14 (+5s)
   Snowflakes.reset()
   Snowflakes.registerItem(0, "item_platemail", Snowflakes.createInstance("sf_sven_10", "legendary"))
   Snowflakes.registerItem(0, "item_boots", Snowflakes.createInstance("sf_sven_11", "legendary"))
   Snowflakes.registerItem(0, "item_ogre_axe", Snowflakes.createInstance("sf_sven_12", "legendary"))
   Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_sven_13", "legendary"))
   Snowflakes.registerItem(0, "item_reaver", Snowflakes.createInstance("sf_sven_14", "legendary"))
   local svenHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_sven" })
   svenHero._team = DOTA_TEAM_GOODGUYS
   svenHero.GetTeamNumber = function() return DOTA_TEAM_GOODGUYS end
   svenHero.GetAbsOrigin = function() return mkVec(0, 0, 0) end
   local svenAlly = makeOwnedHero({ ownerId = 1, name = "npc_dota_hero_chen" })
   svenAlly._team = DOTA_TEAM_GOODGUYS
   svenAlly.GetTeamNumber = function() return DOTA_TEAM_GOODGUYS end
   svenAlly.GetAbsOrigin = function() return mkVec(100, 0, 0) end
   nearbyUnits = { svenHero, svenAlly }
   local function makeTimedMod(dur)
    return { _dur = dur, GetRemainingTime = function(s) return s._dur end, SetDuration = function(s, v) s._dur = v end, GetCaster = function() return svenHero end }
   end
   svenHero._mods["modifier_sven_warcry"] = makeTimedMod(8)
   svenAlly._mods["modifier_sven_warcry"] = makeTimedMod(8)
   local svenMod = setmetatable({ h = svenHero, kind = "sven", on = { 0, 0, 0, 0 }, buff = {}, temp = {} }, { __index = modifier_winter_gifts })
   setSimTime(100)
   svenMod:OnAbilityExecuted({
    unit = svenHero,
    ability = {
     IsItem = function() return false end,
     IsNull = function() return false end,
     GetAbilityName = function() return "sven_warcry" end,
     GetSpecialValueFor = function(_, k) return k == "duration" and 8 or (k == "radius" and 700 or 0) end,
    },
   })
   assert(math.abs(svenMod.cryEnd - 110.5) < 1e-6, "sven_12 must extend cryEnd from 108 to 110.5")
   flushTimers()
   assert(math.abs(svenHero._mods["modifier_sven_warcry"]._dur - 10.5) < 1e-6, "sven_12 fallback must extend Sven Warcry to 10.5")
   assert(math.abs(svenAlly._mods["modifier_sven_warcry"]._dur - 10.5) < 1e-6, "sven_12 fallback must extend ally Warcry to 10.5")
   assert(svenHero._mods["modifier_wc_warcry_bonus"]:GetModifierPhysicalArmorBonus() == 5
    and svenAlly._mods["modifier_wc_warcry_bonus"]:GetModifierMoveSpeedBonus_Percentage() == 6,
    "sven_10/11 fallback must attach modifier_wc_warcry_bonus on Sven and allies")
   -- Second cast where SetModifierGainedFilter already ran at simTime=120 -> fallback must NOT double-extend
   setSimTime(120)
   svenHero._mods["modifier_sven_warcry"] = makeTimedMod(10.5)
   svenHero._wcWarcryDurAt = 120
   svenHero._wcWarcryBonusAt = 120
   svenHero._mods["modifier_wc_warcry_bonus"] = nil
   svenMod:OnAbilityExecuted({
    unit = svenHero,
    ability = {
     IsItem = function() return false end,
     IsNull = function() return false end,
     GetAbilityName = function() return "sven_warcry" end,
     GetSpecialValueFor = function(_, k) return k == "duration" and 8 or (k == "radius" and 700 or 0) end,
    },
   })
   flushTimers()
   assert(math.abs(svenHero._mods["modifier_sven_warcry"]._dur - 10.5) < 1e-6, "Warcry fallback must NOT double-extend when filter ran")
   assert(svenHero._mods["modifier_wc_warcry_bonus"] == nil, "Warcry fallback must NOT re-add bonus when filter ran")

   -- God's Strength fallback & no-double-extend
   setSimTime(130)
   svenHero._mods["modifier_sven_gods_strength"] = makeTimedMod(30)
   svenMod:OnAbilityExecuted({
    unit = svenHero,
    ability = {
     IsItem = function() return false end,
     IsNull = function() return false end,
     GetAbilityName = function() return "sven_gods_strength" end,
     GetSpecialValueFor = function(_, k) return k == "duration" and 30 or 0 end,
     GetCooldownTimeRemaining = function() return 0 end,
    },
   })
   flushTimers()
   assert(math.abs(svenHero._mods["modifier_sven_gods_strength"]._dur - 35) < 1e-6, "sven_14 fallback must extend GS to 35s")
   assert(svenHero._mods["modifier_wc_gods_strength_bonus"] and svenHero._mods["modifier_wc_gods_strength_bonus"].dmg_pct == 25,
    "sven_13 fallback must attach modifier_wc_gods_strength_bonus (25%)")
   setSimTime(140)
   svenHero._mods["modifier_sven_gods_strength"] = makeTimedMod(35)
   svenHero._wcGsDurAt = 140
   svenHero._wcGsBonusAt = 140
   svenMod:OnAbilityExecuted({
    unit = svenHero,
    ability = {
     IsItem = function() return false end,
     IsNull = function() return false end,
     GetAbilityName = function() return "sven_gods_strength" end,
     GetSpecialValueFor = function(_, k) return k == "duration" and 30 or 0 end,
     GetCooldownTimeRemaining = function() return 0 end,
    },
   })
   flushTimers()
   assert(math.abs(svenHero._mods["modifier_sven_gods_strength"]._dur - 35) < 1e-6, "GS fallback must NOT double-extend when filter ran")

   -- pack_sven.lua S.dummy (sven_13 + sven_14 + _wcGsSkipDur guard)
   local PackSven = require("winter.pack_sven")
   local savedCreateUnit = rawget(_G, "CreateUnitByName")
   rawset(_G, "CreateUnitByName", function() return nil end)
   local gsDummyHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_sven" })
   gsDummyHero.EmitSound = function() end
   local origAdd = gsDummyHero.AddNewModifier
   local capturedGsKv, sawSkipFlag = nil, false
   gsDummyHero.AddNewModifier = function(self, c, ab, name, kv)
    if name == "modifier_sven_gods_strength" then
     sawSkipFlag = (self._wcGsSkipDur == true)
     capturedGsKv = kv
     self._mods[name] = makeTimedMod(kv.duration)
     return self._mods[name]
    end
    return origAdd(self, c, ab, name, kv)
   end
   local origFindAb = gsDummyHero.FindAbilityByName
   gsDummyHero.FindAbilityByName = function() return { OnSpellStart = function() end } end
   PackSven.dummy({
    GetCaster = function() return gsDummyHero end,
    GetAbilityName = function() return "wc_sven_dummy" end,
    GetCursorPosition = function() return mkVec(0, 0, 0) end,
   })
   gsDummyHero.FindAbilityByName = origFindAb
   rawset(_G, "CreateUnitByName", savedCreateUnit)
   assert(sawSkipFlag and gsDummyHero._wcGsSkipDur == nil, "S.dummy must guard fallback modifier_sven_gods_strength with _wcGsSkipDur and clear it")
   assert(capturedGsKv and math.abs(capturedGsKv.duration - 35) < 1e-6, "S.dummy must apply C.godLife + sven_14 = 35s")
   assert(gsDummyHero._mods["modifier_wc_gods_strength_bonus"] and gsDummyHero._mods["modifier_wc_gods_strength_bonus"].dmg_pct == 25,
    "S.dummy must attach modifier_wc_gods_strength_bonus (25%)")

   -- 4) drow_ranger_2 in gifts.lua (shot.ice) and second_drow.lua (multishot)
   Snowflakes.reset()
   Snowflakes.registerItem(0, "item_blades_of_attack", Snowflakes.createInstance("sf_drow_ranger_2", "legendary")) -- +6 pp
   local drowHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_drow_ranger" })
   local frostAb = { GetLevel = function() return 4 end, GetDuration = function() return 1.5 end }
   drowHero.FindAbilityByName = function(_, k) return k == "drow_ranger_frost_arrows" and frostAb or nil end
   drowHero.GetAverageTrueAttackDamage = function() return 100 end
   local drowTarget = makeHero({ name = "npc_dota_creep_goodguys_melee" })
   drowTarget.winterFoe = true
   drowTarget.IsAlive = function() return true end
   drowTarget.IsMagicImmune = function() return false end
   local drowMod = setmetatable({ h = drowHero, kind = "drow_ranger", on = { 0, 0, 0, 0 }, marks = {}, frost = {}, shots = { [77] = { ice = true } } }, { __index = modifier_winter_gifts })
   drowMod:OnAttackLanded({ attacker = drowHero, target = drowTarget, record = 77 })
   assert(drowTarget._mods["modifier_wc_frost_arrow_slow_bonus"] and drowTarget._mods["modifier_wc_frost_arrow_slow_bonus"]:GetModifierMoveSpeedBonus_Percentage() == -6,
    "gifts.lua shot.ice must attach modifier_wc_frost_arrow_slow_bonus (-6%)")

   local savedSecondDrowMod = package.loaded["winter.second_drow"]
   package.loaded["winter.second_drow"] = nil
   local DrowPkg = require("winter.second_drow")
   local msTarget = makeHero({ name = "npc_dota_creep_badguys_melee" })
   msTarget.winterFoe = true
   msTarget.IsAlive = function() return true end
   msTarget.IsMagicImmune = function() return false end
   msTarget.GetAbsOrigin = function() return mkVec(0, 0, 0) end
   local msOrigAdd = msTarget.AddNewModifier
   msTarget.AddNewModifier = function(self, c, ab, name, kv)
    if name == "modifier_drow_ranger_frost_arrows_slow" then self._mods[name] = kv; return kv end
    return msOrigAdd(self, c, ab, name, kv)
   end
   local msAbCls = rawget(_G, "wc_drow_slide_multishot")
   local savedApplyDmg = rawget(_G, "ApplyDamage")
   rawset(_G, "ApplyDamage", function() return 80 end)
   local msInst = setmetatable({
    _salvos = { s1 = { epoch = require("winter.pack_common").epoch, waveHits = {} } },
    GetCaster = function() return drowHero end,
   }, { __index = msAbCls })
   msInst:OnProjectileHit_ExtraData(msTarget, mkVec(0, 0, 0), { salvoId = "s1", wave = 1, dmgPct = 80, hasFrost = 1 })
   rawset(_G, "ApplyDamage", savedApplyDmg)
   package.loaded["winter.second_drow"] = savedSecondDrowMod
   assert(msTarget._mods["modifier_wc_frost_arrow_slow_bonus"] and msTarget._mods["modifier_wc_frost_arrow_slow_bonus"]:GetModifierMoveSpeedBonus_Percentage() == -6,
    "second_drow.lua multishot must attach modifier_wc_frost_arrow_slow_bonus (-6%)")
   assert(DrowPkg ~= nil)

   Roster.X.timer = origGiftTimer

   -- 5) momentum.lua: primal_beast_1/2/4/5, uproarShard Client-VM guards, sven_16
   Snowflakes.reset()
   Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_primal_beast_1", "legendary")) -- +75 dmg
   Snowflakes.registerItem(0, "item_broadsword", Snowflakes.createInstance("sf_primal_beast_2", "legendary")) -- +0.4 stun
   Snowflakes.registerItem(0, "item_boots", Snowflakes.createInstance("sf_primal_beast_4", "legendary")) -- +25% ramp
   Snowflakes.registerItem(0, "item_boots", Snowflakes.createInstance("sf_primal_beast_5", "legendary")) -- +100 cap
   local hurtLog = {}
   local momMods = {}
   local pbEnemy = makeHero({ name = "npc_dota_creep_badguys_melee" })
   pbEnemy.winterFoe = true
   pbEnemy.IsAlive = function() return true end
   pbEnemy.EmitSound = function() end
   pbEnemy.GetAbsOrigin = function() return mkVec(10, 0, 0) end
   local pbHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_primal_beast", ms = 300 })
   local pbPos = mkVec(0, 0, 0)
   local pbAb = {
    GetLevel = function() return 4 end,
    GetSpecialValueFor = function(_, k)
     if k == "knockback_damage" then return 100 end
     if k == "stun_duration" then return 1.0 end
     if k == "knockback_radius" then return 190 end
     return 0
    end,
   }
   pbHero.GetAbsOrigin = function() return pbPos end
   pbHero.FindAbilityByName = function(_, k) return k == "primal_beast_onslaught" and pbAb or nil end
   pbHero.IsStunned = function() return false end
   pbHero.IsRooted = function() return false end
   pbHero.IsCurrentlyHorizontalMotionControlled = function() return false end
   pbHero.IsCurrentlyVerticalMotionControlled = function() return false end
   pbHero.PassivesDisabled = function() return false end
   pbHero.EmitSound = function() end
   pbHero.StopSound = function() end
   pbHero.GetPhysicalArmorBaseValue = function() return 5 end
   pbHero.GetPhysicalArmorValue = function(s) return 5 + (s._extArmor or 0) + ((s._mods.modifier_wc_pressure and s._mods.modifier_wc_pressure.armorBonus) or 0) end
   pbHero.GetBaseDamageMin = function() return 100 end
   pbHero.GetBaseDamageMax = function() return 100 end
   pbHero.GetAverageTrueAttackDamage = function(s)
    local p = s._mods.modifier_wc_pressure
    return 100 + (s._extAtk or 0) + (p and (p.dmgBonus + 100 * p.dmgPct / 100) or 0)
   end
   pbHero.GetBaseMagicalResistanceValue = function() return 25 end
   pbHero.GetMoveSpeedModifier = function(s, base)
    local b = s._mods.modifier_wc_momentum
    local cap = (b and b.cap) or 950
    return math.min(cap, (base or 300) + (b and b:GetStackCount() or 0))
   end
   local pbOrigAdd = pbEnemy.AddNewModifier
   local stunFlagInside = nil
   local stunDurSeen = nil
   pbEnemy.AddNewModifier = function(self, c, ab, name, kv)
    if name == "modifier_stunned" then
     stunFlagInside = pbHero._wcMomentumDmgActive
     stunDurSeen = kv and kv.duration
    end
    self._mods[name] = kv
    return kv
   end
   local momR = {
    X = {
     live = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive()) end,
     valid = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end,
     now = getSimTime,
     fx = {},
     particle = function() return 1 end,
     pop = function() end,
     cut = function() end,
     hurt = function(h, _, u, dmg)
      hurtLog[#hurtLog + 1] = { dmg = dmg, flag = h._wcMomentumDmgActive }
      if pbHero._boomHurt then error("boom_hurt") end
     end,
    },
    modules = {},
    mod = function(name)
     local t = {}
     function t:GetStackCount() return self._stacks or 0 end
     function t:SetStackCount(v) self._stacks = v end
     momMods[name] = t
     return t
    end,
    skill = function() end,
    val = function(_, _, d) return d end,
    buff = function(_, target, key)
     local cls = momMods[key]
     local inst = makeModInstance(cls, nil)
     target._mods["modifier_wc_" .. key] = inst
     return inst
    end,
    foes = function(_, _, _, fn) fn(pbEnemy) end,
   }
   require("winter.momentum")(momR)
   -- uproarShard Client-VM guards
   local shardCls = momMods["uproarShard"]
   assert(shardCls.GetModifierOverrideAbilitySpecial({}, nil) == 0)
   assert(shardCls.GetModifierOverrideAbilitySpecialValue({}, nil) == 0)
   assert(shardCls.GetModifierStatusResistanceStacking({ GetParent = function() return nil end }) == 0)

   local pbState = { record = function() end, on = { 1, 0, 0, 0 } }
   setSimTime(200.0)
   momR.modules.primal_beast.tick(pbState, nil, pbHero, pbState.on)
   local momBuff = pbHero._mods["modifier_wc_momentum"]
   assert(pbState.cap == 1050 and momBuff.cap == 1050, "primal_beast_5 (+100) must raise cap to 1050")
   assert(math.abs(pbState.effSeconds - 8.0) < 1e-6, "primal_beast_4 (+25%) must lower ramp seconds from 10s to 8s")
   -- Client-VM transmitter round-trip for cap
   local momTx = momBuff:AddCustomTransmitterData()
   setIsServer(false)
   local momCli = makeModInstance(momMods["momentum"], nil)
   momCli:HandleCustomTransmitterData(momTx)
   setIsServer(true)
   assert(momCli:GetModifierMoveSpeed_Limit() == 1050 and momCli:GetModifierMoveSpeed_MaxOverride() == 1050,
    "modifier_wc_momentum must sync cap=1050 to Client VM")
   -- Advance moving past 8.0s (45 ticks of 0.19s = 8.55s) so running activates with primal_beast_1/2
   for step = 1, 45 do
    setSimTime(200.0 + step * 0.19)
    pbPos = mkVec(step * 40, 0, 0)
    momR.modules.primal_beast.tick(pbState, nil, pbHero, pbState.on)
   end
   assert(pbState.running == true, "primal_beast_4 (+25%) must reach running state by 8.55s")
   assert(#hurtLog == 1 and hurtLog[1].dmg == 175 and hurtLog[1].flag == true,
    "primal_beast_1 (+75) must deal 175 dmg with _wcMomentumDmgActive=true inside X.hurt")
   assert(math.abs((stunDurSeen or 0) - 1.4) < 1e-6 and stunFlagInside == true,
    "primal_beast_2 (+0.4) must stun for 1.4s with _wcMomentumDmgActive=true inside AddNewModifier")
   assert(pbHero._wcMomentumDmgActive == nil, "_wcMomentumDmgActive must be cleared after collision")
   -- Error path must still clear _wcMomentumDmgActive
   pbHero._boomHurt = true
   setSimTime(getSimTime() + 2.0)
   pbPos = mkVec(pbPos.x + 40, 0, 0)
   momBuff.touch = nil
   momBuff.hit = {}
   local okBoom = pcall(momR.modules.primal_beast.tick, pbState, nil, pbHero, pbState.on)
   pbHero._boomHurt = false
   assert(not okBoom and pbHero._wcMomentumDmgActive == nil, "_wcMomentumDmgActive must be cleared even if X.hurt errors")
   pbEnemy.AddNewModifier = pbOrigAdd

   -- sven_16 (+25% legendary) on S.tick
   Snowflakes.reset()
   local svenInnateHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_sven" })
   svenInnateHero._extArmor = 20
   svenInnateHero._extAtk = 200
   svenInnateHero.GetPhysicalArmorBaseValue = pbHero.GetPhysicalArmorBaseValue
   svenInnateHero.GetPhysicalArmorValue = pbHero.GetPhysicalArmorValue
   svenInnateHero.GetBaseDamageMin = pbHero.GetBaseDamageMin
   svenInnateHero.GetBaseDamageMax = pbHero.GetBaseDamageMax
   svenInnateHero.GetAverageTrueAttackDamage = pbHero.GetAverageTrueAttackDamage
   svenInnateHero.GetBaseMagicalResistanceValue = pbHero.GetBaseMagicalResistanceValue
   local siStateBase = { on = { 0, 0, 0, 1 } }
   momR.modules.sven.tick(siStateBase, nil, svenInnateHero, siStateBase.on)
   assert(math.abs(siStateBase.svenInnate.dmgBonus - 30) < 1e-6 and math.abs(siStateBase.svenInnate.armorBonus - (10 - 50 * 0.16)) < 1e-6)
   Snowflakes.registerItem(0, "item_sange", Snowflakes.createInstance("sf_sven_16", "legendary")) -- +25%
   momR.modules.sven.tick(siStateBase, nil, svenInnateHero, siStateBase.on)
   assert(math.abs(siStateBase.svenInnate.dmgBonus - 37.5) < 1e-6, "sven_16 (+25%) must scale dmgBonus from 30 to 37.5")
   assert(math.abs(siStateBase.svenInnate.armorBonus - (12.5 - 50 * 0.16)) < 1e-6, "sven_16 (+25%) must scale armorFromAtk from 10 to 12.5")

   -- 6) chen.lua chen_12 (+20 HP/s HoT over 10 ticks, skips dead, feeds Gift 4 barrier)
   Snowflakes.reset()
   Snowflakes.registerItem(0, "item_mekansm", Snowflakes.createInstance("sf_chen_12", "legendary")) -- +20 HP/s
   local chenTimers = {}
   local chenLiveAlly = makeHero({ hp = 950, maxHp = 1000 })
   chenLiveAlly.IsAlive = function() return true end
   local chenDeadAlly = makeHero({ hp = 0, maxHp = 1000 })
   chenDeadAlly.IsAlive = function() return false end
   local chenHotHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_chen" })
   chenHotHero.GetAbsOrigin = function() return mkVec(0, 0, 0) end
   local chenHotR = {
    X = {
     live = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive()) end,
     valid = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end,
     fx = {},
     all = function() return {} end,
     timer = function(_, delay, fn) chenTimers[#chenTimers + 1] = { delay = delay, fn = fn } end,
    },
    config = { chen = { link = 0.5, convert = 0.5, barrier = 0.5 } },
    modules = {},
    mod = function() return {} end,
    skill = function() return {} end,
    val = function(_, _, d) return d end,
    allies = function(_, _, _, fn) fn(chenLiveAlly); fn(chenDeadAlly) end,
    buff = function(_, target, name)
     local inst = { _s = 0, GetStackCount = function(s) return s._s end, SetStackCount = function(s, v) s._s = v end }
     target._mods["modifier_wc_" .. name] = inst
     return inst
    end,
   }
   require("winter.chen")(chenHotR)
   local chenHotState = { h = chenHotHero, on = { 0, 0, 0, 1 } }
   chenHotR.modules.chen.cast(chenHotState, {
    unit = chenHotHero,
    ability = {
     GetAbilityName = function() return "chen_hand_of_god" end,
     GetSpecialValueFor = function(_, k) if k == "hot_duration" then return 10 end return 0 end,
     IsNull = function() return false end,
    },
   }, chenHotHero, chenHotState.on)
   assert(#chenTimers == 1 and chenTimers[1].delay == 1.0, "chen_12 must schedule 1.0s HoT timer")
   local tickCount = 0
   local nextRet = 1.0
   while nextRet ~= nil and tickCount < 20 do
    tickCount = tickCount + 1
    nextRet = chenTimers[1].fn()
   end
   assert(tickCount == 10 and nextRet == nil, "chen_12 must run exactly 10 ticks and terminate (got " .. tostring(tickCount) .. ")")
   assert(#chenLiveAlly._healLog == 10 and chenLiveAlly._healLog[10] == 20, "chen_12 must heal living ally 20 HP per tick")
   assert(#chenDeadAlly._healLog == 0, "chen_12 must skip dead allies")
   -- Start at 950/1000, +20*10=200 => 150 excess * 0.5 convert = 75 barrier
   assert(chenLiveAlly._mods["modifier_wc_excess"] and chenLiveAlly._mods["modifier_wc_excess"]:GetStackCount() == 75,
    "chen_12 excess HoT must feed Gift 4 barrier (expected 75)")

   -- 7) winter.waves techies_12 (+100 legendary) Gift 4 Mine Pinball knockback radius hook
   Snowflakes.reset()
   local savedVecGlobal = rawget(_G, "Vector")
   local savedGetGround = rawget(_G, "GetGroundPosition")
   local savedBossImm = package.loaded["winter.boss_immunity"]
   local savedPackCommon = package.loaded["winter.pack_common"]
   local savedComplexCfg = package.loaded["winter.complex_cfg"]
   local savedWaves = package.loaded["winter.waves"]
   local mkWaveVec
   mkWaveVec = function(x, y, z)
    return {
     x = x or 0, y = y or 0, z = z or 0,
     Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
    }
   end
   local okW, errW = pcall(function()
    rawset(_G, "Vector", mkWaveVec)
    rawset(_G, "GetGroundPosition", function(p) return mkWaveVec(p.x, p.y, 0) end)
    local Xw = require("winter.pack_common")
    local origAll, origArc, origSafe, origLog, origNow, origLive, origValid, origEpoch =
     Xw.all, Xw.arc, Xw.safe, Xw.log, Xw.now, Xw.live, Xw.valid, Xw.epoch
    local okWInner, errWInner = pcall(function()
     local scanRadii = {}
     local arcDests = {}
     local farEnemy = {
      winterFoe = true,
      IsNull = function() return false end,
      IsAlive = function() return true end,
      IsRealHero = function() return false end,
      IsIllusion = function() return false end,
      GetTeamNumber = function() return 3 end,
      GetAbsOrigin = function() return mkWaveVec(550, 0, 0) end,
      IsCurrentlyHorizontalMotionControlled = function() return false end,
      IsCurrentlyVerticalMotionControlled = function() return false end,
      HasModifier = function() return false end,
      FindModifierByName = function() return nil end,
     }
     Xw.epoch = (origEpoch or 0) + 1
     Xw.now = function() return 100.0 end
     Xw.valid = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) end
     Xw.live = function(u) return u ~= nil and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive()) end
     Xw.log = function() end
     Xw.safe = function(_, _, dest) return dest end
     Xw.all = function(_, bp, radius)
      scanRadii[#scanRadii + 1] = radius
      local d = math.sqrt((farEnemy:GetAbsOrigin().x - bp.x)^2 + (farEnemy:GetAbsOrigin().y - bp.y)^2)
      return d <= radius and { farEnemy } or {}
     end
     Xw.arc = function(_, _, v, dest, _, _, _, onDone)
      arcDests[#arcDests + 1] = { u = v, x = dest.x, y = dest.y }
      if onDone then onDone() end
      return true
     end
     local techHero = makeOwnedHero({ ownerId = 0, name = "npc_dota_hero_techies" })
     techHero.GetTeamNumber = function() return 2 end
     techHero._mods["modifier_winter_gifts"] = {
      has = function(_, k, idx) return k == "techies" and idx == 4 end,
     }
     local landMinesAb = {
      GetAbilityName = function() return "techies_land_mines" end,
      GetSpecialValueFor = function(_, k) return k == "radius" and 500 or 0 end,
     }
     techHero.FindAbilityByName = function(_, k) return k == "techies_land_mines" and landMinesAb or nil end
     local Waves = require("winter.waves")
     -- Base (no sf_techies_12): radius 500 misses enemy at 550
     Waves.emit(techHero, mkWaveVec(0, 0, 0), 4, 0, {})
     assert(scanRadii[#scanRadii] == 500 and #arcDests == 0,
      "waves.lua without techies_12 must scan radius 500 and miss enemy at 550")
     -- With sf_techies_12 legendary (+100): radius 600 hits enemy at 550
     Snowflakes.registerItem(0, "item_ogre_axe", Snowflakes.createInstance("sf_techies_12", "legendary"))
     Waves.emit(techHero, mkWaveVec(0, 0, 0), 4, 0, {})
     assert(scanRadii[#scanRadii] == 600 and #arcDests == 1,
      "waves.lua with techies_12 (+100) must scan radius 600 and launch enemy at 550")
     -- Client VM guard: sfStat must return 0 on Client VM
     setIsServer(false)
     Waves.emit(techHero, mkWaveVec(0, 0, 0), 4, 0, {})
     setIsServer(true)
     assert(scanRadii[#scanRadii] == 500 and #arcDests == 1,
      "waves.lua techies_12 hook must return 0 on Client VM")
    end)
    Xw.all, Xw.arc, Xw.safe, Xw.log, Xw.now, Xw.live, Xw.valid, Xw.epoch =
     origAll, origArc, origSafe, origLog, origNow, origLive, origValid, origEpoch
    if not okWInner then error(errWInner, 0) end
   end)
   rawset(_G, "Vector", savedVecGlobal)
   rawset(_G, "GetGroundPosition", savedGetGround)
   package.loaded["winter.boss_immunity"] = savedBossImm
   package.loaded["winter.pack_common"] = savedPackCommon
   package.loaded["winter.complex_cfg"] = savedComplexCfg
   package.loaded["winter.waves"] = savedWaves
   if not okW then error(errW, 0) end
end

  runWave2CTests({
   linkedMods = linkedMods,
   Snowflakes = Snowflakes,
   Gifts = Gifts,
   Roster = Roster,
   makeModInstance = makeModInstance,
   makeHero = makeHero,
   makeOwnedHero = makeOwnedHero,
   makeItemHandle = makeItemHandle,
   assertPureData = assertPureData,
   getSimTime = function() return simTime end,
   setSimTime = function(v) simTime = v end,
   setIsServer = function(v) isServerFlag = v end,
  })

  -- ----------------------------------------------------------------------
  -- Direction H Regressions:
  --  1. Synchronous dota_item_combined inside AddItemByName preserves offer.socket
  --  2. Transient ground-drop / courier grace window (DROP_GRACE_SEC = 10.0)
  -- ----------------------------------------------------------------------
  local function makeInvHero(pid, startGold, startEnt)
   local h = {
    _pid = pid,
    _gold = startGold or 5000,
    _slots = {},
    _nextEnt = startEnt or 900,
    _mods = {},
   }
   function h:IsNull() return false end
   function h:GetPlayerOwnerID() return self._pid end
   function h:GetGold() return self._gold end
   function h:SpendGold(amt) self._gold = math.max(0, self._gold - amt) end
   function h:ModifyGold(d) self._gold = math.max(0, self._gold + d) end
   function h:GetItemInSlot(slot) return self._slots[slot] end
   function h:AddItemByName(name)
    for slot = 0, 14 do
     if not self._slots[slot] then
      self._nextEnt = self._nextEnt + 1
      local ei = self._nextEnt
      local it = {
       _ent = ei,
       _name = name,
       IsNull = function() return false end,
       entindex = function() return ei end,
       GetAbilityName = function() return name end,
      }
      self._slots[slot] = it
      return it
     end
    end
    return nil
   end
   function h:RemoveItem(it)
    for slot = 0, 14 do
     if self._slots[slot] == it then self._slots[slot] = nil; return true end
    end
    return false
   end
   function h:FindModifierByName(n) return self._mods[n] end
   function h:AddNewModifier(_, _, n, kv)
    local cls = rawget(_G, n)
    if cls then
     local m = makeModInstance(cls, kv)
     self._mods[n] = m
     return m
    end
    return nil
   end
   function h:RemoveModifierByName(n) self._mods[n] = nil end
   return h
  end

  -- 1a. Sync dota_item_combined with 1 tracked component + bought component socket
  Snowflakes.reset()
  Economy.reset()
  simTime = 200.0
  local scHero = makeInvHero(71, 5000, 1000)
  local scBlade = scHero:AddItemByName("item_blades_of_attack")
  Snowflakes.registerItem(71, "item_blades_of_attack", Snowflakes.createInstance("sf_sven_1", "common"), { entindex = scBlade:entindex(), slot = 0, maxSockets = 1 })
  local scShop = Economy.generateShop(71, 1, { hero = "sven" }, {}, RNG.newStream(771, "eco"))
  scShop.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_2", "rare"), socketTag = "clean", locked = false, purchased = false }
  scHero.AddItemByName = function(self)
   self._slots[0] = nil
   local bm = { _ent = 1500, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 1500 end, GetAbilityName = function() return "item_blade_mail" end }
   self._slots[0] = bm
   -- Simulate real engine synchronous dota_item_combined BEFORE AddItemByName returns!
   Snowflakes.reconcileInventory(71, self, { itemName = "item_blade_mail", allowCombine = true, now = simTime })
   return bm
  end
  local scBuy = Economy.purchaseShopSlot(71, 1, scHero, "columns")
  assert(scBuy.ok and scBuy.snowflakeItem ~= nil, "Sync combine buy must return crafted snowflakeItem")
  assert(scBuy.snowflakeItem.itemName == "item_blade_mail" and #scBuy.snowflakeItem.sockets == 2 and scBuy.snowflakeItem.maxSockets == 2,
   "Sync dota_item_combined must preserve BOTH existing component socket and bought offer.socket")
  assert(scBuy.snowflakeItem.sockets[1].flakeId == "sf_sven_1" and scBuy.snowflakeItem.sockets[2].flakeId == "sf_sven_2",
   "Sync combine must preserve exact flake IDs sf_sven_1 and sf_sven_2")
  assert(Snowflakes.pendingBuySocket[71] == nil, "pendingBuySocket must be cleared immediately after AddItemByName")

  -- 1b. Sync dota_item_combined with EMPTY playerItems (combining untracked item + bought socketed component)
  Snowflakes.reset()
  Economy.reset()
  local euHero = makeInvHero(72, 5000, 1100)
  local euUntracked = euHero:AddItemByName("item_blades_of_attack")
  Snowflakes.reconcileInventory(72, euHero, { now = simTime })
  local euShop = Economy.generateShop(72, 1, { hero = "sven" }, {}, RNG.newStream(772, "eco"))
  euShop.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_2", "epic"), socketTag = "clean", locked = false, purchased = false }
  euHero.AddItemByName = function(self)
   assert(euUntracked ~= nil)
   self._slots[0] = nil
   local bm = { _ent = 1600, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 1600 end, GetAbilityName = function() return "item_blade_mail" end }
   self._slots[0] = bm
   Snowflakes.reconcileInventory(72, self, { itemName = "item_blade_mail", allowCombine = true, now = simTime })
   return bm
  end
  local euBuy = Economy.purchaseShopSlot(72, 1, euHero, "columns")
  assert(euBuy.ok and euBuy.snowflakeItem ~= nil and euBuy.snowflakeItem.itemName == "item_blade_mail"
   and #euBuy.snowflakeItem.sockets == 1 and euBuy.snowflakeItem.sockets[1].flakeId == "sf_sven_2",
   "Sync combine with empty playerItems must still transfer offer.socket onto combined item")

  -- 1c. Sync dota_item_combined when combined item is absent from slots 0..14 -> preserves offer.socket in stash
  Snowflakes.reset()
  Economy.reset()
  local stHero = makeInvHero(73, 5000, 1200)
  local stShop = Economy.generateShop(73, 1, { hero = "sven" }, {}, RNG.newStream(773, "eco"))
  stShop.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_1", "rare"), socketTag = "clean", locked = false, purchased = false }
  stHero.AddItemByName = function(self)
   Snowflakes.reconcileInventory(73, self, { itemName = "item_blade_mail", allowCombine = true, now = simTime })
   return { _ent = 1700, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 1700 end, GetAbilityName = function() return "item_blade_mail" end }
  end
  local stBuy = Economy.purchaseShopSlot(73, 1, stHero, "columns")
  assert(stBuy.ok and #Snowflakes.getStash(73) == 1 and Snowflakes.getStash(73)[1].flakeId == "sf_sven_1",
   "Sync combine with missing combined slot handle must stash offer.socket instead of dropping it")

  -- 2. Transient Ground-Drop / Courier Grace Window (DROP_GRACE_SEC = 10.0)
  Snowflakes.reset()
  Economy.reset()
  assert(Snowflakes.DROP_GRACE_SEC == 10.0, "DROP_GRACE_SEC must equal 10.0s")
  local drHero = makeInvHero(74, 5000, 1300)
  local drItem = drHero:AddItemByName("item_chainmail")
  local drRec = Snowflakes.registerItem(74, "item_chainmail", Snowflakes.createInstance("sf_chen_8", "rare"), { entindex = drItem:entindex(), slot = 0, maxSockets = 1 })
  Snowflakes.applyToHero(74, drHero)
  assert(math.abs(Snowflakes.getStat(74, "chen_8") - 1.0) < 1e-6, "Setup: active item gives +1.0 chen_8")
  -- Drop item onto ground at t=300
  drHero._slots[0] = nil
  local gDrop = Snowflakes.reconcileInventory(74, drHero, { allowCombine = false, now = 300.0 })
  assert(gDrop.changed == true and #gDrop.pruned == 0 and Snowflakes.playerItems[74][drRec.uid] ~= nil and drRec.missingSince == 300.0,
   "Dropping item must enter missingSince grace without wiping record")
  assert(Snowflakes.getStat(74, "chen_8") == 0 and Snowflakes.aggregateStats(74, drHero).snowflakeCount == 0,
   "Dropped item in grace must NOT contribute passive stats")
  -- Unrelated combine during grace must NOT swallow dropped item
  local drComp = drHero:AddItemByName("item_blades_of_attack")
  Snowflakes.registerItem(74, "item_blades_of_attack", Snowflakes.createInstance("sf_sven_1", "common"), { entindex = drComp:entindex(), slot = 0, maxSockets = 1 })
  drHero._slots[0] = nil
  drHero._slots[1] = { _ent = 1800, _name = "item_broadsword", IsNull = function() return false end, entindex = function() return 1800 end, GetAbilityName = function() return "item_broadsword" end }
  local gComb = Snowflakes.reconcileInventory(74, drHero, { itemName = "item_broadsword", allowCombine = true, now = 301.0 })
  assert(gComb.crafted ~= nil and #gComb.crafted.sockets == 1 and gComb.crafted.sockets[1].flakeId == "sf_sven_1" and Snowflakes.playerItems[74][drRec.uid] ~= nil,
   "Dropped item inside grace window must NOT be swallowed by unrelated combine")
  -- Pick up item at t=302.0 (2s later < 10s grace) -> preserves ALL snowflakes and restores stats!
  drHero._slots[2] = drItem
  local gPick = Snowflakes.reconcileInventory(74, drHero, { allowCombine = false, now = 302.0 })
  assert(gPick.changed == true and drRec.missingSince == nil and math.abs(Snowflakes.getStat(74, "chen_8") - 1.0) < 1e-6,
   "Picking item back up within 2s must clear missingSince and restore all snowflakes")
  -- Drop again at t=310.0, leave until t=321.0 (11s > 10s grace) -> purged!
  drHero._slots[2] = nil
  Snowflakes.reconcileInventory(74, drHero, { allowCombine = false, now = 310.0 })
  assert(Snowflakes.playerItems[74][drRec.uid] ~= nil and drRec.missingSince == 310.0)
  local gExp = Snowflakes.reconcileInventory(74, drHero, { allowCombine = false, now = 321.0 })
  assert(gExp.changed == true and #gExp.pruned == 1 and gExp.pruned[1].uid == drRec.uid and Snowflakes.playerItems[74][drRec.uid] == nil,
   "Leaving item dropped for 11s (> 10s grace) must purge tracked record")
  -- Picking up purged handle at t=322.0 must NOT revive purged snowflakes
  drHero._slots[2] = drItem
  Snowflakes.reconcileInventory(74, drHero, { allowCombine = false, now = 322.0 })
  assert(Snowflakes.playerItems[74][drRec.uid] == nil and Snowflakes.getStat(74, "chen_8") == 0,
   "Re-picking item after grace expiry must NOT revive purged snowflakes")
  -- Explicit Economy.sellItem bypasses grace and purges immediately!
  local sellIt = drHero:AddItemByName("item_chainmail")
  local sellRec = Snowflakes.registerItem(74, "item_chainmail", Snowflakes.createInstance("sf_chen_8", "legendary"), { entindex = sellIt:entindex(), slot = 3, maxSockets = 1 })
  local goldPreSell = drHero:GetGold()
  local sellRes = Economy.sellItem(74, sellRec.uid, drHero, Snowflakes)
  assert(sellRes.ok == true and drHero:GetGold() > goldPreSell and Snowflakes.playerItems[74][sellRec.uid] == nil and Snowflakes.getStat(74, "chen_8") == 0,
   "Economy.sellItem must bypass DROP_GRACE_SEC and purge item snowflakes immediately")

  -- M5: Yaykin eggs non-socketable + negative socket preservation on fallback combines + pendingBuySocket error rollback
  assert(Snowflakes.isNonSocketableItem("item_wc_yaykin_egg") == true, "M5: item_wc_yaykin_egg must be non-socketable")
  assert(Snowflakes.isNonSocketableItem("item_wc_yaykin_egg_slot") == true, "M5: item_wc_yaykin_egg_slot must be non-socketable")
  Snowflakes.reset()
  Economy.reset()
  local negHero = makeInvHero(75, 5000, 1400)
  local negShop = Economy.generateShop(75, 1, { hero = "sven" }, {}, RNG.newStream(775, "eco"))
  local negSock = { kind = "negative", negativeId = "neg_brittle", stat = "armor", value = -6, label = "brittle" }
  negShop.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = negSock, socketTag = "negative", locked = false, purchased = false }
  negHero.AddItemByName = function(self)
   Snowflakes.reconcileInventory(75, self, { itemName = "item_blade_mail", allowCombine = true, now = simTime })
   return { _ent = 1900, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 1900 end, GetAbilityName = function() return "item_blade_mail" end }
  end
  local negBuy = Economy.purchaseShopSlot(75, 1, negHero, "columns")
  assert(negBuy.ok and negBuy.snowflakeItem ~= nil and negBuy.snowflakeItem.sockets[1].kind == "negative" and negBuy.snowflakeItem.sockets[1].value == -6,
   "M5: Sync combine fallback must preserve standalone negative instead of silently cleansing it")
  -- Economy fallback combine path (non-sync grant returns different item name with missing handle) preserves negative
  Snowflakes.reset()
  Economy.reset()
  local negHero2 = makeInvHero(76, 5000, 1500)
  local negShop2 = Economy.generateShop(76, 1, { hero = "sven" }, {}, RNG.newStream(776, "eco"))
  negShop2.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = negSock, socketTag = "negative", locked = false, purchased = false }
  negHero2.AddItemByName = function()
   return { _ent = 1901, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 1901 end, GetAbilityName = function() return "item_blade_mail" end }
  end
  local negBuy2 = Economy.purchaseShopSlot(76, 1, negHero2, "columns")
  assert(negBuy2.ok and negBuy2.snowflakeItem ~= nil and negBuy2.snowflakeItem.sockets[1].kind == "negative" and negBuy2.snowflakeItem.sockets[1].value == -6,
   "M5: Economy fallback combine must preserve standalone negative instead of silently cleansing it")
  -- pendingBuySocket error rollback when okCall throws after pendingBuy.consumed=true (both crafted & stashEntry)
  Snowflakes.reset()
  Economy.reset()
  local rbHero = makeInvHero(77, 5000, 1600)
  local rbShop = Economy.generateShop(77, 1, { hero = "sven" }, {}, RNG.newStream(777, "eco"))
  rbShop.columns[1] = { itemId = "item_chainmail", itemName = "item_chainmail", baseCost = 550, price = 500, varianceTag = "normal", socket = Snowflakes.createInstance("sf_sven_1", "rare"), socketTag = "clean", locked = false, purchased = false }
  local origRbAdd = rbHero.AddItemByName
  rbHero.AddItemByName = function(self)
   Snowflakes.reconcileInventory(77, self, { itemName = "item_blade_mail", allowCombine = true, now = simTime })
   error("sync_combine_boom")
  end
  local rbBuy = Economy.purchaseShopSlot(77, 1, rbHero, "columns")
  rbHero.AddItemByName = origRbAdd
  assert(not rbBuy.ok and rbBuy.reason == "apply_error" and rbHero:GetGold() == 5000 and #Snowflakes.getStash(77) == 0,
   "M5: Throwing after sync stash combine must roll back stashEntry and refund gold")
  local rbComp = rbHero:AddItemByName("item_blades_of_attack")
  rbHero.AddItemByName = function(self)
   self._slots[0] = nil
   local bm = { _ent = 1950, _name = "item_blade_mail", IsNull = function() return false end, entindex = function() return 1950 end, GetAbilityName = function() return "item_blade_mail" end }
   self._slots[0] = bm
   Snowflakes.reconcileInventory(77, self, { itemName = "item_blade_mail", allowCombine = true, now = simTime })
   error("crafted_combine_boom")
  end
  local rbBuy2 = Economy.purchaseShopSlot(77, 1, rbHero, "columns")
  rbHero.AddItemByName = origRbAdd
  assert(not rbBuy2.ok and rbBuy2.reason == "apply_error" and rbHero:GetGold() == 5000 and next(Snowflakes.playerItems[77] or {}) == nil,
   "M5: Throwing after sync crafted combine must roll back crafted item and refund gold")
  assert(rbComp ~= nil)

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
