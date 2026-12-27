local X=require("winter.pack_common")
local S=require("winter.pack_sven")
local B=require("winter.pack_tech")
local P=require("winter.pack_beast")
local W={}
local C=X.cfg
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or type(pid)~="number" or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 return (okV and type(val)=="number") and val or 0
end
local function getOrig(self)
 local c=self and self.GetCaster and self:GetCaster()
 if not c or (c.IsNull and c:IsNull()) or not c.FindAbilityByName or not self.GetAbilityName then return nil end
 local name=self:GetAbilityName()
 if type(name)~="string" or #name<=3 then return nil end
 return c:FindAbilityByName(name:sub(4))
end
local function origNum(self,method,i)
 if not IsServer or IsServer() then
  local o=getOrig(self)
  if o and type(o[method])=="function" then
   local v=o[method](o,i)
   if type(v)=="number" then return v end
  end
 end
 if self and self.BaseClass and type(self.BaseClass[method])=="function" then
  local v=self.BaseClass[method](self,i)
  if type(v)=="number" then return v end
 end
 return nil
end
local function sfCooldown(self,key,i)
 local base=origNum(self,"GetCooldown",i) or 0
 if base<=0 then return 0 end
 local c=self and self.GetCaster and self:GetCaster() or nil
 return math.max(0.1,base+sfStat(c,key))
end
local slots={
 sven={[1]="sven_storm_bolt"},
 techies={"techies_sticky_bomb","techies_reactive_tazer","techies_suicide"},
 primal_beast={[2]="primal_beast_trample",[3]="primal_beast_rock_throw",[4]="primal_beast_pulverize"}
}
local actions={sven_storm_bolt=S.bolt,techies_reactive_tazer=B.tazer,techies_suicide=B.jump,primal_beast_trample=P.leap,primal_beast_rock_throw=P.throw}
local function define(k,i)
 local cl=class({})
 _G["wc_"..k]=cl
 if actions[k] then
  function cl:OnSpellStart()
   local h=self:GetCaster()
   X.log("GIFT_CAST",h,self:GetCursorTarget(),i,k,self:GetCursorPosition())
   local ok,err=pcall(actions[k],self)
   if not ok then print("[WC] ERROR "..k.." "..tostring(err)) error(err,0) end
  end
 end
 if k=="sven_storm_bolt" then
  function cl:OnProjectileHitHandle(u,p,id)
   if self.links and self.links[id] then self.links[id](u,p) end
   return true
  end
  function cl:GetAOERadius() local o=getOrig(self) return (o and type(o.GetSpecialValueFor)=="function" and o:GetSpecialValueFor("bolt_aoe")) or 0 end
  function cl:GetCastRange(p,u) local o=getOrig(self) local v=(o and type(o.GetCastRange)=="function") and o:GetCastRange(p,u) or nil if type(v)=="number" and v>0 then return v end local bc=self and self.BaseClass and type(self.BaseClass.GetCastRange)=="function" and self.BaseClass.GetCastRange(self,p,u) or nil if type(bc)=="number" and bc>0 then return bc end local c=self and self.GetCaster and self:GetCaster() or nil return (c and (not c.IsNull or not c:IsNull()) and type(c.HasScepter)=="function" and c:HasScepter()) and 780 or 600 end
  function cl:GetCooldown(i) return sfCooldown(self,"sven_3",i) end
  function cl:GetManaCost(i) return origNum(self,"GetManaCost",i) or 110 end
 elseif k=="techies_reactive_tazer" then
  function cl:GetCooldown(i) return sfCooldown(self,"techies_6",i) end
 elseif k=="techies_suicide" then
  function cl:GetManaCost()
   local c=self and self.GetCaster and self:GetCaster() or nil
   if not c or (c.IsNull and c:IsNull()) then return 0 end
   local _,mp=B.cost(c)
   return type(mp)=="number" and mp or 0
  end
  function cl:OnAbilityPhaseStart()
   local h=self and self.GetCaster and self:GetCaster() or nil
   if not h or (h.IsNull and h:IsNull()) then return false end
   local hp=B.cost(h)
   return h:GetHealth()>hp and not h.wcJump
  end
  function cl:OnSpellStart()
   local h=self and self.GetCaster and self:GetCaster() or nil
   if not h or (h.IsNull and h:IsNull()) then return end
   -- First mana payment is performed by the engine.
   X.log("JUMP_START",h,nil,h:GetMana(),self:GetCursorPosition())
   B.jump(self)
  end
  function cl:GetAOERadius() local o=getOrig(self) local c=self and self.GetCaster and self:GetCaster() or nil return ((o and type(o.GetSpecialValueFor)=="function" and o:GetSpecialValueFor("radius")) or 0)+sfStat(c,"techies_9") end
 elseif k=="primal_beast_trample" then
  function cl:GetAOERadius() local o=getOrig(self) return (o and type(o.GetSpecialValueFor)=="function" and o:GetSpecialValueFor("effect_radius")) or 0 end
  function cl:GetCooldown(i) return sfCooldown(self,"primal_beast_8",i) end
  function cl:GetCastRange(p,u) local c=self and self.GetCaster and self:GetCaster() or nil return C.primal_beast.leap+sfStat(c,"primal_beast_9") end
 elseif k=="primal_beast_rock_throw" then
  function cl:GetCastRange() return C.primal_beast.range end
 end
