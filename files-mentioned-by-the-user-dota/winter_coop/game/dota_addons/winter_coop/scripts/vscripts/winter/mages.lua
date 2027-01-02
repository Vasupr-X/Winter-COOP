return function(R)
local BossImmunity=require("winter.boss_immunity")
local X,C=R.X,R.C
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or pid==nil or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 if not okV or type(val)~="number" then return 0 end
 return val
end
local function sfCooldown(self,baseName,key,i)
 local h=self and self.GetCaster and self:GetCaster() or nil
 local o=(not IsServer or IsServer()) and X.valid(h) and h.FindAbilityByName and h:FindAbilityByName(baseName) or nil
 local base
 if o and type(o.GetCooldown)=="function" then
  base=o:GetCooldown(i)
 elseif self and self.BaseClass and type(self.BaseClass.GetCooldown)=="function" then
  base=self.BaseClass.GetCooldown(self,i)
 end
 if type(base)~="number" or base<=0 then return 0 end
 local delta=sfStat(h,key)
 return delta~=0 and math.max(0.1,base+delta) or base
end
local function adjustNativeCooldown(h,ab,key)
 local delta=sfStat(h,key)
 if delta==0 or not X.valid(ab) or not ab.GetCooldownTimeRemaining then return end
 X.timer(h,0.01,function()
  if not X.valid(ab) or not ab.EndCooldown or not ab.StartCooldown then return end
  local rem=ab:GetCooldownTimeRemaining() or 0
  if rem>0 then
   ab:EndCooldown()
   ab:StartCooldown(math.max(0.1,rem+delta))
  end
 end)
end
local S,B,P={},{},{}
R.modules.silencer=S R.modules.rubick=B R.modules.puck=P
local suppress=R.mod("suppress",{MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE})
function suppress:GetModifierTotalDamageOutgoing_Percentage() return -self:GetStackCount()*C.suppression*(1+sfStat(self:GetCaster(),"silencer_14")/100) end
function S.tick(m,e,h)
 for _,u in ipairs(X.all(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE)) do
  if u.winterFoe then
   local effects={}
   for _,b in ipairs(u:FindAllModifiers()) do
    if X.valid(b) and b:GetCaster()==h and (b:GetName():find("^modifier_silencer_") and b:IsDebuff() or b:GetName()=="modifier_winter_mute") then
     local a=b:GetAbility()
     effects[(a and (not a.IsNull or not a:IsNull())) and a:GetAbilityName() or b:GetName()]=true
    end
   end
   if m.words and m.words[u] then effects.silencer_last_word=true end
   local n=0 for _ in pairs(effects) do n=n+1 end
   if n>0 then
    local sb=R.buff(h,u,"suppress",.32)
    if sb then sb:SetStackCount(n) end
   end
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
local kick=R.mod("recoil",{MODIFIER_EVENT_ON_SPENT_MANA})
function kick:IsHidden() return true end
function kick:OnSpentMana(e)
 if not IsServer() or e.unit~=self:GetParent() or not e.ability or e.ability:IsItem() or (e.cost or 0)<=0 then return end
 local h=e.unit local a=e.ability
 if bit.band(a:GetBehaviorInt(),DOTA_ABILITY_BEHAVIOR_UNIT_TARGET+DOTA_ABILITY_BEHAVIOR_POINT)==0 then return end
 local u=a:GetCursorTarget()
 local q=X.valid(u) and u:GetAbsOrigin() or a:GetCursorPosition()
 local d=h:GetAbsOrigin()-q d.z=0
 if d:Length2D()<1 then return end
 local step=d:Normalized()*e.cost*require("winter.complex_cfg").recoil/8
 local n=8
 X.timer(h,0,function()
  if not X.live(h) then return end
  local p=h:GetAbsOrigin() h:SetAbsOrigin(X.safe(h,p,p+step))
  n=n-1 if n>0 then return .025 end
 end)
