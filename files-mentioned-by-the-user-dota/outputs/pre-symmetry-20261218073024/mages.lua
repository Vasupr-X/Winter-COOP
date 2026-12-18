return function(R)
local X,C=R.X,R.C
local S,B,P={},{},{}
R.modules.silencer=S R.modules.rubick=B R.modules.puck=P
local suppress=R.mod("suppress",{MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE})
function suppress:GetModifierTotalDamageOutgoing_Percentage() return -self:GetStackCount()*C.suppression end
function S.tick(m,e,h)
 for _,u in ipairs(X.all(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE)) do
  if u.winterFoe then
   local effects={}
   for _,b in ipairs(u:FindAllModifiers()) do
    if b:GetCaster()==h and (b:GetName():find("^modifier_silencer_") and b:IsDebuff() or b:GetName()=="modifier_winter_mute") then
     local a=b:GetAbility()
     effects[a and a:GetAbilityName() or b:GetName()]=true
    end
   end
   if m.words[u] then effects.silencer_last_word=true end
   local n=0 for _ in pairs(effects) do n=n+1 end
   if n>0 then R.buff(h,u,"suppress",.32):SetStackCount(n) end
  end
 end
end
local res=R.mod("resist",{MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS})
function res:GetModifierMagicalResistanceBonus() return self:GetStackCount()*C.resist end
local function resist(h,a)
 local b=R.buff(h,h,"resist",C.resistLife,a)
 b:IncrementStackCount()
 X.timer(h,C.resistLife,function() if X.valid(b) then b:SetStackCount(math.max(0,b:GetStackCount()-1)) end end)
end
local function borrow(m,u,echo)
 local h=m.h local src=u.wcLast
 if not X.valid(src) then return end
 local k=src:GetAbilityName()
 if k:find("^rubick_") or k:find("^wc_") then return end
 local a=h:FindAbilityByName(k) or h:AddAbility(k)
 if not a then return end
 a:SetStolen(true) a:SetLevel(src:GetLevel())
 if not echo then
  if m.stolen==a then return end
  local prev=m.stolen or h:FindAbilityByName("rubick_empty1")
  if prev then h:SwapAbilities(prev:GetAbilityName(),k,false,true) prev:SetHidden(true) end
  a:SetHidden(false) m.stolen=a
 else
  if a~=m.stolen then a:SetHidden(true) end
  local v=X.all(h,h:GetAbsOrigin(),1200)[1]
  if bit.band(a:GetAbilityTargetTeam(),DOTA_UNIT_TARGET_TEAM_FRIENDLY)~=0 then v=u end
  if not v and bit.band(a:GetBehaviorInt(),DOTA_ABILITY_BEHAVIOR_NO_TARGET)==0 then return end
  h.wcEcho=true
  local ok,msg=pcall(function()
   if v then h:SetCursorCastTarget(v) h:SetCursorPosition(v:GetAbsOrigin()) end
   a:OnSpellStart()
  end)
  h.wcEcho=nil
  if ok then resist(h,a) else print("[WC] echo "..tostring(msg)) end
 end
 R.flash(h,"steal",u:GetAbsOrigin(),h:GetAbsOrigin())
 X.log("BORROW",h,u,k,echo)
end
R.skill("borrow","rubick_spell_steal",function(m,a,o,h,u)
 if u==h then return end
 if m.on[4]==1 and a:ShouldAltCast() then m.echo=u m.untilEcho=X.now()+C.steal else borrow(m,u,false) end
end,true)
R.skill("lift","rubick_telekinesis",function() end,true)
local hover=R.mod("hoverRubick",{MODIFIER_PROPERTY_VISUAL_Z_DELTA,MODIFIER_PROPERTY_OVERRIDE_ANIMATION})
function hover:GetVisualZDelta()
 local f=math.min(1,self:GetElapsedTime()/.38)
 return 330*f*f*(3-2*f)+10*math.sin(self:GetElapsedTime()*5)*f
