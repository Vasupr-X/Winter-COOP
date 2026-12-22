# Обычное столкновение №5 — Крылатая стая (§2.3.5)

## Утверждённый состав и механики (без гарпий)
- **Малый крылан (`npc_winter_wildwing_small`):** `n_creep_vulture_b.vmdl` (`scale 0.85`), обычные атаки.
- **Большой крылан (`npc_winter_wildwing_ripper`):** `n_creep_vulture_a.vmdl` (`scale 1.25`), поддерживает медленно преследующее торнадо (`invoker_tornado.vpcf`, `Hero_Invoker.Tornado.Cast`), которое поднимает попавших героев в воздух (`modifier_wc_tornado_cyclone`) и наносит урон при приземлении как Tornado Invoker. Убийство большого крылана **немедленно уничтожает торнадо** (`interruptByControl = true`, `П/В`).
- **Стая ястребов (`npc_winter_hawk_main` + `npc_winter_hawk_minion`):** основной ястреб (`beastmaster_bird.vmdl`, `scale 1.35`, `NO_ATTACK`, летающий) перемещается по арене и не атакует; вокруг него кружат `3` (`П/В`) дополнительных ястреба, пикирующих на героев (урон + замедление **50%** вместо стана — `modifier_wc_hawk_slow`). При гибели основного ястреба вся стая немедленно исчезает.

## Зарегистрированные тестовые действия (`WinterTestTools`)
`winged.start`, `winged.stop`, `winged.restart`, `winged.spawn_small`, `winged.spawn_ripper`, `winged.spawn_hawk`, `winged.cast_tornado`, `winged.force_dive`, `winged.clear_all`.

## Проверка в Dota 2
`-wc ai off` → `-wc dev winged.spawn_ripper` → `-wc dev winged.cast_tornado` (проверить подъём и урон, затем убить крылана — торнадо должно сразу исчезнуть) → `-wc dev winged.spawn_hawk` → `-wc dev winged.force_dive` (замедление 50% без стана; убить основного ястреба — все кружащие ястребы исчезают).
