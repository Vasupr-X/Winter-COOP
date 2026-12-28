local ArenaCfg=require("winter.arena_cfg")
local C={zones={},siphons={},alphaAuras={},packBuffed={},heroPosHistory={},units={"wolf","alpha","vhoul","blood","ghost","wraith","prophet"}}
-- Dec 28 Design Delta §2.1 & §2.2 tuning ([TRIAL_PARAM] for experimental values)
local cfg={captainAt=14,
 riteRadius=600,riteDelay=2.9,riteDamage=120,riteSilence=3,
 riteOverlapDist=260,stationaryMoveDist=110,stationaryWindow=2.0,bloodrageRange=900, -- [TRIAL_PARAM]
 radius=500,maxRadius=2000,growth=150,limit=2000,duration=10.0,minDuration=3.0, -- §2.2 [TRIAL_PARAM]
 spirits=4,maxSpirits=14,spiritGrowthPerSec=1.0,speed=1.6,phaseBlendSpeed=2.5, -- §2.2 [TRIAL_PARAM]
 hit=95,damage=65,silence=1.5,slow=-15,attackSlow=-30,period=12,
 siphonRange=480,siphonLeash=700,siphonDuration=5.0,siphonTick=0.25,siphonDps=40,siphonSlow=-15,siphonCd=10,
 aura=760,bonus=20,chance=25,weaken=-25,resist=-15,debuff=4}
C.cfg=cfg
local function callingMaxRadius()
 return math.min(cfg.maxRadius or cfg.limit,ArenaCfg.courtLimit())
end
local function angDiff(target,cur)
 return (target-cur+math.pi)%(math.pi*2)-math.pi
end
C.getCallingMaxRadius=callingMaxRadius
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
 prophet="particles/units/heroes/hero_muerta/muerta_calling_aoe.vpcf",
 callingIndicator="particles/units/heroes/hero_muerta/muerta_calling_aoe_indicator.vpcf",
 spawn="particles/items2_fx/teleport_end.vpcf"}
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or pid==nil or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 if not okV or type(val)~="number" then return 0 end
 return val
end
local function valid(u) return u and not u:IsNull() and u:IsAlive() end
local function remove(p) if not p or not pm then return end pm:DestroyParticle(p,true) pm:ReleaseParticleIndex(p) end
local function removeMod(h,name,owner)
 if not h or h:IsNull() then return end
 if h.FindModifierByName then
  local m=h:FindModifierByName(name)
  if m and (not m.IsNull or not m:IsNull()) then
   local c=m.GetCaster and m:GetCaster() or nil
   if not owner or c==nil or c==owner then
    if m.Destroy then m:Destroy() elseif h.RemoveModifierByName then h:RemoveModifierByName(name) end
   end
  end
  return
 end
 if h.RemoveModifierByName then h:RemoveModifierByName(name) end
end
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
 if not IsServer() or not e or not e.unit or e.unit:IsNull() or e.unit~=self:GetParent() or e.unit:GetHealth()>1 then return end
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
  local cfgLich=require("winter.second_cfg").lich
  local dur=math.max(0.1,cfgLich.ice or 5)
  local totalPct=(cfgLich.regen or 5)*dur+sfStat(self:GetCaster(),"lich_8")
  u:Heal(u:GetMaxHealth()*(totalPct/dur)*0.01*(t-self.last),self:GetAbility())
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
 if not IsServer() or not e or not e.attacker or e.attacker:IsNull() or e.attacker~=self:GetParent() then return end
 if not e.target or e.target:IsNull() or not e.target:IsAlive() or not (e.target.IsRealHero and e.target:IsRealHero()) then return end
 local k=e.attacker.wc
 if k=="wraith" then
  -- §2.2: Wraith attacks apply BOTH standard slow (modifier_wc_chill) AND Magic Resistance reduction (modifier_wc_frail).
  e.target:AddNewModifier(e.attacker,nil,"modifier_wc_frail",{duration=cfg.debuff})
  e.target:AddNewModifier(e.attacker,nil,"modifier_wc_chill",{duration=cfg.debuff})
 elseif k=="alpha" and RollPercentage(cfg.chance) then
  e.target:AddNewModifier(e.attacker,nil,"modifier_wc_bite",{duration=cfg.debuff})
 end
