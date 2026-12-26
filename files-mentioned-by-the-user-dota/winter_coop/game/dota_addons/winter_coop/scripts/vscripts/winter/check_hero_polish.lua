-- Isolated pure-Lua self-test for Hero Polish, Ogre Duo fixes, Pudge Junior Utility AI,
-- and Universal Test Tools registrations (runs safely at Activate without mutating world state).
return function()
 -- 1. Lycan: 4th gift enabled, Pounce scaling, cooldown/range guards, Frenzy target switching
 local Second=require("winter.second")
 local SecondCfg=require("winter.second_cfg")
 local Lycan=require("winter.second_lycan")
 assert(Second.limit.lycan==4,"Lycan must have 4 personal gifts")
 assert(SecondCfg.lycan.pounce and SecondCfg.lycan.pounce.cooldown>0,"Lycan Pounce config missing")

 local mockLycan={
  GetAverageTrueAttackDamage=function() return 100 end,
  GetStrength=function() return 50 end,
  GetTeamNumber=function() return 2 end,
  GetAbsOrigin=function() return Vector(0,0,0) end,
  Script_GetAttackRange=function() return 150 end,
  IsNull=function() return false end,
  IsAlive=function() return true end,
  IsStunned=function() return false end,
  IsRooted=function() return false end,
  IsHexed=function() return false end,
  IsChanneling=function() return false end,
  HasModifier=function() return false end,
  IsCurrentlyHorizontalMotionControlled=function() return false end,
  IsCurrentlyVerticalMotionControlled=function() return false end,
  FindAbilityByName=function() return nil end,
 }
 local mockWolf={
  GetAverageTrueAttackDamage=function() return 50 end,
  GetTeamNumber=function() return 2 end,
  GetAbsOrigin=function() return Vector(0,0,0) end,
  Script_GetAttackRange=function() return 120 end,
  IsNull=function() return false end,
  IsAlive=function() return true end,
  IsStunned=function() return false end,
  IsRooted=function() return false end,
  IsHexed=function() return false end,
  IsChanneling=function() return false end,
  HasModifier=function() return false end,
  IsCurrentlyHorizontalMotionControlled=function() return false end,
  IsCurrentlyVerticalMotionControlled=function() return false end,
 }
 local mockFoe={
  winterFoe=true,
  GetTeamNumber=function() return 3 end,
  GetAbsOrigin=function() return Vector(500,0,0) end,
  IsNull=function() return false end,
  IsAlive=function() return true end,
  IsOutOfGame=function() return false end,
  IsInvulnerable=function() return false end,
  IsAttackImmune=function() return false end,
  IsHero=function() return false end,
  IsCreep=function() return true end,
 }
 local dmgHero=Lycan.computePounceDamage(mockLycan,mockLycan,mockFoe)
 local dmgWolf=Lycan.computePounceDamage(mockLycan,mockWolf,mockFoe)
 assert(dmgHero>dmgWolf and dmgWolf>0,"Lycan Pounce damage must scale from attack+STR and wolf ratio")
 local okP,whyP=Lycan.canPounce(mockLycan,mockFoe,mockLycan,10)
 assert(okP,"Valid 500u pounce must be allowed: "..tostring(whyP))
 mockFoe.GetAbsOrigin=function() return Vector(120,0,0) end
 local okClose,whyClose=Lycan.canPounce(mockLycan,mockFoe,mockLycan,10)
 assert(not okClose and whyClose=="too_close","Close melee target must not trigger pounce")
 mockFoe.GetAbsOrigin=function() return Vector(500,0,0) end
 mockLycan.wcPounceCdUntil=25
 local okCd,whyCd=Lycan.canPounce(mockLycan,mockFoe,mockLycan,10)
 assert(not okCd and whyCd=="cooldown","Cooldown must be respected")
 mockLycan.wcPounceCdUntil=0

 -- 2. Earth Spirit: Polarity durations 7s enemy / 5s ally
 local MoreCfg=require("winter.more_cfg")
 assert(MoreCfg.earth.enemy==7,"Earth Spirit enemy Polarity must be 7s")
 assert(MoreCfg.earth.ally==5,"Earth Spirit ally Polarity must be 5s")

 -- 3. Primal Beast: Max speed cap increased by +200 from 750 to 950
 local ComplexCfg=require("winter.complex_cfg")
 assert(ComplexCfg.run.cap==950,"Primal Beast max speed cap must be 950 (750+200)")

 -- 4. Drow Ranger: Frost Arrows snowman freeze ~3s & 3-stage config
 assert(SecondCfg.drow_ranger.stacks==3 and SecondCfg.drow_ranger.freeze==3.0,"Drow snowman freeze must be 3.0s at 3 stacks")

 -- 5. Templar Assassin: Materialization wall anti-clumping & clean merging
 local Rays=require("winter.rays")
 local existing={{p=Vector(0,0,0),dir=Vector(1,0,0),len=600}}
 -- Slightly offset nearly collinear ray -> MUST merge cleanly instead of creating broom overlap
 local mPlan=Rays.planSegment(existing,Vector(40,25,0),Vector(640,30,0),ComplexCfg.beam)
 assert(mPlan.action=="merge" and mPlan.index==1,"Collinear overlapping ray must merge cleanly")
 -- 90-degree crossing ray -> MUST NOT merge (preserves crossroads!)
 local xPlan=Rays.planSegment(existing,Vector(300,-300,0),Vector(300,300,0),ComplexCfg.beam)
 assert(xPlan.action=="create","90-degree crossing wall must stay a separate wall")
 -- Tightly angled ray from same origin -> MUST shift laterally away from existing wall
 local tightPlan=Rays.planSegment(existing,Vector(5,5,0),Vector(600,150,0),ComplexCfg.beam)
 assert(tightPlan.action=="create" and math.abs(tightPlan.p.y-5)>=20,"Tight-angle same-origin ray must shift laterally to avoid clumping")

 -- 6. Ogre Duo: Brute basic attack stun & action lock modifier
 local OgreCfg=require("winter.bosses.ogre_duo_cfg")
 assert((OgreCfg.brute.basicStunDuration or 0)>0,"Ogre Brute basic attack must stun")
 assert(modifier_wc_ogre_action_lock~=nil,"Ogre anti-jitter action lock modifier must exist")

 -- 7. Pudge Junior Reusable Utility AI: Hook lane evaluation, father avoidance via reposition, hysteresis, peaceful mode
 local PJ=require("winter.ai.pudge_junior_ai")
 local fatherMock={id="father",pos={x=250,y=10,z=0},alive=true,isAlly=true}
 local enemyMock={id="enemy",pos={x=600,y=0,z=0},alive=true}
 local blockedEval=PJ.evaluateHookShot({x=0,y=0,z=0},enemyMock.pos,{fatherMock},fatherMock,PJ.cfg)
 assert(not blockedEval.clear and blockedEval.blockedByFather and blockedEval.repositionPos~=nil,"Hook blocked by father must penalize and propose lateral reposition")
 local clearEval=PJ.evaluateHookShot({x=0,y=-480,z=0},enemyMock.pos,{fatherMock},fatherMock,PJ.cfg)
 assert(clearEval.clear and clearEval.score>0.7,"Unobstructed hook lane must score high")
 -- Parallel offset hook when assisting father's recent Hook throw (applies PJ.cfg.hookParallelOffset)
 local assistSon={pos={x=0,y=260,z=0},alive=true}
 local assistBest=PJ.selectBestHook({
  now=10.5,son=assistSon,father=fatherMock,fatherFwd={x=1,y=0,z=0},
  fatherHookAt=10.0,fatherHookTarget=enemyMock,
  enemies={enemyMock},allies={fatherMock},
 },PJ.cfg)
 assert(assistBest and assistBest.eval.clear and assistBest.eval.reason=="parallel_assist_hook","Father assist must produce parallel offset hook")
 assert(math.abs((assistBest.eval.aimPos.y or 0)-(enemyMock.pos.y or 0))==PJ.cfg.hookParallelOffset,"Parallel hook aim must offset by hookParallelOffset ("..tostring(PJ.cfg.hookParallelOffset)..")")

 local clock=10
 local ai=PJ.createAI({timeFn=function() return clock end})
 local mockSon={
  pos={x=0,y=0,z=0},alive=true,
  FindAbilityByName=function(_,name)
   return {GetLevel=function() return 1 end,IsFullyCastable=function() return true end,GetCooldownTimeRemaining=function() return 0 end}
  end,
 }
 -- Case A: Enemy in hook lane WITH father blocking -> AI picks reposition_for_hook (NOT hook into father!)
 local ctxBlocked={
  now=clock,son=mockSon,father=fatherMock,fatherFwd={x=1,y=0,z=0},
  enemies={enemyMock},allies={fatherMock},nearestEnemy=enemyMock,hazards={},hpPct=90,
 }
 local act1=ai:step(ctxBlocked)
 assert(act1=="reposition_for_hook","AI must reposition laterally instead of hooking father, got: "..tostring(act1))
 -- Case B: Commitment/hysteresis holds action inside commit window unless high-priority emergency occurs
 clock=clock+0.25
 ctxBlocked.now=clock
 local actHeld=ai:step(ctxBlocked)
 assert(actHeld=="reposition_for_hook","Commitment window must prevent thrashing")
 -- Case C: Low HP emergency interrupts committed action
 clock=clock+0.25
 ctxBlocked.now=clock
 ctxBlocked.hpPct=18
 local actRetreat=ai:step(ctxBlocked)
 assert(actRetreat=="retreat_low_hp","Low HP emergency must interrupt committed action, got: "..tostring(actRetreat))
 -- Case D: Out of combat -> Package 5 §14 boredom Utility AI chooses natural idle/bored action & populates diagnostics
 ai:reset(nil)
 clock=clock+2.0
 local ctxPeace={
  now=clock,son=mockSon,father=fatherMock,fatherFwd={x=1,y=0,z=0},
  enemies={},allies={fatherMock},nearestEnemy=nil,hazards={},hpPct=100,
 }
 ai.memory.boredom=75
 local actPeace=ai:step(ctxPeace)
 assert(actPeace=="bored_reposition" or actPeace=="bored_lap_father" or actPeace=="bored_lap_ally" or actPeace=="bored_return_idle",
  "Out-of-combat bored Pudge Junior must engage a bored_* Utility AI action, got: "..tostring(actPeace))
 local diag=ai:getDiagnostics()
 assert(diag.currentAction==actPeace and #diag.recentDecisions>=1,"Diagnostics must record live action & decision log")

 -- 8. Universal Test Tools registration check
 local TT=require("winter.test_tools").new({})
 require("winter.hero_polish_test_tools").init(TT)
 for _,aid in ipairs({
  "ogre.start","ogre.force_brute_leap","ogre.force_brute_fissures","ogre.force_mage_heal","ogre.force_mage_push","ogre.force_mage_shield",
  "lycan.toggle_autopounce","lycan.force_pounce","lycan.trigger_frenzy",
  "es.test_pull_enemy","es.test_push_ally",
  "ta.test_wall_burst","ta.clear_walls",
  "pb.max_speed_ramp","pb.reset_momentum",
  "drow.apply_frost_stack","batrider.test_salvo",
  "pudge_junior.toggle_ai","pudge_junior.set_target","pudge_junior.force_hook","pudge_junior.force_rot","pudge_junior.force_flesh_heap","pudge_junior.force_dismember","pudge_junior.reset_ai","pudge_junior.inspect_ai",
 }) do
  assert(TT.actions[aid]~=nil,"Missing WinterTestTools action: "..aid)
 end

 print("[WC] hero polish, Ogre Duo, Pudge Junior AI, and test tools self-test passed")
end
