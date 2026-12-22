-- Unified isolated pure-Lua self-test for all 9 normal encounters and Universal Test Tools integration.
return function()
 local Registry=require("winter.encounters.registry")
 local Manager=require("winter.encounters.manager")
 local TT=require("winter.test_tools")
 local Run=require("winter.run")
 local Pack=require("winter.encounters.pack_all")
 local Bears=require("winter.encounters.bears")
 local Trolls=require("winter.encounters.trolls")
 local Stone=require("winter.encounters.stone")
 local Winged=require("winter.encounters.winged")
 local Forest=require("winter.encounters.forest")
 local Meepo=require("winter.encounters.meepo")

 -- 1. Verify all 9 normal encounters are registered in EncounterManager.registry & WinterTestTools
 Registry.registerDefaults(Run)
 local M=Manager.new({timeFn=function() return 10 end,traceEnabled=false})
 local tools=TT.new({encounters=M})
 Pack.init(tools)

 for _,id in ipairs(Pack.encounterIds) do
  local def=Registry.get(id)
  assert(def~=nil and def.kind=="normal","Missing registered normal encounter: "..id)
  assert(tools.providers[id]~=nil,"Missing WinterTestTools provider for encounter: "..id)
 end

 -- Verify all key enemy units across all 9 rooms exist in the universal unit catalog
 for _,kind in ipairs({
  "wolf","alpha","vhoul","blood",
  "ghost","wraith","prophet",
  "troll_melee","troll_healer","troll_net","troll_thief",
  "golem_stone","golem_granite","tiny",
  "wildwing_small","wildwing_ripper","hawk_main",
  "bear_small","bear_large","ursa",
  "megameepo","meepo",
  "gaoler","clockwerk","tinker",
  "pinecone","mushroom","hoodwink",
 }) do
  assert(tools.unitCatalog[kind]~=nil,"Missing unit catalog entry: "..kind)
 end

 -- 2. Bears (§2.3.6): one-time hibernation at <=15% HP, tier scaling small < large < ursa, accumulated wake damage
 local sr,sw=Bears.getHibernationProfile("bear_small")
 local lr,lw=Bears.getHibernationProfile("bear_large")
 local ur,uw=Bears.getHibernationProfile("ursa")
 assert(sr<lr and lr<ur and sw<lw and lw<uw,"Bear hibernation regen & wake threshold must scale small < large < ursa")
 local bs={kind="bear_large",hibernated=false,sleeping=false}
 assert(Bears.evaluateHibernation(bs,40,0)=="none")
 assert(Bears.evaluateHibernation(bs,15,0)=="entered_hibernation" and bs.sleeping==true)
 assert(Bears.evaluateHibernation(bs,15,100)=="sleeping","Chip damage below wake threshold must not wake bear")
 assert(Bears.evaluateHibernation(bs,20,lw)=="woke_up" and bs.sleeping==false)
 assert(Bears.evaluateHibernation(bs,10,0)=="none","Bear must NEVER hibernate a second time")

 -- 3. Trolls (§2.3.3): Voodoo 50% radius + Thief Jinada hunt -> steal -> flee -> hunt cycle
 assert(Trolls.getVoodooRadius()==250,"Troll healer Voodoo radius must be 50% of 500 = 250")
 local ts={jinadaReadyAt=0,stolenTotal=0}
 assert(Trolls.stepThiefState(ts,10,false)=="hunt")
 assert(Trolls.stepThiefState(ts,11,true)=="steal" and ts.stolenTotal>0)
 assert(Trolls.stepThiefState(ts,12,true)=="flee","Thief must flee while Jinada is on cooldown")
 assert(Trolls.stepThiefState(ts,25,false)=="hunt","Thief must return to hunt once Jinada is ready")

 -- 4. Stone Giants (§2.3.4): Tiny monotonic shrinking stages 3->2->1->0 & attack range scaling
 local st1,d1=Stone.computeTinyStage(74,3) assert(st1==2 and d1==1)
 local st2,d2=Stone.computeTinyStage(49,2) assert(st2==1 and d2==1)
 local st3,d3=Stone.computeTinyStage(24,1) assert(st3==0 and d3==1)
 local stUp,dUp=Stone.computeTinyStage(90,1) assert(stUp==1 and dUp==0,"Tiny must not regrow automatically")
 assert(Stone.getTinyAttackRange(3)>Stone.getTinyAttackRange(0))

 -- 5. Winged Flock (§2.3.5): Tornado dies immediately when Wildwing Ripper dies
 local okAlive=Winged.isTornadoOwnerValid(true,false) assert(okAlive==true)
 local okDead,whyDead=Winged.isTornadoOwnerValid(false,false) assert(okDead==false and whyDead=="ripper_dead")

 -- 6. Forest (task §8): Bounce target selection avoids immediate self-rebounce
 local hA={id="A",alive=true,pos={x=0,y=0,z=0}}
 local hB={id="B",alive=true,pos={x=300,y=0,z=0}}
 assert(Forest.pickNextBounceTarget(hA,{hA,hB},600)==hB)
 assert(Forest.pickNextBounceTarget(hA,{hA},600)==nil)

 -- 7. Meepo (§2.3.7): MegaMeepo 5->4->3->2->1 (no refill, 5th fling blocked, 1 guaranteed hole of 4)
 local ms=Meepo.createMegaState(3)
 local holes=0
 for step=1,4 do
  local okF,rem,dig=Meepo.consumeMegaFling(ms)
  assert(okF==true and rem==(5-step))
  if dig then holes=holes+1 end
 end
 assert(holes==1,"Guaranteed 1-of-4 mode must produce exactly 1 burrow hole")
 local ok5,rem5=Meepo.consumeMegaFling(ms)
 assert(ok5==false and rem5==1,"MegaMeepo at stage 1 must not fling further")

 print("[WC] all 9 normal encounters self-test passed")
end
