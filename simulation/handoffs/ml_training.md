# Simulation Lab Individual Handoff — ML Training & Zero-Shot Benchmark (`ml_training.md`)

*(Formatted strictly per `simulation/docs/LAB_HANDOFF_REGULATION.md` §3 — 15 mandatory sections. Zero secrets/tokens.)*

---

## 1. Назначение агента, актуальная задача и критерии завершения
- **Роль:** Track P2-D — Zero-Shot Control-Group Benchmark Engineer (`ml_training`).
- **Задача (Owner Mandate §8 Priority 6):** Провести строгий честный zero-shot замер замороженной контрольной группы Package 8c (`sim-lab/pkg8c-baseline-stage9`) + скриптовых baseline-политик в обновлённой среде Package 9 (`density_cfg.lua`, §3/§3.1 Boss CC & slow immunity, §4 Mirror Copy hero CC, §5.1 Chen fail-closed allowlist, 18-hero action space с Puck `wc_orb->wc_jaunt`) **до любого переобучения**.
- **Критерии завершения:**
  - [x] Быстрый детерминированный batch Lua-оценщик `simulation/lua/eval_pkg9_zeroshot.lua`.
  - [x] Python-оркестратор с парными seed, 95% ДИ (Student-t), action entropy, JSD/L1 `simulation/python/benchmark_pkg8c_on_pkg9.py`.
  - [x] Полный finite JSON-артефакт `simulation/artifacts/pkg9_zeroshot_benchmark.json` (728 эпизодов, `0` runtime errors).
  - [x] Сравнительный отчёт и предписания к Wave 3 `simulation/docs/PKG9_ZEROSHOT_BENCHMARK.md`.
  - [x] Настоящее резюме `simulation/handoffs/ml_training.md`.
  - [x] Ни одна замороженная модель Package 8c не перезаписана и не переобучена.

## 2. Использованные документы базы знаний
- `simulation/docs/LAB_HANDOFF_REGULATION.md` (§1–§4)
- `simulation/docs/BASELINE_FREEZE_PKG8C.md` (тег `sim-lab/pkg8c-baseline-stage9`, SHA `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`)
- `simulation/docs/HERO_ACTION_SPACE_AUDIT.md` (Track P2-B, Puck `wc_orb->wc_jaunt`, Chen allowlist, active items)
- `simulation/artifacts/boss_tactics_report.json` (Stage 9 per-boss baseline)
- `simulation/artifacts/horde_gen3_report.json`, `director_training_metrics.json`, `mirror_imitation_report.json`, `greevil_training_metrics.json`, `hero_gen3_report.json`
- Исходники игры (read-only): `winter/encounters/density_cfg.lua`, `winter/encounters/meepo.lua:221`, `winter/mages.lua:204-262,533-542`, `winter/progression.lua`, `winter/boss_immunity.lua`, `winter/bosses/razor.lua`, `winter/bosses/enigma.lua`.

## 3. Выполненная и незавершённая работа
- **Выполнено:** Полный прогон 728 парных детерминированных эпизодов (HordeAI 168 + Heroes 384 + Director 80 + BossAI 72 + MirrorCopies 12 + GreevilAI 12), аудит распределения действий A0..A8 и дивергенции между 9 энкаунтерами (JSD/L1), аудит §3/§3.1/§4/§5.1, root-cause анализ деградации `enigma`/`razor`, обнаружение двух реальных дефектов (`meepo` cap bypass и `director_policy_bridge.lua:219` hardcoded cap=64), написание `PKG9_ZEROSHOT_BENCHMARK.md`.
- **Не выполнено (по контракту переносится в Wave 3):** Исправление дефектов в `director_policy_bridge.lua`, `meepo.lua`, `hero_policy_bridge.lua` и любое переобучение моделей.

## 4. Актуальные ветки, теги, коммиты (SHA) и worktree
- **Worktree:** `E:\Projects\tempdoner\.worktrees\wc-simulation`
- **Ветка:** `experiment/wc-simulation`
- **Базовый HEAD:** `100700cc98f3bd664758d5d030633f3b92b591fc` (Wave 1 sync: Boss CC, Chen 5.1, Pkg9 density, 18-hero audit)
- **Замороженный тег контрольной группы:** `sim-lab/pkg8c-baseline-stage9` → `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`
- **Коммит НЕ делался** (по указанию Координатора — коммит выполняет Координатор после Wave 2).

