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
 if p and not p:IsNull() and (p:HasModifier("modifier_lich_frost_shield") or p:HasModifier("modifier_wc_embrace")) then return 0 end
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
function I.tick(m,e,h,on)
 if on[4]~=1 then h:RemoveModifierByName("modifier_wc_blue") return end
 if not X.live(h) then return end
 local b=h:FindModifierByName("modifier_wc_blue") or R.buff(h,h,"blue",-1,nil)
 if not b then return end
 b.adjust=true
 h:SetMana(h:GetMaxMana()*h:GetHealth()/h:GetMaxHealth())
 b.adjust=nil
end
function I.cast(m,e,h,on)
 if e.unit~=h or on[4]~=1 or not X.live(h) or e.ability:GetAbilityName()=="wc_exit" then return end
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
 if on[4]==1 and e.attacker==h and e.unit.winterFoe and X.valid(e.inflictor) and not e.inflictor:IsItem() and X.live(h) then
  local b=h:FindModifierByName("modifier_wc_blue")
  if b then b.allowHeal=true end
  h:Heal(e.damage*cfg.lich.leech,e.inflictor)
  if b then b.allowHeal=nil end
 end
end
function I.status(m,e,h,on)
 if on[4]==1 and not h.wcOrbit then return "MP "..h:GetHealth().." / "..h:GetMaxHealth() end
end
local PJ=require("winter.ai.pudge_junior_ai")
X.models.son="models/heroes/pudge_cute/pudge_cute.vmdl"
local pieces={"arms","costume","hair","hook","offhand","weapon"}
for _,k in ipairs(pieces) do X.models["toy"..k]="models/heroes/pudge_cute/pudge_cute_"..k..".vmdl" end
function P.getAI(m)
 return m and m.sonAI or nil
end
function P.cleanup(m)
 local A=require("winter.arena")
 if m.son and A.unregisterCombatAlly then A.unregisterCombatAlly(m.son) end
 if m.sonAI then m.sonAI:reset(nil) m.sonAI=nil end
 for _,v in ipairs(m.toys or {}) do X.remove(v) end
 X.remove(m.son) m.son=nil m.toys=nil
end
local keys={"pudge_meat_hook","pudge_rot","pudge_flesh_heap","pudge_dismember"}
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
  s.wcSon=true s.wcAutonomousAlly=true m.son=s m.toys={}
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
   a:SetActivated(wantLvl>0)
  end
 end
 -- Sync father Gift 1 (wc_reverse_hook) onto Pudge Junior ONLY if father learned Hook and has Gift 1.
 local hookO=h:FindAbilityByName("pudge_meat_hook")
 if on[1]==1 and hookO and hookO:GetLevel()>0 then
  local fo=h:FindAbilityByName("wc_reverse_hook")
  local sa=s:FindAbilityByName("wc_reverse_hook") or s:AddAbility("wc_reverse_hook")
  if fo and sa then
   if sa:GetLevel()~=hookO:GetLevel() then sa:SetLevel(hookO:GetLevel()) end
   sa:SetHidden(false) sa:SetActivated(true)
  end
 else
  local sa=s:FindAbilityByName("wc_reverse_hook")
  if sa then sa:SetLevel(0) sa:SetHidden(true) sa:SetActivated(false) end
 end
 if not m.sonAI then m.sonAI=PJ.createAI() end
 if s:IsStunned() or s:IsHexed() or s:HasModifier("modifier_wc_flight") or s:IsCurrentlyHorizontalMotionControlled() or s:IsCurrentlyVerticalMotionControlled() then return end
 local ctx=PJ.perceive(m,s,h,m.sonAI)
 m.sonAI:step(ctx)
end
function P.cast(m,e,h,on)
 if on[4]~=1 or e.unit~=h or not X.live(m.son) then return end
 local k=e.ability:GetAbilityName()
 local u=e.target or e.ability:GetCursorTarget()
 if k=="pudge_meat_hook" or k=="wc_reverse_hook" then
  -- Record father's Hook as a situational signal so Pudge Junior's Utility AI can take a clear parallel lane
  -- instead of blindly hooking into father's back (KB §3.3.1)
  m.lastFatherHookAt=X.now()
  m.lastFatherHookTarget=u
  m.lastFatherReverseHook=(k=="wc_reverse_hook" and e.ability.ShouldAltCast and e.ability:ShouldAltCast()) or false
 end
end
end