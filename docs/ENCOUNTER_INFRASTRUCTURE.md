# Winter Coop — Инфраструктура столкновений, боссов и интерфейсы для AI Director

Документ описывает модульную программную инфраструктуру обычных столкновений и боссов в `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/encounters/`.

Назначение: дать сторонним агентам стабильные и независимые контракты для реализации обычных комнат (§2.3), семи боссов (§2.4) и последующего подключения AI Director (§8) без правки ядра игрового цикла, героев, тестового режима и интерфейса подарков.

---

## 1. Обзор архитектуры и модулей

```mermaid
flowchart TD
  GM["addon_game_mode.lua (игровой цикл)"] --> MGR["winter.encounters.manager (единый фасад)"]
  MGR --> REG["registry.lua (каталог столкновений)"]
  MGR --> EV["events.lua (шина и история событий)"]
  MGR --> OBJ["objects.lua (объекты арены и hazards)"]
  MGR --> BOSS["boss_phase.lua (фазы и паттерны боссов)"]
  MGR --> WS["world_state.lua (кэшируемый снимок мира)"]
  MGR --> DIR["director_api.lua (контракт контроллера и лимиты)"]
  DIR --> CTRL["scripted_controller.lua (текущий сценарный контроллер)"]
  DIR -. "будущая замена" .-> AID["AI Director (§8)"]
  MGR --> ARENA["winter.arena (спавн, точки, очистка)"]
  MGR --> COMBAT["winter.combat (зоны и базовый ИИ)"]
```

| Модуль | Ответственность |
|---|---|
| `winter/encounters/manager.lua` | Единый фасад: запуск/обновление/завершение/сброс боя, спавн групп, подкрепления, маршрутизация ИИ, очистка временных сущностей. Экземпляр доступен через `GameRules.WinterEncounters`. |
| `winter/encounters/registry.lua` | Реестр определений обычных столкновений и боссов (`register`, `get`, `list`, `fromTrial`). Автоматически подхватывает текущие испытания из `winter.run.trials`. |
| `winter/encounters/events.lua` | Шина событий (`on`, `off`, `emit`) с ограниченной историей (`maxHistory = 256`, `getHistory`, `recent`, `count`) и зеркалированием в `winter.trace`. |
| `winter/encounters/objects.lua` | Реестр интерактивных объектов арены (генераторы Razor, зачарованные деревья Treant, снеговики AA, ямы Meepo, плиты Elder Titan) с поддержкой сегментированного HP и активных опасных зон (`hazards`). |
| `winter/encounters/boss_phase.lua` | Менеджер фаз и паттернов атак боссов с разделением неизменяемых обязательных переходов (HP/время) и внешнего выбора допустимых атак/необязательных фаз. |
| `winter/encounters/world_state.lua` | Лениво кэшируемая (`cacheTTL = 0.2s`) модель восприятия мира: герои, враги, боссы, объекты, hazards, окружение, счётчики и расширяемые семантические провайдеры (§8.6). |
| `winter/encounters/director_api.lua` | Контракт внешнего контроллера (`setController`), жёсткие лимиты безопасности (`clampSpawnCount`), журнал решений (`recordDecision` / `getDecisions`) и диспетчеризация хуков ИИ. |
| `winter/encounters/scripted_controller.lua` | Простой сценарный контроллер по умолчанию (текущие волны, таймер капитана, ближайшая цель, приоритетный выбор атак босса). |
| `winter/encounters/check_encounters.lua` | Изолированный самотест без побочных эффектов (запускается через `pcall` при `Activate()`). |

---

## 2. Единый интерфейс `EncounterManager`

Доступ в рантайме: `local EM = GameRules.WinterEncounters`.

