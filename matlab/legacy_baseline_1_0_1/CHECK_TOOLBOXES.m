% Run before the main package if you want an installation report only.
clc; disp(version); ver;
products={'Statistics and Machine Learning Toolbox','Optimization Toolbox','Parallel Computing Toolbox'};
features={'Statistics_Toolbox','Optimization_Toolbox','Distrib_Computing_Toolbox'};
functions={'fitrensemble','quadprog','parpool'};
for k=1:numel(products)
 fprintf('%s: installed function=%d, licence test=%d\n',products{k},~isempty(which(functions{k})),license('test',features{k}));
end
fprintf('A licence test does not guarantee an available floating licence seat.\n');
