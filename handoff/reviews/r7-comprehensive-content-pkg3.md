# Independent Red-Team Review — Playtest Package 3 (`r7-comprehensive-content-pkg3`)

- **Branch:** `dev/r7-trunk`
- **Base Ref:** `664ae25` (Playtest Package 2 head)
- **Reviewed Commit SHA:** `a112c5a384e39ddee2107e9069d46826c45c65e0` (`a112c5a`)
- **Reviewed Tree SHA:** `6b60c88ec6a5630899120a71b65b38216ec8e19b`
- **Verdict:** **`APPROVE_FOR_PLAYTEST`**
- **Review Family:** **`SAME_FAMILY_FALLBACK`** (independent read-only `wc-reviewer` across 3 sequential audit rounds; `claude-opus-5-5-high` and `claude-sonnet-5-5-high` returned `HTTP 429 RESOURCE_EXHAUSTED` due to the 5-hour third-party quota limit; per owner directive §8, development and independent review continued with explicit `SAME_FAMILY_FALLBACK` marking and a dedicated post-quota Opus follow-up queue).

## 1. Scope Reviewed (`664ae25..a112c5a`)

1. **Wave 1 — Batch A1a (5 Heroes) + Direction C (Cosmetics Catalog 7052):**
   - **Sven (`896cca4`):** G1 Storm Hammer dead-target anchor thinker (`modifier_wc_sven_anchor`, `speed >= 1`, `X.valid`), G3 Warcry smooth velocity-bounded creep push (`<= 15u/tick`), G4 Innate Armor↔Attack fixed-point conversion (`sven_wrath_of_god`).
   - **Juggernaut (`b2542c9`):** G3 Healing Ward KV key (`healing_ward_heal_amount`), Innate `modifier_wc_series` visibility + transmitter, G1 Blade Fury clamped return (`<= 1200`), `GetGroundPosition`, G4 genuine 4-charge pool (`20s [П]`, `Z.swap` skipping `copyCooldown` on `wc_steps`, `RefundManaCost` at 0 charges, `J.cleanup`).
   - **Pudge & Junior (`a6b7a24`):** Innate `+50%` STR (`modifier_wc_pudge_innate`, zero self-amp recursion), G2 Rot unified radius (`c.r`), passive Rot VFX/SFX + `modifier_wc_rot_self` (`HEAL_AMPLIFY` + `HP_REGEN_AMPLIFY`), immediate toggle check outside 0.2s throttle, `not channeling` guard preserving `pudge_dismember`, `a:StartCooldown(13.0)`, G3 Devour no-interrupt, Junior flank-then-direct hook + swap/CD sync + `wcForceHookUntil` 0.8s TTL + boss threat perception + father imitation + `P.cleanup`.
   - **Lycan (`d56a83c`):** R7 Innate Vampiric Mark (`modifier_wc_vampiric_mark`, `10% / 1.5s [П]`), removed illegal `MinHealth=1` on Howl & Shapeshift gate, G4 short sound `"Hero_Lycan.PreAttack"` (`UNVERIFIED_VPK`), `L.cleanup`.
   - **Io (`3a24b23`):** G3 Empathy pre-damage `SetDamageFilter` + standalone native `wisp_tether`, strict `SetModifierGainedFilter` (filtering prohibited AoE/self-state/consumable/knockback/non-unit-target modifiers + non-truncating `rem < c.duration`), G1 `wc_link` `CastFilterResultTarget`/CD/mana/Tether MS/2-segment portal Shard line, G2 `wc_rotate`, G4 `wc_move` persistent dome FX + 12s CD + 20 Hz thinker skipping `bigspirit` self-TP + `I.cleanup`.
   - **Direction C (`ROSTER_COSMETICS_CATALOG_7052.md`):** Read-only patch-7052 cosmetics/portraits data for 18 active heroes + 2 deferred + 2 enemy captains + 7 bosses; zero non-ET cosmetic code changes (native `AttachWearables` pilot strictly remains on `npc_winter_elder_titan_boss` only).
