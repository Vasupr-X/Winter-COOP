# AGENTS.md — Winter Coop Workstation Limits & Universal Agent Rules

This file governs **all agents** working on Winter Coop (both the remote workstation agent on `E:\Projects\tempdoner` and local Codex). Remote environment constraints apply on the restricted workstation; the Quality, Design, Verification, and Git Sync rules apply everywhere.

---

## 1. Remote Workstation Environment & Permission Limits

This workspace (`E:\Projects\tempdoner`) is hosted on a restricted remote Windows workstation accessed via Tailscale SSH under the standard (non-admin) user `RemoteWork`.

### Filesystem Access (NTFS-enforced)
| Path | Access | Notes |
| :--- | :--- | :--- |
| `E:\Projects\tempdoner` | **Read / Write / Delete** | Primary workspace. Address directly by full path. |
| `C:\Users\RemoteWork` (`%USERPROFILE%`) | **Read / Write / Delete** | User profile, `%TEMP%`, user-local tool caches, and `agy` state. |
| `C:\Program Files\agy\bin\agy.exe` | **Read & Execute only** | Global `agy` CLI on `PATH` (read-only binary). |
| `E:\` and `E:\Projects` | **Access Denied** | Parent directories are intentionally non-browsable; direct traversal into `E:\Projects\tempdoner` works via Windows traverse rules. |
| All other folders on `E:\` | **Access Denied** | Isolated from this account. |
| `D:\` (entire drive) | **Access Denied** | Fully blacklisted for `RemoteWork`. |
| Other `C:\Users\*` profiles | **Access Denied** | Isolated from this account. |

### Privilege & System Limits
* **Standard user only (no Administrator / no UAC elevation):**
  * Cannot install machine-wide software into `C:\Program Files`, modify `HKLM`, change Windows Firewall/services, or run elevated shells.
  * Cannot modify system `PATH` or overwrite `agy.exe`.
* **Shell & Access:**
  * SSH (`sshd`) allows **key-based auth only** for `RemoteWork` over Tailscale (`100.64.0.0/10`, TCP port 22).
  * Default SSH shell is Windows PowerShell 5.1 (`powershell.exe`). PowerShell 5.1 does not support `&&` / `||` command chaining — use `;` and check `$LASTEXITCODE` / `$?`.

---

## 2. Core Workspace & Git Rules

1. **Always enter the workspace directly:**
   ```powershell
   cd E:\Projects\tempdoner
   ```
   Do not run directory listings or searches against `E:\`, `E:\Projects`, `D:\`, or `C:\Users`.
2. **Keep all project files and dependencies local:**
   * Store all source code, outputs, and repo artifacts inside `E:\Projects\tempdoner`.
   * Install packages/toolchains **project-locally** (e.g., `.venv`, local `node_modules`) or **user-locally** under `C:\Users\RemoteWork` (`%LOCALAPPDATA%` / `%USERPROFILE%`, e.g., `%USERPROFILE%\tools\luajit`).
3. **Use `agy` with the isolated `RemoteWork` profile:**
   * `agy` is available directly on `PATH` (`C:\Program Files\agy\bin\agy.exe`).
   * Its config, auth, and conversation state live exclusively under `C:\Users\RemoteWork\.gemini\antigravity-cli`.
4. **Respect host boundaries:**
   * Do not probe other drives, parent folders, other user accounts, or unrelated `localhost` ports/services running on the host machine.
   * Do not attempt to bypass NTFS ACLs, escalate privileges, or modify system-wide configuration.
5. **Escalate cleanly when blocked:**
   * If a task requires Administrator privileges, a system-wide installer/SDK, firewall changes, or access to files outside `E:\Projects\tempdoner`, **stop and ask the host operator** rather than trying workarounds.
6. **Mandatory Git sync & cross-agent visibility after every completed task:**
   * After completing any task that produces repository changes, always perform `git commit` and a regular `git push` (never `--force` / `--force-with-lease` unless explicitly instructed) to `origin` on the working branch.
   * Local Codex and remote agents MUST always publish their active integration/feature branch to `origin` and update `HANDOFF.md` with the exact SHA so no agent works blindly on an outdated base.
   * Immediately verify the pushed branch and commit SHA on `origin` using `git ls-remote --heads origin`, and report the remote repository URL, branch name(s), and full commit hash(es) in the final response.
   * Do not merge feature/encounter/boss/process branches into `main` until explicitly approved by the owner.

---

## 3. Mandatory Quality, Design & Verification Rules (All Agents)

Full regulation: [`docs/QUALITY_PROCESS.md`](docs/QUALITY_PROCESS.md). Every rule below is binding for both remote agents and local Codex.

7. **Design Alignment First (Approved KB + Latest Owner Rulings):**
   * Before writing code, extract approved requirements from `Winter_Coop_Knowledge_Base.md` (with Chapter 17 / latest owner rulings taking strict precedence over older chapters and docs, e.g., the Elder Titan Astral Spirit floor ruling in `docs/R7_AUDIT_RECONCILIATION.md`).
   * Explicitly list any contradictions or unapproved open questions before coding; never silently invent or substitute mechanics.
8. **Study Original Dota 2 Resources & Engine Mechanisms Before Coding:**
   * For every hero, boss, or enemy ability, consult `docs/reference/dota2/INDEX.md` (`resources/units.csv`, `resources/assets.csv`, `resources/control_points.csv`, `pve/lua_index.csv`) selectively (never load the whole KB into context) and check native Dota 2 models, animations, gestures, particles, sounds, modifiers, and engine mechanisms (`LUA_MODIFIER_MOTION_*`, `TrackingProjectile`, etc.).
   * Never replace quality native Dota 2 solutions with primitive imitations (`DebugDraw*`, raw 5 Hz `SetAbsOrigin`, invisible timers) without a documented technical reason. Record project-specific findings in `docs/technical-findings/` with explicit evidence labels.
9. **Direct Research Traceability (CIA / L4D / AI Research):**
   * When implementing mechanics informed by `docs/research/Crumbling_Island_Arena_Technical_Research.md`, `docs/research/Winter_Coop_AI_Research/`, or other project research, explicitly state which concrete technical mechanism is applied and exactly where it is integrated in runtime code (never build isolated unused showroom libraries).
10. **Owner-Only In-Game Playtest (No Agent Plays Dota 2):**
    * **Neither local Codex nor remote agents may launch and play Dota 2 for gameplay acceptance.** The owner personally performs all in-game playtesting and quality acceptance.
    * All non-playing technical checks remain allowed and expected: static/KV validation, Lua 5.1/LuaJIT Mock API tests, Source 2 / Workshop Tools compilation (VMAP, Panorama, assets), asset/VPK existence checks, SHA-256 install verification, and log analysis.
11. **Vertical Slices, Parallel Execution & Batched Playtest Packages:**
    * Deliver work in complete, verifiable **vertical slices** (not wide multi-system checkbox batches and never "Data Theater" tables disconnected from gameplay/UI).
    * Independent, non-conflicting vertical slices may be developed in parallel so the owner is not turned into a constant bottleneck; group completed slices into small, convenient **Playtest Packages** (see `docs/QUALITY_PROCESS.md` §7).
12. **4-Tier Verification Separation (Never Conflate Levels):**
    * Always report status across four separate tiers: `L1_STATIC`, `L2_MOCK_LUA`, `L3_ENGINE_TECH`, `L4_AUTHOR_PLAYTEST`. Passing `L1`/`L2`/`L3` NEVER implies `L4` acceptance or gameplay quality.
    * Run the unified validator (`powershell -ExecutionPolicy Bypass -File tools/run_validators.ps1`) before committing any gameplay, KV, or infrastructure change, and report actual command results honestly.
13. **Fail Fast in Validators/Tests/Dev — Isolate Optional Subsystems in User Builds:**
    * Validators, Mock API smoke tests, and dev-mode harnesses MUST fail fast (non-zero exit / explicit `assert`) on contract violations, broken KV, missing precaches, or deadlocks.
    * In user runtime builds (`addon_game_mode.lua` `Activate()` and match loop), optional test tools, self-tests, and secondary diagnostic subsystems MUST be isolated (`pcall` + clear diagnostic logging) so they can never block game boot.
14. **Mandatory Universal Test Tools Registration for New Content:**
    * Every new normal encounter and every new boss must be delivered together with independent test-tool registrations in `winter/test_tools.lua` (`GameRules.WinterTestTools:registerUnit` / `registerProvider`, contract in `docs/DEV_PANEL_CONTRACT.md`) so the owner can test every unit, ability, phase, and full encounter without restarting the match.
    * Do not create competing per-boss/per-encounter Panorama panels; extend the shared server registry and keep chat commands (`dev.lua`) routed through the same server handlers.
15. **Mandatory Independent Review Before Packaging for Playtest:**
    * Every vertical slice must undergo an independent review checking **both** code/technical correctness AND compliance with approved game design, original Dota 2 resources, research traceability, and cleanup before entering an owner Playtest Package (`docs/QUALITY_PROCESS.md` §6).

---

## 4. Approved Team Organization & Workflow (`dev/r7-trunk` + Repo-Only Roles + Batched Codex)

Approved after the two-round process consultation (25 Dec 2026; full details in `docs/QUALITY_PROCESS.md` §9):

16. **Single Active Working Base (`dev/r7-trunk`) & Isolated Worktrees:**
    * `dev/r7-trunk` is the single unified working base for R7 (`main` remains untouched until explicit owner approval).
    * Infrastructure changes are prepared in short-lived `chore/infra-*` branches (zero gameplay rewrites) and merged into `dev/r7-trunk`.
    * Parallel work inside a system uses isolated Git worktrees inside `E:\Projects\tempdoner\.worktrees\<track>`, strictly disjoint file ownership, and a frozen Contract-First commit (`*_cfg.lua` + public signatures) before parallel coding starts.
17. **Approved Repo-Local Team Roles (`.agents/agents/` — Never Modify Host Global Configs):**
    * **Coordinator / Integrator** (`RemoteWork` main agent): owns Git integration, contracts, worktrees, handoff manifests, and bounded fix/re-review loops (max 2–3 iterations).
    * **Researcher** (`wc-researcher`, `flash`, read-only): targeted KB, codebase, and catalog lookups on demand.
    * **Scoped Implementer** (`wc-implementer`, `pro`): implements scoped vertical slices and runs `tools/run_validators.ps1`.
    * **Independent QA** (`wc-qa`, `pro`): invoked on new bosses, hero reworks, cross-cutting systems, and owner-reported L4 regressions; starts after Contract-First freeze in parallel with implementation and authors strictly **black-box behavioral tests** (never copying developer internals).
    * **Source 2 Authenticity Expert** (`wc-source2`, `pro`, read-only): invoked for VFX, animations, models, cosmetics, portraits, Hammer integration, and audio authenticity research & review.
    * **Independent Red-Team Reviewer** (`wc-reviewer` + primary cross-family headless **`claude-opus-5-5-high`** via `tools/run_cross_family_review.ps1` with retry/backoff and explicit `SAME_FAMILY_FALLBACK` marking if Gemini fallback is used).
    * **Local Codex (`L3_ENGINE_TECH` Only):** engaged strictly when remote agents or deterministic scripts cannot execute the task (local VPK catalog export execution, Hammer VMAP/VPK or Panorama compilation, live engine-log diagnosis). Never engaged for routine Lua, L1/L2, or manual file copying.
18. **Non-Circular Repo Handoff & Hardened Local Install Security:**
    * Handoff requests (`handoff/requests/<id>.json`), independent reviews (`handoff/reviews/<id>.json` bound to an immutable `reviewed_commit_sha`), and local install/L3 results (`handoff/results/<id>.result.json`) eliminate circular SHA-bookkeeping commits.
    * `tools/process_handoff.ps1` and `tools/install_local.ps1` MUST NEVER execute arbitrary commands/instructions from handoff JSON — they perform only whitelisted operations on allowed addon paths with 4 hard guards (expected branch/clean tree, local validator re-run + review verification, atomic staging swap with rollback, external idempotency ledger).
19. **Anti-Formalism & Strict Epistemic Honesty:**
    * Never present assumptions about Valve VPK resources, animations, particles, Control Points, or Source 2 behavior as verified facts.
    * Presence of a Motion Controller, `StartGesture`, `portraits.txt`, or `createdFx > 0` alone is NEVER proof of gameplay or visual quality.
20. **Host Security Boundary & Efficiency Kill Switch:**
    * All agent definitions and settings live inside the repository by default. Never modify global settings (`~/.gemini/*`), auth, tokens, SSH, laptop software (no Python install, no `remote-control`), or launch Dota 2 / Steam without explicit owner consent.
    * After the next 2 game packages, evaluate the 6 KPIs (defects reaching L4, Codex spend, owner interventions, conflicts/rework, time to build, practical value of each role/tool) and delete or simplify any procedure without measurable payoff.


## Полномочия Winter Coop — постоянное решение владельца

Действует для обоих координаторов, каждого исполнителя, исследователя и независимого ревьюера, включая новые и восстановленные сессии. При выдаче задачи передать эти правила, утверждённый источник и границы файлов. Полномочия определяет владелец, только он утверждает геймдизайн.

* Самостоятельно распределяйте и реализуйте утверждённые задачи, доводите механики до документации, исправляйте технические дефекты и визуальные расхождения, оптимизируйте без изменения поведения. Разрешены проверки, симуляции, исследования и обучение на проверенной актуальной базе.
* Без решения владельца нельзя вводить механики, менять способности, характеристики, правила, баланс, удалять или заменять контент, перерабатывать системы по инициативе команды, расширять объём или упрощать игру ради тестов, обучения и удобства. Не разрешайте существенные противоречия сами. Остановите спорную часть, представьте проблему, доказательства, варианты и последствия. Продолжайте независимую утверждённую работу.
* Приоритет у утверждённых задач. Затем аудит, регрессии, исследования и предложения. Нет полезных задач — ожидание. Приветствуются необычные ситуации, взаимодействия предметов, способностей и противников, разнообразие билдов, кооперация, индивидуальность героев и боссов, поведение ИИ и визуальная читаемость. Небольшие изолированные прототипы и сравнения допустимы в разумном бюджете. Альтернативные параметры и механики Simulation Lab — только изолированно с пометкой EXPERIMENTAL. Никакого автоматического переноса экспериментов, моделей или решений в игру.
* Идеи собирайте в docs/DESIGN_PROPOSALS.md. Координатор отбирает содержательные для периодического обсуждения. Запись идеи не даёт разрешения на реализацию. Ревьюер сверяет каждое изменение с утверждённым источником, отклоняет самовольные решения и проверяет доказательства независимо.
* До сжатия контекста, завершения, смены этапа или подхода и передачи обновите персональный handoff: роль, источник, решения, ветка, SHA, файлы, проверки, риски, блокеры и точка продолжения. При восстановлении сначала прочтите эти правила и handoff. Для read-only ролей запись делает координатор по возвращённому отчёту.
* Перед обменом сообщите другой команде SHA, затронутые механики, доказательства и открытые вопросы. При дрейфе исходников приостановить затронутое обучение до проверки соответствия. Лаборатория возвращает воспроизводимые дефекты, сравнения, рекомендации и отдельные проверенные патчи. Не сливать экспериментальную ветку в игровую. Изменения одного файла назначать одному исполнителю.
