# Winter Coop Simulation Lab — Package 8c Baseline Freeze (Control Group)

- **Git Freeze Tag (pushed to `origin`):** `sim-lab/pkg8c-baseline-stage9`
- **Freeze Commit SHA:** `c349f5f5d57e2c662aafac0fdefd02e81d91c7e8`
- **Pinned Game Code Base:** `dev/r7-pkg8-l3fixes` (Package 8c), base commit `bcc331306acf8ede4a03c577ac33a61d9346e2a3` (reviewed game commit `1783ae7159c4e0f5fa004522020270e65413eebe`)
- **SHA-256 Manifest:** [`simulation/artifacts/baseline_pkg8c_manifest.json`](../artifacts/baseline_pkg8c_manifest.json) (**58** frozen files: all 12 exported pure-Lua models, all PyTorch `.pt` checkpoints, all evaluation JSONs, all 7 demo traces, and the `2.04 MB` offline portable viewer ZIP)
- **Verification at Freeze:** `L1_STATIC=PASS (12/0/1)`, `L2_MOCK_LUA=PASS (96/0/1 + 17/17 test_sim_lab.py)`, `L3_ENGINE_TECH=NOT_RUN`, `L4_AUTHOR_PLAYTEST=NOT_RUN`.

## Purpose (Control Group Preservation)
Per Owner Mandate §1 (*"Сохранение достигнутых результатов"*), **NONE** of the Package 8c trained models, checkpoints, reports, traces, or configs are overwritten or deleted during the Package 9 sync and Phase 2 experiments.
- Every Package 8c exported policy (`exported_horde_policy[_gen2,_gen3].lua`, `exported_hero_policy[_gen2,_gen3].lua`, `exported_director_policy.lua`, `exported_mirror_policy.lua`, `exported_greevil_policy.lua`, `exported_economy_policy.lua`, `exported_pudge_junior_weights.lua`, `exported_boss_tactics_policy.lua`) serves as an immutable **control group** for zero-shot evaluation under Package 9 mechanics, boss CC immunity, and Act I–III enemy density (`density_cfg.lua`) before any Phase 2 retraining begins.
- Any Phase 2 retrained policy MUST be saved under a distinct versioned filename (e.g. `*_pkg9_v1.lua` / `artifacts/generations/*_pkg9*.pt`).

## Exact Reproduction of the Frozen Package 8c Environment
```powershell
git checkout -b repro/pkg8c-baseline sim-lab/pkg8c-baseline-stage9
simulation\.venv\Scripts\python.exe simulation\python\tests\test_sim_lab.py -v
```
