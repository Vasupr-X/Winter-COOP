# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся, остаётся на `f38d2b796445f9e38dc33f10aef3b407de8aa69d`).
- **Единый накопительный проверенный игровой пакет (`Playtest Package 4 + Package 5 + Package 6`, `reviewed_commit_sha`):** `42d1e747ad5516d8532e4caf1b1641ca1ac98808` (`42d1e74`, tree `cb6d7da79857deea7568fe39399d48e5efb0a62e`) — одобрен двумя независимыми read-only специалистами (**`APPROVE_FOR_PLAYTEST`**, `wc-reviewer` Rounds 1–2 + `wc-source2` Rounds 1–2; 4 `MAJOR` и 1 `BLOCKING` дефект высоты Старого Года `z=-92` пойманы и закрыты с регрессиями).
  - **Честная маркировка семейства ревью:** `review_family = SAME_FAMILY_FALLBACK` для дельты Package 6 (`claude-opus-5-5-high` и `claude-sonnet-5-5-high` вернули `RESOURCE_EXHAUSTED (429): Third-party quota reached`, сброс ~157 ч); базовая часть `Package 4 + Package 5` (`49e3f07`) внутри этого же накопительного пакета ранее прошла межмодельное ревью **`CROSS_FAMILY_CLAUDE` (`claude-opus-5-5-high`)**.
  - **ВАЖНО (правило §14 Package 6):** промежуточные пакеты отдельно НЕ устанавливаются — передаётся **ОДИН единый накопительный пакет `Package 4 + Package 5 + Package 6`** целиком с `vmap_changed: true` для разового локального подключения Codex!
  - Отчёт ревью: [handoff/reviews/r7-pkg4-pkg5-pkg6-cumulative.json](handoff/reviews/r7-pkg4-pkg5-pkg6-cumulative.json) | [handoff/reviews/r7-pkg4-pkg5-pkg6-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-cumulative.md)
  - Единый батчевый запрос для Codex: [handoff/requests/r7-pkg4-pkg5-pkg6-cumulative.json](handoff/requests/r7-pkg4-pkg5-pkg6-cumulative.json)
  - Нормативные решения Package 6: [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (**§17.10**)
  - Полный чек-лист авторской приёмки L4 (Package 5 + Package 6): [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md) (**§7–§8**)

## Сводка верификации накопительного пакета `42d1e74` (4 раздельных уровня)
- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN [pre-existing addon_game_mode 5Hz tick], 10 PASS`, 197 Lua-файлов, 5 KV-файлов; `L1_MODIFIER_API_CONTRACT: PASS` по 122 модификаторам / 243 записям; `L1_AUTHOR_RULING_ET: PASS`).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN [pre-existing 7 legacy shared wrappers], 87 PASS`, 226 действий `WinterTestTools`, все 29 Client-VM модификаторов с 0 серверных `require`, **8 новых сьютов Package 6** + все 79 сьютов Package 1–5; `test_validators 13/13`, `test_installer 14/14`, `test_catalog_exporter 14/14`).
- **`L3_ENGINE_TECH`:** `PENDING` (накоплено для разового локального прохода Codex по `r7-pkg4-pkg5-pkg6-cumulative.json`).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (исключительно ручная игровая приёмка владельца по `docs/PLAYTHROUGH_GUIDE_R7.md` §7–§8).

---

## Состав Package 6 (`8ecd62f..42d1e74`, все 10 утверждённых решений владельца)

1. **Единая расширенная арена `9000×9000` и Elder Titan (`779ac8d`, `806464a`, `08a69a0`):**
   - Сохранено точное локальное исправление снежной навигационной подложки из `aaa4666a7939c4afabce8e31fcd58fb1da7e302a` (`19da7ab6`, cherry-pick `c2394b4`, `mat===rim?snow:mat` в `map-generator/build.cjs:33`).
   - Генератор карты (`map-generator/{build.cjs,frost.cjs,overview.cjs,world-bounds.txt}`) и `winter/arena_cfg.lua` переведены на утверждённый профиль `enlarged_9000` (по умолчанию в генераторе; автоопределение в `Activate()` по наличию кисти `et_tile_3_3`): центральная площадка **`9000×9000`** (`±4500`), `world_bounds ±7800`, `uvSpan 16384`.
   - **Разрушаемый пол Elder Titan:** сетка **`7×7` = 49 плит по `1216×1216`** (`8512×8512`, `±4256`), неразрушаемый обод **`244u`** с каждой стороны, A*-маршрутизация внешнего обода строго по центру обода **`±4378`** (внутри `±4500`), восстановление строго **`> 50%` (`25/49`)**, радиус восстановительного Echo Stomp **`1200u`**, бездна `±4256..±4320`, Earth Splitter по-прежнему с 0 разрушения пола.
   - **8 Астральных Духов (`14s` КД):** **4 преследователя** (`pursuer`) + **4 перехватчика** (`interceptor`, анализ наблюдаемого вектора движения героев за последние тики без читерства и без дублирования целевых плит).
   - **Квадратный Echo Stomp по центру плиты:** каждый дух разрушает 1 выбранную плиту, применяет Echo Stomp строго в `tile.center`, а область урона, предупреждение и разрушаемая поверхность совпадают как квадрат `1216×1216` (`|dx|<=608, |dy|<=608`).
