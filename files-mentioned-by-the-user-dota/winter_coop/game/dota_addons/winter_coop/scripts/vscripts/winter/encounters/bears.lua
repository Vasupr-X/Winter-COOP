-- Normal Encounter #6: Bear Den (Медвежья берлога — §2.3.6).
-- Units: Hellbear (small), Hellbear Smasher (large + frontal Thunder Clap), Captain Ursa (Fury Swipes, Enrage@50% -> leap Earthshock).
-- Shared Bear Hibernation: once per lifetime at <=15% HP, natural HP regen (NOT heal, NOT invulnerable),
-- wakes up when accumulated damage reaches per-tier threshold (small < large < Ursa).
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

local Bears={
 cfg={
  encounter={
   id="bears",title="Медвежья берлога",duration=180,maxTotalEnemies=48,
   initialWaveCount=7,captainAt=16,reinforceBase=4,reinforceInterval=14,reinforceMinInterval=9,
   pool={"bear_small","bear_small","bear_large"},
  },
  -- Все числовые значения ниже — предварительные (П/В)
  hibernation={
   triggerHpPct=15,       -- Утверждено §2.3.6: однократно при 15% HP
   duration=10.0,         -- П/В: максимальная длительность спячки
   smallRegen=40,smallWakeDmg=180,  -- П/В: малый медведь
   largeRegen=85,largeWakeDmg=340,  -- П/В: большой медведь
   ursaRegen=160,ursaWakeDmg=620,   -- П/В: капитан Ursa (малый < большой < Ursa)
  },
  clap={
   cooldown=8.0,          -- П/В
   windup=0.75,           -- П/В: читаемый замах с предупреждающей зоной перед собой
   forwardOffset=180,     -- П/В: центр зоны перед большим медведем
   radius=240,            -- П/В
   damage=125,            -- П/В
   slowDuration=3.0,      -- П/В
  },
  ursa={
   furyPerStack=18,       -- П/В: дополнительный физ. урон за стак Fury Swipes
   enrageHpPct=50,        -- Утверждено §2.3.6: при 50% HP Enrage -> прыжок Earthshock
   enrageDuration=5.0,    -- П/В
   enrageAnimTime=0.55,   -- П/В: пауза анимации Enrage до немедленного прыжка Earthshock
   leapDist=360,          -- П/В: дальность прыжка вперёд Earthshock
   leapDuration=0.40,     -- П/В
   leapHeight=130,        -- П/В
   earthshockRadius=360,  -- П/В
   earthshockDamage=180,  -- П/В
   earthshockSlowDur=3.5, -- П/В
   earthshockCooldown=11.0, -- П/В
  },
  assets={
   units={"npc_winter_bear_small","npc_winter_bear_large","npc_winter_ursa"},
   particles={
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
    clap="particles/neutral_fx/neutral_polar_furbolg_ursa_warrior_thunder_clap.vpcf",
    earthshock="particles/units/heroes/hero_ursa/ursa_earthshock.vpcf",
    enrage="particles/units/heroes/hero_ursa/ursa_enrage_buff.vpcf",
    fury="particles/units/heroes/hero_ursa/ursa_fury_swipes_debuff.vpcf",
    sleep="particles/generic_gameplay/generic_sleep.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_ursa.vsndevts",
    "soundevents/game_sounds_creeps.vsndevts",
   },
   sounds={
    clap="n_creep_Ursa.Clap",
    enrage="Hero_Ursa.Enrage",
    earthshock="Hero_Ursa.Earthshock",
   },
  },
 },
 runtime={timers={},states={}},
}

local C=Bears.cfg

-- =========================================================================
-- Pure / Testable Core Mechanics (exercised by check_all_encounters.lua)
-- =========================================================================

function Bears.getHibernationProfile(kind)
 local H=C.hibernation
 if kind=="ursa" then return H.ursaRegen,H.ursaWakeDmg
 elseif kind=="bear_large" then return H.largeRegen,H.largeWakeDmg
 else return H.smallRegen,H.smallWakeDmg end
end

