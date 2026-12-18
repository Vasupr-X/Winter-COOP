local M={}
local skills={
 pudge={"Крюк","Гниение","Расчленение"},
 tiny={"Лавина","Бросок","Дерево"},
 lion={"Шипы","Сглаз","Палец смерти"},
 primal_beast={"Рывок","Топот","Взрывная сила"}}
local abilities={
 pudge={"pudge_meat_hook","pudge_rot","pudge_dismember"},
 tiny={"tiny_avalanche","tiny_toss","tiny_tree_grab"},
 lion={"lion_impale","lion_voodoo","lion_finger_of_death"},
 primal_beast={"primal_beast_onslaught","primal_beast_trample","primal_beast_uproar"}}
local function roll(p,k)
 return {kind=k or math.random(1,6),rank=math.random(1,p.room)}
end
function M.describe(p,x)
 if not x then return "◇ Свободно" end
 local r=x.rank
 local label=({"Урон +"..r*20,"Броня +"..r*4,"Скорость атаки +"..r*30})[x.kind]
 if not label then label=skills[p.name][x.kind-3].."  −"..math.min(60,r*8) .."% КД" end
 return "◆ "..r.."  "..label
end
function M.offer(p)
 if p.offered==p.stock then return end
 p.offered=p.stock
 p.deals={}
 for i,row in ipairs(p.stock) do
  local code=i==1 and 4 or (i%2==0 and math.random(1,6) or nil)
  if p.name=="pudge" and code==5 then code=6 end
  p.deals[i]={cap=row[3]>=900 and 2 or 1,gem=code and roll(p,code)}
 end
 local k=math.random(1,6)
 if p.name=="pudge" and k==5 then k=6 end
 p.scroll=roll(p,k)
end
function M.new(p)
 p.bag={} p.items={} p.bonus={0,0,0,0,0,0}
end
function M.attach(p,item,d)
 if not item or (item.IsNull and item:IsNull()) then
  if d.gem then table.insert(p.bag,d.gem) end
  return
 end
 local rec=p.items[item] or {cap=d.cap,list={}}
 p.items[item]=rec
 if d.gem then
  if #rec.list<rec.cap then table.insert(rec.list,d.gem) else table.insert(p.bag,d.gem) end
 end
end
function M.scan(p,hero)
 local slots,total,ids={},{0,0,0,0,0,0},{}
 for it,rec in pairs(p.items) do
  if it.IsNull and it:IsNull() then
   for _,gem in ipairs(rec.list) do table.insert(p.bag,gem) end
   p.items[it]=nil
  end
 end
 for i=1,6 do
  local it=hero:GetItemInSlot(i-1)
  ids[i]=it and it:entindex() or -1
  if it then
   slots[i]=it
   local rec=p.items[it]
   if not rec then rec={cap=2,list={}} p.items[it]=rec end
   if not it.IsMuted or not it:IsMuted() then
    for _,gem in ipairs(rec.list) do total[gem.kind]=total[gem.kind]+gem.rank end
   end
  end
 end
 p.bonus=total
 return slots,total,table.concat(ids,",")..":"..table.concat(total,",")
end
function M.cast(p,hero,name)
 if p.phase~="fight" then return end
 local code=({raid_reverse_hook=1,raid_finger=3,raid_frog=2,primal_beast_onslaught_release=1})[name]
 for i,n in ipairs(abilities[p.name]) do if name==n then code=i end end
 if not code or p.bonus[code+3]==0 then return end
 if name=="primal_beast_onslaught" then return end
 if name=="primal_beast_onslaught_release" then name="primal_beast_onslaught" end
 local a=hero:FindAbilityByName(name)
 if not a then return end
 local pct=math.min(60,p.bonus[code+3]*8)
 hero:SetContextThink("raid_cooldown_"..name,function()
  if a:IsNull() then return end
  local t=a:GetCooldownTimeRemaining()
  if t>0 then
   a:EndCooldown() a:StartCooldown(t*(100-pct)/100)
   print("[Raid] "..name.." cooldown "..t.." -"..pct.."%")
  end
 end,0.04)
end
function M.payload(p,data,slots)
 data.chips=#p.bag
 local lines={}
 for i,n in ipairs(p.bonus) do if n>0 then lines[#lines+1]=M.describe(p,{kind=i,rank=n}) end end
 data.effects=table.concat(lines,"  •  ")
 if p.phase~="shop" then return end
 M.offer(p)
 data.scroll=p.scroll and M.describe(p,p.scroll) or ""
 data.cost=p.scroll and p.scroll.rank*500 or 0
 for i,d in ipairs(p.deals) do
  data["affix"..i]=d.sold and "Продано" or M.describe(p,d.gem)..(d.cap==2 and "  ◇" or "")
  if d.sold then data["owned"..i]=1 end
 end
 for i,it in pairs(slots) do
  local rec=p.items[it]
  data["gear"..i]=it:GetAbilityName()
  data["cap"..i]=rec.cap
  for j=1,rec.cap do
   data["gem"..i.."_"..j]=M.describe(p,rec.list[j])
   data["lv"..i.."_"..j]=rec.list[j] and rec.list[j].rank or 0
  end
 end
 data.held=M.describe(p,p.bag[1])
end
function M.use(p,it,action)
 if action=="scroll" then
  if not p.scroll or p.gold<p.scroll.rank*500 then return "Свиток недоступен" end
  p.gold=p.gold-p.scroll.rank*500
  table.insert(p.bag,p.scroll) p.scroll=nil
  return "Свиток добавлен в запас"
 end
 if action=="cycle" and #p.bag>1 then table.insert(p.bag,table.remove(p.bag,1)) return "Выбран следующий свиток" end
 local rec=p.items[it]
 if not rec then return "Выбери предмет" end
 if action=="insert" and #p.bag>0 and #rec.list<rec.cap then
  table.insert(rec.list,table.remove(p.bag,1)) return "Примочка установлена"
 end
 local j=tonumber(action:sub(-1))
 local gem=rec.list[j]
 if not gem then return "Пустая ячейка" end
 if action=="extract"..j and p.gold>=100 then
  p.gold=p.gold-100 table.insert(p.bag,1,table.remove(rec.list,j)) return "Примочка извлечена"
 elseif action=="upgrade"..j and gem.rank<7 and p.gold>=250*gem.rank then
  p.gold=p.gold-250*gem.rank gem.rank=gem.rank+1 return "Уровень повышен"
 end
 return "Проверь золото и уровень"
end
return M

