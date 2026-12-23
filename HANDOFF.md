# Winter Coop — Handoff State

- **Active Development Branch:** `feat/ai-systems-and-r6-integration`
- **Base Commit:** `63aca20d56d31d64ad1ad8da24f7d3d685d8c393` (`integration/winter-test`)
- **Repository:** `https://github.com/Vasupr-X/Winter-COOP.git`
- **Scope:** Full R6 (`Winter_Coop_Knowledge_Base.md`) & AI Research (`docs/research/Winter_Coop_AI_Research/`) integration, including non-rubber-banding AI Director, Group/Horde AI, Boss AI + all 7 regular bosses, R6 Evacuation + 16 Tactical Greevils + Old Year, PlayerProfiler + Act II Duel Tournament + Final Mirror Copies Boss, 8 Common Gifts, 267+7 Snowflakes, R6 Economy/Shop, all 9 NPCs, 3-Act Progression, and Comprehensive Panorama Dev Panel.

## What Was Delivered on `feat/ai-systems-and-r6-integration`
1. **Stage 1 (`4a0e151`)**: `docs/SPEC_MATRIX_R6.md`, `docs/AI_ARCHITECTURE.md`, deterministic seeded `winter/rng.lua`, categorized `winter/trace.lua` (fixing multiplayer `observe()` bug), `winter/run.lua` (1st-wipe rescue vs 2nd-wipe defeat & 0-heart gold rule), fixed duplicate `ItemKillable` in `npc_items_custom.txt` and 3-arg `LinkLuaModifier` in `addon_game_mode.lua`.
2. **Stage 2 (`8ec1700`)**: `winter/ai/observer.lua` + `winter/encounters/world_state.lua` (3 separate Director metrics `intensity`/`upcomingThreat`/`teamReserve`, 30s door-proximity history, Alien: Isolation `localPerception()` isolation).
3. **Stage 3 (`d6982b4`)**: `winter/ai/director.lua` (timed-colosseum pacing FSM `OPEN→RISE→CREST→DRAIN→SPACE→EVAC→DONE`, 5 motifs, 8-step candidate pipeline, atomic transactional spawn reservations, weighted-random safe-room selection, zero rubber-banding, A/B switch with `ScriptedController`).
4. **Stage 4 (`299dc41`)**: `winter/ai/horde_ai.lua` (Vermintide two-zone Slot Manager, 5 combat roles, Attack Tokens, spatial hash grid, overload degradation), Chen 4-state Discipline FSM + R5 +25% base stats + 30s Gift 3 CD, Sven R6 Warcry soft creep-push, Pudge Junior Reverse Hook sync, Lich Gift 4 base heal block, Bounty Hunter 4-gift cap fix.
5. **Stage 5 (`cf31c23`)**: `winter/ai/boss_ai.lua` + remaining 5 approved regular bosses (`elder_titan.lua`, `ancient_apparition.lua`, `jakiro.lua`, `enigma.lua`, `razor.lua`, `pack_extra.lua`, `wc_bosses_extra.lua`) + unit KVs & Russian localization.
6. **Stage 6 (`b3d0c4e`)**: `winter/evacuation.lua` + `wc_evacuation.lua` + `winter/ai/greevil_ai.lua` replacing cancelled center-platform return with 3 equidistant safe rooms, Old Year (Winter Wraith King), and 16 tactical unkillable Greevils (4 visual colors, cap 4/hero, 4 distinct offsets, 3-hit detach + 1s stun, 550 drag speed, ally Pudge Hook preservation).
7. **Stage 7 (`a0f00c3`)**: `winter/ai/player_profiler.lua` (smoothed categorical frequency model, opportunity denominators, 4 synthetic test profiles + TVD comparison), `winter/duels.lua` (Act II mandatory 3-round Duel Tournament), `winter/ai/mirror_copies.lua` (Final Boss Mirror Copies with independent enemy hero entities & Team Request Board).
8. **Stage 8 (`c39880e`)**: `winter/common_gifts.lua` (all 8 Common Gifts + Guardian Golem AI + 3-total/max-2-personal rules), `winter/snowflakes_data.lua` + `winter/snowflakes.lua` (exact 267 personal + 7 common = 1,096 variants, auto-replacement §13.22, passive amplifiers, defects & standalone negatives), `winter/economy.lua` (600g→45k curve, 40/20/40 split, 3-col shop, reroll `B+30n+10n²`, strict 3% Scepter invariant), `winter/npcs.lua` (all 9 approved NPCs), `winter/progression.lua` (3-Act campaign orchestrator).
9. **Stage 9**: `winter/ai_r6_test_tools.lua` + `winter/test_tools.lua` + `winter.xml` / `winter.js` / `winter.css` (12 Dev Panel categories, live search bar, live AI/Horde/Evac/Seed telemetry bar, stale UI string fixes).
10. **Stage 10**: Pure-Lua self-tests (`winter/check_ai_systems.lua`, `winter/check_r6_systems.lua`), `docs/MAP_COLISEUM_R6_HAMMER.md`, full static verification pass, and regular push to `origin`.

## Remaining Local Verification Steps (Dota 2 Client / Hammer — Not Available on Remote Workstation)
1. Install addon into local Dota 2 Workshop Tools and launch in `test` mode (`-console`), confirming `[WC] AI systems pure-Lua self-tests passed` and `[WC] R6 systems pure-Lua self-tests passed` in `console.log` with zero script errors.
2. Open the expanded `ТЕСТЫ +` Panorama panel and verify each new tab (`Экономика`, `NPC / События`, `Эвакуация`, `AI Директор`, `Групповой ИИ`, `Копии / Дуэли`, `Боссы`, `Отладка`).
3. Perform in-game visual & gameplay playtesting (`E`/`A`) of:
   - AI Director vs Scripted A/B comparison;
   - All 5 new bosses' animations, particles, soundevents, and hitboxes;
   - R6 Evacuation with 16 Greevils, 3 auto-attack detaches, Old Year 1-hit kill + safe-room revive, and ally Pudge Hook latch preservation;
   - Mirror Copies same-hero synthetic profile A/B behavior (`aggressive_brawler` vs `cautious_kiter`).
4. Optional Hammer map update following `docs/MAP_COLISEUM_R6_HAMMER.md`.
5. Do NOT merge `feat/ai-systems-and-r6-integration` into `main` until local in-game playtesting passes!
