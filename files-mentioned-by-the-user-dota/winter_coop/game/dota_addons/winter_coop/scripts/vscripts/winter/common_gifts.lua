-- R6 §14.1-§14.8: All 8 Approved Common Gifts + 3-Total / Max-2-Personal Run Draft Rules
-- + Guardian Golem Ally AI.
local Trace = require("winter.trace")

local CommonGifts = {}

CommonGifts.CATALOG = {
 {id="merchants_favor",index=1,title="Благосклонность торговца",summary="Первые два обновления за отдых бесплатны.",freeRerolls=2,shopDiscount=0},
 {id="rune_stash",index=2,title="Тайник рун",summary="Периодически даёт случайную руну.",interval=50},
 {id="roomy_backpack",index=3,title="Вместительный рюкзак",summary="Пассивные свойства предметов в рюкзаке."},
 {id="flawless",index=4,title="Безупречность",summary="+2 п.п. усиления заклинаний за каждый бой без смерти.",amp=2},
 {id="panic_attack",index=5,title="Паническая атака",summary="Shukuchi и страх при низком здоровье.",triggerPct=20,cooldown=120,fear=2,healPct=2},
 {id="heritage",index=6,title="Наследство",summary="После обычного босса повышает редкость снежинок предмета."},
 {id="guardian_golem",index=7,title="Голем-хранитель",summary="Новый управляемый голем в начале боя и при каждой смерти героя команды.",duration=360,hp=500,regen=5,armor=8,damage=50},
 {id="second_wind",index=8,title="Второе дыхание",summary="Раз в 60 с следующее заклинание бесплатно при наличии маны.",interval=60},
}

CommonGifts.BY_ID = {}
for _, g in ipairs(CommonGifts.CATALOG) do
 CommonGifts.BY_ID[g.id] = g
end

CommonGifts.CFG = {
 panicTriggerPct = 35,     -- [П] Coordinator brief override (KB §14.1 lists 20% + 120s CD + self-fear Shukuchi)
 panicCooldown = 20.0,     -- [П]
 panicDuration = 3.0,      -- [П]
 panicMsBonusPct = 35,     -- [П]
 panicHealPct = 15,        -- [П]
 panicShieldPct = 10,      -- [П]
 maxStoredRunes = 3,       -- [П]
 extraBackpackSlots = 3,   -- Dota 2 backpack slots 6..8 passive-enabled
}

CommonGifts.RUNE_KINDS = {
 double_damage = { id = "double_damage", enumName = "DOTA_RUNE_DOUBLEDAMAGE", label = "Double Damage" },
 haste         = { id = "haste",         enumName = "DOTA_RUNE_HASTE",        label = "Haste" },
 arcane        = { id = "arcane",        enumName = "DOTA_RUNE_ARCANE",       label = "Arcane" },
 regeneration  = { id = "regeneration",  enumName = "DOTA_RUNE_REGENERATION", label = "Regeneration" },
 shield        = { id = "shield",        enumName = "DOTA_RUNE_SHIELD",       label = "Shield" },
 illusion      = { id = "illusion",      enumName = "DOTA_RUNE_ILLUSION",     label = "Illusion" },
 invisibility  = { id = "invisibility",  enumName = "DOTA_RUNE_INVISIBILITY", label = "Invisibility" },
}

CommonGifts.playerState = {}
local nextPanicToken = 0
local function clearGolems(st)
 if not st or not st.golems then return 0 end
 local removed = 0
 for _, g in ipairs(st.golems) do
  if g and (not g.IsNull or not g:IsNull()) then
   if UTIL_Remove then
    UTIL_Remove(g)
    removed = removed + 1
   elseif g.RemoveSelf then
    g:RemoveSelf()
    removed = removed + 1
   elseif g.ForceKill then
    g:ForceKill(false)
    removed = removed + 1
   end
  end
 end
 st.golems = {}
 return removed
end
local function clearPanicBuff(st, playerId)
 if not st or not st.panicBuff then return false end
 local pb = st.panicBuff
 pb.shield = 0
 st.panicBuff = nil
 local hero = pb.hero
 if hero and (not hero.IsNull or not hero:IsNull()) then
  if hero.SetContextThink then
   hero:SetContextThink("wc_panic_attack_end", nil, 0)
  end
  if pb.origMs ~= nil and hero.SetBaseMoveSpeed then
   hero:SetBaseMoveSpeed(pb.origMs)
  end
 end
 Trace.log("combat", 2, "PANIC_ATTACK_END", "player=" .. tostring(playerId))
 return true
