local Stage=require("raid.stage")
local GOOD,BAD=DOTA_TEAM_GOODGUYS,DOTA_TEAM_BADGUYS

local ring="particles/ui_mouseactions/range_display.vpcf"
local slam="particles/units/heroes/hero_centaur/centaur_warstomp.vpcf"
local beam="particles/units/heroes/hero_wisp/wisp_tether.vpcf"
local kinds={"pack","blue","trick","leader","brute","healer","wizard","shop","door","post","troll","priest","harpy","storm"}
local hero,pid,center,player
local enemies,marks={},{}
local boss,nextWave,nextSlam,cast,rocks,healAt
local started,deadAt,promptAt,finishAt,epoch=false,nil,0,nil,0
local function now() return GameRules:GetGameTime() end
local function valid(u) return u and not u:IsNull() and u:IsAlive() end
local function dist(x,y) return (x-y):Length2D() end
local function announce(s)
 print("[Raid] "..s)
 GameRules:SendCustomMessage("<font color='#f7c75d'>РЕЙД</font>   "..s,0,0)
end
local function ground(x) return GetGroundPosition(x,nil) end
local function pos(x,y) return ground(center+Vector(x,y,0)) end
local function removeFX(i)
 if i then ParticleManager:DestroyParticle(i,true) ParticleManager:ReleaseParticleIndex(i) end
