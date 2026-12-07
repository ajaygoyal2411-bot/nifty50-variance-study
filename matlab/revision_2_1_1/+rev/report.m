function report(R,out)
c=R.config;D=R.daily;B=R.strictDaily;M=R.measure;U=R.premium;A=R.meanAudit;
T=cell(10,1);T(:)={table};months=(datetime(2017,1,1):calmonths(1):datetime(2020,12,1))';
for mo=months'
 ix=D.Dates>=mo&D.Dates<mo+calmonths(1);origins=0;if ~isempty(R.forecasts.Rows),origins=sum(R.forecasts.Rows.Model=="HAR"&R.forecasts.Rows.Horizon==20&R.forecasts.Rows.OriginDate>=mo&R.forecasts.Rows.OriginDate<mo+calmonths(1));end
 n=0;if ~isempty(U),n=sum(U.Origin>=mo&U.Origin<mo+calmonths(1)&~U.IsStress&U.FullScenarioAvailable&U.HACStatus=="ok_model_conditional");end
 T{1}=[T{1};table(string(mo,'yyyy-MM'),sum(ix),sum(isfinite(B.RV(ix,B.primary))),sum(isfinite(D.RV(ix,D.primary))),sum(all(isfinite(D.X(ix,:)),2)),origins,n, ...
 'VariableNames',{'Month','ExpectedSessions','StrictFiniteRV','ObservedFiniteRV','ObservedFeatureOrigins','HAR20EvaluationOrigins','FullScenarioPrincipalPanels'})]; %#ok<AGROW>
end
T{2}=R.forecasts.Metrics;T{3}=R.pairedTests;
for cohort=["strict_RV_strict_options","observed_RV_strict_options","strict_RV_repaired_options","observed_RV_repaired_options"]
 if cohort=="strict_RV_strict_options",u=R.strictPremium;
 elseif cohort=="observed_RV_strict_options",u=R.rvOnlyPremium;
 elseif cohort=="strict_RV_repaired_options",u=R.priceOnlyPremium;
 else,u=U;end
 if isempty(u),continue;end
 for yearLabel=2018:2020
  q=u(year(u.Origin)==yearLabel&~u.IsStress,:);if isempty(q),continue;end
  valid=q.FullScenarioAvailable&q.HACStatus=="ok_model_conditional";
  T{4}=[T{4};table(cohort,yearLabel,height(q),sum(valid),numel(unique(q.Expiry(valid))),mean(q.ConditionalProxyGap(valid),'omitnan'), ...
   sum(q.ConditionalGapDecision(valid)=="positive"),sum(q.ConditionalGapDecision(valid)=="negative"),sum(q.ConditionalGapDecision(valid)=="inconclusive"), ...
   'VariableNames',{'Cohort','Year','ObservedPhysicalTargets','ConditionalBands','ExpiryEpisodes','MeanConditionalProxy','Positive','Negative','Inconclusive'})]; %#ok<AGROW>
 end
end
if ~isempty(U)
 for yr=2018:2020
  for bin=1:3
   edges=[1 6 11 29];q=U(year(U.Origin)==yr&~U.IsStress&U.Horizon>=edges(bin)&U.Horizon<edges(bin+1),:);if isempty(q),continue;end
   T{5}=[T{5};table(yr,string(sprintf('%d-%d',edges(bin),edges(bin+1)-1)),height(q),mean(q.LogHARMean),mean(q.LevelHARMean),median(q.LevelHigh-q.LevelLow,'omitnan'),sum(q.HACStatus~="ok_model_conditional"),mean(q.ObservedRangeGap,'omitnan'),sum(q.RawLevelMean<0), ...
    'VariableNames',{'Year','TradingHorizon','N','MeanLogHAR','MeanLevelHAR','MedianHACWidth','InvalidProjectionIntervals','MeanObservedRangeGap','NegativeRawProjections'})]; %#ok<AGROW>
  end
 end
