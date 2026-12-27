return {
 run={threshold=400,seconds=10,cap=950,gain=70,loss=180,recontact=1.2},
 -- [П] Sven G4 Innate (sven_wrath_of_god) Armor <-> Attack coupling (KB §17.3.2)
 pressure={life=3,curve={{1,50},{3,25},{5,0},{10,-25},{15,-50}},neutralAttackers=5,armorPerAtkGain=0.05,maxArmorFromAtk=18,armorPerCurvePct=0.16,minArmorTotal=-8,maxArmorTotal=28,maxAtkGain=600,dmgPerArmor=1.5,maxDmgBonus=120,maxArmorInput=80,minDmgPct=-50,maxDmgPct=50},
 waves={share=.30,damage=.60,child=.25,step=.03,
 -- range, speed, full width, fractional loss per second
 profiles={{250,950,44,2.7},{800,330,60,.18},{500,800,55,.75},{700,500,58,.28},{500,650,50,.5}},
 tiers={{50,160,"bomb"},{150,270,"fire"},{400,420,"blast"},{1000,800,"nuke"}}},
 mark={gap={.8,1.5},life={2,3},max=3,crit=400,dps=60},
 drink={weights={35,25,15,25},restore=.25,regen=.005,time=30,pull=175,speed=560},
 lich={cost=.15,ultCost=.25,leech=.12}, son={respawn=70,reaction=.45},
 silence={cd=9,localTime=1.5},air={time=16,spacing=270,fallTime=0.85,stagger=0.22,skyHeight=650,skyDrift=240,bombScale=2.2},
 lab=true, recoil=1,
 beam={life=4.5,damage=.05,width=72,mergeBand=72,overlap=.40,maxMergeAngleDeg=18,minOriginSpacing=46,maxRaysPerOrigin=3,originClusterRadius=68,minFanAngleDeg=24,wallHalfWidth=55,blockSpacing=56,maxActiveWalls=12}
}