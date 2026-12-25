local C={zones={},units={"wolf","alpha","vhoul","blood","ghost","wraith","prophet"}}
-- Experimental encounter tuning
local cfg={captainAt=14,riteRadius=600,riteDelay=2.9,riteDamage=120,riteSilence=3,
 radius=340,step=100,growth=65,limit=740,duration=9,spirits=4,speed=1.6,
 hit=95,damage=65,silence=1.5,slow=-18,attackSlow=-30,period=12,siphonRange=480,
 aura=760,bonus=20,chance=25,weaken=-25,resist=-15,debuff=4}
C.cfg=cfg
local pm=ParticleManager
local mu="particles/units/heroes/hero_muerta/muerta_calling_"
local art={portal="particles/items2_fx/teleport_start.vpcf",spirit=mu.."run_model.vpcf",impact=mu.."impact.vpcf",trail=mu.."trail.vpcf",
 shock="particles/units/heroes/hero_magnataur/magnataur_shockwave.vpcf",blood="particles/units/heroes/hero_bloodseeker/bloodseeker_bloodritual_ring.vpcf",
 bloodExplode="particles/units/heroes/hero_bloodseeker/bloodseeker_bloodritual_explode.vpcf",
 bloodImpact="particles/units/heroes/hero_bloodseeker/bloodseeker_bloodritual_impact.vpcf",
 bloodRage="particles/units/heroes/hero_bloodseeker/bloodseeker_bloodrage.vpcf",
 siphon="particles/units/heroes/hero_death_prophet/death_prophet_spiritsiphon.vpcf",
 frail="particles/units/heroes/hero_visage/visage_grave_chill_tgt.vpcf",
 alphaAura="particles/units/heroes/hero_lycan/lycan_howl_buff.vpcf",
 prophet="particles/units/heroes/hero_muerta/muerta_calling_aoe.vpcf",spawn="particles/items2_fx/teleport_end.vpcf"}
local function valid(u) return u and not u:IsNull() and u:IsAlive() end
local function remove(p) pm:DestroyParticle(p,true) pm:ReleaseParticleIndex(p) end
local function effect(name,pos)
 local p=pm:CreateParticle(art[name],PATTACH_WORLDORIGIN,nil)
 pm:SetParticleControl(p,0,pos)
 return p
