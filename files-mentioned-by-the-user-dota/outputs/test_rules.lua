local rules=dofile("raid_rules.lua")
local phase="lobby"
for _,expected in ipairs({"initial","creek","shop","ogre","reward","won"}) do
    assert(rules.advance(phase,"stale")==phase)
    phase=rules.advance(phase,phase.."_complete")
    assert(phase==expected)
end
assert(rules.advance("creek","party_defeated")=="lost")
assert(rules.advance("ogre","party_defeated")=="lost")
assert(rules.advance("lost","lost_complete")=="lost")
assert(rules.advance("won","party_defeated")=="won")
assert(rules.heroInteraction("captain","sticky_bomb"))
assert(rules.heroInteraction("ordinary","sticky_bomb")==false)
assert(rules.extraFingerDamage("ordinary",37,false)==0)
assert(rules.extraFingerDamage("captain",37,false)==37)
assert(rules.extraFingerDamage("captain",37,true)==0)
assert(rules.extraFingerDamage("boss",37,false)==nil)
print("OK")
