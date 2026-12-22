# Обычное столкновение №8 — Механическая мастерская (§2.3.8)

Реализация механического столкновения и серверной части универсального тестового полигона на ветке `feat/encounter-mechanical` (база `feat/encounter-infrastructure` + фикс `48c8704` / `fcb4294` + Skills `chore/agent-skills`).

---

## 1. Реализованные файлы

| Файл | Назначение |
|---|---|
| `scripts/npc/npc_units_custom.txt` | `npc_winter_gaoler` (уменьшенная модель Galvanite Gaoler, scale `0.72`), `npc_winter_clockwerk`, `npc_winter_tinker` (без автоатак), `npc_winter_cog_proj`, `npc_winter_missile_proj`. |
| `resource/addon_russian.txt` | Локализация 5 юнитов столкновения и 2 модификаторов правил тестирования. |
| `scripts/vscripts/winter/encounters/mechanical_cfg.lua` | Все предварительные (`П/В`) параметры, нерешённые вопросы и таблица ресурсов. |
| `scripts/vscripts/winter/encounters/mechanical_modifiers.lua` + `wc_mechanical.lua` | Связанный модификатор `modifier_wc_mech_projectile` (`INVULNERABLE`, `NO_HEALTH_BAR`, `UNSELECTABLE`, `NO_UNIT_COLLISION`) для когов и ракет. |
| `scripts/vscripts/winter/encounters/mechanical.lua` | Логика столкновения `mechanical`, цикл Tinker (`Ког → Rearm → Ракета → Rearm`), прямолинейный полёт + 2 с удержание кога, дискретное лечение Clockwerk, прямолинейная ракета без самонаведения, регистрация в `WinterTestTools`. |
| `scripts/vscripts/winter/encounters/check_mechanical.lua` | Изолированный самотест §2.3.8 (запускается через `pcall` при `Activate()`). |
| `scripts/vscripts/winter/test_tools.lua` + `test_tools_modifiers.lua` + `wc_test_tools.lua` + `check_test_tools.lua` | Универсальный серверный реестр тестовых инструментов (6 разделов) и единый исполнитель для Panorama и `-wc`. |
| `docs/DEV_PANEL_CONTRACT.md` | Контракт обмена данными `wc_dev_request_state` / `wc_dev_action` / `wc_dev_state` для интеграции с Panorama локального Codex. |

---

## 2. Используемые оригинальные ресурсы Dota 2 и статус проверки

| Тип | Путь ресурса | Назначение | Статус проверки |
|---|---|---|---|
| Модель | `models/creeps/darkreef/gaoler/darkreef_gaoler.vmdl` | Galvanite Gaoler (`scale 0.72`) | Материалы подтверждены в `mats.txt`; наличие `.vmdl` и боевых анимаций (`ACT_DOTA_ATTACK`/`ACT_DOTA_RUN`) — **проверить в Dota 2** |
| Модель | `models/heroes/rattletrap/rattletrap.vmdl` | Clockwerk | Материалы подтверждены в `mats.txt`; проверить отображение в клиенте |
| Модель | `models/heroes/tinker/tinker.vmdl` | Tinker | Материалы подтверждены в `mats.txt`; проверить `ACT_DOTA_TINKER_REARM1` в клиенте |
| Модель | `models/heroes/rattletrap/rattletrap_cog.vmdl` | Летающий/стоячий ког | Материалы подтверждены в `mats.txt`; проверить ориентацию/высоту в клиенте |
| Модель | `models/heroes/gyro/gyro_missile.vmdl` | Прямолинейная ракета | Материалы подтверждены в `mats.txt`; проверить ориентацию/высоту в клиенте |
| Частицы | `rattletrap_cog_ambient.vpcf`, `rattletrap_cog_attack.vpcf`, `generic_lifesteal.vpcf`, `tinker_rearm.vpcf`, `gyro_guided_missile.vpcf`, `gyro_guided_missile_explosion.vpcf` | Эффекты кога, разряда, лечения, Rearm, полёта и взрыва ракеты | **Требуют проверки в Asset Browser / клиенте** (включая CP0/CP1 у `rattletrap_cog_attack.vpcf`) |
| Частица | `particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf` | Линейный телеграф перед пуском кога и ракеты | Уже используется в `pack_common.lua` |
| Звуки | `game_sounds_rattletrap.vsndevts`, `game_sounds_tinker.vsndevts`, `game_sounds_gyrocopter.vsndevts` (`Hero_Rattletrap.Power_Cogs`, `Hero_Rattletrap.Power_Cogs_Impact`, `Hero_Tinker.Rearm`, `Hero_Gyrocopter.HomingMissile.Enemy`, `Hero_Gyrocopter.HomingMissile.Destroy`) | Аудиосопровождение | **Требуют проверки в клиенте** |

---

## 3. Предварительные параметры (`П/В`) и нерешённые вопросы

Все числовые параметры в `mechanical_cfg.lua` и `npc_units_custom.txt` (кроме утверждённых `cog.dwellDuration = 2.0 с` и `AttackCapabilities = NO_ATTACK` у Tinker) являются **предварительными (`П/В`)**:
- **Нерешённые вопросы (вынесены отдельными параметрами):**
  1. Отталкивание Clockwerk при лечении — `C.cog.knockbackClockwerkOnHeal = false`.
  2. Выжигание маны когами — `C.cog.manaBurn = 0`.
  3. Прерывание Rearm контролем — `C.tinker.rearmInterruptibleByControl = true`.
  4. Частота выстрелов — `C.cog.windup = 0.65`, `C.rocket.windup = 0.65`, `C.tinker.rearmDuration = 3.0`, `C.tinker.postRearmGap = 0.65`.
  5. Количество противников — `C.encounter.maxTinkers = 4` (диапазон 4–5), `initialWaveCount = 8`, `reinforceBase = 4`, `reinforceInterval = 13`.
  6. Баланс урона и лечения — `cog.heroDamage = 135`, `cog.clockwerkHeal = 240`, `rocket.damage = 185`, `rocket.stunDuration = 1.6`, статы юнитов в `npc_units_custom.txt`.

