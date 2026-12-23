-- Isolated pure-Lua self-test for the Universal Test Tools Registry (winter/test_tools.lua).
-- Verifies server permission gate (blocked in game mode), dynamic provider/action/unit registration,
-- target requirement enforcement, live state reflection, and unified action execution.
return function()
 local TT=require("winter.test_tools")
 local Mode=require("winter.mode_cfg")
 local Manager=require("winter.encounters.manager")

 local prevMode=Mode.current
 local ok,err=pcall(function()
  local M=Manager.new({timeFn=function() return 10 end,traceEnabled=false})
  local mockHero={
   id=101,alive=true,hp=1000,maxHp=1000,mana=400,maxMana=400,mods={},
   IsAlive=function(self) return self.alive end,
   GetHealth=function(self) return self.hp end,
   GetMaxHealth=function(self) return self.maxHp end,
   SetHealth=function(self,v) self.hp=v end,
   GetMana=function(self) return self.mana end,
   GetMaxMana=function(self) return self.maxMana end,
   SetMana=function(self,v) self.mana=v end,
   AddNewModifier=function(self,c,a,name) self.mods[name]=true end,
   RemoveModifierByName=function(self,name) self.mods[name]=nil end,
   HasModifier=function(self,name) return self.mods[name]==true end,
  }
  local tools=TT.new({
   team={[0]=mockHero},
   runState={lives={[0]=3},phase="rest"},
   run={hearts=function(s,id) return s.lives[id] or 0 end},
   encounters=M,
   arena={foes={},units={},center={x=0,y=0,z=0}},
  })

  -- 1. Game mode MUST block all test actions on server
  Mode.current="game"
  local allowedGame=tools:isAllowed(0)
  assert(allowedGame==false,"Test tools must be disabled in game mode")
  local okExec=tools:execute(0,"hero.half_hp",{})
  assert(okExec==false and tools.lastError~=nil,"Execution in game mode must fail and record error")

  -- 2. Test mode allows execution and reflects real game state
  Mode.current="test"
  assert(tools:isAllowed(0)==true,"Test tools must be enabled in test mode")
  local okHalf=tools:execute(0,"hero.half_hp",{})
  assert(okHalf==true and mockHero.hp==500,"hero.half_hp must set hero HP to 50%")

  -- 3. Rules: godmode, free_spells, enemy AI toggle, reset defaults
  assert(tools:execute(0,"rule.godmode",{enabled="on"})==true and mockHero:HasModifier("modifier_wc_test_godmode"))
  assert(tools:execute(0,"rule.free_spells",{enabled="on"})==true and mockHero:HasModifier("modifier_wc_test_no_cd"))
  assert(tools:execute(0,"rule.toggle_enemy_ai",{enabled="off"})==true and tools.arena.aiPaused==true)
  assert(tools:execute(0,"rule.set_hearts",{hearts=7})==true and tools.s.lives[0]==7)
  assert(tools:execute(0,"rule.reset_defaults",{})==true and not mockHero:HasModifier("modifier_wc_test_godmode") and tools.arena.aiPaused==false)

  -- 4. Dynamic provider & unit registration + manifest export
  local fired=false
  tools:registerProvider({
   id="sample_provider",
   title="Sample Encounter",
   category="encounters",
   actions={
    {
     id="sample.ping",label="Ping",requiresTarget="none",
     run=function() fired=true return true,"pong" end,
    },
   },
  })
  local manifest=tools:buildManifest(0)
  assert(#manifest.categories==12,"Manifest must expose all 12 Dev Panel sections")
  assert(tools:execute(0,"sample.ping",{})==true and fired==true,"Registered provider action must execute")

  -- 5. Target requirement validation
  local okNoUnit=tools:execute(0,"unit.heal",{})
  assert(okNoUnit==false,"unit.heal must fail cleanly when no target unit is selected")
 end)
 Mode.current=prevMode
 assert(ok,err)
 print("[WC] test tools registry self-test passed")
end
