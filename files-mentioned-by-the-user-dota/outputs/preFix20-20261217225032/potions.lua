local X=require("winter.pack_common")
local P={items={"item_dark_carnival_health_potion","item_dark_carnival_mana_potion"}}
function P.drop(h,p,chance)
 local k=P.items[RollPercentage(chance or 65) and 1 or 2]
 local item=CreateItem(k,nil,nil)
 if not item then print("[WC] ERROR potion "..k) return end
 local q=X.safe(h,p,p+RandomVector(150))
 CreateItemOnPositionSync(p,item)
 item:LaunchLoot(false,160,.55,q)
 X.log("POTION",h,nil,k,q)
 return item
end
return P
