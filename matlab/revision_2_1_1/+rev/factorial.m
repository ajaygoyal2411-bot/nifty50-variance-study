function [matched,summary]=factorial(cohorts)
% Four-way matched keys; separate eligibility from value differences.
matched=table;summary=table;names={'strict','rvOnly','priceOnly','both'};keys=table;
for j=1:numel(names)
 u=cohorts.(names{j});if isempty(u),continue;end
 t=u(:,{'Origin','Expiry','IsStress','ConditionalProxyGap','FullScenarioAvailable'});
 t.Properties.VariableNames(4:5)={['Gap' num2str(j)],['Eligible' num2str(j)]};
 if isempty(keys),keys=t;else,keys=outerjoin(keys,t,'Keys',{'Origin','Expiry','IsStress'},'MergeKeys',true,'Type','full');end
end
if isempty(keys)||numel(names)~=4,return;end
for j=1:4,if ~ismember(['Gap' num2str(j)],keys.Properties.VariableNames),return;end,end
ok=~keys.IsStress;for j=1:4,ok=ok&isfinite(keys.(['Gap' num2str(j)]));end
matched=keys(ok,:);if isempty(matched),return;end
matched.RVEffect=matched.Gap2-matched.Gap1;matched.PriceEffect=matched.Gap3-matched.Gap1;
matched.Interaction=matched.Gap4-matched.Gap3-matched.Gap2+matched.Gap1;
for yr=unique(year(matched.Origin))'
 t=matched(year(matched.Origin)==yr,:);
 summary=[summary;table(yr,height(t),numel(unique(t.Expiry)),mean(t.Gap1),mean(t.Gap2),mean(t.Gap3),mean(t.Gap4),mean(t.RVEffect),mean(t.PriceEffect),mean(t.Interaction), ...
  'VariableNames',{'Year','CommonPanels','ExpiryEpisodes','StrictBoth','RVOnly','PriceOnly','Both','MeanMatchedRVEffect','MeanMatchedPriceEffect','MeanInteraction'})]; %#ok<AGROW>
end
end
