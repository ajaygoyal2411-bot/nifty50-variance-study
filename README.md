# NIFTY 50 variance measurement and forecasting

Computational code and publication reporting materials for **Measurement sensitivity and uncertainty in NIFTY 50 variance comparisons and forecasts**.

The final analysis is Revision **2.1.1**. Its 39 MATLAB files listed in `provenance/executed_matlab_source_manifest.csv` are preserved byte for byte in `matlab/revision_2_1_1`. New repository launchers and reporting scripts are outside that frozen source directory. A separate legacy baseline pipeline is included because the revision consumes its preserved inputs; it is not the final estimator.

## What can be run

| Task | Entry point | Inputs |
|---|---|---|
| Synthetic scientific checks | `run_scientific_checks` in MATLAB | Required MATLAB toolboxes; no market data or baseline |
| Final revision | `run_repository(settings)` or `RUN_REPOSITORY.m` | Preserved baseline MAT-file and its referenced source data/cache |
| Archived baseline import and study | `run_legacy_baseline(projectRoot,workers,profile)` | Two original dataset ZIP files |
| Final manuscript table panels | `python reporting/scripts/export_manuscript_tables.py` | Bundled compact reporting snapshots |
| Tail, tuning and raw probability summaries | `python reporting/scripts/summarise_saved_run.py` | Bundled snapshots, or original saved run CSVs using `--run-dir` |
| Publication Figures 2–9 | `python reporting/scripts/replot_figures.py` | Bundled plotting snapshots and installed Times New Roman |
| Figure 1 | `reporting/assets/Figure_01_Connected_Workflow.svg` | Editable vector asset; no statistical estimation |

## MATLAB quick start

MATLAB R2024b was used for the completed study. Required products: **Statistics and Machine Learning Toolbox** and **Optimization Toolbox**. **Parallel Computing Toolbox** is optional. The analysis implements its own covariance and bootstrap routines; Econometrics Toolbox is not required.

Extract the repository into its own directory. Open MATLAB in the repository root. Do **not** use `addpath(genpath(...))`: the legacy and final packages intentionally contain different `+fin` implementations.

Run synthetic checks first:

```matlab
run_scientific_checks;
```

Then run the final revision with your original project data:

```matlab
settings = struct('root','D:\FinanceProject','workers',2,'profile','full');
settings.baselineFile = fullfile(settings.root,'results','study_20261203_233329.mat');
results = run_repository(settings);
```

Alternatively, edit the settings block in `RUN_REPOSITORY.m` and run that file. Set `workers=0` for serial execution. The original code also falls back to serial when parallel startup fails. Set `checkOnly=true` for the baseline-dependent original preflight. A `pilot` profile reduces simulation and degradation repetitions and does not reproduce the full manuscript settings.

The function defaults to the `FINANCE_PROJECT_ROOT` environment variable if provided, otherwise `D:\FinanceProject` on Windows. Explicit settings take precedence.

### Important baseline dependency

The final revision intentionally requires the preserved version 1.0.1 baseline:

`study_20261203_233329.mat`

Expected SHA-256:

`37b5912081911af5eb5ca884551ef1595fea6449b008081e4fcec5fc495f6ef3`

Keep the original project cache and the source files/paths referenced by that baseline. The baseline binary, raw data archives, extracted data, caches and complete research output objects are **not included** in this repository ZIP. A newly generated baseline will not automatically satisfy the frozen-baseline identity guard. Do not disable that guard to label a different execution as the published run.

This is a code and reporting repository, not a self-contained raw-data-to-paper reproduction bundle. See [data access](docs/DATA_ACCESS.md) for the exact prerequisites and [validation](docs/VALIDATION.md) for what was checked.

## Python reporting

The summary and table-export scripts use only the Python standard library. From the repository root:

```bash
python reporting/scripts/summarise_saved_run.py
python reporting/scripts/export_manuscript_tables.py
```

Generated files are written to `reporting/generated/`. These scripts regenerate reporting summaries from saved values; they do not refit models. For original full run exports:

```bash
python reporting/scripts/summarise_saved_run.py --run-dir "D:/FinanceProject/Finance_Revision_2_1_1_Output/run_b119384ed2e00823"
```

To regenerate publication plots, install the optional reporting dependencies and Times New Roman:

```bash
python -m pip install -r requirements-reporting.txt
python reporting/scripts/replot_figures.py
```

The plot script fails explicitly if Times New Roman is unavailable. An installed font file can be supplied with `--font-path /path/to/times.ttf`. Do not commit proprietary font files. Plot exports go to `reporting/figures/`; no model estimation is performed.

Tables 1–3 are curated manuscript CSV snapshots, including the chosen tuning settings. The remaining table panels come from the preserved computational exports. Table 6 includes both raw and Holm-adjusted probabilities. The separate tail-scenario summaries reproduce the additional comparisons reported after the student feedback; they do not replace the principal estimates. See [exhibit mapping](docs/EXHIBITS.md).

## Source verification

```bash
python tools/verify_repository.py
```

This verifies the frozen MATLAB source hashes, package-call closure and the packaged file manifest. Git attributes disable line-ending conversion for the frozen MATLAB files, because changing their bytes changes the analysis identity.

Optional independent numerical checks require the packages in `requirements-checks.txt`. The original Python reference scripts are retained under `matlab/revision_2_1_1/tests/`. The original `check_revision_21.py` also supports an optional MATLAB grammar check requiring `tree-sitter` and `tree-sitter-matlab`. These Python checks do not execute MATLAB.

## Scientific scope

- The empirical evaluation is retrospective and covers 2017–2020.
- The conditional proxy gap compares different payoff constructions; it is not identified as a same-payoff structural variance risk premium.
- Three partial option panels remain excluded, including the documented unresolved solver cases.
- No India VIX empirical comparison, later-period test, new tail family, Diebold–Mariano test or model confidence set was added to the completed estimation.
- Original MATLAB outputs include diagnostics that are not all manuscript exhibits. The publication scripts regenerate the retained figures and tables separately.

## Layout

- `matlab/revision_2_1_1/`: execution-matched analysis and original scientific checks.
- `matlab/legacy_baseline_1_0_1/`: separate archived importer/baseline code.
- `reporting/`: publication scripts, compact snapshots and workflow vector.
- `references/`: final 43-record Zotero-importable bibliography and Vancouver style.
- `provenance/`: original source manifest and configuration.
- `docs/`: dependencies, validation, exhibit mapping and manuscript changes.
- `tools/`: repository checks.

The files in `docs/archival_source_notes/` are unchanged historical preparation records. Some predate the successful user-side MATLAB run; use the current README and validation document for repository status.

Repository: https://github.com/ajaygoyal2411-bot/nifty50-variance-study (private). No software licence has been assigned; see `LICENSE_STATUS.md`.