end
function C.precache(ctx)
 PrecacheModel("models/events/dark_carnival/crate_drop_minigame/crate_drop_sticky_bomb.vmdl",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_winter_wyvern/wyvern_cold_embrace_buff_model.vpcf",ctx)
 for _,k in ipairs({"muerta","magnataur","sven","winter_wyvern","techies","lycan","bloodseeker","death_prophet"}) do PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_"..k..".vsndevts",ctx) end
 for _,n in ipairs(C.units) do PrecacheUnitByNameSync("npc_winter_"..n,ctx) end
 for _,p in pairs(art) do PrecacheResource("particle",p,ctx) end
end
function C.init()
 for _,n in ipairs({"rescue","frozen","vigor","pack","bite","frail","chill","rest","gas"}) do
  LinkLuaModifier("modifier_wc_"..n,"winter/combat",LUA_MODIFIER_MOTION_NONE)
 end
end
modifier_wc_rescue=class({})
function modifier_wc_rescue:DeclareFunctions() return {MODIFIER_PROPERTY_MIN_HEALTH,MODIFIER_EVENT_ON_TAKEDAMAGE} end
function modifier_wc_rescue:GetMinHealth() return 1 end
function modifier_wc_rescue:OnCreated() if IsServer() then self:StartIntervalThink(.15) end end
function modifier_wc_rescue:OnIntervalThink()
 if not self:GetParent():HasModifier("modifier_lich_frost_shield") then self:Destroy() end
end
function modifier_wc_rescue:OnTakeDamage(e)
 if not IsServer() or e.unit~=self:GetParent() or e.unit:GetHealth()>1 then return end
 if require("winter.second_lycan").immortal(e.unit) then return end
 e.unit.wcSavedAt=GameRules:GetGameTime()
 e.unit:AddNewModifier(self:GetCaster(),self:GetAbility(),"modifier_wc_frozen",{duration=require("winter.second_cfg").lich.ice})
 require("winter.trace").event("EMBRACE",self:GetCaster(),e.unit,e.unit:GetHealth())
 self:Destroy()
end
modifier_wc_frozen=class({})
function modifier_wc_frozen:CheckState() return {[MODIFIER_STATE_STUNNED]=true} end
function modifier_wc_frozen:DeclareFunctions() return {MODIFIER_PROPERTY_ABSOLUTE_NO_DAMAGE_PHYSICAL} end
function modifier_wc_frozen:GetAbsoluteNoDamagePhysical() return 1 end
function modifier_wc_frozen:OnIntervalThink()
 local u=self:GetParent()
 local t=math.min(self.stop,GameRules:GetGameTime())
 if t>self.last and u:IsAlive() then
  u:Heal(u:GetMaxHealth()*require("winter.second_cfg").lich.regen*.01*(t-self.last),self:GetAbility())
  self.last=t
 end
end
function modifier_wc_frozen:OnDestroy()
 if IsServer() and self.last then self:OnIntervalThink() end
end
function modifier_wc_frozen:IsPurgable() return false end
function modifier_wc_frozen:GetEffectName() return "particles/units/heroes/hero_winter_wyvern/wyvern_cold_embrace_buff_model.vpcf" end
function modifier_wc_frozen:OnCreated()
 if not IsServer() then return end
 local u=self:GetParent()
 self.last=GameRules:GetGameTime() self.stop=self.last+require("winter.second_cfg").lich.ice self:StartIntervalThink(.2)
 u:EmitSound("Hero_Winter_Wyvern.ColdEmbrace.Cast")
 self:AddParticle(require("winter.pack_common").particle("embrace",nil,nil,u),false,false,-1,false,false)
end
modifier_wc_vigor=class({})
function modifier_wc_vigor:IsPurgable() return false end
function modifier_wc_vigor:RemoveOnDeath() return false end
function modifier_wc_vigor:DeclareFunctions() return {MODIFIER_PROPERTY_EXTRA_HEALTH_PERCENTAGE} end
function modifier_wc_vigor:GetModifierExtraHealthPercentage() return self:GetStackCount() end
modifier_wc_gas=class({})
function modifier_wc_gas:IsDebuff() return true end
function modifier_wc_gas:GetTexture() return "pudge_rot" end
function modifier_wc_gas:OnCreated(k) if IsServer() and k and k.slow then self:SetStackCount(-k.slow) end end
function modifier_wc_gas:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE} end
function modifier_wc_gas:GetModifierMoveSpeedBonus_Percentage() return -self:GetStackCount() end
modifier_wc_pack=class({})
function modifier_wc_pack:DeclareFunctions() return {MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE} end
function modifier_wc_pack:GetModifierBaseDamageOutgoing_Percentage() return cfg.bonus end
modifier_wc_frail=class({})
function modifier_wc_frail:DeclareFunctions() return {MODIFIER_PROPERTY_MAGICAL_RESISTANCE_BONUS} end
function modifier_wc_frail:GetModifierMagicalResistanceBonus() return cfg.resist end
modifier_wc_chill=class({})
function modifier_wc_chill:DeclareFunctions() return {MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT} end
function modifier_wc_chill:GetModifierMoveSpeedBonus_Percentage() return cfg.slow end
function modifier_wc_chill:GetModifierAttackSpeedBonus_Constant() return cfg.attackSlow end
modifier_wc_bite=class({})
function modifier_wc_bite:DeclareFunctions() return {MODIFIER_EVENT_ON_ATTACK_LANDED,MODIFIER_PROPERTY_BASEDAMAGEOUTGOING_PERCENTAGE} end
function modifier_wc_bite:GetModifierBaseDamageOutgoing_Percentage() if not self:GetParent().winterFoe then return cfg.weaken end end
function modifier_wc_bite:OnAttackLanded(e)
 if not IsServer() or e.attacker~=self:GetParent() or not e.target:IsRealHero() then return end
 local k=e.attacker.wc
 if k=="wraith" or (k=="alpha" and RollPercentage(cfg.chance)) then
  e.target:AddNewModifier(e.attacker,nil,k=="alpha" and "modifier_wc_bite" or "modifier_wc_frail",{duration=cfg.debuff})
 end
end
modifier_wc_rest=class({})
function modifier_wc_rest:CheckState() return {[MODIFIER_STATE_SILENCED]=true,[MODIFIER_STATE_MUTED]=true,[MODIFIER_STATE_INVULNERABLE]=true} end
function C.setup(u,k)
 u.wc=k
 u.captain=k=="blood" or k=="prophet"
 u.nextSpell=0
 if u.captain then require("winter.wardrobe").equip(u,k) end
 for i=0,u:GetAbilityCount()-1 do
  local a=u:GetAbilityByIndex(i)
  if a then
   if a:GetLevel()==0 then a:SetLevel(1) end
   if a.RefreshCharges then pcall(a.RefreshCharges,a) end
  end
 end
 if k=="alpha" then
  u:AddNewModifier(u,nil,"modifier_wc_bite",{})
  local afx=pm:CreateParticle(art.alphaAura,PATTACH_ABSORIGIN_FOLLOW,u)
  pm:ReleaseParticleIndex(afx)
 elseif k=="wraith" then
  u:AddNewModifier(u,nil,"modifier_wc_bite",{})
 end
 if k=="vhoul" then local a=u:FindAbilityByName("gnoll_assassin_envenomed_weapon") print("[WC] vhoul "..u:entindex().." passive "..(a and a:GetLevel() or -1)) end
 local p=effect("spawn",u:GetAbsOrigin())
 pm:ReleaseParticleIndex(p)
