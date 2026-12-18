(function(){
 $("#Board").visible=false;
 $("#Start").SetPanelEvent("onactivate",function(){GameEvents.SendCustomGameEventToServer("winter_start",{});});
 GameEvents.Subscribe("winter_state",function(s){
    $("#Board").visible=true;
    $("#Start").visible=s.phase==="lobby";
    $("#Revive").visible=s.revive>0;
    $("#Revive").text=s.revive>0?"Ближайшее возрождение через "+s.revive+" с":"";
    $("#Chapter").text="ЗИМНИЕ ИСПЫТАНИЯ   /   0"+s.round;
    $("#Title").text=({won:"Победа команды",lost:"Команда пала"})[s.phase] || s.title;
    $("#Task").text=({lobby:"Выучите способности и соберите команду",fight:"Осталось врагов  •  "+s.left,prepare:"До старта  •  "+s.seconds+" с",rest:"Передышка  •  "+s.seconds+" с",won:"Оба испытания пройдены",lost:"Возрождений не осталось"})[s.phase];
    $("#Team").text="В строю  "+s.alive+" / "+s.count+"      Общие возрождения  "+s.lives;
 });
})();


(function(){
 const cards={
  bounty_hunter:["Сюрикен • урон на всём пути","Jinada • шанс получить зелье","Shadow Walk • обыск вблизи","Сыр • монеты лечат постепенно"],
  juggernaut:["Blade Fury • рывок вперёд","Blade Dance • три стойки","Дуэлянт • серия по одной цели","Вард • атаки лечат команду"],
  drow_ranger:["Лёд • оглушение за 3 стрелы","Gust • урон и ледяная стена","Multishot • пробивающая атака","Ярость • урон при потере здоровья"],
  silencer:["Проклятие • лечение союзников","Глефы • аура интеллекта","Last Word • цепь взрывов","Безмолвие • интеллект за смерти"]
 };
 let state=null,open=false;
 $("#Gifts").visible=false;
 for(let i=1;i<=6;i++){
  const n=i;
  $("#Gift"+i).SetPanelEvent("onactivate",function(){GameEvents.SendCustomGameEventToServer("winter_action",{slot:n});});
 }
 function render(){
  if(!state || !cards[state.hero])return;
  const hero=state.hero,j=hero==="juggernaut",d=hero==="drow_ranger";
  const flag=i=>String(state.flags).charAt(i-1)==="1";
  const active=(j&&flag(2))||(d&&flag(3)),dash=j&&flag(1);
  $("#Gifts").visible=open||active||dash||hero==="silencer";
  $("#GiftsTitle").visible=open;
  for(let i=1;i<=4;i++){
   $("#Gift"+i).visible=open;
   $("#Desc"+i).text=(flag(i)?"✓  ":"—  ")+cards[hero][i-1];
   $("#Gift"+i).SetHasClass("Chosen",flag(i));
  }
  $("#Gift5").visible=active;
  $("#Gift6").visible=dash;
  $("#Desc5").text=j?"Сменить стойку • "+["","контратака","защита","крит"][state.stance]:(+state.power?"Вернуть обычную стрельбу":"Включить пробивающие стрелы");
  $("#Status").text=hero==="silencer"?"Доп. интеллект   +"+state.intel:open?"Нажмите, чтобы включить или снять":active?"Сначала изучите способность":"";
 }
 GameEvents.Subscribe("winter_state",function(s){open=s.phase==="lobby";render();});
 GameEvents.Subscribe("winter_gifts",function(s){state=s;render();});
})();
