(function () {
    "use strict";
    var state, pending = false, ticket = 0;
    var descriptions = {
        item_gloves:"Скорость атаки",item_cloak:"Сопротивление магии",item_ring_of_health:"Восстановление здоровья",
        item_belt_of_strength:"Сила",item_robe:"Интеллект",item_boots_of_elves:"Ловкость",item_broadsword:"Урон с руки",
        item_void_stone:"Восстановление маны",item_vitality_booster:"Здоровье",item_energy_booster:"Мана",
        item_blink:"Скачок к выбранной точке",item_ultimate_orb:"Все атрибуты",
        item_boots:"Скорость передвижения", item_chainmail:"Броня", item_blades_of_attack:"Урон с руки",
        item_ogre_axe:"Сила", item_staff_of_wizardry:"Интеллект", item_lifesteal:"Вампиризм от атак",
        item_platemail:"Броня", item_hyperstone:"Скорость атаки", item_point_booster:"Здоровье и мана"
    };
    function click(panel, fn) { panel.SetPanelEvent("onactivate", fn); }
    function make(parent,type,cls) {
        var el = $.CreatePanel(type,parent,"");
        el.AddClass(cls);
        return el;
    }
    function label(parent,cls,text) { make(parent,"Label",cls).text = text; }
    function sync() { GameEvents.SendCustomGameEventToServer("raid_action",{action:"sync"}); }
    function send(action,slot,rev) {
        if (pending || state.rev !== rev) return;
        pending = true;
        var id = ++ticket;
        $("#Notice").text = "Ждём ответа…";
        GameEvents.SendCustomGameEventToServer("raid_action",{action:action,slot:slot,rev:rev});
        $.Schedule(2,function () {
            if (pending && ticket === id) { pending = false; sync(); }
        });
    }
    function card(s,i,shop) {
        var c = make($("#Cards"),"Panel","Card");
        if (shop) c.AddClass("Offer");
        var icon = s["icon"+i], price = s["price"+i], bought = !!s["owned"+i];
        label(c,"Tag",shop ? "ТОВАР  0"+i : "ДАР  0"+i);
        var img = make(c,shop ? "DOTAItemImage" : "DOTAAbilityImage","Icon");
        if (shop) {
            img.AddClass("Goods");
            img.itemname = icon;
            img.SetPanelEvent("onmouseover",function () { $.DispatchEvent("DOTAShowAbilityTooltip",img,icon); });
            img.SetPanelEvent("onmouseout",function () { $.DispatchEvent("DOTAHideAbilityTooltip",img); });
        } else img.abilityname = icon;
        label(c,"Name",s["title"+i]);
        label(c,"Desc",shop ? descriptions[icon] : s["desc"+i]);
        var b = make(c,"Button","Pick");
        var poor = shop && price > s.gold;
        b.enabled = !poor && !bought;
        label(b,"Action",!shop ? "Выбрать" : bought ? "Уже куплено" :
            poor ? "Не хватает "+(price-s.gold)+"  •  "+price : "Купить  •  "+price+" зол.");
        click(b,function () { send(shop ? "buy" : "choose",i,s.rev); });
    }
    var sockets=false;
    function gearCard(s,i) {
        var c=make($("#Cards"),"Panel","Card");
        c.AddClass("Offer"); c.AddClass("Equipment");
        var name=s["gear"+i], kind=s["kind"+i], rank=s["rank"+i];
        if (!name) {
            label(c,"Tag","СЛОТ  "+i);
            label(c,"Name","Нет предмета");
            label(c,"Desc","Купи предмет в лавке или перенеси его из рюкзака");
            return;
        }
        var img=make(c,"DOTAItemImage","Icon");
        img.AddClass("Goods"); img.itemname=name;
        label(c,"Name",$.Localize("#DOTA_Tooltip_ability_"+name));
        label(c,"Desc",rank ? ["","Урон","Броня","Скорость атаки"][kind]+"  •  "+rank+" / 3" : "◇  Свободная ячейка");
        ["edge","shell","tempo"].forEach(function(key,j) {
            var b=make(c,"Button","Socket");
            b.enabled=s.chips>0 && (!kind || kind===j+1) && rank<3;
            label(b,"Action",["+20 к урону","+4 к броне","+30 к скорости атаки"][j]);
            click(b,function(){ send(key,i,s.rev); });
        });
    }
    function show(on) {
        $("#Shade").visible = on;
        $("#Resume").visible = !on && (state.mode==="choose" || state.mode==="shop");
    }
    function render(s) {
        if (state && s.rev < state.rev) return;
        pending = false;
        state = s;
        var shop = s.mode==="shop", choose = s.mode==="choose";
        if(!shop) sockets=false;
        $("#Bonuses").text=(s.chips ? "Примочки  × "+s.chips+"  " : "")+
            (s.power ? "Урон +"+s.power+"  " : "")+(s.armor ? "Броня +"+s.armor+"  " : "")+(s.speed ? "Скор. атаки +"+s.speed : "");
        $("#Track").visible = true;
        $("#Progress").text = "РЕЙД   "+s.room+" / 4    •    ЖИЗНИ  "+s.lives;
        var hints = {wizard:"Подойди к Shitty Wizard",exit:s.direction+"  Врата в коридор",
            entry:"↑  Врата в первую комнату",countdown:"Приготовься к бою",
            corridor:"Лавочник слева  •  Врата впереди",
            choose:"Выбери дар волшебника",shop:"Лавка  •  "+s.gold+" зол.",won:"Огр побеждён",lost:"Жизни закончились"};
        $("#Task").text = hints[s.mode] || s.objective;
        var hall=s.mode==="corridor", done=s.mode==="exit", count=s.mode==="countdown";
        var parts=((hall ? s.upcoming : s.objective) || "").split(" • ");
        $("#Brief").visible = hall || done || count || s.mode==="entry" || s.mode==="won";
        $("#Chapter").text = done ? "КОМНАТА ПРОЙДЕНА" : hall ? "ДАЛЕЕ   /   "+(s.room+1)+" ИЗ 4" :
            s.mode==="won" ? "ЭТАП ПРОЙДЕН" : "КОМНАТА   "+s.room+" ИЗ 4";
        $("#RoomName").text = done ? "+"+s.reward+" золота" : s.mode==="won" ? "Огр побеждён" : parts[0];
        $("#Goal").text = done ? "+1 примочка  •  Врата в коридор открыты" : s.mode==="won" ? "Осталось жизней  •  "+s.lives : parts[1] || "";
        $("#Timer").visible=count;
        $("#Timer").text=String(s.seconds || "");
        $("#ReturnText").text = shop ? "Открыть лавку" : "Вернуться к дарам";
        show((shop || choose) && (!!s.open || $("#Shade").visible));
        $("#Cards").RemoveAndDeleteChildren();
        if (!shop && !choose) return;
        $("#Kicker").text = shop ? "КОМНАТА  "+s.room+"  ПРОЙДЕНА" : "SHITTY WIZARD";
        $("#Heading").text = shop ? "Лавка" : "Дар волшебника";
        $("#Detail").text = shop ? "В кошельке  •  "+s.gold+" зол." :
            s.count===1 ? "Подтверди дар, чтобы начать бой" : "Выбери одно улучшение до конца рейда";
        $("#TabText").text=sockets ? "К товарам" : "Примочки  •  "+(s.chips || 0);
        $("#Refresh").visible=!sockets;
        if(sockets) {
            $("#Heading").text="Примочки  × "+s.chips;
            $("#Detail").text="Выбери бонус под предметом. Повторный выбор повышает уровень.";
            for(var k=1;k<=6;k++) gearCard(s,k);
        } else for (var i=1;i<=s.count;i++) card(s,i,shop);
        $("#Controls").visible = shop;
        $("#Cards").style.width = shop ? "930px" : (s.count*309)+"px";
        $("#Refresh").enabled = shop && s.gold>=s.fee;
        $("#Fee").text = s.fee ? "Обновить  •  "+s.fee+" зол." : "Обновить бесплатно";
        $("#NextText").text = "Вернуться в коридор";
        $("#Notice").text = s.message || (sockets ? "Работают в шести активных слотах. При сборке другого предмета бонус теряется." : shop ? "Дальше  •  "+s.nextRoom.split(" • ")[0] : "После выбора откроются врата");
    }
    $("#Track").visible = false;
    click($("#Close"),function () { if(state.mode==="shop") send("close",0,state.rev); else show(false); });
    click($("#Resume"),function () { show(true); });
    click($("#Refresh"),function () { send("refresh",0,state.rev); });
    click($("#Sockets"),function(){ if(!pending){ sockets=!sockets; render(state); } });
    click($("#Next"),function () { send("close",0,state.rev); });
    GameEvents.Subscribe("raid_state",render);
    sync();
})();
