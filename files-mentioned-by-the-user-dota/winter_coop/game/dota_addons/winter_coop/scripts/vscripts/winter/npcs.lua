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
 mephistoOffers = {}, -- [playerId] = { offers = {d1, d2}, accepted = false }
 mephistoAccepted = {}, -- [playerId] = { deal, ... }
 yaykin = {}, -- [playerId] = { act, hasEgg, broken, doubled, settled }
 oracle = {}, -- [playerId] = { prediction, activeCard }
 timber = {}, -- [playerId] = { stacks, spent, fightsLeft }
 ogreTester = {}, -- [playerId] = { hits, wonX5, swapped }
 phoenix = {}, -- { active, hitsLeft, maxHits, saved, selfNovaOwners = {} }
}

function NPCs.reset()
 NPCs.state = {
  activeRestNpcs = {},
  masterUsed = {},
  mephistoOffers = {},
  mephistoAccepted = {},
  yaykin = {},
  oracle = {},
  timber = {},
  ogreTester = {},
  phoenix = { active = false, hitsLeft = 20, maxHits = 20, saved = false, selfNovaOwners = {} },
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

 if serviceId == "delete" then
  if not item or not item.sockets or not item.sockets[sockIdx] then return false, "no_socket", cost end
  table.remove(item.sockets, sockIdx)
 elseif serviceId == "extract" then
  if not item or not item.sockets or not item.sockets[sockIdx] then return false, "no_socket", cost end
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
  local saved = item.sockets or {}
  if playerId ~= nil and type(Snowflakes.addToStash) == "function" then
   for _, sock in ipairs(saved) do
    if sock and sock.kind == "snowflake" then
     local stRec, stErr = Snowflakes.addToStash(playerId, sock)
     if not stRec then
      rollbackAddedStashEntries(playerId, addedStashUids, addedStashRefs)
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

 Trace.log("npc", 1, "MASTER", "player=" .. tostring(playerId), serviceId, "cost=" .. cost)
 return true, resultVal, cost
end

-- =========================================================================
-- Mephistopheles (2 offered from 10-deal pool, max 1 accepted per visit)
-- =========================================================================

function NPCs.rollMephistoVisit(playerId, rng)
 if playerId == nil then return nil, "invalid_player" end
 rng = rng or RNG.stream("npc")
 local shuffled = rng:shuffle(NPCs.MEPHISTO_DEALS)
 local rec = { offers = { shuffled[1], shuffled[2] }, accepted = false }
 NPCs.state.mephistoOffers[playerId] = rec
 return rec
end

function NPCs.acceptMephistoDeal(playerId, dealId)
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
 Trace.log("npc", 1, "MEPHISTO_DEAL", "player=" .. tostring(playerId), chosen.id)
 return true, chosen
end

-- =========================================================================
-- Yaykin (Act I Egg +3000/-1500g; Act II Double-or-Nothing +8000/-3000g)
-- =========================================================================

function NPCs.yaykinTakeEgg(playerId, act, doubleOrNothing)
 if playerId == nil then return nil, "invalid_player" end
 local st = {
  act = act or 1,
  hasEgg = true,
  broken = false,
  doubled = doubleOrNothing == true,
  reward = doubleOrNothing and 8000 or 3000,
  penalty = doubleOrNothing and 3000 or 1500,
  settled = false,
 }
 NPCs.state.yaykin[playerId] = st
 Trace.log("npc", 1, "YAYKIN_TAKE", "player=" .. tostring(playerId), "doubled=" .. tostring(st.doubled))
 return st
end

function NPCs.yaykinOnHeroDeath(playerId)
 if playerId == nil then return false end
 local st = NPCs.state.yaykin[playerId]
 if st and st.hasEgg and not st.broken then
  st.broken = true
  st.hasEgg = false
  Trace.log("npc", 1, "YAYKIN_BROKEN", "player=" .. tostring(playerId))
  return true
 end
 return false
end

function NPCs.yaykinSettle(playerId, isBossStage)
 if playerId == nil then return 0, "invalid_player" end
 if isBossStage ~= true then return 0, "not_boss_stage" end
 local st = NPCs.state.yaykin[playerId]
 if not st or st.settled then return 0 end
 st.settled = true
 if st.broken then
  return -(st.penalty or 0)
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
 end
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
 if card.id == "the_fool" then
  local capPct = math.min(50, card.directKillGoldCapPct or 50)
  st.directKillGoldBonusPct = capPct
  st.activeEffect = { cardId = "the_fool", directKillGoldCapPct = capPct, fightsLeft = 1 }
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

function NPCs.timberBuyStack(playerId, goldAvailable)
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

function NPCs.phoenixBuySelfSupernova(playerId, goldAvailable, cost)
 if playerId == nil then return false, "invalid_player", 0 end
 local rawCost = tonumber(cost)
 if rawCost == nil or rawCost ~= rawCost or rawCost < 0 then rawCost = 1600 end
 cost = math.max(0, math.floor(rawCost)) -- [П]
 local p = NPCs.state.phoenix
 if not p or not p.saved then return false, "phoenix_not_saved", cost end
 local avail = tonumber(goldAvailable) or 0
 if avail ~= avail or avail < cost then return false, "not_enough_gold", cost end
 p.selfNovaOwners = p.selfNovaOwners or {}
 p.selfNovaOwners[playerId] = true
 Trace.log("npc", 1, "PHOENIX_BUY_NOVA", "player=" .. tostring(playerId), "cost=" .. cost)
 return true, nil, cost
end

return NPCs
