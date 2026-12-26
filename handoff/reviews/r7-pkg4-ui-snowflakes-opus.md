# Independent Red-Team Review — Playtest Package 4 (`r7-pkg4-ui-snowflakes-opus`)

- **Branch:** `dev/r7-trunk`
- **Base Ref:** `875925c` (Playtest Package 3 head)
- **Reviewed Commit SHA:** `7b4c809835bc79ab886b1a0491de016496001c19` (`7b4c809`)
- **Reviewed Tree SHA:** `34a0bdb9bd9000d79b2ef504ce8bbed5ba8f2801`
- **Verdict:** **`APPROVE_FOR_PLAYTEST`**
- **Review Family:** **`SAME_FAMILY_FALLBACK`** *(Note: all 3 queued high-risk slices — split into 6 focused diffs — were audited by real cross-family **`claude-opus-5-5-high`**, and every `CRITICAL`/`MAJOR` defect they uncovered was fixed and covered by L2 tests; the final Package 4 commit `7b4c809` including the new Panorama/UISync code was signed off by independent read-only `wc-reviewer` (pro), so `review_family` is marked `SAME_FAMILY_FALLBACK` for strict epistemic honesty.)*

---

## 1. Cross-Family `claude-opus-5-5-high` Audits Executed & Resolved (All 3 Queued Slices, 6 Focused Diffs)

1. **Slice 1a (`addon_game_mode.lua` 2-pass `SetDamageFilter`/`SetModifierGainedFilter` + `winter/io_r7.lua`):**
   - Verified `SetDamageFilter`/`SetModifierGainedFilter` have exactly ONE registration site in the entire codebase (clearing Opus C1 overwrite concern).
   - Fixed **M1/M3/M4/m5/m11** (`addon_game_mode.lua`): wrapped filter bodies in `pcall`, added `not mh:IsNull()`, rate-limited error logging, guaranteed `IoR7.empathyGuard`/`empathyModGuard` reset on error, `(ft.damage or 0) <= 0` guard before Pass 2, cached module handles.
   - Fixed **M6** (`winter/io_r7.lua`): monotonic module-wide `_portalGenSeq` preventing stale portal timers from matching recreated pairs.
2. **Slice 1b-BrewOnly (`winter/support.lua` Brewmaster Spirit Shells & Delayed Damage):**
   - Fixed **`CRITICAL` C1**: `m.shellBlockedUntil = X.now() + 1.0` on failed `enterSpiritShells` (checked in `B.canTriggerShells`) + `ForceKill(false)` in fallback `B.hurt` at `<= 1 HP` — eliminates 1 HP immortality if shell spawn fails.
   - Fixed **M1/M2/M5/m2/m3/m4**: explicit `clearStagger`/`clearDrift` before terminating timer returns; `if m.shellState then e.damage = 0 return { allow = false } end` blocking hidden-hero damage; consistent `shp` on `timer_expired`; `FindClearSpaceForUnit` on return; `rawget(_G, "DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL") or 0`; live `m.on[3]` inside drift closure.
3. **Slice 1b-IoEmpathy (`winter/support.lua` Io `filterDamage` & `filterModifierGained`):**
   - Fixed **`CRITICAL` C1**: `filterModifierGained` now strictly requires a valid ENEMY caster (`caster:GetTeamNumber() ~= parent:GetTeamNumber()`), so allied buffs (Glimmer, Overcharge, Grave, Repel) are never shortened or split.
   - Fixed **M1/M6**: `filterDamage` strictly requires a valid ENEMY attacker (no self-damage Rot/Soul Ring split, no `nil` attacker credited to Io).
   - Fixed **M2**: same-frame `ability == nil` AoE dedup preventing boss AoE Lua stuns from double-reducing multiple linked heroes.
   - Fixed **M3**: `filterEligibleEmpathyAllies` + undeliverable Io-share foldback preserves 100% of damage/duration across deliverable targets (zero free deletion when an ally is invulnerable/out of game).
   - Fixed **M4/m1/m3/m6**: per-redirect/copy `pcall`, saved/restored `prev` guard, `REFLECTION` + `NO_SPELL_LIFESTEAL` flags via `rawget(_G, ...)`, permanent modifier guard (`rem < 0 or rem >= c.duration`).
4. **Slice 1b-Io (`winter/support.lua` Io Portals & Cleanup):**
   - Fixed **M1/M2/M3/m1/m7/m8**: removed unsafe `empathyGuard`/`empathyModGuard` reset from `I.cleanup`; `clearPortalFx(m)` when external `activePortals` entry vanishes; skip teleporting allies under horizontal/vertical motion controllers; skip duplicate `stepPortals` when 20 Hz thinker is active; Client-VM safe `moveAbility:GetCooldown`; `e.ability:IsNull()` check.
