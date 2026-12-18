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
  bane:["Цепной кошмар","Присвоение эффектов"],
  rubick:["Telekinesis • 25% при атаке на Rubick","Fade Bolt • рост числа отскоков","Концентрация • усиление без урона","Spell Steal • повтор на 10 с"],
  puck:["Сфера • обмен и разворот","Разлом • купол от снарядов","Phase Shift • выбор цели","Катушка • один перенос"],
  brewmaster:["Thunder Clap • прыжок","Зелья • каждые 60 с","Хмель • защита и размашистый удар","Primal Split • один элементаль"],
  wisp:["Tether • три связи","Spirits • вращение на союзнике","Overcharge • критично с 60%","Relocate • четыре переноса"],
  batrider:["Мазут • распространение огня","Flamebreak • вторичные взрывы","Firefly • полёт за здоровье","Лассо • вращение и бросок"],
  templar_assassin:["Refraction • случайная защита","Meld • три копии","Ловушки • псионические призмы"],
  pudge:["Hook • альтернативное применение","Rot • ядовитый след на 4,5 с","Dismember • 4 места, +3 силы за 35 с"],
  lycan:["Волк • заразное бешенство","Жертва волка • 40% здоровья","Призрачные волки"],
  lich:["Frost Blast • векторный снежный ком","Frost Shield • спасение один раз","Chain Frost • ручные перелёты"],
  sven:["Storm Hammer • цепь за ½ маны","Great Cleave • волна каждый 3-й удар","Warcry • атаки на ходу","God’s Strength • мишень на 16 ударов"],
  techies:["Sticky Bomb • липучки вместо пуль","Reactive Tazer • 7 растущих разрядов","Blast Off! • курсор, стоп: -wc stop","Proximity Mines • бочка с ударной волной"],
  primal_beast:["Onslaught • за крипа +3 силы на 10 с","Trample • прыжок с пассажиром","Rock Throw • веер из 6 бросков","Pulverize • 20% на один захват"],
  bounty_hunter:["Сюрикен • урон на всём пути","Jinada • зелье на земле","Shadow Walk • обыск вблизи","Сыр • регенерация и скорость"],
  juggernaut:["Blade Fury • Q во вращении • рывок","Blade Dance • три стойки","Дуэлянт • серия по одной цели","Вард • атаки лечат команду"],
  drow_ranger:["Лёд • оковы за 3 стрелы","Gust • урон и ледяная стена","Multishot • пробивающая атака","Ярость • урон при потере здоровья"],
  silencer:["Проклятие • лечение союзников","Глефы • аура интеллекта","Last Word • цепь взрывов","Безмолвие • интеллект за смерти"]
 };
 let state=null,open=false;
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
  const active=(d&&flag(3))||(hero==="lycan"&&flag(1)),dash=false;
  $("#Gifts").visible=open||active||dash||hero==="silencer"||!!state.status;
  $("#GiftsTitle").visible=open;
  for(let i=1;i<=4;i++){
   $("#Gift"+i).visible=open&&i<=cards[hero].length;
   if(i>cards[hero].length)continue;
   $("#Desc"+i).text=(flag(i)?"✓  ":"—  ")+cards[hero][i-1];
   $("#Gift"+i).SetHasClass("Chosen",flag(i));
  }
  $("#Gift5").visible=active;
  $("#Gift6").visible=dash;
  $("#Desc5").text=hero==="lycan"?"Войти в бешенство":(+state.power?"Вернуть обычную стрельбу":"Включить пробивающие стрелы");
  $("#Status").text=state.status|| (hero==="silencer"?"Доп. интеллект   +"+state.intel:open?"Нажмите, чтобы включить или снять":active?"Сначала изучите способность":"");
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
  if(s.fan&&!previewing&&typeof GameUI!=="undefined"){previewing=true;preview();}
 });
})();