end
for view=["remeasured_strict","repair_aware_scenario"]
 if view=="remeasured_strict",m=R.baselineMeasurement;m=m(m.AgeLimit==c.primaryAge&m.ClockShift==c.optionLabelShift,:);else,m=M;end
 keys=unique(table(year(m.Origin),m.Status,'VariableNames',{'Year','Status'}));
 for j=1:height(keys)
  k=keys(j,:);q=m(year(m.Origin)==k.Year&m.Status==k.Status,:);budget=NaN;if ismember('MaxAddedRepairBudget',q.Properties.VariableNames),budget=mean(q.MaxAddedRepairBudget,'omitnan');end
  T{6}=[T{6};[table(view,'VariableNames',{'View'}) k table(height(q),mean(q.Repair,'omitnan'),budget,'VariableNames',{'Panels','MeanProjectionRepair','MeanMaximumAddedEnvelopeBudget'})]]; %#ok<AGROW>
 end
end
T{7}=A.Metrics;
% Preserve and explicitly diagnose the old oracle coverage; never rebrand it.
S=R.baselineSimulation.Rows;legacy=table;
for sc=unique(S.Scenario)'
 q=S(S.Scenario==sc&S.Partition=="final"&S.Status=="ok",:);pl=q.MeasureHigh-q.CombinedHigh;ph=q.MeasureLow-q.CombinedLow;
 legacy=[legacy;table(sc,height(q),mean(pl<=q.OraclePhysical&ph>=q.OraclePhysical),mean(q.PhysicalEstimate-q.OraclePhysical), ...
 'VariableNames',{'LegacyScenario','ValidN','LegacyPhysicalBootstrapCoverage','LegacyPhysicalBias'})]; %#ok<AGROW>
end
T{8}=R.degradation.Summary;T{9}=R.sensitivity;
T{10}=R.matchedSummary;
for j=1:10
 if isempty(T{j}),T{j}=table("No eligible records; see status.",'VariableNames',{'Status'});end
 writetable(T{j},fullfile(c.paths.tables,sprintf('Table_%02d.csv',j)));safeexcel(T{j},fullfile(c.paths.tables,'Revision_Tables.xlsx'),sprintf('Table_%02d',j));
end
writetable(D.Audit,fullfile(c.paths.metadata,'observed_payoff_ledger.csv'));
writeif(U,fullfile(c.paths.results,'revised_premium_records.csv'));writeif(R.forecasts.Rows,fullfile(c.paths.results,'revised_forecast_records.csv'));writetable(M,fullfile(c.paths.results,'revised_measurement_records.csv'));
writetable(A.Rows,fullfile(c.paths.results,'information_matched_audit_records.csv'));
writetable(legacy,fullfile(c.paths.results,'legacy_physical_coverage.csv'));
writeif(R.degradation.Rows,fullfile(c.paths.results,'revised_degradation_records.csv'));writetable(c.events,fullfile(c.paths.metadata,'declared_event_windows.csv'));
writeif(R.reconciliation,fullfile(c.paths.results,'forecast_metric_reconciliation.csv'));
writeif(R.optionScenarioAudit,fullfile(c.paths.results,'option_scenario_audit.csv'));
writeif(R.strictScenarioAudit,fullfile(c.paths.results,'strict_option_scenario_audit.csv'));
writeif(R.forecasts.AllRows,fullfile(c.paths.results,'all_asof_forecasts.csv'));
writeif(R.forecasts.Fits,fullfile(c.paths.results,'fitted_model_provenance.csv'));
writeif(R.forecasts.TuningFolds,fullfile(c.paths.results,'tuning_fold_audit.csv'));
writeif(R.forecasts.Tuning,fullfile(c.paths.results,'selected_model_parameters.csv'));
writeif(R.strictPremium,fullfile(c.paths.results,'cohort_strict.csv'));
writeif(R.rvOnlyPremium,fullfile(c.paths.results,'cohort_rv_only.csv'));
writeif(R.priceOnlyPremium,fullfile(c.paths.results,'cohort_price_only.csv'));
writeif(R.matchedFactorial,fullfile(c.paths.results,'common_panel_factorial.csv'));
writeif(R.matchedSummary,fullfile(c.paths.results,'matched_factorial_summary.csv'));
writeif(R.forecastInfluence,fullfile(c.paths.results,'forecast_influence.csv'));
writeif(R.proxyInfluence,fullfile(c.paths.results,'proxy_origin_and_expiry_influence.csv'));
modelLabels=table(["HAR";"Ridge";"ElasticNet";"Bag";"Boost";"GammaLog";"Mean22";"EWMA"], ...
 ["Augmented log-HAR with global in-sample smearing";"Augmented ridge log model with global smearing";"Augmented elastic-net log model with global smearing";"Bagged log-target trees with global in-sample smearing";"Boosted log-target trees with global in-sample smearing";"Gamma arithmetic-mean model with log link, sensitivity";"Mean of last 22 matured horizon targets";"EWMA of matured horizon targets, retained-row clock"], ...
 'VariableNames',{'Model','Definition'});writetable(modelLabels,fullfile(c.paths.metadata,'model_definitions.csv'));
