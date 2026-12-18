local shop={items=require("raid.items")}
-- Source: https://battlepass.ru/dota2/temnyy-karnaval/balagan-bezumiya/primochki
shop.curses={
    move={move=-4}, attack={attack=-5}, spell={spell_pct=-1},
    speed={attack_speed=-5}, health={health=-30}, mana={mana=-30},
    markup={price_pct=1}, strength={str=-3}, agility={agi=-3},
    intelligence={int=-3}, attributes={str=-2,agi=-2,int=-2}
}

-- Only pass currently active penalties. Recalculate after inventory changes.
function shop.effects(active)
    local total={}
    for _,key in ipairs(active) do
        for stat,value in pairs(assert(shop.curses[key],"unknown penalty")) do
            total[stat]=(total[stat] or 0)+value
        end
    end
    return total
end

-- Returns exact hundredths of gold. The caller determines checkout rounding.
function shop.quote(key,active,player)
    local item=shop.items[key]
    if not item or not item.price then return nil end
    local base=item.price
    if key=="chainmail" and player and player.owned.common_5 then base=150 end
    return base*(100+(shop.effects(active).price_pct or 0))
end

function shop.breakdown(key)
    local item=shop.items[key]
    if not item or not item.price or #item.parts==0 then return nil end
    local subtotal=0
    for _,part in ipairs(item.parts) do
        local price=shop.items[part].price
        if not price then return nil end
        subtotal=subtotal+price
    end
    return subtotal,item.price-subtotal
end
local offers={chainmail=true,["boots-of-speed"]=true,["blades-of-attack"]=true}
function shop.buy(run,id,key)
    local p=run.players[id]
    if run.phase~="shop" or not p or not p.alive or not offers[key]
        or #p.inventory>=6 then return false end
    local cost=shop.quote(key,p.curses,p)
    if not cost or p.gold100<cost then return false end
    p.gold100=p.gold100-cost
    p.inventory[#p.inventory+1]=key
    return true,cost
end
return shop
