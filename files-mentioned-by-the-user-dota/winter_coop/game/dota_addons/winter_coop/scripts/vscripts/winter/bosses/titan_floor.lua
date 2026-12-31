-- Hammer owns the brush entities. Never enqueue them for entity cleanup.
-- The invisible nav sheet is independent of the visible, moving floor.
local ArenaCfg=require("winter.arena_cfg")
local F={}
F.ASSETS={
 cracksFx="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_cracks.vpcf",
 rubbleFx="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_debris_large.vpcf",
 dustFx="particles/generic_gameplay/dust_impact.vpcf",
 dustLargeFx="particles/generic_gameplay/dust_impact_large.vpcf",
 abyssMistFx="particles/creatures/aghanim/aghanim_self_frost_mist.vpcf",
}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function ground(p) return GetGroundPosition(Vector(p.x,p.y,256),nil) end
local function valid(u) return u and not u:IsNull() end
local function clamp(x,lo,hi)
 if x<lo then return lo end
 if x>hi then return hi end
 return x
end
local function dist2D(a,b)
 local dx=(a.x or 0)-(b.x or 0)
 local dy=(a.y or 0)-(b.y or 0)
 return math.sqrt(dx*dx+dy*dy)
end
local function hasParticleOwner(mgr)
 return mgr and mgr.trackParticle and mgr.releaseParticle
end
local function resolveOwner(t,mgr)
 if hasParticleOwner(mgr) then return mgr end
 if t and hasParticleOwner(t.mgr) then return t.mgr end
 return nil
end
local function setColor(t,col)
 if valid(t.brush) and t.brush.SetRenderColor and col then
  t.brush:SetRenderColor(col[1],col[2],col[3])
 end
end
local SOUND_CAST="Hero_ElderTitan.EarthSplitter.Cast"
local SOUND_DESTROY="Hero_ElderTitan.EarthSplitter.Destroy"
local function maybeShake(st,pos,amp,freq,dur,radius,time)
 if not ScreenShake then return false end
 local tNow=time or now()
 local minInt=(st and st.cfg and st.cfg.screenShakeMinInterval) or 0.12
 local last=st and st.lastShakeAt
 if last and (tNow-last)<minInt then return false end
 if st then st.lastShakeAt=tNow end
 ScreenShake(pos,amp,freq,dur,radius,0,false)
 return true
end
local function maybeSound(st,pos,snd,time)
 if not EmitSoundOnLocationWithCaster or not snd then return false end
 local tNow=time or now()
 local minInt=math.max((st and st.cfg and st.cfg.screenShakeMinInterval) or 0.12,0.15)
 local lastMap=st and st.lastFloorSoundAt
 if st and not lastMap then
  lastMap={}
  st.lastFloorSoundAt=lastMap
 end
 local last=lastMap and lastMap[snd]
 if last and (tNow-last)<minInt then return false end
 if lastMap then lastMap[snd]=tNow end
 local caster=(st and st.boss and not st.boss:IsNull()) and st.boss or nil
 EmitSoundOnLocationWithCaster(pos,snd,caster)
 return true
end
function F.precache(ctx)
 PrecacheResource("particle",F.ASSETS.cracksFx,ctx)
 PrecacheResource("particle",F.ASSETS.rubbleFx,ctx)
 PrecacheResource("particle",F.ASSETS.dustFx,ctx)
 PrecacheResource("particle",F.ASSETS.dustLargeFx,ctx)
 PrecacheResource("particle",F.ASSETS.abyssMistFx,ctx)
end
function F.isDestructible(t)
 return t~=nil and valid(t.brush) and t.destructible~=false
end
local function spawnBurst(path,pos,cp1)
 local burstId=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(burstId,0,pos)
 if cp1 then
  ParticleManager:SetParticleControl(burstId,1,cp1)
 end
 ParticleManager:ReleaseParticleIndex(burstId)
end
local function spawnEdgeDust(t,pulseIdx)
 local z=(t.center.z or 0)+3
 if (pulseIdx or 0)%2==0 then
  local e=t.halfSize*0.78
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x+e,t.center.y,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x-e,t.center.y,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x,t.center.y+e,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x,t.center.y-e,z))
 else
  local d=t.halfSize*0.65
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x+d,t.center.y+d,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x-d,t.center.y-d,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x+d,t.center.y-d,z))
  spawnBurst(F.ASSETS.dustFx,Vector(t.center.x-d,t.center.y+d,z))
 end
