const fs=require("fs"),r="work/raid08/",p=r+"content/dota_addons/raid_stage/panorama/";
const lua=fs.readFileSync(r+"game/dota_addons/raid_stage/scripts/vscripts/raid/stage.lua","utf8");
const perks={},shops=[];
for(let m of lua.matchAll(/\{"([a-z_]+)_\d","([^"]+)","([^"]+)"\}/g)) (perks[m[1]]??=[]).push(m.slice(2));
for(let m of lua.matchAll(/\{"([a-z_]+)","([^"]+)",(\d+)\}/g)) shops.push(m.slice(1));
let dom=fs.readFileSync(p+"layout/custom_game/raid.xml","utf8").split("</scripts>")[1].split("</root>")[0]
.replace(/<Label text="×" \/>/,'<span>×</span>').replace(/<(\w+)([^>]*?)\/>/g,'<$1$2></$1>').replace(/Panel/g,'div').replace(/Label/g,'span');
let js=fs.readFileSync(p+"scripts/custom_game/raid.js","utf8");
fs.writeFileSync("outputs/Raid_08_preview.html",`<!doctype html><meta charset="utf-8"><title>Рейд • Просмотр окон</title>
<style>
*{box-sizing:border-box}body{margin:0;color:#e3eee8;background:radial-gradient(ellipse at center,#1d4547,#060f19);font:18px system-ui;height:100vh}nav{display:flex;align-items:center;justify-content:center;gap:12px;padding:12px;position:relative;z-index:5}
button,select{cursor:pointer;background:#215551;color:white;font:600 16px system-ui;padding:10px 20px;border:1px solid #518b82}button:hover{filter:brightness(1.3)}button:disabled{opacity:.5;cursor:default}
#Shade{position:fixed;inset:64px 0 0;display:grid;place-items:center;overflow:auto;background:#030912cc}
#Window{background:linear-gradient(#182f3c,#08131e);position:relative;padding:32px 42px;text-align:center;border:1px solid #cda772;box-shadow:0 12px 40px #0009}
#Close{position:absolute;right:4px;top:4px;background:none;border:0;font-size:26px}
#Body,#Track,.Card{display:flex;flex-direction:column;align-items:center;gap:10px}
#Track{margin:40px 20px;width:300px;padding:20px;background:#08151f;border-left:3px solid #edc489}
#Cards{display:flex;gap:14px;margin:12px 0}
.Card{width:285px;padding:18px;background:#10212c;border:1px solid #45606b;border-top:3px solid #68c7b5;min-height:345px}
.Card:hover{border-color:#edc489;background:#193442}
.Icon{font:40px Georgia;line-height:74px;width:76px;color:#edc489;border:1px solid #ceab73;background:radial-gradient(#245559,#101929)}
#Heading,.Name{font: bold 36px Georgia;color:#fff1d2}.Name{font-size:22px}
#Kicker,.Tag,#Progress{font-size:14px;letter-spacing:2px;color:#edc489}.Desc,#Detail{font-size:17px;color:#bfd1da}
#Notice{color:#ffda90}#Next{background:#68491f;border-color:#d6aa63}.Pick{margin-top:auto;width:100%}[hidden]{display:none!important}
@media(max-width:980px),(max-height:730px){#Window{zoom:.75}}
</style>
<nav>РЕЙД  /  ПРОСМОТР <select id="heroes" onchange="start()"><option value="primal_beast">Primal Beast</option><option value="pudge">Pudge</option><option value="lion">Lion</option><option value="tiny">Tiny</option></select><button onclick="start()">Shitty Wizard</button><button onclick="shop(1)">Лавка I</button><button onclick="shop(2)">Лавка II</button><button onclick="shop(3)">Лавка III</button></nav>
${dom}
<script>
const perks=${JSON.stringify(perks)}, shops=${JSON.stringify(shops)};
const $=q=>document.querySelector(q);
Object.defineProperties(HTMLElement.prototype,{
visible:{set(v){this.hidden=!v},get(){return !this.hidden}},
text:{set(v){this.textContent=v}},
enabled:{set(v){this.disabled=!v}},
abilityname:{set(v){this.textContent=this.closest(".Card").previousElementSibling?"✦":"✧"}},
itemname:{set(v){this.textContent="◇"}}
});
HTMLElement.prototype.AddClass=function(c){this.classList.add(c)};
HTMLElement.prototype.SetPanelEvent=function(k,f){this[k==="onactivate"?"onclick":k]=f};
HTMLElement.prototype.RemoveAndDeleteChildren=function(){this.replaceChildren()};
$.CreatePanel=(t,p)=>p.appendChild(document.createElement(t==="Button"?"button":t==="Label"?"span":"div"));
$.Schedule=(t,f)=>setTimeout(f,t*1000);$.DispatchEvent=()=>{};
let render,data,rev=0;
function send(){render({...data,rev:++rev,open:1})}
function start(){let rows=perks[$("#heroes").value];data={room:1,mode:"choose",count:rows.length,lives:3};rows.forEach(([n,d],i)=>{data["title"+(i+1)]=n;data["desc"+(i+1)]=d});send()}
function shop(room,gold=0){data={room,mode:"shop",gold:gold+[0,1000,1500,2000][room],lives:3,count:3,nextRoom:["","Засада","Громовая роща","Огр-громила"][room]};shops.slice(room*3-3,room*3).forEach(([id,n,c],i)=>{data["title"+(++i)]=n;data["price"+i]=+c;data["icon"+i]="item_"+id});send()}
const GameEvents={Subscribe:(k,f)=>render=f,SendCustomGameEventToServer:(k,e)=>{
if(e.action==="sync")start();
if(e.action==="choose")shop(1);
if(e.action==="next"){if(data.room<3)shop(data.room+1,data.gold);else start()}
if(e.action==="buy"){data.gold-=data["price"+e.slot];data.message="Куплено • "+data["title"+e.slot];if(data.room===1&&e.slot===1)data.owned1=1;send()}
}};
${js}
</script>`.replaceAll("${","${"))
