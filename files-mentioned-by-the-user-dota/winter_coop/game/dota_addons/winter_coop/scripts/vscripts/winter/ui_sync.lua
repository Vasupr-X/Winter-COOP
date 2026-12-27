-- Server-side UI synchronization & hardened C2S event router for Playtest Package 4.
-- Strictly conforms to frozen winter/ui_contract.lua (NET_TABLES, NET_KEYS, EVENTS_C2S, EVENTS_S2C, LIMITS).
local C = require("winter.ui_contract")

local UISync = {}
UISync.deps = nil
UISync._regManager = nil
UISync.lastActionAt = {}
UISync.lastReconcileAt = {}
UISync._tickSnowCache = nil
UISync._tickReconciled = nil
UISync.lastSigs = { run = nil, hud = {}, shop = {} }

local function sortItemUids(uids)
 table.sort(uids, function(a, b)
  local na = tonumber(tostring(a):match("^it_(%d+)$"))
  local nb = tonumber(tostring(b):match("^it_(%d+)$"))
  if na and nb then return na < nb end
  return tostring(a) < tostring(b)
 end)
end

-- Deterministic canonical signature serializer to eliminate per-tick NetTable spam.
local function stableSig(v, seen)
 local t = type(v)
 if t == "nil" then return "nil" end
 if t == "boolean" then return v and "true" or "false" end
 if t == "number" then
  if v ~= v then return "nan" end
  if math.floor(v) == v then return string.format("%d", v) end
  return string.format("%.4f", v)
 end
 if t == "string" then return string.format("%q", v) end
 if t ~= "table" then return "<" .. t .. ">" end
 seen = seen or {}
 if seen[v] then return "<cycle>" end
 seen[v] = true
 local keys = {}
 for k in pairs(v) do
  local kt = type(k)
  if kt == "string" or kt == "number" or kt == "boolean" then
   keys[#keys + 1] = k
  end
 end
 table.sort(keys, function(a, b)
  local ta, tb = type(a), type(b)
  if ta ~= tb then return ta < tb end
  if ta == "number" then return a < b end
  return tostring(a) < tostring(b)
 end)
 local parts = {}
 for i = 1, #keys do
  local k = keys[i]
  parts[i] = tostring(k) .. "=" .. stableSig(v[k], seen)
 end
 seen[v] = nil
 return "{" .. table.concat(parts, ",") .. "}"
end

local function isGamePaused()
 return (GameRules and GameRules.IsGamePaused and GameRules:IsGamePaused()) == true
end

local function getGameTime()
 return (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
end

local function isTestMode(deps)
 return (deps and deps.Mode and deps.Mode.isTest and deps.Mode.isTest()) == true
end

local function isUniversalShop(deps)
 local mode = deps and deps.Mode
 if not mode then return false end
 if type(mode.cfg) == "function" then
  local ok, cfg = pcall(mode.cfg)
  if ok and type(cfg) == "table" and cfg.universalShop ~= nil then
   return cfg.universalShop == true
  end
 end
 return isTestMode(deps)
end

local function resolveHeartCost(Economy)
 local raw = Economy and Economy.CFG and Economy.CFG.heartCost
 if raw == nil then raw = C.LIMITS.HEART_COST end
 return math.max(0, math.floor(tonumber(raw) or C.LIMITS.HEART_COST))
end

local function resolveMaxHearts(Run, Economy)
 local raw = (Run and Run.config and Run.config.maxHearts) or (Economy and Economy.CFG and Economy.CFG.maxHearts) or C.LIMITS.MAX_HEARTS
 return math.max(1, math.floor(tonumber(raw) or C.LIMITS.MAX_HEARTS))
end

local function resolveRerollCost(Economy, act, rerolls, freeRerollsLeft)
 if Economy and type(Economy.computeRerollCost) == "function" then
  return math.max(0, math.floor(tonumber(Economy.computeRerollCost(act, rerolls, freeRerollsLeft)) or 0))
 end
 if freeRerollsLeft > 0 then return 0 end
 local baseTbl = Economy and Economy.CFG and Economy.CFG.rerollBaseByAct
 local B = (baseTbl and baseTbl[act]) or 100
 return math.max(0, math.floor(B + 30 * rerolls + 10 * rerolls * rerolls))
end

local function getHero(deps, pid)
 if not deps or not deps.team then return nil end
 local h = deps.team[pid]
 if not h or (h.IsNull and h:IsNull()) or (h.IsAlive and not h:IsAlive()) then
  return nil
 end
 return h
end

local function heroShortName(hero)
 if not hero or not hero.GetUnitName then return "" end
 return tostring(hero:GetUnitName()):gsub("^npc_dota_hero_", "")
end

local function heroHasItemByName(hero, targetName, startSlot, endSlot)
 if not hero or (hero.IsNull and hero:IsNull()) or type(hero.GetItemInSlot) ~= "function" then return false end
 for slot = (startSlot or 0), (endSlot or 14) do
  local okIt, it = pcall(hero.GetItemInSlot, hero, slot)
  if okIt and it and (not it.IsNull or not it:IsNull()) then
   local name = nil
   if it.GetAbilityName then
    local okN, v = pcall(it.GetAbilityName, it)
    if okN and type(v) == "string" then name = v end
   elseif it.GetName then
    local okN, v = pcall(it.GetName, it)
    if okN and type(v) == "string" then name = v end
   elseif type(it.name) == "string" then
    name = it.name
   end
   if name == targetName then return true end
  end
 end
 return false
end

-- Shop ownership parity (0..14 active + backpack + stash) for economy.lua anti-duplicate checks.
local function heroOwnsScepter(hero)
 if not hero or (hero.IsNull and hero:IsNull()) then return false end
 if hero.HasScepter then
  local ok, v = pcall(hero.HasScepter, hero)
  if ok and v == true then return true end
 end
 if hero.HasModifier then
  local ok1, v1 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter_consumed")
  if ok1 and v1 == true then return true end
  local ok2, v2 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter")
  if ok2 and v2 == true then return true end
 end
 if heroHasItemByName(hero, "item_ultimate_scepter", 0, 14) then return true end
 return false
end

local function heroOwnsShard(hero)
 if not hero or (hero.IsNull and hero:IsNull()) then return false end
 if hero.HasShard then
  local okS, vS = pcall(hero.HasShard, hero)
  if okS and vS == true then return true end
 end
 if hero.HasModifier then
  local ok, v = pcall(hero.HasModifier, hero, "modifier_item_aghanims_shard")
  if ok and v == true then return true end
 end
 if heroHasItemByName(hero, "item_aghanims_shard", 0, 14) then return true end
 return false
end

-- Active gameplay/HUD status only: Scepter requires active slots 0..5 or consumed/active buff;
-- Shard requires consumed buff (backpack 6..8 & stash 9..14 items are inactive in Dota 2).
local function heroHasActiveScepter(hero)
 if not hero or (hero.IsNull and hero:IsNull()) then return false end
 if hero.HasScepter then
  local ok, v = pcall(hero.HasScepter, hero)
  if ok and v == true then return true end
 end
 if hero.HasModifier then
  local ok1, v1 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter_consumed")
  if ok1 and v1 == true then return true end
  local ok2, v2 = pcall(hero.HasModifier, hero, "modifier_item_ultimate_scepter")
  if ok2 and v2 == true then return true end
 end
 if heroHasItemByName(hero, "item_ultimate_scepter", 0, 5) then return true end
 return false
end

local function heroHasActiveShard(hero)
 if not hero or (hero.IsNull and hero:IsNull()) then return false end
 if hero.HasShard then
  local okS, vS = pcall(hero.HasShard, hero)
  if okS and vS == true then return true end
 end
 if hero.HasModifier then
  local ok, v = pcall(hero.HasModifier, hero, "modifier_item_aghanims_shard")
  if ok and v == true then return true end
 end
 return false
end

UISync.heroHasScepter = heroOwnsScepter
UISync.heroHasShard = heroOwnsShard
UISync.heroHasActiveScepter = heroHasActiveScepter
UISync.heroHasActiveShard = heroHasActiveShard

local function buildHeroCtx(deps, pid, hero)
 local pGifts = {}
 local mod = deps and deps.Gifts and deps.Gifts.mods and deps.Gifts.mods[pid]
 if mod and mod.on then
  for i = 1, 4 do
   if mod.on[i] == 1 then pGifts[i] = true end
  end
 end
 local cGifts = {}
 local cState = deps and deps.CommonGifts and deps.CommonGifts.playerState and deps.CommonGifts.playerState[pid]
 if cState and cState.active then
  for k, v in pairs(cState.active) do
   if v then cGifts[k] = true end
  end
 end
 local ownsShard = heroOwnsShard(hero)
 local ownsScepter = heroOwnsScepter(hero)
 return {
  hero = heroShortName(hero),
  ownsShard = ownsShard,
  ownsScepter = ownsScepter,
  personalGifts = pGifts,
  commonGifts = cGifts,
  heroEntity = hero,
 }
end

local function collectOwnedRecipes(deps, hero)
 local ownedRecipes = {}
 local components = deps and deps.Economy and deps.Economy.COMPONENTS
 if not hero or type(hero.GetItemInSlot) ~= "function" or type(components) ~= "table" then
  return ownedRecipes
 end
 local compById = {}
 for _, comp in ipairs(components) do
  compById[comp.id] = comp
 end
 for slot = 0, 14 do
  local it = hero:GetItemInSlot(slot)
  if it and (not it.IsNull or not it:IsNull()) then
   local name = (it.GetAbilityName and it:GetAbilityName()) or (it.GetName and it:GetName()) or it.name
   local comp = name and compById[name]
   if comp and comp.recipes then
    for _, rName in ipairs(comp.recipes) do
     ownedRecipes[rName] = true
    end
   end
  end
 end
 return ownedRecipes
end

local function sendFeedback(pid, category, ok, reason, message)
 local payload = {
  category = tostring(category or "ui"),
  ok = ok and 1 or 0,
  reason = tostring(reason or ""),
  message = tostring(message or ""),
 }
 if CustomGameEventManager and CustomGameEventManager.Send_ServerToPlayer and PlayerResource and PlayerResource.GetPlayer then
  local player = PlayerResource:GetPlayer(pid)
  if player then
   CustomGameEventManager:Send_ServerToPlayer(player, C.EVENTS_S2C.FEEDBACK, payload)
  end
 end
 return ok == true, payload
end

local function serializeSocket(sock)
 if not sock then return nil end
 local out = {
  kind = tostring(sock.kind or ""),
  flakeId = tostring(sock.flakeId or sock.negativeId or ""),
  rarity = tostring(sock.rarity or ""),
  label = tostring(sock.label or ""),
  value = tonumber(sock.value) or 0,
  statKey = tostring(sock.statKey or sock.stat or ""),
 }
 if sock.secondary ~= nil then out.secondary = tonumber(sock.secondary) or 0 end
 if sock.defect then
  out.defect = {
   id = tostring(sock.defect.id or ""),
   label = tostring(sock.defect.label or ""),
   stat = tostring(sock.defect.stat or ""),
   value = tonumber(sock.defect.value) or 0,
  }
 end
 return out
end

local function serializeItemsList(snowMod, pid, hero)
 if not snowMod then return {} end
 if type(snowMod.serializePlayer) == "function" then
  local okS, res = pcall(snowMod.serializePlayer, pid, hero)
  if okS and type(res) == "table" and type(res.items) == "table" then
   return res.items
  end
 end
 local inv = snowMod.playerItems and snowMod.playerItems[pid] or {}
 local uids = {}
 for uid in pairs(inv) do uids[#uids + 1] = uid end
 sortItemUids(uids)
 local out = {}
 for i = 1, #uids do
  local rec = inv[uids[i]]
  if rec then
   local sockets = {}
   for sIdx, sock in ipairs(rec.sockets or {}) do
    sockets[sIdx] = serializeSocket(sock)
   end
   out[#out + 1] = {
    uid = tostring(rec.uid or uids[i]),
    itemName = tostring(rec.itemName or ""),
    passiveAmpPct = tonumber(rec.passiveAmpPct) or 0,
    socketCount = #sockets,
    sockets = sockets,
   }
  end
 end
 return out
end

local function serializeSnowflakes(snowMod, pid, hero)
 if not snowMod then return { aggregate = { snowflakeCount = 0, passiveAmpPct = 0, stats = {}, defects = {} }, items = {}, stash = {} } end
 if type(snowMod.serializePlayer) == "function" then
  local okS, res = pcall(snowMod.serializePlayer, pid, hero)
  if okS and type(res) == "table" then
   return res
  end
 end
 local totals = (type(snowMod.aggregateStats) == "function" and snowMod.aggregateStats(pid, hero)) or { stats = {}, defects = {}, passiveAmpPct = 0, snowflakeCount = 0 }
 return {
  aggregate = {
   snowflakeCount = tonumber(totals.snowflakeCount) or 0,
   passiveAmpPct = tonumber(totals.passiveAmpPct) or 0,
   stats = totals.stats or {},
   defects = totals.defects or {},
  },
  items = serializeItemsList(snowMod, pid, hero),
  stash = {},
 }
end

local function getCachedSnowflakes(snowMod, pid, hero)
 if UISync._tickSnowCache and UISync._tickSnowCache[pid] ~= nil then
  return UISync._tickSnowCache[pid]
 end
 local data = serializeSnowflakes(snowMod, pid, hero)
 if UISync._tickSnowCache then
  UISync._tickSnowCache[pid] = data
 end
 return data
end

local function serializeStash(snowMod, shop, pid)
 if snowMod and type(snowMod.getStash) == "function" then
  local okG, stash = pcall(snowMod.getStash, pid)
  if okG and type(stash) == "table" then
   return stash
  end
 end
 local out = {}
 if shop and type(shop.purchasedSnowflakes) == "table" then
  for i, entry in ipairs(shop.purchasedSnowflakes) do
   out[i] = {
    uid = tostring(entry.uid or ("shop_" .. i)),
    flakeId = tostring(entry.flakeId or ""),
    rarity = tostring(entry.rarity or ""),
    label = tostring(entry.label or ""),
   }
  end
 end
 return out
end

local function serializeCommonGifts(commonMod, pid)
 if not commonMod then return { active = {}, items = {}, runeStash = {}, heritageCharges = 0 } end
 if type(commonMod.serializePlayer) == "function" then
  local okS, res = pcall(commonMod.serializePlayer, pid)
  if okS and type(res) == "table" then
   return res
  end
 end
 local st = commonMod.playerState and commonMod.playerState[pid]
 if not st then return { active = {}, items = {}, runeStash = {}, heritageCharges = 0 } end
 local active = {}
 for k, v in pairs(st.active or {}) do
  if v then active[#active + 1] = tostring(k) end
 end
 table.sort(active)
 local runes = {}
 for i, r in ipairs(st.runeStash or {}) do
  runes[i] = {
   kind = tostring(r.kind or ""),
   label = tostring(r.label or ""),
  }
 end
 local hCharges = (type(commonMod.getHeritageCharges) == "function" and commonMod.getHeritageCharges(pid)) or 0
 return {
  active = active,
  items = {},
  runeStash = runes,
  heritageCharges = hCharges,
 }
end

local function pushNetTable(tableName, key, payload, slotKind, pid)
 if not CustomNetTables or type(CustomNetTables.SetTableValue) ~= "function" then
  return false
 end
 local sig = stableSig(payload)
 if slotKind == "run" then
  if UISync.lastSigs.run == sig then return false end
  UISync.lastSigs.run = sig
 else
  local bucket = UISync.lastSigs[slotKind]
  if bucket[pid] == sig then return false end
  bucket[pid] = sig
 end
 CustomNetTables:SetTableValue(tableName, key, payload)
 return true
end

local function ensureInitialShop(deps, pid, hero)
 local Economy = deps and deps.Economy
 if not Economy or not Economy.shops or type(Economy.generateShop) ~= "function" then
  return nil
 end
 if Economy.shops[pid] then
  return Economy.shops[pid]
 end
 local act = (deps.runState and deps.runState.act) or 1
 local okG, shopOrErr = pcall(
  Economy.generateShop,
  pid,
  act,
  buildHeroCtx(deps, pid, hero),
  collectOwnedRecipes(deps, hero),
  nil,
  hero,
  deps.NPCs and deps.NPCs.state
 )
 if not okG then
  print("[WC] WARN ui_sync ensureInitialShop player=" .. tostring(pid) .. " " .. tostring(shopOrErr))
  return nil
 end
 return Economy.shops[pid] or shopOrErr
end

local function checkGuard(pidRaw, eventKey, opts)
 opts = opts or {}
 local deps = UISync.deps
 if not deps then
  return false, nil, "not_initialized", "UI не инициализирован"
 end
 local pid = tonumber(pidRaw)
 if not pid or pid ~= pid or pid < 0 or math.floor(pid) ~= pid then
  return false, nil, "invalid_player", "Неверный PlayerID"
 end
 if isGamePaused() then
  return false, nil, "game_paused", "Игра на паузе"
 end
 local hero = opts.allowDead and (deps.team and deps.team[pid]) or getHero(deps, pid)
 if not hero or (hero.IsNull and hero:IsNull()) then
  return false, nil, "invalid_hero", "Герой недоступен"
 end
 local now = getGameTime()
 local rateKey = tostring(pid) .. ":" .. tostring(eventKey)
 local lastAt = UISync.lastActionAt[rateKey]
 if lastAt ~= nil and now >= lastAt and (now - lastAt) < C.LIMITS.ANTI_SPAM_SEC then
  return false, nil, "rate_limited", "Слишком частые нажатия"
 end
 UISync.lastActionAt[rateKey] = now

 local isTest = isTestMode(deps)
 if opts.requireRestOrTest then
  local phase = deps.runState and deps.runState.phase
  if phase ~= "rest" and not isTest then
   return false, nil, "wrong_phase", "Доступно только в передышке или тестовом режиме"
  end
 end
 if opts.ensureShop and deps.Economy and deps.Economy.shops then
  if not deps.Economy.shops[pid] and isUniversalShop(deps) then
   ensureInitialShop(deps, pid, hero)
  end
 end
 return true, hero, nil, nil
end

local function spendGold(hero, amount)
 local cost = math.max(0, math.floor(tonumber(amount) or 0))
 if cost <= 0 then return true end
 local reason = rawget(_G, "DOTA_ModifyGold_PurchaseItem") or rawget(_G, "DOTA_ModifyGold_Unspecified") or 0
 if hero.SpendGold then
  hero:SpendGold(cost, reason)
  return true
 elseif hero.ModifyGold then
  hero:ModifyGold(-cost, false, reason)
  return true
 end
 return false
end

function UISync.reset()
 UISync.deps = nil
 UISync.lastActionAt = {}
 UISync.lastReconcileAt = {}
 UISync._tickSnowCache = nil
 UISync._tickReconciled = nil
 UISync.lastSigs = { run = nil, hud = {}, shop = {} }
end

function UISync.syncRun()
 local deps = UISync.deps
 if not deps then return false end
 local s = deps.runState or {}
 local Run = deps.Run
 local Economy = deps.Economy
 local Prog = deps.Progression
 local NPCs = deps.NPCs
 local heartsByPlayer = {}
 for pid in pairs(deps.team or {}) do
  heartsByPlayer[C.playerKey(pid)] = (Run and Run.hearts and Run.hearts(s, pid)) or 3
 end
 local restNpcs = {}
 if NPCs and NPCs.state and type(NPCs.state.activeRestNpcs) == "table" then
  for i, name in ipairs(NPCs.state.activeRestNpcs) do
   restNpcs[i] = tostring(name)
  end
 end
 local curStage = (Prog and type(Prog.currentStage) == "function") and Prog.currentStage() or nil
 local payload = {
  phase = tostring(s.phase or "prepare"),
  round = tonumber(s.round) or 1,
  act = tonumber(s.act) or 1,
  stageIndex = tonumber(s.stageIndex) or 1,
  testMode = isTestMode(deps) and 1 or 0,
  stars = tonumber(s.lastStars) or 0,
  wipes = tonumber(s.wipes) or 0,
  maxWipes = (Run and Run.config and Run.config.maxWipes) or 2,
  heartsByPlayer = heartsByPlayer,
  maxHearts = resolveMaxHearts(Run, Economy),
  heartCost = resolveHeartCost(Economy),
  paused = isGamePaused() and 1 or 0,
  activeRestNpcs = restNpcs,
  stageId = curStage and tostring(curStage.encounterId or "") or "",
  stageKind = curStage and tostring(curStage.kind or "") or "",
 }
 return pushNetTable(C.NET_TABLES.RUN, C.NET_KEYS.RUN_STATE, payload, "run")
end

function UISync.syncPlayerHud(pid)
 local deps = UISync.deps
 if not deps then return false end
 pid = tonumber(pid)
 if pid == nil then return false end
 local hero = deps.team and deps.team[pid]
 if not hero or (hero.IsNull and hero:IsNull()) then return false end

 local base = (deps.Gifts and type(deps.Gifts.hudData) == "function") and deps.Gifts.hudData(pid) or nil
 if not base then
  local hp = math.floor(tonumber(hero.GetHealth and hero:GetHealth()) or 0)
  local maxHp = math.max(1, math.floor(tonumber(hero.GetMaxHealth and hero:GetMaxHealth()) or 1))
  local mp = math.floor(tonumber(hero.GetMana and hero:GetMana()) or 0)
  local maxMp = math.max(0, math.floor(tonumber(hero.GetMaxMana and hero:GetMaxMana()) or 0))
  base = {
   hero = {
    kind = heroShortName(hero),
    unitName = (hero.GetUnitName and hero:GetUnitName()) or "",
    level = math.floor(tonumber(hero.GetLevel and hero:GetLevel()) or 1),
    hp = hp,
    maxHp = maxHp,
    mana = mp,
    maxMana = maxMp,
    scepter = heroHasActiveScepter(hero) and 1 or 0,
    shard = heroHasActiveShard(hero) and 1 or 0,
    vitalMana = { active = 0, current = mp, max = maxMp, spellCost = 0, orbiting = 0, heroEntIndex = (hero.entindex and hero:entindex()) or -1, abilities = {} },
   },
   personalGifts = { limit = 4, maxAllowed = 2, flags = "0000", canToggle = 0, slots = {} },
   abilityState = { statusText = "", metrics = {} },
   voidLoan = nil,
  }
 end
 local heroInfo = base.hero
 if type(heroInfo) == "table" then
  local copy = {}
  for k, v in pairs(heroInfo) do copy[k] = v end
  copy.scepter = (heroInfo.scepter == 1 or heroHasActiveScepter(hero)) and 1 or 0
  copy.shard = (heroInfo.shard == 1 or heroHasActiveShard(hero)) and 1 or 0
  heroInfo = copy
 end
 local s = deps.runState or {}
 local Run = deps.Run
 local payload = {
  hero = heroInfo,
  personalGifts = base.personalGifts,
  abilityState = base.abilityState,
  voidLoan = base.voidLoan,
  gold = math.floor(tonumber(hero.GetGold and hero:GetGold()) or 0),
  hearts = (Run and Run.hearts and Run.hearts(s, pid)) or 3,
  maxHearts = resolveMaxHearts(Run, deps.Economy),
  snowflakes = getCachedSnowflakes(deps.Snowflakes, pid, hero),
  commonGifts = serializeCommonGifts(deps.CommonGifts, pid),
 }
 return pushNetTable(C.NET_TABLES.HUD, C.playerKey(pid), payload, "hud", pid)
end

function UISync.syncPlayerShop(pid, opts)
 local deps = UISync.deps
 if not deps then return false end
 pid = tonumber(pid)
 if pid == nil then return false end
 local hero = deps.team and deps.team[pid]
 if not hero or (hero.IsNull and hero:IsNull()) then return false end

 local s = deps.runState or {}
 local Run = deps.Run
 local Economy = deps.Economy
 if deps.Snowflakes and type(deps.Snowflakes.reconcileInventory) == "function" then
  local now = getGameTime()
  local forceRec = (opts and opts.forceReconcile == true)
  local snowLast = deps.Snowflakes.lastReconcileAt and deps.Snowflakes.lastReconcileAt[pid]
  local tickDone = UISync._tickReconciled and UISync._tickReconciled[pid]
  local uiLast = UISync.lastReconcileAt and UISync.lastReconcileAt[pid]
  local alreadyReconciled = (not forceRec) and (tickDone == true or (snowLast ~= nil and snowLast == now) or (uiLast ~= nil and uiLast == now))
  if not alreadyReconciled then
   UISync.lastReconcileAt[pid] = now
   if UISync._tickReconciled then UISync._tickReconciled[pid] = true end
   pcall(deps.Snowflakes.reconcileInventory, pid, hero)
  end
 end
 local isTest = isTestMode(deps)
 if Economy and Economy.shops and not Economy.shops[pid] and isUniversalShop(deps) then
  ensureInitialShop(deps, pid, hero)
 end
 local shop = Economy and Economy.shops and Economy.shops[pid] or nil

 local columns = {}
 local specials = {}
 if shop then
  for i, slot in ipairs(shop.columns or {}) do
   columns[i] = {
    index = i,
    slotIndex = i,
    itemId = tostring(slot.itemId or ""),
    itemName = tostring(slot.itemName or ""),
    baseCost = math.max(0, math.floor(tonumber(slot.baseCost) or 0)),
    price = math.max(0, math.floor(tonumber(slot.price) or 0)),
    varianceTag = tostring(slot.varianceTag or "normal"),
    socket = serializeSocket(slot.socket),
    socketTag = tostring(slot.socketTag or "empty"),
    locked = slot.locked and 1 or 0,
    purchased = slot.purchased and 1 or 0,
   }
  end
  for i, slot in ipairs(shop.specials or {}) do
   specials[i] = {
    index = i,
    slotIndex = i,
    kind = tostring(slot.kind or ""),
    flakeId = tostring(slot.flakeId or ""),
    itemName = tostring(slot.itemName or ""),
    rarity = tostring(slot.rarity or ""),
    ampPct = tonumber(slot.ampPct) or 0,
    label = tostring(slot.label or ""),
    price = math.max(0, math.floor(tonumber(slot.price) or 0)),
    locked = slot.locked and 1 or 0,
    purchased = slot.purchased and 1 or 0,
   }
  end
 end

 local act = shop and (tonumber(shop.act) or 1) or (tonumber(s.act) or 1)
 local rerolls = shop and math.max(0, math.floor(tonumber(shop.rerolls) or 0)) or 0
 local freeRerollsLeft = shop and math.max(0, math.floor(tonumber(shop.freeRerollsLeft) or 0)) or 0
 local rerollCost = resolveRerollCost(Economy, act, rerolls, freeRerollsLeft)
 local hasFavorFlag
 if deps.CommonGifts and type(deps.CommonGifts.has) == "function" then
  hasFavorFlag = deps.CommonGifts.has(pid, "merchants_favor") == true
 else
  hasFavorFlag = (shop and shop.hasFavor) == true
 end
 local hasFavor = hasFavorFlag and 1 or 0
 local canShop = (s.phase == "rest" or isTest) and 1 or 0
 local initialized = (shop ~= nil) and 1 or 0
 local cachedSnow = nil
 if deps.Snowflakes and UISync._tickSnowCache then
  cachedSnow = getCachedSnowflakes(deps.Snowflakes, pid, hero)
 end
 local stashOut
 if cachedSnow and type(cachedSnow.stash) == "table" and deps.Snowflakes and type(deps.Snowflakes.serializePlayer) == "function" then
  stashOut = cachedSnow.stash
 else
  stashOut = serializeStash(deps.Snowflakes, shop, pid)
 end
 local itemsOut
 if cachedSnow and type(cachedSnow.items) == "table" then
  itemsOut = cachedSnow.items
 else
  itemsOut = serializeItemsList(deps.Snowflakes, pid, hero)
 end
 local payload = {
  open = canShop,
  canTransact = canShop,
  initialized = initialized,
  hasShop = initialized,
  gold = math.floor(tonumber(hero.GetGold and hero:GetGold()) or 0),
  hearts = (Run and Run.hearts and Run.hearts(s, pid)) or 3,
  maxHearts = resolveMaxHearts(Run, Economy),
  heartCost = resolveHeartCost(Economy),
  act = act,
  rerolls = rerolls,
  freeRerollsLeft = freeRerollsLeft,
  rerollCost = rerollCost,
  discountPct = shop and tonumber(shop.discountPct) or 0,
  bhDiscountPct = shop and tonumber(shop.bhDiscountPct) or 0,
  hasFavor = hasFavor,
  extraSpecialSlots = shop and tonumber(shop.extraSpecialSlots) or 0,
  columns = columns,
  specials = specials,
  stash = stashOut,
  items = itemsOut,
 }
 return pushNetTable(C.NET_TABLES.SHOP, C.playerKey(pid), payload, "shop", pid)
end

function UISync.syncAll()
 local deps = UISync.deps
 if not deps then return false end
 local prevCache = UISync._tickSnowCache
 local prevRec = UISync._tickReconciled
 UISync._tickSnowCache = {}
 UISync._tickReconciled = {}
 local ok, changed = pcall(function()
  local ch = UISync.syncRun()
  local pids = {}
  for pid in pairs(deps.team or {}) do pids[#pids + 1] = pid end
  table.sort(pids, function(a, b) return (tonumber(a) or 0) < (tonumber(b) or 0) end)
  for _, pid in ipairs(pids) do
   if UISync.syncPlayerShop(pid) then ch = true end
   if UISync.syncPlayerHud(pid) then ch = true end
  end
  return ch
 end)
 UISync._tickSnowCache = prevCache
 UISync._tickReconciled = prevRec
 if not ok then error(changed, 0) end
 return changed
end

function UISync.handleShopPurchase(pid, ev)
 local okG, hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.SHOP_PURCHASE, { requireRestOrTest = true, ensureShop = true })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "shop", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local section = ev and ev.section
 if section ~= "columns" and section ~= "specials" then
  return sendFeedback(pid, "shop", false, "invalid_section", "Неверный раздел магазина")
 end
 local slotIndex = tonumber(ev and ev.slotIndex)
 if not slotIndex or slotIndex ~= slotIndex or math.floor(slotIndex) ~= slotIndex or slotIndex < 1 or slotIndex > C.LIMITS.MAX_SLOT_INDEX then
  return sendFeedback(pid, "shop", false, "invalid_slot", "Неверный слот магазина")
 end
 local targetItemUid = nil
 if ev and ev.targetItemUid ~= nil and ev.targetItemUid ~= "" then
  if type(ev.targetItemUid) ~= "string" then
   return sendFeedback(pid, "shop", false, "invalid_target_item", "Неверный предмет цели")
  end
  targetItemUid = ev.targetItemUid
 end
 local targetSocketIdx = nil
 if ev and ev.targetSocketIdx ~= nil then
  local sNum = tonumber(ev.targetSocketIdx)
  if not sNum or sNum ~= sNum or math.floor(sNum) ~= sNum or sNum < 1 then
   return sendFeedback(pid, "shop", false, "invalid_socket", "Неверный индекс сокета")
  end
  targetSocketIdx = sNum
 end
 local deps = UISync.deps
 if not deps.Economy or type(deps.Economy.purchaseShopSlot) ~= "function" then
  return sendFeedback(pid, "shop", false, "shop_unavailable", "Магазин недоступен")
 end
 local res = deps.Economy.purchaseShopSlot(pid, slotIndex, hero, section, {
  snowMod = deps.Snowflakes,
  targetItemUid = targetItemUid,
  targetSocketIdx = targetSocketIdx,
 })
 if not res or not res.ok then
  local reason = res and res.reason or "purchase_failed"
  UISync.syncPlayerShop(pid)
  UISync.syncPlayerHud(pid)
  return sendFeedback(pid, "shop", false, reason, "Покупка не удалась: " .. tostring(reason))
 end
 UISync.syncPlayerShop(pid)
 UISync.syncPlayerHud(pid)
 return sendFeedback(pid, "shop", true, "purchased", "Покупка завершена")
end

function UISync.handleShopReroll(pid, _ev)
 local okG, hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.SHOP_REROLL, { requireRestOrTest = true, ensureShop = false })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "shop", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local deps = UISync.deps
 local Economy = deps.Economy
 if not Economy or type(Economy.rerollShop) ~= "function" then
  return sendFeedback(pid, "shop", false, "shop_unavailable", "Магазин недоступен")
 end
 local shop = Economy.shops and Economy.shops[pid]
 if not shop then
  local phase = deps.runState and deps.runState.phase
  if isUniversalShop(deps) or phase == "rest" then
   shop = ensureInitialShop(deps, pid, hero)
   if not shop then
    UISync.syncPlayerShop(pid)
    UISync.syncPlayerHud(pid)
    return sendFeedback(pid, "shop", false, "shop_not_ready", "Магазин не готов")
   end
   UISync.syncPlayerShop(pid)
   UISync.syncPlayerHud(pid)
   return sendFeedback(pid, "shop", true, "shop_initialized", "Магазин сформирован (0 золота)")
  end
  UISync.syncPlayerShop(pid)
  UISync.syncPlayerHud(pid)
  return sendFeedback(pid, "shop", false, "shop_not_ready", "Магазин ещё не готов")
 end
 local expectedCost = Economy.computeRerollCost(shop.act, shop.rerolls, shop.freeRerollsLeft)
 if expectedCost > 0 and not hero.SpendGold and not hero.ModifyGold then
  return sendFeedback(pid, "shop", false, "cannot_spend_gold", "Невозможно списать золото")
 end
 local gold = math.floor(tonumber(hero.GetGold and hero:GetGold()) or 0)
 local newShop, rErr, cost = Economy.rerollShop(pid, gold, buildHeroCtx(deps, pid, hero), collectOwnedRecipes(deps, hero), nil, hero)
 if not newShop then
  UISync.syncPlayerShop(pid)
  UISync.syncPlayerHud(pid)
  return sendFeedback(pid, "shop", false, rErr or "reroll_failed", "Обновление не удалось: " .. tostring(rErr))
 end
 if (cost or 0) > 0 then
  spendGold(hero, cost)
 end
 UISync.syncPlayerShop(pid)
 UISync.syncPlayerHud(pid)
 local msg = (cost or 0) == 0 and "Бесплатное обновление магазина" or ("Магазин обновлён за " .. tostring(cost) .. " золота")
 return sendFeedback(pid, "shop", true, "rerolled", msg)
end

function UISync.handleShopToggleLock(pid, ev)
 local okG, _hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.SHOP_TOGGLE_LOCK, { requireRestOrTest = true, ensureShop = true })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "shop", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local section = ev and ev.section
 if section ~= "columns" and section ~= "specials" then
  return sendFeedback(pid, "shop", false, "invalid_section", "Неверный раздел магазина")
 end
 local slotIndex = tonumber(ev and ev.slotIndex)
 if not slotIndex or slotIndex ~= slotIndex or math.floor(slotIndex) ~= slotIndex or slotIndex < 1 or slotIndex > C.LIMITS.MAX_SLOT_INDEX then
  return sendFeedback(pid, "shop", false, "invalid_slot", "Неверный слот магазина")
 end
 local deps = UISync.deps
 local shop = deps.Economy and deps.Economy.shops and deps.Economy.shops[pid]
 if not shop then
  return sendFeedback(pid, "shop", false, "no_shop", "Магазин не создан")
 end
 local list = (section == "specials") and shop.specials or shop.columns
 if not list or not list[slotIndex] then
  return sendFeedback(pid, "shop", false, "invalid_slot", "Неверный слот магазина")
 end
 local locked = deps.Economy.toggleLock(pid, section, slotIndex)
 UISync.syncPlayerShop(pid)
 return sendFeedback(pid, "shop", true, locked and "locked" or "unlocked", locked and "Слот закреплён" or "Слот откреплён")
end

function UISync.handleShopBuyHeart(pid, _ev)
 local okG, hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.SHOP_BUY_HEART, { requireRestOrTest = true, ensureShop = false })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "shop", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local deps = UISync.deps
 if not deps.Economy or type(deps.Economy.purchaseHeart) ~= "function" then
  return sendFeedback(pid, "shop", false, "shop_unavailable", "Покупка сердец недоступна")
 end
 local okBuy, res = deps.Economy.purchaseHeart(pid, hero, deps.runState, deps.Run)
 if not okBuy then
  UISync.syncRun()
  UISync.syncPlayerShop(pid)
  UISync.syncPlayerHud(pid)
  return sendFeedback(pid, "shop", false, tostring(res or "buy_heart_failed"), "Покупка сердца не удалась: " .. tostring(res))
 end
 UISync.syncRun()
 UISync.syncPlayerShop(pid)
 UISync.syncPlayerHud(pid)
 return sendFeedback(pid, "shop", true, "heart_bought", "Куплено сердце за " .. tostring(res.cost) .. " золота")
end

function UISync.handleSnowflakeSocket(pid, ev)
 local okG, hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.SNOWFLAKE_SOCKET, { requireRestOrTest = true, ensureShop = false })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "snowflake", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local stashUid = ev and ev.stashUid
 local targetItemUid = ev and ev.targetItemUid
 if type(stashUid) ~= "string" or stashUid == "" or type(targetItemUid) ~= "string" or targetItemUid == "" then
  return sendFeedback(pid, "snowflake", false, "invalid_params", "Укажите снежинку и предмет")
 end
 local snowMod = UISync.deps.Snowflakes
 if not snowMod or type(snowMod.socketFromStash) ~= "function" then
  return sendFeedback(pid, "snowflake", false, "stash_unavailable", "Склад снежинок недоступен")
 end
 local okS, info = snowMod.socketFromStash(pid, stashUid, targetItemUid, buildHeroCtx(UISync.deps, pid, hero))
 if type(okS) == "table" then
  info = okS.reason
  okS = okS.ok == true
 end
 if not okS then
  return sendFeedback(pid, "snowflake", false, tostring(info or "socket_failed"), "Не удалось вставить снежинку: " .. tostring(info))
 end
 if type(snowMod.applyToHero) == "function" then
  pcall(snowMod.applyToHero, pid, hero)
 end
 UISync.syncPlayerShop(pid)
 UISync.syncPlayerHud(pid)
 return sendFeedback(pid, "snowflake", true, "socketed", "Снежинка установлена")
