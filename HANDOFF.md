# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Накопительный проверенный игровой пакет (`Playtest Package 4 + Package 5`, `reviewed_commit_sha`):** `49e3f07dd89a3605f13158b5c1d637f7b80bc389` (`49e3f07`, tree `ba4fe0a3aed811e00228b525fb8e6f642bb9acf2`) — одобрен кросс-семейным и независимым ревью (**`APPROVE_FOR_PLAYTEST`**, `review_family = CROSS_FAMILY_CLAUDE`: `claude-opus-5-5-high` Round 1 Slices 2 & 3 + Round 2 fixes signoff, плюс независимый read-only `wc-reviewer` Rounds 1 & 2 full-diff signoff; все 11 выявленных `CRITICAL`/`MAJOR` дефектов закрыты и покрыты регрессиями).
  - **ВАЖНО (правило §26):** Package 4 отдельно НЕ устанавливается — передаётся **единый накопительный пакет `Package 4 + Package 5`** целиком!
  - Отчёт ревью: [handoff/reviews/r7-pkg4-pkg5-cumulative.json](handoff/reviews/r7-pkg4-pkg5-cumulative.json) | [handoff/reviews/r7-pkg4-pkg5-cumulative.md](handoff/reviews/r7-pkg4-pkg5-cumulative.md)
  - Единый батчевый запрос для следующего подключения Codex: [handoff/requests/r7-pkg4-pkg5-cumulative.json](handoff/requests/r7-pkg4-pkg5-cumulative.json)
  - Проектирование арены `1.5×`, синхронизация `19da7ab6` и вопросы `[В]` владельцу: [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md)
  - Полная инструкция прохождения + чек-лист визуальной приёмки Package 5 (L4): [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)

## Состояние установленной у владельца сборки (Playtest Package 3 — база приёмки)
- **Исходный HEAD:** `875925c8aad092afcc78777296a43de56dbe686e` (`reviewed_commit_sha = a112c5a384e39ddee2107e9069d46826c45c65e0`).
- **Локальный неопубликованный коммит сборки на ноутбуке владельца:** `19da7ab63f63895521c8618be6424923fb949730` на локальной ветке `build/r7-pkg3-875925c` (отсутствует на `origin` — проверено через `git ls-remote`).
- **ОБЯЗАТЕЛЬНЫЙ БЛОКЕР ПЕРЕД ПЕРЕРАБОТКОЙ КАРТЫ (`map-generator/build.cjs`):** в `dev/r7-trunk` файл `map-generator/build.cjs` **НЕ изменялся по предположениям**. Перед включением `ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"` и перекомпиляцией `winter_coliseum.vpk` локальный Codex обязан выполнить синхронизацию точного изменения снежной навигационной подложки из `build/r7-pkg3-875925c` (`19da7ab63f63895521c8618be6424923fb949730`) — 1-командная процедура зафиксирована в [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md).

## Сводка верификации накопительного пакета `49e3f07` (4 раздельных уровня)
- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`, 186 Lua-файлов; `L1_MODIFIER_API_CONTRACT: PASS` по 119 модификаторам / 239 записям; `L1_AUTHOR_RULING_ET: PASS`).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 79 PASS`, 226 действий `WinterTestTools`, 28 Client-VM модификаторов с 0 серверных `require`, 12 новых сьютов Package 5 + все 67 тестов Package 4; `test_validators 13/13`, `test_installer 14/14`, `test_catalog_exporter 14/14`; Panorama XML/JS/CSS чисты).
- **`L3_ENGINE_TECH`:** `PENDING` (накоплено для разового локального прохода Codex по `r7-pkg4-pkg5-cumulative.json`).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (ручная игровая и визуальная приёмка владельца по `docs/PLAYTHROUGH_GUIDE_R7.md` §7).

---

## Часть A — Сохранённый состав Playtest Package 4 (`875925c..740416d`, L3/L4 pending)
1. **Фикс `snow_kickup` и ресурсов (`37c6ca0`):** `titan_floor.lua` использует `dustFx` (`dust_impact.vpcf`), очищен мёртвый код `wardrobe.lua`, обновлены `filter_manifest.json` (+14 VPK-путей) и `ROSTER_COSMETICS_CATALOG_7052.md`.
2. **Серверный и клиентский UI Магазина, Кредита Faceless Void и HUD:** `custom_net_tables.txt`, `ui_contract.lua`, `ui_sync.lua`, `#ShopPanel`, `#VoidLoanPanel`, `#CommonGiftsBar`, `#VitalManaBar`, `#AbilityMetrics`, `#SnowflakesPanel`, обновлённый `#Gifts` с `SCEPTER`/`SHARD`.
3. **Снежинки R7 и рантайм-модификатор:** `modifier_wc_snowflakes.lua` (Client-VM safe), исправленные `requiresGift`/`forbidsGift`, ручная вставка из стеша, `sf_common_panic_attack_heal`.
4. **Сквозные системы и фиксы Opus Package 4:** `Commons.onFightStart/onHeroKill/grantHeritageCharge`, защита `won`, `finalRetryUsed`, `deferToNextShop`, `duels.lua` возврат и очистка, Brewmaster `shellBlockedUntil` + скрытая неуязвимость, Io Empathy enemy-attacker / AoE dedup / conservation.

