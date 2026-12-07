function [forecast,proxy]=influence(F,U)
forecast=table;proxy=table;
if ~isempty(F.Rows)
 keys=unique(F.Rows(:,{'Partition','Model','Horizon'}));
 for j=1:height(keys)
  t=F.Rows(F.Rows.Partition==keys.Partition(j)&F.Rows.Model==keys.Model(j)&F.Rows.Horizon==keys.Horizon(j),:);n=height(t);if n<2,continue;end
  total=sum(t.SquaredError);t.SSEShare=t.SquaredError/max(total,eps);t.LeaveOriginOutRMSE=sqrt(max(0,(total-t.SquaredError)/(n-1)));forecast=[forecast;t]; %#ok<AGROW>
 end
end
if isempty(U),return;end
for yr=unique(year(U.Origin))'
 t=U(year(U.Origin)==yr&~U.IsStress&U.FullScenarioAvailable&isfinite(U.ConditionalProxyGap),:);if isempty(t),continue;end
 n=height(t);total=sum(t.ConditionalProxyGap);t.Year=repmat(yr,n,1);t.SignedSumShare=t.ConditionalProxyGap/total;
 t.AbsoluteSumShare=abs(t.ConditionalProxyGap)/max(sum(abs(t.ConditionalProxyGap)),eps);
 t.FullMean=repmat(mean(t.ConditionalProxyGap),n,1);t.FullMedian=repmat(median(t.ConditionalProxyGap),n,1);t.LeaveOriginOutMean=nan(n,1);t.LeaveExpiryOutMean=nan(n,1);
 if n>1,t.LeaveOriginOutMean=(total-t.ConditionalProxyGap)/(n-1);end
 for k=1:n,other=t.Expiry~=t.Expiry(k);if any(other),t.LeaveExpiryOutMean(k)=mean(t.ConditionalProxyGap(other));end,end
 proxy=[proxy;t]; %#ok<AGROW>
end
end
