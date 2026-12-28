local X=require("winter.pack_common")
local C=require("winter.second_cfg")
local Y={cfg=C,limit={bane=4,pudge=4,lycan=4,templar_assassin=4,lich=4,bounty_hunter=4,drow_ranger=4}}
local art={shardCrystal="tusk/tusk_ice_shards_crystal",shardProj="tusk/tusk_ice_shards_projectile",shardBurst="tusk/tusk_ice_shards_ground_burst",iceCore="lich/lich_chain_frost_c",iceRing="lich/lich_chain_frost_rings",hook="pudge/pudge_meathook",hookhit="pudge/pudge_meathook_impact",rot="pudge/pudge_rot",
 wolves="lycan/lycan_summon_wolves_spawn",rage="troll_warlord/troll_warlord_battletrance_buff",ragecast="troll_warlord/troll_warlord_battletrance_cast",
 snowroll="tusk/tusk_snowball",snowend="tusk/tusk_snowball_destroy",nova="lich/lich_frost_nova",orb="lich/lich_chain_frost",orbHit="lich/lich_chain_frost_explode",
 frostbite="crystalmaiden/maiden_frostbite",frosthit="drow/drow_frost_arrow_explosion",heavy="windrunner/windrunner_spell_powershot",shard="tusk/tusk_ice_shards_model",
 msProj="drow/drow_multishot_proj_linear_proj",msLaunch="drow/drow_multishot_proj_launch",msHit="drow/drow_multishot_proj_explosion",
 embrace="winter_wyvern/wyvern_cold_embrace_buff"}
for k,path in pairs(art) do X.fx[k]="particles/units/heroes/hero_"..path..".vpcf" end
X.models.snow="models/particle/snowball.vmdl"
local P=require("winter.second_pudge")
local L=require("winter.second_lycan")
local I=require("winter.second_lich")
local D=require("winter.second_drow")
Y.pudge=P Y.lycan=L Y.lich=I Y.drow=D
function Y.precache(ctx)
 PrecacheModel("models/heroes/tiny/tiny_01/tiny_empty.vmdl",ctx)
 PrecacheModel("models/props_frostivus/frostivus_snowman.vmdl",ctx)
 PrecacheModel("models/particle/snowball.vmdl",ctx)
 PrecacheModel("models/heroes/crystal_maiden/crystal_maiden_ice.vmdl",ctx)
 PrecacheModel("models/particle/ice_shards.vmdl",ctx)
 PrecacheResource("particle","particles/econ/events/frostivus/frostivus_snowman_cast.vpcf",ctx)
 PrecacheResource("particle","particles/hw_fx/snowball_summon_aoe_snow_burst.vpcf",ctx)
 PrecacheResource("particle","particles/generic_gameplay/winter_effects_snow_kickup.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_jakiro/jakiro_ice_path_b.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_drow/drow_frost_arrow_explosion.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_snowball_destroy.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_ice_shards_base.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_ice_shards_projectile.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_ice_shards_model.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_ice_shards_crystal.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_ice_shards_ground_burst.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_drow/drow_multishot_proj_linear_proj.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_drow/drow_multishot_proj_launch.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_drow/drow_multishot_proj_explosion.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker_model.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_lich/lich_chain_frost_frostbound_marker_ring.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_lich/lich_ambient_ball_glow.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_lich/lich_chain_frost_trail.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_ringmaster/ringmaster_innate_whoopee_cushion_cloud.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_ringmaster/ringmaster_innate_whoopee_cushion_burst.vpcf",ctx)
 PrecacheUnitByNameSync("npc_wc_ball",ctx)
 PrecacheUnitByNameSync("npc_wc_gust_ice",ctx)
 for _,k in ipairs({"tusk","crystalmaiden","pudge","lycan","troll_warlord","drowranger","lich","winter_wyvern"}) do
  PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_"..k..".vsndevts",ctx)
 end
 require("winter.partners").precache(ctx)
