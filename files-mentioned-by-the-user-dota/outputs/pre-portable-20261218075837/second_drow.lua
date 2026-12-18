local X=require("winter.pack_common")
local C=require("winter.second_cfg").drow_ranger
local D={}
function D.bonus(h) return math.min(C.cap,(100-h:GetHealthPercent())*C.ratio) end
modifier_wc_arrows=class({})
function modifier_wc_arrows:IsDebuff() return true end
function modifier_wc_arrows:GetTexture() return "drow_ranger_frost_arrows" end
modifier_wc_bite_ice=class({})
function modifier_wc_bite_ice:GetTexture() return "crystal_maiden_frostbite" end
function modifier_wc_bite_ice:CheckState() return {[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true} end
function modifier_wc_bite_ice:GetEffectName() return X.fx.frostbite end
function modifier_wc_bite_ice:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
function D.stack(m,u)
 if not m:has("drow_ranger",1) or not X.live(u) or u:IsMagicImmune() then return end
 local h=m.h local a=h:FindAbilityByName("drow_ranger_frost_arrows")
 local b=u:AddNewModifier(h,a,"modifier_wc_arrows",{duration=C.life})
 if not b then return end
 b:IncrementStackCount()
 X.log("ICE_STACK",h,u,b:GetStackCount())
 if b:GetStackCount()>=C.stacks then
  b:Destroy()
  u:AddNewModifier(h,a,"modifier_wc_bite_ice",{duration=C.freeze})
  X.pop("frosthit",nil,nil,u)
  u:EmitSound("Hero_DrowRanger.FrostArrows")
  X.log("FROZEN",h,u,C.freeze)
 end
end
function D.mode(m,on)
 local h=m.h
 if on and not m.normalBAT then
  m.normalBAT=h:GetBaseAttackTime()
  h:SetBaseAttackTime(m.normalBAT*C.interval)
 elseif not on and m.normalBAT then
  h:SetBaseAttackTime(m.normalBAT)
  m.normalBAT=nil
  h:FadeGesture(ACT_DOTA_CHANNEL_ABILITY_3)
 end
 m.power=on
end
wc_heavy=class({})
function wc_heavy:OnToggle()
 local h=self:GetCaster()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if m then
  D.mode(m,self:GetToggleState())
  X.log("HEAVY",h,nil,m.power,h:GetBaseAttackTime(),h:GetSecondsPerAttack(false))
  m:SendBuffRefreshToClients()
 end
end
function D.launch(m,e)
 local h,u=m.h,e.target
 if not X.live(u) or not u.winterFoe or not e.record then return end
 m.shots=m.shots or {}
 if m.shots[e.record] then return end
 local ice=m.arrow
 local s={ice=ice,epoch=X.epoch}
 local record=e.record
 m.shots[e.record]=s
 X.timer(h,6,function() end,function() if m.shots then m.shots[record]=nil end end)
 if not m.power or e.no_attack_cooldown==true or e.no_attack_cooldown==1 or (m.shotAt and X.now()-m.shotAt<.075) then return end
 if h:GetAttackTarget() and h:GetAttackTarget()~=u then return end
 local a=h:FindAbilityByName("wc_heavy")
 local o=h:FindAbilityByName("drow_ranger_multishot")
 if not a or not a:IsActivated() then return end
 m.shotAt=X.now()
 local dir=u:GetAbsOrigin()-h:GetAbsOrigin() dir.z=0 dir=dir:Normalized()
 local width=o:GetSpecialValueFor("arrow_width")
 local speed=o:GetSpecialValueFor("arrow_speed")
 local range=C.range
 h:FadeGesture(ACT_DOTA_CHANNEL_ABILITY_3)
 local bonus=m.on[4]==1 and D.bonus(h) or 0
 local base=h:GetAverageTrueAttackDamage(u)*(1+bonus/100)
 s.primary=u s.seen={} s.m=m s.base=base
 s.extra=base*o:GetSpecialValueFor("wave_count")*o:GetSpecialValueFor("arrow_damage_pct")/100
 a.shots=a.shots or {} a.shots[e.record]=s
 local id=ProjectileManager:CreateLinearProjectile({Ability=a,Source=h,EffectName=X.fx.heavy,
  vSpawnOrigin=h:GetAbsOrigin()+Vector(0,0,85),fDistance=range,fStartRadius=width,fEndRadius=width,
  vVelocity=dir*speed,bDeleteOnHit=false,bHasFrontalCone=false,iUnitTargetTeam=DOTA_UNIT_TARGET_TEAM_ENEMY,
  iUnitTargetType=DOTA_UNIT_TARGET_HERO+DOTA_UNIT_TARGET_BASIC,iUnitTargetFlags=DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,
  ExtraData={record=e.record}})
 h:EmitSound("Hero_DrowRanger.Multishot.Attack")
 X.log("PIERCE",h,u,id,e.record,base,s.extra,bonus)
 X.timer(h,range/speed+.35,function() end,function() if X.valid(a) then a.shots[record]=nil end end)
end
function wc_heavy:OnProjectileHit_ExtraData(u,p,k)
 local s=self.shots and self.shots[tonumber(k.record)]
 local h=self:GetCaster()
 if not s or h.wcGone or s.epoch~=X.epoch then return true end
 if not u then self.shots[tonumber(k.record)]=nil return true end
 if s.seen[u] or not u.winterFoe then return false end
 s.seen[u]=true
 local n=s.extra
 if u~=s.primary then
  n=n+s.base
  if s.ice then
   local arrow=h:FindAbilityByName("drow_ranger_frost_arrows")
   u:AddNewModifier(h,arrow,"modifier_drow_ranger_frost_arrows_slow",{duration=arrow:GetDuration()})
   D.stack(s.m,u)
  end
 end
 X.pop("frosthit",nil,nil,u)
 X.hurt(h,self,u,n,true)
 X.log("PIERCE_HIT",h,u,k.record,n)
 return false
end
function D.wall(m,a)
 local h=m.h
 local p=h:GetAbsOrigin()
 local dir=a:GetCursorPosition()-p dir.z=0 dir=dir:Normalized()
 local side=Vector(-dir.y,dir.x,0)
 local center=GetGroundPosition(p+dir*C.wallDistance,h)
 local blocks,fx,models={},{},{}
 local seen={}
 local speed=math.max(1,a:GetSpecialValueFor("wave_speed"))
 if speed==1 then speed=1200 end
 local width=a:GetSpecialValueFor("wave_width")
 local length=a:GetSpecialValueFor("wave_length")
 if speed<=0 or width<=0 or length<=0 then print("[WC] ERROR Gust values") return end
 local start=X.now()
 X.timer(h,0,function()
  local s=(X.now()-start)*speed
  for _,u in ipairs(X.all(h,p+dir*math.min(length,s),width+speed*C.stepRate)) do
   local delta=u:GetAbsOrigin()-p
   if u.winterFoe and not seen[u] and delta:Dot(dir)>=0 and delta:Dot(dir)<=math.min(s+40,length) and math.abs(delta:Dot(side))<=width then
    seen[u]=true X.hurt(h,a,u,C.damage*a:GetLevel())
   end
  end
  if s<length+width then return C.stepRate end
 end)
 X.timer(h,C.wallDistance/speed,function()
  local cells={}
  local function probe(tag)
   local blocked=0
   for _,q in ipairs(cells) do if GridNav:IsBlocked(q) or not GridNav:IsTraversable(q) then blocked=blocked+1 end end
   X.log(tag,h,nil,blocked,#cells)
  end
  -- Schedule cleanup before any spawn so a partial wall cannot outlive its timer.
  X.timer(h,C.wallTime,function() end,function()
   for _,model in ipairs(models) do X.remove(model) end
   for _,b in ipairs(blocks) do X.remove(b) end
   for _,id in ipairs(fx) do X.cut(id) end
   X.log("WALL_CLEAR",h,nil,#blocks)
   X.timer(h,.12,function() probe("WALL_REOPEN") end)
  end)
  for i=1,C.segments do
   local q=GetGroundPosition(center+side*((i-(C.segments+1)/2)*C.spacing),h)
   if GridNav:IsTraversable(q) and not GridNav:IsBlocked(q) then
    table.insert(cells,q)
    local model=X.prop("ice",q,1.3)
    if model then table.insert(models,model) end
    local b=SpawnEntityFromTableSynchronous("point_simple_obstruction",{origin=q,block_fow=0})
    if b then
     table.insert(blocks,b)
     local shard=X.particle("shard",q,64)
     ParticleManager:SetParticleControlForward(shard,0,dir)
     table.insert(fx,shard)
     DoEntFireByInstanceHandle(b,"Enable","",0,nil,nil)
    end
   end
  end
  EmitSoundOnLocationWithCaster(center,"Hero_Tusk.IceShards",h)
  X.log("WALL",h,nil,#blocks,#models,center)
  X.timer(h,.12,function() probe("WALL_NAV") end)
  for _,u in ipairs(X.all(h,center,C.spacing*C.segments/2+80,true)) do
   local q=u:GetAbsOrigin()
   if math.abs((q-center):Dot(dir))<60 and not u:HasModifier("modifier_wc_flight") then FindClearSpaceForUnit(u,q,true) end
  end
 end)
end
return D
