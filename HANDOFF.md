# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Статус установки (решение владельца 26–27.12.2026):** Установка игровой сборки по-прежнему требует отдельного разрешения владельца (установленная сборка владельца не изменялась, 233/233 SHA-256). Все результаты сохранены и интегрированы в `origin/dev/r7-trunk` (с учётом возможного прекращения удалённого доступа 29 декабря).
- **Каталог патча `7052` развёрнут локально** (gitignored `local_vpk_cache/auto-7052-v2/`): `105 920` путей VPK, `283/283` VMDL, `294/298` VPCF, `70/70` звуковых банков (`3 174` событий), `25/25` VMAT, `9/9` HUD XML, `5 959` предметов, `74` портрета, 8 PNG-листов пилота.

---

## Сводка верификации (строгое разделение 4 уровней)

- **`VMAP Geometry` (`tools/verify_vmap_geometry.ps1 -ExpectedProfile inner_5280`):** **`PASS`** по **перегенерированному** `winter_coliseum.vmap` (`418` элементов, `lighting=A`, `et_tiles=121` `480×480`, `world_bounds=±6144`, `dota_nav_walkable=[-2640..2640]`, `rim_rockwall=4`, `aaa4666_snow_nav_backing=4`, `black_abyss_slabs=5`, `overview=(-6144, 6144, scale=12.0)`).
- **`L1_STATIC`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`; `L1_MODIFIER_API_CONTRACT`: `206` Lua / `130` модификаторов / `253` записи).
- **`L2_MOCK_LUA`:** **`PASS`** (`0 FAIL, 1 WARN [pre-existing 7 legacy wrappers], 90 PASS`, `33/33` Client-VM модификаторов, `236` действий `WinterTestTools`).
- **Дополнительные наборы:**
  - `tools/check_hall_dressing.lua`: **`8 PASS, 0 FAIL`** (все пути верифицированы против `105 920` путей `vpk_paths.txt`, `0` отсутствующих, `0` `frostivus_tree`, 4 асимметричные дуги, `totalObs=68` шаг `<=64.5u`, проходы `minCenterR=1263u / minCardinal=780u / minRim=600u / minInterArc=1905u`, поплиточный анимированный возврат Титана `animate=true`).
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
- **Архитектура колизея, 4 асимметричные боевые конструкции и синхронизация со 121 плитой Титана (`b9f2b04` + Red-Team фиксы):**
  - [winter/hall_dressing_cfg.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/hall_dressing_cfg.lua), [winter/hall.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/hall.lua), [winter/bosses/elder_titan.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/elder_titan.lua), [winter/bosses/titan_floor.lua](files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/bosses/titan_floor.lua), [tools/check_hall_dressing.lua](tools/check_hall_dressing.lua):
  - 4 асимметричные изогнутые непроходимые каменные конструкции в разных секторах (`nw_bastion` 991u, `ne_crescent` 737u, `se_rampart` 852u, `sw_ruin` 553u; видимая высота `135–180u`; шаг `point_simple_obstruction` `<=64u`, `block_fow=0`, всего `68` препятствий в отдельном списке `H.combatBlocks`), группы заснеженных елей у концов дуг, одиночные ели, валуны и обломки колонн (с гарантированными широкими проходами и без `frostivus_tree.vmdl`).
  - Поплиточная синхронизация с Elder Titan: `Hall.onTileCollapsed(i, j)` скрывает пропы/коллизии на упавшей плите, а `Hall.onTileRestored(i, j)` возвращает их **ровно в момент завершения подъёма конкретной плиты** (`titan_floor.lua` `onTileSettled`, `u >= 1`), без зависания пропов над открытой пропастью!
  - Индивидуальное оформление всех помещений и периметра: 56 разнообразных контрфорсов, 4 арки/ворота, Стартовый зал с 4 постаментами и приподнятыми подарками (`+45.325*scale`), Северный подиум с троном Старого Года (жаровни ровно на ступени `Z=9`), Западная торговая комната (тёплый купеческий рынок) и Восточная торговая комната (древнее святилище Frostivus), угловые зимние виды.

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
