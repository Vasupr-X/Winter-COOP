# Обычное столкновение №3 — Тролли (§2.3.3)

## Утверждённый состав и механики
- **Обычные тролли (`npc_winter_troll_melee`):** `n_creep_forest_troll_berserker.vmdl`, **ближний бой** (не дальний).
- **Тролли-лекари (`npc_winter_troll_healer`):** `n_creep_forest_troll_high_priest.vmdl`, `Voodoo Restoration` с радиусом **50% оригинала** (`R250`, визуал `witchdoctor_voodoo_restoration.vpcf` также масштабирован `CP1=250`).
- **Тролли-заклинатели (`npc_winter_troll_net`):** модель `n_creep_troll_dark_b.vmdl` (Dark Troll Summoner), **без скелетов**; медленно летящая сетка в фиксированную область (не направленная на юнита), обездвиживает попавших (`modifier_wc_troll_net_root`).
- **Тролль-вор (`npc_winter_troll_thief`):** модель Shifty / Contrabandit из Dark Carnival (`models/creeps/neutral_creeps/n_creep_forest_trolls/neutral_stash_troll.vmdl`, ✓ `KV_CURRENT` в `units.csv`); цикл **Jinada**: подбегает, крадёт золото при атаке, отступает (`modifier_wc_troll_thief_flee`) до отката способности, повторяет. При убийстве всегда выдаёт золото (`killGoldReward`, `П/В`). Troll Warlord не добавлен.

## Зарегистрированные тестовые действия (`WinterTestTools`)
`trolls.start`, `trolls.stop`, `trolls.restart`, `trolls.spawn_melee`, `trolls.spawn_healer`, `trolls.spawn_net`, `trolls.spawn_thief`, `trolls.cast_net`, `trolls.toggle_voodoo`, `trolls.trigger_steal`, `trolls.clear_all`.

## Проверка в Dota 2
`-wc ai off` → проверить модель и ближний бой `troll_melee`, масштаб ауры `trolls.toggle_voodoo` (`R250`), уклонение от медленной сетки `trolls.cast_net` (фиксированная точка, не самонаведение), модель с мешком и цикл кражи/отступления `troll_thief` + выдачу золота при его убийстве.
