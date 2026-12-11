"""Read-only KiCad pcbnew inventory; run with KiCad's bundled Python."""
import sys,json
import wx
app=wx.AppConsole()
import pcbnew as pcb
b=pcb.LoadBoard(sys.argv[1]);pins={};positions={}
for f in b.GetFootprints():
 ref=f.GetReference();positions[ref]=[f.GetPosition().x,f.GetPosition().y,f.GetOrientationDegrees(),f.GetLayerName()]
 pins[ref]={}
 for p in f.Pads():
  n=p.GetNumber();net=p.GetNetname()
  if n in pins[ref] and pins[ref][n]!=net:raise RuntimeError('Split pad-number net')
  pins[ref][n]=net
tracks=list(b.GetTracks());vias=[x for x in tracks if isinstance(x,pcb.PCB_VIA)]
out={'copper_layers':b.GetCopperLayerCount(),'footprints':len(pins),'routing_objects':len(tracks),
 'tracks':len(tracks)-len(vias),'vias':len(vias),'pins':pins,'positions':positions,
 'min_trace_mm':min(pcb.ToMM(x.GetWidth()) for x in tracks if not isinstance(x,pcb.PCB_VIA)),
 'min_via_mm':min(pcb.ToMM(x.GetWidth(pcb.F_Cu)) for x in vias),'min_drill_mm':min(pcb.ToMM(x.GetDrillValue()) for x in vias)}
with open(sys.argv[2],'w') as f:json.dump(out,f,indent=2)
