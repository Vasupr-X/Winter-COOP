# Winter Coop — Актуальная точка передачи (`dev/r7-trunk` & `dev/r7-pkg8`)

## Статус веток (27.12.2026)

- **`dev/r7-trunk` (ЗАМОРОЖЕНА для локальной установки Package 7 Codex):**
  - HEAD: `05a049a496121e74591aab890a3c8f8877753c14` (проверенный игровой коммит `eb875addf3b19d4045dbab855a7c749b50fcaaa1`, `reviewed_tree_sha = e086b5beb2bc5b59b4d12027bc0a4f92a60fd16b`).
  - Request: [handoff/requests/r7-pkg7-final.json](handoff/requests/r7-pkg7-final.json) | Review: [handoff/reviews/r7-pkg7-final.json](handoff/reviews/r7-pkg7-final.json) (`APPROVE_FOR_PLAYTEST`, `SAME_FAMILY_FALLBACK`).
- **`dev/r7-pkg8` (АКТИВНАЯ ВЕТКА АВТОНОМНОЙ РАЗРАБОТКИ — Batches 1–3 завершены и одобрены):**
  - Проверенный игровой коммит: **`0a6841d397ed70c8364f7a9985c43662fb344f3d`** (все 3 партии прошли по 2 независимых Red-Team ревью -> `APPROVE` с `0 CRITICAL, 0 MAJOR`).
  - **4-уровневая верификация `dev/r7-pkg8` (`0a6841d`):**
    - `L1_STATIC`: **PASS** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; `L1_MODIFIER_API_CONTRACT`: `206` Lua / `133` модификаторов / `260` записей).
    - `L2_MOCK_LUA`: **PASS** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 90 PASS`, `33/33` Client-VM, `236` действий `WinterTestTools`).
    - Standalone-наборы: `check_mirror_copies_polish` **16/16**, `check_hall_dressing` **8/8**, `check_ogre_polish` **9/9**, `check_jakiro_razor_polish` **10/10** (`0 FAIL`).
    - `L3_ENGINE_TECH`: **PENDING** (ожидает следующего пакета Codex после установки и приёмки Package 7).
    - `L4_AUTHOR_PLAYTEST`: **PENDING** (исключительно ручная игровая приёмка владельца).
- **`main`:** не изменялась (`f38d2b796445f9e38dc33f10aef3b407de8aa69d`).

---

## Что завершено на `dev/r7-pkg8` (Package 8, Batches 1–3 поверх `05a049a`)

1. **Персональные снежинки `C3`: покрытие доведено с `46/253` до `188/253` (~74.3% всех активных снежинок 18 героев, `0` запрещённых `R7_EXCLUDED`):**
   - **100% покрытие:** Bounty Hunter (`11/11`), Silencer (`14/14`), Batrider (`16/16`).
   - **Высокое покрытие:** Puck (`14/15`), Chen (`11/13`), Io (`10/12`), Earth Spirit (`12/15`), Juggernaut (`11/15`), Lich (`11/15`), Pudge (`11/16`), Drow (`9/13`), Techies (`9/13`), Faceless Void (`8/12`), Brewmaster (`6/9`, включая `brewmaster_8` в `potions.lua`), Lycan (`10/16`), Sven (`9/16`), Primal Beast (`10/18`), TA (`6/14`). Оставшиеся ~65 ключей — нативные C++-способности Valve без Lua-хука (намеренно не имитировались).
   - Все `sfStat` защищены для Client VM (`IsServer()` + `pcall`); исправлены нативные `requiresGift = nil` пути (`silencer_1/2/3/5/12`, `bounty_hunter_7`), `DOTA_DAMAGE_FLAG_REFLECTION` против двойного прока Sticky Napalm (`batrider_1/9/16`), `batrider_10` как ширина следа (`width * 0.5`), иммунитет к магии на бонусном уроне Brewmaster/Batrider, дробные накопители (`pudge_16`, `silencer_7`).
2. **Полная реализация `C2` (`itemPassiveAmp`) + укрепление магазина, HUD и NPC (без самовольного изменения дизайна):**
   - `winter/snowflakes.lua` + `winter/modifier_wc_snowflakes.lua`: усиление положительных пассивных статов Dota-предметов (`ITEM_PASSIVE_STATS`, добавлены STR/AGI/INT/Evasion + дробная броня `armor = true`, чтобы `+10%` на `item_chainmail` давал `+0.4`, исключён нестекаемый CDR `item_octarine_core` до L3) при `0%` инфляции геройских снежинок.
   - `winter/economy.lua`, `winter/ui_sync.lua`, `addon_game_mode.lua`: единый паритет проверки Scepter/Shard по слотам `0..14` (инвентарь + рюкзак + стеш) и живая перепроверка `copyHeroCtx` после выброса/продажи.
   - `winter/npcs.lua`: авторитетная проверка `hero:GetGold()`, проверка владельца `wrong_hero_owner`, отказ на удалённом хендле `invalid_hero`, защита от `NaN`/отрицательного золота, сохранение `shop.lastHeroCtx` в `wheel_of_fortune`, атомарные откаты `prevSockets`/стеша + реальные регрессионные тесты в `check_r6_systems.lua` и `check_snowflakes_r7.lua`.
3. **28+ подтверждённых по каталогу `7052` исправлений CP частиц, звуков и жизненного цикла (герои, 9 обычных столкновений, боссы, системы):**
   - **Герои:** `puck_illusory_orb_sphere` CP3 (`mages.lua`, `synthesis.lua`), `chen_penitence_proj`/`_hit` CP3 (`chen.lua`, `earth_spirit.lua`), `templar_assassin_psi_blade_impact` CP3 + `rays.clearAll`, `earth_spirit` `finishRoll` (устранён double-release `b.fx` и зависание `RollingBoulder.Loop`), `Hero_Wisp.Tether` (устранена утечка зацикленного звука `is_loop_hint=true`), `batrider_flamebreak` CP1=velocity / CP3 / CP4 / CP5 + немедленный `DestroyParticle(true)` против дубля `end_cap` взрыва + `launched` против утечки `bomb.marker`, `blastBat` CP0, `brewmaster_barrel_of_ale_glow` CP1/2/3, `snowball_summon_aoe_snow_burst`/`drow_frost_arrow_explosion`/`drow_multishot_proj_explosion` CP3, `drow_multishot_proj_launch` CP1, `lich_chain_frost_explode`/`_rings` CP3, `necrolyte_pulse_friend` CP1, `techies_remote_cart_fuse` CP1, `juggernaut_blade_fury` CP5, `primal_beast_rock_throw`/`_impact` CP4/CP3.
   - **9 обычных столкновений и боссы:** `rattletrap_cog_attack` (устранён double-release + CP1 entity-binding), `pine_cone_seed_shot_tracking`/`hoodwink_acorn_shot_tracking` CP1/2, `mud_golem_hurl_boulder_explode` CP3, `tiny_craggy_cleave` CP2, `troll_warlord_net_projectile` CP4, `lasthit_coins` CP1 + precache `General.Coins`, `winged.lua` `SESSION="winged"` + `hardCut`, `teleport_end` CP1/3, `bloodritual_impact` CP1, `bloodritual_explode` CP3, `enigma_demonic_conversion` CP1 + `pcall` остановка `Hero_Enigma.Black_Hole`, `treant_naturesguise_cast`/`_pulse` CP1=origin (вместо радиуса), `treant_leech_seed` CP5, `evacuation.lua` `range_finder_aoe` CP0/2/3/6 (ранее в CP2 передавался RGB!).
   - **Жизненный цикл и ИИ:** `encounters/manager.lua` (`assert(def)` до cleanup, откат при ошибке `onStart`, `pcall`-изоляция), `bosses/cast_driver.lua` (запись диагностики + проброс ошибки в cleanup-`pcall` боссов), `duels.lua` + `addon_game_mode.lua` (`completed`/`aborted`, очистка Rot у спарринг-бота), `companions.lua` (очистка Rot у Младшего), `run.lua` & `progression.lua` (терминальные гарды `won`/`lost`, очистка `zeroHeartPlayers`), `horde_ai.lua` & `mirror_copies.lua` (fail-closed `GridNav` + midpoint, строгий фильтр `cast_defensive`/ally-defensive/`visage_grave_chill`), и все 6 модулей ИИ (`boss_ai`, `director`, `greevil_ai`, `observer`, `player_profiler`, `pudge_junior_ai`: `inner_5280` клампинг, fail-closed `GridNav`, защита от `NaN`/отката времени/stale-хендлов).

---

## Базовый релиз Package 7 (`dev/r7-trunk` — `05a049a`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Статус установки (разрешено владельцем 27.12.2026):** **Package 7 (`r7-pkg7-final`) РАЗРЕШЁН владельцем к локальной компиляции и установке Codex** на базе проверенного неизменяемого коммита **`eb875addf3b19d4045dbab855a7c749b50fcaaa1`** (`reviewed_tree_sha = e086b5beb2bc5b59b4d12027bc0a4f92a60fd16b`).
  - Request: [handoff/requests/r7-pkg7-final.json](handoff/requests/r7-pkg7-final.json)
  - Review: [handoff/reviews/r7-pkg7-final.json](handoff/reviews/r7-pkg7-final.json) ([summary](handoff/reviews/r7-pkg7-final.md), `APPROVE_FOR_PLAYTEST`, `SAME_FAMILY_FALLBACK`)
- **Каталог патча `7052` развёрнут локально** (gitignored `local_vpk_cache/auto-7052-v2/`): `105 920` путей VPK, `283/283` VMDL, `294/298` VPCF, `70/70` звуковых банков (`3 174` событий), `25/25` VMAT, `9/9` HUD XML, `5 959` предметов, `74` портрета, 8 PNG-листов пилота.

---

## Сводка верификации (строгое разделение 4 уровней)

- **`VMAP Geometry` (`tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_5280`):** **`PASS`** по **перегенерированному** `winter_coliseum.vmap` (`418` элементов, `lighting=A`, `et_tiles=121` `480×480`, `world_bounds=±6144`, `dota_nav_walkable=[-2640..2640]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-6144, 6144, scale=12.0)`).
- **`L1_STATIC`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; `L1_MODIFIER_API_CONTRACT`: `206` Lua / `130` модификаторов / `253` записи).
- **`L2_MOCK_LUA`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 90 PASS`, `33/33` Client-VM модификаторов, `236` действий `WinterTestTools`).
- **Дополнительные наборы:**
  - `tools/check_hall_dressing.lua`: **`8 PASS, 0 FAIL`** (все пути верифицированы против `105 920` путей `vpk_paths.txt`, `0` отсутствующих, `0` `frostivus_tree`; **центральный квадрат `5280×5280` `[-2640, 2640]²` на 100% чист с учётом полных габаритов всех 446 `prop_dynamic` (мин. зазор `+85.9u`) и всех 100 `point_simple_obstruction` (`+1300u`)**; 4 асимметричные дуги на плоском внешнем кольце `Z=0`, `totalObs=82` шаг `<=64u`, `minRampPass=367u / minWallPass=415u / minDoorAxis=1620u / minInterArc=6427u`; подтверждено полное отсутствие лишних хуков в `elder_titan.lua` / `titan_floor.lua` / `hall.lua`).
  - `tools/check_ogre_polish.lua`: **`9 PASS, 0 FAIL`**
  - `tools/check_jakiro_razor_polish.lua`: **`10 PASS, 0 FAIL`**
  - `tools/test_installer.ps1`: **`40 PASS, 0 FAIL`** (включая `inner_5280`)
  - `tools/test_catalog_exporter.ps1`: **`27 PASS, 0 FAIL`**
  - Аудит звуков Lua против `3 174` событий `7052`: **`0` несоответствий**.
