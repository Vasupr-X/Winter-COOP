# Косметические наборы и анимированные портреты — план пилота на 1 боссе (Elder Titan)

**Статус:** Фаза 0 + Фаза 1 реализованы на `dev/r7-trunk` (интегрировано в Playtest Package 2), ожидается батчевая L3/L4-проверка пилота.  
**Жёсткая граница охвата:** **строго 1 пилотный босс — `npc_winter_elder_titan_boss`** (комплект *Frostivus 2018 Blades of the Terraforge*). **НЕ** трогать других боссов (`aa`, `treant`, `ogre_duo`, `razor`, `enigma`, `jakiro`), **НЕ** трогать `npc_heroes_custom.txt` и `winter/wardrobe.lua` до завершения L3+L4 пилота.

### Легенда эпистемических тегов
- `[PRACTICALLY_CONFIRMED]` — подтверждено в локальном `pak01_dir` / приёмке `4c47c1c`.
- `[DOCUMENTED]` — подтверждено кодом репозитория, ModDota, Liquipedia или Valve custom games.
- `[HYPOTHESIS]` — требует проверки на L3/L4.
- `[TECH_LIMITATION]` — известное ограничение движка/репозитория.
- `[UNVERIFIED_VPK]` — не проверено в локальном `pak01_dir.vpk` / Phase-2 `items_subset.json`.

---

## 1. Фактическое состояние репозитория (`dev/r7-trunk`)

1. **Скрипт экспорта Phase 2 (`tools/export_dota2_catalog.ps1`) и локальный кэш патча `7052` (`local_vpk_cache/auto-7052/auto/items_subset.json` и `portraits_base.json`, gitignored)** использованы для верификации всех 5 `ItemDef` и базовой камеры портрета.
2. **Все 5 `.vmdl`-моделей комплекта подтверждены в локальном `pak01_dir` Codex'ом** (`ELDER_TITAN_FLOOR_R7.md:11`) `[PRACTICALLY_CONFIRMED]`:
   - `models/items/elder_titan/frostivus_2018forgemaster_weapon/frostivus_2018forgemaster_weapon.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_back/frostivus_2018forgemaster_back.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_arm/frostivus_2018forgemaster_arm.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_head/frostivus_2018forgemaster_head.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_shoulder/frostivus_2018forgemaster_shoulder.vmdl`
3. **Подтверждённые по патчу `7052` (`items_subset.json`) `ItemDef` комплекта *Blades of the Terraforge*:**
   - `Wearable1` — **Head:** `26892` (`frostivus_2018forgemaster_head.vmdl`)
   - `Wearable2` — **Shoulder:** `26893` (`frostivus_2018forgemaster_shoulder.vmdl`)
   - `Wearable3` — **Weapon:** `26894` (`frostivus_2018forgemaster_weapon.vmdl`)
   - `Wearable4` — **Arms:** `26896` (`frostivus_2018forgemaster_arm.vmdl`)
   - `Wearable5` — **Back:** `26897` (`frostivus_2018forgemaster_back.vmdl`)
   - **Исключено:** `26924` (Bundle *Blades of the Terraforge* — подтверждён в `items_subset.json`); `26895` отсутствует в отфильтрованном `items_subset.json` (не является wearable) и не подключается. На `npc_winter_elder_titan_boss` флаг `DisableWearables` **не** ставится.
   - У всех 5 wearable-записей в `items_subset.json` патча `7052` подтверждено `"styles": []` и `"visual_modifiers": []` (`[PRACTICALLY_CONFIRMED]`); поведение в живом движке проверяется на L3/L4 `[HYPOTHESIS]`.
4. **Реализация Elder Titan после Фазы 1 (`npc_units_custom.txt:985-1022`, `elder_titan_cfg.lua:72`, `elder_titan.lua:90-94, 483-494`):**
   - `BaseClass: "npc_dota_creature"`, `Model: "models/heroes/elder_titan/elder_titan.vmdl"`, `ModelScale: "1.55"`, `ConsideredHero: "1"`.
   - В `npc_winter_elder_titan_boss` добавлен блок `"Creature" { "AttachWearables" { "Wearable1".."Wearable5" } }` с 5 подтверждёнными `ItemDef` (`26892`, `26893`, `26894`, `26896`, `26897`).
   - В `elder_titan_cfg.lua` включён `useNativeWearables = true` `[П]`; спавн 5 `prop_dynamic` (`et_equipment`) в `elder_titan.lua` обёрнут в `if not ET.CFG.useNativeWearables then ... end` (**0** `et_equipment` при `useNativeWearables == true`).
   - `PrecacheResource("model", path, ctx)` для 5 путей `gear` в `ET.precache(ctx)` сохранён (безопасно, идемпотентно, снижает hitch).
   - **Базовая запись портрета по патчу `7052` (`portraits_base.json`) для `"models/heroes/elder_titan/elder_titan.vmdl"`:**
     - `PortraitPosition`: `"184.21 -118.40 194.59"`
     - `PortraitAngles`: `"356.47 143.29 350.00"`
     - `PortraitFOV`: `"18"`
     - Отдельный `scripts/npc/portraits.txt` в итерации 1 **не создаётся** (тестируется нативное наследование с `AttachWearables`).
