return function(R)
local BossImmunity=require("winter.boss_immunity")
local X,C=R.X,R.config.void
local M={} R.modules.faceless_void=M
local function sfStat(h,key)
 if IsServer and not IsServer() then return 0 end
 if not h or (h.IsNull and h:IsNull()) or not h.GetPlayerOwnerID then return 0 end
 local okP,pid=pcall(h.GetPlayerOwnerID,h)
 if not okP or pid==nil or pid<0 then return 0 end
 local ok,sf=pcall(require,"winter.snowflakes")
 if not ok or type(sf)~="table" or type(sf.getStat)~="function" then return 0 end
 local okV,val=pcall(sf.getStat,pid,key,h)
 if not okV or type(val)~="number" then return 0 end
 return val
end
local function sfCooldown(self,baseName,key,i)
 local h=self:GetCaster()
 local o=h and h:FindAbilityByName(baseName)
 local base=(o and o.GetCooldown and o:GetCooldown(i)) or (self.BaseClass and self.BaseClass.GetCooldown and self.BaseClass.GetCooldown(self,i)) or 0
 if base<=0 then return 0 end
 local delta=sfStat(h,key)
 return delta~=0 and math.max(0.1,base+delta) or base
end
local function adjustNativeCooldown(h,ab,key)
 local delta=sfStat(h,key)
 if delta==0 or not X.valid(ab) or not ab.GetCooldownTimeRemaining then return end
 X.timer(h,0.01,function()
  if not X.valid(ab) or not ab.EndCooldown or not ab.StartCooldown then return end
  local rem=ab:GetCooldownTimeRemaining() or 0
  if rem>0 then
   ab:EndCooldown()
   ab:StartCooldown(math.max(0.1,rem+delta))
  end
 end)
end
function M.precache(ctx)
 PrecacheUnitByNameSync("npc_dota_hero_monkey_king",ctx)
end
local run=require("winter.run")
local back=R.mod("backtrack",{MODIFIER_PROPERTY_AVOID_DAMAGE})
function back:GetModifierAvoidDamage(e)
 if IsServer() and e.damage>0 and not self:GetParent():PassivesDisabled() and RollPercentage(C.chance+sfStat(self:GetParent(),"faceless_void_16")) then
  X.pop("walk7",nil,nil,self:GetParent()) return 1
 end
 return 0
end
local scar=R.mod("scar",{MODIFIER_PROPERTY_COOLDOWN_PERCENTAGE,MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE,MODIFIER_PROPERTY_ATTACKSPEED_BONUS_CONSTANT})
function scar:RemoveOnDeath() return false end
function scar:GetModifierPercentageCooldown() return 100*(1-1.25^self:GetStackCount()) end
function scar:GetModifierMoveSpeedBonus_Percentage() return 100*(.75^self:GetStackCount()-1) end
function scar:GetModifierAttackSpeedBonus_Constant() return -(self.penalty or 0) end
function scar:OnCreated() if IsServer() then self:StartIntervalThink(.3) end end
function scar:OnIntervalThink()
 self.penalty=(self:GetParent():GetAttackSpeed()*100+(self.penalty or 0))*(1-.75^self:GetStackCount())
end
local function account(id,s)
 s.credits=s.credits or {} s.credits[id]=s.credits[id] or {scars=0}
 return s.credits[id]