- **Независимое Red-Team ревью (`wc-reviewer`, 2 потока, Round 2, `SAME_FAMILY_FALLBACK`):** оба потока выдали **`APPROVE`** (все `1 CRITICAL + 9 MAJOR` Round 1 исправлены и перепроверены на диске).
- **`L3_ENGINE_TECH`:** **`PENDING_LOCAL_COMPILE`** — требуется локальная компиляция обновлённого `winter_coliseum.vmap` и `court.vmat` (`resourcecompiler.exe`) + проверка живых `L3`-пунктов (установка сборки только после явного разрешения владельца).
- **`L4_AUTHOR_PLAYTEST`:** **`PENDING`** — исключительно ручная игровая приёмка владельца.

---

## Что завершено и интегрировано в этом батче

### 1. Первый полноценный художественный проход по карте `inner_5280` («Древний каменный колизей, переживший множество зим, украшенный к Новому году»)
- **VMAP PBR-поверхности, освещение и перегенерация карты (`2a2d71c` + Red-Team фиксы):**
  - [map-generator/build.cjs](files-mentioned-by-the-user-dota/winter_coop/map-generator/build.cjs), [map-generator/frost.cjs](files-mentioned-by-the-user-dota/winter_coop/map-generator/frost.cjs), [materials/wc_frost/court.vmat](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/materials/wc_frost/court.vmat), [global-light.txt](files-mentioned-by-the-user-dota/winter_coop/map-generator/global-light.txt), [dota-lighting.txt](files-mentioned-by-the-user-dota/winter_coop/map-generator/dota-lighting.txt), [footer.txt](files-mentioned-by-the-user-dota/winter_coop/map-generator/footer.txt), [winter_coliseum.vmap](files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/maps/winter_coliseum.vmap), [tools/build_local_artifacts.ps1](tools/build_local_artifacts.ps1):
  - `court.vmat` (и `frost.cjs:96-119`, чтобы `-RunMapGen` не затирал!) обновлён с `F_SPECULAR "1"`, `g_flSpecularIntensity "0.650"`, `g_flSpecularBloom "0.050"`, `TextureReflectance`/`Bloom`/`SelfIllumMask`.
  - Внешнее кольцо, рампы, крылья, стены, контрфорсы, подиум и все 4 комнаты освобождены от плоского перекрытия `court.vmat` и переведены на настоящие Layer-0 PBR-материалы патча `7052` (`snowstrips_blend_000` снег, `mod_dire_coloseum_000` прохладный древний камень, `mod_radiant_coloseum_000` тёплый камень/Западная комната/контрфорсы, `mod_dire_winter_000` тёмный сланец/Восточная комната/стены) при полном сохранении 4 подложек `aaa4666` (`mod_radiant_snow_default_001`) и `court.vmat` на 121 плите Титана.
  - Исправлен сдвиг азимута света на 30° (`66 330 0` синхронно), подключён `sky_winter_01up.vmat`, добавлен выбор пресетов `--lighting=A|B|C` (по умолчанию **A — Лунный холод + тёплые жаровни**, закреплён в `build_local_artifacts.ps1`), включён глубинный высотный туман в пропасти (`AllowHeightFog "1"`, `HeightFogAdjustment "-240"`), добавлены 5 `env_cubemap`.
