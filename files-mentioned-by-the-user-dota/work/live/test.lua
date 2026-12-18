package.path="game/dota_addons/greevil_raid/scripts/vscripts/?.lua;"..package.path
local Run=require("raid.run")
local catalog=require("raid.catalog")
local heroes={}
for hero,list in pairs(catalog) do
    if hero~="common" then
        assert(#list==4)
        heroes[#heroes+1]=hero
    end
end
assert(#heroes==9)
local function draft(run)
    for id,p in pairs(run.players) do
        if p.lives>0 then
            local seen={}
            assert(#p.options==3)
            for i,option in ipairs(p.options) do
                assert(not seen[option.key] and not p.owned[option.key])
                if i<=2 then assert(option.key:sub(1,#p.hero)==p.hero) end
                seen[option.key]=true
            end
            assert(not run:pick(id,"bad"))
            local key=p.options[math.random(3)].key
            assert(run:pick(id,key) and p.owned[key])
            assert(not run:pick(id,key))
        else assert(not p.options) end
    end
end
math.randomseed(124)
for trial=1,900 do
    local run=Run.new()
    assert(not run:start())
    assert(not run:join(0,"common"))
    for i=0,3 do assert(run:join(i,heroes[(trial+i)%9+1])) end
    assert(not run:join(4,"lion"))
    assert(run:start())
    draft(run)
    assert(run.phase=="creek" and not run:clear("ogre"))
    for n=1,3 do
        assert(run:death(0) and not run:death(0))
        assert(run:respawn(0)==(n<3))
    end
    assert(run.players[1].lives==3 and run:clear("creek"))
    assert(not run:death(1) and run:leaveShop())
    assert(run:death(2) and run:clear("ogre"))
    assert(run.players[2].alive and run.phase=="reward")
    draft(run)
    assert(run.phase=="won")
end
local solo=Run.new()
assert(solo:join(0,"lion") and solo:start())
draft(solo)
for i=1,3 do
    assert(solo:death(0))
    solo:respawn(0)
end
assert(solo.phase=="lost" and not solo:clear("creek"))
print("900 party runs + solo defeat OK")
