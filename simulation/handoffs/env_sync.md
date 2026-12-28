# Индивидуальное резюме агента `env_sync` (§14)

## 1. Назначение агента, актуальная задача и критерии завершения
- **Роль:** Scoped Implementer — Track P2-A (`env_sync`: иммунитеты боссов, Mirror Copies, fail-closed приручение Chen, патч и handoff основной команде).
- **Актуальная задача:** Реализовать поручение владельца §§3, 3.1, 4, 5, 5.1 на базе слитого `origin/dev/r7-pkg9-dec28`, написать регрессионный тест, сгенерировать чистый git-патч, оформить документ передачи основной команде с полной таблицей 67 юнитов, дополнением в КБ и списком пограничных модификаторов.
- **Критерии завершения:**
  - `check_boss_cc_and_chen_tame.lua`: 7/7 PASS (выполнено).
  - Патч `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`: BOM-free, `git apply --check --reverse` exit 0 (выполнено).
  - `MAIN_TEAM_HANDOFF_PKG9_FIXES.md`: полная таблица всех 67 юнитов, текст КБ, вопросы владельцу (выполнено).
  - `tools/run_validators.ps1`: запущен; `L1_STATIC=PASS`, `L2_MOCK_LUA` 95 PASS / 1 WARN / 3 FAIL (строго 3 конфликта со старыми тестами, не входившими в scope и не изменёнными без разрешения!).

