local g="game/dota_addons/greevil_raid/scripts/vscripts/"
assert(loadfile(g.."addon_game_mode.lua"))
function class(t) return t end
function IsServer() return true end
dofile(g.."raid/perk.lua")
local m=modifier_raid_perk
local h={PassivesDisabled=function() return false end}
local t={IsNull=function() return false end,GetAbsOrigin=function() return 7 end}
function m:GetParent() return h end
local count=0
local p={owned={}}
GameRules={RaidEffects={player=p,enemies={[t]={}},burst=function(x,r,n)
 assert(x==7 and r==330 and n==180)
 count=count+1
end,report=function(n) assert(count==n) end}}
local function hit(i,target)
 m:OnAttackLanded({record=i,target=target,attacker=h})
end
hit(0,t)
assert(not m.hits)
p.owned.primal_beast_3=true
hit(0,{})
assert(not m.hits)
local roll=0
function RandomInt(a,b) assert(a==1 and b==100) roll=roll+1 return roll end
for i=1,100 do hit(i,t) hit(i,t) end
assert(m.hits==100 and m.procs==25 and count==25)
print("Passive OK: 100 distinct landed records, rolls 1..100, 25 area hits")
