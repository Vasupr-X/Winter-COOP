local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local F={supported={R1947=true}}
local R
local function popAt(key,p,r,extraCps)
 local path=X.fx and X.fx[key]
 if not path or not ParticleManager or not ParticleManager.CreateParticle then return end
 local id=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 if id==nil then return end
 if ParticleManager.SetParticleControl then
  if p then ParticleManager:SetParticleControl(id,0,p) end
  if r then ParticleManager:SetParticleControl(id,1,Vector(r,r,r)) end
  if extraCps then
   for cp,val in pairs(extraCps) do ParticleManager:SetParticleControl(id,cp,val) end
  end
 end
 local okTr,tr=pcall(require,"winter.trace")
 if okTr and tr and tr.particlePop then tr.particlePop(id,key,path,nil,p,r) end
 if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(id) end
end
local function support(ids) for id in ids:gmatch("R%d+") do F.supported[id]=true end end
function F.init(r)
 R=r
 local cold=R.skill("frozen_sleep","lich_chain_frost",function() end,true)
 function cold:OnSpellStart()
  local h,u=self:GetCaster(),self:GetCursorTarget()
  self.casts=self.casts or {} self.n=(self.n or 0)+1
  local id=self.n
  self.casts[id]={seen={},a=h:FindAbilityByName("lich_chain_frost"),n=0}
  self:Send(h,u,id)
  X.timer(h,20,function() if X.valid(self) then self.casts[id]=nil end end)
 end
 function cold:Send(from,u,id)
  local c=self.casts[id]
  if not c or not X.valid(from) or not X.live(u) or not X.valid(c.a) then return end
  c.seen[u]=true
  require("winter.io_r7").track({Source=from,Target=u,Ability=self,EffectName=X.fx.orb,iMoveSpeed=c.a:GetSpecialValueFor(c.n==0 and "initial_projectile_speed" or "projectile_speed"),bDodgeable=false,ExtraData={serial=id}})
 end
 function cold:OnProjectileThink_ExtraData(pos,data)
 require("winter.io_r7").thinkTracking(pos,data)
