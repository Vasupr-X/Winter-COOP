(function(){
 $("#Board").visible=false;

 GameEvents.Subscribe("winter_state",function(s){
    $("#Board").visible=true;
    $("#Start").visible=false;
    $("#Revive").visible=s.revive>0;
    $("#Revive").text=s.revive>0?"Ближайшее возрождение через "+s.revive+" с":"";
    $("#Chapter").text="ЗИМНИЕ ИСПЫТАНИЯ   /   0"+s.round;
    $("#Title").text=({won:"Победа команды",lost:"Команда пала"})[s.phase] || s.title;
    $("#Task").text=({lobby:"Встаньте на разные плиты  "+s.ready+" / "+s.count,fight:s.returning===1?"Все на центральный помост!":s.seconds+" с  •  Врагов "+s.left,prepare:"До старта  •  "+s.seconds+" с",rest:"Передышка  •  "+s.seconds+" с",won:"Оба испытания пройдены",lost:"Возрождений не осталось"})[s.phase];
    $("#Team").text="В строю  "+s.alive+" / "+s.count+"      Ваши возрождения  "+s.lives;
 });
})();


(function(){
 const cards={
  chen:["Покаяние при гибели","Ветераны • десять существ","Связь с союзником","Барьер от избытка лечения"],
  faceless_void:["Следы прошлого","Временная пульсация","Зона времени","Кредит • -wc loan"],
  earth_spirit:["Удар статуей","Каменный бильярд","Полярность","Управляемое качение"],
  bane:["Цепной кошмар","Присвоение эффектов","Галлюцинации","Числовая симметрия"],
  rubick:["Telekinesis • 25% при атаке на Rubick","Fade Bolt • рост числа отскоков","Концентрация • усиление без урона","Spell Steal • синтез двух заклинаний"],
  puck:["Сфера • обмен и разворот","Разлом • купол от снарядов","Phase Shift • область","Катушка • 4–5 переносов"],
  brewmaster:["Thunder Clap • прыжок","Зелья • каждые 60 с","Хмель • семь видов атаки","Primal Split • один элементаль"],
  wisp:["Tether • три связи","Spirits • вращение на союзнике","Overcharge • критично с 60%","Relocate • четыре переноса"],
  batrider:["Мазут • распространение огня","Flamebreak • бомбардировка","Firefly • полёт за здоровье","Лассо • вращение и бросок"],
  templar_assassin:["Refraction • случайная защита","Meld • три копии","Ловушки • псионические призмы","Psi Blades • твёрдые лучи"],
  pudge:["Hook • альтернативное применение","Rot • ядовитый след на 4,5 с","Dismember • 4 места, +3 силы за 35 с","Сынок • помощник"],
  lycan:["Волк • заразное бешенство","Жертва волка • 40% здоровья","Призрачные волки","Хищный наскок • прыжок и авто-каст"],
  lich:["Frost Blast • векторный снежный ком","Frost Shield • спасение один раз","Chain Frost • ручные перелёты","Единая мана • 15% за заклинание"],
  sven:["Storm Hammer • цепь за ½ маны","Great Cleave • волна каждый 3-й удар","Warcry • атаки на ходу","God’s Strength • урон ↔ защита"],
  techies:["Sticky Bomb • липучки вместо пуль","Reactive Tazer • 7 растущих разрядов","Blast Off! • курсор, стоп: -wc stop","Proximity Mines • критичность волн"],
  primal_beast:["Onslaught • разгон 400 → 750","Trample • прыжок с пассажиром","Rock Throw • веер из 6 бросков","Pulverize • 20% на один захват"],
  bounty_hunter:["Сюрикен • раздвоение","Jinada • смесь ядов","Shadow Walk • критический удар"],
  juggernaut:["Blade Fury • меч-бумеранг","Blade Dance • три стойки","Вард • атаки лечат команду","Omnislash • четыре рывка"],
  drow_ranger:["Лёд • оковы за 3 стрелы","Gust • урон и ледяная стена","Multishot • пробивающая атака","Метки • критический урон 500%"],
  silencer:["Проклятие • лечение союзников","Глефы • безмолвие","Last Word • цепь взрывов","Немая армия • повтор движения"]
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
  try {down=GameUI.IsKeyDown("W");} catch(err){return;}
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
 for(let i=1;i<=6;i++){
  const n=i;
  $("#Gift"+i).SetPanelEvent("onactivate",function(){GameEvents.SendCustomGameEventToServer("winter_action",{slot:n});});
 }
 function render(){
  if(!state || !cards[state.hero]){ $("#Gifts").visible=false;return; }
  const hero=state.hero,j=hero==="juggernaut",d=hero==="drow_ranger";
  const flag=i=>String(state.flags).charAt(i-1)==="1";
  const canPick=open||+state.testMode===1;
  const active=(d&&flag(3))||(hero==="lycan"&&flag(1)),dash=false;
  $("#Gifts").visible=canPick||active||dash||hero==="silencer"||!!state.status;
  $("#GiftsTitle").visible=canPick;
  for(let i=1;i<=4;i++){
   $("#Gift"+i).visible=canPick&&i<=cards[hero].length;
   if(i>cards[hero].length)continue;
   $("#Desc"+i).text=(flag(i)?"✓  ":"—  ")+cards[hero][i-1];
   $("#Gift"+i).SetHasClass("Chosen",flag(i));
  }
  $("#Gift5").visible=active;
  $("#Gift6").visible=dash;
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

