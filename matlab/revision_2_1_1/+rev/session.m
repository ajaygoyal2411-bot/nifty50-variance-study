function z=session(t,c,events)
% Observed-price sampled payoff. No synthetic candles or forward-filled prices.
% Missing ordinary endpoints may be omitted only within declared coarse gaps.
z=struct('Open',NaN,'Close',NaN,'Prefix',NaN(1,numel(c.frequencies)), ...
 'Remainder',NaN(1,numel(c.frequencies)),'Intraday',NaN(1,numel(c.frequencies)), ...
 'Coverage',NaN(1,numel(c.frequencies)),'Status',"no_data",'CoarseIntervals',0, ...
 'EventBridge',false,'MaxOrdinarySourceGap',NaN);
if isempty(t),return;end
[~,ix]=unique(t.Time);t=t(ix,:);tm=hour(t.Time)*60+minute(t.Time);keep=tm>=c.open&tm<=c.close&t.Close>0;
t=t(keep,:);tm=tm(keep);if isempty(t),return;end
[gap,j]=min(abs(tm-(c.open+1)));if gap<=1,z.Open=t.Open(j);end
j=find(tm<=c.close&tm>=c.close-c.indexAge,1,'last');if ~isempty(j),z.Close=t.Close(j);end
if ~isfinite(z.Open),z.Status="opening_missing";return;end
% Discard indicative/auction-interior observations; keep source boundary anchors.
anchors=[];eventLeft=[];eventRight=[];
for e=1:height(events)
 a=events.StartMinute(e)+c.eventWindowShift;b=events.EndMinute(e)+c.eventWindowShift;
 il=find(tm<=a,1,'last');ir=find(tm>=b,1,'first');
 if isempty(il)||isempty(ir)||a-tm(il)>2||tm(ir)-b>2,z.Status="event_anchor_missing";return;end
 anchors=[anchors;il;ir];eventLeft(end+1)=tm(il);eventRight(end+1)=tm(ir); %#ok<AGROW>
end
ok=true(size(tm));for e=1:numel(eventLeft),ok=ok&~(tm>eventLeft(e)&tm<eventRight(e));end
t=t(ok,:);tm=tm(ok);allowed=false(max(numel(tm)-1,0),1);
for e=1:numel(eventLeft),allowed=allowed|(tm(1:end-1)==eventLeft(e)&tm(2:end)==eventRight(e));end
delta=diff(tm);ordinary=delta(~allowed);if isempty(ordinary),mx=0;else,mx=max(ordinary);end
z.MaxOrdinarySourceGap=mx;z.EventBridge=any(allowed);
badSource=delta>c.ordinaryGapMinutes&~allowed;
for f=1:numel(c.frequencies)
 grid=unique([c.open:c.frequencies(f):c.close c.cutoff c.close]);gp=nan(size(grid));gp(1)=z.Open;sourceTime=nan(size(grid));sourceTime(1)=c.open;
 for g=2:numel(grid)
  if any(grid(g)>eventLeft&grid(g)<eventRight),continue;end
  k=find(tm<=grid(g)&tm>=grid(g)-c.indexAge,1,'last');if ~isempty(k),gp(g)=t.Close(k);sourceTime(g)=tm(k);end
 end
 z.Coverage(f)=mean(isfinite(gp));
 % Every retained endpoint is observed; add event anchors and the cutoff.
 times=grid(isfinite(gp));price=gp(isfinite(gp));observedTime=sourceTime(isfinite(gp));
 for e=1:numel(eventLeft)
  for anchor=[eventLeft(e) eventRight(e)]
   k=find(tm==anchor,1);times(end+1)=anchor;price(end+1)=t.Close(k);observedTime(end+1)=anchor; %#ok<AGROW>
  end
 end
 [times,ia]=unique(times);price=price(ia);observedTime=observedTime(ia);
 if ~ismember(c.cutoff,times),continue;end
 d=diff(times);isEvent=false(size(d));for e=1:numel(eventLeft),isEvent=isEvent|(times(1:end-1)==eventLeft(e)&times(2:end)==eventRight(e));end
 badPath=diff(observedTime)>max(c.maxPathBridge,c.frequencies(f)+c.indexAge)&~isEvent;
 for j=find(badSource)'
  badPath=badPath|(observedTime(1:end-1)<=tm(j)&observedTime(2:end)>=tm(j+1));
 end
 r=diff(log(price));before=times(2:end)<=c.cutoff;after=times(1:end-1)>=c.cutoff;
 assert(sum(before|after)==numel(r),'Finance:Cutoff','An interval crosses the valuation cutoff.');
 if ~any(badPath(before)),z.Prefix(f)=sum(r(before).^2);end
 if ismember(c.close,times)&&~any(badPath(after)),z.Remainder(f)=sum(r(after).^2);end
 if isfinite(z.Prefix(f))&&isfinite(z.Remainder(f)),z.Intraday(f)=z.Prefix(f)+z.Remainder(f);end
 if c.frequencies(f)==5,z.CoarseIntervals=sum(d>5&~isEvent);end
end
if isfinite(z.Intraday(c.frequencies==5)),z.Status="ok_observed_payoff";
elseif mx>c.ordinaryGapMinutes,z.Status="ordinary_source_gap_too_large";
elseif ~isfinite(z.Close),z.Status="close_missing";
else,z.Status="endpoint_gap_too_large";end
end