---

## Часть B — Новый состав Playtest Package 5 (`740416d..49e3f07`, Gameplay, Visual & Animation Pass)

### 1. Контракт геометрии арены (`ArenaCfg`) и обход ям Elder Titan (`79c379e`, `49d7cc9`, `9780672`)
- **`winter/arena_cfg.lua`:** единый Client/Server-безопасный контракт геометрии (`current_6000` активен на скомпилированной карте `6000×6000`; профиль `enlarged_9000` `9000×9000` + сетка ET `7×7 × 512u` готов к переключению после синхронизации `19da7ab6` и перекомпиляции VMAP). Все ключевые модули (`arena.lua`, `run.lua`, `observer.lua`, `hall.lua`, `evacuation.lua`, `old_year.lua`, боссы) параметризованы через `ArenaCfg.active()`.
- **Elder Titan Dynamic Pit Avoidance (`titan_floor.lua`, `elder_titan.lua`):** 8-связный A* по плитке+ободу (без срезания углов через обрушенные плиты), руление `ET.steerBehavior` (активно и во время `st.split`, с ближним выходом в атаку на краю ямы и переключением на ближайшего достижимого героя при окружении цели ямами) + 30 Гц защитный зажим к безопасному краю (с защитой от Hook/HMC). Падения героев, полёт 6 Астральных Духов и 3 паттерна `Earth Splitter` (без разрушения пола) сохранены на 100%.

### 2. Герои (Native First Motion Controllers, визуал и правки L4 Package 3 — `a122b1e`, `109b685`)
- **Drow Ranger (`second_drow.lua`, `modifier_wc_drow_slide.lua`, `npc_units_custom.txt`):** восстановлено плавное скольжение назад во время Multishot (`LUA_MODIFIER_MOTION_HORIZONTAL`, `graceTicks=15`, динамический вектор за курсором); Gust переведён на полноценные ледяные глыбы `models/particle/ice_shards.vmdl` + `tusk_ice_shards_*`.
- **Io (`io_r7.lua`, `support.lua`):** порталы переведены на 1 каст с маркерами Арканы TI7 (`wisp_relocate_marker_ti7*`) и авто-постановкой портала A рядом с Io (+ стартовый self-lockout); Эмпатия приведена в соответствие с утверждённым КБ §17.3.17 (деление одиночных направленных положительных баффов из allowlist, строгие блокировки self/пассивок/Io-нативных/Shallow Grave).
- **Lich (`second_lich.lua`, `modifier_wc_lich_orbit.lua`, `companions.lua`, `gifts.lua`, `winter.{xml,js,css}`):** убраны `npc_wc_ball`, орбитальный полёт на `LUA_MODIFIER_MOTION_HORIZONTAL` с нативными эффектами `lich_chain_frost_frostbound_*`; живая полоса стоимостей способностей `#VitalManaCosts`, починено срабатывание `Second Wind` (бесплатный каст без списания HP) и фильтрация скрытых/пассивных/`wc_exit` способностей.
- **Pudge и Младший (`second_pudge.lua`, `pudge_junior_ai.lua`, `utility_ai.lua`):** полностью убран постоянный звук пассивного Rot, плотное облако `ringmaster_innate_whoopee_cushion_cloud/burst.vpcf`; добавлена шкала скуки и 4 естественных бытовых действия Младшего (`bored_reposition`, `bored_lap_father`, `bored_lap_ally`, `bored_return_idle`) с мгновенным прерыванием на бой.
- **Brewmaster (`support.lua`, `modifier_wc_walrus_motion.lua`):** `brewmaster_primal_split` блокируется при активном Gift 4 (`SetActivated(false)` + защита `B.cast` — работает утверждённая механика последовательных Духовных Оболочек 75%/50%/25%/5%); Walrus Punch / Walrus Kick `750u` на `LUA_MODIFIER_MOTION_BOTH`.
- **Sven (`pack_sven.lua`, `modifier_wc_sven_bolt_flight.lua`, `npc_abilities_custom.txt`):** со Scepter сам Sven летит как снаряд Storm Hammer через все 5 попаданий (0 доп. маны, `HasScepterUpgrade 1`, `LUA_MODIFIER_MOTION_BOTH`).
- **Batrider (`support.lua`, `modes.lua`, `modifier_wc_lasso_reverse.lua`):** нативные `batrider_oil_pool.vpcf` и `batrider_flamebreak_debuff.vpcf`, Flamebreak `1700`, каскадный поджиг; утверждённое обратное вращение Flaming Lasso на боссах (босс не перемещается и не станится, снимается нативный `modifier_batrider_flaming_lasso`, Batrider вращается вокруг босса и вылетает в конце).
- **Lycan (`second_lycan.lua`, `second.lua`, `modifier_wc_lycan_feral_pounce.lua`, `modifier_wc_pounce_leap.lua`, `npc_abilities_custom.txt`):** единая кнопка `wc_lycan_pounce` заменяет `lycan_feral_impulse` (4 уровня, встроенная пассивная аура без двойного стакинга, ручной каст + авто-напрыгивание, `LUA_MODIFIER_MOTION_BOTH`).
- **Bounty Hunter (`hunter.lua`, `third.lua`, `gifts.lua`, `winter.{xml,js,css}`):** нативные `bounty_hunter_suriken_impact/toss_bounce.vpcf` и трио Track (`track_cast`/`track_shield`/`track_trail`), исправлен 3-слотовый Invoker-FIFO буфер ядов Jinada (`{1,2,3} + n -> {2,3,n}`), HUD `#BhPoisonQueue` и радиальное колесо `#WinterMix` с возвратом через центральную нейтральную зону `50px`.

