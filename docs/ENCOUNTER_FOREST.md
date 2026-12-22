# Обычное столкновение №9 — Лесное столкновение (Шишки, Грибы, Hoodwink)

## Утверждённый состав (задание §8, без елей и энтов)
- **Шишки (`npc_winter_pinecone`):** `models/creeps/pine_cone/pine_cone.vmdl` (`scale 1.0`, ✓ `KV_CURRENT`), обычные атаки + **один раз за жизнь** запускают отскакивающий снаряд-шишку, совершающий **3 отскока между героями**.
- **Грибы (`npc_winter_mushroom`):** `models/items/furion/treant/fungal_lord_shroomthing/fungal_lord_shroomthing.vmdl` (`scale 1.45`, ✓ `base_manifest_2026`), крупнее и сильнее шишек; после смерти оставляют небольшое газовое облако на **2.0 с** (`pudge_rot.vpcf`, `CP1=R235`), наносящее урон и замедляющее по принципу Pudge Rot.
- **Капитан Hoodwink (`npc_winter_hoodwink`):** `models/heroes/hoodwink/hoodwink.vmdl` (`scale 1.25`, ✓ `base_manifest_2026`), запускает **отскакивающий между союзными противниками лечащий жёлудь** (не атакующий Acorn Shot). Ели и энты не добавляются (зарезервированы за боссом Treant).

## Зарегистрированные тестовые действия (`WinterTestTools`)
`forest.start`, `forest.stop`, `forest.restart`, `forest.spawn_pinecone`, `forest.spawn_mushroom`, `forest.spawn_hoodwink`, `forest.cast_pinecone_shot`, `forest.trigger_mushroom_cloud`, `forest.cast_healing_acorn`, `forest.clear_all`.

## Проверка в Dota 2
`-wc ai off` → `-wc dev forest.spawn_pinecone` + союзный герой (`-wc ally sven`) → `-wc dev forest.cast_pinecone_shot` (3 отскока между героями) → `-wc dev forest.spawn_mushroom` → убить гриб или `-wc dev forest.trigger_mushroom_cloud` (облако Rot ровно 2 с с совпадающим радиусом) → `-wc dev forest.spawn_hoodwink` → `-wc dev forest.cast_healing_acorn` (отскоки и лечение раненых союзников).
