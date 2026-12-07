# Data and frozen-run prerequisites

## Public source data

Aparna Bhat. *Nifty spot, futures and options one-minute data from 2017 to 2020*, version 1, Zenodo, 2024.

DOI: https://doi.org/10.5281/zenodo.10899828

The archived record distributes the dataset under Creative Commons Zero 1.0 Universal. Obtain both original ZIP files without renaming or altering their contents:

| File | Expected MD5 |
|---|---|
| Nifty Options Data.zip | `717d15361af52d1d654b4909d998967e` |
| Nifty spot and futures data.zip | `240aecc77a7275ec2f05a092b976bf91` |

The archived baseline importer handles these ZIP files without manual extraction. Keep exactly one options archive and one spot/futures archive in the data root. Raw archives are not bundled here.

## Final revision prerequisite

The final revision consumes the preserved version 1.0.1 result object, its option panels and observation ledger, and either the original import cache or referenced spot files. It verifies the baseline SHA-256 recorded in the README. The original baseline may contain absolute paths; preserve the referenced project layout.

Running the archived baseline importer on the same public data can create another baseline, but MAT-file identity is not inferred from dataset identity. A new baseline is not silently interchangeable with the frozen file. A general fresh-data replication route would require a separately versioned change to the current identity and input-handling design, plus validation of the resulting run. That change was not made in this repository package.

## Compact reporting inputs

The repository includes compact output snapshots rather than the raw archives or complete execution object. They allow the final figures, CSV table panels, raw-probability reporting and saved tail-scenario sensitivity to be regenerated without the baseline.

The final tail comparison fixes the original complete principal cohorts and physical projections and substitutes the already estimated tail-fraction scenario. Its annual mean gaps are 0.0006413288008090128, 0.0006859358052279283 and 0.005422069905750851 for 2018–2020. These are reporting checks, not new fitted results.
