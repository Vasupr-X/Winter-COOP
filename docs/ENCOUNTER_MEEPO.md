# Обычное столкновение №7 — Комната Meepo (§2.3.7)

## Утверждённый состав и механики (только Meepo)
- **MegaMeepo (`npc_winter_megameepo`):** модель `models/heroes/meepo/megameepo.vmdl` (✓ `KV_CURRENT`), появляется со стопкой из **5** Meepo (`modifier_wc_megameepo_stack`). **Не распадается от урона или смерти** — при гибели MegaMeepo все оставшиеся на спине погибают вместе с ним.
- **MegaMeepo Fling:** с небольшим КД (`5.5 с`, `П/В`) и телеграфом приземления бросает 1 Meepo (AoE урон + стан `1.2 с`), брошенный становится отдельным `npc_winter_meepo`. С каждым броском MegaMeepo уменьшается на 1 стадию (`5→4→3→2→1` обычный Meepo, запас не восстанавливается).
- **Разрушаемая нора (`npc_winter_meepo_hole`):** один из 4 брошенных Meepo (по умолчанию 1 гарантированный случайный слот `1..4`, флаг `guaranteedOneHoleOfFour` вынесен в конфиг) копает под собой разрушаемую яму (`EM:registerObject`), из которой периодически выпрыгивают новые `npc_winter_meepo` до уничтожения ямы (новые Meepo из ям дополнительные ямы не копают — `holeMeeposCanDig = false`, `П/В`).

## Зарегистрированные тестовые действия (`WinterTestTools`)
`meepo.start`, `meepo.stop`, `meepo.restart`, `meepo.spawn_megameepo`, `meepo.spawn_meepo`, `meepo.cast_fling`, `meepo.spawn_hole`, `meepo.clear_all`.

## Проверка в Dota 2
`-wc ai off` → `-wc dev meepo.spawn_megameepo` → 4 раза `-wc dev meepo.cast_fling` (на каждом броске MegaMeepo уменьшается 5→4→3→2→1, появляется отдельный Meepo, ровно 1 из 4 копает разрушаемую нору, 5-й бросок запрещён) → уничтожить нору (спавн Meepo прекращается) → заспавнить второго MegaMeepo и убить его на стадии 5 (дополнительные Meepo НЕ распадаются при смерти).
