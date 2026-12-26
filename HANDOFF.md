# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Текущий приоритет (решение владельца 26.12.2026):** **Package 7 и накопленный игровой контент пока НЕ устанавливать на клиент!** Сначала Codex выполняет **локальный сбор технических данных патча `7052`** по [docs/CODEX_LOCAL_DATA_COLLECTION_BRIEF.md](docs/CODEX_LOCAL_DATA_COLLECTION_BRIEF.md) (после подтверждения владельцем загрузки `Source2Viewer-CLI` и объёма Этапа B).
- **Последний проверенный коммит (`reviewed_commit_sha`, накопленно включает Package 7 `d45ae2a` + Catalog v2.0.0 + Roster KB Parity + Ogre/Jakiro/Razor/Mirror Copies Deep Polish + все 17 исправлений Red-Team):** `d7200ada4f0d12c0bcde0a675859da44bb3f07fd`
  - **Два независимых Red-Team ревью (`wc-reviewer` Stream 1 + Stream 2, Раунд 2):** **`APPROVE`** (0 `CRITICAL`, 0 `MAJOR` после исправления и перепроверки всех 17 выявленных в Раунде 1 замечаний; `review_family = SAME_FAMILY_FALLBACK` — сторонние модели Claude по-прежнему возвращают HTTP `429`).

---

## Сводка верификации `d7200ad` (строгое разделение 4 уровней)

- **`VMAP Geometry` (`tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_5280`):** **`PASS`** (`121` плита `480×480`, `±2640`, `±6144`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-6144, 6144, scale=12.0)`).
- **`L1_STATIC`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; `L1_MODIFIER_API_CONTRACT`: `205` Lua / `130` модификаторов / `253` записи).
- **`L2_MOCK_LUA`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 90 PASS`, `33/33` Client-VM модификаторов, `236` действий `WinterTestTools`).
- **Дополнительные наборы:**
  - `tools/check_ogre_polish.lua`: **`7 PASS, 0 FAIL`**
  - `tools/check_jakiro_razor_polish.lua`: **`10 PASS, 0 FAIL`**
  - `tools/check_mirror_copies_polish.lua`: **`16 PASS, 0 FAIL`**
  - `tools/test_catalog_exporter.ps1`: **`24 PASS, 0 FAIL`**
  - `tools/test_validators.ps1`: **`14 PASS, 0 FAIL`**
  - `tools/test_installer.ps1`: **`39 PASS, 0 FAIL`**
