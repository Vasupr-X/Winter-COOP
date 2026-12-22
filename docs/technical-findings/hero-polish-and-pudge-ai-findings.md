# Technical Findings — Hero Polish, Ogre Duo & Pudge Junior AI (2026-12-22)

Evidence labels follow `winter-coop-verify`: `[S]` static code/KV verification, `[U]` isolated Lua self-test (pending local Lua/Dota execution), `[E]` engine/Dota client test (pending local Codex/author verification).

## 1. Lycan Frenzy (`modifier_wc_rage`) Root Causes `[S]`
- **Desynced melee damage on allies:** `second_lycan.lua` previously called `h:Stop(); h:FaceTowards(p); h:StartGesture(ACT_DOTA_ATTACK)` and invoked `strike()` immediately on frame 0 before the attack point, while `OnIntervalThink(0.1)` spammed `MoveToPosition` every 0.1s.
- **Infinite lock on one ally:** Once `self.target` selected an allied hero (e.g. a 9000 HP test partner), `Drive()` never re-evaluated targets until the ally died.
- **Fix:** Preserved ally-attacking as an approved mechanic, added a synchronized ally swing state machine (`hitAt = t + animPoint`, `endAt = t + spa`, `StartGestureWithPlaybackRate`), throttled move/attack orders, and added periodic retargeting (`rageRetargetInterval = 2.8s`) preferring close targets and switching off repeated ally locks when other candidates exist.

## 2. Earth Spirit Polarity & Redirected Projectile Control Points `[S]`
- **Missing CP2 speed on projectile particles:** `R.intercept` in `earth_spirit.lua` spawned tracking projectile `.vpcf` without setting `CP2 = Vector(speed, 0, 0)`, which causes Source 2 tracking projectile particles to stall or jump between frames.
- **Duration mismatch:** `more_cfg.lua` had `enemy=5, ally=2`; updated to `enemy=7, ally=5` with token-guarded particle cleanup on reapplication and distinct pull (`wave8` + `gripPull` + crimson ring) vs push (`form8` + `gripAlly` + cyan ring + `link` rebound beam) visuals.
- **Stone Remnant charge leak:** `M.attack` called `earth_spirit_stone_caller:OnSpellStart()`, consuming manual remnant charges on ranged attacks; replaced with direct `npc_dota_earth_spirit_stone` creation.

## 3. Primal Beast Max Speed Cap (+200 -> 950) `[S]`
- **Engine limit:** Dota 2 clamps movement speed at 550 unless `MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT` returns `1` alongside `MODIFIER_PROPERTY_MOVESPEED_LIMIT` / `MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE`.
- **Dynamic base calculation:** `momentum.lua` previously froze `b.initial` on first walk frame, preventing full ramp to cap if a temporary speed buff expired mid-run. Now computes `baseWithoutMomentum = actual - currentStacks` so Primal Beast reliably reaches `950`.

## 4. Templar Assassin Materialization Walls `[S]`
- **Clumping cause:** `complex_cfg.lua` had `beam.width = 20`, so rays 25–70 units apart failed to merge and spawned dense overlapping "broom" clusters at a single origin.
- **Fix:** Added `rays.planSegment` with angular guard (`maxMergeAngleDeg = 18°` so crossroads do not merge), wider lateral merge corridor (`mergeBand = 72`), longitudinal overlap threshold (`>= 40%`), lateral separation (`minOriginSpacing = 46`) for tight-angle same-origin rays, and per-origin cluster cap (`maxRaysPerOrigin = 3`).

## 5. Batrider Aerial Bombardment & Firefly `[S]`
- **Legacy bottles leak:** `support.lua` line 319 still called `F.children` during `explode()` whenever `m.on[2] == 1`, spawning 5 cancelled Molotov bottles per bombardment zone (15 extra bottles per salvo). Removed legacy trigger.
- **Visual overhaul:** Added physical tumbling `batrider_molotov.vmdl`, `batrider_flamebreak.vpcf` (with `CP0/CP1/CP2`), `batrider_flamebreak_trail_1.vpcf`, and per-bomb `gyro_calldown_marker.vpcf` + tinted `darkmoon_generic_aoe.vpcf` rings destroyed strictly on impact or cancellation.
- **Firefly cap:** Added `MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT` + `MODIFIER_PROPERTY_MOVESPEED_LIMIT = 900` to `modifier_wc_flightfire`.

## 6. Ogre Duo Jitter & Basic Attack Stun `[S]`
- **Missing stun:** `modifier_wc_ogre_brute_cleave` dealt AoE splash damage without applying `modifier_stunned`. Added `basicStunDuration = 0.85s` to both primary target and AoE heroes, synced to forward club impact anchor.
- **Model jitter:** Windup/channel states previously lacked `MODIFIER_STATE_COMMAND_RESTRICTED` and `executeMageHealBeam` called `FaceTowards` every 0.25s. Added `modifier_wc_ogre_action_lock` (`ROOTED + DISARMED + COMMAND_RESTRICTED`), replaced `FaceTowards` spam with single `SetForwardVector` locks and >12° threshold tracking during Heal Beam, and added explicit recovery windows.

## 7. Pudge Junior Autonomy & Enemy Aggro `[S]`
- **Manual control & ignored by enemies:** `companions.lua` previously called `SetControllableByPlayer` and `arena.lua` iterated only `team` (player slots). Removed manual control, added `arena.registerCombatAlly` so enemies target Pudge Junior naturally without granting player hearts/pads/rewards, and implemented reusable `winter/ai/utility_ai.lua` + `winter/ai/pudge_junior_ai.lua` (situational Hook lane check with father-avoidance lateral reposition, threat dodge delay, peaceful exploration, commitment/hysteresis, and diagnostic log).

## 8. Pending In-Game Verification `[B -> E/A]`
The workstation has no Lua runtime or Dota 2 client. Local Codex & author must verify in Dota 2 Tools Mode:
- Lycan Pounce jump/wolf animations, kill-reset feel, and Frenzy melee swing sync on allies.
- Earth Spirit `espirit_geomagnetic_grip_target.vpcf` / `espirit_geomagnetic_grip_caster.vpcf` / `arc_warden_magnetic.vpcf` rendering and smooth redirected projectile travel.
- Primal Beast actual HUD speed reaching 950 with boots/buffs.
- Templar Assassin dual-height wall tethers and `templar_assassin_psi_blades_explode.vpcf` boundary caps.
- Drow Ranger 3-stage snowball stack heights (`z=16`, `z=58`), full `frostivus_snowman.vmdl`, and `snowball_summon_aoe_snow_burst.vpcf` shatter.
- Batrider `gyro_calldown_marker.vpcf` + `batrider_molotov.vmdl` falling trajectory and impact sync.
- Ogre Brute basic attack stun timing, zero model jitter during Leap/Fissures/Heal/Push.
- Pudge Junior autonomous Utility AI in combat & lobby (peaceful exploration, enemy aggro, father-avoidance Hook sidestepping).
