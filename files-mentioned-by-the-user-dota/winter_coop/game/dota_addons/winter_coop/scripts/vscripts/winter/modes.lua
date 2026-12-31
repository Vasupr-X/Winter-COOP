return function(R)
local BossImmunity=require("winter.boss_immunity")
local ArenaCfg=require("winter.arena_cfg")
local X=R.X
local S,F=R.modules.silencer,R.modules.batrider
local cfg=require("winter.complex_cfg")
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or type(pid)~="number" or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 if not okV or type(val)~="number" then return 0 end
 return val
end
local vow=R.skill("vow","silencer_glaives_of_wisdom",function(m,a,o,h)
 m.vow=a:GetToggleState()
 if m.vow then
  R.buff(h,h,"vow",-1,a)
 else
  h:RemoveModifierByName("modifier_wc_vow") a:StartCooldown(cfg.silence.cd)
 end
end,"toggle")
-- [П] Delegate mana cost to base Glaives of Wisdom so wc_vow never costs 0 mana.
function vow:GetManaCost(i)
 local h=self.GetCaster and self:GetCaster()
 local o=h and h:FindAbilityByName("silencer_glaives_of_wisdom")
 local cost=o and o.GetManaCost and o:GetManaCost(i) or 0
 return (cost and cost>0) and cost or 15
end
local curseFx=setmetatable({},{__mode="k"})
function S.healCurseAlly(h,v,a,dt)
 if not X.live(v) or not dt or dt<=0 then return 0 end
 if not X.valid(a) and X.valid(h) then
  a=h:FindAbilityByName("silencer_curse_of_the_silent") or h:FindAbilityByName("silencer_arcane_curse")
 end
 local dps=(X.valid(a) and a.GetSpecialValueFor and a:GetSpecialValueFor("damage")) or 0
 if dps<=0 then dps=45 end
 local amount=dps*dt
 v:Heal(amount,a)
 local t=X.now()
 local bucket=h and curseFx[h]
 if h and (not bucket or bucket.epoch~=X.epoch) then
  bucket=setmetatable({epoch=X.epoch},{__mode="k"})
  curseFx[h]=bucket
 end
 local rec=bucket and bucket[v]
 local fresh=not rec or not rec.started or (t-(rec.lastTick or t))>math.max(1.0,dt*3)
 if fresh then
  rec={started=true,fxAt=t,lastTick=t}
  if bucket then bucket[v]=rec end
  X.pop("healJ",nil,nil,v)
  -- Verified in soundevents_index.json (is_loop_hint=false, game_sounds_silencer.vsndevts precached in addon_game_mode.lua:43-44); in-game mix UNVERIFIED_L3.
  if v.EmitSound then v:EmitSound("Hero_Silencer.Curse.Cast") end
 else
  rec.lastTick=t
  if (t-(rec.fxAt or -1e9))>=1.0-1e-6 then
   X.pop("healJ",nil,nil,v)
   rec.fxAt=t
  end
 end
 return amount
end
local function canCommandArmyUnit(u)
 if not X.live(u) then return false end
 if u.IsStunned and u:IsStunned() then return false end
 if u.IsCommandRestricted and u:IsCommandRestricted() then return false end
 if u.IsCurrentlyHorizontalMotionControlled and u:IsCurrentlyHorizontalMotionControlled() then return false end
 if u.IsCurrentlyVerticalMotionControlled and u:IsCurrentlyVerticalMotionControlled() then return false end
 return true
end
function S.cleanup(m)
 if not m then return end
 if m.buff then
  for v in pairs(m.buff) do m.buff[v]=nil end
 end
 if m.words then
  for u,w in pairs(m.words) do
   if w and w.fx then X.cut(w.fx) w.fx=nil end
   m.words[u]=nil
  end
 end
 if m.army then
  for u in pairs(m.army) do
   if canCommandArmyUnit(u) and u.Stop then u:Stop() end
   m.army[u]=nil
  end
 end
 if m.armyOrders then
  for u in pairs(m.armyOrders) do m.armyOrders[u]=nil end
 end
 if m.h then
  curseFx[m.h]=nil
  if X.valid(m.h) then m.h:RemoveModifierByName("modifier_wc_vow") end
 end
 m.curseHealFx=nil
 m.vow=false
 m.moveP=nil
end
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
 local h=self:GetParent()
 local m=X.valid(h) and h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts")
 if m then m.vow=false end
 local a=self:GetAbility()
 if X.valid(a) and a:GetToggleState() then a:ToggleAbility() end
