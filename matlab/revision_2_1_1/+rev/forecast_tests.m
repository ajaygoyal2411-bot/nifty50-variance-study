function T=forecast_tests(F,D,c)
% Paired block resampling on the full trading-calendar origin grid.
% Estimand: mean loss difference conditional on both scores being available.
T=table;if isempty(F.Rows),return;end
for h=unique(F.Rows.Horizon)'
 rows=F.Rows(F.Rows.Horizon==h&F.Rows.Partition=="final",:);base=rows(rows.Model=="HAR",:);
 grid=D.Dates(D.Dates>=c.testStart&D.Dates<=c.endDate);
 for name=string(c.models)
  if name=="HAR",continue;end
  q=rows(rows.Model==name,:);[dates,a,b]=intersect(base.OriginDate,q.OriginDate);if numel(a)<30,continue;end
  values=nan(numel(grid),1);[present,ix]=ismember(dates,grid);values(ix(present))=q.QLIKE(b(present))-base.QLIKE(a(present));mu=mean(values,'omitnan');
  for L=c.blockLengths
   bs=nan(c.bootstrap,1);old=rng;cl=onCleanup(@()rng(old));rng(c.seed+h+L*100+sum(char(name)),'twister'); %#ok<NASGU>
   for z=1:c.bootstrap,ii=fin.util('block',numel(values),L);bs(z)=mean(values(ii)-mu,'omitnan');end
   good=isfinite(bs);n=sum(good);pv=NaN;lo=NaN;hi=NaN;
   if n>0,pv=(1+sum(abs(bs(good))>=abs(mu)))/(n+1);qq=mu+quantile(bs(good),[.025 .975]);lo=qq(1);hi=qq(2);end
   T=[T;table(h,name,sum(isfinite(values)),numel(values),L,mu,lo,hi,pv,n/c.bootstrap,L==c.blockLength, ...
    'VariableNames',{'Horizon','Challenger','N','CalendarOrigins','BlockSessions','QLIKEDifferenceVsHAR','Low','High','PValue','BootstrapValidFraction','PrimaryBlock'})]; %#ok<AGROW>
  end
 end
end
if isempty(T),return;end
T.HolmP=nan(height(T),1);
% Each prespecified block length is its own explicitly labelled test family.
for L=unique(T.BlockSessions)'
 ix=find(T.BlockSessions==L&isfinite(T.PValue));[p,order]=sort(T.PValue(ix));adj=min(1,cummax(p.*(numel(p):-1:1)'));T.HolmP(ix(order))=adj;
end
end
