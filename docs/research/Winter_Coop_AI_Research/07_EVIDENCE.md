# 07. Проверяемый реестр источников

Исследование актуализировано 23.12.2026. Ссылки — просмотренные публичные материалы, без распространения чужого кода, игровых ассетов или утечек. В статьях 2026 года дата соответствует метаданным источника.

**A** — доклад/описание непосредственно авторов игры либо опубликованная научная работа автора; **B** — интервью разработчиков и подробная публичная вторичная документация, подтверждает только изложенное; **C** — независимый публичный инструмент, наблюдение или отчёт о технической проблеме, не служит доказательством внутренних формул. Уровень характеризует происхождение и применимость конкретного утверждения, а не рейтинг игры. Выпуск функции в известной игре не доказывает её универсальную успешность количественно; польза для Winter Coop — отдельная проверяемая гипотеза.

## Режиссёр, пространственная популяция, NextBot

| ID | Источник, место | Надёжность и границы |
|---|---|---|
| L1 | Michael Booth (Valve), The AI Systems of Left 4 Dead, AIIDE 2009, раздел Adaptive Dramatic Pacing, слайды около 78–84. [PDF](https://valvearchive.com/Presentations/AIIDE%202009/ai_systems_of_l4d_mike_booth.pdf) | A, исходная концепция: интенсивность, 4 фазы, правила спада, исключение боссов, не все версии L4D2. |
| L2 | Valve, Replayable Cooperative Game Design: Left 4 Dead, GDC 2009, раздел Adaptive Dramatic Pacing. [PDF Steam CDN](https://cdn.fastly.steamstatic.com/apps/valve/2009/GDC2009_ReplayableCooperativeGameDesign_Left4Dead.pdf) | A, независимый доклад того же разработчика по pacing; не отдельный эмпирический эксперимент. |
| L3 | Booth, The AI Systems of Left 4 Dead, раздел Procedurally Populated Environments. [PDF Steam CDN](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf#page=57) | A, nav mesh, flow distance, потенциальная видимость, active area set; не прямое описание API Dota. |
| L4 | Tommy Thompson, The Perfect Organism: The AI of Alien: Isolation. [Game Developer](https://www.gamedeveloper.com/design/the-perfect-organism-the-ai-of-alien-isolation); интервью/репортаж с Creative Assembly [MCV/Develop](https://mcvuk.com/business-news/a-tiger-in-the-office-how-alien-isolations-xenomorph-took-shape/) | B, двухуровневая модель давления и локальный поиск; не выдавать публичный разбор за собственные исходники или доказательство всех внутренних деталей. |
| L5 | Booth, The AI Systems of Left 4 Dead, Actor Components. [PDF, стр. 38](https://cdn.cloudflare.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf#page=38); Valve Source SDK 2013 [NextBotBehavior.h](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/game/server/NextBot/NextBotBehavior.h) | A, декомпозиция действия, намерения, зрения, локомоции; SDK — исходный код другой ветки Source, не доступность C++ NextBot из Lua Dota. Изучать архитектуру, не копировать код. |

## Vermintide и Fatshark

| ID | Источник | Надёжность и границы |
|---|---|---|
| V1 | Martin Wahlund / Fatshark, Building Warhammer Vermintide with Stingray, 2015. [Интервью 80 Level](https://80.lv/articles/warhammer-vermintide-stingray-interview) (поисковый доступ через зеркальную выдачу) | B, первоначальный Vermintide, slot system и conflict director, стоимость работы при десятках врагов. Не доказывает неизменность в сиквеле. |
| V2 | Warhammer Vermintide 2 Interview: Rat King's Crew, GamingBolt, 2018. [Интервью](https://gamingbolt.com/warhammer-vermintide-2-interview-rat-kings-crew) | B, влияние L4D и области с разными фракциями/составами. |
| V3 | Daniel, Fatshark, Darktide 101: Enemy Design and Prototyping, 2024. [Официальный блог и сравнительные видео](https://forums.fatsharkgames.com/t/darktide-101-enemy-design-and-prototyping-dev-blog/98452) | A, подтверждение slot system непосредственно на Vermintide 2 (вкл./выкл.), различие ближнего/дальнего позиционирования, роль специальных врагов и итерации. Не раскрывает внутренние коэффициенты. |
| V4 | Aussiemon, CreatureSpawner.lua, публичный мод Vermintide 2. [GitHub](https://github.com/Aussiemon/Vermintide-2-Mods/blob/master/CreatureSpawner/scripts/mods/CreatureSpawner/CreatureSpawner.lua) | C, точки взаимодействия с ConflictDirector, HordeSpawner, SpecialsPacing, update brains/groups. Мод не официальный движок, версия не равна текущей установленной. |
| V5 | Fatshark, Darktide Dev Blog: Expeditions Vision & Game Design. [Официальная статья](https://www.fatshark.se/news/darktides-new-game-mode-expeditions) | A, раздел Spicing up the randomness: переосмысление main path для свободного порядка целей. Поддерживает мысль, что модель продвижения зависит от геометрии/цикла. Не раскрывает формулу. |

Не включён в технические зависимости обнаруженный сторонний репозиторий декомпилированных Vermintide 2 scripts. Он не upstream Fatshark с лицензией на повторное использование; его список файлов не доказывает актуальную реализацию. Если автор даст разрешённые исходники своего проекта, изучать их напрямую. Не требуется покупка или установка L4D/Vermintide на машине исполняющего агента ради данного набора архитектурных знаний.

## Имитаторы человеческого поведения

| ID | Источник | Надёжность и границы |
|---|---|---|
| I1 | Derek Neal (Iron Galaxy), Shadow Training Manual, V1.0, Killer Instinct, 10.12.2015. [Официальный материал](https://www.ultra-combo.com/shadow-training-manual-v1-0/) | A, разделы о записи исходов, нехватке данных, человеческих задержках, ошибках и разнообразии. Детальная архитектура закрыта. |
| I2 | Bandai Namco, Tekken 8 offline modes, Super Ghost Battle. [Официальное описание](https://tk8.tekken-official.jp/en/mode/offline.php) | A, per-character data, Q-learning, автоматическое пополнение. Не указаны конкретные reward/состояния. |
| I3 | Bandai Namco, Tekken 8 Update Data Ver.2.02.00. [Официальный патч](https://www.tekken-official.jp/tekken_news/?p=1363) | A, Action Feedback: изменение частоты действий. Не требуется такая функция в Winter Coop. |
| I4 | Xbox Wire, Forza Horizon 2: What's a Drivatar, and Why Should I Care? (2014). [Статья](https://news.xbox.com/en-us/2014/09/30/games-forza-horizon-2-drivatars/amp/) | A, описано моделирование стиля водителя; официальное описание, не научная оценка. |
| I5 | Dan Greenawalt, War Stories: How Forza learned to love neural nets to train AI drivers, Ars Technica, 2020. [Интервью](https://arstechnica.com/gaming/2020/09/war-stories-how-forza-learned-to-love-neural-nets-to-train-ai-drivers/) | B, ранняя байесовская модель; не документация последующих версий. |
| I6 | Turn 10, Forza Motorsport’s New AI and Physics Make Every Race Competitive, 2023. [Официальная статья](https://forza.net/news/forza-motorsport-drivatars-tire-physics) | A, переход к оптимизированному контроллеру, отсутствие имитации привычек друзей в этой версии. |
| I7 | Stéphane Ross, Geoffrey Gordon, Drew Bagnell, A Reduction of Imitation Learning and Structured Prediction to No-Regret Online Learning, AISTATS 2011. [PMLR 15:627–635](https://proceedings.mlr.press/v15/ross11a) | A, проблема изменения распределения наблюдений; не доказательство способности нашего профиля обучиться за забег. |
| I8 | Alex Farhang et al., Humanlike Behavior in a Third-Person Shooter with Imitation Learning, IEEE CoG 2024. [Страница авторов](https://alexfarhang.github.io/humanlikebehavior), [PDF](https://www.iainm.com/assets/pdf/Farhang-2024.pdf), §III–IV | A, целевой identity conditioning, пять участников, восемь часов в контролируемой задаче; не переносить объём/результат напрямую на MOBA. |
| I9 | Roger Liu, Creating Human-like Fighting Game AI through Planning, CMU, 2017, CMU-CS-17-128. [Реферат](https://publications.ri.cmu.edu/creating-human-like-fighting-game-ai-through-planning) | A по описанию автора; изучен реферат, не детальная оценка всей диссертации; action-state deltas и оценка сходства. |
| I10 | Berner et al., Dota 2 with Large Scale Deep Reinforcement Learning, 2019. [arXiv:1912.06680](https://arxiv.org/abs/1912.06680), [OpenAI](https://openai.com/index/dota-2-with-large-scale-deep-reinforcement-learning/) | A, self-play и масштаб обучения. Не имитация индивидуальных игроков. |

## Тактические ИИ, боссы

| ID | Источник | Надёжность и границы |
|---|---|---|
| B1 | Jeff Orkin, Three States and a Plan: The AI of F.E.A.R., GDC 2006. [PDF](https://www.gamedevs.org/uploads/three-states-plan-ai-of-fear.pdf), [GDC Vault](https://gdcvault.com/play/1013459/Three-States-and-a-Plan). Особенно §§STRIPS Planning, Squad Behaviors, Squad Communication. | A, план действий, простой исполнитель, координация и эмерджентное впечатление. Не означает, что GOAP обязателен для нового PvE. |
| B2 | Damian Isla, Handling Complexity in the Halo 2 AI, GDC 2005. [Опубликованный доклад](https://www.gamedeveloper.com/programming/gdc-2005-proceeding-handling-complexity-in-the-i-halo-2-i-ai). | A, behavior DAG/HFSM, relevance, память, управляемость дизайнерами. Не переносить частоты и ресурсы старого Xbox. |
| B3 | Jonathan, Fatshark, Feature Highlight: Prophet of Decay Enemy Design, 12.10.2026. [Официальное интервью](https://forums.fatsharkgames.com/t/feature-highlight-prophet-of-decay-enemy-design/125644). | A, авторские фазы и распределение типов подкреплений, ограничения внимания; это не подтверждение алгоритмического режиссёра босса. |

## Ограничения API Dota

| ID | Источник | Надёжность и границы |
|---|---|---|
| D1 | Dota2-Gameplay #29281. [Публичный трекер](https://github.com/ValveSoftware/Dota2-Gameplay/issues/29281) | C, сообщение сообщества о проблемах order filter/vectorws, не подтверждение текущего бага на машине автора. |
| D2 | Dota2-Gameplay #29189. [Публичный трекер](https://github.com/ValveSoftware/Dota2-Gameplay/issues/29189) | C, сообщение о типе вектора и MoveToPositionAggressive, кандидат обходного использования ExecuteOrderFromTable; не готовый проверенный workaround. |
| P0 | Winter_Coop_Knowledge_Base(1).md, рев. 2, 21.12.2026 | Первичный источник проектных требований, отдельно от игровых тестов и реализации. Прочитаны релевантные разделы §0–2, §3.3.1, §3.15, §5–8. |

Ссылка на [Dota 2 Workshop Tools Scripting API](https://developer.valvesoftware.com/wiki/Dota_2_Workshop_Tools/Scripting/API) — для дальнейшей локальной проверки агентом, не удалось открыть через текущий поиск. Аналогично не подтверждён полный список L4D2 DirectorOptions. Не выдавать ни те, ни другие как проверенные сигнатуры.

## Неизвестное и приоритет дальнейшего исследования

1. Точные актуальные внутренние коэффициенты pacing и слот-системы Vermintide 2. Они не нужны для первого оригинального прототипа; полезнее измерить собственные слоты Dota.
2. Детальный тренер Shadows/Tekken, включая Q-learning state/action/reward. Нет подтверждённых публичных реализаций в изученных материалах. Для V1 предлагается прозрачная статистическая политика, не повторение их технологий.
3. Поддержка независимых копий всех подарков на стороне врагов; нужен аудит текущего кода и реальные тесты. Это вероятно более трудная задача, чем формула профилирования.
4. Точный предел производительности Lua/сущностей в установленной Dota 2 — требуется профилирование.
5. Фактическая польза драматургии и распознаваемость стиля — проверяются людьми в Winter Coop. Источники обосновывают подходы, а не обещают удачу.

В соответствии с выбором автора Amnesia: The Bunker и проект 12 копий не исследованы в данной итерации. Не добавлять сюда общеигровую Wiki.