### Жизненный цикл боя
- `EM:start(defOrTrial, participants, t)` — запускает столкновение по ID из `registry`, по объекту определения или по записи из `winter.run.trials`. Очищает предыдущее состояние, применяет лимиты, вызывает `def.onStart(EM, state)`, публикует `encounter_started` и уведомляет контроллер (`onEncounterStart`).
- `EM:update(t)` — обновляет отложенные спавны `arena.update`, объекты/hazards (`objects:tick`), таймер капитана, расписание подкреплений, сигнал открытия эвакуации (`encounter_evacuation_opened`), `def.onTick`, фазы/атаки боссов (`bosses:tick`) и `director:onTick`.
- `EM:finish(reason)` — штатно завершает столкновение (`onEncounterEnd`, событие `encounter_finished`) и запускает детерминированную очистку.
- `EM:abort(reason)` — аварийно прерывает столкновение (вайп, победа, сброс) с событием `encounter_aborted` и полной очисткой.
- `EM:reset(participants, t)` — вызывает `abort("reset")`, событие `encounter_reset` и заново запускает то же столкновение.
- `EM:getState()` — возвращает активное состояние столкновения или `nil`.

### Спавн групп и подкрепления
- `EM:spawnUnit(kind, pos, opts)` — мгновенный спавн одного врага с проверкой лимитов (`maxTotalEnemies`, `perKindCap`). `opts = { category="ordinary"|"medium"|"captain"|"boss", role=..., tags={...}, groupId=..., bypassLimits=false, onSpawn=fn }`.
- `EM:spawnGroup(spec)` — мгновенный спавн группы: `{ groupId, units = { { kind="clockwerk", count=3, category="medium" }, { kind="tinker", count=1, category="captain" } }, pos, spread, radius }`.
- `EM:queueGroup(spec)` — телеграфируемый спавн через `arena.queue` (портал + задержка предупреждения): `{ groupId, waveIndex, count, pool={...}, unitKind=..., category="ordinary"|"captain", limits={...} }`.
- `EM:scheduleCaptain(kind, delaySec)` — отложенный телеграфируемый спавн капитана.
- `EM:setReinforcementPolicy(policy)` / `EM:cancelReinforcements()` — управление периодическими подкреплениями (`{ enabled, baseCount, interval, minInterval, cap, pool, firstDelay }`).

### Очистка временных сущностей
Любой модуль столкновения или босса обязан регистрировать создаваемые временные ресурсы в `EM`:
- `EM:trackEntity(ent, tag)` — временная сущность (`UTIL_Remove` + `trace.entityRemove` при `cleanup`).
- `EM:trackParticle(particleId)` — постоянная частица (`DestroyParticle` + `ReleaseParticleIndex` + `trace.particleDestroy`).
- `EM:trackTimer(cancelFn)` — колбэк отмены таймера/состояния, гарантированно вызываемый при `finish`/`abort`/`reset`.
- `EM:cleanup(reason)` — вызывает `def.onCleanup`, отменяет таймеры, удаляет частицы, временные сущности, все интерактивные объекты, hazards, состояние боссов и очищает `arena.clear()`.

---

## 3. Интерактивные объекты арены и опасные зоны (`objects.lua`)

Поддерживаются обычное HP и сегментированное HP (как у тотемов/башен — для зачарованных деревьев Treant, снеговиков AA, генераторов Razor, ям Meepo):

