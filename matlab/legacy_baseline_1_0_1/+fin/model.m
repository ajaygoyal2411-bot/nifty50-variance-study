function varargout=model(action,varargin)
switch action
 case 'fit'
  name=char(varargin{1});X=varargin{2};y=varargin{3};param=varargin{4};
  m=struct('name',name,'mu',mean(X(:,1:end-1),1),'sd',std(X(:,1:end-1),0,1),'smear',1,'param',param);
  m.sd(m.sd<1e-10)=1;Z=[(X(:,1:end-1)-m.mu)./m.sd ones(size(X,1),1)];ly=log(max(y,1e-12));
  switch name
   case 'Mean22',m.value=mean(y(max(1,end-21):end));
   case 'EWMA'
    w=.97.^(numel(y)-1:-1:0)';m.value=sum(w.*y)/sum(w);
   case {'HAR','Ridge'}
    lam=0;if strcmp(name,'Ridge'),lam=param.Lambda;end
    H=Z'*Z+lam*diag([ones(size(Z,2)-1,1);0]);m.coef=pinv(H)*(Z'*ly);res=ly-Z*m.coef;m.smear=mean(exp(res));
   case 'ElasticNet'
    [b,info]=lasso(Z(:,1:end-1),ly,'Alpha',.5,'Lambda',param.Lambda,'Standardize',false);m.coef=[b(:,1);info.Intercept(1)];m.smear=mean(exp(ly-Z*m.coef));
   case {'Bag','Boost'}
    tr=templateTree('MinLeafSize',param.Leaf,'MaxNumSplits',param.Splits,'NumVariablesToSample',max(1,floor(sqrt(size(Z,2)-1))));
    method='Bag';if strcmp(name,'Boost'),method='LSBoost';end
    if strcmp(name,'Boost')
     m.tree=fitrensemble(Z(:,1:end-1),ly,'Method',method,'Learners',tr,'NumLearningCycles',param.Trees,'LearnRate',param.Rate);
    else,m.tree=fitrensemble(Z(:,1:end-1),ly,'Method',method,'Learners',tr,'NumLearningCycles',param.Trees);end
    m.smear=mean(exp(ly-predict(m.tree,Z(:,1:end-1))));
   otherwise,error('Finance:Model','Unknown model.');
  end
  varargout={m};
 case 'predict'
  m=varargin{1};X=varargin{2};Z=[(X(:,1:end-1)-m.mu)./m.sd ones(size(X,1),1)];
  if isfield(m,'value'),v=repmat(m.value,size(X,1),1);
  elseif isfield(m,'tree'),v=exp(predict(m.tree,Z(:,1:end-1)))*m.smear;
  else,v=exp(Z*m.coef)*m.smear;end
  varargout={max(v,1e-12)};
 case 'bootstrap'
  X=varargin{1};y=varargin{2};x=varargin{3};B=varargin{4};L=varargin{5};seed=varargin{6};
  old=rng;restore=onCleanup(@()rng(old));rng(seed,'twister'); %#ok<NASGU>
  v=nan(B,1);p=struct('Lambda',0);
  for b=1:B,ix=fin.util('block',numel(y),L);m=fin.model('fit','HAR',X(ix,:),y(ix),p);v(b)=fin.model('predict',m,x);end
  varargout={v};
 case 'design'
  rv=varargin{1};prefix=varargin{2};overnight=varargin{3};ret=varargin{4};n=numel(rv);X=nan(n,8);
  for d=23:n
   v=rv(d-22:d-1);if any(~isfinite(v))||~isfinite(prefix(d))||~isfinite(overnight(d)),continue;end
   X(d,:)=[log(max(rv(d-1),1e-12)) log(max(mean(v(end-4:end)),1e-12)) log(max(mean(v),1e-12)) ...
    log(max(prefix(d),1e-12)) log(max(overnight(d),1e-12)) min(ret(d-1),0) log(max(std(v),1e-12)) 1];
  end
  varargout={X};
 otherwise,error('Unknown model action');
end
end
