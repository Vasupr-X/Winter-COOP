-- Pure-data configuration table for Elder Titan (safe for both Server and Client VMs).
-- Keep free of require() calls, server globals, and side effects.
return {
 unitName = "npc_winter_elder_titan_boss",
 spiritUnitName = "npc_winter_et_spirit",
 duration = 300,
 tileSize = 480, -- [П] current_6000 default; server overlays ArenaCfg.active().et (1216 on enlarged_9000)
 gridHalf = 2, -- [П] 5x5 collapsible Hammer func_brush grid; server overlays ArenaCfg.active().et (3 => 7x7 on enlarged_9000)
 rimWidth = 1800, -- [П] current_6000 outer rim width; server overlays ArenaCfg.active().et (244 on enlarged_9000)
 rimCenterOffset = 1440, -- [П] current_6000 outer rim centerline; server overlays ArenaCfg.active().et (4378 on enlarged_9000)
 floorZ = -128, -- [П] current_6000 default ground Z (mirrors ArenaCfg.active().et.floorZ)
 brushMidZ = -168, -- [П] current_6000 default brush mid Z (mirrors ArenaCfg.active().et.brushMidZ)
 pitFloorZ = -2048, -- [П] deep shaft Z (mirrors ArenaCfg.active().et.pitFloorZ)
 spiritCount = 8, -- [У] 8 Astral Spirits: 4 pursuers + 4 intelligent interceptors
 spiritPursuerCount = 4, -- [У] pursuers assigned round-robin to living heroes
 spiritInterceptorCount = 4, -- [У] interceptors projecting hero velocity onto distinct intact tiles
 minSpiritSeparation = 380, -- [П] legacy separation reference
 minSpiritStompSeparation = 720, -- [У] anti-clustering distance between simultaneous stomps (1.5 * 480u tileSize, Dec 28)
 spiritMinSeekTime = 0.45, -- [П] minimum pursue seek duration before stomp
 spiritMaxChaseTime = 3.2, -- [П] cap chase duration to prevent infinite kiting
 spiritStompTriggerRange = 240, -- [П] hero proximity trigger range for pursue spirits
 spiritAnchorStagger = 0.15, -- [П] independent stagger delay across interceptor spirits
 spiritAnchorMaxSepWait = 1.2, -- [TRIAL_PARAM] max extra wait for interceptor separation before fallback stomp
 spiritCooldown = 14.0, -- [У] astral_spirits pattern cooldown (mirrors ArenaCfg.active().et.spiritCooldown)
 spiritCastInterval = 14, -- [У] alias for spiritCooldown
 heroMotionWindow = 0.6, -- [П] rolling history window (s) for observed hero velocity (zero future knowledge)
 heroMotionMinDt = 0.02, -- [П] minimum observation interval (s) before computing velocity
 heroMotionMinSpeed = 40, -- [П] minimum speed (u/s) to treat hero as moving for interception
 interceptorLeadTime = 1.6, -- [П] look-ahead time (s) along observed velocity vector
 speed = 1050, -- [П] outbound Astral Spirit seek speed
 returnSpeed = 1350, -- [П] returning Astral Spirit speed (clears cooldown reliably on inner_5280)
 touchRadius = 275, -- [П]
 touchDamage = 50, -- [П] pass-through chip damage only (never grants Titan buff stacks)
 auraRadius = 375, -- [П]
 orderPct = 100, -- [П]
 bonusDamagePerHero = 35, -- [П] pre-attack bonus damage per unique stomp-hit hero returned
 bonusArmorPerHero = 0, -- [П] bonus armor per unique stomp-hit hero returned
 bonusDamage = 35, -- [П] alias for bonusDamagePerHero
 bonusArmor = 0, -- [П] alias for bonusArmorPerHero
 dropTime = 0.42, -- [П]
 dropDepth = 320, -- [П]
 footRadius = 56, -- [П]
 pitMargin = 56, -- [П] Titan hull safety buffer around collapsed/rising tiles
 pitSampleStep = 64, -- [П] fallback sampling step for segment pit checks
 pitWaypointReach = 96, -- [П] waypoint arrival threshold for pit detour steering
 pitRepathInterval = 0.25, -- [П] minimum A* repath interval while detouring around pits
 echoStompWindup = 2.4, -- [У] spirit Echo Stomp windup (+50% from 1.6s, Dec 28 owner feedback)
 echoStompRadius = 380, -- [П] spirit Echo Stomp radius
 echoStompDamage = 240, -- [П] spirit Echo Stomp magical damage
 echoStompSleep = 2.6, -- [П] spirit Echo Stomp sleep duration
 restorativeThreshold = 0.50, -- AUTHORITATIVE: >= 50% destroyed destructible tiles (32/64 on inner_3840)
 restorativeStompWindup = 2.2, -- [П] Titan Restorative Echo Stomp windup
 restorativeStompRadius = 850, -- [П] current_6000 Titan Restorative Echo Stomp AoE radius (1200 on enlarged_9000)
 restorativeStompDamage = 320, -- [П] Titan Restorative Echo Stomp physical damage
 restorativeStompStun = 2.0, -- [П] Titan Restorative Echo Stomp true stun duration
 restorativeRetryDelay = 1.5, -- [П] retry delay if Restorative Echo Stomp is interrupted
 splitterWindup = 2.7182, -- Valve KV crack_time (2.7182s)
 splitterLength = 2400, -- Valve KV crack_distance (2400u)
 splitterWidth = 630, -- Valve KV crack_width=315 radius from centerline (630u total swath width)
 splitterPullDuration = 0.22, -- [П] smooth horizontal pull duration toward crack centerline
 splitterDamage = 380, -- [П] flat damage split 50/50 physical/magical (boss pacing)
 splitSpeed = 1100, -- [П]
 castPoint = 0.4, -- [П]
 slow = 50, -- [П]
 slowDuration = 5, -- [П]
 north = 4000, -- [П]
 laneSpacing = 960, -- [П]
 squareRadii = { 950, 420 }, -- [П]
 layerGap = 0.55, -- [П]
 -- Part A visual polish parameters (owner-approved preliminary values [П], combat invariants unchanged)
 allowBrushTilt = false, -- [П] disabled until separate L4 check on Source 2 func_brush lighting
 spawnAbyssMist = true, -- [П] local edge mist under collapsed tiles (complements Part B deep shaft)
 dropOffset = 820, -- [П] vertical collapse travel below t.home.z before Disable
 warnStage1End = 0.55, -- [П] Fracture stage window end (seconds)
 warnStage2End = 1.15, -- [П] Instability stage window end (seconds)
 warnStage1Color = { 215, 210, 205 }, -- [П] cool cracked-stone tint (replaces flat yellow 255,136,68)
 warnStage2Color = { 182, 174, 166 }, -- [П] darkening instability tint
 warnStage3Color = { 148, 136, 126 }, -- [П] deep pre-collapse stone fracture tint
 warnStage1Sag = 0, -- [П] base Z sag in stage 1
 warnStage2Sag = 10, -- [П] max base Z sag in stage 2
 warnStage3Sag = 24, -- [П] max base Z sag in stage 3 (exposes stone tile edge)
 warnDustInterval = 0.28, -- [П] stage 2 edge dust pulse interval (seconds)
 warnMaxDustPulses = 2, -- [П] cap stage 2 dust pulses per warning lifecycle
 riseStartOffset = 768, -- [П] rise start depth below t.home.z when hidden
 riseDuration = 0.80, -- [П] individual tile rise + settle duration (seconds)
 riseWaveSpeed = 2400, -- [П] radial wave propagation speed from Titan origin (units/s)
 riseMaxDelay = 0.55, -- [П] cap on radial wave start delay (seconds)
 riseOvershoot = 24, -- [П] brief upward overshoot above t.home.z before heavy settle
 risePeakU = 0.76, -- [П] normalized time u at peak overshoot (remaining 0.24 = settle)
 screenShakeMinInterval = 0.12, -- [П] throttle window to avoid stacking 25 simultaneous shakes
 useNativeWearables = true, -- [П] pilot: use Creature.AttachWearables in npc_units_custom.txt (rollback requires removing AttachWearables KV too)
 -- Basic-attack physical Cleave (Dec 28 Design §3.3 [У]; numeric params unapproved trial values)
 cleavePct = 45, -- [TRIAL_PARAM] physical cleave % of attack damage in front cone
 cleaveStartRadius = 150, -- [TRIAL_PARAM] near cone half-width
 cleaveEndRadius = 320, -- [TRIAL_PARAM] far cone half-width
 cleaveDistance = 520, -- [TRIAL_PARAM] cleave cone distance in front of Elder Titan
 cleaveFx = nil, -- UNVERIFIED_L3: no base cleave .vpcf confirmed in assets.csv; clean physical cone only
}
