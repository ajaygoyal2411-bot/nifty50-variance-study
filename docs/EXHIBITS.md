# Manuscript exhibits and computational exports

The final article has nine figures and ten numbered tables. Some tables contain multiple panels. The original MATLAB run also writes other diagnostics; its raw exhibit numbering is not the final article numbering.

| Manuscript exhibit | Repository source |
|---|---|
| Figure 1 | Editable `reporting/assets/Figure_01_Connected_Workflow.svg` |
| Figures 2–9 | `reporting/scripts/replot_figures.py` and `reporting/figure_source_data/` |
| Table 1: literature | Curated `saved_summary_inputs/Manuscript_Table_01.csv` |
| Table 2: construction settings | Curated `saved_summary_inputs/Manuscript_Table_02.csv` |
| Table 3: models and selected settings | Curated `saved_summary_inputs/Manuscript_Table_03.csv`; exact selection registry also included |
| Table 4A–B | Source `Table_03A.csv` and `Table_03B.csv` |
| Table 5, three horizons | Source `Table_04_H5.csv`, `Table_04_H10.csv`, `Table_04_H20.csv` |
| Table 6 | Original paired comparison source plus raw p-values, exported by `summarise_saved_run.py` |
| Table 7A–B | Source `Table_06A.csv`, `Table_06B.csv`; quartile interval labels corrected |
| Table 8, three designs | Source `Table_07_CIR.csv`, `Table_07_Linear1.csv`, `Table_07_Linear20.csv` |
| Table 9 | Source `Table_08.csv` |
| Table 10A–B | Source `Table_09A.csv`, `Table_09B.csv` |

`export_manuscript_tables.py` applies these mappings and exports 17 CSV panels for the ten numbered tables. The original snapshot filenames are preserved under `reporting/tables/` for provenance. CSV files are not Word layout templates.

Additional tail-scenario comparisons, ridge rounding differences and chosen parameter summaries are exported separately for verification. Their findings are already integrated into the main manuscript text; they are not claims of additional estimated models.
