-- Centralized Boss Classification & 3-Layer CC Immunity (Package 6.1 §1).
-- ZERO top-level require() calls and ZERO top-level Valve enum reads so this module has
-- zero circular dependencies and stays safe regardless of load order.
--
-- Layer 1: SetModifierGainedFilter -> BossImmunity.filterModifierGained(ft)
-- Layer 2: modifier_wc_boss_cc_immune runtime safety net -> BossImmunity.sweepHostileCC(parent)
-- Layer 3: Custom Lua ability/gift callsites -> BossImmunity.isBoss(u) / pack_common X.isBoss(u)

local BossImmunity = {}

BossImmunity.MODIFIER_NAME = "modifier_wc_boss_cc_immune"

-- Final Mirror Copies (u.wc == "mirror_copy") stay distinct from raid bosses so the 4v4 hero-mirror
-- teamfight keeps mirror_copies.lua CC AI. Flip this single flag to true if owner requests otherwise.
BossImmunity.INCLUDE_MIRROR_COPIES = false

-- All 7 raid bosses (8 distinct unit definitions).
BossImmunity.RAID_BOSS_UNIT_NAMES = {
 npc_winter_ogre_brute = true,
 npc_winter_ogre_frostmage = true,
 npc_winter_treant_boss = true,
 npc_winter_elder_titan_boss = true,
 npc_winter_aa_boss = true,
 npc_winter_jakiro_boss = true,
 npc_winter_enigma_boss = true,
 npc_winter_razor_boss = true,
}

-- Boss summons must NEVER receive raid-boss CC immunity even if accidentally flagged.
BossImmunity.BOSS_SUMMON_UNIT_NAMES = {
 npc_winter_treant_ent = true,
 npc_winter_enchanted_tree = true,
 npc_winter_et_spirit = true,
 npc_winter_aa_snowman = true,
 npc_winter_enigma_eidolon = true,
 npc_winter_enigma_greater_eidolon = true,
 npc_winter_razor_generator = true,
}

-- Special non-boss NPCs (Greevils, Old Year, etc.) must NEVER receive raid-boss CC immunity.
BossImmunity.SPECIAL_NPC_UNIT_NAMES = {
 npc_winter_greevil = true,
 npc_winter_old_year = true,
}

-- Explicit allowlist: non-CC debuffs, DoTs, slows, curses, marks, armor/MR shreds, and boss mechanics
-- that MUST NEVER be blocked on bosses.
BossImmunity.ALLOWED_NON_CC_MODIFIERS = {
 modifier_silencer_curse_of_the_silent = true,
 modifier_silencer_arcane_curse = true,
 modifier_batrider_sticky_napalm = true,
 modifier_wc_bat_burn = true,
 modifier_wc_gas = true,
 modifier_wc_poison = true,
 modifier_wc_slow3 = true,
 modifier_pudge_rot_slow = true,
 modifier_wc_rockslow = true,
 modifier_wc_satellite = true,
 modifier_wc_dilate = true,
 modifier_drow_ranger_frost_arrows_slow = true,
 modifier_wc_arrows = true,
 modifier_chen_penitence = true,
 modifier_wc_mark = true,
 modifier_wc_vampiric_mark = true,
 modifier_rubick_fade_bolt_debuff = true,
 modifier_wc_curse9 = true,
 modifier_bounty_hunter_track = true,
 modifier_item_skadi_slow = true,
 modifier_shivas_guard_blast = true,
 modifier_desolator_buff = true,
 modifier_item_spirit_vessel_damage = true,
 modifier_slardar_amplify_damage = true,
 modifier_wc_et_order_body = true,
 modifier_wc_et_order_spirit = true,
 modifier_drow_ranger_marksmanship_aura_bonus = true,
}

