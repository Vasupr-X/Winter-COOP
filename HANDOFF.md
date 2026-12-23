# Winter Coop • integration/winter-test

Начальная точка разработки объединяет игровую сборку R1 (afa7ebd) и базу знаний R6 с исследованием ИИ (6659692). Слияние меняет документацию. Игровые файлы соответствуют R1.

## Инструкции для агентов

Начинай с [индекса документации](docs/INDEX.md). При расхождениях используй источники в таком порядке:

1. Последние прямые указания владельца проекта.
2. [Актуальная спецификация Winter Coop, R6](Winter_Coop_Knowledge_Base.md).
3. Техническая документация и результаты тестирования Winter Coop.
4. [Исследование ИИ](docs/research/Winter_Coop_AI_Research/README.md) и другие справочные материалы.
5. Устаревшие редакции и архивные материалы.

Исследовательские рекомендации требуют отдельного утверждения владельцем, прежде чем стать игровой механикой. Если документация расходится с кодом, зафиксируй расхождение с путём, коммитом и наблюдаемым поведением. Исправление оформляй отдельной задачей.

При исчерпании контекста агент обязан подготовить документ передачи работы. Укажи текущую задачу, выполненные изменения, принятые решения, нерешённые проблемы и точку продолжения. Добавь ветку, коммит и результаты проверок, если они доступны.


## Передача сборки R1

База bf7507c (родитель 6d19002), Treant ee76eb8, Ogre Duo 022b162. Полный состав см. docs/INTEGRATION_R1.txt. Ветка main не менялась.
Сохранены режимы, колизей, Rubick, каталог девяти отдельных испытаний, два босса, база знаний, AI Пуджа-младшего. Универсальная панель заменила узкую панель огров. Контракт и инструкция в docs/DEV_PANEL_CONTRACT.md и docs/WINTER_TEST_R1.md.
Конфликты регистрации, локализации, NPC, событий, dev, check-trace и HANDOFF объединены. Сохранены управление ограми и защищённый перезапуск из fix/ogre-tempo. Дополнения ce0f46d встроены в этот цикл атак. Центр удара остаётся зафиксированным при замахе, повторный нативный cleave не подключён во избежание двойного попадания. Оглушение героев 0,85 с. Уточнены пути пяти эффектов из локального VPK.
Проверены Lua без исполнения, прямые require, KV, JS и сборка Panorama. Движок и игровые самотесты не запускались по требованию автора. Проверить события панели, сетевой размер состояния, управление, визуальную синхронизацию, смену героев, AI и повторный запуск. Предупреждение компилятора Leaked KeyValues blocks 174. В npc_items_custom два прежних повтора ItemKillable.

---

# HANDOFF — Winter Coop

## Предыдущая ветка: `feat/hero-polish-and-pudge-ai` (2026-12-22)

