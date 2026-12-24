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

## 4. Hybrid Autonomous Coordinator Model (`RemoteWork` + Batched Local Codex)

To maximize autonomous delivery speed without fragmenting reviews or wasting local Codex cycles on intermediate checks, Winter Coop operates under the following strict division of responsibilities (`docs/QUALITY_PROCESS.md` §9):

16. **Primary Development Coordinator (`RemoteWork`):**
    * The remote workstation agent (`RemoteWork`) is the **Primary Development Coordinator**.
    * It autonomously decomposes large goals into parallel, non-conflicting vertical slices, spawns `wc-implementer` subagents for scoped implementation and read-only independent `wc-reviewer` subagents for code + game-design review, runs `L1_STATIC` + `L2_MOCK_LUA`, executes bounded fix + re-review loops (**max 2–3 iterations** per slice), integrates approved slices into a Playtest Package branch, and pushes the package to `origin`.
17. **Local Codex Engaged Once Per Playtest Package (`L3_ENGINE_TECH` Only):**
    * **Local Codex is NOT invoked for intermediate checks** or per-slice progress reviews.
    * Local Codex is engaged **only once per finished Playtest Package** for `L3_ENGINE_TECH`: original Valve asset verification in VPK / Asset Browser, Workshop Tools compilation of Panorama / VMAP, and safe local installation when needed (`tools/install_local.ps1`).
18. **Batched Codex L3 Verification Requests & Reuse:**
    * All unverified asset, animation, particle Control Point, sound, or Source 2 engine questions accumulated across a Playtest Package MUST be aggregated into **ONE batched L3 Request Packet** (never scattered across intermediate messages).
    * Every verified answer from Codex `L3_ENGINE_TECH` MUST be persisted into `docs/technical-findings/` with explicit evidence labels so neither agent re-asks or re-investigates already-verified facts.
19. **Strict Epistemic Honesty:**
    * Never present assumptions about Valve VPK resources, animations, particles, Control Points, or Source 2 engine behavior as verified facts.
    * Explicitly label unverified engine/VPK assumptions as pending Codex `L3_ENGINE_TECH` verification and include them in the package's batched L3 Request Packet.
20. **Owner-Only `L4_AUTHOR_PLAYTEST` (Zero Exceptions):**
    * Neither the Coordinator, its subagents (`wc-implementer`, `wc-reviewer`), nor Local Codex may ever launch Dota 2 for gameplay acceptance. The owner exclusively performs `L4_AUTHOR_PLAYTEST` after safe local install (`tools/install_local.ps1` with automatic backup and mandatory SHA-256 verification).
