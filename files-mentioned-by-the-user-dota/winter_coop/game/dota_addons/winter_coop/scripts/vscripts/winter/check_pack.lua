-- Pure checks; no changes to the world, heroes or inventory.
return function()
 local X=require("winter.pack_common")
 local W=require("winter.pack")
 local S=require("winter.pack_sven")
 local T=require("winter.pack_tech")
 local function number(n) return function() return n end end
 local hero={GetMaxHealth=number(2000),GetMaxMana=number(1000),GetHealth=number(2000),GetMana=number(1000)}
 local hp,mp=T.cost(hero)
 assert(hp==math.ceil(2000*X.cfg.techies.fraction) and mp==math.ceil(1000*X.cfg.techies.fraction))
 for i=2,X.cfg.techies.pulses do assert(T.radius(i,400)==300+(i-1)*200) end
 assert(S.inWave(140,0,120,150) and not S.inWave(200,0,120,150))
 assert(not S.inWave(140,X.cfg.sven.width,120,150))
 local u={winterFoe=true,IsAncient=number(false),IsRealHero=number(false)}
 assert(X.ordinary(u))
 for _,key in ipairs({"captain","elite","boss"}) do u[key]=true assert(not X.ordinary(u)) u[key]=nil end
 local swaps=0
 local function ability()
  local a={level=4,cd=3}
  function a:SetLevel(n) self.level=n end
  function a:GetLevel() return self.level end
  function a:GetCooldownTimeRemaining() return self.cd end
  function a:SetHidden(b) self.hidden=b end
  function a:EndCooldown() self.cd=0 end
  function a:StartCooldown(n) self.cd=n end
  return a
 end
 function hero:HasModifier() return self.shard end
 function hero:FindAbilityByName(k) self[k]=self[k] or ability() return self[k] end
 function hero:SwapAbilities(k,n,a,b) assert(k~=n and a~=b) swaps=swaps+1 end
 for _,kind in ipairs({"sven","techies","primal_beast"}) do
  local m={kind=kind,h=hero,on={1,1,1,1}}
  W.sync(m)
  if kind=="primal_beast" then
   assert(m.swapped[3])
   hero.shard=true W.sync(m) assert(m.swapped[3])
  end
  W.sync(m)
  m.on={0,0,0,0}
  W.sync(m)
 end
 assert(swaps==14 and hero.sven_storm_bolt.cd==3)
 require("winter.waves").check()
 print("[WC] pack self-test passed")
end
