local X=require("winter.pack_common")
local C=require("winter.roster_cfg")
X.fx.steal="particles/units/heroes/hero_rubick/rubick_spell_steal.vpcf"
X.fx.liftGround="particles/units/heroes/hero_rubick/rubick_telekinesis_ground.vpcf"
X.fx.liftThrow="particles/units/heroes/hero_rubick/rubick_telekinesis_throw.vpcf"
X.fx.oilFire="particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire.vpcf"
X.fx.oilFireB="particles/units/heroes/hero_batrider/batrider_firefly_path_groundfire_b.vpcf"
X.fx.magnetBolt="particles/units/heroes/hero_sven/sven_spell_storm_bolt.vpcf"
X.fx.spinBlur="particles/units/heroes/hero_juggernaut/juggernaut_blade_fury_blur.vpcf"
X.fx.lift="particles/units/heroes/hero_rubick/rubick_telekinesis.vpcf"
X.fx.fade="particles/units/heroes/hero_rubick/rubick_fade_bolt.vpcf"
X.fx.orb4="particles/units/heroes/hero_puck/puck_illusory_orb.vpcf"
X.fx.rift="particles/units/heroes/hero_puck/puck_waning_rift.vpcf"
X.fx.dome="particles/units/heroes/hero_arc_warden/arc_warden_magnetic.vpcf"
X.fx.coil="particles/units/heroes/hero_puck/puck_dreamcoil.vpcf"
X.fx.rope="particles/units/heroes/hero_puck/puck_dreamcoil_tether.vpcf"
X.fx.link="particles/units/heroes/hero_wisp/wisp_tether.vpcf"
X.fx.mini="particles/units/heroes/hero_batrider/batrider_flamebreak.vpcf"
X.fx.fire5="particles/units/heroes/hero_batrider/batrider_firefly.vpcf"
X.fx.oil="particles/units/heroes/hero_batrider/batrider_stickynapalm_impact.vpcf"
X.fx.psi="particles/units/heroes/hero_templar_assassin/templar_assassin_psi_blade.vpcf"
X.fx.pen7="particles/units/heroes/hero_chen/chen_penitence_proj.vpcf"
X.fx.penhit="particles/units/heroes/hero_chen/chen_penitence_proj_hit.vpcf"
X.fx.walk7="particles/units/heroes/hero_faceless_void/faceless_void_time_walk.vpcf"
X.fx.zone7="particles/units/heroes/hero_faceless_void/faceless_void_chronocube.vpcf"
X.fx.roll8="particles/units/heroes/hero_earth_spirit/espirit_rollingboulder.vpcf"
X.fx.wave8="particles/units/heroes/hero_earth_spirit/espirit_magnetize_pulse.vpcf"
X.fx.form8="particles/units/heroes/hero_earth_spirit/espirit_rollingboulder_form.vpcf"
X.fx.mark8="particles/units/heroes/hero_earth_spirit/espirit_magnetize_target.vpcf"
X.fx.gripPull="particles/units/heroes/hero_earth_spirit/espirit_geomagentic_grip_target.vpcf"
X.fx.gripCaster="particles/units/heroes/hero_earth_spirit/espirit_geomagentic_grip_caster.vpcf"
X.fx.gripAlly="particles/units/heroes/hero_arc_warden/arc_warden_magnetic.vpcf"
X.models.shell8="models/particle/cracked_boulder.vmdl"
X.models.statue8="models/heroes/earth_spirit/stonesummon.vmdl"
X.fx.sap9="particles/units/heroes/hero_bane/bane_sap.vpcf"
X.fx.sleep9="particles/units/heroes/hero_bane/bane_nightmare.vpcf"
X.fx.grip9="particles/units/heroes/hero_bane/bane_fiends_grip.vpcf"
X.fx.arrow9="particles/units/heroes/hero_bane/bane_projectile.vpcf"
X.fx.weak9="particles/units/heroes/hero_bane/bane_enfeeble.vpcf"
X.fx.brewpop="particles/units/heroes/hero_brewmaster/brewmaster_barrel_of_ale_glow.vpcf"
X.fx.wordfx="particles/units/heroes/hero_silencer/silencer_last_word.vpcf"
X.fx.wordhit="particles/units/heroes/hero_silencer/silencer_last_word_dmg.vpcf"
X.fx.orbLinear="particles/units/heroes/hero_puck/puck_illusory_orb_linear_projectile.vpcf"
X.fx.orbBall="particles/units/heroes/hero_puck/puck_illusory_orb_sphere.vpcf"
X.fx.liftStart="particles/units/heroes/hero_rubick/rubick_telekinesis_lift.vpcf"
X.fx.liftHold="particles/units/heroes/hero_rubick/rubick_telekinesis_debuff.vpcf"
X.fx.liftEnd="particles/units/heroes/hero_rubick/rubick_telekinesis_land.vpcf"
X.models.molotov="models/heroes/batrider/batrider_molotov.vmdl"
X.fx.pitch="particles/units/heroes/hero_batrider/batrider_flamebreak_dummy.vpcf"
X.fx.pitchTrail="particles/units/heroes/hero_batrider/batrider_flamebreak.vpcf"
X.fx.oilSmoke="particles/units/heroes/hero_batrider/batrider_stickynapalm_smoke.vpcf"
X.fx.ropeBat="particles/units/heroes/hero_batrider/batrider_flaming_lasso.vpcf"
X.fx.blastBat="particles/units/heroes/hero_batrider/batrider_flamebreak_explosion.vpcf"
X.fx.calldownMarker="particles/units/heroes/hero_gyrocopter/gyro_calldown_marker.vpcf"
-- Registry shared by spell and modifier scripts.
local R={config=require("winter.more_cfg"),X=X,C=C,domes={},modules={},spells={},mods={}}
function R.mod(name,props,state)
 local k="modifier_wc_"..name
 local b=class({}) _G[k]=b
 table.insert(R.mods,k)
 function b:IsPurgable() return false end
 function b:DeclareFunctions() return props or {} end
 function b:CheckState() return state or {} end
 return b
