function U=premium(D,M,c)
% Exact-endpoint empirical bands: two explicitly conditional physical models.
U=table;if isempty(M),return;end
M=M(M.AgeLimit==c.primaryAge&M.ClockShift==c.optionLabelShift,:);
for j=1:height(M)
 m=M(j,:);d=m.DayIndex;e=find(D.Dates==dateshift(m.Expiry,'start','day'),1);if isempty(e),continue;end
 h=e-d;if h<1||h>size(D.Y,2)||~all(isfinite(D.X(d,:))),continue;end
 tr=all(isfinite(D.X),2)&isfinite(D.Y(:,h))&D.End(:,h)<=m.Origin;
 if sum(tr)<c.minimumTraining,continue;end
 ix=find(tr);point=fin.model('fit','HAR',D.X(tr,:),D.Y(tr,h),struct('Lambda',0));legacy=fin.model('predict',point,D.X(d,:));
 qq=[NaN NaN];
 if c.diagnosticLogBootstrap,boot=fin.model('bootstrap',D.X(tr,:),D.Y(tr,h),D.X(d,:),c.bootstrap,max(c.blockLength,h+1),c.seed+j);qq=quantile(boot,[.025 .975]);end
 diagnostic=fin.model('diagnose',point,D.X(d,:));
 q=rev.hac(D.X(tr,:),D.Y(tr,h),D.X(d,:),ix,max(c.blockLength,h-1),c.alpha);
 fullOK=m.Status=="ok"&&m.CompleteScenarios&&all(isfinite([m.Lower m.Upper m.Point]));
 lo=NaN;hi=NaN;pointPremium=NaN;if fullOK&&q.Status=="ok_model_conditional",lo=m.Lower-q.High;hi=m.Upper-q.Low;pointPremium=m.Point-q.Mean;end
 row=table(m.Origin,m.Expiry,d,h,days(dateshift(m.Expiry,'start','day')-D.Dates(d))<c.minDTE,sum(tr),max(D.End(tr,h)), ...
 m.Status,fullOK,m.Point,m.Observed,m.Lower,m.Upper,m.DualLower,Inf,legacy,qq(1),qq(2),q.Mean,q.RawMean,q.Low,q.High,q.SE,q.Status, ...
 pointPremium,lo,hi,fin.util('decision',lo,hi),m.Observed-q.Mean,D.Y(d,h), ...
 'VariableNames',{'Origin','Expiry','DayIndex','Horizon','IsStress','TrainingN','LastTrainingTargetEnd','MeasurementStatus','FullScenarioAvailable', ...
 'Implied','ObservedStrikeOnly','ImpliedLow','ImpliedHigh','FiniteOptionLower','NoTailUpper','LogHARMean','LogHARLow','LogHARHigh', ...
 'LevelHARMean','RawLevelMean','LevelLow','LevelHigh','LevelSE','HACStatus','ConditionalProxyGap','ConditionalLow','ConditionalHigh','ConditionalGapDecision', ...
 'ObservedRangeGap','Realised'});
 row.BoundaryApplied=q.BoundaryApplied;row.NonnegativeMean=q.NonnegativeMean;row.NonnegativeLow=q.NonnegativeLow;row.NonnegativeHigh=q.NonnegativeHigh;row.NonnegativeStatus=q.NonnegativeStatus;
 row.ProjectionLeverage=q.Leverage;row.ProjectionConditionNumber=q.ConditionNumber;row.LogPrediction=diagnostic.LogPrediction;row.LogSmear=diagnostic.Smear;
 row.PartialScenarioPointGap=m.Point-q.RawMean;row.PartialScenarioLow=m.Lower-q.RawHigh;row.PartialScenarioHigh=m.Upper-q.RawLow;
 row.LeftTail=m.LeftTail;row.RightTail=m.RightTail;row.TailShare=m.TailShare;row.AlphaTail=m.AlphaTail;
 U=[U;row]; %#ok<AGROW>
end
if ~isempty(U),assert(all(U.LastTrainingTargetEnd<=U.Origin),'Finance:Leakage','Future outcome in training.');end
end
