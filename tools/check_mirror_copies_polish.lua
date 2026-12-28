-- Dedicated L2 behavioral test suite for Final Mirror Copies deep polish (KB Chapter 10).
-- Verifies:
--   1. Order-commitment (GetCurrentActiveAbility, IsAttacking, commitUntil) & full CC guards
--      (IsFeared, IsNightmared, IsTaunted, IsCommandRestricted, IsDisarmed)
--   2. NO_TARGET offensive AoE range-gating, CastFilterResult respect, tactical item unlock
--      without profiler lockout (+0.35..+0.60 profiler priority boost), ally-peel/defensive
--      targeting, and kite/retreat clamping inside inner_5280 bounds
--   3. Unified BossPhase <-> Utility AI dispatcher (zero competing orders, onInterrupt cleanup)
--      & peelRequestCooldown >= requestTTL anti-spam
--   4. Build snapshot fidelity: abilities > slot 5 (talents, innates, sub-abilities, custom),
--      exclusions (wc_exit, wc_client, wc_drow_slide_multishot), backpack 6..8, neutral slot,
--      Snowflakes (no playerHeroes hijack), Common Gifts (flawless/panic_attack/roomy_backpack/
--      second_wind), giftFlags detachment, BossImmunity.INCLUDE_MIRROR_COPIES == false
--   5. 1.0s teleport_start.vpcf spawn lead-in + abort cancel, diagonal clamped spawns facing
--      center, single Hero_Muerta.Ofrenda.Spawn audio, (150,195,255) tint on body + wcOutfit,
--      and onCleanup stopping orders/sounds + removing mirror-owned summons
--   6. Test tools helpers: Mirror.spawnABPair, Mirror.inspectState, Mirror.forceAction

local scriptDir = (debug.getinfo(1, "S").source or ""):match("^@(.+[\\/])") or "./"
local repoRoot = scriptDir:gsub("[\\/]+tools[\\/]*$", "")
if repoRoot == "" or repoRoot == scriptDir then repoRoot = "." end
local vscriptsDir = repoRoot .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
package.path = vscriptsDir .. "/?.lua;" .. package.path

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 return setmetatable(v, {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
  },
 })
end

local function makeAbility(name, opts)
 opts = opts or {}
 local ab = {
  _name = name,
  _level = opts.level ~= nil and opts.level or 1,
  _behaviorInt = opts.behaviorInt or 8,
  _targetTeam = opts.targetTeam,
  _cd = opts.cooldown or 0,
  _manaCost = opts.manaCost or 0,
  _castRange = opts.castRange ~= nil and opts.castRange or 700,
  _castPoint = opts.castPoint or 0.25,
  _hidden = opts.hidden == true,
  _innate = opts.innate == true,
  _activated = opts.activated ~= false,
  _passive = opts.passive == true,
  _special = opts.special or {},
  _filterResult = opts.filterResult,
  _filterTarget = opts.filterTarget,
  _filterLocation = opts.filterLocation,
  _null = false,
 }
 function ab:GetAbilityName() return self._name end
 function ab:GetName() return self._name end
 function ab:GetLevel() return self._level end
 function ab:SetLevel(lv) self._level = lv end
 function ab:IsNull() return self._null end
 function ab:IsHidden() return self._hidden end
 function ab:IsInnate() return self._innate end
 function ab:IsActivated() return self._activated end
 function ab:IsPassive() return self._passive end
 function ab:GetCooldownTimeRemaining() return self._cd end
 function ab:IsCooldownReady() return self._cd <= 0 end
 function ab:GetManaCost() return self._manaCost end
 function ab:GetCastRange() return self._castRange end
 function ab:GetCastPoint() return self._castPoint end
 function ab:GetBehaviorInt() return self._behaviorInt end
 function ab:GetBehavior() return self._behaviorInt end
 function ab:IsFullyCastable()
  if opts.fullyCastable ~= nil then return opts.fullyCastable end
  return self._level > 0 and self._cd <= 0
 end
 function ab:GetSpecialValueFor(k)
  return self._special[k] or 0
 end
 if opts.targetTeam ~= nil then
  function ab:GetAbilityTargetTeam() return self._targetTeam end
 end
 if opts.filterResult ~= nil then
  function ab:CastFilterResult() return self._filterResult end
 end
 if opts.filterTarget ~= nil then
  function ab:CastFilterResultTarget(target)
   if type(self._filterTarget) == "function" then return self._filterTarget(target) end
   return self._filterTarget
  end
 end
 if opts.filterLocation ~= nil then
  function ab:CastFilterResultLocation(loc)
   if type(self._filterLocation) == "function" then return self._filterLocation(loc) end
   return self._filterLocation
  end
 end
 return ab
end

