# Технические находки — блок из 9 обычных столкновений (2026-12-22)

## 1. Отсутствие встроенного `modifier_no_healthbar` в Dota 2 VScript
- **Статус:** подтверждено исходным кодом проекта (`faceless_void.lua`, `second_drow.lua`) и документацией API.
- **Проблема:** в Dota 2 нет нативного модификатора с именем `modifier_no_healthbar`. При попытке повесить его на юнит-снаряд (ког, ракета, ястреб-помощник) полоса здоровья и коллизия остаются активными.
- **Решение:** использовать связанные Lua-модификаторы (`modifier_wc_mech_projectile` в `wc_mechanical.lua`, `modifier_wc_enc_helper_fly` в `wc_encounters.lua`) с `CheckState()` -> `MODIFIER_STATE_NO_HEALTH_BAR`, `MODIFIER_STATE_INVULNERABLE`, `MODIFIER_STATE_UNSELECTABLE`, `MODIFIER_STATE_NO_UNIT_COLLISION`.

## 2. Прекеш звуков и частиц Blood Rite / Spirit Siphon в `winter/combat.lua`
- **Статус:** подтверждено исходным кодом (`winter/combat.lua`, коммит до `fa7fba4`).
- **Проблема:** `C.precache` не прекешил `game_sounds_bloodseeker.vsndevts`, `game_sounds_death_prophet.vsndevts`, `bloodseeker_bloodritual_explode.vpcf` и `bloodseeker_bloodritual_impact.vpcf`; у `Blood Rite` отсутствовали звук подготовки, анимация каста и взрыв при срабатывании.
- **Решение:** добавлен прекеш звуковых файлов и частиц, каст-жест `ACT_DOTA_CAST_ABILITY_2`, `Hero_Bloodseeker.BloodRite.Cast`/`Hero_Bloodseeker.BloodRite`/`Hero_Bloodseeker.BloodRite.Silence`, `bloodseeker_bloodritual_explode.vpcf` и `RefreshCharges` на `death_prophet_spirit_siphon` при спавне. Требует финального наблюдения в клиенте Dota 2 (`CLIENT_TEST_REQUIRED`).

## 3. Перепутанные модели малого и большого духов (`n_creep_ghost_a` vs `n_creep_ghost_b`)
- **Статус:** подтверждено спецификацией §2.3.2 (ручной тест автора) + `docs/reference/dota2/resources/units.csv` (`KV_CURRENT`).
- **Решение:** в `npc_units_custom.txt` модели `npc_winter_ghost` и `npc_winter_wraith` поменяны местами (`n_creep_ghost_a.vmdl` для малого `scale 0.88`, `n_creep_ghost_b.vmdl` для большого `scale 1.40`).

## 4. Подтверждённые `base_manifest_2026` модели из справочной базы для новых столкновений
- **Статус:** подтверждено по `docs/reference/dota2/resources/units.csv` (`KV_CURRENT` / `KV_HISTORICAL` с меткой `base_manifest_2026`); анимации и масштаб требуют наблюдения в клиенте (`CLIENT_TEST_REQUIRED`).
- **Находки:**
  - Shifty / Тролль-вор из Dark Carnival: `models/creeps/neutral_creeps/n_creep_forest_trolls/neutral_stash_troll.vmdl` (`npc_dota_dark_carnival_funhouse_event_npc_augment_smith`).
  - Грибы лесного столкновения: `models/items/furion/treant/fungal_lord_shroomthing/fungal_lord_shroomthing.vmdl` (`SoundSet: Furion_Treant`, `AttackAnimationPoint: 0.467`).
  - Шишка (Warpine Raider): `models/creeps/pine_cone/pine_cone.vmdl`.
  - MegaMeepo: `models/heroes/meepo/megameepo.vmdl`.
  - Стадии Tiny: `models/heroes/tiny/tiny_04/tiny_04.vmdl` → `tiny_03` → `tiny_02` → `models/heroes/tiny_01/tiny_01.vmdl`.
  - Galvanite Gaoler: `models/creeps/darkreef/gaoler/darkreef_gaoler.vmdl` (также используется в Dark Carnival 2026 как `npc_dota_dark_carnival_gaoler`).
