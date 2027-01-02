return function(R)
local BossImmunity=require("winter.boss_immunity")
local ArenaCfg=require("winter.arena_cfg")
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
X.fx=X.fx or {}
-- Benevolent Companion Arcana Io Portal Pair visuals (VPK vpk_paths.txt:70386,70391,70416,70424; UNVERIFIED_CP pending L3 check)
X.fx.portalA=X.fx.portalA or "particles/econ/items/wisp/wisp_relocate_marker_ti7.vpcf"
X.fx.portalB=X.fx.portalB or "particles/econ/items/wisp/wisp_relocate_marker_ti7_endpoint.vpcf"
X.fx.portalTp=X.fx.portalTp or "particles/econ/items/wisp/wisp_relocate_teleport_ti7.vpcf"
X.fx.portalTpOut=X.fx.portalTpOut or "particles/econ/items/wisp/wisp_relocate_teleport_ti7_out.vpcf"
-- Batrider Napalm pool, groundfire & Flamebreak debuff visuals (VPK vpk_paths.txt:82539-82540,82550,82593-82594; UNVERIFIED_CP pending L3 check)
X.fx.oilPool=X.fx.oilPool or "particles/units/heroes/hero_batrider/batrider_oil_pool.vpcf"
X.fx.oilPoolColor=X.fx.oilPoolColor or "particles/units/heroes/hero_batrider/batrider_oil_pool_color.vpcf"
X.fx.oilFireB=X.fx.oilFireB or "particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire_b.vpcf"
X.fx.batBurn=X.fx.batBurn or "particles/units/heroes/hero_batrider/batrider_flamebreak_debuff.vpcf"
-- Brewmaster Thunder Clap WalrusPunch/WalrusKick visuals (UNVERIFIED_L3: CP layouts & sound event names pending local VPK/.vsndevts check)
X.fx.walrusPunch=X.fx.walrusPunch or "particles/units/heroes/hero_tusk/tusk_walruspunch_tgt.vpcf"
X.fx.walrusKick=X.fx.walrusKick or "particles/units/heroes/hero_tusk/tusk_walruskick_tgt.vpcf"
if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_walrus_launch","winter/modifier_wc_walrus_motion",LUA_MODIFIER_MOTION_VERTICAL or 2)
 LinkLuaModifier("modifier_wc_walrus_kick","winter/modifier_wc_walrus_motion",LUA_MODIFIER_MOTION_BOTH or 3)
 LinkLuaModifier("modifier_wc_lasso_reverse_orbit","winter/modifier_wc_lasso_reverse",LUA_MODIFIER_MOTION_HORIZONTAL or 1)
 LinkLuaModifier("modifier_wc_lasso_reverse_throw","winter/modifier_wc_lasso_reverse",LUA_MODIFIER_MOTION_BOTH or 3)
 LinkLuaModifier("modifier_wc_bat_burn","winter/modifier_wc_lasso_reverse",LUA_MODIFIER_MOTION_NONE or 0)
