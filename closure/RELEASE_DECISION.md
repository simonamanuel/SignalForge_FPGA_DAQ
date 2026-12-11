# SignalForge — final pre-fabrication closure decision

**December 11, 2026. Manufacturing release: BLOCKED.** The project is suitable for independent engineering and manufacturer DFM review. Fabrication/assembly authorization has not been granted. Remaining power-delivery/component evidence, vendor external timing and manufacturer process approvals are essential. The PCB has not been fabricated, assembled or physically tested.

This closure preserves the entire prior engineering baseline. There were **no RTL, host-software, pin-constraint, schematic, PCB, placement, routing or manufacturing-export changes**. The approved internal-reference controller (`0x8240`,16ms startup hold) remains in place. Existing successful verification was reused after dependency/hash validation; no full regression, synthesis/PnR or KiCad DRC was repeated.

## Actual corrections and completed work

- Corrected regulator calculations to include FB-pin leakage and identify excluded line/load effects. With the former 1% resistor assumption, the auxiliary upper screen is 2.6311 V, above 2.625 V; the 3.3 V upper allowance is 10.6 mV before other effects. These are calculated worst-case screens, not measured failures.
- Established a **conditional** ADC supply contract:5.35–5.45V at J3, ≤0.6000A total/≤0.1000A analog current, with explicit component/copper/return/transient acceptance limits. Those limits calculate5.0420–5.4700V at U7. Q1/F1 hot behavior, actual current and copper/return bounds are not yet guaranteed, so this is not a qualified complete-board operating envelope.
- Nominated same-value 0.1%/10ppm feedback resistors and defined a 0.3% total-error qualification budget. Calculated envelopes fit the specified rail ranges **if** the additional per-rail voltage budgets are met. No resistor values were changed and no component order was made.
- Identified the AO4407A gate-voltage qualification gap. Prepared a same-footprint AO4409 candidate for review; did not substitute it or alter the PCB.
- Corrected the BNC transfer:1.5625V bias passes through the40kΩ/10kΩ input network. Grounded low-impedance BNC gives nominal 1.2500 V/code**1024**; open input gives code**1280**. Default trigger 2048 corresponds nominally to +6.25 V BNC input. Existing raw-code trigger controls support 1024; binary-midscale DSP centering remains unchanged and uncalibrated.
- Extracted approximate positive-rail copper resistance paths. Long .15/.20 mm power routes require actual FPGA activity/load and PDN analysis; source voltage alone cannot establish regulated load-pin voltages.
- Prepared a 224-reference assembly qualification CSV with native values/footprints, candidate MPNs, DNP/no-part handling and exact remaining qualifications. **178 references are CONDITIONAL, 31 BLOCKED, 15 PASS/no-population**; this is a review BOM, not a complete procurement approval.
- Prepared a manufacturer-facing stack/process/CAM/assembly request and a vendor timing/CDC handoff. No supplier contact, approval, publication or purchase occurred.

## Dispositions and verification evidence

| Area | Disposition | Evidence and scope |
|---|---|---|
| Existing implementation/source preservation | PASS | All 117 implementation inputs and original release manifest dependencies validated; original 362-file baseline preserved |
| Digital acquisition/DSP/FFT/ADC/FTDI/host simulations | PASS within prior test scope | Prior current-source 15-stage targeted campaign retained; unchanged core/FTDI/CDC and 14 host tests reused from matching historical dependencies; not rerun here |
| FPGA synthesis/PnR/internal timing | PASS within existing implementation model | Reused LFE5U-25F/CABGA256/speed7 reports;53.7346MHz and107.7586MHz Fmax for50/60MHz; not external-I/O signoff |
| CDC logical checks | PASS, bounded scope | Existing 40-step independent-clock FIFO safety and step 30 non-vacuity/wrap cover; no unbounded proof claimed |
| CDC physical timing/MTBF | CONDITIONAL / BLOCKED | Reused 28 Gray crossings and 62 mapped synchronizerFFs. Model delay 1.6870 ns/skew 0.9810 ns/resolution 14.5097 ns; vendor PVT/metastability characterization and reliability target missing |
| ADS7253 supply/reference | CONDITIONAL | Executed netlist-linked calculations and explicit source/loss contract; hot-loss/full-temperature reference/settling guarantees absent |
| FPGA power delivery | BLOCKED | Approximate series paths expose limited voltage-drop budget; vendor workload current and full positive/return PDN analysis needed |
| FTDI external setup/hold | BLOCKED |70actual endpoint handoff; negative conditional margins are not confirmed violations. Qualified ECP5 pad/clock/load/PVT and latestFTDI requirements absent |
| Saved KiCad DRC/connectivity/parity | PASS under inherited settings | Exact unchanged board; reused native result 0 violations/0 unconnected/0 electrical parity findings. No new DRC run |
| Saved manufacturing coordinate consistency | PASS for executed comparisons |1,732line-track primitives,338PTH+4NPTH holes,202SMD placements,256BGA mask openings match native data; not complete CAM/netlist/SI proof |
| Stack/process/assembly/BOM release | BLOCKED | Written manufacturer acceptance and component qualification incomplete |
| Physical functionality/accuracy | BLOCKED / not tested | No assembled PCB exists |

