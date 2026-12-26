# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Проверенный игровой коммит (`Playtest Package 7 — Forensic Recovery`, `reviewed_commit_sha`):** `d45ae2a2f8901edbe37ea3da04f5a568f9cae112` (tree `9fee89f7c610e872bc4cb6911aed72cff0eb76a3`).
  - Одобрен двумя независимыми read-only геймдизайн-ревьюерами (`wc-reviewer` Stream A + Stream B): **`APPROVE_FOR_PLAYTEST`** (0 `CRITICAL`, 0 `MAJOR` после исправления и перепроверки всех 10 выявленных в раунде 1 замечаний).
  - **Честная маркировка семейства ревью:** `review_family = SAME_FAMILY_FALLBACK` (сторонние модели Claude по-прежнему возвращают HTTP `429 RESOURCE_EXHAUSTED`).
  - **ВАЖНО (нужна ПОЛНАЯ перекомпиляция карты и Panorama!):** изменены входы компиляции (`winter_coliseum.vmap` перешёл на утверждённый профиль `inner_5280` `11×11×480 = 5280×5280`, обновлены `court.tga`, `winter_coliseum.tga` и `panorama/*/winter.{xml,css,js}`). **Не использовать `-ReuseManifest` от `enlarged_9000`!**
  - Отчёт ревью: [handoff/reviews/r7-pkg7-forensic-recovery.json](handoff/reviews/r7-pkg7-forensic-recovery.json) | [handoff/reviews/r7-pkg7-forensic-recovery.md](handoff/reviews/r7-pkg7-forensic-recovery.md)
  - Единый батчевый запрос для Codex: [handoff/requests/r7-pkg7-forensic-recovery.json](handoff/requests/r7-pkg7-forensic-recovery.json)
  - Внешние технические находки (Valve/ModDota/GitHub/CustomGames.ru): [docs/technical-findings/hero-polish-and-pudge-ai-findings.md](docs/technical-findings/hero-polish-and-pudge-ai-findings.md)

