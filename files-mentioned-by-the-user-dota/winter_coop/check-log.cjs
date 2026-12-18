const fs=require("node:fs"),assert=require("node:assert/strict");
const log=fs.readFileSync(process.argv[2],"utf8");
const runs=log.split(/Mounting addon 'winter_coop'/).slice(1);
assert(runs.length,"No winter_coop launch found");
const tags=runs.map(run=>run.split(/Mounting addon '/)[0].split(/\r?\n/).filter(line=>line.includes("[Winter] ")).map(line=>line.split("[Winter] ")[1]));
for(const [i,events] of tags.entries()){
 console.log("Run",i+1,events.filter(e=>!e.startsWith("state ")).join(" / "));
}
if(process.argv.includes("--qa")){
 const test=tags.reverse().find(list=>list.some(e=>e.startsWith("QA cleared")));
 assert(test,"No scripted run");
 let pos=-1;
 for(const marker of ["tests passed","centre ","npc_dota_hero_sven","wolf enemies=5 ice=0","QA cleared 1 lives=2 alive=1","snow enemies=3 ice=8","QA cleared 2 lives=2 alive=1","won"]){
   pos=test.findIndex((e,i)=>i>pos&&e.includes(marker));
   assert(pos>=0,"Missing or out of order: "+marker);
 }
 console.log("OK: solo QA victory and shared life accounting");
}
