-- Normal Encounter #4: Stone Giants (Каменные исполины — §2.3.4).
-- Stone Golem (melee), Granite Golem (NO Granite Aura; splits into 2 full-HP Stone Golems on death),
-- Captain Tiny (permanent tree, telegraphed frontal slam with knockback, shrinking Grow stages 3->2->1->0:
-- each layer shed triggers Avalanche around Tiny at current attack range; big=more dmg, small=faster+tankier).
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

local Stone={
 cfg={
  encounter={
   id="stone",title="Каменные исполины",duration=180,maxTotalEnemies=48,
   initialWaveCount=7,captainAt=16,reinforceBase=4,reinforceInterval=14,reinforceMinInterval=9,
   pool={"golem_stone","golem_stone","golem_granite"},
  },
  granite={
   splitCount=2,          -- Утверждено §2.3.4: распадается на 2 каменных големов с полным HP; Granite Aura исключена
   splitSpread=110,       -- П/В
  },
  tiny={
   initialStage=3,        -- Стадии 3 -> 2 -> 1 -> 0 (пороги 75%, 50%, 25% HP)
   stageThresholds={75,50,25}, -- П/В: снятие слоя здоровья
   stageModels={
    [0]="models/heroes/tiny_01/tiny_01.vmdl",
    [1]="models/heroes/tiny/tiny_02/tiny_02.vmdl",
    [2]="models/heroes/tiny/tiny_03/tiny_03.vmdl",
    [3]="models/heroes/tiny/tiny_04/tiny_04.vmdl",
   },
   stageScales={[0]=0.88,[1]=1.08,[2]=1.28,[3]=1.52}, -- П/В
   baseAttackRange=175,   -- П/В: текущая дальность автоатаки = base + stage*45
   slamCooldown=8.5,      -- П/В
   slamWindup=0.80,       -- П/В: предупреждающая зона перед собой
   slamForward=200,       -- П/В
   slamRadius=250,        -- П/В
   slamDamage=160,        -- П/В
   slamKnockback=280,     -- П/В
   avalancheDamage=145,   -- П/В: автоматический Avalanche вокруг себя при снятии слоя
   avalancheStun=1.2,     -- П/В
  },
  assets={
   units={"npc_winter_golem_stone","npc_winter_golem_granite","npc_winter_tiny"},
   models={
    "models/heroes/tiny_01/tiny_01.vmdl",
    "models/heroes/tiny/tiny_02/tiny_02.vmdl",
    "models/heroes/tiny/tiny_03/tiny_03.vmdl",
    "models/heroes/tiny/tiny_04/tiny_04.vmdl",
   },
   particles={
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
    avalanche="particles/units/heroes/hero_tiny/tiny_avalanche.vpcf",
    slam="particles/units/heroes/hero_tiny/tiny_craggy_cleave.vpcf",
    grow="particles/units/heroes/hero_tiny/tiny_transform.vpcf",
    split="particles/neutral_fx/mud_golem_hurl_boulder_explode.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_tiny.vsndevts",
    "soundevents/game_sounds_creeps.vsndevts",
   },
   sounds={
    avalanche="Ability.Avalanche",
    slam="Hero_Tiny.Tree.Target",
    grow="Tiny.Grow",
    split="n_creep_Golem.Death",
   },
  },
 },
 runtime={timers={},tinyState={},eventTokens={}},
}

local C=Stone.cfg

-- =========================================================================
-- Pure / Testable Core Mechanics
-- =========================================================================

-- Compute Tiny's expected Grow stage (3..0) from HP% (monotonic shrinking, never regrows automatically).
function Stone.computeTinyStage(hpPct,currentStage)
 local stage=currentStage or C.tiny.initialStage
 local target=3
 if hpPct<=C.tiny.stageThresholds[3] then target=0
 elseif hpPct<=C.tiny.stageThresholds[2] then target=1
 elseif hpPct<=C.tiny.stageThresholds[1] then target=2
 end
 if target<stage then return target,stage-target end
 return stage,0
