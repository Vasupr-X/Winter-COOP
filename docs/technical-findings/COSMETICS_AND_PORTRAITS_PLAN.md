# Косметические наборы и анимированные портреты — план пилота на 1 боссе (Elder Titan)

**Статус:** исследовательский план пилота (`dev/r7-trunk` @ `6c61f4f`).  
**Жёсткая граница охвата:** **строго 1 пилотный босс — `npc_winter_elder_titan_boss`** (комплект *Frostivus 2018 Blades of the Terraforge*). **НЕ** трогать других боссов (`aa`, `treant`, `ogre_duo`, `razor`, `enigma`, `jakiro`), **НЕ** трогать `npc_heroes_custom.txt` и `winter/wardrobe.lua` до завершения L3+L4 пилота.

### Легенда эпистемических тегов
- `[PRACTICALLY_CONFIRMED]` — подтверждено в локальном `pak01_dir` / приёмке `4c47c1c`.
- `[DOCUMENTED]` — подтверждено кодом репозитория, ModDota, Liquipedia или Valve custom games.
- `[HYPOTHESIS]` — требует проверки на L3/L4.
- `[TECH_LIMITATION]` — известное ограничение движка/репозитория.
- `[UNVERIFIED_VPK]` — не проверено в локальном `pak01_dir.vpk` / Phase-2 `items_subset.json`.

---

## 1. Фактическое состояние репозитория (`6c61f4f`)

1. **Детерминированный скрипт экспорта Phase 2 (`tools/export_dota2_catalog.ps1`) подготовлен на `dev/r7-trunk`**, но авто-извлечённый каталог `docs/reference/dota2/catalog/auto/items_subset.json` ещё требует разового локального запуска Codex против `pak01_dir` `[PRACTICALLY_CONFIRMED]`.
2. **Все 5 `.vmdl`-моделей комплекта подтверждены в локальном `pak01_dir` Codex'ом** (`ELDER_TITAN_FLOOR_R7.md:11`) `[PRACTICALLY_CONFIRMED]`:
   - `models/items/elder_titan/frostivus_2018forgemaster_weapon/frostivus_2018forgemaster_weapon.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_back/frostivus_2018forgemaster_back.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_arm/frostivus_2018forgemaster_arm.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_head/frostivus_2018forgemaster_head.vmdl`
   - `models/items/elder_titan/frostivus_2018forgemaster_shoulder/frostivus_2018forgemaster_shoulder.vmdl`
3. **Предварительные `ItemDef` из внешнего справочника (Liquipedia, `[DOCUMENTED]`, НЕ подтверждены в локальном `items_subset.json` → `[UNVERIFIED_VPK]`):**
   - Bundle *Blades of the Terraforge* (Wintry Treasure 2022 / Dota Plus Shard Shop): `26924`
   - Weapon: `26894`
   - Back: `26897`
   - *(Внимание: `26895` — Loading Screen, НЕ надевать!)*
   - Arm, Head, Shoulder: **точные `ItemDef` НЕ подтверждены — ЗАПРЕЩЕНО угадывать!** Извлечь строго из локального `pak01_dir/scripts/items/items_game.txt` → `items_subset.json`.
4. **Текущая реализация Elder Titan (`npc_units_custom.txt:985-1011`, `elder_titan.lua:90-94, 484-490`):**
   - `BaseClass: "npc_dota_creature"`, `Model: "models/heroes/elder_titan/elder_titan.vmdl"`, `ModelScale: "1.55"`, `ConsideredHero: "1"`.
   - Экипировка сейчас сделана через ручной спавн 5 `prop_dynamic` + `item:FollowEntity(boss, true)` + `mgr:trackEntity(item, "et_equipment")`.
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

**Вывод для пилота:** проверять `Creature { AttachWearables { ... } }` на **1 боссе (`npc_winter_elder_titan_boss`)**, держа простой переключатель/откат на текущий `prop_dynamic` в `elder_titan_cfg.lua` (`useNativeWearables = true/false`, чтобы гарантированно исключить двойную геометрию и обеспечить мгновенный откат при проблеме в L4).

*(Примечание по вложенности KV: сверить по локальному `pak01_dir` / официальным аддонам Valve `dungeon`/`aghanim`, находится ли `"AttachWearables"` строго внутри блока `"Creature" { ... }` в текущей версии движка `[UNVERIFIED_VPK]`, т.к. на ModDota встречается также корневое написание.)*

