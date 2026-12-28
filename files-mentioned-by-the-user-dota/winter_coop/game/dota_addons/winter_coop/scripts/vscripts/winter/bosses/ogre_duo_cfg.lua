-- Provisional / tunable configuration for Boss 2.4.1: Ogre Brute & Ogre Frostmage.
-- All numeric values are marked as experimental (П/В) and intentionally isolated from mechanics logic.
return {
 encounter={
  id="ogre_duo",
  title="Громила и Чародей",
  recovery=1.55,
  supportDistance=480,
  bruteHull=88, mageHull=64,
  spawnOffset=340, -- initial horizontal separation from arena center (П)
 },
 brute={
  -- 1. Basic AoE smash (hits heroes AND can hit Frostmage to interrupt heal)
  basicStunDuration=0.85,
  basicAoeRadius=235,         -- (П)
  basicAoeDamagePct=0.75,     -- secondary targets take 75% of attack damage (П)
  friendlyDamageFactor=1.0,   -- friendly-fire damage multiplier on Frostmage (П)
  friendlyStunDuration=1.5,   -- [TRIAL_PARAM] Brute AoE smash friendly-fire stun on Frostmage (Dec 28 Delta §3.1)
  enrageAttackSpeed=60,       -- [TRIAL_PARAM] permanent AS boost on Frostmage death (Dec 28 Delta §3.1)
  enrageRockCount=2,          -- [TRIAL_PARAM] rocks hurled after Brute basic AoE smash impact when enraged

  -- 2. Slow leap to target area + 2 rocks per alive hero
  leapCooldown=13.0,          -- (В)
  leapInitialDelay=5.0,       -- (П)
  smashWindup=1.25, smashReach=175,
  leapWindup=1.35,            -- readable windup telegraph before jump (П)
  leapDuration=1.15,          -- airborne arc time (П)
  leapHeight=340,             -- peak Z arc height (П)
  leapMinRange=260,           -- avoid jumping in place (У principle)
  leapMaxRange=1150,          -- (П)
  leapRadius=295,             -- landing smash radius (П)
  leapDamage=240,             -- (В)
  leapStun=1.1,               -- (В)

  rocksPerHero=2,             -- (У: 2 rocks per hero = 8 for 4 heroes)
  rockTravelTime=1.35,        -- readable air time (П)
  rockHeight=440,             -- (П)
  rockScatter=210,            -- offset for 2nd rock per hero (П)
  rockRadius=155,             -- (В)
  rockDamage=165,             -- (В)
  rockStun=0.75,              -- (В)

  -- 3. Four sequential growing fissures (Earthshaker Fissure style, progressive growth)
  fissureCooldown=19.0,       -- (В)
  fissureInitialDelay=11.0,   -- (П)
  fissureCount=4,             -- (У: 4 sequential slams = 4 fissures)
  fissureWindup=1.25,         -- per-slam readable telegraph (П)
  fissurePause=1.25,          -- time between consecutive slams (В)
  fissureSegments=8,          -- physical segments per growing fissure (В)
  fissureStepLength=115,      -- distance between segments (~920 total length) (В)
  fissureStepTime=0.075,      -- progressive growth step interval (~0.6s full grow) (В)
  fissureWidth=130,           -- damage/push half-width (П)
  fissureLife=5.5,            -- wall persistence after growth completes (В)
  fissureDamage=175,          -- (В)
  fissureStun=0.9,            -- (В)
  fissureMinAngleDeg=32,      -- anti-box-in angle spread when retargeting (П)

  globalAttackGap=2.6,        -- (П)
 },
 mage={
  -- 1. Channeled Heal Beam on Brute (Pugna Life Drain style, no self-HP cost)
  healCooldown=16.0,          -- (В)
  healInitialDelay=8.0,       -- (П)
  healTriggerHpPct=92,        -- only channel when Brute is missing HP (П)
  healTurnThresholdDeg=12,
  healDuration=5.5,           -- channel duration (В)
  healPerSec=280,             -- HP restored to Brute per second (В)
  healTickInterval=0.25,      -- (П)
  healCastRange=1100,         -- max range to start channel (П)
  healBreakRange=1500,        -- range at which beam breaks (П)
  interruptOnBruteHit=true,   -- (У: Brute attack interrupts heal)
  interruptOnStun=true,       -- hard CC (stun/hex/silence) interrupts heal (В)
  interruptDamageThreshold=0, -- 0 = chip AoE damage alone does NOT interrupt; >0 = cumulative damage cap (В)
  interruptStaggerWindow=2.0, -- short window after interruption (П)

  -- 2. Single transferable Frost Shield (Neutral Ogre Ice Armor style, no mana limit)
  shieldCooldown=9.0,         -- minimum pause between transfers (В)
  shieldInitialDelay=9.0,     -- match cooldown so shield doesn't immediately bounce 1.5s after spawn (П)
  shieldArmor=12,             -- bonus physical armor (В)
  shieldSlowMS=-25,           -- attacker move speed slow % (В)
  shieldSlowAS=-25,           -- attacker attack speed slow (В)
  shieldSlowDuration=3.0,     -- attacker slow duration (В)
  shieldSwitchHpGap=10,       -- HP% difference threshold for pressure-aware transfer (П)
  shieldDamagePressureThreshold=350, -- recent damage-taken delta before switching holder (П)

  -- 3. Frontal Knockback Strike (can push hero toward Brute's danger zone)
  pushCooldown=10.5,          -- (В)
  pushInitialDelay=4.5,       -- (П)
  pushRange=540,              -- trigger distance to hero (П)
  supportWindup=1.1,
  pushWindup=1.25,            -- readable frontal telegraph (П)
  pushLength=520,             -- frontal zone length (П)
  pushWidth=210,              -- frontal zone half-width (П)
  pushWaveSpeed=1100,         -- matches magnataur_shockwave travel speed (CP1 = dir * 1100) (П)
  pushTickInterval=0.03,      -- ~33 Hz swept wave-front hit detector (П)
  pushDamage=155,             -- (В)
  pushDistance=400,           -- knockback distance (П)
  pushDuration=0.42,          -- knockback air/slide duration (П)
  pushHeight=95,              -- knockback arc height (П)
  pushImpactRadius=140,       -- landing frost burst radius (П)
  pushSlowDuration=2.0,       -- brief chill after push (П)

  -- 4. Slow dodgeable linear ice projectile (Dec 28 Delta §3.1)
  iceProjCooldown=7.5,        -- [TRIAL_PARAM]
  iceProjInitialDelay=3.5,    -- [TRIAL_PARAM]
  iceProjWindup=0.75,         -- [TRIAL_PARAM]
  iceProjSpeed=450,           -- [TRIAL_PARAM] slow dodgeable projectile speed (matches Enigma Malefice range 420-480)
  iceProjTravelTime=2.6,      -- [TRIAL_PARAM] 450 * 2.6 = 1170u range
  iceProjHitRadius=85,        -- [TRIAL_PARAM]
  iceProjRange=1100,          -- [TRIAL_PARAM]
  iceProjDamage=135,          -- [TRIAL_PARAM]
  iceProjFrostbiteDuration=2.0, -- [TRIAL_PARAM] Frostbite root/disarm on hero hit

  -- 5. Frostbite pulse (Brute hit by ice orb OR solo Frostmage every 2.5s)
  frostbitePulseRadius=380,   -- [TRIAL_PARAM]
  frostbitePulseDamage=110,   -- [TRIAL_PARAM]
  frostbitePulseDuration=2.0, -- [TRIAL_PARAM]
  soloPulseInterval=2.5,      -- [TRIAL_PARAM] autonomous pulse cadence after Brute death

  -- 6. Auto Cold Embrace at <5% HP (no fixed CD; re-arms once healed above reset threshold)
  coldEmbraceHpPct=5.0,       -- [У] trigger threshold (% max HP)
  coldEmbraceResetHpPct=10.0, -- [TRIAL_PARAM] re-arm threshold (% max HP)
  coldEmbraceDuration=3.0,    -- [У] 3.0s encasement (blocks physical ONLY; magical/pure damage still hits!)
  coldEmbraceTotalHealPct=25.0, -- [У] 25% max HP total heal (~8.33%/s)
  coldEmbraceTickInterval=0.25, -- [TRIAL_PARAM]

  globalAttackGap=2.2,        -- (П)
 },
 assets={
  -- Verified models in repo/Dota 2
  bruteModel="models/creeps/neutral_creeps/n_creep_ogre_med/n_creep_ogre_med.vmdl",
  mageModel="models/creeps/neutral_creeps/n_creep_ogre_lrg/n_creep_ogre_lrg.vmdl",
  rockModel="models/particle/tiny_rocks.vmdl",
  fissureModel="models/props_debris/riveredge_rocks_small001_snow.vmdl",

  -- Particles (verify earthshaker_fissure / pugna_life_drain / ogre_magi_frost_armor in local Dota 2)
  ring="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
  slam="particles/units/heroes/hero_centaur/centaur_warstomp.vpcf",
  rockTrail="particles/units/heroes/hero_primal_beast/primal_beast_rock_throw.vpcf",
  rockImpact="particles/units/heroes/hero_primal_beast/primal_beast_rock_throw_impact.vpcf",
  fissureHit="particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf",
  fissure="particles/units/heroes/hero_earthshaker/earthshaker_fissure.vpcf",
  healBeam="particles/units/heroes/hero_pugna/pugna_life_drain.vpcf",
  frostShield="particles/neutral_fx/ogre_magi_frost_armor.vpcf",
  shieldShardFx="particles/units/heroes/hero_lich/lich_chain_frost.vpcf",
  armorStatus="particles/status_fx/status_effect_frost_armor.vpcf",
  frostNova="particles/units/heroes/hero_lich/lich_frost_nova.vpcf",
  pushWave="particles/units/heroes/hero_magnataur/magnataur_shockwave.vpcf",
  frostbiteFx="particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf",
  coldEmbraceFx="particles/units/heroes/hero_winter_wyvern/wyvern_cold_embrace_buff.vpcf",
  iceProjFx="particles/units/heroes/hero_lich/lich_chain_frost.vpcf", -- UNVERIFIED_L3: confirm linear projectile CP layout in live Dota 2

  -- Sounds
  soundFiles={"earthshaker","pugna","centaur","lich","primal_beast","magnataur"},
  extraSoundFiles={"soundevents/game_sounds_creeps.vsndevts"},
  smashSound="n_creep_OgreBruiser.Smash.Stun",
  leapTakeoffSound="Hero_PrimalBeast.Onslaught.Cast",
  rockLaunchSound="Hero_PrimalBeast.RockThrow.Cast",
  rockImpactSound="Hero_PrimalBeast.RockThrow.Impact",
  fissureSound="Hero_EarthShaker.Fissure",
  healStartSound="Hero_Pugna.LifeDrain.Cast",
  healLoopSound="Hero_Pugna.LifeDrain.Loop",
  shieldSound="n_creep_OgreMagi.FrostArmor",
  shieldHitSound="Hero_Lich.ChainFrostImpact.Hero",
  pushSound="Ability.FrostNova",
  pushHitSound="Hero_Lich.ChainFrostImpact.Hero",
 },
}
