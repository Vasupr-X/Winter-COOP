# Обычное столкновение №4 — Каменные исполины (§2.3.4)

## Утверждённый состав и механики
- **Каменные големы (`npc_winter_golem_stone`):** `neutral_creep_golem_a.vmdl` (`scale 0.92`), обычные атаки ближнего боя.
- **Гранитные големы (`npc_winter_golem_granite`):** `neutral_creep_golem_a.vmdl` (`scale 1.38`), **без Granite Aura**; после смерти распадаются на **2 каменных големов с полным HP** (атомарный флаг `wcSplitDone` исключает рекурсию).
- **Капитан Tiny (`npc_winter_tiny`):** модель `tiny_04 -> tiny_03 -> tiny_02 -> tiny_01` (зимний/каменный комплект в `wardrobe` на усмотрение клиента; точно не полностью ледяной Frostmoot), постоянное дерево, направленный удар перед собой с предупреждающей зоной (`0.80 с`), уроном и отталкиванием. Начинает большой стадией `3` и уменьшается при потере слоёв здоровья (`75%`, `50%`, `25%`): при каждом снятии слоя автоматически срабатывает **Avalanche вокруг себя** в радиусе текущей дальности атаки (`175 + stage*45`). Большой наносит больше урона; маленький быстрее и живучее (`+AS`, `+MS`, `+броня`).

## Зарегистрированные тестовые действия (`WinterTestTools`)
`stone.start`, `stone.stop`, `stone.restart`, `stone.spawn_stone`, `stone.spawn_granite`, `stone.spawn_tiny`, `stone.trigger_split`, `stone.cast_slam`, `stone.drop_stage`, `stone.clear_all`.

## Проверка в Dota 2
`-wc ai off` → `-wc dev stone.spawn_granite` → `-wc dev stone.trigger_split` (появляются ровно 2 каменных голема с полным HP) → `-wc dev stone.spawn_tiny` → `-wc dev stone.cast_slam` (телеграф + отталкивание) → 3 раза `-wc dev stone.drop_stage` (уменьшение модели/масштаба 3→2→1→0 + автоматический `Avalanche` вокруг Tiny на каждом шаге).
