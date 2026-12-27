const fs=require('fs'),path=require('path')
const profileArg=process.argv.slice(2).find(a=>a.startsWith('--profile='))
const profileName=profileArg?profileArg.slice('--profile='.length):(process.env.WC_MAP_PROFILE||'inner_3840')
const isInner3840=profileName==='inner_3840'
const isInner5280=profileName==='inner_5280'
const isInner=isInner3840||isInner5280
const enlarged=profileName==='enlarged_9000'
const S=isInner?-120:(enlarged?1500:0),scale=enlarged?1.5:1.0,step=enlarged?4:3,halfSpan=enlarged?8192:6144
const rInner=1000*scale,rIceOuter=1340*scale,rBridgeMax=1512*scale,rMedallion=isInner?530:(886*scale),bridgeHalf=332*scale
const courtAperture=isInner3840?1920:2640,courtRimOuter=isInner3840?2160:2880
const dir=path.join(__dirname,'../content/dota_addons/winter_coop/materials/wc_frost')
fs.mkdirSync(dir,{recursive:true})
const N=4096,buf=Buffer.alloc(18+3*N*N)
buf[2]=2;buf.writeUInt16LE(N,12);buf.writeUInt16LE(N,14);buf[16]=24;buf[17]=32
const {floor,abs,min,max,sqrt,cos,sin,atan2,hypot}=Math
function rnd(x,y){let a=Math.imul(x,377991)+Math.imul(y,184339);a=Math.imul(a^(a>>>13),0x45d9f3b);return ((a^(a>>>16))>>>0)/4294967296}
function mix(a,b,t){return a+(b-a)*t}
function sat(t){return min(1,max(0,t))}
function noise(x,y,s){x/=s;y/=s;let i=floor(x),j=floor(y),u=x-i,v=y-j;return mix(mix(rnd(i,j),rnd(i+1,j),u),mix(rnd(i,j+1),rnd(i+1,j+1),u),v)-.5}
const seam=(x,w)=>abs(x-w*Math.round(x/w))
for(let j=0,p=18;j<N;j++)for(let i=0;i<N;i++){
 let x=i*step-halfSpan,y=halfSpan-j*step,X=abs(x),Y=abs(y),sq=max(X,Y),r=max(X,Y,(X+Y)*.70710678),l=min(X,Y)
 let grain=rnd(i,j)-.5,fine=noise(x,y,18),n=noise(x,y,75),broad=noise(x,y,270)
 let drift=noise(x+y*.36,y*1.7,480)+.62*broad+.38*n+.23*fine+.12*grain
 let wall=r<4000+S?(l>560?4000+S-r:hypot(4000+S-r,560-l)):min((y< -(4000+S)?1280:1000)-l,(y< -(4000+S)?5900+S:5560+S)-r)
 let bridge=!isInner&&l<bridgeHalf&&r<rBridgeMax&&r>=rInner
 let edge=min(abs(r-rIceOuter),abs(r-rInner))
 let amount=.14+drift+sat(1-wall/500)*.94+sat(1-edge/170)*.72-(l<330*scale?.34:0)
 if(isInner){
  amount=.14+drift+sat(1-wall/500)*.94-(l<330?.22:0)
  if(sq<=courtAperture)amount=drift*.52-.16+sat(1-(courtAperture-sq)/150)*.22
  else if(sq<=courtRimOuter)amount=drift*.35-.52
 }else{
  if(r<rInner)amount=drift-.22+sat((r-820*scale)/(180*scale))*.75
  if(bridge)amount=drift-.39+sat((l-190*scale)/(120*scale))*.68
 }
 let u=x+6*fine+4*n,v=y+4*n+3*fine
 if(bridge){u=l;v=r}
 let row=floor(v/96),col=u+row*81,dx=seam(col,172),dy=seam(v,96)
 let bevel=min(dx,dy,(dx+dy-8)*.72),stone=116+38*(rnd(floor(col/172),row)-.5)+22*n+21*fine+13*grain-51*sat(1-bevel/6)+17*sat(1-abs(bevel-9)/4)
 if(isInner&&sq<=courtAperture){
  // Subtle 480u tile mortar grid aligned 1:1 with et_tile_* Hammer brush seams.
  // inner_3840 (8x8 even): 0, +/-480, +/-960, +/-1440, +/-1920.
  // inner_5280 (11x11 odd): +/-240, +/-720, ..., +/-2640.
  let tileSeam=isInner3840?min(seam(x,480),seam(y,480)):min(seam(x-240,480),seam(y-240,480))
  stone=stone-32*sat(1-tileSeam/5)+12*sat(1-abs(tileSeam-9)/4)
 }
 let R=stone*.87,G=stone,B=stone*1.16
 if(isInner&&sq>courtAperture&&sq<=courtRimOuter){
  let curbJoint=isInner3840?min(seam(x,240),seam(y,240)):min(seam(x-240,240),seam(y-240,240))
  let slate=80+24*(rnd(floor(x/240),floor(y/240))-.5)+18*n+14*fine+10*grain-30*sat(1-curbJoint/6)
  R=slate*.78;G=slate*.88;B=slate*1.04
 }
 if(!isInner&&r>rInner&&r<rIceOuter&&!bridge){
  let crack=sat(1-abs(noise(x+14*n,y+8*fine,105)+.16*fine)*32)
  let shine=55*broad+36*n+17*fine+64*crack+12*grain+23*noise(x,y+x*.45,43)
  R=83+shine;G=124+shine;B=151+shine;amount=drift-.62+sat(1-edge/82)*.96
 }
 if(isInner){
  if(hypot(x,y)<rMedallion){
   let d=hypot(x,y),a=atan2(y,x),leaf=abs(d-250-135*cos(8*a))
   if(abs(d-498)<10||abs(d-462)<6||abs(d-88)<8||leaf<8||(abs(d-480)<11&&cos(64*a)>.25)){
    R=198+fine*25;G=171+fine*25;B=114;amount-=.48
   }
  }
  // Unmistakable crisp square perimeter curb straddling max(|x|,|y|) = courtAperture + outer rim lip at courtRimOuter.
  let dBorder=abs(sq-courtAperture)
  if(dBorder<=30){
   amount=-1
   if(dBorder<=9){R=196+fine*18;G=160+fine*16;B=98}
   else if(sq<courtAperture){R=26+fine*8;G=33+fine*8;B=44+fine*8}
   else{R=28+fine*8;G=36+fine*8;B=48+fine*8}
  }else if(abs(sq-courtRimOuter)<=18){
   amount=-.85;R=40+fine*10;G=50+fine*10;B=64+fine*10
  }
 }else if(r<rMedallion){
  let d=hypot(x,y)/scale,a=atan2(y,x),leaf=abs(d-391-238*cos(8*a))
  if(min(abs(d-756),abs(d-713),abs(d-120),leaf)<10||abs(d-733)<15&&cos(64*a)>.1){
   R=198+fine*25;G=171+fine*25;B=114;amount-=.4
  }
 }
 if(y< -(4298+S)&&y> -(4518+S)&&X<530){
  let a=X<280?140:420,h=max(abs(X-a),abs(y+(4408+S)))
  if(h<108){amount=-1;let rim=abs(h-87)<9||abs(abs(X-a)+abs(y+(4408+S))-60)<7
   R=rim?245:34;G=rim?191:79;B=rim?95:102}
 }
 let snow=sat(.5+amount*3),light=157+44*broad+27*n+17*fine+13*grain+8*noise(x,y*4+x,95)-28*sat(1-abs(amount+.13)*8)
 if(bridge||y< -(4650+S)&&y> -(5034+S)&&X<1280){let lip=seam(bridge?r-rInner:Y-(4650+S),64);light-=19*sat(1-lip/9)}
 let warm=0
 const glowPts=isInner
  ? [[662,3730+S],[785,4530+S],[475,4690+S],[680,4390+S]]
  : [[662,3730+S],[785,4530+S],[397*scale,994*scale],[475,4690+S],[680,4390+S]]
 for(let [a,b] of glowPts){
  if((b===4690+S&&y<4000+S)||(b===4390+S&&y>-(4000+S)))continue
  warm=max(warm,sat(1-((l-a)**2+(max(X,Y)-b)**2)/132000)**2)
 }
 for(let z of [mix(B,light+18,snow)-53*warm,mix(G,light+9,snow)+5*warm,mix(R,light-7,snow)+74*warm])buf[p++]=min(255,max(0,z*[0.60,0.73,0.81][p%3===1?0:p%3===2?1:2]))
}
fs.writeFileSync(path.join(dir,'court.tga'),buf)
const courtVmat = [
 'Layer0',
 '{',
 '\tshader "global_lit_simple.vfx"',
 '',
 '\t//---- Specular (PBR sheen for frosted ancient stone; aligned with drift_snow_00 / wall_stones001 syntax) ----',
 '\tF_SPECULAR "1"',
 '\tg_flSpecularBloom "0.050"',
 '\tg_flSpecularIntensity "0.650"',
 '\tTextureBloom "[0.000000 0.000000 0.000000 0.000000]"',
 '\tTextureReflectance "[0.320000 0.320000 0.320000 0.000000]"',
 '\tTextureSelfIllumMask "[0.000000 0.000000 0.000000 0.000000]"',
 '',
 '\t//---- Color ----',
 '\tTextureColor "materials/wc_frost/court.tga"',
 '',
 '\t// NOTE: F_NORMAL_MAP is intentionally omitted to stay 100% compilable with resourcecompiler.exe.',
 '\t// arena_vmat_meta_s2v.json only lists decompiled *_psd_<hash>_normal.png names (compiled .vtex inside Valve VPK,',
 '\t// e.g. cf_palace_floor_square_normal_png_2e8076ac.vtex / wall_stones001_normal_psd_e8360108.vtex), not local source .tga/.png.',
 '\t// Add a local court_normal.tga (or extracted stone normal) in this folder before enabling F_NORMAL_MAP + g_flBumpStrength.',
 '}',
 '',
].join('\n')
fs.writeFileSync(path.join(dir,'court.vmat'),courtVmat)

