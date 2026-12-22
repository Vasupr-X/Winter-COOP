# Неочевидные проблемы и диагностические решения
Статус: инженерная карта гипотез и воспроизводимых проверок, **не** список подтверждённых багов текущего клиента. Источники конкретных приёмов — соответствующие разделы.

| Симптом | Сначала измерить | Изолировать / исправить |
|---|---|---|
| Модель дрожит на месте | server XYZ, интервалы orders, target, motion owner, stuck positions | Отключить orders, потом movement modifier; один владелец XY/Z; stop radius; не FindClearSpace каждый тик. [motion](03_MOTION_ARENA.md) |
| Непрерывный замах без удара | order→attack record→landed/fail; попытки cast | Кешировать order, hysteresis; не перебивать windup; проверить attack capability/point и activity. [attacks](01_ATTACKS_AI.md) |
| ИИ смотрит на врага, не атакует | range, disarm, order error, nav, current action/ability phase | Пробный обычный ATTACK_TARGET без кастомной логики; проверить owner/team, invalid target, root; не спамить каждую рамку. |
| Анимация пропала, но урон идёт | activity/sequence, gesture start/stop, impact time | Отделить engine attack и PerformAttack; тест модели/gesture, фиксировать один impact. |
| Урон без видимого снаряда | precache, EffectName, origin, attach/CP, hit callback | Проверенный оригинальный particle, правильный тип, одна серверная траектория. [projectiles](02_PROJECTILES.md) |
| Видимая волна попадает «мимо» | debug circles/lines, origin/end, фактический radius, speed, server time | Общий источник геометрии; sweep; размер эффекта отдельно от hitbox; учитывать Z и terrain. |
| Прыжок прерывается/зависает | apply motion bool обоих controllers, interrupted callbacks, dt, height | Cleanup частичного применения; отдельно XY/Z, ground clamp; отмена урона/gesture при abort. |
| NPC проходит через закрытый проход | GridNav flags, prop visible, blocker state, path query | Проп не блокер; visual/collision/nav должны меняться согласованно; probe gate в обе стороны. |
| NPC не выходит из угла | spawn pos, floor, visible path, hull, nav | Проверить Hammer floor и support surface, clearspace при spawn одной операцией; смена цели или route fallback. |
| Удары отскакивают бесконечно | cast id, visit set, recursive attack depth | Лимит bounces, guard от proc новой атакой, дедуп по id; timeout. |
| HP bar копии как у иллюзии | IsIllusion/IsRealHero/IsClone, team/owner, unit tags, view разных клиентов | Разделить семантику и UI; не менять MakeIllusion ради косметики без проверки механики. [copies](04_COPIES_MODIFIERS.md) |
| Эффект в центре карты | CP index/значение, attachment lookup, invalid owner | Проверить CreateParticle и SetParticleControlEnt, исходный parent; не считать CP универсальными. |
| Звук зациклен после комнаты | event/owner, generation, start/stop pairs | Остановить loop на всех terminal paths; не смешивать event name и vsnd path. |
| Модификатор срабатывает на клиенте/дважды | server/client, stack policy, OnRefresh/OnCreated | IsServer для side effects; одно событие на attack record/cast id. |
| Вторая волна медленнее первой | baseline active particles, thinkers, units, timers/listeners | Проверить полную cleanup, in-flight callback generation, repeated registrations. |
| Награда за удалённого моба | reason death, round state, entity owner | Отделить kill от cleanup, scope reward, не считать clones дважды. |
| UI не соответствует фактическому раунду | net table revision, generation, server response, reconnect | Initial snapshot + listener, version, idempotent request; не менять state локально. |
| Визуал на 1 клиенте, нет на другом | team/visibility, precache mount, net data, client log | Тест минимум 2 клиента; не объявлять успех по одному локальному preview. |

## Протокол triage
1. Сохранить конкретный симптом и minimal repro без всего режима (один моб/способность).
2. Добавить лог только нужных переходов; близкие по времени события собирать в один trace.
3. Получить исправление и повторить с прежним seed/config. Отдельно тестировать реальный PvE и debug shortcut.
4. Проверить смерть, abort, cancel, edge-of-map, изменение attack speed, повторный запуск. Записать в [реестр](../workflows/WINTER_COOP_VERIFIED.md) только то, что наблюдалось.
