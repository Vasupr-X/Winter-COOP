from pathlib import Path
r=Path('work/raid11')
a=r/'game/dota_addons/raid_stage'
p=r/'content/dota_addons/raid_stage/panorama'
v=a/'scripts/vscripts'
def read(f):return Path(str(f).replace('raid11','raid10')).read_text(encoding='utf-8-sig')
def write(f,s):f.write_text(s,encoding='utf8')
def edit(f,*pairs):
 s=read(f)
 for x,y in pairs:
  assert x in s,x
  s=s.replace(x,y,1)
 write(f,s)
f=v/'raid/skills.lua'
s=read(f)
edit(f,(' local from=c:GetAbsOrigin()',' local from=c:GetAbsOrigin()\n c:EmitSound("Hero_Pudge.AttackHookExtend")'),('   local direction=flat(delta)','''   local direction=flat(delta)
   c:SetForwardVector(direction)
   c:EmitSound("Hero_Pudge.AttackHookRetract")'''),(s[s.index('    if not g.valid(target)'):s.index('   end)\n   -- The hero')],'''    local origin=c:GetAbsOrigin()
    local group={}
    for u,e in pairs(g.enemies) do
     if g.valid(u) then
      local v=u:GetAbsOrigin()-origin
      local d=v:Length2D()
      local dot=v.x*direction.x+v.y*direction.y
      if d<=320 and ((d<1 and u==target) or (d>=1 and dot>=d*0.707107)) then
       group[#group+1]={unit=u,boss=e.kind=="brute"}
      end
     end
    end
    if #group>0 then c:EmitSound("n_creep_OgreBruiser.Smash.Stun") end
    for _,entry in ipairs(group) do
     local u=entry.unit
     if u==target then g.hurt(c,u,({140,220,300,380})[self:GetLevel()],0.3) end
     if g.valid(u) and not entry.boss then slide(u,direction,500,0.35,100) end
    end
'''))
f=v/'raid/modifiers.lua'
s=read(f)
for key,prop,fn,val in [('edge','PREATTACK_BONUS_DAMAGE','PreAttack_BonusDamage',20),('shell','PHYSICAL_ARMOR_BONUS','PhysicalArmorBonus',4),('tempo','ATTACKSPEED_BONUS_CONSTANT','AttackSpeedBonus_Constant',30)]:
 m='modifier_raid_'+key
 s+=f"""
{m}=class({{}})
function {m}:IsHidden() return true end
function {m}:IsPurgable() return false end
function {m}:RemoveOnDeath() return false end
function {m}:DeclareFunctions() return {{MODIFIER_PROPERTY_{prop}}} end
function {m}:GetModifier{fn}() return self:GetStackCount()*{val} end
"""
write(f,s)
f=v/'addon_game_mode.lua'
edit(f,('0.10.0','0.11.0'),('"stone","slow","frog"','"stone","slow","frog","edge","shell","tempo"'),(' cast=nil impact(p)',' cast=nil impact(p) boss:EmitSound("n_creep_OgreBruiser.Smash.Stun")'),('function Precache(context)','''function Precache(context)
 PrecacheResource("soundfile","soundevents/game_sounds_creeps.vsndevts",context)
 PrecacheResource("soundfile","soundevents/game_sounds_heroes/game_sounds_pudge.vsndevts",context)'''),('local revision=0','''local revision=0
local gems,checkAt,lastSlots={},0,""
local keys={"edge","shell","tempo"}
local captions={"Урон","Броня","Скорость атаки"}
local function gear()
 local slots,total,ids={},{0,0,0},{}
 for i=1,6 do
  local it=hero:GetItemInSlot(i-1)
  ids[i]=it and it:entindex() or -1
  if it then
   local gem=gems[it]
   slots[i]=it
   if gem and (not it.IsMuted or not it:IsMuted()) then total[gem.kind]=total[gem.kind]+gem.rank end
  end
 end
 return slots,total,table.concat(ids,",")..":"..table.concat(total,",")
end
local function updateGear()
 local slots,total,sig=gear()
 if lastSlots==sig then return false end
 lastSlots=sig
 for i,key in ipairs(keys) do
  local name="modifier_raid_"..key
  local mod=hero:FindModifierByName(name)
  if total[i]>0 and not mod then mod=hero:AddNewModifier(hero,nil,name,{}) end
  if mod then mod:SetStackCount(total[i]) end
 end
 hero:CalculateStatBonus(true)
 return true
end'''),(' local shop=p.phase=="shop"',''' local slots,total=gear()
 data.chips=p.chips or 0
 data.power=total[1]*20 data.armor=total[2]*4 data.speed=total[3]*30
 local shop=p.phase=="shop"
 if shop then
  for i,it in pairs(slots) do
   local gem=gems[it]
   data["gear"..i]=it:GetAbilityName()
   data["rank"..i]=gem and gem.rank or 0
   data["kind"..i]=gem and gem.kind or 0
  end
 end'''),(' if not Stage.clear(player) then return end',''' if not Stage.clear(player) then return end
 if player.phase=="exit" then player.chips=(player.chips or 0)+1 end'''),('  if Stage.buy(player,i,give) then','  if Stage.buy(player,i,give) then\n   updateGear()'),(' elseif e.action=="refresh"',''' elseif player.phase=="shop" and (e.action=="edge" or e.action=="shell" or e.action=="tempo") then
  if updateGear() then stats("Инвентарь изменился. Выбери предмет ещё раз.") return end
  local it=i>=1 and hero:GetItemInSlot(i-1)
  if not it or (player.chips or 0)<1 then stats("Нужны предмет и свободная примочка") return end
  local kind=e.action=="edge" and 1 or e.action=="shell" and 2 or 3
  local gem=gems[it] or {kind=kind,rank=0}
  if gem.kind~=kind or gem.rank>=3 then stats("Ячейка занята") return end
  gem.rank=gem.rank+1 gems[it]=gem player.chips=player.chips-1
  updateGear()
  print("[Raid] socket "..it:GetAbilityName().." "..keys[kind].." level "..gem.rank)
  stats(captions[kind].." • уровень "..gem.rank)
 elseif e.action=="refresh"'''),(' local x=hero:GetAbsOrigin()\n if dist(x,center)>1460',''' if t>=checkAt then
  checkAt=t+0.35
  if updateGear() then revision=revision+1 stats() end
 end
 local x=hero:GetAbsOrigin()
 if dist(x,center)>1460'''))

