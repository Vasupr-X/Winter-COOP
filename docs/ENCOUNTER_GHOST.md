# Обычное столкновение №2 — Духи зимней ночи (§2.3.2)

## Состав и механики
- **Малые духи (`npc_winter_ghost`):** исправлена перепутанная модель по §2.3.2 — теперь `n_creep_ghost_a.vmdl` (`scale 0.88`, `SoundSet: n_creep_Melee`), обычные атаки ближнего боя.
- **Большие духи (`npc_winter_wraith`):** исправлена перепутанная модель по §2.3.2 — теперь `n_creep_ghost_b.vmdl` (`scale 1.40`, `SoundSet: n_creep_Melee`), кратковременное снижение сопротивления магии при атаке (`modifier_wc_frail`, `-15%`, `4 с`, `П/В`).
- **Капитан Death Prophet (`npc_winter_prophet`):** `death_prophet.vmdl` (`SoundSet: Hero_DeathProphet`, зимний образ из `wardrobe.lua`), прекеш `game_sounds_death_prophet.vsndevts`, штатный `death_prophet_spirit_siphon` (уровень 1 и заряды при спавне) + **The Calling** на оригинальных ресурсах Muerta (`muerta_calling_aoe.vpcf`, `muerta_calling_run_model.vpcf`, `muerta_calling_impact.vpcf`, `muerta_calling_trail.vpcf`, звуки `Hero_Muerta.Revenants.*`, анимация `ACT_DOTA_CAST_ABILITY_2`), радиус и число духов растут при наличии героя внутри и сокращаются при выходе.

## Зарегистрированные тестовые действия (`WinterTestTools`)
`ghost.start`, `ghost.stop`, `ghost.restart`, `ghost.spawn_ghost`, `ghost.spawn_wraith`, `ghost.spawn_prophet`, `ghost.cast_the_calling`, `ghost.cast_spirit_siphon`, `ghost.clear_all`.

## Проверка в Dota 2
`-wc ai off` → `-wc dev ghost.spawn_ghost` + `-wc dev ghost.spawn_wraith` (проверить правильный порядок моделей и размеров) → `-wc dev ghost.spawn_prophet` → `-wc dev ghost.cast_spirit_siphon` (проверить луч связи, урон и снятие при смерти/дистанции) → `-wc dev ghost.cast_the_calling` (проверить рост радиуса при нахождении внутри и уменьшение при выходе).