% Ten one-page exhibits with explicit scaling and no small auto exponents.
set(groot,'defaultAxesFontName',c.font,'defaultAxesFontSize',12,'defaultTextFontName',c.font,'defaultTextFontSize',12,'defaultAxesTitleFontSizeMultiplier',1,'defaultAxesLabelFontSizeMultiplier',1);
assert(any(strcmpi(listfonts,c.font)),'Finance:Font','Times New Roman is required.');
[f,t]=newfig(2,1);nexttile(t);plot(D.Dates,B.RV(:,B.primary)*1e4,'.',D.Dates,D.RV(:,D.primary)*1e4,'.');ylabel('Daily variance x 10,000');legend('Strict baseline','Observed-payoff sensitivity');title('(a) Payoff definitions');nexttile(t);q=T{1}(startsWith(T{1}.Month,'2020'),:);bar([q.StrictFiniteRV q.ObservedFiniteRV]);xticks(1:12);xticklabels(extractAfter(q.Month,5));xlabel('2020 month');ylabel('Finite RV days');title('(b) Completeness without synthetic prices');finish(f,1,c);
[f,t]=newfig(2,1);nexttile(t);bar(q.HAR20EvaluationOrigins);xticks(1:12);xticklabels(extractAfter(q.Month,5));ylabel('HAR 20-session origins');title('(a) Revised retained evaluation');nexttile(t);bar(q.FullScenarioPrincipalPanels);xticks(1:12);xticklabels(extractAfter(q.Month,5));ylabel('Principal scenario panels');xlabel('2020 month');title('(b) RV recovery does not override option eligibility');finish(f,2,c);
[f,t]=newfig(2,1);nexttile(t);scatter(D.Audit.MaxOrdinarySourceGap,D.Audit.RevisedRV*1e4,12,'filled');xlabel('Largest ordinary source gap (minutes)');ylabel('Observed payoff x 10,000');title('(a) Source-gap diagnostics');nexttile(t);bar(D.Dates,D.Audit.OrdinaryCoarseIntervals);xlabel('Date');ylabel('Coarse ordinary intervals');title('(b) Coarsening is recorded, not hidden');finish(f,3,c);
[f,t]=newfig(3,1);for h=[5 10 20],nexttile(t);q=T{2};if ismember('Horizon',q.Properties.VariableNames),q=q(q.Partition=="final"&q.Horizon==h,:);scatter(1:height(q),q.QLIKE,30,'filled');xticks(1:height(q));xticklabels(q.Model);end;ylabel('QLIKE');title(sprintf('%d sessions: retrospective revised sample',h));end;finish(f,4,c);
[f,t]=newfig(3,1);nexttile(t);
if ~isempty(U),scatter(U.LogHARMean*1e4,U.LevelHARMean*1e4,12,'filled');end
xlabel('Augmented log-HAR x 10,000');ylabel('Raw projection x 10,000');title('(a) Mean-model comparison: full range');
nexttile(t);q=U;
if ~isempty(U),q=U(U.FullScenarioAvailable&~U.IsStress,:);scatter(q.Origin,q.ConditionalProxyGap*1e4,12,'filled');yline(0,'k--');end
xlabel('Origin');ylabel('Proxy gap x 10,000');title('(b) Complete scenarios: full range');
nexttile(t);
if ~isempty(q)
 scatter(q.Origin,q.ConditionalProxyGap*1e4,12,'filled');yline(0,'k--');zoom=quantile(q.ConditionalProxyGap(isfinite(q.ConditionalProxyGap))*1e4,[.01 .99]);
 if numel(zoom)==2&&all(isfinite(zoom))&&zoom(2)>zoom(1),ylim(zoom);end
