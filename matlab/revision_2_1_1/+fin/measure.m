function varargout=measure(action,varargin)
switch action
 case 'market'
  P=varargin{1};c=varargin{2};M=table;audit=table;if ~isempty(P),P=P(P.Lag==0,:);end
  if isempty(P),varargout={M,audit};return;end
  keys=unique(P(:,{'Origin','Expiry','AgeLimit','ClockShift','DayIndex','DTE'}));
  for j=1:height(keys)
   mask=P.Origin==keys.Origin(j)&P.Expiry==keys.Expiry(j)&P.AgeLimit==keys.AgeLimit(j)&P.ClockShift==keys.ClockShift(j);
   t=P(mask,:);tau=seconds(keys.Expiry(j)-keys.Origin(j))/(365*86400);
   cc=c;if keys.AgeLimit(j)~=c.primaryAge||keys.ClockShift(j)~=c.optionLabelShift,cc.rates=c.referenceRate;cc.forwardRelative=0;cc.priceRelative=c.priceRelative(end);end
   [r,a]=fin.measure('snapshot',t.Strike,t.Kind,t.Price,tau,cc);
   if ~isempty(a),audit=[audit;keys(repmat(j,height(a),1),:) a];end %#ok<AGROW>
   row=[keys(j,:) struct2table(r)];M=[M;row]; %#ok<AGROW>
   if mod(j,250)==0,fprintf('Measured %d/%d panels\n',j,height(keys));end
  end
  varargout={M,audit};
 case 'snapshot'
  [r,audit]=snapshot(varargin{:});varargout={r,audit};
 case 'forward', [varargout{1:nargout}]=forward(varargin{:});
 case 'curve', [varargout{1:nargout}]=curvefit(varargin{:});
 case 'weights', [varargout{1:nargout}]=weights(varargin{:});
 case 'dual', [varargout{1:nargout}]=dualbound(varargin{:});
 otherwise,error('Unknown measurement action.');
end
end
function r=emptyresult()
r=struct('Tau',NaN,'Forward',NaN,'ParityDispersion',NaN,'PutCount',0,'CallCount',0,'MinKOverF',NaN,'MaxKOverF',NaN,'MaxGap',NaN, ...
 'Repair',NaN,'MaxAddedRepairBudget',0,'MeanAddedRepairBudget',0,'Observed',NaN,'RawStrip',NaN,'SmoothObserved',NaN,'Point',NaN,'Lower',NaN,'Upper',NaN,'NoiseLow',NaN,'NoiseHigh',NaN, ...
 'RateRange',NaN,'TailRange',NaN,'RateLow',NaN,'RateHigh',NaN,'TailLow',NaN,'TailHigh',NaN,'AlphaTail',NaN,'BetaTail',NaN, ...
 'LeftTail',NaN,'RightTail',NaN,'TailShare',NaN,'DualLower',NaN,'DualGap',NaN,'NoTailUpper',Inf, ...
 'RequestedScenarios',0,'AdmissibleScenarios',0,'SolvedScenarios',0,'CompleteScenarios',false,'FeasibleFraction',0, ...
 'ErrorIdentifier',"",'ErrorMessage',"",'Status',"unprocessed");