5. **Игроки (`npc_heroes_custom.txt`, `wardrobe.lua`):**
   - У 15 из 16 героев стоит `"DisableWearables" "1"` (только `wisp` = `"0"`). `wardrobe.lua` вызывает `strip(h)` и вешает `prop_dynamic` только на героев игроков; к `elder_titan.lua` он не подключается `[DOCUMENTED]`.
6. **Портрет Elder Titan на `4c47c1c`:** имеет статус `UNVERIFIED` (не был проверен/подтверждён в ходе боевого L4-теста; см. `ELDER_TITAN_R7.md:100`) `[PRACTICALLY_CONFIRMED]`.

---

## 2. Сравнение механизмов косметики: `Creature { AttachWearables { ItemDef } }` vs `prop_dynamic` + `FollowEntity`

| Критерий | `prop_dynamic` + `FollowEntity` (сейчас) | `Creature { AttachWearables { ItemDef } }` |
|---|---|---|
| **Тип сущностей** | 5 отдельных `prop_dynamic` (`mgr:trackEntity`) | Нативные `dota_item_wearable` под управлением движка `[DOCUMENTED]` |
| **Нативные particle-эффекты/стили скина** | Не подключаются автоматически (нужно вручную искать и вешать VPCF) `[TECH_LIMITATION]` | Предположительно подключаются по схеме `items_game.txt` (`[HYPOTHESIS]` — проверить для `npc_dota_creature` на L3/L4!) |
| **Отображение в анимированном портрете** | Высокий риск, что `prop_dynamic` не попадёт в сцену портрета (нужно проверить) `[HYPOTHESIS]` | Нативный путь Valve для `npc_dota_creature` (используется в PvE-ивентах) `[DOCUMENTED]`; отображение в портрете проверить в L4 `[HYPOTHESIS]` |
| **Анимации, ragdoll, смерть, Fog of War, масштаб `1.55`** | Может отставать/просвечивать/не скрываться синхронно; нужен ручной `W.hide` | Полная синхронизация через кости, visibility и `ModelScale` `[DOCUMENTED]` |
| **Риск двойной геометрии** | Нет, если только `prop_dynamic` | **Критический**, если забыть отключить спавн `prop_dynamic` в `elder_titan.lua:484-490`! |
| **Ошибки KV / устаревшие ItemDef** | Не зависит от `items_game.txt` | Зависит от актуального `ItemDef` в `pak01_dir` (если слот/ID устарел, слот пустует или пишет ошибку в консоль) `[TECH_LIMITATION]` |
| **Универсальность на героев игроков** | Уже используется в `wardrobe.lua` | Не заменяет `wardrobe.lua` напрямую (экономика/серверные косметики игроков и `DisableWearables "1"` — отдельная задача) |

**Вывод для пилота:** проверять `Creature { AttachWearables { ... } }` на **1 боссе (`npc_winter_elder_titan_boss`)**, держа флаг `useNativeWearables = true` в `elder_titan_cfg.lua`.

> **ВАЖНО (связанность отката KV + CFG):** простое переключение `useNativeWearables = false` в `elder_titan_cfg.lua` **НЕ** является безопасным откатом! Без одновременного удаления блока `"Creature" { "AttachWearables" { ... } }` из `npc_winter_elder_titan_boss` в `npc_units_custom.txt` движок наденет 5 нативных `dota_item_wearable`, а Lua дополнительно заспавнит 5 `prop_dynamic` → **двойная геометрия**! Откат на `prop_dynamic` обязан менять оба файла атомарно.

*(Примечание по вложенности KV: `"Creature" { "AttachWearables" { ... } }` используется в пилоте по контракту `npc_dota_creature`; фактический парсинг и отсутствие ошибок в консоли живой сборки патча `7052` подлежат проверке на L3/L4 `[HYPOTHESIS]`.)*

---

## 3. Исследование анимированных портретов (`scripts/npc/portraits.txt`)

