-- Registry for interactive arena objects (generators, enchanted trees, snowmen, holes, tiles)
-- and active spatial hazards (zones, telegraphs, AoE fields).
local Objects={}
Objects.__index=Objects

local function defaultTime()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

local function isValidEntity(ent)
 return ent~=nil and (type(ent)~="userdata" or not ent:IsNull())
end

local function removeEntitySafe(ent,reason)
 if not isValidEntity(ent) then return end
 local ok,T=pcall(require,"winter.trace")
 if ok and T and T.entityRemove then T.entityRemove(ent,reason or "encounter_object") end
 if UTIL_Remove then pcall(UTIL_Remove,ent) end
end

local function destroyParticleSafe(id)
 if not id then return end
 local ok,T=pcall(require,"winter.trace")
 if ok and T and T.particleDestroy then T.particleDestroy(id) end
 if ParticleManager then
  pcall(function()
   ParticleManager:DestroyParticle(id,false)
   ParticleManager:ReleaseParticleIndex(id)
  end)
 end
end

function Objects.new(events,opts)
 opts=opts or {}
 return setmetatable({
  events=events,
  timeFn=opts.timeFn or defaultTime,
  seq=0,
  objects={},
  hazards={},
  maxHazards=opts.maxHazards or 64,
 },Objects)
end

-- Interactive arena objects
-- spec = {
--   id? (string), kind (string), tag? (string), entity? (handle),
--   pos? (Vector/table), radius? (number), hp? (number), maxHp? (number),
--   segments? (number), maxSegments? (number), targetable? (boolean, default true),
--   destructible? (boolean, default true), state? (string, default "active"),
--   owner? (handle), particles? (table of particle ids), meta? (table),
--   onDestroy? (function(obj, reason, killer)), cleanupEntity? (boolean, default true)
-- }
function Objects:registerObject(spec)
 assert(type(spec)=="table" and type(spec.kind)=="string","registerObject requires spec table with string kind")
 self.seq=self.seq+1
 local id=spec.id or ("obj_"..self.seq)
 local maxSeg=spec.maxSegments or spec.segments
 local maxHp=spec.maxHp or spec.hp or maxSeg or 1
 local obj={
  id=id,
  kind=spec.kind,
  tag=spec.tag or spec.kind,
  entity=spec.entity,
  pos=spec.pos,
  radius=spec.radius or 0,
  hp=spec.hp or maxHp,
  maxHp=maxHp,
  segments=spec.segments,
  maxSegments=maxSeg,
  targetable=spec.targetable~=false,
  destructible=spec.destructible~=false,
  alive=true,
  state=spec.state or "active",
  owner=spec.owner,
  particles=spec.particles or {},
  meta=spec.meta or {},
  onDestroy=spec.onDestroy,
  cleanupEntity=spec.cleanupEntity~=false,
  createdAt=self.timeFn(),
 }
 if not obj.pos and isValidEntity(obj.entity) and obj.entity.GetAbsOrigin then
  obj.pos=obj.entity:GetAbsOrigin()
 end
 self.objects[id]=obj
 if isValidEntity(obj.entity) then
  local ok,T=pcall(require,"winter.trace")
  if ok and T and T.entityCreate then T.entityCreate(obj.entity,"arena_obj:"..obj.kind,obj.owner) end
 end
 if self.events then
  self.events:emit("object_registered",{id=id,kind=obj.kind,tag=obj.tag,pos=obj.pos,radius=obj.radius,segments=obj.segments})
 end
 return obj
end

function Objects:getObject(id)
 return self.objects[id]
end

