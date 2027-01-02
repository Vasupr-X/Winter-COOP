# Матрица соответствия Winter Coop R8

**Источник спецификации:** `origin/chore/design-r8-dec30` (`docs/design/Winter_Coop_R8/`)  
**Базовый коммит ветки:** `feat/autonomous-dota-testing` (`a81123c` Lich G2 + `829d2ea` уточнения автора: Chen/Mirrors/Evac400 + `7d104f9` Batch 2/3 дефекты героев/боссов + текущий срез 0-gift снежинок и L2 тестов)  
**Уровни верификации:** `L1_STATIC=PASS (11/0/1, 219 Lua)` и `L2_MOCK_LUA=PASS (99/0/1)` подтверждены валидаторами; `L3_ENGINE_TECH=NOT RUN` (требует живую Dota 2 / VPK / Particle Editor); `L4_AUTHOR_PLAYTEST=OPEN` (личная приёмка автора). Статус «Соответствует» в таблице ниже относится строго к проверенному оффлайн-контракту `L1/L2` и не означает `L3`/`L4` приёмку.

---

## 1. 18 активных героев (`03_HEROES/*.md`)

| # | Герой | Статус R8 (L1/L2) | Подтверждённые исправления (HEAD `6b69b84` + текущий срез) | Требует `L3_ENGINE_TECH` / Открытые точки R8 (`12_OPEN_QUESTIONS.md`) |
|---|---|---|---|---|
| 1 | **Drow Ranger** | Соответствует | Защита от невидимых стаков поверх снеговика, `IsServer`/`X.valid` в DoT, `npc_wc_gust_ice` исключён из unstuck, `ACT_DOTA_CHANNEL_ABILITY_3` + `IsHexed()` (без `IsSilenced()`), Break/invuln/attack-immune в G4 | L4 художественная оценка кристаллов (`pilot5`), L3 CPs `drow_frost_arrow` / `ice_spike_lrg` |
| 2 | **Sven** | Соответствует | Break-проверка в G2, `isMotionControlled` в Warcry G3, `Trace.particleDestroy(slash)` | L3 проверка CPs `sven_storm_bolt` / `wc_sven_storm_bolt` |
| 3 | **Juggernaut** | Соответствует | `o:SetActivated(true)` при выключении G2, защита `ward()` от `m.reply` и невалидной цели, формула остроты `−1/+1` (`juggernaut_9` counter-heal проверен L2) | L3 проверка анимаций стоек и Healing Ward |
| 4 | **Primal Beast** | Соответствует | `IsHexed()` в Onslaught, `PassivesDisabled()` и `X.live(h)` в `P.slam` | R8 `12_OPEN_QUESTIONS.md`: конфликт дальности 750/950 |
| 5 | **Pudge** | Соответствует | `hold_dismember_channel` в `pudge_junior_ai.lua` (устранено самопрерывание Dismember через 0.22с), `PassivesDisabled()` в `syncInnateStr` | L3 проверка поведения Pudge Junior в живой Dota 2 |
| 6 | **Lycan** | Соответствует | `X.valid(currentTarget)` в `selectRageTarget`, `EndCooldown()` при `lock_failed`, сохранён `CastFilterResultTarget` для magic-immune | L3 проверка `modifier_wc_lycan_feral_pounce` и волков |
| 7 | **Earth Spirit** | Соответствует | Защита от двойного `X.cut` в `clearMagnet`, `local started=X.arc` против утечки `pullFx`, `wc_sven_storm_bolt` + `magnets[magnet]==field` в `R.intercept`, `rock_distance<=0` fallback | R8 `12_OPEN_QUESTIONS.md`: реальные снаряды и магнетизация в L3 |
| 8 | **Bounty Hunter** | Соответствует | `record=e.record` в `B.start`, `PassivesDisabled()` в `B.landed` (Break на Jinada), `IsInvulnerable`/`IsOutOfGame` и `IsNull`-guard в `impact()` | R8 `12_OPEN_QUESTIONS.md`: BH G4; L3 проверка `bounty_hunter_7` (Shadow Walk stun) и `bounty_hunter_8` (Shard charges) |
| 9 | **Templar Assassin** | Соответствует | `pcall` на `OnSpellStart`, CC-guards в `meld`/`A.attack`, `(not m.on or m.on[...]==1)` в таймерах | L3 проверка 9 щитов G1 (`AddAbility`+`OnSpellStart`), `point_simple_obstruction` GridNav, 8 неподключённых снежинок (`12_OPEN_QUESTIONS.md`) |
| 10 | **Faceless Void** | Соответствует | Null-caster guard + `IsDebuff()` в `modifier_wc_dilate`, team-check в дуэлях, `wcWalkToken` против конфликта Reverse Time Walk с таймером, пропуск `modifier_wc_*`/аур в Time Zone, nil-guard `scar` + `run.setHearts` в `R.settle` | R8 `12_OPEN_QUESTIONS.md`: причинный реестр G3 и кредит G4; L3 `GetAttackSpeed(false)` и `faceless_void_chronocube.vpcf` |
| 11 | **Silencer** | Соответствует | Сброс `m.vow=false` в `v:OnDestroy()` и `S.sync`, nil-guard `R.buff("suppress")` в `S.tick` | L3 проверка `silencer_last_word.vpcf` (`PATTACH_OVERHEAD_FOLLOW`) и `Hero_Silencer.Curse.Cast` |
| 12 | **Puck** | Соответствует | Проверка `exMod` перед `AddNoDraw`/`ProjectileDodge` в `wc_phase`, `cleanupCoil` перед перекастом Dream Coil, `wc_jaunt` исключён из `mirror_copies.lua` | L3 проверка `wardrobe.hide` на модульных врагах, CPs `puck_dreamcoil_tether.vpcf` |
| 13 | **Lich** | **Исправлено (новый срез)** | **Реализован отсутствовавший G2 кокон (`winter/modifier_wc_rescue.lua` + `modifier_wc_rescue_cocoon`):** 1× спасение на смертельном ударе, 5с Cold Embrace (`STUNNED`/`FROZEN`/физ-иммун), восстановление `(25 + lich_8)%` макс. HP (или макс. Vital Mana при `modifier_wc_blue`). Плюс nil-guards `o`/`u`/`slot.replacement` и `L.finish("recast")` в `wc_orbit` | R8 `12_OPEN_QUESTIONS.md`: налог маны G4, дальнейшая корректировка Lich; L3 проверка `wyvern_cold_embrace_buff.vpcf` и `lich_chain_frost.vpcf` |
| 14 | **Techies** | Соответствует | Сохранение капа `maxChainHops=6` в 4.0s окне + откат `wcMineHopResetAt` при неудачном `X.arc` + обновлён `check_techies_pinball.lua`; `IsMagicImmune` на врагах для Proximity Mines; `IsNull`/`IsHidden`/`IsHexed` guards в `B.jump` | L3 проверка CPs `techies_base_attack_explosion.vpcf`, `techies_tazer_explode.vpcf`, `techies_blast_off.vpcf` |
| 15 | **Brewmaster** | Соответствует | Nil-guard `R.buff("drunk")`, сброс `m.mistake=nil` в `B.start`, `pcall` вокруг `m.double`, пропуск `IsOutOfGame`/`IsInvulnerable` для зелий, заморозка `bm.brewAt` в `freezeRest`, маппинг 4 `wc_brew_*` в `mirror_copies.lua` | R8 `12_OPEN_QUESTIONS.md`: связь Scepter с преобразованием Split; L3 проверка `BrewCyclic.ASSETS` и `Hero_Brewmaster.Barrel.Cast` |
| 16 | **Io** | Соответствует | Защита `stepPortals` от `IsOutOfGame`/`IsInvulnerable`/`wcRiding`, разрыв Tether при смене команды, `tonumber(dealt) or 0` в Shard-луче | R8 `12_OPEN_QUESTIONS.md`: точные портальные адаптеры Io; L3 проверка `SetDamageFilter` pre/post-mitigation и `wisp_relocate_marker_ti7.vpcf` |
| 17 | **Batrider** | Соответствует | Поддержка Shard `unlimited_stacks` + fallback `7s` в масляной луже, защита от бесплатных стаков `flightfire` в `IsInvulnerable`/`IsOutOfGame`, исключение `wc_lasso_release` в `mirror_copies.lua` | L3 проверка `batrider_oil_pool.vpcf`, `batrider_flamebreak_explosion.vpcf`, `gyro_calldown_marker.vpcf` |
| 18 | **Chen** | Соответствует (с L3/списком) | `X.valid`/`X.live` safety в `pack_common.lua`, `X.live(u)` в `X.ordinary`, очистка `m.bless` при смерти Chen, nil-guard `R.buff("flock")` и `M.status`, запрет приручения `walrus_large`, снеговика AA, Эйдолонов Enigma, генераторов Razor, Mirror Copies | R8 `12_OPEN_QUESTIONS.md`: текущий HP при росте максимума; сверка точного закрытого списка приручаемых средних юнитов (`clockwerk`, `bear_large`, `troll_healer`, `troll_net`, `golem_granite`, `wildwing_ripper`) |

