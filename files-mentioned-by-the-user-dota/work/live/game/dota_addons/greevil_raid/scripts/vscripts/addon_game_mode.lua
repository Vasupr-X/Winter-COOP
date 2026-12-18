local Run=require("raid.run")
local Shop=require("raid.shop")
local GOOD,BAD=DOTA_TEAM_GOODGUYS,DOTA_TEAM_BADGUYS
local heroName="npc_dota_hero_primal_beast"
local ring="particles/ui_mouseactions/range_display.vpcf"
local slam="particles/units/heroes/hero_centaur/centaur_warstomp.vpcf"
local beam="particles/units/heroes/hero_wisp/wisp_tether.vpcf"
local kinds={"pack","blue","trick","leader","brute","healer"}
local run,hero,pid,center,player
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
LinkLuaModifier("modifier_raid_perk","raid/perk.lua",LUA_MODIFIER_MOTION_NONE)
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
  if valid(u) and e.kind~="leader" and e.kind~="brute" and dist(hero:GetAbsOrigin(),u:GetAbsOrigin())<230 then
   u:Kill(nil,hero)
   m:SetStackCount(m:GetStackCount()+1)
   m.shield=(m.shield or 0)+30 m.untilTime=t+10 hero:CalculateStatBonus(true)
  end
 end
end

local deck={
 {key="primal_beast_2",label="Пожирание • рывок съедает мелких врагов (+2 силы и 30 защиты на 10 с)"},
 {key="primal_beast_3",label="Сокрушение • вместо ульта 25% за атаку ударить по области на 180"},
 {key="stride",label="Широкий шаг • +55 к скорости передвижения"},
 {key="fury",label="Ярость • +65 к скорости атаки"}}
local items={"chainmail","boots-of-speed","blades-of-attack"}
local native={"item_chainmail","item_boots","item_blades_of_attack"}
local function menu()
 promptAt=now()+14
 if player.options then
  announce((run.phase=="initial" and "Выбери усиление" or "Огр побеждён! Выбери награду").." • Enter → 1, 2 или 3")
  for i,o in ipairs(player.options) do announce(i.."   "..o.label) end
 elseif run.phase=="shop" then
  announce("Лавка • "..player.gold100/100 .." золота • введи номер в чат")
  announce("1  Кольчуга 500     2  Сапоги 500     3  Клинки 450     4  К Огру")
 elseif run.phase=="creek" or run.phase=="ogre" then
  announce((run.phase=="creek" and "Убей золотого капитана" or "Убей Огра и прерывай лечение").." • жизней "..player.lives)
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
 for i=0,hero:GetAbilityCount()-1 do local a=hero:GetAbilityByIndex(i) if a then a:EndCooldown() end end
 PlayerResource:SetCameraTarget(pid,hero)
 GameRules:GetGameModeEntity():SetContextThink("raid_cam",function() PlayerResource:SetCameraTarget(pid,nil) end,0.55)
end
local function spawn(k,x)
 local u=CreateUnitByName("npc_raid_"..k,x,true,nil,nil,BAD)
 assert(u,"npc_raid_"..k)
 enemies[u]={kind=k}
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
local function startRoom()
 clean() place()
 if run.phase=="creek" then
  boss=spawn("leader",pos(450,450)) wave() nextWave=now()+RandomInt(5,7)
 else
  boss=spawn("brute",pos(390,390)) nextSlam=now()+3 healAt=now()+10
 end
 menu()
end
local function winRoom()
 local phase=run.phase
 if not run:clear(phase) then return end
 clean()
 if not valid(hero) then hero:RespawnHero(false,false) end
 deadAt=nil
 place()
 if phase=="creek" then player.gold100=100000 hero:SetGold(1000,false) end
 menu()
