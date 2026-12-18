const fs=require("fs"),assert=require("assert/strict"),vm=require("vm"),{read,map}=require("./vpk.cjs")
const base=__dirname+"/game/dota_addons/winter_coop/",dir=base+"scripts/vscripts/winter/"
const lua=name=>fs.readFileSync(dir+name+".lua","utf8")
const cfg=lua("second_cfg")
for(const name of fs.readdirSync(dir).filter(n=>n.endsWith(".lua"))){
 const src=fs.readFileSync(dir+name,"utf8")
 for(const decl of src.matchAll(/^(\w+)\s*=\s*class\(/gm)){
  assert(!new RegExp("function\\s+"+decl[1]+"[:.]").test(src.slice(0,decl.index)),name+" defines methods before "+decl[1])
 }
}
assert(lua("second_drow").includes("modifier_wc_bite_ice=class({})"))
function param(k) {
 const m=cfg.match(new RegExp("\\b"+k+"=([.0-9]+)"))
 assert(m,k)
 return +m[1]
}
const heroes=cfg.match(/heroes=\{([^}]*)/)[1].replaceAll('"','').split(',')
assert.equal(new Set(heroes).size,4)
for(const name of heroes){
 const kv=read('scripts/npc/heroes/npc_dota_hero_'+name+'.txt')
 assert(+kv.match(/"AttackRange"\s+"(\d+)"/)[1]>=400,name)
}
const partner=lua("partners")
assert(!/CreateHeroForPlayer|AddBot|A\.units|s\.lives|A\.foes|G\.attach|:MoveToTargetToAttack/.test(partner))
assert(partner.includes("u:PerformAttack") && partner.includes("u:RespawnHero") && partner.includes("u:MoveToPosition(s.home)"))
const xy=partner.match(/GetGroundPosition\(A.center\+Vector\(([^\n]*),0\)/)[1]
const run=(s,c)=>vm.runInNewContext(s.replaceAll(" and "," ? ").replaceAll(" or "," : ").replaceAll("math.","Math."),c,{timeout:100})
const home=Array.from({length:4},(_,j)=>xy.split(",").map(s=>run(s,{i:j+1,C:{offset:param("offset")}})))
assert.equal(new Set(home.map(x=>x.join(','))).size,4)
assert(home.every(pos=>pos.every(x=>Math.abs(x)<1000)))
assert(lua("second_drow").includes("v.at>X.now() and M.crit or 0"))
assert(lua("complex_cfg").includes("crit=400"))
const dmg=lua("second_drow").match(/s.extra=(.+)/)[1].replace('o:GetSpecialValueFor("wave_count")','waves').replace('o:GetSpecialValueFor("arrow_damage_pct")','pct')
assert.equal(run(dmg,{base:100,waves:3,pct:140}),420)
assert(lua("second_drow").includes("s.seen[u]=true") && !lua("second_drow").includes("PerformAttack"))
assert(lua("second_drow").includes('point_simple_obstruction')&&lua("second_drow").includes("X.remove(b)"))
assert.equal(param("slots"),4)
assert(param("digest")>=30&&param("digest")<=40)
assert(param("spread")>=5&&param("spread")<=10)
for(const key of ['GetSpecialValueFor("jumps")','wc_jump','wc_exit','s.left=s.left-1'])assert(lua("second_lich").includes(key))
const nativeLich=read('scripts/npc/heroes/npc_dota_hero_lich.txt')
assert(/"jumps"\s+"10 10 10"/.test(nativeLich))
assert.equal(+cfg.match(/ice=\d+,regen=(\d+)/)[1]*param('ice'),25)
assert.equal(param('interval'),2.75)
assert.equal(param('cloud'),4.5)
assert.equal(param('infected'),10)
assert.equal(param('duration'),10)
assert(lua("second_drow").includes('SetBaseAttackTime(m.normalBAT*C.interval)'))
assert(lua("second_drow").includes('SetBaseAttackTime(m.normalBAT)'))
assert(partner.includes("u:SetMaxHealth(20000)")&&partner.includes('not v.wcPractice'))
const roll='particles/units/heroes/hero_tusk/tusk_snowball.vpcf_c'
assert(read(roll).includes('models/particle/snowball.vmdl'))
for(const name of ['pudge','lycan','lich','tusk','winter_wyvern','drowranger','troll_warlord','crystalmaiden'])assert(map.has('soundevents/game_sounds_heroes/game_sounds_'+name+'.vsndevts_c'))
const ui=fs.readFileSync(base+'panorama/scripts/custom_game/winter.vjs_c')
for(const k of ['pudge','lycan','lich','status'])assert(ui.includes(k),k)
console.log("OK partners",heroes,home,"Drow bonus and damage formula, orbit controls, gift settings, Tusk model and compiled HUD")

