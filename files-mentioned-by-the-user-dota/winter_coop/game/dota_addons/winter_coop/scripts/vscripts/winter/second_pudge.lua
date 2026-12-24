local X=require("winter.pack_common")
local C=require("winter.second_cfg").pudge
local P={}
wc_reverse_hook=class({})
function wc_reverse_hook:GetCastRange(p,u) return self:GetCaster():FindAbilityByName("pudge_meat_hook"):GetCastRange(p,u) end
function wc_reverse_hook:GetCooldown(l) return self:GetCaster():FindAbilityByName("pudge_meat_hook"):GetCooldown(l) end
function wc_reverse_hook:OnSpellStart()
 local h=self:GetCaster()
 local o=h:FindAbilityByName("pudge_meat_hook")
 local forced=h.wcForceHook h.wcForceHook=nil
 if not forced and not self:ShouldAltCast() then
  X.log("NATIVE_HOOK",h,nil,self:GetCursorPosition())
  o:OnSpellStart()
  return
 end
 local start=h:GetAbsOrigin()
 local dir=self:GetCursorPosition()-start dir.z=0
 dir=dir:Normalized()
 local speed=o:GetSpecialValueFor("hook_speed")
 local width=o:GetSpecialValueFor("hook_width")
 local limit=self:GetCastRange(start,nil)+h:GetCastRangeBonus()
 local chain=X.particle("hook",nil,nil,h)
 local pm=ParticleManager
 local hand=h:ScriptLookupAttachment("attach_weapon_chain_rt")
 if hand and hand>0 then
  pm:SetParticleControlEnt(chain,0,h,PATTACH_POINT_FOLLOW,"attach_weapon_chain_rt",start,true)
 else pm:SetParticleControlEnt(chain,0,h,PATTACH_ABSORIGIN_FOLLOW,"",start,true) end
 pm:SetParticleControl(chain,2,Vector(speed,limit,width))
 pm:SetParticleControl(chain,3,Vector(60,0,0))
 pm:SetParticleControl(chain,7,Vector(1,0,0))
 local tip=start
 local target,lock,back
 local last=X.now()
 h:EmitSound("Hero_Pudge.AttackHookExtend")
 X.timer(h,0,function()
  if not X.live(h) or h:IsHexed() then return end
  local t=X.now() local dt=math.min(.1,t-last) last=t
  local p=h:GetAbsOrigin()
  if target then
   if h:HasModifier("modifier_stunned") or not X.live(target) or target.wcInside or not X.valid(lock) or h:IsCurrentlyHorizontalMotionControlled() or h:IsCurrentlyVerticalMotionControlled() or t>back then return end
   tip=target:GetAbsOrigin()
   local delta=tip-p delta.z=0
   local dist=delta:Length2D()
   if dist>C.stop then
    dir=delta:Normalized()
    local step=math.min(dist-C.stop,C.pull*dt)
    local q=X.safe(h,p,p+dir*step)
    if step>1 and (q-p):Length2D()<1 then X.log("HOOK_BLOCK",h,target,p) return end
    h:SetAbsOrigin(q) h:SetForwardVector(dir)
   end
   if (tip-h:GetAbsOrigin()):Length2D()<=C.stop+8 then
    X.pop("hookhit",nil,nil,target) h:EmitSound("Hero_Pudge.Hook.Landed")
    X.log("HOOK_IMPACT",h,target,h:GetAbsOrigin())
    for _,v in ipairs(X.all(h,tip,C.impact,true)) do
     local from=v:GetAbsOrigin()
     if v~=h and (v.winterFoe or v:IsRealHero()) and (v==target or (from-h:GetAbsOrigin()):Normalized():Dot(dir)>C.cone) then
      if v.winterFoe then X.hurt(h,self,v,C.bonus) end
      if X.live(v) and not v.boss then
       X.arc(h,self,v,X.safe(v,from,from+dir*C.push),C.time,95,function(q) X.log("HOOK_PUSH",h,v,from,q) end)
      end
     end
    end
    return
   end
  elseif back then
   local d=p-tip
   if d:Length2D()<=dt*speed+5 then return end
   tip=tip+d:Normalized()*speed*dt
  else
   local prev=tip
   tip=start+dir*math.min(limit,(tip-start):Length2D()+speed*dt)
   for _,v in ipairs(FindUnitsInLine(h:GetTeamNumber(),prev,tip,nil,width,DOTA_UNIT_TARGET_TEAM_BOTH,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,0)) do
    if v~=h and (v.winterFoe or v:IsRealHero()) and not v.wcInside then
     target=v tip=v:GetAbsOrigin()
     lock=X.lock(h,self,h,C.flightLimit) back=t+C.flightLimit
     h:EmitSound("Hero_Pudge.AttackHookRetract")
     if v.winterFoe then
      local dealt=ApplyDamage({victim=v,attacker=h,ability=self,damage=o:GetSpecialValueFor("damage"),damage_type=DAMAGE_TYPE_PURE})
      X.log("HOOK_HIT",h,v,dealt)
     end
     break
    end
   end
   if not target and (tip-start):Length2D()>=limit-1 then back=true end
  end
  pm:SetParticleControl(chain,1,tip+Vector(0,0,90))
  return .02
 end,function()
  X.cut(chain)
  if lock then X.release(h,lock) end
  if X.valid(h) then h:StopSound("Hero_Pudge.AttackHookExtend") h:StopSound("Hero_Pudge.AttackHookRetract") end
 end)
