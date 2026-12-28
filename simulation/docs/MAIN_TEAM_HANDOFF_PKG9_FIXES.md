# Handoff основной команде: Пакет 9 — Иммунитет боссов к CC/замедлениям (§3, §3.1, §4) и fail-closed приручение Chen (§5, §5.1)

- **Ветка Simulation Lab:** `experiment/wc-simulation` (HEAD до правок: `51c5ec79b7753d3641f7d5838b181c3cf2a544ea`)
- **База diff (основная ветка Package 9):** `origin/dev/r7-pkg9-dec28` (`d58e54fd551673092050b484c015ebe914bcceda`)
- **Патч:** [`simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch`](../patches/pkg9_boss_cc_and_chen_tame_fix.patch) (17 298 байт, без BOM, проверен `git apply --check --reverse` -> `exit=0`)
- **Регрессионный тест:** [`simulation/lua/check_boss_cc_and_chen_tame.lua`](../lua/check_boss_cc_and_chen_tame.lua) (`passed=7 failed=0`)
- **Изменённые игровые файлы (3 основных + 3 обновлённых L2-теста):**
  1. `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/boss_immunity.lua`
  2. `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/pack_common.lua`
  3. `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/chen.lua`
  4. `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/check_drow_vertical_r7.lua` (обновлён под §3)
  5. `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/check_chen_ta_r7.lua` (обновлён под §5.1)
  6. `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/check_pkg9_bosses_b.lua` (обновлён под §3.1)
- **Файлы боссов, проверенные без правок:**
  - `winter/bosses/ogre_duo.lua:364` — уже передаёт точного кастера `brute` (`npc_winter_ogre_brute`) на цель `mage` (`npc_winter_ogre_frostmage`).
  - `winter/bosses/razor.lua:639` — уже передаёт точного кастера `st.boss` (`npc_winter_razor_boss`) на цель `st.boss` (`npc_winter_razor_boss`).

---

## 1. Резюме исправлений

### §3 — Полный иммунитет 7 главных боссов (8 unit definitions) ко ВСЕМ видам CC, включая замедления передвижения и атаки
- Из `BossImmunity.ALLOWED_NON_CC_MODIFIERS` перенесены в `BossImmunity.BLOCKED_MODIFIERS` **все 12 slow-модификаторов** из аудита:
  - `modifier_wc_poison_slow`, `modifier_wc_slow3`, `modifier_pudge_rot_slow`, `modifier_wc_rot_slow_bonus`, `modifier_wc_rockslow`, `modifier_drow_ranger_frost_arrows_slow`, `modifier_wc_frost_arrow_slow_bonus`, `modifier_wc_drow_hypothermia_slow`, `modifier_item_skadi_slow`, `modifier_shivas_guard_blast`, `modifier_chen_penitence`, `modifier_wc_proxy_slow`
- Дополнительно в `BLOCKED_MODIFIERS` добавлены нативные замедления передвижения/атаки (`modifier_item_diffusal_blade_slow`, `modifier_item_orb_of_venom_debuff_slow`, `modifier_item_orb_of_frost_debuff`, `modifier_item_orb_of_corrosion_debuff`, `modifier_crystal_maiden_crystal_nova`, `modifier_lich_frost_nova_slow`, `modifier_ursa_earthshock`, `modifier_viper_poison_attack_slow`, `modifier_viper_corrosive_skin_slow`, `modifier_enchantress_untouchable_slow`).
- В `BLOCKED_TOKENS` добавлены `"slow"` и `"leash"`; проверено, что ни один модификатор в `ALLOWED_NON_CC_MODIFIERS` и `BOSS_SELF_STATE_MODIFIERS` не содержит `"slow"` или `"leash"`.
- Сохранены не-CC дебаффы (урон, DoT, снижение брони/маг. сопротивления, метки/треки, проклятия, снижение регенерации): `modifier_desolator_buff`, `modifier_slardar_amplify_damage`, `modifier_bounty_hunter_track`, `modifier_wc_poison`, `modifier_wc_poison_dot`, `modifier_wc_poison_vuln`, `modifier_wc_bat_burn`, `modifier_item_spirit_vessel_damage`, `modifier_silencer_int_steal`, `modifier_silencer_brain_drain`, `modifier_silencer_glaives_of_wisdom_debuff`, `modifier_rubick_fade_bolt_debuff`, `modifier_wc_et_order_body`, `modifier_wc_et_order_spirit`, `modifier_drow_ranger_marksmanship_aura_bonus`, `modifier_wc_drow_hypothermia`.
- `modifier_wc_boss_cc_immune:CheckState()` **не изменялся** (без `MAGIC_IMMUNE`, `DEBUFF_IMMUNE`, `UNSLOWABLE`); блокировка выполняется слоем 1 (`filterModifierGained`) и слоем 2 (`sweepHostileCC`).

