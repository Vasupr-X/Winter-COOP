# Winter Coop — Актуальная точка передачи (`dev/r7-pkg9-dec28`, `dev/r7-pkg8-l3fixes`, `dev/r7-trunk`)

## Статус веток (28.12.2026 — Package 9 по Дизайн-дельте R7 от 28.12.2026)

- **`dev/r7-pkg9-dec28` (НОВАЯ ВЕТКА РАЗРАБОТКИ — PACKAGE 9 ПО ДИЗАЙН-ДЕЛЬТЕ 28.12.2026; НЕ УСТАНАВЛИВАТЬ ДО ЗАВЕРШЕНИЯ РУЧНОЙ ПРОВЕРКИ PACKAGE 8c):**
  - **Замороженный проверенный игровой коммит:** **`40f4d4be6e7242888fafab662f392169ef041efc`** (`reviewed_tree_sha = f1ed6e63897e5ce33cbd1543108e6dde0099905f`).
  - **Файлы передачи Guard 2 (`ReqId = r7-pkg9-dec28`):** [handoff/requests/r7-pkg9-dec28.json](handoff/requests/r7-pkg9-dec28.json), [handoff/reviews/r7-pkg9-dec28.json](handoff/reviews/r7-pkg9-dec28.json), [handoff/reviews/r7-pkg9-dec28.md](handoff/reviews/r7-pkg9-dec28.md).
  - **Синхронизация с Simulation Lab:** [docs/SIMULATION_LAB_SYNC_PKG9.md](docs/SIMULATION_LAB_SYNC_PKG9.md) (чисто-Lua `winter/encounters/density_cfg.lua` + контракты боссов/столкновений; ветка `experiment/wc-simulation` @ `083125b` не тронута).
  - **Исследование Cua Driver и миграции на сервер:** [docs/research/CUA_DRIVER_AND_AGENT_DOTA_TESTING_2026-12-28.md](docs/research/CUA_DRIVER_AND_AGENT_DOTA_TESTING_2026-12-28.md).
  - **4-уровневая верификация `40f4d4b`:**
    - **`L1_STATIC`:** **PASS** (`12 PASS / 0 FAIL / 1 WARN` pre-existing `L1_TICK_RATE_5HZ`), **`L1_MODIFIER_API_CONTRACT`: PASS** (`215` Lua-файлов, `154` модификатора, `317` записей).
    - **`L2_MOCK_LUA`:** **PASS** (`98 PASS / 0 FAIL / 1 WARN`, включая новые сьюты `check_pkg9_bosses_b` и `check_pkg9_heroes_hooks`), `check_ogre_polish` **10/10**, `check_jakiro_razor_polish` **10/10**, `check_mirror_copies_polish` **17/17**, `verify_vmap_geometry (inner_3840)` **PASS**, `test_installer.ps1` **47/47 PASS**.
    - **Независимое 2-поточное Red-Team ревью (`wc-reviewer`, `SAME_FAMILY_FALLBACK`):** оба потока — **`APPROVE_WITH_MINOR`** после закрытия `2 CRITICAL + 9 MAJOR` (R1: `C1`, `M1–M5`; R2: `C1`, `M1–M4`) в `40f4d4b`.
    - **`L3_ENGINE_TECH`:** **PENDING** (нужен экспорт 5 отсутствующих в удалённом манифесте VPCF-путей и проверка звуков/CP у Codex).
    - **`L4_AUTHOR_PLAYTEST`:** **PENDING** (исключительно владелец, после отдельной приёмки Package 8c).
- **Сохранённые НЕтронутые ветки:**
  - **`dev/r7-pkg8-l3fixes` (Package 8c — сохранён отдельно для независимой приёмки владельца!):** `29bd6548809e66d6029b63fdc79cd37a4d785fb4` (reviewed `0f86449facb97147d4b541f99b045f4103750938`).
  - **`dev/r7-trunk` (установленный Package 7):** `05a049a496121e74591aab890a3c8f8877753c14`.
  - **`main`:** `f38d2b796445f9e38dc33f10aef3b407de8aa69d`.
  - **`experiment/wc-simulation` (Simulation Lab):** `083125b`.

---

## Статус веток (27.12.2026 — Единый накопительный пакет Package 8c, сохранён без изменений)

- **`dev/r7-pkg8-l3fixes` (АКТИВНАЯ ВЕТКА — НАКОПИТЕЛЬНЫЙ ПАКЕТ PACKAGE 8c: `inner_3840` 8×8 + ET + LICH 15%/25% CURRENT + DROW + NATIVE WEARABLES + 3 ТОРГОВЦА И 7 NPC + W2/W3 ФИКСЫ + 209/253 СНЕЖИНОК):**
  - **Замороженный проверенный коммит:** **`0f86449facb97147d4b541f99b045f4103750938`** (`reviewed_tree_sha = 4a572757e9b4283e170d09c6a50bcee2f0886636`). *(Игровой код, карта, материалы, KV и Panorama не менялись с `1783ae7159c4e0f5fa004522020270e65413eebe`; `fc524e3` и `0f86449` исправляют только `tools/` — парсер реального `resourceinfo.exe -all` RERL с разделителем `->`, бинарную сверку RERL и безопасный карантин/возобновление.)*
  - **Файлы передачи Guard 2 (`ReqId = r7-pkg8c-final`):** `handoff/requests/r7-pkg8c-final.json`, `handoff/reviews/r7-pkg8c-final.json`, `handoff/reviews/r7-pkg8c-final.md`.
  - **Установленная база у владельца (НЕ тронута, сохранять бэкап):** **`dev/r7-trunk`** — Package 7 **`05a049a496121e74591aab890a3c8f8877753c14`** (reviewed `eb875addf3b19d4045dbab855a7c749b50fcaaa1`).
  - **`dev/r7-pkg8` (архив Batches 1–3, не изменялась):** `79905fe989192f646070952d8fe832abf7e65a1f` (reviewed `0a6841d397ed70c8364f7a9985c43662fb344f3d`).
  - **`main` (не изменялась):** `f38d2b796445f9e38dc33f10aef3b407de8aa69d`.
  - **Целевой прогон `L3_ENGINE_TECH` (Codex):** **ТОЛЬКО** одна компактная неинтерактивная сборка (`-GeometryProfile "inner_3840"`), установка после явного разрешения владельца и один консольный зонд по [docs/CODEX_L3_COMPACT_RUNBOOK.md](docs/CODEX_L3_COMPACT_RUNBOOK.md).

---

## 4-уровневая верификация `dev/r7-pkg8-l3fixes` (`1783ae7`)

