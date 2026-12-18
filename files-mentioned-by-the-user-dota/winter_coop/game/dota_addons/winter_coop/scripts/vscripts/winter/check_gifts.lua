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
 local Z=require("winter.third")
 local cfg=require("winter.third_cfg")
 hero.PassivesDisabled=function() return false end
 hero.FindModifierByName=function() return m end
 m.chain=3 m.focus={}
 assert(Z.J.bonus(m,m.focus)==3*cfg.stackDamage and Z.J.bonus(m,{})==3*cfg.stackDamage)
 local test={GetStackCount=function() return 2 end,GetParent=function() return hero end}
 assert(modifier_wc_stance.GetModifierEvasion_Constant(test)==cfg.evasion)
 test.GetStackCount=function() return 3 end
 assert(not modifier_wc_stance.GetModifierEvasion_Constant(test))
 m.kind="bounty_hunter"
 m.clients=99
 assert(Z.B.discount(hero)==cfg.discountCap)
 Z.B.reset(m)
 assert(not cfg.resetDiscount or Z.B.discount(hero)==0)
 test.GetStackCount=function() return 15 end
 assert(modifier_wc_cheese.GetModifierConstantHealthRegen(test)==1.5)
 assert(modifier_wc_cheese.GetModifierModelScale(test)<0)
 m.kind="drow_ranger"
 local u={winterFoe=true,IsNull=hero.IsNull,IsAlive=hero.IsAlive}
  m.on[4]=1 m.marks[u]={at=GameRules:GetGameTime()+2}
 assert(m:GetModifierTotalDamageOutgoing_Percentage({target=u,damage_category=DOTA_DAMAGE_CATEGORY_ATTACK})==400)
 m.on[4]=0
 assert(m:GetModifierTotalDamageOutgoing_Percentage({target=u})==nil)
 m.kind="silencer"
 m.global=GameRules:GetGameTime()+5
 hero.CalculateStatBonus=function() end
 m:OnDeath({unit=u,attacker=hero})
 assert(#m.temp==2 and m.perm==0)
 m.on[4]=1
 m:OnDeath({unit=u,attacker=hero})
 assert(m.perm==0 and m:GetModifierBonusStats_Intellect()==4)
 local client=setmetatable({temp={}},{__index=modifier_winter_gifts})
 client:HandleCustomTransmitterData(m:AddCustomTransmitterData())
 assert(client.perm==4 and client.on[4]==1)
 print("[Winter] four gift logic checks passed")
end
