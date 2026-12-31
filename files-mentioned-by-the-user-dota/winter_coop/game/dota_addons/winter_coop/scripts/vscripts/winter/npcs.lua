-- R6 §5.1-§5.9 All 9 Approved NPCs & Random In-Combat Encounters:
-- Rest NPCs (6): 3 Safe Room Merchants, Old Year, Master (6 services, after normal 2/5/8),
--   Mephistopheles (10-deal pool, after normal 1/4/7), Yaykin (Act I/II Egg quest),
--   Oracle (every rest, Diviner's Deck 5 cards, Fool +50% direct creep kills cap).
-- Random In-Combat Encounters (3): Timbersaw (Reactive Armor 20 stacks / 5200g cap, 2 fights),
--   Ogre Magi Strength-Tester (discrete spell hits -> exact x5 free irreversible STR<->INT swap,
--   NO numeric example in warning UI!), Phoenix (20-hit Supernova defend without burn DoT -> paid self-Supernova).
local RNG = require("winter.rng")
local Snowflakes = require("winter.snowflakes")
local Trace = require("winter.trace")

local NPCs = {}

NPCs.ASSETS = {
 treeModel = "models/props_tree/tree_pine_01_heavysnow.vmdl",
 eggUnit = "npc_winter_phoenix_egg",
 eggModel = "models/heroes/phoenix/phoenix_egg.vmdl",
 attackerUnit = "npc_winter_pinecone",
 particles = {
  tinkerRearm = "particles/units/heroes/hero_tinker/tinker_rearm.vpcf",
  oracleFalsePromise = "particles/units/heroes/hero_oracle/oracle_false_promise.vpcf",
  doomDoom = "particles/units/heroes/hero_doom_bringer/doom_bringer_doom.vpcf",
  timberChain = "particles/units/heroes/hero_shredder/shredder_timberchain.vpcf",
  timberWhirl = "particles/units/heroes/hero_shredder/shredder_whirling_death.vpcf",
  ogreMulticast = "particles/units/heroes/hero_ogre_magi/ogre_magi_multicast.vpcf",
  phoenixEgg = "particles/units/heroes/hero_phoenix/phoenix_supernova_egg.vpcf",
  phoenixReborn = "particles/units/heroes/hero_phoenix/phoenix_supernova_reborn.vpcf",
  phoenixDeath = "particles/units/heroes/hero_phoenix/phoenix_supernova_death.vpcf",
  coins = "particles/generic_gameplay/lasthit_coins.vpcf",
  coinsBig = "particles/units/heroes/hero_bounty_hunter/bounty_hunter_track_reward.vpcf",
 },
 soundFiles = {
  "soundevents/game_sounds_heroes/game_sounds_tinker.vsndevts",
  "soundevents/game_sounds_heroes/game_sounds_oracle.vsndevts",
  "soundevents/game_sounds_heroes/game_sounds_doombringer.vsndevts",
  "soundevents/game_sounds_heroes/game_sounds_shredder.vsndevts",
  "soundevents/game_sounds_heroes/game_sounds_ogre_magi.vsndevts",
  "soundevents/game_sounds_heroes/game_sounds_phoenix.vsndevts",
  "soundevents/game_sounds_heroes/game_sounds_warlock.vsndevts",
 },
}

NPCs.LABELS = {
 master = "Снежиночный Мастер",
 oracle = "Оракул",
 mephistopheles = "Мефистофель",
 yaykin = "Яйкин",
 timber = "Тимберсоу",
 ogre_magi = "Огр-Маг",
 phoenix = "Феникс",
}

NPCs.KB_ORACLE_CARDS = {
 death = { id = "death", label = "Смерть (Death)", desc = "+40% к урону от заклинаний на следующий бой.", spellDmgPct = 40 },
 fool = { id = "fool", label = "Шут (Fool)", desc = "+50% бонус золота за прямые убийства крипов.", directKillGoldCapPct = 50 },
 world = { id = "world", label = "Мир (World)", desc = "+150% к интеллекту на следующий бой.", intPct = 150 },
 lovers = { id = "lovers", label = "Влюблённые (Lovers)", desc = "+40% к исходящему лечению на следующий бой.", healAmpPct = 40 },
 tower = { id = "tower", label = "Башня (Tower)", desc = "Барьер 400 урона, восстанавливается через 7с без урона.", maxBarrier = 400 },
}

function NPCs.precache(ctx)
 if PrecacheModel then
  pcall(PrecacheModel, NPCs.ASSETS.treeModel, ctx)
  pcall(PrecacheModel, NPCs.ASSETS.eggModel, ctx)
 end
 if PrecacheUnitByNameSync then
  pcall(PrecacheUnitByNameSync, NPCs.ASSETS.eggUnit, ctx)
  pcall(PrecacheUnitByNameSync, NPCs.ASSETS.attackerUnit, ctx)
 end
 if PrecacheResource then
  for _, p in pairs(NPCs.ASSETS.particles) do
   pcall(PrecacheResource, "particle", p, ctx)
  end
  for _, sf in ipairs(NPCs.ASSETS.soundFiles) do
   pcall(PrecacheResource, "soundfile", sf, ctx)
  end
 end
end

local function safePlayFx(path, target, pos, attach, keep)
 local pm = rawget(_G, "ParticleManager")
 if not pm or not pm.CreateParticle then return nil end
 local pattach = attach or (target and rawget(_G, "PATTACH_ABSORIGIN_FOLLOW") or rawget(_G, "PATTACH_WORLDORIGIN")) or 0
 local ok, fx = pcall(pm.CreateParticle, pm, path, pattach, target)
 if not ok or not fx then return nil end
 local p = pos or (target and target.GetAbsOrigin and target:GetAbsOrigin()) or nil
 if p and pm.SetParticleControl then
  pcall(pm.SetParticleControl, pm, 0, p)
 end
 if not keep and pm.ReleaseParticleIndex then
  pcall(pm.ReleaseParticleIndex, pm, fx)
  return nil
 end
 return fx
end

local function safeDestroyFx(fx)
 if not fx then return end
 local pm = rawget(_G, "ParticleManager")
 if pm then
  if pm.DestroyParticle then pcall(pm.DestroyParticle, pm, fx, false) end
  if pm.ReleaseParticleIndex then pcall(pm.ReleaseParticleIndex, pm, fx) end
 end
end

local function safePlaySound(name, target)
 local emit = rawget(_G, "EmitSoundOn")
 if emit and target then
  pcall(emit, name, target)
  return true
 end
 return false
end

local function isEntAlive(u)
 return u ~= nil and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive())
end