end
local Lab=require("winter.lab")
local Syn=require("winter.synthesis")
R.skill("borrow","rubick_spell_steal",function(m,a,o,h,u)
 if not X.live(u) or u==h then return end
 Lab.take(m,u,u.wcLast)
 R.flash(h,"steal",u:GetAbsOrigin(),h:GetAbsOrigin())
 if Lab.copies[u] then a:EndCooldown() end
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
 if u==h then
  if m.books and (a==m.books[1] or a==m.books[2]) then resist(h,a) end
  if a==m.stolen and m.recipe and on[4]==1 then Syn.cast(m,e) end
  return
 end
 if u:IsRealHero() and u:GetTeamNumber()==h:GetTeamNumber() and not u.wcEcho then
  local k=a:GetAbilityName()
  if k:find("^wc_") then
   local name=R.spells[k:sub(4)] or ({wc_toss="bounty_hunter_shuriken_toss",wc_reverse_hook="pudge_meat_hook",wc_snow="lich_frost_nova",wc_orbit="lich_chain_frost"})[k] or k:sub(4)
   a=u:FindAbilityByName(name)
  end
  if not a then return end
  u.wcLast=a
  if not Lab.index[a:GetAbilityName()] then u.wcLast=nil end
 end
end
function B.hurt(m,e,h,on) if on[4]==1 then Syn.hurt(m,e) end end
function B.sync(m,e,h,on)
 if on[3]==1 and not h:HasModifier("modifier_wc_recoil") then R.buff(h,h,"recoil",-1,nil) elseif on[3]==0 then h:RemoveModifierByName("modifier_wc_recoil") end
 Lab.populate(m)
 if m.recipe and on[4]~=1 then Lab.reset(m) end
 R.swap(m,"borrow",true) R.swap(m,"lift",on[1]==1) R.swap(m,"fade",on[2]==1)
end
function B.land(m,e,h,on)
 local a=h:FindAbilityByName("wc_lift")
 if not a or on[1]~=1 then return end
 if e.target==h and X.live(h) and not h:PassivesDisabled() and X.live(e.attacker) and e.attacker.winterFoe and not BossImmunity.isBoss(e.attacker) and not m.held and RollPercentage(C.liftChance) then
  local u=e.attacker local lock=X.lock(h,a,u,C.hold)
  if not lock then return end
  m.held=u h.wcLiftTarget=u m.aim=nil X.log("LIFT_PROC",h,u,C.liftChance)
  local p=u:GetAbsOrigin() local t=X.now()
  local raised=R.buff(h,u,"hoverRubick",C.hold+.25,a)
  local fx=X.particle("liftHold",nil,nil,u)
  local pillar=X.particle("liftGround",p)
  local column=X.particle("lift",p)
  h:EmitSound("Hero_Rubick.Telekinesis.Cast")
  X.pop("liftStart",p,260) u:EmitSound("Hero_Rubick.Telekinesis.Target")
  X.timer(h,0,function()
   if not X.live(h) or not X.live(u) or not X.valid(lock) or X.now()-t>C.hold or (m.aim and X.now()-t>.45) or on[1]==0 then return end
   if h:GetAttackTarget()==u then
    h:Stop()
    for _,v in ipairs(X.all(h,h:GetAbsOrigin(),h:Script_GetAttackRange())) do
     if v~=u and v.winterFoe then h:MoveToTargetToAttack(v) break end
    end
   end
   local high=p+Vector(0,0,raised:GetVisualZDelta())
   ParticleManager:SetParticleControl(column,1,high)
   ParticleManager:SetParticleControl(column,2,Vector(C.hold,0,0))
   return .03
  end,function()
   local q=m.aim or GetGroundPosition(p,h) m.aim=nil m.held=nil h.wcLiftTarget=nil X.cut(fx)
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
 local max=2*C.fade+(m.extraBolt or 0)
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
  if not BossImmunity.isBoss(u) then Syn.echo(h,u,Lab.index) end
  if u.winterFoe then
  u:AddNewModifier(h,o,"modifier_rubick_fade_bolt_debuff",{duration=o:GetSpecialValueFor("duration")})
  X.hurt(h,a,u,o:GetSpecialValueFor("damage")*(1-o:GetSpecialValueFor("jump_damage_reduction_pct")/100)^(i-1)) end
  if i>=max then
   m.extraBolt=(m.extraBolt or 0)+1
   X.timer(h,C.fadeLife,function() end,function() m.extraBolt=math.max(0,(m.extraBolt or 1)-1) end)
   return
  end
  from=u
  for _,v in ipairs(X.all(h,p,o:GetSpecialValueFor("radius"),true)) do if (v.winterFoe or (v~=h and v:IsRealHero() and not v.wcLab)) and not seen[v] then u=v return .18 end end
 end)
end)
function B.status(m) return m.note or "Концентрация +"..math.min(C.focus,math.floor(X.now()-(m.focusAt or X.now()))).."%   Отскоки +"..(m.extraBolt or 0) end
local function cleanupOrb(m,s)
 if not s or s.cleaned then return end
 s.cleaned=true s.cancelled=true
 if s.fx then X.cut(s.fx) s.fx=nil end
 if s.visual then ProjectileManager:DestroyLinearProjectile(s.visual) s.visual=nil end
 if m and m.orb==s then m.orb=nil end
