# Winter Coop Simulation Lab — Frozen Technical & RL/MARL Contract (v1)

This contract freezes the interfaces between the LuaJIT simulation layer (`simulation/lua/`), the Python RL/MARL orchestration layer (`simulation/python/`), the pure-Lua exported policy (`simulation/lua/exported_horde_policy.lua`), and the 2D viewer (`simulation/viewer/index.html`).

---

## 1. Observation Space (`OBS_DIM = 28`, Per Alive Horde Unit, Local Perception Only)

All features are finite floats bounded to `[-1.0, 1.0]` / `[0.0, 1.0]` (except `self_dist_center` clamped to `[0.0, 1.5]`; env Box bounds `[-2.0, 2.0]`). Constructed strictly from unit self-state + `Observer.localPerception(world, unit, 1350)`:

| Index | Name | Normalization / Meaning |
| :--- | :--- | :--- |
| `0..4` | `role_onehot` | `[melee, ranged, caster, support, captain]` |
| `5` | `self_hp_pct` | `hp / maxHp` in `[0, 1]` |
| `6` | `self_dist_center` | `clamp(dist2D(pos, center) / 1920, 0, 1.5)` |
| `7` | `self_attack_range` | `clamp(attackRange / 800, 0, 1)` |
| `8` | `token_available` | `1.0` if role attack token pool has spare capacity, else `0.0` |
| `9..13` | `primary_hero` | `[dx/1350, dy/1350, dist/1350, hpPct, clamp(attackersOnHero/6, 0, 1)]` (nearest visible hero; zeros if none visible) |
| `14..18` | `alt_hero` | `[dx/1350, dy/1350, dist/1350, hpPct, clamp(attackersOnHero/6, 0, 1)]` (least-pressured other visible hero; zeros if <= 1 hero visible) |
| `19` | `nearby_allies_norm` | `clamp(#nearbyAllies / 10, 0, 1)` within `900u` |
| `20` | `nearest_ally_dist` | `clamp(minAllyDist / 400, 0, 1)` (`1.0` if none) |
| `21` | `angular_crowding` | Fraction of nearby allies within `±30°` sector of unit's bearing from primary hero `[0, 1]` |
| `22` | `wounded_allies_norm` | `clamp(woundedAllyCount / 6, 0, 1)` (`hpPct < 0.78` or captain within `900u`) |
| `23..24` | `wounded_centroid_rel` | `[dx/900, dy/900]` to centroid of wounded/captain allies (zeros if none) |
| `25` | `hazard_proximity` | `1.0` if inside hostile hazard `+ 60u`, linear ramp to `0.0` at `+ 260u` |
| `26..27` | `hazard_escape_vec` | Unit escape direction `[ex, ey]` away from nearest hostile hazard (zeros if none) |

### Centralized Critic Global Context (`GLOBAL_DIM = 8`, Training Only — Never Used by Actor or Lua Export)
`[alive_heroes/4, avg_hero_hp, alive_enemies/16, director_intensity, team_reserve, crisis_hero_flag, elapsed_norm, hero_spread_norm]`

---

## 2. Discrete Action Space (`ACT_DIM = 9`, Hybrid Tactical Intents)

Executed downstream through `HordeAI` GridNav walkability, `ArenaCfg.clampPointToCourt`, token caps, and `wcBusy` guards:

| ID | Enum | Execution Behavior |
| :--- | :--- | :--- |
| `0` | `ENGAGE_PRIMARY_DIRECT` | Attack/slot directly on primary hero |
| `1` | `FLANK_LEFT_PRIMARY` | Approach/move to `+55°` counter-clockwise flank offset around primary hero (at role band radius); commits attack once positioned in uncrowded sector (`angularCrowding < 0.28`, `minAllyDist >= 90`) |
| `2` | `FLANK_RIGHT_PRIMARY` | Approach/move to `-55°` clockwise flank offset around primary hero (at role band radius); commits attack once positioned in uncrowded sector |
| `3` | `SWITCH_ALT_HERO` | Switch target to alternate visible hero (`alt_hero`, falls back to primary if none) |
| `4` | `STANDOFF_KITE_SMART` | Move to safe standoff away from weighted centroid of ALL nearby heroes (clamped to walkable court) |
| `5` | `ORBIT_PRESSURE` | Tangential strafe/orbit around active target at optimal role range |
| `6` | `SUPPORT_CLUSTER` | Move near centroid of wounded/captain allies (`140u` buffer, no body-blocking) for aura/heal coverage |
| `7` | `EVADE_HAZARD_SAFE` | Move along walkable hazard-escape vector (`hz.radius + 140u`) |
| `8` | `COORDINATED_HOLD_STRIKE` | Request role attack token; if granted commit attack, else hold disciplined spacing (`roleRange`) |

