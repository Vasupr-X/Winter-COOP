return function(R)
local X=R.X
local S,F=R.modules.silencer,R.modules.batrider
local cfg=require("winter.complex_cfg")
local vow=R.skill("vow","silencer_glaives_of_wisdom",function(m,a,o,h)
 m.vow=a:GetToggleState()
 if m.vow then
  R.buff(h,h,"vow",-1,a)
 else
  h:RemoveModifierByName("modifier_wc_vow") a:StartCooldown(cfg.silence.cd)
 end
end,"toggle")
local v=R.mod("vow")
function v:GetTexture() return "silencer_global_silence" end
-- Keep the toggle usable: disable the other spell slots only.
function v:OnCreated()
 if not IsServer() then return end
 self.saved={}
 local h=self:GetParent()
 for i=0,5 do
  local a=h:GetAbilityByIndex(i)
  if a and a~=self:GetAbility() and a:IsActivated() and not a:IsPassive() then self.saved[a]=true a:SetActivated(false) end
 end
end
function v:OnDestroy()
 if not IsServer() then return end
 for a in pairs(self.saved or {}) do if X.valid(a) then a:SetActivated(true) end end
 local a=self:GetAbility()
 if X.valid(a) and a:GetToggleState() then a:ToggleAbility() end
end
function S.sync(m,e,h,on)
 if on[2]==0 then h:RemoveModifierByName("modifier_wc_vow") end
 local a=R.swap(m,"vow",on[2]==1)
 local o=h:FindAbilityByName("silencer_glaives_of_wisdom")
 if a and o and a:GetLevel()>o:GetLevel() then o:SetLevel(a:GetLevel()) end
end
function S.land(m,e,h,on)
 if not m.vow or on[2]~=1 or e.attacker~=h or not e.target.winterFoe then return end
 local a=h:FindAbilityByName("silencer_glaives_of_wisdom")
 local seen={}
 local function hit(u,left)
  if not X.live(u) or not X.live(h) then return end
  seen[u]=true
  u:AddNewModifier(h,a,"modifier_winter_mute",{duration=cfg.silence.localTime})
  X.pop("wordhit",nil,nil,u)
  ApplyDamage({victim=u,attacker=h,ability=a,damage_type=DAMAGE_TYPE_PURE,damage=h:GetIntellect(false)*a:GetSpecialValueFor("intellect_damage_pct")/100})
  if left>0 then
   for _,w in ipairs(X.all(h,u:GetAbsOrigin(),a:GetSpecialValueFor("bounce_range"))) do if w.winterFoe and not seen[w] then
    R.flash(h,"fade",u:GetAbsOrigin(),w:GetAbsOrigin())
    X.timer(h,.16,function() hit(w,left-1) end) break
   end end
  end
 end
 hit(e.target,a:GetSpecialValueFor("bounce_count"))
end
local old=S.tick
function S.tick(m,e,h,on)
 old(m,e,h,on)
 local p=h:GetAbsOrigin() local diff=p-(m.moveP or p) m.moveP=p
 local go=on[4]==1 and X.live(h) and h:IsMoving() and diff:Length2D()>1 and diff:Length2D()<240 and not h:IsStunned()
 m.army=m.army or {}
 for u in pairs(m.army) do
  if not X.live(u) or not go or not u:HasModifier("modifier_winter_mute") then
   if X.live(u) then u:Stop() end m.army[u]=nil
  end
 end
 if on[4]==1 and X.live(h) then
  R.foes(h,p,FIND_UNITS_EVERYWHERE,function(u)
   if not u.boss and u:HasModifier("modifier_winter_mute") and not u:IsStunned() then
    if go then m.army[u]=true u:MoveToPosition(u:GetAbsOrigin()+diff:Normalized()*220) else u:Stop() end
   end
  end)
 end
end
local air=R.mod("air",{MODIFIER_PROPERTY_VISUAL_Z_DELTA},{[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_UNSELECTABLE]=true})
function air:GetVisualZDelta() return math.min(1,self:GetElapsedTime()*2)*950 end
local function land(m)
 local h=m.h local s=m.air
 if not s or not X.valid(h) then return end
 m.air=nil
 h:RemoveModifierByName("modifier_wc_air")
 h:SwapAbilities(s.slot,"wc_salvo",true,false)
 s.e:SetHidden(false) s.a:SetHidden(true)
 for a in pairs(s.saved) do if X.valid(a) then a:SetActivated(true) a:SetHidden(false) end end
 if X.live(h) then FindClearSpaceForUnit(h,s.p,true) X.pop("blastBat",h:GetAbsOrigin(),220) end
end
F.cleanup=land
R.skill("airraid","batrider_flamebreak",function(m,a,o,h)
 if m.air then return end
 local e=h:GetAbilityByIndex(2)
 local b=h:FindAbilityByName("wc_salvo") or h:AddAbility("wc_salvo")
 if not e or not b then return end
 b:SetLevel(a:GetLevel())
 local s={slot=e:GetAbilityName(),e=e,a=b,p=h:GetAbsOrigin(),saved={}}
 m.air=s
 for i=0,5 do
  local k=h:GetAbilityByIndex(i)
  if k and k~=e and k~=b and not k:IsHidden() and k:IsActivated() then s.saved[k]=true k:SetActivated(false) k:SetHidden(true) end
 end
 h:SwapAbilities(s.slot,"wc_salvo",false,true) e:SetHidden(true) b:SetHidden(false)
 R.buff(h,h,"air",cfg.air.time,a)
 X.timer(h,.1,function()
  if X.live(h) and m.air==s and h:HasModifier("modifier_wc_air") then return .1 end
 end,function() if m.air==s then land(m) end end)
end,true)
R.skill("salvo","batrider_flamebreak",function(m,a,o,h,u,p)
 if not m.air then return end
 p=GetGroundPosition(p,h)
 if not GridNav:IsTraversable(p) or GridNav:IsBlocked(p) then a:EndCooldown() return end
 m.air.p=p
 for i=1,3 do
  local theta=i*2.094
  local q=p+Vector(math.cos(theta),math.sin(theta),0)*cfg.air.spacing
  local t=X.now()+i*.14
  X.ring(h,q,R.val(o,"explosion_radius",400),.7+.14*i)
  local fx=X.particle("mini",q+Vector(0,0,850))
  X.timer(h,.14*i,function()
   local f=math.min(1,(X.now()-t)/.7)
   ParticleManager:SetParticleControl(fx,0,q+Vector(0,0,850*(1-f)))
   if f<1 then return .03 end
   F.explode(m,h,o,q)
  end,function() X.cut(fx) end)
 end
end,true)
end