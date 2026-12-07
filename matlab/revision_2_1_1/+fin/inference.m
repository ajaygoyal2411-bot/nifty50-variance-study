function out=inference(action,varargin)
switch action
 case 'market'
  M=varargin{1};F=varargin{2};D=varargin{3};c=varargin{4};out=table;
  if isempty(M)||isempty(F.Primary),return;end
  for j=1:height(F.Primary)
   f=F.Primary(j,:);ix=find(M.Origin==f.Origin & M.Expiry==f.Expiry & M.AgeLimit==c.primaryAge & M.ClockShift==c.optionLabelShift,1);
   if isempty(ix),continue;end
   m=M(ix,:);d=f.DayIndex;h=f.Horizon;
   tr=all(isfinite(D.X),2)&isfinite(D.Y(:,h))&D.End(:,h)<=f.Origin;
   boot=fin.model('bootstrap',D.X(tr,:),D.Y(tr,h),D.X(d,:),c.bootstrap,max(c.blockLength,h+1),c.seed+10000+j);
   q=quantile(boot,[c.alpha/2 1-c.alpha/2]);statlo=m.Point-q(2);stathi=m.Point-q(1);
   lo=m.Lower-q(2);hi=m.Upper-q(1);
   fitted=fin.model('fit','HAR',D.X(tr,:),D.Y(tr,h),struct('Lambda',0));
   residual=log(D.Y(tr,h))-log(fin.model('predict',fitted,D.X(tr,:)));
   rq=quantile(residual,[.025 .975]);predlo=f.PhysicalMean*exp(rq(1));predhi=f.PhysicalMean*exp(rq(2));
   % Prediction intervals are diagnostic and never used as mean-premium CIs.
   row=[f table(m.Point,m.Observed,m.Point-f.PhysicalMean,m.Point-f.Realised,m.Lower-f.PhysicalMean,m.Upper-f.PhysicalMean, ...
    q(1),q(2),statlo,stathi,lo,hi,predlo,predhi,fin.util('decision',lo,hi),m.DualLower-f.PhysicalMean,Inf, ...
    'VariableNames',{'Implied','ObservedStrikeOnly','Premium','ExPostGap','MeasurementLow','MeasurementHigh','PhysicalMeanLow','PhysicalMeanHigh', ...
    'StatisticalLow','StatisticalHigh','CombinedLow','CombinedHigh','PredictionLow','PredictionHigh','Decision','FiniteOptionLowerProxy','NoTailUpper'})];
   out=[out;row]; %#ok<AGROW>
  end
 case 'aggregate'
  U=varargin{1};F=varargin{2};G=varargin{3};D=varargin{4};c=varargin{5}; %#ok<NASGU>
  out=struct('Premium',table,'ForecastTests',table,'Ablations',table);
  if ~isempty(U)
   parts={U.Origin<c.testStart&~U.IsStress,U.Origin>=c.testStart&~U.IsStress};labels=["pre-final","final2020"];
   for p=1:2
    t=U(parts{p},:);if isempty(t),continue;end
    [gr,ex]=findgroups(t.Expiry);means=splitapply(@mean,t.Premium,gr);avg=mean(means);
    for L=c.blockLengths
     bs=nan(c.bootstrap,1);seed=c.seed+L+p;old=rng;cl=onCleanup(@()rng(old));rng(seed); %#ok<NASGU>
     % Resample a full calendar grid, retaining absent origins as NaN.
     grid=D.Dates(D.Dates>=dateshift(min(t.Origin),'start','day') & D.Dates<=dateshift(max(t.Origin),'start','day'));
     vals=nan(numel(grid),1);loVals=vals;hiVals=vals;
     for z=1:numel(grid),tt=t(dateshift(t.Origin,'start','day')==grid(z),:);if ~isempty(tt),vals(z)=mean(tt.Premium);loVals(z)=mean(tt.CombinedLow);hiVals(z)=mean(tt.CombinedHigh);end,end
     for b=1:c.bootstrap,ind=fin.util('block',numel(vals),L);bs(b)=mean(vals(ind),'omitnan');end
     qq=quantile(bs,[.025 .975]);
     out.Premium=[out.Premium;table(labels(p),L,height(t),numel(ex),avg,mean(vals,'omitnan'),qq(1),qq(2), ...
      mean(t.Decision=="positive"),mean(t.Decision=="negative"),mean(t.Decision=="inconclusive"), ...
      'VariableNames',{'Partition','BlockSessions','Panels','ExpiryEpisodes','EqualExpiryMean','DateWeightedMean','DateMeanLow','DateMeanHigh','PositiveFraction','NegativeFraction','InconclusiveFraction'})]; %#ok<AGROW>
    end
   end
  end
  if ~isempty(F.Rows)
   for h=unique(F.Rows.Horizon)'
    t=F.Rows(F.Rows.Horizon==h&F.Rows.Partition=="final",:);base=t(t.Model=="HAR",:);
    for name=string(c.models)
     if name=="HAR",continue;end
     q=t(t.Model==name,:);[~,a,b]=intersect(base.OriginDate,q.OriginDate);if numel(a)<30,continue;end
     loss=q.QLIKE(b)-base.QLIKE(a);L=max(c.blockLength,h+1);bs=nan(c.bootstrap,1);
     old=rng;cl=onCleanup(@()rng(old));rng(c.seed+h+sum(char(name))); %#ok<NASGU>
     for z=1:c.bootstrap,ii=fin.util('block',numel(loss),L);bs(z)=mean(loss(ii)-mean(loss));end
     pv=(1+sum(abs(bs)>=abs(mean(loss))))/(c.bootstrap+1);qq=mean(loss)+quantile(bs,[.025 .975]);
     out.ForecastTests=[out.ForecastTests;table(h,name,numel(loss),mean(loss),qq(1),qq(2),pv, ...
      'VariableNames',{'Horizon','Challenger','N','QLIKEDifferenceVsHAR','Low','High','PValue'})]; %#ok<AGROW>
    end
   end
   if ~isempty(out.ForecastTests)
    p=out.ForecastTests.PValue;[s,ix]=sort(p);adj=min(1,cummax(s.*(numel(p):-1:1)'));out.ForecastTests.HolmP=nan(size(p));out.ForecastTests.HolmP(ix)=adj;
   end
  end
 otherwise,error('Unknown inference action');
end
end