end
function CommonGifts.reset()
 for id, st in pairs(CommonGifts.playerState) do
  clearGolems(st)
  clearPanicBuff(st, id)
 end
 CommonGifts.playerState = {}
end
function CommonGifts.ensure(playerId)
 local st = CommonGifts.playerState[playerId]
 if not st then
  st = { active = {}, golems = {}, amp = 0, runeStash = {} }
  CommonGifts.playerState[playerId] = st
 elseif not st.runeStash then
  st.runeStash = {}
 end
 return st
end

function CommonGifts.countActive(playerId)
 local st = CommonGifts.playerState[playerId]
 if not st then return 0 end
 local n = 0
 for _, on in pairs(st.active) do if on then n = n + 1 end end
 return n
end

-- R6 Draft Rule: in game mode, max 3 total gifts (personal + common) and max 2 personal gifts.
function CommonGifts.canAcquire(playerId, giftId, personalCount, modeName)
 if not CommonGifts.BY_ID[giftId] then return false, "unknown_common_gift" end
 local st = CommonGifts.ensure(playerId)
 if st.active[giftId] then return false, "already_owned" end
 if modeName == "test" then return true, nil end
 local total = (personalCount or 0) + CommonGifts.countActive(playerId)
 if total >= 3 then return false, "max_3_total_gifts" end
 return true, nil
end

function CommonGifts.canAcquirePersonal(playerId, personalCount, modeName)
 if modeName == "test" then return true, nil end
 if (personalCount or 0) >= 2 then return false, "max_2_personal_gifts" end
 local total = (personalCount or 0) + CommonGifts.countActive(playerId)
 if total >= 3 then return false, "max_3_total_gifts" end
 return true, nil
end

function CommonGifts.grant(playerId, giftId, personalCount, modeName)
 local ok, err = CommonGifts.canAcquire(playerId, giftId, personalCount, modeName)
 if not ok then return false, err end
 local st = CommonGifts.ensure(playerId)
 if giftId=="second_wind" then st.nextFree=(GameRules and GameRules:GetGameTime() or 0)+CommonGifts.BY_ID.second_wind.interval end
 st.active[giftId] = true
 if giftId=="roomy_backpack" then
  local okS, Snowflakes = pcall(require, "winter.snowflakes")
  local hero = okS and Snowflakes and Snowflakes.playerHeroes and Snowflakes.playerHeroes[playerId]
  if hero and (not hero.IsNull or not hero:IsNull()) and Snowflakes.applyToHero then
   pcall(Snowflakes.applyToHero, playerId, hero)
  end
 end
 Trace.log("combat", 1, "COMMON_GIFT_GRANT", "player=" .. tostring(playerId), giftId)
 return true, nil
end

function CommonGifts.revoke(playerId, giftId)
 local st = CommonGifts.ensure(playerId)
 st.active[giftId] = nil
 if giftId=="guardian_golem" then clearGolems(st) end
 if giftId=="flawless" then st.amp=0 end
 if giftId=="panic_attack" then clearPanicBuff(st, playerId); st.panicCooldownUntil=nil end
 if giftId=="rune_stash" then st.runeStash={}; st.activeRune=nil end
 if giftId=="heritage" then st.heritageCharges=nil end
 if giftId=="roomy_backpack" then
  local okS, Snowflakes = pcall(require, "winter.snowflakes")
  local hero = okS and Snowflakes and Snowflakes.playerHeroes and Snowflakes.playerHeroes[playerId]
  if hero and (not hero.IsNull or not hero:IsNull()) and Snowflakes.applyToHero then
   pcall(Snowflakes.applyToHero, playerId, hero)
  end
 end
 return true
end

function CommonGifts.has(playerId, giftId)
 local st = CommonGifts.playerState[playerId]
 return st ~= nil and st.active[giftId] == true
end

