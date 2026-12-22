# HANDOFF — Winter Coop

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
