(function(){
 $("#Board").visible=false;

 GameEvents.Subscribe("winter_state",function(s){
    $("#Board").visible=true;
    $("#Start").visible=false;
    $("#Revive").visible=s.revive>0;
    $("#Revive").text=s.revive>0?"Ближайшее возрождение через "+s.revive+" с":"";
    $("#Chapter").text="ЗИМНИЕ ИСПЫТАНИЯ   /   0"+s.round;
    $("#Title").text=({test_idle:"Тестовая арена",won:"Победа команды",lost:"Команда пала"})[s.phase] || s.title;
    $("#Task").text=({test_idle:"Бой остановлен. Выберите босса в панели тестов.",lobby:"Встаньте на разные плиты  "+s.ready+" / "+s.count,fight:s.returning===1?"Бегите в открытую безопасную комнату!":s.seconds+" с  •  Врагов "+s.left,prepare:"До старта  •  "+s.seconds+" с",rest:"Передышка  •  "+s.seconds+" с",won:"Испытания завершены!",lost:"Возрождений не осталось"})[s.phase];
    $("#Team").text="В строю  "+s.alive+" / "+s.count+"      Ваши возрождения  "+s.lives;
 });
})();


(function(){
 const cards={
  chen:["Покаяние при гибели","Ветераны • десять существ","Связь с союзником","Барьер от избытка лечения"],
  faceless_void:["Следы прошлого (солдаты MK)","Временная пульсация (отменено R7)","Зона времени (усиленная)","Кредит • -wc loan"],
  earth_spirit:["Удар статуей (спад до 44%)","Каменный бильярд","Полярность","Перекат (+урон от камня)"],
  bane:["Цепной кошмар","Присвоение эффектов","Галлюцинации","Числовая симметрия"],
  rubick:["Telekinesis • 25% при атаке на Rubick","Fade Bolt • рост числа отскоков","Концентрация • усиление без урона","Spell Steal • синтез двух заклинаний"],
  puck:["Сфера • 1-й обмен обновляет, далее нет","Разлом • купол от снарядов","Phase Shift • область","Катушка • возврат в точку каста"],
  brewmaster:["Thunder Clap • подброс и отдача","Зелья • каждые 60 с","Хмель • 10% защиты, 7 ударов","Primal Split • оболочки 75/50/25%"],
  wisp:["Tether • до 3 связей (150% деление)","Spirits • один большой дух","Equilibrium • Эмпатия 70/30","Relocate • пара порталов"],
  batrider:["Мазут • распространение огня","Flamebreak • бомбардировка","Firefly • полёт за здоровье","Лассо • вращение и бросок"],
  templar_assassin:["Refraction • случайная защита","Meld • три копии","Ловушки • псионические призмы","Psi Blades • стена от реального spill"],
  pudge:["Hook • альтернативное применение","Rot • аура + газовый рывок/облако","Devour • 4 места, +3 силы за 35 с","Сынок • точный уровень и скиллы отца"],
  lycan:["Howl • заразное бешенство","Жертва волка • 40% HP (600r)","Призрачные волки","Feral Impulse • наскок (+бонус FI)"],
  lich:["Frost Blast • векторный снежный ком","Frost Shield • спасение один раз","Chain Frost • шар-орбита у смерти цели","Единая мана • единый синий ресурс"],
  sven:["Storm Hammer • 4 отскока без доп. маны","Great Cleave • волна каждый 3-й удар","Warcry • атаки и мягкий проход","Innate • броня ↔ сила атаки"],
  techies:["Sticky Bomb • липучки вместо пуль","Reactive Tazer • 7 растущих разрядов","Blast Off! • курсор, стоп: -wc stop","Proximity Mines • отброс к соседней мине"],
  primal_beast:["Onslaught • разгон 400 → 950","Trample • прыжок (3× урон + толчок)","Rock Throw • веер из 6 (дальний 2-й отскок)","Pulverize • 20% на один захват"],
  bounty_hunter:["Сюрикен • раздвоение","Jinada • смесь ядов","Shadow Walk • критический удар","Cheese • сыр за серию"],
  juggernaut:["Blade Fury • кольцо-дуга с возвратом","Blade Dance • три стойки","Вард • импульс каждые 3 атаки союзника","Omnislash • 4 заряда перемещения"],
  drow_ranger:["Лёд • снеговик из 3 шаров (3 с)","Gust • ледяная «П»-стена","Multishot • скольжение назад","Метки • крит 500% (только автоатака)"],
  silencer:["Проклятие • лечение союзников","Глефы • безмолвие","Last Word • цепь 100/50/25% (кап 200%)","Немая армия • +0.25с/300 (кап +1.5с)"]
 };
 let state=null,open=false;
 // Never rebind the player's ability key. Only poll when the client supports it.
 let wheel=null,origin=null,part=0;
 function radial(){
  if(!state||state.hero!=="bounty_hunter"||String(state.flags)[1]!=="1"){
   if(wheel)wheel.visible=false;
   origin=null;return;
  }
  if(typeof GameUI==="undefined"||typeof GameUI.IsKeyDown!=="function")return;
  let down=false;
  try {down=GameUI.IsKeyDown(typeof KEY_W==="number"?KEY_W:33);} catch(err){return;}
  if(down){
   const xy=GameUI.GetCursorPosition(),root=$.GetContextPanel();
   if(!origin){
    origin=xy;part=0;
    if(!wheel){
     wheel=$.CreatePanel("Panel",root,"WinterMix");
     wheel.style.width="400px";wheel.style.height="300px";wheel.hittest=false;
     ["Урон","Холод","Уязвимость"].forEach((v,i)=>{
      let l=$.CreatePanel("Label",wheel,"Mix"+i);
      l.text=v;l.hittest=false;l.style.fontSize="19px";l.style.color="#ffffff";
      l.style.padding="8px";l.style.position=["158px 25px 0","250px 183px 0","15px 183px 0"][i];
     });
    }
    wheel.visible=true;
    wheel.style.position=(xy[0]/root.actualuiscale_x-200)+"px "+(xy[1]/root.actualuiscale_y-150)+"px 0";
   }
   let x=xy[0]-origin[0],y=xy[1]-origin[1];
   part=x*x+y*y<225?0:y<-Math.abs(x)*.577?1:x>0?2:3;
   for(let i=0;i<3;i++)wheel.GetChild(i).style.backgroundColor=i+1===part?"#288261":"#151e35";
  }else if(origin){
   if(part)GameEvents.SendCustomGameEventToServer("winter_mix",{part:part});
   wheel.visible=false;origin=null;
  }
  $.Schedule(.03,radial);
 }
 let mixing=false;
 let aiming=null;
 GameEvents.Subscribe("wc_aim",function(e){
  aiming=+e.active===1?e.token:null;
  function sample(){
   if(!aiming || aiming!==e.token)return;
   const xy=GameUI.GetCursorPosition(), p=GameUI.GetScreenWorldPosition(xy);
   if(p) GameEvents.SendCustomGameEventToServer("wc_cursor",{token:aiming,x:p[0],y:p[1]});
   $.Schedule(0.05,sample);
  }
  if(aiming)sample();
 });
 $("#Gifts").visible=false;
 for(let i=1;i<=5;i++){
  const n=i;
  $("#Gift"+i).SetPanelEvent("onactivate",function(){GameEvents.SendCustomGameEventToServer("winter_action",{slot:n});});
 }
 function render(){
  if(!state || !cards[state.hero]){ $("#Gifts").visible=false;return; }
  const hero=state.hero,d=hero==="drow_ranger";
  const flag=i=>String(state.flags).charAt(i-1)==="1";
  const canPick=open||+state.testMode===1;
  const active=(d&&flag(3))||(hero==="lycan"&&flag(1));
  $("#Gifts").visible=canPick||active||hero==="silencer"||!!state.status;
  $("#GiftsTitle").visible=canPick;
  for(let i=1;i<=4;i++){
   $("#Gift"+i).visible=canPick&&i<=cards[hero].length;
   if(i>cards[hero].length)continue;
   $("#Desc"+i).text=(flag(i)?"✓  ":"—  ")+cards[hero][i-1];
   $("#Gift"+i).SetHasClass("Chosen",flag(i));
  }
  $("#Gift5").visible=active;
  $("#Desc5").text=hero==="lycan"?"Войти в бешенство":(+state.power?"Вернуть обычную стрельбу":"Включить пробивающие стрелы");
  $("#Status").text=state.status|| (hero==="silencer"?"Доп. интеллект   +"+state.intel:+state.testMode===1?"Тестовый режим • все подарки доступны":open?"Выберите не более двух подарков":active?"Сначала изучите способность":"");
 }
 GameEvents.Subscribe("winter_state",function(s){open=s.phase==="lobby";render();});
 let previewing=false;
 const circles=[];
 function preview(){
  const cfg=state.fan,id=Abilities.GetLocalPlayerActiveAbility();
  const aim=cfg&&id>=0&&Abilities.GetAbilityName(id)==="wc_primal_beast_rock_throw"&&GameUI.GetScreenWorldPosition(GameUI.GetCursorPosition());
  if(!aim){
   while(circles.length){const fx=circles.pop();Particles.DestroyParticleEffect(fx,true);Particles.ReleaseParticleIndex(fx);}
  }else{
   const p=Entities.GetAbsOrigin(Players.GetPlayerHeroEntity(Players.GetLocalPlayer()));
   const x=aim[0]-p[0],y=aim[1]-p[1],r=Math.min(cfg.range,Math.max(cfg.minRange,Math.sqrt(x*x+y*y)));
   const step=Math.min(cfg.fan*Math.PI/900,cfg.spacing/r);
   for(let i=0;i<6;i++){
    const angle=Math.atan2(y,x)+(i-2.5)*step;
    if(i===circles.length)circles.push(Particles.CreateParticle("particles/econ/events/darkmoon_2017/darkmoon_generic_aoe.vpcf",ParticleAttachment_t.PATTACH_WORLDORIGIN,-1));
    Particles.SetParticleControl(circles[i],0,[p[0]+r*Math.cos(angle),p[1]+r*Math.sin(angle),aim[2]+12]);
    Particles.SetParticleControl(circles[i],1,[225,225,225]);
   }
  }
  if(cfg)$.Schedule(aim ? .03:.12,preview);else previewing=false;
 }
 GameEvents.Subscribe("winter_gifts",function(s){
  state=s;render();
  const want=s.hero==="bounty_hunter"&&String(s.flags)[1]==="1";
  if(want&&!mixing)radial();
  mixing=want;
  if(s.fan&&!previewing&&typeof GameUI!=="undefined"){previewing=true;preview();}
 });
})();


