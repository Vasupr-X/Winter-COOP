-- Behavioral verification suite for Package 6 Track 6A-3:
--   §3 Ancient Apparition: Mini Ice Blast 5-step radii {130,160,190,220,250}->130 & damages {240,280,320,360,400}->240,
--      1.6s shot interval / 1.45s windup, +5 Bone Chill with 8.0s refreshable duration (20 -> Cold Feet),
--      5.0s refreshable heal block, 0 instant shatter kill even at 5% HP, Snowman/Vortex intact.
--   §4 Enigma: 3750u wide resistible Scepter gravity pull at 150 u/s (pulls at 3600u, ignores 3900u),
--      0 damage, 0 disable, yields to displacement modifiers, visual pull field CP1 = 3750, clean teardown.
--   §5 Ghosts The Calling: r=340 -> 3000 at 100 u/s, 4 -> 18 spirits (step=190) with uniform 2*pi/n spacing,
--      -15% slow, 65 dmg + 1.5s silence on spirit hit, 3.0s empty hold (reset on re-entry), 90 u/s shrink to 0, 100% FX cleanup.
-- Exposes: return { run = run } and supports direct CLI execution via Lua 5.1 / LuaJIT.

do
 local src = (debug and debug.getinfo and debug.getinfo(1, "S").source) or ""
 local dir = src:match("^@(.+[\\/])")
 if dir then
  local vscriptsDir = dir:gsub("[\\/]$", ""):gsub("[\\/]winter$", "")
  if not package.path:find(vscriptsDir .. "/?.lua", 1, true) then
   package.path = vscriptsDir .. "/?.lua;" .. vscriptsDir .. "/?/init.lua;" .. package.path
  end
 end
end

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
 local v = { x = tonumber(x) or 0, y = tonumber(y) or 0, z = tonumber(z) or 0 }
 return setmetatable(v, {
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
 })
end

local function assertNear(actual, expected, tol, msg)
 assert(math.abs((actual or 0) - (expected or 0)) <= tol,
  string.format("%s (expected=%.5f, actual=%.5f, tol=%.5f)", tostring(msg), expected, actual or -999, tol))
end

