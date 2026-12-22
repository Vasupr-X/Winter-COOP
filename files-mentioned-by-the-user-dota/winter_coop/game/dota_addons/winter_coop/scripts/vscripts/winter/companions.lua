return function(R)
local X=R.X
local cfg=require("winter.complex_cfg")
local I,P={},{}
R.modules.lich=I R.modules.pudge=P
local life=R.mod("blue",{MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING,MODIFIER_EVENT_ON_MANA_GAINED})
function life:GetTexture() return "lich_frost_nova" end
function life:GetModifierPercentageManacostStacking() return 100 end
function life:OnManaGained(e)
 if not IsServer() or self.adjust or e.unit~=self:GetParent() then return end
 if e.gain and e.gain>0 then e.unit:Heal(e.gain,nil) end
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
  h:Heal(e.damage*cfg.lich.leech,e.inflictor)
 end
end
function I.status(m,e,h,on)
 if on[4]==1 and not h.wcOrbit then return "MP "..h:GetHealth().." / "..h:GetMaxHealth() end
end
X.models.son="models/heroes/pudge_cute/pudge_cute.vmdl"
local pieces={"arms","costume","hair","hook","offhand","weapon"}
for _,k in ipairs(pieces) do X.models["toy"..k]="models/heroes/pudge_cute/pudge_cute_"..k..".vmdl" end
function P.cleanup(m)
 for _,v in ipairs(m.toys or {}) do X.remove(v) end
 X.remove(m.son) m.son=nil m.toys=nil
end
local keys={"pudge_meat_hook","pudge_rot","pudge_flesh_heap","pudge_dismember"}
function P.tick(m,e,h,on)
 if on[4]==0 then if m.son then P.cleanup(m) end return end
 local t=X.now()
 if t<(m.nextSon or 0) then return end
 m.nextSon=t+cfg.son.reaction
 if not X.valid(m.son) then
  if not X.live(h) then return end
  local s=CreateUnitByName("npc_dota_hero_pudge",h:GetAbsOrigin()+RandomVector(150),true,h,h,h:GetTeamNumber())
  if not X.valid(s) then return end
  s.wcSon=true m.son=s m.toys={}
  s:SetOwner(h) s:SetControllableByPlayer(h:GetPlayerOwnerID(),true)
  s:SetOriginalModel(X.models.son) s:SetModel(X.models.son) s:SetModelScale(.67)
  for _,k in ipairs(pieces) do
   local part=X.prop("toy"..k,s:GetAbsOrigin(),.67)
   if X.valid(part) then m.toys[#m.toys+1]=part part:FollowEntity(s,true) end
  end
 end
 local s=m.son
 if not X.live(s) then
  m.sonDue=m.sonDue or t+cfg.son.respawn
  if t>=m.sonDue and X.live(h) then s:RespawnHero(false,false) FindClearSpaceForUnit(s,h:GetAbsOrigin(),true) m.sonDue=nil end
  return
 end
 for _,k in ipairs(keys) do
  local a,o=s:FindAbilityByName(k),h:FindAbilityByName(k)
  if a and o and a:GetLevel()~=o:GetLevel() then a:SetLevel(o:GetLevel()) end
 end
 if not X.live(h) or s:IsChanneling() or s:GetCurrentActiveAbility() or s.wcReverse then return end
 local p=h:GetAbsOrigin() local dist=(s:GetAbsOrigin()-p):Length2D()
 local target=h:GetAttackTarget()
 for _,v in ipairs(X.all(s,s:GetAbsOrigin(),450)) do
  if v.winterFoe and v:IsCastingAbility() and RollPercentage(75) then s:MoveToPosition(s:GetAbsOrigin()+RandomVector(320)) return end
 end
 if s:GetHealthPercent()<20 then s:MoveToPosition(p-h:GetForwardVector()*300)
 elseif dist>750 then s:MoveToPosition(p)
 elseif X.live(target) and target.winterFoe and s:GetAttackTarget()~=target then s:MoveToTargetToAttack(target)
 elseif not X.live(target) and dist>250 then s:MoveToPosition(p) end
end
function P.cast(m,e,h,on)
 if on[4]~=1 or e.unit~=h or not X.live(m.son) then return end
 local k=e.ability:GetAbilityName()
 local s=m.son local u=e.target or e.ability:GetCursorTarget() local p=e.ability:GetCursorPosition()
 local reverse=k=="wc_reverse_hook" and e.ability:ShouldAltCast()
 if k=="wc_reverse_hook" then k="pudge_meat_hook" end
 X.timer(h,cfg.son.reaction,function()
  if not X.live(s) or s~=m.son or s:IsChanneling() then return end
  local a=s:FindAbilityByName(k)
  if not a or a:GetLevel()<1 or not a:IsFullyCastable() then return end
  local id=h:GetPlayerOwnerID()
  if k=="pudge_meat_hook" then
   for _,v in ipairs(X.all(s,p,500)) do if v.winterFoe and v~=u then p=v:GetAbsOrigin() break end end
   if reverse then
    local alt=s:FindAbilityByName("wc_reverse_hook") or s:AddAbility("wc_reverse_hook")
    if alt then alt:SetLevel(a:GetLevel()) alt:SetActivated(true) s.wcForceHook=true a=alt end
   end
   s:CastAbilityOnPosition(p,a,id)
  elseif k=="pudge_dismember" and X.live(u) then s:CastAbilityOnTarget(u,a,id)
  elseif k=="pudge_rot" and a:GetToggleState()~=e.ability:GetToggleState() then a:ToggleAbility()
  elseif k=="pudge_flesh_heap" then s:CastAbilityNoTarget(a,id) end
 end)
end
end