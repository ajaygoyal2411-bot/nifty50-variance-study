% Single-run entry point for MATLAB R2024b.
% Leave the two downloaded ZIP archives in D:\FinanceProject.
clearvars; clc;
packageFolder = fileparts(mfilename('fullpath'));
addpath(packageFolder);
settings = fin.config('D:\FinanceProject');
settings.parallel = false; % Set true after validating the Processes profile.
% settings.workers = 2; % Increase only if RAM permits.
% settings.profile = 'pilot'; % Optional debugging run; default is full.
results = run_finance_study(settings);