- **`L3_ENGINE_TECH`:** **`PENDING`** (следующий шаг — локальный сбор данных `auto-7052-v2` по `docs/CODEX_LOCAL_DATA_COLLECTION_BRIEF.md`; установка отложена по решению владельца).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING`** (исключительно ручная игровая приёмка владельца).

---

## Что добавлено сверх Package 7 (`d45ae2a..d7200ad`)

1. **Каталог ресурсов v2.0.0 и фикс сборки (`316eb09`, `d7200ad`):**
   - [tools/export_dota2_catalog.ps1](tools/export_dota2_catalog.ps1) обновлён до схемы `2.0.0`: быстрый однофайловый проход `Source2Viewer-CLI` (с жёстким отказом от бинарных sidecar и fallback на `--vpk_filepath`), глубокий разбор VPCF (`control_point_configs`, `control_point_bindings`, `emitters`, `lifetimes`, `children_detailed`, `renderers`, `emits_deferred_light`, `max_particles`), расширенный VMDL (`activities`, `materials`, `attachments_detailed`), новые санитизированные категории `arena_vmat_meta.json` и `panorama_hud_meta.json` (0 сырого XML/бинарников; санитайзер выполняется ДО записи `export_meta.json`).
   - [docs/reference/dota2/catalog/filter_manifest.json](docs/reference/dota2/catalog/filter_manifest.json) расширен до полного охвата проекта: `298` VPCF, `283` VMDL, `70` soundbanks, `25` VMAT арены, `10` Panorama HUD фильтров, `12` `enemy_hero_refs`.
   - Исправлен баг [tools/build_local_artifacts.ps1](tools/build_local_artifacts.ps1#L60): добавлен `"inner_5280"` в `[ValidateSet]`.
2. **Соответствие ростера БЗ, гардероб, Meepo и закрытие замечаний ревью (`4943d70`, `d7200ad`):**
   - Капитаны **Bloodseeker** (`npc_winter_blood`, `22806..22812` *Winter Lineage Primeval Predator*) и **Death Prophet** (`npc_winter_prophet`, `9657..9687` *Wail of the Winter Revenant*) переведены на утверждённые наборы по БЗ §2.3.1–2.3.2 через нативный KV `Creature.AttachWearables` без двойной геометрии; `npc_winter_tiny` сохранён каменным (БЗ §2.3.4); Ограм добавлен `SoundSet "n_creep_Melee"`.
   - В `wardrobe.lua` добавлен `W.setColor(h, r, g, b)` и защита `glow()` от удалённых сущностей; в `arena.lua` добавлена очистка `wcOutfit` трупов через `2.5с` после смерти; в `meepo.lua` одеты летящий `arcEnt` (с кэшем очистки `arcOutfit`) и 1-я стадия MegaMeepo (`SetOriginalModel` + `SetModel` + очистка в `onUnitDied`).
   - Закрыты все замечания: `duels.lua` читает `ArenaCfg.active().combat`, `second_drow.lua` бьёт `npc_wc_practice`, `hunter.lua` использует `"modifier_kill"` в `CreateModifierThinker` и точный 3-слотовый микс без инфляции стаков + симметричный `OnCreated`/`OnRefresh` в `modifier_wc_bh_poisons.lua`, `support.lua` читает `oldUnit:GetHealth()` ДО `X.remove(oldUnit)`.
3. **Глубокая доработка Ogre Duo (`714d852`, `d7200ad`):**
   - Новый Client-VM-безопасный `winter/bosses/modifier_wc_ogre_motion.lua` (`LUA_MODIFIER_MOTION_BOTH`) заменил сырой `50 Гц SetAbsOrigin` в Leap и Frost Push (без повторного `FindClearSpaceForUnit` в обход `isGridBlocked`).
   - `Frost Push`: бегущий фронт волны `1100 u/s` (`0.03с` шаг) вместо мгновенного удара на кадре 0 + проверка `isDebuffImmune` + 4-сторонний телеграф.
   - `Four Growing Fissures`: пошаговый рост сегментов без преждевременного полного `920u` разлома и без невидимого урона на заблокированных клетках `GridNav`.
   - `Heal Beam`: прерывается ударом Громилы с кадра 0 подготовки (`channeling = false`), парный `StopSoundOn`, прекеш `game_sounds_creeps.vsndevts`, переработанная эвристика щита без пинг-понга + летящий осколок передачи щита, синхронизация мили-удара Мага, `ogre.cancel_active` в тест-панели.
4. **Глубокая доработка Jakiro и Razor (`5009f4d`, `d7200ad`):**
   - **Jakiro (БЗ §2.4.5):** две независимые головы (`Liquid Fire` с `attach_attack1` и `Liquid Frost` с `attach_attack2`) прокладывают следы `Macropyre` / `Ice Path` по реальной траектории полёта снарядов; устранены баги **2× DPS** и **2× стана** на стыках; пошаговое снятие телеграфов; `0.8с` телеграф + `wcBusy` + re-entry guard + узкий конус `14°` у `Dual Breath`; видимая заморозка `maiden_frostbite.vpcf`; `pcall`-защита от зависания `wcBusy`; `BossPhase` + TestTools.
   - **Razor (БЗ §2.4.7):** настоящий расширяющийся (`0..1.1с`) и сужающийся (`1.1..2.2с`) `Plasma Field` с независимым учётом пересечений колец, замедлением и без шторма `hazard_updated`; визуальный купол `arc_warden_magnetic.vpcf` + циановый тинт защищённых генераторов; взрыв и золотой импульс перегрузки при смерти генератора (`N → N-1`); one-shot `Hero_Razor.Attack` на цепных ударах + единый таймер очистки лучей; `staticLinkBreakDist = zoneRadius() + 250`; TestTools (`razor_chain_attack`, `razor_kill_gen`).
5. **Глубокая доработка финальных Зеркальных Копий (`552a16e`, `b2127d7`, `d7200ad`):**
   - Убрана самоотмена кастов (`hasActiveAbility` + `commitUntil`, без жёсткого лока `IsAttacking`), разделены `isUnitSilenced` (способности) и `isUnitMuted` (предметы/Blink), добавлен `isUnitRooted`, гейт дальности `NO_TARGET`, разблокированы 15+ тактических предметов, помощь раненым союзным копиям, клэмп отступления по `inner_5280`, `peelRequestCooldown >= requestTTL`, `#aliveCopies >= 2` для `peel_request`.
   - Снапшот: все слоты способностей/талантов/innate/Shard/Scepter, строгая изоляция backpack в `6..8` (без промоции в `0..5`), neutral slot, снежинки и безопасные общие подарки; `1.0с` портал появления, диагональный спавн, одиночный звук, синий тинт на весь `wcOutfit`, очистка призывов, и 4 действия в `WinterTestTools` (`ai.mirror.spawn_ab_pair`, `clear_ab_pair`, `inspect`, `force_action`).
   - Все 26 новых Client-VM-безопасных модификаторов Ogre/Jakiro/Razor/AA/Enigma/ET добавлены в [winter/link_modifiers.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/link_modifiers.lua).

---

## Предыдущий пакет (установочный манифест Package 7 на паузе)

- Манифест `r7-pkg7-forensic-recovery` ([handoff/requests/r7-pkg7-forensic-recovery.json](handoff/requests/r7-pkg7-forensic-recovery.json)) **поставлен на паузу** до завершения локального сбора данных `auto-7052-v2` и точечной калибровки CP/HUD/портретов по реальным данным патча `7052`.
