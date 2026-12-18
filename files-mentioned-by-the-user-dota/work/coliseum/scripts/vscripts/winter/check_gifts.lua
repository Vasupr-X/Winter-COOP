-- Isolated checks with no changes to world units or player state.
return function()
 local m=setmetatable({},{__index=modifier_winter_gifts})
 local hero={GetUnitName=function() return "npc_dota_hero_juggernaut" end,
  FindAbilityByName=function() return {GetLevel=function() return 1 end} end,
  IsNull=function() return false end,IsAlive=function() return true end,
  IsStunned=function() return false end,IsHexed=function() return false end,
  IsChanneling=function() return false end,GetHealthPercent=function() return 50 end}
 m.GetParent=function() return hero end
 m.SetHasCustomTransmitterData=function() end
 m.StartIntervalThink=function() end
 m:OnCreated()
 assert(m.kind=="juggernaut")
 m:action() assert(m:GetModifierEvasion_Constant()==50)
 m:action() assert(m.stance==3)
 m:action() assert(m.stance==1)
 m.kind="bounty_hunter"
 m:pay(30) assert(m.pool==15 and m.rate==3 and m:GetModifierModelScale()<0)
 m.kind="drow_ranger"
 local u={winterFoe=true,IsNull=hero.IsNull,IsAlive=hero.IsAlive}
 assert(m:GetModifierTotalDamageOutgoing_Percentage({target=u})==45)
 m.on[4]=0
 assert(m:GetModifierTotalDamageOutgoing_Percentage({target=u})==nil)
 m.kind="silencer"
 m.global=GameRules:GetGameTime()+5
 hero.CalculateStatBonus=function() end
 m:OnDeath({unit=u,attacker=hero})
 assert(#m.temp==2 and m.perm==0)
 m.on[4]=1
 m:OnDeath({unit=u,attacker=hero})
 assert(m.perm==1 and m:GetModifierBonusStats_Intellect()==5)
 local client=setmetatable({temp={}},{__index=modifier_winter_gifts})
 client:HandleCustomTransmitterData(m:AddCustomTransmitterData())
 assert(client.perm==5 and client.on[4]==1)
 print("[Winter] four gift logic checks passed")
end