2. **Wave 2 — Batch A1b + Batch A2 + Mirror Copies (`f7590e1`, `995e48d`):**
   - **Brewmaster (`0b79c26`):** G4 sequential Spirit Shells (`earth 75% -> fire 50% -> storm 25% -> Scepter void 5% HP/50% evasion/-75% DR`, single shared timer, `brewmaster_primal_split` intact), Innate Delayed Damage pre-damage (`30%/50%` Shard, `pcall`-guarded stagger timer, `modifier_wc_brew_stagger`), G1 `wc_clap` `NO_TARGET` KV + VFX/dmg, G3 lateral drift (removed order hijack), excluded 6 obsolete R6 snowflakes, `B.cleanup`.
   - **Puck & Silencer (`ae69e0e`):** Puck G3 Phase Shift Shard attacks from returning enemy (`Source = v`) + `Hero_Puck.Phase_Shift` + `P.cleanup`; Silencer `wc_vow:GetManaCost`, KV-scaled `S.healCurseAlly` wired in `gifts.lua`, G4 `silencer_global_silence` KV duration & `self:has(S,4)` gate, `S.cleanup`.
   - **Primal Beast (`5376dc2`):** G2 smooth stepped Trample push (`<= 28u/tick`), removed dead R6 `feast`, added shockwave FX & deduped `ScreenShake`, `P.cleanup` wired in `pack.lua`.
   - **Faceless Void & Lich (`a93fe64`):** Void `M.precache(ctx)` (`npc_dota_hero_monkey_king`) + G2 cancelled guard + `M.cleanup`; Lich `I.sync`/`I.cleanup` immediate `modifier_wc_blue` removal, `X.valid(e.unit)` guard, blocked `wc_snow` direct boss bypass without Vital Mana heal exploit.
   - **Mirror Copies (`4554e5d`):** `wcDuo`/`wcAiPaused` guards against `arena.step` overrides, bounded `teamBoard` dedup/prune, real cooldown/mana/CC/silence/channeling checks, neutral/Scepter/Shard/giftFlags snapshot, `MC.precache`, 4 `BossPhase` patterns, safe `Profiler.recordMatchAction`.
   - **Cross-Hero 2-Pass `SetDamageFilter` (`addon_game_mode.lua`):** Pass 1 Brewmaster (victim-matched `isBrewStagger` + immediate `return false` on Spirit Shell lethal save) -> Pass 2 Io Empathy only when `not isBrewStagger`.
3. **Wave 3 — Direction B Bosses + Direction D Systems + Batrider (`995e48d`, `0ea507c`, `a112c5a`):**
   - **Bosses B (`0b32497`):** Jakiro tracked `trailFx` + death cleanup + windup telegraphs + dual fire/ice Dual Breath + gestures; Enigma verified `enigma_base_attack.vpcf`, Greater Eidolon multi-triplet re-merge (`maxMergeTier=2`), Black Hole arena+GridNav clamp; Razor early-death `razor_plasma_*` clear + live generator check at detonation + Static Link duration refresh; AA staggered 1→5 Mini Ice Blasts + phase differentiation; Ogre Duo hard-CC interrupt on Four Fissures; 9 new `boss.extra.*` TestTools actions (`226` total).
   - **Evacuation (`c5f9cb3`):** 20 Hz internal thinker (gen-guarded, idempotent with 5 Hz tick), GridNav wall/cliff/LOS guards + safe-room latch immunity, non-zero ejection vector, `attach_hitloc` on `latchFx`, dead-hero Greevil detach.
   - **Duels (`92b0937`):** `NIL_SENTINEL` PvP `.winterFoe` save/restore, simultaneous PvP KO resolution, `refreshHeroForDuel`, real solo `sparring_bot` (Mirror Copy spawn + cleanup), `Duels.recordEvent` Profiler hook.
   - **Economy / NPCs / Common Gifts / Progression (`3944149`, `0ea507c`, `a112c5a`):** `heritage` post-boss snowflake rarity upgrade, `guardian_golem` cleanup (`onFightEnd` + wipe `clearCombatEffects`), `panic_attack`/`rune_stash`/`roomy_backpack`, BH shop discount (cap 25%) + real `purchaseShopSlot` (refunding both `false` and `nil` `AddItemByName`, real `Snowflakes.applyPassiveAmplifier` & `Snowflakes.removeDefect` on `rec.sockets`), Yaykin boss-only settle + `yaykinOnHeroDeath` wired on fight death, all 5 Oracle card effects, `Progression.validateRegistryPool` at boot + 1st-wipe-on-final-boss retry guard + `s.killRatio`.
   - **Batrider (`ad01730`):** Skips `wc_fire` HP drain in `modifier_wc_air` + `NON_LETHAL + HPLOSS`, `X.safe` Lasso spin bounds + `FindClearSpaceForUnit`, capped 7 persistent `oilFire` FX per puddle + `F.cleanup`.

## 2. All Blocking `MAJOR` Findings Found & Verified Fixed Across 3 Review Rounds

