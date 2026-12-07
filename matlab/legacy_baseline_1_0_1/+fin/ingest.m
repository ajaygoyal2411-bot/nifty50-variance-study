function varargout=ingest(action,c,varargin)
switch action
 case 'selftest'
  td=tempname;mkdir(td);cl=onCleanup(@()rmdir(td,'s')); %#ok<NASGU>
  p=fullfile(td,'test.csv');fid=fopen(p,'w');fprintf(fid,'CE 8250,2017/01/02,09:16,1,2,1,2,75\n');fclose(fid);
  [tt,flag]=readbars(p);assert(height(tt)==1&&tt.Close==2&&flag=="ok");
  [k,kind,ex,~]=identity('NIFTY25Jun209600PE','x');assert(k==9600&&kind=="PE"&&ex==datetime(2020,6,25));
  [k,kind,~,~]=identity('CE 8250','x');assert(k==8250&&kind=="CE");
  z=fullfile(td,'a.zip');zip(z,p);extractzip(z,fullfile(td,'unzipped'),0,c);
  assert(isfile(fullfile(td,'unzipped','.extracted_ok')));varargout={true};
 case 'extract'
  z=dir(fullfile(c.root,'*.zip')); zn=lower(string({z.name}));
  oi=find(contains(zn,'option') & ~contains(zn,'spot')); si=find(contains(zn,'spot') & contains(zn,'future'));
  assert(numel(oi)==1 && numel(si)==1,'Finance:Archives','Keep exactly one Nifty Options ZIP and one Nifty spot/futures ZIP in the root folder.');
  selected=z([oi si]); expected={'717d15361af52d1d654b4909d998967e','240aecc77a7275ec2f05a092b976bf91'};
  manifest=table; c.inputHashes=cell(2,1);
  for i=1:2
   p=fullfile(selected(i).folder,selected(i).name);h=fin.util('hashfile',p,'MD5');
   assert(strcmp(h,expected{i}),'Finance:ArchiveIdentity','Archive checksum differs from the selected Zenodo version: %s',p);
   c.inputHashes{i}=fin.util('hashfile',p,'SHA-256');dst=fullfile(c.paths.extracted,sprintf('archive_%d',i));
   extractzip(p,dst,0,c); f=[dir(fullfile(dst,'**','*.csv'));dir(fullfile(dst,'**','*.txt'))];
   T=table(string(fullfile({f.folder},{f.name})).',repmat(i,numel(f),1),[f.bytes].','VariableNames',{'Path','Archive','Bytes'});manifest=[manifest;T]; %#ok<AGROW>
  end
  writetable(manifest,fullfile(c.paths.metadata,'file_manifest.csv'));varargout={c,manifest};
 case 'import'
  manifest=varargin{1};cache=fullfile(c.paths.cache,['import_' c.signature '.mat']);
  if c.resume && isfile(cache),L=load(cache);varargout={L.spot,L.files,L.expiry,L.quality};return;end
  spot=table;sf=manifest(manifest.Archive==2,:);
  for i=1:height(sf)
   [~,nm]=fileparts(sf.Path(i));if ~strcmpi(nm,'NIFTY'),continue;end
   [t,q]=readbars(sf.Path(i)); %#ok<ASGLU>
   t=t(q=="ok",:);spot=[spot;t]; %#ok<AGROW>
  end
  assert(~isempty(spot),'Finance:Spot','No readable spot records.');spot=sortrows(spot,'Time');
  [~,ix]=unique(spot.Time,'stable');spot=spot(ix,:);
  f=manifest(manifest.Archive==1,:);files=table; expRows=table;
  fprintf('Indexing %d option text files ...\n',height(f));
  for i=1:height(f)
   [~,nm,ext]=fileparts(f.Path(i));[strike,kind,ex,evidence]=identity(nm,char(f.Path(i)));
   [groupYear,groupMonth]=foldermonth(char(f.Path(i)));
   row=table(f.Path(i),string(nm),string(ext),strike,string(kind),ex,string(evidence),groupYear,groupMonth, ...
    'VariableNames',{'Path','Symbol','Extension','Strike','Kind','Expiry','Evidence','YearLabel','MonthLabel'});
   files=[files;row]; %#ok<AGROW>
  end
  % Resolve missing expiries from official bhavcopy contract metadata only.
  groups=unique(files(:,{'YearLabel','MonthLabel'}));
  for g=1:height(groups)
   mask=files.YearLabel==groups.YearLabel(g)&files.MonthLabel==groups.MonthLabel(g);
   e=unique(files.Expiry(mask&~isnat(files.Expiry)));
   if isempty(e)&&c.autoExpiryMetadata
    [ed,ev]=officialexpiry(groups.YearLabel(g),groups.MonthLabel(g),spot,c);
    if ~isnat(ed),files.Expiry(mask)=ed;files.Evidence(mask)=ev;end
   end
  end
  % Optional independently verified overrides; never infer from last trade.
  override=fullfile(c.paths.metadata,'expiry_overrides.csv');
  if isfile(override)
   V=readtable(override,'TextType','string');required={'Year','Month','Expiry','Evidence'};
   assert(all(ismember(required,V.Properties.VariableNames)),'Finance:ExpiryMap','Override columns: Year, Month, Expiry, Evidence.');
   for g=1:height(V)
    ed=datetime(V.Expiry(g),'InputFormat','yyyy-MM-dd');assert(strlength(V.Evidence(g))>5);
    mask=files.YearLabel==V.Year(g)&files.MonthLabel==V.Month(g);
    files.Expiry(mask)=ed;files.Evidence(mask)=V.Evidence(g);
   end
  end
  files.Key=string(files.Expiry,'yyyy-MM-dd')+"_"+string(files.Strike)+"_"+files.Kind;
  files.Canonical=false(height(files),1);files.DuplicateStatus=repmat("unresolved_expiry",height(files),1);
  good=~isnat(files.Expiry)&isfinite(files.Strike)&files.Strike>0&ismember(files.Kind,["CE","PE"]);
  keys=unique(files.Key(good)); quality=table;
  for k=1:numel(keys)
   idx=find(files.Key==keys(k)&good);[~,o]=sort(files.Extension(idx));idx=idx(o); % .csv precedes .txt
   base=readbars(files.Path(idx(1))); files.Canonical(idx(1))=true;files.DuplicateStatus(idx(1))="canonical";
   for j=2:numel(idx)
    other=readbars(files.Path(idx(j)));
    same=isequaln(base(:,2:end),other(:,2:end));
    if same,files.DuplicateStatus(idx(j))="equivalent_copy";
    else
     files.DuplicateStatus(idx(j))="conflicting_copy";
     files.Canonical(idx)=false;files.DuplicateStatus(idx)="conflict_quarantined";
    end
   end
  end
  expiry=unique(files(:,{'YearLabel','MonthLabel','Expiry','Evidence'}));
  expiry.Verified=~isnat(expiry.Expiry);expiry=sortrows(expiry,{'YearLabel','MonthLabel'});
  writetable(expiry,fullfile(c.paths.metadata,'expiry_map.csv'));
  writetable(files,fullfile(c.paths.metadata,'canonical_contract_manifest.csv'));
  save(cache,'spot','files','expiry','quality','-v7.3');varargout={spot,files,expiry,quality};
 case 'panels'
  files=varargin{1};D=varargin{3};cache=fullfile(c.paths.cache,['panels_' c.signature '.mat']);
  if c.resume&&isfile(cache),L=load(cache);varargout={L.P,L.contracts};return;end
  P=table; contracts=table; keep=find(files.Canonical);audit=table;
  for j=1:numel(keep)
   k=keep(j);[t,flags]=readbars(files.Path(k));t.Time=t.Time+minutes(c.optionLabelShift);
   day=dateshift(t.Time,'start','day'); mins=hour(t.Time)*60+minute(t.Time);
   bad=flags~="ok" | mins<c.open | mins>c.close | day>files.Expiry(k);
   audit=[audit;table(files.Key(k),height(t),sum(bad),sum(flags~="ok"),'VariableNames',{'Contract','RawRows','ExcludedRows','InvalidOHLC'})]; %#ok<AGROW>
   t=t(~bad,:);day=day(~bad);mins=mins(~bad);
   [~,uniqueIx]=unique(t.Time,'stable');t=t(uniqueIx,:);day=day(uniqueIx);mins=mins(uniqueIx);
   di=days(files.Expiry(k)-day);
   use=di>=c.stressDTE(1)&di<=c.maxDTE&mins<=c.cutoff&mins>=c.cutoff-max(c.barAges)-max(c.timingShifts)-6;
   t=t(use,:);day=day(use);mins=mins(use);
   for a=c.barAges
    for shift=c.timingShifts
     % Nominal end convention plus alternate shift. Never select future data.
     lags=0;if a==c.primaryAge&&shift==c.optionLabelShift,lags=[0 1 3 5];end
     for lag=lags
     mm=mins+(shift-c.optionLabelShift); eligible=mm<=c.cutoff-lag & mm>=c.cutoff-lag-a;
     rows=find(eligible);if isempty(rows),continue;end
     [~,last]=unique(day(rows),'last');rows=rows(last);
     n=numel(rows);T=table(day(rows)+minutes(c.cutoff),repmat(files.Expiry(k)+minutes(c.close),n,1), ...
      repmat(files.Strike(k),n,1),repmat(files.Kind(k),n,1),t.Close(rows),c.cutoff-mm(rows), ...
      repmat(a,n,1),repmat(shift,n,1),repmat(files.Key(k),n,1), ...
      'VariableNames',{'Origin','Expiry','Strike','Kind','Price','BarAge','AgeLimit','ClockShift','ContractID'});
     T.Lag=repmat(lag,n,1);P=[P;T]; %#ok<AGROW>
     end
    end
   end
   contracts=[contracts;files(k,:)]; %#ok<AGROW>
   if mod(j,100)==0,fprintf('Imported %d/%d canonical option files\n',j,numel(keep));end
  end
  if ~isempty(P)
   P.Day=dateshift(P.Origin,'start','day');P.DTE=days(dateshift(P.Expiry,'start','day')-P.Day);
   [present,ix]=ismember(P.Day,D.Dates);P.DayIndex=ix;P=P(present,:);P=sortrows(P,{'Origin','Expiry','Strike'});
  end
  writetable(audit,fullfile(c.paths.metadata,'option_row_quality.csv'));save(cache,'P','contracts','-v7.3');varargout={P,contracts};
 otherwise,error('Unknown ingest action.');
