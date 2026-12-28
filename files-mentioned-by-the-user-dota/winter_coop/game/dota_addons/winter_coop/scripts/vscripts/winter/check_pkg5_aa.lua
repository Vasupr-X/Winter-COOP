-- Behavioral verification suite for Wave 5B Track 3 (Ancient Apparition Pkg5 §9):
--   (a) Non-homing Mini Ice Blast replacing auto-attacks: 130->160->190->220->250->130 cycle (strict cap 250),
--       dodge outside ground marker (0 dmg, 0 no-heal, 0 Bone Chill), hit inside, disarm, ArenaCfg clamping,
--       and periodic basic-attack loop via onTick.
--   (b) Snowmen rework: parabolic snowball arc (tusk_frostmage_snowball -> impact), AddNoDraw/RemoveNoDraw,
--       ancient_ice_vortex.vpcf + modifier_wc_aa_vortex_slow (-20% MS, IsDebuff=true),
--       hardened 6-hit destruction (GetMinHealth()==1 until hit 6, ABSOLUTE_NO_DAMAGE_*, illusion/same-team ignored,
--       real summon + hero attacks counted, 2.0s vortex linger after death, mid-flight kill cleanup).
--   (c) Boss death & encounter abort cleanup (0 leaked FX, 0 double-destroyed FX, 0 post-abort damage)
--       + strict Client-VM load check of wc_bosses_extra.lua.
-- Exposes: return { run = run } and supports direct CLI execution via Lua 5.1 / LuaJIT.

local function snapshot(t)
 local s = {}
 for k, v in pairs(t) do s[k] = v end
 return s
end

local function restore(origG, origLoaded)
 for k in pairs(_G) do if origG[k] == nil then _G[k] = nil end end
 for k, v in pairs(origG) do _G[k] = v end
 for k in pairs(package.loaded) do if origLoaded[k] == nil then package.loaded[k] = nil end end
 for k, v in pairs(origLoaded) do package.loaded[k] = v end
end

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt
 mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(a * b.x, a * b.y, a * b.z) end
   if type(b) == "number" then return makeVec(a.x * b, a.y * b, a.z * b) end
   return makeVec(a.x * b.x, a.y * b.y, a.z * b.z)
  end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Normalized = function(s)
    local l = s:Length()
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
  },
 }
 return setmetatable(v, mt)
end

