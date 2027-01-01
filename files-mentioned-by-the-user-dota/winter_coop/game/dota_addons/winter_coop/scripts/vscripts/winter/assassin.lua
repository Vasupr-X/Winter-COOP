return function(R)
local X,C=R.X,R.C
local rays=require("winter.rays")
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
local taRange=R.mod("ta_range",{MODIFIER_PROPERTY_ATTACK_RANGE_BONUS})
function taRange:IsHidden() return true end
function taRange:GetTexture() return "templar_assassin_psi_blades" end
function taRange:GetModifierAttackRangeBonus() return self:GetStackCount() end
-- Let the native placement queue retire old traps. Do not detonate
-- or destroy a trap from the relay code.
local prism=R.mod("ta_prism_limit",{MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL,MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE})
function prism:IsHidden() return true end
function prism:GetModifierOverrideAbilitySpecial(e)
 local a=e and e.ability
 if X.valid(a) and a.GetAbilityName and a:GetAbilityName()=="templar_assassin_psionic_trap" and e.ability_special_value=="max_traps" then return 1 end
 return 0
end
function prism:GetModifierOverrideAbilitySpecialValue(e)
 return self:GetModifierOverrideAbilitySpecial(e)==1 and 5 or 0
end
local A,L={},{}
R.modules.templar_assassin=A R.modules.lycan=L R.traps={}
local shields={"dark_seer_ion_shell","arc_warden_magnetic_field","void_spirit_resonant_pulse","abaddon_aphotic_shield","ember_spirit_flame_guard","ogre_magi_smash","lich_frost_shield","omniknight_guardian_angel","templar_assassin_refraction","oracle_false_promise"}
function R.precache(ctx)
 PrecacheUnitByNameSync("npc_wc_gust_ice",ctx)
 PrecacheUnitByNameSync("npc_dota_lycan_spirit_wolf",ctx)
 for _,k in ipairs({"earth","storm","fire","void"}) do
  for i=1,3 do PrecacheUnitByNameSync("npc_dota_brewmaster_"..k.."_"..i,ctx) end
 end
 for _,k in ipairs({"dark_seer","arc_warden","void_spirit","abaddon","ember_spirit","ogre_magi","lich","omniknight","oracle"}) do
  PrecacheUnitByNameSync("npc_dota_hero_"..k,ctx)
 end
