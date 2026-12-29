-- Alpha tuning only
return {
 partners={heroes={"sniper","lina","windrunner","shadow_shaman"},health=9000,offset=430,revive=5,tolerance=58},
 pudge={flightLimit=3,pull=1750,impact=290,push=330,time=.38,bonus=105,cone=.22,stop=95,
  cloud=6.0,space=100,radius=210,tick=.2,slow=24,dps={45,70,95,120},overlap=1,
  slots=4,digest=35,regen=14,str=3},
 lycan={manual=true,trigger=5,spread=8,duration=10,infected=10,damage=65,cooldown=10,immune=3,heal=.4,search=1800,
  vampiricMarkPct=.10,vampiricMarkDuration=1.5, -- [П] KB §17.3.4
  rageRetargetInterval=2.8,rageCloseRange=650,rageMoveOrderGap=.35,rageEnemyOrderGap=.45,rageAllyHitLeeway=135,
  pounce={
   minRange=280,maxRange=760,cooldown=4.0,wolfCooldown=4.5,
   speed=1150,minTime=.22,maxTime=.60,arcHeight=145,wolfArcHeight=115,
   landingOffset=95,landingHitRadius=215,
   bonusAttackPct=.75,bonusStrMult=1.0,wolfDamageRatio=.55,wolfStrRatio=.35,
   rushAsBonus=60,rushDuration=2.5,
   wolfAssistRange=900,orderThrottle=.40,
   pounceSound="Hero_Lycan.PreAttack", -- [П] UNVERIFIED_VPK
  }},
 lich={distance=950,speed=960,radius=185,damage=180,push=250,allowCaptain=true,aim=6,pushTime=.35,pushHeight=85,
  ice=5,regen=5,stun=1.6,orbit=155,rotation=3,range=900,resist=35,
  slow=65,invulnerable=false,repeatMana=0},
 drow_ranger={stacks=3,life=6,freeze=3.0,wallTime=4,segments=17,spacing=60,wallDistance=760,damage=75,
  stepRate=.03,interval=2.75,range=2600,ratio=.9,cap=90,
  slideDuration=2.5,slideBonusSpeed=150,slideTrailGap=.18,slideTrailCap=6,
  snowBaseScale=.45,snowBaseZ=43,snowMidScale=.35,snowMidZ=105,snowmanScale=.95,snowmanZ=0,
  iceWallZ=-140,iceWallZJitter=8,iceWallScale=1.48,iceWallScaleJitter=.08,iceWallWingCount=3,
  bossShatterDmg=90, -- [П] bonus shatter damage when stack 3 pops on a CC-immune boss
  hypothermia={bonusDmgPerStack=22,stackDuration=7,regenReductionPct=13,burstRadius=650,burstDmgPerStack=70,burstSlowPct=40,burstSlowDuration=2,maxStacks=7}}
}
