local Run={}
-- Provisional playtest settings, independent of the final event structure.
Run.trials={
 {title="Волчья стая",kind="wolf",pool={"wolf","vhoul","alpha","wolf","vhoul"},captain="blood",base=3,extra=2,ice=0},
 {title="Духи зимней ночи",kind="ghost",pool={"ghost","ghost","wraith"},captain="prophet",base=3,extra=2,ice=0}
}
Run.config={hearts=3,revive=4,reward=350,rest=40,level=18,hp=100,warning=2,start=10,reinforce=4,prepare=12,duration=180,interval=12,minInterval=8,cap=64,safeRadius=880}
function Run.hearts(s,id) return s.lives[id] or Run.config.hearts end
function Run.new()
 return {phase="prepare",round=1,lives={},waiting={},dead={}}
end
function Run.down(s,id,t)
 if s.dead[id] then return end
 s.dead[id]=true
 if Run.hearts(s,id)>0 then
  s.lives[id]=Run.hearts(s,id)-1
  s.waiting[id]=t+Run.config.revive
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
 else s.phase="rest" s.untilTime=t+Run.config.rest end
end
function Run.test()
 local s=Run.new()
 for id=0,3 do Run.down(s,id,0) Run.down(s,id,1) end
 assert(Run.hearts(s,3)==Run.config.hearts-1 and s.waiting[3] and not Run.wipe(s,0))
 for i=1,Run.config.hearts do Run.up(s,0) Run.down(s,0,i*6) end
 assert(not s.waiting[0] and s.waiting[1] and Run.hearts(s,0)==0)
 s=Run.new() Run.advance(s,10)
 assert(s.round==2 and s.phase=="rest" and s.untilTime==10+Run.config.rest)
 Run.advance(s,21) assert(s.phase=="won")
end
return Run
