local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local C=require("winter.second_cfg").drow_ranger
local D={}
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
if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_drow_slide","winter/modifier_wc_drow_slide",LUA_MODIFIER_MOTION_HORIZONTAL or 1)
end
modifier_wc_gust_ice=class({})
function modifier_wc_gust_ice:IsPurgable() return false end
function modifier_wc_gust_ice:CheckState()
 return {[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_UNSELECTABLE]=true,[MODIFIER_STATE_NO_HEALTH_BAR]=true,[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_MAGIC_IMMUNE]=true}
end
local M=require("winter.complex_cfg").mark
X.models.snowman="models/props_frostivus/frostivus_snowman.vmdl"
X.fx.snowForm="particles/econ/events/frostivus/frostivus_snowman_cast.vpcf"
X.fx.snowBreak="particles/hw_fx/snowball_summon_aoe_snow_burst.vpcf"
-- VPK-verified in auto-7052/auto/vpk_paths.txt (lines 87123-87127, 100926-100950);
-- exact CP semantics UNVERIFIED_IN_LOCAL_CATALOG (L3 Particle Editor).
X.fx.shardProj=X.fx.shardProj or "particles/units/heroes/hero_tusk/tusk_ice_shards_projectile.vpcf"
X.fx.shard=X.fx.shard or "particles/units/heroes/hero_tusk/tusk_ice_shards_model.vpcf"
X.fx.shardCrystal=X.fx.shardCrystal or "particles/units/heroes/hero_tusk/tusk_ice_shards_crystal.vpcf"
X.fx.shardBurst=X.fx.shardBurst or "particles/units/heroes/hero_tusk/tusk_ice_shards_ground_burst.vpcf"
X.fx.shardBase=X.fx.shardBase or "particles/units/heroes/hero_tusk/tusk_ice_shards_base.vpcf"
X.fx.msProj=X.fx.msProj or "particles/units/heroes/hero_drow/drow_multishot_proj_linear_proj.vpcf"
X.fx.msLaunch=X.fx.msLaunch or "particles/units/heroes/hero_drow/drow_multishot_proj_launch.vpcf"
X.fx.msHit=X.fx.msHit or "particles/units/heroes/hero_drow/drow_multishot_proj_explosion.vpcf"
-- Soundevent file soundevents/game_sounds_heroes/game_sounds_drowranger.vsndevts is VPK-verified;
-- exact internal event names below are UNVERIFIED_L3.
local MS_SOUND_CHANNEL="Hero_DrowRanger.Multishot.Channel" -- UNVERIFIED_L3
local MS_SOUND_ATTACK="Hero_DrowRanger.Multishot.Attack" -- UNVERIFIED_L3
local MS_DMG_PCT_FALLBACK={80,100,120,140}
local function clearSnowParts(u)
 if not u or not u.wcSnowParts then return end
 for _,obj in ipairs(u.wcSnowParts) do X.remove(obj) end
 u.wcSnowParts=nil
 u.wcSnowToken=(u.wcSnowToken or 0)+1
end
local function emitSnowBreak(pos,r,isPop)
 if not ParticleManager or not ParticleManager.CreateParticle or not X.fx.snowBreak then return nil end
 if isPop then
  local id=ParticleManager:CreateParticle(X.fx.snowBreak,PATTACH_WORLDORIGIN,nil)
  if id~=nil then
   if ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(id,0,pos)
    if r then ParticleManager:SetParticleControl(id,1,Vector(r,r,r)) end
    ParticleManager:SetParticleControl(id,3,pos)
   end
   local okTr,tr=pcall(require,"winter.trace")
   if okTr and tr and tr.particlePop then tr.particlePop(id,"snowBreak",X.fx.snowBreak,nil,pos,r) end
   if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(id) end
  end
  return id
 end
 local id=X.particle("snowBreak",pos,r)
 if id~=nil and ParticleManager.SetParticleControl then
  ParticleManager:SetParticleControl(id,3,pos)
 end
 return id
end
local function popCp3OnUnit(key,u)
 local path=X.fx and X.fx[key]
 if not path or not u or not ParticleManager or not ParticleManager.CreateParticle then return nil end
 local attach=rawget(_G,"PATTACH_ABSORIGIN_FOLLOW") or PATTACH_WORLDORIGIN
 local id=ParticleManager:CreateParticle(path,attach,u)
 if id~=nil then
  local pos=u.GetAbsOrigin and u:GetAbsOrigin() or nil
  local ptAttach=rawget(_G,"PATTACH_POINT_FOLLOW") or attach
  if ParticleManager.SetParticleControlEnt then
   ParticleManager:SetParticleControlEnt(id,3,u,ptAttach,"attach_hitloc",pos or Vector(0,0,0),true)
  elseif pos and ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(id,3,pos)
  end
  local okTr,tr=pcall(require,"winter.trace")
  if okTr and tr and tr.particlePop then tr.particlePop(id,key,path,u,pos,nil) end
  if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(id) end
 end
 return id
end
D.clearSnowParts=clearSnowParts
function D.bonus(m,u)
 local v=m.marks[u]
 return v and v.at>X.now() and (M.crit+sfStat(m.h,"drow_ranger_12")) or 0
