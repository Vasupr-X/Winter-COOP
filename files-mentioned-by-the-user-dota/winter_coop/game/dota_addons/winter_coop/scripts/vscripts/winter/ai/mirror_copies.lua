-- Final Boss: Mirror Copies (KB Chapter 10, R6 §2.5 & 02_PLAYER_DOUBLES.md).
-- 3-layer separation:
--   1. Identity / BuildSnapshot -> independent enemy-side hero entity (ZERO shared handles / player-slot rights)
--   2. CombatPolicy -> legal hero ability/item/attack/kite/peel action generator (full CC & order-commitment guards)
--   3. StyleProfile Utility AI -> score = baseline + styleDeviation + continuity + teamSignal - risk
--      + observed reaction delay + bounded short-lived Team Request Board.
local ArenaCfg = require("winter.arena_cfg")
local Profiler = require("winter.ai.player_profiler")
local Registry = require("winter.encounters.registry")
local Trace = require("winter.trace")

local Mirror = {}

Mirror.ASSETS = {
 leadInFx = "particles/items2_fx/teleport_start.vpcf",
 spawnFx = "particles/items2_fx/teleport_end.vpcf",
 ringFx = "particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 soundSpawn = "Hero_Muerta.Ofrenda.Spawn",
}

Mirror.MIRROR_TINT = { 150, 195, 255 }

Mirror.CFG = {
 decisionInterval = 0.20,
 requestTTL = 2.5,
 peelRequestCooldown = 2.6, -- >= requestTTL so low-HP mirrors do not spam duplicate requests
 styleWeight = 1.45,
 continuityBonus = 0.18,
 teamSignalWeight = 0.40,
 riskWeight = 0.55,
 duration = 360,
 castCommitSec = 0.45,
 attackCommitSec = 0.38,
 moveCommitSec = 0.28,
 spawnLeadInSec = 1.0,
 spawnSoundStaggerSec = 0.15,
 spawnMargin = 260,
 kiteMargin = 180,
 kiteStepDist = 320,
 noTargetAoEFallbackRange = 450,
 selfBuffEnemyProximity = 1200,
 woundedAllyHpPct = 50,
 peelHpPct = 42,
 antiExploitScanStashAndGround = true, -- [TRIAL_PARAM] Dec 28 Delta §3.8: scan stash 9..14 + all owned ground drops map-wide
 copyHpBasePct = 120, -- R8 author ruling: 120% HP + 5 pp per remaining team heart, snapshotted at creation
 copyAttackBasePct = 115, -- R8 author ruling: 115% attack damage + 5 pp per remaining team heart, snapshotted at creation
 copyPerTeamHeartPct = 5,
}

function Mirror.computeCopyMultipliers(teamHearts)
 local hearts = math.max(0, math.floor(tonumber(teamHearts) or 0))
 local bonus = hearts * (Mirror.CFG.copyPerTeamHeartPct or 5)
 return (Mirror.CFG.copyHpBasePct or 120) + bonus, (Mirror.CFG.copyAttackBasePct or 115) + bonus
end

-- Safe copy exclusion rules for build snapshots:
--   - UI/system helpers (`wc_exit`, `wc_client`) have no valid combat role on enemy AI.
--   - `wc_drow_slide_multishot` steers via player cursor (`wc_aim` Panorama hook) and would stall/misfire on AI.
--   - Placeholder / map interaction abilities are never combat spells.
--   - Unleveled abilities (level < 1) are always skipped.
--   - Hidden abilities are skipped EXCEPT leveled talents (`special_bonus_*`) and leveled innates (`IsInnate()`).
local EXCLUDED_COPY_ABILITIES = {
 wc_exit = true,
 wc_client = true,
 wc_drow_slide_multishot = true,
 wc_jump = true,
 wc_jaunt = true,
 wc_lasso_release = true,
 generic_hidden = true,
 ability_capture = true,
 ability_lamp_use = true,
 ability_pluck_lotus = true,
 twin_gate_portal_warp = true,
}

-- Map active gift-swapped wc_* hero abilities back to their native Dota 2 counterparts
-- so Mirror Copies cast real functional spells at the matching level instead of missing swapped slots.
local KNOWN_SWAPPED_TO_NATIVE = {
 wc_reverse_hook = "pudge_meat_hook",
 wc_snow = "lich_frost_nova",
 wc_orbit = "lich_chain_frost",
 wc_drow_slide_multishot = "drow_ranger_multishot",
 wc_lycan_pounce = "lycan_feral_impulse",
 wc_dash = "juggernaut_blade_fury",
 wc_dance = "juggernaut_blade_dance",
 wc_steps = "juggernaut_omni_slash",
 wc_track = "bounty_hunter_track",
 wc_toss = "bounty_hunter_shuriken_toss",
 wc_weak = "bane_enfeeble",
 wc_sap = "bane_brain_sap",
 wc_gripboss = "bane_fiends_grip",
 wc_pen = "chen_penitence",
 wc_tame = "chen_holy_persuasion",
 wc_favor = "chen_divine_favor",
 wc_rolling = "earth_spirit_rolling_boulder",
 wc_allyrock = "earth_spirit_petrify",
 wc_gripstone = "earth_spirit_geomagnetic_grip",
 wc_dilate = "faceless_void_time_dilation",
 wc_zone = "faceless_void_chronosphere",
 wc_borrow = "rubick_spell_steal",
 wc_lift = "rubick_telekinesis",
 wc_fade = "rubick_fade_bolt",
 wc_orb = "puck_illusory_orb",
 wc_phase = "puck_phase_shift",
 wc_anchor = "puck_dream_coil",
 wc_shiftcoil = "puck_dream_coil",
 wc_vow = "silencer_glaives_of_wisdom",
 wc_airraid = "batrider_flamebreak",
 wc_salvo = "batrider_flamebreak",
 wc_momentum = "primal_beast_onslaught",
 wc_clap = "brewmaster_thunder_clap",
 wc_element = "brewmaster_primal_split",
 wc_brew_earth_boulder = "brewmaster_primal_split",
 wc_brew_fire_fury = "brewmaster_primal_split",
 wc_brew_storm_tornado = "brewmaster_primal_split",
 wc_brew_void_pull = "brewmaster_primal_split",
 wc_link = "wisp_tether",
 wc_rotate = "wisp_spirits",
 wc_move = "wisp_relocate",
 wc_fire = "batrider_firefly",
 wc_sven_storm_bolt = "sven_storm_bolt",
 wc_techies_sticky_bomb = "techies_sticky_bomb",
 wc_techies_reactive_tazer = "techies_reactive_tazer",
 wc_techies_suicide = "techies_suicide",
 wc_primal_beast_trample = "primal_beast_trample",
 wc_primal_beast_rock_throw = "primal_beast_rock_throw",
 wc_primal_beast_pulverize = "primal_beast_pulverize",
}

local function resolveSwappedNative(name)
 if type(name) ~= "string" or not string.find(name, "^wc_") then return nil end
 local key = string.sub(name, 4)
 local roster = package.loaded["winter.roster"]
 if roster and type(roster.spells) == "table" and type(roster.spells[key]) == "string" then
  return roster.spells[key]
 end
 return KNOWN_SWAPPED_TO_NATIVE[name]
end

local function getEffectiveAttackRange(u)
 if not u then return nil end
 if u.Script_GetAttackRange then
  local okR, r = pcall(u.Script_GetAttackRange, u)
  if okR and type(r) == "number" and r > 0 then return r end
 end
 if u.GetAttackRange then
  local okR, r = pcall(u.GetAttackRange, u)
  if okR and type(r) == "number" and r > 0 then return r end
 end
 if u.IsRangedAttacker then
  local okA, isR = pcall(u.IsRangedAttacker, u)
  if okA then return isR and 550 or 150 end
 end
 return nil
end

local function derivePreferredRange(copyState, summary)
 if summary and summary.syntheticId then
  return summary.preferredRange
 end
 if summary and summary.preferredRange and summary.preferredRange ~= 420 then
  return summary.preferredRange
 end
 local atkR = getEffectiveAttackRange(copyState and copyState.entity)
 if atkR then
  if atkR <= 300 then return math.max(150, atkR) end
  return math.min(680, math.max(420, atkR - 60))
 end
 return (summary and summary.preferredRange) or 420
end

local SNOWFLAKE_MOD_FIELDS = {
 "armor",
 "health",
 "mana",
 "move_speed",
 "attack_speed",
 "damage",
 "spell_amp",
 "cooldown_pct",
 "hp_regen",
 "mana_regen",
 "magic_resist",
 "outgoing_dmg_pct",
 "mana_cost_pct",
 "flakeCount",
}

local CONTROL_PATTERNS = {
 "stun", "storm_bolt", "chaos_bolt", "hook", "hex", "gust", "fissure",
 "shackle", "impale", "frostbite", "sleep", "silence", "roar", "ravage",
 "black_hole", "chronosphere", "tornado", "cyclone", "sheepstick", "orchid",
 "bloodthorn", "abyssal", "echo_stomp", "slithereen_crush", "hoof_stomp",
 "reverse_polarity", "berserkers_call",
}

local DEFENSIVE_PATTERNS = {
 "shield", "heal", "warcry", "shift", "tether", "armor", "guard", "barrier",
 "shell", "shallow_grave", "borrowed_time", "black_king_bar", "ghost", "glimmer",
 "mekansm", "guardian_greaves", "pipe", "crimson", "lotus", "satanic",
 "blade_mail", "force_staff", "hurricane_pike", "healing_ward", "living_armor",
 "cold_embrace", "false_promise", "purification", "heavenly_grace",
 "press_the_attack", "aphotic_shield",
}

local SELF_DEFENSIVE_NO_TARGET_PATTERNS = {
 "black_king_bar", "satanic", "blade_mail", "ghost", "warcry",
 "mekansm", "guardian_greaves", "pipe", "crimson_guard", "gods_strength",
 "enrage", "battle_trance", "borrowed_time", "chemical_rage", "shapeshift",
 "phase_boots", "arcane_boots", "mask_of_madness", "press_the_attack",
}

local OFFENSIVE_AOE_NO_TARGET_PATTERNS = {
 "echo_stomp", "blade_fury", "thunder_clap", "earthshock", "rot",
 "shivas_guard", "slithereen_crush", "hoof_stomp", "ravage",
 "reverse_polarity", "berserkers_call", "scream_of_pain", "plasma_field",
 "epicenter", "freezing_field", "pulse_nova", "diabolic_edict",
 "whirling_axes", "anchor_smash", "quill_spray", "double_edge",
 "overwhelming_odds", "primal_roar",
}

local GLOBAL_NO_TARGET_PATTERNS = {
 "global_silence", "thundergods_wrath", "hand_of_god",
}

local ALLY_DEFENSIVE_PATTERNS = {
 "force_staff", "hurricane_pike", "glimmer_cape", "lotus_orb",
 "wisp_tether", "tether", "living_armor", "healing_ward", "shallow_grave",
 "aphotic_shield", "purification", "heavenly_grace", "press_the_attack",
 "cold_embrace", "false_promise", "solar_crest",
}

-- Baseline tactical item table: items are usable even with 0 profiler observations,
-- while observed profiler cast counts add a strong priority/style boost (+0.35..+0.60).
local TACTICAL_ITEMS = {
 item_black_king_bar   = { role = "cast_defensive", base = 0.68, selfOnly = true },
 item_satanic          = { role = "cast_defensive", base = 0.64, selfOnly = true },
 item_guardian_greaves = { role = "cast_defensive", base = 0.62, teamAura = true, radius = 1200 },
 item_mekansm          = { role = "cast_defensive", base = 0.60, teamAura = true, radius = 1200 },
 item_crimson_guard    = { role = "cast_defensive", base = 0.58, teamAura = true, radius = 1200 },
 item_pipe             = { role = "cast_defensive", base = 0.58, teamAura = true, radius = 1200 },
 item_lotus_orb        = { role = "cast_defensive", base = 0.60, allyTarget = true },
 item_glimmer_cape     = { role = "cast_defensive", base = 0.60, allyTarget = true },
 item_force_staff      = { role = "cast_defensive", base = 0.56, allyTarget = true },
 item_hurricane_pike   = { role = "cast_defensive", base = 0.52, allyTarget = true },
 item_ghost            = { role = "cast_defensive", base = 0.50, selfOnly = true },
 item_blade_mail       = { role = "cast_defensive", base = 0.52, selfOnly = true },
 item_sheepstick       = { role = "cast_control",   base = 0.65 },
 item_abyssal_blade    = { role = "cast_control",   base = 0.62 },
 item_bloodthorn       = { role = "cast_control",   base = 0.60 },
 item_orchid           = { role = "cast_control",   base = 0.58 },
 item_gungnir          = { role = "cast_control",   base = 0.54 },
 item_rod_of_atos      = { role = "cast_control",   base = 0.52 },
 item_heavens_halberd  = { role = "cast_control",   base = 0.52 },
 item_nullifier        = { role = "cast_control",   base = 0.54 },
 item_cyclone          = { role = "cast_control",   base = 0.50 },
 item_wind_waker       = { role = "cast_control",   base = 0.52 },
 item_shivas_guard     = { role = "cast_damage",    base = 0.56, offensiveAoE = true, radiusKeys = { "blast_radius", "radius" }, defaultRadius = 900 },
 item_ethereal_blade   = { role = "cast_damage",    base = 0.52 },
 item_mjollnir         = { role = "cast_damage",    base = 0.48 },
 item_blink            = { role = "mobility",       base = 0.50 },
 item_overwhelming_blink = { role = "mobility",     base = 0.54 },
 item_swift_blink      = { role = "mobility",       base = 0.54 },
 item_arcane_blink     = { role = "mobility",       base = 0.54 },
}

local NO_TARGET_RADIUS_KEYS = {
 "radius",
 "area_of_effect",
 "aoe_radius",
 "blast_radius",
 "blade_fury_radius",
 "slam_radius",
 "damage_radius",
 "shock_radius",
 "aura_radius",
}

local function matchAnyPattern(name, list)
 if type(name) ~= "string" or name == "" then return false end
 for _, pat in ipairs(list) do
  if string.find(name, pat, 1, true) then return true end
 end
 return false
end

local function getTacticalItemSpec(abName)
 if type(abName) ~= "string" or abName == "" then return nil end
 local spec = TACTICAL_ITEMS[abName]
 if spec then return spec end
 if string.find(abName, "^item_dagon") then
  return { role = "cast_damage", base = 0.54 }
 end
 return nil
end

local function isAlive(u)
 return u and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive())
end

local function isValidEnt(u)
 return u ~= nil and (not u.IsNull or not u:IsNull())
end

local function getHpPct(u)
 if not u then return 0 end
 if u.GetHealthPercent then return u:GetHealthPercent() end
 if u.GetHealth and u.GetMaxHealth then
  local mx = u:GetMaxHealth() or 0
  return mx > 0 and ((u:GetHealth() or 0) / mx) * 100 or 0
 end
 return u.hpPct or 100
