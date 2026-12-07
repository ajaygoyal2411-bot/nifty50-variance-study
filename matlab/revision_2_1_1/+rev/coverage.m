function r=coverage(ok,lo,hi,truth)
ok=logical(ok(:))&isfinite(lo(:))&isfinite(hi(:))&lo(:)<=hi(:)&isfinite(truth(:));
covered=ok&lo(:)<=truth(:)+1e-12&hi(:)>=truth(:)-1e-12;
allN=numel(ok);n=sum(ok);k=sum(covered);
r=struct('ValidN',n,'AllN',allN,'CoveredN',k,'ValidFraction',n/max(allN,1), ...
 'FailureFraction',1-n/max(allN,1),'ConditionalCoverage',NaN,'Coverage',NaN, ...
 'CoverageLow',NaN,'CoverageHigh',NaN,'UnconditionalCoverage',k/max(allN,1), ...
 'UnconditionalLow',NaN,'UnconditionalHigh',NaN);
if n>0,r.ConditionalCoverage=k/n;r.Coverage=k/n;[r.CoverageLow,r.CoverageHigh]=wilson(k,n);end
if allN>0,[r.UnconditionalLow,r.UnconditionalHigh]=wilson(k,allN);end
end
function [lo,hi]=wilson(k,n)
z=1.959963984540054;p=k/n;d=1+z^2/n;m=(p+z^2/(2*n))/d;h=z*sqrt(p*(1-p)/n+z^2/(4*n*n))/d;lo=m-h;hi=m+h;
end