---

## 2. 7 обычных боссов + Зеркальный финал (`05_BOSSES/*.md`)

| # | Босс | Статус R8 (L1/L2) | Подтверждённые исправления | Требует `L3_ENGINE_TECH` / Открытые точки R8 (`12_OPEN_QUESTIONS.md`) |
|---|---|---|---|---|
| 1 | **Ogre Duo** | Соответствует | Исправлен forward-ref `damageHeroesInCircle` (камни теперь наносят урон и стан), фикс Cold Embrace float HP% + убран реарм, масштабирование `smash` CD/windup при ярости, прерывание `frost_shield` при смерти Громилы | R8 `12_OPEN_QUESTIONS.md`: порог глыбы/перенос/выживание; L3 проверка VFX камней и толкания |
| 2 | **Treant Protector** | Соответствует | Client-VM регистрация всех 6 модификаторов в `link_modifiers.lua`, защита от повторной рекурсии `endEnchantedPhase` (`ctx.endingEnchanted`) | R8 `12_OPEN_QUESTIONS.md`: блок и особые энты; L3 проверка `CreateTempTreeWithModel` и `treant_overgrowth_*` |
| 3 | **Elder Titan** | Соответствует | `live(h)` перед `GetAbsOrigin()` в `Spirit.finishStomp`, `IsServer()`/null/alive guards в `modifier_wc_et_fall`; подтверждено правило автора: пол ломает ТОЛЬКО стомп Astral Spirit, Earth Splitter — никогда | R8 `12_OPEN_QUESTIONS.md`: контактный дух и итоговое время топотов; L3 `GetGroundPosition` над отключённым `func_brush` |
| 4 | **Ancient Apparition** | Соответствует | `sm.wcUntameable=true` на снеговике, CP1 радиуса Ice Vortex, исправлена сигнатура `Driver.think` и очистка `crystalNovaFx`; `boneChillColdFeetEnabled=false` соответствует R8 (`12_OPEN_QUESTIONS.md`: не возвращать автоматически) | R8 `12_OPEN_QUESTIONS.md`: Bone Chill/Cold Feet и фактическая дальность; L3 проверка `ancient_ice_vortex.vpcf` и `Hero_Crystal.CrystalNova` |
| 5 | **Jakiro** | Соответствует | Защита от перекрытия `diveActive`/`sweeping`, сброс `wcBusy` при неуспешном переходе, nil-guard `CreateUnitByName` | R8 `12_OPEN_QUESTIONS.md`: геометрия и скорость оборота; L3 проверка `invoker_ice_wall.vpcf` и `jakiro_dual_breath_*` |
| 6 | **Enigma** | Соответствует | `e.wcUntameable=true` для Эйдолонов | R8 `12_OPEN_QUESTIONS.md`: величины обратного поля; L3 проверка `enigma_blackhole.vpcf` (22s loop) и `enigma_gravity_effect.vpcf` |
| 7 | **Razor** | Соответствует | `g.wcUntameable=true` для генераторов, `cleanupEntity=false` в `objects:registerObject`, `st.recoveryActive` guard в `castArcLightning`; нет `Eye of the Storm` | R8 `12_OPEN_QUESTIONS.md`: ступени восстановления и цепей; L3 проверка `razor_plasmafield.vpcf` и `stormspirit_ball_lightning.vpcf` |
| 8 | **Mirror Copies (Финал)** | Соответствует | `isComplete` проверяет `pendingSpawns`, `FIND_UNITS_EVERYWHERE` в `collectMirrorSummons`, `copy.wcUntameable=true`, маппинг `wc_brew_*` и исключение `wc_jaunt`/`wc_lasso_release`; экстренное спасение 1/забег НЕ действует в финале (`80cc7bb`) | R8 `12_OPEN_QUESTIONS.md`: технический антиэксплойт финала и пробные множители копий (120%/115%/+5 п.п.) |

