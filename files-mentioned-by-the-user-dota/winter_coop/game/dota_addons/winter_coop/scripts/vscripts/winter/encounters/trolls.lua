-- Normal Encounter #3: Trolls (Тролли — §2.3.3).
-- Ordinary Troll (MELEE, not ranged), Troll Healer (Voodoo Restoration at 50% radius + scaled VFX),
-- Troll Caster (Dark Troll Summoner model, NO skeletons; slow ground-targeted linear net -> AoE root),
-- Troll Thief (Shifty/Contrabandit model; Jinada hit-and-run gold steal, always rewards gold on kill).
local E=require("winter.encounters.common")
local Registry=require("winter.encounters.registry")

local Trolls={
 cfg={
  encounter={
   id="trolls",title="Лагерь троллей",duration=180,maxTotalEnemies=52,
   initialWaveCount=8,captainAt=15,reinforceBase=4,reinforceInterval=13,reinforceMinInterval=9,
   pool={"troll_melee","troll_melee","troll_healer","troll_net"},
  },
  -- Все числовые значения ниже (кроме 50% радиуса Voodoo) — предварительные (П/В)
  healer={
   originalRadius=500,
   radiusScale=0.50,      -- Утверждено §2.3.3: радиус 50% оригинала + уменьшенный визуал
   healPerSec=38,         -- П/В
   manaPerSec=18,         -- П/В
   tickInterval=0.5,
  },
  net={
   cooldown=10.0,         -- П/В
   windup=0.55,           -- П/В: видимая подготовка броска
   speed=620,             -- П/В: медленно летящая сетка в фиксированную область
   aoeRadius=210,         -- П/В
   rootDuration=2.4,      -- П/В
   damage=60,             -- П/В
   maxRange=900,          -- П/В
  },
  thief={
   jinadaCooldown=9.0,    -- П/В: убегает до восстановления способности, затем повторяет
   stealGold=65,          -- П/В: золото, украденное при атаке
   killGoldReward=120,    -- П/В: гарантированная награда золотом при убийстве (§2.3.3)
   fleeDistance=650,      -- П/В
   hitRange=175,
  },
  assets={
   units={"npc_winter_troll_melee","npc_winter_troll_healer","npc_winter_troll_net","npc_winter_troll_thief"},
   particles={
    voodoo="particles/units/heroes/hero_witchdoctor/witchdoctor_voodoo_restoration.vpcf",
    netProj="particles/units/heroes/hero_meepo/meepo_earthbind_projectile_fx.vpcf",
    netRoot="particles/units/heroes/hero_meepo/meepo_earthbind.vpcf",
    jinada="particles/units/heroes/hero_bounty_hunter/bounty_hunter_jinada.vpcf",
    goldDrop="particles/generic_gameplay/lasthit_coins.vpcf",
    telegraph="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
   },
   soundfiles={
    "soundevents/game_sounds_heroes/game_sounds_witchdoctor.vsndevts",
    "soundevents/game_sounds_heroes/game_sounds_bounty_hunter.vsndevts",
    "soundevents/game_sounds_heroes/game_sounds_meepo.vsndevts",
   },
   sounds={
    voodoo="Hero_WitchDoctor.Voodoo_Restoration.Loop",
    netCast="Hero_Meepo.Earthbind.Cast",
    netLand="Hero_Meepo.Earthbind.Target",
    jinada="Hero_BountyHunter.Jinada",
    gold="General.Coins",
   },
  },
 },
 runtime={timers={},healerFx={},thiefState={},netNext={},eventTokens={}},
}

local C=Trolls.cfg

-- =========================================================================
-- Pure / Testable Core Mechanics
-- =========================================================================

function Trolls.getVoodooRadius()
 return math.floor((C.healer.originalRadius or 500)*(C.healer.radiusScale or 0.5))
end

-- Pure thief Jinada state step: ready -> steals gold & enters fleeing until cooldown expires -> returns to hunt.
function Trolls.stepThiefState(state,nowTime,inMeleeRange)
 if nowTime<(state.jinadaReadyAt or 0) then
  state.mode="flee"
  return "flee"
 end
 if inMeleeRange then
  state.jinadaReadyAt=nowTime+(C.thief.jinadaCooldown or 9)
  state.stolenTotal=(state.stolenTotal or 0)+(C.thief.stealGold or 65)
  state.mode="flee"
  return "steal"
 end
 state.mode="hunt"
 return "hunt"
