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

-- 2. Mephistopheles (appears after normal encounters 1, 4, 7) — exact 10-deal pool
NPCs.MEPHISTO_DEALS = {
 { id = "iron_shell", label = "+25 брони / -25% скорости поворота", bonus = { armor = 25 }, penalty = { turn_rate_pct = -25 } },
 { id = "blood_gold", label = "+2200 золота / -1 сердце", bonus = { gold = 2200 }, penalty = { hearts = -1 } },
 { id = "glass_cannon", label = "+30% исходящего урона / +20% получаемого урона", bonus = { dmg_out_pct = 30 }, penalty = { dmg_in_pct = 20 } },
 { id = "swift_pact", label = "+75 скорости передвижения / -200 макс. HP", bonus = { ms = 75 }, penalty = { max_hp = -200 } },
 { id = "arcane_surge", label = "-20% перезарядок / +35% стоимости маны", bonus = { cdr_pct = 20 }, penalty = { mana_cost_pct = 35 } },
 { id = "vampiric_debt", label = "+25% вампиризма / -50% регенерации HP", bonus = { lifesteal_pct = 25 }, penalty = { hp_regen_pct = -50 } },
 { id = "titan_bulk", label = "+700 макс. HP / -35 скорости передвижения", bonus = { max_hp = 700 }, penalty = { ms = -35 } },
 { id = "frenzied_hands", label = "+70 скорости атаки / -8 брони", bonus = { attack_speed = 70 }, penalty = { armor = -8 } },
 { id = "spell_overclock", label = "+28% урона заклинаний / -15% сопр. магии", bonus = { spell_amp_pct = 28 }, penalty = { magic_resist = -15 } },
 { id = "greed_curse", label = "+45% золота за бой / -15% всего лечения", bonus = { gold_pct = 45 }, penalty = { heal_amp_pct = -15 } },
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
  mephistoOffers = {},
  mephistoAccepted = {},
  yaykin = {},
  oracle = {},
  timber = {},
  ogreTester = {},
  phoenix = { active = false, hitsLeft = 20, maxHits = 20, saved = false, selfNovaOwners = {} },
 }
end