-- Pure hibernation state transition check: triggers ONCE at <=15% HP, wakes only on accumulated dmg >= wakeDmg.
function Bears.evaluateHibernation(state,hpPct,incomingDmg)
 if not state.sleeping then
  if not state.hibernated and hpPct<=C.hibernation.triggerHpPct and hpPct>0 then
   local regen,wake=Bears.getHibernationProfile(state.kind)
   state.hibernated=true
   state.sleeping=true
   state.regen=regen
   state.wakeThreshold=wake
   state.accumDamage=0
   return "entered_hibernation"
  end
  return "none"
 end
 state.accumDamage=(state.accumDamage or 0)+(incomingDmg or 0)
 if state.accumDamage>=(state.wakeThreshold or 180) then
  state.sleeping=false
  return "woke_up"
 end
 return "sleeping"
end

-- =========================================================================
-- Runtime Unit Setup & Abilities
-- =========================================================================

function Bears.setupBear(u,kind)
 if not E.isValid(u) then return end
 local regen,wake=Bears.getHibernationProfile(kind)
 u.wcHibernateRegen=regen
 u.wcHibernateWakeDmg=wake
 u.wcHibernateDur=C.hibernation.duration
 if u.AddNewModifier then
  if not u:HasModifier("modifier_wc_bear_hibernation_watch") then
   u:AddNewModifier(u,nil,"modifier_wc_bear_hibernation_watch",{})
  end
  if kind=="ursa" and not u:HasModifier("modifier_wc_ursa_fury_attacker") then
   u.wcFuryPerStack=C.ursa.furyPerStack
   u:AddNewModifier(u,nil,"modifier_wc_ursa_fury_attacker",{})
  end
 end
 Bears.runtime.states[u]=Bears.runtime.states[u] or {nextClap=0,enraged=false,nextShock=0}
end

-- Hellbear Smasher: directional frontal Thunder Clap with readable telegraph (§2.3.6).
function Bears.castFrontalClap(u,target)
 if not E.isAlive(u) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
  return false,"Медведь мёртв или в спячке"
 end
 u.wcBusy=true
 local origin=E.getPos(u)
 local aimPos=E.isAlive(target) and E.getPos(target) or nil
 if not aimPos then
  local h=E.findNearestHero(u,900)
  aimPos=h and E.getPos(h) or {x=origin.x+200,y=origin.y,z=origin.z}
 end
 local dir=E.flatDir(origin,aimPos)
 local clapCenter=E.groundPos({
  x=origin.x+dir.x*C.clap.forwardOffset,
  y=origin.y+dir.y*C.clap.forwardOffset,
  z=origin.z,
 },nil)

 if u.Stop then u:Stop() end
 if u.FaceTowards then u:FaceTowards(clapCenter) end
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end

 local teleFx=E.createParticle(C.assets.particles.telegraph,clapCenter,nil,C.clap.radius)
 local EM=E.getEM()
 local hzId=nil
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="bear_frontal_clap",shape="circle",pos=clapCenter,radius=C.clap.radius,
   owner=u,expiresAt=E.now()+C.clap.windup+0.15,severity=3,telegraph=true,tags={"bears","clap"},
  })
  if hz then hzId=hz.id end
 end

 E.scheduleTimer(Bears.runtime.timers,C.clap.windup,function()
  E.cutParticle(teleFx)
  if hzId and EM and EM.objects then EM:removeHazard(hzId,"clap_done") end
  if E.isValid(u) then u.wcBusy=false end
  if not E.isAlive(u) or (u.IsStunned and u:IsStunned()) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
   return nil
  end
  E.popParticle(C.assets.particles.clap,clapCenter,nil,C.clap.radius)
  E.playSound(C.assets.sounds.clap,u,clapCenter)
  local teamNum=u.GetTeamNumber and u:GetTeamNumber() or DOTA_TEAM_BADGUYS
  for _,h in ipairs(E.findOpposingHeroes(teamNum,clapCenter,C.clap.radius)) do
   if ApplyDamage then
    ApplyDamage({victim=h,attacker=u,damage=C.clap.damage,damage_type=DAMAGE_TYPE_MAGICAL})
   end
   if E.isAlive(h) and h.AddNewModifier then
    h:AddNewModifier(u,nil,"modifier_wc_bear_clap_slow",{duration=C.clap.slowDuration})
   end
  end
  return nil
 end,function(wasCancelled)
  E.cutParticle(teleFx)
  if hzId and EM and EM.objects then EM:removeHazard(hzId,"clap_cancelled") end
  if wasCancelled and E.isValid(u) then u.wcBusy=false end
 end)
 return true,"Большой медведь выполняет направленный хлопок"