### 3. Боссы (`56ba57c`, `9780672`)
- **Treant Protector (`treant.lua`, `treant_cfg.lua`, `treant_modifiers.lua`, `hall.lua`):** процедурный лесной лабиринт с небольшой центральной поляной (`tree_pine_01_heavysnow.vmdl`, без иммунитета и без авто-отрастания), зачарование **строго существующих** деревьев в праздничную ёлку `frostivus_tree.vmdl` + `treant_eyesintheforest.vpcf` (убрана `frostivus_tree.vmdl` из декора `hall.lua`), нативная древозависимая невидимость Nature's Guise (`265u`, `1.0s` fade/grace — не работает при вырубленных деревьях), 0 утечек FX.
- **Ancient Apparition (`ancient_apparition.lua`, `wc_bosses_extra.lua`, `npc_units_custom.txt`):** обычные автоатаки отключены (`DOTA_UNIT_CAP_NO_ATTACK` + `modifier_wc_aa_boss_disarm`), вместо них повторяемые ненаводящиеся Mini Ice Blast с прогрессией 1→5 (`130/160/190/220/250`, строгий потолок `250`, сброс после 5-го); Снеговики летят снежком (`tusk_frostmage_snowball`), ставят `ancient_ice_vortex.vpcf` с реальным замедлением `-20%` (`modifier_wc_aa_vortex_slow`, `2s` linger) и усиленной 6-ударной защитой (`MODIFIER_PROPERTY_MIN_HEALTH`, `HealthBarPips 6`).
- **Enigma (`enigma.lua`, `modifier_wc_enigma_motion.lua`):** линейный уворачиваемый Malefice `1.20s` (2 тика, каждый плавно отталкивает на `300u` от текущей позиции Enigma, с приоритетом ниже Black Hole); Midnight Pulse `6s` КД / `9s` длительность с наложением зон; плавно движущиеся Black Hole (1 персистентный `enigma_blackhole.vpcf` на дамми, растворение у края арены); последовательные попарные слияния эйдолонов каждые `0.75s` (лимит `12`, реактивно на убийство игроками); широкое `2500u` сопротивляемое притяжение Scepter (`30 Гц OnIntervalThink` без motion-controller root, `150 u/s`, 0 урона, 0 контроля, без BH под Enigma).
- **Визуальная полировка Ogre Duo, Jakiro, Razor, Mirror Copies (`ogre_duo.lua`, `jakiro.lua`, `razor.lua`, `mirror_copies.lua`):** без добавления новых механик — нативные телеграфы `ogre_bruiser_smash_telegraph_*` и `earthshaker_fissure.vpcf`, привязки рта Jakiro, жест и тайминг Plasma Field + чистка генераторов Razor, спавн-эффект и читаемость Mirror Copies, 0 утечек FX/звуков.