function CommonGifts.listActive(playerId)
 local st = CommonGifts.playerState[playerId]
 local out = {}
 if not st then return out end
 for _, g in ipairs(CommonGifts.CATALOG) do
  if st.active[g.id] then out[#out + 1] = g.id end
 end
 return out
end

local function stats(id)
 return require("winter.snowflakes").aggregateStats(id).stats
end
function CommonGifts.spent(id,cost,t)
 local st=CommonGifts.playerState[id]
 if not st or not st.active.second_wind or cost<=0 or t<st.nextFree then return false end
 st.nextFree=t+CommonGifts.BY_ID.second_wind.interval+(stats(id).second_wind_interval or 0)
 return true
end
local function summon(team)
 for id,h in pairs(team) do
  if CommonGifts.has(id,"guardian_golem") and h.IsNull and not h:IsNull() then
   local st=CommonGifts.ensure(id)
   local cfg=CommonGifts.BY_ID.guardian_golem
   local bonus=stats(id)
   local g=CreateUnitByName("npc_dota_warlock_golem_2",h:GetAbsOrigin(),true,h,h,h:GetTeamNumber())
   if g and not g:IsNull() then
    g.wcGuardianGolem=true
    g:SetControllableByPlayer(id,true)
    g:SetBaseMaxHealth(cfg.hp+(bonus.guardian_golem_hp or 0))
    g:SetMaxHealth(cfg.hp+(bonus.guardian_golem_hp or 0))
    g:SetHealth(cfg.hp+(bonus.guardian_golem_hp or 0))
    g:SetBaseHealthRegen(cfg.regen)
    g:SetPhysicalArmorBaseValue(cfg.armor+(bonus.guardian_golem_armor or 0))
    g:SetBaseDamageMin(cfg.damage+(bonus.guardian_golem_damage or 0))
    g:SetBaseDamageMax(cfg.damage+(bonus.guardian_golem_damage or 0))
    g:AddNewModifier(h,nil,"modifier_kill",{duration=cfg.duration})
    for i=#st.golems,1,-1 do if st.golems[i]:IsNull() then table.remove(st.golems,i) end end
    table.insert(st.golems,g)
   end
  end
 end
end
function CommonGifts.onFightStart(team)
 for _,st in pairs(CommonGifts.playerState) do st.died=false end
 summon(team or {})
end
function CommonGifts.onDeath(team,id)
 CommonGifts.ensure(id).died=true
 summon(team)
end
function CommonGifts.grantHeritageCharge(pid, count)
 if not CommonGifts.has(pid, "heritage") then
  return false, "no_heritage"
 end
 local st = CommonGifts.ensure(pid)
 local add = math.max(1, math.floor(tonumber(count) or 1))
 st.heritageCharges = (st.heritageCharges or 0) + add
 Trace.log("combat", 2, "HERITAGE_CHARGE_GRANT", "player=" .. tostring(pid), "charges=" .. tostring(st.heritageCharges))
 return true, st.heritageCharges
end

function CommonGifts.getHeritageCharges(pid)
 local st = CommonGifts.playerState[pid]
 return st and st.heritageCharges or 0
end

function CommonGifts.upgradeHeritageSnowflake(pid, itemSlot, opts)
 if not CommonGifts.has(pid, "heritage") then
  return { upgraded = false, reason = "no_heritage" }
 end
 local st = CommonGifts.ensure(pid)
 local requireCharge = not (opts and opts.ignoreCharge == true) and ((opts and opts.requireCharge == true) or st.heritageCharges ~= nil)
 if requireCharge and (st.heritageCharges or 0) <= 0 then
  return { upgraded = false, reason = "no_heritage_charges", chargesLeft = 0 }
 end
 local Snowflakes = require("winter.snowflakes")
 local inv = Snowflakes.playerItems[pid]
 if not inv or not next(inv) then
  return { upgraded = false, reason = "no_items" }
 end
 local Data = Snowflakes.Data
 local sortedUids = {}
 for uid in pairs(inv) do sortedUids[#sortedUids + 1] = uid end
 table.sort(sortedUids, function(a, b)
  local na = tonumber(tostring(a):match("^it_(%d+)$"))
  local nb = tonumber(tostring(b):match("^it_(%d+)$"))
  if na and nb then return na < nb end
  return tostring(a) < tostring(b)
 end)

 local chosenItem = nil
 local lowestTier = math.huge
 local function findLowestUpgradeable(item)
  local bestTier = nil
  for _, sock in ipairs(item and item.sockets or {}) do
   if sock.kind == "snowflake" and sock.flakeId and not Snowflakes.isExcludedInR7(sock.flakeId) then
    local rar = Data.RARITY_BY_ID[sock.rarity or "common"]
    if rar and rar.tier < #Data.RARITIES then
     if not bestTier or rar.tier < bestTier then bestTier = rar.tier end
    end
   end
  end
  return bestTier
 end

 if itemSlot ~= nil then
  chosenItem = inv[itemSlot]
  if not chosenItem and type(itemSlot) == "number" then
   local uid = sortedUids[itemSlot]
   chosenItem = uid and inv[uid] or nil
  end
  if not chosenItem then
   return { upgraded = false, reason = "invalid_slot" }
  end
  lowestTier = findLowestUpgradeable(chosenItem)
  if not lowestTier then
   return { upgraded = false, reason = "no_upgradeable_snowflake" }
  end
 else
  for _, uid in ipairs(sortedUids) do
   local item = inv[uid]
   local tier = findLowestUpgradeable(item)
   if tier and tier < lowestTier then
    lowestTier = tier
    chosenItem = item
   end
  end
  if not chosenItem then
   return { upgraded = false, reason = "no_upgradeable_snowflake" }
  end
 end

 local upgrades = {}
 local summaryFrom, summaryTo = nil, nil
 local summaryTier = math.huge
 -- KB §14.1: upgrade all upgradeable snowflakes on the chosen item by +1 rarity;
 -- IV (legendary) stays unchanged and attached defects / standalone negatives persist.
 for idx, sock in ipairs(chosenItem.sockets or {}) do
  if sock.kind == "snowflake" and sock.flakeId and not Snowflakes.isExcludedInR7(sock.flakeId) then
   local rar = Data.RARITY_BY_ID[sock.rarity or "common"]
   if rar and rar.tier < #Data.RARITIES then
    local nextRar = Data.RARITIES[rar.tier + 1]
    local def = Snowflakes.getById(sock.flakeId)
    local fromId = rar.id
    sock.rarity = nextRar.id
    if def then
     sock.value = Snowflakes.computeValue(def, nextRar.id)
     sock.secondary = def.secondary and def.secondary[nextRar.tier] or nil
    end
    upgrades[#upgrades + 1] = { socketIndex = idx, flakeId = sock.flakeId, from = fromId, to = nextRar.id }
    if rar.tier < summaryTier then
     summaryTier = rar.tier
     summaryFrom = fromId
     summaryTo = nextRar.id
    end
   end
  end
 end

 if #upgrades == 0 then
  return { upgraded = false, reason = "no_upgradeable_snowflake" }
 end
 if requireCharge then
  st.heritageCharges = math.max(0, (st.heritageCharges or 0) - 1)
 end
 local hero = (opts and opts.hero) or (Snowflakes.playerHeroes and Snowflakes.playerHeroes[pid])
 if hero and (not hero.IsNull or not hero:IsNull()) and Snowflakes.applyToHero then
  pcall(Snowflakes.applyToHero, pid, hero)
 end
 Trace.log("combat", 1, "HERITAGE_UPGRADE", "player=" .. tostring(pid), "item=" .. tostring(chosenItem.uid), tostring(summaryFrom) .. "->" .. tostring(summaryTo), "count=" .. #upgrades, "chargesLeft=" .. tostring(st.heritageCharges))
 return {
  upgraded = true,
  item = chosenItem,
  from = summaryFrom,
  to = summaryTo,
  upgrades = upgrades,
  count = #upgrades,
  chargesLeft = st.heritageCharges,
 }
end

function CommonGifts.onHeroDamaged(pid, hero, now)
 if not CommonGifts.has(pid, "panic_attack") then
  return false, "no_panic_attack"
 end
 if not hero or (hero.IsNull and hero:IsNull()) then
  return false, "no_hero"
 end
 local st = CommonGifts.ensure(pid)
 now = tonumber(now) or (GameRules and GameRules:GetGameTime() or 0)
 if st.panicBuff and now >= st.panicBuff.expiresAt then
  clearPanicBuff(st, pid)
 end
 if st.panicCooldownUntil and now < st.panicCooldownUntil then
  return false, "cooldown"
 end
 local hpPct = 100
 if hero.GetHealthPercent then
  hpPct = hero:GetHealthPercent()
 elseif hero.GetHealth and hero.GetMaxHealth and hero:GetMaxHealth() > 0 then
  hpPct = hero:GetHealth() / hero:GetMaxHealth() * 100
 end
 if hpPct > CommonGifts.CFG.panicTriggerPct then
  return false, "hp_above_threshold"
 end

 local bonus = stats(pid)
 local cd = math.max(1.0, CommonGifts.CFG.panicCooldown + (bonus.panic_attack_cd or 0))
 local isBlue = hero.HasModifier and hero:HasModifier("modifier_wc_blue")
 local maxHp = hero.GetMaxHealth and hero:GetMaxHealth() or 0
 local healAmt = isBlue and 0 or math.floor(maxHp * (CommonGifts.CFG.panicHealPct / 100) + 0.5)
 local shieldAmt = math.floor(maxHp * (CommonGifts.CFG.panicShieldPct / 100) + 0.5)
 if healAmt > 0 and not isBlue then
  if hero.Heal then
   hero:Heal(healAmt, nil)
  elseif hero.SetHealth and hero.GetHealth and maxHp > 0 then
   hero:SetHealth(math.min(maxHp, hero:GetHealth() + healAmt))
  end
 end

 local prevOrigMs = nil
 if st.panicBuff then
  prevOrigMs = st.panicBuff.origMs
  clearPanicBuff(st, pid)
 end
 local origMs = nil
 if hero.GetBaseMoveSpeed and hero.SetBaseMoveSpeed then
  origMs = (prevOrigMs ~= nil) and prevOrigMs or hero:GetBaseMoveSpeed()
  local boostedMs = math.floor(origMs * (1 + CommonGifts.CFG.panicMsBonusPct / 100) + 0.5)
  hero:SetBaseMoveSpeed(boostedMs)
 end

 nextPanicToken = nextPanicToken + 1
 local token = nextPanicToken
 local dur = CommonGifts.CFG.panicDuration
 local buff = {
  token = token,
  startedAt = now,
  expiresAt = now + dur,
  heal = healAmt,
  shield = shieldAmt,
  maxShield = shieldAmt,
  msBonusPct = CommonGifts.CFG.panicMsBonusPct,
  origMs = origMs,
  hero = hero,
 }
 st.panicBuff = buff
 st.panicCooldownUntil = now + cd

 if origMs ~= nil and hero.SetContextThink then
  hero:SetContextThink("wc_panic_attack_end", function()
   local cur = CommonGifts.playerState[pid]
   if cur and cur.panicBuff and cur.panicBuff.token == token then
    clearPanicBuff(cur, pid)
   end
   return nil
  end, dur)
 end

 Trace.log("combat", 1, "PANIC_ATTACK", "player=" .. tostring(pid), "hpPct=" .. tostring(hpPct), "heal=" .. tostring(healAmt), "shield=" .. tostring(shieldAmt), "cd=" .. tostring(cd))
 return true, buff
end

function CommonGifts.GetPanicShieldRemaining(pid, now)
 local st = CommonGifts.playerState[pid]
 if not st or not st.panicBuff then return 0 end
 now = tonumber(now) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime() or 0)
 if now >= st.panicBuff.expiresAt then
  clearPanicBuff(st, pid)
  return 0
 end
 return math.max(0, tonumber(st.panicBuff.shield) or 0)
end

-- Absorbs incoming damage up to active panic_attack shield without ending the MS / kill-heal buff early.
-- Returns (remainingDamage, absorbed). Designed to be called from SetDamageFilter.
function CommonGifts.absorbPanicShield(pid, damage, now)
 local dmg = tonumber(damage) or 0
 if dmg ~= dmg or dmg <= 0 or dmg == math.huge then
  return dmg, 0
 end
 local rem = CommonGifts.GetPanicShieldRemaining(pid, now)
 if rem <= 0 then
  return dmg, 0
 end
 local st = CommonGifts.playerState[pid]
 local absorbed = math.min(rem, dmg)
 st.panicBuff.shield = math.max(0, rem - absorbed)
 local outDmg = math.max(0, dmg - absorbed)
 Trace.log("combat", 2, "PANIC_SHIELD_ABSORB", "player=" .. tostring(pid), "absorbed=" .. tostring(absorbed), "left=" .. tostring(st.panicBuff.shield))
 return outDmg, absorbed
end

function CommonGifts.onHeroKill(pid, hero, now)
 if not CommonGifts.has(pid, "panic_attack") then
  return false, "no_panic_attack"
 end
 if not hero or (hero.IsNull and hero:IsNull()) then
  return false, "no_hero"
 end
 local st = CommonGifts.ensure(pid)
 now = tonumber(now) or (GameRules and GameRules:GetGameTime() or 0)
 if st.panicBuff and now >= st.panicBuff.expiresAt then
  clearPanicBuff(st, pid)
 end
 if not st.panicBuff then
  return false, "panic_not_active"
 end
 local bonusPct = require("winter.snowflakes").getStat(pid, "panic_attack_heal")
 local basePct = CommonGifts.BY_ID.panic_attack.healPct or 2
 local totalPct = math.max(0, basePct + bonusPct)
 local isBlue = hero.HasModifier and hero:HasModifier("modifier_wc_blue")
 local maxHp = hero.GetMaxHealth and hero:GetMaxHealth() or 0
 local healAmt = isBlue and 0 or math.floor(maxHp * (totalPct / 100) + 0.5)
 if healAmt > 0 and not isBlue then
  if hero.Heal then
   hero:Heal(healAmt, nil)
  elseif hero.SetHealth and hero.GetHealth and maxHp > 0 then
   hero:SetHealth(math.min(maxHp, hero:GetHealth() + healAmt))
  end
 end
 Trace.log("combat", 2, "PANIC_ATTACK_KILL_HEAL", "player=" .. tostring(pid), "pct=" .. tostring(totalPct), "heal=" .. tostring(healAmt))
 return true, healAmt, totalPct
end

function CommonGifts.serializePlayer(pid, now)
 local st = CommonGifts.playerState[pid]
 now = tonumber(now) or (GameRules and GameRules:GetGameTime() or 0)
 local active = {}
 local items = {}
 if st then
  for _, g in ipairs(CommonGifts.CATALOG) do
   if st.active[g.id] then
    active[#active + 1] = g.id
    local cdRem = 0
    local charges = nil
    local stacks = nil
    if g.id == "panic_attack" then
     cdRem = st.panicCooldownUntil and math.max(0, st.panicCooldownUntil - now) or 0
    elseif g.id == "second_wind" then
     cdRem = st.nextFree and math.max(0, st.nextFree - now) or 0
    elseif g.id == "heritage" then
     charges = st.heritageCharges
    elseif g.id == "flawless" then
     stacks = st.amp or 0
    elseif g.id == "rune_stash" then
     charges = st.runeStash and #st.runeStash or 0
    elseif g.id == "guardian_golem" then
     local alive = 0
     for _, u in ipairs(st.golems or {}) do
      if u and (not u.IsNull or not u:IsNull()) then alive = alive + 1 end
     end
     charges = alive
    end
    items[#items + 1] = {
     id = g.id,
     index = g.index,
     title = g.title,
     summary = g.summary,
     cooldownRemaining = math.floor(cdRem * 10 + 0.5) / 10,
     charges = charges,
     stacks = stacks,
     activeBuff = (g.id == "panic_attack" and st.panicBuff ~= nil and now < st.panicBuff.expiresAt) or false,
     shieldRemaining = (g.id == "panic_attack") and CommonGifts.GetPanicShieldRemaining(pid, now) or nil,
    }
   end
  end
 end
 local runeStash = {}
 if st and st.runeStash then
  for _, r in ipairs(st.runeStash) do
   runeStash[#runeStash + 1] = { kind = r.kind, enumName = r.enumName, label = r.label }
  end
 end
 local activeRune = nil
 if st and st.activeRune then
  activeRune = {
   kind = st.activeRune.kind,
   enumName = st.activeRune.enumName,
   label = st.activeRune.label,
   healed = st.activeRune.healed or 0,
   manaRestored = st.activeRune.manaRestored or 0,
   modifierUnverified = st.activeRune.modifierUnverified and true or false,
  }
 end
 return {
  active = active,
  items = items,
  runeStash = runeStash,
  activeRune = activeRune,
  heritageCharges = CommonGifts.getHeritageCharges(pid),
 }
end

function CommonGifts.storeRune(pid, runeKind)
 if not CommonGifts.has(pid, "rune_stash") then
  return false, "no_rune_stash"
 end
 local st = CommonGifts.ensure(pid)
 st.runeStash = st.runeStash or {}
 if #st.runeStash >= CommonGifts.CFG.maxStoredRunes then
  return false, "stash_full"
 end
 local def = nil
 if runeKind == nil then
  local keys = {}
  for k in pairs(CommonGifts.RUNE_KINDS) do keys[#keys + 1] = k end
  table.sort(keys)
  local rng = require("winter.rng").stream("combat")
  def = CommonGifts.RUNE_KINDS[rng:pick(keys)]
 elseif type(runeKind) == "string" then
  def = CommonGifts.RUNE_KINDS[runeKind]
 elseif type(runeKind) == "number" then
  for _, candidate in pairs(CommonGifts.RUNE_KINDS) do
   if rawget(_G, candidate.enumName) == runeKind then def = candidate break end
  end
 end
 if not def then
  return false, "unknown_rune"
 end
 local entry = { kind = def.id, enumName = def.enumName, label = def.label }
 st.runeStash[#st.runeStash + 1] = entry
 Trace.log("combat", 1, "RUNE_STASH_STORE", "player=" .. tostring(pid), def.id, "count=" .. #st.runeStash)
 return true, entry
end

function CommonGifts.consumeRune(pid, hero)
 if not CommonGifts.has(pid, "rune_stash") then
  return false, "no_rune_stash"
 end
 local st = CommonGifts.ensure(pid)
 if not st.runeStash or #st.runeStash == 0 then
  return false, "empty_stash"
 end
 if not hero or (hero.IsNull and hero:IsNull()) then
  return false, "no_hero"
 end
 local entry = table.remove(st.runeStash, 1)
 local effect = { kind = entry.kind, enumName = entry.enumName, label = entry.label, healed = 0, manaRestored = 0, modifierUnverified = true }
 -- Zero unlinked/unverified Valve rune modifiers; apply safe direct restores where unambiguous.
 if entry.kind == "regeneration" then
  local isBlue = hero.HasModifier and hero:HasModifier("modifier_wc_blue")
  if not isBlue and hero.GetMaxHealth and hero.GetHealth then
   local missHp = math.max(0, hero:GetMaxHealth() - hero:GetHealth())
   if missHp > 0 then
    if hero.Heal then hero:Heal(missHp, nil) elseif hero.SetHealth then hero:SetHealth(hero:GetMaxHealth()) end
    effect.healed = missHp
   end
  end
  if hero.GetMaxMana and hero.GetMana then
   local missMp = math.max(0, hero:GetMaxMana() - hero:GetMana())
   if missMp > 0 then
    if hero.GiveMana then hero:GiveMana(missMp) elseif hero.SetMana then hero:SetMana(hero:GetMaxMana()) end
    effect.manaRestored = missMp
   end
  end
  effect.modifierUnverified = false
 elseif entry.kind == "arcane" then
  if hero.GetMaxMana and hero.GetMana then
   local gain = math.floor(hero:GetMaxMana() * 0.40 + 0.5)
   local nextMp = math.min(hero:GetMaxMana(), hero:GetMana() + gain)
   local actualGain = math.max(0, nextMp - hero:GetMana())
   effect.manaRestored = actualGain
   if actualGain > 0 then
    if hero.GiveMana then hero:GiveMana(actualGain) elseif hero.SetMana then hero:SetMana(nextMp) end
   end
  end
 end
 st.activeRune = effect
 Trace.log("combat", 1, "RUNE_STASH_CONSUME", "player=" .. tostring(pid), entry.kind, "left=" .. #st.runeStash)
 return true, entry.kind, effect
end

function CommonGifts.getExtraBackpackSlots(pid)
 if CommonGifts.has(pid, "roomy_backpack") then
  return math.max(0, math.min(3, math.floor(tonumber(CommonGifts.CFG.extraBackpackSlots) or 0)))
 end
 return 0
end

function CommonGifts.clearCombatEffects()
 for id, st in pairs(CommonGifts.playerState) do
  clearGolems(st)
  clearPanicBuff(st, id)
 end
end

function CommonGifts.onFightEnd(team)
 for id in pairs(team or {}) do
  local st = CommonGifts.ensure(id)
  if st.active.flawless and not st.died then st.amp = st.amp + CommonGifts.BY_ID.flawless.amp + (stats(id).flawless_amp or 0) end
 end
 CommonGifts.clearCombatEffects()
end
return CommonGifts
