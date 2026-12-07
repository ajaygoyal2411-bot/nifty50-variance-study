function R=run_finance_revision(s)
if nargin==0,s=struct('root','D:\FinanceProject','workers',2,'profile','full');end
packageRoot=fileparts(mfilename('fullpath'));pathAudit=rev.path_audit(packageRoot);
if ~isfield(s,'baselineFile'),s.baselineFile=fullfile(s.root,'results','study_20261203_233329.mat');end
assert(isfile(s.baselineFile),'Finance:Baseline','Preserved baseline not found: %s. Set settings.baselineFile explicitly.',s.baselineFile);
fprintf('Reading preserved baseline: %s\n',s.baselineFile);b=load(s.baselineFile,'R');B=b.R;clear b;
assert(strcmp(B.config.version,'1.0.1'),'Finance:BaselineVersion','Select the completed version 1.0.1 baseline.');
c=rev.config(B.config,s);c.baselineFile=s.baselineFile;c.baselineHash=fin.util('hashfile',s.baselineFile,'SHA-256');
sourceManifest=rev.source_manifest(packageRoot);c.codeHash=fin.util('hashtext',jsonencode(sourceManifest));c.baselineSignature=B.config.signature;
assert(strcmp(c.baselineHash,'37b5912081911af5eb5ca884551ef1595fea6449b008081e4fcec5fc495f6ef3'),'Finance:BaselineIdentity','Baseline differs from the reviewed completed baseline. Do not substitute a different study silently.');
[spot,c.spotSourceHash]=loadspot(B,s.root);spot=rev.validate_spot(spot);
scientific=c;scientific=rmfield(scientific,intersect(fieldnames(scientific),{'paths','runID','signature','root','baselineFile','matlabVersion','poolWorkers','hasStats','hasParallel','hasEconometrics','checkOnly'}));
c.signature=fin.util('hashtext',jsonencode(scientific));
out=fullfile(s.root,'Finance_Revision_2_1_1_Output',['run_' c.signature(1:16)]);names={'metadata','cache','results','figures','tables','reports','logs'};
for j=1:numel(names),c.paths.(names{j})=fullfile(out,names{j});if ~isfolder(c.paths.(names{j})),mkdir(c.paths.(names{j}));end,end
c.runID=char(datetime('now','Format','yyyyMMdd_HHmmss'));diary(fullfile(c.paths.logs,['revision_' c.runID '.txt']));logCleanup=onCleanup(@()diary('off')); %#ok<NASGU>
fprintf('Finance research revision %s (%s profile)\n',c.version,c.profile);
c=fin.environment(c);pool=[];if c.hasParallel,pool=gcp('nocreate');end;restore=[];
if ~isempty(pool)
 try
  previous=pool.IdleTimeout;pool.IdleTimeout=Inf;restore=onCleanup(@()restoreIdle(pool,previous)); %#ok<NASGU>
 catch ME
  warning('Finance:IdleTimeout','Could not extend pool idle timeout: %s. Simulation loops still cap worker use.',ME.message);
 end
end
writetable(sourceManifest,fullfile(c.paths.metadata,'source_manifest.csv'));writetable(pathAudit,fullfile(c.paths.metadata,'resolved_matlab_functions.csv'));
TEST_FINANCE_REVISION(c);TEST_REVISION_21(c);
if c.checkOnly,R=struct('status',"preflight_passed",'config',c);fprintf('Preflight passed. No research stage was run.\n');return;end
fin.util('json',fullfile(out,'REVISION_CONFIGURATION.json'),c);
D=fin.cached('gap_aware_targets',c,@()rev.targets(spot,B.daily,c));
% Predeclared endpoint coarsening/event-boundary scenarios: no model selection.
sensitivity=table;
for limit=[5 10 15]
 for shift=[-1 0 1]
  cc=c;cc.ordinaryGapMinutes=limit;cc.maxPathBridge=max(15,limit+5);cc.eventWindowShift=shift;
  if limit==10&&shift==0,z=D;else,z=rev.targets(spot,B.daily,cc);end
  ix=year(z.Dates)==2020;valid=isfinite(z.RV(ix,z.primary));
  sensitivity=[sensitivity;table(limit,shift,sum(valid),sum(all(isfinite(z.X(ix,:)),2)),mean(z.RV(ix,z.primary),'omitnan'), ...
   'VariableNames',{'MaxOrdinarySourceGap','VendorEventShift','Finite2020RV','Eligible2020Features','Mean2020ObservedRV'})]; %#ok<AGROW>
 end
