const fs=require('fs'),assert=require('assert'),{map,read}=require('./vpk.cjs')
const a=__dirname+'/game/dota_addons/winter_coop/',w=a+'scripts/vscripts/winter/',get=p=>fs.readFileSync(p,'utf8')
let kv=get(a+'scripts/npc/npc_abilities_custom.txt'),r=get(w+'roster.lua'),n=0
for(let s of [kv,get(a+'scripts/npc/npc_items_custom.txt'),get(a+'resource/addon_russian.txt')]) assert.equal(s.split('{').length,s.split('}').length)
for(let [,p] of r.matchAll(/X.fx.\w+="([^"]+)"/g))assert(map.has(p+'_c'),p)
for(let [,p] of get(a+'scripts/npc/npc_items_custom.txt').matchAll(/"Model"\s+"([^"]+)"/g))assert(map.has(p+'_c'))
for(let [,f] of r.matchAll(/require\("winter\.(\w+)"\)\(R\)/g)){
 let s=get(w+f+'.lua')
 for(let [,key,base] of s.matchAll(/R.skill\("(\w+)","(\w+)"/g)){
  assert(kv.includes('"wc_'+key+'"'),key)
  assert(read('scripts/npc/heroes/npc_dota_hero_'+(base.startsWith('primal_')?'primal_beast':base.startsWith('earth_')?'earth_spirit':base.startsWith('faceless_')?'faceless_void':base.startsWith('faceless_')?'faceless_void':base.startsWith('earth_')?'earth_spirit':base.split('_')[0])+'.txt').includes('"'+base+'"'),base)
  n++
 }
 for(let [,k] of s.matchAll(/R.buff\([^,]+,[^,]+,"(\w+)"/g))assert(s.includes('R.mod("'+k+'"'),k)
}
console.log('Roster KV, VPK, modifiers, skills',n)
const ta=get(w+'assassin.lua'),psi=read('scripts/npc/heroes/npc_dota_hero_templar_assassin.txt')
for(let k of ['attack_spill_range','attack_spill_width','attack_spill_pct'])assert(ta.includes(k)&&psi.includes(k))
for(let k of ta.match(/local shields=\{([^}]+)\}/)[1].replaceAll('"','').split(',')){
 const hero=k.slice(0,k.lastIndexOf('_'))
 assert(['dark_seer','arc_warden','void_spirit','abaddon','ember_spirit','ogre_magi','lich','omniknight','oracle'].some(n=>k.startsWith(n+'_')&&read('scripts/npc/heroes/npc_dota_hero_'+n+'.txt').includes('"'+k+'"')),k)
}
let items=get(a+'scripts/npc/npc_items_custom.txt')
assert.equal(items.match(/"ItemCastOnPickup"\s+"1"/g).length,2)
assert(!/item_flask|item_clarity/.test(get(w+'hunter.lua')+get(w+'gifts.lua')))
let cards=get(__dirname+'/content/dota_addons/winter_coop/panorama/scripts/custom_game/winter.js').split('const cards=')[1].split('};')[0]
let rows=[...cards.matchAll(/(\w+):\[(.*?)\]/g)]
assert.equal(rows.length,20)
assert.equal(rows.reduce((sum,m)=>sum+JSON.parse('['+m[2]+']').length,0),78)
console.log("20 heroes, 78 cards, 9 shields, native Psi Blades KV and 2 pickups checked")
