function spot=validate_spot(spot)
required={'Time','Open','High','Low','Close'};
assert(istable(spot)&&all(ismember(required,spot.Properties.VariableNames)),'Finance:SpotSchema','Spot table requires Time, Open, High, Low, Close.');
assert(isdatetime(spot.Time)&&~any(isnat(spot.Time)),'Finance:SpotTime','Invalid spot timestamps.');
price=spot{:,required(2:end)};
assert(all(isfinite(price),'all')&&all(price>0,'all'),'Finance:SpotPrices','Nonpositive or nonfinite spot prices.');
spot=sortrows(spot,'Time');[gr,~]=findgroups(spot.Time);count=accumarray(gr,1);
for group=find(count>1)'
 q=spot{gr==group,required(2:end)};
 assert(all(abs(q-q(1,:))<1e-10,'all'),'Finance:SpotConflict','Conflicting spot timestamp; no automatic price choice is allowed.');
end
[~,ix]=unique(spot.Time);spot=spot(ix,:);
end
