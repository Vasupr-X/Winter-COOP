local X=require("winter.pack_common")
local C=require("winter.complex_cfg").drink
local P={items={"item_dark_carnival_health_potion","item_dark_carnival_mana_potion"}}
X.models.drink1="models/props_gameplay/bottle_rejuvenation.vmdl"
X.models.drink2="models/props_gameplay/bottle_mango001.vmdl"
local function apply(u,k)
 if k==1 then u:Heal(u:GetMaxHealth()*C.restore,nil)
 elseif k==2 then u:GiveMana(u:GetMaxMana()*C.restore)
 elseif k==3 then u:AddNewModifier(u,nil,"modifier_wc_tipsy",{duration=C.time})
 else
  local n=0
  X.timer(u,1,function()
   if not X.live(u) then return end
   u:Heal(u:GetMaxHealth()*C.regen,nil) u:GiveMana(u:GetMaxMana()*C.regen)
   n=n+1 if n<C.time then return 1 end
  end)
 end
 X.pop("healJ",nil,nil,u) X.log("DRINK",u,nil,k)
end
function P.drop(h,p)
 local roll=RandomInt(1,100) local k=1
 while k<4 and roll>C.weights[k] do roll=roll-C.weights[k] k=k+1 end
 local q=X.safe(h,p,p+RandomVector(220))
 local obj=X.prop(k%2==1 and "drink1" or "drink2",q,1.3)
 if not X.valid(obj) then return end
 local fx=X.particle(k>2 and "brewpop" or "ring",q,78)
 local target local t=X.now()
 X.timer(h,.3,function()
  if not X.valid(obj) or X.now()-t>180 then return end
  if not X.live(target) then
   target=nil
   for _,u in ipairs(X.all(h,q,C.pull,true)) do
    if u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber()==h:GetTeamNumber() and not u.wcLab then target=u break end
   end
  end
  if not target then return .1 end
  local delta=target:GetAbsOrigin()-q
  if delta:Length2D()<30 then apply(target,k) return end
  q=q+delta:Normalized()*C.speed*.03
  obj:SetAbsOrigin(q+Vector(0,0,45)) ParticleManager:SetParticleControl(fx,0,q)
  return .03
 end,function() X.cut(fx) X.remove(obj) end)
 X.log("POTION",h,nil,k,q)
 return obj
end
return P