end
function [r,audit]=snapshot(K,kind,price,tau,c)
r=emptyresult();r.Tau=tau;audit=table;
try
 [F,spread]=forward(K,kind,price,exp(-c.referenceRate*tau));r.Forward=F;r.ParityDispersion=spread;
 if ~isfinite(F)||F<=0,r.Status="forward_unavailable";return;end
 otm=(kind=="PE"&K<F)|(kind=="CE"&K>=F);r.PutCount=numel(unique(K(otm&kind=="PE")));r.CallCount=numel(unique(K(otm&kind=="CE")));
 if min(r.PutCount,r.CallCount)<c.minStrikes,r.Status="insufficient_strikes";return;end
 kk=sort(unique(K(otm)));r.MinKOverF=min(kk)/F;r.MaxKOverF=max(kk)/F;r.MaxGap=max(diff(log(kk/F)));
 if r.MaxGap>c.maxLogGap,r.Status="strike_gap";return;end
 B=exp(-c.referenceRate*tau);[curve,repair]=curvefit(K,kind,price,F,B);r.Repair=repair;
 [w,b0]=weights(curve.K,F,B);r.Observed=w'*curve.C+b0;r.RawStrip=rawstrip(K,kind,price,F,B);r.SmoothObserved=smoothobserved(curve,F,B);
 r.Lower=Inf;r.Upper=-Inf;ratePoints=nan(numel(c.rates),1);tailPoints=nan(numel(c.tailFractions),1);
 for ri=1:numel(c.rates)
  bb=exp(-c.rates(ri)*tau);[ff,~]=forward(K,kind,price,bb);
  for fs=c.forwardRelative
   f=ff*(1+fs);q=[];curveError="";
   try
    assert(isfinite(f)&&f>0,'Finance:Forward','Invalid scenario forward.');[q,~]=curvefit(K,kind,price,f,bb);
   catch ME,curveError=string(ME.identifier)+": "+string(ME.message);end
   for ti=1:numel(c.tailFractions)
    tail=struct('valid',false,'a',NaN,'b',NaN);point=NaN;lt=NaN;rt=NaN;obs=NaN;
    if ~isempty(q),tail=tailparameters(q,f,bb,c.tailFractions(ti));end
    if tail.valid
     [ww,cc,A,b]=fullobjective(q,f,bb,tail);[ow,oc]=weights(q.K,f,bb);obs=ow'*q.C+oc;
     lt=2*max(q.C(1)-bb*(f-q.K(1)),0)/(bb*q.K(1)*(tail.a-1));rt=2*q.C(end)/(bb*q.K(end)*(tail.b+1));point=obs+lt+rt;
     if fs==0&&c.rates(ri)==c.referenceRate
      tailPoints(ti)=point;
      if ti==1,r.Point=point;r.AlphaTail=tail.a;r.BetaTail=tail.b;r.LeftTail=lt;r.RightTail=rt;r.TailShare=(lt+rt)/max(point,eps);end
     end
     if fs==0&&ti==1,ratePoints(ri)=point;end
    end
    for noise=c.priceRelative
     r.RequestedScenarios=r.RequestedScenarios+1;
     z=lpdiagnostic();low=NaN;high=NaN;ok=false;added=NaN;projectedViolation=NaN;status="invalid_tail";
     if isempty(q),status="curve_failure";z.Message=curveError;
     elseif tail.valid
      r.AdmissibleScenarios=r.AdmissibleScenarios+1;delta=max(c.priceAbsolute,noise*abs(q.Raw-q.Intrinsic));extra=zeros(size(delta));
      if isfield(c,'repairEnvelope')&&c.repairEnvelope,extra=max(0,abs(q.C-q.Raw)+c.priceRepairGuard-delta);delta=delta+extra;end
      added=max(extra);r.MaxAddedRepairBudget=max(r.MaxAddedRepairBudget,added);r.MeanAddedRepairBudget=max(r.MeanAddedRepairBudget,mean(extra));
      lo=max(q.Intrinsic,q.Raw-delta);hi=min(bb*f,q.Raw+delta);
      scale=bb*f;rowscale=max([max(abs(A*scale),[],2),abs(b),ones(size(b))*1e-12],[],2);
      projectedViolation=max([0;(A*q.C-b)./rowscale;(lo-q.C)/scale;(q.C-hi)/scale]);
      [low,high,ok,z]=linearbound(ww,cc,A,b,lo,hi,c,scale);status="lp_failure";
      if ok
       status="solved";r.SolvedScenarios=r.SolvedScenarios+1;r.Lower=min(r.Lower,low);r.Upper=max(r.Upper,high);
       if fs==0&&c.rates(ri)==c.referenceRate&&ti==1&&noise==c.priceRelative(end),r.NoiseLow=low;r.NoiseHigh=high;end
      end
     end
     ar=table(c.rates(ri),fs,c.tailFractions(ti),noise,tail.a,tail.b,point,obs,lt,rt,low,high,added,projectedViolation,status, ...
      'VariableNames',{'Rate','ForwardRelative','TailFraction','PriceRelative','Alpha','Beta','Point','Observed','LeftTail','RightTail','Low','High','AddedBudget','ProjectedViolation','ScenarioStatus'});
     audit=[audit;ar struct2table(z)]; %#ok<AGROW>
    end
   end
  end
 end
 r.FeasibleFraction=r.SolvedScenarios/max(r.RequestedScenarios,1);r.CompleteScenarios=r.SolvedScenarios==r.RequestedScenarios&&r.RequestedScenarios>0;
 r.RateRange=max(ratePoints)-min(ratePoints);r.TailRange=max(tailPoints)-min(tailPoints);r.RateLow=min(ratePoints);r.RateHigh=max(ratePoints);r.TailLow=min(tailPoints);r.TailHigh=max(tailPoints);
 [r.DualLower,r.DualGap]=dualbound(curve.K,curve.C,F,B,c);
 if ~isfinite(r.Lower)||~isfinite(r.Upper),r.Lower=NaN;r.Upper=NaN;end
 if r.CompleteScenarios&&all(isfinite([r.Point r.Lower r.Upper]))&&r.Point>=r.Lower-1e-8&&r.Point<=r.Upper+1e-8,r.Status="ok";
 elseif r.SolvedScenarios>0,r.Status="partial_scenarios";
 else,r.Status="tail_or_bound_unavailable";end
