const fs=require("node:fs"),vm=require("node:vm"),assert=require("node:assert/strict");
const read=f=>fs.readFileSync(__dirname+"/"+f,"utf8");
const root="game/dota_addons/winter_coop/", ui="content/dota_addons/winter_coop/panorama/";
const rosterRaw=read(root+"scripts/npc/herolist.txt");
const roster=[...rosterRaw.matchAll(/"(npc_dota_hero_\w+)"\s+"1"/g)].map(m=>m[1]);
const deferred=[...rosterRaw.matchAll(/"(npc_dota_hero_\w+)"\s+"0"/g)].map(m=>m[1]);
assert.equal(new Set(roster).size,18);
assert.equal(new Set(deferred).size,2);
assert(deferred.includes("npc_dota_hero_rubick") && deferred.includes("npc_dota_hero_bane"));
assert(!roster.includes("npc_dota_hero_tiny") && !roster.includes("npc_dota_hero_chaos_knight") && !roster.includes("npc_dota_hero_spectre"));
const panels={};
for(const m of read(ui+"layout/custom_game/winter.xml").matchAll(/id="(\w+)"/g)) panels["#"+m[1]]={};
let render,start,sent,payload;
const listeners={wc_aim:[],winter_state:[],winter_gifts:[]};
for(const panel of Object.values(panels)){
 panel.SetPanelEvent=(key,fn)=>panel.click=fn;
 panel.SetHasClass=(key,value)=>panel[key]=value;
}
render=data=>listeners.winter_state.forEach(fn=>fn(data));
panels["#Start"].SetPanelEvent=(key,fn)=>{assert.equal(key,"onactivate");start=fn};
vm.runInNewContext(read(ui+"scripts/custom_game/winter.js"),{$:id=>panels[id],GameEvents:{SendCustomGameEventToServer:(k,data)=>{sent=k;payload=data},Subscribe(k,fn){listeners[k].push(fn)}}});
assert.equal(panels["#Board"].visible,false);
for(const [phase,expected] of Object.entries({lobby:"Встаньте",prepare:"До старта",fight:"10 с",rest:"Передышка",won:"Оба испытания",lost:"Возрождений не осталось"})){
 render({phase,revive:phase==="fight"?3:0,title:"Тест",round:1,alive:3,count:4,lives:2,seconds:10,left:5});
 assert.equal(panels["#Start"].visible,false);
 assert.equal(panels["#Revive"].visible,phase==="fight");
 if(phase==="lobby"){assert.equal(start,undefined)}
 assert(panels["#Task"].text.startsWith(expected));
 assert(panels["#Team"].text.includes("3 / 4") && panels["#Team"].text.endsWith("2"));
}
console.log("OK: 18 active + 2 deferred heroes, 6 HUD phases, start and revive, team count and lives");

const mode=read(root+"scripts/vscripts/addon_game_mode.lua");
assert(!/ForceKill|SetCustomGameForceHero|QA cleared/.test(mode),"Test code left in addon");
assert(mode.includes("H.tick(team,participants,t)") && !mode.includes("winter_start"));
assert(mode.includes('Send_ServerToPlayer(player,"winter_state"'));
const units=read(root+"scripts/npc/npc_units_custom.txt");
for(const kind of ["wolf","snow","ice"])assert(units.includes('"npc_winter_'+kind+'"'));
for(const [file,token] of [
 ["layout/custom_game/custom_ui_manifest.vxml_c","winter.vxml"],
 ["layout/custom_game/winter.vxml_c","Start"],
 ["scripts/custom_game/winter.vjs_c","winter_state"],
 ["styles/custom_game/winter.vcss_c","Start"]
]){
 const compiled=read(root+"panorama/"+file);
 assert(compiled.includes(token),"Check compiled resource "+file);
}
console.log("OK: production mode, unit definitions, client/server events and compiled UI");

for(const [phase,round,title,seconds,left,task] of [
 ["prepare",1,"Волчья стая",12,0,"До старта  •  12 с"],
 ["fight",1,"Волчья стая",0,5,"0 с  •  Врагов 5"],
 ["rest",2,"Духи зимней ночи",10,0,"Передышка  •  10 с"],
 ["fight",2,"Духи зимней ночи",0,3,"0 с  •  Врагов 3"]
]){
 render({phase,round,title,seconds,left,alive:1,count:1,lives:2,revive:0});
 assert.equal(panels["#Task"].text,task);
 assert.equal(panels["#Title"].text,title);
 assert(panels["#Chapter"].text.endsWith("0"+round));
 assert.equal(panels["#Start"].visible,false);
}
console.log("OK: solo trial order, localised titles, counters and countdowns");

for(const hero of ["bane","chen","earth_spirit","faceless_void","pudge","lycan","lich","sven","techies","primal_beast","juggernaut","silencer","drow_ranger","bounty_hunter","rubick","puck","brewmaster","wisp","batrider","templar_assassin"]){
 render({phase:"lobby"});
 for(let mask=0;mask<16;mask++){
  const flags=mask.toString(2).padStart(4,"0");
  listeners.winter_gifts[0]({hero,flags,stance:1,power:0,intel:2});
  for(let i=1;i<=4;i++){
   const btn=panels["#Gift"+i];
   if(i>({lycan:3,bounty_hunter:3}[hero]||4)){assert.equal(btn.visible,false);continue}
   assert.equal(btn.Chosen,flags[i-1]==="1");
   assert(panels["#Desc"+i].text.length>10);
   btn.click();
   assert.equal(sent,"winter_action");
   assert.equal(payload.slot,i);
  }
 }
 render({phase:"fight"});
 assert(!panels["#Gift1"].visible);
 assert.equal(panels["#Gift6"].visible,false);
 assert.equal(panels["#Gift5"].visible,["drow_ranger","lycan"].includes(hero));
}
console.log("OK: 320 HUD flag combinations");


