"""Independent numerical checks of the changed definitions, not MATLAB execution."""
from pathlib import Path
import numpy as np,pandas as pd,json
from scipy.stats import t as student_t
from scipy.optimize import minimize,LinearConstraint,Bounds,linprog
from scipy.special import ndtr

def hac(X,y,x,idx,L):
    n,p=X.shape;mu=X[:,:-1].mean(0);sd=X[:,:-1].std(0,ddof=1);sd[sd<1e-10]=1
    Z=np.c_[(X[:,:-1]-mu)/sd,np.ones(n)];xx=np.r_[(x[:-1]-mu)/sd,1];beta=np.linalg.pinv(Z)@y;e=y-Z@beta
    calendar=np.zeros((max(idx)-min(idx)+1,p));calendar[idx-min(idx)]=Z*e[:,None]
    meat=calendar.T@calendar;L=min(L,len(calendar)-1)
    for l in range(1,L+1):
        A=calendar[l:].T@calendar[:-l];meat+=(1-l/(L+1))*(A+A.T)
    br=np.linalg.pinv(Z.T@Z);V=br@meat@br*n/(n-np.linalg.matrix_rank(Z));raw=xx@beta;se=np.sqrt(max(0,xx@V@xx));critical=student_t.ppf(.975,n-np.linalg.matrix_rank(Z))
    return raw,se,max(0,raw-critical*se),raw+critical*se


def ledger(tm,opens,closes,ordinary_limit=10,event=None):
    order=np.argsort(tm);tm=tm[order];closes=closes[order];opens=opens[order]
    O=opens[np.argmin(abs(tm-556))]
    left=[];right=[]
    if event:
        a,b=event;il=np.flatnonzero(tm<=a)[-1];ir=np.flatnonzero(tm>=b)[0];left=[tm[il]];right=[tm[ir]]
        ok=~((tm>left[0])&(tm<right[0]));tm=tm[ok];closes=closes[ok]
    isevent=np.zeros(len(tm)-1,dtype=bool)
    for a,b in zip(left,right):isevent|=(tm[:-1]==a)&(tm[1:]==b)
    if max(np.diff(tm)[~isevent],default=0)>ordinary_limit:return np.nan
    grid=np.unique(np.r_[np.arange(555,931,5),920,930]);times=[555];prices=[O]
    for g in grid[1:]:
        if any(a<g<b for a,b in zip(left,right)):continue
        ix=np.flatnonzero((tm<=g)&(tm>=g-1))
        if len(ix):times.append(g);prices.append(closes[ix[-1]])
    for a,b in zip(left,right):
        for k in [a,b]:times.append(k);prices.append(closes[np.flatnonzero(tm==k)[0]])
    order=np.argsort(times);times=np.asarray(times)[order];prices=np.asarray(prices)[order];times,ix=np.unique(times,return_index=True);prices=prices[ix]
    if 920 not in times:return np.nan
    eventpath=np.zeros(len(times)-1,dtype=bool)
    for a,b in zip(left,right):eventpath|=(times[:-1]==a)&(times[1:]==b)
    if max(np.diff(times)[~eventpath],default=0)>15:return np.nan
    return np.sum(np.diff(np.log(prices))**2)


