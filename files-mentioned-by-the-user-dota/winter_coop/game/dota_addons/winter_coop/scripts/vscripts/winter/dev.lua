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
  if cmd=="ichor" and admin and h:GetUnitName()=="npc_dota_hero_bane" then
   if h.wcProbe or s.phase=="fight" or not h:IsAlive() then return end
   for slot=0,8 do if h:GetItemInSlot(slot) then say("Для проверки освободите инвентарь и рюкзак") return end end
   local function sample(tag)
    local v={h:GetStrength(),h:GetAgility(),h:GetIntellect(false)}
    local line=string.format("%s %.2f / %.2f / %.2f",tag,v[1],v[2],v[3])
    say(line) T.note("ICHOR",line,h:GetMaxHealth(),h:GetMaxMana())
    return v
   end
   local before=sample("До")
   h.wcProbe=true
   local first=h:AddItemByName("item_gauntlets")
   local second=h:AddItemByName("item_gauntlets")
   local added
   local function clear()
    for _,it in pairs({first,second}) do
     if it and not it:IsNull() then
      if not h:IsNull() and it:GetCaster()==h then h:RemoveItem(it) else UTIL_Remove(it) end
     end
    end
   end
   require("winter.pack_common").timer(h,1,function() added=sample("+6 STR") end,function()
    clear()
    if h:IsNull() then return end
    h.wcProbe=nil
    if not added then return end
    require("winter.pack_common").timer(h,1,function()
     local after=sample("После")
     local ok=true
     for i=1,3 do
      if math.abs(before[i]-before[1])>.01 or math.abs(added[i]-before[i]-2)>.01 or math.abs(after[i]-before[i])>.01 then ok=false end
     end
     say(ok and "ICHOR OK" or "ICHOR FAIL")
    end)
   end)
   return
  end
  if cmd=="numbers" then
   local actual=string.format("STR %.2f / AGI %.2f / INT %.2f / HP %d / MP %d",h:GetStrength(),h:GetAgility(),h:GetIntellect(false),h:GetMaxHealth(),h:GetMaxMana())
   say(actual) T.note("SYMMETRY_ACTUAL",actual)
   if not h.wcNumbers then say("Симметрия отключена") return end
   local list={}
   for k,v in pairs(h.wcNumbers) do table.insert(list,k.."="..string.format("%.3g",v)) end
   table.sort(list)
   for i=1,#list,5 do say(table.concat(list,"  ",i,math.min(i+4,#list))) end
   T.note("SYMMETRY_TARGET",table.concat(list," "))
   return
  end
  if cmd=="mix" and G.mods[id] then require("winter.hunter").mix(G.mods[id],n) return end
  if cmd=="waves" and G.mods[id] then say(require("winter.waves").status(G.mods[id])) return end
  if cmd=="reset" and G.mods[id] and G.mods[id].kind=="rubick" then require("winter.lab").reset(G.mods[id]) say("Reset") return end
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
   say("waves | reset (Rubick) | mix 1/2/3 | numbers | ichor | loan")
   say("heal | level 18 | shard | gift 1-4 | only 1-4 | gifts on/off | line | enemy vhoul | ally | round 1/2 | repeat")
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
   for i=1,m.limit do m.on[i]=(cmd=="only" and i==n or (arg=="on" and i<=2)) and 1 or 0 end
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
  elseif cmd=="aghs" or cmd=="shard" then G.prepare(h) say("Shard ON. Scepter: shop")
   if G.mods[id] then G.sync(id,G.mods[id]) end
  elseif cmd=="hearts" and n then s.lives[id]=math.min(99,n)
  elseif cmd=="gift" and n and G.mods[id] and n<=G.mods[id].limit and G.mods[id].on[n] then
   local m=G.mods[id] if m.on[n]==0 and m.on[1]+m.on[2]+m.on[3]+m.on[4]>=2 then say("Max 2") return end m.on[n]=1-m.on[n]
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
