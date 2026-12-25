## Elder Titan · интеграция `integration/elder-titan-r7` (25.12.2026)

[Срез, параметры, контракт пола, дедуплицированный список Codex L3 и приёмка](technical-findings/ELDER_TITAN_R7.md) | [Hammer-пол и доказательства L3](technical-findings/ELDER_TITAN_FLOOR_R7.md) | Нормативное решение: `Winter_Coop_Knowledge_Base.md` **§17.8**.  
Ветка `integration/elder-titan-r7` (слияние `feat/elder-titan-multi-spirit-update` `48c131b` + `origin/fix/et-hammer-floor-r7` `708fa05` / `7858463` поверх `3ce7a3a`): 25 подвижных Hammer `func_brush` плит (бесшовный `court.vmat`, дно `-832`, байт-в-байт сохранён `winter_coliseum.vpk`), ~6 независимых духов с `F.warn`/`F.cancel`, бонус урона строго на физическом возврате за уникальных героев под Echo Stomp (пролёт = 0 стаков), отмена авто-восстановления и сброса плит по фазам, восстановительный Echo Stomp Титана при разрушении строго `> 50%` (физ. урон + истинный стан `modifier_wc_et_stun`, полное восстановление кистей, `Spirit.cancelStaleStomps`, сброс стаков), комплект **Frostivus 2018 Blades of the Terraforge**, чистая клиент-безопасная таблица `elder_titan_cfg.lua`, исправленный Valve callback Natural Order `GetModifierPhysicalArmorBase_Percentage -> 0`, и 3 узора Earth Splitter без обрушения пола.  
- **`L1_STATIC`:** 0 новых падений (`1 FAIL` несвязанный Pudge Junior `hookParallelOffset`, `1 WARN` глобальный `tick()` 5 Гц, `9 PASS`; 137 Lua, 5 KV; `L1_AUTHOR_RULING_ET PASS`).
- **`L2_MOCK_LUA`:** **`24 PASS / 0 FAIL`** (`L2_TEST_TOOLS_CONTRACT` 217 действий / 12 категорий, `L2_BOSS_RUNTIME_ELDER_TITAN`, `L2_ET_SINGLE`, `L2_ET_FULL`, `L2_ET_MULTI_SPIRIT_DISTRIBUTION`, `L2_ET_INDEPENDENT_STOMP_AND_BUFF`, `L2_ET_FLOOR_ACCUMULATION_AND_THRESHOLD`, `L2_ET_EDGE_CASES_AND_CLEANUP`, `L2_ET_CLIENT_VM_AND_NATURAL_ORDER`).
- **`L3_ENGINE_TECH`:** **`PARTIAL`** (карта, `winter_coliseum.vpk` SHA-256 `D023A999...`, Frostivus-сет и `cracks`/`debris` уже подтверждены Codex в `7858463`/`708fa05`; остаток — локальная установка объединённых скриптов без перекомпиляции VMAP + точечная проверка 4 клиентских/ресурсных пунктов в `ELDER_TITAN_R7.md` §6).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING_OWNER`**.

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
| 1 | Старт `Activate()`, реестр `WinterTestTools` (214 действий / 12 категорий) | `FAIL` (нет `pcall` на `*_test_tools`) | `PASS` | `PASS` (SHA-256) | `PARTIAL` (боссы запускались, все 214 кнопок не проверены) | Обернуть `hero_polish_test_tools` и `ai_r6_test_tools` в `pcall` для безопасности пользовательской сборки. |
| 2 | Кампания 3 актов (`progression.lua`) и переходы | `PASS` | `PASS` (пул `Registry`) | `PENDING` | `PENDING` | Мини-игра Акта I пропускается; нет стартового `assert` всего пула; полный забег не проверен. |
| 3 | Диспетчер 5 новых боссов (`cast_driver.lua` + `boss_phase.lua`) | `PASS` (double-release и `chasmFx`/`chainFx` закрыты) | `PASS` (AA/Jakiro/Razor/Enigma/ET `PASS`, 0 double-release) | `PARTIAL` (SHA-256 `1330e60`/`b00879c`/`7858463`; деплой скриптов `integration/elder-titan-r7` `PENDING_CODEX`) | `PARTIAL` (автор подтвердил старт кастов; качество атак и новый ET `PENDING_OWNER`) | Интегрированный ET ждёт локального деплоя Lua Codex + авторской приёмки; остаются снеговик AA (6 ударов) и приёмка остальных 4 боссов. |
| 4 | **Elder Titan** (§17.8 · `integration/elder-titan-r7`) | `PASS` (`L1_AUTHOR_RULING_ET PASS`, 0 double-release) | `PASS` (`L2_BOSS_RUNTIME_ELDER_TITAN`, `L2_ET_SINGLE`, `L2_ET_FULL` + 5 регрессий §17.8/Client-VM) | `PARTIAL` (Hammer-пол, VPK `D023A999...`, Frostivus-сет подтверждены в `7858463`; остаток — деплой Lua + 4 точечные проверки в `ELDER_TITAN_R7.md` §6) | `PENDING_OWNER` | Локальная установка скриптов Codex (без пересборки VMAP), независимое ревью и авторская приёмка `[П]`-параметров. |
| 5 | **Ogre Duo** & **Treant** | `FAIL` (`DebugDraw` Ogre, double-release Treant) | `PASS` (self-tests) | `PASS` (SHA-256) | `PARTIAL` (качество ниже целевого) | Заменить `DebugDraw*` у Ogre на нативные частицы; проверить радиус Ambush `176/320` и очистку лоз у Treant. |
| 6 | **AI Director**, **HordeAI**, **Mirror Copies**, **Duels** | `PASS` | `FAIL` (`ghost`=`ranged`, `duels` одна команда) | `PENDING` | `PENDING` | Починить роль `ghost`, attack tokens, `formation`, перезапись приказов `arena.step` для копий, разделение команд и `sparring_bot` в дуэлях. |
| 7 | **Эвакуация и Гряволы** (`evacuation.lua`) | `FAIL` (`latchFx` не используется; `WARN` 5 Hz) | `PASS` (отказ портала Io при захвате) | `PENDING` | `PENDING` | Реализовать прыжок, стены, `latchFx`, перенос на 20–30 Hz / Motion Controller, согласовать формулу числа гряволов. |
| 8 | **Экономика / Магазин / Снежинки / 9 NPC / 8 Общих подарков** | `WARN` (`npc_dota_warlock_golem_2` precache) | `PASS` (unit-таблицы) | `PENDING` | `PENDING` | Нет UI покупок/реролла/выдачи предметов, нет реального чтения снежинок способностями, неполный драфт/эффекты общих подарков и 9 NPC (Наследство по §14 — редкость снежинок, не золото). |
| 9 | **Пространственный слой и движение** (`spatial.lua`, `pack_common.lua`) | `WARN` (0 Motion Controllers, 5 Hz `tick()`) | `PASS` (математика `spatial.lua`) | `PENDING` | `PENDING` | `firstSweptHit` только у ракеты Tinker; `residualRadii` не в игре; перевести принудительное движение на `LUA_MODIFIER_MOTION_*`. |

---

## 2. Матрица 18 героев (с учётом `R7_AUDIT_RECONCILIATION.md`)

| # | Герой | Приоритет работ | `L1_STATIC` | `L2_MOCK_LUA` | `L3_ENGINE_TECH` | `L4_AUTHOR_PLAYTEST` | Подтверждённые открытые дефекты |
|---|---|---|---|---|---|---|---|
| 1 | **Io** | **REWORK** | `FAIL` (`wc_link` `PASSIVE`) | `PASS` (математика) | `PENDING` | `PENDING` | `wc_link` `PASSIVE` (не кастуется!), 4 заряда `wc_move`, Эмпатия без деления контроля и перехвата летального урона, персистентный VFX и очистка порталов, траектория Shard. |
| 2 | **Brewmaster** | **REWORK** | `PASS` | `PASS` (unit) | `PENDING` | `PENDING` | Путь от R к оболочкам (`B.SHELL_ORDER` не подключён), старый `wc_element`, `wc_clap` KV, прекеш звуков, летальный урон до отсрочки, перехват движения Drunken Stagger. |
| 3 | **Pudge (+ Младший)** | **REWORK** | `FAIL` (`hookParallelOffset`), `WARN` (precache Pudge) | `PASS` (self-test) | `PENDING` | `PENDING` | Врождённые +50% STR, прерывание Dismember от Devour, пассивный Rot (VFX/SFX/срез хила), облако `380↔210`; у Младшего смещение, подражание и Lua-атаки. |
| 4 | **Lich** | **FIX (P1)** | `PASS` | `FAIL` (`modifier_wc_embrace`) | `PENDING` | `PENDING` | Опечатка `modifier_wc_embrace` вместо `modifier_wc_frozen` (ломает лечение кокона G2+G4); отсутствует синяя полоса «Жизненная мана». |
| 5 | **Sven** | **FIX** | `PASS` | `PASS` | `PENDING` | `PARTIAL` (база удачна) | G4 всё ещё `modifier_wc_pressure` вместо конверсии броня↔атака (+ рассинхрон UI), источник молота после смерти цели, толчок Warcry. Сохранить `TrackingProjectile` и жесты. |
| 6 | **Earth Spirit** | **FIX** | `FAIL` (`rollBonusDmg`), `WARN` (precache stone) | `PASS` (decay) | `PENDING` | `PENDING` | `rollBonusDmg` не прибавляется к урону, формула и крит G1, предметный вампиризм, скрытие модели в G4. Сохранить бильярд и 16-лучевые рикошеты. |
| 7 | **Techies** | **FIX** | `PASS` | `PASS` (pinball math) | `PENDING` | `PENDING` | G4 Mine Pinball ищет мину после гибели, случай без вражеского урона, `X.lock` в цепях (не добавлять урон союзникам). |
| 8 | **Drow Ranger** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | Боковые секции «П»-стены, G3 скольжение (`IsChanneling()`, направление за курсором, след), удалить `#Gift5` в `winter.js`. |
| 9 | **Templar Assassin** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | Геометрия выравнивания призм, невидимость лучей призм при G3+G4. |
| 10 | **Juggernaut** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | KV-ключ лечения варда, превью и скорость возврата Blade Fury, `m.sword` и стойки, `ROOT_DISABLES` и мана, заряды Omnislash и `modifier_wc_series`. |
| 11 | **Lycan** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | Врождённая вампирская метка, остатки Shapeshift в G1, `MinHealth=1` на Howl, звук прыжка G4. |
| 12 | **Faceless Void** | **FIX** | `PASS` | `PASS` (4 искл. Void) | `PENDING` | `PENDING` | Прекеш MK для копий G1, кредит G4 только через чат `-wc loan` и параметры. |
| 13 | **Silencer** | **FIX** | `PASS` | `PASS` (chain) | `PENDING` | `PENDING` | Визуал/звук лечения G1, цена и урон `wc_vow`, длительность Global Silence. |
| 14 | **Puck** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | Нативный VFX Phase Shift, источник атак Shard (должны идти от возвращаемых врагов). |
| 15 | **Primal Beast** | **POLISH** | `PASS` | `PASS` | `PENDING` | `PENDING` | Мгновенный телепорт Trample (145u), остатки поедания крипов, тяжесть удара/читаемость столкновения. |
| 16 | **Bounty Hunter** | **POLISH** | `PASS` | `PASS` | `PENDING` | `PENDING` | (Отложен в R7). Числовой код `IsKeyDown` исправлен; колесо не проверено в игре; скидка не подключена к магазину. |
| 17 | **Chen** | **POLISH** | `PASS` | `PASS` | `PENDING` | `PENDING` | Утечка ауры Divine Favor на 0 уровне, индикация G3/G4, привязка частицы. |
| 18 | **Batrider** | **POLISH** | `PASS` | `PASS` | `PENDING` | `PENDING` | (Отложен в R7). Совместная трата HP при G2+G3, границы Lasso (`X.safe`), плотность частиц нефти. |