end

function UISync.handleVoidLoanTake(pid, ev)
 local okG, _hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.VOID_LOAN_TAKE, { requireRestOrTest = true, ensureShop = false })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "loan", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local deps = UISync.deps
 local mod = deps.Gifts and deps.Gifts.mods and deps.Gifts.mods[pid]
 if not mod or mod.kind ~= "faceless_void" then
  return sendFeedback(pid, "loan", false, "not_faceless_void", "Кредит доступен только Faceless Void")
 end
 local amount = nil
 if ev and ev.amount ~= nil and ev.amount ~= "" then
  local num = tonumber(ev.amount)
  if not num or num ~= num then
   return sendFeedback(pid, "loan", false, "invalid_amount", "Некорректная сумма кредита")
  end
  amount = num
 end
 local roster = deps.Roster
 if not roster then
  local okR, loaded = pcall(require, "winter.roster")
  if okR then roster = loaded end
 end
 if not roster or type(roster.takeLoan) ~= "function" then
  return sendFeedback(pid, "loan", false, "loan_unavailable", "Система кредита недоступна")
 end
 local okL, res = roster.takeLoan(mod, amount)
 if not okL then
  return sendFeedback(pid, "loan", false, tostring(res or "loan_failed"), "Кредит недоступен: " .. tostring(res))
 end
 UISync.syncPlayerShop(pid)
 UISync.syncPlayerHud(pid)
 return sendFeedback(pid, "loan", true, "loan_taken", tostring(res.message or ("Получено " .. tostring(res.debt))))