## Сводка верификации `d45ae2a` (строгое разделение 4 уровней)
- **`VMAP Geometry` (`tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_5280`):** **`PASS`** (`121` плита `480×480`, `±2640`, `±6144`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-6144, 6144, scale=12.0)`).
- **`L1_STATIC`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`, 204 Lua, 5 KV, `L1_MODIFIER_API_CONTRACT`: 124 модификатора / 246 записей).
- **`L2_MOCK_LUA`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 89 PASS`, 32/32 Client-VM модификатора, 226 действий `WinterTestTools`).
- **Дополнительные наборы:** `test_catalog_exporter.ps1` (`0 FAIL, 15 PASS`), `test_validators.ps1` (`0 FAIL, 14 PASS`), `test_installer.ps1` (`0 FAIL`).
- **`L3_ENGINE_TECH`:** `PENDING` (полная компиляция `inner_5280` + Panorama + атомарная установка + точечные проверки ниже).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (исключительно ручная игровая приёмка владельца; ни один визуальный/игровой дефект не объявляется закрытым до L4).

---

## Что исправлено в `d45ae2a` (относительно `af65ad1`)

1. **Арена `inner_5280` (`11×11×480 = 5280×5280`) и Elder Titan:**
   - Новый дефолтный профиль `inner_5280` (`121` плита `480×480`, чёткая квадратная граница `±2640`, постоянный обод `240u` с сохранением `aaa4666` и бездны, `±6144`, убран ложный внутренний восьмиугольник, внутренние пропы `hall.lua` вынесены за `±2640`, `detectFromMap()` проверяет `et_tile_5_5` первым).
   - Темп разрушения ET (`61/121` → Restorative Stomp): убрана `13с` блокировка `bossFree` во время полёта Earth Splitter, ускорен возврат духов (`1350`), `spiritCooldown = 9.0s`, 1-й каст рушит `8/121 = 6.6%` (без уничтожения всей арены), порог `61/121` достигается за `~80–87с` (проверено на 5 сидах `BossAI`).
   - **Earth Splitter:** нативные параметры Valve KV (`315u` радиус / `630` ширина, `2400` длина, `2.7182` задержка, разбиение `radial_fissure` на сегменты `<= 2400u`, `h:Interrupt()`, плавное стягивание `modifier_wc_et_splitter_pull` с защитой от падения `modifier_wc_et_fall`, `ReleaseParticleIndex` без обрыва взрыва).
2. **Treant Protector:** исправлены `isValid` для Lua-таблиц, `groundPos` с `z = 256`, фолбэк `CanFindPath`, отложенная привязка `pendingGridBind` без дублей и фантомных `entity=nil`, защита от самоудаления на 1-м кадре и добавлен профиль лабиринта `inner_5280` (`160` деревьев, поляна `500u`, коридоры, энты `treant_cis.vmdl`, зачарованные `frostivus_tree.vmdl`).
3. **Централизованный `addon_init.lua` + `winter/link_modifiers.lua` и Brewmaster `Thunder Clap`:**
   - Все 41 автономный Client-VM модификатор линкуются через `addon_init.lua` (Server + Client VM) и повторно в `Activate()`.
   - `modifier_wc_walrus_launch` переведён на `LUA_MODIFIER_MOTION_VERTICAL`, исправлено досрочное уничтожение `modifier_wc_walrus_kick`, обёрнут `o:OnSpellStart()` с явным фолбэком урона + `modifier_brewmaster_thunder_clap` + `Hero_Brewmaster.ThunderClap`, добавлены `tusk_walruspunch_tgt.vpcf` / `tusk_walruskick_tgt.vpcf` и диагностика.
4. **Drow Ranger:** кастомный `ability_lua` `wc_drow_slide_multishot` (`2.5с`, управление живым курсором через `pack.lua` `wc_cursor` без конфликта с Techies, скольжение в `-aimDir`, нативные `drow_multishot_proj_linear_proj.vpcf`, Frost Arrows, сохранено непрокание 500% Marksmanship); восстановлены полноценные нативные `tusk_ice_shards_{projectile,ground_burst,model,base,crystal}.vpcf` по всем 23 сегментам П-стены (удалён вредный лимит `<=16`).
5. **Lich:** полностью удалены верхние плашки `#VitalManaBar`/`#VitalManaCosts`; встроено изменение штатного `#health_mana` на месте (синяя полоса, скрытие маны, чистый откат) + динамическая стоимость от **MAX** жизненной маны прямо на `#Ability0..5 -> #ManaCost` (кэш панелей + `isPanelValid` + `abName` + защита `wc_exit`) + 60 FPS синяя надголовная шкала `#LichOverheadBar` (с `MODIFIER_STATE_NO_HEALTH_BAR`, защитой `lichHudGen` и поддержкой союзников); единый `ExecuteOrderFilter` (включая `VECTOR_TARGET_POSITION`, без блокировки автокаста/призывов); орбита переведена на композитный `lich_chain_frost.vpcf` + `lich_chain_frost_frostbound_marker.vpcf`.
6. **Bounty Hunter:** `bounty_hunter_suriken_toss.vpcf` (`bVisibleToEnemies=true`, `Z+80` на thinker-отскоке), чистый нативный `Track` (`track_shield` сверху + `PATTACH_POINT_FOLLOW` `track_trail`), 3 независимых модификатора ядов (`20% ATK/s` `OnIntervalThink` + `venomancer_poison_debuff.vpcf`; `-15% MS` & `-15 AS` + `lich_slowed_cold.vpcf`; `+10% dmg` + `bane_enfeeble.vpcf`, работают и на манекене `npc_wc_practice`), компактные 3 круглые сферы Invoker `36×36px` вместо 520px карточки.
7. **AA, Enigma, Комната духов, Io, Batrider:** удалён лишний трассер `ice_blast_initial` у AA; у Enigma `CreateModifierThinker` + ручной фолбэк движения + `CP0/1/2` Black Hole + единый `effectivePullRadius` 1:1 + слияние от `>=5` пар (`>=10` эйдолонов, `1.4с` ≈ `7с` непрерывного притяжения, без ре-слияния тира 2); плавная орбита `The Calling` (спавн на дуге, без телепортации) + `Spirit Siphon` с `PATTACH_POINT_FOLLOW` и `CP5`; сохранность голубого портала Io (`2.8с` бесшовное обновление без `CP1=110`); у Batrider убраны 7 водных пропов `puddles_goodside_00.vmdl` и спам `oilSpot`, снижена высота полёта до `420`, полные `batrider_flamebreak.vpcf` бомбы и положительный `CP1` маркера.
8. **Модели, экипировка, портреты и каталог:** нативный `Creature.AttachWearables` по образцу ET подключён всем 6 боссам/Старому Году (`elder_titan`, `old_year` King Kringle без дублирующих `prop_dynamic`, `treant`, `aa`, `jakiro`, `razor`); экипированы 6 модульных врагов (`clockwerk`, `tinker`, `ursa`, `hoodwink`, `meepo`, `tiny` + `tiny_tree`), зеркальные копии (`mirror_copies.lua`) и дуэли (`duels.lua`); `wardrobe.lua` переведён на `dota_item_wearable` (с защитой в `strip(h)`); расширен `filter_manifest.json` (`enemy_hero_refs`, `treant_cis.vmdl`, 75+ ассетов и 11 VPCF) + `export_dota2_catalog.ps1`.

---

## Точная последовательность действий для Codex (единый батч L3)

> **Повторное использование `-ReuseManifest` от `080b7db` ЗАПРЕЩЕНО:** изменены карта (`inner_5280`), текстуры `court.tga` / `winter_coliseum.tga` и Panorama `winter.{xml,css,js}`. Выполняется одна полная компиляция и установка.

1. **Подтянуть опубликованный `dev/r7-trunk`:**
   ```powershell
   git fetch origin dev/r7-trunk
   git checkout dev/r7-trunk
   git pull --ff-only origin dev/r7-trunk
   ```
2. **Выполнить полную локальную компиляцию (`inner_5280` + Panorama):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/build_local_artifacts.ps1 -ReqId r7-pkg7-forensic-recovery -GeometryProfile inner_5280 -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta"
   ```
3. **Выполнить полную атомарную установку через `process_handoff.ps1`:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -RequestFile handoff/requests/r7-pkg7-forensic-recovery.json -BuildManifest handoff/builds/r7-pkg7-forensic-recovery.build.json -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta"
   ```
4. **Опционально (в тот же заход, для будущего перевода 6 обычных модульных врагов на KV `AttachWearables` и снятия недостающих портретов):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_dota2_catalog.ps1 -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta" -OutDir local_vpk_cache/auto-7052
   ```
5. **Точечный L3-контроль `UNVERIFIED_L3` (см. §3 [handoff/reviews/r7-pkg7-forensic-recovery.md](handoff/reviews/r7-pkg7-forensic-recovery.md)):**
   - Проверить проходимость `GridNav` вдоль `±2640` / `±2672` после компиляции `inner_5280`.
   - Если владелец зафиксирует замечания по конкретным частицам или `#health_mana`/`#Ability0..5`/портретам в L4 — снять точные CP нужных `.vpcf_c` в Particle Editor или логи `[WC][Treant]` / `[WC][Brewmaster]` из `-condebug`.
