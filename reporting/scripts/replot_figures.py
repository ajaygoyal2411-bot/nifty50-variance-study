"""Regenerate the eight publication figures from packaged values; no model estimation.
Requires Python with numpy, pandas and matplotlib, and Times New Roman installed.
Use --font-path PATH if the font is not registered with the operating system.
"""
from pathlib import Path
import argparse
import numpy as np,pandas as pd
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib import font_manager,ticker,dates as mdates
ROOT=Path(__file__).resolve().parents[1];O=ROOT;DATA=ROOT/'figure_source_data'
a=argparse.ArgumentParser();a.add_argument('--font-path');args=a.parse_args()
if args.font_path:font_manager.fontManager.addfont(args.font_path)
font_manager.findfont('Times New Roman',fallback_to_default=False)
plt.rcParams.update({'font.family':'Times New Roman','font.size':12,'axes.titlesize':12,'axes.labelsize':12,'xtick.labelsize':12,'ytick.labelsize':12,'legend.fontsize':12,'pdf.fonttype':42,'ps.fonttype':42,'axes.unicode_minus':False})
A=pd.read_csv(DATA/'monthly_availability.csv');M=pd.read_csv(DATA/'measurement_status.csv')
final=pd.read_csv(DATA/'forecast_metrics.csv');final=final[final.Partition=='final']
Q=pd.read_csv(DATA/'principal_complete_bands.csv',parse_dates=['Date']);q2020=Q[Q.Year==2020];peak=Q.loc[Q.ConditionalProxyGap.idxmax()]
F=pd.read_csv(DATA/'stress_forecasts.csv',parse_dates=['Date']);FI=pd.read_csv(DATA/'forecast_influence.csv',parse_dates=['Date'])
C=pd.read_csv(DATA/'controlled_coverage.csv');D=pd.read_csv(DATA/'degradation.csv');D=D[D.Final==1]
T={9:pd.read_csv(DATA/'timing_sensitivity.csv')}
models=['Mean22','EWMA','HAR','Ridge','ElasticNet','Bag','Boost','GammaLog']
short={'Mean22':'Recent mean','EWMA':'Weighted mean','HAR':'Log-HAR','Ridge':'Ridge','ElasticNet':'Elastic net','Bag':'Bagged trees','Boost':'Boosted trees','GammaLog':'Gamma log-link'}
status=['ok','partial_scenarios','insufficient_strikes','strike_gap','tail_or_bound_unavailable']
stnames=['Complete scenarios','Partial scenarios','Insufficient strikes','Excessive strike gaps','Tail or bound unavailable']
# Figure helpers. Each figure is 6.55 inches wide, preserving 12-point text when inserted.
BLUE='#245573';RED='#A34733';GRAY='#606060';GOLD='#9B7729'
def style(ax):
 ax.minorticks_on();ax.grid(True,which='major',color='.82',linewidth=.55);ax.grid(True,which='minor',color='.92',linewidth=.35);ax.set_axisbelow(True)
 for spine in ax.spines.values():spine.set_linewidth(.65)
def save(fig,n):
 fig.savefig(O/f'figures/Figure_{n:02}.pdf');fig.savefig(O/f'figures/Figure_{n:02}.png',dpi=600);plt.close(fig)
fig,axs=plt.subplots(2,1,figsize=(6.55,6.4),layout='constrained',gridspec_kw={'height_ratios':[1,1]})
a=axs[0];dates=pd.to_datetime(A.Month);a.plot(dates,A.ExpectedSessions,label='Calendar sessions',color=GRAY);a.plot(dates,A.ObservedFeatureOrigins,label='Feature origins',color=BLUE);a.set_title('(a) Monthly observation availability',loc='left');a.set_ylabel('Sessions');a.legend(ncol=1,loc='lower left',frameon=False);style(a)
a=axs[1];years=[2017,2018,2019,2020];bottom=np.zeros(4)
for s,n,col in zip(status,stnames,[BLUE,GOLD,'#B8B8B8','#D6A395','#696969']):
 vals=np.array([int(((M.Year==y)&(M.Status==s)).sum()) for y in years]);a.bar(years,vals,bottom=bottom,label=n,color=col);bottom+=vals
a.set_xticks(years);a.set_ylabel('Option panels');a.set_title('(b) Repaired measurement eligibility',loc='left');a.legend(loc='upper left',ncol=2,bbox_to_anchor=(0,1.0),frameon=False);a.set_ylim(0,470);style(a);save(fig,2)
fig,axs=plt.subplots(1,3,figsize=(6.55,4.7),layout='constrained',sharey=True)
for a,h in zip(axs,[5,10,20]):
 x=final[final.Horizon==h].set_index('Model').loc[models];a.barh(np.arange(8),x.QLIKE,color=[RED if k=='GammaLog' else BLUE for k in models]);a.set_yticks(np.arange(8),[short[k] for k in models]);a.set_title(f'{h} sessions');a.set_xlabel('QLIKE loss');style(a)
axs[0].invert_yaxis();save(fig,3)
fig,axs=plt.subplots(2,1,figsize=(6.55,6),layout='constrained',sharex=True)
for a,zoom in zip(axs,[False,True]):
 a.vlines(Q.Date,Q.ConditionalLow,Q.ConditionalHigh,color=BLUE,alpha=.22,linewidth=.7);a.scatter(Q.Date,Q.ConditionalProxyGap,color=BLUE,s=7);a.axhline(0,color=GRAY,linewidth=.7);a.set_ylabel('Conditional gap');style(a)
 a.set_title('(a) Full retained range' if not zoom else '(b) Central-range view, all panels retained',loc='left')
 if zoom:a.set_ylim(-.012,.02)
