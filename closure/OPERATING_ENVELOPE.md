# Electrical qualification and operating envelope

December 11, 2026. **CONDITIONAL calculations; complete-board power signoff BLOCKED.** The executable numbers and assertions are in `reports/operating_envelope.json` and `scripts/calculate_envelope.py`. No rail, resistance, temperature, current or analog accuracy was physically measured. The original schematic, board and regulator values remain unchanged.

## ADC supply: a feasible external-source contract, not an established guarantee

A nominal 5 V ±5% source cannot meet the saved ADS7253 twice-reference mode. A possible board-preserving qualification is **5.35–5.45 V at J3**, including cable/source error, ripple and source overshoot. Limit total steady input current to **0.6000 A** and the entire +5VA branch to **0.1000 A**. These current ceilings are proposed restrictions, not predictions that the current FPGA implementation fits them. The existing `5V DC INPUT` label is insufficient to communicate this special supply requirement.

To make that source contract sufficient, the following must hold at the specified current and temperature:

| Loss term | Required maximum | Evidence status |
|---|---:|---|
| Common positive copper, J3/F1/Q1 to FB1 feed | 0.3100 Ω | Allocation informed by native-track extraction; not a certified bound |
| F1 hot resistance | 0.0500 Ω | Supplier bound/acceptance needed; 20 mΩ published cold value is nominal |
| Q1 hot on-resistance at actual gate voltage | 0.0500 Ω | Missing guarantee on AO4407A |
| FB1-to-U7 positive copper | 0.1800 Ω | Allocation; extracted single-path estimate 0.1559 Ω |
| FB1 hot/post-stress resistance | 0.0400 Ω | Candidate Murata family post-stress figure; confirm temperature condition |
| Ground-return offset | 0.0200 V | Required maximum; not extracted/verified |
| Additional analog ripple/transient excursion | ±0.0200 V | Required maximum, including local bead ringing |

The lower-bound calculation is `5.35 - 0.6*(0.310+0.050+0.050) - 0.1*(0.180+0.040) - 0.020 - 0.020 = 5.0420 V`. The upper bound is `5.45+0.020 = 5.4700 V`. This is inside the ADC/op-amp 5.0–5.5 V requirement **only if every allocation is established**. Cable loss is included at J3; ground loss is separately budgeted to U7 ground. Startup/reverse connection, brownout, inrush and fault behavior are outside this steady-state calculation. No PSU was selected, ordered or approved.

Q1 is a P-channel AO4407A with source on +5V_SYS, drain on the fused input, and gate pulled to ground through R24. AOS specifies maximum on-resistance at −6/−10/−20 V gate drive, not the approximately −5 V available here. Threshold voltage does not establish on-resistance. This is a **qualification gap**, not proof of malfunction. Obtain a hot bound at actual VGS/current, or evaluate an approved substitute. AO4409 is a same-pinout SOIC-8 candidate with a 12 mΩ maximum at −4.5 V/25°C; its hot bound and higher gate charge/inrush still need review. **No alternate was adopted and no hardware change was made.**

The internal reference is 2.495–2.505 V at 25°C; twice the upper value is **5.0100 V**, leaving **32.0 mV** below the conditional 5.0420 V supply minimum. This does not establish full-temperature headroom: ±10 ppm/°C drift and 8 ms settling are typical figures. The implemented 16 ms hold remains a conservative startup policy, not a guaranteed settling specification. TI must supply worst-case reference/startup limits or an agreed production characterization plan. Accurate conversion cannot be inferred from a passing digital reference-startup simulation.

## Regulator calculation correction and tighter procurement requirements

TI explicitly excludes line/load regulation from its initial FB accuracy. The earlier divider-only report also omitted FB current. This review adds a conservative **±100 nA × Rtop** term. At 1% total resistor error, U8 becomes **3.1656–3.4544 V**, U9 **2.3839–2.6311 V**, and U10 **1.0613–1.1446 V**, before other effects. The 3.3 V upper allowance shrinks from the previously stated 20.7 mV to **10.6 mV**; the auxiliary upper calculation exceeds 2.625 V. These are worst-case screens, not measured failures.

The review BOM nominates the same resistance values in Vishay TNPW0603 **0.1%, 10 ppm/K** parts for R25/R27/R28/R29/R30/R31. Supplier order-code confirmation is pending. A **0.3% total error** allocation covers initial error, film temperature 0–70°C, 8,000 h general-operation drift and solder allowance in the stated dry, controlled environment. It is not a lifetime/humidity qualification or permission to use any 0.1% resistor regardless of TCR. Nominal values and routing are unchanged.

