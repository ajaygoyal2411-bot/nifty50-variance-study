% Optional preflight. The main full runner executes these checks automatically.
clearvars;clc;
packageFolder=fileparts(mfilename('fullpath'));addpath(packageFolder,'-begin');clear functions;
settings=struct('root','D:\FinanceProject','workers',0,'profile','full','checkOnly',true);
settings.baselineFile=fullfile(settings.root,'results','study_20261203_233329.mat');
preflight=run_finance_revision(settings);
