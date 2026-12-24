# Проверка валидаторов Winter Coop на известных дефектах R7 (`ea64a2a` vs `bf88e84`)

**Дата прогона:** 2026-12-24  
**Команда запуска:**
```powershell
powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1 [-RepoRoot <path>]
```
**Использованный Lua-рантайм:** нативный `LuaJIT 2.1.1785598229` (Lua 5.1 ABI + `bit`, пользовательская установка в `%USERPROFILE%\tools\luajit\bin\luajit-cli.exe`). Dota 2 не запускалась.

---

## 1. Цель проверки
Подтвердить требование №7 процесса качества: автоматические валидаторы (`tools/validate_kv_and_static.ps1` уровня `L1_STATIC` и `tools/smoke_mock_dota.lua` уровня `L2_MOCK_LUA`) действительно **выявляют реальные дефекты из аудита** на старой версии R7 (`ea64a2a`), а не просто проверяют существование таблиц, и при этом **честно различают**, что уже исправлено в `integration/r7-local` (`bf88e84`), а что остаётся открытым.

---

## 2. Сводка прогона: старая R7 (`ea64a2a`) vs актуальная `integration/r7-local` (`bf88e84`)

| Уровень | Старая R7 (`ea64a2a`) | Актуальная `integration/r7-local` (`bf88e84`) | Что изменилось (подтверждено прогоном) |
|---|---|---|---|
| **`L1_STATIC`** | **20 FAIL**, 5 WARN, 2 PASS | **16 FAIL**, 5 WARN, 2 PASS | Исправлены 4 дефекта невидимых частиц **Jakiro** (`L1_BOSS_NO_PARTICLES` + `macroFx`/`iceFx`/`breathFx`). Остальные 16 реальных дефектов честно остаются `FAIL`. |
| **`L2_MOCK_LUA`** | **12 FAIL**, 0 WARN, 3 PASS | **5 FAIL**, 0 WARN, 12 PASS | Исправлены: краш `Activate()` (`test_tools.lua:176`), 214 действий `WinterTestTools`, пул `Progression ↔ Registry`, запуск атак **AA/Jakiro/Razor**, 3 сломанных self-test набора. Остальные 5 реальных дефектов честно остаются `FAIL`. |

---

## 3. Таблица обнаружения конкретных дефектов аудита

