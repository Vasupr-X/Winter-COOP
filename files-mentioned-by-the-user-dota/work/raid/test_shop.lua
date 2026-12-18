package.path="game/dota_addons/greevil_raid/scripts/vscripts/?.lua;"..package.path
local s=require("raid.shop")
local count,priced,recipes,penalties=0,0,0,0
for _ in pairs(s.curses) do penalties=penalties+1 end
assert(penalties==11)
for key,item in pairs(s.items) do
    count=count+1
    if item.price then
        priced=priced+1
        for n=0,6 do
            local list={}
            for i=1,n do list[i]="markup" end
            assert(s.quote(key,list)==item.price*(100+n))
        end
    else assert(s.quote(key,{})==nil) end
    if #item.parts>0 then
        local sum,delta=s.breakdown(key)
        assert(sum and delta>=0 and sum+delta==item.price,key)
        recipes=recipes+1
    end
end
assert(count==185 and priced==181 and recipes==116)
assert(s.quote("chainmail",{"markup"},{owned={common_5=true}})==15150)
assert(s.quote("chainmail",{"markup"},{owned={}})==50500)
local t=s.effects({"strength","attributes","health","health"})
assert(t.str==-5 and t.agi==-2 and t.int==-2 and t.health==-60)
print(count,priced,recipes,penalties)