end
local function shield(h)
 local k=shields[RollPercentage(C.rare) and #shields or RandomInt(1,#shields-1)]
 -- Native Refraction is already active. Never cast it twice.
 if k=="templar_assassin_refraction" then X.log("SHIELD",h,h,k) return end
 h:RemoveModifierByName("modifier_templar_assassin_refraction_absorb")
 h:RemoveModifierByName("modifier_templar_assassin_refraction")
 local a=h:FindAbilityByName(k) or h:AddAbility(k)
 if not a then print("[WC] shield unavailable "..k) return end
 a:SetHidden(true) a:SetLevel(math.max(1,a:GetMaxLevel()))
 h:SetCursorPosition(h:GetAbsOrigin()) h:SetCursorCastTarget(h)
 local ok,err=pcall(function() a:OnSpellStart() end)
 if not ok then print("[WC] shield failed",k,err) return end
 X.log("SHIELD",h,h,k)
end
R.mod("shadow",nil,{[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_COMMAND_RESTRICTED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_INVISIBLE]=true})
local function meld(u)
 if not X.live(u) or (u.IsStunned and u:IsStunned()) or (u.IsHexed and u:IsHexed()) or (u.IsSilenced and u:IsSilenced()) then return end
 local a=u:FindAbilityByName("templar_assassin_meld")
 if a and (not a.IsNull or not a:IsNull()) and not u:HasModifier("modifier_templar_assassin_meld") then
  pcall(function() a:OnSpellStart() end)
 end
end
local function clone(m,h)
 local list=m.images or {} m.images=list
 for i=#list,1,-1 do if not X.live(list[i]) then table.remove(list,i) end end
 local units=CreateIllusions(h,h,{duration=3600,outgoing_damage=0,incoming_damage=0},1,0,false,false)
 local u=units and units[1]
 if not X.live(u) then return end
 if #list>=C.copies then X.remove(table.remove(list,1)) end
 table.insert(list,u) u.wcImage=h
 X.timer(h,.3,function()
  if X.live(h) and X.live(u) and m.on and m.on[2]==1 then return .3 end
 end,function() X.remove(u) end)
 u:SetIdleAcquire(false) u:SetAcquisitionRange(0) u:Stop()
 u:SetAbsOrigin(h:GetAbsOrigin())
 R.buff(h,u,"shadow",-1)
 meld(u)
 X.log("MELD_COPY",h,u,#list)
end
function A.cast(m,e,h,on)
 if not e or e.unit~=h or not e.ability then return end
 local k=e.ability:GetAbilityName()
 if k=="templar_assassin_refraction" then
  adjustNativeCooldown(h,e.ability,"templar_assassin_3")
  if on[1]==1 then X.timer(h,.02,function() if X.live(h) and (not m.on or m.on[1]==1) then shield(h) end end) end
 elseif k=="templar_assassin_meld" then
  adjustNativeCooldown(h,e.ability,"templar_assassin_7")
  m.meld=true
  if on[2]==1 then clone(m,h) end
 elseif k=="templar_assassin_psionic_trap" then
  adjustNativeCooldown(h,e.ability,"templar_assassin_13")
 end
end
function A.start(m,e,h)
 m.meld=h:HasModifier("modifier_templar_assassin_meld")
end
function A.attack(m,e,h,on)
 if not m.meld or on[2]==0 then return end
 m.meld=nil
 for _,u in ipairs(m.images or {}) do
  if X.live(u) and not (u.IsStunned and u:IsStunned()) and not (u.IsHexed and u:IsHexed()) and not (u.IsDisarmed and u:IsDisarmed()) then
   local targets={}
   R.foes(u,u:GetAbsOrigin(),u:Script_GetAttackRange(),function(v) if not v:IsAttackImmune() then table.insert(targets,v) end end)
   if #targets>0 then
    local v=targets[RandomInt(1,#targets)]
    u:FaceTowards(v:GetAbsOrigin()) u:StartGesture(ACT_DOTA_ATTACK)
    u:PerformAttack(v,true,true,true,false,true,false,false)
    X.log("MELD_SHOT",u,v)
    X.timer(h,.35,function() if X.live(u) and (not m.on or m.on[2]==1) then meld(u) end end)
   end
  end
 end
end
function A.tick(m,e,h,on)
 if m.images and (not X.live(h) or on[2]==0 or h.wcGone) then
  for _,u in ipairs(m.images) do X.remove(u) end
  m.images=nil
 end
 if m.rays and (on[4]==0 or h.wcGone) then
  rays.clearAll(m)
 end
 if X.live(h) then
  if on[3]==1 and not h.wcGone then
   if not h:HasModifier("modifier_wc_ta_prism_limit") then
    R.buff(h,h,"ta_prism_limit",-1,h:FindAbilityByName("templar_assassin_psionic_trap"))
   end
  elseif h:HasModifier("modifier_wc_ta_prism_limit") then
   h:RemoveModifierByName("modifier_wc_ta_prism_limit")
  end
  local psi=h.FindAbilityByName and h:FindAbilityByName("templar_assassin_psi_blades")
  local disabled=h.PassivesDisabled and h:PassivesDisabled()
  local bonus=(psi and psi:GetLevel()>0 and not disabled) and math.max(0,math.floor(sfStat(h,"templar_assassin_8")+0.5)) or 0
  if bonus>0 then
   local b=(h.FindModifierByName and h:FindModifierByName("modifier_wc_ta_range")) or R.buff(h,h,"ta_range",-1,psi)
   if b and b:GetStackCount()~=bonus then b:SetStackCount(bonus) end
  elseif h.RemoveModifierByName then
   h:RemoveModifierByName("modifier_wc_ta_range")
  end
 end
end
function A.cleanup(m)
 if m.images then
  for _,u in ipairs(m.images) do X.remove(u) end
  m.images=nil
 end
 rays.clearAll(m)
 if X.valid(m.h) and m.h.RemoveModifierByName then
  m.h:RemoveModifierByName("modifier_wc_ta_range")
  m.h:RemoveModifierByName("modifier_wc_ta_prism_limit")
 end
end
function A.land(m,e,h,on)
 local u,v=e.attacker,e.target
 if (on[3]==0 and on[4]==0) or not X.valid(u) or (u~=h and u.wcImage~=h) or not X.valid(v) or not v.winterFoe then return end
 local a=u:FindAbilityByName("templar_assassin_psi_blades")
 if not a or a:GetLevel()==0 or u:PassivesDisabled() then return end
 local range=a:GetSpecialValueFor("attack_spill_range")+sfStat(h,"templar_assassin_9")
 local width=a:GetSpecialValueFor("attack_spill_width")
 local amount=(e.damage or 0)*a:GetSpecialValueFor("attack_spill_pct")/100
 if range<=0 or amount<=0 then return end
 local p=v:GetAbsOrigin()
 local rawDir=p-u:GetAbsOrigin() rawDir.z=0
 local dir=rawDir:Length2D()>0.001 and rawDir:Normalized() or Vector(1,0,0)
 local remaining,hit,visited={},{[v]=true},{}
 local hid=h.GetPlayerOwnerID and h:GetPlayerOwnerID() or -1
 for t in pairs(R.traps) do
  if not X.live(t) then R.traps[t]=nil
  elseif t:GetOwnerEntity()==h or (hid>=0 and t.GetPlayerOwnerID and t:GetPlayerOwnerID()==hid) then remaining[t]=true end
 end
 local function nearest(first)
  local best,dist,bestAlign,bestId=nil,range+.001,-math.huge,math.huge
  for t in pairs(remaining) do
   if not X.live(t) then
    remaining[t]=nil
   else
    local d=t:GetAbsOrigin()-p d.z=0
    local n=d:Length2D()
    local metric,align=nil,d:Dot(dir)
    if first then
     local along=align
     if along>=0 and along<=range then
      local offset=(d-dir*along):Length2D()
      if offset<=2*width then metric=along end
     end
    elseif n<=range then
     metric=n
    end
    if metric then
     local id=t.entindex and t:entindex() or 0
     if metric<dist-1e-4
      or (math.abs(metric-dist)<=1e-4 and (align>bestAlign+1e-4 or (math.abs(align-bestAlign)<=1e-4 and id<bestId))) then
      best,dist,bestAlign,bestId=t,metric,align,id
     end
    end
   end
  end
  return best
 end
 local function spawnPulse(startPos,endPos)
  local start,finish=startPos+Vector(0,0,85),endPos+Vector(0,0,85)
  local function emit()
   local beam=R.line("psi",start,finish)
   X.timer(h,.31,function() end,function() X.cut(beam) end)
  end
  emit()
  for i=1,3 do
   X.timer(h,i*.23,emit)
  end
 end
 local function segment(native,segLen,renderLen)
  local len=(segLen and segLen>0) and segLen or range
  local q=p+dir*len
  local lineHits=FindUnitsInLine(h:GetTeamNumber(),p,q,nil,width,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES)
  local wallLen=(native and renderLen and renderLen>0) and math.min(len,renderLen) or len
  local wallQ=p+dir*wallLen
  local wallHits=(wallLen<len-0.001)
   and FindUnitsInLine(h:GetTeamNumber(),p,wallQ,nil,width,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES)
   or lineHits
  local spillTriggered=false
  for _,enemy in ipairs(wallHits) do
   if enemy.winterFoe and enemy~=v then spillTriggered=true break end
  end
  -- R7 §17.3.8: Materialized Psi Blades wall ONLY spawns when Psi Blades spill actually hits another target, with 4s internal CD [П]!
  if on[4]==1 and spillTriggered and wallLen>=24 and X.now()>=(m.nextPsiWallAt or 0) then
   m.nextPsiWallAt=X.now()+4.0
   rays.add(m,a,p,wallQ,e.damage or 0)
  end
  if not native then
   spawnPulse(p,q)
   X.log("PRISM",u,nil,p,q,width,amount)
  end
  for _,enemy in ipairs(lineHits) do
   if enemy.winterFoe and not native and (not C.oncePerRayChain or not hit[enemy]) then
    ApplyDamage({attacker=u,victim=enemy,ability=a,damage=amount,damage_type=DAMAGE_TYPE_PURE,damage_flags=DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION})
   end
   hit[enemy]=true
  end
 end
 local t=on[3]==1 and nearest(true)
 local primRenderLen=nil
 if t then
  local td=t:GetAbsOrigin()-p td.z=0
  local tLen=td:Length2D()
  if tLen>0.001 then primRenderLen=math.min(range,tLen) end
 end
 segment(true,range,primRenderLen)
 local bounces,maxBounces=0,32
 while t and bounces<maxBounces and not visited[t] do
  bounces=bounces+1
  visited[t]=true
  remaining[t]=nil
  local prevP=p
  p=t:GetAbsOrigin()
  local nextT=nearest(false)
  local segLen=range
  if nextT then
   local d=nextT:GetAbsOrigin()-p d.z=0
   local len=d:Length2D()
   if len>0.001 then
    dir=d/len
    segLen=len
   else
    segLen=0
   end
  else
   local d=p-prevP d.z=0
   local len=d:Length2D()
   if len>0.001 then dir=d/len end
  end
  if segLen>0.001 then segment(false,segLen) end
  t=nextT
 end
end
local pack=R.mod("packwolf",{MODIFIER_PROPERTY_HEALTH_BONUS,MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE})
function pack:GetModifierHealthBonus() return self:GetStackCount()*C.hp*(1+sfStat(self:GetCaster(),"lycan_14")/100) end
function pack:GetModifierBaseAttack_BonusDamage() return self:GetStackCount()*C.damage*(1+sfStat(self:GetCaster(),"lycan_14")/100) end
function pack:GetTexture() return "lycan_summon_wolves" end
R.mod("specter",nil,{[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_UNSELECTABLE]=true,[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true})
function L.cleanup(m)
 if not m then return end
 if m.ghosts then
  for i=#m.ghosts,1,-1 do
   local u=m.ghosts[i]
   m.ghosts[i]=nil
   if X.valid(u) then X.remove(u) end
  end
  m.ghosts=nil
 end
 m.wolfCount=0
 m.kills=0
 local h=m.h
 if X.valid(h) then
  if h.RemoveModifierByName then h:RemoveModifierByName("modifier_wc_packwolf") end
  if h.CalculateStatBonus then h:CalculateStatBonus(true) end
 end
end
function L.sync(m,e,h,on)
 if not m then return end
 on=on or m.on or {}
 h=h or m.h
 if on[3]~=1 or not X.live(h) or h.wcGone then L.cleanup(m) end
end
function L.death(m,e,h,on)
 if e and e.unit==h then L.cleanup(m) return end
 if not on or on[3]==0 or e.attacker~=h or not X.valid(e.unit) or not e.unit.winterFoe or e.unit.wcPractice or not X.live(h) then return end
 m.kills=(m.kills or 0)+1
 if m.kills<C.wolfKills then return end
 m.kills=0 m.ghosts=m.ghosts or {}
 local u=CreateUnitByName("npc_dota_lycan_spirit_wolf",h:GetAbsOrigin(),true,h,h,h:GetTeamNumber())
 if not u then return end
 u.wcGhost=true u:SetIdleAcquire(false)
 local life=C.wolfTime+sfStat(h,"lycan_13")
 R.buff(h,u,"specter",life+.5)
 if #m.ghosts>=C.wolves then X.remove(table.remove(m.ghosts,1)) end
 table.insert(m.ghosts,u)
 local t=X.now()+life
 X.timer(h,.1,function()
  if X.live(h) and X.live(u) and X.now()<t and m.on and m.on[3]==1 then
   if (u:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()>250 then u:MoveToPosition(h:GetAbsOrigin()) end
   return .4
  end
 end,function() X.remove(u) end)
 X.log("SPIRIT_WOLF",h,u,#m.ghosts)
end
function L.tick(m,e,h,on)
 on=on or (m and m.on) or {}
 h=h or (m and m.h)
 if on[3]~=1 or not X.live(h) or h.wcGone then
  if m and (m.ghosts or (m.wolfCount or 0)~=0 or (X.valid(h) and h.HasModifier and h:HasModifier("modifier_wc_packwolf"))) then
   L.cleanup(m)
  end
  return
 end
 if not m.ghosts then return end
 for i=#m.ghosts,1,-1 do if not X.live(m.ghosts[i]) then table.remove(m.ghosts,i) end end
 local n=#m.ghosts
 if n~=m.wolfCount then
  m.wolfCount=n
  if n==0 then h:RemoveModifierByName("modifier_wc_packwolf")
  elseif X.live(h) then R.buff(h,h,"packwolf",-1):SetStackCount(n) end
  h:CalculateStatBonus(true)
 end
end
end
