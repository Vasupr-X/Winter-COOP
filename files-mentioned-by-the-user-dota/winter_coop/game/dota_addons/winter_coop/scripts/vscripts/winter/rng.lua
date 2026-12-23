-- Deterministic seeded PRNG with named substreams for Winter Coop AI & R6 systems.
-- Pure Lua (safe in both Dota 2 LuaJIT/Lua 5.1 and standalone verification).
local RNG = {}

local MOD = 2147483647 -- 2^31 - 1 (Park-Miller prime modulus)
local MUL = 48271

local function hashString(str)
 local h = 2166136261
 str = tostring(str or "default")
 for i = 1, #str do
  h = (h * 16777619 + string.byte(str, i)) % MOD
 end
 if h <= 0 then h = 1 end
 return h
end

local function normalizeSeed(seed)
 local n = tonumber(seed)
 if not n then
  n = hashString(seed)
 else
  n = math.floor(math.abs(n)) % (MOD - 1) + 1
 end
 if n <= 0 or n >= MOD then n = 1234567 end
 return n
end

local Stream = {}
Stream.__index = Stream

function Stream.new(seed, name)
 return setmetatable({
  name = tostring(name or "default"),
  initialSeed = normalizeSeed(seed),
  state = normalizeSeed(seed),
  calls = 0,
 }, Stream)
end

function Stream:reset(seed)
 local s = normalizeSeed(seed or self.initialSeed)
 self.initialSeed = s
 self.state = s
 self.calls = 0
 return self
end

function Stream:nextInt()
 self.calls = self.calls + 1
 -- Schrage's method prevents 32-bit/53-bit float overflow safely in Lua 5.1
 local q = 44488 -- math.floor(MOD / MUL)
 local r = 3399  -- MOD % MUL
 local hi = math.floor(self.state / q)
 local lo = self.state - hi * q
 local t = MUL * lo - r * hi
 if t <= 0 then t = t + MOD end
 self.state = t
 return self.state
end

function Stream:float()
 return (self:nextInt() - 1) / (MOD - 1)
end

function Stream:range(lo, hi)
 if hi == nil then
  hi = lo
  lo = 1
 end
 lo = math.floor(lo)
 hi = math.floor(hi)
 if hi <= lo then return lo end
 return lo + (self:nextInt() % (hi - lo + 1))
end

function Stream:floatRange(lo, hi)
 if hi <= lo then return lo end
 return lo + self:float() * (hi - lo)
end

function Stream:chance(prob)
 prob = tonumber(prob) or 0
 if prob <= 0 then return false end
 if prob >= 1 then return true end
 return self:float() < prob
end

function Stream:pick(list)
 if not list or #list == 0 then return nil, nil end
 local idx = self:range(1, #list)
 return list[idx], idx
end

function Stream:weightedPick(items, weightFn)
 if not items or #items == 0 then return nil, nil end
 local total = 0
 local weights = {}
 for i = 1, #items do
  local w = weightFn and weightFn(items[i], i) or (type(items[i]) == "table" and (items[i].weight or 1) or 1)
  w = math.max(0, tonumber(w) or 0)
  weights[i] = w
  total = total + w
 end
 if total <= 0 then return nil, nil end
 local roll = self:float() * total
 local acc = 0
 for i = 1, #items do
  acc = acc + weights[i]
  if roll <= acc or i == #items then
   return items[i], i
  end
 end
 return items[#items], #items
end

function Stream:shuffle(list)
 local out = {}
 for i = 1, #(list or {}) do out[i] = list[i] end
 for i = #out, 2, -1 do
  local j = self:range(1, i)
  out[i], out[j] = out[j], out[i]
 end
 return out
end

RNG.baseSeed = 20261223
RNG.streams = {}

function RNG.setSeed(seed)
 RNG.baseSeed = normalizeSeed(seed)
 for name, st in pairs(RNG.streams) do
  st:reset((RNG.baseSeed + hashString(name)) % (MOD - 1) + 1)
 end
 return RNG.baseSeed
end

function RNG.getSeed()
 return RNG.baseSeed
end

function RNG.stream(name)
 name = tostring(name or "default")
 local st = RNG.streams[name]
 if not st then
  local s = (RNG.baseSeed + hashString(name)) % (MOD - 1) + 1
  st = Stream.new(s, name)
  RNG.streams[name] = st
 end
 return st
end

function RNG.newStream(seed, name)
 return Stream.new(seed, name)
end

function RNG.snapshot()
 local out = { baseSeed = RNG.baseSeed, streams = {} }
 for name, st in pairs(RNG.streams) do
  out.streams[name] = { state = st.state, calls = st.calls, initialSeed = st.initialSeed }
 end
 return out
end

return RNG