end
modifier_wc_rest=class({})
function modifier_wc_rest:CheckState() return {[MODIFIER_STATE_SILENCED]=true,[MODIFIER_STATE_MUTED]=true,[MODIFIER_STATE_INVULNERABLE]=true} end
local KIND_ROLE={
 troll_net="caster",
 wildwing_ripper="caster",
 blood="captain",
 prophet="captain",
 troll_thief="captain",
 tiny="captain",
 hawk_main="captain",
 ursa="captain",
 tinker="captain",
 hoodwink="captain",
 megameepo="captain",
}
function C.setup(u,k)
 local canonRole=KIND_ROLE[k]
 u.wc=k
 u.captain=(canonRole=="captain") or (u.captain==true)
 u.wcCategory=u.boss and "boss" or (u.captain and "captain" or (u.wcCategory or "ordinary"))
 u.wcRole=canonRole or u.wcRole or (u.captain and "captain" or nil)
 u.nextSpell=0
 if k=="blood" or k=="prophet" then require("winter.wardrobe").equip(u,k) end
 for i=0,u:GetAbilityCount()-1 do
  local a=u:GetAbilityByIndex(i)
  if a then
   if a:GetLevel()==0 then a:SetLevel(1) end
   if a.RefreshCharges then pcall(a.RefreshCharges,a) end
  end
 end
 if k=="alpha" then
  u:AddNewModifier(u,nil,"modifier_wc_bite",{})
  if C.alphaAuras[u] then remove(C.alphaAuras[u]) C.alphaAuras[u]=nil end
  if pm then C.alphaAuras[u]=pm:CreateParticle(art.alphaAura,PATTACH_ABSORIGIN_FOLLOW,u) end
 elseif k=="wraith" then
  u:AddNewModifier(u,nil,"modifier_wc_bite",{})
 end
 if k=="vhoul" then local a=u:FindAbilityByName("gnoll_assassin_envenomed_weapon") print("[WC] vhoul "..u:entindex().." passive "..(a and a:GetLevel() or -1)) end
 if pm then
  local spawnPos=u:GetAbsOrigin()
  local p=effect("spawn",spawnPos)
  -- Patch-7052 teleport_end.vpcf binds CP1 to C_INIT_CreateWithinSphereTransform and derives CP3 from CP1.
  pm:SetParticleControl(p,1,spawnPos)
  pm:SetParticleControl(p,3,spawnPos)
  pm:ReleaseParticleIndex(p)
 end
end
local function zone(u,h,t)
 local blood=u.wc=="blood"
 local pos=(h and h.GetAbsOrigin and GetGroundPosition(h:GetAbsOrigin(),nil)) or (h and h.x and GetGroundPosition(h,nil)) or GetGroundPosition(u:GetAbsOrigin(),nil)
 local radius=blood and cfg.riteRadius*.75 or cfg.radius
 if u.FaceTowards then u:FaceTowards(pos) end
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_2) end) end
 local fx=effect(u.wc,pos)
 local indicatorFx=nil
 pm:SetParticleControl(fx,1,Vector(radius,radius,radius))
 if blood then
  pm:SetParticleControl(fx,3,pos)
  u:EmitSound("Hero_Bloodseeker.BloodRite.Cast")
  EmitSoundOnLocationWithCaster(pos,"hero_bloodseeker.bloodRite",u)
 else
  -- Note: muerta_calling_aoe_indicator.vpcf CP1 vector scaling requires L3/L4 VPK verification.
  indicatorFx=effect("callingIndicator",pos)
  pm:SetParticleControl(indicatorFx,1,Vector(radius,radius,radius))
  u:EmitSound("Hero_Muerta.Revenants.Cast")
  u:EmitSound("Hero_Muerta.Revenants")
 end
 local ends=blood and (t+cfg.riteDelay*1.5) or (t+cfg.minDuration)
 local maxEnds=(not blood) and (t+cfg.duration) or nil
 local z={owner=u,pos=pos,r=radius,blood=blood,at=t,last=t,ends=ends,maxEnds=maxEnds,heroActiveTime=0,
  emptySince=nil,shrinking=false,baseAngle=0,fx=fx,indicatorFx=indicatorFx,spirits={},hits={},slowedHeroes={},silencedHeroes={},cleaned=false}
 table.insert(C.zones,z)
 if C.onZoneChange then pcall(C.onZoneChange,"created",z) end
 print("[WC] cast "..u.wc)
 return z
