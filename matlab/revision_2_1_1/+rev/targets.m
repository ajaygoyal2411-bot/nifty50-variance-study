function D=targets(spot,base,c)
% Same calendar and horizon endpoint definitions as baseline; different payoff.
spot.Time=spot.Time+minutes(c.spotLabelShift);dates=base.Dates;n=numel(dates);nf=numel(c.frequencies);
D=base;fields={'RV','Intraday','Prefix','Remainder','Coverage'};
for j=1:numel(fields),D.(fields{j})=nan(n,nf);end
D.Open=nan(n,1);D.Close=D.Open;D.Overnight=D.Open;D.DailyReturn=D.Open;
status=strings(n,1);coarse=zeros(n,1);event=false(n,1);sourcegap=nan(n,1);
day=dateshift(spot.Time,'start','day');
for d=1:n
 t=spot(day==dates(d),:);ev=c.events(c.events.Date==dates(d),:);z=rev.session(t,c,ev);
 D.Open(d)=z.Open;D.Close(d)=z.Close;D.Prefix(d,:)=z.Prefix;D.Remainder(d,:)=z.Remainder;D.Intraday(d,:)=z.Intraday;D.Coverage(d,:)=z.Coverage;
 status(d)=z.Status;coarse(d)=z.CoarseIntervals;event(d)=z.EventBridge;sourcegap(d)=z.MaxOrdinarySourceGap;
 if d>1&&isfinite(D.Close(d-1))&&isfinite(D.Open(d))
  D.Overnight(d)=log(D.Open(d)/D.Close(d-1))^2;D.DailyReturn(d)=log(D.Close(d)/D.Close(d-1));D.RV(d,:)=D.Intraday(d,:)+D.Overnight(d);
 end
end
D.X=fin.model('design',D.RV(:,D.primary),D.Prefix(:,D.primary),D.Overnight,D.DailyReturn);
hmax=size(base.Y,2);D.Y=nan(n,hmax);D.End=NaT(n,hmax);v=D.RV(:,D.primary);
for d=1:n
 for h=1:min(hmax,n-d)
  D.End(d,h)=dates(d+h)+minutes(c.close);future=v(d+1:d+h);
  if all(isfinite(future))&&isfinite(D.Remainder(d,D.primary)),D.Y(d,h)=D.Remainder(d,D.primary)+sum(future);end
 end
end
D.PayoffDefinition="observed-price sampled variance with declared coarsening and event bridges";
D.Audit=table(dates,status,coarse,event,sourcegap,D.RV(:,D.primary),base.RV(:,base.primary), ...
 'VariableNames',{'Date','Status','OrdinaryCoarseIntervals','EventBridge','MaxOrdinarySourceGap','RevisedRV','StrictRV'});
end
