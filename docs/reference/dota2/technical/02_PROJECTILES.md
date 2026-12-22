# Снаряды, отскоки, лучи, moving AoE
[DECL] `ProjectileManager:CreateLinearProjectile(info)`, `CreateTrackingProjectile(info)`, `DestroyLinearProjectile(id)`, `ProjectileDodge(unit)`. [API index](api_index.csv). Поля info проверять по [api-types декларациям](https://github.com/ModDota/TypeScriptDeclarations/blob/df7722b560d5c616f7b2f6be42480aa5053baec8/packages/dota-lua-types/types/api-types.generated.d.ts).

| Механика | Рекомендация |
|---|---|
| Стрела/волна/крюк с прямой траекторией | LinearProjectile: vSpawnOrigin, vVelocity, fDistance, fStartRadius, fEndRadius, Source, Ability, фильтры цели, EffectName. `OnProjectileHit` / `OnProjectileHit_ExtraData` для попадания; конкретный вариант должен соответствовать ExtraData. |
| Самонаводящийся снаряд | TrackingProjectile: Source, Target, Ability, iMoveSpeed, EffectName, bDodgeable. На попадании проверять, что цель существует; завершение без цели тоже обработать. |
| Рикошет к цели | Новый tracking projectile на каждом прыжке; хранить cast id, число оставшихся прыжков, посещённые цели и правило повторного попадания. Не складывать состояние всех кастов на self без ключа. |
| Рикошет от стен/угол | Собственная серверная модель перемещения по сегментам; вычислить пересечение/отражение, не обещать автоматически отскакивающий linear projectile. Отделить nav collision от собственного sweep. |
| Луч | Серверная геометрия сегмента (`FindUnitsInLine` либо sweep по нескольким сегментам), один визуальный effect с CP начала/конца. `ApplyDamage` по заданному временному шагу, не частоте рендера. |
| Движущаяся зона | Thinker (`CreateModifierThinker`), либо scoped server timer. Центр из единого источника trajectory; hit policy once / interval / per pass. Particle следует за той же точкой. |

[CODE] [arrow.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota_addons/dark_carnival/scripts/vscripts/abilities/traps/arrow.lua#L17) — линейный снаряд ловушки, попадание отдельно вызывает damage/эффект. [aghanim_staff_beams.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/abilities/creatures/aghanim_staff_beams.lua#L1) — комплексный лучевой паттерн Aghanim; [modifier_aghanim_staff_beams_thinker.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/modifiers/creatures/modifier_aghanim_staff_beams_thinker.lua#L6) — отдельный thinker, не смешивать контроллер всего боя с экземпляром луча. [frosttoad_hop.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/0b74ceff8bfc4bfaef2ae8a2c0739cf4857477ef/game/dota_addons/winter2022/scripts/vscripts/abilities/creatures/frosttoad_hop.lua#L53) — поиск целей после прыжка, частицы при попадании.

## Архитектурный шаблон (PROPOSAL)
```lua
-- Контекст на каждый cast; ExtraData несёт только компактный числовой id.
local ctx = casts[extra.cast_id]
if not ctx then return true end -- устаревший снаряд после cleanup
if not target or target:IsNull() then
    -- закончить полёт или выбрать альтернативную цель по правилам способности
    return true
end
local id = target:entindex()
if not ctx.hits[id] then
    ctx.hits[id] = true
    -- Calculate/apply damage once; emit visual feedback on accepted hit.
end
-- return true/false согласно контракту конкретного projectile callback,
-- для linear true обычно означает прекратить снаряд; сверить на стенде.
```
Не оставлять cast state вечно: decrement открытых снарядов, абсолютный deadline и регистр encounter; callback проверяет generation. Не хранить handle в ExtraData, передавать id; таблица отдельно на сервере.

## Несовпадение изображения и урона
- Сначала зарегистрировать timestamp создания, speed, origin, distance, radius; ghost dummy и visual attachment не должны сдвигать hitbox относительно серверного центра без осознанной компенсации.
- Для длинной/быстрой зоны проверять swept segment между предыдущей и новой позицией, включая толщину. FindUnitsInRadius только в текущем центре может пропустить тонкое пересечение.
- При изменении размера эффекта сверить CP и фактический fStartRadius/fEndRadius; умножение ModelScale не обязано менять hitbox.
- Точки попадания tracking и визуальная дуга могут не совпасть с высотой земли; валидировать на подъёме колизея.
- Шахматный тест: 5 манекенов на оси и краях, один движется поперёк, один в invuln/за стеной; лог каждого hit id. Повторить с большим dt (нагрузка). Проверить смерть кастера, цели, reset комнаты.

## Применение
Sticky Bomb Techies: визуальный этап полёта, фиксация живой цели только по server collision, fuse с отменой на reset; не привязывать урон к окончанию частицы. Ringmaster мячи: список посещений/лимит рикошетов на cast, не на ability. Sven cleave wave: обычное событие атаки запускает linear projectile, не триггерить собственные атаки бесконечно. Lich: по chain frost отдельно решить, что является целью — герой, союзник, dummy, призыв; оставлять юнитам возможность контрплея.
