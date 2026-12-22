# Частицы, звук, ресурсы, cleanup и производительность
[DECL] [API index](api_index.csv). Практические точные CP: [EFFECTS_AND_ANIMATION.md](../resources/EFFECTS_AND_ANIMATION.md).

## Частицы
- PrecacheResource("particle", path, context); model — тип "model", soundfile — проверять существующий .vsndevts пакет. У ability можно Precache(context). Не подставлять имя sound event вместо файла.
- CreateParticle(name, attachType, owner) возвращает индекс. SetParticleControl / SetParticleControlEnt устанавливают вектор/attachment; семантика CP задаётся конкретной системой, не существует общего свойства «CP1 = radius». SetParticleControlForward для ориентации. 
- Одноразовая частица, которая сама заканчивается: ReleaseParticleIndex после настройки (не является отменой). Долгоживущая: сохранить id, DestroyParticle и ReleaseParticleIndex при завершении/прерывании. Если привязана к modifier посредством AddParticle, делегировать очистку ему — не уничтожать дважды. Проверить runaway count при 20 повторах.
- CreateParticle в каждую итерацию think — красный флаг. Обычно создать один раз и обновлять CP. [ModDota particle attachment](https://moddota.com/scripting/particle-attachment).
- Если эффекта нет или он у (0,0,0): проверить ресурс, precache, parent/child, attachment id, CP, owner, team visibility, fast cleanup. Путь может присутствовать в manifest, а resource mount/dependency — отсутствовать.
- [CODE] [pendulum_swing.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota_addons/dark_carnival/scripts/vscripts/abilities/traps/pendulum_swing.lua#L94) показывает корректное выставление impact FX и ReleaseParticleIndex; в том же файле искры в конце создаются внутри циклов. НЕ переносить эту часть как оптимальную: проверить дубликаты/cleanup при адаптации.

## Звук
EmitSoundOn(event, unit), StopSoundOn(event, unit), EmitGlobalSound / StopGlobalSound (не применять к каждой цели в масс-бою). Локализованный звук по точке: EmitSoundOnLocationWithCaster. Найти literal в resource_references.csv, затем проверить event в sound event editor, прослушать. Нельзя проигрывать путь .vsnd как будто это имя sound event. Loop останавливать при abort/death/gate reset. Если два экземпляра используют одинаковое имя на одном owner, отдельный lifecycle или reference count; StopSoundOn может остановить оба — проверить.
[CODE] [pendulum_swing.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota_addons/dark_carnival/scripts/vscripts/abilities/traps/pendulum_swing.lua#L43) — `Pendulum.Swing` и `Dungeon.BloodSplatterImpact` (impact), в том числе тайминг звука. Эти строки подтверждены вызовом, не прослушиванием в текущем клиенте.

## Реестр жизни стычки (PROPOSAL)
```text
EncounterContext = {
  generation, state, units, modifiers, particles, projectiles,
  timers/think_names, listeners, looping_sounds, props
}
```
Каждый созданный ресурс регистрируется у владельца: room/ability/unit. Завершение идемпотентно: пометить closing и сменить generation; исключить новые spawns/orders; остановить timers/listeners; остановить loop sounds; уничтожить owned particles/thinkers/projectiles и снять scoped modifiers; убрать только свои временные units/props. Не удалять героев, map entity или чужой эффект. Любая отложенная функция проверяет generation и handle IsNull/IsAlive. Заранее определить политику трупов и дропа. 
`SetContextThink(name, callback, delay)`: callback возвращает задержку следующего тика или nil для конца; отключение/переименование согласовать с контрактом API. Для таймер-библиотеки нужно читать её исходник; Timers не встроенный универсальный объект Dota.
`UTIL_Remove` применим к owned entity; `ForceKill` запускает обработчики смерти и награды — не использовать вместо простой cleanup без фильтра. `ListenToGameEvent` хранить listener id, `StopListeningToGameEvent`; unregister кастомных событий смотреть конкретный manager API. Не снимать все callbacks глобально.

[CODE] [holdout_game_round.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/421b717bce4386842cd90c13589fcaa70f55e81d/game/dota_addons/new_bloom_2017/scripts/vscripts/holdout_game_round.lua#L129) — End очищает round; [map_encounter.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/map_encounter.lua#L1) — большой жизненный цикл encounter, отличный источник локального контекста. [portalspawner.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/portalspawner.lua#L1) — спавнер, portal и эффекты. В этих исторических файлах есть игровые зависимости, не вставлять целиком.

## Производительность и сеть
- Сервер: one director tick + группа AI по staggered времени. FindUnitsInRadius на каждом unit каждый кадр — нагрузка квадратичного характера в плотной волне. Начальный бюджет проверки NPC 0.15–0.35 s, динамическое обновление опасной геометрии быстрее только когда нужно. Не оптимизировать до измерения.
- Отдельно считать живых NPC, активные thinkers, particles/loops, projectiles и orders/sec. Пиковые 10, 30, 60 NPC и четыре героя, сложные проки. Сравнить FPS клиента и server timing; ограничить эффекты, касты и поиск целей. Не делать сетевую репликацию состояния каждый кадр.
- Детерминированный seed/room order и журналы позволяют повторить баг, но не обещают полностью детерминированную симуляцию движка.
- Синхронизация: сервер определяет phase, t_start, t_end, hp, wave id; UI отображает и вычисляет визуальное оставшееся время. Не позволять клиенту сообщать результат попадания.
- Логировать JSONL или компактные строки с game_time, room_generation, cast_id, attack_record, entindex, event, reason. Для entindex reuse проверить handle/generation.
- Сценарий stress: на одной карте 10 последовательных раундов/reset без перезапуска клиента, плюс смерть кастера в active channel. Счётчики после cleanup должны возвращаться к baseline; перепроверить у 2–4 клиентов, включая позднее подключение.

## Готовые библиотеки и риски
[ModDota Getting Started](https://moddota.com/getting-started), [Barebones](https://github.com/DarkoniusXNG/barebones) — полезные исходники timers/animations/physics/projectiles, но исторические, а не часть engine API. Перед использованием читать версию, не смешивать library and engine motion. У Winter Coop предпочтительно использовать свой существующий слой таймеров, иначе появятся конфликтующие schedulers.
