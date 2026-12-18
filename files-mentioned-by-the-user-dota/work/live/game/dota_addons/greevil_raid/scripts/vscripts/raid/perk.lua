modifier_raid_perk=class({})
function modifier_raid_perk:IsHidden() return true end
function modifier_raid_perk:IsPurgable() return false end
function modifier_raid_perk:RemoveOnDeath() return false end
function modifier_raid_perk:DeclareFunctions()
 return {MODIFIER_EVENT_ON_ATTACK_LANDED,MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
 MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK,MODIFIER_PROPERTY_MOVESPEED_BONUS_CONSTANT,
 MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT}
end
function modifier_raid_perk:GetModifierBonusStats_Strength() return math.max(0,self:GetStackCount())*2 end
function modifier_raid_perk:GetModifierMoveSpeedBonus_Constant() return self:GetStackCount()==-1 and 55 or 0 end
function modifier_raid_perk:GetModifierAttackSpeedBonus_Constant() return self:GetStackCount()==-2 and 65 or 0 end
function modifier_raid_perk:GetModifierTotal_ConstantBlock(e)
 if not IsServer() or not self.shield or self.shield<=0 then return 0 end
 local n=math.min(e.damage,self.shield)
 self.shield=self.shield-n
 return n
end
-- One roll for each landed basic attack against an encounter unit.
function modifier_raid_perk:OnAttackLanded(e)
 if not IsServer() or e.attacker~=self:GetParent() then return end
 local fx=GameRules.RaidEffects
 if not fx or not fx.player.owned.primal_beast_3 or not fx.enemies[e.target] then return end
 if not e.target or e.target:IsNull() or e.attacker:PassivesDisabled() then return end
 if e.record~=nil and self.lastRecord==e.record then return end
 self.lastRecord=e.record
 self.hits=(self.hits or 0)+1
 if RandomInt(1,100)>25 then return end
 self.procs=(self.procs or 0)+1
 local x=e.target:GetAbsOrigin()
 fx.burst(x,330,180)
 fx.report(self.procs,self.hits)
end
