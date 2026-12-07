# Changes from the exact uploaded 2.0 source

## Confirmed source identity

The user's uploaded package contains 28 MATLAB files. Its original concatenated source hash is be7130fa82e0c32b60c00b6977d247ea470bfcbb2c922a5212d03026142c31b1, matching the completed run. The earlier reviewed copy included an extra source file; that aggregate mismatch was not evidence that the user ran altered code. This package uses sorted relative-path/per-file hashes instead.

## Execution and scientific changes

- +fin/forecast.m: prediction production separated from outcome scoring; actual frozen model provenance exported; tuning outcomes mature before freeze; deterministic per-fit seeds.
- +fin/model.m: rank-aware least-squares and augmented ridge solve; arithmetic prediction/log prediction/smear/leverage/range diagnostics; optional Gamma log-link comparison added as GammaLog.
- +fin/measure.m: dimensionless projection and scaled LPs; independent endpoint residual/objective checks; every requested scenario audited, including invalid tails; complete versus partial statuses; separate wing contributions; actual unique strike counts.
- +rev/hac.m and premium.m: primary raw linear projections/parameter intervals retained; nonnegative transformation separate; optional expensive legacy log-HAR bootstrap disabled by default; future realised outcome absence no longer prevents projection production.
- +rev/forecast_tests.m: paired block tests on complete trading-calendar grid with explicit missing paired losses; block lengths 25/40/60 and separately labelled Holm families; 40 primary.
- +rev/factorial.m: four-way common-key comparisons separate from unequal-sample eligibility summaries.
- +rev/influence.m: origin-level forecast SSE influence and origin/expiry proxy influence.
- +rev/coverage.m and simulation.m: failed simulation rows retained; valid/all-replication coverage and failure fractions; raw-centred calibration; actual degrees of freedom; new frozen independent evaluation seeds.
- +fin/degrade.m: deterministic conditions computed once; random-condition repetitions retained.
- Runner: pinned baseline filename and hash, source/path checks, duplicate spot validation on cached and fallback routes, full scientific signature, separate 2.1 output folder, numeric result save before graphics.
- Report: all audit CSVs, automatic forecast metric reconciliation, Table 10 matched comparisons, raw projection counts, full-range and explicitly labelled zoom, Monte Carlo error bars, Times New Roman 12, compact subplots, grids and 600-dpi PNG/vector PDF.

## What this revision does not claim

It does not establish the cause of every previous LP failure without the new market diagnostics. It does not remove the March observations or guarantee improved rankings, signs, coverage or publication prospects. It does not convert retrospective 2020 results to untouched validation. The level-projection interval, Gamma forecast and option scenario envelope have distinct roles. Raw negative linear projections are not interpreted as negative physical variance.

## Remaining research choices

The full proposal must still be mapped to these outputs. Payoff matching for structural variance-premium identification, independent validation beyond the inspected market sample, and externally justified tail/price-error restrictions require further research decisions. The defaults preserve the previous declared gap/window/wing grid and add transparent diagnostics rather than selecting assumptions to produce a preferred conclusion.

## Runtime validation

See VALIDATION_21.json for executed independent and grammar checks. MATLAB startup tests are included and run automatically on the user's installation. No MATLAB runtime or full revised empirical run was available during preparation.