- **Задача:** Комплексная полировка героев, доработка Ogre Duo, переиспользуемый Utility AI Пуджа Младшего и регистрация в `GameRules.WinterTestTools` (по заданию `winter-coop-hero-polish-b8e4ee01.md`).
- **База:** `feat/normal-encounters-all` (`c767dd1`) + перенесённый и исправленный Ogre Duo из `feat/boss-ogre-duo` (`4822b5c`). **В `main` не слито.**
- **Жёсткое исключение:** Rubick (`lab.lua`, `synthesis.lua`, `catalog.lua` и все способности/VFX Rubick) не затрагивался ни одной строкой.
- **Выполненные этапы:**
  - [x] **Lycan (§3):** восстановлен 4-й личный подарок (`wc_lycan_pounce` — Хищный наскок с масштабированием от атаки+силы, сбросом КД при убийстве, напрыгиванием волков и переключаемым авто-кастом в стиле Phantom Rush); исправлено Бешенство (`modifier_wc_rage`) — сохранена атака союзников, устранены рассинхрон урона/анимации, спам приказов и бесконечное залипание на одном союзнике.
  - [x] **Earth Spirit (§4):** Полярность (`wc_gripstone`) обновлена до **7 с (враг) / 5 с (союзник)**; добавлены чёткие раздельные визуалы притягивания и отражения, исправлен `CP2` скорости перехваченных снарядов, убрано списание ручных зарядов Stone Remnant автоатаками.
  - [x] **Primal Beast (§6):** максимальная скорость увеличена на **+200** (`750 -> 950`) с динамическим расчётом базы в `momentum.lua` и движковыми свойствами обхода лимита 550 (`MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT`, `MODIFIER_PROPERTY_MOVESPEED_LIMIT`, `MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE`).
  - [x] **Templar Assassin (§5):** исправлена геометрия материализуемых лучей (`winter/rays.lua`) — слияние близких коллинеарных лучей (`mergeBand=72`, `overlap>=40%`, `maxMergeAngleDeg=18°`) без слияния перекрёстков, боковой разнос и кластерный лимит против «веника», двойные границы стен и маркеры краёв.
  - [x] **Batrider (§8):** удалён легаси-вызов отменённых 5 бутылок `F.children` из `explode()`; полностью переработан визуал воздушной бомбардировки (`wc_salvo`) — падающая физическая модель `batrider_molotov.vmdl`, `batrider_flamebreak.vpcf` (с CP0/CP1/CP2), огненный след, синхронизированные наземные индикаторы AoE (`gyro_calldown_marker.vpcf` + цветные кольца `darkmoon_generic_aoe.vpcf`) с чистой очисткой; в `modifier_wc_flightfire` добавлен обход лимита скорости 550.
  - [x] **Drow Ranger и снеговики (§7):** аудит подтвердил, что `npc_wc_practice` — манекен (`dummy_large.vmdl`), а утверждённая механика снеговика принадлежит 1-му подарку Drow Ranger (KB §3.9.1); исправлена 3-ступенчатая сборка снеговика (нижний шар → средний шар → полный `frostivus_snowman.vmdl`), длительность заморозки увеличена с `1.5 с` до `3.0 с`, добавлен эффект разрушения снега (`snowball_summon_aoe_snow_burst.vpcf` + `tusk_snowball_destroy.vpcf`) при окончании заморозки.
  - [x] **Точечный аудит остальных героев (§10):** исправлено бесплатное применение активных предметов с манакостом у Lich под «Жизненной маной» (`gifts.lua`, `companions.lua`), исправлена длительность оглушения союзников от Storm Hammer Sven (50% как и урон по KB §3.2.1), добавлена безопасная проверка `m.bombs` в `pack_tech.lua`.
  - [x] **Ogre Duo (§9):** добавлено оглушение героев от базовой атаки Огра-Громилы (`basicStunDuration=0.85`, синхронизированная точка удара и AoE), убрано дрожание моделей и спам `FaceTowards` через `modifier_wc_ogre_action_lock` и пороговый поворот `>12°`, добавлены окна восстановления после анимаций.
  - [x] **Пудж Младший (§11):** реализован переиспользуемый движок `winter/ai/utility_ai.lua` (скоринг, гистерезис, окно фиксации, порог прерывания, лог решений) и `winter/ai/pudge_junior_ai.lua` (умный Meat Hook с проверкой перекрытия отцом/союзниками и боковым обходом без глобального запрета на отца, уклонение с человеческой задержкой, отход, Rot/Flesh Heap/Dismember, обычные автоатаки, мирное исследование вне боя); убрано прямое управление игроком (`companions.lua`) и добавлена регистрация боевых союзников в `arena.lua` (`registerCombatAlly`) для честного выбора цели врагами без слота игрока.
  - [x] **Универсальные инструменты и проверки (§12–§14):** `winter/hero_polish_test_tools.lua`, `winter/check_hero_polish.lua`, `docs/technical-findings/hero-polish-and-pudge-ai-findings.md`, статическая проверка всех 89 Lua-файлов + KV + JS пройдена (`S`). Игровые проверки в Dota 2 (`U`/`E`/`A`) ожидают локального Codex и автора.