end

function UISync.handleCommonGiftAction(pid, ev)
 local okG, hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.COMMON_GIFT_ACTION, { requireRestOrTest = false, ensureShop = false })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "gift", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local deps = UISync.deps
 local action = ev and ev.action
 if type(action) ~= "string" then
  return sendFeedback(pid, "gift", false, "invalid_action", "Неверное действие подарка")
 end
 local commonMod = deps.CommonGifts
 if not commonMod then
  return sendFeedback(pid, "gift", false, "gifts_unavailable", "Общие подарки недоступны")
 end
 if action == "consume_rune" then
  if type(commonMod.consumeRune) ~= "function" then
   return sendFeedback(pid, "gift", false, "action_unavailable", "Использование руны недоступно")
  end
  local okR, runeKindOrErr = commonMod.consumeRune(pid, hero)
  if not okR then
   return sendFeedback(pid, "gift", false, tostring(runeKindOrErr or "consume_failed"), "Не удалось использовать руну: " .. tostring(runeKindOrErr))
  end
  UISync.syncPlayerHud(pid)
  return sendFeedback(pid, "gift", true, "rune_consumed", "Использована руна: " .. tostring(runeKindOrErr))
 elseif action == "heritage_upgrade" then
  if type(commonMod.upgradeHeritageSnowflake) ~= "function" then
   return sendFeedback(pid, "gift", false, "action_unavailable", "Улучшение Heritage недоступно")
  end
  local targetItemUid = nil
  if ev and ev.targetItemUid ~= nil and ev.targetItemUid ~= "" then
   if type(ev.targetItemUid) ~= "string" then
    return sendFeedback(pid, "gift", false, "invalid_target_item", "Неверный предмет цели")
   end
   targetItemUid = ev.targetItemUid
  end
  local res = commonMod.upgradeHeritageSnowflake(pid, targetItemUid, { requireCharge = true, hero = hero })
  if not res or not res.upgraded then
   local reason = res and res.reason or "upgrade_failed"
   return sendFeedback(pid, "gift", false, tostring(reason), "Улучшение не удалось: " .. tostring(reason))
  end
  if deps.Snowflakes and type(deps.Snowflakes.applyToHero) == "function" then
   pcall(deps.Snowflakes.applyToHero, pid, hero)
  end
  UISync.syncPlayerShop(pid)
  UISync.syncPlayerHud(pid)
  return sendFeedback(pid, "gift", true, "heritage_upgraded", "Снежинки улучшены (Heritage)")
 else
  return sendFeedback(pid, "gift", false, "unknown_action", "Неизвестное действие: " .. tostring(action))
 end