- **Архитектура колизея и 4 асимметричные композиции на внешнем кольце (`inner_5280`, центральный квадрат `5280×5280` полностью чист!):**
  - [winter/hall_dressing_cfg.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/hall_dressing_cfg.lua), [winter/hall.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/hall.lua), [tools/check_hall_dressing.lua](tools/check_hall_dressing.lua):
  - **Обязательная корректировка владельца выполнена:** центральная разрушаемая площадка `5280×5280` (`[-2640, 2640]²`, все 121 плита Elder Titan) на 100% свободна от всех постоянных объектов окружения и коллизий с учётом их **полных габаритов** (`FOOTPRINT_RADIUS`); вся ставшая ненужной логика скрытия/восстановления постоянных декораций с плитами Elder Titan полностью удалена из `hall.lua`, `elder_titan.lua` и `titan_floor.lua` (оба файла Титана побайтно соответствуют `8db0b1c`).
  - 4 асимметричные изогнутые непроходимые каменные конструкции перенесены на плоские внешние снежные крылья (`Z=0`) между площадкой и внешними стенами колизея (`nw_bastion` 996u, `ne_crescent` 773u, `se_rampart` 867u, `sw_ruin` 547u; видимая высота `135–180u`; шаг `point_simple_obstruction` `<=64u`, `block_fow=0`, всего `82` препятствия в `H.combatBlocks`), дополнены 44 заснеженными елями (26 крупных + 18 малых, без `frostivus_tree.vmdl`), 4 обломками колонн, 11 валунами, 8 сугробами и 4 плитами при сохранении широких проходов ко всем помещениям.
  - Индивидуальное оформление всех помещений и периметра сохранено: 56 разнообразных контрфорсов, 4 арки/ворота, Стартовый зал с 4 постаментами и приподнятыми подарками (`+45.325*scale`), Северный подиум с троном Старого Года (жаровни ровно на ступени `Z=9`), Западная торговая комната (тёплый купеческий рынок) и Восточная торговая комната (древнее святилище Frostivus), угловые зимние виды.

