# SignalForge pre-fabrication engineering signoff

**December 11, 2026 — local engineering review only.**

**Disposition: ready to submit for manufacturer DFM and engineering review; not cleared for unconditional fabrication or operation.** The remaining release gates are a guaranteed analog supply specification/component qualification and vendor-supported external setup/hold analysis. Neither gate requires a fabricated PCB to start. Physical testing is still required afterward. Nothing was published.

## Change and targeted verification

The saved ADC reference pins had no external DC source: U7.3 connects through R20 to C28/GND; U7.6 connects through R19 to C29/GND. REF5025 U5.6 only feeds C25 and the bias divider. The former CFR `0x8200` therefore selected an unavailable reference. Schematic and native PCB pad nets confirm this finding.

With the user's approval, the controller now sends **`0x8240`**, enabling the ADC's internal 2.5 V references while retaining the nominal 0–5 V input range and 32-clock dual-SDO interface. A **16 ms startup hold** gates ready/acquisition. This is twice the datasheet's 8 ms typical settling figure with 10 µF; it is a startup policy, **not a guaranteed analog settling maximum**. The existing 0.15 Ω/10 µF reference networks remain unchanged. The host's existing 200 ms reset wait covers the 100 ms board POR plus this hold.

Executed after the change:

- ADC test: configuration, full 16 ms hold, no early valid, 128 dual-channel frames, serial timing, overrun and reset — **pass**.
- Both board-level cases, including A/rising/bypass and B/falling/MA4 — **pass**. Each processed frame checks 1,024 filtered pairs, all 1,024 FFT bins, four measurement records, CRC and sequence continuity.
- Permanent-host-stall/common-reset recovery and host decoding/export of the new transcripts — **pass**.
- New synthesis, device place-and-route and mapped synchronizer audit — **pass**.

The nine unchanged core suites, existing FTDI/CDC behavioral suites, 14 host unit tests and native CAD checks were **reused**, not needlessly rerun. Their complete logs and source manifest are preserved in `integration/reports_baseline/`. Exact unchanged dependencies are listed in `signoff/reports/inherited_evidence.json`.

## External timing: evidence and limits

Actual routed JSON, SDF and detailed timing were extracted. An initial extraction reproduced the prior FPGA configuration byte for byte. After the approved correction, a new routed configuration and SDF were generated for the delivered RTL. `analyze_static_paths.py` analyzes **70 external timing endpoints** and the real CDC connections. `pcb_paths.json` contains native track/via connectivity and lengths for **20 critical PCB paths**, including both sides of clock resistor R60.

The PCB calculation uses **5.5–8 ps/mm**, full-thickness via allowances, 10 ps pad allowance, and an additional **0–0.5 ns R60 clock-threshold allowance**. These are documented assumptions, not a field-solver result. Critical outward path bounds are approximately 0.09–0.58 ns; the combined FTDI clock-source path plus R60 is bounded separately. Signal integrity, reflections and return-path discontinuities are not established by path length.

The analysis retains all launch/capture relationships: ADC data is sampled two 50 MHz cycles after falling-SCLK launch; FTDI inputs use its 60 MHz clock; write data/drive and OE are prepared two cycles before acceptance, while RD/WR strobes have one cycle. There are no new blanket false paths or timing-rule relaxations. `external_delay_requirements.json` supplies per-signal min/max input/output requirements referenced to a virtual FTDI package-pin clock, with PCB clock source latency kept separate.

**Complete external timing closure remains OPEN.** The installed nextpnr ECP5 model omits pad arcs and emits zero global-clock interconnect delay in SDF. Its SDC parser rejects external input-delay constraints. The vendor PIO-register timing table cannot be substituted for the actual fabric-register implementation. Qualified pad/package/clock insertion and PVT timing are unavailable in this workspace.

Consequently the following are **conditional sensitivity results**, using assumed 0–3 ns input/output pad delays, 0–6 ns external clock insertion, 0.25 ns uncertainty, and 0.462 ns same-domain clock skew where applicable:

| ADC check | Calculated bound | Requirement |
|---|---:|---:|
| SDI setup | 35.6022 ns | 5 ns |
| SDI hold | 35.9932 ns | 5 ns |
| CS to first SCLK fall | 35.7774 ns | 15 ns |
| Last SCLK fall to CS | 35.8802 ns | 15 ns |
| CS high | 55.8414 ns | 40 ns |
| SCLK high/low pulse | 35.8163 ns | 32 ns |
| SDO setup slack | +9.5401 ns | ≥0 |

These ADC bounds pass **within that assumed envelope**. They are not vendor STA slack. The FTDI sensitivity screen includes negative setup/hold cases, down to **−6.6602 ns hold**. This exposes the importance of missing minimum input/clock delays; it does **not** prove a physical violation. Exact missing-delay budgets are retained per endpoint. No speculative FTDI rerouting, input-delay element or clock-phase change was introduced to mask this uncertainty.

Before release, use a supported ECP5 timing flow to resolve external min/max setup/hold, I/O load/slew, clock insertion and jitter across the specified operating conditions. The FTDI primary indexed timing/DC tables were reviewed; direct PDF access was blocked, and the vendor's listed newer revision must be checked at final vendor review. Reference URLs and extracted numeric requirements are included.

