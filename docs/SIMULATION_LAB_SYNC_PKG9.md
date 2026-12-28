# Simulation Lab Sync Note — Package 9 (`dev/r7-pkg9-dec28` @ `40f4d4b`)

**Цель:** передать команде Simulation Lab (`experiment/wc-simulation`, не тронутой в данном пакете) точный перечень обновлённых механик и чисто-Lua конфигов, готовых к прямому импорту в симуляционную среду без дублирования разработки.

- **Источник:** ветка `dev/r7-pkg9-dec28`, проверенный игровой коммит **`40f4d4be6e7242888fafab662f392169ef041efc`**.
- **Базовая ветка 8c (`dev/r7-pkg8-l3fixes` @ `29bd654`) и `experiment/wc-simulation` (`083125b`) не изменялись.**

---

## 1. Чисто-Lua модуль плотности волн (Zero-Engine-API, прямой `require()`)

- **Файл:** `files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/winter/encounters/density_cfg.lua`
- **Гарантия совместимости:** **0** вызовов Dota 2 API, **0** внешних `require()`, проверено в изолированной пустой среде (`setfenv(fn, {})`) в `check_all_encounters.lua`.
- **Содержимое:**
  - Сетка плотности Актов I–III (`getActProfile(act)`):
    - **Act I:** `totalPrimaryMin=200`, `totalPrimaryMax=300`, `waveSizeMin=50`, `waveSizeMax=70`, `liveCap=80`
    - **Act II:** `totalPrimaryMin=300`, `totalPrimaryMax=450`, `waveSizeMin=70`, `waveSizeMax=90`, `liveCap=100`
    - **Act III:** `totalPrimaryMin=450`, `totalPrimaryMax=600`, `waveSizeMin=90`, `waveSizeMax=110`, `liveCap=120`
  - Перекрытие волн (`overlap`: `enabled=true`, `minOverlapGapSec=4.5`, `overlapAliveRatio=0.65`, `overlapTimeSec=10.0` `[TRIAL_PARAM]`), `maxPendingSpawns = 96`.
  - Разделение учёта `primarySpawned` vs `summonedSpawned` (`isSummonKind(kind)`).
  - Экспериментальные флаги `[Э]` (`experimental.graniteTossMultiplier = 0.5`, флаги Meepo/Radigull = `false`).

## 2. Обновлённые контракты симулируемых механик (для синхронизации в Simulation Lab)

### Обычные столкновения и Директор (`winter/ai/director.lua`, `winter/encounters/world_state.lua`, `winter/encounters/director_api.lua`, `winter/ai/horde_ai.lua`)
- `WorldState`: добавлены поля `act`, `primarySpawned`, `summonedSpawned`, `liveCap`, `spawnRejections` и методы `setAct`, `recordSpawn`, `recordSpawnRejection`.
- `DirectorAPI`: `DEFAULT_LIMITS.maxPendingSpawns` увеличен с `32` до `96`; поддерживается `primaryBudgetRemaining`.
- `AIDirector`: подключён `density_cfg.lua` (`resolveLiveCap`, масштабирование волн `waveSizeMin..Max`, перекрытие волн, инкремент `ctx.state.wave` без дублирования `groupId`).
- `HordeAI` / `combat.lua` / `trolls.lua` / `stone.lua` / `bears.lua` / `forest.lua` / `mechanical_cfg.lua`:
  - **Волки:** аура Альфы тикает в ближнем бою всегда; малые волки следуют за Альфой и переназначаются; Вхул дальность `550`, кайт `250 -> ~350` за укрытием волков; Blood Wolf Bloodrage многоразовый (`self <=50%` иначе `alpha`) и мягкий анти-стак Blood Rite.
  - **Духи:** Ghost (`450`) и Wraith (`520`, замедление + MR 25) переведены в дальний бой (`ranged_stand`, без бесконечного кайта Вхула); Calling: `500 -> 2000` (`+150/с`, кламп `courtLimit`), `4 -> 14` духов (`+1/с`), `3–10 с`, без сжатия при выходе.
  - **Тролли:** активная запущенная/корнящая сетка переживает смерть кастера (отменяется только невыпущенный замах); Вор занимает позицию с `>=5` союзниками в прикрытии; Хиллер смещается к раненым кластерам.
  - **Каменные / Медведи / Лесные / Механические:** Tiny Slam швыряет големов по шкале Grow `100/75/50/25%` (Гранит `×0.5`, без рекурсии); Clap большого медведя будит спящих союзников до капа регена; у Грибов удалён `[И]` зелёный туман; Шишка — телеграфированный (`0.55с`) линейный не-самонаводящийся рикошет до первого промаха; Hoodwink ставит реальное дерево и кастует Bushwhack у реальных деревьев; увеличены дальности Cog (`1500`) и Rocket (`1850`).

