function outputs(R,c)
% Ten PAPER tables and at most ten A4, one-page figures. Audit files are separate.
M=R.measure;D=R.daily;F=R.forecasts;U=R.premium;S=R.simulation;G=R.degradation;
T=cell(10,1);T{1}=table;T{2}=table;
for y=2017:2020
 f=R.files(R.files.YearLabel==y,:);e=R.expiry(R.expiry.YearLabel==y,:);
 T{1}=[T{1};table(y,height(f),sum(f.Canonical),sum(e.Verified),sum(f.DuplicateStatus=="conflict_quarantined"), ...
  'VariableNames',{'Year','SourceTextFiles','CanonicalContractFiles','ResolvedExpiryFolders','ConflictFiles'})]; %#ok<AGROW>
 ix=year(D.Dates)==y;
 T{2}=[T{2};table(y,sum(ix),sum(isfinite(D.RV(ix,D.primary))),mean(D.Coverage(ix,D.primary),'omitnan'), ...
  'VariableNames',{'Year','ExpectedSessions','CompleteFiveMinuteRV','MeanEndpointCoverage'})]; %#ok<AGROW>
end
T{3}=table(["Underlying";"Internal unit";"Annualisation";"Price type";"Cutoff";"Primary maturity";"Primary physical model";"Rates";"Tails";"Quote intervals";"Clock convention"], ...
 ["NIFTY spot";"Integrated decimal variance";"ACT/365";"Trade candle close";"15:20 IST";"7-35 calendar days";"Direct log-HAR with mean retransformation";"Assumed 0,4,6,8,10 percent";"Globally convex power-wing scenarios";"Unavailable; scenario intervals only";"Spot=end; option=start assumed, alternate tested"], ...
 'VariableNames',{'Quantity','Definition'});
T{4}=F.Metrics;T{5}=table;
if ~isempty(M)
 primary=M(M.AgeLimit==c.primaryAge&M.ClockShift==c.optionLabelShift,:);
 for y=2017:2020
  q=primary(year(primary.Origin)==y,:);ok=q.Status=="ok";
  T{5}=[T{5};table(y,height(q),sum(ok),mean(q.Repair(ok),'omitnan'),mean(q.Upper(ok)-q.Lower(ok),'omitnan'),mean(q.FeasibleFraction(ok),'omitnan'),mean(q.MaxGap(ok),'omitnan'), ...
   'VariableNames',{'Year','AttemptedPanels','FinitePanels','MeanRepair','MeanScenarioWidth','MeanFeasibleFraction','MeanMaxLogStrikeGap'})]; %#ok<AGROW>
 end
end
T{6}=S.Metrics;T{7}=S.Calibration;T{8}=G.Summary;T{9}=R.aggregate.Premium;
T{10}=table;
if ~isempty(G.Sensitivity)
 a=G.Sensitivity;keys=unique(a(:,{'AgeLimit','ClockShift'}));
 % Report each available sample and a strict intersection of panel identities.
 common=unique(a(:,{'Origin','Expiry'}));
 for j=1:height(keys)
  z=a(a.AgeLimit==keys.AgeLimit(j)&a.ClockShift==keys.ClockShift(j),:);
  common=intersect(common,unique(z(:,{'Origin','Expiry'})),'rows');
 end
 for sample=["Available","CommonAllConventions"]
  for j=1:height(keys)
   z=a(a.AgeLimit==keys.AgeLimit(j)&a.ClockShift==keys.ClockShift(j),:);
   if sample=="CommonAllConventions",z=z(ismember(z(:,{'Origin','Expiry'}),common,'rows'),:);end
   T{10}=[T{10};[keys(j,:) table(sample,height(z),mean(z.Premium,'omitnan'),mean(z.RateHigh-z.RateLow,'omitnan'),mean(z.TailHigh-z.TailLow,'omitnan'), ...
    'VariableNames',{'Sample','Panels','MeanPremium','MeanRateWidth','MeanTailWidth'})]]; %#ok<AGROW>
  end
 end
