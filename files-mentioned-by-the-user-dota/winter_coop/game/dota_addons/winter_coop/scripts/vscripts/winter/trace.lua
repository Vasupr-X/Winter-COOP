local T={on=false,seq=0,entities={},particles={}}
local function label(u)
 if not u or u:IsNull() then return "-" end
 return u:GetAbilityName().."#"..u:entindex()
end
local function unit(u)
 if not u or u:IsNull() then return "-" end
 return u:GetUnitName().."#"..u:entindex()
end
local function now()
 return GameRules:GetGameTime()
end
local function write(kind,...)
 T.seq=T.seq+1
 local out={string.format("[WC] t=%.3f n=%d %s",now(),T.seq,kind)}
 for i=1,select("#",...) do out[#out+1]=tostring((select(i,...))) end
 print(table.concat(out," "))
end
local function safe(f,...)
 local ok,err=pcall(f,...)
 if not ok and err~=T.last then T.last=err write("ERROR",err) end
end
local function activeGiftList(m)
 if not m or not m.on then return "-","-" end
 local bits=table.concat(m.on)
 local list={}
 for i=1,(m.limit or 4) do
  if m.on[i]==1 then list[#list+1]=tostring(i) end
 end
 return bits,#list>0 and table.concat(list,",") or "none"
end
function T.note(kind,...) safe(write,kind,...) end
function T.event(kind,h,u,...)
 if T.on then safe(function(...) write(kind,unit(h),"->",unit(u),...) end,...) end
end
function T.gifts(h,m)
 safe(function()
  if not h or h:IsNull() then return end
  local Mode=require("winter.mode_cfg")
  local bits,list=activeGiftList(m)
  local scepter=h.HasScepter and (h:HasScepter() and 1 or 0) or 0
  local shard=h:HasModifier("modifier_item_aghanims_shard") and 1 or 0
  write("GIFTS_ACTIVE",unit(h),"mode="..Mode.current,"flags="..bits,"active="..list,"limit="..(m and m.limit or 0),"scepter="..scepter,"shard="..shard)
 end)
end
function T.projectile(kind,src,dst,effect,extra)
 if not T.on then return end
 safe(function()
  write("PROJECTILE",kind,unit(src),"->",unit(dst),tostring(effect or "-"),tostring(extra or ""))
 end)
end
function T.particleCreate(id,key,path,owner,pos,radius)
 if not id then return end
 safe(function()
  T.particles[id]={key=tostring(key or "-"),path=tostring(path or "-"),owner=unit(owner),at=now()}
  if T.on then
   write("PARTICLE_CREATE",id,key,path,owner and unit(owner) or tostring(pos),radius and ("r="..tostring(radius)) or "")
  end
 end)
end
function T.particlePop(id,key,path,owner,pos,radius)
 if not T.on then return end
 safe(function()
  write("PARTICLE_POP",id or -1,key,path,owner and unit(owner) or tostring(pos),radius and ("r="..tostring(radius)) or "")
 end)
end
function T.particleDestroy(id)
 if not id then return end
 safe(function()
  local info=T.particles[id]
  T.particles[id]=nil
  if T.on then
   write("PARTICLE_DESTROY",id,info and info.key or "-",info and string.format("age=%.2f",now()-info.at) or "-")
  end
 end)
end
function T.entityCreate(ent,tag,owner)
 if not ent or ent:IsNull() then return end
 safe(function()
  local idx=ent:entindex()
  local info={ent=ent,tag=tostring(tag or ent:GetClassname()),name=ent.GetUnitName and ent:GetUnitName() or ent:GetClassname(),owner=unit(owner),at=now()}
  T.entities[idx]=info
  if T.on then
   write("ENTITY_CREATE",info.tag,info.name.."#"..idx,"owner="..info.owner)
  end
 end)
end
function T.entityRemove(ent,reason)
 if not ent then return end
 safe(function()
  local valid=not ent:IsNull()
  local idx=valid and ent:entindex() or nil
  local info=idx and T.entities[idx] or nil
  if idx then T.entities[idx]=nil end
  if T.on then
   local name=valid and (ent.GetUnitName and ent:GetUnitName() or ent:GetClassname()) or (info and info.name or "-")
   write("ENTITY_REMOVE",info and info.tag or "-",name.."#"..tostring(idx or "-"),reason or "remove",info and string.format("age=%.2f",now()-info.at) or "-")
  end
 end)
end
function T.auditCleanup(context)
 local liveEnts,staleEnts,liveFx=0,0,0
 safe(function()
  for idx,info in pairs(T.entities) do
   if not info.ent or info.ent:IsNull() then
    T.entities[idx]=nil
    staleEnts=staleEnts+1
   else
    liveEnts=liveEnts+1
    if T.on or context=="manual" then
     write("LEAK_ENTITY",context or "audit",info.tag,info.name.."#"..idx,"owner="..info.owner,string.format("age=%.2f",now()-info.at))
    end
   end
  end
  for id,info in pairs(T.particles) do
   liveFx=liveFx+1
   if T.on or context=="manual" then
    write("LEAK_PARTICLE",context or "audit",id,info.key,info.path,"owner="..info.owner,string.format("age=%.2f",now()-info.at))
   end
  end
  if T.on or context=="manual" then
   write("CLEANUP_AUDIT",context or "audit","live_entities="..liveEnts,"pruned_null="..staleEnts,"live_particles="..liveFx)
  end
 end)
 return liveEnts,liveFx
end
function T.snapshot(h)
 safe(function()
  local Mode=require("winter.mode_cfg")
  local m=h:FindModifierByName("modifier_winter_gifts")
  local bits,list=activeGiftList(m)
  local scepter=h.HasScepter and (h:HasScepter() and 1 or 0) or 0
  local shard=h:HasModifier("modifier_item_aghanims_shard") and 1 or 0
  write("STATE",unit(h),"mode="..Mode.current,"lvl="..h:GetLevel(),"hp="..h:GetHealth().."/"..h:GetMaxHealth(),"mana="..math.floor(h:GetMana()).."/"..math.floor(h:GetMaxMana()),"gold="..h:GetGold(),"scepter="..scepter,"shard="..shard,"gifts="..bits.."("..list..")","pos="..tostring(h:GetAbsOrigin()))
  for _,mod in ipairs(h:FindAllModifiers()) do
   write("ACTIVE",unit(h),mod:GetName(),"stacks="..mod:GetStackCount(),"rem="..string.format("%.2f",mod:GetRemainingTime()),"debuff="..(mod:IsDebuff() and 1 or 0))
  end
  local eCount,pCount=0,0
  for idx,info in pairs(T.entities) do
   if not info.ent or info.ent:IsNull() then T.entities[idx]=nil else eCount=eCount+1 end
  end
  for _ in pairs(T.particles) do pCount=pCount+1 end
  write("TRACKED_TEMP","entities="..eCount,"particles="..pCount)
 end)
end
function T.init(mode,team)
 T.team=team
 if mode.SetTrackingProjectileFilter then
  mode:SetTrackingProjectileFilter(function(_,k)
   if require("winter.roster").block(k) then
    if T.on then safe(write,"TRACK_BLOCKED",k.entindex_source_const,k.entindex_target_const,k.entindex_ability_const) end
    return false
   end
   local ok,handled=pcall(require("winter.roster").intercept,k)
   if ok and handled then
    if T.on then safe(write,"TRACK_INTERCEPTED",k.entindex_source_const,k.entindex_target_const,k.entindex_ability_const) end
    return false
   end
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
  if h and not h:IsNull() then
   if h==self:GetParent() then safe(fn,e) end
   return
  end
 end
end
function M:OnAbilityExecuted(e)
 observe(self,function(k)
  local g=k.unit and not k.unit:IsNull() and k.unit:FindModifierByName("modifier_winter_gifts")
  local bits=g and g.on and table.concat(g.on) or "-"
  write("CAST",unit(k.unit),label(k.ability),"gifts="..bits,"target",unit(k.target),"point",k.target_points and k.target_points[1],"hp",k.unit:GetHealth(),"mana",k.unit:GetMana())
 end,e)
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
  if m and not m:IsNull() then
   write("MOD",unit(m:GetCaster()),unit(m:GetParent()),m:GetName(),"dur",m:GetDuration(),"stacks",m:GetStackCount(),"debuff",m:IsDebuff() and 1 or 0)
  end
 end,e)
end
return T