end

-- =========================================================================
-- Runtime Abilities: Voodoo Restoration (50% R), Ground Net, Thief Jinada
-- =========================================================================

function Trolls.setVoodooActive(healer,active)
 if not E.isValid(healer) then return false,"Лекарь не найден" end
 local cur=Trolls.runtime.healerFx[healer]
 if not active then
  if cur then E.cutParticle(cur) Trolls.runtime.healerFx[healer]=nil end
  E.stopSound(C.assets.sounds.voodoo,healer)
  healer.wcVoodooOn=false
  return true,"Voodoo Restoration выключено"
 end
 if not cur then
  local r=Trolls.getVoodooRadius()
  local fx=E.createParticle(C.assets.particles.voodoo,E.getPos(healer),healer,r)
  if fx and ParticleManager then ParticleManager:SetParticleControl(fx,1,Vector(r,r,r)) end
  Trolls.runtime.healerFx[healer]=fx
  E.playSound(C.assets.sounds.voodoo,healer,E.getPos(healer))
 end
 healer.wcVoodooOn=true
 return true,"Voodoo Restoration включено (R="..Trolls.getVoodooRadius()..")"
end

-- Slow linear ground-targeted net to fixed AoE (NOT unit-targeted, §2.3.3).
function Trolls.castGroundNet(caster,targetPosOrHero)
 if not E.isAlive(caster) then return false,"Тролль-заклинатель мёртв" end
 caster.wcBusy=true
 local origin=E.getPos(caster)
 local dst=nil
 if targetPosOrHero and targetPosOrHero.GetAbsOrigin then dst=E.getPos(targetPosOrHero)
 elseif targetPosOrHero and targetPosOrHero.x then dst=targetPosOrHero
 else
  local h=E.findNearestHero(caster,C.net.maxRange)
  dst=h and E.getPos(h) or {x=origin.x+450,y=origin.y,z=origin.z}
 end
 local d=E.dist2D(origin,dst)
 if d>C.net.maxRange then
  local dir=E.flatDir(origin,dst)
  dst={x=origin.x+dir.x*C.net.maxRange,y=origin.y+dir.y*C.net.maxRange,z=origin.z}
 end
 local fixedDest=E.groundPos(dst,nil)
 if caster.Stop then caster:Stop() end
 if caster.FaceTowards then caster:FaceTowards(fixedDest) end
 if caster.StartGesture then pcall(function() caster:StartGesture(ACT_DOTA_CAST_ABILITY_1) end) end

 local travelTime=math.max(0.35,E.dist2D(origin,fixedDest)/C.net.speed)
 local teleFx=E.createParticle(C.assets.particles.telegraph,fixedDest,nil,C.net.aoeRadius)
 local EM=E.getEM()
 local hzId=nil
 if EM and EM.objects then
  local hz=EM:registerHazard({
   kind="troll_ground_net",shape="circle",pos=fixedDest,radius=C.net.aoeRadius,
   owner=caster,expiresAt=E.now()+C.net.windup+travelTime+0.2,severity=3,telegraph=true,tags={"trolls","net"},
  })
  if hz then hzId=hz.id end
 end

 E.scheduleTimer(Trolls.runtime.timers,C.net.windup,function()
  if E.isValid(caster) then caster.wcBusy=false end
  if not E.isAlive(caster) then
   E.cutParticle(teleFx)
   if hzId and EM and EM.objects then EM:removeHazard(hzId,"caster_dead") end
   return nil
  end
  E.playSound(C.assets.sounds.netCast,caster,origin)
  local projFx=E.createParticle(C.assets.particles.netProj,origin,nil,nil)
  if projFx and ParticleManager then
   ParticleManager:SetParticleControl(projFx,0,E.toVector(origin)+Vector(0,0,70))
   ParticleManager:SetParticleControl(projFx,1,fixedDest)
   ParticleManager:SetParticleControl(projFx,2,Vector(C.net.speed,0,0))
  end
  E.scheduleTimer(Trolls.runtime.timers,travelTime,function()
   E.cutParticle(projFx)
   E.cutParticle(teleFx)
   if hzId and EM and EM.objects then EM:removeHazard(hzId,"net_landed") end
   E.playSound(C.assets.sounds.netLand,nil,fixedDest)
   E.popParticle(C.assets.particles.netRoot,fixedDest,nil,C.net.aoeRadius)
   local teamNum=caster.GetTeamNumber and caster:GetTeamNumber() or DOTA_TEAM_BADGUYS
   for _,h in ipairs(E.findOpposingHeroes(teamNum,fixedDest,C.net.aoeRadius)) do
    if ApplyDamage then ApplyDamage({victim=h,attacker=caster,damage=C.net.damage,damage_type=DAMAGE_TYPE_MAGICAL}) end
    if E.isAlive(h) and h.AddNewModifier then
     h:AddNewModifier(caster,nil,"modifier_wc_troll_net_root",{duration=C.net.rootDuration})
    end
   end
   return nil
  end,function(wasCancelled)
   E.cutParticle(projFx)
   E.cutParticle(teleFx)
   if hzId and EM and EM.objects then EM:removeHazard(hzId,"net_cancelled") end
  end)
  return nil
 end,function(wasCancelled)
  if wasCancelled then
   E.cutParticle(teleFx)
   if hzId and EM and EM.objects then EM:removeHazard(hzId,"net_cancelled") end
   if E.isValid(caster) then caster.wcBusy=false end
  end
 end)
 return true,"Тролль бросил медленную сетку в область"
