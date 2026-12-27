local sets={
bounty_hunter={"models/items/bounty_hunter/bh_prince_of_ratsia_armor/bh_prince_of_ratsia_armor.vmdl","models/items/bounty_hunter/bh_prince_of_ratsia_back/bh_prince_of_ratsia_back.vmdl","models/items/bounty_hunter/bh_prince_of_ratsia_head/bh_prince_of_ratsia_head.vmdl","models/items/bounty_hunter/bh_prince_of_ratsia_offhand_weapon/bh_prince_of_ratsia_offhand_weapon.vmdl","models/items/bounty_hunter/bh_prince_of_ratsia_shoulder/bh_prince_of_ratsia_shoulder.vmdl","models/items/bounty_hunter/bh_prince_of_ratsia_weapon/bh_prince_of_ratsia_weapon.vmdl"},
primal_beast={"models/items/primal_beast/frostivus_pb/frostivus_pb_arms.vmdl","models/items/primal_beast/frostivus_pb/frostivus_pb_back.vmdl","models/items/primal_beast/frostivus_pb/frostivus_pb_head.vmdl","models/items/primal_beast/frostivus_pb/frostivus_pb_legs.vmdl"},
sven={"models/items/sven/frostivus2018_sven_icewrack_guardian_arms/frostivus2018_sven_icewrack_guardian_arms.vmdl","models/items/sven/frostivus2018_sven_icewrack_guardian_back/frostivus2018_sven_icewrack_guardian_back.vmdl","models/items/sven/frostivus2018_sven_icewrack_guardian_belt/frostivus2018_sven_icewrack_guardian_belt.vmdl","models/items/sven/frostivus2018_sven_icewrack_guardian_head/frostivus2018_sven_icewrack_guardian_head.vmdl","models/items/sven/frostivus2018_sven_icewrack_guardian_shoulder/frostivus2018_sven_icewrack_guardian_shoulder.vmdl","models/items/sven/frostivus2018_sven_icewrack_guardian_weapon/frostivus2018_sven_icewrack_guardian_weapon.vmdl"},
pudge={"models/items/pudge/frostivus2018_pudge_walrus_slaughterer_arms/frostivus2018_pudge_walrus_slaughterer_arms.vmdl","models/items/pudge/frostivus2018_pudge_walrus_slaughterer_back/frostivus2018_pudge_walrus_slaughterer_back.vmdl","models/items/pudge/frostivus2018_pudge_walrus_slaughterer_belt/frostivus2018_pudge_walrus_slaughterer_belt.vmdl","models/items/pudge/frostivus2018_pudge_walrus_slaughterer_head/frostivus2018_pudge_walrus_slaughterer_head.vmdl","models/items/pudge/frostivus2018_pudge_walrus_slaughterer_off_hand/frostivus2018_pudge_walrus_slaughterer_off_hand.vmdl","models/items/pudge/frostivus2018_pudge_walrus_slaughterer_shoulder/frostivus2018_pudge_walrus_slaughterer_shoulder.vmdl","models/items/pudge/frostivus2018_pudge_walrus_slaughterer_weapon/frostivus2018_pudge_walrus_slaughterer_weapon.vmdl"},
lycan={"models/items/lycan/frostivus2018_lycan_savage_beast_armor/frostivus2018_lycan_savage_beast_armor.vmdl","models/items/lycan/frostivus2018_lycan_savage_beast_belt/frostivus2018_lycan_savage_beast_belt.vmdl","models/items/lycan/frostivus2018_lycan_savage_beast_head/frostivus2018_lycan_savage_beast_head.vmdl","models/items/lycan/frostivus2018_lycan_savage_beast_shoulders/frostivus2018_lycan_savage_beast_shoulders.vmdl","models/items/lycan/frostivus2018_lycan_savage_beast_weapon/frostivus2018_lycan_savage_beast_weapon.vmdl"},
juggernaut={"models/items/juggernaut/frostivus2018_jugg_northern_wanderer_arms/frostivus2018_jugg_northern_wanderer_arms.vmdl","models/items/juggernaut/frostivus2018_jugg_northern_wanderer_back/frostivus2018_jugg_northern_wanderer_back.vmdl","models/items/juggernaut/frostivus2018_jugg_northern_wanderer_head/frostivus2018_jugg_northern_wanderer_head.vmdl","models/items/juggernaut/frostivus2018_jugg_northern_wanderer_legs/frostivus2018_jugg_northern_wanderer_legs.vmdl","models/items/juggernaut/frostivus2018_jugg_northern_wanderer_weapon/frostivus2018_jugg_northern_wanderer_weapon.vmdl"},
drow_ranger={"models/heroes/drow/drow_bracer.vmdl","models/heroes/drow/drow_cape.vmdl","models/heroes/drow/drow_legs.vmdl","models/heroes/drow/drow_weapon.vmdl","models/heroes/drow/drow_quiver.vmdl","models/heroes/drow/drow_armor.vmdl","models/heroes/drow/drow_haircowl.vmdl"},
silencer={"models/items/silencer/frostivus2018_silencer_high_priest_arms/frostivus2018_silencer_high_priest_arms.vmdl","models/items/silencer/frostivus2018_silencer_high_priest_belt/frostivus2018_silencer_high_priest_belt.vmdl","models/items/silencer/frostivus2018_silencer_high_priest_head/frostivus2018_silencer_high_priest_head.vmdl","models/items/silencer/frostivus2018_silencer_high_priest_off_hand/frostivus2018_silencer_high_priest_off_hand.vmdl","models/items/silencer/frostivus2018_silencer_high_priest_shoulder/frostivus2018_silencer_high_priest_shoulder.vmdl","models/items/silencer/frostivus2018_silencer_high_priest_weapon/frostivus2018_silencer_high_priest_weapon.vmdl"},
rubick={"models/items/rubick/nutcracker_back/nutcracker_back.vmdl","models/items/rubick/nutcracker_head/nutcracker_head.vmdl","models/items/rubick/nutcracker_shoulder/nutcracker_shoulder.vmdl","models/items/rubick/nutcracker_weapon/nutcracker_weapon.vmdl"},
puck={"models/items/puck/puck_snowflake_elf_back/puck_snowflake_elf_back.vmdl","models/items/puck/puck_snowflake_elf_head/puck_snowflake_elf_head.vmdl","models/items/puck/puck_snowflake_elf_tail/puck_snowflake_elf_tail.vmdl"},
lich={"models/items/lich/frostivus2018_lich_frozenworlds_arms/frostivus2018_lich_frozenworlds_arms.vmdl","models/items/lich/frostivus2018_lich_frozenworlds_back/frostivus2018_lich_frozenworlds_back.vmdl","models/items/lich/frostivus2018_lich_frozenworlds_belt/frostivus2018_lich_frozenworlds_belt.vmdl","models/items/lich/frostivus2018_lich_frozenworlds_head/frostivus2018_lich_frozenworlds_head.vmdl","models/items/lich/frostivus2018_lich_frozenworlds_neck/frostivus2018_lich_frozenworlds_neck.vmdl"},
techies={"models/items/techies/frostivus2018_techies_squad_penguins_back/frostivus2018_techies_squad_penguins_back.vmdl","models/items/techies/frostivus2018_techies_squad_penguins_head/frostivus2018_techies_squad_penguins_head.vmdl","models/items/techies/frostivus2018_techies_squad_penguins_mount/frostivus2018_techies_squad_penguins_mount.vmdl","models/items/techies/frostivus2018_techies_squad_penguins_shoulder/frostivus2018_techies_squad_penguins_shoulder.vmdl","models/items/techies/frostivus2018_techies_squad_penguins_weapon/frostivus2018_techies_squad_penguins_weapon.vmdl"},
brewmaster={"models/items/brewmaster/gifts_of_the_northern_lands_arms/gifts_of_the_northern_lands_arms.vmdl","models/items/brewmaster/gifts_of_the_northern_lands_back/gifts_of_the_northern_lands_back.vmdl","models/items/brewmaster/gifts_of_the_northern_lands_head/gifts_of_the_northern_lands_head.vmdl","models/items/brewmaster/gifts_of_the_northern_lands_off_hand/gifts_of_the_northern_lands_off_hand.vmdl","models/items/brewmaster/gifts_of_the_northern_lands_shoulder/gifts_of_the_northern_lands_shoulder.vmdl","models/items/brewmaster/gifts_of_the_northern_lands_weapon/gifts_of_the_northern_lands_weapon.vmdl"},
-- KB §2.3.1 Winter Lineage Primeval Predator (ItemDefs 22806..22812, patch 7052; attached via KV Creature.AttachWearables)
blood={"models/items/blood_seeker/bloodseeker_relentless_hunter_head/bloodseeker_relentless_hunter_head.vmdl","models/items/blood_seeker/bloodseeker_relentless_hunter_arms/bloodseeker_relentless_hunter_arms.vmdl","models/items/blood_seeker/bloodseeker_relentless_hunter_back/bloodseeker_relentless_hunter_back.vmdl","models/items/blood_seeker/bloodseeker_relentless_hunter_belt/bloodseeker_relentless_hunter_belt.vmdl","models/items/blood_seeker/bloodseeker_relentless_hunter_shoulder/bloodseeker_relentless_hunter_shoulder.vmdl","models/items/blood_seeker/bloodseeker_relentless_hunter_off_hand/bloodseeker_relentless_hunter_off_hand.vmdl","models/items/blood_seeker/bloodseeker_relentless_hunter_weapon/bloodseeker_relentless_hunter_weapon.vmdl"},
-- KB §2.3.2 Wail of the Winter Revenant (ItemDefs 9657,9658,9685,9686,9687, patch 7052; attached via KV Creature.AttachWearables)
prophet={"models/items/death_prophet/woman_of_the_snow_belt/woman_of_the_snow_belt.vmdl","models/items/death_prophet/woman_of_the_snow_legs/woman_of_the_snow_legs.vmdl","models/items/death_prophet/woman_of_the_snow_misc/woman_of_the_snow_misc.vmdl","models/items/death_prophet/woman_of_the_snow_head/woman_of_the_snow_head.vmdl","models/items/death_prophet/woman_of_the_snow_armor/woman_of_the_snow_armor.vmdl"}
}
local nativeCreatureWearables={blood=true,prophet=true}
-- Modular hero-rig enemies whose verified default_item meshes are attached via KV Creature.AttachWearables (patch 7052).
-- arena.spawn skips runtime equipUnit for these to avoid duplicate meshes; W.equipUnit remains callable for tests,
-- npc_winter_megameepo stage-1 override, and fallback.
local nativeCreatureEnemyUnits={
 npc_winter_clockwerk=true,
 npc_winter_tinker=true,
 npc_winter_ursa=true,
 npc_winter_hoodwink=true,
 npc_winter_meepo=true,
 npc_winter_tiny=true,
}

