local Stage=require("raid.stage")
local GOOD,BAD=DOTA_TEAM_GOODGUYS,DOTA_TEAM_BADGUYS

local ring="particles/ui_mouseactions/range_display.vpcf"
local slam="particles/units/heroes/hero_centaur/centaur_warstomp.vpcf"
local beam="particles/units/heroes/hero_wisp/wisp_tether.vpcf"
local kinds={"pack","blue","trick","leader","brute","healer","wizard","shop","red","gold","violet","gate","troll","priest","harpy","storm"}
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
 for _,n in ipairs({"perk","stone","slow","frog"}) do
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
local function place()
 FindClearSpaceForUnit(hero,pos(-340,-340),true)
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
local function stats()
 if not player then return end
 if player.phase=="wizard" then announce("Подойди к Shitty Wizard • ПКМ по волшебнику")
 elseif player.phase=="choose" then
  for i,c in ipairs(player.choices) do announce(i.." • "..c[2].." — "..c[3]) end
  announce("Выбери руну правой кнопкой мыши")
 elseif player.phase=="fight" then
  announce(player.room.."/4 • "..Stage.rooms[player.room].." • жизней "..player.lives)
  if player.owned.primal_beast_3 then
   local m=hero:FindModifierByName("modifier_raid_perk")
   if m then announce("Сокрушение • "..(m.procs or 0).." из "..(m.hits or 0)) end
  end
 elseif player.phase=="exit" then announce("Комната пройдена • к выходу за покупками")
 elseif player.phase=="shop" then
  announce("Лавка • "..player.gold.." золота  /  0 — торговец  /  4 — выход")
  if openShop then
   local t={}
   for i,item in ipairs(Stage.stores[player.room]) do t[i]=i.." "..item[2].." "..item[3] end
   announce(table.concat(t,"    •    "))
  end
 end
 promptAt=now()+16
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
  a:SetLevel(1)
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
local function enterMap(name,ready)
 clearRoom()
 g.loading=true
 local id=g.token
 local complete=false
 local function arrive(ok)
  if complete or id~=g.token then return end
  complete=true
  center=ground(Vector(0,0,ok and 768 or 0)) g.center=center
  g.loading=false
  print("[Raid] map "..name.." loaded="..tostring(ok))
  if not ok and name~=Stage.maps[1] then announce("Резервная арена • маршрут продолжается") end
  place()
  ready()
 end
 if roomMap then
  if UnloadSpawnGroupByHandle then pcall(UnloadSpawnGroupByHandle,roomMap)
  elseif UnloadSpawnGroup then pcall(UnloadSpawnGroup,roomMap) end
  roomMap=nil
 end
 if name==Stage.maps[1] then arrive(true) return end
 if not DOTA_SpawnMapAtPosition then arrive(false) return end
 local mode=GameRules:GetGameModeEntity()
 local function fallback()
  if not complete and g.token==id then arrive(false) end
 end
 mode:SetContextThink("raid_map_timeout",fallback,12)
 mode:SetContextThink("raid_map_load",function()
  if g.token~=id then return end
  local ok,handle=pcall(DOTA_SpawnMapAtPosition,name,Vector(0,0,512),false,
   function() end,function(_,h)
    if g.token==id and not complete then roomMap=h or roomMap arrive(true) end
   end,g)
  if ok and handle and handle~=-1 then roomMap=handle
  elseif not ok then print("[Raid] map "..tostring(handle)) fallback() end
 end,0.35)
end
local function trollWave()
 for i=1,3+round do spawn("troll",pos((i-3)*235,460)) end
 spawn("priest",pos(0,770))
 if round==2 then spawn("priest",pos(-540,650)) end
 announce("Засада • волна "..round.."/2")
end
local function startFight()
 enterMap(Stage.maps[player.room],function()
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
 end)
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
  finishAt=now()+6 return
 end
 currency()
 object("gate","К лавке  →",0,510,4)
 announce("+"..Stage.gold[player.room].." золота • выход открыт")
 stats()
end
local function gallery()
 enterMap(Stage.corridor,function()
  object("shop","Лавка • ПКМ",-485,32,0)
  object("gate",player.room==3 and "К Огру →" or "Дальше →",650,460,4)
  FindClearSpaceForUnit(hero,pos(-995,0),true)
  openShop=false currency()
  announce("Передышка • подойди к лавочнику или пройди к выходу")
 end)
end
local function give(name)
 local free=false
 for i=0,5 do if not hero:GetItemInSlot(i) then free=true end end
 return free and hero:AddItemByName(name)~=nil
