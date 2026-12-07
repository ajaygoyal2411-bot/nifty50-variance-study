function G=degrade(P,M,F,c)
% Paired, sign-blind reference selection. Repetitions are not market episodes.
G=struct('Rows',table,'Summary',table,'Sensitivity',table);
if isempty(P)||isempty(M),return;end
primary=M.AgeLimit==c.primaryAge & M.ClockShift==c.optionLabelShift;
ref=M(primary&M.Status=="ok"&M.PutCount>=8&M.CallCount>=8&M.MaxGap<=.025&M.Repair<=.5,:);
ref=sortrows(ref,{'Origin','Expiry'});
% Cap computational work deterministically, stratified through time, before signs.
if height(ref)>c.maxDegradePanels,ref=ref(unique(round(linspace(1,height(ref),c.maxDegradePanels))),:);end
conditions=["remove10","remove25","remove50","alternate","trimtails","lag1","lag3","lag5","noise","combined"];
for j=1:height(ref)
 a=ref(j,:);t=P(P.Origin==a.Origin&P.Expiry==a.Expiry&P.AgeLimit==c.primaryAge&P.ClockShift==c.optionLabelShift&P.Lag==0,:);
 for co=1:numel(conditions)
  repetitions=c.degradeReplications;if ismember(conditions(co),["alternate","trimtails","lag1","lag3","lag5"]),repetitions=1;end
  for b=1:repetitions
   old=rng;cl=onCleanup(@()rng(old));rng(c.seed+j*10000+co*100+b); %#ok<NASGU>
   q=t;condition=conditions(co);fraction=0;
   if condition=="remove10",fraction=.1;elseif condition=="remove25",fraction=.25;elseif condition=="remove50"||condition=="combined",fraction=.5;end
   if fraction>0
    ks=unique(q.Strike);nkeep=max(3,round(numel(ks)*(1-fraction)));keep=ks(randperm(numel(ks),nkeep));q=q(ismember(q.Strike,keep),:);
   elseif condition=="alternate",ks=unique(q.Strike);q=q(ismember(q.Strike,ks(1:2:end)),:);
   elseif condition=="trimtails",ks=unique(q.Strike);z=max(1,round(.15*numel(ks)));q=q(q.Strike>=ks(z)&q.Strike<=ks(end-z+1),:);end
   if startsWith(condition,"lag")||condition=="combined"
    lag=3;if startsWith(condition,"lag"),lag=str2double(extractAfter(condition,3));end
    past=P(P.Origin==a.Origin&P.Expiry==a.Expiry&P.Lag==lag&P.AgeLimit==c.primaryAge&P.ClockShift==c.optionLabelShift,:);
    past=past(ismember(past.Strike,q.Strike),:);q=past;
   end
   if condition=="noise"||condition=="combined",q.Price=max(0,q.Price.*(1+.01*(2*rand(height(q),1)-1)));end
   cc=c;cc.rates=c.referenceRate;cc.forwardRelative=0;cc.priceRelative=c.priceRelative(end);
   r=fin.measure('snapshot',q.Strike,q.Kind,q.Price,a.Tau,cc);
   ph=NaN;fi=[];if ~isempty(F.Primary),fi=find(F.Primary.Origin==a.Origin&F.Primary.Expiry==a.Expiry,1);end;if ~isempty(fi),ph=F.Primary.PhysicalMean(fi);end
   reference=a.Point-ph;decision=fin.util('decision',r.Lower-ph,r.Upper-ph);agreement=NaN;
   if isfinite(ph)&&r.Status=="ok",agreement=(sign(r.Point-ph)==sign(reference));end
   G.Rows=[G.Rows;table(a.Origin,a.Expiry,condition,b,r.Point-a.Point,r.Lower,r.Upper,r.Upper-r.Lower, ...
    r.Status=="ok"&&r.Lower<=a.Point&&r.Upper>=a.Point,agreement,decision,r.Status,a.Origin>=c.testStart, ...
    'VariableNames',{'Origin','Expiry','Condition','Replication','ImpliedChange','Low','High','Width','ReferenceIncluded','PointSignAgreement','Decision','Status','Final'})]; %#ok<AGROW>
  end
 end
 fprintf('Degradation reference panel %d/%d\n',j,height(ref));
end
if ~isempty(G.Rows)
 keys=unique(G.Rows(:,{'Condition','Final'}));
 for j=1:height(keys)
  t=G.Rows(G.Rows.Condition==keys.Condition(j)&G.Rows.Final==keys.Final(j),:);ok=t.Status=="ok";
  G.Summary=[G.Summary;[keys(j,:) table(height(t),mean(ok),mean(t.Width(ok),'omitnan'),mean(t.ReferenceIncluded(ok)),mean(t.PointSignAgreement(ok),'omitnan'), ...
   'VariableNames',{'RepeatedExperiments','UsableFraction','MeanWidth','ReferenceInclusion','PointSignAgreement'})]]; %#ok<AGROW>
 end
end
% Exact common-panel clock/bar-age and rate/tail ablations.
if isempty(F.Primary),return;end
for j=1:height(M)
 if M.Status(j)~="ok",continue;end
 fi=find(F.Primary.Origin==M.Origin(j)&F.Primary.Expiry==M.Expiry(j),1);if isempty(fi),continue;end
 ph=F.Primary.PhysicalMean(fi);G.Sensitivity=[G.Sensitivity;table(M.Origin(j),M.Expiry(j),M.AgeLimit(j),M.ClockShift(j),M.Point(j)-ph, ...
  M.RateLow(j)-ph,M.RateHigh(j)-ph,M.TailLow(j)-ph,M.TailHigh(j)-ph, ...
  'VariableNames',{'Origin','Expiry','AgeLimit','ClockShift','Premium','RateLow','RateHigh','TailLow','TailHigh'})]; %#ok<AGROW>
end
end