end
local function clean(z)
 if not z or z.cleaned then return end
 z.cleaned=true
 if C.onZoneChange then pcall(C.onZoneChange,"removed",z) end
 if z.fx then remove(z.fx) z.fx=nil end
 if z.indicatorFx then remove(z.indicatorFx) z.indicatorFx=nil end
 for _,e in ipairs(z.spirits) do
  if not e.hidden then
   if e.fx then remove(e.fx) e.fx=nil end
   if e.trail then remove(e.trail) e.trail=nil end
   e.hidden=true
  end
 end
 if not z.blood then
  for h in pairs(z.slowedHeroes or {}) do
   removeMod(h,"modifier_wc_calling_slow",z.owner)
   removeMod(h,"modifier_wc_chill",z.owner)
  end
  for h in pairs(z.silencedHeroes or {}) do
   removeMod(h,"modifier_silence",z.owner)
  end
  if z.owner and not z.owner:IsNull() then
   if StopSoundOn then pcall(StopSoundOn,"Hero_Muerta.Revenants",z.owner) end
   if z.owner.StopSound then pcall(z.owner.StopSound,z.owner,"Hero_Muerta.Revenants") end
   if z.owner.EmitSound then pcall(z.owner.EmitSound,z.owner,"Hero_Muerta.Revenants.End") end
  end
 end
 z.slowedHeroes={}
 z.silencedHeroes={}
end
local function cleanSiphon(s)
 if not s or s.cleaned then return end
 s.cleaned=true
 if s.fx then remove(s.fx) s.fx=nil end
 if s.target and not s.target:IsNull() then
  if StopSoundOn then pcall(StopSoundOn,"Hero_DeathProphet.SpiritSiphon.Target",s.target) end
  if s.target.StopSound then pcall(s.target.StopSound,s.target,"Hero_DeathProphet.SpiritSiphon.Target") end
  removeMod(s.target,"modifier_wc_spirit_siphon_slow",s.owner)
  removeMod(s.target,"modifier_death_prophet_spirit_siphon_slow",s.owner)
 end
end
local function startSiphon(u,h,t)
 if not valid(u) or not valid(h) then return nil end
 for i=#C.siphons,1,-1 do
  if C.siphons[i].owner==u then
   cleanSiphon(C.siphons[i])
   table.remove(C.siphons,i)
  end
 end
 -- Note: death_prophet_spiritsiphon.vpcf CP0/CP1/CP5/CP11 bindings require L3/L4 VPK verification.
 local fx=pm:CreateParticle(art.siphon,PATTACH_ABSORIGIN_FOLLOW,u)
 if pm.SetParticleControlEnt then
  pm:SetParticleControlEnt(fx,0,u,PATTACH_POINT_FOLLOW,"attach_hitloc",u:GetAbsOrigin(),true)
  pm:SetParticleControlEnt(fx,1,h,PATTACH_POINT_FOLLOW,"attach_hitloc",h:GetAbsOrigin(),true)
 else
  pm:SetParticleControl(fx,0,u:GetAbsOrigin())
  pm:SetParticleControl(fx,1,h:GetAbsOrigin())
 end
 pm:SetParticleControl(fx,5,Vector(cfg.siphonDuration,0,0))
 pm:SetParticleControl(fx,11,Vector(1,0,0))
 if u.StartGesture then pcall(function() u:StartGesture(ACT_DOTA_CAST_ABILITY_3) end) end
 if u.EmitSound then u:EmitSound("Hero_DeathProphet.SpiritSiphon.Cast") end
 if h.EmitSound then h:EmitSound("Hero_DeathProphet.SpiritSiphon.Target") end
 if h.AddNewModifier then
  h:AddNewModifier(u,nil,"modifier_wc_spirit_siphon_slow",{duration=cfg.siphonDuration})
 end
 local a=u.FindAbilityByName and u:FindAbilityByName("death_prophet_spirit_siphon") or nil
 if a then
  if a.GetLevel and a:GetLevel()==0 then a:SetLevel(1) end
  if a.StartCooldown then a:StartCooldown(cfg.siphonCd) end
 end
 local s={owner=u,target=h,ability=a,fx=fx,at=t,ends=t+cfg.siphonDuration,nextDrain=t+cfg.siphonTick,cleaned=false}
 table.insert(C.siphons,s)
 u.nextSiphon=t+cfg.siphonCd
 return s
