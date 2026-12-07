function D=targets(spot,c)
% Ledger construction prevents missing intervals from becoming zero variance.
cache=fullfile(c.paths.cache,['targets_' c.signature '.mat']);
if c.resume&&isfile(cache),L=load(cache);D=L.D;return;end
spot.Time=spot.Time+minutes(c.spotLabelShift);mins=hour(spot.Time)*60+minute(spot.Time);
spot=spot(mins>=c.open & mins<=c.close & spot.Close>0,:);
[dates,holidays,calendarSource]=fin.calendar();n=numel(dates);nf=numel(c.frequencies);
expected=ismember(dateshift(spot.Time,'start','day'),dates);spot=spot(expected,:);
D=struct('Dates',dates,'RV',nan(n,nf),'Intraday',nan(n,nf),'Overnight',nan(n,1), ...
 'Prefix',nan(n,nf),'Remainder',nan(n,nf),'Close',nan(n,1),'Open',nan(n,1),'DailyReturn',nan(n,1),'Coverage',nan(n,nf));
for d=1:n
 t=spot(dateshift(spot.Time,'start','day')==dates(d),:);tm=hour(t.Time)*60+minute(t.Time);
 [tm,ia]=unique(tm);t=t(ia,:);if isempty(t),continue;end
 % The opening OHLC observation must correspond to the first source candle.
 [gap,j]=min(abs(tm-(c.open+1)));if gap<=1,D.Open(d)=t.Open(j);end
 [age,j]=min(abs(tm-c.close));if age<=c.indexAge && tm(j)<=c.close,D.Close(d)=t.Close(j);end
 if d>1 && isfinite(D.Close(d-1)) && isfinite(D.Open(d))
  % A missing weekday is not silently labelled a holiday. Session evidence is recorded.
  D.Overnight(d)=log(D.Open(d)/D.Close(d-1))^2;
  D.DailyReturn(d)=log(D.Close(d)/D.Close(d-1));
 end
 for f=1:nf
  step=c.frequencies(f);grid=c.open:step:c.close;grid=unique([grid c.cutoff c.close]);
  prices=nan(size(grid));prices(1)=D.Open(d);
  for g=2:numel(grid)
   k=find(tm<=grid(g)&tm>=grid(g)-c.indexAge,1,'last');if ~isempty(k),prices(g)=t.Close(k);end
  end
  r=diff(log(prices));D.Coverage(d,f)=mean(isfinite(r));
  left=grid(1:end-1);right=grid(2:end);before=right<=c.cutoff;after=left>=c.cutoff;
  if all(isfinite(r(before))),D.Prefix(d,f)=sum(r(before).^2);end
  if all(isfinite(r(after))),D.Remainder(d,f)=sum(r(after).^2);end
  if all(isfinite(r))
   D.Intraday(d,f)=sum(r.^2);
   if isfinite(D.Overnight(d)),D.RV(d,f)=D.Intraday(d,f)+D.Overnight(d);end
  end
 end
end
D.Frequency=c.frequencies;D.primary=find(c.frequencies==5);hmax=28;
D.Y=nan(n,hmax);D.End=NaT(n,hmax);D.X=nan(n,8);
v=D.RV(:,D.primary);
for d=23:n
 past=v(d-22:d-1);
 if all(isfinite(past))&&isfinite(D.Prefix(d,D.primary))&&isfinite(D.Overnight(d))
  D.X(d,:)=[log(max(v(d-1),c.numericFloor)),log(max(mean(past(end-4:end)),c.numericFloor)), ...
   log(max(mean(past),c.numericFloor)),log(max(D.Prefix(d,D.primary),c.numericFloor)), ...
   log(max(D.Overnight(d),c.numericFloor)),min(D.DailyReturn(d-1),0), ...
   log(max(std(past),c.numericFloor)),1];
 end
 for h=1:min(hmax,n-d)
  future=v(d+1:d+h);D.End(d,h)=dates(d+h)+minutes(c.close);
  if all(isfinite(future))&&isfinite(D.Remainder(d,D.primary))
   D.Y(d,h)=D.Remainder(d,D.primary)+sum(future);
  end
 end
end
D.FeatureNames={'LogRV1','LogRV5','LogRV22','LogPrefix','LogOvernight','NegativeReturn','LogRVDispersion','Intercept'};
T=table(dates,[nan;days(diff(dates))],D.Coverage(:,D.primary),D.RV(:,D.primary), ...
 'VariableNames',{'Date','GapCalendarDays','FiveMinuteCoverage','FiveMinuteRV'});
writetable(T,fullfile(c.paths.metadata,'session_coverage_and_gaps.csv'));
% Missing-session evidence: do not claim all absent weekdays are exchange holidays.
D.calendarVerified=true;D.CalendarSource=calendarSource;D.Holidays=holidays;save(cache,'D','-v7.3');
end
