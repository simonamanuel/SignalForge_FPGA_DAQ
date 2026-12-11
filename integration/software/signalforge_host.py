"""SignalForge packet decoder and D2XX acquisition CLI. ADC codes are uncalibrated."""
import argparse,binascii,csv,json,math,struct,time,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/"software"))
from spectrum import bin_frequency
from measurements import calculate_measurements
MAGIC=b"\xa5\x5a"
RATE=250000

def packet(seq,kind,payload,flags=0):
    h=struct.pack("<2sHBBQ",MAGIC,seq,kind,flags,payload)
    return h+struct.pack("<H",binascii.crc_hqx(h,65535))

def signed(x,bits):return x-(1<<bits) if x&(1<<(bits-1)) else x

class Decoder:
    def __init__(self):self.buffer=bytearray();self.last=None;self.crc_errors=0;self.sequence_gaps=0;self.discarded=0
    def feed(self,data):
        self.buffer.extend(data);out=[]
        while len(self.buffer)>=2:
            if self.buffer[:2]!=MAGIC:
                del self.buffer[0];self.discarded+=1;continue
            if len(self.buffer)<16:break
            raw=bytes(self.buffer[:16])
            if binascii.crc_hqx(raw[:14],65535)!=int.from_bytes(raw[14:],"little"):
                self.crc_errors+=1;del self.buffer[0];continue
            _,seq,kind,flags,payload=struct.unpack("<2sHBBQ",raw[:14]);del self.buffer[:16]
            if self.last is not None and seq!=((self.last+1)&65535):self.sequence_gaps+=1
            self.last=seq
            if kind not in range(1,9):raise ValueError("Unsupported packet type")
            row=dict(sequence=seq,kind=kind,flags=flags,payload=payload)
            if kind in (1,2):
                a=payload&65535;b=(payload>>16)&65535
                if a>4095 or b>4095:raise ValueError("Sample padding/alignment invalid")
                row.update(ch_a=signed(a,12) if kind==2 else a,ch_b=signed(b,12) if kind==2 else b,ticks=payload>>32)
            if kind==3:
                row.update(bin=payload&65535,real=signed((payload>>16)&0xffffff,24),imag=signed(payload>>40,24))
                if row['bin']>=1024:raise ValueError('Invalid FFT bin')
                row['frequency_hz']=bin_frequency(row['bin'],RATE)
                row['power']=row['real']**2+row['imag']**2
            out.append(row)
        return out
    def finish(self):
        if self.buffer:raise ValueError("Truncated packet at end of stream")

def simulated_frames(n):
    for i in range(n):
        a=round(2048+1200*math.sin(2*math.pi*1000*i/RATE));b=4095-a
        yield packet(i&65535,1,a|(b<<16)|((i*200)<<32))

def configuration_commands(filter_mode=0,channel='A',level=2048,falling=False):
    if filter_mode not in (0,1,2) or channel not in ('A','B') or not 0<=level<=4095:
        raise ValueError('Invalid acquisition configuration')
    return bytes([0x20,level&255,level>>8,0x40+filter_mode,0x50+(channel=='B'),0x60+bool(falling)])

def export(rows,prefix,label,configuration=None):
    prefix=Path(prefix);prefix.parent.mkdir(parents=True,exist_ok=True)
    samples=[x for x in rows if x['kind'] in (1,2)]
    with prefix.with_suffix('.csv').open('w',newline='') as f:
        w=csv.writer(f);w.writerow(['source','sequence','kind','ticks_50mhz','channel_a_counts','channel_b_counts'])
        for x in samples:w.writerow([label,x['sequence'],x['kind'],x['ticks'],x['ch_a'],x['ch_b']])
    prefix.with_suffix('.json').write_text(json.dumps({'source':label,'sample_rate_design_hz':RATE,'configuration':configuration,'timestamp_semantics':'FPGA record-emission clock ticks; not ADC aperture timestamps','records':rows},indent=2))
    bins=[x for x in rows if x['kind']==3 and x['bin']<=512]
    if bins:
        peak=max(x['power'] for x in bins) or 1
        points=' '.join(f"{40+x['bin']*920/512:.2f},{340-300*max(0,1+10*math.log10(max(x['power'],1)/peak)/100):.2f}" for x in bins)
        prefix.with_name(prefix.name+'_spectrum').with_suffix('.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 400"><rect width="1000" height="400" fill="white"/><text x="40" y="25">'+label+' — FPGA FFT, relative power; 0 to 125 kHz</text><polyline fill="none" stroke="#2165ad" points="'+points+'"/></svg>')
    if samples:
        def curve(key):
            values=[x[key] for x in samples[:1024]];return ' '.join(f'{40+i*920/max(1,len(values)-1):.2f},{260-v*200/4096:.2f}' for i,v in enumerate(values))
        prefix.with_suffix('.svg').write_text('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 400"><rect width="1000" height="400" fill="white"/><text x="40" y="30">'+label+' — uncalibrated ADC counts; channels A/B</text><polyline fill="none" stroke="#2165ad" points="'+curve('ch_a')+'"/><polyline fill="none" stroke="#ca6434" points="'+curve('ch_b')+'"/></svg>')
        vals=[x['ch_a']-(2048 if x['kind']==1 else 0) for x in samples]
        m=calculate_measurements(min(vals),max(vals),sum(vals),sum(v*v for v in vals),sample_count=len(vals),input_span=4096)
        print('Channel A measurements (counts):',{k.replace('_v','_counts'):v for k,v in m.items()})

