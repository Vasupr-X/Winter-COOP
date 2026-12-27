-- Universal Server-Side Test Tools registrations for Hero Polish, Ogre Duo, and Pudge Junior Utility AI (§12).
-- Extends GameRules.WinterTestTools (docs/DEV_PANEL_CONTRACT.md); no separate Panorama panels.
local M={}

local function isValid(u)
 return u~=nil and (not u.IsNull or not u:IsNull())
end

local function isAlive(u)
 if not isValid(u) then return false end
 if u.IsAlive then return u:IsAlive() end
 return u.alive~=false
end

local function getHeroMod(ctx,expectedKind)
 local m=ctx.gifts and ctx.gifts.mods and ctx.gifts.mods[ctx.playerId]
 if not m then return nil,"Модуль подарков героя не найден" end
 if expectedKind and m.kind~=expectedKind then
  return nil,"Требуется герой: "..expectedKind.." (текущий: "..tostring(m.kind)..")"
 end
 return m,nil
end

local function findNearestEnemy(hero,ctx,radius)
 if isAlive(ctx.targetUnit) and (ctx.targetUnit.winterFoe or ctx.targetUnit.wcDummy) then return ctx.targetUnit end
 if not isAlive(hero) then return nil end
 local X=require("winter.pack_common")
 local best,bestD=nil,radius or 1400
 for _,u in ipairs(X.all(hero,hero:GetAbsOrigin(),radius or 1400)) do
  if isAlive(u) and (u.winterFoe or u.wcDummy) then
   local d=(u:GetAbsOrigin()-hero:GetAbsOrigin()):Length2D()
   if d<bestD then best=u bestD=d end
  end
 end
 return best
end

local function ogre(ctx,name)
 local msg=require("winter.bosses.ogre_duo").debugCommand(ctx.encounters,name,ctx.hero)
 return msg=="smash" or msg=="leap_rocks" or msg=="four_fissures" or msg=="heal_beam" or msg=="frost_push" or msg=="frost_shield" or msg=="cancelled",msg
