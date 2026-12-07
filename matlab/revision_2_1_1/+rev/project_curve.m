function [v,repair,info]=project_curve(raw,K,F,B)
% Euclidean projection onto call-price no-arbitrage constraints.
% If raw is feasible to arithmetic roundoff, zero correction is optimal.
raw=raw(:);K=K(:);n=numel(K);scale=B*F;rn=raw/scale;k=K/F;
assert(n>=3&&all(diff(k)>0)&&all(isfinite(rn))&&scale>0,'Finance:QPInputs','Invalid curve projection inputs.');
dk=diff(k);D=sparse((1:n-1)',(1:n-1)',-1./dk,n-1,n)+sparse((1:n-1)',(2:n)',1./dk,n-1,n);
A=[D;-D;D(1:end-1,:)-D(2:end,:)];b=[zeros(n-1,1);ones(n-1,1);zeros(n-2,1)];
lb=max(1-k,0);ub=ones(n,1);
rawViolation=max([0;A*rn-b;lb-rn;rn-ub]);
% Bound the arithmetic error in a matrix-vector constraint evaluation.
roundoff=64*eps(max(1,norm(A,Inf)*norm(rn,Inf)+norm(b,Inf)));
info=struct('Method',"already_feasible",'RawViolation',rawViolation,'RoundoffTolerance',roundoff, ...
 'Violation',rawViolation,'Stationarity',0,'Complementarity',0,'ExitFlag',1);
if rawViolation<=roundoff
 v=raw;repair=0;return;
end
% Solve for the correction, not two large cancelling objective terms.
% min ||delta||^2, A*delta <= b-A*rn, lb-rn <= delta <= ub-rn.
f=zeros(n,1);lower=lb-rn;upper=ub-rn;rhs=b-A*rn;x0=lb-rn;
opt=optimoptions('quadprog','Algorithm','active-set','Display','off', ...
 'ConstraintTolerance',1e-10,'OptimalityTolerance',1e-12,'MaxIterations',max(2000,20*n));
[delta,~,ef,output,lambda]=quadprog(2*eye(n),f,full(A),rhs,[],[],lower,upper,x0,opt);
assert(ef>0&&~isempty(delta),'Finance:QP','Call projection failed: %s',output.message);
u=rn+delta;violation=max([0;A*u-b;lb-u;u-ub]);
stationarity=norm(2*delta+A'*lambda.ineqlin-lambda.lower+lambda.upper,Inf);
complementarity=max(abs([lambda.ineqlin.*(A*delta-rhs);lambda.lower.*(delta-lower);lambda.upper.*(upper-delta)]));
assert(violation<=1e-8,'Finance:QPResidual','Projection constraint residual %.4g.',violation);
assert(stationarity<=1e-7*(1+norm(delta,Inf))&&complementarity<=1e-8*(1+norm(delta,Inf)), ...
 'Finance:QPKKT','Projection KKT residuals too large: stationarity %.4g, complementarity %.4g.',stationarity,complementarity);
v=u*scale;repair=sqrt(mean((v-raw).^2));info.Method="active_set_correction";info.Violation=violation;
info.Stationarity=stationarity;info.Complementarity=complementarity;info.ExitFlag=ef;
end
