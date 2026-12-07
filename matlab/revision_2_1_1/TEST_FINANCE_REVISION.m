function TEST_FINANCE_REVISION(c)
% Deterministic checks of the changed scientific operations, before real data.
if nargin==0,c=fin.config(tempdir);c=rev.config(c,struct('profile','pilot','workers',2));end
fprintf('Running revision-specific scientific checks ...\n');fin.selftest(c);
minutesGrid=(c.open+1:c.close)';time=datetime(2020,2,5)+minutes(minutesGrid);close=100*exp(.0001*(minutesGrid-c.open));open=[100;close(1:end-1)];
t=table(time,open,max(open,close),min(open,close),close,'VariableNames',{'Time','Open','High','Low','Close'});empty=c.events([],:);
z=rev.session(t,c,empty);v=sum(diff(log([100;close(5:5:end)])).^2);
assert(abs(z.Intraday(c.frequencies==5)-v)<1e-12,'Finance:Grid','Complete-grid payoff changed.');
assert(abs(z.Prefix(c.frequencies==5)+z.Remainder(c.frequencies==5)-v)<1e-12,'Finance:Ledger','Cutoff accounting mismatch.');
coarse=t(~ismember(minutesGrid,841:846),:);q=rev.session(coarse,c,empty);
assert(q.Status=="ok_observed_payoff"&&q.CoarseIntervals>0,'Finance:Coarsening','Declared short-gap coarsening failed.');
large=t(~ismember(minutesGrid,600:630),:);q=rev.session(large,c,empty);assert(q.Status=="ordinary_source_gap_too_large");
% A future missing close may invalidate a target, but never the known prefix.
futureMissing=t(minutesGrid<925,:);q=rev.session(futureMissing,c,empty);
assert(isfinite(q.Prefix(c.frequencies==5))&&isnan(q.Remainder(c.frequencies==5)), ...
 'Finance:PrefixCausality','Post-cutoff absence altered the observed prefix.');
% A gap that becomes apparent only after cutoff cannot censor the known prefix.
across=t(~ismember(minutesGrid,920:929),:);q=rev.session(across,c,empty);
assert(isfinite(q.Prefix(c.frequencies==5)), ...
 'Finance:PrefixCausality','A future source gap censored an available as-of cutoff price.');
% Indicative prices inside the event window must not become realised returns.
evt=c.events(1,:);t.Time=datetime(2020,3,13)+minutes(minutesGrid);a=rev.session(t,c,evt);bad=t;
ix=minutesGrid>evt.StartMinute&minutesGrid<evt.EndMinute;bad.Close(ix)=bad.Close(ix)*20;bad.High(ix)=max(bad.Open(ix),bad.Close(ix));bad.Low(ix)=min(bad.Open(ix),bad.Close(ix));b=rev.session(bad,c,evt);
assert(a.EventBridge&&max(abs(a.Intraday-b.Intraday))<1e-12,'Finance:Auction','Event-interior indicative prices entered payoff.');
% Exact linear mean has no model error; its known coefficient is recovered.
x=linspace(-1,1,200)';X=[x ones(200,1)];y=.002+.0005*x;
r=rev.hac(X,y,[.25 1],(1:200)',20,.05);truth=.002+.0005*.25;
assert(abs(r.Mean-truth)<1e-12&&r.Low<=truth+1e-12&&r.High>=truth-1e-12,'Finance:HAC','Known linear mean was not recovered.');
% Synthetic cross-strike inconsistency: repaired envelopes must admit the fit.
F=100;tau=20/252;rate=.06;B=exp(-rate*tau);k=F*exp(linspace(-.15,.15,61))';vv=.04*tau;
d1=(log(F./k)+vv/2)/sqrt(vv);d2=d1-sqrt(vv);call=B*(F*fin.util('normcdf',d1)-k.*fin.util('normcdf',d2));put=call-B*(F-k);call(31)=call(31)+.25;
cc=c;cc.rates=rate;cc.forwardRelative=0;cc.priceRelative=0;cc.repairEnvelope=true;
[q,audit]=fin.measure('snapshot',[k;k],[repmat("CE",61,1);repmat("PE",61,1)],[call;put],tau,cc);
assert(q.Status=="ok"&&q.CompleteScenarios&&q.MaxAddedRepairBudget>0,'Finance:RepairEnvelope','Synthetic repaired-price envelope failed: %s.',q.Status);
assert(height(audit)==q.RequestedScenarios&&all(audit.LowViolation<=cc.lpTolerance)&all(audit.HighViolation<=cc.lpTolerance),'Finance:ScenarioAudit','Scenario records or residuals are inconsistent.');
cc.tailFractions=[.25 0];[partial,pa]=fin.measure('snapshot',[k;k],[repmat("CE",61,1);repmat("PE",61,1)],[call;put],tau,cc);
assert(~partial.CompleteScenarios&&partial.Status=="partial_scenarios"&&any(pa.ScenarioStatus=="invalid_tail"),'Finance:PartialScenario','Invalid requested tail scenario was hidden.');
fprintf('Revision-specific scientific checks passed.\n');
end
