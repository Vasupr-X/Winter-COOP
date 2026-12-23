# Winter Coop — AI Systems Architecture

This document defines the modular AI architecture implemented on branch `feat/ai-systems-and-r6-integration`, applying `docs/research/Winter_Coop_AI_Research/01_DIRECTOR.md` through `07_EVIDENCE.md` strictly within the approved R6 game design (`Winter_Coop_Knowledge_Base.md`).

## 1. Non-Negotiable Design Invariants
1. **Zero Rubber-Banding:** The AI Director never silently scales enemy HP/armor/resistances/damage, never hands out free hearts or resources, never deletes active enemies to bail out the team, and never punishes strong builds.
2. **Information Isolation (*Alien: Isolation* pattern):**
   - The **AI Director** reads full match telemetry (`WorldState` + `WorldObserver`: intensity, upcoming threat, team reserve, economy/debt tags, door-proximity history).
   - **Local combat units** only access legal local perception (`Observer.localPerception(unit, radius)`) plus explicit, short-lived, bounded Director hints (e.g., Troll Thief targeting a Void-debt hero during a `cooperation` motif).
   - **Greevils and Mirror Copies** never read future player inputs or player-only controls.
3. **Author Script Supremacy for Bosses:** Mandatory boss phases, telegraphs, arenas, and mechanics live in author scripts (`BossPhase` / boss modules). Tactical Boss AI only chooses among legal non-mandatory actions and never cancels an announced telegraph.
4. **Determinism & A/B Testability:** All AI stochasticity routes through `winter/rng.lua` named streams with configurable seed. `EncounterManager` can toggle cleanly between `AIDirector` and `ScriptedController` at runtime.

## 2. Module Topology
| Module | Responsibility |
|---|---|
| `winter/rng.lua` | Seeded deterministic PRNG with named streams (`director`, `horde`, `boss`, `greevil`, `mirror`, `economy`, `npc`, `snowflakes`, `evac`, `duels`) |
| `winter/trace.lua` | Categorized subsystem logging (`combat`, `director`, `horde`, `boss`, `greevil`, `mirror`, `economy`, `npc`, `nav`) with levels `0..3` and bounded ring buffer for Panorama |
| `winter/encounters/world_state.lua` + `winter/ai/observer.lua` | Shared observation layer: per-hero & team `intensity` (`exp(-dt/tau)`), `upcomingThreat`, `teamReserve`, 30s door-proximity history, healing/CC/cast telemetry, and `localPerception()` |
| `winter/ai/director.lua` | Timed-colosseum pacing FSM (`OPEN → RISE → CREST → DRAIN → SPACE → EVAC → DONE`), 5 motifs (`pressure`, `crisis`, `cooperation`, `triumph`, `respite`), 8-step candidate pipeline, transactional spawn reservations (`active + reserved <= cap`), weighted safe-room selection |
| `winter/ai/horde_ai.lua` | Vermintide two-zone movement, perimeter **Slot Manager** (inner + overflow rings, cross-target contention, TTL release, movement tolerance), 5 combat roles (`melee`, `ranged`, `caster`, `support`, `captain`), **Attack Tokens** for dangerous Medium/Captain abilities, spatial grid bucketing & staggered time-slicing |
| `winter/ai/boss_ai.lua` | Boss Executor Utility AI (inertia, anti-repetition, telegraph/overlap guards, phase-aware candidate filtering) + Boss Director (optional add pacing, spacing) |
| `winter/ai/greevil_ai.lua` | Pack coordinator for 16 unkillable Greevils: latch slot reservations (hard cap 4/hero), dynamic roles (`pursuer`, `interceptor`, `flanker`, `rescuer_harasser`), staggered jumps, reaction to revealed safe room |
| `winter/ai/player_profiler.lua` | Opportunity-denominator behavioral tracking across PvE / Boss / PvP Duel buckets + smoothed categorical frequency model `p(a|c) = (count + alpha*prior)/(N + alpha)` with hierarchical backoff + 4 synthetic test profiles & TVD/range similarity metrics |
| `winter/ai/mirror_copies.lua` | `Identity/BuildSnapshot` (independent enemy hero entity, zero shared handles) + per-hero `CombatPolicy` + Utility AI (`baseline + styleDeviation + continuity + teamRequest - risk`) + observed reaction delay + short-lived team request board |
| `winter/chen.lua` & `winter/ai/pudge_junior_ai.lua` | Ally AI: Chen 4-state Discipline FSM (`RETURN / ENGAGE / FOLLOW / SUSPENDED`) strictly within `1200` radius; Pudge Junior Utility AI with father Reverse Hook sync |

## 3. Explicitly Rejected Approaches
- **L4D 45-second empty-corridor silence:** Incompatible with 180s timed colosseum waves; replaced with short `DRAIN`/`SPACE` tactical breathing windows.
- **Hidden stat scaling / DDA rubber-banding:** Violates R6 fair co-op core design.
- **Online neural nets / reinforcement learning / LLM calls:** Non-deterministic, unsupported in Dota 2 Source 2 Lua runtime, and unnecessary when smoothed categorical statistics + Utility AI already differentiate same-hero playstyles cleanly.
- **Naive O(N²) enemy separation / per-frame full-map scans:** Replaced with spatial grid bucketing and staggered round-robin time-slicing.
- **Replacing Pudge Junior's existing Utility AI:** Retained and audited; only missing R6 father-hook sync added.

## 4. Performance Budgets & Source 2 Constraints
- **Director update:** `0.5s` cadence (`2 Hz`) — zero per-frame candidate sweeps.
- **Observer update:** `0.2s` cadence (`5 Hz`) — exponential decay and cached team/door summaries.
- **Horde AI update:** `0.2s` tick with staggered bucketed processing (at most ~16 units re-evaluated per slice, hard overload degradation skips secondary flank checks when `activeEnemies > 48`).
- **Greevil Pack AI:** `0.15s` coordinator tick for 16 units; drag motion uses a single unified horizontal motion modifier per hero rather than competing per-Greevil pushers.
- **Mirror Copies:** `0.15s–0.2s` decision tick for 1–4 copies with reaction-delay scheduling.
- **Memory & Cleanup:** Every AI subsystem registers clean `reset()` / `cleanup()` hooks called on encounter end, abort, and test-tool reset; zero orphaned timers, entities, or particles.
