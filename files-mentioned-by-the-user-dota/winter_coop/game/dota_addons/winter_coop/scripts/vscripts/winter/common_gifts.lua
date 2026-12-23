-- R6 §14.1-§14.8: All 8 Approved Common Gifts + 3-Total / Max-2-Personal Run Draft Rules
-- + Guardian Golem Ally AI.
local Trace = require("winter.trace")

local CommonGifts = {}

CommonGifts.CATALOG = {
 {
  id = "merchants_favor",
  index = 1,
  title = "Милость торговца",
  summary = "Скидка 15% в лавке компонентов и 1 бесплатный реролл за каждый отдых.",
  shopDiscount = 0.15,
  freeRerolls = 1,
 },
 {
  id = "rune_stash",
  index = 2,
  title = "Заначка рун",
  summary = "Раз в 45 сек. боя накапливает руну усиления (до 3 зарядов) с активацией в нужный момент.",
  interval = 45,
  maxCharges = 3,
 },
 {
  id = "roomy_backpack",
  index = 3,
  title = "Вместительный рюкзак",
  summary = "Убирает задержку перекладки предметов из рюкзака и даёт +1 активный слот синергии.",
  bonusSlots = 1,
 },
 {
  id = "flawless",
  index = 4,
  title = "Безупречный",
  summary = "При >=90% HP даёт +18% урона и +12% скорости; сбрасывается на 4 сек. при получении урона.",
  hpThreshold = 90,
  dmgBonusPct = 18,
  msBonusPct = 12,
  lockout = 4.0,
 },
 {
  id = "panic_attack",
  index = 5,
  title = "Паническая атака",
  summary = "При падении HP <30%: сильное развеивание, +45% скорости и +35% скорости атаки на 4 сек. (КД 30 сек.).",
  triggerPct = 30,
  duration = 4.0,
  cooldown = 30.0,
 },
 {
  id = "heritage",
  index = 6,
  title = "Наследие",
  summary = "При смерти союзника выжившие получают +15% урона и +10 брони на 12 сек.; сохраняет 50% золота при 0 сердец.",
  dmgBonusPct = 15,
  armorBonus = 10,
  duration = 12.0,
  zeroHeartSavePct = 0.50,
 },
 {
  id = "guardian_golem",
  index = 7,
  title = "Голем-хранитель",
  summary = "Призывает автономного Голема-защитника, перехватывающего угрозы вокруг владельца (возрождение 45 сек.).",
  respawnCd = 45.0,
  leashRadius = 1000,
  tauntRadius = 420,
 },
 {
  id = "second_wind",
  index = 8,
  title = "Второе дыхание",
  summary = "Раз за бой предотвращает смертельный урон, восстанавливая 35% HP/MP и давая 1.5 сек. неуязвимости.",
  restorePct = 35,
  invulnDuration = 1.5,
 },
}

CommonGifts.BY_ID = {}
for _, g in ipairs(CommonGifts.CATALOG) do
 CommonGifts.BY_ID[g.id] = g
end

CommonGifts.playerState = {} -- [playerId] = { active = { [id] = true }, runeCharges = 0, secondWindUsed = false, panicCd = 0, golem = nil }

function CommonGifts.reset()
 for _, st in pairs(CommonGifts.playerState) do
  if st.golem and not st.golem:IsNull() and UTIL_Remove then pcall(UTIL_Remove, st.golem) end
 end
 CommonGifts.playerState = {}
end

function CommonGifts.ensure(playerId)
 local st = CommonGifts.playerState[playerId]
 if not st then
  st = {
   active = {},
   runeCharges = 0,
   secondWindUsed = false,
   panicReadyAt = 0,
   flawlessBrokenUntil = 0,
   golem = nil,
   golemRespawnAt = 0,
  }
  CommonGifts.playerState[playerId] = st
 end
 return st
end

function CommonGifts.countActive(playerId)
 local st = CommonGifts.playerState[playerId]
 if not st then return 0 end
 local n = 0
 for _, on in pairs(st.active) do if on then n = n + 1 end end
 return n
end

