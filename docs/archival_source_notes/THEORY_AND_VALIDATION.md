# Theory, changes and validation for 2.1.0

## Estimands

The observed-endpoint payoff is a sum of squared observed log returns with explicitly declared ordinary coarsening and event bridges. It does not reconstruct latent intragap quadratic variation. Event-window assumptions and the ordinary-gap grid are unchanged from 2.0.

The option quantity is a log-contract proxy obtained from a convex cross-strike curve plus explicit power-tail assumptions. Its observed-strike, left-tail and right-tail terms are recorded separately. The left term is 2 P(Kmin)/(B Kmin (alpha−1)); sensitivity diverges as alpha approaches one. Finite-option constructive lower bounds and an infinite unrestricted upper bound remain separate benchmarks. Declared candle-error/repair allowances are not observed bid–ask spreads.

The primary empirical band subtracts a RAW level linear-projection parameter interval from a COMPLETE assumed option-scenario envelope. It is a conditional cross-measure proxy. Different payoff definitions, projection misspecification, selected observations and finite-sample dependence preclude a universal same-payoff variance-premium or 95% coverage interpretation. The nonnegative point/interval intersection is exported as a distinct diagnostic with an empty-intersection status.

For Z equal to the training-only standardised design, the coefficient estimator uses a rank-aware least-squares solution. With P=pinv(Z), the bread is P P', avoiding a second rank decision on Z'Z. Calendar-indexed Bartlett score cross-products and n/(n−rank(Z)) form the HAC covariance. The primary interval is x beta plus/minus a Student critical times its parameter standard error. This is not a prediction interval and does not remove projection bias.

The added Gamma log-link model specifies log(E[Y|X])=X beta on the arithmetic-mean scale. It provides a positive-mean forecasting sensitivity using the same features and matured labels. Its comparison is retrospective. No Gamma mean interval is substituted into the level-projection analysis. The augmented log-HAR, ridge, elastic-net and tree models retain their original global smearing approach, now with explicit decomposition and leverage/range diagnostics.

## As-of timing

Predictions and model refits use current features and already matured training outcomes. Refitting is scheduled before retrospective outcome joining. ModelID, FitOrigin, training indices/hash, training cutoff, parameters and seed identify the actual fitted model. Tuning validation outcomes must end strictly before the 2019 parameter-freeze date. Future outcome absence cannot skip a production origin or alter an earlier refit.

Forecast loss comparisons use a full trading-calendar origin grid with missing paired losses retained as missing. The estimand is the mean difference conditional on both scores being observed; block resampling does not remove selection bias. Block lengths 25, 40 and 60 are reported, with 40 primary. Holm adjustment applies to the model/horizon family separately at each labelled block length, rather than selecting the most significant block.

## Option solver diagnostics

QP projections use call price divided by B F and strike divided by F. LP variables use price divided by B F; inequality rows and objectives are scaled, and original objective values and normalised primal residuals are checked independently. Every requested rate/forward/tail/noise combination has an audit row, even if its curve or tail is inadmissible. Requested, admissible and solved counts are distinct. A scenario subset is not treated as the complete prescribed envelope.

This revision does not assert that scaling resolves every failure in the previous market run. The new scenario records must establish what happened. Complete-panel eligibility is intentionally stricter; no threshold is chosen to recover a desired result.

## Controlled simulations

Exact CIR transitions and the existing observable-state integrated-variance surrogate are retained. The independent calibration and final seeds change for this revision and are frozen in configuration. Raw intervals remain primary; one pooled simulation critical is diagnostic only and is not applied to market bands. Coverage among valid replications, failure fraction and covered/all-replications coverage are separately recorded. Simulation errors become failed records rather than disappearing or being replaced. Designs share generated paths across lags/history comparisons, so their estimates are correlated.

The known-linear overlap control, CIR surrogate and legacy Heston study have different information sets/payoffs. Their coverage numbers cannot be presented as a single before-and-after improvement. A new Monte Carlo seed does not restore an untouched 2020 market holdout.

## Verification evidence

The original uploaded 28-file MATLAB source hash exactly matched the completed run's recorded aggregate hash. A sorted relative-path/per-file SHA-256 manifest identifies the new package and is regenerated in each run. MATLAB resolves every local package function to the extracted new folder or stops on shadowing.

Before delivery, static MATLAB grammar parsing and package-call checks were run. Independent Python reference checks evaluated scaled LP feasibility, currency-scale invariance, equality of separated-tail and full-objective calculations, negative raw projection preservation and failed-replication denominators. See VALIDATION_21.json. These checks do not execute MATLAB or establish market validity.

The MATLAB startup tests include the original scientific checks, observed-endpoint/cutoff/event checks, complete/partial scenario distinctions, rank-deficient regression, Gamma prediction, negative raw projection reporting, failure denominators, and a direct counterfactual against the actual forecast function where deleting a future outcome must not change prior predictions or fit identities. These tests have been supplied but have NOT been executed in MATLAB during preparation.

## Sources

- MathWorks least-squares solver: https://www.mathworks.com/help/matlab/ref/lsqminnorm.html
- MathWorks linear programming and tolerances: https://www.mathworks.com/help/optim/ug/linprog.html
- MathWorks Gamma/log-link GLM: https://www.mathworks.com/help/stats/fitglm.html
- Newey and West HAC covariance: https://www.nber.org/papers/t0055
- Duan smearing estimator: https://doi.org/10.1080/01621459.1983.10478017
- NSE circuit-breaker structure: https://www.nseindia.in/static/products-services/equity-market-circuit-breakers

The vendor-aligned March window endpoints are assumptions from the inspected timestamp ledger, not asserted exact exchange timestamps.
