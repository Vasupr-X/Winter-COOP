-- Universal Server-Side Test Tools Registry & Unified Action Executor (Hero Tools / Sandbox style).
-- Single source of truth shared by both Panorama UI (wc_dev_action / wc_dev_state) and chat fallback (dev.lua).
-- Strictly restricted to test mode; all permission checks are enforced on the server.
local Mode=require("winter.mode_cfg")
local Mods=require("winter.test_tools_modifiers")
local BossImmunity=require("winter.boss_immunity")

local TT={}
TT.__index=TT

TT.CATEGORIES={
 {id="heroes",label="Герои",order=1},
 {id="encounters",label="Столкновения",order=2},
 {id="bosses",label="Боссы",order=3},
 {id="units",label="Юниты",order=4},
 {id="rules",label="Правила игры",order=5},
 {id="debug",label="Отладка",order=6},
 {id="economy",label="Экономика",order=7},
 {id="npcs",label="NPC / События",order=8},
 {id="evacuation",label="Эвакуация",order=9},
 {id="ai_director",label="AI Директор",order=10},
 {id="group_ai",label="Групповой ИИ",order=11},
 {id="mirror",label="Копии / Дуэли",order=12},
}

local function now()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

local function isValid(u)
 return u~=nil and (not u.IsNull or not u:IsNull())
end

local function isAlive(u)
 if not isValid(u) then return false end
 if u.IsAlive then return u:IsAlive() end
 return u.alive~=false
end

local function entIndex(u)
 if not isValid(u) then return nil end
 if u.entindex then return u:entindex() end
 return u.id
end

local function getPos(u)
 if not isValid(u) then return {x=0,y=0,z=0} end
 if u.GetAbsOrigin then
  local p=u:GetAbsOrigin()
  return {x=p.x,y=p.y,z=p.z}
 end
 return u.pos or {x=0,y=0,z=0}
end

local function clamp(v,lo,hi)
 local n=tonumber(v) or lo
 if n<lo then return lo end
 if n>hi then return hi end
 return n
end

local function copyParamsSchema(params)
 local out={}
 for i,p in ipairs(params or {}) do
  out[i]={
   name=p.name,
   label=p.label or p.name,
   type=p.type or "string",
   default=p.default,
   min=p.min,
   max=p.max,
   options=p.options,
  }
 end
 return out
end

function TT.new(deps)
 deps=deps or {}
 local self=setmetatable({
  s=deps.runState,
  team=deps.team or {},
  arena=deps.arena,
  gifts=deps.gifts,
  run=deps.run,
  hall=deps.hall,
  encounters=deps.encounters,
  actions={},          -- [actionId] = actionSpec
  actionOrder={},      -- deterministic list of actionIds
  providers={},        -- [providerId] = providerSpec
  providerOrder={},    -- deterministic list of providerIds
  unitCatalog={},      -- [kind] = unitSpec
  unitCatalogOrder={}, -- deterministic list of kinds
  spawnedUnits={},     -- tracked test units spawned via panel/chat
  selectedUnit={},     -- [playerId] = entindex
  selectedEncounter={},-- [playerId] = encounterId
  selectedBoss={},     -- [playerId] = bossId
  lastBossAttack={},   -- [bossId] = { patternId=..., hint=... }
  rules={
   godmode=false,
   freeSpells=false,
   enemyAiEnabled=true,
   bossAutoAttacks=true,
   timescale=1.0,
  },
  lastError=nil,
  recentErrors={},
  lastResult=nil,
  listenersRegistered=false,
 },TT)
 self:_registerCoreUnits()
 self:_registerCoreActions()
 return self
end

function TT:bind(deps)
 if deps.runState then self.s=deps.runState end
 if deps.team then self.team=deps.team end
 if deps.arena then self.arena=deps.arena end
 if deps.gifts then self.gifts=deps.gifts end
 if deps.run then self.run=deps.run end
 if deps.hall then self.hall=deps.hall end
 if deps.encounters then self.encounters=deps.encounters end
end

-- =========================================================================
-- 1. Permission Gate & Registry API
-- =========================================================================

function TT:isAllowed(playerId)
 if not Mode.cfg().testCommands then
  return false,"Тестовые инструменты отключены в игровом режиме"
 end
 if not PlayerResource then return true,nil end
 local tools=IsInToolsMode and IsInToolsMode()
 local solo=PlayerResource.GetPlayerCountForTeam and (PlayerResource:GetPlayerCountForTeam(DOTA_TEAM_GOODGUYS)<=1)
 if tools or playerId==0 or solo then
  return true,nil
 end
 return false,"Недостаточно прав для тестовых инструментов"
end

