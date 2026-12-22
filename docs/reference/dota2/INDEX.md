# Навигация: открывать по задаче

## Ресурсы
- [SHORTLIST — подобранные модели зимних существ, ловушек, боссов и курьеров](resources/SHORTLIST.md)
- [Как читать каталоги и проверять ресурсы локально](resources/README.md)
- [units.csv](resources/units.csv): NPC → model, SoundSet, attack point, rate, способности, источник, наличие пути в текущем manifest.
- [assets.csv](resources/assets.csv): пути моделей/частиц/звуковых файлов, отобранные из списков ресурсов.
- [resource_references.csv](resources/resource_references.csv): литералы ресурсов и звуковых событий со ссылками на строку.
- [cosmetic_creature_models.csv](resources/cosmetic_creature_models.csv): itemdef и названия курьеров/альтернативных моделей призывов, точные пути и проверка manifest.
- [activity_enums.csv](resources/activity_enums.csv): известные ACT_DOTA_* из деклараций.
- [activity_references.csv](resources/activity_references.csv): конкретное употребление ACT_DOTA_* в коде/KV.
- [control_points.csv](resources/control_points.csv): номера CP, API, локальная переменная и attachment, ссылка на оригинал.
- [EFFECTS_AND_ANIMATION.md](resources/EFFECTS_AND_ANIMATION.md): проверенные кодом связки частицы и CP, точки крепления, анимационные ловушки.

## Реализация
- [01. Атаки, animation timing, orders и выбор целей](technical/01_ATTACKS_AI.md)
- [02. Снаряды, цепочки, лучи, движущиеся AoE](technical/02_PROJECTILES.md)
- [03. Motion controllers, навигация, препятствия и динамическая арена](technical/03_MOTION_ARENA.md)
- [04. Копии, summons, модификаторы, фильтры](technical/04_COPIES_MODIFIERS.md)
- [05. Частицы, звук, жизненный цикл, производительность](technical/05_LIFECYCLE.md)
- [06. Panorama и универсальный тестовый стенд](technical/06_PANORAMA.md)
- [Известные проблемы: диагностика](technical/KNOWN_ISSUES.md)
- [API index CSV — точные ссылки на объявления](technical/api_index.csv)

## PvE-режимы
- [Механики и оригинальные реализации по событиям](pve/MECHANICS.md)
- [lua_index.csv](pve/lua_index.csv): Valve Lua с тегами, статусом просмотра, ссылкой на фиксированную ревизию.
- [ability_index.csv](pve/ability_index.csv): определения нестандартных способностей, BaseClass, ScriptFile, Behavior, cast animation.
- [Применение в Winter Coop: директор, клоны, волны](pve/WINTER_COOP_PATTERNS.md)

## Достоверность и пополнение
- [SOURCES.md](SOURCES.md) — первоисточники и закреплённые версии.
- [CHANGELOG.md](CHANGELOG.md)
- [workflows/AUDIT.md](workflows/AUDIT.md) — доступность, ограничения, очередность следующего исследования.
- [workflows/coverage.json](workflows/coverage.json) — машинные счётчики.
- [workflows/source_audit.csv](workflows/source_audit.csv) — SHA256 прочитанных игровых файлов и их ссылки.
- [workflows/WINTER_COOP_VERIFIED.md](workflows/WINTER_COOP_VERIFIED.md) — реестр локальных результатов, правила добавления.
- [workflows/QUERY.md](workflows/QUERY.md) — запросы по CSV, не грузить каталог целиком в контекст.

## Материалы v1 (без повторного исследования)
- [Обзор единым файлом](Dota2_Design_Overview_2026-12-22.md); [прежний README](README_v1.md)
- [Ростер 128 героев](01_Ростер.md); [индивидуальные карточки](heroes/)
- [Предметы](02_Предметы.md), [нейтральные крипы](03_Нейтральные_крипы.md), [история данных](04_История_данных.md)
- [Системы](05_Системы_игры.md), [эволюция и PvE](06_Эволюция_и_PvE.md), [грамматика дизайна](07_Дизайнерская_грамматика.md)
- [Winter Coop](08_Winter_Coop.md), [старый аудит](09_Аудит_и_пробелы.md)

## Дополнительные индексы
- [rounds.csv](pve/rounds.csv), [round_spawns.csv](pve/round_spawns.csv) — оригинальные планы Frosthaven и Dark Moon, зависимости, состав спавнеров.
- [historical_attachment_offsets.csv](resources/historical_attachment_offsets.csv) — transforms декоративных объектов Frostivus 2017 на конкретных героических attachments.
