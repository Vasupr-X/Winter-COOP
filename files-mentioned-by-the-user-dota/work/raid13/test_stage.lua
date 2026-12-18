-- Simulated engine callbacks for all seven routes. No game files required.
local dir="game/dota_addons/raid_stage/scripts/vscripts/"
package.path=dir.."?.lua;"..package.path
local S=require("raid.stage")
local realprint=print
local function nop() end
local function api(t) return setmetatable(t or {},{__index=function() return nop end}) end
print=nop
DOTA_TEAM_GOODGUYS=2 DOTA_TEAM_BADGUYS=3
DOTA_GAMERULES_STATE_GAME_IN_PROGRESS=10 DOTA_GAMERULES_STATE_POST_GAME=12
DOTA_UNIT_ORDER_MOVE_TO_TARGET=1 DOTA_UNIT_ORDER_MOVE_TO_POSITION=2
local V={}
V.__index=V
function Vector(x,y,z) return setmetatable({x=x,y=y,z=z},V) end
function V.__add(a,b) return Vector(a.x+b.x,a.y+b.y,a.z+b.z) end
function V.__sub(a,b) return Vector(a.x-b.x,a.y-b.y,a.z-b.z) end
function V.__mul(a,b) return Vector(a.x*b,a.y*b,a.z*b) end
function V:Length2D() return math.sqrt(self.x^2+self.y^2) end
function V:Normalized() return self*(1/math.max(1,self:Length2D())) end
function GetGroundPosition(x) return x end
function FindClearSpaceForUnit(u,x) u.pos=x end
function RandomInt(a,b) return a end
function UTIL_Remove(u) u.alive=false end
local created={}
Entities={FindAllByClassname=function() return {} end,FindByClassname=function() return nil end}
function SpawnEntityFromTableSynchronous(name,kv)
 created[name]=(created[name] or 0)+1
 return {}
