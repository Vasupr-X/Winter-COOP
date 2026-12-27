-- Bounded event bus and encounter event history for encounters, bosses, and future AI Director.
local Events={}
Events.__index=Events

local function defaultTime()
 if GameRules and GameRules.GetGameTime then return GameRules:GetGameTime() end
 return 0
end

function Events.new(opts)
 opts=opts or {}
 local maxH=math.max(1,math.floor(opts.maxHistory or 256))
 return setmetatable({
  maxHistory=maxH,
  timeFn=opts.timeFn or defaultTime,
  traceEnabled=opts.traceEnabled~=false,
  seq=0,
  listeners={},
  anyListeners={},
  history={},
  histHead=1,
  histTail=0,
  histCount=0,
 },Events)
end

-- Subscribe to a specific event kind, or "*" for all events. Returns unsubscribe token id.
function Events:on(kind,fn)
 assert(type(kind)=="string" and type(fn)=="function","Events:on(kind, fn) requires string and function")
 self.seq=self.seq+1
 local token=self.seq
 local bucket
 if kind=="*" then
  bucket=self.anyListeners
 else
  self.listeners[kind]=self.listeners[kind] or {}
  bucket=self.listeners[kind]
 end
 bucket[token]=fn
 return token
end

function Events:off(kind,token)
 if not token then return end
 if kind=="*" then
  self.anyListeners[token]=nil
 elseif self.listeners[kind] then
  self.listeners[kind][token]=nil
 end
end

function Events:emit(kind,payload)
 assert(type(kind)=="string","Events:emit(kind, payload) requires string kind")
 self.seq=self.seq+1
 local record={
  id=self.seq,
  kind=kind,
  time=self.timeFn(),
  data=payload or {},
 }
 local maxH=self.maxHistory
 local tail=(self.histTail%maxH)+1
 self.histTail=tail
 self.history[tail]=record
 if self.histCount<maxH then
  self.histCount=self.histCount+1
 else
  self.histHead=(self.histHead%maxH)+1
 end
 if self.traceEnabled and GameRules then
  local ok,T=pcall(require,"winter.trace")
  if ok and T and T.on then
   T.event("ENC_EVENT",record.data.source or record.data.unit,record.data.target,kind,record.id)
  end
 end
 local list=self.listeners[kind]
 if list then
  local snapshot={}
  for id,fn in pairs(list) do snapshot[id]=fn end
  for _,fn in pairs(snapshot) do
   local ok,err=pcall(fn,record)
   if not ok then print("[WC][EncounterEvents] listener error ("..kind.."): "..tostring(err)) end
  end
 end
 if next(self.anyListeners) then
  local snapshot={}
  for id,fn in pairs(self.anyListeners) do snapshot[id]=fn end
  for _,fn in pairs(snapshot) do
   local ok,err=pcall(fn,record)
   if not ok then print("[WC][EncounterEvents] wildcard listener error ("..kind.."): "..tostring(err)) end
  end
 end
 return record
end

-- Query recorded history. filter may be { kind=string, since=number, limit=number }.
function Events:getHistory(filter)
 filter=filter or {}
 local out={}
 local kind=filter.kind
 local since=filter.since
 local limit=filter.limit
 for i=0,self.histCount-1 do
  local idx=((self.histHead-1+i)%self.maxHistory)+1
  local ev=self.history[idx]
  if (not kind or ev.kind==kind) and (not since or ev.time>=since) then
   out[#out+1]=ev
  end
 end
 if limit and #out>limit then
  local trimmed={}
  for i=#out-limit+1,#out do trimmed[#trimmed+1]=out[i] end
  return trimmed
 end
 return out
end

function Events:recent(windowSec,kind)
 local since=self.timeFn()-(windowSec or 10)
 return self:getHistory({kind=kind,since=since})
end

function Events:count(kind,windowSec)
 if not windowSec and not kind then return self.histCount end
 local since=windowSec and (self.timeFn()-windowSec) or nil
 local n=0
 for i=0,self.histCount-1 do
  local idx=((self.histHead-1+i)%self.maxHistory)+1
  local ev=self.history[idx]
  if (not kind or ev.kind==kind) and (not since or ev.time>=since) then n=n+1 end
 end
 return n
end

function Events:clearHistory()
 self.history={}
 self.histHead=1
 self.histTail=0
 self.histCount=0
end

return Events
