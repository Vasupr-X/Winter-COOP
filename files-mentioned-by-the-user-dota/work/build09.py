from pathlib import Path
r=Path('work/raid09')
a=r/'game/dota_addons/raid_stage'
p=r/'content/dota_addons/raid_stage/panorama'
v=a/'scripts/vscripts'
def edit(f,*pairs):
 s=Path(str(f).replace('raid09','raid08')).read_text(encoding='utf-8-sig')
 for x,y in pairs:
  assert x in s,x
  s=s.replace(x,y,1)
 f.write_text(s,encoding='utf8')
edit(v/'raid/stage.lua',('function S.shop(p)','''local extra={
 {"gloves","Перчатки",450},{"cloak","Плащ",600},{"ring_of_health","Кольцо здоровья",700},
 {"belt_of_strength","Пояс силы",450},{"robe","Мантия",450},{"boots_of_elves","Эльфийские сапоги",450},
 {"broadsword","Палаш",900},{"void_stone","Камень пустоты",700},{"lifesteal","Маска безумца",900},
 {"vitality_booster","Усилитель жизни",1000},{"energy_booster","Усилитель маны",800},
 {"blink","Кинжал скачка",2000},{"ultimate_orb","Идеальная сфера",1800}}
local function roll(p)
 local pool,seen={},{}
 local function add(row)
  if not seen[row[1]] and row[3]<=S.gold[p.room] then
   pool[#pool+1]=row seen[row[1]]=true
  end
 end
 local last=p.stock or {}
 for _,row in ipairs(last) do seen[row[1]]=true end
 local stock={}
 if not p.stock then stock[1]=S.stores[p.room][1] seen[stock[1][1]]=true end
 for _,group in ipairs(S.stores) do for _,row in ipairs(group) do add(row) end end
 for _,row in ipairs(extra) do add(row) end
 while #stock<6 do
  stock[#stock+1]=table.remove(pool,math.random(#pool))
 end
 p.stock=stock
end
function S.refresh(p)
 if p.phase~="shop" or p.gold<p.fee then return false end
 p.gold=p.gold-p.fee
 p.fee=p.fee+100
 roll(p)
 return true
end
function S.shop(p)'''),('p.phase="shop" return true','p.phase="shop" p.stock=nil p.fee=0 roll(p) return true'),('local row=S.stores[p.room][i]','local row=p.stock and p.stock[i]'),('{"lifesteal","Маска безумца",900},',''),('"morbid_mask"','"lifesteal"'))
edit(v/'addon_game_mode.lua',('0.8.0','0.9.0'),('shop and Stage.stores[p.room]','shop and p.stock'),('if shop then data.nextRoom','if shop then data.fee=p.fee data.nextRoom'),('Stage.stores[player.room][i]','player.stock[i]'),('i>3','i>6'),(' elseif e.action=="next"',''' elseif e.action=="refresh" and player.phase=="shop" then
  if Stage.refresh(player) then currency() stats("Новые товары") else stats("Недостаточно золота") end
 elseif e.action=="next"'''),('  a:SetLevel(1)','''  local original=base and hero:FindAbilityByName(base)
  a:SetLevel(original and original:GetLevel() or 1)
  if original and original:GetCooldownTimeRemaining()>0 then a:StartCooldown(original:GetCooldownTimeRemaining()) end'''),('local lv=math.min(a:GetMaxLevel(),i<3 and 4 or 2)','local lv=math.min(a:GetMaxLevel(),name=="pudge" and i==1 and 3 or i<3 and 4 or 2)'),(' g:SetDaynightCycleDisabled(true)',''' g:SetDaynightCycleDisabled(true)
 GameRules:SetTimeOfDay(0.5)
 if g.SetFogOfWarDisabled then g:SetFogOfWarDisabled(true) end
 if g.SetUnseenFogOfWarEnabled then g:SetUnseenFogOfWarEnabled(false) end'''),('center,1900,0.35','center,3100,0.5'))
