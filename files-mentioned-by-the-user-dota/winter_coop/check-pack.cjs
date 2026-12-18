const fs=require('fs'),assert=require('assert/strict'),{map,read}=require('./vpk.cjs')
const base=__dirname+'/game/dota_addons/winter_coop/',dir=base+'scripts/vscripts/winter/'
const get=p=>fs.readFileSync(p,'utf8')
const all=fs.readdirSync(dir).filter(p=>p.startsWith('pack')||p.startsWith('second')||['partners.lua','third.lua','hunter.lua','swordsman.lua'].includes(p)).map(p=>get(dir+p)).join('\n')
const fx=Object.fromEntries([...get(dir+'pack_common.lua').split('for k,path')[0].matchAll(/(\w+)="([^"]+\/[^"]+)"/g)].map(([,k,v])=>[k,(v.startsWith('particles/')?'':'particles/units/heroes/hero_')+v+'.vpcf_c']))
for (const [,k,path] of get(dir+"second.lua").split("for k,path")[0].matchAll(/(\w+)="([^"]+\/[^"]+)"/g))fx[k]='particles/units/heroes/hero_'+path+'.vpcf_c'
for (const [,k,path] of get(dir+"third.lua").split("for k,path")[0].matchAll(/(\w+)="([^"]+\/[^"]+)"/g))fx[k]='particles/units/heroes/hero_'+path+'.vpcf_c'
for(const [,k,p] of get(dir+"roster.lua").matchAll(/X\.fx\.(\w+)="([^"]+)"/g))fx[k]=p+"_c"
const resources=[...Object.values(fx),...[...all.matchAll(/"(models\/[^"]+\.vmdl)"/g)].map(m=>m[1]+'_c')]
for(let p of resources)assert(map.has(p),p)
for(let [,k] of all.matchAll(/X\.(?:particle|pop)\("([^"]+)"/g))assert(fx[k],k)
const dll=fs.readFileSync('D:/SteamLibrary/steamapps/common/dota 2 beta/game/dota/bin/win64/server.dll','latin1')
const sounds=new Set([...all.matchAll(/"(Hero_[^"]+)"/g)].map(m=>m[1]))
for(const k of sounds)assert(dll.includes(k)||['sven','techies','primal_beast'].some(h=>read('soundevents/game_sounds_heroes/game_sounds_'+h+'.vsndevts_c').includes(k)),k)
console.log('VPK resources',resources.length,'sound references',sounds.size)
const kv=get(base+'scripts/npc/npc_abilities_custom.txt').replace(/^.*"ScriptFile" "wc_roster".*$/gm,''),loc=get(base+'resource/addon_russian.txt')
let count=0
for(const [,id,k] of kv.matchAll(/"(wc_\w+)"\s*\{[^}]*?"AbilityTextureName" "(\w+)"/g)){
 const hero=k.startsWith('bounty_')?'bounty_hunter':k.startsWith('primal')?'primal_beast':k.startsWith('drow_')?'drow_ranger':k.split('_')[0]
 assert(read('scripts/npc/heroes/npc_dota_hero_'+hero+'.txt').includes('"'+k+'"'),k)
 assert(loc.includes(id+'_Description'),k)
 assert(all.includes('"'+id+'"') || all.includes('"'+k+'"'),id)
 count++
}
assert.equal(count,19)
for(const v of [kv,loc,get(base+'scripts/npc/npc_units_custom.txt')])assert.equal(v.split('{').length,v.split('}').length)
console.log("19 custom ability definitions and Russian descriptions")
const client=get(__dirname+'/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js')
let active=1;const points=[],removed=[]
const events={},sent=[],queue=[],panel={SetHasClass(){},SetPanelEvent(){}}
const $=()=>panel
$.Schedule=(_,f)=>queue.push(f)
require("vm").runInNewContext(client,{$,Particles:{
 CreateParticle:()=>points.length, SetParticleControl:(i,c,p)=>{if(!c)points[i]=p},
 DestroyParticleEffect:i=>removed.push(i), ReleaseParticleIndex:()=>{}
},Abilities:{GetLocalPlayerActiveAbility:()=>active,GetAbilityName:()=>"wc_primal_beast_rock_throw"},
Players:{GetPlayerHeroEntity:()=>1,GetLocalPlayer:()=>0},Entities:{GetAbsOrigin:()=>[0,0,0]},ParticleAttachment_t:{PATTACH_WORLDORIGIN:0},GameUI:{GetCursorPosition:()=>[1,2],GetScreenWorldPosition:()=>[333,-777,0]},GameEvents:{Subscribe:(k,f)=>events[k]=f,SendCustomGameEventToServer:(k,e)=>sent.push([k,e.token,e.x,e.y])}})
events.wc_aim({active:1,token:'a'})
queue.shift()()
events.wc_aim({active:0,token:'a'})
queue.shift()()
assert.equal(sent.length,2)
assert.deepEqual(sent[0],['wc_cursor','a',333,-777])
console.log('cursor start/update/stop OK')

const cfg=get(dir+'pack_config.lua')
function val(name){
 const m=cfg.match(new RegExp('\\b'+name+'=([.0-9]+)'))
 assert(m,name);return Number(m[1])
}
const fan={minRange:val("minRange"),fan:val("fan"),spacing:val("spacing"),range:+cfg.match(/spacing=\d+,range=(\d+)/)[1]}
events.winter_gifts({hero:"primal_beast",flags:"1111",fan})
assert.equal(points.length,6)
const r=Math.hypot(333,777)
points.forEach(([x,y],i)=>{
 assert(Math.abs(Math.hypot(x,y)-r)<.01)
 assert(Math.abs(Math.atan2(y,x)-Math.atan2(-777,333)-(i-2.5)*Math.min(Math.PI/10,220/r))<.001)
})
active=-1;queue.shift()()
assert.equal(removed.length,6)
console.log("Six preview positions and cleanup OK")
const wave=get(dir+'pack_sven.lua').match(/function S\.inWave\([^)]*\)\s+return ([^\n]+)/)[1]
const vm=require('vm')
function expr(s,obj){
 assert(/^[a-zA-Z0-9 .+\-*/()><=]+$/.test(s))
 return vm.runInNewContext(s.replaceAll(' and ',' && '),obj)
}
for(const [along,lateral,expected] of [[140,0,true],[380,180,true],[620,0,true],[860,0,true],[-20,0,false],[900,186,false],[1101,0,false]]){
 const dist=Math.min(val('length'), Math.ceil(along/(val('speed')*.025))*val('speed')*.025)
 const last=Math.max(0,dist-val('speed')*.025)
 assert.equal(expr(wave,{along,lateral,last,dist,C:{width:val('width')}}),expected)
}
const pulse=get(dir+'pack_tech.lua').match(/function B.radius\(i,base\) return (.+) end/)[1]
assert.deepEqual(Array.from({length:val('pulses')},(_,j)=>expr(pulse,{base:400,i:j+1,C:{first:val('first'),growth:val('growth')}})),[300,500,700,900,1100,1300,1500])
const jump=get(dir+'pack_tech.lua').match(/return math.ceil\(\(C.maximum[^\n]+/)[0]
assert.equal(jump.match(/C.fraction/g).length,2)
assert.equal(Math.floor(1/val('fraction')),10)
assert.equal(val('hits')*val('bonus'),192)
assert.equal(val('mana')*110,55)
assert.equal(val('chance'),20)
const compiled=fs.readFileSync(base+'panorama/scripts/custom_game/winter.vjs_c')
assert(compiled.includes('wc_cursor') && compiled.includes('wc_aim'))
console.log('Wave boundaries, pulse growth, config and compiled event names OK')
const tech=get(dir+'pack_tech.lua'),ward=get(dir+'wardrobe.lua')
const native=read('scripts/npc/heroes/npc_dota_hero_techies.txt')
assert(native.includes('remote mines are sticky bombs now'))
const model=read('scripts/npc/npc_units.txt').match(/"npc_dota_techies_remote_mine"\s*\{[\s\S]*?"Model"\s+"([^"]+)"/)[1]
assert(all.includes(model)&&get(base+'scripts/npc/npc_units_custom.txt').includes(model))
assert(tech.includes('C.pulses*gap'))
assert.equal(val('gap')*val('pulses'),12.25)
assert.equal(val('fuse'),.65);assert.equal(val('bombRadius'),260)
assert(tech.includes('GetGroundPosition(b.center or b.pos,h)'))
assert.equal(val('fraction'),.1)
for(const [,path] of ward.matchAll(/"(models\/[^"]+\.vmdl)"/g))assert(map.has(path+'_c'),path)
for(const part of ['weapon','quiver','armor','haircowl'])assert(map.has('models/heroes/drow/drow_'+part+'.vmdl_c'))
for(const [,hero] of get(base+'scripts/npc/herolist.txt').matchAll(/npc_dota_hero_(\w+)/g)){
 if(['chen','faceless_void','earth_spirit','bane'].includes(hero)){assert(map.has('models/heroes/'+hero+'/'+hero+'.vmdl_c'),hero);continue}
 assert(ward.includes(hero+'={'),hero)
 assert(ward.includes(hero+'="models/heroes/'),hero)
}
assert(!ward.includes('back_refit')&&!ward.includes('k~="drow_ranger"'))
assert(!get(dir+'gifts.lua').includes('modifier_item_ultimate_scepter_consumed'))
assert(get(dir+'pack.lua').includes('techies={"techies_sticky_bomb","techies_reactive_tazer","techies_suicide"}'))
console.log('Native Sticky Bomb, fuse, Tazer timings, 10% cost, 16 outfit lists and costume resources OK')