-- Explicit blocklist: native & custom hostile CC / disable / displacement modifiers ALWAYS blocked on bosses.
BossImmunity.BLOCKED_MODIFIERS = {
 -- Native CC / Disable / Displacement
 modifier_stunned = true,
 modifier_bashed = true,
 modifier_silence = true,
 modifier_silencer_global_silence = true,
 modifier_disarmed = true,
 modifier_rooted = true,
 modifier_sheepstick_debuff = true,
 modifier_eul_cyclone = true,
 modifier_wind_waker_cyclone = true,
 modifier_pudge_meat_hook = true,
 modifier_pudge_dismember = true,
 modifier_faceless_void_chronosphere_freeze = true,
 modifier_faceless_void_time_lock_stun = true,
 modifier_enigma_black_hole_pull = true,
 modifier_batrider_flaming_lasso = true,
 modifier_bane_nightmare = true,
 modifier_bane_fiends_grip = true,
 modifier_rubick_telekinesis = true,
 modifier_rubick_telekinesis_stun = true,
 modifier_drowranger_wave_of_silence = true,
 modifier_lich_sinister_gaze = true,
 modifier_puck_coiled = true,
 modifier_puck_coiled_stun = true,
 modifier_primal_beast_pulverize_victim = true,
 modifier_primal_beast_onslaught_knockback = true,
 modifier_earth_spirit_boulder_smash = true,
 modifier_earth_spirit_geomagnetic_grip = true,
 modifier_sven_storm_bolt = true,
 modifier_rod_of_atos_debuff = true,
 modifier_gungnir_debuff = true,
 modifier_orchid_malevolence_debuff = true,
 modifier_bloodthorn_debuff = true,
 modifier_heavens_halberd_debuff = true,
 modifier_abyssal_blade_debuff = true,
 modifier_winter_mute = true,
 modifier_axe_berserkers_call = true,
 modifier_legion_commander_duel = true,
 modifier_winter_wyvern_winters_curse = true,
 modifier_dark_willow_debuff_fear = true,
 modifier_lone_druid_savage_roar = true,
 modifier_queenofpain_scream_of_pain_fear = true,
 modifier_shadow_fiend_requiem_fear = true,
 modifier_keeper_of_the_light_will_o_wisp = true,
 modifier_faceless_void_timelock_freeze = true,
 modifier_tusk_walrus_punch_air_time = true,
 modifier_tusk_walrus_kick_air_time = true,
 modifier_tiny_toss = true,
 modifier_force_staff_active = true,
 modifier_item_hurricane_pike_active = true,
 modifier_item_cyclone = true,
 modifier_cyclone = true,
 modifier_tornado_tempest = true,
 modifier_knockback = true,

 -- Custom modifier_wc_* CC / Displacement
 modifier_wc_flight = true,
 modifier_wc_walrus_launch = true,
 modifier_wc_walrus_kick = true,
 modifier_wc_brew_storm_cyclone = true,
 modifier_wc_brew_void_pull = true,
 modifier_wc_bite_ice = true,
 modifier_wc_leashP = true,
 modifier_wc_quiet = true,
 modifier_wc_exile = true,
 modifier_wc_mistake = true,
 modifier_wc_tiny_knockback = true,
 modifier_wc_ogre_push = true,
 modifier_wc_nap = true,
}

-- Conservative pattern fallback for uncatalogued hostile CC modifiers.
local BLOCKED_TOKENS = {
 "stun",
 "bash",
 "silence",
 "disarm",
 "root",
 "hex",
 "sheep",
 "cyclone",
 "fear",
 "taunt",
 "sleep",
 "nightmare",
 "chronosphere_freeze",
 "black_hole_pull",
 "knockback",
 "telekinesis",
 "dismember",
 "meat_hook",
 "sinister_gaze",
 "pulverize",
 "flaming_lasso",
 "fiends_grip",
}

local SAFE_NON_CC_TOKENS = {
 "_slow",
 "_burn",
 "_curse",
 "_armor",
 "_mark",
 "_poison",
 "_damage",
 "_dot",
 "_regen",
 "_heal",
 "_track",
 "_napalm",
 "_aura",
 "_amp",
 "_debuff_dmg",
}

