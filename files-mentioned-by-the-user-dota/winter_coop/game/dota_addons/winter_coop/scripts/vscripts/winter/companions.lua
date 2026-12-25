return function(R)
local X=R.X
local cfg=require("winter.complex_cfg")
local I,P={},{}
R.modules.lich=I R.modules.pudge=P
local life=R.mod("blue",{MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING,MODIFIER_EVENT_ON_MANA_GAINED,MODIFIER_PROPERTY_DISABLE_HEALING})
function life:GetTexture() return "lich_frost_nova" end
function life:GetModifierPercentageManacostStacking() return 100 end
-- R6 §3.14: Lich Gift 4 blocks ordinary HP healing/regen except mana-linked heals, spell leech, and Frost Shield (W) cocoon.
function life:GetDisableHealing()
 if self.allowHeal then return 0 end
 local p=self:GetParent()
 if p and not p:IsNull() and (p:HasModifier("modifier_lich_frost_shield") or p:HasModifier("modifier_wc_frozen")) then return 0 end
 return 1
end
function life:OnManaGained(e)
 if not IsServer() or self.adjust or e.unit~=self:GetParent() then return end
 if e.gain and e.gain>0 then
  self.allowHeal=true
  e.unit:Heal(e.gain,nil)
  self.allowHeal=nil
 end
end
function I.sync(m,e,h,on)
 h=h or (m and m.h)
 on=on or (m and m.on)
 if not X.valid(h) then return end
 if not on or on[4]~=1 then
  h:RemoveModifierByName("modifier_wc_blue")
  return
 end
 if X.live(h) and not h:HasModifier("modifier_wc_blue") then
  R.buff(h,h,"blue",-1,nil)
 end
end
function I.cleanup(m)
 local h=m and m.h
 if X.valid(h) then h:RemoveModifierByName("modifier_wc_blue") end
end
function I.tick(m,e,h,on)
 if not on or on[4]~=1 then if X.valid(h) then h:RemoveModifierByName("modifier_wc_blue") end return end
 if not X.live(h) then return end
 local b=h:FindModifierByName("modifier_wc_blue") or R.buff(h,h,"blue",-1,nil)
 if not b then return end
 local maxHp=h:GetMaxHealth()
 if maxHp and maxHp>0 then
  b.adjust=true
  h:SetMana(h:GetMaxMana()*h:GetHealth()/maxHp)
  b.adjust=nil
 end
end
function I.cast(m,e,h,on)
 if not e or e.unit~=h or not on or on[4]~=1 or not X.live(h) or not e.ability or e.ability:GetAbilityName()=="wc_exit" then return end
 local rawCost=e.ability:GetManaCost(math.max(0,e.ability:GetLevel()-1))
 if rawCost>0 then
  if e.ability:IsItem() then
   h:SetHealth(math.max(1,math.floor(h:GetHealth()-math.min(rawCost,math.max(0,h:GetHealth()-1)))))
  else
   h:SetHealth(math.max(1,math.floor(h:GetHealth()*(1-cfg.lich.cost))))
  end
 end
end
function I.hurt(m,e,h,on)
 if on and on[4]==1 and e and e.attacker==h and X.valid(e.unit) and e.unit.winterFoe and X.valid(e.inflictor) and not e.inflictor:IsItem() and X.live(h) and e.damage and e.damage>0 then
  local b=h:FindModifierByName("modifier_wc_blue")
  if b then b.allowHeal=true end
  h:Heal(e.damage*cfg.lich.leech,e.inflictor)
  if b then b.allowHeal=nil end
 end
