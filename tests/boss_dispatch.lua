-- Offline only. Use a fresh Lua environment per run. Spies stop at the cast boundary.
local t=0
local function clock()return t end
GameRules={GetGameTime=clock}
local mt={__add=function(a,b)return b end}
Vector=function(x,y,z)return setmetatable({x=x,y=y,z=z},mt)end
local function no()return false end
local function yes()return true end
CreateUnitByName=function()return {GetUnitName=function()return "test" end,GetAbsOrigin=function()return Vector(0,0,0)end,IsNull=no,IsAlive=yes,IsHexed=no,IsStunned=no,GetHealthPercent=function()return 40 end}end
local BP=require("winter.encounters.boss_phase")
local reg=require("winter.encounters.registry")
for _,id in ipairs({"elder_titan","ancient_apparition","jakiro","enigma","razor"}) do
 t=0
 local mod=require("winter.bosses."..id)
 mod.init()
 local def=assert(reg.get("boss_"..id))
 local ai=require("winter.ai.boss_ai").new()
 local bp=BP.new(nil,{timeFn=clock})
 local mgr={timeFn=clock,bosses=bp,arena={foes={}},trackEntity=no,registerBoss=function(_,s)return bp:registerBoss(s)end,director={selectBossAttack=function(_,...)return ai:selectAttack(...)end}}
 local h=CreateUnitByName()
 local w={heroes={{entity=h,alive=true,pos=Vector(100,0,0),playerId=0}}}
 local state={}
 local calls=0
 for k,f in pairs(mod)do if type(f)=="function" and (k:match("^cast") or k=="spawnSnowmanVortex") then mod[k]=function()calls=calls+1 return true end end end
 mod.spawnGenerators=no mod.checkChasmFalls=no mod.fireChainedAttack=no
 def.onStart(mgr,state)
 for n=1,240 do
  t=n/10 w.time=t
  bp.aiPaused=n<=30
  def.onTick(mgr,state,.1,w)
  bp:tick(w,nil,{},t)
  assert(not bp:getBoss(id).activeAttack,id)
  if n<=30 then assert(calls==0) end
 end
 print(id,calls)
 assert(calls>=3 and bp:getBoss(id).diag.errors==0,id)
end
