local BossImmunity=require("winter.boss_immunity")
local X={cfg=require("winter.pack_config"),log=require("winter.trace").event,epoch=0}
X.isBoss=function(u) return BossImmunity.isBoss(u) end
X.fx={
 cartTrail="techies/techies_remote_bomb_trail",spark="techies/techies_tazer_explode_sphere_contact",draw="drow/drow_multishot_proj_launch",
 bolt="sven/sven_spell_storm_bolt",boltLightning="sven/sven_spell_storm_bolt_lightning",impact="sven/sven_storm_bolt_projectile_explosion",
 wave="magnataur/magnataur_shockwave",slash="sven/sven_spell_great_cleave_gods_strength",
 buff="sven/sven_spell_gods_strength_small",swing="sven/sven_attack_blur",
 empty="particles/econ/attack/attack_modifier_empty",ring="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe",
 bomb="techies/techies_base_attack_explosion",pulse="techies/techies_tazer_explode",electric="techies/techies_tazer_ambient",
 blast="techies/techies_blast_off",trail="techies/techies_blast_off_cast",nuke="techies/techies_mad_explode",
 fire="techies/techies_land_mine_explode",fuse="techies/techies_remote_cart_fuse",
 eat="primal_beast/primal_beast_onslaught_impact",step="primal_beast/primal_beast_trample",
 rock="primal_beast/primal_beast_rock_throw",pickup="primal_beast/primal_beast_rock_throw_pickup",
 crash="primal_beast/primal_beast_rock_throw_impact",slam="primal_beast/primal_beast_pulverize_hit"}
for k,path in pairs(X.fx) do X.fx[k]=(path:find("^particles/") and "" or "particles/units/heroes/hero_")..path..".vpcf" end
X.models={stone="models/particle/tiny_rocks.vmdl",ice="models/heroes/crystal_maiden/crystal_maiden_ice.vmdl",bomb="models/heroes/techies/fx_techies_remote_cart.vmdl",
 barrel="models/props_generic/barrel_01.vmdl",dummy="models/props_gameplay/dummy/dummy_large.vmdl"}
function X.precache(ctx)
 PrecacheUnitByNameSync("npc_wc_sticky_visual",ctx)
 PrecacheUnitByNameSync("npc_wc_practice",ctx)
 for _,p in pairs(X.fx) do PrecacheResource("particle",p,ctx) end
 for _,p in pairs(X.models) do PrecacheResource("model",p,ctx) end
 for _,k in ipairs({"techies","sven","primal_beast"}) do PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_"..k..".vsndevts",ctx) end
end
function X.valid(u) return u and (not u.IsNull or not u:IsNull()) end
function X.live(u) return X.valid(u) and (not u.IsAlive or u:IsAlive()) end
function X.canTame(u,caster)
 return BossImmunity.isTameableByChen(u,caster)
end
function X.ordinary(u)
 if not X.live(u) or not u.winterFoe or u.wcTamed or u.wcUntameable then return false end
 if BossImmunity.isR8TameExcluded(u) then return false end
 if u.captain or u.elite or u.boss or u.winterBoss or u.wcDuelist or u.wcSparringBot or u.wcPractice or u.wcDummy then return false end
 if u.wc=="mirror_copy" or u.wcCategory=="boss" or u.wcCategory=="captain" or u.wcCategory=="elite" or u.wcRole=="captain" then return false end
 if BossImmunity.isBoss(u) then return false end
 local cls=BossImmunity.classifyUnit(u)
 if cls=="raid_boss" or cls=="mirror_copy" or cls=="sparring_bot" or cls=="duelist" or cls=="boss_summon" or cls=="special_npc" or cls=="hero" or cls=="practice" or cls=="dummy" or cls=="guardian_golem" then return false end
 local tameCat=BossImmunity.getUnitTameCategory(u)
 if tameCat=="captain" or tameCat=="boss" or tameCat=="mirror_copy" or tameCat=="boss_summon" or tameCat=="special_npc" or tameCat=="hero" then return false end
 if (u.IsRealHero and u:IsRealHero()) or (u.IsHero and u:IsHero()) or (u.IsAncient and u:IsAncient()) or (u.IsBuilding and u:IsBuilding()) then return false end
 return true
end
function X.all(h,p,r,both)
 return FindUnitsInRadius(h:GetTeamNumber(),p,nil,r,both and DOTA_UNIT_TARGET_TEAM_BOTH or DOTA_UNIT_TARGET_TEAM_ENEMY,
 DOTA_UNIT_TARGET_BASIC+DOTA_UNIT_TARGET_HERO,DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES,FIND_CLOSEST,false)
end
function X.hurt(h,a,u,n,physical)
 if not X.live(u) then return end
 local hp=u:GetHealth()
 local dealt=ApplyDamage({victim=u,attacker=h,ability=a,damage=n,damage_type=physical and DAMAGE_TYPE_PHYSICAL or DAMAGE_TYPE_MAGICAL})
 X.log("HIT",h,u,(a and a.GetAbilityName and a:GetAbilityName()) or "-",n,dealt,hp,X.valid(u) and u:GetHealth())