end
function S.sync(m,e,h,on)
 if on[2]==0 then
  m.vow=false
  h:RemoveModifierByName("modifier_wc_vow")
 end
 local a=R.swap(m,"vow",on[2]==1)
 local o=h:FindAbilityByName("silencer_glaives_of_wisdom")
 if a and o and a:GetLevel()>o:GetLevel() then o:SetLevel(a:GetLevel()) end
end
function S.land(m,e,h,on)
 if not m.vow or on[2]~=1 or e.attacker~=h or not e.target or not e.target.winterFoe then return end
 local a=h:FindAbilityByName("silencer_glaives_of_wisdom")
 if not X.valid(a) then return end
 local seen={}
 local function hit(u,left)
  if not X.live(u) or not X.live(h) or not X.valid(a) then return end
  seen[u]=true
  if not BossImmunity.isBoss(u) then u:AddNewModifier(h,a,"modifier_winter_mute",{duration=cfg.silence.localTime}) end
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
 m.armyOrders=m.armyOrders or {}
 for u in pairs(m.army) do
  if not X.live(u) or not go or not u:HasModifier("modifier_winter_mute") then
   if canCommandArmyUnit(u) and u.Stop then u:Stop() end
   m.army[u]=nil
   m.armyOrders[u]=nil
  elseif not canCommandArmyUnit(u) then
   m.armyOrders[u]=nil
  end
 end
 if go then
  local dir=diff:Normalized()
  local stepVec=dir*220
  R.foes(h,p,FIND_UNITS_EVERYWHERE,function(u)
   if not BossImmunity.isBoss(u) and u:HasModifier("modifier_winter_mute") and canCommandArmyUnit(u) then
    local dest=u:GetAbsOrigin()+stepVec
    local prev=m.armyOrders[u]
    local sameDir=prev and prev.dir and (prev.dir.x*dir.x+prev.dir.y*dir.y)>0.96
    local nearPrev=prev and prev.dest and (dest-prev.dest):Length2D()<100
    m.army[u]=true
    if not (sameDir and nearPrev) then
     m.armyOrders[u]={dir=dir,dest=dest}
     if u.MoveToPosition then u:MoveToPosition(dest) end
    end
   end
  end)
 end
end
local air=R.mod("air",{MODIFIER_PROPERTY_VISUAL_Z_DELTA},{[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_UNSELECTABLE]=true})
function air:GetVisualZDelta() return math.min(1,self:GetElapsedTime()*2)*420 end
local function clearBombs(list)
 if not list then return end
 for i=#list,1,-1 do
  local b=list[i]
  b.cancelled=true
  X.cut(b.marker) X.cut(b.trail)
  X.remove(b.model)
  b.marker=nil b.trail=nil b.model=nil
  table.remove(list,i)
 end
end
local function land(m,reason)
 local s=m and m.air
 if not s then return end
 m.air=nil
 local h=m.h
 if reason=="cleanup" or (X.valid(h) and h.wcGone) then clearBombs(s.bombs) end
 if not X.valid(h) then return end
 h:RemoveModifierByName("modifier_wc_air")
 if X.valid(s.e) and X.valid(s.a) then
  h:SwapAbilities(s.slot,"wc_salvo",true,false)
 end
 if X.valid(s.e) then s.e:SetHidden(false) s.e:SetActivated(true) end
 if X.valid(s.a) then s.a:SetHidden(true) end
 for a in pairs(s.saved) do if X.valid(a) then a:SetActivated(true) a:SetHidden(false) end end
 if X.live(h) then
  FindClearSpaceForUnit(h,s.p,true)
  local p=h:GetAbsOrigin()
  if ParticleManager and ParticleManager.CreateParticle and X.fx and X.fx.blastBat then
   local blastFx=ParticleManager:CreateParticle(X.fx.blastBat,PATTACH_WORLDORIGIN,nil)
   if blastFx~=nil then
    if ParticleManager.SetParticleControl then
     ParticleManager:SetParticleControl(blastFx,0,p)
     ParticleManager:SetParticleControl(blastFx,3,p)
     ParticleManager:SetParticleControl(blastFx,5,p)
    end
    local okTr,tr=pcall(require,"winter.trace")
    if okTr and tr and tr.particlePop then tr.particlePop(blastFx,"blastBat",X.fx.blastBat,nil,p,220) end
    if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(blastFx) end
   end
  end
 end
 if reason~="cleanup" and F.sync and m.on then F.sync(m,nil,h,m.on) end
end
local prevCleanup=F.cleanup
F.cleanup=function(m)
 land(m,"cleanup")
 if prevCleanup then prevCleanup(m) end