def run():
    result={};x=np.linspace(-1,1,200);X=np.c_[x,np.ones(len(x))];y=.002+.0005*x
    mu,se,lo,hi=hac(X,y,np.array([.25,1]),np.arange(200),20);assert abs(mu-.002125)<1e-12;result['known_linear_mean_error']=abs(mu-.002125)
    tm=np.arange(556,931);close=100*np.exp(.0001*(tm-555));opens=np.r_[100,close[:-1]]
    exact=np.sum(np.diff(np.log(np.r_[100,close[4::5]]))**2);rv=ledger(tm,opens,close);assert abs(exact-rv)<1e-12;result['complete_grid_error']=abs(exact-rv)
    q=close.copy();q[(tm>562)&(tm<622)]*=20
    event0=ledger(tm,opens,close,event=(562,622));event1=ledger(tm,opens,q,event=(562,622));assert abs(event0-event1)<1e-12;result['indicative_price_invariance_error']=abs(event0-event1)
    rng=np.random.default_rng(24120401);kappa=4.;theta=.04;xi=.35;dt=1/252;h=20;v0=.07;R=20000
    v=np.full(R,v0);payoff=np.zeros(R);aa=-np.expm1(-kappa*dt)/kappa;scale=xi*xi*(-np.expm1(-kappa*dt))/(4*kappa);nu=4*kappa*theta/(xi*xi)
    for _ in range(h):
        payoff+=theta*dt+(v-theta)*aa
        v=scale*rng.noncentral_chisquare(nu,v*np.exp(-kappa*dt)/scale)
    truth=theta*h*dt+(v0-theta)*(-np.expm1(-kappa*h*dt))/kappa;mcse=payoff.std(ddof=1)/np.sqrt(R)
    assert abs(payoff.mean()-truth)<4*mcse;result['CIR_surrogate_mean_zscore']=float((payoff.mean()-truth)/mcse)
    # Convex call projection and feasibility of its declared repair envelope.
    F=100.;tau=20/252;B=np.exp(-.06*tau);K=F*np.exp(np.linspace(-.15,.15,61));var=.04*tau
    a=(np.log(F/K)+var/2)/np.sqrt(var);C=B*(F*ndtr(a)-K*ndtr(a-np.sqrt(var)));raw=C.copy();raw[30]+=.25
    n=len(K);D=np.diff(np.eye(n),axis=0)/np.diff(K)[:,None];A=np.r_[D,-D,D[:-1]-D[1:]];b=np.r_[np.zeros(n-1),B*np.ones(n-1),np.zeros(n-2)]
    intrinsic=B*np.maximum(F-K,0);res=minimize(lambda z:np.sum((z-raw)**2),C,jac=lambda z:2*(z-raw),constraints=[LinearConstraint(A,-np.inf,b)],bounds=Bounds(intrinsic,np.full(n,B*F)),method='SLSQP',options={'ftol':1e-12,'maxiter':1000});assert res.success,res.message
    projected=res.x;slope=np.diff(projected)/np.diff(K);put=projected-B*(F-K);alpha=1+min((slope[0]+B)*K[0]/max(put[0],1e-12)-1,50)*.25;beta=min(-slope[-1]*K[-1]/max(projected[-1],1e-12),50)*.25
    left=np.zeros(n);left[0]=alpha/K[0]+1/(K[1]-K[0]);left[1]=-1/(K[1]-K[0]);br=B+alpha*B*(F-K[0])/K[0]
    right=np.zeros(n);right[-1]=1/(K[-1]-K[-2])+beta/K[-1];right[-2]=-1/(K[-1]-K[-2]);AA=np.r_[A,left[None,:],right[None,:]];bb=np.r_[b,br,0]
    delta=np.maximum(.05,abs(projected-raw)+1e-6);sol=linprog(np.ones(n),A_ub=AA,b_ub=bb,bounds=list(zip(np.maximum(intrinsic,raw-delta),np.minimum(B*F,raw+delta))),method='highs');assert sol.success
    result['repair_envelope_feasible']=True;result['synthetic_max_added_budget']=float(np.max(delta-.05))
    root=Path(__file__).resolve().parents[2];bars=root/'recovered_check/audit_spot_bars_on_rejected_dates.csv'
    if bars.exists():
        data=pd.read_csv(bars);data['Time']=pd.to_datetime(data.SourceTimestamp,format='%d-%b-%Y %H:%M:%S');out={}
        for day,t in data.groupby(data.Time.dt.date):
            mins=t.Time.dt.hour*60+t.Time.dt.minute;ix=(mins>=555)&(mins<=930);t=t[ix];mins=mins[ix].to_numpy();event=None
            if str(day)=='2020-03-13':event=(562,622)
            if str(day)=='2020-03-23':event=(599,658)
            out[str(day)]=ledger(mins,t.Open.to_numpy(),t.Close.to_numpy(),event=event)
        result['actual_rejected_date_intraday_payoffs']=out
    result['MATLAB_runtime_executed']=False;return result

if __name__=='__main__':
    r=run();
    def clean(v):
        if isinstance(v,dict):return {k:clean(x) for k,x in v.items()}
        if isinstance(v,float) and not np.isfinite(v):return None
        return v
    r=clean(r);print(json.dumps(r,indent=2,allow_nan=False));(Path(__file__).resolve().parents[1]/'LEGACY_REFERENCE_CHECKS.json').write_text(json.dumps(r,indent=2,allow_nan=False)+'\n')
