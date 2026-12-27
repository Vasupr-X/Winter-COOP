-- Behavioral regression tests for Track 1A: native hero wearables preservation,
-- Wardrobe EF_NODRAW hide/unhide, Mirror/Duel hero spawn integrity,
-- MegaMeepo stage-1 native KV replacement, and Enigma ambient particle lifecycle.

local M = {}

local ACTIVE_HEROES = {
 "primal_beast", "sven", "pudge", "lycan", "bounty_hunter", "juggernaut",
 "templar_assassin", "drow_ranger", "silencer", "puck", "lich", "techies",
 "brewmaster", "wisp", "batrider", "earth_spirit", "faceless_void", "chen",
 "rubick", -- deferred in roster, still overridden in npc_heroes_custom.txt
}

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {
  __add = function(a, b) return makeVec((a.x or 0) + (b.x or 0), (a.y or 0) + (b.y or 0), (a.z or 0) + (b.z or 0)) end,
  __sub = function(a, b) return makeVec((a.x or 0) - (b.x or 0), (a.y or 0) - (b.y or 0), (a.z or 0) - (b.z or 0)) end,
  __mul = function(a, s) return makeVec((a.x or 0) * s, (a.y or 0) * s, (a.z or 0) * s) end,
  __index = {
   Length2D = function(s) return math.sqrt((s.x or 0) * (s.x or 0) + (s.y or 0) * (s.y or 0)) end,
   Normalized = function(s)
    local l = math.sqrt((s.x or 0) * (s.x or 0) + (s.y or 0) * (s.y or 0) + (s.z or 0) * (s.z or 0))
    if l <= 1e-6 then return makeVec(1, 0, 0) end
    return makeVec(s.x / l, s.y / l, s.z / l)
   end,
  },
 }
 return setmetatable(v, mt)
end

local function makeWearableChild(cls, model, idx)
 local e = {
  _cls = cls,
  _model = model,
  _idx = idx,
  _null = false,
  _effects = 0,
  _color = nil,
  _next = nil,
  _parent = nil,
  _owner = nil,
  _addEffectsCalls = 0,
  _removeEffectsCalls = 0,
 }
 function e:IsNull() return self._null end
 function e:GetClassname() return self._cls end
 function e:GetModelName() return self._model end
 function e:entindex() return self._idx end
 function e:GetMoveParent() return self._parent end
 function e:GetOwnerEntity() return self._owner end
 function e:NextMovePeer() return self._next end
 function e:AddEffects(flag)
  self._addEffectsCalls = self._addEffectsCalls + 1
  if flag == 32 then self._effects = 32 else self._effects = flag end
 end
 function e:RemoveEffects(flag)
  self._removeEffectsCalls = self._removeEffectsCalls + 1
  if flag == 32 and self._effects == 32 then self._effects = 0 end
 end
 function e:SetRenderColor(r, g, b) self._color = { r, g, b } end
 return e
end

local function linkChildren(parent, children)
 for i, c in ipairs(children) do
  c._parent = parent
  c._owner = parent
  c._next = children[i + 1]
 end
 parent._firstChild = children[1]
end

local function makeHeroMock(heroKey, opts)
 opts = opts or {}
 local h = {
  _unitName = "npc_dota_hero_" .. heroKey,
  _model = opts.model or ("models/items/" .. heroKey .. "/arcana_base.vmdl"),
  _origModel = opts.model or ("models/items/" .. heroKey .. "/arcana_base.vmdl"),
  _null = false,
  _alive = true,
  _isHero = true,
  _team = opts.team or 2,
  _pos = opts.pos or makeVec(0, 0, 0),
  _fwd = makeVec(1, 0, 0),
  _hp = opts.hp or 1000,
  _maxHp = opts.maxHp or 1000,
  _mana = 400,
  _maxMana = 400,
  _level = 5,
  _setModelCalls = 0,
  _setOrigModelCalls = 0,
  _cosmeticDestroyed = 0,
  _color = nil,
  _firstChild = nil,
 }
 local cosmeticMod = {
  _null = false,
  IsNull = function(s) return s._null end,
  IsCosmetic = function() return true end,
  GetName = function() return "modifier_cosmetic_arcana_ambient" end,
  Destroy = function(s)
   s._null = true
   h._cosmeticDestroyed = h._cosmeticDestroyed + 1
  end,
 }
 function h:IsNull() return self._null end
 function h:IsAlive() return self._alive and not self._null end
 function h:IsRealHero() return self._isHero end
 function h:GetUnitName() return self._unitName end
 function h:GetModelName() return self._model end
 function h:SetModel(m) self._setModelCalls = self._setModelCalls + 1; self._model = m end
 function h:SetOriginalModel(m) self._setOrigModelCalls = self._setOrigModelCalls + 1; self._origModel = m end
 function h:GetAbsOrigin() return self._pos end
 function h:SetAbsOrigin(p) self._pos = p end
 function h:GetForwardVector() return self._fwd end
 function h:SetForwardVector(f) self._fwd = f end
 function h:FaceTowards() end
 function h:GetTeamNumber() return self._team end
 function h:SetTeam(t) self._team = t end
 function h:GetHealth() return self._hp end
 function h:SetHealth(v) self._hp = v end
 function h:GetMaxHealth() return self._maxHp end
 function h:SetMaxHealth(v) self._maxHp = v end
 function h:SetBaseMaxHealth(v) self._maxHp = v end
 function h:GetMana() return self._mana end
 function h:SetMana(v) self._mana = v end
 function h:GetMaxMana() return self._maxMana end
 function h:GetLevel() return self._level end
 function h:FirstMoveChild() return self._firstChild end
 function h:FindAllModifiers() return { cosmeticMod } end
 function h:HasModifier() return false end
 function h:AddNewModifier() return nil end
 function h:RemoveModifierByName() end
 function h:FindAbilityByName() return nil end
 function h:GetAbilityByIndex() return nil end
 function h:GetItemInSlot() return nil end
 function h:SetControllableByPlayer() end
 function h:SetRenderColor(r, g, b) self._color = { r, g, b } end
 function h:entindex() return 100 end
 function h:Purge() end
 function h:RespawnHero() self._alive = true end
 function h:StartGesture() end
 function h:EmitSound() end
 function h:StopSound() end
 function h:MoveToTargetToAttack() end
 local children = {
  makeWearableChild("dota_item_wearable", "models/items/" .. heroKey .. "/weapon.vmdl", 9001),
  makeWearableChild("econ_wearable", "models/items/" .. heroKey .. "/head.vmdl", 9002),
  makeWearableChild("wearable_item_server", "models/items/" .. heroKey .. "/armor.vmdl", 9003),
 }
 linkChildren(h, children)
 return h, children, cosmeticMod
