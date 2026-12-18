local G
local R=require("winter.run")
local A=require("winter.arena")
local good,bad=DOTA_TEAM_GOODGUYS,DOTA_TEAM_BADGUYS
local s,team=R.new(),{}
local participants,nextOrder,last=0,0,""
local snow="particles/rain_fx/snow.vpcf"
function Precache(ctx)
 for _,n in ipairs({"wolf","snow","ice"}) do PrecacheUnitByNameSync("npc_winter_"..n,ctx) end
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
 local key=table.concat({revive,s.phase,s.round,s.lives,alive,secs,left},":")
 if key==last and t<(s.sync or 0) then return end
 last=key s.sync=t+2
 for id,m in pairs(G.mods) do G.sync(id,m) end
 CustomGameEventManager:Send_ServerToAllClients("winter_state",{phase=s.phase,round=math.min(s.round,#R.trials),
  title=trial and trial.title or "",lives=s.lives,alive=alive,revive=revive,count=participants,seconds=secs,left=left})
end
local function register()
 for id=0,23 do
  if PlayerResource:IsValidPlayerID(id) and PlayerResource:GetTeam(id)==good and not team[id] then
   local h=PlayerResource:GetSelectedHeroEntity(id)
   local player=PlayerResource:GetPlayer(id)
   if h and player and not h:IsNull() and h:IsAlive() then
    team[id]=h participants=participants+1
    G.mods[id]=G.attach(h,A)
    for level=h:GetLevel()+1,6 do h:HeroLevelUp(false) end
    A.place(h,id)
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
 if not A.center then A.init() A.clear() end
 register()
 if participants==0 then return 0.25 end
 if s.phase=="lobby" then hud(t,0,participants) return 0.25 end
 local alive=0
 for id,h in pairs(team) do
  if not h:IsAlive() and not h:IsReincarnating() then
   if not s.dead[id] then
    R.down(s,id,t)
    print("[Winter] down "..id.." lives="..s.lives)
   end
   if s.waiting[id] and t>=s.waiting[id] then
    h:RespawnHero(false,false)
    if h:IsAlive() then print("[Winter] revived "..id) end
   end
  end
  if h:IsAlive() or h:IsReincarnating() then
   if h:IsAlive() and s.dead[id] then A.place(h,id) end
   R.up(s,id) alive=alive+1
  end
 end
 local left=0
 if R.wipe(s,alive) then s.phase="lost"
 elseif s.phase=="fight" then
  left=A.step(team,t>=nextOrder)
  if t>=nextOrder then nextOrder=t+0.8 end
  if left==0 and alive>0 then
   A.clear() R.advance(s,t)
   if s.phase=="rest" then
    for id,h in pairs(team) do if h:IsAlive() then A.place(h,id) end end
   end
  end
 elseif t>=s.untilTime and alive>0 then
  A.start(R.trials[s.round],participants)
  s.phase="fight" left=#A.foes
 end
 if s.phase=="won" or s.phase=="lost" then
  A.clear() s.finish=t+5 print("[Winter] "..s.phase)
 end
 hud(t,left,alive)
 return 0.2
end
function Activate()
 R.test()
 for _,name in ipairs({"modifier_winter_gifts","modifier_winter_mind","modifier_winter_mute"}) do
  LinkLuaModifier(name,LUA_MODIFIER_MOTION_NONE)
 end
 G=require("winter.gifts")
 G.init(s,team)
 local ok,err=pcall(require("winter.check_gifts"))
 if not ok then print("[Winter] gift test failed "..tostring(err)) end
 s.phase="lobby"
 local function start(id)
  if s.phase=="lobby" and team[id] then
   s.phase="prepare" s.untilTime=GameRules:GetGameTime()+12
   print("[Winter] start by "..id)
  end
 end
 CustomGameEventManager:RegisterListener("winter_start",function(_,args) start(args.PlayerID) end)
 ListenToGameEvent("player_chat",function(ev) if ev.text=="-start" then start(ev.playerid) end end,nil)
 print("[Winter] 0.2 team life and trial tests passed")
 local mode=GameRules:GetGameModeEntity()
 GameRules:SetCustomGameTeamMaxPlayers(good,4)
 GameRules:SetCustomGameTeamMaxPlayers(bad,0)
 GameRules:SetHeroRespawnEnabled(false)
 GameRules:SetCustomGameSetupTimeout(8)
 GameRules:SetHeroSelectionTime(50)
 GameRules:SetStrategyTime(0)
 GameRules:SetPreGameTime(0)
 GameRules:SetShowcaseTime(0)
 GameRules:SetGoldPerTick(0)
 if mode.SetBuybackEnabled then mode:SetBuybackEnabled(false) end
 mode:SetDaynightCycleDisabled(true)
 GameRules:SetTimeOfDay(0.5)
 mode:SetFogOfWarDisabled(true)
 if mode.SetCreepSpawningEnabled then mode:SetCreepSpawningEnabled(false) end
 if not Entities:FindByClassname(nil,"ent_dota_game_events") then
  SpawnEntityFromTableSynchronous("ent_dota_game_events",{origin=Vector(0,0,128)})
 end
 for i=1,4 do
  SpawnEntityFromTableSynchronous("info_player_start_goodguys",{origin=Vector(128*i-320,-350,256),TeamNum=good})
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
 mode:SetContextThink("winter_director",tick,0.25)
end