---

## Предыдущая ветка: `feat/normal-encounters-all` (`c767dd1`, 2026-12-22)

- **Задача:** Завершение полного блока из 9 обычных столкновений Winter Coop + интеграция справочной базы Dota 2 (`chore/dota2-reference-kb`, `059d046`) + универсальный тестовый инструментарий (`GameRules.WinterTestTools`).
- **База:** `feat/encounter-mechanical` (`5223e0b`) + merge `chore/dota2-reference-kb` (`059d046`), без слияния в `main`.
- **Статус этапов:**
  - [x] Интеграция справочной базы Dota 2 (`docs/reference/dota2/`, `docs/technical-findings/`) и обновление правил.
  - [x] Ревизия 3 существующих столкновений (Волки, Духи, Механика) + регистрация в `WinterTestTools`.
  - [x] Реализация 6 новых столкновений (Медведи, Тролли, Каменные, Крылатые, Лес, Meepo) + регистрация в `WinterTestTools`.
  - [x] Общая интеграция (`pack_all.lua`, `check_all_encounters.lua`, `npc_units_custom.txt`, `addon_russian.txt`, `addon_game_mode.lua`, `check-trace.cjs`), статические проверки и передача локальному Codex.
- **Документация всех 9 столкновений:** [ENCOUNTER_WOLF.md](docs/ENCOUNTER_WOLF.md), [ENCOUNTER_GHOST.md](docs/ENCOUNTER_GHOST.md), [ENCOUNTER_TROLLS.md](docs/ENCOUNTER_TROLLS.md), [ENCOUNTER_STONE.md](docs/ENCOUNTER_STONE.md), [ENCOUNTER_WINGED.md](docs/ENCOUNTER_WINGED.md), [ENCOUNTER_BEARS.md](docs/ENCOUNTER_BEARS.md), [ENCOUNTER_MEEPO.md](docs/ENCOUNTER_MEEPO.md), [ENCOUNTER_MECHANICAL.md](docs/ENCOUNTER_MECHANICAL.md), [ENCOUNTER_FOREST.md](docs/ENCOUNTER_FOREST.md), [DEV_PANEL_CONTRACT.md](docs/DEV_PANEL_CONTRACT.md), [technical-findings/normal-encounters-findings.md](docs/technical-findings/normal-encounters-findings.md).

---

## Справочная база Dota 2

Начинай с [README](docs/reference/dota2/README.md) и [INDEX](docs/reference/dota2/INDEX.md). Это справочник по Dota 2 и Source 2 для разработки Winter Coop. Открывай только разделы по текущей задаче.

- Модели, частицы, звуки, анимации и другие ассеты сначала ищи в [каталоге ресурсов](docs/reference/dota2/resources/README.md).
- Для сложной механики сначала ищи решения в [техническом справочнике](docs/reference/dota2/technical/) и [индексе исходных Lua-реализаций Valve](docs/reference/dota2/pve/lua_index.csv).
- Для противников, боссов и столкновений используй [архив официальных PvE-ивентов](docs/reference/dota2/pve/MECHANICS.md) как технический референс.
- Перед изменением героя сверь его [стандартные способности](docs/reference/dota2/heroes/), включая innate, Aghanim’s Scepter и Shard.
- При пробеле или расхождении адресно сверь текущие игровые файлы, официальную документацию и, при необходимости, первичные интернет-источники.

Утверждённые решения владельца и [спецификация Winter Coop](Winter_Coop_Knowledge_Base.md) определяют дизайн. Git-коммит показывает фактическую реализацию, а игровой тест подтверждает наблюдаемое поведение конкретной сборки. Проектный опыт записывай в [практические заметки Winter Coop](docs/technical-findings/README.md) отдельно от справочной базы.

