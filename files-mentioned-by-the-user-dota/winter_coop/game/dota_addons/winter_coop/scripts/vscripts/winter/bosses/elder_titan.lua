local Driver=require("winter.bosses.cast_driver")
-- R6 §2.4.3 Boss: Elder Titan
-- Collapsible arena tiles (chasms costing 1 heart), 6 Astral Spirits + Echo Stomp,
-- and 3 Earth Splitter patterns (single_line, cross_split, radial_fissure).
local Registry = require("winter.encounters.registry")

local Trace = require("winter.trace")

local ET = {}

ET.CFG = {
 unitName = "npc_winter_elder_titan_boss",
 spiritUnitName = "npc_winter_et_spirit",
 duration = 300,
 tileSize = 480, -- [П]
 gridHalf = 2, -- 5x5 collapsible tile grid [П]
 spiritCount = 6, -- R6 §2.4.3: 6 Astral Spirits
 speed=900, touchRadius=275, touchDamage=50, auraRadius=375, orderPct=100,
 buffDuration=10, bonusDamage=80, bonusArmor=9,
 restoreTime=8, dropTime=.42, dropDepth=320, footRadius=56, -- test timings
 slab="models/wc_et/slab.vmdl", pit="models/wc_et/pit.vmdl",
 echoStompWindup = 1.6, -- [П]
 echoStompRadius = 420, -- [П]
 echoStompDamage = 240, -- [П]
 echoStompSleep = 2.6, -- [П]
 splitterWindup = 2.4, -- [П]
 splitterLength = 1900, -- [П]
 splitterWidth = 280, -- [П]
 splitterDamage = 380, -- [П]
 splitSpeed=1100,castPoint=.4,slow=50,slowDuration=5,
 north=4000,laneSpacing=960,squareRadii={950,420},layerGap=.55, -- provisional layout

}

ET.ASSETS = {
 stompFx = "particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_physical.vpcf",
 splitterFx = "particles/units/heroes/hero_elder_titan/elder_titan_earth_splitter.vpcf",
 magic="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_magical.vpcf",
 bodyCast="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_cast_titan.vpcf",
 spiritCast="particles/units/heroes/hero_elder_titan/elder_titan_echo_stomp_cast_spirit.vpcf",
 ring="particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",
 ambient = "particles/units/heroes/hero_elder_titan/elder_titan_ancestral_spirit_ambient.vpcf",
 soundStomp = "Hero_ElderTitan.EchoStomp",
 soundSplitter = "Hero_ElderTitan.EarthSplitter.Cast",
 soundDestroy = "Hero_ElderTitan.EarthSplitter.Destroy",
}

local function isAlive(u)
 return u and not u:IsNull() and u:IsAlive()
end

local function makeTileId(gx, gy)
 return "et_tile_" .. tostring(gx) .. "_" .. tostring(gy)
end

local function tileWorldCenter(center, gx, gy)
 return {
  x = center.x + gx * ET.CFG.tileSize,
  y = center.y + gy * ET.CFG.tileSize,
  z = center.z or 0,
 }
end

function ET.buildTileGrid(center)
 local tiles = {}
 for gx = -ET.CFG.gridHalf, ET.CFG.gridHalf do
  for gy = -ET.CFG.gridHalf, ET.CFG.gridHalf do
   local id = makeTileId(gx, gy)
   tiles[id] = {
    id = id,
    gx = gx,
    gy = gy,
    center = tileWorldCenter(center, gx, gy),
    halfSize = ET.CFG.tileSize * 0.5,
    state = "solid", -- solid | warning | collapsed | restoring
    collapsed = false,
    prop = nil,
    blocker = nil,
    fx = nil,
   }
  end
 end
 return tiles
end

function ET.isInsideTile(pos, tile)
 if not pos or not tile then return false end
 return math.abs((pos.x or 0) - tile.center.x) <= tile.halfSize
  and math.abs((pos.y or 0) - tile.center.y) <= tile.halfSize
end

-- Keep the two impact assets and their CP contracts next to precache.
function ET.stompImpact(pos,magic,radius)
 local fx=ParticleManager:CreateParticle(magic and ET.ASSETS.magic or ET.ASSETS.stompFx,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,pos)
 ParticleManager:SetParticleControl(fx,1,Vector(radius,0,0))
 ParticleManager:ReleaseParticleIndex(fx)
end
function ET.crack(startPos,delay)
 local fx=ParticleManager:CreateParticle(ET.ASSETS.splitterFx,PATTACH_WORLDORIGIN,nil)
 ParticleManager:SetParticleControl(fx,0,startPos)
 ParticleManager:SetParticleControl(fx,1,startPos)
 ParticleManager:SetParticleControl(fx,3,Vector(0,delay,0))
 return fx