## CDC review

The two FIFOs retain Gray pointers and distinct two-register synchronizers. Common reset assertion and per-domain synchronous release remain intact. Mapped inspection confirms **62 synchronizer flip-flops**. The executable post-route checks assert Gray-path maximum delay and bus-skew bounds below the smaller clock period minus 0.25 ns; they are actual checks on the routed model, **not unsupported SDC commands counted as applied**.

| Routed-model result | Value |
|---|---:|
| Largest Gray launch-to-first-stage delay | 1.6870 ns |
| Largest Gray bus-skew bound | 0.9810 ns |
| Smallest assumed synchronizer resolution budget | 14.5097 ns |

Placement locations and every crossing are recorded. A new multiclock formal check passes **40 global steps** on a 4-deep/8-bit instance with arbitrary independent clocks, write/read requests and synchronized reset release. It checks data order, blocked accesses and pointer behavior. A cover trace reaches nine writes/four reads and pointer wrap at step 30. An earlier 80-step attempt timed out and is retained as a timeout, not a pass.

This is bounded logical safety and model-based physical timing, **not unbounded proof, analog metastability simulation or numerical MTBF signoff**. Vendor ECP5 metastability coefficients and qualified PVT timing are missing; no invented MTBF number is reported. A physical prototype cannot prove the required MTBF or replace that analysis.

## Electrical compatibility and operating envelope

Feedback-divider calculations use TI's 0.7816–0.8224 V control envelope and **1% total resistor error over the intended temperature range**:

| Rail | Calculated steady-state envelope | Device range used |
|---|---:|---:|
| 3.3 V | 3.1757–3.4443 V | 3.135–3.465 V |
| 2.5 V auxiliary | 2.4096–2.6053 V | 2.375–2.625 V |
| 1.1 V core | 1.0689–1.1370 V | 1.045–1.155 V |

These conditional DC envelopes fit; transients, added ripple, bead/copper drops and thermal effects are excluded. The 3.3 V upper margin is only **20.7 mV** before those exclusions. Generic resistor values do not establish tolerance/temperature coefficient. Inductor saturation/DCR, ferrite current/DCR, capacitor derating/ESR and actual component MPNs require procurement qualification.

The ADC's twice-reference mode requires **+5VA at U7 to remain 5.0–5.5 V**; full-scale headroom must also account for actual reference tolerance (the internal reference can be 2.505 V at 25°C). A nominal 5 V ±5% input can already be 4.75 V before F1/Q1/FB1 losses, so it cannot guarantee this mode. Specify the source, load and maximum series drop; do not assume that changing reference selection fixes supply headroom. A qualified tighter/slightly higher external supply is a possible way to retain the board; no such supply qualification is claimed here.

The 3.3 V PG signal enables the core/auxiliary regulators. First-order soft-start calculations are consistent with the FPGA ramp requirement and configuration-bank-first topology. Real monotonic ramps, brownout and hot-socket behavior remain scope tests. Require FT232H revision C or later for its 3.3 V regulator-input mode, appropriate FIFO EEPROM configuration and qualified drive/slew settings.

The actual bias divider produces **1.5625 V**, nominal ADC code **1280**, not 2.5 V/midscale. The default trigger code 2048 is therefore above the zero-input bias. Calibration and trigger settings must reflect the real frontend transfer; no frontend or schematic change was made.

## Implementation and hardware preservation

LFE5U-25F, CABGA256, speed grade 7, seed 1: **53.7346 MHz** routed Fmax for the 50 MHz domain and **107.7586 MHz** for the 60 MHz domain. Usage: 8,683 combinational cells, 9,310 flip-flops, five block RAMs, six DSP multipliers, 28 user I/Os. No timing-allow-fail override was used. This is internal timing only.

All **68 hardware/manufacturing files remain byte-identical**, including the six-layer PCB. Its SHA-256 remains `12706a5277bf1ee1ea003d4eaba58ce814957294f5eabd68d49a64d414ed6e72`. The matching saved native KiCad result is reused: zero violations, unconnected items and electrical parity findings under existing settings. The inherited enabled-category review retains one J3 footprint-filter metadata warning. No hardware modification or manufacturing regeneration occurred.

Current tested implementation source digest: `f193d6615cef62a21f5646363f06b5cb63a30cb2a4686982be4a710b7a347d67`. Current manifests bind the implementation to that source; prior evidence is clearly separated. The runbook and machine-readable reports provide exact commands, assumptions, paths and provenance.

## Stopping point before fabrication

**Do now without hardware:** manufacturer DFM/stackup/process review; qualify component selections and the +5VA source/loss envelope; obtain vendor-supported external I/O timing and CDC/MTBF review. These are the remaining release gates. The available open-source model cannot provide an honest unconditional timing signoff, and arbitrary additional RTL changes would not supply the missing characterization.

**Requires an assembled PCB:** current-limited power-up; rail/ripple/ramp/thermal measurements; reference startup/settling; actual clock jitter and interface waveforms; configuration/JTAG/USB enumeration; sustained acquisition, stalls and reset recovery; analog gain, offset, noise, channel alignment and calibration. No physical functionality or measurements are claimed.