1. **Эпистемический статус `portraits.txt` в Dota 2 (патч `7052`):**
   - Базовый `portraits.txt` (по верификации `portraits_base.json` патча `7052`) **уже содержит** запись для `"models/heroes/elder_titan/elder_titan.vmdl"`: `PortraitPosition "184.21 -118.40 194.59"`, `PortraitAngles "356.47 143.29 350.00"`, `PortraitFOV "18"`.
   - Поведение камеры Panorama `<DOTAPortrait>` именно для `npc_dota_creature` с `ModelScale = 1.55` и нативными `AttachWearables` по-прежнему требует **прямой проверки на L3/L4** `[HYPOTHESIS]`.
2. **Три проверяемые гипотезы, почему портрет Elder Titan не подтверждён на `4c47c1c`:**
   - **H1:** В боевом чек-листе портрет просто не осматривался (`UNVERIFIED`).
   - **H2:** Движок **уже наследует** анимированный портрет Elder Titan по `Model = "models/heroes/elder_titan/elder_titan.vmdl"`, но при `prop_dynamic` босс выглядит в портрете «голым» (без Frostivus-сета) либо с искажённым кадрированием из-за `ModelScale = 1.55`.
   - **H3:** Для `npc_dota_creature` без записи в `portraits.txt` / без ModelDoc-камеры кадрирование сползает (чёрный квадрат, ноги, обрезанная голова, статичная поза).
3. **Стратегия: наследование по умолчанию, точечный override — только при доказанной поломке:**
   - **ЗАПРЕЩЕНО** копировать/перезаписывать целиком базовый `scripts/npc/portraits.txt` (это ломает обновления 120+ героев).
   - **Шаг 1:** Сначала проверить в L4 **без** собственного `portraits.txt`, что показывает портрет `npc_winter_elder_titan_boss` с нативным `AttachWearables`.
   - **Шаг 2 (только если H2/H3 подтвердились в L4):** проверить формат override аддона (поддерживает ли текущая версия Dota 2 слияние/override `game/dota_addons/winter_coop/scripts/npc/portraits.txt` только для одного ключа `"models/heroes/elder_titan/elder_titan.vmdl"` либо кастомного имени юнита — не затрагивая остальных героев!).
   - **Внимание (риск конфликта ключа по модели):** если `portraits.txt` индексируется **по пути модели**, то переопределение `"models/heroes/elder_titan/elder_titan.vmdl"` затронет **и** героя-игрока Elder Titan (если он когда-нибудь будет добавлен), поэтому проверять оба варианта (ключ юнита vs ключ модели) и сверять в L4, что портреты обычных героев не изменились.

---

## 4. Пошаговый план пилота (строго по воротам L3 → L4)

### Фаза 0 — Офлайн-подготовка L3 — `[ВЫПОЛНЕНО на dev/r7-trunk, данные патча 7052]`
1. [x] По данным `local_vpk_cache/auto-7052/auto/items_subset.json` зафиксированы все **5** `ItemDef` комплекта *Blades of the Terraforge* (`Head=26892`, `Shoulder=26893`, `Weapon=26894` с `slot: null`, `Arms=26896`, `Back=26897`; `"styles": []`, `"visual_modifiers": []`; bundle `26924` исключён, `26895` отсутствует в wearable-подмножестве).
2. [x] Для `npc_winter_elder_titan_boss` (`npc_dota_creature`) принята схема `"Creature" { "AttachWearables" { "Wearable1".."Wearable5" { "ItemDef" "..." } } }` без `DisableWearables`. *(Фактический парсинг живым движком проверить на L3/L4 `[HYPOTHESIS]`.)*
3. [x] По данным патча `7052` (`portraits_base.json`) подтверждена базовая запись `"models/heroes/elder_titan/elder_titan.vmdl"`: `PortraitPosition "184.21 -118.40 194.59"`, `PortraitAngles "356.47 143.29 350.00"`, `PortraitFOV "18"`. *(ModelDoc `attach_portrait` не проверялся в этом чекауте — оценить в L4.)*

### Фаза 1 — Минимальная правка пилота (ТОЛЬКО Elder Titan) — `[ВЫПОЛНЕНО на dev/r7-trunk, ожидает L3/L4]`
1. [x] В `npc_units_custom.txt` (строго внутри `npc_winter_elder_titan_boss`) добавлен блок `"Creature" { "AttachWearables" { ... } }` с 5 `ItemDef` (`26892`, `26893`, `26894`, `26896`, `26897`).
2. [x] В `elder_titan_cfg.lua` добавлен флаг `useNativeWearables = true` `[П]`; в `elder_titan.lua` спавн 5 `prop_dynamic` обёрнут в `if not ET.CFG.useNativeWearables then ... end`, а `PrecacheResource("model", path, ctx)` для `gear` сохранён. *(Откат требует одновременного удаления `AttachWearables` из `npc_units_custom.txt` и выставления `useNativeWearables = false`!)*
3. [x] `scripts/npc/portraits.txt` **не** создавался в итерации 1 — сначала проверяется нативное наследование с `AttachWearables`.
4. [x] Добавлена независимая L2-проверка `L2_PKG2_ET_COSMETICS_PILOT` в `tools/smoke_mock_dota.lua` (проверяет точные 5 `ItemDef`, отсутствие `DisableWearables`, пилотную границу на других юнитах, отсутствие `portraits.txt`, 0 `et_equipment` при `useNativeWearables = true`, 5 `et_equipment` + очистку при `false`, и прекэш 5 `.vmdl`). `wardrobe.lua`, `npc_heroes_custom.txt` и другие боссы не затронуты.