2. **Treant Protector (`6f38a3a`, `cd503d9`, `42d1e74`):**
   - Плотный лабиринт на `enlarged_9000` (**`232` дерева**, строго в диапазоне `200–250`, извилистые коридоры и небольшая центральная поляна, реальная вырубка без иммунитета и авто-отрастания), Nature's Guise `265u / 1.0s / 1.0s`.
   - **Ожившие зимние ели (Living Ents):** `npc_winter_treant_ent` переведён на `models/items/furion/treant/treant_cis/treant_cis.vmdl` (`scale 1.15`, `SoundSet Furion_Treant`) + эффекты `furion_sprout_treant_spawn.vpcf` / `natures_prophet_treant_ambient.vpcf` с полной очисткой при смерти и завершении боя.
3. **Ancient Apparition (`8742476`, `08a69a0`):**
   - Mini Ice Blast: `130→160→190→220→250→130`, `[П] 240→400`, `1.6s / 1.45s`, `+5` Bone Chill (длительность `[П] 8.0s`, `20` → Cold Feet), обновляемый запрет лечения `5.0s`, `0` shatter, проверка `isAlive(h)` после урона.
4. **Enigma (`8742476`, `cd503d9`):**
   - Широкое сопротивляемое притяжение Scepter при слиянии эйдолонов расширено до **`3750u`** (`150 u/s`, `0` урона, `0` контроля, 30 Гц `OnIntervalThink`, уступает внешним контроллерам).
5. **Обычные духи — `The Calling` (`8742476`):**
   - Радиус **`340 → 3000`**, рост **`100 u/s`**, сжатие **`90 u/s`** после **`3.0s`** пустой зоны (повторный вход сбрасывает таймер), равномерно распределённые **`4 → 18`** духов (`step = 190`), `-15%` slow, `65` урона + `1.5s` безмолвия.
6. **Io — Эмпатия (`d93032e`, `cd503d9`, `08a69a0`):**
   - **Положительные эффекты НИКОГДА не делятся** (удалён весь allowlist положительных предметов/баффов).
   - Делятся (`70% / 15% Io / 15% союзникам`, без рекурсии): входящий урон, дружественный урон (включая **Lycan Frenzy** и **Sven**), самоурон и одиночные негативные дебаффы.
   - Исключены прямые затраты HP как ресурса способностей (`wc_fire`, Brewmaster `staggerTick`, self-`HPLOSS` Armlet/Soul Ring, `SetHealth` Lich/Techies).
7. **Brewmaster — Матрёшка и единая циклическая `R` (`95cfdbf`, `6d78356`, `08a69a0`, `42d1e74`):**
   - Сохранена пассивная Матрёшка (`75/50/25/5%`), а вместо неактивной `R` работает **ОДНА циклическая кнопка `R`** (общий КД `20s`, работает в любой оболочке, пассивные переходы не тратят КД, синхронизация с `freezeRest` и Refresher Orb, Client-VM безопасный `modifier_wc_brew_cyclic.lua`):
     1. **Earth (`wc_brew_earth_boulder`):** Hurl Boulder земляного духа, `250` AoE + оглушение.
     2. **Fire (`wc_brew_fire_fury`):** `10s` единый актив (`Permanent Immolation` `220u` + `Phase` без столкновений, `+20%` MS/SR).
     3. **Storm (`wc_brew_storm_tornado`):** 4 равномерных торнадо (`0°/90°/180°/270°`) половинной дальности (`750/975/1200`), заземлённый `brewmaster_cyclone.vpcf`, безопасный отложенный урон приземления.
     4. **Void (`wc_brew_void_pull`, только Scepter):** векторный `Astral Pull` по области радиусом `300`, `320u` смещение внутри `ArenaCfg`.
8. **Batrider — зеркальное `Flaming Lasso` на боссах (`697f838`, `6d78356`, `08a69a0`):**
   - Точный закон роста радиуса обычных врагов (`r = 420 + 100*dt`, `theta = theta0 + 4*(dt + 0.095*dt^2)`), босс остаётся на месте (нативное Lasso снимается), получает периодический урон.
   - Повторное нажатие `R` (`wc_lasso_release`, защита `0.15s`) досрочно отпускает босса с восстановлением слота и остатка КД (`savedCd` + fallback `GetEffectiveCooldown/GetCooldown`) на всех ветках выхода.
   - При приземлении после касательного броска (`D = 1650 + v*0.11`) срабатывает **`Flamebreak`** с поджогом луж масла.
9. **Bounty Hunter — колесо ядов Jinada на удержании `W` (`b30ac64`, `08a69a0`):**
   - Основное управление остаётся на удержании **`W`** (динамический поиск бинда слота 1 + fallback `W=33`), порог удержания `150ms`, нейтральная центральная зона `50px` для повторного выбора того же яда, FIFO 3 слота, защита `Alt/Ctrl/Shift`/модалок, событие `wc_bh_wheel_state` подавляет случайные приказы Jinada в `second.lua` (разрешает `open=0` на паузе, fail-open `5s`), серверный троттлинг `0.02s`. Честно зафиксировано ограничение L3 для `Quickcast on Key Down` кадра 0.