local baseModels={
 primal_beast="models/heroes/primal_beast/primal_beast_base.vmdl",
 sven="models/heroes/sven/sven.vmdl",
 pudge="models/heroes/pudge/pudge.vmdl",
 lycan="models/heroes/lycan/lycan.vmdl",
 bounty_hunter="models/heroes/bounty_hunter/bounty_hunter.vmdl",
 juggernaut="models/heroes/juggernaut/juggernaut.vmdl",
 templar_assassin="models/heroes/lanaya/lanaya.vmdl",
 drow_ranger="models/heroes/drow/drow_base.vmdl",
 silencer="models/heroes/silencer/silencer.vmdl",
 rubick="models/heroes/rubick/rubick.vmdl",
 puck="models/heroes/puck/puck.vmdl",
 lich="models/heroes/lich/lich.vmdl",
 techies="models/heroes/techies/techies.vmdl",
 brewmaster="models/heroes/brewmaster/brewmaster.vmdl",
 wisp="models/heroes/wisp/wisp.vmdl",
 batrider="models/heroes/batrider/batrider.vmdl",
}
-- Fixed base pieces for slots not covered by a winter set.
sets.templar_assassin={"models/heroes/lanaya/lanaya_hair.vmdl","models/heroes/lanaya/lanaya_cowl_shoulder.vmdl","models/heroes/lanaya/lanaya_bracers_skirt.vmdl"}
sets.batrider={"models/heroes/batrider/batrider_head.vmdl","models/heroes/batrider/batrider_cloak.vmdl","models/heroes/batrider/batrider_belt.vmdl","models/heroes/batrider/batrider_mount.vmdl"}
sets.wisp={"models/items/io/io_ti7/io_ti7.vmdl","models/items/io/io_ti7/io_ti7_additive.vmdl","models/items/io/io_ti7/io_ti7_heart.vmdl"}
-- Default modular hero-rig equipment verified in local_vpk_cache/auto-7052/auto/vpk_paths.txt.
-- Prevents headless/naked normal hero-rig enemies until KV default_item ItemDefs are exported.
local enemySets={
 npc_winter_clockwerk={
  "models/heroes/rattletrap/rattletrap_armor.vmdl",
  "models/heroes/rattletrap/rattletrap_head.vmdl",
  "models/heroes/rattletrap/rattletrap_rocket.vmdl",
  "models/heroes/rattletrap/rattletrap_weapon.vmdl",
 },
 npc_winter_tinker={
  "models/heroes/tinker/tinker_body_head.vmdl",
  "models/heroes/tinker/tinker_cape.vmdl",
  "models/heroes/tinker/tinker_helmet.vmdl",
  "models/heroes/tinker/tinker_left_arm.vmdl",
  "models/heroes/tinker/tinker_right_arm.vmdl",
  "models/heroes/tinker/tinker_shoulders.vmdl",
 },
 npc_winter_ursa={
  "models/heroes/ursa/bracers.vmdl",
  "models/heroes/ursa/fur.vmdl",
  "models/heroes/ursa/helmet.vmdl",
  "models/heroes/ursa/skirt.vmdl",
 },
 npc_winter_hoodwink={
  "models/heroes/hoodwink/hoodwink_costume.vmdl",
  "models/heroes/hoodwink/hoodwink_crossbow.vmdl",
  "models/heroes/hoodwink/hoodwink_hood.vmdl",
  "models/heroes/hoodwink/hoodwink_tail.vmdl",
 },
 npc_winter_meepo={
  "models/heroes/meepo/bracers.vmdl",
  "models/heroes/meepo/hood.vmdl",
  "models/heroes/meepo/meepo_weapon.vmdl",
  "models/heroes/meepo/pack.vmdl",
  "models/heroes/meepo/shoulders.vmdl",
  "models/heroes/meepo/tail.vmdl",
 },
 -- tiny_04.vmdl is a monolithic body in VPK 7052 (no modular head/armor submodels); attach tiny_tree weapon.
 npc_winter_tiny={
  "models/heroes/tiny/tiny_tree/tiny_tree.vmdl",
 },
}
local W={
 PRESERVE_NATIVE_HERO_WEARABLES=true,
}
local EF_NODRAW=32
local wearable={dota_item_wearable=true,econ_wearable=true,wearable_item_server=true}
local function isPlayableHero(h)
 if not h or (h.IsNull and h:IsNull()) then return false end
 if h.IsRealHero then
  local ok,isHero=pcall(h.IsRealHero,h)
  if ok and isHero==true then return true end
 end
 if h.GetUnitName then
  local ok,name=pcall(h.GetUnitName,h)
  if ok and type(name)=="string" and name:find("^npc_dota_hero_")~=nil then return true end
 end
 return false
