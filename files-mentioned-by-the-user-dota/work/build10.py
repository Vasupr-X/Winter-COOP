from pathlib import Path
r=Path('work/raid10')
a=r/'game/dota_addons/raid_stage'
p=r/'content/dota_addons/raid_stage/panorama'
v=a/'scripts/vscripts'
def read(f):return Path(str(f).replace('raid10','raid09')).read_text(encoding='utf-8-sig')
def write(f,s):f.write_text(s,encoding='utf8')
def edit(f,*pairs):
 s=read(f)
 for x,y in pairs:
  assert x in s,x
  s=s.replace(x,y,1)
 write(f,s)
edit(v/'raid/stage.lua',('p.owned[c[1]]=true p.phase="fight"','p.owned[c[1]]=true p.phase="entry"'),('function S.clear(p)','''function S.enter(p,t)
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
function S.clear(p)'''),('function S.shop(p)\n if p.phase~="exit"','function S.shop(p)\n if p.phase~="corridor"'),('p.phase="shop" p.stock=nil p.fee=0 roll(p)','p.phase="shop" if not p.stock then p.fee=0 roll(p) end'),('function S.advance(p)\n if p.phase~="shop" then return false end\n p.room=p.room+1 p.phase="fight"','''function S.close(p)
 if p.phase~="shop" then return false end
 p.phase="corridor" return true
end
function S.advance(p)
 if p.phase~="corridor" then return false end
 p.stock=nil p.room=p.room+1 p.phase="entry"'''))
f=a/'scripts/npc/npc_units_custom.txt'
s=read(f)
shop=s[s.index('"npc_raid_shop"'):s.index('"npc_raid_troll"')]
def unit(n,model,size):return shop.replace('npc_raid_shop','npc_raid_'+n).replace('heroes/shopkeeper/shopkeeper',model).replace('"1.25"',size)
edit(f,('"npc_raid_troll"',unit('door','props_gameplay/temple_portal001','"0.68"')+unit('post','props_structures/obelisk001','"0.38"')+'"npc_raid_troll"'))
for f in (a/'resource').glob('*.txt'):
 edit(f,('"npc_raid_shop"', '"npc_raid_door" "Врата"\n  "npc_raid_post" "Столб"\n  "npc_raid_shop"'))
f=v/'addon_game_mode.lua'
s=read(f)
edit(f,('0.9.0','0.10.0'),('"wizard","shop"','"wizard","shop","door","post"'),('local function place()\n FindClearSpaceForUnit(hero,pos(-340,-340),true)','local function place(x,y)\n FindClearSpaceForUnit(hero,pos(x or -340,y or -340),true)'),('local revision=0','''local function passage()
 for _,side in ipairs({-1,1}) do
  for y=-720,720,180 do
   local post=object("post","",side*365,y,-1)
   post:AddNewModifier(post,nil,"modifier_unselectable",{})
  end
 end
end
local revision=0'''),('local shop=p.phase=="shop"','''data.seconds=p.seconds or 0
 data.reward=Stage.gold[p.room] or 0
 data.upcoming=Stage.rooms[p.room+1] or ""
 local shop=p.phase=="shop"'''),(s[s.index('local function enterMap'):s.index('local function trollWave')],''),(' enterMap(Stage.maps[player.room],function()','  hero:Stop()'),('  stats()\n end)\nend\nlocal function currency','  stats()\nend\nlocal function currency'),(' place()\n object("shop","Лавка • ПКМ",0,160,0)',''' local y=hero:GetAbsOrigin().y>center.y+350 and -560 or 650
 object("door","В коридор • ПКМ",0,y,4)'''),('local function use()\n if not valid(hero) then return end\n if Stage.open(player) or Stage.shop(player) then revision=revision+1 end\n stats("",true)','''local function use(id)
 if not valid(hero) then return end
 if id==4 and Stage.leave(player) then
  clearRoom()
  place(0,-690)
  passage()
  object("shop","Лавочник • ПКМ",-185,0,0)
  object("door",player.room==3 and "К огру • ПКМ" or "В следующую комнату • ПКМ",0,700,5)
 elseif id==5 then
  if player.phase=="corridor" then Stage.advance(player) end
  if not Stage.enter(player,now()) then return end
  clearRoom()
  place(0,-650)
  player.seconds=3
 elseif id==0 then
  if not Stage.open(player) and not Stage.shop(player) and player.phase~="choose" and player.phase~="shop" then return end
 else return end
 revision=revision+1
 stats("",id==0)'''),('if Stage.choose(player,i,apply) then startFight() return end','''if Stage.choose(player,i,apply) then
   resetObjects()
   object("door","Войти в Ручей • ПКМ",0,690,5)
   stats() return
  end'''),('elseif e.action=="next" and Stage.advance(player) then startFight()','elseif e.action=="close" and Stage.close(player) then stats()'),('(o.id==0 or o.id==4)','(o.id==0 or o.id==4 or o.id==5)'),(' if o and valid(o.u) and',' if o and o.id==-1 then return false end\n if o and valid(o.u) and'),('if player.phase=="fight" then\n  skillsTick','''if player.phase=="countdown" then
  if Stage.begin(player,t) then
   revision=revision+1 player.seconds=nil startFight()
  elseif math.ceil(player.start-t)~=player.seconds then
   player.seconds=math.ceil(player.start-t) stats()
  end
 elseif player.phase=="fight" then
  skillsTick'''),('  interaction(x,t)','''  if (player.phase=="corridor" or player.phase=="shop") and
     (math.abs(x.x-center.x)>360 or math.abs(x.y-center.y)>880) then
   FindClearSpaceForUnit(hero,pos(0,math.max(-690,math.min(690,x.y-center.y))),true)
   hero:Stop()
  else interaction(x,t) end'''))

