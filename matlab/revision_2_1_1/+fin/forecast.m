function F=forecast(D,M,c) %#ok<INUSD>
% Produce predictions as of each origin; join outcomes ONLY after fitting.
F=struct('Rows',table,'AllRows',table,'Fits',table,'Tuning',table,'TuningFolds',table,'Metrics',table,'Primary',table,'Importance',table);
fixedH=[5 10 20];validX=all(isfinite(D.X),2);n=numel(D.Dates);
configs=struct('Lambda',.1,'Leaf',25,'Splits',16,'Trees',100,'Rate',.03);
for h=fixedH
 y=D.Y(:,h);params=cell(numel(c.models),1);
 for mo=1:numel(c.models)
  name=c.models{mo};candidates=configs;
  if ismember(name,{'Ridge','ElasticNet'}),candidates=repmat(configs,1,3);for j=1:3,candidates(j).Lambda=10^(j-3);end
  elseif ismember(name,{'Bag','Boost'}),candidates=repmat(configs,1,2);candidates(2).Leaf=10;candidates(2).Rate=.1;end
  folds=find(year(D.Dates)==2018&month(D.Dates)>=4&validX&isfinite(y)&D.End(:,h)<c.tuningFreeze);folds=folds(1:20:end);
  losses=nan(numel(candidates),1);
  for p=1:numel(candidates)
   loss=[];
   for d=folds'
    origin=D.Dates(d)+minutes(c.cutoff);tr=validX&isfinite(y)&D.End(:,h)<=origin;
    if sum(tr)<c.minimumTraining,continue;end
    seed=c.seed+h*100000+mo*1000+p*100+d;
    md=fitseed(name,D.X(tr,:),y(tr),candidates(p),seed);v=fin.model('predict',md,D.X(d,:));ll=log(v)+y(d)/v;loss(end+1)=ll; %#ok<AGROW>
    F.TuningFolds=[F.TuningFolds;table(string(name),h,p,origin,D.End(d,h),max(D.End(tr,h)),sum(tr),ll,seed, ...
     'VariableNames',{'Model','Horizon','Candidate','Origin','OutcomeEnd','LastTrainingTargetEnd','TrainingN','QLIKE','Seed'})]; %#ok<AGROW>
   end
   if ~isempty(loss),losses(p)=mean(loss);end
  end
  assert(any(isfinite(losses)),'Finance:TuningUnavailable','No mature validation fold for %s, h=%d. Check data and minimumTraining.',name,h);
  [bestLoss,best]=min(losses);params{mo}=candidates(best);
  F.Tuning=[F.Tuning;table(string(name),h,best,bestLoss,string(jsonencode(params{mo})),c.tuningFreeze, ...
   'VariableNames',{'Model','Horizon','Configuration','InnerQLIKE','Parameters','FreezeDate'})]; %#ok<AGROW>
 end
 models=cell(numel(c.models),1);meta=cell(numel(c.models),1);last=-Inf;
 for d=1:n
  if D.Dates(d)<c.calibrationStart||~validX(d),continue;end
  origin=D.Dates(d)+minutes(c.cutoff);tr=validX&isfinite(y)&D.End(:,h)<=origin;
  if sum(tr)<c.minimumTraining,continue;end
  if d-last>=c.refitEvery
   ids=find(tr);trainingHash=fin.util('hashtext',jsonencode(ids));
   for mo=1:numel(c.models)
    name=c.models{mo};seed=c.seed+h*100000+mo*1000+d;
    models{mo}=fitseed(name,D.X(tr,:),y(tr),params{mo},seed);
    id=string(sprintf('%s_H%d_D%d',name,h,d));
    meta{mo}=table(id,origin,sum(tr),max(D.End(tr,h)),string(trainingHash),seed, ...
     'VariableNames',{'ModelID','FitOrigin','TrainingN','LastTrainingTargetEnd','TrainingIndexHash','Seed'});
    coef="";if isfield(models{mo},'coef'),coef=string(jsonencode(models{mo}.coef));elseif isfield(models{mo},'glm'),coef=string(jsonencode(models{mo}.glm.Coefficients.Estimate));end
    F.Fits=[F.Fits;meta{mo} table(string(name),h,string(jsonencode(ids)),string(jsonencode(params{mo})), ...
     string(jsonencode(models{mo}.mu)),string(jsonencode(models{mo}.sd)),coef, ...
     'VariableNames',{'Model','Horizon','TrainingIndices','Parameters','FeatureMean','FeatureSD','Coefficients'})]; %#ok<AGROW>
   end
   last=d;
  end
  part="calibration";if D.Dates(d)>=c.testStart,part="final";end
  for mo=1:numel(c.models)
   a=fin.model('diagnose',models{mo},D.X(d,:));
   F.AllRows=[F.AllRows;table(d,D.Dates(d),h,string(c.models{mo}),a.Forecast,part,a.LogPrediction,a.Smear,a.Leverage, ...
    a.OutsideTrainingRange,a.MaxAbsStandardisedFeature,a.Rank,a.ConditionNumber,a.SingularMin,a.SingularMax, ...
    'VariableNames',{'DayIndex','OriginDate','Horizon','Model','Forecast','Partition','LogPrediction','Smear','Leverage', ...
    'OutsideTrainingRange','MaxAbsStandardisedFeature','DesignRank','ConditionNumber','SingularMin','SingularMax'}) meta{mo}]; %#ok<AGROW>
  end
 end
 fprintf('As-of forecast production finished for %d sessions.\n',h);