end
local function warning(x,r,delay)
 local i=ParticleManager:CreateParticle(ring,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(i,0,x)
 ParticleManager:SetParticleControl(i,1,Vector(r,0,0))
 marks[i]=now()+delay
end
local function impact(x)
 local i=ParticleManager:CreateParticle(slam,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(i,0,x)
 ParticleManager:ReleaseParticleIndex(i)
end
local function hurt(from,to,n,stun)
 if not valid(to) or not valid(from) then return end
 ApplyDamage({victim=to,attacker=from,damage=n,damage_type=DAMAGE_TYPE_MAGICAL})
 if valid(to) and stun then to:AddNewModifier(from,nil,"modifier_stunned",{duration=stun}) end
end
local function burst(x,r,n)
 impact(x)
 local fx=ParticleManager:CreateParticle("particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf",PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,x)
 ParticleManager:ReleaseParticleIndex(fx)
 for u,info in pairs(enemies) do
  if valid(u) and dist(u:GetAbsOrigin(),x)<=r then
   hurt(hero,u,n,info.kind~="brute" and 0.35 or nil)
  end
 end
end
local function linkRaid()
 for _,n in ipairs({"perk","stone","slow","frog","edge","shell","tempo"}) do
  LinkLuaModifier("modifier_raid_"..n,"raid/modifiers.lua",LUA_MODIFIER_MOTION_NONE)
 end
end
linkRaid()
local function report(n,total)
 announce("Сокрушение ×"..n.." • 180 урона по области • попаданий "..total)
end
local function ensurePerk()
 local m=hero:FindModifierByName("modifier_raid_perk")
 if not m then m=hero:AddNewModifier(hero,nil,"modifier_raid_perk",{}) end
 return m
end

local function eat(t)
 local m=hero:FindModifierByName("modifier_raid_perk")
 if not m then return end
 if m.untilTime and t>=m.untilTime then
  m.shield=0 m.untilTime=nil m:SetStackCount(0) hero:CalculateStatBonus(true)
 end
 if not player.owned.primal_beast_2 or not valid(hero) then return end
 if not (hero:HasModifier("modifier_primal_beast_onslaught_movement") or (player.dashEnd or 0)>t) then return end
 for u,e in pairs(enemies) do
  if valid(u) and not e.captain and e.kind~="brute" and dist(hero:GetAbsOrigin(),u:GetAbsOrigin())<230 then
   u:Kill(nil,hero)
   m:SetStackCount(m:GetStackCount()+1)
   m.shield=(m.shield or 0)+30 m.untilTime=t+10 hero:CalculateStatBonus(true)
  end
 end
end

local function clean()
 for u,e in pairs(enemies) do
  removeFX(e.link)
  if valid(u) then UTIL_Remove(u) end
 end
 for i in pairs(marks) do removeFX(i) end
 enemies={} GameRules.RaidEffects.enemies=enemies marks={} boss=nil cast=nil rocks={} player.dashEnd=nil
end
local function place(x,y)
 FindClearSpaceForUnit(hero,pos(x or -340,y or -340),true)
 hero:Stop() hero:SetHealth(hero:GetMaxHealth()) hero:SetMana(hero:GetMaxMana())
 for i=0,(hero.GetAbilityCount and hero:GetAbilityCount() or 6)-1 do local a=hero:GetAbilityByIndex(i) if a then a:EndCooldown() end end
 PlayerResource:SetCameraTarget(pid,hero)
 GameRules:GetGameModeEntity():SetContextThink("raid_cam",function() PlayerResource:SetCameraTarget(pid,nil) end,0.55)
end
local function spawn(k,x)
 local u=CreateUnitByName("npc_raid_"..k,x,true,nil,nil,BAD)
 assert(u,"npc_raid_"..k)
 enemies[u]={kind=k,captain=(k=="leader" or k=="storm" or k=="priest")}
 if k=="blue" then u:SetRenderColor(80,165,255)
 elseif k=="trick" then u:SetRenderColor(245,110,190)
 elseif k=="leader" then u:SetRenderColor(255,215,70) end
 return u
end
local function wave()
 local count=0
 for u in pairs(enemies) do if valid(u) then count=count+1 end end
 if count>33 then return end
 for i=1,8 do
  local a=i*math.pi/4+epoch
  spawn(i<=5 and "pack" or i<=7 and "blue" or "trick",pos(math.cos(a)*760,math.sin(a)*760))
 end
 epoch=epoch+0.4
end
local g,objects,trail,roomMap,pending,actAt,order,openShop
local nextShock,storm,round,rotTick,lastRot
local function resetObjects()
 for _,p in pairs(objects or {}) do if valid(p.u) then UTIL_Remove(p.u) end end
 objects={} pending=nil
end
local function object(kind,label,x,y,id)
 local u=CreateUnitByName("npc_raid_"..kind,pos(x,y),true,nil,nil,GOOD)
 u:AddNewModifier(u,nil,"modifier_invulnerable",{})
 if u.SetCustomHealthLabel then u:SetCustomHealthLabel(label,255,215,95) end
 u:SetForwardVector(Vector(0,-1,0))
 objects[u:entindex()]={u=u,id=id,label=label}
 return u
end

local icons={primal_beast_2="primal_beast_onslaught",primal_beast_3="primal_beast_pulverize",
 pudge_4="pudge_meat_hook",pudge_1="pudge_rot",lion_2="lion_finger_of_death",lion_3="lion_voodoo",tiny_1="tiny_grow"}
local sites={{Stage.maps[1],0,0},{Stage.maps[2],4096,0},{Stage.maps[3],4096,4096},{Stage.maps[4],0,4096}}

local axes={Vector(1,0,0),Vector(0,1,0),Vector(-1,0,0)}
local arrows={"→","↑","←"}
local function along(i,n,offset)
 local a=sites[i] local u=axes[i]
 return ground(Vector(a[2],a[3],128)+u*n+Vector(-u.y,u.x,0)*(offset or 0))
end
local function advanceOf(i,x)
 local a=sites[i] local u=axes[i]
 return (x.x-a[2])*u.x+(x.y-a[3])*u.y
end
local function bounds()
 for _,e in ipairs(Entities:FindAllByClassname("world_bounds")) do UTIL_Remove(e) end
 SpawnEntityFromTableSynchronous("world_bounds",{min="-2304 -2304 0",max="6400 6400 0"})
end
local function connect()
 bounds()
 for i=1,3 do
  local a,b=sites[i],sites[i+1]
  a.link=a.ready and b.ready and GridNav:CanFindPath(a.ready,b.ready)
  print("[Raid] walk "..i.." "..tostring(a.link))
 end
end
local function inspect(i)
 local site=sites[i]
 local origin=ground(Vector(site[2],site[3],256))
 local function safe(p)
  return GridNav:IsTraversable(p) and not GridNav:IsBlocked(p)
 end
 local count=0
 local base=nil
 for y=-768,768,128 do
  for x=-768,768,128 do
   local p=ground(origin+Vector(x,y,0))
   if safe(p) then
    count=count+1
    if not base or dist(p,origin)<dist(base,origin) then base=p end
   end
  end
 end
 local function find(y)
  if not base then return end
  for _,dy in ipairs({0,128,-128,256,-256}) do
   for _,dx in ipairs({0,128,-128,256,-256}) do
    local p=ground(base+Vector(dx,y+dy,0))
    if safe(p) and GridNav:CanFindPath(base,p) then return p end
   end
  end
 end
 site.low=find(-640) site.high=find(640)
 site.ready=base and count>=25 and site.low and site.high and base or nil
 print("[Raid] grid "..site[1].." open="..count.." z="..origin.z.." ready="..tostring(site.ready~=nil))
end
local function preload()
 if not DOTA_SpawnMapAtPosition then return end
 local i=1
 local function load()
  i=i+1
  local index=i
  local site=sites[index]
  if not site then connect() return end
  local ok,h=pcall(DOTA_SpawnMapAtPosition,site[1],Vector(site[2],site[3],0),false,function() end,
   function()
    site.loaded=true
    GameRules:GetGameModeEntity():SetContextThink("raid_grid_"..index,function()
     inspect(index)
     load()
    end,0.3)
   end,site)
  if not ok or h==-1 then print("[Raid] load failed "..tostring(h)) end
 end
 inspect(1)
 load()
end
local function roadObject(kind,label,d,side,id)
 local p=along(player.room,d,side)
 return object(kind,label,p.x-center.x,p.y-center.y,id)
end
local function heal()
 hero:SetHealth(hero:GetMaxHealth()) hero:SetMana(hero:GetMaxMana())
 for i=0,hero:GetAbilityCount()-1 do
  local a=hero:GetAbilityByIndex(i)
  if a then a:EndCooldown() end
 end
end
local function follow(on)
 PlayerResource:SetCameraTarget(pid,on and hero or nil)
end
local revision=0
local Affix=require("raid.affixes")
local checkAt,lastSlots=0,""
local keys={"edge","shell","tempo"}
local function gear() return Affix.scan(player,hero) end
local function updateGear()
 local slots,total,sig=gear()
 if lastSlots==sig then return false end
 lastSlots=sig
 for i,key in ipairs(keys) do
  local name="modifier_raid_"..key
  local mod=hero:FindModifierByName(name)
  if total[i]>0 and not mod then mod=hero:AddNewModifier(hero,nil,name,{}) end
  if mod then mod:SetStackCount(total[i]) end
 end
 hero:CalculateStatBonus(true)
 return true
end
local function stats(message,open)
 local target=PlayerResource:GetPlayer(pid)
 if not target then return end
 local p=player
 local data={mode=p.phase,room=p.room,lives=p.lives,gold=p.gold,rev=revision,
  message=message or "",open=open and 1 or 0,objective=Stage.rooms[p.room],count=0}
 data.direction=p.direction or "↑"
 data.seconds=p.seconds or 0
 data.reward=Stage.gold[p.room] or 0
 data.upcoming=Stage.rooms[p.room+1] or ""
 local slots,total=gear()
 local shop=p.phase=="shop"
 Affix.payload(p,data,slots)
 if shop then data.fee=p.fee data.nextRoom=Stage.rooms[p.room+1] end
 for i,row in ipairs(shop and p.stock or p.phase=="choose" and p.choices or {}) do
  data.count=i
  data["title"..i]=row[2]
  data["icon"..i]=shop and "item_"..row[1] or icons[row[1]]
  if shop then
   data["price"..i]=row[3]
   data["owned"..i]=(row[1]=="boots" and hero:HasItemInInventory("item_boots")) and 1 or 0
  else data["desc"..i]=row[3] end
 end
 CustomGameEventManager:Send_ServerToPlayer(target,"raid_state",data)
end
local function apply(key)
 if key=="primal_beast_2" or key=="primal_beast_3" then
  if not ensurePerk() then return false end
  if key=="primal_beast_3" then
   local a=hero:FindAbilityByName("primal_beast_pulverize")
   if not a then return false end
   a:SetActivated(false)
  end
 elseif key=="tiny_1" then
  local m=hero:AddNewModifier(hero,nil,"modifier_raid_stone",{})
  if not m then return false end
  m:SetStackCount(5)
 elseif key=="pudge_4" or key=="lion_2" or key=="lion_3" then
  local base=key=="pudge_4" and "pudge_meat_hook" or key=="lion_2" and "lion_finger_of_death" or nil
  local name=key=="pudge_4" and "raid_reverse_hook" or key=="lion_2" and "raid_finger" or "raid_frog"
  if base and not hero:FindAbilityByName(base) then return false end
  local a=hero:FindAbilityByName(name) or hero:AddAbility(name)
  if not a then return false end
  local original=base and hero:FindAbilityByName(base)
  a:SetLevel(original and original:GetLevel() or 1)
  if original and original:GetCooldownTimeRemaining()>0 then a:StartCooldown(original:GetCooldownTimeRemaining()) end
  if base then hero:SwapAbilities(base,name,false,true)
  else
   local slot=hero:GetAbilityByIndex(3)
   if slot and slot~=a and slot:IsHidden() then hero:SwapAbilities(slot:GetAbilityName(),name,false,true) end
  end
  a:SetHidden(false) a:SetActivated(true)
 end
 hero:CalculateStatBonus(true)
 return true
end
local function clearRoom()
 resetObjects()
 for _,p in ipairs(trail or {}) do removeFX(p.fx) end
 trail={} lastRot=nil rotTick=0 storm=nil
 g.token=g.token+1
 clean()
end
local function trollWave()
 for i=1,3+round do spawn("troll",pos((i-3)*235,460)) end
 spawn("priest",pos(0,770))
 if round==2 then spawn("priest",pos(-540,650)) end
 announce("Засада • волна "..round.."/2")
end
local function startFight()
  hero:Stop()
  follow(false)
  local n=player.room
  if n==1 then boss=spawn("leader",pos(450,450)) wave() nextWave=now()+6
  elseif n==2 then round=1 trollWave()
  elseif n==3 then
   spawn("storm",pos(-500,530)) spawn("storm",pos(500,530))
   for i=-1,1 do spawn("harpy",pos(350*i,310)) end
   nextShock=now()+2
  else
   boss=spawn("brute",pos(390,390)) nextSlam=now()+3 healAt=now()+10
  end
  stats()
end
local function currency()
 hero:SetGold(0,true) hero:SetGold(player.gold,false)
end
local function completeRoom()
 if not Stage.clear(player) then return end
 local rot=hero:FindAbilityByName("pudge_rot")
 if rot and rot:GetToggleState() then rot:ToggleAbility() end
 clearRoom()
 if player.phase=="won" then
  announce("РЕЙД • этап пройден! Огр побеждён. Осталось жизней: "..player.lives)
  stats() finishAt=now()+6 return
 end
 currency()
 player.direction=arrows[player.room]
 roadObject("door","Проход к лавке  "..player.direction,1100,0,4)
 revision=revision+1
 stats()
end
local function give(name)
 local free=false
 for i=0,5 do if not hero:GetItemInSlot(i) then free=true end end
 return free and hero:AddItemByName(name)
end
local function use(id)
 if not valid(hero) then return end
 if id==4 and player.phase=="exit" then
  local i=player.room
  if not sites[i].link then announce("Нет пути до следующей комнаты") return end
  if not Stage.leave(player) then return end
  clearRoom()
  follow(true)
  heal()
  for d=1216,2944,216 do
   for _,side in ipairs({-1,1}) do
    local u=roadObject("post","",d,side*355,-1)
    if u.SetHullRadius then u:SetHullRadius(64) end
   end
  end
  roadObject("shop","Лавочник • ПКМ",2048,180,0)
  roadObject("door",arrows[i].."  "..(i==3 and "К огру" or "Войти"),3008,0,5)
  hero:MoveToPosition(along(i,2048,64))
  print("[Raid] hallway "..i)
 elseif id==5 then
  if player.phase=="corridor" then
   local i=player.room
   if advanceOf(i,hero:GetAbsOrigin())<2660 then return end
   if not Stage.advance(player) then return end
   center=sites[player.room].ready g.center=center
   print("[Raid] entered "..player.room.." on foot")
  elseif player.phase~="entry" then return end
  if not Stage.enter(player,now()) then return end
  clearRoom()
  heal()
  follow(true)
  player.seconds=3
 elseif id==0 then
  if not Stage.open(player) and not Stage.shop(player) and player.phase~="choose" and player.phase~="shop" then return end
 else return end
 revision=revision+1
 stats("",id==0)
end
local function action(source,e)
 if not started or e.PlayerID~=pid then return end
 if e.action=="sync" then stats("",true) return end
 if e.rev~=revision or not valid(hero) or GameRules:IsGamePaused() then stats() return end
 local i=e.slot
 if type(i)~="number" or i<0 or i>6 or i~=math.floor(i) then return end
 revision=revision+1
 if player.phase=="choose" and e.action=="choose" then
  if Stage.choose(player,i,apply) then
   resetObjects()
   object("door","Войти в Ручей • ПКМ",0,65,5)
   stats() return
  end
  stats("Улучшение не применилось. Выбери ещё раз.")
 elseif player.phase=="shop" and e.action=="buy" then
  if player.stock[i] and player.stock[i][1]=="boots" and hero:HasItemInInventory("item_boots") then stats("Сапоги уже куплены") return end
  local d=player.deals[i]
  if not d or d.sold then stats("Уже продано") return end
  if Stage.buy(player,i,function(name)
   local item=give(name)
   if not item then return false end
   Affix.attach(player,item,d)
   return true
  end) then
   d.sold=true updateGear()
   currency() stats("Куплено • "..player.stock[i][2])
  else stats("Проверь золото и свободные ячейки") end
 elseif player.phase=="shop" and type(e.action)=="string" and
  ({insert=true,extract1=true,extract2=true,upgrade1=true,upgrade2=true,scroll=true,cycle=true})[e.action] then
  if updateGear() then stats("Инвентарь изменился") return end
  local msg=Affix.use(player,i>=1 and hero:GetItemInSlot(i-1),e.action)
  updateGear() currency() stats(msg)
 elseif e.action=="refresh" and player.phase=="shop" then
  if Stage.refresh(player) then currency() stats("Новые товары") else stats("Недостаточно золота") end
 elseif e.action=="close" and Stage.close(player) then stats()
 else stats() end
end
local function interaction(x,t)
 if t<actAt then return end
 local nearest,range=nil,140
 for _,o in pairs(objects) do
  if valid(o.u) then
   local d=dist(x,o.u:GetAbsOrigin())
   if pending==o and d<=320 then nearest=o break end
   if not pending and d<range and not o.lock and (o.id==0 or o.id==4 or o.id==5) then nearest=o range=d end
   if d>225 then o.lock=nil end
  end
 end
 if nearest then
  pending=nil nearest.lock=true actAt=t+0.35 hero:Stop() use(nearest.id)
 end
end
local function filter(_,e)
 if e.order_type==DOTA_UNIT_ORDER_PURCHASE_ITEM or e.order_type==DOTA_UNIT_ORDER_SELL_ITEM or e.order_type==DOTA_UNIT_ORDER_BUYBACK then return false end
 if not started or e.issuer_player_id_const~=pid then return true end
 if g.loading or player.phase=="countdown" or player.phase=="shop" then return false end
 local o=objects[e.entindex_target]
 if e.order_type==DOTA_UNIT_ORDER_MOVE_TO_POSITION and e.position_x and e.position_y then
  local x=Vector(e.position_x,e.position_y,0)
  for _,point in pairs(objects) do
   if valid(point.u) and dist(point.u:GetAbsOrigin(),x)<=92 then o=point break end
  end
 end
 if o and o.id==-1 then return false end
 if o and valid(o.u) and (e.order_type==DOTA_UNIT_ORDER_MOVE_TO_TARGET or e.order_type==DOTA_UNIT_ORDER_ATTACK_TARGET or e.order_type==DOTA_UNIT_ORDER_MOVE_TO_POSITION) then
  pending=o
  local p=o.u:GetAbsOrigin()
  e.order_type=DOTA_UNIT_ORDER_MOVE_TO_POSITION e.entindex_target=0
  e.position_x=p.x e.position_y=p.y e.position_z=p.z
  return true
 end
 if e.order_type==DOTA_UNIT_ORDER_MOVE_TO_POSITION or e.order_type==DOTA_UNIT_ORDER_STOP then pending=nil end
 return true
end
local function ogre(t,x)
 local b=boss:GetAbsOrigin()
 if cast and t>=cast.at then
  local p=cast.p
  cast=nil impact(p) boss:EmitSound("n_creep_OgreBruiser.Smash.Stun")
  if dist(x,p)<=275 then hurt(boss,hero,140,1) end
  for i=1,4 do
   local a=i*math.pi/2
   local target=i==1 and x or ground(x+Vector(math.cos(a)*260,math.sin(a)*260,0))
   warning(target,135,1.35)
   table.insert(rocks,{p=target,at=t+1.35})
  end
 elseif not cast and t>=nextSlam and dist(x,b)<=480 then
  boss:Stop() boss:FaceTowards(x)
  local aim=ground(b+(x-b):Normalized()*math.min(135,dist(x,b)))
  cast={at=t+1.2,p=aim}
  nextSlam=t+6 warning(aim,275,1.2)
  boss:StartGestureWithPlaybackRate(ACT_DOTA_ATTACK,0.65)
 end
 for i=#rocks,1,-1 do
  local z=rocks[i]
  if t>=z.at then
   impact(z.p)
   if dist(x,z.p)<=135 then hurt(boss,hero,90) end
   table.remove(rocks,i)
  end
 end
 if t>=healAt then
  healAt=t+18
  local n=0
  for u,e in pairs(enemies) do if valid(u) and e.kind=="healer" then n=n+1 end end
  for i=1,math.min(4,12-n) do
   spawn("healer",pos(970*math.cos(i*1.57),970*math.sin(i*1.57)))
  end
 end
end
local ordersAt=0
local function ai(t,x)
 if t<ordersAt then return end
 ordersAt=t+0.25
 for u,e in pairs(enemies) do
  if not valid(u) then removeFX(e.link) enemies[u]=nil
  elseif e.kind=="healer" then
   local b=boss:GetAbsOrigin()
   if dist(u:GetAbsOrigin(),b)<=300 and not u:IsStunned() then
    if not e.link then
     u:Stop()
     e.link=ParticleManager:CreateParticle(beam,PATTACH_ABSORIGIN_FOLLOW,u)
     ParticleManager:SetParticleControlEnt(e.link,1,boss,PATTACH_ABSORIGIN_FOLLOW,"attach_hitloc",b,true)
    end
    boss:Heal(8.75,nil)
   else
    removeFX(e.link) e.link=nil u:MoveToPosition(b)
   end
  elseif e.kind=="brute" then
   if not cast and dist(u:GetAbsOrigin(),x)>135 then u:MoveToPosition(x) end
  elseif u:GetAttackTarget()~=hero or u:IsIdle() then u:MoveToTargetToAttack(hero) end
 end
end
local function skillsTick(t,x)
 if player.owned.primal_beast_2 then eat(t) end
 if player.owned.tiny_1 then
  local m=hero:FindModifierByName("modifier_raid_stone")
  local count=Stage.layers(hero:GetHealth(),hero:GetMaxHealth())
  if m and m:GetStackCount()~=count then m:SetStackCount(count) end
 end
 if not player.owned.pudge_1 then return end
 local a=hero:FindAbilityByName("pudge_rot")
 if a and a:GetToggleState() then
  local d=lastRot and dist(x,lastRot) or 0
  if not lastRot or d>=80 then
   local steps=math.min(8,math.max(1,math.ceil(d/80)))
   if d>620 then steps=1 end
   for i=1,steps do
    local point=steps==1 and x or lastRot+(x-lastRot)*(i/steps)
    local fx=ParticleManager:CreateParticle("particles/units/heroes/hero_pudge/pudge_rot.vpcf",PATTACH_WORLDORIGIN,nil)
    ParticleManager:SetParticleControl(fx,0,point)
    ParticleManager:SetParticleControl(fx,1,Vector(150,0,0))
    table.insert(trail,{x=point,fx=fx,expires=t+4})
   end
   lastRot=x
  end
 else lastRot=nil end
 for i=#trail,1,-1 do
  if t>=trail[i].expires or #trail>44 then removeFX(trail[i].fx) table.remove(trail,i) end
 end
 if t<rotTick then return end
 rotTick=t+0.25
 for u in pairs(enemies) do
  if valid(u) then
   for _,p in ipairs(trail) do
    if dist(u:GetAbsOrigin(),p.x)<160 then
     u:AddNewModifier(hero,a,"modifier_raid_slow",{duration=0.4})
     hurt(hero,u,25) break
    end
   end
  end
 end
end
local function roomTick(t,x)
 local n=player.room
 if n==1 or n==4 then
  if not valid(boss) then completeRoom() return end
  if n==1 then
   if t>=nextWave then wave() nextWave=t+RandomInt(5,7) end
  else ogre(t,x) end
 else
  local alive,source=0,nil
  for u,e in pairs(enemies) do
   if valid(u) then alive=alive+1 if e.captain then source=u end end
  end
  if n==2 and alive==0 then
   if round==1 then round=2 trollWave() else completeRoom() return end
  elseif n==3 then
   if not source then completeRoom() return end
   if storm and t>=storm.at then
    impact(storm.x)
    if dist(x,storm.x)<245 then hurt(source,hero,130,0.5) end
    storm=nil
   elseif t>=nextShock then
    nextShock=t+3 storm={x=x,at=t+1.25} warning(x,245,1.25)
   end
  end
 end
 ai(t,x)
end
local function begin()
 pid=hero:GetPlayerOwnerID()
 local name=hero:GetUnitName():gsub("^npc_dota_hero_","")
 if not Stage.perks[name] then
  announce("Выбери Primal Beast, Pudge, Lion или Tiny")
  return
 end
 player=Stage.new(name) Affix.new(player)
 center=ground(Vector(0,0,0))
 objects={} trail={} actAt=0 rotTick=0
 g={player=player,enemies=enemies,valid=valid,burst=burst,report=report,hero=hero,center=center,hurt=hurt,say=announce,token=0}
 GameRules.RaidEffects=g
 while hero:GetLevel()<12 do
  local old=hero:GetLevel() hero:HeroLevelUp(false)
  if hero:GetLevel()==old then break end
 end
 local book={
  primal_beast={"onslaught","trample","uproar","pulverize"},
  pudge={"meat_hook","rot","flesh_heap","dismember"},
  lion={"impale","voodoo","mana_drain","finger_of_death"},
  tiny={"avalanche","toss","tree_grab","grow"}}
 local remain=12
 for i,skill in ipairs(book[name]) do
  local a=hero:FindAbilityByName(name.."_"..skill)
  if not a and name=="pudge" and i==3 then a=hero:FindAbilityByName("pudge_meat_shield") end
  if a and not a:IsHidden() then
   local lv=math.min(a:GetMaxLevel(),name=="pudge" and i==1 and 3 or i<3 and 4 or 2)
   a:SetLevel(lv) remain=remain-lv
  end
 end
 hero:SetAbilityPoints(math.max(0,remain))
 currency() place()
 object("wizard","Shitty Wizard • ПКМ",0,160,0)
 started=true stats()
 hero:SetBaseMoveSpeed(495)
 GameRules:GetGameModeEntity():SetContextThink("qa",function()
  if not sites[1].link then return 0.3 end
  player.phase="fight" completeRoom()
  hero:MoveToPosition(along(1,1300,0))
 end,1)
end
local waitUntil,fallbackPicked
local function tick()
 if GameRules:IsGamePaused() then return 0.1 end
 local state=GameRules:State_Get()
 if state>=DOTA_GAMERULES_STATE_POST_GAME then return nil end
 if state<DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then return 0.2 end
 if not started then
  for id=0,23 do
   if PlayerResource:IsValidPlayerID(id) then
    hero=PlayerResource:GetSelectedHeroEntity(id)
    if valid(hero) then
     print("[Raid] hero "..hero:GetUnitName())
     begin() break
    elseif not hero and PlayerResource:GetPlayer(id) then
     waitUntil=waitUntil or now()+4
     if now()>=waitUntil and not fallbackPicked then
      fallbackPicked=true
      print("[Raid] no selection, creating Pudge")
      hero=CreateHeroForPlayer("npc_dota_hero_pudge",PlayerResource:GetPlayer(id))
      if hero and not hero:IsNull() then
       hero:SetControllableByPlayer(id,true)
       print("[Raid] assigned hero "..hero:GetUnitName())
       begin()
       break
      end
     end
    end
   end
  end
  return 0.25
 end
 local t=now()
 if finishAt then
  if t>=finishAt then GameRules:SetGameWinner(player.phase=="won" and GOOD or BAD) return nil end
  return 0.2
 end
 if g.loading then return 0.1 end
 AddFOWViewer(GOOD,center,3100,0.5,false)
 if not valid(hero) then
  if not deadAt then
   deadAt=t+3 Stage.die(player) stats() lastRot=nil
   if player.phase=="lost" then clearRoom() announce("Жизни закончились") finishAt=t+3 return 0.1 end
   announce("Возвращение через 3 с • жизней "..player.lives)
  elseif t>=deadAt then
   hero:RespawnHero(false,false)
   if valid(hero) then deadAt=nil place() currency() end
  end
  return 0.1
 end
 if deadAt then deadAt=nil place() currency() end
 if t>=checkAt then
  checkAt=t+0.35
  if updateGear() then revision=revision+1 stats() end
 end
 local x=hero:GetAbsOrigin()
 local phase=player.phase
 if phase=="exit" and advanceOf(player.room,x)>=1080 then use(4) return 0.05 end
 if phase=="corridor" then
  local i=player.room
  local progress=advanceOf(i,x)
  local u=axes[i]
  local lateral=(x.y-sites[i][3])*u.x-(x.x-sites[i][2])*u.y
  if progress>1850 and not player["passed"..i] then
   player["passed"..i]=true
   stats()
   hero:MoveToPosition(along(i,3100,0))
  end
  if progress>=2970 then use(5) return 0.05 end
  if progress<720 or math.abs(lateral)>420 then
   hero:MoveToPosition(along(i,math.max(1170,progress),0))
  end
 elseif phase~="shop" and dist(x,center)>1540 then
  hero:MoveToPosition(center)
 end
 if player.phase=="countdown" then
  if Stage.begin(player,t) then
   if player.room==4 then print("[Raid] WALK COMPLETE") return nil end
   completeRoom()
   hero:MoveToPosition(along(player.room,1300,0))
   return 0.1
  elseif math.ceil(player.start-t)~=player.seconds then
   player.seconds=math.ceil(player.start-t) stats()
  end
 elseif player.phase=="fight" then
  skillsTick(t,x) roomTick(t,x)
 else
  if player.phase~="corridor" then interaction(x,t) end
 end
 for i,at in pairs(marks) do if t>=at then removeFX(i) marks[i]=nil end end
 return 0.05
end
function Precache(context)
 PrecacheUnitByNameSync("npc_dota_hero_pudge",context)
 PrecacheResource("soundfile","soundevents/game_sounds_creeps.vsndevts",context)
 PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_pudge.vsndevts",context)
 for _,k in ipairs(kinds) do PrecacheUnitByNameSync("npc_raid_"..k,context) end
 PrecacheResource("model","models/props_gameplay/frog.vmdl",context)
 for _,f in ipairs({ring,slam,beam,"particles/units/heroes/hero_pudge/pudge_rot.vpcf","particles/units/heroes/hero_pudge/pudge_meathook.vpcf","particles/units/heroes/hero_lion/lion_spell_finger_of_death.vpcf","particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf"}) do PrecacheResource("particle",f,context) end
end
local function ensureStarts()
 if not Entities or not SpawnEntityFromTableSynchronous then return end
 if not Entities:FindByClassname(nil,"ent_dota_game_events") then
  local h=SpawnEntityFromTableSynchronous("ent_dota_game_events",{origin=Vector(0,0,128),targetname="raid_events"})
  print("[Raid] events "..tostring(h~=nil))
 end
 for _,side in ipairs({"goodguys","badguys"}) do
  local name="info_player_start_"..side
  local count=0
  local ref=Entities:FindByClassname(nil,name)
  while ref and count<5 do count=count+1 ref=Entities:FindByClassname(ref,name) end
  for i=count+1,5 do
   local s=side=="goodguys" and -1 or 1
   SpawnEntityFromTableSynchronous(name,{origin=Vector((i-3)*128,400*s,128),TeamNum=s<0 and 2 or 3})
  end
 end
end
function Activate()
 linkRaid()
 ensureStarts()
 print("[Raid] Activate 0.13.qa")
 local g=GameRules:GetGameModeEntity()
 GameRules:SetCustomGameTeamMaxPlayers(GOOD,1)
 GameRules:SetCustomGameTeamMaxPlayers(BAD,0)
 GameRules:SetCustomGameSetupTimeout(5)
 GameRules:SetHeroSelectionTime(60)
 GameRules:SetPreGameTime(0)
 GameRules:SetStrategyTime(0)
 GameRules:SetShowcaseTime(0)
 GameRules:SetGoldPerTick(0)
 GameRules:SetHeroRespawnEnabled(false)

 g:SetCustomGameForceHero("npc_dota_hero_pudge")
 g:SetDaynightCycleDisabled(true)
 GameRules:SetTimeOfDay(0.5)
 if g.SetFogOfWarDisabled then g:SetFogOfWarDisabled(true) end
 if g.SetUnseenFogOfWarEnabled then g:SetUnseenFogOfWarEnabled(false) end
 if g.SetCreepSpawningEnabled then g:SetCreepSpawningEnabled(false) end
 if g.SetAnnouncerDisabled then g:SetAnnouncerDisabled(true) end
 g:SetExecuteOrderFilter(filter,g)
 CustomGameEventManager:RegisterListener("raid_action",action)
 ListenToGameEvent("dota_player_used_ability",function(e)
  if player and e.PlayerID==pid then Affix.cast(player,hero,e.abilityname) end
  if player and e.PlayerID==pid and e.abilityname=="primal_beast_onslaught_release" then player.dashEnd=now()+0.55 end
 end,nil)
 ListenToGameEvent("game_rules_state_change",function()
  print("[Raid] state "..GameRules:State_Get())
  if GameRules:State_Get()==DOTA_GAMERULES_STATE_CUSTOM_GAME_SETUP then
   for id=0,23 do if PlayerResource:IsValidPlayerID(id) then PlayerResource:SetCustomTeamAssignment(id,GOOD) end end
  end
 end,nil)
 g:SetContextThink("raid_map_load",preload,1)
 g:SetContextThink("raid_stage",tick,0.1)
end


