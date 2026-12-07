# Projection correction for the reported startup failure

The reported 2.1.0 failure occurred in fin.selftest, before any research stages ran. The already feasible Black-Scholes curve was unnecessarily passed to an interior-point QP after scaling prices by B F. Solver convergence tolerance on the scaled objective is not a direct bound on RMS price movement in index points. The actual repair magnitude was not printed by the old assertion, so its precise MATLAB value is unavailable from the supplied error report.

The correction preserves the projection problem and the self-test threshold:

1. Evaluate the raw curve against monotonicity, slope, convexity and price bounds. Permit only a matrix-arithmetic roundoff guard, derived from machine epsilon and the matrix/vector scale.
2. If feasible to roundoff, return the input exactly. Its squared-distance objective is zero, so no feasible alternative can improve the objective.
3. Otherwise solve for the correction delta: minimise ||delta||^2 subject to the shifted original constraints and bounds. Use quadprog's active-set method with an explicit intrinsic-value starting curve. This avoids cancellation between large quadratic and linear objective terms and avoids interior-point displacement of an already feasible input.
4. Check primal feasibility, stationarity and complementarity. Retain the original solver residual checks and the original repair < 1e-4 startup assertion. Add exact feasible-curve identity, genuine repair and projection-idempotence tests.

The sparse Black-Scholes strip from the failing self-test was independently reconstructed in Python. Its normalised raw violation is about 7.11e-15, below the arithmetic roundoff guard of 9.09e-13. The revised identity branch therefore returns zero repair in this reference calculation. All new MATLAB sources are grammar parsed. Actual MATLAB active-set execution has not been performed in the preparation environment; the included startup tests must pass on the user's MATLAB installation.

The complete package is supplied so that files from different versions need not be mixed. Extract it into D:\FinanceProject and run from Finance_Revision_2_1_1. The preserved baseline and two-worker settings are unchanged. A new source signature and separate Finance_Revision_2_1_1_Output folder prevent reuse of incompatible numerical caches.

MathWorks quadprog documentation describes the active-set algorithm and its required initial point: https://www.mathworks.com/help/optim/ug/quadprog.html