end
local function forEachNativeWearable(h,fn)
 if not h or (h.IsNull and h:IsNull()) or not h.FirstMoveChild then return end
 local okFirst,child=pcall(h.FirstMoveChild,h)
 if not okFirst then return end
 local seen={}
 while child do
  if seen[child] then break end
  seen[child]=true
  local peer=nil
  if child.NextMovePeer then
   local okPeer,nextPeer=pcall(child.NextMovePeer,child)
   if okPeer then peer=nextPeer end
  end
  if not (child.IsNull and child:IsNull()) and child.GetClassname then
   local okCls,cls=pcall(child.GetClassname,child)
   if okCls and cls and wearable[cls] then fn(child) end
  end
  child=peer
 end
end
local function setEntityNoDraw(e,hidden)
 if not e or (e.IsNull and e:IsNull()) then return end
 if hidden then
  if e.AddEffects then pcall(e.AddEffects,e,EF_NODRAW) end
 else
  if e.RemoveEffects then pcall(e.RemoveEffects,e,EF_NODRAW) end
 end
end
local loggedWearable={}
local function logWearableSpawn(h,m,requestedClass,actualClass,fallback,err,slotIdx,slotTotal)
 local ownerName=(h and h.GetUnitName and h:GetUnitName()) or "unknown"
 local entIdx=(h and h.entindex and h:entindex()) or -1
 local key=ownerName.."|"..tostring(actualClass).."|"..tostring(fallback).."|"..tostring(m)
 if loggedWearable[key] then return end
 loggedWearable[key]=true
 local reason=(fallback and err~=nil) and (" err="..tostring(err)) or ""
 local slotInfo=(slotIdx and slotTotal) and string.format(" slot=%d/%d",slotIdx,slotTotal) or ""
 local msg=string.format("owner=%s#%s%s req=%s actual=%s fallback=%s model=%s%s",
  tostring(ownerName),tostring(entIdx),slotInfo,tostring(requestedClass),tostring(actualClass),tostring(fallback),tostring(m),reason)
 local okT,tr=pcall(require,"winter.trace")
 if okT and tr and type(tr.note)=="function" then
  pcall(tr.note,"WARDROBE_SPAWN",msg)
 elseif okT and tr and type(tr.event)=="function" then
  pcall(tr.event,"WARDROBE_SPAWN",h,nil,msg)
 end