---

## Предыдущая ветка: `feat/encounter-mechanical` (`5223e0b`, 2026-12-22)

- **Задачи:**
  1. Серверное ядро универсальной панели разработчика (`winter/test_tools.lua` + контракт Panorama [docs/DEV_PANEL_CONTRACT.md](docs/DEV_PANEL_CONTRACT.md)) без редактирования клиентской Panorama.
  2. Обычное столкновение **Механическая мастерская (§2.3.8)** — Galvanite Gaoler, Clockwerk, Tinker с полной регистрацией в `WinterTestTools`.
- **Обязательный стандарт для будущего контента:** зафиксировано в [AGENTS.md](AGENTS.md), [docs/ENCOUNTER_INFRASTRUCTURE.md](docs/ENCOUNTER_INFRASTRUCTURE.md), [docs/DEV_PANEL_CONTRACT.md](docs/DEV_PANEL_CONTRACT.md) и проектных Skills (`winter-coop-boss`, `winter-coop-verify`).
- **Документация:** [docs/DEV_PANEL_CONTRACT.md](docs/DEV_PANEL_CONTRACT.md), [docs/ENCOUNTER_MECHANICAL.md](docs/ENCOUNTER_MECHANICAL.md).

---

## Базовая ветка инфраструктуры: `feat/encounter-infrastructure` (`86d9cc9`, 2026-12-21)

- **Задача:** Общая программная инфраструктура обычных столкновений и боссов с подготовкой интерфейсов для будущего AI Director (по заданию `winter-coop-encounters-task.md`).
- **Базовый коммит (`main`):** `f38d2b7`
- **Документация интерфейсов:** [docs/ENCOUNTER_INFRASTRUCTURE.md](docs/ENCOUNTER_INFRASTRUCTURE.md)
- **Реализованные модули (`scripts/vscripts/winter/encounters/`):**
  - `events.lua`, `objects.lua`, `boss_phase.lua`, `world_state.lua`, `director_api.lua`, `scripted_controller.lua`, `registry.lua`, `manager.lua`, `check_encounters.lua`.

---

## Предыдущая контрольная точка на `main` (`f38d2b7`, 2026-12-21)
- **Задача:** Аудит 20 героев по Ревизии 2 базы знаний (21.12.2026), разделение `game` / `test` режимов, актуализация ростера до 18 активных героев (+ отложенные Rubick/Bane), расширение системы диагностики.
- **Дата:** 2026-12-21
- **Ветка:** `main`
- **Базовый коммит:** `bc959ff` (`Update Winter Coop knowledge base to revision 2`)
- **Спецификация:** [Winter_Coop_Knowledge_Base.md](Winter_Coop_Knowledge_Base.md) (разделы 3, 4, 5.4, 5.5, 6, 7.5, 9)
- **Полный отчёт аудита и список команд:** [docs/AUDIT_2026-12-21.md](docs/AUDIT_2026-12-21.md)

---

## 1. Подтверждённые решения и жёсткие границы

- **Ростер первой беты — 18 героев.** Rubick и Bane временно исключены из основного выбора (`"0"` в `herolist.txt`), но их код, KV, косметика, лаборатория и синтез полностью сохранены; оба доступны для отдельного теста через `-wc hero rubick` и `-wc hero bane`.
- **Chaos Knight и Spectre** не реализуются на текущем этапе.
- **Разделение режимов (`winter/mode_cfg.lua`):**
  - В `game` режиме: жёсткий лимит **2** личных подарка, стандартные старт-уровень (1), золото и магазин, нет авто-Scepter/Shard, нет манекена и тестовых союзников, нет лаборатории Rubick, нет тестовых команд, сохранена заморозка КД/безмолвие в `rest`.
  - В `test` режиме (`M.current = "test"` по умолчанию для текущей тестовой сборки): **все доступные личные подарки активны по умолчанию**, независимое включение/отключение каждого без лимита 2, быстрая смена героя без перезапуска карты в любой фазе, 30 уровень, 99999 золота, универсальный магазин, Aghanim's Blessing + Shard по умолчанию (с командами включения/выключения), спавн врагов/капитанов/союзников, сброс КД/ресурсов, тренировочный манекен 20000 HP.