end
function hover:GetOverrideAnimation() return ACT_DOTA_FLAIL end
function B.cast(m,e,h,on)
 local u=e.unit local a=e.ability
 if u==h then if a==m.stolen and not h.wcEcho then resist(h,a) end return end
 if u:IsRealHero() and u:GetTeamNumber()==h:GetTeamNumber() and not u.wcEcho then
  local k=a:GetAbilityName()
  if k:find("^wc_") then
   local name=R.spells[k:sub(4)] or ({wc_toss="bounty_hunter_shuriken_toss",wc_reverse_hook="pudge_meat_hook",wc_snow="lich_frost_nova",wc_orbit="lich_chain_frost"})[k] or k:sub(4)
   a=u:FindAbilityByName(name)
  end
  if not a then return end
  u.wcLast=a
  if on[4]==1 and m.echo==u and X.now()<m.untilEcho then borrow(m,u,true) end
 end
end
function B.sync(m,e,h,on)
 R.swap(m,"borrow",true) R.swap(m,"lift",on[1]==1) R.swap(m,"fade",on[2]==1)
end
function B.land(m,e,h,on)
 local a=h:FindAbilityByName("wc_lift")
 if not a or on[1]~=1 then return end
 if e.target==h and X.live(h) and not h:PassivesDisabled() and X.live(e.attacker) and e.attacker.winterFoe and not m.held and RollPercentage(C.liftChance) then
  local u=e.attacker local lock=X.lock(h,a,u,C.hold)
  if not lock then return end
  m.held=u m.aim=nil X.log("LIFT_PROC",h,u,C.liftChance)
  local p=u:GetAbsOrigin() local t=X.now()
  local raised=R.buff(h,u,"hoverRubick",C.hold+.25,a)
  local fx=X.particle("liftHold",nil,nil,u)
  local pillar=X.particle("liftGround",p)
  local column=X.particle("lift",p)
  h:EmitSound("Hero_Rubick.Telekinesis.Cast")
  X.pop("liftStart",p,260) u:EmitSound("Hero_Rubick.Telekinesis.Target")
  X.timer(h,0,function()
   if not X.live(h) or not X.live(u) or not X.valid(lock) or X.now()-t>C.hold or (m.aim and X.now()-t>.45) or on[1]==0 then return end
   local high=p+Vector(0,0,raised:GetVisualZDelta())
   ParticleManager:SetParticleControl(column,1,high)
   ParticleManager:SetParticleControl(column,2,Vector(C.hold,0,0))
   return .03
  end,function()
   local q=m.aim or GetGroundPosition(p,h) m.aim=nil m.held=nil X.cut(fx)
   X.cut(pillar) X.cut(column)
   local z=X.valid(raised) and raised:GetVisualZDelta() or 0
   if X.valid(raised) then raised:Destroy() end
   if X.valid(u) then u:StopSound("Hero_Rubick.Telekinesis.Target") end
   if X.valid(lock) then lock:Destroy() end
   if q and X.live(u) and X.live(h) and not h.wcGone then
    u:SetAbsOrigin(p+Vector(0,0,z))
    local beam=X.particle("liftThrow",nil,nil,u)
    ParticleManager:SetParticleControl(beam,1,q)
    if not X.arc(h,a,u,q,.45,55,function(pos)
     X.pop("liftEnd",pos,300) u:EmitSound("Hero_Rubick.Telekinesis.Stun")
     X.area(h,a,pos,300,150,1)
    end,function() X.cut(beam) end) then X.cut(beam) X.release(u,nil) end
   elseif X.valid(u) then X.release(u,nil) end
  end)
 elseif e.attacker==h and m.held and e.target~=m.held then m.aim=e.target:GetAbsOrigin() end
