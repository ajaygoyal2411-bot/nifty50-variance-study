# Finance study Revision 2.1.1

This package was built from your uploaded Revision 2 source. Its 28 MATLAB files reproduce the completed run's original aggregate code hash:

`be7130fa82e0c32b60c00b6977d247ea470bfcbb2c922a5212d03026142c31b1`

The earlier code-identity concern is resolved. The new package has a different source manifest and cache signature. Original data, baseline results and Revision 2 outputs are preserved.

## Correction in 2.1.1

The 2.1.0 scaled QP could move an already feasible Black-Scholes strip enough to fail the original repair accuracy test. The projection now returns numerically feasible raw curves unchanged, with zero objective and zero repair, using only an arithmetic-roundoff guard. Curves requiring repair use an active-set QP for correction variables, with primal and KKT residual checks. The original 1e-4 accuracy assertion is retained. See QP_FIX_211.md.

## Run once

1. Extract this ZIP into `D:\FinanceProject`. You should have `D:\FinanceProject\Finance_Revision_2_1_1\RUN_FINANCE_REVISION.m`.
2. Keep the original project folders, including `cache`, `extracted` if present, and `results`. Keep the preserved baseline `D:\FinanceProject\results\study_20261203_233329.mat`. The runner checks its SHA-256 against the reviewed baseline and stops if a different file was substituted.
3. Close running finance scripts, then enter these commands in MATLAB R2024b:

```matlab
cd('D:\FinanceProject\Finance_Revision_2_1_1');
run('RUN_FINANCE_REVISION.m');
```

The default is the full profile with two process workers. Startup tests run automatically before research stages. Do not disable a failing assertion. The package must be in its own folder; do not copy the new functions over an older package or keep the old package as MATLAB's current folder.

Optional: run `RUN_CHECKS_ONLY.m` first to execute startup checks without research stages. The full runner does not require this separate step. Set `settings.workers=0` in the full runner for serial operation; it also falls back to serial if a pool cannot start. Set `settings.profile='pilot'` to reduce Monte Carlo and degradation repetitions. Pilot still processes the empirical data and is not a substitute for full results.

## Toolboxes

Required: Statistics and Machine Learning Toolbox, and Optimization Toolbox. Optional: Parallel Computing Toolbox. No new toolbox is required. The Gamma log-link sensitivity model uses `fitglm` from the already installed Statistics toolbox. Econometrics Toolbox is not needed for the custom HAC routine.

## Output

The new run is written under:

`D:\FinanceProject\Finance_Revision_2_1_1_Output\run_<signature>`

The folder contains ten primary CSV tables and one workbook, up to ten one-page figures in FIG/vector PDF/600-dpi PNG, the MATLAB result object, configuration, logs, source and resolved-path manifests, and additional row-level audit CSVs. Extra audit CSVs are reproducibility evidence, not additional proposed paper tables.

A failed graphics export does not erase completed numerical stages: the MATLAB result object is saved before rendering and stage caches can be reused. A changed source or scientific configuration generates a different signature. Do not move old caches into the new output folder to force reuse.

## Changes that affect interpretation

- Refitting no longer depends on future outcome completeness. Predictions with missing future outcomes remain in `all_asof_forecasts.csv`; only scoring excludes them.
- Fit metadata describe the model actually used, including frozen training indices and fit seed. Tuning outcomes must mature before the 2019 parameter freeze.
- Regression solves use the original/augmented least-squares system. `GammaLog` is a prespecified positive arithmetic-mean sensitivity, not a replacement chosen to improve the March result.
- Every requested option scenario is logged. Prices/constraints/objectives are scaled for numerical solves. Partial envelopes remain diagnostic and cannot supply complete-scenario primary bands. Complete-panel counts may decrease; that is an informative outcome, not an error to bypass.
- Tail contributions, raw negative linear projections, constrained diagnostics, influence by origin and expiry, matched factorial cohorts and conditional/all-replication simulation coverage are exported separately.
- The primary projection is now the RAW linear projection and its RAW parameter interval. The old nonnegative transformation is separately labelled. A raw negative projection is not called a valid negative physical variance.
- Table 10 now reports common-panel factorial comparisons. Model definitions and interpretation notes are in metadata and the status report.
- Deterministic degradation conditions run once per panel. Random conditions retain the configured repetitions. Row counts therefore differ from 2.0.
- The expensive legacy log-HAR bootstrap diagnostic is disabled by default. It is not used for primary inference; forecast block-bootstrap comparisons and Monte Carlo audits remain enabled. Enabling it produces a legacy retained-row diagnostic, not a calendar-correct primary interval.

No outlier is deleted or capped. No claim of a structural variance risk premium or universal 95% empirical coverage is made. The 2020 period remains retrospective development. The original proposal was not in the supplied ZIP, so complete proposal coverage cannot yet be certified.

## Validation limits

MATLAB is unavailable in the preparation environment. The package passed grammar parsing and package-call resolution, independent scaled-LP and algebra checks, and includes MATLAB startup regression tests to run on your installation. This is a revised runnable candidate, not a claim that the full revised MATLAB study has already run successfully. See VALIDATION_21.json and THEORY_AND_VALIDATION.md.

After completion, upload the new `run_<signature>` folder as one ZIP. If it stops, send the first error and the new log; preserve all audit exports already created. The large panel-level scenario audits are the evidence needed to distinguish solver failures, invalid tails and incompatible price scenarios.
