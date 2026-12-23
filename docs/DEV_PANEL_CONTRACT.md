# Контракт универсальной панели разработчика (Server ↔ Panorama)

Документ фиксирует архитектуру и протокол обмена данными между серверным реестром `winter/test_tools.lua` (`GameRules.WinterTestTools`) и клиентской панелью Panorama (в разработке локального Codex). Клиентские файлы Panorama в этой ветке **намеренно не редактируются**, чтобы не перезаписывать параллельную работу.

---

## 1. Принципы архитектуры
- **Единый источник истины:** все кнопки Panorama и все чат-команды `-wc` вызывают один серверный метод `GameRules.WinterTestTools:execute(playerId, actionId, params)`.
- **Без ручной вёрстки под каждого босса/столкновение:** каждый босс (включая Ogre Duo, Treant и последующих) и каждое обычное столкновение (включая Mechanical, Wolf, Ghost и последующих) регистрирует свои действия и юнитов через `registerProvider(...)` и `registerUnit(...)`. Panorama строит кнопки и списки динамически из поля `manifest`.
- **Строгая серверная проверка прав:** все действия доступны **только** в `test` режиме (`Mode.cfg().testCommands == true`). В `game` режиме сервер отклоняет вызовы и возвращает ошибку в `state.debug.lastError`.
- **Фактическое состояние игры:** после каждого действия сервер отправляет свежий снимок реального состояния (`state`), а не локальное состояние кнопок.

---

## 2. События CustomGameEventManager

### Клиент → Сервер
1. **`wc_dev_request_state`** — запрос манифеста и актуального состояния (вызывается при открытии/загрузке панели):
   ```json
   { "includeManifest": 1 }
   ```
2. **`wc_dev_action`** — выполнение любого зарегистрированного действия:
   ```json
   {
     "actionId": "mech.cast_cog",
     "targetEntIndex": 412,
     "params": { "count": 2, "side": "enemy" }
   }
   ```
   *(Если панель передаёт текущий `Players.GetLocalPlayerPortraitUnit()` в `targetEntIndex`, сервер автоматически использует выбранного юнита.)*

### Сервер → Клиент
3. **`wc_dev_state`** — ответ сервера конкретному игроку:
   ```json
   {
     "manifest": {
       "version": 1,
       "categories": [
         { "id": "heroes", "label": "Герои", "order": 1 },
         { "id": "encounters", "label": "Столкновения", "order": 2 },
         { "id": "bosses", "label": "Боссы", "order": 3 },
         { "id": "units", "label": "Юниты", "order": 4 },
         { "id": "rules", "label": "Правила игры", "order": 5 },
         { "id": "debug", "label": "Отладка", "order": 6 }
       ],
       "heroes": { "active": ["sven", "..."], "deferred": ["rubick", "bane"] },
       "encounters": [{ "id": "wolf", "title": "..." }, { "id": "mechanical", "title": "..." }],
       "bosses": [{ "id": "ogre_duo", "title": "..." }],
       "unitCatalog": [{ "kind": "tinker", "title": "Tinker (Капитан)", "supportsAlly": true, "supportsEnemy": true, "abilities": [{ "id": "cog", "label": "Запустить ког" }] }],
       "providers": [{ "id": "mechanical", "title": "Механическая мастерская", "category": "encounters", "actionIds": ["mech.cast_cog", "..."] }],
       "actions": [{ "id": "mech.cast_cog", "label": "Запустить ког", "category": "encounters", "providerId": "mechanical", "params": [], "requiresTarget": "unit", "available": true }]
     },
     "state": {
       "time": 124.5,
       "mode": "test",
       "testAllowed": true,
       "hero": { "unitName": "...", "level": 30, "hp": 1400, "maxHp": 2800, "scepter": true, "shard": true, "godmode": false, "freeSpells": false, "gifts": [1,1,1,1] },
       "encounter": { "id": "mechanical", "title": "Механическая мастерская", "kind": "normal", "wave": 2, "active": true, "enemyCount": 7, "objectCount": 2, "hazardCount": 3 },
       "bosses": [{ "id": "...", "phase": "...", "phases": [], "patterns": [], "alive": true, "hp": 12000, "maxHp": 14000, "aiPaused": false }],
       "units": [{ "entindex": 412, "kind": "tinker", "side": "enemy", "hp": 1950, "maxHp": 1950, "aiPaused": false, "abilities": [] }],
       "providerStates": { "mechanical": { "activeCogs": 1, "activeRockets": 0, "tinkerCount": 1 } },
       "rules": { "godmode": false, "freeSpells": false, "enemyAiEnabled": true, "bossAutoAttacks": true, "timescale": 1.0, "hearts": 3 },
       "debug": { "logOn": true, "lastError": null, "recentErrors": [], "lastResult": { "actionId": "...", "message": "..." } }
     }
   }
   ```

---

## 3. Требования к клиентской части Panorama (для интеграции с существующей панелью огров)
- Развивать существующую тестовую панель (не создавать вторую конкурирующую панель), сохранив все текущие кнопки тестирования огров через `registerProvider` в разделе `bosses`.
- Поддержать: сворачивание/разворачивание, закрепление (pin), переключение 6 вкладок (`categories`), вертикальную прокрутку длинных списков, `hittest="false"` вне тела панели (не блокировать управление героем и камерой), отображение `state.debug.lastError` в футере панели.
- Передавать текущий портретный юнит игрока (`Players.GetLocalPlayerPortraitUnit()`) как `targetEntIndex` при нажатии действий с `requiresTarget == "unit"`.

---

## 4. Подключение нового босса или столкновения (3 строчки)
```lua
local TT = GameRules.WinterTestTools
if TT then
  TT:registerUnit({ kind = "tinker", title = "Tinker (Капитан)", encounterId = "mechanical", abilities = { ... } })
  TT:registerProvider({ id = "mechanical", title = "Механическая мастерская", category = "encounters", actions = { ... }, getState = fn })
end
```
После регистрации новые кнопки и юниты автоматически попадают в `manifest` без правок Panorama.

## R1 • передача большого каталога

Клиент winter.js запрашивает includeManifest=1, chunked=1. В wc_dev_state сначала приходит state, далее section/offset (с единицы)/rows и завершающий manifest с chunked=1. Обычный запрос без chunked сохраняет полное сообщение. Открытая панель запрашивает только состояние раз в секунду после получения каталога. Ответ действия содержит feedback и success. Цель берётся из выделения, проверка и выполнение остаются в WinterTestTools. Отдельные кнопки огров вызывают OgreDuo.debugCommand через реестр.
