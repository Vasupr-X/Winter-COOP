local X=require("winter.pack_common")
local C=require("winter.second_cfg").lycan
local L={}
local function own(h,u)
 return X.live(u) and not u.wcGhost and (u:GetUnitName():find("^npc_dota_lycan_wolf%d+$") or u:GetUnitName()=="npc_dota_lycan_spirit_wolf") and u:GetTeamNumber()==h:GetTeamNumber()
  and u:GetPlayerOwnerID()==h:GetPlayerOwnerID() and not u:IsIllusion() and not u.wcSpent
end
L.own=own
function L.wolf(m)
 local h=m.h
 if not m:has("lycan",2) or not X.live(h) then return end
 if own(h,m.sacrifice) then return m.sacrifice end
 for _,u in ipairs(FindUnitsInRadius(h:GetTeamNumber(),h:GetAbsOrigin(),nil,FIND_UNITS_EVERYWHERE,DOTA_UNIT_TARGET_TEAM_FRIENDLY,DOTA_UNIT_TARGET_BASIC,0,FIND_CLOSEST,false)) do
  if own(h,u) then m.sacrifice=u return u end
 end
end
function L.immortal(h)
 local r=h:FindModifierByName("modifier_wc_rage")
 return r and r.origin
end
function L.save(m)
 local h=m.h
 if h:GetHealth()>1 or L.immortal(h) or h:HasModifier("modifier_wc_rescue") or h.wcSavedAt==X.now() then return end
 local u=L.wolf(m)
 if not u then return end
 u.wcSpent=true m.sacrifice=nil
 local p=u:GetAbsOrigin()
 X.pop("wolves",nil,nil,u)
 u:ForceKill(false)
 h:SetHealth(math.max(2,math.floor(h:GetMaxHealth()*C.heal)))
 h.wcSavedAt=X.now()
 X.pop("wolves",nil,nil,h) h:EmitSound("Hero_Lycan.SummonWolves")
 X.log("SACRIFICE",h,u,p,h:GetHealth(),u:IsAlive())
end
local function candidate(h,u)
 return X.live(u) and h~=u and not u.wcInside and not u:IsOutOfGame() and not u:IsInvulnerable()
  and (u.winterFoe or u:IsRealHero()) and not u:IsAttackImmune()
end
modifier_wc_rage=class({})
local R=modifier_wc_rage
function R:IsPurgable() return false end
function R:GetTexture() return "troll_warlord_battle_trance" end
function R:GetEffectName() return X.fx.rage end
function R:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function R:DeclareFunctions() return {MODIFIER_PROPERTY_MIN_HEALTH,MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE,MODIFIER_EVENT_ON_ATTACK_LANDED} end
function R:GetMinHealth() if self.origin then return 1 end end
function R:GetModifierPreAttack_BonusDamage() return C.damage end
function R:CheckState() return {[MODIFIER_STATE_SILENCED]=true,[MODIFIER_STATE_MUTED]=true,[MODIFIER_STATE_TAUNTED]=true} end
function R:OnCreated(k)
 if not IsServer() then return end
 self.origin=k.origin==1 self.epoch=X.epoch
 local h=self:GetParent()
 h:Stop() h:EmitSound("Hero_TrollWarlord.BattleTrance.Cast")
 X.pop("ragecast",nil,nil,h)
 self:StartIntervalThink(.1)
 X.log("RAGE",self:GetCaster(),h,self.origin)
end
function R:OnDestroy()
 if not IsServer() then return end
 local h=self:GetParent()
 h.wcRageUntil=X.now()+C.immune
 h:SetForceAttackTarget(nil)
 if X.live(h) then h:Stop() end
 X.log("RAGE_END",self:GetCaster(),h)
end
function R:spread(u)
 local h=self:GetParent()
 if not candidate(h,u) or u.boss or u:HasModifier("modifier_wc_rage") or (u.wcRageUntil or -100)>X.now() then return end
 if RollPercentage(C.spread) and X.valid(self:GetCaster()) then
  u:AddNewModifier(self:GetCaster(),self:GetAbility(),"modifier_wc_rage",{duration=C.infected,origin=0})
  X.log("INFECT",h,u)
 end
end
function R:OnAttackLanded(e)
 if IsServer() and e.attacker==self:GetParent() then self:spread(e.target) end
end
function R:Drive()
 local h=self:GetParent()
 if self.epoch~=X.epoch or not X.valid(self:GetCaster()) or self:GetCaster().wcGone then self:Destroy() return end
 if h:IsStunned() or h:IsOutOfGame() then return end
 if not candidate(h,self.target) then
  h:SetForceAttackTarget(nil)
  local list={}
  for _,u in ipairs(X.all(h,h:GetAbsOrigin(),C.search,true)) do if candidate(h,u) then table.insert(list,u) end end
  if #list==0 then return end
  self.target=list[RandomInt(1,#list)]
  X.log("RAGE_TARGET",h,self.target)
 end
 local u=self.target
 if u:GetTeamNumber()~=h:GetTeamNumber() then
  h:SetForceAttackTarget(u)
  if h:GetAttackTarget()~=u then h:MoveToTargetToAttack(u) end
  return
 end
 -- Allied targets cannot be ordered as ordinary attack targets above deny HP.
 local p=u:GetAbsOrigin()
 if (p-h:GetAbsOrigin()):Length2D()>h:Script_GetAttackRange()+40 then h:MoveToPosition(p) return end
 if h:IsDisarmed() or X.now()<(self.next or -100) then return end
 self.next=X.now()+h:GetSecondsPerAttack(false)
 h:Stop() h:FaceTowards(p) h:StartGesture(ACT_DOTA_ATTACK)
 local n=h:GetAverageTrueAttackDamage(u)
 local function strike()
  if not X.valid(self) or not X.live(h) or not candidate(h,u) then return end
  X.pop("ragecast",nil,nil,u)
  X.hurt(h,self:GetAbility(),u,n,true)
  self:spread(u)
 end
 if h:IsRangedAttacker() then
  local fx=X.particle("ragecast",h:GetAbsOrigin())
  local start=X.now() local from=h:GetAbsOrigin()
  local d=(from-p):Length2D()/math.max(500,h:GetProjectileSpeed())
  X.timer(h,0,function()
   if not X.live(u) then return end
   local f=math.min(1,(X.now()-start)/math.max(.04,d))
   ParticleManager:SetParticleControl(fx,0,from+(u:GetAbsOrigin()-from)*f+Vector(0,0,80))
   if f<1 then return .025 end
   strike()
  end,function() X.cut(fx) end)
 else strike() end
end
function L.activate(m,manual)
 local h=m.h
 if not m:has("lycan",1) or manual~=C.manual or not X.live(h) or not h:HasModifier("modifier_lycan_shapeshift") or h:HasModifier("modifier_wc_rage") or X.now()<(m.rageAt or -100) then return end
 if not manual and not RollPercentage(C.trigger) then return end
 m.rageAt=X.now()+C.cooldown
 h:AddNewModifier(h,h:FindAbilityByName("lycan_shapeshift"),"modifier_wc_rage",{duration=C.duration,origin=1})
end
function R:OnIntervalThink()
 local h=self:GetParent()
 h.wcRageOrder=true
 local ok,msg=pcall(self.Drive,self)
 if X.valid(h) then h.wcRageOrder=nil end
 if not ok then
  print("[WC] ERROR rage "..tostring(msg))
  if X.valid(self) then self:Destroy() end
 end
end
return L
