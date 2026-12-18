from pathlib import Path
f=Path('work/raid13/game/dota_addons/raid_stage/scripts/vscripts/addon_game_mode.lua')
s=f.read_text(encoding="utf8").replace('0.13.0','0.13.qa').replace(' g:SetDaynightCycleDisabled(true)',' g:SetCustomGameForceHero("npc_dota_hero_pudge")\n g:SetDaynightCycleDisabled(true)')
s=s.replace(' started=true stats()', ''' started=true stats()
 hero:SetBaseMoveSpeed(495)
 GameRules:GetGameModeEntity():SetContextThink("qa",function()
  if not sites[1].link then return 0.3 end
  player.phase="fight" completeRoom()
  hero:MoveToPosition(along(1,1300,0))
 end,1)''')
s=s.replace('if Stage.begin(player,t) then','''if Stage.begin(player,t) then
   if player.room==4 then print("[Raid] WALK COMPLETE") return nil end
   completeRoom()
   hero:MoveToPosition(along(player.room,1300,0))
   return 0.1''').replace('   return 0.1\n   revision=revision+1 player.seconds=nil startFight()', '   return 0.1')
s=s.replace('  if progress>=2970','''  if progress>1850 and not player["passed"..i] then
   player["passed"..i]=true
   stats()
   hero:MoveToPosition(along(i,3100,0))
  end
  if progress>=2970''').replace('  interaction(x,t)','  if player.phase~="corridor" then interaction(x,t) end')
Path('work/qa13.lua').write_text(s,encoding='utf8')
