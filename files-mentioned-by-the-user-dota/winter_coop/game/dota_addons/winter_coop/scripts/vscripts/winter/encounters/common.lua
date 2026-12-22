-- Shared runtime helpers for normal encounters (timers, VFX/SFX lifecycle, smooth projectiles & knockback).
-- Guarantees deterministic cleanup via EncounterManager and zero duplicate timers/particles.
local E={}

function E.now()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

function E.isValid(u)
 return u~=nil and (type(u)~="userdata" or not u:IsNull())
end

function E.isAlive(u)
 if not E.isValid(u) then return false end
 if u.IsAlive then return u:IsAlive() end
 return u.alive~=false
end

function E.getPos(u)
 if not E.isValid(u) then return {x=0,y=0,z=0} end
 if u.GetAbsOrigin then
  local p=u:GetAbsOrigin()
  return {x=p.x,y=p.y,z=p.z}
 end
 return u.pos or {x=0,y=0,z=0}
end

function E.toVector(p)
 if Vector then return Vector(p.x or 0,p.y or 0,p.z or 0) end
 return {x=p.x or 0,y=p.y or 0,z=p.z or 0}
end

function E.groundPos(p,unit)
 local v=E.toVector(p)
 if GetGroundPosition then return GetGroundPosition(v,unit) end
 return v
end