| # | Известный дефект из `R7_QUALITY_AUDIT.md` | Уровень и правило валидатора | Результат на `ea64a2a` | Результат на `bf88e84` |
|---|---|---|---|---|
| 1 | Краш `Activate()` из-за 2 аргументов в `registerProvider` (`ai_r6_test_tools.lua:27` → `test_tools.lua:176`) | `L2_ACTIVATE_BOOT` | **FAIL** (поймана точная строка `test_tools.lua:176`) | **PASS** (15/15 встроенных самотестов + `winter_director` зарегистрирован) |
| 2 | Контракт 214 действий `WinterTestTools` (`run` vs `handler`, 12 категорий) | `L2_TEST_TOOLS_CONTRACT` + `L2_SUITE_WINTER_CHECK_TEST_TOOLS` | **FAIL** (`Manifest must expose all 6 Dev Panel sections`) | **PASS** (214 действий, 12 категорий) |
| 3 | Незарегистрированные ID в `progression.lua` (`wolves`, `ghosts`, `golems`, `boss_treant`) | `L2_PROGRESSION_REGISTRY` | **FAIL** (пойманы все 4 отсутствующих ID) | **PASS** |
| 4 | Невидимый **Jakiro** (0 вызовов `CreateParticle`, неиспользуемые `macroFx`/`iceFx`/`breathFx`) | `L1_BOSS_NO_PARTICLES`, `L1_UNUSED_ASSET_FX`, `L2_BOSS_RUNTIME_JAKIRO` | **FAIL** (поймано и статически, и в L2) | **PASS** (частицы создаются, 0 double-release) |
| 5 | 4 новых босса без кастов / 0 частиц на 12с симуляции (`elder_titan`, `ancient_apparition`, `enigma`, `razor`) | `L2_BOSS_RUNTIME_*` | **FAIL** (все 5 боссов = 0 частиц) | **AA/Jakiro/Razor: PASS**; **ET (12) / Enigma (2): FAIL** из-за двойного release частиц |
| 6 | Двойное уничтожение отслеживаемых частиц (`:trackParticle` + `DestroyParticle` без untrack) | `L1_PARTICLE_DOUBLE_RELEASE` + `L2_BOSS_RUNTIME_*` | **FAIL** (5 файлов в L1) | **FAIL** (5 файлов в L1 + 12 событий у ET и 2 у Enigma в L2!) |
| 7 | **Io `wc_link`** объявлен `DOTA_ABILITY_BEHAVIOR_PASSIVE` с `ManaCost=15`, `Cooldown=0.4` | `L1_KV_PASSIVE_ACTIVE_CONFLICT` | **FAIL** (`npc_abilities_custom.txt:268`) | **FAIL** (открыт) |
| 8 | **Lich** опечатка `"modifier_wc_embrace"` вместо `"modifier_wc_frozen"` | `L2_MODIFIER_LINK_INTEGRITY` | *(скрыто крашем `Activate()`)* | **FAIL** (`modifier_wc_embrace` в `winter/companions.lua`, 0 ложных срабатываний!) |
| 9 | **Elder Titan** `collapseTile` внутри `castEarthSplitter` (нарушение решения автора) | `L1_AUTHOR_RULING_ET` | **FAIL** (`winter/bosses/elder_titan.lua`) | **FAIL** (открыт) |
| 10 | Непрекешированные `chasmFx` (ET) и `chainFx` (Razor); неиспользуемые `chainFx` и `latchFx` | `L1_PRECACHE_ASSET`, `L1_UNUSED_ASSET_FX` | **FAIL** (оба пойманы) | **FAIL** (открыты) |
| 11 | Боевые `DebugDraw*` телеграфы у **Ogre Duo** | `L1_COMBAT_DEBUGDRAW` | **FAIL** (`ogre_duo.lua:222`) | **FAIL** (открыт) |
| 12 | Мёртвые поля `rollBonusDmg` (Earth Spirit) и `hookParallelOffset` (Pudge Junior) | `L1_DEAD_SYMBOL` | **FAIL** (оба пойманы) | **FAIL** (открыты) |
| 13 | Неизолированные опциональные `*_test_tools` в `Activate()` без `pcall` (риск блокировки старта) | `L1_BOOT_UNISOLATED_OPTIONAL` | **FAIL** (`addon_game_mode.lua:266-267`) | **FAIL** (`addon_game_mode.lua:285-286`) |
| 14 | Ближнебойный `ghost` (145u) отнесён `HordeAI.inferRole` к `ranged` | `L2_HORDE_GHOST_ROLE` | **FAIL** | **FAIL** (открыт) |
| 15 | Оба дуэлянта в `duels.lua` остаются в команде `DOTA_TEAM_GOODGUYS` (2) | `L2_DUELS_HOSTILITY` | **FAIL** | **FAIL** (открыт) |
| 16 | 0 настоящих Motion Controllers и 5 Hz основной цикл `tick()` (`return 0.2`) | `L1_NO_MOTION_CONTROLLERS`, `L1_TICK_RATE_5HZ` | **WARN** (оба пойманы) | **WARN** (открыты) |

---

## 4. Вывод по качеству валидаторов
- На старой версии `ea64a2a` валидаторы уверенно ловят **32 реальных провала (`20 L1 + 12 L2`)** и немедленно возвращают ненулевой код выхода (`EXIT_CODE=1`).
- На актуальной ветке `integration/r7-local` (`bf88e84`) валидаторы фиксируют реальный прогресс Codex (`32 → 21 FAIL`) и **без единого ложного срабатывания** удерживают в красном списке оставшиеся открытые дефекты до их фактического исправления в следующих вертикальных срезах.