end
function M.init(TT)
 if not TT then return end

 -- =========================================================================
 -- 1. Ogre Duo Boss Units & Provider
 -- =========================================================================
 TT:registerUnit({
  kind="ogre_brute",unitName="npc_winter_ogre_brute",title="Огр-Громила (Босс)",
  encounterId="ogre_duo",category="boss",supportsAlly=false,supportsEnemy=true,
  abilities={
   {id="leap_rocks",label="Прыжок + камни"},
   {id="four_fissures",label="Четыре разлома"},
  },
 })
 TT:registerUnit({
  kind="ogre_frostmage",unitName="npc_winter_ogre_frostmage",title="Огр-Чародей (Босс)",
  encounterId="ogre_duo",category="boss",supportsAlly=false,supportsEnemy=true,
  abilities={
   {id="heal_beam",label="Луч лечения"},
   {id="frost_push",label="Фронтальный толчок"},
   {id="frost_shield",label="Перебросить Ледяной щит"},
  },
 })

 TT:registerProvider({
  id="boss_ogre_duo_tools",
  title="Босс: Громила и Чародей (Ogre Duo)",
  category="bosses",
  kind="boss",
  getState=function(ctx)
   local st=ctx.encounterState
   local octx=st and st.ogreCtx
   if not octx then return {active=false} end
   return {
    active=true,
    shieldHolder=octx.shieldHolder or "none",
    healing=octx.healBeam~=nil,
    bruteAlive=isAlive(octx.brute),
    mageAlive=isAlive(octx.mage),
    bruteBasicStun=require("winter.bosses.ogre_duo_cfg").brute.basicStunDuration,
   }
  end,
  actions={
   {
    id="ogre.start",label="Запустить бой Ogre Duo",category="bosses",requiresTarget="none",
    run=function(ctx)
     return ctx.tools:execute(ctx.playerId,"boss.start",{bossId="ogre_duo"})
    end,
   },
   {
    id="ogre.force_brute_smash",label="Громила: удар и оглушение",category="bosses",requiresTarget="encounter",
    run=function(ctx)
     return ogre(ctx,"smash")
    end,
   },
   {
    id="ogre.force_brute_leap",label="Громила: Прыжок + камни",category="bosses",requiresTarget="encounter",
    run=function(ctx) return ogre(ctx,"leap")
    end,
   },
   {
    id="ogre.force_brute_fissures",label="Громила: 4 разлома",category="bosses",requiresTarget="encounter",
    run=function(ctx) return ogre(ctx,"fissure")
    end,
   },
   {
    id="ogre.force_mage_heal",label="Чародей: Луч лечения",category="bosses",requiresTarget="encounter",
    run=function(ctx) return ogre(ctx,"heal")
    end,
   },
   {
    id="ogre.force_mage_push",label="Чародей: Морозный толчок",category="bosses",requiresTarget="encounter",
    run=function(ctx) return ogre(ctx,"push")
    end,
   },
   {
    id="ogre.force_mage_shield",label="Чародей: Перебросить щит",category="bosses",requiresTarget="encounter",
    run=function(ctx) return ogre(ctx,"shield")
    end,
   },
   {
    id="ogre.cancel_active",label="Ogre: Отменить активные атаки и телеграфы",category="bosses",requiresTarget="encounter",
    run=function(ctx) return ogre(ctx,"cancel")
    end,
   },
  },
 })

 -- =========================================================================
 -- 2. Lycan Test Tools (Pounce, Auto-Cast, Kill-Reset, Frenzy)
 -- =========================================================================
 TT:registerProvider({
  id="hero_lycan_tools",
  title="Герой: Lycan (Наскок и Бешенство)",
  category="heroes",
  kind="hero",
  getState=function(ctx)
   local m=getHeroMod(ctx,"lycan")
   if not m then return {active=false} end
   local L=require("winter.second_lycan")
   return {
    active=true,
    gift4=m.on[4]==1,
    autoPounce=L.isAutoPounceEnabled(ctx.hero),
    inRage=ctx.hero:HasModifier("modifier_wc_rage"),
   }
  end,
  actions={
   {
    id="lycan.toggle_autopounce",label="Lycan: Вкл/выкл авто-наскок",category="heroes",requiresTarget="hero",
    params={{name="enabled",type="string",default="toggle"}},
    run=function(ctx,params)
     local m,err=getHeroMod(ctx,"lycan")
     if not m then return false,err end
     m.on[4]=1
     ctx.gifts.sync(ctx.playerId,m)
     local L=require("winter.second_lycan")
     local want=nil
     if params.enabled=="on" or params.enabled==true or params.enabled=="1" then want=true
     elseif params.enabled=="off" or params.enabled==false or params.enabled=="0" then want=false end
     local state=L.setAutoPounce(ctx.hero,want)
     return true,"Авто-наскок Lycan: "..(state and "ВКЛ" or "ВЫКЛ")
    end,
   },
   {
    id="lycan.spawn_wolves",label="Lycan: призвать волков",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"lycan")
     if not m then return false,err end
     local h=ctx.hero
     local ab=h:FindAbilityByName("lycan_summon_wolves")
     if not ab or ab:GetLevel()<1 then return false,"Сначала изучите способность" end
     ab:EndCooldown()
     h:CastAbilityNoTarget(ab,ctx.playerId)
     return true,"Отдан приказ на применение"
    end,
   },
   {
    id="lycan.force_pounce",label="Lycan: Принудительный наскок (+волки)",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"lycan")
     if not m then return false,err end
     m.on[4]=1
     ctx.gifts.sync(ctx.playerId,m)
     local target=findNearestEnemy(ctx.hero,ctx,1000)
     if not target then return false,"Нет подходящего врага для наскока" end
     local L=require("winter.second_lycan")
     local ab=ctx.hero:FindAbilityByName("wc_lycan_pounce")
     local ok,why=L.startPounce(ctx.hero,ctx.hero,target,ab,{ignoreMinRange=true,ignoreAbilityCd=true})
     local wolves=L.packPounce(ctx.hero,target,ab)
     return ok,ok and ("Наскок запущен (+волков: "..wolves..")") or ("Наскок отклонён: "..tostring(why))
    end,
   },
   {
    id="lycan.spawn_kill_reset_target",label="Lycan: Цель на 1 удар (тест сброса КД)",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local h=ctx.hero
     local pos=GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*520,h)
     local units,msg=ctx.tools:spawnCatalogUnit("wolf","enemy",1,h,pos)
     if units and units[1] then
      units[1]:SetHealth(40)
      return true,"Создана цель с 40 HP на дистанции 520 для теста сброса КД"
     end
     return false,msg or "Не удалось создать цель"
    end,
   },
   {
    id="lycan.trigger_frenzy",label="Lycan: Активировать Бешенство (Howl)",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"lycan")
     if not m then return false,err end
     local h=ctx.hero
     m.on[1]=1
     ctx.gifts.sync(ctx.playerId,m)
     local howl=h:FindAbilityByName("lycan_howl")
     if howl and howl:GetLevel()<1 then howl:SetLevel(1) end
     if howl then howl:EndCooldown() end
     m.rageAt=0
     require("winter.second_lycan").onHowl(m,howl)
     return true,"Бешенство Lycan (Howl) активировано"
    end,
   },
  },
 })

 -- =========================================================================
 -- 3. Earth Spirit Test Tools (Polarity 7s/5s & Pull/Push Projectile VFX)
 -- =========================================================================
 TT:registerProvider({
  id="hero_earth_spirit_tools",
  title="Герой: Earth Spirit (Полярность 7с/5с)",
  category="heroes",
  kind="hero",
  getState=function(ctx)
   local m=getHeroMod(ctx,"earth_spirit")
   if not m then return {active=false} end
   local d=require("winter.more_cfg").earth
   return {active=true,enemyDuration=d.enemy,allyDuration=d.ally}
  end,
  actions={
   {
    id="es.test_pull_enemy",label="ES: Полярность (враг 7с) + стрелок",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"earth_spirit")
     if not m then return false,err end
     m.on[3]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local target=findNearestEnemy(h,ctx,900)
     if not target then
      local spawned=ctx.tools:spawnCatalogUnit("wolf","enemy",1,h,GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*420,h))
      target=spawned and spawned[1]
     end
     if not target then return false,"Не удалось найти/создать врага" end
     local ab=h:FindAbilityByName("wc_gripstone")
     if not ab then return false,"Способность wc_gripstone не найдена" end
     ab:EndCooldown()
     h:SetCursorCastTarget(target)
     ab:OnSpellStart()
     return true,"Применена Полярность (притягивание 7с) на врага"
    end,
   },
   {
    id="es.test_push_ally",label="ES: Полярность (союзник 5с) + вражеский стрелок",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"earth_spirit")
     if not m then return false,err end
     m.on[3]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local ab=h:FindAbilityByName("wc_gripstone")
     if not ab then return false,"Способность wc_gripstone не найдена" end
     ab:EndCooldown()
     local ally=ctx.targetUnit
     if not isAlive(ally) or ally:GetTeamNumber()~=h:GetTeamNumber() then ally=h end
     h:SetCursorCastTarget(ally)
     ab:OnSpellStart()
     local shooterPos=GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*480,h)
     ctx.tools:spawnCatalogUnit("vhoul","enemy",1,h,shooterPos)
     return true,"Применена Полярность (отражение 5с) + создан стрелок Vhoul"
    end,
   },
  },
 })

 -- =========================================================================
 -- 4. Templar Assassin Test Tools (Materialization Walls)
 -- =========================================================================
 TT:registerProvider({
  id="hero_ta_tools",
  title="Герой: Templar Assassin (Стены Psi Blades)",
  category="heroes",
  kind="hero",
  getState=function(ctx)
   local m=getHeroMod(ctx,"templar_assassin")
   if not m then return {active=false} end
   return {active=true,wallCount=m.rays and #m.rays or 0}
  end,
  actions={
   {
    id="ta.place_prism",label="TA: поставить призму перед собой",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"templar_assassin")
     if not m then return false,err end
     local h=ctx.hero
     local ab=h:FindAbilityByName("templar_assassin_psionic_trap")
     if not ab or ab:GetLevel()<1 then return false,"Сначала изучите способность" end
     ab:EndCooldown()
     h:CastAbilityOnPosition(GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*400,h),ab,ctx.playerId)
     return true,"Отдан приказ на применение"
    end,
   },
   {
    id="ta.test_wall_burst",label="TA: Тестовый веер стен (проверка слияния)",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"templar_assassin")
     if not m then return false,err end
     m.on[4]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local rays=require("winter.rays")
     local p=h:GetAbsOrigin()+h:GetForwardVector()*160
     local fwd=h:GetForwardVector()
     local psi=h:FindAbilityByName("templar_assassin_psi_blades")
     -- Fire 4 close slightly-varied rays to verify clean merging without broom clumping
     for _,angDeg in ipairs({0,6,-5,45}) do
      local rad=math.rad(angDeg)
      local dir=Vector(fwd.x*math.cos(rad)-fwd.y*math.sin(rad),fwd.x*math.sin(rad)+fwd.y*math.cos(rad),0)
      rays.add(m,psi,p,p+dir*650,150)
     end
     return true,"Создана тестовая серия лучей (активных стен: "..tostring(m.rays and #m.rays or 0)..")"
    end,
   },
   {
    id="ta.clear_walls",label="TA: Очистить стены Psi Blades",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"templar_assassin")
     if not m then return false,err end
     require("winter.rays").clearAll(m)
     return true,"Стены Psi Blades очищены"
    end,
   },
  },
 })

 -- =========================================================================
 -- 5. Primal Beast Test Tools (+200 Max Speed = 950)
 -- =========================================================================
 TT:registerProvider({
  id="hero_primal_beast_tools",
  title="Герой: Primal Beast (Лимит скорости 950)",
  category="heroes",
  kind="hero",
  getState=function(ctx)
   local m=getHeroMod(ctx,"primal_beast")
   if not m then return {active=false} end
   return {
    active=true,
    speed=ctx.hero:GetMoveSpeedModifier(ctx.hero:GetBaseMoveSpeed(),false),
    cap=require("winter.complex_cfg").run.cap,
   }
  end,
  actions={
   {
    id="pb.max_speed_ramp",label="Primal Beast: Мгновенный разгон до 950",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"primal_beast")
     if not m then return false,err end
     m.on[1]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local cap=require("winter.complex_cfg").run.cap
     local mod=h:FindModifierByName("modifier_wc_momentum") or h:AddNewModifier(h,h:FindAbilityByName("wc_momentum"),"modifier_wc_momentum",{})
     if mod then
      local base=math.max(100,h:GetMoveSpeedModifier(h:GetBaseMoveSpeed(),false)-(mod:GetStackCount() or 0))
      mod.time=12
      mod.bonus=math.max(0,cap-base)
      mod:SetStackCount(math.floor(mod.bonus+0.5))
     end
     local cur=h:GetMoveSpeedModifier(h:GetBaseMoveSpeed(),false)
     return true,("Primal Beast скорость: %d / %d"):format(math.floor(cur+0.5),cap)
    end,
   },
   {
    id="pb.reset_momentum",label="Primal Beast: Сбросить разгон",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"primal_beast")
     if not m then return false,err end
     local mod=ctx.hero:FindModifierByName("modifier_wc_momentum")
     if mod then mod.time=0 mod.bonus=0 mod:SetStackCount(0) end
     return true,"Разгон Primal Beast сброшен"
    end,
   },
  },
 })

 -- =========================================================================
 -- 6. Drow Ranger Test Tools (All 4 Gifts: Snowman, Gust Wall, Slide MS, 500% Mark)
 -- =========================================================================
 TT:registerProvider({
  id="hero_drow_tools",
  title="Герой: Drow Ranger (Все 4 подарка)",
  category="heroes",
  kind="hero",
  getState=function(ctx)
   local m=getHeroMod(ctx,"drow_ranger")
   if not m then return {active=false} end
   local wallCount=0
   for _ in pairs(m.walls or {}) do wallCount=wallCount+1 end
   return {
    active=true,
    gifts=m.on,
    walls=wallCount,
    marks=m.markCount or 0,
    sliding=ctx.hero and ctx.hero.wcDrowSlideSession~=nil or false,
   }
  end,
  actions={
   {
    id="drow.apply_frost_stack",label="Drow G1: +1 стак снеговика на цель",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"drow_ranger")
     if not m then return false,err end
     m.on[1]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local frost=h:FindAbilityByName("drow_ranger_frost_arrows")
     if frost and frost:GetLevel()<1 then frost:SetLevel(1) end
     local target=findNearestEnemy(h,ctx,1200)
     if not target then
      target=require("winter.partners").spawnDummy(ctx.arena,GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*420,h))
     end
     if not target then return false,"Цель для снеговика не найдена" end
     require("winter.second_drow").stack(m,target)
     return true,"Наложен стак Frost Arrows (снеговик)"
    end,
   },
   {
    id="drow.test_gust_wall",label="Drow G2: Ледяная «П»-стена (Gust)",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"drow_ranger")
     if not m then return false,err end
     m.on[2]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local gust=h:FindAbilityByName("drow_ranger_wave_of_silence")
     if not gust then return false,"Способность drow_ranger_wave_of_silence не найдена" end
     if gust:GetLevel()<1 then gust:SetLevel(1) end
     gust:EndCooldown()
     local pos=GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*760,h)
     if h.CastAbilityOnPosition then
      h:CastAbilityOnPosition(pos,gust,ctx.playerId)
     else
      require("winter.second_drow").wall(m,gust)
     end
     return true,"Запущен Gust с ледяной «П»-стеной"
    end,
   },
   {
    id="drow.test_slide_multishot",label="Drow G3: Скользящий Multishot назад",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"drow_ranger")
     if not m then return false,err end
     m.on[3]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local ms=h:FindAbilityByName("drow_ranger_multishot")
     if ms and ms:GetLevel()<1 then ms:SetLevel(1) end
     ctx.gifts.sync(ctx.playerId,m)
     local slideAb=h:FindAbilityByName("wc_drow_slide_multishot")
     if not slideAb then return false,"Способность wc_drow_slide_multishot не найдена" end
     slideAb:EndCooldown()
     local target=findNearestEnemy(h,ctx,1200)
     local pos=target and target:GetAbsOrigin() or GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*600,h)
     if h.CastAbilityOnPosition then
      h:CastAbilityOnPosition(pos,slideAb,ctx.playerId)
     elseif slideAb.OnSpellStart then
      slideAb:OnSpellStart()
     end
     return true,"Запущен скользящий Multishot"
    end,
   },
   {
    id="drow.test_marksmanship_target",label="Drow G4: Наложить метку 500% Marksmanship",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"drow_ranger")
     if not m then return false,err end
     m.on[4]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     local ult=h:FindAbilityByName("drow_ranger_marksmanship")
     if ult and ult:GetLevel()<1 then ult:SetLevel(1) end
     local target=findNearestEnemy(h,ctx,h.Script_GetAttackRange and h:Script_GetAttackRange() or 625)
     if not target then
      target=require("winter.partners").spawnDummy(ctx.arena,GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*420,h))
     end
     if not target then return false,"Цель для метки Marksmanship не найдена" end
     local ok=require("winter.second_drow").markTarget(m,target,6.0)
     return ok,ok and "Наложена метка Marksmanship (500% на автоатаку)" or "Не удалось наложить метку"
    end,
   },
   {
    id="drow.cleanup_all",label="Drow: Очистить стены, снеговиков и метки",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"drow_ranger")
     if not m then return false,err end
     require("winter.second_drow").cleanup(m,"cleanup")
     return true,"Все эффекты Drow очищены"
    end,
   },
  },
 })

 -- =========================================================================
 -- 7. Batrider Test Tools (Bombardment Projectiles & Ground AoE Indicators)
 -- =========================================================================
 TT:registerProvider({
  id="hero_batrider_tools",
  title="Герой: Batrider (Бомбардировка VFX)",
  category="heroes",
  kind="hero",
  actions={
   {
    id="batrider.test_salvo",label="Batrider: Тестовый залп 3 бомб",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local m,err=getHeroMod(ctx,"batrider")
     if not m then return false,err end
     m.on[2]=1 ctx.gifts.sync(ctx.playerId,m)
     local h=ctx.hero
     if not m.air then
      local airAb=h:FindAbilityByName("wc_airraid")
      if not airAb then return false,"Способность wc_airraid не найдена" end
      airAb:EndCooldown()
      airAb:OnSpellStart()
     end
     local salvo=h:FindAbilityByName("wc_salvo")
     if not salvo then return false,"Способность wc_salvo не найдена" end
     salvo:EndCooldown()
     local dropPos=GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*520,h)
     h:CastAbilityOnPosition(dropPos,salvo,ctx.playerId)
     return true,"Запущен тестовый залп 3 бомб Batrider"
    end,
   },
  },
 })

 -- =========================================================================
 -- 8. Pudge Junior Utility AI Test Tools (§12 full requirements)
 -- =========================================================================
 local function getPudgeJunior(ctx)
  local m,err=getHeroMod(ctx,"pudge")
  if not m then return nil,nil,nil,err end
  if m.on[4]~=1 then m.on[4]=1 ctx.gifts.sync(ctx.playerId,m) end
  if not isAlive(m.son) then
   m.nextSon=nil
   require("winter.roster").call(m,"tick")
  end
  if not isAlive(m.son) then return m,nil,nil,"Пудж Младший сейчас не активен или мёртв" end
  local ai=m.sonAI
  if not ai then return m,m.son,nil,"Utility AI Пуджа Младшего не инициализирован" end
  return m,m.son,ai,nil
 end

 TT:registerProvider({
  id="hero_pudge_junior_tools",
  title="ИИ: Пудж Младший (Utility AI)",
  category="heroes",
  kind="hero",
  getState=function(ctx)
   local m=getHeroMod(ctx,"pudge")
   if not m or not m.sonAI then return {active=false} end
   local diag=m.sonAI:getDiagnostics()
   diag.active=true
   diag.sonAlive=isAlive(m.son)
   diag.sonHp=isAlive(m.son) and m.son:GetHealth() or 0
   diag.sonMaxHp=isAlive(m.son) and m.son:GetMaxHealth() or 1
   return diag
  end,
  actions={
   {
    id="pudge_junior.spawn",label="Пудж Мл.: создать",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local _,son,ai,err=getPudgeJunior(ctx)
     return ai~=nil,err or "Пудж-младший активен"
    end,
   },
   {
    id="pudge_junior.toggle_ai",label="Пудж Мл.: Вкл/выкл ИИ",category="heroes",requiresTarget="hero",
    params={{name="enabled",type="string",default="toggle"}},
    run=function(ctx,params)
     local _,_,ai,err=getPudgeJunior(ctx)
     if not ai then return false,err end
     local want=not ai.enabled
     if params.enabled=="on" or params.enabled==true or params.enabled=="1" then want=true
     elseif params.enabled=="off" or params.enabled==false or params.enabled=="0" then want=false end
     ai:setEnabled(want)
     return true,"ИИ Пуджа Младшего: "..(ai.enabled and "ВКЛ" or "ВЫКЛ")
    end,
   },
   {
    id="pudge_junior.set_target",label="Пудж Мл.: Назначить цель",category="heroes",requiresTarget="hero",
    params={{name="clear",type="boolean",default=false}},
    run=function(ctx,params)
     local _,_,ai,err=getPudgeJunior(ctx)
     if not ai then return false,err end
     if params.clear then
      ai:setForcedTarget(nil)
      return true,"Принудительная цель Пуджа Младшего сброшена"
     end
     local target=findNearestEnemy(ctx.hero,ctx,1400)
     if not target then return false,"Нет живого врага для назначения целью" end
     ai:setForcedTarget(target)
     return true,"Назначена цель: "..(target.GetUnitName and target:GetUnitName() or "enemy")
    end,
   },
   {
    id="pudge_junior.force_hook",label="Пудж Мл.: Принудительный Hook",category="heroes",requiresTarget="hero",
    params={{name="reverse",type="boolean",default=false}},
    run=function(ctx,params)
     local m,son,ai,err=getPudgeJunior(ctx)
     if not ai then return false,err end
     local target=findNearestEnemy(son,ctx,1250)
     local pos=target and target:GetAbsOrigin() or (son:GetAbsOrigin()+son:GetForwardVector()*650)
     local PJ=require("winter.ai.pudge_junior_ai")
     local ok,msg=PJ.castHookOn({son=son,father=ctx.hero},pos,params.reverse==true)
     return ok,ok and "Пудж Мл. применил Hook" or ("Hook недоступен: "..tostring(msg))
    end,
   },
   {
    id="pudge_junior.force_rot",label="Пудж Мл.: Переключить Rot",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local _,son,_,err=getPudgeJunior(ctx)
     if not son then return false,err end
     local rot=son:FindAbilityByName("pudge_rot")
     if not rot or rot:GetLevel()<1 then return false,"Rot не изучен" end
     rot:ToggleAbility()
     return true,"Пудж Мл. Rot: "..(rot:GetToggleState() and "ВКЛ" or "ВЫКЛ")
    end,
   },
   {
    id="pudge_junior.force_flesh_heap",label="Пудж Мл.: Применить Meat Shield",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local _,son,_,err=getPudgeJunior(ctx)
     if not son then return false,err end
     local ab=son:FindAbilityByName("pudge_flesh_heap")
     if not ab or ab:GetLevel()<1 then return false,"Flesh Heap не изучен" end
     ab:EndCooldown()
     son:CastAbilityNoTarget(ab,ctx.hero:GetPlayerOwnerID())
     return true,"Пудж Мл. применил Meat Shield"
    end,
   },
   {
    id="pudge_junior.force_dismember",label="Пудж Мл.: Применить Dismember",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local _,son,_,err=getPudgeJunior(ctx)
     if not son then return false,err end
     local target=findNearestEnemy(son,ctx,500)
     if not target then return false,"Нет врага рядом для Dismember" end
     local ab=son:FindAbilityByName("pudge_dismember")
     if not ab or ab:GetLevel()<1 then return false,"Dismember не изучен" end
     ab:EndCooldown()
     son:CastAbilityOnTarget(target,ab,ctx.hero:GetPlayerOwnerID())
     return true,"Пудж Мл. применил Dismember"
    end,
   },
   {
    id="pudge_junior.reset_ai",label="Пудж Мл.: Сброс состояния ИИ",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local _,_,ai,err=getPudgeJunior(ctx)
     if not ai then return false,err end
     ai:reset(nil)
     return true,"Состояние Utility AI Пуджа Младшего сброшено"
    end,
   },
   {
    id="pudge_junior.inspect_ai",label="Пудж Мл.: Диагностика ИИ и лог решений",category="heroes",requiresTarget="hero",
    run=function(ctx)
     local _,_,ai,err=getPudgeJunior(ctx)
     if not ai then return false,err end
     local d=ai:getDiagnostics()
     local msg=string.format("AI=%s | action=%s (%.2f) | target=%s | reason=%s",
      d.enabled and "ON" or "OFF",d.currentAction,d.currentScore,d.currentTarget~="" and d.currentTarget or "-",d.currentReason)
     print("[WC][PudgeJuniorAI] "..msg)
     for _,entry in ipairs(d.recentDecisions or {}) do
      print(string.format("  [%.1fs] %s (%.2f) target=%s :: %s",entry.time,entry.action,entry.score,entry.target,entry.reason))
     end
     return true,msg
    end,
   },
  },
 })
end

return M
