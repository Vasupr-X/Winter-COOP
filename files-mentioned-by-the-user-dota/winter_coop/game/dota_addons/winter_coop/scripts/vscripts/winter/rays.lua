local X=require("winter.pack_common")
local C=require("winter.complex_cfg").beam
local A={}
X.fx.ray="particles/units/heroes/hero_puck/puck_dreamcoil_tether.vpcf"
X.fx.rayCap="particles/units/heroes/hero_templar_assassin/templar_assassin_psi_blade_impact.vpcf"

local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or pid==nil or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 if not okV or type(val)~="number" then return 0 end
 return val
end

-- templar_assassin_psi_blade_impact.vpcf spawns particles via C_INIT_CreateWithinSphere on CP3.
local function popCap(pos)
 local path=X.fx.rayCap
 if not path then return end
 local id=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(id,0,pos)
 ParticleManager:SetParticleControl(id,3,pos)
 ParticleManager:ReleaseParticleIndex(id)
end

local function flatDir(v)
 local d=Vector(v.x,v.y,0)
 local len=d:Length2D()
 if len<0.001 then return Vector(1,0,0),0 end
 return d/len,len
end

local function clear(v)
 X.cut(v.id)
 X.cut(v.lowId)
 for _,o in ipairs(v.blocks or {}) do X.remove(o) end
 v.blocks={}
 v.id=nil
 v.lowId=nil
end