end
function D.tick(m)
 local h,t=m.h,X.now() local n=0
 for u,v in pairs(m.marks) do
  if not X.live(u) or v.at<=t or m.on[4]==0 or not X.live(h) then X.cut(v.fx) m.marks[u]=nil else n=n+1 end
 end
 m.markCount=n
 if m.on[4]==0 or not X.live(h) or n>=M.max or t<(m.nextMark or 0) then return end
 local a=h:FindAbilityByName("drow_ranger_marksmanship")
 if not a or a:GetLevel()==0 then return end
 local pool={}
 for _,v in ipairs(X.all(h,h:GetAbsOrigin(),h:Script_GetAttackRange())) do
  if v.winterFoe and v~=h:GetAttackTarget() and not m.marks[v] then pool[#pool+1]=v end
 end
 if #pool>0 then
  local u=pool[RandomInt(1,#pool)]
  m.marks[u]={at=t+RandomFloat(unpack(M.life)),fx=X.particle("scroll",nil,nil,u)}
  m.nextMark=t+RandomFloat(unpack(M.gap))
 end
end
function D.consume(m,u)
 if m.marks[u] then X.cut(m.marks[u].fx) m.marks[u]=nil X.pop("flashJ",nil,nil,u) end
end
modifier_wc_bite_ice=class({})
function modifier_wc_bite_ice:OnCreated()
 if IsServer() then self:StartIntervalThink(.5) end
end
function modifier_wc_bite_ice:OnIntervalThink()
 X.hurt(self:GetCaster(),self:GetAbility(),self:GetParent(),M.dps*.5)
end
function modifier_wc_bite_ice:OnDestroy()
 if not IsServer() then return end
 local u=self:GetParent()
 local h=self:GetCaster()
 if X.valid(u) then
  local pos=u:GetAbsOrigin()
  clearSnowParts(u)
  emitSnowBreak(pos,140,true)
  X.pop("snowend",pos,120)
  EmitSoundOnLocationWithCaster(pos,"Hero_Tusk.Snowball.ProjectileHit",X.valid(h) and h or u)
  X.log("SNOWMAN_SHATTER",h,u,pos)
 end
end
modifier_wc_arrows=class({})
function modifier_wc_arrows:IsDebuff() return true end
function modifier_wc_arrows:GetTexture() return "drow_ranger_frost_arrows" end
function modifier_wc_arrows:OnDestroy()
 if not IsServer() then return end
 local u=self:GetParent()
 if X.valid(u) and not u:HasModifier("modifier_wc_bite_ice") then
  clearSnowParts(u)
 end
end
function modifier_wc_bite_ice:GetTexture() return "crystal_maiden_frostbite" end
function modifier_wc_bite_ice:CheckState() return {[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true} end
function modifier_wc_bite_ice:GetEffectName() return X.fx.frostbite end
function modifier_wc_bite_ice:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function D.stack(m,u)
 if not m:has("drow_ranger",1) or not X.live(u) or u:IsMagicImmune() then return end
 local h=m.h local a=h:FindAbilityByName("drow_ranger_frost_arrows")
 local b=u:AddNewModifier(h,a,"modifier_wc_arrows",{duration=C.life})
 if not b then return end
 b:IncrementStackCount()
 local stacks=b:GetStackCount()
 clearSnowParts(u)
 local parts={}
 local offsets={}
 local pos=u:GetAbsOrigin()
 local full=stacks>=C.stacks
 -- R7 §17.3.9: Keep all 3 progressive snow spheres cleanly stacked vertically (bottom -> mid -> head)
 -- so lower spheres never vanish on stack 3 and silhouette stays readable!
 local base=X.prop("snow",pos+Vector(0,0,18),0.50)
 if X.valid(base) then parts[#parts+1]=base offsets[#offsets+1]=18 end
 if stacks>=2 then
  local mid=X.prop("snow",pos+Vector(0,0,58),0.38)
  if X.valid(mid) then parts[#parts+1]=mid offsets[#offsets+1]=58 end
 end
 if full then
  local head=X.prop("snow",pos+Vector(0,0,90),0.27)
  if X.valid(head) then parts[#parts+1]=head offsets[#offsets+1]=90 end
 end
 u.wcSnowParts=parts
 local token=(u.wcSnowToken or 0)+1
 u.wcSnowToken=token
 local freezeDur=C.freeze+sfStat(h,"drow_ranger_3")
 local endAt=X.now()+(full and freezeDur or C.life)+.1
 X.timer(h,0,function()
  if not X.live(u) or u.wcSnowToken~=token or X.now()>=endAt then return end
  local cur=u:GetAbsOrigin()
  for idx,obj in ipairs(parts) do
   if X.valid(obj) then obj:SetAbsOrigin(cur+Vector(0,0,offsets[idx] or 0)) end
  end
  return .05
 end,function()
  if u.wcSnowToken==token then clearSnowParts(u) else for _,obj in ipairs(parts) do X.remove(obj) end end
 end)
 popCp3OnUnit("frosthit",u)
 X.log("ICE_STACK",h,u,stacks)
 if full then
  b:Destroy()
  if not BossImmunity.isBoss(u) then
   u:AddNewModifier(h,a,"modifier_wc_bite_ice",{duration=freezeDur})
   X.pop("snowForm",pos,120)
   u:EmitSound("hero_Crystal.frostbite")
   X.log("FROZEN",h,u,freezeDur)
  end
 end
end
function D.mode(m,on)
 local h=m.h
 if on and not m.normalBAT then
  m.normalBAT=h:GetBaseAttackTime()
  h:SetBaseAttackTime(m.normalBAT*C.interval)
 elseif not on and m.normalBAT then
  h:SetBaseAttackTime(m.normalBAT)
  m.normalBAT=nil
  h:FadeGesture(ACT_DOTA_CHANNEL_ABILITY_3)
 end
 m.power=on
end
wc_heavy=class({})
function wc_heavy:OnToggle()
 if not IsServer() then return end
 local h=self:GetCaster()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if m then
  D.mode(m,self:GetToggleState())
  X.log("HEAVY",h,nil,m.power,h:GetBaseAttackTime(),h:GetSecondsPerAttack(false))
  m:SendBuffRefreshToClients()
 end
end
local function flatNorm(v)
 if not v then return nil end
 local f=Vector(v.x or 0,v.y or 0,0)
 if f:Length2D()<=1e-3 then return nil end
 return f:Normalized()
end
local function canSettleClearSpace(u,interrupted)
 if interrupted or not X.live(u) or u.wcGone then return false end
 if u.HasModifier and (u:HasModifier("modifier_pudge_meat_hook") or u:HasModifier("modifier_wc_flight")) then return false end
 if u.IsCurrentlyHorizontalMotionControlled and u:IsCurrentlyHorizontalMotionControlled() then return false end
 if u.IsCurrentlyVerticalMotionControlled and u:IsCurrentlyVerticalMotionControlled() then return false end
 return true
end
-- R7 §17.3.9 / Pkg5: Backwards Sliding Multishot replaces cancelled Heavy Multishot (Gift 3).
-- Drow slides opposite live facing (~2.5s, MS + 150 [П]) via modifier_wc_drow_slide (Horizontal Motion Controller)
-- leaving a capped icy ground trail (cap 6, gap 0.18s) while firing native Multishot.
-- Ordinary & sliding Multishot NEVER trigger or consume 500% Marksmanship marks!
-- NOTE (L3): exact modifier name `modifier_drow_ranger_multishot` is UNVERIFIED_IN_LOCAL_CATALOG.
local function isMultishotActive(h)
 local channeling=(h.IsChanneling and h:IsChanneling()) and true or false
 local hasMod=(h.HasModifier and h:HasModifier("modifier_drow_ranger_multishot")) and true or false
 return channeling or hasMod,channeling,hasMod
end
local function sendWcAim(h,active,token)
 if not h then return end
 local pid=h.GetPlayerOwnerID and h:GetPlayerOwnerID()
 local pl=(pid~=nil and pid>=0 and PlayerResource and PlayerResource.GetPlayer) and PlayerResource:GetPlayer(pid) or nil
 if pl and CustomGameEventManager and CustomGameEventManager.Send_ServerToPlayer then
  CustomGameEventManager:Send_ServerToPlayer(pl,"wc_aim",{active=active,token=token})
 end
end
local function nativeMultishot(h)
 return h and h.FindAbilityByName and h:FindAbilityByName("drow_ranger_multishot") or nil
end
local function readNativeSpecial(ab,key,fallback)
 local v=ab and ab.GetSpecialValueFor and tonumber(ab:GetSpecialValueFor(key)) or nil
 if v and v>0 then return v end
 return fallback
end
local function stopSlideSession(h,m,session,superseded,reason)
 if not session or session.cleaned then return end
 session.cleaned=true
 session.active=false
 local finalReason=reason or (superseded and "superseded" or "completed")
 local wasInterrupted=(finalReason=="interrupted" or finalReason=="motion_controller_rejected" or finalReason=="external_hmc" or finalReason=="external_vmc" or finalReason=="stunned" or finalReason=="rooted" or finalReason=="dead_or_invalid" or finalReason=="gift_disabled" or finalReason=="motion_mod_lost")
 if session.token then
  sendWcAim(h,0,session.token)
 end
 if h and h.wcDrowAim and h.wcDrowAim.token==session.token then h.wcDrowAim=nil end
 if h and h.wcDrowSlideSession==session then h.wcDrowSlideSession=nil end
 if m and m.slideState==session then m.slideState=nil end
 if h and h.StopSound then h:StopSound(MS_SOUND_CHANNEL) end
 if h and h.FadeGesture then h:FadeGesture(ACT_DOTA_CHANNEL_ABILITY_3 or 1612) end
 local mod=session.motionMod
 session.motionMod=nil
 if X.valid(mod) then
  if mod._interrupted then wasInterrupted=true end
  mod._superseded=superseded and true or false
  mod._stopReason=finalReason
  mod._stopped=true
  mod:Destroy()
 end
 local trailFx=session.trailFx or {}
 for i=#trailFx,1,-1 do
  X.cut(trailFx[i])
  trailFx[i]=nil
 end
 if not superseded and not session.channelFinished and session.ability and session.ability.EndChannel then
  session.channelFinished=true
  session.ability:EndChannel(wasInterrupted and true or false)
 end
 if not superseded and canSettleClearSpace(h,wasInterrupted) then
  FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true)
 end
 if finalReason~="completed" and finalReason~="superseded" then
  X.log("SLIDE_ABORT",h,finalReason,session.wavesFired or 0,true,false)
 end
end
function D.cleanup(m,reason)
 local h=m and m.h
 if h and h.wcDrowSlideSession then
  stopSlideSession(h,m,h.wcDrowSlideSession,false,reason or "cleanup")
 elseif m and m.slideState and m.slideState.cleanup then
  m.slideState.cleanup(false,reason or "cleanup")
 elseif h and h.wcDrowAim then
  local tok=h.wcDrowAim.token
  h.wcDrowAim=nil
  sendWcAim(h,0,tok)
 end
end
local function emitTrailBurst(h,session)
 local t=X.now()
 if t<(session.nextTrail or 0) then return end
 local gap=C.slideTrailGap or 0.18
 local cap=C.slideTrailCap or 6
 session.nextTrail=t+gap
 local trailFx=session.trailFx
 if #trailFx>=cap then X.cut(table.remove(trailFx,1)) end
 local fxId=emitSnowBreak(GetGroundPosition(h:GetAbsOrigin(),h),nil,false)
 if fxId~=nil then
  trailFx[#trailFx+1]=fxId
  session.trailSpawned=(session.trailSpawned or 0)+1
 end
end
local function fireMultishotWave(h,ab,session,aimDir)
 local waveIdx=(session.wavesFired or 0)+1
 session.wavesFired=waveIdx
 local frostAb=h.FindAbilityByName and h:FindAbilityByName("drow_ranger_frost_arrows") or nil
 local hasFrost=(frostAb and frostAb.GetLevel and frostAb:GetLevel()>0) and 1 or 0
 local launchFx=ParticleManager and ParticleManager.CreateParticle and ParticleManager:CreateParticle(X.fx.msLaunch,PATTACH_ABSORIGIN_FOLLOW,h) or nil
 if launchFx~=nil then
  if ParticleManager.SetParticleControlForward then ParticleManager:SetParticleControlForward(launchFx,0,aimDir) end
  if ParticleManager.SetParticleControl and h.GetAbsOrigin then ParticleManager:SetParticleControl(launchFx,1,h:GetAbsOrigin()+aimDir*150) end
  if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(launchFx) end
 end
 if h.EmitSound then h:EmitSound(MS_SOUND_ATTACK) end
 local arrowCount=math.max(1,math.floor(session.arrowCount or 4))
 local spreadDeg=session.arrowAngle or 50
 local speed=session.arrowSpeed or 1300
 local width=session.arrowWidth or 90
 local range=session.arrowRange or 1100
 local baseYaw=math.atan2(aimDir.y,aimDir.x)
 local halfSpread=math.rad(spreadDeg*0.5)
 local step=arrowCount>1 and (math.rad(spreadDeg)/(arrowCount-1)) or 0
 local origin=h:GetAbsOrigin()
 for j=1,arrowCount do
  local ang=arrowCount>1 and (baseYaw-halfSpread+(j-1)*step) or baseYaw
  local dir=Vector(math.cos(ang),math.sin(ang),0)
  ProjectileManager:CreateLinearProjectile({
   Ability=ab,
   EffectName=X.fx.msProj,
   vSpawnOrigin=Vector(origin.x+dir.x*40,origin.y+dir.y*40,origin.z+80),
   fDistance=range,
   fStartRadius=width,
   fEndRadius=width,
   Source=h,
   bHasFrontalCone=false,
   bReplaceExisting=false,
   iUnitTargetTeam=DOTA_UNIT_TARGET_TEAM_ENEMY,
   iUnitTargetFlags=DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
   iUnitTargetType=DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,
   fExpireTime=X.now()+(range/speed)+0.5,
   bDeleteOnHit=true,
   vVelocity=Vector(dir.x*speed,dir.y*speed,0),
   bProvidesVision=true,
   iVisionRadius=150,
   iVisionTeamNumber=h:GetTeamNumber(),
   ExtraData={
    salvoId=session.salvo.id,
    wave=waveIdx,
    dmgPct=session.arrowDmgPct,
    hasFrost=hasFrost,
   },
  })
 end
 X.log("MULTISHOT_WAVE",h,nil,waveIdx,arrowCount,aimDir)
end
-- Steered 2.5s Backwards Sliding Multishot ability (W2-1 / KB §17.3.9).
-- Uses existing wc_aim / wc_cursor protocol without conflicting with Techies wcJump.
-- Strictly NEVER triggers or consumes 500% Marksmanship marks.
wc_drow_slide_multishot=class({})
function wc_drow_slide_multishot:GetChannelTime()
 return C.slideDuration or 2.5
end
function wc_drow_slide_multishot:GetCooldown(i)
 local h=self:GetCaster()
 local o=nativeMultishot(h)
 local base=(o and o.GetCooldown and o:GetCooldown(i)) or (self.BaseClass and self.BaseClass.GetCooldown and self.BaseClass.GetCooldown(self,i)) or 0
 if base<=0 then return 0 end
 return math.max(0.1,base+sfStat(h,"drow_ranger_9"))
end
function wc_drow_slide_multishot:GetManaCost(i)
 local o=nativeMultishot(self:GetCaster())
 if o and o.GetManaCost then return o:GetManaCost(i) end
 if self.BaseClass and self.BaseClass.GetManaCost then return self.BaseClass.GetManaCost(self,i) end
 return 0
end
function wc_drow_slide_multishot:GetCastRange(p,u)
 local o=nativeMultishot(self:GetCaster())
 if o and o.GetCastRange then return o:GetCastRange(p,u) end
 if self.BaseClass and self.BaseClass.GetCastRange then return self.BaseClass.GetCastRange(self,p,u) end
 return 0
end
function wc_drow_slide_multishot:OnSpellStart()
 if not IsServer() then return end
 local h=self:GetCaster()
 if not X.live(h) then return end
 local m=h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts") or nil
 if m and m.on and m.on[3]~=1 then
  if self.EndChannel then self:EndChannel(true) end
  return
 end
 if h.wcDrowSlideSession then
  stopSlideSession(h,m,h.wcDrowSlideSession,true,"superseded")
 elseif m and m.slideState and m.slideState.cleanup then
  m.slideState.cleanup(true,"superseded")
 end
 local dur=C.slideDuration or 2.5
 local native=nativeMultishot(h)
 local lvl=math.max(1,math.min(4,(self.GetLevel and self:GetLevel()) or (native and native.GetLevel and native:GetLevel()) or 1))
 -- Native Multishot fires 3 waves over 1.75s (~0.58s/wave); over our 2.5s slide channel, 4 waves (wave_count+1) keeps ~0.7s/wave pacing.
 local waveCount=math.max(1,math.floor(readNativeSpecial(native,"wave_count",3))+1)
 local arrowCount=math.max(1,math.floor(readNativeSpecial(native,"arrow_count_per_wave",4)))
 local arrowAngle=readNativeSpecial(native,"arrow_angle",50)
 local arrowSpeed=readNativeSpecial(native,"arrow_speed",1300)
 local arrowWidth=readNativeSpecial(native,"arrow_width",90)
 local rangeBase=readNativeSpecial(native,"arrow_range_base",475)
 local rangeMult=readNativeSpecial(native,"arrow_range_multiplier",1)
 local atkRange=(h.Script_GetAttackRange and h:Script_GetAttackRange()) or 625
 local arrowRange=rangeBase+atkRange*rangeMult+sfStat(h,"drow_ranger_8")
 local arrowDmgPct=readNativeSpecial(native,"arrow_damage_pct",MS_DMG_PCT_FALLBACK[lvl] or 80)+sfStat(h,"drow_ranger_7")
 local firstWave=0.15
 local lastWave=math.max(firstWave,dur-0.25)
 local waveTimes={}
 if waveCount==1 then
  waveTimes[1]=firstWave
 else
  local gap=(lastWave-firstWave)/(waveCount-1)
  for w=1,waveCount do waveTimes[w]=firstWave+(w-1)*gap end
 end
 local started=X.now()
 local cursorPos=self.GetCursorPosition and self:GetCursorPosition() or nil
 local origin=h:GetAbsOrigin()
 local initAim=(cursorPos and flatNorm(cursorPos-origin)) or flatNorm(h:GetForwardVector()) or Vector(1,0,0)
 local initTarget=cursorPos or (origin+initAim*500)
 local slideDir=Vector(-initAim.x,-initAim.y,0)
 local token=DoUniqueString("drow_ms_")
 local salvoId=DoUniqueString("drow_salvo_")
 local salvo={id=salvoId,epoch=X.epoch,waveHits={}}
 self._salvos=self._salvos or {}
 self._salvos[salvoId]=salvo
 X.timer(h,dur+(arrowRange/arrowSpeed)+1.5,function() end,function()
  if self._salvos and self._salvos[salvoId]==salvo then self._salvos[salvoId]=nil end
 end)
 local session={
  token=token,
  ability=self,
  started=started,
  duration=dur,
  aimDir=initAim,
  slideDir=slideDir,
  waveTimes=waveTimes,
  wavesFired=0,
  arrowCount=arrowCount,
  arrowAngle=arrowAngle,
  arrowSpeed=arrowSpeed,
  arrowWidth=arrowWidth,
  arrowRange=arrowRange,
  arrowDmgPct=arrowDmgPct,
  salvo=salvo,
  trailFx={},
  trailSpawned=0,
  nextTrail=started,
  active=true,
  cleaned=false,
  channelFinished=false,
  customMultishot=true,
  motionMod=nil,
 }
 session.cleanup=function(superseded,reason)
  stopSlideSession(h,m,session,superseded,reason)
 end
 h.wcDrowAim={token=token,targetPos=initTarget,updatedAt=started}
 h.wcDrowSlideSession=session
 if m then m.slideState=session end
 sendWcAim(h,1,token)
 if h.SetForwardVector then h:SetForwardVector(initAim) end
 if h.StartGesture then h:StartGesture(ACT_DOTA_CHANNEL_ABILITY_3 or 1612) end
 if h.EmitSound then h:EmitSound(MS_SOUND_CHANNEL) end
 local mod=h.AddNewModifier and h:AddNewModifier(h,self,"modifier_wc_drow_slide",{
  duration=dur,
  dir_x=slideDir.x,
  dir_y=slideDir.y,
  bonus_speed=C.slideBonusSpeed or 150,
  custom_multishot=1,
 }) or nil
 if not mod or mod._motionRejected then
  stopSlideSession(h,m,session,false,"motion_controller_rejected")
  return
 end
 session.motionMod=mod
 if mod.BindState then
  mod:BindState(session,function(superseded,reason)
   stopSlideSession(h,m,session,superseded,reason)
  end)
 end
 emitTrailBurst(h,session)
 X.log("SLIDE_MULTISHOT",h,nil,dur,waveCount,arrowCount)
end
function wc_drow_slide_multishot:OnChannelThink(flInterval)
 if not IsServer() then return end
 local h=self:GetCaster()
 local session=h and h.wcDrowSlideSession
 if not session or session.cleaned then return end
 local m=h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts") or nil
 if not X.live(h) then stopSlideSession(h,m,session,false,"dead_or_invalid") return end
 if m and m.on and m.on[3]~=1 then stopSlideSession(h,m,session,false,"gift_disabled") return end
 if h.IsStunned and h:IsStunned() then stopSlideSession(h,m,session,false,"stunned") return end
 if h.IsRooted and h:IsRooted() then stopSlideSession(h,m,session,false,"rooted") return end
 if session.motionMod and not X.valid(session.motionMod) then stopSlideSession(h,m,session,false,"motion_mod_lost") return end
 local targetPos=h.wcDrowAim and h.wcDrowAim.targetPos or nil
 local liveAim=targetPos and flatNorm(targetPos-h:GetAbsOrigin()) or nil
 if liveAim then
  session.aimDir=liveAim
  if h.SetForwardVector then h:SetForwardVector(liveAim) end
 end
 local aimDir=session.aimDir or flatNorm(h:GetForwardVector()) or Vector(1,0,0)
 local slideDir=Vector(-aimDir.x,-aimDir.y,0)
 session.slideDir=slideDir
 if X.valid(session.motionMod) and session.motionMod.SetSlideDir then
  session.motionMod:SetSlideDir(slideDir)
 end
 emitTrailBurst(h,session)
 local elapsed=X.now()-session.started
 while session.wavesFired<#session.waveTimes and elapsed+1e-6>=session.waveTimes[session.wavesFired+1] do
  fireMultishotWave(h,self,session,aimDir)
 end
end
function wc_drow_slide_multishot:OnChannelFinish(bInterrupted)
 if not IsServer() then return end
 local h=self:GetCaster()
 local session=h and h.wcDrowSlideSession
 if not session then return end
 session.channelFinished=true
 local m=h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts") or nil
 stopSlideSession(h,m,session,false,bInterrupted and "interrupted" or "completed")
end
function wc_drow_slide_multishot:OnProjectileHit_ExtraData(u,p,extra)
 if not IsServer() then return true end
 if not u or (u.IsNull and u:IsNull()) then return true end
 local salvo=self._salvos and extra and self._salvos[extra.salvoId]
 if not salvo or salvo.epoch~=X.epoch then return true end
 local h=self:GetCaster()
 if not X.valid(h) or h.wcGone then return true end
 if not X.live(u) or (not u.winterFoe and not u.wcPractice) then return false end
 local wave=tonumber(extra.wave) or 0
 local hits=salvo.waveHits[wave]
 if not hits then hits={} salvo.waveHits[wave]=hits end
 if hits[u] then return true end
 hits[u]=true
 local atk=nil
 if h.GetAverageTrueAttackDamage then
  atk=h:GetAverageTrueAttackDamage(u)
 elseif h.GetAttackDamage then
  atk=h:GetAttackDamage()
 elseif h.GetBaseDamageMin and h.GetBaseDamageMax then
  atk=(h:GetBaseDamageMin()+h:GetBaseDamageMax())*0.5
 end
 local dmg=(tonumber(atk) or 54)*((tonumber(extra.dmgPct) or 80)/100)
 X.hurt(h,self,u,dmg,true)
 if (tonumber(extra.hasFrost) or 0)==1 and not (u.IsMagicImmune and u:IsMagicImmune()) then
  local frostAb=h.FindAbilityByName and h:FindAbilityByName("drow_ranger_frost_arrows") or nil
  if frostAb and frostAb.GetLevel and frostAb:GetLevel()>0 then
   local frostDur=(frostAb.GetDuration and frostAb:GetDuration()) or 0
   if frostDur<=0 then frostDur=1.5 end
   u:AddNewModifier(h,frostAb,"modifier_drow_ranger_frost_arrows_slow",{duration=frostDur})
   local slowBonus=sfStat(h,"drow_ranger_2")
   if slowBonus>0 and u.AddNewModifier then
    u:AddNewModifier(h,frostAb,"modifier_wc_frost_arrow_slow_bonus",{duration=frostDur,slow_pct=slowBonus})
   end
   local frostBonus=sfStat(h,"drow_ranger_1")
   if frostBonus>0 then X.hurt(h,frostAb,u,frostBonus,true) end
   local m=h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts") or nil
   if m then D.stack(m,u) end
  end
 end
 popCp3OnUnit("msHit",u)
 -- KB §17.3.9: Multishot NEVER triggers or consumes 500% Marksmanship marks.
 return true
end
function D.startSlideMultishot(m,a)
 if not m or m.on[3]~=1 or not X.live(m.h) then return end
 local h=m.h
 if h.wcDrowSlideSession then stopSlideSession(h,m,h.wcDrowSlideSession,true,"superseded") end
 if m.slideState and m.slideState.cleanup then m.slideState.cleanup(true,"superseded") end
 local dur=C.slideDuration or 2.5 -- [П]
 local trailGap=C.slideTrailGap or 0.18
 local trailCap=C.slideTrailCap or 6
 local graceTicks=15 -- ~0.45s entry grace window
 local started=X.now()
 local aimPos=a and a.GetCursorPosition and a:GetCursorPosition() or nil
 local initDir=aimPos and flatNorm(aimPos-h:GetAbsOrigin()) or flatNorm(h:GetForwardVector()) or Vector(1,0,0)
 local slideDir=Vector(-initDir.x,-initDir.y,0)
 local trailFx={}
 local initActive=isMultishotActive(h)
 local state={
  token=(m.slideToken or 0)+1,
  slideDir=slideDir,
  trailFx=trailFx,
  trailSpawned=0,
  active=true,
  cleaned=false,
  startedChanneling=initActive,
  motionMod=nil,
 }
 m.slideToken=state.token
 m.slideState=state
 local ticks=0
 local abortReason=nil
 local function cleanup(superseded,reason)
  if state.cleaned then return end
  state.cleaned=true
  state.active=false
  local finalReason=reason or abortReason or (superseded and "superseded" or "completed")
  local mod=state.motionMod
  state.motionMod=nil
  local wasInterrupted=(finalReason=="interrupted" or finalReason=="motion_controller_rejected" or finalReason=="external_hmc" or finalReason=="external_vmc")
  if X.valid(mod) then
   if mod._interrupted then wasInterrupted=true end
   mod._superseded=superseded and true or false
   mod._stopReason=finalReason
   mod._stopped=true
   mod:Destroy()
  end
  for i=#trailFx,1,-1 do
   X.cut(trailFx[i])
   trailFx[i]=nil
  end
  if m.slideState==state then m.slideState=nil end
  if not superseded and canSettleClearSpace(h,wasInterrupted) then FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true) end
  if finalReason~="completed" and finalReason~="superseded" then
   local _,ch,hm=isMultishotActive(h)
   X.log("SLIDE_ABORT",h,finalReason,ticks,ch,hm)
  end
 end
 state.cleanup=cleanup
 local function ensureMotionMod()
  if state.motionMod or not h.AddNewModifier then return true end
  local mod=h:AddNewModifier(h,a,"modifier_wc_drow_slide",{
   duration=dur,
   dir_x=slideDir.x,
   dir_y=slideDir.y,
   bonus_speed=150,
  })
  if mod then
   if mod._motionRejected then
    abortReason="motion_controller_rejected"
    return false
   end
   state.motionMod=mod
   if mod.BindState then
    mod:BindState(state,cleanup)
   end
  end
  return true
 end
 if initActive and not ensureMotionMod() then
  cleanup(false,"motion_controller_rejected")
  return
 end
 local lastT=started
 local nextTrail=started
 X.timer(h,0.03,function()
  if state.cleaned or m.slideState~=state then return end
  local t=X.now()
  if not X.live(h) then abortReason="dead_or_invalid" return end
  if m.on[3]~=1 then abortReason="gift_disabled" return end
  if (t-started)>=dur then abortReason="completed" return end
  if h:IsStunned() then abortReason="stunned" return end
  if h:IsRooted() then abortReason="rooted" return end
  if not state.motionMod and h.IsCurrentlyHorizontalMotionControlled and h:IsCurrentlyHorizontalMotionControlled() then
   abortReason="external_hmc" return
  end
  if h.IsCurrentlyVerticalMotionControlled and h:IsCurrentlyVerticalMotionControlled() then
   abortReason="external_vmc" return
  end
  if state.motionMod and not X.valid(state.motionMod) then
   abortReason="motion_mod_lost" return
  end
  ticks=ticks+1
  local activeNow=isMultishotActive(h)
  if activeNow then
   if not state.startedChanneling then
    state.startedChanneling=true
   end
   if not ensureMotionMod() then return end
  elseif state.startedChanneling then
   abortReason="channel_ended"
   return
  elseif ticks>graceTicks then
   abortReason="grace_timeout"
   return
  else
   lastT=t
   return 0.03
  end
  local dt=math.max(0,math.min(0.08,t-lastT)) lastT=t
  local liveFwd=flatNorm(h:GetForwardVector())
  if liveFwd then slideDir=Vector(-liveFwd.x,-liveFwd.y,0) end
  state.slideDir=slideDir
  -- Drive position directly ONLY as pure-mock fallback when ApplyHorizontalMotionController isn't active.
  if not (state.motionMod and state.motionMod._motionActive) then
   local speed=(h.GetIdealSpeed and h:GetIdealSpeed() or 320)+150 -- [П] currentMS + 150
   local cur=h:GetAbsOrigin()
   local nextP=X.safe(h,cur,cur+slideDir*(speed*dt))
   h:SetAbsOrigin(nextP)
  end
  if t>=nextTrail then
   nextTrail=t+trailGap
   if #trailFx>=trailCap then X.cut(table.remove(trailFx,1)) end
   local fxId=emitSnowBreak(GetGroundPosition(h:GetAbsOrigin(),h),nil,false)
   if fxId~=nil then
    trailFx[#trailFx+1]=fxId
    state.trailSpawned=state.trailSpawned+1
   end
  end
  return 0.03
 end,function()
  cleanup(false,abortReason or "completed")
 end)
 X.log("SLIDE_MULTISHOT",h,nil,dur)
end

function D.launch(m,e)
 -- R7 §17.3.9: Direct auto-attacks only; Multishot NEVER triggers or consumes 500% Marksmanship marks.
 local h,u=m.h,e.target
 if not X.live(u) or not u.winterFoe then return end
 if not e.record then m.fallback=(m.fallback or 0)-1 e.record=m.fallback end
 m.shots=m.shots or {}
 if m.shots[e.record] then return end
 m.shots[e.record]={ice=m.arrow,epoch=X.epoch}
 X.timer(h,6,function() end,function() if m.shots then m.shots[e.record]=nil end end)
end
function wc_heavy:OnProjectileHit_ExtraData(u,p,k)
 local s=self.shots and self.shots[tonumber(k.record)]
 local h=self:GetCaster()
 if not s or h.wcGone or s.epoch~=X.epoch then return true end
 if not u then self.shots[tonumber(k.record)]=nil return true end
 if s.seen[u] or not u.winterFoe then return false end
 s.seen[u]=true
 local n=s.extra
 if u~=s.primary then
  n=n+s.base
  if s.ice then
   local arrow=h:FindAbilityByName("drow_ranger_frost_arrows")
   u:AddNewModifier(h,arrow,"modifier_drow_ranger_frost_arrows_slow",{duration=arrow:GetDuration()})
   D.stack(s.m,u)
  end
 end
 popCp3OnUnit("frosthit",u)
 X.hurt(h,self,u,n,true)
 X.log("PIERCE_HIT",h,u,k.record,n)
 return false
end
function D.wall(m,a)
 local h=m.h
 local p=h:GetAbsOrigin()
 local dir=flatNorm(a:GetCursorPosition()-p) or flatNorm(h:GetForwardVector()) or Vector(1,0,0)
 local side=Vector(-dir.y,dir.x,0)
 local center=GetGroundPosition(p+dir*C.wallDistance,h)
 local blocks,fx,models={},{},{}
 local seen={}
 local speed=math.max(1,a:GetSpecialValueFor("wave_speed"))
 if speed==1 then speed=1200 end
 local width=a:GetSpecialValueFor("wave_width")
 local length=a:GetSpecialValueFor("wave_length")
 if width<=0 then width=250 end
 if length<=0 then length=900 end
 length=length+sfStat(h,"drow_ranger_4")
 local start=X.now()
 local projFx=X.particle("shardProj",p+Vector(0,0,60))
 if projFx~=nil then
  -- UNVERIFIED_L3: exact CP1 velocity semantics for tusk_ice_shards_projectile require Particle Editor check; CP2 is unused.
  ParticleManager:SetParticleControl(projFx,1,dir*speed)
  ParticleManager:SetParticleControlForward(projFx,0,dir)
 end
 local function cutProj()
  if projFx~=nil then
   local id=projFx
   projFx=nil
   X.cut(id)
  end
 end
 X.timer(h,0,function()
  local s=(X.now()-start)*speed
  for _,u in ipairs(X.all(h,p+dir*math.min(length,s),width+speed*C.stepRate)) do
   local delta=u:GetAbsOrigin()-p
   if u.winterFoe and not seen[u] and delta:Dot(dir)>=0 and delta:Dot(dir)<=math.min(s+40,length) and math.abs(delta:Dot(side))<=width then
    seen[u]=true X.hurt(h,a,u,C.damage*a:GetLevel())
   end
  end
  if s<length+width then return C.stepRate end
 end)
 X.timer(h,C.wallDistance/speed,function()
  cutProj()
  local cells={}
  local function probe(tag)
   local blocked=0
   for _,q in ipairs(cells) do if GridNav:IsBlocked(q) or not GridNav:IsTraversable(q) then blocked=blocked+1 end end
   X.log(tag,h,nil,blocked,#cells)
  end
  -- Schedule cleanup before any spawn so a partial wall cannot outlive its timer.
  X.timer(h,C.wallTime+sfStat(h,"drow_ranger_6"),function() end,function()
   for _,model in ipairs(models) do X.remove(model) end
   for _,b in ipairs(blocks) do X.remove(b) end
   for _,id in ipairs(fx) do X.cut(id) end
   X.log("WALL_CLEAR",h,nil,#blocks)
   X.timer(h,.12,function() probe("WALL_REOPEN") end)
  end)
  -- R7 §17.3.9 / W2-1: Full native Tusk Ice Shards «П» (U-shape) wall restoration.
  -- One-shot ground burst at center (no bogus CP1); shardBase already includes model & crystal children (23 persistent FX total).
  -- UNVERIFIED_L3: exact CP0/CP1 bindings for tusk_ice_shards_base require Particle Editor verification.
  local pts={}
  local segs=math.max(5,C.segments)
  local wingCount=3
  local wingLen=wingCount*C.spacing
  local halfW=(segs-1)/2*C.spacing
  local leftNormal=Vector(-side.x,-side.y,0)
  X.pop("shardBurst",center)
  for i=1,segs do
   pts[#pts+1]={pos=center+side*((i-(segs+1)/2)*C.spacing),normal=dir}
  end
  for w=1,wingCount do
   pts[#pts+1]={pos=center-side*halfW-dir*(w*C.spacing),normal=leftNormal}
   pts[#pts+1]={pos=center+side*halfW-dir*(w*C.spacing),normal=side}
  end
  for i,entry in ipairs(pts) do
   local q=GetGroundPosition(entry.pos,h)
   local nrm=entry.normal
   if GridNav:IsTraversable(q) and not GridNav:IsBlocked(q) then
    table.insert(cells,q)
    local model=CreateUnitByName("npc_wc_gust_ice",q,false,nil,nil,DOTA_TEAM_NEUTRALS)
    if X.valid(model) then
     table.insert(models,model)
     model:AddNewModifier(h,a,"modifier_wc_gust_ice",{})
     model:SetHullRadius(C.spacing/2+1)
     model:SetAbsOrigin(q)
     if model.SetModelScale then
      model:SetModelScale(1.35+((i%3)-1)*0.12)
     end
     local baseYaw=VectorToAngles(nrm).y
     local yawJitter=((i%3)-1)*8 -- -8, 0, +8 deg (within ±12 deg outward normal band)
     local pitchJitter=((i%2==0) and 1 or -1)*6
     model:SetAngles(pitchJitter,baseYaw+yawJitter,0)
    end
    local segFx=X.particle("shardBase",q)
    if segFx~=nil then
     ParticleManager:SetParticleControl(segFx,1,q)
     ParticleManager:SetParticleControlForward(segFx,0,nrm)
     table.insert(fx,segFx)
    end
    local b=SpawnEntityFromTableSynchronous("point_simple_obstruction",{origin=q,block_fow=0,enabled=1,BlockNav=1})
    if b then
     table.insert(blocks,b)
     DoEntFireByInstanceHandle(b,"Enable","",0,nil,nil)
    end
   end
  end
  EmitSoundOnLocationWithCaster(center,"Hero_Tusk.IceShards",h)
  X.log("WALL",h,nil,#blocks,#models,center)
  X.timer(h,.12,function() probe("WALL_NAV") end)
  local pad=60
  local searchRadius=math.sqrt((halfW+pad)^2+(wingLen+pad)^2)+20
  for _,u in ipairs(X.all(h,center,searchRadius,true)) do
   local q=u:GetAbsOrigin()
   local dVec=q-center
   local along=dVec:Dot(dir)
   local across=dVec:Dot(side)
   local onCrossbar=math.abs(along)<pad and math.abs(across)<=(halfW+pad)
   local inWingDepth=along>=-wingLen-pad and along<=pad
   local onLeftWing=inWingDepth and math.abs(across+halfW)<pad
   local onRightWing=inWingDepth and math.abs(across-halfW)<pad
   if (onCrossbar or onLeftWing or onRightWing) and not BossImmunity.isBoss(u) and canSettleClearSpace(u,false) then
    FindClearSpaceForUnit(u,q,true)
   end
  end
 end,function()
  cutProj()
 end)
end
return D
