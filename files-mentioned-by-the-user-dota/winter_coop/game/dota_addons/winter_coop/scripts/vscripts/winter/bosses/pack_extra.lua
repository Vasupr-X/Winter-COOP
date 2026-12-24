-- Unified loader for the 5 remaining R6 regular bosses:
-- Elder Titan, Ancient Apparition, Jakiro, Enigma, Razor.
local ET = require("winter.bosses.elder_titan")
local AA = require("winter.bosses.ancient_apparition")
local Jakiro = require("winter.bosses.jakiro")
local Enigma = require("winter.bosses.enigma")
local Razor = require("winter.bosses.razor")

local PackExtra = {
 elder_titan = ET,
 ancient_apparition = AA,
 jakiro = Jakiro,
 enigma = Enigma,
 razor = Razor,
}

local MODIFIERS = {
 "modifier_wc_boss_no_hpbar",
 "modifier_wc_bone_chill",
 "modifier_wc_aa_snowman_hits",
 "modifier_wc_cold_feet_boss",
 "modifier_wc_boss_frozen",
 "modifier_wc_aa_no_heal",
 "modifier_wc_razor_link",
 "modifier_wc_razor_link_buff",
 "modifier_wc_razor_gen_channeling",
 "modifier_wc_razor_chain_proc",
 "modifier_wc_enigma_malefice",
 "modifier_wc_enigma_blackhole_pull",
 "modifier_wc_et_sleep",
}

function PackExtra.precache(ctx)
 ET.precache(ctx)
 AA.precache(ctx)
 Jakiro.precache(ctx)
 Enigma.precache(ctx)
 Razor.precache(ctx)
end

function PackExtra.init()
 if LinkLuaModifier then
  for _, name in ipairs(MODIFIERS) do
   LinkLuaModifier(name, "wc_bosses_extra", LUA_MODIFIER_MOTION_NONE)
  end
 end
 ET.init()
 AA.init()
 Jakiro.init()
 Enigma.init()
 Razor.init()
end

return PackExtra
