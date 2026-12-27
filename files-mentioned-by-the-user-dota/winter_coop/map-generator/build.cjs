const fs=require('fs'),{randomUUID:uid}=require('crypto');
const cliArgs=process.argv.slice(2);
let profileName=process.env.WC_MAP_PROFILE||'inner_3840';
let lightingName=(process.env.WC_LIGHTING_PRESET||'A').toUpperCase();
let outputArg=null;
for(const arg of cliArgs){
 if(arg.startsWith('--profile='))profileName=arg.slice('--profile='.length);
 else if(arg.startsWith('--lighting='))lightingName=arg.slice('--lighting='.length).toUpperCase();
 else if(!outputArg)outputArg=arg;
}
const PROFILES={
 inner_3840:{courtHalf:2160,shift:-120,uvSpan:12288,gridMin:0,gridMax:7,etTileSize:480,worldBoundsHalf:6144},
 inner_5280:{courtHalf:2880,shift:-120,uvSpan:12288,etGridHalf:5,gridMin:-5,gridMax:5,etTileSize:480,worldBoundsHalf:6144},
 current_6000:{courtHalf:3000,shift:0,uvSpan:12288,etGridHalf:2,gridMin:-2,gridMax:2,etTileSize:480,worldBoundsHalf:6200},
 enlarged_9000:{courtHalf:4500,shift:1500,uvSpan:16384,etGridHalf:3,gridMin:-3,gridMax:3,etTileSize:1216,worldBoundsHalf:7800},
};
const P=PROFILES[profileName];
if(!P)throw Error('Unknown WC_MAP_PROFILE: '+profileName);
const LIGHTING_PRESETS={
 // Preset A: Crisp Lunar Cold + Warm Holiday Contrast (default; aligned 66 330 0 directional key)
 A:{
  global:{
   angles:'66 330 0',
   ambientangles:'0 150 0',
   color:'218 228 248 0',
   ambientcolor1:'96 132 198 0',
   ambientscale1:'1.450000',
   ambientcolor2:'118 144 188 0',
   ambientcolor3:'118 144 188 0',
   ambientscale2:'0.700000',
   groundscale:'0.600000',
   specularangles:'64 315 0',
   specularpower:'18',
   specularcolor:'196 220 245 0',
   lightscale:'4.600000',
  },
  dota:{
   skybox_name:'materials/skybox/sky_winter_01up.vmat',
   skybox_tint_day:'210 225 255',
   skybox_tint_night:'160 190 240',
   light_direction_day:'66 330 0',
   light_direction_night:'66 330 0',
   ambient_direction_day:'0 150 0',
   ambient_direction_night:'0 150 0',
   specular_direction_day:'64 315 0',
   specular_direction_night:'64 315 0',
   color_day:'218 228 248 0',
   color_night:'172 198 242 0',
   light_scale_day:'4.600000',
   light_scale_night:'4.200000',
   ambient_color_day:'96 132 198 0',
   ambient_color_night:'78 106 164 0',
   ambient_scale_day:'1.450000',
   ambient_scale_night:'1.350000',
   shadow_color_day:'118 144 188 0',
   shadow_color_night:'92 114 156 0',
   shadow_secondary_color_day:'118 144 188 0',
   shadow_secondary_color_night:'92 114 156 0',
   shadow_scale_day:'0.950000',
   shadow_scale_night:'1.200000',
   shadow_ground_scale_day:'0.950000',
   shadow_ground_scale_night:'1.200000',
   specular_color_day:'168 208 232 255',
   specular_color_night:'126 172 216 255',
   fog_color_day:'110 138 176 255',
   fog_color_night:'74 102 146 255',
   fog_start_day:'2200',
   fog_start_night:'2200',
   fog_end_day:'6800',
   fog_end_night:'6800',
   fog_hight_color_day:'56 80 116',
   fog_hight_color_night:'32 54 96',
   fog_height_day:'0.000000',
   fog_height_night:'0.060000',
   preview_day_or_night:'0',
  },
 },
 // Preset B: Bright Frostivus Day
 B:{
  global:{
   angles:'66 330 0',
   ambientangles:'0 150 0',
   color:'250 242 228 0',
   ambientcolor1:'126 168 232 0',
   ambientscale1:'1.650000',
   ambientcolor2:'154 186 226 0',
   ambientcolor3:'154 186 226 0',
   ambientscale2:'0.550000',
   groundscale:'0.550000',
   specularangles:'64 315 0',
   specularpower:'14',
   specularcolor:'225 236 248 0',
   lightscale:'5.200000',
  },
  dota:{
   skybox_name:'materials/skybox/sky_winter_01up.vmat',
   skybox_tint_day:'255 255 255',
   skybox_tint_night:'215 230 250',
   light_direction_day:'66 330 0',
   light_direction_night:'66 330 0',
   ambient_direction_day:'0 150 0',
   ambient_direction_night:'0 150 0',
   specular_direction_day:'64 315 0',
   specular_direction_night:'64 315 0',
   color_day:'250 242 228 0',
   color_night:'196 214 244 0',
   light_scale_day:'5.200000',
   light_scale_night:'4.600000',
   ambient_color_day:'126 168 232 0',
   ambient_color_night:'98 134 196 0',
   ambient_scale_day:'1.650000',
   ambient_scale_night:'1.500000',
   shadow_color_day:'154 186 226 0',
   shadow_color_night:'118 148 194 0',
   shadow_secondary_color_day:'154 186 226 0',
   shadow_secondary_color_night:'118 148 194 0',
   shadow_scale_day:'0.700000',
   shadow_scale_night:'1.050000',
   shadow_ground_scale_day:'0.700000',
   shadow_ground_scale_night:'1.050000',
   specular_color_day:'192 222 242 255',
   specular_color_night:'142 184 220 255',
   fog_color_day:'178 214 242 255',
   fog_color_night:'124 163 204 255',
   fog_start_day:'2400',
   fog_start_night:'2400',
   fog_end_day:'7200',
   fog_end_night:'7200',
   fog_hight_color_day:'98 132 168',
   fog_hight_color_night:'54 96 156',
   fog_height_day:'0.000000',
   fog_height_night:'0.040000',
   preview_day_or_night:'0',
  },
 },
 // Preset C: Dusk Twilight + Aurora
 C:{
  global:{
   angles:'42 320 0',
   ambientangles:'0 140 0',
   color:'226 176 164 0',
   ambientcolor1:'94 98 168 0',
   ambientscale1:'1.400000',
   ambientcolor2:'88 86 144 0',
   ambientcolor3:'88 86 144 0',
   ambientscale2:'0.750000',
   groundscale:'0.650000',
   specularangles:'44 310 0',
   specularpower:'20',
   specularcolor:'196 184 232 0',
   lightscale:'4.100000',
  },
  dota:{
   skybox_name:'materials/skybox/sky_darkmoon_01up.vmat',
   skybox_tint_day:'195 170 255',
   skybox_tint_night:'150 130 225',
   light_direction_day:'42 320 0',
   light_direction_night:'42 320 0',
   ambient_direction_day:'0 140 0',
   ambient_direction_night:'0 140 0',
   specular_direction_day:'44 310 0',
   specular_direction_night:'44 310 0',
   color_day:'226 176 164 0',
   color_night:'148 164 228 0',
   light_scale_day:'4.100000',
   light_scale_night:'3.800000',
   ambient_color_day:'94 98 168 0',
   ambient_color_night:'68 74 142 0',
   ambient_scale_day:'1.400000',
   ambient_scale_night:'1.300000',
   shadow_color_day:'88 86 144 0',
   shadow_color_night:'64 68 122 0',
   shadow_secondary_color_day:'88 86 144 0',
   shadow_secondary_color_night:'64 68 122 0',
   shadow_scale_day:'1.150000',
   shadow_scale_night:'1.350000',
   shadow_ground_scale_day:'1.150000',
   shadow_ground_scale_night:'1.350000',
   specular_color_day:'154 146 218 255',
   specular_color_night:'108 128 204 255',
   fog_color_day:'84 78 134 255',
   fog_color_night:'52 58 112 255',
   fog_start_day:'2000',
   fog_start_night:'2000',
   fog_end_day:'6400',
   fog_end_night:'6400',
   fog_hight_color_day:'62 56 112',
   fog_hight_color_night:'38 42 96',
   fog_height_day:'0.040000',
   fog_height_night:'0.080000',
   preview_day_or_night:'1',
  },
 },
};
const LP=LIGHTING_PRESETS[lightingName];
if(!LP)throw Error('Unknown WC_LIGHTING_PRESET (expected A, B, or C): '+lightingName);
function setEntProp(text,key,val){
 const type=key==='angles'?'qangle':'string';
 const re=new RegExp('("'+key+'"\\s+"'+type+'"\\s+")[^"]*(")');
 if(!re.test(text))throw Error('Missing lighting key "'+key+'" ('+type+')');
 return text.replace(re,'$1'+val+'$2');
}
function applyLighting(text,kind){
 const map=LP[kind];
 let out=text;
 for(const [k,v] of Object.entries(map))out=setEntProp(out,k,v);
 return out;
}
const S=P.shift;
const output = outputArg ? require('path').resolve(outputArg) : require('path').join(__dirname, '../content/dota_addons/winter_coop/maps/winter_coliseum.vmap');
process.chdir(__dirname);
const read = name => fs.readFileSync(name, "utf8").trimEnd();
const base = read("mesh.txt");
const all = [];
let idx = 10;
const mats=fs.readFileSync('mats.txt','utf8');
const matSet=new Set(mats.split(/\r?\n/).map(l=>l.trim()).filter(Boolean));
let ang=0,k=Math.SQRT2-1;
function xy(x,y){return [x*Math.cos(ang)-y*Math.sin(ang),x*Math.sin(ang)+y*Math.cos(ang)]}
// HARD INVARIANT: verify_vmap_geometry.ps1 requires >= 4 single-material aaa4666 backing slabs using mod_radiant_snow_default_001.vmat.
const snowBacking='mod_radiant_snow_default_001';
// Verified Layer-0 PBR winter/colosseum materials (mesh.txt has no vertex-blend stream, so multiblend.vfx renders 100% Layer 0).
// All paths verified in mats.txt; Layer-0 metadata verified in arena_vmat_meta_s2v.json where noted.
const snow='snowstrips_blend_000';               // Layer 0 = snowstrips_directional_00 (F_NORMAL_MAP, F_PARALLAX_MAP_ON_3, F_SPECULAR, F_WORLDSPACE_UVS)
const snowDrifts='snowstrips_blend_000';         // Layer 0 = snowstrips_directional_00 (bright snow caps & contrast inlays)
const pave='mod_dire_coloseum_000';              // Layer 0 = rocky_01 cool weathered stone (F_NORMAL_MAP, F_SPECULAR, F_TINT_MASK, bump=1.5)
const darkSlate='mod_dire_winter_000';           // Layer 0 = cliff_wall002 dark winter rock (F_NORMAL_MAP, F_SPECULAR, F_WORLDSPACE_UVS, bump=1.0)
const colosseumStone='mod_dire_coloseum_000';    // Layer 0 = rocky_01 cool weathered stone (alias matching pave)
const radiantColosseum='mod_radiant_coloseum_000'; // Layer 0 = rocky_01 warmer sandstone (F_NORMAL_MAP, F_SPECULAR, F_TINT_MASK, bump=1.5)
const rock='mod_dire_temple_000_nowalk';
const rim='mod_dire_rockwall_000';               // Layer 0 = cliff_wall002 (F_NORMAL_MAP, F_SPECULAR; HARD INVARIANT on 4 rim slabs)
const trim='mod_radiant_temple_001b';            // present in mats.txt (UNVERIFIED in arena_vmat_meta_s2v.json)
const tile='stone_path008_winter';               // present in mats.txt (UNVERIFIED in arena_vmat_meta_s2v.json)
const abyssMat=process.env.WC_ABYSS_MAT||'materials/models/solids/black.vmat';
if(!abyssMat.startsWith('materials/wc_frost/')&&!matSet.has(abyssMat))throw Error(abyssMat);
for(const [kName,vMat] of Object.entries({snowBacking,snow,snowDrifts,pave,darkSlate,colosseumStone,radiantColosseum,rock,rim,trim,tile})){
 const mp='materials/blends/'+vMat+'.vmat';
 if(!matSet.has(mp))throw Error('Missing material for '+kName+': '+mp);
}
const globalLightTemplate=read('global-light.txt');
function makeEntity(origin,classname,targetname,extraProps=''){
 const props='"classname" "string" "'+classname+'"\n"targetname" "string" "'+targetname+'"'+(extraProps?'\n'+extraProps:'');
 return globalLightTemplate.replace(/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}/g,()=>uid())
  .replace(/"origin" "vector3" ".*"/,'"origin" "vector3" "'+origin.join(' ')+'"')
  .replace(/"angles" "qangle" ".*"/,'"angles" "qangle" "0 0 0"')
  .replace(/"nodeID" "int" ".*"/,'"nodeID" "int" "'+idx+++'"')
  .replace(/"referenceID" "uint64" ".*"/,'"referenceID" "uint64" "0x'+idx.toString(16)+'"')
  .replace(/"classname"[\s\S]*?"vscripts" "string" ""[\s\S]*?\n\s*}/,props+'\n}');
}
function abyssSlab(x0,x1,y0,y1,z,h){
 slab(x0,x1,y0,y1,z,h,rock,x0,x1,h,true,false,true);
 all[all.length-1]=all[all.length-1].replace('materials/blends/'+rock+'.vmat',abyssMat);
}
function slab(x0,x1,y0,y1,z,h,mat,b=x0,c=x1,top=h,support=false,useCourtTop=false,skipBack=false){
if(!support && !skipBack && mat!==rock && h-z>2) slab(x0,x1,y0,y1,z,h-1,snowBacking,b,c,top-1,true,false,true);
let m='materials/blends/'+mat+'.vmat';if(!matSet.has(m))throw Error(m);
let p=[[x0,y0,h],[x1,y0,h],[b,y1,top],[x1,y0,z],[b,y1,z],[c,y1,z],[c,y1,top],[x0,y0,z]];
let mid=[(x0+x1+b+c)/4,(y0+y1)/2,z/2+(h+top)/4],o=[...xy(...mid),mid[2]],f=n=>+n.toFixed(3);
let pos=p.map(q=>'"'+q.map((v,i)=>f(v-mid[i])).join(' ')+'"');
let uv=[0,1,1,6,6,2,1,3,4,5,5,3,3,7,6,5,4,7,0,7,0,2,2,4].map((n,i)=>{
let [x,y,t]=p[n],a=[5,0,3,0,4,0,5,3,4,1,3,1,5,1,3,4,1,2,2,5,0,2,4,2][i],s=(mat===snow||mat===snowDrifts)?600:384;
if(useCourtTop && !support && a===0){
 const [wx,wy]=xy(x,y);
 return '"'+(.5+wx/P.uvSpan).toFixed(7)+' '+(.5-wy/P.uvSpan).toFixed(7)+'"'
}
return '"'+f((a===2||a===3?y:x)/s)+' '+f(-(a<2?y:t)/s)+'"'});
const arr=(s,t,v)=>s.replace(new RegExp('"data" "'+t+'_array"\\s*\\[[^\\]]+\\]'),'"data" "'+t+'_array" [ '+v.join(', ')+' ]');
let a=base.replace(/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}/g,()=>uid()).replace(/"origin" "vector3" ".*"/,'"origin" "vector3" "'+o.map(f).join(' ')+'"').replace('"angles" "qangle" "0 0 0"','"angles" "qangle" "0 '+f(ang*180/Math.PI)+' 0"').replace('"nodeID" "int" "6"','"nodeID" "int" "'+idx+++'"').replace(/0xd0fb367e764e6fd2/g,'0x'+idx.toString(16)).replace('materials/dev/reflectivity_30.vmat',m);
// Face zero is the upper surface. Apply court.vmat ONLY when useCourtTop=true (central court tiles + 4 rim slabs).
if(useCourtTop && !support && mat!==rock){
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
 const C=P.courtHalf,GMIN=P.gridMin!==undefined?P.gridMin:-P.etGridHalf,GMAX=P.gridMax!==undefined?P.gridMax:P.etGridHalf;
 const COUNT=GMAX-GMIN+1,CENTER=(GMIN+GMAX)*0.5,T=P.etTileSize,H=T/2,A=COUNT*H,W=A+64;
 // Top surface stays court.vmat (face 0); vertical chasm rim (-128..-288) uses dark rockwall instead of white snow.
 // Preserves exact aaa4666 snow-nav-backing beneath every walkable slab (slab(): snowBacking).
 // inner_3840: C=2160, A=1920 (8x8 x 480u = 3840x3840 destructible floor, et_tile_0_0..7_7), indestructible rim = 240u per side.
 // inner_5280: C=2880, A=2640 (11x11 x 480u = 5280x5280 destructible floor), indestructible rim = 240u per side.
 // enlarged_9000: C=4500, A=4256 (7x7 x 1216u = 8512x8512 destructible floor), indestructible rim = 244u per side.
 for(const [a,b,c,d] of [[-C,-A,-C,C],[A,C,-C,C],[-A,A,-C,-A],[-A,A,A,C]])
  slab(a,b,c,d,-288,-128,rim,a,b,-128,false,true,false);
 // Preserve gridnav independently of moving render geometry.
 slab(-A,A,-A,A,-131,-129,snowBacking,-A,A,-129,true,false,true);
 all[all.length-1]=all[all.length-1].replace('materials/blends/'+snowBacking+'.vmat','materials/tools/dota_nav_walkable.vmat');
 // Deep black abyss shaft (-288..-2048, 1920u below -128) strictly outside [-A,A] so all et_tile_* drop freely.
 for(const [a,b,c,d] of [[-W,-A,-W,W],[A,W,-W,W],[-A,A,-W,-A],[-A,A,A,W]])
  abyssSlab(a,b,c,d,-2048,-288);
 abyssSlab(-W,W,-W,W,-2112,-2048);
 for(let i=GMIN;i<=GMAX;i++) for(let j=GMIN;j<=GMAX;j++){
  const x=(i-CENTER)*T,y=(j-CENTER)*T,name='et_tile_'+i+'_'+j;
  slab(x-H,x+H,y-H,y+H,-208,-128,pave,x-H,x+H,-128,false,true,false);
  const mesh=all.pop();all.pop(); // discard duplicate navigation backing
  const ent=makeEntity([x,y,-168],'func_brush',name,'"Solidity" "string" "1"\n"ScriptedMovement" "string" "1"\n"StartDisabled" "string" "0"\n"disableshadows" "string" "1"\n"rendermode" "string" "0"\n"rendercolor" "string" "255 255 255"\n"renderamt" "string" "255"')
   .replace(/("children" "element_array"\s*\[)\s*\]/,'$1\n'+mesh+'\n]');
  all.push(ent);
 }
}
court();
for(let i=0;i<8;i+=2){
 ang=i*Math.PI/4;
 // Outer ring ramp (-128..0) and snow apron ledge (Z=0): native PBR materials (useCourtTop=false).
 slab(-P.courtHalf,P.courtHalf,P.courtHalf,3800+S,-320,-128,pave,-(3800+S),3800+S,0);
 slab(-(3800+S),3800+S,3800+S,4000+S,-200,0,snow,-(4000+S),4000+S);
 const start=i===4,west=i===2,east=i===6,north=i===0;
 const doorway=start?1280:1000;
 for(const side of [-1,1]){
  const wing=(x0,x1,y0,y1,z,h,m,skipBack=false)=>slab(side<0?-x1:x0,side<0?-x0:x1,y0,y1,z,h,m,side<0?-x1:x0,side<0?-x0:x1,h,false,false,skipBack);
  const a=side<0?-(4000+S):doorway,b=side<0?-doorway:4000+S;
  slab(a,b,4000+S,5000+S,-200,0,snow,side<0?-(5000+S):a,side<0?b:5000+S);
  // Subtle non-blocking +2u surface accents on outer wings (kept strictly inside trapezoid outer edge x <= y0, trimmed clear of buttresses at y0=4940+S).
  wing(doorway+120,4600+S,4680+S,4940+S,0,2,snowDrifts,true);
  const wingAccent=(north||east)?darkSlate:colosseumStone;
  wing(doorway+360,doorway+1320,4200+S,4560+S,0,2,wingAccent,true);
  // Ancient colosseum perimeter wall (dark slate winter cliff rock) + snowdrift cap.
  wing(doorway,5144+S,5000+S,5288+S,-200,480,darkSlate,true);
  wing(doorway,5144+S,4992+S,5297+S,480,512,snowDrifts,true);
  // Buttresses use warmer sandstone colosseum stone for contrast against the outer wall curtain.
  for(let x=doorway+240;x<4900+S;x+=520){
   wing(x-70,x+70,4940+S,5130+S,0,560,radiantColosseum,true);
   wing(x-86,x+86,4924+S,5146+S,560,583,snowDrifts,true);
  }
  // Doorway flank piers.
  wing(560,doorway,3980+S,4210+S,-180,340,radiantColosseum,true);
  wing(560,doorway,3980+S,4210+S,340,361,snowDrifts,true);
 }
 const w=start?1280:1000,end=(start?5900:5560)+S;
 // Room floors: North=cool weathered stone (pave)+dais tile/trim, West=warm sandstone (radiantColosseum)+cool stone inlay, East=dark winter cliff rock (darkSlate)+snow contrast inlay, South=pave+tile.
 const roomFloorMat=west?radiantColosseum:(east?darkSlate:pave);
 if(north){
  for(let j=0;j<4;j++)slab(-535+j*35,535-j*35,4680+S+j*50,5460+S-j*25,0,9+j*9,j%2?trim:tile);
  slab(-560,560,3980+S,4210+S,0,2,radiantColosseum,undefined,undefined,2,false,false,true);
 }
 slab(-w,w,4000+S,end,-200,start?-96:0,roomFloorMat);
 if(west){
  slab(-560,560,3980+S,4210+S,0,2,pave,undefined,undefined,2,false,false,true);
  slab(-760,760,4260+S,5280+S,0,2,pave,undefined,undefined,2,false,false,true);
 }
 if(east){
  slab(-560,560,3980+S,4210+S,0,2,colosseumStone,undefined,undefined,2,false,false,true);
  slab(-720,720,4300+S,5240+S,0,2,snowDrifts,undefined,undefined,2,false,false,true);
 }
 if(start){
 slab(-w,w,4000+S,4650+S,-108,4,tile);
 for(let j=0;j<6;j++)slab(-1280,1280,4650+S+j*64,4714+S+j*64,-120,-10-j*14,j%2?darkSlate:pave);
 for(let x of [-1280,997])slab(x,x+283,5050+S,end,-96,-91,snowDrifts);
 for(let x of [-1200,792])slab(x,x+408,4040+S,4649+S,4,9,snowDrifts);
 for(let x of [-420,-140,140,420]){slab(x-108,x+108,4300+S,4516+S,4,11,trim);slab(x-88,x+88,4320+S,4496+S,11,16,snowDrifts)}
 }
 for(let sign of [-1,1]){let x=sign*(w+108);slab(x-108,x+108,4210+S,end,-200,340,darkSlate,x-108,x+108,340,false,false,true);slab(x-110,x+110,4210+S,end,340,361,snowDrifts,x-110,x+110,361,false,false,true)}
 slab(-w-210,w+210,end,end+240,-200,start?150:410,darkSlate,-w-210,w+210,start?150:410,false,false,true);
 slab(-w-210,w+210,end,end+240,start?150:410,start?169:436,snowDrifts,-w-210,w+210,start?169:436,false,false,true);
}
// Note: env_cubemap entities omitted intentionally; resourcecompiler.exe does not bake cubemap .vtex_c without Hammer/buildcubemaps, causing 5 ERROR_FILEOPEN errors in engine.txt.
all.push(applyLighting(read('global-light.txt'),'global'));
all.push(applyLighting(read('dota-lighting.txt'),'dota'));
all.push(read("world-bounds.txt")
 .replace(/"min" "string" ".*"/, '"min" "string" "-'+P.worldBoundsHalf+' -'+P.worldBoundsHalf+' 0"')
 .replace(/"max" "string" ".*"/, '"max" "string" "'+P.worldBoundsHalf+' '+P.worldBoundsHalf+' 0"'));
const result = [read("header.txt"), all.join(",\n"), read("footer.txt")].join("\n");
const _etCount=(P.gridMax!==undefined?P.gridMax:P.etGridHalf)-(P.gridMin!==undefined?P.gridMin:-P.etGridHalf)+1;
fs.writeFileSync(output,result);console.log(all.length,'elements','profile='+profileName,'lighting='+lightingName,'et='+_etCount+'x'+_etCount+'x'+P.etTileSize)