end
book=fullfile(c.paths.tables,'Paper_Tables.xlsx');if isfile(book),delete(book);end
for j=1:10
 if isempty(T{j})||width(T{j})==0,T{j}=table("No eligible observations; inspect study status and audit outputs.",'VariableNames',{'Status'});end
 writetable(T{j},fullfile(c.paths.tables,sprintf('Table_%02d.csv',j)));writetable(T{j},book,'Sheet',sprintf('Table_%02d',j));
end
% Supporting records, not additional manuscript tables.
writeif(F.Rows,fullfile(c.paths.results,'forecast_records.csv'));
writeif(F.Tuning,fullfile(c.paths.results,'tuning_registry.csv'));
writeif(R.aggregate.ForecastTests,fullfile(c.paths.results,'paired_forecast_tests.csv'));
writeif(U,fullfile(c.paths.results,'premium_records.csv'));
writeif(M,fullfile(c.paths.results,'measurement_records.csv'));
writeif(G.Rows,fullfile(c.paths.results,'degradation_records.csv'));
writeif(S.Rows,fullfile(c.paths.results,'simulation_records.csv'));
writeif(S.RiskCoverage,fullfile(c.paths.results,'simulation_risk_coverage.csv'));
set(groot,'defaultAxesFontName',c.font,'defaultAxesFontSize',12,'defaultTextFontName',c.font,'defaultTextFontSize',12, ...
 'defaultLegendFontName',c.font,'defaultLegendFontSize',12,'defaultAxesTitleFontSizeMultiplier',1,'defaultAxesLabelFontSizeMultiplier',1);
% 1. Source coverage and attrition.
[f,t]=newfig(c,2,1);nexttile(t);bar(T{1}.Year,[T{1}.SourceTextFiles T{1}.CanonicalContractFiles]);xlabel('Year');ylabel('Files');legend('Source representations','Canonical contracts','Location','best');title('(a) File reconciliation');
nexttile(t);bar(T{2}.Year,[T{2}.ExpectedSessions T{2}.CompleteFiveMinuteRV]);xlabel('Year');ylabel('Sessions');legend('Expected','Complete RV','Location','best');title('(b) Realised-variance coverage');finish(f,1,c);
% 2. RV path and signature plot.
[f,t]=newfig(c,2,1);nexttile(t);plot(D.Dates,D.RV(:,D.primary));ylabel('Daily integrated variance');title('(a) Five-minute realised variance');xlabel('Date');
nexttile(t);plot(c.frequencies,mean(D.RV,1,'omitnan'),'-o');xlabel('Sampling interval (minutes)');ylabel('Mean daily variance');title('(b) Sampling-frequency diagnostic');finish(f,2,c);
% 3. Raw observed-strip and constrained/wing estimates.
[f,t]=newfig(c,2,1);nexttile(t);
if ~isempty(M),q=M(M.Status=="ok"&M.AgeLimit==c.primaryAge&M.ClockShift==c.optionLabelShift,:);plot(q.Origin,q.Observed,'.',q.Origin,q.Point,'.');legend('Observed strike range','Tail-dependent full proxy','Location','best');ylabel('Integrated variance');xlabel('Valuation date');else,emptyplot;end
title('(a) Effect of tail completion');nexttile(t);
if ~isempty(M),scatter(M.MaxGap,M.Repair,12,'filled');xlabel('Largest log-strike gap');ylabel('RMS price repair (index points)');else,emptyplot;end
title('(b) Cross-strike fit diagnostics');finish(f,3,c);
% 4. Exact-maturity forecast versus outcomes.
[f,t]=newfig(c,2,1);nexttile(t);
if ~isempty(F.Primary),q=F.Primary;plot(q.Origin,q.PhysicalMean,'-',q.Origin,q.Realised,'.');legend('HAR mean forecast','Subsequent RV','Location','best');xlabel('Valuation date');ylabel('Integrated variance');else,emptyplot;end
title('(a) Exact-maturity physical forecasts');nexttile(t);
if ~isempty(F.Primary),scatter(q.PhysicalMean,q.Realised,12,'filled');hold on;lim=max([q.PhysicalMean;q.Realised]);plot([0 lim],[0 lim],'k--');xlabel('Mean forecast');ylabel('Subsequent RV');else,emptyplot;end
title('(b) Outcome variation around mean forecasts');finish(f,4,c);
% 5. Fair forecast comparison.
[f,t]=newfig(c,2,1);nexttile(t);
if ~isempty(F.Metrics)
 q=F.Metrics(F.Metrics.Partition=="final"&F.Metrics.Horizon==20,:);bar(categorical(q.Model),q.QLIKE);ylabel('Mean QLIKE');xtickangle(25);
