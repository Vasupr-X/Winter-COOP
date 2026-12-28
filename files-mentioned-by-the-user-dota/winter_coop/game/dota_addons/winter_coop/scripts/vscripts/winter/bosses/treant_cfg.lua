-- Tunable / preliminary configuration for Boss 2.4.2 (Treant Protector — Босс леса).
-- All numeric values marked П/В are preliminary and must be tuned in Dota 2 playtests.
-- The open between-phases activity slot (§2.4.2) is intentionally left unimplemented (nil).
local C={
 encounter={
  id="treant",
  title="Хранитель леса — Treant Protector",
  duration=360,          -- П/В: верхний предел таймера боя с боссом
  maxTotalEnemies=48,    -- П/В: жёсткий лимит врагов (босс + энты)
  maxEnts=16,            -- П/В: потолок одновременно живых энтов из разрушенных деревьев
 },

 boss={
  id="treant_protector",
  kind="treant_boss",    -- -> npc_winter_treant_boss
  spawnDist=760,         -- П/В: стартовая дистанция спавна босса от центра арены
  globalAttackGap=3.5,   -- П/В: размеренная пауза между запусками фаз/паттернов
  betweenPhasesActivity=nil, -- ОТКРЫТЫЙ СЛОТ (§2.4.2): основная активность между фазами не утверждена автором
 },

 -- Обычные деревья арены и спавн враждебных энтов при разрушении (§2.4.2)
 forest={
  treeDuration=600,          -- П/В: время жизни временных деревьев (удаляются явно в onCleanup)
  centerClearRadius=490,     -- П/В: малая центральная поляна (460–540u) для чистого старта и обзора
  clearingRadius=490,        -- П/В: явный радиус центральной поляны (масштабируется не выше 540u)
  clearingMaxRadius=540,     -- П/В: верхняя граница компактной поляны для больших арен
  heroClearRadius=250,       -- П/В: не спавнить дерево поверх героя
  minTreeSpacing=240,        -- П/В: минимальная дистанция между обычными деревьями
  cardinalCorridorHalf=215,  -- П/В: полуширина 4 кардинальных проходов (430u центр-центр >= 240u проход)
  wallMargin=180,            -- П/В: отступ леса от границы игровой площадки из arena_cfg
  maxElevationDelta=110,     -- П/В: отсекает верхний ярус и лестницы, оставляя лес на полу арены
  treeCutMatchRadius=72,     -- П/В: радиус сопоставления события tree_cut с деревом арены
  -- Процедурный лабиринт из обычных разрушаемых сосен с коридорами >= 240u и карманами укрытий
  labyrinth={
   enabled=true,
   useArenaBounds=true,
   baseCourtLimit=2780,      -- current_6000: courtHalf(3000) - courtPlayableMargin(220)
   innerBandOffset=190,      -- первый пояс лабиринта сразу вокруг поляны (680u на current_6000)
   bandStep=430,             -- шаг между дугами (>= 240u проходимый коридор и <= chainStepRadius)
   arcTreeSpacing=275,       -- целевой шаг сосен вдоль одной дуги лабиринта
   bandJitter=30,            -- лёгкое смещение для изгибов/карманов (даёт >= 370u шаг центр-центр)
   minAngleMarginDeg=10,     -- запас угла от кардинальной оси
   maxBands=12,              -- предохранитель числа поясов для расширенных арен (enlarged_9000)
   minGapAngleSkip=true,     -- чередующиеся разрывы в дугах каждого квадранта
   -- Профильные переопределения лабиринта:
   -- * inner_3840 (3840x3840, +-1920, courtLimit=1720): maxCoord=1540, поляна 460u,
   --   кардинальные проходы 420u (half=210) и диагональные коридоры 260u (half=130),
   --   3 основных пояса (680/1030/1380) + 2 угловые дуги (1730/2060),
   --   со 100% связностью Nature's Guise (chainStepRadius=530u) и сосной в ~257u от спавна босса y=760.
   -- * inner_5280 (5280x5280, +-2640, courtLimit=2420): maxCoord=2240, поляна 500u,
   --   кардинальные проходы 420u (half=210) и диагональные коридоры 260u (half=130),
   --   5 основных поясов + угловые дуги = 160 плотных разрушаемых сосен (в диапазоне 150-220)
   --   со 100% связностью Nature's Guise (chainStepRadius=530u).
   -- * enlarged_9000: ровно 232 дерева в диапазоне 200-250,
   --   плотные дуги 252u с коридорами 430-510u >= 240u, радиальные перегородки для изгибов и
   --   100% связности Nature's Guise с chainStepRadius=530u; сохраняет сосну в 245u от спавна босса y=1050.
   profiles={
    inner_3840={
     courtHalf=1920,
     courtPlayableMargin=200,
     maxCoord=1540,
     clearingRadius=460,
     cardinalHalf=210,
     diagonalCorridorHalf=130,
     bandRadii={680,1030,1380},
     cornerBandRadii={1730,2060},
     arcTreeSpacing=250,
     bandJitter=0,
     minGapAngleSkip=false,
     maxTrees=140,
    },
    inner_5280={
     courtHalf=2640,
     courtPlayableMargin=220,
     maxCoord=2240,
     clearingRadius=500,
     cardinalHalf=210,
     diagonalCorridorHalf=130,
     bandRadii={680,1040,1400,1760,2100},
     cornerBandRadii={2440,2780,3100},
     arcTreeSpacing=250,
     bandJitter=0,
     minGapAngleSkip=false,
     maxTrees=220,
    },
    enlarged_9000={
     bandRadii={720,1150,1660,2170,2680,3190},
     arcTreeSpacing=252,
     bandJitter=0,
     cardinalMidBaffles=true,
     secondDoorwayBand=4,
     baffleOffset=0.14,
     maxTrees=250,
    },
   },
  },
  -- Запасные кольца (используются только если вызывающий явно отключил labyrinth)
  rings={
   {radius=680,count=12,angleOffset=0.20},
   {radius=1095,count=16,angleOffset=0.32},
   {radius=1510,count=20,angleOffset=0.14},
  },
  -- Дополнительное случайное разрушение обычного дерева от повреждающей способности (§2.4.2, П/В)
  abilityBreakEnabled=true,  -- П/В: позволяет героям без встроенной рубки менять лес способностями
  abilityBreakChance=0.35,   -- П/В: шанс сломать ближайшее обычное дерево в зоне попадания способности
  abilityBreakRadius=260,    -- П/В: радиус поиска обычного дерева от точки урона способности
  abilityBreakCooldown=1.25, -- П/В: ограничение частоты (защита от спама тиков DoT)
  abilityBreakMinDamage=35,  -- П/В: минимальный урон способности для срабатывания
 },

 -- Фаза засады: Nature's Guise + приоритет наименьшего абсолютного текущего HP (§2.4.2)
 ambush={
  cooldown=18.0,         -- П/В: перезарядка фазы засады (размеренный темп)
  initialDelay=6.0,      -- П/В: стартовая задержка перед первой возможной засадой
  guiseTreeRadius=265,   -- Нативный радиус Nature's Guise до ближайшего живого дерева (обычного/зачарованного)
  guiseFadeDelay=1.0,    -- П/В: задержка ухода в невидимость рядом с деревом
  guiseGraceDuration=1.0,-- П/В: запас времени после выхода/срубки деревьев до раскрытия
  guisePulseInterval=2.0,-- П/В: интервал пульсации VFX Nature's Guise в скрытности
  treeCoverRadius=265,   -- П/В: радиус укрытия у живого дерева для невидимости (синхронно с guiseTreeRadius)
  chainStepRadius=530,   -- П/В: макс. шаг между соседними деревьями (= 2 * guiseTreeRadius)
  entryGraceRadius=265,  -- П/В: строгий вход в скрытность только в пределах guiseTreeRadius от дерева
  strikeRange=210,       -- П/В: дистанция начала замаха из невидимости
  strikeWindup=0.50,     -- П/В: длительность замаха (синхронизирована с AttackAnimationPoint=0.55)
  strikeHitRadius=320,   -- П/В: радиус попадания в момент удара (можно уклониться рывком/блинком)
  maxStalkDuration=8.5,  -- П/В: предел длительности поиска цели (исключает вечную невидимость)
  bonusMoveSpeedPct=22,  -- П/В: бонус скорости передвижения в скрытности
  strikeDamage=260,      -- П/В: урон удара из невидимости
  rootDuration=2.2,      -- П/В: длительность опутывания/обездвиживания цели
  recoveryDuration=1.5,  -- П/В: окно восстановления после раскрытия для контратаки игроков
  thinkInterval=0.15,    -- П/В: шаг проверки укрытия, маршрута и цели
 },

 -- Фаза зачарованных деревьев: 3 дерева с делениями HP, лозы каждые 2с, аддитивный неистощаемый Living Armor (§2.4.2)
 enchanted={
  cooldown=26.0,                 -- П/В: перезарядка после окончания фазы (без мгновенной замены)
  initialDelay=12.0,             -- П/В: стартовая задержка до первого зачарования
  castDuration=1.20,             -- П/В: читаемый телеграф и анимация каста перед превращением 3 деревьев
  treeCount=3,                   -- Утверждено §2.4.2: до 3 специальных деревьев (не весь лес)
  hitSegments=6,                 -- П/В: HP в делениях (удары как по тотемам/башням)
  blockPerTree=95,               -- П/В: фиксированный постоянный блок урона на дерево (3 -> 285, не истощается)
  vineInterval=2.0,              -- Утверждено §2.4.2: выпуск лоз раз в 2 секунды от каждого живого дерева
  vineDuration=7.0,              -- П/В (§2.4.2: предварительно 6-8 с)
  vineTelegraph=0.60,            -- П/В: читаемое предупреждение до активации урона/замедления лоз
  vineLength=780,                -- П/В: длина линии лоз Nature's Grasp
  vineWidth=140,                 -- П/В: ширина зоны поражения лоз
  vineDps=70,                    -- П/В: магический урон в секунду внутри лоз
  vineSlowPct=-30,               -- П/В: замедление передвижения в лозах
  vineTickInterval=0.25,         -- П/В: шаг проверки и урона лоз
  phaseMaxDuration=nil,          -- §2.4.2 (KB:181, 1718): фаза зачарования не истекает таймером, пока живы зачарованные деревья (nil = без таймера)
  minTreeSeparation=480,         -- П/В: желаемое разнесение 3 зачарованных деревьев по арене
  spawnRegularEntOnDestroy=false,-- П/В (§2.4.2: уточнить у автора; особые энты не вводятся)
 },

 -- Фаза Sprout Nature's Prophet: кольцо настоящих временных деревьев (НЕЛЬЗЯ зачаровывать).
 -- При раннем разрушении ИЛИ истечении срока каждое дерево создаёт РОВНО ОДНОГО энта (entSpawned guard).
 -- При очистке арены или гибели босса энты НЕ появляются.
 sprout={
  cooldown=16.0,         -- [TRIAL_PARAM]: перезарядка кольца Sprout
  initialDelay=9.0,      -- [TRIAL_PARAM]: стартовая задержка перед первым Sprout
  castDuration=0.45,     -- [TRIAL_PARAM]: короткая задержка/анимация каста
  treeCount=8,           -- [TRIAL_PARAM]: число реальных деревьев в кольце
  radius=150,            -- [TRIAL_PARAM]: радиус кольца вокруг цели
  duration=5.0,          -- [TRIAL_PARAM]: время жизни деревьев Sprout до естественного истечения
 },

 -- Фаза Leech Seed: длительный дебафф на герое, радиус лечения движется вместе с заражённым героем.
 -- Лечит Treant и всех живых энтов внутри движущегося радиуса носителя (НЕ вокруг босса!).
 leechSeed={
  cooldown=18.0,         -- [TRIAL_PARAM]: перезарядка Leech Seed
  initialDelay=11.0,     -- [TRIAL_PARAM]: стартовая задержка перед первым Leech Seed
  duration=6.0,          -- [TRIAL_PARAM]: длительность дебаффа на герое
  tickInterval=1.0,      -- [TRIAL_PARAM]: интервал импульсов урона и лечения
  radius=500,            -- [TRIAL_PARAM]: радиус вокруг движущегося носителя
  pulseDamage=55,        -- [TRIAL_PARAM]: магический урон носителю за импульс
  healAmount=180,        -- [TRIAL_PARAM]: лечение Treant и каждого живого энта в радиусе
 },

 -- Ресурсы Source 2 (treant_cis.vmdl, furion_sprout_treant_spawn.vpcf и natures_prophet_treant_ambient.vpcf
 -- сверены с каталогом vpk_paths.txt:8471,88200,88321; параметры CP/attachment и визуал остаются L3/L4 открытыми)
 assets={
  units={"npc_winter_treant_boss","npc_winter_treant_ent","npc_winter_enchanted_tree"},
  entModelScale=1.15,
  models={
   ordinaryTree="models/props_tree/tree_pine_01_heavysnow.vmdl",
   enchantedTree="models/props_tree/frostivus_tree.vmdl",
   boss="models/heroes/treant_protector/treant_protector.vmdl",
   ent="models/items/furion/treant/treant_cis/treant_cis.vmdl", -- Evergreen Stalker (walking winter spruce ent)
  },
  -- Проверенные запасные модели ходячих энтов (только для документации/резерва, отдельно от static/enchanted деревьев)
  entModelFallbacks={
   "models/creeps/pine_cone/pine_cone.vmdl",
   "models/items/furion/treant/father_treant/father_treant.vmdl",
  },
  particles={
   guiseCast="particles/units/heroes/hero_treant/treant_naturesguise_cast.vpcf",
   guisePulse="particles/units/heroes/hero_treant/treant_naturesguise_pulse.vpcf",
   livingArmor="particles/units/heroes/hero_treant/treant_livingarmor.vpcf",
   ambushRoot="particles/units/heroes/hero_treant/treant_overgrowth_vines.vpcf",
   vineLine="particles/units/heroes/hero_treant/treant_bramble_root.vpcf",
   enchantAura="particles/units/heroes/hero_treant/treant_overgrowth_cast.vpcf",
   enchantEyes="particles/units/heroes/hero_treant/treant_eyesintheforest.vpcf",
   tether="particles/units/heroes/hero_treant/treant_leech_seed.vpcf",
   leechSeed="particles/units/heroes/hero_treant/treant_leech_seed.vpcf",
   sproutRing="particles/units/heroes/hero_furion/furion_sprout_damage_aoe_ring.vpcf", -- [UNVERIFIED_L3] CP layout; path in assets.csv CURRENT_ASSET_MANIFEST
   telegraphRing="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
   entSpawn="particles/units/heroes/hero_furion/furion_sprout_treant_spawn.vpcf",
   entAmbient="particles/units/heroes/hero_furion/natures_prophet_treant_ambient.vpcf",
  },
  soundfiles={
   "soundevents/game_sounds_heroes/game_sounds_treant.vsndevts",
   "soundevents/game_sounds_heroes/game_sounds_furion.vsndevts",
  },
  sounds={
   guise="Hero_Treant.NaturesGuise.On",
   ambushStrike="Hero_Treant.Overgrowth.Cast",
   enchantCast="Hero_Treant.LivingArmor.Cast",
   vineCast="Hero_Treant.NaturesGrasp.Cast",
   treeBreak="Hero_Furion.ForceOfNature",
   enchantDestroy="Hero_Treant.LeechSeed.Target",
   sproutCast="Hero_Furion.Sprout", -- [UNVERIFIED_L3] verify soundevent resolution in patch 7052
   leechSeedCast="Hero_Treant.LeechSeed.Cast", -- [UNVERIFIED_L3] event_resolution_not_tested in resource_references.csv
   leechSeedTarget="Hero_Treant.LeechSeed.Target",
  },
 },
}

return C