end
for _,list in pairs(slots) do for i,k in pairs(list) do define(k,i) end end
function W.sync(m)
 local list=slots[m.kind]
 if not list then return end
 local h=m.h
 m.swapped=m.swapped or {}
 for i,k in pairs(list) do
  local orig=h:FindAbilityByName(k)
  local shard=k=="primal_beast_rock_throw"
  local hasShard=shard
  local enabled=m.on[i]==1 
  local name="wc_"..k
  if orig and enabled and m.swapped[i] then
   local copy=h:FindAbilityByName(name)
   if copy and copy:GetLevel()>orig:GetLevel() then orig:SetLevel(copy:GetLevel()) end
  end
  if orig and enabled~=(m.swapped[i] or false) then
   local copy=h:FindAbilityByName(name) or h:AddAbility(name)
   if copy then
    local prev,nextAbility=orig,copy
    if not enabled then prev,nextAbility=copy,orig end
    nextAbility:SetLevel(math.max(prev:GetLevel(),shard and 1 or 0))
    if enabled and orig:GetLevel()<nextAbility:GetLevel() then orig:SetLevel(nextAbility:GetLevel()) end
    local remaining=prev:GetCooldownTimeRemaining()
    h:SwapAbilities(k,name,not enabled,enabled)
    prev:SetHidden(true) nextAbility:SetHidden(shard and not enabled and not hasShard)
    nextAbility:EndCooldown()
    if remaining>0 then nextAbility:StartCooldown(remaining) end
    m.swapped[i]=enabled
    X.log("SWAP",h,nil,k,enabled,nextAbility:GetLevel())
   end
  end
 end
end
function W.tick(m)
 if not X.live(m.h) then return end
 if m.kind=="sven" then S.tick(m) end
end
function W.cleanup(m)
 if not m then return end
 if m.kind=="primal_beast" and P.cleanup then P.cleanup(m) end
end
function W.attack(m,e)
 if m:has("techies",1) and e.attacker==m.h then B.launch(m,e) end
end
function W.landed(m,e)
 if m:has("techies",1) then B.attach(m,e)
 elseif m:has("sven",2) then S.wave(m,e)
 elseif m:has("primal_beast",4) and e.target and e.target.winterFoe then P.slam(m,e.target) end
