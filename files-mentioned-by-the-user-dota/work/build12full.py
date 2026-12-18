from pathlib import Path
r=Path('work/raid12')
a=r/'game/dota_addons/raid_stage'
p=r/'content/dota_addons/raid_stage/panorama'
v=a/'scripts/vscripts'
def read(f):return Path(str(f).replace('raid12','raid11')).read_text(encoding='utf-8-sig')
def write(f,s):f.write_text(s,encoding='utf8')
def edit(f,*pairs):
 s=read(f)
 for x,y in pairs:
  assert x in s,x
  s=s.replace(x,y,1)
 write(f,s)

f=v/'addon_game_mode.lua'
s=read(f)
edit(f,('0.11.0','0.12.0'),(s[s.index('local function passage()'):s.index('local revision=0')],'''local sites={{Stage.maps[1],0,0},{Stage.maps[2],4608,0},{Stage.maps[3],4608,4608},
 {Stage.maps[4],0,4608},{Stage.corridor,-4608,0}}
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
  if not site then return end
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
local function travel(index)
 local site=sites[index]
 if not site.ready and site.loaded then inspect(index) end
 if not site.ready then
  announce("Переход пока недоступен. Подойди к вратам повторно.")
  return false
 end
 local old=hero:GetAbsOrigin()
 FindClearSpaceForUnit(hero,site.low,true)
 local landed=hero:GetAbsOrigin()
 if dist(landed,site.low)>220 or math.abs(landed.z-site.low.z)>128 or not GridNav:CanFindPath(landed,site.ready) then
  FindClearSpaceForUnit(hero,old,true)
  announce("Проход перекрыт. Герой возвращён ко входу.")
  return false
 end
 center=site.ready g.center=center
 print("[Raid] arrived "..site[1].." "..landed.x.." "..landed.y.." "..landed.z)
 return true
end
'''),(' if id==4 and Stage.leave(player) then',' if id==4 and player.phase=="exit" and travel(5) and Stage.leave(player) then'),('  place(0,-690)\n  passage()','  place(sites[5].low.x-center.x,sites[5].low.y-center.y)'),('",0,700,5)','",sites[5].high.x-center.x,sites[5].high.y-center.y,5)'),(' elseif id==5 then',''' elseif id==5 then
  if player.phase~="corridor" and player.phase~="entry" then return end
  local dest=player.room+(player.phase=="corridor" and 1 or 0)
  if not travel(dest) then return end'''),('  place(0,-650)','  place(sites[dest].low.x-center.x,sites[dest].low.y-center.y)'),(' g:SetContextThink("raid_stage",tick',' g:SetContextThink("raid_map_load",preload,1)\n g:SetContextThink("raid_stage",tick'),(' local y=hero:GetAbsOrigin().y>center.y+350 and -560 or 650',' local gate=sites[player.room].high\n local y=gate.y-center.y'),('коридор • ПКМ",0,y,4','коридор • ПКМ",gate.x-center.x,y,4'),('math.abs(x.x-center.x)>360 or math.abs(x.y-center.y)>880','math.abs(x.x-center.x)>1250 or math.abs(x.y-center.y)>1250'))
edit(r/'test_stage.lua',('function DOTA_SpawnMapAtPosition','GridNav={IsTraversable=function() return true end,IsBlocked=function() return false end,CanFindPath=function() return true end}\nfunction DOTA_SpawnMapAtPosition'),('elseif n=="raid_map_load"','elseif n=="raid_map_load" or n:match("^raid_grid_")'),('assert(#loads==0)','assert(#loads==4 and loads[1]==S.maps[2] and hero.pos.y>3000)'))

def change(f,start,end,new):
 s=f.read_text(encoding="utf8")
 i=s.index(start)
 write(f,s[:i]+new+s[s.index(end,i):])
f=v/'addon_game_mode.lua'
change(f,'local gems,checkAt','local function updateGear()', '''local Affix=require("raid.affixes")
local checkAt,lastSlots=0,""
local keys={"edge","shell","tempo"}
local function gear() return Affix.scan(player,hero) end
''')
change(f,' data.chips=p.chips',' if shop then data.fee',''' local shop=p.phase=="shop"
 Affix.payload(p,data,slots)
''')
change(f,' if player.phase=="exit" then player.chips',' local rot=', '')
change(f,'  if Stage.buy(player,i,give)',' elseif e.action=="refresh"', '''  local d=player.deals[i]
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
''')
s=f.read_text(encoding='utf8').replace('return free and hero:AddItemByName(name)~=nil','return free and hero:AddItemByName(name)').replace('player=Stage.new(name)','player=Stage.new(name) Affix.new(player)').replace('if player and e.PlayerID==pid and e.abilityname','if player and e.PlayerID==pid then Affix.cast(player,hero,e.abilityname) end\n  if player and e.PlayerID==pid and e.abilityname').replace('0.12.0','0.12.1')
write(f,s)
change(r/'test_stage.lua','   assert(state.chips==1)','   local prev=', '''   assert(state.chips==0 and state.lv1_1>0 and p.bonus[4]>0)
   local total=p.bonus[4]
   hero:swap() frame() assert(p.bonus[4]==total-state.lv1_1 or p.bonus[4]<total)
   hero:swap() frame() assert(p.bonus[4]==total)
   press("extract1",1) assert(state.chips==1 and state.lv1_1==0)
   press("insert",1) assert(state.chips==0 and p.bonus[4]==total)
   if j==1 then press("upgrade1",1) assert(state.lv1_1==2) end
'''.replace("p.bonus[4]==total-state.lv1_1 or ",""))

