# Motion controllers, навигация, перемещения и динамическая арена
[DECL] [API index](api_index.csv). [CODE] [modifier_ogreseal_flop.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/modifiers/creatures/modifier_ogreseal_flop.lua#L37) — образец двух контроллеров. В нём horizontal обновляет XY/velocity, vertical вычисляет Z параболы + ground height; damage вызывается на приземлении; motion снимается в OnDestroy. Важно: блок CanFindPath там закомментирован — **не считать его включённой проверкой**.

## Контроллеры
- LinkLuaModifier с `LUA_MODIFIER_MOTION_HORIZONTAL`, `LUA_MODIFIER_MOTION_VERTICAL` или `LUA_MODIFIER_MOTION_BOTH`; `ApplyHorizontalMotionController`, `ApplyVerticalMotionController` возвращают bool. На отказе завершать действие, убрать уже применённую часть. Не назначать второй контроллер на ту же ось без явного приоритета/политики.
- `UpdateHorizontalMotion(me, dt)` / `UpdateVerticalMotion(me,dt)`: одна запись XY и одна Z, единицы в секунду, учитывать dt. `OnHorizontalMotionInterrupted` / `OnVerticalMotionInterrupted`: очистить/прервать, не продолжать бить после отмены. Снимать свой контроллер `RemoveHorizontalMotionController(self)`, `RemoveVerticalMotionController(self)`.
- Не задавать SetAbsOrigin/SetOrigin ещё из отдельного AI think, damage filter или таймера того же NPC. Если столкновение требует коррекции, делегировать её owner контроллеру.
- `FindClearSpaceForUnit(unit, pos, true)` — уместно после телепорта/финала перемещения, не каждый тик. `ResolveNPCPositions` — situational separation, не заменяет навигацию. Места приземления проверить на walkable/blocked.
- `GridNav:IsTraversable`, `IsBlocked`, `CanFindPath` применимы к nav; это не физический trace по текущему мешу. Для пропасти/тонкой дорожки нельзя считать визуальную поверхность гарантией доступности. Проверять высоту `GetGroundHeight` / `GetGroundPosition`. 
- `MODIFIER_STATE_NO_UNIT_COLLISION` — взаимодействие с другими units, не разрешение пересекать любые map blockers; `SetNeverMoveToClearSpace` имеет риск застревания. `SetHullRadius` и model scale — разные параметры.

## Авторский минимальный controller-каркас (PROPOSAL, не готовая способность)
```lua
function modifier_wc_dash:OnCreated(kv)
    if not IsServer() then return end
    self.dir = self:GetParent():GetForwardVector()
    self.speed = tonumber(kv.speed) or 600
    if not self:ApplyHorizontalMotionController() then self:Destroy() end
end
function modifier_wc_dash:UpdateHorizontalMotion(me,dt)
    local p = me:GetOrigin() + self.dir*self.speed*dt
    if GridNav:IsBlocked(p) or not GridNav:IsTraversable(p) then
        self:Destroy()
        return
    end
    me:SetOrigin(p)
end
function modifier_wc_dash:OnHorizontalMotionInterrupted() self:Destroy() end
function modifier_wc_dash:OnDestroy()
    if not IsServer() then return end
    local me = self:GetParent()
    if me and not me:IsNull() then
        me:RemoveHorizontalMotionController(self)
        if me:IsAlive() then FindClearSpaceForUnit(me, me:GetOrigin(), true) end
    end
end
```
Дополнить ограничением дистанции, duration, проверкой swept path и source token. Для скольжения и броска нужны отдельные policy re-cast, остановки, смерти, возврата. Проверка точки каждый кадр не гарантирует непрерывную коллизию на большом шаге.

## Разрушаемые props и меняющиеся комнаты
[CODE] [breakable_container.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/7964d56c3da3c4637a31d0e95319c8c2ba2e2cc4/game/dota_addons/dungeon/scripts/vscripts/abilities/breakable_container.lua#L1); [breakable_container.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/abilities/breakable_container.lua#L1) — способ связать разрушаемый контейнер с intrinsic modifier. [encounter_primal_beast.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/encounters/2021/encounter_primal_beast.lua#L378) — закрытие ворот как часть encounter. [pendulum_trap_trigger.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota_addons/dark_carnival/scripts/vscripts/traps/pendulum_trap_trigger.lua#L1) — связь map trigger и scripted hazard. [FGD текущей игры](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota/dota.fgd) — определения Hammer entities и inputs; прочитать конкретный classname, не угадывать input.

Решение для зимнего колизея:
1. Уровень хранит постоянную nav-геометрию, варианты препятствий/ворот спроектированы заранее. Держать отдельные сущности: visual prop, collision/blocker, триггер, damageable proxy (если надо). Связать name/tag в реестре арены.
2. Изменение состояния атомарно: telegraph → вывести игроков из опасного объёма/задать правило падения → изменить blocker + визуальную фазу → обновить доступные spawn и path tests → возобновить AI.
3. Для разрушаемой вещи NPC-proxy принимает damage, а при смерти выполняет одно событие (отдельно анимация разлома и drop). Не полагаться на уничтожение arbitrary prop через ApplyDamage. Для модели + scripted map input выбрать entity и input из FGD/Hammer.
4. Загрузить фазы арены предварительно, не пытаться runtime-компилировать Hammer nav mesh. Возможность менять конкретный blocker на ходу — проверить экспериментом; скрытие модели не обязано менять навигацию.
5. Freeze/rebuild/cleanup: хранить state с generation, исключить спавн внутри нового препятствия, очистить старые модификаторы и снаряды. Серверный лог: gate state, path probe start>end, result, stuck positions.
6. Мини-тест: 4 героя, 3 врага, узкий проход, gate closed/open/closed; проверить пути в двух направлениях, floor height, возврат AI, врезание/застревание. Принудительное перемещение через gate — отдельный сценарий. Такой же тест для трёх волн после изменения арены.

## Диагностика дрожания
Если дедлок/застревание: отключить AI order loop, затем отдельно контроллер, затем collision avoidance; включать по одному. Логировать позицию и motion owner по времени, а не всю сцену. Если unit вплотную к другому постоянно добирается до одной точки, дать slot/stop radius и hysteresis. Если камера дрожит только клиентски, сравнить серверные координаты, latency и локальный клиент. Не пытаться лечить всё ежетиковым FindClearSpace.

## Конкретные Hammer entities, проверенные по текущему FGD
- [point_simple_obstruction, строки 558–572](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota/dota.fgd#L558-L572): StartDisabled, block_fow, team_blocked; inputs Toggle, Enable, Disable. Это прямой кандидат для ворот, проверка nav на текущем клиенте остаётся обязательной.
- [trigger_dota_pressure_plate, строки 1380–1402](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota/dota.fgd#L1380-L1402): нативная плитка с привязанным prop_dynamic модели models/props_structures/ancient_trigger001.vmdl. Свойства any_unit_can_press, latching, filtername; outputs OnStartTouchAll/OnEndTouchAll, а также индивидуальные. Комментарий FGD указывает IsPressed() для чтения состояния; этот метод нужно проверить в runtime. Особенно применимо к стартовым четырём плиткам Winter Coop. Включение any_unit_can_press изменит правила для summons и врагов, не включать случайно.
- [func_dota_nav_blocker, строки 1518–1527](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota/dota.fgd#L1518-L1527): блокирует gridnav в заданном объёме. FGD не объявляет Enable/Disable именно для этого класса, не переносить inputs point_simple_obstruction автоматически.
- [ent_dota_tree, строки 541–556](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota/dota.fgd#L541-L556): дерево с CutDown, CutDownForever, GrowBack. Может быть постановочным элементом снежной арены; проверить взаимодействие nav/FoW и конкретный tree model.