end

function Stone.getTinyAttackRange(stage)
 return (C.tiny.baseAttackRange or 175)+math.max(0,stage or 0)*45
end

-- =========================================================================
-- Runtime Mechanics: Granite Split, Tiny Frontal Slam & Layer-Drop Avalanche
-- =========================================================================

function Stone.setupTiny(u)
 if not E.isValid(u) then return end
 if not Stone.runtime.tinyState[u] then
  Stone.runtime.tinyState[u]={stage=C.tiny.initialStage,nextSlam=0}
  if u.AddNewModifier then
   local m=u:AddNewModifier(u,nil,"modifier_wc_tiny_grow_stage",{})
   if m then m:SetStackCount(C.tiny.initialStage) end
  end
  if u.SetModelScale then u:SetModelScale(C.tiny.stageScales[C.tiny.initialStage]) end
 end
end

function Stone.triggerTinyAvalanche(u,stage)
 if not E.isAlive(u) then return false,"Tiny мёртв" end
 local radius=Stone.getTinyAttackRange(stage)
 local pos=E.groundPos(E.getPos(u),u)
 E.popParticle(C.assets.particles.avalanche,pos,nil,radius)
 E.popParticle(C.assets.particles.grow,pos,u,radius)
 E.playSound(C.assets.sounds.avalanche,u,pos)
 E.playSound(C.assets.sounds.grow,u,pos)
 local teamNum=u.GetTeamNumber and u:GetTeamNumber() or DOTA_TEAM_BADGUYS
 for _,h in ipairs(E.findOpposingHeroes(teamNum,pos,radius)) do
  if ApplyDamage then ApplyDamage({victim=h,attacker=u,damage=C.tiny.avalancheDamage,damage_type=DAMAGE_TYPE_MAGICAL}) end
  if E.isAlive(h) and h.AddNewModifier then
   h:AddNewModifier(u,nil,"modifier_stunned",{duration=C.tiny.avalancheStun})
  end
 end
 local EM=E.getEM()
 if EM and EM.events then EM.events:emit("tiny_stage_avalanche",{unit=u,stage=stage,radius=radius}) end
 return true,"Tiny потерял слой -> Avalanche (R="..radius..")"
end

function Stone.dropTinyStage(u,nextStage)
 Stone.setupTiny(u)
 local st=Stone.runtime.tinyState[u]
 local target=nextStage~=nil and math.max(0,math.min(3,nextStage)) or math.max(0,st.stage-1)
 if target>=st.stage then return false,"Tiny уже на минимальной стадии" end
 st.stage=target
 local m=u.FindModifierByName and u:FindModifierByName("modifier_wc_tiny_grow_stage")
 if m then m:SetStackCount(target) end
 if u.SetModelScale then u:SetModelScale(C.tiny.stageScales[target] or 1.0) end
 if u.SetModel and C.tiny.stageModels[target] then
  pcall(function() u:SetModel(C.tiny.stageModels[target]) end)
 end
 return Stone.triggerTinyAvalanche(u,target)
end