(function(){
 const page=$.GetContextPanel();
 function make(type,parent,id,style){
  const p=$.CreatePanel(type,parent,id);
  Object.keys(style).forEach(function(k){p.style[k]=style[k];});
  return p;
 }
 function label(parent,text,color){
  const l=make("Label",parent,"",{fontSize:"16px",color:color||"#e2f2ff",verticalAlign:"center",horizontalAlign:"center"});
  l.hittest=false;l.text=text;return l;
 }
 function button(parent,title,width,fn,bg){
  const b=make("Button",parent,"",{width:width+"px",height:"34px",margin:"2px",backgroundColor:bg||"#203e54",border:"1px solid #51819a"});
  b.SetPanelEvent("onactivate",fn);
  b.SetPanelEvent("onmouseover",function(){b.style.brightness="1.55";});
  b.SetPanelEvent("onmouseout",function(){b.style.brightness="1";});
  return label(b,title);
 }
 let root,body,toggle,searchEntry,tabs,actions,detail,status,feedback,diag,manifest,state={},parts={},category="heroes",opened=false,query="";
 function values(x){return Object.keys(x||{}).sort(function(a,b){return +a- +b;}).map(function(k){return x[k];});}
 function request(full){GameEvents.SendCustomGameEventToServer("wc_dev_request_state",{includeManifest:full?1:0,chunked:1});}
 function poll(){if(opened)request(!manifest);$.Schedule(opened?1:3,poll);}
 function row(parent){return make("Panel",parent,"",{flowChildren:"right"});}
 function reset(p){p.RemoveAndDeleteChildren();}
 function choose(a){
  reset(detail);
  const fields={};
  values(a.params).forEach(function(f){
   const line=row(detail);
   label(line,f.label+"  ","#aac9e0").style.width="124px";
   const entry=make("TextEntry",line,"",{width:"202px",height:"32px",fontSize:"16px",color:"#ffffff",backgroundColor:"#101c27"});
   let opts=values(f.options),key=f.name;
   const bosses=values(state.bosses);
   if(key==="hero")opts=values(manifest.heroes.active).concat(values(manifest.heroes.deferred));
   if(key==="kind")opts=values(manifest.unitCatalog).map(function(u){return u.kind;});
   if(key==="encounterId")opts=values(manifest.encounters).map(function(u){return u.id;});
   if(key==="bossId")opts=values(["boss.select","boss.start"].indexOf(a.id)>=0?manifest.bosses:bosses).map(function(u){return u.id;});
   if(key==="patternId"||key==="phase")opts=[].concat.apply([],bosses.map(function(b){return values(key==="phase"?b.phases:b.patterns);}));
   if(key==="enabled"||key==="state")opts=["toggle","on","off"];
   if(f.type==="boolean")opts=["false","true"];
   if(key==="side")opts=["enemy","ally"];
   entry.text=String(f.default!=null?f.default:opts.length?opts[0]:f.min!=null?f.min:"");
   if(opts.length)button(line,"›",44,function(){entry.text=String(opts[(opts.indexOf(entry.text)+1)%opts.length]);});
   fields[key]={entry:entry,type:f.type};
  });
  function fire(){
   const params={};
   for(const k in fields){
    const f=fields[k],x=f.entry.text;
    if(x==="")continue;
    if(f.type==="number"&&!isFinite(+x)){feedback.text="Введите число в "+k;return;}
    params[k]=f.type==="number"?+x:x;
   }
   const unit=Players.GetLocalPlayerPortraitUnit();
   const payload={actionId:a.id,params:params};
   if(unit>=0&&unit!==Players.GetPlayerHeroEntityIndex(Players.GetLocalPlayer()))payload.targetEntIndex=unit;
   feedback.text="Выполняется…";
   GameEvents.SendCustomGameEventToServer("wc_dev_action",payload);
  }
  if(Object.keys(fields).length)button(detail,"Выполнить • "+a.label,380,fire,"#235e55");
  else fire();
 }
 function draw(){
  reset(tabs);reset(actions);reset(detail);
  let group;
  values(manifest.categories).forEach(function(c,i){
   if(i%4===0)group=row(tabs);
   button(group,c.label,96,function(){category=c.id;query="";if(searchEntry)searchEntry.text="";draw();},category===c.id?"#87632f":"#203e54");
  });
  const q=String(query||"").toLowerCase();
  values(manifest.actions).forEach(function(a){
   const matchQ=q!==""&&(String(a.label||"").toLowerCase().indexOf(q)>=0||String(a.id||"").toLowerCase().indexOf(q)>=0);
   if(q!==""?matchQ:a.category===category)button(actions,a.label,388,function(){choose(a);});
  });
 }
 function build(){
  root=make("Panel",page,"WinterTests",{flowChildren:"down",marginLeft:"16px",marginTop:"124px"});
  root.hittest=false;
  toggle=button(root,"ТЕСТЫ  +",104,function(){
   opened=!opened;body.visible=opened;toggle.text=opened?"СВЕРНУТЬ":"ТЕСТЫ  +";
   if(opened){manifest=null;parts={};reset(actions);reset(detail);reset(tabs);request(true);}
  });
  body=make("Panel",root,"",{flowChildren:"down",width:"424px",maxHeight:"740px",padding:"10px",backgroundColor:"#0b1926f9",border:"1px solid #5685a0"});
  body.visible=false;
  status=label(body,"Загрузка…","#ffc478");
  const sRow=row(body);
  searchEntry=make("TextEntry",sRow,"",{width:"328px",height:"30px",fontSize:"15px",color:"#ffffff",backgroundColor:"#101c27",marginBottom:"4px"});
  searchEntry.placeholder="Поиск действия…";
  button(sRow,"Найти",64,function(){query=searchEntry.text||"";if(manifest)draw();},"#23506b");
  tabs=make("Panel",body,"",{flowChildren:"down"});
  actions=make("Panel",body,"",{flowChildren:"down",width:"100%",height:"260px",overflow:"squish scroll"});
  detail=make("Panel",body,"",{flowChildren:"down",width:"100%",maxHeight:"158px",overflow:"squish scroll"});
  feedback=label(body,"Для выбора цели выделите юнита","#b0e8c9");
  diag=label(body,"","#a9d8fa");
  [diag,feedback,status].forEach(function(l){l.style.width="100%";l.style.maxHeight="58px";l.style.whiteSpace="normal";});
  $.Schedule(3,poll);
 }
 GameEvents.Subscribe("winter_state",function(s){
  if(+s.test!==1){opened=false;if(root)root.visible=false;return;}
  if(!root){build();request(true);}root.visible=true;
 });
 GameEvents.Subscribe("wc_dev_state",function(e){
  if(!root)return;
  if(e.section){
   const arr=parts[e.section]||(parts[e.section]=[]);
   values(e.rows).forEach(function(x,i){arr[+e.offset-1+i]=x;});
  }
  if(e.manifest){
   manifest=e.manifest;
   if(+e.chunked)Object.keys(parts).forEach(function(k){manifest[k]=parts[k];});
   parts={};draw();
   const counts=values(manifest.categories).map(function(c){
    return c.id+"="+values(manifest.actions).filter(function(a){return a.category===c.id;}).length;
   });
   $.Msg("[WC] Panorama R6 tabs ",counts.join(" "));
  }
  if(e.feedback){feedback.text=e.feedback;feedback.style.color=+e.success?"#adf0cc":"#ff9984";}
  if(e.state){
   state=e.state;
   const p=(state.providerStates||{}).hero_pudge_junior_tools;
   const ai=(state.providerStates||{}).ai_r6_systems||{};
   const enc=state.encounter;
   status.text=(enc?enc.title+" • "+enc.enemyCount:"Тестовая арена")+" | "+String(ai.controller||"-")+" ("+String(ai.pacingState||"-")+"/"+String(ai.motif||"-")+") | Seed "+String(ai.seed||"-");
   const aiLine="I:"+String(ai.intensity||0)+"% T:"+String(ai.threat||0)+"% R:"+String(ai.reserve||100)+"% • Слоты:"+String(ai.hordeSlots||0)+" Ток:"+String(ai.hordeTokens||0)+(+ai.evacActive?" • Эвак:"+ai.evacRoom+"("+ai.evacLatched+")":"");
   diag.text=p&&+p.active?"Пудж Мл. • "+p.currentAction+" → "+(p.currentTarget||"—")+" | "+aiLine:aiLine;
  }
 });
})();
