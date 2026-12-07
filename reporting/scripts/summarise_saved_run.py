"""Publication additions from saved Revision 2.1.1 outputs; no estimation.

Default: compact bundled reporting snapshots.
--run-dir: the original run_<signature> folder, with results/*.csv.
"""
from __future__ import annotations
import argparse, csv, json, math, shutil, statistics
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LABELS = {'Mean22':'Recent-target mean','EWMA':'Exponentially weighted mean',
          'Ridge':'Ridge regression','ElasticNet':'Elastic-net regression',
          'Bag':'Bagged trees','Boost':'Boosted trees','GammaLog':'Gamma log-link'}

def read(path):
    with Path(path).open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))

def write(path, rows, columns=None):
    columns = columns or list(rows[0])
    with Path(path).open('w', encoding='utf-8', newline='') as f:
        w = csv.DictWriter(f, fieldnames=columns); w.writeheader(); w.writerows(rows)

def original_tail_records(run):
    base = run/'results'
    premiums = [r for r in read(base/'revised_premium_records.csv')
                if int(r['IsStress']) == 0 and int(r['FullScenarioAvailable']) == 1]
    scenarios = {}
    for r in read(base/'option_scenario_audit.csv'):
        if (r['ScenarioStatus']=='solved' and float(r['AgeLimit'])==1
            and float(r['ClockShift'])==1 and abs(float(r['Rate'])-.06)<1e-10
            and float(r['ForwardRelative'])==0
            and abs(float(r['PriceRelative'])-.03)<1e-10):
            key=(r['Origin'],r['Expiry'],float(r['TailFraction']))
            if key in scenarios:
                raise ValueError(f'Duplicate reference scenario: {key}')
            scenarios[key]=r
    out=[]
    for p in premiums:
        a=scenarios[(p['Origin'],p['Expiry'],.25)]
        b=scenarios[(p['Origin'],p['Expiry'],.75)]
        if abs(float(a['Point'])-float(p['Implied']))>1e-12:
            raise ValueError('Reference point does not reconcile with premium record')
        out.append(dict(Origin=p['Origin'],Expiry=p['Expiry'],Year=int(p['Origin'][7:11]),
                        PrimaryGap=float(p['ConditionalProxyGap']),
                        AlternativeGap=float(b['Point'])-float(p['RawLevelMean']),
                        PrimaryPoint=float(a['Point']),AlternativePoint=float(b['Point']),
                        PrimaryAlpha=float(a['Alpha']),AlternativeAlpha=float(b['Alpha'])))
    return out

def bootstrap_report(rows):
    # Reconcile Holm's monotone step-down adjustment for each declared family.
    for block in sorted({int(r['BlockSessions']) for r in rows}):
        group=sorted([r for r in rows if int(r['BlockSessions'])==block],
                     key=lambda r:float(r['PValue']))
        previous=0.
        for rank,r in enumerate(group):
            previous=max(previous,(len(group)-rank)*float(r['PValue']))
            if abs(min(1.,previous)-float(r['HolmP']))>1e-12:
                raise ValueError('Holm adjustment does not reconcile')
    primary=[r for r in rows if int(r['PrimaryBlock'])==1]
    if len(primary)!=21: raise ValueError('Expected 21 primary comparisons')
    return [dict(Horizon=int(r['Horizon']),Challenger=LABELS[r['Challenger']],
                 **{'Mean loss difference':f"{float(r['QLIKEDifferenceVsHAR']):.6f}",
                    '95% bootstrap interval':f"[{float(r['Low']):.6f}, {float(r['High']):.6f}]",
                    'Raw p':f"{float(r['PValue']):.3f}",
                    'Holm-adjusted p':f"{float(r['HolmP']):.3f}"}) for r in primary]

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--run-dir',type=Path)
    ap.add_argument('--output-dir',type=Path,default=ROOT/'generated')
    args=ap.parse_args();out=args.output_dir.resolve();out.mkdir(parents=True,exist_ok=True)
    compact=ROOT/'saved_summary_inputs'
    if args.run_dir:
        run=args.run_dir.resolve();tails=original_tail_records(run)
        tests=read(run/'tables/Table_03.csv')
        parameters=read(run/'results/selected_model_parameters.csv')
        metrics=read(run/'tables/Table_02.csv')
        basis='Original saved run CSVs; no MATLAB re-estimation'
    else:
        tails=read(compact/'Added_Tail_Sensitivity_Records.csv')
        tests=read(compact/'Bootstrap_Comparison_Source.csv')
        parameters=read(compact/'Selected_Model_Parameters.csv')
        metrics=read(compact/'Forecast_Metrics_Source.csv')
        basis='Bundled compact saved-output snapshots; no MATLAB re-estimation'
    for r in tails:
        r['Year']=int(r['Year'])
        for k in ['PrimaryGap','AlternativeGap','PrimaryPoint','AlternativePoint','PrimaryAlpha','AlternativeAlpha']:
            r[k]=float(r[k])
            if not math.isfinite(r[k]): raise ValueError(f'Nonfinite {k}')
    summary=[]
    for year in [2018,2019,2020]:
        group=[r for r in tails if r['Year']==year]
        if not group: raise ValueError(f'No complete principal cohort in {year}')
        summary.append(dict(Year=year,Panels=len(group),
                            PrimaryMeanGap=statistics.mean(r['PrimaryGap'] for r in group),
                            AlternativeMeanGap=statistics.mean(r['AlternativeGap'] for r in group),
                            PrimaryMedianGap=statistics.median(r['PrimaryGap'] for r in group),
                            AlternativeMedianGap=statistics.median(r['AlternativeGap'] for r in group)))
    write(out/'Tail_Scenario_Sensitivity.csv',summary)
    write(out/'Tail_Scenario_Records.csv',tails)
    write(out/'Table_06_Paired_Comparisons.csv',bootstrap_report(tests))
    selected=[]
    for p in parameters:
        if p['Model'] in ['Ridge','ElasticNet','Bag','Boost']:
            selected.append(dict(Model=p['Model'],Horizon=p['Horizon'],
                                 Configuration=p['Configuration'],InnerQLIKE=p['InnerQLIKE'],
                                 Parameters=p['Parameters'],FreezeDate=p['FreezeDate']))
    write(out/'Selected_Model_Parameters.csv',selected)
    h20={r['Model']:r for r in metrics if r['Partition']=='final' and int(r['Horizon'])==20}
    differences={k:float(h20['Ridge'][k])-float(h20['HAR'][k]) for k in ['QLIKE','RMSE','MAE']}
    peak=max([r for r in tails if r['Year']==2020],key=lambda r:r['PrimaryGap'])
    result=dict(Basis=basis,NewEstimation=False,PrincipalPanels=len(tails),
                AnnualTailSensitivity=summary,RidgeMinusHAR_H20=differences,
                InfluentialPanel=peak,
                InfluentialProxyReductionPercent=100*(1-peak['AlternativePoint']/peak['PrimaryPoint']))
    (out/'Reporting_Summary.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result,indent=2))

if __name__=='__main__': main()
