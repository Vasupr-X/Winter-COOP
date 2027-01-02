local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local C=X.cfg.techies
local B={}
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
local function anchor(u,point,z)
 local p=u:GetAbsOrigin()
 local i=u:ScriptLookupAttachment(point)
 if i and i>0 then
  local q=u:GetAttachmentOrigin(i)
  if (q-p):Length2D()<220 then return Vector(q.x,q.y,math.max(q.z,p.z+z)) end
 end
 return p+Vector(0,0,z)
end
local function stickPos(u,b)
 local angle=b.record*2.4
 return anchor(u,"attach_hitloc",C.stickHeight)+Vector(math.cos(angle)*24,math.sin(angle)*24,0)
end
local function muzzle(h)
 for _,key in ipairs({"attach_attack1","attach_weapon","attach_attack2"}) do
  for _,part in ipairs(h.wcOutfit or {}) do
   if X.valid(part) and part.ScriptLookupAttachment and (part:ScriptLookupAttachment(key) or 0)>0 then
    local q=part:GetAttachmentOrigin(part:ScriptLookupAttachment(key))
    if (q-h:GetAbsOrigin()):Length2D()<240 and q.z>h:GetAbsOrigin().z+25 then return q end
   end
  end
  if (h:ScriptLookupAttachment(key) or 0)>0 then return h:GetAttachmentOrigin(h:ScriptLookupAttachment(key)) end
 end
 return h:GetAbsOrigin()+Vector(0,0,95)+h:GetForwardVector()*65
end
function B.prime(m)
 local h=m.h
 if X.valid(m.loaded) then return end
 local obj=CreateUnitByName("npc_wc_sticky_visual",muzzle(h),false,nil,nil,h:GetTeamNumber())
 if not X.valid(obj) then return end
 m.loaded=obj
 obj:AddNewModifier(h,nil,"modifier_wc_sticky_visual",{})
 obj:SetModelScale(C.scale)
 local endAt=X.now()+2
 X.timer(h,0,function()
  if m.loaded~=obj or not X.live(h) or X.now()>=endAt then return end
  obj:SetAbsOrigin(muzzle(h))
  return .02
 end,function() if m.loaded==obj then m.loaded=nil X.remove(obj) end end)
