-- Self-contained behavioral checks for Lycan R7 fixes:
-- (a) Innate Vampiric Mark (apply/refresh/expiry/heal filtering/anti-recursion)
-- (b) G1 Howl Frenzy (no MinHealth=1 death immunity, no Shapeshift gate, G2 Wolf Sacrifice works during Frenzy)
-- (c) G4 Predator Pounce short audio & L.cleanup(m) modifier/timer/state teardown
-- Exposes return { run = function() ... end } and restores all globals / package.loaded on exit.

local function run()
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
  function mt:Length2D() return math.sqrt(self.x * self.x + self.y * self.y) end
  function mt:Normalized()
   local len = math.sqrt(self.x * self.x + self.y * self.y + self.z * self.z)
   if len <= 1e-8 then return makeVec(0, 0, 0) end
   return makeVec(self.x / len, self.y / len, self.z / len)
  end
  return setmetatable(v, mt)
 end

 local savedGlobals = {}
 for k, v in pairs(_G) do
  savedGlobals[k] = v
 end
 local savedLoaded = {}
 for k, v in pairs(package.loaded) do
  savedLoaded[k] = v
 end

 local function restore()
  for k in pairs(_G) do
   if savedGlobals[k] == nil then rawset(_G, k, nil) end
  end
  for k, v in pairs(savedGlobals) do
   if rawget(_G, k) ~= v then rawset(_G, k, v) end
  end
  for k in pairs(package.loaded) do
   if savedLoaded[k] == nil then package.loaded[k] = nil end
  end
  for k, v in pairs(savedLoaded) do
   package.loaded[k] = v
  end
 end

 local ok, err = pcall(function()
  local now = 10.0
  local uniq = 0
  local timers = {}
  local linked = {}
  local unitsPool = {}
  local particles = { nextId = 0 }
  local appliedDamages = {}

  _G.IsServer = function() return true end
  _G.class = function()
   local cls = {}
   cls.__index = cls
   return cls
  end
  _G.Vector = makeVec
  _G.DoUniqueString = function(prefix)
   uniq = uniq + 1
   return tostring(prefix or "u") .. "_" .. uniq
  end
  _G.LinkLuaModifier = function(name, file, motion)
   linked[name] = { file = file, motion = motion }
  end

  _G.LUA_MODIFIER_MOTION_NONE = 0
  _G.DAMAGE_TYPE_PHYSICAL = 1
  _G.DAMAGE_TYPE_MAGICAL = 2
  _G.DOTA_DAMAGE_CATEGORY_SPELL = 0
  _G.DOTA_DAMAGE_CATEGORY_ATTACK = 1
  _G.DOTA_UNIT_TARGET_TEAM_FRIENDLY = 1
  _G.DOTA_UNIT_TARGET_TEAM_ENEMY = 2
  _G.DOTA_UNIT_TARGET_TEAM_BOTH = 3
  _G.DOTA_UNIT_TARGET_BASIC = 18
  _G.DOTA_UNIT_TARGET_HERO = 1
  _G.DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES = 16
  _G.FIND_CLOSEST = 1
  _G.FIND_UNITS_EVERYWHERE = -1
  _G.PATTACH_ABSORIGIN_FOLLOW = 1
  _G.PATTACH_WORLDORIGIN = 2
  _G.MODIFIER_EVENT_ON_TAKEDAMAGE = 101
  _G.MODIFIER_EVENT_ON_ATTACK_LANDED = 102
  _G.MODIFIER_PROPERTY_MIN_HEALTH = 201
  _G.MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE = 202
  _G.MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT = 203
  _G.MODIFIER_STATE_NO_UNIT_COLLISION = 301
  _G.MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY = 302
  _G.MODIFIER_STATE_ROOTED = 303
  _G.MODIFIER_STATE_DISARMED = 304
  _G.MODIFIER_STATE_COMMAND_RESTRICTED = 305
  _G.MODIFIER_STATE_SILENCED = 306
  _G.MODIFIER_STATE_MUTED = 307
  _G.MODIFIER_STATE_TAUNTED = 308
  _G.ACT_DOTA_RUN = 1
  _G.ACT_DOTA_CAST_ABILITY_4 = 2
  _G.ACT_DOTA_ATTACK = 3
  _G.UF_FAIL_FRIENDLY = 1
  _G.UF_SUCCESS = 0

  local gameMode = {}
  function gameMode:SetContextThink(name, fn, delay)
   timers[name] = { fn = fn, at = now + (delay or 0) }
  end
  _G.GameRules = {
   GetGameTime = function() return now end,
   IsGamePaused = function() return false end,
   GetGameModeEntity = function() return gameMode end,
  }
  _G.ParticleManager = {
   CreateParticle = function()
    particles.nextId = particles.nextId + 1
    return particles.nextId
   end,
   SetParticleControl = function() end,
   DestroyParticle = function() end,
   ReleaseParticleIndex = function() end,
  }
  _G.GridNav = {
   IsTraversable = function() return true end,
   IsBlocked = function() return false end,
  }
  _G.GetGroundPosition = function(p) return makeVec(p.x, p.y, 0) end
  _G.GetGroundHeight = function() return 0 end
  _G.FindClearSpaceForUnit = function(u, p) u.pos = makeVec(p.x, p.y, p.z) end
  _G.FindUnitsInRadius = function(team, center, _, radius, teamFilter)
   local out = {}
   for _, u in ipairs(unitsPool) do
    local sameTeam = u:GetTeamNumber() == team
    local teamOk = (teamFilter == DOTA_UNIT_TARGET_TEAM_BOTH)
     or (teamFilter == DOTA_UNIT_TARGET_TEAM_FRIENDLY and sameTeam)
     or (teamFilter == DOTA_UNIT_TARGET_TEAM_ENEMY and not sameTeam)
    local distOk = (radius == FIND_UNITS_EVERYWHERE) or ((u:GetAbsOrigin() - center):Length2D() <= radius)
    if teamOk and distOk then
     out[#out + 1] = u
    end
   end
   table.sort(out, function(a, b)
    return (a:GetAbsOrigin() - center):Length2D() < (b:GetAbsOrigin() - center):Length2D()
   end)
   return out
  end
  _G.ApplyDamage = function(t)
   appliedDamages[#appliedDamages + 1] = t
   if t and t.victim then
    t.victim.hp = math.max(0, (t.victim.hp or 0) - (t.damage or 0))
    if t.victim.hp == 0 then t.victim.alive = false end
   end
   return t and t.damage or 0
  end
  _G.RandomInt = function(a) return a end
  _G.RollPercentage = function() return false end

  local function advanceTime(totalSec, step, expirePool)
   step = step or 0.03
   local target = now + totalSec
   local guard = 0
   while now < target - 1e-6 do
    guard = guard + 1
    assert(guard < 500, "timer advance guard triggered")
    now = math.min(target, now + step)
    if expirePool then
     for _, u in ipairs(expirePool) do
      for name, mod in pairs(u.mods) do
       if mod.expiresAt and mod.expiresAt <= now + 1e-6 then
        u.mods[name] = nil
        mod.destroyed = true
        if mod.OnDestroy then mod:OnDestroy() end
       end
      end
     end
    end
    local due = {}
    for name, entry in pairs(timers) do
     if entry.at <= now + 1e-6 then due[#due + 1] = name end
    end
    table.sort(due)
    for _, name in ipairs(due) do
     local entry = timers[name]
     if entry and entry.at <= now + 1e-6 then
      local nextDelay = entry.fn()
      if nextDelay then
       entry.at = now + nextDelay
      else
       timers[name] = nil
      end
     end
    end
   end
  end

  local function makeUnit(opts)
   opts = opts or {}
   local u = {
    name = opts.name or "npc_dota_unit",
    team = opts.team or 2,
    ownerId = opts.ownerId ~= nil and opts.ownerId or -1,
    pos = opts.pos or makeVec(0, 0, 0),
    fwd = opts.fwd or makeVec(1, 0, 0),
    hp = opts.hp or 1000,
    maxHp = opts.maxHp or opts.hp or 1000,
    alive = opts.alive ~= false,
    isHero = opts.isHero == true,
    isCreep = opts.isCreep == true,
    isSummoned = opts.isSummoned == true,
    isIllusion = opts.isIllusion == true,
    isBuilding = opts.isBuilding == true,
    isWard = opts.isWard == true,
    isOther = opts.isOther == true,
    outOfGame = opts.outOfGame == true,
    winterFoe = opts.winterFoe == true,
    wcGhost = opts.wcGhost == true,
    atkDmg = opts.atkDmg or 100,
    atkRange = opts.atkRange or 150,
    mods = {},
    abilities = opts.abilities or {},
    sounds = {},
    heals = {},
    forceTargetCleared = 0,
    onHeal = opts.onHeal,
   }
   function u:IsNull() return false end
   function u:IsAlive() return self.alive end
   function u:GetUnitName() return self.name end
   function u:GetTeamNumber() return self.team end
   function u:GetPlayerOwnerID() return self.ownerId end
   function u:GetAbsOrigin() return self.pos end
   function u:SetAbsOrigin(p) self.pos = makeVec(p.x, p.y, p.z) end
   function u:GetForwardVector() return self.fwd end
   function u:SetForwardVector(v) self.fwd = makeVec(v.x, v.y, v.z) end
   function u:GetHealth() return self.hp end
   function u:SetHealth(v) self.hp = v end
   function u:GetMaxHealth() return self.maxHp end
   function u:IsHero() return self.isHero end
   function u:IsRealHero() return self.isHero and not self.isIllusion end
   function u:IsCreep() return self.isCreep end
   function u:IsSummoned() return self.isSummoned end
   function u:IsIllusion() return self.isIllusion end
   function u:IsBuilding() return self.isBuilding end
   function u:IsWard() return self.isWard end
   function u:IsOther() return self.isOther end
   function u:IsOutOfGame() return self.outOfGame end
   function u:IsInvulnerable() return false end
   function u:IsAttackImmune() return false end
   function u:IsStunned() return false end
   function u:IsRooted() return false end
   function u:IsHexed() return false end
   function u:IsChanneling() return false end
   function u:IsCurrentlyHorizontalMotionControlled() return false end
   function u:IsCurrentlyVerticalMotionControlled() return false end
   function u:GetAverageTrueAttackDamage() return self.atkDmg end
   function u:Script_GetAttackRange() return self.atkRange end
   function u:GetAttackTarget() return self.attackTarget end
   function u:Stop() end
   function u:StartGesture() end
   function u:StartGestureWithPlaybackRate() end
   function u:FadeGesture() end
   function u:MoveToTargetToAttack() end
   function u:SetForceAttackTarget(t)
    self.forceTarget = t
    if t == nil then self.forceTargetCleared = self.forceTargetCleared + 1 end
   end
   function u:EmitSound(snd) self.sounds[#self.sounds + 1] = snd end
   function u:ForceKill()
    self.alive = false
    self.hp = 0
   end
   function u:Heal(amount, ability)
    self.heals[#self.heals + 1] = { amount = amount, ability = ability }
    self.hp = math.min(self.maxHp, self.hp + amount)
    if self.onHeal then self.onHeal(self, amount, ability) end
   end
   function u:FindAbilityByName(name) return self.abilities[name] end
   function u:HasModifier(name) return self.mods[name] ~= nil end
   function u:FindModifierByName(name) return self.mods[name] end
   function u:RemoveModifierByName(name)
    local mod = self.mods[name]
    if mod then
     self.mods[name] = nil
     mod.destroyed = true
     if mod.OnDestroy then mod:OnDestroy() end
    end
   end
   function u:AddNewModifier(caster, ability, name, kv)
    local cls = _G[name]
    assert(cls ~= nil, "Missing modifier class: " .. tostring(name))
    kv = kv or {}
    local mod = setmetatable({
     name = name,
     caster = caster,
     ability = ability,
     parent = u,
     duration = kv.duration,
     expiresAt = kv.duration and (now + kv.duration) or nil,
     destroyed = false,
    }, cls)
    function mod:IsNull() return self.destroyed end
    function mod:GetParent() return self.parent end
    function mod:GetCaster() return self.caster end
    function mod:GetAbility() return self.ability end
    function mod:GetRemainingTime() return self.expiresAt and math.max(0, self.expiresAt - now) or -1 end
    function mod:GetStackCount() return self._stacks or 0 end
    function mod:SetStackCount(n) self._stacks = n end
    function mod:SetDuration(dur)
     self.duration = dur
     self.expiresAt = now + dur
    end
    function mod:StartIntervalThink() end
    function mod:Destroy()
     if u.mods[name] == self then u.mods[name] = nil end
     self.destroyed = true
     if self.OnDestroy then self:OnDestroy() end
    end
    u.mods[name] = mod
    if mod.OnCreated then mod:OnCreated(kv) end
    return mod
   end
   return u
  end

  local function makeAbility(name, level, specials)
   local ab = { name = name, level = level or 1, specials = specials or {}, cd = 0 }
   function ab:IsNull() return false end
   function ab:GetAbilityName() return self.name end
   function ab:GetLevel() return self.level end
   function ab:SetLevel(lvl) self.level = lvl end
   function ab:GetSpecialValueFor(k) return self.specials[k] or 0 end
   function ab:GetCooldownTimeRemaining() return self.cd end
   function ab:StartCooldown(d) self.cd = d end
   function ab:EndCooldown() self.cd = 0 end
   function ab:IsHidden() return false end
   function ab:IsActivated() return true end
   function ab:OnSpellStart() self.spellStarted = (self.spellStarted or 0) + 1 end
   return ab
  end

  local function makeGiftMod(hero, flags)
   return {
    kind = "lycan",
    h = hero,
    on = flags or { 1, 1, 0, 1 },
    has = function(self, k, i) return self.kind == k and self.on and self.on[i] == 1 end,
   }
  end

  -- Reload fresh modules against mock environment
  package.loaded["winter.pack_common"] = nil
  package.loaded["winter.second_cfg"] = nil
  package.loaded["winter.second_lycan"] = nil
  local X = require("winter.pack_common")
  X.fx.wolves = "particles/units/heroes/hero_lycan/lycan_summon_wolves_spawn.vpcf"
  X.fx.ragecast = "particles/units/heroes/hero_troll_warlord/troll_warlord_battletrance_cast.vpcf"
  X.fx.rage = "particles/units/heroes/hero_troll_warlord/troll_warlord_battletrance_buff.vpcf"
  local Cfg = require("winter.second_cfg").lycan
  local L = require("winter.second_lycan")

  -- =======================================================================
  -- (a) Innate Vampiric Mark
  -- =======================================================================
  assert(linked.modifier_wc_vampiric_mark ~= nil, "modifier_wc_vampiric_mark must be linked via LinkLuaModifier")
  assert(linked.modifier_wc_vampiric_mark.file == "wc_second", "modifier_wc_vampiric_mark must link to wc_second")
  assert(linked.modifier_wc_vampiric_mark.motion == LUA_MODIFIER_MOTION_NONE, "modifier_wc_vampiric_mark motion must be NONE")
  assert(Cfg.vampiricMarkPct == 0.10, "vampiricMarkPct must be 0.10")
  assert(Cfg.vampiricMarkDuration == 1.5, "vampiricMarkDuration must be 1.5")

  local VM = modifier_wc_vampiric_mark
  assert(VM:IsDebuff() == true, "vampiric mark must be a debuff")
  assert(VM:GetTexture() == "lycan_feral_impulse", "vampiric mark texture must be lycan_feral_impulse")
  local vmDecl = VM:DeclareFunctions()
  local hasTakeDmg = false
  for _, fn in ipairs(vmDecl) do if fn == MODIFIER_EVENT_ON_TAKEDAMAGE then hasTakeDmg = true end end
  assert(hasTakeDmg, "vampiric mark must declare MODIFIER_EVENT_ON_TAKEDAMAGE")

  local lycan = makeUnit({
   name = "npc_dota_hero_lycan", team = 2, ownerId = 0, isHero = true,
   hp = 1000, maxHp = 1000,
   abilities = {
    lycan_feral_impulse = makeAbility("lycan_feral_impulse", 4, { bonus_damage = 40 }),
    lycan_howl = makeAbility("lycan_howl", 2, { howl_duration = 8 }),
    lycan_shapeshift = makeAbility("lycan_shapeshift", 1, {}),
    wc_lycan_pounce = makeAbility("wc_lycan_pounce", 1, {}),
   },
  })
  local m = makeGiftMod(lycan, { 1, 1, 0, 1 })
  local allyHero = makeUnit({ name = "npc_dota_hero_sniper", team = 2, ownerId = 1, isHero = true, hp = 500, maxHp = 1000 })
  local allyWolf = makeUnit({ name = "npc_dota_lycan_wolf4", team = 2, ownerId = 0, isCreep = true, isSummoned = true, hp = 200, maxHp = 400, pos = makeVec(300, 0, 0) })
  local laneCreep = makeUnit({ name = "npc_dota_creep_goodguys_melee", team = 2, ownerId = -1, isCreep = true, isSummoned = false, hp = 300, maxHp = 500 })
  local allyTower = makeUnit({ name = "dota_goodguys_tower1", team = 2, ownerId = -1, isBuilding = true, hp = 500, maxHp = 1000 })
  local deadAlly = makeUnit({ name = "npc_dota_hero_lina", team = 2, ownerId = 2, isHero = true, hp = 0, maxHp = 1000, alive = false })
  local enemy = makeUnit({ name = "npc_winter_wolf", team = 3, isCreep = true, winterFoe = true, hp = 2000, maxHp = 2000, pos = makeVec(500, 0, 0) })
  local otherEnemy = makeUnit({ name = "npc_winter_vhoul", team = 3, isCreep = true, winterFoe = true, hp = 1000, maxHp = 1000 })
  local enemyBuilding = makeUnit({ name = "dota_badguys_tower1", team = 3, isBuilding = true, hp = 1000, maxHp = 1000 })
  local enemyWard = makeUnit({ name = "npc_dota_observer_wards", team = 3, isWard = true, hp = 100, maxHp = 100 })
  local enemyOther = makeUnit({ name = "npc_dota_clinkz_skeleton_archer", team = 3, isOther = true, hp = 100, maxHp = 100 })
  local lycanIllusion = makeUnit({ name = "npc_dota_hero_lycan", team = 2, ownerId = 0, isHero = true, isIllusion = true, hp = 500, maxHp = 500 })

  -- Reject non-markable targets and illusion attacker
  assert(not L.onAttackLanded(m, allyHero), "must never mark allies")
  assert(not L.onAttackLanded(m, lycan), "must never mark self")
  assert(not L.onAttackLanded(m, enemyBuilding), "must never mark buildings")
  assert(not L.onAttackLanded(m, enemyWard), "must never mark wards")
  assert(not L.onAttackLanded(m, enemyOther), "must never mark IsOther units")
  assert(not L.onAttackLanded({ h = lycanIllusion, on = { 1, 1, 0, 1 } }, enemy), "illusion must not apply vampiric mark")

  -- Apply & refresh 1.5s duration
  assert(L.onAttackLanded(m, enemy), "must apply vampiric mark on enemy")
  local mark = enemy:FindModifierByName("modifier_wc_vampiric_mark")
  assert(mark ~= nil and math.abs(mark:GetRemainingTime() - 1.5) < 1e-4, "mark duration must start at 1.5s")
  advanceTime(1.0, 0.25, { enemy })
  assert(math.abs(mark:GetRemainingTime() - 0.5) < 1e-4, "mark remaining must be ~0.5s before refresh")
  assert(L.onAttackLanded(m, enemy), "subsequent hit must refresh mark")
  assert(math.abs(mark:GetRemainingTime() - 1.5) < 1e-4, "mark duration must refresh back to 1.5s")

  -- Allied hero, allied summon, and Lycan self-heal 10% of attack damage
  mark:OnTakeDamage({ unit = enemy, attacker = allyHero, damage = 200, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(#allyHero.heals == 1 and math.abs(allyHero.heals[1].amount - 20) < 1e-6, "ally hero must heal 10% (20) of 200 attack damage")

  mark:OnTakeDamage({ unit = enemy, attacker = allyWolf, damage = 100, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(#allyWolf.heals == 1 and math.abs(allyWolf.heals[1].amount - 10) < 1e-6, "ally summon must heal 10% (10) of 100 attack damage")

  lycan:SetHealth(700)
  mark:OnTakeDamage({ unit = enemy, attacker = lycan, damage = 150, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(#lycan.heals == 1 and math.abs(lycan.heals[1].amount - 15) < 1e-6, "Lycan must heal 10% (15) of 150 attack damage")

  -- Fallback when damage_category is nil & inflictor is nil & physical
  mark:OnTakeDamage({ unit = enemy, attacker = allyHero, damage = 50, damage_category = nil, inflictor = nil, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(#allyHero.heals == 2 and math.abs(allyHero.heals[2].amount - 5) < 1e-6, "nil damage_category + nil inflictor physical hit must heal")

  -- Rejected damage sources
  mark:OnTakeDamage({ unit = enemy, attacker = otherEnemy, damage = 200, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(#otherEnemy.heals == 0, "enemy attacker must NOT heal from mark")
  mark:OnTakeDamage({ unit = enemy, attacker = enemy, damage = 200, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(#enemy.heals == 0, "self-damage must NOT heal from mark")
  mark:OnTakeDamage({ unit = enemy, attacker = allyHero, damage = 300, damage_category = DOTA_DAMAGE_CATEGORY_SPELL, inflictor = nil, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(#allyHero.heals == 2, "spell-category damage (even with nil inflictor) must NOT heal")
  mark:OnTakeDamage({ unit = enemy, attacker = allyHero, damage = 300, damage_category = nil, inflictor = makeAbility("test_spell", 1), damage_type = DAMAGE_TYPE_MAGICAL })
  assert(#allyHero.heals == 2, "damage with non-nil inflictor must NOT heal")
  mark:OnTakeDamage({ unit = enemy, attacker = allyHero, damage = 300, damage_category = nil, inflictor = nil, damage_type = DAMAGE_TYPE_MAGICAL })
  assert(#allyHero.heals == 2, "magical damage with nil category must NOT heal")
  mark:OnTakeDamage({ unit = enemy, attacker = laneCreep, damage = 100, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(#laneCreep.heals == 0, "non-summoned lane creep must NOT heal")
  mark:OnTakeDamage({ unit = enemy, attacker = allyTower, damage = 150, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(#allyTower.heals == 0, "building/tower must NOT heal")
  mark:OnTakeDamage({ unit = enemy, attacker = deadAlly, damage = 200, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(#deadAlly.heals == 0, "dead attacker must NOT heal")
  mark:OnTakeDamage({ unit = enemy, attacker = allyHero, damage = 0, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(#allyHero.heals == 2, "zero damage must NOT heal")

  -- Anti-recursion guard: re-entering OnTakeDamage during Heal must NOT double-heal or recurse infinitely
  local recurseAlly = makeUnit({ name = "npc_dota_hero_lina", team = 2, ownerId = 3, isHero = true, hp = 500, maxHp = 1000 })
  recurseAlly.onHeal = function()
   mark:OnTakeDamage({ unit = enemy, attacker = recurseAlly, damage = 100, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  end
  mark:OnTakeDamage({ unit = enemy, attacker = recurseAlly, damage = 100, damage_category = DOTA_DAMAGE_CATEGORY_ATTACK })
  assert(#recurseAlly.heals == 1, "anti-recursion guard must prevent re-entrant healing")

  -- Expire cleanly after 1.5s without further hits
  advanceTime(1.6, 0.2, { enemy })
  assert(enemy:FindModifierByName("modifier_wc_vampiric_mark") == nil, "vampiric mark must expire cleanly after 1.5s")

  -- =======================================================================
  -- (b) G1 Howl Frenzy: no MinHealth=1, no Shapeshift gate, G2 works during Frenzy
  -- =======================================================================
  local rageDecl = modifier_wc_rage:DeclareFunctions()
  for _, fn in ipairs(rageDecl) do
   assert(fn ~= MODIFIER_PROPERTY_MIN_HEALTH, "modifier_wc_rage must NOT declare MODIFIER_PROPERTY_MIN_HEALTH")
  end
  assert(modifier_wc_rage.GetMinHealth == nil, "modifier_wc_rage must NOT implement GetMinHealth")

  local ghostWolf = makeUnit({ name = "npc_dota_lycan_wolf4", team = 2, ownerId = 0, isCreep = true, isSummoned = true, wcGhost = true, pos = makeVec(50, 0, 0) })
  local farWolf = makeUnit({ name = "npc_dota_lycan_wolf4", team = 2, ownerId = 0, isCreep = true, isSummoned = true, pos = makeVec(2500, 0, 0) })
  unitsPool = { lycan, allyWolf, ghostWolf, farWolf, enemy }

  -- L.activate(m, false) must remain a no-op
  L.activate(m, false)
  assert(not lycan:HasModifier("modifier_wc_rage"), "L.activate(m, false) must not trigger Frenzy")

  -- L.onHowl applies Frenzy to Lycan + normal wolf inside 2000u (not ghost wolf, not far wolf)
  L.onHowl(m, lycan.abilities.lycan_howl)
  local rageMod = lycan:FindModifierByName("modifier_wc_rage")
  assert(rageMod ~= nil, "L.onHowl must apply modifier_wc_rage to Lycan")
  assert(math.abs(rageMod:GetRemainingTime() - 8) < 1e-4, "Howl Frenzy duration must match howl_duration (8s)")
  assert(allyWolf:HasModifier("modifier_wc_rage"), "L.onHowl must apply modifier_wc_rage to active normal wolf in 2000u")
  assert(not ghostWolf:HasModifier("modifier_wc_rage"), "L.onHowl must exclude ghost wolves")
  assert(not farWolf:HasModifier("modifier_wc_rage"), "L.onHowl must exclude wolves outside 2000u")
  assert(not L.immortal(lycan), "L.immortal must be false during Howl Frenzy")

  -- Gift 2 Wolf Sacrifice MUST trigger during Howl Frenzy (and exclude closer ghost wolf!)
  lycan:SetHealth(1)
  L.save(m)
  assert(not allyWolf:IsAlive(), "G2 Wolf Sacrifice must sacrifice live normal wolf during Howl Frenzy")
  assert(ghostWolf:IsAlive(), "G2 Wolf Sacrifice must NOT sacrifice closer ghost wolf")
  assert(lycan:GetHealth() == math.floor(lycan:GetMaxHealth() * Cfg.heal), "G2 Wolf Sacrifice must heal Lycan to 40% max HP during Frenzy")

  -- Without any normal wolf remaining, lethal damage during Howl Frenzy kills Lycan normally (no MinHealth=1 clamp)
  assert(lycan:HasModifier("modifier_wc_rage"), "Lycan should still be in Howl Frenzy")
  local minHpClamp = lycan:FindModifierByName("modifier_wc_rage").GetMinHealth and lycan:FindModifierByName("modifier_wc_rage"):GetMinHealth() or nil
  assert(minHpClamp == nil, "modifier_wc_rage must not return MinHealth=1")
  ApplyDamage({ victim = lycan, attacker = enemy, damage = 5000, damage_type = DAMAGE_TYPE_PHYSICAL })
  assert(not lycan:IsAlive() and lycan:GetHealth() == 0, "Lycan must die normally from lethal damage during Frenzy with no wolf")

  -- Revive for L.activate(m, true) test WITHOUT modifier_lycan_shapeshift
  lycan.alive = true
  lycan:SetHealth(1000)
  lycan:RemoveModifierByName("modifier_wc_rage")
  assert(not lycan:HasModifier("modifier_lycan_shapeshift"), "precondition: Lycan is NOT in Shapeshift")
  m.rageAt = 0
  L.activate(m, true)
  assert(lycan:HasModifier("modifier_wc_rage"), "L.activate(m, true) must work WITHOUT modifier_lycan_shapeshift")
  assert(not L.immortal(lycan), "legacy L.activate(m, true) must not grant death immunity")

  -- Test Tools action lycan.trigger_frenzy must use Howl, NOT Shapeshift
  lycan:RemoveModifierByName("modifier_wc_rage")
  lycan.abilities.lycan_shapeshift.spellStarted = 0
  local TT = require("winter.test_tools").new({})
  require("winter.hero_polish_test_tools").init(TT)
  local frenzyAction = TT.actions["lycan.trigger_frenzy"]
  assert(frenzyAction ~= nil, "lycan.trigger_frenzy action must be registered")
  local synced = 0
  local fOk, fMsg = frenzyAction.run({
   playerId = 0,
   hero = lycan,
   gifts = { mods = { [0] = m }, sync = function() synced = synced + 1 end },
  }, {})
  assert(fOk == true and lycan:HasModifier("modifier_wc_rage"), "lycan.trigger_frenzy must apply modifier_wc_rage: " .. tostring(fMsg))
  assert(lycan.abilities.lycan_shapeshift.spellStarted == 0, "lycan.trigger_frenzy must NOT trigger lycan_shapeshift")
  assert(not L.immortal(lycan), "lycan.trigger_frenzy must NOT grant death immunity")

  -- =======================================================================
  -- (c) G4 Predator Pounce short audio & L.cleanup(m)
  -- =======================================================================
  assert(Cfg.pounce.pounceSound == "Hero_Lycan.PreAttack", "pounceSound must be Hero_Lycan.PreAttack")
  assert(Cfg.pounce.pounceSound ~= "Hero_Lycan.Shapeshift.Cast", "pounceSound must never be Hero_Lycan.Shapeshift.Cast")

  local pounceWolf = makeUnit({ name = "npc_dota_lycan_wolf4", team = 2, ownerId = 0, isCreep = true, isSummoned = true, pos = makeVec(0, 100, 0), atkDmg = 50, atkRange = 120 })
  unitsPool = { lycan, pounceWolf, enemy }
  lycan.sounds = {}
  lycan.pos = makeVec(0, 0, 0)
  enemy.pos = makeVec(500, 0, 0)
  lycan.wcPounceCdUntil = 0
  local startedH, reasonH = L.startPounce(lycan, lycan, enemy, lycan.abilities.wc_lycan_pounce, { ignoreAbilityCd = true })
  assert(startedH, "Lycan pounce must start: " .. tostring(reasonH))
  local sawPreAttack, sawShapeshift = false, false
  for _, s in ipairs(lycan.sounds) do
   if s == "Hero_Lycan.PreAttack" then sawPreAttack = true end
   if s == "Hero_Lycan.Shapeshift.Cast" then sawShapeshift = true end
  end
  assert(sawPreAttack and not sawShapeshift, "Lycan pounce must emit Hero_Lycan.PreAttack and NEVER Hero_Lycan.Shapeshift.Cast")

  -- Wolf pounce sound must stay Lycan_Wolf.Attack
  local startedW, reasonW = L.startPounce(lycan, pounceWolf, enemy, lycan.abilities.wc_lycan_pounce, { ignoreAbilityCd = true })
  assert(startedW, "Wolf pounce must start: " .. tostring(reasonW))
  assert(pounceWolf.sounds[1] == "Lycan_Wolf.Attack", "Wolf pounce must keep Lycan_Wolf.Attack")

  -- Give both Lycan and wolf all 3 modifiers and run L.cleanup(m) mid-pounce
  lycan:AddNewModifier(lycan, nil, "modifier_wc_pounce_rush", { duration = 2.5 })
  pounceWolf:AddNewModifier(lycan, nil, "modifier_wc_rage", { duration = 6 })
  pounceWolf:AddNewModifier(lycan, nil, "modifier_wc_pounce_rush", { duration = 2.5 })
  m.sacrifice = pounceWolf
  m.rageAt = now + 99
  lycan.wcRageOrder = true
  lycan.wcRageUntil = now + 5
  lycan.wcSavedAt = now
  local dmgCountBeforeCleanup = #appliedDamages
  local clearsBefore = lycan.forceTargetCleared

  L.cleanup(m)

  assert(not lycan:HasModifier("modifier_wc_rage"), "cleanup must remove modifier_wc_rage from Lycan")
  assert(not lycan:HasModifier("modifier_wc_pounce_leap"), "cleanup must remove modifier_wc_pounce_leap from Lycan")
  assert(not lycan:HasModifier("modifier_wc_pounce_rush"), "cleanup must remove modifier_wc_pounce_rush from Lycan")
  assert(not pounceWolf:HasModifier("modifier_wc_rage"), "cleanup must remove modifier_wc_rage from wolf")
  assert(not pounceWolf:HasModifier("modifier_wc_pounce_leap"), "cleanup must remove modifier_wc_pounce_leap from wolf")
  assert(not pounceWolf:HasModifier("modifier_wc_pounce_rush"), "cleanup must remove modifier_wc_pounce_rush from wolf")
  assert(m.sacrifice == nil and m.rageAt == nil, "cleanup must clear m.sacrifice and m.rageAt")
  assert(lycan.wcPounceCdUntil == nil and lycan.wcPounceLastOrderAt == nil, "cleanup must clear pounce cooldown/order state")
  assert(lycan.wcRageOrder == nil and lycan.wcRageUntil == nil and lycan.wcSavedAt == nil, "cleanup must clear rage/save transient state")
  assert(lycan.forceTargetCleared > clearsBefore, "cleanup must clear force attack target")

  -- Advancing past pounce duration must NOT apply landing damage or re-add modifier_wc_pounce_rush
  advanceTime(1.0, 0.03, { lycan, pounceWolf, enemy })
  assert(#appliedDamages == dmgCountBeforeCleanup, "cleaned-up pounce timer must NOT deal landing damage")
  assert(not lycan:HasModifier("modifier_wc_pounce_rush") and not pounceWolf:HasModifier("modifier_wc_pounce_rush"), "cleaned-up pounce timer must NOT apply rush buff")

  -- lycan_7 sync into modifier_wc_lycan_feral_pounce stacks + ghost wolf cleanup in L.cleanup(m)
  local savedSf = package.loaded["winter.snowflakes"]
  package.loaded["winter.snowflakes"] = { getStat = function(_, k) return k == "lycan_7" and 7.5 or 0 end }
  local auraMod = lycan:AddNewModifier(lycan, lycan.abilities.wc_lycan_pounce, "modifier_wc_lycan_feral_pounce", {})
  local buffMod = lycan:AddNewModifier(lycan, lycan.abilities.wc_lycan_pounce, "modifier_wc_lycan_feral_pounce_buff", {})
  lycan.abilities.wc_lycan_pounce.specials = { bonus_damage = 40 }
  L.tick(m)
  assert(auraMod:GetStackCount() == 750, "L.tick must encode lycan_7 (7.5 -> 750) on modifier_wc_lycan_feral_pounce, got " .. tostring(auraMod:GetStackCount()))
  assert(math.abs(buffMod:GetModifierDamageOutgoing_Percentage() - 47.5) < 1e-6, "Both Lycan and wolves must receive 40 + 7.5% = 47.5%")
  package.loaded["winter.snowflakes"] = savedSf

  local removedGhosts = {}
  local savedRemove = _G.UTIL_Remove
  _G.UTIL_Remove = function(u) removedGhosts[u] = true; u.alive = false end
  local trackedGhost = makeUnit({ name = "npc_dota_lycan_spirit_wolf", team = 2, ownerId = 0, isCreep = true, wcGhost = true })
  local orphanGhost = makeUnit({ name = "npc_dota_lycan_spirit_wolf", team = 2, ownerId = 0, isCreep = true, wcGhost = true })
  local otherGhost = makeUnit({ name = "npc_dota_lycan_spirit_wolf", team = 2, ownerId = 1, isCreep = true, wcGhost = true })
  m.ghosts = { trackedGhost }
  m.wolfCount = 1
  _G.modifier_wc_packwolf = class({})
  lycan:AddNewModifier(lycan, nil, "modifier_wc_packwolf", {})
  unitsPool = { lycan, orphanGhost, otherGhost }
  L.cleanup(m)
  _G.UTIL_Remove = savedRemove
  assert(m.ghosts == nil and m.wolfCount == nil, "L.cleanup must clear m.ghosts and m.wolfCount")
  assert(not lycan:HasModifier("modifier_wc_packwolf"), "L.cleanup must remove modifier_wc_packwolf")
  assert(removedGhosts[trackedGhost] and removedGhosts[orphanGhost], "L.cleanup must remove tracked and orphaned Lycan-owned ghost wolves")
  assert(not removedGhosts[otherGhost], "L.cleanup must NOT remove another player's ghost wolf")
  assert(auraMod:GetStackCount() == 0, "L.cleanup must reset modifier_wc_lycan_feral_pounce stack count to 0")
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] check_lycan_r7 passed")
 return true
end

return { run = run }
