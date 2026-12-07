function out=util(action,varargin)
switch action
 case 'hashfile'
  md=java.security.MessageDigest.getInstance(varargin{2});
  fid=fopen(varargin{1},'rb'); assert(fid>=0,'Finance:File','Cannot read file.'); cl=onCleanup(@()fclose(fid)); %#ok<NASGU>
  while ~feof(fid),md.update(fread(fid,1048576,'*uint8'));end
  out=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
 case 'hashtext'
  md=java.security.MessageDigest.getInstance('SHA-256'); md.update(uint8(unicode2native(char(varargin{1}),'UTF-8')));
  out=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
 case 'codehash'
  f=dir(fullfile(varargin{1},'**','*.m')); [~,ix]=sort(string(fullfile({f.folder},{f.name})));f=f(ix);s="";
  for i=1:numel(f),s=s+string(f(i).name)+string(fileread(fullfile(f(i).folder,f(i).name)));end
  out=fin.util('hashtext',s);
 case 'json'
  fid=fopen(varargin{1},'w');assert(fid>=0);cl=onCleanup(@()fclose(fid)); %#ok<NASGU>
  fwrite(fid,jsonencode(varargin{2},'PrettyPrint',true),'char');out=[];
 case 'block'
  n=varargin{1};L=varargin{2}; ix=zeros(n,1);p=1;
  while p<=n,s=randi(n);b=mod((s-1)+(0:L-1),n)+1;k=min(L,n-p+1);ix(p:p+k-1)=b(1:k);p=p+k;end
  out=ix;
 case 'decision'
  lo=varargin{1};hi=varargin{2};out=repmat("inconclusive",size(lo));out(lo>0)="positive";out(hi<0)="negative";out(~isfinite(lo)|~isfinite(hi))="unbounded_or_missing";
 case 'normcdf'
  out=.5*erfc(-varargin{1}/sqrt(2));
 otherwise,error('Finance:Action','Unknown util action %s',action);
end
end
