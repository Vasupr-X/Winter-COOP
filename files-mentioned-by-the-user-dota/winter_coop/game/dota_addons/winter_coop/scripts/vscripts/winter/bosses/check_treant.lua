-- Isolated pure-Lua self-test for Boss 2.4.2 (Treant Protector — Босс леса).
-- Verifies forest layout, atomic ordinary-tree->Ent spawn (no DoT duplicates),
-- ambush targeting by lowest ABSOLUTE current HP + stealth tree-chain reachability,
-- 3 segmented-HP enchanted trees + additive non-depleting Living Armor (no instant replacement),
-- Nature's Grasp vine segment geometry, and EncounterManager boss lifecycle / cleanup.
return function()
 local Treant=require("winter.bosses.treant")
 local C=require("winter.bosses.treant_cfg")
 local Manager=require("winter.encounters.manager")

 local function makeMockUnit(id,hp,maxHp,pos)
  local mods={}
  return {
   id=id,alive=true,hp=hp,maxHp=maxHp or hp,pos=pos or {x=0,y=0,z=0},mods=mods,
   IsAlive=function(self) return self.alive end,
   GetHealth=function(self) return self.hp end,
   GetMaxHealth=function(self) return self.maxHp end,
   GetHealthPercent=function(self) return self.maxHp>0 and (self.hp/self.maxHp)*100 or 0 end,
   SetHealth=function(self,v) self.hp=v end,
   GetAbsOrigin=function(self) return self.pos end,
   AddNewModifier=function(self,c,a,name)
    local m={stacks=0,SetStackCount=function(ms,n) ms.stacks=n end,GetStackCount=function(ms) return ms.stacks end}
    self.mods[name]=m
    return m
   end,
   FindModifierByName=function(self,name) return self.mods[name] end,
   RemoveModifierByName=function(self,name) self.mods[name]=nil end,
   HasModifier=function(self,name) return self.mods[name]~=nil end,
  }
 end

 -- 1. Verify forest layout generation (center & hero clearance, spacing)
 local layout=Treant.generateForestLayout({x=0,y=0,z=0},{{x=540,y=0,z=0}},C.forest)
 assert(#layout>=12,"Forest layout must generate a meaningful grove of trees")
 for _,p in ipairs(layout) do
  local dc=math.sqrt(p.x*p.x+p.y*p.y)
  assert(dc>=C.forest.centerClearRadius,"Tree must keep center arena clear")
  local dh=math.sqrt((p.x-540)^2+p.y^2)
  assert(dh>=C.forest.heroClearRadius,"Tree must not spawn on top of hero")
 end

 -- 2. Verify Ambush target priority: lowest ABSOLUTE current HP (1300/1300 beats 1400/2800!)
 local trees={
  {id="t1",alive=true,enchanted=false,pos={x=0,y=0,z=0}},
  {id="t2",alive=true,enchanted=false,pos={x=450,y=0,z=0}},
  {id="t3",alive=true,enchanted=false,pos={x=900,y=0,z=0}},
  {id="t4",alive=true,enchanted=false,pos={x=-450,y=0,z=0}},
 }
 local heroLowAbs={playerId=1,alive=true,hp=1300,maxHp=1300,pos={x=1050,y=0,z=0}} -- 100% HP, 1300 abs
 local heroLowPct={playerId=2,alive=true,hp=1400,maxHp=2800,pos={x=-550,y=0,z=0}} -- 50% HP, 1400 abs
 local picked=Treant.selectAmbushTarget({x=50,y=0,z=0},{heroLowPct,heroLowAbs},trees,C.ambush)
 assert(picked and picked.hero==heroLowAbs,"1300/1300 must beat 1400/2800 (absolute current HP priority)")

 -- Cutting the bridge tree t2 breaks stealth route to heroLowAbs -> must switch to heroLowPct!
 trees[2].alive=false
 local fallback=Treant.selectAmbushTarget({x=50,y=0,z=0},{heroLowPct,heroLowAbs},trees,C.ambush)
 assert(fallback and fallback.hero==heroLowPct,"Must fall back to next lowest-absolute-HP stealth-reachable hero")

 -- Cutting t4 as well leaves no stealth-reachable hero -> must cancel ambush attempt (nil)
 trees[4].alive=false
 local cancelled=Treant.selectAmbushTarget({x=50,y=0,z=0},{heroLowPct,heroLowAbs},trees,C.ambush)
 assert(cancelled==nil,"Must cancel ambush when no hero is stealth-reachable")

 -- 3. Verify atomic ordinary-tree destruction -> 1 Ent, idempotent, DoT rate-limited
 local clock=10
 local M=Manager.new({timeFn=function() return clock end,traceEnabled=false})
 local spawnedEnts=0
 local tRec1={id="ot1",alive=true,enchanted=false,entSpawned=false,pos={x=300,y=0,z=0}}
 local tRec2={id="ot2",alive=true,enchanted=false,entSpawned=false,pos={x=320,y=20,z=0}}
 local ctx={
  manager=M,
  boss=makeMockUnit("treant_protector",10000,10000,{x=0,y=0,z=0}),
  forestTrees={tRec1,tRec2},
  treeById={ot1=tRec1,ot2=tRec2},
  enchantedTrees={},
  abilityBreakGate={},
  mockEntSpawner=function(kind,pos)
   spawnedEnts=spawnedEnts+1
   return makeMockUnit("ent_"..spawnedEnts,400,400,pos)
  end,
 }
 local ok1=Treant.destroyOrdinaryTree(ctx,"ot1","tree_cut",nil)
 local ok2=Treant.destroyOrdinaryTree(ctx,"ot1","tree_cut",nil)
 assert(ok1==true and ok2==false,"Ordinary tree destruction must be atomic and idempotent")
 assert(spawnedEnts==1,"Destroying one ordinary tree must spawn exactly one Ent")

 -- Ability-damage incidental tree break: succeeds once on roll=0.1, then throttled for rapid DoT tick
 local brokeA=Treant.tryAbilityTreeBreak(ctx,{x=310,y=10,z=0},"hero_1","pudge_rot",60,clock,function() return 0.1 end)
 assert(brokeA==true and spawnedEnts==2,"Damaging ability near ordinary tree should break 1 tree and spawn 1 Ent")
 local tRec3={id="ot3",alive=true,enchanted=false,entSpawned=false,pos={x=315,y=15,z=0}}
 ctx.forestTrees[#ctx.forestTrees+1]=tRec3
 ctx.treeById.ot3=tRec3
 local brokeDot=Treant.tryAbilityTreeBreak(ctx,{x=310,y=10,z=0},"hero_1","pudge_rot",60,clock+0.2,function() return 0.0 end)
 assert(brokeDot==false and spawnedEnts==2,"Rapid DoT tick must be throttled by abilityBreakCooldown")

 -- 4. Verify 3 Enchanted Trees + Segmented HP + Additive Non-Depleting Living Armor
 local grove={}
 for i=1,6 do
  grove[i]={id="g"..i,alive=true,enchanted=false,pos={x=math.cos(i)*700,y=math.sin(i)*700,z=0}}
 end
 local chosen3=Treant.selectEnchantedTrees(grove,3,C.enchanted)
 assert(#chosen3==3,"Must pick exactly 3 ordinary trees for Enchanted phase")

 -- Register 3 enchanted objects with segmented HP and verify additive non-depleting Living Armor
 for i=1,3 do
  local oid="enc_tree_"..i
  local unit=makeMockUnit(oid,C.enchanted.hitSegments,C.enchanted.hitSegments,chosen3[i].pos)
  local et={id=oid,entity=unit,pos=chosen3[i].pos,alive=true}
  ctx.enchantedTrees[oid]=et
  M:registerObject({
   id=oid,kind="enchanted_tree",tag="tree",entity=unit,pos=et.pos,
   segments=C.enchanted.hitSegments,maxSegments=C.enchanted.hitSegments,
   onDestroy=function()
    et.alive=false
    Treant.syncLivingArmor(ctx)
   end,
  })
 end
 local b3=Treant.syncLivingArmor(ctx)
 assert(b3==3*C.enchanted.blockPerTree,"3 enchanted trees must grant 3x constant Living Armor block")
 assert(Treant.computeLivingArmorBlock(3,C.enchanted)==b3,"Living Armor block must not deplete across repeated queries")

 -- Hit first enchanted tree (hitSegments-1) times -> still alive, block still 3x
 for h=1,C.enchanted.hitSegments-1 do
  assert(Treant.onEnchantedTreeHit(ctx,"enc_tree_1","hero_1")==false,"Tree must survive before final segment hit")
 end
 assert(ctx.livingArmorBlock==3*C.enchanted.blockPerTree,"Damaging tree partially must keep its armor share until destroyed")
 -- Final segment hit destroys first enchanted tree -> block drops to 2x immediately (no replacement!)
 assert(Treant.onEnchantedTreeHit(ctx,"enc_tree_1","hero_1")==true,"Final segment hit must destroy enchanted tree")
 assert(ctx.livingArmorBlock==2*C.enchanted.blockPerTree,"Destroying 1 enchanted tree must remove its 1/3 block share")
 assert(Treant.countActiveEnchantedTrees(ctx)==2,"No instant replacement tree may be created")

 -- Destroy remaining 2 enchanted trees -> block reaches 0 and modifier is removed
 M:destroyObject("enc_tree_2","destroyed","hero_1")
 assert(ctx.livingArmorBlock==1*C.enchanted.blockPerTree)
 M:destroyObject("enc_tree_3","destroyed","hero_1")
 assert(ctx.livingArmorBlock==0 and not ctx.boss:HasModifier("modifier_wc_treant_living_armor"),"Destroying all 3 trees must remove Living Armor completely")

 -- 5. Verify Nature's Grasp 2D vine segment distance math
 local a,b={x=0,y=0,z=0},{x=600,y=0,z=0}
 assert(Treant.pointToSegmentDist2D({x=300,y=50,z=0},a,b)<=C.enchanted.vineWidth*0.5,"Point inside vine corridor must hit")
 assert(Treant.pointToSegmentDist2D({x=300,y=180,z=0},a,b)>C.enchanted.vineWidth*0.5,"Point outside vine width must miss")
 assert(Treant.pointToSegmentDist2D({x=800,y=0,z=0},a,b)>C.enchanted.vineWidth*0.5,"Point beyond vine end must miss")

 -- 6. Verify EncounterManager boss definition & death completion lifecycle
 local def=Treant.buildDefinition()
 assert(def.id=="treant" and def.kind=="boss")
 local bossEnt=makeMockUnit("treant_protector",5000,5000,{x=0,y=500,z=0})
 M:registerBoss({id=C.boss.id,kind=C.boss.kind,entity=bossEnt})
 assert(M.bosses:aliveCount()==1 and not M.bosses:allDead())
 bossEnt.alive=false
 clock=clock+1
 M.bosses:tick(M:getWorldSnapshot(true),M.director,M:_buildContext(),clock)
 assert(M.bosses:aliveCount()==0 and M.bosses:allDead(),"Treant death must complete boss fight")
 assert(M.events:count("boss_died")==1)

 -- 7. Verify isValid rejects Lua-table entity handles whose IsNull()==true (Dota 2 handles are tables)
 local nullTableTree={
  _null=true,
  IsNull=function(self) return self._null end,
  IsStanding=function() return true end,
  IsAlive=function() return true end,
 }
 local liveTableTree={
  _null=false,
  IsNull=function(self) return self._null end,
  IsStanding=function() return true end,
  IsAlive=function() return true end,
 }
 local nullCheckCtx={
  forestTrees={
   {id="nt1",alive=true,enchanted=false,entSpawned=false,entity=nullTableTree,pos={x=700,y=0,z=0}},
   {id="lt1",alive=true,enchanted=false,entSpawned=false,entity=liveTableTree,pos={x=700,y=300,z=0}},
  },
  enchantedTrees={},
 }
 local liveOnly=Treant.getAllLiveTrees(nullCheckCtx)
 assert(#liveOnly==1 and liveOnly[1].id=="lt1","getAllLiveTrees must reject Lua table entity with IsNull()==true")
 local encChoice=Treant.selectEnchantedTrees(nullCheckCtx.forestTrees,3,C.enchanted)
 assert(#encChoice==1 and encChoice[1].id=="lt1","selectEnchantedTrees must reject Lua table entity with IsNull()==true")

 -- 8. Verify inner_5280 labyrinth bounds, clearing, cardinal/diagonal corridors & stealth connectivity
 local ArenaCfg=require("winter.arena_cfg")
 local savedProf=ArenaCfg.ACTIVE_PROFILE
 local okInner,errInner=pcall(function()
  ArenaCfg.ACTIVE_PROFILE="inner_5280"
  local b=Treant.getArenaBounds(C.forest)
  assert(b.profileId=="inner_5280","Expected inner_5280 profileId, got "..tostring(b.profileId))
  assert(b.maxCoord==2240 and b.clearingRadius==500 and b.cardinalHalf==210,"inner_5280 bounds mismatch")
  local inner=Treant.generateForestLayout({x=0,y=0,z=0},{{x=180,y=0,z=0}},C.forest)
  assert(#inner>=150 and #inner<=220,"inner_5280 must generate 150..220 trees, got "..tostring(#inner))
  local diagMin=130-0.5
  for _,p in ipairs(inner) do
   assert(math.sqrt(p.x*p.x+p.y*p.y)>=500,"inner_5280 tree inside 500u central glade")
   assert(math.abs(p.x)>=210 and math.abs(p.y)>=210,"inner_5280 tree blocked cardinal corridor")
   assert(math.abs(math.abs(p.x)-math.abs(p.y))/math.sqrt(2)>=diagMin,"inner_5280 tree blocked diagonal corridor")
   assert(math.abs(p.x)<=2240 and math.abs(p.y)<=2240,"inner_5280 tree escaped maxCoord=2240")
  end
 end)
 ArenaCfg.ACTIVE_PROFILE=savedProf
 assert(okInner,errInner)

 print("[WC] treant boss self-test passed")
end
