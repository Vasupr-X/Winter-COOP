# Winter Coop Simulation Lab — Stage 4 Technical & MARL Contract (Heroes, 3×3 Gift Draft & Co-Evolution)

This contract freezes the Stage 4 interfaces inside `E:\Projects\tempdoner\.worktrees\wc-simulation\simulation\` so Lua adapters, Hero & Horde policy bridges, Python MAPPO trainers, pure-Lua exporters, and the portable/interactive 2D viewer interoperate seamlessly.

---

## 1. Supported Roster, Encounters & Bosses (Stage 4)

### 1.1 Supported Heroes (7 Full Real-Lua Kits, Any 4-Hero Team)
- **Preset `"v2_core"` (Owner Proposed):** `npc_dota_hero_sven`, `npc_dota_hero_drow_ranger`, `npc_dota_hero_wisp`, `npc_dota_hero_pudge`
- **Preset `"v1_classic"` (Verified Regression Baseline):** `npc_dota_hero_juggernaut`, `npc_dota_hero_puck`, `npc_dota_hero_bounty_hunter`, `npc_dota_hero_sven`
- **Custom Teams:** Any 4-element subset of the 7 supported heroes (architecture scales cleanly to all 18 beta heroes via hero archetype/role conditioning).

### 1.2 Supported Real Encounters & Bosses (Zero Native C++ Creep Abilities)
- **Normal Encounters (4):** `trolls`, `forest`, `bears`, `mechanical`
- **Bosses (3):** `ogre_duo`, `enigma`, `razor`
- **Full Release-Rules Mini-Campaign (`--release-campaign`):**
  - `DRAFT_1 (3×3 gifts)` -> `trolls` -> `REST_NORMAL` (no auto HP/mana refill, frozen CDs, real `Economy` reward) -> `forest` -> `REST_NORMAL` -> `ogre_duo` (Boss 1) -> `REST_BOSS` (full HP/mana/CD reset + `DRAFT_2`) -> `bears` -> `REST_NORMAL` -> `enigma` (Boss 2) -> `REST_BOSS` (`DRAFT_3`) -> `mechanical`!
  - Uses real `winter/run.lua` 3-heart individual revive (`4s` revive on spot without CD reset, 1st full team wipe emergency rescue, 2nd full wipe permanent defeat).

---

## 2. Release-Rules 3×3 Gift Draft Contract (`simulation/lua/gift_draft.lua`)

Strictly mirrors KB §1.2, §1.4, §14.1 and `winter/common_gifts.lua` + `winter/gifts.lua`:
- **3 Draft Stages per run:** Stage 1 (before Fight 1), Stage 2 (after Boss 1), Stage 3 (after Boss 2).
- **3 Random Distinct Eligible Options per Hero per Draft** drawn via deterministic `winter/rng.lua`:
  - Max **2 personal gifts** per hero across the run (`personalCount < 2`), never duplicating owned personal or common gifts.
  - **Transforming / slot-swapping gift priority:** While a hero has `personalCount < 2` and unowned transforming/slot-swapping personal gifts remain, at least 1 offered slot prioritizes an unowned transforming/slot-swapping personal gift (exact personal-vs-common weights remain configurable in `GiftDraft.CFG` pending final KB owner ruling).
  - **All 8 R6 Common Gifts (`CommonGifts.CATALOG`)** participate (`merchants_favor`, `rune_stash`, `roomy_backpack`, `flawless`, `panic_attack`, `heritage`, `guardian_golem`, `second_wind`) and are applied via real `CommonGifts.grant(pid, giftId, personalCount, "game")`.
- **Activation:** Personal gift choices set `m.on[slot] = 1` and invoke real `Gifts.sync(pid, m)` (never granting all 4 gifts in release mode!).
- **Trace Recording:** Each draft emits a structured event:
  ```json
  {"t": 10.0, "type": "gift_draft", "hero_id": "h_0", "hero": "drow_ranger", "stage": 1, "offered": [{"kind": "personal", "id": 3, "title": "Multishot", "transforming": true}, ...], "chosen_idx": 1, "chosen_title": "Multishot", "owned_personal": [3], "owned_common": []}
  ```

---

## 3. Hostile Hero AoE Hazards (`team = DOTA_TEAM_GOODGUYS = 2`)

Registered into real `EM.objects:registerHazard(...)` by `wc_runtime.lua` using numeric `team = 2` (`DOTA_TEAM_GOODGUYS`) so `HordeAI` / `HordePolicyBridge` treat them as **hostile to enemies** (`2 ~= 3`) while `HeroBots` / `HeroPolicyBridge` treat them as **friendly**:
- `wc_dash` (Juggernaut ring, `r=260u`), `wc_orb` (Puck orb, `r=225u`), `wc_anchor` (Puck coil, `r=375u`), `wc_sven_storm_bolt` (impact telegraph `r=255u`), `wc_drow_slide_multishot` (aim cone `r=260u` along aim vector), `drow_ranger_wave_of_silence` (wall/wave `r=240u`), `pudge_rot` (aura `r=250u` + gas cloud `r=380u`), `wc_rotate` (Io big spirit `r=150u`).

---

## 4. Behavioral Parity Fix (`external` vs `exported_lua` — Requirement #7)

To guarantee exact behavioral correspondence between Python MAPPO (`external`) and zero-dependency pure Lua (`lua_policy`):
- Both modes share the exact same observation builder (`buildUnitObs`) and action executor (`_executeAction`).
- **`sync_mode = "step_sync"` (Parity Verification Mode):**
  - `rl_worker.lua` pauses `reset` immediately after wave-0 spawns **before** any `HordeAI:decide` has fallen back to baseline, and in `"lua_policy"` + `"step_sync"`, Lua caches each unit's `obs -> exported_policy.act(obs)` (and for heroes, `obs, mask -> exported_hero_policy.act(obs, mask)`) at the exact same step boundaries as Python `"external"`.
  - **Contract:** Over an entire episode on identical seed & cadence with `"step_sync"`, canonical per-step trajectory `sha256` hash matches (`external_hash == lua_hash`) and `mean_reward` / `total_reward` difference `< 1e-6` across multi-seed HordeAI (`v1_classic`/`v2_core`, `all4`/`draft`, `trolls`/`forest`) AND Hero (`v2_core` + `draft`) checks!
- **`sync_mode = "live_decide"` (Native Production Mode):**
  - `lua_policy` evaluates `exported_policy.act(obs)` live inside `_interceptDecide` for every unit (including newly spawned units, `0` fallbacks). Because `live_decide` acts immediately on newly spawned units and at live tick boundaries (whereas `step_sync` holds step-boundary actions), its trajectory differs from `step_sync` (~15–20% fewer/different decisions); both are reported transparently.

---

## 5. Allied Hero MARL Contract (`OBS_DIM_HERO = 44`, `ACT_DIM_HERO = 10`, `GLOBAL_DIM_HERO = 10`)

### 5.1 Hero Local Observation (`OBS_DIM_HERO = 44`, Strict Fairness — Zero Hidden Info)
- Enemy observations use **shared allied team day vision (`1800u` from any alive allied hero)** matching Dota 2 PvE team vision rules; zero hidden enemy cooldowns, zero future wave spawns, and zero hidden game state.
- **Action Mask (`action_mask[0..9]`):** Legal action mask passed to both PyTorch `HeroActor` and pure-Lua `M.act(obs, mask)`. `A2`/`A3`/`A4` (spell casts) are legal ONLY when a matching ability is ready with valid target in range (zero omnibus attack/evade fallbacks).
- **Draft Training Scope:** Single-encounter training trains Draft Stage 1 (`draft_stage=1/3`) using length- and hero-count-normalized episodic return (`mean_step_reward + outcome_bonus - deaths_pen`); Draft Stages 2 & 3 execute cleanly in campaign runs and will be trained natively in Stage 5 multi-fight rollouts.

| Indices | Count | Feature |
| :--- | ---: | :--- |
| `0..6` | 7 | `hero_id_onehot` (`[sven, drow_ranger, wisp, pudge, juggernaut, puck, bounty_hunter]`) |
| `7..12` | 6 | Self state: `[hp_pct, mana_pct, dist_center/1920, atk_range/800, is_cc_or_silenced, nearest_enemy_dist/1350]` |
| `13..20` | 8 | Active ability state (4 slots): `[ready_0..3 (4), is_transformed_0..3 (4)]` — dynamically updates immediately after each 3×3 gift draft! |
| `21..22` | 2 | Owned gift counts: `[personal_count/2, common_count/3]` |
| `23..28` | 6 | Nearest & lowest-HP ally: `[near_dx/1350, near_dy/1350, near_hp_pct, low_dx/1350, low_dy/1350, low_hp_pct]` |
| `29..37` | 9 | Nearest & priority enemy (support/caster/captain/boss): `[near_dx/1350, near_dy/1350, near_dist/1350, near_hp_pct, near_is_boss, prio_dx/1350, prio_dy/1350, prio_dist/1350, prio_hp_pct]` |
| `38..40` | 3 | Nearest hostile enemy/boss hazard: `[hazard_prox (0..1), escape_dx, escape_dy]` |
| `41..43` | 3 | Human/team ping command vector: `[ping_mode (-1=retreat,0=none,+1=focus/engage), ping_dx/1350, ping_dy/1350]` |

### 5.2 Centralized Hero Critic Context (`GLOBAL_DIM_HERO = 10`, Training Only — Discarded on Export)
`[alive_heroes/4, avg_hero_hp, alive_enemies/16, alive_bosses/2, boss_hp_pct, director_intensity, elapsed_norm, total_hearts_norm, hero_spread_norm, stage_is_boss]`

### 5.3 Hero Discrete Tactical Action Space (`ACT_DIM_HERO = 10`, Executed via Real `ExecuteOrderFromTable`)

| ID | Enum | Execution Behavior |
| :--- | :--- | :--- |
| `0` | `ATTACK_NEAREST` | Auto-attack nearest alive enemy/boss |
| `1` | `FOCUS_PRIORITY` | Focus-fire priority threat (`support -> caster -> captain -> boss -> lowest HP`) |
| `2` | `CAST_PRIMARY` | Cast primary offensive spell (`wc_sven_storm_bolt`/`wc_drow_slide_multishot`/`wc_link`/`wc_reverse_hook`/`wc_dash`/`wc_orb`/`wc_toss`) adapting automatically to active gift transformation |
| `3` | `CAST_CONTROL_ULT` | Cast secondary/control/ult (`drow_ranger_wave_of_silence`/`wc_rotate`/`pudge_dismember`/`wc_steps`/`wc_anchor`/`sven_warcry`/`wc_track`) |
| `4` | `CAST_UTILITY_DEFENSE` | Cast defensive/utility (`wisp_overcharge`/`wc_move`/`pudge_rot`/`pudge_flesh_heap`/`wc_dance`/`wc_phase`/`sven_gods_strength`) |
| `5` | `KITE_SAFE_SPACE` | Reposition away from enemy melee centroid toward optimal attack range (clamped walkable) |
| `6` | `EVADE_HAZARD` | Proactive dodge along hostile hazard escape vector (`hz.radius + 150u`) |
| `7` | `PEEL_LOW_ALLY` | Move toward lowest-HP endangered ally & intercept/attack its closest attacker (for Io: link/heal; for tanks: body-block/stun) |
| `8` | `REGROUP_TEAM` | Move toward alive team centroid (or obey human teammate ping target) |
| `9` | `FLANK_BACKLINE` | Arc around enemy frontline toward priority support/caster/boss flank |

### 5.4 Game-Design-Aligned Hero Reward (Individual + Cooperative Team Shaping)
- **`r_combat_progress`:** Capped reward for dealing damage to enemies/bosses & securing kills (team-shared kill credit so supports like Io get rewarded for enabling kills!).
- **`r_survival_dodge`:** Penalty for taking avoidable damage or standing inside hostile enemy/boss telegraphs (`ogre smash/leap/fissures`, `troll_net`); reward for cleanly dodging out of a telegraph; strong penalty for dying.
- **`r_teamwork_role`:** Rewards Io healing/linking allies, melee tanks absorbing frontline/peeling endangered allies, ranged carries (`Drow`/`Puck`) maintaining safe standoff, and following team/human pings; penalizes stalling/oscillation.
- **`r_ability_usage`:** Small positive credit when a spell cast lands damage/control/heal (especially transformed gift abilities!), preventing passive auto-attack-only policies.

### 5.5 Gift Draft Policy (`DRAFT_FEAT_DIM = 12` per Candidate Option -> 3 Scores -> Pick `0..2`)
- Per candidate option `i in {0, 1, 2}`: `[is_personal, is_transforming, slot_norm, common_is_combat, common_is_econ, hero_is_melee, hero_is_ranged, hero_is_support, draft_stage/3, owned_personal/2, team_avg_hp, has_boss_next]`.
- Trained jointly via episodic return (REINFORCE with baseline) and exported right inside `simulation/lua/exported_hero_policy.lua` (`M.pickGift(candidates)`).

---

## 6. Pure-Lua Exported Hero Policy (`simulation/lua/exported_hero_policy.lua`)
- Same zero-dependency pure Lua 5.1 contract (`M.OBS_DIM = 44`, `M.ACT_DIM = 10`, `M.forward(obs)`, `M.act(obs)`, `M.pickGift(candFeats)`), `< 1e-5` PyTorch-vs-LuaJIT parity, zero FFI/Python/GC overhead, automatic safe fallback to scripted bots.