end
function Y.test()
 local h={GetHealthPercent=function() return 50 end,GetPlayerOwnerID=function() return 1 end,GetTeamNumber=function() return 2 end}
 assert(D.bonus({marks={}},h)==0)
 local wolf={IsNull=function() return false end,IsAlive=function() return true end,IsIllusion=function() return false end,
  GetTeamNumber=h.GetTeamNumber,GetPlayerOwnerID=h.GetPlayerOwnerID,GetUnitName=function() return "npc_dota_lycan_wolf4" end}
 assert(L.own(h,wolf))
 wolf.wcSpent=true assert(not L.own(h,wolf)) wolf.wcSpent=false
 wolf.GetPlayerOwnerID=function() return 2 end assert(not L.own(h,wolf))
 wolf.GetPlayerOwnerID=h.GetPlayerOwnerID wolf.IsAlive=function() return false end assert(not L.own(h,wolf))
 local m={kind="pudge",h=h,belly={{at=X.now()+C.pudge.digest}},GetStackCount=function() return 3 end}
 assert(Y.status(m):find("1/4"))
 assert(C.lich.ice*C.lich.regen==25 and #C.partners.heroes==4)
 print("[WC] second logic checks passed")
end
local function isBlockedLichVitalOrder(e)
 local pid=e and e.issuer_player_id_const
 if not pid or pid<0 then return false end
 local ot=e.order_type
 if not ot or (
  ot~=DOTA_UNIT_ORDER_CAST_TARGET and
  ot~=DOTA_UNIT_ORDER_CAST_NO_TARGET and
  ot~=DOTA_UNIT_ORDER_CAST_POSITION and
  ot~=DOTA_UNIT_ORDER_CAST_TARGET_TREE and
  ot~=DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION
 ) then return false end
 local a=(e.entindex_ability or -1)>0 and EntIndexToHScript(e.entindex_ability)
 if not X.valid(a) then return false end
 local okG,G=pcall(require,"winter.gifts")
 local m=okG and G and G.mods and G.mods[pid]
 if not (m and m.kind=="lich" and m.on and m.on[4]==1 and X.live(m.h)) then return false end
 local caster=a.GetCaster and a:GetCaster() or nil
 local belongsToLich=false
 if caster~=nil then
  belongsToLich=(caster==m.h)
 else
  for _,idx in pairs(e.units or {}) do
   if EntIndexToHScript(idx)==m.h then belongsToLich=true break end
  end
 end
 if not belongsToLich then return false end
 local okR,R=pcall(require,"winter.roster")
 local lichMod=okR and R and R.modules and R.modules.lich
 if lichMod and lichMod.canAffordAbility then
  local canAfford,cost=lichMod.canAffordAbility(m.h,a,pid)
  if not canAfford then
   local pl=PlayerResource and PlayerResource.GetPlayer and PlayerResource:GetPlayer(pid)
   if pl and CustomGameEventManager and CustomGameEventManager.Send_ServerToPlayer then
    CustomGameEventManager:Send_ServerToPlayer(pl,"wc_ui_feedback",{
     ok=0,
     category="vital_mana",
     reason="not_enough_vital_mana",
     cost=cost or 0,
     message="Недостаточно жизненной маны",
    })
   end
   return true
  end
 end
 return false
end
local _cachedProfiler=nil
local function classifyProfilerCast(name)
 if type(name)~="string" or name=="" or name=="wc_exit" or name=="wc_client" then return nil end
 if name=="rubick_fade_bolt" then return "cast_damage" end
 if name:find("stun") or name:find("bolt") or name:find("hook") or name:find("hex") or name:find("silence")
  or name:find("grip") or name:find("sleep") or name:find("chronosphere") or name:find("roar")
  or name:find("tornado") or name:find("coil") or name:find("fissure") or name:find("stomp")
  or name:find("orchid") or name:find("bloodthorn") or name:find("abyssal") or name:find("sheepstick")
  or name:find("atos") or name:find("gungnir") or name:find("telekinesis") or name:find("lift") or name:find("net") then
  return "cast_control"
 end
 if name:find("shield") or name:find("heal") or name:find("warcry") or name:find("tether") or name:find("link")
  or name:find("phase") or name:find("embrace") or name:find("black_king_bar") or name:find("satanic")
  or name:find("glimmer") or name:find("lotus") or name:find("force_staff") or name:find("mekansm")
  or name:find("greaves") or name:find("pipe") or name:find("crimson") or name:find("ghost")
  or name:find("armor") or name:find("flesh_heap") or name:find("favor") then
  return "cast_defensive"
 end
 return "cast_damage"
end
local function recordHeroProfilerOrder(e)
 pcall(function()
  local pid=type(e)=="table" and e.issuer_player_id_const
  if type(pid)~="number" or pid<0 then return end
  local ot=e.order_type
  if not ot then return end
  local chosen=nil
  if type(e.units)=="table" then
   for _,idx in pairs(e.units) do
    local u=type(idx)=="number" and EntIndexToHScript(idx) or nil
    if X.valid(u) then
     if not chosen then chosen=u end
     if u.IsRealHero and u:IsRealHero() then chosen=u break end
    end
   end
  end
  if not X.valid(chosen) then return end
  local function d2(a,b)
   local dx=(a.x or 0)-(b.x or 0)
   local dy=(a.y or 0)-(b.y or 0)
   return math.sqrt(dx*dx+dy*dy)
  end
  local function toXY(p)
   local tp=type(p)
   if tp~="table" and tp~="userdata" then return nil end
   local okX,px=pcall(function() return p.x end)
   local okY,py=pcall(function() return p.y end)
   if okX and okY and type(px)=="number" and type(py)=="number" then return {x=px,y=py} end
   return nil
  end
  local function getPosSafe(u)
   if not X.valid(u) then return nil end
   if u.GetAbsOrigin then
    local okP,p=pcall(u.GetAbsOrigin,u)
    if okP then
     local xy=toXY(p)
     if xy then return xy end
    end
   end
   return toXY(u.pos)
  end
  local function classifyTarget(t)
   if not X.valid(t) then return nil end
   if (X.isBoss and X.isBoss(t)) or t.boss or t.wcCategory=="boss" then return "boss" end
   if t.captain or t.wcCategory=="captain" or t.wcRole=="captain" then return "captain" end
   local k=tostring(t.wc or t.kind or "")
   if t.wcRole=="caster" or k=="troll_net" or k=="wildwing_ripper" or k=="shaman" or k=="troll_priest" or k=="treant_mage" or k=="meepo_caster" then
    return "caster"
   end
   return "creep"
  end
  local hpRatio=1.0
  if chosen.GetHealth and chosen.GetMaxHealth then
   local okH,hp=pcall(chosen.GetHealth,chosen)
   local okM,maxHp=pcall(chosen.GetMaxHealth,chosen)
   if okH and okM and type(hp)=="number" and type(maxHp)=="number" and maxHp>0 then
    hpRatio=math.max(0,math.min(1,hp/maxHp))
   end
  end
  local hpPct=hpRatio*100
  local hPos=getPosSafe(chosen)
  local targetEnt=nil
  local tIdx=tonumber(e.entindex_target) or -1
  if tIdx>0 and EntIndexToHScript then
   local te=EntIndexToHScript(tIdx)
   if X.valid(te) then targetEnt=te end
  end
  local foeCount,nearestFoe,nearestDist=0,nil,math.huge
  if hPos and X.all and chosen.GetTeamNumber then
   local okF,foes=pcall(X.all,chosen,hPos,1200)
   if okF and type(foes)=="table" then
    for _,f in ipairs(foes) do
     if X.live(f) and f~=chosen then
      foeCount=foeCount+1
      local fp=getPosSafe(f)
      local fd=fp and d2(hPos,fp) or math.huge
      if fd<nearestDist then nearestDist=fd nearestFoe=f end
     end
    end
   end
  end
  if foeCount==0 and X.valid(targetEnt) and targetEnt~=chosen and X.live(targetEnt) then
   foeCount=1
   nearestFoe=targetEnt
   local tp=getPosSafe(targetEnt)
   if hPos and tp then nearestDist=d2(hPos,tp) end
  end
  local coarseCtx="neutral"
  if hpRatio<0.35 then
   coarseCtx="low_hp"
  elseif foeCount>=2 then
   coarseCtx="clustered"
  elseif foeCount==1 then
   coarseCtx="duel"
  end
  local isRanged=false
  if chosen.IsRangedAttacker then
   local okR,isR=pcall(chosen.IsRangedAttacker,chosen)
   if okR and isR then isRanged=true end
  end
  local actionKind,castName,range,targetKind=nil,nil,nil,nil
  local oAtkT=rawget(_G,"DOTA_UNIT_ORDER_ATTACK_TARGET")
  local oAtkM=rawget(_G,"DOTA_UNIT_ORDER_ATTACK_MOVE")
  local oMovP=rawget(_G,"DOTA_UNIT_ORDER_MOVE_TO_POSITION")
  local oMovT=rawget(_G,"DOTA_UNIT_ORDER_MOVE_TO_TARGET")
  local oHold=rawget(_G,"DOTA_UNIT_ORDER_HOLD_POSITION")
  local oStop=rawget(_G,"DOTA_UNIT_ORDER_STOP")
  local oCastT=rawget(_G,"DOTA_UNIT_ORDER_CAST_TARGET")
  local oCastP=rawget(_G,"DOTA_UNIT_ORDER_CAST_POSITION")
  local oCastN=rawget(_G,"DOTA_UNIT_ORDER_CAST_NO_TARGET")
  local oCastV=rawget(_G,"DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION")
  if ot==oAtkT then
   local ref=targetEnt or nearestFoe
   local rp=getPosSafe(ref)
   if hPos and rp then range=d2(hPos,rp) elseif nearestDist<math.huge then range=nearestDist end
   targetKind=classifyTarget(ref)
   actionKind=(isRanged and range and range>320) and "hold_attack" or "engage_melee"
  elseif ot==oAtkM then
   local dest=(type(e.position_x)=="number" and type(e.position_y)=="number") and {x=e.position_x,y=e.position_y} or nil
   local fp=getPosSafe(nearestFoe)
   if hPos and fp then
    range=d2(hPos,fp)
    targetKind=classifyTarget(nearestFoe)
    local nextD=dest and d2(dest,fp) or range
    actionKind=(isRanged and nextD>320) and "hold_attack" or "engage_melee"
   elseif hPos and dest then
    range=d2(hPos,dest)
    actionKind=isRanged and "hold_attack" or "engage_melee"
   end
  elseif ot==oMovP or ot==oMovT then
   local dest=(ot==oMovT and getPosSafe(targetEnt)) or ((type(e.position_x)=="number" and type(e.position_y)=="number") and {x=e.position_x,y=e.position_y} or nil)
   local fp=getPosSafe(nearestFoe)
   if hPos and fp and dest then
    local curD=d2(hPos,fp)
    local nextD=d2(dest,fp)
    range=curD
    targetKind=classifyTarget(nearestFoe)
    if nextD>curD+40 then
     actionKind=(hpRatio<0.35) and "retreat_low_hp" or "kite_range"
    elseif nextD+40<curD and (curD<=380 or nextD<=280) then
     actionKind="engage_melee"
    end
   end
  elseif ot==oHold or ot==oStop then
   if nearestFoe and nearestDist<=900 then
    range=nearestDist
    targetKind=classifyTarget(nearestFoe)
    actionKind="hold_attack"
   end
  elseif ot==oCastT or ot==oCastP or ot==oCastN or ot==oCastV then
   local abIdx=tonumber(e.entindex_ability) or -1
   local a=abIdx>0 and EntIndexToHScript(abIdx) or nil
   if X.valid(a) and a.GetAbilityName then
    castName=a:GetAbilityName()
    actionKind=classifyProfilerCast(castName)
    local ref=targetEnt or nearestFoe
    if ot==oCastT and hPos and getPosSafe(ref) then
     range=d2(hPos,getPosSafe(ref))
    elseif (ot==oCastP or ot==oCastV) and hPos and type(e.position_x)=="number" and type(e.position_y)=="number" then
     range=d2(hPos,{x=e.position_x,y=e.position_y})
    elseif nearestDist<math.huge then
     range=nearestDist
    end
    targetKind=classifyTarget(ref)
   end
  end
  if not actionKind then return end
  if _cachedProfiler==nil then
   local okP,prof=pcall(require,"winter.ai.player_profiler")
   _cachedProfiler=(okP and type(prof)=="table" and type(prof.recordMatchAction)=="function") and prof or false
  end
  if _cachedProfiler then
   local nowT=(X.now and X.now()) or 0
   local heroName=chosen.GetUnitName and chosen:GetUnitName() or nil
   local bucket=(targetKind=="boss") and "pve_boss" or "pve_normal"
   _cachedProfiler.recordMatchAction(pid,actionKind,castName,nowT,{
    hpPct=hpPct,
    range=range,
    coarseCtx=coarseCtx,
    targetKind=targetKind,
    bucket=bucket,
    heroName=heroName,
   })
  end
 end)
end
-- Named handler invoked by addon_game_mode.lua's unified SetExecuteOrderFilter (and standalone Y.init tests).
function Y.ExecuteOrderFilter(e)
 if type(e)~="table" then return true end
 if e.order_type==DOTA_UNIT_ORDER_ATTACK_TARGET then
  local target=(e.entindex_target or -1)>0 and EntIndexToHScript(e.entindex_target)
  for _,idx in pairs(e.units or {}) do
   local h=EntIndexToHScript(idx)
   if h and h.wcLiftTarget and not h.wcLiftTarget:IsNull() and h.wcLiftTarget:entindex()==e.entindex_target then return false end
   if X.valid(h) and X.live(target) and not h:HasModifier("modifier_wc_rage") then
    L.onAttackOrder(h,target)
   end
  end
 end
 if require("winter.roster").bossOrder(e) or require("winter.roster").steer(e) then return false end
 if (e.issuer_player_id_const or -1)>=0 and (
  e.order_type==DOTA_UNIT_ORDER_CAST_TARGET or
  e.order_type==DOTA_UNIT_ORDER_CAST_NO_TARGET or
  e.order_type==DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO
 ) then
  local a=(e.entindex_ability or -1)>0 and EntIndexToHScript(e.entindex_ability)
  if X.valid(a) and a.GetAbilityName and a:GetAbilityName()=="bounty_hunter_jinada" then
   local okG,G=pcall(require,"winter.gifts")
   local m=okG and G and G.mods and G.mods[e.issuer_player_id_const]
   if m and m.bhWheelOpen and X.now()<=(m.bhWheelUntil or 0) then
    return false
   end
  end
 end
 if isBlockedLichVitalOrder(e) then return false end
 if e.order_type==DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION then
  for _,idx in pairs(e.units or {}) do
   local h=EntIndexToHScript(idx)
   local a=(e.entindex_ability or -1)>0 and EntIndexToHScript(e.entindex_ability)
   if X.valid(h) and e.position_x and e.position_y then
    local vec=Vector(e.position_x,e.position_y,e.position_z or 0)
    local aName=X.valid(a) and a.GetAbilityName and a:GetAbilityName() or nil
    if aName then
     h.wcVectors=h.wcVectors or {}
     h.wcVectors[aName]={ pos=vec, at=X.now() }
    end
    if h:FindAbilityByName("wc_snow") and (not aName or aName=="wc_snow") then
     h.wcVector=vec h.wcVectorAt=X.now()
     X.log("VECTOR_ORDER",h,nil,h.wcVector)
    elseif aName then
     X.log("VECTOR_ORDER",h,nil,aName,vec)
    end
   end
  end
 end
 if (e.issuer_player_id_const or -1)<0 then return true end
 -- Drow G3 sliding Multishot: right-click move/attack steers aim instead of cancelling; Stop/Hold cancels cleanly.
 local ot=e.order_type
 local oMoveP=rawget(_G,"DOTA_UNIT_ORDER_MOVE_TO_POSITION")
 local oAtkM=rawget(_G,"DOTA_UNIT_ORDER_ATTACK_MOVE")
 local oMoveT=rawget(_G,"DOTA_UNIT_ORDER_MOVE_TO_TARGET")
 local oAtkT=rawget(_G,"DOTA_UNIT_ORDER_ATTACK_TARGET")
 local oStop=rawget(_G,"DOTA_UNIT_ORDER_STOP")
 local oHold=rawget(_G,"DOTA_UNIT_ORDER_HOLD_POSITION")
 local isSteerOrder=(ot~=nil and (ot==oMoveP or ot==oAtkM or ot==oMoveT or ot==oAtkT))
 local isCancelOrder=(ot~=nil and (ot==oStop or ot==oHold))
 local steeredDrow=false
 for _,idx in pairs(e.units or {}) do
  local u=EntIndexToHScript(idx)
  if X.valid(u) and u.HasModifier and not u.wcRageOrder and u:HasModifier("modifier_wc_rage") then return false end
  if X.valid(u) and u.wcDrowSlideSession and not u.wcDrowSlideSession.cleaned then
   if isCancelOrder then
    local gm=u.FindModifierByName and u:FindModifierByName("modifier_winter_gifts") or nil
    D.stopSlide(gm or {h=u},"interrupted")
   elseif isSteerOrder then
    local dest=nil
    if (ot==oMoveT or ot==oAtkT) and (e.entindex_target or -1)>0 then
     local tgt=EntIndexToHScript(e.entindex_target)
     if X.valid(tgt) and tgt.GetAbsOrigin then dest=tgt:GetAbsOrigin() end
    elseif e.position_x and e.position_y then
     dest=Vector(e.position_x,e.position_y,e.position_z or 0)
    end
    if dest then
     u.wcDrowAim={token=u.wcDrowSlideSession.token,targetPos=dest,updatedAt=X.now()}
     steeredDrow=true
    end
   end
  end
 end
 if steeredDrow then return false end
 recordHeroProfilerOrder(e)
 return true
end
function Y.init(mode)
 for _,name in ipairs({"gust_ice","inside","rage","pounce_rush","orbit","satellite","arrows","bite_ice"}) do
  LinkLuaModifier("modifier_wc_"..name,"wc_second",LUA_MODIFIER_MOTION_NONE)
 end
 if mode and mode.SetExecuteOrderFilter then
  mode:SetExecuteOrderFilter(function(_,e)
   return Y.ExecuteOrderFilter(e)
  end,Y)
 end
end
local function swap(m,key,k,alt,enabled)
 local h=m.h
 local o=h:FindAbilityByName(k)
 if (m[key] or false)==enabled then
  local a=enabled and h:FindAbilityByName(alt)
  if a and o and a:GetLevel()>o:GetLevel() then o:SetLevel(a:GetLevel()) end
  return
 end
 if not o or o:GetLevel()==0 then return end
 local a=h:FindAbilityByName(alt) or h:AddAbility(alt)
 if not a then return end
 local prev=enabled and o or a
 local curr=enabled and a or o
 curr:SetLevel(prev:GetLevel())
 local cd=prev:GetCooldownTimeRemaining()
 h:SwapAbilities(k,alt,not enabled,enabled)
 prev:SetHidden(true) curr:SetHidden(false)
 curr:EndCooldown() if cd>0 then curr:StartCooldown(cd) end
 m[key]=enabled
 X.log("SWAP2",h,nil,alt,enabled)
end
function Y.sync(m)
 local h=m.h
 if m.kind=="pudge" then
  swap(m,"hookSwap","pudge_meat_hook","wc_reverse_hook",m.on[1]==1)
  if m.on[3]==0 then P.empty(m,"off") end
 elseif m.kind=="lich" then
  if h.wcOrbit and m.on[3]==1 then return end
  if m.on[3]==0 then I.finish(h) end
  swap(m,"snowSwap","lich_frost_nova","wc_snow",m.on[1]==1)
  swap(m,"orbSwap","lich_chain_frost","wc_orbit",m.on[3]==1)
 elseif m.kind=="drow_ranger" then
  -- R7 §17.3.9 / W2-1: Swap native drow_ranger_multishot <-> wc_drow_slide_multishot when Gift 3 toggles.
  if m.on[3]==0 then D.stopSlide(m,"gift_disabled") end
  swap(m,"msSwap","drow_ranger_multishot","wc_drow_slide_multishot",m.on[3]==1)
 elseif m.kind=="lycan" then
  local o=h:FindAbilityByName("lycan_feral_impulse")
  local wantUnified=(m.on[4]==1)
  local wasSwapped=m.pounceSwap or false
  if o and (o:GetLevel()>0 or wasSwapped) then
   if wantUnified then
    if not wasSwapped then
     m.feralSavedLevel=o:GetLevel()
     swap(m,"pounceSwap","lycan_feral_impulse","wc_lycan_pounce",true)
    end
    local a=h:FindAbilityByName("wc_lycan_pounce")
    if a and m.pounceSwap then
     m.feralSavedLevel=math.max(m.feralSavedLevel or 1,a:GetLevel(),o:GetLevel())
     if not wasSwapped and a.GetAutoCastState and not a:GetAutoCastState() then a:ToggleAutoCast() end
     a:SetHidden(false)
     a:SetActivated(true)
     o:SetHidden(true)
     o:SetLevel(0)
     o:SetActivated(false)
    end
   else
    local a=h:FindAbilityByName("wc_lycan_pounce")
    if wasSwapped then
     local restoreLvl=math.max(1,m.feralSavedLevel or 1,(a and a:GetLevel()) or 1)
     o:SetLevel(restoreLvl)
     swap(m,"pounceSwap","lycan_feral_impulse","wc_lycan_pounce",false)
     if o:GetLevel()<restoreLvl then o:SetLevel(restoreLvl) end
    end
    if a then
     a:SetHidden(true)
     a:SetActivated(false)
    end
    o:SetHidden(false)
    o:SetActivated(true)
    if not m.pounceSwap then m.feralSavedLevel=nil end
   end
  else
   -- Fallback if Feral Impulse is unlearned (level 0): keep wc_lycan_pounce available when gift 4 is active without duplicating a learned slot.
   local a=h:FindAbilityByName("wc_lycan_pounce")
   if not a and wantUnified then
    a=h:AddAbility("wc_lycan_pounce")
    if a then
     a:SetLevel(1)
     if a.GetAutoCastState and not a:GetAutoCastState() then a:ToggleAutoCast() end
    end
   end
   if a then
    if a:GetLevel()<1 and wantUnified then a:SetLevel(1) end
    a:SetHidden(not wantUnified)
    a:SetActivated(wantUnified)
   end
  end
 end
end
function Y.status(m)
 local h=m.h
 if m.kind=="pudge" then
  local t={}
  for _,v in ipairs(m.belly or {}) do table.insert(t,math.max(0,math.ceil(v.at-X.now()))) end
  return "Внутри "..#t.."/"..C.pudge.slots.."   +"..m:GetStackCount().." силы\n"..table.concat(t," / ")..(#t>0 and " с" or "")
 elseif m.kind=="lich" then
  if h.wcOrbit then
   return "Q • перескоки: "..h.wcOrbit.left.."   W • выйти"
  end
 elseif m.kind=="lycan" then
  local cd=math.ceil((m.rageAt or -100)-X.now())
  local rageTxt=h:HasModifier("modifier_wc_rage") and "Бешенство • цель выбирается автоматически" or cd>0 and "Бешенство через "..cd.." с" or "Бешенство активируется через Howl"
  if m:has("lycan",4) then
   local autoTxt=L.isAutoPounceEnabled(h) and "Авто-прыжок ВКЛ" or "Авто-прыжок ВЫКЛ"
   return rageTxt.."   |   Наскок: "..autoTxt
  end
  return rageTxt
 elseif m.kind=="drow_ranger" then
  return (m:has("drow_ranger",3) and "Скользящий обстрел" or "")..(m:has("drow_ranger",4) and ("  Метки "..(m.markCount or 0)) or "")
 end
 return ""
end
function Y.cleanup(m,reason)
 if not m then return end
 if m.kind=="pudge" then P.cleanup(m,reason) end
 if m.kind=="lich" then I.finish(m.h) end
 if m.kind=="lycan" then L.cleanup(m) end
 if m.kind=="drow_ranger" then D.cleanup(m,reason) end
end
return Y
