const fs=require('fs'),assert=require('assert/strict'),vm=require('vm'),{read,map}=require('./vpk.cjs')
const base=__dirname+'/game/dota_addons/winter_coop/',load=p=>fs.readFileSync(base+p,'utf8'),lua=n=>load('scripts/vscripts/winter/'+n+'.lua')
const C=Object.fromEntries([...lua('third_cfg').matchAll(/(\w+)=([.0-9]+)/g)].map(([,k,v])=>[k,+v]))
const B=lua('hunter'),J=lua('swordsman'),G=lua('gifts'),Z=lua('third')
const run=(expr,values)=>vm.runInNewContext(expr.replaceAll('math.','Math.').replaceAll('self:GetStackCount()','count').replace('m and m.clients or 0','clients'),{C,...values},{timeout:200})
const discount=B.match(/return (math.min\(C.discountCap.*)/)[1]
for(let i of [0,1,24,25,100])assert.equal(run(discount,{clients:i}),Math.min(i,25))
const rate=B.match(/local rate=(math.min.*)/)[1]
assert.deepEqual([1,3,36,240].map(n=>run(rate,{n})),[.5,1.5,8,8])
const speed=B.match(/Percentage\(\) return (math.min\(C.maxSpeed.*) end/)[1]
const shrink=B.match(/ModelScale\(\) return (.*) end/)[1]
assert.equal(run(speed,{count:400}),30);assert.equal(run(shrink,{count:400}),-35)
const j=read('scripts/npc/heroes/npc_dota_hero_juggernaut.txt'),b=read('scripts/npc/heroes/npc_dota_hero_bounty_hunter.txt')
assert(/"front_angle"\s+"55"/.test(j)&&/"front_damage_increase"\s*{\s*"value"\s*"12"/.test(j))
for(const [,key] of (B+J).matchAll(/GetSpecialValueFor\("(\w+)"\)/g))assert((j+b).includes('"'+key+'"'),key)
for(const [,key] of (B+J).matchAll(/"(?:DOTA_Item|Item)\.([^"]+)"/g))assert(['BagOfGold.Destroy','Cheese.Activate'].includes(key))
for(const key of ['juggernaut_duelist','wc_client'])assert(load('scripts/npc/npc_heroes_custom.txt').includes('"Ability5" "'+key+'"'))
assert(B.includes('s.hits[u]=true')&&B.includes('visited[target]=true')&&B.includes('OnProjectileThink_ExtraData'))
assert(!G.includes('m:dash()')&&!G.includes('self:pay(')&&!G.includes('self:mark('))
assert(Z.includes('DOTA_ModifyGold_AbilityGold')&&J.includes('w.wcHits[user]')&&J.includes('w:GetAbsOrigin()-user:GetAbsOrigin()'))
const change=J.match(/m.stance=(m.stance%3\+1)/)[1],m={stance:1}
assert.deepEqual([1,2,3].map(()=>m.stance=run(change,{m})),[2,3,1])
assert(J.includes("m.focus==u and -1 or 1")&&J.includes("m.reply or m.sword"))
assert(C.maxStacks===10&&C.stackDamage===5)
assert(C.dashes===4&&C.reach===900&&C.speed===1725&&C.pulse===35)
console.log('Pack 3 OK: native specials, economy limits, stance cycle, sharpness, attack and projectile guards')
