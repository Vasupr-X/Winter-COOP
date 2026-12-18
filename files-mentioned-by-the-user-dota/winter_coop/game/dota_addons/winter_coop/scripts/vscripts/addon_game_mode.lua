local C=require("winter.combat")
local H=require("winter.hall")
local G
local R=require("winter.run")
local A=require("winter.arena")
local good,bad=DOTA_TEAM_GOODGUYS,DOTA_TEAM_BADGUYS
local s,team=R.new(),{}
local participants,nextOrder,last=0,0,""
local snow="particles/rain_fx/snow.vpcf"
function Precache(ctx) require("winter.roster").precache(ctx) require("winter.third").precache(ctx) require("winter.second").precache(ctx) require("winter.pack_common").precache(ctx) H.precache(ctx)
 C.precache(ctx) require("winter.wardrobe").precache(ctx)
 PrecacheResource("particle",snow,ctx)
end
local function hud(t,left,alive)
 local trial=R.trials[s.round]
 local secs=math.max(0,math.ceil((s.untilTime or t)-t))
 local revive=0
 for _,at in pairs(s.waiting) do
  local dt=math.max(1,math.ceil(at-t))
  if revive==0 or dt<revive then revive=dt end
 end
 local key=table.concat({revive,s.ready or 0,s.phase,s.round,s.revision or 0,alive,secs,left},":")
 if key==last and t<(s.sync or 0) then return end
 last=key s.sync=t+.25
 for id,m in pairs(G.mods) do G.sync(id,m) end
 for id in pairs(team) do
 local player=PlayerResource:GetPlayer(id)
 if player then CustomGameEventManager:Send_ServerToPlayer(player,"winter_state",{phase=s.phase,round=math.min(s.round,#R.trials),
  title=trial and trial.title or "",lives=R.hearts(s,id),alive=alive,revive=s.waiting[id] and math.max(1,math.ceil(s.waiting[id]-t)) or 0,ready=s.ready or 0,count=participants,returning=s.returning and 1 or 0,seconds=secs,left=left}) end end
end
local function register()
 for id=0,23 do
  if PlayerResource:IsValidPlayerID(id) and PlayerResource:GetTeam(id)==good and not team[id] then
   local h=PlayerResource:GetSelectedHeroEntity(id)
   local player=PlayerResource:GetPlayer(id)
   if h and player and not h:IsNull() and h:IsAlive() then
    team[id]=h participants=participants+1
    G.mods[id]=G.attach(h,A)
    for level=h:GetLevel()+1,R.config.level do h:HeroLevelUp(false) end
    for i=0,5 do local a=h:GetAbilityByIndex(i)
     if a and not a:IsHidden() and a:GetMaxLevel()>0 then a:SetLevel(a:GetMaxLevel()) end
    end
    local buff=h:AddNewModifier(h,nil,"modifier_wc_vigor",{})
    buff:SetStackCount(R.config.hp) h:CalculateStatBonus(true)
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
 local goodPartners,msg=pcall(require("winter.partners").tick,A,participants,s.phase,t)
 if not goodPartners and msg~=s.partnerError then print("[WC] ERROR partners "..tostring(msg)) s.partnerError=msg end
 if participants==0 then return 0.25 end
 if s.phase=="lobby" then s.ready=H.tick(team,participants,t) if H.open then s.phase="prepare" s.untilTime=t+R.config.prepare end hud(t,0,participants) return 0.1 end
 local alive=0
 for id,h in pairs(team) do
  if not h:IsAlive() and not h:IsReincarnating() then
   if not s.dead[id] then
    h.deathPlace=h:GetAbsOrigin() R.down(s,id,t) s.revision=(s.revision or 0)+1
    print("[Winter] down "..id.." lives="..R.hearts(s,id))
   end
   if s.waiting[id] and t>=s.waiting[id] then
    h:RespawnHero(false,false)
    if h:IsAlive() then print("[Winter] revived "..id) end
   end
  end
  if h:IsAlive() or h:IsReincarnating() then
   if h:IsAlive() and s.dead[id] and h.deathPlace then FindClearSpaceForUnit(h,h.deathPlace,true) h:SetHealth(h:GetMaxHealth()) h:SetMana(h:GetMaxMana()) h.deathPlace=nil end
   R.up(s,id) alive=alive+1
  end
 end
 local left=0
 if R.wipe(s,alive) then s.phase="lost"
 elseif s.phase=="fight" then
  A.update(team,t)
  local trial=R.trials[s.round]
  if not s.captain and t>=s.captainTime then A.queue(trial,1,3,team,t,trial.captain) s.captain=true end
  left=A.step(team,t>=nextOrder)
  if t>=nextOrder then nextOrder=t+0.8 end
  local cfg=R.config
  if t>=s.nextWave and left+#A.pending<cfg.cap then
   local n=math.min(cfg.reinforce+participants+math.floor(s.wave/2),cfg.cap-left-#A.pending)
   s.wave=s.wave+1
   A.queue(trial,n,s.wave,team,t)
   s.nextWave=t+math.max(cfg.minInterval,cfg.interval-s.wave)
  end
  s.returning=t>=s.untilTime
  local home=0
  for _,h in pairs(team) do
   if h:IsAlive() and s.returning and (h:GetAbsOrigin()-A.center):Length2D()<=cfg.safeRadius then
    home=home+1
    h:AddNewModifier(h,nil,"modifier_invulnerable",{duration=0.35})
   end
  end
  if s.returning and home==alive and alive>0 then
   s.returning=false
   A.clear() R.advance(s,t)
   for id,h in pairs(team) do
    if not h:IsAlive() then h:RespawnHero(false,false) R.up(s,id) end
    h:ModifyGold(R.config.reward,true,DOTA_ModifyGold_Unspecified)
    require("winter.roster").settle(h,id,s)
   end
  end
 elseif s.phase=="rest" and t<s.untilTime then
  local used={} local count=0
  for _,h in pairs(team) do
   h:AddNewModifier(h,nil,"modifier_wc_rest",{duration=.35})
   for i,p in ipairs(H.pads) do if not used[i] and (h:GetAbsOrigin()-p.v):Length2D()<114 then used[i]=true count=count+1 break end end
   for i=0,h:GetAbilityCount()-1 do
    local a=h:GetAbilityByIndex(i)
    if a and a:GetCooldownTimeRemaining()>0 then a:StartCooldown(a:GetCooldownTimeRemaining()+math.max(0,t-(s.restTick or t))) end
   end
  end
  s.restTick=t
  if count>=participants then s.untilTime=t end
 elseif t>=s.untilTime and alive>0 then
  s.restTick=nil s.captain=false s.captainTime=t+C.cfg.captainAt
  for _,mod in pairs(G.mods) do
   if mod.kind=="bounty_hunter" then require("winter.hunter").reset(mod) end
  end
  A.start(R.trials[s.round],participants,team,t)
  s.untilTime=t+R.config.duration s.nextWave=t+R.config.interval s.wave=0
  s.phase="fight" left=#A.foes
 end
 if s.phase=="won" or s.phase=="lost" then
  for _,mod in pairs(G.mods) do require("winter.second").cleanup(mod,"cleanup") end
  A.clear() s.finish=t+5 print("[Winter] "..s.phase)
 end
 hud(t,left,alive)
 return 0.2
end
function Activate()
 C.init() R.test()
 for _,name in ipairs({"modifier_winter_gifts","modifier_winter_mind","modifier_winter_mute"}) do
  LinkLuaModifier(name,LUA_MODIFIER_MOTION_NONE)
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
 G.init(s,team) require("winter.dev")(s,team,A,G,R,H)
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
 if require("winter.more_cfg").testShop then GameRules:SetUseUniversalShopMode(true) end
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








