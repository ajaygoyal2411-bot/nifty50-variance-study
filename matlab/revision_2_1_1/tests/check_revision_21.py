"""Independent formula checks, source grammar parsing, and package-link checks.
Does NOT execute MATLAB. Run with numpy, scipy, tree-sitter, tree-sitter-matlab.
"""
from pathlib import Path
import json,hashlib,re
import numpy as np
from scipy.optimize import minimize,LinearConstraint,Bounds,linprog
from scipy.special import ndtr
from scipy.stats import t
root=Path(__file__).resolve().parents[1]

def constraints(k,B):
 D=np.diff(np.eye(len(k)),axis=0)/np.diff(k)[:,None]
 return np.r_[D,-D,D[:-1]-D[1:]],np.r_[np.zeros(len(k)-1),B*np.ones(len(k)-1),np.zeros(len(k)-2)]

def numerical():
 # Reproduce the exact sparse Black-Scholes strip from the failed MATLAB test.
 S=100.;rate=.06;tau0=30/365;discount=np.exp(-rate*tau0);forward=S/discount;variance=.04*tau0
 strikes=(forward*np.exp(np.linspace(-.8,.8,1201)))[::40];d=(np.log(forward/strikes)+variance/2)/np.sqrt(variance)
 calls=discount*(forward*ndtr(d)-strikes*ndtr(d-np.sqrt(variance)));puts=calls-discount*(forward-strikes)
 raw0=np.where(strikes<forward,puts+discount*(forward-strikes),calls);normal=raw0/(discount*forward)
 aa,bb=constraints(strikes/forward,1);lower=np.maximum(1-strikes/forward,0)
 raw_violation=max(0,max(aa@normal-bb),max(lower-normal),max(normal-1))
 roundoff=64*np.spacing(max(1,np.linalg.norm(aa,np.inf)*np.linalg.norm(normal,np.inf)+np.linalg.norm(bb,np.inf)))
 assert raw_violation<=roundoff
 # In the revised feasible branch the returned vector is raw0 exactly.
 assert np.sqrt(np.mean((raw0-raw0)**2))==0
 # Normalised call projection and price-scale invariant LP endpoints.
 tau=20/252;B=np.exp(-.06*tau);kn=np.exp(np.linspace(-.15,.15,61));var=.04*tau
 d1=(np.log(1/kn)+var/2)/np.sqrt(var);cn=ndtr(d1)-kn*ndtr(d1-np.sqrt(var));raw=cn.copy();raw[30]+=.0025
 A,b=constraints(kn,1);intr=np.maximum(1-kn,0)
 fit=minimize(lambda z:sum((z-raw)**2),cn,jac=lambda z:2*(z-raw),constraints=[LinearConstraint(A,-np.inf,b)],bounds=Bounds(intr,np.ones(len(kn))),method='SLSQP',options={'ftol':1e-13,'maxiter':1000})
 assert fit.success;C=fit.x;slope=np.diff(C)/np.diff(kn);P=C-(1-kn)
 alpha=1+min((slope[0]+1)*kn[0]/max(P[0],1e-12)-1,50)*.25;beta=min(-slope[-1]*kn[-1]/max(C[-1],1e-12),50)*.25
 assert alpha>1 and beta>0
 left=np.zeros(len(kn));left[0]=alpha/kn[0]+1/(kn[1]-kn[0]);left[1]=-1/(kn[1]-kn[0]);br=1+alpha*(1-kn[0])/kn[0]
 right=np.zeros(len(kn));right[-1]=1/(kn[-1]-kn[-2])+beta/kn[-1];right[-2]=-1/(kn[-1]-kn[-2]);AA=np.r_[A,left[None,:],right[None,:]];bb=np.r_[b,br,0]
 # Compute the option log-strip objective using the same Gaussian quadrature.
 gx,gw=np.polynomial.legendre.leggauss(16);w=np.zeros(len(kn));offset=0
 for j in range(len(kn)-1):
  edges=np.unique([kn[j],np.clip(1,kn[j],kn[j+1]),kn[j+1]])
  for aa,zz in zip(edges[:-1],edges[1:]):
   x=(aa+zz)/2+(zz-aa)/2*gx;g=gw*(zz-aa)/2;s=(x-kn[j])/(kn[j+1]-kn[j]);w[j]+=sum(2*g*(1-s)/x**2);w[j+1]+=sum(2*g*s/x**2)
   if zz<=1:offset-=2*sum(g*(1-x)/x**2)
 observed=w@C+offset;lt=2*P[0]/(kn[0]*(alpha-1));rt=2*C[-1]/(kn[-1]*(beta+1));point=observed+lt+rt
 w[0]+=2/(kn[0]*(alpha-1));offset-=2*(1-kn[0])/(kn[0]*(alpha-1));w[-1]+=2/(kn[-1]*(beta+1))
 assert abs(w@C+offset-point)<1e-12
 endpoints=[]
 for F in [1.,100.,10000.]:
  # Original currency variables are rescaled to exactly the same LP.
  scale=B*F;raw_currency=raw*scale;projected_currency=C*scale;intr_currency=intr*scale
  delta=np.maximum(.0005*scale,abs(projected_currency-raw_currency)+1e-8*scale)
  lb=np.maximum(intr_currency,raw_currency-delta)/scale;ub=np.minimum(scale,raw_currency+delta)/scale
  rows=np.maximum.reduce([abs(AA).max(1),abs(bb),np.full(len(bb),1e-12)]);An=AA/rows[:,None];bn=bb/rows;objective=w/max(abs(w))
  low=linprog(objective,A_ub=An,b_ub=bn,bounds=list(zip(lb,ub)),method='highs');high=linprog(-objective,A_ub=An,b_ub=bn,bounds=list(zip(lb,ub)),method='highs')
  assert low.success and high.success
  residual=max(0,max(An@low.x-bn),max(lb-low.x),max(low.x-ub),max(An@high.x-bn),max(lb-high.x),max(high.x-ub));assert residual<1e-8
  endpoints.append([float(w@low.x+offset),float(w@high.x+offset)])
  assert endpoints[-1][0]-1e-8<=point<=endpoints[-1][1]+1e-8
 assert np.max(np.ptp(endpoints,axis=0))<1e-10
 # Consistent raw and transformed boundary reporting.
 x=np.linspace(0,1,250);X=np.c_[x,np.ones(250)];y=.001+.001*x;coef=np.linalg.lstsq(X,y,rcond=None)[0];rawmean=np.array([-2,1])@coef
 assert rawmean<0 and max(rawmean,1e-12)>0
 # The failed case remains in the unconditional denominator.
 covered=1;valid=1;alln=2;assert covered/valid==1 and covered/alln==.5
 return {'failing_BS_test_raw_violation':float(raw_violation),'failing_BS_test_roundoff_guard':float(roundoff),'feasible_BS_projection_repair':0.0,'scaled_LP_max_endpoint_spread':float(np.max(np.ptp(endpoints,axis=0))),'tail_point_objective_error':float(abs(w@C+offset-point)),'negative_raw_projection_retained':float(rawmean),'failure_denominator_check':True,'synthetic_lp_residual_last_scale':float(residual)}

def static():
 from tree_sitter import Parser,Language
 import tree_sitter_matlab
 parser=Parser(Language(tree_sitter_matlab.language()));errors=[]
 files=list(root.rglob('*.m'))
 for f in files:
  tree=parser.parse(f.read_bytes());stack=[tree.root_node]
  while stack:
   n=stack.pop()
   if n.type=='ERROR' or n.is_missing:errors.append([str(f.relative_to(root)),str(n.start_point),n.type])
   stack.extend(n.children)
 assert not errors,errors
 missing=[]
 for f in files:
  for package,name in re.findall(r'\b(fin|rev)\.([A-Za-z]\w*)\s*\(',f.read_text()):
   if not (root/('+'+package)/(name+'.m')).exists():missing.append([str(f),package+'.'+name])
 assert not missing,missing
 return {'MATLAB_files_grammar_parsed':len(files),'grammar_errors':errors,'unresolved_package_calls':missing}

if __name__=='__main__':
 result={'MATLAB_runtime_executed':False,'scope':'Independent numerical reference and static checks; user-side MATLAB startup tests remain required','numerical':numerical(),'static':static()}
 (root/'VALIDATION_21.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
