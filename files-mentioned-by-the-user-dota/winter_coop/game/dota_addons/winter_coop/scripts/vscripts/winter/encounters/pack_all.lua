-- Central bootstrapper for all 9 normal encounters and their Universal Test Tools registrations.
local Mods=require("winter.encounters.normal_modifiers")
local ClassicTT=require("winter.encounters.classic_test_tools")
local Mechanical=require("winter.encounters.mechanical")
local Bears=require("winter.encounters.bears")
local Trolls=require("winter.encounters.trolls")
local Stone=require("winter.encounters.stone")
local Winged=require("winter.encounters.winged")
local Forest=require("winter.encounters.forest")
local Meepo=require("winter.encounters.meepo")
local Walrus=require("winter.encounters.walrus")

local Pack={
 modules={Mechanical,Bears,Trolls,Stone,Winged,Forest,Meepo,Walrus},
 encounterIds={"wolf","ghost","trolls","stone","winged","bears","walrus","mechanical","forest"},
 deferredEncounterIds={"meepo"},
}

function Pack.precache(ctx)
 for _,mod in ipairs(Pack.modules) do
  if mod.precache then mod.precache(ctx) end
 end
end

function Pack.init(testTools)
 Mods.init()
 ClassicTT.init(testTools)
 for _,mod in ipairs(Pack.modules) do
  if mod.init then mod.init(testTools) end
 end
end

return Pack
