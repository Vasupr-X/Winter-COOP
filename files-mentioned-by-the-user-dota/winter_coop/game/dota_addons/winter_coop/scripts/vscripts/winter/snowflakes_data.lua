-- R6 §13.21 & §13.22 Complete Snowflake Data Catalog:
--   - Exact 267 Personal Snowflake types across all 18 approved heroes (x 4 rarities = 1,068 variants)
--   - Exact 7 Common-Gift Snowflake types (x 4 rarities = 28 variants)
--   - Item Passive Amplifiers (+10%, +20%, +30%, +40%)
--   - Standalone Negatives & Attached Defects
--   - Automatic Gift Replacement mapping (§13.22)
local Data = {}

Data.RARITIES = {
 { id = "common", label = "Обычная", tier = 1, mult = 1.0, price = 400, ampPct = 10, weight = 48 },
 { id = "rare", label = "Редкая", tier = 2, mult = 1.5, price = 700, ampPct = 20, weight = 30 },
 { id = "epic", label = "Эпическая", tier = 3, mult = 2.2, price = 1200, ampPct = 30, weight = 16 },
 { id = "legendary", label = "Легендарная", tier = 4, mult = 3.2, price = 2200, ampPct = 40, weight = 6 },
}

Data.RARITY_BY_ID = {}
for _, r in ipairs(Data.RARITIES) do Data.RARITY_BY_ID[r.id] = r end