| Уровень / Набор | Результат | Фактические детали (наблюдённый вывод) |
|---|---|---|
| **`L1_STATIC`** | **PASS** (`12 PASS / 0 FAIL / 1 WARN`) | `tools/run_validators.ps1` (единственный pre-existing `WARN`: `L1_TICK_RATE_5HZ` в `addon_game_mode.lua`); добавлены постоянные гарды `L1_HERO_DISABLE_WEARABLES` (`0` героев с `"1"`) и `L1_UNIT_WEARABLE_ITEMDEF` (`89/89` `Creature.AttachWearables` проверены по `items_subset.json` и `vpk_paths.txt`). |
| **`L1_MODIFIER_API_CONTRACT`** | **PASS** | **`212` Lua-файлов, `148` объявлений модификаторов, `311` записей `MODIFIER_PROPERTY/EVENT`** против `dota_modifier_api.json`. |
| **`L2_MOCK_LUA`** | **PASS** (`96 PASS / 0 FAIL / 1 WARN`) | `246` действий `WinterTestTools` / `12` категорий; `153` runtime Lua link-integrity; `36` linked Client-VM модификаторов (pre-existing `WARN`: `7` legacy wrappers); **`52` класса `wc_*`** под усечённым Client-VM прокси; `L2_PANORAMA_JS_HYGIENE = PASS`; `inner_3840` ET pacing (`32/64 → Restorative Stomp`): **`39.1s, 39.5s, 35.8s, 43.6s, 39.6s`** (все `≤75s`), стресс `8×8 + 11×11 + 9×9` = PASS. |
| **`verify_vmap_geometry.ps1`** | **PASS (`inner_3840`)** | `et_tiles=64 (480×480, half=240×240, originZ=-168)`, `world_bounds=-6144..6144`, `dota_nav_walkable=[-1920..1920]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5 (A=1920, W=1984)`, `overview=(-6144, 6144, scale=12.0)`. |
| **`tools/test_installer.ps1`** | **PASS (`47 PASS / 0 FAIL`)** | Guard 1/2 provenance, `inner_3840`, `court_vmat_g_tspecular_*`, реальный формат `resourceinfo.exe -all` RERL + негативные сценарии, бинарный `RERL`, карантин/возобновление и security-гарды (`test_catalog_exporter.ps1`: `28 PASS / 0 FAIL`, включая `T19`). |
| **`check_hall_dressing.lua`** | **PASS (`8/8`)** | `105 920` VPK-путей, `0` `frostivus_tree`, `446` props (`+85.9u` мин. зазор), `100` obs (`+2020.0u`), `totalObs=82`, совместимость `inner_3840` / `inner_5280` / `enlarged_9000`. |
| **`check_mirror_copies_polish.lua`** | **PASS (`16/16`)** | Commit/CC/disarm/filter/peel/kite/snapshot/lead-in/TestTools/backpack/silence-vs-mute. |
| **`check_ogre_polish.lua`** | **PASS (`9/9`)** | Client-VM sandbox, selective interrupt, patch-7052 gestures/rates/soundevents. |
| **`check_jakiro_razor_polish.lua`** | **PASS (`10/10`)** | Client-VM extra modifiers, trails, overlap independence, interrupts, ApplyDamage guards. |
| **`node --check winter.js`** | **PASS (`exit 0`, `stdin`, Node v26.15.1)** | Синтаксис Panorama JS чист (запущено через `stdin` из-за NTFS ACL на `lstat 'E:\'`). |
| **`L3_ENGINE_TECH`** | **PENDING** | Требуется единый компактный запуск Codex по [docs/CODEX_L3_COMPACT_RUNBOOK.md](docs/CODEX_L3_COMPACT_RUNBOOK.md) (`inner_3840`). |
| **`L4_AUTHOR_PLAYTEST`** | **PENDING** | Исключительно ручная игровая приёмка владельца после установки Package 8c. |

---

## Что завершено поверх `d2a99d5` в Package 8c (Волны 1–3 + Red-Team фиксы)

### Волна 1 (`b09311c`, `1f707ee`, `d4c7260`, `91715eb`, `b436a32`, `5f92aab`)
- **W1-A — Нативная косметика героев/врагов (`b09311c`):** во всех 16 переопределённых героях `npc_heroes_custom.txt` установлено `"DisableWearables" "0"`; убран деструктивный `strip()` (только `EF_NODRAW = 32` в `wardrobe.lua`); KV-своп `MegaMeepo`; эмбиент Enigma; постоянные L1-гарды `L1_HERO_DISABLE_WEARABLES` и `L1_UNIT_WEARABLE_ITEMDEF` (`89/89`); L2-сьют `L2_SUITE_WINTER_CHECK_HERO_MODELS_WARDROBE`.
- **W1-B — Полная вертикальная переработка Drow Ranger (`1f707ee`):** все 4 подарка, снеговик (`frostivus_snowman.vmdl`), стена `Ice Shards` (`point_simple_obstruction`), скользящий `Multishot` (`modifier_wc_drow_slide`), 500% метки Marksmanship, Client-VM безопасный `modifier_wc_drow_hypothermia`, L2-сьют `L2_SUITE_WINTER_CHECK_DROW_VERTICAL_R7`.
- **W1-C — Арена `inner_3840` Вариант A (`8×8`) + чётный граф Elder Titan (`d4c7260`):** `64` плиты `480×480` = `3840×3840` (`±1920`, `et_tile_0_0..7_7`, бордюр `240u` до `±2160`, обод `±2040`), внешний колизей `4880` и `world_bounds ±6144` сохранены; `8` духов (`4P+4I`, КД `9.0с`), порог **`32/64 = 50%` включительно** (радиус `850u`); перегенерированы `winter_coliseum.vmap` и overview; обновлены `verify_vmap_geometry.ps1`, `build_local_artifacts.ps1`, `test_installer.ps1`, `check_hall_dressing.lua`.
- **W1-D — Lich `15%/25%` от ТЕКУЩЕЙ Жизненной маны (`91715eb`):** `second_lich.lua` + `modifier_wc_blue.lua` (`OVERRIDE_ABILITY_SPECIAL` + `CustomTransmitterData`, без `MANACOST_PERCENTAGE_STACKING`, без плоского минимума); точная цепочка **`2000 → 1700 → 1445 → 1084`** проверена в `check_void_lich_r7.lua:926+`; Reverse-Huskar и строго мановое восстановление сохранены.
- **Wave 1 Red-Team фиксы (`5f92aab`):** 5 `MAJOR` и миноры (Lich orbit, Lycan shapeshift, Meepo swap, Drow hypothermia Client-VM, Marksmanship).

### Волна 2 (`a10fbf1`, `d665fdb`, `dc42300`, `251fe23`, `1f919f2`)
- **W2-R — Физические торговцы в 3 комнатах + 7 утверждённых NPC (`a10fbf1`, `1f919f2`):** West/East/Bottom торговцы (`hall.lua:27-31`, `shopkeeper_store001.vmdl` в нижней); одновременная расстановка всех 7 NPC в `test`-режиме (`master`, `oracle`, `mephistopheles` с 7 `FollowEntity` `.vmdl` Doom [`UNVERIFIED_L3`], `yaykin`, `timber`, `ogre_magi`, `phoenix`; `game`-режим по стадиям сохранён); полные испытания, `npc_modifiers.lua`, `sellItem`, 11 C2S-слушателей, Panorama-модалки (`winter.js`/`winter.css`), L2-сьют `L2_SUITE_WINTER_CHECK_MERCHANTS_NPCS_R7`.
- **W2-E1 — STR/мили герои (`d665fdb`):** Primal Beast (**подключена снежинка `primal_beast_18`** — Colossal в `momentum.lua:91` через `modifier_wc_colossalSf`, общий учёт **`209/253`**), Sven, Pudge (`rot_slow_bonus`, нативный `pudge_1`), Lycan, Earth Spirit.
- **W2-E2 — AGI/INT герои и паритет Ability KV (`dc42300`):** Lycan G3, Juggernaut, TA, Void, Silencer, Puck, Chen, Techies + `npc_abilities_custom.txt`.
- **W2-E3 — Поддержка и Silent Army (`251fe23`):** Io (порталы `portalFxA` / Empathy `entindex_inflictor_const` / Tether), Brewmaster (зелья / stagger), Batrider (Firefly / Napalm / Salvo / Lasso), Silencer (Silent Army guard).

