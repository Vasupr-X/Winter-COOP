local X=require("winter.pack_common")
local BossImmunity=require("winter.boss_immunity")
local C=require("winter.complex_cfg").waves
local W={}
local native={techies_sticky_bomb=1,techies_reactive_tazer=2,techies_suicide=3,techies_land_mines=4}
local DETONATION_TTL=5.0
local RECENT_BLAST_TTL=1.0
local STALE_MINE_TTL=600.0
local trackedEpoch=X.epoch
local mines={}
local detonatedByUnit={}
local detonatedByEntindex={}
local recentDetonations={}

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

local function clonePos(p)
 if not p then return Vector(0,0,0) end
 return Vector(p.x or 0,p.y or 0,p.z or 0)
end

local function dist2D(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end

local function syncEpoch()
 if trackedEpoch~=X.epoch then
  trackedEpoch=X.epoch
  mines={}
  detonatedByUnit={}
  detonatedByEntindex={}
  recentDetonations={}
 end
end

local function safeOwner(u)
 if u and u.GetOwnerEntity then return u:GetOwnerEntity() end
 return nil
end

local function safeOwnerID(u)
 if u and u.GetPlayerOwnerID then return u:GetPlayerOwnerID() end
 return nil
end

local function safeEntindex(u)
 if u and u.entindex then return u:entindex() end
 return nil
end

local function ownsMine(rec,h)
 if not rec or not h then return false end
 if rec.owner==h then return true end
 if rec.ownerID~=nil and rec.ownerID>=0 and h.GetPlayerOwnerID then
  local hid=h:GetPlayerOwnerID()
  if hid~=nil and hid>=0 and rec.ownerID==hid then return true end
 end
 return false
end

local function mineRadius(h,a)
 local r=a and a.GetSpecialValueFor and tonumber(a:GetSpecialValueFor("radius")) or 0
 if not r or r<=0 then r=500 end
 -- G4 Pinball knockback radius hook (native mine explosion radius still awaits L3 OVERRIDE_ABILITY_SPECIAL;
 -- remove +sfStat if native override later feeds GetSpecialValueFor("radius") to avoid double-counting).
 return math.max(400,r+sfStat(h,"techies_12"))
end

local function pruneDetonations(nowT)
 for u,entry in pairs(detonatedByUnit) do
  if nowT<entry.at or (nowT-entry.at)>DETONATION_TTL then detonatedByUnit[u]=nil end
 end
 for eid,entry in pairs(detonatedByEntindex) do
  if nowT<entry.at or (nowT-entry.at)>DETONATION_TTL then detonatedByEntindex[eid]=nil end
 end
 for i=#recentDetonations,1,-1 do
  local entry=recentDetonations[i]
  if nowT<entry.at or (nowT-entry.at)>RECENT_BLAST_TTL then table.remove(recentDetonations,i) end
 end
end

local function isEntityDetonated(unit,eid,nowT)
 local byUnit=unit~=nil and detonatedByUnit[unit] or nil
 if byUnit and nowT>=byUnit.at and (nowT-byUnit.at)<=DETONATION_TTL then return true end
 if eid~=nil then
  local byEid=detonatedByEntindex[eid]
  if byEid and nowT>=byEid.at and (nowT-byEid.at)<=DETONATION_TTL then
   if byEid.unit==unit or not X.valid(unit) or not X.live(unit) then return true end
  end
 end
 return false
end

local function markDetonated(unit,eid,owner,blastPos,radius,nowT)
 local entry={unit=unit,entindex=eid,owner=owner,pos=clonePos(blastPos),radius=radius,at=nowT}
 if unit~=nil then detonatedByUnit[unit]=entry end
 if eid~=nil then detonatedByEntindex[eid]=entry end
 recentDetonations[#recentDetonations+1]=entry
end

local function findMineByEntindex(h,eid)
 if eid==nil then return nil end
 for _,rec in pairs(mines) do
  if not rec.detonated and rec.entindex==eid and ownsMine(rec,h) then return rec end
 end
 return nil
end

local function findNearestMine(h,p,maxDist,wantDead)
 local best,bestDist=nil,maxDist
 for u,rec in pairs(mines) do
  if not rec.detonated and ownsMine(rec,h) then
   local isDead=(not X.valid(u)) or (not X.live(u))
   if isDead==wantDead then
    local mp=isDead and rec.pos or clonePos(u:GetAbsOrigin())
    if not isDead then rec.pos=mp end
    local d=dist2D(mp,p)
    if d<bestDist then
     best=rec
     bestDist=d
    end
   end
  end
 end
 return best,bestDist
end

local function findRecentSameFrameDetonation(h,vp,nowT)
 local best,bestDist=nil,math.huge
 for _,det in ipairs(recentDetonations) do
  if det.owner==h and det.at==nowT then
   local d=dist2D(det.pos,vp)
   if d<=det.radius+50 and d<bestDist then
    best=det
    bestDist=d
   end
  end
 end
 return best,bestDist
end

local detonateMineRecord

function W.observe(u)
 syncEpoch()
 if not u then return end
 local nowT=X.now()
 pruneDetonations(nowT)
 local existing=mines[u]
 if not X.valid(u) or not X.live(u) then
  if existing and not existing.detonated then
   local owner=existing.owner
   if X.valid(owner) and not owner.wcGone then
    local mod=owner.FindModifierByName and owner:FindModifierByName("modifier_winter_gifts") or nil
    if mod and mod.has and mod:has("techies",4) then
     detonateMineRecord(owner,mod,existing,nil)
    else
     mines[u]=nil
    end
   else
    mines[u]=nil
   end
  end
  return
 end
 if not u.GetUnitName or u:GetUnitName()~="npc_dota_techies_land_mine" then return end
 local eid=safeEntindex(u)
 if eid~=nil and detonatedByEntindex[eid] and detonatedByEntindex[eid].unit~=u then
  detonatedByEntindex[eid]=nil
 end
 local pos=clonePos(u:GetAbsOrigin())
 local oid=safeOwnerID(u)
 if existing and not existing.detonated then
  existing.pos=pos
  existing.owner=safeOwner(u) or existing.owner
  if oid~=nil and oid>=0 then existing.ownerID=oid end
  if eid~=nil then existing.entindex=eid end
  existing.seenAt=nowT
  existing.alive=true
 else
  mines[u]={unit=u,pos=pos,owner=safeOwner(u),ownerID=oid,entindex=eid,seenAt=nowT,alive=true,detonated=false,epoch=X.epoch}
 end
end
local function spawn(s,p,k,n,parent)
 s.seq=s.seq+1
 local v={p=GetGroundPosition(p,s.h),profile=C.profiles[k],source=k,r=0,n=n,t=X.now(),id=s.seq,chain=parent or s.seq}
 v.fx=X.particle("ring",v.p,1)
 table.insert(s.list,v)
 X.log("FRONT",s.h,nil,k,v.id,v.chain,n,v.p)
end
-- Circle intersections and nearest contacts of finite annuli.
local function contact(a,b,test)
 local d=b.p-a.p d.z=0
 local l=d:Length2D()
 local w=(a.profile[3]+b.profile[3])*.5
 if l>a.r+b.r+w or l<math.abs(a.r-b.r)-w then return end
 if l<.01 then test(a.p+Vector((a.r+b.r)*.5,0,0)) return end
 d=d/l
 local x=(l*l+a.r*a.r-b.r*b.r)/(2*l)
 if math.abs(x)>a.r then
  local sign=a.r<b.r and l<b.r and -1 or 1
  local y=l+(a.r>b.r and l<a.r and 1 or -1)*b.r
  test(a.p+d*(sign*a.r+y)*.5)
 else
  local v=Vector(-d.y,d.x,0)*math.sqrt(math.max(0,a.r*a.r-x*x))
  test(a.p+d*x+v) test(a.p+d*x-v)
 end
end
local function classify(n)
 local tier=0
 for i,b in ipairs(C.tiers) do if n>=b[1] then tier=i end end
 return tier
end
function W.check()
 local function count(d,r1,r2)
  local n=0
  contact({p=Vector(0,0,0),r=r1,profile=C.profiles[1]},{p=Vector(d,0,0),r=r2,profile=C.profiles[2]},function(p)
   assert(math.abs(p:Length2D()-r1)<=30) n=n+1
  end)
  return n
 end
 assert(count(180,100,100)==2 and count(400,100,100)==0 and count(0,200,40)==0 and count(0,210,210)==1)
 assert(classify(49)==0 and classify(50)==1 and classify(150)==2 and classify(400)==3 and classify(1000)==4)
 assert(C.damage+C.child<1 and C.child<1)
 local lab=require("winter.lab") local n=0
 for _,pair in pairs(require("winter.catalog").approved) do
  local a,b=unpack(pair) local id=lab.pairs[a..":"..b]
  assert(id and lab.pairs[b..":"..a]==id and require("winter.synthesis").supported[id])
  assert(lab.index[a].hero~=lab.index[b].hero)
  n=n+1
 end
 assert(n==63)
 print("[WC] wave geometry and synthesis catalog OK")
end
local function step(s)
 local t=X.now() local list=s.list
 for i=#list,1,-1 do
  local v=list[i] local c=v.profile
  v.r=(t-v.t)*c[2] v.energy=v.n*math.max(0,1-(t-v.t)*c[4])
  if v.r>c[1] or v.energy<=0 then X.cut(v.fx) table.remove(list,i)
  else
   ParticleManager:SetParticleControl(v.fx,1,Vector(v.r,v.r,v.r))
   ParticleManager:SetParticleControl(v.fx,2,Vector(255,60+35*v.source,220)*(v.energy/v.n))
  end
 end
 local candidates={}
 local function test(p)
  local total,group=0,{}
  for _,v in ipairs(list) do
   if math.abs((v.p-p):Length2D()-v.r)<=v.profile[3]*.5+.01 then
    total=total+v.energy group[#group+1]=v
   end
  end
  if #group>=2 then
   s.peak=math.max(total,s.peak)
   if total>=C.tiers[1][1] then candidates[#candidates+1]={p=p,group=group,total=total} end
  end
 end
 for i=1,#list-1 do for j=i+1,#list do contact(list[i],list[j],test) end end
 table.sort(candidates,function(a,b) return a.total>b.total end)
 for _,hit in ipairs(candidates) do
  local n,count,chain,ids=0,0,nil,{}
  for _,v in ipairs(hit.group) do if v.energy>0 then
   n=n+v.energy count=count+1 chain=chain or v.chain ids[#ids+1]=v.id
  end end
  if count>=2 and n>=C.tiers[1][1] then
   for _,v in ipairs(hit.group) do v.energy=0 end
   local tier=classify(n)
   local nuclear=tier==#C.tiers
   local p=GetGroundPosition(hit.p,s.h) local b=C.tiers[tier]
   s.count=s.count+1
   if nuclear then s.nukes=s.nukes+1 end
   X.pop(b[3],p,b[2]) X.pop("spark",p,b[2]) X.ring(s.h,p,b[2],.4)
   EmitSoundOnLocationWithCaster(p,"Hero_Techies.StickyBomb.Detonate",s.h)
   X.log("CRITICAL",s.h,nil,table.concat(ids,","),tier,n,p)
   s.secondary=true
   local ok,msg=pcall(X.area,s.h,s.h:FindAbilityByName("techies_land_mines"),p,b[2],n*C.damage)
   s.secondary=false
   if not ok then error(msg) end
   if not nuclear then spawn(s,p,5,n*C.child,chain) end
  end
 end
 for i=#list,1,-1 do if list[i].energy==0 then X.cut(list[i].fx) table.remove(list,i) end end
end
-- R7 §17.3.15: Techies Gift 4 Proximity Mine Pinball Knockback (replaces cancelled nuclear energy waves).
W.MINE_CFG = {
 speed = 1250, -- [П]
 height = 200, -- [П]
 maxDistFactor = 1.20, -- 600 at 500 blast radius [П]
 fullForceInner = 150, -- [П]
 edgeForceRatio = 0.50, -- [П]
 nextMineTolerance = 1.15, -- +15% distance tolerance to reach next live mine [П]
 maxChainHops = 6, -- anti-loop guard
}

-- Pure-Lua testable knockback vector & mine-to-mine steering helper (R7 §17.3.15).
function W.computeMineKnockback(blastPos, targetPos, blastRadius, otherMines)
 blastRadius = math.max(100, tonumber(blastRadius) or 500)
 local dx = (targetPos.x or 0) - (blastPos.x or 0)
 local dy = (targetPos.y or 0) - (blastPos.y or 0)
 local dist = math.sqrt(dx * dx + dy * dy)
 local maxDist = blastRadius * W.MINE_CFG.maxDistFactor
 local frac = 1.0
 if dist > W.MINE_CFG.fullForceInner then
  local t = math.min(1.0, (dist - W.MINE_CFG.fullForceInner) / math.max(1, blastRadius - W.MINE_CFG.fullForceInner))
  frac = 1.0 - (1.0 - W.MINE_CFG.edgeForceRatio) * t
 end
 local knockDist = maxDist * frac
 local reachMax = knockDist * W.MINE_CFG.nextMineTolerance

 -- Pick nearest reachable live Proximity Mine (excluding the detonating blastPos)
 local bestMine, bestMineDist = nil, 1e9
 for _, mPos in ipairs(otherMines or {}) do
  local mdx = (mPos.x or 0) - (targetPos.x or 0)
  local mdy = (mPos.y or 0) - (targetPos.y or 0)
  local md = math.sqrt(mdx * mdx + mdy * mdy)
  local sepFromBlast = math.sqrt(((mPos.x or 0) - (blastPos.x or 0))^2 + ((mPos.y or 0) - (blastPos.y or 0))^2)
  if sepFromBlast > 80 and md >= 60 and md <= reachMax and md < bestMineDist then
   bestMineDist = md
   bestMine = mPos
  end
 end
 if bestMine then
  return { x = bestMine.x, y = bestMine.y, z = bestMine.z or targetPos.z or 0 }, true, bestMineDist
 end
 local dirX, dirY = 1, 0
 if dist > 1 then dirX, dirY = dx / dist, dy / dist end
 return { x = (targetPos.x or 0) + dirX * knockDist, y = (targetPos.y or 0) + dirY * knockDist, z = targetPos.z or 0 }, false, knockDist
end

local function launchPinball(h, a, v, blastPos, radius, otherMines)
 local nowT = X.now()
 local active = v.wcMinePinballActive == true
 if not active and (v.wcMineHopResetAt or 0) < nowT then
  v.wcMineChainHops = 0
  v.wcMineHops = 0
 end
 local curHops = v.wcMineChainHops or v.wcMineHops or 0
 if curHops >= W.MINE_CFG.maxChainHops then return false end
 if not X.live(v) or v.wcPractice or v.wcRiding or v:IsCurrentlyHorizontalMotionControlled() or v:IsCurrentlyVerticalMotionControlled() then
  return false
 end
 if active then
  local prevMod = v.wcMineFlightMod
  if X.valid(prevMod) then
   prevMod:Destroy()
   v.wcMineFlightMod = nil
  else
   v.wcMineFlightMod = nil
   if v:HasModifier("modifier_wc_flight") then
    return false
   end
  end
 elseif v:HasModifier("modifier_wc_flight") then
  return false
 end

 local nextHops = curHops + 1
 local token = (v.wcMinePinballToken or 0) + 1
 v.wcMinePinballToken = token
 v.wcMinePinballActive = true
 v.wcMineChainHops = nextHops
 v.wcMineHops = nextHops
 v.wcMineHopResetAt = nowT + 4.0

 local vp = v:GetAbsOrigin()
 local destTbl, toMine, d = W.computeMineKnockback(blastPos, vp, radius, otherMines)
 local groundVp = GetGroundPosition(vp, v)
 local dest = X.safe(v, groundVp, Vector(destTbl.x, destTbl.y, destTbl.z))
 local dur = math.max(0.18, math.min(0.65, d / W.MINE_CFG.speed))

 local ok = X.arc(h, a, v, dest, dur, W.MINE_CFG.height, function()
  if v.wcMinePinballToken ~= token then return end
 end, function()
  if v.wcMinePinballToken ~= token then return end
  v.wcMinePinballActive = false
  v.wcMineFlightMod = nil
  v.wcMineChainHops = 0
  v.wcMineHops = 0
  v.wcMineHopResetAt = 0
 end)

 if not ok then
  if v.wcMinePinballToken == token then
   v.wcMinePinballActive = false
   v.wcMineFlightMod = nil
   v.wcMineChainHops = curHops
   v.wcMineHops = curHops
  end
  return false
 end

 if v.wcMinePinballToken == token and v.wcMinePinballActive and v.FindModifierByName then
  v.wcMineFlightMod = v:FindModifierByName("modifier_wc_flight")
 end
 X.log("MINE_PINBALL", h, v, toMine and "to_mine" or "radial", math.floor(d))
 return true
end

function W.mineKnockback(h, a, blastPos, radius, sourceMine)
 syncEpoch()
 local bp = clonePos(blastPos)
 local otherMines = {}
 for u, rec in pairs(mines) do
  if not rec.detonated and X.valid(u) and X.live(u) and u ~= sourceMine and ownsMine(rec, h) then
   local mp = clonePos(u:GetAbsOrigin())
   rec.pos = mp
   otherMines[#otherMines + 1] = { x = mp.x, y = mp.y, z = mp.z }
  end
 end
 local victims = X.all(h, bp, radius, true)
 for _, v in ipairs(victims) do
  local isEnemy = v.winterFoe == true
  local isAllyHero = v:IsRealHero() and not v:IsIllusion() and v:GetTeamNumber() == h:GetTeamNumber()
  if X.live(v) and (isEnemy or isAllyHero) and not BossImmunity.isBoss(v) then
   launchPinball(h, a, v, bp, radius, otherMines)
  end
 end
end

detonateMineRecord = function(h, m, rec, ability)
 if not rec or rec.detonated then return false end
 local nowT = X.now()
 local unit = rec.unit
 local eid = rec.entindex
 if isEntityDetonated(unit, eid, nowT) then
  rec.detonated = true
  mines[unit] = nil
  return false
 end
 local blastPos = clonePos(rec.pos)
 local a = ability or (h.FindAbilityByName and h:FindAbilityByName("techies_land_mines")) or nil
 local radius = mineRadius(h, a)
 markDetonated(unit, eid, h, blastPos, radius, nowT)
 rec.detonated = true
 mines[unit] = nil
 if m then
  m.lastBlast = m.lastBlast or {}
  m.lastBlast[4] = nowT
 end
 W.mineKnockback(h, a, blastPos, radius, unit)
 return true
end

function W.tick(m, _, h, on)
 syncEpoch()
 h = h or (m and m.h)
 on = on or (m and m.on)
 if not X.valid(h) or h.wcGone then return end
 local nowT = X.now()
 pruneDetonations(nowT)
 local g4Enabled = on and on[4] == 1
 local toDetonate = {}
 for u, rec in pairs(mines) do
  local valid = X.valid(u)
  local alive = valid and X.live(u)
  if alive then
   rec.pos = clonePos(u:GetAbsOrigin())
   rec.owner = safeOwner(u) or rec.owner
   local oid = safeOwnerID(u)
   if oid ~= nil and oid >= 0 then rec.ownerID = oid end
   local eid = safeEntindex(u)
   if eid ~= nil then rec.entindex = eid end
   rec.seenAt = nowT
   rec.alive = true
  elseif not rec.detonated then
   if ownsMine(rec, h) then
    if g4Enabled then
     toDetonate[#toDetonate + 1] = rec
    else
     mines[u] = nil
    end
   elseif (not X.valid(rec.owner) or rec.owner.wcGone) and (nowT < rec.seenAt or (nowT - rec.seenAt) > STALE_MINE_TTL) then
    mines[u] = nil
   end
  else
   mines[u] = nil
  end
 end
 if #toDetonate > 0 then
  table.sort(toDetonate, function(a, b) return (a.entindex or 0) < (b.entindex or 0) end)
  local a = h.FindAbilityByName and h:FindAbilityByName("techies_land_mines") or nil
  for _, rec in ipairs(toDetonate) do
   detonateMineRecord(h, m, rec, a)
  end
 end
end

function W.emit(h,p,k,damage,sourceMine)
 -- R7 §17.3.15: Only Proximity Mines (k==4) trigger Mine Pinball Knockback; old nuclear waves are cancelled.
 syncEpoch()
 local m=h:FindModifierByName("modifier_winter_gifts")
 if not m or not m:has("techies",4) or k~=4 then return end
 local a=h:FindAbilityByName("techies_land_mines")
 local radius=mineRadius(h,a)
 local src=sourceMine
 if not src then
  local deadRec=findNearestMine(h,p,math.max(700,radius+100),true)
  if deadRec then
   detonateMineRecord(h,m,deadRec,a)
   return
  end
  local liveRec=findNearestMine(h,p,math.max(700,radius+100),false)
  if liveRec then src=liveRec.unit end
 end
 W.mineKnockback(h,a,p,radius,src)
end
function W.hurt(m,e,h,on)
 syncEpoch()
 if not on or on[4]~=1 or not X.valid(e.inflictor) or not X.valid(e.unit) or e.unit==h then return end
 local a=e.inflictor local k=native[a:GetAbilityName()]
 if not k or (m.fronts and m.fronts.secondary) or m.customBlast then return end
 local src=e.attacker
 local caster=a.GetCaster and a:GetCaster() or nil
 local srcValid=X.valid(src)
 if k==4 then
  local srcRec=src~=nil and mines[src] or nil
  local ownsSrc=(src==h) or (caster==h) or (srcValid and src.GetOwnerEntity and src:GetOwnerEntity()==h) or (srcRec~=nil and ownsMine(srcRec,h))
  if not ownsSrc then return end
  local nowT=X.now()
  pruneDetonations(nowT)
  local landMines=(h.FindAbilityByName and h:FindAbilityByName("techies_land_mines")) or a
  local radius=mineRadius(h,landMines)
  local vp=e.unit:GetAbsOrigin()
  if src~=nil and src~=h then
   local srcEid=(srcRec and srcRec.entindex) or (srcValid and safeEntindex(src)) or nil
   if isEntityDetonated(src,srcEid,nowT) then return end
   local rec=srcRec or (srcEid~=nil and findMineByEntindex(h,srcEid)) or nil
   if rec then
    detonateMineRecord(h,m,rec,landMines)
    return
   end
   if srcValid then
    local p=clonePos(src:GetAbsOrigin())
    markDetonated(src,srcEid,h,p,radius,nowT)
    m.lastBlast=m.lastBlast or {} m.lastBlast[4]=nowT
    W.mineKnockback(h,landMines,p,radius,src)
    return
   end
  end
  local maxSearch=math.max(700,radius+100)
  local deadRec,deadDist=findNearestMine(h,vp,maxSearch,true)
  local recentDet,recentDist=findRecentSameFrameDetonation(h,vp,nowT)
  if recentDet and (not deadRec or recentDist<deadDist) then return end
  if deadRec then
   detonateMineRecord(h,m,deadRec,landMines)
   return
  end
  if recentDet then return end
  local liveRec=findNearestMine(h,vp,maxSearch,false)
  if liveRec then
   detonateMineRecord(h,m,liveRec,landMines)
   return
  end
  local key="4:"..tostring(safeEntindex(h))
  m.nativeAt=m.nativeAt or {}
  if m.nativeAt[key]==nowT then return end
  m.nativeAt[key]=nowT
  m.lastBlast=m.lastBlast or {} m.lastBlast[4]=nowT
  W.mineKnockback(h,landMines,clonePos(vp),radius,nil)
  return
 end
 if not srcValid or (src~=h and src:GetOwnerEntity()~=h and caster~=h) then return end
 local key=k..":"..tostring(src:entindex())
 m.nativeAt=m.nativeAt or {}
 if m.nativeAt[key]==X.now() then return end
 m.nativeAt[key]=X.now()
 local p=src:GetAbsOrigin()
 if k==1 and src==h then p=e.unit:GetAbsOrigin() end
 m.lastBlast=m.lastBlast or {} m.lastBlast[k]=X.now()
 if k==2 and X.live(m.carrier) then p=m.carrier:GetAbsOrigin() end
 W.emit(h,p,k,math.max(a:GetSpecialValueFor("damage"),e.original_damage or 0))
end
-- Pinball starts on actual mine detonation (hurt or observed mine death/removal).
function W.cast() end
function W.status() return "Proximity Mines • Pinball" end
return W
