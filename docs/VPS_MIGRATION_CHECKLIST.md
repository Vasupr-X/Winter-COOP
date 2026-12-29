# Winter Coop — Чек-лист переноса удалённой команды с `piano` на VPS

**Дата:** 2026-12-29  
**Статус на `piano` (`DESKTOP-O0UNE1O`):** Все ветки, наработки `pilot2`–`pilot4`, фикс `pilot5` (`fix/piano-drow-baseline-977079b`) и Simulation Lab (`experiment/wc-simulation @ 333c30b`) зафиксированы и опубликованы на `origin`. Никаких секретов, токенов и SSH-ключей в Git нет.

---

## 1. Разблокировка обратного SSH-туннеля `WcDotaBridge` на VPS (ТОЛЬКО `127.0.0.1:17891` для `agy`)

Сейчас глобальный `AllowTcpForwarding local` блокирует `-R 127.0.0.1:17891:...` для обратного туннеля от ПК владельца к VPS.

**Точная безопасная конфигурация (выполняет оператор VPS или Codex с `sudo` на VPS):**

Создать drop-in файл `/etc/ssh/sshd_config.d/90-winter-coop-agy.conf` (убедиться, что основной `/etc/ssh/sshd_config` содержит `Include /etc/ssh/sshd_config.d/*.conf`, иначе добавить блок в самый конец `/etc/ssh/sshd_config`):

```sshconfig
Match User agy
    AllowTcpForwarding all
    GatewayPorts no
    PermitListen 127.0.0.1:17891
```

Проверить синтаксис и мягко перезагрузить `sshd`:
```bash
sudo sshd -t && sudo systemctl reload ssh || sudo systemctl reload sshd
```

**Что гарантирует этот блок:**
- Сохраняет существующий `local forwarding` (`-L`) для Hub.
- Разрешает `reverse forwarding` (`-R`) **только** пользователю `agy` и **исключительно** на `127.0.0.1:17891` (требуется OpenSSH >= 7.8; любая попытка открыть другой порт или `0.0.0.0` отклоняется самим `sshd`).
- `GatewayPorts no` гарантирует запрет публичного прослушивания портов.
- Для всех остальных пользователей VPS сохраняется прежний `AllowTcpForwarding local`.

---

## 2. Установка зависимостей на Linux VPS (выполняет Codex / оператор VPS)

Удалённый агент на `piano` **не имеет доступа к VPS** и не может устанавливать туда пакеты. Их устанавливает Codex (при наличии доступа/`sudo` на VPS) либо оператор VPS.

### Обязательный минимум (разработка, L1/L2 валидаторы, подключение к `WcDotaBridge`)
1. **`git`, `luajit`, `curl`, `nodejs`:**
   ```bash
   sudo apt-get update && sudo apt-get install -y git luajit curl nodejs
   luajit -v
   ```
   *(Без `sudo` можно собрать `luajit` 2.1 из исходников в `~/.local/bin/luajit` и добавить `~/.local/bin` в `PATH`.)*
2. **PowerShell 7 (`pwsh`)** — нужен для запуска `tools/run_validators.ps1`, `tools/validate_kv_and_static.ps1` и `tools/dota_bridge/remote_client.ps1` (`run_validators.ps1` и `validate_kv_and_static.ps1` уже адаптированы под Linux `[System.IO.Path]::GetTempPath()`):
   ```bash
   # Ubuntu/Debian (официальный релиз Microsoft tar.gz — работает и без root в ~/.local/pwsh!)
   # Или через apt пакет powershell с packages.microsoft.com
   pwsh --version
   ```
   *(Проверка без `pwsh`: `luajit tools/smoke_mock_dota.lua` и `luajit tools/validate_modifier_api.lua` работают напрямую через `luajit`, а к `http://127.0.0.1:17891` можно обращаться и через `curl`.)*
3. **Чего НЕ нужно ставить на VPS:** `WcDotaBridge.exe`, `csc.exe`, `.NET Framework`, Steam, Dota 2, Workshop Tools — всё это остаётся строго на Windows ПК владельца.

---

## 3. Оценка нагрузки Simulation Lab на VPS (`3.8 GiB RAM`, `0 GPU`)

Зависимости Simulation Lab (`simulation/python/requirements.txt`): `numpy>=1.26`, `gymnasium>=1.0`, `pettingzoo>=1.24`, `torch>=2.2` (CPU-only wheel).