function TT:recordError(msg,actionId,playerId)
 local entry={time=now(),actionId=actionId or "",playerId=playerId or -1,message=tostring(msg)}
 self.lastError=entry
 self.recentErrors[#self.recentErrors+1]=entry
 if #self.recentErrors>16 then table.remove(self.recentErrors,1) end
 return entry
end

-- Register a single action in the universal registry.
-- spec = { id, label, category, providerId?, params?, requiresTarget?, isAvailable?, run }
function TT:registerAction(spec)
 assert(type(spec)=="table" and type(spec.id)=="string","registerAction requires spec with string id")
 assert(type(spec.category)=="string","registerAction requires category")
 assert(type(spec.run)=="function","registerAction requires run(ctx, params)")
 if not self.actions[spec.id] then
  self.actionOrder[#self.actionOrder+1]=spec.id
 end
 self.actions[spec.id]={
  id=spec.id,
  label=spec.label or spec.id,
  category=spec.category,
  providerId=spec.providerId or "core",
  params=copyParamsSchema(spec.params),
  requiresTarget=spec.requiresTarget or "none",
  isAvailable=spec.isAvailable,
  run=spec.run,
 }
 return self.actions[spec.id]
end

-- Register a content provider (hero, encounter, boss, or subsystem) and all its actions.
-- spec = { id, title, category, kind?, actions?, getState? }
function TT:registerProvider(spec)
 assert(type(spec)=="table" and type(spec.id)=="string","registerProvider requires spec with string id")
 if not self.providers[spec.id] then
  self.providerOrder[#self.providerOrder+1]=spec.id
 end
 local entry={
  id=spec.id,
  title=spec.title or spec.id,
  category=spec.category or "encounters",
  kind=spec.kind or spec.category or "custom",
  actionIds={},
  getState=spec.getState,
 }
 for _,act in ipairs(spec.actions or {}) do
  act.providerId=spec.id
  act.category=act.category or entry.category
  self:registerAction(act)
  entry.actionIds[#entry.actionIds+1]=act.id
 end
 self.providers[spec.id]=entry
 return entry
end

-- Register a spawnable unit type into the universal unit catalog.
-- spec = { kind, unitName?, title, encounterId?, category?, supportsAlly?, supportsEnemy?, abilities? }
function TT:registerUnit(spec)
 assert(type(spec)=="table" and type(spec.kind)=="string","registerUnit requires spec with string kind")
 if not self.unitCatalog[spec.kind] then
  self.unitCatalogOrder[#self.unitCatalogOrder+1]=spec.kind
 end
 self.unitCatalog[spec.kind]={
  kind=spec.kind,
  unitName=spec.unitName or ("npc_winter_"..spec.kind),
  title=spec.title or spec.kind,
  encounterId=spec.encounterId or "general",
  category=spec.category or "ordinary",
  supportsAlly=spec.supportsAlly~=false,
  supportsEnemy=spec.supportsEnemy~=false,
  abilities=spec.abilities or {},
  onSpawn=spec.onSpawn,
 }
 return self.unitCatalog[spec.kind]
end

-- =========================================================================
-- 2. Context Resolution & Unified Execution Pipeline
-- =========================================================================

function TT:_resolveUnitByEntIndex(idx)
 if not idx then return nil end
 if EntIndexToHScript then
  local u=EntIndexToHScript(tonumber(idx) or -1)
  if isValid(u) then return u end
 end
 for i=#self.spawnedUnits,1,-1 do
  local u=self.spawnedUnits[i]
  if not isValid(u) then
   table.remove(self.spawnedUnits,i)
  elseif entIndex(u)==idx or tostring(entIndex(u))==tostring(idx) then
   return u
  end
 end
 if self.arena and self.arena.foes then
  for _,u in ipairs(self.arena.foes) do
   if isValid(u) and (entIndex(u)==idx or tostring(entIndex(u))==tostring(idx)) then return u end
  end
 end
 return nil
end

function TT:_buildActionContext(playerId,params)
 local hero=self.team and self.team[playerId] or nil
 if not isValid(hero) and PlayerResource and PlayerResource.GetSelectedHeroEntity then
  hero=PlayerResource:GetSelectedHeroEntity(playerId)
 end
 local targetIdx=(params and params.targetEntIndex) or self.selectedUnit[playerId]
 local targetUnit=self:_resolveUnitByEntIndex(targetIdx)
 local EM=self.encounters or (GameRules and GameRules.WinterEncounters)
 local encState=EM and EM:getState() or nil
 local bossList=(EM and EM.bosses and EM.bosses:getBosses()) or {}
 local activeBoss=bossList[1]
 local chosenBossId=(params and params.bossId) or self.selectedBoss[playerId]
 if chosenBossId and EM and EM.bosses and EM.bosses:getBoss(chosenBossId) then
  activeBoss=EM.bosses:getBoss(chosenBossId)
 end
 return {
  tools=self,
  playerId=playerId,
  hero=hero,
  targetUnit=targetUnit,
  targetEntIndex=targetIdx,
  encounters=EM,
  encounterState=encState,
  boss=activeBoss,
  runState=self.s,
  team=self.team,
  arena=self.arena,
  gifts=self.gifts,
  run=self.run,
  hall=self.hall,
 }
end

function TT:_checkTargetRequirement(act,ctx)
 local req=act.requiresTarget or "none"
 if req=="none" then return true,nil end
 if req=="hero" then
  if not isValid(ctx.hero) then return false,"Герой игрока не найден" end
  return true,nil
 elseif req=="unit" then
  if not isValid(ctx.targetUnit) or not isAlive(ctx.targetUnit) then
   return false,"Требуется выбрать живого юнита"
  end
  return true,nil
 elseif req=="boss" then
  if not ctx.boss or not isAlive(ctx.boss.entity) then
   return false,"Активный живой босс не найден"
  end
  return true,nil
 elseif req=="encounter" then
  if not ctx.encounterState or not ctx.encounterState.active then
   return false,"Нет активного столкновения"
  end
  return true,nil
 end
 return true,nil
end

function TT:isActionAvailable(actionId,playerId,params)
 local act=self.actions[actionId]
 if not act then return false,"Неизвестное действие: "..tostring(actionId) end
 local allowed,why=self:isAllowed(playerId)
 if not allowed then return false,why end
 local ctx=self:_buildActionContext(playerId,params)
 local okTarget,targetErr=self:_checkTargetRequirement(act,ctx)
 if not okTarget then return false,targetErr end
 if act.isAvailable then
  local callOk,res,reason=pcall(act.isAvailable,ctx,params or {})
  if not callOk then return false,"Ошибка проверки доступности: "..tostring(res) end
  if res==false then return false,reason or "Действие сейчас недоступно" end
 end
 return true,nil
end

function TT:execute(playerId,actionId,params)
 params=params or {}
 local allowed,permErr=self:isAllowed(playerId)
 if not allowed then
  self:recordError(permErr,actionId,playerId)
  self:pushState(playerId,false)
  return false,permErr
 end
 local act=self.actions[actionId]
 if not act then
  local msg="Неизвестное тестовое действие: "..tostring(actionId)
  self:recordError(msg,actionId,playerId)
  self:pushState(playerId,false)
  return false,msg
 end
 local ctx=self:_buildActionContext(playerId,params)
 local okTarget,targetErr=self:_checkTargetRequirement(act,ctx)
 if not okTarget then
  self:recordError(targetErr,actionId,playerId)
  self:pushState(playerId,false)
  return false,targetErr
 end
 if act.isAvailable then
  local callOk,avail,reason=pcall(act.isAvailable,ctx,params)
  if not callOk or avail==false then
   local msg=(not callOk) and tostring(avail) or (reason or "Действие недоступно")
   self:recordError(msg,actionId,playerId)
   self:pushState(playerId,false)
   return false,msg
  end
 end
 local ok,resOrErr,detail=pcall(act.run,ctx,params)
 if not ok then
  self:recordError(resOrErr,actionId,playerId)
  self:pushState(playerId,false)
  return false,tostring(resOrErr)
 end
 if resOrErr==false then
  local msg=detail or "Действие отклонено"
  self:recordError(msg,actionId,playerId)
  self:pushState(playerId,false)
  return false,msg
 end
 self.lastResult={time=now(),actionId=actionId,message=tostring(detail or resOrErr or "OK")}
 self:pushState(playerId,false)
 return true,self.lastResult.message
end

-- =========================================================================
-- 3. Dynamic Manifest & Live State Serialization (Panorama Contract)
-- =========================================================================

function TT:_openHallIfNeeded()
 local H=self.hall
 if H and not H.open then
  for _,g in ipairs(H.gates or {}) do if g.e and UTIL_Remove then UTIL_Remove(g.e) end end
  for _,b in ipairs(H.blocks or {}) do if UTIL_Remove then UTIL_Remove(b) end end
  H.open=true
 end
end

function TT:_trackSpawnedUnit(u,kind,side)
 if not isValid(u) then return end
 u.wcTestUnit=true
 u.wcTestKind=kind
 u.wcTestSide=side or "enemy"
 self.spawnedUnits[#self.spawnedUnits+1]=u
 if self.arena and self.arena.units then
  local found=false
  for _,x in ipairs(self.arena.units) do if x==u then found=true break end end
  if not found then self.arena.units[#self.arena.units+1]=u end
 end
end

function TT:_pruneSpawnedUnits()
 local out={}
 for i=#self.spawnedUnits,1,-1 do
  local u=self.spawnedUnits[i]
  if not isValid(u) or not isAlive(u) then
   table.remove(self.spawnedUnits,i)
  end
 end
 local seen={}
 for _,u in ipairs(self.spawnedUnits) do
  local idx=entIndex(u)
  if idx and not seen[idx] then
   seen[idx]=true
   local spec=self.unitCatalog[u.wcTestKind or u.wc or ""]
   local abils={}
   for _,ab in ipairs(spec and spec.abilities or {}) do
    abils[#abils+1]={id=ab.id,label=ab.label}
   end
   out[#out+1]={
    entindex=idx,
    kind=u.wcTestKind or u.wc or "unit",
    unitName=u.GetUnitName and u:GetUnitName() or (u.unitName or "unit"),
    side=u.wcTestSide or "enemy",
    hp=u.GetHealth and u:GetHealth() or (u.hp or 0),
    maxHp=u.GetMaxHealth and u:GetMaxHealth() or (u.maxHp or 1),
    aiPaused=u.wcAiPaused==true,
    abilities=abils,
   }
  end
 end
 if self.arena and self.arena.foes then
  for _,u in ipairs(self.arena.foes) do
   local idx=entIndex(u)
   if isValid(u) and isAlive(u) and idx and not seen[idx] then
    seen[idx]=true
    local spec=self.unitCatalog[u.wc or ""]
    local abils={}
    for _,ab in ipairs(spec and spec.abilities or {}) do
     abils[#abils+1]={id=ab.id,label=ab.label}
    end
    out[#out+1]={
     entindex=idx,
     kind=u.wc or "foe",
     unitName=u.GetUnitName and u:GetUnitName() or (u.unitName or "foe"),
     side="enemy",
     hp=u.GetHealth and u:GetHealth() or (u.hp or 0),
     maxHp=u.GetMaxHealth and u:GetMaxHealth() or (u.maxHp or 1),
     aiPaused=u.wcAiPaused==true,
     abilities=abils,
    }
   end
  end
 end
 return out
end

function TT:buildManifest(playerId)
 local activeHeroes,deferredHeroes=Mode.roster()
 local EM=self.encounters or (GameRules and GameRules.WinterEncounters)
 local normalEncs,bossEncs={},{}
 if EM and EM.registry and EM.registry.list then
  for _,def in ipairs(EM.registry.list("normal")) do
   normalEncs[#normalEncs+1]={id=def.id,title=def.title or def.id}
  end
  for _,def in ipairs(EM.registry.list("boss")) do
   bossEncs[#bossEncs+1]={id=def.id,title=def.title or def.id}
  end
 end
 local catalog={}
 for _,kind in ipairs(self.unitCatalogOrder) do
  local u=self.unitCatalog[kind]
  local abils={}
  for _,ab in ipairs(u.abilities or {}) do abils[#abils+1]={id=ab.id,label=ab.label} end
  catalog[#catalog+1]={
   kind=u.kind,
   unitName=u.unitName,
   title=u.title,
   encounterId=u.encounterId,
   category=u.category,
   supportsAlly=u.supportsAlly,
   supportsEnemy=u.supportsEnemy,
   abilities=abils,
  }
 end
 local providers={}
 for _,pid in ipairs(self.providerOrder) do
  local p=self.providers[pid]
  providers[#providers+1]={id=p.id,title=p.title,category=p.category,kind=p.kind,actionIds=p.actionIds}
 end
 local actions={}
 for _,aid in ipairs(self.actionOrder) do
  local a=self.actions[aid]
  local avail=select(1,self:isActionAvailable(aid,playerId))
  actions[#actions+1]={
   id=a.id,
   label=a.label,
   category=a.category,
   providerId=a.providerId,
   params=a.params,
   requiresTarget=a.requiresTarget,
   available=avail==true,
  }
 end
 return {
  version=1,
  categories=TT.CATEGORIES,
  heroes={active=activeHeroes,deferred=deferredHeroes},
  encounters=normalEncs,
  bosses=bossEncs,
  unitCatalog=catalog,
  providers=providers,
  actions=actions,
 }
end

function TT:buildLiveState(playerId)
 local ctx=self:_buildActionContext(playerId)
 local h=ctx.hero
 local heroState=nil
 if isValid(h) then
  local m=self.gifts and self.gifts.mods and self.gifts.mods[playerId] or nil
  local giftsOn={}
  if m and m.on then
   for i=1,(m.limit or 4) do giftsOn[i]=m.on[i] or 0 end
  end
  heroState={
   unitName=h.GetUnitName and h:GetUnitName() or (h.unitName or "unknown"),
   alive=isAlive(h),
   level=h.GetLevel and h:GetLevel() or 1,
   hp=h.GetHealth and h:GetHealth() or (h.hp or 0),
   maxHp=h.GetMaxHealth and h:GetMaxHealth() or (h.maxHp or 1),
   mana=h.GetMana and h:GetMana() or (h.mana or 0),
   maxMana=h.GetMaxMana and h:GetMaxMana() or (h.maxMana or 0),
   gold=h.GetGold and h:GetGold() or (h.gold or 0),
   scepter=h.HasScepter and h:HasScepter() or false,
   shard=h.HasModifier and h:HasModifier("modifier_item_aghanims_shard") or false,
   godmode=h.HasModifier and h:HasModifier("modifier_wc_test_godmode") or false,
   freeSpells=h.HasModifier and h:HasModifier("modifier_wc_test_no_cd") or false,
   gifts=giftsOn,
   giftLimit=m and m.limit or 4,
  }
 end

 local EM=ctx.encounters
 local encState=nil
 if ctx.encounterState and ctx.encounterState.active then
  encState={
   id=ctx.encounterState.id,
   title=ctx.encounterState.title,
   kind=ctx.encounterState.kind,
   wave=ctx.encounterState.wave or 0,
   active=true,
   enemyCount=self.arena and self.arena.foes and #self.arena.foes or 0,
   hazardCount=EM and EM.objects and #EM.objects:getHazards() or 0,
   objectCount=EM and EM.objects and EM.objects:countObjects({aliveOnly=true}) or 0,
  }
 end

 local bosses={}
 if EM and EM.bosses then
  for _,b in ipairs(EM.bosses:getBosses()) do
   local patIds={}
   for pid in pairs(b.patterns or {}) do patIds[#patIds+1]=pid end
   table.sort(patIds)
   bosses[#bosses+1]={
    id=b.id,
    kind=b.kind,
    phase=b.phase,
    phases=b.phaseOrder or {},
    patterns=patIds,
    alive=isAlive(b.entity),
    hp=isValid(b.entity) and b.entity.GetHealth and b.entity:GetHealth() or (isValid(b.entity) and b.entity.hp or 0),
    maxHp=isValid(b.entity) and b.entity.GetMaxHealth and b.entity:GetMaxHealth() or (isValid(b.entity) and b.entity.maxHp or 1),
    aiPaused=b.aiPaused==true,
    activeAttack=b.activeAttack and b.activeAttack.id or nil,
   }
  end
 end

 local providerStates={}
 for _,pid in ipairs(self.providerOrder) do
  local p=self.providers[pid]
  if p.getState then
   local ok,st=pcall(p.getState,ctx)
   if ok and st~=nil then providerStates[pid]=st end
  end
 end

 local T=nil
 local okT,traceMod=pcall(require,"winter.trace")
 if okT then T=traceMod end

 return {
  time=now(),
  mode=Mode.current,
  testAllowed=select(1,self:isAllowed(playerId))==true,
  hero=heroState,
  encounter=encState,
  selectedEncounter=self.selectedEncounter[playerId],
  selectedBoss=self.selectedBoss[playerId],
  selectedUnit=self.selectedUnit[playerId],
  bosses=bosses,
  units=self:_pruneSpawnedUnits(),
  providerStates=providerStates,
  rules={
   godmode=self.rules.godmode,
   freeSpells=self.rules.freeSpells,
   enemyAiEnabled=self.rules.enemyAiEnabled,
   bossAutoAttacks=self.rules.bossAutoAttacks,
   timescale=self.rules.timescale,
   hearts=(self.run and self.s) and self.run.hearts(self.s,playerId) or 0,
  },
  debug={
   logOn=T and T.on==true or false,
   lastError=self.lastError,
   recentErrors=self.recentErrors,
   lastResult=self.lastResult,
  },
 }
end

function TT:pushState(playerId,includeManifest)
 if not CustomGameEventManager or not PlayerResource then return end
 local player=PlayerResource:GetPlayer(playerId)
 if not player then return end
 local payload={
  state=self:buildLiveState(playerId),
 }
 if includeManifest then
  payload.manifest=self:buildManifest(playerId)
 end
 CustomGameEventManager:Send_ServerToPlayer(player,"wc_dev_state",payload)
end

function TT:registerPanoramaListeners()
 if self.listenersRegistered or not CustomGameEventManager then return end
 self.listenersRegistered=true
 CustomGameEventManager:RegisterListener("wc_dev_request_state",function(_,ev)
  local pid=ev and ev.PlayerID
  if pid==nil or not self:isAllowed(pid) then return end
  self:pushState(pid,tonumber(ev.includeManifest)~=0 and tonumber(ev.chunked)~=1)
  if tonumber(ev.includeManifest)~=0 and tonumber(ev.chunked)==1 then
   local pl=PlayerResource:GetPlayer(pid)
   local m=self:buildManifest(pid)
   -- Keep each Panorama event below network message limits.
   for _,key in ipairs({"categories","encounters","bosses","unitCatalog","providers","actions"}) do
    local list=m[key]
    m[key]=nil
    for i=1,#list,4 do
     local chunk={}
     for n=i,math.min(i+3,#list) do chunk[#chunk+1]=list[n] end
     CustomGameEventManager:Send_ServerToPlayer(pl,"wc_dev_state",{section=key,offset=i,rows=chunk})
    end
   end
   CustomGameEventManager:Send_ServerToPlayer(pl,"wc_dev_state",{manifest=m,chunked=1})
  end
 end)
 CustomGameEventManager:RegisterListener("wc_dev_action",function(_,ev)
  local pid=ev and ev.PlayerID
  if pid==nil then return end
  if not self:isAllowed(pid) or type(ev.actionId)~="string" or (ev.params and type(ev.params)~="table") then return end
  local actionId=ev and ev.actionId
  local params=(ev and ev.params) or {}
  for _,field in ipairs(self.actions[actionId] and self.actions[actionId].params or {}) do
   if field.type=="boolean" then
    local x=params[field.name]
    params[field.name]=x==true or x=="true" or x==1 or x=="1"
   end
  end
  if ev and ev.targetEntIndex then params.targetEntIndex=tonumber(ev.targetEntIndex) end
  local ok,msg=self:execute(pid,actionId,params)
  CustomGameEventManager:Send_ServerToPlayer(PlayerResource:GetPlayer(pid),"wc_dev_state",{feedback=tostring(msg),success=ok and 1 or 0})
 end)
end

-- =========================================================================
-- 4. Core Unit Catalog & Built-in 6 Sections Actions
-- =========================================================================

function TT:_registerCoreUnits()
 local base={
  {kind="wolf",title="Снежный волк",encounterId="wolf",category="ordinary"},
  {kind="alpha",title="Вожак стаи",encounterId="wolf",category="medium"},
  {kind="vhoul",title="Vhoul Assassin",encounterId="wolf",category="ordinary"},
  {kind="blood",title="Bloodseeker (Капитан)",encounterId="wolf",category="captain"},
  {kind="ghost",title="Малый дух",encounterId="ghost",category="ordinary"},
  {kind="wraith",title="Большой дух",encounterId="ghost",category="medium"},
  {kind="prophet",title="Death Prophet (Капитан)",encounterId="ghost",category="captain"},
 }
 for _,u in ipairs(base) do self:registerUnit(u) end
end

local function refreshHeroUnit(h,s,id,R)
 if not isValid(h) then return end
 if not isAlive(h) and h.RespawnHero then h:RespawnHero(false,false) if R and s then R.up(s,id) end end
 if h.SetHealth and h.GetMaxHealth then h:SetHealth(h:GetMaxHealth()) end
 if h.SetMana and h.GetMaxMana then h:SetMana(h:GetMaxMana()) end
 if h.GetAbilityCount then
  for i=0,h:GetAbilityCount()-1 do
   local a=h:GetAbilityByIndex(i)
   if a and not a:IsNull() then
    a:EndCooldown()
    if a.RefreshCharges then pcall(a.RefreshCharges,a) end
   end
  end
 end
 if h.GetItemInSlot then
  for i=0,8 do
   local it=h:GetItemInSlot(i)
   if it and not it:IsNull() then it:EndCooldown() end
  end
 end
end

local function toggleHeroModifier(h,modName,disableKey,mode)
 local has=h.HasModifier and h:HasModifier(modName) or false
 local want=not has
 if mode=="on" or mode==true or mode==1 or mode=="1" then want=true
 elseif mode=="off" or mode==false or mode==0 or mode=="0" then want=false end
 if want then
  h[disableKey]=nil
  if not has and h.AddNewModifier then h:AddNewModifier(h,nil,modName,{}) end
 else
  h[disableKey]=true
  if has and h.RemoveModifierByName then h:RemoveModifierByName(modName) end
 end
 return want
end

function TT:spawnCatalogUnit(kind,side,count,anchorHero,posOverride)
 local spec=self.unitCatalog[kind]
 if not spec then return nil,"Неизвестный юнит каталога: "..tostring(kind) end
 side=(side=="ally") and "ally" or "enemy"
 if side=="ally" and not spec.supportsAlly then return nil,"Юнит не поддерживает сторону союзника" end
 if side=="enemy" and not spec.supportsEnemy then return nil,"Юнит не поддерживает сторону противника" end
 count=math.floor(clamp(count or 1,1,10))

 local spawned={}
 local basePos=posOverride
 if not basePos and isValid(anchorHero) and anchorHero.GetAbsOrigin then
  local fwd=anchorHero.GetForwardVector and anchorHero:GetForwardVector() or Vector(1,0,0)
  basePos=anchorHero:GetAbsOrigin()+fwd*420
 elseif not basePos and self.arena and self.arena.center then
  basePos=self.arena.center
 elseif not basePos then
  basePos={x=0,y=0,z=0}
 end

 local teamNum=(side=="ally") and (DOTA_TEAM_GOODGUYS or 2) or (DOTA_TEAM_BADGUYS or 3)
 for i=1,count do
  local pos=basePos
  if count>1 and Vector then
   local ang=i*2.39996
   pos=basePos+Vector(math.cos(ang)*140,math.sin(ang)*140,0)
  end
  if GetGroundPosition and isValid(anchorHero) then pos=GetGroundPosition(pos,anchorHero) end
  local u=nil
  if side=="enemy" and self.arena and self.arena.spawn then
   u=self.arena.spawn(kind,i,count,420,pos,{unitName=spec.unitName})
  elseif CreateUnitByName then
   u=CreateUnitByName(spec.unitName,pos,true,anchorHero,anchorHero,teamNum)
   if u and side=="ally" and isValid(anchorHero) and anchorHero.GetPlayerOwnerID then
    u:SetControllableByPlayer(anchorHero:GetPlayerOwnerID(),true)
   end
  end
  if u then
   u.wc=u.wc or kind
   u.wcAiPaused=not self.rules.enemyAiEnabled
   self:_trackSpawnedUnit(u,kind,side)
   if spec.onSpawn then pcall(spec.onSpawn,u,self,side) end
   BossImmunity.apply(u)
   spawned[#spawned+1]=u
  end
 end
 return spawned,"Создано "..#spawned.."x "..spec.title
end

function TT:_registerCoreActions()
 -- ===================== SECTION 1: HEROES =====================
 self:registerAction({
  id="hero.select",label="Сменить героя",category="heroes",requiresTarget="hero",
  params={{name="hero",type="string"}},
  run=function(ctx,params)
   local arg=tostring(params.hero or "")
   if not Mode.isHeroAllowed(arg,true) then return false,"Неизвестный герой: "..arg end
   local h=ctx.hero
   local id=ctx.playerId
   local name="npc_dota_hero_"..arg
   if not isAlive(h) and h.RespawnHero then h:RespawnHero(false,false) if ctx.run and ctx.runState then ctx.run.up(ctx.runState,id) end end
   local prevPos=h:GetAbsOrigin()
   PrecacheUnitByNameAsync(name,function()
    if ctx.team[id]~=h or h:IsNull() then return end
    require("winter.second").cleanup(ctx.gifts.mods[id],"switch")
    require("winter.roster").call(ctx.gifts.mods[id],"cleanup")
    h.wcGone=true
    require("winter.wardrobe").clear(h)
    require("winter.trace").auditCleanup("hero_switch")
    local rep=PlayerResource:ReplaceHeroWith(id,name,h:GetGold(),0)
    if not rep and not h:IsNull() then h.wcGone=nil return end
    if rep then
     ctx.team[id]=rep
     ctx.gifts.mods[id]=ctx.gifts.attach(rep,ctx.arena)
     ctx.gifts.applyLoadout(rep)
     if ctx.hall and ctx.hall.open then FindClearSpaceForUnit(rep,prevPos,true)
     elseif ctx.hall then ctx.hall.spawn(rep,id,1) end
     if ctx.gifts.mods[id] then ctx.gifts.sync(id,ctx.gifts.mods[id]) end
     if ctx.tools.rules.godmode then rep:AddNewModifier(rep,nil,"modifier_wc_test_godmode",{}) end
     if ctx.tools.rules.freeSpells then rep:AddNewModifier(rep,nil,"modifier_wc_test_no_cd",{}) end
     ctx.tools:pushState(id,false)
    end
   end,id)
   return true,"Герой: "..arg
  end,
 })

 self:registerAction({
  id="hero.reset",label="Сброс состояния героя",category="heroes",requiresTarget="hero",
  run=function(ctx)
   refreshHeroUnit(ctx.hero,ctx.runState,ctx.playerId,ctx.run)
   if ctx.hero.Purge then ctx.hero:Purge(false,true,false,true,true) end
   return true,"Состояние героя сброшено"
  end,
 })

 self:registerAction({
  id="hero.level_up",label="+1 уровень",category="heroes",requiresTarget="hero",
  run=function(ctx)
   local h=ctx.hero
   if h.GetLevel and h:GetLevel()<30 and h.HeroLevelUp then h:HeroLevelUp(false) end
   return true,"Уровень "..tostring(h.GetLevel and h:GetLevel() or 1)
  end,
 })

 self:registerAction({
  id="hero.level_max",label="Максимальный уровень (30)",category="heroes",requiresTarget="hero",
  run=function(ctx)
   return ctx.tools:execute(ctx.playerId,"hero.set_level",{level=30})
  end,
 })

 self:registerAction({
  id="hero.set_level",label="Задать уровень",category="heroes",requiresTarget="hero",
  params={{name="level",type="number",default=30,min=1,max=30}},
  run=function(ctx,params)
   local h=ctx.hero
   local target=math.floor(clamp(params.level or 30,1,30))
   if h.GetLevel and h.HeroLevelUp then
    for i=h:GetLevel()+1,target do h:HeroLevelUp(false) end
   end
   if h.GetAbilityByIndex then
    for i=0,5 do
     local a=h:GetAbilityByIndex(i)
     if a and not a:IsHidden() and a:GetMaxLevel()>0 then a:SetLevel(a:GetMaxLevel()) end
    end
   end
   return true,"Уровень "..tostring(h.GetLevel and h:GetLevel() or target)
  end,
 })

 self:registerAction({
  id="hero.heal",label="Полное HP и мана",category="heroes",requiresTarget="hero",
  run=function(ctx)
   refreshHeroUnit(ctx.hero,ctx.runState,ctx.playerId,ctx.run)
   return true,"HP/MP и КД восстановлены"
  end,
 })

 self:registerAction({
  id="hero.half_hp",label="Установить 50% HP",category="heroes",requiresTarget="hero",
  run=function(ctx)
   local h=ctx.hero
   local half=math.max(1,math.floor((h.GetMaxHealth and h:GetMaxHealth() or (h.maxHp or 100))*0.5))
   if h.SetHealth then h:SetHealth(half) else h.hp=half end
   return true,"HP установлено на 50% ("..half..")"
  end,
 })

 self:registerAction({
  id="hero.refresh_cd",label="Сброс перезарядок",category="heroes",requiresTarget="hero",
  run=function(ctx)
   local h=ctx.hero
   if h.GetAbilityCount then
    for i=0,h:GetAbilityCount()-1 do
     local a=h:GetAbilityByIndex(i)
     if a then a:EndCooldown() if a.RefreshCharges then pcall(a.RefreshCharges,a) end end
    end
   end
   if h.GetItemInSlot then
    for i=0,8 do local it=h:GetItemInSlot(i) if it then it:EndCooldown() end end
   end
   return true,"Перезарядки сброшены"
  end,
 })

 self:registerAction({
  id="hero.gold",label="Выдать золото",category="heroes",requiresTarget="hero",
  params={{name="amount",type="number",default=99999,min=0,max=99999}},
  run=function(ctx,params)
   local amt=math.floor(clamp(params.amount or 99999,0,99999))
   if ctx.hero.SetGold then ctx.hero:SetGold(0,false) ctx.hero:SetGold(amt,true) end
   return true,"Золото: "..amt
  end,
 })

 self:registerAction({
  id="hero.aghs",label="Aghanim's Scepter",category="heroes",requiresTarget="hero",
  params={{name="state",type="string",default="toggle"}},
  run=function(ctx,params)
   local on=toggleHeroModifier(ctx.hero,"modifier_item_ultimate_scepter_consumed","wcDisableScepter",params.state)
   if ctx.gifts and ctx.gifts.mods and ctx.gifts.mods[ctx.playerId] then ctx.gifts.sync(ctx.playerId,ctx.gifts.mods[ctx.playerId]) end
   return true,"Scepter: "..(on and "ON" or "OFF")
  end,
 })

 self:registerAction({
  id="hero.shard",label="Aghanim's Shard",category="heroes",requiresTarget="hero",
  params={{name="state",type="string",default="toggle"}},
  run=function(ctx,params)
   local on=toggleHeroModifier(ctx.hero,"modifier_item_aghanims_shard","wcDisableShard",params.state)
   if ctx.gifts and ctx.gifts.mods and ctx.gifts.mods[ctx.playerId] then ctx.gifts.sync(ctx.playerId,ctx.gifts.mods[ctx.playerId]) end
   return true,"Shard: "..(on and "ON" or "OFF")
  end,
 })

 self:registerAction({
  id="hero.gift_toggle",label="Переключить подарок",category="heroes",requiresTarget="hero",
  params={{name="slot",type="number",min=1,max=4},{name="state",type="string",default="toggle"}},
  run=function(ctx,params)
   local m=ctx.gifts and ctx.gifts.mods and ctx.gifts.mods[ctx.playerId]
   local slot=math.floor(tonumber(params.slot) or 0)
   if not m or slot<1 or slot>(m.limit or 4) or not m.on[slot] then return false,"Некорректный слот подарка" end
   local want=1-m.on[slot]
   if params.state=="on" or params.state==1 or params.state==true then want=1
   elseif params.state=="off" or params.state==0 or params.state==false then want=0 end
   m.on[slot]=want
   ctx.gifts.sync(ctx.playerId,m)
   return true,"Подарки: "..table.concat(m.on)
  end,
 })

 self:registerAction({
  id="hero.gifts_all",label="Все подарки вкл/выкл",category="heroes",requiresTarget="hero",
  params={{name="state",type="string",default="on"}},
  run=function(ctx,params)
   local m=ctx.gifts and ctx.gifts.mods and ctx.gifts.mods[ctx.playerId]
   if not m then return false,"Нет модуля подарков" end
   local on=(params.state=="on" or params.state==true or params.state==1)
   for i=1,m.limit do m.on[i]=on and 1 or 0 end
   ctx.gifts.sync(ctx.playerId,m)
   return true,"Подарки: "..table.concat(m.on)
  end,
 })

 self:registerAction({
  id="hero.spawn_ally",label="Создать союзного героя",category="heroes",requiresTarget="hero",
  params={{name="hero",type="string",default="sven"}},
  run=function(ctx,params)
   local short=(params.hero and params.hero~="") and params.hero or "sven"
   local unitName="npc_dota_hero_"..short
   local h=ctx.hero
   local id=ctx.playerId
   PrecacheUnitByNameAsync(unitName,function()
    if not isValid(h) then return end
    local pos=GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*240,h)
    local ally=CreateUnitByName(unitName,pos,true,h,h,h:GetTeamNumber())
    if ally then
     ally:SetControllableByPlayer(id,true)
     for lv=ally:GetLevel()+1,Mode.cfg().startLevel do ally:HeroLevelUp(false) end
     ally:SetHealth(ally:GetMaxHealth()) ally:SetMana(ally:GetMaxMana())
     ctx.tools:_trackSpawnedUnit(ally,"hero_"..short,"ally")
     ctx.tools:pushState(id,false)
    end
   end,id)
   return true,"Создан союзник: "..short
  end,
 })

 self:registerAction({
  id="hero.spawn_enemy",label="Создать вражеского героя",category="heroes",requiresTarget="hero",
  params={{name="hero",type="string",default="axe"}},
  run=function(ctx,params)
   local short=(params.hero and params.hero~="") and params.hero or "axe"
   local unitName="npc_dota_hero_"..short
   local h=ctx.hero
   local id=ctx.playerId
   PrecacheUnitByNameAsync(unitName,function()
    if not isValid(h) then return end
    local pos=GetGroundPosition(h:GetAbsOrigin()+h:GetForwardVector()*380,h)
    local foe=CreateUnitByName(unitName,pos,true,nil,nil,DOTA_TEAM_BADGUYS)
    if foe then
     for lv=foe:GetLevel()+1,Mode.cfg().startLevel do foe:HeroLevelUp(false) end
     foe:SetHealth(foe:GetMaxHealth()) foe:SetMana(foe:GetMaxMana())
     foe.winterFoe=true
     foe.wcAiPaused=not ctx.tools.rules.enemyAiEnabled
     if ctx.arena and ctx.arena.foes then table.insert(ctx.arena.foes,foe) end
     ctx.tools:_trackSpawnedUnit(foe,"hero_"..short,"enemy")
     ctx.tools:pushState(id,false)
    end
   end,id)
   return true,"Создан вражеский герой: "..short
  end,
 })

 self:registerAction({
  id="hero.spawn_dummy",label="Создать манекен (20000 HP)",category="heroes",requiresTarget="hero",
  run=function(ctx)
   local P=require("winter.partners")
   local pos=GetGroundPosition(ctx.hero:GetAbsOrigin()+ctx.hero:GetForwardVector()*300,ctx.hero)
   local u=P.spawnDummy(ctx.arena,pos)
   if not u then return false,"Манекен отключён" end
   ctx.tools:_trackSpawnedUnit(u,"dummy","enemy")
   return true,"Манекен создан"
  end,
 })

 -- ===================== SECTION 2: ENCOUNTERS =====================
 self:registerAction({
  id="encounter.select",label="Выбрать столкновение",category="encounters",
  params={{name="encounterId",type="string"}},
  run=function(ctx,params)
   local id=tostring(params.encounterId or "")
   if not ctx.encounters or not ctx.encounters.registry.get(id) then return false,"Неизвестное столкновение: "..id end
   ctx.tools.selectedEncounter[ctx.playerId]=id
   return true,"Выбрано столкновение: "..id
  end,
 })

 self:registerAction({
  id="encounter.start",label="Запустить столкновение",category="encounters",
  params={{name="encounterId",type="string"}},
  run=function(ctx,params)
   local EM=ctx.encounters
   local eid=(params.encounterId and params.encounterId~="") and params.encounterId or ctx.tools.selectedEncounter[ctx.playerId]
   if not EM or not eid or not EM.registry.get(eid) then return false,"Укажите зарегистрированное столкновение" end
   require("winter.duels").stop()
   require("winter.evacuation").cleanup("test_restart")
   if EM:getState() then EM:abort("test_restart") end
   ctx.tools:_openHallIfNeeded()
   local boss=EM.registry.get(eid).kind=="boss"
   if ctx.runState then ctx.runState.campaign=nil ctx.runState.tournament=nil ctx.runState.testBoss=boss and eid or nil end
   if boss then
    ctx.tools.rules.bossAutoAttacks=true
    EM.bosses.aiPaused=false
    for id,h in pairs(ctx.team or {}) do
     if isValid(h) then
      if not h:IsAlive() then h:RespawnHero(false,false) ctx.run.up(ctx.runState,id) end
      FindClearSpaceForUnit(h,ctx.arena.center+Vector((id-1)*120,-520,0),true)
     end
    end
   end
   ctx.tools.selectedEncounter[ctx.playerId]=eid
   local pCount=0
   for _,h in pairs(ctx.team or {}) do if isValid(h) then pCount=pCount+1 end end
   if ctx.runState then ctx.runState.returning=false ctx.runState.finish=nil ctx.runState.phase="fight" end
   local enc=EM:start(eid,math.max(1,pCount),now())
   if ctx.runState and enc then ctx.runState.untilTime=enc.endsAt end
   return true,"Запущено: "..(enc and enc.title or eid)
  end,
 })

 self:registerAction({
  id="encounter.stop",label="Остановить столкновение",category="encounters",requiresTarget="encounter",
  run=function(ctx)
   ctx.encounters:abort("dev_stop")
   if ctx.runState then ctx.runState.phase="test_idle" ctx.runState.testBoss=nil ctx.runState.untilTime=nil end
   return true,"Столкновение остановлено"
  end,
 })

 self:registerAction({
  id="encounter.restart",label="Перезапустить столкновение",category="encounters",
  run=function(ctx)
   local EM=ctx.encounters
   if EM and EM:getState() and EM:isBossFight() then return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId=EM:getState().id}) end
   if EM and EM:getState() then
    local enc=EM:reset(nil,now())
    if ctx.runState and enc then ctx.runState.phase="fight" ctx.runState.untilTime=enc.endsAt end
    return true,"Перезапущено: "..(enc and enc.title or "")
   end
   local eid=ctx.tools.selectedEncounter[ctx.playerId]
   if eid then return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId=eid}) end
   return false,"Нет выбранного столкновения для перезапуска"
  end,
 })

 self:registerAction({
  id="encounter.next_wave",label="Запустить следующую волну",category="encounters",requiresTarget="encounter",
  run=function(ctx)
   local st=ctx.encounterState
   if not st.reinforcementPolicy or not st.reinforcementPolicy.enabled then
    return false,"У текущего столкновения нет политики волн"
   end
   st.nextReinforcementAt=now()
   ctx.encounters:update(now())
   return true,"Волна "..tostring(st.wave or 0).." запущена"
  end,
 })

 self:registerAction({
  id="encounter.spawn_unit",label="Создать противника столкновения",category="encounters",
  params={{name="kind",type="string"},{name="count",type="number",default=1,min=1,max=10}},
  run=function(ctx,params)
   local spawned,msg=ctx.tools:spawnCatalogUnit(params.kind,"enemy",params.count or 1,ctx.hero)
   if not spawned then return false,msg end
   if #spawned>0 then ctx.tools.selectedUnit[ctx.playerId]=entIndex(spawned[1]) end
   return true,msg
  end,
 })

 self:registerAction({
  id="encounter.cast_ability",label="Применить особую способность столкновения",category="encounters",
  params={{name="actionId",type="string"},{name="abilityId",type="string"}},
  run=function(ctx,params)
   if params.actionId and params.actionId~="encounter.cast_ability" and ctx.tools.actions[params.actionId] then
    return ctx.tools:execute(ctx.playerId,params.actionId,params)
   end
   if params.abilityId and params.abilityId~="" then
    return ctx.tools:execute(ctx.playerId,"unit.cast_ability",params)
   end
   return false,"Укажите actionId или abilityId способности"
  end,
 })

 self:registerAction({
  id="encounter.toggle_ai",label="Вкл/выкл ИИ противников",category="encounters",
  params={{name="enabled",type="string",default="toggle"}},
  run=function(ctx,params)
   return ctx.tools:execute(ctx.playerId,"rule.toggle_enemy_ai",params)
  end,
 })

 self:registerAction({
  id="encounter.heal_foes",label="Восстановить HP противников",category="encounters",
  run=function(ctx)
   local healed=0
   for _,u in ipairs((ctx.arena and ctx.arena.foes) or {}) do
    if isValid(u) and isAlive(u) and u.SetHealth and u.GetMaxHealth then
     u:SetHealth(u:GetMaxHealth()) healed=healed+1
    end
   end
   return true,"Восстановлено HP у "..healed.." врагов"
  end,
 })

 self:registerAction({
  id="encounter.clear",label="Очистить столкновение",category="encounters",
  run=function(ctx)
   if ctx.encounters and ctx.encounters:getState() then ctx.encounters:abort("dev_clear")
   elseif ctx.arena and ctx.arena.clear then ctx.arena.clear() end
   ctx.tools:execute(ctx.playerId,"unit.clear_all",{})
   if ctx.runState and ctx.runState.phase=="fight" then ctx.runState.phase="test_idle" ctx.runState.testBoss=nil ctx.runState.untilTime=nil end
   return true,"Столкновение очищено"
  end,
 })

 -- ===================== SECTION 3: BOSSES =====================
 self:registerAction({
  id="boss.select",label="Выбрать босса",category="bosses",
  params={{name="bossId",type="string"}},
  run=function(ctx,params)
   local bid=tostring(params.bossId or "")
   if not ctx.encounters or not ctx.encounters.registry.get(bid) then return false,"Неизвестный босс: "..bid end
   ctx.tools.selectedBoss[ctx.playerId]=bid
   return true,"Выбран босс: "..bid
  end,
 })

 self:registerAction({
  id="boss.start",label="Запустить бой с боссом",category="bosses",
  params={{name="bossId",type="string"}},
  run=function(ctx,params)
   local bid=(params.bossId and params.bossId~="") and params.bossId or ctx.tools.selectedBoss[ctx.playerId]
   if not bid then return false,"Выберите босса" end
   ctx.tools.selectedBoss[ctx.playerId]=bid
   return ctx.tools:execute(ctx.playerId,"encounter.start",{encounterId=bid})
  end,
 })

 self:registerAction({
  id="boss.stop",label="Остановить бой с боссом",category="bosses",requiresTarget="encounter",
  run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.stop",{}) end,
 })

 self:registerAction({
  id="boss.restart",label="Перезапустить босса",category="bosses",
  run=function(ctx)
   local bid=ctx.tools.selectedBoss[ctx.playerId]
   if ctx.encounters and ctx.encounters:getState() and ctx.encounters:isBossFight() then
    return ctx.tools:execute(ctx.playerId,"encounter.restart",{})
   elseif bid then
    return ctx.tools:execute(ctx.playerId,"boss.start",{bossId=bid})
   end
   return false,"Босс не выбран"
  end,
 })

 self:registerAction({
  id="boss.cast_pattern",label="Применить способность босса",category="bosses",requiresTarget="boss",
  params={{name="bossId",type="string"},{name="patternId",type="string"}},
  run=function(ctx,params)
   local b=ctx.boss
   local pid=tostring(params.patternId or "")
   if pid=="" or not b.patterns[pid] then return false,"Неизвестный паттерн босса: "..pid end
   if b.activeAttack then return false,"Дождитесь завершения предыдущей атаки" end
   local world=ctx.encounters:getWorldSnapshot(true)
   local ok,err=ctx.encounters.bosses:executeAttack(b.id,pid,{forced=true,target=ctx.hero},world)
   if not ok then return false,tostring(err) end
   ctx.tools.lastBossAttack[b.id]={patternId=pid,hint={forced=true}}
   return true,"Запущена атака босса: "..pid
  end,
 })

 self:registerAction({
  id="boss.repeat_attack",label="Повторить последнюю атаку",category="bosses",requiresTarget="boss",
  params={{name="bossId",type="string"}},
  run=function(ctx)
   local b=ctx.boss
   local last=ctx.tools.lastBossAttack[b.id]
   if not last then return false,"Нет предыдущей выбранной атаки" end
   return ctx.tools:execute(ctx.playerId,"boss.cast_pattern",{bossId=b.id,patternId=last.patternId})
  end,
 })

 self:registerAction({
  id="boss.set_phase",label="Переключить фазу босса",category="bosses",requiresTarget="boss",
  params={{name="bossId",type="string"},{name="phase",type="string"}},
  run=function(ctx,params)
   local b=ctx.boss
   local ph=tostring(params.phase or "")
   if not b.phases[ph] then return false,"Неизвестная фаза: "..ph end
   ctx.encounters.bosses:setPhase(b.id,ph,"dev_forced")
   return true,"Фаза босса: "..ph
  end,
 })

 self:registerAction({
  id="boss.heal",label="Восстановить HP босса",category="bosses",requiresTarget="boss",
  params={{name="bossId",type="string"}},
  run=function(ctx,params)
   return ctx.tools:execute(ctx.playerId,"boss.set_hp_pct",{bossId=params.bossId,pct=100})
  end,
 })

 self:registerAction({
  id="boss.set_hp_pct",label="Изменить HP босса (%)",category="bosses",requiresTarget="boss",
  params={{name="bossId",type="string"},{name="pct",type="number",default=100,min=1,max=100}},
  run=function(ctx,params)
   local u=ctx.boss.entity
   local pct=clamp(params.pct or 100,1,100)
   local maxHp=u.GetMaxHealth and u:GetMaxHealth() or (u.maxHp or 1000)
   local hp=math.max(1,math.floor(maxHp*(pct/100)))
   if u.SetHealth then u:SetHealth(hp) else u.hp=hp end
   return true,"HP босса: "..pct.."% ("..hp..")"
  end,
 })

 self:registerAction({
  id="boss.toggle_auto",label="Вкл/выкл автоатаки босса",category="bosses",
  params={{name="enabled",type="string",default="toggle"}},
  run=function(ctx,params)
   local want=not ctx.tools.rules.bossAutoAttacks
   if params.enabled=="on" or params.enabled==true or params.enabled==1 then want=true
   elseif params.enabled=="off" or params.enabled==false or params.enabled==0 then want=false end
   if ctx.encounterState and ctx.encounterState.ogreCtx then
    require("winter.bosses.ogre_duo").debugCommand(ctx.encounters,want and "on" or "off",ctx.hero)
   end
   ctx.tools.rules.bossAutoAttacks=want
   if ctx.encounters and ctx.encounters.bosses then
    ctx.encounters.bosses.aiPaused=not want
   end
   return true,"Автономные атаки боссов: "..(want and "ON" or "OFF")
  end,
 })

 -- ===================== SECTION 4: UNITS =====================
 self:registerAction({
  id="unit.spawn",label="Создать юнита",category="units",
  params={{name="kind",type="string"},{name="side",type="string",default="enemy"},{name="count",type="number",default=1,min=1,max=10}},
  run=function(ctx,params)
   local spawned,msg=ctx.tools:spawnCatalogUnit(params.kind,params.side,params.count,ctx.hero)
   if not spawned then return false,msg end
   if #spawned>0 then ctx.tools.selectedUnit[ctx.playerId]=entIndex(spawned[1]) end
   return true,msg
  end,
 })

 self:registerAction({
  id="unit.select",label="Выбрать юнита",category="units",
  params={{name="entindex",type="number"}},
  run=function(ctx,params)
   local idx=tonumber(params.entindex)
   local u=ctx.tools:_resolveUnitByEntIndex(idx)
   if not isValid(u) then return false,"Юнит не найден" end
   ctx.tools.selectedUnit[ctx.playerId]=entIndex(u)
   return true,"Выбран юнит #"..tostring(entIndex(u))
  end,
 })

 self:registerAction({
  id="unit.cast_ability",label="Применить способность юнита",category="units",requiresTarget="unit",
  params={{name="abilityId",type="string"}},
  run=function(ctx,params)
   local u=ctx.targetUnit
   local spec=ctx.tools.unitCatalog[u.wcTestKind or u.wc or ""]
   if not spec then return false,"У юнита нет зарегистрированных способностей" end
   local aid=tostring(params.abilityId or "")
   for _,ab in ipairs(spec.abilities or {}) do
    if ab.id==aid and ab.run then
     return ab.run(u,ctx,params)
    end
   end
   return false,"Способность не найдена: "..aid
  end,
 })

 self:registerAction({
  id="unit.heal",label="Восстановить HP юнита",category="units",requiresTarget="unit",
  run=function(ctx)
   local u=ctx.targetUnit
   if u.SetHealth and u.GetMaxHealth then u:SetHealth(u:GetMaxHealth()) else u.hp=u.maxHp end
   return true,"HP юнита восстановлено"
  end,
 })

 self:registerAction({
  id="unit.remove",label="Удалить выбранного юнита",category="units",requiresTarget="unit",
  run=function(ctx)
   local u=ctx.targetUnit
   local tracked=false
   for _,test in ipairs(ctx.tools.spawnedUnits) do if test==u then tracked=true break end end
   if not tracked then return false,"Можно удалять только созданных панелью юнитов" end
   if UTIL_Remove then pcall(UTIL_Remove,u) else u.alive=false end
   ctx.tools.selectedUnit[ctx.playerId]=nil
   return true,"Юнит удалён"
  end,
 })

 self:registerAction({
  id="unit.clear_all",label="Удалить всех тестовых юнитов",category="units",
  run=function(ctx)
   local removed=0
   for i=#ctx.tools.spawnedUnits,1,-1 do
    local u=ctx.tools.spawnedUnits[i]
    if isValid(u) then
     if UTIL_Remove then pcall(UTIL_Remove,u) else u.alive=false end
     removed=removed+1
    end
   end
   ctx.tools.spawnedUnits={}
   ctx.tools.selectedUnit[ctx.playerId]=nil
   return true,"Удалено тестовых юнитов: "..removed
  end,
 })

 -- ===================== SECTION 5: RULES =====================
 self:registerAction({
  id="rule.godmode",label="Бессмертие героя",category="rules",requiresTarget="hero",
  params={{name="enabled",type="string",default="toggle"}},
  run=function(ctx,params)
   local want=toggleHeroModifier(ctx.hero,"modifier_wc_test_godmode","wcTestGodmodeOff",params.enabled)
   ctx.tools.rules.godmode=want
   return true,"Бессмертие: "..(want and "ON" or "OFF")
  end,
 })

 self:registerAction({
  id="rule.free_spells",label="Отключить перезарядки",category="rules",requiresTarget="hero",
  params={{name="enabled",type="string",default="toggle"}},
  run=function(ctx,params)
   local want=toggleHeroModifier(ctx.hero,"modifier_wc_test_no_cd","wcTestNoCdOff",params.enabled)
   ctx.tools.rules.freeSpells=want
   return true,"Без перезарядок: "..(want and "ON" or "OFF")
  end,
 })

 self:registerAction({
  id="rule.set_hearts",label="Количество жизней",category="rules",
  params={{name="hearts",type="number",default=3,min=0,max=99}},
  run=function(ctx,params)
   if not ctx.runState or not ctx.runState.lives then return false,"Состояние жизней недоступно" end
   local v=math.floor(clamp(params.hearts or 3,0,99))
   ctx.runState.lives[ctx.playerId]=v
   return true,"Жизни: "..v
  end,
 })

 self:registerAction({
  id="rule.toggle_enemy_ai",label="Автономное поведение противников",category="rules",
  params={{name="enabled",type="string",default="toggle"}},
  run=function(ctx,params)
   local want=not ctx.tools.rules.enemyAiEnabled
   if params.enabled=="on" or params.enabled==true or params.enabled==1 then want=true
   elseif params.enabled=="off" or params.enabled==false or params.enabled==0 then want=false end
   ctx.tools.rules.enemyAiEnabled=want
   if ctx.arena then ctx.arena.aiPaused=not want end
   for _,u in ipairs((ctx.arena and ctx.arena.foes) or {}) do
    if isValid(u) then u.wcAiPaused=not want if not want and u.Stop then u:Stop() end end
   end
   for _,u in ipairs(ctx.tools.spawnedUnits or {}) do
    if isValid(u) then u.wcAiPaused=not want if not want and u.Stop then u:Stop() end end
   end
   return true,"ИИ противников: "..(want and "ON" or "OFF")
  end,
 })

 self:registerAction({
  id="rule.timescale",label="Скорость игры",category="rules",
  params={{name="scale",type="number",default=1.0,min=0.25,max=4.0}},
  run=function(ctx,params)
   local sc=clamp(params.scale or 1.0,0.25,4.0)
   if not SendToServerConsole or (IsInToolsMode and not IsInToolsMode()) then
    return false,"Изменение скорости игры доступно только в локальном Tools Mode"
   end
   SendToServerConsole("host_timescale "..string.format("%.2f",sc))
   ctx.tools.rules.timescale=sc
   return true,"Скорость игры: x"..string.format("%.2f",sc)
  end,
 })

 self:registerAction({
  id="rule.reset_defaults",label="Сбросить правила тестирования",category="rules",
  run=function(ctx)
   if isValid(ctx.hero) then
    if ctx.hero.RemoveModifierByName then
     ctx.hero:RemoveModifierByName("modifier_wc_test_godmode")
     ctx.hero:RemoveModifierByName("modifier_wc_test_no_cd")
    end
   end
   ctx.tools.rules.godmode=false
   ctx.tools.rules.freeSpells=false
   ctx.tools.rules.enemyAiEnabled=true
   ctx.tools.rules.bossAutoAttacks=true
   ctx.tools.rules.timescale=1.0
   if ctx.arena then ctx.arena.aiPaused=false end
   if ctx.encounters and ctx.encounters.bosses then ctx.encounters.bosses.aiPaused=false end
   if ctx.encounterState and ctx.encounterState.ogreCtx then require("winter.bosses.ogre_duo").debugCommand(ctx.encounters,"on",ctx.hero) end
   if SendToServerConsole and IsInToolsMode and IsInToolsMode() then SendToServerConsole("host_timescale 1.0") end
   return true,"Стандартные правила тестирования восстановлены"
  end,
 })

 -- ===================== SECTION 6: DEBUG =====================
 self:registerAction({
  id="debug.log_toggle",label="Подробное логирование",category="debug",
  params={{name="enabled",type="string",default="toggle"}},
  run=function(ctx,params)
   local T=require("winter.trace")
   if params.enabled=="on" or params.enabled==true or params.enabled==1 then T.on=true
   elseif params.enabled=="off" or params.enabled==false or params.enabled==0 then T.on=false
   else T.on=not T.on end
   T.note("LOG",T.on,ctx.playerId,Mode.current)
   return true,"Логирование: "..(T.on and "ON" or "OFF")
  end,
 })

 self:registerAction({
  id="debug.mark",label="Добавить отметку в журнал",category="debug",
  params={{name="text",type="string",default="mark"}},
  run=function(ctx,params)
   local T=require("winter.trace")
   local txt=tostring(params.text or "mark"):gsub("[%c]"," "):sub(1,160)
   T.note("MARK",ctx.playerId,Mode.current,txt)
   if isValid(ctx.hero) then T.snapshot(ctx.hero) end
   return true,"Отметка #"..tostring(T.seq)..": "..txt
  end,
 })

 self:registerAction({
  id="debug.snapshot",label="Состояние столкновения",category="debug",
  run=function(ctx)
   local st=ctx.tools:buildLiveState(ctx.playerId)
   local enc=st.encounter
   local msg=enc and ("enc="..enc.id.." wave="..enc.wave.." foes="..enc.enemyCount.." obj="..enc.objectCount.." haz="..enc.hazardCount) or "Нет активного столкновения"
   return true,msg
  end,
 })

 self:registerAction({
  id="debug.leaks",label="Проверка утечек сущностей/частиц",category="debug",
  run=function(ctx)
   local T=require("winter.trace")
   local ents,fx=T.auditCleanup("dev_panel")
   return true,"Tracked: entities="..tostring(ents).." particles="..tostring(fx)
  end,
 })

 self:registerAction({
  id="debug.clear_arena",label="Очистить арену",category="debug",
  run=function(ctx) return ctx.tools:execute(ctx.playerId,"encounter.clear",{}) end,
 })
end

function TT.init(deps)
 Mods.init()
 local inst=TT.new(deps)
 inst:registerPanoramaListeners()
 if GameRules then GameRules.WinterTestTools=inst end
 return inst
end

return TT
