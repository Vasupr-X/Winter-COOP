const fs=require('fs'),{randomUUID:uid}=require('crypto');
process.chdir(__dirname);
const src=fs.readFileSync('test.dmx','utf8').replace(/\r/g,'').split('\n');
if(!src[1868].includes('CMapMesh')||!src[2496].includes('},'))throw Error('schema');
let base=src.slice(1868,2497).join('\n').trim().slice(0,-1),all=[],idx=10;
let mats=fs.readFileSync('mats.txt','utf8');
let ang=0,k=Math.SQRT2-1;
function xy(x,y){return [x*Math.cos(ang)-y*Math.sin(ang),x*Math.sin(ang)+y*Math.cos(ang)]}
let snow='mod_radiant_snow_default_001',pave='stone_path001_winter',ice='mod_riverbed_ice_000',rock='mod_dire_temple_000_nowalk',trim='mod_radiant_temple_001b',tile='stone_path008_winter';
function slab(x0,x1,y0,y1,z,h,mat,b=x0,c=x1,top=h){
let m='materials/blends/'+mat+'.vmat';if(!mats.includes(m))throw Error(m);
let p=[[x0,y0,h],[x1,y0,h],[b,y1,top],[x1,y0,z],[b,y1,z],[c,y1,z],[c,y1,top],[x0,y0,z]];
let mid=[(x0+x1+b+c)/4,(y0+y1)/2,z/2+(h+top)/4],o=[...xy(...mid),mid[2]],f=n=>+n.toFixed(3);
let pos=p.map(q=>'"'+q.map((v,i)=>f(v-mid[i])).join(' ')+'"');
let uv=[0,1,1,6,6,2,1,3,4,5,5,3,3,7,6,5,4,7,0,7,0,2,2,4].map((n,i)=>{
let [x,y,t]=p[n],a=[5,0,3,0,4,0,5,3,4,1,3,1,5,1,3,4,1,2,2,5,0,2,4,2][i],s=mat===snow?600:384;
return '"'+f((a===2||a===3?y:x)/s)+' '+f(-(a<2?y:t)/s)+'"'});
const arr=(s,t,v)=>s.replace(new RegExp('"data" "'+t+'_array"\\s*\\[[^\\]]+\\]'),'"data" "'+t+'_array" [ '+v.join(', ')+' ]');
let a=base.replace(/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}/g,()=>uid()).replace(/"origin" "vector3" ".*"/,'"origin" "vector3" "'+o.map(f).join(' ')+'"').replace('"angles" "qangle" "0 0 0"','"angles" "qangle" "0 '+f(ang*180/Math.PI)+' 0"').replace('"nodeID" "int" "6"','"nodeID" "int" "'+idx+++'"').replace(/0xd0fb367e764e6fd2/g,'0x'+idx.toString(16)).replace('materials/dev/reflectivity_30.vmat',m);
all.push(arr(arr(a,'vector3',pos),'vector2',uv))
}
function oct(r,z,h,m){let t=r*k;slab(-r,r,-t,t,z,h,m);slab(-t,t,-r,-t,z,h,m,-r,r);slab(-r,r,t,r,z,h,m,-t,t)}
oct(4000,-160,-6,snow);oct(1360,-6,0,ice);oct(1000,0,128,pave);oct(886,128,130,tile);
for(let i=0;i<8;i++){
 ang=i*Math.PI/4;
 for(let j=0;j<5;j++){
 let t=1340+j*532,w=t*k,v=(t+532)*k,b=t+(j?0:Math.sin(i*5)*18);
 slab(-b*k,b*k,b,t+532,-5,2,j===4||((i+j)%5===0)?snow:(j%2?pave:tile),-v,v);
 }
 let edge=4000*k;
 for(let side of [-1,1]){
 let l=i%2?0:560;
 function wall(a,b,z,h,m,y=4000,depth=288){slab(side<0?-b:a,side<0?-a:b,y,y+depth,z,h,m)}
 let high=i===4?238:480;
 wall(l,edge+108,-160,high,rock);
 wall(l,edge+108,high,high+32,snow,3992,305);
 wall(l,edge+80,-8,68,trim,3960,68);
 for(let j=l+70;j<edge;j+=520){wall(j-70,j+70,0,high+80,rock,3940,190);wall(j-86,j+86,high+80,high+103,snow,3924,222)}
 }
 if(i%2)continue;
 for(let j=0;j<8;j++)slab(-332,332,1000+j*48,1048+j*48,-3,128-j*16,j%2?trim:pave);
 slab(-332,332,1384,3910,2,5,'stone_path001_vertical_winter');
 let start=i===4,w=start?1280:1000,end=start?5900:5560;
 if(i===0){for(let j=0;j<4;j++)slab(-535+j*35,535-j*35,4680+j*50,5460-j*25,0,16+j*16,j%2?trim:tile)};slab(-w,w,4000,end,-200,start?-96:0,pave);
 if(start){
 slab(-w,w,4000,4650,-96,4,tile);
 for(let j=0;j<6;j++)slab(-w,w,4650+j*52,4702+j*52,-96,-12-j*16,j%2?trim:pave)
 for(let x of [-420,-140,140,420]){slab(x-108,x+108,4300,4516,4,11,trim);slab(x-88,x+88,4320,4496,11,16,ice)}
 }
 for(let sign of [-1,1]){let x=sign*(w+108);slab(x-108,x+108,4210,end,-200,340,rock);slab(x-110,x+110,4210,end,340,361,snow)}
 slab(-w-210,w+210,end,end+240,-200,start?150:410,rock);
 slab(-w-210,w+210,end,end+240,start?150:410,start?169:436,snow);
}
let result=src[0]+'\n'+src.slice(1832,1868).join('\n')+'\n'+all.join(',\n')+'\n'+src.slice(3126).join('\n');
fs.writeFileSync('winter_coliseum.vmap',result);console.log(all.length,'meshes')

