return function(R)
local X=R.X
local cfg=require("winter.complex_cfg")
if LinkLuaModifier then
 LinkLuaModifier("modifier_wc_blue","winter/modifier_wc_blue",LUA_MODIFIER_MOTION_NONE or 0)
end
local I,P={},{}
R.modules.lich=I R.modules.pudge=P
local function isFiniteNum(v)
 return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge
end
local function isUltimateAbility(ab)
 if not X.valid(ab) then return false end
 local name=(ab.GetAbilityName and ab:GetAbilityName()) or ""
 if name=="lich_chain_frost" or name=="wc_orbit" then return true end
 if ab.GetAbilityType then
  local ultType=rawget(_G,"ABILITY_TYPE_ULTIMATE") or 1
  local okT,t=pcall(ab.GetAbilityType,ab)
  if okT and t==ultType then return true end
 end
 return false
end
local function isOrbitRepeatFree(h,ab)
 if not X.valid(ab) then return false end
 local name=(ab.GetAbilityName and ab:GetAbilityName()) or ""
 if name~="wc_orbit" then return false end
 local caster=h
 if not X.valid(caster) and ab.GetCaster then
  local okC,c=pcall(ab.GetCaster,ab)
  if okC then caster=c end
 end
 return X.valid(caster) and caster.HasModifier and caster:HasModifier("modifier_wc_orbit") and not (caster.wcOrbit and caster.wcOrbit.initialChargePending) and true or false
end
local function getCurrentVitalMana(h,mod)
 if not mod and X.valid(h) and h.FindModifierByName then
  mod=h:FindModifierByName("modifier_wc_blue")
 end
 local raw
 if mod and mod._vital~=nil then
  raw=tonumber(mod._vital)
 else
  raw=tonumber(h and h.GetHealth and h:GetHealth())
 end
 if not isFiniteNum(raw) or raw<0.5 then return 0 end
 return math.floor(raw+0.5)
end
local function getSpellVitalCost(h,ab,opts)
 if isOrbitRepeatFree(h,ab) then return 0 end
 local frac
 if opts and tonumber(opts.frac) then
  frac=tonumber(opts.frac)
 elseif (opts and opts.isUlt) or isUltimateAbility(ab) then
  frac=cfg.lich.ultCost or 0.25
 else
  frac=cfg.lich.cost or 0.15
 end
 local curVital=(opts and opts.curVital~=nil) and tonumber(opts.curVital) or getCurrentVitalMana(h,opts and opts.mod)
 if not isFiniteNum(curVital) or curVital<=0 then return 0 end
 curVital=math.floor(curVital+0.5)
 if curVital<=0 or frac<=0 then return 0 end
 return math.floor(curVital*frac+0.5)
