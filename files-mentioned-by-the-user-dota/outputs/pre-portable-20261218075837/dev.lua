local T=require("winter.trace")
local heroes={}
for name,enabled in pairs(LoadKeyValues("scripts/npc/herolist.txt") or {}) do
 if tonumber(enabled)==1 then table.insert(heroes,name:sub(15)) end
end
table.sort(heroes)
return function(s,team,A,G,R,H)
 ListenToGameEvent("player_chat",function(e)
  local id=e.playerid
  local h=team[id]
  if not h then return end
  local admin=(IsInToolsMode() or (id==0 and PlayerResource:GetPlayerCountForTeam(DOTA_TEAM_GOODGUYS)==1))
  local cmd,arg=e.text:match("^%-wc%s+(%w+)%s*([%w_]*)")
  if not cmd then return end
  local n=tonumber(arg)
  local function say(text) Say(h,"[WC] "..text,true) end
  if cmd=="numbers" then
   if not h.wcNumbers then say("Симметрия отключена") return end
   local list={}
   for k,v in pairs(h.wcNumbers) do table.insert(list,k.."="..string.format("%.3g",v)) end
   table.sort(list)
   for i=1,#list,5 do say(table.concat(list,"  ",i,math.min(i+4,#list))) end
   T.note("SYMMETRY_TARGET",table.concat(list," "))
   return
  end
  if cmd=="scepter" then
   if arg=="item" and not h.wcItemScepter then
    local item=h:AddItemByName("item_ultimate_scepter")
    if item then h.wcItemScepter=item h:RemoveModifierByName("modifier_item_ultimate_scepter_consumed") end
   elseif arg=="blessing" then
    local item=h.wcItemScepter
    if item and not item:IsNull() and item:GetCaster()==h then h:RemoveItem(item) end
    h.wcItemScepter=nil G.prepare(h)
   end
   return
  end
  if cmd=="loan" then
   local m=G.mods[id]
   if m and m.kind=="faceless_void" then say(require("winter.roster").loan(m)) end
   return
  end
  if cmd=="mark" or cmd=="state" then
   T.note(cmd=="mark" and "MARK" or "CHECK",id,s.phase,s.round,e.text:sub(10):gsub("[%c]"," "):sub(1,160))
   local seq=T.seq
   T.snapshot(h)
   if G.mods[id] then T.note("FLAGS",id,table.concat(G.mods[id].on)) end
   say("#"..seq.." t="..math.floor(GameRules:GetGameTime()))
   return
  end
  if cmd=="heroes" then
   local rows={}
   for i,name in ipairs(heroes) do
    rows[#rows+1]=i.." "..name
    if i%4==0 or i==#heroes then say(table.concat(rows,", ")) rows={} end
   end
   return
  end
  if cmd=="help" then
   say("allies on/off | stop | log on/off | mark TEXT | state | heroes | hero N | next")
   say("heal | level 18 | aghs | gift 1-4 | only 1-4 | gifts on/off | line | enemy vhoul | ally | round 1/2 | repeat")
   return
  end
  if cmd=="log" and (id==0 or admin) then
   if arg=="on" or arg=="off" then T.on=arg=="on" end
   T.note("LOG",T.on,id,s.phase,s.round)
   say(T.on and "log ON" or "log OFF")
   if T.on then T.snapshot(h) end
   return
  end
  if cmd=="stop" then
   if h.wcJump and require("winter.pack_config").techies.stop then h.wcJump.stop=true end
   if h.wcPassenger and require("winter.pack_config").primal_beast.release then h.wcPassenger=nil end
   return
  end
  if not admin then return end
  if cmd=="allies" then
   local p=require("winter.partners")
   if arg=="on" then p.enabled=true elseif arg=="off" then p.enabled=false else p.enabled=not p.enabled end
   say(p.enabled and "Союзники включены" or "Союзники выключены")
   return
  end
  T.event("COMMAND",h,nil,cmd,arg)
  if cmd=="next" then
   for i,name in ipairs(heroes) do if name==h:GetUnitName():sub(15) then arg=heroes[i%#heroes+1] end end
   cmd="hero"
  elseif cmd=="hero" and n then arg=heroes[n] or "" end
  if cmd=="hero" and (not H.open or s.phase=="fight" or not h:IsAlive()) then say("После ворот, вне боя, живым") return end
  if cmd=="only" or cmd=="gifts" then
   local m=G.mods[id]
   if not m then say("Нет модуля подарков") return end
   if (cmd=="only" and not m.on[n]) or (cmd=="gifts" and arg~="on" and arg~="off") then return end
   if cmd=="only" and n>m.limit then return end
   for i=1,m.limit do m.on[i]=(cmd=="only" and i==n or arg=="on") and 1 or 0 end
   G.sync(id,m) say(table.concat(m.on))
  elseif cmd=="line" then
   T.event("LINE",h,nil,4)
   local dir=h:GetForwardVector()
   for i=1,4 do
    local u=A.spawn("wolf",1,1,1,h:GetAbsOrigin()+dir*(i*240-100))
    u:SetBaseMaxHealth(5000) u:SetMaxHealth(5000) u:SetHealth(5000)
    u:AddNewModifier(h,nil,"modifier_stunned",{duration=15})
    if i==1 then h:MoveToTargetToAttack(u) end
   end
  elseif cmd=="hero" and H.open and s.phase~="fight" then
   local name="npc_dota_hero_"..arg
   local allowed=LoadKeyValues("scripts/npc/herolist.txt")
   if allowed and tonumber(allowed[name])==1 then
    PrecacheUnitByNameAsync(name,function()
     if team[id]~=h or s.phase=="fight" or not h:IsAlive() then return end
     require("winter.second").cleanup(G.mods[id],"switch")
     require("winter.roster").call(G.mods[id],"cleanup")
     h.wcGone=true
     require("winter.wardrobe").clear(h)
     local replacement=PlayerResource:ReplaceHeroWith(id,name,h:GetGold(),0)
     if not replacement and not h:IsNull() then h.wcGone=nil end
     if replacement then
      team[id]=replacement G.mods[id]=G.attach(replacement,A)
      for i=replacement:GetLevel()+1,R.config.level do replacement:HeroLevelUp(false) end
      for i=0,5 do
       local a=replacement:GetAbilityByIndex(i)
       if a and not a:IsHidden() and a:GetMaxLevel()>0 then a:SetLevel(a:GetMaxLevel()) end
      end
      replacement:AddNewModifier(replacement,nil,"modifier_wc_vigor",{}):SetStackCount(R.config.hp)
      replacement:CalculateStatBonus(true) replacement:SetHealth(replacement:GetMaxHealth()) replacement:SetMana(replacement:GetMaxMana()) A.place(replacement,id) T.note("HERO",id,arg)
     end
    end,id)
   end
  elseif cmd=="heal" then
   if not h:IsAlive() then h:RespawnHero(false,false) R.up(s,id) end
   h:SetHealth(h:GetMaxHealth()) h:SetMana(h:GetMaxMana())
   for i=0,h:GetAbilityCount()-1 do local a=h:GetAbilityByIndex(i) if a then a:EndCooldown() end end
   for i=0,8 do local a=h:GetItemInSlot(i) if a then a:EndCooldown() end end
  elseif cmd=="level" then
   for i=h:GetLevel()+1,math.min(30,n or 30) do h:HeroLevelUp(false) end
   for i=0,5 do local a=h:GetAbilityByIndex(i) if a and a:GetMaxLevel()>0 then a:SetLevel(a:GetMaxLevel()) end end
  elseif cmd=="aghs" then G.prepare(h)
   if G.mods[id] then G.sync(id,G.mods[id]) end
  elseif cmd=="hearts" and n then s.lives[id]=math.min(99,n)
  elseif cmd=="gift" and n and G.mods[id] and n<=G.mods[id].limit and G.mods[id].on[n] then
   local m=G.mods[id] m.on[n]=1-m.on[n]
   G.sync(id,m) say(table.concat(m.on))
  elseif cmd=="enemy" then
   for _,k in ipairs(require("winter.combat").units) do if k==arg then A.spawn(k,1,4,900) end end
  elseif cmd=="ally" and (not A.ally or A.ally:IsNull()) then
   A.ally=CreateUnitByName("npc_dota_hero_sven",h:GetAbsOrigin()+Vector(150,0,0),true,h,h,h:GetTeamNumber())
   if A.ally then A.ally:SetControllableByPlayer(id,true) table.insert(A.units,A.ally) end
  elseif cmd=="round" or cmd=="repeat" then
   n=cmd=="repeat" and s.round or n
   if not R.trials[n] then return end
   A.clear() s.round=n s.returning=false s.finish=nil
   s.phase="prepare" s.untilTime=GameRules:GetGameTime()+1
   if not H.open then
    for _,g in ipairs(H.gates) do if g.e then UTIL_Remove(g.e) end end
    for _,b in ipairs(H.blocks) do UTIL_Remove(b) end H.open=true
   end
  end
 end,nil)
end
