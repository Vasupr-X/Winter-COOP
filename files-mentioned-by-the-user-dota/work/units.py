import sys,pathlib
units=[
('pack','courier/greevil/greevil',1.25,145,12,270,120),
('blue','courier/greevil/greevil',1.4,120,14,230,525),
('trick','courier/greevil/greevil',1.1,100,10,295,390),
('leader','courier/gold_mega_greevil/gold_mega_greevil',2,1750,40,245,170),
('brute','creeps/neutral_creeps/n_creep_ogre_lrg/n_creep_ogre_lrg',2,3000,0,165,150),
('healer','creeps/neutral_creeps/n_creep_ogre_med/n_creep_ogre_med',1,240,0,220,100)]
s='"DOTAUnits"\n{\n "Version" "1"\n'
for k,m,scale,hp,atk,speed,r in units:
 cap='NO_ATTACK' if not atk else 'RANGED_ATTACK' if r>200 else 'MELEE_ATTACK'
 fields=dict(BaseClass='npc_dota_creature',Model='models/'+m+'.vmdl',ModelScale=scale,Level=3,StatusHealth=hp,StatusHealthRegen=0,StatusMana=0,MovementCapabilities='DOTA_UNIT_CAP_MOVE_GROUND',MovementSpeed=speed,AttackCapabilities='DOTA_UNIT_CAP_'+cap,AttackRange=r,AttackDamageMin=atk,AttackDamageMax=atk+2,AttackRate=1.6,AttackAnimationPoint=0.3,AttackAcquisitionRange=1100,ProjectileModel='particles/base_attacks/ranged_badguy.vpcf',ProjectileSpeed=900,BoundsHullName='DOTA_HULL_SIZE_SMALL',VisionDaytimeRange=1700,VisionNighttimeRange=1700,BountyXP=0,BountyGoldMin=0,BountyGoldMax=0,ConsideredHero=int(k=='leader'),IsBossCreature=int(k=='brute'),CombatClassAttack='DOTA_COMBAT_CLASS_ATTACK_HERO',CombatClassDefend='DOTA_COMBAT_CLASS_DEFEND_HERO')
 s+=' "npc_raid_'+k+'"\n {\n'+''.join(f'  "{key}" "{val}"\n' for key,val in fields.items())+' }\n'
pathlib.Path(sys.argv[1]).write_text(s+'}\n')
