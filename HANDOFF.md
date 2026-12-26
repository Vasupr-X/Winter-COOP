# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Последний проверенный игровой пакет (Playtest Package 4, `reviewed_commit_sha`):** `7b4c809835bc79ab886b1a0491de016496001c19` (`7b4c809`, tree `34a0bdb9bd9000d79b2ef504ce8bbed5ba8f2801`) — одобрен независимым ревью (**`APPROVE_FOR_PLAYTEST`**; все 3 запланированных высокорисковых среза проверены кросс-семейным **`claude-opus-5-5-high`** в 6 фокусных проходах с закрытием всех `CRITICAL`/`MAJOR`-дефектов, финальный пакет проверен независимым read-only `wc-reviewer` в 3 раундах — 0 оставшихся блокирующих дефектов).
  - Отчёт ревью: [handoff/reviews/r7-pkg4-ui-snowflakes-opus.json](handoff/reviews/r7-pkg4-ui-snowflakes-opus.json) | [handoff/reviews/r7-pkg4-ui-snowflakes-opus.md](handoff/reviews/r7-pkg4-ui-snowflakes-opus.md)
  - Единый батчевый запрос для следующего подключения Codex: [handoff/requests/r7-pkg4-ui-snowflakes-opus.json](handoff/requests/r7-pkg4-ui-snowflakes-opus.json)
  - Компактная инструкция полного тестового прохождения L4: [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)

## Состояние установленной у владельца сборки (Playtest Package 3 — идёт ручная приёмка L4)
- **Исходный HEAD:** `875925c8aad092afcc78777296a43de56dbe686e` (`reviewed_commit_sha = a112c5a384e39ddee2107e9069d46826c45c65e0`).
- **Локальный коммит сборки (пока не опубликован на `origin`):** `19da7ab63f63895521c8618be6424923fb949730` на локальной ветке `build/r7-pkg3-875925c`.
- **Результат L3 / установки Package 3:** `COMMITTED`, SHA-256 `188/188`, `L1: 10 PASS / 1 WARN`, `L2: 60 PASS / 1 WARN`, карта и Panorama скомпилированы. При первой компиляции карты изменились `GNV` и `VHCG` — Codex применил предусмотренную снежную навигационную подложку, после чего `GNV`, `VHCG` и `TRM` побайтно совпали с предыдущей рабочей картой.
- **ОБЯЗАТЕЛЬНО при следующей синхронизации с Codex:** получить и интегрировать точное локальное изменение генератора карты `map-generator/build.cjs` (и скомпилированного `.vpk`) из ветки `build/r7-pkg3-875925c` (`19da7ab63f63895521c8618be6424923fb949730`). В удалённом `dev/r7-trunk` `build.cjs` не воспроизводился по предположениям и не изменялся.

## Сводка верификации Playtest Package 4 (`7b4c809`, 4 раздельных уровня)
- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN, 10 PASS`, 163 Lua-файла; `L1_MODIFIER_API_CONTRACT: PASS` по 109 модификаторам / 224 записям).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN, 67 PASS`, 226 действий `WinterTestTools`, 18 Client-VM модификаторов, 4 новых сьюта Package 4 + `L2_PKG4_OPUS_FIXES` + `L2_PKG4_UI_PARITY` + `L2_PKG4_OPUS_SUPPORT_FIXES`; `test_validators 13/13`, `test_installer 14/14`, `test_catalog_exporter 14/14`; Panorama XML well-formed и JS баланс `0/0/0`).
- **`L3_ENGINE_TECH`:** `PENDING` (накоплено для следующего разового подключения Codex после результатов L4 Package 3).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (владелец сейчас тестирует Package 3; замечания L4 будут добавлены в очередь).

## Состав Playtest Package 4 (`875925c..7b4c809`)

### 1. Точечный фикс `winter_effects_snow_kickup.vpcf` и подтверждённых дефектов ресурсов (`37c6ca0`)
- **`winter/bosses/titan_floor.lua`:** заменена точка вызова settle-вспышки `F.ASSETS.snowKickupFx` → `F.ASSETS.dustFx` (`dust_impact.vpcf`, подтверждён в VPK, уже прекеширован и утверждён в `ELDER_TITAN_VISUAL_POLISH_DESIGN.md:141`), удалены неиспользуемые `snowKickupFx` и его прекеш (устраняет риск утечки до 75 непрерывных CP5-эмиттеров за восстановительный топот). Остальные механики Elder Titan **не трогались**.
- **`winter/second_pudge.lua`:** перед повторным `h:EmitSound("Hero_Pudge.Rot")` при тоггле добавлен `h:StopSound("Hero_Pudge.Rot")`.
- **`winter/wardrobe.lua`:** удалена недостижимая мёртвая строка 146 (после `if k=="wisp" then return end`), без расширения `AttachWearables`.
- **`docs/reference/dota2/catalog/filter_manifest.json` & `ROSTER_COSMETICS_CATALOG_7052.md`:** добавлены 14 VPK-подтверждённых путей (`jakiro_dual_breath_ice.vpcf`, 9 hero `.vsndevts`, 4 hero `.vmdl`), обновлены подтверждённые VPK-статусы `pudge_cute` и `drow`.

