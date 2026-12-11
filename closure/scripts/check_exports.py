"""Compare saved manufacturing coordinates with native PCB, without regenerating exports."""
from pathlib import Path
from collections import Counter
import json, re, hashlib
import wx
app=wx.AppConsole()
import pcbnew as pcb
root=Path(__file__).resolve().parents[2];hw=root/'hardware/SignalForge';fab=hw/'Manufacturing'
b=pcb.LoadBoard(str(hw/'SignalForge.kicad_pcb'))
def key(s,e,w):return tuple(sorted([s,e]))+(w,)
track_results=[]
for layer in ['F.Cu','In1.Cu','In2.Cu','In3.Cu','In4.Cu','B.Cu']:
 native=Counter()
 for t in b.GetTracks():
  if isinstance(t,pcb.PCB_VIA) or b.GetLayerName(t.GetLayer())!=layer:continue
  assert isinstance(t,pcb.PCB_TRACK),'Arc requires parser extension; do not claim verified'
  s,e=t.GetStart(),t.GetEnd();native[key((s.x,-s.y),(e.x,-e.y),t.GetWidth())]+=1
 gbr=fab/'Gerbers'/('SignalForge-'+layer.replace('.','_')+'.gbr')
 apertures={};function=None;ap=None;pos=None;region=False;found=Counter()
 for line in gbr.read_text().splitlines():
  if line.startswith('%TA.AperFunction,'):function=line.split(',')[1].split('*')[0]
  m=re.match(r'%ADD(\d+)C,([\d.]+)',line)
  if m:apertures[int(m[1])]=(function,round(float(m[2])*1e6))
  m=re.fullmatch(r'D(\d+)\*',line)
  if m:ap=int(m[1])
  if line=='G36*':region=True
  if line=='G37*':region=False
  m=re.fullmatch(r'X(-?\d+)Y(-?\d+)D0([123])\*',line)
  if m:
   nxt=(int(m[1]),int(m[2]));op=int(m[3])
   if op==1 and not region and ap in apertures and apertures[ap][0]=='Conductor':
    assert pos is not None
    found[key(pos,nxt,apertures[ap][1])]+=1
   pos=nxt
 missing=native-found;extra=found-native
 track_results.append(dict(layer=layer,native_segments=sum(native.values()),exported_conductor_segments=sum(found.values()),missing_segments=sum(missing.values()),extra_segments=sum(extra.values())))
drill_results=[]
for kind in ['PTH','NPTH']:
 native=Counter()
 if kind=='PTH':
  for t in b.GetTracks():
   if isinstance(t,pcb.PCB_VIA):
    p=t.GetPosition();native[(t.GetDrillValue(),p.x,-p.y)]+=1
 for f in b.GetFootprints():
  for p in f.Pads():
   if not p.GetDrillSize().x:continue
   k='NPTH' if p.GetAttribute()==pcb.PAD_ATTRIB_NPTH else 'PTH'
   if k==kind:
    assert p.GetDrillSize().x==p.GetDrillSize().y,'Slot needs parser extension'
    xy=p.GetPosition();native[(p.GetDrillSize().x,xy.x,-xy.y)]+=1
 tools={};tool=None;found=Counter()
 for line in (fab/'Drill'/('SignalForge-'+kind+'.drl')).read_text().splitlines():
  m=re.fullmatch(r'T(\d+)C([\d.]+)',line)
  if m:tools[int(m[1])]=round(float(m[2])*1e6)
  m=re.fullmatch(r'T(\d+)',line)
  if m:tool=int(m[1])
  m=re.fullmatch(r'X(-?[\d.]+)Y(-?[\d.]+)',line)
  if m:found[(tools[tool],round(float(m[1])*1e6),round(float(m[2])*1e6))]+=1
 # One-to-one matching avoids Python banker's rounding at KiCad half-micron ties.
 remaining=list(found.elements());missing=[];max_error=0
 for d,x,y in native.elements():
  choices=[(max(abs(x-u),abs(y-v)),i) for i,(dd,u,v) in enumerate(remaining) if dd==d and abs(x-u)<=1000 and abs(y-v)<=1000]
  if not choices:missing.append((d,x,y));continue
  error,index=min(choices);max_error=max(max_error,error);remaining.pop(index)
 drill_results.append(dict(type=kind,native_holes=sum(native.values()),exported_holes=sum(found.values()),missing_holes=len(missing),extra_holes=len(remaining),coordinate_tolerance_per_axis_mm=.001,max_coordinate_error_mm=max_error/1e6))
def norm(file):return '\n'.join(s for s in file.read_text().splitlines() if 'CreationDate' not in s and 'G04 Created by' not in s)
duplicates=[dict(file=p.name,identical_except_creation_timestamps=norm(p)==norm(hw/p.name)) for p in (fab/'Gerbers').glob('*.gbr')]
thermal=[dict(reference=f.GetReference(),pad=p.GetNumber(),drill_mm=pcb.ToMM(p.GetDrillSize().x),x_mm=pcb.ToMM(p.GetPosition().x),y_mm=pcb.ToMM(p.GetPosition().y)) for f in b.GetFootprints() if f.GetReference() in ['U8','U9','U10'] for p in f.Pads() if p.GetDrillSize().x]
bga=next(f for f in b.GetFootprints() if f.GetReference()=='U11')
maskfile=fab/'Gerbers/SignalForge-F_Mask.gbr';aps={};ap=None;ref=None;flashes=set()
for line in maskfile.read_text().splitlines():
 m=re.match(r'%ADD(\d+)C,([\d.]+)',line)
 if m:aps[int(m[1])]=float(m[2])
 m=re.fullmatch(r'D(\d+)\*',line)
 if m:ap=int(m[1])
 m=re.fullmatch(r'%TO.C,([^*]+)\*%',line)
 if m:ref=m[1]
 if line=='%TD*%':ref=None
 m=re.fullmatch(r'X(-?\d+)Y(-?\d+)D03\*',line)
 if m and ref=='U11':
  assert abs(aps[ap]-.470)<1e-9
  flashes.add((int(m[1]),int(m[2])))
expected={(p.GetPosition().x,-p.GetPosition().y) for p in bga.Pads()}
assert len(expected)==256 and flashes==expected
bga_mask=dict(native_radial_override_mm=pcb.ToMM(bga.GetLocalSolderMaskMargin()),copper_pad_mm=.320,mask_opening_mm=.470,nominal_web_mm=.330,checked_flashes=len(flashes),status='PASS geometry; fabricator registration/tolerance acceptance outstanding')
out=dict(track_comparison=track_results,drill_comparison=drill_results,root_gerber_duplicates=duplicates,regulator_exposed_pad_pth=thermal,
 bga_mask=bga_mask,
 limits='Checks line conductor primitives and all round drill coordinates, not complete CAM polygon/mask/zone connectivity. Native saved clean DRC evidence is reused. Vendor CAM/netlist comparison still required.')
(root/'closure/reports/export_consistency.json').write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps(out,indent=2))
assert all(x['missing_segments']==x['extra_segments']==0 for x in track_results)
assert all(x['missing_holes']==x['extra_holes']==0 for x in drill_results)
print('PASS: saved conductor and round-hole export comparisons')