```lua
-- Регистрация интерактивного объекта
local gen = EM:registerObject({
  id = "razor_gen_1",
  kind = "razor_generator",
  tag = "generator",             -- "tree" -> tree_destroyed, "generator" -> node_destroyed
  entity = unitHandle,           -- опционально; при смерти/удалении объект закрывается автоматически
  pos = unitHandle:GetAbsOrigin(),
  radius = 350,
  segments = 6,                  -- сегментированное HP (удары по 1 делению)
  targetable = true,
  destructible = true,
  state = "idle",                -- произвольное состояние ("idle", "linking", "shielded")
  particles = { ringFxId },      -- автоматически уничтожаются при destroyObject / cleanup
  meta = { index = 1 },
  onDestroy = function(obj, reason, killer) ... end,
})

-- Смена состояния (например, защита генератора во время Static Link)
EM.objects:updateObjectState("razor_gen_1", { targetable = false, state = "linking" })

-- Нанесение урона / снятие деления HP (возвращает true при уничтожении)
local destroyed = EM:damageObject("razor_gen_1", 1, attackerHero, true)

-- Регистрация опасной зоны / телеграфа (автоматически попадает в WorldState.hazards)
local hz = EM:registerHazard({
  id = "et_splitter_1",
  kind = "earth_splitter",
  shape = "line",                -- "circle" | "line" | "ring" | "rect"
  pos = startPos,
  endPos = endPos,
  radius = 300,
  width = 300,
  owner = bossUnit,
  expiresAt = GameRules:GetGameTime() + 3.1,
  dps = 0,
  severity = 4,                  -- 1..5
  telegraph = true,
  tags = { "boss_et", "avoidable" },
  particles = { lineFx },
})
```

Зоны из `winter/combat.lua` (`Blood Rite` и `The Calling`) синхронизируются в `EM.objects` автоматически через хук `C.onZoneChange`.

---

## 4. Управление фазами и паттернами боссов (`boss_phase.lua`)

```lua
EM:registerBoss({
  id = "ogre_brute",
  kind = "ogre_brute",
  entity = bruteUnit,
  initialPhase = "phase_1",
  globalAttackGap = 2.5,
  phases = {
    { id = "phase_1", mandatory = false },
    { id = "phase_2", hpBelow = 50, mandatory = true, onEnter = function(boss) ... end },
  },
  patterns = {
    {
      id = "leap_rocks",
      phases = { "phase_1", "phase_2" },
      cooldown = 12,
      initialDelay = 4,
      duration = 2.2,
      priority = 10,
      tags = { "aoe", "telegraph" },
      canExecute = function(boss, world) return world.aliveHeroCount > 0 end,
      execute = function(boss, hint, world)
        -- hint может содержать целевого героя или точку от внешнего контроллера
      end,
    },
    {
      id = "four_fissures",
      phases = { "phase_2" },
      cooldown = 18,
      duration = 4.0,
      priority = 8,
      tags = { "terrain", "zone_split" },
      execute = function(boss, hint, world) ... end,
    },
  },
})
```

Принципы безопасности (§2.4.0, §8.4.3):
- Обязательные переходы (`mandatory = true`) срабатывают первыми и не могут быть отменены контроллером.
- Внешний контроллер (`selectBossAttack`) выбирает **только** из `eligiblePatterns` (прошедших проверку фазы, КД, `busyUntil` и `canExecute`).
- Окна уязвимости оформляются через `EM.bosses:setWindow(bossId, { kind = "vulnerability", duration = 4 })` и автоматически публикуют `boss_window_opened` / `boss_window_closed`.

---

## 5. Модель мира (`world_state.lua`) и шина событий (`events.lua`)

### Снимок мира `EM:getWorldSnapshot(force)`
Обновляется с кэшем `0.2s` (сбрасывается при уроне/смерти/спавне). Структура:
- `time`: текущее игровое время.
- `encounter`: `{ id, title, kind, active, round, phase, elapsed, duration, remaining, evacuationOpen, waveCount, captainSpawned }`.
- `heroes[]`: `{ playerId, entity, entindex, unitName, alive, reincarnating, pos, hp, maxHp, hpPct, mana, maxMana, manaPct, gold, hearts, recentDamage, distanceToCenter, nearestAllyDistance, avgAllyDistance, activeGifts, abilities[], status{stunned,silenced,rooted,disarmed,invulnerable,scepter,shard}, semantics{} }`.
- `enemies[]`: `{ entity, entindex, unitName, kind, category, role, groupId, alive, pos, hp, maxHp, hpPct, target, tags, status{} }`.
- `enemyCount`, `pendingCount`, `enemyCountsByKind`, `enemyCountsByCategory`.
- `bosses[]`: `{ id, kind, phase, alive, hpPct, activeAttack, window }`.
- `objects[]`: живые интерактивные объекты арены.
- `hazards[]`: активные опасные области и телеграфы.
- `environment`: `{ center, safeRadius, unavailableZones }`.
- `counters`: `{ heroDowns, heroRevives, enemiesKilled, totalHeroDamage }`.
- `recentEvents`: события за последние 10 с.

