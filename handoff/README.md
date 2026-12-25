# Winter Coop — Non-Circular Handoff & Hardened Installer

This directory stores declarative handoff artifacts linking committed game slices, immutable independent reviews, and verified local installation results **without circular SHA dependencies** and **without executing arbitrary commands from JSON**.

## Lifecycle (Zero Circular SHA Dependency)

1. **Request (`handoff/requests/<req_id>.json`)** — generated with `tools/gen_handoff.ps1` and committed **with** game commit `C`. Contains NO self-referential commit SHA.
2. **Independent Review (`handoff/reviews/<req_id>.json`)** — generated **after** commit `C` exists via `tools/run_cross_family_review.ps1` (headless Claude Opus 5.5 primary, explicit fallback chain). Binds immutably to:
   - `reviewed_commit_sha = C`
   - `reviewed_tree_sha = git rev-parse C^{tree}`
3. **Verification & Atomic Install (`tools/process_handoff.ps1` -> `tools/install_local.ps1`)** — verifies immutability via:
   ```powershell
   git diff <reviewed_commit_sha>..HEAD -- files-mentioned-by-the-user-dota/
   ```
   This diff **must be empty** (and no uncommitted changes may exist in `files-mentioned-by-the-user-dota/`). Adding `handoff/reviews/<req_id>.json` or `handoff/results/<req_id>.result.json` never invalidates `reviewed_commit_sha`, while **any** edit to game files immediately invalidates the review.
4. **Result (`handoff/results/<req_id>.result.json`)** — records `installed_commit_sha`, `reviewed_commit_sha`, `validators_exit`, `install_status`, `backup_dir`, and `timestamp_utc`.

## Security Guarantee: Zero Arbitrary Command Execution

- `tools/process_handoff.ps1` and `tools/install_local.ps1` **reject unknown JSON keys** and validate strict whitelisted declarative schemas (`req_id`: `^[a-zA-Z0-9._-]+$`, `branch`: `^[a-zA-Z0-9._/-]+$`, boolean `include_content`/`vmap_changed`, optional 64-hex `expected_vpk_sha256`).
- They **never** run shell commands, script blocks, or paths taken from JSON (`l3_tasks` is informational checklist text only).
- Installation strictly targets only hardcoded `game\dota_addons\winter_coop` (and optionally `content\dota_addons\winter_coop`) inside `-DotaRoot`.

## 4 Hard Safety Guards (`tools/install_local.ps1`)

1. **Branch / clean tree / origin sync:** validates exact `-ExpectedBranch`, rejects detached HEAD, rejects dirty trees (`-RequireClean`), verifies `HEAD` is an ancestor of `origin/<branch>` (`-RequireOriginSync`, skipped only via `-SkipOriginCheck` for offline tests).
2. **Verified review & immutability:** requires `verdict == "APPROVE_FOR_PLAYTEST"`, valid commit/tree SHAs, and empty diff on `files-mentioned-by-the-user-dota/` since `reviewed_commit_sha`. `tools/process_handoff.ps1` also independently re-runs `tools/run_validators.ps1` and requires exit `0`.
3. **Partial-install protection (atomic staging swap):** checks `dota2` is not running (unless `-IgnoreDotaProcess` in tests), recovers unfinished `install_tx.json` from crashed prior runs, stages a full copy to same-volume `winter_coop.__staging_<txId>` and verifies 100% SHA-256 parity **before** touching live files, creates a verified backup in `<BackupRoot>\backup_<ts>`, performs atomic rename swaps (`game` and optional `content`), verifies final SHA-256 (plus optional `-ExpectedVpkSha256` on `maps\winter_coliseum.vpk`), and automatically rolls back all swapped targets on any error.
4. **Concurrency lock & idempotency:** acquires atomic `<BackupRoot>\install.lock` and maintains external `<BackupRoot>\applied_ledger.json` keyed by `"<RequestId>|<ReviewedCommitSha>"`. Re-running skips cleanly (`SKIPPED_ALREADY_APPLIED`) only when live `winter_coop` SHA-256 fingerprint still matches `tree_sha256` (manual deletion/modification triggers reinstall).

## Cross-Family Review Wrapper (`tools/run_cross_family_review.ps1`)

- Builds raw unparaphrased evidence pack in `%TEMP%\wc_review_<req_id>\` (`git_diff.patch`, `git_diff_stat.txt`, `git_log.txt`, `git_status.txt`, `validators_stdout.txt`).
- Invokes `agy --model <model> --mode plan --print-timeout "<TimeoutSec>s" --add-dir <evidenceDir> -p=<prompt>`.
- Retries transient errors (`loadCodeAssist: EOF`, timeouts, fatal stderr, missing/ambiguous verdict) with backoff `5s`, `15s`, `30s`.
- Fallback chain:
  1. `claude-opus-5-5-high` (`CROSS_FAMILY_CLAUDE`)
  2. `claude-sonnet-5-5-high` (`CROSS_FAMILY_CLAUDE`)
  3. `gemini-4-carbon-high` (`SAME_FAMILY_FALLBACK` — loudly warned and flagged in JSON)
- Exit codes: `0` = `APPROVE_FOR_PLAYTEST` (or `-DryRun`), `2` = `CHANGES_REQUESTED` (review JSON still written), `1` = wrapper/infrastructure failure.

## JSON Schemas

### `handoff/requests/<req_id>.json`
`schema_version` (`1`), `req_id`, `branch`, `slice`, `include_content` (`bool`), `vmap_changed` (`bool`), `expected_vpk_sha256` (`""` or 64-hex), `playtest_card`, `l3_tasks` (`string[]`), `created_utc`.

### `handoff/reviews/<req_id>.json`
`schema_version` (`1`), `req_id`, `base_ref`, `reviewed_commit_sha` (40-hex), `reviewed_tree_sha` (40-hex), `verdict` (`APPROVE_FOR_PLAYTEST` | `CHANGES_REQUESTED`), `reviewer_model`, `review_family` (`CROSS_FAMILY_CLAUDE` | `SAME_FAMILY_FALLBACK`), `attempts`, `timestamp_utc`, `summary_path`.

### `handoff/results/<req_id>.result.json`
`schema_version` (`1`), `req_id`, `branch`, `installed_commit_sha`, `reviewed_commit_sha`, `validators_exit`, `install_status` (`COMMITTED` | `SKIPPED_ALREADY_APPLIED` | `FAILED_ROLLED_BACK` | `FAILED_VALIDATORS`), `backup_dir`, `review_family`, `vmap_changed`, `l3_tasks_pending`, `timestamp_utc`.

## PowerShell 5.1 Usage Examples

```powershell
# 1. Generate declarative handoff request before committing slice C
powershell -ExecutionPolicy Bypass -File tools/gen_handoff.ps1 -ReqId pkg-r7-01 -Slice "et-floor-fix" -L3Tasks "verify_vpk_sha256"

# 2. Dry-run evidence pack for cross-family review (does not call agy)
powershell -ExecutionPolicy Bypass -File tools/run_cross_family_review.ps1 -ReqId pkg-r7-01 -BaseRef dev/r7-trunk -DryRun

# 3. Run real headless Claude Opus 5.5 review against committed HEAD
powershell -ExecutionPolicy Bypass -File tools/run_cross_family_review.ps1 -ReqId pkg-r7-01 -BaseRef dev/r7-trunk

# 4. Dry-run handoff install, then real atomic install
powershell -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -ReqId pkg-r7-01 -DotaRoot "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta" -WhatIf
powershell -ExecutionPolicy Bypass -File tools/process_handoff.ps1 -ReqId pkg-r7-01 -DotaRoot "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta"
```
