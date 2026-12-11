> Current revision: read `SIGNALFORGE_SIGNOFF_REPORT.md` and `signoff/RUNBOOK.md`. The complete prior campaign is retained in `integration/reports_baseline/`; current targeted evidence is under `signoff/reports/`.

# SignalForge local engineering baseline

This package is a pre-fabrication design and simulation baseline. It is not a physically tested DAQ. The six-layer hardware and manufacturing files are preserved byte for byte from the supplied archive. Current evidence is in `integration/reports/`; old evidence is archived in `integration/history/`.

## Reproduce verification

Use Python 3.9 or later, Icarus Verilog, Yosys with ECP5 support, nextpnr-ecp5 with the LFE5U-25F CABGA256 database, KiCad CLI, and a Python interpreter containing KiCad's `pcbnew` and `wx`. Exact versions used are recorded in `integration/reports/tool_versions.json`. Simulation and exports use Python's standard library. The optional live transport requires `ftd2xx` and the FTDI D2XX driver.

From the project directory on this Mac:

```sh
OSS_CAD_BIN=/Users/simon/Tools/oss-cad-suite/bin python3 integration/verify.py --implement --kicad
```

On another installation, put the OSS CAD binaries on PATH or set `OSS_CAD_BIN`. Set `KICAD_CLI` to the KiCad executable and `KICAD_PYTHON` to an interpreter with `pcbnew` and `wx`; the script defaults to the standard KiCad macOS paths. No hardware is saved by verification. Native zone refill is in memory, without `--save-board`. The ignored-category audit changes severities only on a disposable copy.

Affected checks can be rerun using `--only ads7253_tb ft232h_tb` or another named check. A partial run marks evidence from a different source digest stale. The complete `--implement --kicad` run is the release authority. Compiled test executables are temporary. Failure stops the campaign. Source and evidence manifests record actual hashes; no prior implementation is silently reused.

The SDC capability probe is expected to fail on the recorded nextpnr build. Its successful diagnostic test means the unsupported command was detected. It does **not** mean external timing passed. The old ADC negative control is likewise expected to fail the new hold-time check. Both have clearly named logs.

## Run the host application

```sh
python3 integration/software/signalforge_host.py --simulate --samples 1024 --output capture_demo
python3 integration/software/signalforge_host.py --decode integration/reports/dsp_stream.bin --output decoded_rtl
```

Outputs are CSV, JSON, and SVG waveform/spectrum files where corresponding records exist. Software simulation synthesizes sample data; the RTL transcripts come from the behavioral ADC/FTDI models. Neither is a physical measurement. ADC counts are uncalibrated. FFT frequency uses the 250,000 sample/s design rate and 1,024-point transform. The packet clock field is the time of record emission, **not** ADC aperture time; under backpressure it cannot reconstruct sampling jitter or aperture timing.

The live backend has been exercised with mocks only. After external timing signoff and eventual hardware commissioning, its invocation is:

```sh
python3 integration/software/signalforge_host.py --live DEVICE_SERIAL --trigger --filter 1 --channel B --trigger-level 2048 --falling --output physical_capture
```

The FT232H EEPROM must first be configured for asynchronous FIFO mode; the driver then selects synchronous FIFO with `SetBitMode(0xff, 0x40)`. Driver installation, EEPROM programming and physical USB operation are not performed by this package. No validated programming bitstream is supplied. `board.config` is the actual nextpnr text configuration, not a qualified board image.

## Interface contract

The ADS7253 startup frame sends CFR `0x8240`, then discards that frame. This selects internal 2.5 V references, straight binary, grounded negative input, twice-reference range, and 32-clock dual-SDO operation. SCLK is 12.5 MHz; both channels are sampled at the 250 ksample/s design rate. It is not a 1 Msample/s implementation. ADC ready gates acquisition reset after a 16 ms reference-settling hold. The hold is twice the datasheet typical settling time, not an analog guarantee. Standard board POR is 100 ms from the 50 MHz clock; testbenches shorten POR explicitly.

Commands are byte-oriented: `01` continuous arm, `02` stop, `03` triggered arm, `04` process retained frame, `05` common reset. `20` is followed by a little-endian 12-bit threshold in two bytes; `40/41/42` select bypass/MA4/MA8; `50/51` select A/B; `60/61` select rising/falling edge. Send configuration while idle. A partial threshold command expires after 50 ms. Commands are not acknowledged individually; periodic status and data are the observable response. Reset clears queues and can truncate an in-flight packet; the host waits 200 ms and purges before a new capture. Indefinite host stalls eventually stop acquisition and require reset. Finite buffers do not provide unlimited lossless acquisition.

Each packet is 16 bytes: magic `a5 5a`, sequence LE16, type, flags, payload LE64, CRC16 LE16. CRC-CCITT uses polynomial `0x1021`, initial value `0xffff`, over the first 14 bytes. Sequence wraps at 65,536. Payload types: 1 raw A/B and emission ticks; 2 signed filtered A/B and ticks; 3 bin LE16, signed real24, signed imag24; 4/5 channel A/B minimum12, maximum12, Vpp12 in zero-padded 16-bit slots; 6/7 signed sum24 plus unsigned energy36; 8 status ticks and FIFO occupancy. The FFT channel and filter are known from the requested configuration, not embedded in every FFT packet. Flags bits 0..7 are active, waiting-trigger, frame-ready, underflow, overflow, acquisition-overrun, ADC-overrun, halt. Spectrum values are fixed-point implementation outputs, not calibrated spectral amplitudes.

The asynchronous FIFOs require common reset assertion and synchronous release in each domain. FTDI reads reserve one downstream slot before RD is committed; the consuming FIFO must retain that slot until the RX pulse. The board satisfies this with a single producer and no earlier outstanding read. The PHY emits a one-cycle RX-valid pulse rather than a generic held ready/valid channel.

## Remaining signoff gates

External ADC and FTDI pad/PCB setup and hold, clock flight time/skew, PVT budgets, synchronizer placement/MTBF and Gray-bus physical skew remain open. Internal Fmax and RTL timing monitors do not substitute for those checks. Use a supported device timing flow and actual board-delay budgets before generating a commissioning image. Review supplies, references, clock startup, configuration flash, JTAG and USB EEPROM on assembled hardware with current-limited power. See the final engineering report for the exact verified scope.
