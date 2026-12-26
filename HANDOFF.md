# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Статус установки (решение владельца 26.12.2026):** **Package 7 на клиент пока НЕ устанавливать** (установленная сборка владельца подтверждена Codex без изменений, 233/233 SHA-256).
- **Каталог патча `7052` получен и развёрнут локально** (gitignored `local_vpk_cache/auto-7052-v2/`):
  - `105 920` путей VPK, `283/283` VMDL (`5 006` секвенций, `4 920` `frame_count`, `4 919` `duration_s`, `1 348` с `events`), `294/298` VPCF + `particle-operator-index.json` (`3 988` операторов) + child-CP `offline.md`, `70/70` звуковых банков (`3 174` событий), `25/25` VMAT арены, `9/9` структурных HUD XML (`panorama_hud_meta.json`), `5 959` предметов, `74` портрета, 8 PNG-листов визуального пилота (`Source2Viewer-CLI 21.2.7894`).

---

## Сводка верификации (строгое разделение 4 уровней)

- **`L1_STATIC`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; `L1_MODIFIER_API_CONTRACT`: `205` Lua / `130` модификаторов / `253` записи).
- **`L2_MOCK_LUA`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 90 PASS`, `33/33` Client-VM модификаторов, `236` действий `WinterTestTools`).
- **Дополнительные наборы:**
  - `tools/check_ogre_polish.lua`: **`9 PASS, 0 FAIL`** (включая Вариант A Ogre Duo и калибровку `7052`!)
  - `tools/check_jakiro_razor_polish.lua`: **`10 PASS, 0 FAIL`**
  - `tools/test_installer.ps1`: **`40 PASS, 0 FAIL`** (включая новый тест `inner_5280_validate_set_and_default_profile`!)
  - `tools/test_catalog_exporter.ps1`: **`27 PASS, 0 FAIL`**
  - Повторный аудит всех звуковых строк Lua против `3 174` событий `soundevents_index.json`: **`0` несоответствий**.
- **Независимое Red-Team ревью (`wc-reviewer`, 2 потока, Round 2, `SAME_FAMILY_FALLBACK`):** оба потока выдали **`APPROVE`** (все 7 найденных в Round 1 `MAJOR` исправлены и перепроверены).
- **`L3_ENGINE_TECH`:** **`PARTIAL_OFFLINE_COMPLETE`** (офлайн-каталог `auto-7052-v2` + визуальный пилот 8 PNG завершены; живые движковые проверки Этапа B — F6 HUD, `dota_item_wearable` / портреты, CP спорных частиц и 36-проповый PNG-каталог Frostivus — запланированы следующим единым пакетом Codex).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING`** (исключительно ручная игровая приёмка владельца; ожидание графических схем владельца для раскладки карты и компоновки UI магазина).

---

## Что применено в этом батче (калибровка по фактам патча `7052`)

1. **Боссы и столкновения (`work/fix-bosses-7052` -> `305332c` + тесты):**
   - **Ogre Duo:** исправлен отсутствующий у `n_creep_ogre_lrg.vmdl` жест `ACT_DOTA_CAST_ABILITY_2` -> `ACT_DOTA_CAST_ABILITY_1`, скорости воспроизведения откалиброваны от реальных `duration_s` (`1.1s` маг, `2.4s`/`3.7s` брут), несуществующие `Hero_Lich.FrostArmor/FrostNova` заменены на нативные `n_creep_OgreMagi.FrostArmor` и `Ability.FrostNova`.
   - **Jakiro:** огненная голова переведена с ледяного `jakiro_base_attack.vpcf` на верифицированный `jakiro_base_attack_fire.vpcf`; исправлена инверсия CP1 на `jakiro_dual_breath_fire/ice` (передаётся вектор скорости под `C_INIT_VelocityFromCP`) и на `jakiro_liquid_ice_projectile_attack` (передаётся точка назначения под `C_OP_AttractToControlPoint`).
   - **Razor / AA / Enigma / Combat / Encounters:** `Hero_razor.Attack` (точный регистр) + привязка **CP1** на `razor_base_attack_impact.vpcf`; удалены мёртвые записи CP5 (`ancient_ice_vortex`) / CP2 (`snowball`, `ice_blast_final`) / CP1 (`enigma_gravity_effect*`); точный регистр `hero_bloodseeker.bloodRage/bloodRite/bloodRite.silence`; привязка **CP1** на `muerta_calling_trail.vpcf`; исправлен путь Tiny stage-0 (`models/heroes/tiny/tiny_01/tiny_01.vmdl`) и звуки `n_creep_golemRock.Death`, `n_creep_warpine.SeedShot.Cast`, `hero_Crystal.frostbite`.