end
local function zone(u,h,t)
 local blood=u.wc=="blood"
 local pos=(h and h.GetAbsOrigin and GetGroundPosition(h:GetAbsOrigin(),nil)) or (h and h.x and GetGroundPosition(h,nil)) or GetGroundPosition(u:GetAbsOrigin(),nil)
 local radius=blood and cfg.riteRadius*.75 or cfg.radius
 if u.FaceTowards then u:FaceTowards(pos) end
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_2) end) end
 local fx=effect(u.wc,pos)
 pm:SetParticleControl(fx,1,Vector(radius,radius,radius))
 if blood then
  pm:SetParticleControl(fx,3,pos)
  u:EmitSound("Hero_Bloodseeker.BloodRite.Cast")
  EmitSoundOnLocationWithCaster(pos,"Hero_Bloodseeker.BloodRite",u)
 else
  u:EmitSound("Hero_Muerta.Revenants.Cast")
  u:EmitSound("Hero_Muerta.Revenants")
 end
 local z={owner=u,pos=pos,r=radius,blood=blood,at=t,last=t,ends=t+(blood and cfg.riteDelay*1.5 or cfg.duration),fx=fx,spirits={},hits={}}
 table.insert(C.zones,z)
 if C.onZoneChange then pcall(C.onZoneChange,"created",z) end
 print("[WC] cast "..u.wc)
 return z
end
local function clean(z)
 if C.onZoneChange then pcall(C.onZoneChange,"removed",z) end
 remove(z.fx)
 for _,e in ipairs(z.spirits) do if not e.hidden then remove(e.fx) remove(e.trail) end end
 if not z.blood and not z.owner:IsNull() then z.owner:StopSound("Hero_Muerta.Revenants") z.owner:EmitSound("Hero_Muerta.Revenants.End") end
end
function C.clear() for _,z in ipairs(C.zones) do clean(z) end C.zones={} end
local function strike(z,h)
 if z.blood then
  pm:ReleaseParticleIndex(effect("bloodImpact",h:GetAbsOrigin()))
 else
  pm:ReleaseParticleIndex(effect("impact",h:GetAbsOrigin()))
  h:EmitSound("Hero_Muerta.Revenants.Damage.Hero")
 end
 ApplyDamage({victim=h,attacker=z.owner,damage=z.blood and cfg.riteDamage or cfg.damage,damage_type=z.blood and DAMAGE_TYPE_PURE or DAMAGE_TYPE_MAGICAL})
 if valid(h) then h:AddNewModifier(z.owner,nil,"modifier_silence",{duration=z.blood and cfg.riteSilence or cfg.silence}) end
end
local function divert(e,p,target,source)
 local fx,trail=e.fx,e.trail
 e.spent=true e.hidden=true
 local X=require("winter.pack_common")
 local last=X.now()
 X.timer(source,0,function()
  if not X.live(target) or not X.live(source) then return end
  local t=X.now()
  local step=720*math.min(.1,t-last) last=t
  local d=target:GetAbsOrigin()-p
  if d:Length()<=step+32 then
   strike({owner=source,blood=false},target)
   X.log("REDIRECT_HIT",source,target,cfg.damage)
   return
  end
  local dir=d:Normalized()
  p=p+dir*step
  pm:SetParticleControl(fx,0,p) pm:SetParticleControlForward(fx,0,dir)
  pm:SetParticleControl(trail,0,p)
  return .02
 end,function() remove(fx) remove(trail) end)