### §3.1 — Два строго проверенных по исходникам исключения
- `modifier_wc_ogre_duo_stun` и `modifier_wc_razor_overload_stun` **удалены** из безусловного `BOSS_SELF_STATE_MODIFIERS`, перенесены в `SOURCE_VERIFIED_EXCEPTION_MODIFIERS` и добавлены в `BLOCKED_MODIFIERS`.
- Проверка `isSourceVerifiedBossException(modName, parent, caster)` выполняется **до** общего same-team bypass:
  - `modifier_wc_ogre_duo_stun` разрешён **ТОЛЬКО** когда `parent == npc_winter_ogre_frostmage` И валидный `caster == npc_winter_ogre_brute`.
  - `modifier_wc_razor_overload_stun` разрешён **ТОЛЬКО** когда `parent == npc_winter_razor_boss` И валидный `caster` — `npc_winter_razor_boss` или `npc_winter_razor_generator`.
  - Любая попытка наложить их героем, предметом, саммоном, `nil`/`-1`/уничтоженным кастером, другим боссом той же команды (например, `razor -> frostmage` или `brute -> razor`) или на другого босса **блокируется**.
- В `classifyInterruptCC` оба исключения возвращают `nil` (это внутренние механики боссов, не прерывания героев).

### §4 — Mirror Copies получают обычный геройский CC
- `BossImmunity.INCLUDE_MIRROR_COPIES = false` сохранён без изменений.
- Mirror Copies (`u.wc == "mirror_copy"`, даже при `boss = true` и `wcCategory = "boss"`) получают оглушения, замедления передвижения/атаки, руты, безмолвие, разоружение, хекс, циклон, отбрасывания, leash и т. д. в обычном режиме героя.

### §5 и §5.1 — Fail-closed белый список приручения Chen (`wc_tame`), независимый от CC-иммунитета боссов
- В `winter/boss_immunity.lua` добавлены:
  - `BossImmunity.TAMEABLE_CATEGORIES = { small = true, medium = true }`
  - `BossImmunity.UNIT_TAME_CATEGORY` — полная классификация **всех 67/67** определений юнитов из `scripts/npc/npc_units_custom.txt` (сверена с `npc_units_custom.txt`, `winter/run.lua`, `winter/combat.lua` и всеми 7 файлами `winter/encounters/*.lua`).
  - `BossImmunity.getUnitTameCategory(unit)` — приоритетная проверка флагов (`mirror_copy`/`wcSparringBot`/`wcDuelist`, `wcPractice`/`wcDummy`/`wcGuardianGolem`, `boss`/`winterBoss`/`wcCategory=="boss"`/`IsBoss()`, `IsRealHero()`/`IsHero()`, `captain`/`elite`/`wcCategory`/`wcRole`), затем lookup по `UNIT_TAME_CATEGORY`, иначе `"unknown"` (fail-closed).
  - `BossImmunity.isTameableByChen(unit, caster)` — дополнительно отклоняет `nil`/null, мёртвых, `wcTamed`, `not winterFoe`, союзников (`team == caster team`), `IsAncient()`, `IsBuilding()`, `IsIllusion()`, `IsSummoned()`, `IsConsideredHero()`; разрешает **только** `TAMEABLE_CATEGORIES[cat] == true`.
- В `winter/pack_common.lua`:
  - Добавлен `X.canTame(u, caster)` -> прямой делегат `BossImmunity.isTameableByChen(u, caster)`.
  - `X.ordinary(u)` усилен против `boss`, `winterBoss`, `mirror_copy`, `duelist`, `sparring_bot`, `practice`, `dummy`, `guardian_golem`, `captain`, `elite`, `boss_summon`, `special_npc`, `IsHero()`, `IsRealHero()`, `IsAncient()`, `IsBuilding()`, `wcTamed` (при этом сохранена обратная совместимость для безымянных моков `check_pack.lua:14` и `npc_winter_creep` в `check_pkg61_boss_cc_immunity.lua:861`).