end
local function use(i)
 if g.loading or not valid(hero) then return end
 if player.phase=="wizard" and i==0 and Stage.open(player) then
  resetObjects()
  FindClearSpaceForUnit(hero,pos(0,-510),true)
  object("wizard","Shitty Wizard",0,470,0)
  for n,o in ipairs(player.choices) do
   object(n==1 and "red" or "violet",o[2],(#player.choices==1 and 0 or n*610-915),20,n)
  end
  stats()
 elseif player.phase=="choose" then
  if i==0 then stats() return end
  if Stage.choose(player,i,apply) then
   announce("Выбрано • "..player.choices[i][2]) startFight()
  else announce("Не удалось применить улучшение. Выбор остался доступен.") end
 elseif player.phase=="exit" and i==4 and Stage.shop(player) then gallery()
 elseif player.phase=="shop" then
  if i==4 and Stage.advance(player) then startFight()
  elseif i==0 then
   if not openShop then
    openShop=true
    for j,item in ipairs(Stage.stores[player.room]) do
     object(({"red","gold","violet"})[j],item[2].." • "..item[3],(j-2)*310,175+65*j,j)
    end
   end
   stats()
  elseif openShop then
   if player.room==1 and i==1 and hero:HasItemInInventory("item_boots") then announce("Сапоги уже куплены") return end
   if Stage.buy(player,i,give) then
    currency() announce("Куплено • "..Stage.stores[player.room][i][2].." • осталось "..player.gold)
   else announce("Проверь золото и свободные ячейки") end
  end
 end
end
local function interaction(x,t)
 if t<actAt then return end
 local nearest,range=nil,140
 for _,o in pairs(objects) do
  if valid(o.u) then
   local d=dist(x,o.u:GetAbsOrigin())
   if pending==o and d<=320 then nearest=o break end
   if not pending and d<range and not o.lock and (o.id==0 or o.id==4) then nearest=o range=d end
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
 if g.loading then return false end
 local o=objects[e.entindex_target]
 if e.order_type==DOTA_UNIT_ORDER_MOVE_TO_POSITION and e.position_x and e.position_y then
  local x=Vector(e.position_x,e.position_y,0)
  for _,point in pairs(objects) do
   if valid(point.u) and dist(point.u:GetAbsOrigin(),x)<=92 then o=point break end
  end
 end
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
local function chat(e)
 if not started or e.playerid~=pid or finishAt or g.loading then return end
 local s=e.text or ""
 if s=="?" then stats() return end
 local n=tonumber(s:match("^%-?([0-4])$"))
 if not n then return end
 for _,o in pairs(objects) do
  if o.id==n and valid(o.u) then
   if player.phase=="shop" or player.phase=="exit" or player.phase=="choose" then
    pending=nil hero:Stop() use(n) return
   end
   pending=o hero:MoveToPosition(o.u:GetAbsOrigin()) return
  end
 end
end
local function ogre(t,x)
 local b=boss:GetAbsOrigin()
 if cast and t>=cast.at then
  local p=cast.p
  cast=nil impact(p)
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
 player=Stage.new(name)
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
   local lv=math.min(a:GetMaxLevel(),i<3 and 4 or 2)
   a:SetLevel(lv) remain=remain-lv
  end
 end
 hero:SetAbilityPoints(math.max(0,remain))
 currency() place()
 object("wizard","Shitty Wizard • ПКМ",0,160,0)
 started=true stats()
end
local function tick()
 if GameRules:IsGamePaused() then return 0.1 end
 local state=GameRules:State_Get()
 if state>=DOTA_GAMERULES_STATE_POST_GAME then return nil end
 if state<DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then return 0.2 end
 if not started then
  for id=0,23 do
   if PlayerResource:IsValidPlayerID(id) then
    hero=PlayerResource:GetSelectedHeroEntity(id)
    if valid(hero) then begin() break end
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
 AddFOWViewer(GOOD,center,1900,0.35,false)
 if not valid(hero) then
  if not deadAt then
   deadAt=t+3 Stage.die(player) lastRot=nil
   if player.phase=="lost" then clearRoom() announce("Жизни закончились") finishAt=t+3 return 0.1 end
   announce("Возвращение через 3 с • жизней "..player.lives)
  elseif t>=deadAt then
   hero:RespawnHero(false,false)
   if valid(hero) then deadAt=nil place() currency() end
  end
  return 0.1
 end
 if deadAt then deadAt=nil place() currency() end
 local x=hero:GetAbsOrigin()
 if dist(x,center)>1460 then FindClearSpaceForUnit(hero,pos(-340,-340),true) end
 if player.phase=="fight" then
  skillsTick(t,x) roomTick(t,x)
 else
  interaction(x,t)
  if t>=promptAt then stats() end
 end
 for i,at in pairs(marks) do if t>=at then removeFX(i) marks[i]=nil end end
 return 0.05
end
function Precache(context)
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
 print("[Raid] Activate 0.7.2")
 local g=GameRules:GetGameModeEntity()
 GameRules:SetCustomGameTeamMaxPlayers(GOOD,1)
 GameRules:SetCustomGameTeamMaxPlayers(BAD,0)
 GameRules:SetCustomGameSetupTimeout(0)
 GameRules:SetHeroSelectionTime(60)
 GameRules:SetPreGameTime(0)
 GameRules:SetStrategyTime(0)
 GameRules:SetShowcaseTime(0)
 GameRules:SetGoldPerTick(0)
 GameRules:SetHeroRespawnEnabled(false)

 g:SetDaynightCycleDisabled(true)
 if g.SetCreepSpawningEnabled then g:SetCreepSpawningEnabled(false) end
 if g.SetAnnouncerDisabled then g:SetAnnouncerDisabled(true) end
 g:SetExecuteOrderFilter(filter,g)
 ListenToGameEvent("player_chat",chat,nil)
 ListenToGameEvent("dota_player_used_ability",function(e)
  if player and e.PlayerID==pid and e.abilityname=="primal_beast_onslaught_release" then player.dashEnd=now()+0.55 end
 end,nil)
 ListenToGameEvent("game_rules_state_change",function()
  print("[Raid] state "..GameRules:State_Get())
  if GameRules:State_Get()==DOTA_GAMERULES_STATE_CUSTOM_GAME_SETUP then
   for id=0,23 do if PlayerResource:IsValidPlayerID(id) then PlayerResource:SetCustomTeamAssignment(id,GOOD) end end
  end
 end,nil)
 g:SetContextThink("raid_stage",tick,0.1)
end