- **Массовая переработка способностей героев НЕ проводилась** — рабочие механики сохранены, выявленные расхождения и баги зафиксированы в [docs/AUDIT_2026-12-21.md](docs/AUDIT_2026-12-21.md) для следующего этапа.
- **AI Director, новые столкновения, 7 боссов и перестройка карты НЕ начинались.**

---

## 2. Что изменено в текущем коммите

| Файл | Изменение |
|---|---|
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/mode_cfg.lua` | Новый единый модуль конфигурации режимов `game` / `test`, хелперы ростера `18+2` и самотест `Mode.test()`. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/npc/herolist.txt` | `npc_dota_hero_rubick` и `npc_dota_hero_bane` переведены в `"0"` (18 активных `"1"`, 2 отложенных `"0"`). |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/gifts.lua` | Интеграция `mode_cfg`: стартовые флаги по режиму, тестовые золото/Blessing/Shard только в `test`, снятие лимита 2 и переключение в любой фазе только в `test`, логирование `T.gifts`, передача `testMode`/`maxGifts` в UI, хелпер `G.applyLoadout`. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/addon_game_mode.lua` | Интеграция `mode_cfg`: `Mode.test()`, `G.applyLoadout`, универсальный магазин / `partners.tick` / `freezeRest` строго по профилю режима. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/partners.lua` | Спавн манекена 20000 HP и 4 союзников строго по `Mode.cfg()`, добавлен `P.spawnDummy`, трекинг сущностей в `trace`. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/lab.lua` | Привязка лаборатории Rubick к `Mode.cfg().rubickLab`, трекинг выставочных копий в `trace`. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/arena.lua` | Трекинг спавна/удаления юнитов в `trace` + автоматический `T.auditCleanup("arena_clear")` при очистке арены. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/trace.lua` | Расширена диагностика: `GIFTS_ACTIVE`, `gifts=...` в `CAST`, `stacks`/`debuff` в `MOD`, `TRACK_BLOCKED`/`TRACK_INTERCEPTED`/`PROJECTILE`, трекинг `PARTICLE_CREATE`/`PARTICLE_POP`/`PARTICLE_DESTROY`, `ENTITY_CREATE`/`ENTITY_REMOVE`, аудит утечек `T.auditCleanup` (`CLEANUP_AUDIT`/`LEAK_ENTITY`/`LEAK_PARTICLE`), расширенный `T.snapshot`. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/pack_common.lua` | Инструментация `X.particle`, `X.pop`, `X.cut`, `X.prop`, `X.remove` для трассировки частиц и временных сущностей без изменения игровой логики. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/dev.lua` | Полный набор тестовых команд (изолирован от `game` режима): `-wc hero`, `-wc next`, `-wc gift/only/gifts`, `-wc heal/refresh`, `-wc level`, `-wc gold`, `-wc item`, `-wc aghs`, `-wc shard`, `-wc enemy`, `-wc captain`, `-wc ally`, `-wc allies`, `-wc dummy`, `-wc clear`, `-wc leaks`, `-wc mode`; поддержка отложенных `rubick` и `bane`. |
| `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/more_cfg.lua` | Убран дублирующий флаг `testShop=true` (заменён единым `mode_cfg.lua`). |
| `files-mentioned-by-the-user-dota/winter_coop/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js` | Поддержка `testMode === 1` (отображение и кликабельность кнопок подарков в любой фазе). |
| `files-mentioned-by-the-user-dota/winter_coop/check.cjs`, `check-trace.cjs` | Обновлены статические проверки под `18+2` ростер и все новые модули (`mode_cfg.lua`, `momentum.lua`, `companions.lua`, `modes.lua`, `rays.lua`, `waves.lua`, `lab.lua`, `synthesis.lua`, `catalog.lua`). |
| `docs/AUDIT_2026-12-21.md`, `HANDOFF.md` | Полный аудит 20 героев, перечень проблем, список команд, план распределения по агентам и документация передачи контекста. |

