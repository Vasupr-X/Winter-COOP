local Spirit={}
local function now() return GameRules:GetGameTime() end
local function live(u) return u and not u:IsNull() and u:IsAlive() end
local function sound(u,name) u:EmitSound("Hero_ElderTitan.AncestralSpirit."..name) end
function Spirit.send(st,dest)
 local b=st.boss
 local u=CreateUnitByName(st.cfg.spiritUnitName,b:GetAbsOrigin(),false,b,b,b:GetTeamNumber())
 if not live(u) then error("Astral Spirit spawn failed") end
 local sp={unit=u,dest=dest,touched={},last=now()}
 table.insert(st.spirits,sp)
 u:AddNewModifier(b,nil,"modifier_wc_boss_no_hpbar",{})
 sp.pose=u:AddNewModifier(b,nil,"modifier_wc_et_projection",{})
 if sp.pose then sp.pose:SetStackCount(1) end
 sp.ambient=ParticleManager:CreateParticle(st.fx.ambient,PATTACH_ABSORIGIN_FOLLOW,u)
 sound(u,"Spawn")
 sound(u,"Loop")
 return sp
end
function Spirit.move(st,sp,goal)
 local u=sp.unit
 if not live(u) then return true end
 local p=u:GetAbsOrigin()
 local delta=goal-p
 local dist=delta:Length2D()
 local step=(now()-sp.last)*st.cfg.speed
 sp.last=now()
 local q=goal
 if dist>.01 then
  u:SetForwardVector(Vector(delta.x/dist,delta.y/dist,0))
  q=GetGroundPosition(p+delta*math.min(1,step/dist),u)
 end
 u:SetAbsOrigin(q)
 local v=q-p
 local length=v.x*v.x+v.y*v.y
 for _,h in pairs(st.team) do
  if live(h) and not sp.touched[h] then
   local r=h:GetAbsOrigin()-p
   local f=math.max(0,math.min(1,(v.x*r.x+v.y*r.y)/math.max(.001,length)))
   if (r-v*f):Length2D()<=st.cfg.touchRadius then
    sp.touched[h]=true
    sound(h,"Damage")
    st.damage({victim=h,attacker=st.boss,damage=st.cfg.touchDamage,damage_type=DAMAGE_TYPE_MAGICAL})
   end
  end
 end
 local done=dist<=step+.01
 if done and sp.pose and not sp.pose:IsNull() then sp.pose:SetStackCount(0) end
 return done
end
function Spirit.dispose(sp)
 if sp.ambient then
  ParticleManager:DestroyParticle(sp.ambient,true)
  ParticleManager:ReleaseParticleIndex(sp.ambient)
  sp.ambient=nil
 end
 if sp.unit and not sp.unit:IsNull() then
  sp.unit:StopSound("Hero_ElderTitan.AncestralSpirit.Loop")
  UTIL_Remove(sp.unit)
 end
 sp.unit=nil
end
function Spirit.windup(st,u,sp)
 local pos=u:GetAbsOrigin()
 local record={unit=u,pos=pos,spirit=sp,tiles={},effects={},id=DoUniqueString("et_stomp")}
 table.insert(st.sources,record)
 local m=st.manager
 local c=st.cfg
 m.objects:registerHazard({id=record.id,kind="et_echo_stomp",shape="circle",pos=pos,radius=c.echoStompRadius,
  severity=3,telegraph=true,expiresAt=now()+c.echoStompWindup})
 u:StartGestureWithPlaybackRate(ACT_DOTA_CAST_ABILITY_1,(sp and 72 or 62)/(30*c.echoStompWindup))
 local fx=ParticleManager:CreateParticle(sp and st.fx.spiritCast or st.fx.bodyCast,PATTACH_ABSORIGIN_FOLLOW,u)
 record.effects[1]=fx
 local ring=ParticleManager:CreateParticle(st.fx.ring,PATTACH_WORLDORIGIN,nil)
 record.effects[2]=ring
 ParticleManager:SetParticleControl(ring,0,pos)
 ParticleManager:SetParticleControl(ring,1,Vector(c.echoStompRadius,c.echoStompRadius,0))
 if sp then
  for _,t in pairs(st.tiles) do
   if not t.collapsed and not st.inside(st.boss:GetAbsOrigin(),t) and (pos-t.center):Length2D()<=c.echoStompRadius then
    t.state="warning"
    record.tiles[t]=true
    for _,part in ipairs(t.parts) do
     if part.slab.SetRenderColor then part.slab:SetRenderColor(255,136,68) end
    end
   end
  end
 end
end
function Spirit.finish(st,r,impact)
 st.manager.objects:removeHazard(r.id,"stomp_end")
 for _,fx in ipairs(r.effects) do
  ParticleManager:DestroyParticle(fx,true)
  ParticleManager:ReleaseParticleIndex(fx)
 end
 r.effects={}
 local strike=impact and live(r.unit)
 for tile in pairs(r.tiles) do
  for _,part in ipairs(tile.parts) do
   if part.slab.SetRenderColor then part.slab:SetRenderColor(255,255,255) end
  end
  if not tile.collapsed then
   tile.state="solid"
   if strike then st.floor.drop(st.manager,st,tile) end
  end
 end
 if not strike then return end
 st.effects.stompImpact(r.pos,r.spirit,st.cfg.echoStompRadius)
 for _,h in pairs(st.team) do
  if live(h) and (h:GetAbsOrigin()-r.pos):Length2D()<=st.cfg.echoStompRadius then
   st.damage({victim=h,attacker=st.boss,damage=st.cfg.echoStompDamage,
     damage_type=r.spirit and DAMAGE_TYPE_MAGICAL or DAMAGE_TYPE_PHYSICAL})
   if live(h) then h:AddNewModifier(st.boss,nil,"modifier_wc_et_sleep",{duration=st.cfg.echoStompSleep}) end
  end
 end
end
return Spirit
