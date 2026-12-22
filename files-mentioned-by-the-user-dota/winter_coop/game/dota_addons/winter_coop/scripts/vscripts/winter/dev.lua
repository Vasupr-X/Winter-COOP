local T=require("winter.trace")
local Mode=require("winter.mode_cfg")

local function refreshHero(h,s,id,R)
 if not h:IsAlive() then h:RespawnHero(false,false) R.up(s,id) end
 h:SetHealth(h:GetMaxHealth())
 h:SetMana(h:GetMaxMana())
 for i=0,h:GetAbilityCount()-1 do
  local a=h:GetAbilityByIndex(i)
  if a then
   a:EndCooldown()
   if a.RefreshCharges then pcall(a.RefreshCharges,a) end
  end
 end
 for i=0,8 do
  local item=h:GetItemInSlot(i)
  if item then item:EndCooldown() end
 end
end

local function toggleUpgrade(h,modName,disableKey,arg)
 local has=h:HasModifier(modName)
 local want=not has
 if arg=="on" or arg=="1" then want=true
 elseif arg=="off" or arg=="0" then want=false end
 if want then
  h[disableKey]=nil
  if not has then h:AddNewModifier(h,nil,modName,{}) end
 else
  h[disableKey]=true
  if has then h:RemoveModifierByName(modName) end
 end
 return want
end