end
function class(c) return c end
function IsServer() return true end
ApplyDamage=nop LinkLuaModifier=nop AddFOWViewer=nop
ParticleManager=api({CreateParticle=function() return 55 end})
dofile(dir.."raid/modifiers.lua")
dofile(dir.."raid/skills.lua")
local units,hero,clock,mode,cb,chat,filter,loads
local function unit(name,p)
 local u=api({alive=true,pos=p,hp=1000,name=name,mods={},idx=#units+1})
 units[u.idx]=u
 function u:IsNull() return false end
 function u:IsAlive() return self.alive end
 function u:entindex() return self.idx end
 function u:GetUnitName() return name end
 function u:GetAbsOrigin() return self.pos end
 function u:GetPlayerOwnerID() return 0 end
 function u:GetLevel() return 12 end
 function u:GetHealth() return self.hp end
 function u:GetMaxHealth() return 1000 end
 function u:GetAbilityCount() return 0 end
 function u:FindAbilityByName(n) return api({GetMaxLevel=function() return 4 end,GetLevel=function() return 3 end,GetCooldownTimeRemaining=function() return 0 end}) end
 function u:FindModifierByName(n) return self.mods[n] end
 function u:AddNewModifier(a,b,n)
  self.mods[n]=({SetStackCount=function(m,i) m.stack=i end,GetStackCount=function(m) return rawget(m,'stack') or 0 end})
  return self.mods[n]
 end
 local bag={}
 function u:GetItemInSlot(i) return bag[i] end
 function u:AddItemByName(n)
  local i=0 while bag[i] do i=i+1 end
  bag[i]={entindex=function() return i+11 end,GetAbilityName=function() return n end}
  return bag[i]
 end
 function u:swap() bag[0],bag[6]=bag[6],bag[0] end
 function u:MoveToPosition(q) self.order=q end
 function u:Kill() self.alive=false end
 function u:RespawnHero() self.alive=true end
 return u
end
CreateUnitByName=unit
function ListenToGameEvent(n,f) if n=="player_chat" then chat=f end end
GridNav={IsTraversable=function() return true end,IsBlocked=function() return false end,CanFindPath=function() return true end}
function DOTA_SpawnMapAtPosition(name,p,flag,a,b,c)
 loads[#loads+1]=name b(c,#loads) return #loads
end
UnloadSpawnGroupByHandle=nop
mode=api({SetExecuteOrderFilter=function(_,f) filter=f end,SetContextThink=function(_,n,f)
 if n=="raid_stage" then cb=f elseif n=="raid_map_load" or n:match("^raid_grid_") then f() end end})
GameRules=api({GetGameModeEntity=function() return mode end,State_Get=function() return 10 end,GetGameTime=function() return clock end})
PlayerResource=api({IsValidPlayerID=function(_,i) return i==0 end,GetSelectedHeroEntity=function() return hero end})
local function frame()
 clock=clock+0.6
 cb()
end
local function click(name)
 for _,u in ipairs(units) do
  if u.alive and u.name=="npc_raid_"..name then
   local e={entindex_target=u.idx,order_type=1,issuer_player_id_const=0}
   assert(filter(nil,e) and e.order_type==2)
   hero.pos=u.pos frame()
   if name=="door" then assert((hero.pos-u.pos):Length2D()<1,"unexpected teleport") end
   return
  end
 end
 error("missing "..name)
end
local function clear()
 for u in pairs(GameRules.RaidEffects.enemies) do u.alive=false end
 frame()
end
local send,state
function PlayerResource:GetPlayer(id) return hero end
CustomGameEventManager={
 RegisterListener=function(_,name,fn) assert(name=="raid_action") send=fn end,
 Send_ServerToPlayer=function(_,target,name,data) assert(target==hero and name=="raid_state") state=data end}
local function press(action,slot)
 local e={PlayerID=0,action=action,slot=slot,rev=state.rev}
 send(1,e) send(1,e)
end
local function enter(p)
 assert(not next(GameRules.RaidEffects.enemies))
 click("door")
 assert(p.phase=="countdown" and state.seconds==3)
 for k=1,4 do frame() assert(not next(GameRules.RaidEffects.enemies)) end
 frame() if p.phase=="countdown" then frame() end
 assert(p.phase=="fight" and next(GameRules.RaidEffects.enemies))
end
local total=0
for name,rows in pairs(S.perks) do
 for i,c in ipairs(rows) do
  units={} loads={} clock=0 hero=unit("npc_dota_hero_"..name,Vector(0,0,0))
  dofile(dir.."addon_game_mode.lua") Activate() frame()
  local p=GameRules.RaidEffects.player
  assert(p.phase=="wizard")
  click("wizard") assert(p.phase=="choose")
  assert(state.count==#rows and state["title"..i]==c[2]) press("choose",i)
  assert(p.phase=="entry") enter(p)
  assert(p.owned[c[1]] and p.room==1 and p.phase=="fight")
  assert(not S.choose(p,i,function() return true end))
  for j=1,3 do
   frame() clear()
   if j==2 then assert(p.phase=="fight") clear() end
   assert(p.phase=="exit")
   click("door") assert(p.phase=="corridor" and not next(GameRules.RaidEffects.enemies))
   click("shop") assert(p.phase=="shop" and state.count==6)
   local cash=p.gold
   send(1,{PlayerID=1,action="buy",slot=1,rev=state.rev})
   assert(p.gold==cash)
   press("buy",1)
   assert(p.gold==cash-S.stores[j][1][3])
   assert(not S.buy(p,1,function() return false end))
   assert(state.chips==0 and state.lv1_1>0 and p.bonus[4]>0)
   local total=p.bonus[4]
   hero:swap() frame() assert(p.bonus[4]<total)
   hero:swap() frame() assert(p.bonus[4]==total)
   press("extract1",1) assert(state.chips==1 and state.lv1_1==0)
   press("insert",1) assert(state.chips==0 and p.bonus[4]==total)
   if j==1 then press("upgrade1",1) assert(state.lv1_1==2) end
   local prev=p.stock
   local before=p.gold
   press("refresh",0)
   assert(p.fee==100 and p.gold==before and #p.stock==6)
   for _,x in ipairs(prev) do for _,y in ipairs(p.stock) do assert(x[1]~=y[1]) end end
   press("refresh",0)
   assert(p.gold==before-100)
   press("close",0) assert(p.phase=="corridor")
   local stock=p.stock
   click("shop") assert(p.stock==stock and p.fee==200)
   press("close",0)
   enter(p)
   assert(p.room==j+1 and p.phase=="fight")
  end
  assert(#loads==3 and loads[1]==S.maps[2] and hero.pos.y>3000)
  for k=1,22 do frame() end
  clear() assert(p.phase=="won")
  total=total+1
 end
end
assert(total==7 and created.ent_dota_game_events==7 and created.info_player_start_goodguys==35 and created.info_player_start_badguys==35)
local p=S.new("tiny")
assert(S.open(p) and not S.choose(p,2,function() return true end))
assert(S.choose(p,1,function() return true end))
assert(S.enter(p,0) and not S.begin(p,2) and S.begin(p,3))
for i=1,3 do assert(S.die(p)) end
assert(p.phase=="lost" and not S.clear(p))
for i=1,5 do assert(S.layers(i*20,100)==i) end
assert(S.layers(81,100)==5 and S.layers(79,100)==4)
p=S.new("lion") p.phase="exit" assert(S.leave(p) and S.shop(p)) p.gold=499
assert(not S.buy(p,1,function() error("unpaid item") end) and p.gold==499)
local skip=S.new("tiny")
skip.phase="exit"
assert(not S.advance(skip) and S.leave(skip) and S.advance(skip) and S.enter(skip,5))
assert(not S.enter(skip,6) and S.begin(skip,8))
realprint("OK: 7 builds, 21 shops, 28 combats, failed purchases, Tiny layers, defeat")
-- Focused checks of combat abilities with a deterministic clock.
local h=unit("test",Vector(0,0,0))
local target=unit("target",Vector(450,0,0))
local hits,heals,areas=0,0,0
GridNav={IsTraversable=function() return true end,IsBlocked=function() return false end}
DoUniqueString=function(x) return x end
function h:Heal(n) heals=heals+n end
function h:SetAbsOrigin(p) self.pos=p end
function target:SetAbsOrigin(p) self.pos=p end
local function run(self,tag,fn)
 for j=1,120 do clock=clock+0.03 if not fn() then return end end
 error("motion timer did not end")
end
h.SetContextThink=run target.SetContextThink=run
local fx={hero=h,player={phase="fight",owned={primal_beast_3=true}},token=4,center=Vector(0,0,0),
 enemies={[target]={kind="priest",captain=true}},valid=function(u) return u.alive end,
 say=nop,report=nop,burst=function(x,r,n) assert(r==330 and n==180) areas=areas+1 end,
 hurt=function(a,b,d) hits=hits+d end}
GameRules.RaidEffects=fx
local function cast(a)
 a.OnSpellStart({GetLevel=function() return a==raid_reverse_hook and 4 or 2 end,GetCaster=function() return h end,GetCursorPosition=function() return Vector(800,0,0) end})
end
local function extra(x,y,kind)
 local u=unit("probe",Vector(x,y,0))
 u.SetContextThink=run u.SetAbsOrigin=target.SetAbsOrigin
 fx.enemies[u]={kind=kind or "pack"}
 return u
end
local front=extra(540,115)
local rear=extra(340,125)
local side=extra(370,-155)
local far=extra(800,0)
local ogre=extra(531,104,"brute")
local sounds={}
function h:EmitSound(key) sounds[#sounds+1]=key end
cast(raid_reverse_hook)
assert(front.pos.x==1040 and rear.pos.x==340 and side.pos.x==370 and far.pos.x==800 and ogre.pos.x==531)
assert(#sounds==3 and sounds[3]=="n_creep_OgreBruiser.Smash.Stun")
fx.enemies={[target]={kind="priest",captain=true}}
realprint("OK: cone, side, rear, range, boss, audio calls and item socket/backpack")
assert(hits==380 and h.pos.x==355 and target.pos.x==950)
h.pos=Vector(0,0,0) target.pos=Vector(450,0,0)
cast(raid_frog)
assert(heals==180 and h.pos.x==800)
h.pos=Vector(0,0,0)
fx.hurt=function(a,b,d) hits=hits+d b.alive=false end
cast(raid_finger)
assert(hits==1105 and fx.player.charges==1 and h.pos.x==-330)
target.alive=true
local m=modifier_raid_perk
function m:GetParent() return h end
local roll=0
function RandomInt() roll=roll+1 return roll end
for i=1,100 do
 local e={attacker=h,target=target,record=i}
 m:OnAttackLanded(e) m:OnAttackLanded(e)
end
assert(areas==25 and m.hits==100)
realprint("OK: hook, knockback, jump, heal, cone, captain credit, 100 attack records")
for _,row in ipairs({{modifier_raid_edge,"GetModifierPreAttack_BonusDamage",20},{modifier_raid_shell,"GetModifierPhysicalArmorBonus",4},{modifier_raid_tempo,"GetModifierAttackSpeedBonus_Constant",30}}) do
 for n=0,3 do assert(row[1][row[2]]({GetStackCount=function() return n end})==n*row[3]) end
end
realprint("OK: 12 modifier values")
local A=require("raid.affixes")
local runner={phase="fight",name="pudge",room=1}
A.new(runner)
local dummy={remaining=10,IsNull=function() return false end,GetCooldownTimeRemaining=function(self) return self.remaining end,EndCooldown=function(self) self.remaining=0 end,StartCooldown=function(self,t) self.remaining=t end}
local caster={FindAbilityByName=function() return dummy end,SetContextThink=function(_,_,cb) cb() end}
runner.bonus[4]=2
A.cast(runner,caster,"raid_reverse_hook")
assert(math.abs(dummy.remaining-8.4)<0.001)
runner.phase="shop" runner.stock=S.stores[1] runner.gold=500
A.offer(runner)
A.use(runner,nil,"scroll")
assert(runner.gold==0 and #runner.bag==1)
local live=true
local item={IsNull=function() return not live end,entindex=function() return 55 end}
A.attach(runner,item,{cap=2,gem={kind=1,rank=1}})
A.use(runner,item,"insert")
assert(#runner.items[item].list==2)
live=false
A.scan(runner,{GetItemInSlot=function() return nil end})
assert(#runner.bag==2 and not runner.items[item])
realprint("OK: cooldown, scroll purchase, 2 sockets, recovery after combine")
