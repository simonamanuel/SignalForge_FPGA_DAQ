"""Verify fixed hardware hashes, native pad nets, LPF, vendor package and supplies."""
from pathlib import Path
import csv,hashlib,json,os,re,shutil,subprocess,sys,tempfile,xml.etree.ElementTree as ET
root=Path(__file__).resolve().parents[1];reports=root/'integration/reports'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
baseline=json.loads((root/'integration/history/input_manifest.json').read_text())
hardware={n:h for n,h in baseline.items() if n.startswith('hardware/')}
changed=[n for n,h in hardware.items() if not (root/n).is_file() or sha(root/n)!=h]
assert not changed,changed
kpython=os.environ.get('KICAD_PYTHON','/Applications/KiCad/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3')
if not Path(kpython).exists():raise RuntimeError('Set KICAD_PYTHON to a Python with pcbnew installed')
subprocess.run([kpython,str(root/'integration/snapshot_hardware.py'),str(root/'hardware/SignalForge/SignalForge.kicad_pcb'),str(reports/'pcb_snapshot.json')],check=True)
pcb=json.loads((reports/'pcb_snapshot.json').read_text());assert pcb['copper_layers']==6
assert pcb['min_trace_mm']>=0.15 and pcb['min_via_mm']>=0.40 and pcb['min_drill_mm']>=0.20
netlist=ET.parse(reports/'schematic.xml').getroot()
nets=netlist.findall('nets/net');pin={}
for net in nets:
 for node in net.findall('node'):pin[(node.get('ref'),node.get('pin'))]=net.get('name')
lpf=(root/'integration/constraints/board.lpf').read_text()
locations=dict(re.findall(r'LOCATE COMP "([^"]+)" SITE "([^"]+)";',lpf))
assert len(locations)==28 and len(set(locations.values()))==28
with (root/'integration/constraints/reference/official_ecp5_pinout.csv').open(newline='') as f:rows=list(csv.reader(f))
vendor={r[9]:r for r in rows[9:] if len(r)>9 and r[9] not in ('-','')}
audit=[]
for port,ball in locations.items():
 net=port.replace('FTDI_D[','FTDI_D').replace('DEBUG[','DEBUG_').replace(']','')
 assert pin[('U11',ball)]==net,(port,ball,pin[('U11',ball)])
 assert pcb['pins']['U11'][ball]==net
 row=vendor[ball];assert row[1].startswith(('PL','PR','PT','PB')),(ball,row)
 assert row[2] in ('0','2','7')
 if port.endswith('MHZ'):assert 'PCLK' in row[3],(port,row)
 audit.append(dict(port=port,ball=ball,net=net,function=row[1],bank=row[2],dual_function=row[3],io_voltage=3.3))
reserved={r[9] for r in vendor.values() if r[1] in ('TCK','TDI','TDO','TMS','PROGRAMN','INITN','DONE','CCLK','CSSPIN','CFG0','CFG1','CFG2')}
assert not set(locations.values())&reserved
for ball,row in vendor.items():
 function=row[1]
 if function.startswith('VCCIO') and ('U11',ball) in pin:assert pin[('U11',ball)]=='+3V3'
 if function=='VCC' and ('U11',ball) in pin:assert pin[('U11',ball)]=='+1V1'
 if function=='VCCAUX' and ('U11',ball) in pin:assert pin[('U11',ball)]=='/FPGA Core/FPGA_2V5_AUX'
for ball,net in [('N8','FLASH_CS_N'),('N9','FLASH_SCLK'),('N10','FPGA_CFG0'),('P10','FPGA_CFG1'),('R10','FPGA_CFG2')]:
 assert pin[('U11',ball)]==net,(ball,pin[('U11',ball)])
for ref,other in [('R47','GND'),('R33','+3V3'),('R46','GND')]:assert other in [pin[(ref,'1')],pin[(ref,'2')]]
for pad,net in [('9','+3V3'),('16','+5VA'),('11','ADC_CS_N'),('12','ADC_SCLK'),('10','ADC_SDI'),('13','ADC_SDO_A'),('14','ADC_SDO_B')]:
 assert pin[('U7',pad)]==net,(pad,pin[('U7',pad)])
for pad in ['12','24','46','39','40']:assert pin[('U13',pad)]=='+3V3'
for ref in ['D7','D8','D9','D10']:assert pin[(ref,'1')]=='GND'
settings=json.loads((root/'hardware/SignalForge/SignalForge.kicad_pro').read_text())['board']['design_settings']
ignored=[n for n,v in settings['rule_severities'].items() if v=='ignore']
assert settings['drc_exclusions']==[]
drc=json.loads((reports/'kicad_drc.json').read_text())
counts={n:len(drc[n]) for n in ['violations','unconnected_items','schematic_parity']};assert not any(counts.values()),counts
output=dict(hardware_files_unchanged=len(hardware),hardware_changes=changed,pcb_sha256=sha(root/'hardware/SignalForge/SignalForge.kicad_pcb'),
 native_drc=counts,ignored_checks=ignored,drc_exclusions=settings['drc_exclusions'],pin_audit=audit,
 copper_layers=pcb['copper_layers'],footprints=pcb['footprints'],routing_objects=pcb['routing_objects'],
 min_trace_mm=pcb['min_trace_mm'],min_via_mm=pcb['min_via_mm'],min_drill_mm=pcb['min_drill_mm'],configuration='CFG2:0=010 master SPI; no external user reset GPIO')
# Review ignored categories on an expendable full copy, never on baseline files.
cli=os.environ.get('KICAD_CLI','/Applications/KiCad/KiCad.app/Contents/MacOS/kicad-cli')
with tempfile.TemporaryDirectory(prefix='signalforge-ignored-review-') as temp:
 copy=Path(temp)/'SignalForge';shutil.copytree(root/'hardware/SignalForge',copy)
 pro=copy/'SignalForge.kicad_pro';config=json.loads(pro.read_text())
 for name in ignored:config['board']['design_settings']['rule_severities'][name]='warning'
 pro.write_text(json.dumps(config,indent=2))
 r=subprocess.run([cli,'pcb','drc','--refill-zones','--schematic-parity','--severity-all','--format','json','-o',str(reports/'ignored_checks_review.json'),str(copy/'SignalForge.kicad_pcb')],capture_output=True,text=True,timeout=180)
 (reports/'ignored_checks_review.log').write_text('Temporary-copy audit; ignored checks changed to warning only on the copy.\n'+r.stdout+r.stderr)
 assert r.returncode==0
 review=json.loads((reports/'ignored_checks_review.json').read_text())
 output['enabled_ignored_check_findings']=review['violations']+review['schematic_parity']+review['unconnected_items']
 assert not any(v['severity']=='error' for v in output['enabled_ignored_check_findings'])
 assert all(sha(root/n)==h for n,h in hardware.items())
(reports/'hardware_audit.json').write_text(json.dumps(output,indent=2)+'\n')
print('PASS hardware: unchanged native/manufacturing files; 28 LPF ports match schematic, PCB pads and vendor CABGA256; 6 copper layers; native DRC/parity zero')
print('Inherited ignored checks:',', '.join(ignored))
