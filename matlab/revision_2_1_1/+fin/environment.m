function c=environment(c)
needed={'Statistics and Machine Learning Toolbox','Optimization Toolbox'};
funcs={'fitrensemble','quadprog'}; ok=false(2,1);
for j=1:2,ok(j)=~isempty(which(funcs{j}));end
T=table(string(needed(:)),ok,'VariableNames',{'Product','InstalledFunction'});
writetable(T,fullfile(c.paths.metadata,'toolbox_check.csv')); disp(T);
if any(~ok)&&c.strictToolboxes
 error('Finance:Toolboxes','Install R2024b Statistics and Machine Learning Toolbox and Optimization Toolbox. Read README_INSTALL_AND_RUN.md.');
end
assert(~isempty(which('linprog')),'Finance:LP','linprog is required for measurement bounds.');
c.hasStats=ok(1); c.hasParallel=license('test','Distrib_Computing_Toolbox');
c.hasEconometrics=~isempty(which('garch')); c.matlabVersion=version;
c.poolWorkers=0;
if c.parallel && c.hasParallel
 try
  pool=gcp('nocreate'); if isempty(pool),pool=parpool('Processes',c.workers);end
  c.poolWorkers=pool.NumWorkers;
 catch ME
  detail=getReport(ME,'extended','hyperlinks','off');
  fid=fopen(fullfile(c.paths.logs,'parallel_startup_failure.txt'),'w');
  if fid>=0,fprintf(fid,'%s',detail);fclose(fid);end
  warning('Finance:Parallel','Parallel startup failed; continuing serially: %s',ME.message);
 end
end
fprintf('Parallel workers: %d. Import stays serial to limit memory.\n',c.poolWorkers);
end