end
local airraid=R.skill("airraid","batrider_flamebreak",function(m,a,o,h)
 if m.air then return end
 if h.HasModifier and (h:HasModifier("modifier_wc_lasso_reverse_orbit") or h:HasModifier("modifier_wc_lasso_reverse_throw")) then
  if a and a.EndCooldown then a:EndCooldown() end
  return
 end
 local e=h:GetAbilityByIndex(2)
 local b=h:FindAbilityByName("wc_salvo") or h:AddAbility("wc_salvo")
 if not e or not b then return end
 b:SetLevel(a:GetLevel())
 local s={slot=e:GetAbilityName(),e=e,a=b,p=h:GetAbsOrigin(),saved={},bombs={}}
 m.air=s
 for i=0,5 do
  local k=h:GetAbilityByIndex(i)
  if k and k~=e and k~=b and not k:IsHidden() and k:IsActivated() then s.saved[k]=true k:SetActivated(false) k:SetHidden(true) end
 end
 h:SwapAbilities(s.slot,"wc_salvo",false,true) e:SetHidden(true) b:SetHidden(false)
 local airDur=math.max(0.1,(cfg.air.time or 16)+sfStat(h,"batrider_8"))
 R.buff(h,h,"air",airDur,a)
 X.timer(h,.1,function()
  if X.live(h) and m.air==s and h:HasModifier("modifier_wc_air") then return .1 end
 end,function() if m.air==s then land(m) end end)
end,true)
function airraid:GetCooldown(i)
 local h=self.GetCaster and self:GetCaster()
 local o=(not IsServer or IsServer()) and X.valid(h) and h.FindAbilityByName and h:FindAbilityByName("batrider_flamebreak") or nil
 local base=(o and type(o.GetCooldown)=="function" and o:GetCooldown(i)) or 0
 if base<=0 then
  base=(self.BaseClass and self.BaseClass.GetCooldown and self.BaseClass.GetCooldown(self,i)) or 0
 end
 if base<=0 then return 0 end
 local delta=sfStat(h,"batrider_7")
 return delta~=0 and math.max(0.1,base+delta) or base
