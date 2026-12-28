-- Isolated pure-Lua self-test for Boss 2.4.1 (Ogre Brute & Ogre Frostmage).
-- Verifies single-shield transfer, heal interruption rules, 2-rocks-per-hero math,
-- progressive growing fissure geometry, and duo boss death / victory completion.
return function()
 local OgreDuo=require("winter.bosses.ogre_duo")
 local C=require("winter.bosses.ogre_duo_cfg")
 local Manager=require("winter.encounters.manager")

 -- The front rectangle includes its boundary, never the rear or side strips.
 local L,W=C.mage.pushLength,C.mage.pushWidth
 assert(OgreDuo.inPushZone(0,0) and OgreDuo.inPushZone(L,-W) and OgreDuo.inPushZone(L,W))
 assert(not OgreDuo.inPushZone(-1,0) and not OgreDuo.inPushZone(L+1,0))
 assert(not OgreDuo.inPushZone(L/2,W+1) and not OgreDuo.inPushZone(L/2,-W-1))
 -- 1. Verify 2 rocks per alive hero (2 for 1 hero, 8 for 4 heroes)
 local r1=OgreDuo.computeRocksForHeroes({x=0,y=0,z=0},{{x=300,y=0,z=0}},C.brute)
 assert(#r1==2,"1 hero must produce 2 rocks")
 local r4=OgreDuo.computeRocksForHeroes({x=0,y=0,z=0},{{x=300,y=0,z=0},{x=-300,y=0,z=0},{x=0,y=300,z=0},{x=0,y=-300,z=0}},C.brute)
 assert(#r4==8,"4 heroes must produce 8 rocks")

 -- 2. Verify progressive fissure segment layout (strictly advancing from strike point)
 local segs=OgreDuo.computeFissureSegments({x=0,y=0,z=0},{x=1,y=0},C.brute)
 assert(#segs==C.brute.fissureSegments,"Segment count mismatch")
 for i=2,#segs do
  assert(segs[i].x>segs[i-1].x,"Fissure segments must advance monotonically outward")
 end

 -- 3. Verify single transferable Frost Shield invariant (NEVER on both bosses simultaneously)
 local function makeMockBoss(id,hp)
  local mods={}
  return {
   id=id,alive=true,hp=hp,maxHp=1000,mods=mods,
   IsAlive=function(self) return self.alive end,
   AddNewModifier=function(self,c,a,name) self.mods[name]=true end,
   RemoveModifierByName=function(self,name) self.mods[name]=nil end,
   HasModifier=function(self,name) return self.mods[name]==true end,
  }
 end
 local clock=10
 local M=Manager.new({timeFn=function() return clock end,traceEnabled=false})
 local brute=makeMockBoss("brute",800)
 local mage=makeMockBoss("mage",900)
 local ctx={manager=M,brute=brute,mage=mage,shieldHolder=nil}
 assert(OgreDuo.applySingleShield(ctx,"ogre_brute")==true)
 assert(brute:HasModifier("modifier_wc_ogre_frost_shield") and not mage:HasModifier("modifier_wc_ogre_frost_shield"))
 assert(ctx.shieldHolder=="ogre_brute")
 -- Transfer to Frostmage: Brute MUST lose the shield immediately
 assert(OgreDuo.applySingleShield(ctx,"ogre_frostmage")==true)
 assert(not brute:HasModifier("modifier_wc_ogre_frost_shield") and mage:HasModifier("modifier_wc_ogre_frost_shield"))
 assert(ctx.shieldHolder=="ogre_frostmage")
 assert(M.events:count("ogre_shield_transferred")==2)

 -- Verify shield recipient selection heuristics and Dec 28 Delta §3.1 rule (no shield if either ogre is dead)
 assert(OgreDuo.chooseShieldRecipient("ogre_brute",true,80,true,50,false,nil,C.mage)=="ogre_frostmage")
 assert(OgreDuo.chooseShieldRecipient("ogre_brute",true,80,true,90,true,nil,C.mage)=="ogre_frostmage")
 assert(OgreDuo.chooseShieldRecipient("ogre_brute",false,0,true,60,false,nil,C.mage)==nil,"Dead Brute must disable shared shield")
 assert(OgreDuo.chooseShieldRecipient("ogre_frostmage",true,60,false,0,false,nil,C.mage)==nil,"Dead Frostmage must disable shared shield")
 assert(OgreDuo.chooseShieldRecipient("ogre_brute",true,80,true,80,false,{targetBoss="ogre_frostmage"},C.mage)=="ogre_frostmage")

 -- 4. Verify Heal Beam interruption rules (Brute hit always interrupts; chip damage respects configurable threshold)
 assert(OgreDuo.shouldInterruptHeal("brute_friendly_hit",0,C.mage)==true)
 assert(OgreDuo.shouldInterruptHeal("stun",0,C.mage)==true)
 assert(OgreDuo.shouldInterruptHeal("range_break",0,C.mage)==true)
 assert(OgreDuo.shouldInterruptHeal("hero_damage",500,{interruptDamageThreshold=0})==false,"Zero threshold must not auto-interrupt on chip damage")
 assert(OgreDuo.shouldInterruptHeal("hero_damage",500,{interruptDamageThreshold=600})==false)
 assert(OgreDuo.shouldInterruptHeal("hero_damage",650,{interruptDamageThreshold=600})==true)

 -- 5. Verify duo boss death lifecycle in EncounterManager
 local def=OgreDuo.buildDefinition()
 assert(def.id=="ogre_duo" and def.kind=="boss")
 local bossA=makeMockBoss("ogre_brute",500)
 local bossB=makeMockBoss("ogre_frostmage",500)
 M:registerBoss({id="ogre_brute",kind="ogre_brute",entity=bossA})
 M:registerBoss({id="ogre_frostmage",kind="ogre_frostmage",entity=bossB})
 assert(M.bosses:aliveCount()==2 and not M.bosses:allDead())
 bossB.alive=false
 clock=clock+1
 M.bosses:tick(M:getWorldSnapshot(true),M.director,M:_buildContext(),clock)
 assert(M.bosses:aliveCount()==1 and not M.bosses:allDead(),"Surviving partner keeps fight active")
 bossA.alive=false
 clock=clock+1
 M.bosses:tick(M:getWorldSnapshot(true),M.director,M:_buildContext(),clock)
 assert(M.bosses:aliveCount()==0 and M.bosses:allDead(),"Fight completes when both ogres die")
 assert(M.events:count("boss_died")==2)

 assert(C.brute.basicStunDuration>0 and modifier_wc_ogre_action_lock~=nil)
 print("[WC] ogre duo boss self-test passed")
end
