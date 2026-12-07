# Primary paper exhibits and audit outputs

The run writes ten primary tables (CSV and workbook):

1. Monthly completeness, feature eligibility, scored forecast origins and complete principal bands.
2. Forecast metrics on scored records, including GammaLog sensitivity.
3. Paired calendar-block comparisons at three prespecified lengths, 40 primary; Holm families labelled by block length.
4. Cohort-specific eligibility, conditional proxy means and decisions; aggregate samples differ.
5. Raw level versus augmented log-HAR projections, parameter widths and negative raw counts.
6. Remeasured strict versus repair-aware panel statuses and repair allowances under the new solver/completeness rules.
7. Controlled simulation failures, conditional and all-replication coverage, Wilson Monte Carlo intervals and widths; AuditCaseID matches Figure 7.
8. Degradation usable and reference-inclusion rates with unique-panel and actual repetition counts.
9. Existing ordinary-gap and event-window scenarios.
10. Four-way common-panel cohort means, matched RV/price effects and interaction. An empty common sample is reported, not filled by unequal-sample differences.

Ten figures cover payoff/completeness, eligible origins, gap/coarsening diagnostics, forecast QLIKE, raw-versus-log projections and full/zoomed proxy gaps, option repair/eligibility, simulation coverage with Monte Carlo uncertainty, degradation and legacy diagnostic coverage, boundary/gap sensitivity, and adjusted tests/common-session RV equality. Figures 5 and 6 retain full-range views. Figure 5 includes a separately labelled 1st-to-99th-percentile zoom; it does not remove observations from the full plot or estimates. Final manuscript captions and numbering should be edited to fit the approved proposal and journal.

Model metadata define HAR as augmented log-HAR. Mean22 and EWMA operate on matured horizon targets. Extra result CSVs contain all as-of forecasts including unscored origins, fitted-model provenance, tuning folds and parameters, every requested option scenario, all four cohorts, matched comparisons, forecast influence, proxy origin/expiry influence, simulation records and metric reconciliation. Extra CSVs are audit records, not extra main paper tables.

The study must not report the full completed option strip as observed-strike-only variance, scenario error allowances as observed spreads, reference inclusion as truth coverage, projection parameter intervals as outcome prediction intervals, or a cross-measure proxy gap as an identified same-payoff structural VRP.
