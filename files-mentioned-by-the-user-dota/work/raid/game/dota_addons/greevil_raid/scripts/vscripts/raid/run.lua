local catalog = require("raid.catalog")
local Run = {}
Run.__index = Run

function Run.new(random)
    return setmetatable({phase="lobby", players={}, count=0, random=random or math.random}, Run)
end

function Run:join(id, hero)
    if self.phase~="lobby" or self.count>=4 or self.players[id] then return false end
    if type(id)~="number" or id<0 or id%1~=0 then return false end
    if hero=="common" or not catalog[hero] then return false end
    self.players[id]={hero=hero,lives=3,alive=true,owned={},gold100=0,inventory={},curses={},fingerStacks=0}
    self.count=self.count+1
    return true
end

function Run:offer(phase)
    self.phase=phase
    for _,p in pairs(self.players) do
        if p.lives>0 then
            local pool={}
            p.options={}
            for _,group in ipairs({p.hero,"common"}) do
                for slot,label in ipairs(catalog[group]) do
                    local key=group.."_"..slot
                    if not p.owned[key] then
                        pool[#pool+1]={key=key,label=label}
                    end
                end
                local limit=group==p.hero and 2 or 3
                while #p.options<limit and #pool>0 do
                    p.options[#p.options+1]=table.remove(pool,self.random(#pool))
                end
            end
        end
    end
end

function Run:start()
    if self.phase~="lobby" or self.count==0 then return false end
    self:offer("initial")
    return true
end

function Run:pick(id,key)
    local p=self.players[id]
    if not p or not p.options then return false end
    local found=false
    for _,option in ipairs(p.options) do
        if option.key==key then found=true end
    end
    if not found then return false end
    p.owned[key]=true
    p.options=nil
    for _,other in pairs(self.players) do
        if other.options then return true end
    end
    self.phase=self.phase=="initial" and "creek" or "won"
    return true
end

function Run:death(id)
    local p=self.players[id]
    if (self.phase~="creek" and self.phase~="ogre") or not p or not p.alive then return false end
    p.lives=p.lives-1
    p.alive=false
    for _,other in pairs(self.players) do
        if other.lives>0 then return true end
    end
    self.phase="lost"
    return true
end

function Run:respawn(id)
    local p=self.players[id]
    if not p or p.alive or p.lives==0 then return false end
    p.alive=true
    return true
end

function Run:clear(room)
    if room~=self.phase or (room~="creek" and room~="ogre") then return false end
    for id in pairs(self.players) do self:respawn(id) end
    if room=="creek" then self.phase="shop" else self:offer("reward") end
    return true
end

function Run:leaveShop()
    if self.phase~="shop" then return false end
    self.phase="ogre"
    return true
end
return Run