end

function M.run()
 local gKeys = {
  "Vector", "GameRules", "Entities", "UTIL_Remove", "SpawnEntityFromTableSynchronous",
  "CreateUnitByName", "PrecacheModel", "PrecacheResource", "PrecacheUnitByNameSync",
  "ParticleManager", "PATTACH_ABSORIGIN_FOLLOW", "PATTACH_WORLDORIGIN", "PATTACH_POINT_FOLLOW",
  "DOTA_TEAM_GOODGUYS", "DOTA_TEAM_BADGUYS", "DAMAGE_TYPE_MAGICAL", "DAMAGE_TYPE_PURE",
  "ACT_DOTA_CAST_ABILITY_1", "ACT_DOTA_CAST_ABILITY_2", "ACT_DOTA_CAST_ABILITY_3", "ACT_DOTA_CAST_ABILITY_4",
  "ApplyDamage", "FindClearSpaceForUnit", "FindUnitsInRadius", "GetGroundPosition",
  "DoUniqueString", "LinkLuaModifier", "LUA_MODIFIER_MOTION_NONE", "LUA_MODIFIER_MOTION_HORIZONTAL",
  "StopSoundOn", "EmitSoundOnLocationWithCaster",
 }
 local savedG = {}
 for _, k in ipairs(gKeys) do savedG[k] = rawget(_G, k) end

 local mKeys = {
  "winter.wardrobe", "winter.trace", "winter.ai.mirror_copies", "winter.duels",
  "winter.encounters.meepo", "winter.encounters.common", "winter.encounters.registry",
  "winter.bosses.enigma", "winter.bosses.cast_driver", "winter.boss_immunity",
  "winter.arena_cfg", "winter.ai.player_profiler",
 }
 local savedLoaded = {}
 for _, k in ipairs(mKeys) do savedLoaded[k] = package.loaded[k] end

 local function restore()
  for _, k in ipairs(gKeys) do rawset(_G, k, savedG[k]) end
  for _, k in ipairs(mKeys) do package.loaded[k] = savedLoaded[k] end
 end

 local ok, err = pcall(function()
  local now = 10.0
  local removed = {}
  local spawnedProps = {}
  local precachedModels = {}
  local precachedParticles = {}
  local damageLog = {}
  local timers = {}
  local seq = 0

  _G.Vector = makeVec
  _G.DOTA_TEAM_GOODGUYS = 2
  _G.DOTA_TEAM_BADGUYS = 3
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.DAMAGE_TYPE_PURE = 4
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.PATTACH_WORLDORIGIN = 2
  _G.PATTACH_POINT_FOLLOW = 3
  _G.ACT_DOTA_CAST_ABILITY_1 = 1
  _G.ACT_DOTA_CAST_ABILITY_2 = 2
  _G.ACT_DOTA_CAST_ABILITY_3 = 3
  _G.ACT_DOTA_CAST_ABILITY_4 = 4
  _G.LUA_MODIFIER_MOTION_NONE = 0
  _G.LUA_MODIFIER_MOTION_HORIZONTAL = 1
  _G.LinkLuaModifier = function() end
  _G.DoUniqueString = function(p) seq = seq + 1; return tostring(p or "u") .. "_" .. seq end
  _G.GetGroundPosition = function(p) return p end
  _G.FindClearSpaceForUnit = function(u, p) if u and u.SetAbsOrigin then u:SetAbsOrigin(p) end end
  _G.FindUnitsInRadius = function() return {} end
  _G.StopSoundOn = function() end
  _G.EmitSoundOnLocationWithCaster = function() end
  _G.ApplyDamage = function(d) damageLog[#damageLog + 1] = d end
  _G.PrecacheModel = function(m) precachedModels[m] = true end
  _G.PrecacheResource = function(kind, path)
   if kind == "particle" then precachedParticles[path] = true end
  end
  _G.PrecacheUnitByNameSync = function() end
  _G.UTIL_Remove = function(e)
   removed[#removed + 1] = e
   if e then e._null = true end
  end
  _G.SpawnEntityFromTableSynchronous = function(cls, kv)
   local p = makeWearableChild(cls, kv and kv.model or "", 8000 + #spawnedProps)
   p.FollowEntity = function() end
   p.SetOwner = function() end
   spawnedProps[#spawnedProps + 1] = p
   return p
  end
  _G.Entities = {
   FindAllByClassname = function() return {} end,
  }
  _G.GameRules = {
   GetGameTime = function() return now end,
  }

  local fxSeq = 0
  local createdFx = {}
  local doubleRelease = {}
  _G.ParticleManager = {
   CreateParticle = function(_, path, attach, owner)
    fxSeq = fxSeq + 1
    createdFx[fxSeq] = { path = path, attach = attach, owner = owner, destroyed = false, released = false }
    return fxSeq
   end,
   SetParticleControl = function() end,
   SetParticleControlEnt = function() end,
   DestroyParticle = function(_, id)
    local r = createdFx[id]
    if r then r.destroyed = true end
   end,
   ReleaseParticleIndex = function(_, id)
    local r = createdFx[id]
    if not r or r.released then doubleRelease[#doubleRelease + 1] = id return end
    r.released = true
   end,
  }

  package.loaded["winter.trace"] = {
   event = function() end,
   note = function() end,
   log = function() end,
   entityCreate = function() end,
   entityRemove = function() end,
   particleDestroy = function() end,
  }

  for _, k in ipairs({ "winter.wardrobe", "winter.ai.mirror_copies", "winter.duels", "winter.encounters.meepo", "winter.bosses.enigma" }) do
   package.loaded[k] = nil
  end

  local W = require("winter.wardrobe")
  assert(W.PRESERVE_NATIVE_HERO_WEARABLES == true, "PRESERVE_NATIVE_HERO_WEARABLES must default to true")

  -- 1. All 18 active heroes (+ deferred rubick): equip & strip must NEVER remove native wearables or override Arcana/Persona model
  for _, heroKey in ipairs(ACTIVE_HEROES) do
   local h, children, cosmeticMod = makeHeroMock(heroKey)
   local beforeModel = h._model
   removed = {}
   spawnedProps = {}
   W.equip(h, heroKey)
   W.strip(h)
   assert(#removed == 0, heroKey .. ": UTIL_Remove called " .. #removed .. " times")
   assert(#spawnedProps == 0, heroKey .. ": SpawnEntityFromTableSynchronous called " .. #spawnedProps .. " times")
   assert(h._setModelCalls == 0 and h._setOrigModelCalls == 0, heroKey .. ": SetModel/SetOriginalModel called")
   assert(h._model == beforeModel, heroKey .. ": Arcana/Persona model overwritten")
   assert(h._cosmeticDestroyed == 0 and not cosmeticMod:IsNull(), heroKey .. ": cosmetic modifier destroyed")
   assert(h.wcOutfit == nil, heroKey .. ": wcOutfit must remain nil on playable hero")
   for _, c in ipairs(children) do
    assert(not c:IsNull(), heroKey .. ": native wearable deleted: " .. c:GetClassname())
    assert(c._effects == 0 and c._addEffectsCalls == 0, heroKey .. ": native wearable hidden by equip/strip")
   end
  end

  -- 2. Wardrobe.hide toggles EF_NODRAW (32) cleanly on native wearables without deleting them
  do
   local h, children = makeHeroMock("sven")
   removed = {}
   W.hide(h, true)
   W.hide(h, true) -- repeated idempotency
   assert(#removed == 0, "Wardrobe.hide(true) must never delete native wearables")
   for _, c in ipairs(children) do
    assert(not c:IsNull() and c._effects == 32, "Wardrobe.hide(true) must set EF_NODRAW on " .. c:GetClassname())
   end
   W.hide(h, false)
   W.hide(h, false) -- repeated idempotency
   assert(#removed == 0, "Wardrobe.hide(false) must never delete native wearables")
   for _, c in ipairs(children) do
    assert(not c:IsNull() and c._effects == 0, "Wardrobe.hide(false) must clear EF_NODRAW on " .. c:GetClassname())
   end

   -- Wardrobe.clear restores visibility on hidden native wearables and removes ONLY addon-owned props
   local ownedProp = makeWearableChild("dota_item_wearable", "models/test/owned.vmdl", 9500)
   ownedProp._wcOwnedWearable = true
   local foreignProp = makeWearableChild("dota_item_wearable", "models/test/foreign.vmdl", 9501)
   foreignProp._wcOwnedWearable = false
   h.wcOutfit = { ownedProp, foreignProp }
   W.hide(h, true)
   for _, c in ipairs(children) do assert(c._effects == 32) end
   W.clear(h)
   for _, c in ipairs(children) do
    assert(not c:IsNull() and c._effects == 0, "Wardrobe.clear must unhide native wearable without deleting it")
   end
   assert(ownedProp:IsNull(), "Wardrobe.clear must remove addon-owned wcOutfit prop")
   assert(not foreignProp:IsNull(), "Wardrobe.clear must NOT remove non-owned wearable")

   -- Wardrobe.setColor tints body AND native wearables
   W.setColor(h, 150, 195, 255)
   assert(h._color and h._color[1] == 150 and h._color[2] == 195 and h._color[3] == 255)
   for _, c in ipairs(children) do
    assert(c._color and c._color[1] == 150 and c._color[2] == 195 and c._color[3] == 255, "setColor must tint native wearables")
   end

   -- Wardrobe.hide survives AddEffects/RemoveEffects throwing errors (pcall guard)
   local throwingChild = makeWearableChild("dota_item_wearable", "models/test/throw.vmdl", 9599)
   throwingChild.AddEffects = function() error("engine AddEffects failure") end
   throwingChild.RemoveEffects = function() error("engine RemoveEffects failure") end
   local th = makeHeroMock("sven")
   linkChildren(th, { throwingChild })
   W.hide(th, true)
   W.hide(th, false)
  end

  -- 2b. Lycan with native wearables + modifier_lycan_shapeshift must NOT have wearables hidden by EF_NODRAW
  do
   local snapG, snapL = {}, {}
   for k, v in pairs(_G) do snapG[k] = v end
   for k, v in pairs(package.loaded) do snapL[k] = v end
   local okLy, errLy = pcall(function()
    _G.class = function(base)
     local c = {}
     c.__index = c
     if base then setmetatable(c, { __index = base }) end
     return c
    end
    _G.IsServer = function() return true end
    for i, name in ipairs({
     "MODIFIER_PROPERTY_STATS_INTELLECT_BONUS", "MODIFIER_STATE_DISARMED", "MODIFIER_STATE_SILENCED",
     "MODIFIER_EVENT_ON_SPENT_MANA", "MODIFIER_PROPERTY_ATTACK_POINT_CONSTANT", "MODIFIER_EVENT_ON_ATTACK",
     "MODIFIER_EVENT_ON_ATTACK_FAIL", "MODIFIER_PROPERTY_PROJECTILE_NAME", "MODIFIER_PROPERTY_MIN_HEALTH",
     "MODIFIER_EVENT_ON_TAKEDAMAGE", "MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE", "MODIFIER_PROPERTY_STATS_STRENGTH_BONUS",
     "MODIFIER_EVENT_ON_ATTACK_LANDED", "MODIFIER_EVENT_ON_ATTACK_START", "MODIFIER_EVENT_ON_ABILITY_EXECUTED",
     "MODIFIER_EVENT_ON_DEATH", "MODIFIER_PROPERTY_HEALTH_REGEN_CONSTANT", "MODIFIER_PROPERTY_TOTALDAMAGEOUTGOING_PERCENTAGE",
    }) do rawset(_G, name, i) end
    package.loaded["winter.mode_cfg"] = { cfg = function() return { allowToggleAnytime = true } end, defaultFlags = function() return { 1, 1, 1, 1 } end, maxGifts = function() return 4 end }
    package.loaded["winter.roster"] = { call = function() return nil end, modules = {} }
    package.loaded["winter.third"] = { B = { discount = function() return 0 end }, status = function() return nil end }
    package.loaded["winter.second"] = { lycan = { tick = function() end }, status = function() return nil end }
    package.loaded["winter.pack"] = { tick = function() end }
    package.loaded["winter.boss_immunity"] = {}
    package.loaded["winter.common_gifts"] = { playerState = {} }
    package.loaded["winter.gifts"] = nil
    require("winter.gifts")
    local lycan, lyChildren = makeHeroMock("lycan")
    lycan.HasModifier = function(_, modName) return modName == "modifier_lycan_shapeshift" end
    assert(lycan.wcOutfit == nil)
    local gm = setmetatable({
     kind = "lycan", h = lycan, on = { 1, 1, 1, 1 },
     has = modifier_winter_gifts.has,
    }, { __index = modifier_winter_gifts })
    gm:OnIntervalThink()
    for _, c in ipairs(lyChildren) do
     assert(c._effects == 0 and c._addEffectsCalls == 0,
      "Lycan Shapeshift with native wearables (wcOutfit==nil) must NOT set EF_NODRAW on " .. c:GetClassname())
    end
   end)
   for k in pairs(_G) do if snapG[k] == nil then _G[k] = nil end end
   for k, v in pairs(snapG) do _G[k] = v end
   for k in pairs(package.loaded) do if snapL[k] == nil then package.loaded[k] = nil end end
   for k, v in pairs(snapL) do package.loaded[k] = v end
   if not okLy then error(errLy, 0) end
  end

  -- 3. Mirror Copy & Duel hero spawn keep native wearables intact
  do
   local spawnedHero, spawnedChildren
   _G.CreateUnitByName = function(name, pos, _, _, _, team)
    local key = name:gsub("^npc_dota_hero_", "")
    local h, children = makeHeroMock(key, { team = team, pos = pos })
    spawnedHero, spawnedChildren = h, children
    return h
   end
   removed = {}
   spawnedProps = {}
   local Mirror = require("winter.ai.mirror_copies")
   local copy = Mirror.spawnCopyEntity({ unitName = "npc_dota_hero_drow_ranger", level = 5, abilities = {}, items = {} }, makeVec(10, 20, 0))
   assert(copy == spawnedHero and #removed == 0 and #spawnedProps == 0, "Mirror copy must keep native wearables")
   assert(copy._setModelCalls == 0 and copy._setOrigModelCalls == 0 and copy.wcOutfit == nil)
   for _, c in ipairs(spawnedChildren) do assert(not c:IsNull()) end

   -- Force Duels fallback path (Mirror.spawnCopyEntity absent)
   package.loaded["winter.ai.mirror_copies"] = {}
   package.loaded["winter.duels"] = nil
   local Duels = require("winter.duels")
   local p0 = makeHeroMock("juggernaut", { team = 2 })
   removed = {}
   spawnedProps = {}
   Duels.start({ [0] = p0 }, 10.0, { x = 0, y = 0, z = 0 })
   local bot = Duels.state.sparringUnit
   assert(bot == spawnedHero and bot.wcSparringBot == true and bot.winterFoe == true)
   assert(#removed == 0 and #spawnedProps == 0, "Duel sparring bot must keep native wearables")
   assert(bot._setModelCalls == 0 and bot._setOrigModelCalls == 0 and bot.wcOutfit == nil)
   for _, c in ipairs(spawnedChildren) do assert(not c:IsNull()) end
   Duels.stop()
  end

  -- 4. MegaMeepo stage-1 transition replaces entity with KV npc_winter_meepo (0 equipUnit, 0 SetModel, exact tracking)
  do
   local equipUnitCalls = 0
   local origEquipUnit = W.equipUnit
   W.equipUnit = function(...) equipUnitCalls = equipUnitCalls + 1; return origEquipUnit(...) end

   local spawnCalls = {}
   local opOrder = {}
   local failNextMeepo = false
   local createdMeepo = nil
   local heroTarget = makeHeroMock("sven", { team = 2, pos = makeVec(300, 0, 0) })
   local attackOrderedTarget = nil
   local origRemove = _G.UTIL_Remove
   local origFindClear = _G.FindClearSpaceForUnit
   _G.UTIL_Remove = function(e)
    if e and e.GetUnitName and e:GetUnitName() == "npc_winter_megameepo" then
     opOrder[#opOrder + 1] = "UTIL_Remove:" .. tostring(e:entindex())
    end
    return origRemove(e)
   end
   _G.FindClearSpaceForUnit = function(u, p, b)
    opOrder[#opOrder + 1] = "FindClearSpaceForUnit:" .. tostring(u and u.GetUnitName and u:GetUnitName())
    return origFindClear(u, p, b)
   end

   _G.CreateUnitByName = function(name, pos, findClearSpace, owner, _, team)
    spawnCalls[#spawnCalls + 1] = { name = name, pos = pos, findClearSpace = findClearSpace, owner = owner, team = team }
    local myEntIdx = 4000 + #spawnCalls
    if name == "npc_winter_meepo" and failNextMeepo then return nil end
    local u = {
     _name = name, _pos = pos, _team = team, _fwd = nil, _hp = 520, _maxHp = 520,
     _null = false, _alive = true, _mods = {}, _attackTarget = nil,
     IsNull = function(s) return s._null end,
     IsAlive = function(s) return s._alive and not s._null end,
     GetUnitName = function(s) return s._name end,
     GetAbsOrigin = function(s) return s._pos end,
     SetAbsOrigin = function(s, p) s._pos = p end,
     GetForwardVector = function(s) return s._fwd end,
     SetForwardVector = function(s, f) s._fwd = f end,
     FaceTowards = function() end,
     GetTeamNumber = function(s) return s._team end,
     SetTeam = function(s, t) s._team = t end,
     GetHealth = function(s) return s._hp end,
     SetHealth = function(s, v) s._hp = v end,
     GetMaxHealth = function(s) return s._maxHp end,
     SetMaxHealth = function(s, v) s._maxHp = v end,
     SetBaseMaxHealth = function(s, v) s._maxHp = v end,
     GetAttackTarget = function(s) return s._attackTarget end,
     MoveToTargetToAttack = function(s, tgt) s._attackTarget = tgt; attackOrderedTarget = tgt end,
     AddNewModifier = function(s, _, _, modName)
      local m = { _stacks = 0, SetStackCount = function(ms, n) ms._stacks = n end, GetStackCount = function(ms) return ms._stacks end }
      s._mods[modName] = m
      return m
     end,
     FindModifierByName = function(s, modName) return s._mods[modName] end,
     StartGesture = function() end,
     EmitSound = function() end,
     entindex = function() return myEntIdx end,
    }
    if name == "npc_winter_meepo" and not createdMeepo then createdMeepo = u end
    return u
   end

   local mega = {
    _name = "npc_winter_megameepo", _pos = makeVec(50, 80, 0), _fwd = makeVec(0, 1, 0),
    _team = 3, _hp = 1350, _maxHp = 2400, _null = false, _alive = true, _mods = {},
    _setModelCalls = 0, _setOrigModelCalls = 0,
    winterFoe = true, wc = "megameepo", captain = true, wcCategory = "captain",
    wcRole = "captain", wcGroupId = "grp_meepo_1", wcTags = { "test" }, wcAiPaused = true,
    wcTestUnit = true, wcTestKind = "megameepo", wcTestSide = "enemy",
    _attackTarget = heroTarget,
    IsNull = function(s) return s._null end,
    IsAlive = function(s) return s._alive and not s._null end,
    GetUnitName = function(s) return s._name end,
    GetAbsOrigin = function(s) return s._pos end,
    GetForwardVector = function(s) return s._fwd end,
    SetForwardVector = function(s, f) s._fwd = f end,
    SetModel = function(s) s._setModelCalls = s._setModelCalls + 1 end,
    SetOriginalModel = function(s) s._setOrigModelCalls = s._setOrigModelCalls + 1 end,
    FaceTowards = function() end,
    GetTeamNumber = function(s) return s._team end,
    GetHealth = function(s) return s._hp end,
    GetMaxHealth = function(s) return s._maxHp end,
    GetAttackTarget = function(s) return s._attackTarget end,
    AddNewModifier = function(s, _, _, modName)
     local m = { _stacks = 0, SetStackCount = function(ms, n) ms._stacks = n end, GetStackCount = function(ms) return ms._stacks end }
     s._mods[modName] = m
     return m
    end,
    FindModifierByName = function(s, modName) return s._mods[modName] end,
    StartGesture = function() end,
    EmitSound = function() end,
    entindex = function() return 3001 end,
   }

   _G.GameRules.WinterTestTools = {
    spawnedUnits = { mega },
    selectedUnit = { [0] = 3001 },
   }
   local invalidated = 0
   local spawnedUnitsAtLand = {}
   local lastHazard = nil
   local removedHazards = {}
   local fakeEM = {
    arena = { foes = { mega }, units = { mega }, center = makeVec(0, 0, 0) },
    tempEntities = { { ent = mega, tag = "megameepo" } },
    world = { invalidate = function() invalidated = invalidated + 1 end },
    objects = {},
    registerHazard = function(_, h) lastHazard = h; return { id = "hz_1" } end,
    removeHazard = function(_, id) removedHazards[#removedHazards + 1] = id end,
    trackEntity = function(s, ent, tag) s.tempEntities[#s.tempEntities + 1] = { ent = ent, tag = tag } end,
    spawnUnit = function(_, kind, pos, opts) spawnedUnitsAtLand[#spawnedUnitsAtLand + 1] = { kind = kind, pos = pos, opts = opts } end,
   }
   package.loaded["winter.arena_cfg"] = {
    courtLimit = function() return 1720 end,
    clampPointToCourt = function(_, p)
     return makeVec(math.max(-1720, math.min(1720, p.x)), math.max(-1720, math.min(1720, p.y)), p.z or 0)
    end,
   }
   local activeTimers = {}
   package.loaded["winter.encounters.registry"] = { register = function() end }
   package.loaded["winter.encounters.common"] = {
    getEM = function() return fakeEM end,
    isValid = function(u) return u and (not u.IsNull or not u:IsNull()) end,
    isAlive = function(u) return u and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive()) end,
    getPos = function(u) return u:GetAbsOrigin() end,
    toVector = function(p) return makeVec(p.x, p.y, p.z) end,
    groundPos = function(p) return makeVec(p.x, p.y, p.z) end,
    dist2D = function(a, b) return (makeVec(a.x, a.y, 0) - makeVec(b.x, b.y, 0)):Length2D() end,
    flatDir = function(a, b) return (makeVec(b.x - a.x, b.y - a.y, 0)):Normalized() end,
    findNearestHero = function() return heroTarget, 250 end,
    findOpposingHeroes = function() return { heroTarget } end,
    now = function() return now end,
    createParticle = function() return 1 end,
    popParticle = function() end,
    cutParticle = function() end,
    playSound = function() end,
    scheduleTimer = function(bucket, delay, fn, onDone)
     local rec = { fn = fn, onDone = onDone, cancelled = false, nextAt = now + delay }
     bucket[#bucket + 1] = rec
     activeTimers[#activeTimers + 1] = rec
     return function() rec.cancelled = true end
    end,
    cancelBucket = function(bucket)
     for _, rec in ipairs(bucket or {}) do rec.cancelled = true end
    end,
    clearSession = function() end,
   }
   package.loaded["winter.encounters.meepo"] = nil
   local Meepo = require("winter.encounters.meepo")
   Meepo.setupMega(mega)
   Meepo.runtime.megaState[mega].stack = 2
   removed = {}
   damageLog = {}
   local okF, _, flingRec = Meepo.castMegaFling(mega, heroTarget, false)
   assert(okF == true and flingRec ~= nil, "Stage-1 castMegaFling must succeed")
   assert(equipUnitCalls == 0, "MegaMeepo stage-1 must call Wardrobe.equipUnit 0 times, got " .. equipUnitCalls)
   assert(mega._setModelCalls == 0 and mega._setOrigModelCalls == 0, "MegaMeepo stage-1 must not call SetModel/SetOriginalModel")
   assert(createdMeepo ~= nil and createdMeepo:GetUnitName() == "npc_winter_meepo", "Stage-1 must spawn KV npc_winter_meepo")
   assert(spawnCalls[1].findClearSpace == false, "Replacement npc_winter_meepo must spawn with bFindClearSpace=false")
   assert(opOrder[1] == "UTIL_Remove:3001" and opOrder[2] == "FindClearSpaceForUnit:npc_winter_meepo",
    "FindClearSpaceForUnit must run strictly AFTER UTIL_Remove(mega)")
   assert(createdMeepo._pos.x == 50 and createdMeepo._pos.y == 80, "Replacement must preserve origin")
   assert(createdMeepo._fwd.x == 0 and createdMeepo._fwd.y == 1, "Replacement must preserve facing")
   assert(createdMeepo._hp == 1350 and createdMeepo._maxHp == 2400, "Replacement must preserve HP and maxHP")
   assert(createdMeepo._team == 3 and createdMeepo.winterFoe == true and createdMeepo.wc == "meepo", "Replacement must preserve team/winterFoe and switch wc='meepo'")
   assert(createdMeepo.captain == true and createdMeepo.wcCategory == "captain" and createdMeepo.wcRole == "captain" and createdMeepo.wcGroupId == "grp_meepo_1" and createdMeepo.wcAiPaused == true)
   assert(createdMeepo.wcTestUnit == true and createdMeepo.wcTestKind == "megameepo" and createdMeepo.wcTestSide == "enemy",
    "Replacement must copy wcTestUnit/wcTestKind/wcTestSide")
   assert(_G.GameRules.WinterTestTools.spawnedUnits[1] == createdMeepo, "TestTools.spawnedUnits must remap mega -> replacement")
   assert(_G.GameRules.WinterTestTools.selectedUnit[0] == createdMeepo:entindex(), "TestTools.selectedUnit[0] must remap mega entindex -> replacement entindex")
   assert(attackOrderedTarget == heroTarget, "Replacement must preserve aggro target")
   assert(#fakeEM.arena.foes == 1 and fakeEM.arena.foes[1] == createdMeepo, "arena.foes must swap mega -> replacement in place")
   assert(#fakeEM.arena.units == 1 and fakeEM.arena.units[1] == createdMeepo, "arena.units must swap mega -> replacement in place")
   assert(#fakeEM.tempEntities == 1 and fakeEM.tempEntities[1].ent == createdMeepo, "tempEntities must swap mega -> replacement in place")
   assert(invalidated >= 1, "EM.world:invalidate must be called")
   assert(Meepo.runtime.megaState[mega] == nil, "megaState[mega] must be cleared")
   assert(mega:IsNull(), "Old mega must be removed via UTIL_Remove")
   assert(flingRec.owner == createdMeepo, "flingRec.owner must reference live replacement")

   -- Advance fling timer to landing and verify attacker is live replacement (not removed mega)
   now = now + 1.0
   for _, rec in ipairs(activeTimers) do
    if not rec.cancelled and rec.fn then rec.fn() end
   end
   assert(#damageLog == 1 and damageLog[1].attacker == createdMeepo, "Fling landing ApplyDamage must credit live replacement")
   assert(#spawnedUnitsAtLand == 1, "Fling landing must spawn thrown Meepo")

   -- Mid-fling death test (via onUnitDied): cancels landing, cleans up arcEnt & hazard, 0 damage, 0 spawns
   -- Also verifies landRaw clamping to ArenaCfg court limit (1720).
   local megaMid = {
    _name = "npc_winter_megameepo", _pos = makeVec(1600, 0, 0), _fwd = makeVec(1, 0, 0),
    _team = 3, _hp = 1500, _maxHp = 2400, _null = false, _alive = true, _mods = {},
    IsNull = function(s) return s._null end,
    IsAlive = function(s) return s._alive and not s._null end,
    GetUnitName = function(s) return s._name end,
    GetAbsOrigin = function(s) return s._pos end,
    GetForwardVector = function(s) return s._fwd end,
    GetTeamNumber = function(s) return s._team end,
    GetHealth = function(s) return s._hp end,
    GetMaxHealth = function(s) return s._maxHp end,
    FaceTowards = function() end,
    StartGesture = function() end,
    EmitSound = function() end,
    AddNewModifier = function(s, _, _, modName)
     local m = { _stacks = 0, SetStackCount = function(ms, n) ms._stacks = n end }
     s._mods[modName] = m; return m
    end,
    FindModifierByName = function(s, modName) return s._mods[modName] end,
   }
   local farHero = makeHeroMock("sven", { team = 2, pos = makeVec(2300, 0, 0) })
   Meepo.setupMega(megaMid)
   Meepo.runtime.megaState[megaMid].stack = 4
   damageLog = {}
   spawnedUnitsAtLand = {}
   removedHazards = {}
   activeTimers = {}
   local okMid, _, midFling = Meepo.castMegaFling(megaMid, farHero, true)
   assert(okMid == true and midFling ~= nil)
   assert(lastHazard and lastHazard.pos.x <= 1720, "MegaMeepo Fling landing position must be clamped to courtLimit (1720)")
   local arcRef = midFling.arcEnt
   megaMid._alive = false
   Meepo.onUnitDied(megaMid)
   assert(midFling.cleaned == true, "onUnitDied must cancel active fling owned by dead MegaMeepo")
   assert(arcRef == nil or arcRef:IsNull(), "onUnitDied must remove active fling arcEnt")
   assert(#removedHazards == 1, "onUnitDied must remove active fling hazard")
   now = now + 1.0
   for _, rec in ipairs(activeTimers) do
    if not rec.cancelled and rec.fn then rec.fn() end
   end
   assert(#damageLog == 0 and #spawnedUnitsAtLand == 0, "Dead MegaMeepo mid-fling must deal 0 damage and spawn 0 Meepos at landing")

   -- Mid-fling death WITHOUT onUnitDied (timer guard catches dead caster directly)
   local megaMid2 = {
    _name = "npc_winter_megameepo", _pos = makeVec(0, 0, 0), _fwd = makeVec(1, 0, 0),
    _team = 3, _hp = 1500, _maxHp = 2400, _null = false, _alive = true, _mods = {},
    IsNull = function(s) return s._null end,
    IsAlive = function(s) return s._alive and not s._null end,
    GetUnitName = function(s) return s._name end,
    GetAbsOrigin = function(s) return s._pos end,
    GetForwardVector = function(s) return s._fwd end,
    GetTeamNumber = function(s) return s._team end,
    GetHealth = function(s) return s._hp end,
    GetMaxHealth = function(s) return s._maxHp end,
    FaceTowards = function() end,
    StartGesture = function() end,
    EmitSound = function() end,
    AddNewModifier = function(s, _, _, modName)
     local m = { _stacks = 0, SetStackCount = function(ms, n) ms._stacks = n end }
     s._mods[modName] = m; return m
    end,
    FindModifierByName = function(s, modName) return s._mods[modName] end,
   }
   Meepo.setupMega(megaMid2)
   Meepo.runtime.megaState[megaMid2].stack = 4
   activeTimers = {}
   local okMid2, _, midFling2 = Meepo.castMegaFling(megaMid2, heroTarget, false)
   assert(okMid2 == true and midFling2 ~= nil)
   megaMid2._alive = false
   now = now + 1.0
   for _, rec in ipairs(activeTimers) do
    if not rec.cancelled and rec.fn then rec.fn() end
   end
   assert(midFling2.cleaned == true and #damageLog == 0 and #spawnedUnitsAtLand == 0,
    "Landing timer guard must cancel fling and deal 0 damage/spawns if caster died mid-fling")

   _G.GameRules.WinterTestTools = nil
   _G.UTIL_Remove = origRemove
   _G.FindClearSpaceForUnit = origFindClear

   -- Safe fallback when CreateUnitByName returns nil: old mega must NOT be removed
   local mega2 = {
    _name = "npc_winter_megameepo", _pos = makeVec(0, 0, 0), _fwd = makeVec(1, 0, 0),
    _team = 3, _hp = 1000, _maxHp = 2400, _null = false, _alive = true, _mods = {},
    IsNull = function(s) return s._null end,
    IsAlive = function(s) return s._alive and not s._null end,
    GetUnitName = function(s) return s._name end,
    GetAbsOrigin = function(s) return s._pos end,
    GetForwardVector = function(s) return s._fwd end,
    GetTeamNumber = function(s) return s._team end,
    GetHealth = function(s) return s._hp end,
    GetMaxHealth = function(s) return s._maxHp end,
    FaceTowards = function() end,
    StartGesture = function() end,
    EmitSound = function() end,
    AddNewModifier = function(s, _, _, modName)
     local m = { _stacks = 0, SetStackCount = function(ms, n) ms._stacks = n end }
     s._mods[modName] = m; return m
    end,
    FindModifierByName = function(s, modName) return s._mods[modName] end,
   }
   Meepo.setupMega(mega2)
   Meepo.runtime.megaState[mega2].stack = 2
   failNextMeepo = true
   Meepo.castMegaFling(mega2, heroTarget, false)
   assert(not mega2:IsNull(), "If replacement spawn fails, old mega must NOT be removed")
   Meepo.clearAll()
   W.equipUnit = origEquipUnit
  end

  -- 5. Enigma ambient particles attached on spawn, precached, and released cleanly on death and cleanup
  do
   local registeredSpec = nil
   package.loaded["winter.encounters.registry"] = {
    register = function(spec) registeredSpec = spec end,
   }
   package.loaded["winter.bosses.cast_driver"] = {
    register = function() end,
    tick = function() return nil end,
    choose = function() return nil end,
    issue = function() end,
    think = function() end,
    damage = function() end,
   }
   package.loaded["winter.boss_immunity"] = { apply = function() end }
   package.loaded["winter.arena_cfg"] = {
    active = function() return { bossSpawns = { defaultOffsetY = 650 } } end,
    courtLimit = function() return 1800 end,
    clampPointToCourt = function(_, p) return p end,
   }
   local bossEnt = nil
   _G.CreateUnitByName = function(name, pos, _, _, _, team)
    bossEnt = makeHeroMock("enigma", { team = team, pos = pos })
    bossEnt._unitName = name
    bossEnt._isHero = false
    return bossEnt
   end

   package.loaded["winter.bosses.enigma"] = nil
   local Enigma = require("winter.bosses.enigma")
   Enigma.precache({})
   assert(precachedParticles["particles/units/heroes/hero_enigma/enigma_ambient_eyes.vpcf"], "enigma_ambient_eyes.vpcf must be precached")
   assert(precachedParticles["particles/units/heroes/hero_enigma/enigma_ambient_body.vpcf"], "enigma_ambient_body.vpcf must be precached")
   Enigma.init()
   assert(registeredSpec ~= nil and registeredSpec.id == "boss_enigma")

   local trackedParticles = {}
   local releasedIds = {}
   local mgr = {
    arena = { center = makeVec(0, 0, 0), foes = {} },
    bosses = { getBoss = function() return {} end },
    trackEntity = function() end,
    trackParticle = function(_, id) trackedParticles[#trackedParticles + 1] = id; return id end,
    releaseParticle = function(_, id)
     for i = #trackedParticles, 1, -1 do
      if trackedParticles[i] == id then
       table.remove(trackedParticles, i)
       releasedIds[#releasedIds + 1] = id
       ParticleManager:DestroyParticle(id, false)
       ParticleManager:ReleaseParticleIndex(id)
       return true
      end
     end
     return false
    end,
   }

   -- Test spawn -> onCleanup
   local encState = {}
   createdFx = {}
   doubleRelease = {}
   fxSeq = 0
   registeredSpec.onStart(mgr, encState)
   local seenEyes, seenBody = false, false
   for _, r in pairs(createdFx) do
    if r.path == "particles/units/heroes/hero_enigma/enigma_ambient_eyes.vpcf" and r.owner == bossEnt then seenEyes = true end
    if r.path == "particles/units/heroes/hero_enigma/enigma_ambient_body.vpcf" and r.owner == bossEnt then seenBody = true end
   end
   assert(seenEyes and seenBody, "Enigma onStart must attach ambient eyes and body particles to boss")
   assert(#trackedParticles == 2, "Both Enigma ambient particles must be tracked")
   registeredSpec.onCleanup(mgr, encState)
   assert(#trackedParticles == 0 and #releasedIds == 2 and #doubleRelease == 0, "Enigma onCleanup must release both ambient particles once")

   -- Test spawn -> boss dies in onTick -> onCleanup (idempotent, zero double-release)
   local encState2 = {}
   createdFx = {}
   doubleRelease = {}
   releasedIds = {}
   fxSeq = 0
   registeredSpec.onStart(mgr, encState2)
   assert(#trackedParticles == 2)
   bossEnt._alive = false
   registeredSpec.onTick(mgr, encState2, 0.1, {})
   assert(#trackedParticles == 0 and #releasedIds == 2, "Enigma death in onTick must release both ambient particles")
   registeredSpec.onCleanup(mgr, encState2)
   assert(#releasedIds == 2 and #doubleRelease == 0, "Subsequent onCleanup must not double-release ambient particles")
  end
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] check_hero_models_wardrobe passed (19 heroes, hide/unhide/clear/tint, mirror/duel, megameepo stage-1, enigma ambient)")
 return true
end

local isMain = false
if debug and debug.getinfo then
 local info = debug.getinfo(3, "S")
 isMain = (info == nil)
end
if isMain then
 local scriptDir = ""
 if arg and arg[0] then
  scriptDir = arg[0]:match("^(.*)[/\\][^/\\]+$") or "."
 end
 local vscriptsDir = scriptDir:gsub("[/\\]winter$", "")
 package.path = vscriptsDir .. "/?.lua;" .. scriptDir .. "/?.lua;" .. package.path
 M.run()
end

return M
