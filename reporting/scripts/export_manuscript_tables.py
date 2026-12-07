"""Export the final manuscript's CSV table panels from frozen reporting inputs.
Tables 1–3 are curated manuscript snapshots. Tables 4–10 use saved run summaries.
Run summarise_saved_run.py first to regenerate Table 6 with raw probabilities.
"""
from pathlib import Path
import csv, argparse, shutil, subprocess, sys
ROOT=Path(__file__).resolve().parents[1]

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--output-dir',type=Path,default=ROOT/'generated/tables')
    args=ap.parse_args();out=args.output_dir.resolve();out.mkdir(parents=True,exist_ok=True)
    work=out.parent/'added_summaries'
    subprocess.run([sys.executable,str(Path(__file__).with_name('summarise_saved_run.py')),
                    '--output-dir',str(work)],check=True,stdout=subprocess.DEVNULL)
    for n in [1,2,3]:
        shutil.copyfile(ROOT/f'saved_summary_inputs/Manuscript_Table_{n:02d}.csv',out/f'Table_{n:02d}.csv')
    mapping={'Table_03A.csv':'Table_04A.csv','Table_03B.csv':'Table_04B.csv',
             'Table_04_H5.csv':'Table_05_H05.csv','Table_04_H10.csv':'Table_05_H10.csv',
             'Table_04_H20.csv':'Table_05_H20.csv','Table_06A.csv':'Table_07A.csv',
             'Table_06B.csv':'Table_07B.csv','Table_07_CIR.csv':'Table_08_CIR.csv',
             'Table_07_Linear1.csv':'Table_08_Linear01.csv','Table_07_Linear20.csv':'Table_08_Linear20.csv',
             'Table_08.csv':'Table_09.csv','Table_09A.csv':'Table_10A.csv','Table_09B.csv':'Table_10B.csv'}
    for source,destination in mapping.items():
        with (ROOT/'tables'/source).open(encoding='utf-8-sig',newline='') as f:rows=list(csv.reader(f))
        rows=[[v.replace('Weighted-target mean','Exponentially weighted mean')
                .replace('Interquartile range','25th–75th percentiles') for v in row] for row in rows]
        with (out/destination).open('w',encoding='utf-8',newline='') as f:csv.writer(f).writerows(rows)
    shutil.copyfile(work/'Table_06_Paired_Comparisons.csv',out/'Table_06.csv')
    print(f'Exported {len(list(out.glob("Table_*.csv")))} panels for 10 numbered tables to {out}')

if __name__=='__main__':main()
