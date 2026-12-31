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

-- Boss self-state modifiers that must always remain allowed even if caster is nil / -1 / destroyed.
-- Note (§3.1): modifier_wc_ogre_duo_stun and modifier_wc_razor_overload_stun are NOT unconditional
-- self-states; they live in SOURCE_VERIFIED_EXCEPTION_MODIFIERS and require exact parent+caster pairs.
BossImmunity.BOSS_SELF_STATE_MODIFIERS = {
 modifier_wc_boss_cc_immune = true,
 modifier_wc_aa_boss_disarm = true,
 modifier_wc_aa_ice_blast_flight = true,
 modifier_wc_jakiro_dive_flight = true,
 modifier_wc_ogre_action_lock = true,
 modifier_wc_ogre_channel = true,
 modifier_wc_ogre_cold_embrace = true,
 modifier_wc_ogre_enrage = true,
 modifier_wc_ogre_frost_shield = true,
 modifier_wc_razor_ball_flight = true,
 modifier_wc_treant_guise = true,
 modifier_wc_treant_living_armor = true,
 modifier_wc_et_cast_lock = true,
 modifier_wc_et_return = true,
 modifier_wc_et_order_body = true,
 modifier_wc_et_order_spirit = true,
}

-- §3.1: Strictly source-verified boss mechanic CC exceptions.
-- Allowed ONLY when BOTH parent unit name AND valid caster unit name match the exact boss mechanic.
BossImmunity.SOURCE_VERIFIED_EXCEPTION_MODIFIERS = {
 modifier_wc_ogre_duo_stun = {
  parent = "npc_winter_ogre_frostmage",
  casters = { npc_winter_ogre_brute = true },
 },
 modifier_wc_razor_overload_stun = {
  parent = "npc_winter_razor_boss",
  casters = {
   npc_winter_razor_boss = true,
   npc_winter_razor_generator = true,
  },
 },
}

-- §5 & §5.1: Fail-closed allowlist for Chen Holy Persuasion (wc_tame).
-- Independent of boss CC immunity! Only explicitly categorized "small" and "medium" creeps may be tamed.
BossImmunity.TAMEABLE_CATEGORIES = {
 small = true,
 medium = true,
}

-- Complete audit of ALL 69 unit definitions in scripts/npc/npc_units_custom.txt across all 9 encounters,
-- 7 main bosses (8 unit defs), boss/encounter summons, projectiles, and special/hub NPCs.
-- Borderline medium units with spells (wildwing_ripper, troll_healer, troll_net, golem_granite) match
-- real codebase category="medium" tags and are flagged for owner confirmation in MAIN_TEAM_HANDOFF_PKG9_FIXES.md.
BossImmunity.UNIT_TAME_CATEGORY = {
 -- Allowed: "small" (11)
 npc_winter_wolf = "small",
 npc_winter_vhoul = "small",
 npc_winter_ghost = "small",
 npc_winter_troll_melee = "small",
 npc_winter_golem_stone = "small",
 npc_winter_wildwing_small = "small",
 npc_winter_bear_small = "small",
 npc_winter_walrus_small = "small",
 npc_winter_walrus_large = "special_npc",
 npc_winter_meepo = "small",
 npc_winter_gaoler = "small",
 npc_winter_pinecone = "small",
 npc_winter_mushroom = "small",

 -- Allowed: "medium" (8)
 npc_winter_alpha = "medium",
 npc_winter_wraith = "medium",
 npc_winter_troll_healer = "medium",
 npc_winter_troll_net = "medium",
 npc_winter_golem_granite = "medium",
 npc_winter_wildwing_ripper = "medium",
 npc_winter_bear_large = "medium",
 npc_winter_clockwerk = "medium",

 -- Forbidden: "captain" (9 encounter captains)
 npc_winter_blood = "captain",
 npc_winter_prophet = "captain",
 npc_winter_troll_thief = "captain",
 npc_winter_tiny = "captain",
 npc_winter_hawk_main = "captain",
 npc_winter_ursa = "captain",
 npc_winter_megameepo = "captain",
 npc_winter_tinker = "captain",
 npc_winter_hoodwink = "captain",

 -- Forbidden: "boss" (7 main bosses = 8 unit definitions)
 npc_winter_ogre_brute = "boss",
 npc_winter_ogre_frostmage = "boss",
 npc_winter_treant_boss = "boss",
 npc_winter_elder_titan_boss = "boss",
 npc_winter_aa_boss = "boss",
 npc_winter_jakiro_boss = "boss",
 npc_winter_enigma_boss = "boss",
 npc_winter_razor_boss = "boss",

 -- Forbidden: "boss_summon" (boss/captain summons, structures & projectiles = 11)
 npc_winter_treant_ent = "boss_summon",
 npc_winter_enchanted_tree = "boss_summon",
 npc_winter_et_spirit = "boss_summon",
 npc_winter_aa_snowman = "boss_summon",
 npc_winter_enigma_eidolon = "boss_summon",
 npc_winter_enigma_greater_eidolon = "boss_summon",
 npc_winter_razor_generator = "boss_summon",
 npc_winter_hawk_minion = "boss_summon",
 npc_winter_meepo_hole = "boss_summon",
 npc_winter_cog_proj = "boss_summon",
 npc_winter_missile_proj = "boss_summon",

 -- Forbidden: "special_npc" (hub/shop/event NPCs, legacy props & helpers = 20)
 npc_winter_greevil = "special_npc",
 npc_winter_old_year = "special_npc",
 npc_winter_merchant_west = "special_npc",
 npc_winter_merchant_east = "special_npc",
 npc_winter_merchant_bottom = "special_npc",
 npc_winter_npc_master = "special_npc",
 npc_winter_npc_oracle = "special_npc",
 npc_winter_npc_mephisto = "special_npc",
 npc_winter_npc_yaykin = "special_npc",
 npc_winter_npc_timber = "special_npc",
 npc_winter_npc_ogre_magi = "special_npc",
 npc_winter_npc_phoenix = "special_npc",
 npc_winter_phoenix_egg = "special_npc",
 npc_winter_snow = "special_npc",
 npc_winter_ice = "special_npc",
 npc_wc_target = "special_npc",
 npc_wc_gust_ice = "special_npc",
 npc_wc_sticky_visual = "special_npc",
 npc_wc_practice = "special_npc",
 npc_wc_ball = "special_npc",
}

