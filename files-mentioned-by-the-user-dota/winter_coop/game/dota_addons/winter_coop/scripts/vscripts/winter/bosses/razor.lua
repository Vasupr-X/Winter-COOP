local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.7 Boss: Razor
-- 8 Perimeter Generators, untargetable Static Link stealing damage to Razor,
-- synchronized Plasma Fields (boss + active generators), and Chained Basic Attack
-- with D/N damage redistribution across N chained heroes.
-- STRICTLY NO Eye of the Storm per approved R6 spec!
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")

local Razor = {}

Razor.CFG = {
 unitName = "npc_winter_razor_boss",
 generatorUnitName = "npc_winter_razor_generator",
 duration = 300,
 generatorCount = 8, -- R6 §2.4.7: 8 perimeter generators
 generatorOrbitRadius = 1150, -- [П]
 generatorHp = 1200, -- [П]
 staticLinkBreakDist = 760, -- [П]
 staticLinkDuration = 7.0,
 staticLinkStealPerSec = 24,
 plasmaRadius = 680, -- [П]
 plasmaGenRadius = 360, -- [П]
 plasmaWindup = 1.1,
 plasmaDamage = 210,
 chainAttackDamage = 360, -- base D redistributed as D / N across N chained heroes!
 chainAttackRadius = 460,
 chainAttackCd = 2.4,
}