---

## 4. Зарегистрированные тестовые действия (`WinterTestTools`)

- **Каталог юнитов (`units`):** `gaoler`, `clockwerk`, `tinker` (со способностями `cog`, `rocket`, `rearm`, `cycle_start`, `cycle_stop`), плюс существующие `wolf`, `alpha`, `vhoul`, `blood`, `ghost`, `wraith`, `prophet`.
- **Провайдер `mechanical` (`encounters`):** `mech.start`, `mech.stop`, `mech.restart`, `mech.spawn_gaoler`, `mech.spawn_clockwerk`, `mech.spawn_tinker`, `mech.cast_cog`, `mech.cast_rocket`, `mech.cast_rearm`, `mech.cycle_start`, `mech.cycle_stop`, `mech.toggle_ai`, `mech.heal_all`, `mech.clear_all`.
- **Общие 6 разделов панели:** `hero.*` (`select`, `reset`, `level_up`, `level_max`, `set_level`, `heal`, `half_hp`, `refresh_cd`, `gold`, `aghs`, `shard`, `gift_toggle`, `gifts_all`, `spawn_ally`, `spawn_enemy`, `spawn_dummy`), `encounter.*` (`select`, `start`, `stop`, `restart`, `next_wave`, `spawn_unit`, `cast_ability`, `toggle_ai`, `heal_foes`, `clear`), `boss.*` (`select`, `start`, `stop`, `restart`, `cast_pattern`, `repeat_attack`, `set_phase`, `heal`, `set_hp_pct`, `toggle_auto`), `unit.*` (`spawn`, `select`, `cast_ability`, `heal`, `remove`, `clear_all`), `rule.*` (`godmode`, `free_spells`, `set_hearts`, `toggle_enemy_ai`, `timescale`, `reset_defaults`), `debug.*` (`log_toggle`, `mark`, `snapshot`, `leaks`, `clear_arena`).

---

## 5. Проверка каждой механики локальным Codex в Dota 2

Запустить `dota_launch_custom_game winter_coop winter_coliseum` с `-condebug` и убедиться в консоли в наличии:
- `[WC] test tools registry self-test passed`
- `[WC] mechanical encounter self-test passed`

Далее проверить сценарии (через Panorama по `wc_dev_action` или резервный чат `-wc`):
1. **Galvanite Gaoler:** `-wc ai off` → `-wc dev mech.spawn_gaoler 2` → проверить модель `darkreef_gaoler.vmdl`, масштаб `0.72`, анимацию атаки/бега, отсутствие спецспособностей.
2. **Лечение Clockwerk когом (дискретный разряд):** `-wc ai off` → `-wc dev mech.spawn_clockwerk` → ударить Clockwerk (снизить HP) → `-wc dev mech.spawn_tinker` → `-wc dev mech.cast_cog` → ког летит прямо, даёт разовый разряд `rattletrap_cog_attack.vpcf`, лечит Clockwerk на `+240` HP один раз (не тикает как аура), затем стоит 2.0 с и исчезает.
3. **Попадание кога в героя:** встать перед Tinker → `-wc dev mech.cast_cog` → герой получает урон и плавное отталкивание без застревания в геометрии; при контакте со стоящим кого-м (в течение 2.0 с) разряд также срабатывает.
4. **Прямолинейная ракета без самонаведения:** `-wc dev mech.cast_rocket` → отойти в сторону после телеграфа → ракета летит строго по прямой и взрывается в конце дальности; повторно встать на траектории → взрыв, урон и оглушение `1.6 с`.
5. **Rearm и полный цикл Tinker:** `-wc dev mech.cast_rearm` (видимая анимация и звук 1 ур. без сброса КД) → `-wc dev mech.cycle_start` → наблюдать `Ког → Rearm → Ракета → Rearm → повтор` → `-wc dev mech.cycle_stop`.
6. **Полное столкновение и очистка:** `-wc ai on` → `-wc encounter mechanical` → проверить волны, появление капитана Tinker, лимит `<= 4` Tinker, затем `-wc dev mech.clear_all` и `-wc leaks` (`entities=0`, `particles=0`).

---

## 6. Матрица статуса проверок (`winter-coop-verify`)

| Проверка | Уровень | Статус | Примечание |
|---|---|---|---|
| Баланс блоков/скобок Lua (68 файлов `check-trace.cjs`) | `S` | OK | Эвристика PowerShell, не парсер `luac` |
| Разрешение `require`, связывание модификаторов (`modifier_wc_test_*`, `modifier_wc_mech_projectile`), баланс KV/локализации, `git diff --check` | `S` | OK | Выполнено локально на `RemoteWork` |
| Автономные тесты `check_test_tools.lua`, `check_mechanical.lua`, `check_encounters.lua` | `U` / `B` | Блокер среды | Нет Lua/Node на удалённой машине; запускаются в `Activate()` локально |
| Модели, анимации, частицы, звуки, физика отталкивания и игровой темп | `E` / `A` | Не проверено | Требуется локальный клиент Dota 2 / Codex / автор |