## 5. Изменённые файлы и назначение (строго allowlist, 0 других файлов затронуто)
1. `simulation/lua/eval_pkg9_zeroshot.lua` — новый (worker/smoke LuaJIT оценщик для всех 6 систем + аудитор Chen/Puck/BossCC/MirrorCC).
2. `simulation/python/benchmark_pkg8c_on_pkg9.py` — новый (параллельный запуск 10 LuaJIT workers, парные дельты, 95% Student-t ДИ, энтропия Шеннона, JSD/L1, `allow_nan=False`).
3. `simulation/artifacts/pkg9_zeroshot_benchmark.json` — новый (полные агрегаты + все 728 raw-записей, строго finite JSON).
4. `simulation/docs/PKG9_ZEROSHOT_BENCHMARK.md` — новый (таблицы, root-cause анализ, предписания к Wave 3).
5. `simulation/handoffs/ml_training.md` — новый (данное резюме §14).

*(Незафиксированные файлы — именно эти 5 новых файлов; существующие tracked файлы не модифицированы.)*

## 6. Принятые технические решения и обоснование
- **Отдельный batch Lua-оценщик вместо `sim_runner.lua`:** исключает гонки с параллельными треками и `viewer/`.
- **10 персистентных LuaJIT workers + `runtime:reset()`** (а для MirrorCopies — изолированный `Runtime.create()` в отдельных workers во избежание утечки `Profiler.shared`).
- **Стратификация плотностей по актам:** поскольку `winter/progression.lua` тасует нормальные энкаунтеры и обычных боссов по актам случайно, для покрытия всех 3 профилей `density_cfg.lua` назначены: Act I (`cap=80`) = `wolf/ghost/trolls/ogre_duo`, Act II (`cap=100`) = `bears/stone/winged/enigma/razor`, Act III (`cap=120`) = `mechanical/meepo/forest/mirror_copies`.
- **Пресет `v4_control_burst`:** в `wc_runtime.lua:247` существует именно `v4_control_burst = {chen, earth_spirit, templar_assassin, faceless_void}` (пресета `v4_control` с `batrider/lich` нет). Для BossAI прогнаны оба пресета: `v2_core` (репликация Stage 9) + `v4_control_burst` (стресс-тест §3 CC + обобщение).
- **Явная защита `ensureDensityLimits()`** в `eval_pkg9_zeroshot.lua`: после `legacy`-эпизода принудительно восстанавливает `maxTotalEnemies`/`maxPendingSpawns=96`/`overlappingWaves=true` для `pkg9`, чтобы исключить перенос лимитов через `Runtime:reset()`.
- **Хранение будущих моделей Wave 3:** только под новыми версионными именами (`*_pkg9_v1.lua`), никогда не перезаписывая замороженные `exported_*.lua` из Package 8c.

## 7. Особенности и ограничения движка Source 2 / LuaJIT
- `winter/mages.lua:246-262` (R7 §17.3.12): `wc_jaunt` меняет местами Puck и орб, разворачивает `s.dir = -s.dir`, сбрасывает `s.seen` и **при первом свапе** продлевает жизнь орба — поэтому `puck_jaunt_casts (8.44–10.12) > puck_orb_casts (3.31–3.56)` является подлинным поведением игры, а не багом.
- Windows PowerShell 5.1 (без `&&`/`||`, использовались `;` и here-strings).
- По умолчанию `wc_runtime.lua` спавнит героев с `600g` и `0` активных предметов (`active_item_casts = 0.00`).
- Рантаймы: `C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe` и `simulation\.venv\Scripts\python.exe` (12 логических CPU, `547.94s` для 728 эпизодов на 10 workers).

## 8. Неудачные эксперименты, дефекты и находки
1. **[DEFECT — `meepo` cap bypass]** `winter/encounters/meepo.lua:221` спавнит `meepo_from_hole` с `{category="ordinary", role="meepo_from_hole"}` напрямую через `EM:spawnUnit` → обходит `liveCap=120` (фактические пики `145–173`, `summoned_spawned=0`, `primary_spawned=153–182`).
2. **[DEFECT — `director_policy_bridge.lua:219` hardcoded cap=64]** Игнорирует `world.liveCap`/`state.liveCap` (`80/100/120`), даёт `397` ложных `cap_violations` в `pkg9` (`233` baseline + `164` v2; `0` в `legacy`).
3. **[CLEANUP — `hero_policy_bridge.lua` Chen targeting]** Chen пытается применять `wc_tame` на запрещённые цели (`127` попыток в `legacy` + `123` в `pkg9` на `wolf`/`ghost`/`trolls`, вероятно капитаны); §5.1 заблокировал **100% (`0` успешных)**.
4. **[COLLAPSE — HordeAI Gen-1/2/3]** `SUPPORT_CLUSTER=0.00%` у всех трёх; `FLANK_LEFT≈0.00%`; `EVADE_HAZARD=0.11–0.24%`. Gen-1/Gen-2 выродились в `ENGAGE_PRIMARY_DIRECT` (`86.3%`/`82.6%`, `H=0.213/0.259`); Gen-3 — в `COORDINATED_HOLD_STRIKE` (`67.9%`, коллапс на `wolf/mechanical/forest >71%`, `JSD=0.0462`). У Gen-2 инверсия на `wolf`/`ghost`: `FLANK_RIGHT` (`legacy`) → `ENGAGE` (`pkg9`, `JSD=0.328/0.370`), указывает на насыщение `obs[20] = #nearbyAllies900/10` (`horde_policy_bridge.lua:626`).
5. **[ROOT CAUSE — BossAI `enigma`/`razor`]** Общий 16-D `obs` не содержит boss-ID, `wcDuo`, счётчика генераторов Razor / эйдолонов Enigma / фазы. На `v2_core` политика делает `DEFER=74.8%` на `ogre_duo` (`nc=5.8`), но **захватывает `enigma` (`DEFER=3.7%`, `nc=45.3 MoveToTargetToAttack/45s`!) и `razor` (`DEFER=6.3%`, `nc=24.2`)** (`boss_tactics_bridge.lua:624-630`).

