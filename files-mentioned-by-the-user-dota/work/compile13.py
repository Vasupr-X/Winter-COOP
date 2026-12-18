from pathlib import Path
r=Path('work/raid13')
a=r/'game/dota_addons/raid_stage'
p=r/'content/dota_addons/raid_stage/panorama'
v=a/'scripts/vscripts'
def read(f):return Path(str(f).replace('raid13','raid12')).read_text(encoding='utf-8-sig')
def write(f,s):f.write_text(s,encoding='utf8')
def edit(f,*pairs):
 s=read(f)
 for x,y in pairs:
  assert x in s,x
  s=s.replace(x,y,1)
 write(f,s)


f=v/'addon_game_mode.lua'
s=read(f)
edit(f,('0.12.2','0.13.0'),(s[s.index('local sites='):s.index('local function inspect')],'''local sites={{Stage.maps[1],0,0},{Stage.maps[2],4096,0},{Stage.maps[3],4096,4096},{Stage.maps[4],0,4096}}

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
'''),('if not site then return end','if not site then connect() return end'),(s[s.index('local function travel'):s.index('local revision=0')],'''local function roadObject(kind,label,d,side,id)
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
'''),(s[s.index(' local gate=sites'):s.index(' revision=revision+1\n stats()\nend\nlocal function give')],''' player.direction=arrows[player.room]
 roadObject("door","Проход к лавке  "..player.direction,1100,0,4)
'''),(s[s.index(' if id==4 and Stage.leave') if ' if id==4 and Stage.leave' in s else s.index(' if id==4 and player.phase'):s.index(' elseif id==0 then\n  if not Stage.open')],''' if id==4 and player.phase=="exit" then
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
'''),('  hero:Stop()\n  local n=player.room','  hero:Stop()\n  follow(false)\n  local n=player.room'),('Ручей • ПКМ",0,690','Ручей • ПКМ",0,65'),(' if dist(x,center)>1460 then FindClearSpaceForUnit(hero,pos(-340,-340),true) end',''' local phase=player.phase
 if phase=="exit" and advanceOf(player.room,x)>=1080 then use(4) return 0.05 end
 if phase=="corridor" then
  local i=player.room
  local progress=advanceOf(i,x)
  local sideways=advanceOf(i,x+Vector(0,0,0))
  local u=axes[i]
  local lateral=(x.y-sites[i][3])*u.x-(x.x-sites[i][2])*u.y
  if progress>=2970 then use(5) return 0.05 end
  if progress<720 or math.abs(lateral)>420 then
   hero:MoveToPosition(along(i,math.max(1170,progress),0))
  end
 elseif phase~="shop" and dist(x,center)>1540 then
  hero:MoveToPosition(center)
 end'''.replace('  local sideways=advanceOf(i,x+Vector(0,0,0))\n','')),(s[s.index('  if (player.phase=="corridor" or player.phase=="shop")'):s.index(' for i,at in pairs(marks) do if t>=at')],'''  interaction(x,t)
 end
'''),(' if g.loading or player.phase=="countdown"',' if g.loading or player.phase=="countdown" or player.phase=="shop"'),(' if not pending and d<range',' if not pending and d<range'),(' if not started or e.issuer_player_id_const',' if not started or e.issuer_player_id_const'))

edit(r/'test_stage.lua',('function u:MoveToPosition(q) self.pos=q end','function u:MoveToPosition(q) self.order=q end'),('Entities={FindByClassname=', 'Entities={FindAllByClassname=function() return {} end,FindByClassname='),('assert(#loads==4','assert(#loads==3'),('   hero.pos=u.pos frame() return','''   hero.pos=u.pos frame()
   if name=="door" then assert((hero.pos-u.pos):Length2D()<1,"unexpected teleport") end
   return'''))
f=p/'scripts/custom_game/raid.js'
edit(f,('corridor:"Лавочник слева  •  Врата впереди"','corridor:s.direction+"  Пройди мимо лавки к следующей арене"'),('$("#Bonuses").text=', '''if(shop || s.mode==="corridor" || s.mode==="countdown"){
            var mode=s.mode;
            $.Schedule(0.6,function(){
                if(state.mode!==mode || typeof GameUI==="undefined")return;
                var h=Players.GetPlayerHeroEntityIndex(Players.GetLocalPlayer());
                if(h<0)return;
                var a=Entities.GetAbsOrigin(h), b=GameUI.GetCameraLookAtPosition();
                var dx=a[0]-b[0],dy=a[1]-b[1];
                $.Msg("[RaidCam] "+mode+" hero="+a.slice(0,2)+" camera="+b.slice(0,2)+" offset="+Math.round(Math.sqrt(dx*dx+dy*dy)));
                if(dx*dx+dy*dy>640000)GameUI.SetCameraTargetPosition(a,0.2);
            });
        }
        $("#Track").visible = true;\n        $("#Bonuses").text='''))
