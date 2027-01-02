-- R7 §17.3.17 Io Complete Rework (Confirmed Dec 24, 18:53 MSK):
--   Q Tether: controllable multi-links (up to 3 allies, toggle per-ally), 150% total heal/mana transfer split equally
--   W Spirits: 1 big orbital spirit (R6 preserved, cancelled growth removed)
--   Innate Equilibrium ("Эмпатия"): exact 70/30 bidirectional network split for damage (enemy/friendly/genuine self-damage; never HP-as-resource costs) & individual effect durations (R8)
--   R Relocate: Portal Pair (A <-> B) built on shared winter/spatial.lua with exit lockout & portal-aware Tether length
local Spatial = require("winter.spatial")
local Trace = require("winter.trace")
local RosterCfg = require("winter.roster_cfg")

local IoR7 = {}

IoR7.CFG = {
 maxLinks = RosterCfg.links or 3, -- Io + up to 3 allies = 4 heroes total
 totalTransferEfficiency = 1.50, -- 150% split equally: 1->150%, 2->75%, 3->50%
 portalMinSeparation = RosterCfg.portalMinSeparation or 300, -- [П]
 portalTriggerRadius = RosterCfg.portalTriggerRadius or 110, -- [П]
 portalExitLockoutRadius = RosterCfg.portalExitLockoutRadius or 175, -- prevents infinite ping-pong until unit walks outside [П]
 portalDuration = RosterCfg.portalDuration or 25.0, -- [П]
 portalCooldown = RosterCfg.portalCooldown or 12.0, -- [П]
 portalTick = RosterCfg.portalTick or 0.05, -- [П] 20 Hz active portal traversal poll
 allowHeroWithGreevilsThroughPortal = false, -- [П] open design decision; never silently strips Greevils!
}

IoR7.empathyGuard = false -- strict anti-recursion guard (damage)
IoR7.empathyDepth = IoR7.empathyDepth or 0 -- strict re-entrancy depth guard (damage)
IoR7.empathyModGuard = false -- strict anti-recursion guard (modifier duration split)
IoR7._portalGenSeq = IoR7._portalGenSeq or 0
IoR7.activePortals = {} -- [ownerKey] = { gen, a, b, active, expiresAt, lockouts = { [unitKey] = exitPortalId } }

-- Exact R7 §17.3.17 Q Tether per-ally heal/mana transfer multiplier.
function IoR7.transferSharePerAlly(linkCount)
 local n = math.max(0, math.min(IoR7.CFG.maxLinks, math.floor(tonumber(linkCount) or 0)))
 if n <= 0 then return 0 end
 return IoR7.CFG.totalTransferEfficiency / n
end

-- Exact R7 §17.3.17 Innate Equilibrium ("Эмпатия") 70/30 split for damage AND individual modifier durations.
-- originalId: id of unit hit originally (either "io" or one of linkedAllyIds)
-- linkedAllyIds: array of currently linked ally IDs (1..3)
-- Returns table { io = val, allies = { [allyId] = val }, total = sum }
function IoR7.computeEmpathySplit(amount, isIoOriginal, originalAllyId, linkedAllyIds)
 amount = tonumber(amount) or 0
 local allies = linkedAllyIds or {}
 local n = #allies
 local out = { io = 0, allies = {}, total = amount }
 if n == 0 or amount <= 0 then
  if isIoOriginal then out.io = amount else out.allies[originalAllyId] = amount end
  return out
 end
 if isIoOriginal then
  -- Io keeps 70% + 15% = 85%; 15% split equally among all linked allies
  out.io = amount * 0.85
  local share = (amount * 0.15) / n
  for _, aid in ipairs(allies) do out.allies[aid] = share end
 else
  -- Original linked ally keeps 70% + (15% / n); Io takes 15%; other linked allies take 15% / n
  out.io = amount * 0.15
  local share = (amount * 0.15) / n
  for _, aid in ipairs(allies) do
   if aid == originalAllyId then
    out.allies[aid] = amount * 0.70 + share
   else
    out.allies[aid] = share
   end
  end
 end
 return out
end