## 9. Версии оценённых моделей (базовый SHA обучения — Pkg8c `bcc3313` / freeze `c349f5f`) и seed
- `exported_horde_policy.lua` (Gen-1, 28-D), `_gen2.lua` (28-D), `_gen3.lua` (28-D) — seeds `9001..9003` (`max_time=35.0s`, `decision_dt=0.5s`).
- `exported_hero_policy.lua` (Gen-1, 44-D), `_gen2.lua` (44-D), `_gen3.lua` (55-D) — seeds `9101..9104` (`max_time=35.0s`, `decision_dt=0.5s`).
- `exported_director_policy.lua` (v2, 24-D dwell-gated) — seeds `9201..9204` (`22×2.0s`).
- `exported_boss_tactics_policy.lua` (hybrid PPO, 16-D) — seeds `9301..9306` (`45×1.0s`, пресеты `v2_core` и `v4_control_burst`).
- `exported_mirror_policy.lua` (v2, 32-D, `T=0.85` sample) — seeds `9401..9406` (`14s` warmup + `22s` eval).
- `exported_greevil_policy.lua` (v2, 22-D, `live_decide`) — seeds `9501..9506` (`35.0s`, `dt=0.2s`).
- Никакое обучение и изменение гиперпараметров/наград в P2-D не выполнялось.

## 10. Результаты экспериментов и честная интерпретация
- **HordeAI:** `pkg9 - legacy` (5 enc): `-0.1887` (base), `-0.1899` (gen1), `-0.2124` (gen2), `-0.2016` (gen3), все `t ∈ [-7.33, -6.48]`, clumping `0.24–0.29 → 0.60–0.62`, deaths `0.67–0.93 → 3.13–3.33`. Преимущество над `baseline` в `pkg9` 9-enc скромное (`gen1 +0.0304`, `gen3 +0.0275`, `gen2 +0.0141` n.s.).
- **Heroes:** Преимущество над `scripted` **выросло** в `pkg9`: `gen3 +12,704 dmg (t=+5.52), -0.25 deaths`; `gen1 +10,745, -0.52`; `gen2 +10,031, -0.52`. Но wipe-rate прыгнул `0.0% → 20.8%–33.3%` (`v1_classic 43.8–50.0%`, `ghost 58–75%`). `clear_rate = 0.0%` обусловлен горизонтом `35s` vs `250` врагов Act I.
- **Director:** `v2 - base` стабилен: `+0.1150 (legacy)` → **`+0.1110 (pkg9, t=+6.50)`**, `motif_switches max=6 ≤ 8`, `fb=0`. Абсолютный `drama_score` упал `-0.0789 (t=-3.16)`, `r_tension +0.365 → +0.152`, `respite_share 26.6% → 37.7%`. Все 7 эпизодов с `avg_dwell_s < 6.0s` — ранние вайпы (`22–38s`).
- **BossAI (`v2_core`):** `ogre_duo +0.0222 (t=+3.15)`, `enigma -0.0493 (t=-2.08)`, `razor -0.0514 (t=-7.08, deaths 0.50→1.83)`. **Парадокс Симпсона на `v4_control_burst`:** `enigma +0.0871`, `razor +0.0675`, `ogre_duo -0.0065` (слабый baseline `0.506–0.565` и смена `obs[14]`).
- **MirrorCopies:** TVD **`-0.2566 (t=-8.47, 6/6 wins)`**, cosine **`+0.2530 (t=+17.16)`**, `mirror_cc_rx=552 / blk=0`, `chen_ill_ok=0`.
- **GreevilAI (честная негативная/нейтральная дельта):** reward **`-0.0086 [-0.0471, +0.0299] (t=-0.57)`**. Прирост `intercept (+0.111, t=+5.17)` и `r_rescuer (+0.057, t=+2.80)` съеден потерей `spread (-0.154, t=-4.45; r_pack_spread -0.188)`.
- **Инварианты:** `0` runtime errors / `11,245` Boss CC заблокировано (`0` утечек) / `250` нелегальных попыток Chen заблокировано (`0` успехов) / `0` нарушений телеграфов/статов боссов/правил гривилов.

