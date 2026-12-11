# Reproduce the remaining engineering verification

The authority for this revision is `SIGNALFORGE_SIGNOFF_REPORT.md`. `integration/reports_baseline/` contains the complete prior passing campaign, bound to its earlier source digest. `integration/reports/` contains current target transcripts, synthesis/implementation manifests and reused exact-hardware evidence. `signoff/reports/` contains the new executed checks and static analyses. The report distinguishes reused evidence from new runs.

Only the ADC reference controller, its targeted bench, the board/overflow timeout limits and the engineering runbook changed from the prior release. Core acquisition/DSP/FFT RTL, FTDI PHY, asynchronous FIFO, host software, package constraints and hardware were retained. The internal-reference/settling correction was expressly approved by the user on December 11, 2026. No hardware-change approval was sought or used.

With OSS CAD Suite binaries available, run from any directory:

```sh
OSS_CAD_BIN=/Users/simon/Tools/oss-cad-suite/bin python3 signoff/scripts/verify_remaining.py
python3 signoff/scripts/run_fifo_formal.py
python3 signoff/scripts/audit_electrical.py
```

The first command executes only ADC/board/overflow/decoder checks affected by the reference correction, then synthesis, device routing, mapped-chain checks and actual SDF-based static analysis. It does not rerun the nine unchanged core suites or the unchanged 14 host unit tests. The formal runner invokes SBY/Boolector with arbitrary independent clocks, bounded safety at depth 40 and a non-vacuity coverage goal. No analog metastability claim follows from formal safety.

The PCB length extraction has already been executed against the unchanged board. To reproduce it, use a Python with KiCad `pcbnew` and `wx`:

```sh
/Applications/KiCad/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3 signoff/scripts/extract_pcb_paths.py
```

For another installation, adjust `OSS_CAD_BIN`, the KiCad Python command and the formal runner's tool PATH to the installed tools. The original full `integration/verify.py` is retained for an optional complete regression, but was not unnecessarily rerun for this signoff phase. The older `integration/prepare_release.py` belongs to the prior full-campaign workflow; use `signoff/scripts/package_signoff.py` for this review package.

`analyze_static_paths.py` parses actual routed SDF in picoseconds, traverses data arcs through combinational cells to real register/I/O endpoints, and checks all 28 Gray crossings. It includes launch clock-to-Q and register checks. It deliberately separates the unsupported pad/clock/PVT terms. Per-endpoint required missing-delay budgets and an explicit sensitivity envelope are provided; negative sensitivity values are not labeled proven physical violations. The Gray max-delay/skew assertions are executable post-route acceptance checks, not silently ignored SDC.

`external_delay_requirements.json` uses a virtual clock at the FTDI CLKOUT package pin and a separate physical input clock with source latency equal to its board path plus the R60 allowance. Input requirements are 0/9 ns plus signal flight time. Output max requirements are 7.5 ns plus flight time, and output min is flight time minus the 0 ns hold specification. These are review requirements for a supported timing engine, not constraints accepted by nextpnr. Actual FSM preparation cycles are included in the static screen; no blanket multicycle or false-path exception was added.

Reference URLs and numeric requirements are under `signoff/reference/`. Vendor PDFs/source-code downloads are kept outside the deliverable; their hashes identify the reviewed copies. FTDI direct PDF retrieval was blocked; official indexed timing/DC pages were used and the latest listed revision still needs vendor review. The reference settling delay and the pad/clock/board uncertainty envelope are explicitly assumptions. No numerical MTBF is computed without vendor coefficients.

The +5VA operating requirement and component qualifications in the report are release gates. The corrected firmware cannot regulate or monitor that analog rail. Do not infer physical accuracy, unconditional supply compatibility, fabricability approval or external timing closure from passing digital tests.