class D2XX:
    def __init__(self,serial):
        import ftd2xx
        self.dev=ftd2xx.openEx(serial.encode())
        try:
            self.dev.setTimeouts(500,500)
            self.dev.setBitMode(0,0);self.dev.setBitMode(255,0x40);self.dev.setLatencyTimer(2)
            self.dev.setUSBParameters(65536,65536);time.sleep(.05);self.dev.purge(3)
        except Exception:
            self.dev.close();raise
    def write(self,b):
        if self.dev.write(b)!=len(b):raise IOError('Short command write')
    def read(self):return self.dev.read(min(4096,max(16,self.dev.getQueueStatus())))
    def close(self):self.dev.close()

def main():
    p=argparse.ArgumentParser(description=__doc__);g=p.add_mutually_exclusive_group(required=True)
    g.add_argument('--simulate',action='store_true');g.add_argument('--decode',type=Path);g.add_argument('--live',metavar='SERIAL')
    p.add_argument('--filter',type=int,choices=[0,1,2],default=0,help='0 bypass, 1 MA4, 2 MA8');p.add_argument('--channel',choices=['A','B'],default='A');p.add_argument('--trigger-level',type=int,default=2048);p.add_argument('--falling',action='store_true');p.add_argument('--samples',type=int,default=1024);p.add_argument('--output',default='capture');p.add_argument('--timeout',type=float,default=10);p.add_argument('--trigger',action='store_true');a=p.parse_args()
    if a.samples<1 or a.timeout<=0 or not 0<=a.trigger_level<=4095:p.error('samples/timeout must be positive; trigger level must be 0..4095')
    config=dict(filter_mode=a.filter,channel=a.channel,trigger_level=a.trigger_level,falling=a.falling,triggered=a.trigger)
    dec=Decoder();rows=[]
    if a.simulate:
        data=b''.join(simulated_frames(a.samples));rows=dec.feed(data);label='SOFTWARE SIMULATION (not physical measurements)'
    elif a.decode:
        with a.decode.open('rb') as f:
            while chunk:=f.read(37):rows.extend(dec.feed(chunk))
        label='RTL SIMULATION transcript (not physical measurements)'
    else:
        dev=D2XX(a.live);label='PHYSICAL DEVICE acquisition (uncalibrated counts)'
        try:
            dev.write(b'\x05');time.sleep(.2);dev.dev.purge(3);dev.write(configuration_commands(a.filter,a.channel,a.trigger_level,a.falling));dev.write(b'\x03' if a.trigger else b'\x01');deadline=time.monotonic()+a.timeout;processing=False
            while time.monotonic()<deadline:
                incoming=dec.feed(dev.read());rows.extend(incoming)
                if any(x['flags']&0xf8 for x in incoming):raise IOError('FPGA acquisition/transport status error')
                if a.trigger and not processing and any(x['flags']&4 for x in incoming):dev.write(b'\x04');processing=True
                if a.trigger and sum(x['kind']==3 for x in rows)>=1024:break
                if not a.trigger and sum(x['kind']==1 for x in rows)>=a.samples:break
            else:raise TimeoutError('Acquisition timed out (check clock, EEPROM FIFO mode, trigger)')
        finally:
            try:dev.write(b'\x02')
            finally:dev.close()
    if not a.live:dec.finish()
    if dec.crc_errors or dec.sequence_gaps:raise IOError(f'Corruption/gaps: {dec.crc_errors}/{dec.sequence_gaps}')
    export(rows,a.output,label,config if a.live else None);print(label,len(rows),'records')
if __name__=='__main__':main()