axs[1].xaxis.set_major_locator(mdates.YearLocator());axs[1].xaxis.set_major_formatter(mdates.DateFormatter('%Y'));save(fig,4)
fig,axs=plt.subplots(2,1,figsize=(6.55,6.2),layout='constrained')
a=axs[0];a.scatter(Q.TailShare*100,Q.Implied,s=12,c=np.where(Q.Year==2020,RED,BLUE),alpha=.65);a.set_yscale('log');a.yaxis.set_major_formatter(ticker.FuncFormatter(lambda v,pos:f'{v:g}'));a.set_xlabel('Tail contribution (%)');a.set_ylabel('Implied point');a.set_title('(a) Tail completion and implied values',loc='left');style(a)
a=axs[1];vals=[q2020.ConditionalProxyGap.mean(),q2020.ConditionalProxyGap.median(),q2020.drop(peak.name).ConditionalProxyGap.mean()];a.barh(['Full mean','Median','Mean without peak'],vals,color=[BLUE,GRAY,RED]);a.invert_yaxis();a.set_xlabel('2020 principal conditional gap');a.set_title('(b) Full-sample and influence summaries',loc='left');style(a);save(fig,5)
fig,axs=plt.subplots(2,1,figsize=(6.55,6),layout='constrained')
a=axs[0];stress=F[(F.Partition=='final')&(F.Horizon==5)&(F.Date.between('2020-03-01','2020-04-30'))]
for mod,col in [('HAR',BLUE),('GammaLog',RED)]:
 x=stress[stress.Model==mod];a.plot(x.Date,x.Forecast,'o-',markersize=3,label=short[mod],color=col)
x=stress[stress.Model=='HAR'];a.plot(x.Date,x.Outcome,'k--',label='Observed outcome');a.legend(frameon=False);a.set_ylabel('Five-session payoff');a.set_title('(a) Retained stress-origin predictions',loc='left');style(a);a.xaxis.set_major_locator(mdates.MonthLocator());a.xaxis.set_major_formatter(mdates.DateFormatter('%b %Y'))
a=axs[1];pk=FI[(FI.Partition=='final')&(FI.Horizon==5)&(FI.Date==pd.Timestamp('2020-03-24'))].set_index('Model').loc[models];a.barh([short[k] for k in models],pk.SSEShare*100,color=[RED if k=='GammaLog' else BLUE for k in models]);a.invert_yaxis();a.set_xlabel('Share of final-period error sum (%)');a.set_title('(b) Contribution of the 24 March origin',loc='left');style(a);save(fig,6)
fig,axs=plt.subplots(3,1,figsize=(6.55,7.1),layout='constrained',sharex=True)
for a,(des,h,title) in zip(axs,[('CIR-state',20,'(a) CIR surrogate, 20 sessions'),('KnownLinearOverlap',1,'(b) Linear control, one session'),('KnownLinearOverlap',20,'(c) Linear control, 20 sessions')]):
 for j,(method,col) in enumerate([('RawHAC',BLUE),('PooledSimulationCalibration',RED)]):
  x=C[(C.Design==des)&(C.Horizon==h)&(C.Method==method)].sort_values(['History','Lag']);ys=x.Coverage.to_numpy()*100;pos=np.arange(6)+(j-.5)*.12
  a.errorbar(pos,ys,yerr=np.vstack([ys-x.CoverageLow.to_numpy()*100,x.CoverageHigh.to_numpy()*100-ys]),fmt='o',capsize=2,color=col,label='Raw' if j==0 else 'Calibrated',markersize=4)
 a.axhline(95,color=GRAY,linestyle='--');a.set_ylim(80,101);a.set_ylabel('Coverage (%)');a.set_title(title,loc='left');a.set_xticks(np.arange(6),['650\n20','650\n40','650\n60','2600\n20','2600\n40','2600\n60']);style(a)
axs[0].legend(ncol=2,frameon=False,loc='lower right');axs[-1].set_xlabel('History length (top) and covariance lag (bottom)');save(fig,7)
fig,axs=plt.subplots(1,2,figsize=(6.55,5.4),layout='constrained',sharey=True);order=['remove10','remove25','remove50','alternate','trimtails','noise','lag1','lag3','lag5','combined'];x=D.set_index('Condition').loc[order];labels=['Remove 10%','Remove 25%','Remove 50%','Alternate','Trim wings','Price noise','Stale 1 min','Stale 3 min','Stale 5 min','Combined']
for a,col,title in zip(axs,['UsableFraction','UnconditionalReferenceInclusion'],['(a) Usability','(b) Joint inclusion']):
 a.barh(np.arange(10),x[col]*100,color=BLUE);a.set_yticks(np.arange(10),labels);a.set_xlim(0,105);a.set_xlabel('Records (%)');a.set_title(title,loc='left');style(a)
axs[0].invert_yaxis();save(fig,8)
fig,axs=plt.subplots(2,1,figsize=(6.55,5.6),layout='constrained')
for gap,col in [(5,RED),(10,BLUE),(15,GRAY)]:
 x=T[9][T[9].MaxOrdinarySourceGap==gap];axs[0].plot(x.VendorEventShift,x.Mean2020ObservedRV*1e4,'o-',color=col,label=f'{gap}-minute limit',linestyle='--' if gap==15 else '-');axs[1].plot(x.VendorEventShift,x.Eligible2020Features,'o-',color=col,linestyle='--' if gap==15 else '-')
axs[0].set_title('(a) Daily observed payoff',loc='left');axs[0].set_ylabel('Mean payoff (units of 0.0001)');axs[0].legend(ncol=1,frameon=False);axs[1].set_title('(b) Eligible feature origins',loc='left');axs[1].set_ylabel('Origins');axs[1].set_xlabel('Event-window shift (minutes)')
for a in axs:a.set_xticks([-1,0,1]);style(a)
save(fig,9)