end
local orbAb=R.skill("orb","puck_illusory_orb",function(m,a,o,h,u,p)
 if m.orb then cleanupOrb(m,m.orb) end
 local pos=h:GetAbsOrigin() local d=p-pos d.z=0
 if d:Length2D()<1 then d=h:GetForwardVector() else d=d:Normalized() end
 local speed=(o and R.val(o,"orb_speed",650)) or 650
 local maxDist=(o and o:GetSpecialValueFor("max_distance") or 1950)+sfStat(h,"puck_2")
 local finish=X.now()+maxDist/speed
 local s={dir=d,p=pos,seen={},finish=finish,life=finish-X.now()} m.orb=s
 local fx=X.particle("orbBall",pos+Vector(0,0,90))
 -- puck_illusory_orb_sphere.vpcf binds C_INIT_CreateWithinSphere & C_OP_PositionLock to CP3.
 ParticleManager:SetParticleControl(fx,3,pos+Vector(0,0,90))
 s.fx=fx
 local function visual()
  return ProjectileManager:CreateLinearProjectile({Ability=a,Source=h,EffectName=X.fx.orbLinear,
   vSpawnOrigin=s.p+Vector(0,0,90),vVelocity=s.dir*speed,fDistance=math.max(.01,s.finish-X.now())*speed,
   fStartRadius=1,fEndRadius=1,iUnitTargetTeam=DOTA_UNIT_TARGET_TEAM_ENEMY,iUnitTargetType=DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,bProvidesVision=true,iVisionRadius=400,iVisionTeamNumber=h:GetTeamNumber(),bDeleteOnHit=false})
 end
 s.restart=function()
  if s.visual then ProjectileManager:DestroyLinearProjectile(s.visual) end
  s.visual=visual()
  ParticleManager:SetParticleControl(fx,0,s.p+Vector(0,0,90))
  ParticleManager:SetParticleControl(fx,3,s.p+Vector(0,0,90))
 end
 s.visual=visual()
 s.last=X.now()
 X.timer(h,0,function()
  if not X.live(h) or s.cancelled or m.orb~=s or X.now()>=s.finish or m.on[1]==0 then return end
  local t=X.now()
  local dest=s.p+s.dir*speed*(t-s.last)
  local portal=require("winter.io_r7").crossing(s.p,dest,s.usedPairs)
  s.last=t
  if portal then
   s.usedPairs=s.usedPairs or {}
   s.usedPairs[portal.pair]=true
   s.p=portal.dest+(dest-portal.at)
   s.restart()
  else s.p=dest end
  ParticleManager:SetParticleControl(fx,0,s.p+Vector(0,0,90))
  ParticleManager:SetParticleControl(fx,3,s.p+Vector(0,0,90))
  AddFOWViewer(h:GetTeamNumber(),s.p,400,.15,false)
  local orbRad=o and o:GetSpecialValueFor("radius") or 225
  local orbDmg=(o and o:GetSpecialValueFor("damage") or 0)+sfStat(h,"puck_1")
  R.foes(h,s.p,orbRad,function(v)
   if not s.seen[v] then s.seen[v]=true X.hurt(h,a,v,orbDmg) end
  end)
  return .02
 end,function() cleanupOrb(m,s) end)
end)
if orbAb then
 function orbAb:GetCooldown(i) return sfCooldown(self,"puck_illusory_orb","puck_3",i) end
