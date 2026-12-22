return {
 run={threshold=400,seconds=10,cap=950,gain=70,loss=180,recontact=1.2},
 pressure={life=3,curve={{1,50},{3,25},{5,0},{10,-25},{15,-50}}},
 waves={share=.30,damage=.60,child=.25,step=.03,
 -- range, speed, full width, fractional loss per second
 profiles={{250,950,44,2.7},{800,330,60,.18},{500,800,55,.75},{700,500,58,.28},{500,650,50,.5}},
 tiers={{50,160,"bomb"},{150,270,"fire"},{400,420,"blast"},{1000,800,"nuke"}}},
 mark={gap={.8,1.5},life={2,3},max=3,crit=400,dps=60},
 drink={weights={35,25,15,25},restore=.25,regen=.005,time=30,pull=175,speed=560},
 lich={cost=.15,leech=.12}, son={respawn=70,reaction=.45},
 silence={cd=9,localTime=1.5},air={time=16,spacing=260},
 lab=true, recoil=1, beam={life=4.5,damage=.05,width=20,overlap=.45}
}