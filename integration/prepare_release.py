"""Validate saved evidence and create a review ZIP; no simulation or hardware writes.

Run from any directory: python3 integration/prepare_release.py
The existing final report must be present. This does not publish or program hardware.
"""
from pathlib import Path
import difflib,hashlib,json,shutil,zipfile

ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT.parents[1]
REPORT='SignalForge_Final_Engineering_Verification_Report.md'
ZIP='SignalForge_Final_Engineering_2026-12-11.zip'
R=ROOT/'integration/reports';H=ROOT/'integration/history'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def require(condition,message):
 if not condition:raise RuntimeError(message)
def verify_files(base,files):
 for name,h in files.items():
  p=base/name;require(p.is_file(),'Missing evidence/input: '+name)
  require(sha(p)==h,'Hash mismatch: '+name)

source=json.loads((R/'source_manifest.json').read_text())
require(hashlib.sha256(json.dumps(source['files'],sort_keys=True).encode()).hexdigest()==source['sha256'],'Source digest mismatch')
verify_files(ROOT,source['files'])
results=json.loads((R/'results.json').read_text())
for name,value in results.items():
 require(value['passed'] and not value.get('stale'),name+' failed or stale')
 require(value['source_sha256']==source['sha256'],name+' was run on another source')
require(len(results)==44,'Unexpected/incomplete verification campaign')
implementation=json.loads((R/'implementation_manifest.json').read_text())
require(implementation['source_sha256']==source['sha256'],'Implementation source mismatch')
require(implementation['files']==source['files'],'Implementation input manifest mismatch')
verify_files(R,implementation['outputs'])
evidence=json.loads((R/'evidence_manifest.json').read_text());verify_files(R,evidence)
baseline=json.loads((H/'input_manifest.json').read_text())
verify_files(ROOT,{n:h for n,h in baseline.items() if n.startswith('hardware/')})

# Remove reproducible temporary executables/caches; exact original archive retained.
removed=[]
for f in list(ROOT.rglob('*')):
 if f.is_file() and ('__pycache__' in f.parts or f.suffix in ('.pyc','.vvp') or f.name=='.DS_Store'):
  require(str(f.relative_to(ROOT)) not in source['files'],'Cleanup would remove a tested input')
  removed.append(str(f.relative_to(ROOT)));f.unlink()
for f in sorted(ROOT.rglob('__pycache__'),reverse=True):
 if f.is_dir():shutil.rmtree(f)

archive=H/'SignalForge_supplied_2026-12-11.zip'
receipt=json.loads((H/'input_receipt.json').read_text())
require(sha(archive)==receipt['sha256'],'Original archive changed')
patch=[];modified=[]
with zipfile.ZipFile(archive) as z:
 original={}
 for info in z.infolist():
  parts=Path(info.filename).parts
  if '__MACOSX' in parts or info.is_dir() or '.DS_Store' in parts:continue
  name='/'.join(parts[1:]) if parts and parts[0]=='SignalForge' else '/'.join(parts)
  original[name]=info.filename
 for name,oldhash in baseline.items():
  if name.startswith(('integration/reports/','sim/')):continue
  f=ROOT/name
  if f.is_file() and sha(f)!=oldhash:
   modified.append({'path':name,'before_sha256':oldhash,'after_sha256':sha(f)})
   if name in original and f.suffix in ('.v','.py','.lpf','.sdc','.md'):
    before=z.read(original[name]).decode('utf-8').splitlines(keepends=True)
    after=f.read_text().splitlines(keepends=True)
    patch.extend(difflib.unified_diff(before,after,fromfile='supplied/'+name,tofile='release/'+name))
added=[str(f.relative_to(ROOT)) for f in ROOT.rglob('*') if f.is_file() and str(f.relative_to(ROOT)) not in baseline and 'history' not in f.parts and 'reports' not in f.parts and f.name!='release_manifest.json']
change_summary={'original_archive_sha256':receipt['sha256'],'tested_source_sha256':source['sha256'],
 'modified_original_sources':modified,'added_files':sorted(added),'removed_generated_files':removed,
 'hardware_files_unchanged':68,'notes':'Generated simulation/evidence changes are in current reports; original input and historical evidence are retained in history. No publication.'}
(H/'source_changes.json').write_text(json.dumps(change_summary,indent=2)+'\n')
(H/'changes.patch').write_text(''.join(patch))
require((ROOT/REPORT).is_file(),'Missing final engineering report')
shutil.copyfile(ROOT/REPORT,DEST/REPORT)

# Evidence remains bound to executed inputs. Release manifest additionally covers
# reports, private review documentation, packaging code and historical archives.
evidence={str(f.relative_to(R)):sha(f) for f in sorted(R.rglob('*')) if f.is_file() and f.name!='evidence_manifest.json'}
(R/'evidence_manifest.json').write_text(json.dumps(evidence,indent=2)+'\n')
files={str(f.relative_to(ROOT)):sha(f) for f in sorted(ROOT.rglob('*')) if f.is_file() and f.name!='release_manifest.json'}
(ROOT/'release_manifest.json').write_text(json.dumps({'tested_source_sha256':source['sha256'],'files':files},indent=2)+'\n')
out=DEST/ZIP
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for f in sorted(ROOT.rglob('*')):
  if f.is_file():z.write(f,'SignalForge/'+str(f.relative_to(ROOT)))
with zipfile.ZipFile(out) as z:
 require(z.testzip() is None,'ZIP CRC check failed')
 for info in z.infolist():
  relative=Path(info.filename).relative_to('SignalForge')
  require(hashlib.sha256(z.read(info)).hexdigest()==sha(ROOT/relative),'ZIP byte mismatch: '+str(relative))
 verify_files(ROOT,files)
metadata={'zip':str(out),'bytes':out.stat().st_size,'sha256':sha(out),'report':str(DEST/REPORT),
 'files':len(files)+1,'tested_source_sha256':source['sha256'],'all_source_and_evidence_hashes_match':True,'zip_crc_and_every_member_verified':True}
(DEST/'release_receipt.json').write_text(json.dumps(metadata,indent=2)+'\n')
print(json.dumps(metadata,indent=2))