end
if isempty(F.AllRows),return;end
assert(all(F.AllRows.LastTrainingTargetEnd<=F.AllRows.FitOrigin&F.AllRows.FitOrigin<=F.AllRows.OriginDate+minutes(c.cutoff)),'Finance:Leakage','Model provenance violates as-of timing.');
assert(all(F.TuningFolds.OutcomeEnd<c.tuningFreeze),'Finance:TuningLeakage','Tuning outcome ends after parameter freeze.');
% Outcome lookup is deliberately outside the prediction/refit loop.
a=F.AllRows;outcome=nan(height(a),1);outcomeEnd=NaT(height(a),1);
for j=1:height(a),outcome(j)=D.Y(a.DayIndex(j),a.Horizon(j));outcomeEnd(j)=D.End(a.DayIndex(j),a.Horizon(j));end
a.Outcome=outcome;a.OutcomeEnd=outcomeEnd;a.ScoreEligible=isfinite(outcome)&outcome>0;
a.QLIKE=nan(height(a),1);a.SquaredError=a.QLIKE;a.AbsoluteError=a.QLIKE;
ok=a.ScoreEligible;a.QLIKE(ok)=log(a.Forecast(ok))+outcome(ok)./a.Forecast(ok);a.SquaredError(ok)=(a.Forecast(ok)-outcome(ok)).^2;a.AbsoluteError(ok)=abs(a.Forecast(ok)-outcome(ok));
F.AllRows=a;F.Rows=a(ok,:);keys=unique(F.Rows(:,{'Partition','Model','Horizon'}));
for j=1:height(keys)
 t=F.Rows(F.Rows.Partition==keys.Partition(j)&F.Rows.Model==keys.Model(j)&F.Rows.Horizon==keys.Horizon(j),:);
 b=F.Rows(F.Rows.Partition==keys.Partition(j)&F.Rows.Model=="Mean22"&F.Rows.Horizon==keys.Horizon(j),:);[~,ii,jj]=intersect(t.OriginDate,b.OriginDate);
 r2=NaN;if ~isempty(ii),r2=1-sum(t.SquaredError(ii))/max(sum(b.SquaredError(jj)),eps);end
 slope=NaN;intercept=NaN;if height(t)>2&&std(t.Forecast)>0,pp=polyfit(t.Forecast,t.Outcome,1);slope=pp(1);intercept=pp(2);end
 F.Metrics=[F.Metrics;keys(j,:) table(height(t),mean(t.QLIKE),sqrt(mean(t.SquaredError)),mean(t.AbsoluteError),mean(t.Forecast-t.Outcome),r2,slope,intercept, ...
  'VariableNames',{'N','QLIKE','RMSE','MAE','Bias','R2OutOfSample','CalibrationSlope','CalibrationIntercept'})]; %#ok<AGROW>
end
end
function m=fitseed(name,X,y,param,seed)
old=rng;cl=onCleanup(@()rng(old));rng(seed,'twister'); %#ok<NASGU>
m=fin.model('fit',name,X,y,param);
end
