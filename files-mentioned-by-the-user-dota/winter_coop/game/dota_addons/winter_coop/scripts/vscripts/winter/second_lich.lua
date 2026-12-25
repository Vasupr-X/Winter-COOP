local X=require("winter.pack_common")
local C=require("winter.second_cfg").lich
local L={}
local function legal(h,u)
 return X.live(h) and X.live(u) and not u.wcInside and u~=h and (u.winterFoe or (u:IsRealHero() and u:GetTeamNumber()==h:GetTeamNumber()))
end
wc_snow=class({})
function wc_snow:CastFilterResultTarget(u)
 local h=self:GetCaster()
 if not X.valid(u) or u==h then return UF_FAIL_CUSTOM end
 if IsServer() and (not legal(h,u) or u.boss or (u.captain and not C.allowCaptain)) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function wc_snow:GetCustomCastErrorTarget(u)
 if X.valid(u) and u.boss then return "Нельзя выбрать босса" end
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
 if u.boss or (u.captain and not C.allowCaptain) then
  self:EndCooldown()
  local mc=self.GetManaCost and self:GetManaCost(math.max(0,(self.GetLevel and self:GetLevel() or 1)-1)) or 0
  if mc>0 and not h:HasModifier("modifier_wc_blue") then h:GiveMana(mc) end
  X.log("SNOW_REJECT",h,u,u.boss and "boss" or "captain")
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
  if held[v] or not v.winterFoe or v.boss or v.wcInside or (v.captain and not C.allowCaptain) then return end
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
function L.finish(h)
 local s=h.wcOrbit
 if not s then return end
 h.wcOrbit=nil
 detach(s) X.cut(s.fx) X.cut(s.trail) X.cut(s.core) X.cut(s.ring) X.remove(s.orbModel)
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
 if h:IsAlive() then FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true) end
 X.log("ORBIT_END",h,nil,h:GetAbsOrigin())
end
function wc_jump:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local s=h.wcOrbit
 if not s or not s.arrived or s.left<1 or not legal(h,u) or s.target==u then return end
 detach(s) s.left=s.left-1 s.target=u s.arrived=nil
 self:SetActivated(false)
 h:EmitSound("Hero_Lich.ChainFrost")
end
function wc_orbit:OnSpellStart()
 local h,u=self:GetCaster(),self:GetCursorTarget()
 local o=h:FindAbilityByName("lich_chain_frost")
 local s={target=u,left=o:GetSpecialValueFor("jumps"),jumps=0,lastCenter=u:GetAbsOrigin()}
 h.wcOrbit=s
 local ok,msg=pcall(panel,h,s)
 if not ok then L.finish(h) print("[WC] ERROR panel "..tostring(msg)) return end
 -- R7 §17.3.13: Visible glowing ice sphere model representing Lich while orbiting!
 s.orbModel=CreateUnitByName("npc_wc_ball",h:GetAbsOrigin(),false,nil,nil,h:GetTeamNumber())
 if X.valid(s.orbModel) then
  s.orbModel:AddNewModifier(h,self,"modifier_wc_sticky_visual",{})
  s.orbModel:SetModelScale(0.85)
  s.orbModel:SetRenderColor(115,215,255)
 end
 local last=X.now() local flight=0
 X.timer(h,0,function()
  local target=s.target
  if h.wcOrbit~=s or not X.live(h) or not h:HasModifier("modifier_wc_orbit") or h:HasModifier("modifier_wc_flight") then return end
  local t=X.now() local dt=t-last last=t
  local p=h:GetAbsOrigin()
  -- R7 §17.3.13: If current target died, orbit smoothly around its death location preserving manual next-target cast!
  local center=s.lastCenter or p
  if not legal(h,target) then
   if s.left<=0 then return end
   if s.target then
    detach(s)
    s.target=nil
    flight=s.jumps
    s.arrived=s.arrived or t
    s.jump:SetActivated(true)
   end
   local angle=(t-(s.arrived or t))*C.rotation
   p=center+Vector(math.cos(angle),math.sin(angle),0)*C.orbit
  else
   center=target:GetAbsOrigin()
   s.lastCenter=center
   if not s.arrived then
    local delta=center-p
    local speed=o:GetSpecialValueFor(s.jumps==0 and "initial_projectile_speed" or "projectile_speed")
    if flight==s.jumps then
     flight=flight+1
     ProjectileManager:CreateTrackingProjectile({Source=h,Target=target,Ability=self,EffectName=X.fx.orb,iMoveSpeed=speed,bDodgeable=false,bProvidesVision=false,vSourceLoc=p+Vector(0,0,110)})
    end
    if delta:Length2D()<=speed*dt+15 then
     p=center s.arrived=t s.jumps=s.jumps+1
     h:SetAbsOrigin(p)
     X.pop("orbHit",center,150)
     target:EmitSound(target:IsRealHero() and "Hero_Lich.ChainFrostImpact.Hero" or "Hero_Lich.ChainFrostImpact.Creep")
     if target.winterFoe then X.hurt(h,self,target,o:GetSpecialValueFor("damage")+(s.jumps-1)*o:GetSpecialValueFor("bonus_jump_damage")) end
     X.log("ORBIT_TARGET",h,target,s.jumps,s.left)
     if s.left<=0 then return end
     if not X.live(target) then return .02 end
     s.buff=target:AddNewModifier(h,self,"modifier_wc_satellite",{})
     s.jump:SetActivated(true)
    else p=p+delta:Normalized()*speed*dt end
   else
    local angle=(t-s.arrived)*C.rotation
    p=center+Vector(math.cos(angle),math.sin(angle),0)*C.orbit*math.min(1,(t-s.arrived)*5)
   end
  end
  local world=p+Vector(0,0,110)
  if X.valid(s.orbModel) then s.orbModel:SetAbsOrigin(world) end
  for _,id in ipairs({s.core,s.ring}) do
   ParticleManager:SetParticleControl(id,0,world)
   ParticleManager:SetParticleControlForward(id,0,(p-h:GetAbsOrigin()):Normalized())
  end
  ParticleManager:SetParticleControl(s.trail,0,h:GetAbsOrigin()+Vector(0,0,110))
  ParticleManager:SetParticleControl(s.trail,1,p+Vector(0,0,110))
  h:SetAbsOrigin(p)
  ParticleManager:SetParticleControl(s.fx,0,p+Vector(0,0,110))
  ParticleManager:SetParticleControl(s.fx,1,p+Vector(0,0,115))
  return .02
 end,function() if X.valid(h) and h.wcOrbit==s then L.finish(h) end end)
 h:AddNewModifier(h,self,"modifier_wc_orbit",{})
 h:AddNoDraw() require("winter.wardrobe").hide(h,true)
 s.fx=X.particle("orb",h:GetAbsOrigin()+Vector(0,0,110))
 s.core=X.particle("iceCore",h:GetAbsOrigin()) s.ring=X.particle("iceRing",h:GetAbsOrigin())
 s.trail=X.particle("orb",h:GetAbsOrigin()+Vector(0,0,110))
 h:EmitSound("Hero_Lich.ChainFrost") h:EmitSound("Hero_Lich.ChainFrostLoop")
end
return L