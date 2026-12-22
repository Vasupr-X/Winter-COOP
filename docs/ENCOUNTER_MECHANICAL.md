# Обычное столкновение №8 — Механическая мастерская (§2.3.8)

Реализация механического столкновения и серверной интеграции с универсальной панелью разработчика на ветке `feat/encounter-mechanical` (база `feat/encounter-infrastructure` + фикс `48c8704` / `fcb4294` + Skills `chore/agent-skills`).

---

## 1. Реализованные файлы

| Файл | Назначение |
|---|---|
| `scripts/npc/npc_units_custom.txt` | `npc_winter_gaoler` (уменьшенная модель Galvanite Gaoler, scale `0.72`), `npc_winter_clockwerk`, `npc_winter_tinker` (без автоатак), `npc_winter_cog_proj`, `npc_winter_missile_proj`. |
| `resource/addon_russian.txt` | Локализация юнитов столкновения и модификаторов правил тестирования. |
| `scripts/vscripts/winter/encounters/mechanical_cfg.lua` | Все настраиваемые и предварительные (`П/В`) параметры, список нерешённых вопросов и таблица ресурсов. |
| `scripts/vscripts/winter/encounters/mechanical.lua` | Логика столкновения `mechanical`, цикл Tinker (`Ког → Rearm → Ракета → Rearm`), прямолинейный полёт и 2-секундное удержание кога, дискретное лечение Clockwerk разрядом, прямолинейная ракета без самонаведения, регистрация в `WinterTestTools`. |
| `scripts/vscripts/winter/encounters/check_mechanical.lua` | Изолированный самотест критериев §2.3.8 (запускается через `pcall` при `Activate()`). |
| `scripts/vscripts/winter/test_tools.lua` + `test_tools_modifiers.lua` + `wc_test_tools.lua` + `check_test_tools.lua` | Универсальный серверный реестр тестовых инструментов (6 разделов) и единый исполнитель для Panorama и `-wc`. |
| `docs/DEV_PANEL_CONTRACT.md` | Контракт обмена данными `wc_dev_action` / `wc_dev_request_state` / `wc_dev_state` для интеграции с Panorama локального Codex. |

---

## 2. Соответствие §2.3.8
- **Galvanite Gaoler (`npc_winter_gaoler`):** мелкий враг, уменьшенная модель `models/creeps/darkreef/gaoler/darkreef_gaoler.vmdl` (`scale 0.72`), только ближний бой, без специальных способностей.
- **Clockwerk (`npc_winter_clockwerk`):** средний враг, ближний бой, сам коги не запускает; при попадании в радиус срабатывания кога Tinker (`185`, `П/В`) получает дискретный электрический разряд, восстанавливающий HP (`240`, `П/В`) вместо урона (не постоянная аура).
- **Tinker (`npc_winter_tinker`):** редкий капитан (`perKindCap.tinker = 4`, `П/В` 4–5), без автоатак (`DOTA_UNIT_CAP_NO_ATTACK`). Строгий цикл: **Ког → Rearm (анимация/звук 1 ур., без сброса КД) → Ракета (прямая без самонаведения) → Rearm → повтор**. Ког летит по прямой, бьёт/отталкивает героев, лечит Clockwerk, и после остановки остаётся на месте ровно **2.0 с**, затем исчезает.
- **Стационарные пушки и неутверждённые способности не добавлялись.**

---

## 3. Нерешённые вопросы (вынесены в `mechanical_cfg.lua` как `П/В`)
1. **Отталкивание Clockwerk при лечении:** `C.cog.knockbackClockwerkOnHeal = false` (переключается одним флагом).
2. **Выжигание маны когами:** `C.cog.manaBurn = 0` (по умолчанию выключено, настраивается числом).
3. **Прерывание Rearm контролем:** `C.tinker.rearmInterruptibleByControl = true` (стан/хекс/сайленс).
4. **Частота выстрелов:** `C.cog.windup`, `C.rocket.windup`, `C.tinker.rearmDuration`, `C.tinker.postRearmGap`.
5. **Количество противников:** `C.encounter.maxTinkers` (`4`, в диапазоне `4–5`), `initialWaveCount`, `reinforceBase`, `reinforceInterval`.
6. **Баланс урона и лечения:** `C.cog.heroDamage`, `C.cog.clockwerkHeal`, `C.rocket.damage`, `C.rocket.stunDuration`, HP/урон в `npc_units_custom.txt`.

---

## 4. Ресурсы Source 2, требующие локальной проверки в клиенте Dota 2
- **Подтверждены по `mats.txt`:** материалы `darkreef_gaoler.vmat`, `rattletrap_color.vmat`, `tinker_body.vmat`, `missile_color.vmat`.
- **Проверить в локальном клиенте / Asset Browser:**
  - Наличие `.vmdl` и боевых анимаций (`ACT_DOTA_ATTACK`, `ACT_DOTA_RUN`) у `models/creeps/darkreef/gaoler/darkreef_gaoler.vmdl`.
  - Корректность `ACT_DOTA_TINKER_REARM1` и звука `Hero_Tinker.Rearm` на `npc_winter_tinker`.
  - Внешний вид и CP частиц: `rattletrap_cog_ambient.vpcf`, `rattletrap_cog_attack.vpcf`, `tinker_rearm.vpcf`, `gyro_guided_missile.vpcf`, `gyro_guided_missile_explosion.vpcf`.

---

## 5. Сценарии независимой проверки (без запуска полного столкновения)
Через панель (контракт `wc_dev_action`) или резервный чат `-wc`:
1. **Лечение Clockwerk когом:** `-wc ai off` → `-wc dev mech.spawn_clockwerk` → `-wc dev mech.spawn_tinker` → повредить Clockwerk → `-wc dev mech.cast_cog` → ког летит прямо, даёт видимый электрический разряд по Clockwerk и разово восстанавливает HP, затем стоит 2 с и исчезает.
2. **Попадание кога в героя:** встать перед Tinker → `-wc dev mech.cast_cog` → урон + плавное отталкивание героя (без застревания в стенах).
3. **Прямолинейная ракета:** `-wc dev mech.cast_rocket` → шагнуть в сторону → ракета продолжает лететь по фиксированной прямой без самонаведения; при попадании наносит урон и оглушает.
4. **Полный цикл Tinker и очистка:** `-wc dev mech.cycle_start` → наблюдать `Ког → Rearm → Ракета → Rearm` → `-wc dev mech.clear_all` → `-wc leaks` (`entities=0`, `particles=0`).
5. **Полноценное столкновение:** `-wc ai on` → `-wc encounter mechanical` → проверка волн, лимита Tinker (`<= 4`), остановки и перезапуска.