5. **Slice 2 (`winter/economy.lua`, `winter/npcs.lua`, `winter/progression.lua`, `winter/common_gifts.lua`):**
   - Fixed **`CRITICAL` C1** (`progression.lua`): added `finalRetryUsed` (reset in `buildCampaign`, 2nd final-boss wipe returns `nil, "campaign_failed"` + `clearCombatEffects`).
   - Fixed **M1/M2/M3** (`economy.lua`): pre-spend capability checks, `pcall`-wrapped post-spend mutation with rollback/refund, whitelisted `specials` kinds, `registerItem` scoped to bought components (never Shard/Scepter), `#rec.sockets > 0` required for `passive_amp`, hero owner check.
   - Fixed **M4/M6** (`npcs.lua`): `wheel_of_fortune` immediate roll + pending consumption + `deferToNextShop`; `yaykinSettle` fail-closed (`isBossStage ~= true`); `the_star` honest `goldGranted`.
   - Fixed **M5** (`progression.lua`): `NPCs.oracleOnFightComplete()` called after every successful stage (including regular bosses).
   - Fixed **M7** (`common_gifts.lua`): per-boss `heritageCharges` enforcement + `Snowflakes.applyToHero` refresh on upgrade.
6. **Slice 3 (`winter/second_pudge.lua`, `winter/ai/pudge_junior_ai.lua`, `winter/momentum.lua`, `winter/second_lycan.lua`):**
   - Verified M3 (`companions.lua:167-172`) and M4 (`complex_cfg.lua:4`) already present on disk.
   - Fixed **M1** (`pudge_junior_ai.lua`): sibling hook cooldown mirroring (`wc_reverse_hook` ↔ `pudge_meat_hook`) + consistent clock.
   - Fixed **M2/m1/m2** (`second_pudge.lua`): rooted/horizontal-motion guard on Rot `X.arc` push (still drops gas cloud); live `mod:GetStackCount()` for Innate `applied` STR; Devour skips unit with `modifier_pudge_dismember`.

---

## 2. Independent Red-Team Review of New Package 4 Work (`wc-reviewer`, 3 Rounds: `c67fa52 -> e55eae7 -> 7b4c809`)

All **8 blocking findings** discovered in Round 1 (`c67fa52`) were resolved in `e55eae7` and re-verified on disk (`0` remaining `CRITICAL`/`MAJOR` defects):
1. `[CRITICAL]` `winter_hud.personalGifts` slot schema parity (`index`/`active`/`cancelled`/`canToggle` normalized in `winter.js`).
2. `[CRITICAL]` `winter_hud.snowflakes` nested `aggregate` parity (`sf.aggregate || sf` in `winter.js` + aligned `ui_sync.lua` fallback).
3. `[MAJOR]` `winter_hud.commonGifts` `items[]` + `heritageCharges` + `cooldownRemaining`/`stacks` parity.
4. `[MAJOR]` `winter_hud.hero` `scepter`/`shard` parity.
5. `[MAJOR]` Separated `boardState` (`winter_state`) and `runNetState` (`winter_run`) merged via `mergeRunStates()` so neither event wipes `#Board` or `act`/`testMode`.
6. `[MAJOR]` Oracle `wheel_of_fortune` `{ deferToNextShop = true }` so Fight 2+ bonuses survive `Economy.generateShop`.
7. `[MAJOR]` `UISync.handleCommonGiftAction` enforces `{ requireCharge = true, hero = hero }` (blocking free infinite `heritage_upgrade`).
8. `[MAJOR]` `UISync.handleSnowflakeSocket` passes `buildHeroCtx(...)` enforcing `Snowflakes.isCompatible` / `forbidsGift`.

Added behavioral L2 suite `L2_PKG4_UI_PARITY` + `L2_PKG4_OPUS_FIXES` + `L2_PKG4_OPUS_SUPPORT_FIXES` verifying all fixes.

---

## 3. Verification Summary (4-Tier Separation on `7b4c809`)

- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN, 10 PASS`, 163 Lua files; `L1_MODIFIER_API_CONTRACT: PASS` across 109 modifiers / 224 entries).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN, 67 PASS`, 226 TestTools actions, 18 Client-VM linked modifiers, 4 new Package 4 suites + 3 Opus/UI parity suites; `test_validators 13/13`, `test_installer 14/14`, `test_catalog_exporter 14/14`; Panorama XML well-formed & JS brace/paren/bracket balance `0/0/0`).
- **`L3_ENGINE_TECH`:** `PENDING` (batched in `handoff/requests/r7-pkg4-ui-snowflakes-opus.json`, including syncing exact local `map-generator/build.cjs` snow-backing change from `build/r7-pkg3-875925c` `19da7ab6`).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (owner-only; Package 3 L4 currently in progress).