edit(a/'scripts/npc/npc_abilities_custom.txt',('"9"','"18 15 12 9"'),('"MaxLevel" "1"','"MaxLevel" "4"'),('"22"','"60 40 22"'),('"MaxLevel" "1"','"AbilityType" "DOTA_ABILITY_TYPE_ULTIMATE"\n  "MaxLevel" "3"'))
edit(v/'raid/skills.lua',('g.hurt(c,target,380','g.hurt(c,target,({140,220,300,380})[self:GetLevel()]'),('local base=725','local base=({525,725,925})[self:GetLevel()]'))
for f in (a/'resource').glob('*.txt'):
 edit(f,('380 магического','140/220/300/380 магического'),('725 магического','525/725/925 магического'))
edit(r/'test_stage.lua',('GetMaxLevel=function() return 4 end','GetMaxLevel=function() return 4 end,GetLevel=function() return 3 end,GetCooldownTimeRemaining=function() return 0 end'),('state.count==3','state.count==6'),('   press("next",0)','''   local prev=p.stock
   local before=p.gold
   press("refresh",0)
   assert(p.fee==100 and p.gold==before and #p.stock==6)
   for _,x in ipairs(prev) do for _,y in ipairs(p.stock) do assert(x[1]~=y[1]) end end
   press("refresh",0)
   assert(p.gold==before-100)
   press("next",0)'''),('p.phase="shop" p.gold=499','p.phase="exit" S.shop(p) p.gold=499'),('a.OnSpellStart({GetCaster','a.OnSpellStart({GetLevel=function() return a==raid_reverse_hook and 4 or 2 end,GetCaster'))

edit(p/'layout/custom_game/raid.xml',('<Button id="Next">','<Panel id="Controls"><Button id="Refresh"><Label id="Fee" /></Button><Button id="Next">'),('id="NextText" /></Button>','id="NextText" /></Button></Panel>'))
edit(p/'scripts/custom_game/raid.js',('item_morbid_mask','item_lifesteal'),('item_boots:', '''item_gloves:"Скорость атаки",item_cloak:"Сопротивление магии",item_ring_of_health:"Восстановление здоровья",
        item_belt_of_strength:"Сила",item_robe:"Интеллект",item_boots_of_elves:"Ловкость",item_broadsword:"Урон с руки",
        item_void_stone:"Восстановление маны",item_vitality_booster:"Здоровье",item_energy_booster:"Мана",
        item_blink:"Скачок к выбранной точке",item_ultimate_orb:"Все атрибуты",
        item_boots:'''),('var c = make($("#Cards"),"Panel","Card");','''var c = make($("#Cards"),"Panel","Card");
        if (shop) c.AddClass("Offer");'''),('$("#Next").visible = shop;', '''$("#Controls").visible = shop;
        $("#Cards").style.width = shop ? "930px" : (s.count*309)+"px";
        $("#Refresh").enabled = shop && s.gold>=s.fee;
        $("#Fee").text = s.fee ? "Обновить  •  "+s.fee+" зол." : "Обновить бесплатно";'''),('click($("#Next"),','click($("#Refresh"),function () { send("refresh",0,state.rev); });\n    click($("#Next"),'))
edit(p/'styles/custom_game/raid.css',('#Cards { flow-children:right;', '#Cards { flow-children:right-wrap;'),('.Desc { height:fill-parent-flow(1); font-size:18px; }','''.Desc { height:fill-parent-flow(1); font-size:18px; }
#Controls { horizontal-align:center; flow-children:right; }
#Refresh { width:280px; margin-right:12px; }
.Offer { height:249px; padding:12px; margin-bottom:10px; }
.Offer .Tag { visibility:collapse; }
.Offer .Goods { margin:2px 0px 8px 0px; width:92px; height:67px; }
.Offer .Name { font-size:21px; }
.Offer .Desc { margin-top:5px; }
'''))
edit(r/'test_ui.cjs',('return {children','return {style:{},children'),('price1:500,price2','fee:0,price1:500,price2'),('$("#Next").onactivate();','''$("#Refresh").onactivate();assert.equal(events.pop().action,"refresh");
state({mode:"shop",count:6,fee:100,gold:0,nextRoom:"Test",room:1,rev:5});
assert(!$("#Refresh").enabled && $("#Cards").children.length===6);
$("#Next").onactivate();'''))

f=v/'addon_game_mode.lua'
f.write_text(f.read_text(encoding="utf8").replace("player.room==1 and i==1 and hero:HasItemInInventory",'player.stock[i] and player.stock[i][1]=="boots" and hero:HasItemInInventory'),encoding="utf8")
