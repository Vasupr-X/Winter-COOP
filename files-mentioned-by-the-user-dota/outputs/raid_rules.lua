-- Standalone rules for the first fixed route. No Dota globals required.
local M = {}
local route = {"lobby","initial","creek","shop","ogre","reward","won"}
local nextPhase = {}
for i=1,#route-1 do nextPhase[route[i]]=route[i+1] end

function M.advance(phase, event)
    if not nextPhase[phase] then return phase end
    if event=="party_defeated" and (phase=="creek" or phase=="ogre") then
        return "lost"
    end
    if event==phase.."_complete" then return nextPhase[phase] end
    return phase
end

-- nil means the caller must use its existing policy for an undecided target.
function M.heroInteraction(kind, effect)
    if effect~="sticky_bomb" and effect~="finger_stack" then return nil end
    if kind=="captain" or kind=="hero" then return true end
    if kind=="ordinary" then return false end
    return nil
end

-- Call once per qualifying death. Pass the configured hero reward.
-- A native credit must not be added a second time.
function M.extraFingerDamage(kind, heroReward, nativeCredited)
    if nativeCredited then return 0 end
    local eligible=M.heroInteraction(kind,"finger_stack")
    if eligible==nil then return nil end
    if eligible then return heroReward end
    return 0
end

M.ogre={radius=275, provisionalWindup=1.2, interval=6, stones=4}
return M