end

function Trolls.triggerThiefSteal(thief,hero)
 if not E.isAlive(thief) or not E.isAlive(hero) then return false,"Нет цели для кражи" end
 local st=Trolls.runtime.thiefState[thief] or {jinadaReadyAt=0,stolenTotal=0}
 Trolls.runtime.thiefState[thief]=st
 local steal=C.thief.stealGold
 if hero.GetGold and hero.ModifyGold then
  local actual=math.min(steal,hero:GetGold())
  if actual>0 then hero:ModifyGold(-actual,false,DOTA_ModifyGold_Unspecified) end
  st.stolenTotal=(st.stolenTotal or 0)+actual
 end
 st.jinadaReadyAt=E.now()+C.thief.jinadaCooldown
 E.popParticle(C.assets.particles.jinada,E.getPos(hero),hero,120)
 E.playSound(C.assets.sounds.jinada,thief,E.getPos(hero))
 if thief.AddNewModifier then
  thief:AddNewModifier(thief,nil,"modifier_wc_troll_thief_flee",{duration=C.thief.jinadaCooldown})
 end
 local EM=E.getEM()
 if EM and EM.events then EM.events:emit("troll_thief_stole_gold",{thief=thief,hero=hero,gold=steal}) end
 return true,"Тролль-вор украл золото и отступает"
end

function Trolls.clearAll()
 E.cancelBucket(Trolls.runtime.timers)
 for h,fx in pairs(Trolls.runtime.healerFx) do
  E.cutParticle(fx)
  E.stopSound(C.assets.sounds.voodoo,h)
 end
 Trolls.runtime.healerFx={}
 Trolls.runtime.thiefState={}
 Trolls.runtime.netNext={}
 local EM=E.getEM()
 if EM and EM.events then
  for _,rec in ipairs(Trolls.runtime.eventTokens) do EM.events:off(rec.kind,rec.token) end
 end
 Trolls.runtime.eventTokens={}
end

-- =========================================================================
-- Encounter Definition & Universal Test Tools Registration
-- =========================================================================

