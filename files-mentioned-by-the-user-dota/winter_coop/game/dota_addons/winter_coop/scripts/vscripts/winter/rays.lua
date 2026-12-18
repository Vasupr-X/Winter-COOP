local X=require("winter.pack_common")
local C=require("winter.complex_cfg").beam
local A={}
X.fx.ray="particles/units/heroes/hero_puck/puck_dreamcoil_tether.vpcf"
local function clear(v)
 X.cut(v.id)
 for _,o in ipairs(v.blocks) do X.remove(o) end
end
local function draw(v)
 local q=v.p+v.dir*v.len
 v.id=X.particle("ray",v.p+Vector(0,0,66))
 ParticleManager:SetParticleControl(v.id,1,q+Vector(0,0,66))
 local n=math.ceil(v.len/60)
 for i=0,n do
  local p=GetGroundPosition(v.p+v.dir*(i*v.len/n),nil)
  local b=SpawnEntityFromTableSynchronous("point_simple_obstruction",{origin=p,block_fow=0,enabled=1,BlockNav=1})
  if b then v.blocks[#v.blocks+1]=b end
 end
end
function A.add(m,a,p,q,damage)
 local h=m.h local d=q-p d.z=0 local n=d:Length2D()
 if n<1 then return end
 d=d:Normalized()
 local list=m.rays
 if not list then
  list={} m.rays=list
  local nextHit=X.now()+1
  X.timer(h,.05,function()
   local hit={}
   for i=#list,1,-1 do
    local v=list[i]
    if v.t<=X.now() or m.on[4]==0 then clear(v) table.remove(list,i)
    elseif X.now()>=nextHit then
     for _,u in ipairs(FindUnitsInLine(h:GetTeamNumber(),v.p,v.p+v.dir*v.len,nil,55,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,0)) do
      if u.winterFoe then hit[u]=math.max(hit[u] or 0,v.damage) end
     end
    end
   end
   if nextHit<=X.now() then
    for u,n in pairs(hit) do X.hurt(h,h:FindAbilityByName("templar_assassin_psi_blades"),u,n*C.damage) end
    nextHit=X.now()+1
   end
   if #list>0 then return .1 end
  end,function() for _,v in ipairs(list) do clear(v) end m.rays=nil end)
 end
 for _,v in ipairs(list) do
  local function project(z)
   local offset=z-v.p local x=offset:Dot(v.dir)
   return x,(offset-v.dir*x):Length2D()
  end
  local x,dx=project(p) local y,dy=project(q)
  if x>y then x,y=y,x end
  if math.max(dx,dy)<=C.width and math.min(y,v.len)-math.max(0,x)>=math.min(v.len,n)*C.overlap then
   v.t=X.now()+C.life v.damage=damage
   if x< -1 or y>v.len+1 then
    clear(v) v.blocks={} v.p=v.p+v.dir*math.min(0,x) v.len=math.max(y,v.len)-math.min(x,0) draw(v)
   end
   return
  end
 end
 local v={dir=d,len=n,p=p,damage=damage,t=X.now()+C.life,blocks={}}
 list[#list+1]=v draw(v)
end
return A