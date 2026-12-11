![SignalForge KiCad PCB](images/SignalForge_3D_Top_Angled.png)

# SignalForge - FPGA Data Acquisition System

SignalForge is a dual-channel mixed-signal data acquisition design that connects analog front-end circuitry and an ADS7253 ADC to a Lattice ECP5 FPGA, with an FT232H USB interface and Python host software. The project covers six-layer PCB design, RTL acquisition and DSP processing, clock-domain transport, software protocol handling, FPGA implementation, and a desktop enclosure concept.

**Project status (December 11, 2026):** The digital design has been verified in simulation and routed against the target FPGA's two *internal* clock requirements. The PCB passes the recorded KiCad DRC/connectivity checks under its saved severity settings. **Manufacturing release remains blocked** pending power-delivery/component qualification, vendor-qualified external ADC/FTDI timing and physical CDC signoff, and written manufacturer process/assembly acceptance. The board has not been fabricated or physically tested. The enclosure is a preliminary mechanical CAD concept, not an approved production housing.

## System design

```mermaid
flowchart LR
  IN[Dual BNC inputs] --> AFE[Analog conditioning]
  AFE --> ADC[ADS7253 dual ADC]
  ADC --> FPGA[ECP5 FPGA: capture, trigger, DSP, FFT]
  FPGA --> CDC[Clock-domain FIFO]
  CDC --> USB[FT232H USB FIFO]
  USB --> HOST[Python host, decoding and exports]
```

| Subsystem | Implementation |
|---|---|
| Analog | Dual front ends with two BNC inputs; ADS7253 ADC |
| FPGA | Lattice LFE5U-25F-7BG256I, 50 MHz acquisition and 60 MHz FTDI clock domains |
| Processing | Acquisition, trigger, filtering, FFT, measurements and packet framing |
| USB | FT232H synchronous FIFO interface |
| Software | Python protocol/host tools, simulation and export utilities |
| PCB | 140 × 100 mm, six-layer KiCad board with a 124 × 84 mm mounting-hole pattern |
| Enclosure | Rev B 156 × 128 × 42.5 mm desktop housing concept, based on exported PCB STEP geometry |

The approved ADS7253 controller configures the ADC's **internal references (`CFR 0x8240`)** and applies a **16 ms startup hold**. The 0–5 V nominal input range depends on qualifying the ADC supply and reference envelope; it is not yet guaranteed under all operating conditions.

## Engineering verification

- **RTL/integration:** existing regression suites and targeted board-level simulation passed within documented scenarios, including end-to-end behavioral ADS7253-to-host checks, packet decoding, FFT bins, FIFO stalls and reset recovery.
- **Software:** 14 Python protocol/unit tests passed in the archived engineering campaign.
- **FPGA implementation:** Yosys/nextpnr-ecp5 routed the design on LFE5U-25F CABGA256 speed grade 7. Final reported Fmax is **53.7346 MHz** (50 MHz acquisition target) and **107.7586 MHz** (60 MHz FTDI target). These values **do not** constitute external-I/O setup/hold closure.
- **PCB:** the last saved native KiCad DRC reported zero electrical violations, zero unconnected items and zero schematic-parity findings under inherited rule severities. An expanded review identified a J3 footprint-filter metadata warning. A manufacturer review is still required.
- **Manufacturing closure:** the source was frozen and successful evidence reused after dependency/hash checks. The final closure identifies **31 blocked, 178 conditional and 15 passed/no-population** component-qualification entries—not a procurement-ready BOM.

Documentation: [Release decision](closure/RELEASE_DECISION.md) · [Operating envelope](closure/OPERATING_ENVELOPE.md) · [External timing / CDC handoff](closure/TIMING_CDC_HANDOFF.md) · [Manufacturer DFM request](closure/dfm/MANUFACTURER_REVIEW_REQUEST.md).

## Mechanical enclosure — Revision B

| Rev B — closed housing | Rev B — cover removed (exploded CAD view) |
|:---:|:---:|
| ![SignalForge Rev B enclosure — closed 3D CAD model](images/SignalForge_Enclosure_RevB_Closed.jpg) | ![SignalForge Rev B enclosure — lid raised above base in 3D CAD](images/SignalForge_Enclosure_RevB_Exploded.jpg) |

*Rendered from the actual Revision B enclosure CAD meshes. The images show the case concept, not a fabricated device; the populated PCB is omitted from these views.*

The enclosure was fitted against an exported KiCad STEP assembly containing 205 available solids. The CAD includes a removable lid, four mounting standoffs, two front BNC openings, a rear USB opening, side power-cable entry and ventilation. The BNC opening axes were updated to match the exported component geometry. The available solids showed no hard interference in the recorded model check.

**Unresolved fit requirements:** the USB-B connector body was absent from the exported assembly, so the USB aperture remains provisional; BNC cable mating reach/rotation, power cable strain relief, fasteners, thermal performance, and missing STEP bodies still need verification. The Rev B models are **not fabrication-approved**.

- [Enclosure CAD, STEP, DXF, STL and assembly](enclosure/)
- [Enclosure engineering review](enclosure/SignalForge_Enclosure_RevB_Engineering_Review.pdf)
- [Enclosure geometry and checks](enclosure/SignalForge_RevB_Fitcheck.json)

## Repository layout

```text
design/          KiCad PCB, schematic sheets and libraries
rtl/             FPGA acquisition and DSP/FFT RTL
tb/              Core RTL testbenches
integration/     ADS7253/FT232H interface, clock crossing, board top, host tools and tests
software/        Additional data processing helpers
scripts/         Source data-generation scripts
signoff/         Latest focused electrical verification and tool limitations
closure/         Electrical release decisions, power/part/DFM qualification
manufacturing/   Prior PCB manufacturing outputs (subject to manufacturer acceptance)
verification/    Prior KiCad PCB verification evidence
enclosure/       Rev B desktop case CAD, drawings and mechanical fit documentation
portfolio/       Original presentation and case study
```

## Current limitations and next steps

**Do not fabricate solely on the strength of this repository.** Before authorizing PCB fabrication or assembly, establish bounded supply/load/PDN behavior, qualify components and source tolerances, obtain ECP5/FTDI external timing and physical CDC evaluation, and secure manufacturer DFM/stackup/BGA/assembly signoff. After hardware is built, measured rails, clocks, analog performance, USB operation, temperatures and reliability remain to be tested. Those physical measurements have **not** been performed.

The PCB design and digital/software verification are documented as engineering outcomes, not as proof of a commissioned instrument.

[Portfolio project page](https://simonamanuel.github.io/signalforge.html)
