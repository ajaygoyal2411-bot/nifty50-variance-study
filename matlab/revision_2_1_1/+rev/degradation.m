function G=degradation(P,M,U,c)
% Sign-blind option-degradation experiment under revised measurement envelopes.
% The level-HAR physical point is held fixed to isolate observation effects.
G=struct('Rows',table,'Summary',table,'Sensitivity',table);
if isempty(U),return;end
u=U(U.HACStatus=="ok_model_conditional",:);
f=struct;f.Primary=u(:,{'Origin','Expiry','LevelHARMean'});f.Primary.Properties.VariableNames{3}='PhysicalMean';
keys=unique(u(:,{'Origin','Expiry'}));m=M(ismember(M(:,{'Origin','Expiry'}),keys,'rows'),:);
G=fin.degrade(P,m,f,c);G.Summary=table;if isempty(G.Rows),return;end
keys=unique(G.Rows(:,{'Condition','Final'}));
for j=1:height(keys)
 k=keys(j,:);t=G.Rows(G.Rows.Condition==k.Condition&G.Rows.Final==k.Final,:);ok=t.Status=="ok";
 n=height(unique(t(:,{'Origin','Expiry'})));sg=t.PointSignAgreement(ok&isfinite(t.PointSignAgreement));
 G.Summary=[G.Summary;[k table(n,height(t),mean(ok),mean(t.ReferenceIncluded(ok)),mean(ok&t.ReferenceIncluded),mean(t.Width(ok),'omitnan'),mean(sg),numel(sg), ...
  ismember(k.Condition,["alternate","trimtails","lag1","lag3","lag5"]), ...
 'VariableNames',{'UniquePanels','RepeatedRecords','UsableFraction','ConditionalReferenceInclusion','UnconditionalReferenceInclusion','MeanWidth','PointSignAgreement','SignComparableRecords','DeterministicRepeats'})]]; %#ok<AGROW>
end
end
