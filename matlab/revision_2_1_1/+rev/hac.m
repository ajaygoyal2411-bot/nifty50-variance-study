function r=hac(X,y,x,index,L,alpha)
% LEVEL linear-projection mean and Bartlett/Newey-West score covariance.
% The interval is conditional-model parameter uncertainty, not a prediction PI.
% Calendar indices prevent compressed missing days becoming adjacent scores.
if nargin<6,alpha=.05;end
y=y(:);index=index(:);n=numel(y);p=size(X,2);
r=struct('Mean',NaN,'RawMean',NaN,'Low',NaN,'High',NaN,'SE',NaN,'N',n,'Rank',0,'NonnegativeMean',NaN,'NonnegativeLow',NaN,'NonnegativeHigh',NaN,'NonnegativeStatus',"unavailable",'RawLow',NaN,'RawHigh',NaN,'BoundaryApplied',false,'Leverage',NaN,'ConditionNumber',NaN,'Status',"invalid");
assert(size(X,1)==n&&numel(unique(index))==n&&all(isfinite(y))&&all(isfinite(X),'all'));
mu=mean(X(:,1:end-1),1);sd=std(X(:,1:end-1),0,1);sd(sd<1e-10)=1;
Z=[(X(:,1:end-1)-mu)./sd ones(n,1)];xx=[(x(:,1:end-1)-mu)./sd 1];rk=rank(Z);r.Rank=rk;
if n<=rk+5,r.Status="insufficient_training";return;end
if norm(xx-xx*(pinv(Z)*Z))>1e-8*(1+norm(xx))
 r.Status="query_not_identifiable";return;
end
beta=pinv(Z)*y;e=y-Z*beta;score=Z.*e;
idx=index-min(index)+1;calendarScore=zeros(max(idx),p);calendarScore(idx,:)=score;
meat=calendarScore'*calendarScore;lag=min(L,size(calendarScore,1)-1);
for l=1:lag
 A=calendarScore(l+1:end,:)'*calendarScore(1:end-l,:);meat=meat+(1-l/(lag+1))*(A+A');
end
PZ=pinv(Z);bread=PZ*PZ';V=bread*meat*bread*n/(n-rk);V=(V+V')/2;
var=xx*V*xx';assert(var>=-1e-12,'Finance:HACPSD','Negative HAC variance beyond rounding.');
se=sqrt(max(0,var));raw=xx*beta;crit=tinv(1-alpha/2,n-rk);
r.RawMean=raw;r.RawLow=raw-crit*se;r.RawHigh=raw+crit*se;r.BoundaryApplied=raw<0;
r.Leverage=xx*bread*xx';r.ConditionNumber=cond(Z);r.Mean=raw;r.SE=se;r.Low=r.RawLow;r.High=r.RawHigh;
r.NonnegativeMean=max(raw,1e-12);r.NonnegativeLow=max(0,r.RawLow);r.NonnegativeHigh=r.RawHigh;
r.NonnegativeStatus="nonempty_intersection";
if r.NonnegativeHigh<r.NonnegativeLow,r.NonnegativeStatus="empty_intersection";r.NonnegativeLow=NaN;r.NonnegativeHigh=NaN;end
r.Status="ok_model_conditional";
end
