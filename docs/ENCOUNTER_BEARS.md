# Обычное столкновение №6 — Медвежья берлога (§2.3.6)

## Утверждённый состав и механики
- **Малый медведь (`npc_winter_bear_small`):** `models/creeps/neutral_creeps/n_creep_beast/n_creep_beast.vmdl` (`scale 0.90`, `SoundSet: n_creep_Melee`), обычные атаки + однократная спячка при `<=15% HP`.
- **Большой медведь (`npc_winter_bear_large`):** `models/creeps/neutral_creeps/n_creep_furbolg/n_creep_furbolg_disrupter.vmdl` (`scale 1.25`, `SoundSet: n_creep_Melee`), направленный хлопок перед собой (`Thunder Clap`) с предупреждающей зоной (`0.75 с`), уроном и замедлением + однократная спячка.
- **Капитан Ursa (`npc_winter_ursa`):** `models/heroes/ursa/ursa.vmdl` (`scale 1.35`, `SoundSet: Hero_Ursa`), `Fury Swipes` (нарастающий физ. урон по цели); при `<=50% HP` применяет `Enrage` и сразу после завершения анимации совершает прыжок вперёд с `Earthshock` + однократная спячка.
- **Спячка (у всех медведей, включая Ursa):** однократно при `<=15% HP` медведь не двигается/не атакует/не кастует, получает повышенную **естественную регенерацию** (`MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT`, не лечение и не неуязвимость — убиваем во сне, снижение регена действует). Пробуждается при накоплении урона до порога (`малый 180 < большой 340 < Ursa 620`, `П/В`). Повторно не засыпает.

## Предварительные параметры (`П/В`)
Все значения в `Bears.cfg` (`hibernation.*Regen/*WakeDmg/duration`, `clap.*`, `ursa.*`) и статы в `npc_units_custom.txt` — предварительные.

## Зарегистрированные тестовые действия (`WinterTestTools`)
`bears.start`, `bears.stop`, `bears.restart`, `bears.spawn_small`, `bears.spawn_large`, `bears.spawn_ursa`, `bears.cast_clap`, `bears.cast_enrage`, `bears.trigger_hibernation`, `bears.clear_all`.

## Проверка в Dota 2
`-wc ai off` → `-wc dev bears.spawn_large` → `-wc dev bears.cast_clap` (проверить телеграф перед медведем, удар, замедление) → `-wc dev bears.spawn_ursa` → `-wc dev bears.cast_enrage` (Enrage → прыжок вперёд Earthshock) → `-wc dev bears.trigger_hibernation` (убедиться, что медведь засыпает 1 раз, регенерирует, просыпается от порога урона и второй раз не засыпает).
