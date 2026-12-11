"""Read-only series copper-path estimates, excluding plane return and pad spreading."""
from pathlib import Path
import json, heapq, math
import wx
app=wx.AppConsole()
import pcbnew as pcb
root=Path(__file__).resolve().parents[2]
b=pcb.LoadBoard(str(root/'hardware/SignalForge/SignalForge.kicad_pcb'))
fps={f.GetReference():f for f in b.GetFootprints()}
mm=pcb.ToMM
rho=.01724*(1+.00393*(70-20)) # ohm mm2/m, assumed copper at 70 C
cu=[i for i in range(pcb.PCB_LAYER_ID_COUNT) if pcb.IsCopperLayer(i) and b.GetEnabledLayers().Contains(i)]
def pad(ref,n): return next(p for p in fps[ref].Pads() if p.GetNumber()==n)
def path(a,z):
 pa,pz=pad(*a),pad(*z); net=pa.GetNetname();assert net==pz.GetNetname()
 graph={}; serial=0
 def edge(u,v,r,l=0):
  graph.setdefault(u,[]).append((v,r,l));graph.setdefault(v,[]).append((u,r,l))
 items=[t for t in b.GetTracks() if t.GetNetname()==net]
 junctions=set(); radii={}
 for t in items:
  if isinstance(t,pcb.PCB_VIA):
   p=t.GetPosition()
   for i in cu:
    if t.GetLayerSet().Contains(i):
     node=(p.x,p.y,i);junctions.add(node);radii[node]=max(radii.get(node,0),t.GetWidth()/2)
  else:
   for p in [t.GetStart(),t.GetEnd()]:
    node=(p.x,p.y,t.GetLayer());junctions.add(node);radii[node]=max(radii.get(node,0),t.GetWidth()/2)
 for t in items:
  if t.GetNetname()!=net:continue
  if isinstance(t,pcb.PCB_VIA):
   p=t.GetPosition();ls=[i for i in cu if t.GetLayerSet().Contains(i)]
   resistance=rho*.0016/(math.pi*mm(t.GetDrillValue())*.020)
   for i in ls:
    for j in ls:
     if i<j:edge((p.x,p.y,i),(p.x,p.y,j),resistance)
  else:
   s,e=t.GetStart(),t.GetEnd();length=mm(t.GetLength())
   dx,dy=e.x-s.x,e.y-s.y;den=dx*dx+dy*dy
   ns=[]
   for x,y,layer in junctions:
    if layer!=t.GetLayer():continue
    fraction=((x-s.x)*dx+(y-s.y)*dy)/den
    cross=abs((x-s.x)*dy-(y-s.y)*dx)/math.sqrt(den)
    if -1e-9<=fraction<=1+1e-9 and cross<=t.GetWidth()/2+radii[(x,y,layer)]+2:
     projected=(round(s.x+fraction*dx),round(s.y+fraction*dy),layer)
     ns.append((fraction,projected));edge((x,y,layer),projected,0)
   ns.sort()
   for (f0,n0),(f1,n1) in zip(ns,ns[1:]):
    l=(f1-f0)*length
    edge(n0,n1,rho*l/1000/(mm(t.GetWidth())*.030),l)
 # Join track endpoints inside every same-net pad, including THT pads.
 for f in fps.values():
  for p in f.Pads():
   if p.GetNetname()!=net:continue
   ns=[n for n in list(graph) if len(n)==3 and p.GetLayerSet().Contains(n[2]) and p.HitTest(pcb.VECTOR2I(n[0],n[1]))]
   for n in ns[1:]:edge(ns[0],n,0)
 for tag,p in [('S',pa),('T',pz)]:
  ns=[n for n in list(graph) if len(n)==3 and p.GetLayerSet().Contains(n[2]) and p.HitTest(pcb.VECTOR2I(n[0],n[1]))]
  for n in ns:edge((tag,),n,0)
 q=[(0,0,('S',))];ds={('S',):0};pr={}
 while q:
  d,_,u=heapq.heappop(q)
  if d!=ds[u]:continue
  if u==('T',):break
  for v,r,l in graph.get(u,[]):
   if d+r<ds.get(v,math.inf):
    ds[v]=d+r;pr[v]=(u,r,l);serial+=1;heapq.heappush(q,(d+r,serial,v))
 if ('T',) not in ds:return dict(source=a,sink=z,net=net,status='graph disconnected; needs plane/junction extraction, no resistance claimed')
 u=('T',);length=0
 while u!=('S',):u,r,l=pr[u];length+=l
 return dict(source=a,sink=z,net=net,resistance_ohm=ds[('T',)],track_length_mm=length,
  interpretation='Approximate single-path series resistance; parallel copper omitted, touching-copper junctions/pad spreading idealized. Not a certified resistance maximum or workload/PDN simulation.')
pairs=[(('J3','1'),('F1','2')),(('F1','1'),('Q1','5')),(('Q1','1'),('FB1','2')),(('FB1','1'),('U7','16'))]
for l,net in [('L1','+3V3'),('L2','/FPGA Core/FPGA_2V5_AUX'),('L3','+1V1')]:
 for p in fps['U11'].Pads():
  if p.GetNetname()==net and net!='/FPGA Core/FPGA_2V5_AUX':pairs.append(((l,'2'),('U11',p.GetNumber())))
pairs += [(('L2','2'),('FB2','2')),(('FB2','1'),('U11','G11')),(('FB2','1'),('U11','L7'))]
out=dict(assumptions=dict(copper_min_mm=.030,copper_temperature_C=70,rho_ohm_mm2_per_m=rho,via_plating_min_mm=.020,via_length_max_mm=1.6,
 status='Proposed fabrication acceptance assumptions, not supplied manufacturer guarantees; excludes GND return, pad spreading, thermal rise and load dynamics.'),paths=[path(a,z) for a,z in pairs])
(root/'closure/reports/power_copper_paths.json').write_text(json.dumps(out,indent=2)+'\n')
for p in out['paths']:print(p['source'],p['sink'],round(p.get('resistance_ohm',-1),6),'ohm',p.get('status',''))