end
function B.launch(m,e)
 local h,u=m.h,e.target
 local a=h:FindAbilityByName("wc_techies_sticky_bomb")
 if not a or a:GetLevel()<1 or not X.live(u) or not e.record then return end
 local p=muzzle(h)
 if not X.valid(m.loaded) then B.prime(m) end
 local obj=m.loaded m.loaded=nil
 local b={obj=obj,pos=p,record=e.record,level=a:GetLevel()}
 m.bombs=m.bombs or {}
 m.bombs[e.record]=b
 local last=X.now()
 local speed=h:GetProjectileSpeed()
 if not speed or speed<=1 then speed=C.bombSpeed end
 local expiry=last+10
 local distance=math.max(1,(u:GetAbsOrigin()-p):Length2D())
 local fuse,trail
 X.timer(h,0,function()
  local t=X.now()
  if b.failed or t>expiry then return end
  if X.live(u) then
   b.center=u:GetAbsOrigin()
   local goal=stickPos(u,b)
   local d=goal-b.pos
   b.pos=(b.at or d:Length()<=speed*(t-last)) and goal or b.pos+d:Normalized()*speed*(t-last)
  elseif not b.at then return end
  if X.valid(obj) then
   local progress=math.min(1,(b.pos-p):Length2D()/distance)
   local lift=b.at and 0 or C.arc*4*progress*(1-progress)
   obj:SetAbsOrigin(b.pos+Vector(0,0,lift))
   if not b.at then
    obj:FaceTowards(u:GetAbsOrigin())
    if not b.mid and progress>=.35 then
     b.mid=true X.log("BOMB_FLIGHT",h,u,b.record,obj:entindex(),obj:GetAbsOrigin(),progress)
    end
   elseif trail then X.cut(trail) trail=nil end
  end
  last=t
  if not b.at or t<b.at then return .02 end
  local q=GetGroundPosition(b.center or b.pos,h)
  local bombR=C.bombRadius+sfStat(h,"techies_2")
  local dmgIdx=math.min(#C.bombDamage,math.max(1,b.level or 1))
  local bombDmg=C.bombDamage[dmgIdx]+sfStat(h,"techies_1")
  X.pop("bomb",q,bombR)
  EmitSoundOnLocationWithCaster(q,"Hero_Techies.StickyBomb.Detonate",h)
  X.log("BOMB_DETONATE",h,u,b.record,q)
  X.area(h,a,q,bombR,bombDmg)
 end,function() X.cut(trail) X.cut(fuse) X.remove(obj) if m.bombs then m.bombs[b.record]=nil end end)
 if X.valid(obj) then
  trail=X.particle("cartTrail",nil,nil,obj)
  obj:SetModelScale(C.scale)
  obj:SetAbsOrigin(p)
  fuse=ParticleManager:CreateParticle(X.fx.fuse,PATTACH_ABSORIGIN_FOLLOW,obj)
  ParticleManager:SetParticleControlEnt(fuse,0,obj,PATTACH_ABSORIGIN_FOLLOW,"",p,true)
  X.log("BOMB_LAUNCH",h,u,e.record,obj:entindex(),obj:GetModelName(),obj:GetModelScale(),p)
 else print("[WC] ERROR sticky visual spawn") end
end
function B.attach(m,e)
 local b=m.bombs and m.bombs[e.record]
 if not b or not X.valid(e.target) then return end
 b.at=X.now()+C.fuse
 b.center=e.target:GetAbsOrigin()
 b.pos=stickPos(e.target,b)
 e.target:EmitSound("Hero_Techies.StickyBomb.Priming")
 if X.valid(b.obj) then b.obj:SetAbsOrigin(b.pos) end
 X.log("BOMB_STICK",m.h,e.target,e.record,b.at,b.pos,X.valid(b.obj))
end
function B.radius(i,base) return base*(C.first+(i-1)*C.growth) end
function B.tazer(a)
 local h,u=a:GetCaster(),a:GetCursorTarget()
 local o=X.original(a)
 if not X.valid(u) or not o then return end
 local id=X.particle("electric",nil,nil,u)
 local i=0
 u:EmitSound("Hero_Techies.ReactiveTazer.Cast")
 local base=o:GetSpecialValueFor("explosion_radius")
 local disarmDur=o:GetSpecialValueFor("disarm_duration")
 local tazerLvl=math.min(#C.pulseDamage,math.max(1,a:GetLevel() or 1))
 local gap=C.gap
 local duration=C.pulses*gap
 local start=X.now()
 X.log("TAZER_START",h,u,duration,gap)
 X.timer(h,gap,function()
  if not X.live(u) then return end
  i=i+1
  local p=u:GetAbsOrigin()
  local r=B.radius(i,base)+sfStat(h,"techies_4")
  local pulseDmg=C.pulseDamage[tazerLvl]*(1+sfStat(h,"techies_7")/100)
  u:EmitSound("Hero_Techies.ReactiveTazer.Detonate")
  X.log("PULSE",h,u,i,p,r,X.now()-start)
  local seen={}
  local function burst(p,r)
  X.pop("pulse",p,r) X.ring(h,p,r,.45)
  local count=math.ceil(2*math.pi*r/180)
  for n=1,count do
   local angle=2*math.pi*n/count
   X.pop("spark",GetGroundPosition(p+Vector(math.cos(angle),math.sin(angle),0)*r,h)+Vector(0,0,35))
  end
  for _,v in ipairs(X.all(h,p,r)) do
   if not seen[v] and v.winterFoe and not v:IsMagicImmune() then
    seen[v]=true
    if not BossImmunity.isBoss(v) then v:AddNewModifier(h,a,"modifier_disarmed",{duration=disarmDur}) end
    X.hurt(h,a,v,pulseDmg)
   end
  end
  end
  burst(p,r)
  local portals=require("winter.io_r7").getActivePortalList()
  for _,leg in ipairs(require("winter.spatial").residualRadii(p,r,portals)) do
   local c=leg.center
   burst(Vector(c.x,c.y,c.z or 0),leg.radius)
  end
  if i<C.pulses then return math.max(.01,start+gap*(i+1)-X.now()) end
 end,function() X.cut(id) end)
end
function B.cost(h)
 if not h or (h.IsNull and h:IsNull()) then return 0,0 end
 local hpFn=C.maximum and h.GetMaxHealth or h.GetHealth
 local mpFn=C.maximum and h.GetMaxMana or h.GetMana
 local hp=(type(hpFn)=="function" and tonumber(hpFn(h))) or 0
 local mp=(type(mpFn)=="function" and tonumber(mpFn(h))) or 0
 return math.ceil(hp*C.fraction),math.ceil(mp*C.fraction)
end
function B.jump(a)
 local h=a:GetCaster()
 local o=X.original(a)
 if not o then return end
 local id=h:GetPlayerOwnerID()
 local state={dest=a:GetCursorPosition(),id=DoUniqueString("jump")}
 h.wcJump=state
 local function notify(value)
  local pl=(id~=nil and id>=0 and PlayerResource and PlayerResource.GetPlayer) and PlayerResource:GetPlayer(id) or nil
  if pl then CustomGameEventManager:Send_ServerToPlayer(pl,"wc_aim",{active=value,token=state.id}) end
 end
 local function finish()
  if h.wcJump==state then h.wcJump=nil notify(0) X.log("JUMP_END",h,nil,h:GetHealth(),h:GetMana()) end
 end
 notify(1)
 local first=true
 local function hop()
  if not X.live(h) or not a or (a.IsNull and a:IsNull()) or not o or (o.IsNull and o:IsNull()) or state.stop or not a:IsActivated() or (a.IsHidden and a:IsHidden()) or h:IsStunned() or (h.IsHexed and h:IsHexed()) or h:IsRooted() or h:IsSilenced() then finish() return end
  local p=h:GetAbsOrigin()
  local hp,mp=B.cost(h)
  local d=state.dest-p d.z=0
  if first then mp=0 first=false
  elseif d:Length2D()<32 then d=h:GetForwardVector()*C.range
  else d=d:Normalized()*C.range end
  local okA,ArenaCfg=pcall(require,"winter.arena_cfg")
  local rawDest=p+d:Normalized()*math.min(C.range,d:Length2D())
  local clampedDest=(okA and ArenaCfg and ArenaCfg.clampPointToCourt) and ArenaCfg.clampPointToCourt(nil,rawDest) or rawDest
  local q=X.safe(h,p,clampedDest)
  if h:GetHealth()<=hp or h:GetMana()<mp or (q-p):Length2D()<32 then finish() return end
  h:SetForwardVector(d:Normalized())
  local fx=X.particle("trail",nil,nil,h)
  local arrived=false
  if not X.arc(h,a,h,q,C.time,C.height,function(pos)
   arrived=true
   local r=o:GetSpecialValueFor("radius")+sfStat(h,"techies_9")
   local dmg=o:GetSpecialValueFor("damage")+sfStat(h,"techies_8")
   local stun=o:GetSpecialValueFor("stun_duration")+sfStat(h,"techies_10")
   X.pop("blast",pos,r) h:EmitSound("Hero_Techies.Suicide")
   X.area(h,a,pos,r,dmg,stun)
   if not state.aimed then state.dest=pos+d:Normalized()*C.range end
   hop()
  end,function()
   X.cut(fx)
   if X.valid(h) then X.timer(h,.04,function() end,function() if not arrived and X.valid(h) then finish() end end) end
  end) then X.cut(fx) finish() return end
  h:StartGesture(ACT_DOTA_CAST_ABILITY_3) h:EmitSound("Hero_Techies.BlastOff.Cast")
  local before,old=h:GetHealth(),h:GetMana()
  h:SetHealth(before-hp) if mp>0 then h:SpendMana(mp,a) end
  X.log("JUMP_COST",h,nil,before-h:GetHealth(),old-h:GetMana(),q)
 end
 hop()
end
return B
