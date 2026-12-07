function results = run_legacy_baseline(projectRoot, workers, profile)
%RUN_LEGACY_BASELINE Archived 1.0.1 import/analysis pipeline, not the final model.
% A newly generated MAT-file will not satisfy the preserved-baseline hash.
if nargin < 1, error('Finance:Root','Pass the data directory explicitly.'); end
if nargin < 2, workers = 0; end
if nargin < 3, profile = 'full'; end
repoRoot = fileparts(mfilename('fullpath'));
oldPath = path; restorePath = onCleanup(@()path(oldPath)); %#ok<NASGU>
oldFolder = pwd; restoreFolder = onCleanup(@()cd(oldFolder)); %#ok<NASGU>
core = fullfile(repoRoot,'matlab','legacy_baseline_1_0_1');
addpath(core,'-begin'); cd(core); rehash;
c = fin.config(char(projectRoot));
c.workers = workers; c.parallel = workers > 0; c.profile = char(profile);
results = run_finance_study(c);
end