catch ME
 r.Status="failed_"+string(ME.identifier);r.ErrorIdentifier=string(ME.identifier);r.ErrorMessage=string(ME.message);
end
end
function z=lpdiagnostic()
z=struct('LowExit',NaN,'HighExit',NaN,'LowViolation',NaN,'HighViolation',NaN,'LowObjectiveError',NaN,'HighObjectiveError',NaN,'Message',"");
end
function [F,spread]=forward(K,kind,p,B)
ks=intersect(K(kind=="CE"),K(kind=="PE"));v=nan(size(ks));dif=v;
for i=1:numel(ks),ca=median(p(K==ks(i)&kind=="CE"));pu=median(p(K==ks(i)&kind=="PE"));v(i)=ks(i)+(ca-pu)/B;dif(i)=abs(ca-pu);end
if numel(v)<2,F=NaN;spread=NaN;return;end
[~,ix]=sort(dif);ix=ix(1:min(7,numel(ix)));F=median(v(ix));spread=median(abs(v(ix)-F))/F;
end
function [q,repair]=curvefit(K,kind,p,F,B)
use=(kind=="PE"&K<F)|(kind=="CE"&K>=F);ks=unique(K(use));raw=nan(size(ks));
for i=1:numel(ks)
 z=p(K==ks(i)&use);raw(i)=median(z);if ks(i)<F,raw(i)=raw(i)+B*(F-ks(i));end
end
assert(numel(ks)>=3,'Finance:Curve','Too few price nodes.');
[A,b]=constraints(ks,B);lb=B*max(F-ks,0);ub=B*F*ones(size(ks));
[v,repair,projectionInfo]=rev.project_curve(raw,ks,F,B);
q=struct('K',ks(:),'C',v(:),'Raw',raw(:),'Intrinsic',lb(:),'A',A,'b',b,'ProjectionInfo',projectionInfo);
end
function [A,b]=constraints(K,B)
n=numel(K);dk=diff(K);D=sparse((1:n-1)',(1:n-1)',-1./dk,n-1,n)+sparse((1:n-1)',(2:n)',1./dk,n-1,n);
A=[D;-D;D(1:end-1,:)-D(2:end,:)];b=[zeros(n-1,1);B*ones(n-1,1);zeros(n-2,1)];
end
function [w,b0]=weights(K,F,B)
% Gaussian quadrature of the piecewise-linear CALL curve; parity below F.
n=numel(K);w=zeros(n,1);b0=0;
[x,g]=gauss16();
for j=1:n-1
 edges=unique([K(j) min(max(F,K(j)),K(j+1)) K(j+1)]);
 for e=1:numel(edges)-1
  a=edges(e);b=edges(e+1);z=(a+b)/2+(b-a)*x/2;gg=g*(b-a)/2;
  t=(z-K(j))/(K(j+1)-K(j));w(j)=w(j)+sum(gg.*(1-t)./z.^2)*2/B;w(j+1)=w(j+1)+sum(gg.*t./z.^2)*2/B;
  if b<=F,b0=b0-2*sum(gg.*(F-z)./z.^2);end
 end
