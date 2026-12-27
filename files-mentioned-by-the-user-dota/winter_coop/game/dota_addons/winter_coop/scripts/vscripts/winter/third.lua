local X=require("winter.pack_common")
local C=require("winter.third_cfg")
local B=require("winter.hunter")
local J=require("winter.swordsman")
local Z={B=B,J=J}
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
local art={spinJ="juggernaut/juggernaut_blade_fury",
 toss="bounty_hunter/bounty_hunter_suriken_toss",
 surikenImpact="bounty_hunter/bounty_hunter_suriken_impact",
 surikenBounce="bounty_hunter/bounty_hunter_suriken_toss_bounce",
 trackCast="bounty_hunter/bounty_hunter_track_cast",
 trackShield="bounty_hunter/bounty_hunter_track_shield",
 trackTrail="bounty_hunter/bounty_hunter_track_trail",
 coin="particles/generic_gameplay/lasthit_coins.vpcf",
 scroll="bounty_hunter/bounty_hunter_track_scroll",cut="bounty_hunter/bounty_hunter_jinada",
 lunge="pangolier/pangolier_swashbuckler_dash",wind="windrunner/windrunner_windrun",
 swingJ="juggernaut/jugg_attack_blur",flashJ="juggernaut/juggernaut_crit_tgt",
 pulseJ="necrolyte/necrolyte_pulse_friend",healJ="necrolyte/necrolyte_pulse_friend_explosion"
}
for k,path in pairs(art) do X.fx[k]=(path:find("^particles/") and "" or "particles/units/heroes/hero_")..path..(path:find("%.vpcf$") and "" or ".vpcf") end
X.models.cheese="models/props_gameplay/cheese.vmdl"
function Z.precache(ctx)
 for _,k in ipairs({"juggernaut","bounty_hunter","necrolyte"}) do
  PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_"..k..".vsndevts",ctx)
 end
 PrecacheResource("particle","particles/units/heroes/hero_venomancer/venomancer_poison_debuff.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_lich/lich_slowed_cold.vpcf",ctx)
 PrecacheResource("particle","particles/units/heroes/hero_bane/bane_enfeeble.vpcf",ctx)
 PrecacheResource("particle","particles/generic_gameplay/lasthit_coins.vpcf",ctx)
 for _,item in ipairs(require("winter.potions").items) do PrecacheItemByNameSync(item,ctx) end
end
function Z.init(mode,s,mods)
 for _,k in ipairs({"poison","mark","slow3","cheese","client","stance","series","dash"}) do
  LinkLuaModifier("modifier_wc_"..k,"wc_third",LUA_MODIFIER_MOTION_NONE)
 end
 for _,k in ipairs({"poison_dot","poison_slow","poison_vuln"}) do
  LinkLuaModifier("modifier_wc_"..k,"winter/modifier_wc_bh_poisons",LUA_MODIFIER_MOTION_NONE)
 end
 B.state=s
 ListenToGameEvent("npc_spawned",function(e)
  local u=EntIndexToHScript(e.entindex)
  if X.valid(u) and u.GetUnitName and u:GetUnitName()=="npc_dota_juggernaut_healing_ward" then
   J.wards[u]=true
   local owner=(u.GetOwnerEntity and u:GetOwnerEntity()) or nil
   if not X.valid(owner) and u.GetPlayerOwnerID and PlayerResource and PlayerResource.GetSelectedHeroEntity then
    local pid=u:GetPlayerOwnerID()
    if pid and pid>=0 then owner=PlayerResource:GetSelectedHeroEntity(pid) end
   end
   local durBonus=sfStat(owner,"juggernaut_6")
   if durBonus~=0 and X.valid(owner) then
    -- UNVERIFIED_L3: verify npc_dota_juggernaut_healing_ward lifetime uses modifier_kill.
    X.timer(owner,0.03,function()
     if not X.live(u) or not u.FindModifierByName then return end
     local km=u:FindModifierByName("modifier_kill")
     if km and km.GetRemainingTime and km.SetDuration then
      local rem=km:GetRemainingTime() or 0
      if rem>0 then km:SetDuration(math.max(0.1,rem+durBonus),true) end
     end
    end)
   end
   X.log("WARD_SPAWN",u,nil,u:GetClassname(),u:GetPlayerOwnerID())
  end
 end,nil)
 mode:SetModifyGoldFilter(function(_,e)
  local m=mods[e.player_id_const]
  if m and m.kind=="bounty_hunter" and e.reason_const==DOTA_ModifyGold_AbilityGold and e.gold>0 and m.jinPending and m.jinPending.released and X.valid(m.jinPending.target) and m.jinPending.target.winterFoe then
   -- Creeps have no wallet. Settle this attack once from the original gold_steal value.
   X.log("JINADA_NATIVE",m.h,nil,e.gold)
   e.gold=0
  end
  return true
 end,Z)
end
local function copyCooldown(prev,curr)
 if not prev or not curr or not prev.GetCooldownTimeRemaining then return end
 local cd=prev:GetCooldownTimeRemaining() or 0
 if curr.EndCooldown then curr:EndCooldown() end
 if cd>0 and curr.StartCooldown then curr:StartCooldown(cd) end
end
function Z.swap(h,base,key,on)
 local o=h:FindAbilityByName(base)
 if not o then return end
 local a=h:FindAbilityByName(key)
 if on and not a then a=h:AddAbility(key) end
 if not a then return end
 if on and not o:IsHidden() then
  a:SetLevel(math.max(1,o:GetLevel()))
  if key~="wc_steps" then copyCooldown(o,a) end
  h:SwapAbilities(base,key,false,true)
  o:SetHidden(true) a:SetHidden(false)
 elseif not on and o:IsHidden() then
  if key~="wc_steps" then copyCooldown(a,o) end
  h:SwapAbilities(base,key,true,false)
  o:SetHidden(false) a:SetHidden(true)
 end
 return a
end
function Z.sync(m)
 if m.kind=="bounty_hunter" then B.sync(m,Z.swap)
 elseif m.kind=="juggernaut" then J.sync(m,Z.swap) end
end
function Z.status(m)
 if m.kind=="bounty_hunter" then return B.status(m) end
 if m.kind=="juggernaut" then return J.status(m) end
end
function Z.cleanup(m)
 if not m then return end
 if m.kind=="juggernaut" then J.cleanup(m)
 elseif m.kind=="bounty_hunter" then B.cleanup(m) end
end
return Z
