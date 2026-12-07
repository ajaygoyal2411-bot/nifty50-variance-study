function S=simulate(c)
% Independent full-history replications; deterministic seeds across workers.
S=struct('Rows',table,'Metrics',table,'Calibration',table,'RiskCoverage',table);
scenarios=table;
for h=c.simMaturities
 for signCode=[-1 0 1]
  for obs=1:4
   scenarios=[scenarios;table(h,signCode,obs,false,'VariableNames',{'Horizon','SignCode','Observation','Jump'})]; %#ok<AGROW>
  end
 end
end
% A separate jump stress with both structural and log-contract targets.
scenarios=[scenarios;table(20,0,5,true,'VariableNames',scenarios.Properties.VariableNames);table(20,0,6,false,'VariableNames',scenarios.Properties.VariableNames)];
for s=1:height(scenarios)
 sc=scenarios(s,:);fprintf('Simulation scenario %d/%d: h=%d sign=%d observation=%d\n',s,height(scenarios),sc.Horizon,sc.SignCode,sc.Observation);
 for phase=1:2
  if phase==1,R=c.simCalibration;label="calibration";else,R=c.simReplications;label="final";end
  cache=fullfile(c.paths.cache,sprintf('sim_%s_s%02d_p%d.mat',c.signature,s,phase));
  if c.resume&&isfile(cache),L=load(cache);rows=L.rows;
  else
   results=cell(R,1);
   if c.poolWorkers>0
    parfor j=1:R,results{j}=fin.simone(sc,c,c.seed+phase*10000000+s*100000+j);end
   else
    for j=1:R,results{j}=fin.simone(sc,c,c.seed+phase*10000000+s*100000+j);if mod(j,100)==0,fprintf('  %d/%d replications\n',j,R);end,end
   end
   rows=struct2table(vertcat(results{:}));rows.Scenario=repmat(s,R,1);rows.Partition=repmat(label,R,1);
   rows.Horizon=repmat(sc.Horizon,R,1);rows.SignCode=repmat(sc.SignCode,R,1);rows.Observation=repmat(sc.Observation,R,1);rows.Jump=repmat(sc.Jump,R,1);
   save(cache,'rows','-v7.3');
  end
  S.Rows=[S.Rows;rows]; %#ok<AGROW>
 end
 cal=S.Rows(S.Rows.Scenario==s&S.Rows.Partition=="calibration",:);
 factors=[1 1.25 1.5 2];factor=2;targetFraction=NaN;baseThreshold=1;
 for f=factors
  mid=(cal.CombinedLow+cal.CombinedHigh)/2;half=(cal.CombinedHigh-cal.CombinedLow)/2;ok=cal.Status=="ok";
  cov=mean(cal.TrueProxy(ok)>=mid(ok)-f*half(ok)&cal.TrueProxy(ok)<=mid(ok)+f*half(ok));
  if cov>=.95,factor=f;break;end
 end
 ok=cal.Status=="ok";cmid=(cal.CombinedLow+cal.CombinedHigh)/2;chalf=(cal.CombinedHigh-cal.CombinedLow)/2;
 targetFraction=mean(abs(cmid(ok))>factor*chalf(ok));bmid=(cal.BaselineLow+cal.BaselineHigh)/2;bhalf=(cal.BaselineHigh-cal.BaselineLow)/2;
 if any(ok),baseThreshold=quantile(abs(bmid(ok))./max(bhalf(ok),1e-12),max(0,min(1,1-targetFraction)));end
 S.Calibration=[S.Calibration;table(s,factor,targetFraction,baseThreshold,NaN,NaN,'VariableNames',{'Scenario','CombinedFactor','CalibrationConclusiveFraction','BaselineMatchedThreshold','FinalMatchedConclusive','FinalMatchedSignError'})]; %#ok<AGROW>
 final=S.Rows(S.Rows.Scenario==s&S.Rows.Partition=="final",:);
 methods=["FixedBootstrap","ScenarioOnly","Combined","FiniteOptionUnbounded"];
 for method=methods
  [lo,hi]=intervals(final,method,factor);ok=final.Status=="ok" & isfinite(lo)&~isnan(hi)&hi>=lo;finiteInterval=ok&isfinite(hi);
  cover=lo<=final.TrueProxy & hi>=final.TrueProxy;dec=fin.util('decision',lo,hi);con=dec=="positive"|dec=="negative";
  wrong=(dec=="positive"&final.TrueProxy<=0)|(dec=="negative"&final.TrueProxy>=0);
  n=sum(ok);p=mean(cover(ok));se=sqrt(p*(1-p)/max(n,1));
  structural=mean(lo(ok)<=final.TrueStructural(ok)&hi(ok)>=final.TrueStructural(ok));
  S.Metrics=[S.Metrics;table(s,sc.Horizon,sc.SignCode,sc.Observation,method,n,sum(finiteInterval),height(final),p,se, ...
   mean(hi(ok)-lo(ok),'omitnan'),mean(con(ok)),sum(wrong&ok)/max(n,1),sum(wrong&ok)/max(sum(con&ok),1),structural,mean(~finiteInterval), ...
   'VariableNames',{'Scenario','Horizon','SignCode','Observation','Method','ValidReplications','FiniteReplications','AllReplications','Coverage','CoverageMCSE','MeanWidth','ConclusiveFraction','WrongSignAll','WrongSignGivenDeclaration','StructuralCoverage','NonfiniteFraction'})]; %#ok<AGROW>
  if ismember(method,["FixedBootstrap","Combined"])
   mid=(lo+hi)/2;half=(hi-lo)/2;
   for threshold=0:.25:4
    dd=abs(mid)>threshold*half&ok;wr=(mid>0&final.TrueProxy<=0)|(mid<0&final.TrueProxy>=0);
    S.RiskCoverage=[S.RiskCoverage;table(s,method,threshold,sum(dd)/max(sum(ok),1),sum(wr&dd)/max(sum(dd),1),'VariableNames',{'Scenario','Method','Threshold','ConclusiveFraction','ConditionalSignError'})]; %#ok<AGROW>
   end
  end
 end
 % Matched declaration threshold is chosen on calibration, never final signs.
 [blo,bhi]=intervals(final,"FixedBootstrap",1);mid=(blo+bhi)/2;half=(bhi-blo)/2;dd=abs(mid)>baseThreshold*half&final.Status=="ok";
 S.Calibration.FinalMatchedConclusive(end)=mean(dd);
 S.Calibration.FinalMatchedSignError(end)=sum(dd&((mid>0&final.TrueProxy<=0)|(mid<0&final.TrueProxy>=0)))/max(sum(dd),1);
end
end
function [lo,hi]=intervals(t,method,factor)
switch method
 case 'FixedBootstrap',lo=t.BaselineLow;hi=t.BaselineHigh;
 case 'ScenarioOnly',lo=t.MeasureLow-t.PhysicalEstimate;hi=t.MeasureHigh-t.PhysicalEstimate;
 case 'FiniteOptionUnbounded',lo=t.DualLower-t.PhysicalEstimate;hi=inf(height(t),1);
 otherwise,mid=(t.CombinedLow+t.CombinedHigh)/2;half=(t.CombinedHigh-t.CombinedLow)/2;lo=mid-factor*half;hi=mid+factor*half;
end
end
