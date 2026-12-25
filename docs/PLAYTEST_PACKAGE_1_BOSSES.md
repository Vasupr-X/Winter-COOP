# Playtest Package 1 — Восстановление качества боссов, гибридный процесс и безопасный установщик

**Ветка пакета:** `feat/pkg1-boss-quality-and-process`  
**База интеграции:** `origin/integration/r7-local` (`4d3aaa75ffc2ec6901f974fa3a665c11db846679`)  
**Статус независимого ревью (`wc-reviewer`):** **`APPROVE_FOR_PLAYTEST`** (итерация 2/2; в итерации 1 выявлены и полностью исправлены 5 блокеров — см. §2)  
**Исключения во избежание дублирования:** `elder_titan.lua` **не изменялся** (оставлен за текущим срезом Codex с Hammer); Eye of the Storm у Razor **отсутствует** (§2.4.7).

---

## 1. Четырёхуровневый статус верификации пакета

| Уровень | Статус | Фактический результат |
|---|---|---|
| **`L1_STATIC`** | **0 FAIL в файлах пакета** (`2 FAIL, 2 WARN, 8 PASS` по репо) | Все 132 Lua-файла, KV-контракты, `Precache`, `L1_PARTICLE_DOUBLE_RELEASE`, `L1_ENGINE_ANTIPATTERNS`, `L1_UNUSED_ASSET_FX`, `L1_BOOT_SAFETY` — **`PASS`**. Два оставшихся `FAIL` по репозиторию вне пакета (`hookParallelOffset` в `pudge_junior_ai.lua` и `collapseTile` в `elder_titan.lua`). |
| **`L2_MOCK_LUA`** | **`PASS` (22 PASS, 0 FAIL, 0 WARN)** | Пройдены все 17 базовых проверок + 5 новых постоянных регрессионных проверок пакета (`L2_BOSS_PKG1_*`) + `tests/boss_dispatch.lua` (`elder_titan 5, ancient_apparition 4, jakiro 8, enigma 5, razor 3`) + все самотесты `tools/install_local.ps1` (включая dry-run `-WhatIf` с 0 записями и откат пустой предсуществующей папки). |
| **`L3_ENGINE_TECH`** | **`PENDING` (единый пакет для Codex, §3)** | Требуется разовая проверка VPK-ресурсов/CP/attachment/звуков и безопасная установка. |
| **`L4_AUTHOR_PLAYTEST`** | **`PENDING` (только владелец, §4)** | Игровая приёмка в Dota 2 агентами не проводилась. |

---

## 2. Что вошло в пакет (и что поймал цикл независимого ревью)