### 2. Полноценный интерфейс магазина, кредита Faceless Void и HUD (`c3552cd`, `2bb0e82`, `58d889e`, `c67fa52`, `e55eae7`)
- **Замороженный контракт:** `scripts/custom_net_tables.txt` (`winter_run`, `winter_hud`, `winter_shop`) + `winter/ui_contract.lua` (8 C2S и S2C событий).
- **Сервер (`winter/ui_sync.lua`, `economy.lua`, `faceless_void.lua`, `gifts.lua`, `npcs.lua`, `addon_game_mode.lua`):**
  - Дельта-синхронизация NetTables (без спама на тиках), строгие проверки `PlayerID`/живого героя/паузы/фазы (`rest` или `test`)/анти-спама `0.15s` и обратная связь `wc_ui_feedback`.
  - Покупка Сердца `Economy.purchaseHeart` (`800g`, кап `5`), целевые слоты `targetItemUid`/`targetSocketIdx`, ручная вставка снежинок из стеша (`wc_snowflake_socket` с полной проверкой `heroCtx` и `isCompatible`), числовая сортировка `it_N`.
  - Faceless Void `M.loanState(m)` + `R.takeLoan(m, amount)` (с полным сохранением `-wc loan` через `R.loan`).
  - `Gifts.hudData` (актуальные R7-слоты, `scepter`/`shard`, полоса Жизненной маны Lich, метрики способностей).
  - `addon_game_mode.lua`: подключены `Commons.onFightStart(team)`, `Commons.onHeroKill`, `Commons.grantHeritageCharge` на победе над боссом, защита финала `if s.phase ~= "won"`, `applyOracleCard(..., { deferToNextShop = true })` перед `Economy.generateShop`, зажим отрицательного `yDelta` по `h:GetGold()`.
- **Panorama (`winter.xml`, `winter.js`, `winter.css`):** `#ShopPanel` (3 колонки, спецофферы 3–4+, селектор цели, замок, реролл, Сердце `800g`, скидка BH/Merchant), `#VoidLoanPanel`, `#CommonGiftsBar` (кнопки руны и Heritage), `#VitalManaBar`, `#AbilityMetrics`, `#SnowflakesPanel` (агрегаты, предметы, стеш и 2-шаговая вставка), обновлённый `#Gifts` (без устаревшего текста R6, с `SCEPTER`/`SHARD` бейджами и сохранением `#Board`, `#WinterTests`, BH/Techies/PB).

### 3. Соответствие снежинок утверждённым подаркам R7 и рантайм-применение (`3116052`)
- Исправлены: `sf_juggernaut_14` `requiresGift = 4` (вместо 3), `forbidsGift` для `sf_brewmaster_9/10` (G3), `sf_primal_beast_3` (G1), `sf_primal_beast_15/16` (G4), `sf_batrider_11` (G3), `sf_sven_16` `requiresGift = 4`, исключены нереализованные `sf_techies_14/15`, обновлены подписи `sf_lycan_12` и `sf_juggernaut_3`, исправлен `sock.secondary` в `onGiftAcquired`.
- Добавлен Client-VM-безопасный `winter/modifier_wc_snowflakes.lua` (13 проверенных Valve `MODIFIER_PROPERTY_*`, усиливает только позитивные статы, не усиливает дефекты/негативы) и `Snowflakes.applyToHero(pid, hero)`.
- Подключена `sf_common_panic_attack_heal` в `CommonGifts.onHeroKill`.

### 4. Исправления сквозных систем и инструкция прохождения (`eb1070f`)
- `winter/bosses/enigma.lua` (`DoUniqueString`, чистка `mgr.arena.foes` при слиянии эйдолонов, `GridNav` при затягивании Black Hole).
- `winter/evacuation.lua` (`IsReincarnating()` при подсчёте живых, `GridNav` при перетаскивании гряволов).
- `winter/duels.lua` (очистка `s.dead`/`s.waiting` на старте, возврат участников на `H.pads`/`A.center` + обновление HP/MP/КД по завершении турнира).
- `winter/ai_r6_test_tools.lua` (корректная передача `false` из `aa_blasts` и `razor_plasma`).
- [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md) — компактный 1-страничный чек-лист полного прохождения.

