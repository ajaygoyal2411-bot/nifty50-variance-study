"""Verify packaged file hashes and the execution-matched MATLAB source set.
This is an integrity/package-call check, not a MATLAB runtime or grammar test.
"""
from pathlib import Path
import csv, hashlib, json, re, sys
ROOT=Path(__file__).resolve().parents[1]

def sha(path): return hashlib.sha256(path.read_bytes()).hexdigest()

def main():
    core=ROOT/'matlab/revision_2_1_1'
    with (ROOT/'provenance/executed_matlab_source_manifest.csv').open(newline='') as f:
        rows=list(csv.DictReader(f))
    errors=[]
    expected={r['RelativePath'] for r in rows}
    actual={p.relative_to(core).as_posix() for p in core.rglob('*.m')}
    if expected!=actual: errors.append({'source_set_difference':sorted(expected^actual)})
    for r in rows:
        p=core/r['RelativePath']
        if not p.exists() or sha(p)!=r['SHA256']:
            errors.append({'source_hash_mismatch':r['RelativePath']})
    for p in core.rglob('*.m'):
        for package,name in re.findall(r'\b(fin|rev)\.([A-Za-z]\w*)\s*\(',p.read_text()):
            if not (core/('+'+package)/(name+'.m')).is_file():
                errors.append({'unresolved_package_call':package+'.'+name,'source':p.name})
    manifest=ROOT/'FILE_MANIFEST_SHA256.csv'
    if manifest.exists():
        with manifest.open(newline='') as f:
            for r in csv.DictReader(f):
                p=ROOT/r['Path']
                if not p.is_file() or sha(p)!=r['SHA256']:
                    errors.append({'repository_hash_mismatch':r['Path']})
    print(json.dumps({'MATLAB_source_files':len(rows),'MATLAB_runtime_executed':False,
                      'repository_manifest_present':manifest.exists(),'errors':errors},indent=2))
    if errors: sys.exit(1)

if __name__=='__main__':main()
