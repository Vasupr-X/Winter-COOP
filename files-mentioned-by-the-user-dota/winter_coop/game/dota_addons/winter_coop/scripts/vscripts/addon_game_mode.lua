local C=require("winter.combat")
local H=require("winter.hall")
local G
local R=require("winter.run")
local A=require("winter.arena")
local Mode=require("winter.mode_cfg")
local Commons=require("winter.common_gifts")
local Campaign=require("winter.progression")
local Evac=require("winter.evacuation")
local OldYear=require("winter.old_year")
local ArenaCfg=require("winter.arena_cfg")
local Economy=require("winter.economy")
local Snowflakes=require("winter.snowflakes")
local NPCs=require("winter.npcs")
local Duels=require("winter.duels")
local UISync=require("winter.ui_sync")
local RosterMod=nil
local IoR7Mod=nil
local filterErrAt={}
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or type(pid)~="number" or pid<0 then return 0 end
 if not Snowflakes or type(Snowflakes.getStat)~="function" then return 0 end
 local okV,val=pcall(Snowflakes.getStat,pid,key,h)
 return (okV and type(val)=="number") and val or 0
end
local function logFilterError(tag,err)
 local now=(GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
 if not filterErrAt[tag] or (now-filterErrAt[tag])>=5.0 then
  filterErrAt[tag]=now
  print("[WC] ERROR "..tag.." "..tostring(err))
 end
end
local Encounters=require("winter.encounters.manager").new()
local good,bad=DOTA_TEAM_GOODGUYS,DOTA_TEAM_BADGUYS
local s,team=R.new(),{}
local function applyLycanWolfSnowflakes(u)
 if not u or (u.IsNull and u:IsNull()) or (u.IsAlive and not u:IsAlive()) or u.wcGhost then return true end
 if u.GetTeamNumber and u:GetTeamNumber()~=good then return true end
 local owner=u.GetOwnerEntity and u:GetOwnerEntity()
 if not owner or (owner.IsNull and owner:IsNull()) or (owner.IsRealHero and not owner:IsRealHero()) then
  local pid=u.GetPlayerOwnerID and u:GetPlayerOwnerID()
  if type(pid)=="number" and pid>=0 then
   owner=team[pid] or (PlayerResource and PlayerResource.GetSelectedHeroEntity and PlayerResource:GetSelectedHeroEntity(pid))
  end
 end
 if not owner or (owner.IsNull and owner:IsNull()) then return false end
 local hp=sfStat(owner,"lycan_1")
 local dmg=sfStat(owner,"lycan_2")
 if (hp>0 or dmg>0) and u.AddNewModifier then
  local mod=u:AddNewModifier(owner,nil,"modifier_wc_lycan_wolf_bonus",{duration=-1,hp=hp,dmg=dmg})
  if mod and u.SetHealth and u.GetMaxHealth then u:SetHealth(u:GetMaxHealth()) end
 end
 return true
end
local participants,nextOrder,last=0,0,""
local snow="particles/rain_fx/snow.vpcf"
function Precache(ctx) require("winter.roster").precache(ctx) require("winter.third").precache(ctx) require("winter.second").precache(ctx) require("winter.pack_common").precache(ctx) H.precache(ctx)
 C.precache(ctx) require("winter.wardrobe").precache(ctx) require("winter.encounters.pack_all").precache(ctx) require("winter.bosses.ogre_duo").precache(ctx) require("winter.bosses.treant").precache(ctx) require("winter.bosses.pack_extra").precache(ctx) require("winter.brewmaster_cyclic").precache(ctx) Evac.precache(ctx) OldYear.precache(ctx)
 PrecacheResource("particle",snow,ctx)
 for _,unit in ipairs({"npc_dota_hero_pudge","npc_dota_earth_spirit_stone","npc_dota_warlock_golem_2"}) do
  PrecacheUnitByNameSync(unit,ctx)
 end
 local rosterPre=require("winter.roster")
 if rosterPre.modules and rosterPre.modules.faceless_void and rosterPre.modules.faceless_void.precache then
  rosterPre.modules.faceless_void.precache(ctx)
 end
 require("winter.ai.mirror_copies").precache(ctx)
 for _,heroSfx in ipairs({"brewmaster","hoodwink","invoker","monkey_king","slardar","spirit_breaker","puck","silencer"}) do
  PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_"..heroSfx..".vsndevts",ctx)
 end
 -- Authentic Walrus Punch / Walrus Kick impact VFX (game_sounds_tusk.vsndevts is already precached in winter/second.lua).
 -- UNVERIFIED_L3: CP layouts and exact sound event names pending local VPK/.vsndevts & L4 check.
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_walruspunch_tgt.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_tusk/tusk_walruskick_tgt.vpcf",ctx)
end
local function spendGoldSafe(h,amount)
 local cost=math.max(0,math.floor(tonumber(amount) or 0))
 if cost<=0 or not h or (h.IsNull and h:IsNull()) then return 0 end
 local have=h.GetGold and h:GetGold() or 0
 local loss=math.min(have,cost)
 if loss<=0 then return 0 end
 local reason=rawget(_G,"DOTA_ModifyGold_PurchaseItem") or DOTA_ModifyGold_Unspecified or 0
 if h.SpendGold then h:SpendGold(loss,reason)
 elseif h.ModifyGold then h:ModifyGold(-loss,false,reason) end
 return loss
end
local function buildHeroCtx(id,h)
 local pGifts={}
 local mod=G and G.mods and G.mods[id]
 if mod and mod.on then
  for i=1,4 do if mod.on[i]==1 then pGifts[i]=true end end
 end
 local cGifts={}
 local cState=Commons and Commons.playerState and Commons.playerState[id]
 if cState and cState.active then
  for k,v in pairs(cState.active) do if v then cGifts[k]=true end end
 end
 local ownedRecipes={}
 if h and type(h.GetItemInSlot)=="function" and Economy and Economy.COMPONENTS then
  local compById={}
  for _,comp in ipairs(Economy.COMPONENTS) do compById[comp.id]=comp end
  for slot=0,14 do
   local it=h:GetItemInSlot(slot)
   if it and (not it.IsNull or not it:IsNull()) then
    local nm=(it.GetAbilityName and it:GetAbilityName()) or (it.GetName and it:GetName()) or it.name
    local comp=nm and compById[nm]
    if comp and comp.recipes then
     for _,rName in ipairs(comp.recipes) do ownedRecipes[rName]=true end
    end
   end
  end
 end
 local ownsShard=UISync.heroHasShard(h)
 local ownsScepter=UISync.heroHasScepter(h)
 return {
  hero=(h and h.GetUnitName and h:GetUnitName():gsub("^npc_dota_hero_","")) or "",
  ownsShard=ownsShard,
  ownsScepter=ownsScepter,
  personalGifts=pGifts,
  commonGifts=cGifts,
  heroEntity=h,
 },ownedRecipes
end
local function reconcilePlayerInventory(id,opts)
 local numId=tonumber(id)
 if not numId or numId<0 then return end
 local h=team[numId]
 if h and not h:IsNull() and Snowflakes and Snowflakes.reconcileInventory then
  local recOpts
  if type(opts)=="table" then
   recOpts={
    allowCombine=(opts.allowCombine==true),
    itemName=opts.itemName,
    combinedItemName=opts.combinedItemName,
    onlyUids=opts.onlyUids,
   }
  elseif type(opts)=="string" then
   recOpts={allowCombine=false,itemName=opts}
  else
   recOpts={allowCombine=false}
  end
  local ok,err=pcall(Snowflakes.reconcileInventory,numId,h,recOpts)
  if not ok then print("[WC] WARN reconcilePlayerInventory "..tostring(err)) end
 end
end
local function refreshRestShops()
 local ok,err=pcall(function()
  for id,h in pairs(team) do
   if h and not h:IsNull() then
    reconcilePlayerInventory(id,{allowCombine=false})
    local okShop,shopErr=pcall(function()
     local heroCtx,ownedRecipes=buildHeroCtx(id,h)
     Economy.generateShop(id,s.act or 1,heroCtx,ownedRecipes,nil,h,NPCs.state)
    end)
    if not okShop then print("[WC] WARN refreshRestShops player="..tostring(id).." "..tostring(shopErr)) end
    local okFlake,flakeErr=pcall(Snowflakes.applyToHero,id,h)
    if not okFlake then print("[WC] WARN refreshRestShops applyToHero player="..tostring(id).." "..tostring(flakeErr)) end
   end
  end
  pcall(UISync.syncAll)
 end)
 if not ok then print("[WC] WARN refreshRestShops "..tostring(err)) end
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
 for id in pairs(team) do reconcilePlayerInventory(id) end
 for id,m in pairs(G.mods) do G.sync(id,m) end
 pcall(UISync.syncAll)
 for id in pairs(team) do
 local player=PlayerResource:GetPlayer(id)
 if player then CustomGameEventManager:Send_ServerToPlayer(player,"winter_state",{phase=s.phase,test=Mode.cfg().testCommands and 1 or 0,round=s.round,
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
    pcall(Snowflakes.applyToHero,id,h)
    if not Mode.cfg().testCommands and h.SetGold then
     h:SetGold(Economy.CFG.startingGold,false)
    end
    if H.open then A.place(h,id) else H.spawn(h,id,participants) end
    if Mode.cfg().universalShop and not (Economy.shops and Economy.shops[id]) then
     local okShop,shopErr=pcall(function()
      local heroCtx,ownedRecipes=buildHeroCtx(id,h)
      Economy.generateShop(id,s.act or 1,heroCtx,ownedRecipes,nil,h,NPCs.state)
     end)
     if not okShop then print("[WC] WARN register generateShop player="..tostring(id).." "..tostring(shopErr)) end
    end
    pcall(UISync.syncAll)
    local fx=ParticleManager:CreateParticleForPlayer(snow,PATTACH_ABSORIGIN_FOLLOW,h,PlayerResource:GetPlayer(id))
    ParticleManager:ReleaseParticleIndex(fx)
    print("[Winter] joined "..id.." "..h:GetUnitName())
   end
  end
 end
end
local function advanceCampaign(t,failed)
 local results={}
 for id in pairs(team) do results[id]={hearts=R.hearts(s,id)} end
 local stage,reward=Campaign.advanceStage(failed and 0 or s.lastStars,s.killRatio,results,failed,{teamHeroDeaths=s.fightHeroDeaths or 0})
 if not failed and type(reward)=="table" and reward.payouts then
  for id,gold in pairs(reward.payouts) do
   if team[id] and not team[id]:IsNull() then
    team[id]:ModifyGold(gold,true,DOTA_ModifyGold_Unspecified)
   end
  end
 end
 s.lastStars=nil
 s.killRatio=nil
 s.act=Campaign.state.act
 s.round=Campaign.state.stageIndex
 s.normalCount=Campaign.state.normalIndex or 0
 if failed and reward=="campaign_failed" then
  s.phase="lost"
 else
  s.phase=stage and "rest" or "won"
 end
 s.untilTime=t+R.config.rest
 s.restTick=nil
 return stage
end

local function tickOldYear(t)
 pcall(function()
  if A.center then OldYear.ensureSpawned(A.center) end
  OldYear.tick(t)
 end)
end

local function tick()
 if GameRules:State_Get()>=DOTA_GAMERULES_STATE_POST_GAME then return end
 if GameRules:IsGamePaused() or GameRules:State_Get()<DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then return 0.25 end
 local t=GameRules:GetGameTime()
 if s.finish then
  if t>=s.finish then GameRules:SetGameWinner(s.phase=="won" and good or bad) return end
  return 0.2
 end
 if not A.center then
  A.init() A.clear() H.init()
  if Encounters and Encounters.world and Encounters.world.setDoorPositions and Evac and Evac.getSafeRoomPositions then
   Encounters.world:setDoorPositions(Evac.getSafeRoomPositions(A.center))
  end
  pcall(H.spawnMerchants)
  if Mode.isTest() then
   pcall(H.spawnRestNpcs,"test")
  end
 end
 register()
 if Mode.cfg().dummy or Mode.cfg().partners then
  local goodPartners,msg=pcall(require("winter.partners").tick,A,participants,s.phase,t)
  if not goodPartners and msg~=s.partnerError then print("[WC] ERROR partners "..tostring(msg)) s.partnerError=msg end
 end
 if participants==0 then return 0.25 end
 pcall(NPCs.tickTrials,t)
 if Duels.state.active then
  Duels.tick(team,t)
  if not Duels.state.active then
   if s.tournament then
    s.tournament=nil
    if Duels.state.aborted then
     print("[WC] duel tournament aborted (invalid/missing participant); advancing campaign to rest phase")
     advanceCampaign(t,false)
    else
     advanceCampaign(t,false)
    end
   end
   for _,hero in pairs(team) do
    if hero and (not hero.IsNull or not hero:IsNull()) and not hero:IsAlive() then
     hero.deathPlace=nil
     hero:RespawnHero(false,false)
    end
   end
   if s.phase=="rest" then refreshRestShops() end
  end
  hud(t,0,participants)
  tickOldYear(t)
  return 0.1
 end
 if s.phase=="lobby" then s.ready=H.tick(team,participants,t) if H.open then Campaign.buildCampaign() s.campaign=true s.phase="prepare" s.untilTime=t+R.config.prepare end hud(t,0,participants) tickOldYear(t) return 0.1 end
 local alive=0
 for id,h in pairs(team) do
  if h and (not h.IsNull or not h:IsNull()) then
  if not h:IsAlive() and not h:IsReincarnating() then
   if not s.dead[id] then
    local room=s.returning and Evac.state.safeRoom
    h.deathPlace=room and Vector(room.pos.x,room.pos.y,room.pos.z) or h.deathPlace or h:GetAbsOrigin()
    if s.phase=="fight" then
     Commons.onDeath(team,id)
     pcall(NPCs.yaykinOnHeroDeath,id,h)
    end
    R.down(s,id,t) s.revision=(s.revision or 0)+1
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
 end
 local left=0
 if s.phase=="test_idle" then hud(t,0,alive) tickOldYear(t) return 0.1
 elseif s.testBoss and R.wipe(s,alive) then
  Encounters:abort("test_wipe")
  s.phase="test_idle" s.testBoss=nil s.untilTime=nil
  hud(t,0,alive) tickOldYear(t) return 0.1
 elseif s.phase=="fight" and R.wipe(s,alive) then
  local ids={}
  for id in pairs(team) do ids[#ids+1]=id end
  local isFinalStage=s.campaign and Campaign.isFinalBossStage(Campaign.currentStage())
  local rescued=false
  if isFinalStage then
   -- Owner R8 ruling: emergency team wipe rescue (1/run) does NOT apply in the Mirror Copies final;
   -- normal individual hearts still work via R.down/s.waiting, and a full wipe ends the run in defeat.
   rescued=false
   s.phase="lost"
  else
   rescued=R.handleWipe(s,ids)
  end
  Evac.cleanup("wipe")
  pcall(Commons.clearCombatEffects)
  s.returning=false
  Encounters:abort("wipe")
  if rescued then
   for id,h in pairs(team) do
    if h and (not h.IsNull or not h:IsNull()) then
     local cost=Economy.CFG.heartCost
     spendGoldSafe(h,cost)
     h.deathPlace=nil
     h:RespawnHero(false,false)
     local pad=H.pads and H.pads[id%4+1]
     if pad and pad.v then FindClearSpaceForUnit(h,pad.v,true) end
     pcall(function() require("winter.roster").settle(h,id,s) end)
    end
   end
   if s.campaign then advanceCampaign(t,true) else s.phase="test_idle" end
  elseif s.campaign then
   Campaign.state.active=false
   Campaign.state.failed=true
  end
  if rescued then
   if s.phase=="rest" then
    refreshRestShops()
    if not Mode.isTest() then
     local stageNpcs=(NPCs.state and NPCs.state.activeRestNpcs and #NPCs.state.activeRestNpcs>0) and NPCs.state.activeRestNpcs or NPCs.getRestNpcsForStage(Campaign.state.normalIndex or s.round or 1,s.act or 1)
     pcall(H.spawnRestNpcs,"game","bottom",stageNpcs)
     local hasMaster=false
     for _,nId in ipairs(stageNpcs or {}) do
      if nId=="master" then hasMaster=true break end
     end
     if hasMaster then
      for id,h in pairs(team) do
       if h and not h:IsNull() then pcall(NPCs.claimMasterEscrow,id,h) end
      end
     end
    end
   end
  end
 elseif s.phase=="fight" then
  Encounters:update(t)
  left=Encounters:stepEnemies(team,t>=nextOrder)
  if t>=nextOrder then nextOrder=t+0.8 end
  local cfg=R.config
  local bossCleared=Encounters:isBossFight() and Encounters:isComplete()
  local evacNow=not Encounters:isBossFight() and t>=s.untilTime
  if evacNow and not s.returning then
   Encounters:cancelReinforcements()
   s.returning=true
   Evac.start({center=A.center,now=t,director=Encounters:getController(),world=Encounters:getWorldSnapshot(false),team=team,runState=s,runModule=R})
  end
  local allSafe=false
  if s.returning then
   allSafe=Evac.tick(team,s,R,t)
  end
  if bossCleared or (s.returning and allSafe) then
   local lastSafeRoomId=(Evac.state and Evac.state.safeRoomId) or "left"
   s.returning=false
   Evac.cleanup("cleared")
   Commons.onFightEnd(team)
   Encounters:finish(bossCleared and "boss_defeated" or "cleared")
   if s.testBoss then
    s.phase="test_idle" s.testBoss=nil s.untilTime=nil
    hud(t,0,alive) tickOldYear(t) return 0.1
   end
   local downs=Encounters.world and Encounters.world.counters and Encounters.world.counters.heroDowns or 0
   local stars=downs==0 and 3 or (downs<=1 and 2 or (downs<=3 and 1 or 0))
   local wasBoss=bossCleared==true
   local cnt=Encounters.world and Encounters.world.counters
   if wasBoss then
    s.killRatio=1.0
   elseif cnt and (cnt.spawned or 0)>0 then
    s.killRatio=math.max(0,math.min(1,(cnt.kills or 0)/cnt.spawned))
   end
   R.recordStars(s,stars)
   if s.campaign then advanceCampaign(t,false) else s.phase="test_idle" end
   if s.phase~="won" then
    pcall(NPCs.ogreOnFightComplete)
    if not s.campaign then
     pcall(NPCs.timberOnFightComplete)
     pcall(NPCs.oracleOnFightComplete)
    end
    for id,h in pairs(team) do
     if h and (not h.IsNull or not h:IsNull()) then
     if not h:IsAlive() then h.deathPlace=nil h:RespawnHero(false,false) R.up(s,id) end
     reconcilePlayerInventory(id)
     local yDelta=NPCs.yaykinSettle(id,wasBoss,h)
     if yDelta and yDelta>0 then
      h:ModifyGold(yDelta,true,DOTA_ModifyGold_Unspecified)
     elseif yDelta and yDelta<0 and h.GetGold then
      spendGoldSafe(h,-yDelta)
     end
     pcall(NPCs.yaykinOnFightComplete,id,h)
     pcall(NPCs.syncHeroNpcModifiers,id,h)
     if wasBoss and Commons.has(id,"heritage") and Commons.grantHeritageCharge then
      pcall(Commons.grantHeritageCharge,id,1)
     end
     local card,hit=NPCs.oracleResolve(id,stars)
     if hit and card then pcall(NPCs.applyOracleCard,id,h,card,s,R,{deferToNextShop=true}) end
     local okShop,shopErr=pcall(function()
      local heroCtx,ownedRecipes=buildHeroCtx(id,h)
      Economy.generateShop(id,s.act or 1,heroCtx,ownedRecipes,nil,h,NPCs.state)
     end)
     if not okShop then print("[WC] WARN generateShop player="..tostring(id).." "..tostring(shopErr)) end
     pcall(Snowflakes.applyToHero,id,h)
     require("winter.roster").settle(h,id,s)
     end
    end
    if not Mode.isTest() and s.phase=="rest" then
     local stageNpcs=(NPCs.state and NPCs.state.activeRestNpcs and #NPCs.state.activeRestNpcs>0) and NPCs.state.activeRestNpcs or NPCs.getRestNpcsForStage(Campaign.state.normalIndex or s.round or 1,s.act or 1)
     pcall(H.spawnRestNpcs,"game",lastSafeRoomId,stageNpcs)
     local hasMaster=false
     for _,nId in ipairs(stageNpcs or {}) do
      if nId=="master" then hasMaster=true break end
     end
     if hasMaster then
      for id,h in pairs(team) do
       if h and not h:IsNull() then pcall(NPCs.claimMasterEscrow,id,h) end
      end
     end
    end
    pcall(UISync.syncAll)
   end
  end
 elseif s.phase=="rest" and t<s.untilTime then
  local used={} local count=0
  for _,h in pairs(team) do
   if h and (not h.IsNull or not h:IsNull()) then
   if Mode.cfg().freezeRest then
    h:AddNewModifier(h,nil,"modifier_wc_rest",{duration=.35})
   end
   for i,p in ipairs(H.pads) do if not used[i] and (h:GetAbsOrigin()-p.v):Length2D()<114 then used[i]=true count=count+1 break end end
   if Mode.cfg().freezeRest then
    local restDt=math.max(0,t-(s.restTick or t))
    for i=0,h:GetAbilityCount()-1 do
     local a=h:GetAbilityByIndex(i)
     if a and a:GetCooldownTimeRemaining()>0 then a:StartCooldown(a:GetCooldownTimeRemaining()+restDt) end
    end
    local pid=h.GetPlayerOwnerID and h:GetPlayerOwnerID()
    local bm=pid~=nil and G and G.mods and G.mods[pid]
    if bm and bm.brewCycleCdUntil and bm.brewCycleCdUntil>t then bm.brewCycleCdUntil=bm.brewCycleCdUntil+restDt end
    if bm and bm.brewAt and bm.brewAt>t then bm.brewAt=bm.brewAt+restDt end
   end
   end
  end
  s.restTick=t
  if count>=participants then s.untilTime=t end
 elseif t>=s.untilTime and alive>0 then
  s.restTick=nil s.captain=false s.captainTime=t+C.cfg.captainAt
  for _,mod in pairs(G.mods) do
   if mod.kind=="bounty_hunter" then require("winter.hunter").reset(mod) end
  end
  local stage=s.campaign and Campaign.currentStage()
  if stage and stage.kind=="minigame" then
   -- Keep the intermission until the dedicated minigame is available, then give Act II rest/shop refresh.
   advanceCampaign(t,false)
   refreshRestShops()
   return 0.1
  end
  if stage and stage.kind=="duels" then
   pcall(NPCs.cleanupAllTrials)
   if not Mode.isTest() then pcall(H.cleanupRestNpcs) end
   local tournament=Duels.start(team,t,A.center)
   if tournament.active then s.tournament=true else advanceCampaign(t,false) end
   return 0.1
  end
  R.resetFightDeaths(s)
  if s.campaign and Campaign.state then s.normalCount=Campaign.state.normalIndex or 0 end
  local enc=Encounters:start(stage and stage.encounterId or R.trials[s.round],participants,t)
  pcall(NPCs.cleanupAllTrials)
  if not Mode.isTest() then pcall(H.cleanupRestNpcs) end
  pcall(Commons.onFightStart,team)
  s.untilTime=enc and enc.endsAt or (t+R.config.duration) s.nextWave=t+R.config.interval s.wave=0
  s.phase="fight" left=#A.foes
 end
 if s.phase=="won" or s.phase=="lost" then
  Evac.cleanup(s.phase)
  for _,mod in pairs(G.mods) do
   pcall(function() require("winter.second").cleanup(mod,"cleanup") end)
   pcall(function() require("winter.third").cleanup(mod) end)
   pcall(function() require("winter.pack").cleanup(mod) end)
   pcall(function() require("winter.roster").call(mod,"cleanup") end)
  end
  Encounters:abort(s.phase) s.finish=t+5 print("[Winter] "..s.phase)
 end
 hud(t,left,alive)
 tickOldYear(t)
 return 0.2
end
function Activate()
 local lmOk,lmErr=pcall(function()
  require("winter.link_modifiers").registerAll()
 end)
 if not lmOk then print("[WC] ERROR Activate link_modifiers "..tostring(lmErr)) end
 if ArenaCfg and ArenaCfg.detectFromMap then
  local detected = ArenaCfg.detectFromMap()
  print("[Winter] ArenaCfg profile=" .. tostring(detected))
 end
 C.init() R.test() Mode.test() Evac.init() OldYear.init()
 if Evac.setHooks then
  Evac.setHooks({
   onEvacStart=function(opts) OldYear.onEvacuationStart(opts) end,
   onEvacCleanup=function(opts) OldYear.onEvacuationEnd(opts) end,
  })
 end
 Encounters:bind({arena=A,combat=C,run=R,runState=s,team=team})
 Encounters.world:setDoorPositions(Evac.getSafeRoomPositions(A.center))
 GameRules.WinterEncounters=Encounters
 local encOk,encErr=pcall(function() return require("winter.encounters.check_encounters")() end)
 if not encOk then print("[WC] ERROR encounter self-test "..tostring(encErr)) end
 require("winter.bosses.treant").init()
 require("winter.bosses.pack_extra").init()
 require("winter.ai.mirror_copies").init()
 local BossAI=require("winter.ai.boss_ai").new()
 local dir=Encounters:useAIDirector(true)
 dir:setBossAI(BossAI)
 local treantOk,treantErr=pcall(function() return require("winter.bosses.check_treant")() end)
 if not treantOk then print("[WC] ERROR treant boss self-test "..tostring(treantErr)) end
 ListenToGameEvent("entity_hurt",function(e)
  local ok,err=pcall(function()
   local u=e and e.entindex_killed and EntIndexToHScript(e.entindex_killed)
   if not u or u:IsNull() then return end
   local atk=e.entindex_attacker and EntIndexToHScript(e.entindex_attacker)
   local inf=e.entindex_inflictor and EntIndexToHScript(e.entindex_inflictor)
   local infName=inf and not inf:IsNull() and inf:GetAbilityName() or nil
   if u:IsRealHero() and u:GetTeamNumber()==good then
    Encounters.world:recordHeroDamage(u:entindex(),e.damage or 0,atk,infName,u:GetMaxHealth())
    if s.phase=="fight" then pcall(Commons.onHeroDamaged,u:GetPlayerOwnerID(),u,GameRules:GetGameTime()) end
   elseif NPCs.state.phoenix and u==NPCs.state.phoenix.eggUnit then
    if not atk or atk:IsNull() or not atk.GetTeamNumber or atk:GetTeamNumber()~=good then
     pcall(NPCs.onPhoenixEggAttacked)
    end
   elseif NPCs.state.ogreTrial and NPCs.state.ogreTrial.active and u==H.getNpcUnit("ogre_magi") then
    local atkPid=(atk and not atk:IsNull() and atk.GetPlayerOwnerID and atk:GetPlayerOwnerID()) or -1
    if type(atkPid)=="number" and atkPid>=0 and inf~=nil and not (inf.IsNull and inf:IsNull()) then
     pcall(NPCs.ogreRollMulticast,atkPid,nil,nil,u)
    end
   elseif u.winterFoe then
    Encounters.world:recordUnitDamage(u,e.damage or 0,atk,infName)
   end
  end)
  if not ok then print("[WC] WARN entity_hurt "..tostring(err)) end
 end,nil)
 ListenToGameEvent("entity_killed",function(e)
  local ok,err=pcall(function()
   local u=e and e.entindex_killed and EntIndexToHScript(e.entindex_killed)
   if not u or u:IsNull() then return end
   if u.wcTimberTreeIdx then
    pcall(NPCs.chopTimberTree,u.wcTimberTreeIdx)
    return
   end
   if not u.winterFoe then return end
   local atk=e.entindex_attacker and EntIndexToHScript(e.entindex_attacker)
   Encounters.world:recordUnitDeath(u,atk)
   if s.phase=="fight" and atk and not atk:IsNull() and atk.GetPlayerOwnerID then
    local pid=atk:GetPlayerOwnerID()
    local killerHero=pid and team[pid]
    if killerHero and not killerHero:IsNull() and killerHero:IsAlive() then
     if Commons.onHeroKill then
      pcall(Commons.onHeroKill,pid,killerHero,GameRules:GetGameTime())
     end
     local baseGold=(u.GetGoldBounty and tonumber(u:GetGoldBounty())) or 0
     if baseGold>0 and atk==killerHero then
      local foolBonus=NPCs.applyFoolCreepKillBonus(pid,baseGold,killerHero)
      if foolBonus>0 and killerHero.ModifyGold then
       pcall(killerHero.ModifyGold,killerHero,foolBonus,true,DOTA_ModifyGold_Unspecified)
       if EmitSoundOn then pcall(EmitSoundOn,"General.Coins",killerHero) end
       if ParticleManager and ParticleManager.CreateParticle and killerHero.GetAbsOrigin then
        local fx=ParticleManager:CreateParticle("particles/generic_gameplay/lasthit_coins.vpcf",PATTACH_ABSORIGIN_FOLLOW or 1,killerHero)
        if fx then
         ParticleManager:SetParticleControl(fx,0,killerHero:GetAbsOrigin())
         ParticleManager:ReleaseParticleIndex(fx)
        end
       end
      end
     end
    end
   end
  end)
  if not ok then print("[WC] WARN entity_killed "..tostring(err)) end
 end,nil)
 for _,name in ipairs({"modifier_winter_gifts","modifier_winter_mind","modifier_winter_mute"}) do
  LinkLuaModifier(name,name,LUA_MODIFIER_MOTION_NONE)
 end
 LinkLuaModifier("modifier_wc_boss_cc_immune","winter/modifier_wc_boss_cc_immune",LUA_MODIFIER_MOTION_NONE)
 for _,name in ipairs({"modifier_wc_warcry_bonus","modifier_wc_gods_strength_bonus","modifier_wc_lycan_wolf_bonus","modifier_wc_frost_arrow_slow_bonus"}) do
  LinkLuaModifier(name,"winter/modifier_wc_sf_bonuses",LUA_MODIFIER_MOTION_NONE or 0)
 end
 G=require("winter.gifts")
 require("winter.pack").init(team)
 ListenToGameEvent("npc_spawned",function(e)
  local ok,err=pcall(function()
   local h=e and e.entindex and EntIndexToHScript(e.entindex)
   if not h or h:IsNull() then return end
   if not h:IsRealHero() then
    local uName=h.GetUnitName and h:GetUnitName() or ""
    if uName:find("^npc_dota_lycan_wolf%d+$") and not h.wcGhost and (not h.IsIllusion or not h:IsIllusion()) then
     if not applyLycanWolfSnowflakes(h) then
      local mode=GameRules and GameRules.GetGameModeEntity and GameRules:GetGameModeEntity()
      if mode and mode.SetContextThink then
       mode:SetContextThink(DoUniqueString("wc_wolf_sf"),function() pcall(applyLycanWolfSnowflakes,h) end,0.01)
      end
     end
    end
    return
   end
   if h:IsIllusion() or h:GetTeamNumber()~=good then return end
   local id=h:GetPlayerOwnerID()
   if id and id>=0 and (team[id]==h or PlayerResource:GetSelectedHeroEntity(id)==h) then
    G.prepare(h)
    pcall(NPCs.syncHeroNpcModifiers,id,h)
   end
  end)
  if not ok then print("[WC] WARN npc_spawned "..tostring(err)) end
 end,nil)
 -- C1: reconcile tracked snowflakes on native Dota 2 item purchases and combines.
 -- UNVERIFIED_L3: verify event field names PlayerID/itemname in live engine logs.
 ListenToGameEvent("dota_item_purchased",function(e)
  local ok,err=pcall(function()
   local pid=e and (e.PlayerID or e.player_id)
   reconcilePlayerInventory(pid,{itemName=e and e.itemname,allowCombine=false})
  end)
  if not ok then print("[WC] WARN dota_item_purchased "..tostring(err)) end
 end,nil)
 ListenToGameEvent("dota_item_combined",function(e)
  local ok,err=pcall(function()
   local pid=e and (e.PlayerID or e.player_id)
   reconcilePlayerInventory(pid,{itemName=e and e.itemname,allowCombine=true})
  end)
  if not ok then print("[WC] WARN dota_item_combined "..tostring(err)) end
 end,nil)
 local UISyncRef=require("winter.ui_sync")
 RosterMod=require("winter.roster")
 IoR7Mod=require("winter.io_r7")
 RosterMod.init(s)
 G.init(s,team)
 local uiOk,uiErr=pcall(function()
  UISyncRef.init({runState=s,Run=R,Mode=Mode,Gifts=G,Economy=Economy,Snowflakes=Snowflakes,CommonGifts=Commons,NPCs=NPCs,Progression=Campaign,Roster=RosterMod,Hall=H,team=team})
 end)
 if not uiOk then print("[WC] ERROR initializing UISync "..tostring(uiErr)) end
 local TestTools=require("winter.test_tools").init({runState=s,team=team,arena=A,gifts=G,run=R,hall=H,encounters=Encounters})
 require("winter.encounters.pack_all").init(TestTools)
 require("winter.bosses.ogre_duo").init()
 local poolOk,poolMissing=pcall(function()
  local okPool,missing=Campaign.validateRegistryPool(require("winter.encounters.registry"))
  if not okPool then print("[WC] ERROR missing campaign registry entries: "..table.concat(missing or {},", ")) end
 end)
 if not poolOk then print("[WC] ERROR validating campaign registry pool "..tostring(poolMissing)) end
 for _,provider in ipairs({"winter.hero_polish_test_tools","winter.ai_r6_test_tools"}) do
  local registered,why=pcall(function() require(provider).init(TestTools) end)
  if not registered then print("[WC] ERROR registering "..provider.." "..tostring(why)) end
 end
 local ogreOk,ogreErr=pcall(function() return require("winter.bosses.check_ogre_duo")() end)
 if not ogreOk then print("[WC] ERROR ogre duo self-test "..tostring(ogreErr)) end
 local hpOk,hpErr=pcall(function() return require("winter.check_hero_polish")() end)
 if not hpOk then print("[WC] ERROR hero polish self-test "..tostring(hpErr)) end
 local ttOk,ttErr=pcall(function() return require("winter.check_test_tools")() end)
 if not ttOk then print("[WC] ERROR test tools self-test "..tostring(ttErr)) end
 local mechOk,mechErr=pcall(function() return require("winter.encounters.check_mechanical")() end)
 if not mechOk then print("[WC] ERROR mechanical self-test "..tostring(mechErr)) end
 local allEncOk,allEncErr=pcall(function() return require("winter.encounters.check_all_encounters")() end)
 if not allEncOk then print("[WC] ERROR all encounters self-test "..tostring(allEncErr)) end
 local aiOk,aiErr=pcall(function() return require("winter.check_ai_systems")() end)
 if not aiOk then print("[WC] ERROR ai systems self-test "..tostring(aiErr)) end
 local r6Ok,r6Err=pcall(function() return require("winter.check_r6_systems")() end)
 if not r6Ok then print("[WC] ERROR r6 systems self-test "..tostring(r6Err)) end
 local r7Ok,r7Err=pcall(function() return require("winter.check_r7_reworks")() end)
 if not r7Ok then print("[WC] ERROR r7 reworks self-test "..tostring(r7Err)) end
 local devHandle=require("winter.dev")(s,team,A,G,R,H)
 local atOk,atErr=pcall(function()
  return require("winter.autotest_bridge").init({
   runState=s,team=team,arena=A,gifts=G,run=R,hall=H,encounters=Encounters,testTools=TestTools,dev=devHandle,
  })
 end)
 if not atOk then print("[WC] ERROR autotest_bridge "..tostring(atErr)) end
 local ok,err=pcall(function() return require("winter.check_gifts")() end)
 if not ok then print("[Winter] gift test failed "..tostring(err)) end
 local pass,why=pcall(function() require("winter.check_pack")() end)
 if not pass then print("[WC] ERROR pack test "..tostring(why)) end
 s.phase="lobby"
 print("[Winter] personal life and trial tests passed")
 local mode=GameRules:GetGameModeEntity()
 if mode.SetDamageFilter then
  IoR7Mod=IoR7Mod or require("winter.io_r7")
  IoR7Mod.damageFilterInstalled=true
  mode:SetDamageFilter(function(_,ft)
   local okAll,ret=pcall(function()
    local roster=RosterMod or require("winter.roster")
    local ioMod=roster.modules and roster.modules.wisp
    local brewMod=roster.modules and roster.modules.brewmaster
    -- Strict 2-pass filter: Pass 1 Brewmaster (prevent Io from splitting stagger ticks or cancelled lethal Spirit Shell hits!)
    local isBrewStagger=false
    local vIdx=ft and ft.entindex_victim_const
    if brewMod and brewMod.filterDamage then
     for _,mod in pairs(G.mods) do
      if mod and mod.kind=="brewmaster" then
       local mh=mod.h
       if mod.staggerTick and mh and not mh:IsNull() and mh.entindex and vIdx==mh:entindex() then isBrewStagger=true end
       local ok,res=pcall(brewMod.filterDamage,mod,ft)
       if not ok then logFilterError("filter.brew",res)
       elseif type(res)=="table" and res.allow==false then return false end
      end
     end
    end
    if not ft or (ft.damage or 0)<=0 then return true end
    -- Phoenix Supernova Egg trial: block friendly/non-attack damage and clamp enemy attacks to 1 hit-pip.
    if vIdx and EntIndexToHScript then
     local eggVic=EntIndexToHScript(vIdx)
     if eggVic and (not eggVic.IsNull or not eggVic:IsNull()) and eggVic.GetUnitName and eggVic:GetUnitName()=="npc_winter_phoenix_egg" then
      local eggAtk=ft.entindex_attacker_const and EntIndexToHScript(ft.entindex_attacker_const) or nil
      if not eggAtk or (eggAtk.IsNull and eggAtk:IsNull()) or (eggAtk.GetTeamNumber and eggAtk:GetTeamNumber()==good) then
       ft.damage=0
       return false
      end
      if ft.entindex_inflictor_const and ft.entindex_inflictor_const>0 then
       ft.damage=0
       return false
      end
      ft.damage=1
      return true
     end
    end
    -- Pass 1.5 Personal Snowflake flat/interval damage bonuses (before Io Empathy split; skip Brewmaster stagger & reflection).
    local dmgFlags=tonumber(ft.damage_flags or 0) or 0
    local reflFlag=rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION") or 16
    local isReflection=(bit and bit.band and bit.band(dmgFlags,reflFlag)~=0) or false
    if not isBrewStagger and not isReflection and ft.entindex_inflictor_const and ft.entindex_attacker_const and EntIndexToHScript then
     local okSf,errSf=pcall(function()
      local inf=EntIndexToHScript(ft.entindex_inflictor_const)
      local atk=EntIndexToHScript(ft.entindex_attacker_const)
      local vic=vIdx and EntIndexToHScript(vIdx) or nil
      if not inf or (inf.IsNull and inf:IsNull()) or not inf.GetAbilityName then return end
      if not atk or (atk.IsNull and atk:IsNull()) then return end
      if vic and (not vic.IsNull or not vic:IsNull()) and (vic==atk or (vic.GetTeamNumber and atk.GetTeamNumber and vic:GetTeamNumber()==atk:GetTeamNumber())) then return end
      local infName=inf:GetAbilityName()
      if infName=="primal_beast_onslaught" and not atk._wcMomentumDmgActive then
       local b=sfStat(atk,"primal_beast_1")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="puck_waning_rift" then
       local b=sfStat(atk,"puck_4")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="lich_frost_shield" then
       -- Resolve Lich caster via inflictor:GetCaster() first in case engine attributes Frost Shield damage to the shielded ally.
       local src=(inf.GetCaster and inf:GetCaster()) or atk
       local b=sfStat(src,"lich_5")
       if b>0 then
        -- UNVERIFIED_L3: confirm lich_frost_shield interval key name in live Dota 2 KV.
        local iv=(inf.GetSpecialValueFor and tonumber(inf:GetSpecialValueFor("interval"))) or 0
        if iv<=0 then iv=1.0 end
        ft.damage=ft.damage+b*iv
       end
      elseif infName=="earth_spirit_magnetize" then
       local b=sfStat(atk,"earth_spirit_13")
       if b>0 then
        -- damage_interval = 1 verified in docs/reference/dota2/heroes/earth_spirit.md:197.
        local iv=(inf.GetSpecialValueFor and tonumber(inf:GetSpecialValueFor("damage_interval"))) or 0
        if iv<=0 then iv=1.0 end
        ft.damage=ft.damage+b*iv
       end
      elseif infName=="pudge_meat_hook" then
       local b=sfStat(atk,"pudge_1")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="puck_illusory_orb" then
       local b=sfStat(atk,"puck_1")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="puck_dream_coil" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and m.on[4]==1) then
        local b=sfStat(atk,"puck_11")
        if b>0 then ft.damage=ft.damage+b end
       end
      elseif infName=="lich_frost_nova" then
       local b=sfStat(atk,"lich_1")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="lich_chain_frost" then
       local b=sfStat(atk,"lich_12")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="techies_sticky_bomb" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and m.on[1]==1) then
        local b=sfStat(atk,"techies_1")
        if b>0 then ft.damage=ft.damage+b end
       end
      elseif infName=="techies_suicide" then
       local b=sfStat(atk,"techies_8")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="techies_land_mines" then
       local src=(inf.GetCaster and inf:GetCaster()) or atk
       local b=sfStat(src,"techies_11")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="sven_storm_bolt" then
       local b=sfStat(atk,"sven_1")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="primal_beast_rock_throw" then
       local b=sfStat(atk,"primal_beast_13")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="primal_beast_pulverize" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and m.on[4]==1) then
        local b=sfStat(atk,"primal_beast_14")
        if b>0 then ft.damage=ft.damage+b end
       end
      elseif infName=="wisp_spirits" then
       local src=(inf.GetCaster and inf:GetCaster()) or atk
       local b=sfStat(src,"wisp_4")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="batrider_flamebreak" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and (m.on[2]==1 or m.on[4]==1)) then
        local b=sfStat(atk,"batrider_5")
        if b>0 then ft.damage=ft.damage+b end
       end
      elseif infName=="batrider_flaming_lasso" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and m.on[4]==1) then
        local b=sfStat(atk,"batrider_13")
        if b>0 then ft.damage=ft.damage+b end
       end
      elseif infName=="juggernaut_blade_fury" then
       local b=sfStat(atk,"juggernaut_1")
       if b>0 then
        -- UNVERIFIED_L3: confirm blade_fury_damage_tick KV key in live Dota 2.
        local iv=(inf.GetSpecialValueFor and tonumber(inf:GetSpecialValueFor("blade_fury_damage_tick"))) or 0
        if iv<=0 then iv=0.2 end
        ft.damage=ft.damage+b*iv
       end
      elseif infName=="templar_assassin_psionic_trap" then
       local src=(inf.GetCaster and inf:GetCaster()) or atk
       local b=sfStat(src,"templar_assassin_11")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="templar_assassin_meld" then
       local b=sfStat(atk,"templar_assassin_5")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="pudge_rot" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and m.on[2]==1) then
        local b=sfStat(atk,"pudge_4")
        if b>0 then ft.damage=ft.damage+b*0.2 end
       end
      elseif infName=="earth_spirit_boulder_smash" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and (m.on[1]==1 or m.on[2]==1)) then
        local b=sfStat(atk,"earth_spirit_1")
        if b>0 then ft.damage=ft.damage+b end
       end
      elseif infName=="earth_spirit_geomagnetic_grip" then
       local m=G.mods and atk.GetPlayerOwnerID and G.mods[atk:GetPlayerOwnerID()]
       if not (m and m.on and m.on[3]==1) then
        local b=sfStat(atk,"earth_spirit_9")
        if b>0 then ft.damage=ft.damage+b end
       end
      elseif infName=="brewmaster_cinder_brew" then
       local b=sfStat(atk,"brewmaster_5")
       if b>0 then
        -- UNVERIFIED_L3: confirm brewmaster_cinder_brew duration & tick interval in live Dota 2.
        local dur=(inf.GetSpecialValueFor and tonumber(inf:GetSpecialValueFor("duration"))) or 0
        if dur<=0 then dur=3.0 end
        ft.damage=ft.damage+b*(1.0/dur)
       end
      elseif infName=="drow_ranger_marksmanship" then
       -- UNVERIFIED_L3: confirm Marksmanship proc sets entindex_inflictor_const in SetDamageFilter.
       local b=sfStat(atk,"drow_ranger_11")
       if b>0 then ft.damage=ft.damage+b end
      elseif infName=="faceless_void_time_lock" and not atk._wcTimeLockLandingActive then
       -- UNVERIFIED_L3: confirm Time Lock proc sets entindex_inflictor_const in SetDamageFilter.
       local b=sfStat(atk,"faceless_void_9")
       if b>0 then ft.damage=ft.damage+b end
      end
     end)
     if not okSf then logFilterError("filter.sf_dmg",errSf) end
    end
    -- Pass 2 Io Empathy (only on non-stagger live positive damage)
    if not isBrewStagger and ioMod and ioMod.filterDamage then
     for _,mod in pairs(G.mods) do
      if mod and mod.kind=="wisp" and mod.on and mod.on[3]==1 then
       local ok,err=pcall(ioMod.filterDamage,mod,ft)
       if not ok then
        IoR7Mod.empathyGuard=false
        IoR7Mod.empathyDepth=0
        logFilterError("filter.wisp.dmg",err)
       end
       break
      end
     end
    end
    -- Pass 2.5 CommonGifts panic_attack damage-absorbing shield
    if not isBrewStagger and Commons and Commons.absorbPanicShield and vIdx and EntIndexToHScript and ft and (ft.damage or 0)>0 then
     local vic=EntIndexToHScript(vIdx)
     if vic and not (vic.IsNull and vic:IsNull()) and vic.IsRealHero and vic:IsRealHero() and vic.GetPlayerOwnerID then
      local vPid=vic:GetPlayerOwnerID()
      if vPid~=nil and vPid>=0 then
       local okSh,remDmg,absorbed=pcall(Commons.absorbPanicShield,vPid,ft.damage,GameRules:GetGameTime())
       if okSh and absorbed and absorbed>0 then
        ft.damage=math.max(0,remDmg or 0)
        if ft.damage<=0 then return false end
       end
      end
     end
    end
    return true
   end)
   if not okAll then
    if IoR7Mod then IoR7Mod.empathyGuard=false IoR7Mod.empathyDepth=0 end
    logFilterError("filter.damage",ret)
    return true
   end
   return ret~=false
  end,{})
 end
 if mode.SetModifierGainedFilter then
  IoR7Mod=IoR7Mod or require("winter.io_r7")
  local BossImmunity=require("winter.boss_immunity")
  mode:SetModifierGainedFilter(function(_,ft)
   local okAll,ret=pcall(function()
    -- Pass 1: Boss CC Immunity (must run BEFORE Io Empathy so blocked CC never triggers/splits!)
    local okBoss,keepBoss=pcall(BossImmunity.filterModifierGained,ft)
    if not okBoss then
     logFilterError("filter.boss_cc",keepBoss)
    elseif keepBoss==false then
     return false
    end
    -- Pass 2: Io Empathy
    local roster=RosterMod or require("winter.roster")
    local ioMod=roster.modules and roster.modules.wisp
    if ioMod and ioMod.filterModifierGained then
     for _,mod in pairs(G.mods) do
      if mod and mod.kind=="wisp" and mod.on and mod.on[3]==1 then
       local ok,keep=pcall(ioMod.filterModifierGained,mod,ft)
       if not ok then
        IoR7Mod.empathyModGuard=false
        logFilterError("filter.wisp.mod",keep)
       elseif keep==false then return false end
       break
      end
     end
    end
    -- Pass 3: WorldState CC telemetry + Personal Snowflake modifier extensions & companion bonus modifiers
    local okSfMod,errSfMod=pcall(function()
     if not ft or not EntIndexToHScript then return end
     local modName=ft.name_const
     if type(modName)~="string" then return end
     local caster=ft.entindex_caster_const and EntIndexToHScript(ft.entindex_caster_const) or nil
     local parent=ft.entindex_parent_const and EntIndexToHScript(ft.entindex_parent_const) or nil
     if parent and not (parent.IsNull and parent:IsNull()) and parent.IsRealHero and parent:IsRealHero() and BossImmunity and BossImmunity.BLOCKED_MODIFIERS and BossImmunity.BLOCKED_MODIFIERS[modName] then
      if caster and not (caster.IsNull and caster:IsNull()) and caster.GetTeamNumber and parent.GetTeamNumber and caster:GetTeamNumber()~=parent:GetTeamNumber() then
       if Encounters and Encounters.world and Encounters.world.recordHeroCC then
        pcall(Encounters.world.recordHeroCC,Encounters.world,parent,modName)
       end
      end
     end
     if modName:sub(1,12)=="modifier_wc_" then return end
     if not caster or (caster.IsNull and caster:IsNull()) or not parent or (parent.IsNull and parent:IsNull()) then return end
     local ab=ft.entindex_ability_const and EntIndexToHScript(ft.entindex_ability_const) or nil
     local abName=ab and (not ab.IsNull or not ab:IsNull()) and ab.GetAbilityName and ab:GetAbilityName() or nil
     local isEnemy=parent~=caster and (not parent.GetTeamNumber or not caster.GetTeamNumber or parent:GetTeamNumber()~=caster:GetTeamNumber())
     local nowT=(GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
     local rawDur=tonumber(ft.duration) or 0
     if abName=="primal_beast_onslaught" and not caster._wcMomentumDmgActive and isEnemy and rawDur>0 and modName:lower():find("stun",1,true) then
      -- UNVERIFIED_L3: confirm native Onslaught stun modifier name & whether it fires SetModifierGainedFilter.
      local st=sfStat(caster,"primal_beast_2")
      if st>0 then ft.duration=rawDur+st end
     elseif abName=="sven_warcry" and modName=="modifier_sven_warcry" then
      local dBonus=sfStat(caster,"sven_12")
      if dBonus>0 and rawDur>0 then
       ft.duration=rawDur+dBonus
       rawDur=ft.duration
       parent._wcWarcryDurAt=nowT
      end
      local armor=sfStat(caster,"sven_10")
      local ms=sfStat(caster,"sven_11")
      if (armor>0 or ms>0) and parent.AddNewModifier then
       parent:AddNewModifier(caster,nil,"modifier_wc_warcry_bonus",{duration=rawDur>0 and rawDur or -1,armor=armor,ms_pct=ms})
       parent._wcWarcryBonusAt=nowT
      end
     elseif abName=="sven_gods_strength" and modName=="modifier_sven_gods_strength" then
      local dBonus=sfStat(caster,"sven_14")
      if dBonus>0 and rawDur>0 and not caster._wcGsSkipDur then
       ft.duration=rawDur+dBonus
       rawDur=ft.duration
       parent._wcGsDurAt=nowT
      end
      local dmgPct=sfStat(caster,"sven_13")
      if dmgPct>0 and parent.AddNewModifier then
       parent:AddNewModifier(caster,nil,"modifier_wc_gods_strength_bonus",{duration=rawDur>0 and rawDur or -1,dmg_pct=dmgPct})
       parent._wcGsBonusAt=nowT
      end
     elseif isEnemy and (modName=="modifier_drow_ranger_frost_arrows_slow" or (abName=="drow_ranger_frost_arrows" and modName:lower():find("slow",1,true))) then
      -- Centralized in winter.second_drow.applyFrostSlowBonus (called from gifts.lua & second_drow.lua) to prevent duplicate application.
     elseif rawDur>0 then
      -- Additional R8 0-gift / native modifier duration & stun snowflakes (all UNVERIFIED_L3 for exact Valve modifier names).
      local mCaster=G.mods and caster.GetPlayerOwnerID and G.mods[caster:GetPlayerOwnerID()]
      if abName=="lich_sinister_gaze" and isEnemy then
       local b=sfStat(caster,"lich_9")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="primal_beast_pulverize" and isEnemy and modName=="modifier_primal_beast_pulverize" and not (mCaster and mCaster.on and mCaster.on[4]==1) then
       local b=sfStat(caster,"primal_beast_15")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="primal_beast_uproar" and parent==caster and modName=="modifier_primal_beast_uproar_roared_self" then
       local b=sfStat(caster,"primal_beast_12")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="lycan_shapeshift" and parent==caster and modName=="modifier_lycan_shapeshift" then
       local b=sfStat(caster,"lycan_9")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="lycan_howl" and isEnemy and not (mCaster and mCaster.on and mCaster.on[1]==1) then
       local b=sfStat(caster,"lycan_6")
       if b>0 then ft.duration=rawDur+b end
      elseif (abName=="pudge_meat_shield" or abName=="pudge_flesh_heap") and parent==caster and modName=="modifier_pudge_flesh_heap_block" then
       local b=sfStat(caster,"pudge_9")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="pudge_dismember" and isEnemy then
       local b=sfStat(caster,"pudge_13")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="juggernaut_omni_slash" and parent==caster and modName=="modifier_juggernaut_omnislash" and not (mCaster and mCaster.on and mCaster.on[4]==1) then
       local b=sfStat(caster,"juggernaut_12")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="puck_phase_shift" and parent==caster and not (mCaster and mCaster.on and mCaster.on[3]==1) then
       local b=sfStat(caster,"puck_8")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="puck_dream_coil" and isEnemy and modName=="modifier_puck_coiled" and not (mCaster and mCaster.on and mCaster.on[4]==1) then
       local b=sfStat(caster,"puck_13")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="faceless_void_chronosphere" and modName=="modifier_faceless_void_chronosphere_freeze" and not (mCaster and mCaster.on and mCaster.on[3]==1) then
       local b=sfStat(caster,"faceless_void_12")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="sven_storm_bolt" and isEnemy and (modName=="modifier_sven_storm_bolt" or modName:lower():find("stun",1,true)) and not (mCaster and mCaster.on and mCaster.on[1]==1) then
       local b=sfStat(caster,"sven_2")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="techies_suicide" and isEnemy and modName:lower():find("stun",1,true) and not (mCaster and mCaster.on and mCaster.on[3]==1) then
       local b=sfStat(caster,"techies_10")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="earth_spirit_rolling_boulder" and isEnemy and modName:lower():find("stun",1,true) and not (mCaster and mCaster.on and mCaster.on[4]==1) then
       local b=sfStat(caster,"earth_spirit_6")
       if b>0 then ft.duration=rawDur+b end
      elseif abName=="batrider_flaming_lasso" and isEnemy and not (mCaster and mCaster.on and mCaster.on[4]==1) then
       local b=sfStat(caster,"batrider_14")
       if b>0 then ft.duration=rawDur+b end
      end
     end
    end)
    if not okSfMod then logFilterError("filter.sf_mod",errSfMod) end
    return true
   end)
   if not okAll then
    if IoR7Mod then IoR7Mod.empathyModGuard=false end
    logFilterError("filter.modifier",ret)
    return true
   end
   return ret~=false
  end,{})
 end
 if mode.SetHealingFilter then
  mode:SetHealingFilter(function(_,ft)
   local okAll,ret=pcall(function()
    if not ft or not EntIndexToHScript then return true end
    -- UNVERIFIED_L3: confirm SetHealingFilter table fields entindex_target_const/heal in live Dota 2 logs.
    local tIdx=ft.entindex_target_const
    local target=tIdx and EntIndexToHScript(tIdx) or nil
    if target and (not target.IsNull or not target:IsNull()) and target.HasModifier and target:HasModifier("modifier_wc_blue") then
     ft.heal=0
     return false
    end
    return true
   end)
   if not okAll then
    logFilterError("filter.healing",ret)
    return true
   end
   return ret~=false
  end,{})
 end
 require("winter.third").init(mode,s,G.mods)
 require("winter.second").init(mode)
 local okSecond,secondErr=pcall(function() return require("winter.second").test() end)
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
 local spawnY=(ArenaCfg and ArenaCfg.active and ArenaCfg.active().rooms and ArenaCfg.active().rooms.bottom and ArenaCfg.active().rooms.bottom.spawnY) or -5350
 for i=1,4 do
  SpawnEntityFromTableSynchronous("info_player_start_goodguys",{origin=Vector(280*i-700,spawnY,-90),TeamNum=good})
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
 if mode.SetExecuteOrderFilter then
  local SecondMod=require("winter.second")
  mode:SetExecuteOrderFilter(function(_,ft)
   local okO,ret=pcall(function()
    if not ft then return true end
    -- Pass 1: Merchant & NPC interaction (only intercepts MOVE_TO_TARGET / ATTACK_TARGET on registered interactables).
    if EntIndexToHScript then
     local ord=ft.order_type
     local moveTo=rawget(_G,"DOTA_UNIT_ORDER_MOVE_TO_TARGET")
     local atkTo=rawget(_G,"DOTA_UNIT_ORDER_ATTACK_TARGET")
     if ord==moveTo or ord==atkTo then
      local tgt=ft.entindex_target and EntIndexToHScript(ft.entindex_target) or nil
      if tgt and (not tgt.IsNull or not tgt:IsNull()) then
       local info=H.getInteractableKind and H.getInteractableKind(tgt) or nil
       if info then
        -- Allow attacking Ogre Magi while his Strength-Tester trial is active
        if not (info.kind=="npc" and info.id=="ogre_magi" and ord==atkTo and NPCs.state.ogreTrial and NPCs.state.ogreTrial.active) then
         local pid=ft.issuer_player_id_const
         local hero=pid and team[pid]
         if not hero or (hero.IsNull and hero:IsNull()) then return false end
         local dist=(hero:GetAbsOrigin()-tgt:GetAbsOrigin()):Length2D()
         local openR=(info.kind=="merchant") and H.INTERACT_RADIUS.shopOpen or H.INTERACT_RADIUS.npcOpen
         local player=PlayerResource and PlayerResource.GetPlayer and PlayerResource:GetPlayer(pid)
         if dist<=openR then
          if player and EmitSoundOnClient then pcall(EmitSoundOnClient,"General.ButtonClick",player)
          elseif EmitSoundOn then pcall(EmitSoundOn,"General.ButtonClick",hero) end
          if info.kind=="merchant" then
           UISync.sendShopModal(pid,true,info.id,true)
          else
           UISync.sendNpcState(pid,{modalOpen=true,activeNpc=info.id})
          end
         else
          local st=H.playerNear[pid] or {inShopRange=false,shopId=nil,nearbyNpc=nil}
          st.pendingTarget={kind=info.kind,id=info.id}
          H.playerNear[pid]=st
          if hero.MoveToPosition then pcall(hero.MoveToPosition,hero,tgt:GetAbsOrigin()) end
         end
         return false
        end
       end
      end
     end
    end
    -- Pass 2: Hero/ability order filter from winter.second (Lich vital mana & vector, Brew vector, ES steer, Lycan attack/rage, BH wheel, Drow slide steer, HeroProfiler).
    if SecondMod and type(SecondMod.ExecuteOrderFilter)=="function" then
     local okSec,secRet=pcall(SecondMod.ExecuteOrderFilter,ft)
     if not okSec then
      logFilterError("filter.second_order",secRet)
      return true
     end
     if secRet==false then return false end
    end
    return true
   end)
   if not okO then
    logFilterError("filter.order",ret)
    return true
   end
   return ret~=false
  end,{})
 end
 mode:SetContextThink("winter_interact_poll",function()
  if not GameRules:IsGamePaused() and GameRules:State_Get()>=DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then
   pcall(H.pollProximity,team,{
    onShopRangeChanged=function(pid,inRange,shopId,prevInRange)
     if prevInRange and not inRange then
      UISync.sendShopModal(pid,false,"",false)
     end
     UISync.sendNpcState(pid)
    end,
    onNpcRangeChanged=function(pid,nearbyNpc,prevNpc)
     if prevNpc and not nearbyNpc then
      UISync.sendNpcState(pid,{modalOpen=false})
     else
      UISync.sendNpcState(pid)
     end
    end,
    onInteractOpen=function(pid,kind,id)
     if kind=="merchant" then
      UISync.sendShopModal(pid,true,id,true)
     else
      UISync.sendNpcState(pid,{modalOpen=true,activeNpc=id})
     end
    end,
   })
  end
  return 0.2
 end,0.5)
 mode:SetContextThink("winter_orbits",function()
  if s.phase=="fight" and not GameRules:IsGamePaused() then C.tick(team,GameRules:GetGameTime()) end
  return .033
 end,.2)
 mode:SetContextThink("winter_director",tick,0.25)
end