## 11. Расположение артефактов
- `simulation/lua/eval_pkg9_zeroshot.lua`
- `simulation/python/benchmark_pkg8c_on_pkg9.py`
- `simulation/artifacts/pkg9_zeroshot_benchmark.json`
- `simulation/docs/PKG9_ZEROSHOT_BENCHMARK.md`
- `simulation/handoffs/ml_training.md`
- Контрольная группа (не тронута): `simulation/artifacts/baseline_pkg8c_manifest.json` + все `simulation/lua/exported_*.lua` + `simulation/artifacts/*.pt`.

## 12. Независимые ревью и расхождения с реальной игрой
- Независимое Red-Team ревью на данный артефакт ещё не запускалось (запланировано Координатором после Wave 2).
- Расхождения с реальной игрой: `s2_adapter.lua` приближает физику/радиусы/айтемы; `active_item_casts=0` из-за старта без предметов; горизонт `35s` не покрывает полную зачистку 250 врагов; `winter/mages.lua` использует `[SIM_SHIM_FOR_WINTER_BUG]` для `wc_jaunt:SetActivated(...)`.

## 13. Раздельные результаты L1 / L2 / L3 / L4
- **`L1_STATIC`:** будет прогнан валидатором `tools/run_validators.ps1` (результат сообщён Координатору в ответе).
- **`L2_MOCK_LUA`:** **PASS** — `728/728` эпизодов, `0` runtime errors, `eval_pkg9_zeroshot.lua --smoke` `7/7 PASS`.
- **`L3_ENGINE_TECH`:** **NOT_RUN** (не проверено на реальном движке Source 2, особенно FPS/NavMesh при `80–120` юнитах и `WcDotaBridge`).
- **`L4_AUTHOR_PLAYTEST`:** **NOT_RUN**.

## 14. Точка продолжения, следующие действия (Wave 3) и команды воспроизведения
1. **P0 (до переобучения):** (a) исправить `director_policy_bridge.lua:219` (`world.liveCap` вместо `64`); (b) исправить `meepo.lua:221` (summon/split accounting + `liveCap`); (c) отфильтровать не-tameable цели Chen в `hero_policy_bridge.lua`.
2. **P1 (переобучение, новые имена `*_pkg9_v1.lua`):** (a) `boss_tactics_pkg9_v1` (28-D+ obs с boss-ID/generators/eidolons/phase/team-comp + убрать слепой `MoveToTargetToAttack` 1 Hz + checkpoint по worst-boss delta); (b) `horde_pkg9_v1` (`obs[20]` rescale + high-density reward + entropy/diversity floor + все 9 энкаунтеров); (c) `hero_pkg9_v1` (55-D Gen-4 в `pkg9` для снижения вайпов `v1_classic` и `ghost`).
3. **P2:** короткий fine-tune `director_pkg9_v1` (после P0a) и `greevil_pkg9_v1` (починить `FLANK_LEFT=0%`/spread); **MirrorCopies v2 НЕ трогать**.
4. **Точные команды воспроизведения:**
   ```powershell
   cd E:\Projects\tempdoner\.worktrees\wc-simulation
   C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe simulation\lua\eval_pkg9_zeroshot.lua --smoke
   simulation\.venv\Scripts\python.exe simulation\python\benchmark_pkg8c_on_pkg9.py --workers 10 --horde-time 35.0 --hero-time 35.0
   ```

## 15. Зависимости, риски, блокеры и вопросы владельцу
- **Блокер для Wave 3 HordeAI `meepo` и Director v3:** P0 #1 (`director_policy_bridge.lua:219`) и P0 #2 (`meepo.lua:221` — согласовать с основной командой патч `winter/encounters/meepo.lua`!).
- **Риск:** При `80–120` живых врагах геометрически ограничена окружность вокруг 4 героев — переобучение HordeAI в лоб без масштабирования `clumping` порога и `obs[20]` снова выродится в `HOLD_STRIKE`/`ENGAGE`.
- **Вопрос владельцу:** Является ли вайп-рейт `44–75%` на Act I `ghost`/`wolf` за 35с (при `liveCap=80` и `overlap=10s` на стартовых героях без предметов) желаемой сложностью Package 9, или численность/интервал волн в `density_cfg.lua` (`[TRIAL_PARAM]`) требуют смягчения?
