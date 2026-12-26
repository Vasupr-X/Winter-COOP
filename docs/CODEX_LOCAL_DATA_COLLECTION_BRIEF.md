# Codex Local Technical Data Collection Brief (Dota 2 Patch 7052)

> **Режим:** ТОЛЬКО локальный сбор технических метаданных и диагностических отчётов.  
> **Package 7 / накопленные изменения на `dev/r7-trunk` сейчас НЕ компилировать и НЕ устанавливать.**  
> **Запрещено:** менять установленную сборку аддона, изменять `main`, копировать в репозиторий или архив бинарники Valve (`.vpk`, `.vmdl_c`, `.vpcf_c`, `.vmat_c`, `.vtex_c`, `.vsnd_c`, `.vxml_c`), исходники Lua Valve, полные сырые `items_game.txt` / `portraits.txt`, устанавливать Python/менять глобальный `PATH` или запускать Dota 2 / Steam без явного разрешения владельца (см. Этап B).

---

## 0. Синхронизация и проверка `Source2Viewer-CLI`

1. Подтянуть актуальный `dev/r7-trunk` с экспортёром **v2.0.0** (`tools/export_dota2_catalog.ps1`) и расширенным `docs/reference/dota2/catalog/filter_manifest.json` (`298` VPCF, `283` VMDL, `70` soundbanks, `25` VMAT арены, `10` Panorama HUD фильтров):
   ```powershell
   git fetch origin dev/r7-trunk
   git checkout dev/r7-trunk
   git pull --ff-only origin dev/r7-trunk
   ```