end
local function spawnWearablePiece(h,m,slotIdx,slotTotal)
 if not SpawnEntityFromTableSynchronous then return nil end
 local origin=h:GetAbsOrigin()
 local usedFallback=false
 local wearableErr=nil
 -- UNVERIFIED_L3: dota_item_wearable enables native Source 2 portrait rendering; verify live in Codex L3 probe.
 local ok,e=pcall(SpawnEntityFromTableSynchronous,"dota_item_wearable",{model=m,origin=origin})
 if not ok or not e or (e.IsNull and e:IsNull()) then
  usedFallback=true
  wearableErr=(not ok and e) or "returned_nil_or_null"
  local okFb,eFb=pcall(SpawnEntityFromTableSynchronous,"prop_dynamic",{model=m,solid=0,origin=origin})
  if okFb then e=eFb else e=nil end
 end
 local valid=e and (not e.IsNull or not e:IsNull())
 local actualClass=valid and ((e.GetClassname and e:GetClassname()) or (usedFallback and "prop_dynamic" or "dota_item_wearable")) or "nil"
 logWearableSpawn(h,m,"dota_item_wearable",actualClass,usedFallback,wearableErr,slotIdx,slotTotal)
 if valid then
  e._wcOwnedWearable=true
  if e.SetOwner then pcall(e.SetOwner,e,h) end
  if e.FollowEntity then e:FollowEntity(h,true) end
  if h.wcColor and e.SetRenderColor then e:SetRenderColor(h.wcColor[1],h.wcColor[2],h.wcColor[3]) end
  if h.wcHide and e.AddEffects then e:AddEffects(EF_NODRAW) end
  return e
 end
 return nil
