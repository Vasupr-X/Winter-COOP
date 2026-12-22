-- Provisional / tunable configuration for Boss 2.4.1: Ogre Brute & Ogre Frostmage.
-- All numeric values are marked as experimental (П/В) and intentionally isolated from mechanics logic.
return {
 encounter={
  id="ogre_duo",
  title="Громила и Чародей",
  spawnOffset=340, -- initial horizontal separation from arena center (П)
 },
 brute={
  -- 1. Basic AoE smash (hits AND stuns heroes per §9, AND can hit Frostmage to interrupt heal)
  basicAoeRadius=235,         -- (П)
  basicAoeDamagePct=0.75,     -- secondary targets take 75% of attack damage (П)
  basicStunDuration=0.85,     -- (П) stun heroes on basic attack impact
  basicImpactForwardOffset=115, -- forward club impact anchor synced to attack animation (П)
  friendlyDamageFactor=1.0,   -- friendly-fire damage multiplier on Frostmage (П)

  -- 2. Slow leap to target area + 2 rocks per alive hero
  leapCooldown=13.0,          -- (В)
  leapInitialDelay=5.0,       -- (П)
  leapWindup=0.90,            -- readable windup telegraph before jump (П)
  leapDuration=1.15,          -- airborne arc time (П)
  leapRecovery=0.45,          -- clean landing recovery before resuming movement (П)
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
  fissureWindup=0.65,         -- per-slam readable telegraph (П)
  fissurePause=1.25,          -- time between consecutive slams (В)
  fissureRecovery=0.35,       -- recovery after final slam (П)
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
  healDuration=5.5,           -- channel duration (В)
  healPerSec=280,             -- HP restored to Brute per second (В)
  healTickInterval=0.25,      -- (П)
  healCastRange=1100,         -- max range to start channel (П)
  healBreakRange=1500,        -- range at which beam breaks (П)
  healTurnThresholdDeg=12,    -- minimum angle change before re-facing (anti-jitter) (П)
  interruptOnBruteHit=true,   -- (У: Brute attack interrupts heal)
  interruptOnStun=true,       -- hard CC (stun/hex/silence) interrupts heal (В)
  interruptDamageThreshold=0, -- 0 = chip AoE damage alone does NOT interrupt; >0 = cumulative damage cap (В)
  interruptStaggerWindow=2.0, -- short window after interruption (П)

  -- 2. Single transferable Frost Shield (Neutral Ogre Ice Armor style, no mana limit)
  shieldCooldown=9.0,         -- minimum pause between transfers (В)
  shieldInitialDelay=1.5,     -- (П)
  shieldCastLock=0.35,        -- clean cast animation hold (П)
  shieldArmor=12,             -- bonus physical armor (В)
  shieldSlowMS=-25,           -- attacker move speed slow % (В)
  shieldSlowAS=-25,           -- attacker attack speed slow (В)
  shieldSlowDuration=3.0,     -- attacker slow duration (В)
  shieldSwitchHpGap=10,       -- HP% difference heuristic for default transfer (П)

  -- 3. Frontal Knockback Strike (can push hero toward Brute's danger zone)
  pushCooldown=10.5,          -- (В)
  pushInitialDelay=4.5,       -- (П)
  pushRange=540,              -- trigger distance to hero (П)
  pushWindup=0.75,            -- readable frontal telegraph (П)
  pushRecovery=0.35,          -- clean follow-through recovery (П)
  pushLength=520,             -- frontal zone length (П)
  pushWidth=210,              -- frontal zone half-width (П)
  pushDamage=155,             -- (В)
  pushDistance=400,           -- knockback distance (П)
  pushDuration=0.42,          -- knockback air/slide duration (П)
  pushHeight=95,              -- knockback arc height (П)
  pushSlowDuration=2.0,       -- brief chill after push (П)

  globalAttackGap=2.2,        -- (П)
 },
 assets={
  -- Verified models in repo/Dota 2
  bruteModel="models/creeps/neutral_creeps/n_creep_ogre_lrg/n_creep_ogre_lrg.vmdl",
  mageModel="models/creeps/neutral_creeps/n_creep_ogre_med/n_creep_ogre_med.vmdl",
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
  frostShield="particles/units/heroes/hero_lich/lich_chain_frost_rings.vpcf",
  frostNova="particles/units/heroes/hero_lich/lich_frost_nova.vpcf",
  pushWave="particles/units/heroes/hero_magnataur/magnataur_shockwave.vpcf",

  -- Sounds
  soundFiles={"earthshaker","pugna","centaur","lich","primal_beast","magnataur"},
  smashSound="n_creep_OgreBruiser.Smash.Stun",
  rockImpactSound="Hero_PrimalBeast.RockThrow.Impact",
  fissureSound="Hero_EarthShaker.Fissure",
  healStartSound="Hero_Pugna.LifeDrain.Cast",
  healLoopSound="Hero_Pugna.LifeDrain.Loop",
  shieldSound="Hero_Lich.FrostArmor",
  pushSound="Hero_Lich.FrostNova",
 },
}
