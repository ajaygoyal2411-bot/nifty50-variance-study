function A=simulation(c)
% Independent NEW seeds. Exact CIR transitions and an observable linear control.
% This is an information-matched conditional-MEAN audit, not market coverage.
A=struct('Rows',table,'Metrics',table,'Critical',NaN);old=rng;cl=onCleanup(@()rng(old)); %#ok<NASGU>
for phase=1:2
 if phase==1,R=c.newSimulationCalibration;partition="calibration";else,R=c.newSimulationReplications;partition="final";end
 rng(c.seed+500000*phase,'twister');maxN=max(c.auditHistories);burn=252;dt=1/252;kp=4;theta=.04;xi=.35;
 scale=xi^2*(-expm1(-kp*dt))/(4*kp);df=4*kp*theta/xi^2;decay=exp(-kp*dt);
 V=zeros(R,burn+maxN);V(:,1)=theta;
 for d=2:size(V,2),V(:,d)=scale*ncx2rnd(df,V(:,d-1)*decay/scale);end
 V=V(:,burn+1:end);Xcontrol=2*rand(R,maxN)-1;innov=exp(.4*randn(R,maxN)-.5*.4^2);
 for N=c.auditHistories
  for design=["CIR-state","KnownLinearOverlap"]
   horizons=c.auditHorizons;if design=="CIR-state",horizons=20;end
   for h=horizons
    for lag=c.hacLags
     result=cell(R,1);
     if c.poolWorkers>0
      parfor (j=1:R,c.workers)
       result{j}=one(j,N,h,lag,design,V,Xcontrol,innov,kp,theta,dt,c.alpha);
      end
     else
      for j=1:R,result{j}=one(j,N,h,lag,design,V,Xcontrol,innov,kp,theta,dt,c.alpha);end
     end
     rows=struct2table(vertcat(result{:}));rows.Partition=repmat(partition,R,1);A.Rows=[A.Rows;rows]; %#ok<AGROW>
    end
   end
  end
 end
 fprintf('New mean-interval audit: %s partition finished.\n',partition);
end
cal=A.Rows(A.Rows.Partition=="calibration"&A.Rows.Status=="ok_model_conditional",:);
score=abs(cal.Mean-cal.Truth)./max(cal.SE,1e-12);assert(~isempty(score)&&all(isfinite(score)),'Finance:Calibration','No valid finite calibration scores.');A.Critical=max(norminv(1-c.alpha/2),quantile(score,1-c.alpha));
t=A.Rows(A.Rows.Partition=="final",:);keys=unique(t(:,{'Design','History','Horizon','Lag'}));
for j=1:height(keys)
 k=keys(j,:);k.AuditCaseID=j;q=t(t.Design==k.Design&t.History==k.History&t.Horizon==k.Horizon&t.Lag==k.Lag,:);ok=q.Status=="ok_model_conditional";
 for method=["RawHAC","PooledSimulationCalibration"]
  lo=q.Low;hi=q.High;
  if method=="PooledSimulationCalibration"
   crit=max(tinv(1-c.alpha/2,q.DegreesFreedom),A.Critical);lo=q.Mean-crit.*q.SE;hi=q.Mean+crit.*q.SE;
  end
  coverage=rev.coverage(ok,lo,hi,q.Truth);width=mean(hi(ok)-lo(ok));bias=mean(q.Mean(ok)-q.Truth(ok));
  A.Metrics=[A.Metrics;[k table(method,'VariableNames',{'Method'}) struct2table(coverage) ...
   table(width,bias,A.Critical,'VariableNames',{'MeanWidth','Bias','PooledCritical'})]]; %#ok<AGROW>
 end
end
end
function r=one(j,N,h,lag,design,V,X,E,kp,theta,dt,alpha)
v=V(j,1:N)';idx=(1:N-h)';
if design=="CIR-state"
 % Sum of one-step conditional integrated variances (Rao-Blackwell surrogate).
 % Its conditional mean at v0 is EXACTLY the continuous CIR integral mean.
 g=theta*dt+(v-theta)*(-expm1(-kp*dt))/kp;y=zeros(numel(idx),1);
 for d=1:numel(idx),y(d)=sum(g(d:d+h-1));end
 xx=[v(idx) ones(numel(idx),1)];x=[v(N) 1];truth=theta*h*dt+(v(N)-theta)*(-expm1(-kp*h*dt))/kp;
else
 xseries=X(j,1:N)';mu=.002+.0005*xseries;y=zeros(numel(idx),1);
 for d=1:numel(idx),y(d)=mu(d)*mean(E(j,d+1:d+h));end
 xx=[xseries(idx) ones(numel(idx),1)];x=[xseries(N) 1];truth=mu(N);
end
try
 q=rev.hac(xx,y,x,idx,max(lag,h-1),alpha);
catch ME
 q=struct('Mean',NaN,'Low',NaN,'High',NaN,'SE',NaN,'N',numel(y),'Rank',NaN,'Status',"failed_"+string(ME.identifier));
end
r=struct('Design',design,'History',N,'Horizon',h,'Lag',lag,'Replication',j,'Truth',truth, ...
 'Mean',q.Mean,'Low',q.Low,'High',q.High,'SE',q.SE,'DegreesFreedom',q.N-q.Rank,'Status',q.Status);
end
