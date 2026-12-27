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

 -- 8. Trolls single-pass heal index (O(N)) + caster attack-token throttling (trolls & winged)
 do
  local origGR = _G.GameRules
  local origVec = _G.Vector
  local nowT = 100.0
  local function mkVec(x, y, z) return { x = x or 0, y = y or 0, z = z or 0 } end
  local okT, errT = pcall(function()
   _G.Vector = mkVec
   _G.GameRules = { GetGameTime = function() return nowT end, IsGamePaused = function() return false end }
   local function mkFoe(kind, x, y, hp, maxHp, hpCallsRef)
    return {
     wc = kind,
     _pos = mkVec(x, y, 0),
     _hp = hp,
     _maxHp = maxHp,
     _mana = 500,
     _healed = 0,
     IsNull = function() return false end,
     IsAlive = function() return true end,
     GetAbsOrigin = function(s) return s._pos end,
     GetHealth = function(s) if hpCallsRef then hpCallsRef.n = hpCallsRef.n + 1 end return s._hp end,
     GetMaxHealth = function(s) return s._maxHp end,
     GetMana = function(s) return s._mana end,
     ReduceMana = function(s, v) s._mana = math.max(0, s._mana - v) end,
     Heal = function(s, v) s._healed = s._healed + v; s._hp = math.min(s._maxHp, s._hp + v) end,
     IsStunned = function() return false end,
     IsHexed = function() return false end,
     IsSilenced = function() return false end,
    }
   end
   local hpCalls = { n = 0 }
   local foes = {}
   for i = 1, 4 do foes[#foes + 1] = mkFoe("troll_healer", i * 50, 0, 1000, 1000, hpCalls) end
   for i = 1, 7 do foes[#foes + 1] = mkFoe("troll_melee", i * 40, 20, 1000, 1000, hpCalls) end
   local lowest = mkFoe("troll_melee", 60, 10, 200, 1000, hpCalls) -- 0.2 ratio
   foes[#foes + 1] = lowest
   foes[#foes + 1] = mkFoe("troll_melee", 90, 10, 500, 1000, hpCalls) -- 0.5 ratio
   local idx = Trolls.indexFoesForHeal(foes, 250)
   assert(idx.injuredCount == 2 and idx.lowestInjured and idx.lowestInjured.ent == lowest,
    "indexFoesForHeal must identify lowest HP ratio injured ally in single pass")
   assert(hpCalls.n == #foes, "indexFoesForHeal must read GetHealth once per foe, got " .. hpCalls.n)

   -- Verify Trolls.onTick performs O(N) health reads across 4 healers x 13 foes
   hpCalls.n = 0
   local mgrT = Manager.new({ timeFn = function() return nowT end, traceEnabled = false })
   mgrT.arena = { foes = foes, center = mkVec(0, 0, 0) }
   Trolls.buildDefinition().onTick(mgrT, {}, 0.1, {})
   assert(hpCalls.n == #foes, "Trolls onTick must read GetHealth strictly once per foe (O(N)), got " .. hpCalls.n)
   assert(lowest._healed > 0, "Healer must heal nearby injured ally inside Voodoo radius")
   Trolls.clearAll()

   -- Verify attack-token throttling (dangerous_ability cap = 2) for troll_net
   local hero = mkFoe("hero", 0, 0, 1000, 1000, nil)
   hero.IsHero = function() return true end
   local netters = {
    mkFoe("troll_net", 100, 0, 500, 500, nil),
    mkFoe("troll_net", 120, 0, 500, 500, nil),
    mkFoe("troll_net", 140, 0, 500, 500, nil),
   }
   local netCasts = 0
   local origCastNet = Trolls.castGroundNet
   Trolls.castGroundNet = function() netCasts = netCasts + 1; return true end
   local mgrNet = Manager.new({ timeFn = function() return nowT end, traceEnabled = false })
   mgrNet.team = { [0] = hero }
   mgrNet.arena = { foes = netters, center = mkVec(0, 0, 0) }
   local origFindHero = require("winter.encounters.common").findNearestHero
   require("winter.encounters.common").findNearestHero = function() return hero, 150 end
   local okNet, errNet = pcall(function()
    Trolls.buildDefinition().onTick(mgrNet, {}, 0.1, {})
    assert(netCasts == 2, "troll_net must throttle simultaneous casts via dangerous_ability token cap=2, got " .. netCasts)
   end)
   Trolls.castGroundNet = origCastNet
   Trolls.clearAll()
   if not okNet then require("winter.encounters.common").findNearestHero = origFindHero; error(errNet) end

   -- Verify attack-token throttling (dangerous_ability cap = 2) for wildwing_ripper
   local rippers = {
    mkFoe("wildwing_ripper", 100, 0, 500, 500, nil),
    mkFoe("wildwing_ripper", 120, 0, 500, 500, nil),
    mkFoe("wildwing_ripper", 140, 0, 500, 500, nil),
   }
   local tornadoCasts = 0
   local origCastTornado = Winged.castTornado
   Winged.castTornado = function() tornadoCasts = tornadoCasts + 1; return true end
   local mgrWing = Manager.new({ timeFn = function() return nowT end, traceEnabled = false })
   mgrWing.team = { [0] = hero }
   mgrWing.arena = { foes = rippers, center = mkVec(0, 0, 0) }
   local okWing, errWing = pcall(function()
    Winged.buildDefinition().onTick(mgrWing, {}, 0.1, {})
    assert(tornadoCasts == 2, "wildwing_ripper must throttle simultaneous casts via dangerous_ability token cap=2, got " .. tornadoCasts)
   end)
   Winged.castTornado = origCastTornado
   require("winter.encounters.common").findNearestHero = origFindHero
   Winged.clearAll()
   if not okWing then error(errWing) end
  end)
  _G.GameRules = origGR
  _G.Vector = origVec
  if not okT then error(errT) end
 end

 print("[WC] all 9 normal encounters self-test passed")
end