end
function R.buff(h,u,key,d,a)
 return u:AddNewModifier(h,a,"modifier_wc_"..key,{duration=d})
end
function R.val(a,k,f)
 local n=a:GetSpecialValueFor(k)
 return n>0 and n or f
end
function R.foes(h,p,r,fn)
 for _,u in ipairs(X.all(h,p,r)) do if u.winterFoe and not u.wcInside then fn(u) end end
end
function R.allies(h,p,r,fn)
 for _,u in ipairs(X.all(h,p,r,true)) do if u:IsRealHero() and not u:IsIllusion() and u:GetTeamNumber()==h:GetTeamNumber() then fn(u) end end
end
function R.line(key,p,q)
 local id=X.particle(key,p)
 ParticleManager:SetParticleControl(id,1,q)
 return id
end
function R.flash(h,key,p,q)
 local id=R.line(key,p,q)
 X.timer(h,.35,function() end,function() X.cut(id) end)
end
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or type(pid)~="number" or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 return (okV and type(val)=="number") and val or 0
end
function R.skill(key,base,cast,custom)
 local cl=class({})
 _G["wc_"..key]=cl
 R.spells[key]=base
 local function orig(a)
  local c=a and a.GetCaster and a:GetCaster()
  if not c or (c.IsNull and c:IsNull()) or not c.FindAbilityByName then return nil end
  return c:FindAbilityByName(base)
 end
 local function baseNum(a,method,arg1,arg2)
  local bc=a and a.BaseClass
  if bc and type(bc[method])=="function" then
   local v
   if method=="GetCastRange" then v=bc[method](a,arg1,arg2) else v=bc[method](a,arg1) end
   if type(v)=="number" then return v end
  end
  return 0
 end
 local function origNum(a,method,arg1,arg2)
  if not IsServer or IsServer() then
   local o=orig(a)
   if o and type(o[method])=="function" then
    local v
    if method=="GetCastRange" then v=o[method](o,arg1,arg2) else v=o[method](o,arg1) end
    if type(v)=="number" then return v end
   end
  end
  return baseNum(a,method,arg1,arg2)
 end
 if key=="rotate" or key=="phase" or key=="clap" then
  function cl:GetCooldown(i) return origNum(self,"GetCooldown",i) end
  function cl:GetManaCost(i) return origNum(self,"GetManaCost",i) end
 elseif not custom then
  function cl:GetCooldown(i) return origNum(self,"GetCooldown",i) end
  function cl:GetManaCost(i) return origNum(self,"GetManaCost",i) end
  function cl:GetCastRange(p,u) return origNum(self,"GetCastRange",p,u) end
 end
 if key=="sap" or key=="gripboss" then
  local function numbers(a)
   local h=a and a.GetCaster and a:GetCaster()
   if not h or (h.IsNull and h:IsNull()) or not h.FindModifierByName then return nil end
   local b=h:FindModifierByName("modifier_wc_symmetry")
   if b and (not b.IsNull or not b:IsNull()) and b.GetStackCount and b:GetStackCount()>0 and R.symCalc then return R.symCalc(b:GetStackCount()) end
  end
  function cl:GetCooldown(i)
   local n=numbers(self)
   if n then return key=="sap" and n.cd or n.ult end
   return origNum(self,"GetCooldown",i)
  end
  function cl:GetManaCost(i)
   local n=numbers(self)
   if n then return n.cost end
   return origNum(self,"GetManaCost",i)
  end
  function cl:GetCastRange(p,u)
   local n=numbers(self)
   if n then
    local h=self and self.GetCaster and self:GetCaster()
    local bonus=(h and (not h.IsNull or not h:IsNull()) and type(h.GetCastRangeBonus)=="function" and h:GetCastRangeBonus()) or 0
    return n.cast-bonus
   end
   return origNum(self,"GetCastRange",p,u)
  end
 end
 local function fire(a)
  local h=a:GetCaster()
  local m=h:FindModifierByName("modifier_winter_gifts")
  if not m then return end
  X.log("ROSTER_CAST",h,a:GetCursorTarget(),key,a:GetCursorPosition())
  cast(m,a,orig(a),h,a:GetCursorTarget(),a:GetCursorPosition())
 end
 if custom=="toggle" then cl.OnToggle=fire else cl.OnSpellStart=fire end
 return cl