end
measurement=fin.cached('measurement_repaired',c,@()remeasure(B.panels,c));M=measurement.Panels;
cs=c;cs.repairEnvelope=false;strictMeasurement=fin.cached('measurement_strict',c,@()remeasure(B.panels,cs));
F=fin.cached('revised_forecasts',c,@()seededForecast(D,M,c));
U=fin.cached('revised_conditional_premiums',c,@()rev.premium(D,M,c));
Ustrict=fin.cached('strict_RV_level_HAR_audit',c,@()rev.premium(B.daily,strictMeasurement.Panels,cs));
UrvOnly=fin.cached('RV_only_factorial',c,@()rev.premium(D,strictMeasurement.Panels,cs));
UpriceOnly=fin.cached('price_only_factorial',c,@()rev.premium(B.daily,M,c));
G=fin.cached('revised_option_degradation',c,@()rev.degradation(B.panels,M,U,c));
A=fin.cached('new_information_matched_mean_audit',c,@()rev.simulation(c));
pairedTests=rev.forecast_tests(F,D,c);
cohorts=struct('strict',Ustrict,'rvOnly',UrvOnly,'priceOnly',UpriceOnly,'both',U);
[matched,matchedSummary]=rev.factorial(cohorts);[forecastInfluence,proxyInfluence]=rev.influence(F,U);
R=struct('config',c,'strictDaily',B.daily,'daily',D,'measure',M,'forecasts',F,'premium',U,'strictPremium',Ustrict, ...
 'degradation',G,'rvOnlyPremium',UrvOnly,'priceOnlyPremium',UpriceOnly,'meanAudit',A,'sensitivity',sensitivity,'pairedTests',pairedTests,'baselineMeasurement',strictMeasurement.Panels,'baselineForecasts',B.forecasts, ...
 'baselinePremium',B.premium,'baselineSimulation',B.simulation);
R.reconciliation=rev.reconcile(F);
R.optionScenarioAudit=measurement.Scenarios;R.strictScenarioAudit=strictMeasurement.Scenarios;
R.matchedFactorial=matched;R.matchedSummary=matchedSummary;R.forecastInfluence=forecastInfluence;R.proxyInfluence=proxyInfluence;
save(fullfile(c.paths.results,'revision_results.mat'),'R','-v7.3');
rev.report(R,out);
fprintf('\nRevision completed. Read %s\n',fullfile(c.paths.reports,'REVISION_STATUS.md'));
end
function result=remeasure(P,c)
P=P(P.AgeLimit==c.primaryAge&P.ClockShift==c.optionLabelShift&P.Lag==0,:);[M,A]=fin.measure('market',P,c);result=struct('Panels',M,'Scenarios',A);
end
function [spot,sourceHash]=loadspot(B,root)
cache=fullfile(root,'cache',['import_' B.config.signature '.mat']);
if isfile(cache),z=load(cache,'spot');spot=z.spot;sourceHash=fin.util('hashfile',cache,'SHA-256');return;end
% Read already-extracted spot CSVs using the known headerless schema.
A=B.manifest;assert(all(ismember({'Archive','Path'},A.Properties.VariableNames)),'Finance:ManifestSchema','Baseline manifest requires Archive and Path; restore the original baseline rather than guessing archive identity.');A=A(A.Archive==2,:);spot=table;hashes="";
for j=1:height(A)
 [~,nm,ext]=fileparts(A.Path(j));if ~strcmpi(nm,'NIFTY')||~strcmpi(ext,'.csv'),continue;end
 assert(isfile(A.Path(j)),'Finance:Source','Original spot source unavailable: %s',A.Path(j));
 hashes=hashes+string(fin.util('hashfile',A.Path(j),'SHA-256'));
 fid=fopen(A.Path(j),'r');line=fgetl(fid);fclose(fid);n=numel(strsplit(line,','));assert(ismember(n,[8 9]));
 op=delimitedTextImportOptions('NumVariables',n,'Delimiter',',');op.DataLines=[1 Inf];op.VariableNames=cellstr("V"+(1:n));op.VariableTypes=[{'string','string','string'},repmat({'double'},1,n-3)];
 t=readtable(A.Path(j),op);tm=datetime(t.V2+" "+t.V3,'InputFormat','yyyy/MM/dd HH:mm');
 good=isfinite(t.V4)&isfinite(t.V5)&isfinite(t.V6)&isfinite(t.V7)&~isnat(tm)&t.V6>=0&t.V5>=max(t.V4,t.V7)-1e-8&t.V6<=min(t.V4,t.V7)+1e-8;
 spot=[spot;table(tm(good),t.V4(good),t.V5(good),t.V6(good),t.V7(good),'VariableNames',{'Time','Open','High','Low','Close'})]; %#ok<AGROW>
end
assert(~isempty(spot),'Finance:Spot','No source spot CSVs found.');spot=sortrows(spot,'Time');
 [gr,~]=findgroups(spot.Time);count=accumarray(gr,1);
 for group=find(count>1)',q=spot{gr==group,{'Open','High','Low','Close'}};assert(all(abs(q-q(1,:))<1e-10,'all'),'Finance:SpotConflict','Conflicting spot timestamp; refusing to choose a price.');end
 [~,ix]=unique(spot.Time);spot=spot(ix,:);sourceHash=fin.util('hashtext',hashes);
end
function restoreIdle(pool,value)
try,if isvalid(pool),pool.IdleTimeout=value;end,catch,end
end

function F=seededForecast(D,M,c)
old=rng;cl=onCleanup(@()rng(old));rng(c.seed+44000,'twister'); %#ok<NASGU>
F=fin.forecast(D,M,c);
end