end
xlabel('Origin');ylabel('Proxy gap x 10,000');title('(c) Zoom: 1st to 99th percentiles; all values in (b)');finish(f,5,c);
[f,t]=newfig(2,1);nexttile(t);q=M(M.Status=="ok",:);scatter(q.MaxAddedRepairBudget,(q.Upper-q.Lower)*1e4,12,'filled');xlabel('Maximum added price budget');ylabel('Scenario width x 10,000');title('(a) Cost of admitting projected prices');nexttile(t);q=T{6};v=zeros(4,2);for y=2017:2020,for j=1:2,views=["remeasured_strict","repair_aware_scenario"];v(y-2016,j)=sum(q.Panels(q.Year==y&q.View==views(j)&q.Status=="ok"));end,end;bar(2017:2020,v);legend('Strict options','Repair-aware scenarios');ylabel('Eligible primary panels');title('(b) Eligibility by declared measurement view');finish(f,6,c);
[f,t]=newfig(2,1);nexttile(t);q=A.Metrics(A.Metrics.Method=="RawHAC",:);errorbar(1:height(q),q.UnconditionalCoverage,q.UnconditionalCoverage-q.UnconditionalLow,q.UnconditionalHigh-q.UnconditionalCoverage,'o','LineStyle','none');hold on;yline(.95,'--','95% target');ylim([0 1]);ylabel('All-replication coverage');title('(a) Raw HAC: cases in Table 07');nexttile(t);q=A.Metrics(A.Metrics.Method=="PooledSimulationCalibration",:);errorbar(1:height(q),q.UnconditionalCoverage,q.UnconditionalCoverage-q.UnconditionalLow,q.UnconditionalHigh-q.UnconditionalCoverage,'o','LineStyle','none');hold on;yline(.95,'--','95% target');ylim([0 1]);xlabel('AuditCaseID in Table 07');ylabel('All-replication coverage');title('(b) Simulation calibration');finish(f,7,c);
[f,t]=newfig(2,1);nexttile(t);q=R.degradation.Summary;if ~isempty(q),q=q(q.Final==1,:);bar([q.UsableFraction q.UnconditionalReferenceInclusion]);xticks(1:height(q));xticklabels(q.Condition);xtickangle(25);legend('Usable','Usable and reference included');end;ylabel('All experiments');title('(a) Revised observation degradation; counts in Table 08');nexttile(t);q=legacy;plot(q.LegacyScenario,q.LegacyPhysicalBootstrapCoverage,'-o');hold on;yline(.95,'--','95% target');ylim([0 1]);xlabel('Legacy simulation scenario');ylabel('Oracle physical-mean coverage');title('(b) Original misspecification remains visible');finish(f,8,c);
[f,t]=newfig(2,1);nexttile(t);q=T{9};g=q.VendorEventShift==0;plot(q.MaxOrdinarySourceGap(g),q.Finite2020RV(g),'-o');xlabel('Permitted ordinary source gap (minutes)');ylabel('Finite 2020 RV');title('(a) Prespecified coarsening scenarios');nexttile(t);g=q.MaxOrdinarySourceGap==10;plot(q.VendorEventShift(g),q.Mean2020ObservedRV(g)*1e4,'-o');xlabel('Vendor event boundary shift (minutes)');ylabel('Mean observed RV x 10,000');title('(b) Boundary scenarios, not tuning choices');finish(f,9,c);
[f,t]=newfig(2,1);nexttile(t);if ismember('HolmP',T{3}.Properties.VariableNames),primary=T{3}(T{3}.PrimaryBlock,:);scatter(1:height(primary),primary.HolmP,24,'filled');yline(.05,'--','5% threshold');end;ylabel('Holm-adjusted p');xlabel('Primary-block comparison in Table 03');title('(a) Multiplicity remains controlled');nexttile(t);g=isfinite(B.RV(:,B.primary))&isfinite(D.RV(:,D.primary));scatter(B.RV(g,B.primary)*1e4,D.RV(g,D.primary)*1e4,12,'filled');xlabel('Strict RV x 10,000');ylabel('Observed RV x 10,000');title('(b) Common-session payoff comparison');finish(f,10,c);
fid=fopen(fullfile(c.paths.reports,'REVISION_STATUS.md'),'w');cl=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'# Revision status\n\nVersion %s; profile %s. Baseline %s.\n\n',c.version,c.profile,c.baselineFile);
fprintf(fid,'Market bands combine conditional linear-projection parameter uncertainty with assumed option scenarios. The coarsened observed-price payoff differs from the continuous log-contract quantity, so their difference is a cross-measure proxy gap, not a same-payoff structural VRP. No universal 95%% coverage or true premium-sign claim is made.\n\n');
fprintf(fid,'Observed-payoff RV uses real endpoints and explicit interval coarsening. It is not a reconstruction of latent intragap quadratic variation. Vendor-aligned halt/auction windows are declared assumptions.\n\n');
fprintf(fid,'The original baseline is preserved. Old 2020 results have been inspected; this revision is retrospective, not a fresh untouched test. New simulation seeds and pooled calibration remain separate.\n\n');
fprintf(fid,'Revised physical-target records: %d.\n',height(U));
if ~isempty(U),fprintf(fid,'Finite model-conditional COMPLETE-scenario bands: %d.\n',sum(U.FullScenarioAvailable&U.HACStatus=="ok_model_conditional"));end
fprintf(fid,'Raw linear projections and raw parameter bands are primary; nonnegative transformations are separate diagnostics. Partial option envelopes do not count as complete-scenario bands.\n');
fprintf(fid,'Partial repaired option panels: %d. See every requested scenario in results/option_scenario_audit.csv.\n',sum(M.Status=="partial_scenarios"));
fprintf(fid,'Source identity of the uploaded 2.0.0 package matched its completed run. This 2.1.0 run uses a new source manifest and science signature.\n');
fprintf(fid,'Paper Table 10 reports four-way matched cohort means; missing common panels are reported explicitly.\n');
fprintf(fid,'No original strike-gap/minimum-strike eligibility rule was relaxed. Repaired price envelopes are NOT observed bid/ask intervals.\n');
fprintf(fid,'Revised observation degradation holds the level-HAR physical point fixed. References are proxies, not truth; deterministic repeats are not independent panels.\n');
fprintf(fid,'New mean audit coverage, including failures, must be examined before scientific conclusions. A code run is not a validation guarantee.\n');
end
function [f,t]=newfig(r,c)
f=figure('Visible','off','Color','white','Units','inches','Position',[.5 .5 7.2 9.2]);t=tiledlayout(f,r,c,'TileSpacing','compact','Padding','compact');
end
function finish(f,n,c)
set(findall(f,'-property','FontName'),'FontName',c.font);set(findall(f,'-property','FontSize'),'FontSize',12);ax=findall(f,'Type','axes');
for j=1:numel(ax),grid(ax(j),'on');ax(j).XMinorGrid='on';ax(j).YMinorGrid='on';ax(j).YAxis.Exponent=0;ax(j).Box='on';end
base=fullfile(c.paths.figures,sprintf('Figure_%02d',n));drawnow;savefig(f,[base '.fig']);exportgraphics(f,[base '.pdf'],'ContentType','vector','BackgroundColor','white');exportgraphics(f,[base '.png'],'Resolution',c.pngDPI);close(f);
end
function safeexcel(T,path,sheet)
x=[T.Properties.VariableNames;table2cell(T)];for j=1:numel(x),v=x{j};if isnumeric(v)&&isscalar(v),if isnan(v),x{j}='NA';elseif isinf(v),if v>0,x{j}='Inf';else,x{j}='-Inf';end,end,end,end;writecell(x,path,'Sheet',sheet);
end
function writeif(T,path)
if ~isempty(T),writetable(T,path);end
end
