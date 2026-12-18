local A={}
local function point(x,y)
 return GetGroundPosition(Vector(x,y,256),nil)
end
function A.init()
 local best=99999
 for x=-1024,1024,128 do for y=-1024,1024,128 do
  local p=point(x,y)
  if x*x+y*y<best and GridNav:IsTraversable(p) and not GridNav:IsBlocked(p) then
   A.center=p best=x*x+y*y
  end
 end end
 assert(A.center,"No walkable arena centre")
 print("[Winter] centre "..A.center.x.." "..A.center.y.." "..A.center.z)
end
function A.spot(i,n,r)
 for k=0,31 do
  local angle=math.pi*2*i/n+math.floor(k/2)*0.13*(k%2==0 and 1 or -1)
  local range=r*(1-0.15*math.floor(k/8))
  local p=point(A.center.x+range*math.cos(angle),A.center.y+range*math.sin(angle))
  if GridNav:IsTraversable(p) and not GridNav:IsBlocked(p) and GridNav:CanFindPath(A.center,p) then return p end
 end
 return A.center
end
function A.clear()
 for _,u in ipairs(A.units or {}) do
  if not u:IsNull() then UTIL_Remove(u) end
 end
 A.units={} A.foes={}
end
function A.place(h,id)
 FindClearSpaceForUnit(h,A.spot(id,4,270),true)
 h:SetHealth(h:GetMaxHealth()) h:SetMana(h:GetMaxMana())
 PlayerResource:SetCameraTarget(id,h)
 GameRules:GetGameModeEntity():SetContextThink("winter_camera_"..id,function()
  PlayerResource:SetCameraTarget(id,nil)
 end,0.65)
end
function A.spawn(kind,i,n,r)
 local u=CreateUnitByName("npc_winter_"..kind,A.spot(i,n,r),true,nil,nil,DOTA_TEAM_BADGUYS)
 assert(u,"Missing winter unit "..kind)
 table.insert(A.units,u)
 if kind~="ice" then u.winterFoe=true table.insert(A.foes,u) end
end
function A.start(trial,count)
 A.clear()
 for i=1,trial.ice do A.spawn("ice",i,trial.ice,780) end
 local n=trial.base+trial.extra*count
 for i=1,n do A.spawn(trial.kind,i,n,1550) end
 print("[Winter] "..trial.kind.." enemies="..n.." ice="..trial.ice)
end
function A.step(team,order)
 local left=0
 for _,u in ipairs(A.foes) do
  if not u:IsNull() and u:IsAlive() then
   left=left+1
   if order then
    local closest,range=nil,math.huge
    for _,h in pairs(team) do
     if h:IsAlive() then
      local d=(u:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()
      if d<range then closest=h range=d end
     end
    end
    if closest then
     local pos=u:GetAbsOrigin()
     if range>260 and u.lastWinterPos and (pos-u.lastWinterPos):Length2D()<15 and not u:IsStunned() and not u:IsRooted() then
      u.stuck=(u.stuck or 0)+1
     else u.stuck=0 end
     u.lastWinterPos=pos
     if u.stuck>=7 then
      FindClearSpaceForUnit(u,A.spot(u:entindex()%8,8,480),true)
      u.stuck=0
     end
     if u:GetAttackTarget()~=closest or range>260 then u:MoveToTargetToAttack(closest) end
    end
   end
  end
 end
 return left
end
return A

