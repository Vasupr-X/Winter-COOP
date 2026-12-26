local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local C=require("winter.second_cfg").lich
local L={}
if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_lich_orbit","winter/modifier_wc_lich_orbit",LUA_MODIFIER_MOTION_HORIZONTAL or 1)
end
-- VPK-present in auto-7052/vpk_paths.txt; exact CP semantics UNVERIFIED_IN_LOCAL_CATALOG (L3).
X.fx.orbMarker=X.fx.orbMarker or "particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker_model.vpcf"
X.fx.orbRing=X.fx.orbRing or "particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker_ring.vpcf"
X.fx.orbGlow=X.fx.orbGlow or "particles/units/heroes/hero_lich/lich_ambient_ball_glow.vpcf"
X.fx.orbTrail=X.fx.orbTrail or "particles/units/heroes/hero_lich/lich_chain_frost_trail.vpcf"
X.fx.iceCore=X.fx.iceCore or "particles/units/heroes/hero_lich/lich_chain_frost_c.vpcf"
X.fx.iceRing=X.fx.iceRing or "particles/units/heroes/hero_lich/lich_chain_frost_rings.vpcf"
local function cutFxField(s,field)
 local id=s and s[field]
 if id then
  s[field]=nil
  X.cut(id)
 end
end
local function clearOrbitFx(s)
 if not s then return end
 cutFxField(s,"orbMarker")
 cutFxField(s,"orbGlow")
 cutFxField(s,"core")
 cutFxField(s,"ring")
 cutFxField(s,"trail")
 cutFxField(s,"targetRing")
 s.prevWorld=nil
end
local function spawnOrbitFx(h,s,target)
 clearOrbitFx(s)
 local world=h:GetAbsOrigin()+Vector(0,0,110)
 s.orbMarker=X.particle("orbMarker",nil,nil,h)
 if s.orbMarker then ParticleManager:SetParticleControl(s.orbMarker,0,world) end
 s.orbGlow=X.particle("orbGlow",world)
 s.core=X.particle("iceCore",world)
 s.ring=X.particle("iceRing",world)
 s.trail=X.particle("orbTrail",world)
 if X.live(target) then
  s.targetRing=X.particle("orbRing",nil,nil,target)
 end
 s.prevWorld=world
end
local function updateOrbitFx(s,p,h)
 local world=p+Vector(0,0,110)
 local prev=s.prevWorld or (h:GetAbsOrigin()+Vector(0,0,110))
 local delta=world-prev
 local fwd=delta:Length2D()>1e-3 and delta:Normalized() or Vector(1,0,0)
 if s.orbMarker then ParticleManager:SetParticleControl(s.orbMarker,0,world) end
 if s.orbGlow then ParticleManager:SetParticleControl(s.orbGlow,0,world) end
 if s.core then
  ParticleManager:SetParticleControl(s.core,0,world)
  ParticleManager:SetParticleControlForward(s.core,0,fwd)
 end
 if s.ring then
  ParticleManager:SetParticleControl(s.ring,0,world)
  ParticleManager:SetParticleControlForward(s.ring,0,fwd)
 end
 if s.trail then
  ParticleManager:SetParticleControl(s.trail,0,prev)
  ParticleManager:SetParticleControl(s.trail,1,world)
 end
 s.prevWorld=world
end
local function legal(h,u)
 return X.live(h) and X.live(u) and not u.wcInside and u~=h and (u.winterFoe or (u:IsRealHero() and u:GetTeamNumber()==h:GetTeamNumber()))
end
local function canSettleClearSpace(u,interrupted)
 if interrupted or not X.live(u) or u.wcGone then return false end
 if u.HasModifier and (u:HasModifier("modifier_pudge_meat_hook") or u:HasModifier("modifier_wc_flight")) then return false end
 if u.IsCurrentlyHorizontalMotionControlled and u:IsCurrentlyHorizontalMotionControlled() then return false end
 if u.IsCurrentlyVerticalMotionControlled and u:IsCurrentlyVerticalMotionControlled() then return false end
 return true