-- Explicit allowlist: non-CC debuffs, DoTs, marks, armor/MR shreds, heal reduction, and boss mechanics.
-- Per Owner Mandate §3, ALL pure slow modifiers and slow-bearing modifiers listed in the Pkg9 mandate
-- have been moved to BLOCKED_MODIFIERS. Borderline mixed modifiers (napalm, dilate, arcane_curse,
-- curse_of_the_silent, last_word, wc_gas) are flagged for owner decision in MAIN_TEAM_HANDOFF_PKG9_FIXES.md.
BossImmunity.ALLOWED_NON_CC_MODIFIERS = {
 modifier_silencer_curse_of_the_silent = true,
 modifier_silencer_arcane_curse = true,
 modifier_silencer_int_steal = true,
 modifier_silencer_brain_drain = true,
 modifier_silencer_glaives_of_wisdom_debuff = true,
 modifier_silencer_last_word = true,
 modifier_batrider_sticky_napalm = true,
 modifier_wc_bat_burn = true,
 modifier_wc_poison = true,
 modifier_wc_poison_dot = true,
 modifier_wc_poison_vuln = true,
 modifier_wc_satellite = true,
 modifier_wc_dilate = true,
 modifier_wc_drow_hypothermia = true,
 modifier_wc_arrows = true,
 modifier_wc_mark = true,
 modifier_wc_vampiric_mark = true,
 modifier_rubick_fade_bolt_debuff = true,
 modifier_wc_curse9 = true,
 modifier_bounty_hunter_track = true,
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
 modifier_silencer_last_word_disarm = true,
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
 modifier_item_rod_of_atos_debuff = true,
 modifier_item_gungnir_debuff = true,
 modifier_item_orchid_malevolence_debuff = true,
 modifier_item_bloodthorn_debuff = true,
 modifier_item_heavens_halberd_debuff = true,
 modifier_item_abyssal_blade_debuff = true,
 modifier_item_nullifier_mute = true,
 modifier_item_ethereal_blade_ethereal = true,
 modifier_item_sheepstick_debuff = true,
 modifier_item_eul_cyclone = true,
 modifier_item_wind_waker_cyclone = true,
 modifier_item_cyclone = true,
 modifier_cyclone = true,
 modifier_tornado_tempest = true,
 modifier_knockback = true,
 modifier_enigma_malefice = true,
 modifier_shadow_shaman_voodoo = true,
 modifier_shadow_shaman_shackles = true,
 modifier_lion_voodoo = true,
 modifier_lion_impale = true,
 modifier_nyx_assassin_impale = true,
 modifier_crystal_maiden_frostbite = true,
 modifier_ember_spirit_searing_chains = true,
 modifier_naga_siren_ensnare = true,
 modifier_treant_overgrowth = true,
 modifier_meepo_earthbind = true,
 modifier_abyssal_underlord_pit_of_malice_ensare = true,
 modifier_skywrath_mage_ancient_seal = true,
 modifier_invoker_cold_snap = true,
 modifier_invoker_tornado = true,
 modifier_invoker_deafening_blast_knockback = true,
 modifier_dark_seer_vacuum = true,
 modifier_mars_arena_of_blood_leash = true,
 modifier_hoodwink_bushwhack_trap = true,
 modifier_pugna_decrepify = true,
 modifier_void_spirit_aether_remnant_pull = true,
 modifier_storm_spirit_electric_vortex_pull = true,
 modifier_obsidian_destroyer_astral_imprisonment_prison = true,
 modifier_shadow_demon_disruption = true,
 modifier_kunkka_x_marks_the_spot = true,
 modifier_kunkka_torrent = true,
 modifier_disruptor_glimpse = true,
 modifier_disruptor_static_storm = true,
 modifier_slark_pounce_leash = true,
 modifier_puck_dream_coil = true,
 modifier_magnataur_skewer_impact = true,
 modifier_magnataur_reverse_polarity = true,
 modifier_doom_bringer_doom = true,
 modifier_spirit_breaker_charge_of_darkness = true,
 modifier_spirit_breaker_nether_strike = true,
 modifier_tusk_snowball_target = true,
 modifier_brewmaster_storm_cyclone = true,
 modifier_windrunner_shackle_shot = true,
 modifier_rattletrap_cog_push = true,
 modifier_vengefulspirit_nether_swap = true,
 modifier_oracle_fortunes_end_purge = true,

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
 modifier_wc_rage = true,

 -- §3 Movement & Attack Slows (moved from ALLOWED_NON_CC_MODIFIERS + native slow debuffs)
 modifier_wc_poison_slow = true,
 modifier_wc_slow3 = true,
 modifier_pudge_rot_slow = true,
 modifier_wc_rot_slow_bonus = true,
 modifier_wc_rockslow = true,
 modifier_drow_ranger_frost_arrows_slow = true,
 modifier_wc_frost_arrow_slow_bonus = true,
 modifier_wc_drow_hypothermia_slow = true,
 modifier_item_skadi_slow = true,
 modifier_shivas_guard_blast = true,
 modifier_chen_penitence = true,
 modifier_wc_proxy_slow = true,
 modifier_wc_gas = true, -- Verified pure MS slow in winter/combat.lua:124-129 (no DoT in modifier)
 modifier_item_diffusal_blade_slow = true,
 modifier_item_orb_of_venom_debuff_slow = true,
 modifier_item_orb_of_frost_debuff = true,
 modifier_item_orb_of_corrosion_debuff = true,
 modifier_crystal_maiden_crystal_nova = true,
 modifier_lich_frost_nova_slow = true,
 modifier_ursa_earthshock = true,
 modifier_viper_poison_attack_slow = true,
 modifier_viper_corrosive_skin_slow = true,
 modifier_enchantress_untouchable_slow = true,

 -- §3.1 Spoofed boss-exception stuns (allowed ONLY for exact source-verified parent+caster pairs)
 modifier_wc_ogre_duo_stun = true,
 modifier_wc_razor_overload_stun = true,
}

