const fs=require("node:fs"), vm=require("node:vm"), assert=require("node:assert/strict");
const dir=__dirname+"/content/dota_addons/raid_stage/panorama/";
const xml=fs.readFileSync(dir+"layout/custom_game/raid.xml","utf8");
let state,events=[],panels={};
function panel(){
 return {style:{},children:[],AddClass(){},SetPanelEvent(k,fn){this[k]=fn},RemoveAndDeleteChildren(){this.children=[]}};
}
for(const match of xml.matchAll(/id="(\w+)"/g))panels["#"+match[1]]=panel();
const $=id=>panels[id];
$.CreatePanel=(_,parent)=>{const p=panel();parent.children.push(p);return p};
$.Schedule=()=>{};
const GameEvents={Subscribe(name,f){assert.equal(name,"raid_state");state=f},
 SendCustomGameEventToServer(name,e){assert.equal(name,"raid_action");events.push(e)}};
vm.runInNewContext(fs.readFileSync(dir+"scripts/custom_game/raid.js","utf8"),{$,GameEvents});
assert.equal(events.pop().action,"sync");
state({mode:"choose",count:2,room:1,lives:3,open:1,rev:1});
$("#Close").onactivate();assert($("#Resume").visible);$("#Resume").onactivate();assert($("#Shade").visible);
const button=i=>$("#Cards").children[i].children.at(-1);
let old=button(1); old.onactivate();old.onactivate();
assert.equal(events.length,1);assert.equal(events.pop().slot,2);
state({mode:"fight",room:1,rev:2});assert(!$("#Shade").visible);
state({mode:"shop",count:2,fee:0,price1:500,price2:900,gold:500,nextRoom:"Test",room:1,open:1,rev:3});
assert(button(0).enabled && !button(1).enabled);
old.onactivate();assert.equal(events.length,0);
button(0).onactivate();assert.equal(events.pop().action,"buy");
state({mode:"shop",count:1,price1:500,gold:0,nextRoom:"Test",room:1,rev:4});
assert($("#Shade").visible && !button(0).enabled);
$("#Refresh").onactivate();assert.equal(events.pop().action,"refresh");
state({mode:"shop",count:6,fee:100,gold:0,nextRoom:"Test",room:1,rev:5});
assert(!$("#Refresh").enabled && $("#Cards").children.length===6);
$("#Next").onactivate();assert.equal(events.pop().action,"close");
state({mode:"countdown",seconds:3,room:2,rev:6,objective:"Засада • две волны"});
assert($("#Brief").visible && $("#Timer").text==="3" && $("#Goal").text==="две волны");
state({mode:"fight",room:2,rev:7});
assert(!$("#Brief").visible && !$("#Shade").visible);
console.log("OK: sync, close, reopen, duplicate/stale clicks, prices, advance");