end
wc_snow=class({})
function wc_snow:CastFilterResultTarget(u)
 local h=self:GetCaster()
 if not X.valid(u) or u==h then return UF_FAIL_CUSTOM end
 if IsServer() and (not legal(h,u) or BossImmunity.isBoss(u) or (u.captain and not C.allowCaptain)) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function wc_snow:GetCustomCastErrorTarget(u)
 if X.valid(u) and BossImmunity.isBoss(u) then return "Нельзя выбрать босса" end
 if X.valid(u) and u.captain and not C.allowCaptain then return "Нельзя выбрать капитана" end
 return "Недопустимая цель"
end
function wc_snow:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local o=h:FindAbilityByName("lich_frost_nova")
 local point=h.wcVector h.wcVector=nil
 if not h.wcVectorAt or X.now()-h.wcVectorAt>3 then point=nil end
 if not point and X.live(u) then
  local q=self:GetCursorPosition()
  if (q-u:GetAbsOrigin()):Length2D()>8 then point=q end
 end
 X.log("VECTOR_CAST",h,u,point)
 if not legal(h,u) then return end
 if BossImmunity.isBoss(u) or (u.captain and not C.allowCaptain) then
  self:EndCooldown()
  local mc=self.GetManaCost and self:GetManaCost(math.max(0,(self.GetLevel and self:GetLevel() or 1)-1)) or 0
  if mc>0 and not h:HasModifier("modifier_wc_blue") then h:GiveMana(mc) end
  X.log("SNOW_REJECT",h,u,BossImmunity.isBoss(u) and "boss" or "captain")
  return
 end
 local p=u:GetAbsOrigin()
 if not point or (point-p):Length2D()<1 then
  self:EndCooldown()
  local mc=self.GetManaCost and self:GetManaCost(math.max(0,(self.GetLevel and self:GetLevel() or 1)-1)) or 0
  if mc>0 and not h:HasModifier("modifier_wc_blue") then h:GiveMana(mc) end
  print("[WC] ERROR missing vector order") return
 end
 local d=point-p d.z=0 d=d:Normalized()
 local q=X.safe(u,p,p+d*C.distance)
 local len=(q-p):Length2D()
 local held={}
 local function grab(v)
  if held[v] or not v.winterFoe or BossImmunity.isBoss(v) or v.wcInside or (v.captain and not C.allowCaptain) then return end
  local m=X.lock(h,self,v,len/C.speed+.5)
  if not m then return end
  held[v]=m v:AddNoDraw()
  require("winter.wardrobe").hide(v,true)
  X.log("SNOW_GRAB",h,v)
 end
 grab(u)
 if not held[u] then return end
 local ball=CreateUnitByName("npc_wc_ball",p,false,nil,nil,h:GetTeamNumber())
 local fx
 local start=X.now()
 local pos=p
 local hit=false
 X.timer(h,0,function()
  if not X.live(u) or not X.valid(held[u]) then return end
  local s=math.min(len,(X.now()-start)*C.speed)
  local nextPos=GetGroundPosition(p+d*s,h)
  if GridNav:IsBlocked(nextPos) or not GridNav:IsTraversable(nextPos) then hit=true return end
  pos=nextPos
  if X.valid(ball) then
   ball:SetAbsOrigin(pos+Vector(0,0,85))
   ball:SetAngles(s*.65,VectorToAngles(d).y,0)
  end
  ParticleManager:SetParticleControl(fx,0,pos)
  for _,v in ipairs(X.all(h,pos,C.radius)) do grab(v) end
  for v,m in pairs(held) do if X.live(v) and X.valid(m) then v:SetAbsOrigin(pos) end end
  if s<len then return .02 end
  hit=true
 end,function()
  X.cut(fx) X.remove(ball)
  if X.valid(u) then u:StopSound("Hero_Tusk.Snowball.Loop") end
  local count=0
  for v,m in pairs(held) do
   if X.valid(v) then
    v:RemoveNoDraw() require("winter.wardrobe").hide(v,false)
    local angle=count*2.4 count=count+1
    v:SetAbsOrigin(pos+Vector(math.cos(angle),math.sin(angle),0)*math.min(135,count*18))
    X.release(v,m)
   end
  end
  if hit then
   X.pop("snowend",pos,C.radius) X.pop("nova",pos,C.radius)
   EmitSoundOnLocationWithCaster(pos,"Hero_Tusk.Snowball.ProjectileHit",h)
   X.area(h,self,pos,C.radius,C.damage+(o and o:GetSpecialValueFor("aoe_damage") or 0),C.stun)
  end
  X.log("SNOW_RELEASE",h,nil,count,pos,hit)
 end)
 fx=X.particle("snowroll",p,C.radius)
 if X.valid(ball) then ball:AddNewModifier(h,self,"modifier_wc_sticky_visual",{}) end
 u:EmitSound("Hero_Tusk.Snowball.Cast") u:EmitSound("Hero_Tusk.Snowball.Loop")
