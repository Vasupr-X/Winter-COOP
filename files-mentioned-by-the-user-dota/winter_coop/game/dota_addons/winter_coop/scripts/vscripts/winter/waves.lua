local X=require("winter.pack_common")
local C=require("winter.complex_cfg").waves
local W={}
local native={techies_sticky_bomb=1,techies_reactive_tazer=2,techies_suicide=3,techies_land_mines=4}
local mines={}
function W.observe(u)
 if u:GetUnitName()=="npc_dota_techies_land_mine" then mines[u]=true end
end
local function origin(h,p)
 local nearest,dist=nil,700
 for u in pairs(mines) do
  if not X.valid(u) then mines[u]=nil
  elseif u:GetOwnerEntity()==h or u:GetPlayerOwnerID()==h:GetPlayerOwnerID() then
   local d=(u:GetAbsOrigin()-p):Length2D()
   if d<dist then nearest=u dist=d end
  end
 end
 return nearest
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

function W.mineKnockback(h, a, blastPos, radius, sourceMine)
 local otherMines = {}
 for u in pairs(mines) do
  if not X.valid(u) or not X.live(u) then mines[u] = nil
  elseif u ~= sourceMine and (u:GetOwnerEntity() == h or u:GetPlayerOwnerID() == h:GetPlayerOwnerID()) then
   local mp = u:GetAbsOrigin()
   otherMines[#otherMines + 1] = { x = mp.x, y = mp.y, z = mp.z }
  end
 end
 local victims = X.all(h, blastPos, radius, true)
 for _, v in ipairs(victims) do
  local isEnemy = v.winterFoe == true
  local isAllyHero = v:IsRealHero() and not v:IsIllusion() and v:GetTeamNumber() == h:GetTeamNumber()
  if X.live(v) and (isEnemy or isAllyHero) and not v.boss then
   local nowT = X.now()
   if (v.wcMineHopResetAt or 0) < nowT then v.wcMineHops = 0 end
   if (v.wcMineHops or 0) < W.MINE_CFG.maxChainHops then
    v.wcMineHops = (v.wcMineHops or 0) + 1
    v.wcMineHopResetAt = nowT + 4.0
    local vp = v:GetAbsOrigin()
    local destTbl, toMine, d = W.computeMineKnockback(blastPos, vp, radius, otherMines)
    local dest = X.safe(v, vp, Vector(destTbl.x, destTbl.y, destTbl.z))
    local dur = math.max(0.18, math.min(0.65, d / W.MINE_CFG.speed))
    X.arc(h, a, v, dest, dur, W.MINE_CFG.height, function() end)
    X.log("MINE_PINBALL", h, v, toMine and "to_mine" or "radial", math.floor(d))
   end
  end
 end
end

function W.emit(h,p,k,damage)
 -- R7 §17.3.15: Only Proximity Mines (k==4) trigger Mine Pinball Knockback; old nuclear waves are cancelled.
 local m=h:FindModifierByName("modifier_winter_gifts")
 if not m or not m:has("techies",4) or k~=4 then return end
 local a=h:FindAbilityByName("techies_land_mines")
 local radius=math.max(400,a and a:GetSpecialValueFor("radius") or 500)
 W.mineKnockback(h,a,p,radius,origin(h,p))
end
function W.hurt(m,e,h,on)
 if on[4]~=1 or not X.valid(e.inflictor) or not X.valid(e.unit) or e.unit==h then return end
 local a=e.inflictor local k=native[a:GetAbilityName()]
 if not k or (m.fronts and m.fronts.secondary) or m.customBlast then return end
 local src=e.attacker
 if not X.valid(src) or (src~=h and src:GetOwnerEntity()~=h and a:GetCaster()~=h) then return end
 if k==4 and src==h then src=origin(h,e.unit:GetAbsOrigin()) or src end
 local key=k..":"..tostring(src:entindex())
 m.nativeAt=m.nativeAt or {}
 if m.nativeAt[key]==X.now() then return end
 m.nativeAt[key]=X.now()
 local p=src:GetAbsOrigin()
 if k==1 and src==h then p=e.unit:GetAbsOrigin() end
 if k==4 and src==h then p=e.unit:GetAbsOrigin() end
 m.lastBlast=m.lastBlast or {} m.lastBlast[k]=X.now()
 if k==2 and X.live(m.carrier) then p=m.carrier:GetAbsOrigin() end
 W.emit(h,p,k,math.max(a:GetSpecialValueFor("damage"),e.original_damage or 0))
end
function W.cast(m,e,h,on)
 if e.unit~=h or on[4]~=1 then return end
 local a=e.ability local k=native[a:GetAbilityName()]
 if not k or k==4 then return end
 local carrier=e.target or a:GetCursorTarget() or h
 local p=a:GetCursorPosition()
 local delay
 if k==1 then delay=a:GetSpecialValueFor("duration")+(p-h:GetAbsOrigin()):Length2D()/1000
 elseif k==2 then m.carrier=carrier delay=a:GetSpecialValueFor("duration")
 elseif k==3 then delay=a:GetSpecialValueFor("duration") end
 local start=X.now()
 X.timer(h,math.max(.15,delay)+.12,function()
  if not X.valid(a) or not X.valid(m) or not X.live(h) then return end
  if m.lastBlast and (m.lastBlast[k] or -1)>=start then return end
  if k==2 and X.live(carrier) then p=carrier:GetAbsOrigin() elseif k==3 then p=h:GetAbsOrigin() end
  W.emit(h,p,k,a:GetSpecialValueFor("damage"))
 end)
end
function W.status(m)
 local s=m.fronts local sum=0
 for _,v in ipairs(s and s.list or {}) do sum=sum+(v.energy or v.n) end
 return ("Waves %d | E %.1f | detonations %d | peak %.1f | nuclear %d"):format(s and #s.list or 0,sum,s and s.count or 0,s and s.peak or 0,s and s.nukes or 0)
end
return W