end

local function isUnitHardCCed(u)
 if not u then return true end
 if u.IsStunned and u:IsStunned() then return true end
 if u.IsHexed and u:IsHexed() then return true end
 if u.IsChanneling and u:IsChanneling() then return true end
 if u.IsFeared and u:IsFeared() then return true end
 if u.IsNightmared and u:IsNightmared() then return true end
 if u.IsTaunted and u:IsTaunted() then return true end
 if u.IsCommandRestricted and u:IsCommandRestricted() then return true end
 return false
end

local function isUnitSilenced(u)
 return u ~= nil and u.IsSilenced ~= nil and u:IsSilenced() == true
end

local function isUnitMuted(u)
 if not u or not u.IsMuted then return false end
 local ok, res = pcall(u.IsMuted, u)
 return ok and res == true
end

local function isUnitRooted(u)
 if not u or not u.IsRooted then return false end
 local ok, res = pcall(u.IsRooted, u)
 return ok and res == true
end

local function isUnitDisarmed(u)
 if not u or not u.IsDisarmed then return false end
 local ok, res = pcall(u.IsDisarmed, u)
 return ok and res == true
end

local function hasActiveAbility(u)
 if not u or not u.GetCurrentActiveAbility then return false end
 local ok, ab = pcall(u.GetCurrentActiveAbility, u)
 if not ok or ab == nil then return false end
 if ab.IsNull then
  local okN, isN = pcall(ab.IsNull, ab)
  if okN and isN then return false end
 end
 return true
end

local function getBehaviorInt(ab)
 if not ab then return 0 end
 if ab.GetBehaviorInt then
  local ok, val = pcall(ab.GetBehaviorInt, ab)
  if ok and type(val) == "number" then return val end
 end
 if ab.GetBehavior then
  local ok, val = pcall(ab.GetBehavior, ab)
  if ok then
   if type(val) == "number" then return val end
   if type(val) == "userdata" then
    local okNum, num = pcall(tonumber, val)
    if okNum and type(num) == "number" then return num end
   end
  end
 end
 return 0
end

local function getTargetTeam(ab)
 if not ab or not ab.GetAbilityTargetTeam then return nil end
 local ok, val = pcall(ab.GetAbilityTargetTeam, ab)
 if ok and type(val) == "number" then return val end
 return nil
end

local function getAbilityManaCost(ab)
 if not ab or not ab.GetManaCost then return 0 end
 local ok, mc = pcall(ab.GetManaCost, ab, -1)
 if ok and type(mc) == "number" then return mc end
 ok, mc = pcall(ab.GetManaCost, ab)
 if ok and type(mc) == "number" then return mc end
 return 0
end

local function getAbilityCastPoint(ab)
 if not ab or not ab.GetCastPoint then return 0 end
 local ok, cp = pcall(ab.GetCastPoint, ab)
 if ok and type(cp) == "number" and cp > 0 then return cp end
 return 0
end

local function hasBit(mask, flag)
 if not bit or not bit.band or type(mask) ~= "number" or type(flag) ~= "number" or flag == 0 then
  return false
 end
 return bit.band(mask, flag) ~= 0
end

local function getAbilityNameSafe(ab)
 if not ab then return "" end
 if ab.GetAbilityName then return ab:GetAbilityName() or "" end
 if ab.GetName then return ab:GetName() or "" end
 return ""
end

local function isCastableCandidate(u, ab, isItem)
 if not ab or (ab.IsNull and ab:IsNull()) then return false, 0 end
 if ab.IsHidden and ab:IsHidden() then return false, 0 end
 if ab.IsActivated and not ab:IsActivated() then return false, 0 end
 if ab.IsPassive and ab:IsPassive() then return false, 0 end
 if not isItem and (ab.GetLevel and ab:GetLevel() or 0) < 1 then return false, 0 end
 if ab.GetCooldownTimeRemaining and ab:GetCooldownTimeRemaining() > 0 then return false, 0 end
 if ab.IsCooldownReady and not ab:IsCooldownReady() then return false, 0 end
 if u and u.GetMana then
  local manaCost = getAbilityManaCost(ab)
  if manaCost > 0 and (u:GetMana() or 0) < manaCost then return false, 0 end
 end
 if ab.IsFullyCastable and not ab:IsFullyCastable() then return false, 0 end
 local beh = getBehaviorInt(ab)
 if hasBit(beh, DOTA_ABILITY_BEHAVIOR_PASSIVE) or hasBit(beh, DOTA_ABILITY_BEHAVIOR_TOGGLE) then
  return false, beh
 end
 return true, beh
end

local function isGlobalNoTarget(abName)
 return matchAnyPattern(abName, GLOBAL_NO_TARGET_PATTERNS)
end

local function isOffensiveNoTarget(abName, itemSpec, cls)
 if itemSpec and itemSpec.offensiveAoE then return true end
 if matchAnyPattern(abName, OFFENSIVE_AOE_NO_TARGET_PATTERNS) then return true end
 if matchAnyPattern(abName, SELF_DEFENSIVE_NO_TARGET_PATTERNS) then return false end
 if cls == "cast_damage" or cls == "cast_control" then return true end
 return false
end

local function isSelfDefensiveNoTarget(abName, itemSpec, cls)
 if itemSpec and itemSpec.role == "cast_defensive" then return true end
 if itemSpec and itemSpec.offensiveAoE then return false end
 if matchAnyPattern(abName, OFFENSIVE_AOE_NO_TARGET_PATTERNS) then return false end
 if matchAnyPattern(abName, SELF_DEFENSIVE_NO_TARGET_PATTERNS) then return true end
 return cls == "cast_defensive"
end

local function isAllyDefensiveSpell(ab, abName, itemSpec)
 if itemSpec and itemSpec.selfOnly then return false end
 if itemSpec and itemSpec.allyTarget then return true end
 if matchAnyPattern(abName, ALLY_DEFENSIVE_PATTERNS) then return true end
 local tt = getTargetTeam(ab)
 if tt and hasBit(tt, DOTA_UNIT_TARGET_TEAM_FRIENDLY) then return true end
 return false
end

local function getItemCastWeight(countsByAction, abName)
 local best = 0
 for _, key in ipairs({ "cast_control", "cast_defensive", "cast_damage" }) do
  local bucket = countsByAction and countsByAction[key]
  local w = bucket and bucket[abName] or 0
  if w > best then best = w end
 end
 return best
end

local function computeProfilerBoost(observed)
 if not observed or observed <= 0 then return 0 end
 return 0.35 + math.min(0.25, observed * 0.05)
end

local function classifyAbilityAction(ab, abName, countsByAction)
 local itemSpec = getTacticalItemSpec(abName)
 if itemSpec and itemSpec.role == "mobility" then
  return "mobility"
 end
 local bestKey, bestW = nil, 0
 for _, key in ipairs({ "cast_control", "cast_defensive", "cast_damage" }) do
  local bucket = countsByAction and countsByAction[key]
  local w = bucket and bucket[abName] or 0
  if w > bestW then bestKey, bestW = key, w end
 end
 if bestKey then return bestKey end
 if itemSpec and itemSpec.role then return itemSpec.role end
 if matchAnyPattern(abName, CONTROL_PATTERNS) then return "cast_control" end
 local tt = getTargetTeam(ab)
 local strictlyEnemyOnly = tt and hasBit(tt, DOTA_UNIT_TARGET_TEAM_ENEMY) and not hasBit(tt, DOTA_UNIT_TARGET_TEAM_FRIENDLY)
 if not strictlyEnemyOnly and matchAnyPattern(abName, DEFENSIVE_PATTERNS) then return "cast_defensive" end
 if tt and hasBit(tt, DOTA_UNIT_TARGET_TEAM_FRIENDLY) and not hasBit(tt, DOTA_UNIT_TARGET_TEAM_ENEMY) then
  return "cast_defensive"
 end
 return "cast_damage"
end

local function getItemSlots()
 local neutralSlot = DOTA_ITEM_NEUTRAL_SLOT or 16 -- UNVERIFIED_L3: verify live Valve slot constant if global missing
 return { 0, 1, 2, 3, 4, 5, neutralSlot }
end

local function dist2D(a, b)
 if not a or not b then return 0 end
 local dx = (a.x or 0) - (b.x or 0)
 local dy = (a.y or 0) - (b.y or 0)
 return math.sqrt(dx * dx + dy * dy)
end

local function getPos(u)
 if not u then return { x = 0, y = 0, z = 0 } end
 if u.GetAbsOrigin then
  local p = u:GetAbsOrigin()
  return { x = p.x, y = p.y, z = p.z }
 end
 return u.pos or { x = 0, y = 0, z = 0 }
end

local function makeGroundVector(x, y, z, unitRef)
 local vec = Vector and Vector(x or 0, y or 0, z or 0) or { x = x or 0, y = y or 0, z = z or 0 }
 if GetGroundPosition and Vector then
  local okG, gPos = pcall(GetGroundPosition, vec, unitRef)
  if okG and gPos then return gPos end
 end
 return vec
end

local function faceTowardsPoint(unit, center)
 if not isValidEnt(unit) or not unit.SetForwardVector or not center then return end
 local p = getPos(unit)
 local dx = (center.x or 0) - (p.x or 0)
 local dy = (center.y or 0) - (p.y or 0)
 local len = math.sqrt(dx * dx + dy * dy)
 if len < 1 then return end
 if Vector then
  pcall(unit.SetForwardVector, unit, Vector(dx / len, dy / len, 0))
 end
end

local function computeDiagonalSpawnPos(center, idx, ringR)
 local cx = center and center.x or 0
 local cy = center and center.y or 0
 local cz = center and center.z or 0
 local slotIdx = ((idx - 1) % 4)
 local ringLayer = math.floor((idx - 1) / 4)
 local rad = (ringR or 700) + ringLayer * 180
 -- 45°, 135°, 225°, 315° diagonals so copies never spawn directly behind Player 1
 local ang = math.rad(45 + slotIdx * 90)
 local raw = { x = cx + math.cos(ang) * rad, y = cy + math.sin(ang) * rad, z = cz }
 local clamped = ArenaCfg.clampPointToCourt(center, raw, Mirror.CFG.spawnMargin)
 return makeGroundVector(clamped.x, clamped.y, clamped.z or cz, nil)
end

local function isPointWalkableSingle(pt)
 if not pt or type(pt.x) ~= "number" or type(pt.y) ~= "number" or pt.x ~= pt.x or pt.y ~= pt.y then return false end
 if not GridNav then return true end
 local v = Vector and Vector(pt.x, pt.y, pt.z or 0) or { x = pt.x, y = pt.y, z = pt.z or 0 }
 if GridNav.IsTraversable then
  local ok, trav = pcall(GridNav.IsTraversable, GridNav, v)
  if not ok or not trav then return false end
 end
 if GridNav.IsBlocked then
  local ok, blk = pcall(GridNav.IsBlocked, GridNav, v)
  if not ok or blk then return false end
 end
 return true
end

local function isPointWalkable(pt, origin)
 if not isPointWalkableSingle(pt) then return false end
 if origin and type(origin.x) == "number" and type(origin.y) == "number" and origin.x == origin.x and origin.y == origin.y then
  local mid = {
   x = (origin.x + pt.x) * 0.5,
   y = (origin.y + pt.y) * 0.5,
   z = ((origin.z or 0) + (pt.z or 0)) * 0.5,
  }
  if not isPointWalkableSingle(mid) then return false end
 end
 return true
end

local function clampRetreatDest(center, uPos, tPos, u, stepDist)
 local ux, uy, uz = uPos and uPos.x or 0, uPos and uPos.y or 0, uPos and uPos.z or 0
 local tx0, ty0 = tPos and tPos.x or 0, tPos and tPos.y or 0
 local dx = ux - tx0
 local dy = uy - ty0
 local len = math.max(1, math.sqrt(dx * dx + dy * dy))
 local nx, ny = dx / len, dy / len
 local step = stepDist or Mirror.CFG.kiteStepDist
 local function evalCandidate(rx, ry)
  local c = ArenaCfg.clampPointToCourt(center, { x = rx, y = ry, z = uz }, Mirror.CFG.kiteMargin)
  if dist2D(uPos, c) < 60 then return nil end
  local gv = makeGroundVector(c.x, c.y, c.z or uz, u)
  if not isPointWalkable(gv, uPos) then return nil end
  return gv, dist2D(c, tPos)
 end
 local straight = evalCandidate(ux + nx * step, uy + ny * step)
 if straight then return straight end

 -- Pinned against an arena wall/corner or blocked by an obstacle: try tangential/angled slides first.
 local angleGroups = { { 90, -90 }, { 45, -45, 135, -135, 180 } }
 local baseAng = math.atan2(ny, nx)
 for _, group in ipairs(angleGroups) do
  local bestVec, bestDist = nil, -1
  for _, deg in ipairs(group) do
   local ang = baseAng + math.rad(deg)
   local gv, dEnemy = evalCandidate(ux + math.cos(ang) * step, uy + math.sin(ang) * step)
   if gv and dEnemy > bestDist then
    bestVec, bestDist = gv, dEnemy
   end
  end
  if bestVec then return bestVec end
 end
 -- Last resort: step toward arena center if walkable.
 local cx = center and center.x or 0
 local cy = center and center.y or 0
 local toCx, toCy = cx - ux, cy - uy
 local cLen = math.max(1, math.sqrt(toCx * toCx + toCy * toCy))
 return evalCandidate(ux + (toCx / cLen) * step, uy + (toCy / cLen) * step)
end

local function getNoTargetEffectiveRange(ab, abName, u, uPos, victim, itemSpec)
 if isGlobalNoTarget(abName) then return math.huge end
 if ab and ab.GetSpecialValueFor then
  local keys = (itemSpec and itemSpec.radiusKeys) or NO_TARGET_RADIUS_KEYS
  for _, k in ipairs(keys) do
   local okS, val = pcall(ab.GetSpecialValueFor, ab, k)
   if okS and type(val) == "number" and val > 0 then return val end
  end
 end
 if itemSpec and itemSpec.defaultRadius and itemSpec.defaultRadius > 0 then
  return itemSpec.defaultRadius
 end
 if ab and ab.GetCastRange then
  local okR, r = pcall(ab.GetCastRange, ab, u and u.GetAbsOrigin and u:GetAbsOrigin() or makeGroundVector(uPos.x, uPos.y, uPos.z, u), victim)
  if okR and type(r) == "number" and r > 0 then return r end
 end
 return Mirror.CFG.noTargetAoEFallbackRange
end

