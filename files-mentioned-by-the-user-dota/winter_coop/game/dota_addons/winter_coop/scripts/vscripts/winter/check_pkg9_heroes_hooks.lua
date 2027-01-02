-- Behavioral regression suite for Package 9 cross-cutting engine hooks & hero P0 fixes:
--   1. Unified ExecuteOrderFilter (addon_game_mode.lua + second.lua): merchant/NPC interaction AND
--      Lich vital mana block, Lich wc_snow vector, Brewmaster wc_brew_void_pull vector,
--      Earth Spirit roster.steer, Lycan onAttackOrder + modifier_wc_rage lock,
--      BH bhWheelOpen Jinada suppression, Drow G3 right-click steering & Stop cancel, HeroProfiler order hook.
--   2. SetTrackingProjectileFilter preserved via trace.init(mode, team) AND roster.onTrackingProjectile(k):
--      dispatches Puck G2 Waning Rift Dome (R.block) and Earth Spirit G3 Polarity (R.intercept) without double-fire.
--   3. Juggernaut wc_steps KV lacks DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES; wc_drow_slide_multishot KV is
--      non-channelled, CastRange=1000, ChannelTime=1.75, AbilityValues wave_count=3 / slide_duration=1.75.
--   4. Batrider G2 Air Raid preserves slot-2 swap per KB §3.19 and delegates GetCooldown to batrider_flamebreak.
--   5. Bounty Hunter single-tracked Shuriken Toss bounces ONCE (no double-bounce); 2 tracked targets split to both.
--   6. gifts.lua fast-tick list includes drow_ranger, wisp, silencer; Silencer OnIntervalThink scales heal/DoT by real dt.
--   7. addon_game_mode.lua SetModifierGainedFilter does NOT redundantly attach modifier_wc_frost_arrow_slow_bonus.
-- Exposes: return { run = run } + standalone luajit entry point.