-- Pure-Lua classification for Empathy modifier duration splitting (Package 6 §6 reversal).
-- R8: explicit unit-target effects only. A positive effect needs a confirmed primary target.
-- NOTE: Valve modifier names below are UNVERIFIED_KV against patch 7052 npc_items.txt / npc_abilities.txt.
IoR7.damageFilterInstalled = IoR7.damageFilterInstalled or false
local NEGATIVE_EMPATHY_ITEM_MODS = {
 -- Negative active single-target item debuffs ONLY (positive item buffs removed per Package 6 §6)
 modifier_item_solar_crest_armor_reduction = true,
 modifier_item_medallion_of_courage_armor_reduction = true,
 modifier_item_orchid_malevolence_debuff = true,
 modifier_item_bloodthorn_debuff = true,
 modifier_item_sheepstick_debuff = true,
 modifier_item_nullifier_mute = true,
 modifier_item_ethereal_blade_ethereal = true,
 modifier_item_rod_of_atos_debuff = true,
 modifier_item_spirit_vessel_damage = true,
 modifier_item_urn_damage = true,
 modifier_item_halberd_debuff = true,
}
local PROHIBITED_EMPATHY_MODS = {
 -- Consumables / saves / self-states / transformations / knockback
 modifier_flask_healing = true,
 modifier_clarity_potion = true,
 modifier_tango_heal = true,
 modifier_bottle_regeneration = true,
 modifier_knockback = true,
 modifier_eul_cyclone = true,
 modifier_invulnerable = true,
 modifier_magic_immune = true,
 modifier_black_king_bar_immune = true,
 modifier_juggernaut_omnislash = true,
 modifier_juggernaut_blade_fury = true,
 modifier_lycan_shapeshift = true,
 modifier_sven_warcry = true,
 modifier_bounty_hunter_wind_walk = true,
 modifier_abaddon_borrowed_time = true,
 modifier_dazzle_shallow_grave = true,
 modifier_wisp_overcharge=true,
 modifier_item_crimson_guard_extra=true,
 modifier_item_force_staff_active=true,
}
local TARGET_BUFFS={
 modifier_ogre_magi_bloodlust=true,
 modifier_item_glimmer_cape_fade=true,
 modifier_item_solar_crest_armor_addition=true,
 modifier_item_lotus_orb_active=true,
 modifier_item_pavise_shield=true,
 modifier_item_medallion_of_courage_armor_addition=true,
 modifier_abaddon_aphotic_shield=true,
}
function IoR7.classifyModifier(modName, duration, opts)
 if type(modName) ~= "string" or modName == "" then return false, "invalid_name" end
 local dur = tonumber(duration) or -1
 if dur <= 0 then return false, "non_positive_duration" end
 if opts then
  if opts.isAura or opts.is_aura or opts.isAoeSecondary or opts.is_aoe_secondary then return false, "aura_or_aoe" end
  if TARGET_BUFFS[modName] then
   if opts.primary and opts.sameTeam then return true,"positive_single_target" end
   return false,"unconfirmed_target"
  end
  if opts.primary and opts.sameTeam and (opts.isBuff or opts.isDebuff~=true)
     and not PROHIBITED_EMPATHY_MODS[modName] and not modName:find("^modifier_item_")
     and not modName:find("^modifier_wc_") and not modName:find("^modifier_winter_")
     and not modName:find("^modifier_wisp_") and not modName:find("_aura") then
   return true,"positive_single_target"
  end
  if opts.isBuff == true or opts.is_buff == true then return false, "positive_buff" end
  if opts.isDebuff == false or opts.is_debuff == false then return false, "not_debuff" end
  if opts.isSelf then return false, "self_cast" end
 end
 if TARGET_BUFFS[modName] or PROHIBITED_EMPATHY_MODS[modName] then return false, "prohibited_modifier" end
 if modName:find("^modifier_item_") and not NEGATIVE_EMPATHY_ITEM_MODS[modName] then
  return false, "non_negative_item"
 end
 if modName:find("^modifier_wc_") or modName:find("^modifier_winter_") or modName:find("^modifier_wisp_") or modName:find("^modifier_fountain_") or modName:find("^modifier_aura_") or modName:find("^modifier_rune_") or modName:find("_aura$") or modName:find("_aura_") then
  return false, "excluded_prefix_or_aura"
 end
 local isExplicitDebuff = opts and (opts.isDebuff == true or opts.is_debuff == true)
 if opts and opts.sameTeam and not isExplicitDebuff then
  return false, "ally_cast_blocked"
 end
 return true, "negative_single_target"
