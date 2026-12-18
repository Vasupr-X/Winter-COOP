const fs=require('fs'),base="D:/SteamLibrary/steamapps/common/dota 2 beta/game/dota/pak01_",b=fs.readFileSync(base+'dir.vpk')
let i=28,ext,path,name
function str(){let j=b.indexOf(0,i),s=b.toString('utf8',i,j);i=j+1;return s}
const map=new Map
while(ext=str())while(path=str())while(name=str()){
 let n=b.readUInt16LE(i+4),part=b.readUInt16LE(i+6),off=b.readUInt32LE(i+8),len=b.readUInt32LE(i+12)
 i+=18
 map.set(path+'/'+name+'.'+ext,[part,off,len,i,n]);i+=n
}
function read(k){
 let [part,off,len,j,n]=map.get(k),buf=Buffer.alloc(len)
 if(part===32767)b.copy(buf,0,28+b.readUInt32LE(8)+off,28+b.readUInt32LE(8)+off+len)
 else {let f=fs.openSync(base+String(part).padStart(3,'0')+'.vpk','r');fs.readSync(f,buf,0,len,off);fs.closeSync(f)}
 return Buffer.concat([b.subarray(j,j+n),buf]).toString('latin1')
}
module.exports={map,read}