end

local function sendToPlayerEvent(pid, eventName, payload)
 if CustomGameEventManager and CustomGameEventManager.Send_ServerToPlayer and PlayerResource and PlayerResource.GetPlayer then
  local player = PlayerResource:GetPlayer(pid)
  if player then
   CustomGameEventManager:Send_ServerToPlayer(player, eventName, payload)
   return true
  end
 end
 return false
end

UISync.playerModals = UISync.playerModals or {} -- [pid] = { shopOpen=bool, activeNpc=str|nil }

local function ensureModalState(pid)
 UISync.playerModals = UISync.playerModals or {}
 if not UISync.playerModals[pid] then
  UISync.playerModals[pid] = { shopOpen = false, activeNpc = nil }
 end
 return UISync.playerModals[pid]
end

function UISync.sendShopModal(pid, open, shopId, inShopRange)
 pid = tonumber(pid)
 if pid == nil then return false end
 local ms = ensureModalState(pid)
 ms.shopOpen = open == true
 local payload = {
  open = ms.shopOpen and 1 or 0,
  shopId = tostring(shopId or ""),
  inShopRange = inShopRange and 1 or 0,
 }
 return sendToPlayerEvent(pid, C.EVENTS_S2C.SHOP_MODAL, payload)
end

function UISync.sendNpcState(pid, opts)
 pid = tonumber(pid)
 if pid == nil then return false end
 opts = opts or {}
 local deps = UISync.deps or {}
 local ms = ensureModalState(pid)
 local near = (deps.Hall and deps.Hall.playerNear and deps.Hall.playerNear[pid]) or {}
 if opts.modalOpen ~= nil then
  if opts.modalOpen then
   ms.activeNpc = opts.activeNpc or near.nearbyNpc or ms.activeNpc
  else
   ms.activeNpc = nil
  end
 end
 local activeNpc = ms.activeNpc
 local npcData = {}
 if activeNpc and deps.NPCs and type(deps.NPCs.buildModalPayload) == "function" then
  local hero = deps.team and deps.team[pid]
  local okP, data = pcall(deps.NPCs.buildModalPayload, pid, activeNpc, hero)
  if okP and type(data) == "table" then npcData = data end
 end
 local payload = {
  nearbyNpc = tostring(near.nearbyNpc or ""),
  nearbyLabel = (near.nearbyNpc and deps.NPCs and deps.NPCs.LABELS and deps.NPCs.LABELS[near.nearbyNpc]) or "",
  inShopRange = near.inShopRange and 1 or 0,
  shopId = tostring(near.shopId or ""),
  modalOpen = activeNpc and 1 or 0,
  activeNpc = tostring(activeNpc or ""),
  npcData = npcData,
 }
 return sendToPlayerEvent(pid, C.EVENTS_S2C.NPC_STATE, payload)