### Расширение семантики героев без правок их кода (§8.6)
Любой модуль может зарегистрировать провайдер семантических фактов (например, долг Void или перегрузку Io):
```lua
EM.world:registerSemanticProvider("gold_obligation", function(hero, heroSnap, runState)
  -- вернуть структурированный факт или nil
end)
```

### Стандартные события (`EM.events`)
- Жизненный цикл: `encounter_started`, `encounter_evacuation_opened`, `encounter_finished`, `encounter_reset`, `encounter_aborted`.
- Спавн: `group_queued`, `group_spawned`, `unit_spawned`, `reinforcement_triggered`, `captain_spawned`, `boss_spawned`.
- Бой: `hero_damaged`, `hero_down`, `hero_revived`, `unit_died`, `ability_cast`.
- Объекты и угрозы: `object_registered`, `object_state_changed`, `object_damaged`, `object_destroyed`, `tree_destroyed`, `node_destroyed`, `hazard_created`, `hazard_updated`, `hazard_removed`.
- Боссы и решения: `boss_phase_changed`, `boss_attack_requested`, `boss_attack_started`, `boss_attack_finished`, `boss_window_opened`, `boss_window_closed`, `director_decision`.

Подписка:
```lua
local token = EM.events:on("node_destroyed", function(ev) ... end)
EM.events:off("node_destroyed", token)
local last20 = EM.events:getHistory({ limit = 20 })
```

---

## 6. Подключение внешнего контроллера (будущий AI Director)

Замена сценарного контроллера на AI Director выполняется одним вызовом `EM:setController(controller)` без изменения кода комнат и боссов:

```lua
local MyDirector = {
  name = "ai_director_v1",
  onEncounterStart = function(self, ctx, world) end,
  onTick = function(self, ctx, world, dt)
    -- Может вызывать ctx.manager:queueGroup(...), ctx.manager:setReinforcementPolicy(...)
  end,
  onEvent = function(self, ctx, event, world) end,
  onEncounterEnd = function(self, ctx, reason, world) end,

  -- Внешний выбор цели врага (nil -> ближайший живой герой)
  selectTarget = function(self, unit, candidates, ctx, world) return nil end,

  -- Внешний приказ врагу (nil -> стандартный combat.order + автоатака)
  -- Поддерживаемые action: "attack", "move", "retreat", "hold", "cast"
  selectUnitBehavior = function(self, unit, target, dist, ctx, world) return nil end,

  -- Внешний выбор атаки босса из допустимых (nil -> приоритетный по умолчанию)
  selectBossAttack = function(self, bossState, eligiblePatterns, ctx, world)
    return eligiblePatterns[1].id, nil
  end,

  -- Опциональный совет по необязательному переходу фазы (nil -> без смены)
  selectBossPhase = function(self, bossState, ctx, world) return nil end,
}

GameRules.WinterEncounters:setController(MyDirector)
```

Жёсткие лимиты (`maxTotalEnemies`, `maxPendingSpawns`, `perKindCap`, `maxHazards`) проверяются в `director_api.lua` и `objects.lua` независимо от выбранного контроллера.

---

## 7. Пример регистрации нового столкновения (для других агентов)