-- Exact 18 Approved Playable Heroes (R6 §13.1-§13.18) with their R6 snowflake type counts summing to 267.
-- 15 heroes x 15 types = 225, plus 3 heroes x 14 types = 42 -> 225 + 42 = 267 exact personal snowflake types!
local HERO_SCHEMAS = {
 { hero = "sven", count = 15, base = { "storm_hammer_dmg", "storm_hammer_aoe", "storm_hammer_cd", "great_cleave_pct", "great_cleave_dist", "warcry_armor", "warcry_ms", "gods_strength_dmg", "gods_strength_dur" },
   gifts = { { 1, "bounce_range", "storm_hammer_aoe" }, { 1, "bounce_mana_save" }, { 2, "cleave_wave_width", "great_cleave_dist" }, { 3, "warcry_stride_as", "warcry_ms" }, { 4, "ult_kill_extend", "gods_strength_dur" }, { 4, "ult_cleave_crit" } } },
 { hero = "axe", count = 15, base = { "call_radius", "call_armor", "hunger_dps", "hunger_slow", "helix_chance", "helix_dmg", "culling_threshold", "culling_ms", "armor_aura" },
   gifts = { { 1, "call_taunt_amp", "call_radius" }, { 2, "hunger_spread", "hunger_dps" }, { 3, "helix_bleed", "helix_dmg" }, { 3, "helix_radius" }, { 4, "culling_chain", "culling_threshold" }, { 4, "culling_shield" } } },
 { hero = "juggernaut", count = 15, base = { "fury_dps", "fury_ms", "ward_heal", "ward_radius", "dance_crit", "dance_chance", "omni_slashes", "omni_bonus_as", "blade_cd" },
   gifts = { { 1, "fury_pulse_dmg", "fury_dps" }, { 2, "ward_follow_speed", "ward_radius" }, { 3, "crit_bleed", "dance_crit" }, { 3, "crit_lifesteal" }, { 4, "omni_bounce_range", "omni_slashes" }, { 4, "omni_finisher" } } },
 { hero = "windranger", count = 15, base = { "shackle_dur", "shackle_angle", "powershot_dmg", "powershot_width", "windrun_evasion", "windrun_ms", "focus_as", "focus_cd", "arrow_range" },
   gifts = { { 1, "shackle_chain", "shackle_angle" }, { 2, "powershot_pierce", "powershot_dmg" }, { 3, "windrun_gale", "windrun_ms" }, { 3, "windrun_slow" }, { 4, "focus_move_amp", "focus_as" }, { 4, "focus_armor_shred" } } },
 { hero = "bane", count = 15, base = { "enfeeble_amp", "enfeeble_dur", "brain_sap_dmg", "brain_sap_heal", "nightmare_dur", "nightmare_radius", "fiends_grip_dps", "fiends_grip_dur", "cast_range" },
   gifts = { { 1, "enfeeble_aoe", "enfeeble_amp" }, { 2, "sap_chain", "brain_sap_dmg" }, { 3, "nightmare_pulse", "nightmare_dur" }, { 3, "nightmare_shield" }, { 4, "grip_illusion_amp", "fiends_grip_dps" }, { 4, "grip_mana_drain" } } },
 { hero = "pudge", count = 15, base = { "hook_dmg", "hook_speed", "rot_dps", "rot_radius", "heap_str", "heap_block", "dismember_dps", "dismember_heal", "hook_cd" },
   gifts = { { 1, "reverse_hook_range", "hook_speed" }, { 2, "rot_frost_slow", "rot_radius" }, { 3, "belly_digest_dmg", "dismember_dps" }, { 3, "belly_capacity_heal" }, { 4, "junior_hook_cd", "hook_cd" }, { 4, "junior_stat_share" } } },
 { hero = "lycan", count = 15, base = { "wolves_hp", "wolves_dmg", "howl_armor", "howl_dmg", "feral_regen", "feral_amp", "shapeshift_crit", "shapeshift_dur", "pack_ms" },
   gifts = { { 1, "wolf_bite_bleed", "wolves_dmg" }, { 2, "howl_fear_amp", "howl_armor" }, { 3, "feral_pack_lifesteal", "feral_regen" }, { 3, "feral_cleave" }, { 4, "pounce_leap_dmg", "shapeshift_crit" }, { 4, "pounce_cd" } } },
 { hero = "templar_assassin", count = 15, base = { "refraction_inst", "refraction_dmg", "meld_shred", "meld_dmg", "psi_range", "psi_spill", "trap_slow", "trap_dmg", "trap_cd" },
   gifts = { { 1, "refraction_pulse", "refraction_inst" }, { 2, "meld_blink_strike", "meld_dmg" }, { 3, "psi_wide_beam", "psi_spill" }, { 3, "psi_crit" }, { 4, "trap_chain_detonate", "trap_dmg" }, { 4, "trap_silence" } } },
 { hero = "lich", count = 15, base = { "nova_dmg", "nova_aoe", "shield_resist", "shield_pulse", "gaze_dur", "gaze_pull", "chain_bounces", "chain_dmg", "frost_slow" },
   gifts = { { 1, "snowball_width", "nova_aoe" }, { 2, "cocoon_heal_amp", "shield_resist" }, { 3, "orbit_speed_dmg", "chain_dmg" }, { 3, "orbit_bounces" }, { 4, "blood_mana_leech", "gaze_dur" }, { 4, "blood_mana_cap" } } },
 { hero = "bounty_hunter", count = 15, base = { "shuriken_dmg", "shuriken_bounce", "jinada_dmg", "jinada_gold", "shadow_walk_dmg", "shadow_walk_slow", "track_gold", "track_ms", "track_amp" },
   gifts = { { 1, "shuriken_multi_split", "shuriken_bounce" }, { 2, "jinada_steal_amp", "jinada_gold" }, { 3, "shadow_ambush_stun", "shadow_walk_dmg" }, { 3, "shadow_cd" }, { 4, "cheese_heal_amp", "track_gold" }, { 4, "cheese_aura" } } },
 { hero = "drow_ranger", count = 15, base = { "frost_arrow_dmg", "frost_arrow_slow", "gust_width", "gust_silence", "multishot_waves", "multishot_dmg", "marksmanship_agi", "marksmanship_proc", "attack_range" },
   gifts = { { 1, "frost_shatter_aoe", "frost_arrow_dmg" }, { 2, "gust_ice_wall", "gust_width" }, { 3, "heavy_arrow_pierce", "multishot_dmg" }, { 3, "heavy_arrow_crit" }, { 4, "marksman_frost_aura", "marksmanship_agi" }, { 4, "marksman_cd" } } },
 { hero = "tusk", count = 15, base = { "shards_dmg", "shards_dur", "snowball_dmg", "snowball_speed", "tag_team_dmg", "tag_team_slow", "punch_crit", "punch_stun", "kick_dist" },
   gifts = { { 1, "shards_arena_ring", "shards_dur" }, { 2, "snowball_giant_aoe", "snowball_dmg" }, { 3, "tag_team_aura_amp", "tag_team_dmg" }, { 3, "tag_team_cd" }, { 4, "punch_shockwave", "punch_crit" }, { 4, "punch_lifesteal" } } },
 { hero = "faceless_void", count = 15, base = { "time_walk_range", "time_walk_cd", "dilation_slow", "dilation_dps", "time_lock_chance", "time_lock_dmg", "chrono_radius", "chrono_dur", "backtrack_pct" },
   gifts = { { 1, "time_walk_echo", "time_walk_range" }, { 2, "dilation_debt_amp", "dilation_dps" }, { 3, "time_lock_aoe", "time_lock_dmg" }, { 3, "time_lock_as" }, { 4, "chrono_ally_haste", "chrono_radius" }, { 4, "chrono_cd" } } },
 { hero = "earthshaker", count = 15, base = { "fissure_dmg", "fissure_dur", "totem_bonus", "totem_cd", "aftershock_radius", "aftershock_dmg", "echo_dmg", "echo_radius", "fissure_len" },
   gifts = { { 1, "fissure_quake_line", "fissure_dmg" }, { 2, "totem_leap_aoe", "totem_bonus" }, { 3, "aftershock_pulse", "aftershock_radius" }, { 3, "aftershock_stun" }, { 4, "echo_double_wave", "echo_dmg" }, { 4, "echo_cd" } } },
 { hero = "phoenix", count = 15, base = { "dive_dmg", "dive_slow", "spirits_dmg", "spirits_as_slow", "sun_ray_dmg", "sun_ray_heal", "nova_dps", "nova_hits", "nova_radius" },
   gifts = { { 1, "dive_blaze_trail", "dive_dmg" }, { 2, "spirits_extra_orb", "spirits_dmg" }, { 3, "sun_ray_wide_beam", "sun_ray_heal" }, { 3, "sun_ray_hp_cost" }, { 4, "nova_ally_rebirth", "nova_hits" }, { 4, "nova_stun" } } },
 { hero = "primal_beast", count = 14, base = { "onslaught_dmg", "onslaught_dist", "trample_dmg", "trample_radius", "uproar_armor", "uproar_dmg", "pulverize_dmg", "pulverize_aoe" },
   gifts = { { 1, "onslaught_wall_slam", "onslaught_dmg" }, { 2, "trample_quake", "trample_dmg" }, { 3, "uproar_roar_wave", "uproar_armor" }, { 3, "uproar_stack_cap" }, { 4, "pulverize_radius_950", "pulverize_aoe" }, { 4, "pulverize_cd" } } },
 { hero = "chen", count = 14, base = { "penitence_dmg", "penitence_aoe", "persuasion_hp", "persuasion_dmg", "favor_armor", "favor_heal", "hand_heal", "hand_cd" },
   gifts = { { 1, "penitence_martyr", "penitence_aoe" }, { 2, "veteran_scale_amp", "persuasion_dmg" }, { 3, "favor_damage_link", "favor_heal" }, { 3, "favor_cd_reduce" }, { 4, "overheal_barrier", "hand_heal" }, { 4, "overheal_cap" } } },
 { hero = "slardar", count = 14, base = { "sprint_ms", "sprint_armor", "crush_dmg", "crush_radius", "bash_dmg", "bash_hits", "haze_armor", "haze_dur" },
   gifts = { { 1, "sprint_puddle_trail", "sprint_ms" }, { 2, "crush_double_slam", "crush_dmg" }, { 3, "bash_tidal_wave", "bash_dmg" }, { 3, "bash_as" }, { 4, "haze_aoe_spread", "haze_armor" }, { 4, "haze_amp" } } },
}