### 4. Обычные столкновения, Гряволы, Старый Год на троне и База Знаний (`487969f`, `9780672`)
- **Духи / Death Prophet / Крылатые (`combat.lua`, `winged.lua`, `normal_modifiers.lua`):** `The Calling` до радиуса `2000`, `-15%` slow, персистентна пока герой внутри, видимая граница `muerta_calling_aoe_indicator.vpcf`; `Spirit Siphon` с полным эффектом связи и гарантированной очисткой; нативное Wildkin Tornado (`tornado_ambient.vpcf`), наводящееся на ближайшего живого героя + защита `landDmg` при сбросе.
- **Очистка всех 9 обычных столкновений (`common.lua`, `trolls.lua`, `stone.lua`, `modifier_wc_tiny_knockback.lua`, `bears.lua`, `meepo.lua`, `mechanical.lua`, `forest.lua`):** исправлены остающиеся сетки троллей (`troll_warlord_net_projectile.vpcf` / `troll_heal.vpcf`), бесконечный камнепад Avalanche Tiny + плавный отброс `modifier_wc_tiny_knockback`, защита гибернации медведей, мгновенная очистка `holeAura` Meepo, остановка звука Rearm Tinker, устранена утечка мирового звука `Hero_Pudge.Rot` в лесу (+ `pine_cone_seed_shot_tracking.vpcf`).
- **Гряволы (`evacuation.lua`, `wc_evacuation.lua`, `npc_units_custom.txt`, `addon_russian.txt`):** `440` свободная скорость, `440` постоянная скорость перетаскивания (не зависит от числа гряволов `1..4`), `1` автоатака для отцепления, `1.0s` оглушение; `LUA_MODIFIER_MOTION_HORIZONTAL` (приоритет `LOW`, отпускает контроллер при Pudge Hook, не блокирует поворот героя для самоспасения) + `ACT_DOTA_RUN` на прицепившихся гряволах.
- **Старый Год на троне (`old_year.lua`, `hall.lua`, `evacuation.lua`, `addon_game_mode.lua`, `npc_units_custom.txt`):** синглтон `GameRules.WinterOldYear` (0 дублей, единая сущность с `evacuation.lua`), трон `wk_arc_throne_model.vmdl`, 5-шаговая FSM `SEATED -> STANDING_UP -> ACTIVE_EVAC -> RETURNING -> SEATED`, пешая ходьба (`DOTA_UNIT_CAP_MOVE_GROUND`, `320`), 0 захвата камеры и кат-сцен.
- **Документация:** добавлены `§17.9` в [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) и визуальный чек-лист приёмки L4 в [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md).

---

## Единый батч локальных операций для Codex (ОДНО подключение)
Запрос: [handoff/requests/r7-pkg4-pkg5-cumulative.json](handoff/requests/r7-pkg4-pkg5-cumulative.json)
1. **Синхронизация карты Package 3 (ОБЯЗАТЕЛЬНО до любых работ с картой):** получить точное изменение `map-generator/build.cjs` из локальной ветки `build/r7-pkg3-875925c` (`19da7ab63f63895521c8618be6424923fb949730`) и опубликовать его в `origin` (см. [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md) §1). **На этом этапе карта остаётся `current_6000` (`6000×6000`) — перекомпиляция карты под `enlarged_9000` выполняется только после синхронизации `19da7ab6` и ответа владельца на вопросы `[В]`.**
2. **Компиляция Panorama (`include_content: true`):** скомпилировать `winter.xml`, `winter.js`, `winter.css` в Workshop Tools без ошибок JS/XML/CSS.
3. **Сверка VPK / CP / звуков / Client-VM логов (без запуска игры):**
   - Проверить загрузку всех 28 Client-VM модификаторов и отсутствие ошибок Lua/Panorama;
   - Проверить Control Points и звуки из watchlist в `handoff/reviews/r7-pkg4-pkg5-cumulative.md` §4 (при необходимости дособрать метаданные каталога `7052` через `tools/export_dota2_catalog.ps1 -ResumeMissingOnly`).
4. **Атомарная установка накопительного пакета (`Package 4 + Package 5`):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -RequestPath handoff/requests/r7-pkg4-pkg5-cumulative.json
   ```
   (Выполняет все 4 хард-гарда: ветка/чистое дерево, повторный прогон валидаторов + проверка `reviewed_commit_sha = 49e3f07dd89a3605f13158b5c1d637f7b80bc389`, атомарный swap с резервной копией и откатом, журнал идемпотентности.)

## Ключевые документы
- [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md) | [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md) | [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)
- [docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md](docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md)
- [docs/technical-findings/ELDER_TITAN_VISUAL_POLISH_DESIGN.md](docs/technical-findings/ELDER_TITAN_VISUAL_POLISH_DESIGN.md) | [docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md](docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md)
