const assert=require("node:assert/strict"),fs=require("fs"),{map}=require("./vpk.cjs")
const get=k=>fs.readFileSync(__dirname+"/game/dota_addons/winter_coop/scripts/vscripts/winter/"+k+".lua","utf8")
const cfg=get("more_cfg"),earth=get("earth_spirit")
const c=Object.fromEntries([...cfg.match(/earth=\{([^}]+)/)[1].matchAll(/(\w+)=([.\d]+)/g)].map(([,k,v])=>[k,+v]))
for(const [,p] of get("roster").matchAll(/X\.(?:fx|models)\.\w+[89]="([^"]+)"/g))assert(map.has(p+"_c"),p)
assert(earth.includes("b.finish=b.finish+C.extra")&&earth.includes("n>C.release")&&earth.includes("b.contacts[c]=true"))
// Independent reference calculations, no engine simulation.
let end=c.time,active=new Set
function step(k,d){if(d>c.release)active.delete(k);if(d<=c.contact&&!active.has(k)){active.add(k);end+=c.extra}}
for(let i=0;i<100;i++)step(1,100)
assert.equal(end,12)
step(1,110);step(1,99);assert.equal(end,12)
step(2,100);step(1,150);step(1,90);assert.equal(end,16)
for(let i=0;i<100;i++){step(1,160);step(1,90)}
assert.equal(end,216)
for(let i=0;i<=90;i++){
 const x=Math.cos(i*Math.PI/180),y=Math.sin(i*Math.PI/180)
 assert(Math.abs(Math.hypot(1-2*x*x,-2*x*y)-1)<1e-8)
 assert(Math.abs(Math.hypot(1-x*x,-x*y,x*x,x*y)*(1-c.loss)-.75)<1e-8)
}
for(const k of ["chen","faceless_void","earth_spirit","bane"])assert(get("roster").includes('require("winter.'+k+'")(R)'))
assert(get("second").includes("bane=4"))
console.log("Resources, registrations, contact hysteresis and reference reflection math OK")
