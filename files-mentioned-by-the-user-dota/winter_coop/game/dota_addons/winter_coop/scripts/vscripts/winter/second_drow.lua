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
 return {
  [MODIFIER_STATE_INVULNERABLE]=true,
  [MODIFIER_STATE_UNSELECTABLE]=true,
  [MODIFIER_STATE_NO_HEALTH_BAR]=true,
  [MODIFIER_STATE_ROOTED]=true,
  [MODIFIER_STATE_DISARMED]=true,
  [MODIFIER_STATE_MAGIC_IMMUNE]=true,
 }
end

local M=require("winter.complex_cfg").mark
X.models.snowman="models/props_frostivus/frostivus_snowman.vmdl"
X.models.snow=X.models.snow or "models/particle/snowball.vmdl"
X.fx.snowForm="particles/econ/events/frostivus/frostivus_snowman_cast.vpcf"
X.fx.snowBreak="particles/hw_fx/snowball_summon_aoe_snow_burst.vpcf"
-- Verified in local_vpk_cache/auto-7052-v2/vpk_paths.txt & vpcf_raw_meta.json;
-- exact CP0/CP1 semantics remain UNVERIFIED_L3 (Particle Editor).
X.fx.shardProj=X.fx.shardProj or "particles/units/heroes/hero_tusk/tusk_ice_shards_projectile.vpcf"
X.fx.shard=X.fx.shard or "particles/units/heroes/hero_tusk/tusk_ice_shards_model.vpcf"
X.fx.shardCrystal=X.fx.shardCrystal or "particles/units/heroes/hero_tusk/tusk_ice_shards_crystal.vpcf"
X.fx.shardBurst=X.fx.shardBurst or "particles/units/heroes/hero_tusk/tusk_ice_shards_ground_burst.vpcf"
X.fx.msProj=X.fx.msProj or "particles/units/heroes/hero_drow/drow_multishot_proj_linear_proj.vpcf"
X.fx.msLaunch=X.fx.msLaunch or "particles/units/heroes/hero_drow/drow_multishot_proj_launch.vpcf"
X.fx.msHit=X.fx.msHit or "particles/units/heroes/hero_drow/drow_multishot_proj_explosion.vpcf"
X.fx.frosthit=X.fx.frosthit or "particles/units/heroes/hero_drow/drow_frost_arrow_explosion.vpcf"
X.fx.frostbite=X.fx.frostbite or "particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf"
X.fx.snowend=X.fx.snowend or "particles/units/heroes/hero_tusk/tusk_snowball_destroy.vpcf"

-- Verified in local_vpk_cache/auto-7052-v2/soundevents_index.json.
-- NOTE: Hero_Tusk.IceShards.Target was NOT found in local soundevents_index.json; use Hero_Tusk.IceShards / Cast instead.
local MS_SOUND_CHANNEL="Hero_DrowRanger.Multishot.Channel"
local MS_SOUND_ATTACK="Hero_DrowRanger.Multishot.Attack"
local MS_SOUND_FROST="Hero_DrowRanger.Multishot.FrostArrows"
local SOUND_GUST_CAST="Hero_Tusk.IceShards.Cast"
local SOUND_GUST_WALL="Hero_Tusk.IceShards"
local SOUND_SNOW_BREAK="Hero_Tusk.Snowball.ProjectileHit"
local SOUND_FROSTBITE="hero_Crystal.frostbite"
local SOUND_FROST_ARROW="Hero_DrowRanger.FrostArrows"
local MS_DMG_PCT_FALLBACK={80,100,120,140}
local FROST_ARROW_DMG_FALLBACK={12,18,24,30}
local HYPO_CFG=C.hypothermia or {
 bonusDmgPerStack=22,
 stackDuration=7,
 regenReductionPct=13,
 burstRadius=650,
 burstDmgPerStack=70,
 burstSlowPct=40,
 burstSlowDuration=2,
 maxStacks=7,
}

local function isDrowFoe(u)
 return u and (u.winterFoe or u.wcPractice)
end

local function hasActiveScepter(h)
 if not h or (h.IsNull and h:IsNull()) then return false end
 if h.HasScepter and h:HasScepter() then return true end
 if h.HasModifier and (h:HasModifier("modifier_item_ultimate_scepter_consumed") or h:HasModifier("modifier_item_ultimate_scepter")) then
  return true
 end
 if h.GetItemInSlot then
  for slot=0,5 do
   local it=h:GetItemInSlot(slot)
   if it and (not it.IsNull or not it:IsNull()) then
    local nm=(it.GetAbilityName and it:GetAbilityName()) or (it.GetName and it:GetName()) or it.name
    if nm=="item_ultimate_scepter" then return true end
   end
  end
 end
 return false