end

-- Captain Ursa: Enrage animation -> immediate forward leap Earthshock (§2.3.6).
function Bears.castEnrageEarthshock(u,target)
 if not E.isAlive(u) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
  return false,"Ursa мёртв или в спячке"
 end
 u.wcBusy=true
 local origin=E.getPos(u)
 local aimPos=E.isAlive(target) and E.getPos(target) or nil
 if not aimPos then
  local h=E.findNearestHero(u,1200)
  aimPos=h and E.getPos(h) or {x=origin.x+300,y=origin.y,z=origin.z}
 end
 local dir=E.flatDir(origin,aimPos)
 if u.Stop then u:Stop() end
 if u.FaceTowards then u:FaceTowards(E.toVector(aimPos)) end
 if u.AddNewModifier then
  u:AddNewModifier(u,nil,"modifier_wc_ursa_enrage",{duration=C.ursa.enrageDuration})
 end
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_4) end) end
 E.playSound(C.assets.sounds.enrage,u,origin)

 -- After Enrage animation ends, immediately leap forward and slam Earthshock!
 E.scheduleTimer(Bears.runtime.timers,C.ursa.enrageAnimTime,function()
  if not E.isAlive(u) or (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
   if E.isValid(u) then u.wcBusy=false end
   return nil
  end
  local p0=E.getPos(u)
  local dest={x=p0.x+dir.x*C.ursa.leapDist,y=p0.y+dir.y*C.ursa.leapDist,z=p0.z}
  local okX,X=pcall(require,"winter.pack_common")
  local landPos=E.groundPos(dest,u)
  if okX and X and X.safe then landPos=X.safe(u,E.toVector(p0),landPos) end

  local teleFx=E.createParticle(C.assets.particles.telegraph,landPos,nil,C.ursa.earthshockRadius)
  if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end
  local startT=E.now()
  local startVec=E.toVector(p0)
  E.scheduleTimer(Bears.runtime.timers,0,function()
   if not E.isAlive(u) then return nil end
   local f=math.min(1,(E.now()-startT)/C.ursa.leapDuration)
   local cur=startVec+(landPos-startVec)*f
   cur.z=math.max(cur.z,(GetGroundHeight and GetGroundHeight(cur,u) or cur.z))+4*C.ursa.leapHeight*f*(1-f)
   if u.SetAbsOrigin then u:SetAbsOrigin(cur) end
   if f<1 then return 0.03 end
   return nil
  end,function(wasCancelled)
   E.cutParticle(teleFx)
   if E.isValid(u) then
    u.wcBusy=false
    if FindClearSpaceForUnit and E.isAlive(u) then FindClearSpaceForUnit(u,E.groundPos(E.getPos(u),u),true) end
   end
   if wasCancelled or not E.isAlive(u) then return end
   local impact=E.groundPos(E.getPos(u),u)
   E.popParticle(C.assets.particles.earthshock,impact,nil,C.ursa.earthshockRadius)
   E.playSound(C.assets.sounds.earthshock,u,impact)
   local teamNum=u.GetTeamNumber and u:GetTeamNumber() or DOTA_TEAM_BADGUYS
   for _,h in ipairs(E.findOpposingHeroes(teamNum,impact,C.ursa.earthshockRadius)) do
    if ApplyDamage then
     ApplyDamage({victim=h,attacker=u,damage=C.ursa.earthshockDamage,damage_type=DAMAGE_TYPE_MAGICAL})
    end
    if E.isAlive(h) and h.AddNewModifier then
     h:AddNewModifier(u,nil,"modifier_wc_bear_clap_slow",{duration=C.ursa.earthshockSlowDur})
    end
   end
  end)
  return nil
 end,function(wasCancelled)
  if wasCancelled and E.isValid(u) then u.wcBusy=false end
 end)
 return true,"Ursa: Enrage -> прыжок Earthshock"
end

function Bears.clearAll()
 E.cancelBucket(Bears.runtime.timers)
 Bears.runtime.states={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Bears.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",
  duration=C.encounter.duration,pool=C.encounter.pool,captain="ursa",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={ursa=2}},
  onStart=function(manager,state)
   Bears.clearAll()
   manager:queueGroup({groupId="bears_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("ursa",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   for _,u in ipairs((manager.arena and manager.arena.foes) or {}) do
    if E.isAlive(u) and (u.wc=="bear_small" or u.wc=="bear_large" or u.wc=="ursa") then
     Bears.setupBear(u,u.wc)
     local st=Bears.runtime.states[u]
     if not E.isAiPaused(u) and not u.wcBusy and not (u.HasModifier and u:HasModifier("modifier_wc_bear_hibernation")) then
      if u.wc=="bear_large" and t>=(st.nextClap or 0) then
       local h,d=E.findNearestHero(u,340)
       if h and d<=340 then
        st.nextClap=t+C.clap.cooldown
        Bears.castFrontalClap(u,h)
       end
      elseif u.wc=="ursa" and not st.enraged and u.GetHealthPercent and u:GetHealthPercent()<=C.ursa.enrageHpPct then
       st.enraged=true
       local h=E.findNearestHero(u,900)
       Bears.castEnrageEarthshock(u,h)
      end
     end
    end
   end
  end,
  onCleanup=function() Bears.clearAll() end,
 }
end

function Bears.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({kind="bear_small",unitName="npc_winter_bear_small",title="Малый медведь (Hellbear)",encounterId="bears",category="ordinary",onSpawn=function(u) Bears.setupBear(u,"bear_small") end})
 TT:registerUnit({
  kind="bear_large",unitName="npc_winter_bear_large",title="Большой медведь (Smasher)",encounterId="bears",category="medium",
  onSpawn=function(u) Bears.setupBear(u,"bear_large") end,
  abilities={{id="clap",label="Направленный Thunder Clap",run=function(u,ctx) return Bears.castFrontalClap(u,ctx.hero) end}},
 })
 TT:registerUnit({
  kind="ursa",unitName="npc_winter_ursa",title="Капитан Ursa",encounterId="bears",category="captain",
  onSpawn=function(u) Bears.setupBear(u,"ursa") end,
  abilities={{id="enrage_earthshock",label="Enrage -> прыжок Earthshock",run=function(u,ctx) return Bears.castEnrageEarthshock(u,ctx.hero) end}},
 })
 TT:registerProvider({
  id="bears",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="bears.start",label="Запустить Медвежью берлогу",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="bears"}) end},
   {id="bears.stop",label="Остановить Берлогу",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="bears.restart",label="Перезапустить Берлогу",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="bears" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="bears.spawn_small",label="Создать малого медведя",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="bear_small",side="enemy",count=p.count or 1}) end},
   {id="bears.spawn_large",label="Создать большого медведя",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="bear_large",side="enemy",count=p.count or 1}) end},
   {id="bears.spawn_ursa",label="Создать капитана Ursa",params={{name="count",type="number",default=1,min=1,max=3}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="ursa",side="enemy",count=p.count or 1}) end},
   {id="bears.cast_clap",label="Smasher: направленный хлопок",isAvailable=function(ctx) return E.findUnitByKind(ctx,"bear_large")~=nil end,run=function(ctx) return Bears.castFrontalClap(E.findUnitByKind(ctx,"bear_large"),ctx.hero) end},
   {id="bears.cast_enrage",label="Ursa: Enrage + Earthshock",isAvailable=function(ctx) return E.findUnitByKind(ctx,"ursa")~=nil end,run=function(ctx) return Bears.castEnrageEarthshock(E.findUnitByKind(ctx,"ursa"),ctx.hero) end},
   {id="bears.trigger_hibernation",label="Проверить спячку (15% HP)",requiresTarget="unit",run=function(ctx)
    local u=ctx.targetUnit
    local hp15=math.max(1,math.floor((u.GetMaxHealth and u:GetMaxHealth() or 100)*0.14))
    if u.SetHealth then u:SetHealth(hp15) end
    if ApplyDamage then ApplyDamage({victim=u,attacker=ctx.hero or u,damage=1,damage_type=DAMAGE_TYPE_PURE}) end
    return true,"HP снижено до <=15% для проверки спячки"
   end},
   {id="bears.clear_all",label="Очистить Медвежью берлогу",run=function(ctx) Bears.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Bears.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Bears.init(TT)
 Registry.register(Bears.buildDefinition())
 Bears.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Bears
