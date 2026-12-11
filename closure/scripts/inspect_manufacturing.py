"""Read-only native PCB/export inventory. This is not a DRC or a Gerber render."""
from pathlib import Path
import csv, hashlib, json, math, collections, zipfile
import wx
app = wx.AppConsole()
import pcbnew as pcb

ROOT = Path(__file__).resolve().parents[2]
hw = ROOT / 'hardware/SignalForge'
boardfile = hw / 'SignalForge.kicad_pcb'
b = pcb.LoadBoard(str(boardfile))
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
mm = pcb.ToMM
fps = {f.GetReference(): f for f in b.GetFootprints()}
components = {}
for ref, f in sorted(fps.items()):
    components[ref] = dict(value=f.GetValue(), footprint=str(f.GetFPID().GetLibItemName()),
        x_mm=mm(f.GetPosition().x), y_mm=mm(f.GetPosition().y),
        rotation_deg=f.GetOrientationDegrees(), side='bottom' if f.IsFlipped() else 'top',
        attributes=int(f.GetAttributes()), dnp=bool(f.IsDNP()),
        pads=[dict(number=p.GetNumber(), net=p.GetNetname(),
            x_mm=mm(p.GetPosition().x), y_mm=mm(p.GetPosition().y),
            size_mm=[mm(p.GetSize().x), mm(p.GetSize().y)],
            drill_mm=[mm(p.GetDrillSize().x), mm(p.GetDrillSize().y)],
            layers=[b.GetLayerName(i) for i in p.GetLayerSet().Seq()]) for p in f.Pads()])
tracks = list(b.GetTracks())
vias = [t for t in tracks if isinstance(t, pcb.PCB_VIA)]
segments = [t for t in tracks if not isinstance(t, pcb.PCB_VIA)]
placement = []
seen = set()
for file in sorted((hw/'Manufacturing/Placement').glob('*.csv')):
    rows = list(csv.DictReader(file.open()))
    errors = []
    for row in rows:
        ref = row['Ref']; seen.add(ref)
        f = components[ref]
        # Existing KiCad export uses absolute X and inverted absolute Y, no auxiliary offset.
        checks = {'x':abs(float(row['PosX'])-f['x_mm'])<1e-5,
            'y':abs(float(row['PosY'])+f['y_mm'])<1e-5,
            'rotation':abs((float(row['Rot'])-f['rotation_deg']+180)%360-180)<1e-5,
            'side':row['Side']==f['side'], 'value':row['Val']==f['value'],
            'package':row['Package']==f['footprint']}
        if not all(checks.values()): errors.append(dict(reference=ref, checks=checks, exported=row, native=f))
    placement.append(dict(file=str(file.relative_to(ROOT)), rows=len(rows), mismatches=errors))
drills = collections.Counter()
for v in vias: drills[('via',round(mm(v.GetDrillValue()),6))] += 1
for f in fps.values():
    for p in f.Pads():
        if p.GetDrillSize().x:
            drills[('NPTH' if p.GetAttribute()==pcb.PAD_ATTRIB_NPTH else 'PTH',
                    round(mm(p.GetDrillSize().x),6),round(mm(p.GetDrillSize().y),6))] += 1
edges = [g for g in b.GetDrawings() if g.GetLayer()==pcb.Edge_Cuts]
edge_points = [(mm(p.x),mm(p.y)) for g in edges for p in (g.GetStart(),g.GetEnd())]
nets = {}
for net in ['+5V_IN','+5VSYS','+5VA','+3V3','+2V5','+1V1','USB_D+','USB_D-','USB_DP','USB_DM']:
    ts = [t for t in segments if t.GetNetname()==net]
    if ts:
        nets[net]=dict(total_track_mm=sum(mm(t.GetLength()) for t in ts),
            widths_mm=sorted(set(round(mm(t.GetWidth()),6) for t in ts)),
            layers=sorted(set(b.GetLayerName(t.GetLayer()) for t in ts)))
duplicates=[]
for p in (hw/'Manufacturing/Gerbers').glob('*'):
    other=hw/p.name
    if other.exists():duplicates.append(dict(name=p.name,identical=sha(p)==sha(other)))
z=hw/'SignalForge_Manufacturing_Final.zip'
zip_compare=[]
with zipfile.ZipFile(z) as archive:
    for n in archive.namelist():
        if n.endswith('/'):continue
        parts=Path(n).parts
        start=next((i for i,v in enumerate(parts) if v in ['Gerbers','Drill','Placement','Drawings']),None)
        if start is not None: target=hw/'Manufacturing'/Path(*parts[start:])
        else: target=hw/'Manufacturing'/Path(n).name
        zip_compare.append(dict(member=n,current_file=str(target.relative_to(ROOT)),
            present=target.is_file(),identical=target.is_file() and hashlib.sha256(archive.read(n)).hexdigest()==sha(target)))
bga=fps['U11'];bga_pads=list(bga.Pads())
bga_via_in_pad=[]
thermal_vias=[]
for v in vias:
    for ref in ['U11','U8','U9','U10']:
        for p in fps[ref].Pads():
            if p.HitTest(v.GetPosition()):
                item=dict(reference=ref,pad=p.GetNumber(),net=v.GetNetname(),x_mm=mm(v.GetPosition().x),y_mm=mm(v.GetPosition().y),drill_mm=mm(v.GetDrillValue()))
                (bga_via_in_pad if ref=='U11' else thermal_vias).append(item)
out=dict(pcb_sha256=sha(boardfile),footprints=len(fps),routing_objects=len(tracks),
    segments=len(segments),vias=len(vias),copper_layers=b.GetCopperLayerCount(),
    min_track_mm=min(mm(t.GetWidth()) for t in segments),
    min_via_diameter_mm=min(mm(v.GetWidth()) for v in vias),
    min_via_drill_mm=min(mm(v.GetDrillValue()) for v in vias),
    nominal_min_via_annulus_mm=min((mm(v.GetWidth())-mm(v.GetDrillValue()))/2 for v in vias),
    edge_segments=len(edges),edge_centerline_bbox_mm=[min(x for x,y in edge_points), min(y for x,y in edge_points), max(x for x,y in edge_points), max(y for x,y in edge_points)],
    components=components,placement=placement,not_in_smd_placement=sorted(set(fps)-seen),
    drills=[dict(type=k[0],dimensions_mm=list(k[1:]),count=v) for k,v in sorted(drills.items())],
    net_track_summary=nets,duplicate_root_gerbers=duplicates,legacy_manufacturing_zip=zip_compare,
    bga_via_centers_in_pads=bga_via_in_pad,regulator_via_centers_in_pads=thermal_vias,
    method='Read-only pcbnew inventory and exact CSV coordinates/values/package comparison. No board saved, no DRC rerun. Gerber equality is byte comparison, not CAM interpretation; drill slots/finished-hole tolerances need fab review.')
dest=ROOT/'closure/reports/manufacturing_inventory.json'
dest.write_text(json.dumps(out,indent=2)+'\n')
print(json.dumps({k:v for k,v in out.items() if k not in ['components','legacy_manufacturing_zip','duplicate_root_gerbers']},indent=2))