end
R.skill("jaunt","puck_ethereal_jaunt",function(m,a,o,h)
 local s=m.orb
 if not s or s.cancelled or not X.live(h) or X.now()>=s.finish then return end
 local p=h:GetAbsOrigin()
 local dest=s.p
 local nowT=X.now()
 s.p=Vector(p.x,p.y,p.z) s.dir=-s.dir s.seen={} s.usedPairs=nil
 s.last=nowT
 -- R7 §17.3.12: ONLY the first swap refreshes full Orb duration; subsequent swaps preserve remaining time!
 if not s.swappedOnce then
  s.swappedOnce=true
  s.finish=nowT+s.life
 end
 FindClearSpaceForUnit(h,dest,true)
 s.restart() X.pop("rift",p,160)
 X.log("JAUNT",h,nil,p,dest,s.dir,s.finish-nowT)
end,true)
R.mod("exile",{}, {[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_OUT_OF_GAME]=true,[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_UNSELECTABLE]=true})
local function hasShard(h)
 if not X.valid(h) then return false end
 if h.HasModifier and h:HasModifier("modifier_item_aghanims_shard") then return true end
 if h.HasShard and h:HasShard() then return true end
 return false
end
local function restorePhaseUnit(v,k,showFx)
 if k.restored then return end
 k.restored=true
 if X.valid(k.b) then k.b:Destroy() k.b=nil end
 if X.valid(v) then
  if k.noDraw then v:RemoveNoDraw() k.noDraw=false end
  if X.live(v) then
   FindClearSpaceForUnit(v,k.p,true)
   if showFx then X.pop("rift",v:GetAbsOrigin(),110) end
  end
 end
end
local function clearPhaseShots(state)
 if not state or not state.shotIds then return end
 local shots=X.valid(state.ability) and state.ability.wcPhaseShots
 for id in pairs(state.shotIds) do
  local rec=shots and shots[id]
  if rec then rec.resolved=true shots[id]=nil end
  state.shotIds[id]=nil
 end
end
local function releasePhaseIfDone(m,state)
 if not state or (state.shotIds and next(state.shotIds)) then return end
 if m and m.phases then m.phases[state]=nil end
 if m and m.phase==state then m.phase=nil end
end
local function cleanupPhase(m,state)
 if not state then return end
 state.cancelled=true
 for v,k in pairs(state.units) do restorePhaseUnit(v,k,false) end
 clearPhaseShots(state)
 if m and m.phases then m.phases[state]=nil end
 if m and m.phase==state then m.phase=nil end