function Trolls.buildDefinition()
 return {
  id=C.encounter.id,title=C.encounter.title,kind="normal",
  duration=C.encounter.duration,pool=C.encounter.pool,captain="troll_thief",captainAt=C.encounter.captainAt,
  limits={maxTotalEnemies=C.encounter.maxTotalEnemies,perKindCap={troll_thief=2,troll_healer=6}},
  onStart=function(manager,state)
   Trolls.clearAll()
   -- Always reward gold when Troll Thief is killed (§2.3.3)
   local tok=manager.events:on("unit_died",function(ev)
    local d=ev.data or {}
    if d.kind=="troll_thief" then
     local pos=E.getPos(d.unit)
     E.popParticle(C.assets.particles.goldDrop,pos,nil,140)
     E.playSound(C.assets.sounds.gold,nil,pos)
     for _,hero in pairs(manager.team or {}) do
      if E.isValid(hero) and hero.ModifyGold then
       hero:ModifyGold(C.thief.killGoldReward,true,DOTA_ModifyGold_CreepKill)
      end
     end
    end
   end)
   Trolls.runtime.eventTokens[#Trolls.runtime.eventTokens+1]={kind="unit_died",token=tok}

   manager:queueGroup({groupId="trolls_start",waveIndex=0,count=C.encounter.initialWaveCount+(state.participants or 1),pool=C.encounter.pool,category="ordinary",telegraphed=true})
   manager:scheduleCaptain("troll_thief",C.encounter.captainAt)
   manager:setReinforcementPolicy({enabled=true,baseCount=C.encounter.reinforceBase,interval=C.encounter.reinforceInterval,minInterval=C.encounter.reinforceMinInterval,cap=C.encounter.maxTotalEnemies,pool=C.encounter.pool,firstDelay=C.encounter.reinforceInterval})
  end,
  onTick=function(manager,state,dt,world)
   local t=E.now()
   local foes=(manager.arena and manager.arena.foes) or {}
   local voodooR=Trolls.getVoodooRadius()

   -- Clean up dead healer VFX
   for h,fx in pairs(Trolls.runtime.healerFx) do
    if not E.isAlive(h) then E.cutParticle(fx) E.stopSound(C.assets.sounds.voodoo,h) Trolls.runtime.healerFx[h]=nil end
   end

   for _,u in ipairs(foes) do
    if E.isAlive(u) and not E.isAiPaused(u) then
     if u.wc=="troll_healer" then
      local hasInjured=false
      local uPos=E.getPos(u)
      for _,ally in ipairs(foes) do
       if E.isAlive(ally) and ally.GetHealth and ally:GetHealth()<ally:GetMaxHealth() and E.dist2D(uPos,E.getPos(ally))<=voodooR then
        hasInjured=true break
       end
      end
      local mana=u.GetMana and u:GetMana() or 100
      if hasInjured and mana>=C.healer.manaPerSec*dt then
       Trolls.setVoodooActive(u,true)
       if u.ReduceMana then pcall(function() u:ReduceMana(C.healer.manaPerSec*dt,nil) end) end
       for _,ally in ipairs(foes) do
        if E.isAlive(ally) and E.dist2D(uPos,E.getPos(ally))<=voodooR and ally.Heal then
         ally:Heal(C.healer.healPerSec*dt,u)
        end
       end
      elseif u.wcVoodooOn then
       Trolls.setVoodooActive(u,false)
      end
     elseif u.wc=="troll_net" and not u.wcBusy and t>=(Trolls.runtime.netNext[u] or 0) then
      local h,d=E.findNearestHero(u,C.net.maxRange)
      if h and d<=C.net.maxRange then
       Trolls.runtime.netNext[u]=t+C.net.cooldown
       Trolls.castGroundNet(u,h)
      end
     elseif u.wc=="troll_thief" then
      local st=Trolls.runtime.thiefState[u] or {jinadaReadyAt=0,stolenTotal=0}
      Trolls.runtime.thiefState[u]=st
      local h,d=E.findNearestHero(u,2000)
      if h then
       local action=Trolls.stepThiefState(st,t,d<=C.thief.hitRange)
       if action=="steal" then
        Trolls.triggerThiefSteal(u,h)
       elseif action=="flee" then
        u.wcBusy=true
        local away=E.flatDir(E.getPos(h),E.getPos(u))
        local uPos=E.getPos(u)
        local fleePos=E.groundPos({x=uPos.x+away.x*C.thief.fleeDistance,y=uPos.y+away.y*C.thief.fleeDistance,z=uPos.z},u)
        if u.MoveToPosition then u:MoveToPosition(fleePos) end
       else
        u.wcBusy=false
       end
      end
     end
    end
   end
  end,
  onCleanup=function() Trolls.clearAll() end,
 }
end

function Trolls.registerTestTools(TT)
 if not TT then return end
 TT:registerUnit({kind="troll_melee",unitName="npc_winter_troll_melee",title="Обычный тролль (ближний бой)",encounterId="trolls",category="ordinary"})
 TT:registerUnit({
  kind="troll_healer",unitName="npc_winter_troll_healer",title="Тролль-лекарь (Voodoo 50% R)",encounterId="trolls",category="medium",
  abilities={
   {id="voodoo_on",label="Включить Voodoo Restoration",run=function(u) return Trolls.setVoodooActive(u,true) end},
   {id="voodoo_off",label="Выключить Voodoo Restoration",run=function(u) return Trolls.setVoodooActive(u,false) end},
  },
 })
 TT:registerUnit({
  kind="troll_net",unitName="npc_winter_troll_net",title="Тролль-заклинатель (Сетка)",encounterId="trolls",category="medium",
  abilities={{id="net",label="Бросить сетку в область",run=function(u,ctx) return Trolls.castGroundNet(u,ctx.hero) end}},
 })
 TT:registerUnit({
  kind="troll_thief",unitName="npc_winter_troll_thief",title="Тролль-вор (Jinada)",encounterId="trolls",category="captain",
  abilities={{id="jinada",label="Украсть золото и убежать",run=function(u,ctx) return Trolls.triggerThiefSteal(u,ctx.hero) end}},
 })
 TT:registerProvider({
  id="trolls",title=C.encounter.title,category="encounters",kind="encounter",
  actions={
   {id="trolls.start",label="Запустить Троллей",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="trolls"}) end},
   {id="trolls.stop",label="Остановить Троллей",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="trolls.restart",label="Перезапустить Троллей",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="trolls" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="trolls.spawn_melee",label="Создать обычного тролля",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_melee",side="enemy",count=p.count or 1}) end},
   {id="trolls.spawn_healer",label="Создать тролля-лекаря",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_healer",side="enemy",count=p.count or 1}) end},
   {id="trolls.spawn_net",label="Создать тролля-заклинателя",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_net",side="enemy",count=p.count or 1}) end},
   {id="trolls.spawn_thief",label="Создать тролля-вора",params={{name="count",type="number",default=1,min=1,max=3}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="troll_thief",side="enemy",count=p.count or 1}) end},
   {id="trolls.cast_net",label="Заклинатель: бросить сетку",isAvailable=function(ctx) return E.findUnitByKind(ctx,"troll_net")~=nil end,run=function(ctx) return Trolls.castGroundNet(E.findUnitByKind(ctx,"troll_net"),ctx.hero) end},
   {id="trolls.toggle_voodoo",label="Лекарь: вкл/выкл Voodoo",isAvailable=function(ctx) return E.findUnitByKind(ctx,"troll_healer")~=nil end,run=function(ctx) local u=E.findUnitByKind(ctx,"troll_healer") return Trolls.setVoodooActive(u,not u.wcVoodooOn) end},
   {id="trolls.trigger_steal",label="Вор: Jinada кража золота",isAvailable=function(ctx) return E.findUnitByKind(ctx,"troll_thief")~=nil end,run=function(ctx) return Trolls.triggerThiefSteal(E.findUnitByKind(ctx,"troll_thief"),ctx.hero) end},
   {id="trolls.clear_all",label="Очистить Троллей",run=function(ctx) Trolls.clearAll() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

function Trolls.precache(ctx)
 for _,u in ipairs(C.assets.units) do PrecacheUnitByNameSync(u,ctx) end
 for _,p in pairs(C.assets.particles) do PrecacheResource("particle",p,ctx) end
 for _,s in ipairs(C.assets.soundfiles) do PrecacheResource("soundfile",s,ctx) end
end

function Trolls.init(TT)
 Registry.register(Trolls.buildDefinition())
 Trolls.registerTestTools(TT or (GameRules and GameRules.WinterTestTools))
end

return Trolls