-- Conservative pattern fallback for uncatalogued hostile CC modifiers.
-- Use "_silence" (bounded against "_silencer_") and "silenced" so uncatalogued modifier_silencer_*
-- non-CC debuffs are never false-positived.
local BLOCKED_TOKENS = {
 "stun",
 "bash",
 "_silence",
 "silenced",
 "disarm",
 "root",
 "slow",
 "leash",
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

-- Option A (Owner Ruling #4): selective hard-interrupt CC classification for opt-in boss hooks ONLY.
-- Never includes roots, pure disarms, slows, non-CC debuffs, or unknown modifiers.
local INTERRUPT_CC_KIND = {
 -- Hex
 modifier_sheepstick_debuff = "hex",
 modifier_item_sheepstick_debuff = "hex",
 modifier_shadow_shaman_voodoo = "hex",
 modifier_lion_voodoo = "hex",
 -- Silence
 modifier_silence = "silence",
 modifier_silencer_global_silence = "silence",
 modifier_drowranger_wave_of_silence = "silence",
 modifier_orchid_malevolence_debuff = "silence",
 modifier_item_orchid_malevolence_debuff = "silence",
 modifier_bloodthorn_debuff = "silence",
 modifier_item_bloodthorn_debuff = "silence",
 modifier_skywrath_mage_ancient_seal = "silence",
 modifier_disruptor_static_storm = "silence",
 modifier_doom_bringer_doom = "silence",
 modifier_winter_mute = "silence",
 modifier_wc_quiet = "silence",
 -- Stun / Bash / Cyclone / Sleep / Suppression
 modifier_stunned = "stun",
 modifier_bashed = "stun",
 modifier_sven_storm_bolt = "stun",
 modifier_abyssal_blade_debuff = "stun",
 modifier_item_abyssal_blade_debuff = "stun",
 modifier_faceless_void_time_lock_stun = "stun",
 modifier_faceless_void_timelock_freeze = "stun",
 modifier_rubick_telekinesis = "stun",
 modifier_rubick_telekinesis_stun = "stun",
 modifier_puck_coiled_stun = "stun",
 modifier_primal_beast_pulverize_victim = "stun",
 modifier_lion_impale = "stun",
 modifier_nyx_assassin_impale = "stun",
 modifier_invoker_cold_snap = "stun",
 modifier_invoker_tornado = "stun",
 modifier_kunkka_torrent = "stun",
 modifier_hoodwink_bushwhack_trap = "stun",
 modifier_magnataur_reverse_polarity = "stun",
 modifier_windrunner_shackle_shot = "stun",
 modifier_enigma_malefice = "stun",
 modifier_eul_cyclone = "stun",
 modifier_item_eul_cyclone = "stun",
 modifier_wind_waker_cyclone = "stun",
 modifier_item_wind_waker_cyclone = "stun",
 modifier_item_cyclone = "stun",
 modifier_cyclone = "stun",
 modifier_brewmaster_storm_cyclone = "stun",
 modifier_wc_brew_storm_cyclone = "stun",
 modifier_wc_walrus_launch = "stun",
 modifier_pudge_dismember = "stun",
 modifier_bane_fiends_grip = "stun",
 modifier_bane_nightmare = "stun",
 modifier_shadow_shaman_shackles = "stun",
}

local function matchesSilenceToken(lower)
 return lower:find("_silence[^%a]") ~= nil or lower:sub(-8) == "_silence" or lower:find("silenced", 1, true) ~= nil
end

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

local function isSourceVerifiedBossException(modName, parent, caster)
 local spec = BossImmunity.SOURCE_VERIFIED_EXCEPTION_MODIFIERS[modName]
 if not spec then return false end
 if not isValid(parent) or not isValid(caster) then return false end
 if getUnitName(parent) ~= spec.parent then return false end
 local casterName = getUnitName(caster)
 return spec.casters[casterName] == true
end

function BossImmunity.getUnitTameCategory(unit)
 if not isValid(unit) then return "unknown" end
 if unit.wc == "mirror_copy" or unit.wcSparringBot or unit.wcDuelist then return "mirror_copy" end
 if unit.wcPractice or unit.wcDummy or unit.wcGuardianGolem then return "special_npc" end
 if unit.boss or unit.winterBoss or unit.wcCategory == "boss" or (unit.IsBoss and unit:IsBoss() == true) then
  return "boss"
 end
 if (unit.IsRealHero and unit:IsRealHero() == true) or (unit.IsHero and unit:IsHero() == true) then
  return "hero"
 end
 if unit.captain == true or unit.elite == true or unit.wcCategory == "captain" or unit.wcCategory == "elite" or unit.wcRole == "captain" then
  return "captain"
 end
 local unitName = getUnitName(unit)
 local mapped = BossImmunity.UNIT_TAME_CATEGORY[unitName]
 if mapped then return mapped end
 if BossImmunity.RAID_BOSS_UNIT_NAMES[unitName] then return "boss" end
 if BossImmunity.BOSS_SUMMON_UNIT_NAMES[unitName] then return "boss_summon" end
 if BossImmunity.SPECIAL_NPC_UNIT_NAMES[unitName] then return "special_npc" end
 return "unknown"
end

-- Strict fail-closed eligibility check for Chen Holy Persuasion (wc_tame).
-- Independent of boss CC immunity! Returns true ONLY for verified "small" and "medium" enemy creeps.
-- R8 exclusions shared by the game and Lab target selection.
local r8TameExcluded = {
 clockwerk = true, bear_large = true, troll_net = true,
 golem_granite = true, wildwing_ripper = true, walrus_large = true,
}

function BossImmunity.isR8TameExcluded(unit)
 if not isValid(unit) then return false end
 local name = getUnitName(unit)
 local kind = name and name:match("^npc_winter_(.+)$")
 return (kind and r8TameExcluded[kind] == true) or r8TameExcluded[unit.wc] == true
end

function BossImmunity.isTameableByChen(unit, caster)
 if not isValid(unit) or unit.wcUntameable or BossImmunity.isR8TameExcluded(unit) then return false end
 if unit.IsAlive and not unit:IsAlive() then return false end
 if unit.wcTamed then return false end
 if not unit.winterFoe then return false end
 if caster and isValid(caster) and caster.GetTeamNumber and unit.GetTeamNumber and unit:GetTeamNumber() == caster:GetTeamNumber() then
  return false
 end
 if unit.IsAncient and unit:IsAncient() == true then return false end
 if unit.IsBuilding and unit:IsBuilding() == true then return false end
 if unit.IsIllusion and unit:IsIllusion() == true then return false end
 if unit.IsSummoned and unit:IsSummoned() == true then return false end
 if unit.IsConsideredHero and unit:IsConsideredHero() == true then return false end
 local cat = BossImmunity.getUnitTameCategory(unit)
 return BossImmunity.TAMEABLE_CATEGORIES[cat] == true
end

function BossImmunity.classifyInterruptCC(modName)
 if type(modName) ~= "string" or modName == "" then return nil end
 if BossImmunity.BOSS_SELF_STATE_MODIFIERS[modName]
  or BossImmunity.ALLOWED_NON_CC_MODIFIERS[modName]
  or BossImmunity.SOURCE_VERIFIED_EXCEPTION_MODIFIERS[modName]
 then
  return nil
 end
 local exact = INTERRUPT_CC_KIND[modName]
 if exact then return exact end
 local lower = string.lower(modName)
 -- Pure knockback components (e.g. modifier_drowranger_wave_of_silence_knockback) are blocked by
 -- BossImmunity but are NOT silence/stun/hex interrupts for Option A.
 if lower:find("_knockback", 1, true) then
  return nil
 end
 if lower:find("hex", 1, true) or lower:find("sheep", 1, true) or lower:find("voodoo", 1, true) then
  return "hex"
 end
 if matchesSilenceToken(lower) then
  return "silence"
 end
 if lower:find("stun", 1, true)
  or lower:find("bash", 1, true)
  or lower:find("cyclone", 1, true)
  or lower:find("sleep", 1, true)
  or lower:find("nightmare", 1, true)
 then
  return "stun"
 end
 return nil
end

function BossImmunity.isBlockedByPattern(modName)
 if type(modName) ~= "string" or modName == "" then return false end
 local lower = string.lower(modName)
 -- Evaluate BLOCKED_TOKENS first; safe exceptions belong strictly in ALLOWED_NON_CC_MODIFIERS
 -- and BOSS_SELF_STATE_MODIFIERS so suffixes like _aura/_damage never mask hostile CC.
 for _, tok in ipairs(BLOCKED_TOKENS) do
  if tok == "_silence" then
   if lower:find("_silence[^%a]") or lower:sub(-8) == "_silence" then return true end
  elseif lower:find(tok, 1, true) then
   return true
  end
 end
 return false
end

function BossImmunity.isBlockedModifier(modName, parent, caster)
 if type(modName) ~= "string" or modName == "" then return false end
 if modName == BossImmunity.MODIFIER_NAME then return false end
 if not BossImmunity.isBoss(parent) then return false end
 -- §3.1: Enforce exact parent+caster match BEFORE generic same-team bypass for duo/overload stun exceptions.
 if BossImmunity.SOURCE_VERIFIED_EXCEPTION_MODIFIERS[modName] then
  return not isSourceVerifiedBossException(modName, parent, caster)
 end
 if BossImmunity.BOSS_SELF_STATE_MODIFIERS[modName] then return false end
 if BossImmunity.ALLOWED_NON_CC_MODIFIERS[modName] then return false end
 -- Self / same-team bypass applies ONLY when caster is valid (never fail open on nil / -1 / destroyed caster).
 if isValid(caster) then
  if caster == parent then return false end
  if caster.GetTeamNumber and parent.GetTeamNumber and caster:GetTeamNumber() == parent:GetTeamNumber() then
   return false
  end
 end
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
  if type(parent.wcOnBlockedInterruptCC) == "function" then
   local ccKind = BossImmunity.classifyInterruptCC(modName)
   if ccKind then
    local ability = resolveEntity(ft.entindex_ability_const)
    pcall(parent.wcOnBlockedInterruptCC, parent, ccKind, modName, caster, ability)
   end
  end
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
    if type(parent.wcOnBlockedInterruptCC) == "function" then
     local ccKind = BossImmunity.classifyInterruptCC(name)
     if ccKind then
      pcall(parent.wcOnBlockedInterruptCC, parent, ccKind, name, caster, nil)
     end
    end
    local ok = pcall(mod.Destroy, mod)
    if ok then removed = removed + 1 end
   end
  end
 end
 return removed
end

return BossImmunity
