-- Universal Test Tools registrations for all R6 & AI systems:
-- Common Gifts (8), Snowflakes (267+7), Economy/Shop, 9 NPCs, Evacuation/Greevils,
-- AI Director (A/B toggle, pacing/motif overrides), Horde Group AI, Bosses (all 7 + Final Mirror),
-- PlayerProfiler synthetic profiles & Duel Tournament, RNG Seed, and Subsystem Logs.
local RNG = require("winter.rng")
local Trace = require("winter.trace")
local CommonGifts = require("winter.common_gifts")
local Snowflakes = require("winter.snowflakes")
local Economy = require("winter.economy")
local NPCs = require("winter.npcs")
local Evac = require("winter.evacuation")
local Duels = require("winter.duels")
local Profiler = require("winter.ai.player_profiler")
local Progression = require("winter.progression")
local ExtraBosses = require("winter.bosses.pack_extra")
local MirrorCopies = require("winter.ai.mirror_copies")

local M = {}

local function shopContext(ctx,hero,shard)
 local st=CommonGifts.ensure(ctx.playerId)
 local mod=ctx.gifts and ctx.gifts.mods[ctx.playerId]
 local personal={}
 for i=1,4 do personal[i]=mod and mod.on and mod.on[i]==1 or false end
 return {hero=hero,personalGifts=personal,commonGifts=st.active,ownsShard=shard}
end

local function reg(tt, spec)
 spec.providerId = "ai_r6_systems"
 spec.run = function(ctx, params)
  ctx.params = params or {}
  return spec.handler(ctx)
 end
 tt:registerAction(spec)
end

