function [lower,gap,certificate]=finite_lower(K,C,F,B)
%FINITE_LOWER Certified feasible lower hedge of f(x)=-2log(x)+2(x-1).
% This is a conservative finite-option benchmark, not an optimal dual bound.
% f(x)=2 int_0^1 (k-x)+/k^2 dk + 2 int_1^Inf (x-k)+/k^2 dk.
% In a put cell [a,b], replace (k-x)+ by (a-x)+.
% In a call cell [a,b], replace (x-k)+ by (x-b)+.
% Both replacements decrease the payoff for EVERY x>0. Omitted tails
% are nonnegative. Integral cell weights are exactly 2*(1/a-1/b).
K=K(:);C=C(:);
assert(numel(K)==numel(C)&&~isempty(K)&&all(isfinite(K))&&all(K>0)&& ...
 all(isfinite(C))&&isscalar(F)&&isfinite(F)&&F>0&&isscalar(B)&&isfinite(B)&&B>0, ...
 'Finance:LowerInputs','Invalid finite-option lower-bound inputs.');
[K,ix]=sort(K);C=C(ix);
assert(all(diff(K)>0),'Finance:LowerStrikes','Strikes must be distinct.');
k=K/F;n=numel(k);wp=zeros(n,1);wc=wp;
left=find(k<1);right=find(k>1);
for j=1:numel(left)
 i=left(j);b=1;if j<numel(left),b=k(left(j+1));end
 wp(i)=2*(1/k(i)-1/b);
end
a=1;
for j=1:numel(right)
 i=right(j);wc(i)=2*(1/a-1/k(i));a=k(i);
end
pn=(C-B*(F-K))/(B*F);cn=C/(B*F);
cost=wp'*pn+wc'*cn;
% Analytic continuous-domain certificate. The hedge slope is constant on
% each strike interval. f'(x)=2-2/x, so any interior gap minimum is
% x=2/(2-slope). Gap diverges at zero and at infinity for this hedge.
edges=[0;k;Inf];xs=k;
for j=1:numel(edges)-1
 a=edges(j);b=edges(j+1);
 slope=-sum(wp(k>a))+sum(wc(k<=a));
 assert(slope<2,'Finance:LowerTail','Right-tail slope is invalid.');
 x=2/(2-slope);
 if x>a&&x<b,xs(end+1,1)=x;end %#ok<AGROW>
end
xs=unique([xs;1]);
hedge=max(k'-xs,0)*wp+max(xs-k',0)*wc;
target=-2*log(xs)+2*(xs-1);
gap=max(0,-min(target-hedge));
% Subtract any floating-point certificate violation from cash. Zero is also
% a valid subhedge and is chosen if the computed hedge cost is negative.
guard=64*eps(max(1,max(abs([target;hedge]))));
lower=max(0,cost-gap-guard);
assert(isfinite(lower)&&isfinite(gap)&&gap<=1e-8, ...
 'Finance:LowerCertificate','Analytic certificate failed: gap=%.16g.',gap);
certificate=struct('Method',"constructive_monotone_cells", ...
 'NormalisedStrikes',k,'PutWeights',wp,'CallWeights',wc, ...
 'RawCost',cost,'CashDeduction',gap+guard,'ResidualViolation',gap, ...
 'OptimalityClaim',false);
end