local function makeUnit(unitName, pos, teamNum, isHero, playerId)
 local u = {
  _name = unitName or "npc_dota_hero_sven",
  _pos = makeVec(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 0),
  _forward = makeVec(1, 0, 0),
  _team = teamNum or 3,
  _isHero = isHero == true,
  _playerId = playerId or -1,
  _alive = true,
  _null = false,
  _level = 18,
  _hp = 2000,
  _maxHp = 2000,
  _mana = 1200,
  _maxMana = 1200,
  _ms = 310,
  _stunned = false,
  _hexed = false,
  _channeling = false,
  _silenced = false,
  _feared = false,
  _nightmared = false,
  _taunted = false,
  _cmdRestricted = false,
  _disarmed = false,
  _attacking = false,
  _activeAbility = nil,
  _owner = nil,
  _color = nil,
  _abilities = {},
  _items = {},
  _modifiers = {},
  _orders = {},
  _casts = {},
  _stopped = 0,
  _controlFlags = {},
 }
 function u:GetUnitName() return self._name end
 function u:GetName() return self._name end
 function u:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
 function u:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
 function u:SetForwardVector(v) self._forward = makeVec(v.x, v.y, v.z) end
 function u:GetForwardVector() return self._forward end
 function u:GetTeamNumber() return self._team end
 function u:IsRealHero() return self._isHero end
 function u:IsAlive() return self._alive and not self._null end
 function u:IsNull() return self._null end
 function u:GetLevel() return self._level end
 function u:HeroLevelUp() self._level = self._level + 1 end
 function u:GetHealth() return self._hp end
 function u:GetMaxHealth() return self._maxHp end
 function u:SetHealth(v) self._hp = v end
 function u:Heal(amt) self._hp = math.min(self._maxHp, self._hp + (amt or 0)) end
 function u:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp) * 100 or 0 end
 function u:GetMana() return self._mana end
 function u:GetMaxMana() return self._maxMana end
 function u:SetMana(v) self._mana = v end
 function u:GetBaseMoveSpeed() return self._ms end
 function u:SetBaseMoveSpeed(v) self._ms = v end
 function u:IsStunned() return self._stunned end
 function u:IsHexed() return self._hexed end
 function u:IsChanneling() return self._channeling end
 function u:IsSilenced() return self._silenced end
 function u:IsFeared() return self._feared end
 function u:IsNightmared() return self._nightmared end
 function u:IsTaunted() return self._taunted end
 function u:IsCommandRestricted() return self._cmdRestricted end
 function u:IsDisarmed() return self._disarmed end
 function u:IsAttacking() return self._attacking end
 function u:GetCurrentActiveAbility() return self._activeAbility end
 function u:GetOwner() return self._owner end
 function u:GetOwnerEntity() return self._owner end
 function u:SetOwner(o) self._owner = o end
 function u:SetRenderColor(r, g, b) self._color = { r, g, b } end
 function u:GetCastRangeBonus() return 0 end
 function u:SetControllableByPlayer(pid, allowed) self._controlFlags[pid] = allowed end
 function u:AddNewModifier(_, _, name, kv)
  local m = {
   _name = name,
   _kv = kv or {},
   _appliedInOnCreated = true,
   IsNull = function() return false end,
   GetName = function() return name end,
   ApplyPayload = function(selfMod, payload)
    for k, v in pairs(payload or {}) do selfMod[k] = v end
   end,
  }
  for k, v in pairs(kv or {}) do m[k] = v end
  self._modifiers[name] = m
  return m
 end
 function u:HasModifier(name) return self._modifiers[name] ~= nil end
 function u:FindModifierByName(name) return self._modifiers[name] end
 function u:RemoveModifierByName(name) self._modifiers[name] = nil end
 function u:GetAbilityCount() return self._maxAbilityCount or #self._abilities end
 function u:GetAbilityByIndex(i) return self._abilities[i + 1] end
 function u:FindAbilityByName(name)
  for _, a in ipairs(self._abilities) do
   if a and a._name == name then return a end
  end
  return nil
 end
 function u:AddAbility(name, opts)
  local a = makeAbility(name, opts)
  self._abilities[#self._abilities + 1] = a
  return a
 end
 function u:GetItemInSlot(slot) return self._items[slot] end
 function u:AddItemByName(name, opts)
  local it = makeAbility(name, opts)
  local idx = 0
  while self._items[idx] do idx = idx + 1 end
  self._items[idx] = it
  return it
 end
 function u:Stop()
  self._stopped = self._stopped + 1
  self._orders[#self._orders + 1] = { kind = "stop" }
 end
 function u:MoveToPosition(dest)
  self._orders[#self._orders + 1] = { kind = "move", dest = dest }
 end
 function u:MoveToTargetToAttack(target)
  self._orders[#self._orders + 1] = { kind = "attack", target = target }
 end
 function u:CastAbilityNoTarget(ab)
  self._orders[#self._orders + 1] = { kind = "cast_no_target", ability = ab:GetAbilityName() }
  self._casts[#self._casts + 1] = ab:GetAbilityName()
 end
 function u:CastAbilityOnTarget(target, ab)
  self._orders[#self._orders + 1] = { kind = "cast_target", ability = ab:GetAbilityName(), target = target }
  self._casts[#self._casts + 1] = ab:GetAbilityName()
 end
 function u:CastAbilityOnPosition(pos, ab)
  self._orders[#self._orders + 1] = { kind = "cast_pos", ability = ab:GetAbilityName(), pos = pos }
  self._casts[#self._casts + 1] = ab:GetAbilityName()
 end
 function u:SetContextThink() end
 function u:clearLogs()
  self._orders = {}
  self._casts = {}
  self._stopped = 0
 end
 return u
end

local function makeHarness()
 local now = 10.0
 local fxSeq = 0
 local fxLog = {}
 local soundLog = {}
 local stopSoundLog = {}
 local removedEnts = {}
 local spawned = {}
 local allUnits = {}

 _G.bit = _G.bit or require("bit")
 _G.Vector = makeVec
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_ABILITY_BEHAVIOR_HIDDEN = 1
 _G.DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
 _G.DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
 _G.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
 _G.DOTA_ABILITY_BEHAVIOR_POINT = 16
 _G.DOTA_ABILITY_BEHAVIOR_TOGGLE = 512
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_ALL = 55
 _G.DOTA_UNIT_TARGET_FLAG_INVULNERABLE = 0
 _G.FIND_ANY_ORDER = 0
 _G.DOTA_ITEM_NEUTRAL_SLOT = 16
 _G.PATTACH_WORLDORIGIN = 0
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.UF_SUCCESS = 0
 _G.UF_FAIL_CUSTOM = 1
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LinkLuaModifier = function() end
 _G.IsServer = function() return true end
 _G.GameRules = { GetGameTime = function() return now end }
 _G.GetGroundPosition = function(pos) return makeVec(pos.x, pos.y, -128) end
 _G.ParticleManager = {
  CreateParticle = function(_, path, attach, owner)
   fxSeq = fxSeq + 1
   fxLog[fxSeq] = { id = fxSeq, path = path, attach = attach, owner = owner, cps = {}, destroyed = false, released = false }
   return fxSeq
  end,
  SetParticleControl = function(_, id, cp, val)
   if fxLog[id] then fxLog[id].cps[cp] = val end
  end,
  DestroyParticle = function(_, id)
   if fxLog[id] then fxLog[id].destroyed = true end
  end,
  ReleaseParticleIndex = function(_, id)
   if fxLog[id] then fxLog[id].released = true end
  end,
 }
 _G.EmitSoundOnLocationWithCaster = function(pos, name, caster)
  soundLog[#soundLog + 1] = { pos = pos, name = name, caster = caster }
 end
 _G.StopSoundOn = function(name, ent)
  stopSoundLog[#stopSoundLog + 1] = { name = name, ent = ent }
 end
 _G.StopSoundEvent = function(name, ent)
  stopSoundLog[#stopSoundLog + 1] = { name = name, ent = ent }
 end
 _G.UTIL_Remove = function(ent)
  if ent then
   ent._null = true
   ent._alive = false
   removedEnts[#removedEnts + 1] = ent
  end
 end
 _G.CreateUnitByName = function(unitName, spawnPos, _, owner, _, teamNum)
  local u = makeUnit(unitName, spawnPos, teamNum, false, -1)
  u._owner = owner
  spawned[#spawned + 1] = u
  allUnits[#allUnits + 1] = u
  return u
 end
 _G.FindUnitsInRadius = function(team)
  local out = {}
  for _, u in ipairs(allUnits) do
   if not u._null and u._team == team then out[#out + 1] = u end
  end
  return out
 end

 local fakeWearables = {}
 package.loaded["winter.wardrobe"] = {
  equip = function() end,
  setColor = function(unit, r, g, b)
   if unit and not unit:IsNull() and unit.SetRenderColor then unit:SetRenderColor(r, g, b) end
   unit.wcColor = { r, g, b }
  end,
  clear = function(unit)
   for _, p in ipairs(unit.wcOutfit or {}) do p._null = true end
   unit.wcOutfit = nil
   unit.wcColor = nil
  end,
 }

 return {
  getTime = function() return now end,
  setTime = function(t) now = t end,
  fxLog = fxLog,
  soundLog = soundLog,
  stopSoundLog = stopSoundLog,
  removedEnts = removedEnts,
  spawned = spawned,
  allUnits = allUnits,
  registerUnit = function(u) allUnits[#allUnits + 1] = u end,
  clearLogs = function()
   while #soundLog > 0 do table.remove(soundLog) end
   while #stopSoundLog > 0 do table.remove(stopSoundLog) end
   while #removedEnts > 0 do table.remove(removedEnts) end
   while #spawned > 0 do table.remove(spawned) end
   for k in pairs(fxLog) do fxLog[k] = nil end
  end,
 }
end

local function makeMockMgr(team, center)
 local BossPhase = require("winter.encounters.boss_phase")
 local timers = {}
 local particles = {}
 local tracked = {}
 local mgr = {
  arena = { center = center or makeVec(0, 0, -128), foes = {} },
  team = team or {},
  tracked = tracked,
  timers = timers,
  particles = particles,
  bosses = BossPhase.new(nil, { timeFn = function() return GameRules:GetGameTime() end }),
 }
 function mgr:trackTimer(fn) timers[#timers + 1] = fn; return fn end
 function mgr:trackParticle(id) particles[#particles + 1] = id; return id end
 function mgr:releaseParticle(id)
  for i = #particles, 1, -1 do
   if particles[i] == id then
    table.remove(particles, i)
    ParticleManager:DestroyParticle(id, false)
    ParticleManager:ReleaseParticleIndex(id)
    return true
   end
  end
  return false
 end
 function mgr:trackEntity(ent, tag) tracked[#tracked + 1] = { ent = ent, tag = tag } end
 function mgr:getWorldSnapshot()
  local heroes = {}
  for pid, h in pairs(self.team) do
   heroes[#heroes + 1] = {
    playerId = pid,
    entity = h,
    pos = h:GetAbsOrigin(),
    alive = h:IsAlive(),
    hpPct = h:GetHealthPercent(),
    recentDamage = 0,
   }
  end
  return { time = GameRules:GetGameTime(), heroes = heroes }
 end
 function mgr:cancelTimers()
  for i = #timers, 1, -1 do pcall(timers[i], "abort") end
  for i = #timers, 1, -1 do timers[i] = nil end
 end
 return mgr
end

local passCount, failCount = 0, 0
local function check(name, fn)
 local ok, err = pcall(fn)
 if ok then
  passCount = passCount + 1
  print("[PASS] " .. name)
 else
  failCount = failCount + 1
  print("[FAIL] " .. name .. " -> " .. tostring(err))
 end
end

local env = makeHarness()
local Mirror = require("winter.ai.mirror_copies")
local Profiler = require("winter.ai.player_profiler")
local Registry = require("winter.encounters.registry")
local ArenaCfg = require("winter.arena_cfg")
local Snowflakes = require("winter.snowflakes")
local CommonGifts = require("winter.common_gifts")
local BossImmunity = require("winter.boss_immunity")
ArenaCfg.ACTIVE_PROFILE = "inner_5280"
Mirror.init()
local def = Registry.get("boss_mirror_copies")

-- 1. Order-commitment & full CC guards
check("COMMIT_ACTIVE_ABILITY_NEVER_CANCELLED", function()
 local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(250, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local ab = u:AddAbility("sven_storm_bolt", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 u._activeAbility = ab
 local cs = { id = "m0", entity = u, commitUntil = 0 }
 assert(Mirror.executeAction(cs, "retreat_low_hp", enemy, {}, { now = 10, forced = true, allowEmergencyBreak = true }) == false,
  "Active cast windup must NEVER be cancelled even on emergency/forced")
 assert(#u._orders == 0, "Expected 0 orders during active cast windup")
end)

check("COMMIT_IS_ATTACKING_AND_COMMIT_UNTIL", function()
 local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(250, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 u:AddAbility("lina_dragon_slave", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 u._attacking = true
 local cs = { id = "m0", entity = u, commitUntil = 0 }
 -- S2-M11: IsAttacking() alone (MoveToTargetToAttack chase) must NOT starve spells/items/kite
 assert(Mirror.executeAction(cs, "cast_damage", enemy, {}, { now = 10 }) == true, "IsAttacking chase must not block non-emergency cast")
 assert(#u._casts == 1)
 -- commitUntil blocks immediate non-emergency order spam
 u:clearLogs()
 assert(Mirror.executeAction(cs, "cast_damage", enemy, {}, { now = 10.1 }) == false, "commitUntil must block immediate order spam")
 assert(#u._orders == 0)
 -- Emergency retreat breaks commitUntil cleanly
 assert(Mirror.executeAction(cs, "retreat_low_hp", enemy, {}, { now = 10.1 }) == true, "Emergency retreat may break commitUntil")
 assert(#u._orders == 1 and u._orders[1].kind == "move")
 -- Action allowed again after commitUntil expires
 u._attacking = false
 u:clearLogs()
 assert(Mirror.executeAction(cs, "cast_damage", enemy, {}, { now = 10.5 }) == true, "Action allowed after commitUntil expires")
 assert(#u._casts == 1)
end)

check("FULL_CC_AND_DISARM_GUARDS", function()
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(250, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 for _, flag in ipairs({ "_feared", "_nightmared", "_taunted", "_cmdRestricted" }) do
  local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
  u:AddAbility("sven_storm_bolt", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
  u[flag] = true
  assert(Mirror.executeAction({ entity = u }, "cast_damage", enemy, {}, { now = 10 }) == false, flag .. " must block cast")
  assert(Mirror.executeAction({ entity = u }, "kite_range", enemy, {}, { now = 10 }) == false, flag .. " must block kite")
  assert(#u._orders == 0, flag .. " must emit 0 orders")
 end
 -- Disarmed blocks attack orders, allows spells & kite
 local ud = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 ud._disarmed = true
 assert(Mirror.executeAction({ entity = ud }, "engage_melee", enemy, {}, { now = 10 }) == false, "Disarmed copy must not attack")
 assert(#ud._orders == 0, "Disarmed copy must emit 0 attack orders")
 ud:AddAbility("lina_dragon_slave", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 assert(Mirror.executeAction({ entity = ud }, "cast_damage", enemy, {}, { now = 10 }) == true, "Disarmed copy may still cast spells")
 assert(#ud._casts == 1)
end)

-- 2. Smart Ability & Item Casting + Clamped Retreat
check("NO_TARGET_AOE_RANGE_GATE", function()
 local farEnemy = makeUnit("npc_dota_hero_lina", makeVec(1500, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local closeEnemy = makeUnit("npc_dota_hero_lina", makeVec(300, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local cases = {
  { name = "elder_titan_echo_stomp", special = { radius = 475 }, castRange = 0, act = "cast_control" },
  { name = "juggernaut_blade_fury", special = {}, castRange = 0, act = "cast_damage" }, -- tests 450u fallback
  { name = "brewmaster_thunder_clap", special = { aoe_radius = 400 }, castRange = 0, act = "cast_damage" },
  { name = "ursa_earthshock", special = { area_of_effect = 385 }, castRange = 0, act = "cast_damage" },
  { name = "pudge_rot", special = {}, castRange = 0, act = "cast_damage" },
  { name = "item_shivas_guard", special = { blast_radius = 900 }, castRange = 0, act = "cast_damage", isItem = true },
 }
 for _, tc in ipairs(cases) do
  local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
  if tc.isItem then
   u._items[0] = makeAbility(tc.name, { behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET, castRange = tc.castRange, special = tc.special })
  else
   u:AddAbility(tc.name, { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET, castRange = tc.castRange, special = tc.special })
  end
  Mirror.executeAction({ entity = u }, tc.act, farEnemy, {}, { now = 10 })
  assert(#u._casts == 0, tc.name .. " must NOT fire from 1500u away!")
  u:clearLogs()
  Mirror.executeAction({ entity = u }, tc.act, closeEnemy, {}, { now = 11 })
  assert(#u._casts == 1 and u._casts[1] == tc.name, tc.name .. " SHOULD fire at 300u!")
 end
 -- Warcry: not wasted on cast_damage, not popped at 1500u when healthy, pops when wounded or close
 local uw = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 uw:AddAbility("sven_warcry", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET, castRange = 0 })
 Mirror.executeAction({ entity = uw }, "cast_damage", farEnemy, {}, { now = 10 })
 assert(#uw._casts == 0, "sven_warcry must not fire during cast_damage")
 Mirror.executeAction({ entity = uw }, "cast_defensive", farEnemy, {}, { now = 11 })
 assert(#uw._casts == 0, "Healthy copy must not pop sven_warcry at 1500u")
 uw:SetHealth(700) -- 35%
 Mirror.executeAction({ entity = uw }, "cast_defensive", farEnemy, {}, { now = 12 })
 assert(#uw._casts == 1 and uw._casts[1] == "sven_warcry", "Wounded copy may pop sven_warcry while fleeing")
end)

check("CAST_FILTER_RESULT_RESPECTED", function()
 local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(300, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 u:AddAbility("lina_laguna_blade", { level = 3, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY, filterTarget = UF_FAIL_CUSTOM })
 u:AddAbility("lina_dragon_slave", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY, filterLocation = UF_SUCCESS })
 assert(Mirror.executeAction({ entity = u }, "cast_damage", enemy, {}, { now = 10 }) == true)
 assert(#u._casts == 1 and u._casts[1] == "lina_dragon_slave", "Rejected CastFilterResultTarget must skip laguna_blade and fall through to dragon_slave")
end)

check("ITEMS_UNLOCKED_WITHOUT_PROFILER_AND_PROFILER_BOOST", function()
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(300, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local list = {
  { "item_black_king_bar", "cast_defensive", DOTA_ABILITY_BEHAVIOR_NO_TARGET, nil },
  { "item_sheepstick", "cast_control", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_ENEMY },
  { "item_orchid", "cast_control", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_ENEMY },
  { "item_bloodthorn", "cast_control", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_ENEMY },
  { "item_abyssal_blade", "cast_control", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_ENEMY },
  { "item_mekansm", "cast_defensive", DOTA_ABILITY_BEHAVIOR_NO_TARGET, nil },
  { "item_guardian_greaves", "cast_defensive", DOTA_ABILITY_BEHAVIOR_NO_TARGET, nil },
  { "item_pipe", "cast_defensive", DOTA_ABILITY_BEHAVIOR_NO_TARGET, nil },
  { "item_crimson_guard", "cast_defensive", DOTA_ABILITY_BEHAVIOR_NO_TARGET, nil },
  { "item_satanic", "cast_defensive", DOTA_ABILITY_BEHAVIOR_NO_TARGET, nil },
  { "item_shivas_guard", "cast_damage", DOTA_ABILITY_BEHAVIOR_NO_TARGET, nil },
  { "item_force_staff", "cast_defensive", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_BOTH },
  { "item_glimmer_cape", "cast_defensive", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_FRIENDLY },
  { "item_lotus_orb", "cast_defensive", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_FRIENDLY },
 }
 for _, tc in ipairs(list) do
  local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
  u._items[0] = makeAbility(tc[1], { behaviorInt = tc[3], targetTeam = tc[4], castRange = 600 })
  Mirror.executeAction({ entity = u }, tc[2], enemy, {}, { now = 10 })
  assert(#u._casts == 1 and u._casts[1] == tc[1], tc[1] .. " must be usable with 0 profiler counts")
 end
 -- Blink usable on engage_melee > 500u
 local ub = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 local farE = makeUnit("npc_dota_hero_lina", makeVec(700, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 ub._items[0] = makeAbility("item_blink", { behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, castRange = 1200 })
 Mirror.executeAction({ entity = ub }, "engage_melee", farE, {}, { now = 10 })
 assert(#ub._casts == 1 and ub._casts[1] == "item_blink", "item_blink must be usable on engage_melee without profiler counts")
 -- Unknown utility item with 0 observations stays excluded
 local ut = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 ut._items[0] = makeAbility("item_tpscroll", { behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, castRange = 99999 })
 Mirror.executeAction({ entity = ut }, "cast_damage", enemy, {}, { now = 10 })
 assert(#ut._casts == 0, "Unlogged utility item_tpscroll must remain excluded")
 -- Profiler boost prefers observed item_orchid over higher-base item_sheepstick
 local up = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 up._items[0] = makeAbility("item_sheepstick", { behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 up._items[1] = makeAbility("item_orchid", { behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 Mirror.executeAction({ entity = up }, "cast_control", enemy, { castCounts = { cast_control = { item_orchid = 10 } } }, { now = 10 })
 assert(#up._casts == 1 and up._casts[1] == "item_orchid", "Profiler boost must lift observed item_orchid above unlogged item_sheepstick")
end)

check("ALLY_DEFENSIVE_AND_PEEL_TARGETING", function()
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(400, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local woundedAlly = makeUnit("npc_dota_hero_pudge", makeVec(200, 100, -128), DOTA_TEAM_BADGUYS, false, -1)
 woundedAlly:SetHealth(500) -- 25%
 for _, tc in ipairs({
  { "item_force_staff", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_BOTH, "cast_target" },
  { "item_glimmer_cape", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_FRIENDLY, "cast_target" },
  { "item_lotus_orb", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_FRIENDLY, "cast_target" },
  { "wisp_tether", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_FRIENDLY, "cast_target" },
  { "treant_living_armor", DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, DOTA_UNIT_TARGET_TEAM_FRIENDLY, "cast_target" },
  { "juggernaut_healing_ward", DOTA_ABILITY_BEHAVIOR_POINT, DOTA_UNIT_TARGET_TEAM_FRIENDLY, "cast_pos" },
 }) do
  local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1) -- 100% HP
  u._items[0] = makeAbility("item_black_king_bar", { behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET })
  u:AddAbility(tc[1], { level = 4, behaviorInt = tc[2], targetTeam = tc[3], castRange = 700 })
  assert(Mirror.executeAction({ entity = u }, "cast_defensive", enemy, {}, { now = 10, allies = { { entity = u }, { entity = woundedAlly } } }) == true)
  assert(#u._casts == 1 and u._casts[1] == tc[1], "Healthy mirror must pick " .. tc[1] .. " for wounded ally instead of self BKB")
  if tc[4] == "cast_target" then
   assert(u._orders[1].target == woundedAlly, tc[1] .. " must target wounded ally mirror")
  else
   assert(u._orders[1].pos.x == woundedAlly._pos.x and u._orders[1].pos.y == woundedAlly._pos.y, tc[1] .. " must target wounded ally position")
  end
 end
end)

check("KITE_RETREAT_CLAMPED_AND_WALL_SLIDE", function()
 local lim = ArenaCfg.courtLimit(180) -- 2460 in inner_5280
 local u = makeUnit("npc_dota_hero_lina", makeVec(2420, 2420, -128), DOTA_TEAM_BADGUYS, false, -1)
 local enemy = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 Mirror.executeAction({ entity = u, arenaCenter = makeVec(0, 0, -128) }, "retreat_low_hp", enemy, {}, { now = 10 })
 assert(#u._orders == 1 and u._orders[1].kind == "move")
 local d = u._orders[1].dest
 assert(math.abs(d.x) <= lim and math.abs(d.y) <= lim, string.format("Retreat dest (%.1f, %.1f) escaped court limit %.1f", d.x, d.y, lim))
 assert(d.z == -128, "Retreat dest must use GetGroundPosition z=-128")
 -- Corner pinned tangent slide must move >= 60u away from corner
 local distMoved = math.sqrt((d.x - 2420)^2 + (d.y - 2420)^2)
 assert(distMoved >= 60, "Pinned corner mirror must slide tangentially rather than stalling (moved=" .. tostring(distMoved) .. ")")
end)

-- 3. Unified BossPhase <-> Utility AI & Board Churn
check("PEEL_COOLDOWN_AND_UNIFIED_DISPATCHER", function()
 assert(Mirror.CFG.peelRequestCooldown >= Mirror.CFG.requestTTL,
  "peelRequestCooldown must be >= requestTTL to prevent board churn")
 Profiler.shared:reset()
 local h0 = makeUnit("npc_dota_hero_sven", makeVec(100, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local h1 = makeUnit("npc_dota_hero_lina", makeVec(200, 100, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local mgr = makeMockMgr({ [0] = h0, [1] = h1 }, makeVec(0, 0, -128))
 local encState = { mirrorLeadIn = false }
 def.onStart(mgr, encState)
 local st = encState.mirrorState
 assert(#st.copies == 2)
 for _, cs in ipairs(st.copies) do cs.entity:SetHealth(600) end -- 30% HP
 local t = env.getTime()
 for i = 1, 30 do
  t = t + 0.2
  env.setTime(t)
  def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
  assert(#st.teamBoard <= 2, "Board churn detected: len=" .. tostring(#st.teamBoard))
 end
 -- BossPhase forced command sets commitUntil/activeCommand and blocks immediate competing Utility order
 local cs0 = st.copies[1]
 cs0.entity:AddAbility("sven_storm_bolt", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 cs0.entity:clearLogs()
 local okP = mgr.bosses:executeAttack(cs0.id, "cast_control", { forced = true, target = h0 }, mgr:getWorldSnapshot())
 assert(okP and cs0.activeCommand and cs0.activeCommand.source == "boss_pattern:cast_control")
 assert(cs0.commitUntil > t, "BossPhase command must set commitUntil to block competing Utility AI")
 local ordersAfterBoss = #cs0.entity._orders
 cs0.nextDecisionAt = t
 def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 assert(#cs0.entity._orders == ordersAfterBoss, "Utility AI must not compete with active BossPhase duration")
 -- onInterrupt clears commitUntil and stops unit
 local boss0 = mgr.bosses:getBoss(cs0.id)
 boss0.patterns.cast_control.onInterrupt(boss0, "stunned")
 assert(cs0.commitUntil == 0 and cs0.activeCommand == nil and cs0.entity._stopped == 1)
 def.onCleanup(mgr, encState)
end)

-- 4. Build Snapshot Fidelity
check("SNAPSHOT_FIDELITY_ABILITIES_ITEMS_SNOWFLAKES_COMMON_GIFTS", function()
 Snowflakes.reset()
 CommonGifts.reset()
 local hero = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 hero:AddAbility("sven_storm_bolt", { level = 4 })
 hero:AddAbility("sven_great_cleave", { level = 4 })
 hero:AddAbility("sven_warcry", { level = 4 })
 hero:AddAbility("sven_gods_strength", { level = 3 })
 hero:AddAbility("wc_exit", { level = 1 }) -- excluded
 hero:AddAbility("wc_client", { level = 1 }) -- excluded
 hero:AddAbility("wc_drow_slide_multishot", { level = 1 }) -- excluded
 hero:AddAbility("generic_hidden", { level = 1, hidden = true }) -- excluded
 hero:AddAbility("sven_vanquisher", { level = 1, hidden = true, innate = true }) -- copied innate
 hero:AddAbility("special_bonus_unique_sven_1", { level = 1, hidden = true }) -- copied talent
 hero:AddAbility("special_bonus_unique_sven_2", { level = 0, hidden = true }) -- skipped unleveled talent
 hero:AddAbility("wc_sven_storm_bolt", { level = 4 }) -- copied custom active
 hero:AddAbility("sven_shard_sub", { level = 1 }) -- copied slot > 5
 hero._items[0] = makeAbility("item_blink")
 hero._items[6] = makeAbility("item_force_staff")
 hero._items[7] = makeAbility("item_glimmer_cape")
 hero._items[DOTA_ITEM_NEUTRAL_SLOT] = makeAbility("item_keen_optic")
 hero.wcGifts = { 1, 0, 1, 0 }

 -- Snowflakes bound to player 0 hero
 Snowflakes.playerHeroes[0] = hero
 local itRec = Snowflakes.registerItem(0, "item_blink", { kind = "snowflake", flakeId = "sf_test_dmg", statKey = "damage", value = 25, rarity = "common" })
 assert(itRec ~= nil)
 CommonGifts.grant(0, "flawless", 0, "test")
 CommonGifts.playerState[0].amp = 8
 CommonGifts.grant(0, "roomy_backpack", 0, "test")
 CommonGifts.grant(0, "panic_attack", 0, "test")
 CommonGifts.grant(0, "second_wind", 0, "test")

 local snap = Mirror.captureBuildSnapshot(hero, 0)
 local abNames = {}
 for _, a in ipairs(snap.abilities) do abNames[a.name] = a.level end
 assert(abNames["special_bonus_unique_sven_1"] == 1, "Leveled hidden talent must be copied")
 assert(abNames["special_bonus_unique_sven_2"] == nil, "Unleveled talent must be skipped")
 assert(abNames["sven_vanquisher"] == 1, "Leveled innate must be copied")
 assert(abNames["sven_storm_bolt"] == 4 and abNames["wc_sven_storm_bolt"] == nil, "Swapped custom ability past slot 5 (wc_sven_storm_bolt) must map to native sven_storm_bolt at level 4")
 assert(abNames["sven_shard_sub"] == 1, "Sub-ability past slot 5 must be copied")
 assert(abNames["wc_exit"] == nil and abNames["wc_client"] == nil and abNames["wc_drow_slide_multishot"] == nil and abNames["generic_hidden"] == nil,
  "Excluded/hidden placeholder abilities must be skipped")
 assert(#snap.backpack == 2 and snap.backpack[1] == "item_force_staff" and snap.backpack[2] == "item_glimmer_cape", "Backpack slots 6..8 must be captured")
 assert(snap.neutralItem == "item_keen_optic", "Neutral slot must be captured")
 assert(snap.snowflakePayload and snap.snowflakePayload.damage == 25, "Snowflake payload must be captured")
 assert(snap.commonGifts and snap.commonGifts.flawlessAmpPct == 8 and snap.commonGifts.roomyBackpack and snap.commonGifts.panicAttack and snap.commonGifts.secondWind,
  "Common gifts snapshot must capture all safe flags")

 local copy = Mirror.spawnCopyEntity(snap, makeVec(400, 400, -128))
 assert(Snowflakes.playerHeroes[0] == hero, "Spawning copy MUST NEVER hijack Snowflakes.playerHeroes[0]!")
 local sfMod = copy:FindModifierByName("modifier_wc_snowflakes")
 assert(sfMod and sfMod.damage == 25 and sfMod.spell_amp == 8, "Copy must receive snowflake stats + flawless spell_amp")
 assert(copy.wcMirrorBackpack and #copy.wcMirrorBackpack == 2)
 assert(copy.wcMirrorGiftFlags and copy.wcMirrorGiftFlags[1] == 1)
 assert(BossImmunity.INCLUDE_MIRROR_COPIES == false and BossImmunity.isBoss(copy) == false, "Mirror copies must stay CC-able (INCLUDE_MIRROR_COPIES == false)")
 -- Mutate original gifts; copy must remain detached
 hero.wcGifts[1] = 0
 assert(copy.wcMirrorGiftFlags[1] == 1)
end)

-- 5. Spawn Lead-In, Abort Cancel, Diagonal Positions, Audio Mix, Outfit Tint & Summon Cleanup
check("SPAWN_LEADIN_ABORT_AND_CLEANUP", function()
 env.clearLogs()
 local h0 = makeUnit("npc_dota_hero_sven", makeVec(100, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local h1 = makeUnit("npc_dota_hero_lina", makeVec(0, 100, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local h2 = makeUnit("npc_dota_hero_pudge", makeVec(-100, 0, -128), DOTA_TEAM_GOODGUYS, true, 2)
 local h3 = makeUnit("npc_dota_hero_drow_ranger", makeVec(0, -100, -128), DOTA_TEAM_GOODGUYS, true, 3)
 local mgr = makeMockMgr({ [0] = h0, [1] = h1, [2] = h2, [3] = h3 }, makeVec(0, 0, -128))
 local encState = {}
 env.setTime(20.0)
 def.onStart(mgr, encState)
 local st = encState.mirrorState
 assert(#st.copies == 0 and #st.pendingSpawns == 4, "Lead-in must defer spawning 4 copies")
 local leadFxCount = 0
 for _, fx in pairs(env.fxLog) do
  if fx.path == Mirror.ASSETS.leadInFx then leadFxCount = leadFxCount + 1 end
 end
 assert(leadFxCount == 4, "Must spawn 4 teleport_start.vpcf anticipation markers")
 -- Abort mid-lead-in (0.5s)
 env.setTime(20.5)
 def.onCleanup(mgr, encState)
 mgr:cancelTimers()
 for _, fx in pairs(env.fxLog) do
  if fx.path == Mirror.ASSETS.leadInFx then
   assert(fx.destroyed and fx.released, "Aborted lead-in FX must be destroyed and released")
  end
 end
 assert(#env.spawned == 0, "Aborting during lead-in must spawn 0 mirror copies")
end)

check("SPAWN_DIAGONAL_SINGLE_AUDIO_TINT_SUMMON_CLEANUP", function()
 env.clearLogs()
 local h0 = makeUnit("npc_dota_hero_sven", makeVec(100, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local h1 = makeUnit("npc_dota_hero_lina", makeVec(0, 100, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local h2 = makeUnit("npc_dota_hero_pudge", makeVec(-100, 0, -128), DOTA_TEAM_GOODGUYS, true, 2)
 local h3 = makeUnit("npc_dota_hero_drow_ranger", makeVec(0, -100, -128), DOTA_TEAM_GOODGUYS, true, 3)
 local mgr = makeMockMgr({ [0] = h0, [1] = h1, [2] = h2, [3] = h3 }, makeVec(0, 0, -128))
 local encState = {}
 env.setTime(30.0)
 def.onStart(mgr, encState)
 local st = encState.mirrorState
 -- Advance past 1.0s + 3*0.15s = 1.45s stagger
 env.setTime(31.01)
 def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 assert(#st.copies == 1, "First copy should materialize at t+1.0s (staggered 0.15s)")
 env.setTime(31.50)
 def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 assert(#st.copies == 4, "All 4 copies should materialize by t+1.5s")
 -- Check diagonal quadrant positioning (all |x| > 200 and |y| > 200, inside courtLimit(260)=2380)
 local lim = ArenaCfg.courtLimit(260)
 local spawnSoundCount = 0
 for _, snd in ipairs(env.soundLog) do
  if snd.name == Mirror.ASSETS.soundSpawn then spawnSoundCount = spawnSoundCount + 1 end
 end
 assert(spawnSoundCount == 1, "Hero_Muerta.Ofrenda.Spawn must play ONCE, got " .. tostring(spawnSoundCount))
 for _, cs in ipairs(st.copies) do
  local p = cs.entity:GetAbsOrigin()
  assert(math.abs(p.x) > 200 and math.abs(p.y) > 200, "Copies must spawn on diagonals, got (" .. p.x .. "," .. p.y .. ")")
  assert(math.abs(p.x) <= lim and math.abs(p.y) <= lim, "Diagonal spawn must be clamped to courtLimit(260)")
  -- Facing arena center: dot(pos -> center, forward) > 0
  local dot = (-p.x) * cs.entity._forward.x + (-p.y) * cs.entity._forward.y
  assert(dot > 0, "Copy must face arena center")
  -- Tint propagated to body via Wardrobe.setColor (native wearables preserved, no stripped wcOutfit)
  assert(cs.entity._color and cs.entity._color[1] == 150 and cs.entity._color[2] == 195 and cs.entity._color[3] == 255)
  assert(cs.entity.wcOutfit == nil, "Mirror hero copy must preserve native Valve wearables without bare wcOutfit")
 end
 -- Spawn a mirror-owned summon and verify panic_attack + cleanup
 local ownerCopy = st.copies[1].entity
 local summon = CreateUnitByName("npc_dota_lycan_wolf1", makeVec(120, 120, -128), true, ownerCopy, ownerCopy, DOTA_TEAM_BADGUYS)
 local playerSummon = CreateUnitByName("npc_dota_warlock_golem_1", makeVec(20, 20, -128), true, h0, h0, DOTA_TEAM_GOODGUYS)
 ownerCopy.wcMirrorCommonGifts = { panicAttack = true }
 ownerCopy:SetHealth(500) -- 25% -> triggers panic attack
 env.setTime(31.70)
 def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 assert(ownerCopy:GetBaseMoveSpeed() > 310, "Mirror panic_attack must boost MS")
 assert(ownerCopy:GetHealth() > 500, "Mirror panic_attack must heal")
 -- Cleanup stops orders, clears board, stops sound, restores MS, removes ONLY mirror-owned summon
 ownerCopy:clearLogs()
 def.onCleanup(mgr, encState)
 assert(ownerCopy._stopped >= 1, "onCleanup must call Stop() on copies")
 assert(ownerCopy:GetBaseMoveSpeed() == 310, "onCleanup must restore panic_attack MS")
 assert(#env.stopSoundLog >= 1, "onCleanup must stop active sounds")
 assert(summon._null == true, "onCleanup must remove mirror-owned summon")
 assert(playerSummon._null == false, "onCleanup must NEVER remove player-owned unit")
 assert(encState.mirrorState == nil)
end)

-- 6. Test Tools Helpers: spawnABPair, inspectState, forceAction
check("TEST_TOOLS_HELPERS_AB_INSPECT_FORCE", function()
 env.clearLogs()
 local ab = Mirror.spawnABPair("npc_dota_hero_sven", "aggressive_brawler", "cautious_kiter", makeVec(0, 0, -128), 50)
 assert(ab and ab.copyA and ab.copyB and ab.comparison and ab.comparison.tvd >= 0.35, "spawnABPair must create contrasting same-hero pair")
 local info = Mirror.inspectState()
 assert(info.mode == "ab_pair" and info.copyCount == 2 and type(info.summary) == "string" and info.summary:find("mirror_ab_A", 1, true))
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(200, 300, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local okF, actF = Mirror.forceAction(1, "engage_melee", enemy, { now = 50 })
 assert(okF == true and actF == "engage_melee")
 local okBad, errBad = Mirror.forceAction(99, "engage_melee", enemy)
 assert(okBad == false and errBad == "invalid_copy")
 local okBadA, errBadA = Mirror.forceAction(1, "nonexistent_action", enemy)
 assert(okBadA == false and errBadA == "invalid_action")
 local removed = Mirror.clearABPair()
 assert(removed == 2)
 assert(Mirror.inspectState().mode == "none")
end)

-- 7. S2 regressions: M3 inspectState/test_tools, M9 backpack/neutral isolation, M10 silence vs mute, M11 + minors
check("S2_M3_INSPECT_FIELDS_AND_AI_R6_TEST_TOOLS_ACTIVE", function()
 local h0 = makeUnit("npc_dota_hero_sven", makeVec(100, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local h1 = makeUnit("npc_dota_hero_lina", makeVec(200, 0, -128), DOTA_TEAM_GOODGUYS, true, 1)
 local mgr = makeMockMgr({ [0] = h0, [1] = h1 }, makeVec(0, 0, -128))
 local encState = { mirrorLeadIn = false }
 def.onStart(mgr, encState)
 mgr.active = encState
 encState.mirrorState.copies[1].entity:SetHealth(500) -- triggers peel_request since 2 alive
 encState.mirrorState.copies[2].entity._alive = true
 env.setTime(100.0)
 def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 local info2 = Mirror.inspectState(mgr.active)
 assert(info2.totalCopies == 2 and info2.aliveCopies == 2 and info2.teamBoardCount == 1,
  string.format("Expected total=2 alive=2 board=1, got total=%s alive=%s board=%s",
   tostring(info2.totalCopies), tostring(info2.aliveCopies), tostring(info2.teamBoardCount)))
 encState.mirrorState.copies[2].entity._alive = false
 local info1 = Mirror.inspectState(mgr.active)
 assert(info1.totalCopies == 2 and info1.aliveCopies == 1, "Expected aliveCopies=1 after 1 copy dies")

 -- Solo alive copy must NOT post self peel_request
 encState.mirrorState.teamBoard = {}
 encState.mirrorState.copies[1].requestCooldowns = {}
 env.setTime(105.0)
 def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 assert(#encState.mirrorState.teamBoard == 0, "Solo alive mirror must NOT post self peel_request")

 -- Verify ai_r6_test_tools reads tt.encounters.active (not .state)
 local registered = {}
 local fakeTT = {
  encounters = mgr,
  registerProvider = function() end,
  registerAction = function(_, spec) registered[spec.id] = spec end,
 }
 package.loaded["winter.ai_r6_test_tools"] = nil
 require("winter.ai_r6_test_tools").init(fakeTT)
 assert(registered["ai.mirror.inspect"] and registered["ai.mirror.force_action"])
 local okInsp, msgInsp = registered["ai.mirror.inspect"].run({ hero = h0, playerId = 0 }, {})
 assert(okInsp == true and tostring(msgInsp):find("Копий=2", 1, true) and tostring(msgInsp):find("живых=1", 1, true),
  "ai.mirror.inspect failed to read encounters.active: " .. tostring(msgInsp))
 local okFA = registered["ai.mirror.force_action"].run({ hero = h0, playerId = 0 }, { index = 1, action = "engage_melee" })
 assert(okFA == true, "ai.mirror.force_action failed to read encounters.active")
 def.onCleanup(mgr, encState)
end)

check("S2_M9_BACKPACK_AND_NEUTRAL_SLOT_ISOLATION", function()
 local realCreate = _G.CreateUnitByName
 -- With SwapItems: backpack strictly in 6..8, neutral strictly in 16, main slots 1..5 stay empty!
 _G.CreateUnitByName = function(unitName, spawnPos, _, owner, _, teamNum)
  local u = realCreate(unitName, spawnPos, nil, owner, nil, teamNum)
  function u:SwapItems(a, b)
   local tmp = self._items[a]
   self._items[a] = self._items[b]
   self._items[b] = tmp
  end
  function u:RemoveItem(it)
   for slot, v in pairs(self._items) do
    if v == it then self._items[slot] = nil end
   end
  end
  return u
 end
 local snap = {
  playerId = 0, unitName = "npc_dota_hero_sven", level = 18,
  abilities = {}, items = { "item_blink" }, backpack = { "item_force_staff", "item_glimmer_cape" },
  neutralItem = "item_keen_optic", hasScepter = false, hasShard = false, giftFlags = {},
 }
 local copy = Mirror.spawnCopyEntity(snap, makeVec(0, 0, -128))
 assert(copy:GetItemInSlot(0):GetAbilityName() == "item_blink")
 for slot = 1, 5 do
  assert(copy:GetItemInSlot(slot) == nil, "Main slot " .. slot .. " must remain EMPTY (no backpack/neutral promotion)!")
 end
 assert(copy:GetItemInSlot(6):GetAbilityName() == "item_force_staff")
 assert(copy:GetItemInSlot(7):GetAbilityName() == "item_glimmer_cape")
 assert(copy:GetItemInSlot(DOTA_ITEM_NEUTRAL_SLOT):GetAbilityName() == "item_keen_optic")

 -- Without SwapItems: backpack items must be skipped so they never hijack active main slots 0..5
 _G.CreateUnitByName = realCreate
 local copyNoSwap = Mirror.spawnCopyEntity(snap, makeVec(100, 0, -128))
 assert(copyNoSwap:GetItemInSlot(0):GetAbilityName() == "item_blink")
 for slot = 1, 5 do
  local it = copyNoSwap:GetItemInSlot(slot)
  if it then
   local nm = it:GetAbilityName()
   assert(nm ~= "item_force_staff" and nm ~= "item_glimmer_cape",
    "Without SwapItems, backpack item " .. nm .. " was promoted into active slot " .. slot .. "!")
  end
 end
end)

check("S2_M10_SILENCE_VS_MUTE_AND_ROOT_AND_SUMMON_THROTTLE", function()
 local enemy = makeUnit("npc_dota_hero_lina", makeVec(300, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local u = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_BADGUYS, false, -1)
 u._muted = false
 u._rooted = false
 function u:IsMuted() return self._muted end
 function u:IsRooted() return self._rooted end
 u:AddAbility("sven_storm_bolt", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 u._items[0] = makeAbility("item_black_king_bar", { behaviorInt = DOTA_ABILITY_BEHAVIOR_NO_TARGET })
 u._items[1] = makeAbility("item_sheepstick", { behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
 u._items[2] = makeAbility("item_blink", { behaviorInt = DOTA_ABILITY_BEHAVIOR_POINT, castRange = 1200 })

 -- Silenced (NOT muted): CAN still press BKB / Hex / Blink, readiness shows control & defensive & mobility ready!
 u._silenced = true
 local rSil = Mirror.getAbilityReadiness(u, {}, 300, false)
 assert(rSil.hasControlReady and rSil.hasDefensiveReady and rSil.hasMobilityReady, "Silenced copy must keep item readiness")
 assert(Mirror.executeAction({ entity = u }, "cast_control", enemy, {}, { now = 10 }) == true)
 assert(#u._casts == 1 and u._casts[1] == "item_sheepstick", "Silenced copy must still cast Hex item!")
 u:clearLogs()
 assert(Mirror.executeAction({ entity = u }, "cast_defensive", enemy, {}, { now = 11 }) == true)
 assert(#u._casts == 1 and u._casts[1] == "item_black_king_bar", "Silenced copy must still cast BKB!")

 -- Muted (NOT silenced): CAN cast abilities, CANNOT cast items or Blink!
 u._silenced = false
 u._muted = true
 u:clearLogs()
 local rMute = Mirror.getAbilityReadiness(u, {}, 300, false)
 assert(rMute.hasControlReady and not rMute.hasDefensiveReady and not rMute.hasMobilityReady, "Muted copy must block item readiness but keep spell readiness")
 assert(Mirror.executeAction({ entity = u }, "cast_control", enemy, {}, { now = 12 }) == true)
 assert(#u._casts == 1 and u._casts[1] == "sven_storm_bolt", "Muted copy must cast spell, not muted Hex item!")
 u:clearLogs()
 assert(Mirror.executeAction({ entity = u }, "cast_defensive", enemy, {}, { now = 13 }) == false or #u._casts == 0, "Muted copy must NOT cast BKB!")

 -- Rooted blocks Blink and retreat MoveToPosition
 u._muted = false
 u._rooted = true
 u:SetHealth(300)
 u:clearLogs()
 assert(Mirror.executeAction({ entity = u }, "retreat_low_hp", enemy, {}, { now = 14 }) == false, "Rooted copy must skip Blink & retreat move!")
 assert(#u._orders == 0, "Rooted retreat must emit 0 move/blink orders")

 -- 8000u summon scan throttled to >=1.0s during onTick + always runs on onCleanup
 local realFind = _G.FindUnitsInRadius
 local scanCount = 0
 _G.FindUnitsInRadius = function(...)
  scanCount = scanCount + 1
  return realFind(...)
 end
 local h0 = makeUnit("npc_dota_hero_sven", makeVec(100, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local mgr = makeMockMgr({ [0] = h0 }, makeVec(0, 0, -128))
 local encState = { mirrorLeadIn = false }
 def.onStart(mgr, encState)
 env.setTime(200.0); def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 env.setTime(200.2); def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 env.setTime(200.4); def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 env.setTime(200.6); def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 assert(scanCount == 1, "Expected 8000u summon scan throttled to 1 call in <1.0s, got " .. tostring(scanCount))
 env.setTime(201.1); def.onTick(mgr, encState, 0.2, mgr:getWorldSnapshot())
 assert(scanCount == 2, "Expected 2nd scan after >=1.0s, got " .. tostring(scanCount))
 def.onCleanup(mgr, encState)
 assert(scanCount == 3, "Expected forced scan on onCleanup, got " .. tostring(scanCount))
 _G.FindUnitsInRadius = realFind
end)

-- 8. Dec 28 Delta §3.8 [Э] Anti-Exploit: read-only stash (9..14) + player-owned ground-dropped item capture
check("DEC28_ANTI_EXPLOIT_STASH_AND_GROUND_DROPS", function()
 local hero = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 local otherHero = makeUnit("npc_dota_hero_lina", makeVec(200, 0, -128), DOTA_TEAM_GOODGUYS, true, 1)
 hero._items[0] = makeAbility("item_blink")
 hero._items[9] = makeAbility("item_black_king_bar")   -- stash slot 9
 hero._items[14] = makeAbility("item_sheepstick")      -- stash slot 14

 local function makePhysDrop(itemName, purchaser, pos)
  local item = makeAbility(itemName)
  item.GetPurchaser = function() return purchaser end
  local phys = {
   _pos = makeVec(pos.x, pos.y, pos.z),
   _null = false,
   IsNull = function(s) return s._null end,
   GetAbsOrigin = function(s) return s._pos end,
   GetContainedItem = function() return item end,
  }
  return phys, item
 end

 local dropMine, itemMine = makePhysDrop("item_satanic", hero, { x = 120, y = 40, z = -128 })
 local dropOther = makePhysDrop("item_rapier", otherHero, { x = 120, y = 40, z = -128 })
 local dropFar = makePhysDrop("item_heart", hero, { x = 7500, y = 0, z = -128 })
 local physList = { dropMine, dropOther, dropFar }
 local savedEntities = _G.Entities
 _G.Entities = {
  FindAllByClassname = function(_, cls)
   if cls == "dota_item_physical" then return physList end
   return {}
  end,
 }

 local snap = Mirror.captureBuildSnapshot(hero, 0)
 assert(#snap.stashItems == 2 and snap.stashItems[1] == "item_black_king_bar" and snap.stashItems[2] == "item_sheepstick",
  "Must capture stash slots 9..14")
 assert(#snap.groundItems == 2 and snap.groundItems[1] == "item_satanic" and snap.groundItems[2] == "item_heart",
  "Must capture ALL player-owned ground drops map-wide (including 7500u prep room, ignoring other hero)")
 local hasItem = {}
 for _, nm in ipairs(snap.items) do hasItem[nm] = true end
 assert(hasItem["item_blink"] and hasItem["item_black_king_bar"] and hasItem["item_sheepstick"] and hasItem["item_satanic"] and hasItem["item_heart"],
  "Stash & owned ground items (including prep room 7500u drop) must fill copy active slots")
 assert(not hasItem["item_rapier"], "Other player's drop must NOT leak into copy")
 -- Strict non-confiscation check: player's real stash items & physical drops stay untouched!
 assert(hero._items[9] ~= nil and hero._items[14] ~= nil and not dropMine._null and not itemMine._null,
  "Anti-exploit scan MUST NEVER delete or confiscate player items")

 -- 6-Iron-Branch bypass & dropped neutral item routing
 local branchHero = makeUnit("npc_dota_hero_sven", makeVec(0, 0, -128), DOTA_TEAM_GOODGUYS, true, 0)
 for slot = 0, 5 do
  local br = makeAbility("item_branches")
  br.GetCost = function() return 50 end
  branchHero._items[slot] = br
 end
 local dropCrit = makePhysDrop("item_greater_crit", branchHero, { x = 0, y = -7500, z = -128 })
 dropCrit:GetContainedItem().GetCost = function() return 5150 end
 local dropBkb = makePhysDrop("item_black_king_bar", branchHero, { x = 300, y = -7500, z = -128 })
 dropBkb:GetContainedItem().GetCost = function() return 4050 end
 local dropNeutral = makePhysDrop("item_vambrace", branchHero, { x = 100, y = -7500, z = -128 })
 dropNeutral:GetContainedItem().IsNeutralDrop = function() return true end
 physList = { dropCrit, dropBkb, dropNeutral }

 local snapBranch = Mirror.captureBuildSnapshot(branchHero, 0)
 assert(#snapBranch.items == 6, "Expected 6 active items")
 assert(snapBranch.items[1] == "item_greater_crit" and snapBranch.items[2] == "item_black_king_bar",
  "High-value dropped Daedalus/BKB must be promoted ahead of cheap Iron Branches! got " .. tostring(snapBranch.items[1]) .. ", " .. tostring(snapBranch.items[2]))
 local hasNeutralInMain = false
 for _, nm in ipairs(snapBranch.items) do if nm == "item_vambrace" then hasNeutralInMain = true end end
 for _, nm in ipairs(snapBranch.backpack) do if nm == "item_vambrace" then hasNeutralInMain = true end end
 assert(not hasNeutralInMain, "Dropped neutral item must NOT waste active/backpack slots")
 assert(snapBranch.neutralItem == "item_vambrace", "Dropped neutral item must route to neutralItem, got " .. tostring(snapBranch.neutralItem))
 assert(#snapBranch.backpack == 2 and snapBranch.backpack[1] == "item_branches" and snapBranch.backpack[2] == "item_branches",
  "Displaced cheap Iron Branches should move into backpack slots")

 -- Config flag disables anti-exploit scan cleanly
 physList = { dropMine, dropOther, dropFar }
 Mirror.CFG.antiExploitScanStashAndGround = false
 local snapOff = Mirror.captureBuildSnapshot(hero, 0)
 Mirror.CFG.antiExploitScanStashAndGround = true
 assert(#snapOff.items == 1 and #snapOff.stashItems == 0 and #snapOff.groundItems == 0,
  "antiExploitScanStashAndGround=false must disable stash/ground scanning")

 _G.Entities = savedEntities
end)

print(string.format("\n=== check_mirror_copies_polish: %d PASS, %d FAIL ===", passCount, failCount))
if failCount > 0 then os.exit(1) end
