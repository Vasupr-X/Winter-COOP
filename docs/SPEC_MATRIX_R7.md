# Winter Coop — R7 Specification Compliance & Defect Fix Matrix

Base commit: `1388629158b5d0c3a44eccba0668f537d4b05e16` (`origin/chore/knowledge-base-r7`)
Working branch: `feat/r7-reworks-and-polish`
Source of Truth: `Winter_Coop_Knowledge_Base.md` Chapter 17 (R7, Dec 24, 2026 + Io confirmation 18:53 MSK) + `docs/research/Crumbling_Island_Arena_Technical_Research.md`

Verification labels: `S` = Static syntax/balance/reference check (passed here); `U` = Pure-Lua self-test prepared in `Activate()`; `T` = Real Dota 2 gameplay verification (pending local client run — NOT yet claimed).

| # | R7 Item / Defect | Ref | Root Cause / Action Taken | Verification |
|---|---|---|---|---|
| 1 | 5 New Bosses & Mirror Copies only auto-attacked | §17.2 | Fixed reversed `onTick(mgr, encState, dt, world)` signature in `elder_titan`, `ancient_apparition`, `jakiro`, `enigma`, `razor`, `mirror_copies` | `S`, `U` (pending `T`) |
| 2 | Progression/Economy/Shop disconnected from live match loop | §17.2 | Wired `Progression`, `Economy`, `NPCs`, `CommonGifts`, `Duels`, and `Run.handleWipe` (1st-wipe rescue / 2nd-wipe defeat) into `addon_game_mode.lua` | `S`, `U` (pending `T`) |
| 3 | PlayerProfiler had no live PvE input stream | §17.2 | Wired real-time PvE cast/attack observation into `winter/trace.lua` feeding `Profiler.shared` independently of verbose `T.on` | `S`, `U` (pending `T`) |
| 4 | Tinker fast rocket tunneling between ticks | §17.2, CIA §3 | Added `winter/spatial.lua` analytical `segmentCircleHit`/`firstSweptHit` and upgraded `mechanical.lua` `checkRocketHit` | `S`, `U` (pending `T`) |
| 5 | Elder Titan invisible chasms & single-line collapse | §17.2, CIA §4 | Upgraded `elder_titan.lua` with `Spatial.hasFloorSupport`, `point_simple_obstruction` blockers, chasm FX, all-line collapse & full cleanup restore | `S`, `U` (pending `T`) |
| 6 | Primal Beast heavy Trample landing & Rock Throw bounce | §17.3.1 | 3× Trample landing stomp + enemy push + heavy SFX/VFX; 2nd Rock Throw bounce extended 1.25× `[П]` | `S` (pending `T`) |
| 7 | Sven Storm Hammer bounces & zero extra mana | §17.3.2 | Strictly 4 additional bounces flying from previous impact point `q`, 0 extra mana, 50% ally effect, Scepter safe | `S` (pending `T`) |
| 8 | Pudge Rot rework & Pudge Junior exact level/skills | §17.3.3 | Passive Rot aura (no self-dmg) + active gas burst & 6s stationary cloud; Junior strictly matches father's level & learned-only abilities | `S` (pending `T`) |
| 9 | Lycan Frenzy on Howl, 600r normal-wolf save, FI Pounce dmg | §17.3.4 | Moved Frenzy trigger to `lycan_howl`, 600r normal-wolf sacrifice, Pounce bonus uses regular Feral Impulse bonus | `S` (pending `T`) |
| 10 | Earth Spirit Remnant roll dmg & 15%→44% stone decay | §17.3.5 | Roll contact adds bonus roll dmg (no duration extend); auto-attack stones decay 15%/hit to 44% floor + 40% lifesteal | `S`, `U` (pending `T`) |
| 11 | Juggernaut Ward 3rd hit/ally, detached Blade Fury arc, Omnislash | §17.3.7 | Per-ally 3-attack counters scaled to Ward base heal; detached `juggernaut_blade_fury` Bezier curve + live return (no sword model); 4 charges `[П]` | `S` (pending `T`) |
| 12 | Templar Assassin Psi Blades wall spill-only + 4s CD | §17.3.8 | Wall spawns ONLY when Psi Blades spill hits a secondary enemy, with 4.0s internal CD `[П]` | `S` (pending `T`) |
| 13 | Drow 3-sphere Snowman, «П» Gust wall, Sliding Multishot | §17.3.9 | 3 vertical spheres stacked cleanly; «П»-shaped Tusk Ice Shards; Backwards Sliding Multishot Gift 3; Multishot NEVER triggers Marksmanship | `S` (pending `T`) |
| 14 | Faceless Void MK-soldier copies, Reverse walk, Pulse removed | §17.3.10 | Unselectable soldier state, Reverse returns existing copies to pre-walk positions, longer Time Zone, Gift 2 Pulse removed | `S` (pending `T`) |
| 15 | Silencer Last Word diminishing chain & Silent Army ext | §17.3.11 | Unique `chainId` 100/50/25% capped at 200% `[П]`; voluntary move ext +0.25s/300u capped at +1.5s `[П]` | `S`, `U` (pending `T`) |
| 16 | Puck 1st-swap-only Orb refresh & Dream Coil origin pull | §17.3.12 | Only 1st Jaunt refreshes Orb duration; subsequent swaps preserve remaining time; final Coil pulse pulls to cast origin | `S` (pending `T`) |
| 17 | Lich visible Chain Frost orb & dead-target orbit | §17.3.13 | Added glowing ice orb entity + continuous orbit around dead target's position keeping manual next-target cast active | `S` (pending `T`) |
| 18 | Chen visible Penitence VFX & widened army spacing | §17.3.14 | Native `chen_penitence_proj.vpcf` + sounds; staggered loose 370/480u formation keeping 4-state FSM & 1200 leash | `S` (pending `T`) |
| 19 | Techies Gift 4 Mine Pinball Knockback | §17.3.15 | Replaced nuclear waves with distance-scaled mine knockback (`1250 u/s`, `120%` radius, `+15%` nearest-mine steering, anti-loop) | `S`, `U` (pending `T`) |
| 20 | Brewmaster Clap knockup, 10% DR/Stagger/7 SFX, Shells & Innate | §17.3.16 | Walrus-Punch Clap + self-knockback; 10% DR + Drunken Stagger + 7 distinct sounds; 75/50/25% + Scepter Void 5% shells; 30%/50% Delayed Damage innate | `S` (pending `T`) |
| 21 | Io Multi-Tether 150%, Empathy 70/30 & Portal Pair (18:53 MSK) | §17.3.17 | Full `winter/io_r7.lua` + `support.lua`: controllable 3 links (150% split), exact 70/30 damage/duration Empathy (zero recursion), Portal Pair + 300+400=700 spatial Tether & exit lockout | `S`, `U` (pending `T`) |
| 22 | R7 Snowflakes Conflict Map & Truthful Panorama Cards | §17.6, §17.4 | Excluded cancelled R6 snowflakes via `Snowflakes.R7_EXCLUDED`; updated `winter.js` cards & added R7 diagnostic actions | `S`, `U` (pending `T`) |