function M.init(tt)
 if not tt then return end

 -- Live provider state exported to Panorama diagnostics bar
 tt:registerProvider({
  id = "ai_r6_systems", category = "ai_director",
  label = "AI & R6 Systems",
  getState = function()
   local mgr = tt.encounters
   local ctrl = mgr and mgr:getController()
   local dirDiag = ctrl and ctrl.getDiagnostics and ctrl:getDiagnostics() or { controller = ctrl and ctrl.name or "none" }
   local snap = mgr and mgr:getWorldSnapshot(false)
   local tel = snap and snap.telemetry or {}
   local hordeDiag = mgr and mgr.hordeAI and mgr.hordeAI:getSummary() or {}
   local evacDiag = Evac.getDiagnostics()
   local progDiag = Progression.getDiagnostics()
   local rSt = mgr and mgr.active and mgr.active.razorState
   local liveGens = rSt and ExtraBosses.razor.countLiveGenerators(rSt) or 0
   local perGenDamage = rSt and math.floor(ExtraBosses.razor.computeChainDamage(ExtraBosses.razor.CFG.chainAttackDamage, liveGens)) or 0
   local activeLinks = 0
   if rSt and rSt.activeLinks then
    for _, rec in ipairs(rSt.activeLinks) do
     if rec and not rec.cleaned then activeLinks = activeLinks + 1 end
    end
   end
   return {
    controller = dirDiag.controller or "none",
    pacingState = dirDiag.pacingState or "-",
    motif = dirDiag.motif or "-",
    intensity = math.floor((tel.intensity or 0) * 100),
    threat = math.floor((tel.upcomingThreat or 0) * 100),
    reserve = math.floor((tel.teamReserve or 1) * 100),
    hordeOn = hordeDiag.enabled and 1 or 0,
    hordeSlots = hordeDiag.activeSlots or 0,
    hordeTokens = hordeDiag.activeTokens or 0,
    evacActive = evacDiag.active and 1 or 0,
    evacRoom = evacDiag.safeRoomId or "-",
    evacLatched = evacDiag.latchedTotal or 0,
    seed = RNG.getSeed(),
    act = progDiag.act or 1,
    stage = progDiag.current or "-",
    liveGens = liveGens,
    perGenDamage = perGenDamage,
    activeLinks = activeLinks,
   }
  end,
 })

 -- =========================================================================
 -- 1. Heroes: 8 Common Gifts & 267+7 Snowflakes
 -- =========================================================================
 local commonGiftIds = {}
 for _, g in ipairs(CommonGifts.CATALOG) do commonGiftIds[#commonGiftIds + 1] = g.id end

 reg(tt, {
  id = "r6.common_gift.grant",
  label = "Выдать общий дар (R6)",
  category = "heroes",
  params = { { name = "giftId", label = "Общий дар", type = "string", options = commonGiftIds, default = commonGiftIds[1] } },
  handler = function(ctx)
   local ok, err = CommonGifts.grant(ctx.playerId, ctx.params.giftId, 0, "test")
   return ok, ok and ("Выдан общий дар: " .. tostring(ctx.params.giftId)) or ("Ошибка: " .. tostring(err))
  end,
 })

 reg(tt, {
  id = "r6.common_gift.revoke",
  label = "Снять общий дар (R6)",
  category = "heroes",
  params = { { name = "giftId", label = "Общий дар", type = "string", options = commonGiftIds, default = commonGiftIds[1] } },
  handler = function(ctx)
   CommonGifts.revoke(ctx.playerId, ctx.params.giftId)
   return true, "Снят общий дар: " .. tostring(ctx.params.giftId)
  end,
 })

 reg(tt, {
  id = "r6.snowflake.roll_item",
  label = "Выдать компонент со снежинкой",
  category = "heroes",
  params = {
   { name = "itemName", label = "Предмет", type = "string", default = "item_broadsword" },
   { name = "rarity", label = "Редкость", type = "string", options = { "common", "rare", "epic", "legendary" }, default = "rare" },
  },
  handler = function(ctx)
   local heroKind = ctx.hero and ctx.hero:GetUnitName():gsub("^npc_dota_hero_", "") or "sven"
   local pool = Snowflakes.getEligiblePool(shopContext(ctx,heroKind))
   if #pool==0 then return false,"Нет подходящих снежинок" end
   local def=RNG.stream("snowflakes"):pick(pool)
   local inst = Snowflakes.createInstance(def.id, ctx.params.rarity or "rare", nil)
   local rec = Snowflakes.registerItem(ctx.playerId, ctx.params.itemName or "item_broadsword", inst)
   return true, "Создан " .. rec.uid .. ": " .. inst.label .. " (" .. inst.rarity .. ")"
  end,
 })

 reg(tt, {
  id = "r6.snowflake.summary",
  label = "Сводка снежинок героя",
  category = "heroes",
  handler = function(ctx)
   local agg = Snowflakes.aggregateStats(ctx.playerId)
   return true, string.format("Снежинок=%d, Пассив.усил=+%d%%, Каталог=%d+%d", agg.snowflakeCount, agg.passiveAmpPct, #Snowflakes.Data.PERSONAL, #Snowflakes.Data.COMMON)
  end,
 })

 -- =========================================================================
 -- 2. Economy & Component Shop
 -- =========================================================================
 reg(tt, {
  id = "r6.econ.shop_gen",
  label = "Сгенерировать лавку компонентов",
  category = "economy",
  params = {
   { name = "act", label = "Акт (1-3)", type = "number", min = 1, max = 3, default = 1 },
   { name = "ownsShard", label = "Есть Shard", type = "boolean", default = false },
  },
  handler = function(ctx)
   local heroKind = ctx.hero and ctx.hero:GetUnitName():gsub("^npc_dota_hero_", "") or "sven"
   local ownsShard = ctx.params.ownsShard == true or ctx.params.ownsShard == "true"
   local shop = Economy.generateShop(ctx.playerId, ctx.params.act or 1, shopContext(ctx,heroKind,ownsShard), {})
   local names = {}
   for i = 1, 3 do names[#names + 1] = shop.columns[i].itemId .. "(" .. shop.columns[i].price .. "g)" end
   return true, "Акт " .. shop.act .. ": " .. table.concat(names, ", ")
  end,
 })

 reg(tt, {
  id = "r6.econ.shop_reroll",
  label = "Реролл лавки (B+30n+10n²)",
  category = "economy",
  handler = function(ctx)
   local heroKind = ctx.hero and ctx.hero:GetUnitName():gsub("^npc_dota_hero_", "") or "sven"
   local gold = ctx.hero and ctx.hero.GetGold and ctx.hero:GetGold() or 99999
   local shop, err, cost = Economy.rerollShop(ctx.playerId, gold, shopContext(ctx,heroKind), {})
   if not shop then return false, "Реролл отклонён: " .. tostring(err) end
   return true, "Реролл выполнен (стоимость=" .. tostring(cost) .. "g, счётчик=" .. tostring(shop.rerolls) .. ")"
  end,
 })

 reg(tt, {
  id = "r6.econ.buy_heart",
  label = "Купить сердце (800g)",
  category = "economy",
  handler = function(ctx)
   if not tt.run or not tt.s then return false, "Нет runState" end
   local h = tt.run.addHeart(tt.s, ctx.playerId, 1)
   return true, "Сердец теперь: " .. tostring(h) .. "/5 (цена 800g)"
  end,
 })

 reg(tt, {
  id = "r6.econ.fight_reward",
  label = "Проверить награду боя (1-11)",
  category = "economy",
  params = {
   { name = "fight", label = "Бой (1-11)", type = "number", min = 1, max = 11, default = 1 },
   { name = "stars", label = "Звёзды (0-3)", type = "number", min = 0, max = 3, default = 3 },
  },
  handler = function(ctx)
   local hearts = (tt.run and tt.s) and tt.run.hearts(tt.s, ctx.playerId) or 3
   local gold = Economy.computeFightReward(ctx.params.fight or 1, ctx.params.stars or 3, 1.0, hearts, CommonGifts.has(ctx.playerId, "heritage"))
   return true, string.format("Бой #%d (%d★, сердец=%d) => %dg", ctx.params.fight or 1, ctx.params.stars or 3, hearts, gold)
  end,
 })

 reg(tt, {
  id = "r6.campaign.build",
  label = "Собрать кампанию 3 Актов",
  category = "economy",
  handler = function()
   if tt.s and tt.s.phase=="fight" then return false,"Сначала остановите бой" end
   local st = Progression.buildCampaign()
   if tt.s and tt.s.phase~="lobby" then
    tt.s.campaign=true
    tt.s.round=1
    tt.s.phase="prepare"
    tt.s.untilTime=GameRules:GetGameTime()+tt.run.config.prepare
   end
   return true, "Кампания создана: " .. #st.stages .. " этапов, старт=" .. tostring(st.stages[1].encounterId)
  end,
 })

 -- =========================================================================
 -- 3. All 9 Approved NPCs
 -- =========================================================================
 reg(tt, {
  id = "r6.npc.mephisto_roll",
  label = "Мефистофель: предложить 2 сделки",
  category = "npcs",
  handler = function(ctx)
   local v = NPCs.rollMephistoVisit(ctx.playerId)
   return true, "Сделки: [1] " .. v.offers[1].label .. " | [2] " .. v.offers[2].label
  end,
 })

 reg(tt, {
  id = "r6.npc.mephisto_accept",
  label = "Мефистофель: принять сделку #1",
  category = "npcs",
  handler = function(ctx)
   local v = NPCs.state.mephistoOffers[ctx.playerId] or NPCs.rollMephistoVisit(ctx.playerId)
   local ok, res = NPCs.acceptMephistoDeal(ctx.playerId, v.offers[1].id)
   return ok, ok and ("Принято: " .. res.label) or ("Отклонено: " .. tostring(res))
  end,
 })

 reg(tt, {
  id = "r6.npc.yaykin_egg",
  label = "Яйкин: взять яйцо",
  category = "npcs",
  params = { { name = "double", label = "Акт II x2 риск", type = "boolean", default = false } },
  handler = function(ctx)
   local dbl = ctx.params.double == true or ctx.params.double == "true"
   local st = NPCs.yaykinTakeEgg(ctx.playerId, dbl and 2 or 1, dbl)
   return true, string.format("Яйцо взято: награда +%dg / штраф -%dg", st.reward, st.penalty)
  end,
 })

 reg(tt, {
  id = "r6.npc.oracle_predict",
  label = "Оракул: предсказать звёзды (0-3)",
  category = "npcs",
  params = { { name = "stars", label = "Прогноз звёзд", type = "number", min = 0, max = 3, default = 3 } },
  handler = function(ctx)
   local s = NPCs.oraclePredict(ctx.playerId, ctx.params.stars or 3)
   return true, "Оракул записал прогноз: " .. tostring(s) .. "★"
  end,
 })

 reg(tt, {
  id = "r6.npc.oracle_resolve",
  label = "Оракул: выдать карту при совпадении",
  category = "npcs",
  params = { { name = "actual", label = "Факт. звёзды", type = "number", min = 0, max = 3, default = 3 } },
  handler = function(ctx)
   local card, hit = NPCs.oracleResolve(ctx.playerId, ctx.params.actual or 3)
   return true, hit and ("Совпало! Карта: " .. card.label) or "Прогноз не совпал"
  end,
 })

 reg(tt, {
  id = "r6.npc.timber_buy",
  label = "Тимберсоу: купить стак Reactive Armor",
  category = "npcs",
  handler = function(ctx)
   local ok, res, cost = NPCs.timberBuyStack(ctx.playerId, 99999)
   return ok, ok and ("Стаков=" .. tostring(res) .. "/20 (цена=" .. tostring(cost) .. "g)") or ("Лимит: " .. tostring(res))
  end,
 })

 reg(tt, {
  id = "r6.npc.ogre_tester",
  label = "Огр-Маг: удар по силомеру (x5 тест)",
  category = "npcs",
  params = { { name = "forceX5", label = "Форсировать x5", type = "boolean", default = true } },
  handler = function(ctx)
   local forced = (ctx.params.forceX5 == true or ctx.params.forceX5 == "true") and 5 or nil
   local mult, won, warn = NPCs.ogreTesterSpellHit(ctx.playerId, nil, forced)
   return true, won and ("Выпало x5! " .. warn) or ("Выпало x" .. tostring(mult))
  end,
 })

 reg(tt, {
  id = "r6.npc.ogre_swap",
  label = "Огр-Маг: подтвердить обмен STR↔INT",
  category = "npcs",
  handler = function(ctx)
   local ok, err = NPCs.ogreConfirmStrIntSwap(ctx.playerId, ctx.hero)
   return ok, ok and "Сила и Интеллект необратимо обменяны!" or ("Недоступно: " .. tostring(err))
  end,
 })

 reg(tt, {
  id = "r6.npc.phoenix_start",
  label = "Феникс: запустить защиту яйца (20 ударов)",
  category = "npcs",
  handler = function()
   local p = NPCs.phoenixStart(GameRules and GameRules:GetGameTime() or 0)
   return true, "Событие Феникса активно: ударов=" .. p.hitsLeft .. ", burnDps=" .. p.burnDps
  end,
 })

 -- =========================================================================
 -- 4. Evacuation, Old Year & 16 Tactical Greevils
 -- =========================================================================
 reg(tt, {
  id = "r6.evac.start",
  label = "Запустить эвакуацию (16 гряволов + Старый Год)",
  category = "evacuation",
  params = { { name = "room", label = "Комната", type = "string", options = { "auto", "left", "right", "bottom" }, default = "auto" } },
  handler = function(ctx)
   local r = ctx.params.room
   if r == "auto" then r = nil end
   local mgr = tt.encounters
   local st = Evac.start({
    center = tt.arena and tt.arena.center or { x = 0, y = 0, z = 0 },
    safeRoomId = r,
    director = mgr and mgr:getController(),
    world = mgr and mgr:getWorldSnapshot(false),
   })
   if tt.s then tt.s.returning = true end
   return true, "Эвакуация открыта -> " .. tostring(st.safeRoomId) .. " (гряволов=" .. #st.greevils .. ")"
  end,
 })

 reg(tt, {
  id = "r6.evac.latch_one",
  label = "Прицепить грявола к герою (тест перетягивания)",
  category = "evacuation",
  handler = function(ctx)
   if not Evac.state.active or #Evac.state.greevils == 0 then return false, "Сначала запустите эвакуацию" end
   for _, rec in ipairs(Evac.state.greevils) do
    if rec.state == "free" then
     local ok = Evac.latchGreevil(rec, ctx.hero, GameRules and GameRules:GetGameTime() or 0)
     if ok then return true, "Грявол " .. rec.id .. " прицеплен (слот=" .. tostring(rec.slotIdx) .. ")" end
    end
   end
   return false, "Нет свободных гряволов или достигнут кап 4"
  end,
 })

 reg(tt, {
  id = "r6.evac.stop",
  label = "Остановить и очистить эвакуацию",
  category = "evacuation",
  handler = function()
   Evac.cleanup("dev_stop")
   if tt.s then tt.s.returning = false end
   return true, "Эвакуация очищена (0 гряволов, 0 модификаторов)"
  end,
 })

 -- =========================================================================
 -- 5. AI Director (A/B Switch, Pacing/Motif Overrides & Inspection)
 -- =========================================================================
 reg(tt, {
  id = "ai.director.mode",
  label = "Переключить контроллер (AI Director / Scripted)",
  category = "ai_director",
  params = { { name = "mode", label = "Контроллер", type = "string", options = { "ai_director", "scripted_controller" }, default = "ai_director" } },
  handler = function(ctx)
   local mgr = tt.encounters
   if not mgr then return false, "EncounterManager недоступен" end
   local useAI = (ctx.params.mode == "ai_director")
   mgr:useAIDirector(useAI)
   return true, "Активный контроллер: " .. (useAI and "ai_director" or "scripted_controller")
  end,
 })

 reg(tt, {
  id = "ai.director.pacing",
  label = "Задать фазу темпа AI Director",
  category = "ai_director",
  params = { { name = "state", label = "Фаза", type = "string", options = { "OPEN", "RISE", "CREST", "DRAIN", "SPACE", "EVAC", "clear" }, default = "CREST" } },
  handler = function(ctx)
   local ctrl = tt.encounters and tt.encounters:getController()
   if not ctrl or not ctrl.forcePacingState then return false, "Включите ai_director" end
   local st = ctx.params.state
   ctrl:forcePacingState(st ~= "clear" and st or nil, GameRules and GameRules:GetGameTime() or 0)
   return true, "Фаза темпа: " .. tostring(st)
  end,
 })

 reg(tt, {
  id = "ai.director.motif",
  label = "Задать мотив AI Director",
  category = "ai_director",
  params = { { name = "motif", label = "Мотив", type = "string", options = { "pressure", "crisis", "cooperation", "triumph", "respite", "clear" }, default = "cooperation" } },
  handler = function(ctx)
   local ctrl = tt.encounters and tt.encounters:getController()
   if not ctrl or not ctrl.forceMotif then return false, "Включите ai_director" end
   local m = ctx.params.motif
   ctrl:forceMotif(m ~= "clear" and m or nil)
   return true, "Мотив: " .. tostring(m)
  end,
 })

 reg(tt, {
  id = "ai.director.inspect",
  label = "Диагностика AI Director (метрики и лог)",
  category = "ai_director",
  handler = function()
   local mgr = tt.encounters
   local ctrl = mgr and mgr:getController()
   local snap = mgr and mgr:getWorldSnapshot(true)
   local tel = snap and snap.telemetry or {}
   local d = ctrl and ctrl.getDiagnostics and ctrl:getDiagnostics() or {}
   return true, string.format("%s | %s/%s | I=%.2f T=%.2f R=%.2f | res=%d",
    tostring(d.controller or "?"), tostring(d.pacingState or "-"), tostring(d.motif or "-"),
    tel.intensity or 0, tel.upcomingThreat or 0, tel.teamReserve or 1, d.reservedCount or 0)
  end,
 })

 -- =========================================================================
 -- 6. Group / Horde AI Inspector
 -- =========================================================================
 reg(tt, {
  id = "ai.horde.toggle",
  label = "Вкл/Выкл Групповой ИИ (HordeAI)",
  category = "group_ai",
  params = { { name = "enabled", label = "Состояние", type = "string", options = { "toggle", "on", "off" }, default = "toggle" } },
  handler = function(ctx)
   local h = tt.encounters and tt.encounters.hordeAI
   if not h then return false, "HordeAI недоступен" end
   local v = ctx.params.enabled
   if v == "on" then h:setEnabled(true)
   elseif v == "off" then h:setEnabled(false)
   else h:setEnabled(not h.enabled) end
   return true, "HordeAI: " .. (h.enabled and "ВКЛ" or "ВЫКЛ")
  end,
 })

 reg(tt, {
  id = "ai.horde.summary",
  label = "Сводка слотов, токенов и ролей HordeAI",
  category = "group_ai",
  handler = function()
   local h = tt.encounters and tt.encounters.hordeAI
   if not h then return false, "HordeAI недоступен" end
   local s = h:getSummary()
   return true, string.format("HordeAI=%s | слоты=%d | токены=%d | перегрузка=%s",
    tostring(s.enabled), s.activeSlots, s.activeTokens, tostring(s.overloaded))
  end,
 })

 reg(tt, {
  id = "ai.horde.inspect_unit",
  label = "Инспектор выделенного юнита",
  category = "group_ai",
  handler = function(ctx)
   local h = tt.encounters and tt.encounters.hordeAI
   local u = ctx.targetUnit
   if not u then return false, "Выделите вражеского юнита" end
   local d = h and h:getUnitDiagnostics(u)
   if not d then return true, "Юнит без записи HordeAI (роль=" .. tostring(u.wcRole or u.wc or "?") .. ")" end
   return true, string.format("роль=%s | %s | слот=%s#%d | dist=%d", d.role, d.reason, d.slotRing, d.slotIdx, d.dist)
  end,
 })

 -- =========================================================================
 -- 7. Mirror Copies, Synthetic Profiles & Act II Duel Tournament
 -- =========================================================================
 reg(tt, {
  id = "ai.mirror.load_profile",
  label = "Загрузить синтетический профиль игрока",
  category = "mirror",
  params = { { name = "profile", label = "Профиль", type = "string", options = { "aggressive_brawler", "cautious_kiter", "team_peeler", "ability_combo_burst" }, default = "aggressive_brawler" } },
  handler = function(ctx)
   local heroName = ctx.hero and ctx.hero:GetUnitName() or "npc_dota_hero_sven"
   local p = Profiler.shared:loadSyntheticProfile(ctx.playerId, ctx.params.profile, heroName)
   if not p then return false, "Неизвестный профиль" end
   local s = Profiler.shared:getSummary(ctx.playerId)
   return true, string.format("Профиль %s: dist=%.0f, retreat=%.0f%%, delay=%.2fs", ctx.params.profile, s.preferredRange, s.retreatHpPct, s.reactionDelay)
  end,
 })

 reg(tt, {
  id = "ai.mirror.compare_synthetic",
  label = "Сравнить 2 профиля на одном герое (TVD)",
  category = "mirror",
  params = {
   { name = "a", label = "Профиль A", type = "string", options = { "aggressive_brawler", "cautious_kiter", "team_peeler", "ability_combo_burst" }, default = "aggressive_brawler" },
   { name = "b", label = "Профиль B", type = "string", options = { "aggressive_brawler", "cautious_kiter", "team_peeler", "ability_combo_burst" }, default = "cautious_kiter" },
  },
  handler = function(ctx)
   local tmp = Profiler.new()
   tmp:loadSyntheticProfile("A", ctx.params.a, "npc_dota_hero_sven")
   tmp:loadSyntheticProfile("B", ctx.params.b, "npc_dota_hero_sven")
   local cmp = tmp:compareProfiles("A", "B", "duel")
   return true, string.format("TVD=%.2f | Δdist=%.0f | Δretreat=%.0f%%", cmp.tvd, cmp.rangeDelta, cmp.retreatDelta)
  end,
 })

 reg(tt, {
  id = "ai.duels.start",
  label = "Запустить турнир дуэлей Акта II (3 раунда)",
  category = "mirror",
  handler = function()
   local st = Duels.start(tt.team, GameRules and GameRules:GetGameTime() or 0, tt.arena and tt.arena.center)
   return true, "Турнир дуэлей запущен: раунд 1/" .. tostring(#st.rounds)
  end,
 })

 reg(tt, {
  id = "ai.mirror.start_final",
  label = "Запустить финального босса: Зеркальные Копии",
  category = "mirror",
  handler = function(ctx)
   if not tt.encounters then return false, "EncounterManager недоступен" end
   return tt:execute(ctx.playerId,"boss.start",{bossId="boss_mirror_copies"})
  end,
 })

 reg(tt, {
  id = "ai.mirror.spawn_ab_pair",
  label = "Зеркала A/B: заспавнить 2 профиля на 1 герое",
  category = "mirror",
  params = {
   { name = "a", label = "Профиль A", type = "string", options = { "aggressive_brawler", "cautious_kiter", "team_peeler", "ability_combo_burst" }, default = "aggressive_brawler" },
   { name = "b", label = "Профиль B", type = "string", options = { "aggressive_brawler", "cautious_kiter", "team_peeler", "ability_combo_burst" }, default = "cautious_kiter" },
  },
  handler = function(ctx)
   local heroName = ctx.hero and ctx.hero:GetUnitName() or "npc_dota_hero_sven"
   local center = tt.arena and tt.arena.center or Vector(0, 0, 0)
   local now = GameRules and GameRules:GetGameTime() or 0
   local res, err = MirrorCopies.spawnABPair(heroName, ctx.params.a or "aggressive_brawler", ctx.params.b or "cautious_kiter", center, now)
   if not res then return false, tostring(err or "Не удалось создать A/B пару") end
   return true, string.format("A/B пара %s (%s vs %s): создано %d", heroName, tostring(ctx.params.a), tostring(ctx.params.b), #(res.copies or {}))
  end,
 })

 reg(tt, {
  id = "ai.mirror.clear_ab_pair",
  label = "Зеркала A/B: убрать пару",
  category = "mirror",
  handler = function()
   MirrorCopies.clearABPair()
   return true, "A/B пара зеркальных копий удалена"
  end,
 })

 reg(tt, {
  id = "ai.mirror.inspect",
  label = "Инспектор Зеркальных Копий",
  category = "mirror",
  handler = function()
   local st = MirrorCopies.inspectState(tt.encounters and tt.encounters.active)
   if not st or st.mode == "none" then return true, "Активных зеркальных копий нет" end
   return true, string.format("Копий=%d (живых=%d) | pending=%d | board=%d",
    st.totalCopies or st.copyCount or 0, st.aliveCopies or 0, st.pendingSpawns or 0, st.teamBoardCount or 0)
  end,
 })

 reg(tt, {
  id = "ai.mirror.force_action",
  label = "Зеркало: принудительное действие",
  category = "mirror",
  params = {
   { name = "index", label = "Индекс копии", type = "number", min = 1, max = 4, default = 1 },
   { name = "action", label = "Действие", type = "string", options = { "cast_damage", "cast_control", "cast_defensive", "peel_ally", "focus_target", "kite_retreat" }, default = "cast_control" },
  },
  handler = function(ctx)
   local ok, msg = MirrorCopies.forceAction(ctx.params.index or 1, ctx.params.action or "cast_control", ctx.hero, { encState = tt.encounters and tt.encounters.active })
   return ok == true, tostring(msg or (ok and "Выполнено" or "Не удалось выполнить"))
  end,
 })

 -- =========================================================================
 -- 8. Debug: Deterministic RNG Seed & Per-Subsystem Log Levels
 -- =========================================================================
 reg(tt, {
  id = "debug.rng.seed",
  label = "Задать RNG Seed (детерминизм)",
  category = "debug",
  params = { { name = "seed", label = "Seed", type = "number", default = 20261223 } },
  handler = function(ctx)
   local s = RNG.setSeed(ctx.params.seed or 20261223)
   return true, "RNG Seed установлен: " .. tostring(s)
  end,
 })

 reg(tt, {
  id = "debug.trace.category",
  label = "Уровень логов подсистемы (0-3)",
  category = "debug",
  params = {
   { name = "category", label = "Подсистема", type = "string", options = { "all", "director", "horde", "boss", "greevil", "mirror", "economy", "npc", "combat", "nav" }, default = "director" },
   { name = "level", label = "Уровень (0-3)", type = "number", min = 0, max = 3, default = 2 },
  },
  handler = function(ctx)
   local lv = Trace.setCategoryLevel(ctx.params.category, ctx.params.level)
   if lv == nil then return false, "Неизвестная подсистема" end
   return true, "Лог [" .. tostring(ctx.params.category) .. "] = L" .. tostring(lv)
  end,
 })

 reg(tt, {
  id = "boss.extra.et_spirits",
  label = "Elder Titan: призыв духов (Astral Spirit)",
  category = "bosses",
  handler = function()
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.etState
   if not st then return false, "Сначала запустите boss_elder_titan" end
   if not ExtraBosses.elder_titan.castAstralSpirits(tt.encounters, st) then
    return false, "Титан занят, духи уже активны или нет целей"
   end
   return true, "Призвано духов: " .. tostring(#st.spirits)
  end,
 })
 reg(tt, {
  id = "boss.extra.et_restorative_stomp",
  label = "Elder Titan: восстановительный топот (Restorative Stomp)",
  category = "bosses",
  handler = function()
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.etState
   if not st then return false, "Сначала запустите boss_elder_titan" end
   if not ExtraBosses.elder_titan.castRestorativeStomp(tt.encounters, st, true) then
    return false, "Титан занят или оглушён"
   end
   return true, "Elder Titan кастует восстановительный Echo Stomp"
  end,
 })
 reg(tt, {
  id = "boss.extra.et_floor_status",
  label = "Elder Titan: состояние пола и стаков",
  category = "bosses",
  handler = function()
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.etState
   if not st then return false, "Сначала запустите boss_elder_titan" end
   local stats = ExtraBosses.elder_titan.getFloorStats(st)
   return true, string.format(
    "Пол: %d/%d (%.0f%%) | стаки=%d | духи=%d | цикл=%d",
    stats.destroyed, stats.total, stats.ratio * 100,
    st.bonusStacks or 0, #(st.spirits or {}), st.floorCycle or 1
   )
  end,
 })
 -- Quick Boss Ability Triggers for the 5 new R6 bosses
 reg(tt, {
  id = "boss.extra.et_splitter",
  label = "Elder Titan: Earth Splitter (3 паттерна)",
  category = "bosses",
  params = { { name = "pattern", label = "Паттерн", type = "string", options = { "single_line", "cross_split", "radial_fissure" }, default = "cross_split" } },
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.etState
   if not st then return false, "Сначала запустите boss_elder_titan" end
   if not ExtraBosses.elder_titan.castEarthSplitter(tt.encounters,st,ctx.params.pattern) then
    return false,"Титан занят или узор неизвестен"
   end
   return true, "Elder Titan кастует Earth Splitter (" .. tostring(ctx.params.pattern) .. ")"
  end,
 })

 reg(tt, {
  id = "boss.extra.aa_blasts",
  label = "AA: Mini Ice Blast (1-5 снарядов)",
  category = "bosses",
  params = { { name = "count", label = "Кол-во (1-5)", type = "number", min = 1, max = 5, default = 3 } },
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.aaState
   if not st then return false, "Сначала запустите boss_ancient_apparition" end
   local count = (ctx.params and ctx.params.count ~= nil) and ctx.params.count or 3
   if not ExtraBosses.ancient_apparition.castMiniIceBlasts(tt.encounters, st, count) then
    return false, "AA не может выпустить Mini Ice Blast"
   end
   return true, "AA выпустил Mini Ice Blast x" .. tostring(count)
  end,
 })

 reg(tt, {
  id = "boss.extra.razor_plasma",
  label = "Razor: синхронный Plasma Field",
  category = "bosses",
  handler = function()
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.razorState
   if not st then return false, "Сначала запустите boss_razor" end
   if not ExtraBosses.razor.castSyncedPlasmaField(tt.encounters, st) then
    return false, "Razor не может выпустить Plasma Field"
   end
   return true, "Razor + генераторы выпустили Plasma Field"
  end,
 })

 reg(tt, {
  id = "boss.extra.jakiro_macropyre",
  label = "Jakiro: след Macropyre",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.jakiroState
   if not st then return false, "Сначала запустите boss_jakiro" end
   local pos = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   if not ExtraBosses.jakiro.castMacropyreTrail(tt.encounters, st, pos) then
    return false, "Jakiro не может применить Macropyre"
   end
   return true, "Jakiro начал телеграф Macropyre"
  end,
 })

 reg(tt, {
  id = "boss.extra.jakiro_ice_path",
  label = "Jakiro: след Ice Path",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.jakiroState
   if not st then return false, "Сначала запустите boss_jakiro" end
   local pos = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   if not ExtraBosses.jakiro.castIcePathTrail(tt.encounters, st, pos) then
    return false, "Jakiro не может применить Ice Path"
   end
   return true, "Jakiro начал телеграф Ice Path"
  end,
 })

 reg(tt, {
  id = "boss.extra.jakiro_dual_breath",
  label = "Jakiro: вращающийся Dual Breath",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.jakiroState
   if not st then return false, "Сначала запустите boss_jakiro" end
   local pos = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   if not ExtraBosses.jakiro.castSweepingDualBreath(tt.encounters, st, pos) then
    return false, "Jakiro не может применить Dual Breath"
   end
   return true, "Jakiro начал телеграф и вращающийся Dual Breath"
  end,
 })

 reg(tt, {
  id = "boss.extra.jakiro_liquid_fire",
  label = "Jakiro: Liquid Fire (огненная голова + след)",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.jakiroState
   if not st then return false, "Сначала запустите boss_jakiro" end
   local pos = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   if not ExtraBosses.jakiro.castLiquidFire(tt.encounters, st, pos) then
    return false, "Jakiro не может применить Liquid Fire"
   end
   return true, "Jakiro выпустил снаряд Liquid Fire (след Macropyre)"
  end,
 })

 reg(tt, {
  id = "boss.extra.jakiro_liquid_frost",
  label = "Jakiro: Liquid Frost (ледяная голова + след)",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.jakiroState
   if not st then return false, "Сначала запустите boss_jakiro" end
   local pos = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   if not ExtraBosses.jakiro.castLiquidFrost(tt.encounters, st, pos) then
    return false, "Jakiro не может применить Liquid Frost"
   end
   return true, "Jakiro выпустил снаряд Liquid Frost (след Ice Path)"
  end,
 })

 reg(tt, {
  id = "boss.extra.jakiro_dual_heads",
  label = "Jakiro: залп обеих голов (Fire + Frost)",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.jakiroState
   if not st then return false, "Сначала запустите boss_jakiro" end
   local targets = {}
   for _, h in pairs((tt.encounters and tt.encounters.team) or {}) do
    if h and not h:IsNull() and h:IsAlive() then targets[#targets + 1] = h end
   end
   local fireT, iceT = ExtraBosses.jakiro.pickHeadTargets(targets)
   local posA = (fireT and fireT.GetAbsOrigin and fireT:GetAbsOrigin()) or (ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin()) or nil
   local posB = (iceT and iceT.GetAbsOrigin and iceT:GetAbsOrigin()) or posA
   local okF = ExtraBosses.jakiro.castLiquidFire(tt.encounters, st, posA)
   local okI = ExtraBosses.jakiro.castLiquidFrost(tt.encounters, st, posB)
   return okF and okI, string.format("Две головы: Fire=%s, Frost=%s", tostring(okF), tostring(okI))
  end,
 })

 reg(tt, {
  id = "boss.extra.enigma_malefice",
  label = "Enigma: снаряд Malefice",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.enigmaState
   if not st then return false, "Сначала запустите boss_enigma" end
   local target = ctx.targetUnit or ctx.hero
   if not target then return false, "Нет цели для Malefice" end
   if not ExtraBosses.enigma.castMaleficeProjectile(tt.encounters, st, target) then
    return false, "Enigma не может выпустить Malefice"
   end
   return true, "Enigma выпустила снаряд Malefice"
  end,
 })

 reg(tt, {
  id = "boss.extra.enigma_midnight_pulse",
  label = "Enigma: Midnight Pulse",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.enigmaState
   if not st then return false, "Сначала запустите boss_enigma" end
   local pos = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   if not ExtraBosses.enigma.castMidnightPulse(tt.encounters, st, pos) then
    return false, "Enigma не может применить Midnight Pulse"
   end
   return true, "Enigma активировала Midnight Pulse"
  end,
 })

 reg(tt, {
  id = "boss.extra.enigma_eidolon_merge",
  label = "Enigma: слияние эйдолонов",
  category = "bosses",
  handler = function()
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.enigmaState
   if not st then return false, "Сначала запустите boss_enigma" end
   local ok, groups = ExtraBosses.enigma.tryEidolonMerge(tt.encounters, st)
   if not ok then
    return false, "Недостаточно эйдолонов для слияния (нужно >= 5 пар, минимум 10 эйдолонов ниже макс. уровня)"
   end
   return true, "Enigma слила групп эйдолонов: " .. tostring(groups or 1)
  end,
 })

 reg(tt, {
  id = "boss.extra.enigma_black_hole",
  label = "Enigma: движущаяся Black Hole",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.enigmaState
   if not st then return false, "Сначала запустите boss_enigma" end
   local pos = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   if not ExtraBosses.enigma.castMovingBlackHole(tt.encounters, st, nil, pos) then
    return false, "Enigma не может применить Black Hole"
   end
   return true, "Enigma запустила движущуюся Black Hole"
  end,
 })

 reg(tt, {
  id = "boss.extra.aa_snowman",
  label = "AA: призвать снеговика на Ice Vortex",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.aaState
   if not st then return false, "Сначала запустите boss_ancient_apparition" end
   local base = ctx.hero and ctx.hero.GetAbsOrigin and ctx.hero:GetAbsOrigin() or nil
   local pos = base and (Vector and (base + Vector(180, 0, 0)) or base) or nil
   if not ExtraBosses.ancient_apparition.spawnSnowmanVortex(tt.encounters, st, pos) then
    return false, "AA не может призвать снеговика"
   end
   return true, "AA призвал снеговика на Ice Vortex"
  end,
 })

 reg(tt, {
  id = "boss.extra.razor_static_link",
  label = "Razor: Static Link от генератора",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.razorState
   if not st then return false, "Сначала запустите boss_razor" end
   local world = tt.encounters:getWorldSnapshot(false)
   if not ExtraBosses.razor.castStaticLink(tt.encounters, st, ctx.hero, world) then
    return false, "Нет свободного генератора рядом с героем"
   end
   return true, "Генератор Razor применил Static Link"
  end,
 })

 reg(tt, {
  id = "boss.extra.razor_chain_attack",
  label = "Razor: цепная атака сети (D/N)",
  category = "bosses",
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.razorState
   if not st then return false, "Сначала запустите boss_razor" end
   local target = ctx.targetUnit or ctx.hero
   if not target then return false, "Нет цели в зоне генератора" end
   local ok, perGen = ExtraBosses.razor.fireChainedAttack(tt.encounters, st, target)
   if not ok then
    return false, "Цель вне зон живых генераторов или живых генераторов нет (N=0)"
   end
   local liveGens = ExtraBosses.razor.countLiveGenerators(st)
   return true, string.format("Цепная атака: живых=%d, урон/узел=%.1f", liveGens, perGen or 0)
  end,
 })

 reg(tt, {
  id = "boss.extra.razor_kill_gen",
  label = "Razor: уничтожить генераторы (тест D/N)",
  category = "bosses",
  params = { { name = "mode", label = "Режим", type = "string", options = { "one", "four", "all" }, default = "one" } },
  handler = function(ctx)
   local st = tt.encounters and tt.encounters.active and tt.encounters.active.razorState
   if not st then return false, "Сначала запустите boss_razor" end
   local mode = ctx.params.mode or "one"
   local limit = (mode == "all") and 999 or ((mode == "four") and 4 or 1)
   local killed = 0
   for _, g in ipairs(st.generators or {}) do
    if killed >= limit then break end
    if g and not g:IsNull() and g:IsAlive() then
     g:ForceKill(false)
     killed = killed + 1
    end
   end
   local live = ExtraBosses.razor.countLiveGenerators(st)
   local perGen = ExtraBosses.razor.computeChainDamage(ExtraBosses.razor.CFG.chainAttackDamage, live)
   return killed > 0, string.format("Уничтожено=%d | осталось=%d | D/N=%.1f", killed, live, perGen)
  end,
 })

 -- =========================================================================
 -- 9. R7 Regression Diagnostics (Io Empathy/Portals, Spatial Swept, Techies Pinball)
 -- =========================================================================
 reg(tt, {
  id = "r7.io.empathy_check",
  label = "R7 Io: проверить Эмпатию 70/30 (1000 урона / 3 связи)",
  category = "heroes",
  handler = function()
   local IoR7 = require("winter.io_r7")
   local sp = IoR7.computeEmpathySplit(1000, false, "a1", { "a1", "a2", "a3" })
   return true, string.format("Эмпатия (3 связи): цель=%.0f Io=%.0f a2=%.0f a3=%.0f (передача %.0f%%)",
    sp.allies.a1, sp.io, sp.allies.a2, sp.allies.a3, IoR7.transferSharePerAlly(3) * 100)
  end,
 })

 reg(tt, {
  id = "r7.io.portal_tether_check",
  label = "R7 Io: проверить Tether через портал (300+400=700)",
  category = "heroes",
  handler = function()
   local IoR7 = require("winter.io_r7")
   local pair = { a = { x = 300, y = 0, z = 0 }, b = { x = 5000, y = 0, z = 0 }, active = true }
   local d, mode = IoR7.effectiveTetherDistance({ x = 0, y = 0, z = 0 }, { x = 5400, y = 0, z = 0 }, { pair })
   return true, string.format("Эффективная длина Tether=%.0f (маршрут=%s, физ.=5400)", d, tostring(mode))
  end,
 })

 reg(tt, {
  id = "r7.spatial.swept_check",
  label = "R7 Spatial: тест проскока ракеты (swept hit)",
  category = "debug",
  handler = function()
   local Spatial = require("winter.spatial")
   local hit = Spatial.firstSweptHit({ x = 0, y = 0, z = 0 }, { x = 1000, y = 0, z = 0 }, {
    { id = "far", pos = { x = 700, y = 0, z = 0 } },
    { id = "near", pos = { x = 300, y = 0, z = 0 } },
   }, 80)
   return hit ~= nil and hit.id == "near", "Первая цель на отрезке: " .. tostring(hit and hit.id or "nil")
  end,
 })

 -- =========================================================================
 -- 10. Direction R: Physical Trade-Room Merchants & Approved NPCs Actions
 --     (strictly under existing categories: units / encounters / debug)
 -- =========================================================================
 reg(tt, {
  id = "npc.tp_room",
  label = "NPC: телепорт в торговую комнату",
  category = "units",
  params = { { name = "room", label = "Комната", type = "string", options = { "left", "right", "bottom", "north" }, default = "left" } },
  handler = function(ctx)
   local h = ctx.hero
   if not h or (h.IsNull and h:IsNull()) then return false, "Нет героя" end
   local coords = {
    left = Vector(-4550, 0, 0),
    right = Vector(4550, 0, 0),
    bottom = Vector(0, -5200, -96),
    north = Vector(0, 4800, 36),
   }
   local room = ctx.params.room or "left"
   local dst = coords[room]
   if not dst then return false, "Неизвестная комната: " .. tostring(room) end
   if FindClearSpaceForUnit then
    FindClearSpaceForUnit(h, dst, true)
   elseif h.SetAbsOrigin then
    h:SetAbsOrigin(dst)
   end
   return true, "Телепорт в комнату: " .. tostring(room)
  end,
 })

 reg(tt, {
  id = "npc.spawn_all_test",
  label = "NPC: заспавнить 3 торговцев + всех 7 NPC",
  category = "units",
  handler = function()
   local Hall = tt.hall or require("winter.hall")
   local mCount = Hall.spawnMerchants and Hall.spawnMerchants() or 0
   local list = Hall.spawnRestNpcs and Hall.spawnRestNpcs("test") or {}
   return true, string.format("Торговцев +%d, NPC заспавнено: %d (%s)", mCount, #list, table.concat(list, ", "))
  end,
 })

 reg(tt, {
  id = "npc.open_modal",
  label = "NPC: открыть окно сервиса NPC",
  category = "units",
  params = { { name = "npcId", label = "NPC", type = "string", options = { "master", "oracle", "mephistopheles", "yaykin", "timber", "ogre_magi", "phoenix" }, default = "master" } },
  handler = function(ctx)
   local okU, UISync = pcall(require, "winter.ui_sync")
   if not okU or not UISync or not UISync.sendNpcState then return false, "UISync недоступен" end
   local npcId = ctx.params.npcId or "master"
   UISync.sendNpcState(ctx.playerId, { modalOpen = true, activeNpc = npcId })
   return true, "Открыто окно NPC: " .. tostring(npcId)
  end,
 })

 reg(tt, {
  id = "npc.start_trial",
  label = "NPC: запустить испытание (timber/ogre/phoenix)",
  category = "encounters",
  params = { { name = "npcId", label = "Испытание", type = "string", options = { "timber", "ogre_magi", "phoenix" }, default = "timber" } },
  handler = function(ctx)
   local Hall = tt.hall or require("winter.hall")
   local npcId = ctx.params.npcId or "timber"
   if npcId == "timber" then
    local u = Hall.getNpcUnit and Hall.getNpcUnit("timber") or nil
    local pos = u and u.GetAbsOrigin and u:GetAbsOrigin() or nil
    NPCs.startTimberTrial(pos, u)
    return true, "Тимберсоу: спавн 5 зимних сосен"
   elseif npcId == "ogre_magi" then
    local u = Hall.getNpcUnit and Hall.getNpcUnit("ogre_magi") or nil
    NPCs.startOgreTrial(u)
    return true, "Огр-Маг: режим силомера (20с)"
   elseif npcId == "phoenix" then
    NPCs.startPhoenixTrial({})
    return true, "Феникс: защита яйца Supernova (20 ударов)"
   end
   return false, "Неизвестное испытание: " .. tostring(npcId)
  end,
 })

 reg(tt, {
  id = "npc.resolve_trial",
  label = "NPC: завершить испытание (успех)",
  category = "encounters",
  params = { { name = "npcId", label = "Испытание", type = "string", options = { "timber", "ogre_magi", "phoenix" }, default = "timber" } },
  handler = function(ctx)
   local Hall = tt.hall or require("winter.hall")
   local npcId = ctx.params.npcId or "timber"
   if npcId == "timber" then
    for i = 1, 5 do NPCs.chopTimberTree(i) end
    return true, "Тимберсоу: испытание завершено (деревья очищены)"
   elseif npcId == "ogre_magi" then
    local u = Hall.getNpcUnit and Hall.getNpcUnit("ogre_magi") or nil
    NPCs.ogreRollMulticast(ctx.playerId, nil, 5, u)
    return true, "Огр-Маг: выпал x5! " .. NPCs.OGRE_SWAP_WARNING
   elseif npcId == "phoenix" then
    local ok, res = NPCs.completePhoenixTrial()
    return ok, ok and "Феникс: яйцо защищено, Перерождение открыто!" or ("Ошибка: " .. tostring(res))
   end
   return false, "Неизвестное испытание: " .. tostring(npcId)
  end,
 })

 reg(tt, {
  id = "npc.cleanup_all",
  label = "NPC: очистить все испытания и rest NPC",
  category = "debug",
  handler = function()
   local Hall = tt.hall or require("winter.hall")
   NPCs.cleanupAllTrials()
   if Hall.cleanupRestNpcs then Hall.cleanupRestNpcs() end
   return true, "Все испытания NPC и rest NPC очищены"
  end,
 })
end

return M
