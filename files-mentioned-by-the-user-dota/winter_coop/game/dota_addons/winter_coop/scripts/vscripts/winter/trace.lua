local T={on=false,seq=0}
local function label(u)
 if not u or u:IsNull() then return "-" end
 return u:GetAbilityName().."#"..u:entindex()
end
local function unit(u)
 if not u or u:IsNull() then return "-" end
 return u:GetUnitName().."#"..u:entindex()
end
local function write(kind,...)
 T.seq=T.seq+1
 local out={string.format("[WC] t=%.3f n=%d %s",GameRules:GetGameTime(),T.seq,kind)}
 for i=1,select("#",...) do out[#out+1]=tostring((select(i,...))) end
 print(table.concat(out," "))
end
local function safe(f,...)
 local ok,err=pcall(f,...)
 if not ok and err~=T.last then T.last=err write("ERROR",err) end
end
function T.note(kind,...) safe(write,kind,...) end
function T.event(kind,h,u,...)
 if T.on then safe(function(...) write(kind,unit(h),"->",unit(u),...) end,...) end
end
function T.snapshot(h)
 safe(function()
  write("STATE",unit(h),"hp",h:GetHealth(),"mana",h:GetMana(),"gold",h:GetGold(),"pos",h:GetAbsOrigin())
  for _,m in ipairs(h:FindAllModifiers()) do write("ACTIVE",unit(h),m:GetName(),m:GetStackCount(),m:GetRemainingTime()) end
 end)
end
function T.init(mode,team)
 T.team=team
 if mode.SetTrackingProjectileFilter then
  mode:SetTrackingProjectileFilter(function(_,k)
   if require("winter.roster").block(k) then return false end
   local ok,handled=pcall(require("winter.roster").intercept,k)
   if ok and handled then return false end
   if not ok then T.note("ERROR","magnet",handled) end
   if T.on then safe(function()
    local src,dst=k.entindex_source_const,k.entindex_target_const
    write("TRACK_REQUEST",src,dst,k.entindex_ability_const,k.move_speed,k.is_attack)
    if not dst or dst<=0 then return end
    mode:SetContextThink(DoUniqueString("wc_probe"),function()
     if not T.on then return end
     safe(function()
      local u=EntIndexToHScript(dst)
      if not u or u:IsNull() or not u.GetIncomingTrackingProjectiles then return end
      for _,p in pairs(u:GetIncomingTrackingProjectiles() or {}) do
       if p.caster and not p.caster:IsNull() and p.caster:entindex()==src then
        write("IN_FLIGHT",src,dst,p.handle,p.location)
       end
      end
     end)
    end,.03)
   end) end
   return true
  end,T)
 end
end

modifier_wc_trace=class({})
local M=modifier_wc_trace
function M:IsHidden() return true end
function M:IsPurgable() return false end
function M:RemoveOnDeath() return false end
function M:OnCreated()
 if IsServer() then self:StartIntervalThink(.1) end
end
function M:OnIntervalThink()
 if not T.on then self.prev=nil return end
 safe(function()
  local h=self:GetParent()
  local p=h:GetAbsOrigin()
  if self.prev and (h:IsCurrentlyHorizontalMotionControlled() or h:IsCurrentlyVerticalMotionControlled() or (p-self.prev):Length2D()>150) then
   write("MOTION_SAMPLE",unit(h),self.prev,p)
  end
  self.prev=p
 end)
end
function M:DeclareFunctions()
 return {MODIFIER_EVENT_ON_ABILITY_EXECUTED,MODIFIER_EVENT_ON_SPENT_MANA,MODIFIER_EVENT_ON_TAKEDAMAGE,MODIFIER_EVENT_ON_MODIFIER_ADDED,MODIFIER_EVENT_ON_ATTACK,MODIFIER_EVENT_ON_DEATH}
end
local function observe(self,fn,e)
 if not T.on or not IsServer() then return end
 for _,h in pairs(T.team) do
  if not h:IsNull() then
   if h==self:GetParent() then safe(fn,e) end
   return
  end
 end
end
function M:OnAbilityExecuted(e)
 observe(self,function(k) write("CAST",unit(k.unit),label(k.ability),"target",unit(k.target),"point",k.target_points and k.target_points[1],"hp",k.unit:GetHealth(),"mana",k.unit:GetMana()) end,e)
end
function M:OnSpentMana(e)
 observe(self,function(k) write("MANA",unit(k.unit),label(k.ability),"spent",k.cost,"left",k.unit:GetMana()) end,e)
end
function M:OnTakeDamage(e)
 observe(self,function(k) write("DAMAGE",unit(k.attacker),unit(k.unit),label(k.inflictor),"raw",k.original_damage,"actual",k.damage,"hp",k.unit:GetHealth(),"type",k.damage_type) end,e)
end
function M:OnAttack(e)
 observe(self,function(k) write("ATTACK",unit(k.attacker),unit(k.target),k.record) end,e)
end
function M:OnDeath(e)
 observe(self,function(k) write("DEATH",unit(k.unit),"by",unit(k.attacker)) end,e)
end
function M:OnModifierAdded(e)
 observe(self,function(k)
  local m=k.added_buff
  if m and not m:IsNull() then write("MOD",unit(m:GetCaster()),unit(m:GetParent()),m:GetName(),m:GetDuration()) end
 end,e)
end
return T