end
local function chat(e)
 if not started or e.playerid~=pid or finishAt then return end
 local s=(e.text or ""):match("^%s*(.-)%s*$")
 if s=="?" or s=="-help" then
  menu()
  local m=hero:FindModifierByName("modifier_raid_perk")
  if m and player.owned.primal_beast_3 then announce("Сокрушение • "..(m.procs or 0).." срабатываний за "..(m.hits or 0).." попаданий") end
  return
 end
 local i=tonumber(s:match("^%-?([1234])$"))
 if not i then return end
 if player.options then
  local o=player.options[i]
  if not o then return end
  if not ensurePerk() then
   announce("Усиление не загрузилось. Выбор сохранён, активная ульта доступна.")
   return
  end
  if not run:pick(pid,o.key) then return end
  announce("Выбрано • "..o.label)
  local m=hero:FindModifierByName("modifier_raid_perk")
  if m and o.key=="stride" then m:SetStackCount(-1) end
  if m and o.key=="fury" then m:SetStackCount(-2) end
  if o.key=="primal_beast_3" then
   local a=hero:FindAbilityByName("primal_beast_pulverize")
   if a then a:SetActivated(false) end
  end
  hero:CalculateStatBonus(true)
  if run.phase=="won" then announce("Этап пройден!") finishAt=now()+4 else startRoom() end
 elseif run.phase=="shop" then
  if i==4 then if run:leaveShop() then startRoom() end return end
  local empty=false
  for slot=0,5 do if not hero:GetItemInSlot(slot) then empty=true end end
  if not empty then announce("Освободи слот") return end
  local ok,cost=Shop.buy(run,pid,items[i])
  if not ok then announce("Не хватает золота") return end
  local item=hero:AddItemByName(native[i])
  if not item then
   player.gold100=player.gold100+cost table.remove(player.inventory)
   announce("Предмет не выдан, золото возвращено")
  else announce("Куплено • "..Shop.items[items[i]].name) end
  hero:SetGold(player.gold100/100,false) menu()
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
local function begin()
 pid=hero:GetPlayerOwnerID()
 run=Run.new()
 assert(run:join(pid,"primal_beast"))
 player=run.players[pid]
 function run:offer(phase)
  self.phase=phase player.options={}
  for _,o in ipairs(deck) do
   if not player.owned[o.key] and #player.options<3 then table.insert(player.options,o) end
  end
 end
 run:start()
 center=ground(Vector(0,0,0))
 while hero:GetLevel()<12 do
  local old=hero:GetLevel() hero:HeroLevelUp(false)
  if hero:GetLevel()==old then break end
 end
 for _,n in ipairs({"onslaught","trample","uproar","pulverize"}) do
  local a=hero:FindAbilityByName("primal_beast_"..n)
  if a then a:SetLevel(n=="pulverize" and 2 or (n=="uproar" and 2 or 4)) end
 end
 hero:SetAbilityPoints(0)
 hero:SetGold(0,true) hero:SetGold(0,false)
 GameRules.RaidEffects={player=player,enemies=enemies,valid=valid,burst=burst,report=report}
 hero:AddNewModifier(hero,nil,"modifier_raid_perk",{})
 place()
 started=true menu()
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
  return 0.2
 end
 local t=now()
 if finishAt then
  if t>=finishAt then GameRules:SetGameWinner(run.phase=="won" and GOOD or BAD) return nil end
  return 0.2
 end
 AddFOWViewer(GOOD,center,1900,0.35,false)
 if not valid(hero) then
  if not deadAt then
   deadAt=t+3
   run:death(pid)
   if run.phase=="lost" then clean() announce("Жизни закончились") finishAt=t+3 return 0.1 end
   announce("Возвращение через 3 с • жизней "..player.lives)
  elseif t>=deadAt then
   hero:RespawnHero(false,false)
   run:respawn(pid) deadAt=nil place()
  end
  return 0.1
 end
 if deadAt then run:respawn(pid) deadAt=nil place() end
 local x=hero:GetAbsOrigin()
 if dist(x,center)>1450 then FindClearSpaceForUnit(hero,pos(-340,-340),true) end
 if run.phase=="creek" or run.phase=="ogre" then
  if not valid(boss) then winRoom() return 0.1 end
  eat(t)
  if run.phase=="creek" then
   if t>=nextWave then wave() nextWave=t+RandomInt(5,7) end
  else ogre(t,x) end
  ai(t,x)
 elseif t>=promptAt then menu() end
 for i,at in pairs(marks) do if t>=at then removeFX(i) marks[i]=nil end end
 return 0.05
end
function Precache(context)
 for _,k in ipairs(kinds) do PrecacheUnitByNameSync("npc_raid_"..k,context) end
 for _,f in ipairs({ring,slam,beam,"particles/units/heroes/hero_primal_beast/primal_beast_pulverize_hit.vpcf"}) do PrecacheResource("particle",f,context) end
end
function Activate()
 LinkLuaModifier("modifier_raid_perk","raid/perk.lua",LUA_MODIFIER_MOTION_NONE)
 print("[Raid] Activate 0.6")
 local g=GameRules:GetGameModeEntity()
 GameRules:SetCustomGameTeamMaxPlayers(GOOD,1)
 GameRules:SetCustomGameTeamMaxPlayers(BAD,0)
 GameRules:SetCustomGameSetupTimeout(0)
 GameRules:SetHeroSelectionTime(0)
 GameRules:SetPreGameTime(0)
 GameRules:SetStrategyTime(0)
 GameRules:SetShowcaseTime(0)
 GameRules:SetGoldPerTick(0)
 GameRules:SetHeroRespawnEnabled(false)
 g:SetCustomGameForceHero(heroName)
 g:SetDaynightCycleDisabled(true)
 if g.SetCreepSpawningEnabled then g:SetCreepSpawningEnabled(false) end
 if g.SetAnnouncerDisabled then g:SetAnnouncerDisabled(true) end
 g:SetExecuteOrderFilter(function(_,e)
  return e.order_type~=DOTA_UNIT_ORDER_PURCHASE_ITEM and e.order_type~=DOTA_UNIT_ORDER_SELL_ITEM
 end,g)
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