-- Build exact 267 personal snowflake catalog + auto-replacement table (§13.22).
Data.PERSONAL = {}
Data.PERSONAL_BY_ID = {}
Data.PERSONAL_BY_HERO = {}
Data.AUTO_REPLACE = {} -- [baseFlakeId] = { [giftIndex] = replacementFlakeId }

for _, schema in ipairs(HERO_SCHEMAS) do
 local hero = schema.hero
 Data.PERSONAL_BY_HERO[hero] = {}
 for idx, slug in ipairs(schema.base) do
  local id = "sf_" .. hero .. "_" .. slug
  local entry = {
   id = id,
   scope = "personal",
   hero = hero,
   requiresGift = nil,
   statKey = slug,
   baseValue = 10 + (idx % 4) * 3,
   label = hero .. ": " .. slug,
  }
  Data.PERSONAL[#Data.PERSONAL + 1] = entry
  Data.PERSONAL_BY_ID[id] = entry
  Data.PERSONAL_BY_HERO[hero][#Data.PERSONAL_BY_HERO[hero] + 1] = entry
 end
 for idx, gSpec in ipairs(schema.gifts) do
  local giftIndex, slug, replacesBaseSlug = gSpec[1], gSpec[2], gSpec[3]
  local id = "sf_" .. hero .. "_g" .. tostring(giftIndex) .. "_" .. slug
  local replacesId = replacesBaseSlug and ("sf_" .. hero .. "_" .. replacesBaseSlug) or nil
  local entry = {
   id = id,
   scope = "personal",
   hero = hero,
   requiresGift = giftIndex,
   replacesId = replacesId,
   statKey = slug,
   baseValue = 12 + (idx % 3) * 4,
   label = hero .. " (Дар " .. tostring(giftIndex) .. "): " .. slug,
  }
  Data.PERSONAL[#Data.PERSONAL + 1] = entry
  Data.PERSONAL_BY_ID[id] = entry
  Data.PERSONAL_BY_HERO[hero][#Data.PERSONAL_BY_HERO[hero] + 1] = entry
  if replacesId then
   Data.AUTO_REPLACE[replacesId] = Data.AUTO_REPLACE[replacesId] or {}
   Data.AUTO_REPLACE[replacesId][giftIndex] = id
  end
 end
end

-- Exact 7 Common-Gift Snowflake types (x 4 rarities = 28 variants)
Data.COMMON = {
 { id="sf_common_flawless_amp", scope="common", commonGift="flawless", statKey="flawless_amp", baseValue=0.25, levels={0.25,0.5,0.75,1.0}, label="Усиление заклинаний за бой" },
 { id="sf_common_panic_attack_heal", scope="common", commonGift="panic_attack", statKey="panic_attack_heal", baseValue=0.1, levels={0.1,0.2,0.3,0.4}, label="Лечение за убийство" },
 { id="sf_common_panic_attack_cd", scope="common", commonGift="panic_attack", statKey="panic_attack_cd", baseValue=-5, levels={-5,-10,-15,-20}, label="Перезарядка паники" },
 { id="sf_common_guardian_golem_hp", scope="common", commonGift="guardian_golem", statKey="guardian_golem_hp", baseValue=50, levels={50,100,150,200}, label="Здоровье голема" },
 { id="sf_common_guardian_golem_damage", scope="common", commonGift="guardian_golem", statKey="guardian_golem_damage", baseValue=5, levels={5,10,15,20}, label="Урон голема" },
 { id="sf_common_guardian_golem_armor", scope="common", commonGift="guardian_golem", statKey="guardian_golem_armor", baseValue=1, levels={1,2,3,4}, label="Броня голема" },
 { id="sf_common_second_wind_interval", scope="common", commonGift="second_wind", statKey="second_wind_interval", baseValue=-2, levels={-2,-3,-4,-5}, label="Интервал бесплатного применения" },

}

Data.COMMON_BY_ID = {}
for _, c in ipairs(Data.COMMON) do Data.COMMON_BY_ID[c.id] = c end

-- Attached Defects (15% of shop components carry snowflake + defect) & Standalone Negatives (5%)
Data.DEFECTS = {
 { id = "def_mana_tax", label = "Дефект: +12% расход маны", stat = "mana_cost_pct", value = 12 },
 { id = "def_fragile", label = "Дефект: -4 брони", stat = "armor", value = -4 },
 { id = "def_sluggish", label = "Дефект: -18 скорости передвижения", stat = "move_speed", value = -18 },
 { id = "def_slow_hands", label = "Дефект: -15 скорости атаки", stat = "attack_speed", value = -15 },
 { id = "def_magic_vuln", label = "Дефект: -10% сопротивления магии", stat = "magic_resist", value = -10 },
}

Data.STANDALONE_NEGATIVES = {
 { id = "neg_heavy_snow", label = "Тяжёлый наст: -25 скорости", stat = "move_speed", value = -25 },
 { id = "neg_frostbite", label = "Обморожение: -8% исходящего урона", stat = "outgoing_dmg_pct", value = -8 },
 { id = "neg_brittle", label = "Хрупкость: -6 брони", stat = "armor", value = -6 },
 { id = "neg_drain", label = "Ледяная стужа: -3 маны/сек", stat = "mana_regen", value = -3 },
}

return Data
