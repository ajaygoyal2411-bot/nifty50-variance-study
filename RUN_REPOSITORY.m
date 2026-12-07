% Run from the repository root. Edit only this local settings block as needed.
clearvars; clc;
repoRoot = fileparts(mfilename('fullpath'));
addpath(repoRoot,'-begin');
settings = struct('root','D:\FinanceProject','workers',2,'profile','full');
settings.baselineFile = fullfile(settings.root,'results','study_20261203_233329.mat');
% settings.workers = 0;       % Serial execution.
% settings.checkOnly = true; % Baseline-dependent preflight only.
results = run_repository(settings);