end
local IoR7=require("winter.io_r7")
local BrewCyclic=require("winter.brewmaster_cyclic")
if BrewCyclic and BrewCyclic.init then BrewCyclic.init() end
local B,I,F={},{},{}
R.modules.brewmaster=B R.modules.wisp=I R.modules.batrider=F
local hidden=R.mod("element",nil,{[MODIFIER_STATE_OUT_OF_GAME]=true,[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_UNSELECTABLE]=true})
local drunk=R.mod("drunk",{MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
-- R7 §17.3.16: 10% incoming damage reduction (replaces cancelled 50% DR!)
function drunk:GetModifierIncomingDamage_Percentage() return -10 end
function drunk:GetModifierMoveSpeedBonus_Percentage() return self:GetStackCount()-C.variance end
local used={}
-- R7 §17.3.16: Configurable Brewmaster R7 parameters ([П] pending owner L4 tuning)
B.CFG={
 clapBonusDamage=80,
 clapMinRadius=400,
 clapLaunchDuration=0.75,
 clapLaunchHeight=380,
 clapKnockbackDist=750,
 clapKnockbackDur=0.60,
 clapKnockbackHeight=180,
 staggerFracBase=0.30,
 staggerFracShard=0.50,
 staggerDuration=5.0,
 staggerTickInterval=0.5,
 driftChancePct=22,
 driftAngleMinDeg=20,
 driftAngleMaxDeg=45,
 driftAngleDeg=28,
 driftDurMin=0.4,
 driftDurMax=0.8,
 driftStepSpeed=160,
 driftStepInterval=0.05,
 shellDefaultDuration=16.0,
 shellTickInterval=0.05,
}
-- Linked via wc_roster (Client VM safe pure callbacks)
local brewShellGuard=R.mod("brew_shell_guard",{MODIFIER_PROPERTY_MIN_HEALTH})
function brewShellGuard:IsHidden() return true end
function brewShellGuard:RemoveOnDeath() return false end
function brewShellGuard:GetTexture() return "brewmaster_primal_split" end
function brewShellGuard:GetMinHealth()
 if not IsServer() then return end
 local p=self:GetParent()
 local m=self.m or (p and p.FindModifierByName and p:FindModifierByName("modifier_winter_gifts"))
 if m and B.canTriggerShells(m) then return 1 end
end
local brewStaggerMod=R.mod("brew_stagger",{})
function brewStaggerMod:IsHidden() return false end
function brewStaggerMod:IsDebuff() return true end
function brewStaggerMod:GetTexture() return "brewmaster_drunken_brawler" end
local brewVoidShell=R.mod("brew_void_shell",{MODIFIER_PROPERTY_EVASION_CONSTANT,MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE})
function brewVoidShell:IsHidden() return false end
function brewVoidShell:GetTexture() return "brewmaster_primal_split" end
function brewVoidShell:GetModifierEvasion_Constant() return self.evasion or 50 end
function brewVoidShell:GetModifierIncomingDamage_Percentage() return -(self.dr or 75) end
-- R7 §17.3.16: Thunder Clap launches nearby enemies upward like Walrus Punch & knocks Brewmaster backward!
-- UNVERIFIED_L3: WalrusPunch/WalrusKick particle CP layouts & primal_beast_pulverize_hit CP3/CP62 pending local VPK check.
local clapAbility=R.skill("clap","brewmaster_thunder_clap",function(m,a,o,h,u,p)
 local nativeApplied=false
 if o and o.OnSpellStart then
  local okOrig,errOrig=pcall(o.OnSpellStart,o)
  if okOrig then
   nativeApplied=true
  else
   print("[WC][Brewmaster] clap orig OnSpellStart err: "..tostring(errOrig))
  end
 end
 local function diagUnit(unit)
  local uname=(unit and unit.GetUnitName and unit:GetUnitName()) or tostring(unit)
  local hmc=unit and unit.IsCurrentlyHorizontalMotionControlled and unit:IsCurrentlyHorizontalMotionControlled() or false
  local vmc=unit and unit.IsCurrentlyVerticalMotionControlled and unit:IsCurrentlyVerticalMotionControlled() or false
  local names={}
  if unit and unit.FindAllModifiers then
   local okM,list=pcall(unit.FindAllModifiers,unit)
   if okM and type(list)=="table" then
    for _,mod in ipairs(list) do
     names[#names+1]=(mod and mod.GetName and mod:GetName()) or tostring(mod)
    end
   end
  end
  return uname.." hmc="..tostring(hmc).." vmc="..tostring(vmc).." mods=["..table.concat(names,",").."]"
 end
 local origin=h:GetAbsOrigin()
 local clapDmgBonus=sfStat(h,"brewmaster_1")
 local clapRadBonus=math.max(0,sfStat(h,"brewmaster_2"))
 local baseRadius=math.max(B.CFG.clapMinRadius,(o and o.GetSpecialValueFor and o:GetSpecialValueFor("radius")) or B.CFG.clapMinRadius)
 local radius=baseRadius+clapRadBonus
 local nativeDmg=(o and o.GetSpecialValueFor and tonumber(o:GetSpecialValueFor("damage"))) or 0
 local nativeDur=7
 local rawDur=(o and o.GetSpecialValueFor and tonumber(o:GetSpecialValueFor("duration"))) or 0
 if rawDur>0 then nativeDur=rawDur end
 if not nativeApplied then
  h:EmitSound("Hero_Brewmaster.ThunderClap")
 end
 h:EmitSound("Hero_Tusk.WalrusPunch.Target")
 X.pop("slam",origin,radius)
 X.pop("ring",origin,radius)
 local srcNative=X.valid(o) and o or (X.valid(a) and a or nil)
 local bonusDmg=B.CFG.clapBonusDamage+clapDmgBonus
 for _,v in ipairs(X.all(h,origin,radius)) do
  if v.winterFoe and X.live(v) then
   local magicImmune=v.IsMagicImmune and v:IsMagicImmune()
   local inOuter=clapRadBonus>0 and (v:GetAbsOrigin()-origin):Length2D()>baseRadius
   if not magicImmune then
    if not nativeApplied or inOuter then
     if nativeDmg>0 then X.hurt(h,srcNative,v,nativeDmg,false) end
     if X.live(v) and v.AddNewModifier and (not inOuter or not v.HasModifier or not v:HasModifier("modifier_brewmaster_thunder_clap")) then
      v:AddNewModifier(h,srcNative,"modifier_brewmaster_thunder_clap",{duration=nativeDur})
     end
    end
    if bonusDmg>0 and X.live(v) then X.hurt(h,a,v,bonusDmg,false) end
   end
   if not BossImmunity.isBoss(v) and X.live(v) then
    local vp=v:GetAbsOrigin()
    X.pop("walrusPunch",vp,nil,v)
    local canLaunch=(not v.IsCurrentlyHorizontalMotionControlled or not v:IsCurrentlyHorizontalMotionControlled())
     and (not v.IsCurrentlyVerticalMotionControlled or not v:IsCurrentlyVerticalMotionControlled())
     and (not v.HasModifier or not v:HasModifier("modifier_wc_walrus_launch"))
    if canLaunch then
     local lm=v:AddNewModifier(h,a,"modifier_wc_walrus_launch",{duration=B.CFG.clapLaunchDuration,height=B.CFG.clapLaunchHeight})
     if not lm then print("[WC][Brewmaster] launch AddNewModifier returned nil on "..diagUnit(v)) end
    else
     print("[WC][Brewmaster] skip launch on "..diagUnit(v))
    end
   end
  end
 end
 local backDir=-h:GetForwardVector() backDir.z=0
 if backDir:Length2D()>0.1 then
  local bd=backDir:Normalized()
  local canKick=(not h.IsCurrentlyHorizontalMotionControlled or not h:IsCurrentlyHorizontalMotionControlled())
   and (not h.IsCurrentlyVerticalMotionControlled or not h:IsCurrentlyVerticalMotionControlled())
   and (not h.HasModifier or not h:HasModifier("modifier_wc_walrus_kick"))
  if canKick then
   h:EmitSound("Hero_Tusk.WalrusKick.Target")
   X.pop("walrusKick",origin,nil,h)
   local km=h:AddNewModifier(h,a,"modifier_wc_walrus_kick",{duration=B.CFG.clapKnockbackDur,distance=B.CFG.clapKnockbackDist,height=B.CFG.clapKnockbackHeight,dir_x=bd.x,dir_y=bd.y})
   if not km then print("[WC][Brewmaster] kick AddNewModifier returned nil on "..diagUnit(h)) end
  else
   print("[WC][Brewmaster] skip kick on "..diagUnit(h))
  end
 else
  print("[WC][Brewmaster] skip kick: degenerate forward vector on "..diagUnit(h))
 end
end,true)
function clapAbility:GetCooldown(i)
 local h=self and self.GetCaster and self:GetCaster() or nil
 local o=(not IsServer or IsServer()) and X.valid(h) and h.FindAbilityByName and h:FindAbilityByName("brewmaster_thunder_clap") or nil
 local base
 if o and type(o.GetCooldown)=="function" then
  base=o:GetCooldown(i)
 elseif self and self.BaseClass and type(self.BaseClass.GetCooldown)=="function" then
  base=self.BaseClass.GetCooldown(self,i)
 end
 if type(base)~="number" or base<=0 then return 0 end
 local delta=sfStat(h,"brewmaster_3")
 return delta~=0 and math.max(0.1,base+delta) or base
end
local clock=R.mod("brewclock")
function clock:GetTexture() return "brewmaster_cinder_brew" end
local function available(u)
 if not X.live(u) or u:HasModifier("modifier_wc_element") then return false end
 for _,k in ipairs({"earth","storm","fire","void"}) do if not used[k] then return true end end
 return false
end
local element=R.skill("element","brewmaster_primal_split",function(m,a,o,h,u)
 local options={}
 for _,k in ipairs({"earth","storm","fire","void"}) do if not used[k] then table.insert(options,k) end end
 local function refund()
  a:RefundManaCost() a:EndCooldown()
  a:SetCurrentAbilityCharges(math.min(4,a:GetCurrentAbilityCharges()+1))
 end
 if not available(u) then refund() return end
 local k=options[RandomInt(1,#options)]
 local b=CreateUnitByName("npc_dota_brewmaster_"..k.."_"..math.min(3,a:GetLevel()),u:GetAbsOrigin(),true,u,u,u:GetTeamNumber())
 if not b then refund() return end
 for i=0,5 do
  local ab=b:GetAbilityByIndex(i)
  if ab and ab:GetLevel()==0 then ab:SetLevel(1) end
 end
 local id=u:GetPlayerOwnerID()
 if id<0 and u.wcPartner then id=h:GetPlayerOwnerID() end
 if id>=0 then b:SetOwner(u) b:SetControllableByPlayer(id,true) end
 used[k]=b
 local hp=u:GetHealth() local q=u:GetAbsOrigin()
 local lock=R.buff(h,u,"element",C.split+.3,a)
 if not lock then used[k]=nil X.remove(b) refund() return end
 local t=X.now()+C.split
 local killed=false
 X.timer(h,0,function()
  if not X.live(b) then killed=true return end
  if not X.live(u) or u.wcGone or not X.valid(lock) or X.now()>=t then return end
  q=b:GetAbsOrigin() u:SetAbsOrigin(q)
  return .04
 end,function()
  used[k]=nil X.remove(b)
  if X.valid(u) then
   u:RemoveNoDraw() require("winter.wardrobe").hide(u,false)
   X.release(u,lock)
   if X.live(u) then u:SetHealth(math.max(1,math.min(u:GetMaxHealth(),math.floor(hp*(killed and 1-C.penalty or 1))))) end
   X.log("SPLIT_END",h,u,k,hp,killed,u:GetHealth())
  end
 end)
 u:AddNoDraw() require("winter.wardrobe").hide(u,true)
 X.log("SPLIT",h,u,k,hp)
end,true)
function element:CastFilterResultTarget(u)
 local h=self and self.GetCaster and self:GetCaster() or nil
 if not X.valid(h) or not X.valid(u) then return UF_FAIL_CUSTOM end
 if (u.IsRealHero and not u:IsRealHero()) or (u.GetTeamNumber and h.GetTeamNumber and u:GetTeamNumber()~=h:GetTeamNumber()) or (IsServer() and not available(u)) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function element:GetCustomCastErrorTarget() return "Нет свободной стихии или цель недоступна" end
function element:OnAbilityPhaseStart() return available(self:GetCursorTarget()) end
-- R7 §17.3.16: Sequential Spirit Shells on lethal damage (Earth 75% -> Fire 50% -> Storm 25%; Scepter adds Void 5% HP / 50% evasion / 75% DR)
B.SHELL_ORDER = {
 { key = "earth", hpPct = 0.75 },
 { key = "fire", hpPct = 0.50 },
 { key = "storm", hpPct = 0.25 },
 { key = "void", hpPct = 0.05, scepterOnly = true, evasion = 50, dr = 75 },
}

-- R7 §17.3.16: New Brewmaster Innate (Delayed Damage: 30% over 5s, Shard -> 50% over 5s [П])
function B.computeDelayedDamage(rawDamage, hasShard)
 local frac = hasShard and B.CFG.staggerFracShard or B.CFG.staggerFracBase
 return rawDamage * (1 - frac), rawDamage * frac, B.CFG.staggerDuration
end

function B.getShellSequence(hasScepter)
 local out = {}
 for _, s in ipairs(B.SHELL_ORDER) do
  if not s.scepterOnly or hasScepter then out[#out + 1] = s end
 end
 return out
end

local function hideWardrobe(u,hide)
 local ok,wd=pcall(require,"winter.wardrobe")
 if ok and wd and wd.hide then pcall(wd.hide,u,hide) end
end

local function clearDrift(m)
 if not m then return end
 m.driftUntil=nil
 m.driftDir=nil
 m.driftLastAt=nil
 m.driftActive=nil
 m.driftToken=(m.driftToken or 0)+1
end

local function clearStagger(m)
 if not m then return end
 m.staggerPool=0
 m.staggerEntries=nil
 m.staggerLastAt=nil
 m.staggerRunning=nil
 m.staggerTick=nil
 m.staggerToken=(m.staggerToken or 0)+1
 if X.valid(m.h) and m.h.RemoveModifierByName then m.h:RemoveModifierByName("modifier_wc_brew_stagger") end
end

local function syncStaggerMod(h,pool)
 if not X.valid(h) then return end
 if pool and pool>0.01 then
  local mod=(h.FindModifierByName and h:FindModifierByName("modifier_wc_brew_stagger")) or R.buff(h,h,"brew_stagger",-1,nil)
  if mod then mod:SetStackCount(math.max(1,math.ceil(pool))) end
 else
  if h.RemoveModifierByName then h:RemoveModifierByName("modifier_wc_brew_stagger") end
 end
end

local function enqueueStagger(m,h,delayed,dur,attacker)
 if not m or not X.live(h) or delayed<=0 then return end
 dur=math.max(0.1,dur or B.CFG.staggerDuration)
 m.staggerEntries=m.staggerEntries or {}
 m.staggerEntries[#m.staggerEntries+1]={remaining=delayed,rate=delayed/dur,attacker=attacker}
 m.staggerPool=(m.staggerPool or 0)+delayed
 syncStaggerMod(h,m.staggerPool)
 if m.staggerRunning then return end
 m.staggerRunning=true
 m.staggerLastAt=X.now()
 local token=(m.staggerToken or 0)+1
 m.staggerToken=token
 X.timer(h,B.CFG.staggerTickInterval,function()
  if m.staggerToken~=token or m.shellState or not X.live(h) then return end
  local entries=m.staggerEntries
  if not entries or #entries==0 then clearStagger(m) return end
  local now=X.now()
  local dt=math.max(0.01,math.min(B.CFG.staggerDuration,now-(m.staggerLastAt or now)))
  m.staggerLastAt=now
  local totalTick=0
  local totalRem=0
  local lastAttacker=nil
  local nextEntries={}
  for _,en in ipairs(entries) do
   local take=math.min(en.remaining,en.rate*dt)
   if take>0 then
    totalTick=totalTick+take
    if X.valid(en.attacker) then lastAttacker=en.attacker end
   end
   local rem=en.remaining-take
   if rem>0.01 then
    en.remaining=rem
    totalRem=totalRem+rem
    nextEntries[#nextEntries+1]=en
   end
  end
  m.staggerEntries=nextEntries
  m.staggerPool=totalRem
  if totalTick>0 then
   m.staggerTick=true
   local ok,err=pcall(ApplyDamage,{
    victim=h,
    attacker=X.valid(lastAttacker) and lastAttacker or h,
    damage=totalTick,
    damage_type=DAMAGE_TYPE_PURE,
    damage_flags=DOTA_DAMAGE_FLAG_NON_LETHAL+DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION+DOTA_DAMAGE_FLAG_HPLOSS+(rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL") or 0),
   })
   m.staggerTick=nil
   if not ok then print("[WC] ERROR brew stagger "..tostring(err)) end
  end
  if totalRem<=0.01 or not X.live(h) then clearStagger(m) return end
  syncStaggerMod(h,totalRem)
  return B.CFG.staggerTickInterval
 end,function()
  if m.staggerToken==token then clearStagger(m) end
 end)
end

local function consumeSplitCooldown(split)
 if not X.valid(split) then return end
 local lvl=math.max(1,(split.GetLevel and split:GetLevel()) or 1)
 local cd=0
 if split.GetCooldown then
  cd=split:GetCooldown(lvl-1) or 0
  if cd<=0 then cd=split:GetCooldown(lvl) or 0 end
 end
 if cd>0 and split.StartCooldown then
  split:StartCooldown(cd)
 elseif split.UseResources then
  split:UseResources(false,false,false,true)
 end
end

local function spawnShellUnit(h,st,index,pos)
 local spec=st.seq[index]
 if not spec then return nil,nil end
 local unitName="npc_dota_brewmaster_"..spec.key.."_"..st.splitLvl
 local shell=CreateUnitByName(unitName,pos,true,h,h,h:GetTeamNumber())
 if not X.valid(shell) then return nil,nil end
 for i=0,5 do
  local ab=shell.GetAbilityByIndex and shell:GetAbilityByIndex(i)
  if ab and ab.GetLevel and ab:GetLevel()==0 and ab.SetLevel then ab:SetLevel(1) end
 end
 local id=h.GetPlayerOwnerID and h:GetPlayerOwnerID() or -1
 if id>=0 then
  if shell.SetOwner then shell:SetOwner(h) end
  if shell.SetControllableByPlayer then shell:SetControllableByPlayer(id,true) end
 end
 local shellMaxHp=math.max(1,math.floor(st.maxHp*spec.hpPct+sfStat(h,"brewmaster_12")+0.5))
 if shell.SetBaseMaxHealth then shell:SetBaseMaxHealth(shellMaxHp) end
 if shell.SetMaxHealth then shell:SetMaxHealth(shellMaxHp) end
 if shell.SetHealth then shell:SetHealth(shellMaxHp) end
 local bonus=sfStat(h,"brewmaster_13")
 if bonus~=0 then
  shell:SetBaseDamageMin(shell:GetBaseDamageMin()+bonus)
  shell:SetBaseDamageMax(shell:GetBaseDamageMax()+bonus)
 end
 shell.wcBrewShell=true
 shell.wcBrewOwner=h
 shell.wcBrewShellKey=spec.key
 local vm=nil
 if spec.key=="void" then
  local rem=math.max(0.1,st.endTime-X.now()+0.5)
  vm=R.buff(h,shell,"brew_void_shell",rem,st.ability)
  if vm then vm.evasion=spec.evasion or 50 vm.dr=spec.dr or 75 end
 end
 X.log("BREW_SHELL_SPAWN",h,shell,spec.key,index,#st.seq,shellMaxHp,math.max(0,st.endTime-X.now()))
 return shell,vm
end

local function finishSpiritShells(m,st,alive,pos,reason,shellHp)
 if not st or st.finished then return end
 st.finished=true
 if m.shellState==st then m.shellState=nil end
 m.shellToken=(m.shellToken or 0)+1
 if X.valid(st.voidMod) then st.voidMod:Destroy() st.voidMod=nil end
 local oldUnit=st.unit
 st.unit=nil
 if X.valid(oldUnit) then
  if oldUnit.RemoveModifierByName then oldUnit:RemoveModifierByName("modifier_wc_brew_void_shell") end
  X.remove(oldUnit)
 end
 clearStagger(m)
 clearDrift(m)
 local h=m.h
 if X.valid(h) then
  if h.RemoveNoDraw then h:RemoveNoDraw() end
  hideWardrobe(h,false)
  local finalPos=pos or st.lastPos or h:GetAbsOrigin()
  if finalPos then
   if GetGroundPosition then finalPos=GetGroundPosition(finalPos,h) end
   if FindClearSpaceForUnit then FindClearSpaceForUnit(h,finalPos,true) else h:SetAbsOrigin(finalPos) end
  end
  if X.valid(st.lock) then X.release(h,st.lock) end
  if h.RemoveModifierByName then h:RemoveModifierByName("modifier_wc_element") end
  if alive then
   if X.live(h) and shellHp and shellHp>0 then
    h:SetHealth(math.max(1,math.min(h:GetMaxHealth(),math.floor(shellHp))))
   end
  elseif reason~="cleanup" and X.live(h) then
   h:ForceKill(false)
  end
 end
 X.log("BREW_SHELL_END",h,nil,reason,alive,st.index,#st.seq)
end

local function advanceSpiritShell(m,st,deadPos)
 if not st or st.finished or m.shellState~=st then return end
 local pos=deadPos or st.lastPos or (X.valid(m.h) and m.h:GetAbsOrigin())
 if X.valid(st.voidMod) then st.voidMod:Destroy() st.voidMod=nil end
 local oldUnit=st.unit
 st.unit=nil
 local shp=1
 if X.valid(oldUnit) then
  pos=oldUnit:GetAbsOrigin() or pos
  shp=(oldUnit.GetHealth and math.max(1,oldUnit:GetHealth() or 1)) or 1
  if oldUnit.RemoveModifierByName then oldUnit:RemoveModifierByName("modifier_wc_brew_void_shell") end
  X.remove(oldUnit)
 end
 -- Shared non-resetting timer: if expired, return Brewmaster alive at dead shell position with consistent HP.
 if X.now()>=st.endTime then
  finishSpiritShells(m,st,true,pos,"timer_expired",shp)
  return
 end
 if st.index>=#st.seq then
  finishSpiritShells(m,st,false,pos,"last_shell_died",nil)
  return
 end
 local nextIdx=st.index+1
 local nextShell,vm=spawnShellUnit(m.h,st,nextIdx,pos)
 if not nextShell then
  finishSpiritShells(m,st,true,pos,"spawn_failed",nil)
  return
 end
 st.index=nextIdx
 st.unit=nextShell
 st.voidMod=vm
 st.lastPos=pos
 if X.valid(m.h) then m.h:SetAbsOrigin(pos) end
end

function B.canTriggerShells(m)
 if not m or not m.on or m.on[4]~=1 or m.shellState then return false,nil end
 if m.shellBlockedUntil and X.now()<m.shellBlockedUntil then return false,nil end
 local h=m.h
 if not X.live(h) then return false,nil end
 if h.PassivesDisabled and h:PassivesDisabled() then return false,nil end
 local split=h.FindAbilityByName and h:FindAbilityByName("brewmaster_primal_split")
 if not X.valid(split) or (split.GetLevel and (split:GetLevel() or 0)<=0) then return false,nil end
 if split.IsCooldownReady and not split:IsCooldownReady() then return false,nil end
 if split.GetCooldownTimeRemaining and (split:GetCooldownTimeRemaining() or 0)>0 then return false,nil end
 return true,split
end

function B.enterSpiritShells(m,splitAbility)
 if not m or m.shellState then return false end
 local h=m.h
 if not X.live(h) then return false end
 local split=splitAbility or (h.FindAbilityByName and h:FindAbilityByName("brewmaster_primal_split"))
 local hasScepter=h.HasScepter and h:HasScepter() or false
 local seq=B.getShellSequence(hasScepter)
 if #seq==0 then return false end
 local dur=(X.valid(split) and split.GetSpecialValueFor and split:GetSpecialValueFor("duration")) or 0
 if dur<=0 then dur=B.CFG.shellDefaultDuration end
 local startTime=X.now()
 local endTime=startTime+dur
 local startPos=h:GetAbsOrigin()
 local splitLvl=math.max(1,math.min(3,(X.valid(split) and split.GetLevel and split:GetLevel()) or 1))
 local token=(m.shellToken or 0)+1
 m.shellToken=token
 local st={
  token=token,
  epoch=X.epoch,
  seq=seq,
  index=1,
  unit=nil,
  voidMod=nil,
  endTime=endTime,
  startTime=startTime,
  maxHp=math.max(1,h:GetMaxHealth() or 1),
  splitLvl=splitLvl,
  lastPos=startPos,
  lock=nil,
  ability=split,
  finished=false,
 }
 -- Spawn shell #1 before hiding Brewmaster so a spawn failure never leaves hero stuck out-of-game.
 local shell,vm=spawnShellUnit(h,st,1,startPos)
 if not shell then return false end
 st.unit=shell
 st.voidMod=vm
 local lock=R.buff(h,h,"element",dur+0.5,split)
 if not lock then
  if X.valid(vm) then vm:Destroy() end
  X.remove(shell)
  return false
 end
 st.lock=lock
 m.shellState=st
 clearStagger(m)
 clearDrift(m)
 consumeSplitCooldown(split)
 if h.AddNoDraw then h:AddNoDraw() end
 hideWardrobe(h,true)
 X.timer(h,B.CFG.shellTickInterval,function()
  if st.finished or m.shellState~=st or m.shellToken~=token then return end
  if not X.valid(h) then return end
  local curUnit=st.unit
  if X.now()>=st.endTime then
   local pos=(X.valid(curUnit) and curUnit:GetAbsOrigin()) or st.lastPos or h:GetAbsOrigin()
   local shp=(X.live(curUnit) and curUnit.GetHealth and curUnit:GetHealth()) or nil
   finishSpiritShells(m,st,true,pos,"timer_expired",shp)
   return
  end
  if not X.live(curUnit) then
   advanceSpiritShell(m,st,st.lastPos)
   if st.finished then return end
  else
   st.lastPos=curUnit:GetAbsOrigin()
   h:SetAbsOrigin(st.lastPos)
  end
  return B.CFG.shellTickInterval
 end,function()
  if not st.finished then finishSpiritShells(m,st,true,st.lastPos,"aborted",nil) end
 end)
 return true
end

local function ensureShellGuard(m,h,on)
 if not X.valid(h) then return end
 if on[4]==1 then
  local guard=(h.FindModifierByName and h:FindModifierByName("modifier_wc_brew_shell_guard")) or R.buff(h,h,"brew_shell_guard",-1,nil)
  if guard then guard.m=m end
 elseif h.RemoveModifierByName then
  h:RemoveModifierByName("modifier_wc_brew_shell_guard")
 end
end

function B.sync(m,e,h,on)
 local stance=h:FindAbilityByName("brewmaster_drunken_brawler")
 if stance then stance:SetActivated(on[3]~=1) end
 local split=h:FindAbilityByName("brewmaster_primal_split")
 if split and split.SetActivated then split:SetActivated(on[4]~=1) end
 if on[2]==0 then m.brewAt=nil h:RemoveModifierByName("modifier_wc_brewclock") end
 if on[3]==0 then clearDrift(m) h:RemoveModifierByName("modifier_wc_drunk") end
 R.swap(m,"clap",on[1]==1)
 -- R7 §17.3.16: keep native brewmaster_primal_split intact (never swap to legacy wc_element).
 R.swap(m,"element",false)
 ensureShellGuard(m,h,on)
 if on[4]==0 and m.shellState then
  finishSpiritShells(m,m.shellState,true,m.shellState.lastPos,"cleanup",nil)
 end
 if BrewCyclic and BrewCyclic.sync then BrewCyclic.sync(m) end
end

function B.cast(m,e,h,on)
 if not m or not e or e.unit~=h then return end
 local a=e.ability
 if not a or (a.IsNull and a:IsNull()) then return end
 local k=a:GetAbilityName()
 if k=="brewmaster_primal_split" and on and on[4]==1 and not m.shellState then
  -- Regression guard: manual Primal Split cast must never waste the Spirit Shells cooldown while G4 is active.
  if a.EndCooldown then a:EndCooldown() end
  if a.RefundManaCost then a:RefundManaCost() end
  if a.SetActivated then a:SetActivated(false) end
  if h.Stop then h:Stop() end
  X.log("BREW_SPLIT_BLOCKED",h,nil,"g4_active")
  return
 end
 if k=="brewmaster_thunder_clap" and (not on or on[1]~=1) then
  adjustNativeCooldown(h,a,"brewmaster_3")
  local dmgBonus=sfStat(h,"brewmaster_1")
  local radBonus=math.max(0,sfStat(h,"brewmaster_2"))
  if dmgBonus>0 or radBonus>0 then
   local origin=h:GetAbsOrigin()
   local baseRad=R.val(a,"radius",B.CFG.clapMinRadius)
   local nativeDmg=R.val(a,"damage",0)
   local nativeDur=R.val(a,"duration",3.5)
   local snapDists={}
   for _,v in ipairs(X.all(h,origin,baseRad+radBonus)) do
    if v.winterFoe and X.live(v) then snapDists[v]=(v:GetAbsOrigin()-origin):Length2D() end
   end
   X.timer(h,0.01,function()
    if not X.live(h) then return end
    local srcAb=X.valid(a) and a or nil
    for v,dist in pairs(snapDists) do
     if X.live(v) and not (v.IsMagicImmune and v:IsMagicImmune()) then
      if dist<=baseRad then
       if dmgBonus>0 then X.hurt(h,srcAb,v,dmgBonus,false) end
      elseif radBonus>0 then
       local alreadyHit=v.HasModifier and v:HasModifier("modifier_brewmaster_thunder_clap")
       local outerDmg=(alreadyHit and 0 or nativeDmg)+dmgBonus
       if outerDmg>0 then X.hurt(h,srcAb,v,outerDmg,false) end
       if X.live(v) and v.AddNewModifier and not alreadyHit then
        v:AddNewModifier(h,srcAb,"modifier_brewmaster_thunder_clap",{duration=nativeDur})
       end
      end
     end
    end
   end)
  end
 elseif k=="brewmaster_cinder_brew" then
  adjustNativeCooldown(h,a,"brewmaster_7")
  local radBonus=math.max(0,sfStat(h,"brewmaster_6"))
  if radBonus>0 and a.GetCursorPosition then
   local origin=h:GetAbsOrigin()
   local targetPos=a:GetCursorPosition()
   if targetPos then
    local baseRad=R.val(a,"radius",400)
    local projSpeed=R.val(a,"projectile_speed",950)
    local dur=R.val(a,"duration",5)
    local delay=math.max(0.05,(targetPos-origin):Length2D()/projSpeed)
    -- UNVERIFIED_ENGINE: native Cinder Brew barrel splash timing (dist/projectile_speed); outer ring avoids double-application inside baseRad.
    X.timer(h,delay,function()
     if not X.valid(h) then return end
     local srcAb=X.valid(a) and a or nil
     for _,v in ipairs(X.all(h,targetPos,baseRad+radBonus)) do
      if v.winterFoe and X.live(v) and not (v.IsMagicImmune and v:IsMagicImmune()) and (v:GetAbsOrigin()-targetPos):Length2D()>baseRad then
       if v.AddNewModifier and (not v.HasModifier or not v:HasModifier("modifier_brewmaster_cinder_brew")) then
        v:AddNewModifier(h,srcAb,"modifier_brewmaster_cinder_brew",{duration=dur})
       end
      end
     end
    end)
   end
  end
 end
end

-- Pre-damage hook for addon_game_mode.lua:SetDamageFilter (R7 §17.3.16).
-- Defers 30% (50% with Shard [П] per KB §17.3.16) BEFORE HP hits 0 and triggers G4 Spirit Shells on lethal hits.
function B.filterDamage(m,e)
 local raw=tonumber(e and e.damage) or 0
 local pass={allow=true,originalDamage=raw,immediateDamage=raw,deferredDamage=0,triggeredShells=false,applied=false}
 if not m or not e then return pass end
 m.brewFilterWired=true
 if m.staggerTick or raw<=0 then return pass end
 local dflags=tonumber(e.damage_flags or e.damage_flags_const) or 0
 local hpLossFlag=rawget(_G,"DOTA_DAMAGE_FLAG_HPLOSS") or 0
 local nonLethalFlag=rawget(_G,"DOTA_DAMAGE_FLAG_NON_LETHAL") or 0
 local isHpLoss=(hpLossFlag~=0 and bit and bit.band(dflags,hpLossFlag)~=0) or false
 local isNonLethal=(nonLethalFlag~=0 and bit and bit.band(dflags,nonLethalFlag)~=0) or false
 local h=m.h
 local victim=e.victim or (e.entindex_victim_const and e.entindex_victim_const>0 and EntIndexToHScript(e.entindex_victim_const))
 local attacker=e.attacker or (e.entindex_attacker_const and e.entindex_attacker_const>0 and EntIndexToHScript(e.entindex_attacker_const))
 if victim~=h or not X.live(h) then return pass end
 if m.shellState then
  e.damage=0
  return {allow=false,originalDamage=raw,immediateDamage=0,deferredDamage=0,triggeredShells=false,applied=true,reason="in_spirit_shells"}
 end
 if isHpLoss and attacker==victim then return pass end
 local passivesOff=h.PassivesDisabled and h:PassivesDisabled() or false
 local immediate,delayed,dur=raw,0,B.CFG.staggerDuration
 if not passivesOff then
  local hasShard=h.HasModifier and h:HasModifier("modifier_item_aghanims_shard") or false
  immediate,delayed,dur=B.computeDelayedDamage(raw,hasShard)
 end
 local curHp=h:GetHealth() or 0
 if not isNonLethal and immediate>=curHp then
  local canShell,split=B.canTriggerShells(m)
  if canShell then
   if B.enterSpiritShells(m,split) then
    e.damage=0
    return {allow=false,originalDamage=raw,immediateDamage=0,deferredDamage=0,triggeredShells=true,applied=true}
   end
   -- Opus C1: failed shell entry must NEVER leave hero immortal at 1 HP via GetMinHealth!
   m.shellBlockedUntil=X.now()+1.0
   print("[WC] WARN brewmaster enterSpiritShells failed on lethal hit; allowing lethal damage")
  end
  e.damage=immediate
  return {allow=true,originalDamage=raw,immediateDamage=immediate,deferredDamage=0,triggeredShells=false,applied=(delayed>0)}
 end
 if delayed>0 then
  e.damage=immediate
  enqueueStagger(m,h,delayed,dur,attacker)
  return {allow=true,originalDamage=raw,immediateDamage=immediate,deferredDamage=delayed,triggeredShells=false,applied=true}
 end
 return pass
end

function B.hurt(m,e,h,on)
 if not m or m.brewFilterWired then return end
 if e.unit~=h or not X.live(h) or (e.damage or 0)<=0 or m.staggerTick or m.shellState then return end
 if h.PassivesDisabled and h:PassivesDisabled() then return end
 -- If modifier_wc_brew_shell_guard clamped HP to 1 on a lethal hit, enter Spirit Shells instead of healing!
 if h:GetHealth()<=1 then
  local canShell,split=B.canTriggerShells(m)
  if canShell then
   if not B.enterSpiritShells(m,split) then
    m.shellBlockedUntil=X.now()+1.0
    print("[WC] WARN brewmaster fallback enterSpiritShells failed at 1 HP; forcing kill")
    if h.ForceKill then h:ForceKill(false) end
   end
  end
  return
 end
 -- Fallback innate delayed damage stagger (30% or 50% with Shard over 5s [П]) when SetDamageFilter is not wired.
 local hasShard=h.HasModifier and h:HasModifier("modifier_item_aghanims_shard") or false
 local _,delayed,dur=B.computeDelayedDamage(e.damage,hasShard)
 if delayed>1 then
  h:SetHealth(math.min(h:GetMaxHealth(),h:GetHealth()+delayed))
  enqueueStagger(m,h,delayed,dur,e.attacker)
 end
end

function B.death(m,e,h,on)
 if not m or not e then return end
 local st=m.shellState
 if st and st.unit and e.unit==st.unit then
  advanceSpiritShell(m,st,X.valid(e.unit) and e.unit:GetAbsOrigin() or st.lastPos)
  return
 end
 if e.unit==h then
  clearStagger(m)
  clearDrift(m)
  if m.shellState then finishSpiritShells(m,m.shellState,false,m.shellState.lastPos,"cleanup",nil) end
 end
end

function B.cleanup(m)
 if not m then return end
 clearStagger(m)
 clearDrift(m)
 m.brewAt=nil
 m.mistake=nil
 if m.shellState then
  finishSpiritShells(m,m.shellState,true,m.shellState.lastPos,"cleanup",nil)
 end
 if BrewCyclic and BrewCyclic.cleanup then BrewCyclic.cleanup(m) end
 local h=m.h
 if X.valid(h) then
  local split=h.FindAbilityByName and h:FindAbilityByName("brewmaster_primal_split")
  if split and split.SetActivated then split:SetActivated(true) end
  if h.RemoveModifierByName then
   h:RemoveModifierByName("modifier_wc_element")
   h:RemoveModifierByName("modifier_wc_brew_stagger")
   h:RemoveModifierByName("modifier_wc_brew_void_shell")
   h:RemoveModifierByName("modifier_wc_brew_shell_guard")
   h:RemoveModifierByName("modifier_wc_drunk")
   h:RemoveModifierByName("modifier_wc_brewclock")
  end
 end
end

local function canStaggerDrift(h)
 if not X.live(h) then return false end
 if h.IsStunned and h:IsStunned() then return false end
 if h.IsRooted and h:IsRooted() then return false end
 if h.IsOutOfGame and h:IsOutOfGame() then return false end
 if h.IsCurrentlyHorizontalMotionControlled and h:IsCurrentlyHorizontalMotionControlled() then return false end
 if h.IsCurrentlyVerticalMotionControlled and h:IsCurrentlyVerticalMotionControlled() then return false end
 if h.HasModifier and h:HasModifier("modifier_wc_flight") then return false end
 return true
end

function B.tick(m,e,h,on)
 if on[3]==0 then clearDrift(m) h:RemoveModifierByName("modifier_wc_drunk") return end
 if not X.live(h) or m.shellState then clearDrift(m) return end
 if X.now()<(m.sleepCheck or -1) then return end
 m.sleepCheck=X.now()+C.check
 local dMod=R.buff(h,h,"drunk",C.check+.5)
 if dMod then dMod:SetStackCount(RandomInt(0,C.variance*2)) end
 -- R7 §17.3.16: Replace cancelled random sleep with gentle lateral Drunken Stagger (20-45 deg, 0.4-0.8s [П], NO MoveToPosition order hijack!)
 if h:IsMoving() and canStaggerDrift(h) and RollPercentage(B.CFG.driftChancePct) then
  local fwd=h:GetForwardVector() fwd.z=0
  if fwd:Length2D()>0.1 then
   local fwdN=fwd:Normalized()
   local deg=RandomFloat(B.CFG.driftAngleMinDeg,B.CFG.driftAngleMaxDeg)*(RandomInt(0,1)==0 and 1 or -1)
   local rad=math.rad(deg)
   local perp=Vector(-fwdN.y,fwdN.x,0):Normalized()
   m.driftDir=perp*math.sin(rad)
   m.driftUntil=X.now()+RandomFloat(B.CFG.driftDurMin,B.CFG.driftDurMax)
   m.driftLastAt=X.now()
   if not m.driftActive then
    m.driftActive=true
    local token=(m.driftToken or 0)+1
    m.driftToken=token
    X.timer(h,B.CFG.driftStepInterval,function()
     if m.driftToken~=token or not m.on or m.on[3]~=1 or m.shellState or not canStaggerDrift(h) or not h:IsMoving() then clearDrift(m) return end
     local now=X.now()
     if not m.driftUntil or now>=m.driftUntil or not m.driftDir then clearDrift(m) return end
     local dt=math.max(0.01,math.min(0.15,now-(m.driftLastAt or now)))
     m.driftLastAt=now
     local cur=h:GetAbsOrigin()
     local lim=(ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or nil
     if lim and (math.abs(cur.x)>lim or math.abs(cur.y)>lim) then clearDrift(m) return end
     local nextPos=cur+m.driftDir*(B.CFG.driftStepSpeed*dt)
     if ArenaCfg and ArenaCfg.clampPointToCourt then
      nextPos=ArenaCfg.clampPointToCourt(Vector(0,0,0),nextPos)
     end
     local safePos=X.safe(h,cur,nextPos)
     if GridNav and (not GridNav:IsTraversable(safePos) or GridNav:IsBlocked(safePos)) then clearDrift(m) return end
     h:SetAbsOrigin(safePos)
     if now<m.driftUntil then return B.CFG.driftStepInterval end
     clearDrift(m)
    end,function()
     if m.driftToken==token then clearDrift(m) end
    end)
   end
  end
 end
end
local tipsy=R.mod("tipsy",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
function tipsy:GetModifierMoveSpeedBonus_Percentage() return C.variance*math.sin(self:GetElapsedTime()*4) end
function B.start(m,e,h,on)
 if on[3]~=1 or m.double then return end
 m.mistake=nil
 m.roll=RandomInt(1,7)
 if not RollPercentage(10) then return end
 local pool={}
 R.allies(h,h:GetAbsOrigin(),h:Script_GetAttackRange(),function(v) if v~=h then pool[#pool+1]=v end end)
 if #pool>0 then m.mistake=pool[RandomInt(1,#pool)] end
end
-- R7 §17.3.16: Distinct hit sounds for all 7 Drunken Brawler attack rolls (no cacophony)
local BREW_SOUNDS={
 [1]="Hero_Hoodwink.AcornShot.Target", -- weak hit
 [2]="Hero_Brewmaster.Attack", -- normal
 [3]="Hero_Brewmaster.Brawler.Crit", -- lucky crit
 [4]="Hero_MonkeyKing.Strike.Impact", -- wide cleave
 [5]="Hero_Slardar.Bash", -- stun
 [6]="Hero_Spirit_Breaker.GreaterBash", -- knockback
 [7]="Hero_Brewmaster.Attack", -- double hit
}
function B.land(m,e,h,on)
 if on[3]~=1 or e.attacker~=h or not e.target or m.double then return end
 local u=e.target local a=h:FindAbilityByName("brewmaster_drunken_brawler")
 local n=e.damage or 0
 if BREW_SOUNDS[m.roll] and X.live(u) then u:EmitSound(BREW_SOUNDS[m.roll]) end
 if X.live(m.mistake) then
  u=m.mistake n=h:GetAverageTrueAttackDamage(u)*({.5,1,1.5,2,1.1,1.2,.75})[m.roll]*(1+sfStat(h,"brewmaster_11")/100)
  X.hurt(h,a,u,n,true)
 end
 m.mistake=nil
 if m.roll==4 and X.valid(u) then
  for _,v in ipairs(X.all(h,u:GetAbsOrigin(),C.splash)) do if v~=u and v.winterFoe then X.hurt(h,a,v,n,true) end end
 elseif m.roll==5 and X.live(u) then
  if not BossImmunity.isBoss(u) then u:AddNewModifier(h,a,"modifier_stunned",{duration=.8}) end
 elseif m.roll==6 and not BossImmunity.isBoss(u) and X.live(u) then
  local p=h:GetAbsOrigin()
  u:AddNewModifier(h,a,"modifier_knockback",{duration=.3,knockback_duration=.3,knockback_distance=240,knockback_height=60,center_x=p.x,center_y=p.y,center_z=p.z})
 elseif m.roll==7 and X.live(u) then
  m.double=true
  pcall(function()
   if u.winterFoe then h:PerformAttack(u,true,true,true,false,false,false,true) else X.hurt(h,a,u,n,true) end
  end)
  m.double=nil
 end
end
-- R7 §17.3.17 Io (Confirmed Dec 24, 18:53 MSK):
-- Gift 1: Q Controllable Multi-Tether (up to 3 allies, toggle per ally, 150% split transfer)
-- Gift 2: W Big Orbital Spirit (cancelled growth removed)
-- Gift 3: Innate Equilibrium "Эмпатия" (70/30 damage split: enemy/friendly/genuine self-damage, never HP costs; R8 individual buff/debuff durations)
-- Gift 4: R Relocate Portal Pair (A <-> B with shared winter/spatial.lua Tether length & exit lockout)
local io=R.mod("charge",{MODIFIER_EVENT_ON_HEALTH_GAINED,MODIFIER_EVENT_ON_MANA_GAINED,MODIFIER_EVENT_ON_TAKEDAMAGE,MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
function io:GetTexture() return "wisp_tether" end
local giving=false
local function canReceiveEmpathy(u)
 if not X.live(u) or u.wcGone then return false end
 if u.IsInvulnerable and u:IsInvulnerable() then return false end
 if u.IsOutOfGame and u:IsOutOfGame() then return false end
 return true
end
local function hasDamageFlag(flags,flag)
 if not flags or not flag or flag<=0 or flags<=0 then return false end
 if bit and bit.band then return bit.band(flags,flag)~=0 end
 return (math.floor(flags/flag)%2)==1
end
local function borFlags(...)
 local args={...}
 local res=0
 if bit and bit.bor then
  for i=1,#args do res=bit.bor(res,tonumber(args[i]) or 0) end
  return res
 end
 local seen={}
 for i=1,#args do
  local v=math.floor(tonumber(args[i]) or 0)
  local p=1
  while v>0 do
   if v%2==1 and not seen[p] then
    seen[p]=true
    res=res+p
   end
   v=math.floor(v/2)
   p=p*2
  end
 end
 return res
end
local function resolveInflictorName(inflictor)
 if type(inflictor)=="string" then return inflictor end
 if X.valid(inflictor) then
  if inflictor.GetAbilityName then return inflictor:GetAbilityName() end
  if inflictor.GetName then return inflictor:GetName() end
 end
 return nil
end
-- Package 6 §6: Empathy splits enemy, friendly (same-team attacker~=victim), and genuine self-damage,
-- NEVER direct HP-as-ability-resource costs (Batrider wc_fire, Brewmaster staggerTick, self HPLOSS, wcHpCostDepth) or REFLECTION.
-- UNVERIFIED_ENGINE: live Valve HPLOSS flag usage on Armlet/Soul Ring vs Rot/Blast Off pending L3 check.
local function isExcludedEmpathyDamage(victim,attacker,inflictor,dmgFlags)
 if not X.valid(attacker) then return true end
 local reflFlag=rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION") or 0
 if hasDamageFlag(dmgFlags,reflFlag) then return true end
 if victim and (tonumber(victim.wcHpCostDepth) or 0)>0 then return true end
 local vGifts=victim and victim.FindModifierByName and victim:FindModifierByName("modifier_winter_gifts")
 if vGifts and vGifts.staggerTick then return true end
 if attacker==victim then
  local hpLossFlag=rawget(_G,"DOTA_DAMAGE_FLAG_HPLOSS") or 0
  if hasDamageFlag(dmgFlags,hpLossFlag) then return true end
  local abName=resolveInflictorName(inflictor)
  if abName=="wc_fire" or abName=="batrider_firefly" then return true end
 end
 return false
end
local function getActiveLinks(m,h)
 local list,set={},{}
 if not m or not X.valid(h) then return list,set end
 if m.on and m.on[1]==1 then
  for v in pairs(m.links or {}) do
   if X.live(v) and not v.wcGone then
    set[v]=true
    list[#list+1]=v
   end
  end
  return list,set
 end
 -- Standalone G3 (on[3]==1, on[1]==0): track native wisp_tether target
 local hasNative=h.HasModifier and h:HasModifier("modifier_wisp_tether")
 local nt=m.nativeTetherTarget
 if nt and X.live(nt) and not nt.wcGone and nt~=h then
  local ntHasHaste=nt.HasModifier and nt:HasModifier("modifier_wisp_tether_haste")
  local withinGrace=(X.now()-(m.nativeTetherCastAt or -10))<=1.0
  if hasNative or ntHasHaste or withinGrace then
   set[nt]=true
   list[#list+1]=nt
   return list,set
  else
   m.nativeTetherTarget=nil
  end
 end
 if X.valid(h) then
  R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(ally)
   if ally~=h and X.live(ally) and not ally.wcGone and ally.HasModifier and ally:HasModifier("modifier_wisp_tether_haste") then
    local hm=ally.FindModifierByName and ally:FindModifierByName("modifier_wisp_tether_haste")
    local caster=hm and hm.GetCaster and hm:GetCaster()
    if (caster and caster==h) or (not caster and hasNative) then
     if not set[ally] then set[ally]=true list[#list+1]=ally end
    end
   end
  end)
 end
 return list,set
end
local overchargeAs=R.mod("overcharge_as",{MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT})
function overchargeAs:IsHidden() return true end
function overchargeAs:GetTexture() return "wisp_overcharge" end
function overchargeAs:GetModifierAttackSpeedBonus_Constant() return self:GetStackCount() end
local overchargeAmp=R.mod("overcharge_amp",{MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE})
function overchargeAmp:IsHidden() return true end
function overchargeAmp:GetTexture() return "wisp_overcharge" end
function overchargeAmp:GetModifierSpellAmplify_Percentage() return self:GetStackCount() end
local function clearOverchargeBonus(u)
 if X.valid(u) and u.RemoveModifierByName then
  u:RemoveModifierByName("modifier_wc_overcharge_as")
  u:RemoveModifierByName("modifier_wc_overcharge_amp")
 end
end
local function syncOverchargeBonuses(m)
 if not m or not m.overchargeBuffed then return end
 for u in pairs(m.overchargeBuffed) do
  if not X.live(u) or u.wcGone or not u.HasModifier or not u:HasModifier("modifier_wisp_overcharge") then
   clearOverchargeBonus(u)
   m.overchargeBuffed[u]=nil
  end
 end
 if next(m.overchargeBuffed)==nil then m.overchargeBuffed=nil end
end
local function stopTetherSoundIfEmpty(m,h)
 if m and m.links and next(m.links)~=nil then return end
 if X.valid(h) and h.StopSound then h:StopSound("Hero_Wisp.Tether") end
end
local function computeTetherMovespeed(m,h)
 if not m or not m.on or m.on[1]~=1 or not X.valid(h) then return 0 end
 local cnt=0
 for v in pairs(m.links or {}) do if X.live(v) and not v.wcGone then cnt=cnt+1 end end
 if cnt<=0 then return 0 end
 local tether=h.FindAbilityByName and h:FindAbilityByName("wisp_tether")
 local ms=(tether and tether:GetSpecialValueFor("movespeed") or 0)
 return ms>0 and ms or 0
end
local function syncChargeMovespeed(m,h)
 if not X.valid(h) or not h.FindModifierByName then return 0 end
 local ms=computeTetherMovespeed(m,h)
 local b=h:FindModifierByName("modifier_wc_charge")
 if b and b.SetStackCount then
  local st=math.max(0,math.floor(ms+0.5))
  if not b.GetStackCount or b:GetStackCount()~=st then b:SetStackCount(st) end
 end
 return ms
end
local function unlink(m,u)
 if m.links and m.links[u] then X.cut(m.links[u]) m.links[u]=nil end
 if m.linksExit and m.linksExit[u] then X.cut(m.linksExit[u]) m.linksExit[u]=nil end
 syncChargeMovespeed(m,m.h)
 stopTetherSoundIfEmpty(m,m.h)
end
local function clearAllLinks(m)
 if not m then return end
 local keys={}
 for u in pairs(m.links or {}) do keys[#keys+1]=u end
 for _,u in ipairs(keys) do unlink(m,u) end
 local exitKeys={}
 for u in pairs(m.linksExit or {}) do exitKeys[#exitKeys+1]=u end
 for _,u in ipairs(exitKeys) do X.cut(m.linksExit[u]) m.linksExit[u]=nil end
 stopTetherSoundIfEmpty(m,m.h)
end
local PORTAL_REFRESH_INTERVAL=2.8
local function clearPortalFx(m)
 if m.portalFxA then X.cut(m.portalFxA) m.portalFxA=nil end
 if m.portalFxB then X.cut(m.portalFxB) m.portalFxB=nil end
 m.portalFxANextRefresh=nil
 m.portalFxBNextRefresh=nil
end
local function transfer(b,e,hp)
 if not IsServer() or giving or e.unit~=b:GetParent() or not b.m or not b.m.on or b.m.on[1]~=1 then return end
 local links=b.m.links or {}
 local n=0 for v in pairs(links) do if X.live(v) and not v.wcGone then n=n+1 end end
 if n==0 then return end
 local share=IoR7.transferSharePerAlly(n)*(1+sfStat(e.unit,"wisp_1")/100)
 local amount=(e.gain or 0)*share
 if amount<=0 then return end
 giving=true
 local ok,msg=pcall(function()
  for v in pairs(links) do if X.live(v) and not v.wcGone then
   if hp then v:Heal(amount,b:GetAbility()) else v:GiveMana(amount) end
   X.log("TRANSFER",e.unit,v,hp,amount,share)
  end end
 end)
 giving=false
 if not ok then print("[WC] "..tostring(msg)) end
end
local function applyEmpathyRedirects(m,h,attacker,inflictor,redirects,dmgType)
 if #redirects==0 then return end
 if not X.valid(attacker) then return end
 local prevGlobal=IoR7.empathyGuard
 local prevMod=m.empathyGuard
 local prevGDepth=IoR7.empathyDepth or 0
 local prevMDepth=m.empathyDepth or 0
 IoR7.empathyGuard=true
 m.empathyGuard=true
 IoR7.empathyDepth=prevGDepth+1
 m.empathyDepth=prevMDepth+1
 local resolvedType=dmgType
 if resolvedType==nil then resolvedType=DAMAGE_TYPE_MAGICAL end
 -- Preserve incoming damage type so armor/magic resistance apply fairly; block multipliers, spell lifesteal, and reflection recursion.
 -- UNVERIFIED_ENGINE: confirm live Source 2 SetDamageFilter pre/post-mitigation damage & NO_DAMAGE_MULTIPLIERS interaction in L3.
 local flags=borFlags(
  rawget(_G,"DOTA_DAMAGE_FLAG_NO_DAMAGE_MULTIPLIERS"),
  rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL"),
  rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION"),
  rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION")
 )
 for _,r in ipairs(redirects) do
  if r.damage>0 and canReceiveEmpathy(r.target) then
   local ok,err=pcall(ApplyDamage,{victim=r.target,attacker=attacker,ability=X.valid(inflictor) and inflictor or nil,damage=r.damage,damage_type=resolvedType,damage_flags=flags})
   if not ok then print("[WC] empathy redirect error: "..tostring(err)) end
  end
 end
 IoR7.empathyGuard=prevGlobal
 m.empathyGuard=prevMod
 IoR7.empathyDepth=prevGDepth
 m.empathyDepth=prevMDepth
end
local function filterEligibleEmpathyAllies(allyList,primaryUnit)
 local eligible={}
 for _,ally in ipairs(allyList) do
  if ally==primaryUnit or canReceiveEmpathy(ally) then
   eligible[#eligible+1]=ally
  end
 end
 return eligible
end
local function buildEmpathyRedirects(h,victim,isIo,split,allyList)
 local redirects={}
 if not isIo and (split.io or 0)>0 and canReceiveEmpathy(h) then
  redirects[#redirects+1]={target=h,damage=split.io}
 end
 for _,ally in ipairs(allyList) do
  local share=split.allies[ally] or 0
  if ally~=victim and share>0 and canReceiveEmpathy(ally) then
   redirects[#redirects+1]={target=ally,damage=share}
  end
 end
 return redirects
end
local function syncChargeModifier(m,h,on)
 if not X.valid(h) then return end
 if (on[1]==1 or on[3]==1) and X.live(h) then
  local tether=h:FindAbilityByName("wisp_tether")
  local b=h:FindModifierByName("modifier_wc_charge") or R.buff(h,h,"charge",-1,tether)
  if b then b.m=m end
  syncChargeMovespeed(m,h)
 else
  h:RemoveModifierByName("modifier_wc_charge")
 end
end
function io:OnHealthGained(e) transfer(self,e,true) end
function io:OnManaGained(e) transfer(self,e,false) end
function io:GetModifierMoveSpeedBonus_Percentage()
 -- Synced to Client VM via SetStackCount (zero-require safe).
 -- UNVERIFIED_L3: modifier_wc_charge is defined in server-loaded support.lua rather than a standalone LinkLuaModifier file.
 if not IsServer() or not self.m then
  return (self.GetStackCount and self:GetStackCount()) or 0
 end
 return computeTetherMovespeed(self.m,self:GetParent())
end
function io:GetModifierIncomingDamage_Percentage(e)
 if not IsServer() or not e or not self.m or not self.m.on or self.m.on[3]~=1 then return 0 end
 local m=self.m
 if IoR7.damageFilterInstalled or m.empathyFilterWired or IoR7.empathyGuard or m.empathyGuard or (IoR7.empathyDepth or 0)>0 or (m.empathyDepth or 0)>0 then return 0 end
 local h=self:GetParent()
 if not X.live(h) or (e.target and e.target~=h) then return 0 end
 local dmgFlags=tonumber(e.damage_flags or e.damage_flags_const) or 0
 if isExcludedEmpathyDamage(h,e.attacker,e.inflictor or e.ability,dmgFlags) then return 0 end
 local raw=tonumber(e.damage) or 0
 if raw<=1 then return 0 end
 local allyList=getActiveLinks(m,h)
 if #allyList==0 then return 0 end
 local split=IoR7.computeEmpathySplit(raw,true,nil,allyList)
 local origKeep=split.io or raw
 local redPct=((origKeep/raw)-1)*100
 if redPct>=0 then return 0 end
 m.empathyPreReduced={at=X.now(),attacker=e.attacker,inflictor=e.inflictor or e.ability,damageType=e.damagetype_const or e.damage_type,split=split,allyList=allyList}
 return redPct
end
function io:OnTakeDamage(e)
 if not IsServer() or not self.m or not self.m.on or self.m.on[3]~=1 then return end
 local m=self.m
 if IoR7.damageFilterInstalled or m.empathyFilterWired or IoR7.empathyGuard or m.empathyGuard or (IoR7.empathyDepth or 0)>0 or (m.empathyDepth or 0)>0 then return end
 local h=self:GetParent()
 if not X.live(h) or (e.damage or 0)<=1 then return end
 local dmgFlags=tonumber(e.damage_flags or e.damage_flags_const) or 0
 if isExcludedEmpathyDamage(e.unit,e.attacker,e.inflictor or e.ability,dmgFlags) then return end
 local dmgType=e.damage_type
 if dmgType==nil then dmgType=e.damagetype_const end
 local pre=m.empathyPreReduced
 if pre and e.unit==h and (X.now()-pre.at)<=0.1 and (not pre.attacker or not e.attacker or pre.attacker==e.attacker) then
  m.empathyPreReduced=nil
  local redirects=buildEmpathyRedirects(h,h,true,pre.split,pre.allyList)
  local resolvedType=dmgType
  if resolvedType==nil then resolvedType=pre.damageType end
  applyEmpathyRedirects(m,h,e.attacker or pre.attacker,e.inflictor or e.ability or pre.inflictor,redirects,resolvedType)
  return
 end
 if pre and (X.now()-pre.at)>0.1 then m.empathyPreReduced=nil end
 local allyList,linkSet=getActiveLinks(m,h)
 if #allyList==0 then return end
 local isIo=(e.unit==h)
 local isLinkedAlly=(not isIo and linkSet[e.unit]==true)
 if not isIo and not isLinkedAlly then return end
 local split=IoR7.computeEmpathySplit(e.damage,isIo,isLinkedAlly and e.unit or nil,allyList)
 local origKeep=isIo and split.io or (split.allies[e.unit] or e.damage)
 local refund=math.max(0,e.damage-origKeep)
 local redirects=buildEmpathyRedirects(h,e.unit,isIo,split,allyList)
 if refund>0 and X.live(e.unit) then
  e.unit:SetHealth(math.min(e.unit:GetMaxHealth(),e.unit:GetHealth()+refund))
 end
 applyEmpathyRedirects(m,h,e.attacker,e.inflictor or e.ability,redirects,dmgType)
end
-- Pre-damage Empathy interception for SetDamageFilter (R7 §17.3.17, Package 6 §6).
-- Splits incoming enemy damage, friendly damage (same-team attacker~=victim), and genuine self-damage.
-- Never splits HP-as-ability-resource costs (Batrider wc_fire, Brewmaster staggerTick, self HPLOSS, wcHpCostDepth), REFLECTION, or re-entrant Empathy splits.
-- Accepts either a Dota 2 SetDamageFilter table (entindex_*_const, damage, damage_flags) or a direct unit table (victim, attacker, inflictor/ability, damage, damage_flags).
-- Mutates e.damage = primaryDamage BEFORE HP hits 0 and redirects remaining network share under recursion guard.
function I.filterDamage(m,e)
 local raw=tonumber(e and e.damage) or 0
 local pass={primaryDamage=raw,originalDamage=raw,redirects={},applied=false}
 if not m or not e then return pass end
 m.empathyFilterWired=true
 if IoR7.empathyGuard or m.empathyGuard or (IoR7.empathyDepth or 0)>0 or (m.empathyDepth or 0)>0 or not m.on or m.on[3]~=1 or raw<=0 then return pass end
 local h=m.h
 local victim=e.victim or (e.entindex_victim_const and e.entindex_victim_const>0 and EntIndexToHScript(e.entindex_victim_const))
 local attacker=e.attacker or (e.entindex_attacker_const and e.entindex_attacker_const>0 and EntIndexToHScript(e.entindex_attacker_const))
 local inflictor=e.inflictor or e.ability or (e.entindex_inflictor_const and e.entindex_inflictor_const>0 and EntIndexToHScript(e.entindex_inflictor_const))
 local dmgFlags=tonumber(e.damage_flags or e.damage_flags_const) or 0
 if not X.live(h) or not X.live(victim) or not canReceiveEmpathy(victim) then return pass end
 if victim:GetTeamNumber()~=h:GetTeamNumber() or (victim.IsRealHero and not victim:IsRealHero()) then return pass end
 if isExcludedEmpathyDamage(victim,attacker,inflictor,dmgFlags) then return pass end
 local allyList,linkSet=getActiveLinks(m,h)
 if #allyList==0 then return pass end
 local isIo=(victim==h)
 local isLinkedAlly=(not isIo and linkSet[victim]==true)
 if not isIo and not isLinkedAlly then return pass end
 -- Opus 1b-Io M3: filter deliverable recipients before splitting so invulnerable/out-of-game allies never create free damage reduction!
 local eligibleAllies=filterEligibleEmpathyAllies(allyList,victim)
 local ioCanReceive=isIo or canReceiveEmpathy(h)
 if isIo and #eligibleAllies==0 then return pass end
 if not isIo and not ioCanReceive and #eligibleAllies<=1 then return pass end
 local split=IoR7.computeEmpathySplit(raw,isIo,isLinkedAlly and victim or nil,eligibleAllies)
 local primaryDamage=isIo and split.io or (split.allies[victim] or raw)
 if not isIo and not ioCanReceive and (split.io or 0)>0 then
  primaryDamage=primaryDamage+split.io
  split.io=0
 end
 local dmgType=e.damagetype_const
 if dmgType==nil then dmgType=e.damage_type end
 if dmgType==nil then dmgType=DAMAGE_TYPE_MAGICAL end
 local redirects=buildEmpathyRedirects(h,victim,isIo,split,eligibleAllies)
 e.damage=primaryDamage
 applyEmpathyRedirects(m,h,attacker,inflictor,redirects,dmgType)
 return {primaryDamage=primaryDamage,originalDamage=raw,redirects=redirects,damageType=dmgType,applied=true}
end
-- Empathy modifier duration split helper for SetModifierGainedFilter (Package 6 §6 reversal).
-- R8: share duration only. Require a confirmed primary recipient for ally buffs.
-- Returns allow (bool), plan ({ primaryDuration, originalDuration, copies, applied } | nil).
function I.filterModifierGained(m,filterTable)
 if not m or not filterTable or IoR7.empathyModGuard or m.empathyModGuard or not m.on or m.on[3]~=1 then return true end
 local dur=tonumber(filterTable.duration) or -1
 local modName=filterTable.name_const or filterTable.name
 local h=m.h
 local parent=filterTable.parent or (filterTable.entindex_parent_const and filterTable.entindex_parent_const>0 and EntIndexToHScript(filterTable.entindex_parent_const))
 local caster=filterTable.caster or (filterTable.entindex_caster_const and filterTable.entindex_caster_const>0 and EntIndexToHScript(filterTable.entindex_caster_const)) or parent
 local ability=filterTable.ability or (filterTable.entindex_ability_const and filterTable.entindex_ability_const>0 and EntIndexToHScript(filterTable.entindex_ability_const))
 if not X.live(h) or not X.live(parent) then return true end
 if parent:GetTeamNumber()~=h:GetTeamNumber() or (parent.IsRealHero and not parent:IsRealHero()) then return true end
 if not X.valid(caster) then return true end
 local sameTeam=(caster.GetTeamNumber and parent.GetTeamNumber and caster:GetTeamNumber()==parent:GetTeamNumber()) or false
 local isDebuffVal=filterTable.isDebuff
 if isDebuffVal==nil then isDebuffVal=filterTable.is_debuff end
 local clsOpts={
  isAura=filterTable.isAura or filterTable.is_aura,
  isAoeSecondary=filterTable.isAoeSecondary or filterTable.is_aoe_secondary,
  isBuff=filterTable.isBuff or filterTable.is_buff,
  isDebuff=isDebuffVal,
  isSelf=(caster==parent),
  sameTeam=sameTeam,
 }
 if X.valid(ability) and ability.GetBehaviorInt and bit then
  local beh=ability:GetBehaviorInt()
  if type(beh)=="number" then
   local alwaysBlockMask=bit.bor(DOTA_ABILITY_BEHAVIOR_AURA or 0,DOTA_ABILITY_BEHAVIOR_PASSIVE or 0,DOTA_ABILITY_BEHAVIOR_TOGGLE or 0)
   if alwaysBlockMask>0 and bit.band(beh,alwaysBlockMask)~=0 then return true end
   local unitMask=(DOTA_ABILITY_BEHAVIOR_UNIT_TARGET or 0)
   local aoeMask=(DOTA_ABILITY_BEHAVIOR_AOE or 0)
   local nonUnitMask=bit.bor(DOTA_ABILITY_BEHAVIOR_NO_TARGET or 0,DOTA_ABILITY_BEHAVIOR_POINT or 0)
   local hasUnitTarget=(unitMask>0 and bit.band(beh,unitMask)~=0)
   local hasAoe=(aoeMask>0 and bit.band(beh,aoeMask)~=0)
   if hasUnitTarget then
    if sameTeam and ability.GetCursorTarget then
     clsOpts.primary=ability:GetCursorTarget()==parent
    end
    -- KB §17.3.17: Hybrid UNIT_TARGET+AOE spells (e.g. sven_storm_bolt) split ONLY on primary cursor target.
    -- UNVERIFIED_ENGINE: confirm GetCursorTarget() on in-flight UNIT_TARGET+AOE projectiles in L3.
    if hasAoe then
     local cursorTarget=(ability.GetCursorTarget and ability:GetCursorTarget()) or nil
     if not cursorTarget or parent~=cursorTarget then return true end
    end
   else
    if hasAoe then return true end
    if nonUnitMask>0 and bit.band(beh,nonUnitMask)~=0 then return true end
   end
  end
 end
 if not IoR7.classifyModifier(modName,dur,clsOpts) then return true end
 local allyList,linkSet=getActiveLinks(m,h)
 if #allyList==0 then return true end
 local isIo=(parent==h)
 local isLinkedAlly=(not isIo and linkSet[parent]==true)
 if not isIo and not isLinkedAlly then return true end
 -- Opus 1b-Io M2: same-frame AoE deduplication when ability==nil (placed AFTER isIo/isLinkedAlly so unrelated units never burn the dedup slot!)
 if not X.valid(ability) then
  local nowT=X.now()
  local cKey=(caster.entindex and caster:entindex()) or tostring(caster)
  local fKey=tostring(cKey)..":"..tostring(modName)..":"..tostring(math.floor(nowT*20+0.5))
  m._empathyModFrame=m._empathyModFrame or {}
  if m._empathyModFrame[fKey] then return true end
  for k,ts in pairs(m._empathyModFrame) do if (nowT-ts)>0.5 then m._empathyModFrame[k]=nil end end
  m._empathyModFrame[fKey]=nowT
 end
 local eligibleAllies=filterEligibleEmpathyAllies(allyList,parent)
 local ioCanReceive=isIo or canReceiveEmpathy(h)
 if isIo and #eligibleAllies==0 then return true end
 if not isIo and not ioCanReceive and #eligibleAllies<=1 then return true end
 local split=IoR7.computeEmpathySplit(dur,isIo,isLinkedAlly and parent or nil,eligibleAllies)
 local primaryDur=isIo and split.io or (split.allies[parent] or dur)
 if not isIo and not ioCanReceive and (split.io or 0)>0 then
  primaryDur=primaryDur+split.io
  split.io=0
 end
 filterTable.duration=primaryDur
 local copies={}
 if not isIo and (split.io or 0)>0 and ioCanReceive then
  copies[#copies+1]={target=h,duration=split.io}
 end
 for _,ally in ipairs(eligibleAllies) do
  local share=split.allies[ally] or 0
  if ally~=parent and share>0 and canReceiveEmpathy(ally) then
   copies[#copies+1]={target=ally,duration=share}
  end
 end
 if #copies>0 then
  local prevGlobal=IoR7.empathyModGuard
  local prevMod=m.empathyModGuard
  IoR7.empathyModGuard=true
  m.empathyModGuard=true
  for _,c in ipairs(copies) do
   local ok,err=pcall(function()
    local existing=c.target.FindModifierByName and c.target:FindModifierByName(modName)
    if existing then
     local rem=(existing.GetRemainingTime and existing:GetRemainingTime()) or -1
     -- Opus m6: never overwrite permanent modifiers (rem < 0) or longer existing debuffs!
     if rem<0 or rem>=c.duration then return end
    end
    c.target:AddNewModifier(caster,X.valid(ability) and ability or nil,modName,{duration=c.duration})
   end)
   if not ok then print("[WC] empathy modifier split error: "..tostring(err)) end
  end
  IoR7.empathyModGuard=prevGlobal
  m.empathyModGuard=prevMod
 end
 return true,{primaryDuration=primaryDur,originalDuration=dur,copies=copies,applied=true}
end
local spirit=R.mod("bigspirit",{MODIFIER_PROPERTY_MODEL_SCALE},{[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true})
function spirit:GetModifierModelScale() return 55 end
-- R7 §17.3.17 Q Tether: controllable multi-links (cast on ally toggles link on/off, max 3 allies)
local linkAbility=R.skill("link","wisp_tether",function(m,a,o,h,u)
 if not X.live(u) or u==h or u:GetTeamNumber()~=h:GetTeamNumber() then return end
 m.links=m.links or {} m.linksExit=m.linksExit or {}
 if m.links[u] then
  unlink(m,u)
  X.log("TETHER_BREAK",h,u)
  return
 end
 local cnt=0 for v in pairs(m.links) do if X.live(v) and not v.wcGone then cnt=cnt+1 else unlink(m,v) end end
 if cnt>=IoR7.CFG.maxLinks then return end
 local hp=h:GetAbsOrigin() local up=u:GetAbsOrigin()
 m.links[u]=R.line("link",hp+Vector(0,0,85),up+Vector(0,0,85))
 syncChargeModifier(m,h,m.on)
 -- Hero_Wisp.Tether is looping (soundevents_index.json is_loop_hint=true); start once on 0->1 and stop on 1->0 / cleanup.
 h:EmitSound(cnt==0 and "Hero_Wisp.Tether" or "Hero_Wisp.Tether.Target")
 X.log("TETHER_ADD",h,u,cnt+1)
end,true)
function linkAbility:GetCooldown(i)
 local cd=(self and self.BaseClass and type(self.BaseClass.GetCooldown)=="function") and self.BaseClass.GetCooldown(self,i) or nil
 return (type(cd)=="number" and cd>0) and cd or 0.4
end
function linkAbility:GetManaCost(i)
 local mc=(self and self.BaseClass and type(self.BaseClass.GetManaCost)=="function") and self.BaseClass.GetManaCost(self,i) or nil
 return (type(mc)=="number" and mc>0) and mc or 15
end
function linkAbility:CastFilterResultTarget(u)
 local h=self and self.GetCaster and self:GetCaster() or nil
 if not X.valid(h) or not X.valid(u) or u==h then return UF_FAIL_CUSTOM end
 if u.GetTeamNumber and h.GetTeamNumber and u:GetTeamNumber()~=h:GetTeamNumber() then return UF_FAIL_CUSTOM end
 if (u.IsRealHero and not u:IsRealHero()) or (u.IsIllusion and u:IsIllusion()) then return UF_FAIL_CUSTOM end
 if IsServer() and h.FindModifierByName then
  local m=h:FindModifierByName("modifier_winter_gifts")
  if m and m.links and not m.links[u] then
   local cnt=0
   for v in pairs(m.links) do if X.live(v) and not v.wcGone then cnt=cnt+1 end end
   if cnt>=IoR7.CFG.maxLinks then return UF_FAIL_CUSTOM end
  end
 end
 return UF_SUCCESS
end
function linkAbility:GetCustomCastErrorTarget(u)
 local h=self and self.GetCaster and self:GetCaster() or nil
 if not X.valid(u) or (X.valid(h) and u==h) then return "Нельзя связать себя" end
 if X.valid(h) and u.GetTeamNumber and h.GetTeamNumber and u:GetTeamNumber()~=h:GetTeamNumber() then return "Цель должна быть союзником" end
 if (u.IsRealHero and not u:IsRealHero()) or (u.IsIllusion and u:IsIllusion()) then return "Только союзные герои" end
 return "Максимум 3 связи"
end
R.skill("inward","wisp_spirits_in",function(m) m.rad=-1 end,true)
R.skill("outward","wisp_spirits_out",function(m) m.rad=1 end,true)
local rotateAbility=R.skill("rotate","wisp_spirits",function(m,a,o,h,u)
 if u==h or m.rotating or not X.live(u) or u:GetTeamNumber()~=h:GetTeamNumber() then return end
 local life=R.val(o,"spirit_duration",15)
 local lock=R.buff(h,h,"bigspirit",life,a)
 local start=X.now() local ang=0 local r=300 local t=start local hits={}
 m.rotating=true m.rad=0
 local disabled={}
 for _,k in ipairs({"wc_move","wisp_relocate","wisp_overcharge"}) do
  local ab=h:FindAbilityByName(k)
  if ab and ab:IsActivated() then disabled[ab]=true ab:SetActivated(false) end
 end
 m.rotatingDisabled=disabled
 X.timer(h,0,function()
  if not X.live(h) or not X.live(u) or u.wcGone or not X.valid(lock) or m.on[2]==0 then return end
  local dt=X.now()-t t=X.now()
  ang=ang+dt*C.orbit r=math.max(130,math.min(700,r+dt*m.rad*220))
  local p=GetGroundPosition(u:GetAbsOrigin()+Vector(math.cos(ang),math.sin(ang),0)*r,h)
  h:SetAbsOrigin(p)
  R.foes(h,p,R.val(o,"hero_hit_radius",110)*1.35,function(v)
   if (hits[v] or -1)<t then
    hits[v]=t+C.collision X.pop("healJ",nil,nil,v)
    X.hurt(h,a,v,5*(R.val(o,"hero_damage",100)+sfStat(h,"wisp_4")))
   end
  end)
  return .025
 end,function()
  m.rotating=nil
  local restore=m.rotatingDisabled or disabled
  m.rotatingDisabled=nil
  for ab in pairs(restore) do if X.valid(ab) and not ab:IsHidden() then ab:SetActivated(true) end end
  X.release(h,lock)
 end)
end)
function rotateAbility:GetCooldown(i)
 local h=self and self.GetCaster and self:GetCaster() or nil
 local o=(not IsServer or IsServer()) and X.valid(h) and h.FindAbilityByName and h:FindAbilityByName("wisp_spirits") or nil
 local base
 if o and type(o.GetCooldown)=="function" then
  base=o:GetCooldown(i)
 elseif self and self.BaseClass and type(self.BaseClass.GetCooldown)=="function" then
  base=self.BaseClass.GetCooldown(self,i)
 end
 if type(base)~="number" or base<=0 then return 0 end
 return math.max(0.1,base+sfStat(h,"wisp_6"))
end
function rotateAbility:CastFilterResultTarget(u)
 local h=self and self.GetCaster and self:GetCaster() or nil
 if not X.valid(h) or not X.valid(u) or u==h then return UF_FAIL_CUSTOM end
 if u.GetTeamNumber and h.GetTeamNumber and u:GetTeamNumber()~=h:GetTeamNumber() then return UF_FAIL_CUSTOM end
 if (u.IsRealHero and not u:IsRealHero()) or (u.IsIllusion and u:IsIllusion()) then return UF_FAIL_CUSTOM end
 if IsServer() and h.FindModifierByName then
  local m=h:FindModifierByName("modifier_winter_gifts")
  if m and m.rotating then return UF_FAIL_CUSTOM end
 end
 return UF_SUCCESS
end
function rotateAbility:GetCustomCastErrorTarget(u)
 local h=self and self.GetCaster and self:GetCaster() or nil
 if not X.valid(u) or (X.valid(h) and u==h) then return "Нельзя выбрать себя" end
 if X.valid(h) and u.GetTeamNumber and h.GetTeamNumber and u:GetTeamNumber()~=h:GetTeamNumber() then return "Цель должна быть союзником" end
 if (u.IsRealHero and not u:IsRealHero()) or (u.IsIllusion and u:IsIllusion()) then return "Только союзные герои" end
 return "Уже в форме духа"
end
local function stepPortals(m,h,on)
 if not m or not X.valid(h) then return false end
 local now=X.now()
 local ownerKey=h:entindex()
 local pair=IoR7.activePortals[ownerKey]
 if not pair then m.portals=nil clearPortalFx(m) return false end
 if now>=pair.expiresAt or not on or on[4]==0 or not X.live(h) then
  IoR7.clearPortals(ownerKey)
  m.portals=nil
  clearPortalFx(m)
  return false
 end
 m.portals=pair
 -- Seamless periodic refresh of BOTH Portal A (blue entrance) and Portal B (endpoint) on the same 2.8s cadence
 -- (owner L4 report: blue entrance portal disappeared visually while staying functional).
 -- Destroy & release previous handle via X.cut (DestroyParticle(..., false) + ReleaseParticleIndex) before recreating.
 if pair.a and m.portalFxANextRefresh and now>=m.portalFxANextRefresh then
  local oldA=m.portalFxA
  m.portalFxA=nil
  if oldA then X.cut(oldA) end
  m.portalFxA=X.particle("portalA",Vector(pair.a.x,pair.a.y,pair.a.z),nil)
  m.portalFxANextRefresh=now+PORTAL_REFRESH_INTERVAL
 end
 if pair.b and m.portalFxBNextRefresh and now>=m.portalFxBNextRefresh then
  local oldB=m.portalFxB
  m.portalFxB=nil
  if oldB then X.cut(oldB) end
  m.portalFxB=X.particle("portalB",Vector(pair.b.x,pair.b.y,pair.b.z),nil)
  m.portalFxBNextRefresh=now+PORTAL_REFRESH_INTERVAL
 end
 if pair.active then
  R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(ally)
   if X.live(ally) and not (ally==h and m.rotating) and not (ally.IsOutOfGame and ally:IsOutOfGame()) and not (ally.IsInvulnerable and ally:IsInvulnerable()) and not ally.wcRiding then
    local ap=ally:GetAbsOrigin()
    local latched=ally:HasModifier("modifier_wc_greevil_drag")
     or (ally.IsCurrentlyHorizontalMotionControlled and ally:IsCurrentlyHorizontalMotionControlled())
     or (ally.IsCurrentlyVerticalMotionControlled and ally:IsCurrentlyVerticalMotionControlled())
    local tp,dest=IoR7.stepUnitPortalCheck(pair,ally:entindex(),{x=ap.x,y=ap.y,z=ap.z},latched)
    if tp and dest then
     local apGround=GetGroundPosition(Vector(ap.x,ap.y,ap.z),ally)
     local gp=GetGroundPosition(Vector(dest.x,dest.y,dest.z),ally)
     -- Do not inject radius into CP1 on wisp_relocate_teleport_ti7[_out].vpcf; CP0 only.
     X.pop("portalTp",apGround,nil)
     FindClearSpaceForUnit(ally,gp,true)
     X.pop("portalTpOut",gp,nil)
    end
   end
  end)
 end
 return true
end
local function ensurePortalThinker(m,h)
 if m.portalThinkActive then return end
 m.portalThinkActive=true
 local gen=(m.portalThinkGen or 0)+1
 m.portalThinkGen=gen
 X.timer(h,IoR7.CFG.portalTick,function()
  if m.portalThinkGen~=gen or not X.live(h) then return end
  if stepPortals(m,h,m.on) then return IoR7.CFG.portalTick end
 end,function()
  if m.portalThinkGen==gen then m.portalThinkActive=false end
 end)
end
local function findAutoPortalAPos(h,ioPos,targetPos)
 local minSep=IoR7.CFG.portalMinSeparation
 local dir=targetPos-ioPos
 dir.z=0
 local len=dir:Length2D()
 local fwd=(len>1e-3) and (dir*(1/len)) or ((h.GetForwardVector and h:GetForwardVector()) or Vector(1,0,0))
 fwd.z=0
 local flen=fwd:Length2D()
 fwd=(flen>1e-3) and (fwd*(1/flen)) or Vector(1,0,0)
 local baseAng=math.atan2(fwd.y,fwd.x)
 local radii={130,180,230}
 local degOffsets={0,45,-45,90,-90,135,-135,180}
 for _,r in ipairs(radii) do
  for _,deg in ipairs(degOffsets) do
   local ang=baseAng+math.rad(deg)
   local cand=GetGroundPosition(ioPos+Vector(math.cos(ang),math.sin(ang),0)*r,h)
   if GridNav:IsTraversable(cand) and not GridNav:IsBlocked(cand) then
    local dx,dy=(cand.x or 0)-(targetPos.x or 0),(cand.y or 0)-(targetPos.y or 0)
    if math.sqrt(dx*dx+dy*dy)>=minSep then return cand end
   end
  end
 end
 return nil
end
-- R7 §17.3.17 R Relocate: 1-cast Portal Pair (auto Portal A beside Io, target Portal B) with Arcana TI7 visuals!
local moveAbility=R.skill("move","wisp_relocate",function(m,a,o,h,u,p)
 p=GetGroundPosition(p,h)
 if not GridNav:IsTraversable(p) or GridNav:IsBlocked(p) then
  if a and a.EndCooldown then a:EndCooldown() end
  return
 end
 local ioPos=GetGroundPosition(h:GetAbsOrigin(),h)
 local aPos=findAutoPortalAPos(h,ioPos,p)
 if not aPos then
  if a and a.EndCooldown then a:EndCooldown() end
  return
 end
 local ownerKey=h:entindex()
 local pair,err=IoR7.placePortalPair(ownerKey,{x=aPos.x,y=aPos.y,z=aPos.z},{x=p.x,y=p.y,z=p.z},X.now(),ownerKey)
 if not pair then
  if a and a.EndCooldown then a:EndCooldown() end
  return
 end
 m.portals=pair
 clearPortalFx(m)
 -- Pass nil for r so CP1 is NOT polluted with 110 on wisp_relocate_marker_ti7[_endpoint].vpcf (CP0 only; UNVERIFIED_L3).
 if pair.a then
  m.portalFxA=X.particle("portalA",Vector(pair.a.x,pair.a.y,pair.a.z),nil)
  m.portalFxANextRefresh=X.now()+PORTAL_REFRESH_INTERVAL
 end
 if pair.b then
  m.portalFxB=X.particle("portalB",Vector(pair.b.x,pair.b.y,pair.b.z),nil)
  m.portalFxBNextRefresh=X.now()+PORTAL_REFRESH_INTERVAL
 end
 ensurePortalThinker(m,h)
 h:EmitSound("Hero_Wisp.Relocate")
 X.log("IO_PORTAL",h,nil,pair.gen,pair.active)
end,true)
function moveAbility:GetCooldown(i)
 return (IoR7 and IoR7.CFG and IoR7.CFG.portalCooldown) or 12
end
function moveAbility:CastFilterResultLocation(p)
 if not p then return UF_FAIL_CUSTOM end
 if IsServer() then
  if GridNav and (not GridNav:IsTraversable(p) or GridNav:IsBlocked(p)) then return UF_FAIL_CUSTOM end
  local h=self:GetCaster()
  if not X.valid(h) then return UF_FAIL_CUSTOM end
  local ioPos=h:GetAbsOrigin()
  local dx,dy=(p.x or 0)-(ioPos.x or 0),(p.y or 0)-(ioPos.y or 0)
  if math.sqrt(dx*dx+dy*dy)<IoR7.CFG.portalMinSeparation then return UF_FAIL_CUSTOM end
 end
 return UF_SUCCESS
end
function moveAbility:GetCustomCastErrorLocation()
 return "Точка недоступна или слишком близко к другому порталу"
end
function I.cast(m,e,h,on)
 if not m or not e or e.unit~=h or not e.ability or (e.ability.IsNull and e.ability:IsNull()) then return end
 local k=e.ability:GetAbilityName()
 if k=="wisp_tether" and (not on or on[1]==0) then
  local target=e.target or (e.ability.GetCursorTarget and e.ability:GetCursorTarget())
  if X.live(target) and target~=h and target:GetTeamNumber()==h:GetTeamNumber() then
   m.nativeTetherTarget=target
   m.nativeTetherCastAt=X.now()
  end
 elseif k=="wisp_tether_break" then
  m.nativeTetherTarget=nil
  m.nativeTetherCastAt=nil
 elseif k=="wisp_overcharge" then
  local asBonus=sfStat(h,"wisp_7")
  local ampBonus=sfStat(h,"wisp_8")
  local durBonus=sfStat(h,"wisp_9")
  local multi=on and on[1]==1
  if multi or asBonus>0 or ampBonus>0 or durBonus~=0 then
   local ab=e.ability
   local targets={h}
   for _,ally in ipairs(getActiveLinks(m,h)) do
    if ally~=h and ally:GetTeamNumber()==h:GetTeamNumber() then targets[#targets+1]=ally end
   end
   X.timer(h,0.01,function()
    if not X.live(h) or not X.valid(ab) then return end
    local srcAb=ab
    local source=h:FindModifierByName("modifier_wisp_overcharge")
    local baseDur=(source and source.GetRemainingTime and source:GetRemainingTime()) or R.val(ab,"duration",7)
    if baseDur<=0 then return end
    for _,u in ipairs(targets) do
     local eligible=X.live(u) and not u.wcGone and u:GetTeamNumber()==h:GetTeamNumber()
     local ocMod=eligible and u:FindModifierByName("modifier_wisp_overcharge")
     -- The custom links do not trigger Valve's native Tether propagation.
     -- Keep the actual Overcharge modifier, including across both portal legs.
     if eligible and u~=h and multi and X.valid(source) and m.links and m.links[u] and m.on[1]==1 then
      if not ocMod then
       ocMod=u:AddNewModifier(h,ab,"modifier_wisp_overcharge",{duration=baseDur})
      elseif ocMod:GetCaster()==h and ocMod.SetDuration then
       ocMod:SetDuration(baseDur,true)
      end
     end
     if ocMod and (not ocMod.GetCaster or ocMod:GetCaster()==h) then
      local rem=(ocMod.GetRemainingTime and tonumber(ocMod:GetRemainingTime())) or baseDur
      local finalDur=rem
      if durBonus~=0 and rem>0 then
       finalDur=math.max(0.1,rem+durBonus)
       if ocMod.SetDuration then ocMod:SetDuration(finalDur,true) end
      elseif finalDur<=0 then
       finalDur=math.max(0.1,baseDur+durBonus)
      end
      if asBonus>0 then
       local am=R.buff(h,u,"overcharge_as",finalDur,srcAb)
       if am then am:SetStackCount(math.max(0,math.floor(asBonus+0.5))) end
      end
      if ampBonus>0 then
       local pm=R.buff(h,u,"overcharge_amp",finalDur,srcAb)
       if pm then pm:SetStackCount(math.max(0,math.floor(ampBonus+0.5))) end
      end
      if asBonus>0 or ampBonus>0 then
       m.overchargeBuffed=m.overchargeBuffed or {}
       m.overchargeBuffed[u]=true
      end
     end
    end
   end)
  end
 elseif k=="wisp_relocate" and (not on or on[4]~=1) then
  adjustNativeCooldown(h,e.ability,"wisp_11")
 end
end
function I.cleanup(m)
 if not m then return end
 m.portalThinkGen=(m.portalThinkGen or 0)+1
 m.portalThinkActive=false
 local h=m.h
 local ownerKey=(X.valid(h) and h:entindex()) or (m.portals and m.portals.ownerKey)
 if ownerKey~=nil then IoR7.clearPortals(ownerKey) end
 m.portals=nil
 clearPortalFx(m)
 clearAllLinks(m)
 if X.valid(h) and h.StopSound then h:StopSound("Hero_Wisp.Tether") end
 if m.overchargeBuffed then
  for u in pairs(m.overchargeBuffed) do clearOverchargeBonus(u) end
  m.overchargeBuffed=nil
 end
 m.nativeTetherTarget=nil
 m.nativeTetherCastAt=nil
 m.empathyPreReduced=nil
 m.rotating=nil
 if m.rotatingDisabled then
  for ab in pairs(m.rotatingDisabled) do
   if X.valid(ab) and not ab:IsHidden() then ab:SetActivated(true) end
  end
  m.rotatingDisabled=nil
 end
 if X.valid(h) then
  clearOverchargeBonus(h)
  h:RemoveModifierByName("modifier_wc_charge")
  h:RemoveModifierByName("modifier_wc_bigspirit")
 end
end
function I.death(m,e,h,on)
 if e and e.unit==h then I.cleanup(m) end
end
function I.sync(m,e,h,on)
 -- E Overcharge remains standard (Gift 3 is Innate Equilibrium "Эмпатия"!)
 R.swap(m,"link",on[1]==1)
 R.swap(m,"rotate",on[2]==1)
 R.swap(m,"charge",false)
 R.swap(m,"move",on[4]==1)
 for _,k in ipairs({"inward","outward"}) do
  local a=R.swap(m,k,on[2]==1)
  if a and on[2]==1 then a:SetActivated(m.rotating==true) end
 end
 if on[1]==0 then clearAllLinks(m) end
 if on[4]==0 then
  m.portalThinkGen=(m.portalThinkGen or 0)+1
  m.portalThinkActive=false
  IoR7.clearPortals(h:entindex())
  m.portals=nil
  clearPortalFx(m)
 end
 syncOverchargeBonuses(m)
 syncChargeModifier(m,h,on)
end
function I.tick(m,e,h,on)
 require("winter.wardrobe").refreshIo(h)
 if not X.live(h) then I.cleanup(m) return end
 local now=X.now()
 local tether=h:FindAbilityByName("wisp_tether")
 local range=tether and R.val(tether,"radius",1000) or 1000
 m.links=m.links or {} m.linksExit=m.linksExit or {}
 if on[1]==0 then clearAllLinks(m) end
 if not m.portalThinkActive then stepPortals(m,h,on) end
 -- Portal-aware Tether length & dual-segment visuals (R7 §17.3.17: e.g. 300 + 400 = 700 stays linked!)
 local hp=h:GetAbsOrigin()
 for u,id in pairs(m.links) do
  local effDist,mode,pPair=IoR7.effectiveTetherDistance({x=hp.x,y=hp.y,z=hp.z},X.live(u) and u:GetAbsOrigin() or hp)
  if not X.live(u) or u.wcGone or on[1]==0 or u:GetTeamNumber()~=h:GetTeamNumber() or effDist>range then
   unlink(m,u)
  else
   local up=u:GetAbsOrigin()
   if mode=="direct" or not pPair then
    if m.linksExit[u] then X.cut(m.linksExit[u]) m.linksExit[u]=nil end
    ParticleManager:SetParticleControl(id,0,hp+Vector(0,0,85))
    ParticleManager:SetParticleControl(id,1,up+Vector(0,0,85))
   else
    local entP=(mode=="a_to_b") and pPair.a or pPair.b
    local extP=(mode=="a_to_b") and pPair.b or pPair.a
    ParticleManager:SetParticleControl(id,0,hp+Vector(0,0,85))
    ParticleManager:SetParticleControl(id,1,Vector(entP.x,entP.y,entP.z+85))
    if not m.linksExit[u] then m.linksExit[u]=R.line("link",Vector(extP.x,extP.y,extP.z+85),up+Vector(0,0,85)) end
    ParticleManager:SetParticleControl(m.linksExit[u],0,Vector(extP.x,extP.y,extP.z+85))
    ParticleManager:SetParticleControl(m.linksExit[u],1,up+Vector(0,0,85))
   end
  end
 end
 if h:HasShard() and on[1]==1 and tether and now>=(m.tetherTick or -1) then
  local period=R.val(tether,"tick_rate",.5)
  m.tetherTick=now+period
  local seen={}
  local segDmg=period*R.val(tether,"damage",120)
  local healPct=R.val(tether,"damage_to_heal",50)/100
  for ally in pairs(m.links) do
   if X.live(ally) then
    local up=ally:GetAbsOrigin()
    local _,mode,pPair=IoR7.effectiveTetherDistance({x=hp.x,y=hp.y,z=hp.z},{x=up.x,y=up.y,z=up.z})
    local segments={}
    if mode=="direct" or not pPair then
     segments[1]={hp,up}
    else
     local entP=(mode=="a_to_b") and pPair.a or pPair.b
     local extP=(mode=="a_to_b") and pPair.b or pPair.a
     segments[1]={hp,Vector(entP.x,entP.y,entP.z)}
     segments[2]={Vector(extP.x,extP.y,extP.z),up}
    end
    for _,seg in ipairs(segments) do
     for _,enemy in ipairs(FindUnitsInLine(h:GetTeamNumber(),seg[1],seg[2],nil,60,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_BASIC+DOTA_UNIT_TARGET_HERO,0)) do
      if enemy.winterFoe and not seen[enemy] then
       seen[enemy]=true
       local dealt=tonumber(ApplyDamage({victim=enemy,attacker=h,ability=tether,damage=segDmg,damage_type=DAMAGE_TYPE_MAGICAL})) or 0
       if dealt>0 then h:Heal(dealt*healPct,tether) end
      end
     end
    end
   end
  end
 end
 syncOverchargeBonuses(m)
 syncChargeModifier(m,h,on)
end
function I.status(m)
 local list=getActiveLinks(m,m.h)
 local cnt=#list
 local pct=(m.on and m.on[1]==1) and math.floor(IoR7.transferSharePerAlly(cnt)*(1+sfStat(m.h,"wisp_1")/100)*100+0.5) or 0
 return "Связи "..cnt.."/3 • Передача "..pct.."% • "..((m.on and m.on[3]==1) and "Эмпатия 70/30" or "Equilibrium")
end
local fire=R.mod("flightfire",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT,MODIFIER_PROPERTY_MOVESPEED_LIMIT})
function fire:GetModifierMoveSpeedBonus_Percentage() return self:GetStackCount()*C.haste*(1+sfStat(self:GetParent(),"batrider_12")/100) end
function fire:GetModifierSpellAmplify_Percentage() return self:GetStackCount()*C.amp*(1+sfStat(self:GetParent(),"batrider_12")/100) end
function fire:GetModifierIgnoreMovespeedLimit() return 1 end
function fire:GetModifierMoveSpeed_Limit() return 900 end
local function destroyPuddle(b)
 if not b or b.dead then return end
 b.dead=true
 -- Soft fadeout (DestroyParticle(..., false) via X.cut) for all tracked puddle & ignition FX.
 if b.poolFx then X.cut(b.poolFx) b.poolFx=nil end
 if b.poolColorFx then X.cut(b.poolColorFx) b.poolColorFx=nil end
 if b.smoke then X.cut(b.smoke) b.smoke=nil end
 if b.fx then X.cut(b.fx) b.fx=nil end
 if b.fxB then X.cut(b.fxB) b.fxB=nil end
 if b.flames then
  for i=#b.flames,1,-1 do
   X.cut(b.flames[i])
   b.flames[i]=nil
  end
 end
end
local function ensurePuddleFlames(m,b)
 if not b or b.dead or not b.fire then return end
 b.flames=b.flames or {}
 -- Fade out unignited smoke on ignition; keep 4 total concurrent FX per burning puddle (oilPool + oilFireB + 2 oilFire flames).
 if b.smoke then X.cut(b.smoke) b.smoke=nil end
 if not b.fxB then
  b.fxB=X.particle("oilFireB",b.p,b.r)
 end
 for i=1,2 do
  if not b.flames[i] then
   local ang=(i-1)*math.pi
   b.flames[i]=X.particle("oilFire",GetGroundPosition(b.p+Vector(math.cos(ang),math.sin(ang),0)*b.r*.45,m.h),b.r*.6)
  end
 end
end
local function isBossTarget(u)
 return BossImmunity.isBoss(u)
end
local function isLassoHardInterrupted(h)
 if not X.live(h) or h.wcGone then return true end
 if h.IsStunned and h:IsStunned() then return true end
 if h.IsHexed and h:IsHexed() then return true end
 if h.IsOutOfGame and h:IsOutOfGame() then return true end
 return false
end
local function attachLassoLeash(h,u)
 local path=(X.fx and X.fx.ropeBat) or "particles/units/heroes/hero_batrider/batrider_flaming_lasso.vpcf"
 local id=ParticleManager:CreateParticle(path,PATTACH_CUSTOMORIGIN or PATTACH_ABSORIGIN_FOLLOW or 0,h)
 if id==nil then return nil,false end
 local bound=false
 if ParticleManager.SetParticleControlEnt then
  -- UNVERIFIED_CP: batrider_flaming_lasso.vpcf CP0/CP1 attach_hitloc attachment names & CP2/60/61/62 color defaults pending L3 check (VPK vpk_paths.txt:82572)
  local attachType=PATTACH_POINT_FOLLOW or PATTACH_ABSORIGIN_FOLLOW or 1
  local ok0=pcall(ParticleManager.SetParticleControlEnt,ParticleManager,id,0,h,attachType,"attach_hitloc",h:GetAbsOrigin(),true)
  local ok1=pcall(ParticleManager.SetParticleControlEnt,ParticleManager,id,1,u,attachType,"attach_hitloc",u:GetAbsOrigin(),true)
  bound=ok0 and ok1
 end
 if not bound then
  ParticleManager:SetParticleControl(id,0,h:GetAbsOrigin()+Vector(0,0,100))
  ParticleManager:SetParticleControl(id,1,u:GetAbsOrigin()+Vector(0,0,80))
 end
 local okTr,tr=pcall(require,"winter.trace")
 if okTr and tr and tr.particleCreate then tr.particleCreate(id,"ropeBat",path,h,h:GetAbsOrigin(),nil) end
 return id,bound
end
local function isExternallyMotionControlled(u)
 if not X.valid(u) then return false end
 if u.HasModifier and (u:HasModifier("modifier_pudge_meat_hook") or u:HasModifier("modifier_wc_flight")) then return true end
 if u.IsCurrentlyHorizontalMotionControlled and u:IsCurrentlyHorizontalMotionControlled() then return true end
 if u.IsCurrentlyVerticalMotionControlled and u:IsCurrentlyVerticalMotionControlled() then return true end
 return false
end
local function canSettleClearSpace(u,interrupted)
 if interrupted or not X.live(u) or u.wcGone then return false end
 if isExternallyMotionControlled(u) then return false end
 return true
end
function F.restoreLassoSlot(h,rec)
 if not rec or not rec.swapActive then return false end
 rec.swapActive=false
 local targetH=h or rec.h
 if not X.valid(targetH) then return false end
 local lasso=rec.ability or (targetH.FindAbilityByName and targetH:FindAbilityByName("batrider_flaming_lasso"))
 local rel=rec.releaseAb or (targetH.FindAbilityByName and targetH:FindAbilityByName("wc_lasso_release"))
 if targetH.SwapAbilities then
  targetH:SwapAbilities("batrider_flaming_lasso","wc_lasso_release",true,false)
 end
 if lasso and lasso.SetHidden then lasso:SetHidden(false) end
 if lasso and lasso.SetActivated then lasso:SetActivated(true) end
 if rel and rel.SetHidden then rel:SetHidden(true) end
 if lasso and X.valid(lasso) then
  local elapsed=math.max(0,X.now()-(rec.savedAt or X.now()))
  local rem=math.max(0,(rec.savedCd or 0)-elapsed)
  if lasso.EndCooldown then lasso:EndCooldown() end
  if rem>0 and lasso.StartCooldown then
   lasso:StartCooldown(rem)
  end
 end
 return true
end
function F.onBossThrowLand(m,h,landPos)
 if not m or not X.live(h) or h.wcGone or not landPos then return false end
 local spell=h.FindAbilityByName and h:FindAbilityByName("batrider_flamebreak")
 if not X.valid(spell) or (spell.GetLevel and spell:GetLevel()<=0) then return false end
 local pos=(GetGroundPosition and GetGroundPosition(landPos,h)) or landPos
 F.explode(m,h,spell,pos)
 return true
end
local function finishLasso(m,rec,u,interrupted)
 if not rec or rec.finished then return end
 rec.finished=true
 rec.cancelled=true
 if rec.leash then X.cut(rec.leash) rec.leash=nil end
 if m and m.lassos then m.lassos[rec]=nil end
 local wasInterrupted=interrupted==true
 if rec.isBoss then
  -- Boss reverse-spin: NEVER move, stun, root, or call FindClearSpaceForUnit on the boss!
  local h=rec.h or (m and m.h)
  F.restoreLassoSlot(h,rec)
  if rec.orbitMod and X.valid(rec.orbitMod) then
   local om=rec.orbitMod
   rec.orbitMod=nil
   if om._interrupted then wasInterrupted=true end
   om.leashFx=nil
   om.onEnd=nil
   om.onTick=nil
   om.onValidate=nil
   om:Destroy()
  end
  if rec.throwMod and X.valid(rec.throwMod) then
   local tm=rec.throwMod
   rec.throwMod=nil
   if tm._interrupted then wasInterrupted=true end
   if wasInterrupted then tm._interrupted=true end
   tm._landed=false
   tm.onEnd=nil
   tm:Destroy()
  end
  if canSettleClearSpace(h,wasInterrupted) then FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true) end
 else
  if canSettleClearSpace(u,wasInterrupted) then FindClearSpaceForUnit(u,GetGroundPosition(u:GetAbsOrigin(),u),true) end
 end
end
local function ignite(m,p,r)
 if not m or not m.oil then return end
 for _,b in ipairs(m.oil) do
  if not b.dead and not b.fire and b.epoch==X.epoch and (p-b.p):Length2D()<=r+b.r then
   b.fire=true
   ensurePuddleFlames(m,b)
   if X.valid(m.h) and X.timer then
    X.timer(m.h,0.08,function()
     if not b.dead and b.epoch==X.epoch then ignite(m,b.p,b.r) end
    end)
   else
    ignite(m,b.p,b.r)
   end
  end
 end
end
R.skill("fire","batrider_firefly",function(m,a,o,h)
 m.flying=a:GetToggleState()
 if m.flying then
  o:OnSpellStart()
  local b=h:FindModifierByName("modifier_batrider_firefly")
  if b then b:SetDuration(-1,true) end
  R.buff(h,h,"flightfire",-1,a) m.costAt=X.now()+1
 else
  h:RemoveModifierByName("modifier_wc_flightfire")
  h:RemoveModifierByName("modifier_batrider_firefly")
 end
end,"toggle")
function F.sync(m,e,h,on)
 if not m.air then R.swap(m,"fire",on[3]==1) R.swap(m,"airraid",on[2]==1) end
end
local function explode(m,h,a,p,small)
 local factor=small and .6 or 1
 local r=(a:GetSpecialValueFor("explosion_radius")+sfStat(h,"batrider_6"))*factor
 if ParticleManager and ParticleManager.CreateParticle and X.fx.blastBat then
  local blastFx=ParticleManager:CreateParticle(X.fx.blastBat,PATTACH_WORLDORIGIN,nil)
  if blastFx~=nil then
   if ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(blastFx,0,p)
    ParticleManager:SetParticleControl(blastFx,3,p)
    ParticleManager:SetParticleControl(blastFx,5,p)
   end
   require("winter.trace").particlePop(blastFx,"blastBat",X.fx.blastBat,nil,p,r)
   if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(blastFx) end
  end
 end
 ignite(m,p,r)
 EmitSoundOnLocationWithCaster(p,"Hero_Batrider.Flamebreak.Impact",h)
 local napalmBonus=sfStat(h,"batrider_1")
 R.foes(h,p,r,function(v)
  local pos=v:GetAbsOrigin()
  local dir=pos-p dir.z=0
  if dir:Length2D()<1 then dir=h:GetForwardVector() end
  local napalmExtra=0
  if napalmBonus>0 and v.GetModifierStackCount then
   local stacks=tonumber(v:GetModifierStackCount("modifier_batrider_sticky_napalm",h)) or 0
   if stacks>0 then napalmExtra=stacks*napalmBonus end
  end
  X.hurt(h,a,v,a:GetSpecialValueFor("damage_impact")*factor+napalmExtra)
  if X.live(v) then
   local life=a:GetSpecialValueFor("damage_duration")
   local dps=a:GetSpecialValueFor("damage_per_second")*factor
   if life and life>0 then
    dps=dps+(sfStat(h,"batrider_5")*factor)/life
    v:AddNewModifier(h,a,"modifier_wc_bat_burn",{duration=life,dps=dps})
   end
   if not BossImmunity.isBoss(v) then
    local q=X.safe(v,pos,pos+dir:Normalized()*a:GetSpecialValueFor("knockback_distance")*factor)
    X.arc(h,a,v,q,a:GetSpecialValueFor("knockback_duration"),a:GetSpecialValueFor("knockback_height"),function() end)
   end
  end
 end)
 -- Legacy secondary bottles (F.children) cancelled per KB 3.19.2; aerial bombardment uses modes.lua salvo.
end
local function fling(m,h,a,u,d,speed)
 local p=u:GetAbsOrigin()
 local dest=p+d*(C.throw+speed*.11)
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  dest=ArenaCfg.clampPointToCourt(Vector(0,0,0),dest)
 end
 X.arc(h,a,u,X.safe(u,p,dest),.68,260,function(pos)
  local spell=h:FindAbilityByName("batrider_flamebreak")
  if spell and spell:GetLevel()>0 then explode(m,h,spell,pos) end
 end)
end
F.explode=explode
function F.cast(m,e,h,on)
 if e.unit~=h then return end
 local a=e.ability local k=a:GetAbilityName()
 if k=="batrider_sticky_napalm" then
  adjustNativeCooldown(h,a,"batrider_3")
  if on and on[1]==1 then
   local p=GetGroundPosition(a:GetCursorPosition(),h)
   m.oil=m.oil or {}
   local puddleDur=C.puddle+sfStat(h,"batrider_4")
   local b={r=R.val(a,"radius",375)+sfStat(h,"batrider_2"),p=p,a=a,finish=X.now()+puddleDur,epoch=X.epoch}
   b.flames={}
   table.insert(m.oil,b)
   X.timer(h,puddleDur,function() end,function() destroyPuddle(b) end)
   X.log("OIL_POOL",h,nil,p,b.r,0)
   -- Cohesive native Batrider oil puddle (2 persistent FX: oilPool already includes oilPoolColor & stickynapalm_impact already includes oilPool; oilSmoke binds CP3=p).
   -- UNVERIFIED_CP: batrider_oil_pool.vpcf CP1 radius pending L3 check (VPK vpk_paths.txt:82593)
   b.poolFx=X.particle("oilPool",p,b.r)
   b.smoke=X.particle("oilSmoke",p)
   if b.smoke~=nil and ParticleManager and ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(b.smoke,3,p)
   end
   for _,v in ipairs(m.oil) do if v.fire and not v.dead then ignite(m,v.p,v.r) end end
  end
 elseif k=="batrider_flamebreak" then
  adjustNativeCooldown(h,a,"batrider_7")
  local p=GetGroundPosition(a:GetCursorPosition(),h)
  local fbRad=R.val(a,"explosion_radius",400)+sfStat(h,"batrider_6")
  X.timer(h,(p-h:GetAbsOrigin()):Length2D()/R.val(a,"speed",1700),function()
   ignite(m,p,fbRad)
  end)
 elseif k=="batrider_firefly" and (not on or on[3]~=1) then
  adjustNativeCooldown(h,a,"batrider_11")
  -- KB §13.21: Firefly duration removed even on base version (UNVERIFIED_ENGINE: confirm native trail lifetime in L3).
  local function stripFireflyDuration()
   if not X.live(h) or (m.on and m.on[3]==1) then return end
   local b=h.FindModifierByName and h:FindModifierByName("modifier_batrider_firefly")
   if b and b.SetDuration then b:SetDuration(-1,true) end
  end
  stripFireflyDuration()
  X.timer(h,0.01,function() stripFireflyDuration() end)
 elseif k=="batrider_flaming_lasso" then
  local target=e.target or (a.GetCursorTarget and a:GetCursorTarget())
  if on and on[4]==1 then
   if not (target and isBossTarget(target)) then
    adjustNativeCooldown(h,a,"batrider_15")
   end
   F.spin(m,h,a,target)
  else
   adjustNativeCooldown(h,a,"batrider_15")
  end
 end
end
function F.land(m,e,h,on)
 if not m or not e or e.attacker~=h then return end
 local target=e.target
 if not X.live(target) or not target.winterFoe then return end
 local napalmBonus=sfStat(h,"batrider_1")
 if napalmBonus>0 and target.GetModifierStackCount then
  local stacks=tonumber(target:GetModifierStackCount("modifier_batrider_sticky_napalm",h)) or 0
  if stacks>0 then
   local napAb=h.FindAbilityByName and h:FindAbilityByName("batrider_sticky_napalm")
   -- UNVERIFIED_ENGINE: DOTA_DAMAGE_FLAG_REFLECTION used to avoid native Sticky Napalm double-proccing on snowflake bonus damage.
   pcall(ApplyDamage,{
    victim=target,
    attacker=h,
    ability=X.valid(napAb) and napAb or nil,
    damage=stacks*napalmBonus,
    damage_type=DAMAGE_TYPE_MAGICAL,
    damage_flags=(rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION") or 0)+(rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION") or 0),
   })
  end
 end
 local resinBonusPct=sfStat(h,"batrider_16")
 if resinBonusPct>0 and (not h.PassivesDisabled or not h:PassivesDisabled()) then
  local resinAb=h.FindAbilityByName and h:FindAbilityByName("batrider_smoldering_resin")
  if X.valid(resinAb) and (not resinAb.GetLevel or (resinAb:GetLevel() or 0)>0) then
   local totalTicks=math.max(1,math.floor(R.val(resinAb,"total_ticks",2)+0.5))
   local tickRate=math.max(0.1,R.val(resinAb,"tick_rate",1))
   local rawOrig=tonumber(e.original_damage)
   local rawDmg=tonumber(e.damage)
   local atkDmg=(rawOrig and rawOrig>0 and rawOrig) or (rawDmg and rawDmg>0 and rawDmg) or (h.GetAverageTrueAttackDamage and h:GetAverageTrueAttackDamage(target)) or 0
   local tickDmg=atkDmg*(resinBonusPct/100)
   if tickDmg>0 then
    local ticks=0
    local noProcFlags=(rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION") or 0)+(rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION") or 0)
    X.timer(h,tickRate,function()
     if not X.live(h) or not X.live(target) or target.wcGone then return end
     pcall(ApplyDamage,{victim=target,attacker=h,ability=X.valid(resinAb) and resinAb or nil,damage=tickDmg,damage_type=DAMAGE_TYPE_PHYSICAL,damage_flags=noProcFlags})
     ticks=ticks+1
     if ticks<totalTicks then return tickRate end
    end)
   end
  end
 end
end
function F.children(m,h,a,p)
   for i=1,C.children do
    local ang=math.pi*2*i/C.children
    local dir=Vector(math.cos(ang),math.sin(ang),0)
    local q=GetGroundPosition(p+dir*C.scatter,h)
    local bottle=X.prop("molotov",p+Vector(0,0,85),1.6)
    X.log("FLAME_CHILD",h,nil,i,p,q,X.valid(bottle))
    local fx=X.particle("pitchTrail",p)
    local body=X.particle("mini",p)
    if body~=nil and ParticleManager and ParticleManager.SetParticleControl then
     local spd=math.max(1,(q-p):Length2D()/0.78)
     ParticleManager:SetParticleControl(body,1,dir*spd)
     ParticleManager:SetParticleControl(body,3,p)
     ParticleManager:SetParticleControl(body,5,q)
    end
    if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
     ParticleManager:SetParticleControl(fx,3,p)
    end
    local fire=X.particle("oilFire",p,60)
    local marker=X.particle("ring",q,220)
    local t=X.now()
    X.timer(h,0,function()
     local f=math.min(1,(X.now()-t)/.78)
     local at=p+(q-p)*f+Vector(0,0,85*(1-f)+1120*f*(1-f))
     if X.valid(bottle) then bottle:SetAbsOrigin(at) bottle:SetAngles(f*540,VectorToAngles(dir).y,0) end
     if ParticleManager and ParticleManager.SetParticleControl then
      if body~=nil then ParticleManager:SetParticleControl(body,0,at) ParticleManager:SetParticleControl(body,3,at) end
      if fx~=nil then ParticleManager:SetParticleControl(fx,0,at) ParticleManager:SetParticleControl(fx,3,at) end
      if fire~=nil then ParticleManager:SetParticleControl(fire,0,at) end
     end
     if f<1 then return .025 end
     X.log("FLAME_LAND",h,nil,i,q)
     explode(m,h,a,q,true)
    end,function() X.cut(fx) X.cut(fire) X.cut(marker) X.cut(body) X.remove(bottle) end)
   end
end
function F.startBossReverseLasso(m,h,a,u)
 if not m or not X.live(h) or not X.live(u) then return false end
 -- Approved boss reverse-spin Flaming Lasso: Batrider orbits live boss origin using exact normal-enemy growth law; boss is NEVER moved/stunned/rooted!
 if u.RemoveModifierByName then u:RemoveModifierByName("modifier_batrider_flaming_lasso") end
 if h.RemoveModifierByName then h:RemoveModifierByName("modifier_batrider_flaming_lasso_self") end
 m.lassos=m.lassos or {}
 local prior={}
 for oldRec in pairs(m.lassos) do if oldRec.isBoss then prior[#prior+1]=oldRec end end
 for _,oldRec in ipairs(prior) do finishLasso(m,oldRec,oldRec.u) end
 local now=X.now()
 local savedCd=(X.valid(a) and a.GetCooldownTimeRemaining and tonumber(a:GetCooldownTimeRemaining())) or 0
 if savedCd<=0 and X.valid(a) then
  local lvl=math.max(1,(a.GetLevel and tonumber(a:GetLevel())) or 1)
  local baseCd=(a.GetEffectiveCooldown and tonumber(a:GetEffectiveCooldown(lvl-1)))
   or (a.GetCooldown and tonumber(a:GetCooldown(lvl-1))) or 0
  if baseCd>0 then savedCd=baseCd end
 end
 local lassoCdDelta=sfStat(h,"batrider_15")
 if savedCd>0 and lassoCdDelta~=0 then savedCd=math.max(0.1,savedCd+lassoCdDelta) end
 local hp,bp=h:GetAbsOrigin(),u:GetAbsOrigin()
 local initial=math.atan2(hp.y-bp.y,hp.x-bp.x)
 -- UNVERIFIED_KV: batrider_flaming_lasso "damage" special key (DPS vs total) pending L3 check.
 local tickDmg=(R.val(a,"damage",80)+sfStat(h,"batrider_13"))*0.5
 local leashId,entBound=attachLassoLeash(h,u)
 local rec={
  u=u,
  h=h,
  ability=a,
  releaseAb=nil,
  isBoss=true,
  epoch=X.epoch,
  leash=leashId,
  leashEntBound=entBound,
  orbitMod=nil,
  throwMod=nil,
  savedCd=savedCd,
  savedAt=now,
  startedAt=now,
  swapActive=false,
  earlyRelease=false,
  cancelled=false,
  finished=false,
 }
 m.lassos[rec]=true
 local om=h:AddNewModifier(h,a,"modifier_wc_lasso_reverse_orbit",{
  duration=C.spinLife+sfStat(h,"batrider_14"),
  boss_entindex=u.entindex and u:entindex() or nil,
  rope=C.rope,
  growth=C.growth,
  spin=C.spin,
  tick_interval=0.5,
  tick_dmg=tickDmg,
  initial_angle=initial,
 })
 if not om or not X.valid(om) then
  finishLasso(m,rec,u,true)
  return false
 end
 rec.orbitMod=om
 om.boss=u
 om.leashFx=leashId
 om.leashEntBound=entBound
 -- Swap R -> wc_lasso_release so re-pressing R triggers early release after 0.15s double-tap guard.
 local rel=h.FindAbilityByName and h:FindAbilityByName("wc_lasso_release")
 if not rel and h.AddAbility then
  rel=h:AddAbility("wc_lasso_release")
 end
 if rel and X.valid(rel) then
  if rel.SetLevel then rel:SetLevel(1) end
  if rel.EndCooldown then rel:EndCooldown() end
  if rel.SetActivated then rel:SetActivated(true) end
  rel._wcReleaseHandler=function(c) return F.requestEarlyRelease(c) end
  if h.SwapAbilities then
   h:SwapAbilities("batrider_flaming_lasso","wc_lasso_release",false,true)
  end
  if a and a.SetHidden then a:SetHidden(true) end
  if rel.SetHidden then rel:SetHidden(false) end
  rec.releaseAb=rel
  rec.swapActive=true
 end
 m._wcRequestLassoRelease=function(c) return F.requestEarlyRelease(c) end
 om.onValidate=function()
  return not rec.cancelled and not rec.finished and rec.epoch==X.epoch and X.live(h) and X.live(u) and not isLassoHardInterrupted(h)
 end
 om.onTick=function()
  if rec.cancelled or rec.finished or rec.epoch~=X.epoch or not X.live(h) or not X.live(u) or isLassoHardInterrupted(h) then return end
  local napalmBonus=sfStat(h,"batrider_1")
  local napalmExtra=0
  if napalmBonus>0 and u.GetModifierStackCount then
   local stacks=tonumber(u:GetModifierStackCount("modifier_batrider_sticky_napalm",h)) or 0
   if stacks>0 then napalmExtra=stacks*napalmBonus end
  end
  X.hurt(h,X.valid(a) and a or nil,u,tickDmg+napalmExtra)
 end
 om.onEnd=function(natural,ang,speed)
  local hardInterrupted=(om._interrupted==true) or isLassoHardInterrupted(h)
  local shouldThrow=(natural==true or rec.earlyRelease==true)
  if rec.finished or rec.cancelled or not shouldThrow or hardInterrupted or rec.epoch~=X.epoch or not X.live(h) or not X.live(u) then
   finishLasso(m,rec,u,hardInterrupted)
   return
  end
  if rec.leash then X.cut(rec.leash) rec.leash=nil end
  rec.orbitMod=nil
  F.restoreLassoSlot(h,rec)
  local tangX,tangY=-math.sin(ang),math.cos(ang)
  local dist=C.throw+(speed or 0)*0.11
  local tm=h:AddNewModifier(h,a,"modifier_wc_lasso_reverse_throw",{
   duration=0.68,
   distance=dist,
   height=260,
   dir_x=tangX,
   dir_y=tangY,
  })
  if tm and X.valid(tm) then
   rec.throwMod=tm
   tm.onEnd=function(completed,landPos)
    if rec.finished then return end
    rec.throwMod=nil
    rec.finished=true
    if m and m.lassos then m.lassos[rec]=nil end
    if completed and not rec.cancelled and not tm._interrupted and rec.epoch==X.epoch and X.live(h) and not h.wcGone then
     F.onBossThrowLand(m,h,landPos or h:GetAbsOrigin())
    end
   end
  else
   rec.finished=true
   if m and m.lassos then m.lassos[rec]=nil end
   if canSettleClearSpace(h,false) then FindClearSpaceForUnit(h,GetGroundPosition(h:GetAbsOrigin(),h),true) end
  end
 end
 return true
end
function F.requestEarlyRelease(caster)
 if not X.live(caster) or caster.wcGone then return false end
 if isLassoHardInterrupted(caster) or (caster.IsSilenced and caster:IsSilenced()) then return false end
 local m=caster.FindModifierByName and caster:FindModifierByName("modifier_winter_gifts")
 if not m or not m.lassos then return false end
 local activeRec=nil
 for rec in pairs(m.lassos) do
  if rec.isBoss and not rec.finished and not rec.cancelled and rec.orbitMod and X.valid(rec.orbitMod) then
   activeRec=rec
   break
  end
 end
 if not activeRec or activeRec.earlyRelease then return false end
 if (X.now()-(activeRec.startedAt or X.now()))<(0.15-1e-6) then return false end
 activeRec.earlyRelease=true
 local om=activeRec.orbitMod
 om:Destroy()
 return true
end
function F.spin(m,h,a,u)
  if not X.live(h) or not X.live(u) then return end
  if isBossTarget(u) then
   F.startBossReverseLasso(m,h,a,u)
   return
  end
  local t=X.now() local delta=u:GetAbsOrigin()-h:GetAbsOrigin()
  local rec={u=u,h=h,isBoss=false,epoch=X.epoch,leash=R.line("ropeBat",h:GetAbsOrigin(),u:GetAbsOrigin()),cancelled=false,finished=false}
  m.lassos=m.lassos or {}
  m.lassos[rec]=true
  local lassoDmgBonus=sfStat(h,"batrider_13")
  local lassoDurBonus=sfStat(h,"batrider_14")
  local initial=math.atan2(delta.y,delta.x) local ang=initial local hits={} local extended=false
  X.timer(h,.04,function()
   if rec.cancelled or rec.epoch~=X.epoch or not X.live(h) or not X.live(u) then return end
   if not u:HasModifier("modifier_batrider_flaming_lasso") then
    if not extended and X.now()-t<=.15 then return .025 end
    if extended and X.now()-t>.15 then local dt=math.min(C.spinLife+lassoDurBonus,X.now()-t) fling(m,h,a,u,Vector(-math.sin(ang),math.cos(ang),0),(C.rope+C.growth*dt)*C.spin*(1+.19*dt)) end
    return
   end
   if not extended then
    local mod=u:FindModifierByName("modifier_batrider_flaming_lasso")
    if mod then mod:SetDuration(7.5+lassoDurBonus,true) end
    extended=true
   end
   local dt=X.now()-t
   ang=initial+C.spin*(dt+.095*dt*dt)
   local p=h:GetAbsOrigin()+Vector(math.cos(ang),math.sin(ang),0)*(C.rope+C.growth*dt)
   if ArenaCfg and ArenaCfg.clampPointToCourt then
    p=ArenaCfg.clampPointToCourt(Vector(0,0,0),p)
   end
   local curPos=u:GetAbsOrigin()
   local safePos=curPos
   -- Guard against fighting external motion controllers (hooks/knockbacks/evac).
   -- UNVERIFIED_ENGINE: confirm native modifier_batrider_flaming_lasso does not report IsCurrentlyHorizontalMotionControlled()=true.
   if not isExternallyMotionControlled(u) then
    local cand=X.safe(u,curPos,GetGroundPosition(p,u))
    if not GridNav or (GridNav:IsTraversable(cand) and not GridNav:IsBlocked(cand)) then
     safePos=cand
     u:SetAbsOrigin(safePos)
    end
   end
   if rec.leash then
    ParticleManager:SetParticleControl(rec.leash,0,h:GetAbsOrigin()+Vector(0,0,100))
    ParticleManager:SetParticleControl(rec.leash,1,safePos+Vector(0,0,80))
   end
   R.foes(h,safePos,130,function(v)
    if v~=u and (hits[v] or -1)<X.now() then
     local napalmBonus=sfStat(h,"batrider_1")
     local napalmExtra=0
     if napalmBonus>0 and v.GetModifierStackCount then
      local stacks=tonumber(v:GetModifierStackCount("modifier_batrider_sticky_napalm",h)) or 0
      if stacks>0 then napalmExtra=stacks*napalmBonus end
     end
     X.hurt(h,X.valid(a) and a or nil,v,120+lassoDmgBonus+napalmExtra)
     hits[v]=X.now()+.6
    end
   end)
   return .025
  end,function() finishLasso(m,rec,u) end)
end
function F.death(m,e,h,on)
 if not m or not e then return end
 if e.unit==h then
  m.flying=false
  if X.valid(h) and h.RemoveModifierByName then
   h:RemoveModifierByName("modifier_wc_flightfire")
   h:RemoveModifierByName("modifier_batrider_firefly")
  end
 end
 if not m.lassos then return end
 local pending={}
 for rec in pairs(m.lassos) do
  if e.unit==h or e.unit==rec.u then pending[#pending+1]=rec end
 end
 for _,rec in ipairs(pending) do finishLasso(m,rec,rec.u,rec.isBoss and e.unit==h) end
end
function F.cleanup(m)
 if not m then return end
 if m.oil then
  for i=#m.oil,1,-1 do
   destroyPuddle(m.oil[i])
   m.oil[i]=nil
  end
  m.oil=nil
 end
 if m.lassos then
  local pending={}
  for rec in pairs(m.lassos) do pending[#pending+1]=rec end
  for _,rec in ipairs(pending) do finishLasso(m,rec,rec.u,rec.isBoss==true) end
  m.lassos=nil
 end
 m._wcRequestLassoRelease=nil
 m.fireTrail=nil
 m.fireTrailTickAt=nil
 m.air=nil
 m.flying=false
 m.costAt=nil
 local h=m.h
 if X.valid(h) then
  h:RemoveModifierByName("modifier_wc_air")
  h:RemoveModifierByName("modifier_wc_flightfire")
  h:RemoveModifierByName("modifier_batrider_firefly")
  h:RemoveModifierByName("modifier_wc_lasso_reverse_orbit")
  h:RemoveModifierByName("modifier_wc_lasso_reverse_throw")
  local a=h:FindAbilityByName("wc_fire")
  if a and a.GetToggleState and a:GetToggleState() then a:ToggleAbility() end
 end
end
function F.tick(m,e,h,on)
 if not h:IsAlive() then
  m.flying=false
  local a=h:FindAbilityByName("wc_fire")
  if a and a:GetToggleState() then a:ToggleAbility() end
  if h.RemoveModifierByName then
   h:RemoveModifierByName("modifier_wc_flightfire")
   h:RemoveModifierByName("modifier_batrider_firefly")
  end
 elseif (not on or on[3]~=1) and h.HasModifier and h:HasModifier("modifier_batrider_firefly") then
  local b=h:FindModifierByName("modifier_batrider_firefly")
  if b and b.SetDuration and b.GetRemainingTime then
   local rem=tonumber(b:GetRemainingTime())
   if rem and rem>0 then b:SetDuration(-1,true) end
  end
 end
 local inAir=m.air~=nil or (h.HasModifier and h:HasModifier("modifier_wc_air"))
 if m.flying then
  if inAir then
   m.costAt=math.max(m.costAt or 0,X.now()+1)
  elseif X.now()>=(m.costAt or 0) then
   m.costAt=X.now()+1
   if not (h.IsInvulnerable and h:IsInvulnerable()) and not (h.IsOutOfGame and h:IsOutOfGame()) then
    local b=h:FindModifierByName("modifier_wc_flightfire")
    if b then b:IncrementStackCount() end
    ApplyDamage({
     victim=h,
     attacker=h,
     ability=h:FindAbilityByName("wc_fire"),
     damage=h:GetMaxHealth()*C.cost,
     damage_type=DAMAGE_TYPE_PURE,
     damage_flags=DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION+DOTA_DAMAGE_FLAG_NON_LETHAL+DOTA_DAMAGE_FLAG_HPLOSS,
    })
   end
  end
 end
 local now=X.now()
 local ffDpsBonus=math.max(0,sfStat(h,"batrider_9"))
 local ffWidthBonus=math.max(0,sfStat(h,"batrider_10"))
 local ffRadBonus=ffWidthBonus*0.5 -- batrider_10 is trail width ("Ширина следа"); radius expands by width/2.
 local ffActive=h:IsAlive() and h.HasModifier and h:HasModifier("modifier_batrider_firefly")
 if ffActive and (ffDpsBonus>0 or ffRadBonus>0) then
  local ffAb=h.FindAbilityByName and h:FindAbilityByName("batrider_firefly")
  local baseR=(X.valid(ffAb) and R.val(ffAb,"radius",250)) or 250
  local trailDur=(X.valid(ffAb) and R.val(ffAb,"duration",15)) or 15
  local baseDps=(X.valid(ffAb) and R.val(ffAb,"damage_per_second",0)) or 0
  local hp=h:GetAbsOrigin()
  m.fireTrail=m.fireTrail or {}
  local last=m.fireTrail[#m.fireTrail]
  if last and (hp-last.p):Length2D()<40 then
   last.expire=now+trailDur
   last.baseR=baseR
   last.r=baseR+ffRadBonus
   last.baseDps=baseDps
  else
   m.fireTrail[#m.fireTrail+1]={p=hp,expire=now+trailDur,baseR=baseR,r=baseR+ffRadBonus,baseDps=baseDps,a=ffAb}
  end
 end
 if m.fireTrail and #m.fireTrail>0 then
  for i=#m.fireTrail,1,-1 do
   if m.fireTrail[i].expire<=now then table.remove(m.fireTrail,i) end
  end
  if #m.fireTrail==0 then
   m.fireTrail=nil
   m.fireTrailTickAt=nil
  elseif (ffDpsBonus>0 or ffRadBonus>0) and now>=(m.fireTrailTickAt or -1) then
   m.fireTrailTickAt=now+0.5
   local hit={}
   for _,node in ipairs(m.fireTrail) do
    local srcAb=X.valid(node.a) and node.a or nil
    for _,v in ipairs(X.all(h,node.p,node.r)) do
     if v.winterFoe and X.live(v) and not (v.IsMagicImmune and v:IsMagicImmune()) then
      local inBase=(v:GetAbsOrigin()-node.p):Length2D()<=node.baseR
      local prev=hit[v]
      if not prev then
       hit[v]={inBase=inBase,baseDps=node.baseDps,a=srcAb}
      elseif inBase then
       prev.inBase=true
       prev.a=srcAb
      end
     end
    end
   end
   local noProcFlags=(rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION") or 0)+(rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION") or 0)
   for v,info in pairs(hit) do
    local dps=info.inBase and ffDpsBonus or ((ffRadBonus>0) and (info.baseDps+ffDpsBonus) or 0)
    if dps>0 then
     if info.inBase then
      -- Avoid double-proccing native Sticky Napalm inside base Firefly radius.
      pcall(ApplyDamage,{victim=v,attacker=h,ability=info.a,damage=dps*0.5,damage_type=DAMAGE_TYPE_MAGICAL,damage_flags=noProcFlags})
     else
      X.hurt(h,info.a,v,dps*0.5,false)
     end
    end
   end
  end
 end
 if not m.oil or (m.oilAt or -1)>now then return end
 m.oilAt=now+C.oilTick
 local targets={}
 for i=#m.oil,1,-1 do
  local b=m.oil[i]
  if b.dead or b.epoch~=X.epoch or b.finish<=now then
   destroyPuddle(b)
   table.remove(m.oil,i)
  end
 end
 if h:HasModifier("modifier_batrider_firefly") then ignite(m,h:GetAbsOrigin(),100) end
 for _,b in ipairs(m.oil) do
  if b.fire then ensurePuddleFlames(m,b) end
  R.foes(h,b.p,b.r,function(u) if not targets[u] or b.fire then targets[u]=b end end)
 end
 local napalmBonus=sfStat(h,"batrider_1")
 for v,b in pairs(targets) do
  local key="modifier_batrider_sticky_napalm"
  local old=v:GetModifierStackCount(key,h)
  local napAb=X.valid(b.a) and b.a or (h.FindAbilityByName and h:FindAbilityByName("batrider_sticky_napalm"))
  local srcAb=X.valid(napAb) and napAb or nil
  local unlimited=(h.HasShard and h:HasShard()) or (h.HasModifier and h:HasModifier("modifier_item_aghanims_shard")) or (srcAb and R.val(srcAb,"unlimited_stacks",0)>0)
  local newStacks=unlimited and (old+1) or math.min(10,old+1)
  local mod=v:AddNewModifier(h,srcAb,key,{duration=srcAb and R.val(srcAb,"duration",7) or 7})
  if mod then mod:SetStackCount(newStacks) end
  if b.fire then
   local before=v:GetHealth()
   local napalmStacks=mod and newStacks or old
   local extra=napalmBonus>0 and (napalmStacks*napalmBonus) or 0
   X.hurt(h,srcAb,v,C.burn*C.oilTick+extra)
   X.log("NAPALM_TICK",h,v,before,X.valid(v) and v:GetHealth() or 0)
  end
 end
end
end
