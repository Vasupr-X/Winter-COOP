# Индивидуальное резюме агента — Независимое Red-Team ревью Phase 2 (`reviewer.md`)

- **Дата аудита:** 2026-12-29
- **Роль:** `wc-reviewer` (строго read-only независимый аудит, §13 ТЗ владельца)
- **Сводный документ лаборатории:** [`simulation/HANDOFF.md`](../HANDOFF.md)
- **Проверяемое состояние:** `E:\Projects\tempdoner\.worktrees\wc-simulation`, ветка `experiment/wc-simulation`, база `ce8f075` + Track P2-G (синхронизировано с Package 9 `d58e54f`, контрольная группа заморожена в теге `sim-lab/pkg8c-baseline-stage9` → `c349f5f`).

---

## 1. Итог первичного аудита и статус устранения замечаний

- **Первичный вердикт `wc-reviewer`:** `CHANGES_REQUESTED` (`0 CRITICAL`, `5 MAJOR`, `7 MINOR`).
- **Статус после ремедиации Координатором:** **Все `5/5 MAJOR` и ключевые `MINOR` замечания устранены до финального коммита/пуша.**

| # | Уровень | Суть находки `wc-reviewer` | Принятые меры ремедиации |
| :-: | :---: | :--- | :--- |
| M1 | `MAJOR` | `modifier_wc_gas` (`winter/combat.lua:124-129`) реализует только `MOVESPEED_BONUS_PERCENTAGE`, но оставался в `ALLOWED_NON_CC_MODIFIERS` (`boss_immunity.lua:189`); устаревший отчёт `env_sync.md` про `3 FAIL` расходился с `HANDOFF.md`. | `modifier_wc_gas` перенесён в `BLOCKED_MODIFIERS`, добавлен в `check_boss_cc_and_chen_tame.lua`, патч `pkg9_boss_cc_and_chen_tame_fix.patch` перегенерирован и проверен; `env_sync.md` и `HANDOFF.md` синхронизированы с актуальным `L2_MOCK_LUA=PASS (98/0/1)`. |
| M2 | `MAJOR` | **BossAI `pkg9_v1`:** `_recordHeroTargetSelection` подмешивает события выбора цели в `recentHitEvents` (рост `target_pressure_spread` при реальном падении `episode_hit_entropy` на `enigma/v2_core -0.069` и `ogre_duo/v4 -0.132`); `obsVersion=2` объединяет safety-gate и 28-D MLP без абляции `DEFER+gate`; не раскрыты `feasible: false` и коллапс веса GroupDRO (`razor/v2_core = 0.9761`). | Вердикт `BossAI pkg9_v1` понижен до **`SHADOW_PILOT_PENDING_CLEAN_ABLATION`** в `MODEL_INTEGRATION_PROPOSALS.md`, `HANDOFF.md` и `coordinator.md` с полным раскрытием всех цифр; чистая абляция и разделение `recentHitEvents` vs `targetSelectionEvents` вынесены в Wave 4. |
| M3 | `MAJOR` | **HordeAI `pkg9_v1`:** прямые action-ID бонусы в `rewardVersion=2` (`horde_policy_bridge.lua:1407-1492`, `A7` вырос до `23.1%` без снижения `hazard_exposure_rate` vs `gen1`); скрыт per-encounter коллапс (`ghost = 96.94% KITE, role_fidelity = 0.0093`, `mechanical = 55.82%`, `stone = 55.35%`), `A8 = 0.01%`, асимметрия L/R `9.8pp`, падение `total_hero_dmg -24.6%`, `val_seeds = [12001]`. | Вердикт `HordeAI pkg9_v1` понижен до **`SHADOW_PILOT_ONLY / NEEDS_OUTCOME_V2`** с полным раскрытием всех per-encounter коллапсов, `curAct`-шейпинга и падения летальности; переобучение на outcome-only награде с `>=3` val seeds после фикса `meepo.lua:221` запланировано на Wave 4. |
| M4 | `MAJOR` | `lab_server.py` добавлял `boss_policies` в `/api/catalog`, но не подключал к `/api/run_experiment` / `sim_runner.lua` / `index.html`, а `_discover_saved_traces` не находил `demo_act1_*.json`. | `demo_act1_*.json` добавлены в `_discover_saved_traces` (`lab_server.py:208`); `boss_policies` явно задокументирован как catalog-discovery-only (ещё не подключён к запуску из Interactive Lab) в `HANDOFF.md` и `coordinator.md`. |
| M5 | `MAJOR` | В `bench_policies_pkg9.lua:53` использовался некорректный Lua-паттерн `"%bload%s*%("` (`%b` — балансировка скобок, а не `\b`), а GC не останавливался в цикле замера. | Исправлены все Lua-паттерны чистоты (`[^%w_]load%s*[%(\"']`, `require`, `_G`), добавлен встроенный негативный self-check (`load('return 1')`, `require "ffi"`, `_G["os"]`), добавлена остановка GC внутри timed-цикла и поля `*_pct_tick` для `pkg9_pilot_ready_no_heroes`; пересобран `policy_inference_benchmark_pkg9.json`. |
| m1–m7 | `MINOR` | Нераскрытые нюансы `AI Director pkg9_v1` (`CREST=0%`, `min avg_dwell_s=5.12s`, `healthy respite=5.02%`); расхождение ключа `overall_tactical_score_ranking_physics_perturbed` в `index.html:6058`; устаревшие шапки `WCDOTABRIDGE_COMPARATIVE_PROTOCOL.md` и `MECHANICS_FIDELITY_MATRIX.md`; кастомный состав `demo_act1_v4_control_pkg9.json`. | Все исправлены/раскрыты в соответствующих документах и в `index.html:6058`; пересобран `winter_coop_viewer_portable.zip`. |

