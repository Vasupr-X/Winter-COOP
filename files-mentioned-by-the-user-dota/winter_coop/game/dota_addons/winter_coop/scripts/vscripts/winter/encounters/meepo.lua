-- Normal Encounter #7: Meepo Room (Комната Meepo — §2.3.7 + task §8).
-- Room of ONLY Meepos:
--   - MegaMeepo starts as stack of 5; does NOT split on damage or death (if MegaMeepo dies, ALL riders die with it!).
--   - MegaMeepo Fling (short CD, telegraphed AoE): throws 1 Meepo -> AoE damage + stun -> standalone enemy Meepo;
--     shrinks MegaMeepo by 1 stage per throw (5->4->3->2->1 regular Meepo; stock never refills!).
--   - One of the 4 thrown Meepos (configurable guaranteed 1-of-4 vs 25% chance) digs a DESTRUCTIBLE burrow/hole
--     under itself (registered in EM.objects) from which new Meepos jump out periodically until destroyed.
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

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
 runtime={timers={},megaState={},holes={},holeSeq=0},
}

local C=Meepo.cfg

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
 local fx=E.createParticle(C.assets.particles.holeAura,gp,unit,120)
 E.playSound(C.assets.sounds.dig,unit,gp)

 local rec={id=oid,unit=unit,pos={x=gp.x or 0,y=gp.y or 0,z=gp.z or 0},alive=true,fx=fx,cancel=nil}
 Meepo.runtime.holes[oid]=rec

 if EM and EM.objects then
  EM:registerObject({
   id=oid,kind="meepo_hole",tag="hole",entity=unit,pos=rec.pos,radius=100,hp=C.hole.hp,maxHp=C.hole.hp,
   targetable=true,destructible=true,particles=fx and {fx} or {},cleanupEntity=true,
   onDestroy=function()
    rec.alive=false
    if rec.cancel then pcall(rec.cancel) rec.cancel=nil end
    Meepo.runtime.holes[oid]=nil
   end,
  })
 end

 rec.cancel=E.scheduleTimer(Meepo.runtime.timers,C.hole.spawnInterval,function()
  if not rec.alive or (rec.unit and not E.isAlive(rec.unit)) then
   rec.alive=false
   Meepo.runtime.holes[oid]=nil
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
 end)
 return rec,"Выкопана разрушаемая нора Meepo"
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
 if newStack<=1 and mega.SetModel then
  pcall(function() mega:SetModel("models/heroes/meepo/meepo.vmdl") end)
 end

 local origin=E.getPos(mega)
 local target=E.isAlive(targetHero) and targetHero or E.findNearestHero(mega,C.megameepo.flingRange)
 local landRaw=target and E.getPos(target) or {x=origin.x+420,y=origin.y,z=origin.z}
 if E.dist2D(origin,landRaw)>C.megameepo.flingRange then
  local dir=E.flatDir(origin,landRaw)
  landRaw={x=origin.x+dir.x*C.megameepo.flingRange,y=origin.y+dir.y*C.megameepo.flingRange,z=origin.z}
 end
 local landPos=E.groundPos(landRaw,nil)

 if mega.FaceTowards then mega:FaceTowards(landPos) end
 if mega.StartGesture then pcall(function() mega:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
 E.playSound(C.assets.sounds.fling,mega,origin)

 local teleFx=E.createParticle(C.assets.particles.telegraph,landPos,nil,C.megameepo.flingRadius)
 local EM=E.getEM()
 local hzId=nil
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="megameepo_fling",shape="circle",pos=landPos,radius=C.megameepo.flingRadius,
   owner=mega,expiresAt=E.now()+C.megameepo.flingTravelTime+0.15,severity=3,telegraph=true,tags={"meepo","fling"},
  })
  if hz then hzId=hz.id end
 end

 E.scheduleTimer(Meepo.runtime.timers,C.megameepo.flingTravelTime,function()
  E.cutParticle(teleFx)
  if hzId and EM and EM.objects then EM:removeHazard(hzId,"fling_landed") end
  E.popParticle(C.assets.particles.poof,landPos,nil,C.megameepo.flingRadius)
  E.playSound(C.assets.sounds.land,nil,landPos)

  local teamNum=(E.isValid(mega) and mega.GetTeamNumber and mega:GetTeamNumber()) or DOTA_TEAM_BADGUYS
  for _,h in ipairs(E.findOpposingHeroes(teamNum,landPos,C.megameepo.flingRadius)) do
   if ApplyDamage then ApplyDamage({victim=h,attacker=(E.isValid(mega) and mega) or h,damage=C.megameepo.flingDamage,damage_type=DAMAGE_TYPE_MAGICAL}) end
   if E.isAlive(h) and h.AddNewModifier then
    h:AddNewModifier(mega,nil,"modifier_stunned",{duration=C.megameepo.flingStun})
   end
  end
  if EM then
   EM:spawnUnit("meepo",landPos,{category="ordinary",role="flung_meepo",bypassLimits=true})
  end
  if digHole then
   Meepo.spawnHole(landPos,mega,EM)
  end
  return nil
 end,function(wasCancelled)
  E.cutParticle(teleFx)
  if hzId and EM and EM.objects then EM:removeHazard(hzId,"fling_cancelled") end
 end)
 return true,"MegaMeepo бросил Meepo (осталось в стопке: "..newStack..(digHole and ", выкопает нору!" or "")..")"
end

function Meepo.clearAll()
 E.cancelBucket(Meepo.runtime.timers)
 local EM=E.getEM()
 for oid,rec in pairs(Meepo.runtime.holes) do
  rec.alive=false
  if rec.cancel then pcall(rec.cancel) end
  if EM and EM.objects then EM:destroyObject(oid,"clear_all",nil) end
 end
 Meepo.runtime.holes={}
 Meepo.runtime.megaState={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Meepo.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",
  duration=C.encounter.duration,pool=C.encounter.pool,captain="megameepo",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={megameepo=4}},
  onStart=function(manager,state)
   Meepo.clearAll()
   manager:queueGroup({groupId="meepo_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool={"megameepo","meepo","meepo"},category="ordinary",telegraphed=true})
   manager:scheduleCaptain("megameepo",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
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
