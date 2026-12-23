# Winter Coop — R6 Specification Compliance Matrix

Base branch: `integration/winter-test` (`63aca20d56d31d64ad1ad8da24f7d3d685d8c393`)
Working branch: `feat/ai-systems-and-r6-integration`
Source of Truth: `Winter_Coop_Knowledge_Base.md` (R6, 23 Dec 2026) + `docs/research/Winter_Coop_AI_Research/`

Status legend:
- `OK` — Implemented and aligned with R6 (code/static verified; in-game status tracked separately)
- `PARTIAL` — Exists in codebase, requires R6 expansion or fixes
- `MISSING` — Not implemented at base commit `63aca20`; planned/implemented on this branch
- `HAMMER` — Requires Valve Hammer / Source 2 Workshop Tools compilation outside this workstation

| # | R6 Subsystem | R6 Reference | Base `63aca20` | Target on `feat/ai-systems-and-r6-integration` | Notes |
|---|---|---|---|---|---|
| 1 | 3-Act Structure & Run Flow (Acts I–III, Bosses, Mini-game, Duels, Mirror Final) | §1.2, §1.3, §17 | `MISSING` (2-trial loop) | `OK` (`winter/run.lua`, `winter/progression.lua`) | Includes 1st-wipe rescue vs 2nd-wipe defeat, 0–3 team stars |
| 2 | Hearts, 0-Heart Rule (no reward gold, no auto-revive), Wipe Recovery | §1.5, §1.6, §4.6 | `PARTIAL` (`winter/run.lua`) | `OK` (`winter/run.lua`, `winter/economy.lua`) | 3 starting hearts, max 5, 800g purchase, 1st wipe rescues team |
| 3 | 18 Playable Heroes & 4 Personal Gifts each (R4–R6 updates) | §13.1–§13.18 | `PARTIAL` | `OK` (BH 4-gift cap fix, Sven R6 Warcry creep push, Chen +25% stats & FSM, Pudge Jr sync, Lich Gift 4 heal block, PB UI text `950`) | No unapproved heroes (no Underlord/CK/Spectre) |
| 4 | 8 Common Gifts & 3-Total / Max-2-Personal Draft Rules | §14.1–§14.8 | `MISSING` | `OK` (`winter/common_gifts.lua`) | Merchant's Favor, Rune Stash, Roomy Backpack, Flawless, Panic Attack, Heritage, Guardian Golem, Second Wind |
| 5 | Snowflakes: 267 Personal + 7 Common Types (4 Rarities), Item Passive Amplifiers, Defects & Standalone Negatives, Auto-Replace | §13.21, §13.22, §4.8 | `MISSING` | `OK` (`winter/snowflakes_data.lua`, `winter/snowflakes.lua`) | 1,068 personal + 28 common variants; strict compatibility & in-place gift transformation |
| 6 | R6 Economy & Component-Only Shop (600g→45k, 40/20/40, 0–3★, 3 cols, ×3 weight, variance, reroll, 3% Scepter invariant, 800g Heart) | §4.1–§4.10 | `MISSING` | `OK` (`winter/economy.lua`) | Strict 3% Scepter preservation when player owns Shard |
| 7 | 6 Rest NPCs & 3 Random In-Combat Encounters (9 Approved NPCs) | §5.1–§5.9 | `MISSING` | `OK` (`winter/npcs.lua`) | 3 Merchants, Old Year, Master (6 services), Mephistopheles (10-deal pool), Yaykin, Oracle (5 cards), Timbersaw, Ogre Magi Strength-Tester, Phoenix Supernova |
| 8 | 8 Normal Encounters (Wolves, Ghosts, Mechanical, Bears, Trolls, Golems, Winged, Forest, Meepo) | §2.3 | `OK` (`winter/encounters/pack_all.lua`) | `OK` + connected to AI Director & Horde Group AI | Wired to Slot Manager, roles, attack tokens & Director |
| 9 | 7 Regular Bosses (Ogre Duo, Treant, Elder Titan, AA, Jakiro, Enigma, Razor) | §2.4.1–§2.4.7 | `PARTIAL` (Ogre Duo + Treant only) | `OK` (all 7 implemented + Boss AI layer) | Strictly excludes Eye of the Storm on Razor and cancelled Lina+CM |
| 10 | R6 Evacuation, Old Year (Winter Wraith King), 3 Equidistant Safe Rooms & 16 Tactical Greevils | §16.1–§16.7 | `MISSING` (legacy center-platform return) | `OK` (`winter/evacuation.lua`, `winter/ai/greevil_ai.lua`) | Replaces cancelled center-platform return & Krampus; ally Pudge Hook preserves latched Greevils |
| 11 | Mandatory 3-Round Duel Tournament (Act II) | §1.3, §17.3 | `MISSING` | `OK` (`winter/duels.lua`) | All 6 pairs across 3 rounds, feeds PvP PlayerProfiler bucket |
| 12 | Player Behavior Profiling & Final Boss Mirror Copies | §2.5, `02_PLAYER_DOUBLES.md` | `MISSING` | `OK` (`winter/ai/player_profiler.lua`, `winter/ai/mirror_copies.lua`) | Smoothed categorical frequency model + independent enemy hero copies + synthetic profiles |
| 13 | Shared Telemetry (`WorldState` + `WorldObserver`) | `01_DIRECTOR.md`, `06_INTEGRATION_TESTS.md` | `PARTIAL` (`world_state.lua`) | `OK` (`world_state.lua`, `winter/ai/observer.lua`) | Strict Director vs local perception separation, intensity/threat/reserve |
| 14 | Full Non-Rubber-Banding AI Director | `01_DIRECTOR.md` | `MISSING` (`ScriptedController` only) | `OK` (`winter/ai/director.lua`) | Pacing FSM, motifs, 8-step pipeline, transactional reservations, weighted safe-room choice, A/B toggle |
| 15 | Group/Horde AI (Slot Manager, Roles, Attack Tokens, Spatial Hashing) | `04_HORDES.md` | `MISSING` (uniform move-attack) | `OK` (`winter/ai/horde_ai.lua`) | Vermintide two-zone movement, melee/ranged/caster/support/captain roles |
| 16 | Ally & Summon AI (Pudge Jr, Chen Army FSM, Guardian Golem) | `05_ALLIES.md`, §13.17, §14.7 | `PARTIAL` (Pudge Jr only) | `OK` (`pudge_junior_ai.lua`, `chen.lua`, `common_gifts.lua`) | Chen 4-state Discipline FSM within 1200 radius |
| 17 | Universal Panorama Dev Panel (10 Sections, Search, Seed, AI Inspector, Logs) | `docs/DEV_PANEL_CONTRACT.md`, §16 | `PARTIAL` | `OK` (`winter/ai_r6_test_tools.lua`, `winter.xml/js/css`) | Single extensible server registry, test-mode gated |
| 18 | Coliseum 10,000×10,000 Geometry & Safe Room Alcoves in `.vmap` | §16.2, §16.3 | `HAMMER` | `HAMMER` + runtime coordinate fallback (`docs/MAP_COLISEUM_R6_HAMMER.md`) | Programmatic zones work on current map; Hammer instructions documented |
| 19 | Foundation Bug Fixes (Duplicate KV, `LinkLuaModifier` 3-arg, `trace.lua` multiplayer) | Audit | `MISSING` | `OK` | Fixed in Stage 1 |