local function passesCastFilter(ab, mode, victim, targetPos)
 if not ab then return false end
 local ufSuccess = rawget(_G, "UF_SUCCESS") or 0
 if mode == "no_target" and ab.CastFilterResult then
  local ok, res = pcall(ab.CastFilterResult, ab)
  if ok and type(res) == "number" and res ~= ufSuccess then return false end
 elseif mode == "unit_target" and ab.CastFilterResultTarget then
  local ok, res = pcall(ab.CastFilterResultTarget, ab, victim)
  if ok and type(res) == "number" and res ~= ufSuccess then return false end
 elseif mode == "point" and ab.CastFilterResultLocation then
  local ok, res = pcall(ab.CastFilterResultLocation, ab, targetPos)
  if ok and type(res) == "number" and res ~= ufSuccess then return false end
 end
 return true
end

local function pruneTeamBoard(teamBoard, now)
 if type(teamBoard) ~= "table" then return end
 for i = #teamBoard, 1, -1 do
  local req = teamBoard[i]
  if not req or (req.expiresAt or 0) <= now then
   table.remove(teamBoard, i)
  end
 end
end

local function postTeamRequest(teamBoard, fromId, kind, now, cooldownMap, cooldownSec)
 if type(teamBoard) ~= "table" or not fromId or not kind then return false end
 pruneTeamBoard(teamBoard, now)
 for _, req in ipairs(teamBoard) do
  if req.fromId == fromId and req.kind == kind and req.expiresAt > now then
   return false
  end
 end
 if cooldownMap and now < (cooldownMap[kind] or 0) then
  return false
 end
 teamBoard[#teamBoard + 1] = {
  fromId = fromId,
  kind = kind,
  expiresAt = now + Mirror.CFG.requestTTL,
 }
 if cooldownMap and cooldownSec and cooldownSec > 0 then
  cooldownMap[kind] = now + cooldownSec
 end
 return true
end

local function copyPlainValue(v, seen)
 local t = type(v)
 if t == "number" or t == "string" or t == "boolean" then return v end
 if t ~= "table" then return nil end
 if v.IsNull or v.GetAbsOrigin then return nil end -- never retain entity/modifier handles
 seen = seen or {}
 if seen[v] then return nil end
 seen[v] = true
 local out = {}
 for k, val in pairs(v) do
  local kt = type(k)
  if kt == "number" or kt == "string" then
   local copied = copyPlainValue(val, seen)
   if copied ~= nil then out[k] = copied end
  end
 end
 seen[v] = nil
 return out
end

local function captureGiftFlags(hero, playerId)
 if hero and type(hero.wcGifts) == "table" then
  return copyPlainValue(hero.wcGifts) or {}
 end
 local giftsMod = package.loaded["winter.gifts"]
 local mod = giftsMod and giftsMod.mods and playerId ~= nil and giftsMod.mods[playerId] or nil
 if mod and type(mod.on) == "table" then
  return copyPlainValue(mod.on) or {}
 end
 if hero and hero.FindModifierByName then
  local hm = hero:FindModifierByName("modifier_winter_gifts")
  if hm and type(hm.on) == "table" then
   return copyPlainValue(hm.on) or {}
  end
 end
 return {}
end

local function captureSnowflakePayload(hero, playerId)
 if playerId ~= nil then
  local okS, Snowflakes = pcall(require, "winter.snowflakes")
  if okS and type(Snowflakes) == "table" and type(Snowflakes.computeModifierPayload) == "function" then
   local okP, payload, hasAny = pcall(Snowflakes.computeModifierPayload, playerId)
   if okP and type(payload) == "table" and (hasAny or (payload.flakeCount or 0) > 0) then
    return copyPlainValue(payload)
   end
  end
 end
 if hero and hero.FindModifierByName then
  local mod = hero:FindModifierByName("modifier_wc_snowflakes")
  if mod then
   local out = {}
   local hasAny = false
   for _, f in ipairs(SNOWFLAKE_MOD_FIELDS) do
    local v = tonumber(mod[f]) or 0
    out[f] = v
    if v ~= 0 then hasAny = true end
   end
   if hasAny then return out end
  end
 end
 return nil
end

local function captureCommonGiftsSnapshot(playerId)
 if playerId == nil then return nil end
 local okC, CommonGifts = pcall(require, "winter.common_gifts")
 if not okC or type(CommonGifts) ~= "table" or type(CommonGifts.listActive) ~= "function" then
  return nil
 end
 local okL, active = pcall(CommonGifts.listActive, playerId)
 if not okL or type(active) ~= "table" or #active == 0 then
  return nil
 end
 local activeSet = {}
 for _, gid in ipairs(active) do activeSet[gid] = true end
 local st = CommonGifts.playerState and CommonGifts.playerState[playerId] or nil
 return {
  active = copyPlainValue(active) or {},
  flawlessAmpPct = (activeSet.flawless and st and tonumber(st.amp)) or 0,
  roomyBackpack = activeSet.roomy_backpack == true,
  panicAttack = activeSet.panic_attack == true,
  secondWind = activeSet.second_wind == true,
 }
end

local function shouldCopyAbility(ab)
 if not ab or (ab.IsNull and ab:IsNull()) then return false, "", 0, false end
 local name = getAbilityNameSafe(ab)
 if name == "" or EXCLUDED_COPY_ABILITIES[name] then return false, name, 0, false end
 local lvl = 0
 if ab.GetLevel then
  local okL, v = pcall(ab.GetLevel, ab)
  if okL and type(v) == "number" then lvl = v end
 end
 if lvl < 1 then return false, name, lvl, false end
 local isTalent = string.find(name, "^special_bonus_") ~= nil
 local isInnate = false
 if ab.IsInnate then
  local okI, v = pcall(ab.IsInnate, ab)
  if okI and v == true then isInnate = true end
 end
 if ab.IsHidden and ab:IsHidden() and not isTalent and not isInnate then
  return false, name, lvl, isTalent
 end
 return true, name, lvl, isTalent
end

local function releaseParticleSafe(mgr, fx)
 if not fx then return end
 if mgr and mgr.releaseParticle and mgr:releaseParticle(fx) then return end
 if ParticleManager then
  pcall(function()
   ParticleManager:DestroyParticle(fx, true)
   ParticleManager:ReleaseParticleIndex(fx)
  end)
 end
end

local function stopSoundSafe(soundName, ent)
 if not soundName then return end
 if StopSoundOn and isValidEnt(ent) then
  pcall(StopSoundOn, soundName, ent)
 end
 if StopSoundEvent and isValidEnt(ent) then
  pcall(StopSoundEvent, soundName, ent)
 end
end

local function emitSpawnSoundOnce(st, pos, caster)
 if st and st.spawnSoundPlayed then return false end
 if st then st.spawnSoundPlayed = true end
 if EmitSoundOnLocationWithCaster then
  pcall(EmitSoundOnLocationWithCaster, pos, Mirror.ASSETS.soundSpawn, caster)
  return true
 elseif caster and caster.EmitSound then
  pcall(caster.EmitSound, caster, Mirror.ASSETS.soundSpawn)
  return true
 end
 return false
end

function Mirror.applyMirrorTint(copy)
 if not isValidEnt(copy) then return end
 local r, g, b = Mirror.MIRROR_TINT[1], Mirror.MIRROR_TINT[2], Mirror.MIRROR_TINT[3]
 if copy.SetRenderColor then pcall(copy.SetRenderColor, copy, r, g, b) end
 local okW, Wardrobe = pcall(require, "winter.wardrobe")
 local usedWardrobe = false
 if okW and type(Wardrobe) == "table" and type(Wardrobe.setColor) == "function" then
  local okS = pcall(Wardrobe.setColor, copy, r, g, b)
  usedWardrobe = okS
 end
 if not usedWardrobe then
  for _, piece in pairs(copy.wcOutfit or {}) do
   if isValidEnt(piece) and piece.SetRenderColor then
    pcall(piece.SetRenderColor, piece, r, g, b)
   end
  end
 end
end

local function clearCopyPanicBuff(cs)
 if not cs or not cs.panicBuff then return false end
 local pb = cs.panicBuff
 cs.panicBuff = nil
 local u = cs.entity
 if isValidEnt(u) and pb.origMs ~= nil and u.SetBaseMoveSpeed then
  pcall(u.SetBaseMoveSpeed, u, pb.origMs)
 end
 return true
end

local function tickMirrorPanicAttack(cs, now)
 local u = cs and cs.entity
 if not isAlive(u) or type(u.wcMirrorCommonGifts) ~= "table" or not u.wcMirrorCommonGifts.panicAttack then
  return
 end
 if cs.panicBuff and now >= (cs.panicBuff.expiresAt or 0) then
  clearCopyPanicBuff(cs)
 end
 if now < (cs.panicCooldownUntil or 0) then return end
 local okC, CommonGifts = pcall(require, "winter.common_gifts")
 local cfg = (okC and type(CommonGifts) == "table" and CommonGifts.CFG) or {}
 local triggerPct = cfg.panicTriggerPct or 35
 local hpPct = getHpPct(u)
 if hpPct > triggerPct then return end
 local maxHp = u.GetMaxHealth and u:GetMaxHealth() or 0
 local healAmt = math.floor(maxHp * ((cfg.panicHealPct or 15) / 100) + 0.5)
 if healAmt > 0 then
  if u.Heal then pcall(u.Heal, u, healAmt, nil)
  elseif u.SetHealth and u.GetHealth and maxHp > 0 then
   pcall(u.SetHealth, u, math.min(maxHp, u:GetHealth() + healAmt))
  end
 end
 local origMs = nil
 if u.GetBaseMoveSpeed and u.SetBaseMoveSpeed then
  origMs = u:GetBaseMoveSpeed()
  local boosted = math.floor(origMs * (1 + (cfg.panicMsBonusPct or 35) / 100) + 0.5)
  pcall(u.SetBaseMoveSpeed, u, boosted)
 end
 cs.panicBuff = { origMs = origMs, expiresAt = now + (cfg.panicDuration or 3.0) }
 cs.panicCooldownUntil = now + (cfg.panicCooldown or 20.0)
 Trace.log("mirror", 2, "MIRROR_PANIC_ATTACK", cs.id, string.format("hp=%.0f%%", hpPct))
end

local function findWoundedAllyMirror(u, allies, maxHpPct)
 if not allies then return nil end
 local cutoff = maxHpPct or Mirror.CFG.woundedAllyHpPct
 local uPos = getPos(u)
 local best, bestHp, bestDist = nil, math.huge, math.huge
 for _, entry in ipairs(allies) do
  local ent = type(entry) == "table" and (entry.entity or entry) or entry
  if ent ~= u and isAlive(ent) then
   local hp = getHpPct(ent)
   if hp < cutoff then
    local d = dist2D(uPos, getPos(ent))
    if hp < bestHp or (math.abs(hp - bestHp) < 0.5 and d < bestDist) then
     best, bestHp, bestDist = ent, hp, d
    end
   end
  end
 end
 return best
end

local function isMirrorOwnedSummon(u, copySet)
 if not isValidEnt(u) or copySet[u] then return false end
 if u.wcMirrorSummon == true then return true end
 if u.GetTeamNumber and u:GetTeamNumber() ~= (DOTA_TEAM_BADGUYS or 3) then return false end
 if u.GetOwner then
  local okO, owner = pcall(u.GetOwner, u)
  if okO and owner and copySet[owner] then return true end
 end
 if u.GetOwnerEntity then
  local okOE, owner = pcall(u.GetOwnerEntity, u)
  if okOE and owner and copySet[owner] then return true end
 end
 return false
end

