"""Check mapped synchronizer chains and report internal timing / unclosed I/O scope."""
from pathlib import Path
import hashlib,json,re
root=Path(__file__).resolve().parents[1];p=root/'integration/reports'
m=json.loads((p/'board_synth.json').read_text())['modules']['signalforge_board_top']
drivers={}
for name,cell in m['cells'].items():
 if cell['type']=='TRELLIS_FF':
  for bit in cell['connections']['Q']:drivers[bit]=(name,cell)
checked=[]
for fifo in ['commands','output_fifo']:
 for pointer in ['rg','wg']:
  first=m['netnames'][fifo+'.'+pointer+'1'];second=m['netnames'][fifo+'.'+pointer+'2']
  assert len(first['bits'])==7 and len(second['bits'])==7
  for a,b in zip(first['bits'],second['bits']):
   d1=drivers[a];d2=drivers[b]
   assert d2[1]['connections']['DI']==[a]
   assert d1[1]['connections']['CLK']==d2[1]['connections']['CLK']
   assert d1[0]!=d2[0]
  assert first['attributes']['async_reg']=='true' and second['attributes']['async_reg']=='true'
  checked.append(dict(first=fifo+'.'+pointer+'1',second=fifo+'.'+pointer+'2',bits=7))
for name in ['sr','ur','usb_activity']:
 net=m['netnames'][name];a,b=net['bits'];assert drivers[b][1]['connections']['DI']==[a]
 checked.append(dict(first=name+'[0]',second=name+'[1]',bits=1))
t=json.loads((p/'timing.json').read_text())
assert len(t['fmax'])==2
for c,f in t['fmax'].items():assert f['achieved']>=f['constraint'],(c,f)
assert t['utilization']['TRELLIS_IO']['used']==28
io=[]
for net in t['detailed_net_timings']:
 for endpoint in net['endpoints']:
  if (net['event']=='<async>' or endpoint['event']=='<async>') and ('FTDI_' in net['net'] or 'ADC_' in net['net'] or 'FTDI_' in endpoint['cell'] or 'ADC_' in endpoint['cell']):
   io.append(dict(net=net['net'],from_cell=net['driver'],from_port=net['port'],from_event=net['event'],to_cell=endpoint['cell'],to_port=endpoint['port'],to_event=endpoint['event'],internal_delay_ns=endpoint['delay']))
paths=json.loads((p/'source_manifest.json').read_text())
for n,h in paths['files'].items():assert hashlib.sha256((root/n).read_bytes()).hexdigest()==h,n
out=dict(mapped_two_stage_synchronizers=checked,mapped_synchronizer_flops=62,internal_fmax_mhz=t['fmax'],utilization=t['utilization'],
 external_io_sta='NOT CLOSED: asynchronous I/O report endpoints; set_input_delay/set_output_delay unsupported by installed nextpnr; pad/board/clock-skew/PVT setup and hold signoff outstanding',
 cdc_physical_signoff='RTL behavior and distinct mapped chains checked; Gray bus skew/max-delay constraints, synchronizer placement/MTBF remain unqualified',io_internal_paths=io)
(p/'implementation_audit.json').write_text(json.dumps(out,indent=2)+'\n')
print('PASS implementation structure: 62 distinct two-stage synchronizer FFs; 28 package I/Os; both internal clock targets met; source hashes current')
print('External I/O timing and physical CDC signoff remain OPEN; path numbers are internal estimates, not board-interface slack.')