edit(p/'layout/custom_game/raid.xml',('<Label id="Task" />','<Label id="Task" /><Label id="Bonuses" />'),('<Button id="Next">','<Button id="Sockets"><Label id="TabText" /></Button><Button id="Next">'))
f=p/'styles/custom_game/raid.css'
write(f,read(f)+"""
#Bonuses { color:#86e5ce; font-size:17px; margin-top:5px; }
#Sockets { width:240px; margin-right:12px; background-color:#403565; border-color:#c49dec; }
.Socket { height:32px; width:100%; margin-top:4px; }
.Socket Label { font-size:17px; }
.Equipment .Goods { width:62px; height:45px; margin:0px 0px 4px 0px; }
.Equipment .Name { font-size:18px; }
.Equipment .Desc { margin-top:2px; color:#d5b3ff; font-size:16px; }
""")
edit(p/'scripts/custom_game/raid.js',('    function show(on)', '''    var sockets=false;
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
    function show(on)'''),('$("#Track").visible = true;', '''if(!shop) sockets=false;
        $("#Bonuses").text=(s.chips ? "Примочки  × "+s.chips+"  " : "")+
            (s.power ? "Урон +"+s.power+"  " : "")+(s.armor ? "Броня +"+s.armor+"  " : "")+(s.speed ? "Скор. атаки +"+s.speed : "");
        $("#Track").visible = true;'''),('for (var i=1;i<=s.count;i++) card(s,i,shop);','''$("#TabText").text=sockets ? "К товарам" : "Примочки  •  "+(s.chips || 0);
        $("#Refresh").visible=!sockets;
        if(sockets) {
            $("#Heading").text="Примочки  × "+s.chips;
            $("#Detail").text="Выбери бонус под предметом. Повторный выбор повышает уровень.";
            for(var k=1;k<=6;k++) gearCard(s,k);
        } else for (var i=1;i<=s.count;i++) card(s,i,shop);'''),('s.message || (shop ?', 's.message || (sockets ? "Работают в шести активных слотах. При сборке другого предмета бонус теряется." : shop ?'),('    click($("#Next")','''    click($("#Sockets"),function(){ if(!pending){ sockets=!sockets; render(state); } });
    click($("#Next")'''),('done ? "Врата в коридор открыты"','done ? "+1 примочка  •  Врата в коридор открыты"'))
edit(r/'test_stage.lua',('function u:AddItemByName(n) self.item=n return n end','''local bag={}
 function u:GetItemInSlot(i) return bag[i] end
 function u:AddItemByName(n)
  local i=0 while bag[i] do i=i+1 end
  bag[i]={entindex=function() return i+11 end,GetAbilityName=function() return n end}
  return bag[i]
 end
 function u:swap() bag[0],bag[6]=bag[6],bag[0] end'''),('   local prev=p.stock','''   assert(state.chips==1)
   press("edge",1)
   assert(state.chips==0 and state.power==20*j and hero.mods.modifier_raid_edge.stack==j)
   hero:swap() frame() assert(hero.mods.modifier_raid_edge.stack==0)
   hero:swap() frame() assert(hero.mods.modifier_raid_edge.stack==j)
   local prev=p.stock'''),('cast(raid_reverse_hook)','''local function extra(x,y,kind)
 local u=unit("probe",Vector(x,y,0))
 u.SetContextThink=run u.SetAbsOrigin=target.SetAbsOrigin
 fx.enemies[u]={kind=kind or "pack"}
 return u
end
local front=extra(540,115)
local rear=extra(340,125)
local side=extra(370,-155)
local far=extra(800,0)
local ogre=extra(531,104,"brute")
local sounds={}
function h:EmitSound(key) sounds[#sounds+1]=key end
cast(raid_reverse_hook)
assert(front.pos.x==1040 and rear.pos.x==340 and side.pos.x==370 and far.pos.x==800 and ogre.pos.x==531)
assert(#sounds==3 and sounds[3]=="n_creep_OgreBruiser.Smash.Stun")
fx.enemies={[target]={kind="priest",captain=true}}
realprint("OK: cone, side, rear, range, boss, audio calls and item socket/backpack")'''))
edit(r/'test_ui.cjs',('console.log(','''$.Localize=x=>x;
state({mode:"shop",rev:8,open:1,room:1,count:6,gear1:"item_boots",kind1:0,rank1:0,chips:1,nextRoom:"Test"});
$("#Sockets").onactivate();
$("#Cards").children[0].children[3].onactivate();
assert.equal(events.pop().action,"edge");
console.log('''))

