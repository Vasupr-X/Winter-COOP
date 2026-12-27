# Valve PvE Technical Research Dossier (Aghanim's Labyrinth, Continuum Conundrum, Dark Moon & ModDota)

> **Date:** 2026-12-27  
> **Scope:** Technical mechanisms from Valve's official Dota 2 PvE custom games (`aghanim`, `aghanim2`, `dark_moon`, `frostivus`), `ModDota/API`, `dota.fgd`, SteamDB, and Valve Workshop docs relevant to Winter Coop R7.
>
> **Epistemic Transparency Notice:**
> Valve's proprietary Lua source files under `game/dota_addons/aghanim/scripts/vscripts/` (`encounters/*.lua`, `event_npcs/`, `hub_shops.txt` contents, `minor_ability_upgrades/`) and `dark_moon` / `siltbreaker` addon Lua files are not publicly indexed verbatim via web search. Every claim below is tagged:
> - **`[VERIFIED]`** — backed directly by retrieved API dumps (`ModDota/API`, `dota.fgd`), official Workshop docs, SteamDB/Liquipedia/Reddit primary facts, or open-source repo snippets.
> - **`[COMMUNITY / MODDOTA]`** — established ModDota / `customgames.ru` / open-source custom game pattern (not verified line-for-line against Valve's `aghanim` VPK).
> - **`[HYPOTHESIS — VERIFY AT L2/L3]`** — plausible recommendation or conflicting community report that must be verified in local Dota 2 VPK or L3 engine test before trusting.
> - **`[UNAVAILABLE VIA WEB — INSPECT LOCALLY]`** — requires local Dota 2 client / VPK extraction (`ValveResourceFormat` / Source 2 Viewer) by host/Codex (`L3_ENGINE_TECH`).

---

## 1. Hero & Modular Unit Wearables / Cosmetics (Preventing Chopped-Up Models / "Огрызки")

### 1.1 Attaching Cosmetics to `npc_dota_creature` vs Playable Heroes
- **`[VERIFIED]` `Creature.AttachWearables` in `npc_units_custom.txt`:**
  - Supported specifically for `"BaseClass" "npc_dota_creature"` (does not work directly on standard lane creep base classes like `npc_dota_creep_lane`).
  - Accepts numeric `ItemDef` IDs from `items_game.txt` (tracked in `SteamDatabase/GameTracking-Dota2`) or `"default"` (`[COMMUNITY / MODDOTA]` — verify `"default"` per hero at L3).
  - Precache rule: referenced wearable `.vmdl` paths should be precached to prevent missing models or spawn errors.
- **`[COMMUNITY / MODDOTA]` `SpawnEntityFromTableSynchronous("prop_dynamic", ...)` + `FollowEntity(target, true)`:**
  - Used to clone a hero's equipped `dota_item_wearable` models onto a dummy/clone/creature or attach modular sub-models.
  - **Tradeoff:** `prop_dynamic` is a visual bone-merged prop, not a real `dota_item_wearable` / `CEconWearable` loadout slot — so `items_game` `visual_modifiers` (`bodygroup_visibility`, `model_skin`, `particle_create`, `.vsnap`, `activity`, `additional_wearable`) and native animated portrait bindings are NOT automatically inherited.
- **`[VERIFIED]` `dota_item_wearable` & `CDOTA_BaseNPC_Hero:GetTogglableWearable(nSlotType)`:**
  - Exposed in `ModDota/API` (`script_help2.lua`).
  - Personas change skeleton and attachment points completely — attaching default-skeleton wearables to a persona skeleton breaks or clips.

### 1.2 Why Stripping `dota_item_wearable` Turns Heroes Into "Огрызки"
- **`[VERIFIED — Official Dota 2 Workshop Docs]` Modular slot-split hero architecture:**
  - Valve splits modern humanoid/modular heroes into separate slot `.vmdl` / `dota_item_wearable` meshes (`head`, `torso`/`armor`, `arms`/`gloves`, `legs`/`belt`, `weapon`, `back`, `shoulder`) weighted to the shared hero skeleton.
  - Setting `"DisableWearables" "1"` in `npc_heroes_custom.txt` or blindly calling `UTIL_Remove(child)` on `dota_item_wearable` deletes **essential default body-part wearables** that are not baked into the base `.vmdl` and risks entity slot reuse warnings (`Forcing ExecuteQueuedOperations due to entity slot re-use`).
- **Actionable Rules for Winter Coop:**
  1. **Playable heroes (`npc_dota_hero_*`):** Never set `"DisableWearables" "1"` or blindly `UTIL_Remove` `dota_item_wearable` children. Preserve native Valve/Steam wearables; if hiding temporarily during morph/flight, use `AddEffects(EF_NODRAW)` / `RemoveEffects(EF_NODRAW)` instead of deletion.
  2. **Hero-model NPCs/bosses/enemies (`npc_dota_creature`):** Use `Creature.AttachWearables` with patch-7052-verified numeric `ItemDef`s (+ precache), following the proven `npc_winter_elder_titan_boss` template.
  3. **Custom portraits (`portraits_custom.txt`):** `[VERIFIED]` addon override path is `game/dota_addons/<addon>/scripts/npc/portraits_custom.txt` (`PreferModelNames`, `DefaultActivity`, `PortraitLightPosition`, `PortraitLightAngles`, `PortraitLightFOV`, `PortraitCameraDistance`), verified per-model at L3/L4.

---

## 2. Custom PvE Merchants & Interactive NPCs (Safe Rooms / Hub Rooms)

- **`[VERIFIED]` `dota.fgd` entities:**
  - `ent_dota_shop` (`shoptype`: `0=Home`, `1=Side`, `2=Secret`, `6=Custom`).
  - `trigger_dota` (solid trigger with `wait`, `filtername`, `Toggle`).
  - `point_simple_obstruction` (`dota_obstruction("models/editor/simple_obstruction.vmdl")`, `CDOTA_SimpleObstruction:IsEnabled()`, `SetEnabled(bEnabled, bForce)`).
- **`[VERIFIED]` Aghanim's Labyrinth hub (`dota_addons/aghanim`):**
  - Uses `hub_shops.txt` and Bristleback's "Bristle's Baubles" shop between rooms (`[UNAVAILABLE VIA WEB — INSPECT LOCALLY]` for verbatim Lua).
  - `modifier_shopkeeper` is a custom Lua modifier (not a hardcoded native Valve API) applying `MODIFIER_STATE_INVULNERABLE`, `MODIFIER_STATE_NO_UNIT_COLLISION`, `MODIFIER_STATE_STUNNED` / `ABSOLUTE_NO_DAMAGE_*`.
- **`[COMMUNITY / MODDOTA]` Multi-Player Merchant & NPC Interaction Pattern:**
  1. Spawn invulnerable `npc_dota_creature` vendor/NPC with idle animations and debounce-guarded greeting soundevents.
  2. Dual interaction: `ExecuteOrderFilter` intercepts `DOTA_UNIT_ORDER_MOVE_TO_TARGET` / `ATTACK_TARGET` / `CAST_TARGET` targeting the NPC (if within range -> open per-player UI and `return false`; if farther -> move into stand-off range and auto-open on arrival) + periodic proximity check auto-closes modal when walking away.
  3. **Per-player isolation:** ALWAYS use `CustomGameEventManager:Send_ServerToPlayer(player, ...)` (never broadcast open/close to all clients). Re-validate player ownership, hero alive state, proximity (in `"game"` mode), currency, stock, and inventory slots authoritatively on the server.

---

## 3. Dynamic Ability Cost & Native HUD Integration (Reverse-Huskar / Current-% Vital Mana)

- **`[COMMUNITY / MODDOTA]` `MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL`:**
  - Intercepts keys inside `AbilityValues` / `AbilitySpecial`; always call `keys.ability:GetLevelSpecialValueNoOverride(name, level)` to avoid recursion.
- **`[VERIFIED]` `CDOTA_Ability_Lua:GetManaCost(iLevel)`:**
  - Runs on BOTH Server VM and Client VM so native HUD icons render live costs. Handle `iLevel == -1` via `self:GetLevel()`. Never call server-only APIs inside Client VM paths.
- **`[VERIFIED — ModDota]` Server → Client VM Sync:**
  - `SetStackCount`/`GetStackCount` (integers, lowest overhead), `CustomTransmitterData` (`SetHasCustomTransmitterData(true)`, `AddCustomTransmitterData`, `HandleCustomTransmitterData`, `SendBuffRefreshToClients()`), or `CustomNetTables` (Panorama JS).
  - `[HYPOTHESIS — VERIFY AT L3]` Confirm Client VM `GetMana()` / `CustomTransmitterData` cadence for dynamic current-% costs (`15%` / `25%`).
- **`[HYPOTHESIS — VERIFY AT L3]` Sign-Convention Warning:**
  - Community docs disagree on the sign convention of `MODIFIER_PROPERTY_MANACOST_PERCENTAGE` vs `MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING`. Never guess either sign without L3 verification.

---

## 4. Native-First Ability Patterns (Ice Shards Walls, Channeled Aim, Cleanup)

- **`[VERIFIED]` Solid Ice Walls (`point_simple_obstruction`):**
  - Spawn with `SpawnEntityFromTableSynchronous("point_simple_obstruction", { origin = pos })`.
  - **Not dynamically scalable** via `SetModelScale()` — construct curved/П-shaped walls as an array of points along the wall geometry, fire `SetEnabled(false, true)` / `"Disable"` before `UTIL_Remove(obs)`, and pair with correctly sized visible shard geometry (`crystal_maiden_ice.vmdl` rather than tiny 16u `ice_shards.vmdl`).
  - Alternative: `CreateTempTree(vLocation, flDuration)` for destructible tree barriers (e.g., Timbersaw trial / Treant).
- **`[VERIFIED]` Channeled Steering (`drow_ranger_multishot`, `phoenix_sun_ray`):**
  - `OnSpellStart` -> `OnChannelThink` -> `OnChannelFinish(bInterrupted)`; combine `DOTA_ABILITY_BEHAVIOR_DIRECTIONAL` + turn-rate/facing control and guard all exit paths (`OnChannelFinish`, `OnDestroy`, owner death, encounter reset) with explicit particle (`DestroyParticle` + `ReleaseParticleIndex`) and entity (`UTIL_Remove`) cleanup to prevent entity-slot exhaustion.

---

## 5. PvE Encounter Events & Anti-Cheese Lessons (Aghanim's Labyrinth & Dark Moon)

- **`[VERIFIED]` Aghanim's Labyrinth (`dota_addons/aghanim`):**
  - Encounter controller base class `CMapEncounter`, `room_tables_2021.lua`, deterministic `CreateUniformRandomStream(seed)`, developer test commands (`fast_test_encounter`, `aghanim_reset_encounter`, `win_encounter`).
  - **Rizzrack / Timbersaw boss lesson:** fragile treant minion waves restoring HP/mana on kill act as pacing/recovery valves.
  - **Phoenix / Long-Range Cheese lesson:** enforce arena boundary / aggro leash rules on all bosses so ranged heroes cannot damage bosses from outside activation bounds.
  - **Dark Moon Invoker lesson:** oversized boss mana pools can be exploited by %-mana-burn mechanics — audit boss mana pools against %-burn items/gifts.
  - **Supernova egg defense reference:** open-source Lua implementations (`Elfansoer/dota-2-lua-abilities`, `Pizzalol/SpellLibrary`) model pip hit-count tracking (hero vs creep hits), invulnerable egg state, and rebirth AoE stun/heal.

---

## 6. Local Codex (`L3_ENGINE_TECH`) Extraction Targets (Optional Future Batch)
If deeper Valve event references are needed later, inspect locally via Source 2 Viewer / `ValveResourceFormat`:
- `game/dota_addons/aghanim/scripts/npc/npc_units_custom.txt` & `portraits_custom.txt`
- `game/dota_addons/aghanim/scripts/hub_shops.txt` (exact path via VRF search)
- `game/dota_addons/aghanim/scripts/vscripts/encounters/` & `room_tables_2021.lua`

## 7. Sources
- `https://moddota.com/` | `https://github.com/ModDota/API` | `https://github.com/ModDota/dota-tutorial`
- `https://developer.valvesoftware.com/wiki/Dota_2_Workshop_Tools` | `https://github.com/ValveResourceFormat/ValveResourceFormat`
- `https://github.com/ValveSoftware/Dota-2` | `https://github.com/Elfansoer/dota-2-lua-abilities` | `https://github.com/Pizzalol/SpellLibrary` | `https://github.com/Pizzalol/twrpg` | `https://github.com/XavierCHN/cloudforged`
- `https://liquipedia.net/dota2/Aghanim%27s_Labyrinth` | `https://liquipedia.net/dota2/Aghanim%27s_Labyrinth:_The_Continuum_Conundrum`
- Grounded community references: `customgames.ru`, `steamdb.info`, `steampowered.com` Workshop Docs, `reddit.com/r/DotA2` & `r/Dota2Modding`, `source2.wiki`.