end

function UISync.handleShopSellItem(pid, ev)
 local okG, hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.SHOP_SELL_ITEM, { requireRestOrTest = true, ensureShop = true })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "shop", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local itemUid = ev and ev.itemUid
 if type(itemUid) ~= "string" or itemUid == "" then
  return sendFeedback(pid, "shop", false, "invalid_item", "Не указан предмет для продажи")
 end
 local deps = UISync.deps
 if not deps.Economy or type(deps.Economy.sellItem) ~= "function" then
  return sendFeedback(pid, "shop", false, "shop_unavailable", "Продажа недоступна")
 end
 local res = deps.Economy.sellItem(pid, itemUid, hero, deps.Snowflakes)
 if not res or not res.ok then
  local reason = res and res.reason or "sell_failed"
  UISync.syncPlayerShop(pid)
  UISync.syncPlayerHud(pid)
  return sendFeedback(pid, "shop", false, reason, "Не удалось продать: " .. tostring(reason))
 end
 if EmitSoundOn and hero then pcall(EmitSoundOn, "General.Coins", hero) end
 if ParticleManager and ParticleManager.CreateParticle and hero and hero.GetAbsOrigin then
  local fx = ParticleManager:CreateParticle("particles/generic_gameplay/lasthit_coins.vpcf", rawget(_G, "PATTACH_ABSORIGIN_FOLLOW") or 1, hero)
  if fx then
   if ParticleManager.SetParticleControl then ParticleManager:SetParticleControl(fx, 0, hero:GetAbsOrigin()) end
   if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(fx) end
  end
 end
 UISync.syncPlayerShop(pid)
 UISync.syncPlayerHud(pid)
 return sendFeedback(pid, "shop", true, "sold", "Продано за +" .. tostring(res.refund or 0) .. "g")
