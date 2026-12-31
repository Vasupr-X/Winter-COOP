-- Shared runtime helpers for normal encounters (timers, VFX/SFX lifecycle, smooth projectiles & knockback).
-- Guarantees deterministic cleanup via EncounterManager and zero duplicate timers/particles.
local E={}

E._liveParticles=E._liveParticles or {}
E._cutUnregistered=E._cutUnregistered or {}
E._sessions=E._sessions or {}
E._busySeq=E._busySeq or 0

function E.now()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

function E.isValid(u)
 return u~=nil and (not u.IsNull or not u:IsNull())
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

function E.ensureSession(sessionKey)
 local key=sessionKey or "default"
 local s=E._sessions[key]
 if not s then
  s={key=key,particles={},sounds={},timers={},units={}}
  E._sessions[key]=s
 end
 return s
end

function E.trackSessionParticle(sessionKey,id)
 if id==nil or id==false then return nil end
 local key=sessionKey or "default"
 local s=E.ensureSession(key)
 s.particles[id]=true
 E._cutUnregistered[id]=nil
 if E._liveParticles[id] then
  E._liveParticles[id].session=key
 else
  E._liveParticles[id]={session=key}
 end
 return id
end

function E.trackSessionSound(sessionKey,soundName,unit)
 if not soundName or not E.isValid(unit) then return nil end
 local key=sessionKey or "default"
 local s=E.ensureSession(key)
 local rec={sound=soundName,unit=unit,session=key,stopped=false}
 s.sounds[rec]=true
 return rec
end

function E.registerSessionUnit(sessionKey,unit)
 if not E.isValid(unit) then return nil end
 local s=E.ensureSession(sessionKey)
 s.units[unit]=true
 return unit
end

function E.stopTrackedSound(rec)
 if not rec or rec.stopped then return false end
 rec.stopped=true
 if rec.session and E._sessions[rec.session] then
  E._sessions[rec.session].sounds[rec]=nil
 end
 return E.stopSound(rec.sound,rec.unit)
end