end
function R.swap(m,key,on)
 local h=m.h local base=key=="shiftcoil" and "wc_anchor" or R.spells[key]
 local o=h:FindAbilityByName(base)
 if not o then return end
 m.switch=m.switch or {}
 local a=h:FindAbilityByName("wc_"..key)
 if (m.switch[key] or false)==on then return a end
 if not a then a=h:AddAbility("wc_"..key) end
 if not a then return end
 local cd=(on and o or a):GetCooldownTimeRemaining()
 if on then a:SetLevel(math.max(1,o:GetLevel())) end
 if not on and (key=="charge" or key=="fire") and a:GetToggleState() then a:ToggleAbility() end
 h:SwapAbilities(base,"wc_"..key,not on,on)
 o:SetHidden(on) a:SetHidden(not on)
 if key~="shiftcoil" and key~="jaunt" and key~="inward" and key~="outward" and cd>0 then (on and a or o):StartCooldown(cd) end
 m.switch[key]=on
 return a
end
function R.call(m,method,e)
 local t=R.modules[m.kind]
 if t and t[method] then return t[method](m,e,m.h,m.on) end
end
function R.block(e)
 if not e then return false end
 local src,dst=e.entindex_source_const,e.entindex_target_const
 if not src or not dst or src<=0 or dst<=0 then return false end
 for i=#R.domes,1,-1 do
  local b=R.domes[i]
  if b.t<X.now() or b.epoch~=X.epoch or not X.valid(b.h) or b.h.wcGone then table.remove(R.domes,i)
  else
   local h,u=EntIndexToHScript(src),EntIndexToHScript(dst)
   if X.valid(h) and X.live(u) and u:IsRealHero() and h:GetTeamNumber()~=u:GetTeamNumber() and u:GetTeamNumber()==b.h:GetTeamNumber() and (u:GetAbsOrigin()-b.p):Length2D()<=b.r and (h:GetAbsOrigin()-b.p):Length2D()>b.r then
    local restorePct=C.restore+sfStat(b.h,"puck_15")
    u:Heal(u:GetMaxHealth()*restorePct/100,b.a) u:GiveMana(u:GetMaxMana()*restorePct/100)
    X.pop("healJ",nil,nil,u) X.log("DOME",h,u) return true
   end
  end
 end
 return false
end
-- Unified TrackingProjectileFilter handler dispatching Puck G2 (R.block) and Earth Spirit G3 (R.intercept).
-- Note: winter/trace.lua already registers mode:SetTrackingProjectileFilter calling R.block & R.intercept directly;
-- avoid registering a second competing filter that would double-fire or clobber trace.lua probe logs.
function R.onTrackingProjectile(k)
 if not k then return true end
 if R.block(k) then return false end
 if type(R.intercept)=="function" then
  local ok,handled=pcall(R.intercept,k)
  if ok and handled then return false end
 end
 return true