end

function UISync.handleShopOpenClose(pid, ev)
 local numPid = tonumber(pid)
 if not numPid or numPid < 0 then return sendFeedback(-1, "shop", false, "invalid_player", "Неверный PlayerID") end
 local deps = UISync.deps or {}
 local wantOpen = ev and (ev.open == 1 or ev.open == true or ev.open == "1")
 local near = (deps.Hall and deps.Hall.playerNear and deps.Hall.playerNear[numPid]) or {}
 local isTest = isTestMode(deps)
 if wantOpen and not isTest and not near.inShopRange and (deps.runState and deps.runState.phase ~= "rest") then
  return sendFeedback(numPid, "shop", false, "out_of_range", "Подойдите к торговцу")
 end
 UISync.sendShopModal(numPid, wantOpen, near.shopId, near.inShopRange)
 if wantOpen then
  UISync.syncPlayerShop(numPid)
  UISync.syncPlayerHud(numPid)
 end
 return true, { category = "shop", ok = 1, reason = wantOpen and "opened" or "closed", message = "" }
end

local function isNpcTrialActive(NPCs, npcId)
 local st = NPCs and NPCs.state
 if not st then return false end
 if npcId == "timber" then return st.timberTrial and st.timberTrial.active == true end
 if npcId == "ogre_magi" then return st.ogreTrial and st.ogreTrial.active == true end
 if npcId == "phoenix" then return st.phoenix and st.phoenix.active == true end
 return false