end
function I.status(m,e,h,on)
 h=h or (m and m.h)
 on=on or (m and m.on)
 if on and on[4]==1 and X.valid(h) and not h.wcOrbit then
  local hp=math.floor(h:GetHealth())
  local maxHp=math.floor(h:GetMaxHealth())
  local cost=hp-math.max(1,math.floor(hp*(1-cfg.lich.cost)))
  return "MP "..hp.."/"..maxHp.." · стоимость "..cost
 end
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
 local s=m.son
 if X.valid(s) and s.FindAbilityByName then
  local rot=s:FindAbilityByName("pudge_rot")
  if rot and rot.GetToggleState and rot.ToggleAbility and rot:GetToggleState() then
   rot:ToggleAbility()
  end
  if s.StopSound then s:StopSound("Hero_Pudge.Rot") end
  if s.RemoveModifierByName then s:RemoveModifierByName("modifier_pudge_rot") end
 end
 local A=require("winter.arena")
 if m.son and A.unregisterCombatAlly then A.unregisterCombatAlly(m.son) end
 if m.sonAI then m.sonAI:reset(nil) m.sonAI=nil end
 for _,v in ipairs(m.toys or {}) do X.remove(v) end
 X.remove(m.son) m.son=nil m.toys=nil m.sonHookSwap=nil m.sonDue=nil m.nextSon=nil
 m.lastFatherCast=nil m.lastFatherHookAt=nil m.lastFatherHookTarget=nil m.lastFatherReverseHook=nil
 m.lastFatherRotAt=nil m.lastFatherDismemberAt=nil m.lastFatherDismemberTarget=nil m.lastFatherFleshHeapAt=nil
end
local keys={"pudge_meat_hook","pudge_rot","pudge_flesh_heap","pudge_dismember"}
local function syncSonHook(m,s,h,wantAlt)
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
 if on[4]==0 then if m.son then P.cleanup(m) end return end
 local t=X.now()
 if t<(m.nextSon or 0) then return end
 m.nextSon=t+PJ.cfg.evalInterval
 if not X.valid(m.son) then
  if not X.live(h) then return end
  local spawnPos=GetGroundPosition(h:GetAbsOrigin()+RandomVector(220),h)
  local s=CreateUnitByName("npc_dota_hero_pudge",spawnPos,true,h,h,h:GetTeamNumber())
  if not X.valid(s) then return end
  s.wcSon=true s.wcAutonomousAlly=true m.son=s m.toys={} m.sonHookSwap=false
  -- Autonomous ally per KB §3.3.1: do NOT grant direct player manual control!
  s:SetOwner(h)
  s:SetIdleAcquire(false)
  s:SetOriginalModel(X.models.son) s:SetModel(X.models.son) s:SetModelScale(.67)
  for _,k in ipairs(pieces) do
   local part=X.prop("toy"..k,s:GetAbsOrigin(),.67)
   if X.valid(part) then m.toys[#m.toys+1]=part part:FollowEntity(s,true) end
  end
  m.sonAI=PJ.createAI()
  local A=require("winter.arena")
  if A.registerCombatAlly then A.registerCombatAlly(s) end
  X.log("PUDGE_JUNIOR_SPAWN",h,s,spawnPos)
 end
 local s=m.son
 if not X.live(s) then
  if s.StopSound then s:StopSound("Hero_Pudge.Rot") end
  if m.sonAI and m.sonAI.current then m.sonAI:_stopCurrent(nil,"dead") end
  m.sonDue=m.sonDue or t+cfg.son.respawn
  if t>=m.sonDue and X.live(h) then
   -- Respawn preserves Pudge Junior's own inventory/items per KB §3.3.1
   s:RespawnHero(false,false)
   FindClearSpaceForUnit(s,GetGroundPosition(h:GetAbsOrigin()+RandomVector(220),h),true)
   m.sonDue=nil
   if m.sonAI then m.sonAI:reset(nil) end
   X.log("PUDGE_JUNIOR_RESPAWN",h,s)
  end
  return
 end
 -- R7 §17.3.3: Sync father's actual hero level AND strictly only learned abilities (level 0 if unlearned!)
 if s.HeroLevelUp and h.GetLevel then
  while s:GetLevel()<h:GetLevel() do s:HeroLevelUp(false) end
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
 if s:IsStunned() or s:IsHexed() or s:HasModifier("modifier_wc_flight") or s:IsCurrentlyHorizontalMotionControlled() or s:IsCurrentlyVerticalMotionControlled() then return end
 local ctx=PJ.perceive(m,s,h,m.sonAI)
 m.sonAI:step(ctx)
end
function P.cast(m,e,h,on)
 if on[4]~=1 or e.unit~=h or not X.live(m.son) or not e.ability then return end
 local k=e.ability:GetAbilityName()
 local u=e.target or (e.ability.GetCursorTarget and e.ability:GetCursorTarget())
 local isRev=(k=="wc_reverse_hook" and e.ability.ShouldAltCast and e.ability:ShouldAltCast()) or false
 P.recordFatherCast(m,k,u,isRev)
end
end