end
function IoR7.isEmpathyEligibleModifier(modName, duration, opts)
 local ok = IoR7.classifyModifier(modName, duration, opts)
 return ok
end

-- =========================================================================
-- Portal Pair State Machine (Shared Space Logic via winter/spatial.lua)
-- =========================================================================

-- Check whether a portal end can be placed at pos without violating minimum separation.
-- Accepts either a portal pair table (e.g. m.portals) or an ownerKey in IoR7.activePortals.
function IoR7.canPlacePortal(pairOrOwner, pos, now)
 if not pos then return false, "invalid_position" end
 local p = (type(pairOrOwner) == "table") and pairOrOwner or (pairOrOwner ~= nil and IoR7.activePortals[pairOrOwner] or nil)
 if not p then return true, nil end
 if p.expiresAt and now and now >= p.expiresAt then return true, nil end
 local other = (p.nextSlot == "a") and p.b or p.a
 if other and Spatial.dist2D(pos, other) < IoR7.CFG.portalMinSeparation then
  return false, "too_close_to_other_portal"
 end
 return true, nil
end

function IoR7.placePortal(ownerKey, pos, now)
 now = now or 0
 local p = IoR7.activePortals[ownerKey]
 if p and p.expiresAt and now >= p.expiresAt then
  IoR7.activePortals[ownerKey] = nil
  p = nil
 end
 if not p then
  IoR7._portalGenSeq = (IoR7._portalGenSeq or 0) + 1
  p = { ownerKey = ownerKey, gen = IoR7._portalGenSeq, a = nil, b = nil, active = false, expiresAt = now + IoR7.CFG.portalDuration, lockouts = {}, nextSlot = "a" }
  IoR7.activePortals[ownerKey] = p
 end
 -- Reject placing second end closer than portalMinSeparation to existing end
 local okPlace, reason = IoR7.canPlacePortal(p, pos, now)
 if not okPlace then
  return nil, reason
 end
 IoR7._portalGenSeq = (IoR7._portalGenSeq or 0) + 1
 p.gen = IoR7._portalGenSeq
 p.lockouts = {} -- clean generation reset
 local copy = { x = pos.x or 0, y = pos.y or 0, z = pos.z or 0 }
 if p.nextSlot == "a" then
  p.a = copy
  p.nextSlot = "b"
 else
  p.b = copy
  p.nextSlot = "a"
 end
 p.active = (p.a ~= nil and p.b ~= nil)
 p.expiresAt = now + IoR7.CFG.portalDuration
 Trace.log("combat", 2, "IO_PORTAL_PLACE", tostring(ownerKey), "gen=" .. p.gen, "active=" .. tostring(p.active))
 return p, nil
end

-- 1-Cast Portal Pair placement: atomically activates both A and B with optional initial self-lockout on end "a".
function IoR7.placePortalPair(ownerKey, posA, posB, now, initialLockoutUnitKey)
 if not posA or not posB then return nil, "invalid_position" end
 if Spatial.dist2D(posA, posB) < IoR7.CFG.portalMinSeparation then
  return nil, "too_close_to_other_portal"
 end
 now = now or 0
 IoR7._portalGenSeq = (IoR7._portalGenSeq or 0) + 1
 local p = {
  ownerKey = ownerKey,
  gen = IoR7._portalGenSeq,
  a = { x = posA.x or 0, y = posA.y or 0, z = posA.z or 0 },
  b = { x = posB.x or 0, y = posB.y or 0, z = posB.z or 0 },
  active = true,
  expiresAt = now + IoR7.CFG.portalDuration,
  lockouts = {},
  nextSlot = "a",
 }
 if initialLockoutUnitKey ~= nil then
  p.lockouts[initialLockoutUnitKey] = "a"
 end
 IoR7.activePortals[ownerKey] = p
 Trace.log("combat", 2, "IO_PORTAL_PLACE_PAIR", tostring(ownerKey), "gen=" .. p.gen, "active=true")
 return p, nil
