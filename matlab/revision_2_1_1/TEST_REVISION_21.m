function TEST_REVISION_21(c)
% Regression tests for 2.1 timing, provenance, failure counts and boundaries.
fprintf('Running revision 2.1 regression checks ...\n');
% An exact constant feasible call curve must remain unchanged at every scale.
for F=[1 100 10000]
 K=F*[.8;.9;1;1.1;1.2];raw=.4*F*ones(5,1);[price,repair,diagnostic]=rev.project_curve(raw,K,F,1);
 assert(isequal(price,raw)&&repair==0&&diagnostic.Method=="already_feasible",'Finance:ProjectionIdentity','Feasible-curve identity failed.');
 bad=raw;bad(3)=bad(3)+.1*F;[price,repair,diagnostic]=rev.project_curve(bad,K,F,1);
 assert(repair>0&&diagnostic.Method=="active_set_correction"&&diagnostic.Violation<=1e-8,'Finance:ProjectionRepair','Inconsistent curve was not projected.');
 [again,secondRepair]=rev.project_curve(price,K,F,1);
 assert(secondRepair<=1e-7*F&&max(abs(again-price))<=1e-7*F,'Finance:ProjectionIdempotence','Projection was not idempotent.');
end
r=rev.coverage([true;false],[0;NaN],[2;NaN],[1;1]);
assert(r.ConditionalCoverage==1&&r.UnconditionalCoverage==.5&&r.FailureFraction==.5,'Finance:CoverageDenominator','Failed replication disappeared.');
x=linspace(0,1,250)';X=[x ones(size(x))];y=.001+.001*x;
q=rev.hac(X,y,[-2 1],(1:250)',20,.05);
assert(q.RawMean<0&&q.Mean==q.RawMean&&q.Low<0&&q.NonnegativeMean>0&&q.NonnegativeStatus=="empty_intersection",'Finance:RawProjection','Raw projection was silently floored.');
% A stable minimum-norm solve recovers a rank-deficient identified prediction.
X=[x x ones(size(x))];y=exp(.1*x);m=fin.model('fit','HAR',X,y,struct('Lambda',0));a=fin.model('diagnose',m,[.5 .5 1]);
assert(abs(a.Forecast-exp(.05))<1e-10&&a.Rank==2,'Finance:RankSolve','Rank-aware least squares failed.');
m=fin.model('fit','GammaLog',[x ones(size(x))],.001*exp(.2*x),struct('Lambda',0));v=fin.model('predict',m,[.5 1]);
assert(isfinite(v)&&v>0,'Finance:Gamma','Gamma log-link did not produce a positive forecast.');
% Actual forecast function: one future missing target cannot change prior fits.
cc=c;cc.models={'Mean22','HAR'};cc.minimumTraining=50;cc.refitEvery=5;
cc.calibrationStart=datetime(2019,1,1);cc.testStart=datetime(2019,2,1);cc.tuningFreeze=cc.calibrationStart;
n=850;D.Dates=datetime(2017,1,1)+days((0:n-1)');d=(1:n)';D.X=[sin(d/20) cos(d/11) ones(n,1)];D.Y=nan(n,20);D.End=NaT(n,20);
for h=[5 10 20]
 for j=1:n-h,D.End(j,h)=D.Dates(j+h)+minutes(cc.close);D.Y(j,h)=h*.001*exp(.03*D.X(j,1));end
end
F=fin.forecast(D,table,cc);E=D;E.Y(800,5)=NaN;G=fin.forecast(E,table,cc);
a=F.AllRows(F.AllRows.OriginDate+minutes(cc.cutoff)<D.End(800,5),:);
b=G.AllRows(G.AllRows.OriginDate+minutes(cc.cutoff)<D.End(800,5),:);
assert(isequal(a.ModelID,b.ModelID)&&max(abs(a.Forecast-b.Forecast))<1e-12,'Finance:ScheduleCausality','Future outcome absence changed a prior prediction or refit.');
assert(any(G.AllRows.DayIndex==800&G.AllRows.Horizon==5&~G.AllRows.ScoreEligible),'Finance:UnscoredForecast','Missing-outcome prediction was discarded.');
ids=unique(F.AllRows.ModelID);
for j=1:numel(ids)
 t=F.AllRows(F.AllRows.ModelID==ids(j),:);assert(numel(unique(t.FitOrigin))==1&&numel(unique(t.LastTrainingTargetEnd))==1&&numel(unique(t.TrainingN))==1,'Finance:FitProvenance','Metadata changed without refitting.');
end
assert(all(F.TuningFolds.OutcomeEnd<cc.tuningFreeze),'Finance:TuningFreeze','Tuning used an unmatured validation outcome.');
fprintf('Revision 2.1 regression checks passed.\n');
end