---

## 3. 9 активных семейств обычных стычек (`04_ENCOUNTERS/*.md`)

| # | Семейство | Статус R8 (L1/L2) | Подтверждённые исправления / Заметки |
|---|---|---|---|
| 1 | **Walrus (Моржогры)** | Соответствует | Полная реализация вместо `meepo` (`walrus_small` приручаемый, `walrus_large` 6–8 прыгунов, `wcUntameable=true`, 4.0с дуга, TestTools, L2 тест); `meepo` сохранён как отложенный |
| 2–9 | **Wolves, Spirits, Trolls, Stone, Birds, Bears, Mechanical, Forest** | Соответствует | Фильтр `IsInvulnerable`/`IsOutOfGame` в `encounters/common.lua`, отмена Voodoo при `healer.wcTamed` в `trolls.lua`, CC-guard до списания одноразового броска шишки в `forest.lua`, настраиваемое масштабирование HP/атак по слоту (`density_cfg.lua` `[Э]`) |

---

## 4. Игровые системы (`01_GAME_FLOW.md`, `02_PROGRESSION.md`, `06_ITEMS_AND_GIFTS.md`, `07_NPC_AND_TOURNAMENT.md`)

| Система | Статус R8 (L1/L2) | Подтверждённые исправления | Открытые точки R8 (`12_OPEN_QUESTIONS.md`) |
|---|---|---|---|
| **Экономика и бонус без смертей** | Соответствует | `+15%` бонус команды за бой без смертей (`run.lua`, `economy.lua`, `progression.lua`, `addon_game_mode.lua`) | Точные пороги звёзд и степень роста HP/атак |
| **Сердца, респавн, вайп** | Соответствует | `IsNull()` guards в `tick()`, сброс `h.deathPlace=nil` при респавнах, ограничение вызова `R.wipe` в `addon_game_mode.lua` фазой `fight`, отключение экстренного спасения 1/забег в финале | Недостаток золота для персональных штрафов и восстановление при полном вайпе |
| **NPC и передышки** | Соответствует | Сброс `mephistoOffers` в 1/4/7 стычках, запрет `extract` негативных сокетов, проверка `maxSockets` + `Snowflakes.applyToHero` в `escrowMasterItem`, закрыт эксплойт сброса `ogreSwapUsed` в `startOgreTrial`, заморозка `bm.brewAt` в `freezeRest` | Проверка последней торговой стадии |
| **Турнир (Акт II) и Эвакуация** | Соответствует | Очистка триалов и rest NPC перед стартом дуэлей; продвижение кампании при обрыве дуэли и rest/shop при пропуске `act1_minigame` (`829d2ea`); скорость гряволов **400 u/s** (`829d2ea`) | Бонусы/награды турнира, физика усилия нескольких гряволов, веса AI Director выбора выхода |

