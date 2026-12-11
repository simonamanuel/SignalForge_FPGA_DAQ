"""Local verification. Full: python3 integration/verify.py --implement --kicad
Set OSS_CAD_BIN and optionally KICAD_CLI. --only NAME ... reruns affected checks.
Does not publish, program an FPGA, or modify hardware.
"""
from pathlib import Path
import argparse, hashlib, json, os, shutil, subprocess, sys, tempfile, time, zipfile
ROOT=Path(__file__).resolve().parents[1]
REPORTS=ROOT/'integration/reports';REPORTS.mkdir(exist_ok=True)
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--implement',action='store_true');p.add_argument('--kicad',action='store_true');p.add_argument('--only',nargs='+');args=p.parse_args()
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def inputs():
 files={}
 for folder in ['rtl','tb','scripts','software','integration/rtl','integration/tb','integration/software','integration/constraints','hardware']:
  for f in (ROOT/folder).rglob('*'):
   if f.is_file() and '__pycache__' not in f.parts and not f.name.startswith('.'):
    if folder=='hardware' or f.suffix in ('.v','.py','.mem','.lpf','.sdc','.csv','.json'):files[str(f.relative_to(ROOT))]=sha(f)
 for name in ['integration/verify.py','integration/audit_hardware.py','integration/snapshot_hardware.py','integration/check_implementation.py']:files[name]=sha(ROOT/name)
 for f in (ROOT/'sim').glob('*.mem'):files[str(f.relative_to(ROOT))]=sha(f)
 return dict(sorted(files.items()))
source=inputs();digest=hashlib.sha256(json.dumps(source,sort_keys=True).encode()).hexdigest()
(REPORTS/'source_manifest.json').write_text(json.dumps({'sha256':digest,'files':source},indent=2)+'\n')
result_path=REPORTS/'results.json';results=json.loads(result_path.read_text()) if args.only and result_path.exists() else {}
for v in results.values():
 if v.get('source_sha256')!=digest:v['stale']=True
def tool(name):
 bindir=os.environ.get('OSS_CAD_BIN');path=str(Path(bindir)/name) if bindir else shutil.which(name)
 if not path or not Path(path).is_file():raise RuntimeError('Missing '+name+': set OSS_CAD_BIN or PATH')
 return path
def run(name,command,timeout=120,expected_failure=None):
 start=time.monotonic()
 try:
  r=subprocess.run(command,cwd=ROOT,text=True,capture_output=True,timeout=timeout);code=r.returncode;output=r.stdout+r.stderr
 except subprocess.TimeoutExpired as e:code=124;output='TIMEOUT\n'+str(e.stdout or '')+str(e.stderr or '')
 passed=(code!=0 and expected_failure in output) if expected_failure else code==0
 (REPORTS/(name+'.log')).write_text('$ '+' '.join(map(str,command))+'\n'+output)
 results[name]={'passed':passed,'seconds':round(time.monotonic()-start,3),'returncode':code,'source_sha256':digest,'stale':False}
 if expected_failure:results[name]['expected_diagnostic']=expected_failure
 result_path.write_text(json.dumps(results,indent=2)+'\n');print(name,'PASS' if passed else 'FAIL',flush=True)
 if not passed:raise RuntimeError(name+' failed; see integration/reports/'+name+'.log')
def selected(name):return not args.only or name in args.only
rtl=[str(f.relative_to(ROOT)) for folder in ['rtl','integration/rtl'] for f in sorted((ROOT/folder).glob('*.v'))]
helpers=[str(f.relative_to(ROOT)) for f in sorted((ROOT/'integration/tb').glob('*.v')) if not f.name.endswith('_tb.v')]
for tb in sorted((ROOT/'tb').glob('*_tb.v'))+sorted((ROOT/'integration/tb').glob('*_tb.v')):
 name=tb.stem
 if not selected(name):continue
 with tempfile.TemporaryDirectory(prefix='signalforge-test-') as temp:
  exe=str(Path(temp)/(name+'.vvp'))
  run(name+'_compile',[tool('iverilog'),'-g2012','-s',name,'-o',exe]+rtl+[str(tb.relative_to(ROOT))]+helpers+['tb/adc_model.v'])
  run(name,[tool('vvp'),exe])
  if name=='board_tb':run('board_alt',[tool('vvp'),exe,'+ALT=1'])