end
local function loanMaxAmount(s)
 local okE, Eco = pcall(require, "winter.economy")
 if okE and Eco and Eco.CFG and Eco.CFG.fightBudgets then
  local budgets = Eco.CFG.fightBudgets
  local idx = nil
  local okP, Prog = pcall(require, "winter.progression")
  if okP and Prog and Prog.state and Prog.state.active and Prog.currentStage then
   local cur = Prog.currentStage()
   if cur and cur.fightIndex then
    idx = cur.fightIndex
   elseif (Prog.state.fightIndex or 0) > 0 then
    idx = Prog.state.fightIndex + 1
   end
  end
  if not idx and s and s.campaign and s.round and s.round >= 1 then
   idx = math.min(s.round, #budgets)
  end
  if idx and budgets[idx] then
   return budgets[idx]
  end
 end
 return run.config.reward or 350
end
local function isTestMode()
 local okM, Mode = pcall(require, "winter.mode_cfg")
 return okM and Mode and Mode.isTest and Mode.isTest() == true
end
function M.loanState(m)
 if not m or not X.valid(m.h) then return nil end
 local s = R.game or { phase = "prepare", round = 1 }
 local id = m.h:GetPlayerOwnerID()
 local b = account(id, s)
 local scars = math.max(0, math.floor(tonumber(b.scars) or 0))
 local maxAmount = loanMaxAmount(s)
 local giftOn = (m.on and m.on[4] == 1)
 local phaseOk = (s.phase == "rest") or isTestMode()
 local canTakeNow = (giftOn and phaseOk and not b.debt and b.round ~= s.round) and 1 or 0
 return {
  eligibleHero = 1,
  giftEnabled = giftOn and 1 or 0,
  canTakeNow = canTakeNow,
  debt = tonumber(b.debt) or 0,
  maxAmount = maxAmount,
  roundTaken = tonumber(b.round) or 0,
  currentRound = tonumber(s.round) or 1,
  scars = scars,
  cdMultPct = math.floor(100 * (1.25 ^ scars) + 0.5),
  speedScalePct = math.floor(100 * (0.75 ^ scars) + 0.5),
 }
end
local LOAN_ERROR_MESSAGES = {
 no_hero = "Герой недоступен",
 gift_disabled = "Подарок «Кредит» не активен",
 wrong_phase = "Кредит доступен только в перерыве",
 active_debt = "У вас уже есть непогашенный долг",
 already_taken_round = "Кредит уже взят в этом раунде",
 invalid_amount = "Некорректная сумма кредита",
}
function R.takeLoan(m, amount)
 if not m or not X.valid(m.h) then return false, "no_hero" end
 local s = R.game local h = m.h local b = account(h:GetPlayerOwnerID(), s)
 if not m.on or m.on[4] ~= 1 then return false, "gift_disabled" end
 if s.phase ~= "rest" and not isTestMode() then return false, "wrong_phase" end
 if b.debt then return false, "active_debt" end
 if b.round == s.round then return false, "already_taken_round" end
 local maxAmount = loanMaxAmount(s)
 local chosen = maxAmount
 if amount ~= nil then
  local num = tonumber(amount)
  if not num or num ~= num then return false, "invalid_amount" end
  chosen = math.max(1, math.min(maxAmount, math.floor(num)))
 end
 b.debt = chosen b.round = s.round
 h:ModifyGold(b.debt, true, DOTA_ModifyGold_Unspecified)
 X.log("LOAN", h, nil, b.debt)
 return true, { debt = b.debt, maxAmount = maxAmount, message = "Получено " .. b.debt }
end
function R.loan(m, amount)
 local ok, res = R.takeLoan(m, amount)
 if ok then return res.message end
 return LOAN_ERROR_MESSAGES[res] or "Кредит доступен один раз в перерыве"
end
R.mod("echo7",nil,{[MODIFIER_STATE_NO_HEALTH_BAR]=true,[MODIFIER_STATE_NOT_ON_MINIMAP]=true,[MODIFIER_STATE_ATTACK_IMMUNE]=true,[MODIFIER_STATE_INVULNERABLE]=true,[MODIFIER_STATE_UNSELECTABLE]=true,[MODIFIER_STATE_COMMAND_RESTRICTED]=true,[MODIFIER_STATE_ROOTED]=true,[MODIFIER_STATE_NO_UNIT_COLLISION]=true})
local function image(h,p,life)
 local u=(CreateIllusions(h,h,{duration=life,outgoing_damage=0,incoming_damage=0},1,0,false,false) or {})[1]
 if u then
  -- R7 §17.3.10: Monkey King Soldier unselectable translucent temporal copy look
  u:SetRenderColor(120,175,255) u:SetAbsOrigin(p) u:SetIdleAcquire(false) u:SetAcquisitionRange(0)
  if u.AddNewModifier then u:AddNewModifier(h,nil,"modifier_monkey_king_fur_army_soldier_in_position",{duration=life}) end
  R.buff(h,u,"echo7",life)
  X.pop("walk7",nil,nil,u)
 end
 return u
end
function R.settle(h,id,s)
 local b=account(id,s)
 if not b.debt or s.round<=b.round then return end
 local n=math.min(b.debt,h:GetGold())
 if n>0 then h:SpendGold(n,DOTA_ModifyGold_Unspecified) end
 if n<b.debt then
  if run.hearts(s,id)>0 then
   if run.setHearts then run.setHearts(s,id,run.hearts(s,id)-1) else s.lives[id]=run.hearts(s,id)-1 end
  else
   b.scars=b.scars+1
   local sm=R.buff(h,h,"scar",-1)
   if sm then sm:SetStackCount(b.scars) end
  end
 end
 b.debt=nil X.log("REPAY",h,nil,n,b.scars)
 local u=image(h,h:GetAbsOrigin()+Vector(120,0,0),.8)
 if u then u:FaceTowards(h:GetAbsOrigin()) u:StartGesture(ACT_DOTA_ATTACK) end
 X.pop("cut",nil,nil,h)
end
local dilate=R.mod("dilate",{MODIFIER_PROPERTY_MOVESPEED_BONUS_PERCENTAGE})
function dilate:IsDebuff()
 local p,c=self:GetParent(),self:GetCaster()
 return X.valid(p) and X.valid(c) and p:GetTeamNumber()~=c:GetTeamNumber()
end
function dilate:GetModifierMoveSpeedBonus_Percentage()
 local p,c=self:GetParent(),self:GetCaster()
 if not X.valid(p) or not X.valid(c) then return 0 end
 return p:GetTeamNumber()==c:GetTeamNumber() and C.speed or -C.speed
end
R.skill("dilate","faceless_void_time_dilation",function(m,a,o,h)
 local p=h:GetAbsOrigin() local r=(o and R.val(o,"radius",775) or 775)+sfStat(h,"faceless_void_6")
 X.ring(h,p,r,.5)
 for _,v in ipairs(X.all(h,p,r,true)) do
  local bad=(v.winterFoe==true) and (v:GetTeamNumber()~=h:GetTeamNumber())
  if bad or v:GetTeamNumber()==h:GetTeamNumber() then
   local n=0
   for _,b in ipairs(v:FindAllModifiers()) do
    if b:IsDebuff()==bad and b:GetRemainingTime()>0 and not b:GetName():find("^modifier_wc_") then
     b:SetDuration(b:GetRemainingTime()+C.extend,true) n=n+1
    end
   end
   R.buff(h,v,"dilate",4,a)
   if bad and n>0 then X.hurt(h,a,v,n*(C.per+sfStat(h,"faceless_void_4"))) end
  end
 end
end)
local zones=R.mod("ledger",{MODIFIER_PROPERTY_INCOMING_DAMAGE_CONSTANT,MODIFIER_EVENT_ON_DEATH,MODIFIER_EVENT_ON_MODIFIER_ADDED})
local function pauseEffect(self,b,new)
 if self.settled or not X.valid(b) or b==self or not b:IsDebuff() or self.seen[b] then return end
 local src=b:GetCaster()
 if src and not X.live(src) then b:Destroy() return end
 local life=(new and b.GetDuration and b:GetDuration()) or b:GetRemainingTime()
 if life==0 then return end
 self.seen[b]=true
 table.insert(self.pending,{u=src,a=b:GetAbility(),name=b:GetName(),life=life,n=b:GetStackCount()})
 b:Destroy()
end
function zones:OnCreated()
 if not IsServer() then return end
 self.losses={} self.pending={} self.seen=setmetatable({},{__mode="k"}) self.records={}
 self.debt=0
 for _,b in ipairs(self:GetParent():FindAllModifiers()) do pauseEffect(self,b,false) end
end
function zones:OnModifierAdded(e)
 if not IsServer() or not self.seen or not e then return end
 local b=e.added_buff
 if X.valid(b) and b:GetParent()==self:GetParent() then pauseEffect(self,b,true) end
end
local function updateDebt(self)
 if self.SetStackCount then self:SetStackCount(math.ceil(self.debt)) end
end
function zones:GetModifierIncomingDamageConstant(e)
 if not IsServer() or not e or self.settled or not self.losses or not e.damage or e.damage<=0 then return 0 end
 if e.target and e.target~=self:GetParent() then return 0 end
 local src=e.attacker or self
 if e.record and e.record>0 then
  if self.records[e.record] then return -e.damage end
  self.records[e.record]=true
 end
 self.losses[src]=(self.losses[src] or 0)+e.damage
 self.debt=self.debt+e.damage
 updateDebt(self)
 return -e.damage
end
function zones:OnDeath(e)
 if not IsServer() or self.settled or not self.losses or not e or not e.unit then return end
 local u=e.unit
 self.debt=math.max(0,self.debt-(self.losses[u] or 0))
 self.losses[u]=nil
 for i=#self.pending,1,-1 do
  if self.pending[i].u==u then table.remove(self.pending,i) end
 end
 updateDebt(self)
end
function zones:OnDestroy()
 if not IsServer() or self.settled or not self.losses then return end
 self.settled=true
 local h=self:GetParent()
 if not X.live(h) then return end
 -- Incoming constant absorbs post-mitigation damage. Do not send it through armor twice.
 local total,killer=0,nil
 for src,n in pairs(self.losses) do
  if src==self or X.live(src) then
   total=total+n
   if src~=self then killer=src end
  end
 end
 local hp=h:GetHealth()-total
 X.log("ZONE_RESOLVE",h,nil,hp)
 if hp<=0 then h:Kill(self:GetAbility(),killer) return end
 if total>0 then h:SetHealth(math.ceil(hp)) end
 for _,b in ipairs(self.pending) do
  if not b.u or X.live(b.u) then
   local ok,mod=pcall(h.AddNewModifier,h,b.u or h,X.valid(b.a) and b.a or nil,b.name,{duration=b.life})
   if ok and X.valid(mod) then
    if mod.SetDuration and b.life>0 then mod:SetDuration(b.life,true) end
    mod:SetStackCount(b.n)
   else
    print("[WC] Time Zone could not restore",b.name)
   end
  end
 end
end
-- All overlapping zones share one stay. Only the last exit settles it.
local function leave(z,v,b)
 z.inside[v]=nil
 if not X.valid(b) then return end
 if b.members then
  b.members[z]=nil
  if next(b.members) then return end
 end
 b:Destroy()
end
local function closeZone(m,z)
 if not z or z.closed then return end
 z.closed=true z.active=false
 if z.fx then local fx=z.fx z.fx=nil X.cut(fx) end
 for v,b in pairs(z.inside or {}) do
  leave(z,v,b)
 end
 if m and m.zones then m.zones[z]=nil end
end
local zoneAb=R.skill("zone","faceless_void_chronosphere",function(m,a,o,h,u,p)
 -- R7 §17.3.10: Lengthened Time Zone duration so the gift feels impactful [П]
 local zoneRad=C.zone+sfStat(h,"faceless_void_11")
 local endAt=X.now()+math.max(8.0,(C.duration or 5)*1.5)+sfStat(h,"faceless_void_12")
 local fx=X.particle("zone7",p,zoneRad)
 local inside={}
 local z={fx=fx,inside=inside,active=true}
 m.zones=m.zones or {}
 m.zones[z]=true
 X.timer(h,0,function()
  if not z.active or X.now()>=endAt then return end
  R.allies(h,p,zoneRad,function(v)
   if not X.valid(inside[v]) then
    local b=v:FindModifierByName("modifier_wc_ledger")
    if not X.valid(b) then b=R.buff(h,v,"ledger",endAt-X.now()+.1,a) end
    if X.valid(b) then
     b.members=b.members or {}
     b.members[z]=true
     inside[v]=b
     if b.SetDuration and b:GetRemainingTime()<endAt-X.now()+.1 then
      b:SetDuration(endAt-X.now()+.1,true)
     end
    end
   end
  end)
  for v,b in pairs(inside) do
   if not X.live(v) or not X.valid(b) or (v:GetAbsOrigin()-p):Length2D()>zoneRad then
    leave(z,v,b)
   else
    -- Fallback for engine debuffs without an OnModifierAdded notification.
    for _,mod in ipairs(v:FindAllModifiers()) do pauseEffect(b,mod,true) end
   end
  end
  return .03
 end,function() closeZone(m,z) end)
end)
if zoneAb then
 function zoneAb:GetCooldown(i) return sfCooldown(self,"faceless_void_chronosphere","faceless_void_13",i) end
end
function R.timeRate()
 return 1
end
function M.cast(m,e,h,on)
 if not m or not e or e.unit~=h or not e.ability then return end
 -- R7 §17.3.10: Gift 2 Pulse is CANCELLED (removed cleanly; do not invent unapproved replacement!).
 local abName=e.ability:GetAbilityName()
 if abName=="wc_pulse" then return end
 if abName=="faceless_void_time_walk" then
  adjustNativeCooldown(h,e.ability,"faceless_void_3")
  local okA,ArenaCfg=pcall(require,"winter.arena_cfg")
  local center=(m.arena and m.arena.center) or nil
  local rawQ=e.ability:GetCursorPosition()
  local q=(okA and ArenaCfg and ArenaCfg.clampPointToCourt) and ArenaCfg.clampPointToCourt(center,rawQ) or rawQ
  m.walkFx=m.walkFx or {}
  local walkGen=m.walkGen or 0
  for _,u in ipairs(m.past or {}) do
   if X.live(u) then
    local p=u:GetAbsOrigin()
    local dest=GetGroundPosition and GetGroundPosition(q,u) or q
    if okA and ArenaCfg and ArenaCfg.clampPointToCourt then
     dest=ArenaCfg.clampPointToCourt(center,dest)
    end
    u.wcPreWalkPos=Vector(p.x,p.y,p.z) -- saved for Reverse Time Walk (R7 §17.3.10)
    u.wcWalkToken=(u.wcWalkToken or 0)+1
    local myToken=u.wcWalkToken
    local t=X.now() local fx=X.particle("walk7",nil,nil,u)
    if fx then m.walkFx[fx]=true end
    X.timer(h,0,function()
     if (m.walkGen or 0)~=walkGen or u.wcWalkToken~=myToken or not X.live(u) then return end
     local f=math.min(1,(X.now()-t)/.38)
     u:SetAbsOrigin(p+(dest-p)*f+Vector(0,0,360*f*(1-f)))
     if f<1 then return .02 end
     FindClearSpaceForUnit(u,dest,true)
     if X.live(h) and h:HasScepter() and not (h.PassivesDisabled and h:PassivesDisabled()) then
      local a=h:FindAbilityByName("faceless_void_time_lock")
      if a and (not a.IsNull or not a:IsNull()) and (not a.GetLevel or a:GetLevel()>0) then
       local dmg=(h:GetAverageTrueAttackDamage(nil)+a:GetSpecialValueFor("bonus_damage")+sfStat(h,"faceless_void_9"))*C.landing
       local stunDur=a:GetSpecialValueFor("duration")
       if not stunDur or stunDur<=0 then stunDur=0.5 end
       local rad=(e.ability and (not e.ability.IsNull or not e.ability:IsNull())) and R.val(e.ability,"radius",325) or 325
       if rad<=0 then rad=325 end
       for _,v in ipairs(X.all(h,dest,rad)) do
        if v.winterFoe and X.live(v) and not (v.IsInvulnerable and v:IsInvulnerable()) and not (v.IsOutOfGame and v:IsOutOfGame()) then
         if not BossImmunity.isBoss(v) then
          v:AddNewModifier(h,a,"modifier_stunned",{duration=stunDur})
         end
         h._wcTimeLockLandingActive=true
         local okTL,errTL=pcall(X.hurt,h,a,v,dmg)
         h._wcTimeLockLandingActive=false
         if not okTL then error(errTL,0) end
        end
       end
      end
     end
    end,function()
     if fx and m.walkFx and m.walkFx[fx] then m.walkFx[fx]=nil X.cut(fx) end
    end)
   end
  end
 elseif abName=="faceless_void_time_walk_reverse" then
  -- R7 §17.3.10: Reverse Time Walk returns EXISTING copies to their pre-walk positions without spawning new ones or resetting lifetime!
  for _,u in ipairs(m.past or {}) do
   if X.live(u) and u.wcPreWalkPos then
    u.wcWalkToken=(u.wcWalkToken or 0)+1
    FindClearSpaceForUnit(u,u.wcPreWalkPos,true)
    X.pop("walk7",u.wcPreWalkPos,120)
    u.wcPreWalkPos=nil
   end
  end
 end
end
local function clearPast(m)
 if not m then return end
 m.walkGen=(m.walkGen or 0)+1
 if m.walkFx then
  local ids={}
  for id in pairs(m.walkFx) do ids[#ids+1]=id end
  m.walkFx={}
  for _,id in ipairs(ids) do X.cut(id) end
 end
 for _,u in ipairs(m.past or {}) do X.remove(u) end
 m.past={}
 m.nextPast=nil
end
function M.cleanup(m)
 if not m then return end
 clearPast(m)
 local activeZones={}
 for z in pairs(m.zones or {}) do activeZones[#activeZones+1]=z end
 for _,z in ipairs(activeZones) do closeZone(m,z) end
 m.zones={}
 m.nextPast=nil
 if X.valid(m.h) and m.h.RemoveModifierByName then m.h:RemoveModifierByName("modifier_wc_backtrack") end
end
function M.tick(m,e,h,on)
 if not X.live(h) or not on or on[1]==0 then clearPast(m) return end
 local t=X.now() m.past=m.past or {} m.nextPast=m.nextPast or t+C.interval
 if t>=m.nextPast then
  m.nextPast=t+C.interval
  if #m.past>=C.copies then X.remove(table.remove(m.past,1)) end
  local copy=image(h,h:GetAbsOrigin(),C.life)
  if copy then table.insert(m.past,copy) end
 end
 for _,u in ipairs(m.past) do
  if X.live(u) and t>=(u.nextHit or -1) then
   for _,v in ipairs(X.all(h,u:GetAbsOrigin(),u:Script_GetAttackRange())) do
    if v.winterFoe then
     u.nextHit=t+u:GetSecondsPerAttack(false)
     u:FaceTowards(v:GetAbsOrigin()) u:StartGesture(ACT_DOTA_ATTACK) u:PerformAttack(v,true,true,true,false,false,false,false) break
    end
   end
  end
 end
end
function M.sync(m,e,h,on)
 if not m then return end
 on=on or m.on or {}
 -- R7 §17.3.10: Legacy G2 Pulse (slot 2) is cancelled; toggling on[2]==1 in test mode must be a safe no-op.
 if on[2]==1 and R.spells and R.spells.pulse then R.swap(m,"pulse",false) end
 R.swap(m,"dilate",true) R.swap(m,"zone",on[3]==1)
 if X.live(h) and not h:HasModifier("modifier_wc_backtrack") then R.buff(h,h,"backtrack",-1) end
end
function M.status(m)
 local b=account(m.h:GetPlayerOwnerID(),R.game)
 return b.debt and "Долг "..b.debt or (R.game.phase=="rest" and m.on[4]==1 and "Кредит • -wc loan" or "")
end
end