f=p/'scripts/custom_game/raid.js'
write(f,read(f))
change(f,'        label(c,"Desc",rank','    function show(on)', '''        for(var j=1;j<=s["cap"+i];j++){
            var key=i+"_"+j,lv=s["lv"+key];
            label(c,"SocketName",s["gem"+key]);
            var row=make(c,"Panel","ToolRow");
            function tool(title,action,ok){
                var b=make(row,"Button","Tool");
                label(b,"Action",title); b.enabled=!!ok;
                click(b,function(){send(action,i,s.rev);});
            }
            if(lv){
                tool("Снять 100","extract"+j,s.gold>=100);
                tool(lv===7?"Макс.":"↑ "+(250*lv),"upgrade"+j,lv<7 && s.gold>=250*lv);
            } else tool("Вставить","insert",s.chips>0);
        }
    }
''')
change(f,'        $("#Bonuses").text','        $("#Progress")','''        $("#Bonuses").text=s.effects || "";
        $("#Scroll").visible=shop && !sockets;
        $("#Scroll").enabled=!!s.scroll && s.gold>=s.cost;
        $("#ScrollText").text=s.scroll ? "Свиток   "+s.scroll+"   •   "+s.cost+" зол." : "Свиток продан";
        $("#Held").visible=shop && sockets;
        $("#Held").enabled=s.chips>1;
        $("#HeldText").text=s.chips ? "Выбран   "+s.held+(s.chips>1?"   → следующий":"") : "Купи свиток или извлеки примочку";
''')
s=f.read_text(encoding="utf8").replace('shop ? descriptions[icon]','shop ? descriptions[icon]+"\\n"+(s["affix"+i] || "")').replace('Выбери бонус под предметом. Повторный выбор повышает уровень.','Вставь выбранный свиток в пустую ячейку или улучши установленную примочку.').replace('+1 примочка  •  Врата','Врата').replace('При сборке другого предмета бонус теряется.','При сборке предмета примочки компонентов возвращаются в запас.').replace('    click($("#Next")','''    click($("#Scroll"),function(){send("scroll",0,state.rev);});
    click($("#Held"),function(){send("cycle",0,state.rev);});
    click($("#Next")''').replace('Купи предмет в лавке или перенеси его из рюкзака','Купи предмет в лавке')
write(f,s)
edit(p/'layout/custom_game/raid.xml',('<Label id="Notice"','<Button id="Scroll"><Label id="ScrollText" /></Button><Button id="Held"><Label id="HeldText" /></Button>\n     <Label id="Notice"'))
f=p/'styles/custom_game/raid.css'
write(f,read(f)+"""
#Scroll, #Held { horizontal-align:center; width:560px; background-color:#48376b; border-color:#a98dd4; }
#Held:disabled { brightness:1; saturation:1; }
.ToolRow { flow-children:right; horizontal-align:center; }
.Tool { width:114px; height:30px; margin:0px 3px; }
.Tool Label { font-size:16px; }
.SocketName { margin-top:5px; font-size:17px; color:#e4c4ff; }
.Offer .Desc { font-size:17px; }
.Offer .Name { font-size:19px; }
.Equipment .Name { font-size:17px; }
""")
edit(r/'test_ui.cjs',('kind1:0,rank1:0','cap1:1,lv1_1:0,gem1_1:"empty"'),('children[3].onactivate()','children[3].children[0].onactivate()'),('action,"edge"','action,"insert"'))
f=v/'addon_game_mode.lua'
s=f.read_text(encoding="utf8").replace('local function tick()', 'local waitUntil,fallbackPicked\nlocal function tick()').replace('    if valid(hero) then begin() break end','''    if valid(hero) then
     print("[Raid] hero "..hero:GetUnitName())
     begin() break
    elseif not hero and PlayerResource:GetPlayer(id) then
     waitUntil=waitUntil or now()+4
     if now()>=waitUntil and not fallbackPicked then
      fallbackPicked=true
      print("[Raid] no selection, creating Pudge")
      CreateHeroForPlayer("npc_dota_hero_pudge",PlayerResource:GetPlayer(id))
     end
    end''').replace('function Precache(context)','function Precache(context)\n PrecacheUnitByNameSync("npc_dota_hero_pudge",context)')
write(f,s)
f=p/'scripts/custom_game/raid.js'
s=f.read_text(encoding='utf8').replace('    $("#Track").visible = false;', '''    $("#Track").visible = false;
    $("#Shade").visible = false;
    $("#Brief").visible = false;
    state={mode:"waiting",rev:-1};''')
write(f,s)
