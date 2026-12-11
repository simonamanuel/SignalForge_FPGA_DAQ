import unittest
from signalforge_host import *
from unittest.mock import patch,MagicMock
class ProtocolTests(unittest.TestCase):
 def test_fragmented(self):
  data=b''.join(simulated_frames(100));d=Decoder();rows=[]
  for i in range(0,len(data),7):rows+=d.feed(data[i:i+7])
  d.finish();self.assertEqual(len(rows),100);self.assertTrue(all(x['ch_a']+x['ch_b']==4095 for x in rows))
 def test_corruption_resync(self):
  data=bytearray(b''.join(simulated_frames(3)));data[20]^=128;d=Decoder();rows=d.feed(b'noise'+data)
  self.assertEqual([x['sequence'] for x in rows],[0,2]);self.assertGreater(d.crc_errors,0);self.assertEqual(d.sequence_gaps,1)
 def test_truncation(self):
  d=Decoder();d.feed(packet(0,1,0)[:8]);self.assertRaises(ValueError,d.finish)
 def test_fft_signed(self):
  payload=7|(((-123)&0xffffff)<<16)|(((-456)&0xffffff)<<40)
  x=Decoder().feed(packet(1,3,payload))[0];self.assertEqual((x['bin'],x['real'],x['imag']),(7,-123,-456))
 def test_sample_alignment(self):self.assertRaises(ValueError,Decoder().feed,packet(0,1,65535))
 def test_wrap(self):
  d=Decoder();d.feed(packet(65535,1,0)+packet(0,1,0));self.assertEqual(d.sequence_gaps,0)
 def test_timeout(self):
  dev=MagicMock();dev.read.return_value=b''
  with patch('signalforge_host.D2XX',return_value=dev),patch('signalforge_host.time.sleep'),patch.object(sys,'argv',['test','--live','SIMULATION_MOCK','--timeout','0.0001']):
   self.assertRaises(TimeoutError,main)
 def test_short_write(self):
  d=D2XX.__new__(D2XX);d.dev=MagicMock();d.dev.write.return_value=0
  self.assertRaises(IOError,d.write,b'\x01')
 def test_configuration(self):
  self.assertEqual(configuration_commands(2,'B',0xabc,True),bytes([0x20,0xbc,0x0a,0x42,0x51,0x61]))
  for args in [(3,'A',1,False),(0,'C',1,False),(0,'A',4096,False)]:self.assertRaises(ValueError,configuration_commands,*args)
 def test_bad_fft_bin(self):self.assertRaises(ValueError,Decoder().feed,packet(0,3,1024))
 def test_cleanup_on_stop_failure(self):
  dev=MagicMock();dev.read.return_value=b''
  def write(b):
   if b==b'\x02':raise IOError('stop failed')
  dev.write.side_effect=write
  with patch('signalforge_host.D2XX',return_value=dev),patch('signalforge_host.time.sleep'),patch.object(sys,'argv',['test','--live','MOCK','--timeout','0.0001']):
   self.assertRaises(IOError,main)
  dev.close.assert_called_once()
 def test_export_and_measurements(self):
  import tempfile
  with tempfile.TemporaryDirectory() as d:
   pref=Path(d)/'capture';rows=Decoder().feed(b''.join(simulated_frames(32)))
   export(rows,pref,'UNIT TEST SIMULATION')
   with pref.with_suffix('.csv').open() as f:self.assertEqual(len(list(csv.reader(f))),33)
   self.assertEqual(len(json.loads(pref.with_suffix('.json').read_text())['records']),32)
   self.assertIn('<svg',pref.with_suffix('.svg').read_text())
 def test_empty_unknown_and_gap(self):
  self.assertEqual(Decoder().feed(b''),[])
  self.assertRaises(ValueError,Decoder().feed,packet(0,9,0))
  d=Decoder();d.feed(packet(0,8,0)+packet(2,8,0));self.assertEqual(d.sequence_gaps,1)
 def test_spectrum_export(self):
  import tempfile
  with tempfile.TemporaryDirectory() as d:
   pref=Path(d)/'fft';rows=Decoder().feed(packet(0,3,1|(100<<16)))
   self.assertEqual(rows[0]['power'],10000);self.assertEqual(rows[0]['frequency_hz'],250000/1024)
   export(rows,pref,'UNIT TEST SIMULATION');self.assertTrue((Path(d)/'fft_spectrum.svg').exists())
if __name__=='__main__':unittest.main()