function E.clearSession(sessionKey,immediate)
 local key=sessionKey or "default"
 local s=E._sessions[key]
 if not s then return end
 -- 1. Cancel timers first so callbacks cannot spawn replacement FX/sounds.
 local timers={}
 for fn in pairs(s.timers) do timers[#timers+1]=fn end
 s.timers={}
 for i=1,#timers do pcall(timers[i]) end
 -- 2. Destroy tracked persistent particles once (idempotent via E.cutParticle).
 local fxIds={}
 for id in pairs(s.particles) do fxIds[#fxIds+1]=id end
 s.particles={}
 local imm=(immediate~=false)
 for i=1,#fxIds do E.cutParticle(fxIds[i],imm) end
 -- 3. Stop tracked looping sounds via both unit:StopSound and StopSoundOn.
 local snds={}
 for rec in pairs(s.sounds) do snds[#snds+1]=rec end
 s.sounds={}
 for i=1,#snds do E.stopTrackedSound(snds[i]) end
 -- 4. Clear unit references tracked in session.
 s.units={}
end

function E.clearAllSessions(immediate)
 local keys={}
 for k in pairs(E._sessions) do keys[#keys+1]=k end
 for i=1,#keys do E.clearSession(keys[i],immediate) end
end

function E.acquireBusy(u,tag)
 if not E.isValid(u) then return nil end
 E._busySeq=(E._busySeq or 0)+1
 local tok=(tag or "wc").."_"..E._busySeq
 u.wcBusyToken=tok
 u.wcBusy=true
 return tok
end

function E.releaseBusy(u,tok)
 if not E.isValid(u) then return end
 if tok==nil or u.wcBusyToken==tok then
  u.wcBusyToken=nil
  u.wcBusy=false
 end
end

function E.createParticle(path,pos,owner,radius,sessionKey)
 if not ParticleManager or not path then return nil end
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if id==nil or id==false then return nil end
 if not owner and pos then ParticleManager:SetParticleControl(id,0,E.toVector(pos)) end
 if radius then ParticleManager:SetParticleControl(id,1,Vector(radius,radius,radius)) end
 E._cutUnregistered[id]=nil
 E._liveParticles[id]={path=path,owner=owner,session=sessionKey}
 if sessionKey then
  local s=E.ensureSession(sessionKey)
  s.particles[id]=true
 end
 return id
end

function E.popParticle(path,pos,owner,radius)
 if not ParticleManager or not path then return nil end
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if id==nil or id==false then return nil end
 if not owner and pos then ParticleManager:SetParticleControl(id,0,E.toVector(pos)) end
 if radius then ParticleManager:SetParticleControl(id,1,Vector(radius,radius,radius)) end
 ParticleManager:ReleaseParticleIndex(id)
 return id
end

-- Idempotent destroy + release: safe on nil, false, or already-destroyed handles.
-- Prevents double-destroy / double-release while resetting tracking on recycled IDs in E.createParticle.
function E.cutParticle(id,immediate)
 if id==nil or id==false or not ParticleManager then return false end
 local rec=E._liveParticles[id]
 if rec then
  E._liveParticles[id]=nil
  if rec.session and E._sessions[rec.session] then
   E._sessions[rec.session].particles[id]=nil
  end
  E._cutUnregistered[id]=true
 elseif E._cutUnregistered[id] then
  return false
 else
  E._cutUnregistered[id]=true
 end
 local imm=(immediate==true)
 local ok=pcall(function()
  ParticleManager:DestroyParticle(id,imm)
  ParticleManager:ReleaseParticleIndex(id)
 end)
 return ok
end

function E.playSound(soundName,unit,pos,sessionKey,trackLoop)
 if not soundName then return nil end
 if E.isValid(unit) and unit.EmitSound then
  pcall(function() unit:EmitSound(soundName) end)
  if trackLoop and sessionKey then
   return E.trackSessionSound(sessionKey,soundName,unit)
  end
  return nil
 elseif EmitSoundOnLocationWithCaster and pos and not trackLoop then
  pcall(function() EmitSoundOnLocationWithCaster(E.toVector(pos),soundName,unit) end)
 end
 return nil
end

function E.stopSound(soundName,unit)
 if not soundName or not E.isValid(unit) then return false end
 local stopped=false
 if unit.StopSound then
  pcall(function() unit:StopSound(soundName) end)
  stopped=true
 end
 if StopSoundOn then
  pcall(StopSoundOn,soundName,unit)
  stopped=true
 end
 return stopped
end

function E.scheduleTimer(bucket,delay,fn,finish,sessionKey)
 local cancelled=false
 local sess=sessionKey and E.ensureSession(sessionKey) or nil
 local cancel
 cancel=function()
  cancelled=true
  if bucket then bucket[cancel]=nil end
  if sess then sess.timers[cancel]=nil end
 end
 if bucket then bucket[cancel]=true end
 if sess then sess.timers[cancel]=true end
 local EM=E.getEM()
 if EM and EM:getState() and EM:getState().active then
  EM:trackTimer(cancel)
 end
 if not GameRules or not GameRules.GetGameModeEntity then return cancel end
 GameRules:GetGameModeEntity():SetContextThink(DoUniqueString("wc_enc"),function()
  if cancelled then
   if bucket then bucket[cancel]=nil end
   if sess then sess.timers[cancel]=nil end
   if finish then pcall(finish,true) end
   return nil
  end
  if GameRules:IsGamePaused() then return 0.03 end
  local ok,nextDelay=pcall(fn)
  if not ok then
   print("[WC][EncCommon] timer error: "..tostring(nextDelay))
   if bucket then bucket[cancel]=nil end
   if sess then sess.timers[cancel]=nil end
   if finish then pcall(finish,true) end
   return nil
  end
  if nextDelay then return nextDelay end
  if bucket then bucket[cancel]=nil end
  if sess then sess.timers[cancel]=nil end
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
   if E.isAlive(h) and (not h.GetTeamNumber or h:GetTeamNumber()~=teamNum) and not (h.IsInvulnerable and h:IsInvulnerable()) and not (h.IsOutOfGame and h:IsOutOfGame()) then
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

function E.precache(ctx,assets)
 if not ctx then return end
 if assets then
  for _,u in ipairs(assets.units or {}) do
   if PrecacheUnitByNameSync then PrecacheUnitByNameSync(u,ctx) end
  end
  for _,m in pairs(assets.models or {}) do
   if PrecacheResource then PrecacheResource("model",m,ctx) end
  end
  for _,p in pairs(assets.particles or {}) do
   if PrecacheResource then PrecacheResource("particle",p,ctx) end
  end
  for _,s in ipairs(assets.soundfiles or {}) do
   if PrecacheResource then PrecacheResource("soundfile",s,ctx) end
  end
 else
  if PrecacheResource then
   PrecacheResource("particle","particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",ctx)
  end
 end
end

return E