Razor.ASSETS = {
 plasmaFx = "particles/units/heroes/hero_razor/razor_plasmafield.vpcf",
 linkFx = "particles/units/heroes/hero_razor/razor_static_link.vpcf",
 chainFx = "particles/units/heroes/hero_razor/razor_base_attack_impact.vpcf",
 soundPlasma = "Ability.PlasmaField",
 soundLink = "Ability.static.start",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

-- Pure-Lua testable D/N damage redistribution helper (R6 §2.4.7).
function Razor.computeChainDamage(baseDamage, chainedCount)
 local n = math.max(1, math.floor(tonumber(chainedCount) or 1))
 return (tonumber(baseDamage) or Razor.CFG.chainAttackDamage) / n
end

function Razor.spawnGenerators(mgr, st)
 st.generators = {}
 local c = st.center
 for i = 1, Razor.CFG.generatorCount do
  local ang = (i - 1) / Razor.CFG.generatorCount * math.pi * 2
  local pos = Vector(c.x + math.cos(ang) * Razor.CFG.generatorOrbitRadius, c.y + math.sin(ang) * Razor.CFG.generatorOrbitRadius, c.z or 0)
  local g = CreateUnitByName(Razor.CFG.generatorUnitName, pos, true, st.boss, st.boss, DOTA_TEAM_BADGUYS)
  if g and not g:IsNull() then
   g.winterFoe = true
   g.wc = "razor_generator"
   g:SetMaxHealth(Razor.CFG.generatorHp)
   g:SetHealth(Razor.CFG.generatorHp)
   mgr:trackEntity(g, "razor_generator")
   mgr.objects:registerObject({
    id = "razor_gen_" .. i,
    kind = "razor_generator",
    entity = g,
    pos = { x = pos.x, y = pos.y, z = pos.z },
   })
   st.generators[#st.generators + 1] = g
  end
 end
 Trace.log("boss", 2, "RAZOR_GENERATORS", "count=" .. #st.generators)
 return #st.generators
end

function Razor.castStaticLink(mgr, st, target)
 if not st or not isAlive(st.boss) or not isAlive(target) then return false end
 if st.boss.EmitSound then st.boss:EmitSound(Razor.ASSETS.soundLink) end
 local endsAt = GameRules:GetGameTime() + Razor.CFG.staticLinkDuration
 local debuff = target:FindModifierByName("modifier_wc_razor_link")
  or target:AddNewModifier(st.boss, nil, "modifier_wc_razor_link", { duration = Razor.CFG.staticLinkDuration + 6 })
 local buff = st.boss:FindModifierByName("modifier_wc_razor_link_buff")
  or st.boss:AddNewModifier(st.boss, nil, "modifier_wc_razor_link_buff", { duration = Razor.CFG.staticLinkDuration + 6 })
 local fx = nil
 if ParticleManager then
  fx = ParticleManager:CreateParticle(Razor.ASSETS.linkFx, PATTACH_POINT_FOLLOW, st.boss)
  ParticleManager:SetParticleControlEnt(fx, 0, st.boss, PATTACH_POINT_FOLLOW, "attach_static", st.boss:GetAbsOrigin(), true)
  ParticleManager:SetParticleControlEnt(fx, 1, target, PATTACH_POINT_FOLLOW, "attach_hitloc", target:GetAbsOrigin(), true)
  mgr:trackParticle(fx)
 end
 local active = true
 mgr:trackTimer(function() active = false end)
 Driver.think(mgr,st,DoUniqueString("razor_link"), function()
  if not active or not isAlive(st.boss) or not isAlive(target) or GameRules:GetGameTime() >= endsAt
   or (st.boss:GetAbsOrigin() - target:GetAbsOrigin()):Length2D() > Razor.CFG.staticLinkBreakDist then
   if fx and ParticleManager then
    mgr:releaseParticle(fx)
   end
   return nil
  end
  local delta = math.floor(Razor.CFG.staticLinkStealPerSec * 0.5)
  if debuff and not debuff:IsNull() then debuff:SetStackCount(debuff:GetStackCount() + delta) end
  if buff and not buff:IsNull() then buff:SetStackCount(buff:GetStackCount() + delta) end
  return 0.5
 end, 0.5)
 Trace.log("boss", 2, "RAZOR_STATIC_LINK", "target=" .. tostring(target:GetUnitName()))
 return true
end

function Razor.castSyncedPlasmaField(mgr, st)
 if not st or not isAlive(st.boss) then return false end
 if st.boss.EmitSound then st.boss:EmitSound(Razor.ASSETS.soundPlasma) end
 local sources = { { pos = st.boss:GetAbsOrigin(), radius = Razor.CFG.plasmaRadius } }
 for _, g in ipairs(st.generators or {}) do
  if isAlive(g) then
   sources[#sources + 1] = { pos = g:GetAbsOrigin(), radius = Razor.CFG.plasmaGenRadius }
  end
 end
 local now = GameRules:GetGameTime()
 for i, src in ipairs(sources) do
  mgr.objects:registerHazard({
   id = "razor_plasma_" .. i .. "_" .. math.floor(now * 10),
   kind = "razor_plasma_field",
   shape = "circle",
   pos = { x = src.pos.x, y = src.pos.y, z = src.pos.z },
   radius = src.radius,
   telegraph = true,
   severity = 2,
   expiresAt = now + Razor.CFG.plasmaWindup,
  })
  if ParticleManager then
   local fx = ParticleManager:CreateParticle(Razor.ASSETS.plasmaFx, PATTACH_WORLDORIGIN, nil)
   ParticleManager:SetParticleControl(fx, 0, src.pos)
   ParticleManager:SetParticleControl(fx, 1, Vector(src.radius, src.radius, 1))
   ParticleManager:ReleaseParticleIndex(fx)
  end
 end
 local active = true
 mgr:trackTimer(function() active = false end)
 Driver.think(mgr,st,DoUniqueString("razor_plasma"), function()
  if not active or not isAlive(st.boss) then return nil end
  local hitOnce = {}
  for _, src in ipairs(sources) do
   for id, h in pairs(mgr.team or {}) do
    if isAlive(h) and not hitOnce[id] and (h:GetAbsOrigin() - src.pos):Length2D() <= src.radius then
     hitOnce[id] = true
     Driver.damage({ victim = h, attacker = st.boss, damage = Razor.CFG.plasmaDamage, damage_type = DAMAGE_TYPE_MAGICAL })
    end
   end
  end
  return nil
 end, Razor.CFG.plasmaWindup)
 Trace.log("boss", 2, "RAZOR_PLASMA_FIELD", "sources=" .. #sources)
 return true
end

-- R6 §2.4.7: Chained Basic Attack redistributes total D across N nearby chained heroes as D / N.
function Razor.fireChainedAttack(mgr, st, primaryTarget)
 if not st or not isAlive(st.boss) or not isAlive(primaryTarget) then return false, 0 end
 local chained = { primaryTarget }
 local seen = { [primaryTarget] = true }
 local origin = primaryTarget:GetAbsOrigin()
 for _, h in pairs(mgr.team or {}) do
  if isAlive(h) and not seen[h] and (h:GetAbsOrigin() - origin):Length2D() <= Razor.CFG.chainAttackRadius then
   seen[h] = true
   chained[#chained + 1] = h
  end
 end
 local buff = st.boss:FindModifierByName("modifier_wc_razor_link_buff")
 local bonus = buff and not buff:IsNull() and buff:GetStackCount() or 0
 local perHeroDmg = Razor.computeChainDamage(Razor.CFG.chainAttackDamage + bonus, #chained)
 for _, h in ipairs(chained) do
  if ParticleManager then
   local hit = ParticleManager:CreateParticle(Razor.ASSETS.chainFx, PATTACH_ABSORIGIN_FOLLOW, h)
   ParticleManager:SetParticleControlEnt(hit, 0, h, PATTACH_POINT_FOLLOW, "attach_hitloc", h:GetAbsOrigin(), true)
   ParticleManager:ReleaseParticleIndex(hit)
  end
  Driver.damage({ victim = h, attacker = st.boss, damage = perHeroDmg, damage_type = DAMAGE_TYPE_PHYSICAL })
 end
 Trace.log("boss", 2, "RAZOR_CHAIN_ATTACK", "n=" .. #chained, "perHero=" .. math.floor(perHeroDmg))
 return true, perHeroDmg
end

function Razor.precache(ctx)
 PrecacheResource("particle", Razor.ASSETS.chainFx, ctx)
 PrecacheUnitByNameSync(Razor.CFG.unitName, ctx)
 PrecacheUnitByNameSync(Razor.CFG.generatorUnitName, ctx)
 PrecacheResource("particle", Razor.ASSETS.plasmaFx, ctx)
 PrecacheResource("particle", Razor.ASSETS.linkFx, ctx)
 PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_razor.vsndevts", ctx)
end

function Razor.init()
 Registry.register({
  id = "boss_razor",
  title = "Рейзор (Razor)",
  kind = "boss",
  duration = Razor.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local boss = CreateUnitByName(Razor.CFG.unitName, c + Vector(0, 620, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "razor"
   boss.wcCategory = "boss"
   mgr:trackEntity(boss, "boss_razor")
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local st = {
    boss = boss,
    center = { x = c.x, y = c.y, z = c.z },
    generators = {},
    nextActionAt = GameRules:GetGameTime() + 2.5,
    nextChainAt = GameRules:GetGameTime() + 2.0,
   }
   Razor.spawnGenerators(mgr, st)
   encState.razorState = st
   Driver.register(mgr,{
    id = "razor",
    kind = "razor",
    entity = boss,
    phases = { { id = "storm_grid", minHpPct = 0 } },
    -- Strictly NO Eye of the Storm per R6 §2.4.7!
    patterns = {
     { id = "static_link", cooldown = 11, priority = 1.8 },
     { id = "synced_plasma_field", cooldown = 9, priority = 1.9, major = true },
    },
   })
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.razorState
   if not st or not isAlive(st.boss) then return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("razor")
   local targets=Driver.tick(mgr,bState,world,now)
   if targets and now >= st.nextChainAt then
    st.nextChainAt = now + Razor.CFG.chainAttackCd
    local primary = targets[1].entity
    if isAlive(primary) then Razor.fireChainedAttack(mgr, st, primary) end
   end
   if not targets or now < st.nextActionAt then return end
   local patId,hint=Driver.choose(mgr,bState,world,now,targets)
   if not patId then return end
   st.nextActionAt = now + 3.8
   Driver.issue(mgr,bState,patId,hint.target,function()
   if patId == "static_link" and hint and hint.target then
    return Razor.castStaticLink(mgr, st, hint.target)
   elseif patId == "synced_plasma_field" then
    return Razor.castSyncedPlasmaField(mgr, st)
   end
   end)
  end,
  onCleanup = function(mgr, encState)
   encState.razorState = nil
  end,
 })
end

return Razor