1. **Io Empathy (`filterModifierGained` + first-hit double reduction):** Fixed in `f7590e1` (prohibited AoE/self-state/consumable/knockback/non-unit-target filter, non-truncating `rem < c.duration`, `IoR7.damageFilterInstalled` guard).
2. **Juggernaut `wc_steps` cooldown corruption in `Z.swap`:** Fixed in `f7590e1` (`Z.swap` skips `copyCooldown` on `wc_steps`).
3. **Pudge Rot 0.2s toggle leak & `pudge_dismember` interrupt:** Fixed in `f7590e1` (immediate toggle check outside throttle + `not channeling` guard + `a:StartCooldown(13.0)`).
4. **Pudge Junior stale `wcForceHook` latch:** Fixed in `f7590e1` (`wcForceHookUntil` 0.8s TTL).
5. **Non-deterministic `pairs(G.mods)` order in `SetDamageFilter` (Io vs Brewmaster):** Fixed in `995e48d` (deterministic 2-pass `SetDamageFilter` + `L2_WAVE2_IO_BREW_DAMAGE_FILTER`).
6. **`Economy.purchaseShopSlot` gold theft when `AddItemByName` returns `nil`:** Fixed in `0ea507c`.
7. **`NPCs.yaykinOnHeroDeath` unwired on hero death in combat & `clearCombatEffects` missing on wipe:** Fixed in `0ea507c`.
8. **Duels simultaneous PvP KO & Razor detonation with dead generator:** Fixed in `0ea507c`.
9. **`defect_remover` / `passive_amp` schema mismatch (`rec.defect` vs `rec.sockets[idx].defect`):** Fixed in `a112c5a` (calls `Snowflakes.removeDefect(pid, targetFlakeItem.uid, targetSocketIdx)` and `Snowflakes.applyPassiveAmplifier(pid, targetFlakeItem.uid, offer.rarity)` with real non-mirror test in `check_economy_npcs_r7.lua`).

**Remaining blocking `CRITICAL`/`MAJOR` defects:** **0**.

## 3. Verification Summary (4-Tier Separation)

- **`L1_STATIC`:** `PASS` (`0 FAIL, 1 WARN, 10 PASS`, 156 Lua files; `L1_MODIFIER_API_CONTRACT: PASS` across 108 modifiers / 211 entries).
- **`L2_MOCK_LUA`:** `PASS` (`0 FAIL, 1 WARN, 60 PASS`, 226 TestTools actions, 15 new `check_*_r7.lua` behavioral suites + `L2_PKG2_ET_COSMETICS_PILOT` + `L2_PKG2_HERO_BLACKBOX_QA` + `L2_WAVE2_IO_BREW_DAMAGE_FILTER`; infra harnesses unchanged & green: `test_validators 13/13`, `test_installer 14/14`, `test_catalog_exporter 14/14`).
- **`L3_ENGINE_TECH`:** `PENDING` (batched in `handoff/requests/r7-comprehensive-content-pkg3.json` for single Codex pass).
- **`L4_AUTHOR_PLAYTEST`:** `PENDING` (owner-only in-game acceptance).

## 4. Carried Non-Blocking Notes & Post-Quota Claude Opus Queue

### Non-Blocking Follow-Up Notes
- Clarify owner intent whether `defect_remover` should also remove standalone `sock.kind == "negative"` sockets (`snowflakes.lua:162-169`).
- Confirm `SetDamageFilter` 2-pass Brewmaster + Io Empathy split (`895/105` vs `850/150` when staggering before Empathy) and expand Shard `50%` / Io-primary L2 cases.
- Minor hygiene items (non-blocking): `economy.lua:353` numeric vs lexicographic `uids` sort, `npcs.lua:384-385` unused `pending*` fields, `wheel_of_fortune` extra slot timing, `enigma.lua:186,271,384-386`, `evacuation.lua:467-468`, `duels.lua` post-tournament respawn position, `addon_game_mode.lua:202-213` on `won`, `ai_r6_test_tools.lua:611,623`.

### Post-Quota Cross-Family `claude-opus-5-5-high` Review Queue
Once the 5-hour third-party Claude quota resets, prioritize cross-family Opus audit on these 3 highest-risk runtime slices:
1. `SetDamageFilter` / `SetModifierGainedFilter` (`addon_game_mode.lua`, `winter/wisp.lua`, `winter/brewmaster.lua`) — 2-pass Brew+Io interaction and `ability == nil` AoE debuff edge cases.
2. `winter/economy.lua` + `winter/npcs.lua` + `winter/progression.lua` — end-to-end wipe/retry, special-slot purchasing, Yaykin/Oracle hooks.
3. `winter/pudge.lua` (Innate + Rot toggle), `winter/sven.lua` (G4 Armor↔Attack fixed-point math), and `winter/lycan.lua` (Vampiric Mark + `wcGhost`).