end

function IoR7.clearPortals(ownerKey)
 if ownerKey then
  IoR7.activePortals[ownerKey] = nil
 else
  IoR7.activePortals = {}
 end
end

function IoR7.getActivePortalList()
 local out = {}
 for _, p in pairs(IoR7.activePortals) do
  if p.active then out[#out + 1] = p end
 end
 return out
end

-- Compute portal-aware Tether length between Io and an ally (R7 §17.3.17: e.g. 300 + 400 = 700!).
function IoR7.effectiveTetherDistance(ioPos, allyPos, portalsOverride)
 return Spatial.effectiveDistance(ioPos, allyPos, portalsOverride or IoR7.getActivePortalList())
end

-- Pure-Lua testable portal traversal check with per-unit exit lockout preventing infinite ping-pong!
-- Returns: shouldTeleport (bool), destPos ({x,y,z}), exitEnd ("a"|"b")
function IoR7.stepUnitPortalCheck(pair, unitKey, unitPos, hasLatchedGreevils)
 if not pair or not pair.active or not pair.a or not pair.b then return false, nil, nil end
 if hasLatchedGreevils and not IoR7.CFG.allowHeroWithGreevilsThroughPortal then
  return false, nil, nil
 end
 local lockedEnd = pair.lockouts[unitKey]
 if lockedEnd then
  local lockPos = (lockedEnd == "a") and pair.a or pair.b
  if Spatial.dist2D(unitPos, lockPos) > IoR7.CFG.portalExitLockoutRadius then
   pair.lockouts[unitKey] = nil
  else
   return false, nil, nil
  end
 end
 if Spatial.dist2D(unitPos, pair.a) <= IoR7.CFG.portalTriggerRadius then
  pair.lockouts[unitKey] = "b"
  local offX = (unitPos.x or 0) - pair.a.x
  local offY = (unitPos.y or 0) - pair.a.y
  return true, { x = pair.b.x + offX * 0.25, y = pair.b.y + offY * 0.25, z = pair.b.z }, "b"
 elseif Spatial.dist2D(unitPos, pair.b) <= IoR7.CFG.portalTriggerRadius then
  pair.lockouts[unitKey] = "a"
  local offX = (unitPos.x or 0) - pair.b.x
  local offY = (unitPos.y or 0) - pair.b.y
  return true, { x = pair.a.x + offX * 0.25, y = pair.a.y + offY * 0.25, z = pair.a.z }, "a"
 end
 return false, nil, nil
end

-- Sweep the actual movement segment. Never query enemies across the portal gap.
function IoR7.crossing(a,b,used)
 local best
 for _,pair in pairs(IoR7.activePortals) do
  if pair.active and not (used and used[pair]) then
   for _,side in ipairs({"a","b"}) do
    local entry=pair[side]
    local exit=pair[side=="a" and "b" or "a"]
    local hit,t,p=Spatial.segmentCircleHit(a,b,entry,IoR7.CFG.portalTriggerRadius)
    if hit and (not best or t<best.t) then
     best={pair=pair,entry=Vector(entry.x,entry.y,entry.z or 0),t=t,at=Vector(p.x,p.y,p.z or a.z),
      dest=Vector(exit.x,exit.y,(exit.z or 0)+a.z-(entry.z or 0))}
    end
   end
  end
 end
 return best
end

-- Engine linear projectile: only resume on actual end-of-leg, never on a unit hit.
local routes,serial={},0
function IoR7.linear(opts,used)
 local v=opts.vVelocity
 local first=opts.vSpawnOrigin
 local cross=next(IoR7.activePortals) and IoR7.crossing(first,first+v:Normalized()*opts.fDistance,used)
 if not cross or cross.t>=1 then return ProjectileManager:CreateLinearProjectile(opts) end
 used=used or {}
 used[cross.pair]=true
 local leg={}
 for k,value in pairs(opts) do leg[k]=value end
 leg.fDistance=opts.fDistance*cross.t
 opts.fDistance=opts.fDistance-leg.fDistance
 opts.vSpawnOrigin=cross.dest
 if leg.fDistance<0.01 then return IoR7.linear(opts,used) end
 serial=serial+1
 local id=serial
 leg.ExtraData={wcRoute=id}
 for k,value in pairs(opts.ExtraData or {}) do leg.ExtraData[k]=value end
 routes[id]={opts=opts,used=used,cross=cross}
 GameRules:GetGameModeEntity():SetContextThink("wcIoRoute"..id,function() routes[id]=nil end,leg.fDistance/v:Length2D()+1)
 return ProjectileManager:CreateLinearProjectile(leg)
end
function IoR7.resumeLinear(extra,loc)
 local id=extra and tonumber(extra.wcRoute)
 local r=id and routes[id]
 if not r then return end
 routes[id]=nil
 if not loc or Spatial.dist2D(loc,r.cross.at)>IoR7.CFG.portalTriggerRadius then return end
 local src=r.opts.Source
 if not src or src:IsNull() or r.opts.Ability:IsNull() then return end
 if not r.cross.pair.active or IoR7.activePortals[r.cross.pair.ownerKey]~=r.cross.pair then r.opts.vSpawnOrigin=r.cross.at end
 IoR7.linear(r.opts,r.used)
end

-- Keep the same target, effect, dodgeability and spell payload on a new flight.
-- Retire the old leg before destruction because it may send a nil-target callback.
local tracking={}
function IoR7.track(opts)
 if not ProjectileManager.DestroyTrackingProjectile or not next(IoR7.activePortals) then
  return ProjectileManager:CreateTrackingProjectile(opts)
 end
 serial=serial+1
 local id=serial
 opts.ExtraData=opts.ExtraData or {}
 opts.ExtraData.wcTransit=id
 opts.ExtraData.wcLeg=1
 local prev=opts.vSourceLoc or opts.Source:GetAbsOrigin()
 local handle=ProjectileManager:CreateTrackingProjectile(opts)
 if not handle then return end
 tracking[id]={prev=prev,opts=opts,handle=handle,used={},leg=1,last=GameRules:GetGameTime()}
 GameRules:GetGameModeEntity():SetContextThink("wcIoTrack"..id,function()
  local r=tracking[id]
  if not r then return end
  if GameRules:GetGameTime()-r.last<2 then return 2 end
  if r.opts.Ability and r.opts.Ability:IsNull() then tracking[id]=nil return end
  if r.opts.Target and r.opts.Target.IsNull and r.opts.Target:IsNull() then tracking[id]=nil return end
  if ProjectileManager.GetTrackingProjectileLocation and ProjectileManager:GetTrackingProjectileLocation(r.handle) then return 2 end
  tracking[id]=nil
 end,2)
 return handle
end

function IoR7.endTracking(data)
 local id=data and tonumber(data.wcTransit)
 if not id then return true end
 local r=tracking[id]
 if not r or r.leg~=tonumber(data.wcLeg) then return false end
 tracking[id]=nil
 return true
end

function IoR7.thinkTracking(pos,data)
 local id=data and tonumber(data.wcTransit)
 if not id then return pos end
 local r=tracking[id]
 if not r or r.leg~=tonumber(data.wcLeg) then return nil end
 r.last=GameRules:GetGameTime()
 local cross=IoR7.crossing(r.prev,pos,r.used)
 r.prev=pos
 if not cross then return pos end
 local opts={ExtraData={}}
 for k,v in pairs(r.opts) do if k~="ExtraData" then opts[k]=v end end
 for k,v in pairs(r.opts.ExtraData) do opts.ExtraData[k]=v end
 opts.ExtraData.wcLeg=r.leg+1
 opts.Source=nil
 opts.iSourceAttachment=nil
 opts.vSourceLoc=cross.dest
 local handle=ProjectileManager:CreateTrackingProjectile(opts)
 if not handle then return pos end
 local old=r.handle
 r.used[cross.pair]=true
 r.prev,r.handle,r.leg,r.opts=cross.dest,handle,r.leg+1,opts
 ProjectileManager:DestroyTrackingProjectile(old)
 return cross.at,cross.dest
end

return IoR7