### Фаза 2 — Критерии прохождения L3 и L4 (гейт до масштабирования)

**`L3_ENGINE_TECH`:**
- [x] Все 5 `ItemDef` совпали с `model_player` из `local_vpk_cache/auto-7052/auto/items_subset.json` (0 Loading Screen / чужих стилей).
- [x] `L1_STATIC` и `L2_MOCK_LUA` зелёные; проверено (`L2_PKG2_ET_COSMETICS_PILOT`), что при `useNativeWearables = true` `elder_titan.lua` не создаёт сущностей `"et_equipment"`.
- [ ] В логах локальной загрузки карты/спавна босса нет ошибок `ItemDef` / missing model / wearable KV parse errors.

**`L4_AUTHOR_PLAYTEST` (владелец, антиформализм: KV-запись ≠ качество!):**
- [ ] **Модель в бою:** все 5 частей *Blades of the Terraforge* сидят на скелете, нет Z-fighting/двойных моделей, масштаб `1.55` корректен во время ходьбы, автоатаки, `ACT_DOTA_ANCESTRAL_SPIRIT`, `ACT_DOTA_CAST_ABILITY_1` (Echo Stomp), `ACT_DOTA_CAST_ABILITY_5` (Earth Splitter), смерти и FoW/появления.
- [ ] **Наличие частиц/анимаций комплекта:** зафиксировать, проигрываются ли родные эффекты/частицы предметов (если они есть в `items_subset.json`).
- [ ] **Анимированный портрет (при клике на босса):**
  - видны голова и плечи (а не ноги, пустота или чёрный квадрат),
  - портрет **живой** (дышит/анимирован, реагирует на idle),
  - **внутри портрета** видны части *Blades of the Terraforge*,
  - нет артефактов обрезки, мерцания или поломки портретов игроков (Sven/Lich/и т.д.).
- [ ] **Стресс-сброс:** `-wc boss restart` и `-wc boss stop` — нет осиротевших `dota_item_wearable`, нет просадки FPS и новых ошибок в консоли клиента.

### Правило масштабирования (Go / No-Go)
- **Только после `PASS` всех пунктов L4 на Elder Titan** принять решение по шаблону для остальных боссов (`npc_winter_aa_boss`, `npc_winter_treant_boss`, `npc_winter_ogre_*`, `npc_winter_razor_boss`, `npc_winter_enigma_boss`, `npc_winter_jakiro_boss`) — по одному, через `items_subset.json`.
- Если нативное наследование портрета сломано (H3) — сделать **отдельный** минимальный L3/L4-тест точечного override `portraits.txt` (только 1 запись для ET) перед любым расширением.
- **`wardrobe.lua` и герои игроков (`DisableWearables "1"`)** рассматривать отдельным исследованием после боссов — автоматический перенос запрещён.

---

### Короткая сводка проверенных путей для протокола
- `map-generator/build.cjs` (стр. 11, 13, 28–31, 40–45, 47–60)
- `map-generator/global-light.txt`, `map-generator/dota-lighting.txt`, `map-generator/footer.txt`, `map-generator/world-bounds.txt`, `map-generator/mats.txt` (стр. 486, 491, 566, 635, 658, 863, 864, 900, 19263, 27558, 27578, 27582)
- `content/dota_addons/winter_coop/models/wc_et/pit.vmdl` (стр. 13)
- `scripts/vscripts/winter/bosses/titan_floor.lua`, `titan_spirit.lua`, `elder_titan.lua`, `elder_titan_cfg.lua`, `winter/wardrobe.lua`
- `scripts/npc/npc_units_custom.txt` (стр. 985–1022), `scripts/npc/npc_heroes_custom.txt` (стр. 4–19)
- `tools/smoke_mock_dota.lua` (стр. 611–632, 1054–1064, 1094–1096, 1532, 1674)
- `docs/technical-findings/ELDER_TITAN_FLOOR_R7.md`, `docs/technical-findings/ELDER_TITAN_R7.md`, `Winter_Coop_Knowledge_Base.md` (§17.8, стр. 2979–3023)
- `docs/reference/dota2/resources/EFFECTS_AND_ANIMATION.md`, `assets.csv`, `resource_references.csv`