local M = {}

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {}
 mt.__index = mt
 function mt.__add(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end
 function mt.__sub(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end
 function mt.__mul(a, b)
  if type(a) == "number" then return makeVec(b.x * a, b.y * a, b.z * a) end
  return makeVec(a.x * b, a.y * b, a.z * b)
 end
 function mt.__div(a, b) return makeVec(a.x / b, a.y / b, a.z / b) end
 function mt.__unm(a) return makeVec(-a.x, -a.y, -a.z) end
 function mt:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
 function mt:Length() return math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z) end
 function mt:Normalized()
  local l = self:Length()
  if l <= 1e-8 then return makeVec(0, 0, 0) end
  return makeVec(self.x / l, self.y / l, self.z / l)
 end
 function mt:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
 return setmetatable(v, mt)
end

local function readAbilitiesKv()
 for pat in package.path:gmatch("[^;]+") do
  local vs = pat:gsub("%?", "addon_game_mode")
  if vs:find("scripts/vscripts/addon_game_mode%.lua$") then
   local kvPath = vs:gsub("scripts/vscripts/addon_game_mode%.lua$", "scripts/npc/npc_abilities_custom.txt")
   local f = io.open(kvPath, "rb")
   if f then
    local txt = f:read("*a")
    f:close()
    return txt
   end
  end
 end
 local rel = "files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/npc/npc_abilities_custom.txt"
 local f = io.open(rel, "rb")
 if f then
  local txt = f:read("*a")
  f:close()
  return txt
 end
 error("Could not locate npc_abilities_custom.txt")
end

local function extractBlock(txt, key)
 local startPos = txt:find('"' .. key .. '"', 1, true)
 assert(startPos, "Missing KV block: " .. key)
 local braceStart = txt:find("{", startPos, true)
 assert(braceStart, "Missing opening brace for: " .. key)
 local depth = 0
 for i = braceStart, #txt do
  local ch = txt:sub(i, i)
  if ch == "{" then depth = depth + 1
  elseif ch == "}" then
   depth = depth - 1
   if depth == 0 then return txt:sub(braceStart, i) end
  end
 end
 error("Unclosed KV block: " .. key)
end

local function runSuite()
 local now = 100.0
 local entSeq = 0
 local ents = {}
 local orderFilters = {}
 local projFilters = {}
 local modFilters = {}
 local eventsSent = {}
 local lycanAtkCalls = {}
 local steerCalls = 0
 local steerReturn = false
 local profilerCalls = {}
 local drowStopCalls = {}
 local projectiles = {}
 local createdFx = 0
 local sfValues = {}
 local modalsSent = {}

 local function regEnt(u)
  entSeq = entSeq + 1
  local id = entSeq
  ents[id] = u
  u.entindex = function() return id end
  return u, id
 end

 local function makeAb(name, opts)
  opts = opts or {}
  local ab = {
   _name = name,
   _caster = opts.caster,
   _level = opts.level or 1,
   _cd = opts.cd or 0,
   _hidden = opts.hidden or false,
   _activated = opts.activated ~= false,
   _specials = opts.specials or {},
  }
  function ab:IsNull() return false end
  function ab:GetAbilityName() return self._name end
  function ab:GetCaster() return self._caster end
  function ab:GetLevel() return self._level end
  function ab:SetLevel(v) self._level = v end
  function ab:GetCooldown() return self._cd end
  function ab:GetCooldownTimeRemaining() return 0 end
  function ab:StartCooldown() end
  function ab:EndCooldown() end
  function ab:IsHidden() return self._hidden end
  function ab:SetHidden(v) self._hidden = v end
  function ab:IsActivated() return self._activated end
  function ab:SetActivated(v) self._activated = v end
  function ab:IsItem() return false end
  function ab:GetSpecialValueFor(k) return self._specials[k] or 0 end
  function ab:GetCursorTarget() return nil end
  function ab:GetCursorPosition() return makeVec(0, 0, 0) end
  return regEnt(ab)
 end

 local function makeUnit(name, pos, opts)
  opts = opts or {}
  local u = {
   _name = name,
   pos = makeVec(pos.x, pos.y, pos.z),
   _team = opts.team or 2,
   _pid = opts.pid ~= nil and opts.pid or -1,
   _hp = opts.hp or 1000,
   _maxHp = opts.maxHp or 1000,
   _mana = opts.mana or 500,
   _maxMana = opts.maxMana or 500,
   _alive = true,
   _null = false,
   _mods = {},
   _abilities = {},
   _slots = {},
   _ranged = opts.ranged or false,
   _healed = 0,
   _manaGained = 0,
   winterFoe = opts.winterFoe or false,
  }
  function u:IsNull() return self._null end
  function u:IsAlive() return self._alive and not self._null end
  function u:IsRealHero() return opts.isRealHero or false end
  function u:IsHero() return opts.isRealHero or false end
  function u:HasScepter() return opts.scepter or false end
  function u:HasShard() return opts.shard or false end
  function u:GetForwardVector() return makeVec(1, 0, 0) end
  function u:SetForwardVector() end
  function u:IsIllusion() return false end
  function u:IsMagicImmune() return opts.magicImmune or false end
  function u:IsRangedAttacker() return self._ranged end
  function u:GetRangedProjectileName() return opts.projName or "" end
  function u:GetProjectileSpeed() return opts.projSpeed or 900 end
  function u:GetAverageTrueAttackDamage() return opts.atkDmg or 100 end
  function u:GetUnitName() return self._name end
  function u:GetTeamNumber() return self._team end
  function u:GetPlayerOwnerID() return self._pid end
  function u:GetAbsOrigin() return self.pos end
  function u:SetAbsOrigin(p) self.pos = makeVec(p.x, p.y, p.z) end
  function u:GetHealth() return self._hp end
  function u:GetMaxHealth() return self._maxHp end
  function u:GetMana() return self._mana end
  function u:GetMaxMana() return self._maxMana end
  function u:Heal(amt) self._healed = self._healed + amt; self._hp = math.min(self._maxHp, self._hp + amt) end
  function u:GiveMana(amt) self._manaGained = self._manaGained + amt; self._mana = math.min(self._maxMana, self._mana + amt) end
  function u:HasModifier(n) return self._mods[n] ~= nil and not self._mods[n]._null end
  function u:FindModifierByName(n) local m = self._mods[n]; return (m and not m._null) and m or nil end
  function u:AddNewModifier(_, _, n, kv)
   local m = { _name = n, _null = false, _kv = kv, _stacks = 0, IsNull = function(s) return s._null end, Destroy = function(s) s._null = true; self._mods[n] = nil end, GetStackCount = function(s) return s._stacks end, SetStackCount = function(s, v) s._stacks = v end }
   self._mods[n] = m
   return m
  end
  function u:RemoveModifierByName(n) if self._mods[n] then self._mods[n]:Destroy() end end
  function u:FindAbilityByName(n) return self._abilities[n] end
  function u:AddAbility(n, abOpts)
   local ab = makeAb(n, abOpts)
   self._abilities[n] = ab
   return ab
  end
  function u:GetAbilityByIndex(idx) return self._slots[idx] end
  function u:SwapAbilities(a, b, showA, showB)
   local abA, abB = self._abilities[a], self._abilities[b]
   for i = 0, 5 do
    if self._slots[i] == abA then self._slots[i] = abB
    elseif self._slots[i] == abB then self._slots[i] = abA end
   end
   if abA then abA:SetHidden(not showA) end
   if abB then abB:SetHidden(not showB) end
  end
  function u:MoveToPosition(p) self._movedTo = p end
  function u:EmitSound() end
  function u:TriggerSpellAbsorb() return false end
  return regEnt(u)
 end

 _G.class = function(base) local c = {}; c.__index = c; if base then setmetatable(c, { __index = base }) end; return c end
 _G.Vector = makeVec
 _G.IsServer = function() return true end
 _G.IsClient = function() return false end
 _G.EntIndexToHScript = function(idx) return ents[idx] end
 _G.DoUniqueString = function(p) entSeq = entSeq + 1; return tostring(p or "u") .. "_" .. entSeq end
 _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, p.z) end
 _G.FindClearSpaceForUnit = function() end
 _G.FindUnitsInRadius = function(_, center, _, radius)
  local out = {}
  for _, e in pairs(ents) do
   if e.pos and not e._null and (e.pos - center):Length2D() <= radius then out[#out + 1] = e end
  end
  return out
 end
 _G.FindUnitsInLine = function() return {} end
 _G.EmitSoundOnLocationWithCaster = function() end
 _G.EmitSoundOnClient = function() end
 _G.EmitSoundOn = function() end
 _G.LinkLuaModifier = function() end
 _G.ListenToGameEvent = function() end
 _G.PrecacheModel = function() end
 _G.PrecacheResource = function() end
 _G.PrecacheUnitByNameSync = function() end
 _G.SpawnEntityFromTableSynchronous = function(_, kv) return regEnt({ origin = kv.origin, IsNull = function() return false end }) end
 _G.Entities = { FindByClassname = function() return { IsNull = function() return false end } end }
 _G.CreateUnitByName = function(name, pos) return makeUnit(name, pos, { team = 3 }) end
 _G.ApplyDamage = function(t)
  if t.victim and t.victim._hp then t.victim._hp = math.max(0, t.victim._hp - (t.damage or 0)) end
  return t.damage or 0
 end
 _G.UTIL_Remove = function(o) if o then o._null = true end end
 _G.LUA_MODIFIER_MOTION_NONE = 0
 _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
 _G.DOTA_TEAM_GOODGUYS = 2
 _G.DOTA_TEAM_BADGUYS = 3
 _G.DOTA_TEAM_NEUTRALS = 4
 _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
 _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
 _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
 _G.DOTA_UNIT_TARGET_ALL = 63
 _G.DOTA_UNIT_TARGET_BASIC = 18
 _G.DOTA_UNIT_TARGET_HERO = 1
 _G.DOTA_UNIT_TARGET_FLAG_NONE = 0
 _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
 _G.DOTA_UNIT_ORDER_MOVE_TO_POSITION = 1
 _G.DOTA_UNIT_ORDER_MOVE_TO_TARGET = 2
 _G.DOTA_UNIT_ORDER_ATTACK_MOVE = 3
 _G.DOTA_UNIT_ORDER_ATTACK_TARGET = 4
 _G.DOTA_UNIT_ORDER_CAST_POSITION = 5
 _G.DOTA_UNIT_ORDER_CAST_TARGET = 6
 _G.DOTA_UNIT_ORDER_CAST_TARGET_TREE = 7
 _G.DOTA_UNIT_ORDER_CAST_NO_TARGET = 8
 _G.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO = 20
 _G.DOTA_UNIT_ORDER_HOLD_POSITION = 10
 _G.DOTA_UNIT_ORDER_STOP = 21
 _G.DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION = 33
 _G.DOTA_DAMAGE_CATEGORY_ATTACK = 1
 _G.DAMAGE_TYPE_PHYSICAL = 1
 _G.DAMAGE_TYPE_MAGICAL = 2
 _G.DAMAGE_TYPE_PURE = 4
 _G.DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION = 16
 _G.DOTA_DAMAGE_FLAG_REFLECTION = 32
 _G.DOTA_GAMERULES_STATE_HERO_SELECTION = 2
 _G.DOTA_GAMERULES_STATE_CUSTOM_GAME_SETUP = 1
 _G.DOTA_GAMERULES_STATE_GAME_IN_PROGRESS = 7
 _G.DOTA_ABILITY_BEHAVIOR_TOGGLE = 512
 _G.DOTA_PROJECTILE_ATTACHMENT_ATTACK_1 = 1
 _G.FIND_UNITS_EVERYWHERE = -1
 _G.FIND_CLOSEST = 1
 _G.PATTACH_WORLDORIGIN = 0
 _G.PATTACH_ABSORIGIN_FOLLOW = 1
 _G.MODIFIER_STATE_NO_UNIT_COLLISION = 1
 _G.MODIFIER_STATE_DISARMED = 2
 _G.MODIFIER_STATE_SILENCED = 3
 _G.MODIFIER_STATE_INVULNERABLE = 4
 _G.MODIFIER_STATE_ROOTED = 5
 _G.MODIFIER_STATE_UNSELECTABLE = 6
 _G.MODIFIER_STATE_COMMAND_RESTRICTED = 7
 _G.MODIFIER_PROPERTY_ATTACK_RANGE_BONUS = 1
 _G.MODIFIER_PROPERTY_PROJECTILE_NAME = 2
 _G.MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE = 3
 _G.MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE = 4
 _G.MODIFIER_PROPERTY_VISUAL_Z_DELTA = 5
 _G.MODIFIER_PROPERTY_STATS_INTELLECT_BONUS = 6
 _G.MODIFIER_PROPERTY_STATS_STRENGTH_BONUS = 7
 _G.MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT = 8
 _G.MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE = 9
 _G.MODIFIER_PROPERTY_MIN_HEALTH = 10
 _G.MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT = 11
 _G.MODIFIER_EVENT_ON_SPENT_MANA = 12
 _G.MODIFIER_EVENT_ON_ATTACK = 13
 _G.MODIFIER_EVENT_ON_ATTACK_FAIL = 14
 _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 15
 _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 16
 _G.MODIFIER_EVENT_ON_ATTACK_START = 17
 _G.MODIFIER_EVENT_ON_ABILITY_EXECUTED = 18
 _G.MODIFIER_EVENT_ON_DEATH = 19
 _G.bit = _G.bit or { band = function(a, b) return (a % (b * 2) >= b) and b or 0 end }

 _G.ParticleManager = {
  CreateParticle = function() createdFx = createdFx + 1; return createdFx end,
  SetParticleControl = function() end,
  SetParticleControlEnt = function() end,
  SetParticleControlForward = function() end,
  DestroyParticle = function() end,
  ReleaseParticleIndex = function() end,
 }
 _G.ProjectileManager = {
  CreateTrackingProjectile = function(_, opts) projectiles[#projectiles + 1] = opts; return #projectiles end,
 }
 _G.CustomGameEventManager = {
  RegisterListener = function() end,
  Send_ServerToPlayer = function(_, _, name, payload)
   eventsSent[#eventsSent + 1] = { name = name, payload = payload }
  end,
 }
 _G.PlayerResource = {
  GetPlayer = function(_, pid) return { _pid = pid } end,
  GetPlayerCountForTeam = function() return 0 end,
  IsValidPlayerID = function() return false end,
 }
 local fakeMode = {
  SetExecuteOrderFilter = function(_, fn, ctx) orderFilters[#orderFilters + 1] = { fn = fn, ctx = ctx } end,
  SetTrackingProjectileFilter = function(_, fn, ctx) projFilters[#projFilters + 1] = { fn = fn, ctx = ctx } end,
  SetModifierGainedFilter = function(_, fn, ctx) modFilters[#modFilters + 1] = { fn = fn, ctx = ctx } end,
  SetContextThink = function() end,
  SetDaynightCycleDisabled = function() end,
  SetFogOfWarDisabled = function() end,
 }
 _G.GameRules = {
  GetGameTime = function() return now end,
  IsGamePaused = function() return false end,
  State_Get = function() return 7 end,
  GetGameModeEntity = function() return fakeMode end,
  SetCustomGameTeamMaxPlayers = function() end,
  SetHeroRespawnEnabled = function() end,
  SetCustomGameSetupTimeout = function() end,
  SetHeroSelectionTime = function() end,
  SetStrategyTime = function() end,
  SetPreGameTime = function() end,
  SetShowcaseTime = function() end,
  SetGoldPerTick = function() end,
  SetUseUniversalShopMode = function() end,
  SetTimeOfDay = function() end,
 }

 -- -------------------------------------------------------------------------
 -- 1. KV Contract Checks (Juggernaut wc_steps & Drow wc_drow_slide_multishot)
 -- -------------------------------------------------------------------------
 do
  local kvTxt = readAbilitiesKv()
  local stepsBlk = extractBlock(kvTxt, "wc_steps")
  assert(not stepsBlk:find("DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES", 1, true),
   "wc_steps must NOT contain DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES")
  local msBlk = extractBlock(kvTxt, "wc_drow_slide_multishot")
  assert(not msBlk:find("DOTA_ABILITY_BEHAVIOR_CHANNELLED", 1, true),
   "wc_drow_slide_multishot must NOT contain DOTA_ABILITY_BEHAVIOR_CHANNELLED")
  assert(msBlk:find('"AbilityCastRange"%s+"1000"'), "wc_drow_slide_multishot must set AbilityCastRange 1000")
  assert(msBlk:find('"AbilityChannelTime"%s+"1%.75"'), "wc_drow_slide_multishot must set AbilityChannelTime 1.75")
  assert(msBlk:find('"AbilityValues"'), "wc_drow_slide_multishot must define AbilityValues")
  assert(msBlk:find('"wave_count"%s+"3"'), "wc_drow_slide_multishot AbilityValues wave_count must be 3")
  assert(msBlk:find('"slide_duration"%s+"1%.75"'), "wc_drow_slide_multishot AbilityValues slide_duration must be 1.75")
 end

 -- -------------------------------------------------------------------------
 -- 2. Unified ExecuteOrderFilter & Preserved SetTrackingProjectileFilter
 --    (actual addon_game_mode.lua Activate() boot chain!)
 -- -------------------------------------------------------------------------
 do
  local fakeShop = makeUnit("npc_winter_merchant_west", makeVec(0, 0, 0), { team = 2 })
  local bhHero = makeUnit("npc_dota_hero_bounty_hunter", makeVec(50, 0, 0), { team = 2, pid = 0, isRealHero = true })
  local lichHero = makeUnit("npc_dota_hero_lich", makeVec(50, 0, 0), { team = 2, pid = 1, isRealHero = true })
  local esHero = makeUnit("npc_dota_hero_earth_spirit", makeVec(50, 0, 0), { team = 2, pid = 2, isRealHero = true })
  local lycanHero = makeUnit("npc_dota_hero_lycan", makeVec(50, 0, 0), { team = 2, pid = 3, isRealHero = true })
  local brewHero = makeUnit("npc_dota_hero_brewmaster", makeVec(50, 0, 0), { team = 2, pid = 4, isRealHero = true })
  local drowHero = makeUnit("npc_dota_hero_drow_ranger", makeVec(50, 0, 0), { team = 2, pid = 5, isRealHero = true })
  local foe = makeUnit("npc_winter_wolf", makeVec(400, 0, 0), { team = 3, winterFoe = true, ranged = true, projSpeed = 900 })
  local ally = makeUnit("npc_dota_hero_sven", makeVec(100, 0, 0), { team = 2, pid = 6, isRealHero = true, hp = 500, maxHp = 1000, mana = 200, maxMana = 500 })

  local jinadaAb = bhHero:AddAbility("bounty_hunter_jinada", { caster = bhHero })
  local lichSnowAb = lichHero:AddAbility("wc_snow", { caster = lichHero })
  local lichOrbAb = lichHero:AddAbility("wc_orbit", { caster = lichHero })
  local brewVoidAb = brewHero:AddAbility("wc_brew_void_pull", { caster = brewHero })
  local _ = { esHero, foe, ally }

  -- Stub unrelated boot subsystems; keep REAL winter.second, winter.trace, winter.roster, winter.earth_spirit!
  local noop = function() end
  local noopOk = function() return true end
  package.loaded["winter.link_modifiers"] = { registerAll = noop }
  package.loaded["winter.combat"] = { init = noop, precache = noop, tick = noop }
  package.loaded["winter.hall"] = {
   precache = noop,
   INTERACT_RADIUS = { shopOpen = 350, npcOpen = 350 },
   playerNear = {},
   getInteractableKind = function(tgt) return (tgt == fakeShop) and { kind = "merchant", id = "west" } or nil end,
   pollProximity = noop,
  }
  package.loaded["winter.run"] = { new = function() return { phase = "lobby" } end, test = noopOk }
  package.loaded["winter.arena"] = { center = makeVec(0, 0, 0) }
  package.loaded["winter.mode_cfg"] = { current = "test", cfg = function() return { universalShop = false, allowToggleAnytime = true } end, maxGifts = function() return 4 end, defaultFlags = function() return { 1, 1, 1, 1 } end, test = noopOk }
  package.loaded["winter.common_gifts"] = { spent = function() return false end, playerState = {} }
  package.loaded["winter.progression"] = { validateRegistryPool = function() return true, {} end }
  package.loaded["winter.evacuation"] = { init = noop, precache = noop, setHooks = noop, getSafeRoomPositions = function() return {} end }
  package.loaded["winter.old_year"] = { init = noop, precache = noop, onEvacuationStart = noop, onEvacuationEnd = noop }
  package.loaded["winter.arena_cfg"] = {}
  package.loaded["winter.economy"] = {}
  package.loaded["winter.snowflakes"] = { getStat = function(_, k) return sfValues[k] or 0 end }
  package.loaded["winter.npcs"] = { state = {} }
  package.loaded["winter.duels"] = {}
  package.loaded["winter.ui_sync"] = { init = noop, sendShopModal = function(pid, open, id) modalsSent[#modalsSent + 1] = { pid = pid, open = open, id = id } end, sendNpcState = noop }
  local fakeDir = { setBossAI = noop }
  package.loaded["winter.encounters.manager"] = { new = function() return { bind = noop, useAIDirector = function() return fakeDir end, world = { setDoorPositions = noop } } end }
  package.loaded["winter.encounters.registry"] = {}
  package.loaded["winter.encounters.pack_all"] = { init = noop, precache = noop }
  package.loaded["winter.encounters.check_encounters"] = noopOk
  package.loaded["winter.encounters.check_mechanical"] = noopOk
  package.loaded["winter.encounters.check_all_encounters"] = noopOk
  package.loaded["winter.bosses.treant"] = { init = noop, precache = noop }
  package.loaded["winter.bosses.pack_extra"] = { init = noop, precache = noop }
  package.loaded["winter.bosses.ogre_duo"] = { init = noop, precache = noop }
  package.loaded["winter.bosses.check_treant"] = noopOk
  package.loaded["winter.bosses.check_ogre_duo"] = noopOk
  package.loaded["winter.ai.mirror_copies"] = { init = noop, precache = noop }
  package.loaded["winter.ai.boss_ai"] = { new = function() return {} end }
  package.loaded["winter.test_tools"] = { init = function() return { registerUnit = noop, registerProvider = noop } end }
  package.loaded["winter.hero_polish_test_tools"] = { init = noop }
  package.loaded["winter.ai_r6_test_tools"] = { init = noop }
  package.loaded["winter.check_hero_polish"] = noopOk
  package.loaded["winter.check_test_tools"] = noopOk
  package.loaded["winter.check_ai_systems"] = noopOk
  package.loaded["winter.check_r6_systems"] = noopOk
  package.loaded["winter.check_r7_reworks"] = noopOk
  package.loaded["winter.check_gifts"] = noopOk
  package.loaded["winter.check_pack"] = noopOk
  package.loaded["winter.dev"] = noop
  package.loaded["winter.third"] = { init = noop, precache = noop, B = { discount = function() return 0 end, start = noop, landed = noop }, J = { bonus = function() return 0 end, landed = noop } }
  package.loaded["winter.partners"] = { precache = noop }
  package.loaded["winter.second_pudge"] = { empty = noop, cleanup = noop }
  package.loaded["winter.second_lich"] = { finish = noop }
  package.loaded["winter.second_lycan"] = {
   own = require("winter.second_lycan").own,
   cleanup = noop,
   isAutoPounceEnabled = function() return false end,
   onAttackOrder = function(h, t) lycanAtkCalls[#lycanAtkCalls + 1] = { h = h, t = t } end,
  }
  package.loaded["winter.ai.player_profiler"] = {
   recordMatchAction = function(pid, kind, name) profilerCalls[#profilerCalls + 1] = { pid = pid, kind = kind, name = name } end,
  }
  package.loaded["winter.pack"] = { init = noop, attack = noop, landed = noop, tick = noop }
  package.loaded["winter.io_r7"] = {}
  package.loaded["winter.boss_immunity"] = {
   filterModifierGained = function() return true end,
   isBoss = function() return false end,
  }

  -- Stub only unrelated roster sub-packs, keep REAL roster.block, roster.onTrackingProjectile, and earth_spirit.intercept!
  package.loaded["winter.lab"] = { init = noop }
  package.loaded["winter.synthesis"] = { init = noop }
  package.loaded["winter.mages"] = noop
  package.loaded["winter.support"] = noop
  package.loaded["winter.assassin"] = noop
  package.loaded["winter.chen"] = noop
  package.loaded["winter.faceless_void"] = noop
  package.loaded["winter.bane"] = noop
  package.loaded["winter.momentum"] = noop
  package.loaded["winter.companions"] = noop
  package.loaded["winter.modes"] = noop
  package.loaded["winter.second"] = nil
  package.loaded["winter.second_drow"] = nil
  package.loaded["winter.trace"] = nil
  package.loaded["winter.roster"] = nil
  package.loaded["winter.earth_spirit"] = nil
  package.loaded["winter.gifts"] = nil
  package.loaded["addon_game_mode"] = nil

  local Roster = require("winter.roster")
  Roster.init = noop
  Roster.bossOrder = function() return false end
  Roster.steer = function()
   steerCalls = steerCalls + 1
   return steerReturn
  end
  Roster.modules.lich = {
   canAffordAbility = function(_, ab)
    if ab == lichOrbAb then return false, 361 end
    return true, 0
   end,
  }
  local G = require("winter.gifts")
  local D = require("winter.second_drow")
  local origStopSlide = D.stopSlide
  D.stopSlide = function(m, reason) drowStopCalls[#drowStopCalls + 1] = { h = m.h, reason = reason } end

  -- Load and invoke REAL addon_game_mode Activate()!
  require("addon_game_mode")
  _G.Activate()
  -- Re-populate G.mods after G.init(s, team) inside Activate().
  G.mods = {
   [0] = { kind = "bounty_hunter", h = bhHero, on = { 1, 1, 1, 1 }, bhWheelOpen = true, bhWheelUntil = now + 5.0 },
   [1] = { kind = "lich", h = lichHero, on = { 1, 1, 1, 1 } },
  }

  assert(#orderFilters >= 2, "Expected second.init + unified addon_game_mode SetExecuteOrderFilter")
  local activeOrder = orderFilters[#orderFilters]
  local function dispatchOrder(ft) return activeOrder.fn(activeOrder.ctx, ft) end

  -- (a) Pass 1: Merchant interaction works (returns false, opens modal)
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_MOVE_TO_TARGET,
   entindex_target = fakeShop:entindex(),
   issuer_player_id_const = 0,
   units = { bhHero:entindex() },
  }) == false, "Clicking nearby merchant must return false")

  -- (b) Pass 2: BH wheel suppression blocks bounty_hunter_jinada
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_CAST_NO_TARGET,
   entindex_ability = jinadaAb:entindex(),
   issuer_player_id_const = 0,
   units = { bhHero:entindex() },
  }) == false, "Unified ExecuteOrderFilter must suppress Jinada while bhWheelOpen")

  -- (c) Pass 2: Lich blocked vital mana order returns false & emits wc_ui_feedback
  eventsSent = {}
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_CAST_NO_TARGET,
   entindex_ability = lichOrbAb:entindex(),
   issuer_player_id_const = 1,
   units = { lichHero:entindex() },
  }) == false, "Unified ExecuteOrderFilter must block unaffordable Lich vital mana cast")
  assert(#eventsSent >= 1 and eventsSent[1].name == "wc_ui_feedback", "Blocked Lich vital order must emit wc_ui_feedback")

  -- (d) Pass 2: Lich wc_snow vector target recorded
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION,
   entindex_ability = lichSnowAb:entindex(),
   issuer_player_id_const = 1,
   units = { lichHero:entindex() },
   position_x = 321, position_y = 654, position_z = 128,
  }) == true)
  assert(lichHero.wcVector and lichHero.wcVector.x == 321 and lichHero.wcVector.y == 654,
   "Unified ExecuteOrderFilter must record Lich wc_snow vector target")

  -- (e) Pass 2: Brewmaster wc_brew_void_pull vector target recorded
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_VECTOR_TARGET_POSITION,
   entindex_ability = brewVoidAb:entindex(),
   issuer_player_id_const = 4,
   units = { brewHero:entindex() },
   position_x = -200, position_y = 400, position_z = 0,
  }) == true)
  assert(brewHero.wcVectors and brewHero.wcVectors.wc_brew_void_pull and brewHero.wcVectors.wc_brew_void_pull.pos.x == -200,
   "Unified ExecuteOrderFilter must record Brewmaster wc_brew_void_pull vector target")

  -- (f) Pass 2: Earth Spirit G4 roster.steer honored
  steerCalls = 0
  steerReturn = true
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_MOVE_TO_POSITION,
   issuer_player_id_const = 2,
   units = { esHero:entindex() },
   position_x = 100, position_y = 100,
  }) == false and steerCalls == 1, "Unified ExecuteOrderFilter must invoke and honor roster.steer")
  steerReturn = false

  -- (g) Pass 2: Lycan L.onAttackOrder fires + modifier_wc_rage blocks player order
  lycanAtkCalls = {}
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_ATTACK_TARGET,
   entindex_target = foe:entindex(),
   issuer_player_id_const = 3,
   units = { lycanHero:entindex() },
  }) == true and #lycanAtkCalls == 1 and lycanAtkCalls[1].h == lycanHero,
   "Unified ExecuteOrderFilter must invoke Lycan L.onAttackOrder")
  lycanHero:AddNewModifier(lycanHero, nil, "modifier_wc_rage", {})
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_MOVE_TO_POSITION,
   issuer_player_id_const = 3,
   units = { lycanHero:entindex() },
   position_x = 200, position_y = 0,
  }) == false, "Unified ExecuteOrderFilter must block player move order under modifier_wc_rage")
  lycanHero:RemoveModifierByName("modifier_wc_rage")

  -- (h) Pass 2: Drow G3 right-click move steers wcDrowAim without cancelling; STOP cancels
  drowHero.wcDrowSlideSession = { token = "drow_tok_1", cleaned = false }
  drowHero.wcDrowAim = { token = "drow_tok_1", targetPos = makeVec(500, 0, 0) }
  assert(dispatchOrder({
   order_type = DOTA_UNIT_ORDER_MOVE_TO_POSITION,
   issuer_player_id_const = 5,
   units = { drowHero:entindex() },
   position_x = -300, position_y = 400, position_z = 0,
  }) == false, "Right-click during Drow G3 slide must steer and return false (no cancel)")
  assert(drowHero.wcDrowAim.targetPos.x == -300 and drowHero.wcDrowAim.targetPos.y == 400,
   "Right-click during Drow G3 slide must update wcDrowAim.targetPos")
  assert(#drowStopCalls == 0, "Right-click steering must NOT stop slide")
  dispatchOrder({
   order_type = DOTA_UNIT_ORDER_STOP,
   issuer_player_id_const = 5,
   units = { drowHero:entindex() },
  })
  assert(#drowStopCalls == 1 and drowStopCalls[1].reason == "interrupted",
   "STOP order during Drow G3 slide must cancel slide cleanly")
  drowHero.wcDrowSlideSession = nil
  D.stopSlide = origStopSlide

  -- (i) Pass 2: HeroProfiler records normal orders
  assert(#profilerCalls >= 1, "Unified ExecuteOrderFilter must forward normal player orders to HeroProfiler")

  -- (j) SetTrackingProjectileFilter preserved from trace.init(mode, team) — dispatches Puck G2 & ES G3!
  assert(#projFilters == 1, "Expected exactly 1 SetTrackingProjectileFilter (no competing overwrite), got " .. #projFilters)
  local activeProj = projFilters[1]
  local function dispatchProj(k) return activeProj.fn(activeProj.ctx, k) end

  -- Puck G2 Waning Rift Dome blocks enemy projectile heading into dome & restores HP/Mana ONCE
  local domeEntry = { h = ally, p = makeVec(100, 0, 0), r = 200, t = now + 5.0, epoch = Roster.X.epoch, a = nil }
  Roster.domes = { domeEntry }
  local hpBefore, manaBefore = ally._hp, ally._mana
  assert(dispatchProj({
   entindex_source_const = foe:entindex(),
   entindex_target_const = ally:entindex(),
   is_attack = 1,
   move_speed = 900,
  }) == false, "TrackingProjectileFilter must block enemy projectile via Puck G2 dome")
  assert(ally._hp > hpBefore and ally._mana > manaBefore, "Puck G2 dome must restore HP and mana on block")
  Roster.domes = {}

  -- Earth Spirit G3 Polarity intercepts ranged enemy projectile end-to-end via REAL earth_spirit.lua!
  if not Roster.modules.earth_spirit then
   require("winter.earth_spirit")(Roster)
  end
  foe._ranged = true
  local esBaseGrip = esHero:AddAbility("earth_spirit_geomagnetic_grip", { caster = esHero, level = 4 })
  esHero._mods.modifier_winter_gifts = { kind = "earth_spirit", h = esHero, on = { 1, 1, 1, 1 }, IsNull = function() return false end }
  local gripCast = setmetatable({
   GetCaster = function() return esHero end,
   GetCursorTarget = function() return esHero end,
   GetCursorPosition = function() return esHero:GetAbsOrigin() end,
   IsNull = function() return false end,
  }, { __index = _G.wc_gripstone })
  gripCast:OnSpellStart()
  assert(Roster.modules.earth_spirit.getMagnetState(esHero) ~= nil,
   "Real wc_gripstone cast on esHero must register an active push magnet")
  local fxBefore = createdFx
  assert(dispatchProj({
   entindex_source_const = foe:entindex(),
   entindex_target_const = esHero:entindex(),
   is_attack = 1,
   move_speed = 777,
  }) == false, "TrackingProjectileFilter must block enemy projectile via REAL earth_spirit.intercept")
  assert(createdFx > fxBefore, "Real earth_spirit.intercept must spawn replacement redirected projectile VFX")
  -- Also test roster.onTrackingProjectile(k) unified helper directly with real earth_spirit.intercept
  local fxBefore2 = createdFx
  assert(Roster.onTrackingProjectile({
   entindex_source_const = foe:entindex(),
   entindex_target_const = esHero:entindex(),
   is_attack = 1,
   move_speed = 777,
  }) == false and createdFx > fxBefore2, "roster.onTrackingProjectile must dispatch REAL earth_spirit.intercept")
  -- Projectile toward unmagnetized ally must NOT be intercepted
  local unmagAlly = makeUnit("npc_dota_hero_lina", makeVec(900, 900, 0), { team = 2, pid = 6, isRealHero = true })
  assert(Roster.onTrackingProjectile({
   entindex_source_const = foe:entindex(),
   entindex_target_const = unmagAlly:entindex(),
   is_attack = 1,
   move_speed = 777,
  }) == true, "Unmagnetized far ally projectile must pass through untouched")

  do
   local function fire(sender,dest,expected)
    local x=Roster.X
    local timer,cp=x.timer,ParticleManager.SetParticleControl
    local tick,done,shot,positions=nil,nil,createdFx+1,{}
    x.timer=function(_,delay,fn,cleanup)
     if delay==0 then tick,done=fn,cleanup end
    end
    ParticleManager.SetParticleControl=function(_,id,index,pos)
     if id==shot and index==0 then positions[#positions+1]=pos.x end
    end
    local hp,protected=expected:GetHealth(),dest:GetHealth()
    local accepted=dispatchProj({entindex_source_const=sender:entindex(),entindex_target_const=dest:entindex(),is_attack=1,move_speed=900})
    x.timer=timer
    assert(not accepted and tick and expected:GetHealth()==hp,"Replacement cannot damage on launch")
    for frame=1,150 do
     now=now+.02
     if not tick() then done() break end
    end
    ParticleManager.SetParticleControl=cp
    assert(dest:GetHealth()==protected and expected:GetHealth()==hp-100,"One hit on redirected target only")
    if sender==expected then
     local closest=math.min(unpack(positions))
     assert(closest<positions[1] and positions[#positions]>closest,"Both legs must be visible")
    end
   end
   fire(foe,esHero,foe)
   local marked=makeUnit("marked",makeVec(600,180,0),{team=3,winterFoe=true})
   local dest=makeUnit("far_target",makeVec(1200,0,0),{team=3,winterFoe=true})
   ally._ranged=true
   gripCast.GetCursorTarget=function() return marked end
   gripCast:OnSpellStart()
   fire(ally,dest,marked)
  end

  -- (k) SetModifierGainedFilter must NOT redundantly attach modifier_wc_frost_arrow_slow_bonus
  assert(#modFilters == 1, "Expected SetModifierGainedFilter registered")
  sfValues = { drow_ranger_2 = 10 }
  local faAb = drowHero:AddAbility("drow_ranger_frost_arrows", { caster = drowHero })
  modFilters[1].fn(modFilters[1].ctx, {
   name_const = "modifier_drow_ranger_frost_arrows_slow",
   entindex_caster_const = drowHero:entindex(),
   entindex_parent_const = foe:entindex(),
   entindex_ability_const = faAb:entindex(),
   duration = 1.5,
  })
  assert(not foe:HasModifier("modifier_wc_frost_arrow_slow_bonus"),
   "SetModifierGainedFilter must NOT duplicate modifier_wc_frost_arrow_slow_bonus (centralized in second_drow.applyFrostSlowBonus)")
  sfValues = {}
 end

 -- -------------------------------------------------------------------------
 -- 3. Gifts fast-tick list includes drow_ranger, wisp, silencer + real dt scaling
 -- -------------------------------------------------------------------------
 do
  local G = require("winter.gifts")
  assert(G.isFastTickHero("drow_ranger") == true, "drow_ranger must be in 0.03s fast-tick list")
  assert(G.isFastTickHero("wisp") == true, "wisp must be in 0.03s fast-tick list")
  assert(G.isFastTickHero("silencer") == true, "silencer must be in 0.03s fast-tick list")

  -- Silencer Arcane Curse ally heal scales by real elapsed 0.03s dt (NOT hardcoded 0.2s!)
  local sil = makeUnit("npc_dota_hero_silencer", makeVec(0, 0, 0), { team = 2, pid = 10, isRealHero = true })
  local ally = makeUnit("npc_dota_hero_sven", makeVec(50, 0, 0), { team = 2, pid = 11, isRealHero = true, hp = 100, maxHp = 1000 })
  local healed = {}
  local Roster = require("winter.roster")
  Roster.modules.silencer = {
   healCurseAlly = function(_, _, _, dt) healed[#healed + 1] = dt; return 45 * dt end,
   tick = function() end,
  }
  local sm = setmetatable({
   kind = "silencer", h = sil, on = { 1, 0, 0, 0 },
   _thinkInterval = 0.03, _lastThinkAt = now,
   buff = { [ally] = now + 5.0 }, temp = {}, words = {},
   has = modifier_winter_gifts.has,
   record = function() end,
  }, { __index = modifier_winter_gifts })
  now = now + 0.03
  sm:OnIntervalThink()
  assert(#healed == 1 and math.abs(healed[1] - 0.03) < 1e-6,
   "Silencer OnIntervalThink must pass real elapsed dt=0.03 to healCurseAlly (got " .. tostring(healed[1]) .. ")")
  -- Duplicate same-timestamp tick must yield thinkDt=0 (no double-tick burst)
  sm:OnIntervalThink()
  assert(#healed == 2 and healed[2] == 0,
   "Same-timestamp OnIntervalThink must pass thinkDt=0 (got " .. tostring(healed[2]) .. ")")

  -- Slow-walking Silencer (150 MS = 4.5u per 0.03s tick) over 315u must accumulate and extend Silent Army!
  sil.IsCurrentlyHorizontalMotionControlled = function() return false end
  sil:SetAbsOrigin(makeVec(0, 0, 0))
  local muteRem = 4.0
  local muteMod = {
   GetRemainingTime = function() return muteRem end,
   SetDuration = function(_, d) muteRem = d end,
  }
  local mutedFoe = makeUnit("npc_winter_wolf", makeVec(100, 0, 0), { team = 3, winterFoe = true })
  mutedFoe._mods.modifier_winter_mute = muteMod
  local origFoes = Roster.foes
  Roster.foes = function(_, _, _, fn) fn(mutedFoe) end
  local smWalk = setmetatable({
   kind = "silencer", h = sil, on = { 0, 0, 0, 1 },
   _thinkInterval = 0.03, _lastThinkAt = now,
   global = now + 5.0, globalMoveDist = 0, globalExtUsed = 0,
   globalLastPos = makeVec(0, 0, 0),
   buff = {}, temp = {}, words = {},
   has = modifier_winter_gifts.has,
   record = function() end,
  }, { __index = modifier_winter_gifts })
  local baseGlobal = smWalk.global
  for step = 1, 70 do
   now = now + 0.03
   sil:SetAbsOrigin(makeVec(step * 4.5, 0, 0))
   smWalk:OnIntervalThink()
  end
  assert(math.abs(smWalk.globalExtUsed - 0.25) < 1e-6,
   "Slow-walking Silencer (150 MS = 4.5u/tick over 315u) must extend Silent Army by 0.25s, got " .. tostring(smWalk.globalExtUsed))
  assert(math.abs((smWalk.global - baseGlobal) - 0.25) < 1e-6,
   "Silencer self.global must increase by 0.25s")
  assert(math.abs(muteRem - 4.25) < 1e-6,
   "modifier_winter_mute remaining duration must extend from 4.0s to 4.25s, got " .. tostring(muteRem))
  Roster.foes = origFoes

  -- Verify curseDpsBonus FIND_UNITS_EVERYWHERE scan is throttled by 0.2s accumulator
  local cursedFoe = makeUnit("npc_winter_wolf", makeVec(100, 0, 0), { team = 3, winterFoe = true, hp = 1000, maxHp = 1000 })
  cursedFoe._mods.modifier_silencer_curse_of_the_silent = { GetCaster = function() return sil end }
  sfValues = { silencer_1 = 50 }
  local foeScans = 0
  Roster.foes = function(_, _, _, fn) foeScans = foeScans + 1; fn(cursedFoe) end
  local smCurse = setmetatable({
   kind = "silencer", h = sil, on = { 0, 0, 0, 0 },
   _thinkInterval = 0.03, _lastThinkAt = now,
   buff = {}, temp = {}, words = {},
   has = modifier_winter_gifts.has,
   record = function() end,
  }, { __index = modifier_winter_gifts })
  for _ = 1, 7 do
   now = now + 0.03
   smCurse:OnIntervalThink()
  end
  assert(foeScans == 1, "Curse bonus scan must throttle to ~0.2s (1 scan in 7x0.03s=0.21s), got " .. tostring(foeScans))
  assert(math.abs((1000 - cursedFoe._hp) - (50 * 0.21)) < 1e-4,
   "Throttled curse bonus scan must preserve full accumulated DPS damage (10.5), got " .. tostring(1000 - cursedFoe._hp))
  Roster.foes = origFoes
  sfValues = {}
 end

 -- -------------------------------------------------------------------------
 -- 4. Batrider G2 Air Raid: slot 2 preserved per KB §3.19 + GetCooldown delegates to orig
 -- -------------------------------------------------------------------------
 do
  package.loaded["winter.modes"] = nil
  local Roster = require("winter.roster")
  Roster.modules.silencer = Roster.modules.silencer or {}
  Roster.modules.batrider = Roster.modules.batrider or {}
  local registeredSkills = {}
  local origSkill = Roster.skill
  Roster.skill = function(key, base, fn, custom)
   local cl = origSkill(key, base, fn, custom)
   registeredSkills[key] = cl
   return cl
  end
  require("winter.modes")(Roster)
  Roster.skill = origSkill

  local bat = makeUnit("npc_dota_hero_batrider", makeVec(0, 0, 0), { team = 2, pid = 20, isRealHero = true })
  local origFlame = bat:AddAbility("batrider_flamebreak", { caster = bat, cd = 17 })
  local wcFire = bat:AddAbility("wc_fire", { caster = bat, level = 4 })
  local wcSalvo = bat:AddAbility("wc_salvo", { caster = bat, level = 4, hidden = true })
  local airAb = bat:AddAbility("wc_airraid", { caster = bat, level = 4, cd = 24 })
  airAb.GetCooldown = nil
  setmetatable(airAb, { __index = registeredSkills.airraid })
  bat._slots[1] = origFlame
  bat._slots[2] = wcFire
  sfValues = { batrider_7 = -2 }
  assert(airAb:GetCooldown(1) == 15, "airraid:GetCooldown must delegate to batrider_flamebreak (17 - 2 = 15), got " .. tostring(airAb:GetCooldown(1)))
  sfValues = {}
  local bm = { kind = "batrider", h = bat, on = { 0, 1, 1, 1 } }
  bat._mods.modifier_winter_gifts = bm
  registeredSkills.airraid.OnSpellStart(airAb)
  assert(bm.air ~= nil and bat._slots[2] == wcSalvo and wcFire:IsHidden(),
   "Per KB §3.19, Batrider Air Raid must swap Firefly slot 2 to wc_salvo while airborne")
 end

 -- -------------------------------------------------------------------------
 -- 5. Bounty Hunter single-tracked Shuriken Toss: NO double-bounce!
 -- -------------------------------------------------------------------------
 do
  package.loaded["winter.hunter"] = nil
  local B = require("winter.hunter")
  local bh = makeUnit("npc_dota_hero_bounty_hunter", makeVec(0, 0, 0), { team = 2, pid = 30, isRealHero = true })
  bh:AddAbility("bounty_hunter_shuriken_toss", { caster = bh, level = 4, specials = { bonus_damage = 100, bounce_aoe = 1200, passthrough_width = 150 } })
  local tA = makeUnit("tA", makeVec(200, 0, 0), { team = 3, winterFoe = true, hp = 2000, maxHp = 2000 })
  local tB = makeUnit("tB", makeVec(500, 0, 0), { team = 3, winterFoe = true, hp = 2000, maxHp = 2000 })
  local bm = { kind = "bounty_hunter", h = bh, on = { 1, 0, 0, 0 }, marks = { [tA] = now + 10, [tB] = now + 10 }, pockets = {}, record = function() end, IsNull = function() return false end }
  bh._mods.modifier_winter_gifts = bm
  local toss = setmetatable({}, { __index = _G.wc_toss })
  toss.GetCaster = function() return bh end
  toss.GetCursorTarget = function() return tA end
  toss.IsNull = function() return false end
  toss.GetAbilityName = function() return "wc_toss" end
  toss.GetSpecialValueFor = function() return 0 end

  -- Only 1 tracked other target (tB): must bounce EXACTLY ONCE (no double-bounce!)
  projectiles = {}
  toss:OnSpellStart()
  toss:OnProjectileHit_ExtraData(tA, tA:GetAbsOrigin(), { flight = toss.serial })
  assert(#projectiles == 2, "Single tracked bounce target must spawn EXACTLY 1 bounce projectile (total 2), got " .. tostring(#projectiles))

  -- Add 2nd tracked target (tC): must split into 2 distinct bounces (tB and tC)!
  local tC = makeUnit("tC", makeVec(500, 200, 0), { team = 3, winterFoe = true, hp = 2000, maxHp = 2000 })
  bm.marks[tA] = now + 10
  bm.marks[tB] = now + 10
  bm.marks[tC] = now + 10
  projectiles = {}
  toss:OnSpellStart()
  toss:OnProjectileHit_ExtraData(tA, tA:GetAbsOrigin(), { flight = toss.serial })
  assert(#projectiles == 3, "Two tracked bounce targets must split into 2 distinct bounces (total 3), got " .. tostring(#projectiles))
  assert(projectiles[2].Target ~= projectiles[3].Target, "Split bounce projectiles must pick distinct targets")
  B.cleanup(bm)
 end

 print("[WC] check_pkg9_heroes_hooks passed")
 return true
end

function M.run()
 local savedG = {}
 for k, v in pairs(_G) do savedG[k] = v end
 local savedLoaded = {}
 for k, v in pairs(package.loaded) do savedLoaded[k] = v end

 local ok, err = pcall(runSuite)

 for k in pairs(_G) do if savedG[k] == nil then _G[k] = nil end end
 for k, v in pairs(savedG) do _G[k] = v end
 for k in pairs(package.loaded) do if savedLoaded[k] == nil then package.loaded[k] = nil end end
 for k, v in pairs(savedLoaded) do package.loaded[k] = v end

 if not ok then error(err, 0) end
 return true
end

if arg and arg[0] and arg[0]:gsub("\\", "/"):match("check_pkg9_heroes_hooks%.lua$") then
 local vs = arg[0]:gsub("\\", "/"):match("^(.*)/winter/check_pkg9_heroes_hooks%.lua$")
 if vs then
  package.path = vs .. "/?.lua;" .. vs .. "/?/init.lua;" .. package.path
 end
 M.run()
end

return M
