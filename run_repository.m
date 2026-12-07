function results = run_repository(settings)
%RUN_REPOSITORY Run the execution-matched Revision 2.1.1 analysis.
% settings.root: original FinanceProject data directory.
% settings.baselineFile: preserved version 1.0.1 MAT-file (identity checked).
% settings.workers: 0 for serial or a positive process-worker limit.
% settings.profile: 'full' for manuscript settings, 'pilot' for a smaller audit.
% settings.checkOnly: true runs the original preflight without research stages.
if nargin < 1, settings = struct; end
assert(isstruct(settings) && isscalar(settings), 'Finance:Settings', ...
    'Pass one scalar settings structure. See README.md.');
repoRoot = fileparts(mfilename('fullpath'));
if ~isfield(settings,'root')
    configuredRoot = getenv('FINANCE_PROJECT_ROOT');
    if isempty(configuredRoot)
        if ispc, configuredRoot = 'D:\FinanceProject';
        else, configuredRoot = fullfile(repoRoot,'local_data'); end
    end
    settings.root = configuredRoot;
end
settings.root = char(settings.root);
if ~isfield(settings,'baselineFile')
    settings.baselineFile = fullfile(settings.root,'results','study_20261203_233329.mat');
end
if ~isfield(settings,'workers'), settings.workers = 2; end
if ~isfield(settings,'profile'), settings.profile = 'full'; end
if ~isfield(settings,'checkOnly'), settings.checkOnly = false; end
assert(isfolder(settings.root),'Finance:Root','Data root not found: %s',settings.root);
assert(isfile(settings.baselineFile),'Finance:Baseline', ...
    'The preserved baseline is required: %s. Read docs/DATA_ACCESS.md.',settings.baselineFile);
oldPath = path; restorePath = onCleanup(@()path(oldPath)); %#ok<NASGU>
oldFolder = pwd; restoreFolder = onCleanup(@()cd(oldFolder)); %#ok<NASGU>
core = fullfile(repoRoot,'matlab','revision_2_1_1');
addpath(core,'-begin'); cd(core); rehash;
results = run_finance_revision(settings);
end