### Волна 3 (`ccaf470`, `8a2f746`, `7e3b765`, `5cc23fa`)
- **W3-F — Боссы, обычные столкновения и эвакуация (`ccaf470`):** границы корта/leash боссов (Treant, Enigma, Ogre Duo), теги BossAI, фолбэк-телеграф Jakiro, защита от стагнации Enigma (замена старейших макс-тирных эйдолонов), O(N) тролли-лекари, единые часы эвакуации.
- **W3-G — Поведенческий ИИ и производительность (`8a2f746`):** HordeAI без обходов, реальные attack tokens, телеметрия `Observer → Director`, живая дивергенция `PlayerProfiler`, кольцевой буфер `events.lua` O(1), ограниченный скан зеркальных копий, 5 мульти-сценарных тестов в `check_ai_systems.lua`.
- **W3-H — Экономика, инвентарь, прогрессия и HUD (`7e3b765`):** сохранение сокетов при авто-комбайне предметов, `10s` льготное окно для выброшенных предметов (без фантомных статов), фикс прогрессии при вайпе, panic shield, оптимизация `UISync`.
- **W3 Wiring (`5cc23fa`):** хуки `addon_game_mode.lua` (расчёт Void при вайпе, Evac team/run, нативный `pudge_1`, panic shield, WorldState CC).

### Red-Team ревью и финальные фиксы (`bc7d9f3`, `e4785f6`, `6bb3638`, `d64a4ab`, `1783ae7`)
- **`bc7d9f3` / `6bb3638` (fix-rt-1):** закрыты `C1–C5`, `M1–M5`, `M7`, `M9` (авторизация NPC, анти-дюп sell/escrow, Phoenix одноразовый / Client-VM, Oracle `report_max == 0` truthiness, Master destroy/claim, Timber multi-tick, panic MS, таймеры испытаний, откат `pendingBuy`, гигиена Panorama/Phoenix).
- **`e4785f6` / `d64a4ab` (fix-rt-2):** закрыты 4 `MAJOR` + Treant leash guard (`second.lua` `toXY(p)` для Source 2 `Vector` userdata, grace `F.spin` у Batrider, перекрывающиеся варды Juggernaut, `Evac.state.contextThinkDrivenAt`).
- **`1783ae7` (rt-final):** сохранение унаследованных снежинок при откате `pendingBuy` (`pendingBuy.inheritedExisting`), восстановление rest-NPC и выдача `masterEscrow` при спасении от вайпа, защита от реентерабельности деревьев Timbersaw и проверка инфликтора Ogre.

---

## Открытые вопросы геймдизайна (ждут решения владельца)
1. **`def_mana_tax`:** долгосрочное поведение дефекта `+12% расход маны` на Lich (сейчас `modifier_wc_snowflakes` освобождает `modifier_wc_blue`, чтобы не ломать `15%/25%`).
2. **`lich_11`:** конфликт `Sinister Gaze` восстановления маны с Vital Mana и 0-mana `winterFoe` крипами.
3. **`techies_5`:** при активном G2 `Reactive Tazer` нет баффа скорости передвижения (`forbidsGift = 2` или добавить MS-бафф).
4. **Bounty Hunter (4-й подарок) и Faceless Void (4-й подарок):** дизайн/доработка снежинок (4 ключа Void `faceless_void_1/2/8/10` остаются нетронутыми).
5. **Магазин — вопросы компоновки и UX (`C1–C6`):** [docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md](docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md) (режимы `"test"` vs `"game"` / `shops.txt`, компоновка/рецепты).
6. **Мелкие уточнения NPC / Гряволов:** тонкости формул/краевых случаев Oracle, Master, Yaykin и формула числа гряволов `[П]` на эвакуации.
7. **TA Psionic Trap / призмы:** проверка геометрии и высоты `+85z` vs `+62z` на склонах в живом L3/L4.

---

## Строгое эпистемическое разделение (Честный статус фактов)

| Категория | Что к ней относится |
|---|---|
| **Подтверждено кодом (`CODE`)** | `inner_3840` (`8×8×480`), `DisableWearables "0"`, `EF_NODRAW`, `15%/25%` current Vital Mana, `3` торговца и `7` NPC, `209/253` снежинок подключены (`primal_beast_18` в `momentum.lua:91`), `pendingBuy.inheritedExisting`, `toXY` userdata, `portalFxA` refresh, `report_max == 1`, `item_relic`/`item_sacred_relic` алиас. |
| **Подтверждено тестами (`L1`/`L2`)** | Все цифры таблицы 4-уровневой верификации выше (`12 PASS/1 WARN`, `212/148/311`, `96 PASS/1 WARN`, `verify_vmap_geometry inner_3840`, `check_hall_dressing 8/8`, `mirror 16/16`, `ogre 9/9`, `jakiro_razor 10/10`, `ET pacing 39.1..43.6s`). |
| **Подтверждено каталогом VPK (`7052`)** | `105 920` путей VPK, `89/89` `Creature.AttachWearables` ItemDefs, `0` расхождений звуков, `treant_cis.vmdl`, `wk_taunt_throne`, `6` `.vmdl` King Kringle + `attach_weapon`, `brewmaster_void_astral_pulse` + `Hero_Brewmaster.Brawler.Cast`, наличие VPCF/VMDL (без подтверждения семантики CP!). |
| **Гипотезы / ждут Codex (`L3_ENGINE_TECH`)** | Реальная компиляция `inner_3840` `winter_coliseum.vmap` + `court_vmat_g_tspecular_*.vtex_c` + реальный `resourceinfo.exe -all` RERL; `12/12` GridNav; `WARDROBE_STRIP=0`, портреты Mirror Copies и `Mephistopheles` 7 `FollowEntity` `.vmdl`; `GameUI.GetScreenWorldPosition` и CPs `Ice Shards`; `OVERRIDE_ABILITY_SPECIAL` / `SetHealingFilter` / `SetHealth` для Lich; `report_max` и `entindex_inflictor_const` в DLL; `portalFxA` и `flaming_lasso` HMC/CP; `second.lua` `Vector` userdata; `item_relic` vs `item_sacred_relic`; **37 оставшихся L3-проб снежинок** (`36` неподключённых + проверка авто-рефреша `primal_beast_18`) + `techies_12`/`earth_spirit_13`/`primal_beast_2`/`wisp_12`/`wisp_13`. |
| **Ждёт владельца (`L4_AUTHOR_PLAYTEST`)** | DX11 блик/читаемость арены `inner_3840`, визуальная приёмка героев/косметики/портретов, ощущение боя Drow/Lich/ET/боссов, работа 3 торговцев и 7 NPC, удобство Panorama HUD/магазина, баланс `[П]`. |