local function isEntValid(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function removeEnt(u)
 if isEntValid(u) and UTIL_Remove then
  pcall(UTIL_Remove, u)
 end
end

local function getTime()
 if GameRules and GameRules.GetGameTime then
  local ok, t = pcall(GameRules.GetGameTime, GameRules)
  if ok and type(t) == "number" then return t end
 end
 return 0
end

-- 1. Master (appears after normal encounters 2, 5, 8) — exact 6 services
NPCs.MASTER_SERVICES = {
 extract = { id = "extract", label = "Извлечь снежинку", cost = 300 },
 delete = { id = "delete", label = "Удалить снежинку/дефект", cost = 400 },
 replace = { id = "replace", label = "Заменить снежинку", cost = 600 },
 destroy = { id = "destroy", label = "Разобрать предмет с сохранением сокетов", cost = 500 },
 copy = { id = "copy", label = "Скопировать снежинку (75% стоимости)", costPct = 0.75 },
 fill = { id = "fill", label = "Заполнить пустой сокет", cost = 800 },
}

-- 2. Mephistopheles (appears after normal encounters 1, 4, 7) — exact 10-deal pool aligned to KB §15.5 (H8)
NPCs.MEPHISTO_DEALS = {
 { id = "glass_cannon", label = "+20% исходящего урона / +15% получаемого урона", bonus = { dmg_out_pct = 20 }, penalty = { dmg_in_pct = 15 } },
 { id = "spell_overclock", label = "+20% урона заклинаний / -15 п.п. сопр. магии", bonus = { spell_amp_pct = 20 }, penalty = { magic_resist = -15 } },
 { id = "titan_bulk", label = "+25% макс. HP / -15% скорости передвижения", bonus = { max_hp_pct = 25 }, penalty = { ms_pct = -15 } },
 { id = "wide_reach", label = "+30% радиуса области / -25 скорости атаки", bonus = { aoe_radius_pct = 30 }, penalty = { attack_speed = -25 } },
 { id = "arcane_surge", label = "-15% перезарядок / +25% стоимости маны", bonus = { cdr_pct = 15 }, penalty = { mana_cost_pct = 25 } },
 { id = "frenzied_hands", label = "+60 скорости атаки / -20% урона атакой", bonus = { attack_speed = 60 }, penalty = { attack_dmg_pct = -20 } },
 { id = "heavy_blows", label = "+30% урона атакой / -40 скорости атаки", bonus = { attack_dmg_pct = 30 }, penalty = { attack_speed = -40 } },
 { id = "vital_mending", label = "+25% получаемого лечения / -15% макс. HP", bonus = { heal_amp_pct = 25 }, penalty = { max_hp_pct = -15 } },
 { id = "iron_shell", label = "+25 брони / -25% скорости поворота", bonus = { armor = 25 }, penalty = { turn_rate_pct = -25 } },
 { id = "magic_ward", label = "+25 п.п. сопр. магии / -30% получаемого лечения", bonus = { magic_resist = 25 }, penalty = { heal_amp_pct = -30 } },
}

-- 3. Oracle Diviner's Deck (exact 5 cards; The Fool strictly capped +50% on direct creep kills only!)
NPCs.ORACLE_CARDS = {
 { id = "the_fool", label = "Шут (The Fool)", desc = "+50% бонус золота строго за прямые убийства крипов в следующем бою (кап +50%).", directKillGoldCapPct = 50 },
 { id = "the_emperor", label = "Император (The Emperor)", desc = "+12% ко всем характеристикам и +10% урона на следующий бой.", allStatsPct = 12 },
 { id = "the_hermit", label = "Отшельник (The Hermit)", desc = "+20% сопротивления магии и +8 брони на следующий бой.", armor = 8, magicResist = 20 },
 { id = "wheel_of_fortune", label = "Колесо Фортуны (Wheel of Fortune)", desc = "2 бесплатных реролла и +1 слот спецпредложения на следующем отдыхе.", freeRerolls = 2 },
 { id = "the_star", label = "Звезда (The Star)", desc = "Восстанавливает +1 потерянное сердце (или +900 золота при максимуме).", heartOrGold = 900 },
}

-- 4. Timbersaw Reactive Armor pricing (1st free, up to 20 stacks, max total spend 5200g, lasts 2 fights)
NPCs.TIMBER_CFG = {
 maxStacks = 20,
 maxTotalSpend = 5200,
 durationFights = 2,
}

-- 5. Ogre Magi Strength-Tester warning (R6 §5.8: MUST NOT contain numeric examples!)
NPCs.OGRE_SWAP_WARNING = "Огр-Маг предлагает навсегда поменять местами Силу и Интеллект вашего героя. Это действие необратимо до конца забега."

NPCs.state = {
 activeRestNpcs = {},
 masterUsed = {}, -- [playerId] = { [serviceId] = true } (1x per visit per service)
 masterEscrow = {}, -- [playerId] = { { itemUid, itemName, sockets, maxSockets, paid } }
 mephistoOffers = {}, -- [playerId] = { offers = {d1, d2}, accepted = false }
 mephistoAccepted = {}, -- [playerId] = { deal, ... }
 yaykin = {}, -- [playerId] = { act, hasEgg, broken, doubled, settled, eggItems, fightsSurvived, fightMode }
 oracle = {}, -- [playerId] = { prediction, activeCard, activeEffect, directKillGoldBonusPct }
 timber = {}, -- [playerId] = { stacks, spent, fightsLeft }
 timberTrial = { active = false, completed = false, trees = {}, chopped = 0, total = 5, fxList = {} },
 ogreTester = {}, -- [playerId] = { hits, multicasts, wonX5, swapped }
 ogreSwapUsed = {}, -- [playerId] = true (1x per visit)
 ogreTrial = { active = false, completed = false, endsAt = 0, totalHits = 0, multicasts = 0, threshold = 3, unit = nil },
 ogreBuff = {}, -- [playerId] = { asBonus, msPct, spellAmpPct, fightsLeft }
 phoenix = { active = false, hitsLeft = 20, maxHits = 20, saved = false, selfNovaOwners = {}, eggUnit = nil, eggFx = nil, attackers = {}, endsAt = 0 },
}

function NPCs.reset()
 if NPCs.cleanupAllTrials then
  pcall(NPCs.cleanupAllTrials)
 end
 NPCs.state = {
  activeRestNpcs = {},
  masterUsed = {},
  masterEscrow = {},
  mephistoOffers = {},
  mephistoAccepted = {},
  yaykin = {},
  oracle = {},
  timber = {},
  timberTrial = { active = false, completed = false, trees = {}, chopped = 0, total = 5, fxList = {} },
  ogreTester = {},
  ogreSwapUsed = {},
  ogreTrial = { active = false, completed = false, endsAt = 0, totalHits = 0, multicasts = 0, threshold = 3, unit = nil },
  ogreBuff = {},
  phoenix = { active = false, hitsLeft = 20, maxHits = 20, saved = false, selfNovaOwners = {}, eggUnit = nil, eggFx = nil, attackers = {}, endsAt = 0 },
 }
end

function NPCs.resetMasterVisit(playerId)
 NPCs.state.masterUsed = NPCs.state.masterUsed or {}
 if playerId ~= nil then
  NPCs.state.masterUsed[playerId] = {}
 else
  NPCs.state.masterUsed = {}
 end
end

-- Determine which Rest NPCs are present after normalEncounterIndex (1..9).
function NPCs.getRestNpcsForStage(normalIndex, act)
 local list = { "merchants", "old_year", "oracle" }
 if normalIndex == 1 or normalIndex == 4 or normalIndex == 7 then
  list[#list + 1] = "mephistopheles"
  NPCs.state.mephistoOffers = {}
 end
 if normalIndex == 2 or normalIndex == 5 or normalIndex == 8 then
  list[#list + 1] = "master"
  NPCs.resetMasterVisit(nil)
 end
 if (act == 1 and normalIndex == 1) or (act == 2 and normalIndex == 4) then
  list[#list + 1] = "yaykin"
 end
 NPCs.state.activeRestNpcs = list
 return list
end

-- =========================================================================
-- Master Services (6 exact services, 1x per service per visit — H4)
-- =========================================================================

local function deductMasterGold(hero, cost)
 if cost <= 0 or not hero or (hero.IsNull and hero:IsNull()) then return true end
 local reason = rawget(_G, "DOTA_ModifyGold_PurchaseItem") or rawget(_G, "DOTA_ModifyGold_Unspecified") or 0
 if hero.SpendGold then
  local ok, ret = pcall(hero.SpendGold, hero, cost, reason)
  return ok and ret ~= false
 elseif hero.ModifyGold then
  local ok, ret = pcall(hero.ModifyGold, hero, -cost, false, reason)
  return ok and ret ~= false
 end
 return false
end

local function cloneDefect(defect)
 if type(defect) ~= "table" then return nil end
 return { id = defect.id, label = defect.label, stat = defect.stat, value = defect.value }
end

local function rollbackAddedStashEntries(playerId, addedUids, addedRefs)
 local list = Snowflakes.playerStash and Snowflakes.playerStash[playerId]
 if not list then return end
 for i = #list, 1, -1 do
  local entry = list[i]
  if entry and ((entry.stashUid and addedUids and addedUids[entry.stashUid]) or (addedRefs and addedRefs[entry])) then
   table.remove(list, i)
  end
 end
end

local function copySocketArray(sockets)
 if type(sockets) ~= "table" then return nil end
 local out = {}
 for i = 1, #sockets do
  out[i] = sockets[i]
 end
 return out
end

local function getItemEntIndex(it)
 if not isEntValid(it) then return nil end
 if it.entindex then
  local okE, v = pcall(it.entindex, it)
  if okE and type(v) == "number" then return v end
 elseif it.GetEntityIndex then
  local okE, v = pcall(it.GetEntityIndex, it)
  if okE and type(v) == "number" then return v end
 end
 return nil
end

local function findLiveItemByEntIndex(hero, targetEntIdx)
 if not isEntValid(hero) or targetEntIdx == nil or type(hero.GetItemInSlot) ~= "function" then
  return nil
 end
 for slot = 0, 14 do
  local okIt, it = pcall(hero.GetItemInSlot, hero, slot)
  if okIt and isEntValid(it) and getItemEntIndex(it) == targetEntIdx then
   return it
  end
 end
 return nil
end

local function tryRestoreRemovedItem(hero, item, prevEntIndex)
 if not isEntValid(hero) or not item or not item.itemName or not hero.AddItemByName then
  return
 end
 local okAdd, granted = pcall(hero.AddItemByName, hero, item.itemName)
 if okAdd and granted then
  local newEi = getItemEntIndex(granted)
  if newEi ~= nil then
   item.entindex = newEi
  else
   item.entindex = prevEntIndex
  end
 end
end

function NPCs.useMasterService(playerId, serviceId, opts)
 if playerId == nil then return false, "invalid_player", 0 end
 opts = opts or {}
 local spec = NPCs.MASTER_SERVICES[serviceId]
 if not spec then return false, "unknown_service", 0 end

 local hero = opts.hero
 if hero ~= nil and hero.IsNull and hero:IsNull() then
  return false, "invalid_hero", 0
 end
 local validHero = hero ~= nil
 if validHero and hero.GetPlayerOwnerID then
  local okOwner, ownerId = pcall(hero.GetPlayerOwnerID, hero)
  if not okOwner or ownerId ~= playerId then
   return false, "wrong_hero_owner", 0
  end
 end

 NPCs.state.masterUsed = NPCs.state.masterUsed or {}
 local used = NPCs.state.masterUsed[playerId]
 if used and used[serviceId] then
  return false, "already_used_this_visit", 0
 end

 local inv = Snowflakes.playerItems[playerId] or {}
 local item = opts.itemUid and inv[opts.itemUid] or nil
 if item and item.missingSince ~= nil then
  return false, "item_not_in_inventory", 0
 end
 local sockIdx = tonumber(opts.socketIdx) or 1
 local cost = spec.cost
 if not cost then
  local basePrice = tonumber(opts.basePrice)
  if not basePrice or basePrice ~= basePrice or basePrice < 0 then
   basePrice = nil
  end
  if not basePrice and item and item.sockets and item.sockets[sockIdx] then
   local rarDef = Snowflakes.Data.RARITY_BY_ID[item.sockets[sockIdx].rarity or "common"]
   basePrice = rarDef and rarDef.price or nil
  end
  cost = math.floor((basePrice or 1200) * (spec.costPct or 0.75) + 0.5)
 end
 cost = math.max(0, math.floor(tonumber(cost) or 0))

 local availGold
 if validHero and type(hero.GetGold) == "function" then
  local okG, gVal = pcall(hero.GetGold, hero)
  availGold = okG and gVal or 0
 else
  availGold = opts.gold
 end
 availGold = tonumber(availGold) or 0
 if availGold ~= availGold or availGold < 0 then
  availGold = 0
 end
 if availGold < cost then
  return false, "not_enough_gold", cost
 end
 if validHero and cost > 0 and not hero.SpendGold and not hero.ModifyGold then
  return false, "gold_deduct_failed", cost
 end

 local resultVal = serviceId
 local rng = opts.rng or RNG.stream("npc")
 local hadSockets = item ~= nil and item.sockets ~= nil
 local prevSockets = item and copySocketArray(item.sockets) or nil
 local addedStashUids = {}
 local addedStashRefs = {}
 local removedItem = false
 local removedLiveItem = false
 local prevEntIndex = item and item.entindex or nil

 if serviceId == "delete" then
  if not item or not item.sockets or not item.sockets[sockIdx] then return false, "no_socket", cost end
  table.remove(item.sockets, sockIdx)
 elseif serviceId == "extract" then
  if not item or not item.sockets or not item.sockets[sockIdx] then return false, "no_socket", cost end
  if item.sockets[sockIdx].kind ~= "snowflake" then return false, "cannot_extract_negative", cost end
  local extracted = table.remove(item.sockets, sockIdx)
  if playerId ~= nil and extracted.kind == "snowflake" and type(Snowflakes.addToStash) == "function" then
   local stRec, stErr = Snowflakes.addToStash(playerId, extracted)
   if not stRec then
    table.insert(item.sockets, sockIdx, extracted)
    return false, stErr or "stash_add_failed", cost
   end
   if type(stRec) == "table" then
    if stRec.stashUid then addedStashUids[stRec.stashUid] = true else addedStashRefs[stRec] = true end
   end
  end
  resultVal = extracted
 elseif serviceId == "replace" then
  if not item then return false, "no_item", cost end
  if not item.sockets or #item.sockets == 0 then return false, "no_socket", cost end
  local pool = Snowflakes.getEligiblePool(opts.heroCtx or {})
  for idx, sock in ipairs(item.sockets) do
   local def = (#pool > 0) and rng:pick(pool) or Snowflakes.Data.PERSONAL[1]
   local rar = (sock and sock.rarity) or "rare"
   local inst = Snowflakes.createInstance(def.id, rar, nil)
   if not inst then
    item.sockets = prevSockets
    return false, "cannot_create_instance", cost
   end
   item.sockets[idx] = inst
  end
 elseif serviceId == "destroy" then
  if not item then return false, "no_item", cost end
  if validHero and item.entindex ~= nil then
   local liveItem = findLiveItemByEntIndex(hero, item.entindex)
   if not liveItem then
    return false, "item_not_in_inventory", cost
   end
   if not hero.RemoveItem then
    return false, "remove_item_failed", cost
   end
   local okRem, remRes = pcall(hero.RemoveItem, hero, liveItem)
   if not okRem or remRes == false then
    return false, "remove_item_failed", cost
   end
   removedLiveItem = true
  end
  local saved = item.sockets or {}
  if playerId ~= nil and type(Snowflakes.addToStash) == "function" then
   for _, sock in ipairs(saved) do
    if sock and sock.kind == "snowflake" then
     local stRec, stErr = Snowflakes.addToStash(playerId, sock)
     if not stRec then
      rollbackAddedStashEntries(playerId, addedStashUids, addedStashRefs)
      if removedLiveItem then tryRestoreRemovedItem(hero, item, prevEntIndex) end
      return false, stErr or "stash_add_failed", cost
     end
     if type(stRec) == "table" then
      if stRec.stashUid then addedStashUids[stRec.stashUid] = true else addedStashRefs[stRec] = true end
     end
    end
   end
  end
  inv[opts.itemUid] = nil
  removedItem = true
  resultVal = saved
 elseif serviceId == "copy" then
  if not item or not item.sockets or not item.sockets[sockIdx] then return false, "no_socket", cost end
  local src = item.sockets[sockIdx]
  item.sockets[#item.sockets + 1] = {
   kind = src.kind,
   flakeId = src.flakeId,
   negativeId = src.negativeId,
   rarity = src.rarity,
   value = src.value,
   secondary = src.secondary,
   statKey = src.statKey,
   stat = src.stat,
   label = src.label,
   defect = cloneDefect(src.defect),
  }
 elseif serviceId == "fill" then
  if not item then return false, "no_item", cost end
  item.sockets = item.sockets or {}
  local maxSockets = math.max(1, math.floor(tonumber(item.maxSockets) or 1))
  if #item.sockets >= maxSockets then
   return false, "socket_limit", cost
  end
  local pool = Snowflakes.getEligiblePool(opts.heroCtx or {})
  while #item.sockets < maxSockets do
   local def = (#pool > 0) and rng:pick(pool) or Snowflakes.Data.PERSONAL[1]
   local rar = Snowflakes.rollRarity(rng)
   local inst = Snowflakes.createInstance(def.id, rar.id, nil)
   if not inst then
    item.sockets = prevSockets
    return false, "cannot_create_instance", cost
   end
   item.sockets[#item.sockets + 1] = inst
  end
 end

 if validHero and cost > 0 and not deductMasterGold(hero, cost) then
  rollbackAddedStashEntries(playerId, addedStashUids, addedStashRefs)
  if removedLiveItem then
   tryRestoreRemovedItem(hero, item, prevEntIndex)
  end
  if removedItem and opts.itemUid ~= nil then
   inv[opts.itemUid] = item
  end
  if item and (prevSockets ~= nil or not hadSockets) then
   item.sockets = prevSockets
  end
  return false, "gold_deduct_failed", cost
 end
 used = used or {}
 used[serviceId] = true
 NPCs.state.masterUsed[playerId] = used

 local refreshHero = validHero and hero or (Snowflakes.playerHeroes and Snowflakes.playerHeroes[playerId])
 if refreshHero and (not refreshHero.IsNull or not refreshHero:IsNull()) and type(Snowflakes.applyToHero) == "function" then
  pcall(Snowflakes.applyToHero, playerId, refreshHero)
 end
 if refreshHero and isEntValid(refreshHero) then
  safePlayFx(NPCs.ASSETS.particles.tinkerRearm, refreshHero)
  safePlaySound("Hero_Tinker.LaserImpact", refreshHero)
 end

 Trace.log("npc", 1, "MASTER", "player=" .. tostring(playerId), serviceId, "cost=" .. cost)
 return true, resultVal, cost
end

-- Master Escrow: holds item for fill until next Master visit (or test finishMasterTestVisit).
function NPCs.escrowMasterItem(playerId, itemUid, hero, opts)
 if playerId == nil or type(itemUid) ~= "string" then return false, "invalid_params", 0 end
 opts = opts or {}
 if hero ~= nil and hero.IsNull and hero:IsNull() then
  return false, "invalid_hero", 0
 end
 local validHero = hero ~= nil
 if validHero and hero.GetPlayerOwnerID then
  local okOwner, ownerId = pcall(hero.GetPlayerOwnerID, hero)
  if not okOwner or ownerId ~= playerId then
   return false, "wrong_hero_owner", 0
  end
 end
 NPCs.state.masterUsed = NPCs.state.masterUsed or {}
 local used = NPCs.state.masterUsed[playerId]
 if used and used.fill then
  return false, "already_used_this_visit", 0
 end
 local inv = Snowflakes.playerItems[playerId] or {}
 local item = inv[itemUid]
 if not item then return false, "no_item", 0 end
 if item._inEscrow then return false, "already_escrowed", 0 end
 if item.missingSince ~= nil then return false, "item_not_in_inventory", 0 end
 local maxSocks = math.max(1, math.floor(tonumber(item.maxSockets) or 1))
 if #(item.sockets or {}) >= maxSocks then return false, "socket_limit", 0 end
 local cost = NPCs.MASTER_SERVICES.fill.cost or 800
 if validHero and hero.GetGold then
  if (tonumber(hero:GetGold()) or 0) < cost then
   return false, "not_enough_gold", cost
  end
  if cost > 0 and not hero.SpendGold and not hero.ModifyGold then
   return false, "gold_deduct_failed", cost
  end
 end
 local removedLiveItem = false
 local prevEntIndex = item.entindex
 if validHero and item.entindex ~= nil then
  local liveItem = findLiveItemByEntIndex(hero, item.entindex)
  if not liveItem then
   return false, "item_not_in_inventory", 0
  end
  if not hero.RemoveItem then
   return false, "remove_item_failed", 0
  end
  local okRem, remRes = pcall(hero.RemoveItem, hero, liveItem)
  if not okRem or remRes == false then
   return false, "remove_item_failed", 0
  end
  removedLiveItem = true
 end
 if validHero and cost > 0 and not deductMasterGold(hero, cost) then
  if removedLiveItem then
   tryRestoreRemovedItem(hero, item, prevEntIndex)
  end
  return false, "gold_deduct_failed", cost
 end
 local entry = {
  itemUid = itemUid,
  itemName = item.itemName,
  sockets = copySocketArray(item.sockets) or {},
  maxSockets = math.max(1, math.floor(tonumber(item.maxSockets) or 1)),
  passiveAmpPct = tonumber(item.passiveAmpPct) or 0,
  paid = cost,
 }
 used = used or {}
 used.fill = true
 NPCs.state.masterUsed[playerId] = used
 NPCs.state.masterEscrow = NPCs.state.masterEscrow or {}
 NPCs.state.masterEscrow[playerId] = NPCs.state.masterEscrow[playerId] or {}
 NPCs.state.masterEscrow[playerId][#NPCs.state.masterEscrow[playerId] + 1] = entry
 inv[itemUid] = nil
 if validHero then
  if type(Snowflakes.applyToHero) == "function" then pcall(Snowflakes.applyToHero, playerId, hero) end
  safePlayFx(NPCs.ASSETS.particles.tinkerRearm, hero)
  safePlaySound("Hero_Tinker.LaserImpact", hero)
 end
 Trace.log("npc", 1, "MASTER_ESCROW_HOLD", "player=" .. tostring(playerId), itemUid, "cost=" .. cost)
 return true, entry, cost
end

function NPCs.claimMasterEscrow(playerId, hero, rng)
 if playerId == nil then return 0, {} end
 NPCs.state.masterEscrow = NPCs.state.masterEscrow or {}
 local queue = NPCs.state.masterEscrow[playerId]
 if not queue or #queue == 0 then return 0, {} end
 rng = rng or RNG.stream("npc")
 local heroCtx = {}
 if hero and isEntValid(hero) and hero.GetUnitName then
  heroCtx.hero = tostring(hero:GetUnitName()):gsub("^npc_dota_hero_", "")
 end
 local returned = {}
 local remaining = {}
 local inv = Snowflakes.playerItems[playerId] or {}
 Snowflakes.playerItems[playerId] = inv
 local needPhysical = hero and isEntValid(hero) and hero.AddItemByName ~= nil
 for _, entry in ipairs(queue) do
  local entIdx = nil
  local canClaim = true
  if needPhysical and entry.itemName then
   local okAdd, granted = pcall(hero.AddItemByName, hero, entry.itemName)
   if not okAdd or not granted then
    canClaim = false
   else
    entIdx = getItemEntIndex(granted)
   end
  end
  if not canClaim then
   remaining[#remaining + 1] = entry
  else
   local sockets = copySocketArray(entry.sockets) or {}
   local pool = Snowflakes.getEligiblePool(heroCtx)
   while #sockets < entry.maxSockets do
    local def = (#pool > 0) and rng:pick(pool) or Snowflakes.Data.PERSONAL[1]
    local rar = Snowflakes.rollRarity(rng)
    local inst = Snowflakes.createInstance(def.id, rar.id, nil)
    if not inst then break end
    sockets[#sockets + 1] = inst
   end
   local restored = {
    uid = entry.itemUid,
    itemName = entry.itemName,
    sockets = sockets,
    maxSockets = entry.maxSockets,
    passiveAmpPct = entry.passiveAmpPct or 0,
    entindex = entIdx,
   }
   inv[entry.itemUid] = restored
   returned[#returned + 1] = restored
  end
 end
 NPCs.state.masterEscrow[playerId] = remaining
 if #returned > 0 and hero and isEntValid(hero) then
  if type(Snowflakes.applyToHero) == "function" then pcall(Snowflakes.applyToHero, playerId, hero) end
  safePlayFx(NPCs.ASSETS.particles.tinkerRearm, hero)
  safePlaySound("Hero_Tinker.LaserImpact", hero)
 end
 Trace.log("npc", 1, "MASTER_ESCROW_CLAIM", "player=" .. tostring(playerId), "count=" .. tostring(#returned), "remaining=" .. tostring(#remaining))
 return #returned, returned
end

function NPCs.finishMasterTestVisit(playerId, hero, rng)
 NPCs.resetMasterVisit(playerId)
 local count, returned = NPCs.claimMasterEscrow(playerId, hero, rng)
 return count, returned
end

-- =========================================================================
-- Mephistopheles (2 offered from 10-deal pool, max 1 accepted per visit)
-- =========================================================================

local MEPHISTO_LICH_SKIP = {
 magic_ward = true,
 arcane_surge = true,
 vital_mending = true,
 titan_bulk = true,
}

function NPCs.rollMephistoVisit(playerId, rngOrHero, maybeHero)
 if playerId == nil then return nil, "invalid_player" end
 local rng, hero = nil, maybeHero
 if type(rngOrHero) == "table" and type(rngOrHero.shuffle) == "function" then
  rng = rngOrHero
 elseif rngOrHero ~= nil and maybeHero == nil then
  hero = rngOrHero
 end
 rng = rng or RNG.stream("npc")
 local isBlue = false
 if isEntValid(hero) and hero.HasModifier then
  local okB, vB = pcall(hero.HasModifier, hero, "modifier_wc_blue")
  if okB and vB == true then isBlue = true end
 end
 local pool = {}
 for _, d in ipairs(NPCs.MEPHISTO_DEALS) do
  if d and d.id ~= "wide_reach" and (not isBlue or not MEPHISTO_LICH_SKIP[d.id]) then
   pool[#pool + 1] = d
  end
 end
 local shuffled = rng:shuffle(pool)
 local rec = { offers = { shuffled[1], shuffled[2] }, accepted = false }
 NPCs.state.mephistoOffers[playerId] = rec
 return rec
end

function NPCs.acceptMephistoDeal(playerId, dealId, hero)
 if playerId == nil then return false, "invalid_player" end
 local visit = NPCs.state.mephistoOffers[playerId]
 if not visit or type(visit.offers) ~= "table" then return false, "no_visit" end
 if visit.accepted then return false, "max_1_per_visit" end
 if dealId == nil then return false, "deal_not_offered" end
 local chosen = nil
 for _, d in ipairs(visit.offers) do
  if d and d.id == dealId then chosen = d break end
 end
 if not chosen then return false, "deal_not_offered" end
 visit.accepted = true
 NPCs.state.mephistoAccepted[playerId] = NPCs.state.mephistoAccepted[playerId] or {}
 NPCs.state.mephistoAccepted[playerId][#NPCs.state.mephistoAccepted[playerId] + 1] = chosen
 if isEntValid(hero) then
  if NPCs.syncHeroNpcModifiers then NPCs.syncHeroNpcModifiers(playerId, hero) end
  safePlayFx(NPCs.ASSETS.particles.doomDoom, hero)
  safePlaySound("Hero_Warlock.FatalBonds", hero)
 end
 Trace.log("npc", 1, "MEPHISTO_DEAL", "player=" .. tostring(playerId), chosen.id)
 return true, chosen
end

-- =========================================================================
-- Yaykin (Act I Egg +3000/-1500g; Act II Double-or-Nothing +8000/-3000g)
-- Optional 4th arg `hero` grants real 2-slot locked items (egg + slot).
-- =========================================================================

local function countFreeInvSlots(hero)
 if not isEntValid(hero) or type(hero.GetItemInSlot) ~= "function" then return 6 end
 local free = 0
 for slot = 0, 5 do
  if not hero:GetItemInSlot(slot) then free = free + 1 end
 end
 return free
end

local function removeYaykinItems(st, hero)
 if not st then return end
 local items = st.eggItems
 if type(items) == "table" then
  for _, it in ipairs(items) do
   if isEntValid(it) then
    if isEntValid(hero) and hero.RemoveItem then
     pcall(hero.RemoveItem, hero, it)
    else
     removeEnt(it)
    end
   end
  end
 end
 st.eggItems = nil
end

function NPCs.yaykinTakeEgg(playerId, act, doubleOrNothing, hero, opts)
 if playerId == nil then return nil, "invalid_player" end
 local existing = NPCs.state.yaykin and NPCs.state.yaykin[playerId]
 if existing and (existing.hasEgg or existing.broken or not existing.settled) then
  return nil, existing.broken and "egg_broken_pending_settle" or "already_has_egg"
 end
 local eggItems = nil
 if isEntValid(hero) and type(hero.AddItemByName) == "function" then
  if countFreeInvSlots(hero) < 2 then
   return nil, "need_2_slots"
  end
  local egg1 = hero:AddItemByName("item_wc_yaykin_egg")
  local egg2 = hero:AddItemByName("item_wc_yaykin_egg_slot")
  if not egg1 or not egg2 then
   if egg1 and hero.RemoveItem then pcall(hero.RemoveItem, hero, egg1) end
   if egg2 and hero.RemoveItem then pcall(hero.RemoveItem, hero, egg2) end
   return nil, "need_2_slots"
  end
  eggItems = { egg1, egg2 }
 end
 local fightMode = opts and opts.fightHatch == true
 local st = {
  act = act or 1,
  hasEgg = true,
  broken = false,
  doubled = doubleOrNothing == true,
  reward = fightMode and 5000 or (doubleOrNothing and 8000 or 3000),
  penalty = doubleOrNothing and 3000 or 1500,
  settled = false,
  eggItems = eggItems,
  fightMode = fightMode,
  fightsSurvived = 0,
  fightsRequired = fightMode and 2 or nil,
 }
 NPCs.state.yaykin[playerId] = st
 Trace.log("npc", 1, "YAYKIN_TAKE", "player=" .. tostring(playerId), "doubled=" .. tostring(st.doubled), "fightMode=" .. tostring(fightMode))
 return st
end

function NPCs.yaykinOnHeroDeath(playerId, hero)
 if playerId == nil then return false end
 local st = NPCs.state.yaykin[playerId]
 if st and st.hasEgg and not st.broken then
  st.broken = true
  st.hasEgg = false
  removeYaykinItems(st, hero)
  if isEntValid(hero) then
   safePlaySound("Hero_Shredder.TimberChain.Impact", hero)
   safePlayFx(NPCs.ASSETS.particles.timberWhirl, hero)
  end
  Trace.log("npc", 1, "YAYKIN_BROKEN", "player=" .. tostring(playerId))
  return true
 end
 return false
end

function NPCs.yaykinOnFightComplete(playerId, hero)
 if playerId == nil then return 0, false end
 local st = NPCs.state.yaykin[playerId]
 if not st or not st.fightMode or not st.hasEgg or st.broken or st.settled then
  return 0, false
 end
 st.fightsSurvived = (st.fightsSurvived or 0) + 1
 if st.fightsSurvived >= (st.fightsRequired or 2) then
  st.settled = true
  st.hasEgg = false
  removeYaykinItems(st, hero)
  local reward = st.reward or 5000
  if isEntValid(hero) then
   if hero.ModifyGold then
    pcall(hero.ModifyGold, hero, reward, true, rawget(_G, "DOTA_ModifyGold_Unspecified") or 0)
   end
   safePlayFx(NPCs.ASSETS.particles.coinsBig, hero)
   safePlaySound("General.CoinsBig", hero)
  end
  Trace.log("npc", 1, "YAYKIN_HATCH", "player=" .. tostring(playerId), "reward=" .. tostring(reward))
  return reward, true
 end
 return 0, false
end

function NPCs.yaykinSettle(playerId, isBossStage, hero)
 if playerId == nil then return 0, "invalid_player" end
 if isBossStage ~= true then return 0, "not_boss_stage" end
 local st = NPCs.state.yaykin[playerId]
 if not st or st.settled then return 0 end
 st.settled = true
 st.hasEgg = false
 removeYaykinItems(st, hero)
 if st.broken then
  return -(st.penalty or 0)
 end
 if isEntValid(hero) then
  safePlayFx(NPCs.ASSETS.particles.coinsBig, hero)
  safePlaySound("General.CoinsBig", hero)
 end
 return st.reward or 0
end

-- =========================================================================
-- Oracle (Diviner's Deck — predict 0-3 stars)
-- =========================================================================

function NPCs.oraclePredict(playerId, stars)
 if playerId == nil then return nil, "invalid_player" end
 local n = tonumber(stars) or 0
 if n ~= n then n = 0 end
 stars = math.max(0, math.min(3, math.floor(n)))
 NPCs.state.oracle[playerId] = NPCs.state.oracle[playerId] or {}
 NPCs.state.oracle[playerId].prediction = stars
 return stars
end

function NPCs.oracleResolve(playerId, actualStars, rng)
 if playerId == nil then return nil, false end
 local st = NPCs.state.oracle[playerId]
 if not st or st.prediction == nil then return nil, false end
 local hit = (st.prediction == actualStars)
 st.prediction = nil
 if hit then
  rng = rng or RNG.stream("npc")
  local card = rng:pick(NPCs.ORACLE_CARDS)
  st.activeCard = card
  Trace.log("npc", 1, "ORACLE_HIT", "player=" .. tostring(playerId), card.id)
  return card, true
 end
 return nil, false
end

local function clearOracleCombatBuff(playerId)
 if playerId == nil then return end
 local st = NPCs.state.oracle[playerId]
 if not st then return end
 local eff = st.activeEffect
 st.activeEffect = nil
 st.directKillGoldBonusPct = nil
 if not eff then return end
 local hero = eff.hero
 if hero and (not hero.IsNull or not hero:IsNull()) then
  if eff.dStr and hero.GetBaseStrength and hero.SetBaseStrength then
   hero:SetBaseStrength(math.max(1, hero:GetBaseStrength() - eff.dStr))
  end
  if eff.dAgi and hero.GetBaseAgility and hero.SetBaseAgility then
   hero:SetBaseAgility(math.max(1, hero:GetBaseAgility() - eff.dAgi))
  end
  if eff.dInt and hero.GetBaseIntellect and hero.SetBaseIntellect then
   hero:SetBaseIntellect(math.max(1, hero:GetBaseIntellect() - eff.dInt))
  end
  if eff.dDmgMin and hero.GetBaseDamageMin and hero.SetBaseDamageMin then
   hero:SetBaseDamageMin(math.max(0, hero:GetBaseDamageMin() - eff.dDmgMin))
  end
  if eff.dDmgMax and hero.GetBaseDamageMax and hero.SetBaseDamageMax then
   hero:SetBaseDamageMax(math.max(0, hero:GetBaseDamageMax() - eff.dDmgMax))
  end
  if eff.dArmor and hero.GetPhysicalArmorBaseValue and hero.SetPhysicalArmorBaseValue then
   hero:SetPhysicalArmorBaseValue(hero:GetPhysicalArmorBaseValue() - eff.dArmor)
  end
  if eff.dMr and hero.GetBaseMagicalResistanceValue and hero.SetBaseMagicalResistanceValue then
   hero:SetBaseMagicalResistanceValue(hero:GetBaseMagicalResistanceValue() - eff.dMr)
  end
  if (eff.dStr or eff.dAgi or eff.dInt) and hero.CalculateStatBonus then
   hero:CalculateStatBonus(true)
  end
  if hero.RemoveModifierByName then
   pcall(hero.RemoveModifierByName, hero, "modifier_wc_npc_oracle_card")
  end
 end
end

local function buildOracleModPayload(card)
 if not card or not card.id then return nil end
 local id = card.id
 if id == "death" then
  return { cardId = id, spellDmgPct = card.spellDmgPct or 40 }
 elseif id == "fool" or id == "the_fool" then
  return { cardId = id, foolPct = math.min(50, card.directKillGoldCapPct or 50) }
 elseif id == "world" then
  return { cardId = id, intPct = card.intPct or 150 }
 elseif id == "lovers" then
  return { cardId = id, healAmpPct = card.healAmpPct or 40 }
 elseif id == "tower" then
  return { cardId = id, maxBarrier = card.maxBarrier or 400 }
 elseif id == "the_emperor" then
  -- Base stats are mutated directly by applyOracleCard; modifier mirrors indicator without double-dipping.
  return { cardId = id }
 elseif id == "the_hermit" then
  return { cardId = id }
 end
 return nil
end

local function applyOracleCardModifier(hero, card)
 if not isEntValid(hero) or not hero.AddNewModifier then return nil end
 local payload = buildOracleModPayload(card)
 if not payload then return nil end
 local mod = hero:AddNewModifier(hero, nil, "modifier_wc_npc_oracle_card", payload)
 if mod and mod.ApplyPayload then
  pcall(mod.ApplyPayload, mod, payload)
 end
 return mod
end

function NPCs.oracleOnFightComplete()
 for pid, st in pairs(NPCs.state.oracle) do
  local eff = st.activeEffect
  if eff and eff.fightsLeft ~= nil then
   eff.fightsLeft = eff.fightsLeft - 1
   if eff.fightsLeft <= 0 then
    clearOracleCombatBuff(pid)
    st.activeCard = nil
   end
  end
 end
end

-- Returns capped (+50%) bonus gold for direct creep kills without mutating hero gold;
-- safe if playerId or hero is nil/null/dead.
function NPCs.applyFoolCreepKillBonus(playerId, baseCreepGold, hero)
 if playerId == nil then return 0 end
 if hero ~= nil then
  if (hero.IsNull and hero:IsNull()) or (hero.IsAlive and not hero:IsAlive()) then
   return 0
  end
 end
 local st = NPCs.state.oracle[playerId]
 local pct = st and tonumber(st.directKillGoldBonusPct) or 0
 if pct ~= pct or pct <= 0 then return 0 end
 local base = tonumber(baseCreepGold) or 0
 if base ~= base or base <= 0 then return 0 end
 pct = math.min(50, pct)
 return math.floor(base * pct / 100 + 0.5)
end

function NPCs.applyOracleCard(pid, hero, card, runState, Run, opts)
 if pid == nil then
  return false, { reason = "invalid_player" }
 end
 if not card or not card.id then
  return false, { reason = "no_card" }
 end
 local st = NPCs.state.oracle[pid]
 if not st then
  st = {}
  NPCs.state.oracle[pid] = st
 end
 -- KB §15.5: Oracle card effects do not stack with the previous active card.
 clearOracleCombatBuff(pid)
 st.activeCard = card

 local validHero = hero and (not hero.IsNull or not hero:IsNull())
 if validHero then
  safePlayFx(NPCs.ASSETS.particles.oracleFalsePromise, hero)
  safePlaySound("Hero_Oracle.FalsePromise.Target", hero)
 end
 if card.id == "death" or card.id == "world" or card.id == "lovers" or card.id == "tower" or card.id == "fool" then
  local eff = { cardId = card.id, fightsLeft = 1, hero = validHero and hero or nil }
  if card.id == "fool" then
   local capPct = math.min(50, card.directKillGoldCapPct or 50)
   st.directKillGoldBonusPct = capPct
   eff.directKillGoldCapPct = capPct
  end
  st.activeEffect = eff
  applyOracleCardModifier(hero, card)
  Trace.log("npc", 1, "ORACLE_APPLY", "player=" .. tostring(pid), card.id)
  return true, { cardId = card.id, directKillGoldCapPct = eff.directKillGoldCapPct, spellDmgPct = card.spellDmgPct, intPct = card.intPct, healAmpPct = card.healAmpPct, maxBarrier = card.maxBarrier }
 elseif card.id == "the_fool" then
  local capPct = math.min(50, card.directKillGoldCapPct or 50)
  st.directKillGoldBonusPct = capPct
  st.activeEffect = { cardId = "the_fool", directKillGoldCapPct = capPct, fightsLeft = 1, hero = validHero and hero or nil }
  applyOracleCardModifier(hero, card)
  Trace.log("npc", 1, "ORACLE_APPLY", "player=" .. tostring(pid), "the_fool", "capPct=" .. tostring(capPct))
  return true, { cardId = "the_fool", directKillGoldCapPct = capPct }

 elseif card.id == "the_emperor" then
  local pct = card.allStatsPct or 12
  local dmgPct = card.dmgPct or 10
  local eff = { cardId = "the_emperor", allStatsPct = pct, dmgPct = dmgPct, fightsLeft = 1, hero = validHero and hero or nil }
  if validHero then
   if hero.GetBaseStrength and hero.SetBaseStrength then
    eff.dStr = math.floor(hero:GetBaseStrength() * pct / 100 + 0.5)
    hero:SetBaseStrength(hero:GetBaseStrength() + eff.dStr)
   end
   if hero.GetBaseAgility and hero.SetBaseAgility then
    eff.dAgi = math.floor(hero:GetBaseAgility() * pct / 100 + 0.5)
    hero:SetBaseAgility(hero:GetBaseAgility() + eff.dAgi)
   end
   if hero.GetBaseIntellect and hero.SetBaseIntellect then
    eff.dInt = math.floor(hero:GetBaseIntellect() * pct / 100 + 0.5)
    hero:SetBaseIntellect(hero:GetBaseIntellect() + eff.dInt)
   end
   if hero.GetBaseDamageMin and hero.SetBaseDamageMin then
    eff.dDmgMin = math.floor(hero:GetBaseDamageMin() * dmgPct / 100 + 0.5)
    hero:SetBaseDamageMin(hero:GetBaseDamageMin() + eff.dDmgMin)
   end
   if hero.GetBaseDamageMax and hero.SetBaseDamageMax then
    eff.dDmgMax = math.floor(hero:GetBaseDamageMax() * dmgPct / 100 + 0.5)
    hero:SetBaseDamageMax(hero:GetBaseDamageMax() + eff.dDmgMax)
   end
   if (eff.dStr or eff.dAgi or eff.dInt) and hero.CalculateStatBonus then
    hero:CalculateStatBonus(true)
   end
  end
  st.activeEffect = eff
  Trace.log("npc", 1, "ORACLE_APPLY", "player=" .. tostring(pid), "the_emperor", "pct=" .. tostring(pct))
  return true, {
   cardId = "the_emperor",
   allStatsPct = pct,
   dmgPct = dmgPct,
   dStr = eff.dStr or 0,
   dAgi = eff.dAgi or 0,
   dInt = eff.dInt or 0,
   dDmgMin = eff.dDmgMin or 0,
   dDmgMax = eff.dDmgMax or 0,
  }

 elseif card.id == "the_hermit" then
  local armorBonus = card.armor or 8
  local mrBonus = card.magicResist or 20
  local eff = { cardId = "the_hermit", armor = armorBonus, magicResist = mrBonus, fightsLeft = 1, hero = validHero and hero or nil }
  if validHero then
   if hero.GetPhysicalArmorBaseValue and hero.SetPhysicalArmorBaseValue then
    eff.dArmor = armorBonus
    hero:SetPhysicalArmorBaseValue(hero:GetPhysicalArmorBaseValue() + armorBonus)
   end
   if hero.GetBaseMagicalResistanceValue and hero.SetBaseMagicalResistanceValue then
    local curMr = hero:GetBaseMagicalResistanceValue()
    local nextMr = math.min(90, curMr + mrBonus)
    eff.dMr = nextMr - curMr
    hero:SetBaseMagicalResistanceValue(nextMr)
   end
  end
  st.activeEffect = eff
  Trace.log("npc", 1, "ORACLE_APPLY", "player=" .. tostring(pid), "the_hermit", "armor=" .. tostring(armorBonus), "mr=" .. tostring(mrBonus))
  return true, { cardId = "the_hermit", armor = armorBonus, magicResist = mrBonus, dArmor = eff.dArmor or 0, dMr = eff.dMr or 0 }

 elseif card.id == "wheel_of_fortune" then
  local freeRerolls = card.freeRerolls or 2
  local extraSlots = 1
  local shopUpdated = false
  local specialCount = nil
  local deferToNext = opts and opts.deferToNextShop == true
  local okE, Economy = pcall(require, "winter.economy")
  if (not deferToNext) and okE and Economy and Economy.shops and Economy.shops[pid] then
   local shop = Economy.shops[pid]
   shop.freeRerollsLeft = (shop.freeRerollsLeft or 0) + freeRerolls
   shop.extraSpecialSlots = (shop.extraSpecialSlots or 0) + extraSlots
   local heroCtx = nil
   if type(shop.lastHeroCtx) == "table" then
    heroCtx = {}
    for k, v in pairs(shop.lastHeroCtx) do heroCtx[k] = v end
   end
   if validHero then
    heroCtx = heroCtx or {}
    local rawName = hero.GetUnitName and hero:GetUnitName() or nil
    local shortName = type(rawName) == "string" and rawName:gsub("^npc_dota_hero_", "") or nil
    if shortName and shortName ~= "" then heroCtx.hero = shortName end
    heroCtx.heroEntity = hero
   end
   if type(Economy.unlockExtraSpecialSlots) == "function" then
    local _, totalSpecials = Economy.unlockExtraSpecialSlots(pid, heroCtx, RNG.stream("npc"))
    specialCount = totalSpecials
   else
    specialCount = #shop.specials
   end
   shopUpdated = true
  else
   -- Persist pending bonus so the next Economy.generateShop consumes and clears it.
   st.pendingFreeRerolls = (st.pendingFreeRerolls or 0) + freeRerolls
   st.pendingExtraSpecialSlots = (st.pendingExtraSpecialSlots or 0) + extraSlots
  end
  st.activeEffect = { cardId = "wheel_of_fortune", freeRerolls = freeRerolls, extraSpecialSlots = extraSlots, shopUpdated = shopUpdated }
  Trace.log("npc", 1, "ORACLE_APPLY", "player=" .. tostring(pid), "wheel_of_fortune", "freeRerolls=" .. tostring(freeRerolls), "shopUpdated=" .. tostring(shopUpdated))
  return true, { cardId = "wheel_of_fortune", freeRerolls = freeRerolls, extraSpecialSlots = extraSlots, shopUpdated = shopUpdated, specialCount = specialCount }

 elseif card.id == "the_star" then
  local goldFallback = math.max(0, math.floor(tonumber(card.heartOrGold) or 900))
  local grantedHeart = false
  local goldGranted = 0
  local heartsNow = nil
  if runState and Run and Run.hearts and Run.addHeart then
   local maxH = (Run.config and Run.config.maxHearts) or 5
   local curH = Run.hearts(runState, pid)
   if curH < maxH then
    heartsNow = Run.addHeart(runState, pid, 1)
    grantedHeart = true
   else
    heartsNow = curH
   end
  end
  if not grantedHeart then
   if validHero and hero.ModifyGold then
    local okG, retG = pcall(hero.ModifyGold, hero, goldFallback, true, rawget(_G, "DOTA_ModifyGold_Unspecified") or 0)
    if okG and retG ~= false then
     goldGranted = goldFallback
    end
   end
  end
  st.activeEffect = { cardId = "the_star", grantedHeart = grantedHeart, goldGranted = goldGranted, hearts = heartsNow }
  Trace.log("npc", 1, "ORACLE_APPLY", "player=" .. tostring(pid), "the_star", "heart=" .. tostring(grantedHeart), "gold=" .. tostring(goldGranted))
  return true, { cardId = "the_star", grantedHeart = grantedHeart, goldGranted = goldGranted, hearts = heartsNow }
 end

 return false, { reason = "unknown_card", cardId = card.id }
end

-- =========================================================================
-- Timbersaw (Reactive Armor up to 20 stacks, 1st free, max 5200g total, lasts 2 fights)
-- =========================================================================

function NPCs.timberStackCost(nextStackIndex)
 -- KB §15.6 (H8): Stack 1 is FREE; paid stacks 1..18 (nextStackIndex 2..19) = 85 + 21*(i-1);
 -- 19th paid stack (nextStackIndex 20) = 457g. Cumulative total = 0 + 4743 + 457 = 5200g exact.
 if nextStackIndex <= 1 then return 0 end
 if nextStackIndex >= 20 then return 457 end
 local paidIdx = nextStackIndex - 1
 return 85 + 21 * (paidIdx - 1)
end

function NPCs.timberBuyStack(playerId, goldAvailable, hero)
 if playerId == nil then return false, "invalid_player", 0 end
 local st = NPCs.state.timber[playerId]
 local curStacks = st and st.stacks or 0
 local curSpent = st and st.spent or 0
 if curStacks >= NPCs.TIMBER_CFG.maxStacks then return false, "max_stacks", 0 end
 local cost = NPCs.timberStackCost(curStacks + 1)
 if curSpent + cost > NPCs.TIMBER_CFG.maxTotalSpend then
  cost = math.max(0, NPCs.TIMBER_CFG.maxTotalSpend - curSpent)
 end
 local avail = tonumber(goldAvailable) or 0
 if avail ~= avail or avail < cost then return false, "not_enough_gold", cost end
 if not st then
  st = { stacks = 0, spent = 0, fightsLeft = NPCs.TIMBER_CFG.durationFights }
  NPCs.state.timber[playerId] = st
 end
 st.stacks = st.stacks + 1
 st.spent = st.spent + cost
 st.fightsLeft = NPCs.TIMBER_CFG.durationFights
 if isEntValid(hero) and hero.AddNewModifier then
  local m = hero:AddNewModifier(hero, nil, "modifier_wc_npc_timber_reactive", { duration = -1, stacks = st.stacks })
  if m and m.SetStackCount then pcall(m.SetStackCount, m, st.stacks) end
 end
 Trace.log("npc", 2, "TIMBER_STACK", "player=" .. tostring(playerId), "stacks=" .. st.stacks, "spent=" .. st.spent)
 return true, st.stacks, cost
end

function NPCs.timberOnFightComplete()
 for pid, st in pairs(NPCs.state.timber) do
  st.fightsLeft = (st.fightsLeft or 0) - 1
  if st.fightsLeft <= 0 then
   NPCs.state.timber[pid] = nil
  end
 end
end

-- =========================================================================
-- Ogre Magi Strength-Tester (discrete spell hits -> exact x5 free irreversible STR<->INT swap)
-- =========================================================================

-- Exact KB §15.6 Ogre Magi Strength-Tester weights: x1/x2/x3/x4/x5 = 40/30/20/7/3%
NPCs.OGRE_MULT_WEIGHTS = {
 { m = 1, weight = 40 },
 { m = 2, weight = 30 },
 { m = 3, weight = 20 },
 { m = 4, weight = 7 },
 { m = 5, weight = 3 },
}

function NPCs.ogreTesterSpellHit(playerId, rng, forcedMult)
 if playerId == nil then return nil, false, NPCs.OGRE_SWAP_WARNING end
 rng = rng or RNG.stream("npc")
 local st = NPCs.state.ogreTester[playerId] or { hits = 0, wonX5 = false, swapped = false }
 NPCs.state.ogreTester[playerId] = st
 st.hits = st.hits + 1
 local mult = forcedMult or rng:weightedPick(NPCs.OGRE_MULT_WEIGHTS, function(x) return x.weight end).m
 if mult == 5 then
  st.wonX5 = true
  Trace.log("npc", 1, "OGRE_TESTER_X5", "player=" .. tostring(playerId), "hits=" .. st.hits)
 end
 return mult, st.wonX5, NPCs.OGRE_SWAP_WARNING
end

function NPCs.ogreConfirmStrIntSwap(playerId, hero)
 if playerId == nil then return false, "invalid_player" end
 local st = NPCs.state.ogreTester[playerId]
 if not st or not st.wonX5 or st.swapped then return false, "not_eligible" end
 if hero ~= nil and hero.IsNull and hero:IsNull() then return false, "invalid_hero" end
 local validHero = hero ~= nil
 if validHero and hero.GetPlayerOwnerID then
  local okOwner, ownerId = pcall(hero.GetPlayerOwnerID, hero)
  if not okOwner or ownerId ~= playerId then
   return false, "wrong_hero_owner"
  end
 end
 if validHero and hero.GetBaseStrength and hero.SetBaseStrength and hero.GetBaseIntellect and hero.SetBaseIntellect then
  local str = hero:GetBaseStrength()
  local intl = hero:GetBaseIntellect()
  hero:SetBaseStrength(intl)
  hero:SetBaseIntellect(str)
  if hero.CalculateStatBonus then pcall(hero.CalculateStatBonus, hero, true) end
 end
 st.swapped = true
 Trace.log("npc", 1, "OGRE_STR_INT_SWAP", "player=" .. tostring(playerId))
 return true, nil
end

-- =========================================================================
-- Phoenix Supernova Event (defend 20-hit egg without burn DoT -> paid self-Supernova)
-- =========================================================================

function NPCs.phoenixStart(now)
 NPCs.state.phoenix = {
  active = true,
  hitsLeft = 20,
  maxHits = 20,
  aggroRadius = 2000,
  burnDps = 0, -- R6 §5.9 explicitly NO burn DoT!
  saved = false,
  startedAt = now or 0,
  selfNovaOwners = (NPCs.state.phoenix and NPCs.state.phoenix.selfNovaOwners) or {},
 }
 Trace.log("npc", 1, "PHOENIX_START", "hits=20")
 return NPCs.state.phoenix
end

function NPCs.phoenixEggHit()
 local p = NPCs.state.phoenix
 if not p or not p.active then return false end
 p.hitsLeft = math.max(0, p.hitsLeft - 1)
 if p.hitsLeft == 0 then
  p.active = false
  p.saved = false
  return false
 end
 return true
end

function NPCs.phoenixCompleteDefend()
 local p = NPCs.state.phoenix
 if not p or not p.active or p.hitsLeft <= 0 then return false end
 p.active = false
 p.saved = true
 Trace.log("npc", 1, "PHOENIX_SAVED", "hitsLeft=" .. p.hitsLeft)
 return true
end

function NPCs.phoenixBuySelfSupernova(playerId, goldAvailable, cost, hero)
 if playerId == nil then return false, "invalid_player", 0 end
 local rawCost = tonumber(cost)
 if rawCost == nil or rawCost ~= rawCost or rawCost < 0 then rawCost = 1600 end
 cost = math.max(0, math.floor(rawCost)) -- [П]
 local p = NPCs.state.phoenix
 if not p or not p.saved then return false, "phoenix_not_saved", cost end
 if p.selfNovaOwners and p.selfNovaOwners[playerId] then return false, "already_owns", cost end
 local avail = isEntValid(hero) and hero.GetGold and (tonumber(hero:GetGold()) or 0) or (tonumber(goldAvailable) or 0)
 if avail ~= avail or avail < cost then return false, "not_enough_gold", cost end
 if isEntValid(hero) and cost > 0 then
  if not deductMasterGold(hero, cost) then return false, "gold_deduct_failed", cost end
 end
 p.selfNovaOwners = p.selfNovaOwners or {}
 p.selfNovaOwners[playerId] = true
 if isEntValid(hero) and hero.AddNewModifier then
  hero:AddNewModifier(hero, nil, "modifier_wc_npc_phoenix_save", { duration = -1 })
  safePlayFx(NPCs.ASSETS.particles.phoenixReborn, hero)
  safePlaySound("Hero_Phoenix.SuperNova.Begin", hero)
 end
 Trace.log("npc", 1, "PHOENIX_BUY_NOVA", "player=" .. tostring(playerId), "cost=" .. cost)
 return true, nil, cost
end

-- =========================================================================
-- Cumulative Modifier Sync (called on accept/buy AND hero respawn)
-- =========================================================================

local function computeMephistoPayload(playerId)
 local deals = NPCs.state.mephistoAccepted and NPCs.state.mephistoAccepted[playerId]
 if not deals or #deals == 0 then return nil end
 local p = {
  dmgPct = 0, spellDmgPct = 0, dmgInPct = 0, msPct = 0, asPct = 0,
  armor = 0, magicResist = 0, healAmpPct = 0, cdrPct = 0, manaCostPct = 0,
  turnRatePct = 0, castRangeBonus = 0, maxHpPct = 0, maxManaPct = 0, aoeRadiusPct = 0,
 }
 local function addEntry(tbl)
  if type(tbl) ~= "table" then return end
  p.dmgPct = p.dmgPct + (tonumber(tbl.dmg_out_pct) or 0) + (tonumber(tbl.attack_dmg_pct) or 0)
  p.spellDmgPct = p.spellDmgPct + (tonumber(tbl.spell_amp_pct) or 0)
  p.dmgInPct = p.dmgInPct + (tonumber(tbl.dmg_in_pct) or 0)
  p.msPct = p.msPct + (tonumber(tbl.ms_pct) or 0)
  p.asPct = p.asPct + (tonumber(tbl.attack_speed) or 0)
  p.armor = p.armor + (tonumber(tbl.armor) or 0)
  p.magicResist = p.magicResist + (tonumber(tbl.magic_resist) or 0)
  p.healAmpPct = p.healAmpPct + (tonumber(tbl.heal_amp_pct) or 0)
  p.cdrPct = p.cdrPct + (tonumber(tbl.cdr_pct) or 0)
  p.manaCostPct = p.manaCostPct + (tonumber(tbl.mana_cost_pct) or 0)
  p.turnRatePct = p.turnRatePct + (tonumber(tbl.turn_rate_pct) or 0)
  p.castRangeBonus = p.castRangeBonus + (tonumber(tbl.cast_range_bonus) or 0)
  p.maxHpPct = p.maxHpPct + (tonumber(tbl.max_hp_pct) or 0)
  p.maxManaPct = p.maxManaPct + (tonumber(tbl.max_mana_pct) or 0)
  p.aoeRadiusPct = p.aoeRadiusPct + (tonumber(tbl.aoe_radius_pct) or 0)
 end
 for _, d in ipairs(deals) do
  addEntry(d.bonus)
  addEntry(d.penalty)
 end
 return p
end

function NPCs.syncHeroNpcModifiers(playerId, hero)
 if playerId == nil or not isEntValid(hero) or not hero.AddNewModifier then return false end
 -- Mephistopheles cumulative deals
 local mPayload = computeMephistoPayload(playerId)
 if mPayload then
  local mMod = hero:AddNewModifier(hero, nil, "modifier_wc_npc_mephisto", mPayload)
  if mMod and mMod.ApplyPayload then pcall(mMod.ApplyPayload, mMod, mPayload) end
 elseif hero.RemoveModifierByName then
  pcall(hero.RemoveModifierByName, hero, "modifier_wc_npc_mephisto")
 end
 -- Timbersaw Reactive Armor
 local tSt = NPCs.state.timber and NPCs.state.timber[playerId]
 if tSt and (tSt.stacks or 0) > 0 and (tSt.fightsLeft or 0) > 0 then
  local tMod = hero:AddNewModifier(hero, nil, "modifier_wc_npc_timber_reactive", { duration = -1, stacks = tSt.stacks })
  if tMod and tMod.SetStackCount then pcall(tMod.SetStackCount, tMod, tSt.stacks) end
 elseif hero.RemoveModifierByName then
  pcall(hero.RemoveModifierByName, hero, "modifier_wc_npc_timber_reactive")
 end
 -- Ogre Magi Multicast buff
 local oSt = NPCs.state.ogreBuff and NPCs.state.ogreBuff[playerId]
 if oSt and (oSt.fightsLeft or 0) > 0 then
  local oMod = hero:AddNewModifier(hero, nil, "modifier_wc_npc_ogre_buff", oSt)
  if oMod and oMod.ApplyPayload then pcall(oMod.ApplyPayload, oMod, oSt) end
 elseif hero.RemoveModifierByName then
  pcall(hero.RemoveModifierByName, hero, "modifier_wc_npc_ogre_buff")
 end
 -- Oracle active card
 local orSt = NPCs.state.oracle and NPCs.state.oracle[playerId]
 if orSt and orSt.activeCard then
  applyOracleCardModifier(hero, orSt.activeCard)
 end
 -- Phoenix 1-use Rebirth
 local phSt = NPCs.state.phoenix
 if phSt and phSt.selfNovaOwners and phSt.selfNovaOwners[playerId] then
  local existing = hero.FindModifierByName and hero:FindModifierByName("modifier_wc_npc_phoenix_save")
  if not existing then
   hero:AddNewModifier(hero, nil, "modifier_wc_npc_phoenix_save", { duration = -1 })
  end
 end
 return true
end

-- =========================================================================
-- Timbersaw Interactive Tree-Chopping Trial (5 destructible winter pines)
-- =========================================================================

local TIMBER_TREE_OFFSETS = {
 { dx = -240, dy = 200 },
 { dx = -120, dy = 310 },
 { dx = -300, dy = 80 },
 { dx = -40, dy = 220 },
 { dx = -200, dy = 380 },
}

function NPCs.cleanupTimberTrial()
 local tt = NPCs.state.timberTrial
 if not tt then return end
 local trees = tt.trees or {}
 local total = tt.total or #TIMBER_TREE_OFFSETS
 local fxList = tt.fxList or {}
 tt.active = false
 tt.trees = {}
 tt.fxList = {}
 for _, fx in ipairs(fxList) do safeDestroyFx(fx) end
 for i = 1, math.max(total, #trees) do
  local tree = trees[i]
  if tree and isEntValid(tree) then
   tree.wcTimberTreeIdx = nil
   if tree.CutDown then pcall(tree.CutDown, tree, -1)
   elseif tree.ForceKill then pcall(tree.ForceKill, tree, false)
   else removeEnt(tree) end
  end
 end
end

function NPCs.startTimberTrial(anchorPos, timberUnit)
 NPCs.cleanupTimberTrial()
 local base = anchorPos or (timberUnit and timberUnit.GetAbsOrigin and timberUnit:GetAbsOrigin()) or Vector(4360, 240, 0)
 local trees = {}
 for i, off in ipairs(TIMBER_TREE_OFFSETS) do
  local pos = Vector((base.x or 0) + off.dx, (base.y or 0) + off.dy, base.z or 0)
  local tree = nil
  if CreateTempTreeWithModel then
   local okT, res = pcall(CreateTempTreeWithModel, pos, 120.0, NPCs.ASSETS.treeModel)
   if okT and res then tree = res end
  end
  if not tree and SpawnEntityFromTableSynchronous then
   tree = SpawnEntityFromTableSynchronous("prop_dynamic", {
    model = NPCs.ASSETS.treeModel,
    origin = pos,
    solid = 0,
   })
  end
  if tree then
   tree.wcTimberTreeIdx = i
   trees[i] = tree
  else
   trees[i] = false
  end
 end
 NPCs.state.timberTrial = {
  active = true,
  completed = false,
  trees = trees,
  chopped = 0,
  total = #TIMBER_TREE_OFFSETS,
  fxList = {},
  unit = timberUnit,
 }
 if isEntValid(timberUnit) then
  safePlaySound("Hero_Shredder.TimberChain.Cast", timberUnit)
 end
 Trace.log("npc", 1, "TIMBER_TRIAL_START", "trees=" .. tostring(#trees))
 return NPCs.state.timberTrial
end

function NPCs.chopTimberTree(idx)
 local tt = NPCs.state.timberTrial
 if not tt or not tt.active then return false, "trial_not_active" end
 local tree = nil
 if idx ~= nil then
  tree = tt.trees and tt.trees[idx] or nil
  if not tree or not isEntValid(tree) then return false, "already_chopped" end
 else
  local total = tt.total or #TIMBER_TREE_OFFSETS
  for i = 1, math.max(total, #(tt.trees or {})) do
   local cand = tt.trees and tt.trees[i] or nil
   if cand and isEntValid(cand) then tree = cand; idx = i; break end
  end
 end
 if not tree or not isEntValid(tree) then return false, "no_tree" end
 local tPos = tree.GetAbsOrigin and tree:GetAbsOrigin() or nil
 -- Detach before CutDown/ForceKill so synchronous entity_killed cannot re-enter or double-count.
 tree.wcTimberTreeIdx = nil
 tt.trees[idx] = false
 local tu = tt.unit
 if isEntValid(tu) then
  if tPos and tu.MoveToPosition then pcall(tu.MoveToPosition, tu, tPos) end
  local fx = safePlayFx(NPCs.ASSETS.particles.timberChain, tu, tPos, nil, false)
  local fx2 = safePlayFx(NPCs.ASSETS.particles.timberWhirl, tu, tPos, nil, false)
  safePlaySound("Hero_Shredder.TimberChain.Impact", tu)
  safePlaySound("Hero_Shredder.WhirlingDeath.Cast", tu)
  if fx then tt.fxList[#tt.fxList + 1] = fx end
  if fx2 then tt.fxList[#tt.fxList + 1] = fx2 end
 end
 if tree.CutDown then pcall(tree.CutDown, tree, -1)
 elseif tree.ForceKill then pcall(tree.ForceKill, tree, false)
 else removeEnt(tree) end
 tt.chopped = (tt.chopped or 0) + 1
 if tt.chopped >= (tt.total or 5) then
  tt.active = false
  tt.completed = true
  NPCs.cleanupTimberTrial()
  tt.completed = true
  Trace.log("npc", 1, "TIMBER_TRIAL_COMPLETE", "chopped=" .. tostring(tt.chopped))
  return true, "completed"
 end
 return true, "chopped"
end

-- =========================================================================
-- Ogre Magi Interactive Strength-Tester Trial, Multicast Buff & Stat Swap
-- =========================================================================

function NPCs.cleanupOgreTrial(ogreUnit)
 local ot = NPCs.state.ogreTrial
 local u = ogreUnit or (ot and ot.unit)
 if isEntValid(u) and u.FindModifierByName then
  local mod = u:FindModifierByName("modifier_wc_npc_interactable")
  if mod and mod.SetStackCount then pcall(mod.SetStackCount, mod, 0) end
 end
 if ot then
  ot.active = false
  ot.unit = nil
 end
end

function NPCs.startOgreTrial(ogreUnit, now)
 local t = now or getTime()
 if isEntValid(ogreUnit) and ogreUnit.FindModifierByName then
  local mod = ogreUnit:FindModifierByName("modifier_wc_npc_interactable")
  if mod and mod.SetStackCount then pcall(mod.SetStackCount, mod, 1) end
 end
 NPCs.state.ogreTrial = {
  active = true,
  completed = false,
  endsAt = t + 20.0,
  totalHits = 0,
  multicasts = 0,
  threshold = 3,
  unit = ogreUnit,
 }
 if isEntValid(ogreUnit) then
  safePlaySound("Hero_OgreMagi.Fireblast.x1", ogreUnit)
 end
 Trace.log("npc", 1, "OGRE_TRIAL_START", "duration=20")
 return NPCs.state.ogreTrial
end

function NPCs.ogreRollMulticast(playerId, rng, forcedMult, targetUnit)
 local mult, wonX5, warn = NPCs.ogreTesterSpellHit(playerId, rng, forcedMult)
 local ot = NPCs.state.ogreTrial
 if ot and ot.active then
  ot.totalHits = (ot.totalHits or 0) + 1
  if mult and mult >= 2 then
   ot.multicasts = (ot.multicasts or 0) + 1
  end
  if ot.multicasts >= (ot.threshold or 3) or mult == 5 then
   ot.completed = true
   ot.active = false
   NPCs.cleanupOgreTrial(ot.unit)
   ot.completed = true
  end
 end
 local fxUnit = targetUnit or (ot and ot.unit)
 if isEntValid(fxUnit) then
  safePlayFx(NPCs.ASSETS.particles.ogreMulticast, fxUnit)
  if mult and mult >= 3 then
   safePlaySound("Hero_OgreMagi.Fireblast.x3", fxUnit)
  elseif mult == 2 then
   safePlaySound("Hero_OgreMagi.Fireblast.x2", fxUnit)
  else
   safePlaySound("Hero_OgreMagi.Fireblast.x1", fxUnit)
  end
 end
 return mult, wonX5, warn
end

function NPCs.ogreBuyBuff(playerId, hero, cost)
 if playerId == nil then return false, "invalid_player", 0 end
 cost = math.max(0, math.floor(tonumber(cost) or 400))
 if isEntValid(hero) and hero.GetGold then
  if (tonumber(hero:GetGold()) or 0) < cost then
   return false, "not_enough_gold", cost
  end
  if cost > 0 and not deductMasterGold(hero, cost) then
   return false, "gold_deduct_failed", cost
  end
 end
 local buff = { asBonus = 25, msPct = 10, spellAmpPct = 15, fightsLeft = 1 }
 NPCs.state.ogreBuff = NPCs.state.ogreBuff or {}
 NPCs.state.ogreBuff[playerId] = buff
 if isEntValid(hero) and hero.AddNewModifier then
  local m = hero:AddNewModifier(hero, nil, "modifier_wc_npc_ogre_buff", buff)
  if m and m.ApplyPayload then pcall(m.ApplyPayload, m, buff) end
  safePlayFx(NPCs.ASSETS.particles.ogreMulticast, hero)
  safePlaySound("Hero_OgreMagi.Fireblast.x2", hero)
 end
 return true, buff, cost
end

function NPCs.ogreOnFightComplete()
 NPCs.state.ogreSwapUsed = {}
 for pid, st in pairs(NPCs.state.ogreBuff or {}) do
  st.fightsLeft = (st.fightsLeft or 0) - 1
  if st.fightsLeft <= 0 then
   NPCs.state.ogreBuff[pid] = nil
  end
 end
end

-- Real parameterized KB §15.6 stat swap: sacrifices 10..50 -> gains 1.0..1.5x (cap 75), never below 1 (1x per visit).
function NPCs.ogreCustomStatSwap(playerId, hero, amount, direction, rng)
 if playerId == nil or not isEntValid(hero) then return false, "invalid_hero" end
 if not (hero.GetBaseStrength and hero.SetBaseStrength and hero.GetBaseIntellect and hero.SetBaseIntellect) then
  return false, "unsupported_hero"
 end
 NPCs.state.ogreSwapUsed = NPCs.state.ogreSwapUsed or {}
 if NPCs.state.ogreSwapUsed[playerId] then
  return false, "already_used_this_visit"
 end
 rng = rng or RNG.stream("npc")
 local rawAmt = tonumber(amount) or rng:intRange(10, 50)
 local sacrifice = math.max(10, math.min(50, math.floor(rawAmt)))
 local mult = rng and rng.floatRange and rng:floatRange(1.0, 1.5) or 1.25
 local gained = math.min(75, math.floor(sacrifice * mult + 0.5))
 local curStr = math.floor(tonumber(hero:GetBaseStrength()) or 1)
 local curInt = math.floor(tonumber(hero:GetBaseIntellect()) or 1)
 local dir = (direction == "int_to_str") and "int_to_str" or "str_to_int"
 if dir == "str_to_int" then
  local actualLoss = math.min(sacrifice, math.max(0, curStr - 1))
  if actualLoss <= 0 then return false, "stat_too_low" end
  gained = math.min(75, math.floor(actualLoss * mult + 0.5))
  hero:SetBaseStrength(math.max(1, curStr - actualLoss))
  hero:SetBaseIntellect(curInt + gained)
  if hero.CalculateStatBonus then pcall(hero.CalculateStatBonus, hero, true) end
  NPCs.state.ogreSwapUsed[playerId] = true
  Trace.log("npc", 1, "OGRE_CUSTOM_SWAP", "player=" .. tostring(playerId), "str_to_int", "loss=" .. actualLoss, "gain=" .. gained)
  return true, { direction = dir, lost = actualLoss, gained = gained, mult = mult }
 else
  local actualLoss = math.min(sacrifice, math.max(0, curInt - 1))
  if actualLoss <= 0 then return false, "stat_too_low" end
  gained = math.min(75, math.floor(actualLoss * mult + 0.5))
  hero:SetBaseIntellect(math.max(1, curInt - actualLoss))
  hero:SetBaseStrength(curStr + gained)
  if hero.CalculateStatBonus then pcall(hero.CalculateStatBonus, hero, true) end
  NPCs.state.ogreSwapUsed[playerId] = true
  Trace.log("npc", 1, "OGRE_CUSTOM_SWAP", "player=" .. tostring(playerId), "int_to_str", "loss=" .. actualLoss, "gain=" .. gained)
  return true, { direction = dir, lost = actualLoss, gained = gained, mult = mult }
 end
end

-- =========================================================================
-- Phoenix Interactive Supernova Egg Defense Trial (20-hit, zero burn DoT)
-- =========================================================================

function NPCs.cleanupPhoenixTrial()
 local p = NPCs.state.phoenix
 if not p then return end
 safeDestroyFx(p.eggFx)
 p.eggFx = nil
 if p.eggUnit then
  removeEnt(p.eggUnit)
  p.eggUnit = nil
 end
 for i = #(p.attackers or {}), 1, -1 do
  removeEnt(p.attackers[i])
  p.attackers[i] = nil
 end
 p.attackers = {}
 p.active = false
end

function NPCs.startPhoenixTrial(opts)
 opts = opts or {}
 NPCs.cleanupPhoenixTrial()
 local now = opts.now or getTime()
 local p = NPCs.phoenixStart(now)
 local eggPos = opts.pos or Vector(140, -5360, -96)
 p.endsAt = now + (opts.duration or 12.0)
 p.attackers = {}

 local goodTeam = rawget(_G, "DOTA_TEAM_GOODGUYS") or 2
 local badTeam = rawget(_G, "DOTA_TEAM_BADGUYS") or 3
 if CreateUnitByName then
  local egg = CreateUnitByName(NPCs.ASSETS.eggUnit, eggPos, true, nil, nil, goodTeam)
  if isEntValid(egg) then
   if egg.SetAbsOrigin then pcall(egg.SetAbsOrigin, egg, eggPos) end
   if egg.SetBaseMaxHealth then pcall(egg.SetBaseMaxHealth, egg, p.maxHits) end
   if egg.SetMaxHealth then pcall(egg.SetMaxHealth, egg, p.maxHits) end
   if egg.SetHealth then pcall(egg.SetHealth, egg, p.hitsLeft) end
   p.eggUnit = egg
   p.eggFx = safePlayFx(NPCs.ASSETS.particles.phoenixEgg, egg, eggPos, nil, true)
   safePlaySound("Hero_Phoenix.SuperNova.Begin", egg)
  end
  local waveCount = opts.attackerCount or 4
  for i = 1, waveCount do
   local ang = (i - 1) * (2 * math.pi / waveCount)
   local aPos = Vector((eggPos.x or 0) + math.cos(ang) * 320, (eggPos.y or 0) + math.sin(ang) * 320, eggPos.z or 0)
   local foe = CreateUnitByName(NPCs.ASSETS.attackerUnit, aPos, true, nil, nil, badTeam)
   if isEntValid(foe) then
    if foe.MoveToTargetToAttack and isEntValid(p.eggUnit) then
     pcall(foe.MoveToTargetToAttack, foe, p.eggUnit)
    end
    p.attackers[#p.attackers + 1] = foe
   end
  end
 end
 return p
end

function NPCs.onPhoenixEggAttacked()
 local p = NPCs.state.phoenix
 if not p or not p.active then return false, "not_active" end
 local alive = NPCs.phoenixEggHit()
 if isEntValid(p.eggUnit) and p.eggUnit.SetHealth then
  pcall(p.eggUnit.SetHealth, p.eggUnit, p.hitsLeft)
 end
 if not alive then
  if isEntValid(p.eggUnit) then
   safePlayFx(NPCs.ASSETS.particles.phoenixDeath, p.eggUnit)
   safePlaySound("Hero_Phoenix.SuperNova.Death", p.eggUnit)
  end
  NPCs.cleanupPhoenixTrial()
  return false, "egg_broken"
 end
 return true, p.hitsLeft
end

function NPCs.completePhoenixTrial()
 local p = NPCs.state.phoenix
 if not p or not p.active then return false, "not_active" end
 local eggPos = isEntValid(p.eggUnit) and p.eggUnit.GetAbsOrigin and p.eggUnit:GetAbsOrigin() or nil
 local eggUnit = p.eggUnit
 local ok = NPCs.phoenixCompleteDefend()
 if ok then
  if isEntValid(eggUnit) then
   safePlayFx(NPCs.ASSETS.particles.phoenixReborn, eggUnit, eggPos, nil, false)
   safePlaySound("Hero_Phoenix.SuperNova.Explode", eggUnit)
  end
  NPCs.cleanupPhoenixTrial()
  p.saved = true
  return true, "saved"
 end
 NPCs.cleanupPhoenixTrial()
 return false, "egg_broken"
end

function NPCs.tickTrials(now)
 local t = tonumber(now) or getTime()
 local ph = NPCs.state.phoenix
 if ph and ph.active then
  if ph.eggUnit and (not isEntValid(ph.eggUnit) or (ph.eggUnit.IsAlive and not ph.eggUnit:IsAlive())) then
   ph.hitsLeft = 0
   ph.saved = false
   NPCs.cleanupPhoenixTrial()
  elseif (ph.endsAt or 0) > 0 and t >= ph.endsAt and (ph.hitsLeft or 0) > 0 then
   NPCs.completePhoenixTrial()
  end
 end
 local ot = NPCs.state.ogreTrial
 if ot and ot.active and (ot.endsAt or 0) > 0 and t >= ot.endsAt then
  NPCs.cleanupOgreTrial()
 end
end

function NPCs.cleanupAllTrials()
 NPCs.cleanupTimberTrial()
 NPCs.cleanupOgreTrial()
 NPCs.cleanupPhoenixTrial()
end

-- =========================================================================
-- Compact Per-Player NPC Modal Snapshot (for EVENTS_S2C.NPC_STATE)
-- =========================================================================

function NPCs.buildModalPayload(playerId, npcId, hero)
 if not npcId then return {} end
 if npcId == "master" then
  local used = (NPCs.state.masterUsed and NPCs.state.masterUsed[playerId]) or {}
  local escrow = (NPCs.state.masterEscrow and NPCs.state.masterEscrow[playerId]) or {}
  local services = {}
  for _, sid in ipairs({ "extract", "delete", "replace", "destroy", "copy", "fill" }) do
   local spec = NPCs.MASTER_SERVICES[sid]
   services[#services + 1] = {
    id = sid,
    label = spec.label,
    cost = spec.cost or 0,
    costPct = spec.costPct or 0,
    used = used[sid] and 1 or 0,
   }
  end
  return { npcId = "master", title = NPCs.LABELS.master, services = services, escrowCount = #escrow }
 elseif npcId == "mephistopheles" then
  local v = NPCs.state.mephistoOffers and NPCs.state.mephistoOffers[playerId]
  if not v then v = NPCs.rollMephistoVisit(playerId, nil, hero) end
  local offers = {}
  for i, d in ipairs(v.offers or {}) do
   offers[i] = { id = d.id, label = d.label }
  end
  local accepted = (NPCs.state.mephistoAccepted and NPCs.state.mephistoAccepted[playerId]) or {}
  return { npcId = "mephistopheles", title = NPCs.LABELS.mephistopheles, offers = offers, visited = v.accepted and 1 or 0, acceptedCount = #accepted }
 elseif npcId == "oracle" then
  local st = (NPCs.state.oracle and NPCs.state.oracle[playerId]) or {}
  return {
   npcId = "oracle",
   title = NPCs.LABELS.oracle,
   prediction = st.prediction ~= nil and st.prediction or -1,
   activeCard = st.activeCard and st.activeCard.label or "",
   activeCardId = st.activeCard and st.activeCard.id or "",
  }
 elseif npcId == "yaykin" then
  local st = (NPCs.state.yaykin and NPCs.state.yaykin[playerId]) or {}
  return {
   npcId = "yaykin",
   title = NPCs.LABELS.yaykin,
   hasEgg = st.hasEgg and 1 or 0,
   broken = st.broken and 1 or 0,
   settled = st.settled and 1 or 0,
   reward = st.reward or 0,
   penalty = st.penalty or 0,
   fightsSurvived = st.fightsSurvived or 0,
  }
 elseif npcId == "timber" then
  local tSt = (NPCs.state.timber and NPCs.state.timber[playerId]) or {}
  local tt = NPCs.state.timberTrial or {}
  local stacks = tSt.stacks or 0
  return {
   npcId = "timber",
   title = NPCs.LABELS.timber,
   trialActive = tt.active and 1 or 0,
   trialCompleted = tt.completed and 1 or 0,
   chopped = tt.chopped or 0,
   total = tt.total or 5,
   stacks = stacks,
   maxStacks = NPCs.TIMBER_CFG.maxStacks,
   nextCost = stacks < 20 and NPCs.timberStackCost(stacks + 1) or 0,
  }
 elseif npcId == "ogre_magi" then
  local oSt = (NPCs.state.ogreTester and NPCs.state.ogreTester[playerId]) or {}
  local ot = NPCs.state.ogreTrial or {}
  local ob = (NPCs.state.ogreBuff and NPCs.state.ogreBuff[playerId]) or nil
  return {
   npcId = "ogre_magi",
   title = NPCs.LABELS.ogre_magi,
   trialActive = ot.active and 1 or 0,
   trialCompleted = ot.completed and 1 or 0,
   hits = oSt.hits or 0,
   multicasts = ot.multicasts or 0,
   wonX5 = oSt.wonX5 and 1 or 0,
   swapped = oSt.swapped and 1 or 0,
   hasBuff = ob and 1 or 0,
   warning = NPCs.OGRE_SWAP_WARNING,
  }
 elseif npcId == "phoenix" then
  local p = NPCs.state.phoenix or {}
  local owns = (p.selfNovaOwners and p.selfNovaOwners[playerId]) and 1 or 0
  return {
   npcId = "phoenix",
   title = NPCs.LABELS.phoenix,
   trialActive = p.active and 1 or 0,
   saved = p.saved and 1 or 0,
   hitsLeft = p.hitsLeft or 20,
   maxHits = p.maxHits or 20,
   ownsSave = owns,
   cost = 1600,
  }
 end
 return { npcId = tostring(npcId), title = NPCs.LABELS[npcId] or tostring(npcId) }
end

return NPCs
