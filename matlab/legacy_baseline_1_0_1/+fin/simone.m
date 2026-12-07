function out=simone(sc,c,seed)
rng(seed,'twister');out=struct('TrueProxy',NaN,'TrueStructural',NaN,'PhysicalEstimate',NaN,'BaselineLow',NaN,'BaselineHigh',NaN, ...
 'MeasureLow',NaN,'MeasureHigh',NaN,'CombinedLow',NaN,'CombinedHigh',NaN,'DualLower',NaN,'OraclePhysical',NaN,'Status',"failed");
try
 N=c.simHistory;steps=c.simStepsPerDay;h=sc.Horizon;kp=4;tp=.04;xi=.35;rho=-.6;alpha=kp*tp;kq=kp-sc.SignCode*1.5;tq=alpha/kq;
 jumpP=[0 -.08 .12];jumpQ=jumpP;if sc.Jump,jumpP(1)=1;jumpQ(1)=2;end
 rv=zeros(N,1);pre=rv;rem=rv;overnight=rv;ret=rv;vcut=rv;v=.04;cut=round(steps*(1-10/375));
 for d=1:N
  dayret=0;
  for q=0:steps
   dt=.8/(252*steps);if q==0,dt=.2/252;end
   z1=randn;if sc.Observation==6,z1=z1/sqrt(sum(randn(5,1).^2)/5)*sqrt(3/5);end;z2=rho*z1+sqrt(1-rho^2)*randn;old=max(v,0);
   rr=-.5*old*dt+sqrt(old*dt)*z1;
   if rand<jumpP(1)*dt,rr=rr+jumpP(2)+jumpP(3)*randn;end
   v=max(v+kp*(tp-old)*dt+xi*sqrt(old*dt)*z2,0);rv(d)=rv(d)+rr^2;dayret=dayret+rr;
   if q==0,overnight(d)=rr^2;elseif q<=cut,pre(d)=pre(d)+rr^2;else,rem(d)=rem(d)+rr^2;end
   if q==cut,vcut(d)=v;end
  end
  ret(d)=dayret;
 end
 X=fin.model('design',rv,pre,overnight,ret);y=nan(N,1);
 for d=1:N-h-1,y(d)=rem(d)+sum(rv(d+1:d+h));end
 tr=all(isfinite(X),2)&isfinite(y);assert(sum(tr)>=c.minimumTraining);
 model=fin.model('fit','HAR',X(tr,:),y(tr),struct('Lambda',0));mp=fin.model('predict',model,X(end,:));
 boot=fin.model('bootstrap',X(tr,:),y(tr),X(end,:),c.simBootstrap,max(c.blockLength,h+1),seed+1000000);ci=quantile(boot,[.025 .975]);
 tau=(h+.8*(steps-cut)/steps)/252;v0=vcut(end);
 ep=tp*tau+(v0-tp)*(-expm1(-kp*tau))/kp;eq=tq*tau+(v0-tq)*(-expm1(-kq*tau))/kq;
 ej2=jumpP(2)^2+jumpP(3)^2;ep=ep+jumpP(1)*tau*ej2;
 trueQ=eq+jumpQ(1)*tau*ej2;
 logQ=eq+2*jumpQ(1)*tau*(exp(jumpQ(2)+jumpQ(3)^2/2)-1-jumpQ(2));
 out.TrueProxy=logQ-ep;out.TrueStructural=trueQ-ep;out.OraclePhysical=ep;
 S=100;rate=c.referenceRate;ff=S*exp(rate*tau);ks=ff*exp(linspace(-.3,.3,61))';
 [ca,pu]=fin.heston(ks,S,tau,rate,kq,tq,xi,rho,v0,jumpQ);
 if sc.Observation==2,ix=sort(randperm(numel(ks),36));ks=ks(ix);ca=ca(ix);pu=pu(ix);
 elseif sc.Observation==3,ix=abs(log(ks/ff))<=.12;ks=ks(ix);ca=ca(ix);pu=pu(ix);
 elseif sc.Observation>=4
  ix=sort(randperm(numel(ks),36));ks=ks(ix);ca=ca(ix);pu=pu(ix);
  noise=.01*(2*rand(numel(ks),1)-1);ca=max(0,ca.*(1+noise));pu=max(0,pu.*(1-noise));
 end
 cc=c;cc.rates=rate;cc.forwardRelative=0;cc.priceRelative=.03;cc.minStrikes=3;cc.maxLogGap=.08;
 r=fin.measure('snapshot',[ks;ks],[repmat("CE",numel(ks),1);repmat("PE",numel(ks),1)],[ca;pu],tau,cc);
 out.PhysicalEstimate=mp;out.BaselineLow=r.Point-ci(2);out.BaselineHigh=r.Point-ci(1);out.MeasureLow=r.Lower;out.MeasureHigh=r.Upper;
 out.CombinedLow=r.Lower-ci(2);out.CombinedHigh=r.Upper-ci(1);out.DualLower=r.DualLower;out.Status=r.Status;
catch ME
 out.Status="failed_"+string(ME.identifier);
end
end
