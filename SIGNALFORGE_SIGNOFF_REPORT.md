# SignalForge — pre-fabrication engineering signoff

**December 11, 2026. Disposition: ready for manufacturer DFM/engineering review; hold unconditional fabrication release.** External FPGA I/O timing and the guaranteed analog supply envelope remain open. These can be addressed before a physical PCB exists. No hardware or manufacturing files were modified; nothing was published.

## Completed correction and tests

The actual PCB has no DC source connected to either ADC reference pin. The former external-reference setting was therefore incompatible with the saved wiring. With the user's approval, the RTL now enables the ADS7253's internal references using **CFR `0x8240`**, retaining the nominal 0–5 V range, and holds acquisition for **16 ms** after configuration. This exceeds the documented **8 ms typical** reference-settling time; it is not a guaranteed worst-case analog settling specification.

Executed targeted tests pass: configuration and the full settling hold, 128 dual-channel frames, serial timing, both board-level acquisition/processing cases, permanent-stall/reset recovery and decoding/export. The end-to-end scoreboards check 1,024 filtered sample pairs, every FFT bin, four measurement records, CRCs and sequence continuity per processed frame.

Unchanged acquisition/DSP/FFT RTL, FTDI PHY, FIFO and host-software tests were reused with exact dependency-hash checks; they were not unnecessarily repeated. Full prior evidence remains separate from the new results.

| New implementation result | Actual value |
|---|---:|
| 50 MHz domain routed Fmax | **53.7346 MHz** |
| 60 MHz domain routed Fmax | **107.7586 MHz** |
| Combinational cells / flip-flops | 8,683 / 9,310 |
| RAM blocks / DSP multipliers / user I/Os | 5 / 6 / 28 |

Synthesis and device-specific place-and-route pass without a timing-allow-fail override.

## External timing and CDC disposition

Native PCB extraction measured 20 connected critical paths. The static analysis traverses the actual routed SDF/netlist at 70 external endpoints and checks all 28 Gray-pointer crossings. Documented board assumptions are 5.5–8 ps/mm plus via/pad allowances and a separate R60 clock-delay allowance.

The ADC sensitivity screen has **35.6022 ns SDI setup**, **35.9932 ns hold**, and **+9.5401 ns SDO setup slack** within its stated pad/skew assumptions. The FTDI screen contains negative setup/hold cases under the assumed envelope. These are **conditional calculations, not proven physical violations or vendor STA slack**; working FTDI logic was retained.

Complete external closure cannot be signed off with this model: nextpnr omits pad arcs, emits zero global-clock route delay in SDF, and does not accept the required external-delay SDC. Per-signal external delay requirements and exact missing-delay budgets are supplied for a supported ECP5 timing flow. A generic PIO timing table cannot validate this mapped fabric-register design. The latest FTDI datasheet revision also needs final vendor review because direct PDF retrieval was blocked.

CDC structure retains 62 synchronizer flip-flops. Executed post-route model checks give a **1.6870 ns** maximum Gray delay, **0.9810 ns** bus-skew bound and **14.5097 ns** minimum assumed resolution budget. A 40-step multiclock formal safety check on a small FIFO instance passes; its coverage trace exercises reads, writes and pointer wrap. An earlier 80-step timeout is explicitly retained as a timeout. No unbounded proof or numerical MTBF is claimed: vendor metastability coefficients and qualified PVT timing are unavailable.

## Electrical findings and release gates

Calculated rail envelopes, assuming 1% **total** feedback-resistor error, are **3.1757–3.4443 V**, **2.4096–2.6053 V** and **1.0689–1.1370 V**. They fit the reviewed nominal device ranges, excluding ripple, transient and distribution losses. The 3.3 V upper margin is only **20.7 mV**. DC logic levels are conditionally compatible; component tolerances, drive/load conditions and ground noise still matter.

The selected ADC range requires **+5VA at U7 to stay 5.0–5.5 V**, with additional full-scale headroom for actual reference tolerance. A generic **5 V ±5%** input cannot guarantee this after fuse/FET/bead losses. Qualify the source/load/loss envelope and actual component MPNs before fabrication approval. Require FT232H revision C or later for 3.3 V regulator-input operation. The actual bias is **1.5625 V**, nominal code **1280**, so trigger and calibration settings must reflect it.

All **68 hardware/manufacturing files are byte-identical**. Matching prior native KiCad evidence is reused: zero violations, unconnected items and electrical parity findings under existing settings; one inherited J3 footprint-filter metadata warning remains in the expanded check.

**Before release, without a PCB:** complete manufacturer DFM/process review, supply/component qualification, and vendor-supported external timing/CDC review. **After assembly:** measure rails, ramps, ripple, thermal behavior, reference settling, clocks/interface waveforms, configuration/USB behavior, sustained acquisition and analog accuracy. Physical testing cannot replace STA or establish MTBF by itself.

See [technical findings](signoff/TECHNICAL_FINDINGS.md), [reproduction commands](signoff/RUNBOOK.md), and machine-readable evidence in `signoff/reports/`. Current implementation source digest: `f193d6615cef62a21f5646363f06b5cb63a30cb2a4686982be4a710b7a347d67`. **No physical functionality or measurements are claimed.**