-- R6 Draft Rule: in game mode, max 3 total gifts (personal + common) and max 2 personal gifts.
function CommonGifts.canAcquire(playerId, giftId, personalCount, modeName)
 if not CommonGifts.BY_ID[giftId] then return false, "unknown_common_gift" end
 local st = CommonGifts.ensure(playerId)
 if st.active[giftId] then return false, "already_owned" end
 if modeName == "test" then return true, nil end
 local total = (personalCount or 0) + CommonGifts.countActive(playerId)
 if total >= 3 then return false, "max_3_total_gifts" end
 return true, nil
end

function CommonGifts.canAcquirePersonal(playerId, personalCount, modeName)
 if modeName == "test" then return true, nil end
 if (personalCount or 0) >= 2 then return false, "max_2_personal_gifts" end
 local total = (personalCount or 0) + CommonGifts.countActive(playerId)
 if total >= 3 then return false, "max_3_total_gifts" end
 return true, nil
end

function CommonGifts.grant(playerId, giftId, personalCount, modeName)
 local ok, err = CommonGifts.canAcquire(playerId, giftId, personalCount, modeName)
 if not ok then return false, err end
 local st = CommonGifts.ensure(playerId)
 st.active[giftId] = true
 Trace.log("combat", 1, "COMMON_GIFT_GRANT", "player=" .. tostring(playerId), giftId)
 return true, nil
end

function CommonGifts.revoke(playerId, giftId)
 local st = CommonGifts.ensure(playerId)
 st.active[giftId] = nil
 if giftId == "guardian_golem" and st.golem and not st.golem:IsNull() and UTIL_Remove then
  pcall(UTIL_Remove, st.golem)
  st.golem = nil
 end
 return true
end

function CommonGifts.has(playerId, giftId)
 local st = CommonGifts.playerState[playerId]
 return st ~= nil and st.active[giftId] == true
end

function CommonGifts.listActive(playerId)
 local st = CommonGifts.playerState[playerId]
 local out = {}
 if not st then return out end
 for _, g in ipairs(CommonGifts.CATALOG) do
  if st.active[g.id] then out[#out + 1] = g.id end
 end
 return out
end

function CommonGifts.onFightStart()
 for _, st in pairs(CommonGifts.playerState) do
  st.secondWindUsed = false
 end
end

-- Guardian Golem Ally AI tick (R6 §14.7): stays within 1000u leash, peels attackers off low-HP heroes.
function CommonGifts.tickGuardianGolem(playerId, ownerHero, foes, now)
 local st = CommonGifts.playerState[playerId]
 if not st or not st.active.guardian_golem then return end
 if not ownerHero or (ownerHero.IsNull and ownerHero:IsNull()) or not ownerHero:IsAlive() then return end

 if (not st.golem or st.golem:IsNull() or not st.golem:IsAlive()) and now >= (st.golemRespawnAt or 0) then
  if CreateUnitByName then
   local pos = ownerHero:GetAbsOrigin() + Vector(180, 0, 0)
   local g = CreateUnitByName("npc_dota_warlock_golem_2", pos, true, ownerHero, ownerHero, ownerHero:GetTeamNumber())
   if g and not g:IsNull() then
    g.wcGuardianGolem = true
    g.wcAutonomousAlly = true
    g:SetIdleAcquire(false)
    st.golem = g
    st.golemRespawnAt = now + CommonGifts.BY_ID.guardian_golem.respawnCd
   end
  end
  return
 end

 local g = st.golem
 if not g or g:IsNull() or not g:IsAlive() then return end
 local oPos = ownerHero:GetAbsOrigin()
 local gPos = g:GetAbsOrigin()
 if (gPos - oPos):Length2D() > CommonGifts.BY_ID.guardian_golem.leashRadius then
  g:MoveToPosition(oPos + Vector(140, 0, 0))
  return
 end
 local bestTarget, bestDist = nil, 1e9
 for _, foe in ipairs(foes or {}) do
  if foe and not foe:IsNull() and foe:IsAlive() then
   local dOwner = (foe:GetAbsOrigin() - oPos):Length2D()
   if dOwner <= CommonGifts.BY_ID.guardian_golem.leashRadius and dOwner < bestDist then
    bestDist = dOwner
    bestTarget = foe
   end
  end
 end
 if bestTarget then
  if g:GetAttackTarget() ~= bestTarget then g:MoveToTargetToAttack(bestTarget) end
 else
  local guardPos = oPos + ownerHero:GetForwardVector() * 190
  if (gPos - guardPos):Length2D() > 110 then g:MoveToPosition(guardPos) end
 end
end

return CommonGifts
