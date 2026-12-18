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
R.skill("lift","rubick_telekinesis",function(m,a,o,h,u) o:OnSpellStart() end)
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
 if e.target==h and a:GetAutoCastState() and X.live(e.attacker) and e.attacker.winterFoe and not m.held and X.now()>=(m.nextLift or -1) then
  local u=e.attacker local lock=X.lock(h,a,u,C.hold)
  if not lock then return end
  m.held=u m.nextLift=X.now()+C.lift
  local p=u:GetAbsOrigin() local t=X.now()
  local fx=X.particle("lift",nil,nil,u)
  X.timer(h,0,function()
   if not X.live(h) or not X.live(u) or not X.valid(lock) or X.now()-t>C.hold or m.aim or on[1]==0 then return end
   u:SetAbsOrigin(p+Vector(0,0,260*math.min(1,(X.now()-t)*4))) return .03
  end,function()
   local q=m.aim m.aim=nil m.held=nil X.cut(fx)
   if X.valid(lock) then lock:Destroy() end
   if q and X.live(u) and X.live(h) and not h.wcGone then
    X.arc(h,a,u,q,.45,140,function(pos) X.area(h,a,pos,300,150,1) end)
   elseif X.valid(u) then X.release(u,nil) end
  end)
 elseif e.attacker==h and m.held and e.target~=m.held then m.aim=e.target:GetAbsOrigin() end
