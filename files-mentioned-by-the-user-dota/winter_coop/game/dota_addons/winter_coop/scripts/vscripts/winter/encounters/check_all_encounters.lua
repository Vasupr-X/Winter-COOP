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
 local DensityCfg=require("winter.encounters.density_cfg")
 local DirectorAPI=require("winter.encounters.director_api")
 local WorldState=require("winter.encounters.world_state")
 local HordeAI=require("winter.ai.horde_ai")
 local MechCfg=require("winter.encounters.mechanical_cfg")
 local ArenaCfg=require("winter.arena_cfg")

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

 -- 6. Forest (Dec 28 §2.9): Bounce target selection avoids immediate self-rebounce & linear non-homing direction
 local hA={id="A",alive=true,pos={x=0,y=0,z=0}}
 local hB={id="B",alive=true,pos={x=300,y=0,z=0}}
 assert(Forest.pickNextBounceTarget(hA,{hA,hB},600)==hB)
 assert(Forest.pickNextBounceTarget(hA,{hA},600)==nil)
 local linDir=Forest.pickLinearBounceDirection({x=0,y=0,z=0},hA,{hA,hB},600)
 assert(linDir and math.abs(linDir.x-1)<1e-4 and math.abs(linDir.y)<1e-4,"Linear bounce direction must lock unit vector toward target")
 assert(Forest.spawnMushroomCloud==nil,"Excluded [I] mushroom death cloud must be removed")
 assert(Forest.cfg.pinecone.bounces==nil and Forest.cfg.pinecone.maxSafetyBounces>3,"Pinecone must not be capped at 3 bounces")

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
  local origParticles = _G.ParticleManager
  local origFindUnits = _G.FindUnitsInRadius
  local nowT = 100.0
  local function mkVec(x, y, z)
   local v = { x = x or 0, y = y or 0, z = z or 0 }
   return setmetatable(v, {
    __sub = function(a, b) return mkVec((a.x or 0) - (b.x or 0), (a.y or 0) - (b.y or 0), (a.z or 0) - (b.z or 0)) end,
    __add = function(a, b) return mkVec((a.x or 0) + (b.x or 0), (a.y or 0) + (b.y or 0), (a.z or 0) + (b.z or 0)) end,
    __index = {
     Length2D = function(s) return math.sqrt((s.x or 0) * (s.x or 0) + (s.y or 0) * (s.y or 0)) end,
     Length = function(s) return math.sqrt((s.x or 0) * (s.x or 0) + (s.y or 0) * (s.y or 0) + (s.z or 0) * (s.z or 0)) end,
    },
   })
  end
  local okT, errT = pcall(function()
   _G.Vector = mkVec
   -- The fixture supplies units itself and uses table-backed vectors.
   _G.FindUnitsInRadius = function() return {} end
   -- Keep its effects in the fixture, away from Source 2 native calls.
   local particleId = -1
   _G.ParticleManager = {
    CreateParticle = function() particleId = particleId - 1; return particleId end,
    SetParticleControl = function() end,
    DestroyParticle = function() end,
    ReleaseParticleIndex = function() end,
   }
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
  _G.ParticleManager = origParticles
  _G.FindUnitsInRadius = origFindUnits
  if not okT then error(errT) end
 end

 -- 9. Dec 28 Design Delta §1: Pure-Lua density_cfg.lua (zero engine globals), DirectorAPI maxPendingSpawns=96,
 --    WorldState primary vs summon accounting, and overlapping waves
 do
  local src=(debug and debug.getinfo and debug.getinfo(1,"S").source) or ""
  local thisDir=src:match("^@(.+[\\/])")
  local densityPath=thisDir and (thisDir.."density_cfg.lua") or nil
  if densityPath then
   local chunk,loadErr=loadfile(densityPath)
   assert(chunk,"density_cfg.lua must load cleanly: "..tostring(loadErr))
   local env={} -- strictly empty environment: zero Dota globals, zero require()!
   setfenv(chunk,env)
   local pureCfg=chunk()
   assert(type(pureCfg)=="table" and pureCfg.acts[1].liveCap==80 and pureCfg.acts[2].liveCap==100 and pureCfg.acts[3].liveCap==120)
  end
  local a1,a2,a3=DensityCfg.getActProfile(1),DensityCfg.getActProfile(2),DensityCfg.getActProfile(3)
  assert(a1.totalPrimaryMin==200 and a1.totalPrimaryMax==300 and a1.waveSizeMin==50 and a1.waveSizeMax==70 and a1.liveCap==80)
  assert(a2.totalPrimaryMin==300 and a2.totalPrimaryMax==450 and a2.waveSizeMin==70 and a2.waveSizeMax==90 and a2.liveCap==100)
  assert(a3.totalPrimaryMin==450 and a3.totalPrimaryMax==600 and a3.waveSizeMin==90 and a3.waveSizeMax==110 and a3.liveCap==120)
  assert(DensityCfg.flags.graniteTossMultiplier==0.5)
  assert(DensityCfg.isSummonCategory("ordinary","stone_split")==true)
  assert(DensityCfg.isSummonCategory("ordinary","melee")==false)
  local okThin,whyThin=DensityCfg.shouldTriggerOverlap(1,{now=20,lastWaveAt=10,liveCount=20,pendingCount=0,lastWaveSize=60,primarySpawned=60})
  assert(okThin==true and whyThin=="previous_wave_thinned")
  local okCap,whyCap=DensityCfg.shouldTriggerOverlap(1,{now=30,lastWaveAt=10,liveCount=80,pendingCount=0,lastWaveSize=60,primarySpawned=80})
  assert(okCap==false and whyCap=="live_cap_reached")
  local okGap,whyGap=DensityCfg.shouldTriggerOverlap(1,{now=12,lastWaveAt=10,liveCount=10,pendingCount=0,lastWaveSize=60,primarySpawned=10})
  assert(okGap==false and whyGap=="min_overlap_gap")
  local dapi=DirectorAPI.new(nil,{timeFn=function() return 0 end})
  assert(dapi.limits.maxPendingSpawns==96,"DirectorAPI.maxPendingSpawns must be 96, got "..tostring(dapi.limits.maxPendingSpawns))
  local ws=WorldState.new({timeFn=function() return 5 end,act=2})
  ws:recordSpawn(false,50)
  ws:recordSpawn(true,12)
  local snap=ws:getSnapshot({team={},foes={},pending={},encounter={active=true}},true)
  assert(snap.act==2 and snap.primarySpawned==50 and snap.summonedSpawned==12 and snap.liveCap==100)
 end

 -- 10. Dec 28 Design Delta KV parity checks (Vhoul 550, Ghost/Wraith ranged + Wraith MR, Thief bounty=0,
 --     Mushroom 0.78 < Pinecone 1.0, Gaoler 0.62 < Clockwerk 1.22, npc_wc_gust_ice ice_shards.vmdl)
 do
  local src=(debug and debug.getinfo and debug.getinfo(1,"S").source) or ""
  local thisDir=src:match("^@(.+[\\/])")
  local kvPath=thisDir and (thisDir.."../../../npc/npc_units_custom.txt") or nil
  if kvPath then
   local fh=io.open(kvPath,"rb")
   assert(fh,"Could not open npc_units_custom.txt at "..tostring(kvPath))
   local txt=fh:read("*a") fh:close()
   local function unitBlock(name)
    local startIdx=txt:find('"'..name..'"',1,true)
    assert(startIdx,"Missing unit block in npc_units_custom.txt: "..name)
    local brace=txt:find("{",startIdx,true)
    local depth,i=0,brace
    while i<=#txt do
     local c=txt:sub(i,i)
     if c=="{" then depth=depth+1
     elseif c=="}" then depth=depth-1 if depth==0 then return txt:sub(brace,i) end end
     i=i+1
    end
    error("Unclosed KV block for "..name)
   end
   local function kvVal(blk,key)
    return blk:match('"'..key..'"%s+"([^"]+)"')
   end
   assert(kvVal(unitBlock("npc_winter_vhoul"),"AttackRange")=="550","Vhoul AttackRange must be 550")
   local ghostB=unitBlock("npc_winter_ghost")
   assert(kvVal(ghostB,"AttackCapabilities")=="DOTA_UNIT_CAP_RANGED_ATTACK","Ghost must be ranged")
   assert(kvVal(ghostB,"ProjectileModel")~=nil and tonumber(kvVal(ghostB,"AttackRange"))>=450)
   local wraithB=unitBlock("npc_winter_wraith")
   assert(kvVal(wraithB,"AttackCapabilities")=="DOTA_UNIT_CAP_RANGED_ATTACK","Wraith must be ranged")
   assert(kvVal(wraithB,"ProjectileModel")~=nil and tonumber(kvVal(wraithB,"AttackRange"))>=500)
   assert(tonumber(kvVal(wraithB,"MagicalResistance")) and tonumber(kvVal(wraithB,"MagicalResistance"))>0,"Wraith must define MagicalResistance in KV")
   local thiefB=unitBlock("npc_winter_troll_thief")
   assert(kvVal(thiefB,"BountyGoldMin")=="0" and kvVal(thiefB,"BountyGoldMax")=="0","Thief KV bounty must be 0 to avoid double 120g")
   assert(tonumber(kvVal(unitBlock("npc_winter_mushroom"),"ModelScale"))<tonumber(kvVal(unitBlock("npc_winter_pinecone"),"ModelScale")),"Mushroom ModelScale must be smaller than Pinecone")
   assert(tonumber(kvVal(unitBlock("npc_winter_gaoler"),"ModelScale"))<tonumber(kvVal(unitBlock("npc_winter_clockwerk"),"ModelScale")),"Gaoler ModelScale must be smaller than Clockwerk")
   assert(kvVal(unitBlock("npc_wc_gust_ice"),"Model")=="models/particle/ice_shards.vmdl","npc_wc_gust_ice must use models/particle/ice_shards.vmdl")
  end
  assert(MechCfg.cog.distance>1050 and MechCfg.rocket.distance>1350,"Mechanical cog/rocket ranges must be increased")
 end

 -- 11. Dec 28 Design Delta §2.1–§2.9 Behavioral Regressions (Wolves, Spirits/Calling, Trolls, Stone, Bears, Forest)
 do
  local function mkVec(x,y,z)
   local v={x=x or 0,y=y or 0,z=z or 0}
   return setmetatable(v,{
    __add=function(a,b) return mkVec(a.x+b.x,a.y+b.y,a.z+b.z) end,
    __sub=function(a,b) return mkVec(a.x-b.x,a.y-b.y,a.z-b.z) end,
    __mul=function(a,b)
     if type(a)=="number" then return mkVec(a*b.x,a*b.y,a*b.z) end
     return mkVec(a.x*b,a.y*b,a.z*b)
    end,
    __index={
     Length2D=function(s) return math.sqrt(s.x*s.x+s.y*s.y) end,
     Length=function(s) return math.sqrt(s.x*s.x+s.y*s.y+s.z*s.z) end,
     Normalized=function(s) local l=s:Length(); if l<1e-6 then return mkVec(1,0,0) end return mkVec(s.x/l,s.y/l,s.z/l) end,
    },
   })
  end
  local origG={}
  for _,k in ipairs({"GameRules","Vector","ParticleManager","GetGroundPosition","ApplyDamage","EmitSoundOnLocationWithCaster","StopSoundOn","FindUnitsInRadius","CreateTempTreeWithModel","CreateTempTree","UTIL_Remove","DoUniqueString","GridNav","class","IsServer","IsClient","LinkLuaModifier","LUA_MODIFIER_MOTION_NONE","PATTACH_WORLDORIGIN","PATTACH_ABSORIGIN_FOLLOW","PATTACH_POINT_FOLLOW","DAMAGE_TYPE_PHYSICAL","DAMAGE_TYPE_MAGICAL","DAMAGE_TYPE_PURE","DOTA_TEAM_GOODGUYS","DOTA_TEAM_BADGUYS","DOTA_UNIT_TARGET_TEAM_FRIENDLY","DOTA_UNIT_TARGET_TEAM_ENEMY","DOTA_UNIT_TARGET_BASIC","DOTA_UNIT_TARGET_HERO","DOTA_UNIT_TARGET_FLAG_NONE","FIND_CLOSEST","ACT_DOTA_CAST_ABILITY_1","ACT_DOTA_CAST_ABILITY_2","ACT_DOTA_ATTACK","DOTA_ModifyGold_CreepKill","DOTA_ModifyGold_Unspecified"}) do
   origG[k]=rawget(_G,k)
  end
  local origRoster=package.loaded["winter.roster"]
  local origWardrobe=package.loaded["winter.wardrobe"]
  local nowT=10.0
  local nextFx,nextTid=1,1
  local timers,fxRecs,dmgLog={},{},{}
  local savedProf=ArenaCfg.ACTIVE_PROFILE
  local okB,errB=pcall(function()
   ArenaCfg.ACTIVE_PROFILE="enlarged_9000" -- allows Calling radius to reach full 2000u uncapped by 1720 inner_3840 wall
   _G.Vector=mkVec
   _G.class=function(b) return b or {} end
   _G.IsServer=function() return true end
   _G.IsClient=function() return false end
   _G.LinkLuaModifier=function() end
   _G.LUA_MODIFIER_MOTION_NONE=0
   _G.PATTACH_WORLDORIGIN=0 _G.PATTACH_ABSORIGIN_FOLLOW=1 _G.PATTACH_POINT_FOLLOW=2
   _G.DAMAGE_TYPE_PHYSICAL=1 _G.DAMAGE_TYPE_MAGICAL=2 _G.DAMAGE_TYPE_PURE=4
   _G.DOTA_TEAM_GOODGUYS=2 _G.DOTA_TEAM_BADGUYS=3
   _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY=1 _G.DOTA_UNIT_TARGET_TEAM_ENEMY=2
   _G.DOTA_UNIT_TARGET_BASIC=18 _G.DOTA_UNIT_TARGET_HERO=1 _G.DOTA_UNIT_TARGET_FLAG_NONE=0
   _G.FIND_CLOSEST=1 _G.ACT_DOTA_CAST_ABILITY_1=1510 _G.ACT_DOTA_CAST_ABILITY_2=1511 _G.ACT_DOTA_ATTACK=1503
   _G.DOTA_ModifyGold_CreepKill=1 _G.DOTA_ModifyGold_Unspecified=0
   _G.GetGroundPosition=function(v) return mkVec(v.x,v.y,128) end
   _G.EmitSoundOnLocationWithCaster=function() end
   _G.StopSoundOn=function() end
   _G.DoUniqueString=function(p) nextTid=nextTid+1 return (p or "t")..nextTid end
   _G.UTIL_Remove=function(e) if e then e._null=true e._alive=false end end
   _G.GridNav={IsTraversable=function() return true end,IsBlocked=function() return false end,GetAllTreesAroundPoint=function() return {} end}
   _G.ParticleManager={
    CreateParticle=function(_,path) local id=nextFx nextFx=nextFx+1 fxRecs[id]={path=path,destroyed=false,released=false,cps={}} return id end,
    SetParticleControl=function(_,id,cp,v) if fxRecs[id] then fxRecs[id].cps[cp]=v end end,
    SetParticleControlForward=function() end,
    SetParticleControlEnt=function() end,
    DestroyParticle=function(_,id) if fxRecs[id] then fxRecs[id].destroyed=true end end,
    ReleaseParticleIndex=function(_,id) if fxRecs[id] then fxRecs[id].released=true end end,
   }
   _G.ApplyDamage=function(spec)
    dmgLog[#dmgLog+1]=spec
    if spec.victim and spec.victim._hp then spec.victim._hp=math.max(0,spec.victim._hp-(spec.damage or 0)) end
   end
   local modeEnt={SetContextThink=function(_,k,fn,d) timers[k]={fn=fn,at=nowT+(d or 0)} end}
   local allUnits={}
   _G.FindUnitsInRadius=function(team,origin,_,r,tTeam)
    local out={}
    for _,u in ipairs(allUnits) do
     if not u._null and u._alive then
      local okT=(tTeam==DOTA_UNIT_TARGET_TEAM_FRIENDLY and u._team==team) or (tTeam==DOTA_UNIT_TARGET_TEAM_ENEMY and u._team~=team)
      if okT and (u._pos-origin):Length2D()<=r then out[#out+1]=u end
     end
    end
    return out
   end
   _G.CreateTempTreeWithModel=function(pos,dur,mdl)
    local t={_pos=pos,_dur=dur,_mdl=mdl,_standing=true,_null=false,
     IsNull=function(s) return s._null end,IsStanding=function(s) return s._standing and not s._null end,
     GetAbsOrigin=function(s) return s._pos end,CutDown=function(s) s._standing=false s._null=true end}
    return t
   end
   package.loaded["winter.roster"]={timeRate=function() return 1 end,redirect=function() return nil end}
   package.loaded["winter.wardrobe"]={equip=function() end}
   local function adv(dt,step)
    local inc=step or 0.05
    local target=nowT+dt
    while nowT<target-1e-9 do
     nowT=math.min(target,nowT+inc)
     local due={}
     for k,r in pairs(timers) do if r.at<=nowT+1e-9 then due[#due+1]=k end end
     for _,k in ipairs(due) do
      local r=timers[k]
      if r then
       local nxt=r.fn()
       if nxt then r.at=nowT+nxt else timers[k]=nil end
      end
     end
    end
   end
   local entSeq=1
   local function mkU(kind,team,x,y,opts)
    opts=opts or {}
    entSeq=entSeq+1
    local u={
     _id=entSeq,wc=kind,_team=team,_pos=mkVec(x,y,128),_alive=true,_null=false,
     _hp=opts.hp or 1000,_maxHp=opts.maxHp or 1000,_mods={},_gold=0,_casts={},_moved=nil,
     captain=opts.captain==true,winterFoe=(team==3),
     entindex=function(s) return s._id end,
     GetTeamNumber=function(s) return s._team end,
     IsNull=function(s) return s._null end,
     IsAlive=function(s) return s._alive and not s._null end,
     IsRealHero=function() return opts.isHero==true end,
     IsStunned=function() return false end,
     IsSilenced=function() return false end,
     IsHexed=function() return false end,
     IsChanneling=function() return false end,
     IsInvulnerable=function() return false end,
     GetAbsOrigin=function(s) return s._pos end,
     SetAbsOrigin=function(s,p) s._pos=mkVec(p.x,p.y,p.z) end,
     GetHealth=function(s) return s._hp end,
     GetMaxHealth=function(s) return s._maxHp end,
     GetHealthPercent=function(s) return (s._hp/math.max(1,s._maxHp))*100 end,
     SetHealth=function(s,v) s._hp=math.max(0,math.min(s._maxHp,v)) end,
     Heal=function(s,v) s._hp=math.min(s._maxHp,s._hp+(v or 0)) end,
     ModifyGold=function(s,v) s._gold=s._gold+v end,
     Script_GetAttackRange=function() return opts.range or 150 end,
     Stop=function() end,FaceTowards=function() end,StartGesture=function() end,
     EmitSound=function() end,StopSound=function() end,
     MoveToPosition=function(s,p) s._moved=p end,
     MoveToTargetToAttack=function(s,t) s._atk=t end,
     CastAbilityOnTarget=function(s,tgt,ab) s._casts[#s._casts+1]={target=tgt,ab=ab} if ab and ab.StartCooldown then ab:StartCooldown(6) end end,
     FindAbilityByName=function(s,name) return opts.abilities and opts.abilities[name] or nil end,
     AddNewModifier=function(s,caster,_,mname,kv) s._mods[mname]={caster=caster,kv=kv,Destroy=function() s._mods[mname]=nil end,IsNull=function() return false end} return s._mods[mname] end,
     HasModifier=function(s,mname) return s._mods[mname]~=nil end,
     FindModifierByName=function(s,mname) return s._mods[mname] end,
     RemoveModifierByName=function(s,mname) s._mods[mname]=nil end,
    }
    allUnits[#allUnits+1]=u
    return u
   end
   package.loaded["winter.combat"]=nil
   local Combat=require("winter.combat")
   Combat.init()
   local em={active={id="test",active=true},arena={center=mkVec(0,0,128),foes={}},team={},getState=function(s) return s.active end,trackTimer=function() end}
   _G.GameRules={GetGameTime=function() return nowT end,IsGamePaused=function() return false end,GetGameModeEntity=function() return modeEnt end,WinterEncounters=em}

   -- (11a) Wolves: Alpha aura ticks in Manager:stepEnemies even when HordeAI handles movement
   local hHero=mkU("hero",2,0,0,{isHero=true})
   local alpha1=mkU("alpha",3,120,0,{hp=900,maxHp=900})
   local pup1=mkU("wolf",3,200,0,{hp=380,maxHp=380})
   em.team={[0]=hHero}
   em.arena.foes={alpha1,pup1}
   em.arena.step=function(tm,ord,hook)
    for _,u in ipairs(em.arena.foes) do hook(u,hHero,120) end
    return #em.arena.foes
   end
   local mgrW=Manager.new({arena=em.arena,combat=Combat,team=em.team,timeFn=function() return nowT end,traceEnabled=false})
   mgrW:stepEnemies(em.team,true)
   assert(pup1:HasModifier("modifier_wc_pack"),"Alpha aura must apply modifier_wc_pack even when HordeAI handles movement")

   -- (11b) Wolves: small wolf follows Alpha, reassigns when Alpha1 dies, falls back solo when none left
   local alpha2=mkU("alpha",3,900,0,{hp=900,maxHp=900})
   alpha1._pos=mkVec(100,0,128)
   pup1._pos=mkVec(-400,0,128) -- nearest is alpha1 at dist 500 > 380 leash; alpha2 is at 1300
   local hai=HordeAI.new({timeFn=function() return nowT end})
   local wSnap={time=nowT,heroes={{entity=hHero,alive=true,pos=hHero._pos}},enemies={
    {entity=alpha1,entindex=alpha1._id,kind="alpha",alive=true,pos=alpha1._pos},
    {entity=alpha2,entindex=alpha2._id,kind="alpha",alive=true,pos=alpha2._pos},
   },hazards={}}
   local wCmd=hai:decide(pup1,hHero,500,wSnap)
   assert(wCmd and wCmd.action=="move" and hai:getWolfLeader(pup1)==tostring(alpha1._id),"Wolf must follow nearest living Alpha")
   alpha1._alive=false
   wSnap.enemies[1].alive=false
   hai:decide(pup1,hHero,900,wSnap)
   assert(hai:getWolfLeader(pup1)==tostring(alpha2._id),"Wolf must reassign to surviving Alpha2")
   alpha2._alive=false
   wSnap.enemies[2].alive=false
   hai:decide(pup1,hHero,900,wSnap)
   assert(hai:getWolfLeader(pup1)==nil,"Wolf must clear leader and go solo when no Alpha remains")

   -- (11c) Vhoul kite trigger tightened 360 -> 250
   local vh=mkU("vhoul",3,300,0,{range=550})
   local vhMid=hai:decide(vh,hHero,300,{time=nowT,heroes={{entity=hHero,alive=true,pos=hHero._pos}},enemies={},hazards={}})
   assert(vhMid and vhMid.action=="attack","Vhoul at 300u (>250 trigger) must attack instead of kiting")
   local vhClose=hai:decide(vh,hHero,200,{time=nowT,heroes={{entity=hHero,alive=true,pos=hHero._pos}},enemies={},hazards={}})
   assert(vhClose and vhClose.action=="retreat","Vhoul at 200u (<250 trigger) must retreat")

   -- (11d) Bloodrage reusable on cooldown (alpha healthy, self <=50% HP) + Blood Rite soft anti-stacking
   local rageCd=0
   local rageAb={IsFullyCastable=function() return nowT>=rageCd end,StartCooldown=function(_,d) rageCd=nowT+d end}
   local blood=mkU("blood",3,0,0,{captain=true,hp=2000,maxHp=2000,abilities={bloodseeker_bloodrage=rageAb}})
   blood.nextSpell=999
   local alphaLive=mkU("alpha",3,100,0,{hp=900,maxHp=900})
   Combat.order(blood,hHero,200,{blood,alphaLive},em.team)
   assert(#blood._casts==1 and blood._casts[1].target==alphaLive,"Healthy Blood Wolf must cast Bloodrage on Alpha")
   blood._hp=800 -- 40% HP
   nowT=nowT+7
   Combat.order(blood,hHero,200,{blood,alphaLive},em.team)
   assert(#blood._casts==2 and blood._casts[2].target==blood,"Low-HP Blood Wolf must reuse Bloodrage on self after cooldown")

   -- Blood Rite soft anti-stacking: moving hero blocks duplicate center; stationary hero allows it
   local hMov=mkU("hero",2,500,0,{isHero=true})
   Combat.clear()
   Combat.forceZone(blood,hMov)
   assert(Combat.pickBloodRiteTarget(blood,hMov,{[0]=hMov},nowT)==nil,"Moving hero under active Blood Rite must be skipped for stacking")
   Combat.trackHeroMotion({[0]=hMov},nowT)
   Combat.trackHeroMotion({[0]=hMov},nowT+2.0)
   assert(Combat.pickBloodRiteTarget(blood,hMov,{[0]=hMov},nowT+2.0)==hMov,"Stationary hero may be punished by multiple Blood Rites")
   Combat.clear()

   -- (11e) Spirits: Ghost/Wraith no Vhoul kiting, Wraith applies slow + frail, The Calling 500->2000 (+150/s), 4->14 (+1/s), 3s-10s, NO shrink
   local gh=mkU("ghost",3,200,0,{range=450})
   local ghCmd=hai:decide(gh,hHero,200,{time=nowT,heroes={},enemies={},hazards={}})
   assert(ghCmd and ghCmd.action=="attack","Ranged Ghost must NOT use Vhoul kiting")
   local wr=mkU("wraith",3,200,0,{range=520})
   local biteMod=setmetatable({GetParent=function() return wr end},{__index=_G.modifier_wc_bite})
   biteMod:OnAttackLanded({attacker=wr,target=hHero})
   assert(hHero:HasModifier("modifier_wc_frail") and hHero:HasModifier("modifier_wc_chill"),"Wraith attack must apply BOTH frail and chill slow")

   local dp=mkU("prophet",3,0,0,{captain=true})
   local hFar=mkU("hero",2,5000,0,{isHero=true})
   Combat.forceZone(dp,mkVec(0,0,128))
   local zEmpty=Combat.zones[1]
   assert(zEmpty.r==500,"The Calling must start at radius 500")
   adv(2.5,0.5) Combat.tick({[0]=hFar},nowT)
   assert(#Combat.zones==1 and zEmpty.r>500,"Empty Calling must stay alive until 3.0s and grow smoothly")
   adv(0.6,0.3) Combat.tick({[0]=hFar},nowT)
   assert(#Combat.zones==0,"Empty Calling must expire at 3.0s")

   -- Hero inside continuously -> grows +150/s to 2000, 4->14 spirits, max 10s, NO shrink on exit
   Combat.clear()
   hHero._pos=mkVec(50,0,128)
   local hExtra1=mkU("hero",2,60,0,{isHero=true})
   local tStart=nowT
   Combat.forceZone(dp,mkVec(0,0,128))
   local zActive=Combat.zones[1]
   for s=1,16 do
    nowT=tStart+s*0.5
    Combat.tick({[0]=hHero,[1]=hExtra1},nowT)
   end
   assert(#Combat.zones==1,"Calling with hero inside must survive to t+8.0s")
   assert(math.abs(zActive.r-1700)<1,"Calling radius at 8.0s must be 500+150*8=1700, got "..tostring(zActive.r))
   assert(#zActive.spirits==12,"Calling spirits at 8.0s must be 4+8=12, got "..tostring(#zActive.spirits))
   -- Multi-hero must NOT multiply extension: exit at 8s, maxEnds is still tStart+10s
   assert(math.abs(zActive.maxEnds-(tStart+10.0))<1e-4,"Multi-hero must never extend maxEnds beyond 10.0s")
   hHero._pos=mkVec(5000,0,128) hExtra1._pos=mkVec(5000,0,128)
   local prevR=zActive.r
   nowT=tStart+9.0
   Combat.tick({[0]=hHero,[1]=hExtra1},nowT)
   assert(#Combat.zones==1 and zActive.r>=prevR and not zActive.shrinking,"Calling must NEVER shrink on hero exit")
   nowT=tStart+10.1
   Combat.tick({[0]=hHero,[1]=hExtra1},nowT)
   assert(#Combat.zones==0,"Calling must end cleanly at 10.0s max lifetime")
   Combat.clear()

   -- (11f) Trolls: Net survives caster death, Thief >=5 allied cover, Healer wounded cluster, single 120g bounty
   allUnits={}
   local netTroll=mkU("troll_net",3,0,0)
   local netHero=mkU("hero",2,300,0,{isHero=true})
   local okN,_,nRec=Trolls.castGroundNet(netTroll,netHero)
   assert(okN and nRec)
   adv(Trolls.cfg.net.windup+0.1,0.05) -- now in flight
   netTroll._alive=false
   Trolls.onUnitDied(netTroll)
   assert(not nRec.cleaned,"Launched net must survive caster death!")
   adv(1.0,0.05)
   assert(netHero:HasModifier("modifier_wc_troll_net_root"),"Net from dead caster must still land and root target")
   Trolls.clearAll()

   local hCov=mkU("hero",2,0,0,{isHero=true})
   local thiefU=mkU("troll_thief",3,100,0)
   local allies6={}
   for i=1,6 do allies6[#allies6+1]=mkU("troll_melee",3,300+i*15,0) end
   local covPos,covCnt=Trolls.pickThiefCoverPosition(thiefU,hCov,allies6,5,650,mkVec(0,0,128))
   assert(covCnt>=5 and covPos.x>390,"Thief must position with >=5 allied cover units between Thief and hero, got "..tostring(covCnt))
   local allies2={mkU("troll_melee",3,300,0),mkU("troll_melee",3,320,0)}
   local _,covCnt2=Trolls.pickThiefCoverPosition(thiefU,hCov,allies2,5,650,mkVec(0,0,128))
   assert(covCnt2==2,"Thief with <5 allies must use maximum available allied cover")

   local healerU=mkU("troll_healer",3,0,0)
   local soloHurt=mkU("troll_melee",3,-600,0,{hp=200,maxHp=1000})
   local cl1=mkU("troll_melee",3,600,0,{hp=300,maxHp=1000})
   local cl2=mkU("troll_melee",3,650,0,{hp=300,maxHp=1000})
   local hIdx=Trolls.indexFoesForHeal({healerU,soloHurt,cl1,cl2},250)
   local clTarget=Trolls.pickHealerClusterTarget(healerU,hIdx,250)
   assert(clTarget and clTarget.x>=590 and clTarget.injuredInRange==2,"Healer must target densest wounded ally cluster")

   -- Double-bounty guard on duplicate unit_died events
   local bHero=mkU("hero",2,0,0,{isHero=true})
   local bMgr=Manager.new({timeFn=function() return nowT end,team={[0]=bHero},traceEnabled=false})
   bMgr.arena={foes={},pending={},center=mkVec(0,0,128)}
   local tDef=Trolls.buildDefinition()
   tDef.onStart(bMgr,{participants=1})
   local deadThief=mkU("troll_thief",3,0,0,{captain=true})
   bMgr.events:emit("unit_died",{unit=deadThief,kind="troll_thief"})
   bMgr.events:emit("unit_died",{unit=deadThief,kind="troll_thief"})
   assert(bHero._gold==Trolls.cfg.thief.killGoldReward,"Thief kill must grant 120g bounty strictly ONCE, got "..tostring(bHero._gold))
   Trolls.clearAll()

   -- (11g) Stone: Grow-scaled non-recursive golem toss
   local d3=Stone.computeGolemThrowDistance(3,"golem_stone")
   local d2=Stone.computeGolemThrowDistance(2,"golem_stone")
   local d1=Stone.computeGolemThrowDistance(1,"golem_stone")
   local d0=Stone.computeGolemThrowDistance(0,"golem_stone")
   local dg=Stone.computeGolemThrowDistance(3,"golem_granite")
   assert(d3>d2 and d2>d1 and d1>d0 and math.abs(d0-d3*0.25)<1e-3)
   assert(math.abs(dg-d3*0.5)<1e-3,"Granite golem toss multiplier must be 0.5")
   local tinyU=mkU("tiny",3,0,0,{captain=true,hp=3200,maxHp=3200})
   local gStone=mkU("golem_stone",3,100,0)
   local gHero=mkU("hero",2,110,0,{isHero=true,hp=1000,maxHp=1000})
   allUnits={tinyU,gStone,gHero} dmgLog={}
   local nL=Stone.launchGolemsFromSlam(tinyU,mkVec(100,0,128),250,{x=1,y=0},3,{tinyU,gStone},3,em)
   assert(nL==1 and gStone.wcBeingLaunched==true,"Tiny Slam must launch nearby stone golem")
   local nRecL=Stone.launchGolemsFromSlam(tinyU,mkVec(100,0,128),250,{x=1,y=0},3,{tinyU,gStone},3,em)
   assert(nRecL==0,"Launched golem must never be recursively re-launched")
   adv(0.5,0.05)
   assert(gStone.wcBeingLaunched==false and #dmgLog>=1,"Launched golem must damage hero and clear launch flag")
   Stone.clearAll()

   -- (11h) Bears: Large Bear Clap wakes sleeping ally up to sleep heal cap; never heals awake ally
   local bigB=mkU("bear_large",3,0,0,{hp=1350,maxHp=1350})
   local sleepB=mkU("bear_small",3,100,0,{hp=100,maxHp=1000})
   sleepB.wcSleepStartHp=100
   sleepB:AddNewModifier(sleepB,nil,"modifier_wc_bear_hibernation",{duration=10})
   local awakeB=mkU("bear_small",3,120,0,{hp=300,maxHp=1000})
   local woken=Bears.wakeSleepingAlliesInClap(bigB,mkVec(100,0,128),240,{bigB,sleepB,awakeB})
   assert(woken==1 and not sleepB:HasModifier("modifier_wc_bear_hibernation"),"Clap must wake sleeping allied bear")
   assert(sleepB._hp==500,"Sleeping small bear (start 100 + 40*10) must restore strictly to sleep cap 500, got "..tostring(sleepB._hp))
   assert(awakeB._hp==300,"Clap must NEVER heal awake allied bear")

   -- (11i) Forest: Telegraphed windup + Linear non-homing pinecone miss + cancel on death + Hoodwink temp tree & Bushwhack
   allUnits={} fxRecs={} dmgLog={}
   local pUnit=mkU("pinecone",3,0,0)
   local pHero=mkU("hero",2,400,0,{isHero=true,hp=1000,maxHp=1000})
   allUnits={pUnit,pHero}
   assert(Forest.castPineconeBounce(pUnit,pHero,true))
   local sawTele=false
   for _,rec in pairs(fxRecs) do if rec.path==Forest.cfg.assets.particles.telegraph then sawTele=true end end
   assert(sawTele,"Pinecone windup must show telegraph VFX")
   pHero._pos=mkVec(400,350,128) -- dodge sideways before/after launch!
   adv((Forest.cfg.pinecone.windup or 0.55)+2.0,0.03)
   local sawProj=false
   for _,rec in pairs(fxRecs) do if rec.path==Forest.cfg.assets.particles.pineconeProj then sawProj=true end end
   assert(sawProj,"Pinecone must launch linear projectile after windup")
   assert(#dmgLog==0,"Non-homing linear pinecone must MISS when hero dodges sideways")
   -- Telegraph cancel on death during windup: no projectile launched and telegraph destroyed
   fxRecs={}
   local pDead=mkU("pinecone",3,0,0)
   assert(Forest.castPineconeBounce(pDead,pHero,true))
   pDead._alive=false
   adv(0.15,0.05)
   for _,rec in pairs(fxRecs) do
    if rec.path==Forest.cfg.assets.particles.telegraph then
     assert(rec.destroyed,"Pinecone telegraph must be destroyed on caster death during windup")
    end
   end
   adv((Forest.cfg.pinecone.windup or 0.55)+0.5,0.05)
   local sawDeadProj=false
   for _,rec in pairs(fxRecs) do if rec.path==Forest.cfg.assets.particles.pineconeProj then sawDeadProj=true end end
   assert(not sawDeadProj,"Dead pinecone during windup must never launch a projectile")
   local hoodU=mkU("hoodwink",3,0,0,{captain=true})
   assert(Forest.castBushwhack(hoodU,pHero)==false,"Bushwhack must fail with no real tree near hero")
   local _,_,tRec=Forest.castHealingAcorn(hoodU,pHero._pos)
   assert(tRec and Forest.findRealTreeNearHero(pHero,275)~=nil,"Acorn Shot point-cast must spawn a real temporary tree")
   assert(Forest.castBushwhack(hoodU,pHero)==true,"Bushwhack must trigger near a real tree")
   Forest.clearAll()
  end)
  ArenaCfg.ACTIVE_PROFILE=savedProf
  package.loaded["winter.roster"]=origRoster
  package.loaded["winter.wardrobe"]=origWardrobe
  for k,v in pairs(origG) do rawset(_G,k,v) end
  if not okB then error(errB) end
 end

 -- 12. Black-box Manager + AIDirector density test in Act II (liveCap=100) and Act III (liveCap=120)
 do
  local AIDirector=require("winter.ai.director")
  local function runActDensityTest(actNum,expectedCap)
   local simTime=100.0
   local queuedLog={}
   local mockArena={center={x=0,y=0,z=0},foes={},pending={},units={},rejectNext=0}
   function mockArena.clear()
    mockArena.foes={} mockArena.pending={} mockArena.units={}
   end
   function mockArena.queue(trial,n,index,team,t,captain,meta)
    local actual=math.max(0,n-mockArena.rejectNext)
    mockArena.rejectNext=0
    local gid=meta and meta.groupId or nil
    queuedLog[#queuedLog+1]={count=actual,requested=n,waveIndex=index,groupId=gid,t=t}
    for i=1,actual do
     mockArena.pending[#mockArena.pending+1]={kind=captain or (trial.pool and trial.pool[1]) or "troll_melee",at=t+2}
    end
    return actual
   end
   function mockArena.update(team,t)
    for i=#mockArena.pending,1,-1 do
     if t>=mockArena.pending[i].at then
      local q=table.remove(mockArena.pending,i)
      mockArena.foes[#mockArena.foes+1]={wc=q.kind,winterFoe=true,alive=true,IsAlive=function(s) return s.alive end,IsNull=function() return false end}
     end
    end
   end
   local runState={act=actNum,phase="fight",round=1}
   local mgr=Manager.new({arena=mockArena,run=Run,runState=runState,team={},timeFn=function() return simTime end,traceEnabled=false})
   local aiDir=mgr:useAIDirector(true)
   aiDir.cfg.decisionCadence=0
   local def=Trolls.buildDefinition()
   assert(def.useActDensity==true,"Normal encounter definitions must enable useActDensity=true")
   local st=mgr:start(def,2,simTime)
   assert(st.liveCap==expectedCap,"Act "..actNum.." liveCap must be "..expectedCap..", got "..tostring(st.liveCap))
   -- Simulate partial arena placement on wave 0 check via direct queueGroup test
   local beforePrimary=mgr:getWorldSnapshot(true).primarySpawned
   mockArena.rejectNext=2
   local placed=mgr:queueGroup({groupId="partial_test",waveIndex=99,count=5,pool=def.pool,category="ordinary"})
   local snapAfterPartial=mgr:getWorldSnapshot(true)
   assert(placed==3 and snapAfterPartial.primarySpawned==beforePrimary+3,
    "primarySpawned must match actualQueued (3), not requested (5)")
   assert((snapAfterPartial.spawnRejections.arena_queue_unplaced or 0)>=2,
    "Unplaced arena queue entries must be recorded in spawnRejections")
   -- Flush opening wave and drive AIDirector across multiple RISE waves
   simTime=simTime+3
   mgr:update(simTime)
   local peakLoad=0
   local dirWaveNums={}
   local dirGroupIds={}
   for step=1,5 do
    aiDir:forcePacingState(AIDirector.STATES.RISE,simTime)
    simTime=simTime+11
    mgr:update(simTime)
    simTime=simTime+3
    mgr:update(simTime)
    local snap=mgr:getWorldSnapshot(true)
    local load=snap.enemyCount+snap.pendingCount
    if load>peakLoad then peakLoad=load end
    assert(load<=expectedCap,"Act "..actNum.." live+pending ("..load..") must NEVER exceed cap "..expectedCap)
    -- Kill a few foes between later steps to verify unique sequential waves fill up to cap again
    for k=1,math.min(12,#mockArena.foes) do
     mockArena.foes[#mockArena.foes]=nil
    end
   end
   for _,q in ipairs(queuedLog) do
    if q.groupId and q.groupId:match("^dir_") then
     assert(not dirGroupIds[q.groupId],"Duplicate Director groupId: "..tostring(q.groupId))
     dirGroupIds[q.groupId]=true
     dirWaveNums[#dirWaveNums+1]=q.waveIndex
    end
   end
   assert(peakLoad>64,"Act "..actNum.." Manager+AIDirector must exceed legacy 64 cap (peak="..peakLoad..")")
   assert(#dirWaveNums>=2,"Act "..actNum.." must trigger at least 2 distinct Director waves, got "..#dirWaveNums)
   for i=2,#dirWaveNums do
    assert(dirWaveNums[i]>dirWaveNums[i-1],"Director waveIndex must strictly increment: "..tostring(dirWaveNums[i-1]).." -> "..tostring(dirWaveNums[i]))
   end
   mgr:abort("test_done")
  end
  runActDensityTest(2,100)
  runActDensityTest(3,120)
  -- Verify Run.trials wolf & ghost also carry useActDensity=true
  assert(Run.trials[1].useActDensity==true and Run.trials[2].useActDensity==true,"Run.trials wolf & ghost must set useActDensity=true")
 end

 -- 13. Walrus (R8 07_walrus.md): 2 types only, small Chen-tameable, large untameable, onStart/startJump/cleanup
 do
  local Walrus=require("winter.encounters.walrus")
  local X=require("winter.pack_common")
  assert(Walrus.isTameable("walrus_small")==true and Walrus.isTameable("walrus_large")==false,"Walrus tameability contract mismatch")
  local smallU={winterFoe=true,IsRealHero=function() return false end,IsAncient=function() return false end}
  local largeU={winterFoe=true,IsRealHero=function() return false end,IsAncient=function() return false end}
  Walrus.setupUnit(smallU,"walrus_small")
  Walrus.setupUnit(largeU,"walrus_large")
  assert(X.ordinary(smallU)==true,"walrus_small must remain Chen-tameable via X.ordinary")
  assert(X.ordinary(largeU)==false,"walrus_large must be rejected by X.ordinary (wcUntameable)")
  local lp=Walrus.pickNextLanding({x=0,y=0,z=0},{x=0,y=0,z=0},1)
  assert(lp and math.abs(lp.x)<=1920 and math.abs(lp.y)<=1920,"Walrus landing must stay inside court")
  local queuedSmall=0
  local spawnedLarge=0
  local mockArena={
   center={x=0,y=0,z=0},foes={},pending={},
   queue=function(trial,count)
    assert(trial and trial.pool and #trial.pool>0 and trial.pool[1]=="walrus_small","Walrus queueGroup must pass non-empty walrus_small pool")
    queuedSmall=queuedSmall+(count or 0)
   end,
   spawn=function(kind)
    spawnedLarge=spawnedLarge+1
    return {winterFoe=true,wcKind=kind,IsRealHero=function() return false end,IsAncient=function() return false end}
   end,
  }
  local wMgr=Manager.new({arena=mockArena,timeFn=function() return 10 end,traceEnabled=false})
  local wDef=Walrus.buildDefinition()
  wDef.onStart(wMgr,{liveCap=80})
  assert(queuedSmall==Walrus.cfg.encounter.initialSmallCount,"Walrus onStart must queue initial walrus_small wave")
  assert(spawnedLarge==Walrus.cfg.large.initialCount,"Walrus onStart must spawn initial walrus_large jumpers")
  Walrus.cleanup("test_init")
  local started=Walrus.startJump(largeU,{x=0,y=0,z=0},1)
  assert(started==true and Walrus.runtime.jumps[largeU]~=nil,"Walrus startJump must register active jump")
  Walrus.cancelJump(largeU,"unit_dead")
  assert(Walrus.runtime.jumps[largeU]==nil,"Walrus cancelJump on death must clear active jump")
  Walrus.cleanup("test_done")
 end

 print("[WC] all 9 normal encounters self-test passed")
end
