local S={}
S.perks={
 primal_beast={
  {"primal_beast_2","Пожирание","Рывок поглощает мелких врагов. За каждого +2 силы и 30 защиты на 10 с."},
  {"primal_beast_3","Сокрушение","Вместо R каждый попавший удар имеет шанс 25% ударить по области на 180."}},
 pudge={
  {"pudge_4","Обратный крюк","Q тянет тебя к первой цели и отбрасывает её на 500. Босс остаётся на месте."},
  {"pudge_1","Ядовитый след","Включённый Rot оставляет на 4 с полосу яда. Перекрытия не суммируются."}},
 lion={
  {"lion_2","Отдача","R мгновенно бьёт конусом и отбрасывает тебя назад. Капитаны дают заряды."},
  {"lion_3","Прыгающий Hex","Новая кнопка с лягушкой. Прыжок до 800 и лечение. Обычный Hex сохраняется."}},
 tiny={{"tiny_1","Каменные слои","+1000 здоровья. На каждые 20% текущего здоровья приходится один слой размера."}}
}
S.maps={"arenas/meadow","arenas/forest","arenas/plains","arenas/special/sven_arena"}
S.corridor="arenas/dire_carnival/corridor"
S.rooms={"Ручей • убей золотого капитана","Засада • разбей две волны троллей","Громовая роща • убей двух капитанов и уклоняйся от разрядов","Огр-громила • прерывай лучи лекарей"}
S.stores={
 {{"boots","Сапоги",500},{"chainmail","Кольчуга",500},{"blades_of_attack","Клинки",450}},
 {{"ogre_axe","Топор огра",1000},{"staff_of_wizardry","Посох",1000},{"lifesteal","Маска",900}},
 {{"platemail","Латы",1400},{"hyperstone","Гиперкамень",2000},{"point_booster","Сфера",1200}}}
S.gold={1000,1500,2000}
function S.new(name)
 assert(S.perks[name])
 return {name=name,choices=S.perks[name],phase="wizard",room=1,owned={},gold=0,lives=3}
end
function S.open(p)
 if p.phase~="wizard" then return false end
 p.phase="choose" return true
end
function S.choose(p,n,apply)
 if p.phase~="choose" then return false end
 local c=p.choices[n]
 if not c or not apply(c[1]) then return false end
 p.owned[c[1]]=true p.phase="entry" return true
end
function S.enter(p,t)
 if p.phase~="entry" then return false end
 p.phase="countdown" p.start=t+3
 return true
end
function S.begin(p,t)
 if p.phase~="countdown" or t<p.start then return false end
 p.phase="fight" return true
end
function S.leave(p)
 if p.phase~="exit" then return false end
 p.phase="corridor" return true
end
function S.clear(p)
 if p.phase~="fight" then return false end
 if p.room==4 then p.phase="won"
 else p.gold=p.gold+S.gold[p.room] p.phase="exit" end
 return true
end
local extra={
 {"gloves","Перчатки",450},{"cloak","Плащ",600},{"ring_of_health","Кольцо здоровья",700},
 {"belt_of_strength","Пояс силы",450},{"robe","Мантия",450},{"boots_of_elves","Эльфийские сапоги",450},
 {"broadsword","Палаш",900},{"void_stone","Камень пустоты",700},
 {"vitality_booster","Усилитель жизни",1000},{"energy_booster","Усилитель маны",800},
 {"blink","Кинжал скачка",2000},{"ultimate_orb","Идеальная сфера",1800}}
local function roll(p)
 local pool,seen={},{}
 local function add(row)
  if not seen[row[1]] and row[3]<=S.gold[p.room] then
   pool[#pool+1]=row seen[row[1]]=true
  end
 end
 local last=p.stock or {}
 for _,row in ipairs(last) do seen[row[1]]=true end
 local stock={}
 if not p.stock then stock[1]=S.stores[p.room][1] seen[stock[1][1]]=true end
 for _,group in ipairs(S.stores) do for _,row in ipairs(group) do add(row) end end
 for _,row in ipairs(extra) do add(row) end
 while #stock<6 do
  stock[#stock+1]=table.remove(pool,math.random(#pool))
 end
 p.stock=stock
end
function S.refresh(p)
 if p.phase~="shop" or p.gold<p.fee then return false end
 p.gold=p.gold-p.fee
 p.fee=p.fee+100
 roll(p)
 return true
end
function S.shop(p)
 if p.phase~="corridor" then return false end
 p.phase="shop" if not p.stock then p.fee=0 roll(p) end return true
end
function S.buy(p,i,give)
 if p.phase~="shop" then return false end
 local row=p.stock and p.stock[i]
 if not row or p.gold<row[3] or not give("item_"..row[1]) then return false end
 p.gold=p.gold-row[3] return true
end
function S.close(p)
 if p.phase~="shop" then return false end
 p.phase="corridor" return true
end
function S.advance(p)
 if p.phase~="corridor" then return false end
 p.stock=nil p.room=p.room+1 p.phase="entry" return true
end
function S.die(p)
 if p.phase~="fight" then return false end
 p.lives=p.lives-1
 if p.lives<=0 then p.phase="lost" end
 return true
end
function S.layers(hp,max) return math.min(5,math.max(0,math.ceil(5*hp/max))) end
return S
