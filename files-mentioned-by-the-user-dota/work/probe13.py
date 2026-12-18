from pathlib import Path
src=Path('work/raid12/game/dota_addons/raid_stage/scripts/vscripts/addon_game_mode.lua').read_text(encoding="utf8")
s=src[:src.index("local sites=")]+'''local sites={{Stage.maps[1],0,0},{Stage.maps[2],6144,0},{Stage.maps[3],6144,6144},
 {Stage.maps[4],0,6144},{"tiles/airlock_ew",3072,0},{"tiles/airlock_ns",6144,3072},{"tiles/airlock_ew",3072,6144}}
local function survey()
 local route={1,5,2,6,3,7,4}
 for i=1,6 do
  local a,b=sites[route[i]],sites[route[i+1]]
  local src,dst=Vector(a[2],a[3],256),Vector(b[2],b[3],256)
  local dir=(dst-src)*(1/3072)
  local normal=Vector(-dir.y,dir.x,0)
  local function line(t)
   local s=""
   for k=-6,6 do
    local x=ground(src+dir*t+normal*(k*64))
    s=s..(GridNav:IsTraversable(x) and not GridNav:IsBlocked(x) and "." or "#")
   end
   return s..":"..ground(src+dir*t).z
  end
  local d=i%2==1 and 2048 or 1024
  print("[Raid] seam "..i.." "..tostring(GridNav:CanFindPath(a.ready or src,b.ready or dst)).." "..line(d-96).." "..line(d+96).." "..line(1536))
 end
 for _,cls in ipairs({"world_bounds","dota_minimap_boundary"}) do
  local entities=Entities:FindAllByClassname(cls)
  print("[Raid] "..cls.." count "..#entities)
 end
 if GetWorldBounds then local t=GetWorldBounds() for k,v in pairs(t) do print("[Raid] bounds "..tostring(k).." "..tostring(v)) end end
end
'''+src[src.index('local function inspect'):]
s=s.replace('if not site then return end','if not site then survey() return end').replace('0.12.2','0.13.probe').replace(' linkRaid()\n ensureStarts()', ''' linkRaid()
 SpawnEntityFromTableSynchronous("world_bounds",{min="-2304 -2304 0",max="8448 8448 0"})
 ensureStarts()''')
Path("work/probe13.lua").write_text(s,encoding="utf8")
