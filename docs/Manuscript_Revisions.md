# Response to the student feedback

The principal estimators, evaluation period, numerical eligibility rules, nine figures and original reported estimates are retained. Additions below use verified saved Revision 2.1.1 outputs, with no new MATLAB estimation.

| Comment | Revision or decision |
|---|---|
| 1. Extreme tail result | Accepted as a sensitivity concern. The Results now compare the two already specified tail fractions on the same 493 complete principal panels. Annual mean gaps under the alternative are 0.000641, 0.000686 and 0.005422 for 2018–2020. The influential panel’s implied proxy falls from 0.969861 to 0.351918 (63.7%); its observed-strike component is unchanged. The Discussion explicitly treats the extreme as tail-completion instability. No post hoc exponent floor or new tail-family calibration is claimed. |
| 2. India VIX benchmark | The official methodology is cited and the absent external benchmark is disclosed. India VIX is annualised 30-day volatility from option quotes and two expiries, whereas the study uses unannualised single-expiry proxies from sampled prices. A valid comparison needs a historical benchmark series, time matching and maturity/scale alignment. No comparison statistic was invented. |
| 3. Independent test period | The retrospective status of 2020 is retained. A later period would count as independent evaluation only with methods frozen before inspecting those observations. No 2021–2025 data or new evaluation was added. |
| 4. Statistical tests | Raw p-values were recovered and added to Table 6. At the primary 40-session block length they range from 0.076 to 0.921; none is below 0.05. Holm adjustment was independently recalculated for all three block lengths. The primary minimum of 0.076 multiplied by 21 already exceeds one, explaining why every adjusted p-value is 1.000. The text explains why percentile intervals and absolute centred-bootstrap tests are not dual under asymmetry. Diebold–Mariano and Hansen–Lunde–Nason references are added as complementary methods, with no claim that these additional tests were run. |
| 5. Ridge similarity | The actual Revision 2.1.1 selected-parameter registry was recovered and checked against the preserved source-manifest hash. Ridge selected 1, 1 and 0.01 at horizons 5, 10 and 20. The zero-penalty inference is corrected: the 20-session forecasts are close but differ at full precision. Selected elastic-net and tree settings are also documented in Table 3. |
| 6. Foundational citations | Added Britten-Jones and Neuberger (2000) and Bollerslev, Tauchen and Zhou (2009). Figlewski (2010), Diebold and Mariano (1995), Hansen, Lunde and Nason (2011), and the official India VIX methodology are also cited where relevant. All 43 references and citations are renumbered in first-appearance Vancouver order. |
| 7. Readability | Rewrote the abstract with a direct quantitative finding; simplified key Discussion paragraphs; reduced the notation lookup from 51 to 31 rows while leaving auxiliary definitions beside their equations. The 22 numbered equations remain unchanged and editable. Necessary limits on the estimand and inference remain explicit. |
| 8. Declarations | Added the user-confirmed absence of funding and conflicts, data/code availability, and a disclosure covering ChatGPT assistance with code, drafting, editing and references. Authors and affiliations are omitted as instructed. No GitHub repository was published or claimed. |

## Remaining work that would require a separate analysis

- A validated alternative tail family or admissible exponent-floor rerun, with all affected constraints and scenario envelopes recomputed.
- A time- and maturity-aligned empirical India VIX comparison.
- An untouched later-period evaluation with frozen modelling decisions.
- Additional forecast-comparison procedures, if desired, using declared dependence specifications.
- Public deposit of the exact execution-matched MATLAB code and reporting materials, with an approved repository URL or DOI.

The three previously unresolved option panels remain excluded. Their numerical issues cannot be repaired by editing the manuscript. The code-availability statement therefore does not claim a public deposit. The Word citations are formatted text; the bibliography exports can be imported into Zotero.