end
R.skill("salvo","batrider_flamebreak",function(m,a,o,h,u,p)
 if not m.air then return end
 p=GetGroundPosition(p,h)
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  p=GetGroundPosition(ArenaCfg.clampPointToCourt(Vector(0,0,0),p),h)
 end
 if GridNav and (not GridNav:IsTraversable(p) or GridNav:IsBlocked(p)) then a:EndCooldown() return end
 m.air.p=p
 local radius=R.val(o,"explosion_radius",400)+sfStat(h,"batrider_6")
 local fallTime=cfg.air.fallTime or 0.85
 local stagger=cfg.air.stagger or 0.22
 local skyH=math.min(cfg.air.skyHeight or 650,650)
 local skyDrift=cfg.air.skyDrift or 240
 local scale=cfg.air.bombScale or 2.2
 local bombs=m.air.bombs
 for i=1,3 do
  local theta=(i-1)*2.0944+0.35
  local offsetDir=Vector(math.cos(theta),math.sin(theta),0)
  local rawQ=p+offsetDir*cfg.air.spacing
  if ArenaCfg and ArenaCfg.clampPointToCourt then
   rawQ=ArenaCfg.clampPointToCourt(Vector(0,0,0),rawQ)
  end
  local q=GetGroundPosition(rawQ,h)
  if GridNav and (not GridNav:IsTraversable(q) or GridNav:IsBlocked(q)) then
   local found=nil
   for _,frac in ipairs({0.66,0.33}) do
    local candRaw=p+offsetDir*(cfg.air.spacing*frac)
    if ArenaCfg and ArenaCfg.clampPointToCourt then
     candRaw=ArenaCfg.clampPointToCourt(Vector(0,0,0),candRaw)
    end
    local cand=GetGroundPosition(candRaw,h)
    if GridNav:IsTraversable(cand) and not GridNav:IsBlocked(cand) then
     found=cand
     break
    end
   end
   q=found or p
  end
  local delay=(i-1)*stagger
  local skyOrigin=q-offsetDir*skyDrift+Vector(0,0,skyH)
  local bomb={cancelled=false}
  bombs[#bombs+1]=bomb
  -- Single ground AoE warning indicator (no double CP1 write, no overlapping ring).
  -- UNVERIFIED_CP: gyro_calldown_marker.vpcf CP1 layout pending L3 check.
  local markerPath=(X.fx and X.fx.calldownMarker) or "particles/units/heroes/hero_gyrocopter/gyro_calldown_marker.vpcf"
  bomb.marker=ParticleManager:CreateParticle(markerPath,PATTACH_WORLDORIGIN or 0,nil)
  if bomb.marker~=nil and ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(bomb.marker,0,q)
   ParticleManager:SetParticleControl(bomb.marker,1,Vector(radius,radius,radius))
  end
  local okTr,tr=pcall(require,"winter.trace")
  if bomb.marker~=nil and okTr and tr and tr.particleCreate then tr.particleCreate(bomb.marker,"calldownMarker",markerPath,nil,q,radius) end
  local function cleanupBomb(immediateTrail)
   X.cut(bomb.marker)
   if bomb.trail~=nil then
    local trId=bomb.trail
    bomb.trail=nil
    if immediateTrail and ParticleManager and ParticleManager.DestroyParticle then
     local okT,trMod=pcall(require,"winter.trace")
     if okT and trMod and trMod.particleDestroy then pcall(trMod.particleDestroy,trId) end
     pcall(ParticleManager.DestroyParticle,ParticleManager,trId,true)
     if ParticleManager.ReleaseParticleIndex then pcall(ParticleManager.ReleaseParticleIndex,ParticleManager,trId) end
    else
     X.cut(trId)
    end
   end
   X.remove(bomb.model)
   bomb.marker=nil bomb.model=nil
  end
  local launched=false
  X.timer(h,delay,function()
   if bomb.cancelled or not X.valid(h) or h.wcGone then cleanupBomb() return end
   local dropStart=X.now()
   local flightDelta=q-skyOrigin
   local flightDir=flightDelta:Normalized()
   local flightSpeed=math.max(200,flightDelta:Length()/math.max(0.1,fallTime))
   local yaw=VectorToAngles(Vector(flightDir.x,flightDir.y,0)).y
   -- Verified in soundevents_index.json (is_loop_hint=false, game_sounds_batrider.vsndevts); explicit precache gap UNVERIFIED_L3.
   EmitSoundOnLocationWithCaster(q,"Hero_Batrider.Flamebreak",h)
   -- Cohesive bomb visuals: batrider_molotov.vmdl (in vpk_paths.txt) + full parent batrider_flamebreak.vpcf (CP1=velocity per C_INIT_VelocityFromCP; CP3/4/5).
   -- UNVERIFIED_L3: batrider_flamebreak.vpcf unparsed children & CP4/CP5 live semantics pending L3 check.
   bomb.model=X.prop("molotov",skyOrigin,scale)
   bomb.trail=X.particle("pitchTrail",skyOrigin)
   if bomb.trail~=nil and ParticleManager and ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(bomb.trail,0,skyOrigin)
    ParticleManager:SetParticleControl(bomb.trail,1,flightDir*flightSpeed)
    ParticleManager:SetParticleControl(bomb.trail,2,Vector(flightSpeed,0,0))
    ParticleManager:SetParticleControl(bomb.trail,3,skyOrigin)
    ParticleManager:SetParticleControl(bomb.trail,4,q)
    ParticleManager:SetParticleControl(bomb.trail,5,q)
   end
   X.log("SALVO_DROP",h,nil,i,q,radius,fallTime)
   launched=true
   X.timer(h,0,function()
    if bomb.cancelled or not X.valid(h) or h.wcGone then return end
    local f=math.min(1,(X.now()-dropStart)/fallTime)
    -- Smooth gravity-accelerated descent curve synced to exact landing at f=1
    local horiz=skyOrigin+(q-skyOrigin)*f
    local z=skyOrigin.z*(1-f*f)+q.z*(f*f)
    local curPos=Vector(horiz.x,horiz.y,z)
    if X.valid(bomb.model) then
     bomb.model:SetAbsOrigin(curPos)
     bomb.model:SetAngles(f*640,yaw,0)
    end
    if bomb.trail~=nil and ParticleManager and ParticleManager.SetParticleControl then
     ParticleManager:SetParticleControl(bomb.trail,0,curPos)
     ParticleManager:SetParticleControl(bomb.trail,3,curPos)
    end
    if f<1 then return .02 end
    -- Immediate trail destroy suppresses duplicate end_cap explosion child before F.explode spawns radius-scaled blastBat.
    cleanupBomb(true)
    if X.valid(o) then F.explode(m,h,o,q) end
   end,function()
    cleanupBomb()
   end)
  end,function()
   if bomb.cancelled or not launched then cleanupBomb() end
  end)
 end
end,true)
end