2. Проверить наличие `Source2Viewer-CLI.exe`. Если отсутствует **и владелец одобрил загрузку**:
   - Скачать **только** из официального репозитория [`ValveResourceFormat/ValveResourceFormat`](https://github.com/ValveResourceFormat/ValveResourceFormat/releases) автономный Windows x64 архив `cli-windows-x64.zip` (self-contained, без установки .NET).
   - Зафиксировать в отчёте: версию релиза, URL, SHA-256 архива и `Source2Viewer-CLI.exe`, вывод `Source2Viewer-CLI.exe --help`.
   - Распаковать локально вне репозитория (например, `C:\Tools\Source2Viewer-CLI\`).

---

## Этап A — Полный областной экспорт метаданных (БЕЗ запуска Dota 2)

Выполнить одну детерминированную команду:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_dota2_catalog.ps1 `
  -DotaRoot "D:\SteamLibrary\steamapps\common\dota 2 beta" `
  -OutDir "<local_cache_dir>\auto-7052-v2" `
  -S2VCli "<path_to>\Source2Viewer-CLI.exe" `
  -Categories all
```

Проверить, что `sanitizer=PASS` и все **9** лёгких JSON/TXT-файлов (`export_meta.json`, `vpk_paths.txt`, `vmdl_meta.json`, `vpcf_raw_meta.json`, `soundevents_index.json`, `items_subset.json`, `portraits_base.json`, `arena_vmat_meta.json`, `panorama_hud_meta.json`) имеют статус `FULL` (либо честный разбор в `error_breakdown`):

1. **`vpcf_raw_meta.json` (298 используемых и плановых `.vpcf`):**
   - `control_points_used`, `control_point_configs` (`m_ControlPointConfigurationsList`: `attach_type`, `entity_name`, `attachment_name`, `vec_offset`, `ang_offset`),
   - `control_point_bindings` (по каждому CP: секция, класс оператора/инициализатора/рендерера, параметр, `m_nFieldOutput`),
   - `emitters`, `lifetimes`, `children_detailed` (`path`, `delay`, `end_cap`, `disable_child`), `renderers` + `emits_deferred_light`.
2. **`vmdl_meta.json` (283 модели: герои, боссы, капитаны, враги, призывы, ~20 пропов Колизея):**
   - `bounds_min/max`, `attachments` + `attachments_detailed` (`influence_bone`, `offset`), `sequences` (`name`, `activity`, `frame_count`, `fps`, `duration_s`, `looping`, `events`), `activities`, `skins`, `bodygroups`, `materials`.
   - Особо проверить наличие костей (`attach_hitloc`, `attach_attack1/2`, `attach_weapon_chain_rt`) у `radiant_tower001.vmdl`, `n_creep_ogre_med/lrg.vmdl`, `jakiro.vmdl`, `razor.vmdl`, `pudge_cute.vmdl`, плюс альтернативные зимние/электрические модели для генераторов Razor.
3. **`items_subset.json` + `portraits_base.json`:**
   - `ItemDef` всех 18 активных + 2 отложенных героев, 7 боссов, Старого Года, капитанов (`blood`, `prophet`, `tiny`), 6 модульных врагов (`rattletrap`, `tinker`, `ursa`, `hoodwink`, `meepo`, `tiny`, включая `prefab="default_item"`), и 4 event-NPC (`oracle`, `phoenix`, `shredder`, `warlock`).
   - Отдельная короткая таблица в отчёте (без сырого `items_game.txt`):
     - Все сеты/предметы Tiny (чтобы выбрать каменный заиндевевший сет — **не** Frostmoot и **не** Elemental Ice);
     - К какому `ItemDef` (если есть) относятся модели `lycan/frostivus2018_lycan_savage_beast_*`;
     - Подтверждение базовых камер портретов для `chen`, `faceless_void`, `earth_spirit`, `bane`, `frostivus_snowman`, `frostivus_tree`, `radiant_tower001`.
4. **`panorama_hud_meta.json` (штатный Panorama HUD патча `7052` без запуска игры):**
   - Структурное JSON-дерево ID/тегов/классов (`#health_mana`, `#HealthContainer`, `#ManaContainer`, `#HealthProgress_*`, `#abilities`, `#Ability0..5`, `#ManaCost`, `#Portrait*`) из `panorama/layout/hud/*.vxml_c` (0 сырого XML).
5. **`soundevents_index.json` (70 банков проекта):**
   - Точные имена, `type`, `base`, `mixgroup`, `is_loop_hint`, `vsnd_count` — особо подтвердить `n_creep_OgreBruiser.Smash.Stun`, `Hero_Pugna.LifeDrain.*`, `Hero_Jakiro.LiquidFire/LiquidFrost`, `Hero_Razor.Attack`, `Ability.static.start/end`, `Ability.PlasmaField`, `Hero_DrowRanger.Multishot.*`, `Hero_Muerta.Ofrenda.Spawn`, `General.Illusion.Destroy`.
6. **`arena_vmat_meta.json` (25 материалов арены) + проверка `dota.fgd`:**
   - Шейдер (`global_lit_simple.vfx` / `multiblend.vfx`), доступные `F_*` флаги (normal/specular/roughness/tint), слоты `Texture*`.
   - Список поддерживаемых классов освещения и сцены в локальном `dota.fgd` (`env_global_light`, `ent_dota_lightinfo`, `light_omni`, `env_cubemap`, `info_overlay`, `prop_static`, `post_processing_volume`).
7. **Исследование инструментов предпросмотра Source 2:**
   - Подтвердить флаги `Source2Viewer-CLI.exe --help` (`.vtex_c → .png`, `.vmdl_c → .gltf`, наличие/отсутствие headless render).
   - Список CLI-утилит в `game\bin\win64` и их реальная пригодность для безголового предпросмотра.
   - Если владелец отдельно одобрит `Source2Viewer.exe` (GUI) — оценить практичность снятия PNG-превью 3–5 образцов (частица/модель/материал) без запуска Steam/Dota 2.

---

## Этап B — ТОЛЬКО при отдельном явном согласии владельца (живые L3-пробы)

Не выполнять без явного «да» от владельца!
- **B1 (Портреты и нативные wearables):**
  1. `npc_dota_creature` с `Creature.AttachWearables` (Elder Titan, Bloodseeker `22806..22812`, Death Prophet `9657..9687`) — отображение в мире и 3D-портрете, кадрирование при `ModelScale 1.35–1.55`, отсутствие ошибок `ItemDef` в консоли.
  2. Герой с `DisableWearables="1"` + `SpawnEntityFromTableSynchronous("dota_item_wearable", {model=...})` + `SetOwner` + `FollowEntity(h, true)` — видимость в мире и в `<DOTAPortrait>` (или доказательство, что без `CEconItem` сущность невидима → проверка рабочей альтернативы).
  3. Зеркальная копия (`CreateUnitByName("npc_dota_hero_*", ...)`) + `SetRenderColor` на `wcOutfit` + `SwapItems(curSlot, DOTA_ITEM_NEUTRAL_SLOT)`.
- **B2 (Живой `F6` Panorama HUD и Huskar/Ogre референсы):**
  - Если `.vxml_c` оставит неясность по динамически создаваемым C++-панелям (`#Ability0..5 -> #ManaCost`, `#HealthProgress_Left/Right`) или поведению `Abilities.GetManaCost()` при `MANACOST_PERCENTAGE_STACKING=100`, снять точное дерево через `F6`.

---

## Формат возврата

Передать через SSH в `E:\Projects\tempdoner\local_vpk_cache\auto-7052-v2\` (gitignored):
- строго **9** санитизированных файлов из `-OutDir` (0 бинарников Valve),
- краткий технический отчёт (`.md`) с ответами по пунктам 0, A1–A7 (и B1–B2 при одобрении).
