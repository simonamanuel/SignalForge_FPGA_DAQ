"""Package exact preserved baseline plus closure additions; no build, routing or publication."""
from pathlib import Path
import json,hashlib,zipfile,shutil
from check_release import check,ROOT,sha
check()
destination=ROOT.parent
manifest=ROOT/'closure/release_manifest.json'
files={str(p.relative_to(ROOT)):sha(p) for p in sorted(ROOT.rglob('*')) if p.is_file() and p!=manifest and '__pycache__' not in p.parts}
manifest.write_text(json.dumps(dict(implementation_source_sha256='f193d6615cef62a21f5646363f06b5cb63a30cb2a4686982be4a710b7a347d67',manufacturing_release='BLOCKED',files=files),indent=2)+'\n')
paths=[ROOT/n for n in files]+[manifest]
archive=destination/'SignalForge_Manufacturing_Closure_2026-12-11.zip'
with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
    for p in sorted(paths):
        name='SignalForge/'+str(p.relative_to(ROOT))
        info=zipfile.ZipInfo(name,date_time=(2026,12,11,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=0o100644<<16
        z.writestr(info,p.read_bytes(),compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    assert len(z.namelist())==len(paths)
    for p in paths:assert hashlib.sha256(z.read('SignalForge/'+str(p.relative_to(ROOT)))).hexdigest()==sha(p)
report=destination/'SignalForge_Manufacturing_Release_Decision_2026-12-11.md'
shutil.copyfile(ROOT/'closure/RELEASE_DECISION.md',report)
receipt=dict(zip=str(archive),report=str(report),bytes=archive.stat().st_size,files=len(paths),sha256=sha(archive),zip_crc_and_every_member_verified=True,original_baseline_files_preserved=362,manufacturing_release='BLOCKED')
(destination/'closure_delivery_receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps(receipt,indent=2))
