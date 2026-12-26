const fs=require('fs'),{randomUUID:uid}=require('crypto');
const cliArgs=process.argv.slice(2);
let profileName=process.env.WC_MAP_PROFILE||'inner_5280';
let outputArg=null;
for(const arg of cliArgs){
 if(arg.startsWith('--profile='))profileName=arg.slice('--profile='.length);
 else if(!outputArg)outputArg=arg;
}
const PROFILES={
 inner_5280:{courtHalf:2880,shift:-120,uvSpan:12288,etGridHalf:5,etTileSize:480,worldBoundsHalf:6144},
 current_6000:{courtHalf:3000,shift:0,uvSpan:12288,etGridHalf:2,etTileSize:480,worldBoundsHalf:6200},
 enlarged_9000:{courtHalf:4500,shift:1500,uvSpan:16384,etGridHalf:3,etTileSize:1216,worldBoundsHalf:7800},
};
const P=PROFILES[profileName];
if(!P)throw Error('Unknown WC_MAP_PROFILE: '+profileName);
const S=P.shift;
const output = outputArg ? require('path').resolve(outputArg) : require('path').join(__dirname, '../content/dota_addons/winter_coop/maps/winter_coliseum.vmap');
process.chdir(__dirname);
const read = name => fs.readFileSync(name, "utf8").trimEnd();
const base = read("mesh.txt");
const all = [];
let idx = 10;
let mats=fs.readFileSync('mats.txt','utf8');
let ang=0,k=Math.SQRT2-1;
function xy(x,y){return [x*Math.cos(ang)-y*Math.sin(ang),x*Math.sin(ang)+y*Math.cos(ang)]}
let snow='mod_radiant_snow_default_001',pave='stone_path001_winter',ice='mod_riverbed_ice_000',rock='mod_dire_temple_000_nowalk',rim='mod_dire_rockwall_000',trim='mod_radiant_temple_001b',tile='stone_path008_winter';
const abyssMat=process.env.WC_ABYSS_MAT||'materials/models/solids/black.vmat';
if(!abyssMat.startsWith('materials/wc_frost/')&&!mats.includes(abyssMat))throw Error(abyssMat);
function abyssSlab(x0,x1,y0,y1,z,h){
 slab(x0,x1,y0,y1,z,h,rock,x0,x1,h,true);
 all[all.length-1]=all[all.length-1].replace('materials/blends/'+rock+'.vmat',abyssMat);
}
function slab(x0,x1,y0,y1,z,h,mat,b=x0,c=x1,top=h,support=false){
if(!support && mat!==rock && h-z>2) slab(x0,x1,y0,y1,z,h-1,mat===rim?snow:mat,b,c,top-1,true);
let m='materials/blends/'+mat+'.vmat';if(!mats.includes(m))throw Error(m);
let p=[[x0,y0,h],[x1,y0,h],[b,y1,top],[x1,y0,z],[b,y1,z],[c,y1,z],[c,y1,top],[x0,y0,z]];
let mid=[(x0+x1+b+c)/4,(y0+y1)/2,z/2+(h+top)/4],o=[...xy(...mid),mid[2]],f=n=>+n.toFixed(3);
let pos=p.map(q=>'"'+q.map((v,i)=>f(v-mid[i])).join(' ')+'"');
let uv=[0,1,1,6,6,2,1,3,4,5,5,3,3,7,6,5,4,7,0,7,0,2,2,4].map((n,i)=>{
let [x,y,t]=p[n],a=[5,0,3,0,4,0,5,3,4,1,3,1,5,1,3,4,1,2,2,5,0,2,4,2][i],s=mat===snow?600:384;
if(!support && a===0){
 const [wx,wy]=xy(x,y);
 return '"'+(.5+wx/P.uvSpan).toFixed(7)+' '+(.5-wy/P.uvSpan).toFixed(7)+'"'
}
return '"'+f((a===2||a===3?y:x)/s)+' '+f(-(a<2?y:t)/s)+'"'});
const arr=(s,t,v)=>s.replace(new RegExp('"data" "'+t+'_array"\\s*\\[[^\\]]+\\]'),'"data" "'+t+'_array" [ '+v.join(', ')+' ]');
let a=base.replace(/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}/g,()=>uid()).replace(/"origin" "vector3" ".*"/,'"origin" "vector3" "'+o.map(f).join(' ')+'"').replace('"angles" "qangle" "0 0 0"','"angles" "qangle" "0 '+f(ang*180/Math.PI)+' 0"').replace('"nodeID" "int" "6"','"nodeID" "int" "'+idx+++'"').replace(/0xd0fb367e764e6fd2/g,'0x'+idx.toString(16)).replace('materials/dev/reflectivity_30.vmat',m);
// Face zero is the upper surface. Leave vertical masonry intact.
if(!support && mat!==rock){
 a=a.replace('"'+m+'"','"'+m+'", "materials/wc_frost/court.vmat"')
    .replace(/("materialindex:0"[\s\S]*?"int_array"\s*\[\s*)"0"/,'$1"1"')
}
all.push(arr(arr(a,'vector3',pos),'vector2',uv))
}
function oct(r,z,h,m){let t=r*k;slab(-r,r,-t,t,z,h,m);slab(-t,t,-r,-t,z,h,m,-r,r);slab(-r,r,t,r,z,h,m,-t,t)}
// Flat combat bowl. The four trapezoids share diagonal edges on the slopes.
// slab() keeps the original walkable backing one unit below every finish.
// ET floor: permanent world geometry stops at the aperture. Each visible
// tile is a named Hammer brush with the same world-space UV as the court.
function court(){
 const C=P.courtHalf,G=P.etGridHalf,T=P.etTileSize,H=T/2,A=(2*G+1)*H,W=A+64;
 // Top surface stays court.vmat (face 0); vertical chasm rim (-128..-288) uses dark rockwall instead of white snow.
 // Preserves exact aaa4666 snow-nav-backing (slab(): mat===rim?snow:mat).
 // inner_5280: C=2880, A=2640 (11x11 x 480u = 5280x5280 destructible floor), indestructible rim = 240u per side.
 // enlarged_9000: C=4500, A=4256 (7x7 x 1216u = 8512x8512 destructible floor), indestructible rim = 244u per side.
 for(const [a,b,c,d] of [[-C,-A,-C,C],[A,C,-C,C],[-A,A,-C,-A],[-A,A,A,C]])
  slab(a,b,c,d,-288,-128,rim);
 // Preserve gridnav independently of moving render geometry.
 slab(-A,A,-A,A,-131,-129,snow,-A,A,-129,true);
 all[all.length-1]=all[all.length-1].replace('materials/blends/'+snow+'.vmat','materials/tools/dota_nav_walkable.vmat');
 // Deep black abyss shaft (-288..-2048, 1920u below -128) strictly outside [-A,A] so all et_tile_* drop freely.
 for(const [a,b,c,d] of [[-W,-A,-W,W],[A,W,-W,W],[-A,A,-W,-A],[-A,A,A,W]])
  abyssSlab(a,b,c,d,-2048,-288);
 abyssSlab(-W,W,-W,W,-2112,-2048);
 const template=read('global-light.txt');
 for(let i=-G;i<=G;i++) for(let j=-G;j<=G;j++){
  const x=i*T,y=j*T,name='et_tile_'+i+'_'+j;
  slab(x-H,x+H,y-H,y+H,-208,-128,pave);
  const mesh=all.pop();all.pop(); // discard duplicate navigation backing
  const ent=template.replace(/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}/g,()=>uid())
   .replace(/"origin" "vector3" ".*"/,'"origin" "vector3" "'+[x,y,-168].join(' ')+'"')
   .replace(/"angles" "qangle" ".*"/,'"angles" "qangle" "0 0 0"')
   .replace(/"nodeID" "int" ".*"/,'"nodeID" "int" "'+idx+++'"')
   .replace(/"referenceID" "uint64" ".*"/,'"referenceID" "uint64" "0x'+idx.toString(16)+'"')
   .replace(/"classname"[\s\S]*?"vscripts" "string" ""[\s\S]*?\n\s*}/,
    '"classname" "string" "func_brush"\n"targetname" "string" "'+name+'"\n"Solidity" "string" "1"\n"ScriptedMovement" "string" "1"\n"StartDisabled" "string" "0"\n"disableshadows" "string" "1"\n"rendermode" "string" "0"\n"rendercolor" "string" "255 255 255"\n"renderamt" "string" "255"\n}')
   .replace(/("children" "element_array"\s*\[)\s*\]/,'$1\n'+mesh+'\n]');
  all.push(ent);
 }
}
court();
for(let i=0;i<8;i+=2){
 ang=i*Math.PI/4;
 slab(-P.courtHalf,P.courtHalf,P.courtHalf,3800+S,-320,-128,pave,-(3800+S),3800+S,0);
 slab(-(3800+S),3800+S,3800+S,4000+S,-200,0,snow,-(4000+S),4000+S);
 const doorway=i===4?1280:1000;
 for(const side of [-1,1]){
  const wing=(x0,x1,y0,y1,z,h,m)=>slab(side<0?-x1:x0,side<0?-x0:x1,y0,y1,z,h,m);
  const a=side<0?-(4000+S):doorway,b=side<0?-doorway:4000+S;
  slab(a,b,4000+S,5000+S,-200,0,snow,side<0?-(5000+S):a,side<0?b:5000+S);
  wing(doorway,5144+S,5000+S,5288+S,-200,480,rock);
  wing(doorway,5144+S,4992+S,5297+S,480,512,snow);
  for(let x=doorway+240;x<4900+S;x+=520){
   wing(x-70,x+70,4940+S,5130+S,0,560,rock);
   wing(x-86,x+86,4924+S,5146+S,560,583,snow);
  }
  wing(560,doorway,3980+S,4210+S,-180,340,rock);
  wing(560,doorway,3980+S,4210+S,340,361,snow);
 }
 let start=i===4,w=start?1280:1000,end=(start?5900:5560)+S;
 if(i===0){for(let j=0;j<4;j++)slab(-535+j*35,535-j*35,4680+S+j*50,5460+S-j*25,0,9+j*9,j%2?trim:tile)};slab(-w,w,4000+S,end,-200,start?-96:0,pave);
 if(start){
 slab(-w,w,4000+S,4650+S,-108,4,tile);
 for(let j=0;j<6;j++)slab(-1280,1280,4650+S+j*64,4714+S+j*64,-120,-10-j*14,pave);
 for(let x of [-1280,997])slab(x,x+283,5050+S,end,-96,-91,snow);
 for(let x of [-1200,792])slab(x,x+408,4040+S,4649+S,4,9,snow);
 
 for(let x of [-420,-140,140,420]){slab(x-108,x+108,4300+S,4516+S,4,11,trim);slab(x-88,x+88,4320+S,4496+S,11,16,snow)}
 }
 for(let sign of [-1,1]){let x=sign*(w+108);slab(x-108,x+108,4210+S,end,-200,340,rock);slab(x-110,x+110,4210+S,end,340,361,snow)}
 slab(-w-210,w+210,end,end+240,-200,start?150:410,rock);
 slab(-w-210,w+210,end,end+240,start?150:410,start?169:436,snow);
}
for (const name of ["global-light.txt", "dota-lighting.txt"]) all.push(read(name));
all.push(read("world-bounds.txt")
 .replace(/"min" "string" ".*"/, '"min" "string" "-'+P.worldBoundsHalf+' -'+P.worldBoundsHalf+' 0"')
 .replace(/"max" "string" ".*"/, '"max" "string" "'+P.worldBoundsHalf+' '+P.worldBoundsHalf+' 0"'));
const result = [read("header.txt"), all.join(",\n"), read("footer.txt")].join("\n");
fs.writeFileSync(output,result);console.log(all.length,'meshes','profile='+profileName,'et='+(2*P.etGridHalf+1)+'x'+(2*P.etGridHalf+1)+'x'+P.etTileSize)