local function isValid(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function getUnitName(unit)
 if not isValid(unit) then return "" end
 if unit.GetUnitName then
  local name = unit:GetUnitName()
  if type(name) == "string" then return name end
 end
 if type(unit.unitName) == "string" then return unit.unitName end
 return ""
end

local function resolveEntity(entIndex)
 if entIndex == nil or entIndex < 0 then return nil end
 if not EntIndexToHScript then return nil end
 local ok, ent = pcall(EntIndexToHScript, entIndex)
 if not ok or not isValid(ent) then return nil end
 return ent
end

function BossImmunity.classifyUnit(unit)
 if not isValid(unit) then return "invalid" end
 -- CRITICAL: duels.lua:246 spawns sparring bots via Mirror.spawnCopyEntity (which sets boss=true & wc="mirror_copy").
 if unit.wcSparringBot then return "sparring_bot" end
 if unit.wcPractice then return "practice" end
 if unit.wcDummy then return "dummy" end
 if unit.wcGuardianGolem then return "guardian_golem" end
 if unit.wcDuelist then return "duelist" end
 if unit.wc == "mirror_copy" then return "mirror_copy" end
 local unitName = getUnitName(unit)
 if BossImmunity.BOSS_SUMMON_UNIT_NAMES[unitName] then return "boss_summon" end
 if BossImmunity.SPECIAL_NPC_UNIT_NAMES[unitName] then return "special_npc" end
 if BossImmunity.RAID_BOSS_UNIT_NAMES[unitName] then return "raid_boss" end
 if unit.boss or unit.winterBoss or unit.wcCategory == "boss" or (unit.IsBoss and unit:IsBoss() == true) then
  return "raid_boss"
 end
 if unit.IsRealHero and unit:IsRealHero() then return "hero" end
 return "creep"
end

function BossImmunity.isBoss(unit)
 local cls = BossImmunity.classifyUnit(unit)
 if cls == "raid_boss" then return true end
 if cls == "mirror_copy" then return BossImmunity.INCLUDE_MIRROR_COPIES == true end
 return false
end

function BossImmunity.apply(unit)
 if not BossImmunity.isBoss(unit) then return false end
 if not unit.AddNewModifier then return false end
 if unit.HasModifier and unit:HasModifier(BossImmunity.MODIFIER_NAME) then return false end
 unit:AddNewModifier(unit, nil, BossImmunity.MODIFIER_NAME, {})
 return true
end

function BossImmunity.isBlockedByPattern(modName)
 if type(modName) ~= "string" or modName == "" then return false end
 local lower = string.lower(modName)
 for _, safe in ipairs(SAFE_NON_CC_TOKENS) do
  if lower:find(safe, 1, true) then return false end
 end
 for _, tok in ipairs(BLOCKED_TOKENS) do
  if lower:find(tok, 1, true) then return true end
 end
 return false
end

function BossImmunity.isBlockedModifier(modName, parent, caster)
 if type(modName) ~= "string" or modName == "" then return false end
 if modName == BossImmunity.MODIFIER_NAME then return false end
 if not BossImmunity.isBoss(parent) then return false end
 -- Self / same-team bypass: preserves ALL boss self-states (disarm, action lock, channel, shield, guise, return, etc.)
 if not isValid(caster) or caster == parent then return false end
 if caster.GetTeamNumber and parent.GetTeamNumber and caster:GetTeamNumber() == parent:GetTeamNumber() then
  return false
 end
 if BossImmunity.ALLOWED_NON_CC_MODIFIERS[modName] then return false end
 if BossImmunity.BLOCKED_MODIFIERS[modName] then return true end
 return BossImmunity.isBlockedByPattern(modName)
end

-- Returns true to ALLOW modifier gain, false to BLOCK it (SetModifierGainedFilter contract).
function BossImmunity.filterModifierGained(ft)
 if type(ft) ~= "table" then return true end
 local modName = ft.name_const
 if type(modName) ~= "string" or modName == "" then return true end
 local parent = resolveEntity(ft.entindex_parent_const)
 if not BossImmunity.isBoss(parent) then return true end
 local caster = resolveEntity(ft.entindex_caster_const)
 if BossImmunity.isBlockedModifier(modName, parent, caster) then
  return false
 end
 return true
end

-- Layer 2 runtime safety net: strips hostile blocked CC modifiers that bypassed SetModifierGainedFilter
-- (e.g., aura-applied Chronosphere freeze or Black Hole pull). Never touches self/same-team or allowed debuffs.
function BossImmunity.sweepHostileCC(parent)
 if not BossImmunity.isBoss(parent) or not parent.FindAllModifiers then return 0 end
 local mods = parent:FindAllModifiers()
 if type(mods) ~= "table" then return 0 end
 local removed = 0
 for i = #mods, 1, -1 do
  local mod = mods[i]
  if mod and (not mod.IsNull or not mod:IsNull()) then
   local name = mod.GetName and mod:GetName() or nil
   local caster = mod.GetCaster and mod:GetCaster() or nil
   if BossImmunity.isBlockedModifier(name, parent, caster) and mod.Destroy then
    mod:Destroy()
    removed = removed + 1
   end
  end
 end
 return removed
end

return BossImmunity