10. **Старый Год на троне (`beb9635`, `6d78356`, `08a69a0`, `42d1e74`):**
    - Модель `models/items/wraith_king/arcana/wraith_king_arcana.vmdl` + все 6 подтверждённых `.vmdl` новогоднего сета Frostivus 2023 **King Kringle** (с Arcana `_refit`: `armor_refit`, `arms_refit`, `back`, `head`, `shoulder`, `sword`) + `frostivus_wraith_king_ambient.vpcf` (без выдуманных `ItemDef`), трон `wk_arc_throne_model.vmdl`.
    - Контроллер посадки `SEATED → RISING → EVACUATING → RETURNING → SEATED` с абсолютной высотой северного помоста `z = +36` (`seatPos.z = +54`), тиком во всех фазах (`lobby`/`test_idle`/`duels`/`fight`/`rest`) и `0` захвата камеры.

*(Полностью сохранены все результаты Package 4 и Package 5: UI магазина, Кредит Faceless Void, Снежинки R7, `#VitalManaBar`, исправления Drow/Lich/Pudge+Младший/Sven/Lycan, очистка 9 обычных столкновений, Гряволы `440/440`, полировка Ogre Duo/Jakiro/Razor/Mirror Copies.)*

---

## Единый батч локальных операций для Codex (ОДНО подключение)

Запрос: [handoff/requests/r7-pkg4-pkg5-pkg6-cumulative.json](handoff/requests/r7-pkg4-pkg5-pkg6-cumulative.json) (`vmap_changed: true`, `include_content: true`)

1. **Перегенерация и компиляция расширенной карты `enlarged_9000` (с сохранением `aaa4666`):**
   ```powershell
   cd E:\Projects\tempdoner\files-mentioned-by-the-user-dota\winter_coop\map-generator
   node frost.cjs --profile=enlarged_9000
   node overview.cjs --profile=enlarged_9000
   node build.cjs --profile=enlarged_9000
   ```
   Скомпилировать в Workshop Tools / `resourcecompiler.exe`: `winter_coliseum.vmap` → `winter_coliseum.vpk`, `materials/wc_frost/court.{tga,vmat}`, `materials/overviews/winter_coliseum.{tga,vmat}` (`resource/overviews/winter_coliseum.txt` обновится на `-7800 / 7800 / 15.234375`). Проверить валидную навигацию (GNV/VHCG) по ободу `244u` и 49 плитам `et_tile_-3_-3..et_tile_3_3`.
2. **Компиляция Panorama (`include_content: true`):** скомпилировать `winter.xml`, `winter.js`, `winter.css` без ошибок JS/XML/CSS.
3. **Точечные L3-проверки `resourceinfo.exe` / `items_game.txt` / VPK (без запуска игры):**
   - `wraith_king_arcana.vmdl`: точное имя анимации/sequence посадки на трон (для `OldYear.CFG.thronePose.sitSequence`) и кости `frostivus_wraith_king_ambient.vpcf`; извлечь `ItemDef` комплекта King Kringle из `items_game.txt`.
   - `models/items/furion/treant/treant_cis/treant_cis.vmdl`: проверить melee-анимацию атаки (`AttackAnimationPoint = 0.4`) и CP частиц `furion_sprout_treant_spawn.vpcf` / `natures_prophet_treant_ambient.vpcf`.
   - Brewmaster Cyclic R: проверить 10 частиц (`brewmaster_drunken_stance_fire_ground_ring.vpcf`, `brewmaster_void_pulse*.vpcf`, `brewmaster_void_astral_pull_effect.vpcf` и др.), 5 звуковых событий (`Hero_Brewmaster.Void.Pulse`, `Hero_Invoker.Tornado.Cast`) и иконку `brewmaster_void_astral_pull`.
   - Batrider: проверить ключ `"damage"` у `batrider_flaming_lasso` и тайминг `GetCooldownTimeRemaining()` в `OnAbilityExecuted`.
   - Проверить в консольном логе `[Winter] ArenaCfg profile=enlarged_9000` при `Activate()`.
4. **Атомарная установка единого накопительного пакета (`Package 4 + 5 + 6`):**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -RequestFile handoff/requests/r7-pkg4-pkg5-pkg6-cumulative.json
   ```
   *(Если Codex перекомпилировал VMAP/VPK/Panorama локально на новой ветке сборки, обновить хеш VPK или установить поверх проверенного коммита `42d1e74` согласно стандартному протоколу `process_handoff.ps1`.)*

## Ключевые документы
- [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md) | [docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md](docs/PACKAGE_5_DESIGN_AND_GEOMETRY.md) | [docs/PLAYTHROUGH_GUIDE_R7.md](docs/PLAYTHROUGH_GUIDE_R7.md)
- [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (§17.9–§17.10) | [handoff/reviews/r7-pkg4-pkg5-pkg6-cumulative.md](handoff/reviews/r7-pkg4-pkg5-pkg6-cumulative.md)
