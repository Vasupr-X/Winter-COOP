-- Single source of truth separating normal game mode and test mode.
-- Switch `current` between "test" (for playtest builds) and "game" (for normal runs).
local M={}

M.current="test"

M.profiles={
 game={
  maxGifts=2,
  defaultAllGifts=false,
  allowToggleAnytime=false,
  startLevel=1,
  startGold=nil,
  hpBonus=0,
  universalShop=false,
  autoScepter=false,
  autoShard=false,
  dummy=false,
  dummyHP=20000,
  partners=false,
  rubickLab=false,
  testCommands=false,
  freezeRest=true,
 },
 test={
  maxGifts=4,
  defaultAllGifts=true,
  allowToggleAnytime=true,
  startLevel=30,
  startGold=99999,
  hpBonus=0,
  universalShop=true,
  autoScepter=true,
  autoShard=true,
  dummy=true,
  dummyHP=20000,
  partners=true,
  rubickLab=true,
  testCommands=true,
  freezeRest=false,
 },
}

-- Deferred post-beta heroes: excluded from main hero selection, kept testable in test mode.
M.deferred={rubick=true,bane=true}

function M.isTest()
 return M.current=="test"
end

function M.cfg()
 return M.profiles[M.current] or M.profiles.game
end

function M.maxGifts()
 return M.cfg().maxGifts
end

function M.defaultFlags(limit)
 local n=limit or 4
 local c=M.cfg()
 local out={0,0,0,0}
 local count=c.defaultAllGifts and n or math.min(2,n,c.maxGifts)
 for i=1,count do out[i]=1 end
 return out
end

function M.roster()
 local kv=LoadKeyValues("scripts/npc/herolist.txt") or {}
 local active,deferred={},{}
 for full,enabled in pairs(kv) do
  if full:find("^npc_dota_hero_") then
   local short=full:sub(15)
   if tonumber(enabled)==1 then
    table.insert(active,short)
   elseif M.deferred[short] then
    table.insert(deferred,short)
   end
  end
 end
 table.sort(active)
 table.sort(deferred)
 return active,deferred
end

function M.isHeroAllowed(short,forTest)
 local kv=LoadKeyValues("scripts/npc/herolist.txt") or {}
 local full="npc_dota_hero_"..tostring(short)
 if tonumber(kv[full])==1 then return true end
 if forTest and M.isTest() and M.deferred[short] and kv[full]~=nil then return true end
 return false
end

function M.test()
 local saved=M.current
 M.current="game"
 local g=M.cfg()
 assert(not M.isTest() and g.maxGifts==2 and not g.defaultAllGifts and not g.allowToggleAnytime)
 assert(g.startLevel==1 and g.startGold==nil and not g.universalShop and not g.autoScepter and not g.autoShard)
 assert(not g.dummy and not g.partners and not g.rubickLab and not g.testCommands and g.freezeRest)
 local gf=M.defaultFlags(4)
 assert(gf[1]==1 and gf[2]==1 and gf[3]==0 and gf[4]==0)
 M.current="test"
 local t=M.cfg()
 assert(M.isTest() and t.maxGifts==4 and t.defaultAllGifts and t.allowToggleAnytime)
 assert(t.startLevel==30 and t.startGold==99999 and t.universalShop and t.autoScepter and t.autoShard)
 assert(t.dummy and t.dummyHP==20000 and t.partners and t.rubickLab and t.testCommands and not t.freezeRest)
 local tf=M.defaultFlags(4)
 assert(tf[1]==1 and tf[2]==1 and tf[3]==1 and tf[4]==1)
 local tf3=M.defaultFlags(3)
 assert(tf3[1]==1 and tf3[2]==1 and tf3[3]==1 and tf3[4]==0)
 M.current=saved
 local active,deferred=M.roster()
 assert(#active==18,"Expected 18 active heroes, got "..#active)
 assert(#deferred==2,"Expected 2 deferred heroes, got "..#deferred)
 for _,name in ipairs(active) do
  assert(name~="rubick" and name~="bane" and name~="chaos_knight" and name~="spectre","Unexpected active hero "..name)
 end
 print("[WC] mode and 18+2 roster checks passed ("..M.current..")")
end

return M
