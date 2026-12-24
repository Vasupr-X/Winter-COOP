return function(R)
local X,C=R.X,R.C
local IoR7=require("winter.io_r7")
local B,I,F={},{},{}
R.modules.brewmaster=B R.modules.wisp=I R.modules.batrider=F
local hidden=R.mod("element",nil,{[MODIFIER_STATE_OUT_OF_GAME]=true,[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_UNSELECTABLE]=true})
local drunk=R.mod("drunk",{MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
-- R7 §17.3.16: 10% incoming damage reduction (replaces cancelled 50% DR!)
function drunk:GetModifierIncomingDamage_Percentage() return -10 end
function drunk:GetModifierMoveSpeedBonus_Percentage() return self:GetStackCount()-C.variance end
local used={}
-- R7 §17.3.16: Thunder Clap launches nearby enemies upward like Walrus Punch & knocks Brewmaster backward!
R.skill("clap","brewmaster_thunder_clap",function(m,a,o,h,u,p)
 o:OnSpellStart()
 local origin=h:GetAbsOrigin()
 local radius=math.max(400,o:GetSpecialValueFor("radius") or 400)
 h:EmitSound("Hero_Tusk.WalrusPunch.Target")
 for _,v in ipairs(X.all(h,origin,radius)) do
  if v.winterFoe and not v.boss and X.live(v) then
   local vp=v:GetAbsOrigin()
   X.arc(h,a,v,vp,0.75,380,function() end)
  end
 end
 local backDir=-h:GetForwardVector() backDir.z=0
 if backDir:Length2D()>0.1 then
  local backPos=X.safe(h,origin,origin+backDir:Normalized()*280)
  X.arc(h,a,h,backPos,0.34,110,function() end)
 end
end,true)
local clock=R.mod("brewclock")
function clock:GetTexture() return "brewmaster_cinder_brew" end
local function available(u)
 if not X.live(u) or u:HasModifier("modifier_wc_element") then return false end
 for _,k in ipairs({"earth","storm","fire","void"}) do if not used[k] then return true end end
 return false
end
local element=R.skill("element","brewmaster_primal_split",function(m,a,o,h,u)
 local options={}
 for _,k in ipairs({"earth","storm","fire","void"}) do if not used[k] then table.insert(options,k) end end
 local function refund()
  a:RefundManaCost() a:EndCooldown()
  a:SetCurrentAbilityCharges(math.min(4,a:GetCurrentAbilityCharges()+1))
 end
 if not available(u) then refund() return end
 local k=options[RandomInt(1,#options)]
 local b=CreateUnitByName("npc_dota_brewmaster_"..k.."_"..math.min(3,a:GetLevel()),u:GetAbsOrigin(),true,u,u,u:GetTeamNumber())
 if not b then refund() return end
 for i=0,5 do
  local ab=b:GetAbilityByIndex(i)
  if ab and ab:GetLevel()==0 then ab:SetLevel(1) end
 end
 local id=u:GetPlayerOwnerID()
 if id<0 and u.wcPartner then id=h:GetPlayerOwnerID() end
 if id>=0 then b:SetOwner(u) b:SetControllableByPlayer(id,true) end
 used[k]=b
 local hp=u:GetHealth() local q=u:GetAbsOrigin()
 local lock=R.buff(h,u,"element",C.split+.3,a)
 if not lock then used[k]=nil X.remove(b) refund() return end
 local t=X.now()+C.split
 local killed=false
 X.timer(h,0,function()
  if not X.live(b) then killed=true return end
  if not X.live(u) or u.wcGone or not X.valid(lock) or X.now()>=t then return end
  q=b:GetAbsOrigin() u:SetAbsOrigin(q)
  return .04
 end,function()
  used[k]=nil X.remove(b)
  if X.valid(u) then
   u:RemoveNoDraw() require("winter.wardrobe").hide(u,false)
   X.release(u,lock)
   if X.live(u) then u:SetHealth(math.max(1,math.min(u:GetMaxHealth(),math.floor(hp*(killed and 1-C.penalty or 1))))) end
   X.log("SPLIT_END",h,u,k,hp,killed,u:GetHealth())
  end
 end)
 u:AddNoDraw() require("winter.wardrobe").hide(u,true)
 X.log("SPLIT",h,u,k,hp)
end,true)
function element:CastFilterResultTarget(u)
 if not u:IsRealHero() or u:GetTeamNumber()~=self:GetCaster():GetTeamNumber() or (IsServer() and not available(u)) then return UF_FAIL_CUSTOM end
 return UF_SUCCESS
end
function element:GetCustomCastErrorTarget() return "Нет свободной стихии или цель недоступна" end
function element:OnAbilityPhaseStart() return available(self:GetCursorTarget()) end
function B.sync(m,e,h,on)
 local stance=h:FindAbilityByName("brewmaster_drunken_brawler")
 if stance then stance:SetActivated(on[3]~=1) end
 if on[2]==0 then m.brewAt=nil h:RemoveModifierByName("modifier_wc_brewclock") end
 R.swap(m,"clap",on[1]==1) R.swap(m,"element",on[4]==1)
end
-- R7 §17.3.16: Sequential Spirit Shells on lethal damage (Earth 75% -> Fire 50% -> Storm 25%; Scepter adds Void 5% HP / 50% evasion / 75% DR)
B.SHELL_ORDER = {
 { key = "earth", hpPct = 0.75 },
 { key = "fire", hpPct = 0.50 },
 { key = "storm", hpPct = 0.25 },
 { key = "void", hpPct = 0.05, scepterOnly = true, evasion = 50, dr = 75 },
}

-- R7 §17.3.16: New Brewmaster Innate (Delayed Damage: 30% over 5s, Shard -> 50% over 5s [П])
function B.computeDelayedDamage(rawDamage, hasShard)
 local frac = hasShard and 0.50 or 0.30
 return rawDamage * (1 - frac), rawDamage * frac, 5.0
end

function B.getShellSequence(hasScepter)
 local out = {}
 for _, s in ipairs(B.SHELL_ORDER) do
  if not s.scepterOnly or hasScepter then out[#out + 1] = s end
 end
 return out
end

function B.hurt(m,e,h,on)
 if e.unit~=h or not X.live(h) or e.damage<=0 or m.staggerTick then return end
 -- Innate delayed damage stagger (30% or 50% with Shard over 5s)
 local immediate,delayed,dur=B.computeDelayedDamage(e.damage,h:HasModifier("modifier_item_aghanims_shard"))
 if delayed>1 then
  h:SetHealth(math.min(h:GetMaxHealth(),h:GetHealth()+delayed))
  local ticks=5
  local perTick=delayed/ticks
  X.timer(h,1.0,function()
   if not X.live(h) or ticks<=0 then return end
   ticks=ticks-1
   m.staggerTick=true
   ApplyDamage({victim=h,attacker=e.attacker or h,damage=perTick,damage_type=DAMAGE_TYPE_PURE,damage_flags=DOTA_DAMAGE_FLAG_NON_LETHAL})
   m.staggerTick=nil
   if ticks>0 then return 1.0 end
  end)
 end
end

function B.tick(m,e,h,on)
 if on[3]==0 then h:RemoveModifierByName("modifier_wc_drunk") return end
 if not h:IsAlive() or X.now()<(m.sleepCheck or -1) then return end
 m.sleepCheck=X.now()+C.check
 R.buff(h,h,"drunk",C.check+.5):SetStackCount(RandomInt(0,C.variance*2))
 -- R7 §17.3.16: Replace cancelled random sleep with gentle Drunken Stagger (20-45 deg deviation, 0.4-0.8s [П], NO stun!)
 if h:IsMoving() and RollPercentage(22) then
  local fwd=h:GetForwardVector() fwd.z=0
  if fwd:Length2D()>0.1 then
   local deg=RandomFloat(20,45)*(RandomInt(0,1)==0 and 1 or -1)
   local rad=math.rad(deg)
   local dev=Vector(fwd.x*math.cos(rad)-fwd.y*math.sin(rad),fwd.x*math.sin(rad)+fwd.y*math.cos(rad),0):Normalized()
   local stepPos=X.safe(h,h:GetAbsOrigin(),h:GetAbsOrigin()+dev*160)
   h:MoveToPosition(stepPos)
  end
 end
end
local tipsy=R.mod("tipsy",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
function tipsy:GetModifierMoveSpeedBonus_Percentage() return C.variance*math.sin(self:GetElapsedTime()*4) end
function B.start(m,e,h,on)
 if on[3]~=1 or m.double then return end
 m.roll=RandomInt(1,7)
 if not RollPercentage(10) then return end
 local pool={}
 R.allies(h,h:GetAbsOrigin(),h:Script_GetAttackRange(),function(v) if v~=h then pool[#pool+1]=v end end)
 if #pool>0 then m.mistake=pool[RandomInt(1,#pool)] end
end
-- R7 §17.3.16: Distinct hit sounds for all 7 Drunken Brawler attack rolls (no cacophony)
local BREW_SOUNDS={
 [1]="Hero_Hoodwink.AcornShot.Target", -- weak hit
 [2]="Hero_Brewmaster.Attack", -- normal
 [3]="Hero_Brewmaster.Brawler.Crit", -- lucky crit
 [4]="Hero_MonkeyKing.Strike.Impact", -- wide cleave
 [5]="Hero_Slardar.Bash", -- stun
 [6]="Hero_Spirit_Breaker.GreaterBash", -- knockback
 [7]="Hero_Brewmaster.Attack", -- double hit
}
function B.land(m,e,h,on)
 if on[3]~=1 or e.attacker~=h or not e.target or m.double then return end
 local u=e.target local a=h:FindAbilityByName("brewmaster_drunken_brawler")
 local n=e.damage or 0
 if BREW_SOUNDS[m.roll] then u:EmitSound(BREW_SOUNDS[m.roll]) end
 if X.live(m.mistake) then
  u=m.mistake n=h:GetAverageTrueAttackDamage(u)*({.5,1,1.5,2,1.1,1.2,.75})[m.roll]
  X.hurt(h,a,u,n,true)
 end
 m.mistake=nil
 if m.roll==4 then
  for _,v in ipairs(X.all(h,u:GetAbsOrigin(),C.splash)) do if v~=u and v.winterFoe then X.hurt(h,a,v,n,true) end end
 elseif m.roll==5 then u:AddNewModifier(h,a,"modifier_stunned",{duration=.8})
 elseif m.roll==6 and not u.boss then
  local p=h:GetAbsOrigin()
  u:AddNewModifier(h,a,"modifier_knockback",{duration=.3,knockback_duration=.3,knockback_distance=240,knockback_height=60,center_x=p.x,center_y=p.y,center_z=p.z})
 elseif m.roll==7 and X.live(u) then
  m.double=true
  if u.winterFoe then h:PerformAttack(u,true,true,true,false,false,false,true) else X.hurt(h,a,u,n,true) end
  m.double=nil
 end
end
-- R7 §17.3.17 Io (Confirmed Dec 24, 18:53 MSK):
-- Gift 1: Q Controllable Multi-Tether (up to 3 allies, toggle per ally, 150% split transfer)
-- Gift 2: W Big Orbital Spirit (cancelled growth removed)
-- Gift 3: Innate Equilibrium "Эмпатия" (70/30 damage & individual duration split, zero recursion; E Overcharge stays standard!)
-- Gift 4: R Relocate Portal Pair (A <-> B with shared winter/spatial.lua Tether length & exit lockout)
local io=R.mod("charge",{MODIFIER_EVENT_ON_HEALTH_GAINED,MODIFIER_EVENT_ON_MANA_GAINED,MODIFIER_EVENT_ON_TAKEDAMAGE})
function io:GetTexture() return "wisp_tether" end
local giving=false
local function transfer(b,e,hp)
 if not IsServer() or giving or e.unit~=b:GetParent() or not b.m then return end
 local links=b.m.links or {}
 local n=0 for v in pairs(links) do if X.live(v) then n=n+1 end end
 if n==0 then return end
 local share=IoR7.transferSharePerAlly(n)
 local amount=(e.gain or 0)*share
 if amount<=0 then return end
 giving=true
 local ok,msg=pcall(function()
  for v in pairs(links) do if X.live(v) then
   if hp then v:Heal(amount,b:GetAbility()) else v:GiveMana(amount) end
   X.log("TRANSFER",e.unit,v,hp,amount,share)
  end end
 end)
 giving=false
 if not ok then print("[WC] "..tostring(msg)) end
end
function io:OnHealthGained(e) transfer(self,e,true) end
function io:OnManaGained(e) transfer(self,e,false) end
function io:OnTakeDamage(e)
 if not IsServer() or IoR7.empathyGuard or not self.m or self.m.on[3]~=1 then return end
 local h=self:GetParent()
 if not X.live(h) or (e.damage or 0)<=1 then return end
 local links=self.m.links or {}
 local allyList={}
 for v in pairs(links) do if X.live(v) then allyList[#allyList+1]=v end end
 if #allyList==0 then return end
 local isIo=(e.unit==h)
 local isLinkedAlly=(not isIo and links[e.unit]~=nil)
 if not isIo and not isLinkedAlly then return end
 local split=IoR7.computeEmpathySplit(e.damage,isIo,isLinkedAlly and e.unit or nil,allyList)
 local origKeep=isIo and split.io or (split.allies[e.unit] or e.damage)
 local refund=math.max(0,e.damage-origKeep)
 IoR7.empathyGuard=true
 pcall(function()
  if refund>0 and X.live(e.unit) then
   e.unit:SetHealth(math.min(e.unit:GetMaxHealth(),e.unit:GetHealth()+refund))
  end
  if not isIo and split.io>0 and X.live(h) then
   ApplyDamage({victim=h,attacker=e.attacker or h,damage=split.io,damage_type=DAMAGE_TYPE_PURE,damage_flags=DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION+DOTA_DAMAGE_FLAG_HPLOSS})
  end
  for _,ally in ipairs(allyList) do
   if ally~=e.unit and (split.allies[ally] or 0)>0 and X.live(ally) then
    ApplyDamage({victim=ally,attacker=e.attacker or h,damage=split.allies[ally],damage_type=DAMAGE_TYPE_PURE,damage_flags=DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION+DOTA_DAMAGE_FLAG_HPLOSS})
   end
  end
 end)
 IoR7.empathyGuard=false
end
local spirit=R.mod("bigspirit",{MODIFIER_PROPERTY_MODEL_SCALE},{[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_DISARMED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true,[MODIFIER_STATE_FLYING_FOR_PATHING_PURPOSES_ONLY]=true})
function spirit:GetModifierModelScale() return 55 end
local function unlink(m,u)
 if m.links and m.links[u] then X.cut(m.links[u]) m.links[u]=nil end
 if m.linksExit and m.linksExit[u] then X.cut(m.linksExit[u]) m.linksExit[u]=nil end
end
-- R7 §17.3.17 Q Tether: controllable multi-links (cast on ally toggles link on/off, max 3 allies)
R.skill("link","wisp_tether",function(m,a,o,h,u)
 if not X.live(u) or u==h or u:GetTeamNumber()~=h:GetTeamNumber() then return end
 m.links=m.links or {} m.linksExit=m.linksExit or {}
 if m.links[u] then
  unlink(m,u)
  X.log("TETHER_BREAK",h,u)
  return
 end
 local cnt=0 for v in pairs(m.links) do if X.live(v) then cnt=cnt+1 else unlink(m,v) end end
 if cnt>=IoR7.CFG.maxLinks then return end
 m.links[u]=R.line("link",h:GetAbsOrigin(),u:GetAbsOrigin())
 h:EmitSound("Hero_Wisp.Tether")
 X.log("TETHER_ADD",h,u,cnt+1)
end,true)
R.skill("inward","wisp_spirits_in",function(m) m.rad=-1 end,true)
R.skill("outward","wisp_spirits_out",function(m) m.rad=1 end,true)
R.skill("rotate","wisp_spirits",function(m,a,o,h,u)
 if u==h or m.rotating then return end
 local life=R.val(o,"spirit_duration",15)
 local lock=R.buff(h,h,"bigspirit",life,a)
 local start=X.now() local ang=0 local r=300 local t=start local hits={}
 m.rotating=true m.rad=0
 local disabled={}
 for _,k in ipairs({"wc_move","wisp_relocate","wisp_overcharge"}) do
  local ab=h:FindAbilityByName(k)
  if ab and ab:IsActivated() then disabled[ab]=true ab:SetActivated(false) end
 end
 X.timer(h,0,function()
  if not X.live(h) or not X.live(u) or u.wcGone or not X.valid(lock) or m.on[2]==0 then return end
  local dt=X.now()-t t=X.now()
  ang=ang+dt*C.orbit r=math.max(130,math.min(700,r+dt*m.rad*220))
  local p=GetGroundPosition(u:GetAbsOrigin()+Vector(math.cos(ang),math.sin(ang),0)*r,h)
  h:SetAbsOrigin(p)
  R.foes(h,p,R.val(o,"hero_hit_radius",110)*1.35,function(v)
   if (hits[v] or -1)<t then
    hits[v]=t+C.collision X.pop("healJ",nil,nil,v)
    X.hurt(h,a,v,5*R.val(o,"hero_damage",100))
   end
  end)
  return .025
 end,function()
  m.rotating=nil
  for ab in pairs(disabled) do if X.valid(ab) and not ab:IsHidden() then ab:SetActivated(true) end end
  X.release(h,lock)
 end)
end)
-- R7 §17.3.17 R Relocate: Portal Pair (A <-> B) placed on ground using shared winter/spatial.lua!
R.skill("move","wisp_relocate",function(m,a,o,h,u,p)
 if not GridNav:IsTraversable(p) or GridNav:IsBlocked(p) then return end
 local ownerKey=h:entindex()
 local pair,err=IoR7.placePortal(ownerKey,{x=p.x,y=p.y,z=p.z},X.now())
 if not pair then return end
 if m.portalFxA then X.cut(m.portalFxA) m.portalFxA=nil end
 if m.portalFxB then X.cut(m.portalFxB) m.portalFxB=nil end
 if pair.a then m.portalFxA=X.particle("rift",Vector(pair.a.x,pair.a.y,pair.a.z),135) end
 if pair.b then m.portalFxB=X.particle("rift",Vector(pair.b.x,pair.b.y,pair.b.z),135) end
 h:EmitSound("Hero_Wisp.Relocate")
 X.log("IO_PORTAL",h,nil,pair.gen,pair.active)
end,true)
function I.sync(m,e,h,on)
 -- E Overcharge remains standard (Gift 3 is Innate Equilibrium "Эмпатия"!)
 R.swap(m,"link",on[1]==1)
 R.swap(m,"rotate",on[2]==1)
 R.swap(m,"charge",false)
 R.swap(m,"move",on[4]==1)
 for _,k in ipairs({"inward","outward"}) do
  local a=R.swap(m,k,on[2]==1)
  if a and on[2]==1 then a:SetActivated(m.rotating==true) end
 end
end
function I.tick(m,e,h,on)
 require("winter.wardrobe").refreshIo(h)
 local now=X.now()
 local tether=h:FindAbilityByName("wisp_tether")
 local range=tether and tether:GetCastRange(h:GetAbsOrigin(),nil) or 1000
 if range<=0 then range=1000 end
 m.links=m.links or {} m.linksExit=m.linksExit or {}
 local ownerKey=h:entindex()
 local pair=IoR7.activePortals[ownerKey]
 if pair and (now>=pair.expiresAt or on[4]==0 or not X.live(h)) then
  IoR7.clearPortals(ownerKey)
  if m.portalFxA then X.cut(m.portalFxA) m.portalFxA=nil end
  if m.portalFxB then X.cut(m.portalFxB) m.portalFxB=nil end
  pair=nil
 end
 -- Portal traversal check for allied heroes (with per-unit exit lockout & Greevil safety guard)
 if pair and pair.active then
  R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(ally)
   if X.live(ally) then
    local ap=ally:GetAbsOrigin()
    local latched=ally:HasModifier("modifier_wc_greevil_drag")
    local tp,dest=IoR7.stepUnitPortalCheck(pair,ally:entindex(),{x=ap.x,y=ap.y,z=ap.z},latched)
    if tp and dest then
     local gp=GetGroundPosition(Vector(dest.x,dest.y,dest.z),ally)
     FindClearSpaceForUnit(ally,gp,true)
     X.pop("rift",gp,120)
    end
   end
  end)
 end
 -- Portal-aware Tether length & dual-segment visuals (R7 §17.3.17: e.g. 300 + 400 = 700 stays linked!)
 local hp=h:GetAbsOrigin()
 for u,id in pairs(m.links) do
  local effDist,mode,pPair=IoR7.effectiveTetherDistance({x=hp.x,y=hp.y,z=hp.z},X.live(u) and u:GetAbsOrigin() or hp)
  if not X.live(h) or not X.live(u) or u.wcGone or on[1]==0 or effDist>range then
   unlink(m,u)
  else
   local up=u:GetAbsOrigin()
   if mode=="direct" or not pPair then
    if m.linksExit[u] then X.cut(m.linksExit[u]) m.linksExit[u]=nil end
    ParticleManager:SetParticleControl(id,0,hp+Vector(0,0,85))
    ParticleManager:SetParticleControl(id,1,up+Vector(0,0,85))
   else
    local entP=(mode=="a_to_b") and pPair.a or pPair.b
    local extP=(mode=="a_to_b") and pPair.b or pPair.a
    ParticleManager:SetParticleControl(id,0,hp+Vector(0,0,85))
    ParticleManager:SetParticleControl(id,1,Vector(entP.x,entP.y,entP.z+85))
    if not m.linksExit[u] then m.linksExit[u]=R.line("link",Vector(extP.x,extP.y,extP.z),up) end
    ParticleManager:SetParticleControl(m.linksExit[u],0,Vector(extP.x,extP.y,extP.z+85))
    ParticleManager:SetParticleControl(m.linksExit[u],1,up+Vector(0,0,85))
   end
  end
 end
 if not X.live(h) then return end
 if h:HasShard() and tether and now>=(m.tetherTick or -1) then
  local period=R.val(tether,"tick_rate",.5)
  m.tetherTick=now+period
  local seen={}
  for ally in pairs(m.links) do
   for _,enemy in ipairs(FindUnitsInLine(h:GetTeamNumber(),hp,ally:GetAbsOrigin(),nil,60,DOTA_UNIT_TARGET_TEAM_ENEMY,DOTA_UNIT_TARGET_BASIC+DOTA_UNIT_TARGET_HERO,0)) do
    if enemy.winterFoe and not seen[enemy] then
     seen[enemy]=true
     local dealt=ApplyDamage({victim=enemy,attacker=h,ability=tether,damage=period*R.val(tether,"damage",120),damage_type=DAMAGE_TYPE_MAGICAL})
     h:Heal(dealt*R.val(tether,"damage_to_heal",50)/100,tether)
    end
   end
  end
 end
 local b=h:FindModifierByName("modifier_wc_charge") or R.buff(h,h,"charge",-1,tether)
 if b then b.m=m end
end
function I.status(m)
 local cnt=0 for v in pairs(m.links or {}) do if X.live(v) then cnt=cnt+1 end end
 local pct=math.floor(IoR7.transferSharePerAlly(cnt)*100)
 return "Связи "..cnt.."/3 • Передача "..pct.."% • "..(m.on[3]==1 and "Эмпатия 70/30" or "Equilibrium")
end
local fire=R.mod("flightfire",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_SPELL_AMPLIFY_PERCENTAGE,MODIFIER_PROPERTY_IGNORE_MOVESPEED_LIMIT,MODIFIER_PROPERTY_MOVESPEED_LIMIT})
function fire:GetModifierMoveSpeedBonus_Percentage() return self:GetStackCount()*C.haste end
function fire:GetModifierSpellAmplify_Percentage() return self:GetStackCount()*C.amp end
function fire:GetModifierIgnoreMovespeedLimit() return 1 end
function fire:GetModifierMoveSpeed_Limit() return 900 end
local function ignite(m,p,r)
 for _,b in ipairs(m.oil or {}) do
  if not b.fire and (p-b.p):Length2D()<=r+b.r then
   b.fire=true b.fx=X.particle("oilFire",b.p,b.r)
   for i=1,6 do
    local ang=i*math.pi/3
    table.insert(b.flames,X.particle("oilFire",GetGroundPosition(b.p+Vector(math.cos(ang),math.sin(ang),0)*b.r*.58,m.h),b.r*.4))
   end
   ignite(m,b.p,b.r)
  end
 end
end
R.skill("fire","batrider_firefly",function(m,a,o,h)
 m.flying=a:GetToggleState()
 if m.flying then
  o:OnSpellStart()
  local b=h:FindModifierByName("modifier_batrider_firefly")
  if b then b:SetDuration(-1,true) end
  R.buff(h,h,"flightfire",-1,a) m.costAt=X.now()+1
 else
  h:RemoveModifierByName("modifier_wc_flightfire")
  h:RemoveModifierByName("modifier_batrider_firefly")
 end
end,"toggle")
function F.sync(m,e,h,on)
 if not m.air then R.swap(m,"fire",on[3]==1) R.swap(m,"airraid",on[2]==1) end
end
local function explode(m,h,a,p,small)
 local factor=small and .6 or 1
 local r=a:GetSpecialValueFor("explosion_radius")*factor
 X.pop("blastBat",p,r) ignite(m,p,r)
 EmitSoundOnLocationWithCaster(p,"Hero_Batrider.Flamebreak.Impact",h)
 R.foes(h,p,r,function(v)
  local pos=v:GetAbsOrigin()
  local dir=pos-p dir.z=0
  if dir:Length2D()<1 then dir=h:GetForwardVector() end
  X.hurt(h,a,v,a:GetSpecialValueFor("damage_impact")*factor)
  if X.live(v) then
   local life=a:GetSpecialValueFor("damage_duration")
   local dps=a:GetSpecialValueFor("damage_per_second")*factor
   local fire=X.particle("fire5",nil,nil,v)
   local ticks=0
   X.timer(h,1,function()
    if not X.live(v) then return end
    X.hurt(h,a,v,dps) ticks=ticks+1
    if ticks<life then return 1 end
   end,function() X.cut(fire) end)
   local q=X.safe(v,pos,pos+dir:Normalized()*a:GetSpecialValueFor("knockback_distance")*factor)
   X.arc(h,a,v,q,a:GetSpecialValueFor("knockback_duration"),a:GetSpecialValueFor("knockback_height"),function() end)
  end
 end)
 -- Legacy secondary bottles (F.children) cancelled per KB 3.19.2; aerial bombardment uses modes.lua salvo.
end
local function fling(m,h,a,u,d,speed)
 local p=u:GetAbsOrigin()
 X.arc(h,a,u,X.safe(u,p,p+d*(C.throw+speed*.11)),.68,260,function(pos)
  local spell=h:FindAbilityByName("batrider_flamebreak")
  if spell and spell:GetLevel()>0 then explode(m,h,spell,pos) end
 end)
end
F.explode=explode
function F.cast(m,e,h,on)
 if e.unit~=h then return end
 local a=e.ability local k=a:GetAbilityName() local p=GetGroundPosition(a:GetCursorPosition(),h)
 if k=="batrider_sticky_napalm" and on[1]==1 then
  m.oil=m.oil or {}
  local b={r=R.val(a,"radius",375),p=p,a=a,finish=X.now()+C.puddle,epoch=X.epoch}
  b.flames={}
  table.insert(m.oil,b)
  X.timer(h,C.puddle,function() end,function()
   b.dead=true for _,piece in ipairs(b.tiles or {}) do X.remove(piece) end X.cut(b.ring) X.cut(b.fx)
   for _,fx in ipairs(b.flames) do X.cut(fx) end
  end)
  b.tiles={}
  for i=0,6 do
   local angle=i*math.pi/3+.12*math.sin(3.1*i)
   local center=p+Vector(math.cos(angle),math.sin(angle),0)*(i==0 and 0 or b.r*(.55+.04*math.sin(i*2)))
   center=GetGroundPosition(center,h)
   local piece=X.prop("pool",center,1)
   if X.valid(piece) then
    table.insert(b.tiles,piece)
    local lo,hi=piece:GetBoundingMins(),piece:GetBoundingMaxs()
    local scale=b.r*(i==0 and 1 or .83)/math.max(1,hi.x-lo.x,hi.y-lo.y)
    local off=(lo+hi)*(.5*scale)
    local function slope(axis)
     return (GetGroundHeight(center+axis*48,h)-GetGroundHeight(center-axis*48,h))/96
    end
    local x,y=slope(Vector(1,0,0)),slope(Vector(0,1,0))
    piece:SetModelScale(scale)
    piece:SetAngles(-math.deg(math.atan(x)),0,math.deg(math.atan(y)))
    piece:SetAbsOrigin(center+Vector(-off.x,-off.y,7-lo.z*scale-off.x*x-off.y*y))
    piece:SetRenderColor(38,25,17)
   end
  end
  X.log("OIL_POOL",h,nil,p,b.r,#b.tiles)
  b.ring=X.particle("ring",p,b.r) X.pop("oil",p,b.r)
  b.smoke=X.particle("oilSmoke",p,b.r)
  X.timer(h,0,function()
   if b.dead or b.fire or X.now()>=b.finish then return end
   for i=0,6 do
    local ang=i*math.pi/3
    X.pop("oilSpot",p+Vector(math.cos(ang),math.sin(ang),0)*(i==6 and 0 or b.r*.59),b.r*.38)
   end
   return .8
  end,function() X.cut(b.smoke) end)
  for _,v in ipairs(m.oil) do if v.fire then ignite(m,v.p,v.r) end end

 elseif k=="batrider_flamebreak" then
  X.timer(h,(p-h:GetAbsOrigin()):Length2D()/R.val(a,"speed",1200),function()
   ignite(m,p,R.val(a,"explosion_radius",400))

  end)
 elseif k=="batrider_flaming_lasso" and on[4]==1 then
  F.spin(m,h,a,e.target or a:GetCursorTarget())
 end
end
function F.children(m,h,a,p)
   for i=1,C.children do
    local ang=math.pi*2*i/C.children
    local dir=Vector(math.cos(ang),math.sin(ang),0)
    local q=GetGroundPosition(p+dir*C.scatter,h)
    local bottle=X.prop("molotov",p+Vector(0,0,85),1.6)
    X.log("FLAME_CHILD",h,nil,i,p,q,X.valid(bottle))
    local fx=X.particle("pitchTrail",p)
    local body=X.particle("mini",p)
    ParticleManager:SetParticleControl(body,1,q)
    local fire=X.particle("oilFire",p,60)
    local marker=X.particle("ring",q,220)
    local t=X.now()
    X.timer(h,0,function()
     local f=math.min(1,(X.now()-t)/.78)
     local at=p+(q-p)*f+Vector(0,0,85*(1-f)+1120*f*(1-f))
     if X.valid(bottle) then bottle:SetAbsOrigin(at) bottle:SetAngles(f*540,VectorToAngles(dir).y,0) end
     ParticleManager:SetParticleControl(body,0,at)
     ParticleManager:SetParticleControl(fx,0,at)
     ParticleManager:SetParticleControl(fire,0,at)
     if f<1 then return .025 end
     X.log("FLAME_LAND",h,nil,i,q)
     explode(m,h,a,q,true)
    end,function() X.cut(fx) X.cut(fire) X.cut(marker) X.cut(body) X.remove(bottle) end)
   end
end
function F.spin(m,h,a,u)
  if not X.live(u) or u.boss then return end
  local t=X.now() local delta=u:GetAbsOrigin()-h:GetAbsOrigin()
  local leash=R.line("ropeBat",h:GetAbsOrigin(),u:GetAbsOrigin())
  local initial=math.atan2(delta.y,delta.x) local ang=initial local hits={} local extended=false
  X.timer(h,.04,function()
   if not X.live(h) or not X.live(u) then return end
   if not u:HasModifier("modifier_batrider_flaming_lasso") then
    if X.now()-t>.15 then local dt=math.min(C.spinLife,X.now()-t) fling(m,h,a,u,Vector(-math.sin(ang),math.cos(ang),0),(C.rope+C.growth*dt)*C.spin*(1+.19*dt)) end
    return
   end
   if not extended then u:FindModifierByName("modifier_batrider_flaming_lasso"):SetDuration(7.5,true) extended=true end
   local dt=X.now()-t
   ang=initial+C.spin*(dt+.095*dt*dt)
   ParticleManager:SetParticleControl(leash,0,h:GetAbsOrigin()+Vector(0,0,100))
   ParticleManager:SetParticleControl(leash,1,u:GetAbsOrigin()+Vector(0,0,80))
   local p=h:GetAbsOrigin()+Vector(math.cos(ang),math.sin(ang),0)*(C.rope+C.growth*dt)
   u:SetAbsOrigin(GetGroundPosition(p,u))
   R.foes(h,p,130,function(v)
    if v~=u and (hits[v] or -1)<X.now() then X.hurt(h,a,v,120) hits[v]=X.now()+.6 end
   end)
   return .025
  end,function() X.cut(leash) end)
end
function F.tick(m,e,h,on)
 if not h:IsAlive() then
  m.flying=false
  local a=h:FindAbilityByName("wc_fire")
  if a and a:GetToggleState() then a:ToggleAbility() end
 end
 if m.flying and X.now()>=m.costAt then
  m.costAt=X.now()+1
  local b=h:FindModifierByName("modifier_wc_flightfire")
  if b then b:IncrementStackCount() end
  ApplyDamage({victim=h,attacker=h,ability=h:FindAbilityByName("wc_fire"),damage=h:GetMaxHealth()*C.cost,damage_type=DAMAGE_TYPE_PURE,damage_flags=DOTA_DAMAGE_FLAG_NO_SPELL_AMPLIFICATION})
 end
 if not m.oil or (m.oilAt or -1)>X.now() then return end
 m.oilAt=X.now()+C.oilTick
 local targets={}
 for i=#m.oil,1,-1 do
  local b=m.oil[i]
  if b.dead or b.epoch~=X.epoch or b.finish<=X.now() then table.remove(m.oil,i) end
 end
 if h:HasModifier("modifier_batrider_firefly") then ignite(m,h:GetAbsOrigin(),100) end
 for _,b in ipairs(m.oil) do
  if b.fire then
   for j=0,12 do
    local ang=j*math.pi/4
    local r=j==0 and 0 or (j<=8 and .76 or .38)*b.r
    local q=GetGroundPosition(b.p+Vector(math.cos(ang),math.sin(ang),0)*r,h)+Vector(0,0,12)
    local fire=X.particle("oilFire",q,b.r*.32)
    X.timer(h,math.min(C.oilTick*1.6,b.finish-X.now()),function() end,function() X.cut(fire) end)
   end
  end
  R.foes(h,b.p,b.r,function(u) if not targets[u] or b.fire then targets[u]=b end end)
 end
 for v,b in pairs(targets) do
  local key="modifier_batrider_sticky_napalm"
  local old=v:GetModifierStackCount(key,h)
  local mod=v:AddNewModifier(h,b.a,key,{duration=R.val(b.a,"duration",6)})
  if mod then mod:SetStackCount(math.min(10,old+1)) end
  if b.fire then local before=v:GetHealth() X.hurt(h,b.a,v,C.burn*C.oilTick) X.log("NAPALM_TICK",h,v,before,X.valid(v) and v:GetHealth() or 0) end
 end
end
end
