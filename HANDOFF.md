# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Текущий приоритет (решение владельца 26.12.2026):** **Package 7 и накопленный игровой контент на клиент НЕ устанавливать!**
  - Владелец утвердил: (1) официальный `Source2Viewer-CLI`, (2) официальный `Source2Viewer` GUI + малый практический пилот визуального предпросмотра (3–5 образцов, без преждевременной большой автоматизации), (3) изолированный Этап B (технические проверки портретов, экипировки, `F6` Panorama Debugger и нативных API без изменения основной установленной сборки и без игрового прохождения), (4) **Вариант A для Ogre Duo** (уже реализован ниже).
  - **Сначала** Codex передаёт по SSH уже собранные локальные материалы (`214/233` частиц, `255/255` моделей, `41/41` проблемных частиц, `128/128` моделей экипировки, `ItemDef`), затем дособирает только недостающую дельту и выполняет пилоты Этапов V и B по [docs/CODEX_LOCAL_DATA_COLLECTION_BRIEF.md](docs/CODEX_LOCAL_DATA_COLLECTION_BRIEF.md).
- **Последний проверенный коммит (`reviewed_commit_sha`):** включает Package 7 (`d45ae2a`) + Catalog v2.0.0 (`316eb09`) + Roster KB Parity (`4943d70`) + Ogre/Jakiro/Razor/Mirror Deep Polish (`714d852`, `5009f4d`, `552a16e`, `b2127d7`) + все 17 исправлений Red-Team (`d7200ad`, оба потока `APPROVE`) + **реальные фиксы `resourceinfo.exe` по `L3-0086646.md` и Вариант A для Ogre Duo** (текущий коммит).

---

## Сводка верификации (строгое разделение 4 уровней)

- **`VMAP Geometry` (`tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_5280`):** **`PASS`** (`121` плита `480×480`, `±2640`, `±6144`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-6144, 6144, scale=12.0)`).
- **`L1_STATIC`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; `L1_MODIFIER_API_CONTRACT`: `205` Lua / `130` модификаторов / `253` записи).
- **`L2_MOCK_LUA`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 90 PASS`, `33/33` Client-VM модификаторов, `236` действий `WinterTestTools`).
- **Дополнительные наборы:**
  - `tools/check_ogre_polish.lua`: **`8 PASS, 0 FAIL`** (включая Вариант A Ogre Duo!)
  - `winter/check_pkg61_boss_cc_immunity.lua`: **`PASS`** (включая проверку нераспространения на остальные 6 рейдовых боссов!)
  - `tools/check_jakiro_razor_polish.lua`: **`10 PASS, 0 FAIL`**
  - `tools/check_mirror_copies_polish.lua`: **`16 PASS, 0 FAIL`**
  - `tools/test_catalog_exporter.ps1`: **`27 PASS, 0 FAIL`** (включая реальные форматы `L3-0086646.md`: `--- vsndevts block DATA (2229 bytes) ---` и склейку `ASEQ`+`ANIM`/`AGRP` `m_nFrames`)
  - `tools/test_validators.ps1`: **`14 PASS, 0 FAIL`**
  - `tools/test_installer.ps1`: **`39 PASS, 0 FAIL`**
- **`L3_ENGINE_TECH`:** **`PENDING`** (следующий шаг — передача уже собранных данных Codex + дельта-экспорт `auto-7052-v2` + пилот визуального предпросмотра V + изолированный Этап B по [docs/CODEX_LOCAL_DATA_COLLECTION_BRIEF.md](docs/CODEX_LOCAL_DATA_COLLECTION_BRIEF.md); установка Package 7 на паузе).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING`** (исключительно ручная игровая приёмка владельца).

---

## Последние добавления поверх `d7200ad`

1. **Исправлены оба реальных бага `resourceinfo.exe -all` из `C:\Users\RemoteWork\WinterCoop-Inbox-7052-0086646\L3-0086646.md`:**
   - [tools/export_dota2_catalog.ps1](tools/export_dota2_catalog.ps1): `Split-ResourceInfoBlocks` теперь распознаёт типизированные заголовки Valve (`--- vsndevts block DATA (2229 bytes) ---`, `--- vmdl block ASEQ/ANIM (...) ---`, `--- vpcf block DATA (...) ---`) и закрывает блок на неизвестных типах (`STAT`, `MVTX`) — устраняет причину `0/41` звуковых банков.
   - `Parse-VmdlText` связывает блоки `ASEQ` (`m_localS1SeqDescArray`) с `ANIM`/`AGRP` (`m_animArray`/`m_animDescArray` + `m_localAnimArray` + `@`-префикс), восстанавливая `frame_count`, `fps`, `duration_s` и `events`.
   - Покрыто регрессиями `T17`, `T18`, `T18b` в [tools/test_catalog_exporter.ps1](tools/test_catalog_exporter.ps1) (`27/27 PASS`).
2. **Реализовано утверждённое решение владельца №4 — Вариант A для Ogre Duo:**
   - [winter/boss_immunity.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/boss_immunity.lua): добавлен классификатор `BossImmunity.classifyInterruptCC(modName)` (`"stun"` / `"hex"` / `"silence"`; возвращает `nil` для root/disarm/slow/не-CC) и opt-in коллбэк `parent.wcOnBlockedInterruptCC` в `filterModifierGained` (Layer 1) и `sweepHostileCC` (Layer 2). Фильтр **всегда возвращает `false`** — босс сохраняет полный иммунитет к контролю и не получает стан/хекс/сайленс.
   - [winter/bosses/ogre_duo.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/ogre_duo.lua): opt-in хук подключается **строго** на `ogre_brute` (только `four_fissures`, только `stun`/`hex`) и `ogre_frostmage` (только `heal_beam` в фазе подготовки и канала, `stun`/`hex`/`silence`) и снимается в `onCleanup`. Не прерывает `smash`, `leap_rocks`, `frost_push`, `frost_shield` и **не распространяется** ни на одного другого босса (подтверждено статической и поведенческой проверкой в `check_pkg61_boss_cc_immunity.lua` и `check_ogre_polish.lua`).
3. **Распакован и проанализирован ранний архив `WinterCoop-Inbox-7052-0086646`** (`local_vpk_cache/auto-7052-0086646/`, gitignored): подтверждены кости `pudge_cute` (`attach_weapon_chain_rt`), `jakiro` (`attach_attack1/2`), `radiant_tower001` (`attach_hitloc`), `ogre_med/lrg` (только `attach_hitloc`), а также делегирование CP у родительских частиц в дочерние `.vpcf` (`arc_warden_magnetic.vpcf`).

---

## Предыдущий пакет (установочный манифест Package 7 на паузе)

- Манифест `r7-pkg7-forensic-recovery` ([handoff/requests/r7-pkg7-forensic-recovery.json](handoff/requests/r7-pkg7-forensic-recovery.json)) **поставлен на паузу** по решению владельца до передачи/изучения данных Codex и калибровки реализаций по фактам патча `7052`.
