-- Pudge Junior (Пудж Младший) Autonomous Ally Utility AI (KB §3.3 & §3.3.1).
-- Built on top of reusable winter/ai/utility_ai.lua.
-- Features:
--  * Situational Meat Hook evaluation (clear lane check, father/ally blocking penalty + lateral reposition,
--    parallel offset when assisting father's Hook — NO crude global ban on father Pudge!).
--  * Threat & telegraph dodging with human-like reaction delay (300-650ms).
--  * Low-HP retreat, Rot safety toggle, Dismember, Flesh Heap, normal Dota 2 melee attack cycle.
--  * Anti-clumping flanking follow position (never hugs father's heels or blocks corridors).
--  * Out-of-combat peaceful exploration/curiosity around preparation zone (yields immediately to combat/father).
local ArenaCfg=require("winter.arena_cfg")
local UtilityAI=require("winter.ai.utility_ai")

local PJ={}

PJ.cfg={
 evalInterval=0.22,
 hysteresisBonus=0.12,
 respawnTime=70,

 -- Hook geometry & situational scoring (provisional / tunable)
 hookMinRange=260,
 hookMaxRange=1220,
 hookWidth=100,
 hookLinePad=68,
 hookParallelOffset=145,
 repositionSideDist=220,
 fatherAssistWindow=1.6,
 fatherImitateWindow=2.5,

 -- Combat ranges & thresholds
 rotEngageRange=240,
 dismemberRange=235,
 meleeChaseRange=1150,
 retreatHpPct=28,
 safeHpPct=50,
 threatReactionDelay=0.38,
 hazardDodgeStep=275,
 moveOrderThrottle=0.38,
 attackOrderThrottle=0.45,

 -- Follow & peaceful boredom utility AI
 followMinDist=220,
 followIdealDist=310,
 followMaxDist=660,
 leashMaxDist=1080,
 peacefulRadius=480,
 peacefulCommitMin=2.5,
 peacefulCommitMax=4.8,
 boredInterruptThreshold=0.08,
 boredomRate=10,
 boredomMax=100,
 boredomTriggerMin=30,
 boredomDecayOnFinish=55,
 boredLapFatherRadius=240,
 boredLapAllyRadius=190,
 boredAllyRange=900,
 boredLapWaypoints=8,
 boredMoveInterval=0.35,
 boredStallTimeout=2.2,
 boredWaypointTimeout=1.6,
 boredActionMaxTime=14.0,
}

local function isFiniteNum(v)
 return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge
end

local function finiteOr(v,fallback)
 if isFiniteNum(v) then return v end
 return fallback
end

local function isValidPos(p)
 return p~=nil and isFiniteNum(p.x) and isFiniteNum(p.y)
end

local function vec(x,y,z)
 local sx,sy,sz=finiteOr(x,0),finiteOr(y,0),finiteOr(z,0)
 if Vector then return Vector(sx,sy,sz) end
 return {x=sx,y=sy,z=sz}
end

local function isValid(u)
 if u==nil then return false end
 if (type(u)=="userdata" or type(u)=="table") and u.IsNull then
  local ok,isNull=pcall(u.IsNull,u)
  return ok and not isNull
 end
 return true
end

local function posOf(u)
 if not isValid(u) then return nil end
 if u.GetAbsOrigin then
  local ok,p=pcall(u.GetAbsOrigin,u)
  if ok and isValidPos(p) then return p end
  return nil
 end
 return isValidPos(u.pos) and u.pos or nil
end

local function dist2D(a,b)
 if not isValidPos(a) or not isValidPos(b) then return math.huge end
 local dx=a.x-b.x
 local dy=a.y-b.y
 local d=math.sqrt(dx*dx+dy*dy)
 return isFiniteNum(d) and d or math.huge
end

local function norm2D(dx,dy)
 if not isFiniteNum(dx) or not isFiniteNum(dy) then return 1,0,0 end
 local l=math.sqrt(dx*dx+dy*dy)
 if not isFiniteNum(l) or l<0.001 then return 1,0,0 end
 return dx/l,dy/l,l
end

local function isAlive(u)
 if not isValid(u) then return false end
 if u.IsAlive then
  local ok,alive=pcall(u.IsAlive,u)
  return ok and alive==true
 end
 return u.alive~=false
end

local function resolveArenaCenter()
 local em=GameRules and GameRules.WinterEncounters
 local c=em and em.arena and em.arena.center
 if isValidPos(c) then return c end
 return {x=0,y=0,z=0}
end

-- Clamp points strictly inside playable court when refPos is on-court (or omitted)
-- so patrol/orbit/dodge/reposition never enter inner_5280 curb/outer-ring stone arcs.
-- If father/refPos is legitimately in an outer safe room/corridor, clamp to worldBoundsHalf - margin.
local function clampToArena(p,refPos)
 if not isValidPos(p) then return nil end
 local c=resolveArenaCenter()
 local prof=ArenaCfg and ArenaCfg.active and ArenaCfg.active() or nil
 local courtLim=(ArenaCfg and ArenaCfg.courtLimit and ArenaCfg.courtLimit()) or 2440
 local z=finiteOr(p.z,0)
 if refPos==nil or (isValidPos(refPos) and math.abs(refPos.x-c.x)<=courtLim and math.abs(refPos.y-c.y)<=courtLim) then
  local clamped=ArenaCfg.clampPointToCourt(c,vec(p.x,p.y,z))
  return isValidPos(clamped) and clamped or nil
 end
 local margin=(prof and prof.combat and prof.combat.courtPlayableMargin) or 200
 local worldHalf=(prof and prof.map and prof.map.worldBoundsHalf) or 6144
 local lim=math.max(400,worldHalf-margin)
 local dx=math.max(-lim,math.min(lim,p.x-c.x))
 local dy=math.max(-lim,math.min(lim,p.y-c.y))
 return vec(c.x+dx,c.y+dy,z)
end

-- Fail-closed on GridNav errors and non-finite coordinates.
local function isNavFree(p)
 if not isValidPos(p) then return false end
 if not GridNav then return true end
 if GridNav.IsTraversable then
  local ok,trav=pcall(GridNav.IsTraversable,GridNav,p)
  if not ok or not trav then return false end
 end
 if GridNav.IsBlocked then
  local ok,blk=pcall(GridNav.IsBlocked,GridNav,p)
  if not ok or blk then return false end
 end
 return true
end

local function clampGround(p,u)
 if not isValidPos(p) then return nil end
 if GetGroundPosition then
  local ok,gp=pcall(GetGroundPosition,p,u)
  if ok and isValidPos(gp) then return gp end
 end
 return p
end

-- =========================================================================
-- Pure Geometric Hook Evaluation (Unit-Testable!)
-- Evaluates whether a Hook from sonPos -> targetPos has a clear lane,
-- or whether father Pudge / another ally / another enemy blocks the trajectory.
-- NEVER globally bans father Pudge; instead computes a situational penalty
-- and an intelligent lateral reposition coordinate to clear the line of fire.
-- =========================================================================
function PJ.evaluateHookShot(sonPos,targetPos,blockers,fatherEntity,cfg,allySet)
 cfg=cfg or PJ.cfg
 if not isValidPos(sonPos) or not isValidPos(targetPos) then
  return {clear=false,reason="invalid_pos",dist=math.huge,score=0}
 end
 local dx=targetPos.x-sonPos.x
 local dy=targetPos.y-sonPos.y
 local ux,uy,dist=norm2D(dx,dy)
 if dist<(cfg.hookMinRange or 260) then
  return {clear=false,reason="too_close",dist=dist,score=0}
 end
 if dist>(cfg.hookMaxRange or 1220) then
  return {clear=false,reason="too_far",dist=dist,score=0}
 end

 local halfWidth=(cfg.hookWidth or 100)+(cfg.hookLinePad or 68)
 local blockedByFather=false
 local blockedByAlly=false
 local blockedByEnemy=false
 local blockerSide=1
 local allyTeam=nil
 if fatherEntity~=nil and fatherEntity.GetTeamNumber then
  local okFT,ft=pcall(fatherEntity.GetTeamNumber,fatherEntity)
  if okFT then allyTeam=ft end
 end

 for _,b in ipairs(blockers or {}) do
  local bp=posOf(b)
  if bp then
   local bx=(bp.x or 0)-(sonPos.x or 0)
   local by=(bp.y or 0)-(sonPos.y or 0)
   local along=bx*ux+by*uy
   if along>35 and along<dist-35 then
    local perp=bx*(-uy)+by*ux -- signed lateral offset
    if math.abs(perp)<=halfWidth then
     local isFather=(fatherEntity~=nil and b==fatherEntity)
     local bTeam=nil
     if (type(b)=="table" or type(b)=="userdata") and b.GetTeamNumber then
      local okBT,bt=pcall(b.GetTeamNumber,b)
      if okBT then bTeam=bt end
     end
     local sameTeam=isFather
      or (allySet~=nil and allySet[b]==true)
      or (b.team~=nil and b.team=="ally")
      or (b.isAlly==true)
      or (b.wcSon==true)
      or (allyTeam~=nil and bTeam~=nil and bTeam==allyTeam)
     if isFather then
      blockedByFather=true
      blockerSide=(perp>=0) and -1 or 1 -- step opposite to father's side
     elseif sameTeam then
      blockedByAlly=true
      blockerSide=(perp>=0) and -1 or 1
     else
      blockedByEnemy=true
     end
    end
   end
  end
 end

 local sideDist=cfg.repositionSideDist or 220
 local repoX=(sonPos.x or 0)+(-uy)*blockerSide*sideDist
 local repoY=(sonPos.y or 0)+(ux)*blockerSide*sideDist
 local repoPos=vec(repoX,repoY,sonPos.z or 0)

 if blockedByFather then
  return {
   clear=false,
   blockedByFather=true,
   blockedByAlly=true,
   dist=dist,
   score=0.04,
   reason="father_in_hook_lane",
   repositionPos=repoPos,
  }
 end
 if blockedByAlly then
  return {
   clear=false,
   blockedByAlly=true,
   dist=dist,
   score=0.06,
   reason="ally_in_hook_lane",
   repositionPos=repoPos,
  }
 end
 if blockedByEnemy then
  return {
   clear=false,
   blockedByEnemy=true,
   dist=dist,
   score=0.22,
   reason="other_enemy_in_hook_lane",
   repositionPos=repoPos,
  }
 end

 -- Clear shot: ideal mid-range 450..950 scores highest
 local rangeFit=1.0-math.min(0.45,math.abs(dist-680)/900)
 return {
  clear=true,
  dist=dist,
  score=0.72+0.25*rangeFit,
  reason="clear_hook_lane",
  aimPos=targetPos,
  repositionPos=nil,
 }
end

-- Compute a clean flanking follow position relative to father so Junior never clumps at 0 units
-- or lines up directly behind father's hook path.
function PJ.computeFlankFollowPos(fatherPos,fatherFwd,sonPos,cfg)
 cfg=cfg or PJ.cfg
 if not isValidPos(fatherPos) or not isValidPos(sonPos) then return nil end
 local fx,fy=norm2D(finiteOr(fatherFwd and fatherFwd.x,1),finiteOr(fatherFwd and fatherFwd.y,0))
 local rx,ry=-fy,fx
 -- Keep Junior on whichever lateral side he is already closer to (prevents crossing back and forth!)
 local relX=sonPos.x-fatherPos.x
 local relY=sonPos.y-fatherPos.y
 local side=(relX*rx+relY*ry)>=0 and 1 or -1
 local ideal=finiteOr(cfg.followIdealDist,310)
 local gx=fatherPos.x+rx*side*(ideal*0.78)-fx*(ideal*0.42)
 local gy=fatherPos.y+ry*side*(ideal*0.78)-fy*(ideal*0.42)
 return clampToArena(vec(gx,gy,finiteOr(fatherPos.z,0)),fatherPos)
end

-- Compute a parallel-offset Hook aim point when assisting father's recent Hook throw,
-- shifting laterally by cfg.hookParallelOffset perpendicular to father's hook direction
-- and checking the shifted lane for obstacles via PJ.evaluateHookShot.
function PJ.computeParallelHookAim(sonPos,fatherPos,fatherFwd,targetPos,blockers,fatherEntity,cfg,allySet)
 cfg=cfg or PJ.cfg
 local offset=finiteOr(cfg.hookParallelOffset,145)
 if offset<=0 or not isValidPos(sonPos) or not isValidPos(targetPos) then return nil end
 local fpx=isValidPos(fatherPos) and fatherPos.x or sonPos.x
 local fpy=isValidPos(fatherPos) and fatherPos.y or sonPos.y
 local fx,fy=norm2D(
  fatherFwd and isFiniteNum(fatherFwd.x) and fatherFwd.x or (targetPos.x-fpx),
  fatherFwd and isFiniteNum(fatherFwd.y) and fatherFwd.y or (targetPos.y-fpy)
 )
 local rx,ry=-fy,fx
 local refX=sonPos.x-fpx
 local refY=sonPos.y-fpy
 local primarySide=(refX*rx+refY*ry)>=0 and 1 or -1
 for _,side in ipairs({primarySide,-primarySide}) do
  local aim=vec(targetPos.x+rx*side*offset,targetPos.y+ry*side*offset,finiteOr(targetPos.z,0))
  local eval=PJ.evaluateHookShot(sonPos,aim,blockers,fatherEntity,cfg,allySet)
  if eval.clear then
   eval.parallelOffset=offset*side
   eval.directAimPos=targetPos
   eval.flankPos=vec((sonPos.x or 0)+rx*side*offset,(sonPos.y or 0)+ry*side*offset,sonPos.z or 0)
   eval.parallelSide=side
   eval.reason="parallel_assist_hook"
   return eval
  end
 end
 return nil
end

-- Pick best hook target & shot evaluation across candidate enemies
function PJ.selectBestHook(ctx,cfg)
 cfg=cfg or PJ.cfg
 local son=ctx.son
 local sonPos=posOf(son)
 if not sonPos then return nil end
 local enemies=ctx.enemies or {}
 local father=ctx.father
 local fatherPos=posOf(father)
 local fatherAssist=ctx.fatherHookAt and ctx.now and (ctx.now-ctx.fatherHookAt)<=(cfg.fatherAssistWindow or 1.6)
 local forced=ctx.forcedTarget
 local bestClear,bestBlocked=nil,nil

 for _,enemy in ipairs(enemies) do
  if isAlive(enemy) and (not forced or enemy==forced) then
   local ep=posOf(enemy)
   if ep then
    local blockers={}
    local allySet={}
    if isAlive(father) then blockers[#blockers+1]=father allySet[father]=true end
    for _,ally in ipairs(ctx.allies or {}) do
     if ally~=son and ally~=father and isAlive(ally) then blockers[#blockers+1]=ally allySet[ally]=true end
    end
    for _,other in ipairs(enemies) do
     if other~=enemy and isAlive(other) then blockers[#blockers+1]=other end
    end
    local directEval=PJ.evaluateHookShot(sonPos,ep,blockers,father,cfg,allySet)
    local eval=directEval
    local priorityBonus=0
    if forced and enemy==forced then priorityBonus=priorityBonus+0.30 end
    if ctx.fatherTarget and enemy==ctx.fatherTarget then priorityBonus=priorityBonus+0.12 end
    if enemy.captain or enemy.boss then priorityBonus=priorityBonus+0.08 end
    if fatherAssist then
     local parallelEval=PJ.computeParallelHookAim(sonPos,fatherPos,ctx.fatherFwd,ep,blockers,father,cfg,allySet)
     if parallelEval and (not eval.clear or enemy==ctx.fatherHookTarget) then
      parallelEval.directClear=directEval.clear
      parallelEval.directEval=directEval
      if parallelEval.flankPos then
       parallelEval.flankClear=PJ.evaluateHookShot(parallelEval.flankPos,ep,blockers,father,cfg,allySet).clear
      end
      eval=parallelEval
      priorityBonus=priorityBonus+0.12
     elseif enemy~=ctx.fatherHookTarget then
      priorityBonus=priorityBonus+0.10
     end
    end
    local total=eval.score+priorityBonus
    if eval.clear then
     if not bestClear or total>bestClear.total then
      bestClear={target=enemy,eval=eval,total=total}
     end
    elseif (eval.blockedByFather or eval.blockedByAlly) and eval.repositionPos then
     if not bestBlocked or (0.72+priorityBonus)>bestBlocked.total then
      bestBlocked={target=enemy,eval=eval,total=0.72+priorityBonus}
     end
    end
   end
  end
 end
 return bestClear,bestBlocked
end

-- Check active hazards & enemy cast telegraphs threatening Junior
function PJ.findActiveThreat(ctx,cfg)
 cfg=cfg or PJ.cfg
 local sonPos=posOf(ctx.son)
 if not sonPos then return nil end
 local bestThreat=nil
 for _,hz in ipairs(ctx.hazards or {}) do
  if type(hz)=="table" then
   local hp=hz.pos
   local rad=math.max(0,finiteOr(hz.radius,220))+75
   if isValidPos(hp) then
    local d=dist2D(sonPos,hp)
    if d<=rad then
     local sev=finiteOr(hz.severity,3)
     if not bestThreat or sev>bestThreat.severity then
      bestThreat={pos=hp,radius=rad,severity=sev,kind=hz.kind or (hz.telegraph and "telegraph" or "hazard"),id=hz.id or "hz"}
     end
    end
   end
  end
 end
 for _,e in ipairs(ctx.enemies or {}) do
  if isAlive(e) then
   local ep=posOf(e)
   local atk=e.activeAttack or (ctx.bossAttacks and ctx.bossAttacks[e]) or nil
   if atk or e.wcBusy==true then
    local atkPos=(type(atk)=="table" and (atk.pos or atk.targetPos or atk.origin or (atk.hint and atk.hint.pos))) or ep
    local atkRad=math.max(0,finiteOr(type(atk)=="table" and tonumber(atk.radius),420))
    if isValidPos(atkPos) and dist2D(sonPos,atkPos)<=atkRad+75 then
     local sev=finiteOr(type(atk)=="table" and tonumber(atk.severity),3.0)
     if not bestThreat or sev>bestThreat.severity then
      local eid=0
      if e.entindex then local okId,vId=pcall(e.entindex,e); if okId and vId~=nil then eid=vId end end
      local atkId=(type(atk)=="table" and atk.id) or eid
      bestThreat={pos=atkPos,radius=atkRad+75,severity=sev,kind=atk and "boss_lua_attack" or "boss_busy_windup",id="lua_atk_"..tostring(atkId)}
     end
    end
   end
   if e.IsCastingAbility then
    local okCast,casting=pcall(e.IsCastingAbility,e)
    if okCast and casting and isValidPos(ep) then
     local d=dist2D(sonPos,ep)
     if d<=420 then
      if not bestThreat or 2.5>bestThreat.severity then
       local eid=0
       if e.entindex then local okId,vId=pcall(e.entindex,e); if okId and vId~=nil then eid=vId end end
       bestThreat={pos=ep,radius=420,severity=2.5,kind="enemy_cast",id="cast_"..tostring(eid)}
      end
     end
    end
   end
  end
 end
 return bestThreat
end

local function isAbilityObjReady(a)
 if not isValid(a) or not a.GetLevel then return false end
 if (a:GetLevel() or 0)<1 then return false end
 if a.IsActivated and not a:IsActivated() then return false end
 if a.IsFullyCastable and not a:IsFullyCastable() then return false end
 if a.GetCooldownTimeRemaining and finiteOr(a:GetCooldownTimeRemaining(),0)>0.05 then return false end
 return true
end

local function isAbilityReady(u,name)
 if not isAlive(u) or not u.FindAbilityByName then return false,nil end
 local a=u:FindAbilityByName(name)
 if not isAbilityObjReady(a) then return false,a end
 return true,a
end

-- Resolve whichever Hook ability Junior currently has active (swapped wc_reverse_hook vs pudge_meat_hook)
-- so readiness/cooldown checks ALWAYS target the exact ability being cast.
function PJ.getActiveHookAbility(son,preferReverse)
 if not isAlive(son) or not son.FindAbilityByName then return nil,nil end
 local alt=son:FindAbilityByName("wc_reverse_hook")
 local base=son:FindAbilityByName("pudge_meat_hook")
 local altLvl=alt and (alt:GetLevel() or 0) or 0
 local baseLvl=base and (base:GetLevel() or 0) or 0
 local altSwapped=alt and altLvl>=1 and alt.IsHidden~=nil and not alt:IsHidden() and (not alt.IsActivated or alt:IsActivated())
 local baseHidden=base and base.IsHidden~=nil and base:IsHidden()
 if altSwapped and (baseHidden or preferReverse) then return alt,"wc_reverse_hook" end
 if altSwapped and baseLvl<1 then return alt,"wc_reverse_hook" end
 if base and baseLvl>=1 and not baseHidden then return base,"pudge_meat_hook" end
 if alt and altLvl>=1 and (not alt.IsHidden or not alt:IsHidden()) and (not alt.IsActivated or alt:IsActivated()) then return alt,"wc_reverse_hook" end
 if base and baseLvl>=1 then return base,"pudge_meat_hook" end
 return nil,nil
end

local function isActiveHookReady(son,preferReverse)
 local ab,name=PJ.getActiveHookAbility(son,preferReverse)
 if not ab then return false,nil,nil end
 return isAbilityObjReady(ab),ab,name
end

local function issueMove(son,pos,ai,throttle)
 if not isAlive(son) or not isValidPos(pos) or not son.MoveToPosition then return end
 local t=finiteOr(ai:now(),0)
 local gap=finiteOr(throttle,PJ.cfg.moveOrderThrottle)
 local lastPos=ai.memory.lastMovePos
 local lastAt=finiteOr(ai.memory.lastMoveAt,-100)
 if lastPos and dist2D(lastPos,pos)<32 and t>=lastAt and (t-lastAt)<gap then return end
 if t>=lastAt and (t-lastAt)<gap*0.6 then return end
 local goal=clampGround(pos,son)
 if goal and isNavFree(goal) then
  son:MoveToPosition(goal)
  ai.memory.lastMovePos=goal
  ai.memory.lastMoveAt=t
 end
end

local function issueAttack(son,target,ai)
 if not isAlive(son) or not isAlive(target) or not son.MoveToTargetToAttack then return end
 local t=finiteOr(ai:now(),0)
 local lastAt=finiteOr(ai.memory.lastAtkAt,-100)
 if ai.memory.lastAtkTarget and not isAlive(ai.memory.lastAtkTarget) then
  ai.memory.lastAtkTarget=nil
 end
 if ai.memory.lastAtkTarget==target and t>=lastAt and (t-lastAt)<PJ.cfg.attackOrderThrottle then
  if son.GetAttackTarget and son:GetAttackTarget()==target then return end
 end
 son:MoveToTargetToAttack(target)
 ai.memory.lastAtkTarget=target
 ai.memory.lastAtkAt=t
end

-- Execute Hook (checks cooldown & casts the SAME active hook ability: swapped wc_reverse_hook or pudge_meat_hook)
function PJ.castHookOn(ctx,targetPos,useReverse)
 local son,father=ctx.son,ctx.father
 if not isAlive(son) then return false,"dead" end
 if not isValidPos(targetPos) then return false,"invalid_pos" end
 local ready,castAb,castName=isActiveHookReady(son,useReverse==true)
 if not ready or not castAb then return false,"cooldown" end
 if useReverse and castName=="pudge_meat_hook" and son.FindAbilityByName then
  local alt=son:FindAbilityByName("wc_reverse_hook")
  if alt and (alt:GetLevel() or 0)>=1 then
   if not isAbilityObjReady(alt) then return false,"cooldown" end
   castAb=alt
   castName="wc_reverse_hook"
  elseif son.AddAbility then
   local added=son:AddAbility("wc_reverse_hook")
   if added then
    local cd=(castAb.GetCooldownTimeRemaining and castAb:GetCooldownTimeRemaining()) or 0
    added:SetLevel(castAb:GetLevel())
    if added.SetHidden then added:SetHidden(false) end
    if added.SetActivated then added:SetActivated(true) end
    if cd>0 and added.StartCooldown then added:StartCooldown(cd) end
    if not isAbilityObjReady(added) then return false,"cooldown" end
    castAb=added
    castName="wc_reverse_hook"
   end
  end
 end
 local okPack, packX = pcall(require, "winter.pack_common")
 if useReverse and castName=="wc_reverse_hook" then
  son.wcForceHook=true
  local nowT=(okPack and packX and packX.now and packX.now()) or (GameRules and GameRules.GetGameTime and GameRules:GetGameTime()) or 0
  son.wcForceHookUntil=finiteOr(nowT,0)+0.8
 else
  son.wcForceHook=nil
  son.wcForceHookUntil=nil
 end
 local pid=(isValid(father) and father.GetPlayerOwnerID) and father:GetPlayerOwnerID() or -1
 local aim=clampGround(targetPos,son)
 if not aim then return false,"invalid_pos" end
 if son.CastAbilityOnPosition then
  son:CastAbilityOnPosition(aim,castAb,pid)
 end
 -- Opus Slice 3 M1: mirror cooldown onto sibling hook so fatherAltHook switches cannot double-cast hooks
 if son.FindAbilityByName then
  local siblingName=(castName=="wc_reverse_hook") and "pudge_meat_hook" or "wc_reverse_hook"
  local sibling=son:FindAbilityByName(siblingName)
  if sibling and sibling~=castAb and sibling.StartCooldown then
   local lvl=(castAb.GetLevel and castAb:GetLevel()) or 1
   local cd=(castAb.GetCooldownTimeRemaining and castAb:GetCooldownTimeRemaining()) or 0
   if cd<=0 and castAb.GetCooldown then cd=castAb:GetCooldown(lvl) or 0 end
   if cd>0 then sibling:StartCooldown(cd) end
  end
 end
 return true,"hook_cast"
end

-- Sync Pudge Junior's Rot toggle safely (auto-ON near enemies when healthy, auto-OFF when safe or low HP)
function PJ.syncRot(ctx,wantOn)
 local son=ctx.son
 if not isAlive(son) or not son.FindAbilityByName then return end
 local rot=son:FindAbilityByName("pudge_rot")
 if not isValid(rot) or not rot.GetLevel or (rot:GetLevel() or 0)<1 or not rot.GetToggleState or not rot.ToggleAbility then return end
 if rot:GetToggleState()~=wantOn then
  rot:ToggleAbility()
 end
end

-- =========================================================================
-- Out-of-Combat Boredom Meter & Nav-Safe Idle Helpers (Package 5)
-- =========================================================================
local function isBoredActionId(id)
 return id=="bored_reposition" or id=="bored_lap_father" or id=="bored_lap_ally" or id=="bored_return_idle"
end

local function hasCombatOrThreat(ctx,cfg)
 if #(ctx.enemies or {})>0 or ctx.forcedTarget~=nil then return true end
 if finiteOr(ctx.hpPct,100)<=finiteOr(cfg.retreatHpPct,28) then return true end
 if PJ.findActiveThreat(ctx,cfg)~=nil then return true end
 return false
end

local function boredScore(boredom,bonus,isRepeat)
 local bRatio=math.max(0,math.min(1,finiteOr(boredom,0)/100))
 local s=0.22+0.16*bRatio+finiteOr(bonus,0)-(isRepeat and 0.03 or 0)
 if not isFiniteNum(s) or s<0.22 then return 0.22 end
 if s>0.38 then return 0.38 end
 return s
end

function PJ.updateBoredom(ctx,st,cfg)
 cfg=cfg or PJ.cfg
 if not st or not st.memory then return 0 end
 local t=finiteOr(st:now(),0)
 local maxB=finiteOr(cfg.boredomMax,100)
 local rate=finiteOr(cfg.boredomRate,10)
 if hasCombatOrThreat(ctx,cfg) then
  st.memory.boredom=0
  st.memory.lastBoredomTick=t
  return 0
 end
 local curB=math.max(0,math.min(maxB,finiteOr(st.memory.boredom,0)))
 local last=st.memory.lastBoredomTick
 if not isFiniteNum(last) then
  st.memory.boredom=curB
  st.memory.lastBoredomTick=t
  return curB
 end
 local dt=math.max(0,t-last)
 st.memory.lastBoredomTick=t
 local curId=st.current and st.current.action and st.current.action.id or nil
 if not isBoredActionId(curId) and dt>0 then
  st.memory.boredom=math.min(maxB,curB+rate*dt)
 else
  st.memory.boredom=curB
 end
 return st.memory.boredom
end

local function pickNavFreeAround(centerPos,radii,angleCount,st,son)
 if not isValidPos(centerPos) or not radii or #radii==0 then return nil end
 local count=math.max(6,math.floor(finiteOr(angleCount,8)))
 local step=(2*math.pi)/count
 for _=1,count do
  local idx=math.floor(finiteOr(st.memory.exploreIdx,0))
  st.memory.exploreIdx=idx+1 -- ALWAYS advance on blocked angles to prevent deadlocks
  local slot=(idx%count)+1
  local ang=(slot-1)*step+0.35
  local rad=finiteOr(radii[((slot-1)%#radii)+1],240)
  local raw=vec(centerPos.x+math.cos(ang)*rad,centerPos.y+math.sin(ang)*rad,finiteOr(centerPos.z,0))
  local clamped=clampToArena(raw,centerPos)
  local cand=clamped and clampGround(clamped,son) or nil
  if cand and isNavFree(cand) then return cand end
 end
 return nil
end

local function computeNearestLapStartIdx(centerPos,sonPos,wpCount)
 if not isValidPos(centerPos) or not isValidPos(sonPos) then return 1 end
 local count=math.max(6,math.floor(finiteOr(wpCount,8)))
 local dx=sonPos.x-centerPos.x
 local dy=sonPos.y-centerPos.y
 if (dx*dx+dy*dy)<1 then return 1 end
 local ang=math.atan2(dy,dx)
 if ang<0 then ang=ang+2*math.pi end
 local step=(2*math.pi)/count
 return (math.floor((ang/step)+0.5)%count)+1
end

local function pickLapWaypoint(centerPos,radius,wpCount,wpIdx,son)
 local safeIdx=math.max(1,math.floor(finiteOr(wpIdx,1)))
 if not isValidPos(centerPos) then return nil,safeIdx end
 local count=math.max(6,math.floor(finiteOr(wpCount,8)))
 local rad=finiteOr(radius,240)
 local step=(2*math.pi)/count
 for tries=0,count-1 do
  local idx=safeIdx+tries
  local ang=((idx-1)%count)*step
  local raw=vec(centerPos.x+math.cos(ang)*rad,centerPos.y+math.sin(ang)*rad,finiteOr(centerPos.z,0))
  local clamped=clampToArena(raw,centerPos)
  local cand=clamped and clampGround(clamped,son) or nil
  if cand and isNavFree(cand) then return cand,idx end
 end
 return nil,safeIdx+count
end

local function initIdleProgress(payload,son,t,maxDur)
 t=finiteOr(t,0)
 payload.startedAt=t
 payload.maxDuration=finiteOr(maxDur,PJ.cfg.boredActionMaxTime)
 payload.lastPos=posOf(son)
 payload.lastProgressAt=t
 payload.completed=false
end

local function checkStallAndTimeout(son,payload,t,cfg)
 t=finiteOr(t,0)
 local startT=finiteOr(payload.startedAt,t)
 if t>=startT and (t-startT)>=finiteOr(payload.maxDuration,finiteOr(cfg.boredActionMaxTime,14.0)) then
  return true
 end
 local sp=posOf(son)
 if isValidPos(sp) and isValidPos(payload.lastPos) and dist2D(sp,payload.lastPos)>=18 then
  payload.lastPos=sp
  payload.lastProgressAt=t
  return false
 end
 local progT=finiteOr(payload.lastProgressAt,t)
 if t>=progT and (t-progT)>=finiteOr(cfg.boredStallTimeout,2.2) then
  return true
 end
 return false
end

local function finishBoredAction(id,ctx,payload,st,cfg)
 if not st or not st.memory then return end
 st.memory.lastBoredAction=id
 if hasCombatOrThreat(ctx,cfg) then
  st.memory.boredom=0
  st.memory.lastBoredomTick=st:now()
  return
 end
 if payload and payload.completed then
  local decay=cfg.boredomDecayOnFinish or 55
  st.memory.boredom=math.max(0,(st.memory.boredom or 0)-decay)
  st.memory.lastBoredomTick=st:now()
 end
end

local function findBoredAllyTarget(ctx,fp,cfg)
 local maxRange=cfg.boredAllyRange or 900
 local bestAlly,bestDist=nil,math.huge
 local startIdx=ctx.allyCycle or 0
 local pool={}
 for _,ally in ipairs(ctx.allies or {}) do
  if ally~=ctx.son and ally~=ctx.father and isAlive(ally) and not ally.wcSon then
   local isHero=true
   if ally.IsRealHero then
    local okH,rh=pcall(ally.IsRealHero,ally)
    isHero=okH and rh==true
   end
   if isHero then
    local ap=posOf(ally)
    local d=ap and dist2D(fp,ap) or math.huge
    if d<=maxRange then
     local wp=pickLapWaypoint(ap,cfg.boredLapAllyRadius or 190,cfg.boredLapWaypoints or 8,1,ctx.son)
     if wp then
      pool[#pool+1]={ally=ally,dist=d}
     end
    end
   end
  end
 end
 if #pool==0 then return nil end
 if startIdx>0 then
  return pool[(startIdx%#pool)+1].ally
 end
 for _,row in ipairs(pool) do
  if row.dist<bestDist then bestAlly=row.ally bestDist=row.dist end
 end
 return bestAlly
end

-- Build a complete UtilityAI instance configured for Pudge Junior
function PJ.createAI(opts)
 opts=opts or {}
 local cfg=opts.cfg or PJ.cfg
 local boredInterrupt=cfg.boredInterruptThreshold or 0.08
 local ai=UtilityAI.new({
  id="pudge_junior",
  timeFn=opts.timeFn,
  evaluateInterval=cfg.evalInterval,
  hysteresisBonus=cfg.hysteresisBonus,
  beforeStep=function(ctx,st)
   PJ.updateBoredom(ctx,st,cfg)
  end,
  actions={
   -- 1. Dodge visible telegraph / hazard with realistic human reaction delay
   {
    id="dodge_hazard",label="Уклонение от угрозы",minCommit=0.65,interruptThreshold=0.45,cooldown=0.6,
    evaluate=function(ctx,st)
     local threat=PJ.findActiveThreat(ctx,cfg)
     if not threat or not isValidPos(threat.pos) then st.memory.threatSeenAt=nil return 0 end
     local sp=posOf(ctx.son)
     if not sp then return 0 end
     local t=finiteOr(st:now(),0)
     local seenAt=finiteOr(st.memory.threatSeenAt,t)
     if st.memory.threatId~=threat.id or t<seenAt then
      st.memory.threatId=threat.id
      st.memory.threatSeenAt=t
      seenAt=t
     end
     -- Human-like delayed reaction (300-500ms), not instant inhuman frame-0 dodge
     if (t-seenAt)<finiteOr(cfg.threatReactionDelay,0.38) then
      return 0
     end
     local ux,uy=norm2D(sp.x-threat.pos.x,sp.y-threat.pos.y)
     local step=finiteOr(cfg.hazardDodgeStep,275)
     local cands={
      vec(sp.x+ux*step,sp.y+uy*step,finiteOr(sp.z,0)),
      vec(sp.x+(-uy)*step,sp.y+ux*step,finiteOr(sp.z,0)),
      vec(sp.x+uy*step,sp.y+(-ux)*step,finiteOr(sp.z,0)),
     }
     local dest=nil
     for _,raw in ipairs(cands) do
      local clamped=clampToArena(raw,sp)
      local g=clamped and clampGround(clamped,ctx.son) or nil
      if g and isNavFree(g) then dest=g break end
     end
     if not dest then return 0 end
     local score=0.92+math.min(0.28,finiteOr(threat.severity,2)*0.07)
     return score,{pos=dest,threat=threat},"hazard:"..tostring(threat.kind)
    end,
    start=function(ctx,payload,st)
     PJ.syncRot(ctx,false)
     issueMove(ctx.son,payload.pos,st,0.15)
    end,
    tick=function(ctx,payload,st)
     if not isAlive(ctx.son) then return "done" end
     if dist2D(posOf(ctx.son),payload.pos)<=65 then return "done" end
     issueMove(ctx.son,payload.pos,st,0.28)
     return "running"
    end,
   },

   -- 2. Retreat when critically low HP while enemies are close
   {
    id="retreat_low_hp",emergency=true,label="Отход при низком HP",minCommit=1.1,interruptThreshold=0.35,
    evaluate=function(ctx,st)
     local hpPct=finiteOr(ctx.hpPct,100)
     if hpPct>finiteOr(cfg.retreatHpPct,28) then return 0 end
     if #(ctx.enemies or {})==0 then return 0 end
     local fp=posOf(ctx.father)
     local sp=posOf(ctx.son)
     local dest
     if fp and ctx.fatherFwd then
      local fx,fy=norm2D(finiteOr(ctx.fatherFwd.x,1),finiteOr(ctx.fatherFwd.y,0))
      dest=clampToArena(vec(fp.x-fx*320,fp.y-fy*320,finiteOr(fp.z,0)),fp)
     elseif sp and ctx.nearestEnemy then
      local ep=posOf(ctx.nearestEnemy)
      if not ep then return 0 end
      local ux,uy=norm2D(sp.x-ep.x,sp.y-ep.y)
      dest=clampToArena(vec(sp.x+ux*380,sp.y+uy*380,finiteOr(sp.z,0)),sp)
     else
      return 0
     end
     if not dest then return 0 end
     return 0.96,{pos=dest},"low_hp:"..tostring(math.floor(hpPct)).."%"
    end,
    start=function(ctx,payload,st)
     PJ.syncRot(ctx,false)
     issueMove(ctx.son,payload.pos,st,0.2)
    end,
    tick=function(ctx,payload,st)
     if not isAlive(ctx.son) or finiteOr(ctx.hpPct,100)>=(cfg.safeHpPct or 50) then return "done" end
     issueMove(ctx.son,payload.pos,st,0.35)
     return "running"
    end,
   },

   -- 3. Dismember nearby high-priority enemy
   {
    id="cast_dismember",label="Применение Dismember",minCommit=1.2,interruptThreshold=0.50,cooldown=1.0,
    evaluate=function(ctx,st)
     if ctx.son and ctx.son.IsChanneling and ctx.son:IsChanneling() then
      return 1.25,{target=st and st.payload and st.payload.target or ctx.nearestEnemy},"hold_dismember_channel"
     end
     if (ctx.hpPct or 100)<(cfg.retreatHpPct or 28) then return 0 end
     local ready=isAbilityReady(ctx.son,"pudge_dismember")
     if not ready then return 0 end
     local sp=posOf(ctx.son)
     local fatherDisRecent=ctx.fatherDismemberAt and ctx.now and (ctx.now-ctx.fatherDismemberAt)<=(cfg.fatherImitateWindow or 2.5)
     local target=ctx.forcedTarget or (fatherDisRecent and isAlive(ctx.fatherDismemberTarget) and ctx.fatherDismemberTarget) or ctx.fatherTarget or ctx.nearestEnemy
     if not isAlive(target) then return 0 end
     local d=dist2D(sp,posOf(target))
     if d>(cfg.dismemberRange or 235) then return 0 end
     local imitateBonus=fatherDisRecent and 0.14 or 0
     if target.boss then return 0.62+imitateBonus,{target=target},fatherDisRecent and "imitate_dismember_boss" or "dismember_boss" end
     return 0.88+imitateBonus,{target=target},fatherDisRecent and "imitate_dismember" or "dismember_in_range"
    end,
    start=function(ctx,payload)
     local ready,a=isAbilityReady(ctx.son,"pudge_dismember")
     if ready and isAlive(payload.target) and ctx.son.CastAbilityOnTarget then
      local pid=(isValid(ctx.father) and ctx.father.GetPlayerOwnerID) and ctx.father:GetPlayerOwnerID() or -1
      ctx.son:CastAbilityOnTarget(payload.target,a,pid)
     end
    end,
    tick=function(ctx)
     if not isAlive(ctx.son) then return "done" end
     if ctx.son.IsChanneling and ctx.son:IsChanneling() then return "running" end
     return "done"
    end,
   },

   -- 4. Smart Meat Hook (clear lane verified; avoids father Pudge via situational evaluation)
   {
    id="cast_hook",label="Умный Meat Hook",minCommit=0.75,interruptThreshold=0.45,cooldown=0.8,
    evaluate=function(ctx,st)
     local useReverse=(ctx.fatherAltHook==true)
     local ready=isActiveHookReady(ctx.son,useReverse)
     if not ready then return 0 end
     local bestClear=PJ.selectBestHook(ctx,cfg)
     if not bestClear then return 0 end
     if bestClear.eval.reason=="parallel_assist_hook" and bestClear.eval.directClear==false then
      return 0
     end
     local aimPos=bestClear.eval.directAimPos or (isAlive(bestClear.target) and posOf(bestClear.target)) or bestClear.eval.aimPos
     return bestClear.total,{target=bestClear.target,pos=aimPos,reverse=useReverse},bestClear.eval.reason.." d="..math.floor(bestClear.eval.dist)
    end,
    start=function(ctx,payload)
     local aim=(isAlive(payload.target) and posOf(payload.target)) or payload.pos
     if aim then PJ.castHookOn(ctx,aim,payload.reverse) end
    end,
    tick=function(ctx,payload,st)
     if (st:now()-(st.current and st.current.startedAt or st:now()))>=0.55 then return "done" end
     return "running"
    end,
   },

   -- 5. Reposition laterally when father Pudge / ally blocks an otherwise juicy Hook line!
   {
    id="reposition_for_hook",label="Обход для чистого Hook",minCommit=0.70,interruptThreshold=0.30,cooldown=1.2,
    evaluate=function(ctx,st)
     local useReverse=(ctx.fatherAltHook==true)
     local ready=isActiveHookReady(ctx.son,useReverse)
     if not ready then return 0 end
     local bestClear,bestBlocked=PJ.selectBestHook(ctx,cfg)
     if bestClear and bestClear.eval.reason=="parallel_assist_hook" and bestClear.eval.directClear==false then
      local sp=posOf(ctx.son)
      local movePos=(bestClear.eval.flankClear and bestClear.eval.flankPos) or (bestClear.eval.directEval and bestClear.eval.directEval.repositionPos) or bestClear.eval.flankPos
      local clampedMove=movePos and clampToArena(movePos,sp) or nil
      if not clampedMove or not isNavFree(clampedMove) then
       local fallback=bestClear.eval.directEval and bestClear.eval.directEval.repositionPos
       local clampedFb=fallback and clampToArena(fallback,sp) or nil
       if clampedFb and isNavFree(clampedFb) then clampedMove=clampedFb else return 0 end
      end
      return 0.78,{target=bestClear.target,pos=clampedMove},"flank_parallel_hook"
     end
     if bestClear or not bestBlocked then return 0 end
     local repo=clampToArena(bestBlocked.eval.repositionPos,posOf(ctx.son))
     if not repo or not isNavFree(repo) then return 0 end
     return 0.78,{target=bestBlocked.target,pos=repo},"sidestep_"..tostring(bestBlocked.eval.reason)
    end,
    start=function(ctx,payload,st)
     issueMove(ctx.son,payload.pos,st,0.2)
    end,
    tick=function(ctx,payload,st)
     if not isAlive(ctx.son) or not isValidPos(payload.pos) then return "done" end
     if dist2D(posOf(ctx.son),payload.pos)<=55 then return "done" end
     issueMove(ctx.son,payload.pos,st,0.3)
     return "running"
    end,
   },

   -- 6. Defensive Flesh Heap (Meat Shield) when engaging or taking damage
   {
    id="cast_flesh_heap",label="Активация Meat Shield",minCommit=0.35,interruptThreshold=0.30,cooldown=1.5,
    evaluate=function(ctx,st)
     local ready=isAbilityReady(ctx.son,"pudge_flesh_heap")
     if not ready then return 0 end
     local nearCount=0
     local sp=posOf(ctx.son)
     for _,e in ipairs(ctx.enemies or {}) do
      if isAlive(e) and dist2D(sp,posOf(e))<=480 then nearCount=nearCount+1 end
     end
     local fatherHeapRecent=ctx.fatherFleshHeapAt and ctx.now and (ctx.now-ctx.fatherFleshHeapAt)<=(cfg.fatherImitateWindow or 2.5)
     if nearCount==0 and finiteOr(ctx.hpPct,100)>75 and not fatherHeapRecent then return 0 end
     local score=0.76+(fatherHeapRecent and 0.12 or 0)
     return score,{},(fatherHeapRecent and "imitate_meat_shield" or "meat_shield")..(" near=%d hp=%d%%"):format(nearCount,math.floor(finiteOr(ctx.hpPct,100)))
    end,
    start=function(ctx)
     local ready,a=isAbilityReady(ctx.son,"pudge_flesh_heap")
     if ready and ctx.son.CastAbilityNoTarget then
      local pid=(isValid(ctx.father) and ctx.father.GetPlayerOwnerID) and ctx.father:GetPlayerOwnerID() or -1
      ctx.son:CastAbilityNoTarget(a,pid)
     end
    end,
    tick=function() return "done" end,
   },

   -- 7. Normal Dota 2 melee attack cycle (MoveToTargetToAttack — no fake direct damage)
   {
    id="melee_attack",label="Ближний бой (автоатаки)",minCommit=0.75,interruptThreshold=0.28,
    evaluate=function(ctx,st)
     local target=nil
     if isAlive(ctx.forcedTarget) then target=ctx.forcedTarget
     elseif isAlive(ctx.fatherTarget) and dist2D(posOf(ctx.son),posOf(ctx.fatherTarget))<=(cfg.meleeChaseRange or 1150) then target=ctx.fatherTarget
     elseif isAlive(ctx.nearestEnemy) and dist2D(posOf(ctx.son),posOf(ctx.nearestEnemy))<=(cfg.meleeChaseRange or 1150) then target=ctx.nearestEnemy end
     if not target then return 0 end
     local d=dist2D(posOf(ctx.son),posOf(target))
     if not isFiniteNum(d) then return 0 end
     local score=0.58+math.max(0,0.16*(1-d/1150))+(target==ctx.forcedTarget and 0.25 or 0)
     return score,{target=target},"attack_d="..math.floor(d)
    end,
    start=function(ctx,payload,st)
     issueAttack(ctx.son,payload.target,st)
    end,
    tick=function(ctx,payload,st)
     if not isAlive(ctx.son) or not isAlive(payload.target) then return "done" end
     issueAttack(ctx.son,payload.target,st)
     return "running"
    end,
   },

   -- 8. Follow father with flanking offset (prevents hugging/blocking corridors)
   {
    id="follow_father",label="Сопровождение отца",minCommit=0.60,interruptThreshold=0.25,
    evaluate=function(ctx,st)
     if not isAlive(ctx.father) then return 0 end
     local sp,fp=posOf(ctx.son),posOf(ctx.father)
     if not sp or not fp then return 0 end
     local d=dist2D(sp,fp)
     if not isFiniteNum(d) then return 0 end
     local function resolveFollowDest()
      local p=PJ.computeFlankFollowPos(fp,ctx.fatherFwd,sp,cfg)
      local g=p and clampGround(p,ctx.son) or nil
      if g and isNavFree(g) then return g end
      local alt=pickNavFreeAround(fp,{cfg.followIdealDist or 310,220,160},8,st,ctx.son)
      if alt then return alt end
      local fpg=clampGround(fp,ctx.son)
      if fpg and isNavFree(fpg) then return fpg end
      return fp
     end
     if d>(cfg.leashMaxDist or 1080) then
      local p=resolveFollowDest()
      if not p then return 0 end
      return 0.90,{pos=p},"leash_return d="..math.floor(d)
     end
     if d>(cfg.followMaxDist or 660) then
      local p=resolveFollowDest()
      if not p then return 0 end
      return 0.68,{pos=p},"catch_up d="..math.floor(d)
     end
     if #(ctx.enemies or {})>0 and d<(cfg.followMinDist or 220)*0.65 then
      local p=resolveFollowDest()
      if not p then return 0 end
      return 0.42,{pos=p},"anti_clump_spread"
     end
     return 0
    end,
    start=function(ctx,payload,st)
     issueMove(ctx.son,payload.pos,st,0.25)
    end,
    tick=function(ctx,payload,st)
     if not isAlive(ctx.son) or not isValidPos(payload.pos) then return "done" end
     if dist2D(posOf(ctx.son),payload.pos)<=75 then return "done" end
     issueMove(ctx.son,payload.pos,st,0.35)
     return "running"
    end,
   },

   -- 9. Boredom Utility AI: Reposition to a valid nav-free flank spot around father
   {
    id="bored_reposition",label="Переход рядом с отцом",minCommit=cfg.peacefulCommitMin or 2.5,interruptThreshold=boredInterrupt,cooldown=1.5,
    evaluate=function(ctx,st)
     local boredom=PJ.updateBoredom(ctx,st,cfg)
     if hasCombatOrThreat(ctx,cfg) or not isAlive(ctx.father) then return 0 end
     if st.current and st.current.action.id=="bored_reposition" then
      return boredScore(boredom,0,false),st.current.payload,"bored:reposition"
     end
     if boredom<(cfg.boredomTriggerMin or 30) then return 0 end
     local fp=posOf(ctx.father)
     local sp=posOf(ctx.son)
     if not fp or not sp or dist2D(sp,fp)>(cfg.followMaxDist or 660) then return 0 end
     local dest=pickNavFreeAround(fp,{210,295,360},8,st,ctx.son)
     if not dest then return 0 end
     local score=boredScore(boredom,0.015,st.memory.lastBoredAction=="bored_reposition")
     return score,{pos=dest,lookAt=fp,kind="reposition"},"bored:reposition"
    end,
    start=function(ctx,payload,st)
     local t=st:now()
     st.memory.boredCycle=(st.memory.boredCycle or 0)+1
     initIdleProgress(payload,ctx.son,t,5.0)
     PJ.syncRot(ctx,false)
     if payload.pos then issueMove(ctx.son,payload.pos,st,cfg.boredMoveInterval or 0.35) end
    end,
    tick=function(ctx,payload,st)
     if hasCombatOrThreat(ctx,cfg) then st.memory.boredom=0 return "done" end
     if not isAlive(ctx.son) or not isAlive(ctx.father) or not payload.pos then return "done" end
     local t=st:now()
     if checkStallAndTimeout(ctx.son,payload,t,cfg) then
      payload.completed=true
      return "done"
     end
     if dist2D(posOf(ctx.son),payload.pos)<=85 then
      if payload.lookAt and ctx.son.FaceTowards then ctx.son:FaceTowards(payload.lookAt) end
      payload.completed=true
      return "done"
     end
     issueMove(ctx.son,payload.pos,st,cfg.boredMoveInterval or 0.35)
     return "running"
    end,
    stop=function(ctx,payload,st)
     finishBoredAction("bored_reposition",ctx,payload,st,cfg)
    end,
   },

   -- 10. Boredom Utility AI: 1-2 smooth circular laps around father's live position
   {
    id="bored_lap_father",label="Круги вокруг отца",minCommit=cfg.peacefulCommitMin or 2.5,interruptThreshold=boredInterrupt,cooldown=2.0,
    evaluate=function(ctx,st)
     local boredom=PJ.updateBoredom(ctx,st,cfg)
     if hasCombatOrThreat(ctx,cfg) or not isAlive(ctx.father) then return 0 end
     if st.current and st.current.action.id=="bored_lap_father" then
      return boredScore(boredom,0.02,false),st.current.payload,"bored:lap_father"
     end
     if boredom<(cfg.boredomTriggerMin or 30) then return 0 end
     local fp=posOf(ctx.father)
     local sp=posOf(ctx.son)
     if not fp or not sp or dist2D(sp,fp)>(cfg.followMaxDist or 660) then return 0 end
     local wpCount=cfg.boredLapWaypoints or 8
     local rad=cfg.boredLapFatherRadius or 240
     local desiredStart=computeNearestLapStartIdx(fp,sp,wpCount)
     local wp,startIdx=pickLapWaypoint(fp,rad,wpCount,desiredStart,ctx.son)
     if not wp then return 0 end
     local laps=(((st.memory.boredCycle or 0)%2)==0) and 2 or 1
     local score=boredScore(boredom,0.02,st.memory.lastBoredAction=="bored_lap_father")
     return score,{laps=laps,wpCount=wpCount,wpIdx=startIdx,wpTotal=startIdx+laps*wpCount-1,rad=rad,wp=wp},"bored:lap_father"
    end,
    start=function(ctx,payload,st)
     local t=st:now()
     st.memory.boredCycle=(st.memory.boredCycle or 0)+1
     initIdleProgress(payload,ctx.son,t,cfg.boredActionMaxTime or 14.0)
     payload.wpStartedAt=t
     PJ.syncRot(ctx,false)
     if payload.wp then issueMove(ctx.son,payload.wp,st,cfg.boredMoveInterval or 0.35) end
    end,
    tick=function(ctx,payload,st)
     if hasCombatOrThreat(ctx,cfg) then st.memory.boredom=0 return "done" end
     if not isAlive(ctx.son) or not isAlive(ctx.father) then return "done" end
     local t=st:now()
     if checkStallAndTimeout(ctx.son,payload,t,cfg) then
      payload.completed=true
      return "done"
     end
     local fp=posOf(ctx.father)
     local sp=posOf(ctx.son)
     if not fp or not sp then return "done" end
     local wp,nextIdx=pickLapWaypoint(fp,payload.rad or cfg.boredLapFatherRadius or 240,payload.wpCount or 8,payload.wpIdx or 1,ctx.son)
     if not wp then return "done" end
     payload.wpIdx=nextIdx
     payload.wp=wp
     if dist2D(sp,wp)<=85 or (t-(payload.wpStartedAt or t))>=(cfg.boredWaypointTimeout or 1.6) then
      payload.wpIdx=payload.wpIdx+1
      payload.wpStartedAt=t
      if payload.wpIdx>(payload.wpTotal or 8) then
       if ctx.son.FaceTowards then ctx.son:FaceTowards(fp) end
       payload.completed=true
       return "done"
      end
      wp,nextIdx=pickLapWaypoint(fp,payload.rad or cfg.boredLapFatherRadius or 240,payload.wpCount or 8,payload.wpIdx,ctx.son)
      if not wp then return "done" end
      payload.wpIdx=nextIdx
      payload.wp=wp
     end
     issueMove(ctx.son,wp,st,cfg.boredMoveInterval or 0.35)
     return "running"
    end,
    stop=function(ctx,payload,st)
     finishBoredAction("bored_lap_father",ctx,payload,st,cfg)
    end,
   },

   -- 11. Boredom Utility AI: 1-2 smooth circular laps around a nearby allied hero (<=900u from father)
   {
    id="bored_lap_ally",label="Круги вокруг союзника",minCommit=cfg.peacefulCommitMin or 2.5,interruptThreshold=boredInterrupt,cooldown=2.5,
    evaluate=function(ctx,st)
     local boredom=PJ.updateBoredom(ctx,st,cfg)
     if hasCombatOrThreat(ctx,cfg) or not isAlive(ctx.father) then return 0 end
     if st.current and st.current.action.id=="bored_lap_ally" then
      local curAlly=st.current.payload and st.current.payload.ally
      if not isAlive(curAlly) or dist2D(posOf(ctx.father),posOf(curAlly))>(cfg.boredAllyRange or 900) then
       return 0
      end
      return boredScore(boredom,0.025,false),st.current.payload,"bored:lap_ally"
     end
     if boredom<(cfg.boredomTriggerMin or 30) then return 0 end
     local fp=posOf(ctx.father)
     local sp=posOf(ctx.son)
     if not fp or not sp or dist2D(sp,fp)>(cfg.leashMaxDist or 1080) then return 0 end
     local ally=findBoredAllyTarget({son=ctx.son,father=ctx.father,allies=ctx.allies,allyCycle=st.memory.boredCycle or 0},fp,cfg)
     if not ally then return 0 end
     local ap=posOf(ally)
     local wpCount=cfg.boredLapWaypoints or 8
     local rad=cfg.boredLapAllyRadius or 190
     local desiredStart=computeNearestLapStartIdx(ap,sp,wpCount)
     local wp,startIdx=pickLapWaypoint(ap,rad,wpCount,desiredStart,ctx.son)
     if not wp then return 0 end
     local laps=(((st.memory.boredCycle or 0)%2)==0) and 2 or 1
     local score=boredScore(boredom,0.025,st.memory.lastBoredAction=="bored_lap_ally")
     return score,{ally=ally,laps=laps,wpCount=wpCount,wpIdx=startIdx,wpTotal=startIdx+laps*wpCount-1,rad=rad,wp=wp},"bored:lap_ally"
    end,
    start=function(ctx,payload,st)
     local t=st:now()
     st.memory.boredCycle=(st.memory.boredCycle or 0)+1
     initIdleProgress(payload,ctx.son,t,cfg.boredActionMaxTime or 14.0)
     payload.wpStartedAt=t
     PJ.syncRot(ctx,false)
     if payload.wp then issueMove(ctx.son,payload.wp,st,cfg.boredMoveInterval or 0.35) end
    end,
    tick=function(ctx,payload,st)
     if hasCombatOrThreat(ctx,cfg) then st.memory.boredom=0 return "done" end
     if not isAlive(ctx.son) or not isAlive(ctx.father) or not isAlive(payload.ally) then return "done" end
     local fp=posOf(ctx.father)
     local ap=posOf(payload.ally)
     local sp=posOf(ctx.son)
     if not fp or not ap or not sp then return "done" end
     if dist2D(fp,ap)>(cfg.boredAllyRange or 900) then return "done" end
     local t=st:now()
     if checkStallAndTimeout(ctx.son,payload,t,cfg) then
      payload.completed=true
      return "done"
     end
     local wp,nextIdx=pickLapWaypoint(ap,payload.rad or cfg.boredLapAllyRadius or 190,payload.wpCount or 8,payload.wpIdx or 1,ctx.son)
     if not wp then return "done" end
     payload.wpIdx=nextIdx
     payload.wp=wp
     if dist2D(sp,wp)<=85 or (t-(payload.wpStartedAt or t))>=(cfg.boredWaypointTimeout or 1.6) then
      payload.wpIdx=payload.wpIdx+1
      payload.wpStartedAt=t
      if payload.wpIdx>(payload.wpTotal or 8) then
       if ctx.son.FaceTowards then ctx.son:FaceTowards(ap) end
       payload.completed=true
       return "done"
      end
      wp,nextIdx=pickLapWaypoint(ap,payload.rad or cfg.boredLapAllyRadius or 190,payload.wpCount or 8,payload.wpIdx,ctx.son)
      if not wp then return "done" end
      payload.wpIdx=nextIdx
      payload.wp=wp
     end
     issueMove(ctx.son,wp,st,cfg.boredMoveInterval or 0.35)
     return "running"
    end,
    stop=function(ctx,payload,st)
     finishBoredAction("bored_lap_ally",ctx,payload,st,cfg)
    end,
   },

   -- 12. Boredom Utility AI: Calmly return to flank beside father, face father, decay boredom
   {
    id="bored_return_idle",label="Возвращение к отцу",minCommit=cfg.peacefulCommitMin or 2.5,interruptThreshold=boredInterrupt,cooldown=1.2,
    evaluate=function(ctx,st)
     local boredom=PJ.updateBoredom(ctx,st,cfg)
     if hasCombatOrThreat(ctx,cfg) or not isAlive(ctx.father) then return 0 end
     if st.current and st.current.action.id=="bored_return_idle" then
      return boredScore(boredom,0.02,false),st.current.payload,"bored:return_idle"
     end
     if boredom<(cfg.boredomTriggerMin or 30) then return 0 end
     local fp=posOf(ctx.father)
     local sp=posOf(ctx.son)
     if not fp or not sp then return 0 end
     local d=dist2D(sp,fp)
     local afterMove=(st.memory.lastBoredAction=="bored_lap_father" or st.memory.lastBoredAction=="bored_lap_ally" or st.memory.lastBoredAction=="bored_reposition")
     if not afterMove and d<=(cfg.followIdealDist or 310)+120 then return 0 end
     local rawFlank=PJ.computeFlankFollowPos(fp,ctx.fatherFwd,sp,cfg)
     local flank=rawFlank and clampGround(rawFlank,ctx.son) or nil
     if not flank or not isNavFree(flank) then
      flank=pickNavFreeAround(fp,{cfg.followIdealDist or 310,220},8,st,ctx.son)
     end
     if not flank then return 0 end
     local score=boredScore(boredom,afterMove and 0.03 or 0,st.memory.lastBoredAction=="bored_return_idle")
     return score,{pos=flank,lookAt=fp,kind="return_idle"},"bored:return_idle"
    end,
    start=function(ctx,payload,st)
     local t=st:now()
     st.memory.boredCycle=(st.memory.boredCycle or 0)+1
     initIdleProgress(payload,ctx.son,t,5.0)
     PJ.syncRot(ctx,false)
     if payload.pos then issueMove(ctx.son,payload.pos,st,cfg.boredMoveInterval or 0.35) end
    end,
    tick=function(ctx,payload,st)
     if hasCombatOrThreat(ctx,cfg) then st.memory.boredom=0 return "done" end
     if not isAlive(ctx.son) or not isAlive(ctx.father) or not payload.pos then return "done" end
     local t=st:now()
     if checkStallAndTimeout(ctx.son,payload,t,cfg) then
      if payload.lookAt and ctx.son.FaceTowards then ctx.son:FaceTowards(payload.lookAt) end
      payload.completed=true
      return "done"
     end
     if dist2D(posOf(ctx.son),payload.pos)<=85 then
      if payload.lookAt and ctx.son.FaceTowards then ctx.son:FaceTowards(payload.lookAt) end
      payload.completed=true
      return "done"
     end
     issueMove(ctx.son,payload.pos,st,cfg.boredMoveInterval or 0.35)
     return "running"
    end,
    stop=function(ctx,payload,st)
     finishBoredAction("bored_return_idle",ctx,payload,st,cfg)
    end,
   },
  },
 })
 return ai
end

-- Build live perception context from Dota 2 world for Pudge Junior
function PJ.perceive(m,son,father,ai)
 local X=require("winter.pack_common")
 local t=ai and finiteOr(ai:now(),0) or 0
 local sp=isAlive(son) and posOf(son) or nil
 if not sp then
  return {
   now=t,
   son=son,
   father=father,
   fatherFwd=vec(1,0,0),
   enemies={},
   allies={},
   hazards={},
   bossAttacks={},
   hpPct=100,
  }
 end
 local sonTeam=nil
 if son.GetTeamNumber then local okT,tm=pcall(son.GetTeamNumber,son); if okT then sonTeam=tm end end
 local enemies={}
 local allies={}
 local nearestEnemy,nearestDist=nil,math.huge
 for _,u in ipairs(X.all(son,sp,1400,true) or {}) do
  local outOfGame=false
  if isAlive(u) and u.IsOutOfGame then
   local okO,og=pcall(u.IsOutOfGame,u)
   outOfGame=okO and og==true
  end
  if isAlive(u) and u~=son and not u.wcInside and not outOfGame then
   local uTeam=nil
   if u.GetTeamNumber then local okT,tm=pcall(u.GetTeamNumber,u); if okT then uTeam=tm end end
   if u.winterFoe and u~=father and (sonTeam==nil or uTeam~=sonTeam) then
    enemies[#enemies+1]=u
    local d=dist2D(sp,posOf(u))
    if d<nearestDist then nearestEnemy=u nearestDist=d end
   else
    local isHero=false
    if u.IsRealHero then local okH,rh=pcall(u.IsRealHero,u); isHero=okH and rh==true end
    if sonTeam~=nil and uTeam==sonTeam and (isHero or u.wcSon) then
     allies[#allies+1]=u
    end
   end
  end
 end

 local hazards={}
 local bossAttacks={}
 local EM=GameRules and GameRules.WinterEncounters
 if EM and EM.objects and EM.objects.getHazards then
  hazards=EM.objects:getHazards() or {}
 end
 if EM and EM.bosses and EM.bosses.bosses then
  for _,b in pairs(EM.bosses.bosses) do
   if b and b.alive~=false and b.activeAttack and isAlive(b.entity) then
    bossAttacks[b.entity]=b.activeAttack
   end
  end
 end

 local forced=ai and ai.forcedTarget or nil
 if forced and not isAlive(forced) then
  if ai then ai.forcedTarget=nil end
  forced=nil
 end

 local fatherTarget=(isAlive(father) and father.GetAttackTarget) and father:GetAttackTarget() or nil
 if fatherTarget and (not isAlive(fatherTarget) or not fatherTarget.winterFoe or fatherTarget==father) then fatherTarget=nil end
 if fatherTarget and sonTeam~=nil and fatherTarget.GetTeamNumber then
  local okFT,ft=pcall(fatherTarget.GetTeamNumber,fatherTarget)
  if okFT and ft==sonTeam then fatherTarget=nil end
 end

 local hpPct=100
 if son.GetHealthPercent then
  local okHp,val=pcall(son.GetHealthPercent,son)
  if okHp then hpPct=finiteOr(val,100) end
 end

 -- Manage Rot continuously based on immediate proximity, father imitation & safety
 local fatherRotRecent=m and isFiniteNum(m.lastFatherRotAt) and (t-m.lastFatherRotAt)<=(PJ.cfg.fatherImitateWindow or 2.5)
 local rotRange=fatherRotRecent and (PJ.cfg.rotEngageRange*1.4) or PJ.cfg.rotEngageRange
 local shouldRot=false
 if ai and ai.enabled and hpPct>(PJ.cfg.retreatHpPct+8) and nearestEnemy and nearestDist<=rotRange then
  shouldRot=true
 end
 PJ.syncRot({son=son},shouldRot)

 local fatherFwd=vec(1,0,0)
 if isAlive(father) and father.GetForwardVector then
  local okF,fv=pcall(father.GetForwardVector,father)
  if okF and isValidPos(fv) then fatherFwd=fv end
 end

 local fatherHookRecent=m and isFiniteNum(m.lastFatherHookAt) and t>=m.lastFatherHookAt and (t-m.lastFatherHookAt)<=(PJ.cfg.fatherAssistWindow or 1.6)
 return {
  now=t,
  son=son,
  father=father,
  fatherFwd=fatherFwd,
  fatherTarget=fatherTarget,
  fatherAltHook=m and m.on and m.on[1]==1 and m.lastFatherReverseHook==true and fatherHookRecent,
  fatherHookAt=m and m.lastFatherHookAt or nil,
  fatherHookTarget=m and m.lastFatherHookTarget or nil,
  fatherRotAt=m and m.lastFatherRotAt or nil,
  fatherDismemberAt=m and m.lastFatherDismemberAt or nil,
  fatherDismemberTarget=m and m.lastFatherDismemberTarget or nil,
  fatherFleshHeapAt=m and m.lastFatherFleshHeapAt or nil,
  fatherCast=m and m.lastFatherCast or nil,
  enemies=enemies,
  allies=allies,
  nearestEnemy=nearestEnemy,
  hazards=hazards,
  bossAttacks=bossAttacks,
  forcedTarget=forced,
  hpPct=hpPct,
 }
end

return PJ