end
local phaseSkill=R.skill("phase","puck_phase_shift",function(m,a,o,h)
 local units={} local d=(o and R.val(o,"duration",3) or 3)+sfStat(h,"puck_8")
 local state={units=units,ability=a,epoch=X.epoch,cancelled=false,shotIds={}}
 m.phases=m.phases or {} m.phases[state]=true m.phase=state
 -- Verified in soundevents_index.json & addon_game_mode.lua:43 (game_sounds_puck.vsndevts precached).
 if h.EmitSound then h:EmitSound("Hero_Puck.Phase_Shift") end
 R.foes(h,h:GetAbsOrigin(),550+sfStat(h,"puck_10"),function(v)
  if not BossImmunity.isBoss(v) then
   local p=v:GetAbsOrigin()
   local exMod=R.buff(h,v,"exile",d+.1,a)
   if exMod then
    units[v]={b=exMod,p=p,noDraw=true}
    ProjectileManager:ProjectileDodge(v) v:AddNoDraw() X.pop("rift",p,110)
   end
  end
 end)
 X.timer(h,d,function() end,function()
  local showFx=not state.cancelled and state.epoch==X.epoch and X.valid(h) and not h.wcGone
  for v,k in pairs(units) do restorePhaseUnit(v,k,showFx) end
  if not showFx or not X.live(h) or not hasShard(h) then
   releasePhaseIfDone(m,state)
   return
  end
  local range=(h.Script_GetAttackRange and h:Script_GetAttackRange()) or 550
  -- Verified in vpcf_raw_meta_s2v.json (CP1/CP4 populated by CreateTrackingProjectile); live Puck-origin solo fallback pending L3 check.
  local effect=(h.GetRangedProjectileName and h:GetRangedProjectileName()) or ""
  if effect=="" then effect="particles/units/heroes/hero_puck/puck_base_attack.vpcf" end
  local speed=(h.GetProjectileSpeed and h:GetProjectileSpeed()) or 900
  if speed<=0 then speed=900 end
  local attach=DOTA_PROJECTILE_ATTACHMENT_HITLOCATION or 0
  if X.valid(a) then a.wcPhaseShots=a.wcPhaseShots or {} end
  for v in pairs(units) do if X.live(v) then
   local srcPos=v:GetAbsOrigin()
   local pool={}
   R.foes(h,srcPos,range,function(u)
    if u~=v and X.live(u) and not (u.IsAttackImmune and u:IsAttackImmune()) then pool[#pool+1]=u end
   end)
   local shots={}
   for i=1,math.min(2,#pool) do
    shots[#shots+1]={src=v,tgt=table.remove(pool,RandomInt(1,#pool)),attach=attach}
   end
   -- R7 §17.3.12: NEVER fire self-shot (Source == Target) when v is alone; fire from Puck instead.
   if #shots==0 and not (v.IsAttackImmune and v:IsAttackImmune()) and X.live(v) and X.live(h) and v~=h then
    shots[1]={src=h,tgt=v,attach=DOTA_PROJECTILE_ATTACHMENT_ATTACK_1 or attach}
   end
   for _,pair in ipairs(shots) do
    local src,u=pair.src,pair.tgt
    if X.valid(a) and src~=u then
     a.wcPhaseShotSeq=(a.wcPhaseShotSeq or 0)+1
     local shotId=a.wcPhaseShotSeq
     a.wcPhaseShots[shotId]={caster=h,m=m,state=state,epoch=state.epoch,resolved=false}
     state.shotIds[shotId]=true
     -- Omit vSourceLoc when launching from live unit so Source + iSourceAttachment never conflict with vSourceLoc.
     require("winter.io_r7").track({
      Target=u,Source=src,Ability=a,EffectName=effect,
      iMoveSpeed=speed,bDodgeable=true,bProvidesVision=false,bIsAttack=true,
      iSourceAttachment=pair.attach,
      ExtraData={wcPhaseShot=shotId}
     })
     X.timer(h,6,function() end,function()
      if X.valid(a) and a.wcPhaseShots then
       local rec=a.wcPhaseShots[shotId]
       if rec and not rec.resolved then rec.resolved=true a.wcPhaseShots[shotId]=nil end
      end
      state.shotIds[shotId]=nil
      releasePhaseIfDone(m,state)
     end)
    end
   end
  end end
  releasePhaseIfDone(m,state)
 end)
end)
function phaseSkill:OnProjectileThink_ExtraData(pos,data)
 require("winter.io_r7").thinkTracking(pos,data)
end
function phaseSkill:OnProjectileHit_ExtraData(target,loc,extra)
 if not require("winter.io_r7").endTracking(extra) then return true end
 local id=extra and tonumber(extra.wcPhaseShot)
 local shot=id and self.wcPhaseShots and self.wcPhaseShots[id]
 if not shot then return true end
 self.wcPhaseShots[id]=nil
 if shot.state and shot.state.shotIds then shot.state.shotIds[id]=nil end
 releasePhaseIfDone(shot.m,shot.state)
 if shot.resolved or shot.epoch~=X.epoch then return true end
 shot.resolved=true
 if shot.state and shot.state.cancelled then return true end
 local h=shot.caster
 if not X.live(h) or h.wcGone or not X.live(target) then return true end
 if target.IsAttackImmune and target:IsAttackImmune() then return true end
 h:PerformAttack(target,true,true,true,false,false,false,false)
 return true
end
if phaseSkill then
 function phaseSkill:GetCooldown(i) return sfCooldown(self,"puck_phase_shift","puck_9",i) end
end
local function cleanupDome(m,dEntry)
 if not dEntry or dEntry.cleaned then return end
 dEntry.cleaned=true
 if dEntry.id then X.cut(dEntry.id) dEntry.id=nil end
 if dEntry.dome then
  for i=#R.domes,1,-1 do
   if R.domes[i]==dEntry.dome then table.remove(R.domes,i) end
  end
  dEntry.dome=nil
 end
 if m and m.domes then m.domes[dEntry]=nil end
end
function P.cast(m,e,h,on)
 if not e or e.unit~=h or not e.ability then return end
 local a=e.ability local k=a:GetAbilityName()
 if k=="puck_waning_rift" then
  adjustNativeCooldown(h,a,"puck_6")
  if on[2]==1 then
   X.timer(h,.03,function()
    if not X.live(h) or not m.on or m.on[2]==0 then return end
    local p=h:GetAbsOrigin() local r=(R.val(a,"radius",400)+sfStat(h,"puck_5"))*.5
    local domeLife=C.dome+sfStat(h,"puck_7")
    local dome={h=h,p=p,r=r,t=X.now()+domeLife,a=a,epoch=X.epoch}
    table.insert(R.domes,dome)
    local id=X.particle("dome",p,r)
    local dEntry={id=id,dome=dome}
    m.domes=m.domes or {} m.domes[dEntry]=true
    X.timer(h,domeLife,function() end,function() cleanupDome(m,dEntry) end)
   end)
  end
 end
end
local function cleanupCoil(m,c)
 if not c or c.cleaned then return end
 c.cleaned=true c.cancelled=true
 if c.id then X.cut(c.id) c.id=nil end
 if c.links then
  for v,fx in pairs(c.links) do
   X.cut(fx) c.links[v]=nil
   if X.valid(v) then v:RemoveModifierByName("modifier_wc_leashP") end
  end
 end
 if m and m.coil==c then m.coil=nil end
end
function P.cleanup(m)
 if not m then return end
 if m.orb then cleanupOrb(m,m.orb) end
 if X.valid(m.h) then
  local j=m.h:FindAbilityByName("wc_jaunt")
  if j then j:SetActivated(false) end
 end
 if m.phases then
  local list={}
  for state in pairs(m.phases) do list[#list+1]=state end
  for _,state in ipairs(list) do cleanupPhase(m,state) end
  m.phases=nil
 end
 m.phase=nil
 if m.coil then cleanupCoil(m,m.coil) end
 if m.domes then
  local list={}
  for dEntry in pairs(m.domes) do list[#list+1]=dEntry end
  for _,dEntry in ipairs(list) do cleanupDome(m,dEntry) end
  m.domes=nil
 end
end
local function bind(m,c,initial)
 local h,o=m.h,c.o
 if not o then return end
 local coilRad=o:GetSpecialValueFor("coil_radius")+sfStat(h,"puck_12")
 local initDmg=o:GetSpecialValueFor("coil_initial_damage")+sfStat(h,"puck_11")
 R.foes(h,c.p,coilRad,function(v)
  if c.links[v] then return end
  if not c.seen[v] then c.seen[v]=true X.hurt(h,o,v,initDmg) end
  if X.live(v) then
   c.links[v]=R.line("rope",c.p,v:GetAbsOrigin())
   if not BossImmunity.isBoss(v) then R.buff(h,v,"leashP",c.t-X.now(),o) end
  end
 end)
end
R.mod("leashP",nil,{[MODIFIER_STATE_TETHERED]=true})
local anchorAb=R.skill("anchor","puck_dream_coil",function(m,a,o,h,u,p)
 if not o then return end
 if m.coil then cleanupCoil(m,m.coil) end
 local c={o=o,origin=p,p=p,t=X.now()+o:GetSpecialValueFor("coil_duration")+sfStat(h,"puck_13"),links={},seen={},epoch=X.epoch}
 m.coil=c c.id=X.particle("coil",p)
 h:EmitSound("Hero_Puck.Dream_Coil")
 bind(m,c,true)
 local nextShot=X.now() local broken={}
 local count=RandomInt(4,5) local period=(c.t-X.now())/(count+1) local nextMove=X.now()+period
 X.timer(h,0,function()
  if X.now()>=c.t or c.cancelled or m.coil~=c then return end
  if count>0 and X.now()>=nextMove then
   count=count-1 nextMove=nextMove+period
   -- R7 §17.3.12: Final evenly-spaced pulse pulls all tethered targets back to original cast point!
   local dest=(count==0) and c.origin or X.safe(h,c.p,c.p+RandomVector(RandomInt(450,950)))
   local delta=dest-c.p c.p=dest ParticleManager:SetParticleControl(c.id,0,dest)
   for v,fx in pairs(c.links) do if X.live(v) then
    if not BossImmunity.isBoss(v) then FindClearSpaceForUnit(v,v:GetAbsOrigin()+delta,true) end
    ParticleManager:SetParticleControl(fx,0,dest)
   end end
   bind(m,c,false)
  end
  if h:HasScepter() and X.live(h) and X.now()>=nextShot then
   nextShot=X.now()+h:GetSecondsPerAttack(false)*100/R.val(o,"attack_rate_pct",90)
   for v in pairs(c.links) do if X.live(v) then h:PerformAttack(v,true,true,true,false,true,false,false) end end
   for v,untilTime in pairs(broken) do
    if X.live(v) and X.now()<untilTime and v:IsStunned() then h:PerformAttack(v,true,true,true,false,true,false,false) else broken[v]=nil end
   end
  end
  for v,fx in pairs(c.links) do
   if not X.live(v) or (v:GetAbsOrigin()-c.p):Length2D()>o:GetSpecialValueFor("coil_break_radius") then
    X.cut(fx) c.links[v]=nil
    if X.live(v) then
     v:RemoveModifierByName("modifier_wc_leashP")
     broken[v]=X.now()+o:GetSpecialValueFor("coil_stun_duration")
     X.hurt(h,o,v,o:GetSpecialValueFor("coil_break_damage")+sfStat(h,"puck_11"))
     if not BossImmunity.isBoss(v) then v:AddNewModifier(h,o,"modifier_stunned",{duration=o:GetSpecialValueFor("coil_stun_duration")}) end
    end
   else ParticleManager:SetParticleControl(fx,1,v:GetAbsOrigin()+Vector(0,0,90)) end
  end
  return .03
 end,function() cleanupCoil(m,c) end)
end)
if anchorAb then
 function anchorAb:GetCooldown(i) return sfCooldown(self,"puck_dream_coil","puck_14",i) end
end
R.skill("shiftcoil","puck_dream_coil",function(m,a,o,h,u,p)
 local c=m.coil
 if not c or not c.o or c.shifted or c.t<=X.now() then return end
 local offsets={}
 for v in pairs(c.links) do if X.live(v) then offsets[v]=v:GetAbsOrigin()-c.p end end
 c.p=p c.shifted=true
 ParticleManager:SetParticleControl(c.id,0,p)
 for v,d in pairs(offsets) do
  if not BossImmunity.isBoss(v) then FindClearSpaceForUnit(v,p+d,true) end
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
 if m.coil and (m.coil.t<X.now() or m.coil.epoch~=X.epoch or not h:IsAlive() or on[4]==0) then cleanupCoil(m,m.coil) end
 if on[4]==1 then R.swap(m,"anchor",true) end
 R.swap(m,"shiftcoil",false)
 if on[4]==0 then R.swap(m,"anchor",false) end
end
end