---

## Исторический архив (предыдущие контрольные точки — не удалены)

### Предыдущая точка `dev/r7-pkg8-l3fixes` (`d2a99d5`)

- Проверенный игровой коммит: **`d2a99d51834410be2093a381f0228d932ab2249e`** (`reviewed_tree_sha = 5e2d53fe6d2213a69d795e69c434483349cd5a68`).
- Независимое Red-Team ревью (`wc-reviewer`, 2 потока, `SAME_FAMILY_FALLBACK`): оба потока **`APPROVE`** (`0 CRITICAL, 0 MAJOR`; в `d2a99d5` исправлены `2 CRITICAL + 7 MAJOR` R1, `1 CRITICAL + 2 MAJOR` R2, `1 CRITICAL` R3).
- Метрики `d2a99d5`: `VMAP Geometry (inner_5280) = PASS`, `L1_STATIC = 10 PASS/0 FAIL/1 WARN` (`207` Lua / `137` мод. / `272` зап.), `L2_MOCK_LUA = 93 PASS/0 FAIL/1 WARN`, `test_installer = 42/42`, `check_hall_dressing = 8/8`, `check_mirror_copies_polish = 16/16`, `check_ogre_polish = 9/9`, `check_jakiro_razor_polish = 10/10`.

---

## Что добавлено поверх `4f4799f` в накопительный пакет `dev/r7-pkg8-l3fixes` (`d2a99d5`)

### 1. Elder Titan — Интеллектуальное связное разрушение арены (`1b647ea` + Red-Team фиксы)
- [titan_floor.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/titan_floor.lua), [titan_spirit.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/titan_spirit.lua), [elder_titan.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/elder_titan.lua), [check_pkg6_et_8spirits.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/check_pkg6_et_8spirits.lua):
  - Полностью **независимый от размера сетки** (0 зашитых `5`/`11`/`121`; проверено стресс-тестами и на `11×11`, и на `9×9`) граф навигации со строгой **4-связностью по ортогонали** (диагональное соприкосновение через две ямы НЕ считается проходом!) и внешним каменным ободом.
  - Двойной инвариант `Floor.canSafelyDestroyTile`: разрушение кандидата по отдельности И в объединении со всеми резервациями/варнингами остальных духов всегда оставляет **ровно 1 связную компоненту** (0 изолированных островков), сохраняет взаимную достижимость Титана и всех живых героев и защищает полный 56u-контур опоры Титана (`isBossOnTile`).
  - Последовательное скоординированное планирование всех 8 духов + ленивый BFS после O(1)-сортировки по тактическому скорингу (`+1.60` приоритет внутренних пропастей и сужения коридоров вместо примитивного снятия краёв) + троттлинг перепривязки `Spirit.tick` (`0.25s`) + ограничение локального фолбэка `startStomp` (`<= 0.75 * tileSize`, исключён телепорт духа через арену) + повторная проверка прямо перед `st.floor.drop` в `finishStomp` (с чистым пропуском разрушения без поломки урона/сна Echo Stomp). Восстановление усиленным топотом (`>50%`) сохранено.

### 2. Lich — Жизненная мана (Reverse-Huskar + строго мановое восстановление + HUD/тултипы) (`a71b469` + Red-Team фиксы R1–R3)
- [modifier_wc_blue.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/modifier_wc_blue.lua), [companions.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/companions.lua), [second_lich.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/second_lich.lua), [gifts.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/gifts.lua), [addon_game_mode.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/addon_game_mode.lua), [chen.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/chen.lua), [common_gifts.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/common_gifts.lua), [potions.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/potions.lua), [modifier_wc_snowflakes.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/modifier_wc_snowflakes.lua), [winter.js](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js), [winter.css](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/styles/custom_game/winter.css):
  - **Обратный Huskar (`MaxHealth == MaxMana`):** `MODIFIER_PROPERTY_HEALTH_BONUS` синхронно компенсирует Силу и бонус-HP до `0` (включая мгновенную 1-шаговую сходимость при сбросе Heart `+1200` HP без окна `MaxHP==1`); INT и `+Mana` масштабируют макс. Жизненную ману и её реген 1:1; Point Booster / Scepter не удваивают ресурс; перекладывание/покупка/продажа предметов сохраняет точный `%` (0 бесплатного хила); закрыты эксплойты `item_soul_ring` (включая переключение Power Treads и переполнение капа), возврата `wc_snow` с `Second Wind` (`RestoreEngineManaOnly`/`RefundVitalMana` вместо `GiveMana`), 2x двойного счёта `OnManaGained` и воскрешения на дробном летальном `_vital < 0.5`.
  - **Строго мановое восстановление:** безусловный `MODIFIER_PROPERTY_DISABLE_HEALING = 1` (сняты исключения Frost Shield / `allowHeal` / `Heal()` в `OnManaGained`), централизованный `SetHealingFilter` в `addon_game_mode.lua`, удалён устаревший R6-вампиризм заклинаниями `I.hurt`, закрыты обходы в `chen.lua` (0 лечения и 0 фальшивого барьера G4), `common_gifts.lua` (`SetHealth`-фолбэки и перевод рун на `GiveMana`), `potions.lua` (зелья HP игнорируются, комбо-зелья применяют только `GiveMana`).
  - **Нативная стоимость и HUD:** `MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL("AbilityManaCost")` + `_VALUE` с репликацией `CustomTransmitterData` (и освобождением от `def_mana_tax` в `modifier_wc_snowflakes`), без двойного списания в `I.cast`; в `winter.js` скрыт зелёный `#HealthBurner`, `#HealthRegenLabel` показывает реген Жизненной маны и корректно восстанавливается живым HP-регеном при переключении портрета, убрано мигание зелёно-синих полос на экране смерти, удалена выдача верхних debug-строк, усилена обводка `#LichOverheadBar` на снегу.

