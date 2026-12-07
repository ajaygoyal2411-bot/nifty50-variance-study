% Version 1.0.1: no datasets and no parallel pool are needed for these checks.
packageFolder=fileparts(mfilename('fullpath'));
addpath(packageFolder);
settings=fin.config(tempdir);
settings.parallel=false;
fprintf('Finance package %s standalone self-tests\n',settings.version);
fin.selftest(settings);