### 5. Исправления по результатам кросс-семейного ревью `claude-opus-5-5-high` (`2bb0e82`, `3116052`, `c67fa52`, `e55eae7`, `7b4c809`)
- **Brewmaster (`support.lua`):** устранено потенциальное бессмертие на 1 HP при сбое спавна оболочки (`CRITICAL C1`: `shellBlockedUntil` + `ForceKill` в fallback), заблокирован урон по скрытому герою в оболочках (`M2`), явная очистка `stagger`/`drift` перед выходом из таймеров (`M1`), единый `shp` при истечении таймера (`M5`), `FindClearSpaceForUnit`, `NO_SPELL_LIFESTEAL`.
- **Io Empathy (`support.lua` + `io_r7.lua` + `addon_game_mode.lua`):** добавлена строгая проверка вражеского кастера в `filterModifierGained` (`CRITICAL C1` — союзные баффы больше не режутся) и вражеского атакующего в `filterDamage` (`M1/M6` — само/дружественный/nil урон не перенаправляется), дедупликация AoE на том же кадре при `ability == nil` (`M2`), фильтрация достижимых целей до сплита (100% сохранение урона/длительности, `M3`), поштучный `pcall`, сохранение/восстановление `prev` guard, монотонный `_portalGenSeq`, блокировка порталов при motion-контроллерах, очистка `portalFx`, `pcall` + rate-limited логирование фильтров.
- **Economy/NPCs/Progression (`economy.lua`, `npcs.lua`, `progression.lua`, `common_gifts.lua`):** одноразовый `finalRetryUsed` на финальном боссе (`CRITICAL C1`), атомарность и возврат золота в `purchaseShopSlot` (`M1`), белый список спецофферов (`M2`), запрет `registerItem` для Shard/Scepter (`M3`), `oracleOnFightComplete` после обычных боссов (`M5`), fail-closed `yaykinSettle` (`M6`), заряды `heritage` (`M7`).
- **Pudge/Junior (`second_pudge.lua`, `pudge_junior_ai.lua`):** синхронизация КД парного хука Младшего (`M1`), запрет толчка `X.arc` от Rot при `IsRooted()` (`M2`), `mod:GetStackCount()` для врождённой силы, защита от Devour цели под `modifier_pudge_dismember`.

## Единый батч локальных задач Codex для следующего подключения (после L4 Package 3)
Собран в [handoff/requests/r7-pkg4-ui-snowflakes-opus.json](handoff/requests/r7-pkg4-ui-snowflakes-opus.json):
1. **Синхронизация карты из Package 3:** получить и интегрировать точный локальный патч `map-generator/build.cjs` (снежная навигационная подложка) из `build/r7-pkg3-875925c` (`19da7ab63f63895521c8618be6424923fb949730`), не перезаписывая его.
2. **Panorama (`include_content: true`):** скомпилировать обновлённые `winter.xml`, `winter.js`, `winter.css` в Workshop Tools без ошибок JS/XML/CSS.
3. **Каталог патча `7052` (с обновлённым `filter_manifest.json`):** выполнить `tools/export_dota2_catalog.ps1 -DotaRoot "<dota 2 beta>" -OutDir "<auto>" -ResumeMissingOnly` (или полную сверку новых 14 путей) и проверить `dust_impact.vpcf`, `dust_impact_large.vpcf`, `aghanim_self_frost_mist.vpcf`, звуки и `CustomNetTables` (`scripts/custom_net_tables.txt`).
4. **Проверка движковых логов (без игры):** Client-VM `winter/modifier_wc_snowflakes` и знак `MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING`, наличие `MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE` в DLL, поведение `DOTA_DAMAGE_FLAG_REFLECTION` / `DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL`, `Hero_Pudge.Rot` `StopSound`, `AddItemByName` при полном инвентаре.
5. **Разовая установка Package 4 (включая возможные фиксы по L4 Package 3):** через `tools/process_handoff.ps1 -ReqId r7-pkg4-ui-snowflakes-opus` (или `tools/install_local.ps1 -IncludeContent`).

## Ключевые документы
- [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md) | [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)
- [docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md](docs/technical-findings/ROSTER_COSMETICS_CATALOG_7052.md)
- [docs/technical-findings/ELDER_TITAN_VISUAL_POLISH_DESIGN.md](docs/technical-findings/ELDER_TITAN_VISUAL_POLISH_DESIGN.md) | [docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md](docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md)