### Все 7 боссов и Зеркальные копии (`winter/bosses/*`, `winter/ai/mirror_copies.lua`)
- **Elder Titan:** `echoStompWindup = 2.4s` (+50%), исправлено слипание 8 духов на 1 герое (`minSpiritStompSeparation = 720`, разделение `realAdjBlocked` / `sameCastAdjBlocked`, секторное распределение для 1/2/4 героев при сохранении связности и восстановления 32/64), добавлен базовый Cleave (`45%` `[TRIAL_PARAM]`).
- **Ogre Duo:** смерть любого огра навсегда снимает щит; ярость Громилы (+60 AS + 2 камня после удара smash); медленный уворачиваемый ледяной снаряд Мага (Frostbite 2с / пульс от Громилы); Frost Push толкает Громилу; соло-пульс Мага каждые 2.5с; дружеский стан Мага от smash; авто-Cold Embrace при `<5% HP` (3с, +25% HP, блок только физ. урона, авто-перезарядка после окончания без бесконечного рефреша).
- **Treant:** `Sprout` (кольцо реальных НЕзачаровываемых деревьев -> ровно 1 энт при разрушении ИЛИ истечении, 0 при смерти босса/очистке) + `Leech Seed` (движущийся радиус хила вокруг героя).
- **AA:** дальность `1200`, без преследования (`wcBehaviorHook`), Crystal Nova при смерти снеговика (радиус 300, замедление MS/AS, без Frostbite), полёт AA внутри Big Ice Blast, конфликт Cold Feet вынесен в `boneChillColdFeetEnabled = false`.
- **Jakiro:** поочерёдные головы Огонь/Лёд (`2.0с`), следы `1.5с` (Лёд — замедляющий Ice Wall без стана), круговой Icarus Dive (кольцо `10с`, пауза `5с`) + единый Dual Breath `360°` из центра.
- **Enigma:** слияние толкает **наружу** в радиусе `2500` (150 u/с, без стана), медленный Malefice (`450`, тик `1.20с`), деление обычных эйдолонов по атакам (слитые не делятся).
- **Razor:** Zeus `Arc Lightning` (чинит живые, не воскрешает мёртвые), фаза восстановления Ball Lightning (3 перелёта, ступенчатый хил `6/8/10%`, 7 других узлов заблокированы, разрушение занятого узла оглушает и прерывает перелёты), масштабируемая цепь атак `8->0` (на 0 узлах 4-й отскок может повторить цель кроме 3-й, без рекурсии).
- **Зеркальные копии:** анти-эксплойт скан стэша и выброшенных на всей карте предметов владельца с приоритетом дорогих слотов и маршрутизацией нейтралок (без конфискации предметов игрока).

### Критичные хуки героев и Drow Ranger (`addon_game_mode.lua`, `winter/second*.lua`, `winter/gifts.lua`)
- Восстановлена цепочка `ExecuteOrderFilter` (ожили Lich/Brewmaster/Earth Spirit/Lycan/BH/Profiler).
- `drow_ranger`, `wisp`, `silencer` переведены на быстрый тик `0.03s` (с защитой шага Silent Army и троттлингом `0.2s` скана).
- Переработаны все 4 подарка Drow Ranger (`G1` 3-шаровый снеговик + Frost DoT + чистый `pendingArrow`; `G2` Tusk `ice_shards`; `G3` не-ченнельный `1.75s` / 3 волны / управление курсором / ледяной след; `G4` атомарный Marksmanship без двойного прока).
