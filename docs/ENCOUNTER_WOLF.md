# Обычное столкновение №1 — Волчья стая (§2.3.1)

## Состав и механики
- **Малые лесные волки (`npc_winter_wolf`):** `n_creep_worg_small.vmdl` (`scale 1.05`, `SoundSet: n_creep_Melee`), обычные атаки ближнего боя.
- **Большие волки (`npc_winter_alpha`):** `n_creep_worg_large.vmdl` (`scale 1.38`, визуально заметно крупнее + вспышка ауры при появлении), нестакающаяся аура `+20%` урона (`modifier_wc_pack`, `R760`), шанс `25%` снизить урон цели на `25%` (`modifier_wc_bite`, `4 с`).
- **Vhoul Assassin (`npc_winter_vhoul`):** `n_creep_gnoll.vmdl` (`SoundSet: n_creep_Ranged`), снаряд `particles/neutral_fx/gnoll_base_attack.vpcf`, оригинальная пассивка `gnoll_assassin_envenomed_weapon` (автоматически уровень 1 при спавне).
- **Капитан Bloodseeker (`npc_winter_blood`):** `blood_seeker.vmdl` (`SoundSet: Hero_Bloodseeker`, зимняя косметика из `wardrobe.lua`), `bloodseeker_bloodrage` при `<=50% HP` со звуком `Hero_Bloodseeker.BloodRage` и полноценный **Blood Rite** (радиус `75%` = `450`, задержка `150%` = `4.35 с`): анимация `ACT_DOTA_CAST_ABILITY_2`, кольцо `bloodseeker_bloodritual_ring.vpcf` (`CP1=radius`, `CP3=pos`), звуки `Hero_Bloodseeker.BloodRite.Cast` + `Hero_Bloodseeker.BloodRite`, взрыв `bloodseeker_bloodritual_explode.vpcf` + `Hero_Bloodseeker.BloodRite.Silence` + `bloodseeker_bloodritual_impact.vpcf` синхронно с чистым уроном и безмолвием (`3 с`). Без Thirst и Rupture.

## Зарегистрированные тестовые действия (`WinterTestTools`)
`wolf.start`, `wolf.stop`, `wolf.restart`, `wolf.spawn_wolf`, `wolf.spawn_alpha`, `wolf.spawn_vhoul`, `wolf.spawn_blood`, `wolf.cast_blood_rite`, `wolf.cast_bloodrage`, `wolf.clear_all`.

## Проверка в Dota 2
`-wc ai off` → `-wc dev wolf.spawn_blood` → `-wc dev wolf.cast_blood_rite` (проверить анимацию, звук подготовки, видимый круг `R450`, взрыв + звук + урон/молчание ровно в `4.35 с` и исчезновение частиц) → `-wc dev wolf.cast_bloodrage` → `-wc dev wolf.spawn_vhoul` (проверить снаряд и дебафф `Envenomed Weapon`).
