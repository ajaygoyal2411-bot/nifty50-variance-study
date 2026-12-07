"""Rebuild the outer package manifest after deliberate support-file changes.
The frozen executed-source manifest is never rewritten by this utility.
"""
from pathlib import Path
import csv,hashlib
ROOT=Path(__file__).resolve().parents[1]
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
    with (ROOT/'provenance/executed_matlab_source_manifest.csv').open(newline='') as f:
        source=list(csv.DictReader(f))
    core=ROOT/'matlab/revision_2_1_1'
    if {p.relative_to(core).as_posix() for p in core.rglob('*.m')}!={r['RelativePath'] for r in source}:
        raise ValueError('Frozen MATLAB source set changed; do not conceal this with a package manifest update')
    for r in source:
        if digest(core/r['RelativePath'])!=r['SHA256']:
            raise ValueError(f"Frozen analysis source changed: {r['RelativePath']}")
    rows=[]
    for p in sorted(ROOT.rglob('*')):
        rel=p.relative_to(ROOT);name=rel.as_posix()
        if not p.is_file() or name=='FILE_MANIFEST_SHA256.csv':continue
        if any(s in {'.git','__pycache__','.venv','local_data','generated'} for s in rel.parts):continue
        if p.suffix.lower() in {'.pyc','.mat','.zip','.asv'}:continue
        if name.startswith('reporting/figures/') and p.name!='.gitkeep':continue
        if name in {'matlab/revision_2_1_1/LEGACY_REFERENCE_CHECKS.json','matlab/revision_2_1_1/VALIDATION_21.json'}:continue
        rows.append({'Path':name,'SHA256':digest(p),'Bytes':p.stat().st_size})
    with (ROOT/'FILE_MANIFEST_SHA256.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=['Path','SHA256','Bytes']);w.writeheader();w.writerows(rows)
    print(f'Wrote {len(rows)} file checksums; frozen MATLAB source unchanged')
if __name__=='__main__':main()
