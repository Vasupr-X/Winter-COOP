const fs=require('fs');process.chdir(__dirname);
let b=fs.readFileSync('build.cjs','utf8');
let e=fs.readFileSync('entities.dmx','utf8').replace(/\r/g,'').split('\n');
let globalLight=e.slice(2103,2171).join('\n').trim().slice(0,-1);
let env=e.slice(2622,2732).join('\n').trim().replace('"int" "21"','"int" "3"').replace('112 137 219','154 176 238').replace('84 183 247','129 163 225').replace('0 128 16','0 0 256');
let bounds=env.slice(0,env.indexOf('"classname"'))+'"classname" "string" "world_bounds"\n"min" "string" "-6200 -6200 0"\n"max" "string" "6200 6200 0"\n}\n"hitNormal" "vector3" "0 0 1"\n"isProceduralEntity" "bool" "0"\n}';
bounds=bounds.replace('"int" "3"','"int" "4"').replace(/0xb619be9d816c45b9/,'0x4').replace(/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}/g,()=>require("crypto").randomUUID());
for(const s of [globalLight,env,bounds])console.log(s.slice(0,20),s.slice(-15));
b=b.replace('let result=',"all.push(..."+JSON.stringify([globalLight,env,bounds])+");\nlet result=")
.replace(/ for\(let j=0;j<8;j\+\+\)slab.*/, ` slab(-244,244,1000,1512,-15,128,pave,-244,244,5);
 for(let j=0;j<8;j++)for(let x of [-332,244])slab(x,x+88,1000+j*64,1064+j*64,-3,128-j*16,j%2?trim:pave);`)
.replace('1384,3910','1512,3910')
.replace(/ for\(let j=0;j<6;j\+\+\)slab.*/, ` slab(-624,624,4650,5034,-125,4,pave,-624,624,-96);
 for(let j=0;j<6;j++)for(let x of [-1280,624])slab(x,x+656,4650+j*64,4714+j*64,-96,-12-j*16,j%2?trim:pave);
 for(let x of [-1280,997])slab(x,x+283,5050,5900,-96,-91,snow);
 for(let x of [-1200,792])slab(x,x+408,4040,4649,4,9,snow);
 `)
.replace('11,16,ice','11,16,snow').replace('j===4||','j>=3||').replace('0,16+j*16','0,9+j*9');
fs.writeFileSync('final.cjs',b)