return function(s,team,A,G,R,H)
 local activeHeroes,deferredHeroes=Mode.roster()
 local function isDeferred(short) return Mode.deferred[short]==true end

 local function allowed(id)
  return Mode.current=="test" and Mode.cfg().testCommands and
   (IsInToolsMode() or id==0 or PlayerResource:GetPlayerCountForTeam(DOTA_TEAM_GOODGUYS)==1)
 end

 -- Both entry points use the live hero table, including after ReplaceHeroWith.
 local function dispatch(id,text,source)
  local h=team[id]
  if not h or h:IsNull() or type(text)~="string" then return end
  local testAllowed=allowed(id)
  local cmd,arg,arg2=text:match("^%s*%-wc%s+(%w+)%s*([%w_]*)%s*([%w_]*)")
  if not cmd then return end
  if testAllowed then print("[WC][Test]",source,id,cmd,arg,arg2) end
  local n=tonumber(arg)
  local n2=tonumber(arg2)
  local function say(text) Say(team[id],"[WC] "..text,true) end

  -- Read-only / gameplay / diagnostic commands available in both modes
  if cmd=="mode" then
   say("mode="..Mode.current.." maxGifts="..Mode.maxGifts().." active="..#activeHeroes.." deferred="..#deferredHeroes)
   return
  end
  if cmd=="mix" and G.mods[id] then require("winter.hunter").mix(G.mods[id],n) return end
  if cmd=="waves" and G.mods[id] then say(require("winter.waves").status(G.mods[id])) return end
  if cmd=="loan" then
   local m=G.mods[id]
   if m and m.kind=="faceless_void" then say(require("winter.roster").loan(m)) end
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
  if cmd=="mark" or cmd=="state" then
   local noteText=text:sub(10):gsub("[%c]"," "):sub(1,160)
   T.note(cmd=="mark" and "MARK" or "CHECK",id,Mode.current,s.phase,s.round,noteText)
   local seq=T.seq
   T.snapshot(h)
   if G.mods[id] then T.gifts(h,G.mods[id]) end
   say("#"..seq.." t="..math.floor(GameRules:GetGameTime()).." mode="..Mode.current)
   return
  end
  if cmd=="leaks" then
   local ents,fx=T.auditCleanup("manual")
   say("Tracked temp: entities="..ents.." particles="..fx.." (details in console)")
   return
  end
  if cmd=="heroes" then
   local rows={}
   for i,name in ipairs(activeHeroes) do
    rows[#rows+1]=i.." "..name
    if i%4==0 or i==#activeHeroes then say(table.concat(rows,", ")) rows={} end
   end
   if #deferredHeroes>0 then
    say("Deferred (test): "..table.concat(deferredHeroes,", "))
   end
   return
  end
  if cmd=="help" then
   say("mode | log on/off | mark TEXT | state | leaks | heroes | stop | mix 1-3 | loan | waves | numbers")
   if testAllowed then
    say("hero NAME/N | next | gift 1-4 [on/off] | only 1-4 | gifts on/off")
    say("heal/refresh | level [30] | gold [99999] | item NAME | aghs [on/off] | shard [on/off]")
    say("enemy TYPE [N] | captain [blood/prophet] | ally [HERO] | allies [on/off] | dummy [here] | line | clear")
    say("ogre off/on | smash | leap | fissure | heal | shield | push")
    say("round 1/2 | repeat | boss [ogre_duo] | hearts N | vigor PCT | reset (Rubick) | ichor (Bane)")
   end
   return
  end
  if cmd=="log" and (id==0 or IsInToolsMode() or testAllowed) then
   if arg=="on" or arg=="off" then T.on=arg=="on" end
   T.note("LOG",T.on,id,Mode.current,s.phase,s.round)
   say(T.on and "log ON" or "log OFF")
   if T.on then
    T.snapshot(h)
    if G.mods[id] then T.gifts(h,G.mods[id]) end
   end
   return
  end
  if cmd=="stop" then
   if h.wcJump and require("winter.pack_config").techies.stop then h.wcJump.stop=true end
   if h.wcPassenger and require("winter.pack_config").primal_beast.release then h.wcPassenger=nil end
   return
  end

  -- Everything below is strictly TEST MODE ONLY
  if not testAllowed then
   say("Тестовые команды отключены в игровом режиме")
   return
  end

  if cmd=="ichor" and h:GetUnitName()=="npc_dota_hero_bane" then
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

  if cmd=="reset" and G.mods[id] and G.mods[id].kind=="rubick" then
   require("winter.lab").reset(G.mods[id])
   say("Rubick slots reset")
   return
  end

  if cmd=="allies" then
   local p=require("winter.partners")
   if arg=="on" then p.enabled=true elseif arg=="off" then p.enabled=false else p.enabled=not p.enabled end
   say(p.enabled and "Тестовые союзники включены" or "Тестовые союзники выключены")
   return
  end

  T.event("COMMAND",h,nil,cmd,arg,arg2)

  if cmd=="next" then
   local cur=h:GetUnitName():sub(15)
   local nextName=activeHeroes[1]
   for i,name in ipairs(activeHeroes) do
    if name==cur then nextName=activeHeroes[i%#activeHeroes+1] break end
   end
   arg=nextName
   cmd="hero"
  elseif cmd=="hero" and n then
   arg=activeHeroes[n] or ""
  end

  if cmd=="only" or cmd=="gifts" then
   local m=G.mods[id]
   if not m then say("Нет модуля подарков") return end
   if cmd=="gifts" and arg=="" then
    say("gifts="..table.concat(m.on).." limit="..m.limit.." max="..Mode.maxGifts())
    T.gifts(h,m)
    return
   end
   if (cmd=="only" and (not n or not m.on[n] or n>m.limit)) or (cmd=="gifts" and arg~="on" and arg~="off") then return end
   for i=1,m.limit do
    if cmd=="only" then
     m.on[i]=(i==n) and 1 or 0
    elseif arg=="on" then
     m.on[i]=(i<=math.min(m.limit,Mode.maxGifts())) and 1 or 0
    else
     m.on[i]=0
    end
   end
   G.sync(id,m) say("gifts="..table.concat(m.on))
  elseif cmd=="gift" and n and G.mods[id] and n>=1 and n<=G.mods[id].limit and G.mods[id].on[n] then
   local m=G.mods[id]
   local want=1-m.on[n]
   if arg2=="on" or arg2=="1" then want=1
   elseif arg2=="off" or arg2=="0" then want=0 end
   local activeCount=m.on[1]+m.on[2]+m.on[3]+m.on[4]
   if want==1 and m.on[n]==0 and activeCount>=Mode.maxGifts() then say("Max "..Mode.maxGifts()) return end
   m.on[n]=want
   G.sync(id,m) say("gifts="..table.concat(m.on))
  elseif cmd=="hero" then
   if not Mode.isHeroAllowed(arg,true) then
    say("Неизвестный герой: "..tostring(arg).." (см. -wc heroes)")
    return
   end
   local name="npc_dota_hero_"..arg
   if not h:IsAlive() then h:RespawnHero(false,false) R.up(s,id) end
   local prevPos=h:GetAbsOrigin()
   PrecacheUnitByNameAsync(name,function()
    if team[id]~=h or h:IsNull() then return end
    require("winter.second").cleanup(G.mods[id],"switch")
    require("winter.roster").call(G.mods[id],"cleanup")
    h.wcGone=true
    require("winter.wardrobe").clear(h)
    T.auditCleanup("hero_switch")
    local replacement=PlayerResource:ReplaceHeroWith(id,name,h:GetGold(),0)
    if not replacement and not h:IsNull() then h.wcGone=nil return end
    if replacement then
     team[id]=replacement
     G.mods[id]=G.attach(replacement,A)
     G.applyLoadout(replacement)
     if H.open then
      FindClearSpaceForUnit(replacement,prevPos,true)
     else
      H.spawn(replacement,id,1)
     end
     if G.mods[id] then G.sync(id,G.mods[id]) end
     T.note("HERO",id,arg,isDeferred(arg) and "deferred" or "active")
     say("Hero: "..arg..(isDeferred(arg) and " (deferred)" or ""))
    end
   end,id)
  elseif cmd=="heal" or cmd=="refresh" then
   refreshHero(h,s,id,R)
   say("Refreshed HP/MP and cooldowns")
  elseif cmd=="level" then
   local targetLevel=math.max(1,math.min(30,n or 30))
   for i=h:GetLevel()+1,targetLevel do h:HeroLevelUp(false) end
   for i=0,5 do
    local a=h:GetAbilityByIndex(i)
    if a and not a:IsHidden() and a:GetMaxLevel()>0 then a:SetLevel(a:GetMaxLevel()) end
   end
   say("Level "..h:GetLevel())
  elseif cmd=="gold" then
   local amount=math.max(0,math.min(99999,n or 99999))
   h:SetGold(0,false) h:SetGold(amount,true)
   say("Gold "..h:GetGold())
  elseif cmd=="item" and arg~="" then
   local itemName=arg:find("^item_") and arg or ("item_"..arg)
   local added=h:AddItemByName(itemName)
   if added then
    T.note("TEST_ITEM",id,itemName)
    say("Added "..itemName)
   else
    say("Failed to add "..itemName)
   end
  elseif cmd=="aghs" or cmd=="scepter" then
   local on=toggleUpgrade(h,"modifier_item_ultimate_scepter_consumed","wcDisableScepter",arg)
   if G.mods[id] then G.sync(id,G.mods[id]) end
   say("Scepter (Blessing): "..(on and "ON" or "OFF").." HasScepter="..tostring(h:HasScepter()))
  elseif cmd=="shard" then
   local on=toggleUpgrade(h,"modifier_item_aghanims_shard","wcDisableShard",arg)
   if G.mods[id] then G.sync(id,G.mods[id]) end
   say("Shard: "..(on and "ON" or "OFF"))
  elseif cmd=="vigor" then
   local pct=math.max(0,math.min(500,n or 0))
   if pct==0 then
    h:RemoveModifierByName("modifier_wc_vigor")
   else
    local b=h:AddNewModifier(h,nil,"modifier_wc_vigor",{})
    if b then b:SetStackCount(pct) end
   end
   h:CalculateStatBonus(true) h:SetHealth(h:GetMaxHealth())
   say("Vigor +"..pct.."% HP")
  elseif cmd=="hearts" and n then
   s.lives[id]=math.max(0,math.min(99,n))
   say("Hearts "..s.lives[id])
  elseif cmd=="enemy" or cmd=="captain" then
   local kind=arg
   local count=math.max(1,math.min(10,n2 or 1))
   if cmd=="captain" then
    kind=(arg=="prophet" or arg=="blood") and arg or "blood"
   end
   local validUnit=false
   for _,k in ipairs(require("winter.combat").units) do if k==kind then validUnit=true break end end
   if not validUnit then
    say("Units: "..table.concat(require("winter.combat").units,", "))
    return
   end
   local basePos=h:GetAbsOrigin()+h:GetForwardVector()*420
   for i=1,count do
    local offset=count>1 and Vector(math.cos(i*2.4)*140,math.sin(i*2.4)*140,0) or Vector(0,0,0)
    local pos=GetGroundPosition(basePos+offset,h)
    A.spawn(kind,i,count,420,pos)
   end
   say("Spawned "..count.."x "..kind)
  elseif cmd=="ally" then
   local allyName=(arg~="" and ("npc_dota_hero_"..arg)) or "npc_dota_hero_sven"
   PrecacheUnitByNameAsync(allyName,function()
    if h:IsNull() then return end
    local pos=GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*220,h)
    local ally=CreateUnitByName(allyName,pos,true,h,h,h:GetTeamNumber())
    if ally then
     ally:SetControllableByPlayer(id,true)
     for lv=ally:GetLevel()+1,Mode.cfg().startLevel do ally:HeroLevelUp(false) end
     for i=0,5 do local a=ally:GetAbilityByIndex(i) if a and not a:IsHidden() and a:GetMaxLevel()>0 then a:SetLevel(a:GetMaxLevel()) end end
     ally:SetHealth(ally:GetMaxHealth()) ally:SetMana(ally:GetMaxMana())
     table.insert(A.units,ally)
     T.entityCreate(ally,"test_ally:"..allyName,h)
     say("Spawned ally "..allyName:sub(15))
    end
   end,id)
  elseif cmd=="dummy" then
   local P=require("winter.partners")
   local pos=arg=="here" and GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*320,h) or nil
   local u=P.spawnDummy(A,pos)
   say(u and ("Dummy 20000 HP ready") or "Dummy disabled")
  elseif cmd=="line" then
   T.event("LINE",h,nil,4)
   local dir=h:GetForwardVector()
   for i=1,4 do
    local u=A.spawn("wolf",1,1,1,h:GetAbsOrigin()+dir*(i*240-100))
    u:SetBaseMaxHealth(5000) u:SetMaxHealth(5000) u:SetHealth(5000)
    u:AddNewModifier(h,nil,"modifier_stunned",{duration=15})
    if i==1 then h:MoveToTargetToAttack(u) end
   end
  elseif cmd=="ogre" then
   say(require("winter.bosses.ogre_duo").debugCommand(GameRules.WinterEncounters,arg,h))
  elseif cmd=="boss" or cmd=="clear" then
   local EM=GameRules.WinterEncounters
   if not EM then say("Менеджер столкновений недоступен") return end
   if arg=="heal" and cmd=="boss" then
    for _,boss in ipairs(EM.bosses:getBosses()) do
     local u=boss.entity
     if u and not u:IsNull() and u:IsAlive() then u:SetHealth(u:GetMaxHealth()) end
    end
    say("Здоровье живых боссов восстановлено")
    return
   end
   local stop=cmd=="clear" or arg=="stop"
   local bossId=(arg=="restart" and arg2 or arg)
   if bossId=="" then bossId="ogre_duo" end
   local def=not stop and EM.registry.get(bossId)
   if not stop and (not def or def.kind~="boss") then say("Неизвестный босс: "..bossId) return end
   if EM:getState() then EM:abort(stop and "test_stop" or "test_restart") else A.clear() end
   s.finish=nil s.returning=false s.restTick=nil s.untilTime=nil
   s.testBoss=nil s.phase="test_idle"
   if stop then say("Арена очищена") return end
   if not H.open then
    for _,gate in ipairs(H.gates) do if gate.e and not gate.e:IsNull() then UTIL_Remove(gate.e) end end
    for _,block in ipairs(H.blocks) do if not block:IsNull() then UTIL_Remove(block) end end
    H.open=true
   end
   local count=0
   for pid,hero in pairs(team) do
    if hero and not hero:IsNull() then
     count=count+1
     if not hero:IsAlive() then hero:RespawnHero(false,false) end
     R.up(s,pid) hero.deathPlace=nil
     if hero:IsAlive() then A.place(hero,pid) end
    end
   end
   local enc=EM:start(bossId,math.max(1,count),GameRules:GetGameTime())
   if not enc or EM.bosses:aliveCount()==0 then
    EM:abort("spawn_failed") say("Не удалось создать боссов") return
   end
   s.testBoss=bossId s.untilTime=enc.endsAt s.phase="fight"
   print("[WC][Test] started",bossId,EM.bosses:aliveCount(),#A.foes)
   say("Запуск: "..enc.title)
  elseif cmd=="round" or cmd=="repeat" then
   n=cmd=="repeat" and s.round or n
   if not R.trials[n] then return end
   if GameRules.WinterEncounters:getState() then GameRules.WinterEncounters:abort("test_round") end
   s.testBoss=nil A.clear() s.round=n s.returning=false s.finish=nil
   s.phase="prepare" s.untilTime=GameRules:GetGameTime()+1
   if not H.open then
    for _,g in ipairs(H.gates) do if g.e then UTIL_Remove(g.e) end end
    for _,b in ipairs(H.blocks) do UTIL_Remove(b) end H.open=true
   end
  end
 end
 ListenToGameEvent("player_chat",function(e)
  dispatch(tonumber(e.playerid or e.PlayerID),e.text,"chat")
 end,nil)
 if Mode.current~="test" or not Mode.cfg().testCommands then return end
 -- Only expose named operations. Never execute arbitrary client-supplied chat.
 local actions={start="boss ogre_duo",restart="boss restart ogre_duo",stop="boss stop",
  auto="ogre on",manual="ogre off",healBoss="boss heal",healPlayer="heal",
  log="log on",nolog="log off",clear="clear"}
 for _,name in ipairs({"smash","leap","fissure","heal","shield","push"}) do
  actions[name]="ogre "..name
 end
 CustomGameEventManager:RegisterListener("winter_test_action",function(_,args)
  local id=tonumber(args.PlayerID)
  local command=actions[args.action]
  if not id or not command or not allowed(id) then return end
  dispatch(id,"-wc "..command,"panel")
 end)
end
