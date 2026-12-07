function varargout=measure(action,varargin)
switch action
 case 'market'
  P=varargin{1};c=varargin{2};M=table;if ~isempty(P),P=P(P.Lag==0,:);end
  if isempty(P),varargout={M};return;end
  keys=unique(P(:,{'Origin','Expiry','AgeLimit','ClockShift','DayIndex','DTE'}));
  for j=1:height(keys)
   mask=P.Origin==keys.Origin(j)&P.Expiry==keys.Expiry(j)&P.AgeLimit==keys.AgeLimit(j)&P.ClockShift==keys.ClockShift(j);
   t=P(mask,:);tau=seconds(keys.Expiry(j)-keys.Origin(j))/(365*86400);
   cc=c;if keys.AgeLimit(j)~=c.primaryAge||keys.ClockShift(j)~=c.optionLabelShift,cc.rates=c.referenceRate;cc.forwardRelative=0;cc.priceRelative=c.priceRelative(end);end
   r=fin.measure('snapshot',t.Strike,t.Kind,t.Price,tau,cc);
   row=[keys(j,:) struct2table(r)];M=[M;row]; %#ok<AGROW>
   if mod(j,250)==0,fprintf('Measured %d/%d panels\n',j,height(keys));end
  end
  varargout={M};
 case 'snapshot'
  K=varargin{1};kind=string(varargin{2});price=varargin{3};tau=varargin{4};c=varargin{5};
  r=emptyresult();r.Tau=tau;
  try
   [F,spread]=forward(K,kind,price,exp(-c.referenceRate*tau));r.Forward=F;r.ParityDispersion=spread;
   if ~isfinite(F)||F<=0,r.Status="forward_unavailable";varargout={r};return;end
   otm=(kind=="PE"&K<F)|(kind=="CE"&K>=F);r.PutCount=sum(kind(otm)=="PE");r.CallCount=sum(kind(otm)=="CE");
   if min(r.PutCount,r.CallCount)<c.minStrikes,r.Status="insufficient_strikes";varargout={r};return;end
   kk=sort(unique(K(otm)));r.MinKOverF=min(kk)/F;r.MaxKOverF=max(kk)/F;r.MaxGap=max(diff(log(kk/F)));
   if r.MaxGap>c.maxLogGap,r.Status="strike_gap";varargout={r};return;end
   B=exp(-c.referenceRate*tau);[curve,repair]=curvefit(K,kind,price,F,B);r.Repair=repair;
   [w,b0]=weights(curve.K,F,B);r.Observed=w'*curve.C+b0;
   r.RawStrip=rawstrip(K,kind,price,F,B);
   r.SmoothObserved=smoothobserved(curve,F,B);
   r.Lower=Inf;r.Upper=-Inf;r.Point=NaN;r.NoiseLow=NaN;r.NoiseHigh=NaN;
   finiteSets=0;totalSets=0;ratePoints=nan(numel(c.rates),1);tailPoints=nan(numel(c.tailFractions),1);
   for ri=1:numel(c.rates)
    bb=exp(-c.rates(ri)*tau);[ff,~]=forward(K,kind,price,bb);
    if ~isfinite(ff),continue;end
    for fs=c.forwardRelative
     f=ff*(1+fs);[q,~]=curvefit(K,kind,price,f,bb);
     for ti=1:numel(c.tailFractions)
      tail=tailparameters(q,f,bb,c.tailFractions(ti));
      if ~tail.valid,continue;end
      [ww,cc,A,b]=fullobjective(q,f,bb,tail);point=ww'*q.C+cc;
      if fs==0 && c.rates(ri)==c.referenceRate
       tailPoints(ti)=point;if ti==1,r.Point=point;r.AlphaTail=tail.a;r.BetaTail=tail.b;end
      end
      if fs==0&&ti==1,ratePoints(ri)=point;end
      for noise=c.priceRelative
       delta=max(c.priceAbsolute,noise*abs(q.Raw-q.Intrinsic));lo=max(q.Intrinsic,q.Raw-delta);hi=min(bb*f,q.Raw+delta);
       totalSets=totalSets+1;[low,high,ok]=linearbound(ww,cc,A,b,lo,hi,c);
       if ok
        finiteSets=finiteSets+1;r.Lower=min(r.Lower,low);r.Upper=max(r.Upper,high);
        if fs==0&&c.rates(ri)==c.referenceRate&&ti==1&&noise==c.priceRelative(end),r.NoiseLow=low;r.NoiseHigh=high;end
       end
      end
     end
    end
   end
   r.FeasibleFraction=finiteSets/max(totalSets,1);r.RateRange=max(ratePoints)-min(ratePoints);r.TailRange=max(tailPoints)-min(tailPoints);
   r.RateLow=min(ratePoints);r.RateHigh=max(ratePoints);r.TailLow=min(tailPoints);r.TailHigh=max(tailPoints);
   [r.DualLower,r.DualGap]=dualbound(curve.K,curve.C,F,B,c);r.NoTailUpper=Inf;
   if isfinite(r.Point)&&isfinite(r.Lower)&&isfinite(r.Upper),r.Status="ok";else,r.Status="tail_or_bound_unavailable";end
  catch ME
   r.Status="failed_"+string(ME.identifier);
  end
  varargout={r};
 case 'forward', [varargout{1:nargout}]=forward(varargin{:});
 case 'curve', [varargout{1:nargout}]=curvefit(varargin{:});
 case 'weights', [varargout{1:nargout}]=weights(varargin{:});
 case 'dual', [varargout{1:nargout}]=dualbound(varargin{:});
 otherwise,error('Unknown measurement action.');
end
end
function r=emptyresult()
r=struct('Tau',NaN,'Forward',NaN,'ParityDispersion',NaN,'PutCount',0,'CallCount',0,'MinKOverF',NaN,'MaxKOverF',NaN,'MaxGap',NaN, ...
 'Repair',NaN,'Observed',NaN,'RawStrip',NaN,'SmoothObserved',NaN,'Point',NaN,'Lower',NaN,'Upper',NaN,'NoiseLow',NaN,'NoiseHigh',NaN, ...
 'RateRange',NaN,'TailRange',NaN,'RateLow',NaN,'RateHigh',NaN,'TailLow',NaN,'TailHigh',NaN,'AlphaTail',NaN,'BetaTail',NaN, ...
 'DualLower',NaN,'DualGap',NaN,'NoTailUpper',Inf,'FeasibleFraction',0,'Status',"unprocessed");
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
opt=optimoptions('quadprog','Display','off');[v,~,ef]=quadprog(2*eye(numel(ks)),-2*raw,A,b,[],[],lb,ub,[],opt);
assert(ef>0,'Finance:QP','Curve fit failed.');repair=sqrt(mean((v-raw).^2));
q=struct('K',ks(:),'C',v(:),'Raw',raw(:),'Intrinsic',lb(:),'A',A,'b',b);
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
tail=struct('a',1+min(left-1,50)*fraction,'b',min(right,50)*fraction,'valid',left>1+1e-6&&right>1e-6);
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
function [lo,hi,ok]=linearbound(w,b0,A,b,lb,ub,c)
lo=NaN;hi=NaN;ok=false;if any(lb>ub),return;end
op=optimoptions('linprog','Display','none');[~,f,e]=linprog(w,A,b,[],[],lb,ub,op);[~,g,z]=linprog(-w,A,b,[],[],lb,ub,op);
if e>0&&z>0,lo=f+b0;hi=-g+b0;ok=lo<=hi+10*c.solverTolerance;end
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
