-- Headless combat driver. In a live game the engine owns hero health and stuns.
local Simulation={}
Simulation.__index=Simulation

function Simulation.new(fight,positions,health)
    local self=setmetatable({fight=fight,heroes={}},Simulation)
    for id,p in pairs(fight.run.players) do
        if p.alive then
            local spawn=assert(positions[id])
            self.heroes[id]={x=spawn.x,y=spawn.y,spawn=spawn,hp=health,maxHp=health,stun=0}
        end
    end
    return self
end

function Simulation:step(movement)
    local fight=self.fight
    if fight.run.phase~="ogre" then return end
    for id,h in pairs(self.heroes) do
        if h.respawn and h.respawn<=fight.time then
            if fight.run:respawn(id) then
                h.x,h.y,h.hp=h.spawn.x,h.spawn.y,h.maxHp
                h.respawn=nil
            end
        end
        local v=movement and movement[id]
        if h.hp>0 and fight.time>=h.stun and v then
            local length=math.max(1,math.sqrt(v.x*v.x+v.y*v.y))
            h.x=h.x+15*v.x/length
            h.y=h.y+15*v.y/length
        end
    end
    for _,hit in ipairs(fight:tick(0.05,self.heroes)) do
        local h=self.heroes[hit.player]
        if h.hp>0 then
            h.hp=math.max(0,h.hp-hit.damage)
            h.stun=math.max(h.stun,fight.time+hit.stun)
            if h.hp==0 then
                assert(fight.run:death(hit.player))
                if fight.run.players[hit.player].lives>0 then h.respawn=fight.time+3 end
            end
        end
    end
    if fight.run.phase=="lost" then fight:tick(0.05,{}) end
end
return Simulation