2. **Герои и Panorama HUD (`work/fix-heroes-hud-7052` -> `3962fcd` + Red-Team фиксы):**
   - **Lich:** привязка **CP1/CP2** на `lich_chain_frost_frostbound_marker.vpcf`.
   - **Drow:** дедупликация `tusk_ice_shards_base.vpcf` (23 вместо 69 дублирующих FX) и `hero_Crystal.frostbite`.
   - **Batrider:** привязка **CP3/CP5** на `batrider_flamebreak_explosion.vpcf` (в обоих местах: `support.lua` и `modes.lua:168`), **CP3** на `batrider_stickynapalm_smoke.vpcf`, дедупликация тройной лужи (2 вместо 3 FX).
   - **Bounty Hunter:** привязка **CP3** на `bounty_hunter_suriken_impact.vpcf`; пустой `bounty_hunter_track_reward.vpcf` (`max_particles: 0`) заменён на `particles/generic_gameplay/lasthit_coins.vpcf` с привязкой **CP1**.
   - **Звуки:** `Hero_Juggernaut.BladeDance`, `Hero_Brewmaster.Barrel.Cast`, `Hero_Batrider.Flamebreak`, `Hero_SkeletonKing.Reincarnate`.
   - **Panorama HUD (`winter.js`):** динамический обход детей `#abilities` + скоуп `#AbilityButton -> #AbilityImage`, ES5-безопасные снимки стилей Лича **по ссылке на панель** (защита от коррупции при свопе слотов), фолбэк `#HealthProgress`, `" 0px"`, нативные `DOTAShowTextTooltip` в `#ShopPanel` (без переделки компоновки!).
3. **Модульные враги KV `AttachWearables` и установщик `inner_5280` (`work/fix-modular-build-7052` -> `d2e4dec` + Red-Team фикс):**
   - Добавлены 25 верифицированных в `items_subset.json` (`model_player ~= null`) KV `Creature.AttachWearables` для 6 модульных врагов (`npc_winter_clockwerk`, `npc_winter_tinker`, `npc_winter_ursa`, `npc_winter_hoodwink`, `npc_winter_meepo`, `npc_winter_tiny` — только `497` дерево) с защитой от двойного спавна в `arena.lua` и `meepo.lua` (`arcEnt`).
   - Исправлен блокер `Package7-L3.json`: `"inner_5280"` добавлен в `ValidateSet` `tools/install_local.ps1` и `tools/gen_handoff.ps1`, выставлен по умолчанию в `tools/build_local_artifacts.ps1` и покрыт тестом в `tools/test_installer.ps1` (`40/40 PASS`).
4. **Серверные функциональные баги магазина, снежинок и NPC (`work/fix-shop-functional-7052` -> `241e6ee` + Red-Team фиксы):**
   - `C1`: трекинг `entindex` + скоупированный `Snowflakes.reconcileInventory` (`allowCombine = true` только для `dota_item_combined` / авто-крафта в `economy.lua`, фильтр несокетируемых предметов, безопасная очистка проданных).
   - `C2`: `passive_amp` больше не умножает геройские снежинки.
   - `H2/H3`: проверка свободного слота (`0..14`) до списания золота; запрет дубликата Scepter (`HasScepter` + consumed) и скидка.
   - `H4/H8`: проверка и откат списания золота и `addToStash` в `useMasterService`, замена всех сокетов, сохранение `secondary`, лимит 1×/визит; выровнены сделки Мефистофеля и прогрессивная цена Тимбера (БЗ §15.5–15.6).
   - `H5/H6`: трансформация `playerStash` в `onGiftAcquired`, проверка `maxSockets` в `socketFromStash`, 14 реальных ключей `sf_<hero>_<n>` в `R7_EXCLUDED`.
   - `C5/H7/Rule 13`: полный `heroCtx`, `spendGoldSafe`, `tonumber(id)`, и изоляция `pcall` на всех слушателях и циклах магазина в `addon_game_mode.lua`.
5. **Два исследовательских каталога (черновики под графические схемы владельца — без самовольного утверждения раскладки/UI):**
   - [docs/MAP_DRESSING_VISUAL_CATALOG.md](docs/MAP_DRESSING_VISUAL_CATALOG.md)
   - [docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md](docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md)
