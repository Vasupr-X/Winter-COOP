const fs=require("fs"),r="work/raid08/",a=r+"game/dota_addons/raid_stage/";
function edit(file,fn){
 const src=fs.readFileSync(file.replace('raid08','raid07'),'utf8').replace(/\r/g,'')
 fs.writeFileSync(file,fn(src))
}
edit(a+"scripts/npc/npc_units_custom.txt",s=>s.replace(/"npc_raid_red"[\s\S]*?"npc_raid_troll"/,'"npc_raid_troll"'))
edit(a+"scripts/vscripts/addon_game_mode.lua",s=>s.replace('0.7.2','0.8.0').replace('"red","gold","violet","gate",','')
.replace(/local function stats[\s\S]*?local function apply/,`
local icons={primal_beast_2="primal_beast_onslaught",primal_beast_3="primal_beast_pulverize",
 pudge_4="pudge_meat_hook",pudge_1="pudge_rot",lion_2="lion_finger_of_death",lion_3="lion_voodoo",tiny_1="tiny_grow"}
local revision=0
local function stats(message,open)
 local target=PlayerResource:GetPlayer(pid)
 if not target then return end
 local p=player
 local data={mode=p.phase,room=p.room,lives=p.lives,gold=p.gold,rev=revision,
  message=message or "",open=open and 1 or 0,objective=Stage.rooms[p.room],count=0}
 local shop=p.phase=="shop"
 if shop then data.nextRoom=Stage.rooms[p.room+1] end
 for i,row in ipairs(shop and Stage.stores[p.room] or p.phase=="choose" and p.choices or {}) do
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
local function apply`)
.replace(/local function enterMap[\s\S]*?local function trollWave/,`local function enterMap(name,ready)
 -- Single physical arena until separate navigable rooms are available.
 clearRoom()
 place()
 ready()
end
local function trollWave`)
.replace(/ currency\(\)\n object\("gate"[\s\S]*?local function give/,` currency()
 place()
 object("shop","Лавка • ПКМ",0,160,0)
 revision=revision+1
 stats()
end
local function give`)
.replace(/local function use\([\s\S]*?local function interaction/,`local function use()
 if not valid(hero) then return end
 if Stage.open(player) or Stage.shop(player) then revision=revision+1 end
 stats("",true)
end
local function action(source,e)
 if not started or e.PlayerID~=pid then return end
 if e.action=="sync" then stats("",true) return end
 if e.rev~=revision or not valid(hero) or GameRules:IsGamePaused() then stats() return end
 local i=e.slot
 if type(i)~="number" or i<0 or i>3 or i~=math.floor(i) then return end
 revision=revision+1
 if player.phase=="choose" and e.action=="choose" then
  if Stage.choose(player,i,apply) then startFight() return end
  stats("Улучшение не применилось. Выбери ещё раз.")
 elseif player.phase=="shop" and e.action=="buy" then
  if player.room==1 and i==1 and hero:HasItemInInventory("item_boots") then stats("Сапоги уже куплены") return end
  if Stage.buy(player,i,give) then
   currency() stats("Куплено • "..Stage.stores[player.room][i][2])
  else stats("Проверь золото и свободные ячейки") end
 elseif e.action=="next" and Stage.advance(player) then startFight()
 else stats() end
end
local function interaction`)
.replace(/local function chat[\s\S]*?local function ogre/,'local function ogre')
.replace('ListenToGameEvent("player_chat",chat,nil)','CustomGameEventManager:RegisterListener("raid_action",action)')
.replace('if t>=promptAt then stats() end','').replace('Stage.die(player)','Stage.die(player) stats()').replace('finishAt=now()+6','stats() finishAt=now()+6'))
edit(r+'test_stage.lua',s=>s.replace('local total=0',`local send,state
function PlayerResource:GetPlayer(id) return hero end
CustomGameEventManager={
 RegisterListener=function(_,name,fn) assert(name=="raid_action") send=fn end,
 Send_ServerToPlayer=function(_,target,name,data) assert(target==hero and name=="raid_state") state=data end}
local function press(action,slot)
 local e={PlayerID=0,action=action,slot=slot,rev=state.rev}
 send(1,e) send(1,e)
end
local total=0`).replace('click(i==1 and "red" or "violet")','assert(state.count==#rows and state["title"..i]==c[2]) press("choose",i)')
.replace(/   click\("gate"\)[\s\S]*?   assert\(p.room==j/,`   click("shop") assert(p.phase=="shop" and state.count==3)
   local cash=p.gold
   send(1,{PlayerID=1,action="buy",slot=1,rev=state.rev})
   assert(p.gold==cash)
   press("buy",1)
   assert(p.gold==cash-S.stores[j][1][3])
   assert(not S.buy(p,1,function() return false end))
   press("next",0)
   assert(p.room==j`).replace('#loads==6 and loads[6]==S.maps[4]','#loads==0'))
