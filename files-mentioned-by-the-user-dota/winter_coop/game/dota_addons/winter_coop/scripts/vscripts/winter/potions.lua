local X=require("winter.pack_common")
local C=require("winter.complex_cfg").drink
local P={items={"item_dark_carnival_health_potion","item_dark_carnival_mana_potion"}}
X.models.drink1="models/props_gameplay/bottle_rejuvenation.vmdl"
X.models.drink2="models/props_gameplay/bottle_mango001.vmdl"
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
local function apply(u,k,mult)
 if not X.live(u) then return end
 local eff=math.max(0,tonumber(mult) or 1)
 local isBlue=u.HasModifier and u:HasModifier("modifier_wc_blue")
 if k==1 then
  if isBlue then return end
  u:Heal(u:GetMaxHealth()*C.restore*eff,nil)
 elseif k==2 then
  u:GiveMana(u:GetMaxMana()*C.restore*eff)
  if isBlue and u.FindModifierByName then
   local bm=u:FindModifierByName("modifier_wc_blue")
   if bm and bm.SyncVitalMana then bm:SyncVitalMana() end
  end
 elseif k==3 then u:AddNewModifier(u,nil,"modifier_wc_tipsy",{duration=C.time*eff})
 else
  local n=0
  X.timer(u,1,function()
   if not X.live(u) then return end
   local blueNow=u.HasModifier and u:HasModifier("modifier_wc_blue")
   if not blueNow then
    u:Heal(u:GetMaxHealth()*C.regen*eff,nil)
   end
   u:GiveMana(u:GetMaxMana()*C.regen*eff)
   if blueNow and u.FindModifierByName then
    local bm=u:FindModifierByName("modifier_wc_blue")
    if bm and bm.SyncVitalMana then bm:SyncVitalMana() end
   end
   n=n+1 if n<C.time then return 1 end
  end)
 end
 X.pop("healJ",nil,nil,u) X.log("DRINK",u,nil,k,eff)
end
function P.drop(h,p)
 if not X.valid(h) or not p then return end
 local eff=math.max(0,1+sfStat(h,"brewmaster_8")/100)
 local roll=RandomInt(1,100) local k=1
 while k<4 and roll>C.weights[k] do roll=roll-C.weights[k] k=k+1 end
 local q=X.safe(h,p,p+RandomVector(220))
 local obj=X.prop(k%2==1 and "drink1" or "drink2",q,1.3)
 if not X.valid(obj) then return end
 obj.wcBrewer=h
 obj.wcDrinkMult=eff
 -- UNVERIFIED_L3: brewmaster_barrel_of_ale_glow.vpcf uses CP1/CP2 sequential path + finite InstantaneousEmitter (may fade before 180s).
 -- UNVERIFIED_L3: darkmoon_generic_aoe.vpcf exact CP1..CP4 child semantics pending L3 check.
 local isBrew=k>2
 local fx
 if isBrew then
  fx=X.particle("brewpop",q)
  if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(fx,1,q)
   ParticleManager:SetParticleControl(fx,2,q+Vector(0,0,78))
   ParticleManager:SetParticleControl(fx,3,q)
  end
 else
  fx=X.particle("ring",q,78)
 end
 local target local t=X.now()
 X.timer(h,.3,function()
  if not X.valid(obj) or X.now()-t>180 then return end
  if not X.live(target) then
   target=nil
   for _,u in ipairs(X.all(h,q,C.pull,true)) do
    if u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber()==h:GetTeamNumber() and not u.wcLab and not (u.IsOutOfGame and u:IsOutOfGame()) and not (u.IsInvulnerable and u:IsInvulnerable()) then target=u break end
   end
  end
  if not target then return .1 end
  local delta=target:GetAbsOrigin()-q
  if delta:Length2D()<30 then apply(target,k,eff) return end
  q=q+delta:Normalized()*C.speed*.03
  obj:SetAbsOrigin(q+Vector(0,0,45))
  if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(fx,0,q)
   if isBrew then
    ParticleManager:SetParticleControl(fx,1,q)
    ParticleManager:SetParticleControl(fx,2,q+Vector(0,0,78))
    ParticleManager:SetParticleControl(fx,3,q)
   end
  end
  return .03
 end,function() X.cut(fx) X.remove(obj) end)
 X.log("POTION",h,nil,k,q,eff)
 return obj
end
return P