end
modifier_wc_orbit=class({})
function modifier_wc_orbit:IsPurgable() return false end
function modifier_wc_orbit:GetTexture() return "lich_chain_frost" end
function modifier_wc_orbit:DeclareFunctions() return {MODIFIER_PROPERTY_MODEL_CHANGE} end
function modifier_wc_orbit:GetModifierModelChange() return "models/heroes/tiny/tiny_01/tiny_empty.vmdl" end
function modifier_wc_orbit:CheckState()
 return {[MODIFIER_STATE_MUTED]=true,[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_INVULNERABLE]=C.invulnerable}
end
modifier_wc_satellite=class({})
local A=modifier_wc_satellite
function A:IsPurgable() return false end
function A:GetTexture() return "lich_chain_frost" end
function A:DeclareFunctions() return {MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function A:friend() return X.valid(self:GetCaster()) and self:GetCaster():GetTeamNumber()==self:GetParent():GetTeamNumber() end
function A:GetModifierIncomingDamage_Percentage() if self:friend() then return -C.resist end end
function A:GetModifierMoveSpeedBonus_Percentage() if not self:friend() then return -C.slow end end
function A:GetModifierAttackSpeedBonus_Constant() if not self:friend() then return -C.slow end end
wc_orbit=class({})
function wc_orbit:GetCooldown(l)
 return self:GetCaster():FindAbilityByName("lich_chain_frost"):GetCooldown(l)
end
function wc_orbit:GetManaCost(l)
 if self:GetCaster():HasModifier("modifier_wc_orbit") then return C.repeatMana end
 return self:GetCaster():FindAbilityByName("lich_chain_frost"):GetManaCost(l)
end
function wc_orbit:GetCastRange(p,u)
 if self:GetCaster():HasModifier("modifier_wc_orbit") then return C.range end
 return self:GetCaster():FindAbilityByName("lich_chain_frost"):GetCastRange(p,u)
end
function wc_orbit:CastFilterResultTarget(u)
 local h=self:GetCaster()
 if u==h or (u:GetTeamNumber()==h:GetTeamNumber() and not u:IsRealHero()) then return UF_FAIL_CUSTOM end
 if IsServer() and (not legal(h,u) or (h.wcOrbit and (not h.wcOrbit.arrived or h.wcOrbit.target==u))) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function wc_orbit:GetCustomCastErrorTarget() return "Выберите другую цель после прилёта" end
wc_jump=class({})
wc_exit=class({})
wc_jump.CastFilterResultTarget=wc_orbit.CastFilterResultTarget
wc_jump.GetCustomCastErrorTarget=wc_orbit.GetCustomCastErrorTarget
function wc_jump:GetCastRange() return C.range end
function wc_exit:OnSpellStart() L.finish(self:GetCaster()) end
local function detach(s)
 if X.valid(s.buff) then s.buff:Destroy() end
 s.buff=nil
 cutFxField(s,"targetRing")
end
local function panel(h,s)
 s.saved={}
 for i=0,5 do
  local a=h:GetAbilityByIndex(i)
  if a then s.saved[i]={a=a,hidden=a:IsHidden(),active=a:IsActivated()} end
 end
 for i,name in ipairs({"wc_jump","wc_exit"}) do
  local a=h:FindAbilityByName(name) or h:AddAbility(name)
  assert(a and s.saved[i-1],"temporary ability")
  a:SetLevel(1)
  h:SwapAbilities(s.saved[i-1].a:GetAbilityName(),name,false,true)
  s.saved[i-1].replacement=name
  a:SetHidden(false)
 end
 for _,slot in pairs(s.saved) do slot.a:SetHidden(true) slot.a:SetActivated(false) end
 s.jump=h:FindAbilityByName("wc_jump")
 s.jump:SetActivated(false)
end
function L.finish(h,reason)
 local s=h.wcOrbit
 if not s then return end
 h.wcOrbit=nil
 local wasInterrupted=(reason=="interrupted" or reason=="motion_controller_rejected" or s.stopReason=="interrupted")
 if X.valid(s.motionMod) then
  if s.motionMod._interrupted then wasInterrupted=true end
  s.motionMod._stopped=true
  s.motionMod:Destroy()
 end
 s.motionMod=nil
 detach(s)
 clearOrbitFx(s)
 h:RemoveModifierByName("modifier_wc_lich_orbit")
 h:RemoveModifierByName("modifier_wc_orbit")
 h:StopSound("Hero_Lich.ChainFrostLoop")
 h:RemoveNoDraw()
 require("winter.wardrobe").hide(h,false)
 for _,slot in pairs(s.saved or {}) do
  if X.valid(slot.a) then
   if slot.replacement then
    h:SwapAbilities(slot.a:GetAbilityName(),slot.replacement,slot.active,false)
    h:FindAbilityByName(slot.replacement):SetHidden(true)
   end
   slot.a:SetHidden(slot.hidden) slot.a:SetActivated(slot.active)
  end
 end
 if canSettleClearSpace(h,wasInterrupted) then FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true) end
 X.log("ORBIT_END",h,nil,h:GetAbsOrigin())
