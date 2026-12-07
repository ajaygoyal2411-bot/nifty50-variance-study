function T=reconcile(F)
T=table;if isempty(F.Metrics),return;end
for j=1:height(F.Metrics)
 m=F.Metrics(j,:);q=F.Rows(F.Rows.Partition==m.Partition&F.Rows.Model==m.Model&F.Rows.Horizon==m.Horizon,:);
 err=max(abs([mean(q.QLIKE)-m.QLIKE sqrt(mean(q.SquaredError))-m.RMSE mean(q.AbsoluteError)-m.MAE]));
 assert(height(q)==m.N&&err<1e-10,'Finance:MetricReconciliation','Forecast summary does not match its scored records.');
 T=[T;table(m.Partition,m.Model,m.Horizon,height(q),err,'VariableNames',{'Partition','Model','Horizon','N','MaximumMetricError'})]; %#ok<AGROW>
end
end