---

## 3. Исследование анимированных портретов (`scripts/npc/portraits.txt`)

1. **Эпистемический статус `portraits.txt` в Dota 2 2026:**
   - В поиске по `SteamTracking/GameTracking-Dota2` прямой файл `portraits.txt` не проиндексирован, а часть сторонних описаний смешивает Source 1 и Source 2 `[TECH_LIMITATION]`. В то же время наследование портрета по пути модели (`"models/heroes/elder_titan/elder_titan.vmdl"`), ModelDoc-камеры (`attach_portrait`) и Panorama `<DOTAPortrait>` требуют **прямой проверки в локальном `pak01_dir` (Codex L3)** — `[UNVERIFIED_VPK]`.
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

### Фаза 0 — Офлайн-подготовка L3 (Codex, только чтение `pak01_dir`, без запуска Dota 2)
1. Выполнить экспорт/выборку каталога (`items_subset.json` из локального `pak01_dir/scripts/items/items_game.txt`) и зафиксировать для всех **5** частей `frostivus_2018forgemaster_{weapon,back,arm,head,shoulder}`:
   - точный `ItemDef` (особенно `arm`, `head`, `shoulder`; перепроверить `weapon=26894`, `back=26897`, bundle `26924`);
   - `item_slot`, `prefab`, `model_player`, наличие `visuals` / `asset_modifier` / particle-систем / стилей.
2. Проверить в локальном `pak01_dir` схему `AttachWearables` у официальных `npc_dota_creature` (точная вложенность `"Creature" { "AttachWearables" { "Wearable1" { "ItemDef" "..." } } }` и нужен ли какой-то дополнительный флаг кроме `BaseClass "npc_dota_creature"`).
3. Проверить существование и актуальный формат `scripts/npc/portraits.txt` в локальном `pak01_dir`: извлечь (только для чтения/документации) запись для `elder_titan` (`npc_dota_hero_elder_titan` / `models/heroes/elder_titan/elder_titan.vmdl`) и проверить в `ResourceInfo`/`ModelDoc` наличие `attach_portrait` / portrait-настроек на `elder_titan.vmdl`.

### Фаза 1 — Минимальная правка пилота (ТОЛЬКО Elder Titan)
1. Добавить в `npc_units_custom.txt` (внутрь `npc_winter_elder_titan_boss`) блок `"Creature" { "AttachWearables" { ... } }` с **5 подтверждёнными `ItemDef`** из Фазы 0.
2. Добавить в `elder_titan_cfg.lua` флаг `useNativeWearables = true` `[П]`; в `elder_titan.lua:484-490` выполнять спавн 5 `prop_dynamic` **только** если `not ET.CFG.useNativeWearables` (гарантия нулевого дублирования геометрии и мгновенного отката).
3. Не добавлять `scripts/npc/portraits.txt` на первой итерации L4 — сначала честно измерить нативное наследование с `AttachWearables`!
4. Добавить/проверить статическую проверку L1: при `useNativeWearables == true` у `npc_winter_elder_titan_boss` все 5 `ItemDef` — целые положительные числа, и нет дублирующего спавна `prop_dynamic`. *(Никаких правок в `wardrobe.lua`, `npc_heroes_custom.txt` и других боссах!)*

### Фаза 2 — Критерии прохождения L3 и L4 (гейт до масштабирования)

**`L3_ENGINE_TECH`:**
- [ ] Все 5 `ItemDef` совпали с `model_player` из `items_subset.json` (0 Loading Screen / чужих стилей).
- [ ] `L1_STATIC` и `L2_MOCK_LUA` зелёные; проверено, что при `useNativeWearables = true` `elder_titan.lua` не создаёт сущностей `"et_equipment"`.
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
- `scripts/npc/npc_units_custom.txt` (стр. 985–1028), `scripts/npc/npc_heroes_custom.txt` (стр. 4–19)
- `tools/smoke_mock_dota.lua` (стр. 611–632, 1054–1064, 1094–1096, 1532, 1674)
- `docs/technical-findings/ELDER_TITAN_FLOOR_R7.md`, `docs/technical-findings/ELDER_TITAN_R7.md`, `Winter_Coop_Knowledge_Base.md` (§17.8, стр. 2979–3023)
- `docs/reference/dota2/resources/EFFECTS_AND_ANIMATION.md`, `assets.csv`, `resource_references.csv`

Готово к сохранению Координатором в `docs/technical-findings/`.