---

## 3. Выполненные проверки и ограничения среды

**Выполнено на удалённой машине (`E:\Projects\tempdoner`, PowerShell 5.1, без Dota 2 / Node / Lua runtime):**
- Статическая проверка всех 57 Lua-файлов на парность блоков (`function`/`if`/`do`/`end`) и скобок — **OK**.
- Проверка существования всех целей `require("winter.*")` и отсутствия циклических зависимостей — **OK**.
- Проверка парности скобок всех 6 KV/локализационных файлов (`herolist.txt`, `npc_*_custom.txt`, `addon_russian.txt`) — **OK**.
- Проверка ростера: ровно 18 активных (`"1"`), 2 отложенных (`rubick`, `bane` = `"0"`), отсутствие `chaos_knight`/`spectre` — **OK**.
- Проверка отсутствия устаревших ссылок на `testShop` — **OK**.
- Проверка баланса скобок `winter.js` — **OK**.

**Требуется локально на машине автора с Dota 2 Workshop Tools:**
1. Пересобрать `content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js` -> `winter.vjs_c` через Workshop Tools (`resourcecompiler`), чтобы клики по карточкам подарков в HUD работали и вне `lobby` (до пересборки всё полностью работает через чат-команды `-wc`).
2. Запустить `dota_launch_custom_game winter_coop winter_coliseum` с `-condebug` и проверить:
   - Отсутствие Lua errors и прохождение `Mode.test()` / `Run.test()` / `check_gifts` / `check_pack` / `second.test` при `Activate()`.
   - Выбор героя из 18 активных; тест смены на `rubick` и `bane` через `-wc hero rubick` / `-wc hero bane`.
   - Работу `-wc aghs` (`HasScepter=true`), `-wc shard`, `-wc gift 1-4`, `-wc dummy`, `-wc enemy`, `-wc captain`, `-wc ally`, `-wc heal`, `-wc log on` + `-wc leaks`.
   - Переключение `mode_cfg.lua` на `M.current = "game"` для дымовой проверки обычного режима (лимит 2 подарка, уровень 1, отсутствие манекена/союзников/тест-команд).

---

## 4. Следующий шаг

Распределить 18 активных героев между агентами по пакетам (см. раздел 5 в [docs/AUDIT_2026-12-21.md](docs/AUDIT_2026-12-21.md)), выделяя отдельный фокус на критические баги (Batrider `F.children` + MS cap, Pudge Junior ИИ по §3.3.1, Lich Жизненная мана, Juggernaut, Silencer, Puck Shard, Io, Earth Spirit, Lycan подарок 4, Faceless Void) и общий пакет косметики/прекеша (`wardrobe.lua`, `npc_heroes_custom.txt`).
## Текущая ветка: `feat/boss-treant` (2026-12-22)

