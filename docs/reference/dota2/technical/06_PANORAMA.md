# Panorama: универсальный стенд Winter Coop
[DECL] [Lua/Panorama API index](api_index.csv), [ModDota Panorama declarations](https://github.com/ModDota/TypeScriptDeclarations/blob/df7722b560d5c616f7b2f6be42480aa5053baec8/packages/panorama-types/types/api.d.ts). 
[CODE] [aghanim_ability_upgrade_interface.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/aghanim_ability_upgrade_interface.lua#L3) — обработка клика и публикация upgrades; [map_encounter.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/e793776d4038bc76f48779af9bf009db19d64247/game/dota_addons/aghanim/scripts/vscripts/map_encounter.lua#L580) — CustomNetTables для состояния комнаты; [events.lua](https://github.com/SteamTracking/GameTracking-Dota2/blob/5a049b392a440684bc0501452aa01e951963357f/game/dota_addons/hero_demo/scripts/vscripts/events.lua#L1) — игровые demo действия. Эти файлы позволяют сверить server side, не являются полноценным современным Panorama toolkit. Valve Developer Community в этой сессии отвечала защитной страницей; не утверждается, что прямые статьи прочитаны.

## Архитектура
- Layout XML, CSS, JS в content/dota_addons/<addon>/panorama, manifest подключает панель к HUD. Проверить фактическую структуру репозитория и способ компиляции; не создавать параллельный HUD.
- `GameEvents.SendCustomGameEventToServer` для запросов; `CustomGameEventManager:RegisterListener` на Lua. Server определяет PlayerID/identity, доступ к debug, допустимые enum/значения. Данные из UI — недоверенные.
- `CustomNetTables:SetTableValue` публикует состояние (ключи нужных таблиц задаются в custom_net_tables.txt); Panorama `CustomNetTables.GetTableValue`, `SubscribeNetTableListener` получают initial snapshot и изменения. Не путать data sync и одноразовые game events; таблицы реплицируются клиентам, не хранить там скрытый AI plan или секрет.
- `Send_ServerToPlayer` для персонального тестового результата; `Send_ServerToAllClients` только если общий. Никаких клиентских команд произвольного выполнения Lua.
- `$.CreatePanel`, `$.Schedule` / `$.CancelScheduled`; при закрытии UI не плодить subscriptions, таймеры, динамические панели. API отписки сверить по декларациям. Refresh UI только при изменениях/редком таймере счётчика.

## Предложение: Winter Coop Debug Panel
Одна панель, которая вызвает уже существующие `-wc` command handlers через общий backend. Не дублировать реализацию команд. 
| Секция | Действия | Диагностика |
|---|---|---|
| Encounter | выбрать раунд, restart, next, pause спавна, force cleanup | state, gen, alive/queued, spawn timer |
| Unit lab | выбрать unit/model из сокращённого списка, spawn one / 10, команда move/attack/cast, kill | entindex, role, owner, motion state, target, attack record |
| FX lab | выбрать известный particle path, attach type, указать CP (0..n согласно проверенному коду), play/stop | particle id, resource source, attachment lookup результат |
| Build | герой, lvl, предметы, gifts, aghs/shard по существующим debug actions | snapshot статов и active modifiers |
| Log | enable/mark, выбрать канал, скопировать id случая | последние N событий, server timestamp, причины отказа |
| Network | read-only view на 4 игрока / test connection | игрок/entindex, authoritative state revision, ping если реально доступен |

## Пример связки (PROPOSAL, непроверенный)
Lua:
```lua
CustomGameEventManager:RegisterListener("wc_debug_action", function(source, data)
    local pid = tonumber(data.PlayerID)
    if not pid or not WC_Debug:IsAllowed(pid, source) then return end
    -- IsAllowed и Dispatch - свои функции. Должны проверять реальные полномочия
    -- и соответствие player/source, инструментально в локальном режиме.
    local action = WC_Debug.Handlers[data.action]
    if not action then return end
    action(WC_Debug, pid, data)
end)
-- Публиковать только публичное / разрешенное состояние. 
CustomNetTables:SetTableValue("wc_debug", "encounter",
    {generation=42, state="active", alive=12})
```
JS:
```js
function requestAction(action, value) {
    GameEvents.SendCustomGameEventToServer("wc_debug_action", { action, value });
}
function renderState(value) {
    if (!value) return;
    $("#Status").text = value.state + " / alive: " + value.alive;
}
renderState(CustomNetTables.GetTableValue("wc_debug", "encounter"));
CustomNetTables.SubscribeNetTableListener("wc_debug", function(table, key, value) {
    if (key === "encounter") renderState(value);
});
```
Не хардкодить gen 42 и alive 12 в рабочем коде, это только пример сообщения. Пример не включает XML/CSS — использовать текущую панель проекта.
Проверить: два клиента одновременно, неавторизованный запрос, неверный hero id, spam, duplicate click, reconnect, старый gen, закрытие/открытие панели, повторная подписка. Состояние после команды сверять с серверным логом, не по устаревшей Panorama label.

## Быстрый workflow для агента
Предлагать изменение + ручную команду и ожидаемый результат. Пользователь запускает тест, прикладывает лог/видео. Агент получает минимальный checkpoint и сравнивает с expected; не тратить лимит на неоднократные самостоятельные полные запуски.
