-- R6 §14.1-§14.8: All 8 Approved Common Gifts + 3-Total / Max-2-Personal Run Draft Rules
-- + Guardian Golem Ally AI.
local Trace = require("winter.trace")

local CommonGifts = {}

CommonGifts.CATALOG = {
 {id="merchants_favor",index=1,title="Благосклонность торговца",summary="Первые два обновления за отдых бесплатны.",freeRerolls=2,shopDiscount=0},
 {id="rune_stash",index=2,title="Тайник рун",summary="Периодически даёт случайную руну.",interval=50},
 {id="roomy_backpack",index=3,title="Вместительный рюкзак",summary="Пассивные свойства предметов в рюкзаке."},
 {id="flawless",index=4,title="Безупречность",summary="+2 п.п. усиления заклинаний за каждый бой без смерти.",amp=2},
 {id="panic_attack",index=5,title="Паническая атака",summary="Shukuchi и страх при низком здоровье.",triggerPct=20,cooldown=120,fear=2,healPct=2},
 {id="heritage",index=6,title="Наследство",summary="После обычного босса повышает редкость снежинок предмета."},
 {id="guardian_golem",index=7,title="Голем-хранитель",summary="Новый управляемый голем в начале боя и при каждой смерти героя команды.",duration=360,hp=500,regen=5,armor=8,damage=50},
 {id="second_wind",index=8,title="Второе дыхание",summary="Раз в 60 с следующее заклинание бесплатно при наличии маны.",interval=60},
}

CommonGifts.BY_ID = {}
for _, g in ipairs(CommonGifts.CATALOG) do
 CommonGifts.BY_ID[g.id] = g
end

CommonGifts.playerState = {}
local function clearGolems(st)
 for _,g in ipairs(st.golems) do if not g:IsNull() and UTIL_Remove then UTIL_Remove(g) end end
 st.golems={}
end
function CommonGifts.reset()
 for _,st in pairs(CommonGifts.playerState) do clearGolems(st) end
 CommonGifts.playerState={}
end
function CommonGifts.ensure(playerId)
 local st=CommonGifts.playerState[playerId]
 if not st then
  st={active={},golems={},amp=0}
  CommonGifts.playerState[playerId]=st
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
 if giftId=="second_wind" then st.nextFree=(GameRules and GameRules:GetGameTime() or 0)+CommonGifts.BY_ID.second_wind.interval end
 st.active[giftId] = true
 Trace.log("combat", 1, "COMMON_GIFT_GRANT", "player=" .. tostring(playerId), giftId)
 return true, nil
end

function CommonGifts.revoke(playerId, giftId)
 local st = CommonGifts.ensure(playerId)
 st.active[giftId] = nil
 if giftId=="guardian_golem" then clearGolems(st) end
 if giftId=="flawless" then st.amp=0 end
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

local function stats(id)
 return require("winter.snowflakes").aggregateStats(id).stats
end
function CommonGifts.spent(id,cost,t)
 local st=CommonGifts.playerState[id]
 if not st or not st.active.second_wind or cost<=0 or t<st.nextFree then return false end
 st.nextFree=t+CommonGifts.BY_ID.second_wind.interval+(stats(id).second_wind_interval or 0)
 return true
end
local function summon(team)
 for id,h in pairs(team) do
  if CommonGifts.has(id,"guardian_golem") and h.IsNull and not h:IsNull() then
   local st=CommonGifts.ensure(id)
   local cfg=CommonGifts.BY_ID.guardian_golem
   local bonus=stats(id)
   local g=CreateUnitByName("npc_dota_warlock_golem_2",h:GetAbsOrigin(),true,h,h,h:GetTeamNumber())
   if g and not g:IsNull() then
    g.wcGuardianGolem=true
    g:SetControllableByPlayer(id,true)
    g:SetBaseMaxHealth(cfg.hp+(bonus.guardian_golem_hp or 0))
    g:SetMaxHealth(cfg.hp+(bonus.guardian_golem_hp or 0))
    g:SetHealth(cfg.hp+(bonus.guardian_golem_hp or 0))
    g:SetBaseHealthRegen(cfg.regen)
    g:SetPhysicalArmorBaseValue(cfg.armor+(bonus.guardian_golem_armor or 0))
    g:SetBaseDamageMin(cfg.damage+(bonus.guardian_golem_damage or 0))
    g:SetBaseDamageMax(cfg.damage+(bonus.guardian_golem_damage or 0))
    g:AddNewModifier(h,nil,"modifier_kill",{duration=cfg.duration})
    for i=#st.golems,1,-1 do if st.golems[i]:IsNull() then table.remove(st.golems,i) end end
    table.insert(st.golems,g)
   end
  end
 end
end
function CommonGifts.onFightStart(team)
 for _,st in pairs(CommonGifts.playerState) do st.died=false end
 summon(team or {})
end
function CommonGifts.onDeath(team,id)
 CommonGifts.ensure(id).died=true
 summon(team)
end
function CommonGifts.onFightEnd(team)
 for id in pairs(team) do
  local st=CommonGifts.ensure(id)
  if st.active.flawless and not st.died then st.amp=st.amp+CommonGifts.BY_ID.flawless.amp+(stats(id).flawless_amp or 0) end
 end
end
return CommonGifts
