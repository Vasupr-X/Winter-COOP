local H={pads={},gates={},blocks={}}
local palace="events/crownfall/survivors/architecture/palace/cf_palace_"
local models={
 column=palace.."new_column_large_a_w_brazier",banner=palace.."banner_a_static",
 arch=palace.."outer_wall_a_back_arch",bowl=palace.."brazier",
 throne="events/crownfall/survivors/imperia_throne/imperia_throne",
 tree="props_tree/frostivus_tree",pine="props_tree/tree_pine_01_heavysnow",
 rocks="props_debris/riveredge_rocks_small001_snow",lamp="props_debris/lantern001",
 gate="props_generic/gate_wooden_closed_01",snowman="props_frostivus/frostivus_snowman",
 gift="props_winter/present_centered",shop="props_debris/secret_shop001",
 crate="props_debris/shop_set_box001",spire="heroes/lich/ice_spire"}
local flame="models/events/crownfall/survivors/particles/crownfall_palace_brazier_fire.vpcf"
local glow=flame:gsub("fire%.vpcf","fire_glow.vpcf")
local wind="particles/rain_fx/snow_drift.vpcf"
local flakes="particles/rain_fx/snow_b.vpcf"
local halo="particles/ui_mouseactions/range_finder_aoe.vpcf"
function H.precache(ctx)
 for _,m in pairs(models) do PrecacheModel("models/"..m..".vmdl",ctx) end
 for _,p in ipairs({flame,halo,wind,flakes,glow}) do PrecacheResource("particle",p,ctx) end
end
local function prop(key,v,yaw,scale)
 local e=SpawnEntityFromTableSynchronous("prop_dynamic",{model="models/"..models[key]..".vmdl",origin=v,angles=Vector(0,yaw or 0,0),solid=0,modelscale=scale or 1})
 return e
end
local function fx(path,v)
 local p=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(p,0,v)
 return p
end
local function fire(v)
 prop("bowl",v,0,1)
 ParticleManager:ReleaseParticleIndex(fx(glow,v+Vector(0,0,96)))
 local p=fx(flame,v+Vector(0,0,88))
 ParticleManager:ReleaseParticleIndex(p)
end
local function ground(x,y) return GetGroundPosition(Vector(x,y,256),nil) end
function H.init()
 for _,loc in ipairs({{0,0},{0,-5000},{0,4930},{-4800,0},{4800,0}}) do
  ParticleManager:ReleaseParticleIndex(fx(flakes,Vector(loc[1],loc[2],200)))
 end
 for i=0,7 do
  local a=i*math.pi/4
  local function at(x,y,z) return Vector(x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a),z) end
  local yaw=i*45-90
  ParticleManager:ReleaseParticleIndex(fx(flakes,at(0,2620,200)))
  local foot=at(-820,3090,16)
  local drift=fx(wind,foot)
  ParticleManager:SetParticleControl(drift,1,foot+Vector(850,210,0))
  ParticleManager:ReleaseParticleIndex(drift)
  for _,side in ipairs({-1,1}) do
   prop("pine",at(side*1090,4400,40),yaw,1.64)
   prop("pine",at(side*1470,4470,24),yaw+37,1.95)
  end
  if i%2==0 then
   prop("arch",at(0,4160,0),yaw,0.64)
  else
   prop("banner",at(0,3920,365),yaw,1.3)
  end
  for _,s in ipairs({-1,1}) do
   prop("column",at(s*661,3950,0),yaw,0.43)
   prop("banner",at(s*1100,3930,305),yaw,1)
   prop("pine",at(s*1440,3840,0),yaw+s*25,1.45)
   prop("pine",at(s*1230,3860,0),yaw,0.86)
   prop("rocks",at(s*1370,3770,0),yaw,1.4)
   if i%2==0 then
    fire(at(s*662,3730,4))
    if i~=4 then prop("tree",at(s*792,5200,0),yaw,1.1) end
    prop("lamp",at(s*785,4530,4),yaw,1.4)
    prop("rocks",at(s*394,1390,-124),yaw,0.64)
    prop("lamp",at(s*365,976,-128),yaw,1)
   else
    prop("rocks",at(s*188,1365,-127),yaw+s*32,0.5)
   end
  end
 end
 prop("throne",Vector(0,5160,36),0,0.4)
 prop("shop",Vector(-5210,0,0),0,1.25)
 for _,s in ipairs({-1,1}) do
  prop("spire",Vector(5160,s*390,-64),180,0.66)
  for j=0,2 do
   prop("gift",Vector(s*(4820+j*82),690-j*30,0),j*57,0.9+j*0.1)
   prop("gift",Vector(s*(638+j*70),4970+j*43,0),j*41,0.88)
  end
  fire(Vector(s*4750,-690,0))
  prop("crate",Vector(-5080,s*391,0),s*24,1.6)
  fire(Vector(s*475,4690,18))
  fire(Vector(s*680,-4390,4))
  prop("tree",Vector(s*996,-4450,4),-90,1.1)
  for j=0,2 do prop("gift",Vector(s*(861+j*65),-4580+27*(j%2),5),j*52,0.85+j*0.16) end
 end
 prop("snowman",Vector(-836,-5170,-96),-28,1.25) for _,s in ipairs({-1,1}) do prop("pine",Vector(1110*s,-5230,-96),45,1.3) prop("rocks",Vector(924*s,-5050,-96),90,1) end
 for i=1,4 do
  local x=i*280-700
  local v=Vector(x,-4408,19)
  local p=fx(halo,v)
  ParticleManager:SetParticleControl(p,1,Vector(97,97,97))
  ParticleManager:SetParticleControl(p,2,Vector(124,182,239))
  H.pads[i]={v=v,p=p}
 end
 for _,x in ipairs({-276,276}) do
  local v=Vector(x,-4060,4)
  table.insert(H.gates,{e=prop("gate",v,0,0.78),v=v})
 end
 for _,xy in ipairs({{0,-5350},{140,-4408},{0,-3500},{0,5120},{-4800,0},{4800,0},{0,-1200},{0,0},{-4550,0},{4550,0},{0,-4550},{0,4720}}) do
  local p=ground(xy[1],xy[2])
  print("[Winter] nav "..tostring(p).." path="..tostring(GridNav:CanFindPath(p,ground(0,0))))
 end
 for x=-544,544,64 do
  local e=SpawnEntityFromTableSynchronous("point_simple_obstruction",{origin=Vector(x,-4060,4),block_fow=0})
  if e then table.insert(H.blocks,e) end
 end