end

local Floor=require("winter.bosses.titan_floor")
local Spirit=require("winter.bosses.titan_spirit")
local Split=require("winter.bosses.titan_splitter")
local function now() return GameRules:GetGameTime() end
local gear={}
for _,slot in ipairs({"hammer","totem","bracer","hair","shoulder"}) do
 gear[#gear+1]="models/heroes/elder_titan/elder_titan_"..slot..".vmdl"
end
local function free(st) return st and not st.closed and isAlive(st.boss) and not st.stage and not st.split end

-- Stable around the boss, so neighbouring destinations really are adjacent.
function ET.destinations(st)
 local pts={}
 local o=st.boss:GetAbsOrigin()
 for id,h in pairs(st.team) do
  if isAlive(h) then
   local p=h:GetAbsOrigin()
   pts[#pts+1]={id=id,p=p,angle=math.atan2(p.y-o.y,p.x-o.x)}
  end
 end
 table.sort(pts,function(a,b) return a.angle<b.angle or (a.angle==b.angle and a.id<b.id) end)
 local goals,gaps={},{}
 for i=1,math.min(4,#pts) do goals[i]=GetGroundPosition(pts[i].p,nil) end
 local n=#goals
 if n>1 then
  for i=1,(n==2 and 1 or n) do
   local a,b=goals[i],goals[i%n+1]
   gaps[#gaps+1]={p=GetGroundPosition((a+b)*.5,nil),d=(a-b):Length2D(),index=i}
  end
  table.sort(gaps,function(a,b) return a.d>b.d or (a.d==b.d and a.index<b.index) end)
  for i=1,math.min(2,#gaps) do
   if #goals<st.cfg.spiritCount then goals[#goals+1]=gaps[i].p end
  end
 end
 return goals
end

function ET.castAstralSpirits(m,st)
 if not free(st) then return false end
 local goals=ET.destinations(st)
 if #goals==0 then return false end
 st.stage="out"
 st.boss:Stop()
 st.boss.wcBusy=true
 st.boss:AddNewModifier(st.boss,nil,"modifier_wc_et_cast_lock",{})
 st.boss:StartGesture(ACT_DOTA_ANCESTRAL_SPIRIT)
 st.boss:EmitSound("Hero_ElderTitan.AncestralSpirit.Cast")
 for _,p in ipairs(goals) do Spirit.send(st,p) end
 Trace.log("boss",2,"ET_OUT",#goals)
 return true
end
local function channel(st)
 st.stage="stomp"
 st.due=now()+st.cfg.echoStompWindup
 st.boss:Stop()
 st.boss:EmitSound("Hero_ElderTitan.EchoStomp.Channel")
 Spirit.windup(st,st.boss,false)
 for _,sp in ipairs(st.spirits) do
  if isAlive(sp.unit) then Spirit.windup(st,sp.unit,true) end
 end
end
local function interrupt(st)
 for _,r in ipairs(st.sources) do Spirit.finish(st,r,false) end
 st.sources={}
 if isAlive(st.boss) then
  st.boss:StopSound("Hero_ElderTitan.EchoStomp.Channel")
  st.boss:FadeGesture(ACT_DOTA_CAST_ABILITY_1)
  st.boss:RemoveModifierByName("modifier_wc_et_cast_lock")
  st.boss.wcBusy=nil
 end
 for _,sp in ipairs(st.spirits) do Spirit.dispose(sp) end
 st.stage=nil st.spirits={}
end
local function advance(st)
 local b=st.boss
 if st.stage=="out" then
  local arrived=true
  for _,sp in ipairs(st.spirits) do
   if not Spirit.move(st,sp,sp.dest) then arrived=false end
  end
  if arrived then channel(st) end
 elseif st.stage=="stomp" and now()>=st.due then
  b:StopSound("Hero_ElderTitan.EchoStomp.Channel")
  b:EmitSound(st.fx.soundStomp)
  for _,r in ipairs(st.sources) do Spirit.finish(st,r,true) end
  st.sources={}
  b:RemoveModifierByName("modifier_wc_et_cast_lock")
  b.wcBusy=nil
  st.stage="back"
  st.success=0
  b:EmitSound("Hero_ElderTitan.AncestralSpirit.Return")
  for _,sp in ipairs(st.spirits) do
   sp.last=now()
   if sp.pose and not sp.pose:IsNull() then sp.pose:SetStackCount(1) end
  end
 elseif st.stage=="back" then
  for i=#st.spirits,1,-1 do
   local sp=st.spirits[i]
   if Spirit.move(st,sp,b:GetAbsOrigin()) then
    if isAlive(sp.unit) and next(sp.touched) then
     st.success=st.success+1
     local buff=b:AddNewModifier(b,nil,"modifier_wc_et_return",{duration=st.cfg.buffDuration})
     if buff then buff:SetStackCount(st.success) end
     b:EmitSound("Hero_ElderTitan.AncestralSpirit.Buff")
    end
    Spirit.dispose(sp)
    table.remove(st.spirits,i)
   end
  end
  if #st.spirits==0 then
   st.stage=nil b.wcBusy=nil
   Trace.log("boss",2,"ET_RETURN",st.success)
  end
 end
end

local function aura(st,h,name,inside)
 local mod=h:FindModifierByName(name)
 if inside and isAlive(h) then
  if not mod then h:AddNewModifier(st.boss,nil,name,{}) end
 elseif mod then mod:Destroy() end
end
local function clearHero(h)
 if h:IsNull() then return end
 for _,name in ipairs({"modifier_wc_et_sleep","modifier_wc_et_slow","modifier_wc_et_order_body","modifier_wc_et_order_spirit","modifier_wc_et_fall"}) do
  h:RemoveModifierByName(name)
 end
end
local function updateOrder(st)
 local current={}
 for _,h in pairs(st.team) do current[h]=true end
 for h in pairs(st.affected) do
  if not current[h] then
   clearHero(h)
   st.affected[h]=nil
   st.falls[h]=nil
  end
 end
 local r=st.cfg.auraRadius
 for _,h in pairs(st.team) do
  if h and not h:IsNull() then
   st.affected[h]=true
   local p=h:GetAbsOrigin()
   local magic=false
   for _,sp in ipairs(st.spirits) do
    if isAlive(sp.unit) and (sp.unit:GetAbsOrigin()-p):Length2D()<=r then magic=true break end
   end
   aura(st,h,"modifier_wc_et_order_body",(st.boss:GetAbsOrigin()-p):Length2D()<=r)
   aura(st,h,"modifier_wc_et_order_spirit",magic)
  end
 end
end

function ET.castEarthSplitter(m,st,pattern)
 if not free(st) then return false end
 return Split.launch(st,pattern)
end
local function close(st)
 if not st or st.closed then return end
 st.closed=true
 interrupt(st)
 Split.clear(st)
 Floor.clear(st.manager,st)
 for h in pairs(st.affected) do clearHero(h) end
end
local function frame(st)
 if st.closed then return end
 if not isAlive(st.boss) then close(st) return end
 if GameRules:IsGamePaused() then return .03 end
 if st.boss:IsStunned() or st.boss:IsHexed() then
  if st.stage and st.stage~="back" then interrupt(st) end
  if st.split and not st.split.started then Split.clear(st) end
 end
 if st.stage then advance(st) end
 if st.split then Split.tick(st) end
 Floor.tick(st.manager,st)
 if now()>=st.auraAt then updateOrder(st) st.auraAt=now()+.1 end
 return .03
end

function ET.precache(ctx)
 PrecacheUnitByNameSync(ET.CFG.unitName,ctx)
 PrecacheUnitByNameSync(ET.CFG.spiritUnitName,ctx)
 for _,path in ipairs(gear) do PrecacheResource("model",path,ctx) end
 PrecacheResource("model",ET.CFG.slab,ctx)
 PrecacheResource("model",ET.CFG.pit,ctx)
 PrecacheResource("particle",ET.ASSETS.stompFx,ctx)
 PrecacheResource("particle",ET.ASSETS.splitterFx,ctx)
 PrecacheResource("particle",ET.ASSETS.ambient,ctx)
 PrecacheResource("particle",ET.ASSETS.magic,ctx)
 PrecacheResource("particle",ET.ASSETS.bodyCast,ctx)
 PrecacheResource("particle",ET.ASSETS.spiritCast,ctx)
 PrecacheResource("particle",ET.ASSETS.ring,ctx)
 for _,suffix in ipairs({"natural_order_magical","natural_order_physical","ancestral_spirit_buff"}) do
  PrecacheResource("particle","particles/units/heroes/hero_elder_titan/elder_titan_"..suffix..".vpcf",ctx)
 end
 PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_elder_titan.vsndevts",ctx)
end

function ET.init()
 LinkLuaModifier("modifier_wc_et_fall","winter/bosses/titan_modifiers",LUA_MODIFIER_MOTION_VERTICAL)
 for _,name in ipairs({"modifier_wc_et_cast_lock","modifier_wc_et_projection","modifier_wc_et_return","modifier_wc_et_order_body","modifier_wc_et_order_spirit","modifier_wc_et_slow"}) do
  LinkLuaModifier(name,"winter/bosses/titan_modifiers",LUA_MODIFIER_MOTION_NONE)
 end
 Registry.register({
  id = "boss_elder_titan",
  title = "Древний Титан (Elder Titan)",
  kind = "boss",
  duration = ET.CFG.duration,
  onStart = function(mgr, encState)
   local c = mgr.arena and mgr.arena.center or Vector(0, 0, 0)
   local boss = CreateUnitByName(ET.CFG.unitName, c + Vector(0, 600, 0), true, nil, nil, DOTA_TEAM_BADGUYS)
   boss.winterFoe = true
   boss.boss = true
   boss.wc = "elder_titan"
   boss.wcCategory = "boss"
   mgr:trackEntity(boss, "boss_elder_titan")
   -- npc_dota_creature does not equip the default hero wearables.
   for _,path in ipairs(gear) do
    local item=SpawnEntityFromTableSynchronous("prop_dynamic",{model=path,solid=0,origin=boss:GetAbsOrigin()})
    if item then
     mgr:trackEntity(item,"et_equipment")
     if item.FollowEntity then item:FollowEntity(boss,true) end
    end
   end
   if mgr.arena and mgr.arena.foes then mgr.arena.foes[#mgr.arena.foes + 1] = boss end
   local st = {
    boss = boss,
    center=c,
    tiles = ET.buildTileGrid({ x = c.x, y = c.y, z = c.z }),
    spirits = {},
    nextActionAt = GameRules:GetGameTime() + 3.0,
    effects=ET,cfg=ET.CFG,fx=ET.ASSETS,team=mgr.team,manager=mgr,floor=Floor,inside=ET.isInsideTile,
    sources={},affected={},falls={},damage=Driver.damage,auraAt=0,
   }
   encState.etState = st
   for _,tile in pairs(st.tiles) do Floor.mount(tile,st.cfg) end
   Driver.register(mgr,{
    id = "elder_titan",
    kind = "elder_titan",
    entity = boss,
    phases = {
     { id = "phase_1", minHpPct = 55 },
     { id = "phase_2", minHpPct = 0 },
    },
    patterns = {
     { id = "astral_spirits", cooldown = 18, priority = 2.0 },
     { id = "echo_stomp", cooldown = 11, priority = 1.6, prefersMelee = true },
     { id = "splitter_line", cooldown = 9, priority = 1.4, major = true },
     { id = "splitter_cross", cooldown = 14, priority = 1.7, major = true, prefersCluster = true },
     { id = "splitter_radial", cooldown = 18, priority = 1.9, major = true, phaseTag = "phase_2" },
    },
   })
   boss:SetContextThink(DoUniqueString("et_frame"),function()
    local ok,result=pcall(frame,st)
    if ok then return result end
    st.error=tostring(result)
    print("[WC][ET] frame error "..st.error)
    close(st)
    return nil
   end,.03)
  end,
  onTick = function(mgr, encState, dt, world)
   local st = encState.etState
   if not st then return end
   if not isAlive(st.boss) then close(st) return end
   world = type(world) == "table" and world or mgr:getWorldSnapshot(false)
   local now = GameRules:GetGameTime()
   local bState=mgr.bosses:getBoss("elder_titan")
   if st.closed then return end
   local phase=bState.phase
   local targets=Driver.tick(mgr,bState,world,now)
   if phase~=bState.phase then
    for id,t in pairs(st.tiles) do if t.collapsed then Floor.restore(mgr,st,id) end end
   end
   if mgr.arena and mgr.arena.aiPaused then return end
   if not targets or not free(st) or now<st.nextActionAt then return end
   local pat,hint=Driver.choose(mgr,bState,world,now,targets)
   if not pat then return end
   local joint=pat=="astral_spirits" or pat=="echo_stomp"
   local patterns={splitter_line="single_line",splitter_cross="cross_split",splitter_radial="radial_fissure"}
   local issued=Driver.issue(mgr,bState,pat,hint.target,function()
    if joint then return ET.castAstralSpirits(mgr,st) end
    return ET.castEarthSplitter(mgr,st,patterns[pat])
   end)
   if issued then
    st.nextActionAt=now+4.2
    if joint then
     local paired=pat=="echo_stomp" and "astral_spirits" or "echo_stomp"
     mgr.bosses:setPatternCooldown(bState.id,paired,bState.patterns[paired].cooldown)
    end
   end
  end,
  onCleanup=function(mgr,state)
   close(state.etState)
   state.etState=nil
  end,
 })
end
return ET
