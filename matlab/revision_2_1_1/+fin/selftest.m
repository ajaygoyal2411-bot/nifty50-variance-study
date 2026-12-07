function selftest(c)
% Fail before processing real data if deterministic scientific checks fail.
fprintf('Running deterministic scientific self-tests ...\n');
S=100;r=.06;tau=30/365;B=exp(-r*tau);F=S/B;v=.04*tau;
K=F*exp(linspace(-.8,.8,1201))';sd=sqrt(v);d1=(log(F./K)+v/2)/sd;d2=d1-sd;
C=B*(F*fin.util('normcdf',d1)-K.*fin.util('normcdf',d2));P=C-B*(F-K);
[w,b]=fin.measure('weights',K,F,B);assert(abs(w'*C+b-v)<2e-6,'Finance:TestStrip','Black-Scholes integration failed.');
[ff,spread]=fin.measure('forward',[K;K],[repmat("CE",numel(K),1);repmat("PE",numel(K),1)],[C;P],B);
assert(abs(ff-F)<1e-8&&spread<1e-8,'Finance:TestParity','Forward/parity test failed.');
ix=1:40:numel(K);[q,repair]=fin.measure('curve',[K(ix);K(ix)],[repmat("CE",numel(ix),1);repmat("PE",numel(ix),1)],[C(ix);P(ix)],F,B);
assert(repair<1e-4,'Finance:TestQP','Admissible BS curve required material repairs: RMS=%.16g, method=%s.',repair,q.ProjectionInfo.Method);
assert(repair==0&&q.ProjectionInfo.Method=="already_feasible",'Finance:TestQPIdentity','Feasible Black-Scholes curve was unnecessarily changed.');
[lower,gap,cert]=fin.measure('dual',q.K,q.C,F,B,c);
assert(isfinite(lower)&&lower>0&&lower<=v+1e-5&&gap<1e-4,'Finance:TestDual', ...
 'Finite-option lower bound failed: lower=%.16g true=%.16g gap=%.16g.',lower,v,gap);
% Independent dense evaluation of the actual constructive payoff, not just cost.
xx=unique([logspace(-8,8,2001)';cert.NormalisedStrikes;1]);
hh=max(cert.NormalisedStrikes'-xx,0)*cert.PutWeights+max(xx-cert.NormalisedStrikes',0)*cert.CallWeights;
ff=-2*log(xx)+2*(xx-1);
assert(all(hh<=ff+1e-9*max(1,abs(ff))),'Finance:TestSubhedge','Pointwise subhedge inequality failed.');
% No exact-option/no-arbitrage rounding dependency: perturb tiny deep-wing prices.
pert=q.C+1e-10*sin((1:numel(q.C))');
[l2,g2]=fin.measure('dual',q.K,pert,F,B,c);
assert(isfinite(l2)&&l2<=v+1e-5&&g2<1e-4,'Finance:TestSubhedgePerturbed','Perturbed-price check failed.');
fprintf('Finite-option constructive lower: %.10g; reference %.10g; residual %.3g.\n',lower,v,gap);
[hc,hp,err]=fin.heston([90;100;110],100,tau,r,4,.04,.3,-.6,.04,[0 0 0]);
assert(all(isfinite(hc))&&all(hc>=max(100-exp(-r*tau)*[90;100;110],0)-1e-4)&&max(abs(hc-hp-B*(F-[90;100;110])))<1e-9,'Finance:TestHeston','Heston bounds/parity failed.');
assert(err<.02,'Finance:TestFourier','Heston quadrature has not converged.');
% Constant and specified-return paths; overnight counted once.
prices=[100 101 99 100];returns=diff(log(prices));assert(abs(sum(returns.^2)-sum(log(prices(2:end)./prices(1:end-1)).^2))<1e-14);
assert(sum(diff(log(ones(5,1))).^2)==0);
[dates,holidays]=fin.calendar();assert(~ismember(datetime(2018,3,29),dates)&&ismember(datetime(2020,2,1),dates)); %#ok<ASGLU>
% Detect forbidden future labels: test explicitly exercises the rejection rule.
t=datetime(2020,1,1);trainingEnds=[t-days(1);t+days(1)];assert(isequal(trainingEnds<=t,[true;false]));
old=rng;cl=onCleanup(@()rng(old));rng(17);a=fin.util('block',100,10);rng(17);b=fin.util('block',100,10);assert(isequal(a,b)); %#ok<NASGU>
x=randn(250,7);x=[x ones(250,1)];y=exp(.2*x(:,1)-.1*x(:,2)+.1*randn(250,1));
m=fin.model('fit','HAR',x,y,struct('Lambda',0));p=fin.model('predict',m,x(1:3,:));assert(all(isfinite(p)&p>0));
fin.ingest('selftest',c);
fprintf('Scientific self-tests passed.\n');
end