end

local function isNpcActiveInRest(NPCs, npcId)
 local list = NPCs and NPCs.state and NPCs.state.activeRestNpcs
 if type(list) ~= "table" then return false end
 for _, name in ipairs(list) do
  if name == npcId then return true end
 end
 return false
end

function UISync.handleNpcAction(pid, ev)
 local action = type(ev and ev.action) == "string" and ev.action or ""
 local wantClose = (action == "close")
 local okG, hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.NPC_ACTION, { requireRestOrTest = false, ensureShop = false, allowDead = wantClose })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "npc", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 local deps = UISync.deps
 local NPCs = deps.NPCs
 if not NPCs then
  return sendFeedback(pid, "npc", false, "npcs_unavailable", "NPC недоступны")
 end
 local npcId = type(ev and ev.npcId) == "string" and ev.npcId or ""
 if wantClose then
  UISync.sendNpcState(pid, { modalOpen = false })
  return true, { category = "npc", ok = 1, reason = "closed", message = "" }
 end
 if action == "open" and npcId == "" then
  local near = (deps.Hall and deps.Hall.playerNear and deps.Hall.playerNear[pid]) or {}
  npcId = near.nearbyNpc or ""
 end
 if npcId == "" then
  return sendFeedback(pid, "npc", false, "no_npc", "Рядом нет NPC")
 end

 local isTest = isTestMode(deps)
 if not isTest then
  local trialActive = isNpcTrialActive(NPCs, npcId)
  local phase = deps.runState and deps.runState.phase
  if phase ~= "rest" and not trialActive then
   return sendFeedback(pid, "npc", false, "wrong_phase", "Доступно только в передышке")
  end
  if not trialActive and not isNpcActiveInRest(NPCs, npcId) then
   return sendFeedback(pid, "npc", false, "npc_not_active", "NPC сейчас недоступен")
  end
  local near = (deps.Hall and deps.Hall.playerNear and deps.Hall.playerNear[pid]) or {}
  local isNear = (near.nearbyNpc == npcId)
  if not isNear and deps.Hall and type(deps.Hall.getNpcUnit) == "function" then
   local npcUnit = deps.Hall.getNpcUnit(npcId)
   if npcUnit and (not npcUnit.IsNull or not npcUnit:IsNull()) and npcUnit.GetAbsOrigin and hero.GetAbsOrigin then
    local diff = hero:GetAbsOrigin() - npcUnit:GetAbsOrigin()
    local dist = (diff and diff.Length2D and diff:Length2D()) or math.huge
    if dist <= 400 then isNear = true end
   end
  end
  if not isNear then
   return sendFeedback(pid, "npc", false, "out_of_range", "Подойдите ближе к NPC")
  end
 end

 if action == "open" then
  UISync.sendNpcState(pid, { modalOpen = true, activeNpc = npcId })
  return true, { category = "npc", ok = 1, reason = "opened", message = "" }
 end

 local ok, msg, reason = false, "Действие не выполнено", "unknown_action"

 if npcId == "master" then
  if action == "finish_test_visit" then
   if not isTest then
    return sendFeedback(pid, "npc", false, "test_only", "Доступно только в тестовом режиме")
   end
   local cnt = NPCs.finishMasterTestVisit(pid, hero)
   ok, reason, msg = true, "escrow_claimed", "Тест-визит завершён (возвращено предметов: " .. tostring(cnt) .. ")"
  elseif action == "escrow_fill" then
   local eOk, eRes, eCost = NPCs.escrowMasterItem(pid, ev.itemUid, hero)
   ok, reason, msg = eOk, eOk and "escrowed" or tostring(eRes), eOk and ("Предмет принят на заполнение (-" .. tostring(eCost) .. "g)") or ("Ошибка: " .. tostring(eRes))
  else
   local mOk, mRes, mCost = NPCs.useMasterService(pid, action, { itemUid = ev.itemUid, socketIdx = ev.socketIdx, hero = hero, heroCtx = buildHeroCtx(deps, pid, hero) })
   ok, reason, msg = mOk, mOk and "master_ok" or tostring(mRes), mOk and ("Услуга выполнена (-" .. tostring(mCost) .. "g)") or ("Ошибка: " .. tostring(mRes))
  end
 elseif npcId == "mephistopheles" then
  if action == "roll" then
   if not isTest then
    return sendFeedback(pid, "npc", false, "test_only", "Доступно только в тестовом режиме")
   end
   NPCs.rollMephistoVisit(pid, nil, hero)
   ok, reason, msg = true, "rolled", "Мефистофель обновил предложения"
  elseif action == "accept" then
   local aOk, aRes = NPCs.acceptMephistoDeal(pid, ev.dealId, hero)
   ok, reason, msg = aOk, aOk and "deal_accepted" or tostring(aRes), aOk and ("Сделка принята: " .. tostring(aRes.label)) or ("Отклонено: " .. tostring(aRes))
  end
 elseif npcId == "oracle" then
  if action == "predict" then
   local stars = NPCs.oraclePredict(pid, ev.stars or 0)
   ok, reason, msg = true, "predicted", "Прогноз записан: " .. tostring(stars) .. "★"
  elseif action == "resolve_test" then
   if not isTest then
    return sendFeedback(pid, "npc", false, "test_only", "Доступно только в тестовом режиме")
   end
   local actual = tonumber(ev.stars) or (NPCs.state.oracle[pid] and NPCs.state.oracle[pid].prediction) or 0
   local card, hit = NPCs.oracleResolve(pid, actual)
   if hit and card then
    pcall(NPCs.applyOracleCard, pid, hero, card, deps.runState, deps.Run)
    ok, reason, msg = true, "oracle_hit", "Карта: " .. tostring(card.label)
   else
    ok, reason, msg = false, "oracle_miss", "Прогноз не совпал"
   end
  end
 elseif npcId == "yaykin" then
  if action == "take_egg" then
   local dbl, actNum, fightHatch
   if isTest then
    dbl = ev.double == 1 or ev.double == true or ev.double == "1"
    actNum = dbl and 2 or 1
    fightHatch = ev.fightHatch == 1 or ev.fightHatch == true
   else
    local cAct = (deps.Progression and deps.Progression.state and tonumber(deps.Progression.state.act)) or (deps.runState and tonumber(deps.runState.act)) or 1
    actNum = (cAct >= 2) and 2 or 1
    dbl = (actNum >= 2)
    fightHatch = false
   end
   local st, err = NPCs.yaykinTakeEgg(pid, actNum, dbl, hero, { fightHatch = fightHatch })
   ok, reason, msg = st ~= nil, st and "egg_taken" or tostring(err), st and ("Яйцо получено (+" .. tostring(st.reward) .. "g / -" .. tostring(st.penalty) .. "g)") or ("Ошибка: " .. tostring(err))
  elseif action == "break_test" and isTest then
   local b = NPCs.yaykinOnHeroDeath(pid, hero)
   ok, reason, msg = b, b and "broken" or "no_egg", b and "Яйцо разбито" or "У вас нет яйца"
  elseif action == "settle_test" and isTest then
   local delta = NPCs.yaykinSettle(pid, true, hero)
   if delta > 0 and hero.ModifyGold then pcall(hero.ModifyGold, hero, delta, true, rawget(_G, "DOTA_ModifyGold_Unspecified") or 0) end
   ok, reason, msg = true, "settled", "Итог Яйкина: " .. tostring(delta) .. "g"
  end
 elseif npcId == "timber" then
  if action == "start_trial" then
   local unit = deps.Hall and deps.Hall.getNpcUnit and deps.Hall.getNpcUnit("timber") or nil
   local pos = unit and unit.GetAbsOrigin and unit:GetAbsOrigin() or nil
   NPCs.startTimberTrial(pos, unit)
   ok, reason, msg = true, "trial_started", "Тимберсоу: вырубите 5 зимних сосен!"
  elseif action == "chop_tree" then
   if not isTest then
    return sendFeedback(pid, "npc", false, "test_only", "Доступно только в тестовом режиме")
   end
   local cOk, cRes = NPCs.chopTimberTree(tonumber(ev.idx))
   ok, reason, msg = cOk, tostring(cRes), cOk and (cRes == "completed" and "Испытание Тимберсоу пройдено!" or "Дерево срублено") or ("Ошибка: " .. tostring(cRes))
  elseif action == "buy_stack" then
   local gold = math.floor(tonumber(hero.GetGold and hero:GetGold()) or 0)
   local bOk, resOrErr, cost = NPCs.timberBuyStack(pid, gold, hero)
   if bOk and (cost or 0) > 0 then spendGold(hero, cost) end
   ok, reason, msg = bOk, bOk and "timber_bought" or tostring(resOrErr), bOk and ("Reactive Armor: " .. tostring(resOrErr) .. "/20 (-" .. tostring(cost) .. "g)") or ("Ошибка: " .. tostring(resOrErr))
  end
 elseif npcId == "ogre_magi" then
  local unit = deps.Hall and deps.Hall.getNpcUnit and deps.Hall.getNpcUnit("ogre_magi") or nil
  if action == "start_trial" then
   NPCs.startOgreTrial(unit)
   ok, reason, msg = true, "trial_started", "Огр-Маг: атакуйте/кастуйте заклинания (20с)!"
  elseif action == "roll_multicast" then
   if not isTest then
    return sendFeedback(pid, "npc", false, "test_only", "Доступно только в тестовом режиме")
   end
   local mult, won = NPCs.ogreRollMulticast(pid, nil, nil, unit)
   ok, reason, msg = true, "multicast", won and ("Мультикаст x5! " .. NPCs.OGRE_SWAP_WARNING) or ("Мультикаст x" .. tostring(mult))
  elseif action == "buy_buff" then
   local bOk, bRes, cost = NPCs.ogreBuyBuff(pid, hero, 400)
   ok, reason, msg = bOk, bOk and "buff_bought" or tostring(bRes), bOk and ("Бафф Огра-Мага получен (-" .. tostring(cost) .. "g)") or ("Ошибка: " .. tostring(bRes))
  elseif action == "swap_custom" then
   local sOk, sRes = NPCs.ogreCustomStatSwap(pid, hero, ev.amount, ev.direction)
   ok, reason, msg = sOk, sOk and "swapped" or tostring(sRes), sOk and ("Обмен: -" .. tostring(sRes.lost) .. " / +" .. tostring(sRes.gained)) or ("Ошибка: " .. tostring(sRes))
  elseif action == "swap_full" then
   local sOk, sErr = NPCs.ogreConfirmStrIntSwap(pid, hero)
   ok, reason, msg = sOk, sOk and "swapped" or tostring(sErr), sOk and "Сила и Интеллект обменяны!" or ("Недоступно: " .. tostring(sErr))
  end
 elseif npcId == "phoenix" then
  if action == "start_trial" then
   NPCs.startPhoenixTrial({})
   ok, reason, msg = true, "trial_started", "Феникс: защитите яйцо Supernova (20 ударов)!"
  elseif action == "egg_hit_test" and isTest then
   local hOk, hRes = NPCs.onPhoenixEggAttacked()
   ok, reason, msg = hOk, tostring(hRes), "Яйцо Феникса: " .. tostring(hRes)
  elseif action == "complete_trial_test" and isTest then
   local cOk, cRes = NPCs.completePhoenixTrial()
   ok, reason, msg = cOk, tostring(cRes), cOk and "Яйцо Феникса защищено! Доступно Перерождение." or ("Ошибка: " .. tostring(cRes))
  elseif action == "buy_save" then
   local gold = math.floor(tonumber(hero.GetGold and hero:GetGold()) or 0)
   local pOk, pErr, cost = NPCs.phoenixBuySelfSupernova(pid, gold, 1600, hero)
   ok, reason, msg = pOk, pOk and "phoenix_save_bought" or tostring(pErr), pOk and ("Перерождение Феникса активно (-" .. tostring(cost) .. "g)") or ("Ошибка: " .. tostring(pErr))
  end
 end

 UISync.syncPlayerShop(pid)
 UISync.syncPlayerHud(pid)
 UISync.sendNpcState(pid, { activeNpc = npcId })
 return sendFeedback(pid, "npc", ok, reason, msg)
