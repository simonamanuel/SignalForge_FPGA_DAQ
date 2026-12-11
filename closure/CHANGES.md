# Closure change record

Baseline: the completed pre-fabrication review in `prefab_signoff_2026-12-11/SignalForge`, not a restarted design. All362original files, including361entries covered by the original release manifest and that manifest itself, remain byte-identical. Original68hardware/manufacturing inputs remain unchanged. No manufacturing outputs regenerated.

Added only `CLOSURE_READ_FIRST.md` and `closure/`:

- `scripts/calculate_envelope.py`: netlist-linked corrected bias/attenuator transfer; FB-leakage/feedback-tolerance and source-loss calculations; independent corner/KCL checks.
- `scripts/inspect_manufacturing.py`, `extract_power_paths.py`, `check_exports.py`: read-only native data/placement/drill/track/mask comparison and conditional copper estimates. They never save the board.
- `scripts/prepare_review_data.py`:224-reference supplemental review BOM and exact endpoint/Gray-crossing vendor CSVs.
- `scripts/check_release.py`, `package_closure.py`: historical-source/evidence hash validation and reproducible package/member validation, without running simulation or implementation.
- `reports/`: actual new calculation/inventory/export/handoff results and logs. New analyses do not overwrite older evidence.
- `procurement/`, `dfm/`, `references/`: same-value candidates/qualification limits, manufacturer questions, source URL/hash receipts. No alternate Q1 was installed. No supplier contacted.
- Current release, operating-envelope, timing/CDC and runbook documents. Changes correct unsupported engineering assumptions; no cosmetic/public materials changed.

`history/export_check_parser_rounding_failure.log` records the initial checker rounding defect. It is obsolete diagnostic evidence, separately retained. The corrected one-to-one coordinate matcher passed. Original formal timeout/debug history remains untouched in the baseline folders.

New Python scripts and reports are not part of the FPGA implementation input digest; the closure manifest separately covers them. No existing successful RTL/host/formal/implementation/DRC test was rerun because no relevant source dependency changed. Engineering assumptions changed only in the new calculation/review scope and those checks were executed.
