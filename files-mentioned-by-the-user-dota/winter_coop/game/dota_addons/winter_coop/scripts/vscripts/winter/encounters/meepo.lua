-- Normal Encounter #7: Meepo Room (Комната Meepo — §2.3.7 + task §8).
-- Room of ONLY Meepos:
--   - MegaMeepo starts as stack of 5; does NOT split on damage or death (if MegaMeepo dies, ALL riders die with it!).
--   - MegaMeepo Fling (short CD, telegraphed AoE): throws 1 Meepo -> AoE damage + stun -> standalone enemy Meepo;
--     shrinks MegaMeepo by 1 stage per throw (5->4->3->2->1 regular Meepo; stock never refills!).
--   - One of the 4 thrown Meepos (configurable guaranteed 1-of-4 vs 25% chance) digs a DESTRUCTIBLE burrow/hole
--     under itself (registered in EM.objects) from which new Meepos jump out periodically until destroyed.
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")
local ArenaCfg=require("winter.arena_cfg")

local Meepo={
 cfg={
  encounter={
   id="meepo",title="Нора Meepo",duration=180,maxTotalEnemies=56,
   initialWaveCount=3,captainAt=14,reinforceBase=2,reinforceInterval=16,reinforceMinInterval=11,
   pool={"megameepo","meepo"},
  },
  megameepo={
   initialStack=5,          -- Утверждено §2.3.7: MegaMeepo из 5, запас не восстанавливается
   flingCooldown=5.5,       -- П/В: небольшой КД MegaMeepo Fling
   flingRange=820,          -- П/В
   flingTravelTime=0.65,    -- П/В: дуга полёта + телеграф приземления
   flingArcHeight=260,      -- П/В: видимая высота дуги летящего Meepo
   flingRadius=210,         -- П/В
   flingDamage=120,         -- П/В
   flingStun=1.2,           -- П/В
   guaranteedOneHoleOfFour=true, -- П/В (нерешённый вопрос §2.3.7: 1 гарантированный из 4 или независимый шанс 25%)
   independentHoleChance=0.25,
  },
  hole={
   maxActiveHoles=6,        -- П/В: ограничение числа одновременно активных нор
   spawnInterval=4.5,       -- П/В: интервал выпрыгивания новых Meepo из разрушаемой норы
   holeMeeposCanDig=false,  -- П/В (открытый вопрос §2.3.7: выпрыгнувшие из ям новые ямы не копают)
   hp=650,                  -- П/В: разрушаемая нора
  },
  assets={
   units={"npc_winter_megameepo","npc_winter_meepo","npc_winter_meepo_hole"},
   particles={
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
    poof="particles/units/heroes/hero_meepo/meepo_poof_end.vpcf",
    holeAura="particles/units/heroes/hero_meepo/meepo_earthbind.vpcf",
   },
   soundfiles={"soundevents/game_sounds_heroes/game_sounds_meepo.vsndevts"},
   sounds={
    fling="Hero_Meepo.Poof.Channel",
    land="Hero_Meepo.Poof.End00",
    dig="Hero_Meepo.Earthbind.Cast",
   },
  },
 },
 runtime={timers={},megaState={},holes={},activeFlings={},eventTokens={},holeSeq=0},
}

local C=Meepo.cfg
local SESSION="meepo"

local function cleanupFling(flingRec,reason)
 if not flingRec or flingRec.cleaned then return false end
 flingRec.cleaned=true
 Meepo.runtime.activeFlings[flingRec]=nil
 E.cancelBucket(flingRec.timers)
 if flingRec.teleFx then E.cutParticle(flingRec.teleFx,true) flingRec.teleFx=nil end
 if flingRec.arcFx then E.cutParticle(flingRec.arcFx,true) flingRec.arcFx=nil end
 if E.isValid(flingRec.arcEnt) then
  local okW,wd=pcall(require,"winter.wardrobe")
  if okW and wd and wd.clear then pcall(wd.clear,flingRec.arcEnt) end
  if UTIL_Remove then pcall(UTIL_Remove,flingRec.arcEnt) end
 end
 if flingRec.arcOutfit then
  for _,e in pairs(flingRec.arcOutfit) do
   if e and (not e.IsNull or not e:IsNull()) and UTIL_Remove then pcall(UTIL_Remove,e) end
  end
  flingRec.arcOutfit=nil
 end
 flingRec.arcEnt=nil
 local EM=flingRec.manager or E.getEM()
 if flingRec.hzId and EM and EM.objects then
  EM:removeHazard(flingRec.hzId,reason or "fling_cancelled")
  flingRec.hzId=nil
 end
 return true
