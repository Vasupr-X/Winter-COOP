local X=require("winter.pack_common")
local C=require("winter.complex_cfg")
local data=require("winter.catalog")
local L={index={},pairs={},copies={}}
for _,g in ipairs(data.groups) do
 for i=2,#g do L.index[g[i][1]]={hero=g[1],label=g[i][2]} end
end
for id,p in pairs(data.approved) do
 L.pairs[p[1]..":"..p[2]]=id L.pairs[p[2]..":"..p[1]]=id
end
function L.init(R)
 local b=R.mod("exhibit",{},{
  [MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true,
  [MODIFIER_STATE_SILENCED]=true,[MODIFIER_STATE_MUTED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,
  [MODIFIER_STATE_PASSIVES_DISABLED]=true,[MODIFIER_STATE_COMMAND_RESTRICTED]=true})
 function b:IsHidden() return true end
end
function L.populate(m)
 if not C.lab or not require("winter.mode_cfg").cfg().rubickLab or not m.arena or not m.arena.center or L.busy or L.ready then return end
 L.busy=true
 local center=m.arena.center
 local function group(row)
  local g=data.groups[row]
  if not g then L.ready=true L.busy=nil return end
  local name="npc_dota_hero_"..g[1]
  PrecacheUnitByNameAsync(name,function()
   local x=((row-1)%4-1.5)*1040
   local y=1550+math.floor((row-1)/4)*408
   for i=2,#g do
    local p=GetGroundPosition(center+Vector(x+(i-(#g+2)/2)*238,y,0),nil)
    local k=g[i][1]
    local u=CreateUnitByName(name,p,false,nil,nil,DOTA_TEAM_GOODGUYS)
    if X.valid(u) then
     u.wcLab=k L.copies[u]=k
     require("winter.trace").entityCreate(u,"rubick_lab:"..k,nil)
     u:SetForwardVector(Vector(0,-1,0))
     u:SetIdleAcquire(false) u:SetAcquisitionRange(0)
     u:SetBaseDamageMin(0) u:SetBaseDamageMax(0) u:SetDeathXP(0)
     u:AddNewModifier(u,nil,"modifier_wc_exhibit",{})
     for j=0,23 do local a=u:GetAbilityByIndex(j) if a then a:SetActivated(false) end end
     u:SetCustomHealthLabel(g[i][2],120,235,255)
    end
   end
   group(row+1)
  end,-1)
 end
 group(1)
end
local function slot(h,i)
 local name="rubick_empty"..i
 return h:FindAbilityByName(name) or h:AddAbility(name)
end
local function clear(m)
 local h=m.h
 for i,a in pairs(m.books or {}) do
  if X.valid(a) then
   local blank=slot(h,i)
   if blank then h:SwapAbilities(a:GetAbilityName(),blank:GetAbilityName(),false,true) blank:SetHidden(false) end
   a:SetHidden(true) a:SetActivated(false)
  end
 end
 m.books={} m.stolen=nil m.recipe=nil m.combo=nil m.fusion=nil
end
function L.reset(m)
 local h=m.h
 clear(m)
 for k in pairs(m.learned or {}) do
  local a=h:FindAbilityByName(k)
  if a then a:EndCooldown() h:RemoveAbility(k) end
 end
 m.learned={} m.pick={} m.note=nil
 local a=h:FindAbilityByName("wc_borrow") if a then a:EndCooldown() end
end
function L.take(m,u,src)
 local h=m.h
 local key=L.copies[u] or (X.valid(src) and src:GetAbilityName())
 if not L.index[key] then m.note="Not in catalog" return end
 local a=h:FindAbilityByName(key) or h:AddAbility(key)
 if not a then m.note="Unavailable: "..key return end
 m.learned=m.learned or {} m.learned[key]=true
 a:SetStolen(true)
 a:SetLevel(L.copies[u] and math.max(1,a:GetMaxLevel()) or math.max(1,src:GetLevel()))
 local q=m.pick or {} m.pick=q
 for i=#q,1,-1 do if q[i]==key then table.remove(q,i) end end
 if #q==2 then table.remove(q,1) end
 q[#q+1]=key
 clear(m)
 local id=#q==2 and m.on[4]==1 and L.pairs[q[1]..":"..q[2]]
 local plan=id and require("winter.synthesis").supported[id] and data.approved[id]
 m.note=nil
 if plan then
  m.recipe=id
  m.combo=h:FindAbilityByName(plan[2])
  m.combo:SetHidden(true) m.combo:SetActivated(false)
  m.note=id.." "..L.index[plan[1]].label.." + "..L.index[plan[2]].label
 elseif #q==2 and m.on[4]==1 and L.index[q[1]].hero~=L.index[q[2]].hero then
  m.note=(id or "Pair").." / pending"
 end
 local primary=plan and plan[1]
 if id=="R1947" then
  local o=h:FindAbilityByName(primary)
  o:SetHidden(true) o:SetActivated(false)
  primary="wc_frozen_sleep"
  local a=h:FindAbilityByName(primary) or h:AddAbility(primary)
  a:SetLevel(o:GetLevel()) m.learned[primary]=true
 end
 for i,k in ipairs(plan and {primary} or q) do
  local blank=slot(h,i) local spell=h:FindAbilityByName(k)
  if blank and spell then
   h:SwapAbilities(blank:GetAbilityName(),k,false,true)
   blank:SetHidden(true) spell:SetHidden(false) spell:SetActivated(true)
   m.books[i]=spell
  end
 end
 m.stolen=m.books[1]
 X.log("BORROW",h,u,key,m.recipe or "-")
end
return L