package.path="game/dota_addons/greevil_raid/scripts/vscripts/?.lua;"..package.path
local Run=require("raid.run")
local Ogre=require("raid.ogre")
local function setup(n)
    local run=Run.new()
    for i=1,n do assert(run:join(i,"lion")) end
    assert(run:start())
    for i=1,n do assert(run:pick(i,run.players[i].options[1].key)) end
    assert(run:clear("creek") and run:leaveShop())
    local zero={x=0,y=0}
    return Ogre.new(run,zero,{{x=1200,y=0},{x=-1200,y=0},{x=0,y=1200},{x=0,y=-1200}})
end
local function advance(fight,positions,steps)
    local hits={}
    for i=1,steps do
        for _,e in ipairs(fight:tick(0.05,positions)) do
            hits[e.player]=(hits[e.player] or 0)+e.damage
            if e.damage==140 then assert(e.stun==1) end
        end
    end
    return hits
end
local f=setup(4)
local pos={{x=0,y=0},{x=900,y=0},{x=0,y=900},{x=-900,y=0}}
advance(f,pos,65)
assert(f.windup)
local hits=advance(f,pos,23)
assert(hits[1]==140 and not hits[2] and #f.rocks==4)
pos[2].x=500
assert(f.rocks[2].x==900)
hits=advance(f,pos,30)
assert(hits[1]==90 and not hits[2] and hits[3]==90 and hits[4]==90)
assert(f:damage(0,1000))
advance(f,pos,90)
assert(f.mages[4] and f.hp==11000)
assert(f:damage(1,240) and not f:damage(1,1))
advance(f,pos,100)
assert(f.hp>11000 and f.mages[2].hp==240)
local before=f.hp
advance(f,pos,20)
assert(math.abs(f.hp-before-105)<0.001)
advance(f,pos,400)
assert(f.hp==f.maxHp and f.run.phase=="ogre")
assert(f:damage(0,f.hp) and not f:damage(0,1))
assert(not next(f.mages) and #f.rocks==0 and f.run.phase=="reward")
for i=1,4 do assert(f.run:pick(i,f.run.players[i].options[1].key)) end
assert(f.run.phase=="won")
local solo=setup(1)
advance(solo,pos,88)
assert(#solo.rocks==4)
for i=1,3 do
    assert(solo.run:death(1))
    solo.run:respawn(1)
end
assert(#solo:tick(0.05,pos)==0 and solo.run.phase=="lost" and #solo.rocks==0)
print("Ogre tests passed")
local Simulation=require("raid.simulation")
local team=setup(4)
local group={}
for i=1,4 do group[i]={x=0,y=0} end
local combat=Simulation.new(team,group,100)
for i=1,600 do combat:step() end
assert(team.run.phase=="lost" and not next(team.mages))
for i=1,4 do assert(team.run.players[i].lives==0) end
local survivor=Simulation.new(setup(1),group,1000)
for i=1,88 do survivor:step() end
survivor:step({{x=1,y=0}})
assert(survivor.heroes[1].x==0)
for i=1,30 do survivor:step({{x=1,y=0}}) end
assert(survivor.heroes[1].x>0)
print("Damage, stun, respawns and party wipe OK")