end

local function readSpecial(ab,key,fallback)
 local v=ab and ab.GetSpecialValueFor and tonumber(ab:GetSpecialValueFor(key)) or nil
 if v and v>0 then return v end
 return fallback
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

local function isMultishotActive(h)
 if not h then return false,false,false end
 local channeling=(h.IsChanneling and h:IsChanneling()) and true or false
 local hasMod=(h.HasModifier and h:HasModifier("modifier_drow_ranger_multishot")) and true or false
 return channeling or hasMod,channeling,hasMod
end

local function clearSnowParts(u)
 if not u then return end
 if u.wcSnowParts then
  for _,obj in ipairs(u.wcSnowParts) do X.remove(obj) end
  u.wcSnowParts=nil
 end
 if u.wcSnowOwner and u.wcSnowOwner.snowUnits then
  u.wcSnowOwner.snowUnits[u]=nil
 end
 u.wcSnowOwner=nil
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

local function disableAndRemoveBlock(b)
 if not X.valid(b) then return end
 if b.SetEnabled then pcall(b.SetEnabled,b,false,true) end
 if DoEntFireByInstanceHandle then pcall(DoEntFireByInstanceHandle,b,"Disable","",0,nil,nil) end
 X.remove(b)
end

local function canSpawnWallCell(m,curWall,q)
 local blocked=false
 if GridNav then
  if GridNav.IsTraversable and not GridNav:IsTraversable(q) then blocked=true end
  if GridNav.IsBlocked and GridNav:IsBlocked(q) then blocked=true end
 end
 if not blocked then return true end
 -- Do NOT punch gaps in repeat casts just because an older expiring own wall blocks GridNav.
 local overlapDist=(C.spacing or 60)*0.6
 if m and m.walls then
  for w in pairs(m.walls) do
   if w~=curWall and w.active and w.cells then
    for _,oq in ipairs(w.cells) do
     if (oq-q):Length2D()<=overlapDist then return true end
    end
   end
  end
 end
 return false
end

-- =========================================================================
-- Gift 4: Marksmanship 500% Targets
-- =========================================================================
D.clearSnowParts=clearSnowParts

function D.bonus(m,u)
 local v=m and m.marks and m.marks[u]
 return v and v.at>X.now() and (M.crit+sfStat(m.h,"drow_ranger_12")) or 0
end

function D.markTarget(m,u,dur)
 if not m or not X.live(u) then return false end
 m.marks=m.marks or {}
 if m.marks[u] then X.cut(m.marks[u].fx) end
 local life=dur or RandomFloat(unpack(M.life))
 m.marks[u]={at=X.now()+life,fx=X.particle("scroll",nil,nil,u)}
 local n=0
 for _,v in pairs(m.marks) do if v.at>X.now() then n=n+1 end end
 m.markCount=n
 return true
end