else,emptyplot;end
title('(a) Final 20-session forecasting loss');nexttile(t);
if ~isempty(F.Importance),barh(categorical(F.Importance.OmittedGroup),F.Importance.DeltaQLIKE);xlabel('Change in calibration QLIKE when omitted');else,emptyplot;end
title('(b) Grouped predictor ablation');finish(f,5,c);
% 6. Simulation coverage and interval width.
[f,t]=newfig(c,2,1);nexttile(t);
if ~isempty(S.Metrics)
 q=S.Metrics(S.Metrics.Method=="Combined",:);errorbar(q.Scenario,q.Coverage,1.96*q.CoverageMCSE,'o');hold on;yline(.95,'--');xlabel('Simulation scenario');ylabel('Proxy coverage');ylim([0 1]);
else,emptyplot;end
title('(a) Coverage with Monte Carlo uncertainty');nexttile(t);
if ~isempty(S.Metrics),plot(q.Scenario,q.MeanWidth,'-o');xlabel('Simulation scenario');ylabel('Mean integrated-variance width');else,emptyplot;end
title('(b) Width of combined intervals');finish(f,6,c);
% 7. Sign errors and willingness to declare.
[f,t]=newfig(c,1,1);nexttile(t);
if ~isempty(S.RiskCoverage)
 names=["FixedBootstrap","Combined"];hold on;
 for method=names,q=S.RiskCoverage(S.RiskCoverage.Method==method,:);u=unique(q.Threshold);x=zeros(size(u));y=x;for j=1:numel(u),ii=q.Threshold==u(j);x(j)=mean(q.ConclusiveFraction(ii));y(j)=mean(q.ConditionalSignError(ii));end;plot(x,y,'-o','DisplayName',method);end
 xlabel('Mean conclusive fraction');ylabel('Conditional sign error');legend('Location','best');
