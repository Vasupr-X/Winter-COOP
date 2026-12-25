## Актуальная рабочая основа `dev/r7-trunk` (26.12.2026 — Playtest Package 2 `4d31305`)

- **Единая рабочая база:** `dev/r7-trunk` (объединяет `integration/elder-titan-r7` `4c47c1c`, `feat/pkg1-boss-quality-and-process` `66e86a7`, инфраструктуру фаз 0–2 `66064fc`, фикс экспортёра `0086646`, визуальное завершение ET `5c2649f` и Playtest Package 2 `4d31305`; `main` не изменялся).
- **Playtest Package 2 (`4d31305`, готов к батчевому `L3_ENGINE_TECH` Codex и `L4_AUTHOR_PLAYTEST` владельца):**
  - **Elder Titan Visual Polish (`5c2649f`, `claude-opus-5-5-high` `APPROVE_FOR_PLAYTEST`):** Part A (3-стадийное разрушение плит, дымка пропасти, радиальная волна подъёма) + удалённая Part B (`build.cjs` глубокая чёрная шахта до `-2048`).
  - **Elder Titan Native Cosmetics + Portrait Pilot (`npc_winter_elder_titan_boss` ТОЛЬКО):** `Creature.AttachWearables` (`26892, 26893, 26894, 26896, 26897`, подтверждены в `local_vpk_cache/auto-7052/auto/items_subset.json`), `useNativeWearables = true`, 0 `et_equipment` `prop_dynamic`, без `portraits.txt` в итерации 1 (`L2_PKG2_ET_COSMETICS_PILOT PASS`).
  - **Исправления 5 героев по R7:** Techies G4 Mine Pinball (`winter/waves.lua`, `check_techies_pinball.lua`), Earth Spirit G1 (`winter/earth_spirit.lua`, `check_earth_spirit_r7.lua`), Drow Ranger G2/G3 + UI `#Gift5` (`winter/second_drow.lua`, `second.lua`, `gifts.lua`, `winter.js`, `check_drow_r7.lua`), Chen L0 Divine Favor + G3/G4 (`winter/chen.lua`, `check_chen_ta_r7.lua`), Templar Assassin G3+G4 призмы (`winter/assassin.lua`, `check_chen_ta_r7.lua`).
  - **Верификация `4d31305`:** `L1_STATIC = PASS` (`0 FAIL, 1 WARN, 10 PASS`, `L1_MODIFIER_API_CONTRACT PASS` по 141 Lua / 103 модификаторам), `L2_MOCK_LUA = PASS` (`0 FAIL, 1 WARN, 44 PASS`), независимое ревью `APPROVE_FOR_PLAYTEST` (`SAME_FAMILY_FALLBACK` из-за 5-часового лимита Claude `429`), `L3_ENGINE_TECH = PENDING` (единый батч), `L4_AUTHOR_PLAYTEST = PENDING`.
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
| 1 | Старт `Activate()`, реестр `WinterTestTools` (214 действий / 12 категорий) | `FAIL` (нет `pcall` на `*_test_tools`) | `PASS` | `PASS` (SHA-256) | `PARTIAL` (боссы запускались, все 214 кнопок не проверены) | Обернуть `hero_polish_test_tools` и `ai_r6_test_tools` в `pcall` для безопасности пользовательской сборки. |
| 2 | Кампания 3 актов (`progression.lua`) и переходы | `PASS` | `PASS` (пул `Registry`) | `PENDING` | `PENDING` | Мини-игра Акта I пропускается; нет стартового `assert` всего пула; полный забег не проверен. |
| 3 | Диспетчер 5 новых боссов (`cast_driver.lua` + `boss_phase.lua`) + **Пакет 1 (AA, Enigma, Razor)** | `PASS` | `PASS` (AA 6-hit, Enigma BH звук/удержание, Razor сеть `D/N` + генераторный Link, Jakiro, ET) | `PARTIAL` (ET `7858463` подтверждён; Пакет 1 ждёт L3/установку) | `PARTIAL` (ET боевые механики приняты 19/20; AA/Enigma/Razor ждут L4 по `PLAYTEST_PACKAGE_1_BOSSES.md`) | Закрыты правки AA/Enigma/Razor из Пакета 1; ждут L3/L4. |
| 4 | **Elder Titan** (§17.8 · `dev/r7-trunk`, база `4c47c1c`) | `PASS` | `PASS` (все 7 тестов ET + Client-VM + Natural Order) | `PARTIAL` (Hammer-пол, VPK `D023A999...`, Frostivus подтверждены) | **`PARTIAL` (19/20 подтверждено; боевые механики приняты!)** | Портрет `UNVERIFIED`. Следующий пакет (только визуал, боевую логику не трогать): пропасть без видимого помещения, выразительное предупреждение/разрушение, анимированный подъём плит. |
| 5 | **Ogre Duo** & **Treant** (**Пакет 1**) | `PASS` | `PASS` (`L2_BOSS_PKG1_OGRE_LEAP_CLEANUP`, `L2_BOSS_PKG1_TREANT_SPEC`) | `PENDING` (пакетный запрос Codex L3) | `PENDING` (см. карточку L4 в `PLAYTEST_PACKAGE_1_BOSSES.md`) | Закрыты утечки `teleFx`/`waveFx` в `ogre_duo.lua`, выравнивание круга Ambush `320` + очистка телеграфов лоз (`halfW=70`) + снятие таймера Зачарованной фазы в `treant.lua`. Ждёт L3/L4. |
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
| 6 | **Earth Spirit** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_earth_spirit_r7`, `SMOKE 9`) | `PENDING` (L3 KV/slot check) | `PENDING` | Закрыто в `4d31305`: `rollBonusDmg`, формула `rock_damage + 0.25*atk`, крит G1 (без бильярда/Revenant's Brooch), реальный физический вампиризм ×0.40 (дедуп Vladmir). Остаток на будущее: G4 модель камня (не трогалась) и L4-баланс `[П]`. |
| 7 | **Techies** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_techies_pinball`, `SMOKE 9`) | `PENDING` | `PENDING` | Закрыто в `4d31305`: кэш погибших мин, запуск при 0 врагах с 0 урона союзникам, цепи полёта до `maxChainHops=6` с проекцией `GetGroundPosition` и защитой чужого `modifier_wc_flight`. Проверить в L3/L4 дефьюз мин автоатаками врагов. |
| 8 | **Drow Ranger** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_drow_r7`, `SMOKE 9`) | `PENDING` (Panorama `winter.js`) | `PENDING` | Закрыто в `4d31305`: G3 `IsChanneling()`, живой `-GetForwardVector()`, motion-guards, ограниченный след `<=8`; G2 нормали и unstuck боковых крыльев; удалена `#Gift5` в `winter.js` и остатки `wc_heavy`. Проверить в L4 поворот при нативном Multishot и контраст следа. |
| 9 | **Templar Assassin** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_chen_ta_r7`, `SMOKE 9`) | `PENDING` | `PENDING` | Закрыто в `4d31305`: снято подавление лучей `"psi"` призм при G3+G4, детерминированный tie-break, защита от нулевых векторов и `maxBounces=32`. Проверить в L4 выравнивание высоты `+85z` vs `+62z` на склонах. |
| 10 | **Juggernaut** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | KV-ключ лечения варда, превью и скорость возврата Blade Fury, `m.sword` и стойки, `ROOT_DISABLES` и мана, заряды Omnislash и `modifier_wc_series`. |
| 11 | **Lycan** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | Врождённая вампирская метка, остатки Shapeshift в G1, `MinHealth=1` на Howl, звук прыжка G4. |
| 12 | **Faceless Void** | **FIX** | `PASS` | `PASS` (4 искл. Void) | `PENDING` | `PENDING` | Прекеш MK для копий G1, кредит G4 только через чат `-wc loan` и параметры. |
| 13 | **Silencer** | **FIX** | `PASS` | `PASS` (chain) | `PENDING` | `PENDING` | Визуал/звук лечения G1, цена и урон `wc_vow`, длительность Global Silence. |
| 14 | **Puck** | **FIX** | `PASS` | `PASS` | `PENDING` | `PENDING` | Нативный VFX Phase Shift, источник атак Shard (должны идти от возвращаемых врагов). |
| 15 | **Primal Beast** | **POLISH** | `PASS` | `PASS` | `PENDING` | `PENDING` | Мгновенный телепорт Trample (145u), остатки поедания крипов, тяжесть удара/читаемость столкновения. |
| 16 | **Bounty Hunter** | **POLISH** | `PASS` | `PASS` | `PENDING` | `PENDING` | (Отложен в R7). Числовой код `IsKeyDown` исправлен; колесо не проверено в игре; скидка не подключена к магазину. |
| 17 | **Chen** | **FIXED (Pkg 2 `4d31305`)** | `PASS` | `PASS` (`check_chen_ta_r7`, `SMOKE 9`) | `PENDING` (icons & KV keys) | `PENDING` | Закрыто в `4d31305`: строгий гейт ауры Divine Favor `GetLevel() > 0` + очистка устаревших баффов, очистка `m.bless`/`modifier_wc_favor_link` (с сохранением не-G3 3x баффа в `M.sync`), `GetTexture()`. Проверить в L3/L4 иконки `chen_hand_of_god`/`chen_divine_favor` и KV-ключи. |
| 18 | **Batrider** | **POLISH** | `PASS` | `PASS` | `PENDING` | `PENDING` | (Отложен в R7). Совместная трата HP при G2+G3, границы Lasso (`X.safe`), плотность частиц нефти. |

---

## 3. Ближайшие пакеты вертикальных срезов (после принятия данного PR)
Массовое исправление игровых механик в рамках инфраструктурного PR намеренно **не выполнялось**. Рекомендуемый порядок первых параллельных вертикальных срезов (согласовано с `docs/R7_AUDIT_RECONCILIATION.md`):
1. **Пакет 1 (База владения ресурсами + Безопасный старт):** изоляция `*_test_tools` в `pcall` при старте + единый `mgr:releaseParticle(fx)` (закрывает 5 файлов `L1_PARTICLE_DOUBLE_RELEASE` и 14 runtime double-release у ET/Enigma) + исправление `Lich modifier_wc_embrace`.
2. **Пакет 2 (Elder Titan по решению автора §17.8 + Hammer-пол — интегрировано в `integration/elder-titan-r7`, ожидает минимальный локальный деплой Codex L3 + L4):** `collapseTile` убран из `castEarthSplitter`; объединены 25 подвижных Hammer-кистей и Frostivus-сет (`7858463`) с ~6 независимыми астральными духами, накоплением бонуса урона строго на физическом возврате за уникальные попадания Echo Stomp, постоянным разрушением плит, восстановительным Echo Stomp Титана при `> 50%`, изоляцией Client VM (`elder_titan_cfg.lua`), исправлением callback Natural Order и 3 узорами Earth Splitter без обрушения пола (`L1 PASS`, `L2 24/24 PASS`, `L3 PARTIAL`, `L4 PENDING_OWNER`).
3. **Пакет 3 (Io Q + портальная пара, параллельно с Пакетом 2):** исправить `wc_link` KV (`PASSIVE` → активная) → 1 связь → Эмпатия → персистентные порталы с очисткой.
