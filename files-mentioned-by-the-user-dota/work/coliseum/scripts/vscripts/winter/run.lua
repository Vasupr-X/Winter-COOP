local Run={}
-- Provisional playtest settings, independent of the final event structure.
Run.trials={
 {title="Волчья стая",kind="wolf",base=3,extra=2,ice=0},
 {title="Ледяное кольцо",kind="snow",base=2,extra=1,ice=8}
}
function Run.new()
 return {phase="prepare",round=1,lives=3,waiting={},dead={}}
end
function Run.down(s,id,t)
 if s.dead[id] then return end
 s.dead[id]=true
 if s.lives>0 then
  s.lives=s.lives-1
  s.waiting[id]=t+4
 end
end
function Run.up(s,id)
 s.dead[id]=nil s.waiting[id]=nil
end
function Run.wipe(s,count)
 return count==0 and not next(s.waiting)
end
function Run.advance(s,t)
 s.round=s.round+1
 if not Run.trials[s.round] then s.phase="won"
 else s.phase="rest" s.untilTime=t+10 end
end
function Run.test()
 local s=Run.new()
 for id=0,3 do Run.down(s,id,0) Run.down(s,id,1) end
 assert(s.lives==0 and not s.waiting[3] and not Run.wipe(s,0))
 for id=0,2 do Run.up(s,id) end
 assert(not Run.wipe(s,3))
 for id=0,2 do Run.down(s,id,6) end
 assert(Run.wipe(s,0))
 s=Run.new() Run.advance(s,10)
 assert(s.round==2 and s.phase=="rest" and s.untilTime==20)
 Run.advance(s,21) assert(s.phase=="won")
end
return Run