### 3. База знаний, пропорции `9×9`, точный учёт `253` снежинок (`208/253`) и компактный регламент Codex
- [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (§17.12): зафиксированы утверждённые правила Elder Titan и Lich Vital Mana; уменьшение площадки до `9×9 × 480 = 4320×4320` помечено как **«рассматривается владельцем, НЕ утверждено»** (`inner_5280` не менялась).
- [docs/MAP_9X9_IMPACT_ANALYSIS.md](docs/MAP_9X9_IMPACT_ANALYSIS.md): полная сравнительная сводка последствий `9×9` (Вариант A vs Вариант B) для решения владельца.
- Подключены ещё **2** снежинки без L3-догадок: `earth_spirit_13` (`addon_game_mode.lua` `SetDamageFilter`, `damage_interval=1` подтверждён по `earth_spirit.md:197`) и `techies_12` (радиус пинбола G4 в `waves.lua:72-78`). Точная сверка всех `253` активных ключей (`208 + 4 Void + 2 Wisp [wisp_12, wisp_13] + 2 дизайна [techies_5, lich_11] + 37 L3 = 253`) в [docs/REMAINING_SNOWFLAKES_R7_AUDIT.md](docs/REMAINING_SNOWFLAKES_R7_AUDIT.md) (BH и Faceless Void не тронуты).
- [docs/CODEX_L3_COMPACT_RUNBOOK.md](docs/CODEX_L3_COMPACT_RUNBOOK.md): минимальный неинтерактивный регламент для экономии 5-часового лимита Codex (1 сборка, 1 установка после разрешения, 1 консольный зонд без кликов по UI и туров со скриншотами).

---

## Что завершено на `dev/r7-pkg8-l3fixes` ранее (поверх `79905fe`, `41a155d`)

### 1. Исправления воспроизведённых дефектов Source 2 (`tech/pkg7-local-05a049a` / `0569c6a`)
- **Трек A — Карта, specular-текстура пола, RERL-контроль, navmesh и cubemaps (`2fd2db1` + Red-Team фиксы):**
  - [tools/local_build_contract.ps1](tools/local_build_contract.ps1) & [tools/build_local_artifacts.ps1](tools/build_local_artifacts.ps1): добавлено правило `wc_frost_court_specular_vtex` (`court_vmat_g_tspecular_<8hex>.vtex_c`) с проверкой `F_SPECULAR "1"`, ротацией устаревших хешей и обязательной структурной RERL-проверкой `resourceinfo.exe -all` для `court.vmat_c` и `winter_coliseum.vmat_c` **до** копирования артефактов (fail-closed при отсутствии `resourceinfo.exe` на реальной сборке; поддержка как `--- vmat block RERL ---`, так и кавычечных `--- Data for block "RERL" ---` со сбросом на неизвестных блоках).
  - [map-generator/build.cjs](files-mentioned-by-the-user-dota/winter_coop/map-generator/build.cjs): универсальная навигационная подложка `snowBacking` (`mod_radiant_snow_default_001`) под всеми проходимыми плитами/внешним кольцом/комнатами (`47` подложек, визуальный Layer-0 PBR и стены `skipBack=true` сохранены); удалены 5 незапечённых `env_cubemap`; пересобран [winter_coliseum.vmap](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/maps/winter_coliseum.vmap) (`413` элементов, `inner_5280`, `lighting=A`).
  - Разбор остальных `ERROR_FILEOPEN` в `engine.txt`: базовые движковые (`particle_ring_blurry_generic_projected`, `miniboss_damage_reflect_explosion`, `fog/water_flow_map`) vs `"ConsideredHero" "1"` у боссов (`npc_winter_{treant,elder_titan}_boss_png.vtex_c`).
- **Трек B — Lich Client-VM, `attach_attack1`, диагностика `wardrobe.lua` и Panorama HUD (`73607c2` + Red-Team фиксы):**
  - [winter/second_lich.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/second_lich.lua): корневое исправление всех 20 ошибок Client-VM (`C_DOTABaseAbility` без `GetManaCost`/`GetCastRange`/`GetCooldown` — явные проверки `type(...) == "function"`, `BaseClass` и KV-дефолты `180/300/420`, `750`, `100/80/60`, `7`); захват `launchLoc = origin + Vector(0,0,110)` до свопа `modifier_wc_orbit` в `tiny_empty.vmdl` и запуск Chain Frost через `vSourceLoc` без конфликтующего `Source`/`iSourceAttachment` (`check_void_lich_r7.lua` обновлён).
  - [winter/wardrobe.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/wardrobe.lua): подтверждено, что `dark_carnival_lich_weapon.vmdl` (`hose_*` кости в `engine.txt:47-50`) приходит из Steam-лодаута игрока за 5с до старта VScript; добавлено одноразовое логирование `WARDROBE_SPAWN` (`req=dota_item_wearable`, `actual`, `fallback`, `model`) для диагностики портретов Mirror Copies.
  - [panorama/scripts/custom_game/winter.js](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js): строгая привязка `applyLichHealthManaStyle`/`applyLichAbilityCosts` к `Players.GetLocalPlayerPortraitUnit() === localHeroIdx` (убрано загрязнение портретов Bloodseeker Captain / Mirror Copy); устранена чёрная полоса `#health_mana` (убран `gradient(...)` в JS `style.backgroundColor` и непрозрачный `#06101e` поверх `#HealthLabel`, корректное сворачивание `#BarSpacer`/`#ManaContainer`); убраны сырые debug-плашки `vitalHp`/`costPct`; исправлен `Players.GetPlayerHeroEntity(` -> `GetPlayerHeroEntityIndex(`; добавлены гарды `#RerollBtn`/`canTransact`/`hasFavor` и актуальная карточка `FALLBACK_CARDS.wisp` G3 `70/15/15`.
- **Трек C — Магазин и паритет цен/переролла (`ba0fc56` + Red-Team фиксы):**
  - [addon_game_mode.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/addon_game_mode.lua), [winter/ui_sync.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/ui_sync.lua), [winter/economy.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/economy.lua), [winter/gifts.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/gifts.lua): автоинициализация магазина за `0g` в `test`-режиме (`universalShop=true`, режим `game` не затронут); исправлено отображение `rerollCost` (`100/250/400` по `Economy.computeRerollCost` вместо `0`), разделены `hasFavor` и `freeRerollsLeft`, добавлены `initialized`/`canTransact`; строго разделены владение для антидубликата магазина (`0..14` в `economy.lua`/`buildHeroCtx`) и **активный** статус Scepter (`0..5` + бафф) / Shard (только бафф) в HUD (`Gifts.hudData`/`Gifts.sync`/`UISync.syncPlayerHud`).

### 2. Системное закрытие слепых зон, поведенческие исправления ИИ и +18 снежинок R1
- **Wave 2A — Двойники Client-VM, проектайлы/привязки и постоянные L2-проверки (`e2b3b3e` + Red-Team фиксы):**
  - Закрыты все двойники Client-VM `C_DOTABaseAbility` в `roster.lua`, `bane.lua`, `hunter.lua`, `pack.lua`, `pack_tech.lua`, `swordsman.lua`, `support.lua`, `earth_spirit.lua`, `mages.lua`; убран дублирующий `vSourceLoc` при `Source=v` в `mages.lua`; исправлен `razor.lua` (`createGenLinkFx` выбирает `PATTACH_POINT_FOLLOW` vs `PATTACH_CUSTOMORIGIN` до `CreateParticle`).
  - В [tools/smoke_mock_dota.lua](tools/smoke_mock_dota.lua) добавлены постоянные проверки `L2_CLIENT_VM_ABILITY_PROXIES` (`52` класса `wc_*` под усечённым Client-VM прокси) и `L2_PANORAMA_JS_HYGIENE`.
- **Wave 2B — Поведенческие исправления ИИ (`ddf5d52` + Red-Team фиксы):**
  - `director.lua` + `encounters/manager.lua` + `arena.lua` + `combat.lua`: устранена двойная стартовая волна в столкновениях #3–#9, запрет `reinforce` в `DRAIN`, подавление дубля `SPAWN_CAPTAIN` при `captainSchedule` + ретрай планового капитана при временном капе (`captainRetryAt`), проброс `category`/`role`/`captain` (`troll_net`/`wildwing_ripper` -> `caster`, капитаны #3–#9 -> `captain` с защитой `C.order` только для `blood`/`prophet`), `bossAI:reset()`.
  - `world_state.lua` + `boss_ai.lua` + `addon_game_mode.lua`: соло-герой больше не считается сгруппированным (`nearestAllyDistance = nil`), `Observer.doorPositions` обновляется сразу после `A.init()`.
  - `horde_ai.lua`: гистерезис кайта с учётом дальности атаки, `supportOrbitDist = 220` под Voodoo Restoration, игнорирование союзных зон в `findNearestHazardEscape`.
  - `mirror_copies.lua` + `second.lua`: реальная телеметрия `PlayerProfiler` из `SetExecuteOrderFilter` (`pcall`), fallback `preferredRange` от дальности атаки (ближники не кайтят `<330u`, дальники не блинкаются в мили), маппинг всех подменённых `wc_*` (включая 7 способностей `pack.lua`) на нативные + исключение `wc_jump`, исправлен self-trigger `allyUnderFire`, гейтинг `peel_ally`, задержка `Wardrobe.clear` на `2.5s`.
  - `pudge_junior_ai.lua` + `companions.lua`: союзники не считаются `blockedByEnemy`, исключение отца в дуэлях Акта II, навигационный обход дверных проёмов, привязка `fatherAltHook` к `fatherAssistWindow`, плавный угол старта орбит скуки.
- **Wave 2C — +18 персональных снежинок R1 (`206/253`, ZERO изменений дизайна BH/Void) (`9c1c11f` + Red-Team фиксы):**
  - Подключены `juggernaut_9`, `pudge_11`, `primal_beast_1/2/4/5`, `sven_10/11/12/13/14/16`, `lycan_1/2`, `drow_ranger_2`, `puck_4`, `lich_5`, `chen_12` + фикс `pudge_10` для `pudge_flesh_heap`, новые Client-VM модификаторы в [winter/modifier_wc_sf_bonuses.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/modifier_wc_sf_bonuses.lua) (зарегистрированы в [winter/link_modifiers.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/link_modifiers.lua)).
  - Полный технический разбор оставшихся 43 L3-зависимых ключей (без BH/Void) и компактный L3-зонд для Codex: [docs/REMAINING_SNOWFLAKES_R7_AUDIT.md](docs/REMAINING_SNOWFLAKES_R7_AUDIT.md).

---

## Что требуется проверить на живом Source 2 (`L3_ENGINE_TECH` — Codex)
1. Реальная компиляция `winter_coliseum.vmap`, `court.vmat`, `winter_coliseum.vmat`, `winter.js` + подтверждение реального вывода `resourceinfo.exe -all` (RERL-проверка и присутствие `court_vmat_g_tspecular_<8hex>.vtex_c` + отсутствие цианового блика DX11).
2. Проверка `hall.lua:524` GridNav (`12/12 path=true` по внешнему кольцу/комнатам после универсального `snowBacking`) и отсутствие 5 ошибок `env_cubemap` в `engine.txt`.
3. Проверка `engine.txt`: `0` ошибок `GetManaCost`/`GetCastRange`/`GetCooldown` на Client VM, `0` ошибок `Missing Attachment attach_attack1` на `tiny_empty.vmdl`, визуал запуска `wc_orbit` с `vSourceLoc` и рендер `#health_mana` / переключение портретов (Bloodseeker Captain, Mirror Copy, Treant, смерть/удаление).
4. Проверка лога `WARDROBE_SPAWN` на Mirror Copies (`dota_item_wearable` vs `prop_dynamic`), `razor.lua` `radiant_tower001.vmdl` (`attach_hitloc` / `fallbackZ=150`), магазина (`universalShop` автоинициализация + `rerollCost = 100g`), и `L3_UNVERIFIED` фильтров снежинок (`lich_frost_shield` `interval`, `chen_hand_of_god` `hot_duration`, `sven_warcry`/`sven_gods_strength`/`primal_beast_onslaught` в `SetModifierGainedFilter`, `npc_spawned` волков Lycan).

---

## Предыдущая сводка `dev/r7-pkg8` (Package 8, Batches 1–3 поверх `05a049a`)

1. **Персональные снежинки `C3`: покрытие доведено с `46/253` до `188/253` (~74.3% всех активных снежинок 18 героев, `0` запрещённых `R7_EXCLUDED`):**
   - **100% покрытие:** Bounty Hunter (`11/11`), Silencer (`14/14`), Batrider (`16/16`).
   - **Высокое покрытие:** Puck (`14/15`), Chen (`11/13`), Io (`10/12`), Earth Spirit (`12/15`), Juggernaut (`11/15`), Lich (`11/15`), Pudge (`11/16`), Drow (`9/13`), Techies (`9/13`), Faceless Void (`8/12`), Brewmaster (`6/9`, включая `brewmaster_8` в `potions.lua`), Lycan (`10/16`), Sven (`9/16`), Primal Beast (`10/18`), TA (`6/14`). Оставшиеся ~65 ключей — нативные C++-способности Valve без Lua-хука (намеренно не имитировались).
   - Все `sfStat` защищены для Client VM (`IsServer()` + `pcall`); исправлены нативные `requiresGift = nil` пути (`silencer_1/2/3/5/12`, `bounty_hunter_7`), `DOTA_DAMAGE_FLAG_REFLECTION` против двойного прока Sticky Napalm (`batrider_1/9/16`), `batrider_10` как ширина следа (`width * 0.5`), иммунитет к магии на бонусном уроне Brewmaster/Batrider, дробные накопители (`pudge_16`, `silencer_7`).
2. **Полная реализация `C2` (`itemPassiveAmp`) + укрепление магазина, HUD и NPC (без самовольного изменения дизайна):**
   - `winter/snowflakes.lua` + `winter/modifier_wc_snowflakes.lua`: усиление положительных пассивных статов Dota-предметов (`ITEM_PASSIVE_STATS`, добавлены STR/AGI/INT/Evasion + дробная броня `armor = true`, чтобы `+10%` на `item_chainmail` давал `+0.4`, исключён нестекаемый CDR `item_octarine_core` до L3) при `0%` инфляции геройских снежинок.
   - `winter/economy.lua`, `winter/ui_sync.lua`, `addon_game_mode.lua`: единый паритет проверки Scepter/Shard по слотам `0..14` (инвентарь + рюкзак + стеш) и живая перепроверка `copyHeroCtx` после выброса/продажи.
   - `winter/npcs.lua`: авторитетная проверка `hero:GetGold()`, проверка владельца `wrong_hero_owner`, отказ на удалённом хендле `invalid_hero`, защита от `NaN`/отрицательного золота, сохранение `shop.lastHeroCtx` в `wheel_of_fortune`, атомарные откаты `prevSockets`/стеша + реальные регрессионные тесты в `check_r6_systems.lua` и `check_snowflakes_r7.lua`.
3. **28+ подтверждённых по каталогу `7052` исправлений CP частиц, звуков и жизненного цикла (герои, 9 обычных столкновений, боссы, системы):**
   - **Герои:** `puck_illusory_orb_sphere` CP3 (`mages.lua`, `synthesis.lua`), `chen_penitence_proj`/`_hit` CP3 (`chen.lua`, `earth_spirit.lua`), `templar_assassin_psi_blade_impact` CP3 + `rays.clearAll`, `earth_spirit` `finishRoll` (устранён double-release `b.fx` и зависание `RollingBoulder.Loop`), `Hero_Wisp.Tether` (устранена утечка зацикленного звука `is_loop_hint=true`), `batrider_flamebreak` CP1=velocity / CP3 / CP4 / CP5 + немедленный `DestroyParticle(true)` против дубля `end_cap` взрыва + `launched` против утечки `bomb.marker`, `blastBat` CP0, `brewmaster_barrel_of_ale_glow` CP1/2/3, `snowball_summon_aoe_snow_burst`/`drow_frost_arrow_explosion`/`drow_multishot_proj_explosion` CP3, `drow_multishot_proj_launch` CP1, `lich_chain_frost_explode`/`_rings` CP3, `necrolyte_pulse_friend` CP1, `techies_remote_cart_fuse` CP1, `juggernaut_blade_fury` CP5, `primal_beast_rock_throw`/`_impact` CP4/CP3.
   - **9 обычных столкновений и боссы:** `rattletrap_cog_attack` (устранён double-release + CP1 entity-binding), `pine_cone_seed_shot_tracking`/`hoodwink_acorn_shot_tracking` CP1/2, `mud_golem_hurl_boulder_explode` CP3, `tiny_craggy_cleave` CP2, `troll_warlord_net_projectile` CP4, `lasthit_coins` CP1 + precache `General.Coins`, `winged.lua` `SESSION="winged"` + `hardCut`, `teleport_end` CP1/3, `bloodritual_impact` CP1, `bloodritual_explode` CP3, `enigma_demonic_conversion` CP1 + `pcall` остановка `Hero_Enigma.Black_Hole`, `treant_naturesguise_cast`/`_pulse` CP1=origin (вместо радиуса), `treant_leech_seed` CP5, `evacuation.lua` `range_finder_aoe` CP0/2/3/6 (ранее в CP2 передавался RGB!).
   - **Жизненный цикл и ИИ:** `encounters/manager.lua` (`assert(def)` до cleanup, откат при ошибке `onStart`, `pcall`-изоляция), `bosses/cast_driver.lua` (запись диагностики + проброс ошибки в cleanup-`pcall` боссов), `duels.lua` + `addon_game_mode.lua` (`completed`/`aborted`, очистка Rot у спарринг-бота), `companions.lua` (очистка Rot у Младшего), `run.lua` & `progression.lua` (терминальные гарды `won`/`lost`, очистка `zeroHeartPlayers`), `horde_ai.lua` & `mirror_copies.lua` (fail-closed `GridNav` + midpoint, строгий фильтр `cast_defensive`/ally-defensive/`visage_grave_chill`), и все 6 модулей ИИ (`boss_ai`, `director`, `greevil_ai`, `observer`, `player_profiler`, `pudge_junior_ai`: `inner_5280` клампинг, fail-closed `GridNav`, защита от `NaN`/отката времени/stale-хендлов).

---

## Базовый релиз Package 7 (`dev/r7-trunk` — `05a049a`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Статус установки (разрешено владельцем 27.12.2026):** **Package 7 (`r7-pkg7-final`) РАЗРЕШЁН владельцем к локальной компиляции и установке Codex** на базе проверенного неизменяемого коммита **`eb875addf3b19d4045dbab855a7c749b50fcaaa1`** (`reviewed_tree_sha = e086b5beb2bc5b59b4d12027bc0a4f92a60fd16b`).
  - Request: [handoff/requests/r7-pkg7-final.json](handoff/requests/r7-pkg7-final.json)
  - Review: [handoff/reviews/r7-pkg7-final.json](handoff/reviews/r7-pkg7-final.json) ([summary](handoff/reviews/r7-pkg7-final.md), `APPROVE_FOR_PLAYTEST`, `SAME_FAMILY_FALLBACK`)
- **Каталог патча `7052` развёрнут локально** (gitignored `local_vpk_cache/auto-7052-v2/`): `105 920` путей VPK, `283/283` VMDL, `294/298` VPCF, `70/70` звуковых банков (`3 174` событий), `25/25` VMAT, `9/9` HUD XML, `5 959` предметов, `74` портрета, 8 PNG-листов пилота.

---

## Сводка верификации (строгое разделение 4 уровней)

- **`VMAP Geometry` (`tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_5280`):** **`PASS`** по **перегенерированному** `winter_coliseum.vmap` (`418` элементов, `lighting=A`, `et_tiles=121` `480×480`, `world_bounds=±6144`, `dota_nav_walkable=[-2640..2640]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-6144, 6144, scale=12.0)`).
- **`L1_STATIC`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; `L1_MODIFIER_API_CONTRACT`: `206` Lua / `130` модификаторов / `253` записи).
- **`L2_MOCK_LUA`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 90 PASS`, `33/33` Client-VM модификаторов, `236` действий `WinterTestTools`).
- **Дополнительные наборы:**
  - `tools/check_hall_dressing.lua`: **`8 PASS, 0 FAIL`** (все пути верифицированы против `105 920` путей `vpk_paths.txt`, `0` отсутствующих, `0` `frostivus_tree`; **центральный квадрат `5280×5280` `[-2640, 2640]²` на 100% чист с учётом полных габаритов всех 446 `prop_dynamic` (мин. зазор `+85.9u`) и всех 100 `point_simple_obstruction` (`+1300u`)**; 4 асимметричные дуги на плоском внешнем кольце `Z=0`, `totalObs=82` шаг `<=64u`, `minRampPass=367u / minWallPass=415u / minDoorAxis=1620u / minInterArc=6427u`; подтверждено полное отсутствие лишних хуков в `elder_titan.lua` / `titan_floor.lua` / `hall.lua`).
  - `tools/check_ogre_polish.lua`: **`9 PASS, 0 FAIL`**
  - `tools/check_jakiro_razor_polish.lua`: **`10 PASS, 0 FAIL`**
  - `tools/test_installer.ps1`: **`40 PASS, 0 FAIL`** (включая `inner_5280`)
  - `tools/test_catalog_exporter.ps1`: **`27 PASS, 0 FAIL`**
  - Аудит звуков Lua против `3 174` событий `7052`: **`0` несоответствий**.
- **Независимое Red-Team ревью (`wc-reviewer`, 2 потока, Round 2, `SAME_FAMILY_FALLBACK`):** оба потока выдали **`APPROVE`** (все `1 CRITICAL + 9 MAJOR` Round 1 исправлены и перепроверены на диске).
- **`L3_ENGINE_TECH`:** **`PENDING_LOCAL_COMPILE`** — требуется локальная компиляция обновлённого `winter_coliseum.vmap` и `court.vmat` (`resourcecompiler.exe`) + проверка живых `L3`-пунктов (установка сборки только после явного разрешения владельца).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING`** — исключительно ручная игровая приёмка владельца.

