# Validation status of this repository package

## Preserved execution identity

The supplied completed Revision 2.1.1 run contains a source manifest with **39 MATLAB files**. Each has been copied byte for byte into `matlab/revision_2_1_1/` and independently checked against its recorded SHA-256. The source-set check also confirms that no extra MATLAB files were added inside that directory. New launchers are outside the source-signature scope.

The archived original convenience launcher is retained under `docs/archival_source_notes/`. It is historical material, not the repository entry point. The separate version 1.0.1 baseline source is retained for its input/import history; it is not substituted for the final revision.

## Checks executed during packaging

- Frozen source-file hashes and final package-call closure.
- Original independent numerical reference checks for feasible Black–Scholes curve identity, scaled option-bound optimisation, raw negative projections and failed-replication denominators.
- Original reference checks for known linear means, complete-grid accounting, event-interior invariance, the conditional variance-state mean and synthetic repair-envelope feasibility.
- Final reporting summaries regenerated from compact snapshots and independently from original full run CSVs, with exact agreement of the numerical JSON summaries.
- Holm adjustments reconciled for all three declared block lengths.
- Seventeen CSV panels exported for the ten final manuscript tables, including raw probabilities in Table 6.
- Python source compilation and the repository file-manifest check.

Detailed numerical results are in `provenance/REPOSITORY_VALIDATION.json`.

## What was not executed here

MATLAB is not installed in the packaging environment. The new repository launchers and full market/simulation estimation were not executed here. MATLAB runtime checks are supplied through `run_scientific_checks` and the final runner; the completed user-side run is the basis for the execution-matched source identity. Independent Python checks do not establish MATLAB runtime equivalence or empirical model validity.

The plotting script and its numerical inputs are copied unchanged from the publication reporting package. It requires an installed Times New Roman font and was not rerendered as part of this code-only packaging step.

## Remaining scientific and portability limits

The final revision requires the preserved baseline hash and referenced source data. It is not a general fresh-data pipeline. Three partial option panels remain excluded, with the numerical issues disclosed in the manuscript. Their tolerances and eligibility rules were not relaxed in this repository.

The period remains retrospective. The package does not implement new independent evaluation years, a validated alternative tail family, India VIX benchmarking, Diebold–Mariano tests or a model confidence set. The added tail comparison reads existing scenario outputs and changes no principal fitted model.
