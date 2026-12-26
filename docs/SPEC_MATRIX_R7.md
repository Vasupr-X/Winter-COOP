## Актуальная рабочая основа `dev/r7-trunk` (26.12.2026 — Накопительный Playtest Package 4 + Package 5 `49e3f07`)

- **Единая рабочая база:** `dev/r7-trunk` (накопительно включает Playtest Package 2 `4d31305`, Playtest Package 3 `a112c5a`/`875925c`, **Playtest Package 4 `7b4c809`/`740416d`** и **Playtest Package 5 `49e3f07`**; `main` не изменялся).
- **Установленная сборка Package 3 (база приёмки L4 владельца):** исходный `HEAD = 875925c`, `reviewed_commit_sha = a112c5a`, локальный неопубликованный коммит сборки `19da7ab63f63895521c8618be6424923fb949730` на `build/r7-pkg3-875925c` (`COMMITTED`, SHA-256 `188/188`, `GNV/VHCG/TRM` побайтно совпали после применения снежной навигационной подложки — точное изменение `build.cjs` подлежит обязательной синхронизации перед расширением карты до `enlarged_9000`, см. [PACKAGE_5_DESIGN_AND_GEOMETRY.md](PACKAGE_5_DESIGN_AND_GEOMETRY.md)).
- **Playtest Package 5 — Gameplay, Visual & Animation Pass (`740416d..49e3f07`, накопительно с Package 4):**
  - **Арена и Elder Titan:** контракт `winter/arena_cfg.lua` (`current_6000` активен, `enlarged_9000` + ET `7×7 × 512u` параметризованы по всему рантайму); ET Dynamic Pit Avoidance (8-связный A* + 30 Гц rim clamp с защитой от HMC/Hook + атака на краю ямы + перенацеливание на достижимого героя + активность во время `st.split`; падения героев, 6 Духов и 3 паттерна Earth Splitter без разрушения пола не тронуты).
  - **Герои (Native First):** Drow (скольжение `modifier_wc_drow_slide` + глыбы `ice_shards.vmdl` Gust), Io (1-каст порталы TI7 Arcana + КБ §17.3.17 деление положительных одиночных баффов), Lich (`modifier_wc_lich_orbit` без `npc_wc_ball` + живая полоса `#VitalManaCosts` + рабочий `Second Wind` + фильтрация скрытых/пассивных пиллов), Pudge (тихий пассивный Rot + облако Whoopee Cushion + ИИ скуки Младшего), Brewmaster (пассивный гейт `brewmaster_primal_split` для Духовных Оболочек + `750u` Walrus motion), Sven (полёт героя-снаряда со Scepter через все 5 попаданий), Batrider (`batrider_oil_pool`/`flamebreak_debuff` + обратное вращение Flaming Lasso на боссах со снятием `modifier_batrider_flaming_lasso`), Lycan (единая кнопка `wc_lycan_pounce` без двойной ауры), Bounty Hunter (нативные Shuriken/Track FX + 3-слотовый Invoker-FIFO + радиальное колесо `#WinterMix`).
  - **Боссы:** Treant (лабиринт с центральной поляной из `tree_pine_01_heavysnow.vmdl`, зачарование строго существующих деревьев в `frostivus_tree.vmdl`, древозависимая невидимость Nature's Guise, убрана `frostivus_tree.vmdl` из `hall.lua`); Ancient Apparition (`DOTA_UNIT_CAP_NO_ATTACK`, ненаводящиеся Mini Ice Blast `130..250` с потолком `250`, снеговики со снежком + Ice Vortex `-20%` + `MIN_HEALTH` 6-hit); Enigma (линейный Malefice 2×`300u` отброс, Midnight Pulse `6s/9s`, плавный 1-FX Black Hole, последовательные попарные слияния `0.75s` макс `12`, `2500u` сопротивляемое притяжение Scepter на 30 Гц `OnIntervalThink` без motion-controller root); визуальная полировка Ogre Duo, Jakiro, Razor, Mirror Copies (без новых механик).
  - **9 обычных столкновений, Гряволы, Старый Год:** Ghost `The Calling` (`2000`/-15%/персистентна), DP `Spirit Siphon` cleanup, Winged наводящееся Wildkin Tornado, полная очистка FX/звуков Trolls/Tiny/Bears/Meepo/Mechanical/Forest (вкл. утечку `Hero_Pudge.Rot` в лесу); Гряволы `440/440` константа + 1 удар + `1.0s` стан + `LUA_MODIFIER_MOTION_HORIZONTAL` (`LOW`, отпускает при Hook, свободный поворот героя) + `ACT_DOTA_RUN`; Старый Год синглтон `winter/old_year.lua` (5-шаговая FSM на троне `wk_arc_throne_model.vmdl`, 0 дублей, 0 захвата камеры); обновлены КБ §17.9 и чек-лист приёмки [PLAYTHROUGH_GUIDE_R7.md](PLAYTHROUGH_GUIDE_R7.md) §7.
  - **Верификация накопительного пакета `49e3f07`:** `L1_STATIC = PASS` (`0 FAIL, 1 WARN, 10 PASS`, 186 Lua / 119 модификаторов / 239 записей), `L2_MOCK_LUA = PASS` (`0 FAIL, 1 WARN, 79 PASS`, 28 Client-VM модификаторов, 12 новых сьютов Package 5, `test_validators 13/13`, `test_installer 14/14`, `test_catalog_exporter 14/14`), кросс-семейное и независимое ревью **`APPROVE_FOR_PLAYTEST`** (`CROSS_FAMILY_CLAUDE`, [r7-pkg4-pkg5-cumulative.md](../handoff/reviews/r7-pkg4-pkg5-cumulative.md)), `L3_ENGINE_TECH = PENDING` ([r7-pkg4-pkg5-cumulative.json](../handoff/requests/r7-pkg4-pkg5-cumulative.json)), `L4_AUTHOR_PLAYTEST = PENDING`.
- **Сохранённый Playtest Package 4 (`7b4c809`/`740416d`, входит целиком в накопительный пакет `49e3f07`):**
  - **Точечный фикс `winter_effects_snow_kickup.vpcf` и ресурсов (`37c6ca0`):** в `titan_floor.lua` заменён на `dustFx` (`dust_impact.vpcf`, без изменения остальных механик Elder Titan); очищен мёртвый код `wardrobe.lua`; обновлены `filter_manifest.json` (+14 VPK-путей) и `ROSTER_COSMETICS_CATALOG_7052.md`.
  - **Полноценный UI Магазина, Кредита Faceless Void и HUD (`c3552cd`, `2bb0e82`, `58d889e`, `c67fa52`, `e55eae7`):** `scripts/custom_net_tables.txt`, `winter/ui_contract.lua`, `winter/ui_sync.lua` (8 C2S-событий, дельта-синхронизация, `purchaseHeart` 800g, целевые слоты, ручная вставка снежинок из стеша, `loanState`/`takeLoan`), обновлённые `winter.xml`/`winter.js`/`winter.css` (`#ShopPanel`, `#VoidLoanPanel`, `#CommonGiftsBar`, `#VitalManaBar`, `#AbilityMetrics`, `#SnowflakesPanel`, обновлённый `#Gifts`).
  - **Соответствие снежинок подаркам R7 и рантайм-применение (`3116052`):** исправлены `sf_juggernaut_14` (G4), `forbidsGift` (Brewmaster G3, PB G1/G4, Batrider G3), `sf_sven_16` (G4), исключены `sf_techies_14/15`, добавлен Client-VM-безопасный `modifier_wc_snowflakes.lua` и `sf_common_panic_attack_heal` в `common_gifts.lua`.
  - **Сквозные системы и фиксы Opus Package 4 (`eb1070f`, `c67fa52`, `7b4c809`):** `Commons.onFightStart`/`onHeroKill`/`grantHeritageCharge`, защита `won`, `finalRetryUsed`, `deferToNextShop`, фиксы `duels.lua`/`ai_r6_test_tools.lua`, Brewmaster `shellBlockedUntil` & hidden invuln, Io enemy-attacker / AoE dedup / conservation.
- **Playtest Package 3 (`a112c5a`, установлен на L4):** завершены и покрыты L2-регрессиями все герои R7 (Sven, Juggernaut, Pudge+Младший, Lycan, Io, Brewmaster, Puck, Silencer, Primal Beast, Faceless Void, Lich, Batrider + Techies, ES, Drow, Chen, TA из Pkg 2), боссы (Mirror Copies, Jakiro, Enigma, Razor, AA, Ogre Duo + ET Visual/Cosmetics Pilot), каталог `ROSTER_COSMETICS_CATALOG_7052.md` и сквозные системы.
- **Игровая приёмка Elder Titan (`4c47c1c`, `L4_AUTHOR_PLAYTEST`):** владелец подтвердил **19 из 20 пунктов чек-листа** (боевые механики приняты); 3 визуальных замечания и пилот косметики/портрета закрыты удалённо в `5c2649f` + `4d31305` и ждут батчевого L3 + L4.

## Elder Titan · интеграция `integration/elder-titan-r7` (`4c47c1c`, 25.12.2026)

[Срез, параметры, контракт пола и приёмка L4](technical-findings/ELDER_TITAN_R7.md) | [Hammer-пол и доказательства L3](technical-findings/ELDER_TITAN_FLOOR_R7.md) | Нормативное решение: `Winter_Coop_Knowledge_Base.md` **§17.8**.  
- **`L1_STATIC`:** `0 FAIL` (после фикса `hookParallelOffset` в `dev/r7-trunk`).
- **`L2_MOCK_LUA`:** `PASS` (включая все 7 тестов ET + 5 регрессий боссов Пакета 1).
- **`L3_ENGINE_TECH`:** `PARTIAL` (карта, `winter_coliseum.vpk` SHA-256 `D023A999...`, Frostivus-сет подтверждены в `7858463`/`708fa05`).
- **`L4_AUTHOR_PLAYTEST`:** **`PARTIAL_ACCEPTED_COMBAT_OK`** (19/20 подтверждено владельцем на `4c47c1c`; портрет `UNVERIFIED`; 3 визуальных замечания вынесены в следующий пакет визуального завершения ET).

## Elder Titan · предыдущая база `b00879c` (`feat/elder-titan-r7-slice`)

[Историческая база L3](technical-findings/ELDER_TITAN_R7.md#8-базовые-свидетельства-ветки-featelder-titan-r7-slice-b00879c--историческая-база-l3). Базовый срез `b00879c` снял разрушение пола с Earth Splitter и собрал первые прототипы `slab`/`pit`; механические решения заменены поправкой §17.8 в `feat/elder-titan-multi-spirit-update` выше.

<a id="r7-tech"></a>
# Поправки к матрице для 1330e60 · 24.12.2026

Сводка ниже имеет приоритет над исходными строками bf88e84. Это техническая проверка до независимого ревью, не выпуск для приёмки.

Прогон из корня через `powershell -NoProfile -ExecutionPolicy Bypass -File tools/run_validators.ps1 -LuaExe <CLI>`. Локально CLI lua51.cmd передаёт -e и arg[0..1] LuaJIT 2.1.1795877850 (Lupa 2.9). Нужен LuaJIT с bit. Генерируемые журналы и зависимости вне репозитория.

|Изменение|L1 FAIL/WARN/PASS|L2 FAIL/WARN/PASS|
|---|---|---|
|ec70d6d, совпадает с опубликованным эталоном bf88e84|16/5/2|5/0/12|
|3310e0d, владение и precache|9/5/3|3/0/14|
|79a13a9, контракты и загрузка|3/2/7|2/0/15|
|b662e8e, команды и классификация|3/2/7|0/0/17|
|1330e60, предупреждения огров|2/2/8|0/0/17|

- L1 проверил 132 Lua, 5 KV. Исправлены активное союзное Q Io и отменённые заряды R (новый КД не назначен), загрузка двух провайдеров и require самотестов внутри pcall, precache трёх NPC и двух частиц. Урон переката читает накопленный бонус. Эффект Razor привязан к целям удара, поводок к модификатору грявола. Не доказаны численные результаты, видимость и корректность всех путей загрузки движком.
- L2 проверил Activate, 214 действий в 12 категориях, регистрацию frozen вместо отсутствующего embrace, роль melee у ghost, враждебность пар, три раунда, повтор, stop и потерю участника. Пять боссов прошли mock 12 с с рестартом. У ET и Enigma исчезли 12 и 2 повторных освобождения. У AA, Razor и резервного пути Treant владение исправлено по коду, прежние повторы в этих путях не доказаны.
- L3 частично. По каталогу pak01_dir.vpk найдены chasmFx, chainFx, latchFx, darkmoon_generic_aoe и wisp_tether. SHA-256 совпал у 15 изменённых Lua/KV. Карта, Panorama и ресурсы компиляции не требовали.
- Открытые FAIL. Срез Elder Titan закрыл обрушение из Splitter в `b00879c`, объединён с Hammer-полом (`7858463`) и обновлён под решение §17.8 в `integration/elder-titan-r7` (`L1_AUTHOR_RULING_ET PASS`, `L2 24/24 PASS`, `L3 PARTIAL`, `L4 PENDING_OWNER`). Единственный оставшийся `L1 FAIL` — Младший не использует `hookParallelOffset`, нужен реальный параллельный бросок с проверкой препятствий. `L1 WARN` — общий `tick()` 5 Гц. Отдельно остаются одиночный `sparring_bot`, Эмпатия и жизненный цикл порталов, движение гряволов, прочие незакрытые строки исходной матрицы.
- L4 PENDING после независимого ревью. Проверить включение и разрыв трёх связей Io, два портала, кокон Lich G2+G4, попадания переката до и после камня, ghost на 145, смену сторон и контроль после выхода в 2/4 игрока. Проверить границы кругов и прямоугольника огров, цепной удар Razor и отцепление грявола. Повторить с отменой и перезапуском, проверяя отсутствие оставшихся эффектов. Сверить загрузку юнитов, ошибки Lua и панель. Проверка одного игрока не доказывает PvP.

---

# Winter Coop — Актуальная матрица готовности R7 (4-уровневая верификация)

**Актуальная игровая база:** `origin/integration/r7-local` (`d8152fcfba33caaee9584fe546b39291df08d667`, docs `bf88e8476fb2d1ced018fc4085ba7515af7ea3e3`)  
**Процесс и правила:** [QUALITY_PROCESS.md](QUALITY_PROCESS.md) | **Сверка аудита:** [R7_AUDIT_RECONCILIATION.md](R7_AUDIT_RECONCILIATION.md) | **Прогон валидаторов:** [VALIDATOR_BENCHMARK_R7.md](VALIDATOR_BENCHMARK_R7.md)  
**Источники истины:** последние решения владельца → `Winter_Coop_Knowledge_Base.md` Глава 17 (R7) → главы R6 (в неотменённой части) → технические исследования (`docs/research/*`).

---

## Обозначения 4 уровней верификации (успех одного уровня НЕ доказывает остальные)

- **`L1_STATIC`** — синтаксис Lua 5.1/LuaJIT (`-p`), KV-грамматика и контракты, прекеш, отсутствие мёртвых символов/двойного release/боевого `DebugDraw` (`tools/validate_kv_and_static.ps1`).
- **`L2_MOCK_LUA`** — исполнение реальных модулей в Lua 5.1/LuaJIT на Mock Dota API (`tools/smoke_mock_dota.lua`, `tests/*`, `check_*`).
- **`L3_ENGINE_TECH`** — локальные технические проверки Source 2 / Workshop Tools (**без игры агентов в Dota 2**): компиляция VMAP/Panorama, ассеты/VPK, SHA-256 установки, анализ логов.
- **`L4_AUTHOR_PLAYTEST`** — **исключительно ручная игровая приёмка владельца** в клиенте Dota 2.

Статусы ячейки: `PASS` | `PARTIAL` | `FAIL` | `PENDING` | `N/A`.

---

## 1. Инфраструктура, запуск, ИИ и кампания

| # | Подсистема / Срез | `L1_STATIC` | `L2_MOCK_LUA` | `L3_ENGINE_TECH` | `L4_AUTHOR_PLAYTEST` | Ключевые открытые дефекты / остаток |
|---|---|---|---|---|---|---|
| 1 | Старт `Activate()`, реестр `WinterTestTools` (226 действий / 12 категорий) | `PASS` (`pcall` на `*_test_tools`) | `PASS` | `PENDING` (новый SHA-256 в Pkg 3) | `PARTIAL` (боссы запускались, новые `boss.extra.*` ждут L4) | Обёрнуто в `pcall`; добавлены 9 действий `boss.extra.*` (`0b32497`). |
| 2 | Кампания 3 актов (`progression.lua`) и переходы | `PASS` | `PASS` (`check_economy_npcs_r7`) | `PENDING` | `PENDING` | Добавлены `validateRegistryPool` на старте, защита 1-го вайпа на финальном боссе и расчёт `s.killRatio` (`3944149`). Мини-игра Акта I и полный забег ждут L4. |
| 3 | Диспетчер 5 новых боссов (`cast_driver.lua` + `boss_phase.lua`) + **AA, Enigma, Razor, Jakiro** | `PASS` | `PASS` (`check_bosses_r7`, `0b32497`, `0ea507c`) | `PENDING` (единый батч Codex L3) | `PENDING` | Закрыты Jakiro (`trailFx`, dual breath, телеграфы), Enigma (`enigma_base_attack.vpcf`, Greater Eidolon re-merge, clamp BH), Razor (`razor_plasma_*` очистка, живой генератор, Link refresh), AA (1→5 Mini Ice Blasts, фазы). |
| 4 | **Elder Titan** (§17.8 · `dev/r7-trunk`, `5c2649f` + `4d31305`) | `PASS` | `PASS` (7 ET + `L2_PKG2_ET_COSMETICS_PILOT`) | `PENDING` (Part B VMAP/VPK + `AttachWearables` логи) | **`PARTIAL` (19/20 боевые механики приняты на `4c47c1c`)** | Заморожен до L4. Part A/B визуала пропасти и пилот `AttachWearables` ждут единого L3 и L4. |
| 5 | **Ogre Duo** & **Treant** | `PASS` | `PASS` (`L2_BOSS_PKG1_*`, `check_bosses_r7`) | `PENDING` (единый батч Codex L3) | `PENDING` | Закрыты утечки `teleFx`/`waveFx`, прерывание Four Fissures жёстким контролем (`0b32497`), круг Ambush `320` + телеграфы лоз + Зачарованная фаза Treant. |
| 6 | **AI Director**, **HordeAI**, **Mirror Copies**, **Duels** | `PASS` | `PASS` (`check_mirror_copies_r7`, `check_duels_r7`) | `PENDING` | `PENDING` | Исправлены `ghost`=`melee`, `wcDuo`/`wcAiPaused` против `arena.step`, `teamBoard` дедуп, реальные КД/CC/снимок копий, восстановление `.winterFoe`, одновременный PvP KO, реальный `sparring_bot`. |
| 7 | **Эвакуация и Гряволы** (`evacuation.lua`) | `PASS` (0 FAIL; общий `tick()` `WARN`) | `PASS` (`check_evacuation_r7`) | `PENDING` | `PENDING` | Внутренний thinker 20 Гц, GridNav/LOS стены/обрывы, иммунитет в безопасной комнате, `attach_hitloc` на `latchFx`, отцепление при смерти. Формула числа гряволов `[П]` ждёт L4. |
| 8 | **Экономика / Магазин / Снежинки / 9 NPC / 8 Общих подарков** | `PASS` | `PASS` (`check_economy_npcs_r7`) | `PENDING` (`AddItemByName` при полном инвентаре) | `PENDING` | Закрыты `heritage` (редкость снежинок), очистка `guardian_golem`, BH-скидка, `purchaseShopSlot` (`Snowflakes.removeDefect`/`applyPassiveAmplifier`), Яйкин (`yaykinOnHeroDeath`), 5 карт Оракула. Остаётся Panorama UI магазина и уточнение `defect_remover` для `kind == "negative"`. |
| 9 | **Пространственный слой и движение** (`spatial.lua`, `pack_common.lua`) | `WARN` (общий 5 Hz `tick()`) | `PASS` | `PENDING` | `PENDING` | `Evac` переведён на 20 Гц, Io порталы на 20 Гц, Sven/PB толчки пошаговые; полный перевод всех принудительных движений на `LUA_MODIFIER_MOTION_*` — по результатам L4. |

---

## 2. Матрица 18 героев (с учётом `R7_AUDIT_RECONCILIATION.md`)

| # | Герой | Приоритет работ | `L1_STATIC` | `L2_MOCK_LUA` | `L3_ENGINE_TECH` | `L4_AUTHOR_PLAYTEST` | Подтверждённые открытые дефекты |
|---|---|---|---|---|---|---|---|
| 1 | **Io** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_io_r7`, `L2_WAVE2_IO_BREW_DAMAGE_FILTER`) | `PENDING` (`SetDamageFilter`/`SetModifierGainedFilter`, `arc_warden_magnetic.vpcf`) | `PENDING` | Закрыто в `3a24b23`/`f7590e1`/`995e48d`: активный `wc_link` + 2-сегментный Shard, `wc_rotate`, `wc_move` dome FX + 12с КД + 20 Гц thinker, Эмпатия пред-уроновый фильтр + деление контроля (фильтр AoE/self-state/consumable/knockback) + автономный Tether. Остаётся L3/L4 и уточнение `ability == nil` дебаффов. |
| 2 | **Brewmaster** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_brewmaster_r7`, `L2_WAVE2_IO_BREW_DAMAGE_FILTER`) | `PENDING` (2-pass `SetDamageFilter`, звуки) | `PENDING` | Закрыто в `0b79c26`/`995e48d`: G4 последовательные Духовные Оболочки (`earth->fire->storm->void`, нативный R сохранён), Innate отсрочка 30%/50% Shard, G1 `wc_clap` `NO_TARGET` + VFX/урон, G3 боковой дрифт, исключены 6 устаревших R6 снежинок. Уточнить в L4/Opus распределение Brew+Io `895/105` vs `850/150`. |
| 3 | **Pudge (+ Младший)** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_pudge_r7`) | `PENDING` (`MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE` в DLL, Rot SFX) | `PENDING` | Закрыто в `a6b7a24`/`f7590e1`: Innate +50% STR, единый радиус Rot (`c.r`) + пассивный VFX/SFX + срез хила/регена + мгновенный тоггл + защита Dismember, Devour без прерывания, Младший (фланговый→прямой хук, синхронизация КД, `wcForceHookUntil` 0.8s TTL, угроза боссов, подражание). |
| 4 | **Lich** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_void_lich_r7`) | `PENDING` | `PENDING` | Закрыто в `a93fe64` + ранних фиксах: `modifier_wc_frozen`, немедленная очистка `modifier_wc_blue` в `I.sync`/`I.cleanup`, `X.valid` в `I.hurt`, блокировка обхода босса через прямой `wc_snow:OnSpellStart()`. Визуал синей полосы маны — на L4. |
| 5 | **Sven** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_sven_r7`) | `PENDING` (иконка `sven_wrath_of_god`) | `PARTIAL` (база удачна) | Закрыто в `896cca4`: G1 якорь Storm Hammer при смерти цели (`modifier_wc_sven_anchor`), G3 плавный толчок Warcry (`<=15u/tick`), G4 врождённая конверсия броня↔атака без рекурсии (`sven_wrath_of_god`). |
| 6 | **Earth Spirit** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_earth_spirit_r7`, `SMOKE 9`) | `PENDING` (L3 KV/slot check) | `PENDING` | Закрыто в `4d31305`: `rollBonusDmg`, формула `rock_damage + 0.25*atk`, крит G1 (без бильярда/Revenant's Brooch), реальный физический вампиризм ×0.40 (дедуп Vladmir). Остаток на будущее: G4 модель камня (не трогалась) и L4-баланс `[П]`. |
| 7 | **Techies** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_techies_pinball`, `SMOKE 9`) | `PENDING` | `PENDING` | Закрыто в `4d31305`: кэш погибших мин, запуск при 0 врагах с 0 урона союзникам, цепи полёта до `maxChainHops=6` с проекцией `GetGroundPosition` и защитой чужого `modifier_wc_flight`. Проверить в L3/L4 дефьюз мин автоатаками врагов. |
| 8 | **Drow Ranger** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_drow_r7`, `SMOKE 9`) | `PENDING` (Panorama `winter.js`) | `PENDING` | Закрыто в `4d31305`: G3 `IsChanneling()`, живой `-GetForwardVector()`, motion-guards, ограниченный след `<=8`; G2 нормали и unstuck боковых крыльев; удалена `#Gift5` в `winter.js` и остатки `wc_heavy`. Проверить в L4 поворот при нативном Multishot и контраст следа. |
| 9 | **Templar Assassin** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_chen_ta_r7`, `SMOKE 9`) | `PENDING` | `PENDING` | Закрыто в `4d31305`: снято подавление лучей `"psi"` призм при G3+G4, детерминированный tie-break, защита от нулевых векторов и `maxBounces=32`. Проверить в L4 выравнивание высоты `+85z` vs `+62z` на склонах. |
| 10 | **Juggernaut** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_juggernaut_r7`) | `PENDING` | `PENDING` | Закрыто в `b2542c9`/`f7590e1`: ключ `healing_ward_heal_amount`, `modifier_wc_series` видимость/transmitter, ограниченный возврат Blade Fury `<=1200` + `GetGroundPosition`, пул 4 зарядов `wc_steps` (`20s [П]`, `Z.swap` не затирает КД, `RefundManaCost`), `J.cleanup`. |
| 11 | **Lycan** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_lycan_r7`) | `PENDING` (`Hero_Lycan.PreAttack` soundevent) | `PENDING` | Закрыто в `d56a83c`: R7 Innate Вампирская метка (`10% / 1.5s [П]`), сняты `MinHealth=1` на Howl и гейт Shapeshift, короткий звук прыжка G4, `L.cleanup`. |
| 12 | **Faceless Void** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_void_lich_r7`) | `PENDING` | `PENDING` | Закрыто в `a93fe64`: `M.precache(ctx)` (`npc_dota_hero_monkey_king`), защита отменённого G2, `M.cleanup`. UX-кнопка кредита G4 (вместо чата `-wc loan`) — отдельный Panorama-вопрос после L4. |
| 13 | **Silencer** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_puck_silencer_r7`) | `PENDING` | `PENDING` | Закрыто в `ae69e0e`: `wc_vow:GetManaCost`, KV-масштабируемое лечение `S.healCurseAlly` с троттлингом VFX/SFX, длительность Global Silence по KV + гейт `self:has(S,4)`, `S.cleanup`. |
| 14 | **Puck** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_puck_silencer_r7`) | `PENDING` (`Hero_Puck.Phase_Shift` soundevent) | `PENDING` | Закрыто в `ae69e0e`: атаки Shard исходят от возвращаемых врагов (`Source = v`), нативный `Hero_Puck.Phase_Shift`, `P.cleanup`. |
| 15 | **Primal Beast** | **FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_primal_beast_r7`) | `PENDING` | `PENDING` | Закрыто в `5376dc2`: плавный пошаговый толчок Trample (`<=28u/tick`), удалён мёртвый `feast`, добавлены shockwave FX и дедуп `ScreenShake`, `P.cleanup`. |
| 16 | **Bounty Hunter** | **DEFERRED / PARTIAL FIX (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_economy_npcs_r7`) | `PENDING` | `PENDING` | Отложен в R7. Подключена скидка BH (кап 25%) в `Economy.purchaseShopSlot` (`3944149`); колесо и полный цикл героя ждут L4/решения владельца. |
| 17 | **Chen** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_chen_ta_r7`, `SMOKE 9`) | `PENDING` (icons & KV keys) | `PENDING` | Закрыто в `4d31305`: строгий гейт ауры Divine Favor `GetLevel() > 0` + очистка устаревших баффов, очистка `m.bless`/`modifier_wc_favor_link` (с сохранением не-G3 3x баффа в `M.sync`), `GetTexture()`. Проверить в L3/L4 иконки `chen_hand_of_god`/`chen_divine_favor` и KV-ключи. |
| 18 | **Batrider** | **DEFERRED / TECH FIXED (Pkg 3 `a112c5a`)** | `PASS` | `PASS` (`check_batrider_r7`) | `PENDING` | `PENDING` | Отложен в R7. Закрыты тех. дефекты (`ad01730`): пропуск траты HP `wc_fire` в `modifier_wc_air` + `NON_LETHAL + HPLOSS`, границы Lasso (`X.safe`), лимит 7 `oilFire` FX на лужу + `F.cleanup`. |

---

## 3. Ближайшие пакеты вертикальных срезов (после принятия данного PR)
Массовое исправление игровых механик в рамках инфраструктурного PR намеренно **не выполнялось**. Рекомендуемый порядок первых параллельных вертикальных срезов (согласовано с `docs/R7_AUDIT_RECONCILIATION.md`):
1. **Пакет 1 (База владения ресурсами + Безопасный старт):** изоляция `*_test_tools` в `pcall` при старте + единый `mgr:releaseParticle(fx)` (закрывает 5 файлов `L1_PARTICLE_DOUBLE_RELEASE` и 14 runtime double-release у ET/Enigma) + исправление `Lich modifier_wc_embrace`.
2. **Пакет 2 (Elder Titan по решению автора §17.8 + Hammer-пол — интегрировано в `integration/elder-titan-r7`, ожидает минимальный локальный деплой Codex L3 + L4):** `collapseTile` убран из `castEarthSplitter`; объединены 25 подвижных Hammer-кистей и Frostivus-сет (`7858463`) с ~6 независимыми астральными духами, накоплением бонуса урона строго на физическом возврате за уникальные попадания Echo Stomp, постоянным разрушением плит, восстановительным Echo Stomp Титана при `> 50%`, изоляцией Client VM (`elder_titan_cfg.lua`), исправлением callback Natural Order и 3 узорами Earth Splitter без обрушения пола (`L1 PASS`, `L2 24/24 PASS`, `L3 PARTIAL`, `L4 PENDING_OWNER`).
3. **Пакет 3 (Io Q + портальная пара, параллельно с Пакетом 2):** исправить `wc_link` KV (`PASSIVE` → активная) → 1 связь → Эмпатия → персистентные порталы с очисткой.