end
function C.clear()
 for _,z in ipairs(C.zones) do clean(z) end
 C.zones={}
 for _,s in ipairs(C.siphons) do cleanSiphon(s) end
 C.siphons={}
 for wolf,afx in pairs(C.alphaAuras) do
  remove(afx)
  C.alphaAuras[wolf]=nil
 end
 C.alphaAuras={}
 for u in pairs(C.packBuffed) do
  removeMod(u,"modifier_wc_pack",nil)
 end
 C.packBuffed={}
 C.heroPosHistory={}
end
local function strike(z,h)
 if not valid(h) then return end
 local hitPos=h:GetAbsOrigin()
 local caster=(z.owner and not z.owner:IsNull()) and z.owner or nil
 if pm then
  if z.blood then
   -- Patch-7052 bloodseeker_bloodritual_impact.vpcf binds CP1 to C_INIT_VelocityRadialRandom & C_OP_AttractToControlPoint.
   local bi=effect("bloodImpact",hitPos)
   pm:SetParticleControl(bi,1,hitPos)
   pm:ReleaseParticleIndex(bi)
  else
   pm:ReleaseParticleIndex(effect("impact",hitPos))
  end
 end
 if not z.blood and h.EmitSound then pcall(h.EmitSound,h,"Hero_Muerta.Revenants.Damage.Hero") end
 if caster then
  ApplyDamage({victim=h,attacker=caster,damage=z.blood and cfg.riteDamage or cfg.damage,damage_type=z.blood and DAMAGE_TYPE_PURE or DAMAGE_TYPE_MAGICAL})
  if valid(h) and not caster:IsNull() then
   h:AddNewModifier(caster,nil,"modifier_silence",{duration=z.blood and cfg.riteSilence or cfg.silence})
   if not z.blood and z.silencedHeroes then z.silencedHeroes[h]=true end
  end
 end
end
local function divert(e,p,target,source)
 local fx,trail=e.fx,e.trail
 e.spent=true e.hidden=true e.fx=nil e.trail=nil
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
  if pm then
   if fx then pm:SetParticleControl(fx,0,p) pm:SetParticleControlForward(fx,0,dir) end
   if trail then pm:SetParticleControl(trail,0,p) pm:SetParticleControl(trail,1,target:GetAbsOrigin()) pm:SetParticleControlForward(trail,0,dir) end
  end
  return .02
 end,function() remove(fx) remove(trail) end)
