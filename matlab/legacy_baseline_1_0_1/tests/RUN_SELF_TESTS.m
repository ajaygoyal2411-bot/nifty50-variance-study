% Optional standalone deterministic checks; the main run invokes these itself.
packageFolder = fileparts(fileparts(mfilename('fullpath')));
addpath(packageFolder);
settings = fin.config(tempdir);
fin.selftest(settings);