end
function W.init(team)
 for _,k in ipairs({"flight","target","training","sticky_visual","passenger","sven_anchor"}) do LinkLuaModifier("modifier_wc_"..k,"wc_pack",LUA_MODIFIER_MOTION_NONE) end
 CustomGameEventManager:RegisterListener("wc_cursor",function(_,args)
  if not args or not team then return end
  local h=team[args.PlayerID]
  if not X.live(h) then return end
  local x,y=tonumber(args.x),tonumber(args.y)
  if not (x and y and math.abs(x)<16000 and math.abs(y)<16000) then return end
  local s=h.wcJump
  if s and args.token==s.id then
   s.dest=Vector(x,y,h:GetAbsOrigin().z) s.aimed=true
  elseif h.wcDrowAim and args.token==h.wcDrowAim.token then
   h.wcDrowAim.targetPos=Vector(x,y,h:GetAbsOrigin().z)
   h.wcDrowAim.updatedAt=X.now()
  end
 end)
end
modifier_wc_flight=class({})
function modifier_wc_flight:IsHidden() return true end
function modifier_wc_flight:IsPurgable() return false end
function modifier_wc_flight:CheckState()
 return {[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true}
end
modifier_wc_training=class({})
function modifier_wc_training:IsPurgable() return false end
function modifier_wc_training:GetTexture() return "sven_gods_strength" end
function modifier_wc_training:DeclareFunctions() return {MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE} end
function modifier_wc_training:GetModifierPreAttack_BonusDamage() return self:GetStackCount()*C.sven.bonus end
modifier_wc_target=class({})
function modifier_wc_target:IsPurgable() return false end
function modifier_wc_target:CheckState() return {[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true} end
function modifier_wc_target:DeclareFunctions() return {MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,MODIFIER_EVENT_ON_ATTACK_LANDED} end
function modifier_wc_target:GetModifierIncomingDamage_Percentage() return -100 end
function modifier_wc_target:OnAttackLanded(e)
 if not IsServer() or e.target~=self:GetParent() or not e.attacker or not e.attacker.IsRealHero or not e.attacker:IsRealHero() or e.attacker:IsIllusion() or e.attacker:GetTeamNumber()~=DOTA_TEAM_GOODGUYS then return end
 local u,h=e.target,e.attacker
 if not X.live(u) then return end
 local buff=h:AddNewModifier(h,nil,"modifier_wc_training",{duration=C.sven.bonusLife})
 buff:IncrementStackCount()
 X.pop("buff",nil,nil,h) h:EmitSound("Hero_Sven.GreatCleave")
 X.log("TRAIN",h,u,buff:GetStackCount(),u:GetHealth()-1)
 if u:GetHealth()<=1 then u:ForceKill(false) else u:SetHealth(u:GetHealth()-1) end
end
modifier_wc_passenger=class({})
function modifier_wc_passenger:IsPurgable() return false end
function modifier_wc_passenger:GetTexture() return "primal_beast_trample" end
function modifier_wc_passenger:CheckState()
 return {[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true}
end
modifier_wc_sticky_visual=class({})
function modifier_wc_sticky_visual:IsPurgable() return false end
function modifier_wc_sticky_visual:IsHidden() return true end
function modifier_wc_sticky_visual:CheckState()
 return {[MODIFIER_STATE_UNSELECTABLE]=true,[MODIFIER_STATE_INVULNERABLE]=true,
 [MODIFIER_STATE_NO_HEALTH_BAR]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,
 [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true,[MODIFIER_STATE_UNTARGETABLE]=true,
 [MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_COMMAND_RESTRICTED]=true}
end
modifier_wc_sven_anchor=class({})
function modifier_wc_sven_anchor:IsPurgable() return false end
function modifier_wc_sven_anchor:IsHidden() return true end
function modifier_wc_sven_anchor:CheckState()
 return {[MODIFIER_STATE_UNSELECTABLE]=true,[MODIFIER_STATE_INVULNERABLE]=true,
 [MODIFIER_STATE_NO_HEALTH_BAR]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,
 [MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true,[MODIFIER_STATE_UNTARGETABLE]=true,
 [MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_COMMAND_RESTRICTED]=true}
end
return W