function E.dist2D(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end

function E.flatDir(from,to)
 local dx=(to.x or 0)-(from.x or 0)
 local dy=(to.y or 0)-(from.y or 0)
 local len=math.sqrt(dx*dx+dy*dy)
 if len<1 then return {x=1,y=0,z=0} end
 return {x=dx/len,y=dy/len,z=0}
end

function E.getEM()
 return GameRules and GameRules.WinterEncounters or nil
end

function E.createParticle(path,pos,owner,radius)
 if not ParticleManager or not path then return nil end
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if not owner and pos then ParticleManager:SetParticleControl(id,0,E.toVector(pos)) end
 if radius then ParticleManager:SetParticleControl(id,1,Vector(radius,radius,radius)) end
 return id
end

function E.popParticle(path,pos,owner,radius)
 local id=E.createParticle(path,pos,owner,radius)
 if id and ParticleManager then ParticleManager:ReleaseParticleIndex(id) end
end

function E.cutParticle(id)
 if id and ParticleManager then
  pcall(function()
   ParticleManager:DestroyParticle(id,false)
   ParticleManager:ReleaseParticleIndex(id)
  end)
 end
end

function E.playSound(soundName,unit,pos)
 if not soundName then return end
 if E.isValid(unit) and unit.EmitSound then
  pcall(function() unit:EmitSound(soundName) end)
 elseif EmitSoundOnLocationWithCaster and pos then
  pcall(function() EmitSoundOnLocationWithCaster(E.toVector(pos),soundName,unit) end)
 end
end

function E.stopSound(soundName,unit)
 if soundName and E.isValid(unit) and unit.StopSound then
  pcall(function() unit:StopSound(soundName) end)
 end
end

function E.scheduleTimer(bucket,delay,fn,finish)
 local cancelled=false
 local cancel=function() cancelled=true end
 if bucket then bucket[cancel]=true end
 local EM=E.getEM()
 if EM and EM:getState() and EM:getState().active then
  EM:trackTimer(cancel)
 end
 if not GameRules or not GameRules.GetGameModeEntity then return cancel end
 GameRules:GetGameModeEntity():SetContextThink(DoUniqueString("wc_enc"),function()
  if cancelled then
   if bucket then bucket[cancel]=nil end
   if finish then pcall(finish,true) end
   return nil
  end
  if GameRules:IsGamePaused() then return 0.03 end
  local ok,nextDelay=pcall(fn)
  if not ok then
   print("[WC][EncCommon] timer error: "..tostring(nextDelay))
   if bucket then bucket[cancel]=nil end
   if finish then pcall(finish,true) end
   return nil
  end
  if nextDelay then return nextDelay end
  if bucket then bucket[cancel]=nil end
  if finish then pcall(finish,false) end
  return nil
 end,delay)
 return cancel
end

function E.cancelBucket(bucket)
 if not bucket then return end
 local list={}
 for fn in pairs(bucket) do list[#list+1]=fn end
 for i=1,#list do pcall(list[i]) bucket[list[i]]=nil end
end

function E.findOpposingHeroes(teamNum,origin,maxRange)
 local out={}
 local seen={}
 local EM=E.getEM()
 if EM and EM.team then
  for _,h in pairs(EM.team) do
   if E.isAlive(h) and (not h.GetTeamNumber or h:GetTeamNumber()~=teamNum) then
    if not origin or not maxRange or E.dist2D(origin,E.getPos(h))<=maxRange then
     seen[h]=true
     out[#out+1]=h
    end
   end
  end
 end
 if FindUnitsInRadius then
  local r=maxRange or FIND_UNITS_EVERYWHERE
  local o=origin and E.toVector(origin) or Vector(0,0,0)
  local found=FindUnitsInRadius(teamNum,o,nil,r,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_NONE,FIND_CLOSEST,false)
  for _,h in ipairs(found or {}) do
   if E.isAlive(h) and h:IsRealHero() and not seen[h] then
    seen[h]=true
    out[#out+1]=h
   end
  end
 end
 return out
end

function E.findNearestHero(u,maxRange)
 local teamNum=u.GetTeamNumber and u:GetTeamNumber() or DOTA_TEAM_BADGUYS
 local origin=E.getPos(u)
 local heroes=E.findOpposingHeroes(teamNum,origin,maxRange)
 local best,bestD=nil,math.huge
 for _,h in ipairs(heroes) do
  local d=E.dist2D(origin,E.getPos(h))
  if d<bestD then bestD=d best=h end
 end
 return best,bestD
end

function E.findUnitByKind(ctx,kind)
 if E.isAlive(ctx.targetUnit) and (ctx.targetUnit.wc==kind or ctx.targetUnit.wcTestKind==kind) then
  return ctx.targetUnit
 end
 for _,u in ipairs((ctx.tools and ctx.tools.spawnedUnits) or {}) do
  if E.isAlive(u) and (u.wc==kind or u.wcTestKind==kind) then return u end
 end
 for _,u in ipairs((ctx.arena and ctx.arena.foes) or {}) do
  if E.isAlive(u) and u.wc==kind then return u end
 end
 return nil
end

function E.applySmoothKnockback(bucket,source,victim,fromPos,distance,duration)
 if not E.isAlive(victim) then return end
 if victim.IsInvulnerable and victim:IsInvulnerable() then return end
 local okX,X=pcall(require,"winter.pack_common")
 local startPos=E.getPos(victim)
 local dir=E.flatDir(fromPos,startPos)
 local dest={x=startPos.x+dir.x*distance,y=startPos.y+dir.y*distance,z=startPos.z}
 if okX and X and X.lock and X.safe and X.release then
  local m=X.lock(source,nil,victim,duration)
  if not m then return end
  local targetVec=X.safe(victim,E.toVector(startPos),E.toVector(dest))
  local p0=E.toVector(startPos)
  local t0=E.now()
  E.scheduleTimer(bucket,0,function()
   if not E.isAlive(victim) or not E.isValid(m) then return nil end
   local frac=math.min(1,(E.now()-t0)/math.max(0.05,duration))
   local cur=E.groundPos(p0+(targetVec-p0)*frac,victim)
   if victim.SetAbsOrigin then victim:SetAbsOrigin(cur) end
   if frac<1 then return 0.03 end
   return nil
  end,function() X.release(victim,m) end)
 elseif victim.SetAbsOrigin then
  local gp=E.groundPos(dest,victim)
  victim:SetAbsOrigin(gp)
  if FindClearSpaceForUnit then FindClearSpaceForUnit(victim,gp,true) end
 end
end

function E.isAiPaused(u)
 local okA,A=pcall(require,"winter.arena")
 if okA and A and A.aiPaused then return true end
 return u and u.wcAiPaused==true
end

return E