Newly executed checks:48 regulator corner combinations; schematic-linked transfer/KCL and conditional source/rail arithmetic; native read-only manufacturing/copper extraction; saved Gerber conductor, round-hole, placement and BGA-mask comparisons; BOM/timing/CDC handoff generation; source/evidence/archive hash validation. Logs and machine-readable reports are under `closure/reports/`.

The first drill comparison used a rounding rule inconsistent with half-micron export ties. That checker failed, was corrected to one-to-one matching within 0.001 mm per axis and then passed, with maximum observed error 0.0005 mm. The initial diagnostic is retained under `closure/history/`; it was not a PCB defect. No failed engineering result was relabeled a pass.

The native DRC severities still ignore footprint-filter/type mismatch, missing courtyard, track-not-centered-on-via and tuning-profile geometry categories. The inherited expanded review found one J3 footprint-filter metadata warning. There are zero explicit exclusions. Mechanical/assembly approval of J3 remains required; “zero DRC” does not mean every possible category was enabled.

## Exact gates before fabrication can be authorized

1. **Power and component qualification:** establish actual mapped FPGA current/activity/PVT and DC/transient/return losses; demonstrate every rail at its load pins meets the stated limits. Qualify the J3 source and Q1/F1 hot drop, inrush/fault coordination, feedback resistor ordering codes/total error, effective capacitances, inductors and beads. Complete the 31 blocked reference entries and conditional supplier/mechanical approvals. If these calculations prove a hardware change necessary, identify the minimum affected components/nets/copper and obtain approval before modifying them. No proven unavoidable hardware correction has been implemented in this closure.
2. **Vendor external timing and CDC:** obtain supported industrial-grade ECP5 min/max pad/package/clock/load timing for the actual implementation, FTDI setup/hold/OE turnaround and ADC timing, and physical Gray/synchronizer constraints with a traceable reliability assessment. Reconcile the applicable latest FT232H datasheet. A different vendor-routed implementation must be separately adopted/verified; its result cannot sign off the current route. Existing negative sensitivity estimates cannot justify speculative delay/phase changes.
3. **Manufacturer acceptance:** accept an actual 6-layer stack/copper/plating/drill/mask process, standard via annulus/aspect ratio, BGA mask/assembly, 12 QFN thermal holes, USB impedance/return review, complete CAM/netlist check, assembly BOM and orientation/mechanical review. Obtain written approvals tied to supplied file hashes. The prepared review request has not been sent and no manufacturer approval is asserted.

These gates can be pursued before a physical board exists. If a first prototype is authorized while a gate remains open, that requires an explicit, documented risk acceptance; this report supplies no such authorization. No physical measurement is demanded as an impossible prerequisite to making the first prototype, but unsupported design assumptions cannot be described as closed.

## What specifically requires an assembled PCB

Current-limited first power-up; rail/ripple/droop/overshoot/ramp and thermal measurements; reference settling across startup/reset/brownout; actual clock jitter and ADC/FTDI waveforms; FPGA configuration/JTAG/USB enumeration; sustained acquisition/backpressure/reset tests; analog gain/offset/noise/channel alignment and per-channel calibration. These are commissioning requirements after prototype fabrication. Short functional testing cannot replace vendor timing or prove long-term MTBF.

## Review package and provenance

Start with `closure/OPERATING_ENVELOPE.md`, `closure/TIMING_CDC_HANDOFF.md`, `closure/dfm/MANUFACTURER_REVIEW_REQUEST.md`, and `closure/procurement/ASSEMBLY_QUALIFICATION.csv`. Reproduction commands and changes are in `closure/RUNBOOK.md` and `closure/CHANGES.md`.

The implementation digest remains `f193d6615cef62a21f5646363f06b5cb63a30cb2a4686982be4a710b7a347d67`. PCB SHA-256 remains `12706a5277bf1ee1ea003d4eaba58ce814957294f5eabd68d49a64d414ed6e72`. The new closure manifest binds the added analyses and all delivered bytes; original manifests/logs remain historical evidence. Earlier electrical statements omitting leakage or equating grounded BNC zero with 1280 are superseded here. No physical functionality or measurements are claimed.
