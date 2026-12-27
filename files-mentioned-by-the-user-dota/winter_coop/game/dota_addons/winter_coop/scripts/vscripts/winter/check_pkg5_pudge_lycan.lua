-- Isolated Lua 5.1 / LuaJIT behavioral test suite for Wave 5A Track 2 (feat/pkg5-pudge-lycan):
--   (a) Pudge: silent passive Rot (zero Hero_Pudge.Rot EmitSound), defensive StopSound on toggle,
--       Ringmaster Whoopee Cushion dense cloud + burst VFX, zero leaked FX on expiry & P.cleanup.
--   (b) Pudge Junior: boredom meter (+10/s, snap 0 on combat, -55 on finish), 4 utility actions
--       (scores 0.22..0.38, interruptThreshold=0.08), exploreIdx anti-deadlock, stall timeout,
--       live father/ally lapping + ally death/leash abort, immediate combat interrupt.
--   (c) Lycan: unified wc_lycan_pounce intrinsic modifier, Client-VM safety (zero require()),
--       Feral Impulse aura filtering & Break respect, hardened CastFilterResultTarget,
--       modifier_wc_pounce_leap LUA_MODIFIER_MOTION_BOTH parabolic flight, interrupt & landing.
-- Exposes { run = function() ... end } and auto-runs when invoked directly via CLI.

local function makeVecMT()
 local VecMT = {}
 VecMT.__index = VecMT
 local function Vec(x, y, z)
  return setmetatable({ x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }, VecMT)
 end
 function VecMT:__add(b) return Vec(self.x + b.x, self.y + b.y, self.z + b.z) end
 function VecMT:__sub(b) return Vec(self.x - b.x, self.y - b.y, self.z - b.z) end
 function VecMT:__mul(s)
  if type(self) == "number" then return Vec(self * s.x, self * s.y, self * s.z) end
  return Vec(self.x * s, self.y * s, self.z * s)
 end
 function VecMT:__div(s) return Vec(self.x / s, self.y / s, self.z / s) end
 function VecMT:__unm() return Vec(-self.x, -self.y, -self.z) end
 function VecMT:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
 function VecMT:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
 function VecMT:Normalized()
  local l = self:Length()
  if l < 1e-6 then return Vec(1, 0, 0) end
  return Vec(self.x / l, self.y / l, self.z / l)
 end
 function VecMT:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
 return Vec
end

local function runInIsolatedEnv(fn)
 local savedLoaded = {}
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end
 local savedPath = package.path
 local savedMT = getmetatable(_G)
 local savedGlobals = {}
 for k, v in pairs(_G) do savedGlobals[k] = v end

 setmetatable(_G, nil)
 for k in pairs(package.loaded) do
  if k:match("^winter%.") or k:match("^wc_") then package.loaded[k] = nil end
 end

 local vscriptsDir = nil
 local src = (debug and debug.getinfo and debug.getinfo(1, "S") and debug.getinfo(1, "S").source) or ""
 if src:sub(1, 1) == "@" then
  src = src:sub(2):gsub("\\", "/")
  vscriptsDir = src:match("^(.*)/winter/check_pkg5_pudge_lycan%.lua$")
 end
 if not vscriptsDir and arg and arg[0] then
  local selfPath = arg[0]:gsub("\\", "/")
  vscriptsDir = selfPath:match("^(.*)/winter/check_pkg5_pudge_lycan%.lua$")
 end
 if vscriptsDir then
  package.path = vscriptsDir .. "/?.lua;" .. vscriptsDir .. "/?/init.lua;" .. package.path
 end

 local ok, err = pcall(fn, vscriptsDir)

 setmetatable(_G, nil)
 for k in pairs(package.loaded) do
  if savedLoaded[k] == nil then package.loaded[k] = nil end
 end
 for k, v in pairs(savedLoaded) do package.loaded[k] = v end
 package.path = savedPath
 for k in pairs(_G) do
  if savedGlobals[k] == nil then rawset(_G, k, nil) end
 end
 for k, v in pairs(savedGlobals) do
  if rawget(_G, k) ~= v then rawset(_G, k, v) end
 end
 setmetatable(_G, savedMT)

 if not ok then error(err, 0) end
end