-- Telegraphed frontal cleave/slam with knockback (§2.3.4).
function Stone.castTinySlam(u,target)
 if not E.isAlive(u) then return false,"Tiny мёртв" end
 Stone.setupTiny(u)
 u.wcBusy=true
 local origin=E.getPos(u)
 local aim=E.isAlive(target) and E.getPos(target) or nil
 if not aim then
  local h=E.findNearestHero(u,700)
  aim=h and E.getPos(h) or {x=origin.x+200,y=origin.y,z=origin.z}
 end
 local dir=E.flatDir(origin,aim)
 local stage=Stone.runtime.tinyState[u].stage or 3
 local radius=C.tiny.slamRadius+stage*20
 local slamCenter=E.groundPos({x=origin.x+dir.x*C.tiny.slamForward,y=origin.y+dir.y*C.tiny.slamForward,z=origin.z},nil)

 if u.Stop then u:Stop() end
 if u.FaceTowards then u:FaceTowards(slamCenter) end
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_ATTACK) end) end

 local teleFx=E.createParticle(C.assets.particles.telegraph,slamCenter,nil,radius)
 local EM=E.getEM()
 local hzId=nil
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="tiny_frontal_slam",shape="circle",pos=slamCenter,radius=radius,
   owner=u,expiresAt=E.now()+C.tiny.slamWindup+0.15,severity=3,telegraph=true,tags={"stone","tiny"},
  })
  if hz then hzId=hz.id end
 end

 E.scheduleTimer(Stone.runtime.timers,C.tiny.slamWindup,function()
  E.cutParticle(teleFx)
  if hzId and EM and EM.objects then EM:removeHazard(hzId,"slam_done") end
  if E.isValid(u) then u.wcBusy=false end
  if not E.isAlive(u) or (u.IsStunned and u:IsStunned()) then return nil end
  E.popParticle(C.assets.particles.slam,slamCenter,nil,radius)
  E.playSound(C.assets.sounds.slam,u,slamCenter)
  local teamNum=u.GetTeamNumber and u:GetTeamNumber() or DOTA_TEAM_BADGUYS
  local dmg=C.tiny.slamDamage+stage*30
  for _,h in ipairs(E.findOpposingHeroes(teamNum,slamCenter,radius)) do
   if ApplyDamage then ApplyDamage({victim=h,attacker=u,damage=dmg,damage_type=DAMAGE_TYPE_PHYSICAL}) end
   E.applySmoothKnockback(Stone.runtime.timers,u,h,origin,C.tiny.slamKnockback,0.35)
  end
  return nil
 end,function(wasCancelled)
  E.cutParticle(teleFx)
  if hzId and EM and EM.objects then EM:removeHazard(hzId,"slam_cancelled") end
  if wasCancelled and E.isValid(u) then u.wcBusy=false end
 end)
 return true,"Tiny выполняет направленный замах деревом"
end

-- Atomic Granite Golem split -> 2 full-HP Stone Golems (NO Granite Aura, no recursion, §2.3.4).
function Stone.spawnGraniteSplit(graniteUnit,manager)
 if not graniteUnit or graniteUnit.wcSplitDone then return 0 end
 graniteUnit.wcSplitDone=true
 local pos=E.getPos(graniteUnit)
 E.popParticle(C.assets.particles.split,pos,nil,180)
 E.playSound(C.assets.sounds.split,nil,pos)
 local spawned=0
 local EM=manager or E.getEM()
 for i=1,C.granite.splitCount do
  local ang=i*math.pi
  local sp=E.groundPos({x=pos.x+math.cos(ang)*C.granite.splitSpread,y=pos.y+math.sin(ang)*C.granite.splitSpread,z=pos.z},nil)
  local u=EM and EM:spawnUnit("golem_stone",sp,{category="ordinary",role="stone_split"})
  if u then
   if u.SetHealth and u.GetMaxHealth then u:SetHealth(u:GetMaxHealth()) end
   spawned=spawned+1
  end
 end
 if EM and EM.events then EM.events:emit("granite_golem_split",{pos=pos,count=spawned}) end
 return spawned
end

