# Codex Local Technical Data Collection & Visual Preview Pilot Brief (Dota 2 Patch 7052)

> **Статус согласования владельца (26.12.2026):**
> - ✅ **УТВЕРЖДЕНО:** загрузка `Source2Viewer-CLI` из официального `ValveResourceFormat/ValveResourceFormat/releases` (после проверки происхождения, версии и SHA-256).
> - ✅ **УТВЕРЖДЕНО:** загрузка и практическое исследование `Source2Viewer` GUI (пилот визуального предпросмотра для агентов на малом наборе реальных ассетов — **без** постройки большой системы автоматизации до подтверждения пользы).
> - ✅ **УТВЕРЖДЕНО:** Этап B — ограниченные изолированные технические запуски Dota 2 / Workshop Tools для проверки портретов, экипировки, `F6` Panorama Debugger, нативных API, отдельных эффектов и снятия визуальных материалов.
> - ❌ **ЗАПРЕЩЕНО:** устанавливать Package 7, изменять основную установленную сборку `winter_coop`, самостоятельно проходить игру или оценивать баланс вместо владельца, изменять `main`, копировать в репозиторий/архив бинарники Valve (`.vpk`, `.vmdl_c`, `.vpcf_c`, `.vmat_c`, `.vtex_c`, `.vsnd_c`, `.vxml_c`) или полные сырые `items_game.txt` / `portraits.txt`.

---

## Этап 0 — СНАЧАЛА передать уже собранные данные (ноль повторной работы!)

У Codex локально уже получены материалы предыдущего прогона (`214/233` расширенных метаданных частиц, `255/255` моделей, `41/41` проблемных частиц, `128/128` моделей экипировки и `ItemDef`). **Не выполнять повторно уже готовую работу!**