local function collectMirrorSummons(st, mgr, now, forceScan)
 if not st then return {} end
 if not forceScan and now ~= nil and st.lastSummonScanAt ~= nil and (now - st.lastSummonScanAt) < 1.0 then
  return st.summons or {}
 end
 if now ~= nil then st.lastSummonScanAt = now end
 local copySet = {}
 for _, cs in ipairs(st.copies or {}) do
  if cs.entity then copySet[cs.entity] = true end
 end
 st.summons = st.summons or {}
 local seen = {}
 local found = {}
 local function addIfOwned(u)
  if isValidEnt(u) and not seen[u] and isMirrorOwnedSummon(u, copySet) then
   seen[u] = true
   found[#found + 1] = u
  end
 end
 for _, u in ipairs(st.summons) do addIfOwned(u) end
 if mgr and mgr.arena then
  if mgr.arena.foes then
   for _, u in ipairs(mgr.arena.foes) do addIfOwned(u) end
  end
  if mgr.arena.units then
   for _, u in ipairs(mgr.arena.units) do addIfOwned(u) end
  end
 end
 if FindUnitsInRadius and DOTA_TEAM_BADGUYS then
  local center = (mgr and mgr.arena and mgr.arena.center) or (Vector and Vector(0, 0, 0)) or { x = 0, y = 0, z = 0 }
  local scanRadius = FIND_UNITS_EVERYWHERE or (math.ceil(((ArenaCfg and ArenaCfg.courtHalf and ArenaCfg.courtHalf()) or 1920) * 1.6) + 400)
  local targetTypes = (DOTA_UNIT_TARGET_HERO and DOTA_UNIT_TARGET_BASIC)
   and (DOTA_UNIT_TARGET_HERO + DOTA_UNIT_TARGET_BASIC + (DOTA_UNIT_TARGET_OTHER or 0))
   or (DOTA_UNIT_TARGET_ALL or 31)
  local targetFlags = (DOTA_UNIT_TARGET_FLAG_INVULNERABLE or 0)
   + (DOTA_UNIT_TARGET_FLAG_MAGIC_IMMUNE_ENEMIES or 0)
   + (DOTA_UNIT_TARGET_FLAG_OUT_OF_WORLD or 0)
  local okU, units = pcall(
   FindUnitsInRadius,
   DOTA_TEAM_BADGUYS,
   center,
   nil,
   scanRadius,
   DOTA_UNIT_TARGET_TEAM_FRIENDLY or 1,
   targetTypes,
   targetFlags,
   FIND_ANY_ORDER or 0,
   false
  )
  if okU and type(units) == "table" then
   for _, u in ipairs(units) do addIfOwned(u) end
  end
 end
 st.summons = found
 return found
end

function Mirror.trackSummon(ent, encStateOpt)
 local st = (encStateOpt and encStateOpt.mirrorState)
  or (Mirror._activeEncState and Mirror._activeEncState.mirrorState)
  or Mirror._activeABState
 if not st or not isValidEnt(ent) then return false end
 ent.wcMirrorSummon = true
 st.summons = st.summons or {}
 st.summons[#st.summons + 1] = ent
 return true
end

function Mirror.getAbilityReadiness(u, summary, targetDist, allyUnderFire)
 local readiness = {
  hasDamageReady = false,
  hasControlReady = false,
  hasDefensiveReady = false,
  hasAllyDefensiveReady = false,
  hasMobilityReady = false,
 }
 if not isAlive(u) or isUnitHardCCed(u) then
  return readiness
 end
 local silenced = isUnitSilenced(u)
 local muted = isUnitMuted(u)
 if silenced and muted then
  return readiness
 end
 local countsByAction = (type(summary) == "table" and summary.castCounts) or {}
 local uPos = getPos(u)
 local castBonus = (u.GetCastRangeBonus and u:GetCastRangeBonus()) or 0
 local hpPct = getHpPct(u)
 local function inspect(ab, isItem)
  local ok, beh = isCastableCandidate(u, ab, isItem)
  if not ok then return end
  local abName = getAbilityNameSafe(ab)
  local itemSpec = isItem and getTacticalItemSpec(abName) or nil
  local observed = getItemCastWeight(countsByAction, abName)
  if isItem and not itemSpec and observed == 0 then return end
  local cls = classifyAbilityAction(ab, abName, countsByAction)
  if cls == "mobility" then
   readiness.hasMobilityReady = true
   return
  end
  if targetDist ~= nil and hasBit(beh, DOTA_ABILITY_BEHAVIOR_NO_TARGET) then
   if isOffensiveNoTarget(abName, itemSpec, cls) and not isGlobalNoTarget(abName) then
    local effRange = getNoTargetEffectiveRange(ab, abName, u, uPos, nil, itemSpec)
    if targetDist > effRange + castBonus then return end
   elseif isSelfDefensiveNoTarget(abName, itemSpec, cls) and not allyUnderFire then
    if targetDist > Mirror.CFG.selfBuffEnemyProximity and hpPct >= 60 then return end
   end
  end
  if cls == "cast_control" then readiness.hasControlReady = true
  elseif cls == "cast_defensive" then
   if not (itemSpec and itemSpec.selfOnly and hpPct >= 75 and allyUnderFire) then
    readiness.hasDefensiveReady = true
   end
   if not (itemSpec and itemSpec.selfOnly) and isAllyDefensiveSpell(ab, abName, itemSpec) then
    readiness.hasAllyDefensiveReady = true
   end
  else readiness.hasDamageReady = true end
 end
 if not silenced and u.GetAbilityCount and u.GetAbilityByIndex then
  local abCount = math.min(48, tonumber(u:GetAbilityCount()) or 0)
  for i = 0, abCount - 1 do
   inspect(u:GetAbilityByIndex(i), false)
  end
 end
 if not muted and u.GetItemInSlot then
  for _, slot in ipairs(getItemSlots()) do
   inspect(u:GetItemInSlot(slot), true)
  end
 end
 return readiness
end

function Mirror.precache(ctx)
 if PrecacheResource then
  PrecacheResource("particle", Mirror.ASSETS.leadInFx, ctx)
  PrecacheResource("particle", Mirror.ASSETS.spawnFx, ctx)
  PrecacheResource("particle", Mirror.ASSETS.ringFx, ctx)
  PrecacheResource("soundfile", "soundevents/game_sounds_heroes/game_sounds_muerta.vsndevts", ctx)
 end
 return true
end

local function isItemOwnedByHero(phys, item, hero, playerId)
 if not item or (item.IsNull and item:IsNull()) then return false end
 if item.GetPurchaser then
  local okP, purchaser = pcall(item.GetPurchaser, item)
  if okP and purchaser ~= nil then
   if purchaser == hero then return true end
   if playerId ~= nil and purchaser.GetPlayerOwnerID then
    local okPid, pPid = pcall(purchaser.GetPlayerOwnerID, purchaser)
    if okPid and pPid == playerId then return true end
   end
   return false
  end
 end
 if item.GetPlayerOwnerID and playerId ~= nil then
  local okId, itPid = pcall(item.GetPlayerOwnerID, item)
  if okId and type(itPid) == "number" and itPid >= 0 then
   return itPid == playerId
  end
 end
 if phys and phys.GetOwner then
  local okO, owner = pcall(phys.GetOwner, phys)
  if okO and owner ~= nil then
   if owner == hero then return true end
   if playerId ~= nil and owner.GetPlayerOwnerID then
    local okOP, oPid = pcall(owner.GetPlayerOwnerID, owner)
    if okOP and oPid == playerId then return true end
   end
   return false
  end
 end
 if item.GetOwner then
  local okO, owner = pcall(item.GetOwner, item)
  if okO and owner ~= nil then
   if owner == hero then return true end
   return false
  end
 end
 return false
end

-- Fallback item gold costs ONLY used when Valve item:GetCost() / GetItemCost() are unavailable (e.g. L2 mocks).
local FALLBACK_ITEM_COSTS = {
 item_branches = 50,
 item_clarity = 50,
 item_ward_sentry = 50,
 item_smoke_of_deceit = 50,
 item_mango = 65,
 item_faerie_fire = 65,
 item_dust = 80,
 item_tango = 90,
 item_tpscroll = 100,
 item_quelling_blade = 100,
 item_flask = 110,
 item_gauntlets = 140,
 item_slippers = 140,
 item_mantle = 140,
 item_circlet = 155,
 item_magic_stick = 200,
 item_magic_wand = 450,
 item_ghost = 1500,
 item_mekansm = 1775,
 item_blade_mail = 2100,
 item_glimmer_cape = 2150,
 item_force_staff = 2200,
 item_blink = 2250,
 item_rod_of_atos = 2250,
 item_cyclone = 2600,
 item_orchid = 3275,
 item_heavens_halberd = 3550,
 item_pipe = 3725,
 item_crimson_guard = 3725,
 item_lotus_orb = 3850,
 item_black_king_bar = 4050,
 item_nullifier = 4375,
 item_hurricane_pike = 4450,
 item_manta = 4650,
 item_radiance = 4700,
 item_monkey_king_bar = 4700,
 item_guardian_greaves = 4950,
 item_refresher = 5000,
 item_satanic = 5050,
 item_assault = 5125,
 item_greater_crit = 5150,
 item_gungnir = 5150,
 item_shivas_guard = 5175,
 item_heart = 5200,
 item_skadi = 5300,
 item_ethereal_blade = 5375,
 item_butterfly = 5450,
 item_silver_edge = 5450,
 item_mjollnir = 5500,
 item_sheepstick = 5550,
 item_rapier = 5600,
 item_abyssal_blade = 6250,
 item_bloodthorn = 6625,
 item_overwhelming_blink = 6800,
 item_swift_blink = 6800,
 item_arcane_blink = 6800,
 item_wind_waker = 6825,
}

-- Fallback set of known neutral items used when IsNeutralDrop()/IsNeutralItem() is unavailable in mocks.
local KNOWN_NEUTRAL_ITEMS = {
 item_keen_optic = true, item_broom_handle = true, item_arcane_ring = true, item_trusty_shovel = true,
 item_pig_pole = true, item_vambrace = true, item_grove_bow = true, item_pupils_gift = true,
 item_paladin_sword = true, item_mind_breaker = true, item_trickster_cloak = true, item_spell_prism = true,
 item_timeless_relic = true, item_mirror_shield = true, item_apex = true, item_ballista = true,
 item_force_boots = true, item_seer_stone = true, item_giants_ring = true, item_pirate_hat = true,
 item_book_of_shadows = true, item_fallen_sky = true, item_stygian_desolator = true, item_desolator_2 = true,
 item_ex_machina = true, item_philosophers_stone = true, item_ninja_gear = true, item_flicker = true,
 item_minotaur_horn = true, item_quickening_charm = true, item_bullwhip = true, item_enchanted_quiver = true,
 item_dragon_scale = true, item_essence_ring = true, item_nether_shawl = true, item_ring_of_aquila = true,
 item_titan_sliver = true, item_telescopic_lens = true, item_prism_stone = true, item_ceremonial_robe = true,
 item_cloak_of_flames = true, item_stormcrafter = true, item_penta_edged_sword = true, item_ascetic_cap = true,
 item_witchbane = true, item_havoc_hammer = true, item_martyrs_plate = true, item_unwavering_condition = true,
 item_rattlecage = true, item_dandelion_amulet = true, item_whisper_of_the_dread = true, item_gossamer_cape = true,
 item_defiant_shell = true, item_doubloon = true, item_vindicators_axe = true, item_ogre_seal_totem = true,
 item_craggy_coat = true, item_seeds_of_serenity = true, item_lance_of_pursuit = true, item_occult_bracelet = true,
 item_duelist_gloves = true, item_royal_jelly = true, item_mysterious_hat = true, item_ironwood_tree = true,
 item_faded_broach = true, item_possessed_mask = true, item_spark_of_courage = true, item_safety_bubble = true,
 item_light_collector = true, item_nemesis_curse = true, item_specialists_array = true, item_avianas_feather = true,
 item_ancient_guardian = true, item_magic_lamp = true,
}

local function resolveItemCost(item, itemName)
 if item and item.GetCost then
  local okC, val = pcall(item.GetCost, item)
  if okC and type(val) == "number" and val > 0 then return val end
 end
 local globalGetCost = rawget(_G, "GetItemCost")
 if type(globalGetCost) == "function" and itemName and itemName ~= "" then
  local okG, val = pcall(globalGetCost, itemName)
  if okG and type(val) == "number" and val > 0 then return val end
 end
 local fb = itemName and FALLBACK_ITEM_COSTS[itemName]
 if fb then return fb end
 if itemName and getTacticalItemSpec(itemName) then return 4000 end
 return 0
end

local function isNeutralItemCandidate(item, itemName)
 -- [UNVERIFIED_L3] Confirm IsNeutralDrop() / IsNeutralItem() method availability in patch 7052 VScript API.
 if item and item.IsNeutralDrop then
  local okN, val = pcall(item.IsNeutralDrop, item)
  if okN and val == true then return true end
 end
 if item and item.IsNeutralItem then
  local okN, val = pcall(item.IsNeutralItem, item)
  if okN and val == true then return true end
 end
 return (itemName ~= nil and KNOWN_NEUTRAL_ITEMS[itemName] == true)
end

local function scanGroundDroppedItems(hero, playerId)
 local names, recs = {}, {}
 if not Entities or not Entities.FindAllByClassname then return names, recs end
 local okList, drops = pcall(Entities.FindAllByClassname, Entities, "dota_item_physical")
 if not okList or type(drops) ~= "table" then return names, recs end
 local order = 0
 for _, phys in ipairs(drops) do
  if isValidEnt(phys) and phys.GetContainedItem then
   local okIt, item = pcall(phys.GetContainedItem, phys)
   if okIt and item and isItemOwnedByHero(phys, item, hero, playerId) then
    local name = getAbilityNameSafe(item)
    if name ~= "" then
     order = order + 1
     names[#names + 1] = name
     recs[#recs + 1] = {
      name = name,
      cost = resolveItemCost(item, name),
      isNeutral = isNeutralItemCandidate(item, name),
      bucket = 3,
      order = order,
     }
    end
   end
  end
 end
 return names, recs
end

-- Layer 1: Pure Build Snapshot (copies values, NEVER entity handles or player ownership).
function Mirror.captureBuildSnapshot(hero, playerId)
 local unitName = hero and (hero.GetUnitName and hero:GetUnitName() or hero.unitName) or "npc_dota_hero_sven"
 local level = hero and (hero.GetLevel and hero:GetLevel() or hero.level) or 18
 local abilities, items, backpack, stashItems, groundItems = {}, {}, {}, {}, {}
 local neutralItem = nil
 local hasScepter, hasShard = false, false
 if hero and hero.GetAbilityCount and hero.GetAbilityByIndex then
  local abIndexByName = {}
  local function addSnapAbility(outName, outLvl, isTalent)
   local idx = abIndexByName[outName]
   if idx then
    if outLvl > (abilities[idx].level or 0) then
     abilities[idx].level = outLvl
    end
   else
    abilities[#abilities + 1] = { name = outName, level = outLvl, isTalent = isTalent or nil }
    abIndexByName[outName] = #abilities
   end
  end
  local rawCount = hero:GetAbilityCount()
  local abCount = (type(rawCount) == "number" and rawCount > 0) and math.min(48, rawCount) or 24
  for i = 0, abCount - 1 do
   local okA, a = pcall(hero.GetAbilityByIndex, hero, i)
   if okA and a and not (a.IsNull and a:IsNull()) then
    local rawName = getAbilityNameSafe(a)
    local mappedNative = resolveSwappedNative(rawName)
    if mappedNative then
     if not (a.IsHidden and a:IsHidden()) then
      local lvl = 0
      if a.GetLevel then
       local okL, v = pcall(a.GetLevel, a)
       if okL and type(v) == "number" then lvl = v end
      end
      if lvl >= 1 then
       addSnapAbility(mappedNative, lvl, false)
      end
     end
    else
     local keep, name, lvl, isTalent = shouldCopyAbility(a)
     if keep then
      addSnapAbility(name, lvl, isTalent)
     end
    end
   end
  end
 end
 local function sortByCostDesc(a, b)
  if a.cost ~= b.cost then return a.cost > b.cost end
  if a.bucket ~= b.bucket then return a.bucket < b.bucket end
  return a.order < b.order
 end
 if hero and hero.GetItemInSlot then
  local activeRecs, bpRecs, extraRecs, neutralExtras = {}, {}, {}, {}
  for slot = 0, 5 do
   local okIt, it = pcall(hero.GetItemInSlot, hero, slot)
   if okIt and it and (not it.IsNull or not it:IsNull()) then
    local name = getAbilityNameSafe(it)
    if name ~= "" then
     activeRecs[#activeRecs + 1] = { name = name, cost = resolveItemCost(it, name), isNeutral = isNeutralItemCandidate(it, name), bucket = 0, order = slot }
    end
   end
  end
  for slot = 6, 8 do
   local okBp, it = pcall(hero.GetItemInSlot, hero, slot)
   if okBp and it and (not it.IsNull or not it:IsNull()) then
    local name = getAbilityNameSafe(it)
    if name ~= "" then
     bpRecs[#bpRecs + 1] = { name = name, cost = resolveItemCost(it, name), isNeutral = isNeutralItemCandidate(it, name), bucket = 1, order = slot }
    end
   end
  end
  local neutralSlot = DOTA_ITEM_NEUTRAL_SLOT or 16 -- UNVERIFIED_L3: verify live Valve slot constant if global missing
  local okN, nit = pcall(hero.GetItemInSlot, hero, neutralSlot)
  if okN and nit and (not nit.IsNull or not nit:IsNull()) then
   local nName = getAbilityNameSafe(nit)
   if nName ~= "" then neutralItem = nName end
  end
  -- Dec 28 Delta §3.8 [Э] anti-exploit: read-only scan of stash (9..14) and all player-owned physical drops
  -- map-wide so stashing/dropping gear or filling active slots with cheap branches cannot cheese weak copies.
  if Mirror.CFG.antiExploitScanStashAndGround ~= false then
   local function routeExtra(rec)
    if rec.isNeutral then
     neutralExtras[#neutralExtras + 1] = rec
    else
     extraRecs[#extraRecs + 1] = rec
    end
   end
   for slot = 9, 14 do
    local okSt, sit = pcall(hero.GetItemInSlot, hero, slot)
    if okSt and sit and (not sit.IsNull or not sit:IsNull()) then
     local sName = getAbilityNameSafe(sit)
     if sName ~= "" then
      stashItems[#stashItems + 1] = sName
      routeExtra({ name = sName, cost = resolveItemCost(sit, sName), isNeutral = isNeutralItemCandidate(sit, sName), bucket = 2, order = slot })
     end
    end
   end
   local groundRecs
   groundItems, groundRecs = scanGroundDroppedItems(hero, playerId)
   for _, gRec in ipairs(groundRecs) do
    routeExtra(gRec)
   end
   if #neutralExtras > 0 and (not neutralItem or neutralItem == "") then
    table.sort(neutralExtras, sortByCostDesc)
    neutralItem = neutralExtras[1].name
   end
  end
  if #extraRecs > 0 then
   local pool = {}
   for _, r in ipairs(activeRecs) do
    if r.isNeutral then
     if not neutralItem or neutralItem == "" then neutralItem = r.name end
    else
     pool[#pool + 1] = r
    end
   end
   for _, r in ipairs(bpRecs) do
    if r.isNeutral then
     if not neutralItem or neutralItem == "" then neutralItem = r.name end
    else
     pool[#pool + 1] = r
    end
   end
   for _, r in ipairs(extraRecs) do pool[#pool + 1] = r end
   table.sort(pool, sortByCostDesc)
   for i = 1, math.min(6, #pool) do items[#items + 1] = pool[i].name end
   for i = 7, math.min(9, #pool) do backpack[#backpack + 1] = pool[i].name end
  else
   for _, r in ipairs(activeRecs) do items[#items + 1] = r.name end
   for _, r in ipairs(bpRecs) do backpack[#backpack + 1] = r.name end
  end
 elseif Mirror.CFG.antiExploitScanStashAndGround ~= false then
  local groundRecs
  groundItems, groundRecs = scanGroundDroppedItems(hero, playerId)
  local nonNeutral, neutralExtras = {}, {}
  for _, r in ipairs(groundRecs) do
   if r.isNeutral then neutralExtras[#neutralExtras + 1] = r else nonNeutral[#nonNeutral + 1] = r end
  end
  if #neutralExtras > 0 and (not neutralItem or neutralItem == "") then
   table.sort(neutralExtras, sortByCostDesc)
   neutralItem = neutralExtras[1].name
  end
  table.sort(nonNeutral, sortByCostDesc)
  for i = 1, math.min(6, #nonNeutral) do items[#items + 1] = nonNeutral[i].name end
  for i = 7, math.min(9, #nonNeutral) do backpack[#backpack + 1] = nonNeutral[i].name end
 end
 if hero then
  if hero.HasScepter and hero:HasScepter() then
   hasScepter = true
  elseif hero.HasModifier and hero:HasModifier("modifier_item_ultimate_scepter_consumed") then
   hasScepter = true
  end
  if hero.HasModifier and hero:HasModifier("modifier_item_aghanims_shard") then
   hasShard = true
  end
 end
 local giftFlags = captureGiftFlags(hero, playerId)
 local snowflakePayload = captureSnowflakePayload(hero, playerId)
 local commonGifts = captureCommonGiftsSnapshot(playerId)
 return {
  playerId = playerId,
  unitName = unitName,
  level = level,
  abilities = abilities,
  items = items,
  backpack = backpack,
  stashItems = stashItems,
  groundItems = groundItems,
  neutralItem = neutralItem,
  hasScepter = hasScepter,
  hasShard = hasShard,
  giftFlags = giftFlags,
  snowflakePayload = snowflakePayload,
  commonGifts = commonGifts,
  copiedFromOriginal = false, -- strict guarantee: no handle reference retained
 }
end

-- Spawn an independent enemy-side hero copy (DOTA_TEAM_BADGUYS, zero player control rights).
function Mirror.spawnCopyEntity(snapshot, pos, opts)
 if not CreateUnitByName then return nil end
 local spawnPos = makeGroundVector(pos and pos.x or 0, pos and pos.y or 0, pos and pos.z or 0, nil)
 local copy = CreateUnitByName(snapshot.unitName, spawnPos, true, nil, nil, DOTA_TEAM_BADGUYS)
 if not copy or copy:IsNull() then return nil end
 copy.winterFoe = true
 copy.boss = true
 copy.wcUntameable = true
 copy.wc = "mirror_copy"
 copy.wcCategory = "boss"
 copy.wcDuo = true
 copy.wcAiPaused = true
 copy.wcMirrorOf = snapshot.playerId
 if snapshot.giftFlags and next(snapshot.giftFlags) ~= nil then
  copy.wcMirrorGiftFlags = copyPlainValue(snapshot.giftFlags)
 end
 if snapshot.backpack and #snapshot.backpack > 0 then
  copy.wcMirrorBackpack = copyPlainValue(snapshot.backpack)
 end
 if snapshot.commonGifts then
  copy.wcMirrorCommonGifts = copyPlainValue(snapshot.commonGifts)
 end
 if copy.SetControllableByPlayer then
  -- Strictly ensure no Radiant player has control rights
  for pid = 0, 3 do copy:SetControllableByPlayer(pid, false) end
 end
 if copy.HeroLevelUp then
  while copy:GetLevel() < (snapshot.level or 1) do
   local before = copy:GetLevel()
   copy:HeroLevelUp(false)
   if copy:GetLevel() <= before then break end
  end
 end
 for _, ab in ipairs(snapshot.abilities or {}) do
  if ab.name and ab.name ~= "" and not EXCLUDED_COPY_ABILITIES[ab.name] then
   local a = copy.FindAbilityByName and copy:FindAbilityByName(ab.name) or nil
   if not a and copy.AddAbility and not ab.isTalent and string.find(ab.name, "^special_bonus_") == nil then
    pcall(copy.AddAbility, copy, ab.name)
    a = copy.FindAbilityByName and copy:FindAbilityByName(ab.name) or nil
   end
   if a and ab.level and ab.level > 0 and a.SetLevel then
    pcall(a.SetLevel, a, ab.level)
   end
  end
 end
 local function findItemSlot(u, item)
  if not u or not u.GetItemInSlot or not item then return nil end
  local neutralSlot = DOTA_ITEM_NEUTRAL_SLOT or 16
  for slot = 0, math.max(16, neutralSlot) do
   local okS, it = pcall(u.GetItemInSlot, u, slot)
   if okS and it == item then return slot end
  end
  return nil
 end
 local function removeItemSafe(u, item)
  if not item then return end
  if u and u.RemoveItem then pcall(u.RemoveItem, u, item)
  elseif UTIL_Remove then pcall(UTIL_Remove, item) end
 end
 for _, itemName in ipairs(snapshot.items or {}) do
  if copy.AddItemByName and itemName ~= "" then pcall(copy.AddItemByName, copy, itemName) end
 end
 local canIsolateSlots = copy.AddItemByName ~= nil and copy.SwapItems ~= nil and copy.GetItemInSlot ~= nil
 if canIsolateSlots then
  -- Place backpack items strictly into slots 6..8 so they never get promoted into empty active slots 0..5.
  for _, itemName in ipairs(snapshot.backpack or {}) do
   if itemName ~= "" then
    local targetBp = nil
    for bpSlot = 6, 8 do
     local okE, existing = pcall(copy.GetItemInSlot, copy, bpSlot)
     if okE and existing == nil then
      targetBp = bpSlot
      break
     end
    end
    if targetBp then
     local okAdd, it = pcall(copy.AddItemByName, copy, itemName)
     if okAdd and it then
      local curSlot = findItemSlot(copy, it)
      if curSlot ~= nil and curSlot ~= targetBp then
       pcall(copy.SwapItems, copy, curSlot, targetBp)
      end
      local okChk, placed = pcall(copy.GetItemInSlot, copy, targetBp)
      if not (okChk and placed == it) then
       removeItemSafe(copy, it)
      end
     end
    end
   end
  end
 end
 if snapshot.neutralItem and snapshot.neutralItem ~= "" and copy.AddItemByName then
  local neutralSlot = DOTA_ITEM_NEUTRAL_SLOT or 16 -- UNVERIFIED_L3: verify live Valve slot constant if global missing
  local okN, nit = pcall(copy.AddItemByName, copy, snapshot.neutralItem)
  if okN and nit and canIsolateSlots then
   local curSlot = findItemSlot(copy, nit)
   if curSlot ~= nil and curSlot ~= neutralSlot then
    pcall(copy.SwapItems, copy, curSlot, neutralSlot)
   end
   local okChk, placed = pcall(copy.GetItemInSlot, copy, neutralSlot)
   if not (okChk and placed == nit) and curSlot ~= nil and curSlot <= 5 then
    removeItemSafe(copy, nit)
   end
  end
 end
 if snapshot.hasScepter and copy.AddNewModifier then
  if not (copy.HasModifier and copy:HasModifier("modifier_item_ultimate_scepter_consumed")) then
   copy:AddNewModifier(copy, nil, "modifier_item_ultimate_scepter_consumed", {})
  end
 end
 if snapshot.hasShard and copy.AddNewModifier then
  if not (copy.HasModifier and copy:HasModifier("modifier_item_aghanims_shard")) then
   copy:AddNewModifier(copy, nil, "modifier_item_aghanims_shard", {})
  end
 end
 -- Apply Snowflakes + Common Gift flawless spell amp directly via modifier_wc_snowflakes
 -- (NEVER call Snowflakes.applyToHero(playerId, copy), which would overwrite Snowflakes.playerHeroes[pid]!)
 local modPayload = snapshot.snowflakePayload and copyPlainValue(snapshot.snowflakePayload) or nil
 local flawlessAmp = snapshot.commonGifts and tonumber(snapshot.commonGifts.flawlessAmpPct) or 0
 if flawlessAmp > 0 then
  modPayload = modPayload or { flakeCount = 0 }
  modPayload.spell_amp = (tonumber(modPayload.spell_amp) or 0) + flawlessAmp
 end
 if modPayload and copy.AddNewModifier then
  if LinkLuaModifier then
   pcall(LinkLuaModifier, "modifier_wc_snowflakes", "winter/modifier_wc_snowflakes", LUA_MODIFIER_MOTION_NONE or 0)
  end
  local okM, mod = pcall(copy.AddNewModifier, copy, copy, nil, "modifier_wc_snowflakes", modPayload)
  if okM and mod and not mod._appliedInOnCreated and mod.ApplyPayload then
   pcall(mod.ApplyPayload, mod, modPayload)
  end
 end
 -- R8 author ruling: 120% HP & 115% base attack damage + 5 pp per remaining team heart, fixed at creation.
 local totalHearts = (opts and opts.teamHearts) or (snapshot and snapshot.teamHearts)
 if totalHearts == nil then
  totalHearts = 0
  local st = GameRules and GameRules.WinterState
  if st and type(st.lives) == "table" then
   for _, v in pairs(st.lives) do
    local n = tonumber(v) or 0
    if n > 0 then totalHearts = totalHearts + math.floor(n) end
   end
  end
 end
 local hpPct, atkPct = Mirror.computeCopyMultipliers(totalHearts)
 copy.wcCopyHpPct = hpPct
 copy.wcCopyAttackPct = atkPct
 copy.wcCopyTeamHearts = math.max(0, math.floor(tonumber(totalHearts) or 0))
 if copy.GetMaxHealth and copy.SetMaxHealth then
  local curMax = tonumber(copy:GetMaxHealth()) or 0
  if curMax > 0 then
   local scaledHp = math.max(1, math.floor(curMax * (hpPct / 100) + 0.5))
   if copy.SetBaseMaxHealth then pcall(copy.SetBaseMaxHealth, copy, scaledHp) end
   pcall(copy.SetMaxHealth, copy, scaledHp)
  end
 end
 if copy.GetBaseDamageMin and copy.SetBaseDamageMin and copy.GetBaseDamageMax and copy.SetBaseDamageMax then
  local bMin = tonumber(copy:GetBaseDamageMin()) or 0
  local bMax = tonumber(copy:GetBaseDamageMax()) or 0
  if bMin > 0 then pcall(copy.SetBaseDamageMin, copy, math.max(1, math.floor(bMin * (atkPct / 100) + 0.5))) end
  if bMax > 0 then pcall(copy.SetBaseDamageMax, copy, math.max(1, math.floor(bMax * (atkPct / 100) + 0.5))) end
 end
 if copy.SetHealth and copy.GetMaxHealth then copy:SetHealth(copy:GetMaxHealth()) end
 if copy.SetMana and copy.GetMaxMana then copy:SetMana(copy:GetMaxMana()) end
 return copy
end

-- Layer 2 + Layer 3: Pure-Lua Utility AI Action Scorer (deterministic & unit-testable!).
function Mirror.scoreActions(copyState, worldCtx, profiler, teamBoard)
 profiler = profiler or Profiler.shared
 local pid = copyState.profilePlayerId
 local hpPct = copyState.hpPct or 100
 local coarseCtx = hpPct < 35 and "low_hp" or (worldCtx.clustered and "clustered" or "duel")
 local dist = profiler:getActionDistribution(pid, coarseCtx, "std")
 local summary = profiler:getSummary(pid) or { preferredRange = 420, retreatHpPct = 30, reactionDelay = 0.2, targetBias = "nearest" }
 local prefRange = derivePreferredRange(copyState, summary)

 local targetDist = worldCtx.targetDist or 450
 local allyUnderFire = worldCtx.allyUnderFire == true
 local hasDamageReady = worldCtx.hasDamageReady ~= false
 local hasControlReady = worldCtx.hasControlReady ~= false
 local hasDefensiveReady = worldCtx.hasDefensiveReady == true
 local hasAllyDefReady = worldCtx.hasAllyDefensiveReady == true
 local canPeel = hasControlReady or hasAllyDefReady
 if worldCtx.hasControlReady == nil and worldCtx.hasAllyDefensiveReady == nil then
  canPeel = hasDefensiveReady
 end

 local boardBoost = {}
 local now = worldCtx.time or 0
 pruneTeamBoard(teamBoard, now)
 local seenReq = {}
 for _, req in ipairs(teamBoard or {}) do
  if req.expiresAt > now and req.fromId ~= copyState.id and req.kind then
   local byKind = seenReq[req.kind]
   if not byKind then
    byKind = {}
    seenReq[req.kind] = byKind
   end
   local senderKey = req.fromId ~= nil and req.fromId or "__anon"
   if not byKind[senderKey] then
    byKind[senderKey] = true
    if req.kind == "peel_request" then boardBoost.peel_ally = (boardBoost.peel_ally or 0) + 1.0 end
    if req.kind == "focus_target" then boardBoost.cast_damage = (boardBoost.cast_damage or 0) + 0.8 end
    if req.kind == "combo_setup" then boardBoost.cast_control = (boardBoost.cast_control or 0) + 0.9 end
   end
  end
 end

 local legal = {
  engage_melee = true,
  kite_range = true,
  cast_damage = hasDamageReady,
  cast_control = hasControlReady,
  cast_defensive = hasDefensiveReady,
  peel_ally = allyUnderFire and canPeel,
  retreat_low_hp = hpPct <= (summary.retreatHpPct + 20),
  hold_attack = true,
 }

 local bestAction, bestScore = "hold_attack", -1e9
 local scores = {}
 for _, a in ipairs(Profiler.ACTIONS) do
  if legal[a] then
   local baseline = 0.35
   if a == "engage_melee" then
    baseline = targetDist > prefRange and 0.55 or 0.42
   elseif a == "kite_range" then
    baseline = targetDist < (prefRange - 90) and 0.60 or 0.28
   elseif a == "cast_damage" then
    baseline = 0.52
   elseif a == "cast_control" then
    baseline = 0.48
   elseif a == "cast_defensive" then
    baseline = (hpPct < 55 or allyUnderFire) and 0.62 or 0.22
   elseif a == "peel_ally" then
    baseline = allyUnderFire and 0.58 or 0.15
   elseif a == "retreat_low_hp" then
    baseline = hpPct <= summary.retreatHpPct and 0.72 or 0.15
   end

   local prior = Profiler.DEFAULT_PRIOR[a] or 0.125
   local styleDev = ((dist[a] or prior) - prior) * Mirror.CFG.styleWeight
   local continuity = (copyState.lastAction == a) and Mirror.CFG.continuityBonus or 0
   local teamSignal = (boardBoost[a] or 0) * Mirror.CFG.teamSignalWeight
   local risk = 0
   if a == "engage_melee" and hpPct < summary.retreatHpPct then risk = Mirror.CFG.riskWeight end
   if a == "kite_range" and targetDist > prefRange + 250 then risk = 0.35 end

   local score = baseline + styleDev + continuity + teamSignal - risk
   scores[a] = score
   if score > bestScore then
    bestScore = score
    bestAction = a
   end
  end
 end

 return bestAction, bestScore, scores, summary
end

local function selectTargetForBias(copyPos, heroes, bias)
 local best, bestMetric = nil, -1e9
 for _, h in ipairs(heroes or {}) do
  if h.alive and (h.entity == nil or isAlive(h.entity)) then
   local d = dist2D(copyPos, h.pos)
   local metric = -d
   if bias == "lowest_hp" then metric = (100 - (h.hpPct or 100)) * 20 - d * 0.25
   elseif bias == "backline" then metric = d * 0.4 + (100 - (h.hpPct or 100)) * 8
   elseif bias == "peel_ally" then metric = -d * 0.9 + (h.recentDamage or 0) * 0.2 end
   if metric > bestMetric then bestMetric = metric best = h end
  end
 end
 return best
end

local function tryCastBlink(u, destPos, tEnt)
 if not u.GetItemInSlot or not u.CastAbilityOnPosition or isUnitMuted(u) or isUnitRooted(u) then return false, 0 end
 for _, slot in ipairs(getItemSlots()) do
  local it = u:GetItemInSlot(slot)
  if it and not (it.IsNull and it:IsNull()) then
   local name = getAbilityNameSafe(it)
   local spec = getTacticalItemSpec(name)
   if spec and spec.role == "mobility" then
    local ok = isCastableCandidate(u, it, true)
    if ok and passesCastFilter(it, "point", tEnt, destPos) then
     local castOk = pcall(u.CastAbilityOnPosition, u, destPos, it, -1)
     if castOk then return true, getAbilityCastPoint(it) end
    end
   end
  end
 end
 return false, 0
end

local function executeAction(copyStateOrEntity, action, targetHeroOrEntity, summaryOrTime, opts)
 opts = type(opts) == "table" and opts or {}
 local isEntityArg = type(copyStateOrEntity) == "userdata"
  or (type(copyStateOrEntity) == "table" and copyStateOrEntity.entity == nil and copyStateOrEntity.IsAlive ~= nil)
 local cState = not isEntityArg and copyStateOrEntity or nil
 local u = isEntityArg and copyStateOrEntity or (copyStateOrEntity and copyStateOrEntity.entity)
 local isTargetEntity = type(targetHeroOrEntity) == "userdata"
  or (type(targetHeroOrEntity) == "table" and targetHeroOrEntity.entity == nil and targetHeroOrEntity.IsAlive ~= nil)
 local tEnt = isTargetEntity and targetHeroOrEntity or (targetHeroOrEntity and targetHeroOrEntity.entity)
 local summary = type(summaryOrTime) == "table" and summaryOrTime or {}
 local now = opts.now or (type(summaryOrTime) == "number" and summaryOrTime)
  or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0

 if not isAlive(u) or isUnitHardCCed(u) or not tEnt or not isAlive(tEnt) then return false end
 -- NEVER cancel an active cast windup!
 if hasActiveAbility(u) then return false end

 if action == "cast_offense" then action = "cast_damage" end
 local isEmergency = opts.allowEmergencyBreak == true
  or action == "retreat_low_hp"
  or (action == "peel_ally" and opts.allyUnderFire == true)
 if not opts.forced then
  if cState and not isEmergency and now < (cState.commitUntil or 0) then return false end
 end

 local uPos = getPos(u)
 local tPos = getPos(tEnt)
 local enemyDist = dist2D(uPos, tPos)
 local hpPct = getHpPct(u)
 local center = opts.center or (cState and cState.arenaCenter) or { x = 0, y = 0, z = uPos.z or 0 }

 local function setCommit(sec)
  if cState and sec and sec > 0 then
   cState.commitUntil = math.max(cState.commitUntil or 0, now + sec)
  end
 end

 if action == "retreat_low_hp" or action == "kite_range" then
  if isUnitRooted(u) then return false end
  local dest = clampRetreatDest(center, uPos, tPos, u, Mirror.CFG.kiteStepDist)
  if action == "retreat_low_hp" and hpPct <= (summary.retreatHpPct or 30) then
   local blinkDest = clampRetreatDest(center, uPos, tPos, u, 800)
   if blinkDest then
    local blinked, cp = tryCastBlink(u, blinkDest, tEnt)
    if blinked then
     setCommit(math.max(Mirror.CFG.moveCommitSec, cp + 0.15))
     return true
    end
   end
  end
  if dest and u.MoveToPosition then
   u:MoveToPosition(dest)
   setCommit(Mirror.CFG.moveCommitSec)
   return true
  end
  return false
 elseif action == "cast_damage" or action == "cast_control" or action == "cast_defensive" or action == "peel_ally" then
  local casted = false
  local castCommit = Mirror.CFG.castCommitSec
  local silenced = isUnitSilenced(u)
  local muted = isUnitMuted(u)
  if not (silenced and muted) then
   local wantClass = (action == "peel_ally") and "cast_control" or action
   local countsByAction = summary.castCounts or {}
   local counts = countsByAction[wantClass] or {}
   local woundedAlly = (action == "cast_defensive" or action == "peel_ally")
    and findWoundedAllyMirror(u, opts.allies, Mirror.CFG.woundedAllyHpPct) or nil
   local options = {}

   local function consider(ab, isItem)
    local ok, beh = isCastableCandidate(u, ab, isItem)
    if not ok then return end
    local abName = getAbilityNameSafe(ab)
    local itemSpec = isItem and getTacticalItemSpec(abName) or nil
    if itemSpec and itemSpec.role == "mobility" then return end
    local observed = counts[abName] or getItemCastWeight(countsByAction, abName)
    -- Unlock tactical items without profiler lockout; keep unknown utility items gated by profiler counts.
    if isItem and not itemSpec and observed == 0 then return end

    local cls = classifyAbilityAction(ab, abName, countsByAction)
    local isAllyDef = isAllyDefensiveSpell(ab, abName, itemSpec)
    local isSelfOnly = itemSpec and itemSpec.selfOnly == true

    -- Prevent wasting defensive buffs (self-only or ally-targetable) during offensive actions
    if action == "cast_damage" or action == "cast_control" then
     local tt = getTargetTeam(ab)
     local enemyAllowed = tt and hasBit(tt, DOTA_UNIT_TARGET_TEAM_ENEMY)
     if cls == "cast_defensive" or (isAllyDef and not enemyAllowed) then
      if not (itemSpec and itemSpec.offensiveAoE) then return end
     end
    end
    -- During peel_ally, only consider control abilities/items or ally-targetable defensives when an injured ally exists
    if action == "peel_ally" and cls == "cast_defensive" and (isSelfOnly or not isAllyDef or not woundedAlly) then
     return
    end
    -- During cast_defensive, only consider actual defensive abilities/items (never fall through to offensive spells)
    if action == "cast_defensive" and cls ~= "cast_defensive" then
     return
    end
    -- Avoid wasting self-only BKB/Satanic when self is healthy and we're saving a wounded ally
    if action == "cast_defensive" and isSelfOnly and hpPct >= 75 and woundedAlly then
     return
    end

    local classMatch = 0
    if cls == wantClass then classMatch = 1.0
    elseif action == "peel_ally" and cls == "cast_defensive" and isAllyDef and woundedAlly then classMatch = 1.15
    elseif action == "cast_defensive" and cls == "cast_defensive" then classMatch = 1.0
    end
    local baseScore = (itemSpec and itemSpec.base) or 0.45
    local allyBonus = (woundedAlly and isAllyDef and (action == "peel_ally" or hpPct >= 55)) and 0.25 or 0
    local profilerBoost = computeProfilerBoost(counts[abName] or 0)
    local score = classMatch + baseScore + allyBonus + profilerBoost

    options[#options + 1] = {
     ability = ab,
     name = abName,
     behavior = beh,
     cls = cls,
     itemSpec = itemSpec,
     isAllyDef = isAllyDef,
     isSelfOnly = isSelfOnly,
     score = score,
     index = #options,
    }
   end

   if not silenced and u.GetAbilityCount and u.GetAbilityByIndex then
    local abCount = math.min(48, tonumber(u:GetAbilityCount()) or 0)
    for i = 0, abCount - 1 do consider(u:GetAbilityByIndex(i), false) end
   end
   if not muted and u.GetItemInSlot then
    for _, slot in ipairs(getItemSlots()) do consider(u:GetItemInSlot(slot), true) end
   end

   table.sort(options, function(a, b)
    if a.score == b.score then return a.index < b.index end
    return a.score > b.score
   end)

   local castBonus = (u.GetCastRangeBonus and u:GetCastRangeBonus()) or 0
   for _, opt in ipairs(options) do
    local ab, beh, abName, itemSpec = opt.ability, opt.behavior, opt.name, opt.itemSpec
    local victim = tEnt
    if (action == "cast_defensive" or action == "peel_ally") and opt.cls == "cast_defensive" then
     if opt.isSelfOnly then
      victim = u
     elseif woundedAlly and opt.isAllyDef and (action == "peel_ally" or hpPct >= Mirror.CFG.woundedAllyHpPct or getHpPct(woundedAlly) < hpPct) then
      victim = woundedAlly
     else
      victim = u
     end
    end
    local vPos = getPos(victim)
    local vDist = dist2D(uPos, vPos)
    local range = 0
    if ab.GetCastRange then
     local okR, r = pcall(ab.GetCastRange, ab, u.GetAbsOrigin and u:GetAbsOrigin() or makeGroundVector(uPos.x, uPos.y, uPos.z, u), victim)
     if okR and type(r) == "number" then range = r end
    end
    local inRange = range <= 0 or vDist <= range + castBonus

    if hasBit(beh, DOTA_ABILITY_BEHAVIOR_NO_TARGET) and u.CastAbilityNoTarget then
     local noTargetAllowed = false
     if isGlobalNoTarget(abName) then
      noTargetAllowed = true
     elseif isOffensiveNoTarget(abName, itemSpec, opt.cls) then
      local effRange = getNoTargetEffectiveRange(ab, abName, u, uPos, tEnt, itemSpec)
      noTargetAllowed = enemyDist <= effRange + castBonus
     elseif isSelfDefensiveNoTarget(abName, itemSpec, opt.cls) then
      if itemSpec and itemSpec.teamAura and woundedAlly then
       noTargetAllowed = dist2D(uPos, getPos(woundedAlly)) <= (itemSpec.radius or 1200) or hpPct < 60
      else
       noTargetAllowed = (victim == u and (enemyDist <= Mirror.CFG.selfBuffEnemyProximity or hpPct < 60))
      end
     else
      local effRange = getNoTargetEffectiveRange(ab, abName, u, uPos, tEnt, itemSpec)
      noTargetAllowed = enemyDist <= effRange + castBonus
     end
     if noTargetAllowed and passesCastFilter(ab, "no_target", victim, nil) then
      local okCast = pcall(u.CastAbilityNoTarget, u, ab, -1)
      if okCast then
       casted = true
       castCommit = math.max(Mirror.CFG.castCommitSec, math.min(1.2, getAbilityCastPoint(ab) + 0.15))
      end
     end
    elseif inRange and hasBit(beh, DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) and u.CastAbilityOnTarget then
     local isFriendlyVictim = (victim == u) or (victim == woundedAlly)
     local wantTeam = isFriendlyVictim and DOTA_UNIT_TARGET_TEAM_FRIENDLY or DOTA_UNIT_TARGET_TEAM_ENEMY
     local targetTeam = getTargetTeam(ab)
     if (targetTeam == nil or hasBit(targetTeam, wantTeam))
      and passesCastFilter(ab, "unit_target", victim, nil) then
      local okCast = pcall(u.CastAbilityOnTarget, u, victim, ab, -1)
      if okCast then
       casted = true
       castCommit = math.max(Mirror.CFG.castCommitSec, math.min(1.2, getAbilityCastPoint(ab) + 0.15))
      end
     end
    elseif inRange and hasBit(beh, DOTA_ABILITY_BEHAVIOR_POINT) and u.CastAbilityOnPosition then
     local isFriendlyVictim = (victim == u) or (victim == woundedAlly)
     local wantTeam = isFriendlyVictim and DOTA_UNIT_TARGET_TEAM_FRIENDLY or DOTA_UNIT_TARGET_TEAM_ENEMY
     local targetTeam = getTargetTeam(ab)
     if targetTeam == nil or targetTeam == 0 or hasBit(targetTeam, wantTeam) then
      local targetPos = victim.GetAbsOrigin and victim:GetAbsOrigin() or makeGroundVector(vPos.x, vPos.y, vPos.z, victim)
      if passesCastFilter(ab, "point", victim, targetPos) then
       local okCast = pcall(u.CastAbilityOnPosition, u, targetPos, ab, -1)
       if okCast then
        casted = true
        castCommit = math.max(Mirror.CFG.castCommitSec, math.min(1.2, getAbilityCastPoint(ab) + 0.15))
       end
      end
     end
    end
    if casted then break end
   end
  end
  if casted then
   setCommit(castCommit)
   return true
  end
  if not isUnitDisarmed(u) and u.MoveToTargetToAttack then
   u:MoveToTargetToAttack(tEnt)
   setCommit(Mirror.CFG.attackCommitSec)
   return true
  end
  return false
 else
  local atkRange = getEffectiveAttackRange(u)
  local isRanged = atkRange ~= nil and atkRange > 300
  if action == "engage_melee" and not isRanged and enemyDist > 500 and hpPct > (summary.retreatHpPct or 30) then
   local clampedBlink = ArenaCfg.clampPointToCourt(center, tPos, Mirror.CFG.kiteMargin)
   local blinkDest = makeGroundVector(clampedBlink.x, clampedBlink.y, clampedBlink.z or tPos.z or 0, u)
   if isPointWalkable(blinkDest, nil) then
    local blinked, cp = tryCastBlink(u, blinkDest, tEnt)
    if blinked then
     setCommit(math.max(Mirror.CFG.moveCommitSec, cp + 0.15))
     return true
    end
   end
  end
  if isUnitDisarmed(u) then return false end
  if u.MoveToTargetToAttack then
   u:MoveToTargetToAttack(tEnt)
   setCommit(Mirror.CFG.attackCommitSec)
   return true
  end
  return false
 end
end

Mirror.executeAction = executeAction

-- Unified dispatcher shared by Utility AI loop, BossPhase forced commands, and Mirror.forceAction.
function Mirror.dispatchAction(cState, actionName, targetH, opts)
 opts = type(opts) == "table" and opts or {}
 if not cState or not isAlive(cState.entity) then return false, "dead_or_invalid" end
 local now = opts.now or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
 local summary = opts.summary or Profiler.shared:getSummary(cState.profilePlayerId)
  or { targetBias = "nearest", reactionDelay = 0.20, retreatHpPct = 30 }
 if opts.boardKind and opts.teamBoard then
  postTeamRequest(opts.teamBoard, cState.id, opts.boardKind, now, cState.requestCooldowns, Mirror.CFG.peelRequestCooldown)
 end
 local ok = executeAction(cState, actionName, targetH, summary, {
  now = now,
  center = opts.center or cState.arenaCenter,
  allies = opts.allies,
  forced = opts.forced,
  allowEmergencyBreak = opts.allowEmergencyBreak,
  allyUnderFire = opts.allyUnderFire,
 })
 if ok then
  cState.lastAction = actionName == "cast_offense" and "cast_damage" or actionName
  if opts.score ~= nil then cState.lastScore = opts.score end
  cState.activeCommand = {
   action = cState.lastAction,
   source = opts.patternId and ("boss_pattern:" .. tostring(opts.patternId)) or (opts.forced and "forced" or "utility"),
   startedAt = now,
  }
  if opts.duration and opts.duration > 0 then
   cState.commitUntil = math.max(cState.commitUntil or 0, now + opts.duration)
   cState.nextDecisionAt = math.max(cState.nextDecisionAt or 0, now + opts.duration)
  else
   cState.nextDecisionAt = now + math.max(Mirror.CFG.decisionInterval, summary.reactionDelay or 0.2)
  end
 end
 return ok, cState.lastAction
end

local function buildBossPatterns(mgr, encState, cState)
 local function runPattern(patId, actionName, boardKind, duration, boss, hint, world)
  local now = (world and world.time) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
  local st = encState.mirrorState
  local summary = Profiler.shared:getSummary(cState.profilePlayerId) or { targetBias = "nearest", reactionDelay = 0.20, retreatHpPct = 30 }
  local targetH = nil
  if hint and hint.target and isAlive(hint.target) then
   targetH = { entity = hint.target, pos = getPos(hint.target), alive = true }
  else
   targetH = selectTargetForBias(getPos(cState.entity), world and world.heroes, summary.targetBias)
  end
  if targetH then
   Mirror.dispatchAction(cState, actionName, targetH, {
    now = now,
    summary = summary,
    center = cState.arenaCenter or (mgr.arena and mgr.arena.center),
    allies = st and st.copies or nil,
    teamBoard = st and st.teamBoard or nil,
    boardKind = boardKind,
    patternId = patId,
    duration = duration,
    forced = true,
    allyUnderFire = actionName == "peel_ally",
   })
  end
  -- Finish BossPhase synchronous slot immediately so repeated test-tool cast_pattern calls never wedge,
  -- while cState.commitUntil / nextDecisionAt keep Utility AI from cancelling this command during `duration`.
  if mgr and mgr.bosses and mgr.bosses.finishAttack then
   mgr.bosses:finishAttack(boss.id, patId)
  end
 end
 local function onInterrupt(boss, reason)
  cState.commitUntil = 0
  cState.activeCommand = nil
  if reason ~= "boss_died" and isValidEnt(cState.entity) and cState.entity.Stop then
   pcall(cState.entity.Stop, cState.entity)
  end
 end
 local function canRun(boss)
  return isAlive(boss and boss.entity) and not isUnitHardCCed(boss.entity)
 end
 return {
  {
   id = "cast_offense",
   cooldown = 3.0,
   duration = 0.25,
   priority = 1.4,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("cast_offense", "cast_damage", nil, 0.25, boss, hint, world) end,
   onInterrupt = onInterrupt,
  },
  {
   id = "cast_control",
   cooldown = 5.0,
   duration = 0.25,
   priority = 1.5,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("cast_control", "cast_control", nil, 0.25, boss, hint, world) end,
   onInterrupt = onInterrupt,
  },
  {
   id = "peel_ally",
   cooldown = 4.0,
   duration = 0.25,
   priority = 1.2,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("peel_ally", "peel_ally", "peel_request", 0.25, boss, hint, world) end,
   onInterrupt = onInterrupt,
  },
  {
   id = "focus_target",
   cooldown = 4.0,
   duration = 0.25,
   priority = 1.3,
   canExecute = canRun,
   execute = function(boss, hint, world) runPattern("focus_target", "engage_melee", "focus_target", 0.25, boss, hint, world) end,
   onInterrupt = onInterrupt,
  },
 }
end

local function materializeCopy(mgr, encState, st, snap, pid, posVec, center, now)
 local copy = Mirror.spawnCopyEntity(snap, posVec)
 if not copy then return nil end
 copy.wcDuo = true
 copy.wcAiPaused = true
 Mirror.applyMirrorTint(copy)
 faceTowardsPoint(copy, center)
 local ringFx = nil
 if ParticleManager then
  local sfx = ParticleManager:CreateParticle(Mirror.ASSETS.spawnFx, PATTACH_WORLDORIGIN, nil)
  ParticleManager:SetParticleControl(sfx, 0, posVec)
  ParticleManager:ReleaseParticleIndex(sfx)
  ringFx = ParticleManager:CreateParticle(Mirror.ASSETS.ringFx, PATTACH_ABSORIGIN_FOLLOW, copy)
  ParticleManager:SetParticleControl(ringFx, 1, Vector(95, 1, 1))
  if mgr and mgr.trackParticle then mgr:trackParticle(ringFx) end
 end
 emitSpawnSoundOnce(st, posVec, copy)
 if mgr and mgr.trackEntity then mgr:trackEntity(copy, "mirror_copy_" .. tostring(pid)) end
 if mgr and mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = copy end
 local cState = {
  id = "mirror_" .. tostring(pid),
  profilePlayerId = pid,
  entity = copy,
  snapshot = snap,
  ringFx = ringFx,
  arenaCenter = { x = center.x or 0, y = center.y or 0, z = center.z or 0 },
  lastAction = nil,
  lastScore = nil,
  activeCommand = nil,
  commitUntil = 0,
  requestCooldowns = {},
  nextDecisionAt = now + 0.5,
 }
 st.copies[#st.copies + 1] = cState
 if mgr and mgr.bosses and mgr.bosses.registerBoss then
  mgr.bosses:registerBoss({
   id = cState.id,
   kind = "mirror_copy",
   entity = copy,
   meta = { localSchedule = true },
   phases = { { id = "mirror_fight", minHpPct = 0 } },
   patterns = buildBossPatterns(mgr, encState, cState),
  })
 end
 return cState
end

local function flushPendingSpawns(mgr, encState, st, now)
 if not st or st.aborted or not st.pendingSpawns or #st.pendingSpawns == 0 then return 0 end
 local spawned = 0
 for i = #st.pendingSpawns, 1, -1 do
  local p = st.pendingSpawns[i]
  if now >= p.spawnAt then
   table.remove(st.pendingSpawns, i)
   if p.leadInFx then
    releaseParticleSafe(mgr, p.leadInFx)
    p.leadInFx = nil
   end
   local cs = materializeCopy(mgr, encState, st, p.snapshot, p.playerId, p.posVec, p.center, now)
   if cs then spawned = spawned + 1 end
  end
 end
 return spawned
end

function Mirror.clearABPair()
 local st = Mirror._activeABState
 if not st then return 0 end
 st.aborted = true
 local removed = 0
 for _, cs in ipairs(st.copies or {}) do
  clearCopyPanicBuff(cs)
  cs.activeCommand = nil
  cs.commitUntil = 0
  cs.requestCooldowns = {}
  if cs.ringFx then
   releaseParticleSafe(nil, cs.ringFx)
   cs.ringFx = nil
  end
  stopSoundSafe(Mirror.ASSETS.soundSpawn, cs.entity)
  if isValidEnt(cs.entity) then
   if cs.entity.Stop then pcall(cs.entity.Stop, cs.entity) end
   local okW, Wardrobe = pcall(require, "winter.wardrobe")
   if okW and type(Wardrobe) == "table" and Wardrobe.clear then
    pcall(Wardrobe.clear, cs.entity)
   end
   if UTIL_Remove then pcall(UTIL_Remove, cs.entity) end
   removed = removed + 1
  end
 end
 for _, sum in ipairs(collectMirrorSummons(st, nil, nil, true)) do
  if isValidEnt(sum) then
   if sum.Stop then pcall(sum.Stop, sum) end
   if UTIL_Remove then pcall(UTIL_Remove, sum) end
  end
 end
 st.teamBoard = {}
 Mirror._activeABState = nil
 return removed
end

-- KB §10.13 Test Tool helper: spawn 2 copies of the SAME hero with contrasting synthetic profiles.
function Mirror.spawnABPair(heroName, profileA, profileB, center, now)
 heroName = (type(heroName) == "string" and heroName ~= "") and heroName or "npc_dota_hero_sven"
 local profAId = type(profileA) == "string" and profileA or "aggressive_brawler"
 local profBId = type(profileB) == "string" and profileB or "cautious_kiter"
 if not Profiler.SYNTHETIC_PROFILES[profAId] or not Profiler.SYNTHETIC_PROFILES[profBId] then
  return nil, "unknown_synthetic_profile"
 end
 if not CreateUnitByName then
  return nil, "no_create_unit"
 end
 Mirror.clearABPair()
 local c = center or { x = 0, y = 0, z = 0 }
 local tNow = tonumber(now) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
 local pidA, pidB = "mirror_ab_A", "mirror_ab_B"
 Profiler.shared:loadSyntheticProfile(pidA, profAId, heroName)
 Profiler.shared:loadSyntheticProfile(pidB, profBId, heroName)
 local st = { copies = {}, teamBoard = {}, pendingSpawns = {}, summons = {}, spawnSoundPlayed = false, mode = "ab_pair" }
 local specs = {
  { id = "mirror_ab_A", pid = pidA, prof = profAId, offset = -320 },
  { id = "mirror_ab_B", pid = pidB, prof = profBId, offset = 320 },
 }
 for _, sp in ipairs(specs) do
  local raw = { x = (c.x or 0) + sp.offset, y = (c.y or 0) + 450, z = c.z or 0 }
  local clamped = ArenaCfg.clampPointToCourt(c, raw, Mirror.CFG.spawnMargin)
  local posVec = makeGroundVector(clamped.x, clamped.y, clamped.z or c.z or 0, nil)
  local snap = {
   playerId = sp.pid,
   unitName = heroName,
   level = 18,
   abilities = {},
   items = {},
   backpack = {},
   neutralItem = nil,
   hasScepter = false,
   hasShard = false,
   giftFlags = {},
   copiedFromOriginal = false,
  }
  local copy = Mirror.spawnCopyEntity(snap, posVec)
  if copy then
   copy.wcDuo = true
   copy.wcAiPaused = true
   copy.wcMirrorAB = true
   copy.wcMirrorProfile = sp.prof
   Mirror.applyMirrorTint(copy)
   faceTowardsPoint(copy, c)
   local ringFx = nil
   if ParticleManager then
    local sfx = ParticleManager:CreateParticle(Mirror.ASSETS.spawnFx, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(sfx, 0, posVec)
    ParticleManager:ReleaseParticleIndex(sfx)
    ringFx = ParticleManager:CreateParticle(Mirror.ASSETS.ringFx, PATTACH_ABSORIGIN_FOLLOW, copy)
    ParticleManager:SetParticleControl(ringFx, 1, Vector(95, 1, 1))
   end
   emitSpawnSoundOnce(st, posVec, copy)
   st.copies[#st.copies + 1] = {
    id = sp.id,
    profilePlayerId = sp.pid,
    syntheticProfile = sp.prof,
    entity = copy,
    snapshot = snap,
    ringFx = ringFx,
    arenaCenter = { x = c.x or 0, y = c.y or 0, z = c.z or 0 },
    lastAction = nil,
    lastScore = nil,
    activeCommand = nil,
    commitUntil = 0,
    requestCooldowns = {},
    nextDecisionAt = tNow + 0.5,
   }
  end
 end
 if #st.copies < 2 then
  Mirror._activeABState = st
  Mirror.clearABPair()
  return nil, "spawn_failed"
 end
 Mirror._activeABState = st
 return {
  copyA = st.copies[1],
  copyB = st.copies[2],
  copies = st.copies,
  teamBoard = st.teamBoard,
  comparison = Profiler.shared:compareProfiles(pidA, pidB, "duel"),
 }
end

local function resolveActiveState(encStateOpt)
 if encStateOpt and encStateOpt.mirrorState then
  return encStateOpt.mirrorState, "encounter"
 end
 if Mirror._activeEncState and Mirror._activeEncState.mirrorState then
  return Mirror._activeEncState.mirrorState, "encounter"
 end
 if Mirror._activeABState then
  return Mirror._activeABState, "ab_pair"
 end
 return nil, "none"
end

function Mirror.inspectState(encStateOpt)
 local st, mode = resolveActiveState(encStateOpt)
 local out = {
  mode = mode,
  copyCount = 0,
  totalCopies = 0,
  aliveCopies = 0,
  pendingSpawns = 0,
  summonCount = 0,
  teamBoardCount = 0,
  teamBoard = {},
  copies = {},
  summary = "MirrorCopies: inactive",
 }
 if not st then return out end
 out.copyCount = #(st.copies or {})
 out.totalCopies = out.copyCount
 out.pendingSpawns = #(st.pendingSpawns or {})
 out.summonCount = #(st.summons or {})
 for _, req in ipairs(st.teamBoard or {}) do
  out.teamBoard[#out.teamBoard + 1] = copyPlainValue(req)
 end
 out.teamBoardCount = #out.teamBoard
 local copyRecs = {}
 local copyLines = {}
 for idx, cs in ipairs(st.copies or {}) do
  local u = cs.entity
  local snap = cs.snapshot or {}
  local pos = isValidEnt(u) and getPos(u) or { x = 0, y = 0, z = 0 }
  local alive = isAlive(u)
  if alive then out.aliveCopies = out.aliveCopies + 1 end
  local hpPct = isValidEnt(u) and getHpPct(u) or 0
  local rec = {
   index = idx,
   id = cs.id,
   profilePlayerId = cs.profilePlayerId,
   syntheticProfile = cs.syntheticProfile,
   unitName = snap.unitName or (isValidEnt(u) and u.GetUnitName and u:GetUnitName()) or "unknown",
   alive = alive,
   hpPct = hpPct,
   pos = { x = pos.x, y = pos.y, z = pos.z },
   lastAction = cs.lastAction,
   lastScore = cs.lastScore,
   commitUntil = cs.commitUntil or 0,
   activeCommand = copyPlainValue(cs.activeCommand),
   items = copyPlainValue(snap.items) or {},
   backpack = copyPlainValue(snap.backpack) or {},
   neutralItem = snap.neutralItem,
   abilityCount = #(snap.abilities or {}),
   giftFlags = copyPlainValue(snap.giftFlags) or {},
   commonGifts = copyPlainValue(snap.commonGifts),
   snowflakeCount = (snap.snowflakePayload and snap.snowflakePayload.flakeCount) or 0,
  }
  copyRecs[#copyRecs + 1] = rec
  copyLines[#copyLines + 1] = string.format(
   "  #%d %s (%s) alive=%s hp=%.0f%% act=%s score=%s items=%d bp=%d neut=%s ab=%d sf=%d",
   idx, tostring(rec.id), tostring(rec.unitName), tostring(alive), hpPct,
   tostring(rec.lastAction or "-"),
   rec.lastScore and string.format("%.2f", rec.lastScore) or "-",
   #rec.items, #rec.backpack, tostring(rec.neutralItem or "-"),
   rec.abilityCount, rec.snowflakeCount
  )
 end
 out.copies = copyRecs
 local lines = {
  string.format("MirrorCopies [%s]: copies=%d (alive=%d) pending=%d board=%d summons=%d",
   mode, out.copyCount, out.aliveCopies, out.pendingSpawns, out.teamBoardCount, out.summonCount),
 }
 for i = 1, #copyLines do lines[#lines + 1] = copyLines[i] end
 out.summary = table.concat(lines, "\n")
 return out
end

function Mirror.forceAction(copyIdx, actionName, targetOpt, optsOpt)
 local st = resolveActiveState(optsOpt and optsOpt.encState)
 if not st or not st.copies then return false, "no_active_mirrors" end
 local cs = nil
 if type(copyIdx) == "number" then
  cs = st.copies[copyIdx]
 elseif type(copyIdx) == "string" then
  for _, entry in ipairs(st.copies) do
   if entry.id == copyIdx then cs = entry break end
  end
 end
 if not cs or not isAlive(cs.entity) then return false, "invalid_copy" end
 local normalized = (actionName == "cast_offense") and "cast_damage" or actionName
 local valid = false
 for _, a in ipairs(Profiler.ACTIONS) do
  if a == normalized then valid = true break end
 end
 if not valid then return false, "invalid_action" end
 local targetH = nil
 if targetOpt then
  if targetOpt.entity or targetOpt.IsAlive then
   targetH = targetOpt
  end
 elseif Mirror._activeMgr and Mirror._activeMgr.getWorldSnapshot then
  local world = Mirror._activeMgr:getWorldSnapshot(false)
  local summary = Profiler.shared:getSummary(cs.profilePlayerId) or { targetBias = "nearest" }
  targetH = selectTargetForBias(getPos(cs.entity), world and world.heroes, summary.targetBias)
 elseif optsOpt and optsOpt.heroes then
  targetH = selectTargetForBias(getPos(cs.entity), optsOpt.heroes, "nearest")
 end
 if not targetH then return false, "no_target" end
 local ok, act = Mirror.dispatchAction(cs, normalized, targetH, {
  now = (optsOpt and optsOpt.now) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0,
  center = (optsOpt and optsOpt.center) or cs.arenaCenter,
  allies = st.copies,
  teamBoard = st.teamBoard,
  forced = true,
  allyUnderFire = normalized == "peel_ally",
 })
 return ok, act
end

function Mirror.init()
 Registry.register({
  id = "boss_mirror_copies",
  title = "Финал: Зеркальные Копии (Mirror Copies)",
  kind = "boss",
  duration = Mirror.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or (Vector and Vector(0, 0, 0)) or { x = 0, y = 0, z = 0 }
   local ringR = (ArenaCfg.active().bossSpawns and ArenaCfg.active().bossSpawns.mirrorRingRadius) or 700
   local now = (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
   local st = {
    copies = {},
    teamBoard = {},
    pendingSpawns = {},
    summons = {},
    spawnSoundPlayed = false,
    aborted = false,
    mode = "encounter",
   }
   encState.mirrorState = st
   Mirror._activeMgr = mgr
   Mirror._activeEncState = encState

   -- Unconditional 1.0s teleport_start.vpcf anticipation lead-in before mirrors materialize
   -- (callers may still pass encState.mirrorLeadIn = false explicitly for isolated tick tests).
   local useLeadIn = encState.mirrorLeadIn ~= false and (Mirror.CFG.spawnLeadInSec or 0) > 0

   local idx = 0
   local sortedPids = {}
   for pid in pairs(mgr.team or {}) do sortedPids[#sortedPids + 1] = pid end
   table.sort(sortedPids, function(a, b) return tostring(a) < tostring(b) end)

   for _, pid in ipairs(sortedPids) do
    local h = mgr.team[pid]
    if h and (not h.IsNull or not h:IsNull()) then
     idx = idx + 1
     local snap = Mirror.captureBuildSnapshot(h, pid)
     local posVec = computeDiagonalSpawnPos(c, idx, ringR)
     if useLeadIn then
      local leadInFx = nil
      if ParticleManager then
       leadInFx = ParticleManager:CreateParticle(Mirror.ASSETS.leadInFx, PATTACH_WORLDORIGIN, nil)
       ParticleManager:SetParticleControl(leadInFx, 0, posVec)
       ParticleManager:SetParticleControl(leadInFx, 1, posVec)
       if mgr.trackParticle then mgr:trackParticle(leadInFx) end
      end
      st.pendingSpawns[#st.pendingSpawns + 1] = {
       playerId = pid,
       snapshot = snap,
       posVec = posVec,
       center = { x = c.x or 0, y = c.y or 0, z = c.z or 0 },
       leadInFx = leadInFx,
       spawnAt = now + Mirror.CFG.spawnLeadInSec + (idx - 1) * Mirror.CFG.spawnSoundStaggerSec,
      }
     else
      materializeCopy(mgr, encState, st, snap, pid, posVec, c, now)
     end
    end
   end

   if useLeadIn and mgr and mgr.trackTimer then
    mgr:trackTimer(function()
     st.aborted = true
     for i = #st.pendingSpawns, 1, -1 do
      local p = st.pendingSpawns[i]
      if p.leadInFx then
       releaseParticleSafe(mgr, p.leadInFx)
       p.leadInFx = nil
      end
     end
     st.pendingSpawns = {}
    end)
   end

   Trace.log("mirror", 1, "MIRROR_START",
    "copies=" .. #st.copies,
    "pending=" .. #st.pendingSpawns,
    "leadIn=" .. tostring(useLeadIn))
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.mirrorState
   if not st or st.aborted then return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = (world and world.time) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0

   -- Materialize pending anticipation spawns once their 1.0s teleport_start lead-in completes
   flushPendingSpawns(mgr, encState, st, now)
   collectMirrorSummons(st, mgr, now, false)

   pruneTeamBoard(st.teamBoard, now)
   local lowHpSet = {}
   local aliveCopies = {}
   for _, cs in ipairs(st.copies) do
    if not isAlive(cs.entity) then
     clearCopyPanicBuff(cs)
     if cs.ringFx then
      releaseParticleSafe(mgr, cs.ringFx)
      cs.ringFx = nil
     end
     if not cs.wardrobeCleared and isValidEnt(cs.entity) then
      cs.deadAt = cs.deadAt or now
      if (now - cs.deadAt) >= 2.5 then
       cs.wardrobeCleared = true
       local okW, Wardrobe = pcall(require, "winter.wardrobe")
       if okW and type(Wardrobe) == "table" and Wardrobe.clear then
        pcall(Wardrobe.clear, cs.entity)
       end
      end
     end
    else
     cs.deadAt = nil
     tickMirrorPanicAttack(cs, now)
     aliveCopies[#aliveCopies + 1] = cs
    end
   end
   if #aliveCopies >= 2 then
    for _, cs in ipairs(aliveCopies) do
     if getHpPct(cs.entity) < Mirror.CFG.peelHpPct then
      lowHpSet[cs] = true
      cs.requestCooldowns = cs.requestCooldowns or {}
      postTeamRequest(st.teamBoard, cs.id, "peel_request", now, cs.requestCooldowns, Mirror.CFG.peelRequestCooldown)
     end
    end
   end

   for _, cs in ipairs(st.copies) do
    if isAlive(cs.entity) and now >= (cs.nextDecisionAt or 0) then
     local bossEntry = mgr and mgr.bosses and mgr.bosses.getBoss and mgr.bosses:getBoss(cs.id) or nil
     local isBossPatternActive = cs.activeCommand ~= nil
      and type(cs.activeCommand.source) == "string"
      and string.find(cs.activeCommand.source, "^boss_pattern:") ~= nil
      and now < (cs.commitUntil or 0)
     if (bossEntry and bossEntry.activeAttack) or isBossPatternActive then
      cs.nextDecisionAt = now + Mirror.CFG.decisionInterval
     elseif isUnitHardCCed(cs.entity) or hasActiveAbility(cs.entity) then
      -- Never issue orders while hard CCed or mid-cast windup
      cs.nextDecisionAt = now + Mirror.CFG.decisionInterval
     else
      local allyUnderFire = false
      for _, other in ipairs(aliveCopies) do
       if other ~= cs and other.entity ~= cs.entity and lowHpSet[other] then
        allyUnderFire = true
        break
       end
      end
      cs.hpPct = getHpPct(cs.entity)
      local summary = Profiler.shared:getSummary(cs.profilePlayerId)
       or { targetBias = "nearest", reactionDelay = 0.20, retreatHpPct = 30 }
      local targetH = selectTargetForBias(getPos(cs.entity), world.heroes, summary.targetBias)
      if targetH then
       local targetDist = dist2D(getPos(cs.entity), targetH.pos)
       local readiness = Mirror.getAbilityReadiness(cs.entity, summary, targetDist, allyUnderFire)
       local action, score = Mirror.scoreActions(cs, {
        time = now,
        targetDist = targetDist,
        allyUnderFire = allyUnderFire,
        hasDamageReady = readiness.hasDamageReady,
        hasControlReady = readiness.hasControlReady,
        hasDefensiveReady = readiness.hasDefensiveReady,
        hasAllyDefensiveReady = readiness.hasAllyDefensiveReady,
       }, Profiler.shared, st.teamBoard)
       local isEmergency = (action == "retreat_low_hp" and cs.hpPct <= (summary.retreatHpPct or 30))
        or (action == "peel_ally" and allyUnderFire and cs.lastAction ~= "peel_ally")
       local committed = (now < (cs.commitUntil or 0)) and not isEmergency
       if committed then
        cs.nextDecisionAt = now + Mirror.CFG.decisionInterval
       else
        Mirror.dispatchAction(cs, action, targetH, {
         now = now,
         summary = summary,
         score = score,
         center = cs.arenaCenter or (mgr.arena and mgr.arena.center),
         allies = st.copies,
         teamBoard = st.teamBoard,
         allowEmergencyBreak = isEmergency,
         allyUnderFire = allyUnderFire,
        })
        Trace.log("mirror", 3, "MIRROR_ACT", cs.id, action, string.format("score=%.2f", score))
       end
      end
     end
    end
   end
  end,
  onCleanup = function(mgr, encState)
   local st = encState.mirrorState
   if st then
    st.aborted = true
    for i = #(st.pendingSpawns or {}), 1, -1 do
     local p = st.pendingSpawns[i]
     if p.leadInFx then
      releaseParticleSafe(mgr, p.leadInFx)
      p.leadInFx = nil
     end
    end
    st.pendingSpawns = {}

    for _, cs in ipairs(st.copies or {}) do
     clearCopyPanicBuff(cs)
     cs.activeCommand = nil
     cs.commitUntil = 0
     cs.requestCooldowns = {}
     if mgr and mgr.bosses and mgr.bosses.interruptAttack then
      pcall(mgr.bosses.interruptAttack, mgr.bosses, cs.id, "cleanup", nil)
     end
     if cs.ringFx then
      releaseParticleSafe(mgr, cs.ringFx)
      cs.ringFx = nil
     end
     stopSoundSafe(Mirror.ASSETS.soundSpawn, cs.entity)
     if isValidEnt(cs.entity) then
      if cs.entity.Stop then pcall(cs.entity.Stop, cs.entity) end
      if cs.entity.SetContextThink then
       pcall(cs.entity.SetContextThink, cs.entity, "wc_panic_attack_end", nil, 0)
      end
      if not cs.wardrobeCleared then
       cs.wardrobeCleared = true
       local okW, Wardrobe = pcall(require, "winter.wardrobe")
       if okW and type(Wardrobe) == "table" and Wardrobe.clear then
        pcall(Wardrobe.clear, cs.entity)
       end
      end
     end
    end

    for _, sum in ipairs(collectMirrorSummons(st, mgr, nil, true)) do
     if isValidEnt(sum) then
      if sum.Stop then pcall(sum.Stop, sum) end
      if UTIL_Remove then pcall(UTIL_Remove, sum)
      elseif sum.RemoveSelf then pcall(sum.RemoveSelf, sum)
      elseif sum.ForceKill then pcall(sum.ForceKill, sum, false) end
     end
    end
    st.summons = {}
    st.teamBoard = {}
   end
   if Mirror._activeEncState == encState then
    Mirror._activeEncState = nil
    Mirror._activeMgr = nil
   end
   encState.mirrorState = nil
  end,
  isComplete = function(mgr, encState)
   local st = encState and encState.mirrorState
   if not st or st.aborted then return false end
   if st.pendingSpawns and #st.pendingSpawns > 0 then return false end
   return mgr and mgr.bosses and mgr.bosses:allDead() == true
  end,
 })
end

return Mirror