end
local function spawnPersistent(t,mgr,path,pos,cp1)
 local owner=resolveOwner(t,mgr)
 if owner then
  local trackedId=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
  ParticleManager:SetParticleControl(trackedId,0,pos)
  if cp1 then
   ParticleManager:SetParticleControl(trackedId,1,cp1)
  end
  owner:trackParticle(trackedId)
  return {id=trackedId,owner=owner}
 end
 local untrackedId=ParticleManager:CreateParticle(path,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(untrackedId,0,pos)
 if cp1 then
  ParticleManager:SetParticleControl(untrackedId,1,cp1)
 end
 return {id=untrackedId,owner=nil}
end
local function releasePersistent(entry)
 if not entry or not entry.id then return end
 if entry.owner then
  entry.owner:releaseParticle(entry.id)
 else
  local rawId=entry.id
  ParticleManager:DestroyParticle(rawId,true)
  ParticleManager:ReleaseParticleIndex(rawId)
 end
end
local function clearWarnParticles(t)
 local entries=t.warnFxEntries
 t.warnFxEntries=nil
 t.warnFx={}
 t.crack=nil
 if entries then
  for _,entry in ipairs(entries) do
   releasePersistent(entry)
  end
 end
end
local function releaseChasmFx(t)
 local entry=t.chasmFxEntry
 t.chasmFxEntry=nil
 t.chasmFx=nil
 if entry then
  releasePersistent(entry)
 end
end
local function activateWarningVisual(t,cfg,mgr)
 local c=cfg or t.cfg or {}
 t.state="warning"
 t.warnStage=1
 setColor(t,c.warnStage1Color or {215,210,205})
 if not t.warnFxEntries or #t.warnFxEntries==0 then
  local entry=spawnPersistent(t,mgr,F.ASSETS.cracksFx,t.center+Vector(0,0,3),Vector(t.halfSize,t.halfSize,0))
  t.warnFxEntries={entry}
  t.warnFx={entry.id}
  t.crack=t.warnFx[1]
 end
end
local function input(t,command)
 DoEntFireByInstanceHandle(t.brush,command,"",0,nil,nil)
end
local function getArenaEt()
 local prof=ArenaCfg and ArenaCfg.active and ArenaCfg.active()
 return (prof and prof.et) or {}
end
local function boundsFromHalf(h)
 if math.abs(h-math.floor(h))>1e-6 then
  local cnt=math.floor(h*2+1+0.5)
  return 0,cnt-1,cnt,(cnt-1)*0.5
 end
 return -h,h,2*h+1,0
end
local function resolveGridBounds(c,st)
 local stMin,stMax=st and st.gridMin,st and st.gridMax
 local cMin,cMax=c and c.gridMin,c and c.gridMax
 local stHalf,cHalf=st and st.gridHalf,c and c.gridHalf
 if stMin~=nil and stMax~=nil then
  local cnt=stMax-stMin+1
  return stMin,stMax,cnt,(stMin+stMax)*0.5
 end
 if stHalf~=nil then
  if cMin~=nil and cMax~=nil and math.abs((cMax-cMin)-stHalf*2)<1e-6 then
   local cnt=cMax-cMin+1
   return cMin,cMax,cnt,(cMin+cMax)*0.5
  end
  return boundsFromHalf(stHalf)
 end
 if cMin~=nil and cMax~=nil then
  if cHalf~=nil and math.abs((cMax-cMin)-cHalf*2)>1e-6 then
   return boundsFromHalf(cHalf)
  end
  local cnt=cMax-cMin+1
  return cMin,cMax,cnt,(cMin+cMax)*0.5
 end
 if cHalf~=nil then
  return boundsFromHalf(cHalf)
 end
 local et=getArenaEt()
 if et.gridMin~=nil and et.gridMax~=nil then
  local cnt=et.gridMax-et.gridMin+1
  return et.gridMin,et.gridMax,cnt,(et.gridMin+et.gridMax)*0.5
 end
 return boundsFromHalf(et.gridHalf or 2)
end
local function gridSpec(st)
 local c=(st and st.cfg) or {}
 local et=getArenaEt()
 local gridMin,gridMax,gridCount,centerIdx=resolveGridBounds(c,st)
 local gridHalf=(gridMax-gridMin)*0.5
 local tileSize=(st and st.tileSize) or c.tileSize or et.tileSize or 480
 local floorZ=c.floorZ or et.floorZ or -128
 local brushMidZ=c.brushMidZ or et.brushMidZ or -168
 local center=(st and st.center) or Vector(0,0,floorZ)
 local margin=c.pitMargin or c.footRadius or 56
 local etMin=(et.gridMin~=nil) and et.gridMin or -(et.gridHalf or 2)
 local etMax=(et.gridMax~=nil) and et.gridMax or (et.gridHalf or 2)
 local sameProfileGrid=(gridMin==etMin) and (gridMax==etMax) and (tileSize==et.tileSize)
 local halfAperture=gridCount*tileSize*0.5
 local rimWidth=c.rimWidth or (sameProfileGrid and et.rimWidth or nil)
 local fallbackRim=halfAperture+math.min(tileSize*0.5,math.max(96,(rimWidth or tileSize)*0.5))
 local rimOffset=c.rimCenterOffset or (sameProfileGrid and et.rimCenterOffset or nil) or fallbackRim
 return gridHalf,tileSize,center,floorZ,brushMidZ,margin,rimOffset,gridMin,gridMax,gridCount,centerIdx
end
local function tileBlockedForTitan(t)
 if not t then return false end
 return t.collapsed==true or t.state=="collapsed" or t.state=="rising" or t.rise~=nil
end
local function findTileByGrid(st,col,row)
 local tiles=(st and st.tiles) or nil
 if not tiles then return nil end
 local direct=tiles["et_tile_"..tostring(col).."_"..tostring(row)]
 if direct and direct.gx==col and direct.gy==row then return direct end
 for _,t in pairs(tiles) do
  if t.gx==col and t.gy==row then return t end
 end
 return nil
end
local function tileCenterXY(t,center,tileSize,centerIdx)
 local ci=centerIdx or 0
 local tx=(t.center and t.center.x) or (center.x+((t.gx or 0)-ci)*tileSize)
 local ty=(t.center and t.center.y) or (center.y+((t.gy or 0)-ci)*tileSize)
 return tx,ty
end
local function tileHalfSize(t,tileSize)
 return (t and t.halfSize) or (tileSize*0.5)
end
local function pointInBlockedTile(px,py,t,center,tileSize,margin,centerIdx)
 local tx,ty=tileCenterXY(t,center,tileSize,centerIdx)
 local half=tileHalfSize(t,tileSize)
 local dx=math.max(0,math.abs(px-tx)-half)
 local dy=math.max(0,math.abs(py-ty)-half)
 if dx==0 and dy==0 then return true end
 if margin>0 and (dx*dx+dy*dy)<(margin*margin) then return true end
 return false
end
local function pointInExpandedTile(px,py,t,center,tileSize,margin,centerIdx)
 local tx,ty=tileCenterXY(t,center,tileSize,centerIdx)
 local half=tileHalfSize(t,tileSize)
 local dx=math.max(0,math.abs(px-tx)-half)
 local dy=math.max(0,math.abs(py-ty)-half)
 if dx==0 and dy==0 then return true end
 if margin>0 and (dx*dx+dy*dy)<=(margin*margin) then return true end
 return false
end
local function segmentHitsExpandedBox(ax,ay,bx,by,cx,cy,halfExt)
 local minX,maxX=cx-halfExt,cx+halfExt
 local minY,maxY=cy-halfExt,cy+halfExt
 local dx,dy=bx-ax,by-ay
 local tmin,tmax=0,1
 if math.abs(dx)<1e-8 then
  if ax<=minX or ax>=maxX then return false end
 else
  local inv=1/dx
  local t1,t2=(minX-ax)*inv,(maxX-ax)*inv
  if t1>t2 then t1,t2=t2,t1 end
  if t1>tmin then tmin=t1 end
  if t2<tmax then tmax=t2 end
  if tmin>=tmax then return false end
 end
 if math.abs(dy)<1e-8 then
  if ay<=minY or ay>=maxY then return false end
 else
  local inv=1/dy
  local t1,t2=(minY-ay)*inv,(maxY-ay)*inv
  if t1>t2 then t1,t2=t2,t1 end
  if t1>tmin then tmin=t1 end
  if t2<tmax then tmax=t2 end
  if tmin>=tmax then return false end
 end
 return tmax>tmin
end
local function bumpRevision(st)
 if st then st.floorRevision=(st.floorRevision or 0)+1 end
end
function F.mount(t,c,mgr)
 local et=getArenaEt()
 local expectedTileSize=et.tileSize or 480
 local tileSize=(c and c.tileSize) or expectedTileSize
 local brushMidZ=(c and c.brushMidZ) or et.brushMidZ or -168
 local floorZ=(c and c.floorZ) or et.floorZ or -128
 local _,_,_,centerIdx=resolveGridBounds(c,nil)
 local b=Entities:FindByName(nil,t.id)
 if not valid(b) then
  for _,u in ipairs(Entities:FindAllByClassname("func_brush")) do
   if u:GetName():sub(-#t.id)==t.id then b=u break end
  end
 end
 t.home=Vector((t.gx-centerIdx)*tileSize,(t.gy-centerIdx)*tileSize,brushMidZ)
 t.center=t.home+Vector(0,0,floorZ-brushMidZ)
 if not valid(b) or (b:GetAbsOrigin()-t.home):Length2D()>1 or tileSize~=expectedTileSize then
  print("[WC][ET] unbound Hammer brush "..t.id..", disabled floor damage")
  return false
 end
 t.brush=b
 t.cfg=c
 t.mgr=hasParticleOwner(mgr) and mgr or nil
 t.warnings={}
 t.warnFx={}
 t.warnFxEntries=nil
 t.crack=nil
 t.chasmFx=nil
 t.chasmFxEntry=nil
 t.warnStartedAt=nil
 t.warnStage=0
 t.warnDustPulses=0
 t.warnNextDustAt=nil
 t.warnStage3Shook=nil
 t.warnStage3Dust=nil
 t.rise=nil
 t.dropStartZ=nil
 t.hidden=nil
 b:SetAbsOrigin(t.home)
 if c and c.allowBrushTilt and b.SetAbsAngles then b:SetAbsAngles(0,0,0) end
 if b.SetRenderColor then b:SetRenderColor(255,255,255) end
 input(t,"Enable")
 return true
end
local function resetWarning(t,cfg)
 clearWarnParticles(t)
 t.warnings={}
 t.warnStartedAt=nil
 t.warnStage=0
 t.warnDustPulses=0
 t.warnNextDustAt=nil
 t.warnStage3Shook=nil
 t.warnStage3Dust=nil
 local c=cfg or t.cfg
 if not t.collapsed and not t.rise then
  if valid(t.brush) then
   if t.home then t.brush:SetAbsOrigin(t.home) end
   if c and c.allowBrushTilt and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
   if t.brush.SetRenderColor then t.brush:SetRenderColor(255,255,255) end
  end
  t.state="solid"
 end
end
-- Overlapping windups share a single crack. Each source cancels its own key.
function F.warn(t,key,mgr)
 if not F.isDestructible(t) or t.collapsed then return false end
 if hasParticleOwner(mgr) and not t.mgr then t.mgr=mgr end
 t.warnings=t.warnings or {}
 local wasEmpty=next(t.warnings)==nil
 t.warnings[key]=true
 if wasEmpty or t.warnStartedAt==nil then
  t.warnStartedAt=now()
  t.warnStage=1
  t.warnDustPulses=0
  t.warnNextDustAt=nil
  t.warnStage3Shook=nil
  t.warnStage3Dust=nil
 end
 if t.state=="rising" then
  return true
 end
 if t.state~="warning" then
  activateWarningVisual(t,t.cfg,mgr)
 end
 return true
end
function F.cancel(t,key,mgr)
 if not t or not t.warnings then return end
 if hasParticleOwner(mgr) and not t.mgr then t.mgr=mgr end
 t.warnings[key]=nil
 if not next(t.warnings) then resetWarning(t,t.cfg) end
end
function F.stats(st)
 local total,open=0,0
 for _,t in pairs((st and st.tiles) or {}) do
  if F.isDestructible(t) then
   total=total+1
   if t.collapsed then open=open+1 end
  end
 end
 return {total=total,open=open,fraction=total>0 and open/total or 0}
end
function F.getDestructionStats(st)
 local s=F.stats(st)
 local threshold=(st and st.cfg and st.cfg.restorativeThreshold) or 0.50
 local exceeds
 -- Frozen owner ruling: 50% inclusive (32/64 on 8x8 triggers Restorative Echo Stomp after 4 ideal 8-spirit casts).
 if math.abs(threshold-0.5)<1e-9 then
  exceeds=s.total>0 and (s.open*2>=s.total)
 else
  exceeds=s.total>0 and (s.fraction>=threshold-1e-9)
 end
 return {
  destroyed=s.open,
  open=s.open,
  total=s.total,
  ratio=s.fraction,
  fraction=s.fraction,
  threshold=threshold,
  exceedsThreshold=exceeds,
 }
end
function F.tilesInArea(st,pos,radius)
 local out={}
 if not st or not pos or not radius then return out end
 local px,py=pos.x or 0,pos.y or 0
 for _,t in pairs(st.tiles or {}) do
  if F.isDestructible(t) then
   local dx=px-t.center.x
   local dy=py-t.center.y
   if math.sqrt(dx*dx+dy*dy)<=radius then
    out[#out+1]=t
   end
  end
 end
 table.sort(out,function(a,b) return tostring(a.id)<tostring(b.id) end)
 return out
end
function F.support(st,p)
 local _,tileSize,_,_,_,_,_,_,_,gridCount=gridSpec(st)
 local foot=(st and st.cfg and st.cfg.footRadius) or 56
 if p.z-ground(p).z>140 then return true end
 local hit
 for _,t in pairs(st.tiles) do
  local dx,dy=math.abs(p.x-t.center.x),math.abs(p.y-t.center.y)
  local a,b=math.max(0,dx-t.halfSize),math.max(0,dy-t.halfSize)
  if not t.collapsed and a*a+b*b<=foot^2 then return true end
  if t.collapsed and a+b==0 then hit=t end
 end
 local edge=gridCount*tileSize*0.5-foot
 if math.max(math.abs(p.x-st.center.x),math.abs(p.y-st.center.y))>=edge then return true end
 return not hit,hit
end
function F.isTileBlockedForTitan(st,col,row)
 local _,_,_,_,_,_,_,gridMin,gridMax=gridSpec(st)
 if col<gridMin or col>gridMax or row<gridMin or row>gridMax then return false end
 local t=findTileByGrid(st,col,row)
 return tileBlockedForTitan(t)
end
function F.isPointInPit(st,pos,margin)
 if not st or not pos then return false end
 local _,tileSize,center,_,_,defaultMargin,_,_,_,_,centerIdx=gridSpec(st)
 local m=tonumber(margin)
 if m==nil then m=defaultMargin end
 if m<0 then m=0 end
 local px,py=pos.x or 0,pos.y or 0
 for _,t in pairs(st.tiles or {}) do
  if tileBlockedForTitan(t) and pointInBlockedTile(px,py,t,center,tileSize,m,centerIdx) then
   return true,t
  end
 end
 return false
end
function F.segmentCrossesPit(st,fromPos,toPos,margin)
 if not st or not fromPos or not toPos then return false end
 local _,tileSize,center,_,_,defaultMargin,_,_,_,_,centerIdx=gridSpec(st)
 local m=tonumber(margin)
 if m==nil then m=defaultMargin end
 if m<0 then m=0 end
 local ax,ay=fromPos.x or 0,fromPos.y or 0
 local bx,by=toPos.x or 0,toPos.y or 0
 for _,t in pairs(st.tiles or {}) do
  if tileBlockedForTitan(t) then
   local tx,ty=tileCenterXY(t,center,tileSize,centerIdx)
   local ext=tileHalfSize(t,tileSize)+m
   if segmentHitsExpandedBox(ax,ay,bx,by,tx,ty,ext) then
    return true,t
   end
  end
 end
 return false
end
local function cellKey(c,r)
 return tostring(c)..":"..tostring(r)
end
local function cellAxisOffset(idx,gridMin,gridMax,centerIdx,tileSize,rimOffset)
 if idx>=gridMin and idx<=gridMax then
  return (idx-centerIdx)*tileSize
 end
 return (idx>gridMax and 1 or -1)*rimOffset
end
local function cellWorld(center,gridMin,gridMax,centerIdx,tileSize,floorZ,rimOffset,c,r)
 local wx=center.x+cellAxisOffset(c,gridMin,gridMax,centerIdx,tileSize,rimOffset)
 local wy=center.y+cellAxisOffset(r,gridMin,gridMax,centerIdx,tileSize,rimOffset)
 return ground(Vector(wx,wy,floorZ))
end
local function worldToCellAxis(d,gridMin,gridMax,centerIdx,tileSize)
 local halfAperture=(gridMax-gridMin+1)*tileSize*0.5
 if d>halfAperture then return gridMax+1 end
 if d<-halfAperture then return gridMin-1 end
 return clamp(math.floor(d/tileSize+centerIdx+0.5),gridMin,gridMax)
end
local function worldToCell(pos,center,gridMin,gridMax,centerIdx,tileSize)
 local c=worldToCellAxis((pos.x or 0)-center.x,gridMin,gridMax,centerIdx,tileSize)
 local r=worldToCellAxis((pos.y or 0)-center.y,gridMin,gridMax,centerIdx,tileSize)
 return c,r
end
local function findNearestOpenCell(st,pos,center,gridMin,gridMax,centerIdx,tileSize,rimOffset)
 local tc,tr=worldToCell(pos,center,gridMin,gridMax,centerIdx,tileSize)
 if not F.isTileBlockedForTitan(st,tc,tr) then return tc,tr end
 local bestC,bestR,bestD=nil,nil,math.huge
 local px,py=pos.x or 0,pos.y or 0
 for c=gridMin-1,gridMax+1 do
  for r=gridMin-1,gridMax+1 do
   if not F.isTileBlockedForTitan(st,c,r) then
    local wx=center.x+cellAxisOffset(c,gridMin,gridMax,centerIdx,tileSize,rimOffset)
    local wy=center.y+cellAxisOffset(r,gridMin,gridMax,centerIdx,tileSize,rimOffset)
    local d=(px-wx)*(px-wx)+(py-wy)*(py-wy)
    if d<bestD then bestC,bestR,bestD=c,r,d end
   end
  end
 end
 return bestC,bestR
end
local function octile(dc,dr)
 local adx,adr=math.abs(dc),math.abs(dr)
 local mn=math.min(adx,adr)
 return (adx+adr)+(1.41421356-2)*mn
end
local ASTAR_DIRS={
 {1,0,1.0},{-1,0,1.0},{0,1,1.0},{0,-1,1.0},
 {1,1,1.41421356},{1,-1,1.41421356},{-1,1,1.41421356},{-1,-1,1.41421356},
}
function F.findSafePath(st,fromPos,toPos,margin)
 if not st or not fromPos or not toPos then return nil end
 local _,tileSize,center,floorZ,_,defaultMargin,rimOffset,gridMin,gridMax,_,centerIdx=gridSpec(st)
 local m=tonumber(margin)
 if m==nil then m=defaultMargin end
 if m<0 then m=0 end
 local rimMin,rimMax=gridMin-1,gridMax+1
 local sc,sr=findNearestOpenCell(st,fromPos,center,gridMin,gridMax,centerIdx,tileSize,rimOffset)
 if not sc then return nil end
 local gc,gr=worldToCell(toPos,center,gridMin,gridMax,centerIdx,tileSize)
 local goalSet={}
 local goalList={}
 if not F.isTileBlockedForTitan(st,gc,gr) then
  goalSet[cellKey(gc,gr)]=true
  goalList[1]={gc,gr}
 else
  for i=1,4 do
   local nc,nr=gc+ASTAR_DIRS[i][1],gr+ASTAR_DIRS[i][2]
   if nc>=rimMin and nc<=rimMax and nr>=rimMin and nr<=rimMax and not F.isTileBlockedForTitan(st,nc,nr) then
    goalSet[cellKey(nc,nr)]=true
    goalList[#goalList+1]={nc,nr}
   end
  end
  if #goalList==0 then
   for i=5,8 do
    local nc,nr=gc+ASTAR_DIRS[i][1],gr+ASTAR_DIRS[i][2]
    if nc>=rimMin and nc<=rimMax and nr>=rimMin and nr<=rimMax and not F.isTileBlockedForTitan(st,nc,nr) then
     goalSet[cellKey(nc,nr)]=true
     goalList[#goalList+1]={nc,nr}
    end
   end
  end
  if #goalList==0 then return nil end
 end
 local sKey=cellKey(sc,sr)
 if goalSet[sKey] then
  return {cellWorld(center,gridMin,gridMax,centerIdx,tileSize,floorZ,rimOffset,sc,sr)}
 end
 local function heuristic(c,r)
  local best=math.huge
  for _,g in ipairs(goalList) do
   local h=octile(c-g[1],r-g[2])
   if h<best then best=h end
  end
  return best
 end
 local open={{c=sc,r=sr,k=sKey,g=0,f=heuristic(sc,sr)}}
 local gScore={[sKey]=0}
 local cameFrom={}
 local closed={}
 local reachedKey=nil
 while #open>0 do
  local bestIdx=1
  local bestF=open[1].f
  for i=2,#open do
   if open[i].f<bestF then bestIdx=i bestF=open[i].f end
  end
  local cur=table.remove(open,bestIdx)
  if not closed[cur.k] then
   if goalSet[cur.k] then reachedKey=cur.k break end
   closed[cur.k]=true
   for i=1,#ASTAR_DIRS do
    local d=ASTAR_DIRS[i]
    local dc,dr,cost=d[1],d[2],d[3]
    local nc,nr=cur.c+dc,cur.r+dr
    if nc>=rimMin and nc<=rimMax and nr>=rimMin and nr<=rimMax and not F.isTileBlockedForTitan(st,nc,nr) then
     local diagOk=true
     if dc~=0 and dr~=0 then
      -- Strict no corner-cutting: both orthogonal neighbors must be unblocked.
      if F.isTileBlockedForTitan(st,cur.c+dc,cur.r) or F.isTileBlockedForTitan(st,cur.c,cur.r+dr) then
       diagOk=false
      end
     end
     if diagOk then
      local nk=cellKey(nc,nr)
      if not closed[nk] then
       local tg=cur.g+cost
       if gScore[nk]==nil or tg<gScore[nk] then
        gScore[nk]=tg
        cameFrom[nk]={c=cur.c,r=cur.r,k=cur.k}
        open[#open+1]={c=nc,r=nr,k=nk,g=tg,f=tg+heuristic(nc,nr)}
       end
      end
     end
    end
   end
  end
 end
 if not reachedKey then return nil end
 local cells={}
 local k=reachedKey
 while k and k~=sKey do
  local prev=cameFrom[k]
  local cStr,rStr=k:match("^([^:]+):([^:]+)$")
  cells[#cells+1]={tonumber(cStr),tonumber(rStr)}
  k=prev and prev.k or nil
 end
 local raw={}
 for i=#cells,1,-1 do
  raw[#raw+1]=cellWorld(center,gridMin,gridMax,centerIdx,tileSize,floorZ,rimOffset,cells[i][1],cells[i][2])
 end
 if #raw<=1 then return raw end
 -- Smooth collinear/clear hops strictly verified against segmentCrossesPit.
 local smoothed={}
 local anchor=fromPos
 local idx=1
 while idx<=#raw do
  local far=idx
  for j=#raw,idx+1,-1 do
   if not F.segmentCrossesPit(st,anchor,raw[j],m) then
    far=j
    break
   end
  end
  local wp=raw[far]
  smoothed[#smoothed+1]=wp
  anchor=wp
  idx=far+1
 end
 return smoothed
end
function F.clampToSafeRim(st,pos,prevSafePos,margin)
 if not st or not pos then return pos,false end
 local _,tileSize,center,floorZ,_,defaultMargin,rimOffset,gridMin,gridMax,_,centerIdx=gridSpec(st)
 local m=tonumber(margin)
 if m==nil then m=defaultMargin end
 if m<0 then m=0 end
 if not F.isPointInPit(st,pos,m) then
  return ground(Vector(pos.x or 0,pos.y or 0,floorZ)),false
 end
 local px,py=pos.x or 0,pos.y or 0
 local pad=m+2
 -- 1. Prefer smooth binary-search backtrack along prevSafePos -> pos when prevSafePos is nearby and safe.
 if prevSafePos and not F.isPointInPit(st,prevSafePos,m) then
  local sx,sy=prevSafePos.x or 0,prevSafePos.y or 0
  local dx,dy=px-sx,py-sy
  local dLen=math.sqrt(dx*dx+dy*dy)
  if dLen>0.01 and dLen<=tileSize*0.65 then
   local lo,hi=0,1
   for _=1,12 do
    local mid=(lo+hi)*0.5
    local tx,ty=sx+dx*mid,sy+dy*mid
    if F.isPointInPit(st,{x=tx,y=ty},m) then hi=mid else lo=mid end
   end
   local rx,ry=sx+dx*lo,sy+dy*lo
   if not F.isPointInPit(st,{x=rx,y=ry},m) then
    return ground(Vector(rx,ry,floorZ)),true
   end
  end
 end
 -- 2. Minimum-displacement push-out onto intact edges of overlapping blocked tiles.
 local bestX,bestY,bestDist=nil,nil,math.huge
 local function tryCand(cx,cy)
  if F.isPointInPit(st,{x=cx,y=cy},m) then return end
  local d=(cx-px)*(cx-px)+(cy-py)*(cy-py)
  if d<bestDist then bestX,bestY,bestDist=cx,cy,d end
 end
 for _,t in pairs(st.tiles or {}) do
  if tileBlockedForTitan(t) and pointInBlockedTile(px,py,t,center,tileSize,m,centerIdx) then
   local tx,ty=tileCenterXY(t,center,tileSize,centerIdx)
   local ext=tileHalfSize(t,tileSize)+pad
   tryCand(tx-ext,py)
   tryCand(tx+ext,py)
   tryCand(px,ty-ext)
   tryCand(px,ty+ext)
   tryCand(tx-ext,ty-ext)
   tryCand(tx-ext,ty+ext)
   tryCand(tx+ext,ty-ext)
   tryCand(tx+ext,ty+ext)
  end
 end
 if bestX~=nil then
  return ground(Vector(bestX,bestY,floorZ)),true
 end
 -- 3. Deep-interior fallback: project to nearest unblocked cell center (within grid+rim).
 local nc,nr=findNearestOpenCell(st,pos,center,gridMin,gridMax,centerIdx,tileSize,rimOffset)
 if nc then
  return cellWorld(center,gridMin,gridMax,centerIdx,tileSize,floorZ,rimOffset,nc,nr),true
 end
 if prevSafePos then
  return ground(Vector(prevSafePos.x or 0,prevSafePos.y or 0,floorZ)),true
 end
 return ground(Vector(center.x,center.y,floorZ)),true
end
local function isTruthSetMember(setTbl,id)
 return setTbl~=nil and id~=nil and setTbl[id] and true or false
end
local function buildGridArrays(st,extraBlockedIds,candidateId)
 local gridHalf,tileSize,center,_,_,margin,_,gridMin,gridMax,gridCount,centerIdx=gridSpec(st)
 local rimMin,rimMax=gridMin-1,gridMax+1
 local rimHalf=gridHalf+1
 local stride=gridCount+2
 local totalCells=stride*stride
 local walkable={}
 local tilesByIdx={}
 local tileIdsByIdx={}
 local rimCells=0
 local totalIntact=0
 for ix=0,stride-1 do
  local gx=ix+rimMin
  local rowBase=ix*stride
  for iy=0,stride-1 do
   local gy=iy+rimMin
   local idx=rowBase+iy+1
   if ix==0 or ix==stride-1 or iy==0 or iy==stride-1 then
    walkable[idx]=true
    rimCells=rimCells+1
   else
    local t=findTileByGrid(st,gx,gy)
    if t then
     tilesByIdx[idx]=t
     tileIdsByIdx[idx]=t.id
     local blocked=tileBlockedForTitan(t)
      or (candidateId~=nil and t.id==candidateId)
      or isTruthSetMember(extraBlockedIds,t.id)
     if not blocked then
      walkable[idx]=true
      totalIntact=totalIntact+1
     end
    else
     -- Match tileBlockedForTitan(nil)==false so sparse mock grids treat unmodeled cells as intact floor.
     walkable[idx]=true
     totalIntact=totalIntact+1
    end
   end
  end
 end
 return gridHalf,tileSize,center,margin,rimHalf,stride,totalCells,rimCells,totalIntact,walkable,tilesByIdx,tileIdsByIdx,gridMin,gridMax,gridCount,centerIdx,rimMin,rimMax
end
local function runRimBfs(stride,walkable)
 local visited={}
 local queue={}
 local head,tail=1,1
 local startIdx=1
 visited[startIdx]=true
 queue[1]=startIdx
 local reachableWalkable=0
 while head<=tail do
  local cur=queue[head]
  head=head+1
  reachableWalkable=reachableWalkable+1
  local zero=cur-1
  local ix=math.floor(zero/stride)
  local iy=zero-ix*stride
  if ix>0 then
   local n=cur-stride
   if walkable[n] and not visited[n] then visited[n]=true tail=tail+1 queue[tail]=n end
  end
  if ix<stride-1 then
   local n=cur+stride
   if walkable[n] and not visited[n] then visited[n]=true tail=tail+1 queue[tail]=n end
  end
  if iy>0 then
   local n=cur-1
   if walkable[n] and not visited[n] then visited[n]=true tail=tail+1 queue[tail]=n end
  end
  if iy<stride-1 then
   local n=cur+1
   if walkable[n] and not visited[n] then visited[n]=true tail=tail+1 queue[tail]=n end
  end
 end
 return visited,reachableWalkable
end
local function resolveLivingHeroPos(entry)
 if not entry then return nil,nil end
 if type(entry)=="table" then
  if entry.GetAbsOrigin then
   if not live(entry) then return nil,nil end
   return entry:GetAbsOrigin(),entry
  end
  if entry.hero~=nil then
   if not live(entry.hero) then return nil,nil end
   return entry.pos or entry.hero:GetAbsOrigin(),entry.hero
  end
  if entry.pos then return entry.pos,nil end
  if entry.x~=nil and entry.y~=nil then return entry,nil end
 end
 return nil,nil
end
local function analyzeConnectivityInternal(st,extraBlockedIds,candidateId,collectIsolated)
 local gridHalf,tileSize,center,margin,rimHalf,stride,totalCells,rimCells,totalIntact,walkable,tilesByIdx,tileIdsByIdx,gridMin,gridMax,gridCount,centerIdx,rimMin,rimMax=
  buildGridArrays(st,extraBlockedIds,candidateId)
 local visited,reachableWalkable=runRimBfs(stride,walkable)
 local reachableIntact=reachableWalkable-rimCells
 local unreachableIntact=totalIntact-reachableIntact
 local isolatedComponents=0
 local isolatedTiles={}
 if unreachableIntact>0 and collectIsolated then
  local seenComp={}
  local q={}
  for idx=1,totalCells do
   if walkable[idx] and not visited[idx] and not seenComp[idx] then
    isolatedComponents=isolatedComponents+1
    seenComp[idx]=true
    local h,tl=1,1
    q[1]=idx
    while h<=tl do
     local cur=q[h]
     h=h+1
     if tileIdsByIdx[cur] then
      isolatedTiles[#isolatedTiles+1]=tileIdsByIdx[cur]
     end
     local zero=cur-1
     local ix=math.floor(zero/stride)
     local iy=zero-ix*stride
     if ix>0 then
      local n=cur-stride
      if walkable[n] and not visited[n] and not seenComp[n] then seenComp[n]=true tl=tl+1 q[tl]=n end
     end
     if ix<stride-1 then
      local n=cur+stride
      if walkable[n] and not visited[n] and not seenComp[n] then seenComp[n]=true tl=tl+1 q[tl]=n end
     end
     if iy>0 then
      local n=cur-1
      if walkable[n] and not visited[n] and not seenComp[n] then seenComp[n]=true tl=tl+1 q[tl]=n end
     end
     if iy<stride-1 then
      local n=cur+1
      if walkable[n] and not visited[n] and not seenComp[n] then seenComp[n]=true tl=tl+1 q[tl]=n end
     end
    end
   end
  end
  table.sort(isolatedTiles)
 end
 return {
  gridHalf=gridHalf,
  gridMin=gridMin,
  gridMax=gridMax,
  gridCount=gridCount,
  centerIdx=centerIdx,
  rimMin=rimMin,
  rimMax=rimMax,
  tileSize=tileSize,
  center=center,
  margin=margin,
  rimHalf=rimHalf,
  stride=stride,
  rimCells=rimCells,
  totalIntact=totalIntact,
  reachableIntact=reachableIntact,
  unreachableIntact=unreachableIntact,
  totalWalkable=rimCells+totalIntact,
  reachableWalkable=reachableWalkable,
  componentCount=1+(collectIsolated and isolatedComponents or (unreachableIntact>0 and 1 or 0)),
  isolatedComponents=isolatedComponents,
  isolatedTiles=isolatedTiles,
  connected=(unreachableIntact==0),
  walkable=walkable,
  visited=visited,
  tilesByIdx=tilesByIdx,
 }
end
function F.isBossOnTile(st,tile,bossPos)
 if not st or not tile then return false end
 local pos=bossPos
 if not pos and st.boss and live(st.boss) then pos=st.boss:GetAbsOrigin() end
 if not pos then return false end
 local _,tileSize,center,_,_,margin,_,_,_,_,centerIdx=gridSpec(st)
 return pointInExpandedTile(pos.x or 0,pos.y or 0,tile,center,tileSize,math.max(0,margin or 56),centerIdx)
end
-- Strictly 4-neighbor orthogonal connectivity analysis anchored at the outer walkable rim (rimMin, rimMin).
function F.analyzeConnectivity(st,extraBlockedIds)
 local r=analyzeConnectivityInternal(st,extraBlockedIds,nil,true)
 local rimHalf,stride,center,gridHalf,tileSize=r.rimHalf,r.stride,r.center,r.gridHalf,r.tileSize
 local gridMin,gridMax,gridCount,centerIdx,rimMin,rimMax=r.gridMin,r.gridMax,r.gridCount,r.centerIdx,r.rimMin,r.rimMax
 local visited=r.visited
 local function cellIdx(gx,gy)
  if gx<rimMin or gx>rimMax or gy<rimMin or gy>rimMax then return nil end
  return (gx-rimMin)*stride+(gy-rimMin)+1
 end
 return {
  gridHalf=gridHalf,
  gridMin=gridMin,
  gridMax=gridMax,
  gridCount=gridCount,
  centerIdx=centerIdx,
  rimMin=rimMin,
  rimMax=rimMax,
  tileSize=tileSize,
  rimHalf=rimHalf,
  stride=stride,
  rimCells=r.rimCells,
  totalIntact=r.totalIntact,
  reachableIntact=r.reachableIntact,
  unreachableIntact=r.unreachableIntact,
  totalWalkable=r.totalWalkable,
  reachableWalkable=r.reachableWalkable,
  componentCount=r.componentCount,
  isolatedComponents=r.isolatedComponents,
  isolatedTiles=r.isolatedTiles,
  connected=r.connected,
  isCellReachable=function(gx,gy)
   local idx=cellIdx(gx,gy)
   return idx~=nil and visited[idx]==true
  end,
  isWorldPosReachable=function(pos)
   if not pos then return false end
   local gc,gr=worldToCell(pos,center,gridMin,gridMax,centerIdx,tileSize)
   local idx=cellIdx(gc,gr)
   return idx~=nil and visited[idx]==true
  end,
 }
end
-- Verify candidate tile removal alongside extraBlockedIds preserves:
--   1) Titan footing box protection (never drop a tile under Titan including pitMargin/footRadius)
--   2) Single 4-orthogonal connected component rooted at the outer rim (zero isolated islands)
--   3) Mutual orthogonal reachability between Titan and all living heroes (and escape neighbor if hero stands on a targeted tile)
function F.canSafelyDestroyTile(st,tile,bossPos,heroes,extraBlockedIds)
 if not st or not tile or not tile.id then return false,"invalid_tile" end
 if tileBlockedForTitan(tile) then return false,"tile_blocked" end
 if not F.isDestructible(tile) then return false,"not_destructible" end
 local _,tileSize,center,_,_,defaultMargin,_,gridMin,gridMax,_,centerIdx=gridSpec(st)
 local margin=math.max(0,defaultMargin or 56)
 local rimMin,rimMax=gridMin-1,gridMax+1
 local bPos=bossPos
 if not bPos and st.boss and live(st.boss) then bPos=st.boss:GetAbsOrigin() end
 if bPos then
  if pointInExpandedTile(bPos.x or 0,bPos.y or 0,tile,center,tileSize,margin,centerIdx) then
   return false,"boss_occupied"
  end
  local bc,br=worldToCell(bPos,center,gridMin,gridMax,centerIdx,tileSize)
  if bc>=gridMin and bc<=gridMax and br>=gridMin and br<=gridMax then
   if bc==tile.gx and br==tile.gy then return false,"boss_occupied" end
   local bossTile=findTileByGrid(st,bc,br)
   if bossTile and isTruthSetMember(extraBlockedIds,bossTile.id) then
    return false,"boss_cell_blocked"
   end
  end
 end
 -- 1a. Dropping candidate RIGHT NOW (without assuming other still-intact reservations also drop) must leave 1 component.
 if extraBlockedIds~=nil and next(extraBlockedIds)~=nil then
  local rNow=analyzeConnectivityInternal(st,nil,tile.id,false)
  if not rNow.connected then
   return false,"disconnects_island"
  end
 end
 -- 1b. Dropping candidate TOGETHER WITH all extraBlockedIds must also leave 1 component.
 local r=analyzeConnectivityInternal(st,extraBlockedIds,tile.id,false)
 if not r.connected then
  return false,"disconnects_island"
 end
 local stride=r.stride
 local visited=r.visited
 local function cellIdx(gx,gy)
  return (gx-rimMin)*stride+(gy-rimMin)+1
 end
 local function hasVisitedOrthNeighbor(gx,gy)
  if gx>rimMin and visited[cellIdx(gx-1,gy)] then return true end
  if gx<rimMax and visited[cellIdx(gx+1,gy)] then return true end
  if gy>rimMin and visited[cellIdx(gx,gy-1)] then return true end
  if gy<rimMax and visited[cellIdx(gx,gy+1)] then return true end
  return false
 end
 if bPos then
  local bc,br=worldToCell(bPos,center,gridMin,gridMax,centerIdx,tileSize)
  if not visited[cellIdx(bc,br)] then
   return false,"boss_unreachable"
  end
 end
 local heroPool=heroes
 if heroPool==nil then heroPool=(st and st.team) or {} end
 for _,entry in pairs(heroPool) do
  local hp,hUnit=resolveLivingHeroPos(entry)
  if hp then
   local hc,hr=worldToCell(hp,center,gridMin,gridMax,centerIdx,tileSize)
   local onRim=(hc==rimMin or hc==rimMax or hr==rimMin or hr==rimMax)
   if not onRim then
    local hTile=findTileByGrid(st,hc,hr)
    local isTargeted=(hc==tile.gx and hr==tile.gy)
     or (hTile~=nil and isTruthSetMember(extraBlockedIds,hTile.id))
    local inPreExistingPitOrRise=(hTile~=nil and tileBlockedForTitan(hTile))
     or (hUnit~=nil and hUnit.HasModifier and hUnit:HasModifier("modifier_wc_et_fall"))
    if inPreExistingPitOrRise then
     -- Hero is already falling into an open chasm (or riding a rising tile); do not freeze unrelated spirits.
    elseif isTargeted then
     -- Hero stands on a tile being dropped/reserved: must retain at least 1 walkable orthogonal escape neighbor.
     if not hasVisitedOrthNeighbor(hc,hr) then
      return false,"hero_trapped"
     end
    elseif not visited[cellIdx(hc,hr)] then
     return false,"hero_unreachable"
    end
   end
  end
 end
 return true,"ok"
end
local ORTH_DIRS={{1,0},{-1,0},{0,1},{0,-1}}
-- Grid-size agnostic tactical scoring (higher is better):
-- rewards interior chasm carving, corridor narrowing (1..2 adjacent pits/reservations),
-- hero maneuvering-space pressure, and role-specific distance to pursuer/interceptor anchors.
function F.scoreDestructionCandidate(st,tile,ctx)
 if not st or not tile then return -math.huge end
 ctx=ctx or {}
 local _,tileSize,center,_,_,_,_,gridMin,gridMax,_,centerIdx=gridSpec(st)
 local role=ctx.role or "pursuer"
 local anchor=ctx.anchorPos or ctx.heroPos or tile.center
 local extraBlocked=ctx.extraBlockedIds
 local tx,ty=tileCenterXY(tile,center,tileSize,centerIdx)
 local dx=tx-(anchor.x or 0)
 local dy=ty-(anchor.y or 0)
 local distTiles=math.sqrt(dx*dx+dy*dy)/math.max(1,tileSize)
 local score=0
 -- 1. Explicit interior chasm bonus to avoid primitive outer edge-peeling.
 local isInterior=(tile.gx>gridMin and tile.gx<gridMax and tile.gy>gridMin and tile.gy<gridMax)
 if isInterior then
  score=score+1.60
 end
 -- 2. Role-specific proximity to anchor / hero.
 if role=="interceptor" then
  score=score-1.15*distTiles
  if ctx.heroPos then
   local hdx=tx-(ctx.heroPos.x or 0)
   local hdy=ty-(ctx.heroPos.y or 0)
   local hDistTiles=math.sqrt(hdx*hdx+hdy*hdy)/math.max(1,tileSize)
   if hDistTiles>=0.75 and hDistTiles<=2.6 then
    score=score+0.35
   end
  end
 else
  score=score-1.45*distTiles
  if ctx.heroPos then
   local half=tileHalfSize(tile,tileSize)
   if math.abs((ctx.heroPos.x or 0)-tx)<=half and math.abs((ctx.heroPos.y or 0)-ty)<=half then
    score=score+3.00
   end
  end
 end
 -- 3. Split real collapsed/rising cavities (organic trench sculpting) from same-wave planned
 --    reservations (repulsion/spread penalty so spirits never greedily clump around Pursuer 1).
 local sameCastSet=ctx.sameCastBlockedIds
 local realAdjBlocked=0
 local sameCastAdjBlocked=0
 for i=1,4 do
  local nx,ny=tile.gx+ORTH_DIRS[i][1],tile.gy+ORTH_DIRS[i][2]
  if nx>=gridMin and nx<=gridMax and ny>=gridMin and ny<=gridMax then
   local nb=findTileByGrid(st,nx,ny)
   if nb then
    if tileBlockedForTitan(nb) then
     realAdjBlocked=realAdjBlocked+1
    elseif sameCastSet then
     if isTruthSetMember(sameCastSet,nb.id) then sameCastAdjBlocked=sameCastAdjBlocked+1 end
    elseif isTruthSetMember(extraBlocked,nb.id) then
     sameCastAdjBlocked=sameCastAdjBlocked+1
    end
   end
  end
 end
 if realAdjBlocked==1 then
  score=score+0.75
 elseif realAdjBlocked==2 then
  score=score+0.95
 elseif realAdjBlocked>=3 then
  score=score+0.15
 elseif isInterior then
  score=score+0.25
 end
 if sameCastAdjBlocked>0 then
  score=score-1.50*sameCastAdjBlocked
 end
 -- 3b. Soft repulsion penalty for tiles within minSpiritStompSeparation of same-wave picks.
 local minSep=ctx.minSep or (st.cfg and st.cfg.minSpiritStompSeparation) or 720
 local sameCastTiles=ctx.sameCastTiles
 if sameCastTiles and #sameCastTiles>0 and minSep>0 then
  local nearest=math.huge
  for i=1,#sameCastTiles do
   local oc=sameCastTiles[i]
   local odx=tx-(oc.x or 0)
   local ody=ty-(oc.y or 0)
   local od=math.sqrt(odx*odx+ody*ody)
   if od<nearest then nearest=od end
  end
  if nearest<minSep then
   score=score-(0.80+2.60*(1-nearest/minSep))
  end
 end
 -- 4. Living hero maneuvering-space pressure (constrains nearby escape routes / builds detours).
 local heroPool=ctx.heroes or (st and st.team)
 if heroPool then
  local pressure=0
  for _,entry in pairs(heroPool) do
   local hp=resolveLivingHeroPos(entry)
   if hp then
    local hc,hr=worldToCell(hp,center,gridMin,gridMax,centerIdx,tileSize)
    if hc>=gridMin and hc<=gridMax and hr>=gridMin and hr<=gridMax then
     local md=math.abs(tile.gx-hc)+math.abs(tile.gy-hr)
     if md==1 then
      pressure=pressure+(role=="pursuer" and 0.65 or 0.40)
     elseif md==2 then
      pressure=pressure+0.20
     end
    end
   end
  end
  if pressure>0.90 then pressure=0.90 end
  score=score+pressure
 end
 return score
end
function F.bind(st)
 return {
  state=st,
  isTileBlockedForTitan=function(self,col,row) return F.isTileBlockedForTitan(self.state,col,row) end,
  isBossOnTile=function(self,tile,bossPos) return F.isBossOnTile(self.state,tile,bossPos) end,
  analyzeConnectivity=function(self,extraBlockedIds) return F.analyzeConnectivity(self.state,extraBlockedIds) end,
  canSafelyDestroyTile=function(self,tile,bossPos,heroes,extraBlockedIds) return F.canSafelyDestroyTile(self.state,tile,bossPos,heroes,extraBlockedIds) end,
  scoreDestructionCandidate=function(self,tile,ctx) return F.scoreDestructionCandidate(self.state,tile,ctx) end,
  isPointInPit=function(self,pos,margin) return F.isPointInPit(self.state,pos,margin) end,
  segmentCrossesPit=function(self,fromPos,toPos,margin) return F.segmentCrossesPit(self.state,fromPos,toPos,margin) end,
  findSafePath=function(self,fromPos,toPos,margin) return F.findSafePath(self.state,fromPos,toPos,margin) end,
  clampToSafeRim=function(self,pos,prevSafePos,margin) return F.clampToSafeRim(self.state,pos,prevSafePos,margin) end,
  isDestructible=function(_,t) return F.isDestructible(t) end,
  stats=function(self) return F.stats(self.state) end,
  getDestructionStats=function(self) return F.getDestructionStats(self.state) end,
  tilesInArea=function(self,pos,radius) return F.tilesInArea(self.state,pos,radius) end,
  support=function(self,p) return F.support(self.state,p) end,
 }
end
-- One transaction for the whole field. No phase/age/percentage policy here.
function F.restoreAll(m,st,opts)
 local restored=0
 if st and st.falls then
  for h,f in pairs(st.falls) do
   st.falls[h]=nil
   if valid(h) and h.RemoveModifierByName then h:RemoveModifierByName("modifier_wc_et_fall") end
   if live(h) and f and f.pos and FindClearSpaceForUnit then
    FindClearSpaceForUnit(h,ground(f.pos),true)
   end
  end
 end
 local animate=type(opts)=="table" and opts.animate==true
 local c=(st and st.cfg) or {}
 local time=now()
 local origin=(animate and opts.origin) or (st and st.center) or Vector(0,0,0)
 local waveSpeed=c.riseWaveSpeed or 2400
 local maxDelay=c.riseMaxDelay or 0.55
 local riseDur=c.riseDuration or 0.80
 local startOffset=c.riseStartOffset or 768
 for id,t in pairs(st.tiles) do
  local wasCollapsed=t.collapsed==true
  local preRestoreZ=valid(t.brush) and t.brush:GetAbsOrigin().z or (t.home.z-startOffset)
  releaseChasmFx(t)
  resetWarning(t,t.cfg or c)
  if wasCollapsed then
   m.world:setUnavailableZone(id,nil)
   m.objects:removeHazard(id,"restored")
   restored=restored+1
  end
  t.collapsed=false
  t.openAt=nil
  t.dropStartZ=nil
  if animate then
   if wasCollapsed then
    if valid(t.brush) then
     local delay=math.min(maxDelay,waveSpeed>0 and (dist2D(t.center,origin)/waveSpeed) or 0)
     local startZ=t.hidden and (t.home.z-startOffset) or preRestoreZ
     t.state="rising"
     t.rise={
      startAt=time+delay,
      duration=riseDur,
      startZ=startZ,
      started=false,
     }
    else
     t.rise=nil
     t.hidden=nil
     t.state="solid"
    end
   end
  else
   t.rise=nil
   t.hidden=nil
   if valid(t.brush) then
    t.brush:SetAbsOrigin(t.home)
    if (t.cfg or c).allowBrushTilt and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
    if t.brush.SetRenderColor then t.brush:SetRenderColor(255,255,255) end
    input(t,"Enable")
   end
   t.state="solid"
  end
 end
 bumpRevision(st)
 return restored
end
function F.drop(m,st,t)
 if not t or st.closed or st.tiles[t.id]~=t or not F.isDestructible(t) or t.collapsed
    or not live(st.boss) or F.isBossOnTile(st,t,st.boss:GetAbsOrigin()) then return false end
 local c=st.cfg or t.cfg or {}
 local tNow=now()
 local curZ=valid(t.brush) and t.brush:GetAbsOrigin().z or t.home.z
 t.rise=nil
 t.dropStartZ=curZ
 t.collapsed=true
 t.state="collapsed"
 t.openAt=tNow
 resetWarning(t,c)
 if c.allowBrushTilt and valid(t.brush) and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
 spawnBurst(F.ASSETS.rubbleFx,t.center+Vector(0,0,3),Vector(t.halfSize,t.halfSize,0))
 spawnBurst(F.ASSETS.dustLargeFx,t.center+Vector(0,0,3))
 maybeShake(st,t.center,5.5,110,0.35,780,tNow)
 maybeSound(st,t.center,SOUND_DESTROY,tNow)
 releaseChasmFx(t)
 if c.spawnAbyssMist then
  local mistEntry=spawnPersistent(t,m,F.ASSETS.abyssMistFx,t.center-Vector(0,0,120),nil)
  t.chasmFxEntry=mistEntry
  t.chasmFx=mistEntry.id
 end
 m.world:setUnavailableZone(t.id,{pos=t.center,radius=t.halfSize,kind="chasm",halfSize=t.halfSize})
 m.objects:registerHazard({id=t.id,kind="et_chasm",shape="square",pos=t.center,
  width=t.halfSize*2,radius=t.halfSize,severity=4,telegraph=false})
 bumpRevision(st)
 return true
end
local function refuge(st,p)
 local best,dist,fallback,fallbackDist
 for _,t in pairs(st.tiles) do
  local q=t.center
  local d=(p-q):Length2D()
  if not t.collapsed and GridNav:IsTraversable(q) and not GridNav:IsBlocked(q) then
   if t.state=="solid" and (not dist or d<dist) then
    best,dist=q,d
   elseif not fallbackDist or d<fallbackDist then
    fallback,fallbackDist=q,d
   end
  end
 end
 return best or fallback or (live(st.boss) and ground(st.boss:GetAbsOrigin()) or ground(st.center))
end
function F.tick(m,st)
 local c=st.cfg or {}
 local time=now()
 local dropOffset=c.dropOffset or 820
 for _,t in pairs(st.tiles) do
  if t.collapsed and not t.hidden then
   if not valid(t.brush) then
    F.restoreAll(m,st)
    print("[WC][ET] missing brush during collapse "..t.id)
    return
   end
   local dropAge=math.max(0,time-t.openAt)
   local k=math.min(1,dropAge/c.dropTime)
   local ox,oy=0,0
   if dropAge<0.15 then
    local seed=(t.gx or 0)*1.7+(t.gy or 0)*2.3
    ox=math.sin(dropAge*95+seed)*2
    oy=math.cos(dropAge*110+seed*1.3)*2
   end
   local startZ=t.dropStartZ or t.home.z
   local z=startZ-dropOffset*k*k
   if k>=1 then
    t.brush:SetAbsOrigin(Vector(t.home.x,t.home.y,z))
    input(t,"Disable")
    t.hidden=true
   else
    t.brush:SetAbsOrigin(Vector(t.home.x+ox,t.home.y+oy,z))
   end
  elseif t.rise then
   local r=t.rise
   if not valid(t.brush) then
    t.rise=nil
    t.hidden=nil
    t.state="solid"
    F.restoreAll(m,st)
    print("[WC][ET] missing brush during rise "..t.id)
    return
   end
   if time>=r.startAt then
    if not r.started then
     r.started=true
     t.brush:SetAbsOrigin(Vector(t.home.x,t.home.y,r.startZ))
     setColor(t,{255,255,255})
     input(t,"Enable")
     t.hidden=false
     spawnBurst(F.ASSETS.dustLargeFx,t.center+Vector(0,0,3))
     maybeSound(st,t.center,SOUND_CAST,time)
    end
    local dur=math.max(0.01,r.duration or c.riseDuration or 0.80)
    local u=clamp((time-r.startAt)/dur,0,1)
    local peakU=c.risePeakU or 0.76
    local overshoot=c.riseOvershoot or 24
    local z
    if u<peakU then
     local s=u/math.max(0.001,peakU)
     local inv=1-s
     local e=1-inv*inv*inv
     z=r.startZ+(t.home.z+overshoot-r.startZ)*e
    else
     local s=(u-peakU)/math.max(0.001,1-peakU)
     local e=s*s*(3-2*s)
     z=t.home.z+overshoot*(1-e)
    end
    if u>=1 then
     t.brush:SetAbsOrigin(t.home)
     if c.allowBrushTilt and t.brush.SetAbsAngles then t.brush:SetAbsAngles(0,0,0) end
     t.rise=nil
     spawnBurst(F.ASSETS.dustFx,t.center+Vector(0,0,3))
     maybeShake(st,t.center,2.0,80,0.18,600,time)
     maybeSound(st,t.center,SOUND_DESTROY,time)
     if t.warnings and next(t.warnings) then
      activateWarningVisual(t,c,m)
     else
      setColor(t,{255,255,255})
      t.state="solid"
     end
     bumpRevision(st)
    else
     t.brush:SetAbsOrigin(Vector(t.home.x,t.home.y,z))
    end
   end
  elseif t.state=="warning" and not t.collapsed then
   if valid(t.brush) then
    t.warnStartedAt=t.warnStartedAt or time
    local elapsed=math.max(0,time-t.warnStartedAt)
    local s1End=c.warnStage1End or 0.55
    local s2End=c.warnStage2End or 1.15
    local seed=(t.gx or 0)*2.1+(t.gy or 0)*3.7
    local ox,oy,baseSag,jz,pitch,roll=0,0,0,0,0,0
    if elapsed<s1End then
     if t.warnStage~=1 then
      t.warnStage=1
      setColor(t,c.warnStage1Color or {215,210,205})
     end
     baseSag=-(c.warnStage1Sag or 0)
     jz=-math.abs(math.sin(elapsed*24+seed))*2
    elseif elapsed<s2End then
     if t.warnStage~=2 then
      t.warnStage=2
      setColor(t,c.warnStage2Color or {182,174,166})
     end
     local u2=clamp((elapsed-s1End)/math.max(0.01,s2End-s1End),0,1)
     local ampXY=3+2*u2
     ox=math.sin(elapsed*48+seed)*ampXY
     oy=math.cos(elapsed*55+seed*1.7)*ampXY
     baseSag=-4+(-(c.warnStage2Sag or 10)+4)*u2
     jz=-math.abs(math.sin(elapsed*32+seed))*1.0
     pitch=math.sin(elapsed*38+seed)*0.8
     roll=math.cos(elapsed*42+seed)*0.8
     local maxPulses=c.warnMaxDustPulses or 2
     local dustInt=c.warnDustInterval or 0.28
     t.warnDustPulses=t.warnDustPulses or 0
     if t.warnDustPulses<maxPulses and (not t.warnNextDustAt or time>=t.warnNextDustAt) then
      spawnEdgeDust(t,t.warnDustPulses)
      t.warnDustPulses=t.warnDustPulses+1
      t.warnNextDustAt=time+dustInt
     end
    else
     if t.warnStage~=3 then
      t.warnStage=3
      setColor(t,c.warnStage3Color or {148,136,126})
     end
     local s3End=math.max(s2End+0.05,c.echoStompWindup or 2.4)
     local u3=clamp((elapsed-s2End)/math.max(0.01,s3End-s2End),0,1)
     local ampXY=6
     ox=math.sin(elapsed*78+seed)*ampXY
     oy=math.cos(elapsed*89+seed*1.3)*ampXY
     baseSag=-12+(-(c.warnStage3Sag or 24)+12)*u3
     jz=-math.abs(math.sin(elapsed*45+seed))*1.5
     pitch=math.sin(elapsed*64+seed)*1.5
     roll=math.cos(elapsed*72+seed)*1.5
     if not t.warnStage3Dust then
      t.warnStage3Dust=true
      spawnBurst(F.ASSETS.dustFx,t.center+Vector(0,0,3))
     end
     if not t.warnStage3Shook then
      t.warnStage3Shook=true
      maybeShake(st,t.center,2.5,90,0.25,650,time)
      maybeSound(st,t.center,SOUND_CAST,time)
     end
    end
    t.brush:SetAbsOrigin(Vector(t.home.x+ox,t.home.y+oy,t.home.z+baseSag+jz))
    if c.allowBrushTilt and t.brush.SetAbsAngles then
     t.brush:SetAbsAngles(pitch,0,roll)
    end
   end
  end
 end
 for id,h in pairs(m.team) do
  if live(h) then
   local p=h:GetAbsOrigin()
   local f=st.falls[h]
   if not f and not F.support(st,p) then
    f={at=now(),pos=p}
    st.falls[h]=f
    h:AddNewModifier(st.boss,nil,"modifier_wc_et_fall",{duration=c.dropTime+.15})
   end
   if f then
    local k=math.min(1,(now()-f.at)/c.dropTime)
    if k>=1 then
     h.deathPlace=refuge(st,f.pos)
     st.falls[h]=nil
     h:RemoveModifierByName("modifier_wc_et_fall")
     h:ForceKill(false) -- only Run.down spends a heart
     print("[WC][ET] fall player="..id.." safe="..tostring(h.deathPlace))
    end
   end
  elseif h and not h:IsNull() then
   if st.falls[h] or (h.deathPlace and not F.support(st,h.deathPlace)) then
    h.deathPlace=refuge(st,h:GetAbsOrigin())
   end
   st.falls[h]=nil
  end
 end
end
function F.clear(m,st)
 F.restoreAll(m,st)
 for h,f in pairs(st.falls) do
  if live(h) then
   h:RemoveModifierByName("modifier_wc_et_fall")
   FindClearSpaceForUnit(h,ground(f.pos),true)
  end
 end
 st.falls={}
end
return F
