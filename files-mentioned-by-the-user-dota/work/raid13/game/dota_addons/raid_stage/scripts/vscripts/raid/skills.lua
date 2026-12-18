local function active(c)
 local g=GameRules.RaidEffects
 return g and g.player.phase=="fight" and g.hero==c and c:IsAlive() and not g.loading and g
end
local function flat(x)
 local a=Vector(x.x,x.y,0)
 if a:Length2D()<1 then return Vector(1,0,0) end
 return a:Normalized()
end
local function slide(u,dir,n,t,height,done)
 local x=u:GetAbsOrigin()
 local start=GameRules:GetGameTime()
 local g=GameRules.RaidEffects
 local token=g.token
 local last=x
 u:AddNewModifier(u,nil,"modifier_stunned",{duration=t})
 u:SetContextThink("raid_motion",function()
  if not u:IsAlive() or token~=g.token or not active(g.hero) then
   if u:IsAlive() then FindClearSpaceForUnit(u,u:GetAbsOrigin(),true) end
   return nil
  end
  local s=math.min(1,(GameRules:GetGameTime()-start)/t)
  local p=GetGroundPosition(x+dir*(n*s),u)
  if (p-g.center):Length2D()<1410 and GridNav:IsTraversable(p) and not GridNav:IsBlocked(p) then last=p end
  u:SetAbsOrigin(last+Vector(0,0,4*height*s*(1-s)))
  if s<1 then return 0.02 end
  FindClearSpaceForUnit(u,last,true)
  if done then done() end
 end,0)
end

raid_reverse_hook=class({})
function raid_reverse_hook:OnSpellStart()
 local c=self:GetCaster()
 local g=active(c)
 if not g then return end
 local dir=flat(self:GetCursorPosition()-c:GetAbsOrigin())
 local from=c:GetAbsOrigin()
 c:EmitSound("Hero_Pudge.AttackHookExtend")
 local fx=ParticleManager:CreateParticle("particles/units/heroes/hero_pudge/pudge_meathook.vpcf",PATTACH_ABSORIGIN_FOLLOW,c)
 ParticleManager:SetParticleControlEnt(fx,0,c,PATTACH_ABSORIGIN_FOLLOW,"attach_hitloc",from,true)
 ParticleManager:SetParticleControl(fx,2,Vector(1500,1300,0))
 local token=g.token
 local start=GameRules:GetGameTime()
 local released=false
 local function release()
  if released then return end
  released=true
  ParticleManager:DestroyParticle(fx,true) ParticleManager:ReleaseParticleIndex(fx)
 end
 GameRules:GetGameModeEntity():SetContextThink(DoUniqueString("release_hook"),function() release() end,2)
 c:SetContextThink("raid_hook",function()
  if not active(c) or g.token~=token then release() return end
  local len=math.min(1300,(GameRules:GetGameTime()-start)*1500)
  ParticleManager:SetParticleControl(fx,1,from+dir*len+Vector(0,0,80))
  local target,best=nil,9999
  for u in pairs(g.enemies) do
   if g.valid(u) then
    local v=u:GetAbsOrigin()-from
    local d=v.x*dir.x+v.y*dir.y
    if d>=0 and d<=len+85 and d<best and (v-dir*d):Length2D()<=120 then target,best=u,d end
   end
  end
  if target then
   local delta=target:GetAbsOrigin()-c:GetAbsOrigin()
   local direction=flat(delta)
   c:SetForwardVector(direction)
   c:EmitSound("Hero_Pudge.AttackHookRetract")
   slide(c,direction,math.max(0,delta:Length2D()-95),math.max(0.1,delta:Length2D()/1800),45,function()
    release()
    local origin=c:GetAbsOrigin()
    local group={}
    for u,e in pairs(g.enemies) do
     if g.valid(u) then
      local v=u:GetAbsOrigin()-origin
      local d=v:Length2D()
      local dot=v.x*direction.x+v.y*direction.y
      if d<=320 and ((d<1 and u==target) or (d>=1 and dot>=d*0.707107)) then
       group[#group+1]={unit=u,boss=e.kind=="brute"}
      end
     end
    end
    if #group>0 then c:EmitSound("n_creep_OgreBruiser.Smash.Stun") end
    for _,entry in ipairs(group) do
     local u=entry.unit
     if u==target then g.hurt(c,u,({140,220,300,380})[self:GetLevel()],0.3) end
     if g.valid(u) and not entry.boss then slide(u,direction,500,0.35,100) end
    end
   end)
   -- The hero may die before reaching the target.
   return nil
  end
  if len>=1300 then release() return end
  return 0.025
 end,0)
end
raid_finger=class({})
function raid_finger:OnSpellStart()
 local c=self:GetCaster() local g=active(c)
 if not g then return end
 local dir=flat(self:GetCursorPosition()-c:GetAbsOrigin())
 local base=({525,725,925})[self:GetLevel()]+(g.player.charges or 0)*40
 for u,e in pairs(g.enemies) do
  if g.valid(u) then
   local delta=u:GetAbsOrigin()-c:GetAbsOrigin()
   local d=flat(delta)
   if delta:Length2D()<=890 and dir.x*d.x+dir.y*d.y>=0.707 then
    local fx=ParticleManager:CreateParticle("particles/units/heroes/hero_lion/lion_spell_finger_of_death.vpcf",PATTACH_ABSORIGIN_FOLLOW,c)
    ParticleManager:SetParticleControlEnt(fx,1,u,PATTACH_ABSORIGIN_FOLLOW,"attach_hitloc",u:GetAbsOrigin(),true)
    ParticleManager:ReleaseParticleIndex(fx)
    g.hurt(c,u,base)
    if e.captain and not g.valid(u) and not e.counted then
     e.counted=true g.player.charges=(g.player.charges or 0)+1
     g.say("Конус • зарядов "..g.player.charges)
    end
   end
  end
 end
 slide(c,dir*-1,330,0.26,75)
end
raid_frog=class({})
function raid_frog:OnSpellStart()
 local c=self:GetCaster() local g=active(c)
 if not g then return end
 local delta=self:GetCursorPosition()-c:GetAbsOrigin()
 c:AddNewModifier(c,self,"modifier_raid_frog",{duration=0.46})
 slide(c,flat(delta),math.min(800,delta:Length2D()),0.44,235,function()
  c:Heal(180,self)
 end)
end