end
modifier_wc_inside=class({})
function modifier_wc_inside:IsPurgable() return false end
function modifier_wc_inside:CheckState()
 return {[MODIFIER_STATE_OUT_OF_GAME]=true,[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_NO_HEALTH_BAR]=true}
end
local function detach(list,u)
 for i=#list,1,-1 do if list[i]==u then table.remove(list,i) end end
end
function P.eat(m,u,a)
 local h=m.h
 m.belly=m.belly or {}
 if not X.live(u) or not X.ordinary(u) or u.wcInside or #m.belly>=C.slots or u:HasModifier("modifier_wc_flight") then return end
 local mod=u:AddNewModifier(h,a,"modifier_wc_inside",{})
 if not mod then return end
 u.wcInside=true u:AddNoDraw()
 detach(m.arena.units,u) detach(m.arena.foes,u)
 table.insert(m.belly,{u=u,at=X.now()+C.digest,a=a})
 h:EmitSound("Hero_Pudge.Swallow") X.pop("hookhit",nil,nil,h)
 X.log("SWALLOW",h,u,#m.belly)
 X.timer(h,.08,function() if X.valid(u) and h:IsChanneling() and u.wcInside then h:InterruptChannel() end end)
end
function P.empty(m,reason)
 local h=m.h
 for i=#(m.belly or {}),1,-1 do
  local b=m.belly[i] local u=b.u
  if reason or not X.live(u) or X.now()>=b.at then
   table.remove(m.belly,i)
   if X.valid(u) then
    u.wcInside=nil u:RemoveModifierByName("modifier_wc_inside") u:RemoveNoDraw()
    if reason=="cleanup" then X.remove(u)
    elseif X.live(u) then
     FindClearSpaceForUnit(u,h:GetAbsOrigin()+Vector(80*i,50,0),true)
     if not reason then
      u:Kill(b.a,h)
      if not X.live(u) then
       m:SetStackCount(m:GetStackCount()+C.str) h:CalculateStatBonus(true)
       X.log("DIGEST",h,u,m:GetStackCount())
      end
     end
     table.insert(m.arena.units,u)
     if X.live(u) then table.insert(m.arena.foes,u) X.log("SPIT",h,u,reason) end
    end
   end
  end
 end
end
function P.tick(m)
 local h=m.h
 if m.belly then P.empty(m,not h:IsAlive() and "death" or nil) end
 local t=X.now()
 if t<(m.nextGas or -100) then return end
 m.nextGas=t+C.tick
 local a=h:FindAbilityByName("pudge_rot")
 m.gas=m.gas or {}
 -- R7 §17.3.3: Rot Gift 2 — passive permanent aura around Pudge (damages/slows foes, no self-damage)
 -- + active gas push forward (13s CD [П]) leaving ONE enlarged stationary cloud (~6s, slows allies without dmg).
 if a and a:GetLevel()>0 and h:IsAlive() and m.on[2]==1 then
  local p=h:GetAbsOrigin()
  local auraR=math.max(250,a:GetSpecialValueFor("rot_radius") or 250)
  local rotDps=math.max(30,a:GetSpecialValueFor("rot_damage") or 60)
  for _,u in ipairs(X.all(h,p,auraR)) do
   if u.winterFoe and X.live(u) then
    X.hurt(h,a,u,rotDps*C.tick)
    u:AddNewModifier(h,a,"modifier_pudge_rot_slow",{duration=0.4})
   end
  end
  if a:GetToggleState() then
   a:ToggleAbility()
   if t>=(m.rotPushReadyAt or 0) then
    m.rotPushReadyAt=t+13.0 -- [П] 12-15s CD
    local cloudDur=6.0 -- R7 §17.3.3 ~6s stationary enlarged cloud
    local cloudR=math.max(380,C.radius*1.35)
    local fx=X.particle("rot",p,cloudR)
    table.insert(m.gas,{p=p,r=cloudR,at=t+cloudDur,epoch=X.epoch})
    X.timer(h,cloudDur,function() end,function() X.cut(fx) end)
    -- Push Pudge forward via gas burst
    local fwd=h:GetForwardVector() fwd.z=0
    if fwd:Length2D()>0.1 then
     local dest=X.safe(h,p,p+fwd:Normalized()*420)
     X.arc(h,a,h,dest,0.32,75,function() end)
    end
    h:EmitSound("Hero_Pudge.Rot")
    X.log("ROT_GAS_PUSH",h,nil,p)
   end
  end
 end
 local seen={}
 for i=#m.gas,1,-1 do
  local c=m.gas[i]
  if t>=c.at or c.epoch~=X.epoch then table.remove(m.gas,i)
  else
   for _,u in ipairs(X.all(h,c.p,C.radius,true)) do
    if u~=h and (u.winterFoe or u:IsRealHero()) and (seen[u] or 0)<C.overlap then
     seen[u]=(seen[u] or 0)+1
     local friend=u:GetTeamNumber()==h:GetTeamNumber()
     u:AddNewModifier(h,a,"modifier_wc_gas",{duration=C.tick+.15,slow=friend and -C.slow/2 or -C.slow})
     if not friend then X.hurt(h,a,u,C.dps[a:GetLevel()]*C.tick) end
    end
   end
  end
 end
end
return P