end
R.skill("fade","rubick_fade_bolt",function(m,a,o,h,u)
 local seen={} local i=0 local from=h local origin=h:GetAbsOrigin()
 local max=C.fade+(m.extraBolt or 0)
 X.timer(h,0,function()
  if not X.live(u) or not X.live(h) then return end
  seen[u]=true i=i+1
  local p=u:GetAbsOrigin()
  local beam=R.line("fade",origin+Vector(0,0,90),p+Vector(0,0,90))
  if X.live(from) then ParticleManager:SetParticleControlEnt(beam,0,from,PATTACH_POINT_FOLLOW,"attach_hitloc",origin,true) end
  ParticleManager:SetParticleControlEnt(beam,1,u,PATTACH_POINT_FOLLOW,"attach_hitloc",p,true)
  X.timer(h,.65,function() end,function() X.cut(beam) end)
  u:EmitSound("Hero_Rubick.FadeBolt.Target")
  origin=p
  u:AddNewModifier(h,o,"modifier_rubick_fade_bolt_debuff",{duration=o:GetSpecialValueFor("duration")})
  X.hurt(h,a,u,o:GetSpecialValueFor("damage")*(1-o:GetSpecialValueFor("jump_damage_reduction_pct")/100)^(i-1))
  if i>=max then
   m.extraBolt=(m.extraBolt or 0)+1
   X.timer(h,C.fadeLife,function() end,function() m.extraBolt=m.extraBolt-1 end)
   return
  end
  from=u
  for _,v in ipairs(X.all(h,p,o:GetSpecialValueFor("radius"))) do if v.winterFoe and not seen[v] then u=v return .18 end end
 end)
end)
function B.status(m) return "Концентрация +"..math.min(C.focus,math.floor(X.now()-(m.focusAt or X.now()))).."%   Отскоки +"..(m.extraBolt or 0) end
R.skill("orb","puck_illusory_orb",function(m,a,o,h,u,p)
 local pos=h:GetAbsOrigin() local d=p-pos d.z=0
 if d:Length2D()<1 then d=h:GetForwardVector() else d=d:Normalized() end
 local speed=R.val(o,"orb_speed",650)
 local finish=X.now()+o:GetSpecialValueFor("max_distance")/speed
 local s={dir=d,p=pos,seen={},finish=finish,life=finish-X.now()} m.orb=s
 local fx=X.particle("orbBall",pos+Vector(0,0,90))
 local function visual()
  return ProjectileManager:CreateLinearProjectile({Ability=a,Source=h,EffectName=X.fx.orbLinear,
   vSpawnOrigin=s.p+Vector(0,0,90),vVelocity=s.dir*speed,fDistance=s.life*speed,
   fStartRadius=1,fEndRadius=1,iUnitTargetTeam=DOTA_UNIT_TARGET_TEAM_ENEMY,iUnitTargetType=DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,bProvidesVision=true,iVisionRadius=400,iVisionTeamNumber=h:GetTeamNumber(),bDeleteOnHit=false})
 end
 s.visual=visual()
 local last=X.now()
 X.timer(h,0,function()
  if not X.live(h) or m.orb~=s or X.now()>=s.finish or m.on[1]==0 then return end
  if s.reset then if s.visual then ProjectileManager:DestroyLinearProjectile(s.visual) end s.visual=visual() s.reset=nil last=X.now() end
  local t=X.now() s.p=s.p+s.dir*speed*(t-last) last=t
  ParticleManager:SetParticleControl(fx,0,s.p+Vector(0,0,90))
  AddFOWViewer(h:GetTeamNumber(),s.p,400,.15,false)
  R.foes(h,s.p,o:GetSpecialValueFor("radius"),function(v)
   if not s.seen[v] then s.seen[v]=true X.hurt(h,a,v,o:GetSpecialValueFor("damage")) end
  end)
  return .02
 end,function() X.cut(fx) if s.visual then ProjectileManager:DestroyLinearProjectile(s.visual) end if m.orb==s then m.orb=nil end end)
end)
R.skill("jaunt","puck_ethereal_jaunt",function(m,a,o,h)
 if m.orb then local p=h:GetAbsOrigin() FindClearSpaceForUnit(h,m.orb.p,true) m.orb.p=p m.orb.dir=-m.orb.dir m.orb.reset=true m.orb.finish=X.now()+m.orb.life m.orb.seen={} X.pop("rift",p,160) end
end,true)
R.skill("phase","puck_phase_shift",function(m,a,o,h,u)
 u:AddNewModifier(h,o,"modifier_puck_phase_shift",{duration=R.val(o,"duration",3)})
 ProjectileManager:ProjectileDodge(u)
end)
function P.cast(m,e,h,on)
 if e.unit~=h then return end
 local a=e.ability local k=a:GetAbilityName()
 if k=="puck_waning_rift" and on[2]==1 then
  X.timer(h,.03,function()
   local p=h:GetAbsOrigin() local r=R.val(a,"radius",400)*.5
   table.insert(R.domes,{h=h,p=p,r=r,t=X.now()+C.dome,a=a,epoch=X.epoch})
   local id=X.particle("dome",p,r)
   X.timer(h,C.dome,function() end,function() X.cut(id) end)
  end)
 end