1. **Гибридная автономная модель координации и безопасный локальный установщик:**
   - [AGENTS.md](file:///E:/Projects/tempdoner/AGENTS.md) (§4, правила 16–20) и [QUALITY_PROCESS.md](file:///E:/Projects/tempdoner/docs/QUALITY_PROCESS.md) (§5, §8–§9): `RemoteWork` — основной координатор (субагенты `wc-implementer` + независимый read-only `wc-reviewer`, `L1`/`L2`, цикл правок до 2–3 итераций); Codex привлекается **только 1 раз на готовый пакет** для `L3_ENGINE_TECH`; все `UNVERIFIED_VPK` вопросы сводятся в один пакет и сохраняются в `docs/technical-findings/`.
   - [tools/install_local.ps1](file:///E:/Projects/tempdoner/tools/install_local.ps1): PowerShell 5.1 (без прав администратора), автоопределение `dota 2 beta`, проверка наличия `game/`, обязательный бэкап с `backup_manifest.json` до копирования, пофайловая проверка `SHA-256` (`install_manifest.json`), чистый `-WhatIf` (0 записей на диск) и проверяемый `-Rollback <backupFolder>` (включая пустую предсуществующую папку).
2. **Ogre Duo (`ogre_duo.lua`, §2.4.1):**
   - Исправлена утечка `teleFx` и `ogre_leap` hazard при смерти/прерывании/очистке во время `leapWindup`, утечка `waveFx` во время `0.45s` Frost Push и idempotent-защита `runTimer`/`onCleanup` (0 утечек и 0 double-release).
3. **Treant (`treant.lua`, `treant_cfg.lua`, §2.4.2):**
   - Выровнены центр и радиус кольца Ambush с реальным хитбоксом (`320` вокруг залоченной позиции босса, было `176` на позиции цели).
   - Телеграфы лоз (`halfW = 70`, было `91`) отделены от `hz.particles` и мгновенно очищаются при активации лоз и при прерывании.
   - Убран таймер принудительного завершения Зачарованной фазы (`phaseMaxDuration = nil` по KB §2.4.2, строки 181/1718).
4. **Ancient Apparition (`ancient_apparition.lua`, `wc_bosses_extra.lua`, `pack_extra.lua`, §2.4.4):**
   - Добавлен модификатор `modifier_wc_aa_snowman_hits` (блокирует прямой урон, засчитывает ровно 1 удар за вражескую автоатаку — 6 атак до разрушения).
   - Снеговики периодически бросают видимые снежки (`snowballInterval = 2.4s` `[П]`), накладывающие Bone Chill.
   - `Mini Ice Blast` получил телеграф-кольцо и видимый летящий снаряд; `modifier_wc_bone_chill` получил периодический DoT без самостакивания; при смерти босса `cleanupSnowmen` сразу очищает вихри/частицы.
5. **Enigma (`enigma.lua`, `wc_bosses_extra.lua`, `pack_extra.lua`, §2.4.6):**
   - Добавлен видимый летящий снаряд `Malefice` (`maleficeProjFx`).
   - Для `Moving Black Hole` добавлен телеграф windup, модификатор удержания/оглушения `modifier_wc_enigma_blackhole_pull` и гарантированная остановка зацикленного звука `Hero_Enigma.Black_Hole` + снятие модификаторов на всех путях выхода (`endHole()`, смерть босса, `onCleanup`).
6. **Razor (`razor.lua`, `wc_bosses_extra.lua`, `pack_extra.lua`, §2.4.7, БЕЗ Eye of the Storm):**
   - Видимые зоны 8 генераторов (`generatorZoneRadius = 480` `[П]`), освобождаемые сразу при уничтожении генератора.
   - `Static Link` применяется только свободным живым генератором на героя **внутри его зоны** (`canExecute` + `findValidLinkPair`, без мгновенного обрыва в центре арены и без двойного каста), делает генератор неуязвимым к атакам (`modifier_wc_razor_gen_channeling`), передаёт стаки урона Razor и гарантированно останавливает звук `Ability.static.start` на всех выходах.
   - Цепная атака переведена на нативный `MODIFIER_EVENT_ON_ATTACK_LANDED` (`modifier_wc_razor_chain_proc` на Razor, без глобального таймера по `targets[1]`), активирует сеть при попадании по герою в зоне генератора и бьёт от каждого живого генератора по героям в его зоне с уроном `D / N` (`N` = число живых генераторов) и видимым лучом + вспышкой.

*Что поймал и закрыл внутренний цикл ревью (без участия владельца и Codex):* мгновенный обрыв `Static Link` в центре арены, баг `targets[1]` в кооперативе у Razor, зависание вихрей AA при смерти босса, скрытый краш `OgreDuo.onStart` и «пустые» тесты в `smoke_mock_dota.lua`, а также баг отката пустой папки и probe-файл при `-WhatIf` в `install_local.ps1`.

---

## 3. Единый пакетный запрос для локального Codex (`L3_ENGINE_TECH`)

> **Инструкция для Codex:** выполнить за **один проход** перед передачей пакета владельцу. **Dota 2 для игровой приёмки НЕ запускать.** Все подтверждённые факты по ассетам, CP, attachment и звукам обязательно записать в `docs/technical-findings/` (например, `docs/technical-findings/BOSS_ASSETS_VPK_VERIFIED.md`), чтобы не перепроверять их повторно.

### 3.1. Проверка существования ассетов в VPK (повышенный риск выделен)
1. **[ВЫСОКИЙ РИСК]** `particles/units/heroes/hero_enigma/enigma_base_attack_eidolon.vpcf` (`enigma.lua:35`) — проверить наличие в актуальном VPK (в `npc_units_custom.txt:1144` используется `enigma_base_attack.vpcf`).
2. **[ИСПРАВЛЕНО ПО L3 ПАТЧА 7052]** `particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_vortex.vpcf` отсутствовал в локальном `pak01_dir.vpk` (патч 7052, приватный экспорт `vpk_paths.txt` вне git); в `ancient_apparition.lua:37` и `filter_manifest.json` заменён на подтверждённый путь `particles/units/heroes/hero_ancient_apparition/ancient_ice_vortex.vpcf`. Семантика `CP5 = Vector(300, 0, 0)` остаётся на проверке после повторного экспорта `vpcf_raw_meta.json`.
3. Проверить наличие в VPK:
   - `particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf`
   - `particles/units/heroes/hero_ancient_apparition/ancient_apparition_base_attack.vpcf`, `ancient_apparition_ice_blast_explode.vpcf`
   - `particles/units/heroes/hero_enigma/enigma_midnight_pulse.vpcf`, `enigma_blackhole.vpcf`
   - `particles/units/heroes/hero_razor/razor_plasmafield.vpcf`, `razor_static_link.vpcf`, `razor_base_attack_impact.vpcf`
   - `models/props_frostivus/frostivus_snowman.vmdl`
   - Ассеты Ogre Duo / Treant из `ogre_duo_cfg.lua` и `treant_cfg.lua` (`ogre_magi_frost_armor.vpcf`, `wisp_tether.vpcf`, `primal_beast_rock_throw.vpcf`, `treant_bramble_root.vpcf`, `treant_livingarmor.vpcf`, `treant_naturesguise_cast.vpcf`).

### 3.2. Схемы Control Points (VPCF / Asset Browser)
1. `darkmoon_generic_aoe.vpcf`: уточнить точную схему `CP1` (`Vector(r, 1, 1)` в AA/Enigma/Razor vs `Vector(r, r, r)` в Ogre/Treant) и нужен ли дополнительный CP для цвета/длительности.
2. `ancient_apparition_base_attack.vpcf` и выбранный `.vpcf` снаряда Malefice: проверить, корректно ли работает ручное обновление `CP0=cur, CP1=dst, CP2=Vector(speed,0,0), CP3=cur` на 20 Hz или требуется нативный `TrackingProjectile`.
3. `enigma_blackhole.vpcf`: подтвердить, двигается ли воронка при обновлении `CP0` на 10 Hz и какой CP задаёт радиус (`420`).
4. `ancient_apparition_ice_vortex.vpcf` (или `ancient_ice_vortex.vpcf`): подтвердить `CP5 = Vector(300, 0, 0)`.
5. `razor_plasmafield.vpcf`: подтвердить `CP1 = Vector(radius, radius, 1)` против `plasmaRadius = 680` / `plasmaGenRadius = 360`.
6. `razor_static_link.vpcf`: подтвердить рендер луча по `CP0`/`CP1` между генератором и героем (и при `0.35s` импульсе цепной атаки).

### 3.3. Attachment-точки моделей, зацикленные звуки и жесты
1. **Attachments:** проверить `attach_hitloc` у `models/props_structures/radiant_tower001.vmdl` (`npc_winter_razor_generator`) и `attach_static` у `models/heroes/razor/razor.vmdl`.
2. **Looping sounds (`.vsndevts`):** проверить `Hero_Enigma.Black_Hole`, `Ability.static.start` (есть ли отдельный `Ability.static.loop` и останавливает ли `StopSoundOn` зацикливание на юните-генераторе), `Hero_Pugna.LifeDrain.Loop`.
3. **Gestures / Activities:** проверить `ACT_DOTA_FLAIL` в `modifier_wc_enigma_blackhole_pull` и `ACT_DOTA_ATTACK` на моделях Razor / Treant.

### 3.4. Безопасная локальная установка (и проверка скрипта на реальной папке Dota 2)
```powershell
# 1. Предпросмотр без изменений (0 записей на диск)
powershell -ExecutionPolicy Bypass -File tools/install_local.ps1 -WhatIf

# 2. Установка с автоматическим бэкапом и обязательной проверкой SHA-256
powershell -ExecutionPolicy Bypass -File tools/install_local.ps1
```
*(Если потребуется откат: `powershell -ExecutionPolicy Bypass -File tools/install_local.ps1 -Rollback "<путь_к_папке_backup>"`.)*

---

## 4. Короткая карточка игровой приёмки для владельца (`L4_AUTHOR_PLAYTEST`)

**Запуск после L3-подтверждения и установки:**
```
dota_launch_custom_game winter_coop winter_coliseum
```
Управление — через универсальную Dev Panel (раздел «Боссы») или чат `-wc boss <id>` / `-wc boss stop` / `-wc boss restart`.

| # | Босс | Что сделать (1–2 действия) | Что должно наблюдаться | Отрицательная / регрессионная проверка |
|---|---|---|---|---|
| 1 | **Ogre Duo** (`ogre_duo`) | Дождаться каста `leap_rocks` (прыжок) и `frost_push`, убить Громилу или нажать `boss stop` прямо во время замаха (`leapWindup`). | Видны кольца/границы (без debug-линий); после прерывания или остановки **ни одно кольцо и волна не зависают** на арене. | Повторный `boss restart` не оставляет старых колец/щитов. |
| 2 | **Treant** (`treant`) | 1) Дождаться `Ambush` — сравнить визуальный круг с реальным корнем.<br>2) Дождаться `Enchanted Trees` — посмотреть на лозы и подождать >30с с живым деревом. | Круг `Ambush` совпадает с зоной попадания; телеграфы лоз исчезают в момент выхода самих лоз; фаза **не заканчивается по таймеру**, пока живо хоть 1 зачарованное дерево. | `boss stop` во время телеграфа лоз полностью очищает все кольца. |
| 3 | **Ancient Apparition** (`boss_ancient_apparition`) | 1) Ударить снеговика сильной атакой/спеллом, затем добить 6 автоатаками.<br>2) Посмотреть на снежки снеговика, летящий `Mini Ice Blast` и периодический урон `Bone Chill`. | Снеговик выдерживает ровно **6 автоатак** (спеллы/большой урон не ваншотают), кидает снежки, после смерти вихрь держится 2с; `Mini Ice Blast` летит с телеграфом; `Bone Chill` наносит небольшой DoT и не стакается сам от себя. | Убийство самого AA сразу очищает оставшиеся вихри снеговиков. |
| 4 | **Enigma** (`boss_enigma`) | Дождаться `Malefice` и `Moving Black Hole`, попасть внутрь дыры, затем прервать бой (`boss stop` или убить босса) прямо во время дыры. | Снаряд `Malefice` виден в полёте; `Black Hole` телеграфируется, притягивает и **удерживает/оглушает** внутри; при смерти/остановке **звук Black Hole мгновенно замолкает**, а стан сразу снимается. | Нет висящего гула Black Hole и лишних частиц после рестарта. |
| 5 | **Razor** (`boss_razor`) | 1) Постоять в центре арены (вне колец генераторов) под атаками Razor.<br>2) Зайти в кольцо генератора (и на стык 2 колец) под атаку Razor и `Static Link`.<br>3) Попробовать ударить генератор во время его `Static Link`. | Видны зоны 8 генераторов; в центре арены цепь **не срабатывает** и `Static Link` не кастуется впустую; в зоне генератора автоатака Razor запускает лучи от всех живых генераторов с уроном `D/N` (на стыке 2 зон — 2 удара); генератор во время `Static Link` неуязвим к автоатакам; при уничтожении генератора его кольцо исчезает, а урон `D/N` остальных растёт. | **Нет Eye of the Storm**; при смерти/рестарте звук `Static Link` мгновенно прекращается. |

### Открытые дизайнерские вопросы `[П]` на ваше усмотрение после теста
- **AA Mini Ice Blast (§2.4.4):** сейчас масштабирует *количество одновременных зарядов* (1→5 по HP босса), тогда как в KB описана *серия из 1→5 последовательных выстрелов* с ростом размера и урона — подтвердить, переводить ли в следующем срезе на серию 1→5.
- **AA Bone Chill (§2.4.4):** длительность стака сейчас `12.0s` `[П]` (в KB ориентир `1–2s` `[П]`) и DoT `3/стак` `[П]` — оценить комфортность в бою.
- **Razor:** радиус зоны генератора `480` `[П]` (лёгкое перекрытие соседних зон по периметру, центр безопасен) и нужно ли `ACT_DOTA_ATTACK` внутри `fireChainedAttack` поверх уже прошедшей автоатаки.