end
function wc_jump:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local s=h.wcOrbit
 if not s or not s.arrived or s.left<1 or not legal(h,u) or s.target==u then return end
 detach(s) clearOrbitFx(s) s.left=s.left-1 s.target=u s.arrived=nil
 self:SetActivated(false)
 h:EmitSound("Hero_Lich.ChainFrost")
end
function wc_orbit:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local o=h:FindAbilityByName("lich_chain_frost")
 local initCenter=u:GetAbsOrigin()
 local s={
  target=u,
  left=o:GetSpecialValueFor("jumps"),
  jumps=0,
  flight=0,
  orbitRadius=C.orbit,
  rotation=C.rotation,
  lastCenter=initCenter,
 }
 h.wcOrbit=s
 local ok,msg=pcall(panel,h,s)
 if not ok then L.finish(h) print("[WC] ERROR panel "..tostring(msg)) return end
 local function stepMotion(dt,t)
  local target=s.target
  if h.wcOrbit~=s or not X.live(h) or not h:HasModifier("modifier_wc_orbit") or h:HasModifier("modifier_wc_flight") then
   s.stopReason="interrupted"
   return false
  end
  local p=h:GetAbsOrigin()
  -- R7 §17.3.13: If current target died, orbit smoothly around its death location preserving manual next-target cast!
  local center=s.lastCenter or p
  if not legal(h,target) then
   if s.left<=0 then
    s.stopReason="no_jumps_left"
    return false
   end
   if s.target then
    detach(s)
    s.target=nil
    s.flight=s.jumps
    s.arrived=s.arrived or t
    s.jump:SetActivated(true)
    if not s.orbMarker then spawnOrbitFx(h,s,nil) end
   end
   local angle=(t-(s.arrived or t))*C.rotation
   p=center+Vector(math.cos(angle),math.sin(angle),0)*C.orbit
   h:SetAbsOrigin(p)
   updateOrbitFx(s,p,h)
   return true
  end
  center=target:GetAbsOrigin()
  s.lastCenter=center
  if not s.arrived then
   -- Single native TrackingProjectile carries the flight visual; zero duplicate particles while flying!
   local delta=center-p
   local speed=o:GetSpecialValueFor(s.jumps==0 and "initial_projectile_speed" or "projectile_speed")
   if speed<=0 then speed=900 end
   if s.flight==s.jumps then
    s.flight=s.flight+1
    ProjectileManager:CreateTrackingProjectile({Source=h,Target=target,Ability=self,EffectName=X.fx.orb,iMoveSpeed=speed,bDodgeable=false,bProvidesVision=false,vSourceLoc=p+Vector(0,0,110)})
   end
   if delta:Length2D()<=speed*dt+15 then
    p=center s.arrived=t s.jumps=s.jumps+1
    h:SetAbsOrigin(p)
    X.pop("orbHit",center,150)
    target:EmitSound(target:IsRealHero() and "Hero_Lich.ChainFrostImpact.Hero" or "Hero_Lich.ChainFrostImpact.Creep")
    if target.winterFoe then X.hurt(h,self,target,o:GetSpecialValueFor("damage")+(s.jumps-1)*o:GetSpecialValueFor("bonus_jump_damage")) end
    X.log("ORBIT_TARGET",h,target,s.jumps,s.left)
    if s.left<=0 then
     s.stopReason="no_jumps_left"
     return false
    end
    if not X.live(target) then return true end
    s.buff=target:AddNewModifier(h,self,"modifier_wc_satellite",{})
    spawnOrbitFx(h,s,target)
    s.jump:SetActivated(true)
   else
    p=p+delta:Normalized()*speed*dt
    h:SetAbsOrigin(p)
   end
   return true
  end
  if not s.orbMarker then spawnOrbitFx(h,s,target) end
  local angle=(t-s.arrived)*C.rotation
  p=center+Vector(math.cos(angle),math.sin(angle),0)*C.orbit*math.min(1,(t-s.arrived)*5)
  h:SetAbsOrigin(p)
  updateOrbitFx(s,p,h)
  return true
 end
 s.stepMotion=stepMotion
 h:AddNewModifier(h,self,"modifier_wc_orbit",{})
 local motionMod=h:AddNewModifier(h,self,"modifier_wc_lich_orbit",{
  radius=C.orbit,
  rotation=C.rotation,
  center_x=initCenter.x,
  center_y=initCenter.y,
  center_z=initCenter.z,
 })
 if motionMod then
  if motionMod._motionRejected then
   L.finish(h,"motion_controller_rejected")
   return
  end
  s.motionMod=motionMod
  if motionMod.BindState then
   motionMod:BindState(s,function(unit,reason) L.finish(unit,reason) end)
  end
 end
 h:AddNoDraw() require("winter.wardrobe").hide(h,true)
 h:EmitSound("Hero_Lich.ChainFrost") h:EmitSound("Hero_Lich.ChainFrostLoop")
 local last=X.now()
 X.timer(h,0,function()
  if h.wcOrbit~=s or not X.live(h) or not h:HasModifier("modifier_wc_orbit") or h:HasModifier("modifier_wc_flight") then return end
  if s.motionMod and not X.valid(s.motionMod) then return end
  local t=X.now() local dt=math.max(0,math.min(0.08,t-last)) last=t
  -- Drive orbit directly ONLY as pure-mock fallback when ApplyHorizontalMotionController isn't active.
  if not (s.motionMod and s.motionMod._motionActive) then
   if stepMotion(dt,t)==false then return end
  end
  return .02
 end,function() if X.valid(h) and h.wcOrbit==s then L.finish(h,s.stopReason) end end)
end
return L