-- Universal Test Tools registrations for classic Encounters #1 (Wolf Pack) and #2 (Winter Spirits).
-- Exposes forced Blood Rite, Bloodrage, The Calling, Spirit Siphon, individual unit spawning, and cleanup.
local Combat=require("winter.combat")

local M={}

local function isAlive(u)
 return u~=nil and (type(u)~="userdata" or not u:IsNull()) and (not u.IsAlive or u:IsAlive())
end

local function findUnitByKind(ctx,kind)
 if isAlive(ctx.targetUnit) and (ctx.targetUnit.wc==kind or ctx.targetUnit.wcTestKind==kind) then
  return ctx.targetUnit
 end
 for _,u in ipairs((ctx.tools and ctx.tools.spawnedUnits) or {}) do
  if isAlive(u) and (u.wc==kind or u.wcTestKind==kind) then return u end
 end
 for _,u in ipairs((ctx.arena and ctx.arena.foes) or {}) do
  if isAlive(u) and u.wc==kind then return u end
 end
 return nil
end

function M.init(TT)
 TT=TT or (GameRules and GameRules.WinterTestTools)
 if not TT then return end

 -- Upgrade core captain catalog entries with forced test abilities
 TT:registerUnit({
  kind="blood",title="Bloodseeker (Капитан)",encounterId="wolf",category="captain",
  abilities={
   {id="blood_rite",label="Blood Rite (75% R / 150% delay)",run=function(u,ctx) return Combat.forceZone(u,ctx.hero) end},
   {id="bloodrage",label="Bloodrage",run=function(u,ctx) return Combat.forceCaptainSpell(u,u) end},
  },
 })
 TT:registerUnit({
  kind="prophet",title="Death Prophet (Капитан)",encounterId="ghost",category="captain",
  abilities={
   {id="the_calling",label="The Calling (Muerta)",run=function(u,ctx) return Combat.forceZone(u,ctx.hero) end},
   {id="spirit_siphon",label="Spirit Siphon",run=function(u,ctx) return Combat.forceCaptainSpell(u,ctx.hero) end},
  },
 })

 -- Provider 1: Wolf Pack (§2.3.1)
 TT:registerProvider({
  id="wolf",title="Волчья стая",category="encounters",kind="encounter",
  actions={
   {id="wolf.start",label="Запустить Волчью стаю",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="wolf"}) end},
   {id="wolf.stop",label="Остановить Волчью стаю",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="wolf.restart",label="Перезапустить Волчью стаю",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="wolf" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="wolf.spawn_wolf",label="Создать малого волка",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="wolf",side="enemy",count=p.count or 1}) end},
   {id="wolf.spawn_alpha",label="Создать вожака волков",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="alpha",side="enemy",count=p.count or 1}) end},
   {id="wolf.spawn_vhoul",label="Создать Vhoul Assassin",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="vhoul",side="enemy",count=p.count or 1}) end},
   {id="wolf.spawn_blood",label="Создать капитана Bloodseeker",params={{name="count",type="number",default=1,min=1,max=3}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="blood",side="enemy",count=p.count or 1}) end},
   {id="wolf.cast_blood_rite",label="Bloodseeker: Blood Rite",isAvailable=function(ctx) return findUnitByKind(ctx,"blood")~=nil end,run=function(ctx) return Combat.forceZone(findUnitByKind(ctx,"blood"),ctx.hero) end},
   {id="wolf.cast_bloodrage",label="Bloodseeker: Bloodrage",isAvailable=function(ctx) return findUnitByKind(ctx,"blood")~=nil end,run=function(ctx) return Combat.forceCaptainSpell(findUnitByKind(ctx,"blood"),findUnitByKind(ctx,"blood")) end},
   {id="wolf.clear_all",label="Очистить Волчью стаю",run=function(ctx) Combat.clear() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })

 -- Provider 2: Winter Spirits (§2.3.2)
 TT:registerProvider({
  id="ghost",title="Духи зимней ночи",category="encounters",kind="encounter",
  actions={
   {id="ghost.start",label="Запустить Духов зимней ночи",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId="ghost"}) end},
   {id="ghost.stop",label="Остановить Духов",requiresTarget="encounter",run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end},
   {id="ghost.restart",label="Перезапустить Духов",run=function(ctx) ctx.tools.selectedEncounter[ctx.playerId]="ghost" return ctx.tools:execute(ctx.playerId,"encounter.restart",{}) end},
   {id="ghost.spawn_ghost",label="Создать малого духа",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="ghost",side="enemy",count=p.count or 1}) end},
   {id="ghost.spawn_wraith",label="Создать большого духа",params={{name="count",type="number",default=1,min=1,max=10}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="wraith",side="enemy",count=p.count or 1}) end},
   {id="ghost.spawn_prophet",label="Создать капитана Death Prophet",params={{name="count",type="number",default=1,min=1,max=3}},run=function(ctx,p) return ctx.tools:execute(ctx.playerId,"unit.spawn",{kind="prophet",side="enemy",count=p.count or 1}) end},
   {id="ghost.cast_the_calling",label="Death Prophet: The Calling",isAvailable=function(ctx) return findUnitByKind(ctx,"prophet")~=nil end,run=function(ctx) return Combat.forceZone(findUnitByKind(ctx,"prophet"),ctx.hero) end},
   {id="ghost.cast_spirit_siphon",label="Death Prophet: Spirit Siphon",isAvailable=function(ctx) return findUnitByKind(ctx,"prophet")~=nil end,run=function(ctx) return Combat.forceCaptainSpell(findUnitByKind(ctx,"prophet"),ctx.hero) end},
   {id="ghost.clear_all",label="Очистить Духов",run=function(ctx) Combat.clear() return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end},
  },
 })
end

return M