local function testPudgeSilentRotAndWhoopeeCloud()
 local Vec = makeVecMT()
 local now = 10.0
 local nextId = 1
 local uniq = 0
 local thinks = {}
 local particles = {}
 local particleLog = {}
 local doubleDestroyed = {}
 local sounds = {}
 local unitList = {}
 local damageEvents = {}

 _G.Vector = Vec
 _G.class = function() local c = {}; c.__index = c; return c end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.DoUniqueString = function(p) uniq = uniq + 1; return tostring(p) .. "_" .. uniq end
 _G.LinkLuaModifier = function() end
 _G.GetGroundPosition = function(v) return Vec(v.x, v.y, v.z or 128) end
 _G.GetGroundHeight = function() return 128 end
 _G.FindClearSpaceForUnit = function(u, p) if u then u._pos = Vec(p.x, p.y, p.z) end end
 _G.GridNav = { IsTraversable = function() return true end, IsBlocked = function() return false end }
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 1
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_BASIC = 2
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 4
 _G.FIND_CLOSEST = 1
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.MODIFIER_PROPERTY_STATS_STRENGTH_BONUS = 101
 _G.MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET = 102
 _G.MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE = 103
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 104
 _G.MODIFIER_STATE_OUT_OF_GAME = 201
 _G.MODIFIER_STATE_INVULNERABLE = 202
 _G.MODIFIER_STATE_STUNNED = 203
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 204
 _G.MODIFIER_STATE_NO_HEALTH_BAR = 205

 local gameMode = {
  SetContextThink = function(_, name, fn, delay)
   thinks[name] = { fn = fn, due = now + (delay or 0) }
  end,
 }
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  GetGameModeEntity = function() return gameMode end,
 }
 _G.ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   local id = nextId
   nextId = nextId + 1
   local rec = { id = id, path = path, attach = attach, owner = owner, alive = true, released = false, destroyed = false, cps = {} }
   particles[id] = rec
   particleLog[#particleLog + 1] = rec
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   if particles[id] then particles[id].cps[cp] = val end
  end,
  DestroyParticle = function(_, id)
   local rec = particles[id]
   if not rec or not rec.alive then
    doubleDestroyed[#doubleDestroyed + 1] = id
    return
   end
   rec.destroyed = true
   rec.alive = false
  end,
  ReleaseParticleIndex = function(_, id)
   local rec = particles[id]
   if rec then
    rec.released = true
    rec.alive = false
   end
  end,
 }
 _G.FindUnitsInRadius = function(_, pos, _, radius)
  local out = {}
  for _, u in ipairs(unitList) do
   if u:IsAlive() and (u:GetAbsOrigin() - pos):Length2D() <= radius then
    out[#out + 1] = u
   end
  end
  return out
 end
 _G.ApplyDamage = function(tbl)
  damageEvents[#damageEvents + 1] = tbl
  return tbl.damage or 0
 end

 package.loaded["winter.trace"] = {
  event = function() end, particleCreate = function() end, particlePop = function() end,
  particleDestroy = function() end, entityCreate = function() end, entityRemove = function() end,
 }
 local X = require("winter.pack_common")
 X.fx.rot = "particles/units/heroes/hero_pudge/pudge_rot.vpcf"
 X.fx.hookhit = "particles/units/heroes/hero_pudge/pudge_meathook_impact.vpcf"
 local C = require("winter.second_cfg").pudge
 local P = require("winter.second_pudge")
 require("winter.combat")

 local function stepTime(dt)
  now = now + dt
  local guard = 0
  local ran = true
  while ran and guard < 40 do
   ran = false
   guard = guard + 1
   for name, th in pairs(thinks) do
    if now >= th.due then
     thinks[name] = nil
     local ok, nextDelay = pcall(th.fn)
     assert(ok, "think error: " .. tostring(nextDelay))
     if type(nextDelay) == "number" then
      thinks[name] = { fn = th.fn, due = now + nextDelay }
     end
     ran = true
    end
   end
  end
 end

 local function countAliveFx()
  local n = 0
  for _, p in pairs(particles) do
   if p.alive then n = n + 1 end
  end
  return n
 end

 local rotAb = {
  _lvl = 2, _toggle = false, _cd = 0,
  GetLevel = function(s) return s._lvl end,
  GetToggleState = function(s) return s._toggle end,
  ToggleAbility = function(s) s._toggle = not s._toggle end,
  StartCooldown = function(s, cd) s._cd = cd end,
  GetSpecialValueFor = function(_, k)
   if k == "rot_radius" then return 250 end
   if k == "rot_damage" then return 60 end
   return 0
  end,
 }
 local pudge = {
  _pos = Vec(0, 0, 128), _fwd = Vec(1, 0, 0), _alive = true, _mods = {}, _team = 2, _rooted = false,
  IsNull = function() return false end,
  IsAlive = function(s) return s._alive end,
  GetAbsOrigin = function(s) return s._pos end,
  SetAbsOrigin = function(s, p) s._pos = Vec(p.x, p.y, p.z) end,
  GetForwardVector = function(s) return s._fwd end,
  GetTeamNumber = function(s) return s._team end,
  GetBaseStrength = function() return 25 end,
  GetStrength = function() return 25 end,
  IsChanneling = function() return false end,
  IsRooted = function(s) return s._rooted end,
  IsCurrentlyHorizontalMotionControlled = function() return false end,
  IsCurrentlyVerticalMotionControlled = function() return false end,
  FindAbilityByName = function(_, n) return n == "pudge_rot" and rotAb or nil end,
  HasModifier = function(s, n) return s._mods[n] ~= nil end,
  FindModifierByName = function(s, n) return s._mods[n] end,
  RemoveModifierByName = function(s, n) s._mods[n] = nil end,
  AddNewModifier = function(s, _, _, n)
   local mObj = { _stacks = 0, Destroy = function() s._mods[n] = nil end, IsNull = function() return false end }
   s._mods[n] = mObj
   return mObj
  end,
  EmitSound = function(_, name) sounds[#sounds + 1] = { action = "emit", name = name } end,
  StopSound = function(_, name) sounds[#sounds + 1] = { action = "stop", name = name } end,
 }
 unitList[#unitList + 1] = pudge

 local m = { h = pudge, on = { 0, 1, 0, 0 }, gas = {} }

 -- Start passive Rot and run several ticks: ZERO Hero_Pudge.Rot emits!
 for _ = 1, 4 do
  P.tick(m)
  stepTime(C.tick + 0.01)
 end
 assert(m.rotFx ~= nil and particles[m.rotFx].alive, "passive Rot visual FX must stay alive")
 assert(pudge:HasModifier("modifier_wc_rot_self"), "passive Rot self debuff must be applied")
 for _, ev in ipairs(sounds) do
  assert(not (ev.action == "emit" and ev.name == "Hero_Pudge.Rot"),
   "passive Rot must emit ZERO Hero_Pudge.Rot sounds")
 end

 -- Trigger active gas-push toggle (also test while rooted: no arc motion, still spawns cloud)
 pudge._rooted = true
 rotAb._toggle = true
 local soundMark = #sounds
 local fxMark = #particleLog
 P.tick(m)

 assert(rotAb:GetToggleState() == false, "Rot toggle must be immediately forced back off")
 local sawStopRot, sawPushOneShot = false, false
 for i = soundMark + 1, #sounds do
  local ev = sounds[i]
  assert(not (ev.action == "emit" and ev.name == "Hero_Pudge.Rot"),
   "Rot toggle must NEVER emit Hero_Pudge.Rot")
  if ev.action == "stop" and ev.name == "Hero_Pudge.Rot" then sawStopRot = true end
  if ev.action == "emit" and ev.name == P.ASSETS.gasPushSound then sawPushOneShot = true end
 end
 assert(sawStopRot, "Rot toggle must defensively StopSound('Hero_Pudge.Rot')")
 assert(sawPushOneShot, "Active gas push must emit discrete one-shot sound")

 assert(#m.gas == 1, "Active gas push must spawn 1 gas cloud")
 local cloud = m.gas[1]
 assert(cloud.fx ~= nil and cloud.gasFx ~= nil, "Gas cloud must hold both fx and gasFx handles")
 local sawRotLayer, sawWhoopeeCloud, sawWhoopeeBurst = false, false, false
 for i = fxMark + 1, #particleLog do
  local rec = particleLog[i]
  if rec.path == "particles/units/heroes/hero_pudge/pudge_rot.vpcf" then sawRotLayer = true end
  if rec.path == "particles/units/heroes/hero_ringmaster/ringmaster_innate_whoopee_cushion_cloud.vpcf" then
   sawWhoopeeCloud = true
   assert(rec.alive, "Whoopee cushion cloud must stay alive during cloud duration")
  end
  if rec.path == "particles/units/heroes/hero_ringmaster/ringmaster_innate_whoopee_cushion_burst.vpcf" then
   sawWhoopeeBurst = true
   assert(rec.released and not rec.alive, "Whoopee cushion burst must be released immediately")
  end
 end
 assert(sawRotLayer and sawWhoopeeCloud and sawWhoopeeBurst,
  "Active gas push must layer pudge_rot + ringmaster cloud + released ringmaster burst")

 -- Advance past cloud expiry: both cloud.fx and cloud.gasFx must be cut with 0 double-destroys
 stepTime(C.cloud + 0.1)
 assert(cloud.fx == nil and cloud.gasFx == nil, "Expiry timer must cut and nil both cloud.fx and cloud.gasFx")
 assert(C.cloud == 6.0, "KB §17.3.3: C.cloud must be 6.0s")
 assert(#doubleDestroyed == 0, "Zero double-destroys on cloud expiry")

 -- Spawn a second cloud and tear down via P.cleanup
 m.rotPushReadyAt = 0
 rotAb._toggle = true
 P.tick(m)
 assert(#m.gas == 1 and m.gas[1].fx ~= nil and m.gas[1].gasFx ~= nil)
 P.cleanup(m, "switch")
 assert(countAliveFx() == 0, "P.cleanup must destroy ALL FX handles (rotFx + cloud.fx + cloud.gasFx), left=" .. countAliveFx())
 assert(#doubleDestroyed == 0, "P.cleanup must cause zero double-destroys")
 for _, ev in ipairs(sounds) do
  assert(not (ev.action == "emit" and ev.name == "Hero_Pudge.Rot"),
   "Entire Pudge run must emit ZERO Hero_Pudge.Rot sounds")
 end
end

local function testPudgeJuniorBoredomAI()
 local Vec = makeVecMT()
 _G.Vector = Vec
 local blocked = false
 _G.GridNav = {
  IsTraversable = function() return not blocked end,
  IsBlocked = function() return blocked end,
 }
 _G.GetGroundPosition = function(v) return Vec(v.x, v.y, v.z or 128) end

 local UtilityAI = require("winter.ai.utility_ai")
 local PJ = require("winter.ai.pudge_junior_ai")

 -- UtilityAI default interruptThreshold stays 0.30 (safe for check_ai_systems)
 local baseAI = UtilityAI.new({ id = "base" })
 local baseAct = baseAI:registerAction({ id = "noop", evaluate = function() return 0 end })
 assert(baseAct.interruptThreshold == 0.30, "UtilityAI default interruptThreshold must stay 0.30")

 local clock = 10.0
 local ai = PJ.createAI({ timeFn = function() return clock end })
 for _, bid in ipairs({ "bored_reposition", "bored_lap_father", "bored_lap_ally", "bored_return_idle" }) do
  assert(ai.actions[bid] ~= nil, "Missing bored action: " .. bid)
  assert(ai.actions[bid].interruptThreshold == 0.08, bid .. " interruptThreshold must be 0.08")
 end
 assert(ai.actions["peaceful_explore"] == nil, "Old peaceful_explore action must be replaced")

 local function makeActor(name, pos, isHero)
  local a = {
   name = name, pos = pos, fwd = Vec(1, 0, 0), alive = true, moves = {}, faces = 0,
   IsAlive = function(s) return s.alive end,
   GetAbsOrigin = function(s) return s.pos end,
   GetForwardVector = function(s) return s.fwd end,
   MoveToPosition = function(s, p) s.moves[#s.moves + 1] = { t = clock, pos = p } end,
   FaceTowards = function(s) s.faces = s.faces + 1 end,
   IsRealHero = function() return isHero ~= false end,
   FindAbilityByName = function() return nil end,
  }
  return a
 end

 local father = makeActor("father", Vec(0, 0, 128), true)
 local ally = makeActor("ally", Vec(520, 0, 128), true)
 local son = makeActor("son", Vec(200, 180, 128), true)
 local enemy = makeActor("enemy", Vec(650, 0, 128), false)

 local ctx = {
  now = clock, son = son, father = father, fatherFwd = Vec(1, 0, 0),
  enemies = {}, allies = { father, ally }, hazards = {}, hpPct = 100,
 }

 -- 1. Boredom starts at 0 and accumulates +10/s out of combat
 assert(ai:step(ctx) == nil, "Junior starts calm at boredom=0")
 assert(ai.memory.boredom == 0)
 clock = clock + 2.0; ctx.now = clock
 assert(ai:step(ctx) == nil, "Junior remains calm at boredom=20")
 assert(math.abs(ai.memory.boredom - 20) < 1e-4, "Boredom must accumulate +10/s, got " .. tostring(ai.memory.boredom))

 -- 2. Blocked angles advance exploreIdx without deadlocking
 blocked = true
 local prevIdx = ai.memory.exploreIdx or 0
 clock = clock + 2.0; ctx.now = clock
 local actBlocked = ai:step(ctx)
 assert(actBlocked == nil, "All blocked nav must safely return nil without deadlocking")
 assert((ai.memory.exploreIdx or 0) > prevIdx, "exploreIdx MUST advance when candidate angles fail isNavFree")
 blocked = false

 -- 3. Verify all bored actions score strictly in [0.22, 0.38] and trigger lap_father / lap_ally / reposition
 clock = clock + 6.0; ctx.now = clock
 PJ.updateBoredom(ctx, ai, PJ.cfg)
 assert(ai.memory.boredom == 100, "Boredom must cap at 100")
 local _, allRows = ai:evaluateAll(ctx)
 local seenBored = {}
 for _, r in ipairs(allRows) do
  if r.id:match("^bored_") then
   seenBored[r.id] = r.rawScore
   assert(r.rawScore >= 0.22 and r.rawScore <= 0.38, r.id .. " score out of [0.22, 0.38]: " .. tostring(r.rawScore))
  end
 end
 assert(seenBored.bored_lap_father ~= nil and seenBored.bored_lap_ally ~= nil and seenBored.bored_reposition ~= nil,
  "All 3 active boredom behaviors must be viable near father and ally")

 -- 4. Run bored_lap_father smoothly: re-issues MoveToPosition every ~0.35s, orbits live father, decays -55 on finish
 local _, rows2 = ai:evaluateAll(ctx)
 local lapFatherPayload = nil
 for _, r in ipairs(rows2) do if r.id == "bored_lap_father" then lapFatherPayload = r.payload end end
 assert(lapFatherPayload ~= nil, "bored_lap_father payload must be produced by evaluateAll")
 ai:reset(nil)
 ai.memory.boredom = 60
 ai.memory.lastBoredomTick = clock
 assert(ai:forceAction(ctx, "bored_lap_father", lapFatherPayload, "test_lap_father"))
 local startMoves = #son.moves
 for step = 1, 16 do
  clock = clock + 0.36; ctx.now = clock
  -- Move Junior smoothly toward current waypoint so stall timeout does not fire
  local wp = ai.current and ai.current.payload and ai.current.payload.wp
  if wp then son.pos = Vec(wp.x, wp.y, 128) end
  local curAct = ai:step(ctx)
  if curAct ~= "bored_lap_father" then break end
 end
 assert(#son.moves > startMoves, "bored_lap_father must issue repeated smooth MoveToPosition orders")
 assert(ai.memory.boredom <= 5.01, "Completing bored_lap_father must decay boredom by -55 (60 -> 5), got " .. tostring(ai.memory.boredom))

 -- 5. bored_lap_ally aborts cleanly when ally dies or moves > 900u from father
 ai:reset(nil)
 ai.memory.boredom = 80
 ai.memory.lastBoredomTick = clock
 local allyWpPayload = { ally = ally, laps = 1, wpCount = 8, wpIdx = 1, wpTotal = 8, rad = 190, wp = Vec(710, 0, 128) }
 ai:forceAction(ctx, "bored_lap_ally", allyWpPayload, "test_lap_ally")
 ally.alive = false
 clock = clock + 0.25; ctx.now = clock
 assert(ai:step(ctx) == nil or ai.current == nil or ai.current.action.id ~= "bored_lap_ally",
  "bored_lap_ally must abort immediately when ally dies")

 ally.alive = true
 ally.pos = Vec(1100, 0, 128) -- > 900u from father
 ai:reset(nil)
 ai.memory.boredom = 80
 ai.memory.lastBoredomTick = clock
 ai:forceAction(ctx, "bored_lap_ally", { ally = ally, laps = 1, wpCount = 8, wpIdx = 1, wpTotal = 8, rad = 190, wp = Vec(1290, 0, 128) }, "test_lap_ally_far")
 clock = clock + 0.25; ctx.now = clock
 ai:step(ctx)
 assert(ai.current == nil or ai.current.action.id ~= "bored_lap_ally",
  "bored_lap_ally must abort when ally moves > 900u from father")

 -- 6. Stall timeout prevents freezing forever on bored_reposition
 ai:reset(nil)
 ai.memory.boredom = 70
 ai.memory.lastBoredomTick = clock
 son.pos = Vec(0, 0, 128)
 ai:forceAction(ctx, "bored_reposition", { pos = Vec(350, 0, 128), lookAt = father.pos }, "test_stall")
 for _ = 1, 12 do
  clock = clock + 0.25; ctx.now = clock
  ai:step(ctx)
  if ai.current == nil or ai.current.action.id ~= "bored_reposition" then break end
 end
 assert(ai.current == nil or ai.current.action.id ~= "bored_reposition",
  "Stall timeout must exit bored_reposition instead of freezing forever")
 assert(ai.memory.boredom <= 15.01, "Completed/timed-out bored_reposition must decay boredom by -55 (70 -> 15)")

 -- 7. Immediate combat interrupt across ALL 4 bored actions!
 for _, bid in ipairs({ "bored_reposition", "bored_lap_father", "bored_lap_ally", "bored_return_idle" }) do
  ally.pos = Vec(520, 0, 128)
  ai:reset(nil)
  ai.memory.boredom = 90
  ai.memory.lastBoredomTick = clock
  ai:forceAction(ctx, bid, { pos = Vec(350, 0, 128), ally = ally, wp = Vec(240, 0, 128), wpCount = 8, wpIdx = 1, wpTotal = 8, rad = 200 }, "test_interrupt")
  ctx.enemies = { enemy }
  clock = clock + 0.05; ctx.now = clock
  local nextAct = ai:step(ctx)
  assert(nextAct ~= bid, bid .. " must IMMEDIATELY interrupt when enemy appears, stayed on: " .. tostring(nextAct))
  assert(ai.memory.boredom == 0, bid .. " combat interrupt must snap boredom to 0")
  ctx.enemies = {}
 end
end

local function testLycanUnifiedPounceAndModifiers(vscriptsDir)
 -- First verify strict Client-VM load (zero require() calls, IsServer()==false, no top-level enum reads)
 assert(vscriptsDir ~= nil, "Failed to resolve vscriptsDir from source or arg[0]")
 for _, rel in ipairs({ "winter/modifier_wc_pounce_leap.lua", "winter/modifier_wc_lycan_feral_pounce.lua" }) do
  local full = vscriptsDir .. "/" .. rel
  local savedReq = _G.require
  local savedIsServer = _G.IsServer
  local savedIsClient = _G.IsClient
  local savedClass = _G.class
  local reqCalls = {}
  _G.require = function(m) reqCalls[#reqCalls + 1] = m; error("FORBIDDEN require on Client VM: " .. tostring(m)) end
  _G.IsServer = function() return false end
  _G.IsClient = function() return true end
  _G.class = function() local c = {}; c.__index = c; return c end
  local chunk, cerr = loadfile(full)
  assert(chunk, "loadfile failed for " .. rel .. ": " .. tostring(cerr))
  local okC, errC = pcall(chunk)
  _G.require = savedReq
  _G.IsServer = savedIsServer
  _G.IsClient = savedIsClient
  _G.class = savedClass
  assert(okC, "Client-VM load failed for " .. rel .. ": " .. tostring(errC))
  assert(#reqCalls == 0, rel .. " must make ZERO require() calls")
 end

 -- Client-VM nil self:GetAbility() safety check on modifier_wc_lycan_feral_pounce_buff
 local nilClientBuff = setmetatable({
  GetCaster = function() return nil end,
  GetAbility = function() return nil end,
 }, { __index = modifier_wc_lycan_feral_pounce_buff })
 assert(nilClientBuff:GetModifierDamageOutgoing_Percentage() == 0, "Client-VM nil ability damage must return 0 safely")
 assert(nilClientBuff:GetModifierConstantHealthRegen() == 0, "Client-VM nil ability regen must return 0 safely")

 -- Now Server-VM full integration check
 local Vec = makeVecMT()
 local now = 10.0
 local linked = {}
 local appliedDamages = {}
 _G.Vector = Vec
 _G.class = function() local c = {}; c.__index = c; return c end
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.LinkLuaModifier = function(name, file, motion) linked[name] = { file = file, motion = motion } end
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_BOTH = 3
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_BASIC = 18
 _G.DOTA_UNIT_TARGET_FLAG_NONE = 0
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
 _G.FIND_CLOSEST = 1
 _G.FIND_UNITS_EVERYWHERE = -1
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.PATTACH_WORLDORIGIN = 2
 _G.MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE = 401
 _G.MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT = 402
 _G.MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 403
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 404
 _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 405
 _G.MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 406
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 501
 _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 502
 _G.MODIFIER_STATE_ROOTED = 503
 _G.MODIFIER_STATE_DISARMED = 504
 _G.MODIFIER_STATE_COMMAND_RESTRICTED = 505
 _G.MODIFIER_STATE_SILENCED = 506
 _G.MODIFIER_STATE_MUTED = 507
 _G.MODIFIER_STATE_TAUNTED = 508
 _G.ACT_DOTA_RUN = 1
 _G.ACT_DOTA_CAST_ABILITY_4 = 2
 _G.ACT_DOTA_ATTACK = 3
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.UF_FAIL_FRIENDLY = 2
 _G.GameRules = { GetGameTime = function() return now end, IsGamePaused = function() return false end }
 _G.GridNav = { IsTraversable = function() return true end, IsBlocked = function() return false end }
 _G.GetGroundPosition = function(p) return Vec(p.x, p.y, 0) end
 _G.GetGroundHeight = function() return 0 end
 _G.FindClearSpaceForUnit = function(u, p) u._cleared = Vec(p.x, p.y, p.z); u.pos = Vec(p.x, p.y, p.z) end
 _G.ParticleManager = {
  CreateParticle = function() return 1 end, SetParticleControl = function() end,
  DestroyParticle = function() end, ReleaseParticleIndex = function() end,
 }
 _G.FindUnitsInRadius = function() return {} end
 _G.ApplyDamage = function(t)
  appliedDamages[#appliedDamages + 1] = t
  t.victim.hp = math.max(0, t.victim.hp - t.damage)
  if t.victim.hp == 0 then t.victim.alive = false end
  return t.damage
 end
 package.loaded["winter.trace"] = {
  event = function() end, particleCreate = function() end, particlePop = function() end,
  particleDestroy = function() end, entityCreate = function() end, entityRemove = function() end,
 }
 local X = require("winter.pack_common")
 X.fx.wolves = "particles/units/heroes/hero_lycan/lycan_summon_wolves_spawn.vpcf"
 local L = require("winter.second_lycan")

 -- 1. LinkLuaModifier registrations
 assert(linked.modifier_wc_pounce_leap and linked.modifier_wc_pounce_leap.file == "winter/modifier_wc_pounce_leap"
  and linked.modifier_wc_pounce_leap.motion == LUA_MODIFIER_MOTION_BOTH,
  "modifier_wc_pounce_leap must link to winter/modifier_wc_pounce_leap with LUA_MODIFIER_MOTION_BOTH")
 assert(linked.modifier_wc_lycan_feral_pounce and linked.modifier_wc_lycan_feral_pounce.file == "winter/modifier_wc_lycan_feral_pounce",
  "modifier_wc_lycan_feral_pounce must link to winter/modifier_wc_lycan_feral_pounce")
 assert(linked.modifier_wc_lycan_feral_pounce_buff and linked.modifier_wc_lycan_feral_pounce_buff.file == "winter/modifier_wc_lycan_feral_pounce",
  "modifier_wc_lycan_feral_pounce_buff must link to winter/modifier_wc_lycan_feral_pounce")
 -- Zero-require check with lycan_7 stack count on aura modifier
 local sfAura = setmetatable({ _st = 550, GetStackCount = function(s) return s._st end }, { __index = modifier_wc_lycan_feral_pounce })
 local sfLycan = { mods = { modifier_wc_lycan_feral_pounce = sfAura }, IsNull = function() return false end, FindModifierByName = function(s, n) return s.mods[n] end, PassivesDisabled = function() return false end }
 local sfAb = { IsNull = function() return false end, IsHidden = function() return false end, IsActivated = function() return true end, GetLevel = function() return 4 end, GetSpecialValueFor = function() return 40 end }
 local sfBuff = setmetatable({ GetCaster = function() return sfLycan end, GetAbility = function() return sfAb end }, { __index = modifier_wc_lycan_feral_pounce_buff })
 assert(math.abs(sfBuff:GetModifierDamageOutgoing_Percentage() - 45.5) < 1e-6, "modifier_wc_lycan_feral_pounce_buff must add lycan_7 stacks/100 (40 + 5.5)")

 -- 2. Intrinsic modifier name
 assert(wc_lycan_pounce:GetIntrinsicModifierName() == "modifier_wc_lycan_feral_pounce",
  "wc_lycan_pounce:GetIntrinsicModifierName() must return modifier_wc_lycan_feral_pounce")

 -- 3. Aura filtering, Break, and damage/regen scaling
 local pounceAb = {
  _lvl = 4, _cd = 0, _auto = true,
  _specials = { bonus_damage = 40, bonus_hp_regen = 8 },
  IsNull = function() return false end,
  GetAbilityName = function() return "wc_lycan_pounce" end,
  GetLevel = function(s) return s._lvl end,
  IsHidden = function() return false end,
  IsActivated = function() return true end,
  GetSpecialValueFor = function(s, k) return s._specials[k] or 0 end,
  GetCooldownTimeRemaining = function(s) return s._cd end,
  StartCooldown = function(s, cd) s._cd = cd end,
  EndCooldown = function(s) s._cd = 0 end,
  GetAutoCastState = function(s) return s._auto end,
  ToggleAutoCast = function(s) s._auto = not s._auto end,
 }

 local function makeUnit(opts)
  local u = {
   name = opts.name or "unit", team = opts.team or 2, pid = opts.pid ~= nil and opts.pid or 0,
   pos = opts.pos or Vec(0, 0, 0), fwd = Vec(1, 0, 0), hp = opts.hp or 1000, alive = opts.alive ~= false,
   isHero = opts.isHero == true, isCreep = opts.isCreep == true, isSummoned = opts.isSummoned == true,
   isIllusion = opts.isIllusion == true, wcGhost = opts.wcGhost == true, wcInside = opts.wcInside == true,
   invuln = opts.invuln == true, outOfGame = opts.outOfGame == true, atkImmune = opts.atkImmune == true,
   magicImmune = opts.magicImmune == true, debuffImmune = opts.debuffImmune == true,
   broken = false, winterFoe = opts.winterFoe == true, mods = {}, _hRemoved = 0, _vRemoved = 0,
  }
  function u:IsNull() return false end
  function u:IsAlive() return self.alive end
  function u:GetHealth() return self.hp end
  function u:GetUnitName() return self.name end
  function u:GetTeamNumber() return self.team end
  function u:GetPlayerOwnerID() return self.pid end
  function u:GetAbsOrigin() return self.pos end
  function u:SetAbsOrigin(p) self.pos = Vec(p.x, p.y, p.z) end
  function u:GetForwardVector() return self.fwd end
  function u:SetForwardVector(v) self.fwd = v end
  function u:IsHero() return self.isHero end
  function u:IsRealHero() return self.isHero and not self.isIllusion end
  function u:IsCreep() return self.isCreep end
  function u:IsSummoned() return self.isSummoned end
  function u:IsIllusion() return self.isIllusion end
  function u:IsInvulnerable() return self.invuln end
  function u:IsOutOfGame() return self.outOfGame end
  function u:IsAttackImmune() return self.atkImmune end
  function u:IsMagicImmune() return self.magicImmune end
  function u:IsDebuffImmune() return self.debuffImmune end
  function u:PassivesDisabled() return self.broken end
  function u:IsStunned() return false end
  function u:IsRooted() return false end
  function u:IsHexed() return false end
  function u:IsChanneling() return false end
  function u:IsCurrentlyHorizontalMotionControlled() return false end
  function u:IsCurrentlyVerticalMotionControlled() return false end
  function u:GetAverageTrueAttackDamage() return opts.atk or 100 end
  function u:Script_GetAttackRange() return 150 end
  function u:Stop() end
  function u:StartGesture() end
  function u:StartGestureWithPlaybackRate() end
  function u:FadeGesture() end
  function u:EmitSound() end
  function u:MoveToTargetToAttack() end
  function u:FindAbilityByName(n) return n == "wc_lycan_pounce" and pounceAb or nil end
  function u:HasModifier(n) return self.mods[n] ~= nil end
  function u:FindModifierByName(n) return self.mods[n] end
  function u:RemoveHorizontalMotionController() self._hRemoved = self._hRemoved + 1 end
  function u:RemoveVerticalMotionController() self._vRemoved = self._vRemoved + 1 end
  function u:RemoveModifierByName(n)
   local m = self.mods[n]
   if m then self.mods[n] = nil; m._null = true; if m.OnDestroy then m:OnDestroy() end end
  end
  function u:AddNewModifier(caster, ability, name, kv)
   local cls = _G[name]
   assert(cls ~= nil, "Missing modifier class: " .. tostring(name))
   local mod = setmetatable({ _parent = self, _caster = caster, _ability = ability, _null = false }, { __index = cls })
   function mod:IsNull() return self._null end
   function mod:GetParent() return self._parent end
   function mod:GetCaster() return self._caster end
   function mod:GetAbility() return self._ability end
   function mod:ApplyHorizontalMotionController() self._hApplied = true; return true end
   function mod:ApplyVerticalMotionController() self._vApplied = true; return true end
   function mod:Destroy()
    if self._parent.mods[name] == self then self._parent.mods[name] = nil end
    self._null = true
    if self.OnDestroy then self:OnDestroy() end
   end
   mod._parent = self
   self.mods[name] = mod
   if mod.OnCreated then mod:OnCreated(kv or {}) end
   return mod
  end
  return u
 end

 local lycan = makeUnit({ name = "npc_dota_hero_lycan", team = 2, pid = 0, isHero = true, atk = 100 })
 local wolf = makeUnit({ name = "npc_dota_lycan_wolf4", team = 2, pid = 0, isCreep = true, isSummoned = true })
 local ghostWolf = makeUnit({ name = "npc_dota_lycan_wolf4", team = 2, pid = 0, isCreep = true, isSummoned = true, wcGhost = true })
 local allyHero = makeUnit({ name = "npc_dota_hero_sven", team = 2, pid = 1, isHero = true })
 local laneCreep = makeUnit({ name = "npc_dota_creep_goodguys_melee", team = 2, pid = -1, isCreep = true })
 local enemy = makeUnit({ name = "npc_winter_wolf", team = 3, pid = -1, isCreep = true, winterFoe = true, pos = Vec(500, 0, 0), hp = 200 })

 local aura = setmetatable({
  GetCaster = function() return lycan end,
  GetAbility = function() return pounceAb end,
 }, { __index = modifier_wc_lycan_feral_pounce })
 assert(aura:IsAura() == true and aura:GetModifierAura() == "modifier_wc_lycan_feral_pounce_buff")
 assert(aura:GetAuraRadius() == 1200)
 assert(aura:GetAuraEntityReject(lycan) == false, "Aura must include Lycan")
 assert(aura:GetAuraEntityReject(wolf) == false, "Aura must include Lycan's own wolf")
 assert(aura:GetAuraEntityReject(ghostWolf) == true, "Aura must reject ghost wolf")
 assert(aura:GetAuraEntityReject(allyHero) == true, "Aura must reject other allied hero")
 assert(aura:GetAuraEntityReject(laneCreep) == true, "Aura must reject lane creep")
 assert(aura:GetAuraEntityReject(enemy) == true, "Aura must reject enemy")
 lycan.broken = true
 assert(aura:GetAuraEntityReject(lycan) == true and aura:GetAuraEntityReject(wolf) == true,
  "Break (PassivesDisabled) must suppress Feral Impulse aura")
 lycan.broken = false

 local buff = setmetatable({
  GetCaster = function() return lycan end,
  GetAbility = function() return pounceAb end,
 }, { __index = modifier_wc_lycan_feral_pounce_buff })
 assert(buff:GetModifierDamageOutgoing_Percentage() == 40, "Lv4 Feral Pounce damage must be 40%")
 assert(buff:GetModifierConstantHealthRegen() == 8, "Lv4 Feral Pounce HP regen must be 8")
 pounceAb._lvl = 2; pounceAb._specials = {}
 assert(buff:GetModifierDamageOutgoing_Percentage() == 20, "Fallback Lv2 damage must be 20%")
 assert(buff:GetModifierConstantHealthRegen() == 4, "Fallback Lv2 HP regen must be 4")
 pounceAb._lvl = 4; pounceAb._specials = { bonus_damage = 40, bonus_hp_regen = 8 }
 lycan.broken = true
 assert(buff:GetModifierDamageOutgoing_Percentage() == 0 and buff:GetModifierConstantHealthRegen() == 0,
  "Break must zero out buff damage/regen")
 lycan.broken = false

 -- 4. CastFilterResultTarget hardening
 local abInst = setmetatable({ GetCaster = function() return lycan end }, { __index = wc_lycan_pounce })
 assert(abInst:CastFilterResultTarget(enemy) == UF_SUCCESS, "Normal enemy must pass CastFilterResultTarget")
 assert(abInst:CastFilterResultTarget(lycan) == UF_FAIL_FRIENDLY)
 assert(abInst:CastFilterResultTarget(allyHero) == UF_FAIL_FRIENDLY)
 assert(abInst:CastFilterResultTarget(makeUnit({ team = 3, invuln = true })) == UF_FAIL_CUSTOM)
 assert(abInst:CastFilterResultTarget(makeUnit({ team = 3, outOfGame = true })) == UF_FAIL_CUSTOM)
 assert(abInst:CastFilterResultTarget(makeUnit({ team = 3, atkImmune = true })) == UF_FAIL_CUSTOM)
 assert(abInst:CastFilterResultTarget(makeUnit({ team = 3, wcInside = true })) == UF_FAIL_CUSTOM)
 assert(abInst:CastFilterResultTarget(makeUnit({ team = 3, magicImmune = true })) == UF_FAIL_CUSTOM)
 assert(abInst:CastFilterResultTarget(makeUnit({ team = 3, debuffImmune = true })) == UF_FAIL_CUSTOM)

 -- 5. Smooth LUA_MODIFIER_MOTION_BOTH parabolic leap, landing damage (40% of 100 = 40), rush, interrupt
 local okP, errP = L.startPounce(lycan, lycan, enemy, pounceAb, { ignoreAbilityCd = true })
 assert(okP, "L.startPounce must succeed: " .. tostring(errP))
 local leap = lycan:FindModifierByName("modifier_wc_pounce_leap")
 assert(leap ~= nil and leap._hApplied and leap._vApplied, "modifier_wc_pounce_leap must apply both H and V motion controllers")
 local midZ = 0
 for _ = 1, 10 do
  leap:UpdateHorizontalMotion(lycan, 0.04)
  leap:UpdateVerticalMotion(lycan, 0.04)
  if lycan.pos.z > midZ then midZ = lycan.pos.z end
  if leap:IsNull() then break end
 end
 assert(midZ > 100, "Parabolic pounce arc must lift Z meaningfully mid-flight, got max z=" .. tostring(midZ))
 assert(leap:IsNull(), "Leap modifier must destroy itself on arrival")
 assert(lycan._hRemoved == 1 and lycan._vRemoved == 1, "OnDestroy must remove both H and V motion controllers")
 assert(lycan._cleared ~= nil and lycan.pos.z == 0, "OnDestroy must call FindClearSpaceForUnit on ground")
 assert(#appliedDamages == 1 and appliedDamages[1].damage == 40,
  "Landing damage must read wc_lycan_pounce bonus_damage (40%), got " .. tostring(appliedDamages[1] and appliedDamages[1].damage))
 assert(lycan:HasModifier("modifier_wc_pounce_rush"), "Landing must grant modifier_wc_pounce_rush")

 -- Interrupt mid-flight: zero landing damage, controllers removed cleanly, skips FindClearSpaceForUnit
 lycan.pos = Vec(0, 0, 0)
 lycan.wcPounceCdUntil = 0
 lycan._cleared = nil
 lycan:RemoveModifierByName("modifier_wc_pounce_rush")
 local dmgBeforeInt = #appliedDamages
 local okP2 = L.startPounce(lycan, lycan, enemy, pounceAb, { ignoreAbilityCd = true })
 assert(okP2)
 local leap2 = lycan:FindModifierByName("modifier_wc_pounce_leap")
 leap2:UpdateHorizontalMotion(lycan, 0.05)
 leap2:OnHorizontalMotionInterrupted()
 assert(leap2:IsNull(), "Interrupted leap must destroy cleanly")
 assert(lycan._cleared == nil, "Interrupted leap must skip FindClearSpaceForUnit")
 assert(#appliedDamages == dmgBeforeInt, "Interrupted leap must NOT deal landing damage")
 assert(not lycan:HasModifier("modifier_wc_pounce_rush"), "Interrupted leap must NOT grant rush buff")

 -- Dead mid-leap: skips FindClearSpaceForUnit and landing damage
 lycan.pos = Vec(0, 0, 0)
 lycan.wcPounceCdUntil = 0
 lycan._cleared = nil
 assert(L.startPounce(lycan, lycan, enemy, pounceAb, { ignoreAbilityCd = true }))
 local leapDead = lycan:FindModifierByName("modifier_wc_pounce_leap")
 lycan.alive = false
 leapDead:UpdateHorizontalMotion(lycan, 0.05)
 assert(leapDead:IsNull(), "Dead mid-leap must destroy cleanly")
 assert(lycan._cleared == nil, "Dead mid-leap must skip FindClearSpaceForUnit")
 assert(#appliedDamages == dmgBeforeInt, "Dead mid-leap must NOT deal landing damage")
 lycan.alive = true

 -- Hooked mid-leap: skips FindClearSpaceForUnit on destroy
 lycan.pos = Vec(0, 0, 0)
 lycan.wcPounceCdUntil = 0
 lycan._cleared = nil
 assert(L.startPounce(lycan, lycan, enemy, pounceAb, { ignoreAbilityCd = true }))
 local leapHook = lycan:FindModifierByName("modifier_wc_pounce_leap")
 lycan.mods["modifier_pudge_meat_hook"] = { IsNull = function() return false end }
 leapHook:Destroy()
 assert(lycan._cleared == nil, "Hooked leap end must skip FindClearSpaceForUnit")
 lycan.mods["modifier_pudge_meat_hook"] = nil

 -- Hidden / inactive / level-0 wc_lycan_pounce suppresses aura completely (M2 regression)
 local savedHidden, savedAct = pounceAb.IsHidden, pounceAb.IsActivated
 pounceAb.IsHidden = function() return true end
 assert(aura:GetAuraEntityReject(lycan) == true, "Hidden wc_lycan_pounce must reject aura")
 assert(buff:GetModifierDamageOutgoing_Percentage() == 0 and buff:GetModifierConstantHealthRegen() == 0,
  "Hidden wc_lycan_pounce must return 0 damage & regen")
 pounceAb.IsHidden = savedHidden
 pounceAb.IsActivated = function() return false end
 assert(aura:GetAuraEntityReject(lycan) == true, "Deactivated wc_lycan_pounce must reject aura")
 assert(buff:GetModifierDamageOutgoing_Percentage() == 0 and buff:GetModifierConstantHealthRegen() == 0,
  "Deactivated wc_lycan_pounce must return 0 damage & regen")
 pounceAb.IsActivated = savedAct

 -- Kill resets cooldown & L.cleanup token bump suppresses landing callback
 local frailEnemy = makeUnit({ name = "npc_winter_wolf", team = 3, pid = -1, isCreep = true, winterFoe = true, pos = Vec(500, 0, 0), hp = 20 })
 lycan.pos = Vec(0, 0, 0)
 lycan.wcPounceCdUntil = 0
 pounceAb._cd = 4.0
 assert(L.startPounce(lycan, lycan, frailEnemy, pounceAb, { ignoreAbilityCd = true }))
 local leap3 = lycan:FindModifierByName("modifier_wc_pounce_leap")
 for _ = 1, 10 do
  leap3:UpdateHorizontalMotion(lycan, 0.04)
  leap3:UpdateVerticalMotion(lycan, 0.04)
  if leap3:IsNull() then break end
 end
 assert(not frailEnemy:IsAlive() and lycan.wcPounceCdUntil == 0 and pounceAb:GetCooldownTimeRemaining() == 0,
  "Kill on pounce landing must reset both unit and ability cooldowns")

 local aliveEnemy = makeUnit({ name = "npc_winter_wolf", team = 3, pid = -1, isCreep = true, winterFoe = true, pos = Vec(500, 0, 0), hp = 500 })
 lycan.pos = Vec(0, 0, 0)
 lycan.wcPounceCdUntil = 0
 local dmgBeforeCleanup = #appliedDamages
 assert(L.startPounce(lycan, lycan, aliveEnemy, pounceAb, { ignoreAbilityCd = true }))
 L.cleanup({ h = lycan })
 assert(not lycan:HasModifier("modifier_wc_pounce_leap"), "L.cleanup must destroy active leap modifier")
 assert(#appliedDamages == dmgBeforeCleanup, "L.cleanup token bump must suppress landing callback damage")

 -- M2 regression: second.lua Y.sync(m) prevents double Feral Impulse aura on both ON and OFF paths
 package.loaded["winter.second_pudge"] = { cleanup = function() end }
 package.loaded["winter.second_lich"] = { finish = function() end }
 package.loaded["winter.second_drow"] = { mode = function() end }
 package.loaded["winter.second_lycan"] = L
 package.loaded["winter.second"] = nil
 local Y = require("winter.second")
 local function makeSwapAb(name, lvl, hidden, activated)
  return {
   _name = name, _lvl = lvl, _hidden = hidden, _activated = activated, _cd = 0, _auto = false,
   IsNull = function() return false end,
   GetAbilityName = function(s) return s._name end,
   GetLevel = function(s) return s._lvl end,
   SetLevel = function(s, v) s._lvl = v end,
   IsHidden = function(s) return s._hidden end,
   SetHidden = function(s, v) s._hidden = v end,
   IsActivated = function(s) return s._activated end,
   SetActivated = function(s, v) s._activated = v end,
   GetCooldownTimeRemaining = function(s) return s._cd end,
   EndCooldown = function(s) s._cd = 0 end,
   StartCooldown = function(s, v) s._cd = v end,
   GetAutoCastState = function(s) return s._auto end,
   ToggleAutoCast = function(s) s._auto = not s._auto end,
   GetSpecialValueFor = function() return 0 end,
  }
 end
 local feralAb = makeSwapAb("lycan_feral_impulse", 3, false, true)
 local pounceSlot = makeSwapAb("wc_lycan_pounce", 0, true, false)
 local swapAbs = { lycan_feral_impulse = feralAb, wc_lycan_pounce = pounceSlot }
 local swapHero = {
  _name = "npc_dota_hero_lycan", team = 2, pid = 0, broken = false,
  IsNull = function() return false end,
  IsAlive = function() return true end,
  GetTeamNumber = function(s) return s.team end,
  GetPlayerOwnerID = function(s) return s.pid end,
  PassivesDisabled = function(s) return s.broken end,
  FindAbilityByName = function(_, n) return swapAbs[n] end,
  AddAbility = function(_, n) return swapAbs[n] end,
  SwapAbilities = function(_, k, alt, showK, showAlt)
   if swapAbs[k] then swapAbs[k]:SetHidden(not showK) end
   if swapAbs[alt] then swapAbs[alt]:SetHidden(not showAlt) end
  end,
 }
 local swapAura = setmetatable({ GetCaster = function() return swapHero end, GetAbility = function() return pounceSlot end }, { __index = modifier_wc_lycan_feral_pounce })
 local swapBuff = setmetatable({ GetCaster = function() return swapHero end, GetAbility = function() return pounceSlot end }, { __index = modifier_wc_lycan_feral_pounce_buff })
 local sm = { kind = "lycan", h = swapHero, on = { 0, 0, 0, 1 } }
 Y.sync(sm)
 assert(sm.pounceSwap == true, "Gift 4 ON must swap feral impulse -> wc_lycan_pounce")
 assert(feralAb:GetLevel() == 0 and feralAb:IsHidden() and not feralAb:IsActivated(),
  "Gift 4 ON must zero, hide, and deactivate native lycan_feral_impulse")
 assert(pounceSlot:GetLevel() == 3 and not pounceSlot:IsHidden() and pounceSlot:IsActivated(),
  "Gift 4 ON must transfer level 3 and activate wc_lycan_pounce")
 assert(swapAura:GetAuraEntityReject(swapHero) == false and swapBuff:GetModifierDamageOutgoing_Percentage() == 30,
  "Gift 4 ON must keep unified wc_lycan_pounce aura active at 30%")
 -- Level wc_lycan_pounce while Gift 4 ON and re-sync: native feral stays level 0, saved level updates to 4
 pounceSlot:SetLevel(4)
 Y.sync(sm)
 assert(feralAb:GetLevel() == 0 and sm.feralSavedLevel == 4,
  "Re-sync while Gift 4 ON must keep native feral level 0 and track leveled wc_lycan_pounce=4")
 -- Toggle Gift 4 OFF: native feral restored to level 4, wc_lycan_pounce hidden/deactivated & returns 0
 sm.on[4] = 0
 Y.sync(sm)
 assert(sm.pounceSwap == false and sm.feralSavedLevel == nil, "Gift 4 OFF must unswap and clear feralSavedLevel")
 assert(feralAb:GetLevel() == 4 and not feralAb:IsHidden() and feralAb:IsActivated(),
  "Gift 4 OFF must restore lycan_feral_impulse level 4 and activate it")
 assert(pounceSlot:IsHidden() and not pounceSlot:IsActivated(),
  "Gift 4 OFF must hide and deactivate wc_lycan_pounce")
 assert(swapAura:GetAuraEntityReject(swapHero) == true and swapBuff:GetModifierDamageOutgoing_Percentage() == 0 and swapBuff:GetModifierConstantHealthRegen() == 0,
  "Gift 4 OFF must stop wc_lycan_pounce aura completely (zero double aura)")
end

local function run()
 runInIsolatedEnv(function(vscriptsDir)
  testPudgeSilentRotAndWhoopeeCloud()
  testPudgeJuniorBoredomAI()
  testLycanUnifiedPounceAndModifiers(vscriptsDir)
 end)
 print("[WC] check_pkg5_pudge_lycan passed (Pudge silent Rot + Whoopee cloud, Junior boredom AI, Lycan unified feral pounce + motion controllers)")
 return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pkg5_pudge_lycan%.lua$") then
 run()
end

return { run = run }
