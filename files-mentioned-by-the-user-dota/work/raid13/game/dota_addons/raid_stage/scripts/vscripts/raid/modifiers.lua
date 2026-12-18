modifier_raid_perk=class({})
function modifier_raid_perk:IsHidden() return false end
function modifier_raid_perk:GetTexture() return "primal_beast_pulverize" end
function modifier_raid_perk:IsPurgable() return false end
function modifier_raid_perk:RemoveOnDeath() return false end
function modifier_raid_perk:DeclareFunctions()
 return {MODIFIER_EVENT_ON_ATTACK_LANDED,MODIFIER_PROPERTY_STATS_STRENGTH_BONUS,
 MODIFIER_PROPERTY_TOTAL_CONSTANT_BLOCK}
end
function modifier_raid_perk:GetModifierBonusStats_Strength() return math.max(0,self:GetStackCount())*2 end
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

modifier_raid_frog=class({})
function modifier_raid_frog:IsPurgable() return false end
function modifier_raid_frog:DeclareFunctions() return {MODIFIER_PROPERTY_MODEL_CHANGE} end
function modifier_raid_frog:GetModifierModelChange() return "models/props_gameplay/frog.vmdl" end

modifier_raid_stone=class({})
function modifier_raid_stone:RemoveOnDeath() return false end
function modifier_raid_stone:IsPurgable() return false end
function modifier_raid_stone:GetTexture() return "tiny_grow" end
function modifier_raid_stone:DeclareFunctions() return {MODIFIER_PROPERTY_HEALTH_BONUS,MODIFIER_PROPERTY_MODEL_SCALE} end
function modifier_raid_stone:GetModifierHealthBonus() return 1000 end
function modifier_raid_stone:GetModifierModelScale() return self:GetStackCount()*13 end

modifier_raid_slow=class({})
function modifier_raid_slow:IsDebuff() return true end
function modifier_raid_slow:GetTexture() return "pudge_rot" end
function modifier_raid_slow:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_raid_slow:GetModifierMoveSpeedBonus_Percentage() return -28 end

modifier_raid_edge=class({})
function modifier_raid_edge:IsHidden() return true end
function modifier_raid_edge:IsPurgable() return false end
function modifier_raid_edge:RemoveOnDeath() return false end
function modifier_raid_edge:DeclareFunctions() return {MODIFIER_PROPERTY_PREATTACK_BONUS_DAMAGE} end
function modifier_raid_edge:GetModifierPreAttack_BonusDamage() return self:GetStackCount()*20 end

modifier_raid_shell=class({})
function modifier_raid_shell:IsHidden() return true end
function modifier_raid_shell:IsPurgable() return false end
function modifier_raid_shell:RemoveOnDeath() return false end
function modifier_raid_shell:DeclareFunctions() return {MODIFIER_PROPERTY_PHYSICAL_ARMOR_BONUS} end
function modifier_raid_shell:GetModifierPhysicalArmorBonus() return self:GetStackCount()*4 end

modifier_raid_tempo=class({})
function modifier_raid_tempo:IsHidden() return true end
function modifier_raid_tempo:IsPurgable() return false end
function modifier_raid_tempo:RemoveOnDeath() return false end
function modifier_raid_tempo:DeclareFunctions() return {MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT} end
function modifier_raid_tempo:GetModifierAttackSpeedBonus_Constant() return self:GetStackCount()*30 end