end

function Meepo.closeHole(oidOrRec,reason)
 local rec=type(oidOrRec)=="table" and oidOrRec or Meepo.runtime.holes[oidOrRec]
 if not rec or rec.closed then return false end
 rec.closed=true
 rec.alive=false
 Meepo.runtime.holes[rec.id]=nil
 if rec.cancel then pcall(rec.cancel) rec.cancel=nil end
 if rec.watchCancel then pcall(rec.watchCancel) rec.watchCancel=nil end
 if rec.fx then
  E.cutParticle(rec.fx,true)
  rec.fx=nil
 end
 local EM=rec.manager or E.getEM()
 if EM and EM.objects and EM.objects:getObject(rec.id) then
  EM.objects:destroyObject(rec.id,reason or "hole_closed",nil)
 elseif E.isValid(rec.unit) and UTIL_Remove then
  pcall(UTIL_Remove,rec.unit)
 end
 rec.unit=nil
 return true
end

function Meepo.onUnitDied(u)
 if not u then return end
 Meepo.runtime.megaState[u]=nil
 local flings={}
 for rec in pairs(Meepo.runtime.activeFlings) do
  if rec.owner==u then flings[#flings+1]=rec end
 end
 for i=1,#flings do cleanupFling(flings[i],"owner_died") end
 local okW,wd=pcall(require,"winter.wardrobe")
 if okW and wd and wd.clear then pcall(wd.clear,u) end
 local holes={}
 for _,rec in pairs(Meepo.runtime.holes) do
  if rec.unit==u then holes[#holes+1]=rec end
 end
 for i=1,#holes do Meepo.closeHole(holes[i],"hole_died") end
end

-- =========================================================================
-- Pure / Testable Core Mechanics (exercised by check_all_encounters.lua)
-- =========================================================================

function Meepo.createMegaState(guaranteedSlot)
 return {
  stack=C.megameepo.initialStack, -- 5
  flingsDone=0,
  holeSlot=guaranteedSlot or math.random(1,4),
  nextFling=0,
 }
end

-- Pure fling step: decrements stack (5->4->3->2->1), never refills, decides whether thrown Meepo digs a hole.
-- Returns (didFling, newStack, shouldDigHole).
function Meepo.consumeMegaFling(state,rollFn)
 if not state or (state.stack or 1)<=1 then return false,(state and state.stack or 1),false end
 state.stack=state.stack-1
 state.flingsDone=(state.flingsDone or 0)+1
 local dig=false
 if C.megameepo.guaranteedOneHoleOfFour then
  dig=(state.flingsDone==state.holeSlot)
 else
  local r=rollFn and rollFn() or math.random()
  dig=(r<=C.megameepo.independentHoleChance)
 end
 return true,state.stack,dig
end

-- =========================================================================
-- Runtime Mechanics: MegaMeepo Fling & Destructible Meepo Burrow/Hole
-- =========================================================================

function Meepo.setupMega(u)
 if not E.isValid(u) or Meepo.runtime.megaState[u] then return end
 local st=Meepo.createMegaState(math.random(1,4))
 Meepo.runtime.megaState[u]=st
 if u.AddNewModifier then
  local m=u:AddNewModifier(u,nil,"modifier_wc_megameepo_stack",{})
  if m then m:SetStackCount(st.stack) end
 end
end

function Meepo.spawnHole(pos,owner,manager)
 local EM=manager or E.getEM()
 local activeCount=0
 for _,h in pairs(Meepo.runtime.holes) do if h.alive then activeCount=activeCount+1 end end
 if activeCount>=C.hole.maxActiveHoles then return nil,"Достигнут лимит активных нор" end

 Meepo.runtime.holeSeq=Meepo.runtime.holeSeq+1
 local oid="meepo_hole_"..Meepo.runtime.holeSeq
 local gp=E.groundPos(pos,nil)
 local teamNum=(E.isValid(owner) and owner.GetTeamNumber and owner:GetTeamNumber()) or DOTA_TEAM_BADGUYS
 local unit=CreateUnitByName and CreateUnitByName("npc_winter_meepo_hole",gp,false,nil,nil,teamNum) or nil
 if E.isValid(unit) then
  if unit.SetBaseMaxHealth then unit:SetBaseMaxHealth(C.hole.hp) end
  if unit.SetMaxHealth then unit:SetMaxHealth(C.hole.hp) end
  if unit.SetHealth then unit:SetHealth(C.hole.hp) end
  if unit.AddNewModifier then unit:AddNewModifier(unit,nil,"modifier_wc_meepo_hole",{}) end
 end
 local fx=E.createParticle(C.assets.particles.holeAura,gp,unit,120,SESSION)
 E.playSound(C.assets.sounds.dig,unit,gp)

 local rec={id=oid,unit=unit,manager=EM,pos={x=gp.x or 0,y=gp.y or 0,z=gp.z or 0},alive=true,closed=false,fx=fx,cancel=nil,watchCancel=nil}
 Meepo.runtime.holes[oid]=rec

 if EM and EM.objects then
  -- Keep particles={} so Meepo.closeHole exclusively owns rec.fx (zero double-destroy with Objects:destroyObject).
  EM:registerObject({
   id=oid,kind="meepo_hole",tag="hole",entity=unit,pos=rec.pos,radius=100,hp=C.hole.hp,maxHp=C.hole.hp,
   targetable=true,destructible=true,particles={},cleanupEntity=true,
   onDestroy=function(_,reason)
    Meepo.closeHole(rec,reason or "object_destroyed")
   end,
  })
 end

 -- Lightweight death watcher: destroys holeAura immediately when hole dies even without unit_died events.
 rec.watchCancel=E.scheduleTimer(Meepo.runtime.timers,0.1,function()
  if rec.closed or not rec.alive then return nil end
  if rec.unit and not E.isAlive(rec.unit) then
   Meepo.closeHole(rec,"hole_died_watch")
   return nil
  end
  return 0.1
 end,function(wasCancelled)
  if wasCancelled and not rec.closed then
   Meepo.closeHole(rec,"hole_watch_cancelled")
  end
 end,SESSION)

 rec.cancel=E.scheduleTimer(Meepo.runtime.timers,C.hole.spawnInterval,function()
  if rec.closed or not rec.alive or (rec.unit and not E.isAlive(rec.unit)) then
   Meepo.closeHole(rec,"hole_dead")
   return nil
  end
  if not E.isAiPaused(rec.unit) and EM then
   local m=EM:spawnUnit("meepo",E.groundPos(rec.pos,nil),{category="ordinary",role="meepo_from_hole"})
   if m then
    m.wcFromHole=true
    E.popParticle(C.assets.particles.poof,rec.pos,m,120)
    E.playSound(C.assets.sounds.land,m,rec.pos)
   end
  end
  return C.hole.spawnInterval
 end,function(wasCancelled)
  if wasCancelled and not rec.closed then
   Meepo.closeHole(rec,"hole_spawn_cancelled")
  end
 end,SESSION)
 return rec,"Выкопана разрушаемая нора Meepo"
end

local function replaceInList(list,oldEnt,newEnt,appendIfMissing)
 if type(list)~="table" then return false end
 local found=false
 for i=1,#list do
  if list[i]==oldEnt then
   list[i]=newEnt
   found=true
  end
 end
 if not found and appendIfMissing then
  list[#list+1]=newEnt
 end
 return found
end

local function replaceMegaWithMeepo(mega,EM,origin,teamNum)
 if not CreateUnitByName then return nil end
 local fwd=mega.GetForwardVector and mega:GetForwardVector() or nil
 local hp=mega.GetHealth and mega:GetHealth() or nil
 local maxHp=mega.GetMaxHealth and mega:GetMaxHealth() or nil
 local aggroTarget=mega.GetAttackTarget and mega:GetAttackTarget() or nil
 local replacement=CreateUnitByName("npc_winter_meepo",E.toVector(origin),false,nil,nil,teamNum)
 if not E.isValid(replacement) then return nil end
 if replacement.GetTeamNumber and replacement.SetTeam and replacement:GetTeamNumber()~=teamNum then
  pcall(replacement.SetTeam,replacement,teamNum)
 end
 if fwd and replacement.SetForwardVector then pcall(replacement.SetForwardVector,replacement,fwd) end
 if maxHp and maxHp>0 then
  if replacement.SetBaseMaxHealth then pcall(replacement.SetBaseMaxHealth,replacement,maxHp) end
  if replacement.SetMaxHealth then pcall(replacement.SetMaxHealth,replacement,maxHp) end
 end
 if hp and hp>0 and replacement.SetHealth then
  local clampedHp=maxHp and maxHp>0 and math.min(maxHp,hp) or hp
  pcall(replacement.SetHealth,replacement,math.max(1,clampedHp))
 end
 replacement.winterFoe=(mega.winterFoe==nil) and true or mega.winterFoe
 replacement.wc="meepo"
 replacement.captain=mega.captain
 replacement.wcCategory=mega.wcCategory
 replacement.wcRole=mega.wcRole
 replacement.wcGroupId=mega.wcGroupId
 replacement.wcTags=mega.wcTags
 replacement.wcAiPaused=mega.wcAiPaused
 replacement.wcTestUnit=mega.wcTestUnit
 replacement.wcTestKind=mega.wcTestKind
 replacement.wcTestSide=mega.wcTestSide
 replacement.wcFromMega=true
 local TT=GameRules and GameRules.WinterTestTools
 if TT then
  if type(TT.spawnedUnits)=="table" then
   replaceInList(TT.spawnedUnits,mega,replacement,false)
  end
  if type(TT.selectedUnit)=="table" and mega.entindex and replacement.entindex then
   local okOld,oldIdx=pcall(mega.entindex,mega)
   local okNew,newIdx=pcall(replacement.entindex,replacement)
   if okOld and okNew and oldIdx~=nil and newIdx~=nil then
    for pid,selIdx in pairs(TT.selectedUnit) do
     if selIdx==oldIdx then TT.selectedUnit[pid]=newIdx end
    end
   end
  end
 end
 if EM then
  if EM.arena then
   replaceInList(EM.arena.foes,mega,replacement,replacement.winterFoe==true)
   replaceInList(EM.arena.units,mega,replacement,true)
  end
  local replacedTemp=false
  if type(EM.tempEntities)=="table" then
   for i=1,#EM.tempEntities do
    local entry=EM.tempEntities[i]
    if entry and entry.ent==mega then
     entry.ent=replacement
     replacedTemp=true
    end
   end
  end
  if not replacedTemp and EM.trackEntity then pcall(EM.trackEntity,EM,replacement,"meepo") end
  if EM.world and EM.world.invalidate then pcall(EM.world.invalidate,EM.world) end
 end
 if E.isAlive(aggroTarget) and replacement.MoveToTargetToAttack then
  pcall(replacement.MoveToTargetToAttack,replacement,aggroTarget)
 end
 Meepo.runtime.megaState[mega]=nil
 local okW,wd=pcall(require,"winter.wardrobe")
 if okW and wd and wd.clear then pcall(wd.clear,mega) end
 if UTIL_Remove then pcall(UTIL_Remove,mega) end
 if FindClearSpaceForUnit then pcall(FindClearSpaceForUnit,replacement,E.toVector(origin),true) end
 return replacement
end

-- MegaMeepo Fling: throws 1 Meepo with AoE stun+damage, shrinks MegaMeepo by 1 stage, may dig hole (§2.3.7).
function Meepo.castMegaFling(mega,targetHero,forceDigHole)
 if not E.isAlive(mega) then return false,"MegaMeepo мёртв" end
 Meepo.setupMega(mega)
 local st=Meepo.runtime.megaState[mega]
 local ok,newStack,digHole=Meepo.consumeMegaFling(st)
 if not ok then return false,"У MegaMeepo закончились Meepo на спине (стадия 1)" end
 if forceDigHole~=nil then digHole=forceDigHole==true end

 -- Sync MegaMeepo stack stage immediately (shrinks 5->4->3->2->1)
 local m=mega.FindModifierByName and mega:FindModifierByName("modifier_wc_megameepo_stack")
 if m then m:SetStackCount(newStack) end

 local origin=E.getPos(mega)
 local target=E.isAlive(targetHero) and targetHero or E.findNearestHero(mega,C.megameepo.flingRange)
 local landRaw=target and E.getPos(target) or {x=origin.x+420,y=origin.y,z=origin.z}
 if E.dist2D(origin,landRaw)>C.megameepo.flingRange then
  local dir=E.flatDir(origin,landRaw)
  landRaw={x=origin.x+dir.x*C.megameepo.flingRange,y=origin.y+dir.y*C.megameepo.flingRange,z=origin.z}
 end
 local EM=E.getEM()
 local courtCenter=EM and EM.arena and EM.arena.center or nil
 if ArenaCfg and ArenaCfg.clampPointToCourt then
  landRaw=ArenaCfg.clampPointToCourt(courtCenter,landRaw)
 end
 local landPos=E.groundPos(landRaw,nil)

 local teamNum=(E.isValid(mega) and mega.GetTeamNumber and mega:GetTeamNumber()) or DOTA_TEAM_BADGUYS
 local caster=mega
 if newStack<=1 then
  -- Replace MegaMeepo with a native KV-equipped npc_winter_meepo (zero runtime prop_dynamic wearables).
  local replaced=replaceMegaWithMeepo(mega,EM,origin,teamNum)
  if replaced then caster=replaced end
 end

 if E.isValid(caster) and caster.FaceTowards then caster:FaceTowards(landPos) end
 if E.isValid(caster) and caster.StartGesture then pcall(function() caster:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
 E.playSound(C.assets.sounds.fling,caster,origin)

 local arcEnt=nil
 local arcOutfit=nil
 if CreateUnitByName then
  arcEnt=CreateUnitByName("npc_winter_meepo",E.toVector(origin),false,caster,caster,teamNum)
  if E.isValid(arcEnt) then
   local okW,wd=pcall(require,"winter.wardrobe")
   if okW and wd and wd.equipUnit and not (wd.usesNativeCreatureWearables and wd.usesNativeCreatureWearables("npc_winter_meepo")) then pcall(wd.equipUnit,arcEnt) end
   arcOutfit=arcEnt.wcOutfit
   if arcEnt.AddNewModifier then
    arcEnt:AddNewModifier(caster,nil,"modifier_wc_enc_helper_fly",{duration=C.megameepo.flingTravelTime+0.25})
   end
  end
 end
 local arcFx=E.createParticle(C.assets.particles.poof,origin,arcEnt,90,SESSION)
 local flingRec={
  owner=caster,
  manager=EM,
  teleFx=E.createParticle(C.assets.particles.telegraph,landPos,nil,C.megameepo.flingRadius,SESSION),
  arcEnt=arcEnt,
  arcOutfit=arcOutfit,
  arcFx=arcFx,
  hzId=nil,
  cleaned=false,
  timers={},
 }
 Meepo.runtime.activeFlings[flingRec]=true
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="megameepo_fling",shape="circle",pos=landPos,radius=C.megameepo.flingRadius,
   owner=caster,expiresAt=E.now()+C.megameepo.flingTravelTime+0.15,severity=3,telegraph=true,tags={"meepo","fling"},
  })
  if hz then flingRec.hzId=hz.id end
 end

 local startT=E.now()
 local travelTime=math.max(0.1,C.megameepo.flingTravelTime)
 local arcHeight=C.megameepo.flingArcHeight or 260
 E.scheduleTimer(flingRec.timers,0.03,function()
  if not E.isAlive(caster) or flingRec.cleaned then
   if not flingRec.cleaned then cleanupFling(flingRec,"owner_died") end
   return nil
  end
  local f=math.min(1,(E.now()-startT)/travelTime)
  local arcZ=4*arcHeight*f*(1-f)
  local cur=E.toVector({
   x=(origin.x or 0)+((landPos.x or 0)-(origin.x or 0))*f,
   y=(origin.y or 0)+((landPos.y or 0)-(origin.y or 0))*f,
   z=(origin.z or 0)+((landPos.z or 0)-(origin.z or 0))*f+arcZ,
  })
  if E.isValid(flingRec.arcEnt) and flingRec.arcEnt.SetAbsOrigin then flingRec.arcEnt:SetAbsOrigin(cur) end
  if flingRec.arcFx and ParticleManager then ParticleManager:SetParticleControl(flingRec.arcFx,0,cur) end
  if f<1 then return 0.03 end

  cleanupFling(flingRec,"fling_landed")
  E.popParticle(C.assets.particles.poof,landPos,nil,C.megameepo.flingRadius)
  E.playSound(C.assets.sounds.land,nil,landPos)

  local hitTeam=(E.isValid(caster) and caster.GetTeamNumber and caster:GetTeamNumber()) or teamNum
  for _,h in ipairs(E.findOpposingHeroes(hitTeam,landPos,C.megameepo.flingRadius)) do
   if ApplyDamage then ApplyDamage({victim=h,attacker=(E.isValid(caster) and caster) or h,damage=C.megameepo.flingDamage,damage_type=DAMAGE_TYPE_MAGICAL}) end
   if E.isAlive(h) and h.AddNewModifier then
    h:AddNewModifier((E.isValid(caster) and caster) or nil,nil,"modifier_stunned",{duration=C.megameepo.flingStun})
   end
  end
  if EM then
   EM:spawnUnit("meepo",landPos,{category="ordinary",role="flung_meepo",bypassLimits=true})
  end
  if digHole then
   Meepo.spawnHole(landPos,caster,EM)
  end
  return nil
 end,function(wasCancelled)
  if wasCancelled and not flingRec.cleaned then
   cleanupFling(flingRec,"fling_cancelled")
  end
 end,SESSION)
 return true,"MegaMeepo бросил Meepo (осталось в стопке: "..newStack..(digHole and ", выкопает нору!" or "")..")",flingRec
end

function Meepo.clearAll()
 local flings={}
 for rec in pairs(Meepo.runtime.activeFlings) do flings[#flings+1]=rec end
 for i=1,#flings do cleanupFling(flings[i],"clear_all") end
 Meepo.runtime.activeFlings={}
 local holes={}
 for _,rec in pairs(Meepo.runtime.holes) do holes[#holes+1]=rec end
 for i=1,#holes do Meepo.closeHole(holes[i],"clear_all") end
 Meepo.runtime.holes={}
 E.cancelBucket(Meepo.runtime.timers)
 E.clearSession(SESSION,true)
 Meepo.runtime.megaState={}
 local EM=E.getEM()
 if EM and EM.events then
  for _,rec in ipairs(Meepo.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Meepo.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Meepo.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",useActDensity=true,
  duration=C.encounter.duration,pool=C.encounter.pool,captain="megameepo",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={megameepo=4}},
  onStart=function(manager,state)
   Meepo.clearAll()
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.unit then Meepo.onUnitDied(d.unit) end
   end)
   Meepo.runtime.eventTokens[#Meepo.runtime.eventTokens+1]={kind="unit_died",token=tok}
   manager:queueGroup({groupId="meepo_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool={"megameepo","meepo","meepo"},category="ordinary",telegraphed=true})
   manager:scheduleCaptain("megameepo",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,useActDensity=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=state.liveCap or C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   local holes={}
   for _,rec in pairs(Meepo.runtime.holes) do holes[#holes+1]=rec end
   for i=1,#holes do
    if holes[i].unit and not E.isAlive(holes[i].unit) then
     Meepo.closeHole(holes[i],"hole_died_tick")
    end
   end
   local deadMegas={}
   for mu in pairs(Meepo.runtime.megaState) do
    if not E.isAlive(mu) then deadMegas[#deadMegas+1]=mu end
   end
   for i=1,#deadMegas do Meepo.runtime.megaState[deadMegas[i]]=nil end
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if E.isAlive(u) and u.wc=="megameepo" then
     Meepo.setupMega(u)
     local st=Meepo.runtime.megaState[u]
     if not E.isAiPaused(u) and st.stack>1 and t>=(st.nextFling or 0) then
      local h,d=E.findNearestHero(u,C.megameepo.flingRange)
      if h and d<=C.megameepo.flingRange then
       st.nextFling=t+C.megameepo.flingCooldown
       Meepo.castMegaFling(u,h)
      end
     end
    end
   end
  end,
  onCleanup=function() Meepo.clearAll() end,
 }
end

function Meepo.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({
  kind="megameepo",unitName="npc_winter_megameepo",title="MegaMeepo (стопка из 5)",encounterId="meepo",category="captain",
  onSpawn=function(u) Meepo.setupMega(u) end,
  abilities={
   {id="fling",label="MegaMeepo Fling (бросить 1)",run=function(u,ctx) return Meepo.castMegaFling(u,ctx.hero) end},
   {id="fling_hole",label="Fling + гарантированная нора",run=function(u,ctx) return Meepo.castMegaFling(u,ctx.hero,true) end},
  },
 })
 TT:registerUnit({kind="meepo",unitName="npc_winter_meepo",title="Обычный Meepo",encounterId="meepo",category="ordinary"})
 TT:registerProvider({
  id="meepo",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="meepo.start",label="Запустить комнату Meepo",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="meepo"}) end},
   {id="meepo.stop",label="Остановить Meepo",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="meepo.restart",label="Перезапустить Meepo",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="meepo" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="meepo.spawn_megameepo",label="Создать MegaMeepo (5)",params={{name="count",type="number",default=1,min=1,max=4}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="megameepo",side="enemy",count=p.count or 1}) end},
   {id="meepo.spawn_meepo",label="Создать обычного Meepo",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="meepo",side="enemy",count=p.count or 1}) end},
   {id="meepo.cast_fling",label="MegaMeepo: бросить Meepo",isAvailable=function(ctx) return E.findUnitByKind(ctx,"megameepo")~=nil end,run=function(ctx) return Meepo.castMegaFling(E.findUnitByKind(ctx,"megameepo"),ctx.hero) end},
   {id="meepo.spawn_hole",label="Создать разрушаемую нору",requiresTarget="hero",run=function(ctx)
    local p=E.getPos(ctx.hero)
    local _,msg=Meepo.spawnHole({x=p.x+260,y=p.y,z=p.z},nil,ctx.encounters)
    return true,msg
   end},
   {id="meepo.clear_all",label="Очистить комнату Meepo",run=function(ctx) Meepo.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Meepo.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 PrecacheResource("model","models/heroes/meepo/meepo.vmdl",ctx)
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Meepo.init(TT)
 Registry.register(Meepo.buildDefinition())
 Meepo.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Meepo