-- Determine which Rest NPCs are present after normalEncounterIndex (1..9).
function NPCs.getRestNpcsForStage(normalIndex, act)
 local list = { "merchants", "old_year", "oracle" }
 if normalIndex == 1 or normalIndex == 4 or normalIndex == 7 then
  list[#list + 1] = "mephistopheles"
 end
 if normalIndex == 2 or normalIndex == 5 or normalIndex == 8 then
  list[#list + 1] = "master"
 end
 if (act == 1 and normalIndex == 1) or (act == 2 and normalIndex == 4) then
  list[#list + 1] = "yaykin"
 end
 NPCs.state.activeRestNpcs = list
 return list
end

-- =========================================================================
-- Master Services (6 exact services)
-- =========================================================================

function NPCs.useMasterService(playerId, serviceId, opts)
 opts = opts or {}
 local spec = NPCs.MASTER_SERVICES[serviceId]
 if not spec then return false, "unknown_service", 0 end
 local cost = spec.cost or math.floor((opts.basePrice or 1200) * (spec.costPct or 0.75) + 0.5)
 if (opts.gold or 0) < cost then return false, "not_enough_gold", cost end
 local inv = Snowflakes.playerItems[playerId] or {}
 local item = opts.itemUid and inv[opts.itemUid] or nil

 if serviceId == "delete" then
  if not item or not item.sockets[opts.socketIdx or 1] then return false, "no_socket", cost end
  table.remove(item.sockets, opts.socketIdx or 1)
 elseif serviceId == "extract" then
  if not item or not item.sockets[opts.socketIdx or 1] then return false, "no_socket", cost end
  local extracted = table.remove(item.sockets, opts.socketIdx or 1)
  return true, extracted, cost
 elseif serviceId == "replace" then
  if not item then return false, "no_item", cost end
  local pool = Snowflakes.getEligiblePool(opts.heroCtx or {})
  local def = (#pool > 0) and RNG.stream("npc"):pick(pool) or Snowflakes.Data.PERSONAL[1]
  local rar = (item.sockets[opts.socketIdx or 1] and item.sockets[opts.socketIdx or 1].rarity) or "rare"
  item.sockets[opts.socketIdx or 1] = Snowflakes.createInstance(def.id, rar, nil)
 elseif serviceId == "destroy" then
  if not item then return false, "no_item", cost end
  local saved = item.sockets
  inv[opts.itemUid] = nil
  return true, saved, cost
 elseif serviceId == "copy" then
  if not item or not item.sockets[opts.socketIdx or 1] then return false, "no_socket", cost end
  local src = item.sockets[opts.socketIdx or 1]
  item.sockets[#item.sockets + 1] = {
   kind = src.kind, flakeId = src.flakeId, rarity = src.rarity,
   value = src.value, statKey = src.statKey, label = src.label, defect = src.defect,
  }
 elseif serviceId == "fill" then
  if not item then return false, "no_item", cost end
  local pool = Snowflakes.getEligiblePool(opts.heroCtx or {})
  local def = (#pool > 0) and RNG.stream("npc"):pick(pool) or Snowflakes.Data.PERSONAL[1]
  local rar = Snowflakes.rollRarity(RNG.stream("npc"))
  item.sockets[#item.sockets + 1] = Snowflakes.createInstance(def.id, rar.id, nil)
 end
 Trace.log("npc", 1, "MASTER", "player=" .. tostring(playerId), serviceId, "cost=" .. cost)
 return true, serviceId, cost
end

-- =========================================================================
-- Mephistopheles (2 offered from 10-deal pool, max 1 accepted per visit)
-- =========================================================================

function NPCs.rollMephistoVisit(playerId, rng)
 rng = rng or RNG.stream("npc")
 local shuffled = rng:shuffle(NPCs.MEPHISTO_DEALS)
 local rec = { offers = { shuffled[1], shuffled[2] }, accepted = false }
 NPCs.state.mephistoOffers[playerId] = rec
 return rec
end

function NPCs.acceptMephistoDeal(playerId, dealId)
 local visit = NPCs.state.mephistoOffers[playerId]
 if not visit then return false, "no_visit" end
 if visit.accepted then return false, "max_1_per_visit" end
 local chosen = nil
 for _, d in ipairs(visit.offers) do
  if d.id == dealId then chosen = d break end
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
 if isBossStage ~= true then return 0, "not_boss_stage" end
 local st = NPCs.state.yaykin[playerId]
 if not st or st.settled then return 0 end
 st.settled = true
 if st.broken then
  return -st.penalty
 end
 return st.reward
end

-- =========================================================================
-- Oracle (Diviner's Deck — predict 0-3 stars)
-- =========================================================================

function NPCs.oraclePredict(playerId, stars)
 stars = math.max(0, math.min(3, math.floor(tonumber(stars) or 0)))
 NPCs.state.oracle[playerId] = NPCs.state.oracle[playerId] or {}
 NPCs.state.oracle[playerId].prediction = stars
 return stars
end

function NPCs.oracleResolve(playerId, actualStars, rng)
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
 if pct <= 0 then return 0 end
 local base = math.max(0, tonumber(baseCreepGold) or 0)
 if base <= 0 then return 0 end
 pct = math.min(50, pct)
 return math.floor(base * pct / 100 + 0.5)
end

function NPCs.applyOracleCard(pid, hero, card, runState, Run, opts)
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
   if validHero then
    local shortName = hero.GetUnitName and hero:GetUnitName():gsub("^npc_dota_hero_", "") or nil
    local hasShard = hero.HasModifier and hero:HasModifier("modifier_item_aghanims_shard") == true or false
    heroCtx = { hero = shortName, ownsShard = hasShard }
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
  local goldFallback = card.heartOrGold or 900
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
    goldGranted = goldFallback
    hero:ModifyGold(goldGranted, true, rawget(_G, "DOTA_ModifyGold_Unspecified") or 0)
   else
    goldGranted = 0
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
 -- Stack 1 is FREE; stacks 2..20 sum strictly to <= 5200g (19 paid stacks averaging ~273g -> 270g each = 5130g <= 5200g).
 if nextStackIndex <= 1 then return 0 end
 return 270
end

function NPCs.timberBuyStack(playerId, goldAvailable)
 local st = NPCs.state.timber[playerId]
 if not st then
  st = { stacks = 0, spent = 0, fightsLeft = NPCs.TIMBER_CFG.durationFights }
  NPCs.state.timber[playerId] = st
 end
 if st.stacks >= NPCs.TIMBER_CFG.maxStacks then return false, "max_stacks", 0 end
 local cost = NPCs.timberStackCost(st.stacks + 1)
 if st.spent + cost > NPCs.TIMBER_CFG.maxTotalSpend then
  cost = math.max(0, NPCs.TIMBER_CFG.maxTotalSpend - st.spent)
 end
 if (goldAvailable or 0) < cost then return false, "not_enough_gold", cost end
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
 local st = NPCs.state.ogreTester[playerId]
 if not st or not st.wonX5 or st.swapped then return false, "not_eligible" end
 st.swapped = true
 if hero and hero.GetBaseStrength and hero.SetBaseStrength then
  local str = hero:GetBaseStrength()
  local intl = hero:GetBaseIntellect()
  hero:SetBaseStrength(intl)
  hero:SetBaseIntellect(str)
 end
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
  selfNovaOwners = NPCs.state.phoenix.selfNovaOwners or {},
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
 cost = cost or 1600 -- [П]
 if not NPCs.state.phoenix.saved then return false, "phoenix_not_saved", cost end
 if (goldAvailable or 0) < cost then return false, "not_enough_gold", cost end
 NPCs.state.phoenix.selfNovaOwners[playerId] = true
 Trace.log("npc", 1, "PHOENIX_BUY_NOVA", "player=" .. tostring(playerId), "cost=" .. cost)
 return true, nil, cost
end

return NPCs