## Локальная интеграция 55570d7 — границы проверки

Статусы ниже уточняют отчёт удалённой ветки. U относится только к конкретным автономным сценариям. Движок не запускался.

| Область | Проверка | Остаток |
|---|---|---|
| Сборка | 131 файл Lua 5.1, статические require, баланс скобок NPC KV, node --check, штатная компиляция JS. SHA-256 совпал для 148 игровых и 9 редакторских файлов | Проверить загрузку в клиенте и доступность вкладок |
| §17.2 | Сигнатуры пяти боссов и копий сверены с manager. Автономно прошли AI, R6, R7 и encounters.check_encounters | Фазы, выходы, стек приказов, хват гряволов, смерть и переходы проверить в игре |
| Копии | Запись частот конкретных применений проверена Lua. Исполнитель учитывает доступные предметы и заклинания | Не гарантирована корректность сложных целей, векторных заклинаний и полнота имитации |
| Экономика | Согласованы переходы R6, награды, магазин, расчёты NPC, убран вызов отсутствующего tickGuardianGolem | Неполная мини-игра и дуэли. Сквозной путь покупок, NPC и фактического применения всех снежинок не подтверждён |
| §17.3 и §17.5 | Автономно проверены пересечения, остаточный радиус, опора, расчёт отбрасывания Techies, деление урона и расстояния Io, блокировка повторного входа | Не подтверждены все 18 комплектов, эффекты, приказы и серверные значения. Эмпатия использует восстановление после урона, проверить летальный удар. Общая геометрия не означает перенос всех нативных снарядов |
| §17.6 | Исправлены ID, проверены 12 типов Void, блокировка роста Io, сохранение обычного E. Не выдавать старые Relocate с портальным подарком | Требуют согласования привязки Brewmaster, Relocate и правила импульса. Исторический объём R6 не равен активному пулу |

### Ручная проверка

Запуск из консоли — dota_launch_custom_game winter_coop winter_coliseum

В чате включить -wc log on, затем -wc heroes и -wc hero wisp. В разделе героев выполнить проверки Эмпатии и Tether, в отладке — swept. Проверить реальные связи и порталы отдельно. Сравнить обычное столкновение -wc encounter bears с включённым и выключенным режиссёром. После -wc boss stop проверить -wc boss boss_elder_titan, -wc boss restart и отдельно -wc boss boss_mirror_copies. Для полного цикла начать новый матч без принудительного запуска боя.
