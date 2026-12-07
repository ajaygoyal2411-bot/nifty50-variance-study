"""Independent numerical reference. Optional Python; not needed for MATLAB runs.
Checks the new analytic finite-option subhedge, not MATLAB source execution.
Run: python tests/verify_finite_lower.py (requires NumPy and SciPy).
"""
import json
import numpy as np
from scipy.special import ndtr


def lower_reference(k, C, F=1.0, B=1.0):
    k=np.asarray(k); n=len(k); wp=np.zeros(n); wc=np.zeros(n)
    left=np.flatnonzero(k<1); right=np.flatnonzero(k>1)
    for j,i in enumerate(left):
        b=k[left[j+1]] if j+1<len(left) else 1.0
        wp[i]=2*(1/k[i]-1/b)
    a=1.0
    for i in right:
        wc[i]=2*(1/a-1/k[i]); a=k[i]
    P=C-B*F*(1-k)
    cost=(wp@P+wc@C)/(B*F)
    edges=np.r_[0,k,np.inf]; xs=list(k)+[1.0]
    for a,b in zip(edges[:-1],edges[1:]):
        slope=-sum(wp[k>a])+sum(wc[k<=a]); assert slope<2
        x=2/(2-slope)
        if a<x<b:xs.append(x)
    xs=np.unique(xs)
    H=np.maximum(k[None,:]-xs[:,None],0)@wp+np.maximum(xs[:,None]-k[None,:],0)@wc
    f=-2*np.log(xs)+2*(xs-1)
    gap=max(0,float(-min(f-H)))
    guard=64*np.spacing(max(1,max(abs(np.r_[f,H]))))
    return max(0,cost-gap-guard), gap, wp, wc


def bs(k,v):
    a=(-np.log(k)+v/2)/np.sqrt(v)
    return ndtr(a)-k*ndtr(a-np.sqrt(v))


def run():
    rng=np.random.default_rng(730241); cases=0; maxgap=0.; maxexcess=0.
    # Same 31-strike Black-Scholes startup grid, plus both one-sided cases.
    grids=[np.exp(np.linspace(-.8,.8,31)),np.exp(np.linspace(-.8,-.01,31)),np.exp(np.linspace(.01,.8,31))]
    for _ in range(100):
        grids.append(np.exp(np.sort(rng.uniform(-1.5,1.5,rng.integers(3,100)))))
    for k in grids:
        for v in [.0001,.04*30/365,.04,.25]:
            C=bs(k,v); lower,gap,wp,wc=lower_reference(k,C)
            assert np.isfinite(lower) and lower<=v+1e-10 and gap<1e-10
            x=np.unique(np.r_[np.logspace(-8,8,1001),k,1])
            H=np.maximum(k[None,:]-x[:,None],0)@wp+np.maximum(x[:,None]-k[None,:],0)@wc
            f=-2*np.log(x)+2*(x-1)
            assert np.all(H<=f+1e-9*np.maximum(1,abs(f)))
            lp,gp,_,_=lower_reference(k,C+1e-12*np.sin(np.arange(len(C))))
            assert np.isfinite(lp) and gp<1e-10
            maxgap=max(maxgap,gap); maxexcess=max(maxexcess,lower-v); cases+=1
    k=grids[0]; v=.04*30/365; lower,gap,_,_=lower_reference(k,bs(k,v))
    fine=[]
    for n in [31,61,121,241]:
        k=np.exp(np.linspace(-.8,.8,n)); fine.append(lower_reference(k,bs(k,v))[0])
    assert np.all(np.diff(fine)>=-1e-12) and fine[-1]<v
    return dict(independent_cases=cases,startup_reference_lower=lower,reference_variance=v,
                maximum_certificate_violation=maxgap,maximum_excess_above_BS_truth=maxexcess,
                nested_grid_bounds=fine,matlab_runtime_executed=False)

if __name__=='__main__':print(json.dumps(run(),indent=2))
