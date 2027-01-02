-- R6 §13.21 & §13.22 Complete Snowflake Data Catalog:
--   - Exact 267 Personal Snowflake types across all 18 approved heroes (x 4 rarities = 1,068 variants)
--   - Exact 7 Common-Gift Snowflake types (x 4 rarities = 28 variants)
--   - Item Passive Amplifiers (+10%, +20%, +30%, +40%)
--   - Standalone Negatives & Attached Defects
--   - Automatic Gift Replacement mapping (§13.22)
local Data = {}

Data.RARITIES = {
 { id = "common", label = "Обычная", tier = 1, mult = 1.0, price = 400, ampPct = 10, weight = 48 },
 { id = "rare", label = "Редкая", tier = 2, mult = 1.5, price = 700, ampPct = 20, weight = 30 },
 { id = "epic", label = "Эпическая", tier = 3, mult = 2.2, price = 1200, ampPct = 30, weight = 16 },
 { id = "legendary", label = "Легендарная", tier = 4, mult = 3.2, price = 2200, ampPct = 40, weight = 6 },
}

Data.RARITY_BY_ID = {}
for _, r in ipairs(Data.RARITIES) do Data.RARITY_BY_ID[r.id] = r end

-- R6 §13.4–21. IDs are section-local row numbers; no inferred rarity multipliers.
Data.PERSONAL = {}
Data.PERSONAL_BY_ID = {}
Data.PERSONAL_BY_HERO = {}
Data.AUTO_REPLACE = {}
local function row(hero,n,label,levels,gift,pending,secondary)
 local key=hero.."_"..n
 local id="sf_"..key
 local def={id=id,hero=hero,scope="personal",statKey=key,label=label,baseValue=levels[1],levels=levels,requiresGift=gift,pending=pending,secondary=secondary}
 Data.PERSONAL[#Data.PERSONAL+1]=def
 Data.PERSONAL_BY_ID[id]=def
 local pool=Data.PERSONAL_BY_HERO[hero] or {}
 pool[#pool+1]=def
 Data.PERSONAL_BY_HERO[hero]=pool
end
row("primal_beast",1,"Q Onslaught · Урон",{30,45,60,75},nil)
row("primal_beast",2,"Q · Оглушение, с",{0.1,0.2,0.3,0.4},nil)
row("primal_beast",3,"Q · КД, с",{-1,-2,-3,-4},nil)
row("primal_beast",4,"Q · Ускорение разгона, %",{10,15,20,25},1)
row("primal_beast",5,"Q · Максимальная скорость",{25,50,75,100},1)
row("primal_beast",6,"W Trample · Множитель урона атаки, п.п.",{5,7.5,10,12.5},nil)
row("primal_beast",7,"W · Длительность, с",{0.5,0.75,1,1.25},nil)
row("primal_beast",8,"W · КД, с",{-1,-2,-3,-4},nil)
row("primal_beast",9,"W · Дальность прыжка",{75,125,175,225},2)
row("primal_beast",10,"W · Длительность перевозки, с",{1,1.5,2,2.5},2)
row("primal_beast",11,"E Uproar · Броня за стак",{0.5,0.75,1,1.25},nil)
row("primal_beast",12,"E · Длительность усиления, с",{1,1.5,2,2.5},nil)
row("primal_beast",13,"Rock Throw · Урон",{40,60,80,100},nil)
row("primal_beast",14,"R Pulverize · Урон за удар",{20,30,40,50},nil)
row("primal_beast",15,"R · Длительность, с",{0.25,0.5,0.75,1},nil)
row("primal_beast",16,"R · КД, с",{-2,-3,-4,-5},nil)
row("primal_beast",17,"R · Шанс пассивного срабатывания, п.п.",{2,3,4,5},4)
row("primal_beast",18,"Innate Colossal · Эффективность, %",{10,15,20,25},nil)
row("sven",1,"Q Storm Hammer · Урон",{40,60,80,100},nil)
row("sven",2,"Q · Оглушение, с",{0.1,0.2,0.3,0.4},nil)
row("sven",3,"Q · КД, с",{-1,-2,-3,-4},nil)
row("sven",4,"Q · Дальность отскока",{50,75,100,125},1)
row("sven",5,"Q · Число отскоков",{1,2,3,4},1)
row("sven",6,"W Great Cleave · Прорубание, п.п.",{5,10,15,20},nil)
row("sven",7,"W · Дальность прорубания",{50,75,100,125},nil)
row("sven",8,"W · Конечная ширина",{25,50,75,100},nil)
row("sven",9,"W · Дальность волны",{100,150,200,250},2)
row("sven",10,"E Warcry · Броня",{2,3,4,5},nil)
row("sven",11,"E · Скорость передвижения, п.п.",{3,4,5,6},nil)
row("sven",12,"E · Длительность, с",{1,1.5,2,2.5},nil)
row("sven",13,"R God's Strength · Доп. урон, п.п.",{10,15,20,25},nil)
row("sven",14,"R · Длительность, с",{2,3,4,5},nil)
row("sven",15,"R · КД, с",{-5,-7.5,-10,-12.5},nil)
row("sven",16,"Innate · Эффективность взаимосвязанной брони/урона, %",{10,15,20,25},4)
row("pudge",1,"Q Meat Hook · Урон",{40,60,80,100},nil)
row("pudge",2,"Q · Дальность",{75,125,175,225},nil)
row("pudge",3,"Q · КД, с",{-1,-2,-3,-4},nil)
row("pudge",4,"W Rot · Урон/с",{10,15,20,25},nil)
row("pudge",5,"W · Радиус",{20,30,40,50},nil)
row("pudge",6,"W · Замедление, п.п.",{3,4,5,6},nil)
row("pudge",7,"W · Жизнь оставленного облака, с",{0.5,1,1.5,2},2)
row("pudge",8,"E Meat Shield · Блок",{5,7.5,10,12.5},nil)
row("pudge",9,"E · Длительность, с",{1,1.5,2,2.5},nil)
row("pudge",10,"E · КД, с",{-1,-2,-3,-4},nil)
row("pudge",11,"E Junior · КД возрождения Младшего, с",{-1,-2,-3,-5},4)
row("pudge",12,"R Dismember · Множитель силы в уроне, п.п.",{5,7.5,10,12.5},nil)
row("pudge",13,"R · Длительность, с",{0.25,0.5,0.75,1},nil)
row("pudge",14,"R · КД, с",{-2,-3,-4,-5},nil)
row("pudge",15,"R Желудок · Реген HP/с за проглоченную цель",{2,3,4,5},3)
row("pudge",16,"R Желудок · Доп. постоянная сила за переваривание",{0.25,0.5,0.75,1},3)
row("pudge",17,"Innate Flesh Heap · Эффективность накопления, %",{10,15,20,25},nil,true)
row("lycan",1,"Q Summon Wolves · HP волков",{50,75,100,125},nil)
row("lycan",2,"Q · Урон волков",{5,10,15,20},nil)
row("lycan",3,"Q · КД, с",{-1,-2,-3,-4},nil)
row("lycan",4,"W Howl · Снижение брони",{1,1.5,2,2.5},nil)
row("lycan",5,"W · Снижение урона атаки, п.п.",{3,4,5,6},nil)
row("lycan",6,"W · Длительность, с",{1,1.5,2,2.5},nil)
row("lycan",7,"E Feral Impulse · Бонус базового урона, п.п.",{3,5,7,9},nil)
row("lycan",8,"E · Реген HP/с",{1,2,3,4},nil)
row("lycan",9,"R Shapeshift · Длительность, с",{2,3,4,5},nil)
row("lycan",10,"R · Множитель крита, п.п.",{10,15,20,25},nil)
row("lycan",11,"R · КД, с",{-5,-7.5,-10,-12.5},nil)
row("lycan",12,"W Howl · Урон в бешенстве, %",{5,10,15,20},1)
row("lycan",13,"Призрачные волки · Жизнь, с",{2,4,6,8},3)
row("lycan",14,"Призрачные волки · Эффективность общего бонуса HP и урона, %",{5,10,15,20},3)
row("lycan",15,"Хищный наскок · Максимальная дальность",{50,75,100,125},4)
row("lycan",16,"Хищный наскок · Доп. множитель атаки, п.п.",{5,10,15,20},4)
row("earth_spirit",1,"Q Boulder Smash · Урон",{30,45,60,75},nil)
row("earth_spirit",2,"Q · Дальность полёта",{100,150,200,250},nil)
row("earth_spirit",3,"Q · Замедление, п.п.",{3,4,5,6},nil)
row("earth_spirit",4,"Q · КД, с",{-0.5,-1,-1.5,-2},nil)
row("earth_spirit",5,"W Rolling Boulder · Множитель силы, п.п.",{15,25,35,45},nil)
row("earth_spirit",6,"W · Оглушение, с",{0.1,0.15,0.2,0.25},nil)
row("earth_spirit",7,"W · Дальность",{50,100,150,200},nil)
row("earth_spirit",8,"W · Длительность управляемого качения, с",{1,1.5,2,2.5},4)
row("earth_spirit",9,"E Geomagnetic Grip · Урон",{40,60,80,100},nil)
row("earth_spirit",10,"E · Дальность применения",{50,75,100,125},nil)
row("earth_spirit",11,"E · Радиус полярности",{25,50,75,100},3)
row("earth_spirit",12,"E · Длительность полярности, с",{0.5,0.75,1,1.25},3)
row("earth_spirit",13,"R Magnetize · Урон/с",{10,15,20,25},nil)
row("earth_spirit",14,"R · Исходный радиус",{25,50,75,100},nil)
row("earth_spirit",15,"R · КД, с",{-3,-5,-7,-9},nil)
row("bounty_hunter",1,"Q Shuriken Toss · Урон",{30,45,60,75},nil)
row("bounty_hunter",2,"Q · Дальность применения",{50,75,100,125},nil)
row("bounty_hunter",3,"Q · КД, с",{-0.25,-0.5,-0.75,-1},nil)
row("bounty_hunter",4,"W Jinada · Урон",{20,30,40,50},nil)
row("bounty_hunter",5,"W · КД, с",{-0.25,-0.5,-0.75,-1},nil)
row("bounty_hunter",6,"W · Эффективность яда (все составляющие), %",{5,10,15,20},2)
row("bounty_hunter",7,"E Shadow Walk · Оглушение, с",{0.1,0.2,0.3,0.4},nil)
row("bounty_hunter",8,"E · КД, с",{-1,-2,-3,-4},nil)
row("bounty_hunter",9,"E · Скорость накопления крита, %",{5,10,15,20},3)
row("bounty_hunter",10,"R Track · Длительность метки, с",{2,3,4,5},nil)
row("bounty_hunter",11,"R · Эффективность восстановления HP от сыра, %",{10,15,20,25},4)
row("juggernaut",1,"Q Blade Fury · Урон/с",{15,20,25,30},nil)
row("juggernaut",2,"Q · КД, с",{-1,-2,-3,-4},nil)
row("juggernaut",3,"Q · Дальность возврата Blade Fury",{75,125,175,225},1)
row("juggernaut",4,"W Healing Ward · Лечение % макс. HP/с, п.п.",{0.2,0.3,0.4,0.5},nil)
row("juggernaut",5,"W · Радиус",{25,50,75,100},nil)
row("juggernaut",6,"W · Длительность, с",{2,3,4,5},nil)
row("juggernaut",7,"E Blade Dance · Шанс крита, п.п.",{2,3,4,5},nil)
row("juggernaut",8,"E · Множитель крита, п.п.",{10,15,20,25},nil)
row("juggernaut",9,"E · Лечение от контратаки, %",{5,10,15,20},2)
row("juggernaut",10,"E · Уклонение, п.п.",{2,3,4,5},2)
row("juggernaut",11,"R Omnislash · Доп. урон",{10,15,20,25},nil)
row("juggernaut",12,"R · Длительность, с",{0.25,0.5,0.75,1},nil)
row("juggernaut",13,"R · КД, с",{-5,-7.5,-10,-12.5},nil)
row("juggernaut",14,"R · Дальность ручного рывка",{50,100,150,200},4)
row("juggernaut",15,"Innate Острота меча · Эффективность положительных стаков, %",{5,10,15,20},nil)
row("templar_assassin",1,"Q Refraction · Доп. урон атаки",{10,15,20,25},nil)
row("templar_assassin",2,"Q · Число защитных зарядов",{1,2,3,4},nil)
row("templar_assassin",3,"Q · КД, с",{-1,-2,-3,-4},nil)
row("templar_assassin",4,"Q · Эффективность случайного щита, %",{5,10,15,20},1)
row("templar_assassin",5,"W Meld · Доп. урон",{25,40,55,70},nil)
row("templar_assassin",6,"W · Снижение брони",{1,1.5,2,2.5},nil)
row("templar_assassin",7,"W · КД, с",{-0.5,-1,-1.5,-2},nil)
row("templar_assassin",8,"E Psi Blades · Дальность атаки",{15,25,35,45},nil)
row("templar_assassin",9,"E · Дальность вторичного луча",{50,100,150,200},nil)
row("templar_assassin",10,"E · Жизнь материализованной стены, с",{0.5,0.75,1,1.25},4)
row("templar_assassin",11,"R Psionic Trap · Урон",{40,60,80,100},nil)
row("templar_assassin",12,"R · Замедление, п.п.",{3,4,5,6},nil)
row("templar_assassin",13,"R · КД, с",{-0.25,-0.5,-0.75,-1},nil)
row("templar_assassin",14,"Innate Inner Peace · Эффективность медитации (HP и мана), %",{10,15,20,25},nil)
row("drow_ranger",1,"Q Frost Arrows · Доп. урон",{5,10,15,20},nil)
row("drow_ranger",2,"Q · Замедление, п.п.",{3,4,5,6},nil)
row("drow_ranger",3,"Q · Длительность обездвиживания снеговиком, с",{0.25,0.5,0.75,1},1)
row("drow_ranger",4,"W Gust · Дальность применения",{50,100,150,200},nil)
row("drow_ranger",5,"W · КД, с",{-1,-2,-3,-4},nil)
row("drow_ranger",6,"W · Длительность ледяной стены, с",{0.5,1,1.5,2},2)
row("drow_ranger",7,"E Multishot · Множитель урона, п.п.",{5,10,15,20},nil)
row("drow_ranger",8,"E · Дальность полёта",{50,100,150,200},nil)
row("drow_ranger",9,"E · КД, с",{-1,-2,-3,-4},nil)
row("drow_ranger",10,"R Marksmanship · Шанс срабатывания, п.п.",{2,3,4,5},nil)
row("drow_ranger",11,"R · Доп. урон",{10,15,20,25},nil)
row("drow_ranger",12,"R · Множитель крита по мишени, п.п.",{25,50,75,100},4)
row("drow_ranger",13,"Innate Precision Aura · Эффективность, %",{5,10,15,20},nil)
row("faceless_void",1,"Q Time Walk · Дальность",{50,75,100,125},nil)
row("faceless_void",2,"Q · Окно отката урона, с",{0.2,0.3,0.4,0.5},nil)
row("faceless_void",3,"Q · КД, с",{-0.25,-0.5,-0.75,-1},nil)
row("faceless_void",4,"W Time Dilation · Урон за дебафф",{5,10,15,20},nil)
row("faceless_void",5,"W · Усиление изменения длительности эффектов, %",{5,10,15,20},nil)
row("faceless_void",6,"W · Радиус",{25,50,75,100},nil)
row("faceless_void",7,"W · КД, с",{-1,-2,-3,-4},nil)
row("faceless_void",8,"E Time Lock · Шанс, п.п.",{1,2,3,4},nil)
row("faceless_void",9,"E · Урон",{10,15,20,25},nil)
row("faceless_void",10,"E · Оглушение, с",{0.05,0.1,0.15,0.2},nil)
row("faceless_void",11,"R Chronosphere · Радиус",{25,50,75,100},nil)
row("faceless_void",12,"R · Длительность, с",{0.25,0.5,0.75,1},nil)
row("faceless_void",13,"R · КД, с",{-5,-7.5,-10,-12.5},nil)
row("faceless_void",14,"Пульсация · Радиус",{25,50,75,100},2)
row("faceless_void",15,"Пульсация · Эффективность ускорения КД, %",{5,10,15,20},2)
row("faceless_void",16,"Innate Backtrack · Шанс, п.п.",{1,1.5,2,2.5},nil)
row("silencer",1,"Q Arcane Curse · Урон/с (и наследуемое лечение)",{5,10,15,20},nil)
row("silencer",2,"Q · Радиус",{25,50,75,100},nil)
row("silencer",3,"Q · Длительность, с",{1,1.5,2,2.5},nil)
row("silencer",4,"Q · КД, с",{-1,-2,-3,-4},nil)
row("silencer",5,"W Glaives of Wisdom · Множитель INT, п.п.",{5,10,15,20},nil)
row("silencer",6,"W · Жизнь временного INT, с",{2,4,6,8},nil)
row("silencer",7,"W · INT за убийство",{0.25,0.5,0.75,1},nil)
row("silencer",8,"E Last Word · Урон",{30,45,60,75},nil)
row("silencer",9,"E · Множитель разницы INT (коэффициент)",{0.1,0.2,0.3,0.4},nil)
row("silencer",10,"E · Радиус (в т.ч. распространения цепи)",{25,50,75,100},nil)
row("silencer",11,"E · КД, с",{-1,-2,-3,-4},nil)
row("silencer",12,"R Global Silence · Длительность, с",{0.25,0.5,0.75,1},nil)
row("silencer",13,"R · КД, с",{-5,-7.5,-10,-12.5},nil)
row("silencer",14,"Innate Suppression · Эффективность, %",{5,10,15,20},nil)
row("puck",1,"Q Illusory Orb · Урон",{30,45,60,75},nil)
row("puck",2,"Q · Дальность полёта",{100,150,200,250},nil)
row("puck",3,"Q · КД, с",{-0.5,-1,-1.5,-2},nil)
row("puck",4,"W Waning Rift · Урон",{30,45,60,75},nil)
row("puck",5,"W · Радиус",{25,50,75,100},nil)
row("puck",6,"W · КД, с",{-1,-2,-3,-4},nil)
row("puck",7,"W · Жизнь купола, с",{0.5,0.75,1,1.25},2)
row("puck",8,"E Phase Shift · Длительность, с",{0.15,0.25,0.35,0.45},nil)
row("puck",9,"E · КД, с",{-0.25,-0.5,-0.75,-1},nil)
row("puck",10,"E · Радиус перемещения целей",{25,50,75,100},3)
row("puck",11,"R Dream Coil · Начальный урон И урон разрыва (каждый)",{40,60,80,100},nil)
row("puck",12,"R · Радиус захвата",{25,50,75,100},nil)
row("puck",13,"R · Длительность, с",{0.5,0.75,1,1.25},nil)
row("puck",14,"R · КД, с",{-3,-5,-7,-9},nil)
row("puck",15,"Innate · Восстановление HP И маны, п.п.",{0.2,0.3,0.4,0.5},nil)
row("lich",1,"Q Frost Blast · Урон по области",{30,45,60,75},nil)
row("lich",2,"Q · Радиус",{25,50,75,100},nil)
row("lich",3,"Q · КД, с",{-0.5,-1,-1.5,-2},nil)
row("lich",4,"Q · Дальность снежного кома",{75,125,175,225},1)
row("lich",5,"W Frost Shield · Урон/с",{10,15,20,25},nil)
row("lich",6,"W · Длительность, с",{1,1.5,2,2.5},nil)
row("lich",7,"W · КД, с",{-1,-2,-3,-4},nil)
row("lich",8,"W · Лечение в коконе, п.п. макс. HP",{2,3,4,5},2)
row("lich",9,"E Sinister Gaze · Длительность, с",{0.1,0.2,0.3,0.4},nil)
row("lich",10,"E · КД, с",{-1,-2,-3,-4},nil)
row("lich",11,"E · Эффективность восстановления маны, %",{5,10,15,20},nil)
row("lich",12,"R Chain Frost · Начальный урон / прирост урона за отскок (одна снежинка)",{40,60,80,100},nil,nil,{5,10,15,20})
row("lich",13,"R · Дальность отскока",{50,75,100,125},nil)
row("lich",14,"R · КД, с",{-3,-5,-7,-9},nil)
row("lich",15,"R · Сопротивление урону союзной цели, п.п.",{2,3,4,5},3)
row("chen",1,"Q Penitence · Урон И лечение (каждое)",{25,40,55,70},nil)
row("chen",2,"Q · Бонус скорости атаки",{10,15,20,25},nil)
row("chen",3,"Q · Радиус",{25,50,75,100},nil)
row("chen",4,"Q · КД, с",{-1,-2,-3,-4},nil)
row("chen",5,"W Holy Persuasion · Общий бонус базовых характеристик единой снежинкой, п.п.",{5,10,15,20},nil)
row("chen",6,"W · КД, с",{-1,-2,-3,-4},nil)
row("chen",7,"W · Эффективность ветерана, %",{5,10,15,20},2)
row("chen",8,"E Аура · Броня",{0.5,1,1.5,2},nil)
row("chen",9,"E · Реген HP/с",{1,2,3,4},nil)
row("chen",10,"E · Доля урона в лечение цели связи, п.п.",{1,2,3,4},3)
row("chen",11,"R Hand of God · Мгновенное лечение",{40,60,80,100},nil)
row("chen",12,"R · Лечение/с",{5,10,15,20},nil)
row("chen",13,"R · КД, с",{-3,-5,-7,-9},nil)
row("techies",1,"Q Sticky Bomb · Урон",{40,60,80,100},nil)
row("techies",2,"Q · Радиус",{25,50,75,100},nil)
row("techies",3,"Q · КД, с",{-0.5,-1,-1.5,-2},nil)
row("techies",4,"W Reactive Tazer · Радиус",{25,50,75,100},nil)
row("techies",5,"W · Скорость передвижения, п.п.",{3,4,5,6},nil)
row("techies",6,"W · КД, с",{-1,-2,-3,-4},nil)
row("techies",7,"W · Эффективность урона взрывных импульсов, %",{10,15,20,25},2)
row("techies",8,"E Blast Off · Урон",{50,75,100,125},nil)
row("techies",9,"E · Радиус",{25,50,75,100},nil)
row("techies",10,"E · Оглушение, с",{0.1,0.2,0.3,0.4},nil)
row("techies",11,"R Proximity Mines · Урон",{50,75,100,125},nil)
row("techies",12,"R · Радиус",{25,50,75,100},nil)
row("techies",13,"R · Восстановление заряда, с",{-1,-2,-3,-4},nil)
row("techies",14,"Innate M.A.D. · Коэффициент регена от макс. маны/с, п.п.",{0.01,0.02,0.03,0.04},nil)
row("techies",15,"Innate/бочка · Коэффициент урона бочки от макс. маны, п.п.",{2,3,4,5},nil)
row("brewmaster",1,"Q Thunder Clap · Урон",{30,45,60,75},nil)
row("brewmaster",2,"Q · Радиус",{25,50,75,100},nil)
row("brewmaster",3,"Q · КД, с",{-1,-2,-3,-4},nil)
row("brewmaster",4,"Q · Дальность прыжка",{75,125,175,225},1)
row("brewmaster",5,"W Cinder Brew · Урон горения",{30,45,60,75},nil)
row("brewmaster",6,"W · Радиус",{25,50,75,100},nil)
row("brewmaster",7,"W · КД, с",{-1,-2,-3,-4},nil)
row("brewmaster",8,"W · Эффективность напитков (восстановление), %",{5,10,15,20},2)
row("brewmaster",9,"E Drunken Brawler · Эффективность стоек, %",{5,10,15,20},nil)
row("brewmaster",10,"E · Длительность Brewed Up, с",{0.5,1,1.5,2},nil)
row("brewmaster",11,"E · Урон пьяных атак, %",{5,10,15,20},3)
row("brewmaster",12,"R Primal Split · HP элементалей",{100,150,200,250},nil)
row("brewmaster",13,"R · Урон атаки элементалей",{10,15,20,25},nil)
row("brewmaster",14,"R · Длительность, с",{1,2,3,4},nil)
row("brewmaster",15,"R · КД, с",{-5,-7.5,-10,-12.5},nil)
row("wisp",1,"Q Tether · Эффективность передачи HP/маны, %",{5,10,15,20},nil)
row("wisp",2,"Q · Дальность разрыва",{50,100,150,200},nil)
row("wisp",3,"Q · Скорость передвижения, п.п.",{2,3,4,5},nil)
row("wisp",4,"W Spirits · Урон",{10,15,20,25},nil)
row("wisp",5,"W · Радиус столкновения",{10,15,20,25},nil)
row("wisp",6,"W · КД, с",{-1,-2,-3,-4},nil)
row("wisp",7,"E Overcharge · Скорость атаки",{10,15,20,25},nil)
row("wisp",8,"E · Усиление заклинаний, п.п.",{1,2,3,4},nil)
row("wisp",9,"E · Длительность, с",{0.5,1,1.5,2},nil)
row("wisp",10,"E · Эффективность роста HP/маны, %",{5,10,15,20},3)
row("wisp",11,"R Relocate · КД (в подарке восстановление зарядов), с",{-5,-7.5,-10,-12.5},nil)
row("wisp",12,"R · Задержка каста, с",{-0.25,-0.5,-0.75,-1},nil)
row("wisp",13,"Innate Equilibrium · Эффективность обоих направлений, %",{5,10,15,20},nil)
row("batrider",1,"Q Sticky Napalm · Доп. урон за стак",{2,3,4,5},nil)
row("batrider",2,"Q · Радиус",{25,50,75,100},nil)
row("batrider",3,"Q · КД, с",{-0.25,-0.5,-0.75,-1},nil)
row("batrider",4,"Q · Жизнь масляной лужи, с",{1,2,3,4},1)
row("batrider",5,"W Flamebreak · Урон горения",{20,30,40,50},nil)
row("batrider",6,"W · Радиус взрыва",{25,50,75,100},nil)
row("batrider",7,"W · КД, с",{-1,-2,-3,-4},nil)
row("batrider",8,"W · Длительность бомбардировки, с",{1,2,3,4},2)
row("batrider",9,"E Firefly · Урон/с",{10,15,20,25},nil)
row("batrider",10,"E · Ширина следа",{20,30,40,50},nil)
row("batrider",11,"E · КД, с",{-2,-3,-4,-5},nil)
row("batrider",12,"E · Эффективность накопления бонусов (MS и spell amp), %",{5,10,15,20},3)
row("batrider",13,"R Flaming Lasso · Урон (базовый параметр, проверить единицу)",{30,45,60,75},nil)
row("batrider",14,"R · Длительность, с",{0.25,0.5,0.75,1},nil)
row("batrider",15,"R · КД, с",{-3,-5,-7,-9},nil)
row("batrider",16,"Innate Smoldering Resin · Множитель урона, п.п.",{2,3,4,5},nil)
Data.AUTO_REPLACE["sf_earth_spirit_7"]={[Data.PERSONAL_BY_ID["sf_earth_spirit_8"].requiresGift]="sf_earth_spirit_8"}
Data.AUTO_REPLACE["sf_juggernaut_12"]={[Data.PERSONAL_BY_ID["sf_juggernaut_14"].requiresGift]="sf_juggernaut_14"}
Data.AUTO_REPLACE["sf_templar_assassin_2"]={[Data.PERSONAL_BY_ID["sf_templar_assassin_4"].requiresGift]="sf_templar_assassin_4"}
Data.AUTO_REPLACE["sf_lich_2"]={[Data.PERSONAL_BY_ID["sf_lich_4"].requiresGift]="sf_lich_4"}
Data.AUTO_REPLACE["sf_brewmaster_9"]={[Data.PERSONAL_BY_ID["sf_brewmaster_11"].requiresGift]="sf_brewmaster_11"}
Data.AUTO_REPLACE["sf_wisp_9"]={[Data.PERSONAL_BY_ID["sf_wisp_10"].requiresGift]="sf_wisp_10"}
-- R7 gift-replacement exclusions: snowflakes whose base skill/mechanics are replaced or disabled when a specific gift is active.
for i=12,15 do Data.PERSONAL_BY_ID["sf_brewmaster_"..i].forbidsGift=4 end
Data.PERSONAL_BY_ID["sf_brewmaster_9"].forbidsGift = 3
Data.PERSONAL_BY_ID["sf_brewmaster_10"].forbidsGift = 3
Data.PERSONAL_BY_ID["sf_primal_beast_3"].forbidsGift = 1
Data.PERSONAL_BY_ID["sf_primal_beast_15"].forbidsGift = 4
Data.PERSONAL_BY_ID["sf_primal_beast_16"].forbidsGift = 4
Data.PERSONAL_BY_ID["sf_batrider_11"].forbidsGift = 3
Data.COMMON = {
 { id="sf_common_flawless_amp", scope="common", commonGift="flawless", statKey="flawless_amp", baseValue=0.25, levels={0.25,0.5,0.75,1.0}, label="Усиление заклинаний за бой" },
 { id="sf_common_panic_attack_heal", scope="common", commonGift="panic_attack", statKey="panic_attack_heal", baseValue=0.1, levels={0.1,0.2,0.3,0.4}, label="Лечение за убийство" },
 { id="sf_common_panic_attack_cd", scope="common", commonGift="panic_attack", statKey="panic_attack_cd", baseValue=-5, levels={-5,-10,-15,-20}, label="Перезарядка паники" },
 { id="sf_common_guardian_golem_hp", scope="common", commonGift="guardian_golem", statKey="guardian_golem_hp", baseValue=50, levels={50,100,150,200}, label="Здоровье голема" },
 { id="sf_common_guardian_golem_damage", scope="common", commonGift="guardian_golem", statKey="guardian_golem_damage", baseValue=5, levels={5,10,15,20}, label="Урон голема" },
 { id="sf_common_guardian_golem_armor", scope="common", commonGift="guardian_golem", statKey="guardian_golem_armor", baseValue=1, levels={1,2,3,4}, label="Броня голема" },
 { id="sf_common_second_wind_interval", scope="common", commonGift="second_wind", statKey="second_wind_interval", baseValue=-2, levels={-2,-3,-4,-5}, label="Интервал бесплатного применения" },

}

Data.COMMON_BY_ID = {}
for _, c in ipairs(Data.COMMON) do Data.COMMON_BY_ID[c.id] = c end

-- Attached Defects (15% of shop components carry snowflake + defect) & Standalone Negatives (5%)
Data.DEFECTS = {
 { id = "def_mana_tax", label = "Дефект: +12% расход маны", stat = "mana_cost_pct", value = 12 },
 { id = "def_fragile", label = "Дефект: -4 брони", stat = "armor", value = -4 },
 { id = "def_sluggish", label = "Дефект: -18 скорости передвижения", stat = "move_speed", value = -18 },
 { id = "def_slow_hands", label = "Дефект: -15 скорости атаки", stat = "attack_speed", value = -15 },
 { id = "def_magic_vuln", label = "Дефект: -10% сопротивления магии", stat = "magic_resist", value = -10 },
}

Data.STANDALONE_NEGATIVES = {
 { id = "neg_heavy_snow", label = "Тяжёлый наст: -25 скорости", stat = "move_speed", value = -25 },
 { id = "neg_frostbite", label = "Обморожение: -8% исходящего урона", stat = "outgoing_dmg_pct", value = -8 },
 { id = "neg_brittle", label = "Хрупкость: -6 брони", stat = "armor", value = -6 },
 { id = "neg_drain", label = "Ледяная стужа: -3 маны/сек", stat = "mana_regen", value = -3 },
}

return Data