end
function H.spawn(h,id,slot)
 FindClearSpaceForUnit(h,ground(slot*280-700,-5350),true)
 h:SetForwardVector(Vector(0,1,0))
 h:SetHealth(h:GetMaxHealth()) h:SetMana(h:GetMaxMana())
 PlayerResource:SetCameraTarget(id,h)
 GameRules:GetGameModeEntity():SetContextThink("winter_camera_"..id,function() PlayerResource:SetCameraTarget(id,nil) end,0.65)
end
function H.tick(team,n,t)
 local used,count={},0
 for id,h in pairs(team) do
  if not h:IsNull() and h:IsAlive() then
   local v=h:GetAbsOrigin()
   if v.y>-4100 then FindClearSpaceForUnit(h,ground(0,-4240),true) end
   for i,pad in ipairs(H.pads) do
    if not used[i] and (v-pad.v):Length2D()<114 then used[i]=true count=count+1 break end
   end
  end
 end
 for i,pad in ipairs(H.pads) do
  if used[i]~=pad.on then
   pad.on=used[i]
   ParticleManager:SetParticleControl(pad.p,2,pad.on and Vector(84,255,110) or Vector(124,182,239))
   if pad.on then pad.light=prop("lamp",pad.v+Vector(0,94,0),0,0.8)
   elseif pad.light then UTIL_Remove(pad.light) pad.light=nil end
  end
 end
 if count==n and n>0 then H.since=H.since or t elseif not H.moving then H.since=nil end
 if H.since and t-H.since>=0.5 then
  H.moving=true
  local progress=math.min(1,t-H.since-0.5)
  for _,g in ipairs(H.gates) do if g.e then g.e:SetAbsOrigin(g.v-Vector(0,0,720*progress)) end end
  if progress>=1 then
   for _,e in ipairs(H.blocks) do UTIL_Remove(e) end
   for _,g in ipairs(H.gates) do if g.e then UTIL_Remove(g.e) end end
   for _,p in ipairs(H.pads) do ParticleManager:DestroyParticle(p.p,false) ParticleManager:ReleaseParticleIndex(p.p) end
   H.open=true GameRules:GetGameModeEntity():SetContextThink("hall_path",function() print("[Winter] exit path "..tostring(GridNav:CanFindPath(ground(140,-4408),ground(0,0)))) end,0.5)
   print("[Winter] gate open")
  end
 end
 return count
end
return H


