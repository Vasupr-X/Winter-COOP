**Red-Team review: `infra-r7-phases012` (`00f2b0b` vs `6c61f4f`)**

I only read the evidence files and changed nothing. Line numbers for new files map directly from the patch hunks. For `install_local.ps1`, they're my count of where the lines land in the new file.

**Evidence**
- **Validators:** exit 0. L1 has 0 FAIL, 1 WARN (the 5 Hz main tick, which is not new). L2 has 0 FAIL, 1 WARN (7 legacy modules that pull server code on the client, listed openly).
- **Mutation harness:** 13 PASS, 0 FAIL. 7 rules have no seeded-defect test yet, and the output says so (`mutation_tests_stdout.txt:14-20`).
- **Installer harness:** 14 PASS, 0 FAIL. It covers failure cases too: corrupt ledger, crash recovery with the old addon folder missing, an incomplete rollback, wrong branch, a `CHANGES_REQUESTED` verdict, ignored files in the game folder, a `tools/` edit after review, and an unknown `command` key.
- **Gameplay code:** the only change is `modifier_wc_trace.lua:1-5`. When the file loads on the client, it now defines a hidden stub instead of loading the server-only `winter.trace` module. The server definition (`winter/trace.lua:291-296`) also has `IsHidden=true`, and its other callbacks only do anything on the server, so client and server should behave the same. Everything else is tools, docs, catalog data or test fixtures.
- **No command execution from JSON:** `process_handoff.ps1` rejects unknown keys (lines 252-257 and 349-354) and checks every field. It treats `l3_tasks` as text only and calls the hard-coded installer with named parameters (lines 480-496).
- **Design docs:** `ELDER_TITAN_VISUAL_POLISH_DESIGN.md` and `COSMETICS_AND_PORTRAITS_PLAN.md` label each claim with its evidence level and keep unproven ItemDefs, control points and portrait behaviour marked as unverified. They contain no code and leave Elder Titan's accepted combat untouched. The values marked `[П]` are proposals that still need your approval before anyone implements them.

**Findings (none block the playtest)**
1. **Low, `install_local.ps1:452-473`, race when reclaiming a stale lock.** The lock file's PID is read, checked and deleted in separate steps. If two installers start at once after a crash, the second could delete the lock the first one just took. This is unlikely with one owner running installs. Fix: re-read the lock right before deleting it, or rename it instead of deleting.
2. **Low, `install_local.ps1:960-963`, crash recovery doesn't record a partial failure.** If recovery fails halfway through two folders (game + content), the transaction journal stays `SWAPPED`. The next run then wrongly reports an "Unrecoverable SWAPPED" error for the folder that was already restored. It stops safely, but the message points the wrong way. It should write `ROLLBACK_INCOMPLETE`, as the main rollback path does (around line 1600).
3. **Low, guards are opt-in in `install_local.ps1`.** Run directly without `-RequireVerified -ExpectedBranch -RequireClean`, it skips the review and branch checks and installs (still with backup and atomic swap). Only `process_handoff.ps1:480-488` forces them on. This is weaker than AGENTS.md §18 "MUST". Either refuse when no `-ReviewFile` is given, or say plainly in the docs that direct runs are manual and unchecked.
4. **Low, `run_cross_family_review.ps1:211-212`.** The exit code of the `git status` dirty check is never read, so if git fails the empty output counts as clean.
5. **Low, `run_cross_family_review.ps1:284-307`.** The mutation and installer harnesses run from the script's own folder, not from `-RepoRoot`. If `-RepoRoot` is a different worktree, that evidence comes from a different checkout.
6. **Info, `test_installer.ps1:53-54`.** It reads the child process's stdout and then stderr one after the other, which can hang if stderr fills up. It's test-only and hasn't happened in these runs.
7. **Info, `install_local.ps1:855-858`.** Cleanup after a successful install ignores errors silently. Only leftover temporary folders can result.

**Verification status**
- **L1_STATIC:** PASS.
- **L2_MOCK_LUA:** PASS.
- **L3_ENGINE_TECH:** not run. The installer was only tested against fake installs in `%TEMP%`, and the catalog exporter hasn't been run on a real Dota 2 install (its README says so).
- **L4_AUTHOR_PLAYTEST:** still to do. The one runtime change needs only a quick check: the trace modifier stays hidden and the client console shows no new errors.

VERDICT: APPROVE_FOR_PLAYTEST
