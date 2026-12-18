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