---

## Что завершено и интегрировано в этом батче

### 1. Первый полноценный художественный проход по карте `inner_5280` («Древний каменный колизей, переживший множество зим, украшенный к Новому году»)
- **VMAP PBR-поверхности, освещение и перегенерация карты (`2a2d71c` + Red-Team фиксы):**
  - [map-generator/build.cjs](files-mentioned-by-the-user-dota/winter_coop/map-generator/build.cjs), [map-generator/frost.cjs](files-mentioned-by-the-user-dota/winter_coop/map-generator/frost.cjs), [materials/wc_frost/court.vmat](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/materials/wc_frost/court.vmat), [global-light.txt](files-mentioned-by-the-user-dota/winter_coop/map-generator/global-light.txt), [dota-lighting.txt](files-mentioned-by-the-user-dota/winter_coop/map-generator/dota-lighting.txt), [footer.txt](files-mentioned-by-the-user-dota/winter_coop/map-generator/footer.txt), [winter_coliseum.vmap](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/maps/winter_coliseum.vmap), [tools/build_local_artifacts.ps1](tools/build_local_artifacts.ps1):
  - `court.vmat` (и `frost.cjs:96-119`, чтобы `-RunMapGen` не затирал!) обновлён с `F_SPECULAR "1"`, `g_flSpecularIntensity "0.650"`, `g_flSpecularBloom "0.050"`, `TextureReflectance`/`Bloom`/`SelfIllumMask`.
  - Внешнее кольцо, рампы, крылья, стены, контрфорсы, подиум и все 4 комнаты освобождены от плоского перекрытия `court.vmat` и переведены на настоящие Layer-0 PBR-материалы патча `7052` (`snowstrips_blend_000` снег, `mod_dire_coloseum_000` прохладный древний камень, `mod_radiant_coloseum_000` тёплый камень/Западная комната/контрфорсы, `mod_dire_winter_000` тёмный сланец/Восточная комната/стены) при полном сохранении 4 подложек `aaa4666` (`mod_radiant_snow_default_001`) и `court.vmat` на 121 плите Титана.
  - Исправлен сдвиг азимута света на 30° (`66 330 0` синхронно), подключён `sky_winter_01up.vmat`, добавлен выбор пресетов `--lighting=A|B|C` (по умолчанию **A — Лунный холод + тёплые жаровни**, закреплён в `build_local_artifacts.ps1`), включён глубинный высотный туман в пропасти (`AllowHeightFog "1"`, `HeightFogAdjustment "-240"`), добавлены 5 `env_cubemap`.
