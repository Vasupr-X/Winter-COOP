-- Self-contained Lua 5.1/LuaJIT black-box behavioral test suite for Package 6.1 Track 6.1-C:
-- Centralized Boss CC Immunity (3-Layer Defense-in-Depth across all 7 raid bosses / 8 unit defs,
-- SetModifierGainedFilter, Client-VM safe modifier_wc_boss_cc_immune sweep, and hero/gift callsites).
-- Exposes: return { run = function() ... end } and supports direct CLI execution.
-- Strictly restores _G and package.loaded state on exit.

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt
 mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __unm = function(a) return makeVec(-a.x, -a.y, -a.z) end,
  __mul = function(a, s)
   if type(a) == "number" then return makeVec(a * s.x, a * s.y, a * s.z) end
   return makeVec(a.x * s, a.y * s, a.z * s)
  end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
   Dot = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end,
   Normalized = function(s)
    local l = math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z)
    if l < 1e-6 then return makeVec(0, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function cloneTable(t)
 local out = {}
 for k, v in pairs(t) do out[k] = v end
 return out
end

local function readAddonFile(relPath)
 -- Prefer the addon root containing this test script so -RepoRoot worktree runs never read another checkout.
 local info = debug and debug.getinfo and debug.getinfo(1, "S")
 if info and type(info.source) == "string" then
  local src = info.source:gsub("^@", ""):gsub("\\", "/")
  local base = src:match("^(.-)/scripts/vscripts/")
  if base then
   local f = io.open(base .. "/" .. relPath, "r")
   if f then
    local s = f:read("*a")
    f:close()
    return s
   end
  end
 end
 -- Derive addon root from package.path if present
 for seg in package.path:gmatch("[^;]+") do
  local base = seg:gsub("\\", "/"):match("^(.-)/scripts/vscripts/")
  if base then
   local f = io.open(base .. "/" .. relPath, "r")
   if f then
    local s = f:read("*a")
    f:close()
    return s
   end
  end
 end
 local f = io.open("files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/" .. relPath, "r")
 if f then
  local s = f:read("*a")
  f:close()
  return s
 end
 return nil
end

local function runSuite()
 local savedG = cloneTable(_G)
 local savedLoaded = cloneTable(package.loaded)
 local savedPath = package.path

 local okRun, errRun = xpcall(function()
  -- Ensure vscripts is on package.path when executed directly from repo/worktree root.
  if not package.path:find("scripts/vscripts", 1, true) then
   local prefix = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts"
   package.path = prefix .. "/?.lua;" .. prefix .. "/?/init.lua;" .. package.path
  end

  local now = 100.0
  local nextEntIdx = 1
  local nextFxId = 1
  local entByIdx = {}
  local allUnits = {}
  local damageLog = {}
  local findClearCalls = {}
  local thinks = {}
  local nextThinkId = 1
  local linkedMods = {}
  local linearProjs = {}
  local trackingProjs = {}
  local activeFilter = nil
  local serverFlag = true

  _G.DOTA_TEAM_GOODGUYS = 2
  _G.DOTA_TEAM_BADGUYS = 3
  _G.DOTA_TEAM_NEUTRALS = 4
  _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
  _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
  _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
  _G.DOTA_UNIT_TARGET_HERO = 1
  _G.DOTA_UNIT_TARGET_BASIC = 18
  _G.DOTA_UNIT_TARGET_ALL = 0xFFFF
  _G.DOTA_UNIT_TARGET_FLAG_NONE = 0
  _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
  _G.DOTA_ABILITY_BEHAVIOR_NONE = 0
  _G.DOTA_ABILITY_BEHAVIOR_PASSIVE = 2
  _G.DOTA_ABILITY_BEHAVIOR_NO_TARGET = 4
  _G.DOTA_ABILITY_BEHAVIOR_UNIT_TARGET = 8
  _G.DOTA_ABILITY_BEHAVIOR_POINT = 16
  _G.DOTA_ABILITY_BEHAVIOR_AOE = 32
  _G.DOTA_ABILITY_BEHAVIOR_IMMEDIATE = 2048
  _G.DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING = 1073741824
  _G.DOTA_UNIT_ORDER_CAST_TARGET = 5
  _G.FIND_CLOSEST = 1
  _G.FIND_UNITS_EVERYWHERE = -1
  _G.DAMAGE_TYPE_PHYSICAL = 1
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.DAMAGE_TYPE_PURE = 4
  _G.LUA_MODIFIER_MOTION_NONE = 0
  _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
  _G.LUA_MODIFIER_MOTION_VERTICAL = 2
  _G.LUA_MODIFIER_MOTION_BOTH = 3
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.PATTACH_POINT_FOLLOW = 2
  _G.PATTACH_WORLDORIGIN = 3
  _G.PATTACH_CUSTOMORIGIN = 4
  _G.UF_SUCCESS = 0
  _G.UF_FAIL_CUSTOM = 20
  _G.MODIFIER_STATE_STUNNED = 1
  _G.MODIFIER_STATE_ROOTED = 2
  _G.MODIFIER_STATE_DISARMED = 3
  _G.MODIFIER_STATE_SILENCED = 4
  _G.MODIFIER_STATE_NIGHTMARED = 5
  _G.MODIFIER_STATE_TETHERED = 6
  _G.MODIFIER_STATE_MAGIC_IMMUNE = 7
  _G.MODIFIER_STATE_DEBUFF_IMMUNE = 8
  _G.MODIFIER_STATE_UNSLOWABLE = 9
  _G.MODIFIER_STATE_INVULNERABLE = 10
  _G.MODIFIER_STATE_UNSELECTABLE = 11
  _G.MODIFIER_STATE_NO_HEALTH_BAR = 12
  _G.MODIFIER_STATE_INVISIBLE = 13
  _G.MODIFIER_STATE_NO_UNIT_COLLISION = 14
  _G.MODIFIER_STATE_OUT_OF_GAME = 15
  _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 16
  _G.MODIFIER_PROPERTY_VISUAL_Z_DELTA = 101
  _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 102
  _G.MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE = 103
  _G.MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 104
  _G.MODIFIER_PROPERTY_STATUS_RESISTANCE_STACKING = 105
  _G.MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE = 106
  _G.MODIFIER_PROPERTY_MIN_HEALTH = 107
  _G.MODIFIER_PROPERTY_INVISIBILITY_LEVEL = 108
  _G.MODIFIER_PROPERTY_MOVESPEED_LIMIT = 109
  _G.MODIFIER_PROPERTY_EVASION_CONSTANT = 110
  _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 201
  _G.MODIFIER_EVENT_ON_ATTACK_START = 202
  _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 203
  _G.MODIFIER_EVENT_ON_DEATH = 204
  _G.MODIFIER_EVENT_ON_ABILITY_EXECUTED = 205
  _G.MODIFIER_EVENT_ON_HEALTH_GAINED = 206
  _G.MODIFIER_EVENT_ON_MANA_GAINED = 207
  local extraEnums = {
   "MODIFIER_STATE_MUTED", "MODIFIER_STATE_PASSIVES_DISABLED", "MODIFIER_STATE_COMMAND_RESTRICTED",
   "MODIFIER_STATE_ATTACK_IMMUNE", "MODIFIER_STATE_NOT_ON_MINIMAP", "MODIFIER_STATE_TAUNTED",
   "MODIFIER_STATE_UNTARGETABLE",
   "MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL", "MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT",
   "MODIFIER_PROPERTY_ATTACK_RANGE_BONUS", "MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT",
   "MODIFIER_PROPERTY_AVOID_DAMAGE", "MODIFIER_PROPERTY_BASEATTACK_BONUSDAMAGE",
   "MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE", "MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE",
   "MODIFIER_PROPERTY_DAMAGEOUTGOING_PERCENTAGE", "MODIFIER_PROPERTY_DISABLE_HEALING",
   "MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE", "MODIFIER_PROPERTY_HEAL_AMPLIFY_PERCENTAGE_TARGET",
   "MODIFIER_PROPERTY_HEALTH_BONUS", "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT",
   "MODIFIER_PROPERTY_HP_REGEN_AMPLIFY_PERCENTAGE", "MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT",
   "MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT", "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS",
   "MODIFIER_PROPERTY_MAGICAL_RESISTANCE_DIRECT_MODIFICATION", "MODIFIER_PROPERTY_MANA_BONUS",
   "MODIFIER_PROPERTY_MANA_REGEN_CONSTANT", "MODIFIER_PROPERTY_MANACOST_PERCENTAGE_STACKING",
   "MODIFIER_PROPERTY_MISS_PERCENTAGE", "MODIFIER_PROPERTY_MODEL_CHANGE",
   "MODIFIER_PROPERTY_MODEL_SCALE", "MODIFIER_PROPERTY_MOVESPEED_ABSOLUTE",
   "MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT", "MODIFIER_PROPERTY_MOVESPEED_MAX_OVERRIDE",
   "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL", "MODIFIER_PROPERTY_OVERRIDE_ABILITY_SPECIAL_VALUE",
   "MODIFIER_PROPERTY_OVERRIDE_ANIMATION", "MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS",
   "MODIFIER_PROPERTY_PROJECTILE_NAME", "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE",
   "MODIFIER_PROPERTY_STATS_AGILITY_BONUS", "MODIFIER_PROPERTY_STATS_INTELLECT_BONUS",
   "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS", "MODIFIER_PROPERTY_TRANSLATE_ACTIVITY_MODIFIERS",
   "MODIFIER_EVENT_ON_ABILITY_FULLY_CAST", "MODIFIER_EVENT_ON_ATTACK",
   "MODIFIER_EVENT_ON_ATTACK_FAIL", "MODIFIER_EVENT_ON_MODIFIER_ADDED",
   "MODIFIER_EVENT_ON_SPENT_MANA",
  }
  for i, ename in ipairs(extraEnums) do _G[ename] = 300 + i end
  _G.DOTA_DAMAGE_CATEGORY_ATTACK = 1
  _G.ACT_DOTA_FLAIL = 1500
  _G.ACT_DOTA_ATTACK = 1501
  _G.ACT_DOTA_CAST_ABILITY_5 = 1502

  _G.IsServer = function() return serverFlag end
  _G.IsClient = function() return not serverFlag end
  _G.Vector = function(x, y, z) return makeVec(x, y, z) end
  _G.VectorToAngles = function(v)
   return { x = 0, y = math.deg(math.atan2(v.y or 0, v.x or 0)), z = 0 }
  end
  _G.RandomVector = function(len) return makeVec(len or 1, 0, 0) end
  _G.RandomInt = function(a, b) return a end
  _G.RandomFloat = function(a, b) return a end
  _G.RollPercentage = function(p) return p > 0 end
  _G.DoUniqueString = function(p)
   nextThinkId = nextThinkId + 1
   return tostring(p or "u") .. "_" .. nextThinkId
  end
  _G.class = function(base)
   local c = {}
   c.__index = c
   if base then setmetatable(c, { __index = base }) end
   return c
  end
  _G.LinkLuaModifier = function(name, path, motion)
   linkedMods[name] = { path = path, motion = motion }
  end
  _G.EntIndexToHScript = function(idx) return entByIdx[idx] end
  _G.GetGroundPosition = function(pos) return makeVec(pos.x, pos.y, pos.z or 0) end
  _G.GetGroundHeight = function(pos) return pos.z or 0 end
  _G.GridNav = {
   IsTraversable = function() return true end,
   IsBlocked = function() return false end,
   CanFindPath = function() return true end,
  }
  _G.FindClearSpaceForUnit = function(u, pos)
   findClearCalls[#findClearCalls + 1] = { unit = u, pos = makeVec(pos.x, pos.y, pos.z) }
   u._pos = makeVec(pos.x, pos.y, pos.z)
  end
  _G.ScreenShake = function() end
  _G.EmitSoundOn = function() end
  _G.EmitSoundOnLocationWithCaster = function() end
  _G.DoEntFireByInstanceHandle = function() end
  _G.UTIL_Remove = function(e) if e then e._null = true end end
  _G.SpawnEntityFromTableSynchronous = function(cls, kv)
   local idx = nextEntIdx; nextEntIdx = nextEntIdx + 1
   local ent = {
    _idx = idx, _cls = cls, _pos = kv.origin and makeVec(kv.origin.x, kv.origin.y, kv.origin.z) or makeVec(0, 0, 0),
    _null = false,
    IsNull = function(s) return s._null end,
    GetClassname = function(s) return s._cls or "prop_dynamic" end,
    GetAbsOrigin = function(s) return s._pos end,
    SetAbsOrigin = function(s, p) s._pos = makeVec(p.x, p.y, p.z) end,
    SetAngles = function() end,
    GetBoundingMins = function() return makeVec(-10, -10, 0) end,
    GetBoundingMaxs = function() return makeVec(10, 10, 10) end,
    entindex = function(s) return s._idx end,
   }
   entByIdx[idx] = ent
   return ent
  end
  _G.ParticleManager = {
   CreateParticle = function() local id = nextFxId; nextFxId = nextFxId + 1; return id end,
   SetParticleControl = function() end,
   SetParticleControlEnt = function() return true end,
   SetParticleControlForward = function() end,
   DestroyParticle = function() end,
   ReleaseParticleIndex = function() end,
  }
  _G.ProjectileManager = {
   CreateTrackingProjectile = function(_, t) trackingProjs[#trackingProjs + 1] = t; return #trackingProjs end,
   CreateLinearProjectile = function(_, t) linearProjs[#linearProjs + 1] = t; return #linearProjs end,
   DestroyLinearProjectile = function() end,
   ProjectileDodge = function() end,
  }
  local executedOrders = {}
  _G.ExecuteOrderFromTable = function(t) executedOrders[#executedOrders + 1] = t end

  local gameMode = {
   SetContextThink = function(_, name, fn, delay)
    thinks[#thinks + 1] = { name = name, fn = fn, at = now + (delay or 0), done = false }
   end,
  }
  _G.GameRules = {
   GetGameTime = function() return now end,
   IsGamePaused = function() return false end,
   GetGameModeEntity = function() return gameMode end,
  }

  local function advance(dt, step)
   step = step or 0.02
   local target = now + dt
   while now < target - 1e-6 do
    now = math.min(target, now + step)
    local snapshot = {}
    for _, th in ipairs(thinks) do snapshot[#snapshot + 1] = th end
    for _, th in ipairs(snapshot) do
     if not th.done and now >= th.at - 1e-6 then
      local nxt = th.fn()
      if type(nxt) == "number" then
       th.at = now + nxt
      else
       th.done = true
      end
     end
    end
   end
  end

  local function makeMod(parent, caster, ability, name, kv)
   kv = kv or {}
   local m = {
    _name = name,
    _parent = parent,
    _caster = caster,
    _ability = ability,
    _kv = kv,
    _null = false,
    _stacks = 0,
    _created = now,
    _dur = kv.duration or -1,
    _thinkEvery = nil,
    _nextThink = nil,
    IsNull = function(s) return s._null end,
    GetName = function(s) return s._name end,
    GetParent = function(s) return s._parent end,
    GetCaster = function(s) return s._caster end,
    GetAbility = function(s) return s._ability end,
    IsDebuff = function() return true end,
    IsHidden = function() return false end,
    IsPurgable = function() return true end,
    GetStackCount = function(s) return s._stacks end,
    SetStackCount = function(s, n) s._stacks = n end,
    IncrementStackCount = function(s) s._stacks = s._stacks + 1 end,
    GetRemainingTime = function(s)
     if s._dur < 0 then return -1 end
     return math.max(0, s._created + s._dur - now)
    end,
    GetElapsedTime = function(s) return math.max(0, now - s._created) end,
    SetDuration = function(s, d) s._created = now; s._dur = d end,
    StartIntervalThink = function(s, iv) s._thinkEvery = iv; s._nextThink = now + iv end,
    GetVisualZDelta = function() return 180 end,
    ApplyHorizontalMotionController = function() return true end,
    ApplyVerticalMotionController = function() return true end,
    Destroy = function(s)
     if s._null then return end
     s._null = true
     if parent._mods then
      for i = #parent._mods, 1, -1 do
       if parent._mods[i] == s then table.remove(parent._mods, i) end
      end
     end
     if s.OnDestroy then pcall(s.OnDestroy, s) end
    end,
   }
   local cls = _G[name]
   if type(cls) == "table" then
    setmetatable(m, { __index = function(t, k)
     local v = cls[k]
     if v ~= nil then return v end
     return rawget(t, k)
    end })
   end
   return m
  end

  local function makeUnit(unitName, team, pos, opts)
   opts = opts or {}
   local idx = nextEntIdx; nextEntIdx = nextEntIdx + 1
   local u = {
    _idx = idx,
    _unitName = unitName,
    _team = team,
    _pos = pos and makeVec(pos.x, pos.y, pos.z) or makeVec(0, 0, 0),
    _hp = opts.hp or 5000,
    _maxHp = opts.maxHp or 5000,
    _mana = opts.mana or 1000,
    _maxMana = opts.maxMana or 1000,
    _alive = true,
    _null = false,
    _mods = {},
    _abilities = {},
    _fwd = opts.fwd or makeVec(1, 0, 0),
    boss = opts.boss,
    winterBoss = opts.winterBoss,
    winterFoe = opts.winterFoe,
    wc = opts.wc,
    wcCategory = opts.wcCategory,
    wcSparringBot = opts.wcSparringBot,
    wcPractice = opts.wcPractice,
    wcDummy = opts.wcDummy,
    wcGuardianGolem = opts.wcGuardianGolem,
    wcDuelist = opts.wcDuelist,
    captain = opts.captain,
    elite = opts.elite,
    entindex = function(s) return s._idx end,
    IsNull = function(s) return s._null end,
    IsAlive = function(s) return s._alive and not s._null end,
    GetUnitName = function(s) return s._unitName end,
    GetClassname = function() return "npc_dota_creature" end,
    GetTeamNumber = function(s) return s._team end,
    SetTeam = function(s, t) s._team = t end,
    GetAbsOrigin = function(s) return s._pos end,
    SetAbsOrigin = function(s, p) s._pos = makeVec(p.x, p.y, p.z) end,
    GetForwardVector = function(s) return s._fwd end,
    SetForwardVector = function(s, f) s._fwd = makeVec(f.x, f.y, f.z) end,
    GetHealth = function(s) return s._hp end,
    GetMaxHealth = function(s) return s._maxHp end,
    SetHealth = function(s, h) s._hp = math.max(0, math.min(s._maxHp, h)) end,
    GetMana = function(s) return s._mana end,
    GetMaxMana = function(s) return s._maxMana end,
    SetMana = function(s, mn) s._mana = math.max(0, math.min(s._maxMana, mn)) end,
    GiveMana = function(s, d) s._mana = math.min(s._maxMana, s._mana + d) end,
    Heal = function(s, d) s._hp = math.min(s._maxHp, s._hp + d) end,
    IsRealHero = function() return opts.isHero == true end,
    IsIllusion = function() return opts.isIllusion == true end,
    IsAncient = function() return opts.isAncient == true end,
    IsMagicImmune = function() return opts.magicImmune == true end,
    IsBoss = opts.isBossMethod and function() return opts.isBossMethod() end or function() return false end,
    IsStunned = function(s) return s:HasModifier("modifier_stunned") end,
    IsRooted = function(s) return s:HasModifier("modifier_rooted") end,
    IsMoving = function() return opts.moving == true end,
    IsAttackImmune = function() return false end,
    IsChanneling = function() return false end,
    PassivesDisabled = function() return false end,
    HasScepter = function() return opts.scepter == true end,
    HasShard = function() return opts.shard == true end,
    IsCurrentlyHorizontalMotionControlled = function(s) return s._hmc == true end,
    IsCurrentlyVerticalMotionControlled = function(s) return s._vmc == true end,
    RemoveHorizontalMotionController = function() end,
    RemoveVerticalMotionController = function() end,
    Script_GetAttackRange = function() return 600 end,
    GetAverageTrueAttackDamage = function() return 100 end,
    GetIntellect = function() return 100 end,
    GetSecondsPerAttack = function() return 1.0 end,
    GetBaseAttackTime = function() return 1.7 end,
    SetBaseAttackTime = function() end,
    GetAttackTarget = function() return nil end,
    GetCastRangeBonus = function() return 0 end,
    ScriptLookupAttachment = function() return 0 end,
    IsHexed = function() return false end,
    EmitSound = function() end,
    StopSound = function() end,
    Stop = function() end,
    MoveToPosition = function() end,
    MoveToTargetToAttack = function() end,
    StartGesture = function() end,
    FadeGesture = function() end,
    AddNoDraw = function() end,
    RemoveNoDraw = function() end,
    SetHullRadius = function() end,
    SetModelScale = function() end,
    SetAngles = function() end,
    SetCursorCastTarget = function() end,
    PerformAttack = function() end,
    TriggerSpellAbsorb = function() return false end,
    FindAllModifiers = function(s)
     local copy = {}
     for i, m in ipairs(s._mods) do copy[i] = m end
     return copy
    end,
    FindModifierByName = function(s, n)
     for _, m in ipairs(s._mods) do
      if not m._null and m._name == n then return m end
     end
     return nil
    end,
    HasModifier = function(s, n) return s:FindModifierByName(n) ~= nil end,
    RemoveModifierByName = function(s, n)
     for i = #s._mods, 1, -1 do
      if s._mods[i]._name == n then s._mods[i]:Destroy() end
     end
    end,
    AddNewModifier = function(s, caster, ability, name, kv)
     -- Simulate engine SetModifierGainedFilter if installed (unless bypassed for Layer 2 safety-net tests)
     if activeFilter and not opts.bypassFilter then
      local ft = {
       name_const = name,
       entindex_parent_const = s._idx,
       entindex_caster_const = caster and caster._idx or -1,
       entindex_ability_const = ability and ability._idx or -1,
      }
      if activeFilter(nil, ft) == false then
       return nil
      end
     end
     local existing = s:FindModifierByName(name)
     if existing then
      if kv and kv.duration then existing:SetDuration(kv.duration) end
      return existing
     end
     local m = makeMod(s, caster, ability, name, kv)
     s._mods[#s._mods + 1] = m
     if m.OnCreated then pcall(m.OnCreated, m, kv or {}) end
     return m
    end,
    AddRawModifierNoFilter = function(s, caster, ability, name, kv)
     local m = makeMod(s, caster, ability, name, kv)
     s._mods[#s._mods + 1] = m
     if m.OnCreated then pcall(m.OnCreated, m, kv or {}) end
     return m
    end,
    FindAbilityByName = function(s, name) return s._abilities[name] end,
    AddAbility = function(s, name)
     local ab = s._abilities[name]
     if ab then return ab end
     ab = {
      _name = name, _lvl = 1, _cd = 0, _hidden = false, _active = true, _caster = s, _idx = nextEntIdx,
      GetAbilityName = function(a) return a._name end,
      GetLevel = function(a) return a._lvl end,
      SetLevel = function(a, l) a._lvl = l end,
      GetCaster = function(a) return a._caster end,
      GetCursorPosition = function(a) return a._cursorPos or s._pos end,
      GetCursorTarget = function(a) return a._cursorTarget end,
      GetDuration = function() return 3.0 end,
      GetCooldownTimeRemaining = function(a) return a._cd end,
      StartCooldown = function(a, d) a._cd = d end,
      EndCooldown = function(a) a._cd = 0 end,
      IsFullyCastable = function(a) return a._cd <= 0 end,
      SetHidden = function(a, h) a._hidden = h end,
      SetActivated = function(a, act) a._active = act end,
      IsNull = function() return false end,
      IsItem = function() return false end,
      entindex = function(a) return a._idx end,
      GetSpecialValueFor = function(a, key)
       return (a._specials and a._specials[key]) or 0
      end,
     }
     nextEntIdx = nextEntIdx + 1
     entByIdx[ab._idx] = ab
     s._abilities[name] = ab
     return ab
    end,
    SwapAbilities = function() end,
   }
   entByIdx[idx] = u
   allUnits[#allUnits + 1] = u
   return u
  end

  _G.FindUnitsInRadius = function(team, pos, cache, radius, teamFilter, typeFilter, flags)
   local res = {}
   for _, u in ipairs(allUnits) do
    if u:IsAlive() then
     local teamOk = (teamFilter == DOTA_UNIT_TARGET_TEAM_BOTH)
      or (teamFilter == DOTA_UNIT_TARGET_TEAM_ENEMY and u:GetTeamNumber() ~= team)
      or (teamFilter == DOTA_UNIT_TARGET_TEAM_FRIENDLY and u:GetTeamNumber() == team)
     if teamOk then
      local distOk = (radius == FIND_UNITS_EVERYWHERE) or ((u:GetAbsOrigin() - pos):Length2D() <= radius)
      if distOk then res[#res + 1] = u end
     end
    end
   end
   return res
  end
  _G.FindUnitsInLine = function(team, a, b, cache, width, teamFilter)
   local res = {}
   local ab = b - a
   local len = ab:Length2D()
   local dir = len > 1e-4 and ab:Normalized() or makeVec(1, 0, 0)
   for _, u in ipairs(allUnits) do
    if u:IsAlive() and (teamFilter == DOTA_UNIT_TARGET_TEAM_BOTH or u:GetTeamNumber() ~= team) then
     local ap = u:GetAbsOrigin() - a
     local proj = ap:Dot(dir)
     local perp = math.abs(ap.x * dir.y - ap.y * dir.x)
     if proj >= -width and proj <= len + width and perp <= width + 40 then
      res[#res + 1] = u
     end
    end
   end
   return res
  end
  _G.ApplyDamage = function(t)
   damageLog[#damageLog + 1] = {
    victim = t.victim, attacker = t.attacker, ability = t.ability,
    damage = t.damage, damage_type = t.damage_type,
   }
   if t.victim and t.victim.SetHealth then
    t.victim:SetHealth(t.victim:GetHealth() - (t.damage or 0))
   end
   return t.damage or 0
  end
  _G.CreateUnitByName = function(unitName, pos, _, _, _, team)
   return makeUnit(unitName, team or DOTA_TEAM_BADGUYS, pos, { winterFoe = (team == DOTA_TEAM_BADGUYS) })
  end

  local function damageTo(unit, fromIdx)
   local sum = 0
   for i = (fromIdx or 1), #damageLog do
    if damageLog[i].victim == unit then sum = sum + (damageLog[i].damage or 0) end
   end
   return sum
  end

  -- Load real production modules
  local BossImmunity = require("winter.boss_immunity")
  require("winter.modifier_wc_boss_cc_immune")
  local X = require("winter.pack_common")

  -- =========================================================================
  -- 1. Classification across ALL 8 raid boss names, exclusions, sparring bot, mirror copies
  -- =========================================================================
  local raidBossNames = {
   "npc_winter_ogre_brute",
   "npc_winter_ogre_frostmage",
   "npc_winter_treant_boss",
   "npc_winter_elder_titan_boss",
   "npc_winter_aa_boss",
   "npc_winter_jakiro_boss",
   "npc_winter_enigma_boss",
   "npc_winter_razor_boss",
  }
  for _, name in ipairs(raidBossNames) do
   local b = makeUnit(name, DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { winterFoe = true })
   assert(BossImmunity.classifyUnit(b) == "raid_boss", "Expected raid_boss for " .. name)
   assert(BossImmunity.isBoss(b) == true, "Expected isBoss=true for " .. name)
   assert(X.isBoss(b) == true, "Expected pack_common X.isBoss=true for " .. name)
   assert(BossImmunity.apply(b) == true, "Expected apply()=true on first call for " .. name)
   assert(b:HasModifier("modifier_wc_boss_cc_immune"), "Missing modifier_wc_boss_cc_immune on " .. name)
   assert(BossImmunity.apply(b) == false, "Expected apply() idempotency for " .. name)
  end

  -- Flag-based bosses (winterBoss, wcCategory="boss", IsBoss()==true)
  assert(BossImmunity.isBoss(makeUnit("npc_custom_1", DOTA_TEAM_BADGUYS, makeVec(), { winterBoss = true })) == true)
  assert(BossImmunity.isBoss(makeUnit("npc_custom_2", DOTA_TEAM_BADGUYS, makeVec(), { wcCategory = "boss" })) == true)
  assert(BossImmunity.isBoss(makeUnit("npc_custom_3", DOTA_TEAM_BADGUYS, makeVec(), { isBossMethod = function() return true end })) == true)

  -- Excluded non-bosses (even if accidentally tagged boss=true!)
  local excludedNames = {
   "npc_winter_treant_ent",
   "npc_winter_enchanted_tree",
   "npc_winter_et_spirit",
   "npc_winter_aa_snowman",
   "npc_winter_enigma_eidolon",
   "npc_winter_enigma_greater_eidolon",
   "npc_winter_razor_generator",
   "npc_winter_greevil",
   "npc_winter_old_year",
  }
  for _, name in ipairs(excludedNames) do
   local u = makeUnit(name, DOTA_TEAM_BADGUYS, makeVec(), { winterFoe = true, boss = true })
   assert(BossImmunity.isBoss(u) == false, "Non-boss MUST NOT get boss immunity: " .. name)
   assert(BossImmunity.apply(u) == false, "apply() MUST refuse " .. name)
  end

  -- CRITICAL: duels.lua sparring bot spawned via Mirror.spawnCopyEntity (boss=true + wc="mirror_copy" + wcSparringBot=true)
  local sparring = makeUnit("npc_dota_hero_sven", DOTA_TEAM_BADGUYS, makeVec(), {
   winterFoe = true, boss = true, wc = "mirror_copy", wcSparringBot = true, isHero = true,
  })
  assert(BossImmunity.classifyUnit(sparring) == "sparring_bot", "Sparring bot misclassified")
  assert(BossImmunity.isBoss(sparring) == false, "Sparring bot MUST NEVER be boss")

  -- Practice dummy, wcDummy, guardian golem, duelist, ordinary creep
  assert(BossImmunity.isBoss(makeUnit("npc_wc_practice", DOTA_TEAM_BADGUYS, makeVec(), { boss = true, wcPractice = true })) == false)
  assert(BossImmunity.isBoss(makeUnit("npc_dota_target_dummy", DOTA_TEAM_BADGUYS, makeVec(), { boss = true, wcDummy = true })) == false)
  assert(BossImmunity.isBoss(makeUnit("npc_wc_golem", DOTA_TEAM_GOODGUYS, makeVec(), { boss = true, wcGuardianGolem = true })) == false)
  assert(BossImmunity.isBoss(makeUnit("npc_dota_hero_axe", DOTA_TEAM_BADGUYS, makeVec(), { isHero = true, wcDuelist = true })) == false)
  assert(BossImmunity.isBoss(makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(), { winterFoe = true })) == false)
  assert(BossImmunity.isBoss(nil) == false)

  -- Final Mirror Copy classification + single-line toggle check
  local mirror = makeUnit("npc_dota_hero_pudge", DOTA_TEAM_BADGUYS, makeVec(), {
   winterFoe = true, boss = true, wc = "mirror_copy", isHero = true,
  })
  assert(BossImmunity.INCLUDE_MIRROR_COPIES == false, "INCLUDE_MIRROR_COPIES default must be false")
  assert(BossImmunity.classifyUnit(mirror) == "mirror_copy", "Mirror copy must classify distinctly")
  assert(BossImmunity.isBoss(mirror) == false, "Mirror copy must NOT be boss when flag=false")
  BossImmunity.INCLUDE_MIRROR_COPIES = true
  assert(BossImmunity.isBoss(mirror) == true, "Mirror copy MUST be boss when flag=true")
  assert(BossImmunity.isBoss(sparring) == false, "Sparring bot MUST remain non-boss even if flag=true")
  BossImmunity.INCLUDE_MIRROR_COPIES = false

  -- =========================================================================
  -- 2. Layer 1 filter + Io Empathy ordering + Layer 2 sweepHostileCC on ALL CC categories
  -- =========================================================================
  local hero = makeUnit("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  local testBoss = makeUnit("npc_winter_enigma_boss", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true, boss = true })
  BossImmunity.apply(testBoss)
  local testCreep = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  local frostmageAlly = makeUnit("npc_winter_ogre_frostmage", DOTA_TEAM_BADGUYS, makeVec(200, 0, 0), { winterFoe = true, boss = true })

  -- Verify filter order: Pass 1 BossImmunity runs BEFORE Pass 2 Io Empathy
  local ioCalls = 0
  activeFilter = function(_, ft)
   if BossImmunity.filterModifierGained(ft) == false then return false end
   ioCalls = ioCalls + 1
   return true
  end

  local blockedCount = 0
  for modName in pairs(BossImmunity.BLOCKED_MODIFIERS) do
   blockedCount = blockedCount + 1
   local ioBefore = ioCalls
   local gained = testBoss:AddNewModifier(hero, nil, modName, { duration = 2.0 })
   assert(gained == nil, "Layer 1 filter failed to block " .. modName .. " on boss")
   assert(ioCalls == ioBefore, "Io Empathy ran despite BossImmunity blocking " .. modName)
   -- Layer 2 runtime sweep safety net (aura bypass simulation)
   testBoss:AddRawModifierNoFilter(hero, nil, modName, { duration = 2.0 })
   assert(testBoss:HasModifier(modName), "Raw modifier should exist before sweep: " .. modName)
   local swept = BossImmunity.sweepHostileCC(testBoss)
   assert(swept == 1 and not testBoss:HasModifier(modName), "Layer 2 sweep failed to remove " .. modName)
  end
  assert(blockedCount >= 110, "Expected expanded BLOCKED_MODIFIERS coverage, got " .. blockedCount)

  -- Pattern-matched unknown hostile CC modifiers
  for _, patMod in ipairs({
   "modifier_custom_boss_stun",
   "modifier_evil_fear_wave",
   "modifier_foo_knockback_test",
   "modifier_new_root_trap",
   "modifier_custom_silence",
   "modifier_custom_silence_debuff",
   "modifier_custom_silenced",
  }) do
   assert(testBoss:AddNewModifier(hero, nil, patMod, { duration = 2.0 }) == nil, "Pattern failed to block " .. patMod)
   testBoss:AddRawModifierNoFilter(hero, nil, patMod, { duration = 2.0 })
   assert(BossImmunity.sweepHostileCC(testBoss) == 1, "Sweep failed pattern mod " .. patMod)
  end

  -- Red-Team Review MAJOR #1: nil / -1 / destroyed caster MUST NOT fail open in Layer 1 or Layer 2.
  -- Avoid ipairs({ nil, -1 }) because Lua 5.1 stops ipairs at index 1 when t[1] == nil.
  local badCasterCases = { { idx = nil, label = "nil" }, { idx = -1, label = "-1" } }
  local badCasterChecked = 0
  for _, case in ipairs(badCasterCases) do
   badCasterChecked = badCasterChecked + 1
   local badCasterIdx, label = case.idx, case.label
   assert(BossImmunity.filterModifierGained({
    name_const = "modifier_faceless_void_chronosphere_freeze",
    entindex_parent_const = testBoss._idx,
    entindex_caster_const = badCasterIdx,
   }) == false, "Layer 1 failed open on chronosphere freeze with caster=" .. label)
   assert(BossImmunity.filterModifierGained({
    name_const = "modifier_stunned",
    entindex_parent_const = testBoss._idx,
    entindex_caster_const = badCasterIdx,
   }) == false, "Layer 1 failed open on stun with caster=" .. label)
   assert(BossImmunity.filterModifierGained({
    name_const = "modifier_wc_aa_boss_disarm",
    entindex_parent_const = testBoss._idx,
    entindex_caster_const = badCasterIdx,
   }) == true, "Layer 1 blocked BOSS_SELF_STATE_MODIFIERS with caster=" .. label)
   assert(BossImmunity.filterModifierGained({
    name_const = "modifier_silencer_arcane_curse",
    entindex_parent_const = testBoss._idx,
    entindex_caster_const = badCasterIdx,
   }) == true, "Layer 1 blocked ALLOWED_NON_CC_MODIFIERS with caster=" .. label)
  end
  assert(badCasterChecked == 2, "Expected 2 bad-caster cases executed, got " .. tostring(badCasterChecked))

  -- Layer 2 sweep with destroyed/null caster + Minor #5 pcall isolation when a mod:Destroy() throws.
  local deadCaster = makeUnit("npc_dota_hero_enigma", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  deadCaster._null = true
  testBoss:AddRawModifierNoFilter(deadCaster, nil, "modifier_enigma_black_hole_pull", { duration = 4.0 })
  assert(BossImmunity.sweepHostileCC(testBoss) == 1 and not testBoss:HasModifier("modifier_enigma_black_hole_pull"),
   "Layer 2 sweep failed open on destroyed caster for black_hole_pull")
  local secondHostile = testBoss:AddRawModifierNoFilter(nil, nil, "modifier_stunned", { duration = 2.0 })
  local throwingHostile = testBoss:AddRawModifierNoFilter(nil, nil, "modifier_enigma_black_hole_pull", { duration = 4.0 })
  throwingHostile.Destroy = function() error("simulated modifier Destroy error") end
  local sweptAfterThrow = BossImmunity.sweepHostileCC(testBoss)
  assert(sweptAfterThrow == 1 and not testBoss:HasModifier("modifier_stunned"),
   "Layer 2 sweep aborted after throwing mod:Destroy()")
  -- Clean up throwing mod directly so subsequent sweep assertions start clean.
  for i = #testBoss._mods, 1, -1 do
   if testBoss._mods[i] == throwingHostile then table.remove(testBoss._mods, i) end
  end

  -- Red-Team Review MAJOR #3: explicit spot-checks for item CC, modifier_wc_rage, and native disables.
  for _, reqBlocked in ipairs({
   "modifier_item_bloodthorn_debuff",
   "modifier_item_rod_of_atos_debuff",
   "modifier_item_nullifier_mute",
   "modifier_wc_rage",
   "modifier_enigma_malefice",
   "modifier_puck_dream_coil",
   "modifier_silencer_last_word_disarm",
  }) do
   assert(BossImmunity.BLOCKED_MODIFIERS[reqBlocked] == true, "Missing from BLOCKED_MODIFIERS: " .. reqBlocked)
   assert(testBoss:AddNewModifier(hero, nil, reqBlocked, { duration = 2.0 }) == nil, "Failed to block " .. reqBlocked)
  end

  -- Red-Team Review MAJOR #4: safe suffixes (_aura / _damage / _slow) MUST NOT override BLOCKED_TOKENS.
  for _, maskedCC in ipairs({
   "modifier_enigma_black_hole_pull_aura",
   "modifier_custom_stun_damage",
   "modifier_custom_fear_aura",
   "modifier_custom_boss_stun_slow",
  }) do
   assert(testBoss:AddNewModifier(hero, nil, maskedCC, { duration = 2.0 }) == nil,
    "Suffix heuristic wrongly bypassed BLOCKED_TOKENS for " .. maskedCC)
   testBoss:AddRawModifierNoFilter(hero, nil, maskedCC, { duration = 2.0 })
   assert(BossImmunity.sweepHostileCC(testBoss) == 1, "Sweep failed masked CC " .. maskedCC)
  end

  -- Normal creeps and sparring bots STILL receive hostile CC!
  assert(testCreep:AddNewModifier(hero, nil, "modifier_stunned", { duration = 1.0 }) ~= nil, "Normal creep must get stunned")
  assert(sparring:AddNewModifier(hero, nil, "modifier_stunned", { duration = 1.0 }) ~= nil, "Sparring bot must get stunned")
  assert(testCreep:AddNewModifier(hero, nil, "modifier_silencer_global_silence", { duration = 2.0 }) ~= nil, "Normal creep must get silenced")
  testCreep:RemoveModifierByName("modifier_stunned")
  testCreep:RemoveModifierByName("modifier_silencer_global_silence")

  -- =========================================================================
  -- 3. ALL non-CC effects preserved + NO magic/debuff/slow immunity in modifier state
  -- =========================================================================
  local ccMod = testBoss:FindModifierByName("modifier_wc_boss_cc_immune")
  assert(ccMod, "Boss must hold modifier_wc_boss_cc_immune")
  local st = ccMod:CheckState()
  assert(not st[MODIFIER_STATE_MAGIC_IMMUNE], "Boss CC modifier MUST NOT grant MAGIC_IMMUNE")
  assert(not st[MODIFIER_STATE_DEBUFF_IMMUNE], "Boss CC modifier MUST NOT grant DEBUFF_IMMUNE")
  assert(not st[MODIFIER_STATE_UNSLOWABLE], "Boss CC modifier MUST NOT grant UNSLOWABLE")

  for allowedName in pairs(BossImmunity.ALLOWED_NON_CC_MODIFIERS) do
   local m = testBoss:AddNewModifier(hero, nil, allowedName, { duration = 4.0 })
   assert(m ~= nil, "Allowed non-CC modifier was wrongly blocked: " .. allowedName)
  end
  -- Red-Team Review MAJOR #2: Silencer non-CC debuffs (including uncatalogued modifier_silencer_*) MUST pass
  -- filter & sweep without false-positive on "silence", while Global Silence / Last Word Disarm / mute stay blocked.
  for _, silAllowed in ipairs({
   "modifier_silencer_int_steal",
   "modifier_silencer_brain_drain",
   "modifier_silencer_glaives_of_wisdom_debuff",
   "modifier_silencer_custom_debuff",
   "modifier_silencer_custom_curse",
   "modifier_custom_armor_debuff_dmg",
  }) do
   assert(testBoss:AddNewModifier(hero, nil, silAllowed, { duration = 4.0 }) ~= nil, "Non-CC debuff wrongly blocked: " .. silAllowed)
  end
  for _, silBlocked in ipairs({
   "modifier_silencer_global_silence",
   "modifier_silencer_last_word_disarm",
   "modifier_winter_mute",
  }) do
   assert(testBoss:AddNewModifier(hero, nil, silBlocked, { duration = 4.0 }) == nil, "Silencer CC wrongly allowed: " .. silBlocked)
  end
  assert(BossImmunity.sweepHostileCC(testBoss) == 0, "sweepHostileCC must NEVER strip allowed non-CC debuffs")

  -- =========================================================================
  -- 5. Boss self-states & same-team buffs preserved through filter & sweep
  -- =========================================================================
  local selfMods = {
   "modifier_wc_aa_boss_disarm",
   "modifier_wc_ogre_action_lock",
   "modifier_wc_ogre_channel",
   "modifier_wc_et_cast_lock",
   "modifier_wc_et_return",
   "modifier_wc_treant_guise",
   "modifier_wc_treant_living_armor",
  }
  for _, sm in ipairs(selfMods) do
   local m = testBoss:AddNewModifier(testBoss, nil, sm, { duration = 5.0 })
   assert(m ~= nil, "Self modifier was wrongly blocked: " .. sm)
  end
  -- Same-team ally buff (ogre_frostmage -> boss)
  assert(testBoss:AddNewModifier(frostmageAlly, nil, "modifier_wc_ogre_frost_shield", { duration = 5.0 }) ~= nil, "Same-team boss shield blocked")
  assert(BossImmunity.sweepHostileCC(testBoss) == 0, "sweepHostileCC must NEVER strip self/same-team boss modifiers")
  assert(testBoss:HasModifier("modifier_wc_boss_cc_immune"), "modifier_wc_boss_cc_immune must survive sweep")

  -- =========================================================================
  -- 4. Hero / Gift / Ability Callsite Behavioral Checks (with filter OFF to prove Layer 3!)
  -- =========================================================================
  activeFilter = nil -- Disable Layer 1 so Layer 3 callsites MUST protect bosses independently!

  -- 4a. pack_common X.area, X.lock, X.arc, X.ordinary
  local b1 = makeUnit("npc_winter_jakiro_boss", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { winterFoe = true })
  local c1 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(10, 0, 0), { winterFoe = true })
  assert(X.ordinary(b1) == false and X.ordinary(c1) == true)
  local svenAb = hero:AddAbility("sven_storm_bolt")
  local dmgIdx = #damageLog + 1
  X.area(hero, svenAb, makeVec(0, 0, 0), 300, 250, 1.5)
  assert(damageTo(b1, dmgIdx) == 250 and not b1:HasModifier("modifier_stunned"), "X.area: boss takes dmg, 0 stun")
  assert(damageTo(c1, dmgIdx) == 250 and c1:HasModifier("modifier_stunned"), "X.area: creep takes dmg & stun")
  assert(X.lock(hero, svenAb, b1, 1.0) == nil, "X.lock must skip boss")
  assert(X.arc(hero, svenAb, b1, makeVec(300, 0, 0), 0.5, 100, function() end) == false, "X.arc must skip boss")
  c1:RemoveModifierByName("modifier_stunned")

  -- Reset active units list to isolated arena for hero-specific checks
  local function isolate(list)
   allUnits = {}
   for _, u in ipairs(list) do allUnits[#allUnits + 1] = u end
  end

  -- 4b. Brewmaster Cyclic R (Earth Boulder, Storm Tornado, Void Pull)
  local BrewCyclic = require("winter.brewmaster_cyclic")
  local brew = makeUnit("npc_dota_hero_brewmaster", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true, scepter = true })
  local b2 = makeUnit("npc_winter_razor_boss", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  local c2 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(110, 0, 0), { winterFoe = true })
  isolate({ brew, b2, c2 })
  local earthAb = brew:AddAbility("wc_brew_earth_boulder")
  setmetatable(earthAb, { __index = wc_brew_earth_boulder })
  dmgIdx = #damageLog + 1
  earthAb:OnProjectileHit(b2, makeVec(100, 0, 0))
  assert(damageTo(b2, dmgIdx) > 0 and not b2:HasModifier("modifier_stunned"), "Earth Boulder: boss takes dmg, 0 stun")
  assert(damageTo(c2, dmgIdx) > 0 and c2:HasModifier("modifier_stunned"), "Earth Boulder: creep takes dmg & stun")
  local stormAb = brew:AddAbility("wc_brew_storm_tornado")
  setmetatable(stormAb, { __index = wc_brew_storm_tornado })
  stormAb._stormCastSeq = 1; stormAb._stormHitMap = {}
  dmgIdx = #damageLog + 1
  stormAb:OnProjectileHit(b2, b2:GetAbsOrigin())
  stormAb:OnProjectileHit(c2, c2:GetAbsOrigin())
  assert(damageTo(b2, dmgIdx) > 0 and not b2:HasModifier("modifier_wc_brew_storm_cyclone"), "Tornado: boss takes dmg, 0 cyclone")
  assert(c2:HasModifier("modifier_wc_brew_storm_cyclone"), "Tornado: creep gets cycloned")
  c2:RemoveModifierByName("modifier_wc_brew_storm_cyclone")
  local voidAb = brew:AddAbility("wc_brew_void_pull")
  setmetatable(voidAb, { __index = wc_brew_void_pull })
  voidAb._cursorPos = makeVec(100, 0, 0)
  dmgIdx = #damageLog + 1
  voidAb:OnSpellStart()
  assert(damageTo(b2, dmgIdx) > 0 and not b2:HasModifier("modifier_wc_brew_void_pull"), "Void Pull: boss takes dmg, 0 pull")
  assert(damageTo(c2, dmgIdx) > 0 and c2:HasModifier("modifier_wc_brew_void_pull"), "Void Pull: creep gets pulled")
  c2:RemoveModifierByName("modifier_wc_brew_void_pull")

  -- 4c. Roster modules (Silencer modes, Brewmaster clap/roll5/6, Batrider Flamebreak + Boss Reverse Lasso,
  --     Rubick lift, Puck Dream Coil + shiftcoil, Bane nightmare/mistake/bossOrder, Earth Spirit, Sven, Techies, Drow, Pudge)
  local Roster = require("winter.roster")
  local Gifts = require("winter.gifts")
  local bat = makeUnit("npc_dota_hero_batrider", DOTA_TEAM_GOODGUYS, makeVec(120, 0, 0), { isHero = true })
  local b3 = makeUnit("npc_winter_aa_boss", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { winterFoe = true })
  local c3 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(50, 0, 0), { winterFoe = true })
  isolate({ bat, b3, c3 })

  -- Batrider Flamebreak preserves damage, burn, oil ignition, NO X.arc knockback on boss!
  local fb = bat:AddAbility("batrider_flamebreak")
  fb._specials = {
   explosion_radius = 400, damage_impact = 180, damage_duration = 4, damage_per_second = 40,
   knockback_distance = 300, knockback_duration = 0.4, knockback_height = 90,
  }
  local batMod = { h = bat, oil = { { p = makeVec(0, 0, 0), r = 300, fire = false, dead = false, epoch = X.epoch, flames = {} } } }
  dmgIdx = #damageLog + 1
  Roster.modules.batrider.explode(batMod, bat, fb, makeVec(0, 0, 0))
  assert(damageTo(b3, dmgIdx) == 180, "Flamebreak must damage boss")
  assert(b3:HasModifier("modifier_wc_bat_burn"), "Flamebreak must apply burn to boss")
  assert(batMod.oil[1].fire == true, "Flamebreak must ignite oil pool")
  assert(not b3:HasModifier("modifier_wc_flight"), "Flamebreak MUST NOT arc/knockback boss")
  assert(c3:HasModifier("modifier_wc_flight"), "Flamebreak must arc/knockback normal creep")
  c3:RemoveModifierByName("modifier_wc_flight")

  -- Batrider Reverse Lasso STILL works on boss!
  local lasso = bat:AddAbility("batrider_flaming_lasso")
  lasso._specials = { damage = 100 }
  local b3Pos0 = b3:GetAbsOrigin()
  batMod.lassos = {}
  assert(Roster.modules.batrider.startBossReverseLasso(batMod, bat, lasso, b3) == true, "Boss Reverse Lasso must still start")
  assert(bat:HasModifier("modifier_wc_lasso_reverse_orbit"), "Batrider must orbit boss")
  local lassoRec = next(batMod.lassos)
  assert(lassoRec and lassoRec.isBoss == true)
  -- Tick periodic damage + verify boss never moves
  dmgIdx = #damageLog + 1
  if lassoRec.orbitMod.onTick then lassoRec.orbitMod.onTick() end
  assert(damageTo(b3, dmgIdx) == 50, "Boss Reverse Lasso periodic damage must apply")
  assert((b3:GetAbsOrigin() - b3Pos0):Length2D() == 0, "Boss must NEVER move during Reverse Lasso")
  -- Landing Flamebreak after tangential throw damages boss without knocking boss back
  dmgIdx = #damageLog + 1
  assert(Roster.modules.batrider.onBossThrowLand(batMod, bat, makeVec(0, 0, 0)) == true)
  assert(damageTo(b3, dmgIdx) == 180 and not b3:HasModifier("modifier_wc_flight"), "Lasso landing Flamebreak damages boss without arc")
  if lassoRec.orbitMod then lassoRec.orbitMod:Destroy() end

  -- Brewmaster Thunder Clap + B.land roll 5 & roll 6
  local clapAb = brew:AddAbility("brewmaster_thunder_clap")
  isolate({ brew, b3, c3 })
  dmgIdx = #damageLog + 1
  local bm = { kind = "brewmaster", h = brew, on = { 1, 1, 1, 1 }, roll = 5 }
  Roster.modules.brewmaster.land(bm, { attacker = brew, target = b3, damage = 100 }, brew, bm.on)
  assert(not b3:HasModifier("modifier_stunned"), "Brew roll 5 must NOT stun boss")
  Roster.modules.brewmaster.land(bm, { attacker = brew, target = c3, damage = 100 }, brew, bm.on)
  assert(c3:HasModifier("modifier_stunned"), "Brew roll 5 must stun creep")
  c3:RemoveModifierByName("modifier_stunned")
  bm.roll = 6
  Roster.modules.brewmaster.land(bm, { attacker = brew, target = b3, damage = 100 }, brew, bm.on)
  assert(not b3:HasModifier("modifier_knockback"), "Brew roll 6 must NOT knockback boss")
  local function attachGiftMod(heroUnit, kind, extra)
   local m = heroUnit:AddRawModifierNoFilter(heroUnit, nil, "modifier_winter_gifts", {})
   m.kind = kind
   m.h = heroUnit
   m.on = { 1, 1, 1, 1 }
   m.words = {}
   m.buff = {}
   m.has = function(s, k, idx) return k == s.kind and s.on[idx] == 1 end
   if extra then for k, v in pairs(extra) do m[k] = v end end
   return m
  end

  -- Test Thunder Clap bonus damage & launch guard directly
  b3:SetAbsOrigin(makeVec(50, 0, 0))
  brew:SetAbsOrigin(makeVec(0, 0, 0))
  c3:SetAbsOrigin(makeVec(60, 0, 0))
  dmgIdx = #damageLog + 1
  local clapMod = attachGiftMod(brew, "brewmaster", { roll = 5 })
  local clapAb = brew:AddAbility("wc_clap")
  local clapOrig = brew:AddAbility("brewmaster_thunder_clap")
  clapOrig._specials = { radius = 400 }
  _G.wc_clap.OnSpellStart(clapAb)
  assert(damageTo(b3, dmgIdx) > 0 and not b3:HasModifier("modifier_wc_walrus_launch"), "Thunder Clap: boss takes dmg, 0 launch")
  assert(c3:HasModifier("modifier_wc_walrus_launch"), "Thunder Clap: creep launches")

  -- Silencer: M:word, Global Silence Gift 4, wc_vow, Silent Army (Arcane Curse passes!)
  local sil = makeUnit("npc_dota_hero_silencer", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true, moving = true })
  local silCurse = sil:AddAbility("silencer_arcane_curse")
  local silGlaive = sil:AddAbility("silencer_glaives_of_wisdom")
  silGlaive._specials = { intellect_damage_pct = 50, bounce_range = 500, bounce_count = 0 }
  local silGlobal = sil:AddAbility("silencer_global_silence")
  silGlobal._specials = { tooltip_duration = 5, duration = 5 }
  local silWord = sil:AddAbility("silencer_last_word")
  local b4 = makeUnit("npc_winter_elder_titan_boss", DOTA_TEAM_BADGUYS, makeVec(80, 0, 0), { winterFoe = true })
  local c4 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(90, 0, 0), { winterFoe = true })
  isolate({ sil, b4, c4 })
  -- Arcane Curse passes even with Layer 1 filter ON!
  activeFilter = function(_, ft) return BossImmunity.filterModifierGained(ft) end
  assert(b4:AddNewModifier(sil, silCurse, "modifier_silencer_arcane_curse", { duration = 6.0 }) ~= nil, "Arcane Curse MUST pass on boss")
  assert(b4:AddNewModifier(sil, silGlobal, "modifier_silencer_global_silence", { duration = 5.0 }) == nil, "Global Silence MUST be blocked on boss")
  assert(b4:AddNewModifier(sil, silGlobal, "modifier_winter_mute", { duration = 5.0 }) == nil, "modifier_winter_mute MUST be blocked on boss")
  activeFilter = nil -- Back to OFF to verify Layer 3!
  local silMod = setmetatable({
   kind = "silencer", h = sil, on = { 1, 1, 1, 1 }, words = {}, buff = {},
   has = function(s, k, idx) return k == "silencer" and s.on[idx] == 1 end,
  }, { __index = modifier_winter_gifts })
  silMod:word(b4, silWord, {})
  assert(not b4:HasModifier("modifier_silence") and silMod.words[b4] ~= nil, "Last Word skips silence on boss, preserves damage record")
  silMod:word(c4, silWord, {})
  assert(c4:HasModifier("modifier_silence"), "Last Word silences normal creep")
  -- Global Silence Gift 4
  silMod:OnAbilityExecuted({ unit = sil, ability = silGlobal })
  assert(not b4:HasModifier("modifier_winter_mute"), "Global Silence Gift 4 must NOT mute boss")
  assert(c4:HasModifier("modifier_winter_mute"), "Global Silence Gift 4 must mute normal creep")
  -- wc_vow deals pure dmg without muting boss
  silMod.vow = true
  dmgIdx = #damageLog + 1
  Roster.modules.silencer.land(silMod, { attacker = sil, target = b4 }, sil, silMod.on)
  assert(damageTo(b4, dmgIdx) == 50 and not b4:HasModifier("modifier_winter_mute"), "wc_vow: boss takes pure dmg, 0 mute")
  -- Silent Army ignores boss even if raw mute somehow present
  b4:AddRawModifierNoFilter(sil, silGlobal, "modifier_winter_mute", { duration = 3 })
  silMod.moveP = makeVec(-50, 0, 0)
  Roster.modules.silencer.tick(silMod, {}, sil, silMod.on)
  assert(not (silMod.army and silMod.army[b4]), "Silent Army MUST ignore boss")
  b4:RemoveModifierByName("modifier_winter_mute")

  -- Techies Tazer: damage preserved, disarm skipped on boss
  local tech = makeUnit("npc_dota_hero_techies", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  local tz = tech:AddAbility("wc_techies_reactive_tazer")
  tz._cursorTarget = tech
  local tzOrig = tech:AddAbility("techies_reactive_tazer")
  tzOrig._specials = { disarm_duration = 2.0, bonus_movespeed = 20, explosion_radius = 400 }
  local Tech = require("winter.pack_tech")
  local b5 = makeUnit("npc_winter_ogre_brute", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  local c5 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  isolate({ tech, b5, c5 })
  dmgIdx = #damageLog + 1
  Tech.tazer(tz)
  advance(2.5, 0.05)
  assert(damageTo(b5, dmgIdx) > 0 and not b5:HasModifier("modifier_disarmed"), "Techies Tazer: boss takes dmg, 0 disarm")
  assert(damageTo(c5, dmgIdx) > 0 and c5:HasModifier("modifier_disarmed"), "Techies Tazer: creep gets disarmed")

  -- Drow Ranger Frost Arrows 3-stack (no modifier_wc_bite_ice on boss, slow kept!) & Gust wall (no FindClearSpaceForUnit on boss!)
  local drow = makeUnit("npc_dota_hero_drow_ranger", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  local fa = drow:AddAbility("drow_ranger_frost_arrows")
  local gust = drow:AddAbility("drow_ranger_wave_of_silence")
  gust._cursorPos = makeVec(300, 0, 0)
  gust._specials = { wave_speed = 1200, wave_width = 250, wave_length = 900 }
  local Drow = require("winter.second_drow")
  local b6 = makeUnit("npc_winter_treant_boss", DOTA_TEAM_BADGUYS, makeVec(350, 0, 0), { winterFoe = true })
  local c6 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(350, 0, 0), { winterFoe = true })
  isolate({ drow, b6, c6 })
  local dMod = { h = drow, has = function(_, k, i) return k == "drow_ranger" end }
  b6:AddNewModifier(drow, fa, "modifier_drow_ranger_frost_arrows_slow", { duration = 4 })
  for _ = 1, 3 do Drow.stack(dMod, b6); Drow.stack(dMod, c6) end
  assert(not b6:HasModifier("modifier_wc_bite_ice"), "Drow 3-stack must NOT root/disarm boss")
  assert(b6:HasModifier("modifier_drow_ranger_frost_arrows_slow"), "Drow Frost Arrows slow must stay on boss")
  assert(c6:HasModifier("modifier_wc_bite_ice"), "Drow 3-stack must freeze creep")
  findClearCalls = {}
  Drow.wall(dMod, gust)
  advance(1.0, 0.05)
  for _, fc in ipairs(findClearCalls) do
   assert(fc.unit ~= b6, "Drow Gust wall MUST NOT call FindClearSpaceForUnit on boss")
  end

  -- Puck Dream Coil: initial + break damage kept, leashP/teleport/stun skipped on boss; Shiftcoil skips boss
  local puck = makeUnit("npc_dota_hero_puck", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  local coilAb = puck:AddAbility("puck_dream_coil")
  coilAb._specials = {
   coil_radius = 400, coil_initial_damage = 150, coil_duration = 6,
   coil_break_radius = 500, coil_break_damage = 300, coil_stun_duration = 2.0,
  }
  local b7 = makeUnit("npc_winter_ogre_frostmage", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  local c7 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  isolate({ puck, b7, c7 })
  local pMod = attachGiftMod(puck, "puck")
  local anchorAb = puck:AddAbility("wc_anchor")
  anchorAb._cursorPos = makeVec(0, 0, 0)
  dmgIdx = #damageLog + 1
  _G.wc_anchor.OnSpellStart(anchorAb)
  assert(damageTo(b7, dmgIdx) == 150 and not b7:HasModifier("modifier_wc_leashP"), "Dream Coil: boss takes initial dmg, 0 leashP")
  assert(c7:HasModifier("modifier_wc_leashP"), "Dream Coil: creep gets leashP")
  -- Shiftcoil must NOT displace boss
  findClearCalls = {}
  local shiftAb = puck:AddAbility("wc_shiftcoil")
  shiftAb._cursorPos = makeVec(400, 0, 0)
  _G.wc_shiftcoil.OnSpellStart(shiftAb)
  for _, fc in ipairs(findClearCalls) do
   assert(fc.unit ~= b7, "Shiftcoil MUST NOT teleport boss")
  end
  -- Break coil on boss: move boss beyond coil_break_radius and advance think
  b7:SetAbsOrigin(makeVec(2000, 0, 0))
  dmgIdx = #damageLog + 1
  advance(0.1, 0.03)
  assert(damageTo(b7, dmgIdx) == 300 and not b7:HasModifier("modifier_stunned"), "Dream Coil break: boss takes break dmg, 0 stun")

  -- Rubick Telekinesis counter-lift skips boss
  local rub = makeUnit("npc_dota_hero_rubick", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  rub:AddAbility("wc_lift")
  local rMod = { h = rub, held = nil }
  Roster.modules.rubick.land(rMod, { target = rub, attacker = b7 }, rub, { 1, 1, 1, 1 })
  assert(rMod.held == nil, "Rubick Telekinesis counter-lift must skip boss")

  -- Earth Spirit gripstone skips silence while dealing damage
  local es = makeUnit("npc_dota_hero_earth_spirit", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  local grip = es:AddAbility("earth_spirit_geomagnetic_grip")
  grip._specials = { pull_units_per_second = 1000, radius = 300, duration = 2.0, rock_damage = 140 }
  local stone = makeUnit("npc_dota_earth_spirit_stone", DOTA_TEAM_GOODGUYS, makeVec(200, 0, 0), {})
  local b8 = makeUnit("npc_winter_enigma_boss", DOTA_TEAM_BADGUYS, makeVec(150, 0, 0), { winterFoe = true })
  isolate({ es, stone, b8 })
  local esMod = attachGiftMod(es, "earth_spirit", { rocks = { { u = stone, v = makeVec(0, 0, 0), left = 0, pull = 0 } } })
  local gripWc = es:AddAbility("wc_gripstone")
  gripWc._cursorTarget = stone
  gripWc._cursorPos = makeVec(200, 0, 0)
  dmgIdx = #damageLog + 1
  _G.wc_gripstone.OnSpellStart(gripWc)
  advance(0.3, 0.02)
  assert(damageTo(b8, dmgIdx) == 140 and not b8:HasModifier("modifier_silence"), "Gripstone: boss takes dmg, 0 silence")

  -- Pudge Reverse Hook: pure + bonus damage kept, 0 X.arc push on boss (pushes normal creep!)
  local pudge = makeUnit("npc_dota_hero_pudge", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  local mh = pudge:AddAbility("pudge_meat_hook")
  mh._specials = { hook_speed = 2000, hook_width = 120, damage = 200 }
  mh.GetCastRange = function() return 1000 end
  require("winter.second_pudge")
  local rHook = pudge:AddAbility("wc_reverse_hook")
  rHook._cursorPos = makeVec(300, 0, 0)
  rHook.GetCastRange = function() return 1000 end
  pudge.wcForceHook = true
  local bPudge = makeUnit("npc_winter_jakiro_boss", DOTA_TEAM_BADGUYS, makeVec(200, 0, 0), { winterFoe = true })
  local cPudge = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(220, 0, 0), { winterFoe = true })
  local bPudge0, cPudge0 = bPudge:GetAbsOrigin(), cPudge:GetAbsOrigin()
  isolate({ pudge, bPudge, cPudge })
  dmgIdx = #damageLog + 1
  _G.wc_reverse_hook.OnSpellStart(rHook)
  advance(1.2, 0.02)
  assert(damageTo(bPudge, dmgIdx) >= 200 and not bPudge:HasModifier("modifier_wc_flight") and (bPudge:GetAbsOrigin() - bPudge0):Length2D() == 0, "Pudge Reverse Hook: boss takes dmg, 0 arc push")
  assert((cPudge:GetAbsOrigin() - cPudge0):Length2D() > 10, "Pudge Reverse Hook: creep gets pushed")

  -- Bane: Nightmare spread skipped on boss, bossOrder redirects bane_fiends_grip for unit-name boss without .boss!
  local bane = makeUnit("npc_dota_hero_bane", DOTA_TEAM_GOODGUYS, makeVec(0, 0, 0), { isHero = true })
  local fg = bane:AddAbility("bane_fiends_grip")
  local gb = bane:AddAbility("wc_gripboss")
  local nm = bane:AddAbility("bane_nightmare")
  local b9 = makeUnit("npc_winter_enigma_boss", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  local c9 = makeUnit("npc_winter_creep", DOTA_TEAM_BADGUYS, makeVec(100, 0, 0), { winterFoe = true })
  isolate({ bane, b9, c9 })
  executedOrders = {}
  local redirected = Roster.bossOrder({
   order_type = DOTA_UNIT_ORDER_CAST_TARGET,
   entindex_ability = fg._idx,
   entindex_target = b9._idx,
   queue = 0,
  })
  assert(redirected == true and #executedOrders == 1 and executedOrders[1].AbilityIndex == gb._idx, "Bane bossOrder must redirect ALL raid bosses to wc_gripboss")
  local baneMod = { h = bane }
  Roster.modules.bane.cast(baneMod, { unit = bane, ability = nm, target = c9 }, bane, { 1, 1, 1, 1 })
  advance(1.5, 0.1)
  assert(not b9:HasModifier("modifier_bane_nightmare"), "Bane Nightmare spread must skip boss")

  -- Check addon_game_mode.lua & boss spawn wiring statically
  local agm = readAddonFile("scripts/vscripts/addon_game_mode.lua")
  assert(agm and agm:find('LinkLuaModifier%("modifier_wc_boss_cc_immune","winter/modifier_wc_boss_cc_immune"', 1), "addon_game_mode must LinkLuaModifier modifier_wc_boss_cc_immune")
  local bossPassPos = agm:find("BossImmunity.filterModifierGained", 1, true)
  local ioPassPos = agm:find("ioMod.filterModifierGained", 1, true)
  assert(bossPassPos and ioPassPos and bossPassPos < ioPassPos, "BossImmunity filter pass MUST run BEFORE Io Empathy")
  for _, rel in ipairs({
   "scripts/vscripts/winter/arena.lua",
   "scripts/vscripts/winter/encounters/manager.lua",
   "scripts/vscripts/winter/bosses/ogre_duo.lua",
   "scripts/vscripts/winter/bosses/treant.lua",
   "scripts/vscripts/winter/bosses/elder_titan.lua",
   "scripts/vscripts/winter/bosses/ancient_apparition.lua",
   "scripts/vscripts/winter/bosses/jakiro.lua",
   "scripts/vscripts/winter/bosses/enigma.lua",
   "scripts/vscripts/winter/bosses/razor.lua",
   "scripts/vscripts/winter/test_tools.lua",
  }) do
   local txt = readAddonFile(rel)
   assert(txt and txt:find("BossImmunity%.apply%(", 1), "Missing BossImmunity.apply in " .. rel)
  end
  local momSrc = readAddonFile("scripts/vscripts/winter/momentum.lua")
  assert(momSrc and momSrc:find("not BossImmunity%.isBoss%(u%)", 1) and not momSrc:find("not u%.boss", 1),
   "momentum.lua must guard onslaught knockback/stun with BossImmunity.isBoss(u)")
  local synSrc = readAddonFile("scripts/vscripts/winter/synthesis.lua")
  assert(synSrc and synSrc:find('not BossImmunity%.isBoss%(v%) then R%.buff%(h,v,"quiet"', 1),
   "synthesis.lua R1720 must guard quiet buff with BossImmunity.isBoss(v)")
  local ru = readAddonFile("resource/addon_russian.txt")
  assert(ru and ru:find("DOTA_Tooltip_modifier_wc_boss_cc_immune", 1, true) and ru:find("DOTA_Tooltip_modifier_wc_boss_cc_immune_Description", 1, true), "Missing Russian tooltip for modifier_wc_boss_cc_immune")

  -- =========================================================================
  -- 6. Strict Client-VM isolation check for modifier_wc_boss_cc_immune.lua
  -- =========================================================================
  local modSrc = readAddonFile("scripts/vscripts/winter/modifier_wc_boss_cc_immune.lua")
  assert(modSrc, "Cannot read modifier_wc_boss_cc_immune.lua")
  local reqCalls = 0
  local clientEnv = {
   IsServer = function() return false end,
   IsClient = function() return true end,
   class = function() return {} end,
   require = function() reqCalls = reqCalls + 1; error("Client VM must NEVER call require!") end,
   pcall = pcall,
   type = type,
  }
  clientEnv._G = clientEnv
  local chunk, loadErr = loadstring(modSrc, "modifier_wc_boss_cc_immune.lua")
  assert(chunk, "Failed to parse modifier_wc_boss_cc_immune.lua: " .. tostring(loadErr))
  setfenv(chunk, clientEnv)
  chunk()
  local cm = clientEnv.modifier_wc_boss_cc_immune
  assert(type(cm) == "table", "modifier_wc_boss_cc_immune not defined in Client VM")
  assert(cm.IsHidden({}) == false and cm.IsDebuff({}) == false and cm.IsPurgable({}) == false and cm.IsPurgeException({}) == false and cm.RemoveOnDeath({}) == true)
  assert(type(cm.GetTexture({})) == "string")
  local cst = cm.CheckState({})
  assert(type(cst) == "table" and next(cst) == nil, "Client VM CheckState must be empty")
  cm.OnCreated({})
  cm.OnIntervalThink({})
  assert(reqCalls == 0, "Client VM made " .. reqCalls .. " require() calls!")

  -- =========================================================================
  -- 7. Owner Ruling #4 (Option A): classifyInterruptCC + opt-in hook + non-spreading
  -- =========================================================================
  assert(type(BossImmunity.classifyInterruptCC) == "function", "Missing BossImmunity.classifyInterruptCC")
  for _, hexMod in ipairs({
   "modifier_sheepstick_debuff", "modifier_item_sheepstick_debuff",
   "modifier_shadow_shaman_voodoo", "modifier_lion_voodoo",
   "modifier_custom_hex_test", "modifier_custom_sheep_test", "modifier_custom_voodoo_test",
  }) do
   assert(BossImmunity.classifyInterruptCC(hexMod) == "hex", "Expected hex for " .. hexMod)
  end
  for _, silMod in ipairs({
   "modifier_silence", "modifier_silencer_global_silence", "modifier_drowranger_wave_of_silence",
   "modifier_orchid_malevolence_debuff", "modifier_item_orchid_malevolence_debuff",
   "modifier_bloodthorn_debuff", "modifier_item_bloodthorn_debuff",
   "modifier_skywrath_mage_ancient_seal", "modifier_disruptor_static_storm",
   "modifier_doom_bringer_doom", "modifier_winter_mute", "modifier_wc_quiet",
   "modifier_custom_silence", "modifier_custom_silence_debuff", "modifier_custom_silenced",
  }) do
   assert(BossImmunity.classifyInterruptCC(silMod) == "silence", "Expected silence for " .. silMod)
  end
  for _, stunMod in ipairs({
   "modifier_stunned", "modifier_bashed", "modifier_sven_storm_bolt",
   "modifier_abyssal_blade_debuff", "modifier_item_abyssal_blade_debuff",
   "modifier_faceless_void_time_lock_stun", "modifier_faceless_void_timelock_freeze",
   "modifier_rubick_telekinesis", "modifier_rubick_telekinesis_stun",
   "modifier_puck_coiled_stun", "modifier_primal_beast_pulverize_victim",
   "modifier_lion_impale", "modifier_nyx_assassin_impale",
   "modifier_invoker_cold_snap", "modifier_invoker_tornado", "modifier_kunkka_torrent",
   "modifier_hoodwink_bushwhack_trap", "modifier_magnataur_reverse_polarity",
   "modifier_windrunner_shackle_shot", "modifier_enigma_malefice",
   "modifier_eul_cyclone", "modifier_item_eul_cyclone",
   "modifier_wind_waker_cyclone", "modifier_item_wind_waker_cyclone",
   "modifier_item_cyclone", "modifier_cyclone",
   "modifier_brewmaster_storm_cyclone", "modifier_wc_brew_storm_cyclone",
   "modifier_wc_walrus_launch", "modifier_pudge_dismember",
   "modifier_bane_fiends_grip", "modifier_bane_nightmare", "modifier_shadow_shaman_shackles",
   "modifier_custom_stun", "modifier_custom_bash", "modifier_custom_cyclone",
   "modifier_custom_sleep", "modifier_custom_nightmare",
  }) do
   assert(BossImmunity.classifyInterruptCC(stunMod) == "stun", "Expected stun for " .. stunMod)
  end
  for _, nonInt in ipairs({
   "modifier_rooted", "modifier_rod_of_atos_debuff", "modifier_treant_overgrowth",
   "modifier_disarmed", "modifier_heavens_halberd_debuff",
   "modifier_drowranger_wave_of_silence_knockback", "modifier_earth_spirit_boulder_smash",
   "modifier_silencer_arcane_curse", "modifier_silencer_int_steal", "modifier_silencer_curse_of_the_silent",
   "modifier_wc_ogre_frost_slow", "modifier_item_skadi_slow",
   "modifier_unknown_debuff", "modifier_wc_boss_cc_immune", "", nil,
  }) do
   assert(BossImmunity.classifyInterruptCC(nonInt) == nil, "Expected nil for non-interrupt mod " .. tostring(nonInt))
  end

  -- Opt-in hook fires on Layer 1 filterModifierGained and Layer 2 sweepHostileCC, yet ALWAYS blocks the modifier
  local hookCalls = {}
  local optInBoss = makeUnit("npc_winter_ogre_brute", DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { winterFoe = true })
  local testAb = hero:AddAbility("sven_storm_bolt")
  optInBoss.wcOnBlockedInterruptCC = function(u, kind, mName, caster, ab)
   hookCalls[#hookCalls + 1] = { u = u, kind = kind, mod = mName, caster = caster, ab = ab }
   return true -- even returning true must NOT allow the modifier!
  end
  assert(BossImmunity.filterModifierGained({
   name_const = "modifier_sven_storm_bolt",
   entindex_parent_const = optInBoss._idx,
   entindex_caster_const = hero._idx,
   entindex_ability_const = testAb._idx,
  }) == false, "Option A must STILL return false from filterModifierGained")
  assert(#hookCalls == 1 and hookCalls[1].kind == "stun" and hookCalls[1].mod == "modifier_sven_storm_bolt" and hookCalls[1].caster == hero and hookCalls[1].ab == testAb,
   "Option A hook received wrong arguments on Layer 1")
  assert(BossImmunity.filterModifierGained({
   name_const = "modifier_rooted",
   entindex_parent_const = optInBoss._idx,
   entindex_caster_const = hero._idx,
   entindex_ability_const = -1,
  }) == false and #hookCalls == 1, "Root must NOT invoke wcOnBlockedInterruptCC")
  assert(BossImmunity.filterModifierGained({
   name_const = "modifier_disarmed",
   entindex_parent_const = optInBoss._idx,
   entindex_caster_const = hero._idx,
   entindex_ability_const = -1,
  }) == false and #hookCalls == 1, "Disarm must NOT invoke wcOnBlockedInterruptCC")
  -- Layer 2 sweepHostileCC also invokes opt-in hook before destroying bypassed modifier
  optInBoss:AddRawModifierNoFilter(hero, nil, "modifier_sheepstick_debuff", { duration = 2.0 })
  assert(BossImmunity.sweepHostileCC(optInBoss) == 1 and not optInBoss:HasModifier("modifier_sheepstick_debuff"))
  assert(#hookCalls == 2 and hookCalls[2].kind == "hex" and hookCalls[2].mod == "modifier_sheepstick_debuff" and hookCalls[2].caster == hero and hookCalls[2].ab == nil,
   "Option A hook received wrong arguments on Layer 2 sweepHostileCC")
  -- Throwing opt-in hook must NEVER fail open
  optInBoss.wcOnBlockedInterruptCC = function() error("simulated hook error") end
  assert(BossImmunity.filterModifierGained({
   name_const = "modifier_stunned",
   entindex_parent_const = optInBoss._idx,
   entindex_caster_const = hero._idx,
   entindex_ability_const = -1,
  }) == false, "Throwing Option A hook must still return false")
  optInBoss.wcOnBlockedInterruptCC = nil

  -- Non-spreading: ALL 6 other raid bosses return false and have zero interrupt hooks
  for _, otherBossName in ipairs({
   "npc_winter_elder_titan_boss",
   "npc_winter_treant_boss",
   "npc_winter_aa_boss",
   "npc_winter_jakiro_boss",
   "npc_winter_enigma_boss",
   "npc_winter_razor_boss",
  }) do
   local ob = makeUnit(otherBossName, DOTA_TEAM_BADGUYS, makeVec(0, 0, 0), { winterFoe = true })
   assert(ob.wcOnBlockedInterruptCC == nil, otherBossName .. " must NOT register wcOnBlockedInterruptCC")
   for _, ccMod in ipairs({ "modifier_stunned", "modifier_sheepstick_debuff", "modifier_silence" }) do
    assert(BossImmunity.filterModifierGained({
     name_const = ccMod,
     entindex_parent_const = ob._idx,
     entindex_caster_const = hero._idx,
     entindex_ability_const = -1,
    }) == false, ccMod .. " must remain blocked on " .. otherBossName)
    ob:AddRawModifierNoFilter(hero, nil, ccMod, { duration = 2.0 })
    assert(BossImmunity.sweepHostileCC(ob) == 1 and not ob:HasModifier(ccMod))
   end
  end

  -- Static boundary check: neither boss_immunity.lua nor any non-Ogre boss file assigns wcOnBlockedInterruptCC
  local biSrc = readAddonFile("scripts/vscripts/winter/boss_immunity.lua")
  assert(biSrc and not biSrc:find("wcOnBlockedInterruptCC%s*=", 1), "boss_immunity.lua must NEVER assign wcOnBlockedInterruptCC")
  for _, nonOgreRel in ipairs({
   "scripts/vscripts/winter/bosses/treant.lua",
   "scripts/vscripts/winter/bosses/elder_titan.lua",
   "scripts/vscripts/winter/bosses/ancient_apparition.lua",
   "scripts/vscripts/winter/bosses/jakiro.lua",
   "scripts/vscripts/winter/bosses/enigma.lua",
   "scripts/vscripts/winter/bosses/razor.lua",
  }) do
   local src = readAddonFile(nonOgreRel)
   assert(src and not src:find("wcOnBlockedInterruptCC", 1, true), nonOgreRel .. " must NOT opt into Option A hook")
  end
  local ogreSrc = readAddonFile("scripts/vscripts/winter/bosses/ogre_duo.lua")
  assert(ogreSrc and ogreSrc:find("brute%.wcOnBlockedInterruptCC%s*=", 1) and ogreSrc:find("mage%.wcOnBlockedInterruptCC%s*=", 1),
   "ogre_duo.lua must register Option A hooks on brute and mage")
 end, debug.traceback)

 -- Restore _G and package.loaded unconditionally
 for k in pairs(_G) do
  if savedG[k] == nil then _G[k] = nil end
 end
 for k, v in pairs(savedG) do _G[k] = v end
 for k in pairs(package.loaded) do
  if savedLoaded[k] == nil then package.loaded[k] = nil end
 end
 for k, v in pairs(savedLoaded) do package.loaded[k] = v end
 package.path = savedPath

 if not okRun then
  error(errRun, 0)
 end
 return true
end

if arg and arg[0] and tostring(arg[0]):find("check_pkg61_boss_cc_immunity", 1, true) then
 runSuite()
 print("[PASS] check_pkg61_boss_cc_immunity")
end

return { run = runSuite }