function D.tick(m)
 local h,t=m.h,X.now()
 local n=0
 m.marks=m.marks or {}
 for u,v in pairs(m.marks) do
  if not X.live(u) or v.at<=t or m.on[4]==0 or not X.live(h) then
   X.cut(v.fx)
   m.marks[u]=nil
  else
   n=n+1
  end
 end
 m.markCount=n
 if m.snowUnits then
  for u in pairs(m.snowUnits) do
   if not X.live(u) or m.on[1]==0 or not X.live(h) then
    clearSnowParts(u)
   end
  end
 end
 if m.on[4]==0 or not X.live(h) or n>=M.max or t<(m.nextMark or 0) then return end
 local a=h:FindAbilityByName("drow_ranger_marksmanship")
 if not a or a:GetLevel()==0 then return end
 local pool={}
 for _,v in ipairs(X.all(h,h:GetAbsOrigin(),h:Script_GetAttackRange())) do
  if isDrowFoe(v) and v~=h:GetAttackTarget() and not m.marks[v] then pool[#pool+1]=v end
 end
 if #pool>0 then
  local u=pool[RandomInt(1,#pool)]
  m.marks[u]={at=t+RandomFloat(unpack(M.life)),fx=X.particle("scroll",nil,nil,u)}
  m.nextMark=t+RandomFloat(unpack(M.gap))
  m.markCount=n+1
 end
end

function D.consume(m,u)
 if m and m.marks and m.marks[u] then
  X.cut(m.marks[u].fx)
  m.marks[u]=nil
  local n=0
  for _,v in pairs(m.marks) do if v.at>X.now() then n=n+1 end end
  m.markCount=n
  X.pop("flashJ",nil,nil,u)
 end
end

function D.launch(m,e)
 -- R7 §17.3.9: Direct auto-attacks only; Multishot NEVER triggers or consumes 500% Marksmanship marks.
 local h,u=m.h,e.target
 if not X.live(u) or not isDrowFoe(u) then return end
 if e.inflictor or isMultishotActive(h) or h.wcDrowSlideSession then return end
 if not e.record then m.fallback=(m.fallback or 0)-1 e.record=m.fallback end
 m.shots=m.shots or {}
 if m.shots[e.record] then return end
 m.shots[e.record]={ice=m.arrow,epoch=X.epoch}
 X.timer(h,6,function() end,function() if m.shots then m.shots[e.record]=nil end end)
end

-- =========================================================================
-- Gift 1: Frost Arrows 3-Stage Snowman (+ Boss Shatter Handling)
-- =========================================================================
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
  EmitSoundOnLocationWithCaster(pos,SOUND_SNOW_BREAK,X.valid(h) and h or u)
  X.log("SNOWMAN_SHATTER",h,u,pos)
 end
end
function modifier_wc_bite_ice:GetTexture() return "crystal_maiden_frostbite" end
function modifier_wc_bite_ice:CheckState() return {[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true} end
function modifier_wc_bite_ice:GetEffectName() return X.fx.frostbite end
function modifier_wc_bite_ice:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end

modifier_wc_arrows=class({})
function modifier_wc_arrows:IsDebuff() return true end
function modifier_wc_arrows:GetTexture() return "drow_ranger_frost_arrows" end
function modifier_wc_arrows:OnDestroy()
 if not IsServer() then return end
 local u=self:GetParent()
 if X.valid(u) and not (u.HasModifier and u:HasModifier("modifier_wc_bite_ice")) then
  clearSnowParts(u)
 end
end

local function spawnSnowmanProp(pos)
 local prop=X.prop("snowman",pos+Vector(0,0,C.snowmanZ or 0),C.snowmanScale or 0.95)
 if X.valid(prop) then
  -- UNVERIFIED_L3: ACT_DOTA_SPAWN playback on prop_dynamic frostivus_snowman.vmdl requires live engine check.
  local spawnAct=rawget(_G,"ACT_DOTA_SPAWN")
  if spawnAct and prop.StartGesture then
   pcall(prop.StartGesture,prop,spawnAct)
  end
 end
 return prop
end

function D.stack(m,u)
 if not m or not m:has("drow_ranger",1) or not X.live(u) or (u.IsMagicImmune and u:IsMagicImmune()) then return end
 local h=m.h
 local a=h and h.FindAbilityByName and h:FindAbilityByName("drow_ranger_frost_arrows") or nil
 local b=u:AddNewModifier(h,a,"modifier_wc_arrows",{duration=C.life})
 if not b then return end
 b:IncrementStackCount()
 local stacks=b:GetStackCount()
 clearSnowParts(u)
 local pos=u:GetAbsOrigin()
 local full=stacks>=C.stacks
 local freezeDur=C.freeze+sfStat(h,"drow_ranger_3")
 popCp3OnUnit("frosthit",u)
 X.log("ICE_STACK",h,u,stacks)

 if full then
  if BossImmunity.isBoss(u) then
   -- Bosses are CC-immune: NEVER apply hard root/disarm modifier_wc_bite_ice and NEVER leave snow parts.
   b:Destroy()
   clearSnowParts(u)
   emitSnowBreak(pos,140,true)
   X.pop("snowend",pos,120)
   EmitSoundOnLocationWithCaster(pos,SOUND_SNOW_BREAK,X.valid(h) and h or u)
   X.hurt(h,a,u,C.bossShatterDmg or 90)
   X.log("SNOWMAN_BOSS_SHATTER",h,u,pos)
   return
  end
  local parts={}
  local offsets={}
  local snowman=spawnSnowmanProp(pos)
  if X.valid(snowman) then
   parts[#parts+1]=snowman
   offsets[#offsets+1]=C.snowmanZ or 0
  end
  u.wcSnowParts=parts
  u.wcSnowOwner=m
  m.snowUnits=m.snowUnits or {}
  m.snowUnits[u]=true
  local token=(u.wcSnowToken or 0)+1
  u.wcSnowToken=token
  -- CRITICAL: Add modifier_wc_bite_ice BEFORE calling b:Destroy() so modifier_wc_arrows:OnDestroy()
  -- sees modifier_wc_bite_ice and preserves the snowman prop!
  local bite=u:AddNewModifier(h,a,"modifier_wc_bite_ice",{duration=freezeDur})
  b:Destroy()
  if not bite then
   clearSnowParts(u)
   return
  end
  local endAt=X.now()+freezeDur+.1
  X.timer(h,0,function()
   if not X.live(u) or u.wcSnowToken~=token or not m:has("drow_ranger",1) or X.now()>=endAt then return end
   local cur=u:GetAbsOrigin()
   for idx,obj in ipairs(parts) do
    if X.valid(obj) then obj:SetAbsOrigin(cur+Vector(0,0,offsets[idx] or 0)) end
   end
   return .05
  end,function()
   if u.wcSnowToken==token then clearSnowParts(u) else for _,obj in ipairs(parts) do X.remove(obj) end end
  end)
  X.pop("snowForm",pos,120)
  if u.EmitSound then u:EmitSound(SOUND_FROSTBITE) end
  X.log("FROZEN",h,u,freezeDur)
  return
 end

 -- Stacks 1 & 2: snowball.vmdl is origin-centered (radius ~95u), so lift by ~95*scale for ground tangency.
 local parts={}
 local offsets={}
 local baseScale=C.snowBaseScale or 0.45
 local baseZ=C.snowBaseZ or 43
 local base=X.prop("snow",pos+Vector(0,0,baseZ),baseScale)
 if X.valid(base) then parts[#parts+1]=base offsets[#offsets+1]=baseZ end
 if stacks>=2 then
  local midScale=C.snowMidScale or 0.35
  local midZ=C.snowMidZ or 105
  local mid=X.prop("snow",pos+Vector(0,0,midZ),midScale)
  if X.valid(mid) then parts[#parts+1]=mid offsets[#offsets+1]=midZ end
 end
 u.wcSnowParts=parts
 u.wcSnowOwner=m
 m.snowUnits=m.snowUnits or {}
 m.snowUnits[u]=true
 local token=(u.wcSnowToken or 0)+1
 u.wcSnowToken=token
 local endAt=X.now()+C.life+.1
 X.timer(h,0,function()
  if not X.live(u) or u.wcSnowToken~=token or not m:has("drow_ranger",1) or X.now()>=endAt then return end
  local cur=u:GetAbsOrigin()
  for idx,obj in ipairs(parts) do
   if X.valid(obj) then obj:SetAbsOrigin(cur+Vector(0,0,offsets[idx] or 0)) end
  end
  return .05
 end,function()
  if u.wcSnowToken==token then clearSnowParts(u) else for _,obj in ipairs(parts) do X.remove(obj) end end
 end)
end

-- =========================================================================
-- Scepter Hypothermia (Frost Arrows AoE burst on kill or max stacks)
-- =========================================================================
modifier_wc_drow_hypothermia_slow=class({})
function modifier_wc_drow_hypothermia_slow:IsHidden() return false end
function modifier_wc_drow_hypothermia_slow:IsDebuff() return true end
function modifier_wc_drow_hypothermia_slow:IsPurgable() return true end
function modifier_wc_drow_hypothermia_slow:GetTexture() return "drow_ranger_frost_arrows" end
function modifier_wc_drow_hypothermia_slow:OnCreated(kv)
 if not IsServer() then return end
 self.slowPct=tonumber(kv and kv.slow_pct) or HYPO_CFG.burstSlowPct
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end
function modifier_wc_drow_hypothermia_slow:OnRefresh(kv)
 if not IsServer() then return end
 self.slowPct=tonumber(kv and kv.slow_pct) or self.slowPct or HYPO_CFG.burstSlowPct
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end
function modifier_wc_drow_hypothermia_slow:AddCustomTransmitterData()
 return {slowPct=self.slowPct or HYPO_CFG.burstSlowPct}
end
function modifier_wc_drow_hypothermia_slow:HandleCustomTransmitterData(d)
 if d and d.slowPct~=nil then self.slowPct=tonumber(d.slowPct) or HYPO_CFG.burstSlowPct end
end
function modifier_wc_drow_hypothermia_slow:DeclareFunctions()
 return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE}
end
function modifier_wc_drow_hypothermia_slow:GetModifierMoveSpeedBonus_Percentage()
 return -(self.slowPct or HYPO_CFG.burstSlowPct)
end

local function triggerHypothermiaBurst(h,frostAb,u,stacks,radius,dmgPerStack,slowPct,slowDur)
 if not X.valid(u) or stacks<=0 then return end
 local pos=u:GetAbsOrigin()
 local totalDmg=stacks*dmgPerStack
 X.pop("frosthit",pos,140)
 EmitSoundOnLocationWithCaster(pos,SOUND_FROST_ARROW,X.valid(h) and h or u)
 local ref=X.valid(h) and h or u
 for _,v in ipairs(X.all(ref,pos,radius)) do
  if X.live(v) and isDrowFoe(v) and not (v.IsMagicImmune and v:IsMagicImmune()) then
   X.hurt(h,frostAb,v,totalDmg,false)
   if v.AddNewModifier then
    v:AddNewModifier(h,frostAb,"modifier_wc_drow_hypothermia_slow",{duration=slowDur,slow_pct=slowPct})
   end
  end
 end
 X.log("HYPOTHERMIA_BURST",h,u,stacks,totalDmg,radius)
end

modifier_wc_drow_hypothermia=class({})
function modifier_wc_drow_hypothermia:IsHidden() return false end
function modifier_wc_drow_hypothermia:IsDebuff() return true end
function modifier_wc_drow_hypothermia:IsPurgable() return true end
function modifier_wc_drow_hypothermia:GetTexture() return "drow_ranger_frost_arrows" end
function modifier_wc_drow_hypothermia:OnCreated(kv)
 if not IsServer() then return end
 self.regenPct=tonumber(kv and kv.regen_pct) or HYPO_CFG.regenReductionPct
 self.burstRadius=tonumber(kv and kv.burst_radius) or HYPO_CFG.burstRadius
 self.burstDmg=tonumber(kv and kv.burst_dmg) or HYPO_CFG.burstDmgPerStack
 self.burstSlowPct=tonumber(kv and kv.burst_slow_pct) or HYPO_CFG.burstSlowPct
 self.burstSlowDur=tonumber(kv and kv.burst_slow_dur) or HYPO_CFG.burstSlowDuration
 self._burstFired=false
 if self.SetHasCustomTransmitterData then self:SetHasCustomTransmitterData(true) end
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end
function modifier_wc_drow_hypothermia:OnRefresh(kv)
 if not IsServer() then return end
 self.regenPct=tonumber(kv and kv.regen_pct) or self.regenPct or HYPO_CFG.regenReductionPct
 self.burstRadius=tonumber(kv and kv.burst_radius) or self.burstRadius or HYPO_CFG.burstRadius
 self.burstDmg=tonumber(kv and kv.burst_dmg) or self.burstDmg or HYPO_CFG.burstDmgPerStack
 self.burstSlowPct=tonumber(kv and kv.burst_slow_pct) or self.burstSlowPct or HYPO_CFG.burstSlowPct
 self.burstSlowDur=tonumber(kv and kv.burst_slow_dur) or self.burstSlowDur or HYPO_CFG.burstSlowDuration
 if self.SendBuffRefreshToClients then self:SendBuffRefreshToClients() end
end
function modifier_wc_drow_hypothermia:AddCustomTransmitterData()
 return {regenPct=self.regenPct or HYPO_CFG.regenReductionPct}
end
function modifier_wc_drow_hypothermia:HandleCustomTransmitterData(d)
 if d and d.regenPct~=nil then self.regenPct=tonumber(d.regenPct) or HYPO_CFG.regenReductionPct end
end
function modifier_wc_drow_hypothermia:DeclareFunctions()
 return {MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE,MODIFIER_EVENT_ON_DEATH}
end
function modifier_wc_drow_hypothermia:GetModifierHPRegenAmplify_Percentage()
 local stacks=self.GetStackCount and self:GetStackCount() or 0
 return -stacks*(self.regenPct or HYPO_CFG.regenReductionPct)
end
function modifier_wc_drow_hypothermia:OnDeath(e)
 if not IsServer() or self._burstFired then return end
 local p=self:GetParent()
 if not e or e.unit~=p then return end
 local stacks=self.GetStackCount and self:GetStackCount() or 0
 if stacks<=0 then return end
 self._burstFired=true
 triggerHypothermiaBurst(
  self:GetCaster(),
  self:GetAbility(),
  p,
  stacks,
  self.burstRadius or HYPO_CFG.burstRadius,
  self.burstDmg or HYPO_CFG.burstDmgPerStack,
  self.burstSlowPct or HYPO_CFG.burstSlowPct,
  self.burstSlowDur or HYPO_CFG.burstSlowDuration
 )
end

local function applyHypothermia(h,frostAb,u)
 if not X.live(u) or not hasActiveScepter(h) or (u.IsMagicImmune and u:IsMagicImmune()) then return end
 if not u.AddNewModifier then return end
 local stackDur=readSpecial(frostAb,"shard_stack_duration",HYPO_CFG.stackDuration)
 local maxStacks=math.max(1,math.floor(readSpecial(frostAb,"shard_max_stacks",HYPO_CFG.maxStacks)))
 local bonusPerStack=readSpecial(frostAb,"shard_bonus_damage_per_stack",HYPO_CFG.bonusDmgPerStack)
 local regenPct=readSpecial(frostAb,"shard_regen_reduction_pct_per_stack",HYPO_CFG.regenReductionPct)
 local burstRadius=readSpecial(frostAb,"shard_burst_radius",HYPO_CFG.burstRadius)
 local burstDmg=readSpecial(frostAb,"shard_burst_damage_per_stack",HYPO_CFG.burstDmgPerStack)
 local burstSlowPct=readSpecial(frostAb,"shard_burst_move_slow_pct",HYPO_CFG.burstSlowPct)
 local burstSlowDur=readSpecial(frostAb,"shard_burst_slow_duration",HYPO_CFG.burstSlowDuration)
 local mod=u:AddNewModifier(h,frostAb,"modifier_wc_drow_hypothermia",{
  duration=stackDur,
  regen_pct=regenPct,
  burst_radius=burstRadius,
  burst_dmg=burstDmg,
  burst_slow_pct=burstSlowPct,
  burst_slow_dur=burstSlowDur,
 })
 if not mod then return end
 local nextStacks=math.min(maxStacks,(mod:GetStackCount() or 0)+1)
 mod:SetStackCount(nextStacks)
 X.hurt(h,frostAb,u,nextStacks*bonusPerStack,true)
 if nextStacks>=maxStacks and not mod._burstFired then
  mod._burstFired=true
  triggerHypothermiaBurst(h,frostAb,u,nextStacks,burstRadius,burstDmg,burstSlowPct,burstSlowDur)
  if mod.Destroy then mod:Destroy() end
 end
end

-- =========================================================================
-- Gift 3: Backwards Sliding Multishot (wc_drow_slide_multishot)
-- =========================================================================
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

function D.stopSlide(m,reason)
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

function D.cleanup(m,reason)
 if not m then return end
 D.stopSlide(m,reason)
 if reason=="gift_disabled" then return end
 if m.walls then
  local snapshot={}
  for w in pairs(m.walls) do snapshot[#snapshot+1]=w end
  for _,w in ipairs(snapshot) do
   if w.cleanup then w.cleanup() end
  end
  m.walls=nil
 end
 if m.snowUnits then
  local snowSnap={}
  for u in pairs(m.snowUnits) do snowSnap[#snowSnap+1]=u end
  for _,u in ipairs(snowSnap) do clearSnowParts(u) end
  m.snowUnits=nil
 end
 if m.marks then
  for u,v in pairs(m.marks) do
   X.cut(v.fx)
   m.marks[u]=nil
  end
  m.markCount=0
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

local function computeArrowSpawnOrigin(h,dir)
 local origin=h:GetAbsOrigin()
 local groundZ=origin.z or 0
 if GetGroundPosition then
  local gp=GetGroundPosition(origin,h)
  if gp and gp.z then groundZ=math.max(groundZ,gp.z) end
 end
 local spawnZ=groundZ+80
 if h.ScriptLookupAttachment and h.GetAttachmentOrigin then
  local okIdx,idx=pcall(h.ScriptLookupAttachment,h,"attach_attack1")
  if okIdx and idx and idx>0 then
   local okAtt,att=pcall(h.GetAttachmentOrigin,h,idx)
   if okAtt and att and att.z then
    spawnZ=math.max(groundZ+60,att.z)
   end
  end
 end
 return Vector(origin.x+dir.x*40,origin.y+dir.y*40,spawnZ)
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
 if h.EmitSound then h:EmitSound(hasFrost==1 and MS_SOUND_FROST or MS_SOUND_ATTACK) end
 local arrowCount=math.max(1,math.floor(session.arrowCount or 4))
 local spreadDeg=session.arrowAngle or 50
 local speed=session.arrowSpeed or 1300
 local width=session.arrowWidth or 90
 local range=session.arrowRange or 1100
 local baseYaw=math.atan2(aimDir.y,aimDir.x)
 local halfSpread=math.rad(spreadDeg*0.5)
 local step=arrowCount>1 and (math.rad(spreadDeg)/(arrowCount-1)) or 0
 for j=1,arrowCount do
  local ang=arrowCount>1 and (baseYaw-halfSpread+(j-1)*step) or baseYaw
  local dir=Vector(math.cos(ang),math.sin(ang),0)
  ProjectileManager:CreateLinearProjectile({
   Ability=ab,
   EffectName=X.fx.msProj,
   vSpawnOrigin=computeArrowSpawnOrigin(h,dir),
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
-- Uses AbilityChannelAnimation "ACT_DOTA_CHANNEL_ABILITY_3" in KV (no duplicate StartGesture conflict)
-- and existing wc_aim / wc_cursor protocol without conflicting with Techies wcJump.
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
 local waveCount=math.max(1,math.floor(readSpecial(native,"wave_count",3))+1)
 local arrowCount=math.max(1,math.floor(readSpecial(native,"arrow_count_per_wave",4)))
 local arrowAngle=readSpecial(native,"arrow_angle",50)
 local arrowSpeed=readSpecial(native,"arrow_speed",1300)
 local arrowWidth=readSpecial(native,"arrow_width",90)
 local rangeBase=readSpecial(native,"arrow_range_base",475)
 local rangeMult=readSpecial(native,"arrow_range_multiplier",1)
 local atkRange=(h.Script_GetAttackRange and h:Script_GetAttackRange()) or 625
 local arrowRange=rangeBase+atkRange*rangeMult+sfStat(h,"drow_ranger_8")
 local arrowDmgPct=readSpecial(native,"arrow_damage_pct",MS_DMG_PCT_FALLBACK[lvl] or 80)+sfStat(h,"drow_ranger_7")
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
 if not X.live(u) or not isDrowFoe(u) then return false end
 local wave=tonumber(extra.wave) or 0
 local hits=salvo.waveHits[wave]
 if not hits then hits={} salvo.waveHits[wave]=hits end
 -- Overlapping fan arrows pass through enemies already struck by the SAME wave to hit backline units.
 if hits[u] then return false end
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
   local frostLv=math.max(1,math.min(4,frostAb:GetLevel()))
   local frostBaseDmg=readSpecial(frostAb,"damage",FROST_ARROW_DMG_FALLBACK[frostLv] or 12)
   local frostBonus=frostBaseDmg+sfStat(h,"drow_ranger_1")
   if frostBonus>0 then X.hurt(h,frostAb,u,frostBonus,true) end
   local frostDur=(frostAb.GetDuration and frostAb:GetDuration()) or 0
   if frostDur<=0 then frostDur=1.5 end
   if u.AddNewModifier then
    u:AddNewModifier(h,frostAb,"modifier_drow_ranger_frost_arrows_slow",{duration=frostDur})
    local slowBonus=sfStat(h,"drow_ranger_2")
    if slowBonus>0 then
     u:AddNewModifier(h,frostAb,"modifier_wc_frost_arrow_slow_bonus",{duration=frostDur,slow_pct=slowBonus})
    end
   end
   local m=h.FindModifierByName and h:FindModifierByName("modifier_winter_gifts") or nil
   if m then D.stack(m,u) end
   applyHypothermia(h,frostAb,u)
  end
 end
 popCp3OnUnit("msHit",u)
 -- KB §17.3.9: Multishot NEVER triggers or consumes 500% Marksmanship marks.
 return true
end

-- =========================================================================
-- Gift 2: Gust -> П-Shaped Solid Ice Wall (crystal_maiden_ice.vmdl)
-- =========================================================================
function D.wall(m,a)
 if not m or not X.live(m.h) then return end
 local h=m.h
 local p=h:GetAbsOrigin()
 local dir=flatNorm(a:GetCursorPosition()-p) or flatNorm(h:GetForwardVector()) or Vector(1,0,0)
 local side=Vector(-dir.y,dir.x,0)
 local gustRangeBonus=sfStat(h,"drow_ranger_4")
 local wallDist=C.wallDistance+gustRangeBonus
 local center=GetGroundPosition(p+dir*wallDist,h)
 local speed=math.max(1,a:GetSpecialValueFor("wave_speed"))
 if speed==1 then speed=1200 end
 local width=a:GetSpecialValueFor("wave_width")
 local length=a:GetSpecialValueFor("wave_length")
 if width<=0 then width=250 end
 if length<=0 then length=900 end
 length=length+gustRangeBonus
 local start=X.now()
 local seen={}
 local wall={models={},blocks={},fx={},cells={},projFx=nil,active=true,cleaned=false}
 m.walls=m.walls or {}
 m.walls[wall]=true
 local function cutProj()
  if wall.projFx~=nil then
   local id=wall.projFx
   wall.projFx=nil
   X.cut(id)
  end
 end
 function wall.cleanup()
  if wall.cleaned then return end
  wall.cleaned=true
  wall.active=false
  if m.walls then m.walls[wall]=nil end
  cutProj()
  for _,model in ipairs(wall.models) do X.remove(model) end
  for _,b in ipairs(wall.blocks) do disableAndRemoveBlock(b) end
  for _,id in ipairs(wall.fx) do X.cut(id) end
  wall.models={}
  wall.blocks={}
  wall.fx={}
  wall.cells={}
 end

 EmitSoundOnLocationWithCaster(p,SOUND_GUST_CAST,h)
 local projFx=X.particle("shardProj",p+Vector(0,0,60))
 if projFx~=nil then
  wall.projFx=projFx
  -- UNVERIFIED_L3: exact CP1 velocity semantics for tusk_ice_shards_projectile require Particle Editor check.
  ParticleManager:SetParticleControl(projFx,1,dir*speed)
  ParticleManager:SetParticleControlForward(projFx,0,dir)
 end

 X.timer(h,0,function()
  if wall.cleaned then return end
  local s=(X.now()-start)*speed
  for _,u in ipairs(X.all(h,p+dir*math.min(length,s),width+speed*C.stepRate)) do
   local delta=u:GetAbsOrigin()-p
   if isDrowFoe(u) and not seen[u] and delta:Dot(dir)>=0 and delta:Dot(dir)<=math.min(s+40,length) and math.abs(delta:Dot(side))<=width then
    seen[u]=true
    X.hurt(h,a,u,C.damage*a:GetLevel())
   end
  end
  if s<length+width then return C.stepRate end
 end)

 X.timer(h,wallDist/speed,function()
  if wall.cleaned then return end
  cutProj()
  local function probe(tag,cells)
   local list=cells or wall.cells
   local blocked=0
   for _,q in ipairs(list) do
    if (GridNav.IsBlocked and GridNav:IsBlocked(q)) or (GridNav.IsTraversable and not GridNav:IsTraversable(q)) then
     blocked=blocked+1
    end
   end
   X.log(tag,h,nil,blocked,#list)
  end
  -- Schedule expiry cleanup before any spawn so a partial wall cannot outlive its timer.
  X.timer(h,C.wallTime+sfStat(h,"drow_ranger_6"),function() end,function()
   local count=#wall.blocks
   local savedCells=wall.cells
   wall.cleanup()
   X.log("WALL_CLEAR",h,nil,count)
   X.timer(h,.12,function() probe("WALL_REOPEN",savedCells) end)
  end)
  -- R7 §17.3.9: П-shape solid ice wall using crystal_maiden_ice.vmdl (40.4 x 37.3 x 94.1u, origin-centered [-47..+47]).
  -- GroundZ + 38 (+/-6u) embeds crystal roots cleanly into the snow with seamless 60u coverage at scale ~1.35.
  -- Uses verified tusk_ice_shards_ground_burst + tusk_ice_shards_crystal (NOT tusk_ice_shards_base with missing CP21).
  local pts={}
  local segs=math.max(5,C.segments)
  local wingCount=C.iceWallWingCount or 3
  local wingLen=wingCount*C.spacing
  local halfW=(segs-1)/2*C.spacing
  local leftNormal=Vector(-side.x,-side.y,0)
  local iceBaseZ=C.iceWallZ or 38
  local iceZJitter=C.iceWallZJitter or 6
  local iceBaseScale=C.iceWallScale or 1.35
  local iceScaleJitter=C.iceWallScaleJitter or 0.12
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
   if canSpawnWallCell(m,wall,q) then
    table.insert(wall.cells,q)
    local zOff=iceBaseZ+((i%3)-1)*iceZJitter
    local model=CreateUnitByName("npc_wc_gust_ice",q+Vector(0,0,zOff),false,nil,nil,DOTA_TEAM_NEUTRALS)
    if X.valid(model) then
     table.insert(wall.models,model)
     model:AddNewModifier(h,a,"modifier_wc_gust_ice",{})
     model:SetHullRadius(C.spacing/2+1)
     model:SetAbsOrigin(q+Vector(0,0,zOff))
     if model.SetModelScale then
      model:SetModelScale(iceBaseScale+((i%3)-1)*iceScaleJitter)
     end
     local baseYaw=VectorToAngles(nrm).y
     local yawJitter=((i%3)-1)*8
     local pitchJitter=((i%2==0) and 1 or -1)*6
     model:SetAngles(pitchJitter,baseYaw+yawJitter,0)
    end
    -- UNVERIFIED_L3: exact CP1 semantics for tusk_ice_shards_crystal require Particle Editor check.
    local segFx=X.particle("shardCrystal",q)
    if segFx~=nil then
     ParticleManager:SetParticleControl(segFx,1,q)
     ParticleManager:SetParticleControlForward(segFx,0,nrm)
     table.insert(wall.fx,segFx)
    end
    local b=SpawnEntityFromTableSynchronous("point_simple_obstruction",{origin=q,block_fow=0,enabled=1,BlockNav=1})
    if b then
     table.insert(wall.blocks,b)
     DoEntFireByInstanceHandle(b,"Enable","",0,nil,nil)
    end
   end
  end
  EmitSoundOnLocationWithCaster(center,SOUND_GUST_WALL,h)
  X.log("WALL",h,nil,#wall.blocks,#wall.models,center)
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
