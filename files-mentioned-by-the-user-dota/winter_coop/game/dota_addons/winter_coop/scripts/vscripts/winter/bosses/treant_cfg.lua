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
  centerClearRadius=360,     -- П/В: свободная зона вокруг центра арены
  heroClearRadius=250,       -- П/В: не спавнить дерево поверх героя
  minTreeSpacing=240,        -- П/В: минимальная дистанция между обычными деревьями
  maxElevationDelta=110,     -- П/В: отсекает верхний ярус и лестницы, оставляя лес на полу арены
  treeCutMatchRadius=72,     -- П/В: радиус сопоставления события tree_cut с деревом арены
  -- Кольца леса: подобраны так, чтобы формировать реальные скрытные маршруты (<= chainStepRadius) и коридоры
  rings={
   {radius=540,count=8,angleOffset=0.20},
   {radius=940,count=10,angleOffset=0.52},
   {radius=1340,count=10,angleOffset=0.10},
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
  treeCoverRadius=285,   -- П/В: радиус укрытия у живого дерева для невидимости
  chainStepRadius=540,   -- П/В: макс. шаг между соседними деревьями (<= 2 * treeCoverRadius)
  entryGraceRadius=330,  -- П/В: допустимая дистанция босса до ближайшего дерева для входа в скрытность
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

 -- Ресурсы Source 2 (часть моделей подтверждена hall.lua; частицы/звуки Treant требуют локальной проверки в клиенте)
 assets={
  units={"npc_winter_treant_boss","npc_winter_treant_ent","npc_winter_enchanted_tree"},
  models={
   ordinaryTree="models/props_tree/tree_pine_01_heavysnow.vmdl",
   enchantedTree="models/props_tree/frostivus_tree.vmdl",
   boss="models/heroes/treant_protector/treant_protector.vmdl",
   ent="models/heroes/furion/treant.vmdl",
  },
  particles={
   guiseCast="particles/units/heroes/hero_treant/treant_naturesguise_cast.vpcf",
   livingArmor="particles/units/heroes/hero_treant/treant_livingarmor.vpcf",
   ambushRoot="particles/units/heroes/hero_treant/treant_overgrowth_vines.vpcf",
   vineLine="particles/units/heroes/hero_treant/treant_bramble_root.vpcf",
   enchantAura="particles/units/heroes/hero_treant/treant_overgrowth_cast.vpcf",
   tether="particles/units/heroes/hero_treant/treant_leech_seed.vpcf",
   telegraphRing="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
   entSpawn="particles/items2_fx/teleport_end.vpcf",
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
  },
 },
}

return C