1. **Передать уже готовый локальный набор Codex по SSH** в отдельную папку на рабочей станции (gitignored):
   - `C:\Users\RemoteWork\WinterCoop-Inbox-7052-existing\` (или `E:\Projects\tempdoner\local_vpk_cache\auto-7052-existing\`)
   - Строго без бинарников Valve — только JSON/TXT/MD метаданные и отчёт.
2. **Подтянуть актуальный `dev/r7-trunk`** (содержит экспортёр v2.0.0 с фиксами реального формата `resourceinfo.exe` `--- vsndevts block DATA (...) ---` и склейки `ASEQ`+`ANIM` `frame_count`, плюс расширенный `filter_manifest.json`):
   ```powershell
   git fetch origin dev/r7-trunk
   git checkout dev/r7-trunk
   git pull --ff-only origin dev/r7-trunk
   ```
3. **Загрузить и проверить происхождение `Source2Viewer-CLI` и `Source2Viewer` (GUI):**
   - Источник ТОЛЬКО официальный: `https://github.com/ValveResourceFormat/ValveResourceFormat/releases`
   - Скачать актуальные Windows x64 релизы (`cli-windows-x64.zip` + GUI `Source2Viewer` Windows x64) в локальную папку вне репозитория (например, `C:\Tools\Source2Viewer\`), не изменяя системный `PATH` и глобальные настройки.
   - Зафиксировать в отчёте: версию релиза, URL обоих ассетов, SHA-256 архивов и `.exe`, а также вывод `Source2Viewer-CLI.exe --help`.

---

## Этап A — Дельта-дополнение каталога через `Source2Viewer-CLI` (БЕЗ запуска Dota 2)

Дополнить уже существующие у Codex данные **только там, где не хватает охвата или глубины** (если какие-то категории уже полные по патчу `7052`, использовать `-ResumeMissingOnly` или выборочные `-Categories` поверх копии уже готовой папки, не перетирая готовые файлы):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_dota2_catalog.ps1 `
  -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta" `
  -OutDir "<local_cache_dir>\auto-7052-v2" `
  -S2VCli "C:\Tools\Source2Viewer\Source2Viewer-CLI.exe" `
  -Categories vpcf_raw_meta,vmdl_meta,soundevents_index,items_subset,portraits_base,arena_vmat_meta,panorama_hud_meta
```
*(Если копируешь поверх готовой папки `auto-7052` с тем же `pak01_dir_sha256`, `vpk_paths.txt` можно не пересоздавать; если запускаешь в чистую папку с нуля, используй `-Categories all` или `-ResumeMissingOnly`.)*

### Что именно должно закрыть пробелы текущего набора:
1. **`vpcf_raw_meta.json` (дельта `233 → 298` + глубина CP):**
   - Полные привязки Control Points (`control_point_configs`, `control_point_bindings`, `emitters`, `lifetimes`, `children_detailed`, `renderers`, `emits_deferred_light`) для новых 65 частиц и всех частиц, где ранее были только плоские номера CP или `PARSED_RERL_ONLY`.
   - **Важное наблюдение из `0086646`:** у родительских частиц вроде `arc_warden_magnetic.vpcf` CP (`CP1` радиус и др.) часто заданы внутри дочерних `.vpcf` (`m_Children`, 7 детей). Для ключевых частиц с пустыми CP у родителя дополнительно проверить дочерние `.vpcf`!
2. **`vmdl_meta.json` (дельта `255 → 283` + `frame_count`/`duration_s`/`events`):**
   - Новые 28 моделей (20 пропов Колизея/арены + 7 Bloodseeker Primeval Predator + `father_treant.vmdl`) + проверка, что `frame_count`, `fps`, `duration_s` и `events` теперь заполнены (исправлена склейка `ASEQ`+`ANIM`/`AGRP`).
   - Проверить альтернативные зимние/электрические модели пропов в `vpk_paths.txt` для замены `radiant_tower001.vmdl` у генераторов Razor.
3. **`soundevents_index.json` (70 банков проекта — ранее было `0/41`!):**
   - После фикса `--- vsndevts block DATA (...) ---` (и с `Source2Viewer-CLI`) выгрузить реальные события из всех 70 банков, отдельно подтвердив: `n_creep_OgreBruiser.Smash.Stun`, `Hero_Pugna.LifeDrain.*`, `Hero_Jakiro.LiquidFire/LiquidFrost`, `Hero_Razor.Attack`, `Ability.static.start/end`, `Ability.PlasmaField`, `Hero_DrowRanger.Multishot.*`, `Hero_Muerta.Ofrenda.Spawn`, `General.Illusion.Destroy`.
4. **`items_subset.json` + `portraits_base.json` (дельта):**
   - `default_item` `ItemDef`s для 6 модульных врагов (`rattletrap`, `tinker`, `ursa`, `hoodwink`, `meepo`, `tiny`) + 4 event-NPC (`oracle`, `phoenix`, `shredder`, `warlock`) + камеры `portraits_base.json` для `chen`, `faceless_void`, `earth_spirit`, `bane`, `frostivus_snowman`, `frostivus_tree`, `radiant_tower001`.
   - Короткая таблица в отчёте: (a) все каменные/заиндевевшие сеты Tiny (для выбора по БЗ §2.3.4 — **не** Frostmoot и **не** Elemental Ice), (b) к какому `ItemDef` (если есть) относятся `lycan/frostivus2018_lycan_savage_beast_*`.
5. **`panorama_hud_meta.json` (штатный Panorama HUD `7052` без запуска игры):**
   - Структурное JSON-дерево ID/тегов/классов (`#health_mana`, `#HealthContainer`, `#ManaContainer`, `#HealthProgress_*`, `#abilities`, `#Ability0..5`, `#ManaCost`, `#Portrait*`) из `panorama/layout/hud/*.vxml_c` (0 сырого XML).
6. **`arena_vmat_meta.json` (25 материалов арены) + отдельная ручная проверка `dota.fgd`:**
   - В `arena_vmat_meta.json` (из `export_dota2_catalog.ps1`): шейдер (`global_lit_simple.vfx` / `multiblend.vfx`), доступные `F_*` флаги (normal/specular/roughness/tint), слоты `Texture*`.
   - Отдельно в отчёте Codex (не парсится экспортёром): список реальных классов света/среды из `game/dota/dota.fgd` (`env_global_light`, `ent_dota_lightinfo`, `light_omni`, `env_cubemap`, `info_overlay`, `prop_static`, `post_processing_volume`).

---

## Этап V — Практический пилот визуального предпросмотра (`Source2Viewer` GUI + CLI)

> **Принцип владельца:** НЕ строить большую систему автоматизации заранее — сначала **практически подтвердить** на 3–5 конкретных примерах, какие визуальные материалы реально получаются и полезны ли они мультимодальным агентам!

Проверить на практике и передать пробные PNG (в `C:\Users\RemoteWork\WinterCoop-Inbox-7052-visual-pilot\`):
1. **Модель с разных ракурсов (PNG):** например, `elder_titan.vmdl` и `treant_cis.vmdl` — 3–4 ракурса (спереди, сбоку, сверху, портретный).
2. **Предпросмотр материалов (PNG):** `cf_palace_floor_tiles_square.vmat_c` и `mod_radiant_winter_000.vmat_c` (вьюер + экспорт текстур `.vtex_c → .png` через `Source2Viewer-CLI`).
3. **Последовательность кадров частиц (PNG):** 3–4 момента времени (`t ≈ 0.2s, 0.8s, 1.5s`) на 2 реальных эффектах (например, `lich_chain_frost.vpcf` и `enigma_blackhole.vpcf` или `tusk_ice_shards_model.vpcf`).
4. **Предпросмотр анимации (PNG):** 2–3 ключевых кадра анимации (например, `cast1_echo_stomp_anim` у Elder Titan или бег/удар `treant_cis`).
5. **Экспорт 1 модели с материалами и анимациями:** проверить команду `Source2Viewer-CLI.exe --gltf_export_format glb --gltf_export_materials --gltf_export_animations --gltf_textures_adapt` на 1 модели (`treant_cis.vmdl_c`), зафиксировать результат и размер (сам `.glb` в репозиторий не класть!).
6. **Оценка пакетной автоматизации:** практически проверить, можно ли снимать скриншоты из `Source2Viewer` пакетно (CLI / MCP / HTTP / скрипт рендерера `ValveResourceFormat.Renderer`) или только вручную через GUI; зафиксировать трудозатраты и честный вердикт.

---

## Этап B — Изолированные технические запуски Dota 2 / Workshop Tools

> **ЖЁСТКАЯ ИЗОЛЯЦИЯ:** НЕ модифицировать существующую установленную папку `winter_coop` (Package 3) и НЕ устанавливать Package 7! Использовать строго отдельный временный аддон-песочницу (например, `wc_probe_<id>`), удалить его после пробы, и подтвердить SHA-256 неизменность живой сборки `winter_coop`. **НЕ играть матч и НЕ оценивать баланс.**

1. **B1 — Нативная экипировка и анимированные портреты (лог консоли + 2–3 PNG-скриншота портретов):**
   - Кейс 1 (`npc_dota_creature` + `Creature.AttachWearables`): проверить `npc_winter_elder_titan_boss`, `npc_winter_blood` (`22806..22812` Primeval Predator), `npc_winter_prophet` (`9657..9687` Winter Revenant) — видны ли вещи в мире и в 3D-портрете, кадрирование при `ModelScale 1.35–1.55`, 0 ошибок `ItemDef` в консоли.
   - Кейс 2 (герой с `DisableWearables="1"`): проверить `SpawnEntityFromTableSynchronous("dota_item_wearable", {model=...})` + `SetOwner` + `FollowEntity(h, true)` — рендерится ли вещь в мире **и в `<DOTAPortrait>`**, либо создаётся невидимая сущность без `CEconItem`? Если невидима или отсутствует в портрете — протестировать рабочую альтернативу (например, снятие `DisableWearables` + замена/скрытие стоковых слотов, `CreateUnitByName` или `AttachWearables`).
   - Кейс 3 (Зеркальная копия `CreateUnitByName("npc_dota_hero_*")`): проверить `SetRenderColor` на `wcOutfit` и `SwapItems(curSlot, DOTA_ITEM_NEUTRAL_SLOT)` (`16`).
2. **B2 — `F6` Panorama Debugger и нативные API:**
   - Снять фактическое дерево живых панелей `#health_mana`, `#HealthContainer`, `#ManaContainer`, `#HealthProgress_Left/Right`, `#abilities -> #Ability0..5 -> #ManaCost`, `#PortraitContainer` (особенно динамически создаваемые C++-узлы).
   - Проверить поведение `Abilities.GetManaCost(abIdx)` при `MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING = 100` (и при возможности нативные референсы `huskar_blood_magic` / Ogre Magi Scepter).
3. **B3 — Точечная техническая проверка 2–3 высокорисковых эффектов (если удобно в том же изолированном запуске):**
   - Спавн леса Treant (`CreateTempTreeWithModel` + логи `[WC][Treant]`),
   - Brewmaster `wc_clap` (`modifier_wc_walrus_launch` `LUA_MODIFIER_MOTION_VERTICAL` + логи `[WC][Brewmaster]`),
   - Штатный синий HUD Лича + композитная орбита `lich_chain_frost.vpcf` (скриншот HUD + орбиты).

---

## Формат возврата (по SSH, gitignored)

1. `C:\Users\RemoteWork\WinterCoop-Inbox-7052-existing\` — уже собранные ранее материалы Codex (`214/233`, `255/255`, `41/41`, `128/128`, `ItemDef`) без повторного прогона.
2. `E:\Projects\tempdoner\local_vpk_cache\auto-7052-v2\` — санитизированный дельта-/полный каталог (строго 9 JSON/TXT-файлов, `sanitizer=PASS`, 0 бинарников Valve).
3. `C:\Users\RemoteWork\WinterCoop-Inbox-7052-visual-pilot\` — пробные PNG-скриншоты Этапа V и Этапа B + итоговый технический отчёт `.md` с ответами по пунктам 0, A, V, B и подтверждением, что основная сборка `winter_coop` не изменена.
