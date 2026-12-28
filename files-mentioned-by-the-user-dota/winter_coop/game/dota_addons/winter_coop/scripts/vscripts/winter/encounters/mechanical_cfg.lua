-- Tunable / preliminary configuration for Normal Encounter #8: Mechanical (§2.3.8).
-- All numeric values marked П/В are preliminary and must be tuned in Dota 2 playtests.
-- Unresolved design questions (§2.3.8 / task §6) are explicitly exposed as config flags below:
--   1. cog.knockbackClockwerkOnHeal (отталкивание Clockwerk при лечении)
--   2. cog.manaBurn (выжигание маны когами)
--   3. tinker.rearmInterruptibleByControl (прерывание Rearm контролем)
--   4. tinker.postRearmGap / windup / rearmDuration (частота выстрелов)
--   5. encounter.maxTinkers / initialWaveCount / reinforceBase (количество противников)
--   6. cog.heroDamage / cog.clockwerkHeal / rocket.damage (баланс урона и лечения)
local C={
 encounter={
  id="mechanical",
  title="Механическая мастерская",
  duration=180,           -- П/В: длительность обычного столкновения
  maxTotalEnemies=56,     -- П/В: общий потолок врагов
  maxTinkers=4,           -- П/В: предварительный лимит одновременно активных Tinker (4-5)
  initialWaveCount=8,     -- П/В: стартовая волна Gaoler + Clockwerk
  captainAt=14,           -- П/В: секунда появления первого капитана Tinker
  tinkerReinforceInterval=26, -- П/В: периодическое появление дополнительного Tinker до maxTinkers
  reinforceBase=4,        -- П/В: базовый размер подкрепления
  reinforceInterval=13,   -- П/В: интервал подкреплений
  reinforceMinInterval=9, -- П/В: минимальный интервал подкреплений
  pool={"gaoler","gaoler","clockwerk"},
 },

 tinker={
  kind="tinker",
  unitName="npc_winter_tinker",
  preferredMinRange=460,  -- П/В: желаемая мин. дистанция стрельбы Tinker
  preferredMaxRange=1200, -- [TRIAL_PARAM] §2.8 увеличенная дальность стрельбы Tinker
  initialCastDelay=1.5,   -- П/В: пауза перед первым выстрелом после появления
  rearmDuration=3.0,      -- П/В: длительность анимации/звука Rearm 1-го уровня (не зависит от макс. КД)
  rearmInterruptibleByControl=true, -- П/В (нерешённый вопрос): прерывать ли Rearm станом/хексом/сайленсом
  postRearmGap=0.65,      -- П/В (нерешённый вопрос): пауза после Rearm перед следующим выстрелом
  thinkInterval=0.20,
 },

 cog={
  unitName="npc_winter_cog_proj",
  windup=0.65,            -- П/В: подготовительная анимация и телеграф направления перед запуском кога
  speed=760,              -- П/В: скорость прямолинейного полёта кога
  distance=1500,          -- [TRIAL_PARAM] §2.8 увеличенная дальность движения кога (было 1050)
  dwellDuration=2.0,      -- Утверждено §2.3.8: ког остаётся на месте ровно 2 секунды, затем исчезает
  shockRadius=185,        -- П/В: радиус электрического разряда (аналог оригинального Power Cogs)
  heroDamage=135,         -- П/В: магический урон герою при срабатывании кога
  manaBurn=0,             -- П/В (нерешённый вопрос): выжигание маны герою (0 = отключено по умолчанию)
  knockbackDistance=260,  -- П/В: дистанция отталкивания героя при разряде
  knockbackDuration=0.35, -- П/В: длительность плавного отталкивания
  clockwerkHeal=240,      -- П/В: дискретное лечение Clockwerk электрическим разрядом вместо урона
  knockbackClockwerkOnHeal=false, -- П/В (нерешённый вопрос): отталкивать ли Clockwerk при лечении
  stepInterval=0.03,      -- Плавное обновление без дрожания (33 Гц)
 },

 rocket={
  unitName="npc_winter_missile_proj",
  windup=0.65,            -- П/В: подготовительная анимация и телеграф направления перед пуском ракеты
  speed=880,              -- П/В: скорость фиксированного прямолинейного полёта (без самонаведения)
  distance=1850,          -- [TRIAL_PARAM] §2.8 увеличенная макс. дальность полёта ракеты (было 1350)
  hitRadius=115,          -- П/В: радиус столкновения с героем
  damage=185,             -- П/В: магический урон при столкновении
  stunDuration=1.6,       -- П/В: длительность оглушения героя
  heightOffset=75,        -- П/В: высота полёта ракеты над землёй
  stepInterval=0.03,      -- Плавное обновление без дрожания (33 Гц)
 },

 assets={
  units={
   "npc_winter_gaoler",
   "npc_winter_clockwerk",
   "npc_winter_tinker",
   "npc_winter_cog_proj",
   "npc_winter_missile_proj",
  },
  -- Материалы моделей подтверждены в mats.txt; анимации, частицы и звуки требуют локальной проверки в клиенте
  models={
   gaoler="models/creeps/darkreef/gaoler/darkreef_gaoler.vmdl",
   clockwerk="models/heroes/rattletrap/rattletrap.vmdl",
   tinker="models/heroes/tinker/tinker.vmdl",
   cog="models/heroes/rattletrap/rattletrap_cog.vmdl",
   missile="models/heroes/gyro/gyro_missile.vmdl",
  },
  particles={
   cogAmbient="particles/units/heroes/hero_rattletrap/rattletrap_cog_ambient.vpcf",
   cogShock="particles/units/heroes/hero_rattletrap/rattletrap_cog_attack.vpcf",
   cogHeal="particles/generic_gameplay/generic_lifesteal.vpcf",
   rearm="particles/units/heroes/hero_tinker/tinker_rearm.vpcf",
   rocketTrail="particles/units/heroes/hero_gyrocopter/gyro_guided_missile.vpcf",
   rocketExplode="particles/units/heroes/hero_gyrocopter/gyro_guided_missile_explosion.vpcf",
   telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
  },
  soundfiles={
   "soundevents/game_sounds_heroes/game_sounds_rattletrap.vsndevts",
   "soundevents/game_sounds_heroes/game_sounds_tinker.vsndevts",
   "soundevents/game_sounds_heroes/game_sounds_gyrocopter.vsndevts",
  },
  sounds={
   cogLaunch="Hero_Rattletrap.Power_Cogs",
   cogShock="Hero_Rattletrap.Power_Cogs_Impact",
   rearm="Hero_Tinker.Rearm",
   rocketLaunch="Hero_Gyrocopter.HomingMissile.Enemy",
   rocketExplode="Hero_Gyrocopter.HomingMissile.Destroy",
  },
 },
}

return C
