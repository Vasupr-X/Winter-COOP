local T=require("raid.targets")
local Creek={}
Creek.__index=Creek

function Creek:spawn(kind,rank,hp)
    self.serial=self.serial+1
    self.units[self.serial]={kind=kind,rank=rank,hp=hp}
    return self.serial
end

function Creek:wave()
    self.waves=self.waves+1
    for i=1,self.run.count do
        for j=1,5 do self:spawn("melee","ordinary",100) end
        for j=1,2 do self:spawn("blue","ordinary",100) end
        self:spawn("trickster","ordinary",100)
    end
    self.nextWave=self.nextWave+4+self.run.random(3)
end

function Creek.new(run)
    assert(run.phase=="creek")
    local c=setmetatable({run=run,time=0,nextWave=0,serial=0,waves=0,units={}},Creek)
    -- Temporary objective for testing, independent of the final room design.
    c.captain=c:spawn("large","captain",600*run.count)
    c:wave()
    return c
end

function Creek:tick(dt)
    if self.run.phase~="creek" then self.units={} return false end
    assert(dt>0 and dt<=10)
    self.time=self.time+dt
    while self.time>=self.nextWave do self:wave() end
    return true
end

function Creek:sticky(id)
    local u=self.units[id]
    if self.run.phase~="creek" or not u then return false end
    return T.heroTarget(u.rank,"sticky_bomb")
end

function Creek:damage(id,target,amount,source,nativeCredited)
    local p,u=self.run.players[id],self.units[target]
    if self.run.phase~="creek" or not p or not p.alive or not u
        or type(amount)~="number" or not (amount>0 and amount<math.huge) then return false end
    if source=="cone" and not p.owned.lion_2 then return false end
    if source=="finger" and (p.hero~="lion" or p.owned.lion_2) then return false end
    u.hp=math.max(0,u.hp-amount)
    if u.hp==0 then
        self.units[target]=nil
        if source=="finger" or source=="cone" then T.credit(p,u,nativeCredited) end
        if target==self.captain then
            self.units={}
            assert(self.run:clear("creek"))
            for _,member in pairs(self.run.players) do
                if member.lives>0 then member.gold100=member.gold100+100000 end
            end
        end
    end
    return true
end
return Creek
