# Reproduce this closure, without restarting development

Current engineering authority: `closure/RELEASE_DECISION.md`. All commands below are local and do not contact a supplier, publish, route or modify the PCB. Run from the extracted `SignalForge` folder. Python3 uses the standard library; native read-only checks also need the matching KiCad `pcbnew`/`wx` Python environment.

```sh
python3 closure/scripts/calculate_envelope.py
python3 closure/scripts/prepare_review_data.py
/Applications/KiCad/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3 closure/scripts/inspect_manufacturing.py
/Applications/KiCad/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3 closure/scripts/extract_power_paths.py
/Applications/KiCad/KiCad.app/Contents/Frameworks/Python.framework/Versions/3.9/bin/python3 closure/scripts/check_exports.py
python3 closure/scripts/check_release.py
python3 closure/scripts/package_closure.py
```

Use your installation's KiCad Python path on another platform. The original simulation/synthesis/PnR/formal runbooks remain in `integration/` and `signoff/`; do not run their full campaigns simply to reconfirm unchanged inputs. Original tool/version details and exact commands remain with their logs. This closure uses source/evidence hashes as dependency guards.

The calculation script states procurement/temperature/load/loss allocations explicitly; changing one changes the result's conditions and requires rerunning that calculation and any dependent timing/power review. Do not promote conditional assumptions into component guarantees. The power-path script is an approximate positive-track estimator, not a plane/PDN/thermal solver. `check_exports.py` checks native line primitives, round drills and256BGA-mask flashes; it does not interpret all copper-fill polygons or sign off USB SI.

Packaging validates the original manifest (including implementation inputs/outputs and routed-analysis dependencies), asserts the new reports' scope, writes a separate whole-release closure manifest and verifies ZIP CRC/every member byte. It includes preserved historical evidence. It excludes newly generated Python caches only, with no baseline-file deletions. A standalone copy of the current decision is delivered beside the ZIP. Do not run the older `integration/prepare_release.py` against the current targeted-report schema; it belongs to the historical44-stage full campaign.

`references/QUALIFICATION_SOURCES.md` records primary references and retrieval limitations. Supplier PDFs are not bundled. The new release manifest and ZIP receipt are the current delivery identity; old manifests remain accurate for the original files they enumerate.