end
function X.area(h,a,p,r,n,stun)
 local count=0
 for _,u in ipairs(X.all(h,p,r)) do
  if u.winterFoe and not u:IsMagicImmune() then
   if stun and not BossImmunity.isBoss(u) then u:AddNewModifier(h,a,"modifier_stunned",{duration=stun}) end
   X.hurt(h,a,u,n) count=count+1
  end
 end
 X.log("AREA",h,nil,(a and a.GetAbilityName and a:GetAbilityName()) or "-",p,r,count)
end
function X.particle(key,p,r,owner)
 local path=X.fx[key]
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if not owner then ParticleManager:SetParticleControl(id,0,p) end
 if r then ParticleManager:SetParticleControl(id,1,Vector(r,r,r)) end
 require("winter.trace").particleCreate(id,key,path,owner,p,r)
 return id
end
function X.pop(key,p,r,owner)
 local path=X.fx[key]
 local id=ParticleManager:CreateParticle(path,owner and PATTACH_ABSORIGIN_FOLLOW or PATTACH_WORLDORIGIN,owner)
 if not owner then ParticleManager:SetParticleControl(id,0,p) end
 if r then ParticleManager:SetParticleControl(id,1,Vector(r,r,r)) end
 require("winter.trace").particlePop(id,key,path,owner,p,r)
 ParticleManager:ReleaseParticleIndex(id)
end
function X.cut(id) if id then require("winter.trace").particleDestroy(id) ParticleManager:DestroyParticle(id,false) ParticleManager:ReleaseParticleIndex(id) end end
function X.prop(k,p,scale)
 local e=SpawnEntityFromTableSynchronous("prop_dynamic",{model=X.models[k],solid=0,origin=p,modelscale=scale})
 require("winter.trace").entityCreate(e,"prop:"..tostring(k),nil)
 return e
end
function X.remove(o) if X.valid(o) then require("winter.trace").entityRemove(o,"remove") UTIL_Remove(o) end end
function X.now() return GameRules:GetGameTime() end
function X.timer(h,delay,f,finish)
 local epoch=X.epoch
 GameRules:GetGameModeEntity():SetContextThink(DoUniqueString("wc_pack"),function()
  if GameRules:IsGamePaused() then return .03 end
  if epoch==X.epoch and X.valid(h) and not h.wcGone then
   local ok,nextTime=pcall(f)
   if not ok then print("[WC] ERROR pack "..tostring(nextTime))
   elseif nextTime then return nextTime end
  end
  if finish then
   local ok,err=pcall(finish)
   if not ok then print("[WC] ERROR cleanup "..tostring(err)) end
  end
 end,delay)
end
function X.ring(h,p,r,d)
 local id=X.particle("ring",p,r)
 X.timer(h,d,function() end,function() X.cut(id) end)
end
function X.safe(h,p,q)
 local v=q-p
 local n=math.max(1,math.ceil(v:Length2D()/32))
 local last=p
 for i=1,n do
  local t=GetGroundPosition(p+v*(i/n),h)
  if not GridNav:IsTraversable(t) or GridNav:IsBlocked(t) or math.abs(t.z-last.z)>110 then break end
  last=t
 end
 return last
end
function X.lock(h,a,u,d)
 if not X.live(u) or BossImmunity.isBoss(u) or u.wcPractice or u.wcRiding or u:HasModifier("modifier_wc_flight") or u:IsCurrentlyHorizontalMotionControlled() or u:IsCurrentlyVerticalMotionControlled() then return end
 return u:AddNewModifier(h,a,"modifier_wc_flight",{duration=d+.25})
end
function X.release(u,m)
 if X.valid(m) then m:Destroy() end
 if X.valid(u) and not u:HasModifier("modifier_wc_flight") then FindClearSpaceForUnit(u,GetGroundPosition(u:GetAbsOrigin(),u),true) end
end
function X.arc(h,a,u,q,d,height,land,cleanup)
 if BossImmunity.isBoss(u) then return false end
 local m=X.lock(h,a,u,d)
 if not m then return false end
 local p=u:GetAbsOrigin()
 local start=X.now()
 local done=false
 X.log("AIR",h,u,p,q,d)
 X.timer(h,0,function()
  if not X.live(u) or not X.valid(m) then return end
  local t=math.min(1,(X.now()-start)/d)
  local pos=p+(q-p)*t
  pos.z=math.max(pos.z,GetGroundHeight(pos,u))+4*height*t*(1-t)
  u:SetAbsOrigin(pos)
  if t<1 then return .02 end
  done=true
 end,function()
  X.release(u,m)
  if cleanup then cleanup() end
  if done and X.live(u) then X.log("LAND",h,u,u:GetAbsOrigin()) land(u:GetAbsOrigin()) end
 end)
 return true
end
function X.original(a) return a:GetCaster():FindAbilityByName(a:GetAbilityName():sub(4)) end
return X

