-- Standalone L2 behavioral test suite for Jakiro (KB §2.4.5) & Razor (KB §2.4.7) deep polish.
-- Usage: luajit tools/check_jakiro_razor_polish.lua [repo_root]

local repoRoot = arg and arg[1] or "."
local vscripts = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
package.path = vscripts .. "/?.lua;" .. vscripts .. "/?/init.lua;" .. package.path

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 return setmetatable(v, {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __mul = function(a, b)
   if type(a) == "number" then return makeVec(b.x * a, b.y * a, b.z * a) end
   return makeVec(a.x * b, a.y * b, a.z * b)
  end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Normalized = function(s)
    local l = math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 })
end

local function installEnv(opts)
 opts = opts or {}
 local env = {
  now = 10.0,
  nextEnt = 1,
  nextFx = 1,
  nextTimer = 1,
  timers = {},
  createdFx = {},
  liveFx = {},
  destroyedFx = {},
  doubleDestroyed = {},
  damageEvents = {},
  sounds = {},
  stoppedSounds = {},
  groundZ = opts.groundZ or 128,
 }

 rawset(_G, "IsServer", function() return true end)
 rawset(_G, "IsClient", function() return false end)
 rawset(_G, "Vector", makeVec)
 rawset(_G, "class", function(base)
  local c = {}
  c.__index = c
  if base then setmetatable(c, { __index = base }) end
  return c
 end)
 rawset(_G, "DoUniqueString", function(prefix)
  env.nextTimer = env.nextTimer + 1
  return (prefix or "u") .. "_" .. env.nextTimer
 end)
 rawset(_G, "LinkLuaModifier", function() end)
 rawset(_G, "PrecacheResource", function() end)
 rawset(_G, "PrecacheUnitByNameSync", function() end)
 rawset(_G, "GetGroundPosition", function(pos)
  return makeVec(pos.x, pos.y, env.groundZ)
 end)

 -- Minimal enums
 local enums = {
  DOTA_TEAM_GOODGUYS = 2,
  DOTA_TEAM_BADGUYS = 3,
  DAMAGE_TYPE_PHYSICAL = 1,
  DAMAGE_TYPE_MAGICAL = 2,
  DAMAGE_TYPE_PURE = 4,
  DOTA_DAMAGE_FLAG_NONE = 0,
  PATTACH_ABSORIGIN_FOLLOW = 1,
  PATTACH_POINT_FOLLOW = 2,
  PATTACH_WORLDORIGIN = 3,
  LUA_MODIFIER_MOTION_NONE = 0,
  MODIFIER_STATE_STUNNED = 1,
  MODIFIER_STATE_FROZEN = 2,
  MODIFIER_STATE_ATTACK_IMMUNE = 3,
  MODIFIER_STATE_UNTARGETABLE = 4,
  MODIFIER_STATE_ROOTED = 5,
  MODIFIER_STATE_DISARMED = 6,
  MODIFIER_STATE_MAGIC_IMMUNE = 7,
  MODIFIER_STATE_NO_HEALTH_BAR = 8,
  MODIFIER_STATE_UNSELECTABLE = 9,
  MODIFIER_STATE_INVULNERABLE = 10,
  MODIFIER_STATE_NO_UNIT_COLLISION = 11,
  MODIFIER_STATE_NIGHTMARED = 12,
  MODIFIER_STATE_COMMAND_RESTRICTED = 13,
  MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 20,
  MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 21,
  MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 22,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL = 23,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_MAGICAL = 24,
  MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PURE = 25,
  MODIFIER_PROPERTY_MIN_HEALTH = 26,
  MODIFIER_PROPERTY_DISABLE_HEALING = 27,
  MODIFIER_PROPERTY_OVERRIDE_ANIMATION = 28,
  MODIFIER_EVENT_ON_ATTACK_LANDED = 40,
  MODIFIER_EVENT_ON_TAKEDAMAGE = 41,
  ACT_DOTA_ATTACK = 1500,
  ACT_DOTA_ATTACK2 = 1501,
  ACT_DOTA_CAST_ABILITY_1 = 1510,
  ACT_DOTA_CAST_ABILITY_2 = 1511,
  ACT_DOTA_CAST_ABILITY_3 = 1512,
  ACT_DOTA_CAST_ABILITY_4 = 1513,
  ACT_DOTA_FLAIL = 1520,
 }
 for k, v in pairs(enums) do rawset(_G, k, v) end

 rawset(_G, "GameRules", {
  GetGameTime = function() return env.now end,
 })

 rawset(_G, "ParticleManager", {
  CreateParticle = function(_, path)
   local id = env.nextFx
   env.nextFx = env.nextFx + 1
   local rec = { id = id, path = path, cps = {} }
   env.createdFx[#env.createdFx + 1] = rec
   env.liveFx[id] = rec
   return id
  end,
  SetParticleControl = function(_, id, cp, val)
   if env.liveFx[id] then env.liveFx[id].cps[cp] = val end
  end,
  SetParticleControlEnt = function(_, id, cp, ent, _, _, vec)
   if env.liveFx[id] then env.liveFx[id].cps[cp] = vec or (ent and ent:GetAbsOrigin()) end
  end,
  ReleaseParticleIndex = function(_, id)
   if env.liveFx[id] then env.liveFx[id] = nil end
  end,
  DestroyParticle = function(_, id)
   if env.destroyedFx[id] then
    env.doubleDestroyed[#env.doubleDestroyed + 1] = id
    return
   end
   env.destroyedFx[id] = true
   env.liveFx[id] = nil
  end,
 })

 rawset(_G, "StopSoundOn", function(snd, unit)
  env.stoppedSounds[#env.stoppedSounds + 1] = { snd = snd, unit = unit }
 end)

 rawset(_G, "ApplyDamage", function(spec)
  env.damageEvents[#env.damageEvents + 1] = spec
  return spec.damage or 0
 end)

 function env.makeUnit(name, pos, team, isHero, playerId)
  local id = env.nextEnt
  env.nextEnt = env.nextEnt + 1
  local u = {
   _id = id,
   _name = name,
   _pos = makeVec(pos.x, pos.y, pos.z),
   _team = team or 3,
   _isHero = isHero == true,
   _playerId = playerId,
   _alive = true,
   _null = false,
   _hp = 5000,
   _maxHp = 5000,
   _mods = {},
   _gestures = {},
   _faceCalls = {},
   _color = { 255, 255, 255 },
   _thinkCount = 0,
  }
  function u:GetEntityIndex() return self._id end
  function u:entindex() return self._id end
  function u:GetUnitName() return self._name end
  function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
  function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
  function u:GetForwardVector() return makeVec(0, -1, 0) end
  function u:GetTeamNumber() return self._team end
  function u:IsHero() return self._isHero end
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsStunned() return false end
  function u:IsHexed() return false end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp * 100) or 0 end
  function u:SetMaxHealth(v) self._maxHp = v end
  function u:SetHealth(v) self._hp = v end
  function u:ForceKill()
   self._alive = false
   self._hp = 0
  end
  function u:SetRenderColor(r, g, b) self._color = { r, g, b } end
  function u:GetRenderColor() return self._color end
  function u:StartGesture(g) self._gestures[#self._gestures + 1] = g end
  function u:FaceTowards(pt) self._faceCalls[#self._faceCalls + 1] = pt end
  function u:EmitSound(snd) env.sounds[#env.sounds + 1] = { snd = snd, unit = self, t = env.now } end
  function u:StopSound(snd) env.stoppedSounds[#env.stoppedSounds + 1] = { snd = snd, unit = self, t = env.now } end
  function u:ScriptLookupAttachment(name)
   if name == "attach_attack1" then return 1 end
   if name == "attach_attack2" then return 2 end
   return 0
  end
  function u:GetAttachmentOrigin(idx)
   if idx == 1 then return self._pos + makeVec(40, 0, 110) end
   if idx == 2 then return self._pos + makeVec(-40, 0, 110) end
   return self._pos
  end
  function u:SetContextThink(key, fn, delay)
   self._thinkCount = self._thinkCount + 1
   env.timers[key] = { fn = fn, at = env.now + (delay or 0), unit = self }
  end
  function u:AddNewModifier(caster, ability, name, kv)
   local cls = rawget(_G, name)
   local existing = self._mods[name]
   if existing then
    existing._kv = kv
    existing._dur = kv and kv.duration or existing._dur
    if existing.OnRefresh then existing:OnRefresh(kv) end
    return existing
   end
   local m = {
    _name = name,
    _parent = u,
    _caster = caster,
    _stacks = 0,
    _kv = kv,
    _dur = kv and kv.duration or nil,
    _null = false,
   }
   function m:GetParent() return self._parent end
   function m:GetCaster() return self._caster end
   function m:GetStackCount() return self._stacks end
   function m:SetStackCount(v) self._stacks = v end
   function m:SetDuration(d) self._dur = d end
   function m:IsNull() return self._null end
   function m:StartIntervalThink() end
   function m:Destroy()
    if self._null then return end
    self._null = true
    self._parent._mods[self._name] = nil
    if self.OnDestroy then self:OnDestroy() end
   end
   if cls then setmetatable(m, { __index = cls }) end
   self._mods[name] = m
   if m.OnCreated then m:OnCreated(kv) end
   return m
  end
  function u:FindModifierByName(name) return self._mods[name] end
  function u:HasModifier(name) return self._mods[name] ~= nil end
  function u:RemoveModifierByName(name)
   local m = self._mods[name]
   if m then m:Destroy() end
  end
  return u
 end

 rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, team)
  return env.makeUnit(name, pos, team or 3, false, nil)
 end)

 function env.advance(dt, step)
  step = step or 0.01
  local target = env.now + dt
  while env.now < target - 1e-9 do
   env.now = math.min(target, env.now + step)
   local due = {}
   for k, t in pairs(env.timers) do
    if t.at <= env.now + 1e-9 then
     due[#due + 1] = k
    end
   end
   table.sort(due)
   for _, k in ipairs(due) do
    local t = env.timers[k]
    if t then
     env.timers[k] = nil
     local nxt = t.fn()
     if type(nxt) == "number" and nxt >= 0 then
      env.timers[k] = { fn = t.fn, at = env.now + nxt, unit = t.unit }
     end
    end
   end
  end
 end

 function env.liveFxCount()
  local n = 0
  for _ in pairs(env.liveFx) do n = n + 1 end
  return n
 end

 function env.hasFx(substr)
  for _, rec in ipairs(env.createdFx) do
   if rec.path and rec.path:find(substr, 1, true) then return true end
  end
  return false
 end

 function env.countFx(substr)
  local n = 0
  for _, rec in ipairs(env.createdFx) do
   if rec.path and rec.path:find(substr, 1, true) then n = n + 1 end
  end
  return n
 end

 function env.hasSound(snd)
  for _, rec in ipairs(env.sounds) do
   if rec.snd == snd then return true end
  end
  return false
 end

 function env.resetEvents()
  env.createdFx = {}
  env.damageEvents = {}
  env.sounds = {}
  env.stoppedSounds = {}
 end

 return env
end

local function makeManager(env, heroes)
 local Manager = require("winter.encounters.manager")
 local mgr = Manager.new()
 local team = {}
 for i, h in ipairs(heroes) do team[i - 1] = h end
 local arena
 arena = {
  center = makeVec(0, 0, 128),
  foes = {},
  pending = {},
  units = {},
  combatAllies = {},
  clear = function() arena.foes = {}; arena.pending = {}; arena.units = {} end,
 }
 local Run = require("winter.run")
 mgr:bind({
  arena = arena,
  combat = {},
  run = Run,
  runState = Run.new(),
  team = team,
 })
 return mgr, arena
end

local function hasGesture(u, g)
 for _, x in ipairs(u._gestures or {}) do
  if x == g then return true end
 end
 return false
end

local passed, failed = 0, 0
local function test(name, fn)
 local ok, err = pcall(fn)
 if ok then
  passed = passed + 1
  print("[PASS] " .. name)
 else
  failed = failed + 1
  print("[FAIL] " .. name .. " -> " .. tostring(err))
 end
end

-- Clear cached winter modules between tests so env globals are always fresh
local function resetModules()
 for k in pairs(package.loaded) do
  if k:match("^winter%.") or k == "wc_bosses_extra" then
   package.loaded[k] = nil
  end
 end
end

-- =========================================================================
-- 1. Client-VM Isolation & Modifiers (wc_bosses_extra.lua)
-- =========================================================================
test("CLIENT_VM_WC_BOSSES_EXTRA_MODIFIERS", function()
 resetModules()
 local saved = {}
 for _, k in ipairs({ "IsServer", "IsClient", "GameRules", "ParticleManager", "ApplyDamage", "CreateUnitByName", "LinkLuaModifier" }) do
  saved[k] = rawget(_G, k)
  rawset(_G, k, nil)
 end
 rawset(_G, "IsServer", function() return false end)
 rawset(_G, "IsClient", function() return true end)
 rawset(_G, "class", function() return {} end)
 rawset(_G, "PATTACH_ABSORIGIN_FOLLOW", 1)
 rawset(_G, "MODIFIER_STATE_STUNNED", 1)
 rawset(_G, "MODIFIER_STATE_FROZEN", 2)
 rawset(_G, "MODIFIER_STATE_ATTACK_IMMUNE", 3)
 rawset(_G, "MODIFIER_STATE_UNTARGETABLE", 4)
 rawset(_G, "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT", 20)
 rawset(_G, "MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE", 21)

 local chunk, cerr = loadfile(vscripts .. "/wc_bosses_extra.lua")
 assert(chunk, "loadfile failed: " .. tostring(cerr))
 chunk()

 assert(modifier_wc_boss_frozen:GetEffectName() == "particles/units/heroes/hero_crystalmaiden/maiden_frostbite.vpcf")
 assert(modifier_wc_boss_frozen:GetEffectAttachType() == 1)
 local fake = { GetStackCount = function() return 0 end }
 assert(modifier_wc_jakiro_liquid_fire.GetModifierAttackSpeedBonus_Constant(fake) == -40)
 assert(modifier_wc_jakiro_liquid_frost.GetModifierMoveSpeedBonus_Percentage(fake) == -25)
 assert(modifier_wc_razor_plasma_slow.GetModifierMoveSpeedBonus_Percentage(fake) == -25)
 assert(modifier_wc_jakiro_dual_breath_slow.GetModifierMoveSpeedBonus_Percentage(fake) == -25)
 assert(modifier_wc_jakiro_dual_breath_slow.GetModifierAttackSpeedBonus_Constant(fake) == -25)
 assert(modifier_wc_aa_crystal_nova_slow.GetModifierMoveSpeedBonus_Percentage(fake) == -30)
 assert(modifier_wc_aa_crystal_nova_slow.GetModifierAttackSpeedBonus_Constant(fake) == -30)
 assert(modifier_wc_jakiro_ice_wall_slow.GetModifierMoveSpeedBonus_Percentage(fake) == -35)
 assert(modifier_wc_razor_overload_stun:CheckState()[MODIFIER_STATE_STUNNED] == true)

 for k, v in pairs(saved) do rawset(_G, k, v) end
end)

-- =========================================================================
-- 2. Jakiro: Independent Fire/Ice Heads, Progressive Projectile Trails, Debuffs
-- =========================================================================
test("JAKIRO_INDEPENDENT_HEADS_PROJECTILE_TRAILS", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(-250, -100, 128), 2, true, 0)
 local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(250, -100, 128), 2, true, 1)
 local mgr = makeManager(env, { h1, h2 })
 local Jakiro = require("winter.bosses.jakiro")
 Jakiro.init()
 mgr:start("boss_jakiro", 1, env.now)
 local st = assert(mgr.active.jakiroState)

 -- Distinct target selection when >=2 heroes alive
 local fT, iT = Jakiro.pickHeadTargets({ h1, h2 })
 assert(fT == h1 and iT == h2, "Expected Fire Head and Ice Head to prefer distinct targets")

 env.resetEvents()
 assert(Jakiro.castLiquidFire(mgr, st, h1:GetAbsOrigin()) == true)
 assert(Jakiro.castLiquidFrost(mgr, st, h2:GetAbsOrigin()) == true)
 assert(env.hasFx("jakiro_base_attack_fire.vpcf"), "Fire Head missing verified fire projectile FX")
 assert(env.hasFx("jakiro_liquid_ice_projectile_attack.vpcf"), "Ice Head missing projectile FX")
 assert(#st.trails == 0, "Trails should lay progressively along flight, not instantly at t=0")

 assert(Jakiro.CFG.liquidFireDuration == 1.5, "Basic Fire trail duration must be 1.5s")
 assert(Jakiro.CFG.liquidFrostDuration == 1.5, "Basic Ice trail duration must be 1.5s")
 assert(Jakiro.CFG.liquidFrostStun == 0, "Basic Ice trail must NOT stun")
 assert(st.boss.wcBehaviorHook and st.boss.wcBehaviorHook() == true, "Jakiro must disable raw arena chase/right-clicks")
 assert(st.boss:HasModifier("modifier_wc_jakiro_disarm"), "Jakiro must wear disarm modifier so all attacks are trails")

 env.advance(1.0)
 local fireSegs, iceWallSegs = 0, 0
 for _, tr in ipairs(st.trails) do
  if tr.kind == "fire" then fireSegs = fireSegs + 1 end
  if tr.kind == "ice_wall" then iceWallSegs = iceWallSegs + 1 end
  assert(tr.kind ~= "ice", "Basic Liquid Frost must lay slow-only ice_wall, NOT stunning Ice Path")
 end
 assert(fireSegs >= 1 and iceWallSegs >= 1, string.format("Expected >=1 progressive fire & ice_wall trail segs, got fire=%d ice_wall=%d", fireSegs, iceWallSegs))
 env.advance(0.6)
 assert(h1:HasModifier("modifier_wc_jakiro_liquid_fire"), "Fire Head impact did not apply Liquid Fire debuff")
 assert(h2:HasModifier("modifier_wc_jakiro_liquid_frost"), "Ice Head impact did not apply Liquid Frost debuff")
 assert(not h2:HasModifier("modifier_wc_boss_frozen"), "Basic Ice attack must NOT apply stun/frozen modifier!")
 assert(env.hasFx("jakiro_liquid_fire_explosion.vpcf"), "Fire Head impact burst FX missing")
 assert(h1:FindModifierByName("modifier_wc_jakiro_liquid_fire"):GetModifierAttackSpeedBonus_Constant() == -40)
 assert(h2:FindModifierByName("modifier_wc_jakiro_liquid_frost"):GetModifierMoveSpeedBonus_Percentage() == -25)

 mgr:abort("jakiro_heads_cleanup")
 assert(env.liveFxCount() == 0, "Leaked FX after abort: " .. env.liveFxCount())
 assert(#env.doubleDestroyed == 0, "Double destroyed FX")
end)

-- =========================================================================
-- 3. Jakiro: ZERO 2x DPS Overlap on Macropyre Seams & Combat Ally Coverage
-- =========================================================================
test("JAKIRO_ZERO_DOUBLE_DPS_AND_COMBAT_ALLIES", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(100, 0, 128), 2, true, 0)
 local ally = env.makeUnit("npc_dota_pudge_junior", makeVec(100, 0, 128), 2, false, nil)
 local mgr, arena = makeManager(env, { hero })
 arena.combatAllies[#arena.combatAllies + 1] = ally
 local Jakiro = require("winter.bosses.jakiro")
 Jakiro.init()
 mgr:start("boss_jakiro", 1, env.now)
 local st = assert(mgr.active.jakiroState)

 -- Force 3 overlapping fire trails (2 full Macropyre @130 DPS + 1 Liquid Fire @85 DPS) on exact same spot
 st.trails = {
  { kind = "fire", pos = makeVec(100, 0, 128), radius = 185, armedAt = env.now, expiresAt = env.now + 5, dps = 130 },
  { kind = "fire", pos = makeVec(100, 0, 128), radius = 185, armedAt = env.now, expiresAt = env.now + 5, dps = 130 },
  { kind = "fire", pos = makeVec(100, 0, 128), radius = 115, armedAt = env.now, expiresAt = env.now + 5, dps = 85 },
 }
 st.nextTrailTick = env.now
 env.resetEvents()
 mgr:update(env.now)

 local heroDmg, allyDmg = 0, 0
 for _, e in ipairs(env.damageEvents) do
  if e.victim == hero then heroDmg = heroDmg + e.damage end
  if e.victim == ally then allyDmg = allyDmg + e.damage end
 end
 local expected = 130 * Jakiro.CFG.trailTickInterval
 assert(math.abs(heroDmg - expected) < 0.01, string.format("Macropyre overlap dealt %.2f instead of 1x %.2f!", heroDmg, expected))
 assert(math.abs(allyDmg - expected) < 0.01, string.format("Combat ally did not take exact 1x %.2f (got %.2f)!", expected, allyDmg))
 mgr:abort("jakiro_fire_dedup_done")
end)

-- =========================================================================
-- 4. Jakiro: ZERO 2x Stun/Damage on Ice Path Seams + Per-Segment Telegraph + Synced Audio
-- =========================================================================
test("JAKIRO_ICE_DEDUP_AND_PER_SEG_TELEGRAPH_AUDIO", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 -- Boss spawns at (0, 650, 128); aim straight south along (0, -1)
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 650 - 300, 128), 2, true, 0)
 local mgr = makeManager(env, { hero })
 local Jakiro = require("winter.bosses.jakiro")
 Jakiro.init()
 mgr:start("boss_jakiro", 1, env.now)
 local st = assert(mgr.active.jakiroState)

 env.resetEvents()
 assert(Jakiro.castIcePathTrail(mgr, st, makeVec(0, -500, 128)) == true)
 assert(not env.hasSound(Jakiro.ASSETS.soundIce), "Ice Path played eruption audio early during windup!")
 local teleStart = #mgr.objects:getHazards({ kind = "jakiro_ice_path", telegraph = true })
 assert(teleStart >= 3, "Expected >=3 segment telegraphs, got " .. teleStart)

 -- Advance just past windup: seg 1 erupts & plays audio; seg 2..N telegraphs stay visible!
 env.advance(Jakiro.CFG.icePathWindup + 0.05)
 assert(env.hasSound(Jakiro.ASSETS.soundIce), "Ice Path did not play synced audio on segment 1 eruption")
 local teleAfterSeg1 = #mgr.objects:getHazards({ kind = "jakiro_ice_path", telegraph = true })
 assert(teleAfterSeg1 == teleStart - 1, string.format("Expected seg 1 telegraph wiped only (%d remaining), got %d", teleStart - 1, teleAfterSeg1))

 -- Wait until seg 2 erupts (hero at offset 300 sits in BOTH seg 1@200 r=165 and seg 2@400 r=165!)
 env.advance(Jakiro.CFG.icePathStepDelay + 0.05)
 env.resetEvents()
 st.nextTrailTick = env.now
 mgr:update(env.now)
 local hitsOnHero = 0
 for _, e in ipairs(env.damageEvents) do
  if e.victim == hero then hitsOnHero = hitsOnHero + 1 end
 end
 assert(hitsOnHero == 1, "Ice Path seam double-damaged hero! hits=" .. hitsOnHero)
 assert(hero:HasModifier("modifier_wc_boss_frozen"), "Hero missing visible frozen modifier")

 -- Next tick: still 0 additional ice hits on same cast
 env.resetEvents()
 st.nextTrailTick = env.now
 mgr:update(env.now)
 assert(#env.damageEvents == 0, "Ice Path re-damaged already-frozen hero on seam!")

 mgr:abort("jakiro_ice_done")
 assert(env.liveFxCount() == 0, "Leaked FX: " .. env.liveFxCount())
end)

-- =========================================================================
-- 5. Jakiro: Dual Breath Windup + wcBusy + Tightened 14 deg Cone + Debuffs + BossPhase Interrupt
-- =========================================================================
test("JAKIRO_DUAL_BREATH_CONE_DEBUFFS_INTERRUPT", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 -- Boss at (0, 650, 128). Target straight east (angle 0). Sweep spans -1.05..+1.05 rad.
 -- Test cone width directly at sweep start (angle = -1.05 rad):
 local Jakiro = require("winter.bosses.jakiro")
 local startAng = -Jakiro.CFG.dualBreathArcRad * 0.5
 local r = 450
 local onAxis = env.makeUnit("npc_dota_hero_sven", makeVec(math.cos(startAng) * r, 650 + math.sin(startAng) * r, 128), 2, true, 0)
 -- Place hero 20 deg off startAng (MUST miss 14 deg half-cone, would have hit old dot>=0.90 / 25.8 deg!)
 local offAng = startAng - math.rad(20)
 local offAxis = env.makeUnit("npc_dota_hero_lina", makeVec(math.cos(offAng) * r, 650 + math.sin(offAng) * r, 128), 2, true, 1)
 local mgr = makeManager(env, { onAxis, offAxis })
 Jakiro.init()
 mgr:start("boss_jakiro", 1, env.now)
 local st = assert(mgr.active.jakiroState)

 -- Verify BossPhase execute/duration/onInterrupt exist on all 6 patterns
 local b = assert(mgr.bosses:getBoss("jakiro"))
 for _, pid in ipairs({ "liquid_fire", "liquid_frost", "macropyre_trail", "ice_path_trail", "circular_dive_ring", "dual_breath_sweep" }) do
  local pat = assert(b.patterns[pid], "Missing Jakiro pattern: " .. pid)
  assert(type(pat.execute) == "function", "Missing execute on " .. pid)
  assert(type(pat.duration) == "number" and pat.duration > 0, "Missing duration on " .. pid)
  assert(type(pat.onInterrupt) == "function", "Missing onInterrupt on " .. pid)
 end

 env.resetEvents()
 assert(mgr.bosses:executeAttack("jakiro", "dual_breath_sweep", { pos = makeVec(600, 650, 128) }, {}) == true)
 assert(st.boss.wcBusy == true, "wcBusy not set during Dual Breath windup")
 env.advance(0.25)
 assert(not env.hasFx("jakiro_dual_breath_fire.vpcf"), "Dual Breath fired early during 0.8s windup")

 -- Right at windup completion, first tick fires at frac=0 (angle == startAng)
 env.advance(Jakiro.CFG.dualBreathWindup - 0.24)
 local hitOn, hitOff = 0, 0
 for _, e in ipairs(env.damageEvents) do
  if e.victim == onAxis then hitOn = hitOn + 1 end
  if e.victim == offAxis then hitOff = hitOff + 1 end
 end
 assert(hitOn >= 1, "On-axis hero was not hit by Dual Breath")
 assert(hitOff == 0, "Off-axis hero (20 deg > 14 deg half-cone) was erroneously hit!")
 assert(onAxis:HasModifier("modifier_wc_jakiro_dual_breath_burn"), "Missing Dual Breath burn debuff")
 assert(onAxis:HasModifier("modifier_wc_jakiro_dual_breath_slow"), "Missing Dual Breath slow debuff")

 -- Interrupt mid-sweep -> beams cleared & wcBusy released cleanly
 assert(mgr.bosses:interruptAttack("jakiro", "test_stun", nil) == true)
 assert(st.boss.wcBusy == false, "wcBusy leaked after interruptAttack")
 assert(env.liveFxCount() == 0, "Live Dual Breath beams leaked after interrupt: " .. env.liveFxCount())
 assert(#env.doubleDestroyed == 0)
 mgr:abort("jakiro_sweep_done")
end)

-- =========================================================================
-- 6. Razor: Expanding+Contracting Annulus Plasma Field + Independent Overlapping Rings
-- =========================================================================
test("RAZOR_PLASMA_ANNULUS_AND_OVERLAP_INDEPENDENCE", function()
 resetModules()
 local env = installEnv({ groundZ = 256 })
 require("wc_bosses_extra")
 -- Boss at (0, 650, 128); place hero at distance 340 (halfway to boss plasmaRadius=680)
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(0, 650 - 340, 128), 2, true, 0)
 local mgr = makeManager(env, { hero })
 local Razor = require("winter.bosses.razor")
 Razor.init()
 mgr:start("boss_razor", 1, env.now)
 local st = assert(mgr.active.razorState)

 -- Generators must use GetGroundPosition Z
 assert(st.generators[1]:GetAbsOrigin().z == 256, "Generator pos.z did not use GetGroundPosition")
 -- Strictly NO Eye of the Storm pattern
 local b = assert(mgr.bosses:getBoss("razor"))
 assert(not b.patterns["eye_of_the_storm"], "Forbidden Eye of the Storm found on Razor!")
 for _, pid in ipairs({ "static_link", "synced_plasma_field", "arc_lightning", "ball_lightning_recovery" }) do
  local pat = assert(b.patterns[pid])
  assert(type(pat.execute) == "function" and type(pat.duration) == "number" and type(pat.onInterrupt) == "function")
 end

 -- Cast Plasma Field: NOT a filled-circle snapshot at t=0.15s!
 env.resetEvents()
 assert(Razor.castSyncedPlasmaField(mgr, st) == true)
 assert(st.boss.wcBusy == true, "Razor wcBusy must be true during Plasma Field windup")
 env.advance(0.15)
 assert(#env.damageEvents == 0, "Plasma Field hit hero at dist=340 when ring radius was only ~93!")

 -- Advance full outward (1.1s) + inward (1.1s) cycle
 env.advance(2.25)
 assert(st.boss.wcBusy == false, "Razor wcBusy must release after Plasma Field windup")
 assert(#env.damageEvents == 2, "Expected 2 hits (1 outward + 1 inward) for hero in 1 ring, got " .. #env.damageEvents)
 for _, e in ipairs(env.damageEvents) do
  assert(e.damage >= Razor.CFG.plasmaMinDamage and e.damage <= Razor.CFG.plasmaDamage, "Plasma damage out of clamped range: " .. tostring(e.damage))
 end
 assert(hero:HasModifier("modifier_wc_razor_plasma_slow"), "Plasma Field did not apply slow debuff")

 -- Independent overlapping rings check: place hero between Razor (0,650) and Generator 3 (0,1150, R=360) -> dist from boss=350 (<=680), dist from gen3=150 (<=360)
 hero:SetAbsOrigin(makeVec(0, 1000, 128))
 env.resetEvents()
 assert(Razor.castSyncedPlasmaField(mgr, st) == true)
 env.advance(2.35)
 assert(#env.damageEvents >= 4, "Expected >=4 independent hits (boss out+in AND gen3 out+in), got " .. #env.damageEvents)

 mgr:abort("razor_plasma_done")
 assert(env.liveFxCount() == 0, "Leaked FX: " .. env.liveFxCount())
 assert(#env.doubleDestroyed == 0)
end)

-- =========================================================================
-- 7. Razor: Shield Visual, Overload Surge, Batched Chain Beams, No Post-Hit Gesture, enlarged_9000 Break Dist
-- =========================================================================
test("RAZOR_SHIELD_OVERLOAD_CHAIN_AND_SCALING", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 local ArenaCfg = require("winter.arena_cfg")
 ArenaCfg.ACTIVE_PROFILE = "enlarged_9000"
 local Razor = require("winter.bosses.razor")
 assert(Razor.getStaticLinkBreakDist() == 640 + 250, "enlarged_9000 staticLinkBreakDist must be 890, got " .. Razor.getStaticLinkBreakDist())
 ArenaCfg.ACTIVE_PROFILE = "inner_5280"
 assert(Razor.getStaticLinkBreakDist() == 480 + 250, "inner_5280 staticLinkBreakDist must be 730, got " .. Razor.getStaticLinkBreakDist())

 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(1150, 0, 128), 2, true, 0)
 local mgr = makeManager(env, { hero })
 Razor.init()
 mgr:start("boss_razor", 1, env.now)
 local st = assert(mgr.active.razorState)

 -- Free generator tint is warm amber (255,195,110)
 local g1 = st.generators[1]
 local cFree = g1:GetRenderColor()
 assert(cFree[1] == 255 and cFree[2] == 195 and cFree[3] == 110, "Free generator tint mismatch")

 -- Static Link -> protected cyan-blue tint + arc_warden_magnetic.vpcf shield
 env.resetEvents()
 assert(Razor.castStaticLink(mgr, st, hero) == true)
 local cProt = g1:GetRenderColor()
 assert(cProt[1] == 100 and cProt[2] == 210 and cProt[3] == 255, "Protected generator tint mismatch")
 assert(env.hasFx("arc_warden_magnetic.vpcf"), "Static Link missing visible shield dome FX")

 -- Chained attack: NO post-hit ACT_DOTA_ATTACK gesture, ONE batched beam timer!
 st.boss._gestures = {}
 local thinksBefore = st.boss._thinkCount
 env.resetEvents()
 local okChain, perGen8 = Razor.fireChainedAttack(mgr, st, hero)
 assert(okChain and perGen8 == Razor.CFG.chainAttackDamage / 8)
 assert(not hasGesture(st.boss, ACT_DOTA_ATTACK), "fireChainedAttack must NOT play post-hit ACT_DOTA_ATTACK gesture!")
 assert(st.boss._thinkCount - thinksBefore <= 1, "fireChainedAttack spawned multiple per-beam timers instead of 1 batched timer!")

 -- Generator death triggers explosion burst + overload surge on surviving 7 generators
 env.resetEvents()
 g1:ForceKill(false)
 mgr:update(env.now)
 assert(env.hasFx("techies_tazer_explode.vpcf"), "Generator death missing electric explosion burst FX")
 assert(st.overloadCount == 1, "Generator death did not trigger overload surge")
 local cSurge = st.generators[2]:GetRenderColor()
 assert(cSurge[1] == 255 and cSurge[2] == 245 and cSurge[3] == 160, "Surviving generator missing brightened overload surge flash")
 env.advance(0.45)
 local cRestored = st.generators[2]:GetRenderColor()
 assert(cRestored[1] == 255 and cRestored[2] == 195 and cRestored[3] == 110, "Surviving generator did not restore free tint after surge")

 -- Kill 3 more -> N=4 -> D/4; kill remaining 4 -> N=0 -> 0 ghost hits
 for i = 2, 4 do st.generators[i]:ForceKill(false) end
 assert(Razor.countLiveGenerators(st) == 4)
 hero:SetAbsOrigin(st.generators[5]:GetAbsOrigin())
 local ok4, perGen4 = Razor.fireChainedAttack(mgr, st, hero)
 assert(ok4 and perGen4 == Razor.CFG.chainAttackDamage / 4)

 for i = 5, 8 do st.generators[i]:ForceKill(false) end
 assert(Razor.countLiveGenerators(st) == 0)
 local ok0, perGen0 = Razor.fireChainedAttack(mgr, st, hero)
 assert(not ok0 and perGen0 == 0)

 mgr:abort("razor_shield_done")
 assert(env.liveFxCount() == 0, "Leaked FX: " .. env.liveFxCount())
 assert(#env.doubleDestroyed == 0)
end)

-- =========================================================================
-- 8. Test Tools Registration & Live Provider State
-- =========================================================================
test("TEST_TOOLS_JAKIRO_RAZOR_ACTIONS_AND_STATE", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 local hero = env.makeUnit("npc_dota_hero_sven", makeVec(1150, 0, 128), 2, true, 0)
 local mgr = makeManager(env, { hero })
 local registered = {}
 local providerStateFn = nil
 local fakeTT = {
  encounters = mgr,
  registerProvider = function(_, spec)
   if spec.id == "ai_r6_systems" then providerStateFn = spec.getState end
  end,
  registerAction = function(_, spec) registered[spec.id] = spec end,
 }
 require("winter.ai_r6_test_tools").init(fakeTT)
 for _, id in ipairs({
  "boss.extra.jakiro_liquid_fire",
  "boss.extra.jakiro_liquid_frost",
  "boss.extra.jakiro_dual_heads",
  "boss.extra.razor_chain_attack",
  "boss.extra.razor_kill_gen",
 }) do
  assert(registered[id], "Missing test tool action: " .. id)
 end
 assert(providerStateFn, "Missing ai_r6_systems getState")
 require("winter.bosses.razor").init()
 mgr:start("boss_razor", 1, env.now)
 local ps8 = providerStateFn()
 assert(ps8.liveGens == 8 and ps8.perGenDamage == 45 and ps8.activeLinks == 0,
  string.format("Unexpected Razor state: live=%s perGen=%s links=%s", tostring(ps8.liveGens), tostring(ps8.perGenDamage), tostring(ps8.activeLinks)))
 local okKill = registered["boss.extra.razor_kill_gen"].run({ hero = hero, playerId = 0 }, { mode = "four" })
 assert(okKill == true)
 local ps4 = providerStateFn()
 assert(ps4.liveGens == 4 and ps4.perGenDamage == 90,
  string.format("Expected 4 live gens & 90 D/N, got live=%s perGen=%s", tostring(ps4.liveGens), tostring(ps4.perGenDamage)))
 mgr:abort("tt_done")
end)

-- S2-M1: Chain discharge uses one-shot Hero_Razor.Attack (never looping Ability.static.start on generators) + onCleanup stops generator link sounds
test("RAZOR_S2_M1_M2_M5_AND_STATIC_LINK_INTERRUPT_ALL", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(1150, 0, 128), 2, true, 0)
 local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(-1150, 0, 128), 2, true, 1)
 local mgr = makeManager(env, { h1, h2 })
 local Razor = require("winter.bosses.razor")
 assert(Razor.ASSETS.soundChainStrike == "Hero_razor.Attack", "soundChainStrike must be exact-case one-shot Hero_razor.Attack")
 assert(Razor.CFG.staticLinkBreakDist == nil, "unused staticLinkBreakDist must be removed")
 Razor.init()
 mgr:start("boss_razor", 1, env.now)
 local st = assert(mgr.active.razorState)

 -- Chain strike must NOT emit Ability.static.start on generators
 env.resetEvents()
 assert(Razor.fireChainedAttack(mgr, st, h1) == true)
 for _, s in ipairs(env.sounds) do
  assert(s.snd ~= "Ability.static.start", "fireChainedAttack emitted looping Ability.static.start!")
 end

 -- S2-M2: Plasma Field with 8 generators must NOT emit ~300 hazard_updated/sec storm!
 local hazardUpdates = 0
 local tok = mgr.events:on("hazard_updated", function() hazardUpdates = hazardUpdates + 1 end)
 assert(Razor.castSyncedPlasmaField(mgr, st) == true)
 env.advance(0.15)
 local sampleHazard = nil
 for _, h in pairs(mgr.objects.hazards) do
  if h.kind == "razor_plasma_field" then sampleHazard = h; break end
 end
 assert(sampleHazard and sampleHazard.telegraph == false and sampleHazard.radius > 0, "Plasma hazard must update radius/telegraph silently on live table")
 env.advance(2.30)
 mgr.events:off("hazard_updated", tok)
 assert(hazardUpdates <= 36, "Plasma Field emitted too many hazard_updated events: " .. tostring(hazardUpdates))

 -- static_link onInterrupt closes ALL active links (not just the last one!)
 assert(Razor.castStaticLink(mgr, st, h1) == true)
 assert(Razor.castStaticLink(mgr, st, h2) == true)
 assert(#st.activeLinks == 2, "Expected 2 active static links")
 local rb = mgr.bosses:getBoss("razor")
 rb.patterns.static_link.onInterrupt(rb, "test_interrupt")
 local stillProtected = 0
 for _, g in ipairs(st.generators) do
  if g:HasModifier("modifier_wc_razor_gen_channeling") then stillProtected = stillProtected + 1 end
 end
 assert(stillProtected == 0, "static_link onInterrupt left protected generators: " .. tostring(stillProtected))

 -- S2-M5: Error inside Plasma Field tick still releases wcBusy and cleans hazards/FX
 local boom = true
 local realApply = rawget(_G, "ApplyDamage")
 rawset(_G, "ApplyDamage", function(spec)
  if boom then boom = false; error("injected_plasma_boom") end
  return realApply(spec)
 end)
 h1:SetAbsOrigin(makeVec(0, 650 - 200, 128))
 assert(Razor.castSyncedPlasmaField(mgr, st) == true)
 assert(st.boss.wcBusy == true)
 env.advance(0.6)
 rawset(_G, "ApplyDamage", realApply)
 assert(st.boss.wcBusy == false, "Plasma Field error leaked wcBusy=true!")
 assert(#mgr.objects:getHazards({ kind = "razor_plasma_field" }) == 0, "Plasma Field error leaked hazards!")

 -- onCleanup stops Ability.static.start on generators safely
 env.resetEvents()
 mgr:abort("s2_razor_done")
 local stoppedOnGen = false
 for _, s in ipairs(env.stoppedSounds) do
  if s.snd == Razor.ASSETS.soundLink and s.unit == st.generators[1] then stoppedOnGen = true end
 end
 assert(stoppedOnGen, "onCleanup must stop link sound on generators safely")
 assert(env.liveFxCount() == 0, "Leaked FX after Razor S2 test: " .. env.liveFxCount())
end)

-- S2-M4 & S2-M5: Jakiro Dual Breath re-entry guard, error cleanup, and mid-loop boss death check
test("JAKIRO_S2_M4_M5_DUAL_BREATH_GUARDS", function()
 resetModules()
 local env = installEnv()
 require("wc_bosses_extra")
 local Jakiro = require("winter.bosses.jakiro")
 local startAng = -Jakiro.CFG.dualBreathArcRad * 0.5
 local h1 = env.makeUnit("npc_dota_hero_sven", makeVec(math.cos(startAng) * 400, 650 + math.sin(startAng) * 400, 128), 2, true, 0)
 local h2 = env.makeUnit("npc_dota_hero_lina", makeVec(math.cos(startAng) * 450, 650 + math.sin(startAng) * 450, 128), 2, true, 1)
 local mgr = makeManager(env, { h1, h2 })
 Jakiro.init()
 mgr:start("boss_jakiro", 1, env.now)
 local st = assert(mgr.active.jakiroState)

 -- S2-M4: Re-entry guard rejects overlapping Dual Breath while st.sweeping == true
 assert(Jakiro.castSweepingDualBreath(mgr, st, makeVec(600, 650, 128)) == true)
 assert(st.sweeping == true)
 assert(Jakiro.castSweepingDualBreath(mgr, st, makeVec(600, 650, 128)) == false, "Re-entry into castSweepingDualBreath must return false while sweeping")

 -- S2-M5a: Unexpected error inside Dual Breath tick still cleans sweeping/wcBusy/FX
 local realApply = rawget(_G, "ApplyDamage")
 local throwOnce = true
 rawset(_G, "ApplyDamage", function(spec)
  if throwOnce then throwOnce = false; error("injected_breath_boom") end
  return realApply(spec)
 end)
 env.advance(Jakiro.CFG.dualBreathWindup + 0.05)
 rawset(_G, "ApplyDamage", realApply)
 assert(st.sweeping == false, "Dual Breath error leaked st.sweeping=true!")
 assert(st.boss.wcBusy == false, "Dual Breath error leaked wcBusy=true!")
 assert(env.liveFxCount() == 0, "Dual Breath error leaked live FX: " .. env.liveFxCount())

 -- S2-M5b: Boss dying mid-damage-loop (e.g. Blade Mail) immediately stops hitting remaining targets
 env.resetEvents()
 local hitsAfterStart = 0
 rawset(_G, "ApplyDamage", function(spec)
  hitsAfterStart = hitsAfterStart + 1
  realApply(spec)
  if hitsAfterStart == 1 then st.boss:ForceKill() end
 end)
 assert(Jakiro.castSweepingDualBreath(mgr, st, makeVec(600, 650, 128)) == true)
 env.advance(Jakiro.CFG.dualBreathWindup + 0.05)
 rawset(_G, "ApplyDamage", realApply)
 assert(hitsAfterStart == 1, "Dual Breath kept hitting targets after boss died mid-loop! hits=" .. tostring(hitsAfterStart))
 assert(st.sweeping == false and st.boss.wcBusy == false)
 mgr:abort("s2_jakiro_done")
 assert(env.liveFxCount() == 0, "Leaked FX after Jakiro S2 test")
end)

print(string.format("[WC] check_jakiro_razor_polish: %d PASSED, %d FAILED", passed, failed))
if failed > 0 then os.exit(1) end