---

## 5. Закрытые решения автора и аудит снежинок (253 активных ключа)

- **Белый список Chen (`829d2ea`):** `pack_common.lua` разрешает приручение `troll_healer` и мелких обычных крипов (`walrus_small`), но жёстко блокирует `clockwerk`, `bear_large`, `troll_net`, `golem_granite`, `wildwing_ripper`, `walrus_large` (+ капитанов, боссов, снеговика AA, Эйдолонов, генераторы, Mirror Copies). Покрыто L2 тестом в `check_r6_systems.lua`.
- **Множители Mirror Copies (`829d2ea`):** `Mirror.computeCopyMultipliers(teamHearts)` в `winter/ai/mirror_copies.lua` применяет `120% HP` и `115%` обычного урона + `+5 п.п.` к каждому за каждое оставшееся сердце команды с фиксацией при создании. Покрыто L2 тестом в `check_r6_systems.lua`.
- **Эвакуация (`829d2ea`):** скорость полного перетаскивания гряволами установлена в `400 u/s` (`evacuation.lua`, `wc_evacuation.lua`, `check_r6_systems.lua`, `check_pkg5_greevils.lua`, `check_evacuation_r7.lua`).
- **Дефекты героев/боссов/NPC (`7d104f9`):** Brewmaster `B.filterDamage` (приоритет `shellState`, само-`HPLOSS`, `NON_LETHAL`), Batrider `wc_salvo` радиус `+ batrider_6` и блокировка `wc_airraid` при боссовом обратном лассо, Silencer двухфазный `self.words` с повторной проверкой `enemy(u)`, Elder Titan `F.restoreAll` с `FindClearSpaceForUnit` и очисткой `modifier_wc_et_fall`, Razor `nextRecoveryAt`, Jakiro динамическое масштабирование сегментов кольца, Treant `HealthBarPips=6` на `npc_winter_enchanted_tree`, Phoenix egg зажим вражеских атак до `1` в `SetDamageFilter` и провал триала при смерти яйца.
- **Снежинки 0-gift и базовые хуки (`1aa3d6c` + текущий срез):** из 253 активных снежинок дополнительно подключены **43 базовых хука**:
  - `1aa3d6c`: 6 нативных КД в `gifts.lua` (`pudge_3`, `puck_3/9/14`, `faceless_void_13`, `wisp_6`) и 15 нативных уронов в `SetDamageFilter` (`puck_1/11`, `lich_1/12`, `techies_1/8/11`, `sven_1`, `primal_beast_13/14`, `wisp_4`, `batrider_5/13`, `juggernaut_1`, `templar_assassin_11`).
  - Текущий срез (`UNVERIFIED_L3`): 7 нативных уронов в `SetDamageFilter` (`templar_assassin_5`, `pudge_4`, `earth_spirit_1/9`, `brewmaster_5` с масштабированием `1/duration`, `drow_ranger_11`, `faceless_void_9` с защитой `_wcTimeLockLandingActive`) и 15 нативных длительностей/станов в `SetModifierGainedFilter` (`lich_9`, `primal_beast_12/15`, `lycan_6/9`, `pudge_9/13`, `juggernaut_12`, `puck_8/13`, `faceless_void_12`, `sven_2`, `techies_10`, `earth_spirit_6`, `batrider_14`).
  - Историческая таблица R7 больше не отражает текущий остаток. В work/r8-jan подключены нативные параметры через modifier_wc_snowflakes с передачей клиенту. Для Cinder Brew используется total_ignite_damage вместо надбавки за тик. Проверка нативного чтения параметров, талантов и Shard остаётся UNVERIFIED_L3.
  - 4365b14–0a9968a (L1/L2). Brewmaster №9–15, Earth Spirit №2/3/5/7/14, Io №1/2/3/5, Techies №14–15, Primal Beast №11, Pudge №8/12, Lycan №4/5/10, Lich №2 и Chen №2. С 15fbbb7 при G4 №12–13 применяются к оболочкам, №14–15 зависят от чтения duration и КД скрытого Split в движке. Цикл 10 с, без переноса статов юнитов на заклинания.
  - Приёмка в Dota. Проверить два независимых маршрута Shuriken только от отмеченной прямой цели, один рикошет при единственной цели по Package 9. Проверить разворот и получателя реального урона Grip. Для Io проверить индивидуальный Bloodlust и исключение ауры, вторичных целей и повторной передачи. Сверить HUD после установки и снятия снежинок. G4 BH, lich_11 и techies_5 для G2 требуют решения владельца. Обычный Tazer получает bonus_ms (f100851).
  - Io, частично. Портал для обратного хука, сферы Puck, стрел Multishot, торнадо Brew и импульсов Tazer. L2 проверяет остаток пути, повтор callback и удаление пары. В Dota проверить CP цепи, выход Pudge и события завершения отрезка. Добавлены маршруты Shuriken, Hurl Boulder, Sven с и без Scepter, ручного Chain Frost, выстрелов Bane и Phase Shift, синтеза cold. L2 проверяет повторный выпуск с той же целью и отбрасывание старого callback. Открыты нативные снаряды, автоатаки и необработанные Lua-траектории. Адаптеры tracking отслеживают полёт при наличии пары на старте.