end
function R.init(s)
 R.stoneListener()
 R.game=s
 ListenToGameEvent("npc_spawned",function(e)
  local u=EntIndexToHScript(e.entindex)
  if X.valid(u) and u.GetUnitName then require("winter.waves").observe(u) end
  if X.valid(u) and u.GetUnitName and u:GetUnitName()=="npc_dota_templar_assassin_psionic_trap" then R.traps[u]=true end
 end,nil)
 for _,k in ipairs(R.mods) do LinkLuaModifier(k,"wc_roster",LUA_MODIFIER_MOTION_NONE) end
end
require("winter.lab").init(R)
require("winter.synthesis").init(R)
require("winter.mages")(R)
require("winter.support")(R)
require("winter.assassin")(R)
require("winter.chen")(R)
require("winter.faceless_void")(R)
require("winter.earth_spirit")(R)
require("winter.bane")(R)
require("winter.momentum")(R)
require("winter.companions")(R)
require("winter.modes")(R)
if R.modules.silencer then
 local S=R.modules.silencer
 if type(S.healCurseAlly)=="function" then
  local origHeal=S.healCurseAlly
  S.healCurseAlly=function(h,v,a,dt)
   local amt=origHeal(h,v,a,dt)
   if amt and amt>0 and dt and dt>0 and X.live(v) then
    local bonus=sfStat(h,"silencer_1")*dt
    if bonus>0 then
     local ab=a
     if not X.valid(ab) and X.valid(h) then
      ab=h:FindAbilityByName("silencer_curse_of_the_silent") or h:FindAbilityByName("silencer_arcane_curse")
     end
     v:Heal(bonus,ab)
     amt=amt+bonus
    end
   end
   return amt
  end
 end
 if type(S.land)=="function" then
  local BossImmunity=require("winter.boss_immunity")
  local cfg=require("winter.complex_cfg")
  S.land=function(m,e,h,on)
   if not m or not e or e.attacker~=h or not e.target or not e.target.winterFoe then return end
   local a=X.valid(h) and h.FindAbilityByName and h:FindAbilityByName("silencer_glaives_of_wisdom") or nil
   if not a then return end
   if not m.vow or not on or on[2]~=1 then
    local bonusPct=sfStat(h,"silencer_5")
    if bonusPct>0 and (a.GetLevel and (a:GetLevel() or 0)>0) and X.live(e.target) and not (e.target.IsMagicImmune and e.target:IsMagicImmune()) then
     local autoOn=a.GetAutoCastState and a:GetAutoCastState()
     local activeOrb=h.GetCurrentActiveAbility and h:GetCurrentActiveAbility()==a
     if autoOn or activeOrb then
      local intl=(h.GetIntellect and select(2,pcall(h.GetIntellect,h,false))) or 0
      if type(intl)=="number" and intl>0 then
       local noProcFlags=(rawget(_G,"DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION") or 0)+(rawget(_G,"DOTA_DAMAGE_FLAG_REFLECTION") or 0)
       pcall(ApplyDamage,{victim=e.target,attacker=h,ability=a,damage_type=DAMAGE_TYPE_PURE,damage=intl*bonusPct/100,damage_flags=noProcFlags})
      end
     end
    end
    return
   end
   local intPct=(a:GetSpecialValueFor("intellect_damage_pct") or 0)+sfStat(h,"silencer_5")
   local bounceRange=a:GetSpecialValueFor("bounce_range") or 0
   local bounceCount=a:GetSpecialValueFor("bounce_count") or 0
   local seen={}
   local function hit(u,left)
    if not X.live(u) or not X.live(h) then return end
    seen[u]=true
    if not BossImmunity.isBoss(u) then u:AddNewModifier(h,a,"modifier_winter_mute",{duration=cfg.silence.localTime}) end
    X.pop("wordhit",nil,nil,u)
    local intl=(h.GetIntellect and select(2,pcall(h.GetIntellect,h,false))) or 0
    if type(intl)~="number" then intl=0 end
    ApplyDamage({victim=u,attacker=h,ability=a,damage_type=DAMAGE_TYPE_PURE,damage=intl*intPct/100})
    if left>0 and bounceRange>0 then
     for _,w in ipairs(X.all(h,u:GetAbsOrigin(),bounceRange)) do if w.winterFoe and not seen[w] then
      R.flash(h,"fade",u:GetAbsOrigin(),w:GetAbsOrigin())
      X.timer(h,.16,function() hit(w,left-1) end) break
     end end
    end
   end
   hit(e.target,bounceCount)
  end
 end
end
R.modules.techies=require("winter.waves")
return R
