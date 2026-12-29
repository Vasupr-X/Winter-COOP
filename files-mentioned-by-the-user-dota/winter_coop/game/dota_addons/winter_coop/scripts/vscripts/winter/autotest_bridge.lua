-- Isolated Server-Only In-Game Autotest & Telemetry Bridge for Winter Coop.
-- Exposes Netcon commands (wc_tt, wc_cmd, wc_probe, wc_autotest) and unattended
-- ConVar auto-trigger (wc_autotest_case, wc_autotest_quit).
-- Strictly disabled on Client VM and always loaded under pcall in addon_game_mode.lua.
if IsServer and not IsServer() then return {} end

local Bridge = {}

local ARRAY_MT = { __wc_array = true }

local function asArray(t)
 return setmetatable(t or {}, ARRAY_MT)
end

local function isFiniteNumber(v)
 return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function round(v, dec)
 if not isFiniteNumber(v) then return 0 end
 local mult = 10 ^ (dec or 2)
 if v >= 0 then
  return math.floor(v * mult + 0.5) / mult
 end
 return math.ceil(v * mult - 0.5) / mult
end

local function sanitize(s, maxLen)
 local out = tostring(s == nil and "" or s)
 out = out:gsub("[%c]+", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
 local limit = maxLen or 220
 if #out > limit then
  out = out:sub(1, limit)
 end
 return out
end

local function escapeJsonStr(s)
 local out = tostring(s):gsub("\\", "\\\\")
  :gsub('"', '\\"')
  :gsub("\b", "\\b")
  :gsub("\f", "\\f")
  :gsub("\n", "\\n")
  :gsub("\r", "\\r")
  :gsub("\t", "\\t")
  :gsub("[%z\1-\31]", function(c)
   return string.format("\\u%04x", string.byte(c))
  end)
 return '"' .. out .. '"'
end

local function isArrayTable(t)
 local mt = getmetatable(t)
 if mt == ARRAY_MT then return true end
 local count = 0
 local maxIdx = 0
 for k in pairs(t) do
  if type(k) ~= "number" or k < 1 or k ~= math.floor(k) then
   return false
  end
  count = count + 1
  if k > maxIdx then maxIdx = k end
 end
 return count > 0 and maxIdx == count
end

local function jsonEncodeValue(v, depth, seen)
 local tv = type(v)
 if v == nil then return "null" end
 if tv == "boolean" then return v and "true" or "false" end
 if tv == "number" then
  if not isFiniteNumber(v) then return "null" end
  if v == math.floor(v) and math.abs(v) < 1e15 then
   return string.format("%d", v)
  end
  return string.format("%.4g", v)
 end
 if tv == "string" then return escapeJsonStr(v) end
 if tv ~= "table" then return escapeJsonStr(tostring(v)) end
 if depth > 10 then return '"<max_depth>"' end
 if seen[v] then return '"<cycle>"' end
 seen[v] = true
 local out
 if isArrayTable(v) then
  local parts = {}
  for i = 1, #v do
   parts[#parts + 1] = jsonEncodeValue(v[i], depth + 1, seen)
  end
  out = "[" .. table.concat(parts, ",") .. "]"
 else
  local keys = {}
  for k in pairs(v) do
   if type(k) == "string" or type(k) == "number" then
    keys[#keys + 1] = k
   end
  end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local parts = {}
  for _, k in ipairs(keys) do
   parts[#parts + 1] = escapeJsonStr(tostring(k)) .. ":" .. jsonEncodeValue(v[k], depth + 1, seen)
  end
  out = "{" .. table.concat(parts, ",") .. "}"
 end
 seen[v] = nil
 return out
end

function Bridge.jsonEncode(v)
 return jsonEncodeValue(v, 0, {})
end

local function logLine(tag, msg)
 print("[WC][AUTOTEST] " .. tag .. (msg and (" " .. msg) or ""))
end

local state = {
 runState = nil,
 team = nil,
 arena = nil,
 gifts = nil,
 run = nil,
 hall = nil,
 encounters = nil,
 testTools = nil,
 dev = nil,
 convarsRef = nil,
 activeRun = nil,
 runSeq = 0,
 lastTimescale = 1.0,
 autoTriggered = false,
 autoWatcherStarted = false,
 quitScheduled = false,
}

local function now()
 if GameRules and GameRules.GetGameTime then
  local ok, t = pcall(GameRules.GetGameTime, GameRules)
  if ok and isFiniteNumber(t) then return t end
 end
 return 0
end

local function getMode()
 local ok, Mode = pcall(require, "winter.mode_cfg")
 if ok and Mode then return Mode end
 return nil
end

local function isTestAllowed()
 local Mode = getMode()
 local testCfg = Mode and Mode.cfg and Mode.cfg().testCommands
 if testCfg then return true end
 if IsInToolsMode and IsInToolsMode() then return true end
 return false
end

local function getGameMode()
 if GameRules and GameRules.GetGameModeEntity then
  local ok, gm = pcall(GameRules.GetGameModeEntity, GameRules)
  if ok and gm then return gm end
 end
 return nil
end

local function getTestTools()
 return state.testTools or (GameRules and GameRules.WinterTestTools) or nil
end

local function getDevExec()
 if GameRules and type(GameRules.WinterDevExec) == "function" then
  return GameRules.WinterDevExec
 end
 if state.dev and type(state.dev.exec) == "function" then
  return state.dev.exec
 end
 if type(state.dev) == "function" then
  return state.dev
 end
 return nil
end

local function getEncounters()
 return state.encounters or (GameRules and GameRules.WinterEncounters) or nil
end

local function isValidEnt(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function isAliveEnt(u)
 if not isValidEnt(u) then return false end
 if u.IsAlive then
  local ok, alive = pcall(u.IsAlive, u)
  return ok and alive == true
 end
 return u.alive ~= false
end

local function getHero()
 local h = state.team and state.team[0] or nil
 if isValidEnt(h) then return h end
 if PlayerResource and PlayerResource.GetSelectedHeroEntity then
  local ok, sel = pcall(PlayerResource.GetSelectedHeroEntity, PlayerResource, 0)
  if ok and isValidEnt(sel) then return sel end
 end
 return nil
end

local function vecToArr(v)
 if not v then return asArray({ 0, 0, 0 }) end
 return asArray({ round(v.x or 0, 1), round(v.y or 0, 1), round(v.z or 0, 1) })
end

local function makeVec(x, y, z)
 if Vector then return Vector(x or 0, y or 0, z or 0) end
 return { x = x or 0, y = y or 0, z = z or 0 }
end

local function arenaCenter()
 local c = state.arena and state.arena.center or nil
 if c then return makeVec(c.x or 0, c.y or 0, c.z or 0) end
 return makeVec(0, 0, 0)
end

local function groundPos(p, ref)
 if GetGroundPosition then
  local ok, g = pcall(GetGroundPosition, p, ref)
  if ok and g then return g end
 end
 return p
end

local function dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function sendConsole(cmd)
 if not SendToServerConsole then return false end
 local ok = pcall(SendToServerConsole, cmd)
 return ok
end

local function setTimescale(scale)
 local sc = tonumber(scale) or 1.0
 if not isFiniteNumber(sc) then sc = 1.0 end
 if sc < 0.1 then sc = 0.1 elseif sc > 4.0 then sc = 4.0 end
 state.lastTimescale = sc
 local TT = getTestTools()
 if TT and TT.rules then TT.rules.timescale = sc end
 local formatted = (math.abs(sc - 1.0) < 0.001) and "1" or string.format("%.2f", sc)
 sendConsole("host_timescale " .. formatted)
 return sc
end

local function getTimescale()
 local TT = getTestTools()
 if TT and TT.rules and isFiniteNumber(TT.rules.timescale) then
  return TT.rules.timescale
 end
 return state.lastTimescale or 1.0
end

local function parseScalar(raw)
 local v = tostring(raw or "")
 if #v >= 2 then
  local q1, q2 = v:sub(1, 1), v:sub(-1)
  if (q1 == '"' and q2 == '"') or (q1 == "'" and q2 == "'") then
   v = v:sub(2, -2)
  end
 end
 if v == "true" then return true end
 if v == "false" then return false end
 local num = tonumber(v)
 if num and isFiniteNumber(num) then return num end
 return v
end

local function parseKvArgs(list, startIdx)
 local params = {}
 local positional = {}
 for i = startIdx or 1, #list do
  local tok = list[i]
  if type(tok) == "string" and tok ~= "" then
   local k, v = tok:match("^([%w_%.%-]+)=(.*)$")
   if k then
    params[k] = parseScalar(v)
   else
    positional[#positional + 1] = tok
   end
  end
 end
 return params, positional
end

local finishCase
local runCleanups

local function scheduleThink(run, delay, fn)
 local gm = getGameMode()
 if not gm or not gm.SetContextThink then
  finishCase(run, false, "think_failed")
  return false
 end
 local thinkName = "wc_at_" .. tostring(run.id) .. "_" .. tostring(run.stepSeq)
 run.stepSeq = run.stepSeq + 1
 if DoUniqueString then
  thinkName = DoUniqueString(thinkName)
 end
 local ok = pcall(gm.SetContextThink, gm, thinkName, function()
  if run.cancelled or state.activeRun ~= run then
   return nil
  end
  local callOk, nextDelayOrErr = pcall(fn)
  if not callOk then
   local errMsg = sanitize(nextDelayOrErr, 200)
   runCleanups(run)
   logLine("CASE_DONE", "case=" .. sanitize(run.case, 48) .. " ok=false err=" .. errMsg)
   setTimescale(1)
   if state.activeRun == run then state.activeRun = nil end
   Bridge.maybeScheduleQuit()
   return nil
  end
  if isFiniteNumber(nextDelayOrErr) and nextDelayOrErr >= 0 then
   return nextDelayOrErr
  end
  return nil
 end, math.max(0, tonumber(delay) or 0))
 if not ok then
  finishCase(run, false, "think_failed")
  return false
 end
 return true
end

local function countEntitiesByName(name)
 if not Entities or not Entities.FindAllByName then return 0 end
 local ok, list = pcall(Entities.FindAllByName, Entities, name)
 if not ok or type(list) ~= "table" then return 0 end
 local n = 0
 for _, e in ipairs(list) do
  if isValidEnt(e) then n = n + 1 end
 end
 return n
end

local function countEntitiesByClass(cls)
 if not Entities or not Entities.FindAllByClassname then return 0 end
 local ok, list = pcall(Entities.FindAllByClassname, Entities, cls)
 if not ok or type(list) ~= "table" then return 0 end
 local n = 0
 for _, e in ipairs(list) do
  if isValidEnt(e) then n = n + 1 end
 end
 return n
end

local function collectDrowMetrics(hero)
 local m = state.gifts and state.gifts.mods and state.gifts.mods[0] or nil
 local isDrow = hero and hero.GetUnitName and hero:GetUnitName() == "npc_dota_hero_drow_ranger"
 if not isDrow and not (m and m.kind == "drow_ranger") then
  return nil
 end
 local wallCount, wallModels, wallBlocks, wallFx = 0, 0, 0, 0
 if m and m.walls then
  for w in pairs(m.walls) do
   if w and w.active and not w.cleaned then
    wallCount = wallCount + 1
    for _, mdl in ipairs(w.models or {}) do
     if isValidEnt(mdl) then wallModels = wallModels + 1 end
    end
    for _, blk in ipairs(w.blocks or {}) do
     if isValidEnt(blk) then wallBlocks = wallBlocks + 1 end
    end
    wallFx = wallFx + #(w.fx or {})
   end
  end
 end
 local snowUnits = 0
 if m and m.snowUnits then
  for u in pairs(m.snowUnits) do
   if isValidEnt(u) then snowUnits = snowUnits + 1 end
  end
 end
 local markCount = 0
 local curT = now()
 if m and m.marks then
  for u, info in pairs(m.marks) do
   if isValidEnt(u) and info and (info.at or 0) > curT then
    markCount = markCount + 1
   end
  end
 end
 local gustUnits = countEntitiesByName("npc_wc_gust_ice")
 local obsEnts = countEntitiesByClass("point_simple_obstruction")
 local slideSession = hero and hero.wcDrowSlideSession or nil
 return {
  wallCount = wallCount,
  wallModels = wallModels,
  wallBlocks = wallBlocks,
  wallFx = wallFx,
  gustIceUnits = gustUnits,
  obstructionEnts = obsEnts,
  snowUnits = snowUnits,
  sliding = (slideSession ~= nil and not slideSession.cleaned) or false,
  slideTrailCount = slideSession and #(slideSession.trail or {}) or 0,
  marks = markCount,
 }
end

local function collectBossState(EM, encState)
 local out = nil
 if EM and EM.bosses and EM.bosses.getBosses then
  local okB, list = pcall(EM.bosses.getBosses, EM.bosses)
  if okB and type(list) == "table" and #list > 0 then
   local summaries = asArray({})
   for _, b in ipairs(list) do
    local ent = b.entity
    summaries[#summaries + 1] = {
     id = b.id,
     kind = b.kind,
     phase = b.phase,
     alive = isAliveEnt(ent),
     hp = isValidEnt(ent) and ent.GetHealth and round(ent:GetHealth(), 0) or 0,
     maxHp = isValidEnt(ent) and ent.GetMaxHealth and round(ent:GetMaxHealth(), 0) or 0,
     aiPaused = b.aiPaused == true,
     activeAttack = b.activeAttack and b.activeAttack.id or nil,
    }
   end
   out = out or {}
   out.bosses = summaries
  end
 end
 if encState and encState.etState then
  local st = encState.etState
  local totalTiles, collapsedTiles = 0, 0
  for _, tile in pairs(st.tiles or {}) do
   totalTiles = totalTiles + 1
   if tile.collapsed or tile.state == "collapsed" then
    collapsedTiles = collapsedTiles + 1
   end
  end
  local spirits = asArray({})
  for i, sp in ipairs(st.spirits or {}) do
   if i <= 12 then
    local pos = (sp.unit and isValidEnt(sp.unit) and sp.unit.GetAbsOrigin and sp.unit:GetAbsOrigin()) or sp.pos
    spirits[#spirits + 1] = {
     role = sp.role or "spirit",
     state = sp.state or "active",
     pos = vecToArr(pos),
     tileId = sp.targetTile and sp.targetTile.id or nil,
     skipReason = sp.lastSkipReason,
    }
   end
  end
  local connInfo = nil
  local okF, Floor = pcall(require, "winter.bosses.titan_floor")
  if okF and Floor and Floor.analyzeConnectivity then
   local okC, conn = pcall(Floor.analyzeConnectivity, st)
   if okC and type(conn) == "table" then
    connInfo = {
     connected = conn.connected == true,
     components = conn.componentCount or conn.components or nil,
     largest = conn.largestComponentSize or conn.largest or nil,
    }
   end
  end
  out = out or {}
  out.et = {
   spiritCount = #(st.spirits or {}),
   spirits = spirits,
   collapsedTiles = collapsedTiles,
   totalTiles = totalTiles,
   destroyedPct = totalTiles > 0 and round((collapsedTiles / totalTiles) * 100, 1) or 0,
   echoStompWindup = st.cfg and st.cfg.echoStompWindup or nil,
   floorCycle = st.floorCycle or 0,
   bonusStacks = st.bonusStacks or 0,
   restorativeActive = st.restorative ~= nil,
   connectivity = connInfo,
  }
 end
 if encState and encState.ogreCtx then
  local ctx = encState.ogreCtx
  local bAlive = isAliveEnt(ctx.brute)
  local mAlive = isAliveEnt(ctx.mage)
  local shieldTarget = nil
  if isValidEnt(ctx.brute) and ctx.brute.HasModifier and ctx.brute:HasModifier("modifier_wc_ogre_frost_shield") then
   shieldTarget = "ogre_brute"
  elseif isValidEnt(ctx.mage) and ctx.mage.HasModifier and ctx.mage:HasModifier("modifier_wc_ogre_frost_shield") then
   shieldTarget = "ogre_frostmage"
  end
  out = out or {}
  out.ogre = {
   bruteAlive = bAlive,
   mageAlive = mAlive,
   bruteEnraged = ctx.bruteEnraged == true,
   mageSolo = ctx.mageSolo == true,
   healBeamActive = ctx.healBeam ~= nil,
   bruteColdEmbrace = isValidEnt(ctx.brute) and ctx.brute.HasModifier and ctx.brute:HasModifier("modifier_wc_ogre_cold_embrace") or false,
   mageColdEmbrace = isValidEnt(ctx.mage) and ctx.mage.HasModifier and ctx.mage:HasModifier("modifier_wc_ogre_cold_embrace") or false,
   shieldTarget = shieldTarget,
   brutePos = isValidEnt(ctx.brute) and ctx.brute.GetAbsOrigin and vecToArr(ctx.brute:GetAbsOrigin()) or nil,
   magePos = isValidEnt(ctx.mage) and ctx.mage.GetAbsOrigin and vecToArr(ctx.mage:GetAbsOrigin()) or nil,
  }
 end
 return out
end

local function readOnlyLeaks()
 local ents, fx = 0, 0
 local okT, Trace = pcall(require, "winter.trace")
 if okT and Trace then
  for _, info in pairs(Trace.entities or {}) do
   if info and info.ent and (not info.ent.IsNull or not info.ent:IsNull()) then
    ents = ents + 1
   end
  end
  for _ in pairs(Trace.particles or {}) do
   fx = fx + 1
  end
 end
 return { trackedEnts = ents, trackedFx = fx }
end

local function countDummies()
 local seen = {}
 local count = 0
 local function add(u)
  if not isAliveEnt(u) then return end
  local key = (u.entindex and u:entindex()) or u
  if not seen[key] then
   seen[key] = true
   count = count + 1
  end
 end
 local okP, Partners = pcall(require, "winter.partners")
 if okP and Partners and Partners.dummy and Partners.dummy.wcPractice then
  add(Partners.dummy)
 end
 for _, u in ipairs((state.arena and state.arena.foes) or {}) do
  if u and u.wcPractice then add(u) end
 end
 local TT = getTestTools()
 for _, u in ipairs((TT and TT.spawnedUnits) or {}) do
  if u and u.wcPractice then add(u) end
 end
 return count
end

function Bridge.buildProbe(scope)
 local Mode = getMode()
 local hero = getHero()
 local heroData = nil
 if isValidEnt(hero) then
  local m = state.gifts and state.gifts.mods and state.gifts.mods[0] or nil
  local giftsArr = asArray({})
  if m and m.on then
   for i = 1, (m.limit or 4) do
    giftsArr[i] = tonumber(m.on[i]) or 0
   end
  end
  local modsArr = asArray({})
  if hero.FindAllModifiers then
   local okM, mods = pcall(hero.FindAllModifiers, hero)
   if okM and type(mods) == "table" then
    for i, mod in ipairs(mods) do
     if i > 64 then break end
     if mod and (not mod.IsNull or not mod:IsNull()) then
      local rem = 0
      if mod.GetRemainingTime then
       local okR, r = pcall(mod.GetRemainingTime, mod)
       if okR and isFiniteNumber(r) then rem = round(r, 2) end
      end
      modsArr[#modsArr + 1] = {
       name = mod.GetName and mod:GetName() or "unknown",
       stacks = mod.GetStackCount and mod:GetStackCount() or 0,
       rem = rem,
      }
     end
    end
   end
  end
  local abilsArr = asArray({})
  local abCount = (hero.GetAbilityCount and hero:GetAbilityCount()) or 0
  if abCount > 24 then abCount = 24 end
  for slot = 0, abCount - 1 do
   local ab = hero.GetAbilityByIndex and hero:GetAbilityByIndex(slot) or nil
   if ab and (not ab.IsNull or not ab:IsNull()) then
    local cd = 0
    if ab.GetCooldownTimeRemaining then
     local okC, c = pcall(ab.GetCooldownTimeRemaining, ab)
     if okC and isFiniteNumber(c) then cd = round(c, 2) end
    end
    local manaCost = 0
    if ab.GetManaCost then
     local lv = (ab.GetLevel and ab:GetLevel()) or 1
     local okMC, mc = pcall(ab.GetManaCost, ab, math.max(0, lv - 1))
     if okMC and isFiniteNumber(mc) then manaCost = round(mc, 0) end
    end
    abilsArr[#abilsArr + 1] = {
     name = ab.GetAbilityName and ab:GetAbilityName() or "unknown",
     slot = slot,
     cd = cd,
     manaCost = manaCost,
     hidden = ab.IsHidden and ab:IsHidden() or false,
    }
   end
  end
  local scepter = false
  if hero.HasScepter then
   local okS, v = pcall(hero.HasScepter, hero)
   scepter = okS and v == true
  end
  local shard = hero.HasModifier and hero:HasModifier("modifier_item_aghanims_shard") or false
  heroData = {
   name = hero.GetUnitName and hero:GetUnitName() or "unknown",
   entindex = hero.entindex and hero:entindex() or -1,
   alive = isAliveEnt(hero),
   pos = vecToArr(hero.GetAbsOrigin and hero:GetAbsOrigin() or nil),
   fwd = vecToArr(hero.GetForwardVector and hero:GetForwardVector() or nil),
   hp = hero.GetHealth and round(hero:GetHealth(), 0) or 0,
   maxHp = hero.GetMaxHealth and round(hero:GetMaxHealth(), 0) or 0,
   mana = hero.GetMana and round(hero:GetMana(), 0) or 0,
   maxMana = hero.GetMaxMana and round(hero:GetMaxMana(), 0) or 0,
   level = hero.GetLevel and hero:GetLevel() or 0,
   gifts = giftsArr,
   scepter = scepter,
   shard = shard,
   modifiers = modsArr,
   abilities = abilsArr,
  }
 end

 local foeCount = 0
 local foeRoles = {}
 for _, u in ipairs((state.arena and state.arena.foes) or {}) do
  if isAliveEnt(u) then
   foeCount = foeCount + 1
   local k = u.wc or u.wcTestKind or (u.GetUnitName and u:GetUnitName()) or "foe"
   foeRoles[k] = (foeRoles[k] or 0) + 1
  end
 end

 local EM = getEncounters()
 local encState = (EM and EM.getState and EM:getState()) or nil
 local activeBoss = nil
 if EM and EM.bosses and EM.bosses.getBosses then
  local okB, list = pcall(EM.bosses.getBosses, EM.bosses)
  if okB and type(list) == "table" then
   for _, b in ipairs(list) do
    if isAliveEnt(b.entity) then
     activeBoss = b.id
     break
    end
   end
  end
 end
 if not activeBoss and encState and encState.active and encState.kind == "boss" then
  activeBoss = encState.id
 end

 local arenaData = {
  foeCount = foeCount,
  foeRoles = next(foeRoles) and foeRoles or nil,
  activeEncounter = (encState and encState.active) and encState.id or nil,
  activeBoss = activeBoss,
  bossState = collectBossState(EM, encState),
  dummyCount = countDummies(),
  drow = collectDrowMetrics(hero),
 }

 return {
  t = round(now(), 3),
  scope = scope or "all",
  mode = Mode and Mode.current or "unknown",
  phase = state.runState and state.runState.phase or "unknown",
  round = state.runState and state.runState.round or 0,
  timescale = round(getTimescale(), 2),
  hero = heroData,
  arena = arenaData,
  leaks = readOnlyLeaks(),
 }
end

function Bridge.emitProbe(scope)
 local payload = Bridge.buildProbe(scope)
 print("[WC][PROBE] " .. Bridge.jsonEncode(payload))
 return payload
end

local function takeShot(caseName, stepName)
 logLine("SHOT", "case=" .. sanitize(caseName, 48) .. " step=" .. sanitize(stepName, 48) .. " t=" .. string.format("%.3f", now()))
end

local function addCleanup(run, fn)
 if not run or type(fn) ~= "function" then return end
 run.cleanups = run.cleanups or {}
 run.cleanups[#run.cleanups + 1] = fn
end

runCleanups = function(run)
 if not run or not run.cleanups then return end
 local list = run.cleanups
 run.cleanups = {}
 for i = #list, 1, -1 do
  pcall(list[i])
 end
end

finishCase = function(run, ok, extra)
 if run.cancelled or state.activeRun ~= run then return end
 runCleanups(run)
 setTimescale(1)
 local details = "case=" .. sanitize(run.case, 48) .. " ok=" .. tostring(ok == true)
 if extra and extra ~= "" then
  details = details .. " " .. sanitize(extra, 300)
 end
 logLine("CASE_DONE", details)
 state.activeRun = nil
 Bridge.maybeScheduleQuit()
end

function Bridge.maybeScheduleQuit()
 if state.quitScheduled then return end
 if not Convars or not Convars.GetStr then return end
 local okQ, val = pcall(Convars.GetStr, Convars, "wc_autotest_quit")
 if not okQ or tostring(val or "") ~= "1" then return end
 state.quitScheduled = true
 local gm = getGameMode()
 if gm and gm.SetContextThink then
  local name = DoUniqueString and DoUniqueString("wc_at_quit") or "wc_at_quit"
  pcall(gm.SetContextThink, gm, name, function()
   logLine("AUTO_QUIT", "sending quit")
   sendConsole("quit")
   return nil
  end, 2.0)
 else
  sendConsole("quit")
 end
end

local function copyVec(v)
 if not v then return nil end
 return makeVec(v.x or 0, v.y or 0, v.z or 0)
end

local function placeEntity(ent, pos, fwd)
 if not isValidEnt(ent) then return end
 local target = groundPos(pos, ent)
 if FindClearSpaceForUnit then
  pcall(FindClearSpaceForUnit, ent, target, true)
 elseif ent.SetAbsOrigin then
  pcall(ent.SetAbsOrigin, ent, target)
 end
 if fwd then
  if ent.SetForwardVector then pcall(ent.SetForwardVector, ent, fwd) end
  if ent.FaceTowards then pcall(ent.FaceTowards, ent, target + fwd * 200) end
 end
end

local function placeHero(hero, pos, fwd)
 placeEntity(hero, pos, fwd)
end

local function getHall()
 local TT = getTestTools()
 return state.hall or (TT and TT.hall) or nil
end

local function prepareArenaForTest(run)
 local H = getHall()
 if H and not H.open then
  for _, e in ipairs(H.blocks or {}) do
   if isValidEnt(e) and UTIL_Remove then pcall(UTIL_Remove, e) end
  end
  H.blocks = {}
  for _, g in ipairs(H.gates or {}) do
   if g and isValidEnt(g.e) and UTIL_Remove then pcall(UTIL_Remove, g.e) end
  end
  H.gates = {}
  for _, p in ipairs(H.pads or {}) do
   if p then
    if p.p and ParticleManager then
     if ParticleManager.DestroyParticle then pcall(ParticleManager.DestroyParticle, ParticleManager, p.p, false) end
     if ParticleManager.ReleaseParticleIndex then pcall(ParticleManager.ReleaseParticleIndex, ParticleManager, p.p) end
     p.p = nil
    end
    if isValidEnt(p.light) and UTIL_Remove then
     pcall(UTIL_Remove, p.light)
     p.light = nil
    end
   end
  end
  H.since = nil
  H.moving = false
  H.open = true
 end
 if state.runState then
  state.runState.phase = "test_idle"
 end
end

local function snapCamera(playerId, entity)
 if not isValidEnt(entity) then return false end
 if not PlayerResource or not PlayerResource.SetCameraTarget then return false end
 local pid = playerId or 0
 local ok = pcall(PlayerResource.SetCameraTarget, PlayerResource, pid, entity)
 if not ok then return false end
 local gm = getGameMode()
 if gm and gm.SetContextThink then
  local name = "wc_at_cam_" .. tostring(pid)
  pcall(gm.SetContextThink, gm, name, function()
   if PlayerResource and PlayerResource.SetCameraTarget then
    pcall(PlayerResource.SetCameraTarget, PlayerResource, pid, nil)
   end
   return nil
  end, 0.25)
 else
  pcall(PlayerResource.SetCameraTarget, PlayerResource, pid, nil)
 end
 return true
end

local function stabilizeHeroAt(run, hero, pos, fwd, cb)
 local target = groundPos(pos, hero)
 placeHero(hero, target, fwd)
 scheduleThink(run, 0.30, function()
  local cur = getHero()
  local alive = isAliveEnt(cur)
  local actual = alive and copyVec(cur.GetAbsOrigin and cur:GetAbsOrigin() or nil) or nil
  local drift = actual and dist2D(actual, target) or math.huge
  if not alive or drift >= 120 then
   logLine("HERO_STABILITY", string.format(
    "case=%s ok=false alive=%s target=[%.1f,%.1f,%.1f] actual=%s drift=%.1f",
    sanitize(run.case, 48), tostring(alive), target.x or 0, target.y or 0, target.z or 0,
    actual and string.format("[%.1f,%.1f,%.1f]", actual.x or 0, actual.y or 0, actual.z or 0) or "nil",
    isFiniteNumber(drift) and drift or -1
   ))
   finishCase(run, false, string.format("hero_position_unstable drift=%.1f", isFiniteNumber(drift) and drift or -1))
   return nil
  end
  logLine("HERO_STABILITY", string.format("case=%s ok=true drift=%.1f", sanitize(run.case, 48), drift))
  cb(cur, target)
  return nil
 end)
end

local function removeFromArray(arr, target)
 if type(arr) ~= "table" then return end
 for i = #arr, 1, -1 do
  if arr[i] == target then table.remove(arr, i) end
 end
end

local function disableUnitAutoAcquire(u)
 if not isValidEnt(u) then return end
 if u.SetIdleAcquire then pcall(u.SetIdleAcquire, u, false) end
 if u.SetAcquisitionRange then pcall(u.SetAcquisitionRange, u, 0) end
end

local function isUnitMotionLocked(u)
 if not isValidEnt(u) then return false end
 if u.IsCurrentlyHorizontalMotionControlled then
  local okH, hmc = pcall(u.IsCurrentlyHorizontalMotionControlled, u)
  if okH and hmc == true then return true end
 end
 if u.HasModifier then
  local okM, hasKb = pcall(u.HasModifier, u, "modifier_drow_ranger_wave_of_silence_knockback")
  if okM and hasKb == true then return true end
 end
 return false
end

local function getUnitAttackTargetName(u)
 if not isValidEnt(u) or not u.GetAttackTarget then return "none" end
 local okT, tgt = pcall(u.GetAttackTarget, u)
 if not okT or not isValidEnt(tgt) then return "none" end
 if tgt.GetUnitName then
  local okN, nm = pcall(tgt.GetUnitName, tgt)
  if okN and type(nm) == "string" and nm ~= "" then return sanitize(nm, 48) end
 end
 return "ent"
end

local function spawnMobileTestUnit(pos, hero)
 local spawnPos = groundPos(pos, hero)
 local u = nil
 if state.arena and state.arena.spawn then
  local okS, res = pcall(state.arena.spawn, "wolf", 1, 1, 1, spawnPos, { unitName = "npc_winter_wolf" })
  if okS and isValidEnt(res) then u = res end
 end
 if not isValidEnt(u) and CreateUnitByName then
  local okC, res = pcall(CreateUnitByName, "npc_winter_wolf", spawnPos, true, nil, nil, DOTA_TEAM_BADGUYS or 3)
  if okC and isValidEnt(res) then u = res end
 end
 if not isValidEnt(u) then return nil end
 if u.SetBaseMaxHealth then pcall(u.SetBaseMaxHealth, u, 5000) end
 if u.SetMaxHealth then pcall(u.SetMaxHealth, u, 5000) end
 if u.SetHealth then pcall(u.SetHealth, u, 5000) end
 u.wcAiPaused = true
 u.wcTestUnit = true
 u.wcTestKind = "wolf"
 disableUnitAutoAcquire(u)
 if u.Stop then pcall(u.Stop, u) end
 placeEntity(u, spawnPos, makeVec(1, 0, 0))
 return u
end

local function destroyTestUnit(u)
 if not u then return end
 if state.arena then
  removeFromArray(state.arena.foes, u)
  removeFromArray(state.arena.units, u)
 end
 local okT, Trace = pcall(require, "winter.trace")
 if okT and Trace and Trace.entityRemove then
  pcall(Trace.entityRemove, u, "autotest_cleanup")
 end
 if isValidEnt(u) and UTIL_Remove then
  pcall(UTIL_Remove, u)
 end
end

local function spawnDummyAt(pos, hero)
 local okP, Partners = pcall(require, "winter.partners")
 if okP and Partners and Partners.spawnDummy and state.arena then
  local okS, u = pcall(Partners.spawnDummy, state.arena, groundPos(pos, hero))
  if okS and isValidEnt(u) then
   if u.SetAbsOrigin then pcall(u.SetAbsOrigin, u, groundPos(pos, hero)) end
   local TT = getTestTools()
   if TT and TT._trackSpawnedUnit then pcall(TT._trackSpawnedUnit, TT, u, "dummy", "enemy") end
   return u
  end
 end
 local TT = getTestTools()
 if TT and TT.spawnCatalogUnit then
  local spawned = TT:spawnCatalogUnit("wolf", "enemy", 1, hero, groundPos(pos, hero))
  if type(spawned) == "table" and isValidEnt(spawned[1]) then
   return spawned[1]
  end
 end
 return nil
end

local function refreshHeroAndLevel(hero, level)
 local TT = getTestTools()
 if TT then
  TT:execute(0, "hero.set_level", { level = level or 30 })
  TT:execute(0, "hero.heal", {})
 else
  if hero and hero.SetHealth and hero.GetMaxHealth then hero:SetHealth(hero:GetMaxHealth()) end
  if hero and hero.SetMana and hero.GetMaxMana then hero:SetMana(hero:GetMaxMana()) end
 end
end

local function ensureHero(run, shortName, cb)
 local targetName = "npc_dota_hero_" .. shortName
 local h = getHero()
 if isValidEnt(h) and h.GetUnitName and h:GetUnitName() == targetName then
  if not isAliveEnt(h) and h.RespawnHero then pcall(h.RespawnHero, h, false, false) end
  cb(h)
  return
 end
 local TT = getTestTools()
 local devExec = getDevExec()
 if TT then
  TT:execute(0, "hero.select", { hero = shortName })
 elseif devExec then
  pcall(devExec, 0, "-wc hero " .. shortName, { fromConsole = true })
 end
 local startedAt = now()
 local function poll()
  local cur = getHero()
  if isValidEnt(cur) and cur.GetUnitName and cur:GetUnitName() == targetName and isAliveEnt(cur) then
   cb(cur)
   return nil
  end
  if (now() - startedAt) >= 5.0 then
   finishCase(run, false, "reason=hero_switch_timeout target=" .. shortName)
   return nil
  end
  return 0.15
 end
 local cur = getHero()
 if isValidEnt(cur) and cur.GetUnitName and cur:GetUnitName() == targetName and isAliveEnt(cur) then
  cb(cur)
  return
 end
 if not scheduleThink(run, 0.15, poll) then return end
end

local function castAbilityOnPos(hero, abilityName, pos)
 if not isValidEnt(hero) then return false, "no_hero" end
 local ab = hero.FindAbilityByName and hero:FindAbilityByName(abilityName) or nil
 if not isValidEnt(ab) then return false, "missing_ability:" .. abilityName end
 if ab.GetLevel and ab:GetLevel() < 1 and ab.SetLevel then pcall(ab.SetLevel, ab, 1) end
 if ab.EndCooldown then pcall(ab.EndCooldown, ab) end
 if ExecuteOrderFromTable and DOTA_UNIT_ORDER_CAST_POSITION and hero.entindex and ab.entindex then
  local ok = pcall(ExecuteOrderFromTable, {
   UnitIndex = hero:entindex(),
   OrderType = DOTA_UNIT_ORDER_CAST_POSITION,
   AbilityIndex = ab:entindex(),
   Position = pos,
   Queue = false,
  })
  if ok then return true, "order_cast_pos" end
 end
 if hero.CastAbilityOnPosition then
  local ok = pcall(hero.CastAbilityOnPosition, hero, pos, ab, 0)
  if ok then return true, "direct_cast_pos" end
 end
 return false, "cast_api_unavailable"
end

local function moveUnitTo(unit, pos)
 if not isValidEnt(unit) then return false end
 if unit.MoveToPosition then
  local ok = pcall(unit.MoveToPosition, unit, pos)
  if ok then return true end
 end
 if ExecuteOrderFromTable and DOTA_UNIT_ORDER_MOVE_TO_POSITION and unit.entindex then
  local ok = pcall(ExecuteOrderFromTable, {
   UnitIndex = unit:entindex(),
   OrderType = DOTA_UNIT_ORDER_MOVE_TO_POSITION,
   Position = pos,
   Queue = false,
  })
  if ok then return true end
 end
 return false
end

local function clearArena()
 local TT = getTestTools()
 if TT then
  TT:execute(0, "debug.clear_arena", {})
 elseif state.arena and state.arena.clear then
  pcall(state.arena.clear)
 end
end

local function runDrowG2(run)
 sendConsole("sv_cheats 1")
 prepareArenaForTest(run)
 setTimescale(1.0)
 ensureHero(run, "drow_ranger", function(hero)
  clearArena()
  refreshHeroAndLevel(hero, 30)
  local TT = getTestTools()
  if TT then
   TT:execute(0, "hero.gifts_all", { state = "off" })
   TT:execute(0, "hero.gift_toggle", { slot = 2, state = "on" })
  elseif state.gifts and state.gifts.mods and state.gifts.mods[0] then
   local m = state.gifts.mods[0]
   for i = 1, (m.limit or 4) do m.on[i] = (i == 2) and 1 or 0 end
   if state.gifts.sync then state.gifts.sync(0, m) end
  end
  local okP, Partners = pcall(require, "winter.partners")
  if okP and type(Partners) == "table" and type(Partners.enabled) == "boolean" then
   local prevPartnersEnabled = Partners.enabled
   Partners.enabled = false
   if type(Partners.units) == "table" then
    local okTr, Trace = pcall(require, "winter.trace")
    for idx, rec in pairs(Partners.units) do
     if rec and isValidEnt(rec.unit) then
      if okTr and Trace and Trace.entityRemove then
       pcall(Trace.entityRemove, rec.unit, "autotest_partner_pause")
      end
      if UTIL_Remove then pcall(UTIL_Remove, rec.unit) end
     end
     Partners.units[idx] = nil
    end
   end
   addCleanup(run, function()
    Partners.enabled = prevPartnersEnabled
   end)
  end

  local c = arenaCenter()
  local fwd = makeVec(1, 0, 0)
  local heroHome = groundPos(makeVec(c.x, c.y, c.z), hero)
  local corridorStart = groundPos(makeVec(c.x + 620, c.y, c.z), hero)
  local wallTarget = groundPos(makeVec(c.x + 760, c.y, c.z), hero)
  local corridorGoal = groundPos(makeVec(c.x + 960, c.y, c.z), hero)

  stabilizeHeroAt(run, hero, heroHome, fwd, function(stableHero, lockedHome)
   local heroStableOk = true
   local prevEnemyAi = (TT and TT.rules and TT.rules.enemyAiEnabled)
   local prevArenaAiPaused = state.arena and state.arena.aiPaused or nil
   if TT then
    TT:execute(0, "rule.toggle_enemy_ai", { enabled = "off" })
   end
   if state.arena then state.arena.aiPaused = true end
   addCleanup(run, function()
    if TT and prevEnemyAi ~= nil then
     TT:execute(0, "rule.toggle_enemy_ai", { enabled = prevEnemyAi and "on" or "off" })
    end
    if state.arena then state.arena.aiPaused = prevArenaAiPaused end
   end)

   local wolf = spawnMobileTestUnit(corridorStart, stableHero)
   if not isAliveEnt(wolf) then
    finishCase(run, false, "mobile_unit_spawn_failed")
    return
   end
   addCleanup(run, function()
    destroyTestUnit(wolf)
   end)

   local hasMoveCap = true
   if wolf.HasMovementCapability then
    local okCap, cap = pcall(wolf.HasMovementCapability, wolf)
    hasMoveCap = (okCap and cap == true)
   end
   local idealSpeed = 0
   if wolf.GetIdealSpeed then
    local okSpd, spd = pcall(wolf.GetIdealSpeed, wolf)
    if okSpd and isFiniteNumber(spd) then idealSpeed = spd end
   end
   if not hasMoveCap or idealSpeed <= 0 then
    logLine("MOBILITY_CHECK", string.format("case=drow_g2 hasMoveCap=%s speed=%.1f ok=false", tostring(hasMoveCap), idealSpeed))
    finishCase(run, false, string.format("unit_not_mobile hasMoveCap=%s speed=%.1f", tostring(hasMoveCap), idealSpeed))
    return
   end
   snapCamera(0, wolf)

   local function checkHeroStillStable()
    local curH = getHero()
    if not isAliveEnt(curH) then
     heroStableOk = false
     return false, -1
    end
    local drift = dist2D(curH:GetAbsOrigin(), lockedHome)
    if drift >= 120 then
     heroStableOk = false
     return false, drift
    end
    return true, drift
   end

   local function resetWolfAtStart()
    if not isAliveEnt(wolf) then return false end
    disableUnitAutoAcquire(wolf)
    if wolf.Stop then pcall(wolf.Stop, wolf) end
    placeEntity(wolf, corridorStart, fwd)
    if wolf.SetHealth and wolf.GetMaxHealth then pcall(wolf.SetHealth, wolf, wolf:GetMaxHealth()) end
    return true
   end

   -- Phase 1: Wait 2 server ticks after spawn so Source 2 finishes creature init, then test baseline same-corridor movement with NO wall (timescale 1.0)
   scheduleThink(run, 0.06, function()
    if not isAliveEnt(wolf) then
     finishCase(run, false, "mobile_unit_died_before_baseline")
     return nil
    end
    resetWolfAtStart()
    local baseStart = copyVec(wolf:GetAbsOrigin())
    logLine("STEP", "case=drow_g2 step=01_baseline_move")
    Bridge.emitProbe("drow_g2")
    takeShot("drow_g2", "01_baseline_move")
    local baseMoved = moveUnitTo(wolf, corridorGoal)

    scheduleThink(run, 0.85, function()
     local baseEnd = isAliveEnt(wolf) and copyVec(wolf:GetAbsOrigin()) or nil
     local baseDisp = (baseStart and baseEnd) and round(dist2D(baseStart, baseEnd), 1) or -1
     local baseEndX = baseEnd and round(baseEnd.x - c.x, 1) or -9999
     local baseStartY = baseStart and round(baseStart.y - c.y, 1) or -9999
     local baseEndY = baseEnd and round(baseEnd.y - c.y, 1) or -9999
     local baseAtkTarget = getUnitAttackTargetName(wolf)
     local baselineMoveOk = (baseMoved == true and baseEnd ~= nil and baseDisp >= 100 and baseEndX > 780)
     logLine("BASELINE_MOVE", string.format(
      "case=drow_g2 moved=%s startX=%.1f startY=%.1f endX=%.1f endY=%.1f disp=%.1f speed=%.1f hasMoveCap=%s atkTarget=%s baselineMoveOk=%s",
      tostring(baseMoved), baseStart and (baseStart.x - c.x) or -9999, baseStartY, baseEndX, baseEndY, baseDisp, idealSpeed, tostring(hasMoveCap), baseAtkTarget, tostring(baselineMoveOk)
     ))
     if not baselineMoveOk then
      finishCase(run, false, string.format("baseline_unit_did_not_move disp=%.1f endX=%.1f endY=%.1f", baseDisp, baseEndX, baseEndY))
      return nil
     end

     local stillOk, drift = checkHeroStillStable()
     if not stillOk then
      finishCase(run, false, string.format("hero_position_unstable drift=%.1f", drift))
      return nil
     end

     -- Phase 2: Reset, switch to timescale 0.5, cast Gust, poll until real wall forms
     resetWolfAtStart()
     placeHero(stableHero, lockedHome, fwd)
     snapCamera(0, wolf)
     setTimescale(0.5)
     logLine("STEP", "case=drow_g2 step=01_precast")
     local startPr = Bridge.emitProbe("drow_g2")
     local startObs = (startPr and startPr.arena and startPr.arena.drow and startPr.arena.drow.obstructionEnts) or 0
     takeShot("drow_g2", "01_precast")

     local castOk, castMode = castAbilityOnPos(stableHero, "drow_ranger_wave_of_silence", wallTarget)
     logLine("CAST", "case=drow_g2 ability=drow_ranger_wave_of_silence ok=" .. tostring(castOk) .. " mode=" .. tostring(castMode))

     local peakModels, peakBlocks, peakGustUnits = 0, 0, 0
     local function recordPeaks(probe)
      local dw = probe and probe.arena and probe.arena.drow
      if not dw then return end
      if (dw.wallModels or 0) > peakModels then peakModels = dw.wallModels end
      if (dw.wallBlocks or 0) > peakBlocks then peakBlocks = dw.wallBlocks end
      if (dw.gustIceUnits or 0) > peakGustUnits then peakGustUnits = dw.gustIceUnits end
     end

     local wallPollStart = now()
     local wallSeen = false
     local function runBlockedPhase()
      local kbWaitStart = now()
      local function beginBlockedCheck()
       local hOk, hDrift = checkHeroStillStable()
       if not hOk then
        finishCase(run, false, string.format("hero_position_unstable drift=%.1f", hDrift))
        return nil
       end
       if not isAliveEnt(wolf) then
        finishCase(run, false, "mobile_unit_died_before_block_check")
        return nil
       end
       if isUnitMotionLocked(wolf) and (now() - kbWaitStart) < 0.9 then
        return 0.06
       end
       local function launchBlockedWalk()
        if not isAliveEnt(wolf) then
         finishCase(run, false, "mobile_unit_died_before_block_check")
         return nil
        end
        disableUnitAutoAcquire(wolf)
        local blockStartPos = copyVec(wolf:GetAbsOrigin())
        local preDw = collectDrowMetrics(stableHero) or {}
        local preWallBlocks = preDw.wallBlocks or 0
        local moved = moveUnitTo(wolf, corridorGoal)

        -- Phase 3: Wait 1.0s game time and verify wall actually blocked straight crossing
        scheduleThink(run, 1.0, function()
         logLine("STEP", "case=drow_g2 step=03_blocked_path")
         local prBlock = Bridge.emitProbe("drow_g2")
         recordPeaks(prBlock)
         local midDw = prBlock and prBlock.arena and prBlock.arena.drow or {}
         local midWallBlocks = midDw.wallBlocks or 0
         local blockEndPos = isAliveEnt(wolf) and copyVec(wolf:GetAbsOrigin()) or nil
         local blockStartX = round(blockStartPos.x - c.x, 1)
         local blockEndX = blockEndPos and round(blockEndPos.x - c.x, 1) or -9999
         local blockEndY = blockEndPos and round(blockEndPos.y - c.y, 1) or -9999
         local blockDisp = blockEndPos and round(dist2D(blockStartPos, blockEndPos), 1) or -1
         local wallActiveDuringCheck = (preWallBlocks > 0 and midWallBlocks > 0)
         local wallBlockedOk = (moved == true and blockEndPos ~= nil and wallActiveDuringCheck and (blockEndX < 755 or math.abs(blockEndY) > 140))
         logLine("BLOCK_CHECK", string.format(
          "case=drow_g2 moved=%s blockStartX=%.1f blockEndX=%.1f blockEndY=%.1f disp=%.1f preWallBlocks=%d wallBlocks=%d wallBlockedOk=%s",
          tostring(moved), blockStartX, blockEndX, blockEndY, blockDisp, preWallBlocks, midWallBlocks, tostring(wallBlockedOk)
         ))
         takeShot("drow_g2", "03_blocked_path")

         -- Phase 4: Poll until wall fully expires & cleans up (up to 6.0s game time)
         local cleanPollStart = now()
         local function pollCleanup()
          local prChk = Bridge.buildProbe("drow_g2")
          local dwChk = prChk and prChk.arena and prChk.arena.drow or {}
          local curWalls = dwChk.wallCount or 0
          local curModels = dwChk.wallModels or 0
          local curBlocks = dwChk.wallBlocks or 0
          local curFx = dwChk.wallFx or 0
          local curGust = dwChk.gustIceUnits or 0
          local curObs = dwChk.obstructionEnts or 0
          local isClean = (curWalls == 0 and curModels == 0 and curBlocks == 0 and curFx == 0 and curGust == 0 and curObs <= startObs)
          if not isClean and (now() - cleanPollStart) < 6.0 then
           return 0.25
          end

          logLine("STEP", "case=drow_g2 step=04_cleanup")
          local pr3 = Bridge.emitProbe("drow_g2")
          local dw = pr3 and pr3.arena and pr3.arena.drow or {}
          local endWalls = dw.wallCount or 0
          local endModels = dw.wallModels or 0
          local endBlocks = dw.wallBlocks or 0
          local endFx = dw.wallFx or 0
          local endGust = dw.gustIceUnits or 0
          local endObs = dw.obstructionEnts or 0
          takeShot("drow_g2", "04_cleanup")
          local cleanEnd = (endWalls == 0 and endModels == 0 and endBlocks == 0 and endFx == 0 and endGust == 0 and endObs <= startObs)

          -- Phase 5: Restore timescale 1.0, let GridNav finish reopening (0.15s), & prove same corridor is passable again
          setTimescale(1.0)
          resetWolfAtStart()
          scheduleThink(run, 0.15, function()
           resetWolfAtStart()
           local postStart = isAliveEnt(wolf) and copyVec(wolf:GetAbsOrigin()) or nil
           local postMoved = moveUnitTo(wolf, corridorGoal)

           scheduleThink(run, 0.85, function()
            local postEnd = isAliveEnt(wolf) and copyVec(wolf:GetAbsOrigin()) or nil
            local postDisp = (postStart and postEnd) and round(dist2D(postStart, postEnd), 1) or -1
            local postEndX = postEnd and round(postEnd.x - c.x, 1) or -9999
            local postStartY = postStart and round(postStart.y - c.y, 1) or -9999
            local postEndY = postEnd and round(postEnd.y - c.y, 1) or -9999
            local postAtkTarget = getUnitAttackTargetName(wolf)
            local postCleanupMoveOk = (postMoved == true and isAliveEnt(wolf) and postEnd ~= nil and postDisp >= 100 and postEndX > 780)
            logLine("STEP", "case=drow_g2 step=05_post_cleanup_move")
            Bridge.emitProbe("drow_g2")
            logLine("POST_CLEANUP_MOVE", string.format(
             "case=drow_g2 moved=%s startX=%.1f startY=%.1f endX=%.1f endY=%.1f disp=%.1f atkTarget=%s postCleanupMoveOk=%s",
             tostring(postMoved), postStart and (postStart.x - c.x) or -9999, postStartY, postEndX, postEndY, postDisp, postAtkTarget, tostring(postCleanupMoveOk)
            ))
            takeShot("drow_g2", "05_post_cleanup_move")

            checkHeroStillStable()
            local ok = heroStableOk and baselineMoveOk and castOk and wallSeen and wallBlockedOk and cleanEnd and postCleanupMoveOk
            finishCase(run, ok, string.format(
             "heroStableOk=%s baselineMoveOk=%s castOk=%s wallSeen=%s wallBlockedOk=%s cleanEnd=%s postCleanupMoveOk=%s peakModels=%d peakBlocks=%d endWalls=%d endBlocks=%d endModels=%d endFx=%d startObs=%d endObs=%d",
             tostring(heroStableOk), tostring(baselineMoveOk), tostring(castOk), tostring(wallSeen),
             tostring(wallBlockedOk), tostring(cleanEnd), tostring(postCleanupMoveOk),
             peakModels, peakBlocks, endWalls, endBlocks, endModels, endFx, startObs, endObs
            ))
            return nil
           end)
           return nil
          end)
          return nil
         end
         scheduleThink(run, 0.25, pollCleanup)
         return nil
        end)
        return nil
       end
       -- Ensure wolf starts cleanly on the near side of the wall plane (x < 700)
       local curWPos = copyVec(wolf:GetAbsOrigin())
       local relX = curWPos.x - c.x
       local relY = curWPos.y - c.y
       if relX >= 700 or relX < 520 or math.abs(relY) > 60 then
        resetWolfAtStart()
        scheduleThink(run, 0.06, launchBlockedWalk)
       else
        launchBlockedWalk()
       end
       return nil
      end
      if isUnitMotionLocked(wolf) then
       scheduleThink(run, 0.06, beginBlockedCheck)
      else
       beginBlockedCheck()
      end
     end

     local function pollWallActive()
      local pr = Bridge.buildProbe("drow_g2")
      recordPeaks(pr)
      local dw = pr and pr.arena and pr.arena.drow or {}
      local curBlocks = dw.wallBlocks or 0
      local curModels = dw.wallModels or 0
      if curBlocks > 0 and curModels > 0 then
       wallSeen = true
       logLine("STEP", "case=drow_g2 step=02_wall_active")
       Bridge.emitProbe("drow_g2")
       takeShot("drow_g2", "02_wall_active")
       runBlockedPhase()
       return nil
      end
      if (now() - wallPollStart) >= 2.0 then
       logLine("STEP", "case=drow_g2 step=02_wall_active")
       Bridge.emitProbe("drow_g2")
       takeShot("drow_g2", "02_wall_active")
       finishCase(run, false, string.format(
        "wall_did_not_form castOk=%s wallSeen=false peakModels=%d peakBlocks=%d",
        tostring(castOk), peakModels, peakBlocks
       ))
       return nil
      end
      return 0.15
     end
     scheduleThink(run, 0.15, pollWallActive)
     return nil
    end)
    return nil
   end)
  end)
 end)
end

local function runDrowFull(run)
 sendConsole("sv_cheats 1")
 prepareArenaForTest(run)
 setTimescale(0.5)
 ensureHero(run, "drow_ranger", function(hero)
  clearArena()
  refreshHeroAndLevel(hero, 30)
  local TT = getTestTools()
  if TT then TT:execute(0, "hero.gifts_all", { state = "on" }) end
  local c = arenaCenter()
  local fwd = makeVec(1, 0, 0)
  local dummyPos = makeVec(c.x + 450, c.y, c.z)
  placeHero(hero, c, fwd)
  snapCamera(0, hero)
  local dummy = spawnDummyAt(dummyPos, hero)
  local m = state.gifts and state.gifts.mods and state.gifts.mods[0] or nil
  local okD, Drow = pcall(require, "winter.second_drow")

  local g1Seen, peakWallG2, g3Seen, g4Seen, bonus = false, 0, false, false, 0
  local function recordG2(probe)
   local dw = probe and probe.arena and probe.arena.drow
   if not dw then return end
   local cur = math.max(dw.wallCount or 0, dw.wallModels or 0, dw.wallBlocks or 0, dw.gustIceUnits or 0)
   if cur > peakWallG2 then peakWallG2 = cur end
  end
  local function recordG3(probe)
   local dw = probe and probe.arena and probe.arena.drow
   if dw and (dw.sliding == true or (dw.slideTrailCount or 0) > 0) then
    g3Seen = true
   end
   if isValidEnt(hero) then
    if hero.wcDrowSlideSession ~= nil then g3Seen = true end
    if hero.HasModifier and hero:HasModifier("modifier_wc_drow_slide") then g3Seen = true end
   end
  end

  logLine("STEP", "case=drow_full step=01_g1_snowman")
  if okD and Drow and Drow.stack and m and isValidEnt(dummy) then
   for _ = 1, 3 do pcall(Drow.stack, m, dummy) end
  end
  local pr1 = Bridge.emitProbe("drow_full")
  local dw1 = pr1 and pr1.arena and pr1.arena.drow or {}
  g1Seen = ((dw1.snowUnits or 0) > 0)
   or (isValidEnt(dummy) and dummy.HasModifier and dummy:HasModifier("modifier_wc_drow_hypothermia") or false)
  takeShot("drow_full", "01_g1_snowman")

  if not scheduleThink(run, 0.8, function()
   logLine("STEP", "case=drow_full step=02_g2_wall")
   castAbilityOnPos(hero, "drow_ranger_wave_of_silence", dummyPos)
   recordG2(Bridge.emitProbe("drow_full"))
   takeShot("drow_full", "02_g2_wall")

   if not scheduleThink(run, 1.0, function()
    logLine("STEP", "case=drow_full step=03_g3_slide")
    local castSlide = castAbilityOnPos(hero, "wc_drow_slide_multishot", dummyPos)
    if not castSlide then castAbilityOnPos(hero, "drow_ranger_multishot", dummyPos) end
    local pr3 = Bridge.emitProbe("drow_full")
    recordG2(pr3)
    recordG3(pr3)
    takeShot("drow_full", "03_g3_slide")

    if not scheduleThink(run, 1.2, function()
     logLine("STEP", "case=drow_full step=04_g4_mark")
     local g4Applied = false
     if okD and Drow and Drow.markTarget and m and isValidEnt(dummy) then
      local okM, resM = pcall(Drow.markTarget, m, dummy, 6)
      local dmAfterMark = collectDrowMetrics(hero)
      g4Applied = (okM and resM == true) or ((dmAfterMark and dmAfterMark.marks or 0) > 0)
      if Drow.procMark then
       local okP, b = pcall(Drow.procMark, m, dummy, {}, 100)
       if okP and isFiniteNumber(b) then bonus = b end
      end
     end
     g4Seen = g4Applied and (bonus > 0)
     logLine("MARK_CHECK", "case=drow_full applied=" .. tostring(g4Applied) .. " bonus=" .. tostring(bonus))
     local pr4 = Bridge.emitProbe("drow_full")
     recordG2(pr4)
     recordG3(pr4)
     takeShot("drow_full", "04_g4_mark")

     if not scheduleThink(run, 4.5, function()
      logLine("STEP", "case=drow_full step=05_cleanup")
      if okD and Drow and Drow.cleanup and m then pcall(Drow.cleanup, m, "autotest") end
      local pr = Bridge.emitProbe("drow_full")
      takeShot("drow_full", "05_cleanup")
      local dw = pr and pr.arena and pr.arena.drow or {}
      local g2Seen = (peakWallG2 > 0)
      local clean = (dw.wallCount or 0) == 0 and (dw.snowUnits or 0) == 0 and not dw.sliding
      local ok = g1Seen and g2Seen and g3Seen and g4Seen and clean
      finishCase(run, ok, string.format(
       "g1=%s g2=%s g3=%s g4=%s bonus=%s clean=%s",
       tostring(g1Seen), tostring(g2Seen), tostring(g3Seen), tostring(g4Seen), tostring(bonus), tostring(clean)
      ))
     end) then return end
    end) then return end
   end) then return end
  end) then return end
 end)
end

local function runEtSpirits(run)
 sendConsole("sv_cheats 1")
 prepareArenaForTest(run)
 local TT = getTestTools()
 if not TT then
  finishCase(run, false, "reason=no_test_tools")
  return
 end
 local okStart, startMsg = TT:execute(0, "boss.start", { bossId = "boss_elder_titan" })
 local hero = getHero()
 local c = arenaCenter()
 if isValidEnt(hero) then
  placeHero(hero, makeVec(c.x, c.y - 480, c.z), makeVec(0, 1, 0))
  snapCamera(0, hero)
 end
 logLine("STEP", "case=et_spirits step=01_start ok=" .. tostring(okStart) .. " msg=" .. sanitize(startMsg, 80))
 Bridge.emitProbe("et_spirits")
 takeShot("et_spirits", "01_start")

 if not scheduleThink(run, 0.6, function()
  logLine("STEP", "case=et_spirits step=02_spirits_cast")
  local okCast, castMsg = TT:execute(0, "boss.cast_pattern", { bossId = "elder_titan", patternId = "astral_spirits" })
  logLine("CAST", "case=et_spirits pattern=astral_spirits ok=" .. tostring(okCast) .. " msg=" .. sanitize(castMsg, 80))
  Bridge.emitProbe("et_spirits")
  takeShot("et_spirits", "02_spirits_cast")

  if not scheduleThink(run, 2.0, function()
   logLine("STEP", "case=et_spirits step=03_spirits_active")
   local pr = Bridge.emitProbe("et_spirits")
   takeShot("et_spirits", "03_spirits_active")
   local etInfo = pr and pr.arena and pr.arena.bossState and pr.arena.bossState.et
   local spiritCount = etInfo and etInfo.spiritCount or 0
   local windup = etInfo and etInfo.echoStompWindup or nil
   local collapsedTiles = etInfo and etInfo.collapsedTiles or 0

   if not scheduleThink(run, 4.0, function()
    logLine("STEP", "case=et_spirits step=04_cleanup")
    TT:execute(0, "encounter.clear", {})
    local prEnd = Bridge.emitProbe("et_spirits")
    takeShot("et_spirits", "04_cleanup")
    local windupOk = (windup ~= nil and math.abs(windup - 2.4) < 1e-3)
    local clean = (prEnd and prEnd.arena and prEnd.arena.activeEncounter == nil)
    local ok = okStart and okCast and (spiritCount > 0) and windupOk and clean
    finishCase(run, ok, string.format(
     "spirits=%d echoStompWindup=%s collapsedTiles=%d okCast=%s clean=%s",
     spiritCount, tostring(windup), collapsedTiles, tostring(okCast), tostring(clean)
    ))
   end) then return end
  end) then return end
 end) then return end
end

local function findBossEntry(id)
 local EM = getEncounters()
 if EM and EM.bosses and EM.bosses.getBoss then
  local okB, b = pcall(EM.bosses.getBoss, EM.bosses, id)
  if okB and b then return b end
 end
 if EM and EM.bosses and EM.bosses.getBosses then
  local okL, list = pcall(EM.bosses.getBosses, EM.bosses)
  if okL and type(list) == "table" then
   for _, b in ipairs(list) do
    if b and b.id == id then return b end
   end
  end
 end
 return nil
end

local function runOgreDuo(run)
 sendConsole("sv_cheats 1")
 prepareArenaForTest(run)
 local TT = getTestTools()
 if not TT then
  finishCase(run, false, "reason=no_test_tools")
  return
 end
 local okStart, startMsg = TT:execute(0, "boss.start", { bossId = "ogre_duo" })
 local hero = getHero()
 local c = arenaCenter()
 if isValidEnt(hero) then
  placeHero(hero, makeVec(c.x, c.y - 420, c.z), makeVec(0, 1, 0))
  snapCamera(0, hero)
 end
 logLine("STEP", "case=ogre_duo step=01_start ok=" .. tostring(okStart) .. " msg=" .. sanitize(startMsg, 80))
 Bridge.emitProbe("ogre_duo")
 takeShot("ogre_duo", "01_start")

 if not scheduleThink(run, 0.6, function()
  logLine("STEP", "case=ogre_duo step=02_frost_push")
  local okPush, pushMsg = TT:execute(0, "ogre.force_mage_push", {})
  if not okPush then
   okPush, pushMsg = TT:execute(0, "boss.cast_pattern", { bossId = "ogre_frostmage", patternId = "frost_push" })
  end
  logLine("CAST", "case=ogre_duo pattern=frost_push ok=" .. tostring(okPush) .. " msg=" .. sanitize(pushMsg, 80))
  Bridge.emitProbe("ogre_duo")
  takeShot("ogre_duo", "02_frost_push")

  local waitStart = nil
  local function waitForPushDone()
   if not waitStart then waitStart = now() end
   local mageBoss = findBossEntry("ogre_frostmage")
   local busy = (mageBoss and mageBoss.activeAttack ~= nil)
   if busy and (now() - waitStart) < 6.0 then
    return 0.25
   end
   logLine("STEP", "case=ogre_duo step=03_ice_proj")
   local okIce, iceMsg = TT:execute(0, "boss.cast_pattern", { bossId = "ogre_frostmage", patternId = "ice_projectile" })
   logLine("CAST", "case=ogre_duo pattern=ice_projectile ok=" .. tostring(okIce) .. " msg=" .. sanitize(iceMsg, 80))
   Bridge.emitProbe("ogre_duo")
   takeShot("ogre_duo", "03_ice_proj")

   scheduleThink(run, 2.5, function()
    logLine("STEP", "case=ogre_duo step=04_cleanup")
    TT:execute(0, "encounter.clear", {})
    local prEnd = Bridge.emitProbe("ogre_duo")
    takeShot("ogre_duo", "04_cleanup")
    local clean = (prEnd and prEnd.arena and prEnd.arena.activeEncounter == nil)
    local ok = okStart and okPush and okIce and clean
    finishCase(run, ok, string.format(
     "okPush=%s okIce=%s clean=%s",
     tostring(okPush), tostring(okIce), tostring(clean)
    ))
   end)
   return nil
  end
  if not scheduleThink(run, 2.0, waitForPushDone) then return end
 end) then return end
end

local function runMassEncounter(run, opts)
 sendConsole("sv_cheats 1")
 prepareArenaForTest(run)
 local TT = getTestTools()
 if not TT then
  finishCase(run, false, "reason=no_test_tools")
  return
 end
 local encId = (opts and opts.encounter) or "wolf"
 local EM = getEncounters()
 if EM and EM.registry and EM.registry.get and not EM.registry.get(encId) then
  encId = "wolf"
 end
 local okStart, startMsg = TT:execute(0, "encounter.start", { encounterId = encId })
 local hero = getHero()
 local c = arenaCenter()
 if isValidEnt(hero) then
  local hp = hero.GetAbsOrigin and hero:GetAbsOrigin() or nil
  if hp and (hp.y or 0) < -2000 then
   placeHero(hero, makeVec(c.x, c.y - 480, c.z), makeVec(0, 1, 0))
  end
  snapCamera(0, hero)
 end
 logLine("STEP", "case=mass_encounter step=01_start enc=" .. sanitize(encId, 32) .. " ok=" .. tostring(okStart) .. " msg=" .. sanitize(startMsg, 80))
 Bridge.emitProbe("mass_encounter")
 takeShot("mass_encounter", "01_start")

 if not scheduleThink(run, 1.5, function()
  logLine("STEP", "case=mass_encounter step=02_wave_active")
  local pr = Bridge.emitProbe("mass_encounter")
  local foes = pr and pr.arena and pr.arena.foeCount or 0
  takeShot("mass_encounter", "02_wave_active")

  if not scheduleThink(run, 3.5, function()
   logLine("STEP", "case=mass_encounter step=03_cleanup")
   TT:execute(0, "encounter.clear", {})
   local prEnd = Bridge.emitProbe("mass_encounter")
   takeShot("mass_encounter", "03_cleanup")
   local clean = (prEnd and prEnd.arena and prEnd.arena.activeEncounter == nil)
   local ok = okStart and (foes > 0) and clean
   finishCase(run, ok, "enc=" .. sanitize(encId, 32) .. " foes=" .. tostring(foes) .. " clean=" .. tostring(clean))
  end) then return end
 end) then return end
end

local function runComplexInput(run, opts)
 sendConsole("sv_cheats 1")
 prepareArenaForTest(run)
 setTimescale(1)
 local shortHero = (opts and opts.hero == "brewmaster") and "brewmaster" or "bounty_hunter"
 ensureHero(run, shortHero, function(hero)
  clearArena()
  refreshHeroAndLevel(hero, 30)
  local TT = getTestTools()
  if TT then
   if shortHero == "bounty_hunter" then
    TT:execute(0, "hero.gifts_all", { state = "off" })
    TT:execute(0, "hero.gift_toggle", { slot = 2, state = "on" })
   else
    TT:execute(0, "hero.gifts_all", { state = "on" })
   end
  end
  local c = arenaCenter()
  local fwd = makeVec(1, 0, 0)
  local dummyPos = makeVec(c.x + 350, c.y, c.z)
  placeHero(hero, c, fwd)
  snapCamera(0, hero)
  spawnDummyAt(dummyPos, hero)

  logLine("STEP", "case=complex_input step=01_setup hero=" .. shortHero)
  Bridge.emitProbe("complex_input")
  takeShot("complex_input", "01_setup")
  logLine("READY_FOR_INPUT", "case=complex_input hero=" .. shortHero .. " targetDist=350")

  if not scheduleThink(run, 30.0, function()
   finishCase(run, true, "hero=" .. shortHero .. " note=input_window_elapsed")
  end) then return end
 end)
end

local SCENARIOS = {
 drow_g2 = runDrowG2,
 drow_full = runDrowFull,
 et_spirits = runEtSpirits,
 ogre_duo = runOgreDuo,
 mass_encounter = runMassEncounter,
 complex_input = runComplexInput,
}

function Bridge.stopActive(reason)
 local prev = state.activeRun
 if prev then
  prev.cancelled = true
  state.activeRun = nil
  runCleanups(prev)
  setTimescale(1)
  logLine("STOPPED", "case=" .. sanitize(prev.case, 48) .. " reason=" .. sanitize(reason or "manual", 48))
  return true
 end
 setTimescale(1)
 return false
end

function Bridge.runScenario(caseName, opts)
 if caseName == "stop" then
  Bridge.stopActive("cmd_stop")
  return true
 end
 local fn = SCENARIOS[caseName]
 if not fn then
  logLine("CASE_DONE", "case=" .. sanitize(caseName, 48) .. " ok=false err=unknown_case")
  return false, "unknown_case"
 end
 if state.activeRun then
  Bridge.stopActive("replaced_by_" .. caseName)
 end
 state.runSeq = state.runSeq + 1
 local run = {
  id = state.runSeq,
  case = caseName,
  cancelled = false,
  stepSeq = 0,
  cleanups = {},
 }
 state.activeRun = run
 logLine("CASE_START", "case=" .. sanitize(caseName, 48))
 local ok, err = pcall(fn, run, opts or {})
 if not ok then
  runCleanups(run)
  logLine("CASE_DONE", "case=" .. sanitize(caseName, 48) .. " ok=false err=" .. sanitize(err, 200))
  setTimescale(1)
  if state.activeRun == run then state.activeRun = nil end
  Bridge.maybeScheduleQuit()
  return false, tostring(err)
 end
 return true
end

function Bridge.checkAutoTrigger()
 if state.autoTriggered then return false end
 if not isTestAllowed() then return false end
 if not Convars or not Convars.GetStr then return false end
 local okC, raw = pcall(Convars.GetStr, Convars, "wc_autotest_case")
 if not okC then return false end
 local caseName = sanitize(raw, 64)
 if caseName == "" then return false end
 if GameRules and GameRules.State_Get then
  local okS, grState = pcall(GameRules.State_Get, GameRules)
  if not okS then return false end
  if DOTA_GAMERULES_STATE_GAME_IN_PROGRESS and grState < DOTA_GAMERULES_STATE_GAME_IN_PROGRESS then
   return false
  end
  if DOTA_GAMERULES_STATE_POST_GAME and grState >= DOTA_GAMERULES_STATE_POST_GAME then
   return false
  end
 end
 local hero = getHero()
 if not isAliveEnt(hero) then return false end
 state.autoTriggered = true
 logLine("AUTO_TRIGGER", "case=" .. caseName)
 local gm = getGameMode()
 if gm and gm.SetContextThink then
  local thinkName = DoUniqueString and DoUniqueString("wc_at_auto") or "wc_at_auto"
  pcall(gm.SetContextThink, gm, thinkName, function()
   Bridge.runScenario(caseName)
   return nil
  end, 2.0)
 else
  Bridge.runScenario(caseName)
 end
 return true
end

local function startAutoWatcher()
 if state.autoWatcherStarted then return end
 local gm = getGameMode()
 if not gm or not gm.SetContextThink then return end
 state.autoWatcherStarted = true
 local name = DoUniqueString and DoUniqueString("wc_at_watch") or "wc_at_watch"
 pcall(gm.SetContextThink, gm, name, function()
  if state.autoTriggered then return nil end
  if GameRules and GameRules.State_Get and DOTA_GAMERULES_STATE_POST_GAME then
   local okS, st = pcall(GameRules.State_Get, GameRules)
   if okS and st >= DOTA_GAMERULES_STATE_POST_GAME then return nil end
  end
  pcall(Bridge.checkAutoTrigger)
  return 0.5
 end, 0.5)
end

local function registerConvars()
 if not Convars then return end
 if state.convarsRef == Convars then return end
 state.convarsRef = Convars

 if Convars.RegisterConvar then
  Convars:RegisterConvar("wc_autotest_case", "", "Auto-run Winter Coop autotest scenario on hero spawn", 0)
  Convars:RegisterConvar("wc_autotest_quit", "0", "Quit Dota 2 2s after autotest CASE_DONE when set to 1", 0)
 end

 if Convars.RegisterCommand then
  Convars:RegisterCommand("wc_tt", function(_, actionId, ...)
   if not isTestAllowed() then
    logLine("DENIED", "cmd=wc_tt reason=not_test_mode")
    return
   end
   local id = sanitize(actionId, 80)
   if id == "" then
    logLine("TT_RESULT", "action= ok=false msg=missing_action_id")
    return
   end
   local rawArgs = { ... }
   local params = parseKvArgs(rawArgs, 1)
   local TT = getTestTools()
   if not TT then
    logLine("TT_RESULT", "action=" .. id .. " ok=false msg=test_tools_unavailable")
    return
   end
   local callOk, resOk, resMsg = pcall(TT.execute, TT, 0, id, params)
   if not callOk then
    logLine("TT_RESULT", "action=" .. id .. " ok=false msg=" .. sanitize(resOk, 180))
    return
   end
   logLine("TT_RESULT", "action=" .. id .. " ok=" .. tostring(resOk == true) .. " msg=" .. sanitize(resMsg, 180))
  end, "Execute a Winter Coop TestTools action: wc_tt <actionId> [key=val ...]", 0)

  Convars:RegisterCommand("wc_cmd", function(_, ...)
   if not isTestAllowed() then
    logLine("DENIED", "cmd=wc_cmd reason=not_test_mode")
    return
   end
   local parts = {}
   local rawArgs = { ... }
   for _, a in ipairs(rawArgs) do
    local s = sanitize(a, 120)
    if s ~= "" then parts[#parts + 1] = s end
   end
   local joined = table.concat(parts, " ")
   local devExec = getDevExec()
   if not devExec then
    logLine("CMD_DONE", "cmd=" .. sanitize(joined, 160) .. " ok=false err=dev_exec_unavailable")
    return
   end
   local ok, execOk, errOrMsg = pcall(devExec, 0, "-wc " .. joined, { fromConsole = true })
   if not ok then
    logLine("CMD_DONE", "cmd=" .. sanitize(joined, 160) .. " ok=false err=" .. sanitize(execOk, 160))
    return
   end
   if execOk == false then
    logLine("CMD_DONE", "cmd=" .. sanitize(joined, 160) .. " ok=false err=" .. sanitize(errOrMsg, 160))
    return
   end
   logLine("CMD_DONE", "cmd=" .. sanitize(joined, 160))
  end, "Execute a Winter Coop dev chat command: wc_cmd <cmd> [arg1] [arg2]", 0)

  Convars:RegisterCommand("wc_probe", function(_, scope)
   if not isTestAllowed() then
    logLine("DENIED", "cmd=wc_probe reason=not_test_mode")
    return
   end
   Bridge.emitProbe(sanitize(scope, 48) ~= "" and sanitize(scope, 48) or "all")
  end, "Emit structured JSON telemetry probe: wc_probe [scope]", 0)

  Convars:RegisterCommand("wc_autotest", function(_, caseName, ...)
   if not isTestAllowed() then
    logLine("DENIED", "cmd=wc_autotest reason=not_test_mode")
    return
   end
   local name = sanitize(caseName, 48)
   if name == "" then
    logLine("CASE_DONE", "case= ok=false err=missing_case_name")
    return
   end
   local rawArgs = { ... }
   local opts, positional = parseKvArgs(rawArgs, 1)
   if name == "mass_encounter" and not opts.encounter and positional[1] then
    opts.encounter = positional[1]
   elseif name == "complex_input" and not opts.hero and positional[1] then
    opts.hero = positional[1]
   end
   Bridge.runScenario(name, opts)
  end, "Run deterministic Winter Coop autotest scenario: wc_autotest <caseName|stop> [opts]", 0)
 end
end

function Bridge.init(deps)
 deps = deps or {}
 state.runState = deps.runState or state.runState
 state.team = deps.team or state.team
 state.arena = deps.arena or state.arena
 state.gifts = deps.gifts or state.gifts
 state.run = deps.run or state.run
 state.hall = deps.hall or state.hall
 state.encounters = deps.encounters or state.encounters
 state.testTools = deps.testTools or state.testTools
 state.dev = deps.dev or state.dev
 state.activeRun = nil
 state.lastTimescale = 1.0
 state.autoTriggered = false
 state.autoWatcherStarted = false
 state.quitScheduled = false
 registerConvars()
 startAutoWatcher()
 if GameRules then GameRules.WinterAutotestBridge = Bridge end
 return Bridge
end

function Bridge.getState()
 return state
end

return Bridge