local function installEnv()
 local env = {
  now = 20.0,
  uid = 0,
  entSeq = 0,
  fxSeq = 0,
  liveFx = {},
  createdFx = {},
  doubleDestroyed = {},
  damageEvents = {},
  soundsEmitted = {},
  unitThinks = {},
  modeThinks = {},
  createdUnits = {},
 }

 local function collectDue(map, out)
  for _, rec in pairs(map) do
   if rec.nextAt and env.now + 1e-6 >= rec.nextAt then out[#out + 1] = rec end
  end
 end

 function env.stepThinks()
  local guard = 0
  while guard < 120 do
   guard = guard + 1
   local due = {}
   collectDue(env.modeThinks, due)
   collectDue(env.unitThinks, due)
   if #due == 0 then break end
   for _, rec in ipairs(due) do
    local map = rec.map
    if map[rec.key] == rec and env.now + 1e-6 >= rec.nextAt then
     rec.nextAt = nil
     local ok, nextDelay = pcall(rec.fn)
     if not ok then error(nextDelay) end
     if type(nextDelay) == "number" and map[rec.key] == rec then
      rec.nextAt = env.now + math.max(0, nextDelay)
     elseif map[rec.key] == rec then
      map[rec.key] = nil
     end
    end
   end
  end
 end

 function env.advance(dt, step)
  local inc = step or 0.04
  local target = env.now + dt
  while env.now + 1e-6 < target do
   env.now = math.min(target, env.now + inc)
   env.stepThinks()
  end
 end

 function env.advanceWithMgr(mgr, dt, step)
  local inc = step or 0.04
  local target = env.now + dt
  while env.now + 1e-6 < target do
   env.now = math.min(target, env.now + inc)
   env.stepThinks()
   mgr:update(env.now)
  end
 end

 function env.liveFxCount()
  local n = 0
  for _, p in pairs(env.liveFx) do
   if not p.destroyed and not p.released then n = n + 1 end
  end
  return n
 end

 function env.fxByPath(path)
  local out = {}
  for _, p in ipairs(env.createdFx) do
   if p.path == path then out[#out + 1] = p end
  end
  return out
 end

 function env.makeUnit(name, pos, team, isHero, pid, opts)
  env.entSeq = env.entSeq + 1
  opts = opts or {}
  local u = {
   _entId = env.entSeq,
   _name = name,
   _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 0),
   _fwd = makeVec(1, 0, 0),
   _team = team or 3,
   _isHero = isHero == true,
   _isIllusion = opts.isIllusion == true,
   _pid = pid or -1,
   _alive = true,
   _null = false,
   _hp = opts.hp or 10000,
   _maxHp = opts.maxHp or opts.hp or 10000,
   _noDraw = false,
   _noDrawCalls = 0,
   _removeNoDrawCalls = 0,
   _mods = {},
   _gestures = {},
   _faceCalls = {},
  }
  function u:entindex() return self._entId end
  function u:GetUnitName() return self._name end
  function u:GetName() return self._name end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
  function u:FaceTowards(p)
   self._faceCalls[#self._faceCalls + 1] = makeVec(p.x, p.y, p.z)
   local d = makeVec(p.x - self._pos.x, p.y - self._pos.y, 0)
   if d:Length2D() > 1 then self._fwd = d:Normalized() end
  end
  function u:GetTeamNumber() return self._team end
  function u:GetPlayerOwnerID() return self._pid end
  function u:IsHero() return self._isHero end
  function u:IsRealHero() return self._isHero and not self._isIllusion end
  function u:IsIllusion() return self._isIllusion end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsStunned() return false end
  function u:IsHexed() return false end
  function u:IsSilenced() return false end
  function u:IsDisarmed()
   local dm = self._mods.modifier_wc_aa_boss_disarm
   return dm ~= nil
  end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:SetBaseMaxHealth(v) self._maxHp = v end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
  function u:AddNoDraw() self._noDraw = true; self._noDrawCalls = self._noDrawCalls + 1 end
  function u:RemoveNoDraw() self._noDraw = false; self._removeNoDrawCalls = self._removeNoDrawCalls + 1 end
  function u:ForceKill()
   -- Simulate Source 2 honoring GetMinHealth() if modifier_wc_aa_snowman_hits has not authorized kill.
   local sm = self._mods.modifier_wc_aa_snowman_hits
   if sm and sm.GetMinHealth and sm:GetMinHealth() >= 1 then
    self._hp = math.max(1, self._hp)
    return
   end
   self._alive = false
   self._hp = 0
  end
  function u:Stop() end
  function u:MoveToPosition() end
  function u:SetIdleAcquire() end
  function u:SetAcquisitionRange() end
  function u:EmitSound(s) env.soundsEmitted[#env.soundsEmitted + 1] = s end
  function u:StopSound() end
  function u:StartGesture(g) self._gestures[#self._gestures + 1] = g end
  function u:AddNewModifier(_, _, mname, kv)
   local def = _G[mname]
   local existing = self._mods[mname]
   if existing and not existing._null then
    existing.kv = kv
    existing._expiresAt = kv and kv.duration and (env.now + kv.duration) or nil
    if existing.ForceRefresh then existing:ForceRefresh() end
    return existing
   end
   local m = {
    _name = mname,
    _stacks = 0,
    _null = false,
    _expiresAt = kv and kv.duration and (env.now + kv.duration) or nil,
    kv = kv,
    GetParent = function() return self end,
    GetCaster = function() return self end,
    GetElapsedTime = function() return 0 end,
    StartIntervalThink = function() end,
    IsNull = function(s) return s._null end,
    GetStackCount = function(s) return s._stacks end,
    SetStackCount = function(s, v) s._stacks = v end,
    ForceRefresh = function() end,
    Destroy = function(s) s._null = true; self._mods[mname] = nil end,
   }
   if type(def) == "table" then
    setmetatable(m, { __index = def })
    if m.OnCreated then m:OnCreated(kv) end
   end
   self._mods[mname] = m
   return m
  end
  function u:FindModifierByName(mname) return self._mods[mname] end
  function u:HasModifier(mname) return self._mods[mname] ~= nil end
  function u:RemoveModifierByName(mname) self._mods[mname] = nil end
  function u:SetContextThink(key, fn, delay)
   local k = tostring(self._entId) .. ":" .. tostring(key)
   if fn == nil then
    env.unitThinks[k] = nil
    return
   end
   env.unitThinks[k] = { map = env.unitThinks, key = k, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
  end
  env.createdUnits[#env.createdUnits + 1] = u
  return u
 end

 _G.Vector = makeVec
 _G.RandomVector = function(len) return makeVec(len or 1, 0, 0) end
 _G.VectorToAngles = function(v) return makeVec(0, math.deg(math.atan2(v.y or 0, v.x or 0)), 0) end
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_PURE = 4
 _G.DOTA_DAMAGE_FLAG_NONE = 0
 _G.PATTACH_WORLDORIGIN = 0
 _G.ACT_DOTA_ATTACK = 1503
 _G.ACT_DOTA_CAST_ABILITY_1 = 1510
 _G.ACT_DOTA_CAST_ABILITY_4 = 1513
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.MODIFIER_STATE_ROOTED = 1
 _G.MODIFIER_STATE_DISARMED = 2
 _G.MODIFIER_STATE_MAGIC_IMMUNE = 3
 _G.MODIFIER_STATE_STUNNED = 4
 _G.MODIFIER_STATE_FROZEN = 5
 _G.MODIFIER_STATE_NO_HEALTH_BAR = 6
 _G.MODIFIER_STATE_UNSELECTABLE = 7
 _G.MODIFIER_STATE_INVULNERABLE = 8
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 9
 _G.MODIFIER_STATE_NIGHTMARED = 10
 _G.MODIFIER_STATE_COMMAND_RESTRICTED = 11
 _G.MODIFIER_STATE_ATTACK_IMMUNE = 12
 _G.MODIFIER_STATE_UNTARGETABLE = 13
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 101
 _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL = 102
 _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL = 103
 _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE = 104
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 105
 _G.MODIFIER_PROPERTY_DISABLE_HEALING = 106
 _G.MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 107
 _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 108
 _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 201
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 202
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.class = function(base) return base or {} end
 _G.LinkLuaModifier = function(name, file, motion)
  env.linked = env.linked or {}
  env.linked[name] = { file = file, motion = motion }
 end
 _G.DoUniqueString = function(prefix)
  env.uid = env.uid + 1
  return tostring(prefix) .. "_" .. tostring(env.uid)
 end
 _G.CreateUnitByName = function(name, pos, _, _, _, team)
  return env.makeUnit(name, pos, team, false, -1)
 end
 _G.UTIL_Remove = function(u)
  if u and not u._null then u._alive = false; u._null = true end
 end
 _G.EmitSoundOnLocationWithCaster = function(_, s)
  env.soundsEmitted[#env.soundsEmitted + 1] = s
 end
 _G.ApplyDamage = function(spec)
  env.damageEvents[#env.damageEvents + 1] = spec
  local v = spec and spec.victim
  if v and not v:IsNull() and v:IsAlive() then
   local sm = v._mods and v._mods.modifier_wc_aa_snowman_hits
   if sm then
    -- Respect ABSOLUTE_NO_DAMAGE_* & MIN_HEALTH on Snowman.
    local blocked = (spec.damage_type == DAMAGE_TYPE_PHYSICAL and sm.GetAbsoluteNoDamagePhysical and sm:GetAbsoluteNoDamagePhysical() == 1)
     or (spec.damage_type == DAMAGE_TYPE_MAGICAL and sm.GetAbsoluteNoDamageMagical and sm:GetAbsoluteNoDamageMagical() == 1)
     or (spec.damage_type == DAMAGE_TYPE_PURE and sm.GetAbsoluteNoDamagePure and sm:GetAbsoluteNoDamagePure() == 1)
    if blocked then return 0 end
    local minHp = sm.GetMinHealth and sm:GetMinHealth() or 0
    v:SetHealth(math.max(minHp, v:GetHealth() - (spec.damage or 0)))
    return spec.damage or 0
   end
   v:SetHealth(v:GetHealth() - (spec.damage or 0))
  end
  return spec and spec.damage or 0
 end
 _G.ParticleManager = {
  CreateParticle = function(_, path)
   env.fxSeq = env.fxSeq + 1
   local rec = { id = env.fxSeq, path = path, cps = {}, cpHistory = {}, destroyed = false, released = false }
   env.liveFx[rec.id] = rec
   env.createdFx[#env.createdFx + 1] = rec
   return rec.id
  end,
  SetParticleControl = function(_, id, cp, vec)
   local rec = env.liveFx[id]
   if rec then
    local c = makeVec(vec.x, vec.y, vec.z)
    rec.cps[cp] = c
    rec.cpHistory[#rec.cpHistory + 1] = { cp = cp, v = c, t = env.now }
   end
  end,
  DestroyParticle = function(_, id)
   local rec = env.liveFx[id]
   if not rec then return end
   if rec.destroyed then env.doubleDestroyed[#env.doubleDestroyed + 1] = id end
   rec.destroyed = true
  end,
  ReleaseParticleIndex = function(_, id)
   local rec = env.liveFx[id]
   if rec then rec.released = true end
  end,
 }
 _G.GameRules = {
  GetGameTime = function() return env.now end,
  GetGameModeEntity = function()
   return {
    SetContextThink = function(_, key, fn, delay)
     if fn == nil then env.modeThinks[key] = nil; return end
     env.modeThinks[key] = { map = env.modeThinks, key = key, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
    end,
   }
  end,
 }
 _G.print = function() end
 return env
end

local function makeManager(env, hero)
 local Manager = require("winter.encounters.manager")
 local Arena = require("winter.arena")
 local Combat = require("winter.combat")
 local Run = require("winter.run")
 Arena.center = makeVec(0, 0, 128)
 Arena.foes = {}
 Arena.pending = {}
 Arena.units = {}
 Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end
 local mgr = Manager.new()
 mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
 return mgr
end

local function hasSound(env, name)
 for _, s in ipairs(env.soundsEmitted) do if s == name then return true end end
 return false
end

local function findHazard(mgr, id)
 for _, h in ipairs(mgr.objects:getHazards()) do
  if h.id == id then return h end
 end
 return nil
end

local function runClientVmCheck()
 local origG, origLoaded = snapshot(_G), snapshot(package.loaded)
 local ok, err = pcall(function()
  _G.IsServer = function() return false end
  _G.IsClient = function() return true end
  _G.class = function(base) return base or {} end
  _G.require = function(mod) error("Client-VM forbidden require(" .. tostring(mod) .. ") in wc_bosses_extra.lua") end
  _G.MODIFIER_STATE_DISARMED = 2
  _G.MODIFIER_STATE_ROOTED = 1
  _G.MODIFIER_STATE_MAGIC_IMMUNE = 3
  _G.MODIFIER_STATE_STUNNED = 4
  _G.MODIFIER_STATE_FROZEN = 5
  _G.MODIFIER_STATE_NO_HEALTH_BAR = 6
  _G.MODIFIER_STATE_UNSELECTABLE = 7
  _G.MODIFIER_STATE_INVULNERABLE = 8
  _G.MODIFIER_STATE_NO_UNIT_COLLISION = 9
  _G.MODIFIER_STATE_NIGHTMARED = 10
  _G.MODIFIER_STATE_COMMAND_RESTRICTED = 11
  _G.MODIFIER_STATE_ATTACK_IMMUNE = 12
  _G.MODIFIER_STATE_UNTARGETABLE = 13
  _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 101
  _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL = 102
  _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL = 103
  _G.MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE = 104
  _G.MODIFIER_PROPERTY_MIN_HEALTH = 105
  _G.MODIFIER_PROPERTY_DISABLE_HEALING = 106
  _G.MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 107
  _G.MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 108
  _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 201
  _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 202
  _G.ACT_DOTA_FLAIL = 1520
  local chunk, lerr = loadfile("files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/wc_bosses_extra.lua")
  assert(chunk, "Failed to load wc_bosses_extra.lua: " .. tostring(lerr))
  chunk()
  assert(modifier_wc_aa_vortex_slow:IsDebuff() == true, "vortex slow must be debuff")
  assert(modifier_wc_aa_vortex_slow:GetTexture() == "ancient_apparition_ice_vortex", "vortex slow texture mismatch")
  assert(modifier_wc_aa_vortex_slow:GetModifierMoveSpeedBonus_Percentage() == -20, "vortex slow must be -20% MS")
  assert(modifier_wc_aa_boss_disarm:CheckState()[MODIFIER_STATE_DISARMED] == true, "boss disarm state missing")
  assert(modifier_wc_aa_snowman_hits:GetMinHealth() == 1, "snowman GetMinHealth must default to 1 on Client VM")
 end)
 restore(origG, origLoaded)
 assert(ok, err)
end

local function run()
 local origG, origLoaded = snapshot(_G), snapshot(package.loaded)
 local ok, err = pcall(function()
  -- (A) Mini Ice Blast: 130->160->190->220->250->130 cycle, strict cap 250, non-homing dodge, disarm, ArenaCfg clamp
  do
   local env = installEnv()
   require("wc_bosses_extra")
   local ArenaCfg = require("winter.arena_cfg")
   local AA = require("winter.bosses.ancient_apparition")
   local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
   local mgr = makeManager(env, hero)
   AA.init()
   assert(env.linked.modifier_wc_aa_vortex_slow, "modifier_wc_aa_vortex_slow not LinkLuaModifier'd")
   assert(env.linked.modifier_wc_aa_boss_disarm, "modifier_wc_aa_boss_disarm not LinkLuaModifier'd")

   mgr:start("boss_ancient_apparition", 1, env.now)
   local st = assert(mgr.active.aaState)
   assert(st.boss:HasModifier("modifier_wc_aa_boss_disarm"), "AA boss must be disarmed at runtime")
   assert(modifier_wc_aa_boss_disarm:CheckState()[MODIFIER_STATE_DISARMED] == true)

   -- Verify 1->2->3->4->5->1->2 radii cycle & strict cap at 250
   local expected = { 130, 160, 190, 220, 250, 130, 160 }
   local seenRadii = {}
   local origReg = mgr.objects.registerHazard
   mgr.objects.registerHazard = function(self, spec)
    if spec and spec.kind == "aa_mini_ice_blast" then seenRadii[#seenRadii + 1] = spec.radius end
    return origReg(self, spec)
   end
   for i = 1, #expected do
    local fired, step, r = AA.fireMiniIceBlast(mgr, st, hero)
    assert(fired == true, "fireMiniIceBlast failed on shot " .. i)
    assert(r == expected[i], string.format("Shot %d expected radius %d, got %d (step=%d)", i, expected[i], r, step))
   end
   mgr.objects.registerHazard = origReg
   assert(#seenRadii == #expected)
   for i = 1, #expected do
    assert(seenRadii[i] == expected[i] and seenRadii[i] <= 250, "Radius cycle/cap violated at " .. i)
   end
   assert(AA.getMiniBlastStepRadius(99) == 250, "getMiniBlastStepRadius must strictly cap at 250")

   -- Verify single tracked Mini Ice Blast projectile FX per shot (Dec 28 §3.4: Chilling Touch / ice_blast_initial fallback, NOT ice_blast_final)
   -- and marker CP1 matches step radius + CP1 velocity matches (endPos - startPos) / windup
   local markers = env.fxByPath(AA.ASSETS.blastMarkerFx)
   local projs = env.fxByPath(AA.ASSETS.chillingTouchProjFx)
   local heavyFinals = env.fxByPath("particles/units/heroes/hero_ancient_apparition/ancient_apparition_ice_blast_final.vpcf")
   assert(AA.ASSETS.blastLaunchFx == nil, "Unused stray blastLaunchFx must be removed from AA.ASSETS")
   assert(#heavyFinals == 0, "Expected 0 heavy ice_blast_final FX on basic Mini Ice Blast, got " .. #heavyFinals)
   assert(#markers == #expected and markers[1].cps[1].x == 130 and markers[5].cps[1].x == 250, "Marker FX CP1 scale mismatch")
   assert(#projs == #expected, "Expected exactly 1 tracked Mini Ice Blast projectile FX per shot, got " .. #projs)
   local startPos = st.boss:GetAbsOrigin() + makeVec(0, 0, 96)
   local endPos = makeVec(hero:GetAbsOrigin().x, hero:GetAbsOrigin().y, hero:GetAbsOrigin().z + 48)
   local wantVel = (endPos - startPos) * (1 / AA.CFG.miniBlastWindup)
   local gotVel = projs[1].cps[1]
   assert(gotVel and math.abs(gotVel.x - wantVel.x) < 0.05 and math.abs(gotVel.y - wantVel.y) < 0.05 and math.abs(gotVel.z - wantVel.z) < 0.05,
    "Projectile CP1 must equal velocity (endPos - startPos) / windup, not raw targetPos")

   -- Abort cleanup test before dodge/hit subtests
   mgr:abort("aa_pkg5_cycle_done")
   assert(env.liveFxCount() == 0, "Leaked FX after cycle abort: " .. env.liveFxCount())
   assert(#env.doubleDestroyed == 0, "Double destroyed FX after cycle abort")

   -- Non-homing DODGE test: hero stands at (100,0), shot fires (step 1, r=130), hero walks to (320,0) -> 0 dmg, 0 Bone Chill
   env.damageEvents = {}
   env.soundsEmitted = {}
   env.createdFx = {}
   mgr:start("boss_ancient_apparition", 1, env.now)
   st = assert(mgr.active.aaState)
   hero:SetAbsOrigin(makeVec(100, 0, 128))
   local okShot, _, r1 = AA.fireMiniIceBlast(mgr, st, hero)
   assert(okShot and r1 == 130)
   env.advance(0.3)
   hero:SetAbsOrigin(makeVec(320, 0, 128)) -- 220 > 130
   env.advance(AA.CFG.miniBlastWindup + 0.3)
   assert(#env.damageEvents == 0, "Hero dodged outside marker but still took damage!")
   assert(not hero:HasModifier("modifier_wc_bone_chill"), "Hero dodged outside marker but gained Bone Chill!")
   assert(not hero:HasModifier("modifier_wc_aa_no_heal"), "Hero dodged outside marker but gained no-heal!")
   assert(#env.fxByPath(AA.ASSETS.blastFx) == 1, "Impact explode FX did not pop")
   assert(hasSound(env, AA.ASSETS.soundBlast), "IceBlast.Target sound missing on arrival")
   assert(env.liveFxCount() == 0, "Leaked FX after dodged blast")

   -- HIT test + NO shatter kill: low-HP hero stays inside marker -> takes dmg, no-heal, +5 Bone Chill (not instant-executed by shatter)
   hero:SetAbsOrigin(makeVec(100, 0, 128))
   hero:SetHealth(500)
   AA.fireMiniIceBlast(mgr, st, hero, { step = 1 })
   env.advance(AA.CFG.miniBlastWindup + 0.3)
   assert(#env.damageEvents == 1 and env.damageEvents[1].damage == AA.CFG.miniBlastDamage, "Stationary hero did not take Mini Ice Blast damage")
   assert(hero:HasModifier("modifier_wc_aa_no_heal"), "Hit hero missing modifier_wc_aa_no_heal")
   local bc = hero:FindModifierByName("modifier_wc_bone_chill")
   assert(bc and bc:GetStackCount() == AA.CFG.boneChillStacksPerHit, "Hit hero missing Bone Chill stacks")
   assert(hero:IsAlive() and hero:GetHealth() == 500 - AA.CFG.miniBlastDamage, "Mini Ice Blast shattered hero unexpectedly")

   -- ArenaCfg clamp test (inner_3840 default -> ±1720, inner_5280 -> ±2440, current_6000 -> ±2780, enlarged_9000 -> ±4240)
   hero:SetAbsOrigin(makeVec(5000, -5000, 128))
   local lastHaz
   local origReg2 = mgr.objects.registerHazard
   mgr.objects.registerHazard = function(self, spec)
    if spec and spec.kind == "aa_mini_ice_blast" then lastHaz = spec end
    return origReg2(self, spec)
   end
   AA.fireMiniIceBlast(mgr, st, hero, { step = 1 })
   assert(lastHaz and lastHaz.pos.x == 1720 and lastHaz.pos.y == -1720, "Mini Ice Blast failed ArenaCfg inner_3840 clamp")
   local origProfile = ArenaCfg.ACTIVE_PROFILE
   ArenaCfg.ACTIVE_PROFILE = "inner_5280"
   AA.fireMiniIceBlast(mgr, st, hero, { step = 1 })
   assert(lastHaz and lastHaz.pos.x == 2440 and lastHaz.pos.y == -2440, "Mini Ice Blast failed ArenaCfg inner_5280 clamp")
   ArenaCfg.ACTIVE_PROFILE = "current_6000"
   AA.fireMiniIceBlast(mgr, st, hero, { step = 1 })
   assert(lastHaz and lastHaz.pos.x == 2780 and lastHaz.pos.y == -2780, "Mini Ice Blast failed ArenaCfg current_6000 clamp")
   ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
   AA.fireMiniIceBlast(mgr, st, hero, { step = 1 })
   ArenaCfg.ACTIVE_PROFILE = origProfile
   mgr.objects.registerHazard = origReg2
   assert(lastHaz and lastHaz.pos.x == 4240 and lastHaz.pos.y == -4240, "Mini Ice Blast failed ArenaCfg enlarged_9000 clamp")

   -- Basic-attack loop via onTick: fires automatically without calling castMiniIceBlasts
   hero:SetAbsOrigin(makeVec(100, 0, 128))
   local blastBefore = #env.fxByPath(AA.ASSETS.chillingTouchProjFx)
   env.advanceWithMgr(mgr, 2.0, 0.05)
   assert(#env.fxByPath(AA.ASSETS.chillingTouchProjFx) > blastBefore, "AA onTick did not fire periodic Mini Ice Blast basic attack")
   local aaBoss = mgr.bosses:getBoss("ancient_apparition")
   assert(aaBoss and aaBoss.diag and (aaBoss.diag.errors or 0) == 0, "AA Driver errors: " .. tostring(aaBoss and aaBoss.diag and aaBoss.diag.lastError))
   mgr:abort("aa_pkg5_a_done")
   assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
  end

  -- (B) Snowman rework: snowball arc, Ice Vortex slow (-20%), hardened 6-hit destruction, 2s linger, mid-flight kill
  do
   local env = installEnv()
   require("wc_bosses_extra")
   local AA = require("winter.bosses.ancient_apparition")
   local hero = env.makeUnit("npc_dota_hero_sven", makeVec(300, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
   local ally = env.makeUnit("npc_winter_aa_boss", makeVec(0, 200, 128), DOTA_TEAM_BADGUYS, false, -1)
   local illusion = env.makeUnit("npc_dota_hero_sven", makeVec(320, 0, 128), DOTA_TEAM_GOODGUYS, true, 0, { isIllusion = true })
   local summon = env.makeUnit("npc_dota_lycan_wolf1", makeVec(310, 20, 128), DOTA_TEAM_GOODGUYS, false, 0)
   local mgr = makeManager(env, hero)
   AA.init()
   mgr:start("boss_ancient_apparition", 1, env.now)
   local st = assert(mgr.active.aaState)

   env.createdFx = {}
   local smPos = makeVec(300, 0, 128)
   assert(AA.spawnSnowmanVortex(mgr, st, smPos) == true)
   local rec = assert(st.snowmen[1])
   local sm = assert(rec.unit)
   assert(sm._noDraw == true, "Snowman model must stay hidden (AddNoDraw) during snowball arc")
   assert(#env.fxByPath(AA.ASSETS.snowballFx) == 1, "Snowman spawn must launch tusk_frostmage_snowball.vpcf")
   assert(rec.forming == true and rec.vortexId == nil, "Vortex must not activate until snowball lands")

   -- Sample midpoint of parabolic arc
   env.advance(AA.CFG.snowmanFlightTime * 0.5, 0.04)
   local ballFx = env.fxByPath(AA.ASSETS.snowballFx)[1]
   assert(ballFx.cps[0].z > 160, "Snowball flight must arc upward above ground plane")

   -- Complete landing -> Snowman emerges, impact burst pops, Ice Vortex spawns, hero slowed -20%
   env.advance(AA.CFG.snowmanFlightTime * 0.6 + 0.08, 0.04)
   assert(rec.forming == false and sm._noDraw == false and sm._removeNoDrawCalls >= 1, "Snowman must reveal after snowball lands")
   assert(#env.fxByPath(AA.ASSETS.snowballImpactFx) >= 1, "Snowball impact VFX missing on landing")
   assert(#env.fxByPath(AA.ASSETS.vortexFx) == 1, "ancient_ice_vortex.vpcf missing at Snowman base")
   assert(findHazard(mgr, rec.vortexId) ~= nil, "Ice Vortex hazard missing after landing")
   local vs = hero:FindModifierByName("modifier_wc_aa_vortex_slow")
   assert(vs and vs:IsDebuff() == true and vs:GetModifierMoveSpeedBonus_Percentage() == -20, "Hero inside Ice Vortex missing -20% MS slow")

   -- Hardened 6-hit destruction tests
   local hitMod = assert(sm:FindModifierByName("modifier_wc_aa_snowman_hits"))
   assert(hitMod:GetMinHealth() == 1, "Snowman GetMinHealth must be 1 before 6th hit")
   -- Lethal spell burst & direct ForceKill blocked
   ApplyDamage({ victim = sm, attacker = hero, damage = 99999, damage_type = DAMAGE_TYPE_MAGICAL })
   ApplyDamage({ victim = sm, attacker = hero, damage = 99999, damage_type = DAMAGE_TYPE_PURE })
   ApplyDamage({ victim = sm, attacker = hero, damage = 99999, damage_type = DAMAGE_TYPE_PHYSICAL })
   sm:ForceKill(false)
   assert(sm:IsAlive() and sm:GetHealth() == 6, "Snowman must ignore lethal spells, pure damage, and unapproved executes")
   -- Same-team & illusion attacks ignored
   hitMod:OnAttackLanded({ target = sm, attacker = ally })
   hitMod:OnAttackLanded({ target = sm, attacker = illusion })
   assert(sm:IsAlive() and sm:GetHealth() == 6, "Snowman must ignore same-team and illusion attacks")
   -- Wrong target ignored
   hitMod:OnAttackLanded({ target = hero, attacker = summon })
   assert(sm:IsAlive() and sm:GetHealth() == 6)
   -- 5 real enemy hits (mix hero + summon): stays alive at HP 1..5 with GetMinHealth()==1
   for i = 1, 5 do
    local atk = (i % 2 == 0) and summon or hero
    hitMod:OnAttackLanded({ target = sm, attacker = atk })
    assert(sm:IsAlive() and sm:GetHealth() == 6 - i, "Snowman HP mismatch after hit " .. i)
    assert(hitMod:GetMinHealth() == 1, "GetMinHealth dropped prematurely on hit " .. i)
   end
   -- 6th real attack kills Snowman cleanly!
   hitMod:OnAttackLanded({ target = sm, attacker = hero })
   assert(hitMod:GetMinHealth() == 0 and not sm:IsAlive(), "Snowman must die on exactly the 6th real attack")

   -- Ice Vortex lingers ~2.0s after Snowman death, then destroys cleanly
   local origVortexFxId = rec.fx
   assert(origVortexFxId ~= nil and env.liveFx[origVortexFxId] and not env.liveFx[origVortexFxId].destroyed)
   env.advanceWithMgr(mgr, 1.0, 0.05)
   assert(rec.fx == origVortexFxId and findHazard(mgr, rec.vortexId) ~= nil, "Ice Vortex disappeared before 2.0s linger")
   env.advanceWithMgr(mgr, 1.6, 0.05)
   assert(findHazard(mgr, "aa_vortex_" .. tostring(sm:entindex())) == nil, "Ice Vortex failed to expire after 2.0s linger")
   assert(rec.fx == nil and env.liveFx[origVortexFxId].destroyed == true, "Vortex FX leaked after 2.0s linger")

   -- Mid-flight kill releases ballFx immediately with no phantom vortex
   assert(AA.spawnSnowmanVortex(mgr, st, makeVec(500, 0, 128)) == true)
   local rec2 = st.snowmen[#st.snowmen]
   local origBallFxId = rec2.ballFx
   assert(origBallFxId ~= nil and env.liveFx[origBallFxId] and not env.liveFx[origBallFxId].destroyed)
   local sm2 = rec2.unit
   local hm2 = sm2:FindModifierByName("modifier_wc_aa_snowman_hits")
   for _ = 1, 6 do hm2:OnAttackLanded({ target = sm2, attacker = hero }) end
   assert(not sm2:IsAlive() and rec2.ballFx == nil and rec2.skipLinger == true, "Mid-flight Snowman kill did not release snowball FX / skip linger")
   assert(env.liveFx[origBallFxId].destroyed == true, "Mid-flight snowball FX was not destroyed on Snowman death")
   env.advanceWithMgr(mgr, 0.6, 0.05)
   assert(rec2.fx == nil and findHazard(mgr, "aa_vortex_" .. tostring(sm2:entindex())) == nil, "Mid-flight killed Snowman spawned phantom vortex")

   mgr:abort("aa_pkg5_b_done")
   assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
  end

  -- (C) Boss death & mid-series abort clean up ALL active blasts, markers, snowmen, and vortex FX (0 leaks, 0 double-releases)
  do
   local env = installEnv()
   require("wc_bosses_extra")
   local AA = require("winter.bosses.ancient_apparition")
   local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
   local mgr = makeManager(env, hero)
   AA.init()
   mgr:start("boss_ancient_apparition", 1, env.now)
   local st = assert(mgr.active.aaState)

   assert(AA.spawnSnowmanVortex(mgr, st, makeVec(200, 0, 128)) == true) -- will land
   env.advance(AA.CFG.snowmanFlightTime + 0.1, 0.04)
   assert(AA.spawnSnowmanVortex(mgr, st, makeVec(500, 0, 128)) == true) -- stays mid-flight
   assert(AA.castMiniIceBlasts(mgr, st, 5) == true) -- active shot + 4 staggered pending
   env.advance(0.15, 0.04)
   assert(env.liveFxCount() > 0, "Expected live FX before boss death")

   -- Kill AA boss -> onTick must clean up ALL active blasts, markers, snowmen, and vortex FX immediately
   st.boss:ForceKill(false)
   env.advanceWithMgr(mgr, 0.1, 0.04)
   local dmgAfterDeath = #env.damageEvents
   env.advanceWithMgr(mgr, 4.0, 0.05)
   assert(#env.damageEvents == dmgAfterDeath, "Blasts/vortices dealt damage after AA boss died!")
   assert(env.liveFxCount() == 0, "Leaked FX after AA boss death: " .. env.liveFxCount())
   assert(#env.doubleDestroyed == 0, "Double-destroyed FX after AA boss death")
   mgr:abort("aa_pkg5_c_done")
   assert(env.liveFxCount() == 0 and #env.doubleDestroyed == 0)
  end
 end)
 restore(origG, origLoaded)
 assert(ok, err)
 runClientVmCheck()
 return true
end

if debug and debug.getinfo and not pcall(debug.getlocal, 4, 1) then
 package.path = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/?.lua;" .. package.path
 run()
 print("PASS check_pkg5_aa: all AA Mini Ice Blast, Snowman, Ice Vortex, cleanup, and Client-VM assertions passed")
end

return { run = run }