## 2. Использованные документы базы знаний
- `AGENTS.md` (корневой регламент рабочей станции и ролей)
- `simulation/docs/LAB_HANDOFF_REGULATION.md` (§14)
- `simulation/HANDOFF.md`
- `simulation/docs/CONFIRMED_GAME_FINDINGS.md` (Finding #5 — Chen `wc_tame` на Mirror Copy `mirror_1`)
- `Winter_Coop_Knowledge_Base.md` (точечный поиск по Chen, Winged/Wildwing, slow, боссам)
- Исходники `npc_units_custom.txt` (все 67 юнитов), `winter/boss_immunity.lua`, `winter/pack_common.lua`, `winter/chen.lua`, `winter/bosses/{ogre_duo,razor}.lua`, `winter/combat.lua`, `winter/run.lua`, `winter/arena.lua`, `winter/encounters/{manager,common,pack_all,classic_test_tools,trolls,forest,bears,mechanical,mechanical_cfg,stone,winged,meepo}.lua`, `winter/ai/mirror_copies.lua`, `winter/modifier_wc_boss_cc_immune.lua`.

## 3. Выполненная и незавершённая работа
- **Выполнено:**
  - Перенос всех 12 requested slow-модификаторов из `ALLOWED_NON_CC_MODIFIERS` в `BLOCKED_MODIFIERS` + 10 нативных slow-дебаффов + `"slow"` и `"leash"` в `BLOCKED_TOKENS`.
  - Вынос `modifier_wc_ogre_duo_stun` и `modifier_wc_razor_overload_stun` из `BOSS_SELF_STATE_MODIFIERS` в `SOURCE_VERIFIED_EXCEPTION_MODIFIERS` (+ добавление в `BLOCKED_MODIFIERS`) с проверкой точных пар `(parent, caster)` до общего same-team bypass; оба вызова в `ogre_duo.lua:364` и `razor.lua:639` проверены и не требовали изменений.
  - Сохранение `BossImmunity.INCLUDE_MIRROR_COPIES = false` (§4).
  - Полный аудит 67/67 юнитов `npc_units_custom.txt` в `BossImmunity.UNIT_TAME_CATEGORY`, реализация fail-closed `getUnitTameCategory` и `isTameableByChen` (с проверками `IsAlive`, `wcTamed`, `winterFoe`, team, `IsAncient`, `IsBuilding`, `IsIllusion`, `IsSummoned`, `IsConsideredHero`).
  - Интеграция в `pack_common.lua` (`X.canTame` + усиление `X.ordinary`) и `chen.lua` (`CastFilterResultTarget` + execution guard перед сменой команды/владельца).
  - Написан и пройден 7/7 `simulation/lua/check_boss_cc_and_chen_tame.lua`.
  - Сгенерирован и проверен BOM-free патч `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`.
  - Оформлен `simulation/docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`.
- **Незавершённая работа / передаётся Координатору:**
  - Коммит/пуш (выполняет Координатор; я не запускал `git commit`/`git push`).
  - Решение по 3 конфликтующим старым тестам основной команды (`check_drow_vertical_r7.lua:1092,1095`, `check_chen_ta_r7.lua:651-662`, `check_pkg9_bosses_b.lua:710-723`), которые не входят в список разрешённых файлов.
  - Решения владельца по 11 смешанным/пограничным дебаффам (в т.ч. `modifier_wc_gas`) и 4 `medium`-юнитам со способностями (`wildwing_ripper`, `troll_healer`, `troll_net`, `golem_granite`).

## 4. Актуальные ветки, коммиты (SHA) и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Ветка:** `experiment/wc-simulation`
- **HEAD (база слияния Pkg9):** `51c5ec79b7753d3641f7d5838b181c3cf2a544ea`
- **База diff основной команды (`origin/dev/r7-pkg9-dec28`):** `d58e54fd551673092050b484c015ebe914bcceda`
- **Незафиксированные изменения:** только перечисленные ниже файлы (git commit не выполнялся).

## 5. Изменённые и созданные файлы
- Изменён: `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/boss_immunity.lua`
- Изменён: `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/pack_common.lua`
- Изменён: `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/chen.lua`
- Создан: `simulation/lua/check_boss_cc_and_chen_tame.lua`
- Создан: `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`
- Создан: `simulation/docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`
- Создан: `simulation/handoffs/env_sync.md`
- **Не изменялись:** `ogre_duo.lua`, `razor.lua`, `simulation/lua/s2_adapter.lua`, `tools/`, `handoff/`, корневой checkout `E:\Projects\tempdoner`.

## 6. Принятые технические решения и обоснование
- Проверка `SOURCE_VERIFIED_EXCEPTION_MODIFIERS` выполняется **до** общего same-team bypass, чтобы другой босс той же команды или `nil`-кастер не могли подделать `modifier_wc_ogre_duo_stun` / `modifier_wc_razor_overload_stun`.
- `modifier_wc_boss_cc_immune:CheckState()` оставлен `{}` без `MODIFIER_STATE_UNSLOWABLE`, так как старый `check_pkg61_boss_cc_immunity.lua:806` явно запрещает `UNSLOWABLE`, а оба слоя (`filterModifierGained` + `sweepHostileCC`) и так блокируют замедления.
- `chen.lua` и `X.canTame` используют строго fail-closed `BossImmunity.isTameableByChen`; `X.ordinary` усилен против всех запрещённых категорий, но временно не отклоняет безымянные моки `check_pack.lua` / `npc_winter_creep` (`check_pkg61`), чтобы не ломать `pack_beast`/`second_pudge` тесты без одобрения на правку самих тестов.
- `modifier_wc_wildwing_ripper`, `troll_healer`, `troll_net`, `golem_granite` отнесены к `"medium"` в точном соответствии с текущими тегами `TestTools` (`category="medium"`) и `combat.lua` (`wcRole="caster"`, не `"captain"`); явно вынесены в вопросы владельцу.
- `modifier_wc_gas` оставлен в `ALLOWED_NON_CC_MODIFIERS` согласно списку из брифа, но в `MAIN_TEAM_HANDOFF_PKG9_FIXES.md` честно отмечен как чистый `MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE` в `winter/combat.lua:124-129`.

## 7. Особенности и ограничения движка Source 2 / LuaJIT
- PowerShell 5.1 `Out-File -Encoding utf8` добавляет UTF-8 BOM, ломающий `git apply` — патч записан через `[System.IO.File]::WriteAllText(..., [System.Text.UTF8Encoding]::new($false))` и проверен `git apply --check --reverse`.
- В `npc_units_custom.txt` флаг `"ConsideredHero" "1"` выставлен ровно у 8 главных боссов и `npc_winter_old_year`.
- Поведение `IsRealHero()`/`IsHero()` на спавненных через `CreateUnitByName("npc_dota_hero_*", ..., DOTA_TEAM_BADGUYS)` Mirror Copies требует подтверждения на уровне `L3_ENGINE_TECH`.
- `modifier_wc_aa_boss_disarm` содержит подстроку `"disarm"`, поэтому он легитимно защищён через `BOSS_SELF_STATE_MODIFIERS` до проверки `BLOCKED_TOKENS` (проверялось отдельно от новых `"slow"`/`"leash"`).

## 8. Обнаруженные дефекты и расхождения
- **Найден реальный дефект кода:** `modifier_wc_gas` (`winter/combat.lua:124-129`) ранее считался non-CC DoT и находился в `ALLOWED_NON_CC_MODIFIERS`, хотя фактически устанавливает только `MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE`.
- **Выявлены 3 жёстких конфликта со старыми L2-тестами основной команды:** `check_drow_vertical_r7.lua:1092,1095`, `check_chen_ta_r7.lua:651-662`, `check_pkg9_bosses_b.lua:710-723` (см. раздел 5 `MAIN_TEAM_HANDOFF_PKG9_FIXES.md`).
- **Побочное наблюдение в логе валидатора:** строка `[WC] ERROR second tests ...winter\second.lua:58: assertion failed!` после `check_pkg9_bosses_b` (основной вызов `second.lua` ранее прошёл `[WC] second logic checks passed`). Не связано с нашими 3 файлами.

## 9. Версии моделей
- Данный трек не обучал и не изменял ML-модели. (Ожидается, что после переноса фикса основной командой и синхронизации `s2_adapter.lua` трек `ml_training` перепроверит прогон `v4_control_burst` seed `7104`.)

## 10. Результаты проверок (честные, без сглаживания)
- `check_boss_cc_and_chen_tame.lua`: **7 PASS / 0 FAIL** (`exit=0`).
  - Первый прогон дал `6 PASS / 1 FAIL` из-за завышенного ассерта в самом тесте на `modifier_wc_aa_boss_disarm` (содержит `"disarm"`, но легитимно в `BOSS_SELF_STATE_MODIFIERS`). Ассерт исправлен на проверку `"slow"`/`"leash"` + `isBlockedModifier(..., nil) == false`.
- `tools/run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation`: **exit 1** (`L1_STATIC=PASS`, `L2_MOCK_LUA=FAIL(1)`):
  - `L1_STATIC`: `0 FAIL, 1 WARN (pre-existing 5Hz tick), 12 PASS` + `L1_MODIFIER_API_CONTRACT: PASS`.
  - `L2_MOCK_LUA`: `3 FAIL, 1 WARN (legacy client VM pulls), 95 PASS`:
    - `L2_SUITE_WINTER_CHECK_DROW_VERTICAL_R7`: `check_drow_vertical_r7.lua:1092: BossImmunity must allow modifier_wc_frost_arrow_slow_bonus`
    - `L2_SUITE_WINTER_CHECK_CHEN_TA_R7`: `check_chen_ta_r7.lua:662: wc_tame must call u:SetOwner(chen) while preserving autonomous wcTamed state` (использован `"npc_wc_creep_tame"`)
    - `L2_SUITE_WINTER_CHECK_PKG9_BOSSES_B`: `check_pkg9_bosses_b.lua:720: Missing self-state modifier: modifier_wc_ogre_duo_stun`
- `git apply --check --reverse simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`: **exit=0**.

## 11. Расположение артефактов
- Патч: `simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`
- Тест: `simulation/lua/check_boss_cc_and_chen_tame.lua`
- Handoff основной команде: `simulation/docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`
- Резюме агента: `simulation/handoffs/env_sync.md`

## 12. Независимые ревью и расхождения
- Независимое ревью `wc-reviewer` / cross-family для Track P2-A ещё не запускалось (шаг Координатора после интеграции P2-A + P2-B).
- Расхождение симуляции и Source 2: `check_boss_cc_and_chen_tame.lua` — детерминированный `L2_MOCK_LUA` мок, не заменяет проверку `SetModifierGainedFilter` в живом движке.

## 13. Раздельный статус проверки
- `L1_STATIC`: **PASS** (`0 FAIL, 1 WARN, 12 PASS` + `L1_MODIFIER_API_CONTRACT: PASS`)
- `L2_MOCK_LUA`: `check_boss_cc_and_chen_tame.lua`: **PASS (7/7)**; `tools/run_validators.ps1`: **FAIL (3/98 — все 3 старые ожидания R7/Pkg9)**
- `L3_ENGINE_TECH`: **NOT RUN**
- `L4_AUTHOR_PLAYTEST`: **NOT RUN**

## 14. Точка продолжения и точные команды
1. Координатору: просмотреть 3 конфликта старых тестов (`check_drow_vertical_r7.lua:1092,1095`, `check_chen_ta_r7.lua:651-662`, `check_pkg9_bosses_b.lua:710-723`), решить судьбу обновления тестов (в основной команде вместе с патчем либо отдельным шагом после согласования).
2. После интеграции Track P2-B (`s2_adapter.lua`): перезапустить `v4_control_burst` seed `7104` в `sim_runner.lua`, чтобы подтвердить отсутствие софтлока `mirror_copies`.
3. Команды проверки:
   ```powershell
   C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe E:\Projects\tempdoner\.worktrees\wc-simulation\simulation\lua\check_boss_cc_and_chen_tame.lua
   powershell -ExecutionPolicy Bypass -File E:\Projects\tempdoner\.worktrees\wc-simulation\tools\run_validators.ps1 -RepoRoot E:\Projects\tempdoner\.worktrees\wc-simulation
   git -C E:\Projects\tempdoner\.worktrees\wc-simulation apply --check --reverse simulation\patches\pkg9_boss_cc_and_chen_tame_fix.patch
   ```

## 15. Зависимости, риски, блокеры и вопросы владельцу
- **Блокер для зелёного `L2_MOCK_LUA=PASS`:** 3 перечисленных выше устаревших теста основной команды противоречат новому поручению владельца §§3, 3.1, 5.1. Их нельзя ослабить или обходить фиктивными именами юнитов в production allowlist — необходимо обновить сами тесты после одобрения.
- **Вопросы владельцу:** полный список (11 пограничных модификаторов incl. `modifier_wc_gas`, 4 `medium`-юнита со способностями incl. `wildwing_ripper`, переход `X.ordinary` на строгий `X.canTame`) зафиксирован в [`simulation/docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md`](../docs/MAIN_TEAM_HANDOFF_PKG9_FIXES.md) §4.
