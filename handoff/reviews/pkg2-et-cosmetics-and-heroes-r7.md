# Independent Review Summary — `pkg2-et-cosmetics-and-heroes-r7`

- **Reviewed Commit SHA:** `4d3130543732dce03db9cbfd54d852e10b7e4aff` (`4d31305`)
- **Reviewed Tree SHA:** `f27dcc1b74e3d7f3a33e163aceeaae0273c4a03d`
- **Base Ref:** `bf1eda7` (builds directly atop `et-visual-polish-r7` `5c2649f`, which was approved by `claude-opus-5-5-high` `CROSS_FAMILY_CLAUDE`)
- **Verdict:** `APPROVE_FOR_PLAYTEST`
- **Review Family:** **`SAME_FAMILY_FALLBACK`** (explicitly flagged per `AGENTS.md` §4 Rule 17)
  - Primary headless `claude-opus-5-5-high` (3/3) and `claude-sonnet-5-5-high` (3/3) failed with `HTTP 429 RESOURCE_EXHAUSTED` (5-hour third-party usage limit reached, resets in ~1h53m).
  - Headless `gemini-4-carbon-high` (3/3) hit the 6-minute `print_timeout` on the 201 KB multi-file diff (`git_diff_code.patch`).
  - Independent read-only review was executed in parallel by **`wc-reviewer`** (Red-Team Reviewer, `pro`, read-only) and **`wc-source2`** (Source 2 Authenticity Expert, `pro`, read-only), plus independent black-box **`wc-qa`** (`SMOKE 9`).
- **Validators (`4d31305`):** `tools/run_validators.ps1` exited `0` (`L1_STATIC`: `0 FAIL, 1 WARN, 10 PASS`, `L1_MODIFIER_API_CONTRACT`: `PASS` across 141 Lua files / 103 modifiers; `L2_MOCK_LUA`: `0 FAIL, 1 WARN, 44 PASS`). Pre-review `test_validators.ps1`, `test_install_local.ps1`, and `test_catalog_exporter.ps1` all exited `0`.

## Round 1 Findings Fixed in `4d31305` (Before Final `APPROVE_FOR_PLAYTEST`)
1. **`MAJOR` (`winter/chen.lua:113`):** `M.sync` (invoked every `0.25s` by `hud()`) previously cleared `m.bless` whenever `on[3] ~= 1`, wiping standard non-G3 Divine Favor's 8s `3x` buff within `0.25s`. Fixed to preserve active non-G3 links (`m.blessLink == false`) until `favorEnd` or death, and added `M.sync` regression assertion in `winter/check_chen_ta_r7.lua` test `b5`.
2. **`MAJOR` (`winter/waves.lua:340-353`):** Removed the blind `v:FindModifierByName("modifier_wc_flight")` destroy fallback during Techies G4 mid-flight chaining so a foreign `modifier_wc_flight` attached after Hop 1's modifier ended can never be destroyed or hijacked. Added regression test `3b2` in `winter/check_techies_pinball.lua`.
3. **`FLAKY` (`winter/assassin.lua:113-141`, caught by `wc-qa`):** Replaced hash-order `pairs(remaining)` distance ties in `nearest()` with deterministic tie-breaking (`metric`, forward alignment `d:Dot(dir)`, `entindex`), verified 10/10 deterministic PASS on `check_chen_ta_r7.lua` plus backward-only trap test.
4. **`MINOR` polish:** Added `IsCurrentlyHorizontalMotionControlled()` / `IsCurrentlyVerticalMotionControlled()` guards to Drow G3 slide (`winter/second_drow.lua:202-204`), `hid >= 0` guard to TA trap ownership (`winter/assassin.lua:109-113`), dual Bloodthorn debuff check (`modifier_bloodthorn_debuff` + `modifier_item_bloodthorn_debuff`) in `winter/earth_spirit.lua`, and updated `docs/technical-findings/COSMETICS_AND_PORTRAITS_PLAN.md` to match verified patch-7052 `items_subset.json` (`styles: []`, `visual_modifiers: []`).

## Non-Blocking Notes & Open L3/L4 Verification Gates
- **ET Native Cosmetics Pilot (`npc_winter_elder_titan_boss` ONLY):** All 5 `ItemDef`s (`26892, 26893, 26894, 26896, 26897`) match `local_vpk_cache/auto-7052/auto/items_subset.json`; `scripts/npc/portraits.txt` intentionally omitted in Iteration 1; `0` `et_equipment` `prop_dynamic` entities spawned when `useNativeWearables = true`. Live engine KV parsing, `dota_item_wearable` scaling (`1.55`), `<DOTAPortrait>` framing/wearables, and `-wc boss restart/stop` cleanup remain open for `L3_ENGINE_TECH` / `L4_AUTHOR_PLAYTEST`.
- **Heroes:** Verify in L3/L4: Panorama `winter.js` compile (`include_content: true`), Client-VM logs & `chen_hand_of_god`/`chen_divine_favor` textures, `chen_divine_favor` KV SpecialValue keys, Earth Spirit patch-7052 item crit/lifesteal values & `DOTA_ITEM_NEUTRAL_SLOT`, Drow native `drow_ranger_multishot` mid-channel facing & `snowBreak` trail / `tusk_ice_shards_model.vpcf` wing face orientation, Techies mine death event ordering & enemy auto-attack defusal behavior, and TA prism (`+85z`) vs wall (`+62z`) height alignment.