- **Архитектура колизея и 4 асимметричные композиции на внешнем кольце (`inner_5280`, центральный квадрат `5280×5280` полностью чист!):**
  - [winter/hall_dressing_cfg.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/hall_dressing_cfg.lua), [winter/hall.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/hall.lua), [tools/check_hall_dressing.lua](tools/check_hall_dressing.lua):
  - **Обязательная корректировка владельца выполнена:** центральная разрушаемая площадка `5280×5280` (`[-2640, 2640]²`, все 121 плита Elder Titan) на 100% свободна от всех постоянных объектов окружения и коллизий с учётом их **полных габаритов** (`FOOTPRINT_RADIUS`); вся ставшая ненужной логика скрытия/восстановления постоянных декораций с плитами Elder Titan полностью удалена из `hall.lua`, `elder_titan.lua` и `titan_floor.lua` (оба файла Титана побайтно соответствуют `8db0b1c`).
  - 4 асимметричные изогнутые непроходимые каменные конструкции перенесены на плоские внешние снежные крылья (`Z=0`) между площадкой и внешними стенами колизея (`nw_bastion` 996u, `ne_crescent` 773u, `se_rampart` 867u, `sw_ruin` 547u; видимая высота `135–180u`; шаг `point_simple_obstruction` `<=64u`, `block_fow=0`, всего `82` препятствия в `H.combatBlocks`), дополнены 44 заснеженными елями (26 крупных + 18 малых, без `frostivus_tree.vmdl`), 4 обломками колонн, 11 валунами, 8 сугробами и 4 плитами при сохранении широких проходов ко всем помещениям.
  - Индивидуальное оформление всех помещений и периметра сохранено: 56 разнообразных контрфорсов, 4 арки/ворота, Стартовый зал с 4 постаментами и приподнятыми подарками (`+45.325*scale`), Северный подиум с троном Старого Года (жаровни ровно на ступени `Z=9`), Западная торговая комната (тёплый купеческий рынок) и Восточная торговая комната (древнее святилище Frostivus), угловые зимние виды.