if selected('adc_defect_reproduction'):
 with tempfile.TemporaryDirectory(prefix='signalforge-baseline-') as temp:
  original=Path(temp)/'ads7253_serial.v';exe=str(Path(temp)/'baseline.vvp')
  with zipfile.ZipFile(ROOT/'integration/history/supplied_sources.zip') as z:original.write_bytes(z.read('integration/rtl/ads7253_serial.v'))
  run('adc_defect_compile',[tool('iverilog'),'-g2012','-s','ads7253_tb','-o',exe,str(original),'integration/tb/ads7253_tb.v']+helpers)
  run('adc_defect_reproduction',[tool('vvp'),exe],expected_failure='ADC SDI hold <5ns')
for name,script in [('host_protocol','test_protocol.py'),('host_scoreboard','check_rtl_stream.py')]:
 if selected(name):run(name,[sys.executable,'integration/software/'+script])
for mode in ['raw','dsp','alt']:
 if selected('host_'+mode):run('host_'+mode,[sys.executable,'integration/software/signalforge_host.py','--decode','integration/reports/'+mode+'_stream.bin','--output','integration/reports/'+mode+'_capture'])
if selected('host_demo'):run('host_demo',[sys.executable,'integration/software/signalforge_host.py','--simulate','--output','integration/reports/software_demo'])
versions={}
for name,flag in [('iverilog','-V'),('yosys','-V'),('nextpnr-ecp5','--version')]:
 r=subprocess.run([tool(name),flag],capture_output=True,text=True);versions[name]=(r.stdout+r.stderr).splitlines()[0]
versions['python']=sys.version
(REPORTS/'tool_versions.json').write_text(json.dumps(versions,indent=2)+'\n')
if args.implement:
 run('synthesis',[tool('yosys'),'-p','read_verilog '+' '.join(rtl)+'; synth_ecp5 -top signalforge_board_top -json integration/reports/board_synth.json; stat'],300)
 run('nextpnr',[tool('nextpnr-ecp5'),'--25k','--package','CABGA256','--speed','7','--seed','1','--json','integration/reports/board_synth.json','--lpf','integration/constraints/board.lpf','--textcfg','integration/reports/board.config','--report','integration/reports/timing.json','--detailed-timing-report'],600)
 run('implementation_audit',[sys.executable,'integration/check_implementation.py'])
 (REPORTS/'implementation_manifest.json').write_text(json.dumps({'source_sha256':digest,'files':source,'outputs':{n:sha(REPORTS/n) for n in ['board_synth.json','board.config','timing.json']}},indent=2)+'\n')
 run('external_sdc_capability',[tool('nextpnr-ecp5'),'--25k','--package','CABGA256','--json','integration/reports/board_synth.json','--lpf','integration/constraints/board.lpf','--sdc','integration/constraints/external_io_probe.sdc','--pack-only'],60,expected_failure='Unsupported SDC command')
if args.kicad:
 kicad=os.environ.get('KICAD_CLI') or shutil.which('kicad-cli');mac='/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli'
 if not kicad and Path(mac).exists():kicad=mac
 if not kicad:raise RuntimeError('KiCad CLI unavailable; set KICAD_CLI')
 board='hardware/SignalForge/SignalForge.kicad_pcb';before=sha(ROOT/board)
 run('kicad_drc',[kicad,'pcb','drc','--refill-zones','--schematic-parity','--severity-all','--exit-code-violations','--format','json','-o','integration/reports/kicad_drc.json',board],300)
 run('schematic_export',[kicad,'sch','export','netlist','--format','kicadxml','-o','integration/reports/schematic.xml','hardware/SignalForge/SignalForge.kicad_sch'])
 if sha(ROOT/board)!=before:raise RuntimeError('Hardware unexpectedly changed')
 versions['kicad']=subprocess.run([kicad,'version'],capture_output=True,text=True).stdout.strip()
 (REPORTS/'tool_versions.json').write_text(json.dumps(versions,indent=2)+'\n')
if selected('hardware_audit'):run('hardware_audit',[sys.executable,'integration/audit_hardware.py'])
if inputs()!=source:raise RuntimeError('Source changed during verification; rebuild required')
(REPORTS/'evidence_manifest.json').write_text(json.dumps({str(f.relative_to(REPORTS)):sha(f) for f in sorted(REPORTS.rglob('*')) if f.is_file() and f.name!='evidence_manifest.json'},indent=2)+'\n')
print('Verification finished. External I/O STA, physical CDC signoff and physical commissioning are separate gates.',flush=True)