else,emptyplot;end
title('Sign-error and declaration trade-off');finish(f,7,c);
% 8. Held-out degradation.
[f,t]=newfig(c,2,1);nexttile(t);
if ~isempty(G.Summary),q=G.Summary(G.Summary.Final,:);bar(categorical(q.Condition),q.ReferenceInclusion);ylabel('Reference inclusion');xtickangle(30);else,emptyplot;end
title('(a) Later-period reference consistency');nexttile(t);
if ~isempty(G.Summary),bar(categorical(q.Condition),q.UsableFraction);ylabel('Finite/usable fraction');xtickangle(30);else,emptyplot;end
title('(b) Attrition under degradation');finish(f,8,c);
% 9. Market premium intervals.
[f,t]=newfig(c,2,1);nexttile(t);
if ~isempty(U),plot(U.Origin,U.Premium,'.');hold on;plot(U.Origin,U.CombinedLow,'-',U.Origin,U.CombinedHigh,'-');yline(0,'k--');xlabel('Valuation date');ylabel('Integrated premium proxy');legend('Point','Lower','Upper','Location','best');else,emptyplot;end
title('(a) Premium estimates and conditional intervals');nexttile(t);
if ~isempty(U),bar(categorical(["Positive","Negative","Inconclusive"]),[sum(U.Decision=="positive"),sum(U.Decision=="negative"),sum(U.Decision=="inconclusive")]);ylabel('Panels');else,emptyplot;end
title('(b) Decision counts');finish(f,9,c);
% 10. Sensitivity to observation assumptions.
[f,t]=newfig(c,2,1);nexttile(t);
if width(T{10})>1,q=T{10}(T{10}.Sample=="CommonAllConventions",:);bar(categorical("Age"+string(q.AgeLimit)+" Clock"+string(q.ClockShift)),q.MeanPremium);ylabel('Mean premium proxy');xtickangle(25);else,emptyplot;end
title('(a) Bar-age and clock assumptions');nexttile(t);
if width(T{10})>1,bar([mean(q.MeanRateWidth,'omitnan') mean(q.MeanTailWidth,'omitnan')]);xticks(1:2);xticklabels({'Rate scenarios','Tail scenarios'});ylabel('Mean integrated-variance range');else,emptyplot;end
title('(b) Rate and tail sensitivity');finish(f,10,c);
statusreport(R,c);
end
function [f,t]=newfig(c,r,k)
f=figure('Visible','off','Color','w','Units','inches','Position',[.5 .5 c.figureWidth c.figureHeight]);
t=tiledlayout(f,r,k,'TileSpacing','compact','Padding','compact');
end
function finish(f,n,c)
ax=findall(f,'Type','axes');for j=1:numel(ax),grid(ax(j),'on');ax(j).XMinorGrid='on';ax(j).YMinorGrid='on';ax(j).Box='on';end
set(findall(f,'-property','FontName'),'FontName',c.font);set(findall(f,'-property','FontSize'),'FontSize',12);
set(f,'PaperUnits','inches','PaperSize',[8.2677 11.6929],'PaperPosition',[.5 .5 c.figureWidth c.figureHeight]);drawnow;
base=fullfile(c.paths.figures,sprintf('Figure_%02d',n));savefig(f,[base '.fig']);print(f,[base '.pdf'],'-dpdf','-painters');exportgraphics(f,[base '.png'],'Resolution',300);
close(f);
end
function emptyplot
text(.5,.5,'No eligible observations; see study status','HorizontalAlignment','center','Units','normalized');
end
function writeif(T,p)
if ~isempty(T)&&width(T)>0,writetable(T,p);end
end
function statusreport(R,c)
fid=fopen(fullfile(c.paths.reports,'STUDY_STATUS.md'),'w');cl=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'# Study status\n\nRun %s. Profile: %s. Code hash: %s.\n\n',c.runID,c.profile,c.codeHash);
fprintf(fid,'This run uses trade candles, assumed rates and timing conventions, and tail scenarios. The structural market VRP is not directly observed.\n\n');
fprintf(fid,'- Resolved expiry folder records: %d of %d.\n',sum(R.expiry.Verified),height(R.expiry));
fprintf(fid,'- Exact-maturity forecasts: %d. Premium interval panels: %d.\n',height(R.forecasts.Primary),height(R.premium));
fprintf(fid,'- Simulations run independently with known proxy and structural targets; performance must be read from Table 06.\n');
fprintf(fid,'- Bootstrap bands are conditional on model, scenario and dependence assumptions. Calibration in simulation is not empirical proof of market coverage.\n');
fprintf(fid,'- Finite-option benchmark is a globally checked convex-payoff subhedge lower bound, not a complete implementation of all Davis-Obloj-Raval cases. Full untruncated upper bound is retained as infinite.\n');
fprintf(fid,'- No historical bid/ask validation or executable trading-cost backtest is possible with these candles. No journal acceptance or positive premium is promised.\n');
fprintf(fid,'- Deep learning, SVI and GARCH are optional extensions not required or invoked in this package.\n');
fprintf(fid,'- The nominal clock convention is an explicit assumption; alternate convention results are reported.\n');
fprintf(fid,'- Installed MATLAB runtime verification must be completed on the user machine. Read VALIDATION.md for checks performed before delivery.\n');
fprintf(fid,'\n## Reproducibility\n\nInput hashes, code identity, configuration, paired outputs and seeds are saved. All final claims require examining attrition, numerical failures, simulation coverage and common-sample sensitivity.\n');
end