local function draw(v)
 local q=v.p+v.dir*v.len
 local pGround=GetGroundPosition and GetGroundPosition(v.p,nil) or v.p
 local qGround=GetGroundPosition and GetGroundPosition(q,nil) or q
 -- Primary psi-wall beam + ground boundary line matching exact start/end of wall
 v.id=X.particle("ray",pGround+Vector(0,0,62))
 ParticleManager:SetParticleControl(v.id,1,qGround+Vector(0,0,62))
 v.lowId=X.particle("ray",pGround+Vector(0,0,18))
 ParticleManager:SetParticleControl(v.lowId,1,qGround+Vector(0,0,18))
 -- Clear boundary caps at start and end of wall
 popCap(pGround+Vector(0,0,45))
 popCap(qGround+Vector(0,0,45))
 -- Evenly spaced physical obstructions synchronized with wall length
 local spacing=C.blockSpacing or 56
 local n=math.max(1,math.ceil(v.len/spacing))
 v.blocks={}
 for i=0,n do
  local bp=GetGroundPosition(v.p+v.dir*(i*v.len/n),nil)
  local b=SpawnEntityFromTableSynchronous("point_simple_obstruction",{origin=bp,block_fow=0,enabled=1,BlockNav=1})
  if b then v.blocks[#v.blocks+1]=b end
 end
end

-- Pure geometric decision helper (unit-testable without Dota engine).
-- Evaluates whether a new segment (p->q) should merge into an existing wall,
-- shift laterally to prevent clumping, or replace the oldest ray in a congested origin cluster.
function A.planSegment(list,p,q,cfg)
 cfg=cfg or C
 local dir,len=flatDir(q-p)
 if len<24 then return {action="ignore"} end
 local cosMerge=math.cos(math.rad(cfg.maxMergeAngleDeg or 18))
 local cosFan=math.cos(math.rad(cfg.minFanAngleDeg or 24))
 local mergeBand=cfg.mergeBand or cfg.width or 72
 local minOv=cfg.overlap or 0.40
 local minOriginSpace=cfg.minOriginSpacing or 46
 local clusterRad=cfg.originClusterRadius or 68
 local maxPerOrigin=cfg.maxRaysPerOrigin or 3

 -- 1. Check near-parallel / collinear overlap for clean wall merging
 local bestMerge,bestScore
 for idx,v in ipairs(list) do
  local dot=dir:Dot(v.dir)
  if math.abs(dot)>=cosMerge then
   local function proj(pt)
    local off=Vector(pt.x-v.p.x,pt.y-v.p.y,0)
    local along=off:Dot(v.dir)
    local perp=Vector(off.x-v.dir.x*along,off.y-v.dir.y*along,0)
    local perpSign=perp.x*(-v.dir.y)+perp.y*(v.dir.x)
    return along,perp:Length2D(),perpSign
   end
   local x,dx,sx=proj(p)
   local y,dy,sy=proj(q)
   if x>y then x,y=y,x dx,dy=dy,dx sx,sy=sy,sx end
   local ov=math.min(y,v.len)-math.max(0,x)
   local ovRatio=ov/math.max(1,math.min(v.len,len))
   local avgDist=(dx+dy)*0.5
   local maxDist=math.max(dx,dy)
   if avgDist<=mergeBand and maxDist<=mergeBand*1.45 and ovRatio>=minOv then
    local score=avgDist-(ovRatio*40)
    if not bestScore or score<bestScore then
     bestScore=score
     bestMerge={
      action="merge",
      index=idx,
      minAlong=math.min(0,x),
      maxAlong=math.max(v.len,y),
      lateralShift=(sx+sy)*0.15, -- gentle 15% midpoint blend to keep walls tidy
     }
    end
   end
  end
 end
 if bestMerge then return bestMerge end

 -- 2. Prevent clumping/overlapping at a single origin point or tight parallel corridors
 local clusterIndices={}
 local sideShift=Vector(0,0,0)
 for idx,v in ipairs(list) do
  local dOrigin=Vector(p.x-v.p.x,p.y-v.p.y,0):Length2D()
  if dOrigin<=clusterRad then
   clusterIndices[#clusterIndices+1]=idx
   local dot=dir:Dot(v.dir)
   if dot>=cosFan then
    -- Too narrow an angle from the same origin: shift perpendicular so walls stand cleanly side-by-side
    local side=Vector(-v.dir.y,v.dir.x,0)
    local cross=(p.x-v.p.x)*side.x+(p.y-v.p.y)*side.y
    local sign=(cross>=0) and 1 or -1
    sideShift=sideShift+side*(sign*minOriginSpace)
   end
  end
 end

 local replaceIndex=nil
 if #clusterIndices>=maxPerOrigin then
  replaceIndex=clusterIndices[1] -- oldest ray in this origin cluster
 end

 local adjP=Vector(p.x+sideShift.x,p.y+sideShift.y,p.z or 0)
 return {
  action="create",
  p=adjP,
  dir=dir,
  len=len,
  replaceIndex=replaceIndex,
 }
end

function A.clearAll(m)
 if not m or not m.rays then return end
 local list=m.rays
 m.rays=nil
 for i=#list,1,-1 do
  clear(list[i])
  list[i]=nil
 end
end

function A.add(m,a,p,q,damage)
 local h=m.h
 local wallLife=C.life+sfStat(h,"templar_assassin_10")
 local list=m.rays
 if not list then
  list={} m.rays=list
  local nextHit=X.now()+1
  local halfW=C.wallHalfWidth or 55
  X.timer(h,.05,function()
   if m.rays~=list then return end
   local hit={}
   local nowT=X.now()
   for i=#list,1,-1 do
    local v=list[i]
    if v.t<=nowT or not m.on or m.on[4]==0 then
     popCap(v.p+Vector(0,0,40))
     popCap(v.p+v.dir*v.len+Vector(0,0,40))
     clear(v)
     table.remove(list,i)
    elseif nowT>=nextHit then
     for _,u in ipairs(FindUnitsInLine(h:GetTeamNumber(),v.p,v.p+v.dir*v.len,nil,halfW,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,0)) do
      if u.winterFoe then hit[u]=math.max(hit[u] or 0,v.damage) end
     end
    end
   end
   if nextHit<=nowT then
    local psiAb=h:FindAbilityByName("templar_assassin_psi_blades")
    for u,n in pairs(hit) do X.hurt(h,psiAb,u,n*C.damage) end
    nextHit=nowT+1
   end
   if #list>0 then return .1 end
  end,function()
   for i=#list,1,-1 do
    clear(list[i])
    list[i]=nil
   end
   if m.rays==list then m.rays=nil end
  end)
 end

 local plan=A.planSegment(list,p,q,C)
 if plan.action=="ignore" then return end

 -- Continuous transition from the live Psi Blade ray into the physical wall
 if X.fx.psi then
  local psiFx=X.particle("psi",p+Vector(0,0,62))
  ParticleManager:SetParticleControl(psiFx,1,q+Vector(0,0,62))
  X.timer(h,.28,function() end,function() X.cut(psiFx) end)
 end

 if plan.action=="merge" then
  local v=list[plan.index]
  if not v then return end
  v.t=X.now()+wallLife
  v.damage=math.max(v.damage or 0,damage or 0)
  local side=Vector(-v.dir.y,v.dir.x,0)
  local newLen=plan.maxAlong-plan.minAlong
  local changed=(plan.minAlong<-4) or (plan.maxAlong>v.len+4) or (math.abs(plan.lateralShift or 0)>8)
  if changed then
   clear(v)
   v.p=v.p+v.dir*plan.minAlong+side*(plan.lateralShift or 0)
   v.len=newLen
   draw(v)
  end
  X.log("RAY_MERGE",h,nil,plan.index,v.len)
  return
 end

 if plan.replaceIndex and list[plan.replaceIndex] then
  clear(list[plan.replaceIndex])
  table.remove(list,plan.replaceIndex)
 end
 local maxWalls=C.maxActiveWalls or 12
 while #list>=maxWalls do
  local oldest=table.remove(list,1)
  if oldest then clear(oldest) end
 end

 local v={dir=plan.dir,len=plan.len,p=plan.p,damage=damage or 0,t=X.now()+wallLife,blocks={}}
 list[#list+1]=v
 draw(v)
 X.log("RAY_CREATE",h,nil,#list,v.len)
end

return A