edit(p/'layout/custom_game/raid.xml',('<Panel id="Shade"','''<Panel id="Brief" hittest="false" hittestchildren="false" visible="false">
   <Label id="Chapter" /><Label id="RoomName" /><Label id="Goal" /><Label id="Timer" />
  </Panel>
  <Panel id="Shade"'''))
f=p/'styles/custom_game/raid.css'
write(f,read(f)+"""
#Brief { horizontal-align:center; margin-top:100px; flow-children:down; width:640px; padding:16px;
 background-color:gradient(linear,0% 0%,100% 0%,from(#06101b00),color-stop(0.23,#06101bea),color-stop(0.77,#06101bea),to(#06101b00)); }
#Brief Label { horizontal-align:center; text-align:center; }
#Chapter { color:#7de2c7; font-weight:bold; letter-spacing:3px; font-size:16px; }
#RoomName { color:#ffe2ae; font-family:Reaver; font-size:34px; font-weight:bold; }
#Goal { font-size:21px; }
#Timer { font-size:42px; color:#ffdd85; font-weight:bold; }
""")
edit(p/'scripts/custom_game/raid.js',('exit:"Подойди к лавочнику  •  "+s.gold+" зол.",','''exit:"Пройди через врата в коридор",
            entry:"Пройди через врата в первую комнату",countdown:"Приготовься к бою",
            corridor:"Лавочник слева  •  Врата впереди",'''),('$("#Task").text = hints[s.mode] || s.objective;', '''$("#Task").text = hints[s.mode] || s.objective;
        var hall=s.mode==="corridor", done=s.mode==="exit", count=s.mode==="countdown";
        var parts=((hall ? s.upcoming : s.objective) || "").split(" • ");
        $("#Brief").visible = hall || done || count || s.mode==="entry" || s.mode==="won";
        $("#Chapter").text = done ? "КОМНАТА ПРОЙДЕНА" : hall ? "ДАЛЕЕ   /   "+(s.room+1)+" ИЗ 4" :
            s.mode==="won" ? "ЭТАП ПРОЙДЕН" : "КОМНАТА   "+s.room+" ИЗ 4";
        $("#RoomName").text = done ? "+"+s.reward+" золота" : s.mode==="won" ? "Огр побеждён" : parts[0];
        $("#Goal").text = done ? "Врата в коридор открыты" : s.mode==="won" ? "Осталось жизней  •  "+s.lives : parts[1] || "";
        $("#Timer").visible=count;
        $("#Timer").text=String(s.seconds || "");'''),('s.room===3 ? "К огру  →" : "В следующую комнату  →"','"Вернуться в коридор"'),('click($("#Close"),function () { show(false); });','click($("#Close"),function () { if(state.mode==="shop") send("close",0,state.rev); else show(false); });'),('send("next",0,state.rev)','send("close",0,state.rev)'),('После выбора начнётся бой','После выбора откроются врата'))
edit(r/'test_ui.cjs',('events.pop().action,"next"','events.pop().action,"close"'),('console.log(','''state({mode:"countdown",seconds:3,room:2,rev:6,objective:"Засада • две волны"});
assert($("#Brief").visible && $("#Timer").text==="3" && $("#Goal").text==="две волны");
state({mode:"fight",room:2,rev:7});
assert(!$("#Brief").visible && !$("#Shade").visible);
console.log('''))
edit(r/'test_stage.lua',('local total=0','''local function enter(p)
 assert(not next(GameRules.RaidEffects.enemies))
 click("door")
 assert(p.phase=="countdown" and state.seconds==3)
 for k=1,4 do frame() assert(not next(GameRules.RaidEffects.enemies)) end
 frame() if p.phase=="countdown" then frame() end
 assert(p.phase=="fight" and next(GameRules.RaidEffects.enemies))
end
local total=0'''),('assert(p.owned[c[1]]','assert(p.phase=="entry") enter(p)\n  assert(p.owned[c[1]]'),('   click("shop")','''   click("door") assert(p.phase=="corridor" and not next(GameRules.RaidEffects.enemies))
   click("shop")'''),('   press("next",0)','''   press("close",0) assert(p.phase=="corridor")
   local stock=p.stock
   click("shop") assert(p.stock==stock and p.fee==200)
   press("close",0)
   enter(p)'''),('for i=1,3 do assert(S.die(p)) end','assert(S.enter(p,0) and not S.begin(p,2) and S.begin(p,3))\nfor i=1,3 do assert(S.die(p)) end'),('p.phase="exit" S.shop(p)','p.phase="exit" assert(S.leave(p) and S.shop(p))'),('realprint("OK: 7 builds','''local skip=S.new("tiny")
skip.phase="exit"
assert(not S.advance(skip) and S.leave(skip) and S.advance(skip) and S.enter(skip,5))
assert(not S.enter(skip,6) and S.begin(skip,8))
realprint("OK: 7 builds'''))

f=v/'addon_game_mode.lua'
s=f.read_text(encoding="utf8").replace('data.seconds=p.seconds','data.direction=p.direction or "↑"\n data.seconds=p.seconds').replace(' object("door","В коридор',' player.direction=y>0 and "↑" or "↓"\n object("door","В коридор').replace(' if g.loading then return false end',' if g.loading or player.phase=="countdown" then return false end').replace('   post:AddNewModifier(post,nil,"modifier_unselectable",{})','   if post.SetHullRadius then post:SetHullRadius(64) end')
write(f,s)
f=p/'scripts/custom_game/raid.js'
write(f,f.read_text(encoding='utf8').replace('exit:"Пройди через врата в коридор"','exit:s.direction+"  Врата в коридор"').replace('entry:"Пройди через врата в первую комнату"','entry:"↑  Врата в первую комнату"'))
