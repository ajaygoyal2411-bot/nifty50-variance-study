function F=forecast(D,M,c)
% Exact-maturity HAR for premiums; fair model comparison at 5/10/20 sessions.
F=struct('Rows',table,'Tuning',table,'Metrics',table,'Primary',table,'Importance',table);
fixedH=[5 10 20];validX=all(isfinite(D.X),2);n=numel(D.Dates);
configs=struct('Lambda',.1,'Leaf',25,'Splits',16,'Trees',100,'Rate',.03);
params=cell(numel(c.models),numel(fixedH));
for hidx=1:numel(fixedH)
 h=fixedH(hidx);y=D.Y(:,h);
 for mo=1:numel(c.models)
  candidates=configs;
  if ismember(c.models{mo},{'Ridge','ElasticNet'}),candidates=repmat(configs,1,3);
   candidates(1).Lambda=.01;candidates(2).Lambda=.1;candidates(3).Lambda=1;
  elseif ismember(c.models{mo},{'Bag','Boost'}),candidates=repmat(configs,1,2);candidates(2).Leaf=10;candidates(2).Rate=.1;end
  losses=nan(numel(candidates),1);
  % Inner walk-forward tuning uses 2018 origins only, with outcome availability.
  folds=find(year(D.Dates)==2018 & month(D.Dates)>=4 & validX & isfinite(y));folds=folds(1:20:end);
  for p=1:numel(candidates)
   loss=[];
   for d=folds'
    tr=validX&isfinite(y)&D.End(:,h)<=D.Dates(d)+minutes(c.cutoff);
    if sum(tr)<c.minimumTraining,continue;end
    md=fin.model('fit',c.models{mo},D.X(tr,:),y(tr),candidates(p));v=fin.model('predict',md,D.X(d,:));loss(end+1)=log(v)+y(d)/v; %#ok<AGROW>
   end
   if ~isempty(loss),losses(p)=mean(loss);end
  end
  [~,best]=min(losses);if all(~isfinite(losses)),best=1;end
  params{mo,hidx}=candidates(best);
  F.Tuning=[F.Tuning;table(string(c.models{mo}),h,best,min(losses),'VariableNames',{'Model','Horizon','Configuration','InnerQLIKE'})]; %#ok<AGROW>
 end
 models=cell(numel(c.models),1);last=-Inf;
 for d=1:n
  if D.Dates(d)<c.calibrationStart||~validX(d)||~isfinite(y(d)),continue;end
  tr=validX&isfinite(y)&D.End(:,h)<=D.Dates(d)+minutes(c.cutoff);
  if sum(tr)<c.minimumTraining,continue;end
  if d-last>=c.refitEvery
   for mo=1:numel(c.models),models{mo}=fin.model('fit',c.models{mo},D.X(tr,:),y(tr),params{mo,hidx});end
   last=d;
  end
  for mo=1:numel(c.models)
   pred=fin.model('predict',models{mo},D.X(d,:));part="calibration";if D.Dates(d)>=c.testStart,part="final";end
   F.Rows=[F.Rows;table(d,D.Dates(d),h,string(c.models{mo}),pred,y(d),log(pred)+y(d)/pred, ...
    (pred-y(d))^2,abs(pred-y(d)),part,max(D.End(tr,h)), ...
    'VariableNames',{'DayIndex','OriginDate','Horizon','Model','Forecast','Outcome','QLIKE','SquaredError','AbsoluteError','Partition','LastTrainingTargetEnd'})]; %#ok<AGROW>
  end
 end
 fprintf('Forecast comparison finished for horizon %d sessions.\n',h);
end
% Exact listed-expiry forecast: always HAR so interval model matches the point.
if ~isempty(M)
 primary=M(M.AgeLimit==c.primaryAge & M.ClockShift==c.optionLabelShift & M.Status=="ok",:);
 for j=1:height(primary)
  d=primary.DayIndex(j);terminal=dateshift(primary.Expiry(j),'start','day');e=find(D.Dates==terminal,1);if isempty(e),continue;end
  h=e-d;if h<1||h>size(D.Y,2)||~validX(d)||~isfinite(D.Y(d,h)),continue;end
  tr=validX&isfinite(D.Y(:,h))&D.End(:,h)<=primary.Origin(j);if sum(tr)<c.minimumTraining,continue;end
  md=fin.model('fit','HAR',D.X(tr,:),D.Y(tr,h),configs);pred=fin.model('predict',md,D.X(d,:));
  row=table(primary.Origin(j),primary.Expiry(j),d,h,pred,D.Y(d,h),sum(tr), ...
   max(D.End(tr,h)),'VariableNames',{'Origin','Expiry','DayIndex','Horizon','PhysicalMean','Realised','TrainingN','LastTrainingTargetEnd'});row.IsStress=primary.DTE(j)<c.minDTE;F.Primary=[F.Primary;row]; %#ok<AGROW>
 end
end
if ~isempty(F.Rows)
 assert(all(F.Rows.LastTrainingTargetEnd<=F.Rows.OriginDate+minutes(c.cutoff)),'Finance:Leakage','Training label leakage detected.');
 keys=unique(F.Rows(:,{'Partition','Model','Horizon'}));
 for j=1:height(keys)
  t=F.Rows(F.Rows.Partition==keys.Partition(j)&F.Rows.Model==keys.Model(j)&F.Rows.Horizon==keys.Horizon(j),:);
  baseline=F.Rows(F.Rows.Partition==keys.Partition(j)&F.Rows.Model=="Mean22"&F.Rows.Horizon==keys.Horizon(j),:);
  [~,ii,jj]=intersect(t.OriginDate,baseline.OriginDate);r2=NaN;if ~isempty(ii),r2=1-sum(t.SquaredError(ii))/max(sum(baseline.SquaredError(jj)),eps);end
  slope=NaN;intercept=NaN;if height(t)>2&&std(t.Forecast)>0,p=polyfit(t.Forecast,t.Outcome,1);slope=p(1);intercept=p(2);end
  F.Metrics=[F.Metrics;[keys(j,:) table(height(t),mean(t.QLIKE),sqrt(mean(t.SquaredError)),mean(t.AbsoluteError),mean(t.Forecast-t.Outcome),r2,slope,intercept, ...
   'VariableNames',{'N','QLIKE','RMSE','MAE','Bias','R2OutOfSample','CalibrationSlope','CalibrationIntercept'})]]; %#ok<AGROW>
 end
end
% Grouped omission ablations on calibration only, never used to modify final fits.
h=20;y=D.Y(:,h);split=D.Dates<c.calibrationStart & validX & isfinite(y)&D.End(:,h)<c.calibrationStart;
te=D.Dates>=c.calibrationStart&D.Dates<c.testStart&validX&isfinite(y);
if sum(split)>=c.minimumTraining&&any(te)
 groups={[1 2 3],4,5,[6 7]};labels=["HAR history","Current prefix","Overnight","Return and dispersion"];
 md=fin.model('fit','Ridge',D.X(split,:),y(split),configs);v=fin.model('predict',md,D.X(te,:));base=mean(log(v)+y(te)./v);
 for j=1:numel(groups)
  keep=setdiff(1:8,groups{j});m=fin.model('fit','Ridge',D.X(split,keep),y(split),configs);v=fin.model('predict',m,D.X(te,keep));
  F.Importance=[F.Importance;table(labels(j),mean(log(v)+y(te)./v)-base,'VariableNames',{'OmittedGroup','DeltaQLIKE'})]; %#ok<AGROW>
 end
end
end
