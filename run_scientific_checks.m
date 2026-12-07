function run_scientific_checks()
%RUN_SCIENTIFIC_CHECKS Synthetic MATLAB checks, with no research data required.
repoRoot = fileparts(mfilename('fullpath'));
oldPath = path; restorePath = onCleanup(@()path(oldPath)); %#ok<NASGU>
oldFolder = pwd; restoreFolder = onCleanup(@()cd(oldFolder)); %#ok<NASGU>
core = fullfile(repoRoot,'matlab','revision_2_1_1');
addpath(core,'-begin'); cd(core); rehash;
rev.path_audit(core);
c = fin.config(tempdir);
c = rev.config(c,struct('profile','pilot','workers',0));
c = fin.environment(c);
TEST_FINANCE_REVISION(c);
TEST_REVISION_21(c);
fprintf('All synthetic MATLAB checks completed. No market estimation was run.\n');
end
