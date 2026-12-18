package.path="game/dota_addons/greevil_raid/scripts/vscripts/?.lua;"..package.path
local Run=require("raid.run")
local Creek=require("raid.creek")
local T=require("raid.targets")
local Shop=require("raid.shop")
local Ogre=require("raid.ogre")
local Sim=require("raid.simulation")
local function first() return 1 end
local zero={x=0,y=0}
local edges={{x=1200,y=0},{x=-1200,y=0},{x=0,y=1200},{x=0,y=-1200}}
local function play(n,cone,native)
    local r=Run.new(first)
    local pos={}
    for i=0,n-1 do
        assert(r:join(i,i==0 and "lion" or "techies"))
        pos[i]={x=0,y=0}
    end
    assert(r:start())
    for i=0,n-1 do assert(r:pick(i,r.players[i].options[cone and 2 or 1].key)) end
    local c=Creek.new(r)
    assert(c.serial==1+8*n and c:sticky(c.captain) and not c:sticky(2))
    assert(not Shop.buy(r,0,"chainmail"))
    assert(c:tick(4) and c.waves==1)
    assert(c:tick(1) and c.serial==1+16*n)
    local p=r.players[0]
    local source=cone and "cone" or "finger"
    assert(c:damage(0,2,100,source) and p.fingerStacks==0)
    local victim=c.units[c.captain]
    assert(c:damage(0,c.captain,600*n,source,native))
    assert(not T.credit(p,victim,false))
    assert(p.fingerStacks==(native and 0 or 1))
    assert(not c:tick(5) and not next(c.units) and r.phase=="shop")
    assert(p.gold100==100000 and not Shop.buy(r,0,"invalid"))
    assert(Shop.buy(r,0,"chainmail") and p.gold100==50000)
    assert(Shop.buy(r,0,"boots-of-speed") and p.gold100==0)
    assert(not Shop.buy(r,0,"blades-of-attack") and #p.inventory==2)
    assert(r:leaveShop() and not Shop.buy(r,0,"chainmail"))
    local o=Ogre.new(r,zero,edges)
    local s=Sim.new(o,pos,1200)
    for i=1,65 do s:step() end
    assert(o.windup)
    s.heroes[0].x=275
    if n>1 then s.heroes[1].x=276 end
    for i=1,23 do s:step() end
    assert(s.heroes[0].hp==1060 and #o.rocks==4)
    if n>1 then assert(s.heroes[1].hp==1200) end
    for i=1,10 do assert(o:damage(0,300*n)) end
    assert(r.phase=="reward" and #o.rocks==0)
    for i=0,n-1 do assert(r:pick(i,r.players[i].options[1].key)) end
    assert(r.phase=="won")
end
for n=1,4 do
    play(n,true,false)
    play(n,false,false)
    play(n,true,true)
end
assert(T.heroTarget("boss","finger")==nil)
assert(T.heroTarget("captain","uproar")==nil)
print("12 fixed routes, captain, shop, slam boundary and reward OK")