end
local function strip(h)
 if not h or (h.IsNull and h:IsNull()) then return end
 if W.PRESERVE_NATIVE_HERO_WEARABLES then return end
 local log=require("winter.trace").event
 local seen={}
 local owned={}
 local ownedIdx={}
 for _,piece in pairs(h.wcOutfit or {}) do
  if piece and (not piece.IsNull or not piece:IsNull()) then
   owned[piece]=true
   if piece.entindex then ownedIdx[piece:entindex()]=true end
  end
 end
 local function isOwned(e)
  if e._wcOwnedWearable==true or owned[e]==true then return true end
  if e.entindex and ownedIdx[e:entindex()]==true then return true end
  return false
 end
 local function discard(e)
  if seen[e] or e:IsNull() or isOwned(e) then return end
  seen[e]=true
  log("WARDROBE_STRIP",h,nil,e:GetClassname(),e:entindex(),e:GetModelName())
  e:AddEffects(EF_NODRAW)
  UTIL_Remove(e)
 end
 local child=h:FirstMoveChild()
 while child do
  local peer=child:NextMovePeer()
  if wearable[child:GetClassname()] then discard(child) end
  child=peer
 end
 local now=GameRules:GetGameTime()
 if h.wcScan and h.wcScan>now then return end
 h.wcScan=now+1
 for class in pairs(wearable) do
  for _,e in pairs(Entities:FindAllByClassname(class) or {}) do
   if not e:IsNull() and (e:GetMoveParent()==h or (not e:GetMoveParent() and e:GetOwnerEntity()==h)) then discard(e) end
  end
 end
 local model=h:GetModelName()
 if h.wcSeenModel~=model then
  h.wcSeenModel=model
  log("WARDROBE_MODEL",h,nil,model,h.wcHide)
 end
 for _,m in pairs(h:FindAllModifiers()) do
  if not m:IsNull() and m.IsCosmetic and m:IsCosmetic() then
   log("WARDROBE_FX",h,nil,m:GetName())
   m:Destroy()
  end
 end
end
W.strip=strip
function W.precache(ctx)
 for k,list in pairs(sets) do
  if nativeCreatureWearables[k] or not W.PRESERVE_NATIVE_HERO_WEARABLES then
   for _,m in ipairs(list) do PrecacheModel(m,ctx) end
  end
 end
 for _,list in pairs(enemySets) do for _,m in ipairs(list) do PrecacheModel(m,ctx) end end
