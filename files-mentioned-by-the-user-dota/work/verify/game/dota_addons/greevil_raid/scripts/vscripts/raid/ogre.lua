-- All time values are seconds, positions are in world units.
local Ogre = {}
Ogre.__index = Ogre
local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)
end
local function point(a)
    return {x=a.x,y=a.y}
end

function Ogre.new(run,center,edges)
    assert(run.phase=="ogre" and #edges>=4)
    local hp=3000*run.count
    return setmetatable({
        run=run, boss=point(center), edges=edges, hp=hp, maxHp=hp,
        time=0, radius=275, windupSeconds=1.2, nextSlam=3, nextWave=10, rocks={}, mages={}, serial=0
    },Ogre)
end

function Ogre:damage(id,amount)
    if self.run.phase~="ogre" or not (amount>0) then return false end
    if id==0 then
        self.hp=math.max(0,self.hp-amount)
        if self.hp==0 then
            self.rocks,self.mages={},{}
            self.run:clear("ogre")
        end
    elseif self.mages[id] then
        local mage=self.mages[id]
        mage.hp=mage.hp-amount
        if mage.hp<=0 then self.mages[id]=nil end
    else return false end
    return true
end

-- Pass current hero positions keyed by player ID. The caller applies hit events.
function Ogre:tick(dt,positions)
    assert(dt>0 and dt<=0.1)
    local events={}
    if self.run.phase~="ogre" then
        self.rocks,self.mages={},{}
        return events
    end
    self.time=self.time+dt
    local ids={}
    for id,p in pairs(self.run.players) do
        if p.alive and positions[id] then ids[#ids+1]=id end
    end
    table.sort(ids)
    local function hit(center,radius,damage,stun)
        for _,id in ipairs(ids) do
            if distance(positions[id],center)<=radius then
                events[#events+1]={kind="hit",player=id,damage=damage,stun=stun}
            end
        end
    end
    if self.windup and self.time>=self.windup then
        self.windup=nil
        hit(self.boss,self.radius,140,1)
        for i=1,4 do
            if #ids==0 then break end
            local target=positions[ids[(i-1)%#ids+1]]
            local rock=point(target)
            rock.start=point(self.boss)
            rock.land=self.time+1.35
            self.rocks[#self.rocks+1]=rock
        end
    elseif not self.windup and #ids>0 then
        if self.time>=self.nextSlam then
            self.windup=self.time+self.windupSeconds
            self.nextSlam=self.time+6
        else
            local nearest,range=nil,math.huge
            for _,id in ipairs(ids) do
                local d=distance(self.boss,positions[id])
                if d<range then nearest,range=positions[id],d end
            end
            if range>135 then
                local fraction=math.min(range-135,165*dt)/range
                self.boss.x=self.boss.x+(nearest.x-self.boss.x)*fraction
                self.boss.y=self.boss.y+(nearest.y-self.boss.y)*fraction
            end
        end
    end
    for i=#self.rocks,1,-1 do
        local rock=self.rocks[i]
        if self.time>=rock.land then
            hit(rock,135,90,0)
            table.remove(self.rocks,i)
        end
    end
    if self.time>=self.nextWave then
        self.nextWave=self.time+18
        local count=0
        for _ in pairs(self.mages) do count=count+1 end
        for i=1,math.min(4,12-count) do
            self.serial=self.serial+1
            local mage=point(self.edges[i])
            mage.hp=240
            self.mages[self.serial]=mage
        end
    end
    for _,mage in pairs(self.mages) do
        local d=distance(mage,self.boss)
        mage.channel=d<=300
        if mage.channel then
            self.hp=math.min(self.maxHp,self.hp+35*dt)
        else
            local fraction=math.min(1,220*dt/d)
            mage.x=mage.x+(self.boss.x-mage.x)*fraction
            mage.y=mage.y+(self.boss.y-mage.y)*fraction
        end
    end
    return events
end
return Ogre
