-- Only apply hero-like behaviour for explicitly approved interactions.
local T={}
function T.heroTarget(rank,effect)
    if effect~="sticky_bomb" and effect~="finger" then return nil end
    if rank=="ordinary" then return false end
    if rank=="captain" or rank=="hero" then return true end
    return nil -- unresolved, including bosses
end

-- One token per victim life. Engine integration supplies a qualified kill.
function T.credit(player,victim,nativeCredited)
    if player.hero~="lion" or victim.hp~=0 or victim.credited
        or not T.heroTarget(victim.rank,"finger") then return false end
    victim.credited=true
    if nativeCredited then return false end
    player.fingerStacks=player.fingerStacks+1
    return true
end
return T