end
local function bind(m,c,initial)
 local h,o=m.h,c.o
 R.foes(h,c.p,o:GetSpecialValueFor("coil_radius"),function(v)
  if c.links[v] then return end
  if initial then X.hurt(h,o,v,o:GetSpecialValueFor("coil_initial_damage")) end
  if X.live(v) then
   c.links[v]=R.line("rope",c.p,v:GetAbsOrigin())
   R.buff(h,v,"leashP",c.t-X.now(),o)
  end
 end)
end
R.mod("leashP",nil,{[MODIFIER_STATE_TETHERED]=true})
R.skill("anchor","puck_dream_coil",function(m,a,o,h,u,p)
 local c={o=o,p=p,t=X.now()+o:GetSpecialValueFor("coil_duration"),links={},epoch=X.epoch}
 m.coil=c c.id=X.particle("coil",p)
 h:EmitSound("Hero_Puck.Dream_Coil")
 bind(m,c,true)
 X.timer(h,0,function()
  if X.now()>=c.t or m.coil~=c then return end
  for v,fx in pairs(c.links) do
   if not X.live(v) or (v:GetAbsOrigin()-c.p):Length2D()>o:GetSpecialValueFor("coil_break_radius") then
    X.cut(fx) c.links[v]=nil
    if X.live(v) then
     v:RemoveModifierByName("modifier_wc_leashP")
     X.hurt(h,o,v,o:GetSpecialValueFor("coil_break_damage"))
     v:AddNewModifier(h,o,"modifier_stunned",{duration=o:GetSpecialValueFor("coil_stun_duration")})
    end
   else ParticleManager:SetParticleControl(fx,1,v:GetAbsOrigin()+Vector(0,0,90)) end
  end
  return .03
 end,function()
  X.cut(c.id)
  for v,fx in pairs(c.links) do X.cut(fx) if X.valid(v) then v:RemoveModifierByName("modifier_wc_leashP") end end
  if m.coil==c then m.coil=nil end
 end)
end)
R.skill("shiftcoil","puck_dream_coil",function(m,a,o,h,u,p)
 local c=m.coil
 if not c or c.shifted or c.t<=X.now() then return end
 local offsets={}
 for v in pairs(c.links) do if X.live(v) then offsets[v]=v:GetAbsOrigin()-c.p end end
 c.p=p c.shifted=true
 ParticleManager:SetParticleControl(c.id,0,p)
 for v,d in pairs(offsets) do
  FindClearSpaceForUnit(v,p+d,true)
  ParticleManager:SetParticleControl(c.links[v],0,p)
  ParticleManager:SetParticleControl(c.links[v],1,v:GetAbsOrigin()+Vector(0,0,90))
 end
 bind(m,c,false)
end,true)
function P.sync(m,e,h,on)
 R.swap(m,"orb",on[1]==1)
 local a=R.swap(m,"jaunt",on[1]==1)
 if a and on[1]==1 then a:SetActivated(m.orb~=nil) end
 R.swap(m,"phase",on[3]==1)
 if m.coil and (m.coil.t<X.now() or m.coil.epoch~=X.epoch or not h:IsAlive() or on[4]==0) then m.coil=nil end
 if on[4]==1 then R.swap(m,"anchor",true) end
 R.swap(m,"shiftcoil",m.coil~=nil and not m.coil.shifted)
 if on[4]==0 then R.swap(m,"anchor",false) end
end
end
