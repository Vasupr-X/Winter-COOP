-- Centralized Client-VM-safe Lua modifier registry for Winter Coop.
-- Auto-executed via addon_init.lua on BOTH Server VM and Client VM,
-- and re-invoked safely inside addon_game_mode.lua Activate() so modifiers
-- are always linked even if a module was cached during Precache(ctx).
-- STRICTLY ZERO require() calls, ZERO server-only globals, ZERO top-level enum reads.

local LinkModifiers = {}

function LinkModifiers.registerAll()
 local link = rawget(_G, "LinkLuaModifier") or LinkLuaModifier
 if type(link) ~= "function" then
  return 0
 end

 local motionNone = rawget(_G, "LUA_MODIFIER_MOTION_NONE")
 if motionNone == nil then motionNone = 0 end
 local motionH = rawget(_G, "LUA_MODIFIER_MOTION_HORIZONTAL")
 if motionH == nil then motionH = 1 end
 local motionV = rawget(_G, "LUA_MODIFIER_MOTION_VERTICAL")
 if motionV == nil then motionV = 2 end
 local motionBoth = rawget(_G, "LUA_MODIFIER_MOTION_BOTH")
 if motionBoth == nil then motionBoth = 3 end

 local n = 0
 local function reg(name, file, motion)
  link(name, file, motion)
  n = n + 1
 end

 -- Brewmaster R7 Thunder Clap (Walrus Punch vertical launch + Walrus Kick self-knockback)
 reg("modifier_wc_walrus_launch", "winter/modifier_wc_walrus_motion", motionV)
 reg("modifier_wc_walrus_kick", "winter/modifier_wc_walrus_motion", motionBoth)

 -- Batrider reverse-spin Flaming Lasso & Flamebreak burn
 reg("modifier_wc_lasso_reverse_orbit", "winter/modifier_wc_lasso_reverse", motionH)
 reg("modifier_wc_lasso_reverse_throw", "winter/modifier_wc_lasso_reverse", motionBoth)
 reg("modifier_wc_bat_burn", "winter/modifier_wc_lasso_reverse", motionNone)

 -- Standalone hero modifiers
 reg("modifier_wc_blue", "winter/modifier_wc_blue", motionNone)
 reg("modifier_wc_poison_dot", "winter/modifier_wc_bh_poisons", motionNone)
 reg("modifier_wc_poison_slow", "winter/modifier_wc_bh_poisons", motionNone)
 reg("modifier_wc_poison_vuln", "winter/modifier_wc_bh_poisons", motionNone)
 reg("modifier_wc_drow_slide", "winter/modifier_wc_drow_slide", motionH)
 reg("modifier_wc_drow_hypothermia", "winter/modifier_wc_drow_hypothermia", motionNone)
 reg("modifier_wc_drow_hypothermia_slow", "winter/modifier_wc_drow_hypothermia", motionNone)
 reg("modifier_wc_lich_orbit", "winter/modifier_wc_lich_orbit", motionH)
 reg("modifier_wc_pounce_leap", "winter/modifier_wc_pounce_leap", motionBoth)
 reg("modifier_wc_lycan_feral_pounce", "winter/modifier_wc_lycan_feral_pounce", motionNone)
 reg("modifier_wc_lycan_feral_pounce_buff", "winter/modifier_wc_lycan_feral_pounce", motionNone)
 reg("modifier_wc_sven_bolt_flight", "winter/modifier_wc_sven_bolt_flight", motionBoth)
 reg("modifier_wc_snowflakes", "winter/modifier_wc_snowflakes", motionNone)
 reg("modifier_wc_warcry_bonus", "winter/modifier_wc_sf_bonuses", motionNone)
 reg("modifier_wc_gods_strength_bonus", "winter/modifier_wc_sf_bonuses", motionNone)
 reg("modifier_wc_lycan_wolf_bonus", "winter/modifier_wc_sf_bonuses", motionNone)
 reg("modifier_wc_frost_arrow_slow_bonus", "winter/modifier_wc_sf_bonuses", motionNone)

 -- Brewmaster Package 6 cyclic active ultimate R
 reg("modifier_wc_brew_fire_fury", "winter/modifier_wc_brew_cyclic", motionNone)
 reg("modifier_wc_brew_storm_cyclone", "winter/modifier_wc_brew_cyclic", motionV)
 reg("modifier_wc_brew_void_pull", "winter/modifier_wc_brew_cyclic", motionH)

 -- Shared boss CC immunity indicator/state
 reg("modifier_wc_boss_cc_immune", "winter/modifier_wc_boss_cc_immune", motionNone)

 -- Enigma boss motion & debuff modifiers
 reg("modifier_wc_enigma_malefice_debuff", "winter/bosses/modifier_wc_enigma_motion", motionNone)
 reg("modifier_wc_enigma_malefice_push", "winter/bosses/modifier_wc_enigma_motion", motionH)
 reg("modifier_wc_enigma_bh_mover", "winter/bosses/modifier_wc_enigma_motion", motionH)
 reg("modifier_wc_enigma_bh_victim", "winter/bosses/modifier_wc_enigma_motion", motionH)
 reg("modifier_wc_enigma_scepter_pull", "winter/bosses/modifier_wc_enigma_motion", motionNone)
 reg("modifier_wc_enigma_eidolon_split", "winter/bosses/modifier_wc_enigma_motion", motionNone)

 -- Elder Titan boss modifiers (pure-data cfg only)
 reg("modifier_wc_et_fall", "winter/bosses/titan_modifiers", motionV)
 reg("modifier_wc_et_cast_lock", "winter/bosses/titan_modifiers", motionNone)
 reg("modifier_wc_et_projection", "winter/bosses/titan_modifiers", motionNone)
 reg("modifier_wc_et_return", "winter/bosses/titan_modifiers", motionNone)
 reg("modifier_wc_et_order_body", "winter/bosses/titan_modifiers", motionNone)
 reg("modifier_wc_et_order_spirit", "winter/bosses/titan_modifiers", motionNone)
 reg("modifier_wc_et_slow", "winter/bosses/titan_modifiers", motionNone)
 reg("modifier_wc_et_stun", "winter/bosses/titan_modifiers", motionNone)
 reg("modifier_wc_et_splitter_pull", "winter/bosses/titan_modifiers", motionH)
 reg("modifier_wc_et_cleave", "winter/bosses/titan_modifiers", motionNone)

 -- Normal encounter standalone motion modifiers
 reg("modifier_wc_tiny_knockback", "winter/encounters/modifier_wc_tiny_knockback", motionH)
 -- Lich Gift 2 (Frost Shield Cocoon) modifiers (Client-VM safe)
 reg("modifier_wc_rescue", "winter/modifier_wc_rescue", motionNone)
 reg("modifier_wc_rescue_cocoon", "winter/modifier_wc_rescue", motionNone)

 -- Evacuation Greevil modifiers
 reg("modifier_wc_greevil_free", "wc_evacuation", motionNone)
 reg("modifier_wc_greevil_latched", "wc_evacuation", motionH)
 reg("modifier_wc_greevil_stunned", "wc_evacuation", motionNone)
 reg("modifier_wc_greevil_drag", "wc_evacuation", motionH)

 -- Old Year throne modifiers
 reg("modifier_wc_old_year_seated", "winter/old_year", motionNone)
 reg("modifier_wc_old_year_active", "winter/old_year", motionNone)

 -- Merchants & Approved NPCs modifiers (Client-VM safe)
 reg("modifier_wc_npc_interactable", "winter/npc_modifiers", motionNone)
 reg("modifier_wc_npc_mephisto", "winter/npc_modifiers", motionNone)
 reg("modifier_wc_npc_oracle_card", "winter/npc_modifiers", motionNone)
 reg("modifier_wc_npc_timber_reactive", "winter/npc_modifiers", motionNone)
 reg("modifier_wc_npc_ogre_buff", "winter/npc_modifiers", motionNone)
 reg("modifier_wc_npc_phoenix_save", "winter/npc_modifiers", motionNone)

 -- Ogre Duo motion & status modifiers (Client-VM safe)
 reg("modifier_wc_ogre_leap_motion", "winter/bosses/modifier_wc_ogre_motion", motionBoth)
 reg("modifier_wc_ogre_push_motion", "winter/bosses/modifier_wc_ogre_motion", motionBoth)
 reg("modifier_wc_ogre_frost_shield", "winter/bosses/ogre_duo_modifiers", motionNone)
 reg("modifier_wc_ogre_frost_slow", "winter/bosses/ogre_duo_modifiers", motionNone)
 reg("modifier_wc_ogre_channel", "winter/bosses/ogre_duo_modifiers", motionNone)
 reg("modifier_wc_ogre_action_lock", "winter/bosses/ogre_duo_modifiers", motionNone)
 reg("modifier_wc_ogre_enrage", "winter/bosses/ogre_duo_modifiers", motionNone)
 reg("modifier_wc_ogre_frostbite", "winter/bosses/ogre_duo_modifiers", motionNone)
 reg("modifier_wc_ogre_duo_stun", "winter/bosses/ogre_duo_modifiers", motionNone)
 reg("modifier_wc_ogre_cold_embrace", "winter/bosses/ogre_duo_modifiers", motionNone)

 -- Treant Protector boss modifiers (Client-VM safe via wc_treant)
 reg("modifier_wc_treant_guise", "wc_treant", motionNone)
 reg("modifier_wc_treant_ambush_root", "wc_treant", motionNone)
 reg("modifier_wc_treant_living_armor", "wc_treant", motionNone)
 reg("modifier_wc_treant_enchanted_tree", "wc_treant", motionNone)
 reg("modifier_wc_treant_vine_slow", "wc_treant", motionNone)
 reg("modifier_wc_treant_leech_seed", "wc_treant", motionNone)

 -- R6/R7 boss modifiers in wc_bosses_extra (Jakiro, Razor, AA, Enigma, ET)
 reg("modifier_wc_boss_no_hpbar", "wc_bosses_extra", motionNone)
 reg("modifier_wc_bone_chill", "wc_bosses_extra", motionNone)
 reg("modifier_wc_aa_snowman_hits", "wc_bosses_extra", motionNone)
 reg("modifier_wc_cold_feet_boss", "wc_bosses_extra", motionNone)
 reg("modifier_wc_boss_frozen", "wc_bosses_extra", motionNone)
 reg("modifier_wc_jakiro_liquid_fire", "wc_bosses_extra", motionNone)
 reg("modifier_wc_jakiro_liquid_frost", "wc_bosses_extra", motionNone)
 reg("modifier_wc_jakiro_dual_breath_burn", "wc_bosses_extra", motionNone)
 reg("modifier_wc_jakiro_dual_breath_slow", "wc_bosses_extra", motionNone)
 reg("modifier_wc_aa_no_heal", "wc_bosses_extra", motionNone)
 reg("modifier_wc_aa_vortex_slow", "wc_bosses_extra", motionNone)
 reg("modifier_wc_aa_boss_disarm", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_link", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_link_buff", "wc_bosses_extra", motionNone)
 reg("modifier_wc_enigma_malefice", "wc_bosses_extra", motionNone)
 reg("modifier_wc_et_sleep", "wc_bosses_extra", motionNone)
 reg("modifier_wc_enigma_blackhole_pull", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_plasma_slow", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_gen_channeling", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_chain_proc", "wc_bosses_extra", motionNone)
 reg("modifier_wc_aa_crystal_nova_slow", "wc_bosses_extra", motionNone)
 reg("modifier_wc_aa_ice_blast_flight", "wc_bosses_extra", motionNone)
 reg("modifier_wc_jakiro_disarm", "wc_bosses_extra", motionNone)
 reg("modifier_wc_jakiro_ice_wall_slow", "wc_bosses_extra", motionNone)
 reg("modifier_wc_jakiro_dive_flight", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_ball_flight", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_gen_blocked", "wc_bosses_extra", motionNone)
 reg("modifier_wc_razor_overload_stun", "wc_bosses_extra", motionNone)

 return n
end

return LinkModifiers