- В `winter/chen.lua`:
  - `BossImmunity.isTameableByChen` проверяется **И** в `tame:CastFilterResultTarget(u)` (отбор цели, ошибка `"Можно приручать только малых и средних крипов"`), **И** непосредственно перед сменой команды/владельца в `wc_tame` (выполнение, с возвратом КД и маны).
  - Проверены остальные способности/дары Chen (`wc_pen`, `wc_favor`, `chen_hand_of_god`, Gift 2 увеличение капа `C.base -> C.max` и ветеранство) — обходов приручения нет.

---

## 2. Полная таблица классификации всех 67 юнитов (`npc_units_custom.txt`)

| Категория | Разрешено `wc_tame` | Столкновение / роль | Точные имена юнитов |
| :--- | :---: | :--- | :--- |
| `small` (11) | **ДА** | #1 Wolf (`wolf`, `vhoul`), #2 Ghost (`ghost`), #3 Trolls (`troll_melee`), #4 Stone (`golem_stone`), #5 Winged (`wildwing_small`), #6 Bears (`bear_small`), #7 Meepo (`meepo`), #8 Mechanical (`gaoler`), #9 Forest (`pinecone`, `mushroom`) | `npc_winter_wolf`, `npc_winter_vhoul`, `npc_winter_ghost`, `npc_winter_troll_melee`, `npc_winter_golem_stone`, `npc_winter_wildwing_small`, `npc_winter_bear_small`, `npc_winter_meepo`, `npc_winter_gaoler`, `npc_winter_pinecone`, `npc_winter_mushroom` |
| `medium` (8) | **ДА** *(см. вопросы ниже)* | #1 Wolf (`alpha`), #2 Ghost (`wraith`), #3 Trolls (`troll_healer`, `troll_net`), #4 Stone (`golem_granite`), #5 Winged (`wildwing_ripper`), #6 Bears (`bear_large`), #8 Mechanical (`clockwerk`) | `npc_winter_alpha`, `npc_winter_wraith`, `npc_winter_troll_healer`, `npc_winter_troll_net`, `npc_winter_golem_granite`, `npc_winter_wildwing_ripper`, `npc_winter_bear_large`, `npc_winter_clockwerk` |
| `captain` (9) | **НЕТ** | Капитаны всех 9 обычных столкновений | `npc_winter_blood` (#1), `npc_winter_prophet` (#2), `npc_winter_troll_thief` (#3), `npc_winter_tiny` (#4), `npc_winter_hawk_main` (#5), `npc_winter_ursa` (#6), `npc_winter_megameepo` (#7), `npc_winter_tinker` (#8), `npc_winter_hoodwink` (#9) |
| `boss` (8) | **НЕТ** | 7 главных боссов (8 unit defs) | `npc_winter_ogre_brute`, `npc_winter_ogre_frostmage`, `npc_winter_treant_boss`, `npc_winter_elder_titan_boss`, `npc_winter_aa_boss`, `npc_winter_jakiro_boss`, `npc_winter_enigma_boss`, `npc_winter_razor_boss` |
| `boss_summon` (11) | **НЕТ** | Саммоны боссов/капитанов, постройки и снаряды | `npc_winter_treant_ent`, `npc_winter_enchanted_tree`, `npc_winter_et_spirit`, `npc_winter_aa_snowman`, `npc_winter_enigma_eidolon`, `npc_winter_enigma_greater_eidolon`, `npc_winter_razor_generator`, `npc_winter_hawk_minion`, `npc_winter_meepo_hole`, `npc_winter_cog_proj`, `npc_winter_missile_proj` |
| `special_npc` (20) | **НЕТ** | NPC хаба/лавки/событий, устаревшие/служебные пропы | `npc_winter_greevil`, `npc_winter_old_year`, `npc_winter_merchant_west`, `npc_winter_merchant_east`, `npc_winter_merchant_bottom`, `npc_winter_npc_master`, `npc_winter_npc_oracle`, `npc_winter_npc_mephisto`, `npc_winter_npc_yaykin`, `npc_winter_npc_timber`, `npc_winter_npc_ogre_magi`, `npc_winter_npc_phoenix`, `npc_winter_phoenix_egg`, `npc_winter_snow`, `npc_winter_ice`, `npc_wc_target`, `npc_wc_gust_ice`, `npc_wc_sticky_visual`, `npc_wc_practice`, `npc_wc_ball` |
| `mirror_copy` / `hero` / `unknown` | **НЕТ** | Копии героев, герои, любые будущие/неопределённые имена (fail-closed) | Любой `wc="mirror_copy"`, `wcSparringBot`, `wcDuelist`, `IsRealHero()`, `IsHero()`, любой незарегистрированный `unitName` |

*Примечание по проверке `ConsideredHero = 1` в `npc_units_custom.txt`:* флаг выставлен ровно у 9 юнитов (8 главных боссов + `npc_winter_old_year`) — ни у одного из 19 `small`/`medium` крипов его нет.

---

## 3. Предлагаемое дополнение в `Winter_Coop_Knowledge_Base.md`

```markdown
### §17.X Иммунитет главных боссов к контролю и замедлениям, Mirror Copies и приручение Chen (Dec 28 Addendum)
1. **§3 — 7 главных боссов (8 unit definitions):** `ogre_brute`, `ogre_frostmage`, `treant_boss`, `elder_titan_boss`, `aa_boss`, `jakiro_boss`, `enigma_boss`, `razor_boss` полностью невосприимчивы к любым видам контроля от героев, саммонов и предметов, включая оглушения, **замедления передвижения и атаки**, руты, безмолвия, разоружения, сон, страх, провокации, насильственное перемещение/отбрасывания/стягивания, хекс, циклон и leash. Урон, DoT, снижение брони/маг. сопротивления, метки и проклятия без CC-эффекта продолжают работать. Блокировка выполняется на уровне фильтра `SetModifierGainedFilter` и runtime sweep (`modifier_wc_boss_cc_immune` не выдаёт `MAGIC_IMMUNE`/`DEBUFF_IMMUNE`/`UNSLOWABLE`).
2. **§3.1 — Ровно два исключения из иммунитета боссов:**
   - `modifier_wc_ogre_duo_stun` разрешён на `npc_winter_ogre_frostmage` ТОЛЬКО от `npc_winter_ogre_brute` (внутренняя механика дуэта).
   - `modifier_wc_razor_overload_stun` разрешён на `npc_winter_razor_boss` ТОЛЬКО от `npc_winter_razor_boss` или `npc_winter_razor_generator` (поломка занятого генератора).
3. **§4 — Mirror Copies:** финальные зеркальные копии (`wc="mirror_copy"`) НЕ являются рейдовыми боссами по CC (`INCLUDE_MIRROR_COPIES = false`) и получают обычный геройский контроль с учётом своих способностей, предметов и сопротивления эффектам.
4. **§5 / §5.1 — Приручение Chen (`wc_tame`), независимое от CC-иммунитета:** использует строгий fail-closed белый список `BossImmunity.UNIT_TAME_CATEGORY` (`TAMEABLE_CATEGORIES = { small = true, medium = true }`). Капитаны всех 9 столкновений, все 7 главных боссов, все Mirror Copies, саммоны боссов/капитанов, постройки/снаряды, спец-NPC и любые незарегистрированные/неизвестные юниты приручению не подлежат ни без Gift 2, ни с Gift 2.
```

---

## 4. Вопросы для решения владельца

### A. Смешанные/пограничные дебаффы (текущий статус в патче — без односторонних финальных решений!)
| Модификатор | Текущий статус в патче | Причина / что уточнить у владельца |
| :--- | :--- | :--- |
| `modifier_drow_ranger_frost_arrows_slow` | **Заблокирован** (в `BLOCKED_MODIFIERS`) | Базовое замедление + связь с бонусным уроном/стаками Hypothermia; подтвердить полный блок на боссах или разделение на урон vs slow. |
| `modifier_pudge_rot_slow` | **Заблокирован** (в `BLOCKED_MODIFIERS`) | Нативный Rot в Dota 2 совмещает замедление и тикающий урон; подтвердить, нужен ли отдельный non-CC DoT на боссах (в `second_pudge.lua` доп. урон/облако живут отдельно). |
| `modifier_item_skadi_slow` | **Заблокирован** (в `BLOCKED_MODIFIERS`) | Смешанный предмет: замедление MS/AS + снижение лечения/регена. Нужен ли на боссах только heal reduction без slow? |
| `modifier_shivas_guard_blast` | **Заблокирован** (в `BLOCKED_MODIFIERS`) | Смешанный предмет: замедление MS/AS + снижение лечения + маг. усиление урона. Нужны ли не-CC компоненты на боссах? |
| `modifier_chen_penitence` | **Заблокирован** (в `BLOCKED_MODIFIERS`) | Смешанная способность: замедление врага + бонус AS союзникам, атакующим цель (урон `wc_pen` через `X.hurt` продолжает проходить). Сохранять ли бафф AS для союзников без slow? |
| `modifier_batrider_sticky_napalm` | **Временно оставлен разрешённым** (`ALLOWED_NON_CC_MODIFIERS`) | Смешанный эффект: стаки бонусного урона (ключевой DPS Batrider) + замедление MS/поворота. Заблокировать целиком или разделить на чистый бонус-урон без slow? |
| `modifier_wc_dilate` | **Временно оставлен разрешённым** (`ALLOWED_NON_CC_MODIFIERS`) | Faceless Void Time Dilation: смешанный эффект (заморозка КД/DoT + замедление MS/AS). Нужен ли блок slow-компоненты на боссах? |
| `modifier_silencer_curse_of_the_silent` | **Временно оставлен разрешённым** (`ALLOWED_NON_CC_MODIFIERS`) | Смешанный эффект: DoT + замедление MS (в актуальной Dota 2 = Arcane Curse). Оставить DoT или заблокировать целиком? |
| `modifier_silencer_arcane_curse` | **Временно оставлен разрешённым** (`ALLOWED_NON_CC_MODIFIERS`) | Смешанный эффект: DoT + замедление MS (также явно проверяется в `check_pkg61_boss_cc_immunity.lua:740`). |
| `modifier_silencer_last_word` | **Временно оставлен разрешённым** (`ALLOWED_NON_CC_MODIFIERS`) | Таймер урона/триггер; сама часть disarm (`modifier_silencer_last_word_disarm`) уже жёстко заблокирована. |
| **`modifier_wc_gas`** | **Заблокирован** *(перенесён в `BLOCKED_MODIFIERS` после Red-Team аудита §13)* | В коде `winter/combat.lua:124-129` этот модификатор реализует **ТОЛЬКО `MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE`** (`-self:GetStackCount()`), сам урон облака Pudge наносится отдельно! Заблокирован по §3; подтвердить, если владелец хочет явное исключение. |

### B. Пограничные `medium`-юниты со способностями для приручения Chen (`UNIT_TAME_CATEGORY`)
В реальном коде (`TestTools` `category="medium"` + `combat.lua` без флага `captain`) следующие 4 юнита помечены как `medium`, но обладают сильными способностями — подтвердить, должны ли они оставаться приручаемыми:
1. `npc_winter_wildwing_ripper` (`winged.lua:418`: `category="medium"`, `combat.lua:159`: `wcRole="caster"`, капитан комнаты — `npc_winter_hawk_main`): поддерживает преследующее **Tornado**. *(В предварительных заметках упоминался в ряду капитанов; в коде не капитан.)*
2. `npc_winter_troll_healer` (`trolls.lua:826`: `category="medium"`, модель `n_creep_forest_troll_high_priest.vmdl`): поддерживает **Voodoo Restoration**.
3. `npc_winter_troll_net` (`trolls.lua:833`: `category="medium"`, `combat.lua:158`: `wcRole="caster"`): бросает **AoE-сетку (root)**.
4. `npc_winter_golem_granite` (`stone.lua:557`: `category="medium"`): при смерти **распадается на 2 каменных големов**.

### C. Ужесточение `pack_common.X.ordinary(u)`
- Сейчас `chen.lua` и `X.canTame(u)` используют строго fail-closed `BossImmunity.isTameableByChen(u)`, а `X.ordinary(u)` (используется в `pack_beast.lua` и `second_pudge.lua`) усилен против всех запрещённых категорий, но пока пропускает безымянные моки `check_pack.lua:14` и `npc_winter_creep` из `check_pkg61_boss_cc_immunity.lua:861`. Подтвердить переход `X.ordinary(u)` на строгий `X.canTame(u)` после обновления этих двух тестов на реальное имя крипа (например, `npc_winter_wolf`).

---

## 5. Обновлённые L2-тесты основной команды (включены в патч!)

При запуске `tools/run_validators.ps1` на worktree с полным патчем:
- **`L1_STATIC`: PASS** (`0 FAIL, 1 pre-existing WARN, 12 PASS` + `L1_MODIFIER_API_CONTRACT: PASS`).
- **`L2_MOCK_LUA`: PASS (`98 PASS, 1 WARN, 0 FAIL`)** — 3 устаревших ассерта обновлены под новые правила владельца (§§3, 3.1, 5.1) и включены в `pkg9_boss_cc_and_chen_tame_fix.patch`:
  1. `winter/check_drow_vertical_r7.lua:1092,1095` — перенесены на `BLOCKED_MODIFIERS` (`modifier_wc_frost_arrow_slow_bonus`, `modifier_wc_drow_hypothermia_slow`), при этом `modifier_wc_drow_hypothermia` оставлен в `ALLOWED_NON_CC_MODIFIERS`.
  2. `winter/check_chen_ta_r7.lua:651` — вымышленное имя `"npc_wc_creep_tame"` заменено на реального малого крипа `"npc_winter_wolf"` (§5.1 fail-closed).
  3. `winter/check_pkg9_bosses_b.lua:710-738` — 5 чистых self-state модификаторов проверяются в `BOSS_SELF_STATE_MODIFIERS`, а 2 исключения §3.1 (`modifier_wc_ogre_duo_stun`, `modifier_wc_razor_overload_stun`) проверяются в `SOURCE_VERIFIED_EXCEPTION_MODIFIERS` с точными парами и негативными спуфинг-кейсами (`nil`, hero).

---

## 5.1. Дополнительный подтверждённый баг основной игры (найден аудитом 18 героев §7)

- **Файл:** `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/mages.lua:204-242, 536` (**Puck — `wc_orb` / `wc_jaunt`**).
- **Суть бага:** `wc_jaunt:SetActivated(m.orb ~= nil)` вызывается **только** в `P.sync(m, h)` (при инициализации/синхронизации даров), но **НЕ** вызывается при запуске `wc_orb` (`OnSpellStart`) и при завершении/истечении сферы (`m.orb = nil`). В результате в живом бою `wc_jaunt` остаётся в неактивном состоянии (`IsActivated() == false`) после запуска сферы!
- **Рекомендуемое исправление для основной команды (2 строки в `winter/mages.lua`):** вызывать `jaunt:SetActivated(true)` при создании `m.orb` и `jaunt:SetActivated(false)` при обнулении `m.orb`.
- **Статус в Simulation Lab:** помечено явным тегом `[SIM_SHIM_FOR_WINTER_BUG]` в `simulation/lua/s2_adapter.lua` (не правим `winter/mages.lua` молча, чтобы не расходиться с основной веткой до подтверждения основной команды).

---

## 5.2. Дополнительный подтверждённый баг основной игры (найден zero-shot бенчмарком Package 9)

- **Файл:** `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/encounters/meepo.lua:221` (**Meepo — обход `liveCap` при спавне из нор**).
- **Суть бага:** `meepo_from_hole` спавнится напрямую через `EM:spawnUnit` с `{ category = "ordinary", role = "meepo_from_hole" }` **в обход `liveCap = 120`** (и не учитывается как `summonedSpawned`), в результате чего в Act III количество одновременных врагов на арене достигает **`145–173`** при установленном верхнем пределе `120` (`pkg9_zeroshot_benchmark.json`).
- **Рекомендуемое исправление для основной команды:** проверять `liveCap` (или лимит `summonedCap` из `density_cfg.lua`) перед спавном `meepo_from_hole` и помечать его соответствующей категорией учёта бюджета.

---

## 6. Команды применения и проверки (для основной команды)

```powershell
# 1. Применить патч на ветке Package 9 (dev/r7-pkg9-dec28 или интеграционной ветке)
git apply simulation/patches/pkg9_boss_cc_and_chen_tame_fix.patch

# 2. Запустить регрессионный тест поручения §§3, 3.1, 4, 5, 5.1 и единый валидатор
C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe simulation\lua\check_boss_cc_and_chen_tame.lua
powershell -ExecutionPolicy Bypass -File tools\run_validators.ps1
```

## 7. Статус 4 уровней проверки
- `L1_STATIC`: **PASS** (`0 FAIL, 1 WARN, 12 PASS` + `L1_MODIFIER_API_CONTRACT: PASS`).
- `L2_MOCK_LUA`: `check_boss_cc_and_chen_tame.lua`: **7/7 PASS**; `tools/run_validators.ps1`: **98 PASS, 1 WARN, 0 FAIL**.
- `L3_ENGINE_TECH`: **NOT RUN** (не запускались Dota 2/Steam/Workshop Tools; требует проверки в живом клиенте Source 2, особенно `IsRealHero()`/`IsHero()` на Mirror Copies и фактического срабатывания `SetModifierGainedFilter` на нативных slow-модификаторах).
- `L4_AUTHOR_PLAYTEST`: **NOT RUN** (только владелец после интеграции патча).