end
function W.clear(h)
 if not h then return end
 if h.wcHiddenNative then
  for e in pairs(h.wcHiddenNative) do
   setEntityNoDraw(e,false)
  end
  h.wcHiddenNative=nil
 end
 for _,e in pairs(h.wcOutfit or {}) do
  if e and e._wcOwnedWearable~=false and (not e.IsNull or not e:IsNull()) and UTIL_Remove then
   UTIL_Remove(e)
  end
 end
 h.wcOutfit=nil h.wcHide=nil h.wcScan=nil h.wcSeenModel=nil h.wcColor=nil
end
function W.setColor(h,r,g,b)
 if not h or (h.IsNull and h:IsNull()) or r==nil or g==nil or b==nil then return end
 h.wcColor={r,g,b}
 if h.SetRenderColor then h:SetRenderColor(r,g,b) end
 local seen={}
 local function applyColor(e)
  if not e or (e.IsNull and e:IsNull()) or seen[e] then return end
  seen[e]=true
  if e.SetRenderColor then e:SetRenderColor(r,g,b) end
 end
 for _,e in pairs(h.wcOutfit or {}) do applyColor(e) end
 forEachNativeWearable(h,applyColor)
end
function W.usesNativeCreatureWearables(unitName)
 return unitName~=nil and nativeCreatureEnemyUnits[unitName]==true
end
function W.equipUnit(u,overrideName)
 if not u or (u.IsNull and u:IsNull()) then return 0 end
 local unitName=overrideName or (u.GetUnitName and u:GetUnitName())
 local list=unitName and enemySets[unitName]
 if not list then return 0 end
 u.wcOutfit=u.wcOutfit or {}
 local count=0
 for i,m in ipairs(list) do
  local old=u.wcOutfit[i]
  if not old or (old.IsNull and old:IsNull()) then
   local e=spawnWearablePiece(u,m,i,#list)
   if e then u.wcOutfit[i]=e end
  end
  local cur=u.wcOutfit[i]
  if cur and (not cur.IsNull or not cur:IsNull()) then count=count+1 end
 end
 return count
end
function W.refreshIo(h)
 if h.wcIoLogged or not h:IsAlive() then return end
 h.wcIoLogged=true
 local log=require("winter.trace").event
 log("IO_NATIVE",h,nil,h:GetModelName())
 local u=h:FirstMoveChild()
 while u do log("IO_CHILD",h,nil,u:GetClassname(),u:GetModelName()) u=u:NextMovePeer() end
end
function W.hide(h,hidden)
 if not h or (h.IsNull and h:IsNull()) then return end
 hidden=(hidden==true)
 local hadState=(h.wcHide==true) or (h.wcHiddenNative~=nil) or (h.wcOutfit~=nil)
 if not hidden and not hadState then return end
 h.wcHide=hidden
 local seen={}
 local function toggle(e)
  if not e or (e.IsNull and e:IsNull()) or seen[e] then return end
  seen[e]=true
  setEntityNoDraw(e,hidden)
 end
 for _,e in pairs(h.wcOutfit or {}) do
  toggle(e)
 end
 if hidden then
  h.wcHiddenNative=h.wcHiddenNative or {}
  forEachNativeWearable(h,function(e)
   h.wcHiddenNative[e]=true
   toggle(e)
  end)
 else
  for e in pairs(h.wcHiddenNative or {}) do
   toggle(e)
  end
  forEachNativeWearable(h,toggle)
  h.wcHiddenNative=nil
 end
end
function W.equip(h,k)
 if not h or (h.IsNull and h:IsNull()) then return end
 if k=="wisp" or nativeCreatureWearables[k] then return end -- Preserve engine wearables; blood/prophet use KV Creature.AttachWearables (no duplicate runtime pieces).
 if W.PRESERVE_NATIVE_HERO_WEARABLES and (isPlayableHero(h) or sets[k]) then return end
 local list=sets[k]
 if not list then return end
 strip(h)
 if not h.wcHide and not h:HasModifier("modifier_lycan_shapeshift") and (h:GetModelName() or ""):find("^models/items/") then
  local base=baseModels[k]
  if base then h:SetOriginalModel(base) h:SetModel(base) end
 end
 h.wcOutfit=h.wcOutfit or {}
 for i,m in ipairs(list) do
  local old=h.wcOutfit[i]
  if not old or (old.IsNull and old:IsNull()) then
   local e=spawnWearablePiece(h,m,i,#list)
   if e then h.wcOutfit[i]=e end
  end
 end
end
return W