| Rail | Tight-resistor DC calculation, including FB leakage | Extra negative / positive allowance | Conditional load-pin envelope | Device range |
|---|---:|---:|---:|---:|
| 3.3 V | 3.1995–3.4179 V | 40 / 30 mV | 3.1595–3.4479 V | 3.135–3.465 V |
| 2.5 V | 2.4070–2.6061 V | 25 / 15 mV | 2.3820–2.6211 V | 2.375–2.625 V |
| 1.1 V | 1.0654–1.1402 V | 15 / 10 mV | 1.0504–1.1502 V | 1.045–1.155 V |

The extra allowances must absorb **all** excluded line/load effects, ripple, transients, bead/copper/return losses and thermal effects. They are acceptance limits, not established regulator performance. TI's line/load figures do not provide the missing full-application worst-case guarantee. The 2.5 V/1.1 V remaining reserves are small.

`reports/power_copper_paths.json` estimates positive-rail series paths using 30 µm minimum copper at 70°C, 20 µm via plating and 1.6 mm via length. It idealizes touching-copper junctions/pads, excludes parallel-path sharing and return planes, and is **not a certified PDN solution**. Estimated regulator-output-to-FPGA paths are about **0.519–0.548 Ω on 3.3 V**, **0.384–0.406 Ω on 1.1 V**, and **0.294–0.341 Ω plus FB2 on auxiliary**. These values make an arbitrary 1 A rail-load assumption indefensible. For scale, 100 mA through 0.4 Ω gives 40 mV, larger than the allocated 1.1 V negative budget. This does not prove the actual shared-network voltage drop at the actual load.

**Required closure:** vendor ECP5 power estimation using this mapped design, clocks, real activity and grade/PVT; a DC network/return and transient analysis using the manufacturer's copper/plating stack; compare voltages at every supply pin with the budgets above. U8/U9/U10 sense near their local output networks, not a guaranteed remote load voltage. If actual load violates those limits, the minimum corrective copper/feedback change must be identified and approved before implementation. Raising the external source cannot remove a regulated-rail distribution drop.

## Support components and startup

The component review CSV covers every native footprint, including DNP and bare pads. It distinguishes native specified parts, same-value candidates and unresolved ordering codes. XAL5030-222MEC fits the intended family/value and has 14.5 mΩ maximum DCR at 25°C. Its Isat/Irms information needs temperature and application interpretation; a typical saturation point is not a guaranteed peak-current limit. Capacitor voltage rating alone does not prove effective capacitance. For C40–C42, the TI nominal-22 µF filter qualification considers −50%/+20% effective capacitance; require **11–26.4 µF** for the selected local capacitor and evaluate total connected rail capacitance/ESR. Reference C28/C29 and FTDI regulator capacitors have separate requirements.

U8 PG enables U9/U10; the previous topology/first-order ramp review is reused. A source current limit, fuse, Q1 gate charging and MLCC inrush can invalidate an unloaded soft-start estimate. Require a startup model/fault review before release and scope verification on the first assembly. Total board current and efficiencies are not yet guaranteed by the FPGA internal-timing result.

For U13, require **FT232H silicon Revision C**, or a later revision explicitly confirmed equivalent for 3.3 V VREGIN. VREGIN/VCCD are connected to +3V3; VCCD is an input in this mode. The reviewed limits are 3.0–3.6 V VREGIN and 2.97–3.63 V VCCIO, with filtered PHY/PLL rails also checked under load. Exact silicon, EEPROM FIFO configuration, drive/slew, USB power detection and powered/unpowered-host cases require procurement and commissioning checks. No unconditional full-temperature sequencing or hot-socket signoff is asserted.

## Corrected BNC transfer and trigger assumptions

R17/R18 produce **VBIAS = 1.5625 V**. That is not the grounded-input ADC voltage. Each connected input has **40 kΩ series resistance and 10 kΩ to VBIAS**, followed by nominal unity buffers/filter stages. With a low-impedance source and clamps inactive:

`VADC = 0.2*VBNC + 0.8*VBIAS = 0.2*VBNC + 1.2500 V`.

Thus grounded BNC → nominal **code 1024**; open BNC → nominal **code 1280**. A −5 to +5 V source maps nominally to codes **204.8–1843.2**. Default trigger 2048 corresponds to approximately **+6.25 V at the BNC**, so it will not trigger a nominal ±5 V waveform. Existing `--trigger-level 1024` supports nominal zero crossings. Source impedance, bias/reference tolerances, op-amp offset and channel gain require two-point physical calibration.

The tested DSP/host subtraction of 2048 is a binary-midscale convention. It is **not calibrated BNC zero**; existing output is explicitly uncalibrated counts. No packet, DSP, default-trigger behavior or host source was changed. Earlier blanket statements associating zero input with 1280 are superseded by this connected/open-input distinction.

Primary sources and retrieval/qualification limits are indexed in `references/QUALIFICATION_SOURCES.md`. None of these calculations claim physical testing.
