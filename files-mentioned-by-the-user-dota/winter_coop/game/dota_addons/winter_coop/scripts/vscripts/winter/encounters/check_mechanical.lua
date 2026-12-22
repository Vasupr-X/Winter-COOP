-- Isolated pure-Lua self-test for Normal Encounter #8: Mechanical (§2.3.8)
-- and its integration with the Universal Test Tools Registry.
return function()
 local Mech=require("winter.encounters.mechanical")
 local C=require("winter.encounters.mechanical_cfg")
 local Manager=require("winter.encounters.manager")
 local TT=require("winter.test_tools")

 -- 1. Verify strict Tinker cycle: Cog -> Rearm -> Rocket -> Rearm -> Cog
 local s="cog"
 s=Mech.nextCycleStep(s) assert(s=="rearm_after_cog")
 s=Mech.nextCycleStep(s) assert(s=="rocket")
 s=Mech.nextCycleStep(s) assert(s=="rearm_after_rocket")
 s=Mech.nextCycleStep(s) assert(s=="cog")

 -- 2. Verify straight-line projectile stepping (no homing, no overshoot)
 local proj={pos={x=0,y=0,z=0},dir={x=1,y=0,z=0},speed=500,traveled=0,maxDistance=1000,moving=true}
 assert(Mech.stepLinearProjectile(proj,1.0)==true and math.abs(proj.pos.x-500)<0.01 and proj.pos.y==0)
 assert(Mech.stepLinearProjectile(proj,1.5)==false and math.abs(proj.pos.x-1000)<0.01 and proj.moving==false)

 -- 3. Verify Cog discrete shock interaction: Hero -> damage+knockback, Clockwerk -> discrete heal (not aura)
 local cog={pos={x=100,y=100,z=0},team=3,shocked={}}
 local clockwerk={id="cw_1",kind="clockwerk",team=3,pos={x=180,y=100,z=0},alive=true}
 local hero={id="hero_1",isHero=true,team=2,pos={x=120,y=100,z=0},alive=true}
 local gaoler={id="gaoler_1",kind="gaoler",team=3,pos={x=110,y=100,z=0},alive=true}

 local rClock1=Mech.resolveCogInteraction(cog,clockwerk,C.cog)
 assert(rClock1 and rClock1.action=="heal" and rClock1.heal==C.cog.clockwerkHeal and rClock1.knockback==C.cog.knockbackClockwerkOnHeal)
 -- Second tick on same cog MUST NOT heal again (discrete shock, not regen aura)
 local rClock2=Mech.resolveCogInteraction(cog,clockwerk,C.cog)
 assert(rClock2==nil,"Same cog must not continuously heal Clockwerk every tick")

 local rHero1=Mech.resolveCogInteraction(cog,hero,C.cog)
 assert(rHero1 and rHero1.action=="damage" and rHero1.damage==C.cog.heroDamage and rHero1.knockback==true)
 assert(Mech.resolveCogInteraction(cog,hero,C.cog)==nil,"Same cog must shock each hero once")
 assert(Mech.resolveCogInteraction(cog,gaoler,C.cog)==nil,"Gaoler must not trigger cog shock")

 -- Verify configurable Clockwerk knockback flag
 local cogKb={pos={x=100,y=100,z=0},team=3,shocked={}}
 local rClockKb=Mech.resolveCogInteraction(cogKb,clockwerk,{shockRadius=185,clockwerkHeal=240,knockbackClockwerkOnHeal=true})
 assert(rClockKb and rClockKb.action=="heal" and rClockKb.knockback==true)

 -- 4. Verify straight-line Rocket collision detection
 local rocket={pos={x=500,y=0,z=0}}
 local farHero={id="h_far",pos={x=900,y=0,z=0},alive=true}
 local nearHero={id="h_near",pos={x=560,y=0,z=0},alive=true}
 assert(Mech.checkRocketHit(rocket,{farHero},C.rocket.hitRadius)==nil)
 assert(Mech.checkRocketHit(rocket,{farHero,nearHero},C.rocket.hitRadius)==nearHero)

 -- 5. Verify Tinker perKindCap (4-5) enforcement in EncounterManager & DirectorAPI
 local def=Mech.buildDefinition()
 assert(def.id=="mechanical" and def.kind=="normal" and def.limits.perKindCap.tinker==C.encounter.maxTinkers)
 local M=Manager.new({timeFn=function() return 10 end,traceEnabled=false})
 M.director:setLimits(def.limits)
 local world4={enemyCount=4,pendingCount=0,enemyCountsByKind={tinker=C.encounter.maxTinkers}}
 local allowed=M.director:clampSpawnCount("tinker",1,world4)
 assert(allowed==0,"Tinker spawn must be capped at maxTinkers")

 -- 6. Verify Universal Test Tools registration (all required mech.* actions + 3 catalog units)
 local tools=TT.new({encounters=M})
 Mech.registerTestTools(tools)
 assert(tools.unitCatalog.gaoler and tools.unitCatalog.clockwerk and tools.unitCatalog.tinker)
 for _,aid in ipairs({
  "mech.start","mech.stop","mech.restart",
  "mech.spawn_gaoler","mech.spawn_clockwerk","mech.spawn_tinker",
  "mech.cast_cog","mech.cast_rocket","mech.cast_rearm",
  "mech.cycle_start","mech.cycle_stop",
  "mech.toggle_ai","mech.heal_all","mech.clear_all",
 }) do
  assert(tools.actions[aid]~=nil,"Missing required test tool action: "..aid)
 end

 print("[WC] mechanical encounter self-test passed")
end