end
function C.tick(team,t)
 for i=#C.zones,1,-1 do
  local z=C.zones[i]
  local inside=false
  if valid(z.owner) then
   if z.blood and t>=z.ends then
    local ex=effect("bloodExplode",z.pos)
    pm:SetParticleControl(ex,1,Vector(z.r,z.r,z.r))
    pm:ReleaseParticleIndex(ex)
    EmitSoundOnLocationWithCaster(z.pos,"Hero_Bloodseeker.BloodRite.Silence",z.owner)
   end
   for _,h in pairs(team) do
    if valid(h) and (h:GetAbsOrigin()-z.pos):Length2D()<=z.r then
     inside=true
     if not z.blood then h:AddNewModifier(z.owner,nil,"modifier_wc_chill",{duration=.3})
     elseif t>=z.ends then strike(z,h) end
    end
   end
  end
  if not valid(z.owner) or t>=z.ends then clean(z) table.remove(C.zones,i)
  elseif not z.blood then
   z.r=math.max(cfg.radius,math.min(cfg.limit,z.r+(inside and 1 or -1)*cfg.growth*(t-z.last)))
   z.last=t
   if C.onZoneChange and math.abs(z.r-(z.lastSyncR or 0))>=12 then z.lastSyncR=z.r pcall(C.onZoneChange,"updated",z) end
   pm:SetParticleControl(z.fx,1,Vector(z.r,z.r,z.r))
   local n=cfg.spirits+math.floor((z.r-cfg.radius)/cfg.step)
   while #z.spirits>n do local old=table.remove(z.spirits) if not old.hidden then remove(old.fx) remove(old.trail) end end
   for j=1,n do
    local e=z.spirits[j]
    local phase=(j-1)*math.pi*2/n
    if not e then e={fx=effect("spirit",z.pos),trail=effect("trail",z.pos),phase=phase} z.spirits[j]=e end
    e.phase=e.phase+(phase-e.phase)*.12
    local prev=e.prev or GetGroundPosition(z.pos+Vector(math.cos(e.phase),math.sin(e.phase),0)*z.r,nil)
    local rate=require("winter.roster").timeRate(prev,t)
    e.delay=(e.delay or 0)+(t-(e.clock or t))*(1-rate) e.clock=t
    local a=(t-z.at-e.delay)*cfg.speed+e.phase
    local v=GetGroundPosition(z.pos+Vector(math.cos(a),math.sin(a),0)*z.r,nil)
    local f=Vector(-math.sin(a),math.cos(a),0)
    local target,source=require("winter.roster").redirect(e,prev,z.owner)
    if target then divert(e,prev,target,source) end
    e.prev=v
    if e.spent and not e.hidden then
     remove(e.fx) remove(e.trail) e.hidden=true
    end
    if not e.spent then
    pm:SetParticleControl(e.fx,0,v) pm:SetParticleControlForward(e.fx,0,f)
    pm:SetParticleControl(e.trail,0,v)
    if not target then for _,h in pairs(team) do
     if valid(h) and (z.hits[h] or 0)<=t and (h:GetAbsOrigin()-v):Length2D()<cfg.hit then strike(z,h) z.hits[h]=t+1 end
    end end end
   end
  end
 end
end
function C.order(u,h,range,foes)
 local t=GameRules:GetGameTime()
 if u.wc=="alpha" then
  for _,v in ipairs(foes) do if valid(v) and (v:GetAbsOrigin()-u:GetAbsOrigin()):Length2D()<cfg.aura then v:AddNewModifier(v,nil,"modifier_wc_pack",{duration=1}) end end
 end
 if not u.captain then return false end
 if u:IsStunned() or u:IsSilenced() or u:IsChanneling() then return true end
 local blood=u.wc=="blood"
 local a=u:FindAbilityByName(blood and "bloodseeker_bloodrage" or "death_prophet_spirit_siphon")
 if a and a:IsFullyCastable() and ((blood and not u.raged and u:GetHealthPercent()<=50) or (not blood and range<cfg.siphonRange)) then
  u:CastAbilityOnTarget(blood and u or h,a,-1)
  if blood then u.raged=true u:EmitSound("Hero_Bloodseeker.BloodRage") end
  return true
 end
 if t>=u.nextSpell then zone(u,h,t) u.nextSpell=t+cfg.period end
 return false
end
function C.forceZone(u,targetOrPos)
 if not valid(u) then return false,"Капитан не найден или мёртв" end
 zone(u,targetOrPos or u,GameRules:GetGameTime())
 return true,"Применена зона ("..tostring(u.wc)..")"
end
function C.forceCaptainSpell(u,target)
 if not valid(u) then return false,"Капитан не найден или мёртв" end
 local blood=u.wc=="blood"
 local a=u:FindAbilityByName(blood and "bloodseeker_bloodrage" or "death_prophet_spirit_siphon")
 if not a then return false,"Способность не найдена" end
 if a:GetLevel()==0 then a:SetLevel(1) end
 a:EndCooldown()
 if a.RefreshCharges then pcall(a.RefreshCharges,a) end
 local dst=blood and u or target
 if not valid(dst) then return false,"Нет живой цели для способности" end
 u:CastAbilityOnTarget(dst,a,-1)
 if blood then u.raged=true u:EmitSound("Hero_Bloodseeker.BloodRage") end
 return true,"Применено: "..a:GetAbilityName()
end
return C