end
local function dist2DFlat(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end
function C.trackHeroMotion(team,t)
 for _,h in pairs(team or {}) do
  if valid(h) and h.GetAbsOrigin then
   local p=h:GetAbsOrigin()
   local rec=C.heroPosHistory[h]
   if not rec then
    C.heroPosHistory[h]={ax=p.x,ay=p.y,anchorAt=t,lastAt=t}
   else
    local dx=(p.x or 0)-(rec.ax or 0)
    local dy=(p.y or 0)-(rec.ay or 0)
    if math.sqrt(dx*dx+dy*dy)>=(cfg.stationaryMoveDist or 110) then
     rec.ax=p.x rec.ay=p.y rec.anchorAt=t
    end
    rec.lastAt=t
   end
  end
 end
 for h in pairs(C.heroPosHistory) do
  if not valid(h) then C.heroPosHistory[h]=nil end
 end
end
function C.isHeroStationary(h,t)
 local rec=h and C.heroPosHistory[h]
 if not rec then return false end
 local win=(cfg.stationaryWindow or 2.0)*0.75
 return (t-(rec.anchorAt or t))>=win
end
function C.isSpotCoveredByBloodRite(pos)
 if not pos then return false end
 local minSep=cfg.riteOverlapDist or 260
 for _,z in ipairs(C.zones) do
  if not z.cleaned and z.blood and z.pos and dist2DFlat(pos,z.pos)<minSep then
   return true
  end
 end
 return false
end
function C.pickBloodRiteTarget(caster,preferredHero,team,t)
 if valid(preferredHero) and preferredHero.GetAbsOrigin then
  local p=preferredHero:GetAbsOrigin()
  if not C.isSpotCoveredByBloodRite(p) or C.isHeroStationary(preferredHero,t) then
   return preferredHero
  end
 end
 local pool=team or (GameRules and GameRules.WinterEncounters and GameRules.WinterEncounters.team) or {}
 local best=nil
 local bestDist=math.huge
 local cPos=valid(caster) and caster.GetAbsOrigin and caster:GetAbsOrigin() or {x=0,y=0,z=0}
 for _,h in pairs(pool) do
  if valid(h) and h.GetAbsOrigin then
   local hp=h:GetAbsOrigin()
   if not C.isSpotCoveredByBloodRite(hp) then
    local d=dist2DFlat(cPos,hp)
    if d<bestDist then bestDist=d best=h end
   end
  end
 end
 return best
end
-- §2.1: Dedicated Alpha pack aura tick so HordeAI returning handled=true never lets modifier_wc_pack expire in melee.
function C.tickAlphaAura(u,foes)
 if not valid(u) or u.wc~="alpha" then return 0 end
 local applied=0
 local uPos=u:GetAbsOrigin()
 for _,v in ipairs(foes or {}) do
  if valid(v) and v.GetAbsOrigin and v.AddNewModifier and (v:GetAbsOrigin()-uPos):Length2D()<cfg.aura then
   v:AddNewModifier(u,nil,"modifier_wc_pack",{duration=1.2})
   C.packBuffed[v]=true
   applied=applied+1
  end
 end
 return applied
end
function C.tickPackAuras(foes)
 local list=foes or (GameRules and GameRules.WinterEncounters and GameRules.WinterEncounters.arena and GameRules.WinterEncounters.arena.foes)
 if not list then return 0 end
 local total=0
 for _,u in ipairs(list) do
  if valid(u) and u.wc=="alpha" then
   total=total+C.tickAlphaAura(u,list)
  end
 end
 return total
end
function C.tick(team,t,foes)
 C.trackHeroMotion(team,t)
 for wolf,afx in pairs(C.alphaAuras) do
  if not valid(wolf) then
   remove(afx)
   C.alphaAuras[wolf]=nil
  end
 end
 for u in pairs(C.packBuffed) do
  if not valid(u) then C.packBuffed[u]=nil end
 end
 C.tickPackAuras(foes)
 for i=#C.siphons,1,-1 do
  local s=C.siphons[i]
  local ownerAlive=valid(s.owner)
  local targetAlive=valid(s.target)
  local dist=(ownerAlive and targetAlive) and (s.target:GetAbsOrigin()-s.owner:GetAbsOrigin()):Length2D() or math.huge
  if not ownerAlive or not targetAlive or dist>cfg.siphonLeash or t>=s.ends then
   cleanSiphon(s)
   table.remove(C.siphons,i)
  elseif t>=s.nextDrain then
   s.nextDrain=s.nextDrain+cfg.siphonTick
   local dmg=cfg.siphonDps*cfg.siphonTick
   ApplyDamage({victim=s.target,attacker=s.owner,damage=dmg,damage_type=DAMAGE_TYPE_MAGICAL})
   if valid(s.owner) and s.owner.Heal then s.owner:Heal(dmg,s.ability) end
  end
 end
 for i=#C.zones,1,-1 do
  local z=C.zones[i]
  local inside=false
  local insideNow={}
  if valid(z.owner) then
   if z.blood and z.ends and t>=z.ends then
    if pm then
     local ex=effect("bloodExplode",z.pos)
     pm:SetParticleControl(ex,1,Vector(z.r,z.r,z.r))
     -- Match parent bloodseeker_bloodritual_ring.vpcf (CPs [1,3,60,61,62]).
     pm:SetParticleControl(ex,3,z.pos)
     pm:ReleaseParticleIndex(ex)
    end
    if EmitSoundOnLocationWithCaster then EmitSoundOnLocationWithCaster(z.pos,"hero_bloodseeker.bloodRite.silence",z.owner) end
   end
   for _,h in pairs(team) do
    if valid(h) and (h:GetAbsOrigin()-z.pos):Length2D()<=z.r then
     inside=true
     if not z.blood then
      insideNow[h]=true
      z.slowedHeroes[h]=true
      h:AddNewModifier(z.owner,nil,"modifier_wc_calling_slow",{duration=.35})
     elseif z.ends and t>=z.ends then
      strike(z,h)
      if not z.owner or z.owner:IsNull() then break end
     end
    end
   end
   if not z.blood then
    for h in pairs(z.slowedHeroes) do
     if not insideNow[h] then
      removeMod(h,"modifier_wc_calling_slow",z.owner)
      z.slowedHeroes[h]=nil
     end
    end
    local dtTick=math.max(0,t-(z.last or t))
    if inside then
     -- §2.2: Single-hero presence extends lifetime up to maxEnds (10.0s); multi-hero never multiplies!
     z.heroActiveTime=(z.heroActiveTime or 0)+dtTick
     local maxEnds=z.maxEnds or (z.at+cfg.duration)
     z.ends=math.min(maxEnds,z.at+cfg.minDuration+z.heroActiveTime)
     z.emptySince=nil
     z.shrinking=false
    elseif not z.emptySince then
     z.emptySince=t
     z.shrinking=false
    end
   end
  end
  if not valid(z.owner) or (z.ends and t>=z.ends) or (z.maxEnds and t>=z.maxEnds) then
   clean(z)
   table.remove(C.zones,i)
  elseif not z.blood then
   local dt=math.max(0,t-(z.last or t))
   local maxR=callingMaxRadius()
   local age=math.min(cfg.duration,math.max(0,t-z.at))
   -- §2.2: Smooth radius growth +150/s from 500 -> 2000; NO shrinking on hero exit!
   z.r=math.min(maxR,cfg.radius+cfg.growth*age)
   z.shrinking=false
   z.last=t
   if C.onZoneChange and (math.abs(z.r-(z.lastSyncR or 0))>=12 or z.r==maxR) then
    z.lastSyncR=z.r
    pcall(C.onZoneChange,"updated",z)
   end
   pm:SetParticleControl(z.fx,1,Vector(z.r,z.r,z.r))
   if z.indicatorFx then pm:SetParticleControl(z.indicatorFx,1,Vector(z.r,z.r,z.r)) end
   -- §2.2: +1 spirit per second from 4 -> 14, uniformly redistributed along circumference.
   local n=math.max(cfg.spirits,math.min(cfg.maxSpirits,cfg.spirits+math.floor(age*(cfg.spiritGrowthPerSec or 1.0)+1e-6)))
   while #z.spirits>n do
    local old=table.remove(z.spirits)
    if not old.hidden then remove(old.fx) remove(old.trail) old.fx=nil old.trail=nil old.hidden=true end
   end
   local baseAngle=(t-z.at)*cfg.speed
   z.baseAngle=baseAngle
   for j=1,n do
    local e=z.spirits[j]
    local targetPhase=(j-1)*(math.pi*2/n)
    if not e then
     local spawnAng=baseAngle+targetPhase
     local spawnPos=GetGroundPosition(z.pos+Vector(math.cos(spawnAng),math.sin(spawnAng),0)*z.r,nil)
     local spawnFwd=Vector(-math.sin(spawnAng),math.cos(spawnAng),0)
     local sfx=effect("spirit",spawnPos)
     local tfx=effect("trail",spawnPos)
     -- Patch-7052 muerta_calling_trail.vpcf binds CP1 = C_OP_DistanceToTransform; anchor to zone center.
     pm:SetParticleControl(tfx,1,z.pos)
     pm:SetParticleControlForward(sfx,0,spawnFwd)
     pm:SetParticleControlForward(tfx,0,spawnFwd)
     e={fx=sfx,trail=tfx,phase=targetPhase,angle=spawnAng,delay=0,clock=t,prev=spawnPos}
     z.spirits[j]=e
    else
     local diff=angDiff(targetPhase,e.phase or targetPhase)
     local maxStep=(cfg.phaseBlendSpeed or 2.5)*dt
     if math.abs(diff)<=maxStep then
      e.phase=targetPhase
     else
      e.phase=(e.phase or targetPhase)+(diff>0 and maxStep or -maxStep)
     end
    end
    local approxPos=GetGroundPosition(z.pos+Vector(math.cos(baseAngle+e.phase),math.sin(baseAngle+e.phase),0)*z.r,nil)
    local prev=e.prev or approxPos
    local rate=require("winter.roster").timeRate(prev,t)
    e.delay=(e.delay or 0)+(t-(e.clock or t))*(1-rate) e.clock=t
    local a=baseAngle-e.delay*cfg.speed+e.phase
    e.angle=a
    local v=GetGroundPosition(z.pos+Vector(math.cos(a),math.sin(a),0)*z.r,nil)
    local f=Vector(-math.sin(a),math.cos(a),0)
    local target,source=require("winter.roster").redirect(e,prev,z.owner)
    if target then divert(e,prev,target,source) end
    e.prev=v
    if e.spent and not e.hidden then
     remove(e.fx) remove(e.trail) e.fx=nil e.trail=nil e.hidden=true
    end
    if not e.spent then
     if pm then
      if e.fx then pm:SetParticleControl(e.fx,0,v) pm:SetParticleControlForward(e.fx,0,f) end
      if e.trail then pm:SetParticleControl(e.trail,0,v) pm:SetParticleControl(e.trail,1,z.pos) pm:SetParticleControlForward(e.trail,0,f) end
     end
     if not target then for _,h in pairs(team) do
      if valid(h) and (z.hits[h] or 0)<=t and (h:GetAbsOrigin()-v):Length2D()<cfg.hit then
       strike(z,h)
       z.hits[h]=t+1
       if not z.owner or z.owner:IsNull() then break end
      end
     end end
    end
   end
  end
 end
end
function C.order(u,h,range,foes,team)
 local t=GameRules:GetGameTime()
 if u.wc=="alpha" then
  C.tickAlphaAura(u,foes)
 end
 if not u.captain or (u.wc~="blood" and u.wc~="prophet") then return false end
 if u:IsStunned() or u:IsSilenced() or u:IsChanneling() then return true end
 local blood=u.wc=="blood"
 if blood then
  local a=u:FindAbilityByName("bloodseeker_bloodrage")
  -- §2.1: Reusable on cooldown — self when <=50% HP, otherwise buff a nearby living Alpha while healthy.
  if a and a:IsFullyCastable() then
   local rageTarget=nil
   if u:GetHealthPercent()<=50 then
    rageTarget=u
   else
    local uPos=u.GetAbsOrigin and u:GetAbsOrigin() or {x=0,y=0,z=0}
    local bestD=cfg.bloodrageRange or 900
    for _,ally in ipairs(foes or {}) do
     if valid(ally) and ally.wc=="alpha" and ally~=u then
      local alreadyRaged=ally.HasModifier and ally:HasModifier("modifier_bloodseeker_bloodrage")
      if not alreadyRaged then
       local d=dist2DFlat(uPos,ally:GetAbsOrigin())
       if d<=bestD then bestD=d rageTarget=ally end
      end
     end
    end
   end
   if rageTarget then
    u:CastAbilityOnTarget(rageTarget,a,-1)
    u:EmitSound("hero_bloodseeker.bloodRage")
    return true
   end
  end
 else
  local hasSiphon=false
  for _,s in ipairs(C.siphons) do if s.owner==u then hasSiphon=true break end end
  if not hasSiphon and range<cfg.siphonRange and t>=(u.nextSiphon or 0) and valid(h) then
   startSiphon(u,h,t)
   return true
  end
 end
 if t>=u.nextSpell then
  if blood then
   local riteTarget=C.pickBloodRiteTarget(u,h,team,t)
   if riteTarget then
    zone(u,riteTarget,t)
    u.nextSpell=t+cfg.period
   else
    -- Soft anti-stack backoff when all moving targets already have an overlapping Blood Rite telegraph
    u.nextSpell=t+1.5
   end
  else
   zone(u,h,t)
   u.nextSpell=t+cfg.period
  end
 end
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
 local a=u.FindAbilityByName and u:FindAbilityByName(blood and "bloodseeker_bloodrage" or "death_prophet_spirit_siphon") or nil
 if blood then
  if not a then return false,"Способность не найдена" end
  if a:GetLevel()==0 then a:SetLevel(1) end
  a:EndCooldown()
  if a.RefreshCharges then pcall(a.RefreshCharges,a) end
  u:CastAbilityOnTarget(u,a,-1)
  u.raged=true u:EmitSound("hero_bloodseeker.bloodRage")
  return true,"Применено: "..a:GetAbilityName()
 end
 if not valid(target) then return false,"Нет живой цели для способности" end
 if a then
  if a:GetLevel()==0 then a:SetLevel(1) end
  a:EndCooldown()
  if a.RefreshCharges then pcall(a.RefreshCharges,a) end
 end
 startSiphon(u,target,GameRules:GetGameTime())
 return true,"Применено: death_prophet_spirit_siphon"
end
return C