| Режим работы Simulation Lab | Оценка RAM | Реалистичность на VPS `3.8 GiB RAM` |
|---|---|---|
| **LuaJIT симуляция, реплеи, аудит, бенчмарки (`lua/*.lua`, `eval_pkg9_zeroshot.lua`)** | `~100–300 MiB` | **Полностью безопасно и быстро** (основной режим для проверок) |
| **Python Viewer / лёгкий inference CPU PyTorch (`evaluate_and_benchmark.py`, `compare_sim_vs_bridge.py`)** | `~500–900 MiB` | **Безопасно**, если ставить **CPU-only wheel** (`--extra-index-url https://download.pytorch.org/whl/cpu`, не CUDA wheel 2.5 ГБ!) и не запускать параллельно с тяжёлыми задачами |
| **Обучение RL/MARL (`train_*_mappo.py`, `train_coevolution.py`)** | `~1.5–3.5+ GiB` | **Высокий риск OOM без swap!** Обязательно: (1) создать `4 GiB` swap-файл (`fallocate`/`mkswap`/`swapon`), (2) запускать по 1 процессу, строго `OMP_NUM_THREADS=1` / `MKL_NUM_THREADS=1` / `TORCH_NUM_THREADS=2`, (3) не запускать обучение одновременно с активными агентами/валидаторами |

**Рекомендация:** на `3.8 GiB RAM` VPS держать Simulation Lab в режиме **LuaJIT eval/bench/audit + лёгкий CPU inference** (с 2–4 GiB swap на случай пика), а длительное массовое MARL-обучение запускать только по одному процессу с лимитом потоков или на более крупном узле.

---

## 4. Полный инвентарь веток на `origin` (`https://github.com/Vasupr-X/Winter-COOP.git`)

| Ветка | SHA на `origin` | Назначение |
|---|---|---|
| `fix/piano-drow-baseline-977079b` | `cc4af3c64ee1ab7d2267d847c6924d763007c2d5` | **Точка продолжения (Пилот 5):** `pilot2`–`pilot4` фикс изоляции + 23-сегментная сплошная П-стена Drow G2 (`ice_spike_lrg.vmdl`, 2-pass `GridNav`, `L1/L2 PASS 99/0/1`) |
| `feat/autonomous-dota-testing` | актуальный HEAD после коммита этого чек-листа | Базовая ветка автономного моста (`e6e01b6` Red-Team `APPROVE_WITH_MINOR`, `147/147` bridge tests, Linux `pwsh` фикс валидаторов, `wc-test-infra`, §10–§11 регламента, `PROJECT_STATE.md`, резюме) |
| `dev/r7-pkg9-dec28` | `d58e54fd551673092050b484c015ebe914bcceda` | Накопительный Package 9 (reviewed `40f4d4b`), ждёт живой проверки после Пилота 5 |
| `dev/r7-pkg8-l3fixes` | `29bd6548809e66d6029b63fdc79cd37a4d785fb4` | Замороженный Package 8c для отдельной живой проверки |
| `experiment/wc-simulation` | `333c30b70752a817b8848a0b47f4208403cb674d` | Simulation Lab Phase 2 Final (выборочно проверить `pkg9_boss_cc_and_chen_tame_fix.patch` после Пилота 5; не сливать ветку целиком) |
| `dev/r7-trunk` | `05a049a496121e74591aab890a3c8f8877753c14` | Базовый установленный Package 7 |
| `main` | `f38d2b796445f9e38dc33f10aef3b407de8aa69d` | Защищена (не изменять) |

---

## 5. Запуск и восстановление контекста на VPS (первая сессия агента)

```bash
git clone https://github.com/Vasupr-X/Winter-COOP.git ~/winter-coop
cd ~/winter-coop
git checkout feat/autonomous-dota-testing
# Проверка L1/L2 на VPS:
pwsh -NoProfile -File tools/run_validators.ps1
```

Первое задание новому координатору Antigravity на VPS (строго по `QUALITY_PROCESS.md` §11.3):
1. Прочитать `docs/PROJECT_STATE.md`, `docs/handoffs/coordinator.md`, `docs/handoffs/test_infra.md`, `HANDOFF.md` и `docs/VPS_MIGRATION_CHECKLIST.md`.
2. Проверить `git status` и `git ls-remote --heads origin` на соответствие инвентарю выше.
3. После открытия Codex обратного SSH-туннеля на `http://127.0.0.1:17891` и деплоя `fix/piano-drow-baseline-977079b` (`cc4af3c`) — запустить `pilot5` (`pilot_drow_g2`), визуально оценить 23-сегментную П-стену на WGC-кадрах, затем перейти к 5 архетипам, выборочному аудиту `experiment/wc-simulation @ 333c30b` и раздельной проверке Package 8c / Package 9.