end
function cold:OnProjectileHit_ExtraData(u,p,k)
 if not require("winter.io_r7").endTracking(k) then return true end
  local id=tonumber(k and k.serial) local c=self.casts and self.casts[id]
  local h=self:GetCaster()
  if not c or not X.valid(h) or not X.live(u) or not X.valid(c.a) then return true end
  -- lich_chain_frost_explode.vpcf binds CP3 (CreateWithinSphere) in vpcf_raw_meta_s2v.json.
  popAt("orbHit",p,180,{[3]=p})
  X.hurt(h,c.a,u,c.a:GetSpecialValueFor("damage")+c.n*c.a:GetSpecialValueFor("bonus_jump_damage"))
  if X.live(u) and not BossImmunity.isBoss(u) then R.buff(h,u,"nap",3,self) end
  if c.n<c.a:GetSpecialValueFor("jumps") then
   for _,v in ipairs(X.all(h,p,c.a:GetSpecialValueFor("jump_range"))) do
    if v.winterFoe and not c.seen[v] then c.n=c.n+1 self:Send(u,v,id) return true end
   end
  end
  self.casts[id]=nil return true
 end
 local rewind=R.mod("rewind",{MODIFIER_PROPERTY_MIN_HEALTH,MODIFIER_EVENT_ON_TAKEDAMAGE})
 function rewind:GetMinHealth() return 1 end
 function rewind:OnCreated()
  if not IsServer() then return end
  self:StartIntervalThink(.3) self:OnIntervalThink()
 end
 function rewind:OnIntervalThink()
  local u=self:GetParent() self.history=self.history or {}
  self.history[#self.history+1]={u:GetAbsOrigin(),u:GetHealth()}
  if #self.history>6 then table.remove(self.history,1) end
 end
 function rewind:OnTakeDamage(e)
  if not IsServer() or not e or e.unit~=self:GetParent() or e.unit:GetHealth()>1 then return end
  local q=self.history and self.history[1]
  self:Destroy()
  if not q then return end
  X.pop("walk7",q[1],200) FindClearSpaceForUnit(e.unit,q[1],true) e.unit:SetHealth(math.max(2,q[2]))
 end
 local tempo=R.mod("tempo",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
 function tempo:GetModifierMoveSpeedBonus_Percentage() return 15 end
 local ward=R.mod("wardCharge",{MODIFIER_EVENT_ON_ATTACK_START,MODIFIER_EVENT_ON_DEATH})
 function ward:OnAttackStart(e)
  if IsServer() and e and e.target==self:GetParent() and X.live(e.attacker) and not BossImmunity.isBoss(e.attacker) then e.attacker:AddNewModifier(self:GetCaster(),self:GetAbility(),"modifier_disarmed",{duration=2}) end
 end
 function ward:OnDeath(e)
  if IsServer() and e.unit==self:GetParent() then
   X.pop("pulse",e.unit:GetAbsOrigin(),450)
   R.foes(self:GetCaster(),e.unit:GetAbsOrigin(),450,function(u) if not BossImmunity.isBoss(u) then u:AddNewModifier(self:GetCaster(),self:GetAbility(),"modifier_disarmed",{duration=2}) end end)
  end
 end
 local ambush=R.mod("meldSleep",{MODIFIER_EVENT_ON_ATTACK_LANDED})
 function ambush:OnAttackLanded(e)
  if IsServer() and e.attacker==self:GetParent() then
   local h,b,u=self:GetCaster(),self:GetAbility(),e.target self:Destroy()
   X.timer(h,.05,function() if X.live(u) and not BossImmunity.isBoss(u) and X.valid(b) then R.buff(h,u,"nap",4,b) end end)
  end
 end
 local walk=R.mod("meldWalk",{MODIFIER_PROPERTY_INVISIBILITY_LEVEL,MODIFIER_PROPERTY_MOVESPEED_LIMIT,MODIFIER_EVENT_ON_ATTACK_LANDED},{[MODIFIER_STATE_INVISIBLE]=true})
 function walk:GetModifierInvisibilityLevel() return 1 end
 function walk:GetModifierMoveSpeed_Limit() return 220 end
 function walk:OnAttackLanded(e)
  if not IsServer() or e.attacker~=self:GetParent() then return end
  local a=e.attacker:FindAbilityByName("templar_assassin_meld") self:Destroy()
  if a and not e.attacker:HasModifier("modifier_templar_assassin_meld") then X.hurt(e.attacker,a,e.target,a:GetSpecialValueFor("bonus_damage"),true) end
 end
 local slow=R.mod("chill",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
 function slow:GetModifierMoveSpeedBonus_Percentage() return -30 end
 local silence=R.mod("quiet",{}, {[MODIFIER_STATE_SILENCED]=true,[MODIFIER_STATE_DISARMED]=true})
 local guard=R.mod("crystal",{MODIFIER_PROPERTY_INCOMING_DAMAGE_PERCENTAGE})
 function guard:GetModifierIncomingDamage_Percentage(e) if e and e.damage_category==DOTA_DAMAGE_CATEGORY_ATTACK then return -45 end end
 local nap=R.mod("nap",{MODIFIER_EVENT_ON_ATTACK_LANDED},{[MODIFIER_STATE_STUNNED]=true,[MODIFIER_STATE_NIGHTMARED]=true})
 function nap:GetEffectName() return X.fx.sleep9 end
 function nap:GetEffectAttachType() return PATTACH_ABSORIGIN_FOLLOW end
 function nap:OnAttackLanded(e) if IsServer() and e.target==self:GetParent() then self:Destroy() end end
end
local function area(c,p,r,fn)
 R.foes(c.h,p,r,fn)
end
local function tick(c,d,dt,fn,done)
 local t=X.now()
 X.timer(c.h,0,function()
  if not X.valid(c.a) or not X.valid(c.b) or X.now()-t>=d then return end
  if fn(X.now()-t)~=false then return dt end
 end,done)
end
local function val(a,k,n) return R.val(a,k,n) end
local function burst(c,p,type)
 local h,b=c.h,c.b
 local r=val(b,"radius",300)
 if type=="quiet" then area(c,p,r,function(v) if not BossImmunity.isBoss(v) then R.buff(h,v,"quiet",2,b) end X.pop("wordhit",nil,nil,v) end) return end
 if type=="sleep" then area(c,p,r,function(v) if not BossImmunity.isBoss(v) then R.buff(h,v,"nap",3,b) end end) return end
 local ice=type=="ice"
 if ice then
  X.pop("nova",p,r)
 elseif ParticleManager and ParticleManager.CreateParticle and X.fx.blastBat then
  local blastFx=ParticleManager:CreateParticle(X.fx.blastBat,PATTACH_WORLDORIGIN,nil)
  if blastFx~=nil then
   if ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(blastFx,0,p)
    ParticleManager:SetParticleControl(blastFx,3,p)
    ParticleManager:SetParticleControl(blastFx,5,p)
   end
   require("winter.trace").particlePop(blastFx,"blastBat",X.fx.blastBat,nil,p,r)
   if ParticleManager.ReleaseParticleIndex then ParticleManager:ReleaseParticleIndex(blastFx) end
  end
 end
 area(c,p,r,function(v)
  if ice then R.buff(h,v,"chill",3,b)
  elseif not BossImmunity.isBoss(v) then v:AddNewModifier(h,b,"modifier_knockback",{center_x=p.x,center_y=p.y,center_z=p.z,duration=.3,knockback_duration=.3,knockback_distance=240,knockback_height=90}) end
  X.hurt(h,b,v,val(b,ice and "aoe_damage" or "damage",150))
 end)
end
local function mine(c,p)
 local r=val(c.b,"radius",400)
 -- techies_remote_cart_fuse.vpcf binds CP0/CP1 (infinite_emitter_hint=true; PositionLock uses CP1).
 local fp=p+Vector(0,0,24)
 local fx=X.particle("fuse",fp)
 if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
  ParticleManager:SetParticleControl(fx,1,fp)
 end
 tick(c,30,.1,function(t)
  if t<1 then return end
  local found=false area(c,p,r,function() found=true end)
  if found then X.pop("fire",p,r) X.area(c.h,c.b,p,r,val(c.b,"damage",500)) return false end
 end,function() X.cut(fx) end)
end
local function steal(c,u,scale)
 if not X.live(u) then return end
 local n=val(c.b,"brain_sap_damage",300)*scale
 X.pop("sap9",nil,nil,u)
 local dmg=ApplyDamage({attacker=c.h,ability=c.b,victim=u,damage=n,damage_type=DAMAGE_TYPE_PURE})
 c.h:Heal(dmg or 0,c.b)
end
local function dance(c,u,budget)
 tick(c,1.2,.23,function()
  if not X.live(u) or budget.left<=0 then return false end
  local v=X.all(u,u:GetAbsOrigin(),500)[1]
  if not X.live(v) or not v.winterFoe then return false end
  budget.left=budget.left-1
  X.pop("slash",nil,nil,v)
  FindClearSpaceForUnit(u,v:GetAbsOrigin()+RandomVector(80),true)
  u:PerformAttack(v,true,true,true,false,false,false,true)
 end)
end
local function trail(c,u,d)
 local cells={}
 tick(c,d,.2,function(t)
  if not X.live(u) then return false end
  local p=u:GetAbsOrigin()
  if not cells[1] or (p-cells[#cells].p):Length2D()>75 then cells[#cells+1]={p=p,fx=X.particle("oilFire",p,150),at=t} end
  local seen={}
  for i=#cells,1,-1 do
   local cell=cells[i]
   if t-cell.at>3 then X.cut(cell.fx) table.remove(cells,i)
   else area(c,cell.p,150,function(v) if not seen[v] then seen[v]=true X.hurt(c.h,c.b,v,val(c.b,"damage_per_second",75)*.2) end end) end
  end
 end,function() for _,cell in ipairs(cells) do X.cut(cell.fx) end end)
end
local function aura(c,u,d,mode,point)
 local r=val(c.b,"radius",280)
 local key=({rot="rot",spin="spinJ",ice="iceRing",magnet="wave8"})[mode]
 local p0=point or (X.valid(u) and u:GetAbsOrigin())
 if not p0 then return end
 local fx=X.particle(key,p0,r)
 if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
  -- juggernaut_blade_fury.vpcf binds CP5 (radius, matching swordsman.lua:295).
  -- lich_chain_frost_rings.vpcf binds CP3 (CreateWithinSphere + PositionLock).
  -- UNVERIFIED_L3: espirit_magnetize_pulse.vpcf CP2 InitFloat semantics pending L3 check.
  if mode=="spin" then ParticleManager:SetParticleControl(fx,5,Vector(r,0,0))
  elseif mode=="ice" then ParticleManager:SetParticleControl(fx,3,p0) end
 end
 local seen={}
 tick(c,d,.25,function(t)
  if not X.live(u) or (c.sleep and not u:HasModifier("modifier_bane_nightmare") and t>.25) then return false end
  local p=point or u:GetAbsOrigin()
  if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
   ParticleManager:SetParticleControl(fx,0,p)
   if mode=="ice" then ParticleManager:SetParticleControl(fx,3,p) end
  end
  area(c,p,r,function(v)
   if v==u then return end
   if mode=="ice" or mode=="rot" then R.buff(c.h,v,"chill",.5,c.b) end
   if mode=="magnet" then
    if not seen[v] then seen[v]=true v:AddNewModifier(c.h,c.b,"modifier_earth_spirit_magnetize",{duration=6}) end
   else X.hurt(c.h,c.b,v,.25*val(c.b,mode=="rot" and "rot_damage" or "damage",100)) end
  end)
  if mode=="ice" then R.allies(c.h,p,r,function(v)
   if c.id=="R1190" then
    if not seen[v] then seen[v]=true v:AddNewModifier(c.h,c.b,"modifier_lich_frost_shield",{duration=6}) end
   else R.buff(c.h,v,"crystal",.4,c.b) end
  end) end
 end,function() X.cut(fx) end)
end
local function summon(c,kind,fn)
 local seen={}
 tick(c,2,.1,function()
  for _,u in ipairs(X.all(c.h,c.h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,true)) do
   if not seen[u] and u:GetUnitName():find(kind,1,true) and (u:GetOwnerEntity()==c.h or u:GetPlayerOwnerID()==c.h:GetPlayerOwnerID()) then
    seen[u]=true fn(u)
   end
  end
 end)
end
local function satellites(c,d,center,count)
 local bodies={}
 local c0=center(0)
 if not c0 then return end
 for i=1,count do
  local fx=X.particle("orbBall",c0)
  if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then ParticleManager:SetParticleControl(fx,3,c0) end
  bodies[i]=fx
 end
 tick(c,d,.04,function(t)
  local p=center(t) if not p then return false end
  for i,fx in pairs(bodies) do
   local theta=t*3+6.283*i/count
   local q=p+Vector(math.cos(theta)*270,math.sin(theta)*270,70)
   if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(fx,0,q)
    ParticleManager:SetParticleControl(fx,3,q)
   end
   local hit=false area(c,q,88,function(v) if c.id~="R1842" or v:HasModifier("modifier_puck_coiled") then hit=true end end)
   if hit then X.cut(fx) bodies[i]=nil popAt("orbHit",q,200,{[3]=q}) X.area(c.h,c.b,q,200,val(c.b,"hero_damage",100)) end
  end
 end,function() for _,fx in pairs(bodies) do X.cut(fx) end end)
end
local wards={R1198="electric",R0509="rot",R0936="magnet",R1184="quiet",R1190="ice",R1211="trail"}
local wolves={R0630="rewind",R0657="tether",R0621="spin",R0623="dance",R0624="guard",R0658="spirits",R0663="trail",R1249="dance"}
local function guard(c,u)
 for _,key in ipairs({"modifier_templar_assassin_refraction_absorb","modifier_templar_assassin_refraction_damage"}) do
  local m=u:AddNewModifier(c.h,c.b,key,{duration=val(c.b,"duration",17)})
  if m then m:SetStackCount(val(c.b,"instances",6)) end
 end
end
for id in pairs(wards) do F.supported[id]=true end
for id in pairs(wolves) do F.supported[id]=true end
support("R0017 R0124 R0272 R0290 R0301 R0310 R0481 R0495 R0508 R0524 R0554 R0611 R0734 R0773 R0854 R0875 R1028 R1498 R1502 R1596 R1607 R1611 R1681 R1702 R1739 R1752 R1758 R1764 R1826 R1842 R1860 R1882 R1899 R1941 R1942")
local function launch(c,p,dir)
 local prev=p local seen={}
 -- primal_beast_rock_throw.vpcf uses CP0/CP4 (AttractToControlPoint); exact CP1..CP4 layout UNVERIFIED_L3.
 local fx=X.particle("rock",p)
 local n=0
 tick(c,.7,.03,function()
  n=n+1 local q=prev+dir*45
  if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
   local pos=q+Vector(0,0,85)
   ParticleManager:SetParticleControl(fx,0,pos)
   ParticleManager:SetParticleControl(fx,4,pos)
  end
  area(c,q,112,function(v)
   if seen[v] then return end
   seen[v]=true
   -- primal_beast_rock_throw_impact.vpcf binds CP0 and CP3 in vpcf_raw_meta_s2v.json.
   popAt("crash",q,110,{[3]=q})
   X.hurt(c.h,c.b,v,val(c.b,"rock_damage",140))
  end)
  prev=q
 end,function() X.cut(fx) end)
end
local function attach(c,w,op)
 local h,b=c.h,c.b
 if op=="rewind" then
  R.buff(h,w,"rewind",40,b)
 elseif op=="tether" then
  local fx=R.line("link",h:GetAbsOrigin(),w:GetAbsOrigin())
  local hp=h:GetHealth()
  tick(c,40,.1,function()
   if not X.live(w) or not X.live(h) or (w:GetAbsOrigin()-h:GetAbsOrigin()):Length2D()>900 then return false end
   if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then
    ParticleManager:SetParticleControl(fx,0,h:GetAbsOrigin()+Vector(0,0,80))
    ParticleManager:SetParticleControl(fx,1,w:GetAbsOrigin()+Vector(0,0,50))
   end
   if h:GetHealth()>hp then w:Heal((h:GetHealth()-hp)*.5,b) end hp=h:GetHealth()
  end,function() X.cut(fx) end)
 elseif op=="electric" then
  R.buff(h,w,"wardCharge",30,b)
 end
end
local function expand(c,u,p)
 local h,a,b,id=c.h,c.a,c.b,c.id
 local dir=((p or c.pos)-c.pos):Normalized()
 if id=="R0789" then
  for i=-1,1 do launch(c,c.pos+Vector(-dir.y,dir.x,0)*i*155,dir) end
 elseif id=="R1451" then
  local list={} local fx={}
  tick(c,5,.075,function(t)
   local i=#list
   if i<12 then
    local q=c.pos+dir*90*(i+1)
    list[i+1]=q
    local sfx=X.particle("oilSmoke",q)
    if sfx~=nil and ParticleManager and ParticleManager.SetParticleControl then
     ParticleManager:SetParticleControl(sfx,3,q)
    end
    fx[i+1]=sfx
   end
   for _,q in ipairs(list) do area(c,q,110,function(v)
    if not c.seen[v] then v:AddNewModifier(h,b,"modifier_brewmaster_cinder_brew",{duration=val(b,"duration",5)}) c.seen[v]=true end
   end) end
  end,function() for _,v in ipairs(fx) do X.cut(v) end end)
 elseif id=="R1541" then
  X.timer(h,.12,function()
   local r=val(a,"radius",425)
   X.pop("walk7",p,r)
   for _,v in ipairs(X.all(h,p,r,true)) do
    local foe=v.winterFoe==true
    if foe or v:IsRealHero() then
     local n=0
     for _,mod in ipairs(v:FindAllModifiers()) do
      if mod:IsDebuff()==foe and mod:GetRemainingTime()>0 then mod:SetDuration(mod:GetRemainingTime()+1,true) n=n+1 end
     end
     if foe then R.buff(h,v,"chill",3,b) X.hurt(h,b,v,40*n) else R.buff(h,v,"tempo",3,b) end
    end
   end
  end)
 elseif id=="R1720" then
  local count=0 local allies={}
  R.foes(h,p,FIND_UNITS_EVERYWHERE,function(v) count=count+1 end)
  R.allies(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v) if v:GetHealth()<v:GetMaxHealth() then allies[#allies+1]=v end end)
  local scale=count/math.max(1,count+#allies)
  for _,v in ipairs(allies) do X.pop("healJ",nil,nil,v) v:Heal(val(b,"heal_amount",500)*scale,b) end
  R.foes(h,h:GetAbsOrigin(),FIND_UNITS_EVERYWHERE,function(v) if not BossImmunity.isBoss(v) then R.buff(h,v,"quiet",val(a,"duration",5)*(1-scale),b) end end)
 elseif id=="R1301" then
  local hp=h:GetHealth()
  X.timer(h,.1,function()
   local charges=math.min(val(b,"instances",6),math.floor((h:GetHealth()-hp)/50))
   if charges>0 then
    local block=h:AddNewModifier(h,b,"modifier_templar_assassin_refraction_absorb",{duration=val(b,"duration",17)})
    if block then block:SetStackCount(charges) end
   end
  end)
 elseif id=="R1035" or id=="R1344" then
  R.buff(h,h,id=="R1035" and "meldWalk" or "meldSleep",val(b,"duration",15),b)
 elseif id=="R0940" or id=="R1381" then
  local tracked={}
  tick(c,120,.08,function()
   for trap in pairs(R.traps) do
    if X.live(trap) and trap:GetOwnerEntity()==h and (trap:GetAbsOrigin()-p):Length2D()<160 then tracked[trap]=true end
   end
   for trap in pairs(tracked) do
    if not X.live(trap) then
     if id=="R0940" then aura(c,h,5,"magnet",p) else burst(c,p,"fire") end
     return false
    end
   end
  end)
 elseif id=="R1377" then
  local spots={}
  local life=val(a,"duration",19)
  tick(c,life,.05,function(t)
   if t<life-.2 then return end
   for _,v in ipairs(X.all(h,h:GetAbsOrigin(),1200,true)) do
    if v:GetOwnerEntity()==h and v:GetUnitName():find("wisp_spirit") then spots[v]=v:GetAbsOrigin() end
   end
  end,function()
   if not X.live(h) or not X.valid(b) then return end
   for _,q in pairs(spots) do h:SetCursorPosition(q) b:OnSpellStart() end
  end)
 end
end
local function hookChain(c,u)
 local targets={[u]=true} local from=u:GetAbsOrigin()
 local count=0
 tick(c,.9,.15,function()
  local v
  area(c,from,480,function(w) if not v and not targets[w] and not BossImmunity.isBoss(w) then v=w end end)
  if not v or count>=4 then return false end
  targets[v]=true count=count+1
  R.flash(c.h,"hook",from,v:GetAbsOrigin()) from=v:GetAbsOrigin()
  X.hurt(c.h,c.b,v,val(c.b,"damage",250))
 end,function()
  for v in pairs(targets) do
   if X.live(v) and v~=u and X.live(c.h) and X.valid(c.a) then X.arc(c.h,c.a,v,c.h:GetAbsOrigin(),.45,25,function() end) end
  end
 end)
end
support("R0473 R0630 R0657 R0789 R0805 R0940 R1035 R1198 R1301 R1344 R1377 R1381 R1451 R1541 R1720 R1866")
function F.cast(m,e)
 local a,b,h,id=m.stolen,m.combo,m.h,m.recipe
 if not e or not X.valid(a) or not X.valid(b) or not X.valid(h) then return end
 local u=e.target or a:GetCursorTarget()
 local p=e.new_pos or a:GetCursorPosition()
 local c={a=a,b=b,h=h,id=id,target=u,seen={},pos=h:GetAbsOrigin()}
 m.fusion=c
 expand(c,u,p)
 local d=val(a,"duration",5)
 if wards[id] then
  summon(c,"juggernaut_healing_ward",function(w)
   local op=wards[id]
   if op=="electric" then attach(c,w,op) elseif op=="quiet" then burst(c,w:GetAbsOrigin(),"quiet")
   elseif op=="trail" then trail(c,w,25) else aura(c,w,25,op) end
  end)
 elseif wolves[id] then
  local budget={left=5} local count=0
  summon(c,id=="R1249" and "npc_dota_brewmaster_" or "lycan_wolf",function(w)
   count=count+1
   local op=wolves[id]
   if op=="rewind" or op=="tether" then attach(c,w,op) elseif op=="spin" then aura(c,w,5,"spin")
   elseif op=="dance" then dance(c,w,budget)
   elseif op=="guard" then guard(c,w)
   elseif op=="trail" then trail(c,w,6)
   elseif op=="spirits" and count<=2 then satellites(c,12,function() if X.live(w) then return w:GetAbsOrigin() end end,count==1 and 3 or 2) end
  end)
 elseif id=="R0734" then guard(c,h)
 elseif id=="R0773" or id=="R0875" then trail(c,h,id=="R0875" and 1.6 or val(b,"duration",6))
 elseif id=="R0017" then aura(c,h,val(b,"duration",5),"spin")
 elseif id=="R0508" then aura(c,h,d,"rot")
 elseif id=="R0854" or id=="R1882" then h:AddNewModifier(h,b,"modifier_lich_frost_shield",{duration=val(b,"duration",6)})
 elseif id=="R0124" and X.live(u) then
  local prev=u:GetAbsOrigin()
  tick(c,d,.04,function()
   if not X.live(u) or not u:HasModifier("modifier_batrider_flaming_lasso") then return false end
   local q=u:GetAbsOrigin()
   if (q-prev):Length2D()>=val(b,"step_distance",140) then prev=q X.pop("step",q,300) X.area(h,b,q,300,val(b,"base_damage",80)) end
  end)
 elseif id=="R0554" or id=="R1899" or id=="R1739" then
  if not X.live(u) then return end
  c.sleep=true
  if id=="R1739" then tick(c,d,.1,function(t) return X.live(u) and (t<.2 or u:HasModifier("modifier_bane_nightmare")) end,function() if X.live(u) then burst(c,u:GetAbsOrigin(),"quiet") end end)
  else aura(c,u,d,id=="R0554" and "rot" or "ice") end
 elseif id=="R1607" then
  local r=val(a,"radius",500) local fire={}
  for i=1,28 do local t=i*6.283/28 fire[i]=X.particle("oilFire",p+Vector(math.cos(t),math.sin(t),0)*r,90) end
  tick(c,2*d,.25,function() area(c,p,r+90,function(v)
   if (v:GetAbsOrigin()-p):Length2D()>=r-90 then X.hurt(h,b,v,val(b,"damage_per_second",75)*.25) end
  end) end,function() for _,fx in ipairs(fire) do X.cut(fx) end end)
 elseif id=="R1596" or id=="R1611" then
  X.timer(h,d,function() if X.valid(b) then
   if id=="R1596" then for i=-2,2 do mine(c,p+Vector(i*180,0,0)) end else burst(c,p,"sleep") end
  end end)
 elseif id=="R1826" then aura(c,h,d,"ice",p)
 elseif id=="R1842" then satellites(c,d,function() return p end,5)
 elseif id=="R0524" or id=="R1752" or id=="R1758" or id=="R1764" then
  local speed=val(a,"orb_speed",650)
  local dir=((p or c.pos)-c.pos):Normalized()
  local life=val(a,"max_distance",1950)/speed
  local function at(t) return c.pos+dir*t*speed end
  if id=="R1758" then satellites(c,life,at,5) return end
  local fx=id=="R0524" and X.particle("rot",c.pos,260) or nil
  local nextTick=0 local grabbed
  tick(c,life,.03,function(t)
   local q=at(t)
   if fx~=nil and ParticleManager and ParticleManager.SetParticleControl then ParticleManager:SetParticleControl(fx,0,q) end
   if id=="R1764" then
    if not grabbed then area(c,q,115,function(v) if not grabbed and not BossImmunity.isBoss(v) and not v.wcPractice then grabbed=v v:AddNewModifier(h,b,"modifier_stunned",{duration=life-t}) end end) end
    if X.live(grabbed) then grabbed:SetAbsOrigin(GetGroundPosition(q,grabbed)) end
   elseif t>=nextTick then
    if fx then nextTick=t+.2 X.area(h,b,q,260,val(b,"rot_damage",120)*.2)
    else nextTick=t+.55 mine(c,q) end
   end
  end,function() X.cut(fx) if X.live(grabbed) then FindClearSpaceForUnit(grabbed,grabbed:GetAbsOrigin(),true) end end)
 end
end
function F.hurt(m,e)
 local c=m.fusion
 if not c or not e or not e.unit or c.a~=e.inflictor or m.recipe~=c.id or not X.valid(c.b) or not e.unit.winterFoe then return end
 local h,b,id,u=c.h,c.b,c.id,e.unit
 local p=u:GetAbsOrigin()
 if id=="R0473" and not c.hooked then c.hooked=true hookChain(c,u)
 elseif id=="R0805" then launch(c,p,(p-(c.prev or c.pos)):Normalized()) c.prev=p
 elseif id=="R1866" then
  if not c.at or X.now()>=c.at then c.at=X.now()+.05 burst(c,p,"ice") end
 elseif id=="R0611" then
  local n=math.min(1/val(c.a,"ticks",6),1-(c.spent or 0)) c.spent=(c.spent or 0)+n
  if n>0 then steal(c,u,n) end
 elseif id=="R1941" or id=="R0310" then
  local buff=u:AddNewModifier(h,b,"modifier_batrider_sticky_napalm",{duration=val(b,"duration",8)})
  if buff then buff:SetStackCount(buff:GetStackCount()+(id=="R1941" and 5 or 1)) end
  X.pop("oil",p,240)
 elseif id=="R1942" then burst(c,p,"fire")
 elseif id=="R1028" or id=="R0495" or id=="R1502" then
  if not c.seen[u] then c.seen[u]=true steal(c,u,id=="R1502" and .2 or 1) end
 elseif not c.at or X.now()>=c.at then
  c.at=X.now()+(id=="R1498" and .35 or 10)
  if id=="R0272" then dance(c,h,{left=4})
  elseif id=="R0290" or id=="R1681" or id=="R1860" then burst(c,p,"ice")
  elseif id=="R0301" or id=="R0481" then mine(c,p)
  elseif id=="R1498" or id=="R1702" then burst(c,p,"fire") end
 end
end
function F.echo(h,u,index)
 if not X.valid(h) or not X.valid(u) then return end
 local pool={}
 for i=0,5 do
  local a=u:GetAbilityByIndex(i)
  if a and a:GetLevel()>0 and not a:IsPassive() and a:GetAbilityType()~=1 and not a:IsHidden() and (index[a:GetAbilityName()] or (u.winterFoe and not u:IsRealHero())) and bit.band(a:GetBehaviorInt(),DOTA_ABILITY_BEHAVIOR_AUTOCAST)==0 then
   pool[#pool+1]=a
  end
 end
 if #pool==0 then return end
 local src=pool[RandomInt(1,#pool)] local key=src:GetAbilityName()
 if h:FindAbilityByName(key) then return end
 local cost=u.winterFoe and 0 or src:GetManaCost(src:GetLevel()-1)*.5
 if u:GetMana()<cost then return end
 local a=h:AddAbility(key)
 if not a then return end
 a:SetStolen(true) a:SetHidden(true) a:SetLevel(src:GetLevel())
 local target=X.all(h,u:GetAbsOrigin(),1100)[1]
 if bit.band(a:GetAbilityTargetTeam(),DOTA_UNIT_TARGET_TEAM_FRIENDLY)~=0 then target=h end
 if not target and bit.band(a:GetBehaviorInt(),DOTA_ABILITY_BEHAVIOR_NO_TARGET)==0 then h:RemoveAbility(key) return end
 local ok,msg=pcall(function()
  if target then h:SetCursorCastTarget(target) h:SetCursorPosition(target:GetAbsOrigin()) end
  a:OnSpellStart()
 end)
 if ok then u:SpendMana(cost,src) else print("[WC] Echo "..tostring(msg)) end
 X.timer(h,12,function()
  local m=h:FindModifierByName("modifier_winter_gifts")
  if X.valid(a) and X.valid(h) and not (m and m.learned and m.learned[key]) then h:RemoveAbility(key) end
 end)
end
return F