const fs=require("node:fs"), assert=require("node:assert/strict")
function extract(text,id){
 const lines=text.split(/\r?\n/)
 const stamp=line=>line.match(/\[WC\] t=(-?[\d.]+) n=(\d+) (\w+)/)
 const at=lines.findLastIndex(line=>{
  const m=stamp(line)
  return m && m[3]==="MARK" && (!id || m[2]===String(id))
 })
 if(at<0) throw Error("Нет отметки -wc mark в этом журнале")
 const ref=stamp(lines[at]), t=Number(ref[1])
 let a=at,b=at,seq=Number(ref[2])
 for(let i=at-1;i>=0;i--){
  const m=stamp(lines[i])
  if(m && (+m[1]<t-15 || +m[2]>=seq))break
  if(m)seq=+m[2]
  a=i
 }
 seq=+ref[2]
 for(let i=at+1;i<lines.length;i++){
  const m=stamp(lines[i])
  if(m && (+m[1]>t+5 || +m[2]<=seq))break
  if(m)seq=+m[2]
  b=i
 }
 return lines.slice(a,b+1).filter(l=>/\[WC\]|\[Winter\]|\.lua:\d+|script error|stack traceback/i.test(l)).join("\n")
}
if(process.argv[2]==="--test"){
 const sample=["[WC] t=0 n=1 OLD","[WC] t=19 n=2 DAMAGE","gifts.lua:20: failed","[WC] t=20 n=3 MARK лёд","[WC] t=21 n=4 STATE","[WC] t=26 n=5 MARK other","[WC] t=0 n=1 LOG"].join("\n")
 const out=extract(sample,3)
 for(const x of ["DAMAGE","failed","лёд","STATE"]) assert(out.includes(x))
 assert(!/other|OLD|LOG/.test(out))
 assert(extract(sample).includes("other"))
 assert.throws(()=>extract(sample,10))
 console.log("OK marker, window, session boundary, errors, Cyrillic")
}else console.log(extract(fs.readFileSync(process.argv[2]||"D:/SteamLibrary/steamapps/common/dota 2 beta/game/dota/console.log","utf8"),process.argv[3]))