function Stone.clearAll()
 E.cancelBucket(Stone.runtime.timers)
 Stone.runtime.tinyState={}
 local EM=E.getEM()
 if EM and EM.events then
  for _,rec in ipairs(Stone.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Stone.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Stone.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",
  duration=C.encounter.duration,pool=C.encounter.pool,captain="tiny",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={tiny=2}},
  onStart=function(manager,state)
   Stone.clearAll()
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.kind=="golem_granite" and d.unit then
     Stone.spawnGraniteSplit(d.unit,manager)
    end
   end)
   Stone.runtime.eventTokens[#Stone.runtime.eventTokens+1]={kind="unit_died",token=tok}

   manager:queueGroup({groupId="stone_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("tiny",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if E.isAlive(u) and u.wc=="tiny" then
     Stone.setupTiny(u)
     local st=Stone.runtime.tinyState[u]
     if u.GetHealthPercent then
      local nextStage,dropped=Stone.computeTinyStage(u:GetHealthPercent(),st.stage)
      if dropped>0 then Stone.dropTinyStage(u,nextStage) end
     end
     if not E.isAiPaused(u) and not u.wcBusy and t>=(st.nextSlam or 0) then
      local h,d=E.findNearestHero(u,360)
      if h and d<=360 then
       st.nextSlam=t+C.tiny.slamCooldown
       Stone.castTinySlam(u,h)
      end
     end
    end
   end
  end,
  onCleanup=function() Stone.clearAll() end,
 }
end

function Stone.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({kind="golem_stone",unitName="npc_winter_golem_stone",title="Каменный голем",encounterId="stone",category="ordinary"})
 TT:registerUnit({
  kind="golem_granite",unitName="npc_winter_golem_granite",title="Гранитный голем (распад на 2)",encounterId="stone",category="medium",
  abilities={{id="split",label="Проверить распад на 2 каменных",run=function(u,ctx)
   if u.ForceKill then u:ForceKill(false) end
   local n=Stone.spawnGraniteSplit(u,ctx.encounters)
   return true,"Гранитный голем распался на "..n.." каменных"
  end}},
 })
 TT:registerUnit({
  kind="tiny",unitName="npc_winter_tiny",title="Капитан Tiny (стадии Grow)",encounterId="stone",category="captain",
  onSpawn=function(u) Stone.setupTiny(u) end,
  abilities={
   {id="slam",label="Замах деревом с отталкиванием",run=function(u,ctx) return Stone.castTinySlam(u,ctx.hero) end},
   {id="drop_stage",label="Снять слой (Grow↓ + Avalanche)",run=function(u) return Stone.dropTinyStage(u) end},
  },
 })
 TT:registerProvider({
  id="stone",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="stone.start",label="Запустить Каменных исполинов",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="stone"}) end},
   {id="stone.stop",label="Остановить Каменных",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="stone.restart",label="Перезапустить Каменных",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="stone" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="stone.spawn_stone",label="Создать каменного голема",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="golem_stone",side="enemy",count=p.count or 1}) end},
   {id="stone.spawn_granite",label="Создать гранитного голема",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="golem_granite",side="enemy",count=p.count or 1}) end},
   {id="stone.spawn_tiny",label="Создать капитана Tiny",params={{name="count",type="number",default=1,min=1,max=3}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="tiny",side="enemy",count=p.count or 1}) end},
   {id="stone.trigger_split",label="Гранитный: распад на 2",isAvailable=function(ctx) return E.findUnitByKind(ctx,"golem_granite")~=nil end,run=function(ctx)
    local g=E.findUnitByKind(ctx,"golem_granite")
    if g.ForceKill then g:ForceKill(false) end
    local n=Stone.spawnGraniteSplit(g,ctx.encounters)
    return true,"Распад гранитного голема: "..n.." каменных"
   end},
   {id="stone.cast_slam",label="Tiny: удар с отталкиванием",isAvailable=function(ctx) return E.findUnitByKind(ctx,"tiny")~=nil end,run=function(ctx) return Stone.castTinySlam(E.findUnitByKind(ctx,"tiny"),ctx.hero) end},
   {id="stone.drop_stage",label="Tiny: снять слой (Avalanche)",isAvailable=function(ctx) return E.findUnitByKind(ctx,"tiny")~=nil end,run=function(ctx) return Stone.dropTinyStage(E.findUnitByKind(ctx,"tiny")) end},
   {id="stone.clear_all",label="Очистить Каменных",run=function(ctx) Stone.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Stone.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,m in ipairs(C.assets.models) do PrecacheResource("model",m,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Stone.init(TT)
 Registry.register(Stone.buildDefinition())
 Stone.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Stone