---

## 3. Game-Design-Aligned Reward Specification (Anti-"Just-Kill-Players")

Computed per alive unit per decision step (`dt_decision`):
- **`r_encircle` (+0.30 max):** Rewards angular spread around active hero **strictly within role engagement range** (`<= 480u` melee/captain, `<= 760u` ranged/caster/support); penalty `-0.25` for clumping (`nearest_ally_dist < 85u`).
- **`r_role` (+0.35..0.40 / -0.30):**
  - `melee`/`captain`: `+0.30` when actively in melee engagement (`<= 210u`) or closing gap (`prevDist - d > 8u`); `-0.25` when retreating away (`d > 240u`); `-0.12` when lingering far out (`d > 360u`).
  - `ranged`/`caster`: `+0.35` when inside role standoff band (`[340, 680]` / `[440, 760]`); `-0.30` when inside melee danger (`< 240u`); `-0.15` when retreating beyond band max `+ 60u`.
  - `support`: `+0.40` proportional to injured/captain allies within `300u` aura while staying `>= 260u` from heroes; `-0.25` if charging hero melee (`< 220u`); `-0.12` if abandoning wounded allies (`> 460u`).
- **`r_pressure_balance` (+0.25 / -0.35):**
  - Rewards engaging a hero with `<= 4` current attackers within role engagement range when `>= 2` heroes are alive (`+0.20`); penalizes piling onto an overloaded hero (`>= 6` attackers when another hero has `<= 2`, `-0.25`).
  - **Fairness / Crisis Guard:** penalizes (`-0.20`) piling onto a `crisis` hero (`hpPct < 0.25`) if another healthy hero (`hpPct > 0.50`) is visible nearby.
- **`r_survival_flow` (+0.20 / -0.35):**
  - `-0.35` per step spent standing inside an active hostile hazard (`hazard_proximity >= 0.85`); `+0.20` for exiting a hazard cleanly.
  - `-0.08` for zero-movement stalling while not attacking; `-0.05` for rapid action flipping (anti-oscillation).
- **`r_engagement_cap` (+0.20 max):**
  - Capped reward `clamp(min(dmg_dealt / 45, 1.0) * 0.20 + activeStrikeBonus(0.06), 0, 0.20)` so active tactical participation is rewarded while burst-wiping players is never rewarded above encirclement, role discipline, and balanced pressure.

---

## 4. IPC Protocol (`rl_worker.lua` <-> `luajit_bridge.py`)

Single-line JSON over `stdin` / `stdout` (1 persistent `luajit-cli.exe` process per parallel worker):
- **Request `reset`:** `{"cmd":"reset","seed":42,"scenario":"trolls","hero_strategy":"balanced","domain_rand":true,"order_cadence":0.2,"max_time":90.0}`
- **Request `step`:** `{"cmd":"step","actions":{"<unit_id>":1,...}}` (empty `{}` runs native baseline `HordeAI`; `"mode":"lua_policy"` runs exported pure-Lua policy)
- **Response:** `{"ok":true,"time":12.4,"done":false,"outcome":"running","global_obs":[...],"agents":{"<unit_id>":{"obs":[...],"role":"melee","reward":0.42,"alive":true,"metrics":{...}}},"metrics":{...}}`

---

## 5. Pure-Lua Exported Policy Contract (`simulation/lua/exported_horde_policy.lua`)

- Exports `M.OBS_DIM = 28`, `M.ACT_DIM = 9`, `M.HIDDEN = {64, 64}`, `M.METADATA = {algorithm, seed, trained_steps, ...}`.
- `M.forward(obs)` -> returns `logits[1..9]` (pure Lua 5.1, zero FFI, zero dynamic table allocation via module scratch buffers).
- `M.act(obs)` -> returns `0-based action_id (0..8)` (`argmax` deterministic inference) and `logits`.
- **Parity Requirement:** `max(|python_logits - lua_logits|) < 1e-5` across 200 random observations.
