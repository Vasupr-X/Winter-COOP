local Split = require("winter.bosses.titan_splitter")
local ET = {}

ET.ASSETS = {
    crackFx = "particles/test/crack.vpcf",
}

function ET.precache(ctx)
    PrecacheResource("particle", ET.ASSETS.crackFx, ctx)
end

function ET.spawnCrack(mgr, pos)
    local fx = ParticleManager:CreateParticle(ET.ASSETS.crackFx, PATTACH_WORLDORIGIN, nil)
    ParticleManager:SetParticleControl(fx, 0, pos)
    mgr:trackParticle(fx)
    return fx
end

function ET.clearCrack(mgr, fx)
    if fx then mgr:releaseParticle(fx) end
end

function ET.castEarthSplitter(m, st, pattern)
    return Split.launch(st, pattern)
end

return ET