### 2. Параллельное укрепление магазина, снежинок, героев, боссов и ИИ
- **Магазин и `H9` `roomy_backpack` (`13d2c93` + Red-Team фиксы):** активные/закрытые слоты рюкзака `0..(5+extra)` в `snowflakes.lua` + `common_gifts.lua`, защита от дубликата Shard (`heroHasShard`), полнота `copyHeroCtx`, единая проверка `ownsScepter`, `pcall`-изоляция слушателей `ui_sync.lua`, точный фильтр вардов и безопасный фолбэк пустого пула.
- **46 персональных снежинок `C3`, оставшиеся FX/SFX `7052` и `HordeAI` (`ecfbcdd` + Red-Team фиксы):**
  - Подключены 46 реальных ключей `sf_<hero>_<n>` у Lich (`lich_8` откалиброван как суммарный % за 5с), Drow, Juggernaut, Bounty Hunter (`bounty_hunter_4` работает и без Scepter, `bounty_hunter_6` масштабирует все 3 яда через `CustomTransmitterData`), Io и Batrider (`batrider_13/14` и на боссах, и на обычных врагах), со строгой Client-VM защитой `IsServer()` во всех `sfStat`.
  - Откалиброваны `blastBat`/`oilSmoke` в `synthesis.lua`, `PATTACH_POINT_FOLLOW` в `second_lich.lua`/`hunter.lua`, парный `StopSoundOn` в `combat.lua`, добавлены звуки спавна/атаки `Hero_Furion.TreantSpawn` / `Furion_Treant.Attack` для оживших энтов `treant_cis` в `bosses/treant.lua`.
  - В `winter/ai/horde_ai.lua` добавлен обход непроходимых каменных препятствий (`GridNav:IsTraversable` + `pickWalkableOffset` + безопасный фолбэк в атаку).

---

## Открытые документы для владельца
- [docs/MAP_DRESSING_VISUAL_CATALOG.md](docs/MAP_DRESSING_VISUAL_CATALOG.md) — каталог ресурсов и 3 варианта освещения (`A` применена по умолчанию; `B`/`C` переключаются флагом `--lighting=B|C`).
- [docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md](docs/SHOP_AUDIT_AND_NATIVE_PANORAMA.md) — 6 открытых вопросов по компоновке/UX магазина для графической схемы владельца.