-- =========================================================================
-- §3 Ancient Apparition Verification
-- =========================================================================
local function testAA()
 local origG, origLoaded = snapshot(_G), snapshot(package.loaded)
 local ok, err = pcall(function()
  local env = {
   now = 50.0, uid = 0, entSeq = 0, fxSeq = 0,
   liveFx = {}, createdFx = {}, doubleDestroyed = {},
   damageEvents = {}, modeThinks = {}, unitThinks = {},
   sounds = {}, links = {},
  }

  local function collectDue(map, out)
   for _, r in pairs(map) do
    if r.nextAt and env.now + 1e-6 >= r.nextAt then out[#out + 1] = r end
   end
  end
  local function stepThinks()
   local guard = 0
   while guard < 120 do
    guard = guard + 1
    local due = {}
    collectDue(env.modeThinks, due)
    collectDue(env.unitThinks, due)
    if #due == 0 then break end
    for _, r in ipairs(due) do
     if r.map[r.key] == r and r.nextAt and env.now + 1e-6 >= r.nextAt then
      r.nextAt = nil
      local nxt = r.fn()
      if type(nxt) == "number" and r.map[r.key] == r then
       r.nextAt = env.now + math.max(0, nxt)
      elseif r.map[r.key] == r then
       r.map[r.key] = nil
      end
     end
    end
   end
  end
  local function expireMods(units)
   for _, u in ipairs(units) do
    local dead = {}
    for name, m in pairs(u._mods) do
     if m and not m._null and m._expiresAt and env.now >= m._expiresAt - 1e-6 then
      dead[#dead + 1] = name
     end
    end
    for _, name in ipairs(dead) do
     local m = u._mods[name]
     if m then m:Destroy() end
    end
   end
  end
  local allUnits = {}
  local function advance(dt, mgr, step)
   local inc = step or 0.04
   local target = env.now + dt
   while env.now + 1e-6 < target do
    env.now = math.min(target, env.now + inc)
    expireMods(allUnits)
    stepThinks()
    if mgr then mgr:update(env.now) end
   end
  end
  local function liveFxCount()
   local n = 0
   for _, p in pairs(env.liveFx) do
    if not p.destroyed and not p.released then n = n + 1 end
   end
   return n
  end

  local function makeUnit(name, pos, team, isHero, pid, opts)
   env.entSeq = env.entSeq + 1
   opts = opts or {}
   local u = {
    _id = env.entSeq, _name = name,
    _pos = makeVec(pos.x, pos.y, pos.z), _fwd = makeVec(1, 0, 0),
    _team = team, _isHero = isHero == true, _pid = pid or -1,
    _alive = true, _null = false,
    _hp = opts.hp or 10000, _maxHp = opts.maxHp or 10000,
    _mods = {}, _gestures = {}, _noDraw = false,
   }
   function u:entindex() return self._id end
   function u:GetUnitName() return self._name end
   function u:GetName() return self._name end
   function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
   function u:FaceTowards(p)
    local d = makeVec(p.x - self._pos.x, p.y - self._pos.y, 0)
    if d:Length2D() > 1 then self._fwd = d:Normalized() end
   end
   function u:GetTeamNumber() return self._team end
   function u:GetPlayerOwnerID() return self._pid end
   function u:IsHero() return self._isHero end
   function u:IsRealHero() return self._isHero end
   function u:IsIllusion() return false end
   function u:IsNull() return self._null end
   function u:IsAlive() return self._alive and not self._null end
   function u:IsStunned() return false end
   function u:IsHexed() return false end
   function u:IsSilenced() return false end
   function u:IsDisarmed() return self._mods.modifier_wc_aa_boss_disarm ~= nil end
   function u:GetHealth() return self._hp end
   function u:GetMaxHealth() return self._maxHp end
   function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
   function u:SetBaseMaxHealth(v) self._maxHp = v end
   function u:SetMaxHealth(v) self._maxHp = v end
   function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
   function u:AddNoDraw() self._noDraw = true end
   function u:RemoveNoDraw() self._noDraw = false end
   function u:ForceKill()
    local sm = self._mods.modifier_wc_aa_snowman_hits
    if sm and sm.GetMinHealth and sm:GetMinHealth() >= 1 then self._hp = math.max(1, self._hp) return end
    self._alive = false; self._hp = 0
   end
   function u:Stop() end
   function u:MoveToPosition() end
   function u:SetIdleAcquire() end
   function u:SetAcquisitionRange() end
   function u:EmitSound(s) env.sounds[#env.sounds + 1] = s end
   function u:StopSound() end
   function u:StartGesture(g) self._gestures[#self._gestures + 1] = g end
   function u:AddNewModifier(caster, _, mname, kv)
    local existing = self._mods[mname]
    local dur = kv and tonumber(kv.duration) or nil
    if existing and not existing._null then
     existing.kv = kv
     existing._duration = dur
     existing._expiresAt = dur and (env.now + dur) or nil
     if existing.OnRefresh then existing:OnRefresh(kv) end
     return existing
    end
    local def = _G[mname]
    local m = {
     _name = mname, _caster = caster, _parent = self, _stacks = 0, _null = false,
     _duration = dur, _expiresAt = dur and (env.now + dur) or nil, _refreshedCount = 0,
     kv = kv,
     GetParent = function(s) return s._parent end,
     GetCaster = function(s) return s._caster end,
     GetElapsedTime = function() return 0 end,
     StartIntervalThink = function() end,
     IsNull = function(s) return s._null end,
     GetStackCount = function(s) return s._stacks end,
     SetStackCount = function(s, v) s._stacks = v end,
     GetDuration = function(s) return s._duration or -1 end,
     GetRemainingTime = function(s) return s._expiresAt and math.max(0, s._expiresAt - env.now) or -1 end,
     SetDuration = function(s, d)
      s._duration = d
      s._expiresAt = d and d >= 0 and (env.now + d) or nil
     end,
     ForceRefresh = function(s)
      s._refreshedCount = s._refreshedCount + 1
      if s._duration and s._duration >= 0 then s._expiresAt = env.now + s._duration end
     end,
     Destroy = function(s)
      if s._null then return end
      s._null = true
      if self._mods[mname] == s then self._mods[mname] = nil end
     end,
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
   function u:RemoveModifierByName(mname)
    local m = self._mods[mname]
    if m then m:Destroy() end
   end
   function u:SetContextThink(key, fn, delay)
    local k = tostring(self._id) .. ":" .. tostring(key)
    if fn == nil then env.unitThinks[k] = nil return end
    env.unitThinks[k] = { map = env.unitThinks, key = k, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
   end
   allUnits[#allUnits + 1] = u
   return u
  end

  _G.Vector = makeVec
  _G.RandomVector = function(l) return makeVec(l or 1, 0, 0) end
  _G.VectorToAngles = function(v) return makeVec(0, math.deg(math.atan2(v.y, v.x)), 0) end
  _G.DOTA_TEAM_GOODGUYS = 2
  _G.DOTA_TEAM_BADGUYS = 3
  _G.DAMAGE_TYPE_PHYSICAL = 1
  _G.DAMAGE_TYPE_MAGICAL = 2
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
  _G.class = function(b) return b or {} end
  _G.LinkLuaModifier = function(n, f, m) env.links[n] = { f = f, m = m } end
  _G.DoUniqueString = function(p) env.uid = env.uid + 1; return tostring(p) .. "_" .. env.uid end
  _G.CreateUnitByName = function(n, p, _, _, _, t) return makeUnit(n, p, t, false, -1) end
  _G.UTIL_Remove = function(u) if u then u._alive = false; u._null = true end end
  _G.EmitSoundOnLocationWithCaster = function(_, s) env.sounds[#env.sounds + 1] = s end
  _G.ApplyDamage = function(spec)
   env.damageEvents[#env.damageEvents + 1] = { victim = spec.victim, damage = spec.damage, time = env.now }
   if spec.victim and spec.victim:IsAlive() then
    spec.victim:SetHealth(spec.victim:GetHealth() - spec.damage)
   end
   return spec.damage
  end
  _G.ParticleManager = {
   CreateParticle = function(_, path)
    env.fxSeq = env.fxSeq + 1
    local rec = { id = env.fxSeq, path = path, cps = {}, destroyed = false, released = false }
    env.liveFx[rec.id] = rec
    env.createdFx[#env.createdFx + 1] = rec
    return rec.id
   end,
   SetParticleControl = function(_, id, cp, v)
    if env.liveFx[id] then env.liveFx[id].cps[cp] = makeVec(v.x, v.y, v.z) end
   end,
   DestroyParticle = function(_, id)
    local rec = env.liveFx[id]
    if not rec then return end
    if rec.destroyed then env.doubleDestroyed[#env.doubleDestroyed + 1] = id end
    rec.destroyed = true
   end,
   ReleaseParticleIndex = function(_, id)
    if env.liveFx[id] then env.liveFx[id].released = true end
   end,
  }
  _G.GameRules = {
   GetGameTime = function() return env.now end,
   GetGameModeEntity = function()
    return {
     SetContextThink = function(_, k, fn, d)
      if fn == nil then env.modeThinks[k] = nil return end
      env.modeThinks[k] = { map = env.modeThinks, key = k, fn = fn, nextAt = env.now + math.max(0, d or 0) }
     end,
    }
   end,
  }
  _G.print = function() end

  require("wc_bosses_extra")
  local AA = require("winter.bosses.ancient_apparition")
  local Manager = require("winter.encounters.manager")
  local Arena = require("winter.arena")
  local Combat = require("winter.combat")
  local Run = require("winter.run")
  Arena.center = makeVec(0, 0, 128)
  Arena.foes = {}; Arena.pending = {}; Arena.units = {}
  Arena.clear = function() Arena.foes = {}; Arena.pending = {}; Arena.units = {} end

  -- 1. Verify approved Pkg6 §3 config constants
  assertNear(AA.CFG.miniBlastAttackInterval, 1.6, 1e-6, "AA shot interval must be 1.6s")
  assertNear(AA.CFG.miniBlastWindup, 1.45, 1e-6, "AA windup/flight warning must be 1.45s")
  assertNear(AA.CFG.boneChillDuration, 8.0, 1e-6, "AA Bone Chill duration must be 8.0s [П]")
  assertNear(AA.CFG.noHealDuration, 5.0, 1e-6, "AA heal block duration must be 5.0s")
  assert(AA.CFG.boneChillStacksPerHit == 5 and AA.CFG.boneChillThreshold == 20, "AA Bone Chill +5 / 20 threshold")

  local hero = makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), DOTA_TEAM_GOODGUYS, true, 0, { hp = 10000, maxHp = 10000 })
  local mgr = Manager.new()
  mgr:bind({ arena = Arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hero } })
  AA.init()
  mgr:start("boss_ancient_apparition", 1, env.now)
  local st = assert(mgr.active.aaState)
  assert(st.boss:IsDisarmed(), "AA must be disarmed so auto-attacks are replaced by Mini Ice Blast")

  -- 2. Verify exact 6-shot cycle: {130,160,190,220,250,130} & {240,280,320,360,400,240}
  local wantR = { 130, 160, 190, 220, 250, 130 }
  local wantD = { 240, 280, 320, 360, 400, 240 }
  for i = 1, 6 do
   hero:SetHealth(10000)
   hero:RemoveModifierByName("modifier_wc_bone_chill")
   hero:RemoveModifierByName("modifier_wc_cold_feet_boss")
   hero:RemoveModifierByName("modifier_wc_aa_no_heal")
   env.damageEvents = {}
   local tShot = env.now
   local fired, step, r, d = AA.fireMiniIceBlast(mgr, st, hero)
   assert(fired == true)
   assert(r == wantR[i], string.format("Shot %d radius mismatch: got %d want %d", i, r, wantR[i]))
   assert(d == wantD[i], string.format("Shot %d damage mismatch: got %d want %d", i, d, wantD[i]))
   assert(step == ((i - 1) % 5) + 1)
   -- Before 1.45s windup: NO impact yet
   advance(1.30, nil, 0.04)
   assert(#env.damageEvents == 0, "Mini Ice Blast hit before 1.45s warning elapsed")
   -- After 1.45s windup: exact impact damage & debuffs
   advance(0.25, nil, 0.04)
   assert(#env.damageEvents == 1, "Expected 1 impact damage event on shot " .. i)
   assertNear(env.damageEvents[1].damage, wantD[i], 1e-3, "Impact damage mismatch on shot " .. i)
   assert(env.damageEvents[1].time - tShot >= 1.44, "Impact occurred too early")
   local bc = assert(hero:FindModifierByName("modifier_wc_bone_chill"), "Missing Bone Chill on shot " .. i)
   assert(bc:GetStackCount() == 5, "Expected +5 Bone Chill stacks")
   assertNear(bc:GetDuration(), 8.0, 1e-4, "Bone Chill duration must be 8.0s")
   local nh = assert(hero:FindModifierByName("modifier_wc_aa_no_heal"), "Missing no-heal on shot " .. i)
   assertNear(nh:GetDuration(), 5.0, 1e-4, "No-heal duration must be 5.0s")
  end

  -- 3. Bone Chill 8.0s refresh + 20 stacks -> Cold Feet; No-heal 5.0s refresh on repeat hit
  hero:SetHealth(10000)
  hero:RemoveModifierByName("modifier_wc_bone_chill")
  hero:RemoveModifierByName("modifier_wc_cold_feet_boss")
  hero:RemoveModifierByName("modifier_wc_aa_no_heal")
  AA.fireMiniIceBlast(mgr, st, hero, { step = 1 })
  advance(1.55, nil, 0.04)
  local bc = assert(hero:FindModifierByName("modifier_wc_bone_chill"))
  local nh = assert(hero:FindModifierByName("modifier_wc_aa_no_heal"))
  assert(bc:GetStackCount() == 5)
  advance(3.5, nil, 0.05) -- remaining: BC ~4.5s, NH ~1.5s
  assert(hero:HasModifier("modifier_wc_bone_chill") and hero:HasModifier("modifier_wc_aa_no_heal"))
  AA.fireMiniIceBlast(mgr, st, hero, { step = 1 })
  advance(1.55, nil, 0.04) -- hits at +5.05s from first hit -> BC must refresh to 10 stacks / ~8s rem; NH refreshed to ~5s rem
  bc = assert(hero:FindModifierByName("modifier_wc_bone_chill"))
  nh = assert(hero:FindModifierByName("modifier_wc_aa_no_heal"))
  assert(bc:GetStackCount() == 10, "Repeat hit must stack Bone Chill to 10")
  assert(bc:GetRemainingTime() > 7.5, "Bone Chill must refresh to 8.0s on repeat hit, got " .. bc:GetRemainingTime())
  assert(nh:GetRemainingTime() > 4.5, "No-heal must refresh to 5.0s on repeat hit, got " .. nh:GetRemainingTime())
  -- Wait 5.2s: no-heal expires, Bone Chill still alive (~2.8s remaining)
  advance(5.2, nil, 0.05)
  assert(not hero:HasModifier("modifier_wc_aa_no_heal"), "No-heal should expire after 5.0s")
  assert(hero:HasModifier("modifier_wc_bone_chill"), "Bone Chill (8.0s) must still persist past 5.2s")
  -- 2 more hits (+5 each = 20) -> Cold Feet!
  AA.addBoneChill(st.boss, hero, 5)
  assert(hero:FindModifierByName("modifier_wc_bone_chill"):GetStackCount() == 15)
  local finalStacks, triggered = AA.addBoneChill(st.boss, hero, 5)
  assert(finalStacks == 20 and triggered == true, "20 Bone Chill stacks must trigger Cold Feet")
  assert(not hero:HasModifier("modifier_wc_bone_chill"), "Bone Chill must clear when Cold Feet triggers")
  assert(hero:HasModifier("modifier_wc_cold_feet_boss"), "Cold Feet modifier missing at 20 stacks")

  -- 4. No instant shatter kill even at 5% HP (500 / 10000)
  hero:RemoveModifierByName("modifier_wc_cold_feet_boss")
  hero:RemoveModifierByName("modifier_wc_bone_chill")
  hero:RemoveModifierByName("modifier_wc_aa_no_heal")
  hero:SetHealth(500) -- 5% HP!
  env.damageEvents = {}
  AA.fireMiniIceBlast(mgr, st, hero, { step = 1 }) -- 240 dmg
  advance(1.55, nil, 0.04)
  assert(hero:IsAlive(), "AA Mini Ice Blast must NOT shatter-kill hero at 5% HP")
  assertNear(hero:GetHealth(), 260, 1e-3, "Hero at 5% HP must take only normal 240 dmg (500 -> 260)")

  -- 5. Bone Chill expires after 8.0s if no repeat hit
  advance(8.2, nil, 0.05)
  assert(not hero:HasModifier("modifier_wc_bone_chill"), "Bone Chill must expire after 8.0s without refresh")

  -- 6. Periodic basic-attack interval check (1.6s)
  local markerBefore = 0
  for _, fx in ipairs(env.createdFx) do if fx.path == AA.ASSETS.blastMarkerFx then markerBefore = markerBefore + 1 end end
  st.nextBasicBlastAt = env.now + AA.CFG.miniBlastAttackInterval
  advance(1.4, mgr, 0.05)
  local markerMid = 0
  for _, fx in ipairs(env.createdFx) do if fx.path == AA.ASSETS.blastMarkerFx then markerMid = markerMid + 1 end end
  assert(markerMid == markerBefore, "Basic Mini Ice Blast fired too early (<1.6s)")
  advance(0.35, mgr, 0.05)
  local markerAfter = 0
  for _, fx in ipairs(env.createdFx) do if fx.path == AA.ASSETS.blastMarkerFx then markerAfter = markerAfter + 1 end end
  assert(markerAfter == markerBefore + 1, "Basic Mini Ice Blast did not fire at 1.6s interval")

  mgr:abort("pkg6_aa_done")
  assert(liveFxCount() == 0, "Leaked FX after AA test: " .. liveFxCount())
  assert(#env.doubleDestroyed == 0, "Double destroyed FX in AA test")
 end)
 restore(origG, origLoaded)
 assert(ok, err)
end

-- =========================================================================
-- §4 Enigma Verification
-- =========================================================================
local function testEnigma()
 local origG, origLoaded = snapshot(_G), snapshot(package.loaded)
 local ok, err = pcall(function()
  local env = {
   now = 10.0, uid = 0, entSeq = 0, fxSeq = 0,
   entities = {}, liveFx = {}, createdFx = {}, cpCalls = {},
   doubleDestroyed = {}, damageEvents = {}, modeThinks = {}, unitThinks = {}, links = {},
  }
  local function stepThinks()
   local guard = 0
   while guard < 120 do
    guard = guard + 1
    local due = {}
    for _, r in pairs(env.modeThinks) do if r.nextAt and env.now >= r.nextAt then due[#due + 1] = r end end
    for _, r in pairs(env.unitThinks) do if r.nextAt and env.now >= r.nextAt then due[#due + 1] = r end end
    if #due == 0 then break end
    for _, r in ipairs(due) do
     if r.map[r.key] == r and r.nextAt and env.now >= r.nextAt then
      r.nextAt = nil
      local nxt = r.fn()
      if type(nxt) == "number" and r.map[r.key] == r then r.nextAt = env.now + math.max(0, nxt)
      elseif r.map[r.key] == r then r.map[r.key] = nil end
     end
    end
   end
  end
  local function advance(dt, step)
   local inc = step or 0.05
   local target = env.now + dt
   while env.now + 1e-6 < target do
    env.now = math.min(target, env.now + inc)
    stepThinks()
   end
  end
  local function liveFxCount()
   local n = 0
   for _, p in pairs(env.liveFx) do
    if not p.destroyed and not p.released then n = n + 1 end
   end
   return n
  end
  local function makeUnit(name, pos, team, isHero, pid)
   env.entSeq = env.entSeq + 1
   local u = {
    _id = env.entSeq, _name = name, _pos = makeVec(pos.x, pos.y, pos.z), _fwd = makeVec(1, 0, 0),
    _team = team, _isHero = isHero == true, _pid = pid or -1, _alive = true, _null = false,
    _hp = 5000, _maxHp = 5000, _mods = {}, _hmc = false,
   }
   function u:entindex() return self._id end
   function u:GetUnitName() return self._name end
   function u:GetName() return self._name end
   function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function u:GetForwardVector() return makeVec(self._fwd.x, self._fwd.y, self._fwd.z) end
   function u:FaceTowards() end
   function u:GetTeamNumber() return self._team end
   function u:GetPlayerOwnerID() return self._pid end
   function u:IsHero() return self._isHero end
   function u:IsRealHero() return self._isHero end
   function u:IsNull() return self._null end
   function u:IsAlive() return self._alive and not self._null end
   function u:IsStunned() return false end
   function u:IsHexed() return false end
   function u:IsSilenced() return false end
   function u:IsDisarmed() return false end
   function u:IsChanneling() return false end
   function u:IsCurrentlyHorizontalMotionControlled() return self._hmc end
   function u:GetHealth() return self._hp end
   function u:GetMaxHealth() return self._maxHp end
   function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
   function u:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)) end
   function u:ForceKill() self._alive = false; self._hp = 0 end
   function u:SetIdleAcquire() end
   function u:SetAcquisitionRange() end
   function u:Stop() end
   function u:EmitSound() end
   function u:StopSound() end
   function u:StartGesture() end
   function u:AddNewModifier(caster, _, mname, kv)
    local m = {
     _name = mname, _caster = caster, _parent = self, _null = false, _kv = kv,
     IsNull = function(s) return s._null end,
     GetParent = function(s) return s._parent end,
     GetCaster = function(s) return s._caster end,
     Destroy = function(s) s._null = true; if self._mods[mname] == s then self._mods[mname] = nil end end,
    }
    self._mods[mname] = m
    return m
   end
   function u:FindModifierByName(mname) return self._mods[mname] end
   function u:HasModifier(mname) return self._mods[mname] ~= nil end
   function u:RemoveModifierByName(mname) if self._mods[mname] then self._mods[mname]:Destroy() end end
   function u:SetContextThink(key, fn, delay)
    local k = tostring(self._id) .. ":" .. tostring(key)
    if fn == nil then env.unitThinks[k] = nil return end
    env.unitThinks[k] = { map = env.unitThinks, key = k, fn = fn, nextAt = env.now + math.max(0, delay or 0) }
   end
   env.entities[u._id] = u
   return u
  end

  _G.Vector = makeVec
  _G.RandomVector = function(l) return makeVec(l or 1, 0, 0) end
  _G.DOTA_TEAM_GOODGUYS = 2
  _G.DOTA_TEAM_BADGUYS = 3
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.DAMAGE_TYPE_PURE = 4
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.PATTACH_WORLDORIGIN = 2
  _G.PATTACH_POINT_FOLLOW = 3
  _G.LUA_MODIFIER_MOTION_NONE = 0
  _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
  _G.ACT_DOTA_CAST_ABILITY_2 = 1511
  _G.class = function(b) return b or {} end
  _G.IsServer = function() return true end
  _G.IsClient = function() return false end
  _G.DoUniqueString = function(p) env.uid = env.uid + 1; return tostring(p) .. "_" .. env.uid end
  _G.LinkLuaModifier = function(n, p, m) env.links[n] = { p = p, m = m } end
  _G.EntIndexToHScript = function(i) return env.entities[i] end
  _G.CreateUnitByName = function(n, p, _, _, _, t) return makeUnit(n, p, t, false, -1) end
  _G.UTIL_Remove = function(u) if u then u._alive = false; u._null = true end end
  _G.GetGroundHeight = function(p) return p.z or 128 end
  _G.ApplyDamage = function(spec) env.damageEvents[#env.damageEvents + 1] = spec end
  _G.StopSoundOn = function() end
  _G.ParticleManager = {
   CreateParticle = function(_, path, attach, owner)
    env.fxSeq = env.fxSeq + 1
    local rec = { id = env.fxSeq, path = path, attach = attach, owner = owner, cps = {}, destroyed = false, released = false }
    env.liveFx[rec.id] = rec
    env.createdFx[#env.createdFx + 1] = rec
    return rec.id
   end,
   SetParticleControl = function(_, id, cp, val)
    if env.liveFx[id] then env.liveFx[id].cps[cp] = makeVec(val.x, val.y, val.z) end
    env.cpCalls[#env.cpCalls + 1] = { id = id, cp = cp, val = makeVec(val.x, val.y, val.z) }
   end,
   SetParticleControlEnt = function() end,
   DestroyParticle = function(_, id)
    local rec = env.liveFx[id]
    if not rec then return end
    if rec.destroyed then env.doubleDestroyed[#env.doubleDestroyed + 1] = id end
    rec.destroyed = true
   end,
   ReleaseParticleIndex = function(_, id)
    if env.liveFx[id] then env.liveFx[id].released = true end
   end,
  }
  _G.GameRules = {
   GetGameTime = function() return env.now end,
   GetGameModeEntity = function()
    return {
     SetContextThink = function(_, k, fn, d)
      if fn == nil then env.modeThinks[k] = nil return end
      env.modeThinks[k] = { map = env.modeThinks, key = k, fn = fn, nextAt = env.now + math.max(0, d or 0) }
     end,
    }
   end,
  }
  _G.print = function() end

  local ArenaCfg = require("winter.arena_cfg")
  ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
  local Enigma = require("winter.bosses.enigma")
  require("winter.bosses.modifier_wc_enigma_motion")
  local Manager = require("winter.encounters.manager")
  local Combat = require("winter.combat")
  local Run = require("winter.run")
  local arena = { center = makeVec(0, 0, 128), foes = {}, pending = {}, units = {}, clear = function() end }
  arena.clear = function() arena.foes = {}; arena.pending = {}; arena.units = {} end

  local heroIn = makeUnit("npc_dota_hero_sven", makeVec(3600, 0, 128), DOTA_TEAM_GOODGUYS, true, 0) -- 3600 <= 3750
  local heroOut = makeUnit("npc_dota_hero_lina", makeVec(3900, 0, 128), DOTA_TEAM_GOODGUYS, true, 1) -- 3900 > 3750
  local mgr = Manager.new({ timeFn = function() return env.now end })
  mgr:bind({ arena = arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = heroIn, [1] = heroOut } })

  assert(Enigma.CFG.scepterPullRadius == 3750, "Enigma scepterPullRadius must be 3750")
  assert(Enigma.CFG.scepterPullSpeed == 150, "Enigma scepterPullSpeed must be 150")
  assert(env.links.modifier_wc_enigma_scepter_pull.m == LUA_MODIFIER_MOTION_NONE, "scepter_pull must use LUA_MODIFIER_MOTION_NONE")
  assert(modifier_wc_enigma_scepter_pull.CheckState == nil, "scepter_pull must apply 0 disable states")
  assert(modifier_wc_enigma_scepter_pull.UpdateHorizontalMotion == nil, "scepter_pull must NOT lock horizontal motion")

  Enigma.init()
  mgr:start("boss_enigma", 2, env.now)
  local st = assert(mgr.active.enigmaState)
  st.boss:SetAbsOrigin(makeVec(0, 0, 128))
  -- Owner-approved: <5 pairs (<10 eidolons) must NOT start merge/gravity pull!
  Enigma.spawnEidolon(mgr, st, makeVec(-100, 0, 128), false)
  Enigma.spawnEidolon(mgr, st, makeVec(100, 0, 128), false)
  assert(not Enigma.tryEidolonMerge(mgr, st) and not st.merging, "Merge must NOT start with only 2 eidolons (1 pair)")
  for i = 3, 10 do
   Enigma.spawnEidolon(mgr, st, makeVec((i - 5) * 30, 0, 128), false)
  end

  local started, planned = Enigma.tryEidolonMerge(mgr, st)
  assert(started == true and planned == 5 and st.merging == true, "10 tier-0 eidolons (5 pairs) must start merge")
  assert(Enigma.CFG.mergeCadence == 1.4, "Enigma mergeCadence must be 1.4s")
  assert(heroIn:HasModifier("modifier_wc_enigma_scepter_pull"), "Hero at 3600u must be pulled (<=3750u)")
  assert(not heroOut:HasModifier("modifier_wc_enigma_scepter_pull"), "Hero at 3900u must NOT be pulled (>3750u)")

  -- Patch-7052: enigma_gravity_effect[_rings].vpcf only bind CP0/CP7 (CP1 unused); perimeter FX clamps to min(3750, courtLimit)
  local sawFieldFx, sawRingsFx, sawPerimCp = false, false, false
  local wantPerimR = math.min(3750, ArenaCfg.courtLimit())
  for _, fx in ipairs(env.createdFx) do
   if fx.path == Enigma.ASSETS.scepterFieldFx then
    sawFieldFx = true
    assert(fx.cps[1] == nil, "enigma_gravity_effect.vpcf must NOT write unused CP1")
   elseif fx.path == Enigma.ASSETS.scepterRingsFx then
    sawRingsFx = true
    assert(fx.cps[1] == nil, "enigma_gravity_effect_rings.vpcf must NOT write unused CP1")
   elseif fx.path == Enigma.ASSETS.telegraphFx and fx.cps[1] and math.abs(fx.cps[1].x - wantPerimR) < 1e-3 then
    sawPerimCp = true
   end
  end
  assert(sawFieldFx, "enigma_gravity_effect.vpcf must spawn during Scepter pull")
  assert(sawRingsFx, "enigma_gravity_effect_rings.vpcf must spawn during Scepter pull")
  assert(sawPerimCp, "Readable gravity pull perimeter FX CP1.x must match min(3750, courtLimit)")

  -- Connector FX strictly only on heroIn (1 connector)
  local connCount = 0
  for _, fx in ipairs(env.createdFx) do
   if fx.path == Enigma.ASSETS.scepterConnectorFx then connCount = connCount + 1 end
  end
  assert(connCount == 1, "Only hero at 3600u should get connector FX, got " .. connCount)

  -- Exercise real modifier_wc_enigma_scepter_pull at 3600u (150 u/s, 0 dmg, yields to displacement)
  local spKv = heroIn:FindModifierByName("modifier_wc_enigma_scepter_pull")._kv
  assertNear(spKv.radius, 3750, 1e-3, "scepter_pull kv.radius must be 3750")
  assertNear(spKv.pull_speed, 150, 1e-3, "scepter_pull kv.pull_speed must be 150")
  local spMod = setmetatable({
   _parent = heroIn, _caster = st.boss, _destroyed = false,
   GetParent = function(s) return s._parent end,
   GetCaster = function(s) return s._caster end,
   StartIntervalThink = function() end,
   Destroy = function(s) s._destroyed = true end,
  }, { __index = modifier_wc_enigma_scepter_pull })
  local savedNow = env.now
  spMod:OnCreated(spKv)
  -- Pull for 1.0s (20 ticks of 0.05s? Modifier clamps dt<=0.1, so 30Hz ticks: 33 * 0.03 = 0.99s -> ~148.5u)
  for _ = 1, 20 do
   env.now = env.now + 0.03
   spMod:OnIntervalThink()
  end
  assertNear(heroIn:GetAbsOrigin().x, 3600 - 20 * 0.03 * 150, 0.5, "Pull at 3600u must move at 150 u/s toward Enigma")
  assert(#env.damageEvents == 0, "Enigma gravity pull must deal 0 damage")

  -- Yields to external displacement / motion modifiers
  local xBeforeBlock = heroIn:GetAbsOrigin().x
  heroIn._hmc = true
  env.now = env.now + 0.03
  spMod:OnIntervalThink()
  assertNear(heroIn:GetAbsOrigin().x, xBeforeBlock, 1e-3, "Must yield to IsCurrentlyHorizontalMotionControlled")
  heroIn._hmc = false
  for _, blocker in ipairs({ "modifier_pudge_meat_hook", "modifier_wc_flight", "modifier_wc_enigma_bh_victim" }) do
   heroIn:AddNewModifier(st.boss, nil, blocker, { duration = 0.5 })
   env.now = env.now + 0.03
   spMod:OnIntervalThink()
   assertNear(heroIn:GetAbsOrigin().x, xBeforeBlock, 1e-3, "Must yield to " .. blocker)
   heroIn:RemoveModifierByName(blocker)
  end
  env.now = savedNow

  -- Continuous pull over 5 x 1.4s = 7.0s (still active at 6.9s, then 5th merge at 7.0s, finishes remaining t1 pairs at 9.8s)
  advance(6.9)
  assert(st.merging == true and st.mergePairsDone == 4, "Merge pull must stay active continuously across ~7.0s (4 merges at 6.9s, got " .. tostring(st.mergePairsDone) .. ")")
  assert(heroIn:HasModifier("modifier_wc_enigma_scepter_pull"), "Pull modifier must remain active during 7.0s continuous pull")
  advance(0.2)
  assert(st.merging == true and st.mergePairsDone == 5, "5th sequential merge must complete at ~7.0s (got " .. tostring(st.mergePairsDone) .. ")")
  advance(3.0) -- past 7 * 1.4s = 9.8s (5 t0->t1 + 2 t1->t2, zero tier-2 re-merge!)
  assert(st.merging == false and st.mergePairsDone == 7, "Merge should finish cleanly after 7 merges (no tier-2 re-merge)")
  assert(not heroIn:HasModifier("modifier_wc_enigma_scepter_pull"), "Pull modifier must clear on merge end")
  for _, fx in ipairs(env.createdFx) do
   if fx.path == Enigma.ASSETS.scepterFieldFx
    or fx.path == Enigma.ASSETS.scepterRingsFx
    or fx.path == Enigma.ASSETS.telegraphFx
    or fx.path == Enigma.ASSETS.scepterConnectorFx then
    assert(fx.destroyed and fx.released, "Gravity FX must release immediately on merge end: " .. fx.path)
   end
  end
  advance(1.1)
  local ambientAlive = st.ambientFx and #st.ambientFx or 0
  assert(liveFxCount() == ambientAlive, "All non-ambient FX (including merge burst) must release cleanly: " .. liveFxCount() .. " vs ambient " .. ambientAlive)
  assert(#env.doubleDestroyed == 0, "Double destroyed FX in Enigma test")

  -- Also verify boss death cleanup mid-merge (10 tier-0 eidolons)
  st.eidolons = {}
  for i = 1, 10 do
   Enigma.spawnEidolon(mgr, st, makeVec((i - 5) * 30, 0, 128), false)
  end
  assert(Enigma.tryEidolonMerge(mgr, st) == true and st.merging == true)
  assert(liveFxCount() > 0)
  st.boss:ForceKill(false)
  mgr:update(env.now)
  assert(st.merging == false and liveFxCount() == 0 and not heroIn:HasModifier("modifier_wc_enigma_scepter_pull"),
   "Boss death must clean pull field FX and modifier immediately")
  mgr:abort("pkg6_enigma_done")

  -- A-M2 parity check on inner_5280 (courtLimit=2440 < 3750): ringsFx, fieldFx, perimeterFx, AND pull radius ALL equal 2440!
  ArenaCfg.ACTIVE_PROFILE = "inner_5280"
  local innerLim = ArenaCfg.courtLimit()
  assert(innerLim == 2440, "Expected inner_5280 courtLimit=2440, got " .. tostring(innerLim))
  local hIn2 = makeUnit("npc_dota_hero_sven", makeVec(innerLim - 50, 0, 128), DOTA_TEAM_GOODGUYS, true, 0)
  local hOut2 = makeUnit("npc_dota_hero_lina", makeVec(innerLim + 100, 0, 128), DOTA_TEAM_GOODGUYS, true, 1)
  local mgr2 = Manager.new({ timeFn = function() return env.now end })
  mgr2:bind({ arena = arena, combat = Combat, run = Run, runState = Run.new(), team = { [0] = hIn2, [1] = hOut2 } })
  mgr2:start("boss_enigma", 2, env.now)
  local st2 = assert(mgr2.active.enigmaState)
  st2.boss:SetAbsOrigin(makeVec(0, 0, 128))
  for i = 1, 10 do Enigma.spawnEidolon(mgr2, st2, makeVec((i - 5) * 30, 0, 128), false) end
  env.createdFx = {}
  assert(Enigma.tryEidolonMerge(mgr2, st2) == true)
  assert(hIn2:HasModifier("modifier_wc_enigma_scepter_pull"), "Hero inside inner_5280 effective pullR must be pulled")
  assertNear(hIn2:FindModifierByName("modifier_wc_enigma_scepter_pull")._kv.radius, innerLim, 1e-3, "scepter_pull kv.radius must equal courtLimit on inner_5280")
  assert(not hOut2:HasModifier("modifier_wc_enigma_scepter_pull"), "Hero outside inner_5280 effective pullR (2540 > 2440) must NOT be pulled")
  local iField, iRings, iPerim, iConn = false, false, false, 0
  for _, fx in ipairs(env.createdFx) do
   if fx.path == Enigma.ASSETS.scepterFieldFx then
    iField = true
    assert(fx.cps[1] == nil, "inner_5280 enigma_gravity_effect.vpcf must NOT write unused CP1")
   elseif fx.path == Enigma.ASSETS.scepterRingsFx then
    iRings = true
    assert(fx.cps[1] == nil, "inner_5280 enigma_gravity_effect_rings.vpcf must NOT write unused CP1")
   elseif fx.path == Enigma.ASSETS.telegraphFx and fx.cps[1] and math.abs(fx.cps[1].x - innerLim) < 1e-3 then iPerim = true
   elseif fx.path == Enigma.ASSETS.scepterConnectorFx then iConn = iConn + 1 end
  end
  assert(iField and iRings and iPerim, "inner_5280 fieldFx/ringsFx must spawn and perimeterFx CP1 must equal 2440")
  assert(iConn == 1, "Only hero inside inner_5280 pullR should get connector FX, got " .. tostring(iConn))
  mgr2:abort("pkg6_enigma_inner_done")
  assert(liveFxCount() == 0 and #env.doubleDestroyed == 0)
 end)
 restore(origG, origLoaded)
 assert(ok, err)
end

-- =========================================================================
-- §5 Normal Ghosts — The Calling Verification
-- =========================================================================
local function testCalling()
 local origG, origLoaded = snapshot(_G), snapshot(package.loaded)
 local ok, err = pcall(function()
  local now = 100.0
  local nextFxId, nextEntId = 1, 1
  local createdFx, doubleDestroy, doubleRelease = {}, {}, {}
  local damageLog, soundsStopped = {}, {}
  local function countActiveFx()
   local n = 0
   for _, rec in pairs(createdFx) do
    if not rec.released or not rec.destroyed then
     if rec.path:find("muerta_calling_aoe", 1, true)
      or rec.path:find("muerta_calling_run_model", 1, true)
      or rec.path:find("muerta_calling_trail", 1, true) then
      n = n + 1
     end
    end
   end
   return n
  end

  local function makeUnit(name, pos, team, isHero)
   local id = nextEntId; nextEntId = nextEntId + 1
   local u = {
    _id = id, _name = name, _pos = makeVec(pos.x, pos.y, pos.z), _fwd = makeVec(1, 0, 0),
    _team = team, _isHero = isHero == true, _alive = true, _null = false,
    _hp = 2000, _maxHp = 2000, _mods = {}, _abilities = {},
   }
   function u:entindex() return self._id end
   function u:GetUnitName() return self._name end
   function u:GetTeamNumber() return self._team end
   function u:IsNull() return self._null end
   function u:IsAlive() return self._alive and not self._null end
   function u:IsRealHero() return self._isHero end
   function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function u:FaceTowards() end
   function u:StartGesture() end
   function u:EmitSound() end
   function u:StopSound(s) soundsStopped[#soundsStopped + 1] = { u = self, s = s } end
   function u:GetAbilityCount() return #self._abilities end
   function u:GetAbilityByIndex(i) return self._abilities[i + 1] end
   function u:AddNewModifier(caster, ability, mname, kv)
    local dur = kv and tonumber(kv.duration) or nil
    local existing = self._mods[mname]
    if existing and not existing._null then
     existing._dur = dur
     existing._expiresAt = dur and (now + dur) or nil
     return existing
    end
    local def = _G[mname]
    local m = {
     _name = mname, _caster = caster, _parent = self, _ability = ability, _null = false,
     _dur = dur, _expiresAt = dur and (now + dur) or nil,
     IsNull = function(s) return s._null end,
     GetCaster = function(s) return s._caster end,
     GetDuration = function(s) return s._dur or -1 end,
     Destroy = function(s) s._null = true; if self._mods[mname] == s then self._mods[mname] = nil end end,
    }
    if def then setmetatable(m, { __index = def }) end
    self._mods[mname] = m
    return m
   end
   function u:FindModifierByName(n) return self._mods[n] end
   function u:HasModifier(n) return self._mods[n] ~= nil end
   function u:RemoveModifierByName(n) if self._mods[n] then self._mods[n]:Destroy() end end
   return u
  end

  _G.class = function() return {} end
  _G.IsServer = function() return true end
  _G.IsClient = function() return false end
  _G.Vector = makeVec
  _G.GetGroundPosition = function(v) return makeVec(v.x, v.y, 128) end
  _G.DOTA_TEAM_GOODGUYS = 2
  _G.DOTA_TEAM_BADGUYS = 3
  _G.PATTACH_WORLDORIGIN = 0
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.DAMAGE_TYPE_PURE = 4
  _G.ACT_DOTA_CAST_ABILITY_2 = 1502
  _G.LUA_MODIFIER_MOTION_NONE = 0
  _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 1
  _G.LinkLuaModifier = function() end
  _G.EmitSoundOnLocationWithCaster = function() end
  _G.ApplyDamage = function(spec)
   damageLog[#damageLog + 1] = spec
   if spec.victim and spec.victim:IsAlive() then spec.victim._hp = math.max(0, spec.victim._hp - spec.damage) end
   return spec.damage
  end
  local forwardCalls = {}
  _G.ParticleManager = {
   CreateParticle = function(_, path)
    local id = nextFxId; nextFxId = nextFxId + 1
    createdFx[id] = { id = id, path = path, cps = {}, fwd = {}, destroyed = false, released = false }
    return id
   end,
   SetParticleControl = function(_, id, cp, val)
    if createdFx[id] then createdFx[id].cps[cp] = makeVec(val.x, val.y, val.z) end
   end,
   SetParticleControlForward = function(_, id, cp, val)
    if createdFx[id] then createdFx[id].fwd[cp] = makeVec(val.x, val.y, val.z) end
    forwardCalls[#forwardCalls + 1] = { id = id, path = createdFx[id] and createdFx[id].path, cp = cp, val = makeVec(val.x, val.y, val.z) }
   end,
   DestroyParticle = function(_, id)
    local r = createdFx[id]
    if not r then doubleDestroy[#doubleDestroy + 1] = id return end
    if r.destroyed then doubleDestroy[#doubleDestroy + 1] = id end
    r.destroyed = true
   end,
   ReleaseParticleIndex = function(_, id)
    local r = createdFx[id]
    if not r then doubleRelease[#doubleRelease + 1] = id return end
    if r.released then doubleRelease[#doubleRelease + 1] = id end
    r.released = true
   end,
  }
  _G.GameRules = { GetGameTime = function() return now end }
  _G.print = function() end

  package.loaded["winter.roster"] = { timeRate = function() return 1 end, redirect = function() return nil end }
  package.loaded["winter.wardrobe"] = { equip = function() end }
  local Mods = require("winter.encounters.normal_modifiers")
  local Combat = require("winter.combat")
  Mods.init()
  Combat.init()

  local function assertUniformSpirits(z, expectedCount, tol)
   assert(#z.spirits == expectedCount, string.format("Expected %d spirits, got %d", expectedCount, #z.spirits))
   local stepAngle = (2 * math.pi) / expectedCount
   local angles = {}
   for i = 1, expectedCount do
    local sp = z.spirits[i]
    local rel = sp.prev - z.pos
    local ang = math.atan2(rel.y, rel.x)
    if ang < 0 then ang = ang + 2 * math.pi end
    angles[#angles + 1] = ang
   end
   table.sort(angles)
   for i = 1, expectedCount do
    local nxt = (i < expectedCount) and angles[i + 1] or (angles[1] + 2 * math.pi)
    assertNear(nxt - angles[i], stepAngle, tol or 1e-3,
     string.format("Non-uniform spirit spacing at count=%d slot=%d", expectedCount, i))
   end
  end

  local dp = makeUnit("npc_winter_prophet", makeVec(0, 0, 128), DOTA_TEAM_BADGUYS, false)
  Combat.setup(dp, "prophet")
  local hero = makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), DOTA_TEAM_GOODGUYS, true)
  local team = { [0] = hero }

  -- Verify cfg constants match Pkg6 §5
  assert(Combat.cfg.radius == 340, "start radius must be 340")
  assert(Combat.cfg.maxRadius == 3000, "max radius must be 3000")
  assert(Combat.cfg.growth == 100, "growth speed must be 100 u/s")
  assert(Combat.cfg.shrink == 90, "shrink speed must be 90 u/s")
  assert(Combat.cfg.spirits == 4, "initial spirits must be 4")
  assert(Combat.cfg.maxSpirits == 18, "max spirits must be 18")
  assert(Combat.cfg.step == 190, "growth step must be 190 (340 + 14*190 = 3000)")
  assert(Combat.cfg.emptyFade == 3.0, "emptyFade must be 3.0s")
  assert(Combat.cfg.damage == 65 and Combat.cfg.silence == 1.5, "spirit hit must be 65 dmg + 1.5s silence")

  assert(Combat.forceZone(dp, hero))
  local z = assert(Combat.zones[1])
  assertNear(z.r, 340, 1e-3, "Calling must start at r=340")

  -- Tick 0: 4 spirits uniformly spaced at r=340, hero receives -15% slow
  Combat.tick(team, now)
  assertUniformSpirits(z, 4, 1e-3)
  local slow = assert(hero:FindModifierByName("modifier_wc_calling_slow"))
  assert(slow:GetModifierMoveSpeedBonus_Percentage() == -15, "Slow inside zone must be -15%")

  -- Expand smoothly at 100 u/s across n: 4 -> 5 boundary in 0.05s steps!
  -- Verify NO teleport/snap of existing spirit #2 AND new spirit #5 spawns directly on perimeter r=z.r (not z.pos!)
  for _ = 1, 37 do
   now = now + 0.05
   Combat.tick(team, now)
  end
  assert(#z.spirits == 4)
  local sp2PhaseBefore = z.spirits[2].phase
  now = now + 0.05 -- +1.90s total -> r=530 -> n jumps 4 -> 5!
  Combat.tick(team, now)
  assertNear(z.r, 530, 1e-2, "After 1.9s at 100 u/s radius must be 530")
  assert(#z.spirits == 5, "Expected 5 spirits at r=530")
  local targetPhase2 = (2 - 1) * (2 * math.pi / 5)
  local stepMoved = math.abs(z.spirits[2].phase - sp2PhaseBefore)
  assert(stepMoved <= Combat.cfg.phaseBlendSpeed * 0.05 + 1e-4, "Spirit #2 snapped instead of blending smoothly! delta=" .. tostring(stepMoved))
  assert(math.abs(z.spirits[2].phase - targetPhase2) > 0.05, "Spirit #2 must converge gradually, not teleport on single 0.05s tick")
  local sp5SpawnDist = (z.spirits[5].prev - z.pos):Length2D()
  assertNear(sp5SpawnDist, z.r, 1e-2, "New spirit #5 must spawn directly on orbit perimeter r=z.r, not at center z.pos")
  assert(createdFx[z.spirits[5].fx].fwd[0] ~= nil and createdFx[z.spirits[5].trail].fwd[0] ~= nil,
   "Both spirit run_model and trail must receive tangent SetParticleControlForward")
  -- After ~0.50s more of 0.05s ticks (spirit #4 shifts 3*pi/2 -> 6*pi/5 = 0.942 rad @ 2.5 rad/s -> ~0.38s), all 5 converge!
  for _ = 1, 10 do
   now = now + 0.05
   Combat.tick(team, now)
  end
  assertUniformSpirits(z, 5, 1e-3)

  -- Expand to inner_5280 arena-clamped max r = min(3000, 2440) = 2440 -> 15 spirits
  local ArenaCfg = require("winter.arena_cfg")
  local wantMaxR = math.min(3000, ArenaCfg.courtLimit())
  local wantMaxSpirits = math.min(18, 4 + math.floor((wantMaxR - 340) / 190))
  for _ = 1, 25 do
   now = now + 1.0
   Combat.tick(team, now)
  end
  assertNear(z.r, wantMaxR, 1e-3, "Calling must clamp cleanly to min(3000, ArenaCfg.courtLimit())=" .. tostring(wantMaxR))
  assertUniformSpirits(z, wantMaxSpirits, 1e-3)

  -- Spirit collision test: move hero directly onto spirit #1 -> exact 65 dmg + 1.5s silence!
  local sp1Pos = z.spirits[1].prev
  hero:SetAbsOrigin(makeVec(sp1Pos.x, sp1Pos.y, 128))
  now = now + 0.001
  z.hits = {}
  damageLog = {}
  Combat.tick(team, now)
  assert(#damageLog == 1 and damageLog[1].damage == 65, "Spirit collision must deal 65 damage")
  local sil = assert(hero:FindModifierByName("modifier_silence"), "Spirit collision must apply silence")
  assertNear(sil:GetDuration(), 1.5, 1e-3, "Spirit collision silence must be 1.5s")

  -- Empty timer hold (3.0s) & reset on re-entry
  hero:SetAbsOrigin(makeVec(3500, 0, 128))
  now = now + 0.1
  Combat.tick(team, now)
  assert(not hero:HasModifier("modifier_wc_calling_slow"), "Slow must clear on exit")
  now = now + 2.5 -- 2.5s < 3.0s: STILL holding at wantMaxR!
  Combat.tick(team, now)
  assertNear(z.r, wantMaxR, 1e-3, "Zone must hold at maxR during 3.0s empty timer")
  assert(not z.shrinking, "Zone must NOT shrink before 3.0s empty")

  -- Re-enter at 2.5s -> resets empty timer!
  hero:SetAbsOrigin(makeVec(100, 0, 128))
  now = now + 0.1
  Combat.tick(team, now)
  assert(z.emptySince == nil and not z.shrinking, "Re-entry must reset empty timer")

  -- Exit again: holds full fresh 3.0s, then shrinks at 90 u/s!
  hero:SetAbsOrigin(makeVec(3500, 0, 128))
  local exitAt = now + 0.1
  now = exitAt
  Combat.tick(team, now)
  now = exitAt + 2.9
  Combat.tick(team, now)
  assertNear(z.r, wantMaxR, 1e-3, "Fresh 3.0s empty timer must hold until 3.0s after re-exit")
  now = exitAt + 3.0
  Combat.tick(team, now)
  assert(z.shrinking == true and math.abs(z.r - wantMaxR) < 1e-3, "Must begin shrinking at exactly 3.0s empty")
  now = exitAt + 13.0 -- 10s of shrink at 90 u/s = 900u shrunk
  Combat.tick(team, now)
  assertNear(z.r, wantMaxR - 900, 1e-2, "Must shrink at 90 u/s after 3.0s empty")
  assertUniformSpirits(z, #z.spirits, 1e-3)

  -- Continue shrinking until zone disappears at r<=0 -> 100% particle cleanup!
  for _ = 1, 60 do
   now = now + 0.5
   Combat.tick(team, now)
   if #Combat.zones == 0 then break end
  end
  assert(#Combat.zones == 0, "Zone must disappear cleanly once shrunk to 0")
  assert(countActiveFx() == 0, "Leaked Calling FX after shrink to 0: " .. countActiveFx())
  assert(#doubleDestroy == 0 and #doubleRelease == 0, "Double destroy/release in Calling test")
  local sawStop = false
  for _, rec in ipairs(soundsStopped) do
   if rec.u == dp and rec.s == "Hero_Muerta.Revenants" then sawStop = true end
  end
  assert(sawStop, "Calling loop sound must stop when zone disappears")
 end)
 restore(origG, origLoaded)
 assert(ok, err)
end

local function run()
 testAA()
 testEnigma()
 testCalling()
 print("[WC] check_pkg6_aa_enigma_calling passed (AA §3, Enigma §4 3750u, Ghosts The Calling §5 340->3000 / 18 uniform spirits)")
 return true
end

if not pcall(debug.getlocal, 4, 1) then
 run()
end

return { run = run }