---

## 2. Аудит соответствия метрик и игрового поведения (§13)

| Система ИИ | Соответствие метрик геймплею | Итоговый вердикт §12 |
| :--- | :--- | :--- |
| **AI Director `pkg9_v1`** | В основном корректно (`cap_violations=0`, `motif_variety_share=38% < 50%`), узкий режим (`CREST=0%`, `min dwell=5.12s`). | **`READY_FOR_L3_PILOT`** |
| **MirrorCopies `v2`** | Корректно (`TVD 0.721→0.465`, `6/6` побед, `0` блоков CC по §4, `0` приручений по §5.1). | **`READY_FOR_L3_PILOT`** |
| **PudgeJuniorAI CMA-ES** | Корректно (`+0.0329`, `0.00 us` runtime overhead). | **`READY_FOR_L3_PILOT`** |
| **BossAI `pkg9_v1`** | Смешение `recentHitEvents` + неразделённый safety-gate (`razor/v2_core=97.8% DEFER`). | **`SHADOW_PILOT_PENDING_CLEAN_ABLATION`** |
| **HordeAI `pkg9_v1`** | Прямой `curAct`-шейпинг + per-encounter коллапсы (`ghost 96.9%`) + `-24.6%` hero dmg. | **`SHADOW_PILOT_ONLY / NEEDS_OUTCOME_V2`** |
| **Economy RL `v1`** | Только фаза отдыха, требует ревалидации на полной кампании Pkg9. | **`READY_FOR_SHADOW_PILOT`** |
| **Allied Heroes `pkg9_v1`** | Честно отклонена (`wipe 33.3% > 22.9%` scripted, `haz 0.145`). | **`NEEDS_TUNING`** |
| **GreevilAI `v2`** | Честно отклонена (`-0.0086` n.s., `FLANK_LEFT=0%`). | **`NEEDS_TUNING`** |

---

## 3. Проверенные позитивные инварианты и границы достоверности
- **Нулевая утечка секретов:** пароли, токены, приватные SSH-ключи отсутствуют.
- **Безопасность визуализатора и сервера:** в `index.html` отсутствуют `innerHTML`/`eval`/`http(s)://`; `lab_server.py` использует `shell=False`, строгие белые списки, блокировку статических расширений и проверку loopback `Origin`.
- **Нет конкурирующего Dota-моста:** протокол §11 строго переиспользует очередь `WcDotaBridge`.
- **Эпистемическая граница:** `L3_ENGINE_TECH` и `L4_AUTHOR_PLAYTEST` не запускались (`NOT_RUN`); окончательная приёмка игрового качества остаётся за живой Dota 2 и владельцем.