---

## 3. Ближайшие пакеты вертикальных срезов (после принятия данного PR)
Массовое исправление игровых механик в рамках инфраструктурного PR намеренно **не выполнялось**. Рекомендуемый порядок первых параллельных вертикальных срезов (согласовано с `docs/R7_AUDIT_RECONCILIATION.md`):
1. **Пакет 1 (База владения ресурсами + Безопасный старт):** изоляция `*_test_tools` в `pcall` при старте + единый `mgr:releaseParticle(fx)` (закрывает 5 файлов `L1_PARTICLE_DOUBLE_RELEASE` и 14 runtime double-release у ET/Enigma) + исправление `Lich modifier_wc_embrace`.
2. **Пакет 2 (Elder Titan по решению автора §17.8 + Hammer-пол — интегрировано в `integration/elder-titan-r7`, ожидает минимальный локальный деплой Codex L3 + L4):** `collapseTile` убран из `castEarthSplitter`; объединены 25 подвижных Hammer-кистей и Frostivus-сет (`7858463`) с ~6 независимыми астральными духами, накоплением бонуса урона строго на физическом возврате за уникальные попадания Echo Stomp, постоянным разрушением плит, восстановительным Echo Stomp Титана при `> 50%`, изоляцией Client VM (`elder_titan_cfg.lua`), исправлением callback Natural Order и 3 узорами Earth Splitter без обрушения пола (`L1 PASS`, `L2 24/24 PASS`, `L3 PARTIAL`, `L4 PENDING_OWNER`).
3. **Пакет 3 (Io Q + портальная пара, параллельно с Пакетом 2):** исправить `wc_link` KV (`PASSIVE` → активная) → 1 связь → Эмпатия → персистентные порталы с очисткой.
