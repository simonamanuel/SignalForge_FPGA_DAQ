# External timing and CDC release handoff

**BLOCKED for unconditional external timing/MTBF signoff.** No RTL, timing exception, phase setting, pin assignment or implementation was changed during this closure. No repeated synthesis/PnR, behavioral regression or formal run was justified. The implementation source digest remains `f193d6615cef62a21f5646363f06b5cb63a30cb2a4686982be4a710b7a347d67`; routed config SHA-256 is `faa7e07098ac969f6fe4e6507ae9db5dc64cc58d9d2a202ae92c9360712f9cfe`.

## Evidence reused and conditions retained

The prior implementation has internal Fmax 53.7346 MHz for the 50 MHz domain and 107.7586 MHz for the 60 MHz domain. Those reports support **internal timing only**. Actual routed SDF/JSON/configuration and per-path findings remain under `signoff/reports/`. CSV handoffs under `closure/reports/` expose all **70 external endpoints** and **28 Gray launch-to-first-stage crossings**, including actual FF names and BEL locations. CSV conversion is newly executed; the timing analysis itself is reused.

ADS7253 SDI is prepared on the opposite controller phase from falling SCLK; SDO capture follows the modeled launch by two 50 MHz periods. Existing conditional screens include SDI setup/hold 35.6022/35.9932 ns against 5 ns requirements and SDO setup slack +9.5401 ns. These depend on the existing assumed pad, clock, board and uncertainty envelope, not qualified ECP5 pad/clock timing.

FT232H requirements in the reviewed official indexed tables are TCO 0–9 ns, input setup 7.5 ns, hold 0 ns, with OE asserted at least one cycle before RD. The current controller prepares bus data/drive/OE two cycles before acceptance and strobes one cycle before. The static screen accounts for those states; don't grant a blanket multicycle exception to every interface path. Conditional negative margins, including hold −6.6602 ns, are **sensitivity estimates, not confirmed physical violations**. Minimum pad delay and capture-clock insertion determine whether the hold screen is pessimistic or a real issue. No corrective phase/delay RTL is justified without those quantities.

PCB flight assumptions remain 5.5–8 ps/mm, full-board via-length allowance and 10 ps pad allowance; R60 has a separate 0–0.5 ns threshold-delay allowance. The FTDI CLKOUT package-pin-to-FPGA source latency is **0.3289–1.0504 ns** under this model. These are engineering allowances, not impedance/IBIS extraction. A final stackup or drive/slew choice that changes the delay bounds invalidates the affected timing calculations and requires their targeted rerun.

## Exact missing evidence

| Item | Missing information/action | Acceptance evidence |
|---|---|---|
| ECP5 input paths | Min/max package+PIO input arcs and actual register setup/hold across industrial speed-7 voltage/temp corners | Vendor-supported min/max slack for every named endpoint |
| ECP5 output paths | Actual fabric-register-to-PIO/package timing, clock-to-Q, OE enable/disable, load/drive/slew | Data/strobe timing and turnaround slack at external package pins |
| Clocking | Actual input/global clock insertion, skew, min/max duty cycle and jitter for both sources | Qualified related-clock setup/hold and pulse-width analysis |
| FT232H | Latest applicable datasheet revision, CLKOUT period/duty/jitter limits, data/control timing with selected silicon and EEPROM drive/slew/load | Traceable vendor requirements and source/load model |
| PCB | Fabricator dielectric/copper geometry, R60 tolerance/clock load, relevant vias, return discontinuities and signal loading | SI/flight bounds that replace or justify the current assumptions |
| CDC | Characterized inter-stage/Gray min/max timing at PVT; ECP5 metastability constants and required reliability target | Physical constraint report plus traceable MTBF calculation, or explicit vendor-qualified synchronizer requirement |

The installed nextpnr ECP5 SDF omits TRELLIS_IO pad arcs and reports zero global-clock interconnect delay; its parser does not support the required input-delay method. No Diamond/TRACE executable or qualified ECP5 timing library is installed. Repeating nextpnr or installing a generic STA engine does not provide missing characterization. FTDI's official listing identifies datasheet v2.3; direct PDF retrieval remained unavailable. The indexed v2.2 requirements must therefore be reconciled against v2.3 before signoff.

## Practical vendor-supported review procedure

1. Supply the unchanged `integration/rtl`, project source manifest, LPF/pin audit, `analysis_routed.json/.sdf/.config`, `analysis_timing.json`, and the three CSV handoffs. Bind any returned report to this exact source, device **LFE5U-25F-7BG256I**, package, speed grade and configuration hash.
2. Use Lattice-supported ECP5 industrial-corner timing methodology. Obtain a supported way to characterize the **existing** placement/routing. If Diamond cannot import that implementation, a new Diamond route is a **different implementation**, and its signoff does not retroactively qualify this nextpnr route. Adopt such a route only through a separately traced implementation update and affected verification.
3. Reference FTDI external delays to a virtual clock at its CLKOUT package pin. Keep the physical FPGA clock's PCB source latency separate to avoid double counting. `external_delay_requirements.json` already supplies min/max input/output requirements per signal. Account for every D[7:0] direction and OE high-Z interval. Confirm setup and hold sign conventions in the selected timing engine; the handoff CSV is a requirement table, not an applied constraint file.
4. Model ADC generated SCLK/CS/SDI relationships and both SDO paths using their actual launch/capture edges; constrain the existing two-cycle capture relation explicitly and check pulse widths. Include qualified oscillator tolerance/duty/jitter, output loads, reference settling and interface voltage restrictions. Don't substitute a datasheet PIO-register timing number for the current fabric-register path.
5. Enforce Gray pointer **maximum path and inter-bit skew** limits at the first synchronizer stage. The current acceptance screen uses the smaller clock period minus 0.25 ns (**16.4167 ns**) for both. Preserve first-to-second-stage timing and placement checks; do not false-path those resolution paths. Apply any asynchronous exception only to the identified crossings while retaining physical constraints/reports. Verify synchronous per-domain reset release and prohibit FIFO use while reset is active.
6. Return min/max setup/hold and pulse-width reports, I/O and clock models, every exception/unconstrained endpoint, Gray skew/delay, first/second-stage placement and resolution, and MTBF assumptions. If a genuine violation appears, correct only that path and rerun affected analysis/tests. A passing internal clock summary is insufficient.

## CDC logical status

The unchanged FIFOs have Gray pointers, two-register synchronizers and common assertion/per-domain synchronous reset release. Prior mapped inspection found **62 synchronizer FFs**. Reused routed-model bounds: largest Gray delay **1.6870 ns**, skew **0.9810 ns**, and minimum assumed resolution budget **14.5097 ns**. Bounded independent-clock formal safety passed 40 global steps on a 4-deep/8-bit instance, with non-vacuity/wrap coverage at step 30. The archived 80-step timeout remains a timeout, not a proof.

These support **PASS for the stated bounded logical checks** and **CONDITIONAL for the installed-model physical guard**, not unbounded formal safety or numerical analog MTBF. Vendor τ/T0 or equivalent characterization, temperature/voltage, clock/data activity and a reliability target are missing. Neither another digital simulation nor a short successful physical run can establish long-term MTBF.
