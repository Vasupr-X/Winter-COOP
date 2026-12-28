local D={enabled=false}
local function log(b,msg)
 if D.enabled then print("[WC][BossDiag] "..b.id.." "..msg) end
end
function D.register(m,spec)
 spec.initialPhase=spec.phases[1].id
 spec.meta={localSchedule=true}
 for _,p in ipairs(spec.patterns) do if p.phaseTag then p.phases={p.phaseTag} end end
 local b=m:registerBoss(spec)
 if not b or not b.entity or (b.entity.IsNull and b.entity:IsNull()) then return b end
 b.entity.wcCastDiag=nil
 b.diag={ticks=0,from=m.timeFn(),casts=0,errors=0}
 b.entity.wcCastDiag=b.diag
 return b
end
function D.tick(m,b,w,now)
 if not b or not b.diag or not b.entity or (b.entity.IsNull and b.entity:IsNull()) then return nil end
 local d=b.diag
 d.ticks=d.ticks+1
 local u=b.entity
 if u.IsAlive and not u:IsAlive() then
  d.reason="dead"
  return nil
 end
 local hp=u:GetHealthPercent()
 for _,id in ipairs(b.phaseOrder or {}) do
  if b.phases and b.phases[id] and hp>=b.phases[id].minHpPct then
   if id~=b.phase then m.bosses:setPhase(b.id,id,"hp") end
   break
  end
 end
 local targets={}
 for _,h in ipairs(w and w.heroes or {}) do
  if h.alive and h.entity and not h.entity:IsNull() and h.entity:IsAlive() then targets[#targets+1]=h end
 end
 local reason=(m.bosses.aiPaused or b.aiPaused or u.wcAiPaused) and "paused" or
  ((u.IsStunned and u:IsStunned()) or (u.IsHexed and u:IsHexed())) and "disabled" or #targets==0 and "no_target" or nil
 d.reason=reason or "waiting"
 return not reason and targets or nil
end
function D.choose(m,b,w,now,targets)
 if not b or not b.diag then return nil end
 local list=m.bosses:getEligiblePatterns(b.id,w,now)
 local ids={}
 for _,p in ipairs(list) do ids[#ids+1]=p.id end
 b.diag.ready=table.concat(ids,",")
 if #list==0 then b.diag.reason=b.activeAttack and "active_attack" or "cooldowns" return end
 local okSel,id,hint=true,nil,nil
 if m.director and m.director.selectBossAttack then
  okSel,id,hint=pcall(m.director.selectBossAttack,m.director,b,list,{manager=m},w)
  if not okSel then
   b.diag.errors=(b.diag.errors or 0)+1
   b.diag.lastError=tostring(id)
   log(b,"director_error="..b.diag.lastError)
   id,hint=nil,nil
  end
 end
 if okSel and not id and m.getController and m:getController() and m:getController().bossAI then
  b.diag.reason="director_declined"
  return
 end
 id=id or list[1].id
 local found=false
 for _,p in ipairs(list) do if p.id==id then found=true end end
 if not found then b.diag.reason="illegal_choice" return end
 local h=targets and targets[1]
 if not h then b.diag.reason="no_target" return end
 for _,candidate in ipairs(targets) do if hint and hint.target==candidate.entity then h=candidate break end end
 return id,{target=h.entity,pos=h.pos,playerId=h.playerId}
end
function D.issue(m,b,id,target,fn)
 if not b or not b.diag then return false end
 local d=b.diag
 d.choice=id
 d.target=(target and (not target.IsNull or not target:IsNull()) and target.GetUnitName and target:GetUnitName()) or "area"
 log(b,"selected="..id.." target="..d.target.." dispatch=Lua")
 local ok,result=pcall(fn)
 if not ok or not result then
  d.errors=d.errors+1
  d.reason=ok and "cast_rejected" or tostring(result)
  d.lastError=d.reason
  log(b,"failed="..d.reason)
  return false
 end
 d.casts=d.casts+1
 d.reason="started"
 m.bosses:setPatternCooldown(b.id,id,b.patterns[id].cooldown)
 log(b,"handler_started="..id.." total="..d.casts)
 return true
end
function D.report(m,now)
 if not D.enabled then return end
 for _,b in ipairs(m.bosses:getBosses()) do
  local d=b.diag
  if d and b.alive and b.entity and not b.entity:IsNull() and now-d.from>=3 then
   local c=m:getController()
   local ready={}
   for id in pairs(b.patterns) do if (b.cooldowns[id] or 0)<=now then ready[#ready+1]=id end end
   log(b,string.format("controller=%s phase=%s hz=%.1f state=%s offCooldown=%s eligible=%s last=%s target=%s starts=%d errors=%d error=%s otherAttack=%s arenaOrders=%d callbacks=%d damageEvents=%d damage=%.1f",
    b.id=="jakiro" and "dual_heads" or (c and c.name or "fallback"),b.phase,d.ticks/(now-d.from),d.reason or "-",table.concat(ready,","),d.ready or "-",d.choice or "-",d.target or "-",d.casts,d.errors,d.lastError or "-",b.activeAttack and b.activeAttack.id or "-",(b.alive and b.entity.wcDiagOrders) or 0,d.callbacks or 0,d.hits or 0,d.damage or 0))
   d.from=now d.ticks=0
  end
 end
end
function D.think(m,st,key,fn,delay,onError)
 if not st or not st.boss or st.boss:IsNull() or not st.boss.SetContextThink then return end
 local b=m and m.bosses and m.bosses.getBoss and st.boss.wc and m.bosses:getBoss(st.boss.wc) or nil
 local first=true
 st.boss:SetContextThink(key,function()
  local ok,res=pcall(fn)
  if b and b.diag and (first or not ok) then
   first=false
   local d=b.diag
   if ok then d.callbacks=(d.callbacks or 0)+1 log(b,"callback="..key)
   else d.errors=d.errors+1 d.lastError=tostring(res) log(b,"callback_error="..d.lastError) end
  end
  if ok then return res end
  if type(onError)=="function" then
   pcall(onError,res)
  end
  return nil
 end,delay)
end
function D.damage(spec)
 if not spec or not spec.victim or (spec.victim.IsNull and spec.victim:IsNull()) then return 0 end
 if spec.victim.IsAlive and not spec.victim:IsAlive() then return 0 end
 if spec.attacker and spec.attacker.IsNull and spec.attacker:IsNull() then return 0 end
 if not ApplyDamage then return 0 end
 local ok,amount=pcall(ApplyDamage,spec)
 local attacker=spec.attacker
 local d=attacker and (not attacker.IsNull or not attacker:IsNull()) and attacker.wcCastDiag
 if not ok then
  if d then
   d.errors=(d.errors or 0)+1
   d.lastError=tostring(amount)
  end
  print("[WC][BossDiag] ApplyDamage error: "..tostring(amount))
  error(amount,0)
 end
 if d and type(amount)=="number" and amount>0 then
  d.hits=(d.hits or 0)+1
  d.damage=(d.damage or 0)+amount
 end
 return amount
end
return D
