const fs=require('fs'),b=fs.readFileSync(process.argv[2]);let i=28;function str(){let j=b.indexOf(0,i);if(j<0)throw Error();let s=b.toString('utf8',i,j);i=j+1;return s}
let a=[];for(let e;e=str();)for(let p;p=str();)for(let n;n=str();){if(e=='vmat_c')a.push(p+'/'+n+'.vmat');i+=18+b.readUInt16LE(i+4)}
fs.writeFileSync(__dirname+'/mats.txt',a.join('\n'))