function Objects:getObjects(filter)
 local out={}
 filter=filter or {}
 for _,obj in pairs(self.objects) do
  local match=true
  if filter.aliveOnly and not obj.alive then match=false end
  if filter.kind and obj.kind~=filter.kind then match=false end
  if filter.tag and obj.tag~=filter.tag then match=false end
  if filter.state and obj.state~=filter.state then match=false end
  if match then out[#out+1]=obj end
 end
 return out
end

function Objects:countObjects(filter)
 return #self:getObjects(filter)
end

function Objects:updateObjectState(id,patch)
 local obj=self.objects[id]
 if not obj then return nil end
 local prevState=obj.state
 for k,v in pairs(patch or {}) do
  if k~="id" then obj[k]=v end
 end
 if self.events and (patch.state and patch.state~=prevState or patch.targetable~=nil) then
  self.events:emit("object_state_changed",{id=id,kind=obj.kind,tag=obj.tag,prevState=prevState,state=obj.state,targetable=obj.targetable})
 end
 return obj
end

-- Apply damage or segment hit to an interactive object. Returns true if destroyed.
function Objects:damageObject(id,amount,attacker,isSegmentHit)
 local obj=self.objects[id]
 if not obj or not obj.alive or not obj.destructible then return false end
 local dmg=amount or 1
 if obj.segments then
  local loss=isSegmentHit and math.max(1,math.floor(dmg)) or 1
  obj.segments=math.max(0,obj.segments-loss)
  obj.hp=obj.segments
 else
  obj.hp=math.max(0,(obj.hp or 0)-dmg)
 end
 if self.events then
  self.events:emit("object_damaged",{id=id,kind=obj.kind,tag=obj.tag,amount=dmg,hp=obj.hp,segments=obj.segments,source=attacker})
 end
 if (obj.segments and obj.segments<=0) or (not obj.segments and obj.hp<=0) then
  self:destroyObject(id,"destroyed",attacker)
  return true
 end
 return false
end

function Objects:destroyObject(id,reason,killer)
 local obj=self.objects[id]
 if not obj then return false end
 local wasAlive=obj.alive
 obj.alive=false
 obj.state=reason or "destroyed"
 self.objects[id]=nil
 for i=1,#(obj.particles or {}) do
  destroyParticleSafe(obj.particles[i])
 end
 obj.particles={}
 if obj.onDestroy then
  local ok,err=pcall(obj.onDestroy,obj,reason or "destroyed",killer)
  if not ok then print("[WC][Objects] onDestroy error ("..id.."): "..tostring(err)) end
 end
 if obj.cleanupEntity and isValidEntity(obj.entity) then
  removeEntitySafe(obj.entity,"obj_"..(reason or "destroyed"))
 end
 if wasAlive and self.events then
  local evData={id=id,kind=obj.kind,tag=obj.tag,pos=obj.pos,reason=reason or "destroyed",source=killer,meta=obj.meta}
  self.events:emit("object_destroyed",evData)
  if obj.tag=="tree" or obj.kind=="enchanted_tree" then
   self.events:emit("tree_destroyed",evData)
  elseif obj.tag=="generator" or obj.kind=="razor_generator" then
   self.events:emit("node_destroyed",evData)
  end
 end
 return true
end

-- Spatial hazards / telegraphs / AoE threat regions
-- spec = {
--   id? (string), kind (string), shape? ("circle"|"line"|"ring"|"rect"),
--   pos (Vector/table), endPos? (Vector/table), radius? (number), width? (number),
--   owner? (handle), team? (number), createdAt? (number), expiresAt? (number),
--   dps? (number), severity? (number, 1..5), telegraph? (boolean),
--   tags? (table), particles? (table), meta? (table)
-- }
function Objects:registerHazard(spec)
 assert(type(spec)=="table" and type(spec.kind)=="string","registerHazard requires spec table with string kind")
 local active=0
 for _ in pairs(self.hazards) do active=active+1 end
 if active>=self.maxHazards and not (spec.id and self.hazards[spec.id]) then
  return nil,"hazard_limit_reached"
 end
 self.seq=self.seq+1
 local id=spec.id or ("haz_"..self.seq)
 local now=self.timeFn()
 local h={
  id=id,
  kind=spec.kind,
  shape=spec.shape or "circle",
  pos=spec.pos,
  endPos=spec.endPos,
  radius=spec.radius or 0,
  width=spec.width or 0,
  owner=spec.owner,
  team=spec.team,
  createdAt=spec.createdAt or now,
  expiresAt=spec.expiresAt,
  dps=spec.dps or 0,
  severity=spec.severity or 1,
  telegraph=spec.telegraph==true,
  tags=spec.tags or {},
  particles=spec.particles or {},
  meta=spec.meta or {},
 }
 self.hazards[id]=h
 if self.events then
  self.events:emit("hazard_created",{id=id,kind=h.kind,shape=h.shape,pos=h.pos,radius=h.radius,expiresAt=h.expiresAt,telegraph=h.telegraph,source=h.owner})
 end
 return h
end

function Objects:updateHazard(id,patch)
 local h=self.hazards[id]
 if not h then return nil end
 for k,v in pairs(patch or {}) do
  if k~="id" then h[k]=v end
 end
 if self.events then
  self.events:emit("hazard_updated",{id=id,kind=h.kind,pos=h.pos,radius=h.radius,telegraph=h.telegraph})
 end
 return h
end

function Objects:removeHazard(id,reason)
 local h=self.hazards[id]
 if not h then return false end
 self.hazards[id]=nil
 for i=1,#(h.particles or {}) do
  destroyParticleSafe(h.particles[i])
 end
 h.particles={}
 if self.events then
  self.events:emit("hazard_removed",{id=id,kind=h.kind,pos=h.pos,reason=reason or "removed"})
 end
 return true
end

function Objects:getHazards(filter)
 local out={}
 filter=filter or {}
 for _,h in pairs(self.hazards) do
  local match=true
  if filter.kind and h.kind~=filter.kind then match=false end
  if filter.telegraph~=nil and h.telegraph~=filter.telegraph then match=false end
  if match then out[#out+1]=h end
 end
 return out
end

function Objects:tick(t)
 local now=t or self.timeFn()
 for id,obj in pairs(self.objects) do
  if obj.entity and not isValidEntity(obj.entity) then
   self:destroyObject(id,"entity_gone",nil)
  elseif obj.entity and obj.entity.IsAlive and not obj.entity:IsAlive() then
   self:destroyObject(id,"entity_dead",nil)
  elseif obj.entity and obj.entity.GetAbsOrigin then
   obj.pos=obj.entity:GetAbsOrigin()
  end
 end
 for id,h in pairs(self.hazards) do
  if h.expiresAt and now>=h.expiresAt then
   self:removeHazard(id,"expired")
  end
 end
end

function Objects:clearAll(reason)
 local ids={}
 for id in pairs(self.objects) do ids[#ids+1]=id end
 for i=1,#ids do self:destroyObject(ids[i],reason or "cleanup",nil) end
 local hids={}
 for id in pairs(self.hazards) do hids[#hids+1]=id end
 for i=1,#hids do self:removeHazard(hids[i],reason or "cleanup") end
end

return Objects