end
end

function extractzip(src,dst,depth,c)
assert(depth<=c.maxExtractionDepth,'Finance:ZIP','Excessive archive nesting.');
marker=fullfile(dst,'.extracted_ok');if isfile(marker),return;end
if ~isfolder(dst),mkdir(dst);end
zf=java.util.zip.ZipFile(java.io.File(src));cl=onCleanup(@()zf.close()); %#ok<NASGU>
en=zf.entries();bytes=0;
while en.hasMoreElements()
 e=en.nextElement();n=strrep(char(e.getName()),'\','/');
 assert(isempty(regexp(n,'(^|/)\.\.(/|$)|^/|^[A-Za-z]:','once')),'Finance:ZIPPath','Unsafe ZIP member.');
 bytes=bytes+max(0,double(e.getSize()));
end
assert(bytes<c.maxUncompressedGB*1e9,'Finance:ZIPSize','Archive exceeds extraction budget.');
unzip(src,dst);zz=dir(fullfile(dst,'**','*.zip'));
for j=1:numel(zz),p=fullfile(zz(j).folder,zz(j).name);extractzip(p,[p '_contents'],depth+1,c);end
fid=fopen(marker,'w');fprintf(fid,'complete\n');fclose(fid);
end

function [T,flags]=readbars(path)
fid=fopen(path,'r');assert(fid>=0,'Cannot read %s',path);ln=fgetl(fid);fclose(fid);
n=numel(strsplit(ln,','));assert(ismember(n,[8 9]),'Finance:Schema','Unexpected %d fields: %s',n,path);
opts=delimitedTextImportOptions('NumVariables',n,'Delimiter',',');opts.DataLines=[1 Inf];
opts.VariableNames=cellstr("V"+(1:n));opts.VariableTypes=[{'string','string','string'},repmat({'double'},1,n-3)];
raw=readtable(path,opts);tm=datetime(raw.V2+" "+raw.V3,'InputFormat','yyyy/MM/dd HH:mm');
aux=nan(height(raw),1);if n==9,aux=raw.V9;end
T=table(raw.V1,tm,raw.V4,raw.V5,raw.V6,raw.V7,raw.V8,aux, ...
 'VariableNames',{'Symbol','Time','Open','High','Low','Close','RawActivity','RawAuxiliary'});
flags=repmat("ok",height(T),1);
bad=any(~isfinite(T{:,{'Open','High','Low','Close'}}),2)|isnat(tm)|T.Low<0|T.High<max(T.Open,T.Close)-1e-8|T.Low>min(T.Open,T.Close)+1e-8;
flags(bad)="invalid_price_or_time";
[gr,~]=findgroups(tm);counts=accumarray(gr(~isnan(gr)),1);dup=find(counts>1);
for d=dup'
 ii=find(gr==d);a=T{ii,{'Open','High','Low','Close'}};
 if any(any(abs(a-a(1,:))>1e-10)),flags(ii)="conflicting_same_timestamp";end
end
end

function [strike,kind,ex,evidence]=identity(nm,path)
s=upper(regexprep(nm,'\s',''));ex=NaT;evidence="";strike=nan;kind="";
t=regexp(s,'^NIFTY(\d{2})([A-Z]{3})(\d{2})(\d+)(CE|PE)$','tokens','once');
if ~isempty(t)
 ex=datetime([t{1} t{2} t{3}],'InputFormat','ddMMMyy','Locale','en_US');strike=str2double(t{4});kind=string(t{5});evidence="dated_symbol";return;
end
t=regexp(s,'(?:NIFTY)?(\d+)(CE|PE)$','tokens','once');
if isempty(t),t=regexp(s,'^(CE|PE)(\d+)$','tokens','once');if ~isempty(t),t=t([2 1]);end,end
if ~isempty(t),strike=str2double(t{1});kind=string(t{2});end
if contains(lower(path),'expiry')
 tt=regexp(path,'(\d{2})-(\d{2})-(\d{2,4})','tokens');
 if ~isempty(tt),t=tt{end};fmt='dd-MM-yy';if numel(t{3})==4,fmt='dd-MM-yyyy';end
  ex=datetime(strjoin(t,'-'),'InputFormat',fmt);evidence="explicit_expiry_folder";
 end
end
end

function [y,m]=foldermonth(p)
t=regexp(p,'NiftyOptions[ _]*(20\d{2})','tokens','once');y=nan;if ~isempty(t),y=str2double(t{1});end
names={'January','February','March','April','May','June','July','August','September','October','November','December'};m=nan;
for k=1:12,if contains(lower(p),lower(names{k})),m=k;break;end,end
end

function [ed,evidence]=officialexpiry(y,m,spot,c)
ed=NaT;evidence="unresolved";if ~isfinite(y)||~isfinite(m),return;end
% Offline metadata fallback is based on the documented historical monthly rule,
% not on the final traded observation. Official bhavcopy optionally corroborates it.
[~,holidays]=fin.calendar();last=datetime(y,m,1)+calmonths(1)-days(1);candidate=last-days(mod(weekday(last)-5,7));
while ismember(candidate,holidays)||ismember(weekday(candidate),[1 7]),candidate=candidate-days(1);end
ed=candidate;evidence="historical_last_Thursday_rule_plus_NSE_calendar";
file=fullfile(c.paths.metadata,sprintf('official_expiry_%d_%02d.mat',y,m));
if isfile(file),L=load(file);ed=L.ed;evidence=L.evidence;return;end
sd=unique(dateshift(spot.Time,'start','day'));sd=sd(year(sd)==y&month(sd)==m&day(sd)>=10&day(sd)<=20);
if isempty(sd),return;end
d=sd(1);url=['https://nsearchives.nseindia.com/content/historical/DERIVATIVES/' datestr(d,'yyyy') '/' upper(datestr(d,'mmm')) '/fo' upper(datestr(d,'ddmmmyyyy')) 'bhav.csv.zip'];
try
 z=fullfile(c.paths.metadata,sprintf('expiry_source_%d_%02d.zip',y,m));
 websave(z,url,weboptions('Timeout',20));dest=[z '_contents'];unzip(z,dest);ff=dir(fullfile(dest,'*.csv'));
 T=readtable(fullfile(ff(1).folder,ff(1).name),'TextType','string');
 e=datetime(T.EXPIRY_DT,'InputFormat','dd-MMM-yyyy','Locale','en_US');
 e=unique(e(T.SYMBOL=="NIFTY"&year(e)==y&month(e)==m));
 % Monthly contract is the latest listed expiry in that calendar month.
 if ~isempty(e),ed=max(e);evidence=string(url);save(file,'ed','evidence');end
catch ME
 fprintf('Using sourced historical expiry rule for %d-%02d; online corroboration unavailable (%s).\n',y,m,ME.identifier);
end
end
