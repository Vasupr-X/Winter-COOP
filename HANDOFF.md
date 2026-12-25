# Winter Coop — Актуальная точка передачи (`dev/r7-trunk`)

- **Единая рабочая основа (`ACTIVE_BASE`):** `dev/r7-trunk` (`main` не изменялся).
- **Объединённые базы:** `integration/elder-titan-r7` (`4c47c1c`, включая Hammer-пол `708fa05`/`7858463` и мульти-духов `48c131b`) + `feat/pkg1-boss-quality-and-process` (`66e86a7`, включая фиксы `Ogre Duo`, `Treant`, `AA`, `Enigma`, `Razor`, `.agents/agents/*` и `tools/install_local.ps1`).
- **Приёмка Elder Titan (`4c47c1c`, `L4_AUTHOR_PLAYTEST`):** владелец подтвердил **19 из 20 пунктов чек-листа**, все проверенные боевые механики приняты. Портрет остаётся `UNVERIFIED`. 3 визуальных замечания (предупреждение плит, видимость помещения вместо пропасти, анимация подъёма плит при восстановительном топоте) вынесены в **следующий игровой пакет визуального завершения ET** (боевую логику не перерабатывать).
- **Очередь передачи задач и результатов (без циклических SHA-коммитов):**
  - Запросы: `handoff/requests/<req_id>.json`
  - Независимые отчёты ревью: `handoff/reviews/<req_id>.json` (привязаны к неизменяемому `reviewed_commit_sha`)
  - Результаты локальной установки/L3: `handoff/results/<req_id>.result.json`
- **Ключевые документы:**
  - [AGENTS.md](AGENTS.md) | [docs/QUALITY_PROCESS.md](docs/QUALITY_PROCESS.md) | [docs/SPEC_MATRIX_R7.md](docs/SPEC_MATRIX_R7.md)
  - [docs/technical-findings/ELDER_TITAN_R7.md](docs/technical-findings/ELDER_TITAN_R7.md) | [docs/technical-findings/ELDER_TITAN_FLOOR_R7.md](docs/technical-findings/ELDER_TITAN_FLOOR_R7.md)
  - [docs/PLAYTEST_PACKAGE_1_BOSSES.md](docs/PLAYTEST_PACKAGE_1_BOSSES.md)
  - [docs/reference/dota2/catalog/README.md](docs/reference/dota2/catalog/README.md) (разовый экспорт каталога ресурсов Dota 2 через `tools/export_dota2_catalog.ps1`)