end
I.getSpellVitalCost=getSpellVitalCost
local function isSecondWindFree(pid)
 if pid==nil or pid<0 then return false end
 local okCG,CG=pcall(require,"winter.common_gifts")
 if not okCG or not CG then return false end
 if type(CG.isSecondWindReady)=="function" then
  local okR,ready=pcall(CG.isSecondWindReady,pid)
  return okR and ready==true
 end
 local st=CG.playerState and CG.playerState[pid]
 local nowT=(GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
 return (st and st.active and st.active.second_wind and st.nextFree and nowT>=st.nextFree) and true or false
end
local function syncBlueMod(h,b)
 if not b then return end
 b._costFrac=cfg.lich.cost
 b._ultCostFrac=cfg.lich.ultCost or 0.25
 local pid=h and h.GetPlayerOwnerID and h:GetPlayerOwnerID()
 if b.SetSecondWindFree then
  b:SetSecondWindFree(isSecondWindFree(pid))
 else
  local nextVal=isSecondWindFree(pid) and 1 or 0
  if nextVal~=(b._secondWindFree or 0) then
   b._secondWindFree=nextVal
   if b.SendBuffRefreshToClients then b:SendBuffRefreshToClients() end
  end
 end
 if b.SyncVitalMana then b:SyncVitalMana() end
end
local function ensureBlueMod(h)
 if not X.valid(h) then return nil end
 local b=h:FindModifierByName("modifier_wc_blue")
 if not b and X.live(h) then
  if h.AddNewModifier then
   b=h:AddNewModifier(h,nil,"modifier_wc_blue",{duration=-1,cost_frac=cfg.lich.cost,ult_cost_frac=cfg.lich.ultCost or 0.25})
  else
   b=R.buff(h,h,"blue",-1,nil)
  end
 end
 return b
end
function I.sync(m,e,h,on)
 h=h or (m and m.h)
 on=on or (m and m.on)
 if not X.valid(h) then return end
 if not on or on[4]~=1 then
  h:RemoveModifierByName("modifier_wc_blue")
  return
 end
 local b=ensureBlueMod(h)
 if b then syncBlueMod(h,b) end
end
function I.cleanup(m)
 local h=m and m.h
 if X.valid(h) then h:RemoveModifierByName("modifier_wc_blue") end
end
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
function I.tick(m,e,h,on)
 if not on or on[4]~=1 then if X.valid(h) then h:RemoveModifierByName("modifier_wc_blue") end return end
 if not X.valid(h) then return end
 local b=h:FindModifierByName("modifier_wc_blue")
 if not X.live(h) then
  if b and b.SyncVitalMana then b:SyncVitalMana() end
  return
 end
 b=ensureBlueMod(h)
 if not b then return end
 syncBlueMod(h,b)
end
-- Fallback Lich base mana costs when GetManaCost returns 0 under 100% reduction
-- and KV/SpecialValue queries are unavailable. Frost Nova & Sinister Gaze aligned to Valve KV;
-- exact patch-7052 numbers for Frost Shield & Chain Frost UNVERIFIED_IN_LOCAL_CATALOG (L3).
local LICH_BASE_MANA={
 lich_frost_nova={105,120,135,150},
 lich_frost_shield={100,110,120,130},
 lich_sinister_gaze={25,25,25,25},
 lich_chain_frost={180,300,420},
 wc_snow={105,120,135,150},
 wc_orbit={180,300,420},
}
local LICH_SLOT_LABELS={"Q","W","E","R","D","F"}
local LICH_CUSTOM_LABELS={
 wc_jump="Q (Jump)",
 wc_exit="W (Exit)",
 wc_snow="Q",
 wc_orbit="R",
}
local function parseManaCostAtLevel(raw,lvl)
 if type(raw)=="number" then return raw>0 and raw or 0 end
 if type(raw)=="string" then
  local vals={}
  for tok in raw:gmatch("[%d%.]+") do
   vals[#vals+1]=tonumber(tok) or 0
  end
  if #vals>0 then
   local pick=vals[math.min(math.max(1,lvl),#vals)]
   return pick>0 and pick or 0
  end
 end
 return 0
end
local function lookupAbilityManaCost(ab,lvl)
 if not ab or (ab.IsNull and ab:IsNull()) then return 0 end
 if ab.GetManaCost then
  local okM,mc=pcall(ab.GetManaCost,ab,math.max(0,lvl-1))
  if okM and type(mc)=="number" and mc>0 then return mc end
 end
 if ab.GetLevelSpecialValueFor then
  local okS,sv=pcall(ab.GetLevelSpecialValueFor,ab,"AbilityManaCost",math.max(0,lvl-1))
  if okS then
   local parsed=parseManaCostAtLevel(sv,lvl)
   if parsed>0 then return parsed end
  end
 end
 if ab.GetAbilityKeyValues then
  local okK,kv=pcall(ab.GetAbilityKeyValues,ab)
  if okK and type(kv)=="table" and kv.AbilityManaCost~=nil then
   local parsed=parseManaCostAtLevel(kv.AbilityManaCost,lvl)
   if parsed>0 then return parsed end
  end
 end
 return 0
end
function I.getBaseManaCost(ab)
 if not ab or (ab.IsNull and ab:IsNull()) then return 0 end
 local name=(ab.GetAbilityName and ab:GetAbilityName()) or ""
 if name=="" or name=="wc_jump" or name=="wc_exit" then return 0 end
 local isItem=(ab.IsItem and ab:IsItem()) and true or false
 local rawLvl=ab.GetLevel and ab:GetLevel()
 if not isItem and rawLvl~=nil and rawLvl<=0 then return 0 end
 local lvl=math.max(1,tonumber(rawLvl) or 1)
 if name=="wc_orbit" and ab.GetCaster then
  local okC,caster=pcall(ab.GetCaster,ab)
  if okC and X.valid(caster) and caster.HasModifier and caster:HasModifier("modifier_wc_orbit") and not (caster.wcOrbit and caster.wcOrbit.initialChargePending) then
   return 0
  end
 end
 local cost=lookupAbilityManaCost(ab,lvl)
 if cost>0 then return cost end
 if name=="wc_snow" or name=="wc_orbit" then
  local altName=(name=="wc_snow") and "lich_frost_nova" or "lich_chain_frost"
  if ab.GetCaster then
   local okC,caster=pcall(ab.GetCaster,ab)
   if okC and X.valid(caster) and caster.FindAbilityByName then
    local orig=caster:FindAbilityByName(altName)
    if orig then
     local origCost=lookupAbilityManaCost(orig,math.max(1,tonumber(orig.GetLevel and orig:GetLevel()) or lvl))
     if origCost>0 then return origCost end
    end
   end
  end
 end
 local tableCosts=LICH_BASE_MANA[name]
 if tableCosts then
  return tableCosts[math.min(lvl,#tableCosts)] or 0
 end
 return 0
end
local function syncHudNow(pid)
 if pid==nil or pid<0 then return end
 pcall(function() require("winter.ui_sync").syncPlayerHud(pid) end)
end
local function emitVitalManaError(h,pid,cost)
 if pid==nil or pid<0 then return end
 local hp=math.floor(tonumber(h and h.GetHealth and h:GetHealth()) or 0)
 pcall(function()
  if CustomGameEventManager and CustomGameEventManager.Send_ServerToPlayer and PlayerResource and PlayerResource.GetPlayer then
   local pl=PlayerResource:GetPlayer(pid)
   if pl then
    CustomGameEventManager:Send_ServerToPlayer(pl,"wc_ui_feedback",{
     category="vital_mana",
     ok=0,
     reason="not_enough_vital_mana",
     message="Недостаточно маны ("..hp.." / "..tostring(cost)..")",
    })
   end
  end
 end)
end
function I.canAffordAbility(h,ab,pid)
 if not X.valid(h) or not X.valid(ab) then return true,0 end
 local mod=h.FindModifierByName and h:FindModifierByName("modifier_wc_blue") or nil
 if not mod then return true,0 end
 local name=(ab.GetAbilityName and ab:GetAbilityName()) or ""
 if name=="wc_exit" or name=="wc_jump" then return true,0 end
 local rawCost=I.getBaseManaCost(ab)
 if rawCost<=0 then return true,0 end
 local isItem=(ab.IsItem and ab:IsItem()) and true or false
 if pid==nil and h.GetPlayerOwnerID then
  local okP,ownerId=pcall(h.GetPlayerOwnerID,h)
  if okP then pid=ownerId end
 end
 if mod.SyncVitalMana then mod:SyncVitalMana() end
 local curVital=(mod._vital~=nil) and mod._vital or (tonumber(h:GetHealth()) or 0)
 if not isItem then
  local toggleMask=rawget(_G,"DOTA_ABILITY_BEHAVIOR_TOGGLE") or 0
  local behavior=(ab.GetBehaviorInt and tonumber(ab:GetBehaviorInt())) or 0
  local isToggle=toggleMask>0 and bit and bit.band and bit.band(behavior,toggleMask)~=0
  if not isToggle and isSecondWindFree(pid) then return true,0 end
  local cost=getSpellVitalCost(h,ab,{mod=mod,curVital=curVital})
  return curVital>=cost,cost
 end
 return curVital>=rawCost,rawCost
end
function I.computeAbilityCosts(h,pid)
 local out={}
 if not X.valid(h) then return out end
 if pid==nil and h.GetPlayerOwnerID then
  local okP,ownerId=pcall(h.GetPlayerOwnerID,h)
  if okP then pid=ownerId end
 end
 local mod=h.FindModifierByName and h:FindModifierByName("modifier_wc_blue") or nil
 local curVital=getCurrentVitalMana(h,mod)
 local hp=math.max(0,curVital)
 local swFree=isSecondWindFree(pid)
 local passiveMask=rawget(_G,"DOTA_ABILITY_BEHAVIOR_PASSIVE") or 0
 local toggleMask=rawget(_G,"DOTA_ABILITY_BEHAVIOR_TOGGLE") or 0
 if h.GetAbilityByIndex then
  for slot=0,5 do
   local ab=h:GetAbilityByIndex(slot)
   if X.valid(ab) and (not ab.GetLevel or ab:GetLevel()>0) then
    local hidden=(ab.IsHidden and ab:IsHidden()) and true or false
    local name=(ab.GetAbilityName and ab:GetAbilityName()) or ""
    if not hidden and name~="" and name~="wc_exit" then
     local behavior=(ab.GetBehaviorInt and tonumber(ab:GetBehaviorInt())) or 0
     local isPassive=(name~="wc_jump") and passiveMask>0 and bit and bit.band and bit.band(behavior,passiveMask)~=0
     if not isPassive then
      local isToggle=toggleMask>0 and bit and bit.band and bit.band(behavior,toggleMask)~=0
      local baseMana=I.getBaseManaCost(ab)
      local isFree=(baseMana>0 and swFree and not isToggle) and 1 or 0
      local cost=0
      if baseMana>0 and isFree==0 then
       cost=getSpellVitalCost(h,ab,{mod=mod,curVital=curVital})
      end
      local affordable=(isFree==1 or hp>=cost) and 1 or 0
      local cdLeft=(ab.GetCooldownTimeRemaining and tonumber(ab:GetCooldownTimeRemaining())) or 0
      local activated=(not ab.IsActivated) or (ab:IsActivated()~=false)
      out[#out+1]={
       slot=slot,
       name=name,
       label=LICH_CUSTOM_LABELS[name] or LICH_SLOT_LABELS[slot+1] or name,
       cost=cost,
       isItem=0,
       free=isFree,
       affordable=affordable,
       ready=(cdLeft<=0 and activated) and 1 or 0,
      }
     end
    end
   end
  end
 end
 if h.GetItemInSlot then
  for slot=0,5 do
   local it=h:GetItemInSlot(slot)
   if X.valid(it) then
    local baseMana=I.getBaseManaCost(it)
    if baseMana>0 then
     local name=(it.GetAbilityName and it:GetAbilityName()) or ""
     local cost=math.floor(baseMana+0.5)
     local affordable=(hp>=cost) and 1 or 0
     local cdLeft=(it.GetCooldownTimeRemaining and tonumber(it:GetCooldownTimeRemaining())) or 0
     local activated=(not it.IsActivated) or (it:IsActivated()~=false)
     out[#out+1]={
      slot=slot,
      name=name,
      label=name:gsub("^item_",""),
      cost=cost,
      isItem=1,
      free=0,
      affordable=affordable,
      ready=(cdLeft<=0 and activated) and 1 or 0,
     }
    end
   end
  end
 end
 return out
end
function I.cast(m,e,h,on)
 if not e or e.unit~=h or not on or on[4]~=1 or not X.live(h) or not e.ability then return end
 local name=(e.ability.GetAbilityName and e.ability:GetAbilityName()) or ""
 if name=="wc_exit" or name=="wc_jump" then return end
 local rawCost=I.getBaseManaCost(e.ability)
 if rawCost>0 then
  local isItem=(e.ability.IsItem and e.ability:IsItem()) and true or false
  local pid=h.GetPlayerOwnerID and h:GetPlayerOwnerID()
  local mod=h.FindModifierByName and h:FindModifierByName("modifier_wc_blue") or nil
  local curMana=(h.GetMana and tonumber(h:GetMana())) or 0
  local actualManaSpent=mod and math.max(0,(mod._syncedMana or curMana)-curMana) or 0
  local nowT=(GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
  local hadPendingOrbit=(name=="wc_orbit" and h.wcOrbit and h.wcOrbit.initialChargePending) and true or false
  local function clearOrbitChargePending()
   if name=="wc_orbit" and h.wcOrbit and h.wcOrbit.initialChargePending then
    h.wcOrbit.initialChargePending=false
   end
  end
  -- If OnSpellStart already rejected this cast (reverse callback order), skip charging/consuming Second Wind.
  if e.ability._wcRejectedAt and math.abs(nowT-e.ability._wcRejectedAt)<=0.1 then
   e.ability._wcRejectedAt=nil
   clearOrbitChargePending()
   if mod and actualManaSpent>0 and mod.RestoreEngineManaOnly then
    mod:RestoreEngineManaOnly(actualManaSpent)
   end
   return false
  end
  if not isItem then
   local toggleMask=rawget(_G,"DOTA_ABILITY_BEHAVIOR_TOGGLE") or 0
   local behavior=(e.ability.GetBehaviorInt and tonumber(e.ability:GetBehaviorInt())) or 0
   local isToggle=toggleMask>0 and bit and bit.band and bit.band(behavior,toggleMask)~=0
   if not isToggle and isSecondWindFree(pid) then
    local okCG,CG=pcall(require,"winter.common_gifts")
    local prevNextFree=(okCG and CG and CG.playerState and CG.playerState[pid]) and CG.playerState[pid].nextFree or nil
    local consumed=false
    if okCG and CG and type(CG.spent)=="function" then
     local okS,resS=pcall(CG.spent,pid,rawCost,nowT)
     consumed=okS and resS==true
    end
    if consumed then
     clearOrbitChargePending()
     if name=="wc_orbit" and not hadPendingOrbit then e.ability._wcLastChargedAt=nowT end
     if mod then
      if actualManaSpent>0 and mod.RestoreEngineManaOnly then mod:RestoreEngineManaOnly(actualManaSpent) end
      if mod.SetSecondWindFree then mod:SetSecondWindFree(false) end
      mod._lastCast={ ability=e.ability, name=name, spent=0, swConsumed=true, swPrevNextFree=prevNextFree, pid=pid, at=nowT, wcOrbitStarted=hadPendingOrbit or nil }
      if mod.SyncVitalMana then mod:SyncVitalMana({skipHpDrop=true}) end
     end
     syncHudNow(pid)
     return true
    end
   end
  end
  local cost=isItem and math.floor(rawCost+0.5) or getSpellVitalCost(h,e.ability,{mod=mod})
  if mod then
   local beforeVital=(mod._vital~=nil) and mod._vital or (tonumber(h:GetHealth()) or 0)
   if not isFiniteNum(beforeVital) then beforeVital=0 end
   if not isItem then
    cost=getSpellVitalCost(h,e.ability,{mod=mod,curVital=beforeVital})
   end
   if beforeVital<cost then
    clearOrbitChargePending()
    if actualManaSpent>0 and mod.RestoreEngineManaOnly then mod:RestoreEngineManaOnly(actualManaSpent) end
    if e.ability.EndCooldown then e.ability:EndCooldown() end
    emitVitalManaError(h,pid,cost)
    syncHudNow(pid)
    return false
   end
   local extraDeduct=cost-actualManaSpent
   local nextVital=math.max(1,beforeVital-actualManaSpent-extraDeduct)
   local netDeducted=math.max(0,beforeVital-nextVital)
   local maxMana=math.max(1,(h.GetMaxMana and tonumber(h:GetMaxMana())) or (mod._maxMana or 1))
   local desiredMana=math.max(0,math.min(maxMana,nextVital+(mod._soulRingTempMana or 0)))
   mod._vital=nextVital
   mod._syncedMana=desiredMana
   mod._lastCast={ ability=e.ability, name=name, spent=netDeducted, swConsumed=false, pid=pid, at=nowT, wcOrbitStarted=hadPendingOrbit or nil }
   clearOrbitChargePending()
   if name=="wc_orbit" and not hadPendingOrbit then e.ability._wcLastChargedAt=nowT end
   local targetHp=math.max(1,math.floor(nextVital+0.5))
   mod._syncedHp=targetHp
   local prevSync=mod._syncing
   mod._syncing=true
   if h.SetHealth and (not h.GetHealth or h:GetHealth()~=targetHp) then h:SetHealth(targetHp) end
   if h.SetMana and (not h.GetMana or math.abs((tonumber(h:GetMana()) or 0)-desiredMana)>0.5) then h:SetMana(desiredMana) end
   mod._syncing=prevSync
   if mod.UpdateVitalAndTransmit then
    mod:UpdateVitalAndTransmit(nextVital)
   end
   if nextVital~=beforeVital then
    syncHudNow(pid)
   end
   return true
  end
  local beforeHp=tonumber(h:GetHealth())
  if not isFiniteNum(beforeHp) then beforeHp=0 end
  if beforeHp<cost then
   clearOrbitChargePending()
   if e.ability.EndCooldown then e.ability:EndCooldown() end
   emitVitalManaError(h,pid,cost)
   syncHudNow(pid)
   return false
  end
  clearOrbitChargePending()
  if name=="wc_orbit" and not hadPendingOrbit then e.ability._wcLastChargedAt=nowT end
  local nextHp=math.max(1,math.floor(beforeHp-cost))
  h:SetHealth(nextHp)
  if nextHp~=beforeHp then
   syncHudNow(pid)
  end
  return true
 end
end
function I.hurt(m,e,h,on)
 -- Item 5: Vital-Mana Lich has strictly mana-only restoration; spell-leech Heal() removed.
end
function I.status(m,e,h,on)
 -- Item 3: Native HUD/ability costs replace the obsolete "MP X/Y · стоимость Z" readout.
 return nil
end
local PJ=require("winter.ai.pudge_junior_ai")
X.models.son="models/heroes/pudge_cute/pudge_cute.vmdl"
local pieces={"arms","costume","hair","hook","offhand","weapon"}
for _,k in ipairs(pieces) do X.models["toy"..k]="models/heroes/pudge_cute/pudge_cute_"..k..".vmdl" end
function P.getAI(m)
 return m and m.sonAI or nil
end
function P.cleanup(m)
 if not m then return end
 -- Snapshot and clear fields before entity/AI callbacks so re-entrant cleanup cannot double-remove.
 local s=m.son
 local toys=m.toys
 local ai=m.sonAI
 m.son=nil m.toys=nil m.sonAI=nil m.sonHookSwap=nil m.sonDue=nil m.nextSon=nil
 m.lastFatherCast=nil m.lastFatherHookAt=nil m.lastFatherHookTarget=nil m.lastFatherReverseHook=nil
 m.lastFatherRotAt=nil m.lastFatherDismemberAt=nil m.lastFatherDismemberTarget=nil m.lastFatherFleshHeapAt=nil
 if X.valid(s) and s.FindAbilityByName then
  local rot=s:FindAbilityByName("pudge_rot")
  if rot and (not rot.IsNull or not rot:IsNull()) and rot.GetToggleState and rot.ToggleAbility and rot:GetToggleState() then
   pcall(rot.ToggleAbility,rot)
  end
  if s.StopSound then
   s:StopSound("Hero_Pudge.Rot")
  elseif StopSoundOn then
   pcall(StopSoundOn,"Hero_Pudge.Rot",s)
  end
  if s.RemoveModifierByName then s:RemoveModifierByName("modifier_pudge_rot") end
 end
 local okA,A=pcall(require,"winter.arena")
 if s and okA and type(A)=="table" and A.unregisterCombatAlly then A.unregisterCombatAlly(s) end
 if ai then if ai.reset then ai:reset(nil) end end
 for _,v in ipairs(toys or {}) do X.remove(v) end
 X.remove(s)
end
local keys={"pudge_meat_hook","pudge_rot","pudge_flesh_heap","pudge_dismember"}
local function syncSonHook(m,s,h,wantAlt)
 if not X.valid(s) or not X.valid(h) then return end
 local o=s:FindAbilityByName("pudge_meat_hook")
 local hookO=h:FindAbilityByName("pudge_meat_hook")
 local hookLvl=hookO and hookO:GetLevel() or 0
 local fo=wantAlt and hookLvl>0 and h:FindAbilityByName("wc_reverse_hook") or nil
 if fo then
  local a=s:FindAbilityByName("wc_reverse_hook") or (s.AddAbility and s:AddAbility("wc_reverse_hook"))
  if a then
   if a:GetLevel()~=hookLvl then a:SetLevel(hookLvl) end
   if not m.sonHookSwap then
    local cd=(o and o.GetCooldownTimeRemaining and o:GetCooldownTimeRemaining()) or 0
    if s.SwapAbilities and o then s:SwapAbilities("pudge_meat_hook","wc_reverse_hook",false,true) end
    if o and o.SetHidden then o:SetHidden(true) end
    if o and o.SetActivated then o:SetActivated(false) end
    if a.SetHidden then a:SetHidden(false) end
    if a.SetActivated then a:SetActivated(true) end
    if a.EndCooldown then a:EndCooldown() end
    if cd>0 and a.StartCooldown then a:StartCooldown(cd) end
    m.sonHookSwap=true
   else
    if a.SetHidden then a:SetHidden(false) end
    if a.SetActivated then a:SetActivated(true) end
    if o and o.SetHidden then o:SetHidden(true) end
    if o and o.SetActivated then o:SetActivated(false) end
   end
  end
 else
  local a=s:FindAbilityByName("wc_reverse_hook")
  if m.sonHookSwap and a and o then
   local cd=(a.GetCooldownTimeRemaining and a:GetCooldownTimeRemaining()) or 0
   if s.SwapAbilities then s:SwapAbilities("pudge_meat_hook","wc_reverse_hook",true,false) end
   if a.SetHidden then a:SetHidden(true) end
   if a.SetActivated then a:SetActivated(false) end
   if a.SetLevel then a:SetLevel(0) end
   if o.SetHidden then o:SetHidden(false) end
   if o.SetActivated then o:SetActivated(hookLvl>0) end
   if o.EndCooldown then o:EndCooldown() end
   if cd>0 and o.StartCooldown then o:StartCooldown(cd) end
   m.sonHookSwap=false
  elseif a then
   if a.SetLevel then a:SetLevel(0) end
   if a.SetHidden then a:SetHidden(true) end
   if a.SetActivated then a:SetActivated(false) end
  end
  if o then
   if o.SetHidden then o:SetHidden(false) end
   if o.SetActivated then o:SetActivated(hookLvl>0) end
  end
 end
end
function P.recordFatherCast(m,abilityName,target,isReverse)
 if not m or type(abilityName)~="string" then return end
 local nowT=X.now()
 m.lastFatherCast={ability=abilityName,target=target,at=nowT}
 if abilityName=="pudge_meat_hook" or abilityName=="wc_reverse_hook" then
  m.lastFatherHookAt=nowT
  m.lastFatherHookTarget=target
  m.lastFatherReverseHook=isReverse==true
 elseif abilityName=="pudge_rot" then
  m.lastFatherRotAt=nowT
 elseif abilityName=="pudge_dismember" then
  m.lastFatherDismemberAt=nowT
  m.lastFatherDismemberTarget=target
 elseif abilityName=="pudge_flesh_heap" then
  m.lastFatherFleshHeapAt=nowT
 end
end
function P.tick(m,e,h,on)
 if not m or not on or on[4]~=1 then if m and m.son then P.cleanup(m) end return end
 if not X.valid(h) then if m.son then P.cleanup(m) end return end
 local t=X.now()
 if not isFiniteNum(t) then return end
 if t<(m.nextSon or 0) then return end
 m.nextSon=t+PJ.cfg.evalInterval
 if not X.valid(m.son) then
  if not X.live(h) or not CreateUnitByName then return end
  local spawnPos=h:GetAbsOrigin()+RandomVector(220)
  if GetGroundPosition then spawnPos=GetGroundPosition(spawnPos,h) end
  local s=CreateUnitByName("npc_dota_hero_pudge",spawnPos,true,h,h,h:GetTeamNumber())
  if not X.valid(s) then return end
  s.wcSon=true s.wcAutonomousAlly=true m.son=s m.toys={} m.sonHookSwap=false
  -- Autonomous ally per KB §3.3.1: do NOT grant direct player manual control!
  if s.SetOwner then s:SetOwner(h) end
  if s.SetIdleAcquire then s:SetIdleAcquire(false) end
  if s.SetOriginalModel then s:SetOriginalModel(X.models.son) end
  if s.SetModel then s:SetModel(X.models.son) end
  if s.SetModelScale then s:SetModelScale(.67) end
  for _,k in ipairs(pieces) do
   local part=X.prop("toy"..k,s:GetAbsOrigin(),.67)
   if X.valid(part) then m.toys[#m.toys+1]=part if part.FollowEntity then part:FollowEntity(s,true) end end
  end
  m.sonAI=PJ.createAI()
  local okA,A=pcall(require,"winter.arena")
  if okA and type(A)=="table" and A.registerCombatAlly then A.registerCombatAlly(s) end
  X.log("PUDGE_JUNIOR_SPAWN",h,s,spawnPos)
 end
 local s=m.son
 if not X.live(s) then
  if s.StopSound then
   s:StopSound("Hero_Pudge.Rot")
  elseif StopSoundOn then
   pcall(StopSoundOn,"Hero_Pudge.Rot",s)
  end
  if s.RemoveModifierByName then s:RemoveModifierByName("modifier_pudge_rot") end
  if m.sonAI and m.sonAI.current then m.sonAI:_stopCurrent(nil,"dead") end
  m.sonDue=m.sonDue or (t+math.max(1,cfg.son.respawn+sfStat(h,"pudge_11")))
  if t>=m.sonDue and X.live(h) then
   -- Respawn preserves Pudge Junior's own inventory/items per KB §3.3.1
   s:RespawnHero(false,false)
   if FindClearSpaceForUnit then
    local rpos=h:GetAbsOrigin()+RandomVector(220)
    if GetGroundPosition then rpos=GetGroundPosition(rpos,h) end
    FindClearSpaceForUnit(s,rpos,true)
   end
   m.sonDue=nil
   if m.sonAI and m.sonAI.reset then m.sonAI:reset(nil) end
   X.log("PUDGE_JUNIOR_RESPAWN",h,s)
  end
  return
 end
 -- R7 §17.3.3: Sync father's actual hero level AND strictly only learned abilities (level 0 if unlearned!)
 if s.HeroLevelUp and h.GetLevel and s.GetLevel then
  local wantHeroLvl=tonumber(h:GetLevel()) or 0
  local curHeroLvl=tonumber(s:GetLevel()) or 0
  while curHeroLvl<wantHeroLvl do
   s:HeroLevelUp(false)
   local afterLvl=tonumber(s:GetLevel()) or (curHeroLvl+1)
   if afterLvl<=curHeroLvl then break end
   curHeroLvl=afterLvl
  end
 end
 for _,k in ipairs(keys) do
  local a,o=s:FindAbilityByName(k),h:FindAbilityByName(k)
  if a and o then
   local wantLvl=o:GetLevel()
   if a:GetLevel()~=wantLvl then a:SetLevel(wantLvl) end
   if k~="pudge_meat_hook" then a:SetActivated(wantLvl>0) end
  end
 end
 -- Sync father Gift 1 (wc_reverse_hook) onto Pudge Junior with clean swap & cooldown transfer.
 syncSonHook(m,s,h,on[1]==1)
 if not m.sonAI then m.sonAI=PJ.createAI() end
 if (s.IsStunned and s:IsStunned()) or (s.IsHexed and s:IsHexed()) or (s.HasModifier and s:HasModifier("modifier_wc_flight")) or (s.IsCurrentlyHorizontalMotionControlled and s:IsCurrentlyHorizontalMotionControlled()) or (s.IsCurrentlyVerticalMotionControlled and s:IsCurrentlyVerticalMotionControlled()) then return end
 local ctx=PJ.perceive(m,s,h,m.sonAI)
 m.sonAI:step(ctx)
end
function P.cast(m,e,h,on)
 if not m or not e or not on or on[4]~=1 or e.unit~=h or not X.live(m.son) or not e.ability then return end
 if not e.ability.GetAbilityName then return end
 local k=e.ability:GetAbilityName()
 local u=e.target or (e.ability.GetCursorTarget and e.ability:GetCursorTarget())
 local isRev=(k=="wc_reverse_hook" and e.ability.ShouldAltCast and e.ability:ShouldAltCast()) or false
 P.recordFatherCast(m,k,u,isRev)
end
end