end
end
function [x,w]=gauss16()
i=(1:15)';a=i./sqrt(4*i.^2-1);[V,D]=eig(diag(a,1)+diag(a,-1));[x,k]=sort(diag(D));w=2*V(1,k)'.^2;
end
function tail=tailparameters(q,F,B,fraction)
K=q.K;C=q.C;P=C-B*(F-K);s=diff(C)./diff(K);
p=max(P(1),0);v=max(C(end),0);left=(s(1)+B)*K(1)/max(p,1e-12);right=-s(end)*K(end)/max(v,1e-12);
tail=struct('a',1+min(left-1,50)*fraction,'b',min(right,50)*fraction,'valid',left>1+1e-6&&right>1e-6&&fraction>0&&fraction<=1);
end
function [w,b0,A,b]=fullobjective(q,F,B,t)
[w,b0]=weights(q.K,F,B);K=q.K;n=numel(K);
w(1)=w(1)+2/(B*K(1)*(t.a-1));b0=b0-2*(F-K(1))/(K(1)*(t.a-1));w(end)=w(end)+2/(B*K(end)*(t.b+1));
% Global convexity at wing joins, for these fixed power exponents.
d=K(2)-K(1);left=zeros(1,n);left(1)=t.a/K(1)+1/d;left(2)=-1/d;
br=B+t.a*B*(F-K(1))/K(1);
d=K(end)-K(end-1);right=zeros(1,n);right(end)=1/d+t.b/K(end);right(end-1)=-1/d;
A=[q.A;left;right];b=[q.b;br;0];
end
function [lo,hi,ok,z]=linearbound(w,b0,A,b,lb,ub,c,scale)
lo=NaN;hi=NaN;ok=false;z=lpdiagnostic();tol=1e-8;if isfield(c,'lpTolerance'),tol=c.lpTolerance;end
if any(lb>ub),z.Message="inconsistent_price_bounds";return;end
An=A*scale;row=max([max(abs(An),[],2),abs(b),ones(size(b))*1e-12],[],2);An=An./row;bn=b./row;
lb=lb/scale;ub=ub/scale;objective=w*scale;objscale=max(norm(objective,Inf),1e-12);objective=objective/objscale;
op=optimoptions('linprog','Display','none','ConstraintTolerance',1e-9,'OptimalityTolerance',1e-9);
try
 [x,fx,e,o]=linprog(objective,An,bn,[],[],lb,ub,op);[y,fy,g,p]=linprog(-objective,An,bn,[],[],lb,ub,op);
 z.LowExit=e;z.HighExit=g;z.Message=string(o.message)+" | "+string(p.message);
 if e>0&&~isempty(x)
  z.LowViolation=max([0;An*x-bn;lb-x;x-ub]);z.LowObjectiveError=abs(fx-objective'*x);lo=w'*(x*scale)+b0;
 end
 if g>0&&~isempty(y)
  z.HighViolation=max([0;An*y-bn;lb-y;y-ub]);z.HighObjectiveError=abs(fy+objective'*y);hi=w'*(y*scale)+b0;
 end
 ok=e>0&&g>0&&all(isfinite([lo hi z.LowViolation z.HighViolation]))&&max([z.LowViolation z.HighViolation])<=tol ...
  &&max([z.LowObjectiveError z.HighObjectiveError])<=tol*(1+max(abs([fx fy])))&&lo<=hi+tol;
catch ME,z.Message=string(ME.identifier)+": "+string(ME.message);
end
end
function v=rawstrip(allK,kind,allP,F,B)
use=(kind=="PE"&allK<F)|(kind=="CE"&allK>=F);K=allK(use);p=allP(use);
[K,ix]=sort(K);p=p(ix);[K,u]=unique(K);p=p(u);if numel(K)<3,v=NaN;return;end
spacing=[K(2)-K(1);(K(3:end)-K(1:end-2))/2;K(end)-K(end-1)];k0=max(K(K<=F));at=find(K==k0,1);ca=allP(allK==k0&kind=="CE");pu=allP(allK==k0&kind=="PE");
if ~isempty(ca)&&~isempty(pu),p(at)=(median(ca)+median(pu))/2;end
v=2/B*sum(spacing.*p./K.^2)-(F/k0-1)^2;
end
function v=smoothobserved(q,F,B)
z=unique([linspace(q.K(1),q.K(end),400) F])';z=z(z>=q.K(1)&z<=q.K(end));C=interp1(q.K,q.C,z,'pchip');P=C-B*(F-z);Q=C;Q(z<F)=P(z<F);v=2/B*trapz(z,Q./z.^2);
end
function [lower,gap,certificate]=dualbound(K,C,F,B,c) %#ok<INUSD>
% Legacy action name retained; implementation is a constructive finite subhedge.
[lower,gap,certificate]=fin.finite_lower(K,C,F,B);
end