### 2. Параллельное укрепление магазина, снежинок, героев, боссов и ИИ
- **Магазин и `H9` `roomy_backpack` (`13d2c93` + Red-Team фиксы):** активные/закрытые слоты рюкзака `0..(5+extra)` в `snowflakes.lua` + `common_gifts.lua`, защита от дубликата Shard (`heroHasShard`), полнота `copyHeroCtx`, единая проверка `ownsScepter`, `pcall`-изоляция слушателей `ui_sync.lua`, точный фильтр вардов и безопасный фолбэк пустого пула.
- **46 персональных снежинок `C3`, оставшиеся FX/SFX `7052` и `HordeAI` (`ecfbcdd` + Red-Team фиксы):**
  - Подключены 46 реальных ключей `sf_<hero>_<n>` у Lich (`lich_8` откалиброван как суммарный % за 5с), Drow, Juggernaut, Bounty Hunter (`bounty_hunter_4` работает и без Scepter, `bounty_hunter_6` масштабирует все 3 яда через `CustomTransmitterData`), Io и Batrider (`batrider_13/14` и на боссах, и на обычных врагах), со строгой Client-VM защитой `IsServer()` во всех `sfStat`.
  - Откалиброваны `blastBat`/`oilSmoke` в `synthesis.lua`, `PATTACH_POINT_FOLLOW` в `second_lich.lua`/`hunter.lua`, парный `StopSoundOn` в `combat.lua`, добавлены звуки спавна/атаки `Hero_Furion.TreantSpawn` / `Furion_Treant.Attack` для оживших энтов `treant_cis` в `bosses/treant.lua`.
  - В `winter/ai/horde_ai.lua` добавлен обход непроходимых каменных препятствий (`GridNav:IsTraversable` + `pickWalkableOffset` + безопасный фолбэк в атаку).

---

## Открытые документы для владельца
- [docs/MAP_DRESSING_VISUAL_CATALOG.md](docs/MAP_DRESSING_VISUAL_CATALOG.md) — каталог ресурсов и 3 варианта освещения (`A` применена по умолчанию; `B`/`C` переключаются флагом `--lighting=B|C`).
- [docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md](docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md) — 6 открытых вопросов по компоновке/UX магазина для графической схемы владельца.
