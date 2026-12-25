-- Self-contained Lua 5.1 / LuaJIT behavioral test suite for Act II Duels R7 fixes.
-- Covers:
--   (a) 2-player & 4-player team hostility + exact .winterFoe save/restore (nil/false/true)
--       on round resolution, 3-round completion, Duels.stop(), and hero disconnect
--   (b) refreshHeroForDuel: RespawnHero, Purge(true,true,false,true,true), learned ability CDs (0..15),
--       item CDs (0..8), HP/mana restore, and FindClearSpaceForUnit
--   (c) Solo sparring_bot: MirrorCopies spawn on DOTA_TEAM_BADGUYS, AI tick attacks,
--       immediate round end on bot/player death (no 45s timeout), disconnect cleanup,
--       CreateUnitByName fallback when spawnCopyEntity is absent, and zero entity leaks
--   (d) Live Duel Profiler hook: Duels.recordEvent safe no-op when inactive, pvp_duel bucket
--       delegation with castName/range/low_hp when active, invalid-arg guards, spam filter,
--       and round win/loss outcome recording without polluting action distributions

local M = {}

local function makeVec(x, y, z)
 local v = { x = x or 0, y = y or 0, z = z or 0 }
 local mt = {
  __add = function(a, b) return makeVec(a.x + b.x, a.y + b.y, a.z + b.z) end,
  __sub = function(a, b) return makeVec(a.x - b.x, a.y - b.y, a.z - b.z) end,
  __index = {
   Length2D = function(s) return math.sqrt(s.x * s.x + s.y * s.y) end,
   Length = function(s) return math.sqrt(s.x * s.x + s.y * s.y + s.z * s.z) end,
  },
 }
 return setmetatable(v, mt)
end

local function makeAbility(name, opts)
 opts = opts or {}
 local ab = {
  _name = name,
  _level = opts.level ~= nil and opts.level or 1,
  _cd = opts.cooldown or 0,
  _endCooldownCalls = 0,
  _null = false,
  _behaviorInt = opts.behaviorInt or 8,
  _manaCost = opts.manaCost or 0,
  _castRange = opts.castRange or 600,
  _targetTeam = opts.targetTeam,
 }
 function ab:GetAbilityName() return self._name end
 function ab:GetName() return self._name end
 function ab:GetLevel() return self._level end
 function ab:SetLevel(lv) self._level = lv end
 function ab:IsNull() return self._null end
 function ab:IsHidden() return false end
 function ab:IsActivated() return true end
 function ab:IsPassive() return opts.passive == true end
 function ab:GetCooldownTimeRemaining() return self._cd end
 function ab:IsCooldownReady() return self._cd <= 0 end
 function ab:EndCooldown() self._cd = 0; self._endCooldownCalls = self._endCooldownCalls + 1 end
 function ab:GetManaCost() return self._manaCost end
 function ab:GetCastRange() return self._castRange end
 function ab:GetBehaviorInt() return self._behaviorInt end
 function ab:GetBehavior() return self._behaviorInt end
 function ab:IsFullyCastable() return self._level > 0 and self._cd <= 0 end
 if ab._targetTeam ~= nil then
  function ab:GetAbilityTargetTeam() return self._targetTeam end
 end
 return ab
end

local function makeItem(name, opts)
 opts = opts or {}
 local it = {
  _name = name,
  _cd = opts.cooldown or 0,
  _endCooldownCalls = 0,
  _null = false,
 }
 function it:GetAbilityName() return self._name end
 function it:GetName() return self._name end
 function it:IsNull() return self._null end
 function it:EndCooldown() self._cd = 0; self._endCooldownCalls = self._endCooldownCalls + 1 end
 function it:GetCooldownTimeRemaining() return self._cd end
 function it:IsCooldownReady() return self._cd <= 0 end
 return it
end

