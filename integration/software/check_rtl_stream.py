"""Independent scoreboard for bytes captured by the FT232H RTL behavioral model."""
from signalforge_host import *
import ast,collections
root=Path(__file__).resolve().parents[2]

def decode(name):
 d=Decoder();rows=[]
 with (root/'integration/reports'/name).open('rb') as f:
  while part:=f.read(13):rows+=d.feed(part)
 d.finish();assert d.crc_errors==0 and d.sequence_gaps==0
 assert all((x['flags']&0xf8)==0 for x in rows)
 return rows
raw=[x for x in decode('raw_stream.bin') if x['kind']==1]
assert len(raw)>=100
for i,x in enumerate(raw):
 assert x['ch_a']+x['ch_b']==4095
 if i:assert (x['ch_a']-raw[i-1]['ch_a'])%4096==37 and x['ticks']-raw[i-1]['ticks']==200
for mode,filter_mode,channel in [('dsp',0,'ch_a'),('alt',1,'ch_b')]:
 rows=decode(mode+'_stream.bin');filtered=[x for x in rows if x['kind']==2];fft=[x for x in rows if x['kind']==3]
 inputs=[tuple(map(int,line.split())) for line in (root/'integration/reports'/ (mode+'_input.txt')).read_text().splitlines()]
 assert len(inputs)==1024 and len(filtered)==1024 and len(fft)==1024
 for i,(a,b) in enumerate(inputs):
  assert a+b==4095
  if i:assert (a-inputs[i-1][0])%4096==37
 # Trigger threshold and the first retained sample must agree.
 if channel=='ch_a':assert inputs[0][0]>=2048 and (inputs[0][0]-37)%4096<2048
 else:assert inputs[0][1]<2048 and (inputs[0][1]+37)%4096>=2048
 centered=[(a-2048,b-2048) for a,b in inputs]
 for i,row in enumerate(filtered):
  for ch,k in [('ch_a',0),('ch_b',1)]:
   expected=(sum(x[k] for x in centered[max(0,i-3):i+1])>>2) if filter_mode else centered[i][k]
   assert row[ch]==expected,(mode,i,ch,row[ch],expected)
 # Reuse the supplied pure bit-exact FFT reference functions without running its file-generation code.
 tree=ast.parse((root/'scripts/generate_fft_data.py').read_text());functions=[n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name in ['bit_reverse','reference_fft']]
 env={'N':1024,'FRAC':16,'twiddles':[(round(math.cos(-2*math.pi*k/1024)*65536),round(math.sin(-2*math.pi*k/1024)*65536)) for k in range(512)]}
 exec(compile(ast.Module(body=functions,type_ignores=[]),'existing_fft_reference','exec'),env)
 expected=env['reference_fft']([x[channel] for x in filtered])
 for i,(x,y) in enumerate(zip(fft,expected)):
  assert (x['bin'],x['real'],x['imag'])==(i,*y),(i,x,y)
 bytype={x['kind']:x for x in rows if x['kind'] in [4,5,6,7]}
 assert len(bytype)==4
 for ch,k in [('ch_a',4),('ch_b',5)]:
  vals=[x[ch] for x in filtered];p=bytype[k]['payload'];q=bytype[k+2]['payload']
  assert (signed(p&4095,12),signed((p>>16)&4095,12),(p>>32)&4095)==(min(vals),max(vals),max(vals)-min(vals))
  assert signed(q&0xffffff,24)==sum(vals)
  assert q>>24==sum(x*x for x in vals)
 print('PASS end-to-end '+mode+': ADC serial samples, both channels, 100 raw pairs, 1024 filtered pairs, all 1024 FFT bins bit-exact, four measurement records, CRC/sequence/timestamps')
