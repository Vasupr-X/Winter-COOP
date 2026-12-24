local C=require("winter.combat")
local H=require("winter.hall")
local G
local R=require("winter.run")
local A=require("winter.arena")
local Mode=require("winter.mode_cfg")
local Evac=require("winter.evacuation")
local Progression=require("winter.progression")
local Economy=require("winter.economy")
local NPCs=require("winter.npcs")
local CommonGifts=require("winter.common_gifts")
local Duels=require("winter.duels")
local Encounters=require("winter.encounters.manager").new()
local good,bad=DOTA_TEAM_GOODGUYS,DOTA_TEAM_BADGUYS
local s,team=R.new(),{}
local participants,nextOrder,last=0,0,""
local snow="particles/rain_fx/snow.vpcf"
function Precache(ctx) require("winter.roster").precache(ctx) require("winter.third").precache(ctx) require("winter.second").precache(ctx) require("winter.pack_common").precache(ctx) H.precache(ctx)
 C.precache(ctx) require("winter.wardrobe").precache(ctx) require("winter.encounters.pack_all").precache(ctx) require("winter.bosses.ogre_duo").precache(ctx) require("winter.bosses.treant").precache(ctx) require("winter.bosses.pack_extra").precache(ctx) Evac.precache(ctx)
 PrecacheResource("particle",snow,ctx)