function M.run()
 local trackedGlobals = {
  "DOTA_TEAM_GOODGUYS",
  "DOTA_TEAM_BADGUYS",
  "DOTA_ABILITY_BEHAVIOR_PASSIVE",
  "DOTA_ABILITY_BEHAVIOR_TOGGLE",
  "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
  "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
  "DOTA_ABILITY_BEHAVIOR_POINT",
  "DOTA_UNIT_TARGET_TEAM_FRIENDLY",
  "DOTA_UNIT_TARGET_TEAM_ENEMY",
  "DOTA_ITEM_NEUTRAL_SLOT",
  "Vector",
  "GameRules",
  "FindClearSpaceForUnit",
  "CreateUnitByName",
  "UTIL_Remove",
 }
 local trackedModules = {
  "winter.duels",
  "winter.ai.player_profiler",
  "winter.ai.mirror_copies",
  "winter.trace",
 }

 local savedG = {}
 for _, k in ipairs(trackedGlobals) do
  savedG[k] = rawget(_G, k)
 end
 local savedLoaded = {}
 for _, k in ipairs(trackedModules) do
  savedLoaded[k] = package.loaded[k]
  package.loaded[k] = nil
 end

 local function restore()
  for _, k in ipairs(trackedGlobals) do
   rawset(_G, k, savedG[k])
  end
  for _, k in ipairs(trackedModules) do
   package.loaded[k] = savedLoaded[k]
  end
 end

 local ok, err = pcall(function()
  rawset(_G, "DOTA_TEAM_GOODGUYS", 2)
  rawset(_G, "DOTA_TEAM_BADGUYS", 3)
  rawset(_G, "DOTA_ABILITY_BEHAVIOR_PASSIVE", 2)
  rawset(_G, "DOTA_ABILITY_BEHAVIOR_TOGGLE", 512)
  rawset(_G, "DOTA_ABILITY_BEHAVIOR_NO_TARGET", 4)
  rawset(_G, "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET", 8)
  rawset(_G, "DOTA_ABILITY_BEHAVIOR_POINT", 16)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_FRIENDLY", 1)
  rawset(_G, "DOTA_UNIT_TARGET_TEAM_ENEMY", 2)
  rawset(_G, "DOTA_ITEM_NEUTRAL_SLOT", 16)
  rawset(_G, "Vector", makeVec)

  local now = 10.0
  rawset(_G, "GameRules", {
   GetGameTime = function() return now end,
  })

  local clearSpaceCalls = {}
  local spawnedUnits = {}
  local removedUnits = {}
  local traceLog = {}

  package.loaded["winter.trace"] = {
   log = function(...)
    traceLog[#traceLog + 1] = { ... }
   end,
  }

  local function makeHero(unitName, team, opts)
   opts = opts or {}
   local h = {
    _unitName = unitName,
    _team = team,
    _pos = opts.pos or makeVec(0, 0, 128),
    _hp = opts.hp or 1000,
    _maxHp = opts.maxHp or 1000,
    _mana = opts.mana or 400,
    _maxMana = opts.maxMana or 400,
    _level = opts.level or 12,
    _alive = opts.alive ~= false,
    _null = false,
    _abilities = {},
    _items = {},
    _purgeCalls = {},
    _respawnCalls = 0,
    _controlCalls = {},
    _moveAttackCalls = {},
    _castCalls = {},
    _forceKillCalls = 0,
    winterFoe = opts.winterFoe,
   }
   function h:IsNull() return self._null end
   function h:IsAlive() return self._alive and not self._null end
   function h:GetUnitName() return self._unitName end
   function h:GetTeamNumber() return self._team end
   function h:SetTeam(t) self._team = t end
   function h:GetAbsOrigin() return makeVec(self._pos.x, self._pos.y, self._pos.z) end
   function h:SetAbsOrigin(p) self._pos = makeVec(p.x, p.y, p.z) end
   function h:GetHealth() return self._hp end
   function h:GetMaxHealth() return self._maxHp end
   function h:SetHealth(v) self._hp = math.max(0, math.min(self._maxHp, v)); if self._hp <= 0 then self._alive = false end end
   function h:GetMana() return self._mana end
   function h:GetMaxMana() return self._maxMana end
   function h:SetMana(v) self._mana = math.max(0, math.min(self._maxMana, v)) end
   function h:GetHealthPercent() return self._maxHp > 0 and (self._hp / self._maxHp) * 100 or 0 end
   function h:GetLevel() return self._level end
   function h:HeroLevelUp() self._level = self._level + 1 end
   function h:RespawnHero(a, b)
    self._respawnCalls = self._respawnCalls + 1
    self._alive = true
    self._hp = self._maxHp
    self._mana = self._maxMana
    self._respawnArgs = { a, b }
   end
   function h:Purge(a, b, c, d, e)
    self._purgeCalls[#self._purgeCalls + 1] = { a, b, c, d, e }
   end
   function h:ForceKill()
    self._forceKillCalls = self._forceKillCalls + 1
    self._alive = false
    self._hp = 0
   end
   function h:GetAbilityCount() return 16 end
   function h:GetAbilityByIndex(slot) return self._abilities[slot] end
   function h:FindAbilityByName(name)
    for _, ab in pairs(self._abilities) do
     if ab:GetAbilityName() == name then return ab end
    end
    return nil
   end
   function h:GetItemInSlot(slot) return self._items[slot] end
   function h:AddItemByName(name)
    for slot = 0, 5 do
     if not self._items[slot] then
      local it = makeItem(name)
      self._items[slot] = it
      return it
     end
    end
    return nil
   end
   function h:SetControllableByPlayer(pid, flag)
    self._controlCalls[#self._controlCalls + 1] = { pid = pid, flag = flag }
   end
   function h:MoveToTargetToAttack(target)
    self._moveAttackCalls[#self._moveAttackCalls + 1] = target
   end
   function h:CastAbilityNoTarget(ab, pid)
    self._castCalls[#self._castCalls + 1] = { kind = "no_target", ab = ab, pid = pid }
   end
   function h:CastAbilityOnTarget(target, ab, pid)
    self._castCalls[#self._castCalls + 1] = { kind = "unit_target", target = target, ab = ab, pid = pid }
   end
   function h:CastAbilityOnPosition(pos, ab, pid)
    self._castCalls[#self._castCalls + 1] = { kind = "point", pos = pos, ab = ab, pid = pid }
   end
   return h
  end

  rawset(_G, "FindClearSpaceForUnit", function(u, pos)
   u._pos = makeVec(pos.x, pos.y, pos.z)
   clearSpaceCalls[#clearSpaceCalls + 1] = { unit = u, pos = makeVec(pos.x, pos.y, pos.z) }
  end)

  rawset(_G, "CreateUnitByName", function(name, pos, _, _, _, team)
   local u = makeHero(name, team, { pos = makeVec(pos.x, pos.y, pos.z), level = 1 })
   spawnedUnits[#spawnedUnits + 1] = u
   return u
  end)

  rawset(_G, "UTIL_Remove", function(u)
   if u then
    u._null = true
    u._alive = false
    removedUnits[u] = true
   end
  end)

  local Profiler = require("winter.ai.player_profiler")
  local Duels = require("winter.duels")

  -- =========================================================================
  -- (a) 2-player & 4-player team hostility + exact .winterFoe save/restore
  -- =========================================================================
  do
   local h1 = makeHero("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, { winterFoe = nil })
   local h2 = makeHero("npc_dota_hero_lycan", DOTA_TEAM_GOODGUYS, { winterFoe = false })
   local team = { [0] = h1, [1] = h2 }

   Duels.start(team, now, makeVec(0, 0, 128))
   assert(h1:GetTeamNumber() ~= h2:GetTeamNumber(), "Duelists must be on opposing teams")
   assert(h1.winterFoe == true and h2.winterFoe == true, "Both duelists must have winterFoe=true during duel round")

   -- Stop restores exact team AND exact original winterFoe (nil vs false)
   Duels.stop()
   assert(h1:GetTeamNumber() == DOTA_TEAM_GOODGUYS and h2:GetTeamNumber() == DOTA_TEAM_GOODGUYS, "stop() must restore teams")
   assert(h1.winterFoe == nil, "stop() must restore exact original winterFoe=nil, got " .. tostring(h1.winterFoe))
   assert(h2.winterFoe == false, "stop() must restore exact original winterFoe=false, got " .. tostring(h2.winterFoe))

   -- Pre-existing winterFoe=true stays true on restore
   h1.winterFoe = true
   Duels.start(team, now, makeVec(0, 0, 128))
   assert(h1.winterFoe == true and h2.winterFoe == true)
   for round = 1, 3 do
    assert(Duels.state.round == round)
    assert(h1:GetTeamNumber() ~= h2:GetTeamNumber(), "Opposing teams required in round " .. round)
    assert(h1.winterFoe == true and h2.winterFoe == true, "winterFoe=true required in round " .. round)
    Duels.tick(team, Duels.state.roundEndsAt + 1)
   end
   assert(not Duels.state.active, "Tournament must finish after 3 rounds")
   assert(h1:GetTeamNumber() == DOTA_TEAM_GOODGUYS and h2:GetTeamNumber() == DOTA_TEAM_GOODGUYS, "Completion must restore teams")
   assert(h1.winterFoe == true, "Pre-existing winterFoe=true must stay true")
   assert(h2.winterFoe == false, "Completion must restore exact winterFoe=false")

   -- Disconnect restores teams & winterFoe cleanly
   h1.winterFoe = nil
   Duels.start(team, now, makeVec(0, 0, 128))
   assert(h1.winterFoe == true and h2.winterFoe == true)
   team[1] = nil
   Duels.tick(team, now + 1)
   assert(not Duels.state.active, "Disconnect must abort duel")
   assert(h1:GetTeamNumber() == DOTA_TEAM_GOODGUYS and h2:GetTeamNumber() == DOTA_TEAM_GOODGUYS, "Disconnect must restore teams")
   assert(h1.winterFoe == nil and h2.winterFoe == false, "Disconnect must restore original winterFoe values")

   -- 4-player simultaneous duel: resolving pair 1 restores pair 1 without disturbing pair 2
   local h3 = makeHero("npc_dota_hero_drow_ranger", DOTA_TEAM_GOODGUYS, { winterFoe = nil })
   local h4 = makeHero("npc_dota_hero_pudge", DOTA_TEAM_GOODGUYS, { winterFoe = false })
   local team4 = { [0] = h1, [1] = h2, [2] = h3, [3] = h4 }
   Duels.start(team4, now, makeVec(0, 0, 128))
   assert(#Duels.state.activePairs == 2)
   local p1 = Duels.state.activePairs[1]
   local p2 = Duels.state.activePairs[2]
   assert(Duels.resolvePair(1, p1.a, now + 5) == true)
   assert(p1.heroA.winterFoe == nil and p1.heroB.winterFoe == false, "Resolved pair 1 must immediately restore winterFoe")
   assert(p1.heroA:GetTeamNumber() == DOTA_TEAM_GOODGUYS and p1.heroB:GetTeamNumber() == DOTA_TEAM_GOODGUYS, "Resolved pair 1 must restore team")
   assert(p2.heroA.winterFoe == true and p2.heroB.winterFoe == true, "Unfinished pair 2 must keep winterFoe=true")
   assert(p2.heroA:GetTeamNumber() ~= p2.heroB:GetTeamNumber(), "Unfinished pair 2 must keep opposing teams")
   Duels.stop()
   assert(p2.heroA.winterFoe == nil and p2.heroB.winterFoe == false, "stop() must restore pair 2 winterFoe")
   assert(p2.heroA:GetTeamNumber() == DOTA_TEAM_GOODGUYS and p2.heroB:GetTeamNumber() == DOTA_TEAM_GOODGUYS)
  end

  -- =========================================================================
  -- (b) refreshHeroForDuel: cooldowns (0..15 / 0..8), Purge, HP/mana, respawn
  -- =========================================================================
  do
   local h1 = makeHero("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, { alive = false, hp = 0, maxHp = 1500, mana = 20, maxMana = 600 })
   local h2 = makeHero("npc_dota_hero_lycan", DOTA_TEAM_GOODGUYS, { hp = 300, maxHp = 1200, mana = 50, maxMana = 500 })
   h1._abilities[0] = makeAbility("sven_storm_bolt", { level = 4, cooldown = 12 })
   local unlearned = makeAbility("sven_gods_strength", { level = 0, cooldown = 80 })
   h1._abilities[4] = unlearned
   h1._abilities[15] = makeAbility("slot15_learned_ab", { level = 1, cooldown = 30 })
   h1._items[0] = makeItem("item_black_king_bar", { cooldown = 60 })
   h1._items[8] = makeItem("item_blink", { cooldown = 15 }) -- backpack slot 8

   clearSpaceCalls = {}
   local team = { [0] = h1, [1] = h2 }
   Duels.start(team, now, makeVec(0, 0, 128))
   assert(h1._respawnCalls == 1 and h1:IsAlive(), "Dead hero must respawn for duel")
   assert(h1:GetHealth() == 1500 and h1:GetMana() == 600, "HP and mana must restore to full")
   assert(h2:GetHealth() == 1200 and h2:GetMana() == 500, "Opponent HP and mana must restore to full")
   assert(#h1._purgeCalls == 1 and #h2._purgeCalls == 1, "Purge must be called on both duelists")
   local pa = h1._purgeCalls[1]
   assert(pa[1] == true and pa[2] == true and pa[3] == false and pa[4] == true and pa[5] == true, "Purge args must be (true,true,false,true,true)")
   assert(h1._abilities[0]._endCooldownCalls == 1 and h1._abilities[0]._cd == 0, "Slot 0 learned ability CD must reset")
   assert(h1._abilities[15]._endCooldownCalls == 1 and h1._abilities[15]._cd == 0, "Slot 15 learned ability CD must reset")
   assert(unlearned._endCooldownCalls == 0, "Unlearned ability (level 0) must be skipped")
   assert(h1._items[0]._endCooldownCalls == 1 and h1._items[0]._cd == 0, "Item slot 0 CD must reset")
   assert(h1._items[8]._endCooldownCalls == 1 and h1._items[8]._cd == 0, "Item slot 8 (backpack) CD must reset")
   assert(#clearSpaceCalls == 2, "Both duelists must be placed via FindClearSpaceForUnit")

   -- Put spell/item back on CD and verify round 2 transition refreshes again
   h1._abilities[0]._cd = 10
   h1._items[0]._cd = 40
   h1:SetHealth(100)
   Duels.tick(team, Duels.state.roundEndsAt + 1)
   assert(Duels.state.round == 2)
   assert(h1._abilities[0]._cd == 0 and h1._items[0]._cd == 0 and h1:GetHealth() == 1500, "Round 2 must refresh hero again")
   assert(#h1._purgeCalls == 2, "Round 2 must Purge hero again")
   Duels.stop()
  end

  -- =========================================================================
  -- (c) Real solo sparring_bot lifecycle, AI tick, death win/loss, disconnect, fallback
  -- =========================================================================
  do
   Profiler.shared:reset()
   spawnedUnits = {}
   removedUnits = {}
   local h1 = makeHero("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, { level = 15, winterFoe = nil })
   h1._abilities[0] = makeAbility("sven_storm_bolt", { level = 4, behaviorInt = DOTA_ABILITY_BEHAVIOR_UNIT_TARGET, targetTeam = DOTA_UNIT_TARGET_TEAM_ENEMY })
   h1._items[0] = makeItem("item_echo_sabre")
   local solo = { [0] = h1 }

   local t0 = 100.0
   Duels.start(solo, t0, makeVec(0, 0, 128))
   local bot1 = Duels.state.sparringUnit
   assert(bot1 ~= nil and not bot1:IsNull(), "Solo duel must spawn a real sparringUnit")
   assert(bot1:GetTeamNumber() == DOTA_TEAM_BADGUYS, "sparring_bot must be on DOTA_TEAM_BADGUYS")
   assert(bot1.winterFoe == true and bot1.wcSparringBot == true, "sparring_bot flags must be set")
   assert(h1.winterFoe == true, "Solo player hero must have winterFoe=true during duel")
   assert(#bot1._controlCalls == 4, "sparring_bot must revoke control for players 0..3")
   assert(Duels.getDiagnostics().sparringActive == true, "getDiagnostics must report sparringActive=true")

   -- Tick drives sparring bot AI
   Duels.tick(solo, t0 + 0.1)
   assert(#bot1._moveAttackCalls + #bot1._castCalls >= 1, "sparring_bot must attack or cast on Duels.tick")

   -- Kill sparring_bot -> round 1 ends IMMEDIATELY (no 45s wait!), score +1, bot1 removed, round 2 bot spawned
   bot1:ForceKill()
   Duels.tick(solo, t0 + 1.0)
   assert(Duels.state.round == 2, "Killing sparring_bot must immediately advance to round 2")
   assert(Duels.state.scores[0] == 1, "Player must receive 1 win for killing sparring_bot")
   assert(removedUnits[bot1] and bot1:IsNull(), "Round 1 sparring_bot must be removed immediately")
   assert(#Duels.state.outcomes == 1 and Duels.state.outcomes[1].winner == 0 and Duels.state.outcomes[1].loser == "sparring_bot")
   assert(Duels.state.outcomes[1].results[0] == "win" and Duels.state.outcomes[1].results["sparring_bot"] == "loss")

   local bot2 = Duels.state.sparringUnit
   assert(bot2 ~= nil and bot2 ~= bot1 and not bot2:IsNull(), "Round 2 must spawn a fresh sparring_bot")

   -- Player dies in round 2 -> immediate loss for player, advance to round 3, bot2 removed, h1 respawned
   h1:ForceKill()
   Duels.tick(solo, t0 + 2.0)
   assert(Duels.state.round == 3, "Player death must immediately advance to round 3")
   assert(Duels.state.scores[0] == 1, "Player loss must not increment player score")
   assert(removedUnits[bot2] and bot2:IsNull(), "Round 2 sparring_bot must be removed")
   assert(h1:IsAlive(), "Player hero must respawn for round 3")
   assert(Duels.state.outcomes[2].winner == "sparring_bot" and Duels.state.outcomes[2].results[0] == "loss")

   -- Duels.stop() removes round 3 sparring_bot and restores h1.winterFoe=nil
   local bot3 = Duels.state.sparringUnit
   assert(bot3 ~= nil and not bot3:IsNull())
   Duels.stop()
   assert(removedUnits[bot3] and bot3:IsNull(), "stop() must remove active sparring_bot")
   assert(Duels.state.sparringUnit == nil, "stop() must clear sparringUnit reference")
   assert(Duels.getDiagnostics().sparringActive == false)
   assert(h1.winterFoe == nil, "stop() must restore solo player winterFoe=nil")

   -- Solo disconnect aborts cleanly and removes sparring_bot
   Duels.start(solo, t0 + 10, makeVec(0, 0, 128))
   local botDisc = Duels.state.sparringUnit
   assert(botDisc ~= nil)
   solo[0] = nil
   Duels.tick(solo, t0 + 10.5)
   assert(not Duels.state.active, "Solo disconnect must stop duel")
   assert(removedUnits[botDisc] and botDisc:IsNull(), "Solo disconnect must remove sparring_bot")
   assert(h1.winterFoe == nil, "Solo disconnect must restore player winterFoe=nil")

   -- Fallback path when mirror_copies lacks spawnCopyEntity
   local savedMirror = package.loaded["winter.ai.mirror_copies"]
   package.loaded["winter.ai.mirror_copies"] = {}
   local hFb = makeHero("npc_dota_hero_axe", DOTA_TEAM_GOODGUYS, { winterFoe = false })
   local fbTeam = { [0] = hFb }
   Duels.start(fbTeam, t0 + 20, makeVec(0, 0, 128))
   local fbBot = Duels.state.sparringUnit
   assert(fbBot ~= nil and fbBot:GetUnitName() == "npc_dota_hero_axe", "Fallback CreateUnitByName must spawn sparring_bot")
   assert(fbBot:GetTeamNumber() == DOTA_TEAM_BADGUYS and fbBot.winterFoe == true)
   Duels.tick(fbTeam, t0 + 20.1)
   assert(#fbBot._moveAttackCalls == 1, "Fallback sparring_bot must MoveToTargetToAttack player")
   Duels.stop()
   assert(removedUnits[fbBot] and fbBot:IsNull(), "Fallback sparring_bot must be removed on stop()")
   assert(hFb.winterFoe == false, "Fallback stop() must restore winterFoe=false")
   package.loaded["winter.ai.mirror_copies"] = savedMirror
  end

  -- =========================================================================
  -- (d) Live Duel Profiler hook & round outcome recording
  -- =========================================================================
  do
   Profiler.shared:reset()
   assert(Duels.recordEvent(0, "cast_damage", "sven_storm_bolt", 50.0) == false, "recordEvent must be no-op when inactive")
   assert(Profiler.shared.profiles[0] == nil, "Inactive recordEvent must not create a profile")

   local h1 = makeHero("npc_dota_hero_sven", DOTA_TEAM_GOODGUYS, { pos = makeVec(0, 0, 128), hp = 250, maxHp = 1000 })
   local h2 = makeHero("npc_dota_hero_lycan", DOTA_TEAM_GOODGUYS, { pos = makeVec(300, 400, 128), hp = 800, maxHp = 1000 })
   local team = { [0] = h1, [1] = h2 }
   Duels.start(team, 50.0, makeVec(0, 0, 128))
   -- Reset positions post-start so measured range is deterministic (500u) and h1 HP% is 25% (low_hp)
   h1:SetAbsOrigin(makeVec(0, 0, 128))
   h2:SetAbsOrigin(makeVec(300, 400, 128))
   h1:SetHealth(250)

   assert(Duels.recordEvent("sparring_bot", "cast_damage", "foo", 51.0) == false, "Non-integer playerId must be rejected")
   assert(Duels.recordEvent(0, "not_an_action", "foo", 51.0) == false, "Invalid actionKind must be rejected")
   assert(Duels.recordEvent(9, "cast_damage", "foo", 51.0) == false, "Non-duelist playerId must be rejected")

   assert(Duels.recordEvent(0, "cast_damage", "sven_storm_bolt", 51.0) == true, "Active duel recordEvent must return true")
   assert(Duels.recordEvent(0, "cast_control", "sven_storm_bolt", 51.1) == false, "Spam-gap filter must reject too-close event")
   assert(Duels.recordEvent(0, "cast_control", "sven_storm_bolt", 52.0) == true, "Second event after gap must succeed")

   local sum = Profiler.shared:getSummary(0)
   assert(sum ~= nil and sum.duelSamples == 2 and sum.totalSamples == 2, "Expected 2 pvp_duel samples in Profiler.shared")
   assert(math.abs(sum.preferredRange - 500) < 0.01, "Expected computed range=500, got " .. tostring(sum.preferredRange))
   assert(math.abs(sum.castCounts.cast_damage.sven_storm_bolt - 1.60) < 0.001, "pvp_duel weight must be 1.60")
   local p0 = Profiler.shared.profiles[0]
   assert(p0.coarseTotals.low_hp and p0.coarseTotals.low_hp > 0, "HP < 35% must bucket coarseCtx as low_hp")

   -- Backwards-compatible 5-arg recordDuelSample
   assert(Duels.recordDuelSample(1, "engage_melee", 200, 90, 53.0) == true, "Legacy 5-arg recordDuelSample must work")
   assert(Profiler.shared:getSummary(1).duelSamples == 1)

   -- Round outcome updates duelWins/duelLosses without polluting totalSamples / action distribution
   local distBefore = Profiler.shared:getActionDistribution(0, "low_hp", "std")
   assert(Duels.resolvePair(1, 0, 55.0) == true)
   assert(Profiler.shared.profiles[0].duelWins == 1 and (Profiler.shared.profiles[0].duelLosses or 0) == 0)
   assert(Profiler.shared.profiles[1].duelLosses == 1 and (Profiler.shared.profiles[1].duelWins or 0) == 0)
   assert(Profiler.shared:getSummary(0).totalSamples == 2, "Outcome must not pollute action totalSamples")
   local distAfter = Profiler.shared:getActionDistribution(0, "low_hp", "std")
   for _, a in ipairs(Profiler.ACTIONS) do
    assert(math.abs(distBefore[a] - distAfter[a]) < 1e-9, "Outcome must not skew action distribution")
   end

   local diag = Duels.getDiagnostics()
   assert(#diag.outcomes == 1 and diag.outcomes[1].winner == 0 and diag.outcomes[1].loser == 1)

   Duels.stop()
   assert(Duels.recordEvent(0, "cast_damage", "sven_storm_bolt", 60.0) == false, "recordEvent must be no-op after stop()")
  end
 end)

 restore()
 if not ok then error(err, 0) end
 print("[WC] duels R7 self-test passed")
 return true
end

return M
