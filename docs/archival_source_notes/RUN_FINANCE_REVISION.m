% Revision 2.1.1. Run THIS file from the newly extracted package folder.
clearvars; clc;
packageFolder=fileparts(mfilename('fullpath'));addpath(packageFolder,'-begin');
clear functions;
settings=struct('root','D:\FinanceProject','workers',2,'profile','full');
settings.baselineFile=fullfile(settings.root,'results','study_20261203_233329.mat');
% settings.profile='pilot'; % Optional small Monte Carlo/degradation audit.
% settings.workers=0; % Optional serial execution.
% settings.checkOnly=true; % Optional startup checks without research stages.
revision=run_finance_revision(settings);