```lua
local Registry = require("winter.encounters.registry")

Registry.register({
  id = "mechanical",
  title = "Механическая мастерская",
  kind = "normal",
  pool = { "gaoler", "gaoler", "clockwerk" },
  captain = "tinker",
  captainAt = 16,
  limits = {
    maxTotalEnemies = 64,
    perKindCap = { tinker = 4 },
  },
  onStart = function(manager, state)
    -- Подписка на события, спавн стартовых объектов арены
  end,
  onTick = function(manager, state, dt, world)
    -- Специфическая логика комнаты (если нужна)
  end,
  onCleanup = function(manager, state, reason)
    -- Дополнительная очистка специфичных для комнаты данных
  end,
})
```

---

## 7.1 Обязательная регистрация в универсальном тестовом инструментарии

**Обязательный стандарт готовности контента:** каждое новое обычное столкновение и каждый новый босс **должны** разрабатываться одновременно с регистрацией инструментов независимого тестирования в `GameRules.WinterTestTools` (`winter/test_tools.lua`, контракт — [docs/DEV_PANEL_CONTRACT.md](DEV_PANEL_CONTRACT.md)):
- регистрация всех новых типов противников через `TT:registerUnit(...)` (с доступными способностями для ручного вызова);
- регистрация провайдера столкновения/босса через `TT:registerProvider(...)` (запуск/остановка/перезапуск, отдельный спавн каждого типа врагов с количеством, ручной запуск каждой особой способности/фазы, переключение ИИ, лечение и полная очистка сущностей/снарядов);
- отсутствие ручных конкурирующих панелей в Panorama: UI формируется динамически из серверного `manifest`.

---

## 8. Технические ограничения, требующие проверки непосредственно в Dota 2

На удалённой машине нет клиента Dota 2 / Source 2 и интерпретатора Lua, поэтому следующие моменты **не могут быть подтверждены статически** и требуют локального запуска (`dota_launch_custom_game winter_coop winter_coliseum` с `-condebug`):

1. **Прохождение самотеста `check_encounters.lua` в движке:** проверить отсутствие `[WC] ERROR encounter self-test` и наличие `[WC] encounter infrastructure self-test passed` при `Activate()`.
2. **Точность игровых событий `entity_hurt` и `entity_killed` в актуальном патче Dota 2:** проверить, что `e.entindex_killed`, `e.damage`, `e.entindex_attacker`, `e.entindex_inflictor` корректно заполняют `WorldState.heroes[].recentDamage` и `counters.enemiesKilled` без Lua-ошибок при уроне от заклинаний, DoT, призванных юнитов и самоубийства.
3. **Нативная работа `combat.lua` + `onZoneChange`:** убедиться, что создание, рост радиуса и удаление зон `Blood Rite` (Bloodseeker) и `The Calling` (Death Prophet) корректно создают и удаляют записи `hazards` без утечек и без просадок FPS на тике `0.033s`.
4. **Совместимость `addon_game_mode.lua` + `Encounters:start/update/finish/abort` с `-wc round 1/2` и `-wc repeat`:** проверить переходы `lobby -> prepare -> fight (round 1) -> rest -> fight (round 2) -> won`, а также прерывание боя через `-wc round` и вайп команды (`lost`).
5. **Производительность `WorldState:getSnapshot` при 4 героях и 64 врагах:** замерить реальное время сборки снимка на тике `0.2s` (особенно обход способностей `GetAbilityByIndex(0..5)` и модификаторов).
6. **Приказы `applyBehaviorCommand` (`MoveToPosition`, `CastAbilityOnTarget`, `Stop`) на реальных крипах/капитанах:** проверить приоритеты приказов с `modifier_wc_rage`, `modifier_wc_flight`, `modifier_winter_mute` и нативным `C.order`.
7. **Удаление сущностей `UTIL_Remove` / `ParticleManager:DestroyParticle` в `objects.lua` и `manager.lua`:** подтвердить через `-wc log on` и `-wc leaks` после окончания раунда, что `live_entities=0` и `live_particles=0` для временных объектов столкновения.
