-- Isolated self-test suite for winter/encounters/* infrastructure.
-- Pure Lua with mock entities/arena: zero side effects on live game world or players.
return function()
 local Manager=require("winter.encounters.manager")
 local Scripted=require("winter.encounters.scripted_controller")

 local clock=100
 local function now() return clock end

 -- Mock arena storing foes & pending queues in memory
 local queued={}
 local mockArena={
  center={x=0,y=0,z=0},
  foes={},
  pending={},
  units={},
  cleared=0,
 }
 function mockArena.clear()
  mockArena.foes={} mockArena.pending={} mockArena.units={}
  mockArena.cleared=mockArena.cleared+1
 end
 function mockArena.queue(trial,n,index,team,t,captain)
  for i=1,n do
   local kind=captain or trial.pool[1+((i-1+index)%#trial.pool)]
   local entry={kind=kind,at=t+2,wave=index}
   table.insert(mockArena.pending,entry)
   table.insert(queued,entry)
  end
 end
 function mockArena.update(team,t)
  for i=#mockArena.pending,1,-1 do
   local q=mockArena.pending[i]
   if t>=q.at then
    table.remove(mockArena.pending,i)
    mockArena.spawn(q.kind,1,1,1,{x=100,y=0,z=0})
   end
  end
 end
 function mockArena.spawn(kind,i,n,r,pos,opts)
  local u={
   id=#mockArena.foes+1,
   unitName="npc_winter_"..kind,
   wc=kind,
   winterFoe=true,
   captain=(kind=="blood" or kind=="prophet"),
   alive=true,
   hp=500,maxHp=500,
   pos=pos or {x=0,y=0,z=0},
   stopped=false,
   lastTarget=nil,
  }
  function u:IsAlive() return self.alive end
  function u:Stop() self.stopped=true end
  function u:MoveToTargetToAttack(t) self.lastTarget=t end
  table.insert(mockArena.foes,u)
  table.insert(mockArena.units,u)
  return u
 end
 function mockArena.step(team,order,hook)
  local left=0
  for _,u in ipairs(mockArena.foes) do
   if u.alive then
    left=left+1
    if order and hook then
     local defTarget=team[0]
     local handled,chosen=hook(u,defTarget,300)
     if not handled and chosen then u:MoveToTargetToAttack(chosen) end
    end
   end
  end
  return left
 end

 local hero0={id=0,unitName="npc_dota_hero_sven",alive=true,hp=1800,maxHp=2000,mana=400,maxMana=600,gold=1200,hearts=3,pos={x=0,y=0,z=0}}
 local hero1={id=1,unitName="npc_dota_hero_faceless_void",alive=true,hp=1200,maxHp=1600,mana=300,maxMana=500,gold=200,hearts=2,pos={x=400,y=0,z=0}}
 local team={[0]=hero0,[1]=hero1}

 local runMod={
  config={hearts=3,start=10,reinforce=4,duration=180,interval=12,minInterval=8,cap=20,safeRadius=880},
  trials={{title="Волчья стая",kind="wolf",pool={"wolf","alpha"},captain="blood"}},
  hearts=function(s,id) return team[id] and team[id].hearts or 3 end,
 }
 local runState={phase="fight",round=1,lives={},waiting={},dead={},returning=false}

 local M=Manager.new({
  arena=mockArena,
  run=runMod,
  runState=runState,
  team=team,
  timeFn=now,
  traceEnabled=false,
 })
 M:bind({arena=mockArena,run=runMod,runState=runState,team=team})

 -- 1. Start scripted encounter & verify initial wave + captain + reinforcements
 M:start(runMod.trials[1],2,clock)
 assert(M:getState().id=="wolf" and #mockArena.pending==12,"Initial wave should queue start+players=12")
 clock=103
 M:update(clock)
 assert(#mockArena.foes==12 and #mockArena.pending==0,"Pending units should spawn after warning")
 -- Captain scheduled at +14s (t=114)
 clock=115
 M:update(clock)
 assert(M:getState().captainSpawned,"Captain should spawn at +14s")
 assert(M.events:count("captain_spawned")==1,"captain_spawned event expected")

 -- 2. Hard per-kind cap enforcement
 M.director:setLimits({maxTotalEnemies=64,perKindCap={tinker=2}})
 local spawned=M:spawnGroup({groupId="mech_test",units={{kind="tinker",count=5}},category="captain"})
 assert(#spawned==2,"perKindCap must clamp 5 requested tinkers to 2")

 -- 3. Interactive objects (segmented HP + state change + destruction events)
 local gen=M:registerObject({id="gen_1",kind="razor_generator",tag="generator",pos={x=500,y=0,z=0},radius=350,segments=3})
 assert(M.objects:countObjects({aliveOnly=true,tag="generator"})==1)
 M.objects:updateObjectState("gen_1",{targetable=false,state="linking"})
 assert(M.objects:getObject("gen_1").targetable==false)
 assert(not M:damageObject("gen_1",1,hero0,true) and gen.segments==2)
 assert(not M:damageObject("gen_1",1,hero0,true) and gen.segments==1)
 assert(M:damageObject("gen_1",1,hero0,true)==true,"3rd segment hit must destroy object")
 assert(M.events:count("node_destroyed")==1,"node_destroyed event expected")
 assert(M.objects:countObjects({aliveOnly=true})==0)

 -- 4. Hazards & expiration
 M:registerHazard({id="hz_1",kind="blood_rite",pos={x=0,y=0,z=0},radius=450,expiresAt=clock+3,telegraph=true})
 assert(#M.objects:getHazards()==1)
 clock=clock+4
 M:update(clock)
 assert(#M.objects:getHazards()==0,"Expired hazard must be removed")

 -- 5. World State perception + semantic provider + caching
 M.world:registerSemanticProvider("obligation",function(h)
  if h.unitName=="npc_dota_hero_faceless_void" then return {kind="gold_debt",amount=350} end
 end)
 M.world:recordHeroDamage(1,250,spawned[1],"test_hit")
 local snap=M:getWorldSnapshot(true)
 assert(snap.heroCount==2 and snap.aliveHeroCount==2)
 local voidSnap=snap.heroes[1].unitName=="npc_dota_hero_faceless_void" and snap.heroes[1] or snap.heroes[2]
 assert(voidSnap.recentDamage==250 and voidSnap.semantics.obligation.kind=="gold_debt")
 assert(voidSnap.nearestAllyDistance==400)
 assert(snap.enemyCountsByKind.tinker==2)

 -- 6. Boss phases, interruption, death, unit_damaged & external controller overrides
 local bossUnit={id=99,unitName="npc_boss_razor",alive=true,hp=1000,maxHp=1000,pos={x=0,y=200,z=0}}
 local executed={}
 local interruptedReason=nil
 local seenEvents=0
 M:registerBoss({
  id="razor",kind="razor",entity=bossUnit,initialPhase="p1",globalAttackGap=1,
  phases={
   {id="p1",mandatory=false},
   {id="p2",hpBelow=50,mandatory=true},
  },
  patterns={
   {id="plasma_field",phases={"p1","p2"},cooldown=5,priority=10,execute=function() executed[#executed+1]="plasma_field" end},
   {id="static_link",phases={"p1","p2"},cooldown=5,duration=6,priority=5,
    execute=function() executed[#executed+1]="static_link" end,
    onInterrupt=function(boss,reason) interruptedReason=reason end},
  },
 })
 -- Swap in custom external controller that forces lower-priority static_link and targets hero1
 M:setController({
  name="mock_director",
  onEvent=function(self,ctx,ev) seenEvents=seenEvents+1 end,
  selectBossAttack=function(self,boss,eligible)
   for _,p in ipairs(eligible) do if p.id=="static_link" then return p.id,{preferredHero=hero1} end end
   return eligible[1].id
  end,
  selectTarget=function(self,u,candidates) return hero1 end,
  selectUnitBehavior=function(self,u,target)
   if u.wc=="tinker" then return {action="hold"} end
   return nil
  end,
 })
 clock=clock+2
 M:update(clock)
 assert(executed[1]=="static_link","External controller must override boss attack selection")
 assert(M:interruptBossAttack("razor","friendly_smash",hero0)==true,"interruptBossAttack should cancel active attack")
 assert(interruptedReason=="friendly_smash","onInterrupt callback must receive reason")
 assert(M.events:count("boss_attack_interrupted")==1)
 M.world:recordUnitDamage(bossUnit,200,hero0,"test_smash")
 assert(M.events:count("unit_damaged")==1 and seenEvents>0,"unit_damaged and director onEvent expected")
 bossUnit.hp=400 -- drop to 40% HP -> mandatory p2 transition
 clock=clock+2
 M:update(clock)
 assert(M.bosses:getBoss("razor").phase=="p2","Mandatory HP threshold must transition boss to p2")
 M:stepEnemies(team,true)
 assert(spawned[1].stopped==true,"External selectUnitBehavior must be able to hold tinker")
 assert(mockArena.foes[1].lastTarget==hero1,"External selectTarget must redirect wolf to hero1")
 assert(not M.bosses:allDead())
 bossUnit.alive=false
 clock=clock+1
 M:update(clock)
 assert(M.bosses:allDead() and M.events:count("boss_died")==1,"Boss death must emit boss_died and set allDead()")

 -- 7. Scoped cleanup & reset
 local timerCancelled=false
 M:trackTimer(function() timerCancelled=true end)
 M:finish("cleared")
 assert(timerCancelled,"finish() must cancel tracked encounter timers")
 assert(M:getState()==nil and #M.bosses:getBosses()==0 and M.objects:countObjects()==0)
 assert(M.events:count("encounter_finished")==1)

 -- Restore default scripted controller check
 M:setController(Scripted.new())
 assert(M:getController().name=="scripted_controller")
 print("[WC] encounter infrastructure self-test passed")
end
