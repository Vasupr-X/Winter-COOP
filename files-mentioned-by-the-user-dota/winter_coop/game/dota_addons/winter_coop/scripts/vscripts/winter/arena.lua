local C=require("winter.combat")
local ArenaCfg=require("winter.arena_cfg")
local BossImmunity=require("winter.boss_immunity")
local A={}
function A.getConfig()
 return ArenaCfg.active()
end
function A.courtLimit(margin)
 return ArenaCfg.courtLimit(margin)
end
function A.clampPoint(pos,margin)
 return ArenaCfg.clampPointToCourt(A.center,pos,margin)
end
function A.getWaveSpawnRadii()
 local prof=ArenaCfg.active()
 return (prof.combat and prof.combat.waveSpawnRadii) or {1900,2200,2500}
end
function A.getPlaceRadius()
 local prof=ArenaCfg.active()
 return (prof.combat and prof.combat.heroPlaceRadius) or 270
end
function A.getSafeRadius()
 local prof=ArenaCfg.active()
 return (prof.combat and prof.combat.safeRadius) or 1800
end
function A.getRooms()
 return ArenaCfg.active().rooms
end
local function point(x,y)
 return GetGroundPosition(Vector(x,y,256),nil)
end
function A.init()
 local half=(ArenaCfg.active().combat and ArenaCfg.active().combat.centerSearchHalf) or 1024
 local best=99999
 for x=-half,half,128 do for y=-half,half,128 do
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
local cfg=require("winter.run").config
local function free(p,team)
 for _,h in pairs(team or {}) do if h and (not h.IsNull or not h:IsNull()) and h:IsAlive() and (h:GetAbsOrigin()-p):Length2D()<420 then return false end end
 return true
end
local function close(p)
 if not p or not p.fx then return end
 local fx=p.fx
 p.fx=nil
 if ParticleManager then
  pcall(ParticleManager.DestroyParticle,ParticleManager,fx,true)
  pcall(ParticleManager.ReleaseParticleIndex,ParticleManager,fx)
 end