- **Задача:** Реализация босса 2.4.2 «Treant Protector — босс леса» на базе `feat/encounter-infrastructure` (`86d9cc9`) + фикс инфраструктуры `5ef5612` (cherry-pick `fcb4294`) + экспериментальные Skills из `chore/agent-skills` (`6ae311d`), без слияния в `main`.
- **Документация босса:** [docs/BOSS_TREANT.md](docs/BOSS_TREANT.md)
- **Реализованные файлы босса (`winter/bosses/`):**
  - `treant_cfg.lua` — все настраиваемые числа (`П/В`), таблица ресурсов `assets` и явно оставленный открытым слот `betweenPhasesActivity = nil` (§2.4.2).
  - `treant_modifiers.lua` + `wc_treant.lua` — скрытность Nature's Guise с хождением сквозь деревья, опутывание из засады, неистощаемый аддитивный Living Armor (`MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK`), сегментированное HP зачарованного дерева (по 1 делению за удар) и замедление лоз Nature's Grasp.
  - `treant.lua` — регистрация босса `treant`, временный лес арены, атомарный спавн энтов при рубке/разрушении обычных деревьев (с rate-limit для способностей), фаза засады с выбором цели по наименьшему **абсолютному** текущему HP и проверкой скрытного маршрута, фаза до 3 зачарованных деревьев с лозами каждые 2 с и синхронизацией Living Armor без мгновенной замены, детерминированная очистка.
  - `check_treant.lua` — изолированный самотест критериев §2.4.2.
  - KV/локализация/подключение: `npc_units_custom.txt`, `addon_russian.txt`, `addon_game_mode.lua`, `dev.lua` (тест-команда `-wc boss treant`), `check-trace.cjs`.
- **Не затронуто:** способности 18/20 играбельных героев, `mode_cfg.lua`, `gifts.lua`/`winter.js`, `herolist.txt`, карта, `hall.lua` и `main`.

---

## Базовая ветка инфраструктуры: `feat/encounter-infrastructure` (`86d9cc9`, 2026-12-21)

- **Задача:** Общая программная инфраструктура обычных столкновений и боссов с подготовкой интерфейсов для будущего AI Director (по заданию `winter-coop-encounters-task.md`).
- **Базовый коммит (`main`):** `f38d2b7`
- **Документация интерфейсов:** [docs/ENCOUNTER_INFRASTRUCTURE.md](docs/ENCOUNTER_INFRASTRUCTURE.md)
- **Реализованные модули (`scripts/vscripts/winter/encounters/`):**
  - `events.lua` — шина событий и ограниченная история (256 записей) с зеркалированием в `winter.trace`.
  - `objects.lua` — реестр интерактивных объектов арены (включая сегментированное HP) и активных `hazards` с автоочисткой.
  - `boss_phase.lua` — менеджер фаз и паттернов атак боссов (неизменяемые обязательные переходы + внешний выбор допустимых атак/фаз).
  - `world_state.lua` — кэшируемая (`0.2s`) модель состояния мира (герои, враги, боссы, объекты, hazards, окружение, семантические провайдеры).
  - `director_api.lua` — контракт внешнего контроллера, жёсткие лимиты безопасности (`maxTotalEnemies`, `perKindCap`), журнал решений, хуки `selectTarget`/`selectUnitBehavior`/`selectBossAttack`/`selectBossPhase`.
  - `scripted_controller.lua` — простой сценарный контроллер по умолчанию (воспроизводит текущие волны/капитанов и базовый выбор атак боссов).
  - `registry.lua` — реестр столкновений (автоматически регистрирует `wolf` и `ghost` из `winter.run.trials`).
  - `manager.lua` — единый фасад `EncounterManager` (`GameRules.WinterEncounters`).
  - `check_encounters.lua` — изолированный самотест инфраструктуры (вызывается через `pcall` при `Activate()`).
- **Минимальные интеграционные правки:** `addon_game_mode.lua`, `winter/arena.lua`, `winter/combat.lua`, `check-trace.cjs`.
- **Не затронуто (строго по ограничениям):** способности играбельных героев, тестовый режим (`mode_cfg.lua`, `dev.lua`), интерфейс подарков (`gifts.lua`, `winter.js`), ростер (`herolist.txt`), карта и `hall.lua`. Полноценный AI Director не реализовывался.
- **Локальная проверка в Dota 2:** см. раздел 8 в [docs/ENCOUNTER_INFRASTRUCTURE.md](docs/ENCOUNTER_INFRASTRUCTURE.md).

---