end

function UISync.handleRequestSync(pid, _ev)
 local okG, _hero, errReason, errMsg = checkGuard(pid, C.EVENTS_C2S.UI_REQUEST_SYNC, { requireRestOrTest = false, ensureShop = false, allowDead = true })
 if not okG then
  return sendFeedback(tonumber(pid) or -1, "ui", false, errReason, errMsg)
 end
 pid = tonumber(pid)
 UISync.lastSigs.run = nil
 UISync.lastSigs.hud[pid] = nil
 UISync.lastSigs.shop[pid] = nil
 UISync.lastReconcileAt[pid] = nil
 UISync.syncRun()
 UISync.syncPlayerShop(pid, { forceReconcile = true })
 UISync.syncPlayerHud(pid)
 UISync.sendNpcState(pid)
 return true, { category = "ui", ok = 1, reason = "synced", message = "" }
end

function UISync.init(deps)
 UISync.deps = deps or {}
 UISync.lastActionAt = {}
 UISync.lastReconcileAt = {}
 UISync._tickSnowCache = nil
 UISync._tickReconciled = nil
 UISync.lastSigs = { run = nil, hud = {}, shop = {} }
 UISync.playerModals = {}

 if CustomGameEventManager and type(CustomGameEventManager.RegisterListener) == "function" and UISync._regManager ~= CustomGameEventManager then
  UISync._regManager = CustomGameEventManager
  local routes = {
   { C.EVENTS_C2S.SHOP_PURCHASE,      UISync.handleShopPurchase },
   { C.EVENTS_C2S.SHOP_REROLL,        UISync.handleShopReroll },
   { C.EVENTS_C2S.SHOP_TOGGLE_LOCK,   UISync.handleShopToggleLock },
   { C.EVENTS_C2S.SHOP_BUY_HEART,     UISync.handleShopBuyHeart },
   { C.EVENTS_C2S.SHOP_SELL_ITEM,     UISync.handleShopSellItem },
   { C.EVENTS_C2S.SHOP_OPEN_CLOSE,    UISync.handleShopOpenClose },
   { C.EVENTS_C2S.NPC_ACTION,         UISync.handleNpcAction },
   { C.EVENTS_C2S.SNOWFLAKE_SOCKET,   UISync.handleSnowflakeSocket },
   { C.EVENTS_C2S.VOID_LOAN_TAKE,     UISync.handleVoidLoanTake },
   { C.EVENTS_C2S.COMMON_GIFT_ACTION, UISync.handleCommonGiftAction },
   { C.EVENTS_C2S.UI_REQUEST_SYNC,    UISync.handleRequestSync },
  }
  for _, pair in ipairs(routes) do
   local evName, handler = pair[1], pair[2]
   CustomGameEventManager:RegisterListener(evName, function(_, ev)
    local ok, err = pcall(function()
     local pid = type(ev) == "table" and ev.PlayerID or nil
     handler(pid, type(ev) == "table" and ev or nil)
    end)
    if not ok then
     print("[WC] WARN ui_sync listener " .. tostring(evName) .. " " .. tostring(err))
    end
   end)
  end
 end
 return UISync
end

return UISync