end
function A.queue(trial,n,index,team,t,captain,meta)
 local radii=A.getWaveSpawnRadii()
 local isCap=(type(meta)=="table" and (meta.captain==true or meta.category=="captain")) or nil
 local queuedCount=0
 for i=1,n do
  for j=0,11 do
   local r=radii[((i+index)%#radii)+1] or (1900+((i+index)%3)*300)
   local p=A.spot(i+index*.37+j*n/12,n,r)
   if free(p,team) then
    local fx=ParticleManager:CreateParticle("particles/items2_fx/teleport_start.vpcf",PATTACH_WORLDORIGIN,nil)
    -- NOTE (UNVERIFIED_L3): patch-7052 teleport_start.vpcf root uses CPs [0,2,7,30..43] + 9 uncached children; keep CP0/CP1=p until L3 check.
    ParticleManager:SetParticleControl(fx,0,p) ParticleManager:SetParticleControl(fx,1,p)
    if i==1 and EmitSoundOnLocationWithCaster then
     local _,soundCaster=next(team or {})
     if soundCaster and soundCaster.IsNull and soundCaster:IsNull() then soundCaster=nil end
     EmitSoundOnLocationWithCaster(p,"Hero_Muerta.Ofrenda.Spawn",soundCaster)
    end
    table.insert(A.pending,{
     p=p,
     at=t+cfg.warning+.07*i,
     kind=captain or trial.pool[1+(i-1+index)%#trial.pool],
     fx=fx,
     category=type(meta)=="table" and meta.category or nil,
     role=type(meta)=="table" and meta.role or nil,
     captain=isCap,
     groupId=type(meta)=="table" and meta.groupId or nil,
     tags=type(meta)=="table" and meta.tags or nil,
    })
    queuedCount=queuedCount+1
    break
   end
  end
 end
 print("[WC] wave "..index.." scheduled "..queuedCount)
 return queuedCount
end
function A.update(team,t)
 for i=#A.pending,1,-1 do
  local q=A.pending[i]
  if t>=q.at then
   if free(q.p,team) then
    local opts=(q.category~=nil or q.role~=nil or q.captain~=nil or q.groupId~=nil or q.tags~=nil) and {
     category=q.category,
     role=q.role,
     captain=q.captain,
     groupId=q.groupId,
     tags=q.tags,
    } or nil
    A.spawn(q.kind,1,1,1,q.p,opts)
    close(q) table.remove(A.pending,i)
   else q.at=t+.5 end
  end
 end
end
function A.clear()
 local pack=require("winter.pack_common") pack.epoch=pack.epoch+1
 local T=require("winter.trace")
 for _,p in ipairs(A.pending or {}) do pcall(close,p) end
 A.pending={}
 pcall(C.clear)
 for _,u in ipairs(A.units or {}) do
  if u and not u:IsNull() then
   pcall(T.entityRemove,u,"arena_clear")
   pcall(function() require("winter.wardrobe").clear(u) end)
   if UTIL_Remove then pcall(UTIL_Remove,u) end
  end
 end
 A.units={} A.foes={}
 T.auditCleanup("arena_clear")
end
function A.place(h,id)
 FindClearSpaceForUnit(h,A.spot(id,4,A.getPlaceRadius()),true)
 h:SetHealth(h:GetMaxHealth()) h:SetMana(h:GetMaxMana())
 PlayerResource:SetCameraTarget(id,h)
 GameRules:GetGameModeEntity():SetContextThink("winter_camera_"..id,function()
  PlayerResource:SetCameraTarget(id,nil)
 end,0.65)
end
function A.spawn(kind,i,n,r,pos,opts)
 local unitName=(opts and opts.unitName) or ("npc_winter_"..kind)
 local u=CreateUnitByName(unitName,pos or A.spot(i,n,r),true,nil,nil,DOTA_TEAM_BADGUYS)
 assert(u,"Missing winter unit "..unitName)
 table.insert(A.units,u) C.setup(u,kind)
 local wd=require("winter.wardrobe")
 if wd and wd.equipUnit and not (wd.usesNativeCreatureWearables and wd.usesNativeCreatureWearables(unitName)) then
  wd.equipUnit(u)
 end
 if opts then
  if opts.boss then u.boss=true end
  if opts.captain==true or opts.category=="captain" then u.captain=true end
  if opts.category then u.wcCategory=opts.category end
  if opts.role then u.wcRole=opts.role end
  if opts.groupId then u.wcGroupId=opts.groupId end
  if opts.tags then u.wcTags=opts.tags end
 end
 if not u.wcCategory then
  u.wcCategory=u.boss and "boss" or (u.captain and "captain" or "ordinary")
 end
 if not u.wcRole and (u.boss or u.captain) then
  u.wcRole=u.boss and "boss" or "captain"
 end
 BossImmunity.apply(u)
 if GameRules and GameRules.WinterEncounters and GameRules.WinterEncounters.applyNormalEnemyScale then
  pcall(GameRules.WinterEncounters.applyNormalEnemyScale,GameRules.WinterEncounters,u,opts)
 end
 require("winter.trace").entityCreate(u,"foe:"..kind,nil)
 if kind~="ice" then u.winterFoe=true table.insert(A.foes,u) end
 if opts and opts.onSpawn then opts.onSpawn(u) end
 return u
end
function A.start(trial,count,team,t)
 A.clear()
 A.queue(trial,cfg.start+count,0,team,t)
end
A.combatAllies=A.combatAllies or {}
function A.registerCombatAlly(u)
 if not u or u:IsNull() then return end
 for _,x in ipairs(A.combatAllies) do if x==u then return end end
 table.insert(A.combatAllies,u)
end
function A.unregisterCombatAlly(u)
 for i=#A.combatAllies,1,-1 do
  local ally=A.combatAllies[i]
  if ally==u or not ally or ally:IsNull() then table.remove(A.combatAllies,i) end
 end
end
function A.step(team,order,behaviorHook)
 local left=0
 for i=#A.combatAllies,1,-1 do
  local ally=A.combatAllies[i]
  if not ally or ally:IsNull() then table.remove(A.combatAllies,i) end
 end
 local wd=nil
 for _,u in ipairs(A.foes or {}) do
  if u and not u:IsNull() and u:IsAlive() then
   left=left+1
   if order and not u.wcDuo and not A.aiPaused and not u.wcAiPaused and not u.wcBusy and not u:HasModifier("modifier_wc_rage") and not u:HasModifier("modifier_wc_flight") then
    local closest,range=nil,math.huge
    for _,h in pairs(team or {}) do
     if h and (not h.IsNull or not h:IsNull()) and h:IsAlive() then
      local d=(u:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()
      if d<range then closest=h range=d end
     end
    end
    -- Autonomous combat allies (e.g. Pudge Junior) are valid enemy combat targets without being player slots (KB §3.3.1)
    for _,ally in ipairs(A.combatAllies) do
     if ally and not ally:IsNull() and ally:IsAlive() and not ally:IsInvulnerable() and not ally:IsOutOfGame() then
      local d=(u:GetAbsOrigin()-ally:GetAbsOrigin()):Length2D()
      if d<range then closest=ally range=d end
     end
    end
    local handled=false
    if behaviorHook then
     local ok,didHandle,overrideTarget=pcall(behaviorHook,u,closest,range)
     if ok then
      if overrideTarget and not overrideTarget:IsNull() and overrideTarget:IsAlive() then
       closest=overrideTarget
       range=(u:GetAbsOrigin()-closest:GetAbsOrigin()):Length2D()
      end
      handled=didHandle==true
     end
    end
    if not handled and u.wcBehaviorHook then
     local okUnit,unitHandled=pcall(u.wcBehaviorHook,u,closest,range)
     if okUnit and unitHandled==true then
      handled=true
     end
    end
    if not handled and closest then
     if not C.order(u,closest,range,A.foes) and (u:GetAttackTarget()~=closest or range>260) then
      if u.boss then u.wcDiagOrders=(u.wcDiagOrders or 0)+1 end
      u:MoveToTargetToAttack(closest)
     end
    end
   end
  elseif u and not u:IsNull() and not u:IsAlive() and u.wcOutfit and not (u.IsRealHero and u:IsRealHero()) then
   -- Delay corpse wearable cleanup by 2.5s so dead enemies don't pop naked mid-death-animation.
   local now=(GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
   u.wcDeadAt=u.wcDeadAt or now
   if now-u.wcDeadAt>=2.5 then
    wd=wd or require("winter.wardrobe")
    if wd and wd.clear then wd.clear(u) end
    u.wcDeadAt=nil
   end
  end
 end
 return left
end
return A

