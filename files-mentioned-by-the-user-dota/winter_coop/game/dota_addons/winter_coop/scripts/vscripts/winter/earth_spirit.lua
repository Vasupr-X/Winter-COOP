return function(R)
local BossImmunity=require("winter.boss_immunity")
local ArenaCfg=require("winter.arena_cfg")
local M,X,C={},R.X,R.config.earth R.modules.earth_spirit=M
local function clampStepToCourt(cur,dest,unit)
 if not dest or not cur then return dest end
 local center=(unit and unit._wcArenaCenter) or Vector(0,0,dest.z or 0)
 local lim=(ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 1720
 if math.abs(cur.x-center.x)>lim or math.abs(cur.y-center.y)>lim then return cur end
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  return ArenaCfg.clampPointToCourt(center,dest)
 end
 return dest
end
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or pid==nil or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 if not okV or type(val)~="number" then return 0 end
 return val
end
local function adjustNativeCooldown(h,ab,key)
 local delta=sfStat(h,key)
 if delta==0 or not X.valid(ab) or not ab.GetCooldownTimeRemaining then return end
 X.timer(h,0.01,function()
  if not X.valid(ab) or not ab.EndCooldown or not ab.StartCooldown then return end
  local rem=ab:GetCooldownTimeRemaining() or 0
  if rem>0 then
   ab:EndCooldown()
   ab:StartCooldown(math.max(0.1,rem+delta))
  end
 end)
end
-- R7 §17.3.5: Preliminary [П] G1 auto-attack stone parameters (verify values in L4 playtest & live KV export).
M.CFG={
 g1HandRatio=0.25,            -- [П] fraction of hero average true attack damage added to rock_damage
 g1HandCapMultiplier=1.50,    -- [П] optional cap multiplier vs auto-attack damage (disabled until L4 tuning)
 applyG1Cap=false,            -- [П] when true, clamps G1 base stone damage to atk * g1HandCapMultiplier
 g1FallbackRockDamage=120,    -- [П] fallback rock_damage when Boulder Smash is missing or level 0
 g1FallbackRockDistance=2000, -- [П] fallback travel distance when Boulder Smash is missing or level 0 (KV ref: 2000)
 g1DecayStep=0.85,            -- R7 §17.3.5: -15% per consecutive stone hit
 g1DecayFloor=0.44,           -- R7 §17.3.5: ~44% minimum decay multiplier
 g1LifestealEfficiency=0.40,  -- [П] R7 §17.3.5: 40% physical lifesteal efficiency on G1 stone hits
 -- Crit & lifesteal item constants below are [П] reference values (unverified against live VPK KV export).
 critSources={
  {item="item_greater_crit",chance=0.30,mult=2.25}, -- Daedalus [П]
  {item="item_lesser_crit",chance=0.30,mult=1.60},  -- Crystalys [П]
 },
 bloodthornDebuff="modifier_item_bloodthorn_debuff",
 bloodthornDebuffs={"modifier_bloodthorn_debuff","modifier_item_bloodthorn_debuff"}, -- check both Valve & legacy names until L3 KV verification
 bloodthornDebuffMult=1.40, -- Bloodthorn Soul Rend guaranteed physical crit on target [П]
 lifestealItems={
  {item="item_lifesteal",pct=0.18},                    -- Morbid Mask [П]
  {item="item_mask_of_madness",pct=0.24},              -- Mask of Madness [П]
  {item="item_satanic",pct=0.30},                      -- Satanic passive [П]
  {item="item_vladmir",pct=0.20,group="vladmir"},      -- Vladmir's Offering [П] (deduped with aura modifier)
  {item="item_paladin_sword",pct=0.16},                -- Paladin Sword [П]
 },
 lifestealModifiers={
  {modifier="modifier_item_satanic_unholy",pct=1.70},                 -- Satanic active (+170% -> 200% total) [П]
  {modifier="modifier_item_vladmir_aura",pct=0.20,group="vladmir"},   -- Vladmir's aura [П]
 },
}
local function getExtraBackpackSlots(hero)
 if IsServer and not IsServer() then return 0 end
 if not hero or (hero.IsNull and hero:IsNull()) or not hero.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(hero.GetPlayerOwnerID,hero)
 if not okP or type(pid)~="number" or pid<0 then return 0 end
 local ok,cg=pcall(require,"winter.common_gifts")
 if not ok or type(cg)~="table" or type(cg.getExtraBackpackSlots)~="function" then return 0 end
 local okE,extra=pcall(cg.getExtraBackpackSlots,pid)
 if not okE or type(extra)~="number" then return 0 end
 return math.max(0,math.min(3,math.floor(extra)))
end
local function hasHeroItem(hero,itemName)
 if not hero then return false end
 if hero.GetItemInSlot then
  local neutralSlot=DOTA_ITEM_NEUTRAL_SLOT or 16 -- unverified vs live Valve slot enum on newer patches
  local slots={0,1,2,3,4,5,neutralSlot}
  local extra=getExtraBackpackSlots(hero)
  for s=6,5+extra do slots[#slots+1]=s end
  for _,slot in ipairs(slots) do
   local it=hero:GetItemInSlot(slot)
   if it and not (it.IsNull and it:IsNull()) then
    local n=(it.GetAbilityName and it:GetAbilityName()) or (it.GetName and it:GetName())
    if n==itemName then return true end
   end
  end
  return false
 end
 return hero.HasItemInInventory and hero:HasItemInInventory(itemName) or false
end
local function flat(p) return Vector(p.x,p.y,0) end
local function norm(p) return flat(p):Normalized() end
local function zero() return Vector(0,0,0) end
local magnets={}
local magnetSeq=0
local function clearMagnet(u)
 local old=magnets[u]
 if not old then return end
 magnets[u]=nil
 if old.fx then X.cut(old.fx) old.fx=nil end
 if old.ringFx then X.cut(old.ringFx) old.ringFx=nil end
end
function M.getMagnetState(u)
 local b=magnets[u]
 if not b then return nil end
 local rem=math.max(0,(b.untilTime or 0)-X.now())
 if rem<=0 then clearMagnet(u) return nil end
 return {friend=b.friend,mode=b.friend and "push" or "pull",radius=b.r,remaining=rem}
end
function M.getDurations()
 return {enemy=C.enemy,ally=C.ally}
end
function R.redirect(e,p,owner)
 if e.spent then return end
 if e.redirect then
  if not X.live(e.redirect) or not X.live(e.sender) then e.spent=true return end
  return e.redirect,e.sender
 end
 for u,b in pairs(magnets) do
  if not X.live(u) or not X.live(b.h) or b.untilTime<=X.now() then clearMagnet(u)
  elseif (u:GetAbsOrigin()-p):Length2D()<=b.r and X.live(owner) then
   e.redirect=b.friend and owner or u e.sender=b.h
   X.log("REDIRECT",b.h,e.redirect,b.friend)
   return e.redirect,b.h
  end
 end
end
-- Only replace missiles on intersecting paths. No projectile is spawned by the impact handler.
function R.intercept(k)
 if not k or not next(magnets) or (k.entindex_source_const or -1)<=0 or (k.entindex_target_const or -1)<=0 then return end
 local src=EntIndexToHScript(k.entindex_source_const)
 local dst=EntIndexToHScript(k.entindex_target_const)
 if not X.live(src) or not X.live(dst) or src==dst or src:HasModifier("modifier_wc_kick") then return end
 X.log("MAGNET_SCAN",src,dst,k.is_attack,k.entindex_ability_const)
 local srcRanged=(src.IsRangedAttacker and src:IsRangedAttacker()) and true or false
 local attack=tonumber(k.is_attack)==1 or k.is_attack==true or ((tonumber(k.entindex_ability_const) or -1)<=0 and srcRanged)
 if attack and not srcRanged then return end
 local a=(k.entindex_ability_const or -1)>0 and EntIndexToHScript(k.entindex_ability_const)
 local aName=X.valid(a) and a:GetAbilityName() or ""
 local bolt=not attack and (aName=="sven_storm_bolt" or aName=="wc_sven_storm_bolt") and not src:HasScepter()
 if not attack and not bolt then return end
 if src:HasModifier("modifier_winter_gifts") and attack and (src:GetUnitName()=="npc_dota_hero_techies" or src:GetUnitName()=="npc_dota_hero_drow_ranger") and src:GetRangedProjectileName()==X.fx.empty then return end
 if attack and src:HasModifier("modifier_wc_mistake") then return end
 local p=src:GetAbsOrigin()+Vector(0,0,85)
 local path=flat(dst:GetAbsOrigin()-p)
 local magnet,field,best
 for u,b in pairs(magnets) do
  if not X.live(u) or b.untilTime<=X.now() or not X.live(b.h) then clearMagnet(u)
  elseif (b.friend and dst==u and src:GetTeamNumber()~=u:GetTeamNumber()) or (not b.friend and u~=src and u~=dst) then
   local delta=flat(u:GetAbsOrigin()-p)
   local f=math.max(0,math.min(1,delta:Dot(path)/math.max(1,path:Dot(path))))
   if (delta-path*f):Length2D()<=b.r and (not best or f<best) then magnet=u field=b best=f end
  end
 end
 if not field then return end
 local speed=tonumber(k.move_speed) or 0
 if speed<=0 then speed=math.max(500,src:GetProjectileSpeed()) end
 local dmg=attack and src:GetAverageTrueAttackDamage(dst) or a:GetAbilityDamage()
 local visual=attack and src:GetRangedProjectileName() or X.fx.magnetBolt
 if not visual or visual=="" then visual=X.fx.arrow9 end
 local isPush=field.friend==true
 -- At point blank range a missile must still leave its sender before returning.
 local turnRadius=isPush and math.min(field.r,path:Length2D()/2) or field.r
 local id=ParticleManager:CreateParticle(visual,PATTACH_WORLDORIGIN,nil)
 local tracer=X.particle(isPush and "pen7" or "mark8",p)
 local initGoal=dst:GetAbsOrigin()+Vector(0,0,80)
 local initDir=(initGoal-p):Normalized()
 ParticleManager:SetParticleControl(id,0,p)
 ParticleManager:SetParticleControl(id,1,initGoal)
 ParticleManager:SetParticleControl(id,2,Vector(speed,0,0))
 ParticleManager:SetParticleControlForward(id,0,initDir)
 ParticleManager:SetParticleControl(tracer,0,p)
 ParticleManager:SetParticleControl(tracer,1,initGoal)
 ParticleManager:SetParticleControl(tracer,2,Vector(speed,0,0))
 if isPush then ParticleManager:SetParticleControl(tracer,3,initGoal) end
 local beamFx=nil
 local last=X.now() local turned=false local target=dst
 X.timer(field.h,0,function()
  if not X.live(target) then return end
  local t=X.now() local dt=math.min(.05,math.max(.005,t-last)) local step=dt*speed last=t
  -- Sweep the actual step. A radius enlarged by speed*dt incorrectly
  -- captured tangential near misses and turned shots before field entry.
  local travel=flat(target:GetAbsOrigin()-p)
  local length=travel:Length2D()
  if length>step then travel=travel*(step/length) end
  if not turned and X.live(magnet) and magnets[magnet]==field and field.untilTime>=t then
   local delta=flat(magnet:GetAbsOrigin()-p)
   local f=math.max(0,math.min(1,delta:Dot(travel)/math.max(.0001,travel:Dot(travel))))
   if (delta-travel*f):Length2D()<=turnRadius then
    p=p+travel*f
   turned=true target=isPush and src or magnet
   if not X.live(target) then return end
   if isPush then
    -- Distinct outward repel impulse visual from ally back toward attacker
    X.pop("form8",p,110)
    EmitSoundOnLocationWithCaster(p,"Hero_EarthSpirit.BoulderSmash.Target",field.h)
    beamFx=R.line("link",magnet:GetAbsOrigin()+Vector(0,0,80),p)
   else
    -- Distinct inward magnetic pull visual toward magnetized enemy
    X.pop("wave8",p,115)
    EmitSoundOnLocationWithCaster(p,"Hero_EarthSpirit.Magnetize.Cast",field.h)
    beamFx=R.line("gripPull",p,target:GetAbsOrigin()+Vector(0,0,80))
   end
   X.log("REDIRECT",src,target,attack,isPush and "push" or "pull")
   -- Keep the turning point for a tick before starting the return leg.
   ParticleManager:SetParticleControl(id,0,p)
   ParticleManager:SetParticleControl(tracer,0,p)
   return .02
   end
  end
  local q=target:GetAbsOrigin()+Vector(0,0,80)
  local d=q-p local dist=d:Length() local dir=dist>0.01 and (d/dist) or initDir
  local move=math.min(step,dist)
  p=p+dir*move
  ParticleManager:SetParticleControl(id,0,p)
  ParticleManager:SetParticleControl(id,1,q)
  ParticleManager:SetParticleControl(id,2,Vector(speed,0,0))
  ParticleManager:SetParticleControlForward(id,0,dir)
  ParticleManager:SetParticleControl(tracer,0,p)
  ParticleManager:SetParticleControl(tracer,1,q)
  ParticleManager:SetParticleControl(tracer,2,Vector(speed,0,0))
  if isPush then ParticleManager:SetParticleControl(tracer,3,q) end
  ParticleManager:SetParticleControlForward(tracer,0,dir)
  if beamFx then
   if isPush and X.live(magnet) then
    ParticleManager:SetParticleControl(beamFx,0,magnet:GetAbsOrigin()+Vector(0,0,80))
    ParticleManager:SetParticleControl(beamFx,1,p)
   else
    ParticleManager:SetParticleControl(beamFx,0,p)
    ParticleManager:SetParticleControl(beamFx,1,q)
   end
  end
  if dist>step+18 then return .02 end
  local owner=turned and field.h or src
  local hp=target:GetHealth()
  if not X.valid(owner) then return end
  if isPush then X.pop("form8",q,85) else X.pop("wave8",q,95) end
  if attack then
   ApplyDamage({victim=target,attacker=owner,damage=dmg,damage_type=DAMAGE_TYPE_PHYSICAL})
  elseif X.valid(a) then
   X.area(owner,a,target:GetAbsOrigin(),R.val(a,"bolt_aoe",250),dmg,R.val(a,"bolt_stun_duration",1))
  end
  X.log("MAGNET_HIT",owner,target,dmg,turned,hp,X.valid(target) and target:GetHealth() or 0)
 end,function() X.cut(id) X.cut(tracer) X.cut(beamFx) end)
 return true
end
local shot=R.mod("kick",{MODIFIER_PROPERTY_ATTACK_RANGE_BONUS,MODIFIER_PROPERTY_PROJECTILE_NAME,MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE})
function shot:GetModifierAttackRangeBonus()
 local a=self:GetAbility()
 local p=self and self.GetParent and self:GetParent() or nil
 local dist=X.valid(a) and type(a.GetSpecialValueFor)=="function" and a:GetSpecialValueFor("rock_distance")
 if type(dist)~="number" or dist<=0 then dist=M.CFG.g1FallbackRockDistance end
 local baseRange=(X.valid(p) and type(p.GetBaseAttackRange)=="function" and p:GetBaseAttackRange()) or 0
 return math.max(0,dist-baseRange)
end
function shot:GetModifierProjectileName() return X.fx.empty end
function shot:GetModifierTotalDamageOutgoing_Percentage(e) if not e.inflictor and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then return -100 end end
local slow=R.mod("rockslow",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
function slow:GetModifierMoveSpeedBonus_Percentage()
 local a=self:GetAbility()
 local c=self and self.GetCaster and self:GetCaster() or nil
 local base=(X.valid(a) and type(a.GetSpecialValueFor)=="function" and a:GetSpecialValueFor("move_slow")) or 0
 -- Scale the base slow before adding percentage points. The native
 -- special already includes the bonus, so read its raw value on server.
 if not IsServer or IsServer() then
  if X.valid(a) and a.GetLevelSpecialValueNoOverride and a.GetLevel then
   base=a:GetLevelSpecialValueNoOverride("move_slow",math.max(0,a:GetLevel()-1)) or 0
  end
  return -math.min(100,math.max(0,base*C.slow+sfStat(c,"earth_spirit_3")))
 end
 return -math.min(100,math.max(0,base*C.slow))
end
R.mod("rolling",nil,{[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_SILENCED]=true})
local function add(m,u)
 m.rocks=m.rocks or {}
 for _,b in ipairs(m.rocks) do if b.u==u then return b end end
 local b={u=u,v=zero(),contacts={},hits={},t=X.now()}
 table.insert(m.rocks,b)
 if #m.rocks>C.limit then local old=table.remove(m.rocks,1) X.remove(old.u) end
 return b
end
function R.stoneListener()
 ListenToGameEvent("npc_spawned",function(e)
  local u=EntIndexToHScript(e.entindex)
  if not X.valid(u) or not u.GetUnitName or u:GetUnitName()~="npc_dota_earth_spirit_stone" then return end
  local h=u:GetOwnerEntity()
  if not X.valid(h) and u:GetPlayerOwnerID()>=0 then h=PlayerResource:GetSelectedHeroEntity(u:GetPlayerOwnerID()) end
  if X.valid(h) and h.FindModifierByName then
   local m=h:FindModifierByName("modifier_winter_gifts")
   if m and m.kind=="earth_spirit" then add(m,u) end
  end
 end,nil)
end
local function nearest(m,p,r)
 local pick
 for _,b in ipairs(m.rocks or {}) do
  if X.live(b.u) then
   local d=(p-b.u:GetAbsOrigin()):Length2D()
   if d<=r then r=d pick=b end
  end
 end
 return pick
end
-- R7 §17.3.5: Pure-Lua auto-attack stone physical decay (15% per consecutive hit down to 44% floor, no target cap).
function M.stoneDecayMultiplier(hitIndex)
 local k=math.max(1,math.floor(tonumber(hitIndex) or 1))
 return math.max(M.CFG.g1DecayFloor,M.CFG.g1DecayStep^(k-1))
end
-- R7 §17.3.5: G1 attack-stone base damage = Boulder Smash rock_damage + g1HandRatio * attackDamage.
function M.computeG1StoneDamage(rockDamage,attackDamage)
 local rock=tonumber(rockDamage) or 0
 if rock<=0 then rock=M.CFG.g1FallbackRockDamage end
 local atk=math.max(0,tonumber(attackDamage) or 0)
 local baseDmg=rock+atk*M.CFG.g1HandRatio
 if M.CFG.applyG1Cap and atk>0 then
  baseDmg=math.min(baseDmg,atk*M.CFG.g1HandCapMultiplier)
 end
 return baseDmg
end
-- R7 §17.3.5: Evaluate physical crit for G1 stone hits (highest proc multiplier wins, never multiplicative stacking).
-- item_revenants_brooch is intentionally excluded. Bloodthorn debuff is checked on target if provided.
function M.rollG1Crit(hero,target,rollFn)
 if not hero then return 1.0,false end
 local rng=rollFn or math.random
 local bestMult=1.0
 for _,src in ipairs(M.CFG.critSources) do
  if hasHeroItem(hero,src.item) then
   if rng()<src.chance and src.mult>bestMult then bestMult=src.mult end
  end
 end
 if target and target.HasModifier then
  local hasBloodthorn=false
  for _,modName in ipairs(M.CFG.bloodthornDebuffs or {M.CFG.bloodthornDebuff}) do
   if target:HasModifier(modName) then hasBloodthorn=true break end
  end
  if hasBloodthorn and M.CFG.bloodthornDebuffMult>bestMult then bestMult=M.CFG.bloodthornDebuffMult end
 end
 return bestMult,bestMult>1.0
end
-- R7 §17.3.5: Sum physical lifesteal sources on hero (excluding spell lifesteal such as item_voodoo_mask).
function M.computeLifestealPct(hero)
 if not hero then return 0 end
 local total=0
 local seenGroups={}
 for _,src in ipairs(M.CFG.lifestealItems) do
  if hasHeroItem(hero,src.item) then
   if not src.group or not seenGroups[src.group] then
    total=total+src.pct
    if src.group then seenGroups[src.group]=true end
   end
  end
 end
 for _,src in ipairs(M.CFG.lifestealModifiers) do
  if hero.HasModifier and hero:HasModifier(src.modifier) then
   if not src.group or not seenGroups[src.group] then
    total=total+src.pct
    if src.group then seenGroups[src.group]=true end
   end
  end
 end
 return total
end

local function launch(m,b,dir,attack)
 local h=m.h local o=h:FindAbilityByName("earth_spirit_boulder_smash")
 local learned=o and (not o.GetLevel or o:GetLevel()>0)
 local rockDmg=learned and o:GetSpecialValueFor("rock_damage") or 0
 if rockDmg<=0 then rockDmg=M.CFG.g1FallbackRockDamage end
 rockDmg=rockDmg+sfStat(h,"earth_spirit_1")
 local rockDist=learned and o:GetSpecialValueFor("rock_distance") or 0
 if rockDist<=0 then rockDist=M.CFG.g1FallbackRockDistance end

 local speed=(o and R.val(o,"speed",900)) or 900
 b.chain=nil b.v=dir*speed b.left=rockDist
 b.damage=(attack~=nil) and M.computeG1StoneDamage(rockDmg,attack) or rockDmg
 b.attack=attack b.hits={} b.hitCount=0
 h:EmitSound("Hero_EarthSpirit.BoulderSmash.Target")
end
function M.start(m,e,h,on)
 if on[1]==1 and X.live(e.target) then h:StartGesture(ACT_DOTA_CAST_ABILITY_1) end
end
function M.attack(m,e,h,on)
 if on[1]==0 or not X.live(e.target) then return end
 local d=norm(e.target:GetAbsOrigin()-h:GetAbsOrigin())
 local p=GetGroundPosition(h:GetAbsOrigin()+d*72,h)
 local o=h:FindAbilityByName("earth_spirit_stone_caller")
 -- Create attack stone directly without consuming manual Stone Remnant charges (KB 3.5.1)
 local u=CreateUnitByName("npc_dota_earth_spirit_stone",p,false,h,h,h:GetTeamNumber())
 if not u then return end
 u:SetModel("models/heroes/earth_spirit/stonesummon.vmdl")
 u:AddNewModifier(h,o,"modifier_earth_spirit_stone_thinker",{duration=60})
 local b=add(m,u)
 launch(m,b,d,h:GetAverageTrueAttackDamage(e.target))
end
function M.cast(m,e,h,on)
 if not e or e.unit~=h or not e.ability then return end
 local k=e.ability:GetAbilityName()
 if k=="earth_spirit_boulder_smash" then
  adjustNativeCooldown(h,e.ability,"earth_spirit_4")
  if on[2]==1 then
   local b=nearest(m,h:GetAbsOrigin(),230)
   if b and (not e.target or e.target==b.u) then
    local d=norm(e.ability:GetCursorPosition()-h:GetAbsOrigin())
    X.timer(h,.04,function()
     if X.live(b.u) then b.u:RemoveModifierByName("modifier_earth_spirit_boulder_smash") launch(m,b,d) end
    end)
   end
  end
 elseif k=="earth_spirit_magnetize" then
  adjustNativeCooldown(h,e.ability,"earth_spirit_15")
 end
end
function R.steer(e)
 if e.order_type~=DOTA_UNIT_ORDER_MOVE_TO_POSITION and e.order_type~=DOTA_UNIT_ORDER_ATTACK_MOVE and e.order_type~=DOTA_UNIT_ORDER_MOVE_TO_TARGET and e.order_type~=DOTA_UNIT_ORDER_ATTACK_TARGET then return end
 for _,idx in pairs(e.units or {}) do
  local h=EntIndexToHScript(idx)
  if X.valid(h) and h.wcRoll then
   local u=(e.entindex_target or -1)>0 and EntIndexToHScript(e.entindex_target)
   local p=X.valid(u) and u:GetAbsOrigin() or Vector(e.position_x,e.position_y,0)
   h.wcRoll.aim=norm(p-h:GetAbsOrigin())
   return true
  end
 end
 return false
end
local function collision(m,b,c,roller)
 local p=b.u:GetAbsOrigin() local d=flat(c.u:GetAbsOrigin()-p)
 local n=d:Length2D()
 if n>C.release then b.contacts[c]=nil end
 if n>C.contact or b.contacts[c] then return end
 local axis=n>.01 and d:Normalized() or b.v:Normalized()
 local speed=(b.v-c.v):Dot(axis)
 if speed<=0 then return end
 b.contacts[c]=true
 local f=1-C.loss
 local reach=math.max(b.left or 0,c.left or 0)
 if roller then
  -- R7 §17.3.5: Contact with Stone Remnant during Rolling Boulder adds bonus roll damage instead of extending duration!
  b.v=norm(b.v-axis*(2*b.v:Dot(axis)))*C.speed
  b.aim=b.v:Normalized()
  b.rollBonusDmg=(b.rollBonusDmg or 0)+C.impact
  X.log("ROLL_STONE_AMP",m.h,c.u,b.rollBonusDmg)
  c.v=(c.v+axis*speed*1.85)*f c.left=1850*f
 else
  -- Apply launch gain to the incoming stone, independent of array order.
  local function incoming(s)
   return s.v:Length2D()>1 and not s.chain
  end
  local va,vb=b.v,c.v
  if incoming(b) or incoming(c) then
   if incoming(b) then va=va*C.kickGain end
   if incoming(c) then vb=vb*C.kickGain end
   reach=C.kickRange
  end
  local impulse=axis*(va-vb):Dot(axis)
  b.v=(va-impulse)*f c.v=(vb+impulse)*f
  local top=math.max(1,b.v:Length2D(),c.v:Length2D())
  b.left=reach*f*b.v:Length2D()/top c.left=reach*f*c.v:Length2D()/top
  b.chain=true
 end
 c.chain=true
 local q=p+d*.5
 X.pop("wave8",q,C.wave)
 EmitSoundOnLocationWithCaster(q,"Hero_EarthSpirit.StoneRemnant.Impact",m.h)
 X.area(m.h,m.h:FindAbilityByName("earth_spirit_stone_caller"),q,C.wave,C.impact)
end
local function blocked(p,q)
 return not GridNav:IsTraversable(q) or GridNav:IsBlocked(q) or math.abs(GetGroundHeight(q,nil)-p.z)>120
end
local function wall(b,p,q)
 local normal=zero()
 for i=0,15 do
  local a=i*math.pi/8
  local ray=Vector(math.cos(a),math.sin(a),0)
  if blocked(p,q+ray*48) then normal=normal-ray end
 end
 local dir=norm(b.v)
 if normal:Length2D()<.01 then normal=-dir else normal=norm(normal) end
 if dir:Dot(normal)>=0 then normal=-dir end
 local out=norm(dir-normal*(2*dir:Dot(normal)))
 if blocked(p,p+out*32) then out=-dir end
 local f=1-C.loss
 if not b.wall then
  b.left=(b.left or b.v:Length2D()^2/(2*C.drag))*f
  b.v=out*b.v:Length2D()*f b.wall=true b.chain=true
 else b.v=out*b.v:Length2D() end
 if b.v:Length2D()<60 or b.left<12 or blocked(p,p+out*16) then b.v=zero() end
end
local function update(m,dt)
 local h=m.h local a=h:FindAbilityByName("earth_spirit_boulder_smash")
 local rocks=m.rocks or {}
 for i=#rocks,1,-1 do if not X.live(rocks[i].u) then table.remove(rocks,i) end end
 for i,b in ipairs(rocks) do
  local p=b.u:GetAbsOrigin()
  if b.v:Length2D()>1 then
   local step=math.min(b.left or 99999,b.v:Length2D()*dt)
   local q=GetGroundPosition(p+norm(b.v)*step,h)
   local obstacle
   for j=1,math.ceil(step/16) do
    local test=p+norm(b.v)*math.min(step,j*16)
    if blocked(p,test) then obstacle=test break end
   end
   if obstacle then
    if m.on[2]==1 then wall(b,p,obstacle) else b.v=zero() end
   else
    b.wall=nil b.u:SetAbsOrigin(q)
    if b.left then b.left=b.left-step if b.left<=.001 then b.v=zero() end
    else b.v=norm(b.v)*math.max(0,b.v:Length2D()-C.drag*dt) end
    local radius=(a and R.val(a,"radius",160)) or 160
    local slowDur=(a and R.val(a,"duration",2)) or 2
    R.foes(h,q,radius,function(v)
     if not b.hits[v] and b.damage and X.live(v) then
      b.hits[v]=true
      b.hitCount=(b.hitCount or 0)+1
      R.buff(h,v,"rockslow",slowDur,a)
      if b.attack~=nil then
       local mult=M.stoneDecayMultiplier(b.hitCount)
       local critMult,isCrit=M.rollG1Crit(h,v)
       local dmg=b.damage*mult*critMult
       local hpBefore=v:GetHealth()
       local noSpellLs=rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_LIFESTEAL") or 512
       local dealt=ApplyDamage({victim=v,attacker=h,ability=a,damage=dmg,damage_type=DAMAGE_TYPE_PHYSICAL,damage_flags=noSpellLs})
       if type(dealt)~="number" or dealt<0 then
        dealt=math.max(0,hpBefore-(X.valid(v) and v:GetHealth() or 0))
       end
       X.log("HIT",h,v,a and a:GetAbilityName() or "earth_spirit_boulder_smash",dmg,dealt,hpBefore,X.valid(v) and v:GetHealth() or 0)
       if isCrit then X.log("G1_CRIT",h,v,critMult,dealt) end
       -- R7 §17.3.5: 40% physical lifesteal efficiency on G1 stone hits (never on magical billiard shockwaves).
       if X.live(h) and dealt>0 then
        local lsPct=M.computeLifestealPct(h)
        if lsPct>0 then h:Heal(dealt*lsPct*M.CFG.g1LifestealEfficiency,a) end
       end
      else
       X.hurt(h,a,v,b.damage,false)
      end
     end
    end)
   end
  end
  if m.on[2]==1 then for j=i+1,#rocks do collision(m,b,rocks[j],false) end end
 end
 local b=h.wcRoll
 if not b then return end
 if m.on[2]==1 then for _,c in ipairs(rocks) do collision(m,b,c,true) end end
 local v=norm(b.v)
 local turn=math.acos(math.min(1,math.max(-1,v:Dot(b.aim))))
 local ang=math.min(turn,C.turn*dt)*(v.x*b.aim.y-v.y*b.aim.x<0 and -1 or 1)
 v=v*math.cos(ang)+Vector(-v.y,v.x,0)*math.sin(ang)
 local p=h:GetAbsOrigin()
 local q=GetGroundPosition(p+v*C.speed*dt,h)
 local center=(h and h._wcArenaCenter) or Vector(0,0,q.z or 0)
 local lim=(ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 1720
 local outOfCourt=(math.abs(q.x-center.x)>lim and math.abs(q.x-center.x)>math.abs(p.x-center.x))
  or (math.abs(q.y-center.y)>lim and math.abs(q.y-center.y)>math.abs(p.y-center.y))
 if outOfCourt or not GridNav:IsTraversable(q) or GridNav:IsBlocked(q) or math.abs(q.z-p.z)>120 then
  v=-v b.aim=v q=p
 end
 b.v=v*C.speed h:SetForwardVector(v) h:SetAbsOrigin(q)
 if X.valid(b.shell) then b.shell:SetAbsOrigin(q+Vector(0,0,85)) b.shell:SetAngles((X.now()-b.start)*520,VectorToAngles(v).y,0) end
 ParticleManager:SetParticleControl(b.fx,0,q+Vector(0,0,85))
 ParticleManager:SetParticleControlForward(b.fx,0,v)
 R.foes(h,q,145,function(u)
  if (b.hits[u] or -1)<X.now() then
   b.hits[u]=X.now()+.85
   h:EmitSound("Hero_EarthSpirit.RollingBoulder.Damage")
   local strBonus=(h.GetStrength and h:GetStrength() or 0)*(sfStat(h,"earth_spirit_5")/100)
   X.hurt(h,b.a,u,R.val(b.a,"damage",100)+(b.rollBonusDmg or 0)+strBonus)
   if X.live(u) and not BossImmunity.isBoss(u) then u:AddNewModifier(h,b.a,"modifier_stunned",{duration=.45+sfStat(h,"earth_spirit_6")}) end
  end
 end)
end
local function finishRoll(h,b,popFx)
 if not b or b.cleaned then return end
 b.cleaned=true
 local fx,shell,lock=b.fx,b.shell,b.lock
 b.fx=nil b.shell=nil b.lock=nil
 X.cut(fx) X.remove(shell)
 if X.valid(h) then
  if h.wcRoll==b then h.wcRoll=nil end
  if h.StopSound then h:StopSound("Hero_EarthSpirit.RollingBoulder.Loop") end
  if h.RemoveNoDraw then h:RemoveNoDraw() end
  require("winter.wardrobe").hide(h,false)
  if lock then X.release(h,lock) elseif h.RemoveModifierByName then h:RemoveModifierByName("modifier_wc_rolling") end
  if popFx then X.pop("form8",h:GetAbsOrigin(),125) end
 end
end
R.skill("rolling","earth_spirit_rolling_boulder",function(m,a,o,h,u,p)
 if h.wcRoll then return end
 local v=norm(p-h:GetAbsOrigin()) if v:Length2D()==0 then v=h:GetForwardVector() end
 local rollTime=C.time+sfStat(h,"earth_spirit_8")
 local b={u=h,aim=v,v=v*C.speed,start=X.now(),finish=X.now()+rollTime,contacts={},hits={},a=o}
 b.fx=X.particle("roll8",h:GetAbsOrigin())
 b.shell=X.prop("shell8",h:GetAbsOrigin()+Vector(0,0,85),1)
 local lock=R.buff(h,h,"rolling",-1,a)
 b.lock=lock
 h.wcRoll=b
 X.timer(h,0,function()
  if b.cleaned or h.wcRoll~=b or not X.live(h) or not m.on or not X.valid(lock) or X.now()>=b.finish or h:IsStunned() or h:IsRooted() or h:IsCurrentlyHorizontalMotionControlled() or h:IsCurrentlyVerticalMotionControlled() or m.on[4]==0 then return end
  return .02
 end,function()
  finishRoll(h,b,true)
 end)
 h:Stop() h:EmitSound("Hero_EarthSpirit.RollingBoulder.Loop")
 if X.valid(b.shell) then h:AddNoDraw() require("winter.wardrobe").hide(h,true) end
end)
R.skill("allyrock","earth_spirit_petrify",function(m,a,o,h,u)
 if u and u:GetTeamNumber()==h:GetTeamNumber() then h:SetCursorCastTarget(u) o:OnSpellStart() end
end)
local gripAb=R.skill("gripstone","earth_spirit_geomagnetic_grip",function(m,a,o,h,u,p)
 if not u and not nearest(m,p,100) then
  for _,v in ipairs(X.all(h,p,110,true)) do
   if v.winterFoe or v:IsRealHero() then u=v break end
  end
 end
 if not u or u:GetUnitName()=="npc_dota_earth_spirit_stone" then
  if not o then return end
  local b=nearest(m,u and u:GetAbsOrigin() or p,190)
  if not b then return end
  b.v=zero() b.left=0 b.pull=(b.pull or 0)+1
  local token=b.pull local seen={} local last=X.now()
  local speed=o:GetSpecialValueFor("pull_units_per_second")
  local pullFx=R.line("gripPull",h:GetAbsOrigin()+Vector(0,0,80),b.u:GetAbsOrigin()+Vector(0,0,60))
  h:EmitSound("Hero_EarthSpirit.GeomagneticGrip.Cast")
  X.timer(h,0,function()
   if b.pull~=token or not X.live(h) or not X.live(b.u) or b.v:Length2D()>1 then return end
   local start=b.u:GetAbsOrigin() local d=flat(h:GetAbsOrigin()-start)
   local t=X.now() local step=math.min(d:Length2D(),speed*(t-last)) last=t
   local q=GetGroundPosition(clampStepToCourt(start,start+norm(d)*step,h),h)
   if not GridNav:IsTraversable(q) or GridNav:IsBlocked(q) then X.log("GRIP_STONE_BLOCK",h,b.u,q) return end
   b.u:SetAbsOrigin(q)
   ParticleManager:SetParticleControl(pullFx,0,h:GetAbsOrigin()+Vector(0,0,80))
   ParticleManager:SetParticleControl(pullFx,1,q+Vector(0,0,60))
   R.foes(h,q,o:GetSpecialValueFor("radius"),function(v)
    if seen[v] then return end
    seen[v]=true
    if not BossImmunity.isBoss(v) then v:AddNewModifier(h,o,"modifier_silence",{duration=o:GetSpecialValueFor("duration")}) end
    X.hurt(h,o,v,o:GetSpecialValueFor("rock_damage")+sfStat(h,"earth_spirit_9"))
   end)
   if d:Length2D()>step+32 then return .015 end
   X.log("GRIP_STONE",h,b.u,q)
  end,function() X.cut(pullFx) end)
  return
 end
 local friend=u:GetTeamNumber()==h:GetTeamNumber()
 X.log("MAGNET_APPLY",h,u,friend,friend and C.ally or C.enemy)
 local function apply()
  clearMagnet(u)
  magnetSeq=magnetSeq+1
  local token=magnetSeq
  local life=(friend and C.ally or C.enemy)+sfStat(h,"earth_spirit_12")
  local rad=(friend and C.repel or C.attract)+sfStat(h,"earth_spirit_11")
  local uPos=u:GetAbsOrigin()
  -- Distinct cast onset visual & audio
  X.pop("gripCaster",h:GetAbsOrigin()+Vector(0,0,75))
  R.flash(h,friend and "link" or "gripPull",h:GetAbsOrigin()+Vector(0,0,80),uPos+Vector(0,0,80))
  if friend then
   X.pop("form8",uPos,rad)
   u:EmitSound("Hero_EarthSpirit.GeomagneticGrip.Cast")
  else
   X.pop("wave8",uPos,rad)
   u:EmitSound("Hero_EarthSpirit.GeomagneticGrip.Target")
  end
  local fx=friend and X.particle("gripAlly",uPos,rad,u) or X.particle("mark8",nil,nil,u)
  local ringFx=X.particle("ring",uPos,rad)
  ParticleManager:SetParticleControl(ringFx,2,friend and Vector(60,220,255) or Vector(255,70,110))
  local entry={friend=friend,h=h,r=rad,untilTime=X.now()+life,fx=fx,ringFx=ringFx,token=token}
  magnets[u]=entry
  X.timer(h,0.05,function()
   if magnets[u]~=entry or not X.live(u) or not X.live(h) or X.now()>=entry.untilTime then return end
   local pos=u:GetAbsOrigin()
   ParticleManager:SetParticleControl(ringFx,0,pos)
   if friend then ParticleManager:SetParticleControl(fx,0,pos) end
   return 0.05
  end,function()
   if magnets[u]==entry then clearMagnet(u) end
  end)
 end
 apply()
 if friend and u~=h and not BossImmunity.isBoss(u) then
  local pullFx=R.line("link",h:GetAbsOrigin()+Vector(0,0,80),u:GetAbsOrigin()+Vector(0,0,80))
  local pullTimerDone=false
  X.timer(h,0,function()
   if pullTimerDone or not X.live(h) or not X.live(u) then return end
   ParticleManager:SetParticleControl(pullFx,0,h:GetAbsOrigin()+Vector(0,0,80))
   ParticleManager:SetParticleControl(pullFx,1,u:GetAbsOrigin()+Vector(0,0,80))
   return .02
  end,function() X.cut(pullFx) end)
  local pullDest=X.safe(u,u:GetAbsOrigin(),clampStepToCourt(u:GetAbsOrigin(),h:GetAbsOrigin(),h))
  local started=X.arc(h,a,u,pullDest,.4,65,function() pullTimerDone=true end,function() pullTimerDone=true end)
  if not started then pullTimerDone=true end
 end
end)
if gripAb then
 function gripAb:GetCastRange(p,u)
  local h=self and self.GetCaster and self:GetCaster() or nil
  local o=(not IsServer or IsServer()) and X.valid(h) and h.FindAbilityByName and h:FindAbilityByName("earth_spirit_geomagnetic_grip") or nil
  local base
  if o and type(o.GetCastRange)=="function" then
   base=o:GetCastRange(p,u)
  elseif self and self.BaseClass and type(self.BaseClass.GetCastRange)=="function" then
   base=self.BaseClass.GetCastRange(self,p,u)
  end
  if type(base)~="number" then base=0 end
  return base+sfStat(h,"earth_spirit_10")
 end
end
function M.sync(m,e,h,on)
 R.swap(m,"rolling",on[4]==1) R.swap(m,"gripstone",on[3]==1) R.swap(m,"allyrock",h:HasScepter())
 if on[1]==1 and X.live(h) and not h:HasModifier("modifier_wc_kick") then
  h:SetAttackCapability(DOTA_UNIT_CAP_RANGED_ATTACK)
  R.buff(h,h,"kick",-1,h:FindAbilityByName("earth_spirit_boulder_smash"))
 elseif on[1]==0 then h:RemoveModifierByName("modifier_wc_kick") h:SetAttackCapability(DOTA_UNIT_CAP_MELEE_ATTACK) end
 if not m.physics then
  m.physics=true local t=X.now()
  X.timer(h,0,function()
   if not m.on or not X.live(h) then return end
   local dt=math.min(.065,X.now()-t) t=X.now()
   local steps=math.max(1,math.ceil(dt/.006))
   for i=1,steps do update(m,dt/steps) end return .02
  end,function() m.physics=nil end)
 end
end
function M.tick(m,e,h,on)
 if on[1]==1 then
  m.mags=m.mags or {}
  R.foes(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v)
   local b=v:FindModifierByName("modifier_earth_spirit_magnetize")
   if b then
    m.mags[v]=m.mags[v] or X.now()
    if X.now()-m.mags[v]>=C.magnet then b:Destroy() m.mags[v]=nil end
   else m.mags[v]=nil end
  end)
 end
end
function M.cleanup(m)
 for _,b in ipairs(m.rocks or {}) do X.remove(b.u) end
 m.rocks=nil
 for u,b in pairs(magnets) do
  if b.h==m.h then clearMagnet(u) end
 end
 local h=m.h
 if X.valid(h) and h.wcRoll then
  finishRoll(h,h.wcRoll,false)
 end
end
function M.status(m)
 if m.h.wcRoll then return string.format("Качение %.1f с",math.max(0,m.h.wcRoll.finish-X.now())) end
end
end