end
R.skill("fade","rubick_fade_bolt",function(m,a,o,h,u)
 local seen={} local i=0 local from=h
 local max=C.fade+(m.extraBolt or 0)
 X.timer(h,0,function()
  if not X.live(u) or not X.live(h) then return end
  seen[u]=true i=i+1
  local p=u:GetAbsOrigin()
  R.flash(h,"fade",from:GetAbsOrigin(),p)
  u:AddNewModifier(h,o,"modifier_rubick_fade_bolt_debuff",{duration=o:GetSpecialValueFor("duration")})
  X.hurt(h,a,u,o:GetSpecialValueFor("damage")*(1-o:GetSpecialValueFor("jump_damage_reduction_pct")/100)^(i-1))
  if i>=max then
   m.extraBolt=(m.extraBolt or 0)+1
   X.timer(h,C.fadeLife,function() end,function() m.extraBolt=m.extraBolt-1 end)
   return
  end
  from=X.valid(u) and u or h
  for _,v in ipairs(X.all(h,p,o:GetSpecialValueFor("radius"))) do if v.winterFoe and not seen[v] then u=v return .18 end end
 end)
end)
function B.status(m) return "Концентрация +"..math.min(C.focus,math.floor(X.now()-(m.focusAt or X.now()))).."%   Отскоки +"..(m.extraBolt or 0) end
R.skill("orb","puck_illusory_orb",function(m,a,o,h,u,p)
 local pos=h:GetAbsOrigin() local d=(p-pos):Normalized()
 local speed=R.val(o,"orb_speed",650)
 local finish=X.now()+o:GetSpecialValueFor("max_distance")/speed
 local s={p=pos,seen={},finish=finish,life=finish-X.now()} m.orb=s
 local fx=X.particle("orb4",pos)
 local function visual()
  return ProjectileManager:CreateLinearProjectile({Ability=a,Source=h,EffectName=X.fx.orb4,
   vSpawnOrigin=s.p+Vector(0,0,90),vVelocity=d*speed,fDistance=s.life*speed,
   fStartRadius=1,fEndRadius=1,iUnitTargetTeam=DOTA_UNIT_TARGET_TEAM_NONE,iUnitTargetType=DOTA_UNIT_TARGET_NONE,bDeleteOnHit=false})
 end
 s.visual=visual()
 local last=X.now()
 X.timer(h,0,function()
  if not X.live(h) or m.orb~=s or X.now()>=s.finish or m.on[1]==0 then return end
  if s.reset then ProjectileManager:DestroyLinearProjectile(s.visual) s.visual=visual() s.reset=nil last=X.now() end
  local t=X.now() s.p=s.p+d*speed*(t-last) last=t
  ParticleManager:SetParticleControl(fx,0,s.p+Vector(0,0,90))
  AddFOWViewer(h:GetTeamNumber(),s.p,400,.15,false)
  R.foes(h,s.p,o:GetSpecialValueFor("radius"),function(v)
   if not s.seen[v] then s.seen[v]=true X.hurt(h,a,v,o:GetSpecialValueFor("damage")) end
  end)
  return .02
 end,function() X.cut(fx) if s.visual then ProjectileManager:DestroyLinearProjectile(s.visual) end if m.orb==s then m.orb=nil end end)
end)
R.skill("jaunt","puck_ethereal_jaunt",function(m,a,o,h)
 if m.orb then local p=h:GetAbsOrigin() FindClearSpaceForUnit(h,m.orb.p,true) m.orb.p=p m.orb.reset=true m.orb.finish=X.now()+m.orb.life m.orb.seen={} X.pop("rift",p,160) end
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
 elseif k=="puck_dream_coil" and on[4]==1 then
  m.coil={p=a:GetCursorPosition(),t=X.now()+a:GetSpecialValueFor("coil_duration"),epoch=X.epoch}
 end
end
R.skill("shiftcoil","puck_dream_coil",function(m,a,o,h,u,p)
 local c=m.coil m.coil=nil
 if not c or c.t<=X.now() then return end
 local duration=c.t-X.now()
 local moved={}
 for _,v in ipairs(Entities:FindAllByClassnameWithin("npc_dota_thinker",c.p,100)) do
  if v:HasModifier("modifier_puck_dream_coil_thinker") then
   R.foes(h,c.p,o:GetSpecialValueFor("coil_break_radius"),function(enemy)
    if enemy:HasModifier("modifier_puck_coiled") then moved[enemy]=enemy:GetAbsOrigin()-c.p end
   end)
   v:SetAbsOrigin(p)
   for enemy,offset in pairs(moved) do FindClearSpaceForUnit(enemy,p+offset,true) end
   R.foes(h,p,o:GetSpecialValueFor("coil_radius"),function(enemy)
    if not moved[enemy] then enemy:AddNewModifier(h,o,"modifier_puck_coiled",{duration=duration}) end
   end)
   return
  end
 end
 local id=X.particle("coil",p)
 local links={}
 local function bind(v)
  if links[v] then return end
  local fx=R.line("rope",p,v:GetAbsOrigin())
  links[v]=fx
 end
 R.foes(h,c.p,o:GetSpecialValueFor("coil_break_radius"),function(v)
  if v:HasModifier("modifier_puck_coiled") then
   v:RemoveModifierByName("modifier_puck_coiled")
   FindClearSpaceForUnit(v,p+v:GetAbsOrigin()-c.p,true) bind(v)
  end
 end)
 R.foes(h,p,o:GetSpecialValueFor("coil_radius"),bind)
 X.timer(h,0,function()
  if X.now()>=c.t then return end
  for v,fx in pairs(links) do
   if not X.live(v) or (v:GetAbsOrigin()-p):Length2D()>o:GetSpecialValueFor("coil_break_radius") then
    X.cut(fx) links[v]=nil
    if X.live(v) then X.hurt(h,o,v,o:GetSpecialValueFor("coil_break_damage")) v:AddNewModifier(h,o,"modifier_stunned",{duration=o:GetSpecialValueFor("coil_stun_duration")}) end
   else ParticleManager:SetParticleControl(fx,1,v:GetAbsOrigin()+Vector(0,0,90)) end
  end
  return .03
 end,function() X.cut(id) for _,fx in pairs(links) do X.cut(fx) end end)
end,true)
function P.sync(m,e,h,on)
 R.swap(m,"orb",on[1]==1)
 local a=R.swap(m,"jaunt",on[1]==1)
 if a and on[1]==1 then a:SetActivated(m.orb~=nil) end
 R.swap(m,"phase",on[3]==1)
 if m.coil and (m.coil.t<X.now() or m.coil.epoch~=X.epoch or not h:IsAlive() or on[4]==0) then m.coil=nil end
 R.swap(m,"shiftcoil",m.coil~=nil)
end
end