end
local function hud(t,left,alive)
 local trial=R.trials[s.round]
 local encState=Encounters:getState()
 local title=(encState and encState.active and encState.title) or (trial and trial.title) or ""
 local secs=math.max(0,math.ceil((s.untilTime or t)-t))
 local revive=0
 for _,at in pairs(s.waiting) do
  local dt=math.max(1,math.ceil(at-t))
  if revive==0 or dt<revive then revive=dt end
 end
 local key=table.concat({revive,s.ready or 0,s.phase,s.round,s.revision or 0,alive,secs,left,title},":")
 if key==last and t<(s.sync or 0) then return end
 last=key s.sync=t+.25
 for id,m in pairs(G.mods) do G.sync(id,m) end
 for id in pairs(team) do
 local player=PlayerResource:GetPlayer(id)
 if player then CustomGameEventManager:Send_ServerToPlayer(player,"winter_state",{phase=s.phase,test=Mode.cfg().testCommands and 1 or 0,round=math.min(s.round,#R.trials),
  title=title,lives=R.hearts(s,id),alive=alive,revive=s.waiting[id] and math.max(1,math.ceil(s.waiting[id]-t)) or 0,ready=s.ready or 0,count=participants,returning=s.returning and 1 or 0,seconds=secs,left=left}) end end
end
local function register()
 for id=0,23 do
  if PlayerResource:IsValidPlayerID(id) and PlayerResource:GetTeam(id)==good and not team[id] then
   local h=PlayerResource:GetSelectedHeroEntity(id)
   local player=PlayerResource:GetPlayer(id)
   if h and player and not h:IsNull() and h:IsAlive() then
    team[id]=h participants=participants+1
    G.mods[id]=G.attach(h,A)
    G.applyLoadout(h)
    if not Mode.cfg().testCommands and h.SetGold then
     h:SetGold(Economy.CFG.startingGold,false)
    end
    if H.open then A.place(h,id) else H.spawn(h,id,participants) end
    local fx=ParticleManager:CreateParticleForPlayer(snow,PATTACH_ABSORIGIN_FOLLOW,h,PlayerResource:GetPlayer(id))
    ParticleManager:ReleaseParticleIndex(fx)
    print("[Winter] joined "..id.." "..h:GetUnitName())
   end
  end
 end
end
local function tick()
 if GameRules:State_Get()>=DOTA_GAMERULES_STATE_POST_GAME then return end
 if GameRules:IsGamePaused() or GameRules:State_Get()<DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then return 0.25 end
 local t=GameRules:GetGameTime()
 if s.finish then
  if t>=s.finish then GameRules:SetGameWinner(s.phase=="won" and good or bad) return end
  return 0.2
 end
 if not A.center then A.init() A.clear() H.init() end
 register()
 if t>=(s.outfitAt or -1000) then
  s.outfitAt=t+.75
  for _,hero in pairs(team) do G.prepare(hero) end
 end
 if Mode.cfg().dummy or Mode.cfg().partners then
  local goodPartners,msg=pcall(require("winter.partners").tick,A,participants,s.phase,t)
  if not goodPartners and msg~=s.partnerError then print("[WC] ERROR partners "..tostring(msg)) s.partnerError=msg end
 end
 if participants==0 then return 0.25 end
 if s.phase=="lobby" then s.ready=H.tick(team,participants,t) if H.open then s.phase="prepare" s.untilTime=t+R.config.prepare end hud(t,0,participants) return 0.1 end
 local alive=0
 for id,h in pairs(team) do
  if not h:IsAlive() and not h:IsReincarnating() then
   if not s.dead[id] then
    h.deathPlace=h:GetAbsOrigin() R.down(s,id,t) s.revision=(s.revision or 0)+1
    Encounters.world:recordHeroDown(id,h,R.hearts(s,id))
    print("[Winter] down "..id.." lives="..R.hearts(s,id))
   end
   if s.waiting[id] and t>=s.waiting[id] then
    h:RespawnHero(false,false)
    if h:IsAlive() then Encounters.world:recordHeroRevive(id,h) print("[Winter] revived "..id) end
   end
  end
  if h:IsAlive() or h:IsReincarnating() then
   if h:IsAlive() and s.dead[id] and h.deathPlace then FindClearSpaceForUnit(h,h.deathPlace,true) h:SetHealth(h:GetMaxHealth()) h:SetMana(h:GetMaxMana()) h.deathPlace=nil end
   R.up(s,id) alive=alive+1
  end
 end
 local left=0
 if s.phase=="test_idle" then hud(t,0,alive) return 0.1
 elseif s.testBoss and R.wipe(s,alive) then
  Encounters:abort("test_wipe")
  s.phase="test_idle" s.testBoss=nil s.untilTime=nil
  hud(t,0,alive) return 0.1
 elseif R.wipe(s,alive) then
  local ids={} for id in pairs(team) do ids[#ids+1]=id end
  local rescued,why=R.handleWipe(s,ids)
  Evac.cleanup(why)
  Encounters:abort(why)
  if rescued then
   for id,h in pairs(team) do
    if not h:IsAlive() then h:RespawnHero(false,false) end
    A.place(h,id)
    h:SetHealth(h:GetMaxHealth()) h:SetMana(h:GetMaxMana())
   end
   s.phase="rest" s.untilTime=t+R.config.rest
   print("[Winter] 1st wipe recovery -> rest phase")
  end
 elseif s.phase=="duels" then
  local done=Duels.tick(team,t)
  if done then
   Progression.advanceStage(3,1.0,{})
   s.phase="rest" s.untilTime=t+R.config.rest
  end
 elseif s.phase=="fight" then
  Encounters:update(t)
  left=Encounters:stepEnemies(team,t>=nextOrder)
  for id,h in pairs(team) do CommonGifts.tickGuardianGolem(id,h,A.foes,t) end
  if t>=nextOrder then nextOrder=t+0.8 end
  local cfg=R.config
  local bossCleared=Encounters:isBossFight() and Encounters:isComplete()
  local evacNow=not Encounters:isBossFight() and t>=s.untilTime
  if evacNow and not s.returning then
   s.returning=true
   Evac.start({center=A.center,now=t,director=Encounters:getController(),world=Encounters:getWorldSnapshot(false)})
  end
  local allSafe=false
  if s.returning then
   allSafe=Evac.tick(team,s,R,t)
  end
  if bossCleared or (s.returning and allSafe) then
   s.returning=false
   Evac.cleanup("cleared")
   Encounters:finish(bossCleared and "boss_defeated" or "cleared")
   if s.testBoss then
    s.phase="test_idle" s.testBoss=nil s.untilTime=nil
    hud(t,0,alive) return 0.1
   end
   local downs=Encounters.world and Encounters.world.counters and Encounters.world.counters.heroDowns or 0
   local stars=downs==0 and 3 or (downs<=1 and 2 or (downs<=3 and 1 or 0))
   R.recordStars(s,stars)
   local teamState={}
   for id in pairs(team) do teamState[id]={hearts=R.hearts(s,id)} end
   local nextSt,res=Progression.advanceStage(stars,1.0,teamState)
   s.round=Progression.state.stageIndex or (s.round+1)
   s.act=Progression.state.act or 1
   if not nextSt then s.phase="won"
   else s.phase="rest" s.untilTime=t+R.config.rest end
   for id,h in pairs(team) do
    if not h:IsAlive() then h:RespawnHero(false,false) R.up(s,id) end
    local payout=(res and res.payouts and res.payouts[id]) or (R.config.reward*R.goldMultiplierFor(s,id))
    if payout>0 then h:ModifyGold(payout,true,DOTA_ModifyGold_Unspecified) end
    local yDelta=NPCs.yaykinSettle(id)
    if yDelta~=0 then h:ModifyGold(yDelta,true,DOTA_ModifyGold_Unspecified) end
    NPCs.oracleResolve(id,stars)
    Economy.generateShop(id,s.act or 1,{hero=h:GetUnitName():gsub("^npc_dota_hero_",""),ownsShard=h:HasModifier("modifier_item_aghanims_shard")},{})
    require("winter.roster").settle(h,id,s)
   end
  end
 elseif s.phase=="rest" and t<s.untilTime then
  local used={} local count=0
  for _,h in pairs(team) do
   if Mode.cfg().freezeRest then
    h:AddNewModifier(h,nil,"modifier_wc_rest",{duration=.35})
   end
   for i,p in ipairs(H.pads) do if not used[i] and (h:GetAbsOrigin()-p.v):Length2D()<114 then used[i]=true count=count+1 break end end
   if Mode.cfg().freezeRest then
    for i=0,h:GetAbilityCount()-1 do
     local a=h:GetAbilityByIndex(i)
     if a and a:GetCooldownTimeRemaining()>0 then a:StartCooldown(a:GetCooldownTimeRemaining()+math.max(0,t-(s.restTick or t))) end
    end
   end
  end
  s.restTick=t
  if count>=participants then s.untilTime=t end
 elseif t>=s.untilTime and alive>0 then
  s.restTick=nil s.captain=false s.captainTime=t+C.cfg.captainAt
  CommonGifts.onFightStart()
  for _,mod in pairs(G.mods) do
   if mod.kind=="bounty_hunter" then require("winter.hunter").reset(mod) end
  end
  if not Progression.state.active or #Progression.state.stages==0 then
   Progression.buildCampaign()
  end
  local st=Progression.currentStage()
  if st and st.kind=="duels" then
   Duels.start(team,t,A.center)
   s.phase="duels" s.untilTime=t+180
  elseif st and st.kind=="minigame" then
   Progression.advanceStage(3,1.0,{})
   s.phase="rest" s.untilTime=t+R.config.rest
  else
   local targetDef=(st and st.encounterId) or R.trials[s.round] or "wolves"
   local enc=Encounters:start(targetDef,participants,t)
   s.untilTime=enc and enc.endsAt or (t+R.config.duration) s.nextWave=t+R.config.interval s.wave=0
   s.phase="fight" left=#A.foes
  end
 end
 if s.phase=="won" or s.phase=="lost" then
  Evac.cleanup(s.phase)
  for _,mod in pairs(G.mods) do require("winter.second").cleanup(mod,"cleanup") end
  Encounters:abort(s.phase) s.finish=t+5 print("[Winter] "..s.phase)
 end
 hud(t,left,alive)
 return 0.2
end
function Activate()
 C.init() R.test() Mode.test() Evac.init()
 Encounters:bind({arena=A,combat=C,run=R,runState=s,team=team})
 Encounters.world:setDoorPositions(Evac.getSafeRoomPositions(A.center))
 GameRules.WinterEncounters=Encounters
 local encOk,encErr=pcall(require("winter.encounters.check_encounters"))
 if not encOk then print("[WC] ERROR encounter self-test "..tostring(encErr)) end
 require("winter.bosses.treant").init()
 require("winter.bosses.pack_extra").init()
 require("winter.ai.mirror_copies").init()
 local BossAI=require("winter.ai.boss_ai").new()
 local dir=Encounters:useAIDirector(true)
 dir:setBossAI(BossAI)
 local treantOk,treantErr=pcall(require("winter.bosses.check_treant"))
 if not treantOk then print("[WC] ERROR treant boss self-test "..tostring(treantErr)) end
 ListenToGameEvent("entity_hurt",function(e)
  local u=e.entindex_killed and EntIndexToHScript(e.entindex_killed)
  if not u or u:IsNull() then return end
  local atk=e.entindex_attacker and EntIndexToHScript(e.entindex_attacker)
  local inf=e.entindex_inflictor and EntIndexToHScript(e.entindex_inflictor)
  local infName=inf and not inf:IsNull() and inf:GetAbilityName() or nil
  if u:IsRealHero() and u:GetTeamNumber()==good then
   Encounters.world:recordHeroDamage(u:entindex(),e.damage or 0,atk,infName,u:GetMaxHealth())
  elseif u.winterFoe then
   Encounters.world:recordUnitDamage(u,e.damage or 0,atk,infName)
  end
 end,nil)
 ListenToGameEvent("entity_killed",function(e)
  local u=e.entindex_killed and EntIndexToHScript(e.entindex_killed)
  if not u or u:IsNull() or not u.winterFoe then return end
  local atk=e.entindex_attacker and EntIndexToHScript(e.entindex_attacker)
  Encounters.world:recordUnitDeath(u,atk)
 end,nil)
 for _,name in ipairs({"modifier_winter_gifts","modifier_winter_mind","modifier_winter_mute"}) do
  LinkLuaModifier(name,name,LUA_MODIFIER_MOTION_NONE)
 end
 G=require("winter.gifts")
 require("winter.pack").init(team)
 ListenToGameEvent("npc_spawned",function(e)
  local h=EntIndexToHScript(e.entindex)
  if not h or h:IsNull() or not h:IsRealHero() or h:IsIllusion() or h:GetTeamNumber()~=good then return end
  local id=h:GetPlayerOwnerID()
  if id>=0 and (team[id]==h or PlayerResource:GetSelectedHeroEntity(id)==h) then G.prepare(h) end
 end,nil)
 require("winter.roster").init(s)
 G.init(s,team)
 local TestTools=require("winter.test_tools").init({runState=s,team=team,arena=A,gifts=G,run=R,hall=H,encounters=Encounters})
 require("winter.encounters.pack_all").init(TestTools)
 require("winter.bosses.ogre_duo").init()
 require("winter.hero_polish_test_tools").init(TestTools)
 require("winter.ai_r6_test_tools").init(TestTools)
 local ogreOk,ogreErr=pcall(require("winter.bosses.check_ogre_duo"))
 if not ogreOk then print("[WC] ERROR ogre duo self-test "..tostring(ogreErr)) end
 local hpOk,hpErr=pcall(require("winter.check_hero_polish"))
 if not hpOk then print("[WC] ERROR hero polish self-test "..tostring(hpErr)) end
 local ttOk,ttErr=pcall(require("winter.check_test_tools"))
 if not ttOk then print("[WC] ERROR test tools self-test "..tostring(ttErr)) end
 local mechOk,mechErr=pcall(require("winter.encounters.check_mechanical"))
 if not mechOk then print("[WC] ERROR mechanical self-test "..tostring(mechErr)) end
 local allEncOk,allEncErr=pcall(require("winter.encounters.check_all_encounters"))
 if not allEncOk then print("[WC] ERROR all encounters self-test "..tostring(allEncErr)) end
 local aiOk,aiErr=pcall(require("winter.check_ai_systems"))
 if not aiOk then print("[WC] ERROR ai systems self-test "..tostring(aiErr)) end
 local r6Ok,r6Err=pcall(require("winter.check_r6_systems"))
 if not r6Ok then print("[WC] ERROR r6 systems self-test "..tostring(r6Err)) end
 local r7Ok,r7Err=pcall(require("winter.check_r7_reworks"))
 if not r7Ok then print("[WC] ERROR r7 reworks self-test "..tostring(r7Err)) end
 require("winter.dev")(s,team,A,G,R,H)
 local ok,err=pcall(require("winter.check_gifts"))
 if not ok then print("[Winter] gift test failed "..tostring(err)) end
 local pass,why=pcall(function() require("winter.check_pack")() end)
 if not pass then print("[WC] ERROR pack test "..tostring(why)) end
 s.phase="lobby"
 print("[Winter] personal life and trial tests passed")
 local mode=GameRules:GetGameModeEntity()
 require("winter.third").init(mode,s,G.mods)
 require("winter.second").init(mode)
 local okSecond,secondErr=pcall(require("winter.second").test)
 if not okSecond then print("[WC] ERROR second tests "..tostring(secondErr)) end
 LinkLuaModifier("modifier_wc_trace","modifier_wc_trace",LUA_MODIFIER_MOTION_NONE)
 require("winter.trace").init(mode,team)
 GameRules:SetCustomGameTeamMaxPlayers(good,4)
 GameRules:SetCustomGameTeamMaxPlayers(bad,0)
 GameRules:SetHeroRespawnEnabled(false)
 GameRules:SetCustomGameSetupTimeout(8)
 GameRules:SetHeroSelectionTime(50)
 GameRules:SetStrategyTime(0)
 GameRules:SetPreGameTime(0)
 GameRules:SetShowcaseTime(0)
 GameRules:SetGoldPerTick(0)
 if Mode.cfg().universalShop then GameRules:SetUseUniversalShopMode(true) end
 print("[Winter] mode="..Mode.current.." maxGifts="..Mode.maxGifts().." universalShop="..tostring(Mode.cfg().universalShop))
 if mode.SetBuybackEnabled then mode:SetBuybackEnabled(false) end
 mode:SetDaynightCycleDisabled(true)
 GameRules:SetTimeOfDay(0.77)
 mode:SetFogOfWarDisabled(true)
 if mode.SetCreepSpawningEnabled then mode:SetCreepSpawningEnabled(false) end
 if not Entities:FindByClassname(nil,"ent_dota_game_events") then
  SpawnEntityFromTableSynchronous("ent_dota_game_events",{origin=Vector(0,0,128)})
 end
 for i=1,4 do
  SpawnEntityFromTableSynchronous("info_player_start_goodguys",{origin=Vector(280*i-700,-5350,-90),TeamNum=good})
 end
 ListenToGameEvent("game_rules_state_change",function()
  print("[Winter] state "..GameRules:State_Get())
  if GameRules:State_Get()==DOTA_GAMERULES_STATE_HERO_SELECTION then
   mode:SetContextThink("winter_solo_pick",function()
    if GameRules:State_Get()~=DOTA_GAMERULES_STATE_HERO_SELECTION then return end
    if PlayerResource:GetPlayerCountForTeam(good)~=1 then return end
    for id=0,23 do
     if PlayerResource:IsValidPlayerID(id) and PlayerResource:GetTeam(id)==good and not PlayerResource:HasSelectedHero(id) then
      local player=PlayerResource:GetPlayer(id)
      if player then
       print("[Winter] solo timeout, native random pick")
       player:MakeRandomHeroSelection()
      end
     end
    end
   end,48)
  end
  if GameRules:State_Get()==DOTA_GAMERULES_STATE_CUSTOM_GAME_SETUP then
   for id=0,23 do if PlayerResource:IsValidPlayerID(id) then PlayerResource:SetCustomTeamAssignment(id,good) end end
  end
 end,nil)
 mode:SetContextThink("winter_orbits",function()
  if s.phase=="fight" and not GameRules:IsGamePaused() then C.tick(team,GameRules:GetGameTime()) end
  return .033
 end,.2)
 mode:SetContextThink("winter_director",tick,0.25)
end








