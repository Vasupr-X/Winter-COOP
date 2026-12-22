# Анимации, атаки и ИИ
[DECL] [API index](api_index.csv), [ModDota server](https://docs.moddota.com/lua_server/). [CODE] конкретные исходники ниже. Примеры с пометкой PROPOSAL не запущены в клиенте.

## Два разных способа атаковать
| Задача | Инструмент | Риск |
|---|---|---|
| Обычный удар с подходом, поворотом и attack point | `ExecuteOrderFromTable` (DOTA_UNIT_ORDER_ATTACK_TARGET), `MoveToTargetToAttack` | Частые новые приказы перезапускают/сбивают действия. |
| Принудительно провести механику атаки | `PerformAttack(target, useCastAttackOrb, processProcs, skipCooldown, ignoreInvis, useProjectile, fakeAttack, neverMiss)` | Не гарантирует совпадение с видимой анимацией; параметры меняют срабатывания/попадание. |
| Чистая способность, не атака | `ApplyDamage`, `FindUnitsInRadius`, модификатор | Не рассчитывать на обычные attack procs; правильно передать attacker/ability, flag и damage type. |

Нет магического флага «как обычная атака, но мгновенно и на ходу». Принудительный удар — отдельно спроектированное решение. Для move-attack Sven делай независимый attack scheduler с направлением, радиусом, cooldown и контролем рекурсии: не выдавать ATTACK_TARGET, если целью механики является свободное движение. У обычных атак отслеживать `OnAttackRecord`, `OnAttackLanded`, `OnAttackFail`, `OnAttackRecordDestroy`. Не использовать landed как сигнал запуска снаряда (особенно ranged). Для одноразовой логики ключ — attack record, а не кадр. Если атака вызывает новую атаку, защита от вложенного вызова + явное решение о procs; тест на cleave, orb, crit, bash, lifesteal. Источник: [исходники по тегу attacks](../pve/lua_index.csv), поиск PerformAttack; точная сигнатура ModDota в [api_index.csv](api_index.csv).

## Согласование с анимацией и ударом
- `StartGesture(ACT_DOTA_...)`, `StartGestureWithPlaybackRate`, `FadeGesture`, `RemoveGesture` работают с activity. Не каждый NPC имеет одну и ту же sequence. `AddActivityModifier` / `ClearActivityModifiers` меняют выбор варианта; осторожно с чужими модификаторами. Альтернатива через modifier `GetOverrideAnimation` и `GetActivityTranslationModifiers` при объявлении соответствующих свойств.
- `GetAttackAnimationPoint()` и KV AttackAnimationPoint дают отправную точку; фактическое время зависит от скорости, анимации и способности. Для обычной атаки лучше опереться на события движка, чем умножать значение KV вручную.
- Босс с авторским замахом: OnAbilityPhaseStart запускает телеграф и фиксирует направление/цель; OnAbilityPhaseInterrupted отменяет; OnSpellStart запускает эффект либо с созданием собственного impact timer. Если выбран custom hit, он происходит один раз при переходе фазы, а не в каждом think.
- [CODE] [pendulum_swing.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota_addons/dark_carnival/scripts/vscripts/abilities/traps/pendulum_swing.lua#L24) использует `GetCycle()`, узкие интервалы фазы анимации и пять точек крепления лезвий. Идея — наносить урон по фактической геометрии, с таблицей уже поражённых целей на один проход. Недостаток оригинала: звук привязан к узкому окну цикла; при большой dt может пропасть или повториться. Для своего кода хранить предыдущую фазу и детектировать пересечение порога, учитывать wrap 1→0.
- [CODE] [modifier_ogreseal_flop.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/modifiers/creatures/modifier_ogreseal_flop.lua#L37) показывает отдельную gesture для героя, override для NPC, снятие при Destroy и дугу прыжка. Это хорошая исходная точка для анимации Ogre.
- [CODE] [amoeba_boss_split.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/7964d56c3da3c4637a31d0e95319c8c2ba2e2cc4/game/dota_addons/dungeon/scripts/vscripts/abilities/amoeba_boss_split.lua#L5) показывает отдельный preview на cast phase с cleanup при прерывании. Изучить, но не копировать отсутствие явного ReleaseParticleIndex как универсальную практику.

## Поведение существ и выбор цели
[CODE] [shared.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/ai/shared.lua#L4) — общие видимые/невидимые цели, атакующие и кастовые orders, отслеживание последнего каста союзника. [ai_storegga.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/80bac95a98ba23cf1cd380fe528027a5a0dc403e/game/dota_addons/frostivus_2017/scripts/vscripts/ai/ai_storegga.lua#L17) — простой think босса с проверками перед кастом. [roshan.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/8fd06bf7863d0c875bfe339b23178b328dfcca56/game/dota_addons/diretide2020/scripts/vscripts/ai/roshan.lua#L21) — переключение между просьбой о конфете, атакой и возвратом. Это не Bot API: Bot scripts используют другое семейство Action_*.

PROPOSAL: состояние NPC
```text
SPAWN -> ACQUIRE -> CHASE -> WINDUP -> COMMIT -> RECOVER
              ^       |           |                 |
              +-------+-----------+-----------------+
                       RETURN / STUNNED / DEAD
```
Decision tick 0.15–0.35 s как начальная настройка, не свойство движка. Движение движка продолжается между решениями. Выбрать цель по угрозе, дистанции, видимости (+ штраф за недостижимость), сохранить до смерти, выхода из leash, потери видимости дольше grace или существенной разницы в score. Не заменять текущую цель, пока выполняется замах кастуемой способности, если конкретное умение не допускает retarget.

Минимальный авторский helper, серверный, непроверенный:
```lua
local function attackOrder(unit, target, state)
    if not unit or unit:IsNull() or not unit:IsAlive() then return end
    if not target or target:IsNull() or not target:IsAlive() then return end
    if unit:IsChanneling() or state.locked then return end
    local id = target:entindex()
    if state.lastTarget == id and unit:IsAttackingEntity(target) then return end
    local now = GameRules:GetGameTime()
    if now < (state.nextOrder or 0) then return end
    ExecuteOrderFromTable({
        UnitIndex=unit:entindex(), OrderType=DOTA_UNIT_ORDER_ATTACK_TARGET,
        TargetIndex=id, Queue=false
    })
    state.lastTarget=id
    state.nextOrder=now+0.25
end
```
Не считать helper полноценным ИИ: отдельно учесть chase, неудачу пути, controlled units, стан, forced target, очередь способностей. В журнале фиксировать причину order и текущий target; одинаковые приказы ограничивать. При касте с точкой: цель выбирается один раз, проверяется IsFullyCastable/IsInAbilityPhase у способности перед командой; для пересчёта использовать state.

## Проверка в Winter Coop
- Два врага и стена; цель неподвижная, затем движется; герой убегает. Число orders/s должно соответствовать решениям, не кадровой частоте.
- Melee/ranged и разные attack speed, промах, disarm, stun, invis, target death во время полёта.
- Сравнить ordinary attack и PerformAttack на одном противнике, затем c proc активным и выключенным; помечать каждый attack id.
- Sven: свободное движение, поворот конуса, смена цели, отсутствие двойного damage, поведение на нулевой атакуемой цели.
- Chen: приказы призывам выдаёт отдельный контроллер; не бороться с игроком за управление (проверять owner/policy); возврат по leash и anti-crowding.

## Конкретный аналог автономных атак на ходу
[CODE HIST] [modifier_aghsfort_wisp_autoattack.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/modifiers/creatures/modifier_aghsfort_wisp_autoattack.lua#L25): StartIntervalThink по ability special, поиск ближайших видимых врагов, единичный PerformAttack. В оригинале включены procs, skipCooldown и neverMiss; он проверяет отсутствие tether. Это не готовый код Sven: для Sven нужен конус, масштабирование частоты по attack speed и осознанный выбор neverMiss/skipCooldown. Не наследовать настройки из Wisp случайно.
